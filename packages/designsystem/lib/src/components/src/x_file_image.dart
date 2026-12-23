import 'dart:io' as io;

import 'package:cross_file/cross_file.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';

class XFileImage extends HookConsumerWidget {
  const XFileImage({super.key, required this.xFile});

  final XFile xFile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 切り抜き後の画像はメモリ上にだけあり、pathを持たない
    final bytes = useMemoized(
      () => xFile.path.isEmpty ? xFile.readAsBytes() : null,
      [xFile],
    );
    final data = useFuture(bytes).data;
    if (bytes != null) {
      return data == null ? const SizedBox.shrink() : Image.memory(data);
    }

    if (kIsWeb) {
      // Web
      return Image.network(xFile.path);
    } else {
      // Desktop, Mobile
      final file = io.File(xFile.path);
      return Image.file(file);
    }
  }
}
