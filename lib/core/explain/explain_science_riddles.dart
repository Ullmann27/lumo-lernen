/// Denkanstöße für die Rätsel „Wer bin ich?“ und „Was bin ich?“. Schlüssel
/// sind die drei Hinweise des Rätsels, genau wie sie in der Aufgabe stehen.
class RiddleNote {
  const RiddleNote(this.key, this.meaning, this.nudge);

  /// Wort aus dem Rätsel, das besonders weiterhilft.
  final String key;

  /// Kindgerechte Erklärung dieses Wortes.
  final String meaning;

  /// Zusätzliche Beobachtung, die nicht im Rätsel steht und nichts verrät.
  final String nudge;
}

RiddleNote? riddleNoteFor(String body) => scienceRiddleNotes[body.trim()];

const scienceRiddleNotes = <String, RiddleNote>{
  'Ich habe viele Stacheln. Im Winter halte ich Winterschlaf. Ich fresse gerne Käfer und Schnecken.':
      RiddleNote(
          'Stacheln',
          'Stacheln sind spitz und hart. Sie schützen ein Tier vor Feinden.',
          'Mehrere Tiere schlafen im Winter. Aber nur eines rollt sich bei Gefahr zu einer stacheligen Kugel ein.'),
  'Ich habe einen buschigen Schwanz. Ich klettere flink auf Bäume. Im Herbst verstecke ich Nüsse.':
      RiddleNote(
          'buschigen Schwanz',
          'Buschig heißt: dicht und flauschig wie ein Pinsel. Der Schwanz hilft beim Springen.',
          'Dieses Tier ist rotbraun und springt von Ast zu Ast. Seine Vorräte vergräbt es im Boden und findet nicht alle wieder.'),
  'Ich lebe am Bauernhof. Ich fresse Gras und Heu. Aus meiner Milch macht man Käse.':
      RiddleNote(
          'Milch',
          'Milch gibt ein Tier, das am Bauernhof gemolken wird.',
          'Dieses Tier ist groß und hat Hörner und einen Euter. Im Sommer steht es oft auf der Alm und macht „Muh“.'),
  'Ich habe sechs Beine und Flügel. Ich fliege von Blüte zu Blüte. Ich mache Honig.':
      RiddleNote(
          'Honig',
          'Honig ist süß und klebrig. Er entsteht aus dem Nektar der Blüten.',
          'Dieses Tier ist gelb-braun gestreift und summt. Es wohnt mit vielen anderen in einem Stock.'),
  'Ich kann weit springen. Ich lebe am Teich. Als Baby war ich eine Kaulquappe.':
      RiddleNote(
          'Kaulquappe',
          'Eine Kaulquappe ist ein Tierbaby mit rundem Kopf und Schwanz. Sie schwimmt im Wasser.',
          'Dieses Tier ist grün oder braun und hat eine glatte, feuchte Haut. Am Abend quakt es laut.'),
  'Ich bin ein Vogel. Ich bin in der Nacht wach. Ich kann meinen Kopf weit drehen.':
      RiddleNote(
          'in der Nacht wach',
          'Wer in der Nacht wach ist, jagt im Dunkeln und schläft am Tag.',
          'Dieser Vogel hat große runde Augen und fliegt fast lautlos. Sein Ruf klingt wie „Schuhu“.'),
  'Ich lebe im Wasser. Ich atme mit Kiemen. Ich habe Flossen und Schuppen.':
      RiddleNote(
          'Kiemen',
          'Mit Kiemen holt ein Tier die Luft zum Atmen direkt aus dem Wasser.',
          'Andere Wassertiere haben Fell oder Beine und müssen zum Atmen auftauchen. Dieses Tier bleibt immer unter Wasser.'),
  'Ich trage mein Haus auf dem Rücken. Ich bin sehr langsam. Ich hinterlasse eine Schleimspur.':
      RiddleNote(
          'Schleimspur',
          'Eine Schleimspur ist ein glänzender, feuchter Streifen am Boden.',
          'Dieses Tier hat keine Beine und kriecht auf seinem Bauch. Es hat zwei Fühler und mag feuchtes Wetter.'),
  'Ich grabe Gänge unter der Erde. Ich sehe sehr schlecht. Man sieht meine Erdhügel im Garten.':
      RiddleNote(
          'Erdhügel',
          'Ein Erdhügel ist ein kleiner Haufen lockerer Erde. Er entsteht, wenn jemand von unten Erde herausschiebt.',
          'Dieses Tier hat ein samtiges schwarzes Fell und Vorderpfoten wie kleine Schaufeln.'),
  'Ich bin ein Vogel. Ich klopfe Löcher in Baumstämme. Ich suche Insekten unter der Rinde.':
      RiddleNote(
          'klopfe',
          'Das Klopfen hörst du im Wald als schnelles Trommeln auf Holz.',
          'Dieser Vogel hat einen spitzen, harten Schnabel wie ein Meißel. Sein Trommeln hallt am Tag durch den Wald.'),
  'Ich kann fliegen, bin aber kein Vogel. Ich schlafe kopfüber. Ich orientiere mich mit Ultraschall.':
      RiddleNote(
          'kopfüber',
          '„Kopfüber“ heißt: mit dem Kopf nach unten. Dieses Tier hängt beim Schlafen an seinen Füßen.',
          'Dieses Tier ist ein Säugetier mit Fell und Flughäuten. Es jagt in der Dämmerung Insekten und wohnt in Höhlen oder Dachböden.'),
  'Ich habe große Nagezähne. Ich fälle Bäume. Ich baue Dämme im Fluss.':
      RiddleNote(
          'Dämme',
          'Ein Damm ist eine Mauer aus Ästen und Schlamm. Er staut das Wasser im Fluss auf.',
          'Dieses Tier hat ein braunes Fell und einen breiten, flachen Schwanz wie eine Kelle. Es schwimmt sehr gut.'),
  'Ich lebe hoch in den Bergen. Ich klettere sicher über Felsen. Ich habe kleine, gebogene Hörner.':
      RiddleNote(
          'Felsen',
          'Felsen sind steile, harte Steinwände. Dort klettern nur Tiere mit sehr sicheren Hufen.',
          'Dieses Tier sieht aus wie eine wilde Ziege. Es lebt in den Alpen, oberhalb der Almen.'),
  'Ich bin eine gelbe Blume. Später werde ich eine Pusteblume. Meine Samen fliegen mit dem Wind.':
      RiddleNote(
          'Pusteblume',
          'Eine Pusteblume ist eine weiße Kugel aus kleinen Schirmchen. Du kannst sie wegblasen.',
          'Diese Pflanze wächst im Frühling auf fast jeder Wiese. Ihre Blätter sind lang und gezackt, und im Stängel ist weißer Saft.'),
  'Ich wachse auf einem großen Baum. Meine Hülle ist stachelig. Im Herbst falle ich glänzend braun herunter.':
      RiddleNote(
          'stachelig',
          'Stachelig heißt: voller Spitzen. Die grüne Hülle schützt, was innen wächst.',
          'Kinder sammeln diese Früchte im Herbst und basteln daraus Tiere mit Zahnstochern.'),
  'Ich bin ein Muskel in deiner Brust. Ich pumpe Blut durch deinen Körper. Wenn du läufst, schlage ich schneller.':
      RiddleNote(
          'pumpe',
          'Pumpen heißt: etwas mit Druck weiterschieben, hier das Blut.',
          'Leg die Hand links auf die Brust. Du spürst ein gleichmäßiges Klopfen. Das Organ ist etwa so groß wie deine Faust.'),
  'Ich bin in deiner Brust. Mit mir atmest du. Ich hole Sauerstoff aus der Luft.':
      RiddleNote(
          'Sauerstoff',
          'Sauerstoff ist der Teil der Luft, den dein Körper zum Leben braucht.',
          'In der Brust sitzen zwei wichtige Organe. Eines klopft, das andere füllt sich beim Einatmen wie ein Ballon.'),
  'Ich trage einen Helm. Ich lösche Brände. Ich fahre mit Blaulicht und Sirene.':
      RiddleNote(
          'Brände',
          'Brände sind große Feuer. Zum Löschen braucht man viel Wasser und Schläuche.',
          'Mehrere Berufe fahren mit Blaulicht. Aber nur einer kommt mit einem roten Auto, Schläuchen und einer Drehleiter.'),
  'Ich stehe sehr früh auf. Ich arbeite mit Mehl und einem Ofen. Ich backe Brot und Semmeln.':
      RiddleNote(
          'Mehl',
          'Mehl ist gemahlenes Getreide. Mit Wasser wird daraus Teig.',
          'In der Früh duftet es aus dem Geschäft dieser Person. Dort holst du Kipferl fürs Frühstück.'),
  'Ich arbeite oft im Krankenhaus. Ich untersuche kranke Menschen. Ich höre mit dem Stethoskop dein Herz ab.':
      RiddleNote(
          'Stethoskop',
          'Ein Stethoskop ist ein Hörgerät mit Schlauch. Damit hört man Herz und Lunge ab.',
          'Zu dieser Person gehst du, wenn du Fieber oder Bauchweh hast. Sie trägt oft einen weißen Mantel.'),
  'Ich habe viele Farben. Ich erscheine, wenn Sonne und Regen zusammenkommen. Ich bin am Himmel wie ein Bogen.':
      RiddleNote(
          'viele Farben',
          'Viele Farben nebeneinander: Rot, Orange, Gelb, Grün, Blau und Violett.',
          'Du kannst es sehen, aber nie angreifen. Es entsteht, wenn Sonnenlicht durch Tropfen fällt.'),
  'Ich bin weiß und kalt. Ich falle im Winter vom Himmel. Aus mir kann man einen Mann bauen.':
      RiddleNote(
          'weiß und kalt',
          'Weiß und kalt ist etwas Gefrorenes. Es schmilzt in der warmen Hand.',
          'Es fällt in leichten Flocken und bleibt liegen. Du kannst darauf rodeln und Kugeln daraus formen.'),
  'Ich krabble auf Blättern. Ich fresse sehr viel. Später werde ich ein Schmetterling.':
      RiddleNote(
          'Schmetterling',
          'Ein Schmetterling war nicht immer bunt und geflügelt. Vorher lebt er in anderer Gestalt.',
          'Dieses Tier ist lang und weich und hat viele kurze Beine. Später spinnt es sich in eine Puppe ein.'),
  'Ich habe eine Nadel. Meine Nadel zeigt nach Norden. Mit mir findest du die Himmelsrichtung.':
      RiddleNote(
          'Norden',
          'Norden ist eine Himmelsrichtung. Auf der Landkarte ist Norden oben.',
          'Wanderer und Seeleute tragen dieses kleine runde Gerät bei sich. Die Nadel darin ist ein Magnet.'),
  'Ich messe etwas. Ich zeige an, wie warm oder kalt es ist. Man liest bei mir Grad Celsius ab.':
      RiddleNote(
          'Grad Celsius',
          'In Grad Celsius gibt man an, wie warm oder kalt etwas ist.',
          'Dieses Gerät hängt außen am Fenster. Ein ähnliches benutzt du, wenn du Fieber hast.'),
  'Ich trage eine Uniform. Ich regle manchmal den Verkehr. Ich helfe, wenn etwas gestohlen wurde.':
      RiddleNote(
          'Uniform',
          'Eine Uniform ist eine Dienstkleidung. Alle in diesem Beruf tragen die gleiche.',
          'Du rufst diese Person unter 133. Sie kommt mit einem Streifenwagen und sucht nach Dieben.'),
  'Ich arbeite in der Schule. Ich erkläre Rechnen und Lesen. Ich korrigiere eure Hefte.':
      RiddleNote(
          'Hefte',
          'In Hefte schreibst du in der Schule. Jemand schaut sie durch und bessert Fehler aus.',
          'Diese Person siehst du an jedem Schultag. Sie steht an der Tafel und kennt deinen Namen.'),
  'Ich arbeite mit Holz. Ich benutze Säge und Hobel. Ich baue Tische und Kästen.':
      RiddleNote(
          'Hobel',
          'Ein Hobel ist ein Werkzeug. Damit macht man Holz glatt, und es fallen Späne.',
          'In der Werkstatt dieser Person riecht es nach Holz und Leim. Am Boden liegen Sägespäne.'),
  'Ich arbeite draußen mit Pflanzen. Ich säe, gieße und schneide. In meinem Glashaus wachsen Blumen.':
      RiddleNote(
          'Glashaus',
          'Ein Glashaus ist ein Haus aus Glas. Darin ist es warm und hell, damit Pflanzen gut wachsen.',
          'Diese Person hat oft Erde an den Händen. Bei ihr kaufst du Blumenstöcke und junge Gemüsepflanzen.'),
  'Ich bin in deinem Bauch. Ich sehe aus wie ein Sack. Ich verdaue dein Essen.':
      RiddleNote(
          'verdaue',
          'Verdauen heißt: das Essen im Körper zerkleinern und die Kraft herausholen.',
          'Nach dem Schlucken rutscht das Essen durch die Speiseröhre hierher. Wenn dieses Organ leer ist, knurrt es.'),
  'Ich bin zweimal in deinem Gesicht. Ich habe eine bunte Iris. Mit mir kannst du sehen.':
      RiddleNote(
          'Iris',
          'Die Iris ist der farbige Ring rund um die schwarze Pupille: blau, grün oder braun.',
          'Dieses Sinnesorgan sitzt über der Nase. Du kannst es schließen, und Wimpern schützen es.'),
  'Ich bin links und rechts am Kopf. Ich fange Geräusche ein. Mit mir kannst du hören.':
      RiddleNote(
          'Geräusche',
          'Geräusche sind alles, was du hören kannst: Stimmen, Musik, Lärm.',
          'Dieses Sinnesorgan hat die Form einer Muschel. Manche tragen daran Schmuck, und im Winter schützt eine Haube es vor Kälte.'),
  'Ich habe ein rundes Glas. Ich mache kleine Dinge groß. Forscherinnen und Forscher lieben mich.':
      RiddleNote(
          'rundes Glas',
          'Das runde Glas ist in der Mitte dicker als am Rand. Deshalb verändert es, was du dahinter siehst.',
          'Dieses Ding hat einen Griff. Detektive halten es über Spuren, und du kannst damit Ameisen beobachten.'),
  'Ich messe etwas. Ich zeige an, wie schwer etwas ist. Bei mir liest man Kilogramm ab.':
      RiddleNote(
          'Kilogramm',
          'In Kilogramm gibt man an, wie schwer etwas ist. Ein Liter Milch wiegt etwa ein Kilogramm.',
          'Dieses Gerät steht in der Küche zum Abwiegen von Mehl und im Bad zum Draufsteigen.'),
  'Ich bin lang und gerade. Ich habe Striche und Zahlen. Mit mir misst du Zentimeter.':
      RiddleNote(
          'Zentimeter',
          'Zentimeter sind eine Einheit für Längen. Ein Fingernagel ist etwa einen Zentimeter breit.',
          'Dieses Ding liegt in deinem Federpennal. Du ziehst damit auch gerade Striche.'),
  'Ich schwebe am Himmel. Ich bestehe aus winzigen Wassertröpfchen. Aus mir kann Regen fallen.':
      RiddleNote(
          'Wassertröpfchen',
          'Wassertröpfchen sind winzige Tropfen. Sehr viele davon sehen zusammen weiß oder grau aus.',
          'Es sieht aus wie Watte und zieht mit dem Wind. Wird es dunkel und dick, nimmst du besser einen Schirm mit.'),
};
