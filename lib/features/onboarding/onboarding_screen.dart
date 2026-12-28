import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/day.dart';
import '../../core/theme.dart';
import '../../core/ui.dart';
import '../../providers/todos_provider.dart';
import '../../services/todo_parser.dart';
import '../compose/compose_sheet.dart' show HighlightController;
import '../day/day_ruler.dart';

/// 첫 실행. 설명 대신 문장 하나가 하루 눈금자에 서는 것을 보여 준다.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, required this.onDone});
  final VoidCallback onDone;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _demo = HighlightController();
  Timer? _typing;
  ParsedTodoResult? _read;
  String _full = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final text = context.l.onboardExample;
    if (text == _full) return;
    _full = text;
    _typing?.cancel();
    if (MediaQuery.disableAnimationsOf(context)) return _show(text.length);
    var n = 0;
    _typing = Timer.periodic(const Duration(milliseconds: 70), (t) {
      n++;
      setState(() => _show(n));
      if (n >= text.length) t.cancel();
    });
  }

  void _show(int length) {
    final part = _full.substring(0, length);
    _read = TodoParser.parse(part, baseDate: ref.read(nowProvider));
    _demo
      ..text = part
      ..spans = _read!.spans;
  }

  @override
  void dispose() {
    _typing?.cancel();
    _demo.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    await ref.read(sharedPreferencesProvider).setBool('onboarding.done', true);
    widget.onDone();
  }

  @override
  Widget build(BuildContext context) {
    final b = context.brio;
    final l = context.l;
    _demo
      ..highlight = b.onField
      ..onHighlight = b.field;
    final minute = minutesOf(_read?.time ?? '');
    final day = _read?.date;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayFor(b),
      child: Scaffold(
        backgroundColor: b.field,
        body: SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text('BrioDo', style: type(20, weight: 800, color: b.onField)),
                          const SizedBox(height: 44),
                          ExcludeSemantics(
                            child: SizedBox(
                              height: 112 * MediaQuery.textScalerOf(context).scale(1).clamp(1, 1.4),
                              child: Text.rich(
                                _demo.buildTextSpan(
                                  context: context,
                                  style: type(33, weight: 700, color: b.onField, height: 1.45),
                                  withComposing: false,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 26,
                            child: Text(
                              [
                                if (day != null)
                                  dayLabel(context, dateKey(day), ref.watch(todayProvider)),
                                if (minute != null) _read!.time!,
                              ].join('  '),
                              style: type(17, weight: 700, color: b.onField),
                            ),
                          ),
                          const SizedBox(height: 10),
                          ExcludeSemantics(
                            child: DayRuler(
                              color: b.onField,
                              nowColor: b.now,
                              height: 104,
                              marks: [
                                if (minute != null) (minute: minute, done: false, strong: true),
                              ],
                            ),
                          ),
                          const SizedBox(height: 44),
                          Text(l.onboardTitle,
                              style: type(28, weight: 800, color: b.onField, height: 1.25)),
                          const SizedBox(height: 10),
                          Text(l.onboardBody,
                              style: type(16, weight: 500, color: b.onField, height: 1.55)),
                          const SizedBox(height: 32),
                          FilledButton(
                            onPressed: _start,
                            style: FilledButton.styleFrom(
                              backgroundColor: b.onField,
                              foregroundColor: b.field,
                              minimumSize: const Size.fromHeight(54),
                            ),
                            child: Text(l.onboardStart),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
