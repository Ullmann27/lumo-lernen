# Team A – belastbare Wiederaufnahme

**Der Auftrag bleibt offen. Es gibt keine neue geprüfte APK/AAB und keine
Storefreigabe.** Der [ausführliche Release-Status](RELEASE_READINESS.md)
enthält die tatsächlichen Änderungen, Prüfungen und Hindernisse.

## Zuerst lesen und sichern

1. Aktuellen Head von `release/team-a-store-readiness-20261130` in
   [PR579](https://github.com/Ullmann27/lumo-lernen/pull/579) und von
   [Native-PR251](https://github.com/Ullmann27/lumo-godot/pull/251) lesen.
   Eigene/andere uncommittete Arbeit sichern, Main unverändert lassen.
2. Produktquelle ist `f4e5fa752a4d7b5a203338e17d4aed5c56003ce7`;
   Host-Continuity danach `852e00b624536a0047e48f07ae83f50e23d2b1ef`.
   Spätere Abschlussbelege ändern diese Produktbytes nicht. Der vollständige
   Team-B-Stand58759111 ist bereits integriert; nicht nochmals durch eine
   ältere Baumkopie ersetzen.
3. Native Hub-/Sitzquelle54b77561 und Continuity6025663a sind mit beiden
   Eltern in `a21a8b3013bd5b114dc1bf81823d93bb8013fd1a` verbunden. Aktuelle
   zusätzliche Dokumentcommits aus dem Remotehead lesen. Der Hostpin ist
   absichtlich noch9616e292, bis der neue vollständige native Kandidat alle
   vorgeschriebenen Herkunfts-/PCK-Prüfungen besitzt.
4. [COORDINATION](../COORDINATION.md), [TASKS](TASKS.md),
   [EVIDENCE](EVIDENCE.md), [CONTINUITY_INTEGRATION](CONTINUITY_INTEGRATION.md)
   sowie die vorhandenen Produktions-/Signatur-/Quellenregeln lesen.

## Nächste technische Ausführung

Die bisherige gemeinsame Runtime hat nur sehr wenig freien Festplattenspeicher,
begrenzten gemeinsamen RAM und wiederholte Compiler-SIGKILLs. Sechs tatsächliche
integrierte Flutterversuche und ein Vorabblock sind vollständig gesichert.
Keinen dieser Gesamtprozesse als bestanden übernehmen. Neue Versuche erst bei
einer konkret verbesserten Ausführungsbedingung; keine Schleife identischer
Wiederholungen, keine fremden Prozesse beenden oder fremde Dateien entfernen.

In der geeigneten autorisierten Umgebung vorhandene Flutter 3.44.9/Dart 3.12.2,
Godot 4.6.3, SDK 36 und die projektspezifische Gradle-/JDK-/NDK-Konfiguration
wiederverwenden und ihre Kompatibilität tatsächlich prüfen. Der bisherige
Doctor war nur ein Werkzeugtest mit NDK-/Renderer-/Kapazitätswarnungen.

- Vollständige ursprüngliche Assets und Lockfile-deklarierte Abhängigkeiten
  bereitstellen; keine alten Testcachebytes als Quellnachweis behandeln.
- Die44 Dateien aus `evidence/integrated-flutter/integrated-flutter-test-files.json`
  mit ursprünglichen Assertions erneut ausführen, anschließend die weiteren
  verbindlichen Analyse-/Gesamt-/Integrationsprüfungen. Die historische
  Ressourcenvorprüfung und beide Diagnose-Starter sind erhalten; sie sind
  Ausführungsbelege und keine Ersatzcompiler.
- Insbesondere die tatsächliche Weiterverwendung alter Einstellungen und
  KI-Drafts, die neuen Eltern-/Kindanzeigen sowie Hub→World samt Profilwechsel
  und Rückkehr am gemeinsamen Stand abnehmen. Sechs bestandene Hubfälle im
  fehlgeschlagenen Einzelprozess sind keine bestandene Suite.
- Den vollständigen aktuellen nativen Kandidaten mit
  `tools/cloud/lumo_candidate.py` in seinem Repository erzeugen und prüfen.
  Dann erst Hostpin, PCK und gemeinsame Source-/Manifestbindung aktualisieren.
  Alte9616-PCK-Bytes dürfen neue54b/a21-Änderungen nicht vortäuschen.
- Vor einem neuen Familienpaket Version/Reservierungen und vorhandene
  Artefakte erneut lesen. Bestehenden passenden Testsignierer verwenden;
  ursprüngliche2110-Bytes nicht neu nummerieren oder als Integration ausgeben.
- Bestehenden Hostbau `build_unified_apk.sh` und für Play den vorhandenen
  `build_play_bundle.sh` benutzen. Geprüfte native Wiederverwendung ist
  implementiert, Produktionssignierung bleibt Vorbedingung. Keine neue
  Signatur erfinden und kein fehlerhaftes Gate überspringen.
- APK/AAB/APKS, tatsächliche komprimierte Downloadgröße, ARM64/16K,
  eingebetteten PCK, Zertifikate, Updates und Migration prüfen. Danach den
  identischen Commit/Tree auf GitLab unabhängig prüfen und finalen Download
  vollständig zurücklesen und hashen.

Render ist gemäß aktuellem Masterauftrag bevorzugt; beobachtete
Pipeline-Minutenblockade vor einem neuen Versuch aktuell prüfen. Bei weiterem
Blocker den vorhandenen nachgewiesenen Alternativweg einsetzen. Eine
Lieferstörung einer bereits verifizierten alten APK rechtfertigt keinen neuen
Build. Alle ursprünglichen Paket-/Herkunftsbelege erhalten.

## Dokumentation und Datenschutz

Team-B-Originale bleiben quellengebundene Belege ihres früheren Standes.
`team-b/store/final_source_hashes.json` nicht für den neuen Proxy/Lernscreen
umschreiben, um einen historischen Validator grün erscheinen zu lassen.
Die getrennte aktuelle Ergänzung und vollständige HTML-Seite liegen unter
[store/](store/README.md). Öffentliche Kontaktangaben, Betreiberrolle,
Hostingziel, SDK-/Mehrspielerdaten und wesentliche Nutzungsrechte sind offen.
Es wurden keine Formulare eingereicht und keine Datenschutzseite veröffentlicht.

Drei echte Flutter-Rasterbilder aus Team B sind erhalten und visuell gelesen.
Sie sind keine finalen Android-Store-Screenshots. Die vollständige Spiele-,
Tablet-/Foldable-, Sprach-/Netzwerk-, thermische und Leistungsabnahme bleibt
am endgültigen Paket erforderlich. Siehe[ANDROID_ACCEPTANCE.md](ANDROID_ACCEPTANCE.md).

## Sicherung und lokale Besonderheiten

Git-CLI-Schreibzugriff fehlt dieser Sitzung; Quell- und Belegcommits sind über
GitHub-Gitobjekte mit erwarteter alter Branch-ID, ohne Forcepush und mit
exaktem lokalen/fernen Treevergleich gesichert. GitLab ist damit nicht
synchronisiert. Der Transporthelfer akzeptiert nur seine geschützten
Integrationsrefs; kein Lockern für `release/*`.

Der Root-Checkout war absichtlich reduziert. Die677 Hostassets wurden
vollständig übernommen und mit den Gitblobs verglichen; das bedeutet keinen
vollständigen nativen Assetcheckout. Der temporäre Root-`build`-Symlink wurde
entfernt; der separat erhaltene generierte Cache ist in der Umgebungsquittung
beschrieben. Der strenge Play-Pfadschutz bleibt unverändert. Der isolierte
frühere AI-Agent-Checkout benötigt nach dokumentiertem Entfernen einer
bytegleichen Assetkopie vor eigenen Tests wieder Assets. Root-Originale,
Quellen und Belege blieben erhalten.

Keine drei abschließenden Gesamtfreigaben behaupten: Ihre Voraussetzung,
ein erstmals vollständig prüfbarer Veröffentlichungskandidat, liegt noch
nicht vor. Jeder spätere relevante Produktpatch erneuert seine betroffenen
Prüfungen und Paketbelege.
