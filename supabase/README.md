# Supabase 설정 (로그인·동기화·함께 쓰기·여권 공유)

앱은 서버 설정 없이도 모든 기능이 기기 안에서 동작합니다. 아래를 마치면 유저 탭의 "계정과 공유"가 켜집니다.

## 왜 Supabase인가

- 데이터가 여행 → 일정 → 엽서처럼 관계형이라 Postgres 테이블과 외래 키로 그대로 옮겨집니다.
- "함께 쓰는 사람만 읽고 쓰기"를 행 단위 보안(RLS) 한 곳에서 정합니다. 앱 코드가 실수해도 서버가 막습니다.
- 카카오 로그인을 기본으로 지원합니다(Firebase는 카카오를 직접 붙여야 함). Apple·Google도 같은 방식입니다.
- 사진·영상 저장소, 실시간 변경 알림(친구가 고치면 바로 반영)이 함께 들어 있습니다.
- SQL 마이그레이션 파일로 서버 구조를 저장소에 남길 수 있습니다(CLAUDE.md 7단계 계획과 같음).

## 1. 프로젝트 만들기

1. [supabase.com](https://supabase.com)에서 새 프로젝트를 만듭니다(지역: Northeast Asia (Seoul) 권장).
2. SQL Editor에서 `migrations/20261203000000_sync_sharing.sql` 내용을 붙여 넣고 실행합니다.
   Supabase CLI를 쓰면 `supabase link` 후 `supabase db push`로도 됩니다.
3. Project Settings → API에서 Project URL과 publishable(anon) 키를 `config/keys.json`에 넣습니다.

```json
{
  "SUPABASE_URL": "https://xxxx.supabase.co",
  "SUPABASE_PUBLISHABLE_KEY": "sb_publishable_..."
}
```

```bash
flutter run --dart-define-from-file=config/keys.json
```

## 2. 로그인 방식

공통으로 쓰는 주소(프로젝트 ref `<project-ref>` 기준):

| 용도 | 주소 |
| --- | --- |
| 각 개발자 콘솔의 Redirect URI | `https://<project-ref>.supabase.co/auth/v1/callback` |
| 앱으로 돌아오는 주소 | `stamply://login-callback` |

먼저 Authentication → URL Configuration → **Redirect URLs**에 `stamply://login-callback`을 넣습니다.
여기 없으면 로그인 뒤 앱이 아니라 Site URL로 가 버립니다.

앱은 로그인 버튼을 누를 때 서버의 `/auth/v1/settings`를 읽어서, Supabase에서 켜지 않은 공급자면
브라우저를 열지 않고 "이 방법은 아직 준비 중이에요"를 보여 줍니다.

### 이메일

바로 쓸 수 있습니다. 6자리 코드 로그인을 쓰려면 Authentication → Email Templates → Magic Link 본문에 `{{ .Token }}`을 넣습니다.

### 카카오

1. [Kakao Developers](https://developers.kakao.com) → 앱 → 앱 만들기.
2. 앱 → 플랫폼 키 → **REST API 키**를 누르고
   - 카카오 로그인 Redirect URI에 위 callback 주소를 넣고 저장
   - **카카오 로그인 Client Secret** 코드를 복사하고, 사용 상태를 켭니다.
3. 제품 설정 → 카카오 로그인 → 일반 → 사용 설정 **상태 ON**.
4. 제품 설정 → 카카오 로그인 → 동의항목에서 닉네임(profile_nickname), 프로필 사진(profile_image)을 켭니다.
5. **이메일(account_email)**: Supabase는 카카오에 이메일 권한을 늘 함께 요청해서, 이 항목이 꺼져 있으면 카카오가 KOE205 오류를 냅니다.
   이메일 항목은 비즈 앱만 켤 수 있습니다. 사업자가 없으면 계정 설정 → 본인인증을 마친 뒤
   앱 → 일반 → 비즈니스 정보 → **개인 개발자 비즈 앱**으로 전환하고, 이메일을 선택 동의로 켭니다.
6. Supabase → Authentication → Providers → Kakao: Enabled, Client ID = REST API 키, Client Secret = 2번 코드.
   이메일을 받지 않는 사용자를 허용하려면 **Allow users without an email**도 켭니다.

### Google

1. [Google Cloud Console](https://console.cloud.google.com)에서 프로젝트를 고르고 **Google Auth Platform**으로 갑니다.
2. Branding: 앱 이름(Stamply), 지원 이메일. Audience: External, 처음엔 Testing이라 **Test users**에 로그인할 계정을 넣습니다.
   이메일·프로필만 쓰므로 Publish app으로 바꿔도 심사가 필요 없습니다.
3. Data Access: `openid`, `.../auth/userinfo.email`, `.../auth/userinfo.profile`.
4. Clients → Create client → **Web application**. Authorized redirect URIs에 위 callback 주소.
5. 만든 Client ID·Client secret을 Supabase → Providers → Google에 넣고 Enabled.

앱은 Android·iOS 모두 브라우저로 Google 로그인을 엽니다(웹 클라이언트 하나면 됩니다).

### Apple

유료 Apple Developer Program(연 129,000원/99달러) 계정이 있어야 합니다. 무료 Apple ID로는 Services ID와 Sign in with Apple 키를 만들 수 없습니다.
가입하면: Certificates, Identifiers & Profiles에서 App ID(Sign in with Apple 켬) → Services ID(Return URL = callback 주소) →
Keys(Sign in with Apple)로 .p8 키를 만들고, Supabase → Providers → Apple에 Services ID와 키로 만든 Secret을 넣습니다.
Apple 키로 만든 Secret은 6개월마다 새로 만들어야 합니다.

### 페이스북

1. [Meta for Developers](https://developers.facebook.com) → 내 앱 → 앱 만들기 → 사용 사례 **"Facebook 로그인으로 사용자 인증 및 정보 요청"**.
2. 사용 사례 → 맞춤 설정에서 `email` 권한을 추가합니다(`public_profile`과 함께 "테스트 준비 완료").
3. Facebook 로그인 → 설정 → **유효한 OAuth 리디렉션 URI**에 callback 주소.
4. 앱 설정 → 기본 설정에서 앱 ID와 앱 시크릿 코드를 복사하고, 개인정보처리방침 URL을 넣습니다.
5. Supabase → Providers → Facebook에 앱 ID(Client ID)와 시크릿을 넣고 Enabled.
6. 개발 모드에서는 앱 역할(관리자·테스터)에 있는 계정만 로그인됩니다. 다른 사람도 쓰게 하려면 앱을 **게시(라이브)**로 바꿉니다.

### 네이버

Supabase가 네이버 공급자를 지원하지 않습니다. 붙이려면 서버 함수로 직접 OAuth를 처리해야 해서 지금은 "준비 중"으로 둡니다.

## 3. 동작 방식

- 기기 DB(Drift)가 원본입니다. 고칠 때마다 `sync_outbox`에 "보낼 변경"이 쌓이고, 로그인하면 올라갑니다.
- 충돌은 기록(여행·일정·엽서·탭 꾸미기) 한 줄 단위로 **마지막에 고친 쪽**이 이깁니다. 서버 트리거가 더 오래된 수정을 무시합니다.
- 받을 때는 서버가 받은 시각(`server_at`) 이후 것만 받습니다. 지운 기록은 `deleted_at`으로 남겨 다른 기기가 지울 수 있게 합니다.
- 사진·영상은 `media` 버킷의 `{여행 id}/{파일 이름}`에 저장합니다. 함께 쓰는 친구도 같은 사진을 봐야 해서 사용자별이 아닌 여행별 경로입니다.
- 처음 로그인할 때 기기와 계정 모두에 여행이 있으면 "기기 데이터를 계정에 합치기" 또는 "계정 데이터 내려받기"를 고릅니다.
- 여행 함께 쓰기: 여행 화면 오른쪽 위 사람 아이콘 → 초대 코드(7일 유효). 친구는 유저 탭 → 초대 코드로 참여.
  만든 사람이 지우면 모두에게서 사라지고, 친구가 지우면 그 친구만 나갑니다.
- 여권 공유: 유저 탭 → 여권 공유를 켜면 코드가 생깁니다. 이름·커버·다녀온 나라·여행 이름만 올라가고 사진·일정은 올라가지 않습니다.
  친구 여권 보기는 로그인하지 않아도 됩니다.
- 탈퇴하면 내가 만든 여행(친구와 함께 쓰던 것 포함), 사진 파일, 프로필, 여권 공유가 서버에서 지워집니다.

## 4. 보안 설정

### 서버(SQL)
`migrations/20261217000000_security_hardening.sql`을 SQL Editor에서 한 번 실행한다(여러 번 실행해도 된다).
- 로그인하지 않은 요청은 테이블을 직접 읽거나 쓸 수 없다(여권 보기만 허용).
- 초대 코드는 최대 7일, 코드 하나로 10명까지. 친구를 내보내면 그 여행의 초대 코드가 모두 무효가 된다.
- 틀린 초대 코드를 15분에 10번 넘게 넣으면 잠시 막는다.
- 지운 일정·엽서·꾸미기는 서버에서도 내용(메모·사진 목록)을 비운다.
- 고친 사람(updated_by)은 서버가 직접 찍고, 먼 미래 시각으로 기록을 잠그지 못하게 한다.
- 사진 저장소(media)는 항상 비공개. 앱은 공개 URL 없이 로그인한 사용자 권한으로만 내려받는다.

`migrations/20261218000000_passport_lookup_limit.sql`도 실행한다.
- 없는 여권 코드를 15분에 20번 넘게 넣으면(계정 또는 IP 기준) 잠시 아무것도 보여주지 않는다. 새 여권 코드는 8자리.

### 앱
- 지운 사진·여행의 파일은 6시간에 한 번 서버 저장소에서도 지운다(내가 만든 여행만, 올린 지 하루 지난 파일만, `lib/sync/storage_cleanup.dart`).
- 사진은 올리기 전에 위치(GPS)·기기 정보(EXIF·XMP·IPTC)를 지운다. 회전 값만 남긴다(`lib/services/metadata_strip.dart`).
- 영상은 압축할 때 메타데이터를 모두 뺀다(`-map_metadata -1`).
- 친구가 고친 기록의 파일 경로가 `media/` 밖을 가리키면 내려받지 않는다.

### 대시보드에서 직접 켤 것
- **Authentication → Sign In / Providers → Email**: Confirm email 켜기, Secure password change 켜기.
- **Authentication → Policies(Password)**: 최소 길이 8, 영문+숫자 요구. (Leaked password protection은 Pro 요금제)
- **Authentication → Rate Limits**: 기본값 유지 또는 더 낮게.
- **Anonymous sign-ins**: 라이브 테스트 때만 켜고 평소에는 끈다(앱은 익명 로그인을 쓰지 않는다).
- **API keys**: 앱에는 publishable(anon) 키만 넣는다. secret(service_role) 키는 앱·GitHub·keys.json 어디에도 두지 않는다.
- **Mapbox·Google 키**: 각 콘솔에서 앱 패키지 이름(Android)·번들 ID(iOS)로 사용처를 제한한다.
