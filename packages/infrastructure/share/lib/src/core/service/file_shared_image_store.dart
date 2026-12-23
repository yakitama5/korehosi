import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:packages_core/util.dart';
import 'package:packages_domain/share.dart';
import 'package:path_provider/path_provider.dart';

/// 受信IDとして使える名前。パスを組み立てる前に確認する。
final RegExp _safeName = RegExp(r'^[A-Za-z0-9-]{1,64}$');

const _extensions = {
  'image/jpeg': 'jpg',
  'image/png': 'png',
  'image/gif': 'gif',
  'image/webp': 'webp',
};

/// 復号するとメモリを使い切るため、受け付けない画素数
const int maxSharedImagePixels = 64 * 1000 * 1000;

/// 再エンコードを待つ時間
const Duration _encodeTimeout = Duration(seconds: 20);

/// 取り込みの試行の記録を残す期間。受信の保持期間(24時間)より長くする。
const Duration _attemptLifetime = Duration(hours: 48);

/// 共有された画像を、受信ごとのフォルダに保存する
///
/// cacheはOSに消されるため、Application Supportに置く。
class FileSharedImageStore implements SharedImageStore {
  FileSharedImageStore({
    Future<Directory> Function()? supportDirectory,
    Future<Uint8List> Function(Uint8List bytes, String mimeType)? encode,
  }) : _supportDirectory = supportDirectory ?? getApplicationSupportDirectory,
       _encode = encode ?? _compress;

  final Future<Directory> Function() _supportDirectory;
  final Future<Uint8List> Function(Uint8List bytes, String mimeType) _encode;
  Directory? _root;

  Future<Directory> _resolveRoot() async => _root ??= Directory(
    '${(await _supportDirectory()).path}/incoming_shares',
  );

  @override
  Future<SharedImageImport> import(
    IncomingShareId id,
    String sourcePath,
  ) async {
    const unreadable = SharedImageRejected(SharedImageFailure.unreadable);
    const unsupported = SharedImageRejected(SharedImageFailure.unsupported);
    const tooLarge = SharedImageRejected(SharedImageFailure.tooLarge);
    if (!_safeName.hasMatch(id.value)) {
      return unreadable;
    }
    File? attempt;
    try {
      // 変換中にプロセスが落ちた画像を、次の起動でくり返さない。
      // 落ちた場合は記録が残る。
      final marker = File('${(await _resolveAttempts()).path}/${id.value}');
      if (marker.existsSync()) {
        return unreadable;
      }
      await marker.create(recursive: true);
      attempt = marker;

      final source = File(sourcePath);
      if (await source.length() >= maxSharedImageBytes) {
        return tooLarge;
      }
      var bytes = await source.readAsBytes();
      var mimeType = imageMimeTypeOf(bytes);
      final isHeic = mimeType == 'image/heic';
      if (!isHeic) {
        if (mimeType == null || !_extensions.containsKey(mimeType)) {
          return unsupported;
        }
        final failure = await _inspect(bytes);
        if (failure != null) {
          return SharedImageRejected(failure);
        }
      }
      // 位置情報などのEXIFを残さないため、向きを反映して作り直す。
      // HEICは他の端末で表示できるJPEGにする。GIFは動きを保つためそのまま。
      if (mimeType != 'image/gif') {
        try {
          bytes = await _encode(
            bytes,
            isHeic ? 'image/jpeg' : mimeType!,
          ).timeout(_encodeTimeout);
        } on Object {
          return unsupported;
        }
        if (bytes.length >= maxSharedImageBytes) {
          return tooLarge;
        }
        mimeType = imageMimeTypeOf(bytes);
      }
      final extension = _extensions[mimeType];
      if (mimeType == null || extension == null) {
        return unsupported;
      }
      if (isHeic) {
        final failure = await _inspect(bytes);
        if (failure != null) {
          return SharedImageRejected(failure);
        }
      }

      final fileName = 'image.$extension';
      final directory = Directory('${(await _resolveRoot()).path}/${id.value}');
      await directory.create(recursive: true);
      await File('${directory.path}/$fileName').writeAsBytes(bytes);
      return SharedImageImported(
        SharedImage(fileName: fileName, mimeType: mimeType),
      );
    } on Object catch (e) {
      // 例外の内容にはファイル名が含まれ得る
      logger.w('Shared image import failed: ${e.runtimeType}');
      return unreadable;
    } finally {
      try {
        await attempt?.delete();
      } on FileSystemException {
        // 残った記録は[retain]で期限後に消える
      }
    }
  }

  @override
  String? pathOf(IncomingShareId id, SharedImage image) {
    final root = _root;
    if (root == null ||
        !_safeName.hasMatch(id.value) ||
        image.fileName.contains('/')) {
      return null;
    }
    final file = File('${root.path}/${id.value}/${image.fileName}');
    return file.existsSync() ? file.path : null;
  }

  Future<Directory> _resolveAttempts() async =>
      Directory('${(await _resolveRoot()).path}_attempts');

  Future<void> _pruneAttempts() async {
    final attempts = await _resolveAttempts();
    if (!attempts.existsSync()) {
      return;
    }
    final limit = DateTime.now().subtract(_attemptLifetime);
    await for (final entity in attempts.list()) {
      if (entity.statSync().modified.isBefore(limit)) {
        await entity.delete(recursive: true);
      }
    }
  }

  @override
  Future<void> retain(Set<IncomingShareId> ids) async {
    await _pruneAttempts();
    final root = await _resolveRoot();
    if (!root.existsSync()) {
      return;
    }
    final names = {for (final id in ids) id.value};
    await for (final entity in root.list()) {
      final name = entity.uri.pathSegments.lastWhere((e) => e.isNotEmpty);
      if (!names.contains(name)) {
        await entity.delete(recursive: true);
      }
    }
  }

  /// 画素数を確かめ、小さい大きさで復号して画像として読めるかを確認する
  Future<SharedImageFailure?> _inspect(Uint8List bytes) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      try {
        if (descriptor.width * descriptor.height > maxSharedImagePixels) {
          return SharedImageFailure.tooLarge;
        }
        final codec = await descriptor.instantiateCodec(targetWidth: 64);
        final frame = await codec.getNextFrame();
        frame.image.dispose();
        codec.dispose();
        return null;
      } finally {
        descriptor.dispose();
        buffer.dispose();
      }
    } on Object {
      return SharedImageFailure.unreadable;
    }
  }

  /// 短辺が4096を超える場合だけ縮小する
  static Future<Uint8List> _compress(Uint8List bytes, String mimeType) =>
      FlutterImageCompress.compressWithList(
        bytes,
        minWidth: 4096,
        minHeight: 4096,
        quality: 90,
        format: switch (mimeType) {
          'image/png' => CompressFormat.png,
          'image/webp' => CompressFormat.webp,
          _ => CompressFormat.jpeg,
        },
        // ignore: avoid_redundant_argument_values
        keepExif: false,
      );
}
