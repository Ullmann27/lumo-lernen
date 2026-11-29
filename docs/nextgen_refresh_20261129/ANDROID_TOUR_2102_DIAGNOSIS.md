# Android-Tour 2102: belegte Ursachen und begrenzte Probe-Korrektur

Stand: 29. November 2026. Die vollständige Android-Tour des Kandidaten 2102
ist **fehlgeschlagen**. Diese Korrektur und ihre lokalen Regressionstests
ändern dieses historische Ergebnis nicht. Ein neuer Kandidat muss alle
vorhandenen Freigabebedingungen erneut bestehen.

## Untersuchte Originalnachweise

- Repository: `Ullmann27/lumo-lernen`
- Quellcommit: `0354776482013480e889b52c9f1b00a641ac9b45`
- Version: `0.15.19+2102`
- [Workflow 46272889121](https://github.com/Ullmann27/lumo-lernen/actions/runs/46272889121)
- [Android-Job 141382320263](https://github.com/Ullmann27/lumo-lernen/actions/runs/46272889121/job/141382320263)
- [Artefakt 15317070292](https://github.com/Ullmann27/lumo-lernen/actions/runs/46272889121/artifacts/15317070292), `LUMO-ANDROID-TOUR-46272889121`
- Original-ZIP: **34.092.596 Bytes**, SHA-256
  `d28c5b25937a924e6a95151b6fa20b4e322b7f6bd40e95b6e48780f9ab10c28b`
- Getestete x86_64-APK: SHA-256
  `627b9ef9ba5ddce849465461799df3c46bdbb3998e09145c4acc9e812d04e73c`
- Godot-Revision: `76e9da9c572ddfdb050a7e5f7da3479cf8086515`

Das ZIP wurde über den GitHub-Artefaktzugang heruntergeladen und sein Hash
lokal mit dem von GitHub gemeldeten Digest abgeglichen. Die unten aufgeführten
XML- und PNG-Fixtures wurden als unveränderte ZIP-Mitglieder übernommen.

## 1. Lernwerkstatt: veraltete Titelerwartung

Die APK-Identität, der Appstart und das Onboarding bestanden. Der erste
Fehler trat um 14:48:36 UTC im Schritt `atelier-roundtrip` auf:
Die Probe erwartete „Lumos Lernatelier“. Der tatsächliche Android-Baum
`tour/atelier-hub-0.xml` zeigt jedoch:

- den korrekten neuen Titel **Lumos Lernwerkstatt**;
- **106 Angebote · 1. Klasse**;
- die aktiv klickbare Karte **Die Zehnerbrücke** mit Untertitel und
  **Mit Lumo entdecken**;
- einen vorhandenen Zurück-Knopf.

Der Live-Tipp auf den Startzugang funktionierte. Die Probe brach anschließend
innerhalb des geöffneten Unterbildschirms ab, bevor sie zur Hauptnavigation
zurückkehrte. Die danach gesuchten Hauptnavigationseinträge lagen somit
außerhalb dieser Route. Das erklärt die unmittelbar folgenden Fehler bei
Lernen, Spielen und Kart sowie die nicht erreichten Rennschritte.

**Korrektur:** `_atelier_roundtrip` in
[modernization_android_tour.py](../../.github/probes/modernization_android_tour.py)
erwartet den tatsächlichen neuen Hubtitel. Der Home-Zugang heißt im aktuellen
Produktcode weiterhin „Lumos Lernatelier · gemeinsam bauen“ und wird deshalb
unverändert angesprochen. Die Probe verlangt weiterhin Beispiel, reales
Zehnerfeld, „Mein Modell prüfen“, lebenden Flutter-Prozess und nutzbare
Hauptnavigation nach der Rückkehr.

## 2. Originale Kampagnen: ListTiles statt früherer Portaltexte

Die zusätzliche NativeStart-Diagnose konnte die vorhandenen Spiele
Schatzsuche, Dorfwirtschaft und Bauwelt nicht antippen, weil sie nach früheren
Portalbeschriftungen suchte. Im tatsächlichen Android-Baum sind die folgenden
Einträge sichtbar, aktiviert und klickbar:

| Szene | Tatsächlicher Titel | Tatsächlicher Untertitel |
| --- | --- | --- |
| `treasure` | Schatzsuche | Das ursprüngliche Inselabenteuer |
| `settlement` | Dorf & Wirtschaft | Dein bestehendes Dorf weiterentwickeln |
| `build` | Bauwelt · 12 Kapitel | Die eigenständige Baukampagne |

**Korrektur:** Die drei Einträge im Plan von
[native_start_diagnostics.py](../../.github/probes/native_start_diagnostics.py)
verwenden die nachgewiesenen vollständigen, mehrzeiligen ListTile-Labels und
den bestehenden Weg `ui-button`. Die echte Flutter-Oberfläche wird weiterhin
betätigt. Es gibt keinen Ersatz durch einen direkten Intent-Start.

Die acht separat vorgeschriebenen nativen Starts `run`, `quiz`, `memory`,
`chess`, `kart`, `cards`, `world` und `stars` sind im Originalbericht positiv
belegt. Eine zusätzliche lokale Auswertung dieses unveränderten Berichts mit
dem unveränderten Prüfer `scripts/verify_native_start_diagnostics.py` ergab
PASS. Das ist **keine Freigabe der gesamten Tour**. Die drei korrigierten
Kampagnen gehörten zuvor zur zusätzlichen Diagnose; ihre erfolgreiche erneute
Ausführung ist erst durch den nächsten Android-Lauf nachzuweisen.

## 3. Sternenpost: unabhängiger OCR-Fehler bei der Rückkehr

Dieser Fehler war unabhängig von der Werkstattnavigation. Nach einem
späteren Neustart gelangte die Tour in die Sternenpost. Der Freiflug wurde
beendet; das Originalbild `tour/skypost-return-search.png` zeigt
„Freiflug beendet“, eine Flugzeit von 0:54, eine Belohnung von +1 Stern und
den vollständig sichtbaren Knopf **Zur Spielewelt**. Die Probe scheiterte
dennoch bei dessen Texterkennung.

Die drei vorhandenen Graustufenvarianten von `_read_garage_footer` ließen
die Beschriftung im Originalbild aus. Eine Diagnose mit dem unveränderten
Screenshot zeigte, dass eine Neutralweiß-Maske, wie sie bereits
`creative_android_probe.image_lines` verwendet, die Buchstaben vom kräftigen
Cyanrand trennt. Die Wörter wurden exakt erkannt; bei ursprünglicher Größe
lagen die lokalen Wortkonfidenzen bei rund 92,5 und 91,2 Prozent.

**Korrektur:** `_read_garage_footer` erhält nach seinen bestehenden Varianten
eine zusätzliche OCR-Auswertung des gesamten aktuellen Bildes. Sie liest
neutrale helle Pixel in Originalgröße mit dem englischen Modell. Sprache,
Bildskalierung und OCR-Bounds sind dabei explizit. Die vorhandene exakte
Captionprüfung, Mindestkonfidenz und vertikale Suchgrenze gelten unverändert.
Es werden weder Knopfkoordinaten geraten noch bloße Farbflächen als Rückkehr
akzeptiert. Der lokale OCR-Lauf verwendet Tesseract 5.5.0 mit `eng`; der neue
Fallback verlangt ebenfalls ausdrücklich `eng`. Die bisherigen Varianten
fordern weiterhin `deu+eng` an; lokal ist `deu` nicht installiert, sodass
Tesseract dort auf das vorhandene `eng` zurückfällt. Die erneute Android-Tour
bleibt deshalb auch die maßgebliche Prüfung in der vollständigen CI-Umgebung.

Der Ablauf `_skypost_roundtrip` selbst bleibt unverändert: tatsächlicher
Freiflug, gespeicherte Mindestflugzeit, genau ein abgeschlossenes Ergebnis,
Sterne, der echte Rückkehrknopf sowie Wallet-/Result-ID-Prüfung nach Rückkehr
und erneutem Appstart bleiben erforderlich.

## Regressionen: 70 Tests bestanden, keine übersprungen

| Suite | Tests | Ergebnis | Protokoll |
| --- | ---: | --- | --- |
| `test_modernization_tour_identity.py` | 21 | PASS | [Tour, XML und Original-PNG](evidence/android-tour-selector-regression.log) |
| `test_native_start_diagnostics.py` | 40 | PASS | [NativeStart](evidence/native-start-selector-regression.log) |
| `test_verify_native_start_diagnostics.py` | 9 | PASS | [Unveränderte Freigabeprüfung](evidence/native-start-gate-regression.log) |

Die acht neuen Tourtests prüfen die echte Werkstatt-Fixture, die Koordinaten
der im Android-Baum beobachteten Zehnerbrücken-Karte, den vollständigen
Beispiel-/Modell-/Rückkehrvertrag und negative Fälle mit fehlenden Nachweisen.
Die Sternenpostfälle verwenden das unveränderte Original-PNG: der richtige
Text muss innerhalb des wirklichen Knopfes erkannt werden; ein ähnlicher
falscher Text und ein ausgeschlossener Bildbereich werden abgelehnt.

Zwei neue NativeStart-Tests gleichen die drei geplanten ListTile-Texte mit
den tatsächlich aktivierten XML-Knoten ab und dokumentieren, dass die
früheren Portalbeschriftungen in diesem Baum fehlen. Die bestehenden Tests
für Prozessidentität, vollständige ADB-Antworten, Fehlerdiagnose, echte
Startwege und Unabhängigkeit der Diagnose bleiben erfolgreich.

Ausführung:

```bash
python3 -m unittest discover -s tools/android_qa/tests -p test_modernization_tour_identity.py -v
python3 -m unittest discover -s tools/android_qa/tests -p test_native_start_diagnostics.py -v
python3 -m unittest discover -s scripts/tests -p test_verify_native_start_diagnostics.py -v
```

Die neuen Ablaufteile werden mit kontrollierten Gerätenachbildungen und den
originalen UI-Belegen geprüft. Der PNG-Test führt echte lokale OCR aus.
Diese Regressionen ersetzen keinen erneuten Android-Emulatorlauf.

## Original-Fixtures und zusätzliche Belege

Alle drei Fixtures liegen unter
[tools/android_qa/tests/fixtures/nextgen_2102](../../tools/android_qa/tests/fixtures/nextgen_2102/README.md).

| Lokale Fixture | Originales ZIP-Mitglied | SHA-256 |
| --- | --- | --- |
| `workshop_hub.xml` | `tour/atelier-hub-0.xml` | `7b27fca92fb83b78778651867cbe9e5fd71defbf253783185fc49437cc5e2599` |
| `original_campaigns.xml` | `tour/native-starts/work/treasure/treasure-1-3.xml` | `8cea681ff3440f0b81468e219a936125f2bdcad3ca9cea87b3d602d50464e885` |
| `skypost_return.png` | `tour/skypost-return-search.png` | `c05f3a1b57585be33e61858ebffe1fdb649d2d4af511eb50bb9b25148859b664` |

Weitere archivierte Nachweise:

- [Originales Tourergebnis](evidence/android-tour-2102-original-result.json)
- [Originale NativeStart-Diagnose](evidence/android-tour-2102-original-native-starts.json)
- [Auswertung der acht vorgeschriebenen nativen Starts](evidence/android-tour-2102-required-native-verification.json)
- [Relevante Original-Jobzeilen](evidence/android-tour-2102-job-excerpts.log)

## Übergabe und Freigabestatus

Geändert wurden ausschließlich die zwei Probe-Skripte, ihre zwei vorhandenen
Testdateien sowie neue Fixtures und Nachweisdokumente. App-Code, Versionsnummern,
Request-Manifeste, Workflow-Gates und Veröffentlichungslogik wurden in diesem
Paket nicht geändert. Es wurde keine Git-Aktion durchgeführt.

Kandidat 2102 bleibt gesperrt. Die Integrationsleitung übernimmt die neuen
Korrekturen in einen eindeutig neuen Kandidaten und führt dessen vollständige
Prüfkette aus. Eine erfolgreiche neue Android-Tour oder APK-Veröffentlichung
wird durch dieses Dokument nicht behauptet.
