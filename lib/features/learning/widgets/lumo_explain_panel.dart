import 'package:flutter/material.dart';

import '../../../core/explain/lumo_explain_model.dart';
import '../../../widgets/holo/lumo_explain_holo.dart';
import '../../../widgets/holo/lumo_holo.dart';
import '../../holo_lab/lumo_area_lab_link.dart';

/// „Lumo erklärt“ direkt bei der Aufgabe: der Tipp der aktuellen Stufe, die
/// Stellen der Aufgabe, auf die Lumo zeigt, und das Holo-Bild dazu.
///
/// Die Fläche zeigt nur an. Sie bewertet nichts und ändert weder Sterne noch
/// Lernfortschritt.
class LumoExplainPanel extends StatelessWidget {
  const LumoExplainPanel({
    super.key,
    required this.text,
    required this.level,
    this.explanation,
    this.quiet = false,
    this.accent = LumoHolo.cyan,
  });

  /// Der Tipp, den Lumo gerade gibt.
  final String text;

  /// Hilfestufe 1 bis 3.
  final int level;

  /// Lumos Erklärung zu genau dieser Aufgabe, falls es eine gibt.
  final LumoTaskExplanation? explanation;
  final bool quiet;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final own = explanation;
    final stage = level.clamp(1, 3);
    // Der Name des Wegs gehört zu Lumos eigenen Stufen. Steht ein bewährter
    // Rechentipp da, bleibt die Überschrift neutral.
    final ownText = own != null && own.steps.contains(text);
    final focus =
        own == null ? -1 : (stage - 1).clamp(0, own.anchors.length - 1);
    return Semantics(
      container: true,
      liveRegion: true,
      label: 'Lumo erklärt, Tipp $stage von 3',
      child: LumoHoloCaption(
        accent: accent,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb_rounded,
                    color: LumoHolo.gold, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    ownText ? 'Lumos Weg: ${own.way}' : 'Lumo erklärt',
                    key: const ValueKey('lumo-explain-panel-way'),
                    style: const TextStyle(
                      color: LumoHolo.gold,
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                for (var i = 1; i <= 3; i++)
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(left: 5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i <= stage
                          ? LumoHolo.gold
                          : Colors.white.withOpacity(.22),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              text,
              key: const ValueKey('lumo-explain-panel-text'),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (own != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < own.anchors.length; i++)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: (i == focus ? LumoHolo.gold : accent)
                            .withOpacity(i == focus ? .2 : .1),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: i == focus
                              ? LumoHolo.gold
                              : accent.withOpacity(.55),
                          width: i == focus ? 1.8 : 1.1,
                        ),
                      ),
                      child: Text(
                        own.anchors[i],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                ],
              ),
              if (own.model case final model?) ...[
                const SizedBox(height: 10),
                LumoExplainHolo(model: model, quiet: quiet, accent: accent),
                if (LumoAreaLabLink.of(model) case final shape?) ...[
                  const SizedBox(height: 8),
                  LumoAreaLabLink(model: shape, quiet: quiet),
                ],
              ],
              if (stage >= 3) ...[
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2, right: 7),
                      child: Icon(Icons.fact_check_rounded,
                          color: LumoHolo.mint, size: 18),
                    ),
                    Expanded(
                      child: Text(
                        own.check,
                        key: const ValueKey('lumo-explain-panel-check'),
                        style: const TextStyle(
                          color: Color(0xFFD9FFF1),
                          fontSize: 15,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}
