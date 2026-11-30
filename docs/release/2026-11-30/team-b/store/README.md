# LUMO – Store-, Datenfluss- und Rechtepaket von Team B3

**Stand: 30. November 2026.** Die Dokumente und Inventare sind fertig vorbereitet und technisch auf Konsistenz geprüft. Das Paket enthält keine Veröffentlichung, keine Einreichung und keine Gesamtfreigabe der App.

## Ergebnisse

| Bereich | Ergebnis | Datei |
|---|---|---|
| Offizielle Anforderungen | Google Play, Samsung, EU/Österreich, SDK- und Lizenzquellen mit Abrufdatum und zeitlichen Grenzen | `SOURCES.md` |
| Datenwege | 14 getrennte Funktionen, Daten, Empfänger, Speicher, Freigaben, Löschung und offene Nachweise | `DATA_FLOWS.md` |
| Reparaturen abgeglichen | Lokale Aufgabenbildhilfe, lokale Lehrerbilder, Datenminimierung/Prüfung im Proxyclient | `FINAL_SOURCE_RECHECK.md`, `final_source_hashes.json` |
| Storetexte | Vollständige DE/EN-Titel, Kurz-/Langtexte, Änderungsnotizen und Bildbeschriftungen | `store_copy.json`, `STORE_COPY.md` |
| Formulare | Belegte Vorangaben und genaue offene Entscheidungen für Play und Samsung | `STORE_FORMS.md` |
| Datenschutzseite | Vollständiges deutschsprachiges HTML mit Kinderansprache, belegten Datenwegen und offenen Betreiber-/Providerangaben | `privacy-draft-de.html` |
| Support und Prüfer | Konkrete Supporttexte, Elterninformation, englische Prüferhinweise und Gerätetestkarte | `SUPPORT_REVIEWER.md` |
| Medienbestand | 677 Hostdateien + 3.424 native Dateien unter assets/; weitere 1.609 Medien außerhalb assets/ | `asset_inventory.json`, `outside_assets_media_inventory.json` |
| Mediennachweise | 86 Nachweis-/Manifest-/Lizenzdokumente; Quellen und Git-Identitäten | `asset_evidence_index.json` |
| Abhängigkeiten | Alle 103 Lockeinträge, davon 99 exakt gehashte Hosted-Archive mit Lizenztext; SDK-Zuordnung getrennt | `dependency_inventory.json`, `dependency_license_texts.json`, `flutter_engine_LICENSE.txt` |
| Rechtebewertung | Konkrete Lizenzbedingungen, Nachweislücken und vorhandene Notice-Prüfung | `LICENSE_REVIEW.md` |
| Eigene Prüfung | Quellidentitäten, Lock-/Lizenzabgleich, Zeichen-/Bytegrenzen, HTML-Metadaten | `validate_store_packet.py`, `VALIDATION.json` |

Der eigene Audit bestand: 677 Hostdateien stimmen mit der Baseline überein; alle 99 Hosted-Archiv-Hashes entsprechen dem Lock. Beide Store-Langtexte liegen deutlich unter 4.000 Zeichen und auch unter 4.000 UTF-8-Bytes. Native Medien wurden vollständig über Quellmetadaten inventarisiert, nicht als Paketbytes ausgelesen.

## Nächste konkrete Übergabe an Team A

1. Diesen Dokumentationsstand mit den tatsächlich integrierten Team-B-Patches übernehmen und die Quell-Hashes nach der Integration erneuern.
2. Finales Android-Paket einschließlich nativer Abhängigkeiten, Notice-Dateien und tatsächlich verwendeter Medien gegen die Inventare abgleichen.
3. Optional aktivierbare Cloud-/Mehrspieler-/SDK-Wege am endgültigen Kandidaten beobachten; die noch offenen Freigabe-/Provider-/Speicherangaben schließen oder betroffene Wege sperren.
4. Wesentliche Meshy-Rechte je Erzeugungsauftrag und Eingangsvorlage mit historischen Belegen schließen.
5. Bestehendes autorisiertes Hostingziel und öffentliche Supportadresse bestätigen, erst dann die Datenschutzfassung abschließen und bereitstellen.
6. Echte Store-Screenshots am identischen Paket aufnehmen, Formularantworten daraus finalisieren und eine getrennte Veröffentlichungsentscheidung treffen.

Die Datenschutzseite enthält vollständigen redaktionellen Text, aber keine erfundenen Speicherfristen, Empfängerzusagen, E-Mail-Adressen oder URLs. Der fehlende veröffentlichungsfähige Datenverarbeitungsstand und das fehlende autorisierte Ziel sind ausdrücklich benannt.

## Reproduzieren

Im Repository:

```sh
python docs/release/2026-11-30/team-b/store/validate_store_packet.py
```

Mit vorhandenem exaktem Pub-Cache kann zusätzlich `--pub-cache /pfad/zum/pub-cache` übergeben werden. Ohne Cache werden die im Paket erhaltenen Lizenztexte, Hashangaben und Lockidentitäten geprüft; es wird kein Netzwerkzugriff gestartet. Der Prüfer verändert nur seinen Dokumentationsbericht.

Die bestehenden Ignore-Regeln erfassen Verzeichnisse namens release. Beim Commit dieses autorisierten Dokumentationspakets ist deshalb gegebenenfalls ein gezieltes `git add -f docs/release/2026-11-30/team-b/store` nötig. B3 hat keine globale Ignore-Regel und keine Builddatei verändert.
