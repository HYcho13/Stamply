# Stamply (스탬플리)

일정이 엽서가 되는 여행 다이어리. 일정을 짜면 일정마다 빈 엽서가 생기고, 여행하며 사진·영상·손글씨로 채워
다이어리로 남깁니다. 다녀온 나라는 디지털 여권에 도장으로 찍힙니다.

Flutter 하나로 iOS·Android를 함께 만듭니다. 화면과 동작의 기준은 `design/stamply-prototype.html`(웹 시안)입니다.

## 기능

| 기능 | 주요 파일 | 내용 |
| --- | --- | --- |
| 홈 여행 폴더 | `lib/screens/home/` | 여행마다 반투명 아크릴 폴더. 엽서 사진이 폴더 위로 꽂히고, 국기·우표 표시. 새 여행은 이름·날짜·나라(여러 나라)·도시 |
| 스케줄 휠 | `lib/screens/schedule/curved_wheel.dart` | 원호를 따라 도는 일정, 드래그·관성·스냅, 하루 단위. 일정을 모두 마치면 추가 버튼이 사라짐 |
| 제자리 편집 | `lib/screens/schedule/editor_page.dart` | 일정 카드가 그대로 커지며 편집 창이 됨(`Hero`). 엽서 미리보기, 일정 삭제 |
| 장소 검색 | `lib/widgets/place_field.dart`, `lib/widgets/place_picker.dart` | 입력하면 자동완성 후보가 유리 목록으로 뜸. 지도 버튼으로 지도에서 바로 고르기(가운데 핀, 주변 장소 후보) |
| 엽서 편집기 | `lib/screens/postcard_editor/` | 자유 콜라주 앞면(사진·영상 끌기·확대·회전), 손글씨 펜, 텍스트, 테이프·스티커, 뒷면 날짜·메모 |
| 콜라주 | `lib/screens/collage/` | 여행 전체 엽서를 한 판에. 그리드·지도 보기, 꾸미기(그리기·텍스트·스티커·음악 위젯) |
| 여정 지도 | `lib/screens/collage/journey_map.dart` | Mapbox 지도 위 엽서 핀과 날짜별 목록(유리 시트). 지도 전체 화면 |
| 여행 마치기 | `lib/screens/journey/journey_cinematic.dart` | 경로를 따라 카메라가 날아가는 시네마틱과 리캡(거리·걸음 수·일수·장소·엽서·나라) |
| 엽서 묶음 | `lib/screens/postcards/postcard_stack.dart` | 3D 드럼 배치 카드 스택, 영상은 소리 없이 반복 재생 |
| 디지털 여권 | `lib/screens/world/` | 점으로 그린 세계지도, 나라·도시 도장과 우표, 3D 여권 넘기기, 방문 국가 수와 비율 |
| 여행 꾸미기 | `lib/screens/settings/theme_settings.dart` | 탭별 포인트 색·배경(색·이미지·엽서)·블러, 어두운 배경 자동 대응, 글래스모피즘 |
| 로그인·공유 폴더 | `lib/sync/`, `lib/screens/share/` | 이메일·Google·카카오 로그인(선택), 기기 우선 동기화, 초대 코드로 여행 함께 쓰기 |
| 설정 | `lib/screens/user/` | 계정, 모션 줄이기 등 앱 설정 |

### 디자인 원칙

- 애플 스타일의 밝은 무채색 틀. 색은 사진·엽서와 사용자가 고른 포인트 색에서만 나옵니다.
- 카드·버튼·팝오버는 글래스모피즘(BackdropFilter + 반투명 + 얇은 흰 테두리), OS 기본 선택기 대신 유리 팝오버.
- 화면을 갈아끼우지 않고 요소가 제자리에서 이어서 움직입니다(Hero, 감속 곡선 약 0.5초).
- 사진은 원래 비율, 영상은 소리 없이 반복 재생. 영상은 첫 장면 포스터를 먼저 보여 주고 플레이어를 재사용합니다(`lib/services/video_pool.dart`).

## 구조

- `lib/data/`: Drift(SQLite) DB. Trip – TripItem – Postcard – MediaItem, 탭별 꾸미기. 예전 JSON 데이터는 첫 실행 때 옮깁니다.
- `lib/state/`: 앱 상태(`TripStore`), 예시 여행 데이터.
- `lib/services/`: 장소 검색(Google Places / Mapbox Search), 역지오코딩, 지도, 영상 압축·풀, 걸음 수 등.
- `lib/sync/`: 동기화 엔진(보낼 변경 목록 outbox, 행마다 마지막 수정 시각 기준 병합), Supabase 연결.
- `supabase/`: 테이블·RLS·스토리지 정책 마이그레이션 SQL과 설정 안내(`supabase/README.md`).
- `tool/`: 세계지도·도장 에셋 변환, 앱 아이콘 생성, 키 설정, 시연용 사진 바꾸기 스크립트.
- `test/`: 모델·정렬·날짜 계산·동기화 병합·장소 검색 등 단위 테스트(`flutter test`).

## 실행

Flutter 3.27 이상(개발은 3.47.7)이 필요합니다.

```bash
flutter pub get
flutter run --dart-define-from-file=config/keys.json
```

키가 하나도 없어도 앱은 기기 안에서 모두 동작합니다. 키가 없는 기능은 자리만 남습니다.

### 키 (`config/keys.json`)

`config/keys.example.json`을 `config/keys.json`으로 복사해 값을 넣습니다. 이 파일은 저장소에 올리지 않습니다.

| 키 | 쓰는 곳 | 없으면 |
| --- | --- | --- |
| `MAPBOX_ACCESS_TOKEN` | 여정 지도, 지도에서 장소 고르기, 장소 자동완성(Google 키가 없을 때) | 지도 자리에 "지도를 불러올 수 없어요" |
| `PLACES_API_KEY` | Google Places API (New) 자동완성·상세·주변 장소 | Mapbox 검색을 씀 |
| `MAPS_API_KEY` | 구글 지도(google_maps_flutter). 비어 있으면 Places에도 씀 | 구글 지도 앱으로 열기 |
| `SUPABASE_URL`, `SUPABASE_PUBLISHABLE_KEY` | 로그인·동기화·공유 폴더 | 로그인 메뉴가 "준비 중" |

- Google 키는 Google Cloud 콘솔의 "API 및 서비스 > 사용자 인증 정보"에서 만든 API 키(`AIza`로 시작)여야 하고, 그 프로젝트에서 **Places API (New)**를 켜고 결제 계정을 연결해야 합니다. 다른 형식의 값이면 401로 거절되어 검색이 안 됩니다.
- iOS 네이티브 지도는 dart-define을 못 읽어서 `ios/Flutter/Secrets.xcconfig`(`MAPS_API_KEY`)를 따로 둡니다.
- 새로 클론하거나 worktree를 만들면 `dart run tool/setup_keys.dart`로 컴퓨터별 원본(`~/.stamply/keys.json`)에서 빈 키를 채웁니다. 키 값은 화면에 찍지 않습니다.


### 로그인·동기화 (Supabase)

`supabase/README.md`대로 프로젝트를 만들고 `supabase/migrations/`의 SQL을 순서대로 실행합니다. Google·카카오 로그인 설정 방법도 같은 문서에 있습니다.
로그인 뒤 돌아오는 주소와 초대 링크는 `stamply://` 스킴을 씁니다.

