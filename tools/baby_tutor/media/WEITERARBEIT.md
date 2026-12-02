# Übergabe der Lerncoach-Arbeit

## App-Kandidat 2119

Arbeitsbasis für Android ist `feature/lumo-tafel-aktuelle-aufgabe` am Commit `00b2f239ce77553bc42dbe78cd3ea32c542a4c47`, Git-Baum `76d76e6510977d9dd6626b02e87adb3af89a9ddb`. Godot ist auf `55330e74de6d295d10fa3b9c95820cd37876489e` und Engine 4.6.3 festgelegt. Die privaten Ergebnisse der GitLab-Pipeline [3143004651](https://gitlab.com/continuum-devicce-ai-group1/lumo-lernen/-/pipelines/3143004651) gehören ausschließlich zu diesem Quellstand.

Im ersten Schuljahr führt **Mit Baby-Lumo üben → Kugelwerkstatt mit Tim** vom Startbildschirm in die reguläre Aufgabeninstanz. Tim bringt zwei Kugeln. Beide lassen sich einzeln übergeben. Nach einer falschen Antwort kann das Kind sie einzeln zählen. Erst richtig beantwortet bleibt die Lösung mit Lumos Stimme stehen, bis das Kind „Nächste Aufgabe“ wählt. Die zugehörigen Quell- und Medienwege stehen in [Kugelwerkstatt.md](Kugelwerkstatt.md).

Lokal bestanden 128 fokussierte Flutter-Tests am Kandidaten. Dazu gehören die echte Antwortauswertung, Hilfeschritte in Klasse 1 bis 4, Schließen und Wiederöffnen, Größenwechsel und der Besitz der hörbaren Wiedergabe. Die lokale Flutter-Browseraufnahme wurde bei 360 und 690 logischen Pixeln mit gesperrtem externem Netz erstellt. Der Aufnahmehost verwendet einen JavaScript-kompatiblen 63-Bit-Hash und den Audioausgang des Testtabs. Ein physisches Galaxy Z Fold7 war nicht angeschlossen. APK-Bau, Paketprüfung, Emulatorinstallation, Update und Start stehen in separaten GitLab-Jobs. Ein grüner Quelltest ersetzt keines dieser Ergebnisse.

Die Godot-Probe mit Fliegerbrille enthält 67 Knochen und die 13 zugelieferten Bewegungen. Alle 13 sind auf das violette Modell mit 27 gewichteten Knochen übertragen. Der Renderer von 2119 verwendet sieben verschiedene Körperclips in den angeschlossenen Lernwegen. Sechs weitere liegen bereits als Bewegungsdaten vor. Die Körperclips erzeugen keine Mundbewegung. Die lokal dekodierten deutschen Sprachzeilen besitzen eigene Mund-Cues.

## Separater Sicherungszweig

Dieser Zweig enthält aufbauend auf 2119 die bereits begonnene Wiedergabe mehrerer Bewegungen nacheinander. Er verbindet unter anderem Gehen und Abbremsen, Entgegennehmen und Bücken sowie Freude und Rückkehr zur Ruhe. Die Zählhilfe berücksichtigt die tatsächliche Bildschirmseite der nächsten Kugel. Am echten Zahlenstrahl verwendet die markierte Zahl eine kurze Bewegungsfolge und einen zusätzlichen Satz aus der lokalen F2-Stimme. Quellpfade sind `lib/widgets/baby_tutor/baby_tutor_mesh.dart`, `lib/features/learning/widgets/lumo_marble_tutor.dart` und `lib/features/learning/widgets/task_tutor_board.dart`.

Für die Abnahme dieser Fortsetzung fehlen der zeitliche Nachweis aller 13 Übergänge in der echten Lernansicht, die visuelle Hand- und Zielprüfung für jede Folge sowie ein eigener Android-Kandidat. Es ist keine weitere Android-Version reserviert. Vor einer Übernahme zuerst die Ergebnisse der 2119-Jobs lesen, dann den Unterschied zu 2119 prüfen. Die getrennten Quellen von 2116, 2117, 2118 und 2119 bleiben anhand ihrer Commits auffindbar.
