# LUMO Lernen · Kugelwerkstatt und Rokoko-Bewegungen

Auftrag LUMO-TUTOR-MURMEL-20261202. Basis ist der geprüfte Host-Arbeitszweig
`integration/lumo-lernobjekte-2116`, Commit
`9d59d0852ed1e8e26f18f38908e9803c9a369c79`. Änderungen beschränken sich
auf die Flutter-Lernoberfläche, gezielte Tests und diese Übergabe.
Godot-Pin, APK-Version, Missions- und Lernfortschrittslogik bleiben erhalten.

## Fertiger Umfang der Änderung

- Die reguläre Lernfläche bietet bei strukturierten Plusaufgaben der ersten
  Klasse bis 10 mit zwei positiven Summanden „Mit Lumo und Tim üben“ an.
  Der Renderer prüft vorher, dass Summanden und richtige Antwort zusammenpassen.
- Original-Baby-LUMO, gezeichneter Tim, getrennte Murmelfarben, verschiebbare
  Murmeln und Tafel sind laufende Flutter-Einzelelemente. Die Tafel zeigt
  zunächst nur die Ausgangsmenge und nach Tims Ankunft die Rechnung ohne
  Ergebnis. Die richtige Auswahl vervollständigt sie. Beim falschen Tipp
  hilft LUMO beim Zählen, ohne die Lösung einzublenden.
- Jedes Kind kann die Erklärung in eigenem Tempo durchgehen, wiederholen oder
  schließen. Die Mini-Übung benotet die ursprüngliche Aufgabe nicht.
- Die Szene verwendet die bestehende, von Elternregeln gesteuerte LumoVoice
  und ihren Wiedergabebesitz. Wenn eine Zeile nicht gesprochen werden kann,
  bleibt sie lesbar. Keine neue Cloudfreigabe, Aufnahme oder externe Stimme.
  Tims Beitrag ist dargestellt, nicht mit einer zweiten Stimme vorproduziert.
- Es gibt keine Garantie für Audio mit jeder Stimmeneinstellung. Plattform-,
  Layout-, Audio- und Geräteabnahme sind von der Dart-Logikprüfung getrennt.

## Rokoko Create

Im bestehenden browserbasierten Projekt „Rokoko Create“ im **Heinz Team**
sind fünf neue, eindeutig mit LUMO gekennzeichnete Körperbewegungsentwürfe
gespeichert. Jede Speicherung wurde bestätigt. Der Zähler ging in diesem Lauf
von 100 auf 105 von 1.000 Clips. Das Videokontingent blieb bei 0/30 Sekunden.
Die Präfixe am Anfang des Prompttexts identifizieren die Clips.

| Clip | Bewegung | App-Phase |
|---|---|---|
| LUMO MATHE_01 | Knapp gehen, bremsen, drehen, zur Klasse schauen | LUMO kommt zur Tafel |
| LUMO MATHE_02 | Tafelpunkt zeigen, kurz halten, zur Klasse blicken | Zahl bzw. Rechnung hervorheben |
| LUMO MATHE_03 | Tim tritt auf und zeigt zwei hohle Hände | Zweite Menge erscheint |
| LUMO MATHE_04 | Tim reicht die Hände vor und zieht sie zurück | Tims Kugeln geben |
| LUMO MATHE_05 | LUMO nimmt mit beiden Händen entgegen | Empfang und gemeinsames Zählen |

Das sind Bewegungen auf der Rokoko-Vorschaufigur. Kein FBX-Export oder
Transfer auf ein Baby-LUMO-3D-Rig ist bestätigt. Die App-Änderung nutzt
deshalb die vorhandenen 2D-Sprites und das bestehende Zeigewerkzeug. Hände,
Blick, Murmeln, Tafel, Sprache und Antwort bleiben separat steuerbar.
Wenn Rokoko Studio verfügbar ist, zuerst MATHE_01 und MATHE_02 exportieren,
Figur/Rig und Achsen prüfen, auf das freigegebene Baby-LUMO-Modell retargeten
und den laufenden Hilfeablauf beibehalten. MATHE_04/05 sind Einzelclips.
Die App bestimmt das gemeinsame Ereignis für den Objektwechsel selbst.
Kein Standbild oder aufgezeichneter Film als Ersatz für den Hilfeablauf.

## Ausbauvorschlag für die echte Lernwerkstatt

Dies ist eine Produktmatrix für den Ausbau, kein Nachweis bereits implementierter
Lektionen und keine amtliche Lehrplanzuweisung. Vor Zuordnung die vorhandenen
Aufgabenkennungen und Einheiten im Produkt abgleichen. Pro Aufgabe zuerst
das tatsächliche Lernobjekt und danach die passende erzählerische Geste wählen.

| Lernbereich | 1. Klasse | 2. Klasse | 3. Klasse | 4. Klasse |
|---|---|---|---|---|
| Rechnen | Kugeln geben und wegnehmen, Zahlen zerlegen | Zehner auffüllen, Einer und Zehner tauschen, Gruppen legen | Einmaleins, gerecht teilen, Sachaufgaben mit Zwischenfrage | Mehrschrittige Sachaufgabe, Bruchteile, Stellenwerte und Überschlag |
| Größe und Raum | Formen sortieren, länger/kürzer | Uhr stellen, Geld legen, Längen vergleichen | Zeitspannen, Maße, Symmetrie | Umfang/Fläche unterscheiden, Maße umwandeln, Diagramme erklären |
| Lesen und Deutsch | Laute zu Zeichen legen, Silben sprechen, Wörter lesen | Kurze Sätze ordnen, Wortfamilien und Mehrzahl | Textstellen als Belege markieren, Wortarten und Zeiten | Text zusammenfassen, Satzzeichen erklären, Sätze überarbeiten |
| Schreiben | Buchstabenform vormachen und nachfahren | Wörter aufbauen, wiederkehrende Schreibmuster | Wortbausteine, Diktat mit Selbstkontrolle | Einen Text planen, prüfen und gezielt überarbeiten |
| Sachunterricht | Wetterbilder, Sinne und Jahreszeiten sortieren | Pflanzenentwicklung und sichere Verkehrsentscheidungen | Stationen des Wasserkreislaufs und Beobachtung vergleichen | Vermutungen mit Beobachtungen vergleichen und Ergebnisse erklären |
| Englisch | Hören und passenden Gegenstand antippen | Kurze Fragen und Antworten im Rollenspiel | Dialog und Bildfolge zuordnen | Kurzen Dialog verstehen, passende Sätze auswählen und begründen |
| Logik und Lernwerkstatt | Formen und Farben nach Muster legen | Fehlendes Element mit Regel begründen | Aufgaben sortieren und Lösungswege vergleichen | Mehrere Regeln prüfen, Ergebnistabelle und Gegenbeispiel nutzen |

Jede Erklärung trennt Einstieg, sichtbares Modell, eigenes Ausprobieren,
Hinweis bei Fehlern und Rückkehr in die Aufgabe. Benutze möglichst wenige
wiederverwendbare Körperbewegungen. Für Zahlen, Aufgabenobjekte, sprachliche
Erklärung und Bewertung bleiben die jeweiligen App-Daten führend.

## Abnahme vor einer Test-APK

- Flutter-Widgettest bei 360 dp ausführen und um Fold-/Großschriftfälle ergänzen.
- Sicherstellen, dass der tatsächliche Aufgabenrenderer den Einstieg für eine
  regulär erzeugte Aufgabe der ersten Klasse anzeigt und nicht in Prüfmodi.
- Öffnen, Vorlesen, falschen Tipp, richtige Auswahl, Wiederholen, Schließen
  und Aufgabenwechsel getrennt prüfen. Audio im Flugmodus mit korrekt
  eingerichtetem lokalem Profil sowie bei stummer Stimme testen.
- 2D-Nachweis und späteren übertragenen Rokoko-Clip getrennt dokumentieren.
  Die APK-Produktion verlangt den vorhandenen Host-/Godot-Standard.
