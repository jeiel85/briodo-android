import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/app_localizations.dart';
import 'day.dart';
import 'theme.dart';

extension L10nContext on BuildContext {
  AppLocalizations get l => AppLocalizations.of(this)!;
  String get localeName => Localizations.localeOf(this).languageCode;
}

/// '오늘', '내일', '1월 3일 토' 처럼 [today]에서 본 이름.
String dayLabel(BuildContext context, String key, String today) {
  final d = tryParseDateKey(key);
  if (d == null) return key;
  final diff = daysBetween(parseDateKey(today), d);
  return switch (diff) {
    0 => context.l.today,
    1 => context.l.tomorrow,
    -1 => context.l.yesterday,
    _ => d.year == parseDateKey(today).year
        ? DateFormat.MMMEd(context.localeName).format(d)
        : DateFormat.yMMMEd(context.localeName).format(d),
  };
}

String priorityLabel(AppLocalizations l, String p) => switch (p) {
      'urgent' => l.priorityUrgent,
      'high' => l.priorityHigh,
      'low' => l.priorityLow,
      _ => l.priorityMedium,
    };

String recurrenceLabel(AppLocalizations l, String r) => switch (r) {
      'daily' => l.recurrenceDaily,
      'weekdays' => l.recurrenceWeekdays,
      'weekly' => l.recurrenceWeekly,
      'monthly' => l.recurrenceMonthly,
      'yearly' => l.recurrenceYearly,
      _ => l.recurrenceNone,
    };

String reminderLabel(AppLocalizations l, int offset) => switch (offset) {
      0 => l.reminderAtTime,
      10 => l.reminder10min,
      30 => l.reminder30min,
      60 => l.reminder1hour,
      1440 => l.reminder1day,
      < 0 => l.reminderNone,
      _ => l.reminderMinutes(offset),
    };

/// [wait]면 떠 있는 알림이 끝난 뒤에 보인다.
void notify(
  BuildContext context,
  String message, {
  VoidCallback? undo,
  bool wait = false,
}) {
  final messenger = ScaffoldMessenger.of(context);
  if (!wait) messenger.clearSnackBars();
  messenger.showSnackBar(SnackBar(
      content: Text(message),
      persist: false,
      duration: Duration(seconds: undo == null ? 3 : 5),
      action: undo == null
          ? null
          : SnackBarAction(label: context.l.undo, onPressed: undo),
    ));
}

/// 고르면 채워지는 알약. 필터와 입력 옵션이 함께 쓴다.
class Pill extends StatelessWidget {
  const Pill({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
    this.selected = false,
    this.onClear,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final fg = selected ? b.onAction : b.ink;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? b.action : b.sunken,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40),
            child: Padding(
              padding: EdgeInsets.only(left: 14, right: onClear == null ? 14 : 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 17, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: Text(label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: type(14, weight: 600, color: fg)),
                  ),
                  if (onClear != null)
                    IconButton(
                      onPressed: onClear,
                      tooltip: context.l.clear,
                      iconSize: 16,
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                      icon: Icon(Icons.close_rounded, color: fg),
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

/// 화면마다 맨 위에 놓이는 색면. 상태바 밑까지 올라간다.
class FieldHeader extends StatelessWidget {
  const FieldHeader({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return ColoredBox(
      color: b.field,
      child: SafeArea(
        bottom: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: kContentWidth),
            child: Padding(
              padding: padding ?? const EdgeInsets.fromLTRB(20, 10, 20, 18),
              child: SizedBox(width: double.infinity, child: child),
            ),
          ),
        ),
      ),
    );
  }
}

const kContentWidth = 720.0;

/// 넓은 화면에서 본문이 끝없이 늘어나지 않게 한다.
class Centered extends StatelessWidget {
  const Centered({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kContentWidth),
          child: child,
        ),
      );
}

class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 22, 12, 6),
        child: Row(
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(text,
                    style: type(14, weight: 700, color: context.brio.ink2)),
              ),
            ),
            ?trailing,
          ],
        ),
      );
}

/// 비어 있을 때. 무엇이 없는지와 다음에 할 일만 말한다.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.title, this.body, this.action, this.onAction});
  final String title;
  final String? body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 36, 20, 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: type(20, weight: 700, color: b.ink)),
          if (body != null) ...[
            const SizedBox(height: 6),
            Text(body!, style: type(15, color: b.ink2, height: 1.5)),
          ],
          if (action != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(action!)),
          ],
        ],
      ),
    );
  }
}
