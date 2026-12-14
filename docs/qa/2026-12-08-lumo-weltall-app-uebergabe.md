# Übergabe App → Weltraum → App und APK-Vorabprüfung

- Flutter (Quellstand 795118e2): Home-Einstieg, Launcher, Spielespeicher
  und Testdateien exakt aus GitLab, Abhängigkeiten aus der vorhandenen
  lokalen Testbasis. 12 Testfälle grün. Bei 320 dp/Schriftskalierung 1,5
  und 690 dp/1,0 geht genau eine Startanfrage als `expedition` raus.
  Eine abgewiesene Anfrage bleibt in der App, zeigt den Fehler und
  weicht nicht auf Kart aus. Acht weitere Tests schützen Speichern und
  Wiederholung der Quittung.
- Godot 4.6.3, `host_bridge.gd` exakt aus 472036d4. 7 isolierte
  Prüfungen mit simuliertem Android-Empfänger: `game` und `scene`
  bleiben `expedition`; Rückkehr bewahrt Sitzungskennung; doppelter
  Rückkehrdruck bleibt einmalig; fehlende Bestätigung ist kein Erfolg.
  Kein durchgängiger Android-Lauf, keine neue Sichtprüfung.
- GitLab prüfte APK-Name und Buildnummer an zwei Stellen fest auf 2134.
  Paketprüfung, wieder heruntergeladenes Artefakt und Abschlussabnahme
  benutzen nun dieselbe Versionsidentität aus dem Quellvertrag. Der
  private Godot-QA-Zweig ist ebenfalls im Vertrag benannt und weiterhin
  exakt an den erwarteten Commit gebunden. Der historische 2134-Vertrag
  bleibt auf denselben Quellen, dieselbe Pipeline bleibt abgesichert.
- 8 lokale CI-Regressionstests mit kleinen künstlichen ZIPs, keine APKs:
  anderer Versionswert, alte Bedingung, fehlerhafter Hash, falsche Audio,
  fehlende Test-Premium-Marker und unzulässiger QA-Zweig. Auswertung der
  tatsächlich im YAML stehenden Python-Prüfschritte. Keine Runner-Minuten.
- Weiter offen: neuer privater Godot-QA-Ref nach dem Festlegen des endgültigen
  Quellpaars; verbindliche Paarung von Flutter-Version, beiden Request-Dateien
  und `godot-source`; realer Android-Durchlauf und finale APK. Die bisherigen
  Tests, Store-/Elternsperren und Berechtigungen bleiben unverändert.
