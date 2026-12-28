import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ja.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('ja'),
    Locale('ko'),
    Locale('zh'),
  ];

  /// No description provided for @today.
  ///
  /// In ko, this message translates to:
  /// **'오늘'**
  String get today;

  /// No description provided for @settings.
  ///
  /// In ko, this message translates to:
  /// **'설정'**
  String get settings;

  /// No description provided for @account.
  ///
  /// In ko, this message translates to:
  /// **'계정'**
  String get account;

  /// No description provided for @notSignedInSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'로그인하면 다른 기기에서도 같은 할 일을 볼 수 있어요.'**
  String get notSignedInSubtitle;

  /// No description provided for @signInWithGoogle.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정으로 로그인'**
  String get signInWithGoogle;

  /// No description provided for @linkGoogle.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정 연결'**
  String get linkGoogle;

  /// No description provided for @anonymousAccount.
  ///
  /// In ko, this message translates to:
  /// **'이름 없는 계정'**
  String get anonymousAccount;

  /// No description provided for @anonymousSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정에 연결하면 다른 기기에서도 쓸 수 있어요.'**
  String get anonymousSubtitle;

  /// No description provided for @signOut.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃'**
  String get signOut;

  /// No description provided for @syncedToCloud.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정에 동기화 중'**
  String get syncedToCloud;

  /// No description provided for @syncedSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'로그인한 모든 기기에서 같은 할 일을 봐요.'**
  String get syncedSubtitle;

  /// No description provided for @deviceOnly.
  ///
  /// In ko, this message translates to:
  /// **'이 기기에만 저장'**
  String get deviceOnly;

  /// No description provided for @notifications.
  ///
  /// In ko, this message translates to:
  /// **'알림'**
  String get notifications;

  /// No description provided for @allDayReminderTime.
  ///
  /// In ko, this message translates to:
  /// **'시각 없는 일의 알림'**
  String get allDayReminderTime;

  /// No description provided for @allDayReminderTimeSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'알림을 켠 일 가운데 시각이 없는 것은 이때 울려요.'**
  String get allDayReminderTimeSubtitle;

  /// No description provided for @calendarSync.
  ///
  /// In ko, this message translates to:
  /// **'Google Calendar로 내보내기'**
  String get calendarSync;

  /// No description provided for @calendarSyncSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'추가하거나 고친 일을 BrioDo 캘린더에 넣어요. 캘린더에서 고친 내용은 앱으로 가져오지 않아요.'**
  String get calendarSyncSubtitle;

  /// No description provided for @calendarNoTimeAllday.
  ///
  /// In ko, this message translates to:
  /// **'시각 없는 일도 종일 일정으로 내보내기'**
  String get calendarNoTimeAllday;

  /// No description provided for @language.
  ///
  /// In ko, this message translates to:
  /// **'언어'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In ko, this message translates to:
  /// **'시스템 기본'**
  String get languageSystem;

  /// No description provided for @addTodo.
  ///
  /// In ko, this message translates to:
  /// **'할 일 추가'**
  String get addTodo;

  /// No description provided for @editTodo.
  ///
  /// In ko, this message translates to:
  /// **'할 일 편집'**
  String get editTodo;

  /// No description provided for @fieldNote.
  ///
  /// In ko, this message translates to:
  /// **'메모'**
  String get fieldNote;

  /// No description provided for @fieldPriority.
  ///
  /// In ko, this message translates to:
  /// **'우선순위'**
  String get fieldPriority;

  /// No description provided for @fieldReminder.
  ///
  /// In ko, this message translates to:
  /// **'알림'**
  String get fieldReminder;

  /// No description provided for @fieldTags.
  ///
  /// In ko, this message translates to:
  /// **'태그'**
  String get fieldTags;

  /// No description provided for @priorityLow.
  ///
  /// In ko, this message translates to:
  /// **'낮음'**
  String get priorityLow;

  /// No description provided for @priorityMedium.
  ///
  /// In ko, this message translates to:
  /// **'보통'**
  String get priorityMedium;

  /// No description provided for @priorityHigh.
  ///
  /// In ko, this message translates to:
  /// **'높음'**
  String get priorityHigh;

  /// No description provided for @priorityUrgent.
  ///
  /// In ko, this message translates to:
  /// **'긴급'**
  String get priorityUrgent;

  /// No description provided for @reminderNone.
  ///
  /// In ko, this message translates to:
  /// **'없음'**
  String get reminderNone;

  /// No description provided for @reminderAtTime.
  ///
  /// In ko, this message translates to:
  /// **'정각'**
  String get reminderAtTime;

  /// No description provided for @reminder10min.
  ///
  /// In ko, this message translates to:
  /// **'10분 전'**
  String get reminder10min;

  /// No description provided for @reminder30min.
  ///
  /// In ko, this message translates to:
  /// **'30분 전'**
  String get reminder30min;

  /// No description provided for @reminder1hour.
  ///
  /// In ko, this message translates to:
  /// **'1시간 전'**
  String get reminder1hour;

  /// No description provided for @addSubtask.
  ///
  /// In ko, this message translates to:
  /// **'하위 작업 추가'**
  String get addSubtask;

  /// No description provided for @fieldRecurrence.
  ///
  /// In ko, this message translates to:
  /// **'반복'**
  String get fieldRecurrence;

  /// No description provided for @recurrenceNone.
  ///
  /// In ko, this message translates to:
  /// **'반복 안 함'**
  String get recurrenceNone;

  /// No description provided for @recurrenceDaily.
  ///
  /// In ko, this message translates to:
  /// **'매일'**
  String get recurrenceDaily;

  /// No description provided for @recurrenceWeekly.
  ///
  /// In ko, this message translates to:
  /// **'매주'**
  String get recurrenceWeekly;

  /// No description provided for @recurrenceMonthly.
  ///
  /// In ko, this message translates to:
  /// **'매월'**
  String get recurrenceMonthly;

  /// No description provided for @recurrenceEndNone.
  ///
  /// In ko, this message translates to:
  /// **'끝나는 날 없음'**
  String get recurrenceEndNone;

  /// No description provided for @searchHint.
  ///
  /// In ko, this message translates to:
  /// **'내용, 메모, 태그 검색'**
  String get searchHint;

  /// No description provided for @searchEmpty.
  ///
  /// In ko, this message translates to:
  /// **'‘{query}’에 맞는 일이 없어요'**
  String searchEmpty(String query);

  /// No description provided for @filterAll.
  ///
  /// In ko, this message translates to:
  /// **'전체'**
  String get filterAll;

  /// No description provided for @noTodos.
  ///
  /// In ko, this message translates to:
  /// **'남은 일이 없어요'**
  String get noTodos;

  /// No description provided for @todosCount.
  ///
  /// In ko, this message translates to:
  /// **'{count}개'**
  String todosCount(int count);

  /// No description provided for @statsStreak.
  ///
  /// In ko, this message translates to:
  /// **'연속'**
  String get statsStreak;

  /// No description provided for @statsTotal.
  ///
  /// In ko, this message translates to:
  /// **'모두'**
  String get statsTotal;

  /// No description provided for @streakDays.
  ///
  /// In ko, this message translates to:
  /// **'{days}일'**
  String streakDays(int days);

  /// No description provided for @onboardStart.
  ///
  /// In ko, this message translates to:
  /// **'시작하기'**
  String get onboardStart;

  /// No description provided for @themeMode.
  ///
  /// In ko, this message translates to:
  /// **'테마'**
  String get themeMode;

  /// No description provided for @themeSystem.
  ///
  /// In ko, this message translates to:
  /// **'시스템 기본'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In ko, this message translates to:
  /// **'라이트'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In ko, this message translates to:
  /// **'다크'**
  String get themeDark;

  /// No description provided for @fontSize.
  ///
  /// In ko, this message translates to:
  /// **'글자 크기'**
  String get fontSize;

  /// No description provided for @fontSizeSmall.
  ///
  /// In ko, this message translates to:
  /// **'작게'**
  String get fontSizeSmall;

  /// No description provided for @fontSizeMedium.
  ///
  /// In ko, this message translates to:
  /// **'기본'**
  String get fontSizeMedium;

  /// No description provided for @fontSizeLarge.
  ///
  /// In ko, this message translates to:
  /// **'크게'**
  String get fontSizeLarge;

  /// No description provided for @fontSizeXLarge.
  ///
  /// In ko, this message translates to:
  /// **'더 크게'**
  String get fontSizeXLarge;

  /// No description provided for @statusBarOngoing.
  ///
  /// In ko, this message translates to:
  /// **'오늘 남은 일을 알림창에 띄우기'**
  String get statusBarOngoing;

  /// No description provided for @statusBarOngoingSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'남은 수와 가장 먼저 할 일을 소리 없이 보여 줘요.'**
  String get statusBarOngoingSubtitle;

  /// No description provided for @achievements.
  ///
  /// In ko, this message translates to:
  /// **'배지'**
  String get achievements;

  /// No description provided for @actionCancel.
  ///
  /// In ko, this message translates to:
  /// **'취소'**
  String get actionCancel;

  /// No description provided for @migrateDialogTitle.
  ///
  /// In ko, this message translates to:
  /// **'이 기기의 할 일을 옮길까요?'**
  String get migrateDialogTitle;

  /// No description provided for @migrateDialogBody.
  ///
  /// In ko, this message translates to:
  /// **'이 기기에 할 일 {count}개가 있어요. 계정으로 옮기면 다른 기기에서도 볼 수 있어요.'**
  String migrateDialogBody(int count);

  /// No description provided for @migrateDeclineButton.
  ///
  /// In ko, this message translates to:
  /// **'옮기지 않고 로그인'**
  String get migrateDeclineButton;

  /// No description provided for @migrateAcceptButton.
  ///
  /// In ko, this message translates to:
  /// **'옮기기'**
  String get migrateAcceptButton;

  /// No description provided for @snackLoginSuccess.
  ///
  /// In ko, this message translates to:
  /// **'로그인했어요'**
  String get snackLoginSuccess;

  /// No description provided for @snackLoginMigrated.
  ///
  /// In ko, this message translates to:
  /// **'로그인하고 할 일 {count}개를 옮겼어요'**
  String snackLoginMigrated(int count);

  /// No description provided for @snackLoginFailed.
  ///
  /// In ko, this message translates to:
  /// **'로그인 실패: {detail}'**
  String snackLoginFailed(String detail);

  /// No description provided for @snackLogoutSuccess.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃했어요. 이제 이 기기에 저장해요.'**
  String get snackLogoutSuccess;

  /// No description provided for @snackLogoutFailed.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃 실패: {detail}'**
  String snackLogoutFailed(String detail);

  /// No description provided for @webNoGoogleLogin.
  ///
  /// In ko, this message translates to:
  /// **'웹에서는 아직 Google 로그인이 지원되지 않습니다. 모바일 앱에서 사용해 주세요.'**
  String get webNoGoogleLogin;

  /// No description provided for @smartInputSettings.
  ///
  /// In ko, this message translates to:
  /// **'자연어 해석'**
  String get smartInputSettings;

  /// No description provided for @smartInputEngine.
  ///
  /// In ko, this message translates to:
  /// **'해석 방식'**
  String get smartInputEngine;

  /// No description provided for @smartInputEngineLocal.
  ///
  /// In ko, this message translates to:
  /// **'기본 규칙'**
  String get smartInputEngineLocal;

  /// No description provided for @smartInputEngineOndevice.
  ///
  /// In ko, this message translates to:
  /// **'기기 내 AI 모델'**
  String get smartInputEngineOndevice;

  /// No description provided for @modelStatus.
  ///
  /// In ko, this message translates to:
  /// **'모델 상태'**
  String get modelStatus;

  /// No description provided for @modelStatusNotDownloaded.
  ///
  /// In ko, this message translates to:
  /// **'받지 않음'**
  String get modelStatusNotDownloaded;

  /// No description provided for @modelStatusDownloading.
  ///
  /// In ko, this message translates to:
  /// **'{progress}% · {speed} MB/s'**
  String modelStatusDownloading(String progress, String speed);

  /// No description provided for @modelStatusReady.
  ///
  /// In ko, this message translates to:
  /// **'사용 가능'**
  String get modelStatusReady;

  /// No description provided for @modelDownloadUrl.
  ///
  /// In ko, this message translates to:
  /// **'모델 파일 주소'**
  String get modelDownloadUrl;

  /// No description provided for @modelDownloadUrlHint.
  ///
  /// In ko, this message translates to:
  /// **'https://…/model.litertlm'**
  String get modelDownloadUrlHint;

  /// No description provided for @modelDownloadButton.
  ///
  /// In ko, this message translates to:
  /// **'모델 받기'**
  String get modelDownloadButton;

  /// No description provided for @modelDeleteButton.
  ///
  /// In ko, this message translates to:
  /// **'모델 삭제'**
  String get modelDeleteButton;

  /// No description provided for @modelDownloadCancelButton.
  ///
  /// In ko, this message translates to:
  /// **'받기 취소'**
  String get modelDownloadCancelButton;

  /// No description provided for @modelHardwareWarning.
  ///
  /// In ko, this message translates to:
  /// **'기기 성능에 따라 해석에 몇 초가 걸릴 수 있어요. 모델이 실패하면 기본 규칙으로 대신해요.'**
  String get modelHardwareWarning;

  /// No description provided for @aiIntro.
  ///
  /// In ko, this message translates to:
  /// **'입력한 문장을 기기 안의 AI 모델이 해석해요. 내용은 기기 밖으로 나가지 않아요.'**
  String get aiIntro;

  /// No description provided for @aiModelChoose.
  ///
  /// In ko, this message translates to:
  /// **'모델'**
  String get aiModelChoose;

  /// No description provided for @aiModelLightDesc.
  ///
  /// In ko, this message translates to:
  /// **'가볍고 빠름 · {size}'**
  String aiModelLightDesc(String size);

  /// No description provided for @aiModelAccurateDesc.
  ///
  /// In ko, this message translates to:
  /// **'더 정확함 · {size} · 램 8GB 이상 권장'**
  String aiModelAccurateDesc(String size);

  /// No description provided for @aiModelCustom.
  ///
  /// In ko, this message translates to:
  /// **'직접 입력'**
  String get aiModelCustom;

  /// No description provided for @aiModelCustomDesc.
  ///
  /// In ko, this message translates to:
  /// **'.litertlm 파일 주소로 받기'**
  String get aiModelCustomDesc;

  /// No description provided for @modelStatusVerifying.
  ///
  /// In ko, this message translates to:
  /// **'파일 확인 중…'**
  String get modelStatusVerifying;

  /// No description provided for @modelDownloadButtonSized.
  ///
  /// In ko, this message translates to:
  /// **'모델 받기 ({size})'**
  String modelDownloadButtonSized(String size);

  /// No description provided for @modelDownloadNote.
  ///
  /// In ko, this message translates to:
  /// **'Wi-Fi에서 받는 것을 권장해요. 받는 동안 앱을 닫지 마세요.'**
  String get modelDownloadNote;

  /// No description provided for @modelDeleteConfirmTitle.
  ///
  /// In ko, this message translates to:
  /// **'모델을 삭제할까요?'**
  String get modelDeleteConfirmTitle;

  /// No description provided for @modelDeleteConfirmBody.
  ///
  /// In ko, this message translates to:
  /// **'기기에서 모델 파일을 지워요. 다시 쓰려면 새로 받아야 해요.'**
  String get modelDeleteConfirmBody;

  /// No description provided for @modelErrInvalidUrl.
  ///
  /// In ko, this message translates to:
  /// **'.litertlm 파일 주소를 입력하세요.'**
  String get modelErrInvalidUrl;

  /// No description provided for @modelErrHttp.
  ///
  /// In ko, this message translates to:
  /// **'서버에서 파일을 받지 못했어요 ({detail}).'**
  String modelErrHttp(String detail);

  /// No description provided for @modelErrNetwork.
  ///
  /// In ko, this message translates to:
  /// **'연결이 끊겼어요. 다시 누르면 이어서 받아요.'**
  String get modelErrNetwork;

  /// No description provided for @modelErrChecksum.
  ///
  /// In ko, this message translates to:
  /// **'받은 파일이 손상되어 지웠어요. 다시 받아 주세요.'**
  String get modelErrChecksum;

  /// No description provided for @modelErrStorage.
  ///
  /// In ko, this message translates to:
  /// **'파일을 저장하지 못했어요. 저장 공간을 확인하세요.'**
  String get modelErrStorage;

  /// No description provided for @aiTestTitle.
  ///
  /// In ko, this message translates to:
  /// **'해석 시험'**
  String get aiTestTitle;

  /// No description provided for @aiTestHint.
  ///
  /// In ko, this message translates to:
  /// **'내일 오후 3시 치과 예약'**
  String get aiTestHint;

  /// No description provided for @aiTestRun.
  ///
  /// In ko, this message translates to:
  /// **'해석해 보기'**
  String get aiTestRun;

  /// No description provided for @aiTestRunning.
  ///
  /// In ko, this message translates to:
  /// **'해석 중…'**
  String get aiTestRunning;

  /// No description provided for @aiTestTook.
  ///
  /// In ko, this message translates to:
  /// **'{seconds}초 걸림'**
  String aiTestTook(String seconds);

  /// No description provided for @aiTestFailed.
  ///
  /// In ko, this message translates to:
  /// **'모델이 해석하지 못해 기본 규칙 결과를 보여 드려요 ({detail}).'**
  String aiTestFailed(String detail);

  /// No description provided for @aiErrUnsupported.
  ///
  /// In ko, this message translates to:
  /// **'이 기기에서는 AI 모델을 실행할 수 없어요.'**
  String get aiErrUnsupported;

  /// No description provided for @aiInterpreted.
  ///
  /// In ko, this message translates to:
  /// **'AI 해석'**
  String get aiInterpreted;

  /// No description provided for @aiTestTitleLabel.
  ///
  /// In ko, this message translates to:
  /// **'제목'**
  String get aiTestTitleLabel;

  /// No description provided for @aiTestDateLabel.
  ///
  /// In ko, this message translates to:
  /// **'날짜'**
  String get aiTestDateLabel;

  /// No description provided for @aiTestTimeLabel.
  ///
  /// In ko, this message translates to:
  /// **'시간'**
  String get aiTestTimeLabel;

  /// No description provided for @aiTestTagsLabel.
  ///
  /// In ko, this message translates to:
  /// **'태그'**
  String get aiTestTagsLabel;

  /// No description provided for @tabPlan.
  ///
  /// In ko, this message translates to:
  /// **'달력'**
  String get tabPlan;

  /// No description provided for @tabLibrary.
  ///
  /// In ko, this message translates to:
  /// **'모음'**
  String get tabLibrary;

  /// No description provided for @tabRecord.
  ///
  /// In ko, this message translates to:
  /// **'기록'**
  String get tabRecord;

  /// No description provided for @tomorrow.
  ///
  /// In ko, this message translates to:
  /// **'내일'**
  String get tomorrow;

  /// No description provided for @yesterday.
  ///
  /// In ko, this message translates to:
  /// **'어제'**
  String get yesterday;

  /// No description provided for @now.
  ///
  /// In ko, this message translates to:
  /// **'지금'**
  String get now;

  /// No description provided for @goToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘로'**
  String get goToday;

  /// No description provided for @time.
  ///
  /// In ko, this message translates to:
  /// **'시각'**
  String get time;

  /// No description provided for @noTime.
  ///
  /// In ko, this message translates to:
  /// **'시각 없음'**
  String get noTime;

  /// No description provided for @clear.
  ///
  /// In ko, this message translates to:
  /// **'지우기'**
  String get clear;

  /// No description provided for @close.
  ///
  /// In ko, this message translates to:
  /// **'닫기'**
  String get close;

  /// No description provided for @delete.
  ///
  /// In ko, this message translates to:
  /// **'삭제'**
  String get delete;

  /// No description provided for @save.
  ///
  /// In ko, this message translates to:
  /// **'저장'**
  String get save;

  /// No description provided for @undo.
  ///
  /// In ko, this message translates to:
  /// **'실행 취소'**
  String get undo;

  /// No description provided for @retry.
  ///
  /// In ko, this message translates to:
  /// **'다시 시도'**
  String get retry;

  /// No description provided for @show.
  ///
  /// In ko, this message translates to:
  /// **'보기'**
  String get show;

  /// No description provided for @hide.
  ///
  /// In ko, this message translates to:
  /// **'접기'**
  String get hide;

  /// No description provided for @showAll.
  ///
  /// In ko, this message translates to:
  /// **'모두 보기'**
  String get showAll;

  /// No description provided for @discard.
  ///
  /// In ko, this message translates to:
  /// **'버리기'**
  String get discard;

  /// No description provided for @discardTitle.
  ///
  /// In ko, this message translates to:
  /// **'적던 내용을 버릴까요?'**
  String get discardTitle;

  /// No description provided for @keepWriting.
  ///
  /// In ko, this message translates to:
  /// **'계속 쓰기'**
  String get keepWriting;

  /// No description provided for @composeHint.
  ///
  /// In ko, this message translates to:
  /// **'내일 3시 치과'**
  String get composeHint;

  /// No description provided for @addAt.
  ///
  /// In ko, this message translates to:
  /// **'{when}에 추가'**
  String addAt(String when);

  /// No description provided for @addedNote.
  ///
  /// In ko, this message translates to:
  /// **'{when}에 추가했어요'**
  String addedNote(String when);

  /// No description provided for @doneNote.
  ///
  /// In ko, this message translates to:
  /// **'끝냄: {title}'**
  String doneNote(String title);

  /// No description provided for @deletedNote.
  ///
  /// In ko, this message translates to:
  /// **'삭제했어요'**
  String get deletedNote;

  /// No description provided for @movedNote.
  ///
  /// In ko, this message translates to:
  /// **'{when} 할 일로 옮겼어요'**
  String movedNote(String when);

  /// No description provided for @markDone.
  ///
  /// In ko, this message translates to:
  /// **'끝냄'**
  String get markDone;

  /// No description provided for @markOpen.
  ///
  /// In ko, this message translates to:
  /// **'다시 하기'**
  String get markOpen;

  /// No description provided for @moveToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘로'**
  String get moveToday;

  /// No description provided for @moveTomorrow.
  ///
  /// In ko, this message translates to:
  /// **'내일로 옮기기'**
  String get moveTomorrow;

  /// No description provided for @anytime.
  ///
  /// In ko, this message translates to:
  /// **'아무 때나'**
  String get anytime;

  /// No description provided for @byTime.
  ///
  /// In ko, this message translates to:
  /// **'시각 순'**
  String get byTime;

  /// No description provided for @doneCount.
  ///
  /// In ko, this message translates to:
  /// **'끝낸 일 {count}'**
  String doneCount(int count);

  /// No description provided for @leftCount.
  ///
  /// In ko, this message translates to:
  /// **'{count}개 남음'**
  String leftCount(int count);

  /// No description provided for @allDone.
  ///
  /// In ko, this message translates to:
  /// **'{count}개 모두 끝냄'**
  String allDone(int count);

  /// No description provided for @nothingPlanned.
  ///
  /// In ko, this message translates to:
  /// **'적어 둔 일 없음'**
  String get nothingPlanned;

  /// No description provided for @dayEmptyToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 할 일이 없어요'**
  String get dayEmptyToday;

  /// No description provided for @dayEmpty.
  ///
  /// In ko, this message translates to:
  /// **'이날은 할 일이 없어요'**
  String get dayEmpty;

  /// No description provided for @dayEmptyBody.
  ///
  /// In ko, this message translates to:
  /// **'눈금자의 빈 곳을 누르면 그 시각으로 적을 수 있어요.'**
  String get dayEmptyBody;

  /// No description provided for @overdueCount.
  ///
  /// In ko, this message translates to:
  /// **'지난 날에 남은 일 {count}개'**
  String overdueCount(int count);

  /// No description provided for @overdueMoved.
  ///
  /// In ko, this message translates to:
  /// **'{count}개를 오늘로 옮겼어요'**
  String overdueMoved(int count);

  /// No description provided for @rulerLabel.
  ///
  /// In ko, this message translates to:
  /// **'하루 눈금자, 시각이 정해진 일 {count}개'**
  String rulerLabel(int count);

  /// No description provided for @rulerHint.
  ///
  /// In ko, this message translates to:
  /// **'눈금자를 끌어 시각을 정하세요. 위의 시각을 누르면 직접 입력해요.'**
  String get rulerHint;

  /// No description provided for @rulerHintBusy.
  ///
  /// In ko, this message translates to:
  /// **'점은 그날 이미 있는 일이에요. 눈금자를 끌어 시각을 정하세요.'**
  String get rulerHintBusy;

  /// No description provided for @loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'할 일을 불러오지 못했어요'**
  String get loadFailed;

  /// No description provided for @loadFailedBody.
  ///
  /// In ko, this message translates to:
  /// **'인터넷 연결을 확인하고 다시 시도하세요.'**
  String get loadFailedBody;

  /// No description provided for @saveFailed.
  ///
  /// In ko, this message translates to:
  /// **'변경한 내용이 계정에 저장되지 않았어요'**
  String get saveFailed;

  /// No description provided for @thisWeekend.
  ///
  /// In ko, this message translates to:
  /// **'이번 주말'**
  String get thisWeekend;

  /// No description provided for @nextMonday.
  ///
  /// In ko, this message translates to:
  /// **'다음 주 월요일'**
  String get nextMonday;

  /// No description provided for @previousMonth.
  ///
  /// In ko, this message translates to:
  /// **'이전 달'**
  String get previousMonth;

  /// No description provided for @nextMonth.
  ///
  /// In ko, this message translates to:
  /// **'다음 달'**
  String get nextMonth;

  /// No description provided for @noteAndSteps.
  ///
  /// In ko, this message translates to:
  /// **'메모·하위 작업'**
  String get noteAndSteps;

  /// No description provided for @tagHint.
  ///
  /// In ko, this message translates to:
  /// **'태그 입력'**
  String get tagHint;

  /// No description provided for @tagLimit.
  ///
  /// In ko, this message translates to:
  /// **'태그는 {count}개까지 붙일 수 있어요'**
  String tagLimit(int count);

  /// No description provided for @recurrenceWeekdays.
  ///
  /// In ko, this message translates to:
  /// **'평일마다'**
  String get recurrenceWeekdays;

  /// No description provided for @recurrenceYearly.
  ///
  /// In ko, this message translates to:
  /// **'매년'**
  String get recurrenceYearly;

  /// No description provided for @recurrenceUntil.
  ///
  /// In ko, this message translates to:
  /// **'{when}까지'**
  String recurrenceUntil(String when);

  /// No description provided for @reminder1day.
  ///
  /// In ko, this message translates to:
  /// **'하루 전'**
  String get reminder1day;

  /// No description provided for @reminderMinutes.
  ///
  /// In ko, this message translates to:
  /// **'{count}분 전'**
  String reminderMinutes(int count);

  /// No description provided for @reminderOnDay.
  ///
  /// In ko, this message translates to:
  /// **'그날 {time}'**
  String reminderOnDay(String time);

  /// No description provided for @reminderBlocked.
  ///
  /// In ko, this message translates to:
  /// **'알림이 꺼져 있어요. 기기 설정에서 BrioDo 알림을 켜세요.'**
  String get reminderBlocked;

  /// No description provided for @channelReminder.
  ///
  /// In ko, this message translates to:
  /// **'알림 · {label}'**
  String channelReminder(String label);

  /// No description provided for @filterOpen.
  ///
  /// In ko, this message translates to:
  /// **'남은 일'**
  String get filterOpen;

  /// No description provided for @filterDone.
  ///
  /// In ko, this message translates to:
  /// **'끝낸 일'**
  String get filterDone;

  /// No description provided for @noDone.
  ///
  /// In ko, this message translates to:
  /// **'아직 끝낸 일이 없어요'**
  String get noDone;

  /// No description provided for @noRepeating.
  ///
  /// In ko, this message translates to:
  /// **'반복하는 일이 없어요'**
  String get noRepeating;

  /// No description provided for @recordThisWeek.
  ///
  /// In ko, this message translates to:
  /// **'이번 주에 끝낸 일'**
  String get recordThisWeek;

  /// No description provided for @sameAsLastWeek.
  ///
  /// In ko, this message translates to:
  /// **'지난주 이맘때와 같음'**
  String get sameAsLastWeek;

  /// No description provided for @moreThanLastWeek.
  ///
  /// In ko, this message translates to:
  /// **'지난주 이맘때보다 {count}개 많음'**
  String moreThanLastWeek(int count);

  /// No description provided for @lessThanLastWeek.
  ///
  /// In ko, this message translates to:
  /// **'지난주 이맘때보다 {count}개 적음'**
  String lessThanLastWeek(int count);

  /// No description provided for @statsBest.
  ///
  /// In ko, this message translates to:
  /// **'가장 긴 연속'**
  String get statsBest;

  /// No description provided for @recentWeeks.
  ///
  /// In ko, this message translates to:
  /// **'최근 활동'**
  String get recentWeeks;

  /// No description provided for @heatLabel.
  ///
  /// In ko, this message translates to:
  /// **'최근 {weeks}주 동안 {count}개 끝냄'**
  String heatLabel(int weeks, int count);

  /// No description provided for @doneHours.
  ///
  /// In ko, this message translates to:
  /// **'끝낸 시간대'**
  String get doneHours;

  /// No description provided for @peakHour.
  ///
  /// In ko, this message translates to:
  /// **'{range}에 가장 많이 끝냄 ({count}개)'**
  String peakHour(String range, int count);

  /// No description provided for @recordEmpty.
  ///
  /// In ko, this message translates to:
  /// **'아직 기록이 없어요'**
  String get recordEmpty;

  /// No description provided for @recordEmptyBody.
  ///
  /// In ko, this message translates to:
  /// **'할 일을 끝내면 날짜와 시간대별로 여기에 쌓여요.'**
  String get recordEmptyBody;

  /// No description provided for @badgeEarned.
  ///
  /// In ko, this message translates to:
  /// **'받은 배지'**
  String get badgeEarned;

  /// No description provided for @badgeLocked.
  ///
  /// In ko, this message translates to:
  /// **'아직 받지 않은 배지'**
  String get badgeLocked;

  /// No description provided for @badgeNew.
  ///
  /// In ko, this message translates to:
  /// **'새 배지: {name}'**
  String badgeNew(String name);

  /// No description provided for @look.
  ///
  /// In ko, this message translates to:
  /// **'화면'**
  String get look;

  /// No description provided for @tasks.
  ///
  /// In ko, this message translates to:
  /// **'할 일'**
  String get tasks;

  /// No description provided for @fieldColor.
  ///
  /// In ko, this message translates to:
  /// **'색'**
  String get fieldColor;

  /// No description provided for @colorMint.
  ///
  /// In ko, this message translates to:
  /// **'민트'**
  String get colorMint;

  /// No description provided for @colorSky.
  ///
  /// In ko, this message translates to:
  /// **'하늘'**
  String get colorSky;

  /// No description provided for @colorIris.
  ///
  /// In ko, this message translates to:
  /// **'아이리스'**
  String get colorIris;

  /// No description provided for @colorPeach.
  ///
  /// In ko, this message translates to:
  /// **'복숭아'**
  String get colorPeach;

  /// No description provided for @colorStone.
  ///
  /// In ko, this message translates to:
  /// **'돌'**
  String get colorStone;

  /// No description provided for @completeDeletes.
  ///
  /// In ko, this message translates to:
  /// **'끝내면 바로 삭제'**
  String get completeDeletes;

  /// No description provided for @completeDeletesBody.
  ///
  /// In ko, this message translates to:
  /// **'켜면 끝낸 일이 목록과 기록에 남지 않아요.'**
  String get completeDeletesBody;

  /// No description provided for @calendarDenied.
  ///
  /// In ko, this message translates to:
  /// **'캘린더 권한을 받지 못해 켜지 못했어요'**
  String get calendarDenied;

  /// No description provided for @calendarFailed.
  ///
  /// In ko, this message translates to:
  /// **'캘린더를 연결하지 못했어요: {detail}'**
  String calendarFailed(String detail);

  /// No description provided for @calendarLastFailed.
  ///
  /// In ko, this message translates to:
  /// **'마지막 내보내기가 실패했어요. 껐다가 다시 켜면 다시 연결해요.'**
  String get calendarLastFailed;

  /// No description provided for @importFailed.
  ///
  /// In ko, this message translates to:
  /// **'로그인했지만 기기의 할 일은 옮기지 못했어요. 로그아웃하면 그대로 남아 있어요.'**
  String get importFailed;

  /// No description provided for @accountData.
  ///
  /// In ko, this message translates to:
  /// **'데이터'**
  String get accountData;

  /// No description provided for @deleteAccountTitle.
  ///
  /// In ko, this message translates to:
  /// **'계정과 데이터 삭제'**
  String get deleteAccountTitle;

  /// No description provided for @deleteAccountBody.
  ///
  /// In ko, this message translates to:
  /// **'계정에 저장된 할 일을 모두 지우고 계정을 없애요. 되돌릴 수 없어요.'**
  String get deleteAccountBody;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In ko, this message translates to:
  /// **'모두 삭제'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountDone.
  ///
  /// In ko, this message translates to:
  /// **'계정과 데이터를 삭제했어요'**
  String get deleteAccountDone;

  /// No description provided for @deleteAccountFailed.
  ///
  /// In ko, this message translates to:
  /// **'삭제하지 못했어요: {detail}'**
  String deleteAccountFailed(String detail);

  /// No description provided for @privacyPolicy.
  ///
  /// In ko, this message translates to:
  /// **'개인정보처리방침'**
  String get privacyPolicy;

  /// No description provided for @licenses.
  ///
  /// In ko, this message translates to:
  /// **'오픈소스 라이선스'**
  String get licenses;

  /// No description provided for @onboardExample.
  ///
  /// In ko, this message translates to:
  /// **'금요일 저녁 7시 가족 식사'**
  String get onboardExample;

  /// No description provided for @onboardTitle.
  ///
  /// In ko, this message translates to:
  /// **'적으면 제시각에 놓여요'**
  String get onboardTitle;

  /// No description provided for @onboardBody.
  ///
  /// In ko, this message translates to:
  /// **'날짜와 시각을 문장에 섞어 쓰세요. 로그인하지 않아도 쓸 수 있고, 할 일은 이 기기에 저장돼요.'**
  String get onboardBody;

  /// No description provided for @nextUp.
  ///
  /// In ko, this message translates to:
  /// **'다음 {time} {title}'**
  String nextUp(String time, String title);

  /// No description provided for @badgesNew.
  ///
  /// In ko, this message translates to:
  /// **'새 배지 {count}개'**
  String badgesNew(int count);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ja', 'ko', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ja':
      return AppLocalizationsJa();
    case 'ko':
      return AppLocalizationsKo();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
