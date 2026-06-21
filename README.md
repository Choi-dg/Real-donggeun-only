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

## 시작하기

### 1. Flutter 설치
[Flutter 공식 설치 가이드](https://docs.flutter.dev/get-started/install)를 따라 Flutter SDK 를 설치하세요.
설치 확인:
```bash
flutter doctor
```

### 2. API 키 발급
1. https://console.anthropic.com 에서 회원가입
2. **API Keys** 메뉴에서 키 발급 (`sk-ant-...` 형태)
3. 신규 계정은 보통 무료 체험 크레딧($5)이 있어, 사진 약 1,000장 분석 가능

> 💡 **비용 안내**: 사진 1장 분석은 약 5원 수준입니다. Claude 구독(Pro/Max)과 API 요금은
> 별개이므로, API 사용량은 Console 계정 기준으로 별도 과금됩니다.

### 3. API 키 설정
`lib/secrets.example.dart` 를 복사해 `lib/secrets.dart` 를 만들고 키를 넣으세요:
```dart
const String anthropicApiKey = 'sk-ant-여기에-본인-키-입력';
```
> `lib/secrets.dart` 는 `.gitignore` 에 등록되어 깃허브에 올라가지 않습니다.

### 4. 플랫폼 폴더 생성
이 저장소에는 `lib/` 코드만 들어있습니다. 안드로이드/iOS 실행에 필요한 폴더를
아래 명령으로 한 번 생성하세요 (기존 `lib/`, `pubspec.yaml` 은 덮어쓰지 않습니다):
```bash
flutter create .
```

### 5. 카메라 권한 설정
**iOS** — `ios/Runner/Info.plist` 에 추가:
```xml
<key>NSCameraUsageDescription</key>
<string>음식 사진을 찍어 칼로리를 분석합니다.</string>
<key>NSPhotoLibraryUsageDescription</key>
<string>갤러리에서 음식 사진을 선택해 칼로리를 분석합니다.</string>
```
**Android** — 최소 SDK 21 이상이면 별도 설정 없이 동작합니다. (필요 시 `android/app/build.gradle` 의 `minSdkVersion` 확인)

### 6. 의존성 설치 & 실행
```bash
flutter pub get
flutter run
```
(실기기 또는 에뮬레이터를 연결한 상태에서 실행하세요. 카메라 기능은 실기기에서 동작합니다.)

## 프로젝트 구조

```
lib/
├── main.dart                    # 앱 진입점
├── secrets.dart                 # API 키 (gitignore 됨)
├── secrets.example.dart         # API 키 설정 예시
├── models/
│   ├── food_result.dart         # AI 분석 결과 모델
│   └── meal_record.dart         # 식단 기록 + 끼니 구분 모델
├── services/
│   ├── calorie_service.dart     # Claude Vision API 호출
│   └── meal_storage.dart        # 기록·목표 저장 (shared_preferences)
└── screens/
    ├── main_scaffold.dart       # 하단 탭 (촬영 / 기록 / 통계)
    ├── home_screen.dart         # 촬영 + 분석 + 끼니 선택 + 저장
    ├── history_screen.dart      # 식단 기록 + 목표 진행률
    └── stats_screen.dart        # 최근 7일 칼로리 그래프
```

## 다음 단계 아이디어
- 월간 통계 / 칼로리 추세 분석
- 영양소 목표 설정 & 비율 그래프
- API 키 보호를 위한 백엔드 서버 추가 (앱 배포 시 권장)

---
⚠️ 표시되는 칼로리는 정확한 측정값이 아니라 AI의 합리적인 **추정치**입니다.
