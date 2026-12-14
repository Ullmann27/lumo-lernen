import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../app/app_theme.dart';
import '../../../core/math_task_templates.dart';
import '../../../domain/learning/lumo_learning_domain.dart';
import 'story_scene_images.dart';

/// Sammlung aller neuen Visuals fuer die erweiterten Aufgaben-Templates
/// (Mai 2026). Jedes Visual rendert Daten aus task.visualPayload.data oder
/// faellt sicher auf einen lesbaren Schoolbook-Look zurueck.

// ─────────────────────────────────────────────────────────────────────
//  GEMEINSAME HILFEN
// ─────────────────────────────────────────────────────────────────────

/// Liest eine ganze Zahl aus dem Visual-Payload, oder null wenn nicht da.
int? _readInt(Object? value) {
  if (value == null) return null;
  if (value is int) return value;
  if (value is double) return value.toInt();
  return int.tryParse(value.toString());
}

/// Findet die erste/zweite Zahl im Aufgabentext, falls Payload leer.
List<int> _digitsFromPrompt(String prompt) {
  final regex = RegExp(r'\d+');
  return regex
      .allMatches(prompt)
      .map((m) => int.parse(m.group(0)!))
      .toList(growable: false);
}

/// Sichere Extraktion des letzten Worts aus einem Prompt.
/// Crash-frei bei leerem oder reinem Whitespace.
String _safeLastWord(String prompt) {
  final trimmed = prompt.trim();
  if (trimmed.isEmpty) return '';
  final words = trimmed
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toList(growable: false);
  if (words.isEmpty) return '';
  return words.last;
}

/// Premium-Hintergrund fuer Visual-Karten.
BoxDecoration _stageDecoration(Color tint) => BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Colors.white, tint.withOpacity(0.10)],
      ),
      borderRadius: BorderRadius.circular(LumoRadius.lg),
      border: Border.all(color: tint.withOpacity(0.22), width: 1.4),
      boxShadow: [
        BoxShadow(
            color: tint.withOpacity(0.18),
            blurRadius: 20,
            offset: const Offset(0, 8),
            spreadRadius: -3),
        BoxShadow(
            color: Colors.white.withOpacity(0.65),
            blurRadius: 6,
            offset: const Offset(-2, -2),
            spreadRadius: -2),
      ],
    );

// ─────────────────────────────────────────────────────────────────────
//  MATHE-VISUALS
// ─────────────────────────────────────────────────────────────────────

/// Mengenvergleich: 🍎🍎🍎 vs 🍎🍎🍎🍎🍎
class QuantityCompareVisual extends StatelessWidget {
  const QuantityCompareVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final nums = _digitsFromPrompt(task.prompt);
    final left = _readInt(data['left']) ?? (nums.isNotEmpty ? nums[0] : 3);
    final right = _readInt(data['right']) ?? (nums.length > 1 ? nums[1] : 5);
    final emoji = data['emoji']?.toString() ?? '🍎';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: _stageDecoration(LumoColors.orange),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
              child: _Pile(
                  count: left, emoji: emoji, accent: const Color(0xFF60A5FA))),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFFFB96B), Color(0xFFFF7A2F)]),
              borderRadius: BorderRadius.circular(LumoRadius.pill),
              boxShadow: [
                BoxShadow(
                    color: LumoColors.orange.withOpacity(0.40),
                    blurRadius: 10,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: const Text(
              'oder',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                  letterSpacing: 0.4),
            ),
          ),
          Expanded(
              child: _Pile(
                  count: right, emoji: emoji, accent: const Color(0xFFF472B6))),
        ],
      ),
    );
  }
}

class _Pile extends StatelessWidget {
  const _Pile({required this.count, required this.emoji, required this.accent});
  final int count;
  final String emoji;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final clamped = count.clamp(0, 10);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(LumoRadius.md),
        border: Border.all(color: accent.withOpacity(0.30), width: 1.4),
        boxShadow: [
          BoxShadow(
              color: accent.withOpacity(0.18),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 2,
            runSpacing: 2,
            children: List.generate(
                clamped,
                (_) => Text(emoji,
                    style: const TextStyle(fontSize: 22, height: 1.0))),
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
                color: accent.withOpacity(0.15),
                borderRadius: BorderRadius.circular(99)),
            child: Text('$count',
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: accent,
                    height: 1.0)),
          ),
        ],
      ),
    );
  }
}

enum ClockHandFocus { hours, minutes }

/// Uhrzeit-Visual: analoge Uhr mit Stunden- und Minutenzeiger
class ClockFaceVisual extends StatelessWidget {
  const ClockFaceVisual({super.key, required this.task, this.focus,
    this.describeHandPositions = false});
  final TaskInstance task;
  final ClockHandFocus? focus;
  final bool describeHandPositions;

  static String _handPositions(int hour, int minute) {
    final start = (hour + 11) % 12 + 1;
    final next = hour % 12 + 1;
    final lastMark = (minute ~/ 5 + 11) % 12 + 1;
    final steps = minute % 5;
    final short = minute == 0 ? 'auf $start' : 'zwischen $start und $next';
    final long = steps == 0 ? 'auf $lastMark' : '$steps kleine Striche nach $lastMark';
    return 'Kurzer Zeiger $short, langer Zeiger $long.';
  }

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final explicit = data.containsKey('hour') || data.containsKey('minute');
    final time = RegExp(r'(?<![\d:])(\d{1,2}):([0-5]\d)(?!\d)')
        .firstMatch(task.prompt);
    final hour = explicit
        ? _exactNonNegativeInt(data['hour'])
        : int.tryParse(time?.group(1) ?? '');
    final minute = explicit
        ? _exactNonNegativeInt(data['minute'])
        : int.tryParse(time?.group(2) ?? '');
    if (hour == null || hour > 23 || minute == null || minute > 59) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: _stageDecoration(LumoColors.blue),
        child: const Text('Schau auf die Zeitangaben in der Aufgabe.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );
    }
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _stageDecoration(LumoColors.blue),
      child: Center(
        child: Semantics(
          key: const ValueKey('learning-clock-known'),
          label: describeHandPositions
              ? _handPositions(hour, minute)
              : 'Uhr: Stunde $hour, Minute $minute',
          image: true,
          child: SizedBox(
            width: 180,
            height: 180,
            child: CustomPaint(painter: _ClockPainter(hour: hour, minute: minute, focus: focus)),
          ),
        ),
      ),
    );
  }

}

int? _exactNonNegativeInt(Object? value) {
  if (value is int) return value >= 0 ? value : null;
  if (value is double && value.isFinite &&
      value >= 0 && value == value.truncateToDouble()) {
    return value.toInt();
  }
  final text = value?.toString() ?? '';
  return RegExp(r'^\d+$').hasMatch(text) ? int.tryParse(text) : null;
}

class _ClockPainter extends CustomPainter {
  _ClockPainter({required this.hour, required this.minute, this.focus});
  final int hour;
  final int minute;
  final ClockHandFocus? focus;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 4;

    // Schatten
    canvas.drawCircle(center.translate(0, 6), radius, Paint()..color = Colors.black.withOpacity(0.12));
    // Zifferblatt
    canvas.drawCircle(center, radius, Paint()..color = Colors.white);
    canvas.drawCircle(center, radius,
        Paint()..style = PaintingStyle.stroke..strokeWidth = 4..color = const Color(0xFF60A5FA));

    if (focus == ClockHandFocus.minutes) {
      final origin = center.translate(0, -radius);
      for (var i = 0; i < 60; i++) {
        final angle = i * 2 * math.pi / 60;
        final direction = Offset(math.sin(angle), -math.cos(angle));
        canvas.drawLine(center + direction * (radius - 6),
            center + direction * (radius - (i % 5 == 0 ? 14 : 9)),
            Paint()..strokeWidth = 1.4..color = const Color(0xFF914014));
      }
      canvas.drawCircle(origin.translate(0, 7), 3,
          Paint()..color = const Color(0xFF914014));
    }

    // 12 Stundenmarken + Zahlen
    for (var i = 1; i <= 12; i++) {
      final angle = (i / 12) * 2 * math.pi - math.pi / 2;
      final outer = center + Offset(math.cos(angle) * (radius - 6), math.sin(angle) * (radius - 6));
      final inner = center + Offset(math.cos(angle) * (radius - 14), math.sin(angle) * (radius - 14));
      canvas.drawLine(outer, inner,
          Paint()..strokeWidth = 2.4..color = const Color(0xFF1E40AF)..strokeCap = StrokeCap.round);
      final tp = TextPainter(
        text: TextSpan(text: '$i', style: const TextStyle(fontFamily: 'Nunito', fontSize: 14, fontWeight: FontWeight.w900, color: Color(0xFF1E40AF))),
        textDirection: TextDirection.ltr,
      )..layout();
      final textPos = center + Offset(math.cos(angle) * (radius - 28), math.sin(angle) * (radius - 28));
      tp.paint(canvas, textPos.translate(-tp.width / 2, -tp.height / 2));
    }

    // Stundenzeiger
    final hourAngle = ((hour % 12) + minute / 60) / 12 * 2 * math.pi - math.pi / 2;
    canvas.drawLine(center, center + Offset(math.cos(hourAngle) * radius * 0.55, math.sin(hourAngle) * radius * 0.55),
        Paint()..strokeWidth = 6..strokeCap = StrokeCap.round..color = (focus == ClockHandFocus.minutes ? const Color(0xFF8794AC) : const Color(0xFF1E40AF)));
    // Minutenzeiger
    final minuteAngle = (minute / 60) * 2 * math.pi - math.pi / 2;
    canvas.drawLine(center, center + Offset(math.cos(minuteAngle) * radius * 0.80, math.sin(minuteAngle) * radius * 0.80),
        Paint()..strokeWidth = 4..strokeCap = StrokeCap.round..color = (focus == ClockHandFocus.hours ? const Color(0xFF8794AC) : const Color(0xFFC64F08)));
    // Mittelpunkt
    canvas.drawCircle(center, 6, Paint()..color = const Color(0xFFFF7A2F));
    canvas.drawCircle(center, 3, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(_ClockPainter old) => old.hour != hour || old.minute != minute || old.focus != focus;
}

/// Geld-Visual: Münzen und Scheine als Layout
class MoneyCoinsVisual extends StatelessWidget {
  const MoneyCoinsVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final explicit = data.containsKey('cents') || data.containsKey('amount');
    final amountCents = explicit
        ? _exactNonNegativeInt(data['cents'] ?? data['amount'])
        : _amountFromPrompt(task.prompt);
    if (amountCents == null || amountCents > 100000000) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: _stageDecoration(LumoColors.gold),
        child: const Text('Achte auf die Beträge und die Einheit: Euro oder Cent.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      );
    }
    // Beim Wechseln ist die Stückelung gefragt. Dann zeigt das Bild nur den
    // Zielbetrag als Preisschild, keine andere Stückelung.
    final showPieces = data['pieces'] != false;
    final pieces = showPieces ? _splitMoney(amountCents) : const <(int, int)>[];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _stageDecoration(LumoColors.gold),
      child: Column(
        children: [
          Text(showPieces ? 'Geldbetrag' : 'Zielbetrag',
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
          const SizedBox(height: 8),
          if (showPieces)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var index = 0; index < pieces.length; index++)
                _MoneyPiece(
                  key: ValueKey('money-piece-$index'),
                  value: pieces[index].$1,
                  count: pieces[index].$2,
                ),
              if (pieces.isEmpty)
                const Text('Keine Münzen oder Scheine',
                    style: TextStyle(fontSize: 15)),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFFFE08A), Color(0xFFFFB800)]),
              borderRadius: BorderRadius.circular(LumoRadius.pill),
              boxShadow: [
                BoxShadow(color: LumoColors.gold.withOpacity(0.30), blurRadius: 8, offset: const Offset(0, 3)),
              ],
            ),
            child: Text(
              _formatEuro(amountCents),
              style: const TextStyle(fontFamily: 'Nunito', fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF92400E), height: 1.0),
            ),
          ),
        ],
      ),
    );
  }

  int? _amountFromPrompt(String p) {
    final euro = RegExp(
        r'(?<![\d.,-])(\d+)(?:[.,](\d{1,2}))?\s*(?:€|Euro\b|EUR\b)',
        caseSensitive: false).firstMatch(p);
    if (euro != null) {
      final e = int.tryParse(euro.group(1)!);
      final c = int.tryParse((euro.group(2) ?? '').padRight(2, '0'));
      if (e == null || c == null) return null;
      return e * 100 + c;
    }
    final cents = RegExp(r'(?<![\d.,-])(\d+)\s*(?:Cent\b|ct\b)',
        caseSensitive: false).firstMatch(p);
    return int.tryParse(cents?.group(1) ?? '');
  }

  /// Every piece contributes its full value. Large counts use an explicit
  /// multiplicity rather than silently dropping the remaining money.
  List<(int, int)> _splitMoney(int cents) {
    const denominations = <int>[
      50000, 20000, 10000, 5000, 2000, 1000, 500,
      200, 100, 50, 20, 10, 5, 2, 1,
    ];
    final out = <(int, int)>[];
    var remaining = cents;
    for (final d in denominations) {
      final count = remaining ~/ d;
      if (count == 0) continue;
      if (count > 4) {
        out.add((d, count));
      } else {
        for (var i = 0; i < count; i++) {
          out.add((d, 1));
        }
      }
      remaining %= d;
    }
    return out;
  }

  String _formatEuro(int cents) {
    final e = cents ~/ 100;
    final c = cents % 100;
    if (c == 0) return '$e €';
    return '$e,${c.toString().padLeft(2, '0')} €';
  }
}

class _MoneyPiece extends StatelessWidget {
  const _MoneyPiece({super.key, required this.value, required this.count});
  final int value, count;

  @override
  Widget build(BuildContext context) {
    final isEuro = value >= 100;
    final isNote = value >= 500;
    final denomination = isEuro ? '${value ~/ 100}€' : '${value}c';
    final label = count == 1 ? denomination : '$count × $denomination';
    final color = isEuro ? const Color(0xFFFFB800) : const Color(0xFFC0C0C0);
    return Semantics(
      label: '$count ${isNote ? 'Geldscheine' : 'Münzen'} zu '
          '${isEuro ? value ~/ 100 : value} ${isEuro ? 'Euro' : 'Cent'}',
      excludeSemantics: true,
      child: Container(
      width: count > 1 ? 150 : isNote ? 86 : 48,
      height: isNote ? 54 : 48,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: [Colors.white, color],
          radius: 0.85,
        ),
        shape: isNote || count > 1 ? BoxShape.rectangle : BoxShape.circle,
        borderRadius: isNote || count > 1 ? BorderRadius.circular(9) : null,
        border: Border.all(color: color.withOpacity(0.55), width: 2),
        boxShadow: [
          BoxShadow(color: color.withOpacity(0.40), blurRadius: 6, offset: const Offset(0, 2)),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 14,
          fontWeight: FontWeight.w900,
          color: isEuro ? const Color(0xFF78350F) : const Color(0xFF374151),
        ),
      ),
      ),
    );
  }
}

/// Bruch als Pizza
/// 2026-06-05 Iter 19/B4: Wenn Prompt zwei Brueche enthaelt (z.B. Erweitern
/// "1/2 = 2/4"), werden zwei Pizzas nebeneinander mit "=" gezeigt. Sonst
/// eine Pizza wie bisher.
class FractionPizzaVisual extends StatelessWidget {
  const FractionPizzaVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final expansion = _expansion();
    if (expansion != null) return _buildExpansion(expansion);
    final fractions = _allFractionsFromPrompt(task.prompt);
    if (fractions.length >= 2) {
      return _buildDual(fractions[0], fractions[1],
          operator: task.prompt.contains('+') ? '+' : '=');
    }
    final data = task.visualPayload.data;
    // Ohne Bilddaten gilt der Bruch aus der Aufgabe. Früher wurde der Zähler
    // dann auf 1 gesetzt: „3/6“ erschien als Pizza mit 1 von 6 Stücken.
    final rawNum = _readInt(data['numerator']) ??
        (fractions.isNotEmpty ? fractions.first[0] : 1);
    final rawDen =
        _readInt(data['denominator']) ?? _denomFromPrompt(task.prompt);
    // FIX: Erst Nenner clampen, dann Zaehler an den geclampten Nenner clampen.
    // Vorher konnte numerator > denominator entstehen (z.B. 14/12 als Pizza),
    // wenn den ungeclampt zur Numerator-Clamp-Grenze wurde.
    final den = rawDen.clamp(1, 12);
    final num = rawNum.clamp(0, den);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: _stageDecoration(LumoColors.practice),
      child: Center(
        child: SizedBox(
          width: 160,
          height: 160,
          child: _pizza(num, den),
        ),
      ),
    );
  }

  /// Eine Pizza mit [numerator] gefärbten von [denominator] Stücken.
  Widget _pizza(int numerator, int denominator) => Semantics(
        key: ValueKey('fraction-pizza-$numerator-$denominator'),
        label: 'Pizza: $numerator von $denominator Stücken gefärbt',
        image: true,
        child: CustomPaint(
            painter:
                _PizzaPainter(numerator: numerator, denominator: denominator)),
      );

  /// Zähler, Nenner und Erweiterungszahl einer Erweitern-Aufgabe, aus den
  /// Bilddaten oder aus „Erweitere den Bruch 3/6 mit 2.“.
  (int, int, int)? _expansion() {
    final data = task.visualPayload.data;
    final prompt = RegExp(r'^(?:Knobelaufgabe: )?Erweitere den Bruch (\d+)/(\d+) mit (\d+)\.')
        .firstMatch(task.prompt.trim());
    final numerator =
        _readInt(data['factor'] == null ? prompt?.group(1) : data['numerator']);
    final denominator = _readInt(
        data['factor'] == null ? prompt?.group(2) : data['denominator']);
    final factor = _readInt(data['factor'] ?? prompt?.group(3));
    if (numerator == null || denominator == null || factor == null) return null;
    if (numerator < 1 ||
        denominator < 1 ||
        numerator > denominator ||
        factor < 2 ||
        denominator * factor > 48) {
      return null;
    }
    return (numerator, denominator, factor);
  }

  /// Erweitern: links der gegebene Bruch, rechts dieselbe Pizza feiner
  /// geteilt und noch ungefärbt. Wie viele feine Stücke zu färben sind,
  /// findet das Kind selbst heraus.
  Widget _buildExpansion((int, int, int) expansion) {
    final (numerator, denominator, factor) = expansion;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
      decoration: _stageDecoration(LumoColors.practice),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              SizedBox(
                  width: 110,
                  height: 110,
                  child: _pizza(numerator, denominator)),
              const Icon(Icons.arrow_forward_rounded,
                  size: 30, color: Color(0xFF7C2D12)),
              SizedBox(
                  width: 110,
                  height: 110,
                  child: _pizza(0, denominator * factor)),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Jedes Stück wird in $factor gleiche Teile geschnitten.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: Color(0xFF7C2D12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDual(List<int> a, List<int> b, {required String operator}) {
    final denA = a[1].clamp(1, 12);
    final numA = a[0].clamp(0, denA);
    final denB = b[1].clamp(1, 12);
    final numB = b[0].clamp(0, denB);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
      decoration: _stageDecoration(LumoColors.practice),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SizedBox(
            width: 110,
            height: 110,
            child: _pizza(numA, denA),
          ),
          Text(
            operator,
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: Color(0xFF7C2D12),
            ),
          ),
          SizedBox(
            width: 110,
            height: 110,
            child: _pizza(numB, denB),
          ),
        ],
      ),
    );
  }

  /// Liest alle 'a/b' Brueche aus dem Prompt heraus (a und b zwischen 1-12).
  /// '?' als Platzhalter wird zu 0 (leere Pizza).
  List<List<int>> _allFractionsFromPrompt(String p) {
    final out = <List<int>>[];
    final re = RegExp(r'(\?|\d+)\s*/\s*(\?|\d+)');
    for (final m in re.allMatches(p)) {
      final aRaw = m.group(1)!;
      final bRaw = m.group(2)!;
      final a = aRaw == '?' ? 0 : int.tryParse(aRaw) ?? 0;
      final b = bRaw == '?' ? 2 : int.tryParse(bRaw) ?? 2;
      if (b > 0 && b <= 12) out.add(<int>[a, b]);
    }
    return out;
  }

  int _denomFromPrompt(String p) {
    final m = RegExp(r'/(\d+)').firstMatch(p);
    if (m != null) return int.tryParse(m.group(1)!) ?? 2;
    return 2;
  }
}

class _PizzaPainter extends CustomPainter {
  _PizzaPainter({required this.numerator, required this.denominator});
  final int numerator;
  final int denominator;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 6;
    canvas.drawCircle(center.translate(0, 5), radius,
        Paint()..color = Colors.black.withOpacity(0.14));
    // Background
    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFFFFF3D6));
    // Slices
    final perSlice = 2 * math.pi / denominator;
    for (var i = 0; i < denominator; i++) {
      final start = -math.pi / 2 + i * perSlice;
      final fillPaint = Paint()
        ..color =
            i < numerator ? const Color(0xFFFF7A2F) : const Color(0xFFFFE08A);
      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(rect, start, perSlice, true, fillPaint);
      // Slice border
      canvas.drawArc(
          rect,
          start,
          perSlice,
          true,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = denominator > 12 ? 1.2 : 2.4
            ..color = Colors.white);
    }
    // Outer ring
    canvas.drawCircle(
        center,
        radius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xFFC2410C));
  }

  @override
  bool shouldRepaint(_PizzaPainter old) =>
      old.numerator != numerator || old.denominator != denominator;
}

/// Mini-Balkendiagramm
class BarChartMiniVisual extends StatelessWidget {
  const BarChartMiniVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final raw = data['bars'];
    if (raw is! List || raw.isEmpty || raw.any((v) => v is! int || v < 0)) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
        decoration: _stageDecoration(LumoColors.blue),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Text('📊', style: TextStyle(fontSize: 36)),
              SizedBox(height: 8),
              Text(
                'Schau die Aufgabe an und überlege die Zahlen.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: LumoColors.ink500),
              ),
            ],
          ),
        ),
      );
    }
    final bars = raw.cast<int>();
    final maxValue = bars.fold<int>(1, (a, b) => b > a ? b : a);
    final colors = <Color>[
      const Color(0xFFFF7A2F),
      const Color(0xFF60A5FA),
      const Color(0xFF34D399),
      const Color(0xFFF472B6),
      const Color(0xFFFFB800),
      const Color(0xFF8B5CF6),
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
      decoration: _stageDecoration(LumoColors.blue),
      height: 200,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: bars.asMap().entries.map((e) {
          final i = e.key;
          final v = e.value;
          final h = (v / maxValue) * 140;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('$v',
                      style: TextStyle(
                          fontFamily: 'Nunito',
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                          color: colors[i % colors.length])),
                  const SizedBox(height: 4),
                  TweenAnimationBuilder<double>(
                    duration: Duration(milliseconds: 540 + i * 80),
                    curve: Curves.easeOutCubic,
                    tween: Tween<double>(begin: 0, end: h),
                    builder: (_, animH, __) => Container(
                      width: double.infinity,
                      height: animH,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            colors[i % colors.length],
                            colors[i % colors.length].withOpacity(0.65)
                          ],
                        ),
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(8)),
                        boxShadow: [
                          BoxShadow(
                              color:
                                  colors[i % colors.length].withOpacity(0.30),
                              blurRadius: 6,
                              offset: const Offset(0, 3)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(growable: false),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
//  DEUTSCH-VISUALS
// ─────────────────────────────────────────────────────────────────────

/// Reim-Blasen
class RhymeBubbleVisual extends StatelessWidget {
  const RhymeBubbleVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final raw = data['rhymes'];
    final rhymes = raw is List
        ? raw.map((e) => e.toString()).toList(growable: false)
        : <String>[];
    // Sicheres Wort-Extraktion: leerer Prompt -> leerer String, kein Crash
    final fromPayload =
        data['word']?.toString() ?? task.parameters['word']?.toString();
    final word = fromPayload ?? _safeLastWord(task.prompt);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _stageDecoration(LumoColors.purple),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFA78BFA), Color(0xFF8B5CF6)]),
              borderRadius: BorderRadius.circular(LumoRadius.pill),
              boxShadow: [
                BoxShadow(
                    color: LumoColors.purple.withOpacity(0.40),
                    blurRadius: 12,
                    offset: const Offset(0, 5)),
              ],
            ),
            child: Text(word,
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 10,
            runSpacing: 8,
            children: rhymes
                .map((r) => _RhymeBubble(text: r))
                .toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _RhymeBubble extends StatelessWidget {
  const _RhymeBubble({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(LumoRadius.pill),
        border:
            Border.all(color: LumoColors.purple.withOpacity(0.30), width: 1.4),
        boxShadow: [
          BoxShadow(
              color: LumoColors.purple.withOpacity(0.18),
              blurRadius: 6,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Text(text,
          style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: LumoColors.ink700)),
    );
  }
}

/// Silben-Klatschen
class SyllableClapVisual extends StatelessWidget {
  const SyllableClapVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final raw = data['syllables'];
    final word =
        data['word']?.toString() ?? task.parameters['word']?.toString() ?? '';
    final syllables = raw is List
        ? raw.map((e) => e.toString()).toList(growable: false)
        : (word.isEmpty ? <String>[] : <String>[word]);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _stageDecoration(LumoColors.purple),
      child: Column(
        children: [
          const Text('👏', style: TextStyle(fontSize: 32)),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: syllables.asMap().entries.map((e) {
              const colors = [
                Color(0xFFF472B6),
                Color(0xFF60A5FA),
                Color(0xFF34D399),
                Color(0xFFFFB800)
              ];
              return _SyllableChip(
                  text: e.value, color: colors[e.key % colors.length]);
            }).toList(growable: false),
          ),
          const SizedBox(height: 10),
          Text(
            'Sprich langsam und klatsche bei jeder Silbe.',
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: LumoColors.ink500),
          ),
        ],
      ),
    );
  }
}

class _SyllableChip extends StatelessWidget {
  const _SyllableChip({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color, color.withOpacity(0.75)]),
        borderRadius: BorderRadius.circular(LumoRadius.md),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.40),
              blurRadius: 8,
              offset: const Offset(0, 4)),
        ],
      ),
      child: Text(text,
          style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: Colors.white)),
    );
  }
}

/// Wortfamilien-Baum (vereinfacht: Stamm in Mitte, Aeste rundum)
class WordFamilyTreeVisual extends StatelessWidget {
  const WordFamilyTreeVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final root = data['root']?.toString() ??
        task.parameters['root']?.toString() ??
        'fahren';
    final raw = data['family'];
    final family = raw is List
        ? raw.map((e) => e.toString()).toList(growable: false)
        : <String>[];
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _stageDecoration(LumoColors.teal),
      child: Column(
        children: [
          const Text('🌳', style: TextStyle(fontSize: 36)),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFF34D399), Color(0xFF10B981)]),
              borderRadius: BorderRadius.circular(LumoRadius.md),
              boxShadow: [
                BoxShadow(
                    color: LumoColors.teal.withOpacity(0.40),
                    blurRadius: 10,
                    offset: const Offset(0, 4)),
              ],
            ),
            child: Text(root,
                style: const TextStyle(
                    fontFamily: 'Nunito',
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: Colors.white)),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: family.map((w) => _Leaf(text: w)).toList(growable: false),
          ),
        ],
      ),
    );
  }
}

class _Leaf extends StatelessWidget {
  const _Leaf({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(LumoRadius.pill),
        border:
            Border.all(color: LumoColors.teal.withOpacity(0.40), width: 1.4),
        boxShadow: [
          BoxShadow(
              color: LumoColors.teal.withOpacity(0.18),
              blurRadius: 6,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Text(text,
          style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: LumoColors.ink700)),
    );
  }
}

/// Satz-Bauklötze
class SentenceBlocksVisual extends StatelessWidget {
  const SentenceBlocksVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final raw = data['blocks'];
    final words = raw is List
        ? raw.map((e) => e.toString()).toList(growable: false)
        : task.prompt.split(' ').take(6).toList(growable: false);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _stageDecoration(LumoColors.blue),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 6,
        runSpacing: 6,
        children: words.asMap().entries.map((e) {
          const colors = [
            Color(0xFFFF7A2F),
            Color(0xFF60A5FA),
            Color(0xFF34D399),
            Color(0xFFF472B6),
            Color(0xFFFFB800),
            Color(0xFF8B5CF6),
          ];
          return _Block(text: e.value, color: colors[e.key % colors.length]);
        }).toList(growable: false),
      ),
    );
  }
}

class _Block extends StatelessWidget {
  const _Block({required this.text, required this.color});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color, color.withOpacity(0.75)]),
        borderRadius: BorderRadius.circular(LumoRadius.sm),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.40),
              blurRadius: 6,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Text(text,
          style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Colors.white)),
    );
  }
}

/// Wortarten farbig (Nomen blau, Verb rot, Adjektiv grün)
class WordTypeColorVisual extends StatelessWidget {
  const WordTypeColorVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _stageDecoration(LumoColors.orange),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ColorTag(label: 'Nomen', color: const Color(0xFF60A5FA)),
              const SizedBox(width: 8),
              _ColorTag(label: 'Verb', color: const Color(0xFFEF4444)),
              const SizedBox(width: 8),
              _ColorTag(label: 'Adjektiv', color: const Color(0xFF34D399)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            task.prompt,
            textAlign: TextAlign.center,
            style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: LumoColors.ink900,
                height: 1.3),
          ),
        ],
      ),
    );
  }
}

class _ColorTag extends StatelessWidget {
  const _ColorTag({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.18),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: color, width: 1.4),
      ),
      child: Text(label,
          style: TextStyle(
              fontFamily: 'Nunito',
              fontSize: 11,
              fontWeight: FontWeight.w900,
              color: color)),
    );
  }
}

/// Artikel-Karten: der/die/das
class ArticleCardsVisual extends StatelessWidget {
  const ArticleCardsVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _stageDecoration(LumoColors.purple),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _ArticleCard(
              article: 'der', color: const Color(0xFF60A5FA), icon: '👨'),
          const SizedBox(width: 8),
          _ArticleCard(
              article: 'die', color: const Color(0xFFF472B6), icon: '👩'),
          const SizedBox(width: 8),
          _ArticleCard(
              article: 'das', color: const Color(0xFF34D399), icon: '🧒'),
        ],
      ),
    );
  }
}

class _ArticleCard extends StatelessWidget {
  const _ArticleCard(
      {required this.article, required this.color, required this.icon});
  final String article;
  final Color color;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 78,
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        gradient:
            LinearGradient(colors: [Colors.white, color.withOpacity(0.18)]),
        borderRadius: BorderRadius.circular(LumoRadius.md),
        border: Border.all(color: color, width: 1.6),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.30),
              blurRadius: 10,
              offset: const Offset(0, 5)),
        ],
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 4),
          Text(article,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: color)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
//  GEOMETRIE + GROESSEN-VISUALS (2026-06-03)
//  Heinz: "Rechteck mit Länge und Breitemaße". Plus Lineal-Vergleich
//  und Skala-Visualisierung fuer Groessen-Umrechnung.
// ─────────────────────────────────────────────────────────────────────

/// Rechteck mit beschrifteten Seitenlaengen. Liest a (Laenge) und b (Breite)
/// aus dem Prompt. Kindgerecht: Mass-Linien mit Pfeilen, deutliche
/// cm-Beschriftung, Rechteck mit Farbverlauf.
class RectangleMeasureVisual extends StatelessWidget {
  const RectangleMeasureVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final nums = _digitsFromPrompt(task.prompt);
    final length = _readInt(data['length']) ?? (nums.isNotEmpty ? nums[0] : 6);
    // Ein Quadrat nennt nur eine Seitenlänge: Dann sind beide Seiten gleich.
    final width = _readInt(data['width']) ?? (nums.length > 1 ? nums[1] : length);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      decoration: _stageDecoration(const Color(0xFF34D399)),
      child: AspectRatio(
        aspectRatio: 1.4,
        child: CustomPaint(
          painter: _RectangleMeasurePainter(length: length, width: width),
        ),
      ),
    );
  }
}

class _RectangleMeasurePainter extends CustomPainter {
  _RectangleMeasurePainter({required this.length, required this.width});
  final int length;
  final int width;

  @override
  void paint(Canvas canvas, Size size) {
    const ink = Color(0xFF065F46);
    final topLabel = _label('$length cm', ink);
    final leftLabel = _label('$width cm', ink);
    // Links und oben bleibt genau so viel Platz, wie Maßlinie und
    // Beschriftung brauchen. Früher ragte die linke Zahl aus der Karte.
    final leftSpace = leftLabel.width + 30;
    final topSpace = topLabel.height + 24;
    const pad = 6.0;
    final roomW = math.max(40.0, size.width - leftSpace - pad);
    final roomH = math.max(40.0, size.height - topSpace - pad);
    // Echte Proportion: ein Quadrat ist quadratisch, ein langes Rechteck
    // lang. Sehr schmale Formen bleiben mindestens gut sichtbar.
    final columns = math.max(1, length), rows = math.max(1, width);
    final cell = math.min(roomW / columns, roomH / rows);
    final proportional = cell * math.min(columns, rows) >= 26;
    final w = proportional ? cell * columns : math.max(26.0, cell * columns);
    final h = proportional ? cell * rows : math.max(26.0, cell * rows);
    final rect = Rect.fromLTWH(
      leftSpace + (roomW - math.min(w, roomW)) / 2,
      topSpace + (roomH - math.min(h, roomH)) / 2,
      math.min(w, roomW),
      math.min(h, roomH),
    );
    // Rechteck-Fuellung mit Farbverlauf.
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFA7F3D0), Color(0xFF34D399)],
      ).createShader(rect);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
    canvas.drawRRect(rrect, fill);
    // Kästchen zum Abzählen: ein Kästchen ist 1 cm lang und 1 cm breit.
    if (proportional && columns <= 20 && rows <= 20 && cell >= 9) {
      final grid = Paint()
        ..color = const Color(0x55065F46)
        ..strokeWidth = 1;
      for (var c = 1; c < columns; c++) {
        final x = rect.left + c * rect.width / columns;
        canvas.drawLine(Offset(x, rect.top), Offset(x, rect.bottom), grid);
      }
      for (var r = 1; r < rows; r++) {
        final y = rect.top + r * rect.height / rows;
        canvas.drawLine(Offset(rect.left, y), Offset(rect.right, y), grid);
      }
    }
    final stroke = Paint()
      ..color = ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    canvas.drawRRect(rrect, stroke);

    // Mass-Linien + Pfeile aussen.
    final guide = Paint()
      ..color = ink
      ..strokeWidth = 2;
    // Oben: Laenge
    final topY = rect.top - 12;
    canvas.drawLine(Offset(rect.left, topY), Offset(rect.right, topY), guide);
    _drawArrow(canvas, Offset(rect.left, topY), const Offset(-1, 0), guide);
    _drawArrow(canvas, Offset(rect.right, topY), const Offset(1, 0), guide);
    // Links: Breite
    final leftX = rect.left - 12;
    canvas.drawLine(Offset(leftX, rect.top), Offset(leftX, rect.bottom), guide);
    _drawArrow(canvas, Offset(leftX, rect.top), const Offset(0, -1), guide);
    _drawArrow(canvas, Offset(leftX, rect.bottom), const Offset(0, 1), guide);

    // Beschriftungen.
    topLabel.paint(
        canvas,
        Offset(rect.center.dx - topLabel.width / 2,
            topY - 6 - topLabel.height));
    leftLabel.paint(
        canvas,
        Offset(leftX - 10 - leftLabel.width,
            rect.center.dy - leftLabel.height / 2));
  }

  TextPainter _label(String text, Color color) => TextPainter(
        text: TextSpan(
          text: text,
          style: TextStyle(
            fontFamily: 'Nunito',
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  void _drawArrow(Canvas canvas, Offset tip, Offset dir, Paint paint) {
    const len = 6.0;
    final perp = Offset(-dir.dy, dir.dx);
    final base = tip - Offset(dir.dx * len, dir.dy * len);
    canvas.drawLine(
        tip, base + Offset(perp.dx * len * 0.6, perp.dy * len * 0.6), paint);
    canvas.drawLine(
        tip, base - Offset(perp.dx * len * 0.6, perp.dy * len * 0.6), paint);
  }

  @override
  bool shouldRepaint(_RectangleMeasurePainter old) =>
      old.length != length || old.width != width;
}

/// Lineal für die Längen-Umrechnung Meter → Zentimeter.
///
/// Zeigt nur das Gegebene (ein Lineal mit so vielen Metern wie in der
/// Aufgabe) und die Grundbeziehung „1 m = 100 cm“. Die umgerechnete Länge
/// ist die Lösung und steht nicht im Bild. Früher stand am unteren Lineal
/// z. B. „700 cm“.
class RulerCompareVisual extends StatelessWidget {
  const RulerCompareVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final nums = _digitsFromPrompt(task.prompt);
    final value = _readInt(data['value']) ?? (nums.isNotEmpty ? nums[0] : 1);
    final meters = value.clamp(1, 20).toInt();
    const blue = Color(0xFF1E3A8A);
    const red = Color(0xFF991B1B);
    TextStyle label(Color color) => TextStyle(
        fontFamily: 'Nunito',
        fontSize: 13,
        fontWeight: FontWeight.w900,
        color: color);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: _stageDecoration(const Color(0xFF60A5FA)),
      child: Semantics(
        label: 'Lineal mit $value Metern. 1 Meter sind 100 Zentimeter.',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('0 m', style: label(blue)),
                Text('$value m', style: label(blue)),
              ],
            ),
            const SizedBox(height: 4),
            SizedBox(
              height: 30,
              child: CustomPaint(painter: _RulerPainter(meters: meters)),
            ),
            const SizedBox(height: 8),
            Text('1 m = 100 cm',
                key: const ValueKey('ruler-base-relation'),
                style: label(red)),
          ],
        ),
      ),
    );
  }
}

/// Ein Lineal mit einem Abschnitt je Meter. Der erste Meter ist eingefärbt,
/// darauf bezieht sich die Beschriftung „1 m = 100 cm“.
class _RulerPainter extends CustomPainter {
  _RulerPainter({required this.meters});
  final int meters;

  @override
  void paint(Canvas canvas, Size size) {
    const blue = Color(0xFF1E3A8A);
    final body = RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, size.width, size.height),
        const Radius.circular(4));
    canvas.drawRRect(body, Paint()..color = const Color(0xFFFEF3C7));
    final segment = size.width / meters;
    canvas.drawRect(Rect.fromLTWH(0, 0, segment, size.height),
        Paint()..color = const Color(0xFFFCA5A5));
    canvas.drawRRect(
        body,
        Paint()
          ..color = blue
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
    final tick = Paint()
      ..color = blue
      ..strokeWidth = 2;
    for (var i = 0; i <= meters; i++) {
      final x = i * segment;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height * .55), tick);
    }
  }

  @override
  bool shouldRepaint(_RulerPainter old) => old.meters != meters;
}

/// Massen (kg/g) und Hohlmaße (l/ml).
///
/// Links steht die gegebene Größe, rechts ein Fragezeichen mit der gesuchten
/// Einheit, darunter die Grundbeziehung „1 kg = 1000 g“. Die umgerechnete
/// Zahl ist die Lösung und steht nicht im Bild. Früher stand rechts z. B.
/// „6000 g“.
class ScaleMeasureVisual extends StatelessWidget {
  const ScaleMeasureVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final nums = _digitsFromPrompt(task.prompt);
    final value = _readInt(data['value']) ?? (nums.isNotEmpty ? nums[0] : 1);
    final extra = nums.length > 1 ? nums[1] : 0;
    final isVolume = task.prompt.toLowerCase().contains('liter') ||
        task.prompt.toLowerCase().contains('milliliter');
    final bigUnit = isVolume ? 'Liter' : 'kg';
    final smallUnit = isVolume ? 'ml' : 'g';
    final emoji = isVolume ? '🫗' : '⚖️';
    const dark = Color(0xFF9D174D);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      decoration: _stageDecoration(const Color(0xFFF472B6)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Auf schmalen Handys passen drei Karten nur verkleinert in eine
          // Zeile; sie dürfen nie über den Kartenrand laufen.
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ScaleChip(
                  value: '$value',
                  unit: bigUnit,
                  emoji: emoji,
                  color: dark),
              if (extra > 0) ...[
                const SizedBox(width: 8),
                const Text('+',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: dark,
                        fontFamily: 'Nunito')),
                const SizedBox(width: 8),
                _ScaleChip(
                    value: '$extra',
                    unit: smallUnit,
                    emoji: emoji,
                    color: dark),
              ],
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10),
                child: Text('=',
                    style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                        color: dark,
                        fontFamily: 'Nunito')),
              ),
              _ScaleChip(
                  key: const ValueKey('scale-unknown'),
                  value: '?',
                  unit: smallUnit,
                  emoji: emoji,
                  color: const Color(0xFFA855F7)),
            ],
            ),
          ),
          const SizedBox(height: 10),
          Text('1 $bigUnit = 1000 $smallUnit',
              key: const ValueKey('scale-base-relation'),
              style: const TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: dark)),
        ],
      ),
    );
  }
}

class _ScaleChip extends StatelessWidget {
  const _ScaleChip(
      {super.key,
      required this.value,
      required this.unit,
      required this.emoji,
      required this.color});
  final String value;
  final String unit;
  final String emoji;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(LumoRadius.md),
        border: Border.all(color: color.withOpacity(0.40), width: 1.6),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.18),
              blurRadius: 8,
              offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28, height: 1.0)),
          const SizedBox(height: 4),
          Text(value,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                  color: color,
                  height: 1.0)),
          Text(unit,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: color.withOpacity(0.85))),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
//  ITER 18/B1 (2026-06-05) - 4 neue Visuals fuer K3/K4-Aufgaben
//  Schliesst die groessten Visual-Mapping-Luecken (Audit zeigte: 56%
//  aller Aufgaben fielen auf VisualType.none = nur Text+4-Buttons).
// ─────────────────────────────────────────────────────────────────────

/// Schriftliches Rechnen: Stellenwert-Tabelle (H Z E) mit zwei Zahlen
/// uebereinander + Operator-Symbol links. Reines visuelles Layout-Beispiel
/// damit das Kind sieht: 'aha, schriftlich heisst Stellen untereinander'.
class WrittenArithmeticVisual extends StatelessWidget {
  const WrittenArithmeticVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final nums = _digitsFromPrompt(task.prompt);
    final a = nums.isNotEmpty ? nums[0] : 234;
    final b = nums.length > 1 ? nums[1] : 156;
    final op = _detectOp(task.prompt);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: _stageDecoration(const Color(0xFF60A5FA)),
      child: Center(
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(LumoRadius.md),
            border: Border.all(color: const Color(0xFF60A5FA), width: 1.4),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              _digitRow(a, op: null),
              _digitRow(b, op: op),
              Container(
                width: _digitRowWidth(a, b) + 18,
                height: 2,
                color: const Color(0xFF1E3A8A),
                margin: const EdgeInsets.symmetric(vertical: 4),
              ),
              const Text(
                '?',
                style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF1E3A8A),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _detectOp(String prompt) {
    if (prompt.contains('×') || prompt.toLowerCase().contains('mal')) {
      return '×';
    }
    if (prompt.contains('-')) return '−';
    return '+';
  }

  Widget _digitRow(int value, {String? op}) {
    final digits = value.toString().split('');
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: 22,
          child: Text(
            op ?? '',
            style: const TextStyle(
              fontFamily: 'Nunito',
              fontSize: 28,
              fontWeight: FontWeight.w900,
              color: Color(0xFF1E3A8A),
            ),
          ),
        ),
        for (final d in digits)
          Container(
            width: 36,
            height: 44,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFFEF9C3),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: const Color(0xFFFCD34D)),
            ),
            child: Text(
              d,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: Color(0xFF7C2D12),
              ),
            ),
          ),
      ],
    );
  }

  double _digitRowWidth(int a, int b) {
    final maxDigits = a.toString().length > b.toString().length
        ? a.toString().length
        : b.toString().length;
    return 22.0 + maxDigits * 40.0;
  }
}

/// Zeigt nur, was gegeben ist: den Vorrat (als Hunderter, Zehner und Einer)
/// und die leeren Gruppen. Wie viel in jeder Gruppe landet, ist die Lösung
/// und steht deshalb nicht im Bild. Früher stand in jeder Gruppe das
/// Ergebnis („Gruppe 1 · 19“).
class DivisionGroupsVisual extends StatelessWidget {
  const DivisionGroupsVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final expression = RegExp(r'^\s*(\d+)\s*[:÷]\s*(\d+)\s*=\s*\?\s*$')
        .firstMatch(task.prompt);
    final dividend = data['operation'] == 'division' && data['left'] is int
        ? data['left'] as int
        : int.tryParse(expression?[1] ?? '');
    final divisor = data['operation'] == 'division' && data['right'] is int
        ? data['right'] as int
        : int.tryParse(expression?[2] ?? '');
    if (dividend == null ||
        divisor == null ||
        divisor < 1 ||
        divisor > 12 ||
        dividend < 1 ||
        dividend > 9999 ||
        !_matchesDivision(task.correctAnswer, dividend, divisor)) {
      return Text(task.prompt, textAlign: TextAlign.center);
    }
    final hundreds = dividend ~/ 100;
    final tens = dividend % 100 ~/ 10;
    final ones = dividend % 10;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: _stageDecoration(const Color(0xFFA855F7)),
      child: Semantics(
        label: '$dividend Dinge sollen gerecht auf $divisor Gruppen '
            'verteilt werden.',
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Verteile $dividend Dinge gerecht auf $divisor Gruppen.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: Color(0xFF6B21A8),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              key: const ValueKey('division-supply'),
              spacing: 4,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              children: [
                for (var k = 0; k < hundreds; k++)
                  _bundle(100, 'division-supply-hundred-$k'),
                for (var k = 0; k < tens; k++)
                  _bundle(10, 'division-supply-ten-$k'),
                for (var k = 0; k < ones; k++)
                  _bundle(1, 'division-supply-one-$k'),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (var i = 0; i < divisor; i++)
                  Container(
                    key: ValueKey('division-group-$i'),
                    padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                          color: const Color(0xFFA855F7).withOpacity(0.45),
                          width: 1.2),
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('Gruppe ${i + 1}',
                          style: const TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 2),
                      const Text('?',
                          style: TextStyle(
                              fontFamily: 'Nunito',
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFF6B21A8))),
                    ]),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Die hinterlegte Lösung muss zur Rechnung passen: der Quotient oder,
  /// wenn etwas übrig bleibt, „Quotient Rest r“.
  static bool _matchesDivision(Object answer, int dividend, int divisor) {
    final quotient = dividend ~/ divisor;
    final rest = dividend % divisor;
    return rest == 0
        ? answer == quotient
        : answer == '$quotient Rest $rest';
  }

  Widget _bundle(int value, String key) => Semantics(
        label: value == 1 ? '1 Ding' : '$value Dinge',
        child: Container(
          key: ValueKey(key),
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
          decoration: BoxDecoration(
            color:
                value == 1 ? const Color(0xFFFFD081) : const Color(0xFFE2D1F7),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text('$value',
              style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      );
}

/// Displays only the given numbers. The caller may reveal a symbol after the
/// owning lesson has evaluated it; the view never supplies the missing answer.
class NumberCompareVisual extends StatelessWidget {
  const NumberCompareVisual(
      {super.key, required this.task, this.evaluatedSymbol});
  final TaskInstance task;
  final String? evaluatedSymbol;

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final prompt = comparePromptPattern.firstMatch(task.prompt.trim());
    final a = data['left'] is int
        ? data['left'] as int
        : parseGroupedNumber(prompt?.group(1) ?? '');
    final b = data['right'] is int
        ? data['right'] as int
        : parseGroupedNumber(prompt?.group(2) ?? '');
    if (a == null || b == null) return const SizedBox.shrink();
    final symbol = const ['<', '>', '='].contains(evaluatedSymbol)
        ? evaluatedSymbol!
        : '?';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: _stageDecoration(const Color(0xFFEC4899)),
      // The learning task can contain large numbers even on a compact phone.
      // Keep each number inside its own flexible viewport instead of letting
      // an intrinsic-width row overflow the right edge of the learning card.
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: _numberChip(a, color: const Color(0xFF9D174D)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Text(
              symbol,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 44,
                fontWeight: FontWeight.w900,
                color: Color(0xFF7C2D12),
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.center,
              child: _numberChip(b, color: const Color(0xFFA855F7)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _numberChip(int n, {required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(LumoRadius.md),
        border: Border.all(color: color, width: 1.6),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.20),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      // Große Zahlen in Dreiergruppen: 925 407 statt 925407.
      child: Text(
        groupedNumber(n),
        style: TextStyle(
          fontFamily: 'Nunito',
          fontSize: 36,
          fontWeight: FontWeight.w900,
          color: color,
        ),
      ),
    );
  }
}

/// Einfaches Säulendiagramm mit einem Balken je Wert der Aufgabe.
///
/// Jeder beschrifteten Kategorie ist eine Zählung oder ein fehlender Wert
/// zugeordnet. Alle Balken beginnen an derselben Grundlinie.
class SimpleBarChartVisual extends StatelessWidget {
  const SimpleBarChartVisual({super.key, required this.task});
  final TaskInstance task;

  static const _ink = Color(0xFF064E3B);
  static const _colors = <Color>[
    Color(0xFF60A5FA),
    Color(0xFFEC4899),
    Color(0xFFF59E0B),
    Color(0xFF22C55E),
    Color(0xFF8B5CF6),
    Color(0xFFFF7A2F),
  ];

  @override
  Widget build(BuildContext context) {
    final data = task.visualPayload.data;
    final rawBars = data['bars'];
    final rawLabels = data['labels'];
    if (rawBars is! List ||
        rawLabels is! List ||
        rawBars.isEmpty ||
        rawBars.length > _colors.length ||
        rawBars.length != rawLabels.length ||
        rawBars.any((value) => value != null && (value is! int || value < 0)) ||
        rawLabels.any((label) => label is! String || label.trim().isEmpty)) {
      return const Text('Keine Diagrammdaten verfügbar.');
    }
    final bars = rawBars.cast<int?>();
    final labels = rawLabels.cast<String>();
    final maxVal = bars.whereType<int>().fold<int>(1, (a, b) => b > a ? b : a);
    final labelHeight = MediaQuery.textScalerOf(context).scale(12) * 2.5 + 6;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      decoration: _stageDecoration(const Color(0xFF22C55E)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < bars.length; i++)
            Expanded(
              child: _bar(
                i,
                bars[i],
                (bars[i] ?? 0) / maxVal * 100,
                _colors[i],
                labels[i],
                labelHeight,
              ),
            ),
        ],
      ),
    );
  }

  Widget _bar(
    int index,
    int? value,
    double height,
    Color color,
    String label,
    double labelHeight,
  ) {
    return Semantics(
      key: ValueKey('chart-bar-$index'),
      label: '$label: ${value ?? 'kein Wert erfasst'}',
      excludeSemantics: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value == null ? 'Fehlt' : '$value',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: value == null ? 14 : 18,
                fontWeight: FontWeight.w900,
                color: _ink,
              ),
            ),
          ),
          const SizedBox(height: 4),
          if (height > 0)
            FractionallySizedBox(
              widthFactor: .7,
              child: Container(
                key: ValueKey('chart-value-$index'),
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius:
                      const BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ),
            ),
          Container(
            key: ValueKey('chart-baseline-$index'),
            height: 3,
            color: _ink,
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: labelHeight,
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: const TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: _ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────
//  ITER 19/B3 (2026-06-05) - Story-Stage fuer Sachaufgaben
//  Vorher: 21 Story-Szenarien (Apfelgarten, Baeckerei, Schwimmbad, ...)
//  fielen auf VisualType.none = nur Text. Jetzt: grosses Themen-Emoji
//  oben, Story-Text in einer warmen Karte, Lese-Hinweis unten.
// ─────────────────────────────────────────────────────────────────────

class StoryStageVisual extends StatelessWidget {
  const StoryStageVisual({super.key, required this.task});
  final TaskInstance task;

  @override
  Widget build(BuildContext context) {
    final emoji = _themeEmoji(task.prompt);
    final scene = storySceneImageFor(task.prompt);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: _stageDecoration(const Color(0xFFFB923C)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (scene != null)
            StorySceneFrame(scene: scene, fallback: _storyEmojiBadge(emoji))
          else
            _storyEmojiBadge(emoji),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(LumoRadius.pill),
              border: Border.all(
                  color: const Color(0xFFFB923C).withOpacity(0.45), width: 1.2),
            ),
            child: const Text(
              '📖 Lies die Geschichte langsam',
              style: TextStyle(
                fontFamily: 'Nunito',
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: Color(0xFF9A3412),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _themeEmoji(String prompt) => storyThemeEmoji(prompt);
}

Widget _storyEmojiBadge(String emoji) => Container(
      width: 84,
      height: 84,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFB923C).withOpacity(0.35),
            blurRadius: 22,
            spreadRadius: 1,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Text(emoji, style: const TextStyle(fontSize: 50)),
    );

/// Erkennt das Thema einer Sachaufgabe an ganzen Wörtern und liefert das
/// passende Bild. Befund L3: Früher wurden Wortteile gesucht, so wurde aus
/// „Paradeiser“ (enthält „rad“) ein Auto und aus „Preis“ (enthält „eis“)
/// ein Eis. Ein Schlüssel passt nur auf den Anfang eines Wortes, lange
/// Schlüssel auch auf das Ende eines zusammengesetzten Wortes
/// („Fahrrad“ hat aber eine eigene Form).
@visibleForTesting
String storyThemeEmoji(String prompt) {
  final words = RegExp(r'[a-zäöüß]+')
      .allMatches(prompt.toLowerCase())
      .map((m) => m.group(0)!)
      .toList();
  bool has(List<String> keys, {Set<String> exact = const <String>{}}) =>
      words.any((word) =>
          exact.contains(word) ||
          keys.any((key) =>
              word.startsWith(key) || (key.length >= 5 && word.endsWith(key))));

  // Reihenfolge: spezifischer zuerst.
  if (has(['apfel', 'äpfel'])) return '🍎';
  if (has(['bäcker', 'brot', 'kuchen', 'semmel'])) return '🥨';
  // Goldfische schwimmen auch, sind aber keine Schwimmer.
  if (has(['fisch', 'goldfisch', 'aquarium'])) return '🐟';
  if (has(['schwimm'])) return '🏊';
  if (has(['schule', 'schüler', 'klasse'])) return '🏫';
  if (has(['blume', 'garten', 'baum', 'bäume'])) return '🌳';
  if (has(['tier', 'haustier', 'hund', 'katze', 'hase'])) return '🐶';
  if (has(['vogel', 'vögel', 'biene'])) return '🐦';
  if (prompt.contains('€') || has(['euro', 'geld', 'cent'])) return '💶';
  if (has(['bahn'], exact: {'zug', 'züge', 'zuges'})) return '🚆';
  if (has(['auto'],
      exact: {'rad', 'räder', 'fahrrad', 'fahrräder', 'fahrrads'})) {
    return '🚗';
  }
  if (has(['stunde', 'minute'], exact: {'uhr', 'uhren'})) return '⏰';
  if (has(['schoko', 'eiskugel', 'eiscreme'],
      exact: {'eis', 'speiseeis', 'eistüte'})) {
    return '🍦';
  }
  if (has(['ball', 'spiel'])) return '⚽';
  if (has(['kerze', 'geburtstag'])) return '🎂';
  if (has(['regen', 'wolke', 'sonne'])) return '🌤️';
  return '📖';
}
