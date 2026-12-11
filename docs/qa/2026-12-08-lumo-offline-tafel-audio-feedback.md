# Kostenlose LUMO-Tafel: Antwort auf stummes „Anhören“

Die kostenlose Vorschau nutzt ausschließlich vorhandene Originalaufnahmen.
„Anhören“ blieb vorher stumm und ohne Erklärung, wenn keine Originaldatei
bereitstand oder die Audioausgabe gerade nicht bereit war. In beiden Fällen
steht jetzt ein Hinweis beim Knopf; der Tafelschritt bleibt lesbar und
bedienbar. Ausgeschaltete Stimme bzw. Ton erzeugen keinen Hinweis und
zeigen keinen Vorleseknopf. Nach Stopp, Hintergrund oder Tafelschrittwechsel
werden alte Rückmeldungen verworfen. Keine Änderung an der Sprachidentität,
keine Ersatzstimme, keine Netzverbindung, keine neuen Sprachdateien.

Prüfung: Flutter-Widget-Test am sichtbaren Knopf im schmalen Layout. Vorher
zwei fehlende Meldungen, nun 4/4 neue Prüfungen (fehlende Aufnahme,
Audio nicht bereit, Stimme aus, Ton aus); zusätzlich belegen die beiden
Fehlerfälle, dass „Weiter“ benutzbar bleibt und die alte Meldung verschwindet.
Mit den vorhandenen Domain-Tests zu Tafel, Gesprächsschritten und Elternregeln
25/25 grün. Produktdatei vor Patch und LumoVoice bytegenau zum privaten
Ausgangsstand 2be0dd74; lokale unterstützende Umgebung, kein Android-Hörtest
oder APK-Bau. Das ist nicht die Produktionsfreigabe für „LUMO anrufen“.