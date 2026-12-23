import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/share.dart';

/// native との受け渡しに使うchannel名
const incomingShareChannelName = 'korehosi/incoming_share';

/// 対応している受信の版と種別
const _version = 1;
const _textKind = 'text';

/// nativeの応答を待つ時間。後続の操作を止めないために打ち切る。
const Duration incomingShareTimeout = Duration(seconds: 5);

/// MethodChannel による受け口
///
/// Web と、native の受け口がないOSでは何も受け取らない。
class MethodChannelIncomingShareReceiver implements IncomingShareReceiver {
  MethodChannelIncomingShareReceiver({
    MethodChannel channel = const MethodChannel(incomingShareChannelName),
    bool isWeb = kIsWeb,
  }) : _channel = isWeb ? null : channel;

  final MethodChannel? _channel;

  late final _arrivals = StreamController<void>.broadcast(
    onListen: () => _channel?.setMethodCallHandler(_onCall),
    onCancel: () => _channel?.setMethodCallHandler(null),
  );

  @override
  Stream<void> get arrivals => _arrivals.stream;

  @override
  Future<List<RawIncomingShare>> fetchPending() async {
    final entries = await _invoke<List<Object?>>('getPending');
    final shares = <RawIncomingShare>[];
    for (final entry in entries ?? const <Object?>[]) {
      final share = _parse(entry);
      if (share != null) {
        shares.add(share);
        continue;
      }
      // 扱えない受信は、IDが分かれば消費して残さない
      if (entry case {'id': final String id}) {
        logger.w('Unsupported incoming share');
        await ack(IncomingShareId(id));
      }
    }
    return shares;
  }

  @override
  Future<void> ack(IncomingShareId id) =>
      _invoke<void>('ack', {'id': id.value});

  @override
  Future<void> clear() => _invoke<void>('clear');

  Future<void> _onCall(MethodCall call) async {
    if (call.method == 'onIncomingShare') {
      _arrivals.add(null);
    }
  }

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _channel
          ?.invokeMethod<T>(method, arguments)
          .timeout(incomingShareTimeout);
    } on MissingPluginException {
      return null;
    }
  }

  RawIncomingShare? _parse(Object? entry) {
    if (entry case {
      'v': _version,
      'kind': final String kind,
      'id': final String id,
      'receivedAt': final int receivedAt,
      'source': final String sourceName,
    } when kind == _textKind || kind == imageShareKind) {
      final source = IncomingShareSource.byWireName(sourceName);
      final text = entry['text'];
      final imagePath = entry['imagePath'];
      // テキストの受信は本文が必須。画像の本文は任意。
      if (source == null || (kind == _textKind && text is! String)) {
        return null;
      }
      return RawIncomingShare(
        v: _version,
        kind: kind,
        id: IncomingShareId(id),
        receivedAt: DateTime.fromMillisecondsSinceEpoch(receivedAt),
        source: source,
        text: text is String ? text : '',
        imagePath: imagePath is String ? imagePath : null,
        imageError: SharedImageFailure.byWireName(entry['imageError']),
      );
    }
    return null;
  }
}
