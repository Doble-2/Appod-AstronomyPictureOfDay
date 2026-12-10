import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nasa_apod/ui/exploration/v5_palettes.dart';

/// Shared font loader, precache helper, and headless PNG exporter for V5
/// exploration and validation test suites.
Future<void> loadV5CandidateFonts() async {
  final families = <String, List<String>>{
    'Geist': [
      'docs/v5/fonts/Geist-Regular.ttf',
      'docs/v5/fonts/Geist-Medium.ttf',
      'docs/v5/fonts/Geist-SemiBold.ttf',
      'docs/v5/fonts/Geist-Bold.ttf',
    ],
    'PlusJakartaSans': [
      'docs/v5/fonts/PlusJakartaSans-Regular.ttf',
      'docs/v5/fonts/PlusJakartaSans-Medium.ttf',
      'docs/v5/fonts/PlusJakartaSans-SemiBold.ttf',
      'docs/v5/fonts/PlusJakartaSans-Bold.ttf',
    ],
    'InstrumentSans': [
      'docs/v5/fonts/InstrumentSans-Regular.ttf',
      'docs/v5/fonts/InstrumentSans-Medium.ttf',
      'docs/v5/fonts/InstrumentSans-SemiBold.ttf',
      'docs/v5/fonts/InstrumentSans-Bold.ttf',
    ],
    'InterTight': [
      'docs/v5/fonts/InterTight-Regular.ttf',
      'docs/v5/fonts/InterTight-Medium.ttf',
      'docs/v5/fonts/InterTight-SemiBold.ttf',
      'docs/v5/fonts/InterTight-Bold.ttf',
    ],
    'DMSans': [
      'docs/v5/fonts/DMSans-Regular.ttf',
      'docs/v5/fonts/DMSans-Medium.ttf',
      'docs/v5/fonts/DMSans-SemiBold.ttf',
      'docs/v5/fonts/DMSans-Bold.ttf',
    ],
    'Manrope': [
      'assets/fonts/Manrope-Regular.ttf',
      'assets/fonts/Manrope-Medium.ttf',
      'assets/fonts/Manrope-SemiBold.ttf',
      'assets/fonts/Manrope-Bold.ttf',
    ],
    'SpaceGrotesk': [
      'assets/fonts/SpaceGrotesk_600SemiBold.ttf',
      'assets/fonts/SpaceGrotesk_700Bold.ttf',
    ],
    'JetBrainsMono': [
      'assets/fonts/JetBrainsMono-Regular.ttf',
      'assets/fonts/JetBrainsMono-Medium.ttf',
    ],
    'InstrumentSerif': [
      'assets/fonts/InstrumentSerif-Regular.ttf',
      'assets/fonts/InstrumentSerif-Italic.ttf',
    ],
  };

  for (final entry in families.entries) {
    final loader = FontLoader(entry.key);
    for (final path in entry.value) {
      final f = File(path);
      if (f.existsSync()) {
        final bytes = f.readAsBytesSync();
        loader.addFont(Future.value(ByteData.view(bytes.buffer)));
      }
    }
    await loader.load();
  }
}

Future<void> captureWidgetPng(
  WidgetTester tester, {
  required Size size,
  required Widget child,
  required String outPath,
  List<ImageProvider> precache = const [],
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = size;
  final key = GlobalKey();

  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.black,
        body: RepaintBoundary(key: key, child: child),
      ),
    ),
  );
  await tester.pump();

  if (precache.isNotEmpty) {
    await tester.runAsync(() async {
      final ctx = key.currentContext!;
      for (final img in precache) {
        await precacheImage(img, ctx);
      }
      await Future<void>.delayed(const Duration(milliseconds: 24));
    });
  }
  await tester.pump(const Duration(milliseconds: 50));

  await tester.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: 1.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    File(outPath)
      ..parent.createSync(recursive: true)
      ..writeAsBytesSync(data!.buffer.asUint8List());
  });
}

Future<({MemoryImage image, V5SpectralSample spectral})> loadMediaAndSample(
  String filePath, {
  bool isVideo = false,
}) async {
  final bytes = File(filePath).readAsBytesSync();
  final spectral = await V5SpectralEngine.analyzeBytes(bytes, isVideo: isVideo);
  return (image: MemoryImage(bytes), spectral: spectral);
}
