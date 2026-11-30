import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lumo_lernen/app/app_state.dart';
import 'package:lumo_lernen/app/app_theme.dart';
import 'package:lumo_lernen/core/app_settings.dart';
import 'package:lumo_lernen/core/lumo_voice.dart';
import 'package:lumo_lernen/features/teacher_mode/lumo_akademie_screen.dart';
import 'package:lumo_lernen/features/teacher_mode/lumo_teacher_screen.dart';

import '../helpers/lumo_capture.dart';

class _NoNetwork extends HttpOverrides {
  int attempts = 0;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    attempts++;
    throw StateError('This local picture interaction must not use a network.');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final capture = GlobalKey();
  late LumoAppState app;
  late _NoNetwork network;
  HttpOverrides? previousNetwork;
  const topic = LearningTopic(
    id: 's1_tiere',
    title: 'Tiere kennenlernen',
    icon: Icons.pets_rounded,
    gradient: [Color(0xFF174E80), Color(0xFF286D79)],
    shortDesc: 'Tiere beschreiben und vergleichen',
  );
  const subject = LearningSubject(
    id: 'sachunterricht',
    name: 'Sachunterricht',
    color: Colors.teal,
    icon: Icons.forest_rounded,
    topics: [topic],
  );

  setUpAll(() async {
    await loadLumoCaptureFonts();
    final fonts = FontLoader('Nunito');
    for (final name in ['Regular', 'Bold', 'ExtraBold', 'Black']) {
      fonts.addFont(rootBundle.load('assets/fonts/Nunito-$name.ttf'));
    }
    await fonts.load();
  });

  Future<void> frames(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
  }

  Future<void> mount(WidgetTester tester, Size size, double scale) async {
    SharedPreferences.setMockInitialValues({});
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.runAsync(() async {
      app = LumoAppState();
      await app.school.setActiveStudent('teacher-child-a');
      await app.hydrateFromWallet();
      await app.loadLearningProfile();
      app.updateSettings(AppSettings(
        voiceEnabled: false,
        autoReadEnabled: false,
        aiProxyEnabled: true,
        aiProxyUrl: 'https://teacher-test.invalid',
        reduceAnimations: true,
        calmMode: true,
      ));
      await LumoVoice.instance.configure(
        identity: LumoVoiceIdentity.freeOffline,
        enabled: false,
        cloudVoiceEnabled: false,
        localVoiceLicenseAccepted: false,
      );
    });
    previousNetwork = HttpOverrides.current;
    network = _NoNetwork();
    HttpOverrides.global = network;
    await tester.pumpWidget(RepaintBoundary(
      key: capture,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: LumoAppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(scale),
            disableAnimations: true,
          ),
          child: child!,
        ),
        home: LumoTeacherScreen(
          appState: app,
          topic: topic,
          subject: subject,
          grade: 1,
        ),
      ),
    ));
    await frames(tester);
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      HttpOverrides.global = previousNetwork;
      app.dispose();
    });
  }

  Future<void> ask(WidgetTester tester, String message) async {
    final field = find.byType(TextField).first;
    await tester.enterText(field, message);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await frames(tester);
  }

  testWidgets('picture request stays local even when online AI is enabled',
      (tester) async {
    await mount(tester, const Size(400, 950), 1);
    final before = network.attempts;
    await ask(tester, 'Zeig mir eine Katze');
    final image = tester.widget<Image>(
      find.byKey(const ValueKey('teacher-local-picture')),
    );
    expect(image.image, isA<AssetImage>());
    expect((image.image as AssetImage).assetName,
        'assets/lumo_design/task_objects/katze.webp');
    expect(image.semanticLabel, 'Lernbild: Katze');
    expect(network.attempts, before);
    expect(tester.takeException(), isNull);

    final output = Platform.environment['LUMO_TEACHER_CAPTURE'];
    if (output != null) {
      final boundary =
          capture.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final rendered = await boundary.toImage(pixelRatio: 1);
        try {
          final bytes =
              await rendered.toByteData(format: ui.ImageByteFormat.png);
          final file = File(output);
          await file.parent.create(recursive: true);
          await file.writeAsBytes(bytes!.buffer.asUint8List());
        } finally {
          rendered.dispose();
        }
      });
    }
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('changing the child clears the previous conversation',
      (tester) async {
    await mount(tester, const Size(600, 1100), 1);
    await ask(tester, 'Zeig mir einen Hund');
    expect(find.byKey(const ValueKey('teacher-local-picture')), findsOneWidget);
    await tester.runAsync(() => app.school.setActiveStudent('teacher-child-b'));
    await frames(tester);
    expect(
        find.textContaining('Kinderprofil wurde gewechselt'), findsOneWidget);
    expect(find.byKey(const ValueKey('teacher-local-picture')), findsNothing);
    expect(find.text('Zeig mir einen Hund'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(tester.takeException(), isNull);
  }, timeout: const Timeout(Duration(seconds: 30)));

  for (final (size, scale) in [
    (const Size(320, 900), 1.6),
    (const Size(700, 900), 1.6),
  ]) {
    testWidgets('local teacher fits $size with text scale $scale',
        (tester) async {
      await mount(tester, size, scale);
      await ask(tester, 'Zeig mir einen Hund');
      expect(
          find.byKey(const ValueKey('teacher-local-picture')), findsOneWidget);
      for (final element in find.byType(InkWell).evaluate()) {
        final widget = element.widget as InkWell;
        if (widget.onTap == null) continue;
        final render = element.findRenderObject();
        if (render is RenderBox && render.hasSize) {
          final ancestors = <String>[];
          element.visitAncestorElements((ancestor) {
            ancestors.add(ancestor.widget.runtimeType.toString());
            return ancestors.length < 8;
          });
          final reason = ancestors.join(' / ');
          expect(render.size.height, greaterThanOrEqualTo(48), reason: reason);
          expect(render.size.width, greaterThanOrEqualTo(48), reason: reason);
        }
      }
      expect(tester.takeException(), isNull);
    }, timeout: const Timeout(Duration(seconds: 30)));
  }
}
