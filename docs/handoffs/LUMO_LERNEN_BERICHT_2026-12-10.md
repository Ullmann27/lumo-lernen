# LUMO Lernen – Bericht vom 10.12.2026

Was in der Lern-App passiert ist, wie weit es geprüft ist und was man noch
verbessern kann. Der Bericht betrifft die Lern-App (`Ullmann27/lumo-lernen`).
Spiele, Website und Filme stehen im Abschlussprompt
(`LUMO_UEBERGABE_PROMPT_2026-12-10.md`).

## 1. Kurzfassung

- Am 10.12.2026 sind bis zu diesem Bericht 46 Commits auf dem Arbeitszweig
  `claude/lumo-120min-candidate-8vwv09` dazugekommen, davon 38 mit Änderungen
  an App oder Tests und 8 reine Dokumentation. Alles ist auf GitHub gepusht,
  die Entwurfs-PR #607 bleibt offen.
- Schwerpunkte: „Lumo erklärt“ zu jeder Aufgabe, Holo-Lernflächen,
  Schultests mit Noten für die Eltern, Holo-Denktest, geführtes Tutorial,
  Einstieg beim App-Start.
- **Nichts davon ist auf einem Handy.** Es gibt keine neue APK; die letzte
  gebaute Fassung ist 2139. Alles Neue ist auf dem Entwicklungsrechner
  getestet, nicht am Gerät.
- Es wurde nichts gelöscht, kein Zweig entfernt, nichts nach `main`
  zusammengeführt, nichts veröffentlicht. Sterne, XP und Lernfortschritt
  werden von keiner der neuen Funktionen verändert.

## 2. Was neu ist

### „Lumo erklärt“ zu jeder Aufgabe
Vorher gab es oft nur einen allgemeinen Satz in der Sprechblase. Jetzt geht
die Hilfe auf die einzelne Aufgabe ein:
- eigene Erklärungen für Mathematik, Deutsch, Lesen, Rechtschreibung,
  Schreiben, Sachunterricht, Englisch und Logik;
- ein Lösungsschutz: Weg, Uhr-Schritt und Zahlenstrahl zeigen den Weg, ohne
  das Ergebnis zu verraten;
- die Tafel zeigt Weg, Anker und ein Holo-Bild zur Aufgabe;
- „Lumos Hilfe“ bündelt alle Hilfen einer Aufgabe in einem Feld;
- gezielt gebaute Hilfen aus Klasse 1 und 2 bleiben erhalten, ersetzt werden
  nur die allgemeinen Sätze.

### Holo-Lernflächen
Die Grundlage stammt vom Abend des 09.12. (holografische Lernfläche als
gemeinsamer Baustein in allen 19 Lernmodulen, Holo-Labor mit drehbaren
Körpern). Am 10.12. kam dazu:
- Flächen-Labor für Rechteck, Quadrat und eigene Formen (ohne Sterne, zum
  Ausprobieren); Flächen- und Umfangaufgaben führen direkt dorthin.
- Holo-Stunde zu Umfang und Flächeninhalt, „Schritt für Schritt mit Lumo“.
- Zahlenvergleich bis 999 mit Platten, Stangen und Würfeln.

### Schultests mit Noten
- Notenmodell 1 bis 5 nach österreichischem Muster, ausdrücklich als
  Orientierungsnote gekennzeichnet.
- Testkatalog aus dem Aufgabenpool der jeweiligen Klasse.
- Die Note sehen nur die Eltern (Karte „Schultests und Noten“ im
  Elternbereich). Das Kind bekommt eine schriftliche Rückmeldung ohne
  Notenwörter.
- Eigene Ablage: Testergebnisse ändern weder Sterne noch Lernfortschritt.

### Holo-Denktest
- Rätsel für räumliches Denken mit Hologrammen.
- Denkprofil je Bereich im Elternbereich, mit dem Hinweis „kein normierter
  IQ-Wert“.

### Tutorial und Einstieg
- Geführte erste Runde an den echten Bedienelementen: Start, Lernen, Hilfe,
  Spiele, „LUMO anrufen“.
- Eigener Übungsstand: keine Sterne, keine XP, keine Noten.
- Demo-Anruf im getrennten Testmodus mit Original-Fuchsstimme: kein Kauf, kein
  Minutenverbrauch, kein automatischer Mikrofonstart. Der Probe-Anruf wertet
  nur genau eine ganze Zahl als Antwort.
- Einstiegsvideo beim App-Start (Portal ins Lumo-Universum), überspringbar.

### Schreiben, „LUMO anrufen“, Korrekturen
- Wort-Schreibcoach und Buchstaben-Deckblatt im selben Gewand wie der
  Schreibcoach.
- „LUMO anrufen“ startet im Vorschau-Paket lokal ohne Minutenkonto; Premium
  bleibt gesperrt.
- Zehner-Werkstatt ist bei Zehner-Einer-Aufgaben wieder direkt erreichbar.
- Rechteck-Bild zeigt die Maße vollständig und in echter Proportion.
- Zwei Sachunterrichtsfragen (Abbiegen, Monate) passten nicht zur Antwort und
  sind korrigiert; Satzglieder-Karten und Logik-Begriffe ebenso.

## 3. Wie weit es geprüft ist

| Prüfung | Ergebnis |
|---|---|
| `flutter analyze` | keine Fehler; 393 Hinweise und Warnungen im Bestand |
| Gesamte Testreihe am Stand `b45804eff` | in zwei Läufen: 4030 bestanden bis zum Abbruch am Zeitlimit, dann 2733 bestanden und 118 übersprungen; 18 beim Abbruch aktive Dateien einzeln nachgeholt, 100 bestanden |
| Tutorial nach der letzten Code-Änderung (`32d1fa074`) | 18 von 18 bestanden, Analyse ohne Befund |
| GitHub-Prüfung „TECHNISCHE PRUEFUNG BESTANDEN“ | zuletzt auf `2266501c3` |
| Tutorial-Rundgang in der Linux-Desktop-Fassung | mit Aufzeichnung durchlaufen |

**Nicht geprüft:**
- kein Android-Gerät, keine neue APK;
- die gesamte Testreihe wurde nach `32d1fa074` nicht noch einmal komplett
  gefahren (danach kamen nur Dokumente);
- Ton wurde nirgends abgehört;
- Bildschirmleser und Bedienung mit großer Schrift;
- eine vollständige Funktionsmatrix mit Bildschirmfoto-Rundgang durch alle
  Bereiche gibt es noch nicht.

**Offener CI-Punkt:** Auf den beiden letzten Dokument-Commits ist der Check
„Source metadata and negative tests“ rot. Der Prüfjob konnte den Commit bei
GitHub nicht abfragen (`GitHub commit lookup unavailable: HTTPError`); die 24
Tests im selben Job sind grün, und dieselbe Abfrage liefert von außen den
richtigen Commit. Ein Neustart des Jobs wurde verweigert und muss von Hand
erfolgen. Ein Produktfehler ist damit nicht belegt.

## 4. Bekannte Schwächen

1. **Neue Lumo-Sätze haben keine Stimme.** Im Tutorial und in vielen neuen
   Erklärungen steht der Text nur in der Sprechblase, weil es dafür keine
   Originalaufnahmen gibt. Eine Ersatzstimme wurde bewusst nicht verwendet.
2. **Bestehende Profile sehen das Tutorial nicht von selbst.** Es startet nur
   bei neuen Profilen oder über „Tutorial wiederholen“.
3. **Der Demo-Anruf nimmt Antworten nur per Tippen.**
4. **Erklärungen sind inhaltlich nicht an echten Kindern erprobt.** Sie sind
   durch Tests gegen das Verraten der Lösung abgesichert, aber ob ein
   Erstklässler sie versteht, hat niemand beobachtet.
5. **Keine Meldefunktion in der App.** Filme und Website bitten um
   Fehlermeldungen, eine belegte Adresse dafür fehlt.
6. **Schultests decken nicht alle Fächer ab** und die Note ist eine
   Orientierung, keine Schulleistungsbeurteilung.
7. **Die Testreihe ist so groß, dass sie nicht in einem Lauf durchgeht.** Das
   macht jede Gesamtprüfung langsam und fehleranfällig.
8. **393 Analyse-Hinweise im Bestand.** Keine Fehler, aber sie verdecken neue
   Warnungen.

## 5. Was man verbessern könnte

Die Punkte sind Vorschläge. Bestellt ist davon nur, was ausdrücklich so
gekennzeichnet ist.

### Zuerst (damit das Neue überhaupt beim Kind ankommt)
1. **Sammel-APK und Geräteabnahme** (bestellt: erst wenn alles Beauftragte
   integriert ist). Native Spiele neu binden, über den bestehenden Bauweg
   bauen, am Gerät durchgehen.
2. **Funktionsmatrix mit Bildschirmfoto-Rundgang** (bestellt im Master-Audit):
   jeder Bereich in Handy hoch, Handy quer und Fold, mit Soll und Ist.
3. **Abnahme der Erklärungen an echten Aufgaben:** je Klasse und Fach zehn
   Aufgaben durchspielen und die Hilfe beurteilen, zum Beispiel Klasse 1
   Hören und Zeigen, Klasse 3/4 Bruchrechnen `½ + ¼` mit dem typischen
   Denkfehler „2/6“.

### Lernen selbst
4. **Roter Faden pro Lerntag:** Die Startseite schlägt drei kurze Aufgaben vor
   (Wiederholen, Neues, Knobeln). Danach öffnet sich ein Spiel. Sterne bleiben
   an Leistung gebunden.
5. **Fehler als Lernweg:** Nach einer falschen Antwort bietet Lumo ein
   ähnliches Beispiel an und merkt sich das Thema für eine spätere
   Wiederholung, ohne Sterne abzuziehen.
6. **Wiederholung mit Abstand:** Was gestern schwer war, kommt heute und in
   drei Tagen noch einmal, kurz und ohne Druck.
7. **Schwierigkeit passt sich an:** drei richtige Antworten in Folge führen
   zur nächsten Stufe, zwei falsche zurück zur Hilfe.
8. **Aufgabenpool auszählen:** je Klasse und Fach zählen, wie viele Aufgaben
   es gibt, mit dem Lehrplan abgleichen und die Lücken füllen. Diese Zählung
   habe ich nicht gemacht.
9. **Schultests ausbauen:** weitere Fächer, Probe-Schularbeit mit Zeitrahmen,
   Notenschlüssel für Eltern sichtbar erklärt.
10. **Holo-Denktest erweitern:** Muster, Reihenfolgen, Spiegelungen; weiterhin
    ohne IQ-Zahl.

### Lumo als Figur
11. **Originalaufnahmen nachholen:** eine Liste aller neuen Sätze erstellen
    und in einer Sitzung einsprechen lassen. Das ist der größte Hebel für das
    Gefühl „Lumo lebt“.
12. **Lumo reagiert auf die Situation:** vorhandene Originalsätze passend zu
    Fehler, Serie und langer Pause wählen.
13. **Tutorial für alle:** bestehenden Profilen einmal anbieten, mit einem
    klaren „Später“; am Ende eine ausdrückliche Übergabe an die Eltern.

### Eltern
14. **Wochenblick im Elternbereich:** was geübt wurde, wo es hakt, welche
    Hilfe gewirkt hat. Noten bleiben dort und nur dort.
15. **Lernnachweis:** je Thema festhalten, ob das Kind es allein, mit
    App-Hilfe oder mit einem Erwachsenen gelöst hat.
16. **„Fehler melden“ in der App**, sobald eine Adresse feststeht.
17. **Kurze Datenschutz-Erklärung in einfachen Worten:** was am Gerät bleibt,
    dass kein Mikrofon ohne Zustimmung läuft, dass es keine Käufe in den
    Spielen gibt.

### Technik und Qualität
18. **Testreihe aufteilen**, damit sie in einem Durchgang und in der CI
    vollständig läuft.
19. **Analyse-Hinweise abbauen**, bereichsweise, ohne Verhalten zu ändern.
20. **Bedienbarkeit:** Bildschirmleser-Beschriftungen, große Schrift,
    Kontraste, Touch-Ziele ab 48 dp in allen neuen Bildschirmen nachmessen.
21. **Große Bildschirme:** Fold, Tablet, Samsung-One-UI-Funktionen (S Pen für
    den Schreibcoach, geteilter Bildschirm) gezielt nutzen.
22. **Startzeit und Flüssigkeit am Gerät messen**, vor allem
    Holo-Lernflächen und Einstiegsvideo auf älteren Handys.

## 6. Entscheidungen, die offen sind

1. Adresse für Fehlermeldungen.
2. Website-Adresse für die Hilfe in der App.
3. Termin für neue Originalaufnahmen von Lumo.
4. Wünsche aus den GitHub-Kommentaren der PR #607 (Android-Abnahme mit dem
   Kandidaten 2139, Abnahmefälle für Lernhilfe und „LUMO anrufen“, altes
   automatisches Intro durch das Tutorial ersetzen, „Lernnachweis“). Sie sind
   im Chat noch nicht bestätigt und deshalb nicht umgesetzt.
5. Welche der Vorschläge aus Abschnitt 5 als Nächstes gebaut werden.

## 7. Wo alles liegt

| Was | Ort |
|---|---|
| Quelltext Lern-App | GitHub `Ullmann27/lumo-lernen`, Zweig `claude/lumo-120min-candidate-8vwv09`, Entwurfs-PR #607 |
| Stand vor dem 10.12. (Wiederherstellungspunkt) | Commit `43bc816bd40d26a48a3eedb381fd3c8943ae94bf` |
| Letzte Code-Änderung | Commit `32d1fa0742e36412ab4da174e7a45b9ba419824a` |
| Arbeitsprotokoll | `docs/handoffs/LUMO_MASTER_AUDIT_2026-12-10.md` |
| Abschlussprompt für die Weiterarbeit | `docs/handoffs/LUMO_UEBERGABE_PROMPT_2026-12-10.md` |
| Dieser Bericht | `docs/handoffs/LUMO_LERNEN_BERICHT_2026-12-10.md` |
