import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../domain/todo.dart';
import '../../providers/todos_provider.dart';
import '../compose/compose_sheet.dart';
import '../day/todo_row.dart';
import 'month_grid.dart';

/// 달력. 한 달을 보고 하루를 골라 그날의 일을 본다. 넓은 화면에서는 나란히 놓는다.
class PlanScreen extends ConsumerWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = context.brio;
    final day = ref.watch(selectedDayProvider);
    final today = ref.watch(todayProvider);
    final byDay = ref.watch(todosByDayProvider);

    Widget grid({double rowHeight = 52}) => MonthGrid(
      rowHeight: rowHeight,
      selected: day,
      today: today,
      color: b.onField,
      dim: b.onField.withValues(alpha: 0.72),
      onSelect: (d) => ref.read(dayPickerProvider).select(d),
      loadOf: (d) {
        final items = byDay[d] ?? const <Todo>[];
        final open = items.where((t) => !t.completed).length;
        return (open: open, done: items.length - open);
      },
    );

    final items = byDay[day] ?? const <Todo>[];
    final agenda = ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        Centered(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SectionLabel(
                dayLabel(context, day, today),
                trailing: day == today
                    ? null
                    : TextButton(
                        onPressed: () => ref.read(dayPickerProvider).backToToday(),
                        child: Text(context.l.goToday),
                      ),
              ),
              if (items.isEmpty)
                EmptyNote(
                  title: day == today ? context.l.dayEmptyToday : context.l.dayEmpty,
                  action: context.l.addTodo,
                  onAction: () => openComposer(context),
                ),
              for (final t in items) TodoRow(key: ValueKey(t.id), todo: t),
            ],
          ),
        ),
      ],
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          Widget header({double rowHeight = 52}) => FieldHeader(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: grid(rowHeight: rowHeight),
              );
          if (box.maxWidth >= 760) {
            // 여섯 주가 되는 달도 화면에 들어가게 칸 높이를 정한다.
            final rowHeight = ((box.maxHeight - 130) / 6).clamp(52.0, 96.0);
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: (box.maxWidth * 0.46).clamp(360, 480),
                  child: ColoredBox(
                    color: b.field,
                    child: SingleChildScrollView(child: header(rowHeight: rowHeight)),
                  ),
                ),
                Expanded(child: SafeArea(bottom: false, child: agenda)),
              ],
            );
          }
          // 낮은 화면(가로로 눕힌 폰)에서는 달력까지 함께 스크롤한다.
          if (box.maxHeight < 560) {
            return SingleChildScrollView(
              child: Column(
                children: [
                  header(),
                  SizedBox(height: box.maxHeight * 0.8, child: agenda),
                ],
              ),
            );
          }
          return Column(children: [header(), Expanded(child: agenda)]);
        },
      ),
    );
  }
}
