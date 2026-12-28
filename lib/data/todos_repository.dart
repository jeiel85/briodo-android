import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../domain/todo.dart';

/// 할 일을 보관하는 곳. 로그인하지 않으면 기기, 로그인하면 Firestore.
///
/// 쓰기는 모두 화면에 바로 반영되고 기다리지 않는다. 저장이 거절되면 [failures]로 알린다.
abstract class TodosRepository {
  Stream<List<Todo>> watch();

  /// 저장이 실패한 이유. 화면이 한 번 알려 준다.
  Stream<Object> get failures;

  String newId();

  /// [todo.id] 자리에 통째로 쓴다. 없으면 만들고 있으면 바꾼다.
  void put(Todo todo);
  void delete(String id);

  /// 여러 건을 옮겨 쓴다. **저장소에 실제로 들어간 뒤에** 끝난다.
  Future<void> importAll(List<Todo> todos);

  Future<List<Todo>> snapshot();
  void dispose();
}

// ─────────────────────────── Firestore ───────────────────────────

class FirestoreTodosRepository implements TodosRepository {
  FirestoreTodosRepository(this.uid, {FirebaseFirestore? firestore})
      : _db = firestore ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;
  final _failures = StreamController<Object>.broadcast();

  /// Firestore 묶음 쓰기의 한도는 500건이다.
  static const _batchSize = 400;

  CollectionReference<Map<String, dynamic>> get _col => _db.collection('todos');
  Query<Map<String, dynamic>> get _mine => _col.where('uid', isEqualTo: uid);

  static Todo _read(DocumentSnapshot<Map<String, dynamic>> d) =>
      Todo.fromMap(d.id, d.data() ?? const {});

  @override
  Stream<List<Todo>> watch() =>
      _mine.snapshots().map((s) => s.docs.map(_read).toList());

  @override
  Stream<Object> get failures => _failures.stream;

  @override
  String newId() => _col.doc().id;

  Map<String, dynamic> _document(Todo t) => {
        ...t.toFields(),
        'uid': uid,
        'createdAt': t.createdAt == null
            ? FieldValue.serverTimestamp()
            : Timestamp.fromDate(t.createdAt!),
        'completedAt':
            t.completedAt == null ? null : Timestamp.fromDate(t.completedAt!),
      };

  /// Firestore의 쓰기 Future는 **서버가 받은 뒤에야** 끝난다. 오프라인에서 기다리면 화면이 멈추므로
  /// 로컬 캐시 반영만 믿고 돌아가고, 거절되면 [failures]로 흘린다.
  void _send(Future<void> write) {
    unawaited(write.catchError((Object e, StackTrace s) {
      dev.log('Firestore write rejected', error: e, stackTrace: s);
      if (!_failures.isClosed) _failures.add(e);
    }));
  }

  @override
  void put(Todo todo) => _send(_col.doc(todo.id).set(_document(todo)));

  @override
  void delete(String id) => _send(_col.doc(id).delete());

  @override
  Future<void> importAll(List<Todo> todos) async {
    for (var i = 0; i < todos.length; i += _batchSize) {
      final batch = _db.batch();
      for (final t in todos.skip(i).take(_batchSize)) {
        // 원래 id를 문서 이름으로 써서, 도중에 끊긴 뒤 다시 옮겨도 겹치지 않는다.
        batch.set(_col.doc(t.id), _document(t));
      }
      await batch.commit().timeout(const Duration(seconds: 30));
    }
  }

  @override
  Future<List<Todo>> snapshot() async => (await _mine.get()).docs.map(_read).toList();

  /// 이 계정의 할 일을 모두 지운다. 서버에서 지워진 뒤에 끝난다.
  Future<void> deleteEverything() async {
    final docs = (await _mine.get(const GetOptions(source: Source.server))).docs;
    for (var i = 0; i < docs.length; i += _batchSize) {
      final batch = _db.batch();
      for (final d in docs.skip(i).take(_batchSize)) {
        batch.delete(d.reference);
      }
      await batch.commit().timeout(const Duration(seconds: 30));
    }
  }

  @override
  void dispose() => unawaited(_failures.close());
}

// ─────────────────────────── 기기 ───────────────────────────

class LocalTodosRepository implements TodosRepository {
  LocalTodosRepository(this._prefs) {
    _items = _load();
  }

  /// 1.x 때부터 쓰던 자리. 바꾸면 기존 사용자의 할 일이 사라진다.
  static const storageKey = 'todos.local.v1';

  /// 읽지 못한 원본을 옮겨 두는 자리.
  static const damagedKey = 'todos.local.v1.damaged';

  final SharedPreferences _prefs;
  final _changes = StreamController<List<Todo>>.broadcast();
  final _failures = StreamController<Object>.broadcast();
  late List<Todo> _items;
  Future<void>? _writing;
  bool _dirty = false;
  int _seq = 0;

  List<Todo> _load() {
    final raw = _prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    final result = <Todo>[];
    var damaged = false;
    try {
      for (final j in jsonDecode(raw) as List<dynamic>) {
        final todo = j is Map<String, dynamic> ? Todo.fromJson(j) : null;
        if (todo == null || todo.id.isEmpty) {
          damaged = true;
        } else {
          result.add(todo);
        }
      }
    } catch (e, s) {
      damaged = true;
      dev.log('Local todos unreadable', error: e, stackTrace: s);
    }
    // 다음 저장이 원본을 덮어쓰기 전에 그대로 남겨 둔다.
    if (damaged) unawaited(_prefs.setString(damagedKey, raw));
    return result;
  }

  void _commit() {
    if (!_changes.isClosed) _changes.add(List.unmodifiable(_items));
    _dirty = true;
    _writing ??= _drain();
  }

  /// 쓰는 중에 또 바뀌면 마지막 상태로 한 번만 더 쓴다.
  Future<void> _drain() async {
    try {
      while (_dirty) {
        _dirty = false;
        final ok = await _prefs.setString(
          storageKey,
          jsonEncode([for (final t in _items) t.toJson()]),
        );
        if (!ok) throw StateError('SharedPreferences write failed');
      }
    } catch (e, s) {
      dev.log('Local todos write failed', error: e, stackTrace: s);
      if (!_failures.isClosed) _failures.add(e);
    } finally {
      _writing = null;
    }
  }

  /// 지금까지의 변경이 디스크로 넘어갈 때까지 기다린다.
  Future<void> flush() async => _writing;

  @override
  Stream<List<Todo>> watch() => Stream.multi((c) {
        // 지금 목록을 주는 순간부터 듣는다. 사이에 끼어든 변경을 놓치지 않는다.
        c.add(List.unmodifiable(_items));
        final sub = _changes.stream.listen(c.add, onDone: c.close);
        c.onCancel = sub.cancel;
      });

  @override
  Stream<Object> get failures => _failures.stream;

  @override
  String newId() => 'local-${DateTime.now().microsecondsSinceEpoch}-${++_seq}';

  @override
  void put(Todo todo) {
    final i = _items.indexWhere((t) => t.id == todo.id);
    _items = [..._items];
    if (i < 0) {
      _items.add(todo);
    } else {
      _items[i] = todo;
    }
    _commit();
  }

  @override
  void delete(String id) {
    _items = _items.where((t) => t.id != id).toList();
    _commit();
  }

  @override
  Future<void> importAll(List<Todo> todos) async {
    final incoming = {for (final t in todos) t.id};
    _items = [..._items.where((t) => !incoming.contains(t.id)), ...todos];
    _commit();
    await flush();
  }

  @override
  Future<List<Todo>> snapshot() async => List.unmodifiable(_items);

  Future<void> clear() async {
    _items = [];
    _commit();
    await flush();
  }

  @override
  void dispose() {
    unawaited(_changes.close());
    unawaited(_failures.close());
  }
}
