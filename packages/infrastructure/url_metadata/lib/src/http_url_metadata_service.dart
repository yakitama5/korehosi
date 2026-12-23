import 'dart:async';
import 'dart:io' show SocketException;
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:packages_domain/item.dart';

import 'html_decoder.dart';
import 'metadata_parse_io.dart'
    if (dart.library.js_interop) 'metadata_parse_web.dart';
import 'url_guard.dart';

/// リダイレクト先の取得を含めた打ち切り時間
const Duration urlMetadataTimeout = Duration(seconds: 10);

/// 本文はここまでを読んで解析する
const int urlMetadataMaxBytes = 1024 * 1024;

/// たどるリダイレクトの上限
const int urlMetadataMaxRedirects = 5;

const Set<int> _redirects = {301, 302, 303, 307, 308};
const Set<String> _htmlTypes = {'text/html', 'application/xhtml+xml'};

/// 端末から商品ページを読み取る
///
/// Cookieや利用者・アプリを識別する値は送らない。
/// Webはリダイレクトを手動でたどれず、CORSの制限もあるため失敗になる。
class HttpUrlMetadataService implements UrlMetadataService {
  HttpUrlMetadataService({
    http.Client? client,
    this.timeout = urlMetadataTimeout,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  void close() => _client.close();

  @override
  Future<UrlMetadataResult> fetch(
    Uri url, {
    Future<void>? abortTrigger,
  }) async {
    final abort = Completer<void>();
    var timedOut = false;
    void cancel() {
      if (!abort.isCompleted) {
        abort.complete();
      }
    }

    final timer = Timer(timeout, () {
      timedOut = true;
      cancel();
    });
    unawaited(abortTrigger?.whenComplete(cancel));

    try {
      // 中断に応じない通信でも、時間内に結果を返す
      return await Future.any([
        _fetch(url, abort.future),
        abort.future.then(
          (_) => UrlMetadataError(
            timedOut ? UrlMetadataFailure.timeout : UrlMetadataFailure.failed,
          ),
        ),
      ]);
    } finally {
      timer.cancel();
    }
  }

  Future<UrlMetadataResult> _fetch(Uri url, Future<void> abort) async {
    const failed = UrlMetadataError(UrlMetadataFailure.failed);
    var aborted = false;
    unawaited(abort.then((_) => aborted = true));
    try {
      var target = url.removeFragment();
      for (var redirects = 0; ; redirects++) {
        if (!isFetchableUrl(target) || aborted) {
          return failed;
        }
        final request =
            http.AbortableRequest('GET', target, abortTrigger: abort)
              ..followRedirects = false
              ..headers['Accept'] =
                  'text/html,application/xhtml+xml,image/*;q=0.5';
        final response = await _client.send(request);

        if (_redirects.contains(response.statusCode)) {
          _discard(response);
          final location = response.headers['location'];
          if (location == null || redirects >= urlMetadataMaxRedirects) {
            return failed;
          }
          target = target.resolve(location).removeFragment();
          continue;
        }
        return await _read(response, target, abort);
      }
    } on SocketException {
      return const UrlMetadataError(UrlMetadataFailure.offline);
    } on Object {
      // 例外の内容にはURLが含まれるため、残さない
      return failed;
    }
  }

  Future<UrlMetadataResult> _read(
    http.StreamedResponse response,
    Uri url,
    Future<void> abort,
  ) async {
    if (response.statusCode != 200) {
      _discard(response);
      return const UrlMetadataError(UrlMetadataFailure.failed);
    }
    final contentType = response.headers['content-type'];
    final mimeType = contentType?.split(';').first.trim().toLowerCase();
    if (mimeType != null && mimeType.startsWith('image/')) {
      _discard(response);
      final imageUrl = url.toString();
      return imageUrl.length > 2048
          ? const UrlMetadataError(UrlMetadataFailure.unsupported)
          : UrlMetadataSuccess(UrlMetadata(imageUrl: imageUrl));
    }
    if (!_htmlTypes.contains(mimeType)) {
      _discard(response);
      return const UrlMetadataError(UrlMetadataFailure.unsupported);
    }

    final bytes = await _readBytes(response.stream, abort);
    final decoded = decodeHtml(bytes, contentType: contentType);
    return UrlMetadataSuccess(
      await parseUrlMetadataUntil(
        abort,
        decoded.text,
        baseUrl: url,
        reliableText: decoded.reliable,
      ),
    );
  }

  /// 上限か中断で受信をやめる
  Future<Uint8List> _readBytes(Stream<List<int>> stream, Future<void> abort) {
    final builder = BytesBuilder(copy: false);
    final result = Completer<Uint8List>();
    late final StreamSubscription<List<int>> subscription;
    void finish() {
      if (!result.isCompleted) {
        unawaited(subscription.cancel());
        result.complete(builder.takeBytes());
      }
    }

    subscription = stream.listen(
      (chunk) {
        final rest = urlMetadataMaxBytes - builder.length;
        builder.add(chunk.length > rest ? chunk.sublist(0, rest) : chunk);
        if (builder.length >= urlMetadataMaxBytes) {
          finish();
        }
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!result.isCompleted) {
          result.completeError(error, stackTrace);
        }
      },
      onDone: finish,
      cancelOnError: true,
    );
    unawaited(abort.then((_) => finish()));
    return result.future;
  }

  /// 読まない本文を閉じる
  void _discard(http.StreamedResponse response) => unawaited(
    response.stream.listen((_) {}, onError: (_) {}).cancel(),
  );
}
