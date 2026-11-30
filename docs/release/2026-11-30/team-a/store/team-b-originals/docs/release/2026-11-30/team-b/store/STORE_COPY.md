# Storetexte und Nachweis ihrer Aussagen

Stand: 30. November 2026. Die kopierfertigen deutschen und englischen Felder stehen vollständig in `store_copy.json`. Sie sind noch nicht veröffentlicht. Der anschließende Validierungsbericht zählt Unicode-Zeichen und UTF-8-Bytes separat.

## Einsetzbare Fassungen

Google Play: `title`, `short_description`, `full_description`, `release_notes` der jeweiligen Sprache. Titel, Kurztext und Langtext bleiben unter 30/80/4.000 Zeichen (GP06).

Samsung: derselbe Titel und Langtext können als Grundlage dienen; die veröffentlichte API nennt 100 Byte für den Titel und 4.000 Byte für die Beschreibung (SA03). Die Texte berücksichtigen auch die strengere Byte-Grenze. Das englische Listing sagt ausdrücklich, dass App und Inhalte überwiegend deutsch sind. Bei mehreren Veröffentlichungsländern ist Englisch als Standardsprache vorzusehen (SA01).

Der Text enthält bewusst keine zu bestimmende Versionsnummer, Kauf-/Kostenangabe, Supportadresse, Datenschutz-URL oder Alterseinstufung. Die Änderungsnotizen dürfen erst mit dem Kandidaten verwendet werden, der die beschriebenen Team-B-Änderungen tatsächlich enthält.

## Belegte Funktionen

| Aussage | Quellbeleg | Noch notwendiger Paketabgleich |
|---|---|---|
| Lernstufen 1 bis 4, Schwerpunkt österreichische Volksschule | `pubspec.yaml`, `lib/core/curriculum/`, `lib/core/user_profile.dart` | Onboarding, Stufenwechsel und Erreichbarkeit auf Gerät. |
| Mathematik, Deutsch, Lesen, Rechtschreibung, Englisch, Sachunterricht | `lib/features/learning/lab/learning_workshop_catalog.dart`, `lib/core/curriculum/`, `lib/features/learning_modules/` | Nur tatsächlich auswählbare Bereiche abbilden. |
| Ausgearbeitete lokale Lernhilfen | `lib/features/learning/lab/learning_workshop_guides.dart`, ergänzende Partdateien, `lib/core/lumo_visual_aid_service.dart` | Final integrierte Hilfen, Scrollen und Antworten prüfen. |
| Schreibtrainer | `lib/features/teacher_mode/letter_writing_screen.dart`, `lib/features/learning/cross_grade_writing_screen.dart` | Stift-/Touchbedienung und Speicherfortsetzung. |
| Journal mit Text und Zeichnung | `lib/features/journal/` | Tatsächliche Bearbeitung und Erhalt nach Neustart. |
| Lokale Profile und Lernstände | `lib/core/profile_repository.dart`, `lib/core/progress_repository.dart`, `lib/app/app_state.dart` | Profilwechsel, Export/Import, Reset und Android-Backup getrennt prüfen. |
| Lernziele und Zusatzfunktionen im Elternbereich | `lib/features/settings/settings_content.dart`, `lib/core/app_settings.dart` | Keine Aussage über verifizierte Elternidentität oder PIN-Schutz. |
| Integrierte Spielewelt | Hostnavigation, `config/godot-source.json`, nativer Quellpin | Team A bestätigt enthaltene Spiele, PCK und wirkliche Laufzeit. Keine Einzelspiel-, 60-FPS- oder Qualitätsklassenzusage. |
| Mikrofon/Scanner benötigen eine bewusste Freigabe | `lib/core/lumo_feature_permissions.dart`, `lib/core/lumo_speech_listener.dart`, `lib/widgets/scan_screen.dart` | Android-Berechtigungen und nativer Ablehnungspfad. |

Die Aufnahme eines Themas in den Katalog beweist keine vollständige Lehrplanabdeckung und keine gemessene Wirksamkeit. Die Texte machen dazu keine Erfolgsversprechen. Der Begriff „lokal“ bezieht sich nur auf die ausdrücklich genannten eingebauten Übungen und Hilfen; er ersetzt die Datenflussprüfung nicht.

## Screenshot-Auftrag für Team A

Es wurden keine Produkt-Screenshots erzeugt oder fremde Mockups als Laufzeit ausgegeben. Team A nimmt den identischen finalen Kandidaten mit einem eigens angelegten Testprofil auf. Keine echten Kinderdaten, Zugangstoken, Serveradressen oder private Journale verwenden.

| Motiv | Sichtbarer Zustand | Erlaubte Beschriftung |
|---|---|---|
| Lernstart | Tatsächliche Fächer-/Bereichsauswahl | Deinen Lernbereich wählen |
| Lernwerkstatt | Eine vorhandene Erklärung mit sichtbarer Aufgabe | Schritt für Schritt verstehen |
| Interaktives Material | Eine funktionsfähige Mengen-/Stellenwertdarstellung | Mit Material ausprobieren |
| Lesen oder Schreibtrainer | Echte Aufgabe, Eingabe oder Lesetext | Lesen und Schreiben üben |
| Journal | Selbst erzeugter neutraler Beispieltext und Zeichnung | Ideen im Journal festhalten |
| Elternbereich | Lernzielsteuerung ohne private Angaben | Lernziele gemeinsam einstellen |
| Spielewelt, optional | Ein vom finalen Paket tatsächlich gestartetes Spiel | Spielnamen erst nach Team-A-Abnahme nennen |

Für Play: mindestens zwei Screenshots im geforderten Format; 320 bis 3.840 Pixel, längste Kante höchstens 2,3-mal die kürzeste, JPEG oder 24-Bit-PNG ohne Alpha. Vier geeignete Bilder mit 1.080 Pixeln sind eine weitergehende Promotion-Empfehlung, keine hier behauptete allgemeine Mindestpflicht. Icon: 512 × 512 Pixel, 32-Bit-PNG, höchstens 1.024 KB; Feature-Grafik: 1.024 × 500 Pixel, JPEG oder 24-Bit-PNG ohne Alpha (GP07). Samsung-Bildfelder vor Upload an der tatsächlichen Seller-Portal-Konfiguration prüfen; keine Play-Maße als Samsung-Vorgabe ausgeben.

Pro Bild aufbewahren: SHA-256, Paketversion, APK-/AAB-SHA-256, Gerät/Android-Version, Aufnahmedatum, dargestellter Pfad und unveränderte Originalaufnahme. Marketingrahmen oder Text nur zusätzlich verwenden; sichtbare App-Inhalte nicht erfinden.
