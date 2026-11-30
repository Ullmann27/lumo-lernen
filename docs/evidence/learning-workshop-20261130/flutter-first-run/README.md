# Erster wirklicher Flutter-Lauf: 44 bestanden, 2 fehlgeschlagen

Exakter Produktstand `742bf5073038add53c599cab58bfbb24cc296bf7`, unveränderte Flutter-Toolchain aus der lokalen APK-Produktion; fünf gezielte Testdateien, ein paralleler Testprozess. Alle 1.169 Quell-/Test-/Abhängigkeitsdateien wurden vor und nach dem Lauf identisch geprüft.

Versuch v1 wurde bereits vor Prozessstart vom Ressourcencheck blockiert. Versuch v2 lief mit überwachten 1.792 MiB Prozess-PSS, 384 MiB Ausgaben und 512 MiB globaler Reserve tatsächlich durch: Exit 1, 26,751 Sekunden, höchste beobachtete PSS 1.346.031.616 Bytes, geringster verfügbarer RAM 1.075.945.472 Bytes. 44 Tests bestanden, zwei neue Kontinuitätstests scheiterten.

Die Analyse des originalen Testhelpers und des installierten Flutter-Codes ergab zwei konkrete Mechanismen: Bei einem Rückweg zu einem ausgeblendeten Listenmodell suchte der Helper stets nach unten statt zum vorherigen Inhalt zurückzukehren. Nach Texteingabe tappte er nach nur einem Frame während der nachgelagerten Caret-Scrollanimation. Der enge Helperpatch wartet bestehende begrenzte Frames ab, kehrt bei fehlendem Ziel an den Listenanfang zurück und verlangt vor jedem Tap einen echten hitTestable-Treffer.

Erwartete Modellerhaltung, Zählwerte, Profil-/Preference-Unverändertheit und mindestens 48×48 große Touchziele bleiben vollständig erhalten. Es wird kein Callback direkt ausgelöst und keine verfehlte Berührung stummgeschaltet. Ob weitere Produktfehler bestehen, entscheidet erst der anschließende wirkliche Wiederholungslauf. Kein Android-Gerätepass, keine APK-Neuproduktion und keine Gesamtfreigabe.
