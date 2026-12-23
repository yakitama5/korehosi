import 'dart:convert';
import 'dart:typed_data';

import 'package:crop_your_image/crop_your_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:packages_designsystem/src/components/src/image_crop_page.dart';

void main() {
  test('crops an upright image without location metadata', () {
    final source = img.Image(width: 40, height: 20)
      ..exif.imageIfd.orientation = 6
      ..exif.imageIfd['Make'] = 'SECRET'
      ..exif.gpsIfd[0x0001] = img.IfdValueAscii('N');
    final bytes = img.encodeJpg(source);
    expect(img.decodeJpg(bytes)!.exif.gpsIfd.isEmpty, isFalse);

    final detail = parseImageWithoutMetadata(
      bytes,
      inputFormat: ImageFormat.jpeg,
    );
    final cropped = defaultImageCropper.rectCropper(
      detail.image as img.Image,
      topLeft: Offset.zero,
      size: Size(detail.width, detail.height),
      outputFormat: ImageFormat.jpeg,
    );

    final result = img.decodeJpg(cropped)!;
    expect((result.width, result.height), (20, 40));
    expect(result.exif.isEmpty, isTrue);
  });

  testWidgets('shows an interactive crop editor and save action', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(home: ImageCropPage(image: _onePixelPng)),
    );
    await tester.pump();

    expect(find.byType(Crop), findsOneWidget);
    expect(find.text('保存'), findsOneWidget);

    final crop = tester.widget<Crop>(find.byType(Crop));
    expect(crop.interactive, isTrue);
  });
}

final _onePixelPng = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwC'
    'AAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=',
  ),
);
