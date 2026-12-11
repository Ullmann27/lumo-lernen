import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lumo_lernen/features/holo_lab/holo_solids.dart';
import 'package:lumo_lernen/features/holo_lab/lumo_holo_lab_screen.dart';

void main() {
  test('Ecken, Kanten und Flächen der Körper stimmen', () {
    for (final solid in HoloSolid.all.where((s) => !s.round)) {
      expect(solid.corners.length, solid.cornerCount, reason: solid.name);
      expect(solid.edges.length, solid.edgeCount, reason: solid.name);
      expect(solid.faces.length, solid.faceCount, reason: solid.name);
      // Eulerscher Polyedersatz: Ecken − Kanten + Flächen = 2.
      expect(solid.cornerCount - solid.edgeCount + solid.faceCount, 2,
          reason: solid.name);
      // Jede Kante gehört zu genau zwei Flächen.
      for (final (a, b) in solid.edges) {
        final shared = solid.faces.where((face) {
          for (var i = 0; i < face.length; i++) {
            final x = face[i], y = face[(i + 1) % face.length];
            if ((x == a && y == b) || (x == b && y == a)) return true;
          }
          return false;
        }).length;
        expect(shared, 2, reason: '${solid.name} Kante $a–$b');
      }
    }
    expect(
      [
        for (final s in HoloSolid.all)
          '${s.name} ${s.cornerCount}/${s.edgeCount}/${s.faceCount}',
      ],
      [
        'Würfel 8/12/6',
        'Quader 8/12/6',
        'Pyramide 5/8/5',
        'Prisma 6/9/5',
        'Zylinder 0/2/3',
        'Kegel 1/1/2',
        'Kugel 0/0/1',
      ],
    );
  });

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LumoHoloLabScreen()));
    await tester.pumpAndSettle();
  }

  testWidgets('Würfel: alle Ecken antippen, dann Flächen und Kanten',
      (tester) async {
    await open(tester);
    expect(find.text('Dreh den Würfel und tippe jede Ecke einmal an.'),
        findsOneWidget);

    final stage = find.byKey(const ValueKey('holo-lab-stage'));
    final origin = tester.getTopLeft(stage);
    final points = HoloSolidPainter.project(
        HoloSolid.cube, .62, .42, tester.getSize(stage));
    for (final v in HoloSolid.cube.corners) {
      await tester.tapAt(origin + points[v]);
      await tester.pump();
    }
    expect(find.text('Gezählt: 8'), findsOneWidget);
    expect(find.text('Alle 8 Ecken gefunden!'), findsOneWidget);
    // Dieselbe Ecke zählt kein zweites Mal.
    await tester.tapAt(origin + points[0]);
    await tester.pump();
    expect(find.text('Gezählt: 8'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('holo-lab-next')));
    await tester.pumpAndSettle();
    expect(find.text('Wie viele Flächen hat der Würfel?'), findsOneWidget);
    // Falsche Antwort: freundlicher Hinweis, die Antwort bleibt gesperrt.
    await tester.tap(find.byKey(const ValueKey('holo-lab-answer-8')));
    await tester.pump();
    expect(find.textContaining('Noch nicht'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('holo-lab-answer-6')));
    await tester.pumpAndSettle();
    expect(find.text('Richtig: 6 Flächen. Zähl mit!'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('holo-lab-next')));
    await tester.pumpAndSettle();
    expect(find.text('Wie viele Kanten hat der Würfel?'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('holo-lab-answer-12')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('holo-lab-next')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Würfel: 8 Ecken, 12 Kanten, 6 Flächen.'),
        findsOneWidget);
  });

  testWidgets('zwei falsche Antworten: Lumo zählt gemeinsam nach',
      (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const ValueKey('holo-lab-count-for-me')));
    await tester.pumpAndSettle();
    expect(find.text('Es sind 8 Ecken. Zähl mit!'), findsOneWidget);
    expect(find.text('Gezählt: 8'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('holo-lab-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('holo-lab-answer-8')));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('holo-lab-answer-12')));
    await tester.pumpAndSettle();
    expect(find.text('Es sind 6 Flächen. Zähl mit!'), findsOneWidget);
    expect(find.byKey(const ValueKey('holo-lab-next')), findsOneWidget);
  });

  testWidgets('runde Körper nennen ihre Merkmale', (tester) async {
    await open(tester);
    await tester
        .ensureVisible(find.byKey(const ValueKey('holo-lab-solid-zylinder')));
    await tester.tap(find.byKey(const ValueKey('holo-lab-solid-zylinder')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Der Zylinder hat keine Ecken'), findsOneWidget);
    await tester
        .ensureVisible(find.byKey(const ValueKey('holo-lab-show-corners')));
    await tester.tap(find.byKey(const ValueKey('holo-lab-show-corners')));
    await tester.pumpAndSettle();
    expect(find.text('Hier gibt es keine Ecken.'), findsOneWidget);
    await tester
        .ensureVisible(find.byKey(const ValueKey('holo-lab-show-edges')));
    await tester.tap(find.byKey(const ValueKey('holo-lab-show-edges')));
    await tester.pumpAndSettle();
    expect(find.text('2 runde Kanten.'), findsOneWidget);
    await tester
        .ensureVisible(find.byKey(const ValueKey('holo-lab-solid-kugel')));
    await tester.tap(find.byKey(const ValueKey('holo-lab-solid-kugel')));
    await tester.pumpAndSettle();
    await tester
        .ensureVisible(find.byKey(const ValueKey('holo-lab-show-faces')));
    await tester.tap(find.byKey(const ValueKey('holo-lab-show-faces')));
    await tester.pumpAndSettle();
    expect(find.text('1 Fläche.'), findsOneWidget);
  });

  testWidgets('Tablet quer: jede Ecke lässt sich dort antippen, wo sie steht',
      (tester) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LumoHoloLabScreen()));
    await tester.pumpAndSettle();
    final stage = find.byKey(const ValueKey('holo-lab-stage'));
    final origin = tester.getTopLeft(stage);
    final points = HoloSolidPainter.project(
        HoloSolid.cube, .62, .42, tester.getSize(stage));
    for (final v in HoloSolid.cube.corners) {
      await tester.tapAt(origin + points[v]);
      await tester.pump();
    }
    expect(find.text('Gezählt: 8'), findsOneWidget);
  });

  testWidgets('den Körper kippen scrollt die Seite nicht', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LumoHoloLabScreen()));
    await tester.pumpAndSettle();
    final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(list.position.maxScrollExtent, greaterThan(0));
    final stage = find.byKey(const ValueKey('holo-lab-stage'));
    final before = tester.getTopLeft(stage);
    final gesture = await tester.startGesture(tester.getCenter(stage));
    for (var i = 0; i < 12; i++) {
      await gesture.moveBy(const Offset(0, -10));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(list.position.pixels, 0);
    expect(tester.getTopLeft(stage), before);
    // Außerhalb des Körpers scrollt die Seite wie gewohnt.
    await tester.drag(find.byKey(const ValueKey('holo-lab-turn-left')),
        const Offset(0, -120));
    await tester.pumpAndSettle();
    expect(list.position.pixels, greaterThan(0));
  });

  testWidgets('große Schrift auf kleinem Handy läuft nicht über',
      (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: Size(320, 640), textScaler: TextScaler.linear(2)),
        child: LumoHoloLabScreen(),
      ),
    ));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    Future<void> tapVisible(String key) async {
      final target = find.byKey(ValueKey(key));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    await tapVisible('holo-lab-count-for-me');
    await tapVisible('holo-lab-next');
    await tester.ensureVisible(find.byKey(const ValueKey('holo-lab-answer-6')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('holo-lab-answer-6')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('breites Format (Fold innen) ohne Überlauf', (tester) async {
    tester.view.physicalSize = const Size(884, 1104);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: LumoHoloLabScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('holo-lab-turn-left')), findsOneWidget);
  });
}
