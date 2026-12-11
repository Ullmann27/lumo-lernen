# LUMO: Paketkonfiguration ohne Build vorprüfen

Der lokale Vorabtest vergleicht nicht nur Flutter- und Godot-Commit und
Dateibäume mit dem Quellvertrag. Er prüft zusätzlich die Godot-Quelle
und Engine, beide APK-Anfragen, den Namen des privaten Godot-QA-Zweigs
und genau einen unbenutzten Android-Buildcode im Datei mit den
Reservierungen. Die Buildnummer darf auch unter einer anderen
Versionsbezeichnung nicht nochmals vorkommen. Eine fehlende oder
ungültige JSON-Datei führt zu einem Fehler, nicht zu einem grünen Ergebnis.

Aufruf (nur lesend, Standardwurzel ist das Verzeichnis von pubspec.yaml):

```sh
python3 tools/qa/lumo_candidate_preflight.py INPUTS.json \
  .gitlab/ci/source-contract.json pubspec.yaml .gitlab-ci.yml
```

Der alte GitLab-Stand wird für das neue Quellpaar erwartungsgemäß abgelehnt.
Wenn im isolierten Versuch nur der Vertrag auf eine neue Testnummer
umgestellt wird, werden auch die verbleibenden alten Anfragen und der
alte Godot-Pin erkannt. Ein gemeinsam abgeglichener lokaler Testdatensatz
lief komplett durch. 23 lokale Prüffälle, darunter 10 neu erkannte
Fehlerfälle. Keine Versionsnummer im Repository reserviert, kein
Integrationszweig freigegeben und keine Pipeline gestartet.

Der Prüfer startet weder einen Export noch weist er die Testabnahme,
die Verfügbarkeit von Runnern oder eines Android-Geräts nach. Die
endgültigen Commit- und Tree-IDs stammen später aus dem tatsächlich
geprüften gemeinsamen Quellstand.
