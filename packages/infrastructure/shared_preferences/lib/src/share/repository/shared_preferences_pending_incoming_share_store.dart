import 'dart:async';
import 'dart:convert';

import 'package:infrastructure_shared_preferences/common.dart';
import 'package:infrastructure_shared_preferences/src/common/enum/preferences.dart';
import 'package:packages_domain/share.dart';
import 'package:riverpod/riverpod.dart';

/// 保存形式の版
const _version = 1;

/// `shared_preference`パッケージを利用した受信の状態の保存
///
/// 1つのキーに丸ごと書く。
class SharedPreferencesPendingIncomingShareStore
    implements PendingIncomingShareStore {
  const SharedPreferencesPendingIncomingShareStore(this.ref);

  final Ref ref;

  String get _key => Preferences.incomingShare.key;

  @override
  IncomingShareState read() {
    final preferences = ref.read(sharedPreferencesProvider);
    try {
      final value = preferences.getString(_key);
      if (value == null) {
        return const IncomingShareState();
      }
      return _decode(jsonDecode(value) as Map<String, Object?>);
    } on Object {
      // 壊れた内容や未知の版は使わずに消す。内容は記録しない
      unawaited(preferences.remove(_key));
      return const IncomingShareState();
    }
  }

  @override
  Future<void> write(IncomingShareState state) async {
    final preferences = ref.read(sharedPreferencesProvider);
    final saved = state == const IncomingShareState()
        ? await preferences.remove(_key)
        : await preferences.setString(_key, jsonEncode(_encode(state)));
    if (!saved) {
      throw StateError('Failed to save the incoming share');
    }
  }

  Map<String, Object?> _encode(IncomingShareState state) => {
    'v': _version,
    'pending': _encodeShare(state.pending),
    'draft': _encodeShare(state.draft),
    'handled': {
      for (final MapEntry(:key, :value) in state.handled.entries)
        key.value: value.millisecondsSinceEpoch,
    },
  };

  IncomingShareState _decode(Map<String, Object?> json) {
    if (json['v'] != _version) {
      throw const FormatException('Unknown version');
    }
    return IncomingShareState(
      pending: _decodeShare(json['pending']),
      draft: _decodeShare(json['draft']),
      handled: {
        for (final MapEntry(:key, :value)
            in (json['handled']! as Map<String, Object?>).entries)
          IncomingShareId(key): _decodeTime(value),
      },
    );
  }

  Map<String, Object?>? _encodeShare(IncomingShare? share) => share == null
      ? null
      : {
          'id': share.id.value,
          'receivedAt': share.receivedAt.millisecondsSinceEpoch,
          'source': share.source.wireName,
          'url': share.url.toString(),
        };

  IncomingShare? _decodeShare(Object? value) {
    if (value == null) {
      return null;
    }
    final json = value as Map<String, Object?>;
    return IncomingShare(
      id: IncomingShareId(json['id']! as String),
      receivedAt: _decodeTime(json['receivedAt']),
      source: IncomingShareSource.byWireName(json['source'])!,
      url: Uri.parse(json['url']! as String),
    );
  }

  DateTime _decodeTime(Object? value) =>
      DateTime.fromMillisecondsSinceEpoch(value! as int);
}
