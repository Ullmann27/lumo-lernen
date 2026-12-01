# LUMO Sternenkristalle — 01.12.2026
Task LUMO-NARRATIVE-20261201. Isolated candidate from ba28ae6b8466c510cb8fffb29e934d812496bdfd (PR579).
New opt-in quest in Lumo Quest for grades 2–4. Native Flutter screen, existing
LUMO design-system art, 19 nodes, 27 transitions, two routes, eight targeted hints,
three mission-local crystals, no global XP/profile changes, no network/permissions,
stale-tap protection and accessible minimum 48dp controls. Existing story library,
writing trainer and journal untouched. Motion cues now select expressions on the existing original Baby-Lumo 2D rig
(LumoAnimatedFox): greeting, explanation, encouragement and celebration.
One stable avatar instance, route visibility and reduced motion respected;
voice disabled and mouth fixed closed to avoid unrelated global audio cues.
No claim of Rokoko mocap, Articy import, phoneme animation or native 3D rendering.
Articy's FDX is a separate import template, not a native tested Articy project.

Checks executed in this session: source-row graph reachability, all edges, path to
terminal from every node, all terminal reward masks equal 7, two terminal routes.
See graph-validation.json. Dart/Flutter test files are authored but NOT executed
here; SDK/Android/Godot tools unavailable and direct git DNS access failed. Historical
browser proof is separate. No package version change or APK built. No main merge.

Next gates: flutter analyze; flutter test test/stellar_crystal_graph_test.dart
test/stellar_crystal_adventure_test.dart; verify hub navigation/grade filter and
Fold7/phone layout and lifecycle; coordinated PR579 integration; full common
GitHub/GitLab identity + tests and original signed APK production. No CI pass
is claimed. No TinyFish or new paid services used.

Follow-up: native avatar constructor and expression enum verified against the
base source. The widget test additionally checks cue selection and disabled audio.
The local rerun of the historical HTML browser test timed out; its old evidence
is not presented as a fresh PASS. Flutter execution remains open.

## Fortsetzung: Klassendifferenzierung (01.12.2026)

Klassen 2–4 erhalten jetzt jeweils eigene Rechen-, Lese- und Fehlerhilfeinhalte.
Der bestehende Quest-Hub übergibt die aktuelle Klasse; die Mission bleibt lokal,
ohne Änderungen an Profil, XP, Schreibtrainer oder Journal. Grade 3 erweitert
Zahlenraum und Gruppenbildung, Grade 4 enthält vierstellige Zahlen und eine
Frage nach einer plausiblen, nicht bewiesenen Schlussfolgerung. Drei unveränderliche
Graphvarianten mit gemeinsamem Übergangsmodell; die falschen Antworten besitzen
individuelle Hinweise. Korrekte Antwortposition variiert. Der Basispfad bleibt
für Klasse 2 erhalten (missverständliches 'zuerst' entfernt).

Prüfstatus: unabhängige Traversierung der aus dem tatsächlich erzeugten Dart-Text
geparsten Graphdaten aller drei Stufen, 57 Knoteninstanzen, 81 Kanteninstanzen,
72 Zustände und sechs gültige Endzustände; Rechenwerte und Zielantworten geprüft.
Die neuen Dart-/Widget-Tests sind nicht ausgeführt. Separater frischer Chromium-Lauf
der ursprünglichen HTML-Demo auf 390/960 px bestanden, alle acht Fehlerzweige,
beide Wege, Neustart, keine horizontale Überbreite, keine JS-Ausnahme. Dies ist
kein Nachweis für die native Flutter-Oberfläche oder neue Klassenvarianten.
