# Lernwerkstatt – gerettete zweite Modellwelle (WIP)

Stand: 29.11.2026. Separater Rettungszweig: `recovery/lumo-nextgen-models-20261129`.
Basis ist `af6bdda7eeeb26b54bfaac198298fd033a7640af`, Tree `674b08e95ba68befe88a5f96b35da8f411765f31`.

## Status und Herkunft

Dies ist ein **ungeprüfter Arbeitsstand**, keine freigegebene Produktversion und kein APK-Nachweis.

Die ursprüngliche Umgebung fiel nach erfolgreichen apply_patch-Aufrufen und einem erfolgreichen dart-format-Aufruf aus. Der letzte Analyzer-/Testversuch wurde wegen `exec-server transport disconnected` gar nicht gestartet. Anschließend wurde eine frische Umgebung ohne die alten Dateien bereitgestellt.

Die beiden neuen Dateien wurden aus den vollständig erhaltenen erfolgreichen apply_patch-Nutzdaten wiederhergestellt. Die drei kleinen Integrationspatches wurden mit jeweils eindeutig geprüftem Kontext auf die vorhandenen Basisdateien angewandt. Der gespeicherte Stand entspricht dem **Patchstand vor der abschließenden Formatierung**. Eine Bytegleichheit mit dem zuletzt formatierten, verlorenen Workspace wird ausdrücklich nicht behauptet.

Die vorhandenen 68 erfolgreichen Werkstatt-/Generator-/Cross-Grade-Tests und sechs Bilder gehören zur vorherigen abgeschlossenen Welle. Sie sind **kein Ausführungsnachweis für diese neue Modellwelle**.

## Enthaltener Code

- Neu: `lib/features/learning/lab/learning_workshop_model_definitions.dart`
- Neu: `lib/features/learning/lab/learning_workshop_visuals.dart`
- Ergänzt: `learning_workshop_catalog.dart` um ein optionales explizites Modell.
- Ergänzt: `learning_workshop_guides.dart` um acht direkte, typisierte Modellbindungen.
- Ergänzt: `learning_workshop_guide_screen.dart` um die Modellansicht vor der Schrittfolge.

Die Übersicht, ursprünglichen sechs Lab-Welten, Folgeübungen, Journal- und Schreibtrainer-Routen wurden in dieser Welle nicht geändert.

## Sechs Modelltypen in acht Stationen

| Station | Explizites Modell | Reale lokale Interaktion im Entwurf |
|---|---|---|
| guide-g1-ten | ten-bridge-8-5 | Fünf Steine ins Zehnerfeld und daneben verschieben; Mengen und Zerlegung nachführen |
| guide-g2-times | three-groups-of-four | Alle drei Teller gemeinsam vergrößern/verkleinern; Addition und Multiplikation verbinden |
| guide-g3-division | twelve-shared-by-three | Zwölf Steine einzeln auf drei Teller verteilen und zurücklegen; ungleiche Verteilung erkennen |
| guide-g4-fraction | three-quarters | Gleich große Teile markieren, Teilung 2/4/8 wechseln und 3/4 mit 6/8 vergleichen |
| guide-g1-syllables | build-banana-syllables | Vorgegebene Silben per tatsächlicher Reihenfolge zu Banane legen |
| guide-g2-writing | build-dog-sentence | Drei Wörter mit erhaltenen Wortabständen zu einem Satz legen |
| guide-g3-water | water-cycle | Wasser → Wasserdampf → Wolkentröpfchen → Niederschlag → Wasser; Zustand und Schema ändern |
| guide-g2-clock | clock-half-past-three | Uhr um Viertelstunden/Stunden bewegen; analoge Zeiger und digitale Zeit aus einem Wert bilden |

`QuantityBridgeBoard`, `FractionBuildBoard` und `LearningTokenWorkbench` werden unverändert wiederverwendet. Die vorhandenen eindeutig zugeordneten Banane-/Hund-Bilder werden nur benutzt, wenn der bestehende Assetkatalog sie anbietet. Keine generierten Genauigkeitsbilder und keine Ableitung fachlicher Werte aus Erklärungstexten.

Die Modellwidgets importieren keine Profil-, Schulnoten-, Lernstands- oder Reward-Writer. Ihr Zustand ist lokal; `AutomaticKeepAliveClientMixin` soll das Arrangement beim Scrollen erhalten. Zurücksetzen erzeugt einen neuen untergeordneten Modellzustand. Diese Eigenschaften müssen durch echte Widgettests bestätigt werden.

## Noch auszuführen

1. Formatieren und den ganzen Lab-Bereich analysieren; Compilerfehler zuerst beheben.
2. Acht Bindungen, sechs Modelltypen, eindeutige IDs und gültige fachliche Werte prüfen.
3. Zehnerübergang: echte Taps bis zum vollen Zehnerfeld und allen 13 Steinen; Vorrat und Gesamtmenge bleiben konsistent.
4. Multiplikation: viermal allen Tellern einen Stein geben, 3 × 4 = 12 prüfen und rückgängig machen.
5. Division: absichtlich 5/4/3 verteilen, volle Bankgrenze prüfen, anschließend zu 4/4/4 korrigieren; keine negativen oder zusätzlichen Steine.
6. Brüche: 3/4 markieren, auf Achtel wechseln und 6/8 bilden; dasselbe Ganze bleibt gleich groß, Undo und Reset prüfen.
7. Silben/Satz: falsche Reihenfolge tatsächlich legen, einen Baustein zurücknehmen, korrigieren; sichtbares Wort/Satz und Reihenfolge prüfen.
8. Wasser: falschen Folgevorgang wählen und unveränderten Zustand prüfen; danach vier korrekte Übergänge und geschlossenen Kreislauf bestätigen.
9. Uhr: echte Taps auf 3:30; Minutenzeiger auf der 6, Stundenzeiger zwischen 3 und 4; 12:45 → 1:00 und Rückwärtsübergang prüfen.
10. Modelle aus den echten Guide-Routen erreichen, weit weg- und zurückscrollen; Zustand bleibt erhalten; Profilwechsel zeigt die bestehende Sperre.
11. Modellhandlungen verändern keine Profilklasse, Sterne, XP oder Journey-Records. Bestehende Folgeübungen bleiben erreichbar.
12. Layout bei 320 logischen Pixeln und Textskalierung 2,0 sowie breitem Foldlayout; alle tatsächlichen Aktionen mindestens 48 dp.
13. Zwei repräsentative echte Flutter-Bilder nach tatsächlicher Interaktion aufnehmen und ansehen.
14. Erst danach Bericht, neue Testzahlen und handofffähigen Integrationsstand ergänzen. Root koordiniert Git, Integration und APK.

## Konkrete redaktionelle Nachprüfung

Die Uhr-Zielrückmeldung ist derzeit konkret auf 3:30 formuliert und passt zur einzigen konfigurierten Uhrstation. Vor weiteren Uhrzielen gehört diese Rückmeldung in deren explizite Metadaten. Das erneute Antippen der bereits gewählten Bruchteilung löscht derzeit ebenfalls die Markierung; prüfen, ob nur ein echter Teilungswechsel zurücksetzen soll. Diese beiden Punkte sind keine abgeschlossenen Verbesserungen.

Keine neuen Testdateien oder Modell-Captures wurden vor dem Umgebungsausfall fertiggestellt. Kein Testlauf und keine erfolgreiche Compilation dieser Welle werden behauptet. Der Rettungszweig verändert weder den Refreshbranch noch main und enthält keine neuen Build-/Publish-Requests.
