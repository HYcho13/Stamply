-- Stamply: 여권 공유 코드 맞히기 방지 (2026-12-18). 여러 번 실행해도 된다.
--
-- 여권은 로그인하지 않아도 코드로 볼 수 있어서, 아무 코드나 계속 넣어 보는 것을 막아야 한다.
-- 없는 코드를 넣은 요청을 보낸 곳(로그인했으면 계정, 아니면 IP)별로 세어 15분에 20번을 넘으면 잠시 아무것도 돌려주지 않는다.
-- 새 앱은 여권 코드를 8자리로 만든다(예전 6자리 코드도 그대로 열린다).

create table if not exists public.passport_lookups (
  who text not null,
  at timestamptz not null default now()
);
create index if not exists passport_lookups_who on public.passport_lookups (who, at);
alter table public.passport_lookups enable row level security;
revoke all on public.passport_lookups from anon, authenticated;

-- 요청한 곳: 로그인했으면 계정 id, 아니면 접속 IP(Supabase가 넘겨주는 x-forwarded-for의 첫 값). 둘 다 없으면 null(세지 않는다).
create or replace function public.stamply_requester() returns text
language sql stable as $$
  select coalesce(
    'u:' || auth.uid()::text,
    'ip:' || nullif(trim(split_part(coalesce(current_setting('request.headers', true), '{}')::json ->> 'x-forwarded-for', ',', 1)), '')
  )
$$;

-- 틀려도 예외를 내지 않고 null을 돌려주므로 센 기록이 남는다(예외를 내면 되돌려진다).
drop function if exists public.shared_passport(text);
create function public.shared_passport(code text) returns jsonb
language plpgsql volatile security definer set search_path = public as $$
declare
  who text := stamply_requester();
  c text := upper(regexp_replace(coalesce(code, ''), '[^A-Za-z0-9]', '', 'g'));
  snap jsonb;
begin
  if who is not null then
    delete from passport_lookups where at < now() - interval '1 day';
    if (select count(*) from passport_lookups where passport_lookups.who = stamply_requester() and at > now() - interval '15 minutes') >= 20 then
      return null;
    end if;
  end if;
  select snapshot || jsonb_build_object('updated_at', updated_at) into snap
  from passports where share_code = c and enabled;
  if snap is null and who is not null then
    insert into passport_lookups (who) values (who);
  end if;
  return snap;
end $$;
revoke all on function public.shared_passport(text) from public;
grant execute on function public.shared_passport(text) to anon, authenticated;
revoke all on function public.stamply_requester() from public, anon, authenticated;
