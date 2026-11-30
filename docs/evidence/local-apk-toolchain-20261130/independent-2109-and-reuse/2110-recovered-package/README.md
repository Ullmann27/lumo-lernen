# LUMO Android 2110 – geprüfter APK-Zwischenkandidat

## Tatsächliches Ergebnis

Die originale ARM64-Paketstufe enthält ein vollständiges APK. Der originale Flutter-/Gradle-Gesamtbau endete anschließend mit Exit 1, weil der Gradle-Prozess während der nachfolgenden Ausgabephase verschwand. Die daneben liegende Flutter-Kopie war unvollständig. Dieser Gesamtbau wird ausdrücklich nicht als erfolgreich ausgegeben.

Die vollständigen unveränderten APK-Bytes wurden danach mit dem originalen `verify_unified_apk.py` einschließlich der echten kryptografischen Signaturprüfung und mit dem zusätzlichen originalen `verify_test_apk_candidate.py arm64-package` geprüft. Beide Befehle endeten mit Exit 0. Es fand keine zweite Kompilierung und keine Umsignierung statt. Der Kandidatpfad ist ein regulärer Hardlink auf die originale vollständige Paketstufe.

| Merkmal | Tatsächlich geprüfter Wert |
|---|---|
| APK | `Lumo-Lernen-Neu.apk` |
| Größe | 738346182 Bytes |
| APK SHA-256 | `1ac422aeccdff015761c9476574474da0754523b2dc188d9df31da446e99e608` |
| Paket | `dev.ullmann.lumo.lumo_lernen.coachpreview` |
| Version | `0.15.23+2110` |
| ABI | `arm64-v8a` |
| Originaler Familien-/Testsignierer | `a6b1ef61bf59db4e0794c742aeb3b5506d130f4d21175c9975140e6acdb80702` |
| Flutter-Host | `2f8c667041303768eedf3cf308c98bc511a7101e` |
| Host-Git-Tree | `c2825b70a8151a597210f31257bacedbb9753edb` |
| Nativer Godot-Commit | `9616e292c468cea6022351d0eae527248b30d3bf` |
| Nativer Git-Tree | `52cad126b397c48ee0cba916d00aaa2f2acaf3e0` |
| Eingebettetes PCK | 479107220 Bytes |
| PCK SHA-256 | `4437edc584debcc1b1093d968bdc79a561d632fe0840797ab054ad36aaa9b2db` |

## Umfang der Prüfung

Die unveränderten Prüfprogramme bestätigten APK-ZIP-Integrität, tatsächliche Paketkennung/Version/SDK-Werte, echte Signatur mit dem bisherigen Zertifikat, genau die ARM64-Bibliotheken, deren ELF-Ladeausrichtung für 16-KiB-Seiten, das ausgerichtete unkomprimierte Android-Ressourcenverzeichnis, die eingebetteten PCK-Bytes samt tatsächlicher Quellzuordnung, die vorhandenen Offline-Stimmmodelle und 155 Sprachclips sowie die verpflichtenden ursprünglichen Lizenzhinweise. Die getrackten Hostquellen waren vor und nach dem Bau unverändert.

Dies ist keine Abnahme einer Installation oder eines Starts auf einem Android-Gerät. Eine Android-Tour, reale ARM64-Geräteperformance, vollständige native Grafik-/Geometrie-/Spielablaufprüfungen und die vollständigen beiden Provider-Abnahmen bleiben offen. `release_accepted` bleibt `false`. Der ursprüngliche 2110-Pin enthält nicht die separaten späteren Intro-Entwicklungen.

## Ungeklärter Prozessabbruch

Der Beobachter löste keine eigene Ressourcen-Abbruchschranke aus. Die letzte Originalmeldung lautet `Gradle build daemon disappeared unexpectedly`. Es wurde keine Java-Crashdatei gefunden; cgroup-Speicherereignisse und -Grenzen sind in dieser Umgebung nicht exponiert. Zweisekündige Speicherstichproben beweisen oder widerlegen kein OOM-Ereignis. Der beobachtete maximale eigene Prozess-RSS betrug 2735095808 Bytes; die kleinste erfasste MemAvailable betrug 1180286976 Bytes.

Die vollständige rohe APK hatte bereits um 13:11:38 UTC ihre finale Größe; das spätere Flutter-Ausgabeziel um 13:11:51 UTC enthielt nur 499965952 Bytes. Jedes Byte dieser Teilkopie wurde gegen den entsprechenden Anfang der vollständigen APK verglichen. Die Teilkopie besitzt kein gültiges ZIP-Endverzeichnis und ist kein auslieferbares APK. Ihre Identität und Prüfsumme sind separat dokumentiert. Das lokalisiert den Abbruch näher, erklärt aber nicht abschließend die Ursache.

## Belege

`APK-VERIFICATION.json` ist die tatsächliche Ausgabe des unveränderten vollständigen APK-Prüfers. `ARM64-CANDIDATE-IDENTITY.json` bindet sie zusätzlich an den aktuellen Host-Commit und die aktuellen Buildanforderungen. `BUILD-PROVENANCE.json` ergänzt die ausdrücklich erfolglose Gesamtbauausführung, ohne sie umzudeuten. `ORIGINAL-BUILD-RESULT.json`, Ressourcenprotokoll und Diagnose dokumentieren den Fehllauf. Logfassungen entfernen nur umgebungsabhängige Java-Optionen bzw. die interne Liste von Variablennamen; die Originaldatei-Hashes stehen in der Diagnose. Es werden keine Signaturschlüssel übergeben.
