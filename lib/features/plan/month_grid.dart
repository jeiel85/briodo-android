import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../../core/day.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';

/// 날짜 한 칸에 그릴 것. 남은 일 수와 끝낸 일 수.
typedef DayLoad = ({int open, int done});

/// 옆으로 넘기는 한 달 달력. 월요일로 시작한다. 달력 화면과 입력창의 날짜 고르기가 함께 쓴다.
class MonthGrid extends StatefulWidget {
  const MonthGrid({
    super.key,
    required this.selected,
    required this.today,
    required this.onSelect,
    this.loadOf,
    this.onMonthChanged,
    this.rowHeight = 52,
    this.showTitle = true,
    this.color,
    this.dim,
  });

  final String selected;
  final String today;
  final ValueChanged<String> onSelect;
  final DayLoad Function(String day)? loadOf;
  final ValueChanged<DateTime>? onMonthChanged;
  final double rowHeight;
  final bool showTitle;

  /// 색면 위에 놓을 때의 글자색.
  final Color? color;
  final Color? dim;

  @override
  State<MonthGrid> createState() => MonthGridState();
}

class MonthGridState extends State<MonthGrid> {
  static const _origin = 2000 * 12;
  static const _count = 200 * 12;

  late int _page = _pageOf(parseDateKey(widget.selected));
  late final _pages = PageController(initialPage: _page);

  static int _pageOf(DateTime d) => (d.year * 12 + d.month - 1 - _origin).clamp(0, _count - 1);
  static DateTime _monthOf(int page) => DateTime(2000, page + 1);

  static int _rowsOf(DateTime month) {
    final lead = month.weekday - 1;
    final days = DateTime(month.year, month.month + 1, 0).day;
    return ((lead + days) / 7).ceil();
  }

  @override
  void didUpdateWidget(MonthGrid oldWidget) {
    super.didUpdateWidget(oldWidget);
    final page = _pageOf(parseDateKey(widget.selected));
    if (oldWidget.selected != widget.selected && page != _page) _go(page);
  }

  void step(int by) => _go(_page + by);

  void _go(int page) {
    final duration = context.motion(300);
    if (duration == Duration.zero || (page - _page).abs() > 2) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(page, duration: duration, curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final color = widget.color ?? b.ink;
    final dim = widget.dim ?? b.ink2;
    final month = _monthOf(_page);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (widget.showTitle)
          Row(
            children: [
              const SizedBox(width: 8),
              Expanded(
                child: Text(DateFormat.yMMMM(context.localeName).format(month),
                    style: type(17, weight: 700, color: color)),
              ),
              IconButton(
                tooltip: context.l.previousMonth,
                onPressed: () => step(-1),
                icon: Icon(Icons.chevron_left_rounded, color: color),
              ),
              IconButton(
                tooltip: context.l.nextMonth,
                onPressed: () => step(1),
                icon: Icon(Icons.chevron_right_rounded, color: color),
              ),
            ],
          ),
        ExcludeSemantics(
          child: Row(
            children: [
              for (var i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      // 2024년 1월 1일은 월요일이다.
                      DateFormat.E(context.localeName).format(DateTime(2024, 1, 1 + i)),
                      maxLines: 1,
                      style: type(12, weight: 600, color: dim),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: context.motion(220),
          curve: Curves.easeOutCubic,
          height: widget.rowHeight * _rowsOf(month),
          child: PageView.builder(
            controller: _pages,
            itemCount: _count,
            onPageChanged: (p) {
              setState(() => _page = p);
              widget.onMonthChanged?.call(_monthOf(p));
            },
            itemBuilder: (_, p) => _month(_monthOf(p), color, dim),
          ),
        ),
      ],
    );
  }

  Widget _month(DateTime month, Color color, Color dim) {
    final first = weekStartOf(month);
    final rows = _rowsOf(month);
    // 넘기는 동안 높이가 바뀌므로 넘치는 줄은 잘라 둔다.
    return ClipRect(
      child: OverflowBox(
        alignment: Alignment.topCenter,
        minHeight: 0,
        maxHeight: double.infinity,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var w = 0; w < rows; w++)
              SizedBox(
                height: widget.rowHeight,
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Expanded(child: _day(addDays(first, w * 7 + i), month, color, dim)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _day(DateTime d, DateTime month, Color color, Color dim) {
    if (d.month != month.month) return const SizedBox.shrink();
    final b = context.brio;
    final key = dateKey(d);
    final selected = key == widget.selected;
    final today = key == widget.today;
    final load = widget.loadOf?.call(key);
    final open = load?.open ?? 0;
    final done = load?.done ?? 0;
    final fill = widget.color == null ? b.action : widget.color!;
    final onFill = widget.color == null ? b.onAction : b.field;
    return Semantics(
      button: true,
      selected: selected,
      label: [
        DateFormat.MMMMEEEEd(context.localeName).format(d),
        if (today) context.l.today,
        if (load != null) context.l.leftCount(open),
      ].join(', '),
      excludeSemantics: true,
      child: InkResponse(
        onTap: () {
          HapticFeedback.selectionClick();
          widget.onSelect(key);
        },
        radius: widget.rowHeight / 2,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: context.motion(160),
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? fill : fill.withValues(alpha: 0),
                shape: BoxShape.circle,
              ),
              child: Text(
                '${d.day}',
                textScaler: TextScaler.noScaling,
                style: type(16,
                    weight: selected || today ? 800 : 500,
                    color: selected ? onFill : (today ? b.now : color)),
              ),
            ),
            if (widget.loadOf != null) ...[
              const SizedBox(height: 3),
              // 막대 길이가 그날 남은 일의 양이다. 다 끝낸 날은 흐린 점 하나.
              SizedBox(
                height: 4,
                child: Container(
                  width: open > 0 ? (4 + (open - 1) * 5).clamp(4, 26).toDouble() : (done > 0 ? 4 : 0),
                  decoration: BoxDecoration(
                    color: open > 0 ? color : color.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
