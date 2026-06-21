# 🍱 칼로리 스냅 (Calorie Snap)

음식 사진을 찍으면 **AI가 칼로리를 계산해주는** 스마트폰 앱입니다.
냉장고 사진으로 레시피를 추천해주는 앱처럼 "사진 → AI 분석 → 결과" 흐름을 쓰되,
결과를 **레시피 대신 칼로리**로 보여줍니다.

- 📷 카메라로 음식 촬영 또는 갤러리에서 선택
- 🤖 Claude Vision AI 가 음식 종류·양·칼로리·영양소(탄·단·지)를 추정
- 🔢 음식별 칼로리 + 전체 합계 표시
- 📒 분석 결과를 오늘 식단으로 저장 (기기에 보관)
- 🍽️ 끼니(아침/점심/저녁/간식) 구분 기록
- 🎯 하루 목표 칼로리 설정 & 진행률 추적
- 📊 최근 7일 칼로리 통계 그래프

## 기술 구성

| 부분 | 사용 기술 |
|---|---|
| 앱 | Flutter (iOS / Android) |
| AI | Anthropic Claude Vision API (`claude-haiku-4-5`) |

## API 키 발급 (먼저 준비)
1. https://console.anthropic.com 에서 회원가입
2. **API Keys** 메뉴에서 키 발급 (`sk-ant-...` 형태)
3. 신규 계정은 보통 무료 체험 크레딧($5)이 있어, 사진 약 1,000장 분석 가능

> 💡 키는 **앱 실행 후 화면 안에서 직접 입력**합니다 (우측 상단 ⚙️ 설정).
> 소스코드에 키를 넣지 않으므로 안전하고, 자동 빌드(APK)도 가능합니다.
>
> 💡 **비용 안내**: 사진 1장 분석은 약 5원 수준입니다. Claude 구독(Pro/Max)과 API 요금은
> 별개이므로, API 사용량은 Console 계정 기준으로 별도 과금됩니다.

## 앱 테스트하는 방법 (택1)

### 방법 A — 안드로이드폰 (Flutter 설치 불필요, 가장 쉬움)
1. 깃허브 저장소 → **Actions** 탭 → **Build Android APK** → **Run workflow** 실행
   (이 브랜치에 푸시될 때도 자동으로 빌드됩니다)
2. 빌드가 끝나면 실행 결과 하단 **Artifacts** 에서 `calorie-snap-apk` 다운로드
3. 압축을 풀어 나온 `app-debug.apk` 를 안드로이드폰으로 옮겨 설치
   (설정에서 "출처를 알 수 없는 앱 설치" 허용 필요)
4. 앱 실행 → 우측 상단 ⚙️ → API 키 입력 → 사진 분석 시작

### 방법 B — 내 컴퓨터에서 직접 실행 (코드 수정하며 개발)
```bash
# 1. Flutter 설치: https://docs.flutter.dev/get-started/install
flutter doctor

# 2. 저장소 클론 후 폴더 안에서
flutter create .     # android/ios 폴더 생성 (lib/pubspec 는 유지됨)
flutter pub get
flutter run          # 에뮬레이터 또는 USB 연결한 실기기에서 실행
```
실행 후 앱 안에서 ⚙️ 로 API 키를 입력하면 됩니다. (카메라는 실기기에서 동작)

> **iOS 로 빌드할 때만** `ios/Runner/Info.plist` 에 카메라 권한 문구 추가:
> ```xml
> <key>NSCameraUsageDescription</key>
> <string>음식 사진을 찍어 칼로리를 분석합니다.</string>
> <key>NSPhotoLibraryUsageDescription</key>
> <string>갤러리에서 음식 사진을 선택해 칼로리를 분석합니다.</string>
> ```

## 프로젝트 구조

```
lib/
├── main.dart                    # 앱 진입점
├── models/
│   ├── food_result.dart         # AI 분석 결과 모델
│   └── meal_record.dart         # 식단 기록 + 끼니 구분 모델
├── services/
│   ├── api_key_store.dart       # API 키 저장 (앱 내 입력)
│   ├── calorie_service.dart     # Claude Vision API 호출
│   └── meal_storage.dart        # 기록·목표 저장 (shared_preferences)
└── screens/
    ├── main_scaffold.dart       # 하단 탭 (촬영 / 기록 / 통계)
    ├── home_screen.dart         # 촬영 + 분석 + 끼니 선택 + 저장
    ├── api_key_screen.dart      # API 키 입력 화면
    ├── history_screen.dart      # 식단 기록 + 목표 진행률
    └── stats_screen.dart        # 최근 7일 칼로리 그래프
```

CI: `.github/workflows/build-apk.yml` — 안드로이드 APK 자동 빌드

## 다음 단계 아이디어
- 월간 통계 / 칼로리 추세 분석
- 영양소 목표 설정 & 비율 그래프
- API 키 보호를 위한 백엔드 서버 추가 (앱 배포 시 권장)

---
⚠️ 표시되는 칼로리는 정확한 측정값이 아니라 AI의 합리적인 **추정치**입니다.
