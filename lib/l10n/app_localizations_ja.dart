// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Japanese (`ja`).
class AppLocalizationsJa extends AppLocalizations {
  AppLocalizationsJa([String locale = 'ja']) : super(locale);

  @override
  String get today => '今日';

  @override
  String get settings => '設定';

  @override
  String get account => 'アカウント';

  @override
  String get notSignedInSubtitle => 'ログインすると、ほかの端末でも同じタスクを見られます。';

  @override
  String get signInWithGoogle => 'Googleアカウントでログイン';

  @override
  String get linkGoogle => 'Googleアカウントを連携';

  @override
  String get anonymousAccount => '名前のないアカウント';

  @override
  String get anonymousSubtitle => 'Google アカウントに連携すると、ほかの端末でも使えます。';

  @override
  String get signOut => 'ログアウト';

  @override
  String get syncedToCloud => 'Googleアカウントに同期中';

  @override
  String get syncedSubtitle => 'ログインしたすべての端末で同じタスクを表示します。';

  @override
  String get deviceOnly => 'この端末にのみ保存';

  @override
  String get notifications => '通知';

  @override
  String get allDayReminderTime => '時刻のないタスクの通知';

  @override
  String get allDayReminderTimeSubtitle => '通知をオンにした時刻なしのタスクは、この時刻に通知します。';

  @override
  String get calendarSync => 'Google カレンダーに書き出す';

  @override
  String get calendarSyncSubtitle =>
      '追加・編集したタスクをBrioDoカレンダーに入れます。カレンダー側の変更はアプリに反映されません。';

  @override
  String get calendarNoTimeAllday => '時刻のないタスクも終日の予定として書き出す';

  @override
  String get language => '言語';

  @override
  String get languageSystem => 'システム設定';

  @override
  String get addTodo => '予定を追加';

  @override
  String get editTodo => '予定を編集';

  @override
  String get fieldNote => 'メモ';

  @override
  String get fieldPriority => '優先度';

  @override
  String get fieldReminder => '通知';

  @override
  String get fieldTags => 'タグ';

  @override
  String get priorityLow => '低';

  @override
  String get priorityMedium => '中';

  @override
  String get priorityHigh => '高';

  @override
  String get priorityUrgent => '緊急';

  @override
  String get reminderNone => 'なし';

  @override
  String get reminderAtTime => '時刻ちょうど';

  @override
  String get reminder10min => '10分前';

  @override
  String get reminder30min => '30分前';

  @override
  String get reminder1hour => '1時間前';

  @override
  String get addSubtask => 'サブタスクを追加';

  @override
  String get fieldRecurrence => '繰り返し';

  @override
  String get recurrenceNone => '繰り返さない';

  @override
  String get recurrenceDaily => '毎日';

  @override
  String get recurrenceWeekly => '毎週';

  @override
  String get recurrenceMonthly => '毎月';

  @override
  String get recurrenceEndNone => '終了日なし';

  @override
  String get searchHint => '内容・メモ・タグを検索';

  @override
  String searchEmpty(String query) {
    return '「$query」に一致するタスクはありません';
  }

  @override
  String get filterAll => 'すべて';

  @override
  String get noTodos => '残っているタスクはありません';

  @override
  String todosCount(int count) {
    return '$count件';
  }

  @override
  String get statsStreak => '連続';

  @override
  String get statsTotal => '合計';

  @override
  String streakDays(int days) {
    return '$days日';
  }

  @override
  String get onboardStart => 'はじめる';

  @override
  String get themeMode => 'テーマ';

  @override
  String get themeSystem => 'システム';

  @override
  String get themeLight => 'ライト';

  @override
  String get themeDark => 'ダーク';

  @override
  String get fontSize => '文字サイズ';

  @override
  String get fontSizeSmall => '小';

  @override
  String get fontSizeMedium => '標準';

  @override
  String get fontSizeLarge => '大';

  @override
  String get fontSizeXLarge => '特大';

  @override
  String get statusBarOngoing => '今日の残りを通知に表示';

  @override
  String get statusBarOngoingSubtitle => '残りの件数と最初のタスクを音なしで表示します。';

  @override
  String get achievements => 'バッジ';

  @override
  String get actionCancel => 'キャンセル';

  @override
  String get migrateDialogTitle => 'この端末のタスクを移しますか？';

  @override
  String migrateDialogBody(int count) {
    return 'この端末にタスクが$count件あります。アカウントに移すと、ほかの端末でも見られます。';
  }

  @override
  String get migrateDeclineButton => '移さずにログイン';

  @override
  String get migrateAcceptButton => '移動する';

  @override
  String get snackLoginSuccess => 'ログインしました';

  @override
  String snackLoginMigrated(int count) {
    return 'ログインし、タスク$count件を移しました';
  }

  @override
  String snackLoginFailed(String detail) {
    return 'ログイン失敗: $detail';
  }

  @override
  String get snackLogoutSuccess => 'ログアウトしました。これからはこの端末に保存します。';

  @override
  String snackLogoutFailed(String detail) {
    return 'ログアウト失敗: $detail';
  }

  @override
  String get webNoGoogleLogin => 'ウェブではまだGoogleログインに対応していません。モバイルアプリをご利用ください。';

  @override
  String get smartInputSettings => '自然言語入力';

  @override
  String get smartInputEngine => '解析方法';

  @override
  String get smartInputEngineLocal => '基本ルール';

  @override
  String get smartInputEngineOndevice => '端末内AIモデル';

  @override
  String get modelStatus => 'モデルの状態';

  @override
  String get modelStatusNotDownloaded => '未ダウンロード';

  @override
  String modelStatusDownloading(String progress, String speed) {
    return '$progress% · $speed MB/s';
  }

  @override
  String get modelStatusReady => '使用可能';

  @override
  String get modelDownloadUrl => 'モデルファイルのURL';

  @override
  String get modelDownloadUrlHint => 'https://…/model.litertlm';

  @override
  String get modelDownloadButton => 'モデルをダウンロード';

  @override
  String get modelDeleteButton => 'モデルを削除';

  @override
  String get modelDownloadCancelButton => 'ダウンロードをキャンセル';

  @override
  String get modelHardwareWarning =>
      '端末の性能によっては解析に数秒かかります。モデルが失敗した場合は基本ルールで代用します。';

  @override
  String get aiIntro => '入力した文を端末内のAIモデルが解析します。内容が端末の外に出ることはありません。';

  @override
  String get aiModelChoose => 'モデル';

  @override
  String aiModelLightDesc(String size) {
    return '軽くて速い · $size';
  }

  @override
  String aiModelAccurateDesc(String size) {
    return 'より正確 · $size · RAM 8GB以上を推奨';
  }

  @override
  String get aiModelCustom => '直接入力';

  @override
  String get aiModelCustomDesc => '.litertlmファイルのURLから取得';

  @override
  String get modelStatusVerifying => 'ファイルを確認中…';

  @override
  String modelDownloadButtonSized(String size) {
    return 'モデルをダウンロード ($size)';
  }

  @override
  String get modelDownloadNote =>
      'Wi-Fiでのダウンロードをおすすめします。ダウンロード中はアプリを閉じないでください。';

  @override
  String get modelDeleteConfirmTitle => 'モデルを削除しますか？';

  @override
  String get modelDeleteConfirmBody =>
      '端末からモデルファイルを削除します。もう一度使うには再ダウンロードが必要です。';

  @override
  String get modelErrInvalidUrl => '.litertlmファイルのURLを入力してください。';

  @override
  String modelErrHttp(String detail) {
    return 'サーバーからファイルを取得できませんでした ($detail)。';
  }

  @override
  String get modelErrNetwork => '接続が切れました。もう一度押すと続きから再開します。';

  @override
  String get modelErrChecksum => 'ダウンロードしたファイルが壊れていたため削除しました。もう一度ダウンロードしてください。';

  @override
  String get modelErrStorage => 'ファイルを保存できませんでした。空き容量を確認してください。';

  @override
  String get aiTestTitle => '解析テスト';

  @override
  String get aiTestHint => '明日の午後3時 歯医者の予約';

  @override
  String get aiTestRun => '解析してみる';

  @override
  String get aiTestRunning => '解析中…';

  @override
  String aiTestTook(String seconds) {
    return '$seconds秒';
  }

  @override
  String aiTestFailed(String detail) {
    return 'モデルが解析できなかったため、基本ルールの結果を表示します ($detail)。';
  }

  @override
  String get aiErrUnsupported => 'この端末ではAIモデルを実行できません。';

  @override
  String get aiInterpreted => 'AI解析';

  @override
  String get aiTestTitleLabel => 'タイトル';

  @override
  String get aiTestDateLabel => '日付';

  @override
  String get aiTestTimeLabel => '時間';

  @override
  String get aiTestTagsLabel => 'タグ';

  @override
  String get tabPlan => 'カレンダー';

  @override
  String get tabLibrary => '一覧';

  @override
  String get tabRecord => '記録';

  @override
  String get tomorrow => '明日';

  @override
  String get yesterday => '昨日';

  @override
  String get now => '現在';

  @override
  String get goToday => '今日へ';

  @override
  String get time => '時刻';

  @override
  String get noTime => '時刻なし';

  @override
  String get clear => 'クリア';

  @override
  String get close => '閉じる';

  @override
  String get delete => '削除';

  @override
  String get save => '保存';

  @override
  String get undo => '元に戻す';

  @override
  String get retry => '再試行';

  @override
  String get show => '表示';

  @override
  String get hide => '閉じる';

  @override
  String get showAll => 'すべて表示';

  @override
  String get discard => '破棄';

  @override
  String get discardTitle => '入力した内容を破棄しますか？';

  @override
  String get keepWriting => '入力を続ける';

  @override
  String get composeHint => '明日15時に歯医者';

  @override
  String addAt(String when) {
    return '$whenに追加';
  }

  @override
  String addedNote(String when) {
    return '$whenに追加しました';
  }

  @override
  String doneNote(String title) {
    return '完了: $title';
  }

  @override
  String get deletedNote => '削除しました';

  @override
  String movedNote(String when) {
    return '$whenに移しました';
  }

  @override
  String get markDone => '完了';

  @override
  String get markOpen => '未完了に戻す';

  @override
  String get moveToday => '今日へ';

  @override
  String get moveTomorrow => '明日へ移す';

  @override
  String get anytime => 'いつでも';

  @override
  String get byTime => '時刻順';

  @override
  String doneCount(int count) {
    return '完了 $count';
  }

  @override
  String leftCount(int count) {
    return '残り$count件';
  }

  @override
  String allDone(int count) {
    return '$count件すべて完了';
  }

  @override
  String get nothingPlanned => '予定なし';

  @override
  String get dayEmptyToday => '今日のタスクはありません';

  @override
  String get dayEmpty => 'この日のタスクはありません';

  @override
  String get dayEmptyBody => '目盛りの空いた所をタップすると、その時刻で追加できます。';

  @override
  String overdueCount(int count) {
    return '過去の日に残ったタスク $count件';
  }

  @override
  String overdueMoved(int count) {
    return '$count件を今日に移しました';
  }

  @override
  String rulerLabel(int count) {
    return '1日の目盛り、時刻のあるタスク $count件';
  }

  @override
  String get rulerHint => '目盛りをドラッグして時刻を決めます。上の時刻をタップすると直接入力できます。';

  @override
  String get rulerHintBusy => '点はその日にあるタスクです。目盛りをドラッグして時刻を決めます。';

  @override
  String get loadFailed => 'タスクを読み込めませんでした';

  @override
  String get loadFailedBody => '接続を確認して、もう一度お試しください。';

  @override
  String get saveFailed => '変更がアカウントに保存されませんでした';

  @override
  String get thisWeekend => '今週末';

  @override
  String get nextMonday => '来週の月曜';

  @override
  String get previousMonth => '前の月';

  @override
  String get nextMonth => '次の月';

  @override
  String get noteAndSteps => 'メモ・手順';

  @override
  String get tagHint => 'タグを入力';

  @override
  String tagLimit(int count) {
    return 'タグは$count個までです';
  }

  @override
  String get recurrenceWeekdays => '平日';

  @override
  String get recurrenceYearly => '毎年';

  @override
  String recurrenceUntil(String when) {
    return '$whenまで';
  }

  @override
  String get reminder1day => '1日前';

  @override
  String reminderMinutes(int count) {
    return '$count分前';
  }

  @override
  String reminderOnDay(String time) {
    return '当日 $time';
  }

  @override
  String get reminderBlocked => '通知がオフです。端末の設定でBrioDoの通知をオンにしてください。';

  @override
  String channelReminder(String label) {
    return 'リマインダー · $label';
  }

  @override
  String get filterOpen => '未完了';

  @override
  String get filterDone => '完了';

  @override
  String get noDone => '完了したタスクはまだありません';

  @override
  String get noRepeating => '繰り返しのタスクはありません';

  @override
  String get recordThisWeek => '今週完了したタスク';

  @override
  String get sameAsLastWeek => '先週の同じ時点と同じ';

  @override
  String moreThanLastWeek(int count) {
    return '先週の同じ時点より$count件多い';
  }

  @override
  String lessThanLastWeek(int count) {
    return '先週の同じ時点より$count件少ない';
  }

  @override
  String get statsBest => '最長連続';

  @override
  String get recentWeeks => '最近の記録';

  @override
  String heatLabel(int weeks, int count) {
    return '最近$weeks週間で$count件完了';
  }

  @override
  String get doneHours => '完了した時間帯';

  @override
  String peakHour(String range, int count) {
    return '$rangeが最多（$count件）';
  }

  @override
  String get recordEmpty => 'まだ記録がありません';

  @override
  String get recordEmptyBody => 'タスクを完了すると、日付と時間帯ごとにここに記録されます。';

  @override
  String get badgeEarned => '獲得済み';

  @override
  String get badgeLocked => '未獲得';

  @override
  String badgeNew(String name) {
    return '新しいバッジ: $name';
  }

  @override
  String get look => '表示';

  @override
  String get tasks => 'タスク';

  @override
  String get fieldColor => '色';

  @override
  String get colorMint => 'ミント';

  @override
  String get colorSky => 'スカイ';

  @override
  String get colorIris => 'アイリス';

  @override
  String get colorPeach => 'ピーチ';

  @override
  String get colorStone => 'ストーン';

  @override
  String get completeDeletes => '完了したら削除';

  @override
  String get completeDeletesBody => 'オンにすると、完了したタスクは一覧にも記録にも残りません。';

  @override
  String get calendarDenied => 'カレンダーの権限がないためオンにできませんでした';

  @override
  String calendarFailed(String detail) {
    return 'カレンダーに接続できませんでした: $detail';
  }

  @override
  String get calendarLastFailed => '前回の書き出しに失敗しました。オフにしてからオンにすると再接続します。';

  @override
  String get importFailed => 'ログインしましたが、端末のタスクは移せませんでした。ログアウトするとそのまま残っています。';

  @override
  String get accountData => 'データ';

  @override
  String get deleteAccountTitle => 'アカウントとデータを削除';

  @override
  String get deleteAccountBody => 'アカウントに保存されたタスクとアカウントをすべて削除します。元に戻せません。';

  @override
  String get deleteAccountConfirm => 'すべて削除';

  @override
  String get deleteAccountDone => 'アカウントとデータを削除しました';

  @override
  String deleteAccountFailed(String detail) {
    return '削除できませんでした: $detail';
  }

  @override
  String get privacyPolicy => 'プライバシーポリシー';

  @override
  String get licenses => 'オープンソースライセンス';

  @override
  String get onboardExample => '金曜日 午後7時 家族と夕食';

  @override
  String get onboardTitle => '書けば、その時刻に置かれます';

  @override
  String get onboardBody => '日付と時刻を文に混ぜて書いてください。ログインは不要で、タスクはこの端末に保存されます。';

  @override
  String nextUp(String time, String title) {
    return '次は$time $title';
  }

  @override
  String badgesNew(int count) {
    return '新しいバッジ $count個';
  }
}
