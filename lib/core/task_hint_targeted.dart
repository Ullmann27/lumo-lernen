part of 'task_hint_service.dart';

/// Tipps mit den Zahlen und Wörtern der konkreten Aufgabe (Schlusskontrolle
/// 03.12.2026). Jede Stufe sagt etwas Neues: Einstieg, nächster Schritt,
/// Zwischenschritt. Die Lösung selbst wird nie genannt.
extension TaskHintTargeted on TaskHintService {
  static const _teile = <String, int>{
    'die Hälfte': 2,
    'ein Drittel': 3,
    'ein Viertel': 4,
    'ein Fünftel': 5,
    'ein Sechstel': 6,
    'ein Achtel': 8,
    'ein Zehntel': 10,
  };

  static final _bruchteil = RegExp(
      r'^Was ist (die Hälfte|ein Drittel|ein Viertel|ein Fünftel|ein Sechstel|ein Achtel|ein Zehntel) von (\d+)\?$');
  static final _schriftlich =
      RegExp(r'^Schriftlich: (\d+) ([+\-−]) (\d+) = \?$');
  static final _uhr = RegExp(r'^(\d{1,2}):(\d{2}) Uhr$');
  static final _wechsel =
      RegExp(r'^Wie viele (\d+)-€-(Münzen|Scheine) ergeben (\d+) €\?$');
  static final _rechteck = RegExp(r'(\d+) cm lang und (\d+) cm breit');
  static final _artikel = RegExp(r'^Welcher Artikel passt zu (\S+)\?$');
  static final _mehrzahl =
      RegExp(r'^Wie heißt die Mehrzahl von „(der|die|das) (\S+)“\?$');
  static final _mitvergangenheit =
      RegExp(r'^Wie heißt „(\S+)“ in der Mitvergangenheit');
  static final _reim = RegExp(r'^Was reimt sich auf (\S+)\?$');

  bool _istUhrAufgabe(LumoTask task) =>
      task.subject == 'Mathematik' &&
      task.prompt.trim() == 'Wie spät ist es?' &&
      _uhr.hasMatch(task.answer.trim());

  /// Gezielter Tipp oder null, wenn die Aufgabe keine dieser Formen hat.
  /// [level] 1 bis 3. Stufe 1 bleibt null, wo der bisherige erste Tipp passt.
  String? gezielterHint(LumoTask task, int level) {
    final stufe = level.clamp(1, 3).toInt();
    final prompt = task.prompt.trim();
    if (task.subject == 'Mathematik') {
      final teil = _bruchteil.firstMatch(prompt);
      if (teil != null) {
        return _bruchteilHint(
            teil[1]!, _teile[teil[1]!]!, int.parse(teil[2]!), stufe);
      }
      final schriftlich = _schriftlich.firstMatch(prompt);
      if (schriftlich != null) {
        final a = int.parse(schriftlich[1]!), b = int.parse(schriftlich[3]!);
        return schriftlich[2] == '+'
            ? _schriftlichPlus(a, b, stufe)
            : _schriftlichMinus(a, b, stufe);
      }
      if (stufe == 1) return null;
      if (_istUhrAufgabe(task)) {
        final minute = int.parse(_uhr.firstMatch(task.answer.trim())![2]!);
        if (stufe == 2) {
          return 'Zuerst der kurze, dicke Zeiger: Zwischen welchen zwei Zahlen '
              'steht er? Die Stunde ist die Zahl, an der er schon vorbei ist. '
              'Der lange Zeiger sagt nur die Minuten.';
        }
        if (minute == 0) {
          return 'Der lange Zeiger steht auf der 12: Das ist eine volle '
              'Stunde. Lies jetzt nur noch die Zahl beim kurzen Zeiger.';
        }
        if (minute % 5 != 0) return null;
        return 'Jetzt der lange Zeiger: Er steht auf der ${minute ~/ 5}. Das '
            'sind aber nicht ${minute ~/ 5} Minuten. Von einer Zahl zur '
            'nächsten sind es immer 5 Minuten. Zähl von der 12 weg in '
            'Fünferschritten bis zu ihm: 5, 10 …';
      }
      final wechsel = _wechsel.firstMatch(prompt);
      if (wechsel != null) {
        final wert = int.parse(wechsel[1]!), ziel = int.parse(wechsel[3]!);
        final stueck = wechsel[2] == 'Münzen' ? 'Münze' : 'Schein';
        final eine = stueck == 'Münze' ? 'eine Münze' : 'ein Schein';
        if (wert <= 0 || ziel < wert) return null;
        if (wert == 1) {
          return stufe == 2
              ? 'Jede Münze ist genau 1 € wert. Für jeden Euro brauchst du '
                  'also eine Münze.'
              : 'Leg in Gedanken eine Münze nach der anderen hin und zähl '
                  'die Euro mit: 1 €, 2 €, 3 € … bis $ziel €. Wie viele '
                  'Münzen liegen dann da?';
        }
        final folge = ziel >= wert * 4
            ? '$wert, ${wert * 2}, ${wert * 3} …'
            : '$wert, ${wert * 2} …';
        return stufe == 2
            ? 'Zähl in ${wert}er-Schritten bis $ziel: $folge '
                'Jeder Schritt ist $eine.'
            : 'Streck bei jedem Schritt einen Finger aus: $folge bis $ziel. '
                'Zähl dann die Finger, nicht die Euro. Du kannst auch '
                'fragen: Wie oft passt $wert in $ziel?';
      }
      final rechteck = _rechteck.firstMatch(prompt);
      if (rechteck != null) {
        final l = int.parse(rechteck[1]!), b = int.parse(rechteck[2]!);
        if (prompt.contains('Umfang')) {
          return stufe == 2
              ? 'Das Rechteck hat vier Seiten: zwei mit $l cm und zwei mit '
                  '$b cm. Du brauchst alle vier – nicht nur eine Länge und '
                  'eine Breite.'
              : 'Rechne zuerst eine Länge und eine Breite: $l + $b = '
                  '${l + b}. Das ist erst der halbe Weg um das Rechteck. '
                  'Was musst du jetzt noch tun?';
        }
        if (prompt.contains('Flächeninhalt')) {
          if (stufe == 2) {
            return 'Stell dir das Rechteck mit Kästchen vor: $b Reihen, in '
                'jeder Reihe $l Kästchen. Wenn du nur $l und $b '
                'zusammenzählst, hast du ein Stück vom Rand – nicht die '
                'Fläche.';
          }
          return l > 10
              ? 'Rechne mal: $l · $b. Zerlege die $l in 10 und ${l - 10}: '
                  'erst 10 · $b, dann ${l - 10} · $b. Zähl beide Ergebnisse '
                  'zusammen.'
              : 'Rechne mal: $l · $b. Das sind $b Reihen mit je $l '
                  'Kästchen. Zähl in ${l}er-Schritten, genau $b-mal.';
        }
      }
      return null;
    }
    if (task.subject != 'Deutsch') return null;
    final zeit = _mitvergangenheit.firstMatch(prompt);
    if (zeit != null) {
      final verb = zeit[1]!;
      final regel = verb == 'lachen' ? 'spielen → er spielte' : 'lachen → er lachte';
      final stark = verb == 'singen' ? 'laufen → er lief' : 'singen → er sang';
      return switch (stufe) {
        1 => 'Die Mitvergangenheit erzählt, was früher war. Bau einen Satz: '
            '„Gestern … er.“ Welche Form von „$verb“ passt in die Lücke?',
        2 => 'Achtung: Formen mit „ge-“ am Anfang brauchen ein Hilfswort '
            '(„er hat ge…“). Gesucht ist eine Form von „$verb“, die allein '
            'nach „er“ stehen kann.',
        _ => 'Viele Tunwörter bekommen ein -te: „$regel“. Manche ändern den '
            'Selbstlaut: „$stark“. Sprich „Gestern … er“ mit jeder Antwort '
            'und hör, welche richtig klingt.',
      };
    }
    if (stufe == 1) return null;
    final artikel = _artikel.firstMatch(prompt);
    if (artikel != null) {
      final wort = artikel[1]!;
      return stufe == 2
          ? 'Sprich alle drei laut: „der $wort“, „die $wort“, „das $wort“. '
              'Welches hast du schon so gehört?'
          : 'Probier es mit „ein“ und „eine“: „ein $wort“ oder „eine $wort“? '
              'Klingt „eine“ richtig, heißt es „die“. Klingt „ein“ richtig, '
              'bleiben „der“ und „das“ übrig.';
    }
    final mehrzahl = _mehrzahl.firstMatch(prompt);
    if (mehrzahl != null) {
      final wort = mehrzahl[2]!;
      final beispiel = wort == 'Baum' ? 'Ball → Bälle' : 'Baum → Bäume';
      return stufe == 2
          ? 'Zähl mit dem Wort: „eins, zwei, viele …“. Wie sagst du „$wort“, '
              'wenn es viele sind? In der Mehrzahl heißt der Begleiter '
              'immer „die“.'
          : 'Schau auf zwei Dinge: Bekommt „$wort“ ein neues Ende (-e, -er, '
              '-n, -en)? Und wird aus a, o, u ein ä, ö, ü – wie bei '
              '„$beispiel“? Prüfe jede Antwort mit „viele …“.';
    }
    final reim = _reim.firstMatch(prompt);
    if (reim != null) {
      final wort = reim[1]!;
      if (stufe == 2) {
        return 'Sprich „$wort“ langsam und hör auf das Ende. Sprich dann '
            'jede Antwort gleich danach: „$wort – …“. Klingt der Schluss '
            'gleich?';
      }
      final ende = _reimEnde(wort);
      return ende == null || task.answer.trim().toLowerCase() == ende
          ? null
          : 'Das Ende von „$wort“ klingt wie „-$ende“. Der Anfang darf '
              'anders sein. Welche Antwort hört genauso auf? Sie kann am '
              'Ende anders geschrieben sein.';
    }
    return null;
  }

  String? _reimEnde(String wort) {
    final klein = wort.toLowerCase();
    const v = 'aeiouäöüy';
    final zweisilbig =
        RegExp('[$v]+[^$v]+e[rln]?\$').firstMatch(klein)?.group(0);
    final einsilbig = RegExp('[$v]+[^$v]*\$').firstMatch(klein)?.group(0);
    final ende = zweisilbig ?? einsilbig;
    return ende == null || ende.length >= klein.length ? null : ende;
  }

  String _bruchteilHint(String name, int teile, int zahl, int stufe) {
    final gross = '${name[0].toUpperCase()}${name.substring(1)}';
    if (stufe == 1) {
      return '„$gross von $zahl“ heißt: Teile $zahl in $teile gleich große '
          'Teile. Gesucht ist, wie viel in einem Teil liegt.';
    }
    if (stufe == 2) {
      return 'Verteile $zahl Dinge gerecht auf $teile Teller: immer reihum '
          'eines. Wie viele liegen am Ende auf einem Teller? Das ist '
          '$zahl : $teile.';
    }
    if (teile == 2) {
      return zahl >= 20 && zahl % 10 != 0
          ? 'Zerlege $zahl in ${zahl ~/ 10 * 10} und ${zahl % 10}. Halbiere '
              'beide Teile einzeln und zähl die zwei Hälften zusammen.'
          : 'Welche Zahl ergibt doppelt genommen $zahl? Probier: … + … = '
              '$zahl mit zwei gleichen Zahlen.';
    }
    return 'Zähl in ${teile}er-Schritten bis $zahl: $teile, ${teile * 2}, '
        '${teile * 3} … Zähl mit, wie viele Schritte du brauchst. So viel '
        'liegt in einem Teil.';
  }

  String _schriftlichPlus(int a, int b, int stufe) {
    final ea = a % 10, eb = b % 10;
    final uebertrag = ea + eb >= 10;
    if (stufe == 1) {
      return 'Schreib die Zahlen untereinander: Einer unter Einer, Zehner '
          'unter Zehner, Hunderter unter Hunderter. Beginne rechts bei den '
          'Einern.';
    }
    if (stufe == 2) {
      return 'Einer: $ea + $eb. ${uebertrag ? 'Das sind zehn oder mehr. '
              'Schreib nur die Einerziffer an und merk dir 1 für die Zehner.' : 'Das passt in die Einerstelle, du musst dir nichts merken. Rechne dann die Zehner.'}';
    }
    final za = a ~/ 10 % 10, zb = b ~/ 10 % 10;
    final zehner = za + zb + (uebertrag ? 1 : 0);
    return 'Zehner: $za + $zb${uebertrag ? ' und die gemerkte 1' : ''}. '
        '${zehner >= 10 ? 'Das sind wieder zehn oder mehr: Schreib die Einerziffer davon an und merk dir 1 für die Hunderter.' : 'Schreib das an die Zehnerstelle.'} '
        'Rechne zum Schluss die Hunderter genauso. Prüfe mit einem Überschlag.';
  }

  String _schriftlichMinus(int a, int b, int stufe) {
    final ea = a % 10, eb = b % 10;
    final merken = eb > ea;
    if (stufe == 1) {
      return 'Schreib die Zahlen untereinander, Stelle unter Stelle. Beginne '
          'rechts bei den Einern und ergänze von der unteren Ziffer zur '
          'oberen.';
    }
    if (stufe == 2) {
      return 'Einer: von $eb bis $ea. ${merken ? 'Das geht nicht, weil $eb '
              'größer ist. Ergänze von $eb bis 1$ea und merk dir 1 für die Zehner.' : 'Wie viel fehlt? Schreib es an. Du musst dir nichts merken.'}';
    }
    final za = a ~/ 10 % 10, zb = b ~/ 10 % 10;
    final unten = zb + (merken ? 1 : 0);
    return 'Zehner: Unten ${merken ? 'stehen $zb und die gemerkte 1, das sind $unten' : 'stehen $zb'}. '
        '${unten > za ? 'Von $unten bis $za geht es nicht: Ergänze bis 1$za und merk dir wieder 1.' : 'Ergänze von $unten bis $za.'} '
        'Dann die Hunderter genauso. Prüfe: Ergebnis plus untere Zahl muss '
        'die obere Zahl ergeben.';
  }

  /// Ein Satz zur falschen Antwort, wenn sie ein bekanntes Muster zeigt;
  /// sonst null. Nur Anzeige: Bewertung, Sterne, XP und Fehlerstatistik
  /// bleiben unberührt und verwenden weiter den Fehlerdetektiv.
  String? mistakeTurn(LumoTask task, String given) {
    if (task.subject != 'Mathematik') return null;
    final prompt = task.prompt.trim();
    final antwort = given.trim();
    if (_istUhrAufgabe(task)) {
      final soll = _uhr.firstMatch(task.answer.trim())!;
      final ist = _uhr.firstMatch(antwort);
      if (ist == null) return null;
      final h = int.parse(soll[1]!), m = int.parse(soll[2]!);
      final gh = int.parse(ist[1]!), gm = int.parse(ist[2]!);
      if (gh == h && gm == m) return null;
      if (m % 5 == 0 && m > 0 && gh == m ~/ 5 && gm == (h % 12) * 5) {
        return 'Du hast die Zeiger vertauscht: Der kurze Zeiger zeigt die '
            'Stunde, der lange die Minuten.';
      }
      if (gh == h && m % 5 == 0 && m > 0 && gm == m ~/ 5) {
        return 'Die Stunde stimmt. Beim langen Zeiger hast du die Zahl '
            'abgelesen – aber jede Zahl bedeutet 5 Minuten. Zähl in '
            'Fünferschritten.';
      }
      if (gm == m && gh == h % 12 + 1) {
        return 'Die Minuten stimmen. Schau noch einmal auf den kurzen '
            'Zeiger: Es gilt die Zahl, an der er schon vorbei ist.';
      }
      return null;
    }
    final wert = int.tryParse(
        RegExp(r'^-?\d+').firstMatch(antwort.replaceAll('−', '-'))?.group(0) ??
            '');
    if (wert == null) return null;
    final rechteck = _rechteck.firstMatch(prompt);
    if (rechteck != null) {
      final l = int.parse(rechteck[1]!), b = int.parse(rechteck[2]!);
      if (prompt.contains('Flächeninhalt') && wert != l * b) {
        if (wert == l + b || wert == 2 * (l + b)) {
          return 'Du hast die Seiten zusammengezählt. Das gehört zum Umfang. '
              'Für die Fläche rechnest du Länge mal Breite.';
        }
      }
      if (prompt.contains('Umfang') && wert != 2 * (l + b)) {
        if (wert == l + b) {
          return 'Du hast eine Länge und eine Breite zusammengezählt. Um das '
              'ganze Rechteck herum sind es aber vier Seiten.';
        }
        if (wert == l * b) {
          return 'Länge mal Breite ist die Fläche. Der Umfang ist der Weg '
              'außen herum: Zähl alle vier Seiten zusammen.';
        }
      }
      return null;
    }
    final schriftlich = _schriftlich.firstMatch(prompt);
    if (schriftlich != null) {
      final a = int.parse(schriftlich[1]!), b = int.parse(schriftlich[3]!);
      return schriftlich[2] == '+'
          ? _uebertragPlus(a, b, wert)
          : _uebertragMinus(a, b, wert);
    }
    final r = _rechnung(task);
    if (r == null || wert == r.result) return null;
    final operation = switch (r.operation) {
      WholeOperation.addition => 'addition',
      WholeOperation.subtraction => 'subtraction',
      WholeOperation.multiplication => 'multiplication',
      _ => null,
    };
    if (operation == null) return null;
    final aufgabe = NachhilfeAufgabe.rechnung(operation, r.left, r.right);
    if (aufgabe == null) return null;
    const tutor = LumoNachhilfe();
    final fehler = tutor.erkenneFehler(aufgabe, wert);
    if (fehler == NachhilfeFehlermuster.keines) return null;
    final text = tutor.rueckmeldungFuer(aufgabe, fehler, wert);
    return text.isEmpty ? null : text;
  }

  String? _uebertragPlus(int a, int b, int wert) {
    final richtig = a + b;
    if (wert == richtig) return null;
    var stelle = 1, uebertrag = 0;
    final vergessen = <int>{};
    var ohne = 0;
    for (var x = a, y = b; x > 0 || y > 0; x ~/= 10, y ~/= 10, stelle *= 10) {
      final summe = x % 10 + y % 10;
      ohne += summe % 10 * stelle;
      if (summe + uebertrag >= 10) {
        vergessen.add(richtig - stelle * 10);
        uebertrag = 1;
      } else {
        uebertrag = 0;
      }
    }
    if (vergessen.isEmpty) return null;
    if (wert == ohne || vergessen.contains(wert)) {
      return 'Schau auf die Stelle, an der es zehn oder mehr werden: Dort '
          'schreibst du nur die Einerziffer an und merkst dir 1. Die '
          'gemerkte 1 zählst du bei der nächsten Stelle dazu.';
    }
    return null;
  }

  String? _uebertragMinus(int a, int b, int wert) {
    final richtig = a - b;
    if (wert == richtig || b > a) return null;
    var stelle = 1, merken = 0, gedreht = 0;
    final vergessen = <int>{};
    for (var x = a, y = b; x > 0 || y > 0; x ~/= 10, y ~/= 10, stelle *= 10) {
      final oben = x % 10, unten = y % 10;
      gedreht += (oben - unten).abs() * stelle;
      if (unten + merken > oben) {
        vergessen.add(richtig + stelle * 10);
        merken = 1;
      } else {
        merken = 0;
      }
    }
    if (vergessen.isEmpty) return null;
    if (vergessen.contains(wert)) {
      return 'An einer Stelle hast du bis zur nächsten Zehnerzahl ergänzt. '
          'Dann merkst du dir 1 und zählst sie unten bei der nächsten '
          'Stelle dazu.';
    }
    if (wert == gedreht) {
      return 'Du hast an einer Stelle die kleinere Ziffer von der größeren '
          'abgezogen. Ergänze immer von unten nach oben. Reicht es nicht, '
          'ergänze bis zur nächsten Zehnerzahl und merk dir 1.';
    }
    return null;
  }
}
