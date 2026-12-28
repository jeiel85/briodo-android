import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/day.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../domain/todo.dart';
import '../../providers/todo_actions.dart';
import '../../providers/todos_provider.dart';
import '../compose/compose_sheet.dart';

/// 할 일 한 줄. 어느 화면에서나 같은 손짓으로 다룬다:
/// 동그라미 = 끝냄, 누르기 = 열기, 오른쪽으로 밀기 = 끝냄, 왼쪽으로 밀기 = 내일로(끝낸 일은 삭제).
class TodoRow extends ConsumerWidget {
  const TodoRow({super.key, required this.todo, this.showDay = false, this.onToggled});

  final Todo todo;

  /// 날짜가 섞인 목록에서는 시각 자리 아래에 날짜를 적는다.
  final bool showDay;

  /// 끝내기 직전에 부른다. 오늘 화면이 줄을 잠깐 제자리에 붙들어 둔다.
  final ValueChanged<Todo>? onToggled;

  void _toggle(BuildContext context, WidgetRef ref) {
    HapticFeedback.mediumImpact();
    onToggled?.call(todo);
    final undo = ref.read(todoActionsProvider).toggle(todo);
    if (!todo.completed) notify(context, context.l.doneNote(todo.text), undo: undo);
  }

  void _tomorrow(BuildContext context, WidgetRef ref) {
    HapticFeedback.lightImpact();
    final today = ref.read(todayProvider);
    // 밀린 일의 '내일'은 그 일의 다음 날이 아니라 오늘의 다음 날이다.
    final from = todo.date.compareTo(today) < 0 ? today : todo.date;
    final to = shiftKey(from, 1);
    final undo = ref.read(todoActionsProvider).moveTo([todo], to);
    notify(context, context.l.movedNote(dayLabel(context, to, today)), undo: undo);
  }

  void _delete(BuildContext context, WidgetRef ref) {
    HapticFeedback.lightImpact();
    final undo = ref.read(todoActionsProvider).delete(todo);
    notify(context, context.l.deletedNote, undo: undo);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.brio;
    final l = context.l;
    final done = todo.completed;
    final today = ref.watch(todayProvider);
    final late = !done && todo.date.compareTo(today) < 0;
    final subDone = todo.subtasks.where((s) => s.completed).length;

    final meta = <(IconData?, String, Color)>[
      if (showDay) (null, dayLabel(context, todo.date, today), late ? b.danger : b.ink2),
      if (!done && todo.priority == 'urgent') (null, l.priorityUrgent, b.danger),
      if (todo.subtasks.isNotEmpty)
        (Icons.checklist_rounded, '$subDone/${todo.subtasks.length}', b.ink2),
      if (todo.isRecurring)
        (Icons.repeat_rounded, recurrenceLabel(l, todo.recurrence), b.ink2),
      if (!done && todo.reminderOffset >= 0)
        (Icons.notifications_none_rounded, reminderLabel(l, todo.reminderOffset), b.ink2),
      for (final tag in todo.tags.take(3)) (null, '#$tag', b.ink2),
    ];

    return Dismissible(
      key: ValueKey('row-${todo.id}'),
      // 줄은 목록이 바뀌면서 자리를 옮긴다. 밀기 자체로는 없애지 않는다.
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          _toggle(context, ref);
        } else if (done) {
          _delete(context, ref);
        } else {
          _tomorrow(context, ref);
        }
        return false;
      },
      background: _SwipeHint(
        color: b.field,
        onColor: b.onField,
        icon: done ? Icons.undo_rounded : Icons.check_rounded,
        label: done ? l.markOpen : l.markDone,
      ),
      secondaryBackground: _SwipeHint(
        color: done ? b.danger : b.sunken,
        onColor: done ? Theme.of(context).colorScheme.onError : b.ink,
        icon: done ? Icons.delete_outline_rounded : Icons.arrow_forward_rounded,
        label: done ? l.delete : l.tomorrow,
        end: true,
      ),
      child: Semantics(
        customSemanticsActions: {
          if (!done)
            CustomSemanticsAction(label: l.moveTomorrow): () => _tomorrow(context, ref),
          CustomSemanticsAction(label: l.delete): () => _delete(context, ref),
        },
        child: Material(
          color: b.canvas,
          child: InkWell(
            onTap: () => openComposer(context, edit: todo),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 20, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  BrioCheck(
                    done: done,
                    priority: todo.priority,
                    label: todo.text,
                    onTap: () => _toggle(context, ref),
                  ),
                  const SizedBox(width: 2),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AnimatedDefaultTextStyle(
                            duration: context.motion(260),
                            style: type(
                              16.5,
                              weight: done ? 400 : 500,
                              color: done ? b.ink3 : b.ink,
                              height: 1.35,
                              decoration: done ? TextDecoration.lineThrough : null,
                            ),
                            child: Text(todo.text, maxLines: 3, overflow: TextOverflow.ellipsis),
                          ),
                          if (meta.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 10,
                              runSpacing: 2,
                              children: [
                                for (final (icon, text, color) in meta)
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (icon != null) ...[
                                        Icon(icon, size: 14, color: done ? b.ink3 : color),
                                        const SizedBox(width: 3),
                                      ],
                                      Flexible(
                                        child: Text(text,
                                            overflow: TextOverflow.ellipsis,
                                            style: type(13,
                                                weight: 500, color: done ? b.ink3 : color)),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (todo.time.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(left: 12, top: 12),
                      child: Text(todo.time,
                          style: type(15,
                              weight: 700, color: done ? b.ink3 : b.ink)),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SwipeHint extends StatelessWidget {
  const _SwipeHint({
    required this.color,
    required this.onColor,
    required this.icon,
    required this.label,
    this.end = false,
  });
  final Color color, onColor;
  final IconData icon;
  final String label;
  final bool end;

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: color,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            mainAxisAlignment: end ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              Icon(icon, size: 20, color: onColor),
              const SizedBox(width: 8),
              Text(label, style: type(15, weight: 700, color: onColor)),
            ],
          ),
        ),
      );
}

/// 끝냄 동그라미. 우선순위가 높을수록 테가 굵고, 긴급은 색이 다르다. 끝내면 획이 그어진다.
class BrioCheck extends StatelessWidget {
  const BrioCheck({
    super.key,
    required this.done,
    required this.onTap,
    required this.label,
    this.priority = 'medium',
    this.size = 24,
  });

  final bool done;
  final VoidCallback onTap;
  final String label;
  final String priority;
  final double size;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return Semantics(
      checked: done,
      label: label,
      button: true,
      child: InkResponse(
        onTap: onTap,
        radius: 26,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: done ? 1 : 0),
              duration: context.motion(320),
              curve: Curves.easeOutCubic,
              builder: (_, t, _) => CustomPaint(
                size: Size.square(size),
                painter: _CheckPainter(
                  t: t,
                  ring: switch (priority) {
                    'urgent' => b.danger,
                    'high' => b.ink,
                    'low' => b.ink3.withValues(alpha: 0.7),
                    _ => b.ink3,
                  },
                  width: switch (priority) { 'urgent' => 3.4, 'high' => 3, _ => 1.8 },
                  fill: b.action,
                  mark: b.onAction,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  _CheckPainter({
    required this.t,
    required this.ring,
    required this.width,
    required this.fill,
    required this.mark,
  });
  final double t, width;
  final Color ring, fill, mark;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    if (t < 1) {
      canvas.drawCircle(
        c,
        r - width / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = ring.withValues(alpha: ring.a * (1 - t)),
      );
    }
    if (t <= 0) return;
    canvas.drawCircle(c, r * Curves.easeOut.transform(t), Paint()..color = fill);
    final path = Path()
      ..moveTo(size.width * 0.27, size.height * 0.52)
      ..lineTo(size.width * 0.44, size.height * 0.69)
      ..lineTo(size.width * 0.75, size.height * 0.33);
    final PathMetric metric = path.computeMetrics().first;
    final drawn = ((t - 0.25) / 0.75).clamp(0.0, 1.0);
    canvas.drawPath(
      metric.extractPath(0, metric.length * drawn),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * 0.125
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..color = mark,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter o) =>
      o.t != t || o.ring != ring || o.width != width || o.fill != fill || o.mark != mark;
}
