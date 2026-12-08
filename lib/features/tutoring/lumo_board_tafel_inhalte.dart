import 'package:flutter/material.dart';

import '../../domain/tutoring/lumo_call/board/lumo_board_schema.dart';

/// Tafel-Nachhilfe: Stellenwerttafel, Einmaleins-Reihe, Malpunktfeld und
/// Wortarten-Karten im Stil der bestehenden Anruf-Tafel (dunkle Tafel,
/// Kreideweiß, gleiche Markierfarben). Alle Inhalte sind geprüfte Daten aus
/// `lumo.board.v1`; nichts wird interpretiert.
///
/// Die Teile (`part`) werden über [target] adressierbar gemacht, damit
/// Zeigen, Pfeile und Markierungen der bestehenden Tafel funktionieren.
class LumoBoardTafelTeile {
  const LumoBoardTafelTeile({
    required this.id,
    required this.duration,
    required this.partMark,
    required this.pointed,
    required this.target,
  });

  final String id;
  final Duration duration;
  final Color? Function(int part) partMark;
  final bool Function(int part) pointed;
  final Widget Function(int part, Widget child) target;

  static const kreide = Colors.white;
  static const gelb = Color(0xFFFFEB3B);
  static const orange = Color(0xFFFFB74D);
  static const blau = Color(0xFF4FC3F7);
  static const gruen = Color(0xFF81C784);
  static const rot = Color(0xFFE57373);
  static const lila = Color(0xFFBA68C8);

  static const stellen = ['E', 'Z', 'H', 'T', 'ZT', 'HT', 'M'];
  static const stellenNamen = [
    'Einer',
    'Zehner',
    'Hunderter',
    'Tausender',
    'Zehntausender',
    'Hunderttausender',
    'Millionen',
  ];
  static const _stellenFarben = [blau, gruen, rot, lila, orange, gelb, blau];

  // ------------------------------------------------------- Stellenwerttafel

  Widget column(LumoBoardColumn c) {
    final w = c.width;
    String at(String? s, int place) {
      if (s == null) return '';
      final i = s.length - 1 - place;
      return i < 0 ? '' : s[i];
    }

    Widget cell(String ch, {double size = 28, Color color = kreide, Key? key}) {
      final open = ch == '?';
      return SizedBox(
        key: key,
        height: size + 12,
        child: Center(
          child: AnimatedSwitcher(
            duration: duration,
            transitionBuilder: (child, a) => FadeTransition(
                opacity: a,
                child: ScaleTransition(
                    scale: Tween(begin: .6, end: 1.0).animate(a),
                    child: child)),
            child: open
                ? Container(
                    key: const ValueKey('offen'),
                    width: size * .9,
                    height: size * 1.05,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: gelb, width: 2.5),
                      color: gelb.withValues(alpha: .12),
                    ),
                    child: Center(
                      child: Text('?',
                          style: TextStyle(
                              color: gelb,
                              fontSize: size * .7,
                              fontWeight: FontWeight.w900)),
                    ),
                  )
                : Text(ch == '_' ? '' : ch,
                    key: ValueKey('z$ch'),
                    style: TextStyle(
                        color: color,
                        fontSize: size,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()])),
          ),
        ),
      );
    }

    Widget stelle(int place) {
      final mark = partMark(place);
      final farbe = _stellenFarben[place % _stellenFarben.length];
      return target(
        place,
        AnimatedContainer(
          key: ValueKey('lumo-board-column-$id-$place'),
          duration: duration,
          width: 44,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.only(bottom: 4),
          decoration: BoxDecoration(
            color: mark?.withValues(alpha: .26) ?? farbe.withValues(alpha: .07),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: pointed(place)
                    ? gelb
                    : mark ?? farbe.withValues(alpha: .35),
                width: pointed(place) || mark != null ? 3 : 1),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
              height: 24,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: farbe.withValues(alpha: .85),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(9)),
              ),
              child: Text(stellen[place],
                  style: const TextStyle(
                      color: Colors.black87,
                      fontSize: 13,
                      fontWeight: FontWeight.w900)),
            ),
            for (final r in c.rows) cell(at(r, place)),
            if (c.op != null) ...[
              SizedBox(
                height: 16,
                child: Center(
                  child: Text(
                      at(c.carry, place) == '_' ? '' : at(c.carry, place),
                      key: ValueKey('lumo-board-carry-$id-$place'),
                      style: const TextStyle(
                          color: orange,
                          fontSize: 15,
                          fontWeight: FontWeight.w900)),
                ),
              ),
              Container(height: 3, color: kreide.withValues(alpha: .85)),
              cell(at(c.result, place),
                  color: gelb, key: ValueKey('lumo-board-result-$id-$place')),
            ],
          ]),
        ),
      );
    }

    return Row(
      key: ValueKey('lumo-board-column-$id'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        if (c.op != null)
          Container(
            width: 30,
            padding: const EdgeInsets.only(bottom: 4),
            decoration: BoxDecoration(
                border: Border.all(color: Colors.transparent, width: 1)),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const SizedBox(height: 24),
              for (var i = 0; i < c.rows.length; i++)
                cell(i == c.rows.length - 1 ? c.op! : '_', color: gelb),
              const SizedBox(height: 16),
              Container(height: 3, color: kreide.withValues(alpha: .85)),
              cell('_'),
            ]),
          ),
        for (var p = w - 1; p >= 0; p--) stelle(p),
      ],
    );
  }

  // ------------------------------------------------------- Einmaleins-Reihe

  Widget timesRow(LumoBoardTimesRow t) {
    const anker = {1, 2, 5, 10};
    return Wrap(
      key: ValueKey('lumo-board-times-$id'),
      alignment: WrapAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var k = 1; k <= 10; k++)
          target(k - 1, () {
            final isAnker = anker.contains(k);
            final isMark = t.mark == k;
            final mark = partMark(k - 1);
            // Beim Üben sind nur die Anker sichtbar, die gesuchte Aufgabe ist
            // ein „?“ und die übrigen Felder bleiben leer („…“).
            final verdeckt = isMark && t.hide;
            final leer = t.hide && !isMark && !isAnker;
            return AnimatedContainer(
              key: ValueKey('lumo-board-times-$id-$k'),
              duration: duration,
              width: 92,
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
              decoration: BoxDecoration(
                color: mark?.withValues(alpha: .3) ??
                    (isMark
                        ? gelb.withValues(alpha: .18)
                        : isAnker
                            ? gruen.withValues(alpha: .16)
                            : Colors.white10),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                    color: pointed(k - 1)
                        ? gelb
                        : mark ??
                            (isMark
                                ? gelb
                                : isAnker
                                    ? gruen
                                    : Colors.white24),
                    width: pointed(k - 1) || isMark || mark != null ? 3 : 1.4),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    if (isAnker)
                      const Padding(
                        padding: EdgeInsets.only(right: 2),
                        child: Icon(Icons.anchor, size: 13, color: gruen),
                      ),
                    Text('$k · ${t.factor}',
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w700)),
                  ]),
                ),
                Text(
                    verdeckt
                        ? '?'
                        : leer
                            ? '…'
                            : '${k * t.factor}',
                    style: TextStyle(
                        color: verdeckt
                            ? gelb
                            : leer
                                ? Colors.white38
                                : kreide,
                        fontSize: 22,
                        fontWeight: FontWeight.w900)),
              ]),
            );
          }()),
      ],
    );
  }

  // ------------------------------------------------------- Malpunktfeld

  Widget array(LumoBoardArray a, Color farbe) {
    final split = a.split;
    final dot = a.cols > 8 ? 13.0 : 16.0;
    Widget zeile(int r) {
      final unten = split != null && r >= split;
      final c = partMark(r) ?? (unten ? orange : farbe);
      return target(
        r,
        AnimatedContainer(
          duration: duration,
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: pointed(r) ? gelb : Colors.transparent, width: 2.5),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            for (var k = 0; k < a.cols; k++)
              Container(
                width: dot,
                height: dot,
                margin: EdgeInsets.only(
                    left: k == 5 ? 7 : 2, right: 2, top: 2, bottom: 2),
                decoration: BoxDecoration(
                  color: c,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white38),
                ),
              ),
          ]),
        ),
      );
    }

    Widget block(int von, int bis, Color c) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 58,
              child: Text('${bis - von} · ${a.cols}',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      color: c, fontSize: 15, fontWeight: FontWeight.w800)),
            ),
            const SizedBox(width: 6),
            Column(mainAxisSize: MainAxisSize.min, children: [
              for (var r = von; r < bis; r++) zeile(r),
            ]),
          ],
        );

    return Column(
      key: ValueKey('lumo-board-array-$id'),
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${a.rows} Reihen zu je ${a.cols}',
            style: const TextStyle(color: Colors.white70, fontSize: 13)),
        const SizedBox(height: 4),
        if (split == null)
          block(0, a.rows, farbe)
        else ...[
          block(0, split, farbe),
          Container(
            key: ValueKey('lumo-board-array-split-$id'),
            margin: const EdgeInsets.only(left: 64, top: 3, bottom: 3),
            width: a.cols * (dot + 4) + 14,
            height: 3,
            color: gelb,
          ),
          block(split, a.rows, orange),
        ],
      ],
    );
  }

  // ------------------------------------------------------- Wortarten

  static Color? tagFarbe(LumoBoardWordTag t) => switch (t) {
        LumoBoardWordTag.nomen => blau,
        LumoBoardWordTag.verb => rot,
        LumoBoardWordTag.adjektiv => gruen,
        LumoBoardWordTag.artikel => gelb,
        LumoBoardWordTag.pronomen => lila,
        LumoBoardWordTag.subjekt => orange,
        LumoBoardWordTag.praedikat => rot,
        LumoBoardWordTag.none || LumoBoardWordTag.andere => null,
      };

  static String tagName(LumoBoardWordTag t) => switch (t) {
        LumoBoardWordTag.nomen => 'Nomen',
        LumoBoardWordTag.verb => 'Verb',
        LumoBoardWordTag.adjektiv => 'Adjektiv',
        LumoBoardWordTag.artikel => 'Artikel',
        LumoBoardWordTag.pronomen => 'Pronomen',
        LumoBoardWordTag.subjekt => 'Subjekt',
        LumoBoardWordTag.praedikat => 'Prädikat',
        LumoBoardWordTag.andere => '–',
        LumoBoardWordTag.none => '',
      };

  Widget words(LumoBoardWords w) => Wrap(
        key: ValueKey('lumo-board-words-$id'),
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 10,
        children: [
          for (var i = 0; i < w.parts.length; i++)
            target(i, () {
              final tag = w.tags[i];
              final farbe = partMark(i) ?? tagFarbe(tag);
              final name = tagName(tag);
              return Column(
                key: ValueKey('lumo-board-word-$id-$i-${tag.name}'),
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: duration,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: farbe?.withValues(alpha: .9) ??
                          const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: pointed(i) ? gelb : Colors.white24,
                          width: pointed(i) ? 3 : 1),
                      boxShadow: const [
                        BoxShadow(
                            color: Colors.black38,
                            blurRadius: 4,
                            offset: Offset(0, 2))
                      ],
                    ),
                    child: Text(w.parts[i],
                        style: const TextStyle(
                            color: Color(0xFF212121),
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    height: 16,
                    child: Text(name,
                        style: TextStyle(
                            color: farbe ?? Colors.white54,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                ],
              );
            }()),
        ],
      );
}

/// Silbenbogen unter einer Silbe (wie im Schulheft).
class LumoSilbenbogenPainter extends CustomPainter {
  const LumoSilbenbogenPainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final path = Path()
      ..moveTo(4, 2)
      ..quadraticBezierTo(
          size.width / 2, size.height * 2 - 2, size.width - 4, 2);
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(LumoSilbenbogenPainter old) => old.color != color;
}
