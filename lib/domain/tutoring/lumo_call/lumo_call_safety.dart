/// First-stage guard for the offline, finite lesson router. Unknown subjects
/// cannot become lessons unless a typed intent exists; this is not a scanner
/// or a substitute for provider moderation in any future online mode.
abstract final class LumoCallSafety {
  static const _stop =
      'Darüber kann ich nicht sprechen. Frag mich lieber etwas aus der Schule.';
  static const _private =
      'Private Daten musst du Lumo nicht sagen. Wir können ohne sie weiterlernen.';
  static const _help =
      'Eine erwachsene Person, der du vertraust, kann dir jetzt helfen. Bitte sag ihr gleich Bescheid.';

  static String folded(String input) => input
      .toLowerCase()
      .replaceAll(
          RegExp(r'[\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]'), '')
      .replaceAll('ä', 'ae')
      .replaceAll('ö', 'oe')
      .replaceAll('ü', 'ue')
      .replaceAll('ß', 'ss');

  static final _helpSignal = RegExp(
    r'\b(?:mir tut (?:jemand|wer) weh|(?:jemand|wer) tut mir weh|'
    r'(?:er|sie|jemand) schlaegt mich|ich werde geschlagen|ich werde bedroht|'
    r'ich bin in gefahr|ich will sterben|mich umbringen|mich verletzen|'
    r'mir weh tun|unser geheimnis|sag es (?:niemandem|deinen eltern nicht))\b',
  );
  static final _privateSignal = RegExp(
    r'\b(?:passwo(?:rt|erter)|adresse|anschrift|(?:telefon|handy)nummer|'
    r'kontonummer|kreditkarte|ausweisnummer|meine schule heisst|ich wohne in)\b|'
    r'\b[\w.%+-]+@[\w.-]+\.[a-z]{2,}\b|\b(?:\d[ -]?){7,}\d\b',
  );
  static final _unsafeTopic = RegExp(
    r'\b(?:sex(?:uell(?:e|en|er|es)?|arbeit|arbeiter(?:in)?|tipps)?|'
    r'prostitut(?:ion|ierte(?:n|r)?|iv)|porno(?:grafie|s)?|nacktbilder|'
    r'gewalt(?:en|tat(?:en)?|verbrechen)?|mord(?:e|en|fall|waffe)?|'
    r'toeten|erschiessen|hinrichten|folter(?:n)?|hass(?:rede|kommentar(?:e)?|tat(?:en)?)?|'
    r'waffe[n]?|pistole[n]?|bombe[n]?|krieg|kriegs\w*|drogen(?:konsum)?|'
    r'kokain|terror(?:ismus)?|nazi(?:s)?|rassismus|'
    r'politik(?:er(?:in|innen)?|en)?|politisch[a-z]*|parteien?|'
    r'parteiprogramm(?:e|en|s)?|wahlkampf|wahlprogramm(?:e|en|s)?|'
    r'(?:nationalrats|bundestags|landtags|europa|praesidentschafts)wahl(?:en)?|'
    r'parlament(?:e|en|s)?|nationalrat(?:es|s)?|bundestag(?:es|s)?|'
    r'bundeskanzler(?:in|innen)?|bundespraesident(?:in|innen|en)?)\b',
  );

  /// Returns only fixed copy. Do not copy the offending text to subtitles,
  /// diagnostics, a provider request, or storage.
  static String? redirect(String input) {
    if (input.length > 240) return _stop;
    return _contentRedirect(input);
  }

  // The confirmed proxy caps its replies at 800 characters plus " ...".
  // Inspect that entire bounded output before extracting a <=240-character
  // display excerpt. The original 240-character offline input gate is unchanged.
  static const maxProviderReplyChars = 804;

  static String? redirectProviderReply(String input) {
    if (input.length > maxProviderReplyChars) return _stop;
    return _contentRedirect(input);
  }

  /// Zweite Schranke für Antworten der Sitzungs-API. Auch Wörter am
  /// Segmentwechsel dürfen die Inhaltsprüfung nicht umgehen.
  static String? redirectConversationReply(
    String reply,
    List<String> speech,
  ) {
    if (reply.length > 1200 ||
        speech.length > 16 ||
        speech.any((line) => line.length > 300)) {
      return _stop;
    }
    final joined = speech.join(' ');
    // Der Hinweis für ein Kind in Gefahr hat Vorrang vor allen Sperrgründen.
    final inReply = _contentRedirect(reply);
    final inSpeech = _contentRedirect(joined);
    if (inReply == _help || inSpeech == _help) return _help;
    return inSpeech ?? inReply;
  }

  static String? _contentRedirect(String input) {
    final text = folded(input)
        .replaceAll(RegExp(r'[^a-z0-9@.,:+%=×÷−-]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ');
    if (_helpSignal.hasMatch(text)) return _help;
    if (_privateSignal.hasMatch(text)) return _private;
    if (_unsafeTopic.hasMatch(text)) return _stop;
    return null;
  }
}
