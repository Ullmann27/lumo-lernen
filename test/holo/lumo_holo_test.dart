import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/widgets/holo/lumo_holo.dart';

void main() {
  tearDown(() => LumoHolo.debugAmbient = null);

  Widget host(Widget child, {bool disableAnimations = false}) => MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: disableAnimations),
          child: Scaffold(body: Center(child: child)),
        ),
      );

  testWidgets('die Projektion baut sich auf und lässt Tippen durch',
      (tester) async {
    var taps = 0;
    await tester.pumpWidget(host(LumoHoloStage(
      flyInId: 'a',
      child: SizedBox(
        width: 240,
        height: 120,
        child: ElevatedButton(
            onPressed: () => taps++, child: const Text('Antwort')),
      ),
    )));
    // Der Aufbau läuft, kommt aber von selbst zur Ruhe.
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
    await tester.tap(find.text('Antwort'));
    expect(taps, 1);
    expect(find.byKey(const ValueKey('lumo-holo-light')), findsOneWidget);
  });

  testWidgets('eine neue Aufgabe behält den Zustand des Kindes',
      (tester) async {
    Widget stage(String id) => host(LumoHoloStage(
          flyInId: id,
          child: const SizedBox(
              width: 200, height: 80, child: TextField(key: ValueKey('f'))),
        ));
    await tester.pumpWidget(stage('a'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('f')), 'bleibt');
    await tester.pumpWidget(stage('b'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('bleibt'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('bleibt'), findsOneWidget);
  });

  testWidgets('reduzierte Bewegung: kein Einflug, kein Dauerlicht',
      (tester) async {
    LumoHolo.debugAmbient = true;
    await tester.pumpWidget(host(
      const Column(mainAxisSize: MainAxisSize.min, children: [
        LumoHoloStage(flyInId: 'a', child: SizedBox(width: 200, height: 80)),
        LumoHoloFlyIn(
            flyInId: 'a', index: 2, child: SizedBox(width: 80, height: 40)),
        LumoHoloPedestal(child: SizedBox(width: 120, height: 120)),
      ]),
      disableAnimations: true,
    ));
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Dauerlicht läuft in der App und endet mit dem Widget',
      (tester) async {
    LumoHolo.debugAmbient = true;
    await tester.pumpWidget(host(const LumoHoloBackdrop(
      child:
          LumoHoloStage(flyInId: 'a', child: SizedBox(width: 200, height: 80)),
    )));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('der Lichtimpuls endet von selbst', (tester) async {
    Widget stage(int burst) => host(LumoHoloStage(
          flyInId: 'a',
          burstSerial: burst,
          child: const SizedBox(width: 200, height: 80),
        ));
    await tester.pumpWidget(stage(0));
    await tester.pumpAndSettle();
    await tester.pumpWidget(stage(1));
    expect(tester.binding.hasScheduledFrame, isTrue);
    await tester.pumpAndSettle();
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('ein zurückgesetzter Zähler löst keinen Lichtimpuls aus',
      (tester) async {
    Widget stage(int burst) => host(LumoHoloStage(
          flyInId: 'a',
          burstSerial: burst,
          frame: false,
          beam: false,
          texture: false,
          child: const SizedBox(width: 200, height: 80),
        ));
    await tester.pumpWidget(stage(3));
    await tester.pumpAndSettle();
    // Wiederhergestellte oder neu begonnene Runde: der Zähler springt zurück.
    await tester.pumpWidget(stage(0));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('der Holo-Raum füllt die ganze Fläche hinter kleinem Inhalt',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: SizedBox.expand(
        child: LumoHoloBackdrop(
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox(width: 120, height: 60),
          ),
        ),
      ),
    ));
    await tester.pump();
    expect(tester.getSize(find.byKey(const ValueKey('lumo-holo-room'))),
        tester.getSize(find.byType(LumoHoloBackdrop)));
    expect(tester.getSize(find.byType(LumoHoloBackdrop)), const Size(800, 600));
  });

  testWidgets(
      'Kamerafahrt holt die neue Aufgabe ins Bild, wenn unten gelesen wird',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget page(String id) => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              controller: controller,
              child: Column(children: [
                const SizedBox(height: 900),
                LumoHoloStage(
                  flyInId: id,
                  focus: true,
                  child: const SizedBox(height: 160, child: Text('Aufgabe')),
                ),
                const SizedBox(height: 900),
              ]),
            ),
          ),
        );
    await tester.pumpWidget(page('a'));
    await tester.pumpAndSettle();
    // Am Seitenanfang bleiben Lektionskopf, Hilfe und Vorlesen stehen.
    expect(controller.offset, 0);

    // Das Kind ist bei den Antworten; die nächste Aufgabe kommt ins Bild.
    controller.jumpTo(1300);
    await tester.pumpWidget(page('b'));
    await tester.pumpAndSettle();
    expect(controller.offset, closeTo(890, 1));
    final top = tester.getTopLeft(find.text('Aufgabe')).dy;
    expect(top, inInclusiveRange(0, 40));
  });

  testWidgets('steht die Aufgabe schon oben, bleibt die Seite stehen',
      (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ListView(
          controller: controller,
          children: const [
            SizedBox(height: 60),
            LumoHoloStage(
              flyInId: 'a',
              focus: true,
              child: SizedBox(height: 160, child: Text('Aufgabe')),
            ),
            SizedBox(height: 900),
          ],
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });
}
