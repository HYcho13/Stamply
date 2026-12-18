-- 새 Supabase 프로젝트는 public 테이블에 Data API 권한을 자동으로 주지 않는다.
-- 앱(로그인한 사용자)이 테이블을 쓰려면 권한을 직접 줘야 한다. 누가 어떤 행을 보는지는 RLS 정책이 정한다.
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on
  public.profiles, public.trips, public.trip_members, public.trip_invites,
  public.trip_items, public.postcards, public.tab_themes, public.passports
to authenticated;
