-- Stamply: 로그인·동기화·여행 함께 쓰기·여권 공유
-- 여러 번 실행해도 된다(이미 있는 테이블·정책은 그대로 두거나 다시 만든다).
--
-- 기기(Drift)가 원본이고 서버는 여러 기기·친구 사이를 잇는 복사본이다.
-- * 모든 기록에 updated_at(기기에서 고친 시각)이 있고, 더 오래된 수정은 서버가 무시한다(마지막 수정 우선).
-- * server_at은 서버가 받은 시각이다. 기기는 "마지막으로 받은 server_at 이후"만 다시 받는다.
-- * 지운 기록은 바로 지우지 않고 deleted_at을 찍는다. 다른 기기가 받아 가서 지울 수 있게.
-- * 여행에 들어온 사람(trip_members)만 그 여행과 일정·엽서·꾸미기·사진을 읽고 쓴다(RLS).

-- ── 공통 ─────────────────────────────────────────────

create table if not exists public.profiles (
  id uuid primary key references auth.users (id) on delete cascade,
  name text not null default '',
  updated_at timestamptz not null default now()
);

create table if not exists public.trips (
  id text primary key,
  owner_id uuid not null references auth.users (id) on delete cascade,
  title text not null default '',
  start_day text,
  end_day text,
  sort_order int not null default 0,
  country text,
  stamp_path text,
  deco text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_at timestamptz not null default now()
);

create table if not exists public.trip_members (
  trip_id text not null references public.trips (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role text not null default 'editor' check (role in ('owner', 'editor')),
  joined_at timestamptz not null default now(),
  primary key (trip_id, user_id)
);
create index if not exists trip_members_user on public.trip_members (user_id);

create table if not exists public.trip_invites (
  code text primary key,
  trip_id text not null references public.trips (id) on delete cascade,
  created_by uuid not null default auth.uid() references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '7 days'
);

create table if not exists public.trip_items (
  id text primary key,
  trip_id text not null references public.trips (id) on delete cascade,
  day text not null default '',
  time text not null default '',
  text text not null default '',
  place text not null default '',
  place_id text,
  place_lat double precision,
  place_lng double precision,
  place_country text,
  place_address text,
  memo text not null default '',
  done boolean not null default false,
  sort_order int not null default 0,
  updated_at timestamptz not null,
  updated_by uuid default auth.uid(),
  deleted_at timestamptz,
  server_at timestamptz not null default now()
);
create index if not exists trip_items_sync on public.trip_items (trip_id, server_at);

-- 엽서: 사진·영상 목록(media)과 앞면 레이어(layers)를 한 행에 담는다
create table if not exists public.postcards (
  item_id text primary key,
  trip_id text not null references public.trips (id) on delete cascade,
  memo text not null default '',
  layers text,
  media jsonb not null default '[]',
  updated_at timestamptz not null,
  updated_by uuid default auth.uid(),
  deleted_at timestamptz,
  server_at timestamptz not null default now()
);
create index if not exists postcards_sync on public.postcards (trip_id, server_at);

create table if not exists public.tab_themes (
  trip_id text not null references public.trips (id) on delete cascade,
  tab text not null,
  data jsonb not null,
  updated_at timestamptz not null,
  deleted_at timestamptz,
  server_at timestamptz not null default now(),
  primary key (trip_id, tab)
);
create index if not exists tab_themes_sync on public.tab_themes (trip_id, server_at);

-- 여권 공유: 공유를 켜면 기기가 만든 여권 요약(이름, 커버, 다녀온 나라)을 올린다
create table if not exists public.passports (
  user_id uuid primary key references auth.users (id) on delete cascade,
  share_code text unique,
  enabled boolean not null default false,
  snapshot jsonb not null default '{}',
  updated_at timestamptz not null default now()
);

-- ── 마지막 수정 우선 + 서버 시각 ─────────────────────────

create or replace function public.stamply_lww() returns trigger language plpgsql as $$
begin
  if tg_op = 'UPDATE' then
    -- 더 오래된 수정은 무시(행을 그대로 둔다)
    if new.updated_at < old.updated_at then
      return null;
    end if;
    if tg_table_name = 'trips' then
      new.owner_id := old.owner_id; -- 주인은 바뀌지 않는다
      new.created_at := old.created_at;
      if new.deleted_at is not null and old.deleted_at is null and old.owner_id <> auth.uid() then
        raise exception '여행은 만든 사람만 지울 수 있어요';
      end if;
    else
      new.trip_id := old.trip_id; -- 다른 여행으로 옮길 수 없다
    end if;
  end if;
  new.server_at := clock_timestamp();
  return new;
end $$;

drop trigger if exists trips_lww on public.trips;
create trigger trips_lww before insert or update on public.trips for each row execute function public.stamply_lww();
drop trigger if exists trip_items_lww on public.trip_items;
create trigger trip_items_lww before insert or update on public.trip_items for each row execute function public.stamply_lww();
drop trigger if exists postcards_lww on public.postcards;
create trigger postcards_lww before insert or update on public.postcards for each row execute function public.stamply_lww();
drop trigger if exists tab_themes_lww on public.tab_themes;
create trigger tab_themes_lww before insert or update on public.tab_themes for each row execute function public.stamply_lww();

-- 여행을 올리면 만든 사람이 주인으로 들어간다
create or replace function public.stamply_trip_owner() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into trip_members (trip_id, user_id, role) values (new.id, new.owner_id, 'owner') on conflict do nothing;
  return new;
end $$;
drop trigger if exists trips_owner on public.trips;
create trigger trips_owner after insert on public.trips for each row execute function public.stamply_trip_owner();

-- ── 권한(RLS) ──────────────────────────────────────────

-- 새 Supabase 프로젝트는 public 테이블에 Data API 권한을 자동으로 주지 않는다. 행 단위 제한은 아래 RLS가 맡는다.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on
  public.profiles, public.trips, public.trip_members, public.trip_invites,
  public.trip_items, public.postcards, public.tab_themes, public.passports
to authenticated;

create or replace function public.is_trip_member(t text) returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from trip_members where trip_id = t and user_id = auth.uid())
$$;

alter table public.profiles enable row level security;
alter table public.trips enable row level security;
alter table public.trip_members enable row level security;
alter table public.trip_invites enable row level security;
alter table public.trip_items enable row level security;
alter table public.postcards enable row level security;
alter table public.tab_themes enable row level security;
alter table public.passports enable row level security;

-- 프로필: 나, 그리고 같은 여행을 쓰는 사람의 이름만 보인다
drop policy if exists "profile self" on public.profiles;
create policy "profile self" on public.profiles for all using (id = auth.uid()) with check (id = auth.uid());
drop policy if exists "profile co-members" on public.profiles;
create policy "profile co-members" on public.profiles for select using (
  exists (select 1 from trip_members a join trip_members b on a.trip_id = b.trip_id where a.user_id = auth.uid() and b.user_id = profiles.id)
);

-- 주인 조건은 처음 올릴 때(upsert) 필요하다: on conflict 구문은 새 행이 읽기 권한도 통과해야 하는데, 멤버 등록은 올린 뒤에 된다
drop policy if exists "trips read" on public.trips;
create policy "trips read" on public.trips for select using (owner_id = auth.uid() or public.is_trip_member(id));
-- 새 여행은 내 것으로만 올린다. 이미 들어간 여행은 upsert(insert ... on conflict)로 고치므로 멤버도 통과시킨다.
drop policy if exists "trips create" on public.trips;
create policy "trips create" on public.trips for insert with check (owner_id = auth.uid() or public.is_trip_member(id));
drop policy if exists "trips write" on public.trips;
create policy "trips write" on public.trips for update using (public.is_trip_member(id));

drop policy if exists "members read" on public.trip_members;
create policy "members read" on public.trip_members for select using (public.is_trip_member(trip_id));
-- 스스로 나가거나, 주인이 내보낸다(주인은 나갈 수 없다)
drop policy if exists "members leave" on public.trip_members;
create policy "members leave" on public.trip_members for delete using (
  (user_id = auth.uid() and role <> 'owner')
  or exists (select 1 from trips where trips.id = trip_id and trips.owner_id = auth.uid() and trip_members.role <> 'owner')
);

drop policy if exists "invites read" on public.trip_invites;
create policy "invites read" on public.trip_invites for select using (public.is_trip_member(trip_id));
drop policy if exists "invites create" on public.trip_invites;
create policy "invites create" on public.trip_invites for insert with check (public.is_trip_member(trip_id) and created_by = auth.uid());
drop policy if exists "invites delete" on public.trip_invites;
create policy "invites delete" on public.trip_invites for delete using (public.is_trip_member(trip_id));

drop policy if exists "items read" on public.trip_items;
create policy "items read" on public.trip_items for select using (public.is_trip_member(trip_id));
drop policy if exists "items create" on public.trip_items;
create policy "items create" on public.trip_items for insert with check (public.is_trip_member(trip_id));
drop policy if exists "items write" on public.trip_items;
create policy "items write" on public.trip_items for update using (public.is_trip_member(trip_id));

drop policy if exists "cards read" on public.postcards;
create policy "cards read" on public.postcards for select using (public.is_trip_member(trip_id));
drop policy if exists "cards create" on public.postcards;
create policy "cards create" on public.postcards for insert with check (public.is_trip_member(trip_id));
drop policy if exists "cards write" on public.postcards;
create policy "cards write" on public.postcards for update using (public.is_trip_member(trip_id));

drop policy if exists "themes read" on public.tab_themes;
create policy "themes read" on public.tab_themes for select using (public.is_trip_member(trip_id));
drop policy if exists "themes create" on public.tab_themes;
create policy "themes create" on public.tab_themes for insert with check (public.is_trip_member(trip_id));
drop policy if exists "themes write" on public.tab_themes;
create policy "themes write" on public.tab_themes for update using (public.is_trip_member(trip_id));

drop policy if exists "passport self" on public.passports;
create policy "passport self" on public.passports for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- ── 초대·참여·여권 보기 (RPC) ─────────────────────────────

-- 초대 코드로 여행에 들어온다. 들어온 여행 id를 돌려준다.
create or replace function public.join_trip(invite text) returns text
language plpgsql security definer set search_path = public as $$
declare t text;
begin
  if auth.uid() is null then raise exception '로그인이 필요해요'; end if;
  select trip_id into t from trip_invites where code = upper(trim(invite)) and expires_at > now();
  if t is null then raise exception '초대 코드가 없거나 기한이 지났어요'; end if;
  if exists (select 1 from trips where id = t and deleted_at is not null) then raise exception '지워진 여행이에요'; end if;
  insert into trip_members (trip_id, user_id, role) values (t, auth.uid(), 'editor') on conflict do nothing;
  return t;
end $$;

-- 함께 쓰는 사람 목록(이름 포함)
create or replace function public.trip_member_list(t text) returns table (user_id uuid, role text, name text, joined_at timestamptz)
language sql stable security definer set search_path = public as $$
  select m.user_id, m.role, coalesce(p.name, ''), m.joined_at
  from trip_members m left join profiles p on p.id = m.user_id
  where m.trip_id = t and public.is_trip_member(t)
  order by m.joined_at
$$;

-- 공유 코드로 친구 여권 요약을 본다(공유를 켠 경우만). 로그인하지 않아도 볼 수 있다.
create or replace function public.shared_passport(code text) returns jsonb
language sql stable security definer set search_path = public as $$
  select snapshot || jsonb_build_object('updated_at', updated_at)
  from passports where share_code = upper(trim(code)) and enabled
$$;

-- 탈퇴: 내가 만든 여행(친구가 함께 쓰던 것 포함)과 내 기록을 모두 지운다.
-- 사진 파일은 앱이 먼저 저장소에서 지운 뒤 부른다(저장소 파일은 SQL로 지울 수 없다).
create or replace function public.delete_my_account() returns void
language plpgsql security definer set search_path = public as $$
begin
  if auth.uid() is null then raise exception '로그인이 필요해요'; end if;
  delete from trips where owner_id = auth.uid();
  delete from auth.users where id = auth.uid();
end $$;

revoke all on function public.join_trip(text) from public, anon;
revoke all on function public.trip_member_list(text) from public, anon;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.join_trip(text) to authenticated;
grant execute on function public.trip_member_list(text) to authenticated;
grant execute on function public.delete_my_account() to authenticated;
grant execute on function public.shared_passport(text) to anon, authenticated;

-- ── 실시간: 함께 쓰는 친구의 수정이 바로 보이게 ───────────────
do $$
declare t text;
begin
  foreach t in array array['trip_items', 'postcards', 'tab_themes', 'trips', 'trip_members'] loop
    if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and schemaname = 'public' and tablename = t) then
      execute format('alter publication supabase_realtime add table public.%I', t);
    end if;
  end loop;
end $$;

-- ── 사진·영상 저장소 ──────────────────────────────────────
-- 경로: media/{trip_id}/{파일 이름}. 여행에 들어온 사람만 읽고 쓴다.
-- (CLAUDE.md의 "사용자별 경로" 대신 여행별 경로: 친구와 함께 쓰는 여행의 사진을 서로 봐야 해서)
insert into storage.buckets (id, name, public) values ('media', 'media', false) on conflict do nothing;

drop policy if exists "media read" on storage.objects;
create policy "media read" on storage.objects for select using (bucket_id = 'media' and public.is_trip_member((storage.foldername(name))[1]));
drop policy if exists "media upload" on storage.objects;
create policy "media upload" on storage.objects for insert with check (bucket_id = 'media' and public.is_trip_member((storage.foldername(name))[1]));
drop policy if exists "media update" on storage.objects;
create policy "media update" on storage.objects for update using (bucket_id = 'media' and public.is_trip_member((storage.foldername(name))[1]));
drop policy if exists "media delete" on storage.objects;
create policy "media delete" on storage.objects for delete using (bucket_id = 'media' and public.is_trip_member((storage.foldername(name))[1]));
