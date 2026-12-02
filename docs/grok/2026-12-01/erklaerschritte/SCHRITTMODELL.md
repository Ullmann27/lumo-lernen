# Schrittmodell für Erklärschritte (Plus, Minus, Mal)

Stand 2026-12-01, Bot A, Branch `lumo-a/erklaerschritte-modell`, Basis
`integration/lumo-grok-20261201` @29c16a35, Draft-PR #599.

## Zweck

Ein reines Dart-Datenmodell für Erklärschritte, an das Bot B Baby-LUMO,
Animation und Stimme anschließt. Dieser PR baut **keine** UI, keine Animation
und keine Sprachausgabe. Die Beispiele sind nur Daten und noch nirgends
eingebaut.

Dateien:

- `lib/domain/tutoring/erklaer_schritte.dart`: Modell und Adapter
- `lib/domain/tutoring/erklaer_beispiele.dart`: fünf Beispiel-Erklärungen
- `test/tutoring/erklaer_schritte_test.dart`: Tests

Keine Flutter-Abhängigkeit (nur `lumo_nachhilfe.dart`, das selbst reines Dart
ist). Alle Klassen sind unveränderlich und haben `==`/`hashCode`.

## Grundsatz: Erweiterung der Nachhilfe, kein Konkurrenzmodell

Die moderne Nachhilfe (`lib/domain/tutoring/lumo_nachhilfe.dart`,
`nachhilfe_rechenwege.dart`, `lib/features/tutoring/lumo_nachhilfe_screen.dart`
usw.) bleibt unverändert. In diesem PR wurde dort **keine Zeile geändert oder
entfernt** (vor jedem Push mit `git diff --stat` geprüft).

Das Schrittmodell verwendet die vorhandenen Typen statt eigener Kopien:

| Bedarf | verwendet | neu im Schrittmodell |
| --- | --- | --- |
| Operation, Operanden, Ergebnis | `NachhilfeAufgabe` (`typ`, `a`, `b`, `ergebnis`) | `ErklaerRechenart` nur als Sicht darauf (+ `geteilt` fürs Halbieren) |
| Lösungsweg | `NachhilfeWeg` | – |
| Hilfestufe (Hilfeleiter) | `NachhilfeStufe` (→ `LumoTutorHelpLevel`) | – |
| wer handelt | `NachhilfeAkteur` | – |
| Fehlerdiagnose | `NachhilfeFehlermuster`, `LumoNachhilfe.erkenneFehler`, `wegFuer` | – (unverändert nutzen) |
| Material / Handgriff | `NachhilfeAktion` | `ErklaerBild` (typisiert, mit `==`), übersetzt per `toNachhilfeAktion()` |
| Schritt | `NachhilfeSchritt` | `ErklaerSchritt` (+ `reihenfolge`, `rechnung`, `mitmachFrage`), `toNachhilfeSchritt()` |
| Ablauf | `NachhilfePlan` | `Erklaerung`, `toNachhilfePlan()` (Einbahn) / `Erklaerung.ausPlan(plan)` |

### Richtung: die Erklärung ist die Quelle

- **Erklärung → Plan (`toNachhilfePlan`) ist eine vereinfachende Einbahn**
  für die bestehenden Nachhilfe-Widgets. Wer die Erklärung braucht (B für
  Animation, Stimme, Mitmachfragen), arbeitet mit der `Erklaerung` selbst,
  nicht mit dem daraus gebauten Plan.
- **Verlustfrei ist nur Plan → Erklärung → Plan** (`ausPlan(p).toNachhilfePlan()`
  hat dasselbe JSON wie `p`).
- **Erklärung → Plan → Erklärung verliert:**
  - die `id` der Erklärung (`ausPlan` bildet sie neu aus Aufgabe, Weg, Stufe),
  - das typisierte Bild (zurück kommt nur `BestehendeAktion`),
  - die Zwischenrechnung (`rechnung`) jedes Schritts,
  - den Text der Mitmachfrage (`MitmachFrage.frage`; zurück steht dort der
    Sprechtext) und `MitmachFrage.rechnung`,
  - die Trennung `fehlerHilfe` / `hilfe` (es bleibt `fehlerHilfe ?? hilfe`,
    zurück als allgemeine `hilfe`),
  - „nicht gesetzt“ bei `lob` (wird das Standard-Lob `lobFuer(weg)`) sowie
    bei `einleitung` und `abschluss` (werden `''`).
- **Zusammenfallende Bilder** in `toNachhilfeAktion()`:
  - `Huepfen` und `Abziehen` → `huepfen`,
  - `Hervorheben`, `Tauschen` bei Plus/Minus und `PlaettchenLegen` mit Summe
    über 20 → `zeigen`,
  - `FeldZeigen`, `ReiheHinzufuegen`, `Verdoppeln`, `Halbieren` und
    `Tauschen` beim Mal → `punkte`, teils mit identischem Ergebnis (z. B.
    `Verdoppeln(zeilen: 2, spalten: 6)` = `FeldZeigen(zeilen: 4, spalten: 6, markiert: 2)`),
  - `PlaettchenLegen` beschreibt den Zielzustand: `(liegen: 8, dazu: 2)` und
    `(liegen: 0, dazu: 10)` ergeben dieselben Perlen.

Festgehalten in `test/tutoring/erklaer_schritte_einbahn_test.dart`.

Abbildung im Detail:

- `ErklaerSchritt.toNachhilfeSchritt()`: `id`→`id`, `akteur`→`akteur`,
  `sprechtext`→`text`, `bild.toNachhilfeAktion()`→`aktion`,
  `mitmachFrage.erwartet`→`frage`, `mitmachFrage.fehlerHilfe ?? hilfe`→`hilfe`.
- `ErklaerSchritt.ausNachhilfeSchritt(s, reihenfolge)`: übernimmt einen
  vorhandenen Schritt; das Bild wird `BestehendeAktion(s.aktion)`, `s.frage`
  wird eine `MitmachFrage` mit dem Schritttext als Frage.
- `Erklaerung.ausPlan(LumoNachhilfe().plan(aufgabe, weg, stufe))` übernimmt
  jeden bestehenden Nachhilfe-Plan. Getestet: für 8+7, 6+8, 15−7, 37+25,
  62−25, 4·6 und 8·9 mit allen Wegen aus `wegeFuer` und allen fünf Stufen
  ist `ausPlan(plan).toNachhilfePlan().toJson() == plan.toJson()`.
- Die Nachhilfe-Regel „an der Originalaufgabe nie das Ergebnis“
  (`NachhilfeStufe.anOriginal`) prüft `Erklaerung.pruefe()` mit.

Damit kann B dieselbe Darstellung für beides nutzen: für bestehende
Nachhilfe-Pläne (über `ausPlan`) und für neue Erklärungen wie die Beispiele.
Neue Erklärungen bleiben dabei als `Erklaerung` die Quelle; ihren Plan nur
für die bestehenden Widgets bilden, nie zurückübersetzen.

## Klassen und Felder

```dart
enum ErklaerRechenart { plus, minus, mal, geteilt }
// .zeichen ('+', '−', '·', ':'), .rechne(a, b) → int? (Teilen nur ohne Rest),
// ErklaerRechenartInfo.ausTyp(NachhilfeTyp)

class Zwischenrechnung {
  const Zwischenrechnung(int links, ErklaerRechenart art, int rechts, int ergebnis);
  bool get stimmt;                       // rechnet nach
  bool istAufgabe(NachhilfeAufgabe a);   // genau die Aufgabe selbst?
  String get text;                       // '8 + 2 = 10'
}

sealed class ErklaerBild {
  String get art;                 // stabiler Schlüssel, z. B. 'zerlegen'
  Map<String, int> get werte;     // Parameter
  NachhilfeAktion toNachhilfeAktion();
  Map<String, Object> toJson();
}
```

| `ErklaerBild` | Felder | `art` | in `NachhilfeAktion` |
| --- | --- | --- | --- |
| `PlaettchenLegen` | `liegen`, `dazu` (`danach`) | `plaettchenLegen` | `perlen(min(danach,10), danach−10)`; über 20: `zeigen` |
| `ZehnerBuendeln` | `zehner = 0`, `einer` (`zehnerDanach`, `einerDanach`) | `zehnerBuendeln` | `stangen(zehner: zehnerDanach, einer: einerDanach)` |
| `Zerlegen` | `ganz`, `teil1`, `teil2` (`stimmt`) | `zerlegen` | `zerlegen(ganz, teil1, teil2, [[teil1, teil2]])` |
| `Huepfen` | `von`, `nach` | `huepfen` | `huepfen(von, nach)` |
| `Abziehen` | `von`, `weg` (`rest`) | `abziehen` | `huepfen(von, rest)` (Rücksprung am Zahlenstrahl) |
| `FeldZeigen` | `zeilen`, `spalten`, `sichtbar = zeilen`, `markiert = 0`, `geister = 0`, `gedreht = false` | `feldZeigen` | `punkte(...)` 1:1 |
| `ReiheHinzufuegen` | `zeilenVorher`, `spalten` | `reiheHinzufuegen` | `punkte(zeilen: zeilenVorher+1, …, markiert: zeilenVorher)` |
| `Tauschen` | `links`, `rechts`, `rechenart` | `tauschen` | Mal: `punkte(…, gedreht: true)`; sonst `zeigen` |
| `Verdoppeln` | `zeilen`, `spalten` (`zeilenDanach = 2·zeilen`) | `verdoppeln` | `punkte(zeilen: 2·zeilen, …, markiert: zeilen)` |
| `Halbieren` | `zeilen` (gerade), `spalten` (`geht`, `zeilenDanach`) | `halbieren` | `punkte(zeilen: zeilen/2, …, markiert: zeilen/2)` |
| `Hervorheben` | `ziel` (z. B. `luecke`, `zehner`, `spalte`, `ergebnis`), `wert?` | `hervorheben` | `zeigen` |
| `BestehendeAktion` | `aktion` (`NachhilfeAktion`) | `nachhilfe:<art>` | `aktion` unverändert |

Punktefelder folgen der Nachhilfe-Konvention: „a · b“ heißt a Reihen mit je
b Punkten.

```dart
class MitmachFrage {
  const MitmachFrage({required String frage, required int erwartet,
      Zwischenrechnung? rechnung, String? fehlerHilfe});
  static int? lies(Object? eingabe);   // int oder Text, '−' wird '-'
  bool pruefe(Object? eingabe);        // lies(eingabe) == erwartet
  bool get stimmig;                    // rechnung stimmt und ergibt erwartet
}

class ErklaerSchritt {
  const ErklaerSchritt({required String id, required int reihenfolge,
      required ErklaerBild bild, required String sprechtext,
      NachhilfeAkteur akteur = NachhilfeAkteur.lumo,
      Zwischenrechnung? rechnung, MitmachFrage? mitmachFrage, String? hilfe});
  NachhilfeSchritt toNachhilfeSchritt();
  static ErklaerSchritt ausNachhilfeSchritt(NachhilfeSchritt s, int reihenfolge);
}

class Erklaerung {
  const Erklaerung({required String id, required NachhilfeAufgabe aufgabe,
      required NachhilfeWeg weg, required NachhilfeStufe stufe,
      required List<ErklaerSchritt> schritte, NachhilfeAufgabe? original,
      String? einleitung, String? lob, String? abschluss});
  NachhilfeAufgabe get original;       // ohne Angabe = aufgabe
  ErklaerRechenart get rechenart; int get a; int get b; int get ergebnis;
  List<ErklaerSchritt> get geordnet;   // nach reihenfolge
  bool get reihenfolgeEindeutig;       // 1 … n, ohne Doppel und Lücken
  bool get idsEindeutig;
  List<String> pruefe();               // leer = in Ordnung
  NachhilfePlan toNachhilfePlan();
  static Erklaerung ausPlan(NachhilfePlan plan);
}
```

## Beispiele (`ErklaerBeispiele`)

Alle mit `NachhilfeStufe.vorzeigen`, weil sie bis zum Ergebnis vorrechnen.
Als Hilfe zu einer offenen Aufgabe gehören sie deshalb, wie in der Nachhilfe,
an eine Zwillingsaufgabe.

| id | Aufgabe | Weg | Zwischenrechnungen |
| --- | --- | --- | --- |
| `plus_8_7_zehner` | 8 + 7 | `zerlegen` | 10 − 8 = 2, 7 − 2 = 5, 8 + 2 = 10, 10 + 5 = 15 |
| `minus_15_7_zehner` | 15 − 7 | `zerlegen` | 7 − 5 = 2, 15 − 5 = 10, 10 − 2 = 8 |
| `mal_4_6_verdoppeln` | 4 · 6 | `malVerdoppeln` | 2 · 6 = 12, 12 + 12 = 24 |
| `mal_5_7_halbieren` | 5 · 7 | `kernaufgabe` | 10 · 7 = 70, 70 : 2 = 35 |
| `mal_8_9_zehnMinus` | 8 · 9 | `malZehnerMinus` | 8 · 10 = 80, 8 · 1 = 8, 80 − 8 = 72 |

Der letzte Schritt jeder Erklärung trägt die Aufgabe selbst als Rechnung
(z. B. 8 + 7 = 15).

## Weitere Einmaleins-Wege in der Nachhilfe (Freigabe Leitung 15:25)

In `lumo_nachhilfe.dart` / `nachhilfe_rechenwege.dart` gibt es zwei neue
`NachhilfeWeg`-Werte. Sie kommen in `wegeFuer` immer **nach** allen
bisherigen Wegen; der bisherige Standard bleibt der erste Weg.

| Weg | gilt für | Rechnung | bisheriger Standard (unverändert zuerst) |
| --- | --- | --- | --- |
| `malVerdoppeln` | 4er- und 8er-Reihe, b ≥ 2 | 4 · b: 2 · b, dann verdoppeln; 8 · b: 2 · b → 4 · b → 8 · b | 4 · b = 5 · b − b; 8 · b = 10 · b − 2 · b |
| `malZehnerMinus` | a · 9 mit 2 ≤ a ≤ 9 | a · 10, in jeder Reihe 1 zu viel (a), a · 10 − a | `kernaufgabe` (z. B. 10 · 9 − 2 · 9) |

5 · 7 als Hälfte von 10 · 7 ist schon der bestehende Kernaufgaben-Weg der
5er-Reihe; dafür war nichts Neues nötig.

Erreichbar sind die neuen Wege wie jeder weitere Weg: über „Anders zeigen“
(`naechsterWeg`) und über den Methodenwechsel (`wegFuer(schonVersucht: …)`),
wenn der bisherige Weg nicht geholfen hat. Ohne Fehlermuster startet die
Nachhilfe weiter beim bisherigen Weg.

Zwillingsaufgaben: Für die bisherigen Wege werden genau dieselben Zwillinge
gewählt wie vorher (die Zwillingssuche vergleicht nur die bisherigen Wege).
Geprüft: Alle Pläne der bisherigen Wege (Einmaleins vollständig, Plus/Minus
bis 20 vollständig, bis 100 als Stichprobe; alle Stufen, 10 158 Zeilen JSON)
sind vor und nach der Änderung byte-gleich. Für die neuen Wege bleibt der
Zwilling in derselben Reihe bzw. bei · 9.

Einschränkung: Das Punktefeld kennt keine gedachten Spalten (Vertrag
`spalten == b`). Beim Weg `malZehnerMinus` wird der zehnte Punkt jeder Reihe
deshalb nur vorgestellt; das Feld zeigt weiter a Reihen zu je 9.

## Anschluss für B

- Abspielen: `for (final s in erklaerung.geordnet)`; `s.id` und `s.bild.art`
  sind stabile Schlüssel für Animationen, `s.sprechtext` ist der Satz für
  `LumoVoice.instance`, `s.bild.werte` sind die Parameter.
- Mitmachen: Gibt es `s.mitmachFrage`, wartet der Ablauf auf die Eingabe und
  prüft mit `s.mitmachFrage!.pruefe(eingabe)`. Bei falscher Eingabe:
  `fehlerHilfe ?? s.hilfe`. Baby-LUMO-Reaktionen über
  `BabyLumoReactionController` (B).
- Bestehende Nachhilfe: `Erklaerung.ausPlan(const LumoNachhilfe().plan(...))`
  liefert dieselbe Struktur; Bilder kommen dann als `BestehendeAktion`.
  Weg und Stufe wählt weiterhin `LumoNachhilfe` (`erkenneFehler`, `wegFuer`,
  `startStufe`, `naechsteStufe`).
- Für die vorhandenen Material-Widgets reicht `s.bild.toNachhilfeAktion()`;
  für Animation und Stimme das typisierte `s.bild` verwenden, weil die
  Aktion mehrere Bildarten zusammenfasst.

## Teststand (lokal, kein CI)

- `flutter analyze lib/domain/tutoring/erklaer_schritte.dart lib/domain/tutoring/erklaer_beispiele.dart test/tutoring/erklaer_schritte_test.dart`: No issues found
- `flutter test test/tutoring/erklaer_schritte_test.dart`: 35 von 35 bestanden
- `flutter test test/tutoring/nachhilfe_mal_wege_test.dart`: 15 von 15 bestanden
- `flutter test test/tutoring/erklaer_schritte_einbahn_test.dart`: 14 von 14 bestanden
- Alle 23 Testdateien, die die Nachhilfe berühren (inkl. der drei neuen):
  268 von 268 bestanden
- `flutter analyze lib/domain/tutoring lib/features/tutoring` + neue Tests:
  keine Fehler, keine Warnungen; 2 bestehende Infos in der unveränderten
  Datei `guided_language_nature_illustration.dart`

## Offen

- Ob B für `malZehnerMinus` eine gedachte zehnte Spalte zeichnen soll
  (bräuchte eine Erweiterung von `NachhilfeAktion.punkte`).
- Die Tutor-Frage „Tauschen oder Rechenrahmen zuerst“ bleibt unberührt.
