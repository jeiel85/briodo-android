// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get appTitle => 'BrioDo';

  @override
  String get today => '오늘';

  @override
  String get settings => '설정';

  @override
  String get account => '계정';

  @override
  String get storage => '저장 방식';

  @override
  String get notSignedIn => '로그인 안 됨';

  @override
  String get notSignedInSubtitle => '일정은 이 기기에만 저장됩니다. Google 로그인 시 동기화 가능.';

  @override
  String get signInWithGoogle => 'Google 계정으로 로그인';

  @override
  String get linkGoogle => 'Google 계정 연결';

  @override
  String get anonymousAccount => '익명 계정 (v1.1.17 이전 사용자)';

  @override
  String get anonymousSubtitle => 'Google 계정으로 연결하면 다른 기기에서도 사용할 수 있어요.';

  @override
  String get signOut => '로그아웃';

  @override
  String get syncedToCloud => 'Google 계정에 동기화 중';

  @override
  String get syncedSubtitle => '여러 기기에서 같은 일정을 볼 수 있어요.';

  @override
  String get deviceOnly => '이 기기에만 저장';

  @override
  String get deviceOnlySubtitle => '로그인하지 않아도 일정 추가/편집이 가능합니다.';

  @override
  String get notifications => '알림';

  @override
  String get allDayReminderTime => '종일 일정 알림 시각';

  @override
  String get allDayReminderTimeSubtitle => '시간이 지정되지 않은 일정의 알림이 발송될 시각';

  @override
  String get calendarSync => 'Google Calendar 동기화';

  @override
  String get calendarSyncSubtitle =>
      '할 일을 Google Calendar에 BrioDo 캘린더로 양방향 동기화';

  @override
  String get calendarNoTimePolicy => '시간 없는 일정';

  @override
  String get calendarNoTimeAllday => '종일 일정으로 동기화';

  @override
  String get calendarNoTimeSkip => '동기화 안 함';

  @override
  String get language => '언어';

  @override
  String get languageSystem => '시스템 기본';

  @override
  String get languageKorean => '한국어';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageJapanese => '日本語';

  @override
  String get languageChinese => '中文';

  @override
  String get noTodosToday => '오늘 할 일이 없어요\n+ 버튼으로 추가하세요';

  @override
  String get noTodosOnDate => '이 날짜에 할 일이 없어요';

  @override
  String errorPrefix(String detail) {
    return '오류: $detail';
  }

  @override
  String get addTodo => '할 일 추가';

  @override
  String get editTodo => '할 일 편집';

  @override
  String get fieldText => '내용';

  @override
  String get fieldTextHint => '예: 운동 30분';

  @override
  String get fieldNote => '메모 (선택)';

  @override
  String get fieldAllDay => '종일';

  @override
  String get fieldClearTime => '시간 지우기';

  @override
  String get fieldPriority => '우선순위';

  @override
  String get fieldReminder => '알림';

  @override
  String get fieldTags => '태그 (쉼표 구분)';

  @override
  String get fieldTagsHint => '예: 운동, 건강';

  @override
  String get noTimeNoReminderHint => '시간 미지정 시 일정 시각이 없어 알림이 예약되지 않을 수 있어요.';

  @override
  String get priorityLow => '낮음';

  @override
  String get priorityMedium => '보통';

  @override
  String get priorityHigh => '높음';

  @override
  String get priorityUrgent => '긴급';

  @override
  String get reminderNone => '없음';

  @override
  String get reminderAtTime => '정각';

  @override
  String get reminder10min => '10분 전';

  @override
  String get reminder30min => '30분 전';

  @override
  String get reminder1hour => '1시간 전';

  @override
  String get fieldSubtasks => '하위 작업';

  @override
  String get addSubtask => '하위 작업 추가';

  @override
  String get subtaskHint => '내용 입력 후 Enter';

  @override
  String get fieldRecurrence => '반복';

  @override
  String get recurrenceNone => '반복 안 함';

  @override
  String get recurrenceDaily => '매일';

  @override
  String get recurrenceWeekly => '매주';

  @override
  String get recurrenceMonthly => '매월';

  @override
  String get recurrenceEnd => '반복 종료일';

  @override
  String get recurrenceEndNone => '무기한';

  @override
  String subtaskProgress(int done, int total) {
    return '$done/$total';
  }

  @override
  String get search => '검색';

  @override
  String get searchHint => '내용, 메모, 태그';

  @override
  String get searchEmpty => '결과가 없어요';

  @override
  String get allView => '전체 보기';

  @override
  String get lists => '태그별';

  @override
  String get stats => '통계';

  @override
  String get filterAll => '전체';

  @override
  String get filterMonth => '이번 달';

  @override
  String get filterWeek => '이번 주';

  @override
  String get noTodos => '할 일이 없어요';

  @override
  String get noTags => '태그가 없어요';

  @override
  String todosCount(int count) {
    return '$count개';
  }

  @override
  String get statsThisWeek => '이번 주';

  @override
  String get statsThisMonth => '이번 달';

  @override
  String get statsStreak => '연속';

  @override
  String get statsTotal => '전체 완료';

  @override
  String get statsContribution => '최근 활동';

  @override
  String get statsCompleted => '완료';

  @override
  String streakDays(int days) {
    return '$days일';
  }

  @override
  String get onboardTitle1 => 'BrioDo에 오신 걸 환영해요';

  @override
  String get onboardBody1 => '캘린더 위에 그대로 펼쳐지는, 가볍고 빠른 할 일 앱.';

  @override
  String get onboardTitle2 => '캘린더가 곧 목록';

  @override
  String get onboardBody2 => '월/주 보기에서 일정 옆 dot 한 번에 흐름을 확인하세요.';

  @override
  String get onboardTitle3 => '원할 때만 동기화';

  @override
  String get onboardBody3 => '로그인 없이도 OK. 나중에 Google 로그인하면 다른 기기와 자동으로 이어집니다.';

  @override
  String get onboardTitle4 => '알림과 통계';

  @override
  String get onboardBody4 => '마감 알림, 연속일, 업적 — 꾸준한 사람을 위한 도구를 곁들였어요.';

  @override
  String get onboardSkip => '건너뛰기';

  @override
  String get onboardNext => '다음';

  @override
  String get onboardStart => '시작하기';

  @override
  String get themeMode => '테마';

  @override
  String get themeSystem => '시스템 기본';

  @override
  String get themeLight => '라이트';

  @override
  String get themeDark => '다크';

  @override
  String get fontSize => '글자 크기';

  @override
  String get fontSizeSmall => '작게';

  @override
  String get fontSizeMedium => '기본';

  @override
  String get fontSizeLarge => '크게';

  @override
  String get fontSizeXLarge => '더 크게';

  @override
  String get defaultView => '기본 화면';

  @override
  String get viewDate => '캘린더';

  @override
  String get viewAll => '전체';

  @override
  String get viewLists => '태그';

  @override
  String get completeMode => '완료 처리';

  @override
  String get completeToggle => '상태 전환';

  @override
  String get completeDelete => '즉시 삭제';

  @override
  String get statusBarOngoing => '상태바 상주 알림';

  @override
  String get statusBarOngoingSubtitle => '오늘 할 일 개수를 상태바에 계속 표시';

  @override
  String get achievements => '업적';

  @override
  String get actionCancel => '취소';

  @override
  String get actionAdd => '추가';

  @override
  String get actionSave => '저장';

  @override
  String get migrateDialogTitle => '기기 일정을 옮길까요?';

  @override
  String migrateDialogBody(int count) {
    return '현재 기기에 저장된 일정 $count개가 있어요.\nGoogle 계정으로 옮기면 다른 기기에서도 같은 일정을 볼 수 있습니다.';
  }

  @override
  String get migrateDeclineButton => '아니요, 그냥 로그인';

  @override
  String get migrateAcceptButton => '옮기기';

  @override
  String get snackLoginSuccess => '로그인됐어요.';

  @override
  String snackLoginMigrated(int count) {
    return '로그인됐어요. 일정 $count개를 Google 계정으로 옮겼습니다.';
  }

  @override
  String snackLoginFailed(String detail) {
    return '로그인 실패: $detail';
  }

  @override
  String get snackLogoutSuccess => '로그아웃됐어요. 다시 로컬 저장으로 돌아갑니다.';

  @override
  String snackLogoutFailed(String detail) {
    return '로그아웃 실패: $detail';
  }

  @override
  String get webNoGoogleLogin =>
      '웹에서는 아직 Google 로그인이 지원되지 않습니다. 모바일 앱에서 사용해 주세요.';

  @override
  String get smartInputSettings => '자연어 해석';

  @override
  String get smartInputEngine => '해석 방식';

  @override
  String get smartInputEngineLocal => '기본 규칙';

  @override
  String get smartInputEngineOndevice => '기기 내 AI 모델';

  @override
  String get modelStatus => '모델 상태';

  @override
  String get modelStatusNotDownloaded => '받지 않음';

  @override
  String modelStatusDownloading(String progress, String speed) {
    return '$progress% · $speed MB/s';
  }

  @override
  String get modelStatusReady => '사용 가능';

  @override
  String get modelDownloadUrl => '모델 파일 주소';

  @override
  String get modelDownloadUrlHint => 'https://…/model.litertlm';

  @override
  String get modelDownloadButton => '모델 받기';

  @override
  String get modelDeleteButton => '모델 삭제';

  @override
  String get modelDownloadCancelButton => '받기 취소';

  @override
  String get modelHardwareWarning =>
      '기기 성능에 따라 해석에 몇 초가 걸릴 수 있어요. 모델이 실패하면 기본 규칙으로 대신해요.';

  @override
  String smartParsingError(String detail) {
    return '스마트 분석 오류: $detail';
  }

  @override
  String get aiIntro => '입력한 문장을 기기 안의 AI 모델이 해석해요. 내용은 기기 밖으로 나가지 않아요.';

  @override
  String get aiModelChoose => '모델';

  @override
  String aiModelLightDesc(String size) {
    return '가볍고 빠름 · $size';
  }

  @override
  String aiModelAccurateDesc(String size) {
    return '더 정확함 · $size · 램 8GB 이상 권장';
  }

  @override
  String get aiModelCustom => '직접 입력';

  @override
  String get aiModelCustomDesc => '.litertlm 파일 주소로 받기';

  @override
  String get modelStatusVerifying => '파일 확인 중…';

  @override
  String modelDownloadButtonSized(String size) {
    return '모델 받기 ($size)';
  }

  @override
  String get modelDownloadNote => 'Wi-Fi에서 받는 것을 권장해요. 받는 동안 앱을 닫지 마세요.';

  @override
  String get modelDeleteConfirmTitle => '모델을 삭제할까요?';

  @override
  String get modelDeleteConfirmBody => '기기에서 모델 파일을 지워요. 다시 쓰려면 새로 받아야 해요.';

  @override
  String get modelErrInvalidUrl => '.litertlm 파일 주소를 입력하세요.';

  @override
  String modelErrHttp(String detail) {
    return '서버에서 파일을 받지 못했어요 ($detail).';
  }

  @override
  String get modelErrNetwork => '연결이 끊겼어요. 다시 누르면 이어서 받아요.';

  @override
  String get modelErrChecksum => '받은 파일이 손상되어 지웠어요. 다시 받아 주세요.';

  @override
  String get modelErrStorage => '파일을 저장하지 못했어요. 저장 공간을 확인하세요.';

  @override
  String get aiTestTitle => '해석 시험';

  @override
  String get aiTestHint => '내일 오후 3시 치과 예약';

  @override
  String get aiTestRun => '해석해 보기';

  @override
  String get aiTestRunning => '해석 중…';

  @override
  String aiTestTook(String seconds) {
    return '$seconds초 걸림';
  }

  @override
  String aiTestFailed(String detail) {
    return '모델이 해석하지 못해 기본 규칙 결과를 보여 드려요 ($detail).';
  }

  @override
  String get aiErrUnsupported => '이 기기에서는 AI 모델을 실행할 수 없어요.';

  @override
  String get aiInterpreted => 'AI 해석';

  @override
  String get aiTestTitleLabel => '제목';

  @override
  String get aiTestDateLabel => '날짜';

  @override
  String get aiTestTimeLabel => '시간';

  @override
  String get aiTestTagsLabel => '태그';
}
