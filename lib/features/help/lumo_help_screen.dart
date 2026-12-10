import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../theme/lumo_visual_tokens.dart';
import '../../widgets/design/lumo_night_scope.dart';
import '../../widgets/parent_lock_dialog.dart';
import '../onboarding/lumo_intro_tour.dart';
import '../tutorial/lumo_tutorial.dart';

/// Hilfe „Erste Schritte“: wie man anfängt, was man tun kann und was Eltern
/// einstellen. Die Seite ist ohne Netz lesbar. Die ausführliche Anleitung
/// liegt auf der Familien-Website und öffnet im Browser.
class LumoHelpScreen extends StatelessWidget {
  const LumoHelpScreen({
    super.key,
    this.onParentArea,
    this.guide,
    this.openGuide,
  });

  /// Adresse der Familien-Website. Solange sie leer ist, zeigt die Hilfe
  /// keinen Knopf zur Website. Nur https-Adressen werden verwendet.
  static const website = String.fromEnvironment('LUMO_WEBSITE_URL');

  /// Die Seite „Anleitung“ der Familien-Website, falls eine Adresse steht.
  static Uri? get websiteGuide => guideFor(website);

  /// Aus der gesetzten Adresse wird die Anleitungsseite; alles außer einer
  /// https-Adresse ergibt null (kein Knopf).
  static Uri? guideFor(String address) {
    final base = Uri.tryParse(address.trim());
    if (base == null ||
        base.scheme != 'https' ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty) {
      return null;
    }
    return base.replace(fragment: 'anleitung');
  }

  /// Öffnet den Elternbereich; ohne ihn fehlt der Knopf.
  final VoidCallback? onParentArea;
  final Uri? guide;
  final Future<bool> Function(Uri)? openGuide;

  static Future<void> show(BuildContext context,
          {VoidCallback? onParentArea}) =>
      Navigator.of(context).push<void>(MaterialPageRoute<void>(
          builder: (_) => LumoHelpScreen(onParentArea: onParentArea)));

  static const start = <(String, String)>[
    (
      'Fach wählen',
      'Tippe auf der Startseite auf „Lernen“ oder gleich auf ein Fach.'
    ),
    (
      'Thema wählen',
      'Such dir ein Thema aus. Lumo gibt dir eine Aufgabe nach der anderen.'
    ),
    (
      'Hilfe holen',
      'Weißt du nicht weiter? Tippe auf „Hilf mir“. Lumo kommt an die Tafel '
          'und zeigt dir den nächsten Schritt.'
    ),
    (
      'Sterne sammeln',
      'Für richtige Aufgaben bekommst du Sterne. Damit schaltest du '
          'Belohnungen frei.'
    ),
    ('Spielen', 'Unter „Spielen“ warten Lumo Kart, Memory und mehr.'),
  ];

  static const parents = <(IconData, String, String)>[
    (
      Icons.school_rounded,
      'Klasse einstellen',
      'Unter „Schule und Lernwege“ wählst du die Klassenstufe.'
    ),
    (
      Icons.record_voice_over_rounded,
      'Stimme und Vorlesen',
      'Unter „Ton und Stimme“: Lumo-Stimme, automatisches Vorlesen, '
          'Sprechtempo und Musik.'
    ),
    (
      Icons.mic_rounded,
      'Mikrofon und Kamera',
      'Beides ist am Anfang aus. Unter „Sicherheit und Funktionen“ '
          'erlaubst du es, wenn du möchtest.'
    ),
    (
      Icons.flag_rounded,
      'Erst lernen, dann spielen',
      'Unter „Lernen“ gibt es die „Tagesmission vor dem Spielen“.'
    ),
    (
      Icons.accessibility_new_rounded,
      'Ruhiger und größer',
      'Unter „Barrierefreiheit“: ruhiger Modus, große Schrift, weniger '
          'Bewegung.'
    ),
    (
      Icons.lock_rounded,
      'Elternbereich absperren',
      'Unter „Gerät und Sicherheit“ sperrst du den Elternbereich mit einer '
          'eigenen PIN ab. Ohne PIN bleibt er offen.'
    ),
    (
      Icons.save_alt_rounded,
      'Daten sichern',
      'Unter „Gerät und Sicherheit“ speicherst du Lernstände in einer Datei.'
    ),
  ];

  Future<void> _website(BuildContext context, Uri address) async {
    // Der Browser ist Sache der Erwachsenen: Bei abgesperrtem Elternbereich
    // fragt die Hilfe davor nach der PIN.
    if (!await ParentLockDialog.open(context)) return;
    final opened = await (openGuide ??
        (uri) => launchUrl(uri, mode: LaunchMode.externalApplication))(address);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Die Website ließ sich nicht öffnen.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final address = guide ?? websiteGuide;
    return LumoNightScope(
      child: Builder(builder: (context) {
        final text = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(title: const Text('Hilfe')),
          body: SafeArea(
            top: false,
            child: Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: ListView(
                  key: const ValueKey('lumo-help-scroll'),
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  children: [
                    Semantics(
                      header: true,
                      child: Text('Erste Schritte', style: text.headlineSmall),
                    ),
                    const SizedBox(height: 6),
                    const Text('So fängst du mit Lumo an.'),
                    const SizedBox(height: 14),
                    for (final (index, step) in start.indexed)
                      _HelpRow(
                        lead: CircleAvatar(
                          radius: 18,
                          backgroundColor: LumoVisualTokens.gold,
                          foregroundColor: LumoVisualTokens.night,
                          child: Text('${index + 1}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w900)),
                        ),
                        title: step.$1,
                        text: step.$2,
                      ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      key: const ValueKey('help-tutorial'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 56),
                        backgroundColor: LumoVisualTokens.gold,
                        foregroundColor: LumoVisualTokens.night,
                      ),
                      // Schließt die Hilfe und beginnt Lumos geführte Runde
                      // auf der Startseite von vorn.
                      onPressed: () => LumoTutorial.instance.restart(),
                      icon: const Icon(Icons.explore_rounded),
                      label: const Text('Tutorial erneut starten'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      key: const ValueKey('help-intro'),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 52)),
                      onPressed: () => LumoIntroTour.show(context),
                      icon: const Icon(Icons.play_circle_outline_rounded),
                      label: const Text('Lumo zeigt es dir: Intro ansehen'),
                    ),
                    const SizedBox(height: 26),
                    Semantics(
                      header: true,
                      child: Text('Für Eltern: Was du einstellen kannst',
                          style: text.titleLarge),
                    ),
                    const SizedBox(height: 6),
                    const Text('Alles steht im Elternbereich. Du findest ihn '
                        'im Menü unter „Eltern“ oder „Mehr“.'),
                    const SizedBox(height: 14),
                    for (final item in parents)
                      _HelpRow(
                        lead: Icon(item.$1,
                            color: LumoVisualTokens.cyanBright, size: 28),
                        title: item.$2,
                        text: item.$3,
                      ),
                    const SizedBox(height: 8),
                    Wrap(spacing: 10, runSpacing: 10, children: [
                      if (onParentArea != null)
                        FilledButton.icon(
                          key: const ValueKey('help-parent-area'),
                          style: FilledButton.styleFrom(
                              minimumSize: const Size(48, 52)),
                          onPressed: () {
                            Navigator.of(context).pop();
                            onParentArea!();
                          },
                          icon: const Icon(Icons.settings_rounded),
                          label: const Text('Zum Elternbereich'),
                        ),
                      if (address != null)
                        OutlinedButton.icon(
                          key: const ValueKey('help-family-home'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 52)),
                          onPressed: () =>
                              _website(context, address.removeFragment()),
                          icon: const Icon(Icons.home_outlined),
                          label: const Text('LUMO für Familien'),
                        ),
                      if (address != null)
                        OutlinedButton.icon(
                          key: const ValueKey('help-website'),
                          style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 52)),
                          onPressed: () => _website(context, address),
                          icon: const Icon(Icons.open_in_new_rounded),
                          label: const Text('Anleitung auf der Website'),
                        ),
                    ]),
                    if (address != null)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: Text('Die Website öffnet im Browser. '
                            'Dafür braucht das Gerät Internet.'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _HelpRow extends StatelessWidget {
  const _HelpRow({required this.lead, required this.title, required this.text});

  final Widget lead;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(width: 40, child: Center(child: lead)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(text),
                ],
              ),
            ),
          ],
        ),
      );
}
