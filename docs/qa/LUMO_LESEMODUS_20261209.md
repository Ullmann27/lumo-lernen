# LUMO – aktiver Lesemodus

Kandidat auf der privaten Linie mit dem Schreiblabor. Betroffen ist der
Einstieg „Aktiv Lesen“ aus der Haupt-App, nicht der separate Reading Buddy
mit seiner Textfragen-Sammlung.

- Neuer heller, kontrastreicher Silbenlesesatz im blauen LUMO-Lesezimmer.
  Der Original-Lumo animiert beim Zuhören ruhig, auf breiten Geräten neben
  dem Satz, auf schmalen darüber. Reduzierte Animationen bleiben wirksam.
  Die ganze Geschichte ist weiterhin aufklappbar.
- Teilresultate bewegen nur die optische Lesespur. Sie stoppen das Mikrofon
  nicht und setzen kein Übungswort. Finale auf dem Gerät angeforderte
  Erkennung braucht ausreichende Konfidenz; fehlende oder niedrige
  Konfidenz behält denselben Satz und ist keine falsche Antwort.
- Ein plausibler Hinweis hilft optisch am Wort in Silben. Nur dasselbe
  ausreichend verlässlich markierte Wort kann als Übungswort übernommen
  werden; unterschiedliche Treffer ergeben keine gespeicherte Schwäche.
- Ohne Mikrofon ist die Geschichte ebenfalls lesbar. Ein manuell
  weitergeschalteter Satz zählt nicht als Lernbewertung.
- Kein Aufheben bestehender Mikrofon-, Eltern- oder Anbieterschutzgrenzen.
  Die Plattform kann eine Aufnahme weiter selbst beenden. Ohne
  hinreichend verlässliche Erkennung wird nicht geraten.

Prüfung: Flutter-Widget- und Android-Plugin-Grenztests am Rechner;
drei gerenderte Größen, real wechselnde Transformationswerte am Charakter.
In den Vorschauen ist der Mikrofonzustand simuliert. APK, echtes Mikrofon,
Erkennungsqualität bei Kinderstimmen und Leistung am Fold7 bleiben offen.
