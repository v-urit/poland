import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

/// Load the app's bundled typefaces, including the actual icon font, so the
/// rendered screenshots don't depend on the runner's Flutter install path.
Future<void> loadVisualFonts() async {
  const fonts = {
    'Vazirmatn': 'assets/fonts/vazirmatn.ttf',
    'PlusJakartaSans': 'assets/fonts/plus_jakarta_sans.ttf',
    'NotoSansArmenian': 'assets/fonts/noto_sans_armenian.ttf',
    'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
  };
  await Future.wait(fonts.entries.map((entry) {
    final loader = FontLoader(entry.key)..addFont(rootBundle.load(entry.value));
    return loader.load();
  }));
}

Future<void> captureVisual(WidgetTester tester, GlobalKey key, String path) async {
  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: 2.0);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    img.dispose();
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsBytes(bytes!.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
  });
}
