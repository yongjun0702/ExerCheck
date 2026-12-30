# 기존 웹앱을 유지하는 웹 배포

2024년 11월 27일에 배포한 화면의 전체 Dart 소스가 사라져, 웹에서는 해당 버전의 공개 파일을 기준으로 빌드합니다. Flutter 기본 진입점은 복원 작업용입니다. 기본 빌드를 바로 Hosting에 올리면 기존 화면이 교체됩니다.

1. 원본 Firebase Hosting 버전에서 서비스 워커와 리소스 목록의 파일을 내려받아 별도 폴더에 보관합니다. 운영 프로젝트의 Cloud Shell에서는 `~/weight-check-57263d/original-web`에 있습니다. 빌드 도구가 원본 main.dart.js의 SHA-256과 리소스별 무결성을 확인합니다.
2. Flutter 3.29.0에서 아래 명령을 실행합니다. 이전 산출물이 없는 새 디렉터리를 사용합니다.

```sh
flutter pub get
flutter build web --release --no-web-resources-cdn --target=lib/weight_web.dart --base-href=/weights/ --pwa-strategy=none
python3 tool/hosting/build.py "$BASE" build/web build/hosting
node --check build/hosting/main.dart.js
node tool/hosting/check_timer.cjs build/hosting/main.dart.js
firebase hosting:channel:deploy review --project checkbike-331c8 --no-authorized-domains
```

Flutter는 빌드마다 필요한 아이콘만 폰트에 남깁니다. 다른 빌드의 폰트가 캐시에 남으면 운동 시작과 몸무게 입력 등의 아이콘이 사라질 수 있습니다. 빌드 도구는 원본 아이콘 폰트를 검증하고 폰트와 폰트 목록의 파일명에 각각 내용 해시를 붙여 서비스 워커에 등록합니다. 배포 후 기존 브라우저에서 캐시 삭제 없이 두 아이콘이 표시되는지 확인합니다.

체중 화면은 같은 출처의 Firebase 인증 세션을 사용합니다. 첫 진입 및 좌우 이동이 끝날 때마다 서버에서 7건씩 읽습니다. 현재 체중과 최근 변화량은 최신 페이지 기준이며 측정일 사이 빈 날짜를 추가하지 않습니다. 테스트 전용 에뮬레이터나 사용자 식별자는 포함하지 않습니다.

타이머를 4시간 이상 켜 놓으면 종료 시 실제 운동 시간을 확인합니다. 계속 운동을 누르면 저장하지 않습니다. 시작 시각과 입력한 분으로 종료 시각을 계산해 기존 저장 함수에 넘깁니다. 원본 JS에 의존하는 결합 부분은 빌드 시에만 적용하며 다른 버전에서는 빌드가 중단됩니다. 최신 원본을 찾으면 해당 Dart 화면으로 통합하고 이 절차를 제거하세요.
