import 'package:flutter/material.dart';

import '../../../theme/lumo_visual_tokens.dart';

/// A small surprise for the break between two rounds: a true "Wusstest du?"
/// or a riddle to guess. Gives no stars and records nothing.
class LumoRoundSurprise extends StatefulWidget {
  const LumoRoundSurprise({super.key, required this.index});

  /// Which surprise to show; any number, it wraps around the list.
  final int index;

  static const facts = <String>[
    'Ein Oktopus hat drei Herzen.',
    'Eine Giraffe hat im Hals genauso viele Wirbel wie du: sieben.',
    'Schmetterlinge schmecken mit ihren Füßen.',
    'Ein Tag auf der Venus dauert länger als ein ganzes Venus-Jahr.',
    'Faultiere sind so langsam, dass in ihrem Fell Algen wachsen.',
    'Seesterne haben kein Gehirn.',
    'Flamingos werden rosa, weil sie kleine Krebse und Algen fressen.',
    'Der Blauwal ist das größte Tier, das je auf der Erde gelebt hat.',
    'Füchse legen sich zum Schlafen oft ihren buschigen Schwanz wie eine '
        'warme Decke um die Nase.',
    'Die Sonne ist ein Stern – der Stern, der uns am nächsten ist.',
    'Kolibris können sogar rückwärts fliegen.',
  ];

  static const riddles = <(String, String)>[
    ('Was hat Zähne, kann aber nicht beißen?', 'Ein Kamm.'),
    ('Was wird nasser, je mehr es trocknet?', 'Ein Handtuch.'),
    ('Was hat einen Hals, aber keinen Kopf?', 'Eine Flasche.'),
    ('Je mehr man davon wegnimmt, desto größer wird es. Was ist das?',
        'Ein Loch.'),
    ('Was hat vier Beine und kann trotzdem nicht laufen?', 'Ein Tisch.'),
    ('Welcher Hahn kräht nie?', 'Der Wasserhahn.'),
    ('Welche Schuhe zieht man nie an die Füße?', 'Die Handschuhe.'),
  ];

  /// Facts and riddles take turns: (title, text, answer or null).
  static final List<(String, String, String?)> all = [
    for (var i = 0; i < facts.length || i < riddles.length; i++) ...[
      if (i < facts.length) ('Wusstest du?', facts[i], null),
      if (i < riddles.length) ('Rätsel', riddles[i].$1, riddles[i].$2),
    ],
  ];

  @override
  State<LumoRoundSurprise> createState() => _LumoRoundSurpriseState();
}

class _LumoRoundSurpriseState extends State<LumoRoundSurprise> {
  bool _open = false;
  bool _solved = false;

  @override
  void didUpdateWidget(LumoRoundSurprise oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _open = false;
      _solved = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_open) {
      return SizedBox(
        width: double.infinity,
        child: OutlinedButton.icon(
          key: const ValueKey('round-surprise-open'),
          style: OutlinedButton.styleFrom(
            foregroundColor: LumoVisualTokens.goldLight,
            minimumSize: const Size(48, 56),
            side: const BorderSide(color: LumoVisualTokens.gold, width: 1.6),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
          ),
          onPressed: () => setState(() => _open = true),
          icon: const Icon(Icons.card_giftcard_rounded, size: 26),
          label: const Text('Lumos Überraschung öffnen',
              style:
                  TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
        ),
      );
    }
    final (title, text, answer) = LumoRoundSurprise
        .all[widget.index.abs() % LumoRoundSurprise.all.length];
    final riddle = answer != null;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: const Color(0xFF0C2C55),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: LumoVisualTokens.gold, width: 1.4),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(riddle ? Icons.psychology_alt_rounded : Icons.auto_awesome,
              color: LumoVisualTokens.gold, size: 22),
          const SizedBox(width: 6),
          Text(title,
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  color: LumoVisualTokens.gold,
                  fontWeight: FontWeight.w900,
                  fontSize: 15)),
        ]),
        const SizedBox(height: 6),
        Text(text,
            key: const ValueKey('round-surprise-text'),
            style: const TextStyle(
                fontFamily: 'Nunito',
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 17,
                height: 1.3)),
        if (answer != null) ...[
          const SizedBox(height: 8),
          if (_solved)
            Text(answer,
                key: const ValueKey('round-surprise-answer'),
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    color: LumoVisualTokens.goldLight,
                    fontWeight: FontWeight.w900,
                    fontSize: 18))
          else
            TextButton.icon(
              key: const ValueKey('round-surprise-solve'),
              style: TextButton.styleFrom(
                  foregroundColor: LumoVisualTokens.cyanBright,
                  minimumSize: const Size(48, 48)),
              onPressed: () => setState(() => _solved = true),
              icon: const Icon(Icons.visibility_rounded),
              label: const Text('Lösung zeigen',
                  style: TextStyle(
                      fontFamily: 'Nunito', fontWeight: FontWeight.w900)),
            ),
        ],
      ]),
    );
  }
}
