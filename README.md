# ExerCheck
운동 목표 설정 및 운동 기록용 타이머 어플리케이션 <br>
https://checkbike-331c8.firebaseapp.com/

<img src="https://github.com/user-attachments/assets/aaa9479b-9058-4f49-9da9-20fbdd9941aa" width="200" height="200"/>

## 운영 웹 배포

기존 화면을 유지하는 배포 과정은 [웹 빌드 안내](tool/hosting/README.md)를 따릅니다. Firebase Hosting 대상은 `build/hosting`입니다.

## 복원 중인 Flutter 앱 실행하기

Flutter 3.29.0과 Dart 3.7.0으로 빌드를 확인했습니다. 기존 기록을 보려면 운동할 때 사용한 Google 계정으로 로그인하세요.

```sh
flutter pub get
flutter test
flutter build web --release --no-web-resources-cdn
```

웹에서는 Firebase Hosting의 공개 앱 설정을 가져옵니다. 일반 로컬 개발 서버에서는 Firebase 프로젝트 설정의 웹 앱 API 키를 `--dart-define=FIREBASE_WEB_API_KEY=...`로 전달할 수 있습니다. Android와 iOS용 설정은 이 소스에서 비어 있어 별도 구성이 필요합니다.

- 체중은 `weights/{uid}/records/{yyyy-MM-dd}`에서 날짜 내림차순으로 7개씩 읽습니다. 그래프를 열면 최근 7건을, 좌우 전환을 마치면 해당 구간을 서버에 한 번 요청합니다. 현재 구간의 그래프와 목록은 같은 응답을 사용하고 이전 구간의 시작 커서만 보관합니다. 마지막 구간이 정확히 7건이면 한 번의 빈 응답으로 끝을 확인합니다. 같은 날 값을 다시 저장하면 당일 기록을 업데이트합니다.
- 운동은 `exercises/{uid}/sessions`를 한 번 구독해 홈과 달력에서 공유합니다. 미종료, 시간 역전, 24시간 이상, 표기 시간과 실제 경과 시간이 맞지 않는 기록은 통계에서 제외합니다. 종료할 때 타이머가 4시간 이상이면 실제 운동 시간을 분 단위로 받습니다.
- 웹 미리보기는 빌드 후 `firebase hosting:channel:deploy review --project checkbike-331c8`으로 만들 수 있습니다. 미리보기에서도 로그인한 사용자의 실제 데이터에 연결됩니다.

# 구동 화면
<img src="https://github.com/user-attachments/assets/ecc26693-a9d0-45b7-a2d5-2eb75704ab1e" width="270" height="480"/>
<img src="https://github.com/user-attachments/assets/99f1ce05-99e3-4663-bb16-6b401eaff966" width="270" height="480"/>
<img src="https://github.com/user-attachments/assets/3fa7bc89-33b7-4a81-b1bd-6167145f45ba" width="270" height="480"/>
<img src="https://github.com/user-attachments/assets/5326a20c-fa25-4107-8a89-8b0a23cd9d1b" width="270" height="480"/>
<img src="https://github.com/user-attachments/assets/cb51efaf-4dcd-4b36-88e5-860a5fa3c31a" width="270" height="480"/>
