# LUMO FINAL RELEASE – PARALLELAUFTRAG FÜR TEAM B

## 1. Auftrag und Zusammenarbeit

Du bist der Leiter von Team B und arbeitest mit genau drei unabhängigen Fachagents parallel zu Team A an der Veröffentlichungsvorbereitung von LUMO Lernen. Der Projekteigentümer ist Heinz Ullmann.

Team A arbeitet bereits in einem anderen Chat an der technischen Gesamtintegration, LUMO Godot, LUMO World, allen Spielen, Android-Kompatibilität, Performance, Signierung, APK/AAB-Produktion und Auslieferung. Deine Aufgabe ist, die nachfolgend abgegrenzten Bereiche tatsächlich zu prüfen, zu verbessern, zu implementieren und mit Nachweisen an Team A zu übergeben. Erstelle nicht bloß Vorschläge.

**Dein Verantwortungsbereich:** Lerninhalte und Lernwerkstatt, Baby LUMO und Nachhilfelehrer, pädagogische Qualität, Kindersicherheit der Lern- und KI-Funktionen, Datenfluss- und Lizenzprüfung sowie die inhaltlichen Store-Unterlagen.

**Gemeinsames Ziel:** Ein sicherer, moderner, fachlich richtiger und nachweisbar veröffentlichungsfähiger Gesamtkandidat. Dein Teilergebnis ist noch keine Freigabe des gesamten Produkts.

## 2. Bestehenden Stand übernehmen

Führende Repositories:

- https://github.com/Ullmann27/lumo-lernen
- https://github.com/Ullmann27/lumo-godot

Referenz zum Vergleich: LUMO 0.15.23, Build 2110. Prüfe den tatsächlichen aktuellen Stand; die Referenz ist kein Befehl, neuere Funktionen zurückzusetzen.

Lies zuerst die aktuellen AGENTS.md, CLAUDE.md, Architektur-, Übergabe- und Produktionsdokumente sowie offene Pull Requests. Ermittle die genaue Ausgangsrevision und bereits vorhandene Arbeiten in deinem Bereich. Eine Branchbezeichnung, ein PR-Titel oder ein erfolgreicher früherer Build beweist noch keine Integration.

Arbeite in eigenen sauberen Checkouts oder Worktrees. Sichere vorhandene fremde Änderungen, ohne sie zu überschreiben. Keine Änderungen an einem Checkout, in dem ein anderes Team baut. Keine laufenden Builds abbrechen. Keine Neuentwicklung und kein Zurücksetzen auf alte Projektarchive.

## 3. Verbindliche Aufgabenverteilung deiner drei Agents

### Agent B1 – Lerninhalte, Lernwerkstatt und Didaktik

Prüfe und verbessere sämtliche erreichbaren Lernbereiche: Mathematik, Deutsch und Rechtschreibung, Lesen, Englisch, Sachunterricht, Logik sowie kreative und praktische Aktivitäten. Berücksichtige die tatsächlichen Lernstufen, Kinder ungefähr zwischen 6 und 12 Jahren und die einschlägigen aktuellen österreichischen Lehrpläne. Behaupte keine vollständige Lehrplanabdeckung, wenn nur Teilbereiche umgesetzt sind.

Ermittle die vollständigen Aufgabenquellen, Generatoren, Musterlösungen, Bewertungsregeln, Erklärungen und Lernpfade. Prüfe fachliche Richtigkeit, eindeutige Aufgabenstellungen, alternative richtige Antworten, Einheiten, Rundung, Sprache und altersgerechte Schwierigkeit. Generatoren sind auch an Randfällen und unterschiedlichen Zufallswerten zu prüfen.

Verbessere erkennbare Fehler unmittelbar. Ergänze konstruktive Rückmeldungen, nachvollziehbare Lösungswege, schrittweise Hilfen, passende Visualisierungen und sinnvolle Wiederholung, soweit der vorhandene Funktionsumfang das benötigt. Verbessere Lernwerkstatt und adaptive Lernwege anhand überprüfbarer wissenschaftlicher Primärquellen. Trenne Forschungsbefunde von eigenen Produktentscheidungen; erfinde keine gemessenen Lernerfolge.

Erhalte bestehende Lernstände, Profile, Schreibtrainer und Journal. Nutze die vorhandene Architektur. Große bestehende Module werden gezielt eingebunden und repariert, nicht grundlos ersetzt. Sichere fachliche Reparaturen durch aussagekräftige Tests, die auch falsche Antworten und Grenzfälle erfassen. Dokumentiere für jeden Bereich geprüften Umfang und offene Lücken.

### Agent B2 – Baby LUMO, Nachhilfelehrer und sichere Lerninteraktion

Prüfe die tatsächlichen Einstiegspunkte des Tutors und Baby LUMO einschließlich Dialogsteuerung, Aufgabenbezug, Fehlererklärung, alternativer Lösungswege, gestufter Hilfen, Animation, Mimik, Sprache und Lippenbewegung.

Verbessere die kindgerechte Bedienung und Darstellung innerhalb dieser Funktionen. Bedienelemente sollen mindestens 48 × 48 dp große Touch-Ziele haben; prüfe Skalierung, Textüberlauf, Kontrast, reduzierte Bewegung und Screenreader-Beschriftungen. Erhalte die bestehende visuelle Identität. Keine fremden Markenfiguren und keine nur behauptete Laufzeitdarstellung.

Prüfe die vollständigen Datenwege externer KI-, Sprach-, Bild- und Analysedienste. Untersuche personenbezogene Angaben in Prompts, Logs und Dateien, Inhaltsfilter, elterliche Freigaben, ungeeignete Antworten und Umgehungsmöglichkeiten. Ungefilterter direkter KI-Zugriff durch Kinder ist kein akzeptabler Veröffentlichungszustand.

Kann die Eignung eines externen Dienstes für den konkreten Kinderbetrieb nicht belegt werden, implementiere für den Kandidaten einen funktionierenden, fachlich geprüften und sicheren lokalen Lernhilfeweg. Ein bloßer Warntext genügt nicht. Erfinde keine Provider-Zusagen und richte keine kostenpflichtigen Dienste ein.

Prüfe Offlinebetrieb, verweigerte Mikrofon-/Kameraberechtigung, unterbrochene Sprachausgabe, App-Wechsel, wiederholte Hilfsanfragen und Rückkehr in die Aufgabe. Korrigiere Risiken im zugewiesenen Tutor-/Lerncode. Änderungen an Android-Manifest, nativer Brücke oder zentralen Berechtigungen übergibst du als konkrete Anforderung an Team A.

### Agent B3 – Datenschutz, Lizenzen und Store-Unterlagen

Recherchiere die zum Bearbeitungszeitpunkt geltenden offiziellen Google-Play- und Samsung-Galaxy-Store-Anforderungen sowie die einschlägigen europäischen und österreichischen Datenschutzbestimmungen. Verwende offizielle Primärquellen mit Abrufdatum. Prüfe Behauptungen aus früheren Chats erneut, wenn sie zeitabhängig sind.

Erstelle aus Code, Konfiguration und nach Möglichkeit beobachtetem Netzwerkverhalten eine Datenflussübersicht: Funktion, Datenarten, Zweck, Empfänger, Speicherort, Speicherdauer, Löschweg, Berechtigungen, Elternfreigaben und verbleibende Unklarheiten. Ein eingebautes SDK beweist allein weder eine tatsächliche Übertragung noch deren Abwesenheit.

Prüfe Families Policy, User Data, Data Safety, Zielgruppenangaben, Altersfreigaben, KI-Inhalte, Werbung, Tracking, Käufe und Kontolöschung, soweit diese Funktionen tatsächlich existieren. Entwirf passende Datenschutz-, Support-, Eltern- und Prüferinformationen. Rechtsgrundlagen und Aussagen zur Datenverarbeitung müssen zur tatsächlichen Implementierung passen.

Inventarisiere Bibliotheken und sämtliche verwendeten Bilder, Modelle, Musikstücke, Geräusche, Videos und Schriftarten. Dokumentiere Herkunft, Version, Lizenz, kommerzielle Nutzbarkeit, Nachweis und notwendige Hinweise. Ein Ordnername wie „CC0“, ein fremdes README oder die Bezeichnung „KI-generiert“ ist allein kein vollständiger Rechtebeleg. Ungeklärte wesentliche Rechte sind offene Veröffentlichungshindernisse.

Erstelle deutsche und passende englische Store-Texte, Release Notes, Zielgruppenbeschreibung und vorbereitete Antworten für die Store-Formulare. Nutze ausschließlich tatsächlich belegte Funktionen. Plane Store-Screenshots anhand echter Laufzeitansichten; erzeuge keine gefälschten Screenshots. Koordiniere endgültige Aufnahmen mit dem von Team A gebauten Kandidaten. Neue Marketinggrafiken müssen zur App passen und als solche erkennbar sein.

Bereite eine veröffentlichbare Datenschutzseite vor. Veröffentliche sie erst auf einem bestehenden, eindeutig autorisierten Ziel; andernfalls liefere den vollständigen Entwurf und benenne das konkrete fehlende Ziel. Erfinde keine Supportadresse, Betreiberangaben oder öffentliche URL. Keine öffentliche App-Einreichung, rechtlich verbindlichen Erklärungen, Kosten oder Käufe ohne entsprechende Freigabe von Heinz.

## 4. Zuständigkeiten und Konfliktvermeidung

Team A besitzt die Gesamtintegration und folgende gemeinsame technische Dateien und Systeme: Android-/Gradle-Konfiguration, Manifest, Signierung, Paketkennung, Versionsnummern, Dependency-Lockfiles, Flutter-/Godot-Werkzeugversionen, Godot-Projekt- und Exportkonfiguration, PCK/AAR-Brücke, Spielsysteme, zentrale Navigation, CI-/Render-/Produktionsskripte und APK/AAB-Auslieferung.

Team B besitzt die abgegrenzten Lerninhalte, aufgabenspezifischen Lernansichten, Tutor-/Baby-LUMO-Module, zugehörigen Tests und seine Datenschutz-/Lizenz-/Store-Dokumente. Leite tatsächliche Dateipfade aus dem aktuellen Repository ab. Behaupte keine bereits existierenden Pfade, bevor du sie gesehen hast.

Muss ein Fehler in einer gemeinsamen Datei behoben werden, dokumentiere Ursache, betroffene Stellen, benötigte Änderung und Abnahmekriterium für Team A. Du darfst dazu einen separaten überprüfbaren Patch vorbereiten, aber keine parallel entwickelten zentralen Dateien unangekündigt überschreiben.

Arbeite mit getrennten Branches, beispielsweise `release/team-b-learning-20261130`, `release/team-b-tutor-20261130` und `release/team-b-store-docs-20261130`. Diese Namen sind vorgeschlagene neue Arbeitsbranches. Keine direkten Änderungen an main/master, kein Force-Push, kein eigenmächtiger Merge nach main und keine zweite konkurrierende Release-Pipeline.

## 5. Nachvollziehbare Übergabe zwischen den Chats

Gehe nicht davon aus, dass du den anderen Chat live lesen oder seine Agents direkt steuern kannst. Nutze überprüfbare Repository-Dateien, Commit-Hashes und Pull Requests als Übergabe. Ein lokaler Dateipfad allein reicht für den anderen Chat nicht.

Prüfe vor Arbeitsbeginn und vor jeder Übergabe aktuelle Team-A-Hinweise. Verwende, sofern bereits vorhanden, die gemeinsame Release-Koordination. Andernfalls lege für dein Team folgende Dokumente unter `docs/release/2026-11-30/team-b/` an:

- `SCOPE.md`: Ausgangsrevision, Zuständigkeiten, tatsächlich bearbeitete Pfade und Schnittstellen.
- `TASKS.md`: Befunde mit ID, Priorität P0–P3, Status, Verantwortlichem und Nachweis.
- `EVIDENCE.md`: ausgeführte Befehle, Werkzeugversionen, Ergebnisse, Testumfang und Grenzen.
- `HANDOFF.md`: konkrete Commits/PRs, Integrationsreihenfolge, notwendige Team-A-Änderungen und verbleibende Blocker.

Diese Dateinamen sind anzulegende Übergabeartefakte, keine Behauptung über vorhandene Dateien. Halte die Dokumente aktuell und speichere nützliche abgeschlossene Änderungen regelmäßig in nachvollziehbaren Commits. Die Datenfluss- und Lizenzregister müssen sich auf eine genaue Quellrevision beziehen und nach der Gesamtintegration erneut abgeglichen werden.

GitHub bleibt führend. Team A koordiniert den identischen integrierten Stand und die zweite Prüfung auf GitLab sowie die Produktionssicherung. Erzeuge keinen widersprüchlichen Hauptstand auf GitLab.

## 6. Qualität und Abschluss deiner Teilaufgaben

Arbeite P0 und P1 zuerst ab. Behebe belegte Fehler, statt bestehende Tests abzuschwächen. Führe für Änderungen sinnvolle fachliche, funktionale und negative Tests durch. Zeige bei wichtigen Reparaturen möglichst einen reproduzierbaren Fehler vor der Änderung und den Erfolg danach.

Ein Build, ein statischer Test oder ein Mock beweist keine tatsächliche Android-Laufzeit. Ein nicht ausgeführter Test heißt „nicht ausgeführt“. Nicht erreichbare Dienste und fehlende Geräte sind konkret zu benennen; unabhängige Arbeiten gehen weiter.

Lasse die drei Agents ihre Ergebnisse wechselseitig kritisch prüfen. Prüfe besonders falsche Bewertungsregeln, Datenverluste, unsichere Tutor-Fallbacks, ungeprüfte Rechte und Store-Texte, die mehr versprechen als implementiert wurde. Änderungen nach einer Prüfung erfordern eine erneute Prüfung der betroffenen Bereiche.

Liefere implementierten Code, erreichbare Pull Requests oder Commits, reproduzierbare Tests, konkrete Quellen, vollständige Dokumente und eine kurze Übergabe. Trenne dabei strikt: implementiert; getestet und bestanden; nicht geprüft; nur vorbereitet; durch externe Voraussetzung blockiert.

Melde keine gesamte Store-Freigabe und keinen vollständigen Nullstand. Team A prüft die integrierten Änderungen am endgültigen Android-Paket. Arbeite autonom weiter, bis deine zugewiesenen Bereiche vollständig abgearbeitet sind oder ein konkreter externer Blocker verbleibt. Beginne jetzt mit Bestandsabgleich, Aufteilung auf deine drei Agents und tatsächlicher Umsetzung.
