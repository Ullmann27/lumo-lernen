import 'package:flutter/material.dart';

import '../../widgets/design/lumo_night_scope.dart';

/// Local information about the available data controls. Opening this route
/// does not initialize a recognizer, request permissions or open a website.
/// The legal operator/contact information for public store publication remains
/// a separate release requirement; this screen does not invent those details.
class LumoPrivacyScreen extends StatelessWidget {
  const LumoPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) => LumoNightScope(
        child: Builder(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Deine Daten')),
            body: SafeArea(
              top: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 760),
                  child: SingleChildScrollView(
                    key: const ValueKey('lumo-privacy-scroll'),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                    child: SelectionArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Semantics(
                            header: true,
                            child: Text(
                              'Datenschutz bei Lumo',
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Lumo merkt sich auf deinem Gerät, wo du beim '
                            'Lernen aufgehört hast. Du kannst einen Rufnamen '
                            'verwenden. Eine Adresse oder Telefonnummer '
                            'brauchst du für dein Lernprofil nicht. Schau dir '
                            'diese Hinweise gern gemeinsam mit einem '
                            'Erwachsenen an.',
                          ),
                          const _DataSection(
                            title: 'Was auf dem Gerät bleibt',
                            text: 'Zu deinem Profil gehören Name oder Rufname, '
                                'Alter und Klasse. Lumo speichert außerdem '
                                'Lernantworten, Fortschritte, Sterne und '
                                'Spielstände. Dazu kommen deine Lese- und '
                                'Schreibübungen, Journaltexte, Zeichnungen '
                                'und selbst angelegte Aufgaben. So kannst '
                                'du später weitermachen. Diese lokalen '
                                'Speicher übertragen ihre Inhalte nicht '
                                'automatisch an einen Lumo-Lernserver.',
                          ),
                          const _DataSection(
                            title: 'Lernhilfe und Stimme',
                            text: 'Die eingebauten Übungen, Lernbilder und '
                                'Erklärungen sind lokal verfügbar. Online-Chat, '
                                'neue KI-Aufgaben aus dem Internet und '
                                'Online-Stimmen sind in dieser Version '
                                'gesperrt. Frühere Einstellungen können sie '
                                'nicht einschalten. Alte gespeicherte '
                                'KI-Aufgaben werden nicht als neue '
                                'Lernaufgaben verwendet; die Sperre löscht '
                                'sie aber nicht automatisch. Die '
                                'mitgelieferten Sprachaufnahmen bleiben '
                                'verfügbar. Für neue, auf dem Gerät '
                                'gesprochene Sätze gelten die separat '
                                'angezeigten Modellbedingungen.',
                          ),
                          const _DataSection(
                            title: 'Mikrofon und Spracheingabe',
                            text: 'Du entscheidest, ob du etwas sprechen '
                                'möchtest. Lumo benötigt das Mikrofon nur '
                                'für eine aktiv gestartete Spracheingabe. '
                                'Die App verwendet die gerätelokale '
                                'Android-Erkennung. Ist sie nicht verfügbar, '
                                'wird kein Online-Erkenner als Ersatz '
                                'gestartet. Die anderen Eingabemöglichkeiten '
                                'bleiben verfügbar. Die Mikrofonberechtigung '
                                'kannst du in den Android-Einstellungen '
                                'wieder entziehen.',
                          ),
                          const _DataSection(
                            title: 'Fotos und Scanner',
                            text: 'Ein Bild wird erst übernommen, wenn du '
                                'die Foto- oder Scannerfunktion auswählst. '
                                'Die Texterkennung arbeitet auf dem Gerät. '
                                'Dafür verwendet Lumo Google ML Kit. Google '
                                'beschreibt für dieses SDK technische '
                                'Diagnose- und Nutzungsdaten, beispielsweise '
                                'Gerätemodell, Appversion, '
                                'Installationskennungen und Laufzeiten. '
                                'Lokale Texterkennung bedeutet deshalb '
                                'nicht, dass die gesamte Funktion ohne '
                                'Verbindungen auskommt. Du kannst die '
                                'eingebauten Übungen auch ohne Foto nutzen. '
                                'Verwende möglichst Bilder ohne Namen, '
                                'Adressen oder andere private Angaben.',
                          ),
                          const _DataSection(
                            title: 'Spielen und Teilen',
                            text: 'Spielstände gehören zu den lokalen '
                                'Appdaten. Ein geteiltes Kart-Geisterrennen '
                                'kann einen Spielernamen, das gewählte Kart '
                                'und die gefahrene Linie enthalten. Beim '
                                'Teilen wählst du eine andere App oder einen '
                                'Empfänger. Frage vorher einen Erwachsenen. '
                                'Bereits geteilte Kopien werden durch einen '
                                'späteren lokalen Reset nicht bei ihren '
                                'Empfängern gelöscht.',
                          ),
                          const _DataSection(
                            title: 'Sicherungen bewusst speichern',
                            text: 'Im Elternbereich kann ein Erwachsener '
                                'eine Sicherungsdatei exportieren. Sie kann '
                                'Kinderprofile, Lernstände, Journal, Sterne, '
                                'eigene Aufgaben und Spiele enthalten. Der '
                                'gewählte Android-Dateianbieter bestimmt '
                                'den Speicherort; das kann auch ein '
                                'Cloudspeicher sein. Die Sicherung ist nicht '
                                'durch eine eigene Inhaltsverschlüsselung '
                                'geschützt. Bewahre sie deshalb an einem '
                                'geschützten Ort auf und teile sie nur '
                                'bewusst.',
                          ),
                          const _DataSection(
                            title: 'Daten ansehen und zurücksetzen',
                            text: 'Im Elternbereich findest du Lernberichte, '
                                'die Verwaltung alter Lerndaten und die '
                                'Spielstandverwaltung. Ein vollständiger '
                                'Profilreset verlangt eine gesonderte '
                                'Bestätigung. Prüfe vorher, ob du eine '
                                'Sicherung behalten möchtest. Exportierte '
                                'Dateien musst du an ihrem Speicherort '
                                'selbst löschen. Ein lokaler Reset löscht '
                                'keine früher an andere Empfänger '
                                'übertragenen Daten.',
                          ),
                          const _DataSection(
                            title: 'Fehlerprotokolle',
                            text: 'Lumo bewahrt ein begrenztes Fehlerprotokoll '
                                'auf dem Gerät auf. Du kannst es im '
                                'Elternbereich kopieren oder löschen. Es '
                                'wird nicht automatisch an den Entwickler '
                                'gesendet. Fehlertexte können private '
                                'Angaben enthalten. Lass einen Erwachsenen '
                                'den Text prüfen, bevor ihr ihn weitergebt.',
                          ),
                          const _DataSection(
                            title: 'App-Aktualisierungen',
                            text: 'Bei der Familienversion können Eltern '
                                'bewusst auf GitHub nach einer neuen Version '
                                'suchen und ein Paket laden. Dabei erhält '
                                'GitHub technische Verbindungsdaten wie die '
                                'IP-Adresse. Storeversionen werden über '
                                'ihren jeweiligen Store aktualisiert. '
                                'Diese Datenseite selbst lädt keine '
                                'Internetseite und benötigt kein Netzwerk.',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class LumoPrivacyButton extends StatelessWidget {
  const LumoPrivacyButton({super.key, this.label = 'Datenschutz lesen'});

  final String label;

  @override
  Widget build(BuildContext context) => TextButton.icon(
        style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
        onPressed: () => Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder: (_) => const LumoPrivacyScreen(),
          ),
        ),
        icon: const Icon(Icons.privacy_tip_outlined),
        label: Text(label),
      );
}

class _DataSection extends StatelessWidget {
  const _DataSection({required this.title, required this.text});

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
            const SizedBox(height: 8),
            Text(text, style: const TextStyle(height: 1.5)),
          ],
        ),
      );
}
