# BrioDo — Play Store 등록 정보

> 3.0.1 기준. 2026-12-28에 데이터 보안은 검토 제출, 한국어 글과 그림은 Play Console 임시보관함에만 저장했다.
> 등록정보는 모든 사용자에게 보이므로 프로덕션이 3.x가 될 때 함께 게시한다. 영어 등록정보는 아직 만들지 않았다

---

## 앱 이름
`BrioDo`

## 개발자 이름
`jeiel85` (또는 개인 이름)

---

## 짧은 설명 (80자 이내)

**한국어**
> 문장으로 적으면 하루 눈금자의 제 시각에 놓이는 할 일 앱입니다.

**영어**
> Type a sentence and your task lands on its time on a one-day ruler.

---

## 전체 설명 (4000자 이내)

### 한국어

날짜와 시각을 문장에 섞어 적으세요. "금요일 저녁 7시 가족 식사"라고 쓰면 할 일이 금요일 19:00에 놓입니다.

하루 눈금자
- 할 일이 제 시각에 서고, 바늘이 지금을 가리킵니다.
- 눈금자를 끌어 시각을 정합니다. 그날 이미 있는 일이 함께 보입니다.

문장 입력
- 한국어, 영어, 일본어, 중국어 문장에서 날짜, 시각, 반복, 우선순위, 태그를 읽습니다.
- 읽은 부분을 글자 위에 표시합니다. 잘못 읽으면 한 번 눌러 되돌립니다.
- 원하면 기기 안에서 도는 AI 모델을 받아 더 자유로운 문장을 해석합니다.

그 밖에
- 정각부터 하루 전까지의 알림, 매일·평일·매주·매월·매년 반복
- 하위 작업, 메모, 태그, 검색
- 끝낸 날과 시간대를 보여 주는 기록
- 오늘 할 일과 추가 버튼이 있는 홈 위젯
- Google Calendar로 내보내기(한 방향)
- 다크 모드와 다섯 가지 색

로그인하지 않아도 쓸 수 있고, 할 일은 기기에 저장됩니다. Google 계정으로 로그인하면 여러 기기에서 같은 할 일을 봅니다.

### English

Put the day and time right in the sentence. Write "Family dinner Friday 7pm" and the task lands on Friday at 19:00.

One-day ruler
- Tasks stand at their time, and a needle marks now.
- Drag the ruler to set a time, with that day's other tasks in view.

Sentence input
- Reads dates, times, repeats, priority and tags in Korean, English, Japanese and Chinese.
- Highlights what it read. One tap undoes a wrong guess.
- Optionally download an AI model that runs on your device for freer sentences.

Also
- Reminders from on time to one day before; daily, weekday, weekly, monthly and yearly repeats
- Steps, notes, tags and search
- A record of the days and hours you finish things
- A home widget with today's tasks and an add button
- Export to Google Calendar (one way)
- Dark mode and five colors

No sign-in needed; tasks are saved on your device. Sign in with Google to see the same tasks on your other devices.

---

## 그림

`docs/icon-512.png`, `docs/featured-graphic.png`, 휴대전화 `docs/screenshots/01~06`(1080×1920), 태블릿 `tablet_01~02`(1920×1080).
`flutter test tools/shots_test.dart --dart-define=OUT=<폴더>`로 다시 뽑는다.

## 카테고리
**생산성 (Productivity)**

## 콘텐츠 등급
전체이용가 (Everyone)

## 가격
무료 (Free)

---

## Data Safety 섹션 작성 가이드

Play Console → 앱 콘텐츠 → 데이터 보안

### 수집하는 데이터
| 데이터 유형 | 항목 | 목적 | 필수 여부 |
|------------|------|------|----------|
| 개인 정보 | 이메일 주소, 이름 | 계정 관리 | 선택 (로그인 시) |
| 개인 정보 | 사용자 ID | 계정 관리, 분석 | 선택 (로그인 시) |
| 앱 활동 | 할 일 내용(사용자 제작 콘텐츠) | 앱 기능 | 선택 (로그인 시 서버 저장) |
| 앱 활동 | 앱 상호작용 | 분석 | 예 (Firebase Analytics) |
| 기기 또는 기타 ID | 앱 설치 ID, 광고 ID(3.0.0까지. 그 버전이 모든 트랙에서 내려간 뒤에 뺀다) | 분석 | 예 (Firebase Analytics) |
| 위치 | 대략적인 위치(IP 기준) | 분석 | 예 (Firebase Analytics) |

캘린더 일정(앱 기능, 선택)과 비정상 종료 로그·기타 성능 데이터(분석)는 전부터 신고돼 있어 그대로 둔다.

### 보안 관행
- [x] 데이터 전송 암호화 (HTTPS/TLS)
- [x] 데이터 삭제 요청 가능

---

## 개인정보처리방침 URL
`https://jeiel85.github.io/briodo-android/privacy-policy.html`
