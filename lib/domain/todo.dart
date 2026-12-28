import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;

import '../core/day.dart';
import 'subtask.dart';

/// 단일 할 일.
/// 기존 Capacitor 버전 Firestore 스키마와 호환되도록 필드명 동일하게 맞춤.
class Todo {
  final String id;
  final String uid;
  final String text;
  final String description;

  /// YYYY-MM-DD
  final String date;

  /// HH:MM, 종일이면 빈 문자열
  final String time;

  final List<String> tags;
  final String priority; // 'low' | 'medium' | 'high' | 'urgent'
  final bool completed;
  final DateTime? createdAt;

  /// 마감 시간 N분 전에 알림 (분 단위).
  /// -1 = 알림 끔, 0 = 정각, 10/30/60 등.
  final int reminderOffset;

  /// 하위 체크리스트.
  final List<Subtask> subtasks;

  /// 반복 일정. 'none' | 'daily' | 'weekdays' | 'weekly' | 'monthly' | 'yearly'
  final String recurrence;

  /// 반복 종료일 (YYYY-MM-DD). 빈 문자열이면 무기한.
  final String recurrenceEnd;

  /// 매월 반복의 기준일(1~31). 0이면 [date]의 날을 쓴다.
  /// 31일 반복이 2월을 지나며 28일로 굳는 것을 막는다.
  final int recurrenceAnchor;

  /// 실제로 완료한 시각. 3.0 이전에 완료한 항목에는 없다.
  final DateTime? completedAt;

  const Todo({
    required this.id,
    required this.uid,
    required this.text,
    this.description = '',
    required this.date,
    this.time = '',
    this.tags = const [],
    this.priority = 'medium',
    this.completed = false,
    this.createdAt,
    this.reminderOffset = -1,
    this.subtasks = const [],
    this.recurrence = 'none',
    this.recurrenceEnd = '',
    this.recurrenceAnchor = 0,
    this.completedAt,
  });

  bool get isRecurring => recurrence != 'none';

  /// 기록에서 이 항목을 셀 날. 완료 시각이 없는 옛 항목은 일정 날짜로 센다.
  String get doneKey => completedAt == null ? date : dateKey(completedAt!);

  /// 저장된 값을 읽는다. 필드 하나가 틀려도 항목 전체를 버리지 않는다.
  /// Firestore(Timestamp)와 로컬 JSON(밀리초)을 모두 받는다.
  factory Todo.fromMap(String id, Map<String, dynamic> m) {
    String str(String k, [String d = '']) => m[k] is String ? m[k] as String : d;
    int integer(String k, int d) => m[k] is num ? (m[k] as num).toInt() : d;
    DateTime? instant(String k) {
      final v = m[k];
      if (v is Timestamp) return v.toDate();
      if (v is int) return DateTime.fromMillisecondsSinceEpoch(v);
      return null;
    }

    final tags = m['tags'];
    final subs = m['subtasks'];
    return Todo(
      id: id,
      uid: str('uid'),
      text: str('text'),
      description: str('description'),
      date: str('date'),
      time: str('time'),
      tags: tags is List ? tags.whereType<String>().toList() : const [],
      priority: str('priority', 'medium'),
      completed: m['completed'] == true,
      createdAt: instant('createdAt'),
      reminderOffset: integer('reminderOffset', -1),
      subtasks: subs is List
          ? subs
              .whereType<Map<dynamic, dynamic>>()
              .map((s) => Subtask.fromJson(Map<String, dynamic>.from(s)))
              .toList()
          : const [],
      recurrence: str('recurrence', 'none'),
      recurrenceEnd: str('recurrenceEnd'),
      recurrenceAnchor: integer('recurrenceAnchor', 0),
      completedAt: instant('completedAt'),
    );
  }

  factory Todo.fromJson(Map<String, dynamic> j) =>
      Todo.fromMap(j['id'] is String ? j['id'] as String : '', j);

  /// 두 저장소가 함께 쓰는 필드. 시각(createdAt·completedAt)은 저장소마다 형식이 달라 빠져 있다.
  Map<String, dynamic> toFields() => {
        'text': text,
        'description': description,
        'date': date,
        'time': time,
        'tags': tags,
        'priority': priority,
        'completed': completed,
        'reminderOffset': reminderOffset,
        'subtasks': subtasks.map((s) => s.toJson()).toList(),
        'recurrence': recurrence,
        'recurrenceEnd': recurrenceEnd,
        'recurrenceAnchor': recurrenceAnchor,
      };

  Map<String, dynamic> toJson() => {
        'id': id,
        'uid': uid,
        ...toFields(),
        'createdAt': createdAt?.millisecondsSinceEpoch,
        'completedAt': completedAt?.millisecondsSinceEpoch,
      };

  Todo copyWith({
    String? id,
    String? text,
    String? description,
    String? date,
    String? time,
    List<String>? tags,
    String? priority,
    int? reminderOffset,
    List<Subtask>? subtasks,
    String? recurrence,
    String? recurrenceEnd,
    int? recurrenceAnchor,
  }) =>
      Todo(
        id: id ?? this.id,
        uid: uid,
        text: text ?? this.text,
        description: description ?? this.description,
        date: date ?? this.date,
        time: time ?? this.time,
        tags: tags ?? this.tags,
        priority: priority ?? this.priority,
        completed: completed,
        createdAt: createdAt,
        reminderOffset: reminderOffset ?? this.reminderOffset,
        subtasks: subtasks ?? this.subtasks,
        recurrence: recurrence ?? this.recurrence,
        recurrenceEnd: recurrenceEnd ?? this.recurrenceEnd,
        recurrenceAnchor: recurrenceAnchor ?? this.recurrenceAnchor,
        completedAt: completedAt,
      );

  /// 완료 상태는 완료 시각과 늘 함께 바뀐다.
  Todo withCompletion(DateTime? at) => Todo(
        id: id,
        uid: uid,
        text: text,
        description: description,
        date: date,
        time: time,
        tags: tags,
        priority: priority,
        completed: at != null,
        createdAt: createdAt,
        reminderOffset: reminderOffset,
        subtasks: subtasks,
        recurrence: recurrence,
        recurrenceEnd: recurrenceEnd,
        recurrenceAnchor: recurrenceAnchor,
        completedAt: at,
      );
}

const _priorityOrder = {'urgent': 0, 'high': 1, 'medium': 2, 'low': 3};

/// 미완료 먼저 → 시각 순(시각 없는 것은 뒤) → 우선순위 순 → 만든 순.
int compareTodos(Todo a, Todo b) {
  if (a.completed != b.completed) return a.completed ? 1 : -1;
  final at = a.time.isEmpty ? '99:99' : a.time;
  final bt = b.time.isEmpty ? '99:99' : b.time;
  final byTime = at.compareTo(bt);
  if (byTime != 0) return byTime;
  final byPriority =
      (_priorityOrder[a.priority] ?? 2).compareTo(_priorityOrder[b.priority] ?? 2);
  if (byPriority != 0) return byPriority;
  return (a.createdAt?.millisecondsSinceEpoch ?? 0)
      .compareTo(b.createdAt?.millisecondsSinceEpoch ?? 0);
}
