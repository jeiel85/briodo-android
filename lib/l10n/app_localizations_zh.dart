// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get today => '今天';

  @override
  String get settings => '设置';

  @override
  String get account => '账户';

  @override
  String get notSignedInSubtitle => '登录后可在其他设备上查看相同的待办。';

  @override
  String get signInWithGoogle => '使用 Google 登录';

  @override
  String get linkGoogle => '关联 Google 账户';

  @override
  String get anonymousAccount => '未命名账号';

  @override
  String get anonymousSubtitle => '关联 Google 账号后可在其他设备上使用。';

  @override
  String get signOut => '退出登录';

  @override
  String get syncedToCloud => '正在同步到 Google 账户';

  @override
  String get syncedSubtitle => '在所有已登录设备上显示相同的待办。';

  @override
  String get deviceOnly => '仅保存在此设备';

  @override
  String get notifications => '通知';

  @override
  String get allDayReminderTime => '无时间事项的提醒';

  @override
  String get allDayReminderTimeSubtitle => '开启提醒但没有时间的事项会在此时提醒。';

  @override
  String get calendarSync => '导出到 Google 日历';

  @override
  String get calendarSyncSubtitle => '将添加或编辑的事项写入 BrioDo 日历。在日历中的修改不会同步回应用。';

  @override
  String get calendarNoTimeAllday => '将无时间事项导出为全天日程';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get addTodo => '新建事项';

  @override
  String get editTodo => '编辑事项';

  @override
  String get fieldNote => '备注';

  @override
  String get fieldPriority => '优先级';

  @override
  String get fieldReminder => '提醒';

  @override
  String get fieldTags => '标签';

  @override
  String get priorityLow => '低';

  @override
  String get priorityMedium => '中';

  @override
  String get priorityHigh => '高';

  @override
  String get priorityUrgent => '紧急';

  @override
  String get reminderNone => '关闭';

  @override
  String get reminderAtTime => '准点';

  @override
  String get reminder10min => '提前 10 分钟';

  @override
  String get reminder30min => '提前 30 分钟';

  @override
  String get reminder1hour => '提前 1 小时';

  @override
  String get addSubtask => '添加子任务';

  @override
  String get fieldRecurrence => '重复';

  @override
  String get recurrenceNone => '不重复';

  @override
  String get recurrenceDaily => '每天';

  @override
  String get recurrenceWeekly => '每周';

  @override
  String get recurrenceMonthly => '每月';

  @override
  String get recurrenceEndNone => '无结束日期';

  @override
  String get searchHint => '搜索内容、备注、标签';

  @override
  String searchEmpty(String query) {
    return '没有与“$query”匹配的事项';
  }

  @override
  String get filterAll => '全部';

  @override
  String get noTodos => '没有剩余待办';

  @override
  String todosCount(int count) {
    return '$count项';
  }

  @override
  String get statsStreak => '连续';

  @override
  String get statsTotal => '总计';

  @override
  String streakDays(int days) {
    return '$days天';
  }

  @override
  String get onboardStart => '开始使用';

  @override
  String get themeMode => '主题';

  @override
  String get themeSystem => '跟随系统';

  @override
  String get themeLight => '浅色';

  @override
  String get themeDark => '深色';

  @override
  String get fontSize => '字体大小';

  @override
  String get fontSizeSmall => '小';

  @override
  String get fontSizeMedium => '默认';

  @override
  String get fontSizeLarge => '大';

  @override
  String get fontSizeXLarge => '更大';

  @override
  String get statusBarOngoing => '在通知栏显示今日待办';

  @override
  String get statusBarOngoingSubtitle => '静默显示剩余数量和第一项。';

  @override
  String get achievements => '徽章';

  @override
  String get actionCancel => '取消';

  @override
  String get migrateDialogTitle => '要移动此设备上的待办吗？';

  @override
  String migrateDialogBody(int count) {
    return '此设备上有$count项待办。移到账号后可在其他设备上查看。';
  }

  @override
  String get migrateDeclineButton => '不移动，直接登录';

  @override
  String get migrateAcceptButton => '迁移';

  @override
  String get snackLoginSuccess => '已登录';

  @override
  String snackLoginMigrated(int count) {
    return '已登录并移动$count项待办';
  }

  @override
  String snackLoginFailed(String detail) {
    return '登录失败: $detail';
  }

  @override
  String get snackLogoutSuccess => '已退出登录。之后将保存在此设备。';

  @override
  String snackLogoutFailed(String detail) {
    return '退出登录失败: $detail';
  }

  @override
  String get webNoGoogleLogin => '网页端尚不支持 Google 登录,请使用移动 App。';

  @override
  String get smartInputSettings => '自然语言输入';

  @override
  String get smartInputEngine => '解析方式';

  @override
  String get smartInputEngineLocal => '基本规则';

  @override
  String get smartInputEngineOndevice => '设备端 AI 模型';

  @override
  String get modelStatus => '模型状态';

  @override
  String get modelStatusNotDownloaded => '未下载';

  @override
  String modelStatusDownloading(String progress, String speed) {
    return '$progress% · $speed MB/s';
  }

  @override
  String get modelStatusReady => '可以使用';

  @override
  String get modelDownloadUrl => '模型文件地址';

  @override
  String get modelDownloadUrlHint => 'https://…/model.litertlm';

  @override
  String get modelDownloadButton => '下载模型';

  @override
  String get modelDeleteButton => '删除模型';

  @override
  String get modelDownloadCancelButton => '取消下载';

  @override
  String get modelHardwareWarning => '根据设备性能，解析可能需要几秒钟。模型失败时会改用基本规则。';

  @override
  String get aiIntro => '由设备上的 AI 模型解析你输入的句子，内容不会离开设备。';

  @override
  String get aiModelChoose => '模型';

  @override
  String aiModelLightDesc(String size) {
    return '轻量快速 · $size';
  }

  @override
  String aiModelAccurateDesc(String size) {
    return '更准确 · $size · 建议 8GB 以上内存';
  }

  @override
  String get aiModelCustom => '自定义';

  @override
  String get aiModelCustomDesc => '通过 .litertlm 文件地址下载';

  @override
  String get modelStatusVerifying => '正在检查文件…';

  @override
  String modelDownloadButtonSized(String size) {
    return '下载模型 ($size)';
  }

  @override
  String get modelDownloadNote => '建议在 Wi-Fi 下下载。下载期间请不要关闭应用。';

  @override
  String get modelDeleteConfirmTitle => '要删除模型吗？';

  @override
  String get modelDeleteConfirmBody => '将从设备上删除模型文件。再次使用需要重新下载。';

  @override
  String get modelErrInvalidUrl => '请输入 .litertlm 文件的地址。';

  @override
  String modelErrHttp(String detail) {
    return '无法从服务器获取文件 ($detail)。';
  }

  @override
  String get modelErrNetwork => '连接已断开。再次点击可继续下载。';

  @override
  String get modelErrChecksum => '下载的文件已损坏并被删除，请重新下载。';

  @override
  String get modelErrStorage => '无法保存文件，请检查存储空间。';

  @override
  String get aiTestTitle => '解析测试';

  @override
  String get aiTestHint => '明天下午3点 牙医预约';

  @override
  String get aiTestRun => '试着解析';

  @override
  String get aiTestRunning => '解析中…';

  @override
  String aiTestTook(String seconds) {
    return '用时 $seconds 秒';
  }

  @override
  String aiTestFailed(String detail) {
    return '模型未能解析，显示基本规则的结果 ($detail)。';
  }

  @override
  String get aiErrUnsupported => '此设备无法运行 AI 模型。';

  @override
  String get aiInterpreted => 'AI 解析';

  @override
  String get aiTestTitleLabel => '标题';

  @override
  String get aiTestDateLabel => '日期';

  @override
  String get aiTestTimeLabel => '时间';

  @override
  String get aiTestTagsLabel => '标签';

  @override
  String get tabPlan => '日历';

  @override
  String get tabLibrary => '清单';

  @override
  String get tabRecord => '记录';

  @override
  String get tomorrow => '明天';

  @override
  String get yesterday => '昨天';

  @override
  String get now => '现在';

  @override
  String get goToday => '回到今天';

  @override
  String get time => '时间';

  @override
  String get noTime => '无时间';

  @override
  String get clear => '清除';

  @override
  String get close => '关闭';

  @override
  String get delete => '删除';

  @override
  String get save => '保存';

  @override
  String get undo => '撤销';

  @override
  String get retry => '重试';

  @override
  String get show => '显示';

  @override
  String get hide => '收起';

  @override
  String get showAll => '查看全部';

  @override
  String get discard => '放弃';

  @override
  String get discardTitle => '要放弃已输入的内容吗？';

  @override
  String get keepWriting => '继续编辑';

  @override
  String get composeHint => '明天下午3点看牙';

  @override
  String addAt(String when) {
    return '添加到$when';
  }

  @override
  String addedNote(String when) {
    return '已添加到$when';
  }

  @override
  String doneNote(String title) {
    return '已完成：$title';
  }

  @override
  String get deletedNote => '已删除';

  @override
  String movedNote(String when) {
    return '已移到$when';
  }

  @override
  String get markDone => '完成';

  @override
  String get markOpen => '重新打开';

  @override
  String get moveToday => '移到今天';

  @override
  String get moveTomorrow => '移到明天';

  @override
  String get anytime => '任意时间';

  @override
  String get byTime => '按时间';

  @override
  String doneCount(int count) {
    return '已完成 $count';
  }

  @override
  String leftCount(int count) {
    return '还剩$count项';
  }

  @override
  String allDone(int count) {
    return '$count项全部完成';
  }

  @override
  String get nothingPlanned => '没有安排';

  @override
  String get dayEmptyToday => '今天没有待办';

  @override
  String get dayEmpty => '这一天没有待办';

  @override
  String get dayEmptyBody => '点按刻度尺的空白处，即可在该时间添加。';

  @override
  String overdueCount(int count) {
    return '之前还剩$count项';
  }

  @override
  String overdueMoved(int count) {
    return '已将$count项移到今天';
  }

  @override
  String rulerLabel(int count) {
    return '一天的刻度尺，$count项有时间';
  }

  @override
  String get rulerHint => '拖动刻度尺设定时间，点按上方时间可直接输入。';

  @override
  String get rulerHintBusy => '圆点是当天已有的事项。拖动刻度尺设定时间。';

  @override
  String get loadFailed => '无法加载待办';

  @override
  String get loadFailedBody => '请检查网络后重试。';

  @override
  String get saveFailed => '更改未能保存到你的账号';

  @override
  String get thisWeekend => '这个周末';

  @override
  String get nextMonday => '下周一';

  @override
  String get previousMonth => '上个月';

  @override
  String get nextMonth => '下个月';

  @override
  String get noteAndSteps => '备注和步骤';

  @override
  String get tagHint => '输入标签';

  @override
  String tagLimit(int count) {
    return '最多$count个标签';
  }

  @override
  String get recurrenceWeekdays => '工作日';

  @override
  String get recurrenceYearly => '每年';

  @override
  String recurrenceUntil(String when) {
    return '直到$when';
  }

  @override
  String get reminder1day => '1天前';

  @override
  String reminderMinutes(int count) {
    return '$count分钟前';
  }

  @override
  String reminderOnDay(String time) {
    return '当天 $time';
  }

  @override
  String get reminderBlocked => '通知已关闭。请在设备设置中为 BrioDo 开启通知。';

  @override
  String channelReminder(String label) {
    return '提醒 · $label';
  }

  @override
  String get filterOpen => '待办';

  @override
  String get filterDone => '已完成';

  @override
  String get noDone => '还没有已完成的事项';

  @override
  String get noRepeating => '没有重复事项';

  @override
  String get recordThisWeek => '本周完成';

  @override
  String get sameAsLastWeek => '与上周同期相同';

  @override
  String moreThanLastWeek(int count) {
    return '比上周同期多$count项';
  }

  @override
  String lessThanLastWeek(int count) {
    return '比上周同期少$count项';
  }

  @override
  String get statsBest => '最长连续';

  @override
  String get recentWeeks => '最近记录';

  @override
  String heatLabel(int weeks, int count) {
    return '最近$weeks周完成$count项';
  }

  @override
  String get doneHours => '完成的时段';

  @override
  String peakHour(String range, int count) {
    return '$range 最多（$count项）';
  }

  @override
  String get recordEmpty => '还没有记录';

  @override
  String get recordEmptyBody => '完成事项后，会按日期和时段记录在这里。';

  @override
  String get badgeEarned => '已获得';

  @override
  String get badgeLocked => '未获得';

  @override
  String badgeNew(String name) {
    return '新徽章：$name';
  }

  @override
  String get look => '外观';

  @override
  String get tasks => '待办';

  @override
  String get fieldColor => '颜色';

  @override
  String get colorMint => '薄荷';

  @override
  String get colorSky => '天蓝';

  @override
  String get colorIris => '鸢尾';

  @override
  String get colorPeach => '蜜桃';

  @override
  String get colorStone => '石灰';

  @override
  String get completeDeletes => '完成后直接删除';

  @override
  String get completeDeletesBody => '开启后，已完成的事项不会保留在清单和记录中。';

  @override
  String get calendarDenied => '没有日历权限，无法开启';

  @override
  String calendarFailed(String detail) {
    return '无法连接日历：$detail';
  }

  @override
  String get calendarLastFailed => '上次导出失败。关闭后重新开启即可重新连接。';

  @override
  String get importFailed => '已登录，但设备上的待办未能移动。退出登录后它们仍在。';

  @override
  String get accountData => '数据';

  @override
  String get deleteAccountTitle => '删除账号和数据';

  @override
  String get deleteAccountBody => '将删除账号中的所有待办以及账号本身，且无法撤销。';

  @override
  String get deleteAccountConfirm => '全部删除';

  @override
  String get deleteAccountDone => '账号和数据已删除';

  @override
  String deleteAccountFailed(String detail) {
    return '无法删除：$detail';
  }

  @override
  String get privacyPolicy => '隐私政策';

  @override
  String get licenses => '开源许可';

  @override
  String get onboardExample => '周五晚上7点家庭聚餐';

  @override
  String get onboardTitle => '写下来，就排到对应时间';

  @override
  String get onboardBody => '把日期和时间直接写进句子里。无需登录，待办保存在此设备。';

  @override
  String nextUp(String time, String title) {
    return '下一项 $time $title';
  }

  @override
  String badgesNew(int count) {
    return '$count枚新徽章';
  }
}
