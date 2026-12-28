// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get today => 'Today';

  @override
  String get settings => 'Settings';

  @override
  String get account => 'Account';

  @override
  String get notSignedInSubtitle =>
      'Sign in to see the same tasks on your other devices.';

  @override
  String get signInWithGoogle => 'Sign in with Google';

  @override
  String get linkGoogle => 'Link Google account';

  @override
  String get anonymousAccount => 'Unnamed account';

  @override
  String get anonymousSubtitle =>
      'Link a Google account to use it on other devices.';

  @override
  String get signOut => 'Sign out';

  @override
  String get syncedToCloud => 'Syncing to Google account';

  @override
  String get syncedSubtitle => 'The same tasks on every device you sign in to.';

  @override
  String get deviceOnly => 'Saved on this device only';

  @override
  String get notifications => 'Notifications';

  @override
  String get allDayReminderTime => 'Reminder for untimed tasks';

  @override
  String get allDayReminderTimeSubtitle =>
      'Tasks with a reminder but no time go off at this hour.';

  @override
  String get calendarSync => 'Export to Google Calendar';

  @override
  String get calendarSyncSubtitle =>
      'Tasks you add or edit go to a BrioDo calendar. Changes made in the calendar don’t come back to the app.';

  @override
  String get calendarNoTimeAllday => 'Export untimed tasks as all-day events';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'System default';

  @override
  String get addTodo => 'New item';

  @override
  String get editTodo => 'Edit item';

  @override
  String get fieldNote => 'Note';

  @override
  String get fieldPriority => 'Priority';

  @override
  String get fieldReminder => 'Reminder';

  @override
  String get fieldTags => 'Tags';

  @override
  String get priorityLow => 'Low';

  @override
  String get priorityMedium => 'Medium';

  @override
  String get priorityHigh => 'High';

  @override
  String get priorityUrgent => 'Urgent';

  @override
  String get reminderNone => 'Off';

  @override
  String get reminderAtTime => 'At time';

  @override
  String get reminder10min => '10 min before';

  @override
  String get reminder30min => '30 min before';

  @override
  String get reminder1hour => '1 hour before';

  @override
  String get addSubtask => 'Add subtask';

  @override
  String get fieldRecurrence => 'Repeat';

  @override
  String get recurrenceNone => 'Doesn\'t repeat';

  @override
  String get recurrenceDaily => 'Daily';

  @override
  String get recurrenceWeekly => 'Weekly';

  @override
  String get recurrenceMonthly => 'Monthly';

  @override
  String get recurrenceEndNone => 'No end date';

  @override
  String get searchHint => 'Search text, notes, tags';

  @override
  String searchEmpty(String query) {
    return 'Nothing matches “$query”';
  }

  @override
  String get filterAll => 'All';

  @override
  String get noTodos => 'Nothing left to do';

  @override
  String todosCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count tasks',
      one: '1 task',
    );
    return '$_temp0';
  }

  @override
  String get statsStreak => 'Streak';

  @override
  String get statsTotal => 'All time';

  @override
  String streakDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get onboardStart => 'Get started';

  @override
  String get themeMode => 'Theme';

  @override
  String get themeSystem => 'System default';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get fontSize => 'Font size';

  @override
  String get fontSizeSmall => 'Small';

  @override
  String get fontSizeMedium => 'Default';

  @override
  String get fontSizeLarge => 'Large';

  @override
  String get fontSizeXLarge => 'Extra large';

  @override
  String get statusBarOngoing => 'Keep today’s tasks in notifications';

  @override
  String get statusBarOngoingSubtitle =>
      'Silently shows what’s left and what’s first.';

  @override
  String get achievements => 'Badges';

  @override
  String get actionCancel => 'Cancel';

  @override
  String get migrateDialogTitle => 'Move the tasks on this device?';

  @override
  String migrateDialogBody(int count) {
    return 'There are $count tasks on this device. Move them to your account to see them on other devices.';
  }

  @override
  String get migrateDeclineButton => 'Sign in without moving';

  @override
  String get migrateAcceptButton => 'Move them';

  @override
  String get snackLoginSuccess => 'Signed in';

  @override
  String snackLoginMigrated(int count) {
    return 'Signed in and moved $count tasks';
  }

  @override
  String snackLoginFailed(String detail) {
    return 'Sign-in failed: $detail';
  }

  @override
  String get snackLogoutSuccess =>
      'Signed out. Tasks are now saved on this device.';

  @override
  String snackLogoutFailed(String detail) {
    return 'Sign-out failed: $detail';
  }

  @override
  String get webNoGoogleLogin =>
      'Google sign-in is not supported on web yet. Please use the mobile app.';

  @override
  String get smartInputSettings => 'Natural language input';

  @override
  String get smartInputEngine => 'Parsing method';

  @override
  String get smartInputEngineLocal => 'Built-in rules';

  @override
  String get smartInputEngineOndevice => 'On-device AI model';

  @override
  String get modelStatus => 'Model status';

  @override
  String get modelStatusNotDownloaded => 'Not downloaded';

  @override
  String modelStatusDownloading(String progress, String speed) {
    return '$progress% · $speed MB/s';
  }

  @override
  String get modelStatusReady => 'Ready';

  @override
  String get modelDownloadUrl => 'Model file URL';

  @override
  String get modelDownloadUrlHint => 'https://…/model.litertlm';

  @override
  String get modelDownloadButton => 'Download model';

  @override
  String get modelDeleteButton => 'Delete model';

  @override
  String get modelDownloadCancelButton => 'Cancel download';

  @override
  String get modelHardwareWarning =>
      'Parsing can take a few seconds depending on the device. If the model fails, the built-in rules are used instead.';

  @override
  String get aiIntro =>
      'An AI model on this device reads what you type. Nothing you type leaves the device.';

  @override
  String get aiModelChoose => 'Model';

  @override
  String aiModelLightDesc(String size) {
    return 'Small and fast · $size';
  }

  @override
  String aiModelAccurateDesc(String size) {
    return 'More accurate · $size · 8 GB RAM or more recommended';
  }

  @override
  String get aiModelCustom => 'Custom';

  @override
  String get aiModelCustomDesc => 'Download from a .litertlm file URL';

  @override
  String get modelStatusVerifying => 'Checking the file…';

  @override
  String modelDownloadButtonSized(String size) {
    return 'Download model ($size)';
  }

  @override
  String get modelDownloadNote =>
      'Wi-Fi is recommended. Keep the app open while it downloads.';

  @override
  String get modelDeleteConfirmTitle => 'Delete the model?';

  @override
  String get modelDeleteConfirmBody =>
      'The model file is removed from this device. To use it again you have to download it again.';

  @override
  String get modelErrInvalidUrl => 'Enter the URL of a .litertlm file.';

  @override
  String modelErrHttp(String detail) {
    return 'The server did not send the file ($detail).';
  }

  @override
  String get modelErrNetwork => 'The connection dropped. Tap again to resume.';

  @override
  String get modelErrChecksum =>
      'The downloaded file was damaged and has been removed. Please download it again.';

  @override
  String get modelErrStorage =>
      'The file could not be saved. Check your free storage.';

  @override
  String get aiTestTitle => 'Try it';

  @override
  String get aiTestHint => 'Dentist tomorrow at 3 pm';

  @override
  String get aiTestRun => 'Parse';

  @override
  String get aiTestRunning => 'Parsing…';

  @override
  String aiTestTook(String seconds) {
    return 'Took $seconds s';
  }

  @override
  String aiTestFailed(String detail) {
    return 'The model could not parse this, so the built-in rules result is shown ($detail).';
  }

  @override
  String get aiErrUnsupported => 'This device cannot run the AI model.';

  @override
  String get aiInterpreted => 'AI parsed';

  @override
  String get aiTestTitleLabel => 'Title';

  @override
  String get aiTestDateLabel => 'Date';

  @override
  String get aiTestTimeLabel => 'Time';

  @override
  String get aiTestTagsLabel => 'Tags';

  @override
  String get tabPlan => 'Calendar';

  @override
  String get tabLibrary => 'Library';

  @override
  String get tabRecord => 'Record';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String get yesterday => 'Yesterday';

  @override
  String get now => 'Now';

  @override
  String get goToday => 'Go to today';

  @override
  String get time => 'Time';

  @override
  String get noTime => 'No time';

  @override
  String get clear => 'Clear';

  @override
  String get close => 'Close';

  @override
  String get delete => 'Delete';

  @override
  String get save => 'Save';

  @override
  String get undo => 'Undo';

  @override
  String get retry => 'Try again';

  @override
  String get show => 'Show';

  @override
  String get hide => 'Hide';

  @override
  String get showAll => 'Show all';

  @override
  String get discard => 'Discard';

  @override
  String get discardTitle => 'Discard what you wrote?';

  @override
  String get keepWriting => 'Keep writing';

  @override
  String get composeHint => 'Dentist tomorrow 3pm';

  @override
  String addAt(String when) {
    return 'Add for $when';
  }

  @override
  String addedNote(String when) {
    return 'Added for $when';
  }

  @override
  String doneNote(String title) {
    return 'Done: $title';
  }

  @override
  String get deletedNote => 'Deleted';

  @override
  String movedNote(String when) {
    return 'Moved to $when';
  }

  @override
  String get markDone => 'Done';

  @override
  String get markOpen => 'Reopen';

  @override
  String get moveToday => 'Move to today';

  @override
  String get moveTomorrow => 'Move to tomorrow';

  @override
  String get anytime => 'Anytime';

  @override
  String get byTime => 'By time';

  @override
  String doneCount(int count) {
    return 'Done $count';
  }

  @override
  String leftCount(int count) {
    return '$count left';
  }

  @override
  String allDone(int count) {
    return 'All $count done';
  }

  @override
  String get nothingPlanned => 'Nothing planned';

  @override
  String get dayEmptyToday => 'Nothing to do today';

  @override
  String get dayEmpty => 'Nothing on this day';

  @override
  String get dayEmptyBody =>
      'Tap an empty spot on the ruler to add something at that time.';

  @override
  String overdueCount(int count) {
    return '$count left from earlier days';
  }

  @override
  String overdueMoved(int count) {
    return 'Moved $count to today';
  }

  @override
  String rulerLabel(int count) {
    return 'Day ruler, $count timed';
  }

  @override
  String get rulerHint =>
      'Drag along the ruler to set the time, or tap the time above to type it.';

  @override
  String get rulerHintBusy =>
      'Dots are tasks already on that day. Drag along the ruler to set the time.';

  @override
  String get loadFailed => 'Couldn’t load your tasks';

  @override
  String get loadFailedBody => 'Check your connection and try again.';

  @override
  String get saveFailed => 'Your last change wasn’t saved to your account';

  @override
  String get thisWeekend => 'This weekend';

  @override
  String get nextMonday => 'Next Monday';

  @override
  String get previousMonth => 'Previous month';

  @override
  String get nextMonth => 'Next month';

  @override
  String get noteAndSteps => 'Note & steps';

  @override
  String get tagHint => 'Type a tag';

  @override
  String tagLimit(int count) {
    return 'Up to $count tags';
  }

  @override
  String get recurrenceWeekdays => 'Weekdays';

  @override
  String get recurrenceYearly => 'Every year';

  @override
  String recurrenceUntil(String when) {
    return 'Until $when';
  }

  @override
  String get reminder1day => '1 day before';

  @override
  String reminderMinutes(int count) {
    return '$count min before';
  }

  @override
  String reminderOnDay(String time) {
    return '$time that day';
  }

  @override
  String get reminderBlocked =>
      'Notifications are off. Turn them on for BrioDo in your device settings.';

  @override
  String channelReminder(String label) {
    return 'Reminders · $label';
  }

  @override
  String get filterOpen => 'To do';

  @override
  String get filterDone => 'Done';

  @override
  String get noDone => 'Nothing done yet';

  @override
  String get noRepeating => 'No repeating tasks';

  @override
  String get recordThisWeek => 'Done this week';

  @override
  String get sameAsLastWeek => 'Same as this point last week';

  @override
  String moreThanLastWeek(int count) {
    return '$count more than this point last week';
  }

  @override
  String lessThanLastWeek(int count) {
    return '$count fewer than this point last week';
  }

  @override
  String get statsBest => 'Longest streak';

  @override
  String get recentWeeks => 'Recent activity';

  @override
  String heatLabel(int weeks, int count) {
    return '$count done in the last $weeks weeks';
  }

  @override
  String get doneHours => 'Hours you finish things';

  @override
  String peakHour(String range, int count) {
    return 'Most often $range ($count)';
  }

  @override
  String get recordEmpty => 'No record yet';

  @override
  String get recordEmptyBody =>
      'Finish a task and it shows up here by day and hour.';

  @override
  String get badgeEarned => 'Earned';

  @override
  String get badgeLocked => 'Not earned yet';

  @override
  String badgeNew(String name) {
    return 'New badge: $name';
  }

  @override
  String get look => 'Appearance';

  @override
  String get tasks => 'Tasks';

  @override
  String get fieldColor => 'Color';

  @override
  String get colorMint => 'Mint';

  @override
  String get colorSky => 'Sky';

  @override
  String get colorIris => 'Iris';

  @override
  String get colorPeach => 'Peach';

  @override
  String get colorStone => 'Stone';

  @override
  String get completeDeletes => 'Delete when done';

  @override
  String get completeDeletesBody =>
      'Finished tasks won’t stay in your list or record.';

  @override
  String get calendarDenied => 'Couldn’t turn this on without calendar access';

  @override
  String calendarFailed(String detail) {
    return 'Couldn’t connect the calendar: $detail';
  }

  @override
  String get calendarLastFailed =>
      'The last export failed. Turn this off and on to reconnect.';

  @override
  String get importFailed =>
      'Signed in, but the tasks on this device weren’t moved. They’re still here if you sign out.';

  @override
  String get accountData => 'Data';

  @override
  String get deleteAccountTitle => 'Delete account and data';

  @override
  String get deleteAccountBody =>
      'This deletes every task stored in your account, and the account itself. It can’t be undone.';

  @override
  String get deleteAccountConfirm => 'Delete everything';

  @override
  String get deleteAccountDone => 'Account and data deleted';

  @override
  String deleteAccountFailed(String detail) {
    return 'Couldn’t delete: $detail';
  }

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get licenses => 'Open-source licenses';

  @override
  String get onboardExample => 'Family dinner Friday 7pm';

  @override
  String get onboardTitle => 'Write it, and it lands on its time';

  @override
  String get onboardBody =>
      'Put the day and time right in the sentence. No sign-in needed; tasks are saved on this device.';

  @override
  String nextUp(String time, String title) {
    return 'Next $time $title';
  }

  @override
  String badgesNew(int count) {
    return '$count new badges';
  }
}
