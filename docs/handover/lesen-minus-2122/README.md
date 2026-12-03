# Lesen und Minusrechnen im Handyformat

Jedes Bild zeigt links den Quellstand von APK 2120 (`241ce2f7`) und rechts den Lernstand `d4055e38`. Beide Ansichten stammen aus denselben Flutter-Lernbildschirmen mit den gleichen Einstellungen und Eingaben. Die Aufnahmen zeigen das Rendering im lokalen Flutter-Test. Eine Android-Installation und der Fold7-Test stehen aus.

| Bildschirm und Eingabe | Hochformat | Querformat |
| --- | --- | --- |
| Startseite beim Knopf „Geschichten lesen und erfinden“. Direkt darunter öffnet „Leseverständnis üben“ den Lesebegleiter. | [Startseite](start-hoch.webp) | [Startseite](start-quer.webp) |
| Reading Buddy → Klasse 2 → Im Winter. Das Mikrofon ist in den Elterneinstellungen ausgeschaltet. | [Still lesen](still-lesen-hoch.webp) | [Still lesen](still-lesen-quer.webp) |
| Bei der Frage nach der Nase des Schneemanns „Eine Kerze“ antippen. Im neuen Stand kann das Kind die Textstelle finden, die Antwort verbessern und „In der Bäckerei“ selbst lesen. | [Textstelle wählen](lesen-hoch.webp) | [Textstelle wählen](lesen-quer.webp) |
| Mathematik → Klasse 2 → Minus bis 20. Bei 13 − 5 drei Steine antippen. Zehn bleiben liegen. Der nächste Hinweis bezieht sich genau auf diese zehn. | [Zehnerübergang](minus-hoch.webp) | [Zehnerübergang](minus-quer.webp) |

## Reproduzieren

Der [Bildtest](../../../test/learning/lesen_minus_bildvergleich.dart) öffnet `HomeContent`, `LumoReadingBuddyScreen` und `LearningContent` mit dem App-Theme, lädt die Schrift aus der App und bedient beide Ansichten. Die Maße jeder Einzelaufnahme betragen 1080 × 2400 bzw. 2400 × 1080 Pixel. Die Vergleichsbilder setzen die Ansichten nebeneinander. Für 2120 denselben Bildtest und den Capture-Helfer im damaligen Quellstand ausführen.

```sh
LUMO_LESSON_CAPTURES=/tmp/lumo-bilder flutter test test/learning/lesen_minus_bildvergleich.dart
flutter test test/reading_buddy_assessment_test.dart test/learning/interactive_task_workspace_test.dart
```

Der Lesetest prüft sowohl die selbst gefundene als auch die ausdrücklich angeforderte Textstelle. Eine Korrektur im Übungsschritt löst keinen weiteren Eintrag im Lernprofil aus. Der Rechentest prüft Wegnehmen, Zurücklegen, die Hinweise vor und nach zehn, Neustart und Aufgabenwechsel.

Nach dem Wechsel zwischen 344 und 690 dp bleibt die bereits versuchte Textstelle mit ihrem Hinweis erhalten. In Mathematik bleiben nach dem Wechsel dieselben drei Steine in der unteren Schale. Beide Nachweise stammen aus Flutter-Fenstergrößen.

## Prüfergebnis vom 3. Dezember 2026

Auf Commit `5e50a200` bestanden mit Flutter 3.44.9 im vollständigen Lauf 4.758 Tests. 194 Tests wurden übersprungen. Der Analyzer meldete 0 Fehler, 4 bestehende Warnungen und 329 Hinweise. Der Aufgabentest stellte für 238 Themen der vier Schulstufen je ein Beispiel bei 344 und 690 dp ohne Widget-Ausnahme dar. Der vollständige Weg von der Startseite zur Winterfrage wurde zusätzlich bei ausgeschaltetem Mikrofon geprüft.
