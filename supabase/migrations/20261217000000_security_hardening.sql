-- Stamply: 보안 강화 (2026-12-17)
-- 여러 번 실행해도 된다. 앞선 마이그레이션(20261203000000_sync_sharing.sql 등) 다음에 실행한다.
--
-- 1. 로그인하지 않은 요청(anon)은 테이블을 직접 읽고 쓸 수 없다(여권 보기 RPC만 허용).
-- 2. 동기화 트리거: 미래 시각으로 행을 잠그는 것을 막고, 고친 사람(updated_by)을 서버가 직접 찍는다.
--    지운 기록은 내용(메모·사진 목록 등)을 비우고 지웠다는 표시만 남긴다. 주인이 지운 여행은 친구가 되살릴 수 없다.
-- 3. 초대 코드: 최대 7일, 코드당 사용 횟수 제한(기본 10명), 친구를 내보내면 그 여행의 초대 코드가 모두 무효가 된다.
--    틀린 코드를 15분에 10번 넘게 넣으면 잠시 막는다(코드 맞히기 방지).
-- 4. 사진 저장소는 비공개로 고정한다(앱은 공개 URL 없이 로그인한 사용자 권한으로만 내려받는다).
-- 5. 탈퇴하면 친구 여행에 남은 내 흔적(updated_by)도 지운다.

-- ── 1. anon 권한 정리 ──────────────────────────────────────
revoke all on all tables in schema public from anon;
alter default privileges in schema public revoke all on tables from anon;

-- ── 2. 동기화 트리거 ──────────────────────────────────────
create or replace function public.stamply_lww() returns trigger language plpgsql as $$
begin
  -- 관리용 정리(아래 지운 기록 비우기, 탈퇴)는 트리거를 건너뛴다. 앱 요청(authenticated·anon)은 건너뛸 수 없다.
  if current_setting('stamply.skip_lww', true) = 'on' and current_user not in ('authenticated', 'anon') then
    return new;
  end if;
  -- 기기 시계가 크게 앞서 있거나 일부러 먼 미래 시각을 넣으면 그 행을 아무도 못 고치게 된다. 하루 넘게 앞선 시각은 지금으로 맞춘다.
  if new.updated_at > now() + interval '1 day' then
    new.updated_at := now();
  end if;
  if tg_op = 'UPDATE' then
    -- 더 오래된 수정은 무시(행을 그대로 둔다)
    if new.updated_at < old.updated_at then
      return null;
    end if;
    if tg_table_name = 'trips' then
      new.owner_id := old.owner_id; -- 주인은 바뀌지 않는다
      new.created_at := old.created_at;
      if old.owner_id <> auth.uid() then
        if new.deleted_at is not null and old.deleted_at is null then
          raise exception '여행은 만든 사람만 지울 수 있어요';
        end if;
        -- 주인이 지운 여행은 친구가 되살릴 수 없다
        if old.deleted_at is not null then
          new.deleted_at := old.deleted_at;
        end if;
      end if;
    else
      new.trip_id := old.trip_id; -- 다른 여행으로 옮길 수 없다
    end if;
  end if;
  -- 고친 사람은 서버가 정한다(앱이 보낸 값은 믿지 않는다)
  if tg_table_name in ('trip_items', 'postcards') and auth.uid() is not null then
    new.updated_by := auth.uid();
  end if;
  -- 지운 기록은 내용을 비운다(다른 기기가 지울 수 있게 id와 지운 시각만 남긴다)
  if new.deleted_at is not null then
    if tg_table_name = 'trips' then
      new.title := '';
      new.deco := null;
      new.stamp_path := null;
      new.destinations := null;
      new.city := null;
    elsif tg_table_name = 'trip_items' then
      new.text := '';
      new.place := '';
      new.place_id := null;
      new.place_lat := null;
      new.place_lng := null;
      new.place_address := null;
      new.memo := '';
    elsif tg_table_name = 'postcards' then
      new.memo := '';
      new.layers := null;
      new.media := '[]'::jsonb;
    elsif tg_table_name = 'tab_themes' then
      new.data := '{}'::jsonb;
    end if;
  end if;
  new.server_at := clock_timestamp();
  return new;
end $$;

-- 이미 지운 기록에 남아 있던 내용도 비운다(server_at은 그대로 둔다)
select set_config('stamply.skip_lww', 'on', false);
update public.trips set title = '', deco = null, stamp_path = null, destinations = null, city = null
  where deleted_at is not null and (title <> '' or deco is not null or stamp_path is not null or destinations is not null or city is not null);
update public.trip_items set text = '', place = '', place_id = null, place_lat = null, place_lng = null, place_address = null, memo = ''
  where deleted_at is not null and (text <> '' or place <> '' or memo <> '' or place_id is not null or place_lat is not null);
update public.postcards set memo = '', layers = null, media = '[]'::jsonb
  where deleted_at is not null and (memo <> '' or layers is not null or media <> '[]'::jsonb);
update public.tab_themes set data = '{}'::jsonb where deleted_at is not null and data <> '{}'::jsonb;
select set_config('stamply.skip_lww', 'off', false);

-- ── 3. 초대 코드 ─────────────────────────────────────────
alter table public.trip_invites add column if not exists max_uses int not null default 10;
alter table public.trip_invites add column if not exists uses int not null default 0;

-- 앱이 보낸 기한·횟수는 믿지 않는다: 만든 시각은 지금, 기한은 최대 7일, 횟수는 1~50
create or replace function public.stamply_invite_rules() returns trigger language plpgsql as $$
begin
  new.code := upper(new.code);
  if new.code !~ '^[A-Z0-9]{6,12}$' then
    raise exception '초대 코드 형식이 맞지 않아요';
  end if;
  new.created_at := now();
  new.created_by := coalesce(auth.uid(), new.created_by);
  new.expires_at := least(coalesce(new.expires_at, now() + interval '7 days'), now() + interval '7 days');
  new.uses := 0;
  new.max_uses := least(greatest(coalesce(new.max_uses, 10), 1), 50);
  return new;
end $$;
drop trigger if exists trip_invites_rules on public.trip_invites;
create trigger trip_invites_rules before insert on public.trip_invites for each row execute function public.stamply_invite_rules();

-- 초대 코드는 바꿀 수 없다(지우고 새로 만든다)
drop policy if exists "invites update" on public.trip_invites;
revoke update on public.trip_invites from authenticated;

-- 친구를 내보내면(본인이 나간 게 아니면) 그 여행의 초대 코드를 모두 지운다. 내보낸 친구가 예전 코드로 다시 못 들어온다.
create or replace function public.stamply_member_removed() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is distinct from old.user_id then
    delete from trip_invites where trip_id = old.trip_id;
  end if;
  return old;
end $$;
drop trigger if exists trip_members_removed on public.trip_members;
create trigger trip_members_removed after delete on public.trip_members for each row execute function public.stamply_member_removed();

-- 틀린 코드 기록(15분 안에 10번 넘게 틀리면 잠시 막는다). 앱에서는 읽거나 쓸 수 없고 join_trip만 쓴다.
create table if not exists public.join_attempts (
  user_id uuid not null references auth.users (id) on delete cascade,
  at timestamptz not null default now()
);
create index if not exists join_attempts_user on public.join_attempts (user_id, at);
alter table public.join_attempts enable row level security;
revoke all on public.join_attempts from anon, authenticated;

-- 초대 코드로 여행에 들어온다. 들어온 여행 id를 돌려준다.
-- 틀린 코드는 예외(raise) 대신 HTTP 400 + {"message": ...}로 돌려준다.
-- 예외를 내면 트랜잭션이 되돌려져 틀린 횟수가 남지 않기 때문이다. 앱(예전 버전 포함)은 둘 다 같은 오류로 받는다.
drop function if exists public.join_trip(text);
create function public.join_trip(invite text) returns json
language plpgsql security definer set search_path = public as $$
declare
  c text := upper(regexp_replace(coalesce(invite, ''), '[^A-Za-z0-9]', '', 'g'));
  inv trip_invites%rowtype;
  fails int;
  added int;
begin
  if auth.uid() is null then raise exception '로그인이 필요해요'; end if;
  delete from join_attempts where at < now() - interval '1 day';
  select count(*) into fails from join_attempts where user_id = auth.uid() and at > now() - interval '15 minutes';
  if fails >= 10 then
    perform set_config('response.status', '429', true);
    return json_build_object('code', 'P0001', 'message', '코드를 여러 번 잘못 넣었어요. 15분 뒤에 다시 해 주세요');
  end if;
  select * into inv from trip_invites where code = c and expires_at > now() for update;
  if inv.code is null then
    insert into join_attempts (user_id) values (auth.uid());
    perform set_config('response.status', '400', true);
    return json_build_object('code', 'P0001', 'message', '초대 코드가 없거나 기한이 지났어요');
  end if;
  if exists (select 1 from trips where id = inv.trip_id and deleted_at is not null) then
    raise exception '지워진 여행이에요';
  end if;
  if exists (select 1 from trip_members where trip_id = inv.trip_id and user_id = auth.uid()) then
    return to_json(inv.trip_id); -- 이미 들어와 있으면 횟수를 쓰지 않는다
  end if;
  if inv.uses >= inv.max_uses then
    perform set_config('response.status', '400', true);
    return json_build_object('code', 'P0001', 'message', '이 초대 코드는 다 썼어요. 새 코드를 받아 주세요');
  end if;
  insert into trip_members (trip_id, user_id, role) values (inv.trip_id, auth.uid(), 'editor') on conflict do nothing;
  get diagnostics added = row_count;
  if added > 0 then
    update trip_invites set uses = uses + 1 where code = inv.code;
  end if;
  return to_json(inv.trip_id);
end $$;
revoke all on function public.join_trip(text) from public, anon;
grant execute on function public.join_trip(text) to authenticated;

-- ── 4. 사진 저장소 ───────────────────────────────────────
-- 공개 버킷이면 경로만 알면 누구나 받을 수 있다. 항상 비공개로 둔다.
update storage.buckets set public = false where id = 'media' and public;

-- ── 5. 탈퇴 ────────────────────────────────────────────
-- 내가 만든 여행(친구가 함께 쓰던 것 포함)과 내 기록을 모두 지운다.
-- 사진 파일은 앱이 먼저 저장소에서 지운 뒤 부른다(저장소 파일은 SQL로 지울 수 없다).
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := auth.uid();
begin
  if me is null then raise exception '로그인이 필요해요'; end if;
  delete from trips where owner_id = me;
  -- 친구 여행에 남은 '고친 사람' 표시를 지운다(동기화 시각은 그대로 두려고 트리거를 건너뛴다)
  perform set_config('stamply.skip_lww', 'on', true);
  update trip_items set updated_by = null where updated_by = me;
  update postcards set updated_by = null where updated_by = me;
  perform set_config('stamply.skip_lww', 'off', true);
  delete from auth.users where id = me;
end $$;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;
