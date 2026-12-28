import 'dart:async';
import 'dart:developer' as dev;

import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/calendar/v3.dart' as gcal;
import 'package:googleapis_auth/googleapis_auth.dart' as gauth;
import 'package:http/http.dart' as http;

import '../core/day.dart';
import '../domain/todo.dart';

/// 할 일을 Google Calendar의 'BrioDo' 캘린더로 내보낸다. **한 방향이다** — 캘린더에서 고친 것은 가져오지 않는다.
///
/// - 예전 이름 'Blendo' 캘린더가 있으면 그것을 이어 쓴다.
/// - 할 일과 일정은 event.extendedProperties.private.briodoTodoId 로 짝짓는다.
/// - 요청은 한 줄로 세워 하나씩 보낸다. 겹쳐 보내면 같은 할 일의 일정이나 캘린더가 두 개 생긴다.
class CalendarSyncService {
  CalendarSyncService._();
  static final instance = CalendarSyncService._();

  static const _name = 'BrioDo';
  static const _legacyName = 'Blendo';
  static const _todoIdKey = 'briodoTodoId';
  static const _scopes = [gcal.CalendarApi.calendarScope];

  /// 마지막 내보내기가 실패했는지. 설정 화면이 보여 준다.
  final failed = ValueNotifier<bool>(false);

  gcal.CalendarApi? _api;
  DateTime _apiExpiry = DateTime(0);
  String? _calendarId;
  Future<void> _queue = Future.value();

  void _enqueue(Future<void> Function(gcal.CalendarApi api, String calendar) job) {
    _queue = _queue.then((_) async {
      try {
        final api = await _connect(interactive: false);
        await job(api, await _findCalendar(api));
        failed.value = false;
      } catch (e, s) {
        dev.log('Calendar export failed', error: e, stackTrace: s);
        failed.value = true;
      }
    });
  }

  /// 설정에서 켤 때 부른다. 권한 창이 뜰 수 있다. 권한을 받지 못하면 false.
  Future<bool> authorize() async {
    try {
      await _findCalendar(await _connect(interactive: true));
      failed.value = false;
      return true;
    } catch (e, s) {
      dev.log('Calendar authorization failed', error: e, stackTrace: s);
      return false;
    }
  }

  /// 로그아웃하면 이전 계정의 토큰과 캘린더를 잊는다.
  void reset() {
    _api = null;
    _calendarId = null;
    failed.value = false;
  }

  Future<gcal.CalendarApi> _connect({required bool interactive}) async {
    final cached = _api;
    if (cached != null && DateTime.now().isBefore(_apiExpiry)) return cached;

    final user = await GoogleSignIn.instance.attemptLightweightAuthentication();
    if (user == null) throw StateError('Not signed in to Google');
    final client = user.authorizationClient;
    var granted = await client.authorizationForScopes(_scopes);
    if (granted == null) {
      // 할 일을 저장하는 중에 권한 창을 띄우지 않는다.
      if (!interactive) throw StateError('Calendar permission missing');
      granted = await client.authorizeScopes(_scopes);
    }
    // Google 액세스 토큰은 한 시간짜리다. 여유를 두고 다시 받는다.
    _apiExpiry = DateTime.now().add(const Duration(minutes: 45));
    final token = gauth.AccessToken(
      'Bearer',
      granted.accessToken,
      _apiExpiry.toUtc(),
    );
    return _api = gcal.CalendarApi(gauth.authenticatedClient(
      http.Client(),
      gauth.AccessCredentials(token, null, _scopes),
    ));
  }

  Future<String> _findCalendar(gcal.CalendarApi api) async {
    final known = _calendarId;
    if (known != null) return known;
    String? current, legacy, page;
    do {
      final list = await api.calendarList.list(pageToken: page);
      for (final c in list.items ?? const <gcal.CalendarListEntry>[]) {
        if (c.summary == _name) current = c.id;
        if (c.summary == _legacyName) legacy = c.id;
      }
      page = list.nextPageToken;
    } while (page != null && current == null);
    final id = current ??
        legacy ??
        (await api.calendars.insert(gcal.Calendar()..summary = _name)).id!;
    return _calendarId = id;
  }

  /// [noTime]이 'skip'이면 시각 없는 일은 캘린더에 두지 않는다.
  void push(Todo todo, {String noTime = 'allday'}) =>
      _enqueue((api, calendar) async {
        final existing = await _findEvent(api, calendar, todo.id);
        if (todo.time.isEmpty && noTime == 'skip') {
          // 시각이 있다가 없어진 일은 예전 일정을 거둔다.
          if (existing != null) await api.events.delete(calendar, existing);
          return;
        }
        final event = toEvent(todo);
        if (event == null) return;
        if (existing == null) {
          await api.events.insert(event, calendar);
        } else {
          await api.events.update(event, calendar, existing);
        }
      });

  void remove(String todoId) => _enqueue((api, calendar) async {
        final existing = await _findEvent(api, calendar, todoId);
        if (existing != null) await api.events.delete(calendar, existing);
      });

  Future<String?> _findEvent(gcal.CalendarApi api, String calendar, String id) async {
    final events = await api.events.list(
      calendar,
      privateExtendedProperty: ['$_todoIdKey=$id'],
      maxResults: 1,
    );
    return events.items?.firstOrNull?.id;
  }

  @visibleForTesting
  static gcal.Event? toEvent(Todo todo) {
    final day = tryParseDateKey(todo.date);
    if (day == null) return null;
    final event = gcal.Event()
      ..summary = todo.completed ? '✓ ${todo.text}' : todo.text
      ..description = todo.description.isEmpty ? null : todo.description
      ..extendedProperties = (gcal.EventExtendedProperties()
        ..private = {_todoIdKey: todo.id});
    final minutes = minutesOf(todo.time);
    if (minutes == null) {
      event.start = gcal.EventDateTime()..date = day;
      event.end = gcal.EventDateTime()..date = addDays(day, 1);
    } else {
      final start = DateTime(day.year, day.month, day.day, 0, minutes);
      event.start = gcal.EventDateTime()..dateTime = start;
      event.end = gcal.EventDateTime()
        ..dateTime = start.add(const Duration(hours: 1));
    }
    return event;
  }
}
