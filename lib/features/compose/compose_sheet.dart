import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/day.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../domain/recurrence.dart';
import '../../domain/subtask.dart';
import '../../domain/todo.dart';
import '../../providers/app_settings_provider.dart';
import '../../providers/todo_actions.dart';
import '../../providers/todos_provider.dart';
import '../../services/ai/on_device_llm.dart';
import '../../services/notifications_service.dart';
import '../../services/todo_parser.dart';
import '../day/day_ruler.dart';
import '../day/todo_row.dart' show BrioCheck;
import '../plan/month_grid.dart';

/// 할 일을 새로 적거나([edit]가 없을 때) 고친다.
Future<void> openComposer(
  BuildContext context, {
  Todo? edit,
  String? time,
  List<String> tags = const [],
}) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      // 쓰던 글을 실수로 끌어내려 잃지 않게 한다. 닫기는 버튼·뒤로 가기·바깥 누르기로 한다.
      enableDrag: false,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => ComposeSheet(edit: edit, initialTime: time, initialTags: tags),
    );

enum _Panel { date, time, priority, tags, reminder, repeat, more }

/// 문장 안에서 읽어 낸 자리를 색으로 드러내는 입력 컨트롤러.
class HighlightController extends TextEditingController {
  HighlightController({super.text});

  List<ParsedSpan> spans = const [];
  Color highlight = Colors.transparent;
  Color onHighlight = Colors.black;

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    // 한글은 조합 중인 글자가 늘 있다. 조합 밑줄은 기본 구현에 맡기고, 표시는 조합이 없는 구간에만 겹친다.
    final marks = [
      for (final s in spans)
        if (s.end <= text.length) s,
    ];
    if (marks.isEmpty) {
      return super.buildTextSpan(
          context: context, style: style, withComposing: withComposing);
    }
    final composing = withComposing && value.isComposingRangeValid ? value.composing : TextRange.empty;
    final cuts = <int>{
      0,
      text.length,
      for (final m in marks) ...[m.start, m.end],
      if (composing.isValid) ...[composing.start, composing.end],
    }.toList()
      ..sort();
    return TextSpan(
      style: style,
      children: [
        for (var i = 0; i + 1 < cuts.length; i++)
          TextSpan(
            text: text.substring(cuts[i], cuts[i + 1]),
            style: TextStyle(
              backgroundColor:
                  marks.any((m) => m.start <= cuts[i] && cuts[i + 1] <= m.end) ? highlight : null,
              color: marks.any((m) => m.start <= cuts[i] && cuts[i + 1] <= m.end)
                  ? onHighlight
                  : null,
              decoration: composing.isValid &&
                      composing.start <= cuts[i] &&
                      cuts[i + 1] <= composing.end
                  ? TextDecoration.underline
                  : null,
            ),
          ),
      ],
    );
  }
}

class ComposeSheet extends ConsumerStatefulWidget {
  const ComposeSheet({super.key, this.edit, this.initialTime, this.initialTags = const []});
  final Todo? edit;
  final String? initialTime;
  final List<String> initialTags;

  @override
  ConsumerState<ComposeSheet> createState() => _ComposeSheetState();
}

class _ComposeSheetState extends ConsumerState<ComposeSheet> {
  static const _maxText = 500;
  static const _maxTags = 10;
  static const _maxTagLength = 50;

  late final _text = HighlightController(text: widget.edit?.text ?? '');
  late final _note = TextEditingController(text: widget.edit?.description ?? '');
  final _tagInput = TextEditingController();
  final _subInput = TextEditingController();
  final _textFocus = FocusNode();
  final _subFocus = FocusNode();

  /// 직접 고른 값. 문장에서 읽은 값보다 앞선다. null이면 고르지 않은 것이다.
  String? _date, _time, _priority, _recurrence;
  late List<String> _tags = [...?widget.edit?.tags, ...widget.initialTags];
  final _droppedTags = <String>{};
  late int _reminder = widget.edit?.reminderOffset ?? -1;
  late String _recurrenceEnd = widget.edit?.recurrenceEnd ?? '';
  late List<Subtask> _subtasks = [...?widget.edit?.subtasks];

  /// 사용자가 "그 뜻이 아니다"라고 되돌린 종류.
  final _ignored = <SpanKind>{};
  ParsedTodoResult? _parsed;
  bool _thinking = false;
  Timer? _debounce;
  _Panel? _panel;
  bool _dirty = false;

  bool get _editing => widget.edit != null;

  // ─────────── 지금 저장하면 들어갈 값 ───────────
  late final String _defaultDate = widget.edit?.date ?? ref.read(selectedDayProvider);

  String get _effDate =>
      _date ?? (_parsed?.date == null ? _defaultDate : dateKey(_parsed!.date!));
  String get _effTime => _time ?? _parsed?.time ?? widget.edit?.time ?? '';
  String get _effPriority => _priority ?? _parsed?.priority ?? widget.edit?.priority ?? 'medium';
  String get _effRecurrence =>
      _recurrence ?? _parsed?.recurrence ?? widget.edit?.recurrence ?? 'none';
  List<String> get _effTags => <String>{
        ..._tags,
        for (final t in _parsed?.tags ?? const <String>[])
          if (!_droppedTags.contains(t)) t,
      }.take(_maxTags).toList();
  String get _title {
    final raw = _text.text.trim();
    final read = _parsed;
    return read == null || read.cleanedText.isEmpty ? raw : read.cleanedText;
  }

  @override
  void initState() {
    super.initState();
    _time = widget.initialTime;
    _text.addListener(_onText);
    if (!_editing) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _textFocus.requestFocus());
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    _note.dispose();
    _tagInput.dispose();
    _subInput.dispose();
    _textFocus.dispose();
    _subFocus.dispose();
    super.dispose();
  }

  String _lastText = '';

  void _onText() {
    // 커서만 움직여도 불린다.
    if (_text.text == _lastText) return;
    _lastText = _text.text;
    if (_editing) {
      setState(() => _dirty = _text.text != widget.edit!.text || _dirty);
      return;
    }
    if (_text.text.trim().isEmpty) _ignored.clear();
    _read();
  }

  /// 문장을 규칙으로 바로 읽고, 기기 내 모델을 쓰기로 했으면 입력이 멎은 뒤 한 번 더 읽는다.
  void _read() {
    final text = _text.text;
    _debounce?.cancel();
    setState(() {
      _thinking = false;
      _setParsed(text.trim().isEmpty ? null : TodoParser.parse(text, baseDate: ref.read(nowProvider), ignore: _ignored));
    });
    final settings = ref.read(appSettingsProvider);
    if (text.trim().isEmpty ||
        _ignored.isNotEmpty ||
        settings.smartInputEngine != 'ondevice' ||
        settings.onDeviceModelPath.isEmpty) {
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 900), () async {
      setState(() => _thinking = true);
      final result = await TodoParser.parseSmart(
        text,
        settings,
        runner: ref.read(llmRunnerProvider),
        baseDate: ref.read(nowProvider),
      );
      if (!mounted || _text.text != text || _ignored.isNotEmpty) return;
      setState(() {
        _thinking = false;
        _setParsed(result);
      });
    });
  }

  void _setParsed(ParsedTodoResult? r) {
    _parsed = r;
    _text.spans = r?.spans ?? const [];
  }

  /// 문장에서 읽은 것을 되돌린다. 글자는 제목에 그대로 남는다.
  void _ignore(SpanKind kind) {
    HapticFeedback.selectionClick();
    _ignored.add(kind);
    _read();
  }

  void _change(VoidCallback f) => setState(() {
        f();
        _dirty = true;
      });

  void _toggle(_Panel p) {
    // 자판과 고르는 판이 자리를 다투지 않게 한다.
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _panel = _panel == p ? null : p);
  }

  Future<void> _setReminder(int offset) async {
    _change(() => _reminder = offset);
    if (offset < 0) return;
    final ok = await NotificationsService.instance.requestPermission();
    if (!ok && mounted) setState(() => _reminderBlocked = true);
  }

  bool _reminderBlocked = false;

  bool get _hasUnsaved => _editing
      ? _dirty
      : _text.text.trim().isNotEmpty || _note.text.trim().isNotEmpty || _subtasks.isNotEmpty;

  Future<void> _close() async {
    if (_hasUnsaved) {
      final leave = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(ctx.l.discardTitle),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(ctx.l.keepWriting)),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(ctx.l.discard)),
          ],
        ),
      );
      if (leave != true || !mounted) return;
    }
    Navigator.of(context).pop();
  }

  void _save() {
    _addTag();
    _addSubtask(refocus: false);
    final title = _title;
    if (title.isEmpty) {
      _textFocus.requestFocus();
      return;
    }
    final subtasks = [
      for (final s in _subtasks)
        if (s.text.trim().isNotEmpty) s,
    ];
    final actions = ref.read(todoActionsProvider);
    final messengerContext = Navigator.of(context).context;
    final today = ref.read(todayProvider);
    final date = _effDate;
    final time = _effTime;
    final recurrence = _effRecurrence;
    // 시각이 없는 일의 알림은 설정한 종일 알림 시각에 울린다. 몇 분 전이라는 뜻이 없다.
    final reminder = time.isEmpty && _reminder > 0 ? 0 : _reminder;
    final before = widget.edit;
    // '매월 31일'을 2월에 적으면 첫 날짜는 28일이지만 다음 달에는 31일로 돌아가야 한다.
    final anchor =
        recurrence == 'monthly' && _date == null ? _parsed?.dayOfMonth ?? 0 : 0;

    if (before != null) {
      final moved = date != before.date || recurrence != before.recurrence;
      actions.save(
        before,
        before.copyWith(
          text: title,
          description: _note.text.trim(),
          date: date,
          time: time,
          tags: _effTags,
          priority: _effPriority,
          reminderOffset: reminder,
          subtasks: subtasks,
          recurrence: recurrence,
          recurrenceEnd: recurrence == 'none' ? '' : _recurrenceEnd,
          recurrenceAnchor: moved || anchor > 0 ? anchor : before.recurrenceAnchor,
        ),
      );
      Navigator.of(context).pop();
      return;
    }

    final undo = actions.add(Todo(
      id: actions.newId(),
      uid: '',
      text: title,
      description: _note.text.trim(),
      date: date,
      time: time,
      tags: _effTags,
      priority: _effPriority,
      createdAt: DateTime.now(),
      reminderOffset: reminder,
      subtasks: subtasks,
      recurrence: recurrence,
      recurrenceEnd: recurrence == 'none' ? '' : _recurrenceEnd,
      recurrenceAnchor: anchor,
    ));
    HapticFeedback.lightImpact();
    final elsewhere = date != ref.read(selectedDayProvider);
    final label = dayLabel(context, date, today);
    final note = context.l.addedNote(label);
    Navigator.of(context).pop();
    // 보고 있는 날에 넣으면 목록에 바로 보인다. 다른 날에 넣었을 때만 어디로 갔는지 알린다.
    if (elsewhere) notify(messengerContext, note, undo: undo);
  }

  void _delete() {
    final messengerContext = Navigator.of(context).context;
    final note = context.l.deletedNote;
    final undo = ref.read(todoActionsProvider).delete(widget.edit!);
    Navigator.of(context).pop();
    notify(messengerContext, note, undo: undo);
  }

  void _addTag([String? value]) {
    final raw = (value ?? _tagInput.text).trim().replaceFirst(RegExp(r'^#+'), '').replaceAll(RegExp(r'\s+'), '_');
    if (value == null) _tagInput.clear();
    if (raw.isEmpty || _effTags.contains(raw) || _effTags.length >= _maxTags) return;
    _change(() {
      _droppedTags.remove(raw);
      _tags.add(raw.length > _maxTagLength ? raw.substring(0, _maxTagLength) : raw);
    });
  }

  void _dropTag(String tag) => _change(() {
        _tags = [..._tags]..remove(tag);
        _droppedTags.add(tag);
      });

  void _addSubtask({bool refocus = true}) {
    final value = _subInput.text.trim();
    if (value.isEmpty) return;
    _subInput.clear();
    _change(() => _subtasks = [
          ..._subtasks,
          Subtask(id: ref.read(todoActionsProvider).newId(), text: value),
        ]);
    if (refocus) _subFocus.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final l = context.l;
    _text
      ..highlight = b.field
      ..onHighlight = b.onField;
    return PopScope(
      canPop: !_hasUnsaved,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _close();
      },
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(_editing ? l.editTodo : l.addTodo,
                          style: type(15, weight: 700, color: b.ink2)),
                    ),
                    if (_editing)
                      IconButton(
                        tooltip: l.delete,
                        onPressed: _delete,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    IconButton(
                      tooltip: l.close,
                      onPressed: _close,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _textField(b),
                      _chips(b),
                      AnimatedSize(
                        duration: context.motion(220),
                        curve: Curves.easeOutCubic,
                        alignment: Alignment.topCenter,
                        child: _panel == null
                            ? const SizedBox(width: double.infinity)
                            : Padding(
                                padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                                child: _panelBody(context, _panel!),
                              ),
                      ),
                      if (_editing && _panel != _Panel.more)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                          child: _morePanel(context),
                        ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                child: FilledButton(
                  onPressed: _text.text.trim().isEmpty ? null : _save,
                  child: Text(_saveLabel(context)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// 버튼에 언제로 들어가는지 적는다. 문장을 잘못 읽었으면 누르기 전에 보인다.
  String _saveLabel(BuildContext context) {
    if (_editing) return context.l.save;
    final when = [
      dayLabel(context, _effDate, ref.watch(todayProvider)),
      if (_effTime.isNotEmpty) _effTime,
    ].join(' ');
    return context.l.addAt(when);
  }

  Widget _textField(Brio b) => TextField(
        controller: _text,
        focusNode: _textFocus,
        maxLines: 4,
        minLines: 1,
        inputFormatters: [
          LengthLimitingTextInputFormatter(_maxText),
          FilteringTextInputFormatter.singleLineFormatter,
        ],
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => _save(),
        style: type(23, weight: 600, color: b.ink, height: 1.4),
        decoration: InputDecoration(
          filled: false,
          hintText: context.l.composeHint,
          hintStyle: type(23, weight: 500, color: b.ink3, height: 1.4),
          contentPadding: const EdgeInsets.fromLTRB(20, 6, 20, 14),
          border: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      );

  Widget _chips(Brio b) {
    final l = context.l;
    final today = ref.watch(todayProvider);
    final read = _parsed;
    final tags = _effTags;
    final dateRead = _date == null && read?.date != null;
    final timeRead = _time == null && read?.time != null;
    final priorityRead = _priority == null && read?.priority != null;
    final repeatRead = _recurrence == null && read?.recurrence != null;

    Widget chip(_Panel p, IconData icon, String label, {VoidCallback? clear}) => Pill(
          icon: icon,
          label: label,
          selected: _panel == p,
          onTap: () => _toggle(p),
          onClear: clear,
        );

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          chip(_Panel.date, Icons.calendar_today_rounded, dayLabel(context, _effDate, today),
              clear: dateRead ? () => _ignore(SpanKind.date) : null),
          chip(_Panel.time, Icons.schedule_rounded, _effTime.isEmpty ? l.time : _effTime,
              clear: _effTime.isEmpty
                  ? null
                  : timeRead
                      ? () => _ignore(SpanKind.time)
                      : () => _change(() => _time = '')),
          chip(_Panel.priority, Icons.flag_outlined,
              _effPriority == 'medium' ? l.fieldPriority : priorityLabel(l, _effPriority),
              clear: priorityRead ? () => _ignore(SpanKind.priority) : null),
          chip(_Panel.reminder, Icons.notifications_none_rounded,
              _reminder < 0 ? l.fieldReminder : _reminderText(_reminder)),
          chip(_Panel.repeat, Icons.repeat_rounded,
              _effRecurrence == 'none' ? l.fieldRecurrence : recurrenceLabel(l, _effRecurrence),
              clear: repeatRead ? () => _ignore(SpanKind.recurrence) : null),
          chip(_Panel.tags, Icons.tag_rounded,
              tags.isEmpty ? l.fieldTags : tags.take(2).join(', ') + (tags.length > 2 ? ' +${tags.length - 2}' : '')),
          if (!_editing)
            chip(_Panel.more, Icons.notes_rounded,
                _note.text.isEmpty && _subtasks.isEmpty ? l.noteAndSteps : '${l.noteAndSteps} ·'),
          if (_thinking || (read?.byModel ?? false))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Text(_thinking ? l.aiTestRunning : l.aiInterpreted,
                  style: type(13, weight: 600, color: b.ink2)),
            ),
        ],
      ),
    );
  }

  String _reminderText(int offset) {
    final s = ref.read(appSettingsProvider);
    return _effTime.isEmpty && offset >= 0
        ? context.l.reminderOnDay(
            timeOfMinutes(s.allDayReminderHour * 60 + s.allDayReminderMinute))
        : reminderLabel(context.l, offset);
  }

  Widget _panelBody(BuildContext context, _Panel p) => switch (p) {
        _Panel.date => _datePanel(context),
        _Panel.time => _timePanel(context),
        _Panel.priority => _options(
            const ['low', 'medium', 'high', 'urgent'],
            _effPriority,
            (v) => priorityLabel(context.l, v),
            (v) => _change(() => _priority = v),
          ),
        _Panel.reminder => _reminderPanel(context),
        _Panel.repeat => _repeatPanel(context),
        _Panel.tags => _tagPanel(context),
        _Panel.more => _morePanel(context),
      };

  Widget _options<T>(List<T> values, T current, String Function(T) label, ValueChanged<T> pick) =>
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final v in values)
            Pill(
              label: label(v),
              selected: v == current,
              onTap: () {
                HapticFeedback.selectionClick();
                pick(v);
              },
            ),
        ],
      );

  Widget _datePanel(BuildContext context) {
    final l = context.l;
    final today = ref.watch(todayProvider);
    final now = parseDateKey(today);
    final saturday = addDays(weekStartOf(now), 5);
    final byDay = ref.watch(todosByDayProvider);
    final quick = <(String, String)>[
      (l.today, today),
      (l.tomorrow, shiftKey(today, 1)),
      if (now.weekday < DateTime.friday) (l.thisWeekend, dateKey(saturday)),
      (l.nextMonday, dateKey(addDays(weekStartOf(now), 7))),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final (label, key) in quick)
              Pill(
                label: label,
                selected: _effDate == key,
                onTap: () => _change(() => _date = key),
              ),
          ],
        ),
        const SizedBox(height: 8),
        MonthGrid(
          selected: _effDate,
          today: today,
          rowHeight: 46,
          onSelect: (d) => _change(() => _date = d),
          loadOf: (d) {
            final open = (byDay[d] ?? const []).where((t) => !t.completed).length;
            return (open: open, done: 0);
          },
        ),
      ],
    );
  }

  /// 그날 이미 잡힌 일이 자 위에 보이므로 빈 시간을 눈으로 고를 수 있다.
  Widget _timePanel(BuildContext context) {
    final b = context.brio;
    final l = context.l;
    final others = (ref.watch(todosByDayProvider)[_effDate] ?? const <Todo>[])
        .where((t) => t.id != widget.edit?.id && !t.completed);
    final picked = minutesOf(_effTime);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () async {
                    final now = TimeOfDay.now();
                    final t = await showTimePicker(
                      context: context,
                      initialTime: picked == null
                          ? TimeOfDay(hour: now.hour, minute: 0)
                          : TimeOfDay(hour: picked ~/ 60, minute: picked % 60),
                    );
                    if (t != null) {
                      _change(() => _time = timeOfMinutes(t.hour * 60 + t.minute));
                    }
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      picked == null ? l.noTime : _effTime,
                      style: type(picked == null ? 22 : 40,
                          weight: 800, color: picked == null ? b.ink3 : b.ink),
                    ),
                  ),
                ),
              ),
            ),
            for (final (label, by) in const [('−5', -5), ('+5', 5)])
              TextButton(
                onPressed: picked == null
                    ? null
                    : () => _change(() => _time = timeOfMinutes(picked + by)),
                child: Text(label),
              ),
          ],
        ),
        DayRuler(
          color: b.ink,
          nowColor: b.now,
          height: 76,
          picked: picked,
          semanticLabel: l.time,
          marks: [
            for (final t in others)
              if (minutesOf(t.time) case final m?) (minute: m, done: true, strong: false),
          ],
          onPick: (m) => _change(() => _time = timeOfMinutes(m)),
        ),
        const SizedBox(height: 10),
        Text(others.any((t) => t.time.isNotEmpty) ? l.rulerHintBusy : l.rulerHint,
            style: type(13, color: b.ink2)),
      ],
    );
  }

  Widget _reminderPanel(BuildContext context) {
    final b = context.brio;
    final timed = _effTime.isNotEmpty;
    final values = timed ? [-1, 0, 10, 30, 60, 1440] : [-1, 0];
    if (timed && !values.contains(_reminder)) values.add(_reminder);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _options<int>(values, timed ? _reminder : _reminder.clamp(-1, 0),
            (v) => _reminderText(v), _setReminder),
        if (_reminderBlocked && _reminder >= 0) ...[
          const SizedBox(height: 10),
          Text(context.l.reminderBlocked, style: type(13, weight: 500, color: b.danger)),
        ],
      ],
    );
  }

  Widget _repeatPanel(BuildContext context) {
    final l = context.l;
    final current = _effRecurrence;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _options<String>(recurrenceKinds, current, (v) => recurrenceLabel(l, v),
            (v) => _change(() => _recurrence = v)),
        if (current != 'none') ...[
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerLeft,
            child: Pill(
              icon: Icons.event_busy_outlined,
              label: _recurrenceEnd.isEmpty
                  ? l.recurrenceEndNone
                  : l.recurrenceUntil(dayLabel(context, _recurrenceEnd, ref.watch(todayProvider))),
              onClear: _recurrenceEnd.isEmpty ? null : () => _change(() => _recurrenceEnd = ''),
              onTap: () async {
                final start = parseDateKey(_effDate);
                final initial = tryParseDateKey(_recurrenceEnd) ?? addDays(start, 30);
                final d = await showDatePicker(
                  context: context,
                  firstDate: start,
                  lastDate: DateTime(start.year + 20),
                  initialDate: initial.isBefore(start) ? start : initial,
                );
                if (d != null) _change(() => _recurrenceEnd = dateKey(d));
              },
            ),
          ),
        ],
      ],
    );
  }

  Widget _tagPanel(BuildContext context) {
    final l = context.l;
    final mine = _effTags;
    final suggestions = [
      for (final t in ref.watch(tagsProvider))
        if (!mine.contains(t.tag)) t.tag,
    ].take(12).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (mine.isNotEmpty) ...[
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in mine)
                Pill(label: '#$t', selected: true, onTap: () => _dropTag(t), onClear: () => _dropTag(t)),
            ],
          ),
          const SizedBox(height: 10),
        ],
        TextField(
          controller: _tagInput,
          enabled: mine.length < _maxTags,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _addTag(),
          onChanged: (v) {
            if (v.endsWith(' ') || v.endsWith(',')) {
              _tagInput.text = v.substring(0, v.length - 1);
              _addTag();
            }
          },
          decoration: InputDecoration(
            hintText: mine.length < _maxTags ? l.tagHint : l.tagLimit(_maxTags),
          ),
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in suggestions) Pill(label: '#$t', onTap: () => _addTag(t)),
            ],
          ),
        ],
      ],
    );
  }

  Widget _morePanel(BuildContext context) {
    final b = context.brio;
    final l = context.l;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, s) in _subtasks.indexed)
          Row(
            key: ValueKey(s.id),
            children: [
              BrioCheck(
                done: s.completed,
                label: s.text,
                size: 20,
                onTap: () => _change(() => _subtasks = [
                      for (final (j, x) in _subtasks.indexed)
                        j == i ? x.copyWith(completed: !x.completed) : x,
                    ]),
              ),
              Expanded(
                child: TextFormField(
                  initialValue: s.text,
                  onChanged: (v) => _change(() => _subtasks = [
                        for (final (j, x) in _subtasks.indexed)
                          j == i ? x.copyWith(text: v) : x,
                      ]),
                  style: type(15.5,
                      color: s.completed ? b.ink3 : b.ink,
                      decoration: s.completed ? TextDecoration.lineThrough : null),
                  decoration: const InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              IconButton(
                tooltip: l.delete,
                onPressed: () => _change(
                    () => _subtasks = [..._subtasks]..removeWhere((x) => x.id == s.id)),
                icon: Icon(Icons.close_rounded, size: 18, color: b.ink3),
              ),
            ],
          ),
        TextField(
          controller: _subInput,
          focusNode: _subFocus,
          textInputAction: TextInputAction.next,
          onEditingComplete: _addSubtask,
          decoration: InputDecoration(
            hintText: l.addSubtask,
            prefixIcon: Icon(Icons.add_rounded, color: b.ink2),
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _note,
          minLines: 2,
          maxLines: 6,
          onChanged: (_) => _change(() {}),
          decoration: InputDecoration(hintText: l.fieldNote),
        ),
      ],
    );
  }
}
