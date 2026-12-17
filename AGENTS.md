# 마실 앱

마실 웹을 웹뷰로 띄우는 Flutter 앱(`app/`)과 서비스 전체의 설계 문서(`docs/`).

함께 보는 저장소: 백엔드 `Mashil-Back`, 웹 `Mashil-Front` (로컬 `Mashil-web`)

## 작업 규칙

- 답변, PR 제목과 본문: 한국어. 커밋 메시지: 영어 `영역: 요약`
- 커밋, push, PR: 사용자가 요청했을 때만. main 에 직접 커밋하지 않고 `origin/main` 에서 새 브랜치
- PR 병합, 운영 배포, 운영 데이터 변경: 그 건에 대한 사용자 승인 필요. 지난번 승인은 이번 승인이 아님
- 동작을 바꾸는 작업: 실패하는 테스트 먼저 → 최소 구현 → 정리. 테스트 이름은 동작을 설명
- 통과시키려고 기대값을 고치거나 테스트를 지우지 않기. 기대가 낡았으면 이유를 PR 에 적기
- 보고: 확인한 것과 확인하지 못한 것을 나눠 적기
- 공개 저장소. 키, 토큰, 비밀번호, 개인 이메일, 리소스 ID 를 커밋하지 않기

## 어디를 고칠지

- 화면과 문구: 대부분 웹 저장소. 앱을 새로 내지 않아도 반영
- 이 저장소: 웹뷰 설정, JS 브리지, 위치, 공유, 딥링크, 로그인, 시작 화면
- 요구사항: `docs/01-requirements.md`. 동작을 바꾸면 문서도 함께

## 검사

`app/` 에서 실행. Flutter 버전은 `README.md` 의 "개발 환경" 참고

```bash
flutter analyze
flutter test
flutter test test/파일 --plain-name "이름"
```

## 에뮬레이터 확인

```bash
flutter build apk --debug --dart-define-from-file=env/staging.json   # 개발 서버에 연결
emulator -avd <이름> -read-only -no-snapshot-save                     # 변경이 저장되지 않는 모드
```

- 설치된 앱이 출시 빌드면 디버그 빌드와 서명이 달라 덮어쓸 수 없음. `-read-only` 로 켠 에뮬레이터에서만 지우고 설치
- 디버그 빌드는 `adb forward` 로 웹뷰 개발자 도구에 연결 가능
- 개발 서버에서 일부러 오류를 내는 시험은 Sentry 알림이 감. 먼저 알리기
- 글꼴 배율, 뒤로 키, 위치 권한, 출시 빌드의 코드 축소는 기기에서만 드러남. 확인하지 못했으면 보고에 적기
- `env/*.json` 은 커밋하지 않음 (`example.json` 제외)
