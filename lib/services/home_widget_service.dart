import 'dart:convert';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../core/day.dart';
import '../domain/todo.dart';
import '../l10n/app_localizations.dart';

/// 안드로이드 홈 위젯에 앞으로 며칠의 남은 일을 넘긴다.
///
/// 오늘 것만 넘기면 자정이 지난 뒤 앱을 열기 전까지 어제 목록이 남는다. 날짜별로 넘겨 두고 위젯이 그날 것을 고른다.
class HomeWidgetService {
  HomeWidgetService._();
  static final instance = HomeWidgetService._();

  static const _provider = 'BrioDoWidgetProvider';
  static const _days = 14;
  static const _rows = 6;

  String? _last;

  Future<void> update(Map<String, List<Todo>> byDay, String today, AppLocalizations l) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final data = payload(byDay, today, l);
    if (data == _last) return;
    try {
      await HomeWidget.saveWidgetData<String>('widget.v3', data);
      await HomeWidget.updateWidget(
        androidName: _provider,
        qualifiedAndroidName: 'app.briodo.$_provider',
      );
      _last = data;
    } catch (e, s) {
      dev.log('Home widget update failed', error: e, stackTrace: s);
    }
  }

  @visibleForTesting
  static String payload(Map<String, List<Todo>> byDay, String today, AppLocalizations l) {
    final days = <String, Object>{};
    for (var i = 0; i < _days; i++) {
      final key = shiftKey(today, i);
      final open = [
        for (final t in byDay[key] ?? const <Todo>[])
          if (!t.completed) t,
      ];
      if (open.isEmpty) continue;
      days[key] = {
        'count': open.length,
        'items': [
          for (final t in open.take(_rows)) [t.time, t.text],
        ],
      };
    }
    return jsonEncode({'days': days, 'empty': l.dayEmptyToday, 'locale': l.localeName});
  }
}
