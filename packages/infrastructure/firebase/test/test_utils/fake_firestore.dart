// SDKの型を差し替えて、クエリの条件を実際のデータで評価する
// ignore_for_file: subtype_of_sealed_class, avoid_implementing_value_types

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// 保存した内容をメモリに持つFirestore
///
/// 変換 (`withConverter`) は本番の処理を通す。リポジトリのテストで使う
/// 条件・並び順・集計だけに対応する。
class FakeFirestore extends Fake implements FirebaseFirestore {
  /// コレクションのパスごとの、IDと内容
  final collections = <String, Map<String, Map<String, dynamic>>>{};

  /// クエリで読んだコレクションのパスと、読み込み元
  final queryReads = <(String, Source?)>[];

  /// クエリで読んだコレクションのパスと、件数
  final readCounts = <(String, int)>[];

  /// 件数を数えたコレクションのパス
  final counts = <String>[];

  /// 文書の `update` の直前に呼ぶ。他の端末の書き込みを再現する
  void Function()? beforeUpdate;

  /// `FieldValue.serverTimestamp` として保存する日時
  DateTime serverTime = DateTime(2026);

  _Raw _resolve(_Raw data) => {
    for (final MapEntry(:key, :value) in data.entries)
      key: value is FieldValue ? Timestamp.fromDate(serverTime) : value,
  };

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      _Collection(this, collectionPath, _raw, (value) => value);
}

typedef _Raw = Map<String, dynamic>;
typedef _Entry = MapEntry<String, _Raw>;

_Raw _raw(_Entry entry) => entry.value;

class _Collection<T> extends _Query<T> implements CollectionReference<T> {
  _Collection(super.database, super.path, super.read, this.write);

  final _Raw Function(T value) write;

  @override
  DocumentReference<T> doc([String? path]) =>
      _Document(this, path ?? 'generated');

  @override
  CollectionReference<R> withConverter<R extends Object?>({
    required FromFirestore<R> fromFirestore,
    required ToFirestore<R> toFirestore,
  }) => _Collection(
    database,
    path,
    (entry) => fromFirestore(_Snapshot(entry.key, entry, _raw), null),
    (value) => toFirestore(value, null),
  );
}

class _Document<T> extends Fake implements DocumentReference<T> {
  _Document(this.parent, this.id);

  @override
  final _Collection<T> parent;

  @override
  final String id;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) =>
      parent.database.collection('${parent.path}/$id/$collectionPath');

  @override
  Future<DocumentSnapshot<T>> get([GetOptions? options]) async {
    final data = parent.documents[id];
    return _Snapshot(id, data == null ? null : MapEntry(id, data), parent.read);
  }

  @override
  Future<void> set(T data, [SetOptions? options]) async {
    parent.database.collections.putIfAbsent(parent.path, () => {})[id] = parent
        .database
        ._resolve(parent.write(data));
  }

  /// 指定した先頭の項目だけを差し替える。文書がなければ失敗する
  @override
  Future<void> update(Map<Object, Object?> data) async {
    parent.database.beforeUpdate?.call();
    final current = parent.documents[id];
    if (current == null) {
      throw FirebaseException(plugin: 'cloud_firestore', code: 'not-found');
    }
    parent.documents[id] = {
      ...current,
      ...parent.database._resolve(data.cast<String, dynamic>()),
    };
  }
}

class _Query<T> extends Fake implements Query<T> {
  _Query(
    this.database,
    this.path,
    this.read, [
    this.filters = const [],
    this.orders = const [],
    this.maxCount,
    this.after,
  ]);

  final FakeFirestore database;
  final String path;
  final T Function(_Entry entry) read;
  final List<Map<String, Object?>> filters;
  final List<(String, bool)> orders;
  final int? maxCount;
  final _Entry? after;

  Map<String, _Raw> get documents => database.collections[path] ?? {};

  List<_Entry> get _matched {
    final entries = [
      for (final entry in documents.entries)
        if (filters.every((filter) => _matches(entry, filter))) entry,
    ]..sort(_order);
    final rest = after == null
        ? entries
        : entries.where((entry) => _order(entry, after!) > 0).toList();
    return rest.take(maxCount ?? rest.length).toList();
  }

  /// 同じ値は、最後の並び順と同じ向きのIDの順
  int _order(_Entry left, _Entry right) {
    for (final (field, descending) in orders) {
      final result = _compare(left.value[field], right.value[field]);
      if (result != 0) {
        return descending ? -result : result;
      }
    }
    final result = left.key.compareTo(right.key);
    return (orders.lastOrNull?.$2 ?? false) ? -result : result;
  }

  @override
  Query<T> where(
    Object field, {
    Object? isEqualTo,
    Object? isNotEqualTo,
    Object? isLessThan,
    Object? isLessThanOrEqualTo,
    Object? isGreaterThan,
    Object? isGreaterThanOrEqualTo,
    Object? arrayContains,
    Iterable<Object?>? arrayContainsAny,
    Iterable<Object?>? whereIn,
    Iterable<Object?>? whereNotIn,
    bool? isNull,
  }) {
    final filter = field is Filter
        ? field
        : Filter(
            field,
            isEqualTo: isEqualTo,
            isNotEqualTo: isNotEqualTo,
            isLessThan: isLessThan,
            isLessThanOrEqualTo: isLessThanOrEqualTo,
            isGreaterThan: isGreaterThan,
            isGreaterThanOrEqualTo: isGreaterThanOrEqualTo,
            arrayContains: arrayContains,
            arrayContainsAny: arrayContainsAny,
            whereIn: whereIn,
            whereNotIn: whereNotIn,
            isNull: isNull,
          );
    return _Query(
      database,
      path,
      read,
      [...filters, filter.toJson()],
      orders,
      maxCount,
      after,
    );
  }

  @override
  Query<T> orderBy(Object field, {bool descending = false}) => _Query(
    database,
    path,
    read,
    filters,
    [...orders, (field as String, descending)],
    maxCount,
    after,
  );

  @override
  Query<T> limit(int limit) =>
      _Query(database, path, read, filters, orders, limit, after);

  @override
  Query<T> startAfterDocument(DocumentSnapshot documentSnapshot) {
    final id = documentSnapshot.id;
    return _Query(
      database,
      path,
      read,
      filters,
      orders,
      maxCount,
      MapEntry(id, documents[id]!),
    );
  }

  @override
  Future<QuerySnapshot<T>> get([GetOptions? options]) async {
    database.queryReads.add((path, options?.source));
    final matched = _matched;
    database.readCounts.add((path, matched.length));
    return _QuerySnapshot([
      for (final entry in matched) _Snapshot(entry.key, entry, read),
    ]);
  }

  @override
  AggregateQuery count() {
    database.counts.add(path);
    return _Aggregate(_matched);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      invocation.memberName == #aggregate
      ? _Aggregate(_matched)
      : super.noSuchMethod(invocation);
}

bool _matches(_Entry entry, Map<String, Object?> filter) {
  final op = filter['op'];
  if (filter['queries'] case final List<Object?> queries) {
    bool matches(Object? query) =>
        _matches(entry, query! as Map<String, Object?>);
    return op == 'AND' ? queries.every(matches) : queries.any(matches);
  }

  final field = filter['fieldPath'];
  final expected = filter['value'];
  // 項目がないドキュメントは、どの条件にも一致しない
  if (field is FieldPath && !entry.value.containsKey(field.components.single)) {
    return false;
  }
  final actual = field is FieldPath
      ? entry.value[field.components.single]
      : entry.key;
  return switch (op) {
    '==' => actual == expected,
    '!=' => actual != null && actual != expected,
    'in' => _whereIn(expected! as Iterable<Object?>, actual),
    '>=' => actual != null && _compare(actual, expected) >= 0,
    '<=' => actual != null && _compare(actual, expected) <= 0,
    _ => throw UnsupportedError('$op'),
  };
}

/// Firestoreと同じく、`in` の値は30件まで
bool _whereIn(Iterable<Object?> values, Object? actual) => values.length > 30
    ? throw UnsupportedError('in: ${values.length}')
    : values.contains(actual);

int _compare(Object? left, Object? right) =>
    (left! as Comparable<Object?>).compareTo(right);

class _Aggregate extends Fake implements AggregateQuery {
  _Aggregate(this.entries);

  final List<_Entry> entries;

  @override
  Future<AggregateQuerySnapshot> get({
    AggregateSource source = AggregateSource.server,
  }) async => _AggregateSnapshot(entries);
}

class _AggregateSnapshot extends Fake implements AggregateQuerySnapshot {
  _AggregateSnapshot(this.entries);

  final List<_Entry> entries;

  @override
  int get count => entries.length;

  @override
  double getSum(String field) => entries.fold(
    0,
    (total, entry) => total + ((entry.value[field] as num?) ?? 0),
  );
}

class _QuerySnapshot<T> extends Fake implements QuerySnapshot<T> {
  _QuerySnapshot(this.docs);

  @override
  final List<QueryDocumentSnapshot<T>> docs;
}

class _Snapshot<T> extends Fake implements QueryDocumentSnapshot<T> {
  _Snapshot(this.id, this._entry, this._read);

  @override
  final String id;
  final _Entry? _entry;
  final T Function(_Entry entry) _read;

  @override
  bool get exists => _entry != null;

  @override
  T data() => _entry == null ? null as T : _read(_entry);
}
