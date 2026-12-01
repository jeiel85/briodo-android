import 'dart:async' show Timer, unawaited;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_localizations.dart';
import '../models/subtask.dart';
import '../models/todo.dart';
import '../providers/achievements_provider.dart';
import '../providers/app_settings_provider.dart';
import '../providers/todos_provider.dart';
import '../services/analytics_service.dart';
import '../services/calendar_sync_service.dart';
import '../services/notifications_service.dart';
import '../services/todo_parser.dart';
import '../theme.dart';
import 'brio_components.dart';

/// Todo의 알림 발송 시각 계산.
DateTime? scheduleAtFor(Todo todo, AppSettings settings) {
  if (todo.reminderOffset < 0) return null;
  final dateParts = todo.date.split('-');
  if (dateParts.length != 3) return null;
  final y = int.tryParse(dateParts[0]);
  final m = int.tryParse(dateParts[1]);
  final d = int.tryParse(dateParts[2]);
  if (y == null || m == null || d == null) return null;
  if (todo.time.isEmpty) {
    return DateTime(
      y,
      m,
      d,
      settings.allDayReminderHour,
      settings.allDayReminderMinute,
    );
  }
  final tp = todo.time.split(':');
  if (tp.length < 2) return null;
  final hh = int.tryParse(tp[0]);
  final mm = int.tryParse(tp[1]);
  if (hh == null || mm == null) return null;
  return DateTime(y, m, d, hh, mm)
      .subtract(Duration(minutes: todo.reminderOffset));
}

/// 키보드 밀착형 초고속 스마트 입력 및 편집 바텀시트.
Future<void> openTodoEditorSheet(
  BuildContext context, {
  required WidgetRef ref,
  Todo? initial,
  String? defaultDate,
  List<String>? initialTags,
  String? initialPriority,
}) async {
  final String date = defaultDate ?? ref.read(selectedDateProvider);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _TodoEditorSheet(
      initial: initial,
      defaultDate: date,
      initialTags: initialTags,
      initialPriority: initialPriority,
    ),
  );
}

enum _QuickDrawer { none, date, time, priority, tags }

class _TodoEditorSheet extends ConsumerStatefulWidget {
  const _TodoEditorSheet({
    this.initial,
    required this.defaultDate,
    this.initialTags,
    this.initialPriority,
  });

  final Todo? initial;
  final String defaultDate;
  final List<String>? initialTags;
  final String? initialPriority;

  @override
  ConsumerState<_TodoEditorSheet> createState() => _TodoEditorSheetState();
}

class _TodoEditorSheetState extends ConsumerState<_TodoEditorSheet> {
  late final TextEditingController _textCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _customTagCtrl;
  late final TextEditingController _subInputCtrl;
  late final FocusNode _titleFocus;

  late String _date;
  late String _time;
  late String _priority;
  late List<String> _tags;
  late int _reminderOffset;
  late List<Subtask> _subtasks;
  late String _recurrence;
  late String _recurrenceEnd;

  bool _showDetails = false;
  _QuickDrawer _drawer = _QuickDrawer.none;
  int _addedInSession = 0;

  // 스마트 입력 파서 관련 상태
  ParsedTodoResult? _parsedResult;
  bool _cleanTitleOnSave = true;
  bool _isParsing = false;
  Timer? _debounceTimer;

  DateTime? _lastParsedDate;
  String? _lastParsedTime;
  String? _lastParsedPriority;
  List<String> _lastParsedTags = const [];

  static const _priorities = ['low', 'medium', 'high', 'urgent'];
  static const _reminderOffsets = [-1, 0, 10, 30, 60];
  static const _recurrences = ['none', 'daily', 'weekly', 'monthly'];
  static const _starterTags = ['업무', '개인', '운동', '쇼핑', '건강', '약속', '학업'];

  @override
  void initState() {
    super.initState();
    final i = widget.initial;
    _textCtrl = TextEditingController(text: i?.text ?? '');
    _descCtrl = TextEditingController(text: i?.description ?? '');
    _customTagCtrl = TextEditingController();
    _subInputCtrl = TextEditingController();
    _titleFocus = FocusNode();

    _date = i?.date ?? widget.defaultDate;
    _time = i?.time ?? '';
    _priority = i?.priority ?? widget.initialPriority ?? 'medium';
    _tags = List<String>.from(i?.tags ?? widget.initialTags ?? const <String>[]);
    _reminderOffset = i?.reminderOffset ?? -1;
    _subtasks = List<Subtask>.from(i?.subtasks ?? const <Subtask>[]);
    _recurrence = i?.recurrence ?? 'none';
    _recurrenceEnd = i?.recurrenceEnd ?? '';

    // 편집 모드에서 메모/서브태스크/알림/반복이 이미 있으면 세부 패널 자동 펼침
    if (i != null &&
        (i.description.isNotEmpty ||
            i.subtasks.isNotEmpty ||
            i.reminderOffset >= 0 ||
            i.recurrence != 'none')) {
      _showDetails = true;
    }

    if (i == null) {
      _textCtrl.addListener(_onTextChanged);
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    if (widget.initial == null) {
      _textCtrl.removeListener(_onTextChanged);
    }
    _textCtrl.dispose();
    _descCtrl.dispose();
    _customTagCtrl.dispose();
    _subInputCtrl.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  void _onTextChanged() {
    final text = _textCtrl.text;
    if (text.isEmpty) {
      _debounceTimer?.cancel();
      setState(() {
        _parsedResult = null;
        _lastParsedDate = null;
        _lastParsedTime = null;
        _lastParsedPriority = null;
        _lastParsedTags = const [];
        _isParsing = false;
      });
      return;
    }

    final resultLocal = TodoParser.parse(text);
    setState(() {
      _parsedResult = resultLocal;
      _updateFieldsFromResult(resultLocal);
    });

    final settings = ref.read(appSettingsProvider);
    if (settings.smartInputEngine == 'local') {
      _debounceTimer?.cancel();
      if (_isParsing) setState(() => _isParsing = false);
      return;
    }

    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 900), () async {
      if (!mounted) return;
      setState(() => _isParsing = true);
      try {
        final resultSmart = await TodoParser.parseSmart(text, settings);
        if (!mounted || _textCtrl.text != text) return;
        setState(() {
          _parsedResult = resultSmart;
          _updateFieldsFromResult(resultSmart);
          _isParsing = false;
        });
      } catch (_) {
        if (mounted) setState(() => _isParsing = false);
      }
    });
  }

  void _updateFieldsFromResult(ParsedTodoResult result) {
    if (result.date != null) {
      if (_lastParsedDate != result.date) {
        _date = dateKey(result.date!);
        _lastParsedDate = result.date;
      }
    } else if (_lastParsedDate != null) {
      _date = widget.defaultDate;
      _lastParsedDate = null;
    }

    if (result.time != null) {
      if (_lastParsedTime != result.time) {
        _time = result.time!;
        _lastParsedTime = result.time;
      }
    } else if (_lastParsedTime != null) {
      _time = '';
      _lastParsedTime = null;
    }

    if (result.priority != null) {
      if (_lastParsedPriority != result.priority) {
        _priority = result.priority!;
        _lastParsedPriority = result.priority;
      }
    } else if (_lastParsedPriority != null) {
      _priority = widget.initialPriority ?? 'medium';
      _lastParsedPriority = null;
    }

    final newTags =
        result.tags.where((t) => !_lastParsedTags.contains(t)).toList();
    if (newTags.isNotEmpty) {
      for (final tag in newTags) {
        if (!_tags.contains(tag)) _tags = [..._tags, tag];
      }
      _lastParsedTags = List<String>.from(result.tags);
    }
  }

  void _toggleDrawer(_QuickDrawer d) {
    unawaited(HapticFeedback.selectionClick());
    setState(() => _drawer = _drawer == d ? _QuickDrawer.none : d);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: parseDateKey(_date),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      setState(() {
        _date = dateKey(picked);
        _drawer = _QuickDrawer.none;
      });
    }
  }

  Future<void> _pickTime() async {
    TimeOfDay initial;
    if (_time.isEmpty) {
      initial = TimeOfDay.now();
    } else {
      final p = _time.split(':');
      initial = TimeOfDay(
        hour: int.tryParse(p[0]) ?? 9,
        minute: p.length > 1 ? (int.tryParse(p[1]) ?? 0) : 0,
      );
    }
    final picked =
        await showTimePicker(context: context, initialTime: initial);
    if (picked != null) {
      setState(() {
        _time =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
        _drawer = _QuickDrawer.none;
      });
    }
  }

  Future<void> _pickRecurrenceEnd() async {
    final base = _recurrenceEnd.isNotEmpty
        ? parseDateKey(_recurrenceEnd)
        : parseDateKey(_date).add(const Duration(days: 30));
    final picked = await showDatePicker(
      context: context,
      initialDate: base,
      firstDate: parseDateKey(_date),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _recurrenceEnd = dateKey(picked));
  }

  void _toggleTag(String tag) {
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      if (_tags.contains(tag)) {
        _tags = _tags.where((e) => e != tag).toList();
      } else {
        _tags = [..._tags, tag];
      }
    });
  }

  void _addCustomTag() {
    final raw = _customTagCtrl.text.trim().replaceAll('#', '');
    if (raw.isEmpty) return;
    setState(() {
      if (!_tags.contains(raw)) _tags = [..._tags, raw];
      _customTagCtrl.clear();
    });
  }

  void _addSubtask() {
    final t = _subInputCtrl.text.trim();
    if (t.isEmpty) return;
    setState(() {
      _subtasks = [
        ..._subtasks,
        Subtask(
          id: 'sub-${DateTime.now().microsecondsSinceEpoch}-${_subtasks.length}',
          text: t,
        ),
      ];
      _subInputCtrl.clear();
    });
  }

  void _toggleSubtask(int idx) {
    setState(() {
      _subtasks = [
        for (var i = 0; i < _subtasks.length; i++)
          if (i == idx)
            _subtasks[i].copyWith(completed: !_subtasks[i].completed)
          else
            _subtasks[i],
      ];
    });
  }

  void _removeSubtask(int idx) {
    setState(() {
      _subtasks = [
        for (var i = 0; i < _subtasks.length; i++)
          if (i != idx) _subtasks[i],
      ];
    });
  }

  Future<void> _submit({bool keepOpen = false}) async {
    String text = _textCtrl.text.trim();
    if (text.isEmpty) {
      unawaited(HapticFeedback.vibrate());
      return;
    }
    unawaited(HapticFeedback.lightImpact());

    if (widget.initial == null && _cleanTitleOnSave && _parsedResult != null) {
      text = _parsedResult!.cleanedText;
    }

    final repo = ref.read(todosRepositoryProvider);
    final isEdit = widget.initial != null;
    Todo resultTodo;
    if (!isEdit) {
      final newId = await repo.add(
        text: text,
        description: _descCtrl.text.trim(),
        date: _date,
        time: _time,
        tags: _tags,
        priority: _priority,
        reminderOffset: _reminderOffset,
        subtasks: _subtasks,
        recurrence: _recurrence,
        recurrenceEnd: _recurrence == 'none' ? '' : _recurrenceEnd,
      );
      unawaited(AnalyticsService.instance.logTodoCreate(
        priority: _priority,
        tagCount: _tags.length,
      ));
      resultTodo = Todo(
        id: newId,
        uid: '',
        text: text,
        description: _descCtrl.text.trim(),
        date: _date,
        time: _time,
        tags: _tags,
        priority: _priority,
        reminderOffset: _reminderOffset,
        subtasks: _subtasks,
        recurrence: _recurrence,
        recurrenceEnd: _recurrence == 'none' ? '' : _recurrenceEnd,
      );
    } else {
      resultTodo = widget.initial!.copyWith(
        text: text,
        description: _descCtrl.text.trim(),
        date: _date,
        time: _time,
        tags: _tags,
        priority: _priority,
        reminderOffset: _reminderOffset,
        subtasks: _subtasks,
        recurrence: _recurrence,
        recurrenceEnd: _recurrence == 'none' ? '' : _recurrenceEnd,
      );
      await repo.update(resultTodo);
    }

    unawaited(_rescheduleNotification(resultTodo));
    unawaited(_syncToCalendar(resultTodo));
    unawaited(ref
        .read(achievementsProvider.notifier)
        .checkAgainst(ref.read(todosListProvider)));

    if (!mounted) return;
    if (keepOpen && !isEdit) {
      setState(() {
        _addedInSession += 1;
        _textCtrl.clear();
        _descCtrl.clear();
        _subtasks = const [];
        _parsedResult = null;
        _lastParsedDate = null;
        _lastParsedTime = null;
        _lastParsedPriority = null;
        _lastParsedTags = const [];
        _date = widget.defaultDate;
        _time = '';
        _priority = widget.initialPriority ?? 'medium';
        _tags = List<String>.from(widget.initialTags ?? const <String>[]);
      });
      _titleFocus.requestFocus();
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _deleteCurrent() async {
    final initial = widget.initial;
    if (initial == null) return;
    await ref.read(todosRepositoryProvider).delete(initial.id);
    unawaited(NotificationsService.instance.cancel(initial.id));
    if (ref.read(appSettingsProvider).calendarSyncEnabled) {
      unawaited(CalendarSyncService.instance.deleteTodo(initial.id));
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _rescheduleNotification(Todo todo) async {
    final ns = NotificationsService.instance;
    if (todo.completed) {
      unawaited(ns.cancel(todo.id));
      return;
    }
    final s = ref.read(appSettingsProvider);
    final when = scheduleAtFor(todo, s);
    if (when == null || when.isBefore(DateTime.now())) {
      unawaited(ns.cancel(todo.id));
      return;
    }
    final granted = await ns.isPermissionGranted();
    if (!granted) {
      final ok = await ns.requestPermission();
      if (!ok) return;
    }
    await ns.scheduleTodo(
      todoId: todo.id,
      title: todo.text,
      body: todo.description.isEmpty ? todo.time : todo.description,
      when: when,
      priority: todo.priority,
    );
  }

  Future<void> _syncToCalendar(Todo todo) async {
    final s = ref.read(appSettingsProvider);
    if (!s.calendarSyncEnabled) return;
    await CalendarSyncService.instance
        .pushTodo(todo, syncNoTimePolicy: s.calendarSyncNoTime);
    unawaited(
        ref.read(achievementsProvider.notifier).setFlag('calendarUsed'));
  }

  String _humanDateLabel(String key) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final target = parseDateKey(key);
    final diff = DateTime(target.year, target.month, target.day)
        .difference(today)
        .inDays;
    if (diff == 0) return '오늘';
    if (diff == 1) return '내일';
    if (diff == 2) return '모레';
    if (diff == -1) return '어제';
    const wd = ['월', '화', '수', '목', '금', '토', '일'];
    return '${target.month}/${target.day} (${wd[(target.weekday - 1) % 7]})';
  }

  String _priLabel(AppLocalizations l, String p) {
    switch (p) {
      case 'low':
        return l.priorityLow;
      case 'high':
        return l.priorityHigh;
      case 'urgent':
        return l.priorityUrgent;
      case 'medium':
      default:
        return l.priorityMedium;
    }
  }

  String _remLabel(AppLocalizations l, int o) {
    switch (o) {
      case 0:
        return l.reminderAtTime;
      case 10:
        return l.reminder10min;
      case 30:
        return l.reminder30min;
      case 60:
        return l.reminder1hour;
      default:
        return l.reminderNone;
    }
  }

  String _recLabel(AppLocalizations l, String r) {
    switch (r) {
      case 'daily':
        return l.recurrenceDaily;
      case 'weekly':
        return l.recurrenceWeekly;
      case 'monthly':
        return l.recurrenceMonthly;
      default:
        return l.recurrenceNone;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final l = AppLocalizations.of(context)!;
    final isEdit = widget.initial != null;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    final userTags = ref.watch(todoStatsSummaryProvider.select((s) => s.allTags));
    final allSuggestedTags = <String>[
      ..._tags,
      ...userTags.where((e) => !_tags.contains(e)),
      ..._starterTags.where((e) => !_tags.contains(e) && !userTags.contains(e)),
    ];

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: Container(
            decoration: BoxDecoration(
              color: t.surfaceElevated,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(
                top: BorderSide(color: t.borderSubtle),
                left: BorderSide(color: t.borderSubtle),
                right: BorderSide(color: t.borderSubtle),
              ),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 드래그 핸들
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: t.borderStrong,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  // 헤더
                  Row(
                    children: [
                      Text(
                        isEdit ? l.editTodo : l.addTodo,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: t.inkSecondary,
                        ),
                      ),
                      if (_addedInSession > 0) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: t.successSoft,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '+$_addedInSession 추가됨',
                            style: BrioNumStyle.of(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: t.successOnSoft,
                            ),
                          ),
                        ),
                      ],
                      const Spacer(),
                      if (isEdit)
                        IconButton(
                          tooltip: '삭제',
                          visualDensity: VisualDensity.compact,
                          onPressed: _deleteCurrent,
                          icon: Icon(Icons.delete_outline_rounded,
                              color: t.urgent, size: 20),
                        ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded,
                            color: t.inkSecondary, size: 20),
                      ),
                    ],
                  ),
                  // 제목 입력 (보더리스 대형 입력창 — Enter 로 즉시 등록)
                  TextField(
                    controller: _textCtrl,
                    focusNode: _titleFocus,
                    autofocus: !isEdit,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submit(),
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: t.inkPrimary,
                    ),
                    decoration: InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(vertical: 8),
                      hintText: "할 일 입력 (예: 내일 오후 3시 치과 !! #건강)",
                      hintStyle: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: t.inkMuted,
                      ),
                    ),
                    minLines: 1,
                    maxLines: 3,
                  ),
                  _buildSmartPreview(t),
                  const SizedBox(height: 10),
                  // 1탭 퀵 컨트롤 바 (키보드 바로 위)
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _QuickPillButton(
                          icon: Icons.calendar_today_rounded,
                          label: _humanDateLabel(_date),
                          active: _drawer == _QuickDrawer.date,
                          tinted: true,
                          tintColor: t.brandFill,
                          tintSoft: t.brandSoft,
                          tintOnSoft: t.brandOnSoft,
                          onTap: () => _toggleDrawer(_QuickDrawer.date),
                        ),
                        const SizedBox(width: 8),
                        _QuickPillButton(
                          icon: Icons.access_time_rounded,
                          label: _time.isEmpty ? l.fieldAllDay : _time,
                          active: _drawer == _QuickDrawer.time,
                          tinted: _time.isNotEmpty,
                          tintColor: t.brandFill,
                          tintSoft: t.brandSoft,
                          tintOnSoft: t.brandOnSoft,
                          onClear: _time.isNotEmpty
                              ? () => setState(() => _time = '')
                              : null,
                          onTap: () => _toggleDrawer(_QuickDrawer.time),
                        ),
                        const SizedBox(width: 8),
                        _QuickPillButton(
                          icon: Icons.flag_rounded,
                          label: _priLabel(l, _priority),
                          active: _drawer == _QuickDrawer.priority,
                          tinted: _priority == 'high' || _priority == 'urgent',
                          tintColor: _priority == 'urgent'
                              ? t.urgent
                              : t.warning,
                          tintSoft: _priority == 'urgent'
                              ? t.urgentSoft
                              : t.warningSoft,
                          tintOnSoft: _priority == 'urgent'
                              ? t.urgentOnSoft
                              : t.warningOnSoft,
                          onTap: () => _toggleDrawer(_QuickDrawer.priority),
                        ),
                        const SizedBox(width: 8),
                        _QuickPillButton(
                          icon: Icons.tag_rounded,
                          label: _tags.isEmpty
                              ? '태그'
                              : '태그 ${_tags.length}',
                          active: _drawer == _QuickDrawer.tags,
                          tinted: _tags.isNotEmpty,
                          tintColor: t.brandFill,
                          tintSoft: t.brandSoft,
                          tintOnSoft: t.brandOnSoft,
                          onTap: () => _toggleDrawer(_QuickDrawer.tags),
                        ),
                        const SizedBox(width: 8),
                        _QuickPillButton(
                          icon: _showDetails
                              ? Icons.expand_less_rounded
                              : Icons.tune_rounded,
                          label: _showDetails ? '간단히' : '더 보기',
                          active: _showDetails,
                          tinted: _descCtrl.text.isNotEmpty ||
                              _subtasks.isNotEmpty ||
                              _reminderOffset >= 0 ||
                              _recurrence != 'none',
                          tintColor: t.brandFill,
                          tintSoft: t.surfaceSubtle,
                          tintOnSoft: t.inkPrimary,
                          onTap: () =>
                              setState(() => _showDetails = !_showDetails),
                        ),
                      ],
                    ),
                  ),
                  // 인라인 퀵 선택 드로어
                  AnimatedSize(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    child: _buildQuickDrawer(t, l, allSuggestedTags),
                  ),
                  // 확장 세부 패널 (메모, 하위 작업, 알림, 반복)
                  AnimatedSize(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: _showDetails
                        ? _buildDetailsSection(t, l)
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(height: 14),
                  // 하단 액션 버튼
                  Row(
                    children: [
                      if (!isEdit) ...[
                        OutlinedButton.icon(
                          onPressed: () => _submit(keepOpen: true),
                          icon: const Icon(Icons.playlist_add_rounded, size: 18),
                          label: const Text('연속 추가'),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton(
                            onPressed: () => _submit(),
                            child: Text(
                              isEdit ? l.actionSave : '할 일 추가',
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickDrawer(
    BrioThemeTokens t,
    AppLocalizations l,
    List<String> allSuggestedTags,
  ) {
    if (_drawer == _QuickDrawer.none) return const SizedBox.shrink();

    final now = DateTime.now();
    final todayKey = dateKey(now);
    final tomorrowKey = dateKey(now.add(const Duration(days: 1)));
    final weekendDays = (6 - now.weekday) <= 0 ? 7 + (6 - now.weekday) : 6 - now.weekday;
    final weekendKey = dateKey(now.add(Duration(days: weekendDays)));
    final nextWeekKey = dateKey(now.add(const Duration(days: 7)));

    Widget content;
    switch (_drawer) {
      case _QuickDrawer.date:
        content = Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final preset in [
              (todayKey, '오늘'),
              (tomorrowKey, '내일'),
              (weekendKey, '이번 주말'),
              (nextWeekKey, '다음 주'),
            ])
              ChoiceChip(
                label: Text(preset.$2),
                selected: _date == preset.$1,
                onSelected: (_) => setState(() {
                  _date = preset.$1;
                  _drawer = _QuickDrawer.none;
                }),
              ),
            ActionChip(
              avatar: const Icon(Icons.date_range_rounded, size: 15),
              label: const Text('달력 선택…'),
              onPressed: _pickDate,
            ),
          ],
        );
        break;
      case _QuickDrawer.time:
        content = Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            ChoiceChip(
              label: Text(l.fieldAllDay),
              selected: _time.isEmpty,
              onSelected: (_) => setState(() {
                _time = '';
                _drawer = _QuickDrawer.none;
              }),
            ),
            for (final preset in const ['09:00', '12:00', '14:00', '19:00', '21:00'])
              ChoiceChip(
                label: Text(preset, style: BrioNumStyle.of(fontSize: 12)),
                selected: _time == preset,
                onSelected: (_) => setState(() {
                  _time = preset;
                  _drawer = _QuickDrawer.none;
                }),
              ),
            ActionChip(
              avatar: const Icon(Icons.schedule_rounded, size: 15),
              label: const Text('직접 선택…'),
              onPressed: _pickTime,
            ),
          ],
        );
        break;
      case _QuickDrawer.priority:
        content = Row(
          children: [
            for (var i = 0; i < _priorities.length; i++) ...[
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    unawaited(HapticFeedback.selectionClick());
                    setState(() {
                      _priority = _priorities[i];
                      _drawer = _QuickDrawer.none;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _priority == _priorities[i]
                          ? t.brandFill
                          : t.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _priority == _priorities[i]
                            ? t.brandFill
                            : t.borderSubtle,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      _priLabel(l, _priorities[i]),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: _priority == _priorities[i]
                            ? Colors.white
                            : t.inkPrimary,
                      ),
                    ),
                  ),
                ),
              ),
              if (i != _priorities.length - 1) const SizedBox(width: 6),
            ],
          ],
        );
        break;
      case _QuickDrawer.tags:
        content = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final tag in allSuggestedTags)
                  FilterChip(
                    label: Text('#$tag'),
                    selected: _tags.contains(tag),
                    onSelected: (_) => _toggleTag(tag),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customTagCtrl,
                    decoration: const InputDecoration(
                      hintText: '새 태그 입력',
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                    ),
                    style: const TextStyle(fontSize: 13),
                    onSubmitted: (_) => _addCustomTag(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: _addCustomTag,
                  child: const Text('추가'),
                ),
              ],
            ),
          ],
        );
        break;
      case _QuickDrawer.none:
        content = const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.surfaceSubtle.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.borderSubtle),
      ),
      child: content,
    );
  }

  Widget _buildDetailsSection(BrioThemeTokens t, AppLocalizations l) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 14),
        TextField(
          controller: _descCtrl,
          decoration: InputDecoration(
            labelText: l.fieldNote,
            isDense: true,
          ),
          minLines: 1,
          maxLines: 3,
        ),
        const SizedBox(height: 12),
        _SubtasksPanel(
          subtasks: _subtasks,
          inputCtrl: _subInputCtrl,
          onAdd: _addSubtask,
          onToggle: _toggleSubtask,
          onRemove: _removeSubtask,
          hint: l.subtaskHint,
        ),
        const SizedBox(height: 12),
        Text(
          l.fieldReminder,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: t.inkSecondary,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final o in _reminderOffsets) ...[
                ChoiceChip(
                  label: Text(_remLabel(l, o)),
                  selected: _reminderOffset == o,
                  onSelected: (_) => setState(() => _reminderOffset = o),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        if (_reminderOffset >= 0 && _time.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              l.noTimeNoReminderHint,
              style: TextStyle(fontSize: 11.5, color: t.inkSecondary),
            ),
          ),
        const SizedBox(height: 12),
        Text(
          l.fieldRecurrence,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: t.inkSecondary,
          ),
        ),
        const SizedBox(height: 6),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final r in _recurrences) ...[
                ChoiceChip(
                  label: Text(_recLabel(l, r)),
                  selected: _recurrence == r,
                  onSelected: (_) => setState(() => _recurrence = r),
                ),
                const SizedBox(width: 6),
              ],
            ],
          ),
        ),
        if (_recurrence != 'none') ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickRecurrenceEnd,
            icon: const Icon(Icons.event_rounded, size: 17),
            label: Text(_recurrenceEnd.isEmpty
                ? l.recurrenceEndNone
                : '${l.recurrenceEnd}: $_recurrenceEnd'),
          ),
        ],
      ],
    );
  }

  Widget _buildSmartPreview(BrioThemeTokens t) {
    if (widget.initial != null) return const SizedBox.shrink();

    final settings = ref.read(appSettingsProvider);
    final isOndevice = settings.smartInputEngine == 'ondevice';
    final modelMissing = settings.onDeviceModelPath.isEmpty;

    if (isOndevice && modelMissing) {
      final l = AppLocalizations.of(context)!;
      return Container(
        margin: const EdgeInsets.only(top: 6),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: t.urgentSoft,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, size: 16, color: t.urgentOnSoft),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                l.modelNotDownloadedWarning,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: t.urgentOnSoft,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_parsedResult == null) return const SizedBox.shrink();

    final r = _parsedResult!;
    final hasAny = r.date != null ||
        r.time != null ||
        r.priority != null ||
        r.tags.isNotEmpty;
    if (!hasAny) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: t.surfaceSubtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: t.borderStrong),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.bolt_rounded, size: 14, color: t.brand),
              const SizedBox(width: 4),
              Text(
                '자동 인식',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: t.inkSecondary,
                ),
              ),
              if (_isParsing) ...[
                const SizedBox(width: 6),
                SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: t.brand,
                  ),
                ),
              ],
              const Spacer(),
              GestureDetector(
                onTap: () =>
                    setState(() => _cleanTitleOnSave = !_cleanTitleOnSave),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _cleanTitleOnSave
                          ? Icons.check_box_rounded
                          : Icons.check_box_outline_blank_rounded,
                      size: 15,
                      color: t.inkSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '제목 정리',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: t.inkSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 5,
            children: [
              if (r.date != null)
                _PreviewChip(
                  icon: Icons.calendar_today_rounded,
                  text: _humanDateLabel(dateKey(r.date!)),
                  t: t,
                ),
              if (r.time != null)
                _PreviewChip(
                  icon: Icons.access_time_rounded,
                  text: r.time!,
                  t: t,
                ),
              if (r.priority != null)
                _PreviewChip(
                  icon: Icons.flag_rounded,
                  text: _priText(r.priority!),
                  t: t,
                ),
              for (final tag in r.tags)
                BrioTagChip(tag: tag),
            ],
          ),
          if (_cleanTitleOnSave && r.cleanedText != r.originalText.trim()) ...[
            const SizedBox(height: 6),
            Text(
              '저장될 제목: "${r.cleanedText}"',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: t.inkSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _priText(String p) {
    switch (p) {
      case 'urgent':
        return '긴급';
      case 'high':
        return '높음';
      case 'low':
        return '낮음';
      case 'medium':
      default:
        return '보통';
    }
  }
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip({
    required this.icon,
    required this.text,
    required this.t,
  });

  final IconData icon;
  final String text;
  final BrioThemeTokens t;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: t.surface,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11, color: t.brand),
          const SizedBox(width: 4),
          Text(
            text,
            style: BrioNumStyle.of(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: t.inkPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickPillButton extends StatelessWidget {
  const _QuickPillButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.tinted,
    required this.tintColor,
    required this.tintSoft,
    required this.tintOnSoft,
    required this.onTap,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool tinted;
  final Color tintColor;
  final Color tintSoft;
  final Color tintOnSoft;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final bg = active
        ? tintColor
        : tinted
            ? tintSoft
            : t.surfaceSubtle;
    final fg = active
        ? Colors.white
        : tinted
            ? tintOnSoft
            : t.inkSecondary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: EdgeInsets.fromLTRB(10, 7, onClear != null ? 6 : 10, 7),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: active
                ? tintColor
                : tinted
                    ? tintColor.withValues(alpha: 0.25)
                    : t.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: fg),
            const SizedBox(width: 5),
            Text(
              label,
              style: BrioNumStyle.of(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            if (onClear != null) ...[
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onClear,
                child: Icon(Icons.close_rounded, size: 14, color: fg),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SubtasksPanel extends StatelessWidget {
  const _SubtasksPanel({
    required this.subtasks,
    required this.inputCtrl,
    required this.onAdd,
    required this.onToggle,
    required this.onRemove,
    required this.hint,
  });

  final List<Subtask> subtasks;
  final TextEditingController inputCtrl;
  final VoidCallback onAdd;
  final void Function(int index) onToggle;
  final void Function(int index) onRemove;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final completed = subtasks.where((s) => s.completed).length;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: t.surfaceSubtle.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '하위 작업 ($completed/${subtasks.length})',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: t.inkSecondary,
            ),
          ),
          for (var i = 0; i < subtasks.length; i++)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => onToggle(i),
                    child: Icon(
                      subtasks[i].completed
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 19,
                      color: subtasks[i].completed ? t.success : t.inkMuted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      subtasks[i].text,
                      style: TextStyle(
                        fontSize: 13,
                        decoration: subtasks[i].completed
                            ? TextDecoration.lineThrough
                            : null,
                        color: subtasks[i].completed ? t.inkMuted : t.inkPrimary,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () => onRemove(i),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(Icons.close_rounded,
                          size: 16, color: t.inkMuted),
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: inputCtrl,
                  decoration: InputDecoration(
                    hintText: hint,
                    isDense: true,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  ),
                  style: const TextStyle(fontSize: 13),
                  onSubmitted: (_) => onAdd(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: onAdd,
                child: const Text('추가'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
