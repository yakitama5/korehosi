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

/// 共有された画像を、受信ごとのフォルダに保存する
///
/// cacheはOSに消されるため、Application Supportに置く。
class FileSharedImageStore implements SharedImageStore {
  FileSharedImageStore({
    Future<Directory> Function()? supportDirectory,
    Future<Uint8List> Function(Uint8List bytes)? toJpeg,
  }) : _supportDirectory = supportDirectory ?? getApplicationSupportDirectory,
       _toJpeg = toJpeg ?? _compressToJpeg;

  final Future<Directory> Function() _supportDirectory;
  final Future<Uint8List> Function(Uint8List bytes) _toJpeg;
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
    try {
      final source = File(sourcePath);
      if (await source.length() >= maxSharedImageBytes) {
        return tooLarge;
      }
      var bytes = await source.readAsBytes();
      var mimeType = imageMimeTypeOf(bytes);
      if (mimeType == 'image/heic') {
        // 他の端末で表示できるようにJPEGへ変換する
        try {
          bytes = await _toJpeg(bytes);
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
      if (!await _decodes(bytes)) {
        return unreadable;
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

  @override
  Future<void> retain(Set<IncomingShareId> ids) async {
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

  /// 小さい大きさで復号して、画像として読めるかを確認する
  Future<bool> _decodes(Uint8List bytes) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
      final descriptor = await ui.ImageDescriptor.encoded(buffer);
      final codec = await descriptor.instantiateCodec(targetWidth: 64);
      final frame = await codec.getNextFrame();
      frame.image.dispose();
      codec.dispose();
      descriptor.dispose();
      buffer.dispose();
      return true;
    } on Object {
      return false;
    }
  }

  static Future<Uint8List> _compressToJpeg(Uint8List bytes) =>
      FlutterImageCompress.compressWithList(bytes, quality: 90);
}
