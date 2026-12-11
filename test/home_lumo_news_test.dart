import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/features/home/home_content.dart';
import 'package:lumo_lernen/features/news/lumo_news_issue.dart';
import 'package:lumo_lernen/features/news/lumo_news_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Use the Flutter-built bundle, without waiting on asynchronous engine
// asset-channel callbacks while the test clock pumps fake frames.
class _BuiltMagazineBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    if (!key.startsWith('assets/lumo_news/') && key != 'AssetManifest.bin') {
      return rootBundle.load(key);
    }
    final bytes = File('build/unit_test_assets/$key').readAsBytesSync();
    return ByteData.sublistView(bytes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final proofPath = Platform.environment['LUMO_NEWS_PROOF_PATH'];
  setUpAll(() async {
    if (proofPath == null) return;
    final nunito = FontLoader('Nunito')
      ..addFont(File('assets/fonts/Nunito-Regular.ttf')
          .readAsBytes()
          .then(ByteData.sublistView))
      ..addFont(File('assets/fonts/Nunito-Bold.ttf')
          .readAsBytes()
          .then(ByteData.sublistView));
    final material = FontLoader('MaterialIcons')
      ..addFont(File('build/unit_test_assets/fonts/MaterialIcons-Regular.otf')
          .readAsBytes()
          .then(ByteData.sublistView));
    await nunito.load();
    await material.load();
  });
  const proofKey = ValueKey('news-rendered-proof');
  Future<void> proof(WidgetTester tester, String name) async {
    final path = Platform.environment['LUMO_NEWS_PROOF_PATH'];
    if (path == null) return;
    final cover = find.byWidgetPredicate((widget) {
      if (widget is! Image) return false;
      final image = widget.image;
      final provider = image is ResizeImage ? image.imageProvider : image;
      return provider is AssetImage &&
          provider.assetName.endsWith('w001_p01.jpg');
    });
    expect(cover, findsWidgets);
    final el = cover.first.evaluate().first;
    final provider = (el.widget as Image).image;
    await tester.runAsync(() async {
      await precacheImage(provider, el);
    });
    await tester.pump();
    await tester.runAsync(() async {
      final node =
          tester.renderObject<RenderRepaintBoundary>(find.byKey(proofKey));
      final image = await node.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('Magazinansicht nicht gerendert');
      await File('$path/$name.png').writeAsBytes(bytes.buffer.asUint8List());
      image.dispose();
    });
  }

  for (final (width, scale) in [(320.0, 1.5), (690.0, 1.0)]) {
    testWidgets(
      'Hauptmenü, Archiv und Ausgabe 01 bei $width dp',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await tester.binding.setSurfaceSize(Size(width, 915));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final builtBundle = _BuiltMagazineBundle();
        final app = LumoAppState();
        addTearDown(app.dispose);
        await tester.pumpWidget(
          RepaintBoundary(
            key: proofKey,
            child: MaterialApp(
              theme: ThemeData(fontFamily: proofPath == null ? null : 'Nunito'),
              debugShowCheckedModeBanner: false,
              builder: (_, child) => MediaQuery(
                data: MediaQueryData(
                  size: Size(width, 915),
                  textScaler: TextScaler.linear(scale),
                  disableAnimations: true,
                ),
                child: DefaultAssetBundle(
                  bundle: builtBundle,
                  child: child!,
                ),
              ),
              home: Scaffold(
                body: HomeContent(
                  appState: app,
                  onSection: (_) {},
                  drawBackground: false,
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        final entry = find.byKey(const ValueKey('home-lumo-news'));
        await tester.scrollUntilVisible(
          entry,
          160,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(entry);
        await tester.pump();
        expect(entry.hitTestable(), findsOneWidget);
        expect(tester.getSize(entry).height, greaterThanOrEqualTo(48));
        await tester.tap(entry);
        await tester.pumpAndSettle();
        expect(find.text('Neueste Ausgabe'), findsOneWidget);
        expect(find.text('Woche 01'), findsOneWidget);
        expect(find.text('6. Dezember 2026 · 20 Seiten'), findsOneWidget);
        if (width == 690) await proof(tester, 'archiv');
        await tester.tap(find.byKey(const ValueKey('lumo-news-issue-1')));
        await tester.pumpAndSettle();
        expect(find.text('Seite 1 von 20'), findsOneWidget);
        if (width == 690) await proof(tester, 'heft');
        await tester.tap(find.byTooltip('Seite vergrößern'));
        await tester.pumpAndSettle();
        expect(find.byType(InteractiveViewer), findsOneWidget);
        await tester.pageBack();
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Nächste Seite'));
        await tester.pumpAndSettle();
        expect(find.text('Seite 2 von 20'), findsOneWidget);
        await tester.tap(find.byTooltip('Lesetext der Seite'));
        await tester.pumpAndSettle();
        expect(find.text('Seite 2 · Lesetext'), findsOneWidget);
        expect(find.byType(SelectableText), findsOneWidget);
        tester.state<NavigatorState>(find.byType(Navigator)).pop();
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Woche 01'), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      },
      variant: TargetPlatformVariant({TargetPlatform.android}),
    );
  }

  testWidgets('Woche 02 ersetzt Woche 01 nicht', (tester) async {
    final catalog = jsonEncode({
      'schema': 1,
      'issues': [
        {
          'number': 1,
          'date': '2026-12-06',
          'title': 'Wild, weit, wunderbar!',
          'pages': ['Woche 1'],
        },
        {
          'number': 2,
          'date': '2026-12-11',
          'title': 'Testheft',
          'pages': ['Woche 2'],
        },
      ],
    });
    await tester.pumpWidget(
      MaterialApp(home: LumoNewsScreen(loadCatalog: () async => catalog)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Archiv'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Woche 02')).dy,
      lessThan(tester.getTopLeft(find.text('Woche 01')).dy),
    );
    await tester.tap(find.byKey(const ValueKey('lumo-news-issue-1')));
    await tester.pumpAndSettle();
    expect(find.text('Seite 1 von 1'), findsOneWidget);
    expect(
      tester
          .widget<IconButton>(find.byWidgetPredicate(
            (widget) =>
                widget is IconButton && widget.tooltip == 'Nächste Seite',
          ))
          .onPressed,
      isNull,
    );
  });

  test('Doppelte Ausgaben und umgebrochene Kalendertage werden abgelehnt', () {
    Map<String, Object> rec(int n, String date) => {
          'number': n,
          'date': date,
          'title': 'Titel',
          'pages': ['Lesetext'],
        };
    String catalog(List<Object> issues) =>
        jsonEncode({'schema': 1, 'issues': issues});
    expect(
      () => LumoNewsIssue.parse(
        catalog([rec(1, '2026-12-01'), rec(1, '2026-12-08')]),
      ),
      throwsFormatException,
    );
    expect(
      () => LumoNewsIssue.parse(catalog([rec(1, '2026-02-31')])),
      throwsFormatException,
    );
  });
}
