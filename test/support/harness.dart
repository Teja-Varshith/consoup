import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:indian_constitution/articles/model/article_progress.dart';
import 'package:indian_constitution/library/model/library_ref.dart';
import 'package:indian_constitution/providers.dart';
import 'package:indian_constitution/shared/analytics.dart';
import 'package:indian_constitution/shared/app_theme.dart';

/// Stands in for Firebase Analytics, which cannot be constructed in a test.
class FakeAnalytics extends Fake implements Analytics {
  @override
  Future<void> articleOpened(String number) async {}
  @override
  Future<void> sectionOpened(String section) async {}
  @override
  Future<void> bookmarked(LibraryRef item) async {}
  @override
  Future<void> markedRead(LibraryRef item) async {}
  @override
  Future<void> quizFinished(String mode, int score, int total) async {}
}

Future<void> loadFonts() async {
  Future<ByteData> file(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  for (final (family, files) in [
    ('Lora', ['Regular', 'Italic', 'SemiBold', 'Bold']),
    ('Inter', ['Regular', 'Medium', 'SemiBold', 'Bold']),
  ]) {
    final loader = FontLoader(family);
    for (final f in files) {
      loader.addFont(file('assets/fonts/$family-$f.ttf'));
    }
    await loader.load();
  }
  for (final (family, asset) in [
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
    (
      'packages/iconsax_flutter/FlutterIconsax',
      'packages/iconsax_flutter/fonts/FlutterIconsax.ttf',
    ),
  ]) {
    try {
      await (FontLoader(family)..addFont(rootBundle.load(asset))).load();
    } catch (_) {}
  }
}

List<Override> get baseOverrides => [
  analyticsProvider.overrideWithValue(FakeAnalytics()),
  currentUserProvider.overrideWithValue(null),
  homeBannersStreamProvider.overrideWith((ref) => Stream.value(const [])),
  articleProgressProvider.overrideWithValue(
    const ArticleProgress(
      bookmarked: {'21A', '19', 'amendment:86', 'schedule:7'},
      read: {'14', '15'},
    ),
  ),
];

/// Pumps [child] on a phone-sized surface, with real assets and fonts.
Future<void> pumpScreen(
  WidgetTester tester,
  Widget child, {
  List<Override> overrides = const [],
  double width = 390,
  double height = 844,
}) async {
  // Assets cached by an earlier test never finish loading in this one.
  rootBundle.clear();
  tester.view.physicalSize = Size(width, height) * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  final router = GoRouter(
    routes: [GoRoute(path: '/', builder: (_, _) => child)],
    errorBuilder: (_, state) => Scaffold(body: Text('route:${state.uri}')),
  );
  await tester.pumpWidget(
    RepaintBoundary(
      child: ProviderScope(
        overrides: [...baseOverrides, ...overrides],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          routerConfig: router,
        ),
      ),
    ),
  );
  await settle(tester);
}

/// Bundled JSON loads on real async, which a test's fake clock never runs.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// Writes what is on screen to `$SHOTS/name.png`; does nothing without SHOTS.
Future<void> shot(WidgetTester tester, String name) async {
  final dir = Platform.environment['SHOTS'];
  if (dir == null) return;
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byType(RepaintBoundary).first,
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 1.6);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    await File('$dir/$name.png').writeAsBytes(data!.buffer.asUint8List());
    image.dispose();
  });
}
