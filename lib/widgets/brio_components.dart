import 'dart:async' show unawaited;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/todo.dart';
import '../providers/app_settings_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/todos_provider.dart'
    show dateKey, parseDateKey, todosRepositoryProvider;
import '../screens/settings_screen.dart';
import '../services/todo_actions.dart';
import '../theme.dart';
import 'todo_editor_sheet.dart';

/// 날짜 키(YYYY-MM-DD)에 대한 상대 라벨 + 요일 포맷터.
String formatRelativeDateLabel(String key) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = parseDateKey(key);
  final targetDay = DateTime(target.year, target.month, target.day);
  final diff = targetDay.difference(today).inDays;
  const wd = ['월', '화', '수', '목', '금', '토', '일'];
  final w = wd[(target.weekday - 1) % 7];

  if (diff == 0) return '오늘 · ${target.month}월 ${target.day}일 ($w)';
  if (diff == 1) return '내일 · ${target.month}월 ${target.day}일 ($w)';
  if (diff == -1) return '어제 · ${target.month}월 ${target.day}일 ($w)';
  if (diff == 2) return '모레 · ${target.month}월 ${target.day}일 ($w)';
  if (target.year != today.year) {
    return '${target.year}년 ${target.month}월 ${target.day}일 ($w)';
  }
  return '${target.month}월 ${target.day}일 ($w)';
}

/// 태블릿/폴더블 화면에서 과도한 가로 늘어짐을 막아주는 중앙 컨테이너.
class BrioResponsiveCenter extends StatelessWidget {
  const BrioResponsiveCenter({
    super.key,
    required this.child,
    this.maxWidth = 720,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

/// AppBar 우측에 공통으로 배치되는 설정 진입 버튼.
class BrioSettingsButton extends ConsumerWidget {
  const BrioSettingsButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.brio;
    final user = ref.watch(authStateProvider).maybeWhen(
          data: (u) => u,
          orElse: () => null,
        );
    final signedIn = user != null && !user.isAnonymous;
    final trimmed = (user?.displayName ?? user?.email ?? '').trim();
    final initial =
        trimmed.isEmpty ? null : trimmed.characters.first.toUpperCase();

    return IconButton(
      tooltip: '설정',
      onPressed: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
      ),
      icon: Stack(
        clipBehavior: Clip.none,
        children: [
          if (signedIn && initial != null && initial.isNotEmpty)
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.surfaceSubtle,
                border: Border.all(color: t.borderStrong),
              ),
              alignment: Alignment.center,
              child: Text(
                initial,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: t.inkPrimary,
                ),
              ),
            )
          else
            Icon(Icons.tune_rounded, color: t.inkSecondary, size: 22),
          if (signedIn)
            Positioned(
              right: -1,
              bottom: -1,
              child: Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(
                  color: t.success,
                  shape: BoxShape.circle,
                  border: Border.all(color: t.canvas, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 매트한 질감의 정제된 카드. 네온 테두리 없이 깔끔한 1px 헤어라인 보더 사용.
class BrioCard extends StatelessWidget {
  const BrioCard({
    super.key,
    required this.child,
    this.backgroundColor,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.onLongPress,
    this.borderless = false,
    this.borderColor,
    this.borderRadius = 16,
    this.elevation = 0,
  });

  final Widget child;
  final Color? backgroundColor;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final bool borderless;
  final Color? borderColor;
  final double borderRadius;
  final double elevation;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final bg = backgroundColor ?? t.surface;
    final radius = BorderRadius.circular(borderRadius);
    final hasShadow = !t.isDark && !borderless && elevation > 0;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: borderless
            ? null
            : Border.all(
                color: borderColor ?? t.borderSubtle,
                width: 1,
              ),
        boxShadow: hasShadow
            ? [
                BoxShadow(
                  color: t.cardShadow,
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          borderRadius: radius,
          child: Padding(
            padding: padding,
            child: child,
          ),
        ),
      ),
    );
  }
}

/// 차분한 단색 원형 진행률 링 (그라데이션 없음).
class BrioProgressRing extends StatelessWidget {
  const BrioProgressRing({
    super.key,
    required this.progress,
    this.size = 56,
    this.strokeWidth = 5.0,
    this.center,
    this.trackColor,
    this.progressColor,
  });

  final double progress;
  final double size;
  final double strokeWidth;
  final Widget? center;
  final Color? trackColor;
  final Color? progressColor;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final clamped = progress.clamp(0.0, 1.0);
    final activeColor =
        progressColor ?? (clamped >= 1.0 ? t.success : t.brand);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: clamped),
      duration: const Duration(milliseconds: 380),
      curve: Curves.easeOutCubic,
      builder: (context, value, _) {
        return SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _ProgressRingPainter(
              progress: value,
              strokeWidth: strokeWidth,
              trackColor: trackColor ?? t.surfaceSubtle,
              color: activeColor,
            ),
            child: Center(child: center),
          ),
        );
      },
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.strokeWidth,
    required this.trackColor,
    required this.color,
  });

  final double progress;
  final double strokeWidth;
  final Color trackColor;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0.001) return;

    final sweep = progress * math.pi * 2;
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, -math.pi / 2, sweep, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.color != color;
}

/// 차분한 원형 체크박스 — 과한 내부 발광 없이 단정한 링 사용.
class BrioCheckbox extends StatefulWidget {
  const BrioCheckbox({
    super.key,
    required this.checked,
    required this.priority,
    required this.onTap,
  });

  final bool checked;
  final String priority;
  final VoidCallback onTap;

  @override
  State<BrioCheckbox> createState() => _BrioCheckboxState();
}

class _BrioCheckboxState extends State<BrioCheckbox> {
  double _scale = 1.0;

  void _handleTap() {
    unawaited(HapticFeedback.selectionClick());
    setState(() => _scale = 0.84);
    Future.delayed(const Duration(milliseconds: 90), () {
      if (mounted) setState(() => _scale = 1.0);
    });
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final Color ringColor;
    switch (widget.priority) {
      case 'urgent':
        ringColor = t.urgent;
        break;
      case 'high':
        ringColor = t.warning;
        break;
      case 'medium':
      case 'low':
      default:
        ringColor = t.borderStrong;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _handleTap,
      child: SizedBox(
        width: 34,
        height: 34,
        child: Center(
          child: AnimatedScale(
            scale: _scale,
            duration: const Duration(milliseconds: 140),
            curve: Curves.easeOutBack,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: widget.checked ? t.success : Colors.transparent,
                border: Border.all(
                  color: widget.checked ? t.success : ringColor,
                  width: 1.8,
                ),
              ),
              child: widget.checked
                  ? const Icon(Icons.check_rounded, size: 13.5, color: Colors.white)
                  : null,
            ),
          ),
        ),
      ),
    );
  }
}

/// 절제된 우선순위 뱃지.
class BrioPriorityPill extends StatelessWidget {
  const BrioPriorityPill({super.key, required this.priority});
  final String priority;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    late final Color bg;
    late final Color fg;
    late final String label;
    switch (priority) {
      case 'low':
        bg = t.lowSoft;
        fg = t.low;
        label = '낮음';
        break;
      case 'high':
        bg = t.warningSoft;
        fg = t.warningOnSoft;
        label = '높음';
        break;
      case 'urgent':
        bg = t.urgentSoft;
        fg = t.urgentOnSoft;
        label = '긴급';
        break;
      case 'medium':
      default:
        bg = t.surfaceSubtle;
        fg = t.inkSecondary;
        label = '보통';
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: fg,
        ),
      ),
    );
  }
}

/// 단정하고 차분한 뉴트럴 매트 태그 칩 (무지개빛 분산 제거).
class BrioTagChip extends StatelessWidget {
  const BrioTagChip({super.key, required this.tag, this.onTap});
  final String tag;
  final VoidCallback? onTap;

  /// 컬렉션 화면의 아이콘 웰용 저채도 톤.
  static (Color bg, Color fg) paletteFor(String tag, BrioThemeTokens t) {
    return (t.surfaceSubtle, t.inkSecondary);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7.5, vertical: 3),
        decoration: BoxDecoration(
          color: t.surfaceSubtle,
          borderRadius: BorderRadius.circular(7),
        ),
        child: Text(
          '#$tag',
          style: TextStyle(
            fontSize: 11,
            color: t.inkSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

/// 빈 상태 패널 — 중앙 정렬 + 단정한 매트 원형 아이콘 웰.
class BrioEmptyState extends StatelessWidget {
  const BrioEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.icon,
    this.iconData,
    this.actionLabel,
    this.onAction,
  });

  final String title;
  final String subtitle;
  final Widget? icon;
  final IconData? iconData;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: t.surfaceSubtle,
                border: Border.all(color: t.borderSubtle),
              ),
              alignment: Alignment.center,
              child: icon ??
                  Icon(
                    iconData ?? Icons.check_circle_outline_rounded,
                    size: 32,
                    color: t.inkSecondary,
                  ),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: t.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: t.inkSecondary,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 매트하고 차분한 Todo 카드 타일.
/// - 네온 컬러 바/글로우 테두리 제거 → 균일한 헤어라인 보더 + 절제된 메타 칩
/// - 접이식 인라인 서브태스크 지원
class BrioTodoTile extends StatefulWidget {
  const BrioTodoTile({
    super.key,
    required this.todo,
    required this.onToggle,
    required this.onTap,
    this.onLongPress,
    this.onDelete,
    this.onSubtaskToggle,
    this.onTagTap,
    this.calendarSynced = false,
    this.showDateBadge = false,
  });

  final Todo todo;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onDelete;
  final void Function(int index)? onSubtaskToggle;
  final void Function(String tag)? onTagTap;
  final bool calendarSynced;
  final bool showDateBadge;

  @override
  State<BrioTodoTile> createState() => _BrioTodoTileState();
}

class _BrioTodoTileState extends State<BrioTodoTile> {
  bool _subtasksExpanded = false;

  bool _isOverdueTime(Todo todo) {
    if (todo.completed || todo.time.isEmpty) return false;
    final now = DateTime.now();
    final today = dateKey(now);
    if (todo.date.compareTo(today) < 0) return true;
    if (todo.date != today) return false;
    final p = todo.time.split(':');
    if (p.length < 2) return false;
    final h = int.tryParse(p[0]);
    final m = int.tryParse(p[1]);
    if (h == null || m == null) return false;
    final due = DateTime(now.year, now.month, now.day, h, m);
    return due.isBefore(now);
  }

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final todo = widget.todo;
    final faded = todo.completed;

    final subDone = todo.subtasks.where((s) => s.completed).length;
    final hasFooter = todo.time.isNotEmpty ||
        todo.recurrence != 'none' ||
        todo.reminderOffset >= 0 ||
        todo.subtasks.isNotEmpty ||
        todo.tags.isNotEmpty ||
        widget.calendarSynced ||
        widget.showDateBadge;

    final overdueTime = _isOverdueTime(todo);

    return BrioCard(
      backgroundColor: faded ? t.surface.withValues(alpha: 0.65) : t.surface,
      elevation: faded ? 0 : 1,
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BrioCheckbox(
            checked: todo.completed,
            priority: todo.priority,
            onTap: widget.onToggle,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Text(
                          todo.text,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            height: 1.32,
                            fontWeight: FontWeight.w600,
                            color: faded ? t.inkMuted : t.inkPrimary,
                            decoration:
                                faded ? TextDecoration.lineThrough : null,
                            decorationColor: t.inkMuted,
                          ),
                        ),
                      ),
                    ),
                    if (!faded &&
                        (todo.priority == 'urgent' ||
                            todo.priority == 'high')) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: BrioPriorityPill(priority: todo.priority),
                      ),
                    ],
                  ],
                ),
                if (todo.description.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    todo.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      height: 1.35,
                      color: faded ? t.inkMuted : t.inkSecondary,
                    ),
                  ),
                ],
                if (hasFooter) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 5,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (widget.showDateBadge)
                        _MetaPill(
                          icon: Icons.calendar_today_rounded,
                          text: todo.date.substring(5),
                          color: t.inkSecondary,
                          bg: t.surfaceSubtle,
                        ),
                      if (todo.time.isNotEmpty)
                        _MetaPill(
                          icon: Icons.access_time_rounded,
                          text: todo.time,
                          color: overdueTime ? t.urgentOnSoft : t.inkSecondary,
                          bg: overdueTime ? t.urgentSoft : t.surfaceSubtle,
                        ),
                      if (todo.reminderOffset >= 0)
                        _MetaPill(
                          icon: Icons.notifications_none_rounded,
                          text: todo.reminderOffset == 0
                              ? '정각'
                              : '${todo.reminderOffset}분 전',
                          color: t.inkSecondary,
                          bg: t.surfaceSubtle,
                        ),
                      if (todo.recurrence != 'none')
                        _MetaPill(
                          icon: Icons.autorenew_rounded,
                          text: _recLabel(todo.recurrence),
                          color: t.inkSecondary,
                          bg: t.surfaceSubtle,
                        ),
                      if (todo.subtasks.isNotEmpty)
                        InkWell(
                          onTap: () => setState(
                              () => _subtasksExpanded = !_subtasksExpanded),
                          borderRadius: BorderRadius.circular(7),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: subDone == todo.subtasks.length
                                  ? t.successSoft
                                  : t.surfaceSubtle,
                              borderRadius: BorderRadius.circular(7),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.checklist_rounded,
                                  size: 12,
                                  color: subDone == todo.subtasks.length
                                      ? t.successOnSoft
                                      : t.inkSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$subDone/${todo.subtasks.length}',
                                  style: BrioNumStyle.of(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: subDone == todo.subtasks.length
                                        ? t.successOnSoft
                                        : t.inkSecondary,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  _subtasksExpanded
                                      ? Icons.expand_less_rounded
                                      : Icons.expand_more_rounded,
                                  size: 13,
                                  color: t.inkSecondary,
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (widget.calendarSynced)
                        _MetaPill(
                          icon: Icons.cloud_done_outlined,
                          text: 'GCal',
                          color: t.successOnSoft,
                          bg: t.successSoft,
                        ),
                      for (final tag in todo.tags)
                        BrioTagChip(
                          tag: tag,
                          onTap: widget.onTagTap == null
                              ? null
                              : () => widget.onTagTap!(tag),
                        ),
                    ],
                  ),
                ],
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  alignment: Alignment.topCenter,
                  child: (_subtasksExpanded && todo.subtasks.isNotEmpty)
                      ? Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: t.surfaceSubtle,
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Column(
                              children: [
                                for (var i = 0; i < todo.subtasks.length; i++)
                                  InkWell(
                                    onTap: widget.onSubtaskToggle == null
                                        ? null
                                        : () {
                                            unawaited(
                                                HapticFeedback.selectionClick());
                                            widget.onSubtaskToggle!(i);
                                          },
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 4,
                                        horizontal: 2,
                                      ),
                                      child: Row(
                                        children: [
                                          Icon(
                                            todo.subtasks[i].completed
                                                ? Icons.check_circle_rounded
                                                : Icons
                                                    .radio_button_unchecked_rounded,
                                            size: 16,
                                            color: todo.subtasks[i].completed
                                                ? t.success
                                                : t.inkMuted,
                                          ),
                                          const SizedBox(width: 8),
                                          Expanded(
                                            child: Text(
                                              todo.subtasks[i].text,
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                color:
                                                    todo.subtasks[i].completed
                                                        ? t.inkMuted
                                                        : t.inkPrimary,
                                                decoration: todo
                                                        .subtasks[i].completed
                                                    ? TextDecoration.lineThrough
                                                    : null,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
          if (widget.onDelete != null)
            IconButton(
              tooltip: '삭제',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.delete_outline_rounded,
                size: 18,
                color: t.inkMuted,
              ),
              onPressed: widget.onDelete,
            ),
        ],
      ),
    );
  }

  static String _recLabel(String r) {
    switch (r) {
      case 'daily':
        return '매일';
      case 'weekly':
        return '매주';
      case 'monthly':
        return '매월';
      default:
        return '';
    }
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.icon,
    required this.text,
    required this.color,
    required this.bg,
  });

  final IconData icon;
  final String text;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 11.5, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: BrioNumStyle.of(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

/// 양방향 스와이프(우: 완료 토글 / 좌: 삭제+실행취소) + 롱프레스 빠른 액션 시트 래퍼.
class BrioSwipeableTodoTile extends ConsumerWidget {
  const BrioSwipeableTodoTile({
    super.key,
    required this.todo,
    this.showDateBadge = false,
    this.onTagTap,
  });

  final Todo todo;
  final bool showDateBadge;
  final void Function(String tag)? onTagTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.brio;
    final actions = TodoActions(ref);

    return Dismissible(
      key: ValueKey('swipe-${todo.id}'),
      background: Container(
        decoration: BoxDecoration(
          color: t.successSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerLeft,
        child: Row(
          children: [
            Icon(
              todo.completed ? Icons.replay_rounded : Icons.check_circle_rounded,
              color: t.successOnSoft,
            ),
            const SizedBox(width: 8),
            Text(
              todo.completed ? '미완료로 되돌리기' : '완료 처리',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: t.successOnSoft,
              ),
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        decoration: BoxDecoration(
          color: t.urgentSoft,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        alignment: Alignment.centerRight,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              '삭제',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
                color: t.urgentOnSoft,
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.delete_rounded, color: t.urgentOnSoft),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        if (direction == DismissDirection.startToEnd) {
          unawaited(HapticFeedback.mediumImpact());
          await actions.toggle(todo);
          return false;
        }
        return true;
      },
      onDismissed: (_) {
        final messenger = ScaffoldMessenger.of(context);
        // 타일이 스트림에서 제거·언마운트된 뒤에도 삭제 부가 효과와 실행 취소가 동작하도록 의존성을 미리 캡처한다.
        final repo = ref.read(todosRepositoryProvider);
        final settings = ref.read(appSettingsProvider);
        final snapshot = todo;
        unawaited(TodoActions.deleteTodo(
          repo: repo,
          settings: settings,
          todo: snapshot,
        ));
        messenger
          ..clearSnackBars()
          ..removeCurrentSnackBar()
          ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 4),
            content: Text("'${snapshot.text}' 삭제됨"),
            action: SnackBarAction(
              label: '실행 취소',
              textColor: t.brand,
              onPressed: () {
                unawaited(TodoActions.restoreTodo(
                  repo: repo,
                  settings: settings,
                  todo: snapshot,
                ));
              },
            ),
          ),
        );
      },
      child: BrioTodoTile(
        todo: todo,
        showDateBadge: showDateBadge,
        onTagTap: onTagTap,
        onToggle: () => actions.toggle(todo),
        onTap: () => openTodoEditorSheet(context, ref: ref, initial: todo),
        onLongPress: () => showTodoQuickActionsSheet(context, ref, todo),
        onSubtaskToggle: (idx) => actions.toggleSubtask(todo, idx),
      ),
    );
  }
}

/// 롱프레스 시 열리는 1탭 빠른 액션 시트 (미루기 / 우선순위 / 복제 / 삭제).
Future<void> showTodoQuickActionsSheet(
  BuildContext context,
  WidgetRef ref,
  Todo todo,
) async {
  unawaited(HapticFeedback.mediumImpact());
  final t = context.brio;
  final actions = TodoActions(ref);
  final today = dateKey(DateTime.now());
  final tomorrow = dateKey(DateTime.now().add(const Duration(days: 1)));

  await showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    backgroundColor: t.surfaceElevated,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
          const SizedBox(height: 14),
          Text(
            todo.text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: t.inkPrimary,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final p in const [
                ('low', '낮음'),
                ('medium', '보통'),
                ('high', '높음'),
                ('urgent', '긴급'),
              ]) ...[
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      Navigator.of(ctx).pop();
                      unawaited(actions.setPriority(todo, p.$1));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 9),
                      decoration: BoxDecoration(
                        color: todo.priority == p.$1
                            ? t.brandFill
                            : t.surfaceSubtle,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        p.$2,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: todo.priority == p.$1
                              ? Colors.white
                              : t.inkPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
                if (p.$1 != 'urgent') const SizedBox(width: 6),
              ],
            ],
          ),
          const SizedBox(height: 12),
          _QuickActionRow(
            icon: todo.completed
                ? Icons.replay_rounded
                : Icons.check_circle_outline_rounded,
            label: todo.completed ? '미완료로 전환' : '완료하기',
            color: t.success,
            onTap: () {
              Navigator.of(ctx).pop();
              unawaited(actions.toggle(todo));
            },
          ),
          if (todo.date != today)
            _QuickActionRow(
              icon: Icons.today_rounded,
              label: '오늘로 옮기기',
              color: t.brand,
              onTap: () {
                Navigator.of(ctx).pop();
                unawaited(actions.rescheduleTo(todo, today));
              },
            ),
          if (todo.date != tomorrow)
            _QuickActionRow(
              icon: Icons.next_plan_outlined,
              label: '내일로 미루기',
              color: t.warning,
              onTap: () {
                Navigator.of(ctx).pop();
                unawaited(actions.rescheduleTo(todo, tomorrow));
              },
            ),
          _QuickActionRow(
            icon: Icons.copy_rounded,
            label: '복제하기',
            color: t.inkSecondary,
            onTap: () {
              Navigator.of(ctx).pop();
              unawaited(actions.duplicate(todo));
            },
          ),
          _QuickActionRow(
            icon: Icons.delete_outline_rounded,
            label: '삭제하기',
            color: t.urgent,
            onTap: () {
              Navigator.of(ctx).pop();
              unawaited(actions.delete(todo));
            },
          ),
        ],
      ),
    ),
  );
}

class _QuickActionRow extends StatelessWidget {
  const _QuickActionRow({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return ListTile(
      dense: true,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(icon, color: color, size: 20),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: color == t.urgent ? t.urgent : t.inkPrimary,
        ),
      ),
      onTap: onTap,
    );
  }
}

/// 매트 세그먼트 필 스위처.
class BrioPillTabs<T> extends StatelessWidget {
  const BrioPillTabs({
    super.key,
    required this.value,
    required this.onChanged,
    required this.items,
  });

  final T value;
  final ValueChanged<T> onChanged;
  final List<(T, String)> items;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: t.surfaceSubtle,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: t.borderSubtle),
      ),
      child: Row(
        children: [
          for (final entry in items)
            Expanded(
              child: GestureDetector(
                onTap: () {
                  unawaited(HapticFeedback.selectionClick());
                  onChanged(entry.$1);
                },
                behavior: HitTestBehavior.opaque,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                  decoration: BoxDecoration(
                    color: value == entry.$1 ? t.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(9),
                    boxShadow: value == entry.$1 && !t.isDark
                        ? [
                            BoxShadow(
                              color: t.cardShadow,
                              blurRadius: 6,
                              offset: const Offset(0, 1),
                            ),
                          ]
                        : null,
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        entry.$2,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: value == entry.$1
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: value == entry.$1
                              ? t.inkPrimary
                              : t.inkSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 기존 호출 호환용 별칭.
typedef BrioSegmentTabs<T> = BrioPillTabs<T>;

/// 반응형 12주 기여 히트맵 그래프 (월 라벨 + 범례 포함).
class BrioContributionGraph extends StatelessWidget {
  const BrioContributionGraph({
    super.key,
    required this.dailyCounts,
    this.weeks = 12,
  });

  final Map<String, int> dailyCounts;
  final int weeks;

  @override
  Widget build(BuildContext context) {
    final t = context.brio;
    final today = DateTime.now();
    final todayDay = DateTime(today.year, today.month, today.day);
    final totalDays = weeks * 7;
    final start = todayDay.subtract(Duration(days: totalDays - 1));
    const dayLabels = ['일', '', '화', '', '목', '', '토'];

    return RepaintBoundary(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '최근 $weeks주 완수 기록',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: t.inkPrimary,
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '적음',
                    style: TextStyle(fontSize: 10, color: t.inkMuted),
                  ),
                  const SizedBox(width: 4),
                  for (var level = 0; level <= 4; level++) ...[
                    Container(
                      width: 9,
                      height: 9,
                      decoration: BoxDecoration(
                        color: _cellColor(level, t),
                        borderRadius: BorderRadius.circular(2.5),
                      ),
                    ),
                    if (level < 4) const SizedBox(width: 2.5),
                  ],
                  const SizedBox(width: 4),
                  Text(
                    '많음',
                    style: TextStyle(fontSize: 10, color: t.inkMuted),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (_, c) {
              const gap = 3.5;
              final gridWidth = c.maxWidth - 22;
              final raw = (gridWidth - (weeks - 1) * gap) / weeks;
              final cellSize = raw.clamp(8.0, 22.0);
              return Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Column(
                      children: [
                        for (final label in dayLabels)
                          Container(
                            width: 16,
                            height: cellSize,
                            margin: const EdgeInsets.only(bottom: gap),
                            alignment: Alignment.centerLeft,
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w600,
                                color: t.inkMuted,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(width: 6),
                    for (var w = 0; w < weeks; w++) ...[
                      Column(
                        children: [
                          for (var dow = 0; dow < 7; dow++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: gap),
                              child: () {
                                final d = start.add(Duration(days: w * 7 + dow));
                                if (d.isAfter(todayDay)) {
                                  return SizedBox(
                                    width: cellSize,
                                    height: cellSize,
                                  );
                                }
                                final count = dailyCounts[dateKey(d)] ?? 0;
                                return Container(
                                  width: cellSize,
                                  height: cellSize,
                                  decoration: BoxDecoration(
                                    color: _cellColor(count, t),
                                    borderRadius: BorderRadius.circular(3.5),
                                  ),
                                );
                              }(),
                            ),
                        ],
                      ),
                      if (w < weeks - 1) const SizedBox(width: gap),
                    ],
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Color _cellColor(int count, BrioThemeTokens t) {
    if (count <= 0) return t.surfaceSubtle;
    if (count == 1) return t.success.withValues(alpha: 0.30);
    if (count == 2) return t.success.withValues(alpha: 0.55);
    if (count == 3) return t.success.withValues(alpha: 0.80);
    return t.success;
  }
}
