// Animationen zu den Bildarten aus Bot A's Schrittmodell (`ErklaerBild`),
// Lumo B, 01.12.2026. Hauptweg laut Leitung: Flutter mit AnimationController
// und CustomPainter, nach dem Muster von GuidedTenFrameAnimation.
//
// Leicht für 60 FPS am Galaxy Z Fold7: nur flache Kreise, Rechtecke und
// Linien, keine Schatten, keine Unschärfe, keine Shader; jede Zeichenfläche
// liegt in einer RepaintBoundary und zeichnet nur bei laufender Animation neu.
// Reduced Motion: Endzustand sofort, keine Bewegung.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../domain/tutoring/erklaer_schritte.dart';
import '../../../domain/tutoring/lumo_nachhilfe.dart';
import '../nachhilfe_material.dart';

/// Welches Material gerade liegt.
enum LumoErklaerMaterial {
  leer,
  plaettchen,
  buendel,
  strahl,
  punkte,
  stangen,
  bildkarte
}

/// Sichtbarer Zustand der Erklärung (rein, ohne Flutter-Zustand).
/// [weiter] überführt ihn mit dem Bild des nächsten Schritts.
@immutable
class LumoErklaerSzene {
  const LumoErklaerSzene({
    this.material = LumoErklaerMaterial.leer,
    this.aktion,
    this.vorher,
    this.spruenge = const <(int, int)>[],
    this.zerlegen,
    this.hervor,
    this.tausch,
  });

  static const LumoErklaerSzene start = LumoErklaerSzene();

  final LumoErklaerMaterial material;

  /// Zielzustand des Materials (Vokabular der Nachhilfe, `NachhilfeAktion`).
  final NachhilfeAktion? aktion;

  /// Vorheriger Zustand desselben Materials (Ausgangspunkt der Bewegung).
  final NachhilfeAktion? vorher;
  final List<(int, int)> spruenge;
  final Zerlegen? zerlegen;
  final Hervorheben? hervor;
  final Tauschen? tausch;

  LumoErklaerSzene _mit({
    required LumoErklaerMaterial material,
    required NachhilfeAktion aktion,
    List<(int, int)>? spruenge,
  }) =>
      LumoErklaerSzene(
        material: material,
        aktion: aktion,
        vorher: this.material == material ? this.aktion : null,
        spruenge: spruenge ??
            (material == LumoErklaerMaterial.strahl
                ? this.spruenge
                : const <(int, int)>[]),
        zerlegen: zerlegen,
      );

  LumoErklaerSzene _nurZusatz(
          {Zerlegen? zerlegen, Hervorheben? hervor, Tauschen? tausch}) =>
      LumoErklaerSzene(
        material: material,
        aktion: aktion,
        vorher: aktion, // Material bleibt stehen, keine erneute Bewegung.
        spruenge: spruenge,
        zerlegen: zerlegen ?? this.zerlegen,
        hervor: hervor,
        tausch: tausch,
      );

  /// Nächster Zustand für [bild]. Nutzt `toNachhilfeAktion()` aus A's Modell.
  LumoErklaerSzene weiter(ErklaerBild bild) {
    switch (bild) {
      case Zerlegen z:
        return _nurZusatz(zerlegen: z);
      case Hervorheben h:
        return _nurZusatz(hervor: h);
      case Tauschen t when t.rechenart != ErklaerRechenart.mal:
        return _nurZusatz(tausch: t);
      case PlaettchenLegen p when p.danach > 20:
        return _nurZusatz(hervor: Hervorheben(ziel: 'anzahl', wert: p.danach));
      default:
        break;
    }
    final a = bild.toNachhilfeAktion();
    switch (a.art) {
      case 'perlen':
        return _mit(material: LumoErklaerMaterial.plaettchen, aktion: a);
      case 'stangen':
        // Zehnerbündel aus A's Modell vs. bestehende Stangen der Nachhilfe.
        return _mit(
            material: bild is ZehnerBuendeln
                ? LumoErklaerMaterial.buendel
                : LumoErklaerMaterial.stangen,
            aktion: a);
      case 'huepfen':
        final neu = (a.wert('von'), a.wert('nach'));
        final alt =
            material == LumoErklaerMaterial.strahl ? spruenge : <(int, int)>[];
        return _mit(
            material: LumoErklaerMaterial.strahl,
            aktion: a,
            spruenge: [...alt, if (neu.$1 != neu.$2) neu]);
      case 'punkte':
        return _mit(material: LumoErklaerMaterial.punkte, aktion: a);
      case 'bild':
        return _mit(material: LumoErklaerMaterial.bildkarte, aktion: a);
      case 'zerlegen':
        return _nurZusatz(
            zerlegen: Zerlegen(
                ganz: a.wert('ganz'),
                teil1: a.wert('teil1'),
                teil2: a.wert('teil2')));
      default: // zeigen, ergebnis: Material bleibt, Lumo zeigt darauf.
        return _nurZusatz();
    }
  }
}

const _rot = Color(0xFFD32F2F);
const _blau = Color(0xFF1E88E5);
const _gold = Color(0xFFFFC94A);
const _linie = Color(0xFFB7C7D6);
const _weiss = Color(0xFFF7FBFF);

/// Spielt den Übergang zur aktuellen [szene] ab; [revision] startet neu.
class LumoErklaerBildAnimation extends StatefulWidget {
  const LumoErklaerBildAnimation({
    super.key,
    required this.szene,
    required this.revision,
    this.aufgabe,
    this.reduceMotion = false,
    this.dauer = const Duration(milliseconds: 1400),
  });

  final LumoErklaerSzene szene;
  final int revision;
  final NachhilfeAufgabe? aufgabe;
  final bool reduceMotion;
  final Duration dauer;

  @override
  State<LumoErklaerBildAnimation> createState() =>
      _LumoErklaerBildAnimationState();
}

class _LumoErklaerBildAnimationState extends State<LumoErklaerBildAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.dauer);

  @override
  void initState() {
    super.initState();
    _starte();
  }

  @override
  void didUpdateWidget(covariant LumoErklaerBildAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.revision != widget.revision ||
        oldWidget.reduceMotion != widget.reduceMotion) {
      _starte();
    }
  }

  void _starte() {
    if (widget.reduceMotion) {
      _c.value = 1;
    } else {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.szene;
    final a = s.aktion;
    final kinder = <Widget>[];
    switch (s.material) {
      case LumoErklaerMaterial.plaettchen:
        final vorher = s.vorher == null
            ? 0
            : s.vorher!.wert('reihe1') + s.vorher!.wert('reihe2');
        final nachher = a!.wert('reihe1') + a.wert('reihe2');
        final luecke = s.hervor?.ziel == 'luecke';
        kinder.add(_flaeche(
          key: const ValueKey('erklaer-plaettchen'),
          label: '$nachher Plättchen im Zwanzigerfeld',
          seitenverhaeltnis: 10 / 2.4,
          maler: LumoPlaettchenMaler(
              vorher: vorher, nachher: nachher, luecke: luecke, t: _c),
        ));
      case LumoErklaerMaterial.buendel:
        kinder.add(_flaeche(
          key: const ValueKey('erklaer-buendel'),
          label:
              '${a!.wert('zehner')} Zehner und ${a.wert('einer')} Einer',
          seitenverhaeltnis: 2.2,
          maler: LumoBuendelMaler(
              zehner: a.wert('zehner'), einer: a.wert('einer'), t: _c),
        ));
      case LumoErklaerMaterial.strahl:
        final werte = [for (final (v, n) in s.spruenge) ...[v, n]];
        if (werte.isEmpty) werte.add(a!.wert('von'));
        final lo = werte.reduce(math.min), hi = werte.reduce(math.max);
        final von = (lo ~/ 10) * 10;
        final bis = math.max(von + 10, ((hi + 9) ~/ 10) * 10);
        kinder.add(_flaeche(
          key: const ValueKey('erklaer-strahl'),
          label: 'Zahlenstrahl von $von bis $bis',
          seitenverhaeltnis: 3.2,
          maler: LumoStrahlMaler(
              von: von, bis: bis, spruenge: s.spruenge, t: _c),
        ));
      case LumoErklaerMaterial.punkte:
        kinder.add(_flaeche(
          key: const ValueKey('erklaer-punkte'),
          label: _punkteLabel(a!),
          seitenverhaeltnis: 1.4,
          maler: LumoPunkteMaler(ziel: a, vorher: s.vorher, t: _c),
        ));
      case LumoErklaerMaterial.stangen:
        final aufgabe = widget.aufgabe;
        if (aufgabe != null) {
          kinder.add(NachhilfeStangenFeld(
              aufgabe: aufgabe,
              zustand: a!,
              reduceMotion: widget.reduceMotion));
        }
      case LumoErklaerMaterial.bildkarte:
        kinder.add(
            NachhilfeBildkarte(bild: a!, reduceMotion: widget.reduceMotion));
      case LumoErklaerMaterial.leer:
        break;
    }
    final z = s.zerlegen;
    if (z != null) {
      kinder.add(const SizedBox(height: 8));
      kinder.add(_flaeche(
        key: const ValueKey('erklaer-zerlegen'),
        label: '${z.ganz} ist ${z.teil1} und ${z.teil2}',
        seitenverhaeltnis: 2.6,
        hoeheMax: 120,
        maler: LumoZerlegenMaler(
            ganz: z.ganz, teil1: z.teil1, teil2: z.teil2, t: _c),
      ));
    }
    final h = s.hervor;
    if (h != null && h.ziel != 'luecke' && h.wert != null) {
      kinder.add(const SizedBox(height: 8));
      kinder.add(_hervorChip('${h.wert}', key: const ValueKey('erklaer-hervor')));
    }
    final t = s.tausch;
    if (t != null) {
      final zeichen = t.rechenart.zeichen;
      kinder.add(const SizedBox(height: 8));
      kinder.add(_hervorChip(
          '${t.links} $zeichen ${t.rechts}  →  ${t.rechts} $zeichen ${t.links}',
          key: const ValueKey('erklaer-tausch')));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: kinder);
  }

  String _punkteLabel(NachhilfeAktion a) {
    final gedreht = a.wert('gedreht') == 1;
    final reihen = gedreht ? a.wert('spalten') : a.wert('zeilen');
    final je = gedreht ? a.wert('zeilen') : a.wert('spalten');
    return '$reihen Reihen mit je $je Punkten';
  }

  Widget _hervorChip(String text, {Key? key}) => ScaleTransition(
        key: key,
        scale: Tween<double>(begin: 0.85, end: 1)
            .animate(CurvedAnimation(parent: _c, curve: Curves.easeOutBack)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _gold, width: 3),
          ),
          child: Text(text,
              style: const TextStyle(
                  color: _weiss, fontSize: 24, fontWeight: FontWeight.w800)),
        ),
      );

  Widget _flaeche({
    required Key key,
    required String label,
    required double seitenverhaeltnis,
    required CustomPainter maler,
    double hoeheMax = 320,
  }) =>
      Semantics(
        key: key,
        image: true,
        label: label,
        child: RepaintBoundary(
          child: LayoutBuilder(builder: (context, c) {
            final breite = c.maxWidth.isFinite ? c.maxWidth : 360.0;
            final hoehe = math.min(hoeheMax, breite / seitenverhaeltnis);
            return CustomPaint(size: Size(breite, hoehe), painter: maler);
          }),
        ),
      );
}

double _stufe(double t, int i, int n) {
  if (n <= 0) return 1;
  // Ein Element nach dem anderen: Element i läuft im Fenster [i/n, (i+1)/n].
  return ((t * n) - i).clamp(0.0, 1.0);
}

/// Zwanzigerfeld (2 × 10, Fünferstruktur). Neue Plättchen erscheinen einzeln.
class LumoPlaettchenMaler extends CustomPainter {
  LumoPlaettchenMaler({
    required this.vorher,
    required this.nachher,
    required this.luecke,
    required this.t,
  }) : super(repaint: t);

  final int vorher;
  final int nachher;
  final bool luecke;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final zelle = math.min(size.width / 10.6, size.height / 2.4);
    final r = zelle * 0.38;
    final links = (size.width - zelle * 10.6) / 2;
    final rahmen = Paint()
      ..color = _linie
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    final voll = Paint();
    final lueckePaint = Paint()
      ..color = _gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final neu = (nachher - vorher).abs();
    for (var i = 0; i < 20; i++) {
      final zeile = i ~/ 10, spalte = i % 10;
      final x = links + zelle * (spalte + 0.5 + (spalte >= 5 ? 0.6 : 0));
      final y = zelle * (zeile + 0.7);
      final mitte = Offset(x, y);
      canvas.drawRect(
          Rect.fromCenter(center: mitte, width: zelle, height: zelle), rahmen);
      double f;
      if (i < math.min(vorher, nachher)) {
        f = 1;
      } else if (i < math.max(vorher, nachher)) {
        final s = _stufe(t.value, i - math.min(vorher, nachher), neu);
        f = nachher >= vorher ? s : 1 - s;
      } else {
        f = 0;
      }
      if (f > 0) {
        voll.color = i < 10 ? _rot : _blau;
        canvas.drawCircle(mitte, r * f, voll);
      } else if (luecke && i < 10) {
        canvas.drawCircle(mitte, r * (0.8 + 0.2 * t.value), lueckePaint);
      }
    }
  }

  @override
  bool shouldRepaint(LumoPlaettchenMaler old) =>
      old.vorher != vorher || old.nachher != nachher || old.luecke != luecke;
}

/// Zehnerstangen und Einerwürfel; zehn Einer wandern zu einer neuen Stange.
class LumoBuendelMaler extends CustomPainter {
  LumoBuendelMaler(
      {required this.zehner, required this.einer, required this.t})
      : super(repaint: t);

  final int zehner;
  final int einer;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    // Zielzustand aus A's Modell (zehnerDanach/einerDanach): Stangen und
    // Würfel erscheinen nacheinander.
    final w = size.width, h = size.height;
    final stange = Paint()..color = _blau;
    final wuerfel = Paint()..color = _rot;
    final breite = math.min(w / 14, h / 10);
    for (var i = 0; i < zehner; i++) {
      final f = _stufe(t.value, i, math.max(1, zehner));
      final hoehe = breite * 10 * (0.4 + 0.6 * f);
      canvas.drawRect(
          Rect.fromLTWH(breite * (i * 1.4 + 0.5), h - hoehe - 4, breite, hoehe),
          stange);
    }
    final start = breite * (zehner * 1.4 + 1.2);
    for (var j = 0; j < einer; j++) {
      final f = _stufe(t.value, j, math.max(1, einer));
      canvas.drawRect(
          Rect.fromLTWH(start + (j % 5) * breite * 1.2,
              h - 4 - breite * (1 + j ~/ 5) * 1.2, breite * f, breite * f),
          wuerfel);
    }
  }

  @override
  bool shouldRepaint(LumoBuendelMaler old) =>
      old.zehner != zehner || old.einer != einer;
}

/// Zahlenstrahl; der letzte Sprung wird als Bogen gezeichnet.
class LumoStrahlMaler extends CustomPainter {
  LumoStrahlMaler({
    required this.von,
    required this.bis,
    required this.spruenge,
    required this.t,
  }) : super(repaint: t);

  final int von;
  final int bis;
  final List<(int, int)> spruenge;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    const rand = 16.0;
    final y = size.height * 0.72;
    double x(int z) => rand + (z - von) / (bis - von) * (size.width - 2 * rand);
    final linie = Paint()
      ..color = _linie
      ..strokeWidth = 3;
    canvas.drawLine(Offset(rand, y), Offset(size.width - rand, y), linie);
    final tp = TextPainter(textDirection: TextDirection.ltr);
    for (var z = von; z <= bis; z++) {
      final lang = z % 5 == 0;
      canvas.drawLine(Offset(x(z), y - (lang ? 10 : 5)),
          Offset(x(z), y + (lang ? 10 : 5)), linie);
      if (lang) {
        tp.text = TextSpan(
            text: '$z',
            style: const TextStyle(color: _weiss, fontSize: 13));
        tp.layout();
        tp.paint(canvas, Offset(x(z) - tp.width / 2, y + 12));
      }
    }
    final bogen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    for (var i = 0; i < spruenge.length; i++) {
      final (a, b) = spruenge[i];
      final letzter = i == spruenge.length - 1;
      bogen.color = b >= a ? _gold : _blau;
      final rect = Rect.fromLTRB(math.min(x(a), x(b)), y - size.height * 0.6,
          math.max(x(a), x(b)), y + size.height * 0.6);
      final f = letzter ? t.value : 1.0;
      // Bogen von a nach b (oben), anteilig f.
      final startWinkel = b >= a ? math.pi : 0.0;
      final sweep = (b >= a ? math.pi : -math.pi) * f;
      canvas.drawArc(rect, startWinkel, sweep, false, bogen);
    }
  }

  @override
  bool shouldRepaint(LumoStrahlMaler old) =>
      old.von != von || old.bis != bis || old.spruenge.length != spruenge.length;
}

/// Punktefeld fürs Einmaleins: neue Reihen erscheinen nacheinander,
/// weggenommene Reihen verblassen, gedachte Reihen sind nur Umrisse.
class LumoPunkteMaler extends CustomPainter {
  LumoPunkteMaler({required this.ziel, required this.vorher, required this.t})
      : super(repaint: t);

  final NachhilfeAktion ziel;
  final NachhilfeAktion? vorher;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final gedreht = ziel.wert('gedreht') == 1;
    final z = ziel.wert('zeilen'), s = ziel.wert('spalten');
    final reihen = gedreht ? s : z, je = gedreht ? z : s;
    final sichtbar = gedreht ? reihen : ziel.wert('sichtbar');
    final markiert = ziel.wert('markiert');
    final geister = ziel.wert('geister');
    final v = vorher;
    final gleich = v != null && v.wert('spalten') == s && v.wert('gedreht') == ziel.wert('gedreht');
    final vorherSichtbar = gleich
        ? (gedreht ? reihen : math.min(v.wert('sichtbar'), v.wert('zeilen')))
        : 0;
    final gesamt = math.max(math.max(reihen, vorherSichtbar) + geister, 1);
    final zelle = math.min(size.width / math.max(je, 10), size.height / gesamt);
    final links = (size.width - zelle * je) / 2;
    final punkt = Paint();
    final geist = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = const Color(0xAA9CC8FF);
    final neu = (sichtbar - vorherSichtbar).abs();
    for (var i = 0; i < math.max(sichtbar, vorherSichtbar); i++) {
      double f;
      if (i < math.min(sichtbar, vorherSichtbar)) {
        f = 1;
      } else {
        final st = _stufe(t.value, i - math.min(sichtbar, vorherSichtbar), neu);
        f = sichtbar >= vorherSichtbar ? st : 1 - st;
      }
      if (f <= 0) continue;
      punkt.color = (i < markiert ? _blau : _rot).withValues(alpha: f);
      for (var j = 0; j < je; j++) {
        canvas.drawCircle(
            Offset(links + zelle * (j + 0.5), zelle * (i + 0.5)),
            zelle * 0.33 * (0.6 + 0.4 * f),
            punkt);
      }
    }
    for (var g = 0; g < geister; g++) {
      for (var j = 0; j < je; j++) {
        canvas.drawCircle(
            Offset(links + zelle * (j + 0.5), zelle * (sichtbar + g + 0.5)),
            zelle * 0.3,
            geist);
      }
    }
  }

  @override
  bool shouldRepaint(LumoPunkteMaler old) =>
      old.ziel != ziel || old.vorher != vorher;
}

/// Zerlegen: die Zahl oben, zwei Äste wachsen zu den Teilen.
class LumoZerlegenMaler extends CustomPainter {
  LumoZerlegenMaler({
    required this.ganz,
    required this.teil1,
    required this.teil2,
    required this.t,
  }) : super(repaint: t);

  final int ganz;
  final int teil1;
  final int teil2;
  final Animation<double> t;

  @override
  void paint(Canvas canvas, Size size) {
    final oben = Offset(size.width / 2, size.height * 0.2);
    final l = Offset(size.width * 0.32, size.height * 0.78);
    final r = Offset(size.width * 0.68, size.height * 0.78);
    final ast = Paint()
      ..color = _gold
      ..strokeWidth = 3;
    final f = t.value;
    canvas.drawLine(oben, Offset.lerp(oben, l, f)!, ast);
    canvas.drawLine(oben, Offset.lerp(oben, r, f)!, ast);
    final tp = TextPainter(textDirection: TextDirection.ltr);
    void zahl(int n, Offset o, double alpha) {
      tp.text = TextSpan(
          text: '$n',
          style: TextStyle(
              color: _weiss.withValues(alpha: alpha),
              fontSize: 24,
              fontWeight: FontWeight.w800));
      tp.layout();
      tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
    }

    zahl(ganz, oben, 1);
    final a = ((f - 0.6) / 0.4).clamp(0.0, 1.0);
    zahl(teil1, l, a);
    zahl(teil2, r, a);
  }

  @override
  bool shouldRepaint(LumoZerlegenMaler old) =>
      old.ganz != ganz || old.teil1 != teil1 || old.teil2 != teil2;
}
