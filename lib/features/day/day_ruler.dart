import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/day.dart';
import '../../core/theme.dart';

typedef RulerMark = ({int minute, bool done, bool strong});

/// 하루 눈금자. 자정부터 자정까지를 한 줄에 놓고 할 일을 제 시각에 세운다.
///
/// 오늘 화면에서는 하루의 모양을 보여 주고([marks], [now]), 입력창에서는 끌어서 시각을 고르고([onPick]),
/// 기록에서는 일을 끝낸 시간대를 보여 준다([levels]). 어디서나 같은 자다.
class DayRuler extends StatefulWidget {
  const DayRuler({
    super.key,
    required this.color,
    required this.nowColor,
    this.marks = const [],
    this.levels,
    this.now,
    this.picked,
    this.onPick,
    this.onTapAt,
    this.height = 80,
    this.semanticLabel,
  });

  final Color color;
  final Color nowColor;
  final List<RulerMark> marks;

  /// 0~23시의 양(0~1). 있으면 눈금 위에 막대로 세운다.
  final List<double>? levels;
  final int? now;
  final int? picked;
  final ValueChanged<int>? onPick;
  final ValueChanged<int>? onTapAt;
  final double height;
  final String? semanticLabel;

  /// 끌 때 붙는 간격.
  static const snap = 15;

  @override
  State<DayRuler> createState() => _DayRulerState();
}

class _DayRulerState extends State<DayRuler> {
  int? _last;

  int _minuteAt(double x, double width) =>
      ((x - _RulerPainter.inset) / (width - _RulerPainter.inset * 2) * 1440)
          .clamp(0, 1439)
          .round();

  void _pick(double x, double width) {
    final raw = _minuteAt(x, width);
    final m = ((raw / DayRuler.snap).round() * DayRuler.snap).clamp(0, 1425);
    if (m == _last) return;
    _last = m;
    HapticFeedback.selectionClick();
    widget.onPick!(m);
  }

  void _nudge(int by) => widget.onPick!(
      ((widget.picked ?? 540) + by).clamp(0, 1425));

  @override
  Widget build(BuildContext context) {
    final picking = widget.onPick != null;
    return LayoutBuilder(builder: (context, box) {
      final width = box.maxWidth;
      return Semantics(
        container: true,
        label: widget.semanticLabel,
        slider: picking,
        // 값을 올리고 내릴 수 있는 것은 지금 값도 함께 말해야 한다.
        value: !picking
            ? null
            : widget.picked == null
                ? '–'
                : timeOfMinutes(widget.picked!),
        increasedValue: picking
            ? timeOfMinutes(((widget.picked ?? 540) + DayRuler.snap).clamp(0, 1425))
            : null,
        decreasedValue: picking
            ? timeOfMinutes(((widget.picked ?? 540) - DayRuler.snap).clamp(0, 1425))
            : null,
        onIncrease: picking ? () => _nudge(DayRuler.snap) : null,
        onDecrease: picking ? () => _nudge(-DayRuler.snap) : null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: picking
              ? (d) => _pick(d.localPosition.dx, width)
              : widget.onTapAt == null
                  ? null
                  : (d) => widget.onTapAt!(_minuteAt(d.localPosition.dx, width)),
          onHorizontalDragStart:
              picking ? (d) => _pick(d.localPosition.dx, width) : null,
          onHorizontalDragUpdate:
              picking ? (d) => _pick(d.localPosition.dx, width) : null,
          onHorizontalDragEnd: picking ? (_) => _last = null : null,
          child: ExcludeSemantics(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: context.motion(700),
              curve: Curves.easeOutCubic,
              builder: (context, grow, _) => CustomPaint(
                size: Size(width, widget.height),
                painter: _RulerPainter(
                  color: widget.color,
                  nowColor: widget.nowColor,
                  marks: widget.marks,
                  levels: widget.levels,
                  now: widget.now,
                  picked: widget.picked,
                  grow: grow,
                  textScale: MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.3),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _RulerPainter extends CustomPainter {
  _RulerPainter({
    required this.color,
    required this.nowColor,
    required this.marks,
    required this.levels,
    required this.now,
    required this.picked,
    required this.grow,
    required this.textScale,
  });

  final Color color, nowColor;
  final List<RulerMark> marks;
  final List<double>? levels;
  final int? now, picked;
  final double grow, textScale;

  static const inset = 6.0;

  double _x(num minute, Size s) => inset + (s.width - inset * 2) * minute / 1440;

  @override
  void paint(Canvas canvas, Size size) {
    final labelHeight = 17.0 * textScale;
    final base = size.height - labelHeight;
    final line = Paint()..strokeCap = StrokeCap.round;

    // 눈금: 세 시간마다 길게, 매시 중간, 30분마다 짧게.
    for (var half = 0; half <= 48; half++) {
      final major = half % 6 == 0;
      final hour = half.isEven;
      final length = major ? 12.0 : (hour ? 7.0 : 4.0);
      final passed = now != null && half * 30 <= now!;
      line
        ..strokeWidth = major ? 1.6 : 1.2
        ..color = color.withValues(alpha: (major ? 0.9 : 0.42) * (passed ? 1 : 0.75));
      final x = _x(half * 30, size);
      canvas.drawLine(Offset(x, base), Offset(x, base - length), line);
    }
    for (final h in const [6, 12, 18]) {
      _text(canvas, '$h', Offset(_x(h * 60, size), base + 3), color.withValues(alpha: 0.78));
    }
    _text(canvas, '0', Offset(_x(0, size), base + 3), color.withValues(alpha: 0.78), align: 0);
    _text(canvas, '24', Offset(_x(1440, size), base + 3), color.withValues(alpha: 0.78), align: 1);

    final top = levels == null ? 6.0 : 0.0;
    final foot = base - 15;

    if (levels case final values?) {
      final w = (size.width - inset * 2) / 24;
      for (var h = 0; h < 24; h++) {
        if (values[h] <= 0) continue;
        final height = (foot - top) * values[h].clamp(0.06, 1.0) * grow;
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(_x(h * 60, size) + 1.5, foot - height, w - 3, height),
            const Radius.circular(3),
          ),
          Paint()..color = color,
        );
      }
    }

    // 할 일: 같은 시각에 겹치면 옆으로 조금 비켜 세운다.
    final seen = <int, int>{};
    for (final m in marks) {
      final n = seen[m.minute] = (seen[m.minute] ?? 0) + 1;
      final x = _x(m.minute, size) + (n - 1) * 8;
      final height = (foot - top) * grow;
      final width = m.strong ? 8.0 : 5.0;
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x - width / 2, foot - height, width, height),
        Radius.circular(width / 2),
      );
      if (m.done) {
        // 끝낸 일은 밑동만 남는다.
        canvas.drawCircle(Offset(x, foot - 3), 3, Paint()..color = color.withValues(alpha: 0.55));
      } else {
        canvas.drawRRect(rect, Paint()..color = color);
      }
    }

    if (now case final at?) _needle(canvas, size, _x(at, size), base, nowColor);
    if (picked case final at?) {
      final x = _x(at, size);
      _needle(canvas, size, x, base, nowColor, handle: true);
    }
  }

  void _needle(Canvas canvas, Size size, double x, double base, Color c, {bool handle = false}) {
    final paint = Paint()
      ..color = c
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x, handle ? 12 : 4), Offset(x, base), paint);
    canvas.drawCircle(Offset(x, handle ? 10 : 4), handle ? 9 : 4, paint);
  }

  void _text(Canvas canvas, String s, Offset at, Color c, {double align = 0.5}) {
    final p = TextPainter(
      text: TextSpan(text: s, style: type(11 * textScale, weight: 600, color: c)),
      textDirection: TextDirection.ltr,
    )..layout();
    p.paint(canvas, at - Offset(p.width * align + (align == 0 ? 2 : align == 1 ? -2 : 0), 0));
    p.dispose();
  }

  @override
  bool shouldRepaint(_RulerPainter o) =>
      o.color != color ||
      o.nowColor != nowColor ||
      o.now != now ||
      o.picked != picked ||
      o.grow != grow ||
      o.textScale != textScale ||
      o.marks != marks ||
      o.levels != levels;
}
