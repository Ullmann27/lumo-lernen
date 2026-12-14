# Erstklass-Diktat: stummer Lautsprecher erkannt, Originalaufnahmen fehlen

Die zwei Website-Stimmkataloge im exakten privaten Flutter-Stand
4c65a9f8 enthalten zusammen 248 Aufnahmen. Für 0 von 20 Diktatwörtern
existiert dort die Ansage „Schreibe das Wort: …“ oder das Einzelwort.
Das Diktat braucht akustischen Inhalt; ein allgemeines Lob oder
ein anderer Sprecher ersetzt ihn nicht.

Wenn die ausgewählte Stimme das Wort nicht vorsprechen kann, meldet
das Diktat dies am Lautsprecher. Die korrekte Schreibweise bleibt
bis zum Abschluss verborgen. Automatisches Vorlesen und Ruhemodus
steuern den automatischen Start; manuelles Anhören ist bei
eingeschalteter Stimme separat möglich. Der Wunsch nach der
Originalstimme bleibt unverändert. Durch den gemeinsamen Fallback
zwischen freigegebener vollständiger Ansage und freigegebenem
Einzelwort kann pro Vokabel eine Aufnahme für beide Einstiege dienen.
Der Aufnahmebedarf ist als JSON hinterlegt, **keine Audiodateien neu erzeugt**.

Vorher/Nachher vor Ort: drei Widget-Gegenproben auf Basis des exakt
abgeglichenen Bildschirms, Stimmdiensts und Originalkatalogs zeigen
fehlendes Audio, manuelle Wiederholung und Stimme-aus korrekt an.
Vor der Reparatur scheiterten alle drei am fehlenden sichtbaren
Hinweis. Kein APK-Bau, keine Synthese, kein Geräte- oder Hörnachweis.
