-- 여행 목적지 목록: [{"country": "IT", "city": "IT-milan"}, {"country": "FR"}]
-- country·city 칸은 첫 목적지로 계속 채운다(예전 앱 호환). 비어 있으면 앱은 country·city로 읽는다.
alter table public.trips add column if not exists destinations jsonb;
