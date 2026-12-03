// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'BrioDo';

  @override
  String get today => '今天';

  @override
  String get settings => '设置';

  @override
  String get account => '账户';

  @override
  String get storage => '保存方式';

  @override
  String get notSignedIn => '未登录';

  @override
  String get notSignedInSubtitle => '事项仅保存在本机。使用 Google 登录可同步到云端。';

  @override
  String get signInWithGoogle => '使用 Google 登录';

  @override
  String get linkGoogle => '关联 Google 账户';

  @override
  String get anonymousAccount => '匿名账户 (v1.1.17 之前的用户)';

  @override
  String get anonymousSubtitle => '关联 Google 账户后可在其他设备使用。';

  @override
  String get signOut => '退出登录';

  @override
  String get syncedToCloud => '正在同步到 Google 账户';

  @override
  String get syncedSubtitle => '在多台设备上查看相同的事项。';

  @override
  String get deviceOnly => '仅保存在本机';

  @override
  String get deviceOnlySubtitle => '不登录也可以添加和编辑事项。';

  @override
  String get notifications => '通知';

  @override
  String get allDayReminderTime => '全天事项提醒时间';

  @override
  String get allDayReminderTimeSubtitle => '未设置时间的事项的提醒发送时刻';

  @override
  String get calendarSync => 'Google 日历同步';

  @override
  String get calendarSyncSubtitle => '将事项与 Google 日历中的 BrioDo 日历双向同步';

  @override
  String get calendarNoTimePolicy => '无时间的事项';

  @override
  String get calendarNoTimeAllday => '作为全天事件同步';

  @override
  String get calendarNoTimeSkip => '不同步';

  @override
  String get language => '语言';

  @override
  String get languageSystem => '跟随系统';

  @override
  String get languageKorean => '한국어';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageJapanese => '日本語';

  @override
  String get languageChinese => '中文';

  @override
  String get noTodosToday => '今天没有事项\n点击 + 添加';

  @override
  String get noTodosOnDate => '这一天没有事项';

  @override
  String errorPrefix(String detail) {
    return '错误: $detail';
  }

  @override
  String get addTodo => '新建事项';

  @override
  String get editTodo => '编辑事项';

  @override
  String get fieldText => '内容';

  @override
  String get fieldTextHint => '例如: 运动 30 分钟';

  @override
  String get fieldNote => '备注 (可选)';

  @override
  String get fieldAllDay => '全天';

  @override
  String get fieldClearTime => '清除时间';

  @override
  String get fieldPriority => '优先级';

  @override
  String get fieldReminder => '提醒';

  @override
  String get fieldTags => '标签 (逗号分隔)';

  @override
  String get fieldTagsHint => '例如: 运动, 健康';

  @override
  String get noTimeNoReminderHint => '未指定时间时,提醒可能无法被安排。';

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
  String get fieldSubtasks => '子任务';

  @override
  String get addSubtask => '添加子任务';

  @override
  String get subtaskHint => '输入后按 Enter';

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
  String get recurrenceEnd => '重复结束日';

  @override
  String get recurrenceEndNone => '无限期';

  @override
  String subtaskProgress(int done, int total) {
    return '$done/$total';
  }

  @override
  String get search => '搜索';

  @override
  String get searchHint => '内容, 备注, 标签';

  @override
  String get searchEmpty => '没有结果';

  @override
  String get allView => '全部';

  @override
  String get lists => '标签';

  @override
  String get stats => '统计';

  @override
  String get filterAll => '全部';

  @override
  String get filterMonth => '本月';

  @override
  String get filterWeek => '本周';

  @override
  String get noTodos => '没有事项';

  @override
  String get noTags => '暂无标签';

  @override
  String todosCount(int count) {
    return '$count 项';
  }

  @override
  String get statsThisWeek => '本周';

  @override
  String get statsThisMonth => '本月';

  @override
  String get statsStreak => '连续';

  @override
  String get statsTotal => '总完成';

  @override
  String get statsContribution => '近期活动';

  @override
  String get statsCompleted => '已完成';

  @override
  String streakDays(int days) {
    return '$days 天';
  }

  @override
  String get onboardTitle1 => '欢迎使用 BrioDo';

  @override
  String get onboardBody1 => '贴在日历上的轻快待办应用。';

  @override
  String get onboardTitle2 => '日历就是清单';

  @override
  String get onboardBody2 => '通过日期旁的小点,一眼掌握节奏。';

  @override
  String get onboardTitle3 => '需要时再同步';

  @override
  String get onboardBody3 => '不登录也能使用,稍后用 Google 登录可在多设备同步。';

  @override
  String get onboardTitle4 => '提醒与统计';

  @override
  String get onboardBody4 => '截止提醒、连续天数、成就 — 给坚持者准备的工具。';

  @override
  String get onboardSkip => '跳过';

  @override
  String get onboardNext => '下一步';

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
  String get defaultView => '默认视图';

  @override
  String get viewDate => '日历';

  @override
  String get viewAll => '全部';

  @override
  String get viewLists => '标签';

  @override
  String get completeMode => '完成处理';

  @override
  String get completeToggle => '切换状态';

  @override
  String get completeDelete => '立即删除';

  @override
  String get statusBarOngoing => '状态栏常驻';

  @override
  String get statusBarOngoingSubtitle => '在状态栏持续显示今天的事项数量';

  @override
  String get achievements => '成就';

  @override
  String get actionCancel => '取消';

  @override
  String get actionAdd => '添加';

  @override
  String get actionSave => '保存';

  @override
  String get migrateDialogTitle => '将本机事项迁移到云端?';

  @override
  String migrateDialogBody(int count) {
    return '本机当前保存了 $count 个事项。\n迁移到 Google 账户后可在其他设备查看。';
  }

  @override
  String get migrateDeclineButton => '否, 仅登录';

  @override
  String get migrateAcceptButton => '迁移';

  @override
  String get snackLoginSuccess => '已登录。';

  @override
  String snackLoginMigrated(int count) {
    return '已登录。已将 $count 个事项迁移到 Google 账户。';
  }

  @override
  String snackLoginFailed(String detail) {
    return '登录失败: $detail';
  }

  @override
  String get snackLogoutSuccess => '已退出登录。回到本地存储。';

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
  String smartParsingError(String detail) {
    return '스마트 분석 오류: $detail';
  }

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
}
