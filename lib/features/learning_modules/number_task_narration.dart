import 'package:flutter/material.dart';

import '../../core/app_settings.dart';
import '../../core/lumo_voice.dart';

/// Uses the currently selected LUMO voice and its existing recording policy.
class NumberTaskNarration {
  const NumberTaskNarration._();

  static bool canRead(BuildContext context, AppSettings settings) =>
      settings.voiceEnabled && (ModalRoute.isCurrentOf(context) ?? true);

  static void read(
    BuildContext context,
    AppSettings settings,
    String prompt, {
    bool automatic = false,
  }) {
    if (!canRead(context, settings) ||
        (automatic && (!settings.autoReadEnabled || settings.calmMode))) {
      return;
    }
    LumoVoice.instance.speakAndWait(prompt);
  }
}
