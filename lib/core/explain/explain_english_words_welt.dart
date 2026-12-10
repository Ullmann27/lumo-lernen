import 'explain_english_notes.dart';

/// Tiere, Wetter, Wochentage und Länder.
const englishNotesWelt = <String, EnNote>{
  // ─── Tiere ─────────────────────────────────────────────────────────
  'dog': EnNote(
      '=',
      'Du kennst das Wort vom „Hotdog“. Wörtlich heißt das „heißer …“. Gemeint ist ein Haustier, das bellt.',
      'Das Würstel im Weckerl hat einen englischen Namen aus zwei Teilen. Der zweite Teil ist das gesuchte Tier.'),
  'cat': EnNote('kät',
      'Beide Wörter beginnen mit einem „k“-Laut und haben ein „t“ darin. Das Tier schnurrt und miaut.'),
  'bird': EnNote(
      'börd',
      'Im Spiel „Angry Birds“ fliegen diese Tiere durch die Luft. Sie haben Federn und einen Schnabel.',
      'In einem bekannten Handyspiel schleuderst du zornige Tiere mit Federn durch die Luft. Im Namen des Spiels steckt das Wort.'),
  'fish': EnNote('',
      'Sprich es laut: Das englische und das deutsche Wort klingen gleich. Nur am Ende schreibt man es anders.'),
  'horse': EnNote('hors',
      'Ein altes deutsches Wort für dieses Tier ist „Ross“. Das englische Wort klingt ähnlich, mit einem „h“ davor.'),
  'cow': EnNote('kau',
      'Beide Wörter beginnen mit einem „k“-Laut und sind ganz kurz. Das Tier gibt Milch und macht „Muh“.'),
  'pig': EnNote(
      '=',
      'Die Zeichentrickfigur „Peppa Pig“ ist so ein Tier: rosa, mit Ringelschwanz und Rüssel.',
      'Eine bekannte rosa Zeichentrickfigur heißt Peppa. Ihr zweiter Name ist das englische Wort für dieses Tier.'),
  'sheep': EnNote('schiep',
      'Beide Wörter beginnen mit dem Laut „sch“. Die Trickfilmfigur „Shaun“ ist so ein Tier mit Wolle.'),
  'mouse': EnNote('',
      'Sprich es laut: Das englische und das deutsche Wort klingen fast gleich. Auch das Gerät am Computer heißt so.'),
  'bear': EnNote('',
      'Sprich es laut: Es klingt fast wie das deutsche Wort. Als Stofftier heißt es „Teddy“.'),
  'bee': EnNote('bie',
      'Beide Wörter beginnen mit „b“ und haben ein langes „i“. Das Tier summt und macht Honig.'),
  'butterfly': EnNote(
      'batterflai',
      'Das Wort hat zwei Teile: „butter“ und „fly“, also „fliegen“. Gemeint ist ein Tier mit bunten Flügeln.',
      'Das englische Wort hat zwei Teile: Vorne steht etwas, das du aufs Brot streichst. Hinten steht „fliegen“.'),
  'chick': EnNote(
      'tschick',
      'Es ist das Junge von „chicken“. Gelb und flauschig schlüpft es aus dem Ei.',
      'Nimm das englische Wort, das du von den „Nuggets“ kennst, und lass die Endung weg. Das Junge ist ja auch kleiner.'),
  'chicken': EnNote(
      'tschicken',
      'Du kennst das Wort von den „Chicken Nuggets“. Von welchem Tier am Bauernhof kommen sie?',
      'Knusprige „Nuggets“ haben vorne einen englischen Namen. Das ist das gesuchte Wort.'),
  'donkey': EnNote(
      'donki',
      'Im Film „Shrek“ heißt der sprechende Freund mit den langen Ohren auf Englisch genau so. Er ruft „I-ah“.',
      'Das englische Wort beginnt mit „d“ und endet auf „key“. Du hörst es im Namen eines alten Spiels mit einem Affen namens Kong.'),
  'duck': EnNote('dack',
      'Donald und Dagobert tragen dieses Wort als Nachnamen. Was für Tiere sind die beiden?'),
  'elephant': EnNote('elefent',
      'Sprich es laut: Es klingt fast wie das deutsche Wort. Im Englischen schreibt man „ph“ für den „f“-Laut.'),
  'fox': EnNote('=',
      'Beide Wörter beginnen mit „f“ und enden mit einem „ks“-Laut. Lumo ist auch so ein Tier.'),
  'frog': EnNote('=',
      'Beide Wörter beginnen mit „fr“. Das Tier quakt und hüpft am Teich.'),
  'goat': EnNote('gout',
      'Das alte deutsche Wort „Geiß“ beginnt mit demselben Laut. Das Tier meckert und hat einen Bart.'),
  'hedgehog': EnNote(
      'hedsch-hog',
      'Das Wort beginnt mit „hedge“, das heißt Hecke. Darunter wohnt das Tier. Auch die blaue Spielfigur Sonic ist eines.',
      'Das englische Wort ist lang und beginnt mit dem Wort für „Hecke“. Auch die blaue Spielfigur Sonic trägt es im Namen.'),
  'lion': EnNote('laien',
      'Beide Wörter beginnen mit „l“. Das Tier brüllt laut, hat eine Mähne und heißt König der Tiere.'),
  'owl': EnNote('aul',
      'Das englische Wort ist ganz kurz. Wie im Deutschen ist „l“ der einzige Mitlaut, den du hörst. Das Tier ruft nachts „Schuhu“.'),
  'rabbit': EnNote(
      'räbbit',
      'In „Peter Rabbit“ hoppelt so ein Tier durch den Garten und stibitzt Gemüse.',
      'Ein berühmter Peter aus englischen Kinderbüchern hoppelt durch den Garten. Sein Nachname ist das gesuchte Wort.'),
  'snake': EnNote('snäik',
      'Das englische Wort beginnt mit „s“, dem Geräusch, das dieses Tier macht. Es hat keine Beine.'),
  'spider': EnNote(
      'spaider',
      'Du kennst das Wort von „Spiderman“. Er klettert Wände hoch und baut Netze wie dieses Tier.',
      'Ein Superheld im rot-blauen Anzug schießt Netze. Der erste Teil seines Namens ist das gesuchte Tier.'),
  'squirrel': EnNote('skwirrel',
      'Das englische Wort klingt ein wenig wie „Quirl“: So flink wirbelt das Tier den Baumstamm hinauf.'),
  'turtle': EnNote(
      'törtl',
      'Die „Ninja Turtles“ sind grüne Helden mit Panzer. Welches Tier trägt einen Panzer?',
      'Grüne Ninja-Helden mit Panzer sind aus Film und Spiel bekannt. Der zweite Teil ihres Namens ist das Wort.'),

  // ─── Wetter ────────────────────────────────────────────────────────
  'sun': EnNote('san',
      'Beide Wörter beginnen mit „s“ und haben ein „n“ darin. Sie strahlt am Tag und wärmt die Erde.'),
  'rain': EnNote('räin',
      'Beide Wörter beginnen mit „r“ und enden auf „n“. Dafür brauchst du Schirm und Gummistiefel.'),
  'snow': EnNote(
      'snou',
      'Du kennst das Wort vom „Snowboard“: Worauf fährt man damit den Hang hinunter?',
      'Beide Wörter beginnen mit einem Zischlaut und haben danach ein „n“. Ein Brett für den Winterhang heißt danach, mit „board“ am Ende.'),
  'cloud': EnNote(
      'klaud',
      'Fotos vom Handy liegen oft in der „Cloud“. Das Wort meint eigentlich etwas Weißes oder Graues am Himmel.',
      'Fotos vom Handy speichert man oft „am Himmel“, sagt man. Dieser Speicher trägt das englische Wort als Namen.'),
  'cloudy': EnNote(
      'klaudi',
      'Vorne steht „cloud“, hinten ein „y“. Mit „y“ wird daraus ein Wiewort: Wie ist der Himmel dann?',
      'Nimm das englische Wort für das weiße Ding am Himmel und häng ein „y“ an. So wird daraus ein Wiewort.'),
  'cool': EnNote('kuhl',
      'Beide Wörter beginnen mit einem „k“-Laut und enden auf „l“. Du sagst es auch, wenn du etwas super findest.'),
  'dry': EnNote('drai',
      'Beide Wörter beginnen mit „dr“ oder „tr“. So ist die Wäsche, wenn sie lange auf der Leine hing.'),
  'foggy': EnNote(
      'foggi',
      'Das „y“ am Ende macht ein Wiewort. „fog“ ist grauer Dunst über der Wiese: Man sieht kaum zum Nachbarhaus.',
      'Das englische Wort beginnt mit „f“ und endet auf „y“. Es beschreibt grauen Dunst, in dem man kaum etwas sieht.'),
  'stormy': EnNote(
      'stormi',
      'Vorne steht „storm“: Das klingt fast wie das deutsche Wort für sehr starken Wind. Das „y“ macht daraus ein Wiewort.',
      'Das englische Wort klingt vorne fast wie „Sturm“. Am Ende hängt ein „y“, das macht daraus ein Wiewort.'),
  'wet': EnNote('=',
      'Das englische Wort beginnt mit „w“ wie „Wasser“. So bist du nach einem Sprung ins Schwimmbecken.'),

  // ─── Wochentage ────────────────────────────────────────────────────
  'Monday': EnNote(
      'mandäi',
      'Alle englischen Wochentage enden auf „day“. Vorne steht „Mon“ wie im deutschen Namen: Es ist der Tag des Mondes.',
      'Alle englischen Wochentage enden gleich. Dieser beginnt mit denselben drei Buchstaben wie der deutsche Name.'),
  'Tuesday': EnNote(
      'tjusdäi',
      'Es ist der Tag nach „Monday“. Achtung: Er beginnt mit „Tu“. Der ähnliche Tag mit „Th“ kommt später in der Woche.',
      'Es ist der zweite Tag der Woche. Sein englischer Name beginnt mit „Tu“. Der ähnliche Name mit „Th“ ist ein späterer Tag.'),
  'Wednesday': EnNote(
      'wensdäi',
      'Das erste „d“ bleibt stumm. Es ist der mittlere Schultag: gleich viele Schultage davor wie danach.',
      'Es ist der mittlere Schultag. Sein englischer Name beginnt mit „W“ und ist der längste der Woche.'),
  'Thursday': EnNote(
      'thörsdäi',
      'Vorne steckt „Thor“, der Gott mit dem Hammer. Auch der deutsche Name erinnert an sein Gewittergeräusch.',
      'Der Tag ist nach dem Gott mit dem Hammer benannt, im Englischen nach Thor. Der Name beginnt also mit „Th“.'),
  'Friday': EnNote('fraidäi',
      'Beide Namen beginnen mit „Fr“. Es ist der letzte Schultag der Woche.'),
  'Saturday': EnNote('sätterdäi',
      'Beide Namen beginnen mit „Sa“. An diesem schulfreien Tag haben die Geschäfte noch offen.'),
  'Sunday': EnNote(
      'sandäi',
      'Vorne steckt „Sun“: Das klingt ähnlich wie im deutschen Namen. An diesem Tag haben die Geschäfte zu.',
      'Beide Namen beginnen mit dem Wort für den hellen Stern am Taghimmel. An diesem Tag haben die Geschäfte zu.'),
  'on Monday': EnNote(
      'on mandäi',
      '„on“ heißt hier „am“. Danach steht der Wochentag. „Mon“ beginnt wie der deutsche Name.',
      'Du brauchst ein kurzes Wort mit „o“ für „am“. Danach folgt der Wochentag, der wie der deutsche Name beginnt.'),
  'on Tuesday': EnNote(
      'on tjusdäi',
      '„on“ heißt hier „am“. Danach steht der Wochentag: Es ist der Tag nach „Monday“.',
      'Du brauchst ein kurzes Wort mit „o“ für „am“. Danach folgt der zweite Tag der Woche: Er beginnt mit „Tu“.'),
  'on Wednesday': EnNote(
      'on wensdäi',
      '„on“ heißt hier „am“. Danach steht der Wochentag: der mittlere Schultag. Das erste „d“ darin bleibt stumm.',
      'Du brauchst ein kurzes Wort mit „o“ für „am“. Danach folgt der mittlere Schultag: Er beginnt mit „W“.'),
  'on Thursday': EnNote(
      'on thörsdäi',
      '„on“ heißt hier „am“. Im Wochentag steckt „Thor“, der Gott mit dem Hammer.',
      'Du brauchst ein kurzes Wort mit „o“ für „am“. Danach folgt der Tag des Gottes mit dem Hammer: Er beginnt mit „Th“.'),
  'on Friday': EnNote(
      'on fraidäi',
      '„on“ heißt hier „am“. Der Wochentag beginnt mit „Fr“ wie der deutsche Name.',
      'Du brauchst ein kurzes Wort mit „o“ für „am“. Danach folgt der letzte Schultag: Er beginnt mit „Fr“.'),
  'on Saturday': EnNote(
      'on sätterdäi',
      '„on“ heißt hier „am“. Der Wochentag beginnt mit „Sa“ wie der deutsche Name.',
      'Du brauchst ein kurzes Wort mit „o“ für „am“. Danach folgt der erste schulfreie Tag: Er beginnt mit „Sa“.'),
  'on Sunday': EnNote(
      'on sandäi',
      '„on“ heißt hier „am“. Im Wochentag steckt „Sun“, der helle Stern am Taghimmel.',
      'Du brauchst ein kurzes Wort mit „o“ für „am“. Danach folgt der Tag, an dem die Geschäfte zu haben.'),
  'every day': EnNote(
      'ewri däi',
      '„day“ heißt Tag. „every“ meint: Keiner wird ausgelassen. Wie oft putzt du deine Zähne?',
      'Du brauchst mehrere Wörter: ein Wort für „keiner wird ausgelassen“, das mit „e“ beginnt, und das Wort für „Tag“.'),
  'next week': EnNote(
      'nekst wiek',
      '„next“ klingt ähnlich wie das deutsche Wort für „gleich danach“. „week“ sind sieben Tage.',
      'Du brauchst mehrere Wörter: Das erste klingt ähnlich wie das deutsche und endet auf „xt“. Das zweite sind sieben Tage.'),
  'weekend': EnNote(
      'wiekend',
      'Das Wort hat zwei Teile: „week“ sind sieben Tage, „end“ klingt wie das deutsche Wort. Da hast du schulfrei.',
      'Das englische Wort hat zwei Teile: vorne das Wort für sieben Tage, hinten „end“. Da hast du schulfrei.'),

  // ─── Länder ────────────────────────────────────────────────────────
  'Austria': EnNote('ostria',
      'Auf Autos aus unserem Land klebt ein „A“. Es steht für dieses englische Wort. Du liest es auch auf Schianzügen im Fernsehen.'),
  'Germany': EnNote('dschörmeni',
      'Das Wort erinnert an die „Germanen“, die früher dort lebten. Es ist unser großes Nachbarland im Norden.'),
  'Italy': EnNote('itali',
      'Sprich es laut: Es klingt fast wie der deutsche Name. Im Englischen endet es auf „y“.'),
  'France': EnNote('frahns',
      'Beide Namen beginnen mit „Fran“. In der Hauptstadt steht der Eiffelturm.'),
  'Spain': EnNote('späin',
      'Beide Namen beginnen mit „Spa“. Das Land liegt im Süden, und viele fahren dort ans Meer.'),
  'Switzerland': EnNote(
      'switserländ',
      'Vorne klingt „Switz“ ähnlich wie der deutsche Name. Es ist unser Nachbarland im Westen mit hohen Bergen.',
      'Der englische Name beginnt mit „Sw“ und endet auf „land“. Vorne klingt er ähnlich wie der deutsche Name.'),
  'Hungary': EnNote('hangeri',
      'Achtung, Falle: Das Wort klingt wie „hungry“, also hungrig. Gemeint ist aber unser Nachbarland im Osten.'),
  'Croatia': EnNote('kroäischa',
      'Beide Namen beginnen mit dem Laut „Kro“. Viele Familien aus Österreich fahren im Sommer dorthin ans Meer.'),
  'Slovenia': EnNote('sloviehnia',
      'Beide Namen beginnen mit „Slo“ und haben danach „v“ oder „w“. Das kleine Nachbarland liegt im Süden.'),
  'Poland': EnNote('pouländ',
      'Beide Namen beginnen mit „Pol“. Im Englischen endet der Name wie viele Ländernamen.'),
  'Finland': EnNote('finländ',
      'Sprich es laut: Es klingt fast wie der deutsche Name. Im Englischen steht nur ein „n“ in der Mitte.'),
  'Ireland': EnNote('aierländ',
      'Beide Namen beginnen mit „Ir“. Im Englischen steht noch ein „e“ dahinter. Man nennt das Land die grüne Insel.'),
  'Norway': EnNote('norwäi',
      'Beide Namen beginnen mit „Norw“. Der Name bedeutet „Weg nach Norden“.'),
  'Sweden': EnNote('swieden',
      'Beide Namen enden auf „eden“. Im Englischen beginnt der Name mit „Sw“.'),
  'Belgium': EnNote('beldschem',
      'Beide Namen beginnen mit „Belgi“. Nur das Ende ist anders.'),
  'Greece': EnNote('gries',
      'Beide Namen beginnen mit „Gr“. Im Land gibt es viele Inseln, alte Tempel und Olivenbäume.'),
  'Great Britain': EnNote(
      'gräit brittn',
      '„Great“ heißt groß. Das zweite Wort klingt ähnlich wie im deutschen Namen. Dort spricht man Englisch.',
      'Du brauchst mehrere Wörter: ein englisches Wort für „groß“, das mit „Gr“ beginnt, und den Namen der Insel.'),
  'Turkey': EnNote('törki',
      'Beide Namen beginnen mit „T“ und haben danach ein „r“ und ein „k“. Das englische Wort heißt auch „Truthahn“.'),
  'the Netherlands': EnNote(
      'the nätherländs',
      '„nether“ heißt nieder, „lands“ sind Länder. Dort gibt es Windmühlen, Tulpen und viele Fahrräder.',
      'Du brauchst mehrere Wörter: zuerst „the“, dann einen langen Namen. Er bedeutet wörtlich dasselbe wie der deutsche.'),
};
