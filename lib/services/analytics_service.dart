import 'package:firebase_analytics/firebase_analytics.dart';

/// Capacitor v1.1.17과 일관성 유지하기 위한 이벤트 키.
/// Firebase 미초기화 환경(테스트 등)에서도 안전하게 no-op 처리한다.
class AnalyticsService {
  AnalyticsService._();
  static final instance = AnalyticsService._();

  FirebaseAnalytics? get _fa {
    try {
      return FirebaseAnalytics.instance;
    } catch (_) {
      return null;
    }
  }

  FirebaseAnalyticsObserver get observer =>
      FirebaseAnalyticsObserver(analytics: FirebaseAnalytics.instance);

  Future<void> logTodoCreate({String? priority, int? tagCount}) async {
    try {
      await _fa?.logEvent(
        name: 'todo_create',
        parameters: {
          'priority': ?priority,
          'tag_count': ?tagCount,
        },
      );
    } catch (_) {}
  }

  Future<void> logTodoComplete({String? priority}) async {
    try {
      await _fa?.logEvent(
        name: 'todo_complete',
        parameters: {
          'priority': ?priority,
        },
      );
    } catch (_) {}
  }

  Future<void> logTodoDelete() async {
    try {
      await _fa?.logEvent(name: 'todo_delete');
    } catch (_) {}
  }

  Future<void> logLogin({String method = 'google'}) async {
    try {
      await _fa?.logLogin(loginMethod: method);
    } catch (_) {}
  }

  Future<void> setUserId(String? uid) async {
    try {
      await _fa?.setUserId(id: uid);
    } catch (_) {}
  }
}
