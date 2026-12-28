import 'dart:convert';

import 'package:briodo/data/account.dart';
import 'package:briodo/domain/subtask.dart';
import 'package:briodo/domain/todo.dart';
import 'package:briodo/main.dart';
import 'package:briodo/providers/todos_provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// 테스트의 지금: 2026년 5월 13일 수요일 14:20.
final testNow = DateTime(2026, 5, 13, 14, 20);

class FixedNow extends NowNotifier {
  @override
  DateTime build() => testNow;
  @override
  void refresh() {}
}

Todo todo(
  String id,
  String text, {
  String date = '2026-05-13',
  String time = '',
  List<String> tags = const [],
  String priority = 'medium',
  String recurrence = 'none',
  int reminder = -1,
  String note = '',
  List<Subtask> subtasks = const [],
  DateTime? doneAt,
  bool legacyDone = false,
}) {
  final t = Todo(
    id: id,
    uid: '',
    text: text,
    date: date,
    time: time,
    tags: tags,
    priority: priority,
    recurrence: recurrence,
    reminderOffset: reminder,
    description: note,
    subtasks: subtasks,
    completed: legacyDone,
  );
  return doneAt == null ? t : t.withCompletion(doneAt);
}

Future<SharedPreferences> prefsWith(
  List<Todo> todos, {
  Map<String, Object> extra = const {},
}) async {
  SharedPreferences.setMockInitialValues({
    'onboarding.done': true,
    'app.locale': 'ko',
    'todos.local.v1': jsonEncode([for (final t in todos) t.toJson()]),
    ...extra,
  });
  return SharedPreferences.getInstance();
}

Future<void> pumpApp(
  WidgetTester tester,
  SharedPreferences prefs, {
  Size size = const Size(390, 844),
  double ratio = 1,
  Widget? home,
}) async {
  tester.view.physicalSize = size * ratio;
  tester.view.devicePixelRatio = ratio;
  addTearDown(tester.view.reset);
  for (final channel in const ['home_widget', 'home_widget/updates']) {
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannel(channel), (_) async => null);
  }
  await tester.pumpWidget(ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      authStateProvider.overrideWith((_) => Stream<User?>.value(null)),
      currentUidProvider.overrideWithValue(null),
      nowProvider.overrideWith(FixedNow.new),
    ],
    child: BrioDoApp(home: home),
  ));
  await tester.pumpAndSettle();
}

/// 저장을 미루는 타이머와 스낵바까지 끝낸다.
Future<void> settleTimers(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 1));
  await tester.pumpAndSettle(const Duration(seconds: 6));
}
