import 'package:flutter/material.dart';

import '../../core/lumo_external_service_policy.dart';
import '../../theme/lumo_visual_tokens.dart';

/// Describes this candidate's available help without promising that unrelated
/// microphone, camera, update or multiplayer services never process data.
class LocalLumoHelpNotice extends StatelessWidget {
  const LocalLumoHelpNotice({super.key});

  @override
  Widget build(BuildContext context) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Lokale Lumo-Lernhilfe',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: LumoVisualTokens.white)),
          SizedBox(height: 8),
          Text(LumoExternalServicePolicy.localHelpMessage,
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 14,
                  height: 1.4,
                  color: LumoVisualTokens.white)),
          SizedBox(height: 8),
          Text(
              'Aufgaben, schrittweise Hinweise, Lernbilder und gespeicherte '
              'Lernberichte bleiben verfügbar. Lumo Frei nutzt Aufnahmen '
              'und nach Sprachlizenz-Freigabe das enthaltene lokale Sprachmodell. '
              'Mikrofon und Kamera haben eigene Einstellungen.',
              style: TextStyle(
                  fontFamily: 'Nunito',
                  fontSize: 13,
                  height: 1.4,
                  color: LumoVisualTokens.muted)),
        ],
      );
}
