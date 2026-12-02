/// Schrittmodell für Erklärschritte (Plus, Minus, Mal) – Erweiterung der
/// bestehenden Lumo-Nachhilfe, kein zweites Tutor-Modell.
///
/// Das Modell baut auf den Typen aus `lumo_nachhilfe.dart` auf und ändert
/// dort nichts:
/// - die Aufgabe ist eine [NachhilfeAufgabe] (Operation, Operanden, Ergebnis),
/// - der Lösungsweg ist ein [NachhilfeWeg], die Hilfestufe eine
///   [NachhilfeStufe], wer handelt ein [NachhilfeAkteur],
/// - jedes [ErklaerBild] lässt sich in eine [NachhilfeAktion] übersetzen,
///   jeder [ErklaerSchritt] in einen [NachhilfeSchritt] und jede
///   [Erklaerung] in einen [NachhilfePlan].
///
/// Richtung: Die [Erklaerung] ist die Quelle. [Erklaerung.toNachhilfePlan]
/// ist eine vereinfachende Einbahn für die bestehenden Nachhilfe-Widgets;
/// dabei gehen Felder verloren und mehrere Bildarten fallen auf dieselbe
/// [NachhilfeAktion] zusammen (siehe [Erklaerung.toNachhilfePlan]).
/// Verlustfrei ist nur Plan → Erklärung → Plan ([Erklaerung.ausPlan]).
///
/// Neu gegenüber [NachhilfeSchritt] sind nur: eine eindeutige Reihenfolge,
/// typisierte Bilder/Aktionen mit Wertgleichheit, eine Zwischenrechnung, die
/// sich selbst prüft, und eine Mitmach-Frage mit Antwortprüfung.
///
/// Reines Dart: keine Flutter-Abhängigkeit, alle Klassen unveränderlich und
/// mit `==`/`hashCode`. Baby-LUMO, Animation und Stimme baut Bot B darauf.
library;

import 'lumo_nachhilfe.dart';

/// Rechenart einer Zwischenrechnung. [geteilt] wird nur fürs Halbieren
/// gebraucht (70 : 2 = 35); Erklärungen selbst gibt es für Plus, Minus, Mal.
enum ErklaerRechenart { plus, minus, mal, geteilt }

extension ErklaerRechenartInfo on ErklaerRechenart {
  /// Zeichen wie in der österreichischen Volksschule.
  String get zeichen => switch (this) {
        ErklaerRechenart.plus => '+',
        ErklaerRechenart.minus => '−',
        ErklaerRechenart.mal => '·',
        ErklaerRechenart.geteilt => ':',
      };

  /// Rechnet ganzzahlig; Teilen nur ohne Rest, sonst null.
  int? rechne(int links, int rechts) => switch (this) {
        ErklaerRechenart.plus => links + rechts,
        ErklaerRechenart.minus => links - rechts,
        ErklaerRechenart.mal => links * rechts,
        ErklaerRechenart.geteilt =>
          rechts != 0 && links % rechts == 0 ? links ~/ rechts : null,
      };

  /// Rechenart einer bestehenden Nachhilfe-Aufgabe.
  static ErklaerRechenart ausTyp(NachhilfeTyp typ) => typ.istPlus
      ? ErklaerRechenart.plus
      : typ.istMinus
          ? ErklaerRechenart.minus
          : ErklaerRechenart.mal;
}

/// Eine Zwischenrechnung wie „8 + 2 = 10“. Prüft sich selbst ([stimmt]).
class Zwischenrechnung {
  const Zwischenrechnung(this.links, this.art, this.rechts, this.ergebnis);

  final int links;
  final ErklaerRechenart art;
  final int rechts;
  final int ergebnis;

  bool get stimmt => art.rechne(links, rechts) == ergebnis;

  /// Ist das genau die Rechnung der Aufgabe (z. B. „8 + 7 = 15“)?
  bool istAufgabe(NachhilfeAufgabe aufgabe) =>
      art == ErklaerRechenartInfo.ausTyp(aufgabe.typ) &&
      links == aufgabe.a &&
      rechts == aufgabe.b;

  String get text => '$links ${art.zeichen} $rechts = $ergebnis';

  Map<String, Object> toJson() => <String, Object>{
        'links': links,
        'art': art.name,
        'rechts': rechts,
        'ergebnis': ergebnis,
      };

  @override
  bool operator ==(Object other) =>
      other is Zwischenrechnung &&
      other.links == links &&
      other.art == art &&
      other.rechts == rechts &&
      other.ergebnis == ergebnis;

  @override
  int get hashCode => Object.hash(links, art, rechts, ergebnis);

  @override
  String toString() => 'Zwischenrechnung($text)';
}

/// Was im Schritt zu sehen ist bzw. am Material passiert.
///
/// Jede Unterklasse hat eine feste, vereinfachende Übersetzung in die
/// bestehende [NachhilfeAktion] ([toNachhilfeAktion]). Diese ist nicht
/// umkehrbar: verschiedene Bilder können dieselbe Aktion ergeben.
/// [BestehendeAktion] nimmt eine vorhandene [NachhilfeAktion] verlustfrei auf.
sealed class ErklaerBild {
  const ErklaerBild();

  /// Stabiler Schlüssel für B (Animation/Stimme) und für JSON.
  String get art;

  /// Parameter des Bildes (nur ganze Zahlen; Texte stehen in [_merkmale]).
  Map<String, int> get werte;

  /// Alle Werte, die über Gleichheit entscheiden.
  List<Object?> get _merkmale => [
        art,
        for (final e in (werte.entries.toList()
          ..sort((x, y) => x.key.compareTo(y.key)))) ...[e.key, e.value],
      ];

  /// Vereinfachende Übersetzung (Einbahn) in den Material-Vertrag der
  /// Nachhilfe. Zusammenfallend: [Huepfen] und [Abziehen] → `huepfen`;
  /// [Hervorheben], [Tauschen] bei Plus/Minus und [PlaettchenLegen] mit
  /// Summe über 20 → `zeigen`; [FeldZeigen], [ReiheHinzufuegen],
  /// [Verdoppeln], [Halbieren] und [Tauschen] beim Mal → `punkte`.
  NachhilfeAktion toNachhilfeAktion();

  Map<String, Object> toJson() => <String, Object>{'art': art, ...werte};

  @override
  bool operator ==(Object other) =>
      other is ErklaerBild &&
      other.runtimeType == runtimeType &&
      _gleicheListe(other._merkmale, _merkmale);

  @override
  int get hashCode => Object.hash(runtimeType, Object.hashAll(_merkmale));

  @override
  String toString() => '$runtimeType(${toJson()})';
}

/// Plättchen ins Zehnerfeld (Zwanzigerfeld) legen: es liegen schon [liegen],
/// [dazu] kommen dazu. Nachhilfe: Rechenrahmen-Perlen (Zielzustand absolut).
class PlaettchenLegen extends ErklaerBild {
  const PlaettchenLegen({required this.liegen, required this.dazu});

  final int liegen;
  final int dazu;

  int get danach => liegen + dazu;

  @override
  String get art => 'plaettchenLegen';

  @override
  Map<String, int> get werte => {'liegen': liegen, 'dazu': dazu};

  @override
  NachhilfeAktion toNachhilfeAktion() => danach <= 20
      ? NachhilfeAktion.perlen(
          danach < 10 ? danach : 10, danach > 10 ? danach - 10 : 0)
      : NachhilfeAktion.zeigen();
}

/// Zehn lose Einer zu einem Zehner bündeln. Vorher: [zehner] Stangen und
/// [einer] lose Würfel. Nachhilfe: Zehnerstangen/Einerwürfel nach dem Bündeln.
class ZehnerBuendeln extends ErklaerBild {
  const ZehnerBuendeln({this.zehner = 0, required this.einer});

  final int zehner;
  final int einer;

  int get zehnerDanach => zehner + einer ~/ 10;
  int get einerDanach => einer % 10;

  @override
  String get art => 'zehnerBuendeln';

  @override
  Map<String, int> get werte => {'zehner': zehner, 'einer': einer};

  @override
  NachhilfeAktion toNachhilfeAktion() =>
      NachhilfeAktion.stangen(zehner: zehnerDanach, einer: einerDanach);
}

/// [ganz] in [teil1] und [teil2] zerlegen (7 = 2 + 5).
class Zerlegen extends ErklaerBild {
  const Zerlegen(
      {required this.ganz, required this.teil1, required this.teil2});

  final int ganz;
  final int teil1;
  final int teil2;

  bool get stimmt => teil1 + teil2 == ganz;

  @override
  String get art => 'zerlegen';

  @override
  Map<String, int> get werte => {'ganz': ganz, 'teil1': teil1, 'teil2': teil2};

  @override
  NachhilfeAktion toNachhilfeAktion() =>
      NachhilfeAktion.zerlegen(ganz, teil1, teil2, [
        [teil1, teil2]
      ]);
}

/// Sprung am Zahlenstrahl von [von] nach [nach].
class Huepfen extends ErklaerBild {
  const Huepfen({required this.von, required this.nach});

  final int von;
  final int nach;

  @override
  String get art => 'huepfen';

  @override
  Map<String, int> get werte => {'von': von, 'nach': nach};

  @override
  NachhilfeAktion toNachhilfeAktion() => NachhilfeAktion.huepfen(von, nach);
}

/// Von [von] werden [weg] weggenommen. Nachhilfe: Rücksprung am Zahlenstrahl
/// von [von] nach [rest].
class Abziehen extends ErklaerBild {
  const Abziehen({required this.von, required this.weg});

  final int von;
  final int weg;

  int get rest => von - weg;

  @override
  String get art => 'abziehen';

  @override
  Map<String, int> get werte => {'von': von, 'weg': weg};

  @override
  NachhilfeAktion toNachhilfeAktion() => NachhilfeAktion.huepfen(von, rest);
}

/// Punktefeld (Array): [zeilen] Reihen mit je [spalten] Punkten. Die Felder
/// entsprechen 1:1 [NachhilfeAktion.punkte]: [sichtbar] angezeigte Reihen,
/// [markiert] bekannter Teil, [geister] gedachte Reihen, [gedreht] getauscht.
class FeldZeigen extends ErklaerBild {
  const FeldZeigen({
    required this.zeilen,
    required this.spalten,
    int? sichtbar,
    this.markiert = 0,
    this.geister = 0,
    this.gedreht = false,
  }) : sichtbar = sichtbar ?? zeilen;

  final int zeilen;
  final int spalten;
  final int sichtbar;
  final int markiert;
  final int geister;
  final bool gedreht;

  @override
  String get art => 'feldZeigen';

  @override
  Map<String, int> get werte => {
        'zeilen': zeilen,
        'spalten': spalten,
        'sichtbar': sichtbar,
        'markiert': markiert,
        'geister': geister,
        'gedreht': gedreht ? 1 : 0,
      };

  @override
  NachhilfeAktion toNachhilfeAktion() => NachhilfeAktion.punkte(
        zeilen: zeilen,
        spalten: spalten,
        sichtbar: sichtbar,
        markiert: markiert,
        geister: geister,
        gedreht: gedreht,
      );
}

/// Eine Reihe mit [spalten] Punkten kommt zu [zeilenVorher] Reihen dazu.
class ReiheHinzufuegen extends ErklaerBild {
  const ReiheHinzufuegen({required this.zeilenVorher, required this.spalten});

  final int zeilenVorher;
  final int spalten;

  int get zeilenDanach => zeilenVorher + 1;

  @override
  String get art => 'reiheHinzufuegen';

  @override
  Map<String, int> get werte =>
      {'zeilenVorher': zeilenVorher, 'spalten': spalten};

  @override
  NachhilfeAktion toNachhilfeAktion() => NachhilfeAktion.punkte(
      zeilen: zeilenDanach,
      spalten: spalten,
      sichtbar: zeilenDanach,
      markiert: zeilenVorher);
}

/// Tauschaufgabe: [links] [rechenart] [rechts] wird zu [rechts] [rechenart]
/// [links]. Beim Mal dreht sich das Punktefeld; bei Plus zeigt Lumo nur.
class Tauschen extends ErklaerBild {
  const Tauschen(
      {required this.links, required this.rechts, required this.rechenart});

  final int links;
  final int rechts;
  final ErklaerRechenart rechenart;

  @override
  String get art => 'tauschen';

  @override
  Map<String, int> get werte =>
      {'links': links, 'rechts': rechts, 'rechenart': rechenart.index};

  @override
  NachhilfeAktion toNachhilfeAktion() => rechenart == ErklaerRechenart.mal
      ? NachhilfeAktion.punkte(
          zeilen: links, spalten: rechts, sichtbar: links, gedreht: true)
      : NachhilfeAktion.zeigen();
}

/// Ein Feld mit [zeilen] Reihen zu je [spalten] wird verdoppelt
/// (2 · 6 → 4 · 6). Danach: 2 · [zeilen] Reihen, die ersten [zeilen] markiert.
class Verdoppeln extends ErklaerBild {
  const Verdoppeln({required this.zeilen, required this.spalten});

  final int zeilen;
  final int spalten;

  int get zeilenDanach => 2 * zeilen;

  @override
  String get art => 'verdoppeln';

  @override
  Map<String, int> get werte => {'zeilen': zeilen, 'spalten': spalten};

  @override
  NachhilfeAktion toNachhilfeAktion() => NachhilfeAktion.punkte(
      zeilen: zeilenDanach,
      spalten: spalten,
      sichtbar: zeilenDanach,
      markiert: zeilen);
}

/// Ein Feld mit [zeilen] (gerade) Reihen zu je [spalten] wird halbiert
/// (10 · 7 → 5 · 7). Danach: [zeilenDanach] Reihen, alle markiert.
class Halbieren extends ErklaerBild {
  const Halbieren({required this.zeilen, required this.spalten});

  final int zeilen;
  final int spalten;

  bool get geht => zeilen.isEven;
  int get zeilenDanach => zeilen ~/ 2;

  @override
  String get art => 'halbieren';

  @override
  Map<String, int> get werte => {'zeilen': zeilen, 'spalten': spalten};

  @override
  NachhilfeAktion toNachhilfeAktion() => NachhilfeAktion.punkte(
      zeilen: zeilenDanach,
      spalten: spalten,
      sichtbar: zeilenDanach,
      markiert: zeilenDanach);
}

/// Etwas hervorheben, ohne das Material zu verändern. [ziel] ist ein
/// stabiler Schlüssel (z. B. `luecke`, `zehner`, `spalte`, `ergebnis`),
/// [wert] die hervorgehobene Zahl, falls es eine gibt.
class Hervorheben extends ErklaerBild {
  const Hervorheben({required this.ziel, this.wert});

  final String ziel;
  final int? wert;

  @override
  String get art => 'hervorheben';

  @override
  Map<String, int> get werte => {if (wert != null) 'wert': wert!};

  @override
  List<Object?> get _merkmale => [...super._merkmale, ziel];

  @override
  Map<String, Object> toJson() => {...super.toJson(), 'ziel': ziel};

  @override
  NachhilfeAktion toNachhilfeAktion() => NachhilfeAktion.zeigen();
}

/// Hülle um eine vorhandene [NachhilfeAktion] (für [Erklaerung.ausPlan]).
class BestehendeAktion extends ErklaerBild {
  const BestehendeAktion(this.aktion);

  final NachhilfeAktion aktion;

  @override
  String get art => 'nachhilfe:${aktion.art}';

  @override
  Map<String, int> get werte => aktion.werte;

  @override
  List<Object?> get _merkmale => [
        ...super._merkmale,
        '#optionen',
        ...aktion.optionen,
        '#zerlegungen',
        for (final z in aktion.zerlegungen) ...['|', ...z],
      ];

  @override
  Map<String, Object> toJson() => aktion.toJson();

  @override
  NachhilfeAktion toNachhilfeAktion() => aktion;
}

/// Mitmach-Frage: das Kind tippt [erwartet] selbst ein.
class MitmachFrage {
  const MitmachFrage({
    required this.frage,
    required this.erwartet,
    this.rechnung,
    this.fehlerHilfe,
  });

  /// Kindgerechte Frage, darf vorgelesen werden.
  final String frage;

  /// Erwartete Antwort (ganze Zahl).
  final int erwartet;

  /// Rechnung, aus der die Antwort folgt; dann gilt `rechnung.ergebnis ==
  /// erwartet` (siehe [stimmig]).
  final Zwischenrechnung? rechnung;

  /// Kleinere Hilfe nach einer falschen Eingabe.
  final String? fehlerHilfe;

  /// Liest eine Kindereingabe wie die Nachhilfe (int oder Text, „−“ als „-“).
  static int? lies(Object? eingabe) => eingabe is int
      ? eingabe
      : int.tryParse('${eingabe ?? ''}'.trim().replaceAll('−', '-'));

  bool pruefe(Object? eingabe) => lies(eingabe) == erwartet;

  bool get stimmig =>
      rechnung == null || (rechnung!.stimmt && rechnung!.ergebnis == erwartet);

  Map<String, Object> toJson() => <String, Object>{
        'frage': frage,
        'erwartet': erwartet,
        if (rechnung != null) 'rechnung': rechnung!.toJson(),
        if (fehlerHilfe != null) 'fehlerHilfe': fehlerHilfe!,
      };

  @override
  bool operator ==(Object other) =>
      other is MitmachFrage &&
      other.frage == frage &&
      other.erwartet == erwartet &&
      other.rechnung == rechnung &&
      other.fehlerHilfe == fehlerHilfe;

  @override
  int get hashCode => Object.hash(frage, erwartet, rechnung, fehlerHilfe);
}

/// Ein Erklärschritt. Erweitert [NachhilfeSchritt] um [reihenfolge],
/// typisiertes [bild], [rechnung] und [mitmachFrage].
class ErklaerSchritt {
  const ErklaerSchritt({
    required this.id,
    required this.reihenfolge,
    required this.bild,
    required this.sprechtext,
    this.akteur = NachhilfeAkteur.lumo,
    this.rechnung,
    this.mitmachFrage,
    this.hilfe,
  });

  /// Innerhalb einer Erklärung eindeutig, stabil für B (Animation/Stimme).
  final String id;

  /// 1, 2, 3 … – eindeutig und lückenlos innerhalb einer Erklärung.
  final int reihenfolge;
  final ErklaerBild bild;

  /// Kindgerechter Satz (de-AT), darf vorgelesen werden.
  final String sprechtext;
  final NachhilfeAkteur akteur;

  /// Zwischenrechnung, die dieser Schritt zeigt (optional).
  final Zwischenrechnung? rechnung;
  final MitmachFrage? mitmachFrage;

  /// Kleinere Hilfe genau für diesen Schritt.
  final String? hilfe;

  /// Vereinfachende Übersetzung (Einbahn) in den bestehenden
  /// [NachhilfeSchritt]. Verloren gehen: das typisierte [bild] (nur die
  /// [NachhilfeAktion] bleibt), [rechnung], [MitmachFrage.frage] (der
  /// Schritt hat nur [sprechtext]), [MitmachFrage.rechnung] und die
  /// Trennung von [MitmachFrage.fehlerHilfe] und [hilfe] (es bleibt
  /// `fehlerHilfe ?? hilfe`). [reihenfolge] bleibt nur als Listenposition.
  NachhilfeSchritt toNachhilfeSchritt() => NachhilfeSchritt(
        id: id,
        akteur: akteur,
        text: sprechtext,
        aktion: bild.toNachhilfeAktion(),
        frage: mitmachFrage?.erwartet,
        hilfe: mitmachFrage?.fehlerHilfe ?? hilfe,
      );

  /// Übernimmt einen vorhandenen [NachhilfeSchritt]; zurück per
  /// [toNachhilfeSchritt] ergibt sich wieder derselbe Schritt.
  static ErklaerSchritt ausNachhilfeSchritt(
          NachhilfeSchritt schritt, int reihenfolge) =>
      ErklaerSchritt(
        id: schritt.id,
        reihenfolge: reihenfolge,
        bild: BestehendeAktion(schritt.aktion),
        sprechtext: schritt.text,
        akteur: schritt.akteur,
        mitmachFrage: schritt.frage == null
            ? null
            : MitmachFrage(frage: schritt.text, erwartet: schritt.frage!),
        hilfe: schritt.hilfe,
      );

  Map<String, Object> toJson() => <String, Object>{
        'id': id,
        'reihenfolge': reihenfolge,
        'wer': akteur.name,
        'bild': bild.toJson(),
        'sprechtext': sprechtext,
        if (rechnung != null) 'rechnung': rechnung!.toJson(),
        if (mitmachFrage != null) 'mitmachFrage': mitmachFrage!.toJson(),
        if (hilfe != null) 'hilfe': hilfe!,
      };

  @override
  bool operator ==(Object other) =>
      other is ErklaerSchritt &&
      other.id == id &&
      other.reihenfolge == reihenfolge &&
      other.bild == bild &&
      other.sprechtext == sprechtext &&
      other.akteur == akteur &&
      other.rechnung == rechnung &&
      other.mitmachFrage == mitmachFrage &&
      other.hilfe == hilfe;

  @override
  int get hashCode => Object.hash(
      id, reihenfolge, bild, sprechtext, akteur, rechnung, mitmachFrage, hilfe);
}

/// Eine Erklärung: eine Aufgabe, ein Weg, eine Stufe, geordnete Schritte.
/// Erweitert [NachhilfePlan] und ist die Quelle: [toNachhilfePlan] ist eine
/// vereinfachende Einbahn, nur [ausPlan] → [toNachhilfePlan] ist verlustfrei.
class Erklaerung {
  const Erklaerung({
    required this.id,
    required this.aufgabe,
    required this.weg,
    required this.stufe,
    required this.schritte,
    NachhilfeAufgabe? original,
    this.einleitung,
    this.lob,
    this.abschluss,
  }) : _original = original;

  final String id;

  /// Die Aufgabe, an der erklärt wird (Operation, Operanden, Ergebnis).
  final NachhilfeAufgabe aufgabe;
  final NachhilfeAufgabe? _original;
  final NachhilfeWeg weg;
  final NachhilfeStufe stufe;
  final List<ErklaerSchritt> schritte;
  final String? einleitung;
  final String? lob;
  final String? abschluss;

  /// Aufgabe, bei der das Kind hängt; ohne Angabe die [aufgabe] selbst.
  NachhilfeAufgabe get original => _original ?? aufgabe;

  ErklaerRechenart get rechenart => ErklaerRechenartInfo.ausTyp(aufgabe.typ);
  int get a => aufgabe.a;
  int get b => aufgabe.b;
  int get ergebnis => aufgabe.ergebnis;

  /// Schritte nach [ErklaerSchritt.reihenfolge] sortiert.
  List<ErklaerSchritt> get geordnet => List.unmodifiable(
      [...schritte]..sort((x, y) => x.reihenfolge.compareTo(y.reihenfolge)));

  /// Reihenfolge eindeutig und lückenlos 1 … n?
  bool get reihenfolgeEindeutig {
    final r = schritte.map((s) => s.reihenfolge).toSet();
    return r.length == schritte.length &&
        List.generate(schritte.length, (i) => i + 1).every(r.contains);
  }

  bool get idsEindeutig =>
      schritte.map((s) => s.id).toSet().length == schritte.length;

  /// Liste der Probleme; leer heißt: rechnerisch und formal in Ordnung.
  List<String> pruefe() => [
        if (schritte.isEmpty) 'keine Schritte',
        if (!reihenfolgeEindeutig) 'Reihenfolge nicht eindeutig 1 … n',
        if (!idsEindeutig) 'Schritt-ids doppelt',
        for (final s in schritte) ...[
          if (s.rechnung != null && !s.rechnung!.stimmt)
            '${s.id}: Rechnung falsch (${s.rechnung!.text})',
          if (s.mitmachFrage != null && !s.mitmachFrage!.stimmig)
            '${s.id}: erwartete Antwort passt nicht zur Rechnung',
          if (s.bild case final Zerlegen z when !z.stimmt)
            '${s.id}: Zerlegung falsch',
          if (s.bild case final Halbieren h when !h.geht)
            '${s.id}: ungerade Reihenzahl halbiert',
          // Nachhilfe-Regel: an der Originalaufgabe nie das Ergebnis zeigen.
          if (stufe.anOriginal &&
              aufgabe == original &&
              ((s.rechnung?.istAufgabe(aufgabe) ?? false) ||
                  (s.mitmachFrage?.rechnung?.istAufgabe(aufgabe) ?? false)))
            '${s.id}: verrät das Ergebnis der Originalaufgabe',
        ],
      ];

  /// Vereinfachende Übersetzung (Einbahn) in den bestehenden [NachhilfePlan].
  /// Verloren gehen: [id], alles, was [ErklaerSchritt.toNachhilfeSchritt]
  /// verliert, und die Unterscheidung „nicht gesetzt“ bei [einleitung] und
  /// [abschluss] (werden `''`) sowie bei [lob] (wird das Standard-Lob
  /// [LumoNachhilfe.lobFuer]). Wer die Erklärung braucht, behält sie;
  /// [ausPlan] dieses Plans liefert eine andere Erklärung.
  NachhilfePlan toNachhilfePlan() => NachhilfePlan(
        original: original,
        aufgabe: aufgabe,
        weg: weg,
        stufe: stufe,
        einleitung: einleitung ?? '',
        schritte: List.unmodifiable(
            [for (final s in geordnet) s.toNachhilfeSchritt()]),
        lob: lob ?? const LumoNachhilfe().lobFuer(weg),
        abschluss: abschluss ?? '',
      );

  /// Übernimmt einen vorhandenen [NachhilfePlan] (z. B. aus
  /// `LumoNachhilfe().plan(...)`) als Erklärung, ohne ihn zu verändern.
  /// Verlustfrei in dieser Richtung: `ausPlan(p).toNachhilfePlan()` hat
  /// dasselbe JSON wie `p`. Die [id] wird aus Aufgabe, Weg und Stufe gebildet.
  static Erklaerung ausPlan(NachhilfePlan plan) => Erklaerung(
        id: '${plan.aufgabe.typ.schluessel}_${plan.aufgabe.a}_'
            '${plan.aufgabe.b}_${plan.weg.name}_${plan.stufe.name}',
        aufgabe: plan.aufgabe,
        original: plan.original,
        weg: plan.weg,
        stufe: plan.stufe,
        schritte: List.unmodifiable([
          for (var i = 0; i < plan.schritte.length; i++)
            ErklaerSchritt.ausNachhilfeSchritt(plan.schritte[i], i + 1),
        ]),
        einleitung: plan.einleitung,
        lob: plan.lob,
        abschluss: plan.abschluss,
      );

  Map<String, Object> toJson() => <String, Object>{
        'id': id,
        'rechenart': rechenart.name,
        'a': a,
        'b': b,
        'ergebnis': ergebnis,
        'originalA': original.a,
        'originalB': original.b,
        'weg': weg.schluessel,
        'stufe': stufe.name,
        'schritte': [for (final s in geordnet) s.toJson()],
        if (einleitung != null) 'einleitung': einleitung!,
        if (lob != null) 'lob': lob!,
        if (abschluss != null) 'abschluss': abschluss!,
      };

  @override
  bool operator ==(Object other) =>
      other is Erklaerung &&
      other.id == id &&
      other.aufgabe == aufgabe &&
      other.original == original &&
      other.weg == weg &&
      other.stufe == stufe &&
      _gleicheListe(other.schritte, schritte) &&
      other.einleitung == einleitung &&
      other.lob == lob &&
      other.abschluss == abschluss;

  @override
  int get hashCode => Object.hash(id, aufgabe, original, weg, stufe,
      Object.hashAll(schritte), einleitung, lob, abschluss);
}

bool _gleicheListe(List<Object?> x, List<Object?> y) {
  if (x.length != y.length) return false;
  for (var i = 0; i < x.length; i++) {
    if (x[i] != y[i]) return false;
  }
  return true;
}
