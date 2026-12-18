-- 여행 도시(앱의 도시 목록 키, 예: 'JP-tokyo'). 고르지 않았으면 null.
alter table public.trips add column if not exists city text;
