// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get today => '오늘';

  @override
  String get settings => '설정';

  @override
  String get account => '계정';

  @override
  String get notSignedInSubtitle => '로그인하면 다른 기기에서도 같은 할 일을 볼 수 있어요.';

  @override
  String get signInWithGoogle => 'Google 계정으로 로그인';

  @override
  String get linkGoogle => 'Google 계정 연결';

  @override
  String get anonymousAccount => '이름 없는 계정';

  @override
  String get anonymousSubtitle => 'Google 계정에 연결하면 다른 기기에서도 쓸 수 있어요.';

  @override
  String get signOut => '로그아웃';

  @override
  String get syncedToCloud => 'Google 계정에 동기화 중';

  @override
  String get syncedSubtitle => '로그인한 모든 기기에서 같은 할 일을 봐요.';

  @override
  String get deviceOnly => '이 기기에만 저장';

  @override
  String get notifications => '알림';

  @override
  String get allDayReminderTime => '시각 없는 일의 알림';

  @override
  String get allDayReminderTimeSubtitle => '알림을 켠 일 가운데 시각이 없는 것은 이때 울려요.';

  @override
  String get calendarSync => 'Google Calendar로 내보내기';

  @override
  String get calendarSyncSubtitle =>
      '추가하거나 고친 일을 BrioDo 캘린더에 넣어요. 캘린더에서 고친 내용은 앱으로 가져오지 않아요.';

  @override
  String get calendarNoTimeAllday => '시각 없는 일도 종일 일정으로 내보내기';

  @override
  String get language => '언어';

  @override
  String get languageSystem => '시스템 기본';

  @override
  String get addTodo => '할 일 추가';

  @override
  String get editTodo => '할 일 편집';

  @override
  String get fieldNote => '메모';

  @override
  String get fieldPriority => '우선순위';

  @override
  String get fieldReminder => '알림';

  @override
  String get fieldTags => '태그';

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
  String get addSubtask => '하위 작업 추가';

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
  String get recurrenceEndNone => '끝나는 날 없음';

  @override
  String get searchHint => '내용, 메모, 태그 검색';

  @override
  String searchEmpty(String query) {
    return '‘$query’에 맞는 일이 없어요';
  }

  @override
  String get filterAll => '전체';

  @override
  String get noTodos => '남은 일이 없어요';

  @override
  String todosCount(int count) {
    return '$count개';
  }

  @override
  String get statsStreak => '연속';

  @override
  String get statsTotal => '모두';

  @override
  String streakDays(int days) {
    return '$days일';
  }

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
  String get statusBarOngoing => '오늘 남은 일을 알림창에 띄우기';

  @override
  String get statusBarOngoingSubtitle => '남은 수와 가장 먼저 할 일을 소리 없이 보여 줘요.';

  @override
  String get achievements => '배지';

  @override
  String get actionCancel => '취소';

  @override
  String get migrateDialogTitle => '이 기기의 할 일을 옮길까요?';

  @override
  String migrateDialogBody(int count) {
    return '이 기기에 할 일 $count개가 있어요. 계정으로 옮기면 다른 기기에서도 볼 수 있어요.';
  }

  @override
  String get migrateDeclineButton => '옮기지 않고 로그인';

  @override
  String get migrateAcceptButton => '옮기기';

  @override
  String get snackLoginSuccess => '로그인했어요';

  @override
  String snackLoginMigrated(int count) {
    return '로그인하고 할 일 $count개를 옮겼어요';
  }

  @override
  String snackLoginFailed(String detail) {
    return '로그인 실패: $detail';
  }

  @override
  String get snackLogoutSuccess => '로그아웃했어요. 이제 이 기기에 저장해요.';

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

  @override
  String get tabPlan => '달력';

  @override
  String get tabLibrary => '모음';

  @override
  String get tabRecord => '기록';

  @override
  String get tomorrow => '내일';

  @override
  String get yesterday => '어제';

  @override
  String get now => '지금';

  @override
  String get goToday => '오늘로';

  @override
  String get time => '시각';

  @override
  String get noTime => '시각 없음';

  @override
  String get clear => '지우기';

  @override
  String get close => '닫기';

  @override
  String get delete => '삭제';

  @override
  String get save => '저장';

  @override
  String get undo => '실행 취소';

  @override
  String get retry => '다시 시도';

  @override
  String get show => '보기';

  @override
  String get hide => '접기';

  @override
  String get showAll => '모두 보기';

  @override
  String get discard => '버리기';

  @override
  String get discardTitle => '적던 내용을 버릴까요?';

  @override
  String get keepWriting => '계속 쓰기';

  @override
  String get composeHint => '내일 3시 치과';

  @override
  String addAt(String when) {
    return '$when에 추가';
  }

  @override
  String addedNote(String when) {
    return '$when에 추가했어요';
  }

  @override
  String doneNote(String title) {
    return '끝냄: $title';
  }

  @override
  String get deletedNote => '삭제했어요';

  @override
  String movedNote(String when) {
    return '$when 할 일로 옮겼어요';
  }

  @override
  String get markDone => '끝냄';

  @override
  String get markOpen => '다시 하기';

  @override
  String get moveToday => '오늘로';

  @override
  String get moveTomorrow => '내일로 옮기기';

  @override
  String get anytime => '아무 때나';

  @override
  String get byTime => '시각 순';

  @override
  String doneCount(int count) {
    return '끝낸 일 $count';
  }

  @override
  String leftCount(int count) {
    return '$count개 남음';
  }

  @override
  String allDone(int count) {
    return '$count개 모두 끝냄';
  }

  @override
  String get nothingPlanned => '적어 둔 일 없음';

  @override
  String get dayEmptyToday => '오늘은 할 일이 없어요';

  @override
  String get dayEmpty => '이날은 할 일이 없어요';

  @override
  String get dayEmptyBody => '눈금자의 빈 곳을 누르면 그 시각으로 적을 수 있어요.';

  @override
  String overdueCount(int count) {
    return '지난 날에 남은 일 $count개';
  }

  @override
  String overdueMoved(int count) {
    return '$count개를 오늘로 옮겼어요';
  }

  @override
  String rulerLabel(int count) {
    return '하루 눈금자, 시각이 정해진 일 $count개';
  }

  @override
  String get rulerHint => '눈금자를 끌어 시각을 정하세요. 위의 시각을 누르면 직접 입력해요.';

  @override
  String get rulerHintBusy => '점은 그날 이미 있는 일이에요. 눈금자를 끌어 시각을 정하세요.';

  @override
  String get loadFailed => '할 일을 불러오지 못했어요';

  @override
  String get loadFailedBody => '인터넷 연결을 확인하고 다시 시도하세요.';

  @override
  String get saveFailed => '변경한 내용이 계정에 저장되지 않았어요';

  @override
  String get thisWeekend => '이번 주말';

  @override
  String get nextMonday => '다음 주 월요일';

  @override
  String get previousMonth => '이전 달';

  @override
  String get nextMonth => '다음 달';

  @override
  String get noteAndSteps => '메모·하위 작업';

  @override
  String get tagHint => '태그 입력';

  @override
  String tagLimit(int count) {
    return '태그는 $count개까지 붙일 수 있어요';
  }

  @override
  String get recurrenceWeekdays => '평일마다';

  @override
  String get recurrenceYearly => '매년';

  @override
  String recurrenceUntil(String when) {
    return '$when까지';
  }

  @override
  String get reminder1day => '하루 전';

  @override
  String reminderMinutes(int count) {
    return '$count분 전';
  }

  @override
  String reminderOnDay(String time) {
    return '그날 $time';
  }

  @override
  String get reminderBlocked => '알림이 꺼져 있어요. 기기 설정에서 BrioDo 알림을 켜세요.';

  @override
  String channelReminder(String label) {
    return '알림 · $label';
  }

  @override
  String get filterOpen => '남은 일';

  @override
  String get filterDone => '끝낸 일';

  @override
  String get noDone => '아직 끝낸 일이 없어요';

  @override
  String get noRepeating => '반복하는 일이 없어요';

  @override
  String get recordThisWeek => '이번 주에 끝낸 일';

  @override
  String get sameAsLastWeek => '지난주 이맘때와 같음';

  @override
  String moreThanLastWeek(int count) {
    return '지난주 이맘때보다 $count개 많음';
  }

  @override
  String lessThanLastWeek(int count) {
    return '지난주 이맘때보다 $count개 적음';
  }

  @override
  String get statsBest => '가장 긴 연속';

  @override
  String get recentWeeks => '최근 활동';

  @override
  String heatLabel(int weeks, int count) {
    return '최근 $weeks주 동안 $count개 끝냄';
  }

  @override
  String get doneHours => '끝낸 시간대';

  @override
  String peakHour(String range, int count) {
    return '$range에 가장 많이 끝냄 ($count개)';
  }

  @override
  String get recordEmpty => '아직 기록이 없어요';

  @override
  String get recordEmptyBody => '할 일을 끝내면 날짜와 시간대별로 여기에 쌓여요.';

  @override
  String get badgeEarned => '받은 배지';

  @override
  String get badgeLocked => '아직 받지 않은 배지';

  @override
  String badgeNew(String name) {
    return '새 배지: $name';
  }

  @override
  String get look => '화면';

  @override
  String get tasks => '할 일';

  @override
  String get fieldColor => '색';

  @override
  String get colorMint => '민트';

  @override
  String get colorSky => '하늘';

  @override
  String get colorIris => '아이리스';

  @override
  String get colorPeach => '복숭아';

  @override
  String get colorStone => '돌';

  @override
  String get completeDeletes => '끝내면 바로 삭제';

  @override
  String get completeDeletesBody => '켜면 끝낸 일이 목록과 기록에 남지 않아요.';

  @override
  String get calendarDenied => '캘린더 권한을 받지 못해 켜지 못했어요';

  @override
  String calendarFailed(String detail) {
    return '캘린더를 연결하지 못했어요: $detail';
  }

  @override
  String get calendarLastFailed => '마지막 내보내기가 실패했어요. 껐다가 다시 켜면 다시 연결해요.';

  @override
  String get importFailed => '로그인했지만 기기의 할 일은 옮기지 못했어요. 로그아웃하면 그대로 남아 있어요.';

  @override
  String get accountData => '데이터';

  @override
  String get deleteAccountTitle => '계정과 데이터 삭제';

  @override
  String get deleteAccountBody => '계정에 저장된 할 일을 모두 지우고 계정을 없애요. 되돌릴 수 없어요.';

  @override
  String get deleteAccountConfirm => '모두 삭제';

  @override
  String get deleteAccountDone => '계정과 데이터를 삭제했어요';

  @override
  String deleteAccountFailed(String detail) {
    return '삭제하지 못했어요: $detail';
  }

  @override
  String get privacyPolicy => '개인정보처리방침';

  @override
  String get licenses => '오픈소스 라이선스';

  @override
  String get onboardExample => '금요일 저녁 7시 가족 식사';

  @override
  String get onboardTitle => '적으면 제시각에 놓여요';

  @override
  String get onboardBody =>
      '날짜와 시각을 문장에 섞어 쓰세요. 로그인하지 않아도 쓸 수 있고, 할 일은 이 기기에 저장돼요.';

  @override
  String nextUp(String time, String title) {
    return '다음 $time $title';
  }

  @override
  String badgesNew(int count) {
    return '새 배지 $count개';
  }
}
