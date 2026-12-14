import 'explain_science_notes.dart';

/// Österreich, Geschichte, Erde, Ökosysteme, Stromkreise, Diagramme.
const scienceNotesWelt = <String, SciNote>{
  // ─── Bundesländer Österreichs ──────────────────────────────────────
  'Welche Stadt ist die Hauptstadt von Niederösterreich?': SciNote(
      'Niederösterreich',
      'Niederösterreich ist das größte Bundesland. Es liegt rund um Wien, an der Donau.',
      'Welche dieser Städte ist selbst ein eigenes Bundesland?',
      'Früher wurde Niederösterreich von Wien aus regiert. Seit 1986 hat es eine eigene Hauptstadt. Sie liegt am Fluss Traisen.',
      'Sag den Satz: „Die Landesregierung von Niederösterreich sitzt in …“ Kennst du ihn so?'),
  'Welche Stadt ist die Hauptstadt von Kärnten?': SciNote(
      'Kärnten',
      'Kärnten ist das südlichste Bundesland. Es ist bekannt für seine warmen Badeseen.',
      'Welche dieser Städte liegen in anderen Bundesländern?',
      'Die Hauptstadt liegt nahe am Wörthersee. Ihr Wahrzeichen ist der Lindwurm, ein Drache aus Stein.',
      'Frag dich: Liegt meine Stadt in Kärnten, und steht dort der Lindwurmbrunnen?'),
  'Welches Bundesland hat Eisenstadt als Hauptstadt?': SciNote(
      'Eisenstadt',
      'Eisenstadt ist die kleinste Landeshauptstadt Österreichs. Dort steht das Schloss Esterházy.',
      'Wo auf der Österreich-Karte liegt jedes Bundesland?',
      'Eisenstadt liegt ganz im Osten, nicht weit vom Neusiedler See und von der Grenze zu Ungarn.',
      'Zeig auf der Österreich-Karte nach rechts, in den Osten. Welches schmale, lange Bundesland liegt dort?'),
  'In welchem Bundesland liegt Innsbruck?': SciNote(
      'Innsbruck',
      'Im Namen steckt der Fluss Inn. Innsbruck liegt mitten in den Alpen und hat das Goldene Dachl.',
      'Welche Bundesländer liegen im Westen Österreichs?',
      'Das Bundesland liegt im Westen und ist für Berge und Schigebiete bekannt. Es ist aber nicht das westlichste.',
      'Frag dich: Fließt der Inn durch mein Bundesland?'),
  'Welche Farben hat die österreichische Flagge?': SciNote(
      'Flagge',
      'Die Flagge ist das Fahnenzeichen eines Landes. Die österreichische hat drei waagrechte Streifen.',
      'Welche Flagge kennst du von einem Nachbarland?',
      'Unsere Flagge hat nur zwei verschiedene Farben. Dieselben Farben trägt das Nationalteam auf seinen Trikots.',
      'Denk an die Fahnen am Nationalfeiertag. Welche Farben siehst du?'),
  'Welche Stadt ist die Hauptstadt von Tirol?': SciNote(
      'Tirol',
      'Tirol liegt im Westen, mitten in den Alpen. Es ist bekannt für hohe Berge und Schigebiete.',
      'An welchem Fluss oder See liegt jede Stadt?',
      'Die Hauptstadt liegt in einem Tal zwischen hohen Bergen. Berühmt sind das Goldene Dachl und die Bergisel-Schanze.',
      'Frag dich: Steht in meiner Stadt das Goldene Dachl?'),
  'Welche Stadt ist Hauptstadt von Niederösterreich?': SciNote(
      'Hauptstadt',
      'In der Hauptstadt eines Bundeslandes arbeiten Landesregierung und Landtag.',
      'Zu welchem Bundesland gehört jede dieser Städte?',
      'Wien ist ein eigenes Bundesland, obwohl es mitten in Niederösterreich liegt. Die gesuchte Stadt liegt westlich davon an der Traisen.',
      'Frag dich: Liegt meine Stadt in Niederösterreich und nicht in einem anderen Bundesland?'),
  'In welchem Bundesland liegt die Landeshauptstadt Graz?': SciNote(
      'Graz',
      'Graz ist die zweitgrößte Stadt Österreichs. Ihr Wahrzeichen ist der Uhrturm auf dem Schlossberg.',
      'Wo liegt jedes Bundesland: im Westen, Osten oder Süden?',
      'Das Bundesland heißt auch „grünes Herz Österreichs“. Dort wachsen Äpfel und Kürbisse für das Kernöl.',
      'Frag dich: Kommt das Kürbiskernöl aus meinem Bundesland?'),
  'Welches Bundesland liegt ganz im Osten Österreichs?': SciNote(
      'ganz im Osten',
      'Osten ist auf der Landkarte rechts. Dort geht am Morgen die Sonne auf.',
      'Auf welcher Seite der Karte liegt jedes Bundesland?',
      'Ganz rechts auf der Karte liegt ein schmales Bundesland. Es grenzt an Ungarn, und dort ist der Neusiedler See.',
      'Fahr mit dem Finger auf der Österreich-Karte ganz nach rechts. Wo landest du?'),
  'Wie viele Bundesländer hat Österreich?': SciNote(
      'Bundesländer',
      'Ein Bundesland ist ein Teil Österreichs mit eigener Hauptstadt, zum Beispiel Tirol oder Wien.',
      'Welche Zahl kommt dir zu klein oder zu groß vor?',
      'Zähl mit: Vorarlberg, Tirol, Salzburg, Kärnten, Steiermark, Oberösterreich, Niederösterreich, Wien, Burgenland.',
      'Zähl ein zweites Mal von Osten nach Westen. Kommst du auf dieselbe Zahl?'),
  'Welches Bundesland liegt ganz im Westen Österreichs?': SciNote(
      'ganz im Westen',
      'Westen ist auf der Landkarte links. Dort geht am Abend die Sonne unter.',
      'Wo auf der Karte findest du jedes Bundesland?',
      'Ganz links auf der Karte liegt ein kleines Bundesland. Es grenzt an die Schweiz und an den Bodensee.',
      'Fahr mit dem Finger auf der Österreich-Karte ganz nach links. Wo landest du?'),
  'Wie heißt die Bundeshauptstadt von Österreich?': SciNote(
      'Bundeshauptstadt',
      'Die Bundeshauptstadt ist die Hauptstadt des ganzen Landes. Dort arbeiten Parlament, Regierung und Bundespräsident.',
      'Welche Stadt liegt gar nicht in Österreich?',
      'Es ist die größte Stadt Österreichs. Dort stehen der Stephansdom und das Riesenrad im Prater.',
      'Frag dich: Steht in meiner Stadt das Parlament von Österreich?'),
  'Welche Bundesländer grenzen an Niederösterreich?': SciNote(
      'grenzen',
      '„Grenzen an“ heißt: direkt daneben liegen, mit einer gemeinsamen Grenze.',
      'Welche Bundesländer liegen weit weg im Westen?',
      'Niederösterreich ist groß und liegt im Nordosten. Es hat deshalb mehrere Nachbarn, auch eine Stadt mitten drin.',
      'Fahr auf der Karte einmal rund um Niederösterreich. Wie viele Nachbarn zählst du?'),
  'Welches Bundesland ist das kleinste?': SciNote(
      'kleinste',
      'Gemeint ist die Fläche: Wie viel Platz nimmt das Bundesland auf der Landkarte ein?',
      'Welches sieht auf der Karte am kleinsten aus?',
      'Das kleinste Bundesland ist nur eine einzige Stadt. Trotzdem wohnen dort die meisten Menschen.',
      'Such auf der Karte das Bundesland, das wie ein Punkt aussieht. Passt deine Karte?'),
  'Welche Stadt ist die Hauptstadt der Steiermark?': SciNote(
      'Steiermark',
      'Die Steiermark heißt „grünes Herz Österreichs“. Sie hat viel Wald, Äpfel und Kürbisse.',
      'Zu welchem Bundesland gehört jede Stadt?',
      'Die Hauptstadt ist die zweitgrößte Stadt Österreichs. Über ihr steht der Uhrturm auf dem Schlossberg.',
      'Frag dich: Steht in meiner Stadt der Uhrturm?'),

  // ─── Geografie Österreich ──────────────────────────────────────────
  'Welches dieser Länder ist ein Nachbarland Österreichs?': SciNote(
      'Nachbarland',
      'Ein Nachbarland hat eine gemeinsame Grenze mit Österreich. Man kann direkt hinüberfahren.',
      'Welches Land berührt Österreich auf der Karte?',
      'Das gesuchte Land liegt im Osten, gleich hinter dem Burgenland. Seine Hauptstadt Budapest liegt auch an der Donau.',
      'Such Österreich auf der Europakarte. Berührt mein Land seine Grenze?'),
  'Welche Landeshauptstadt gehört zur Steiermark?': SciNote(
      'Steiermark',
      'Die Steiermark liegt im Südosten Österreichs. Durch das Land fließt die Mur.',
      'An welchem Fluss oder See liegt jede Stadt?',
      'Die gesuchte Stadt liegt an der Mur. Mitten in der Stadt ragt der Schlossberg mit dem Uhrturm auf.',
      'Sag den Satz: „Die Landeshauptstadt der Steiermark heißt …“ Kennst du ihn so?'),
  'Welcher ist der größte See, der zur Gänze in Österreich liegt?': SciNote(
      'zur Gänze',
      '„Zur Gänze“ heißt: ganz und gar. Kein Stück des Sees darf in einem Nachbarland liegen.',
      'Welche Seen teilt sich Österreich mit anderen Ländern?',
      'Zwei große Seen reichen über die Grenze: einer nach Ungarn, einer nach Deutschland und in die Schweiz. Der gesuchte See liegt im Salzkammergut.',
      'Frag dich: Liegt mein See ganz in Österreich, und zwar in Oberösterreich?'),
  'Wie heißt der höchste Berg Österreichs?': SciNote(
      'höchste',
      'Der höchste Berg ragt weiter in den Himmel als alle anderen im Land. Er ist fast 3800 Meter hoch.',
      'Welche Berge liegen im Osten und sind viel niedriger?',
      'Der höchste Berg steht in den Hohen Tauern, an der Grenze von Kärnten und Tirol. An seinem Fuß liegt ein großer Gletscher.',
      'Frag dich: Führt zu meinem Berg eine berühmte Hochalpenstraße?'),
  'Welcher See liegt im Osten Österreichs?': SciNote(
      'im Osten',
      'Osten ist auf der Landkarte rechts. Dort liegt das Burgenland.',
      'In welchem Bundesland liegt jeder See?',
      'Der gesuchte See ist sehr flach und von Schilf umgeben. Ein Teil gehört zu Ungarn.',
      'Fahr auf der Karte nach rechts ins Burgenland. Welchen See findest du dort?'),
  'Welche Stadt ist Hauptstadt von Oberösterreich?': SciNote(
      'Oberösterreich',
      'Oberösterreich liegt im Norden an der Donau. Dort gibt es auch den Attersee und den Traunsee.',
      'Welche dieser Städte liegt an der Donau?',
      'Die Hauptstadt liegt an der Donau. Nach ihr ist eine berühmte Torte mit Teiggitter und Ribiselmarmelade benannt.',
      'Frag dich: Fließt die Donau durch meine Stadt?'),
  'Welche Stadt ist Hauptstadt von Kärnten?': SciNote(
      'Kärnten',
      'Kärnten liegt ganz im Süden, an der Grenze zu Italien und Slowenien.',
      'In welchem Teil Österreichs liegt jede Stadt?',
      'Die Hauptstadt liegt am Ostufer des Wörthersees. Auf ihrem Hauptplatz speit ein steinerner Drache Wasser.',
      'Sag den Satz: „Die Hauptstadt von Kärnten heißt …“ Kennst du ihn so?'),
  'Welche Landeshauptstadt gehört zum Bundesland Salzburg?': SciNote(
      'Landeshauptstadt',
      'Jedes Bundesland hat eine Landeshauptstadt. Dort sitzt die Landesregierung.',
      'Zu welchem Bundesland gehört jede Stadt?',
      'Bei diesem Bundesland ist es besonders leicht: Stadt und Land tragen denselben Namen. Lies die Frage noch einmal genau.',
      'Lies die Frage und deine Karte laut hintereinander. Hörst du denselben Namen zweimal?'),
  'An welches Land grenzt Niederösterreich im Norden?': SciNote(
      'im Norden',
      'Norden ist auf der Landkarte oben. Niederösterreich liegt im Nordosten Österreichs.',
      'Auf welcher Seite Österreichs liegt jedes Land?',
      'Oberhalb vom Waldviertel und Weinviertel beginnt das gesuchte Land. Seine Hauptstadt ist Prag.',
      'Fahr auf der Karte von Niederösterreich nach oben. Welches Land erreichst du?'),
  'Wie viele Nachbarländer hat Österreich?': SciNote(
      'Nachbarländer',
      'Nachbarländer haben eine gemeinsame Grenze mit Österreich.',
      'Welche Zahlen liegen knapp daneben?',
      'Zähl mit: Deutschland, Tschechien, Slowakei, Ungarn, Slowenien, Italien, Schweiz und Liechtenstein.',
      'Fahr auf der Karte einmal rund um Österreich und zähl jedes Land.'),
  'Welcher große Fluss fließt durch Linz und Wien?': SciNote(
      'Linz und Wien',
      'Linz und Wien sind zwei Landeshauptstädte. Beide liegen am selben großen Strom.',
      'Welche Flüsse fließen in ganz anderen Ländern?',
      'Der Fluss ist der zweitlängste Europas. Über ihn gibt es einen berühmten Walzer, in dem er „schön“ und „blau“ heißt.',
      'Frag dich: Fließt mein Fluss durch Österreich?'),
  'Welche Landeshauptstadt gehört zu Tirol?': SciNote(
      'Tirol',
      'Tirol ist ein Bergland im Westen. Viele Gäste kommen zum Schifahren und Wandern.',
      'Welche Städte liegen im Osten oder Süden?',
      'Die Stadt liegt in einem Tal zwischen hohen Bergen. Dort fanden zweimal Olympische Winterspiele statt.',
      'Frag dich: Liegt meine Stadt mitten in den Alpen?'),
  'Wozu dient die Legende einer Landkarte?': SciNote(
      'Legende',
      'Die Legende ist ein kleiner Kasten am Rand der Landkarte.',
      'Welche Karte passt zu einem Kasten am Kartenrand?',
      'Auf der Landkarte siehst du blaue Linien, grüne Flächen und kleine Symbole. Wo schaust du nach, was sie bedeuten?',
      'Frag dich: Hilft mir meine Karte, ein unbekanntes Symbol zu verstehen?'),
  'In welches Meer mündet die Donau?': SciNote(
      'mündet',
      '„Münden“ heißt: Ein Fluss endet und fließt in ein Meer oder einen See.',
      'Welche Meere liegen im Norden Europas?',
      'Die Donau fließt nach Osten durch zehn Länder. Ihr Ziel liegt zwischen Rumänien, Bulgarien und der Türkei.',
      'Fahr auf der Europakarte die Donau entlang nach Osten. In welches Meer fließt sie?'),
  'Welche Hauptstadt gehört zu Vorarlberg?': SciNote(
      'Vorarlberg',
      'Vorarlberg ist das westlichste Bundesland. Es grenzt an die Schweiz, an Liechtenstein und an Deutschland.',
      'Welche Stadt liegt am weitesten im Westen?',
      'Die Hauptstadt liegt am Ufer des Bodensees. Im Sommer gibt es dort Festspiele auf einer Bühne im Wasser.',
      'Frag dich: Liegt meine Stadt am Bodensee?'),

  // ─── Lumos Österreich-Reise ────────────────────────────────────────
  'Durch welche Landeshauptstädte fließt die Donau?': SciNote(
      'Donau',
      'Die Donau ist Österreichs größter Fluss. Sie kommt aus Deutschland und fließt im Norden nach Osten.',
      'An welchem Fluss oder See liegt jede Stadt?',
      'Die Donau fließt durch Oberösterreich und Niederösterreich und dann durch die Bundeshauptstadt. Welche Hauptstädte liegen dort?',
      'Fahr auf der Karte die Donau entlang. Durch welche großen Städte kommst du?'),
  'Welche Farben hat die österreichische Fahne?': SciNote(
      'Fahne',
      'Die Fahne Österreichs hat drei waagrechte Streifen. Du siehst sie am Nationalfeiertag vor vielen Häusern.',
      'Welche Fahnen gehören zu Nachbarländern?',
      'Unsere Fahne hat nur zwei verschiedene Farben. Der obere und der untere Streifen sind gleich, der mittlere ist hell.',
      'Denk an ein Schirennen im Fernsehen: Welche Farben schwenken die österreichischen Fans?'),
  'In welchem Bundesland liegt der Neusiedler See?': SciNote(
      'Neusiedler See',
      'Der Neusiedler See ist flach, warm und von viel Schilf umgeben. Ein Teil gehört zu Ungarn.',
      'Welche Bundesländer liegen im Westen oder Süden?',
      'Der See liegt ganz im Osten Österreichs, in einer flachen Gegend mit Weingärten und Störchen.',
      'Fahr auf der Karte ganz nach Osten. Welches Bundesland liegt dort?'),
  'An welchem großen See liegt Bregenz?': SciNote(
      'Bregenz',
      'Bregenz ist die Hauptstadt von Vorarlberg, ganz im Westen Österreichs.',
      'In welchem Bundesland liegt jeder See?',
      'Der See ist so groß, dass drei Länder an ihm liegen: Österreich, Deutschland und die Schweiz.',
      'Frag dich: Liegt mein See ganz im Westen an der Grenze?'),
  'Wie heißt die Hauptstadt von Österreich?': SciNote(
      'Hauptstadt',
      'Die Hauptstadt eines Landes ist der Sitz von Regierung und Parlament. Meist ist sie auch die größte Stadt.',
      'Welche Städte sind Hauptstädte eines Bundeslandes?',
      'In unserer Hauptstadt wohnen fast zwei Millionen Menschen. Sie liegt an der Donau und ist zugleich ein eigenes Bundesland.',
      'Frag dich: Wohnt und arbeitet der Bundespräsident in meiner Stadt?'),
  'In welcher Stadt wurde Mozart geboren?': SciNote(
      'Mozart',
      'Wolfgang Amadeus Mozart war ein berühmter Komponist. Er kam 1756 zur Welt.',
      'Was weißt du über jede dieser Städte?',
      'Mozarts Geburtshaus steht in der Getreidegasse. Über der Stadt thront eine große Festung, und nach Mozart sind dort Schokokugeln benannt.',
      'Frag dich: Kommen die Mozartkugeln aus meiner Stadt?'),

  // ─── Geschichte ────────────────────────────────────────────────────
  'Was hilft uns, Vergangenes zu verstehen?': SciNote(
      'Vergangenes',
      'Vergangenes ist alles, was früher war, lange vor deiner Geburt.',
      'Was davon erzählt von früher?',
      'Forscher lesen alte Briefe, schauen alte Fotos an und untersuchen Funde. Für all das gibt es ein Wort, das auch beim Bach vorkommt.',
      'Frag dich: Kann mir meine Karte etwas über die Zeit der Urgroßeltern erzählen?'),
  'Was ist ein Beispiel für eine schriftliche historische Quelle?': SciNote(
      'schriftliche',
      '„Schriftlich“ heißt: Es wurde aufgeschrieben. „Historisch“ heißt: Es stammt aus früherer Zeit.',
      'Auf welcher Karte steht etwas Geschriebenes von früher?',
      'Gesucht ist etwas aus Papier mit Handschrift. Jemand hat es vor langer Zeit an einen anderen Menschen geschickt.',
      'Frag dich: Ist meine Karte alt, und kann man darauf etwas lesen?'),
  'Was zeigt eine Zeitleiste?': SciNote(
      'Zeitleiste',
      'Eine Zeitleiste ist eine lange Linie. Links steht, was früher war, rechts, was später kam.',
      'Welche Karte hat mit „früher“ und „später“ zu tun?',
      'Auf deiner eigenen Zeitleiste stehen Geburt, Kindergarten und Schulbeginn hintereinander. Was zeigt sie also?',
      'Frag dich: Kann ich an meiner Karte ablesen, was zuerst passiert ist?'),
  'Was war im Mittelalter oft auf einem Hügel gebaut?': SciNote(
      'Mittelalter',
      'Das Mittelalter war vor vielen hundert Jahren. Es gab Ritter, aber keinen Strom und keine Motoren.',
      'Was davon gab es damals noch gar nicht?',
      'Von einem Hügel sieht man Feinde früh kommen. Dicke Mauern, ein Turm und eine Zugbrücke schützten die Bewohner.',
      'Frag dich: Hat meine Karte dicke Mauern und einen Turm?'),
  'Wie hieß die große Römerstadt an der Donau in Niederösterreich?': SciNote(
      'Römerstadt',
      'Vor etwa 2000 Jahren gehörte unser Gebiet zum Römischen Reich. Die Römer bauten hier Städte und Lager.',
      'Welche dieser Städte liegen in Italien oder Griechenland?',
      'Die gesuchte Stadt lag östlich von Wien bei Petronell. Heute kannst du dort nachgebaute Römerhäuser besuchen.',
      'Frag dich: Liegt meine Stadt in Österreich an der Donau?'),
  'In welcher Zeit lebten Menschen als Jäger und Sammler?': SciNote(
      'Jäger und Sammler',
      'Jäger und Sammler hatten keine Felder und keine Geschäfte. Sie jagten Tiere und suchten Beeren und Wurzeln.',
      'Welche Zeit liegt am weitesten zurück?',
      'Diese Zeit ist die älteste. Die Menschen wohnten in Höhlen und Zelten. Ihr wichtigstes Material für Werkzeuge gab der Zeit den Namen.',
      'Frag dich: Gab es in meiner Zeit schon Burgen oder Maschinen?'),
  'In welcher Stadt residierten die Habsburger hauptsächlich?': SciNote(
      'residierten',
      '„Residieren“ heißt: als Herrscher an einem Ort wohnen und regieren. Die Habsburger waren Kaiser.',
      'In welcher Stadt stehen die größten Kaiserschlösser?',
      'Die Kaiser wohnten in der Hofburg und im Sommer im Schloss Schönbrunn. In welcher Stadt stehen beide?',
      'Frag dich: Kann ich in meiner Stadt das Schloss Schönbrunn besuchen?'),
  'Wie heißt die berühmte Steinfigur, die in der Wachau gefunden wurde?':
      SciNote(
          'Steinfigur',
          'Die Steinfigur ist nur etwa elf Zentimeter groß und fast 30.000 Jahre alt.',
          'Welche Karte ist ein Gemälde, welche eine Eismumie?',
          'Die Figur zeigt eine Frau. Sie trägt den Namen einer Göttin und den Namen des Ortes, an dem man sie fand.',
          'Frag dich: Steckt in meiner Karte ein Ort aus der Wachau?'),
  'Was ist Archäologie?': SciNote(
      'Archäologie',
      'Archäologinnen und Archäologen graben vorsichtig im Boden und pinseln Scherben und Knochen frei.',
      'Welche Karte passt zum Ausgraben?',
      'Was diese Forscher aus der Erde holen, ist sehr alt. Daraus lernen sie, wie Menschen früher gelebt haben.',
      'Frag dich: Hat meine Karte mit Dingen aus früheren Zeiten zu tun?'),
  'Wer führte 1774 in Österreich die allgemeine Schulpflicht ein?': SciNote(
      'Schulpflicht',
      'Schulpflicht heißt: Alle Kinder müssen lernen dürfen, nicht nur die reichen.',
      'Wer von ihnen regierte Österreich?',
      'Im Jahr 1774 regierte eine Frau. Sie hatte selbst sehr viele Kinder und lebte im Schloss Schönbrunn.',
      'Frag dich: War meine Person eine Herrscherin im 18. Jahrhundert?'),
  'Warum vergleichen wir mehrere Quellen zu einem Ereignis?': SciNote(
      'vergleichen',
      'Vergleichen heißt: nebeneinanderlegen und schauen, was gleich und was anders ist.',
      'Welche Karte stimmt auch bei einem Streit am Pausenhof?',
      'Frag zwei Kinder nach demselben Streit: Jedes erzählt ihn ein bisschen anders. Bei alten Berichten ist das genauso.',
      'Frag dich: Erklärt meine Karte, warum zwei Zeugen Verschiedenes erzählen?'),
  'Woraus bauten die Menschen in der Steinzeit Werkzeuge?': SciNote(
      'Steinzeit',
      'In der Steinzeit gab es keine Fabriken. Die Menschen nahmen, was sie in der Natur fanden.',
      'Welche Stoffe kommen aus Fabriken?',
      'Der Name der Zeit verrät schon ein Material. Dazu kamen Reste von erlegten Tieren und Äste aus dem Wald.',
      'Frag dich: Findet man alle Stoffe meiner Karte in der Natur?'),
  'Wer trug im Mittelalter oft Rüstung?': SciNote(
      'Rüstung',
      'Eine Rüstung ist ein Schutzanzug aus Eisen mit Helm und Handschuhen.',
      'Welche Berufe gibt es erst seit Kurzem?',
      'Dieser Kämpfer saß auf einem Pferd, trug Schwert und Schild und lebte auf einer Burg.',
      'Frag dich: Gab es meinen Beruf schon vor 800 Jahren?'),
  'Was war ein Handwerk im Mittelalter?': SciNote(
      'Handwerk',
      'Bei einem Handwerk stellt man mit den Händen und mit Werkzeug etwas her.',
      'Wofür braucht man Strom oder einen Motor?',
      'Dieser Handwerker machte Eisen im Feuer glühend und schlug es mit dem Hammer auf dem Amboss in Form.',
      'Frag dich: Geht meine Karte ganz ohne Strom und Motor?'),
  'Wer ist „Ötzi“?': SciNote(
      'Ötzi',
      'Der Name „Ötzi“ kommt von den Ötztaler Alpen. Dort haben ihn Wanderer 1991 entdeckt.',
      'Welche Karte passt zu einem Fund im Hochgebirge?',
      'Ötzi ist über 5000 Jahre alt. Kälte hat seinen Körper so lange erhalten. Bei ihm lagen Pfeile und ein Beil.',
      'Frag dich: Lebte meine Person lange vor Rittern und Kaisern?'),
  'Wie hieß die bekannte Kaiserin, die Mutter von 16 Kindern war?': SciNote(
      '16 Kindern',
      'Sechzehn Kinder sind außergewöhnlich viele. Die Herrscherin regierte trotzdem vierzig Jahre lang.',
      'Welche dieser Frauen herrschte in Österreich?',
      'Diese Herrscherin lebte im 18. Jahrhundert in Schönbrunn. Sie führte auch die Schulpflicht ein.',
      'Frag dich: Hat meine Kaiserin die Schule für alle Kinder eingeführt?'),

  // ─── Kontinente und Ozeane ─────────────────────────────────────────
  'Welcher Ozean ist der größte?': SciNote(
      'Ozean',
      'Ein Ozean ist ein riesiges Weltmeer zwischen den Kontinenten.',
      'Wo auf dem Globus liegt jeder Ozean?',
      'Der größte Ozean liegt zwischen Amerika auf der einen und Asien und Australien auf der anderen Seite. Er bedeckt fast ein Drittel der Erde.',
      'Dreh in Gedanken den Globus, bis du fast nur Blau siehst. Welcher Ozean ist das?'),
  'Welcher Kontinent ist sehr kalt und am Südpol?': SciNote(
      'Südpol',
      'Der Südpol ist der südlichste Punkt der Erde, ganz unten auf dem Globus.',
      'Auf welchen Kontinenten wohnen viele Menschen?',
      'Auf diesem Kontinent gibt es keine Städte, nur Forschungsstationen. Er ist fast ganz von dickem Eis bedeckt.',
      'Frag dich: Liegt mein Kontinent ganz unten auf dem Globus?'),
  'Welcher Kontinent ist der größte?': SciNote(
      'größte',
      'Der größte Kontinent hat die meiste Landfläche. Dort leben auch die meisten Menschen.',
      'Welcher Kontinent ist auf der Weltkarte eher klein?',
      'Auf dem größten Kontinent liegen China, Indien und Japan. Dort steht auch der höchste Berg der Erde.',
      'Frag dich: Liegen China und Indien auf meinem Kontinent?'),
  'Auf welchem Kontinent liegt Brasilien?': SciNote(
      'Brasilien',
      'Brasilien ist ein riesiges Land. Dort fließt der Amazonas durch den Regenwald.',
      'Auf welcher Seite des Atlantiks liegt jeder Kontinent?',
      'Brasilien liegt westlich vom Atlantik, auf der unteren Hälfte des Doppelkontinents. Dort wird viel Fußball gespielt.',
      'Such auf der Weltkarte den Amazonas. Auf welchem Kontinent fließt er?'),
  'Wo liegt die Sahara?': SciNote(
      'Sahara',
      'Die Sahara ist die größte heiße Wüste der Erde, voll Sand, Steinen und Dünen.',
      'Auf welchem Kontinent ist es sehr heiß und trocken?',
      'Die Sahara liegt südlich vom Mittelmeer. Dort ziehen Kamele durch den Sand, und weiter südlich leben Löwen und Elefanten.',
      'Frag dich: Liegt mein Kontinent gleich südlich von Europa?'),
  'Auf welchem Kontinent liegt Japan?': SciNote(
      'Japan',
      'Japan ist ein Land aus vielen Inseln im Pazifik. Man nennt es das Land der aufgehenden Sonne.',
      'Welcher Kontinent liegt weit im Osten?',
      'Japan liegt weit im Osten, in der Nähe von China und Korea. Zu welchem Kontinent gehören diese Länder?',
      'Frag dich: Liegt auch China auf meinem Kontinent?'),
  'Welcher Ozean liegt zwischen Europa und Amerika?': SciNote(
      'zwischen Europa und Amerika',
      'Wer von Europa nach Amerika will, muss über ein großes Meer fliegen oder mit dem Schiff fahren.',
      'Welche Karte ist gar kein Ozean?',
      'Kolumbus segelte 1492 über diesen Ozean nach Westen. Auch die Titanic war auf ihm unterwegs.',
      'Fahr auf der Weltkarte von Europa nach links. Welchen Ozean überquerst du?'),
  'Welcher ist der größte Ozean?': SciNote(
      'größte',
      'Der größte Ozean hat die meiste Wasserfläche. Alle Kontinente zusammen hätten darin Platz.',
      'Welche Karte ist nur ein kleineres Meer?',
      'Dieser Ozean liegt westlich von Amerika. Sein anderer Name heißt „Stiller Ozean“.',
      'Frag dich: Liegt mein Ozean zwischen Amerika und Asien?'),
  'Wie viele Kontinente gibt es?': SciNote(
      'Kontinente',
      'Ein Kontinent ist eine riesige Landmasse, ein Erdteil. Europa ist einer davon.',
      'Welche Zahl ist dir zu klein?',
      'Zähl mit: Europa, Asien, Afrika, Nordamerika, Südamerika, Australien und die Antarktis.',
      'Zeig jeden Kontinent auf der Weltkarte und zähl noch einmal.'),
  'Auf welchem Kontinent leben Pinguine in freier Natur vor allem?': SciNote(
      'Pinguine',
      'Pinguine sind Vögel, die nicht fliegen, aber sehr gut schwimmen. Sie mögen eisige Kälte.',
      'Wo gibt es Pinguine nur im Zoo?',
      'Die meisten Pinguine leben ganz im Süden der Erde, auf Eis und Schnee. Eisbären gibt es dort nicht.',
      'Frag dich: Liegt mein Kontinent am Südpol?'),
  'Was ist ein Ozean?': SciNote(
      'Ozean',
      'Auf dem Globus sind die Ozeane die großen blauen Flächen zwischen den Kontinenten.',
      'Welche Karte ist aus Wasser?',
      'Ein Ozean ist salzig und so breit, dass ein Schiff viele Tage zum anderen Ufer braucht.',
      'Frag dich: Ist meine Karte größer als ein ganzes Land?'),
  'Auf welchem Kontinent liegt Österreich?': SciNote(
      'Österreich',
      'Österreich ist unser Land. Seine Nachbarn sind zum Beispiel Deutschland, Italien und Ungarn.',
      'Welche Kontinente erreichst du nur mit einem langen Flug?',
      'Unser Kontinent hat eine eigene Fahne: blau mit zwölf goldenen Sternen. Auch unser Geld ist nach ihm benannt.',
      'Frag dich: Liegen auch Deutschland und Italien auf meinem Kontinent?'),
  'Welcher Kontinent ist zugleich ein Land?': SciNote(
      'zugleich',
      '„Zugleich“ heißt: beides auf einmal. Fast alle Kontinente bestehen aus vielen Ländern.',
      'Welche Kontinente haben viele verschiedene Länder?',
      'Auf diesem Kontinent leben Kängurus und Koalas. Er ist der kleinste Kontinent und liegt weit im Süden.',
      'Frag dich: Hat mein Kontinent nur eine einzige Regierung?'),
  'Wie viele Kontinente werden meistens gezählt?': SciNote(
      'meistens',
      '„Meistens“ heißt: So zählen es die meisten Schulbücher. Amerika wird dabei in Nord und Süd geteilt.',
      'Welche Zahl gehört eher zu Monaten?',
      'Fünf Erdteile kennst du von den olympischen Ringen. Zähl Amerika doppelt und nimm den Eiskontinent dazu.',
      'Sag alle Kontinente beim Namen und heb für jeden einen Finger.'),
  'Was ist der Äquator?': SciNote(
      'Äquator',
      'Den Äquator findest du auf jedem Globus. Er teilt die Erde in eine Nordhälfte und eine Südhälfte.',
      'Welche Karte kann eine ganze Kugel in zwei Hälften teilen?',
      'Den Äquator kann man nicht angreifen. Auf dem Globus ist er als Kreis rund um die dickste Stelle der Erde gezeichnet.',
      'Frag dich: Geht meine Karte einmal ganz um die Erdkugel?'),
  'Welcher Kontinent liegt rund um den Südpol?': SciNote(
      'rund um den Südpol',
      'Der Südpol liegt ganz unten auf dem Globus. „Rund um“ heißt: Der Pol ist in der Mitte des Kontinents.',
      'Welche Kontinente liegen zwar im Süden, sind aber warm?',
      'Gesucht ist der Kontinent aus Eis. Dort wohnen keine Menschen, nur Forscher bleiben einige Monate.',
      'Dreh den Globus um und schau von unten darauf. Welchen Kontinent siehst du in der Mitte?'),
  'Warum schmeckt Meerwasser meist salzig?': SciNote(
      'salzig',
      'Salzig schmeckt etwas, wenn Salz darin ist, auch wenn man es nicht sieht.',
      'Welche Karte erklärt den Geschmack wirklich?',
      'Rühr Salz in ein Glas Wasser: Es verschwindet, aber das Wasser schmeckt danach salzig. Flüsse tragen seit Urzeiten Salz aus Gestein ins Meer.',
      'Frag dich: Erklärt meine Karte, warum man das Salz im Meer nicht sieht?'),

  // ─── Ökosysteme ────────────────────────────────────────────────────
  'Was ist ein Lebensraum?': SciNote(
      'Lebensraum',
      'Das Wort besteht aus „Leben“ und „Raum“. Ein Raum ist ein Platz.',
      'Welche Karte ist ein Platz in der Natur?',
      'Der Teich ist der Lebensraum des Frosches, der Wald der des Rehs. Was ist ein Lebensraum also für ein Tier?',
      'Frag dich: Passt meine Karte auf Teich, Wald und Wiese?'),
  'Warum lassen wir im Wald auch Totholz liegen?': SciNote(
      'Totholz',
      'Totholz sind abgestorbene Äste und umgefallene Stämme. Sie verrotten langsam.',
      'Welche Karte verspricht nichts Unmögliches?',
      'Heb im Wald ein morsches Stück Holz auf: Darunter wimmelt es von Käfern, Asseln und Pilzen. Was ist das Holz für sie?',
      'Frag dich: Erklärt meine Karte, warum unter morschem Holz so viel lebt?'),
  'Was geschieht, wenn ein Lebensraum stark verschmutzt wird?': SciNote(
      'verschmutzt',
      '„Verschmutzt“ heißt: Müll, Öl oder Gift sind in Wasser, Boden oder Luft gelangt.',
      'Bei welcher Karte spüren Tiere und Pflanzen die Folgen?',
      'Stell dir einen Bach voll Müll und Öl vor. Wie geht es den Fischen und Fröschen, die dort wohnen und trinken?',
      'Frag dich: Passt meine Karte zu einem Fisch in schmutzigem Wasser?'),
  'Was zeigt eine Nahrungskette?': SciNote(
      'Nahrungskette',
      'Nahrung ist ein anderes Wort für Futter. Bei einer Kette hängt ein Glied am nächsten.',
      'Welche Karte hat mit Futter zu tun?',
      'Beispiel: Das Gras wird vom Hasen gefressen, der Hase vom Fuchs. Die Pfeile der Kette zeigen immer zum Nächsten, der satt wird.',
      'Frag dich: Geht es bei meiner Karte ums Essen und Gefressenwerden?'),
  'Was bedeutet nachhaltig?': SciNote(
      'nachhaltig',
      '„Nachhaltig“ kommt aus dem Wald: Man fällt nur so viele Bäume, wie nachwachsen.',
      'Bei welcher Karte bleibt etwas für später übrig?',
      'Wer nachhaltig lebt, denkt an die Kinder von morgen. Sie sollen auch noch Wälder, sauberes Wasser und gute Luft haben.',
      'Frag dich: Haben bei meiner Karte auch deine Enkel noch genug?'),
  'Welches Tier lebt im Teich?': SciNote(
      'Teich',
      'Ein Teich ist ein kleines, stilles Gewässer mit Schilf und Seerosen.',
      'Wo wohnt jedes dieser Tiere?',
      'Dieses Tier legt Laich ins Wasser. Aus den Eiern schlüpfen Kaulquappen. Es quakt und kann weit springen.',
      'Frag dich: Braucht mein Tier Wasser für seine Jungen?'),
  'Welche Nahrungskette ist möglich?': SciNote(
      'möglich',
      '„Möglich“ heißt: So kann es in der Natur wirklich vorkommen. In einer Nahrungskette stehen nur Lebewesen.',
      'Auf welchen Karten steht etwas, das nicht lebt?',
      'Eine Nahrungskette beginnt mit einer Pflanze. Dann kommt ein Pflanzenfresser und danach ein Fleischfresser.',
      'Lies deine Kette mit „wird gefressen von“ statt der Pfeile. Stimmt jeder Schritt?'),
  'Welche Stockwerke hat der Wald?': SciNote(
      'Stockwerke',
      'Stockwerke kennst du vom Haus. Im Wald meint man damit die Schichten von ganz unten bis ganz oben.',
      'Welche Karte beschreibt ein echtes Haus?',
      'Geh im Wald von unten nach oben: Erst Moos und Laub, dann niedrige Pflanzen, dann Büsche und ganz oben die Kronen.',
      'Frag dich: Wachsen alle Stockwerke meiner Karte wirklich im Wald?'),
  'Warum sind Bienen wichtig?': SciNote(
      'Bienen',
      'Bienen fliegen von Blüte zu Blüte und sammeln Nektar. Dabei bleibt Blütenstaub an ihnen hängen.',
      'Was kann eine Biene wirklich?',
      'Die Biene trägt den Blütenstaub zur nächsten Blüte. Nur so wachsen daraus Äpfel, Kirschen und Beeren.',
      'Frag dich: Gäbe es ohne meine Karte weniger Obst?'),
  'Was steht am Anfang jeder Nahrungskette?': SciNote(
      'Anfang',
      'Am Anfang steht das Lebewesen, das selbst niemanden frisst.',
      'Welche Karten fressen andere Lebewesen?',
      'Das erste Glied macht seine Nahrung selbst, nur aus Sonnenlicht, Wasser und Luft. Es ist meistens grün.',
      'Frag dich: Braucht meine Karte nur Sonne, Wasser und Luft zum Wachsen?'),
  'Eine Wiese wird seltener gemäht. Viele Blumen blühen. Wer findet dadurch mehr Nahrung?':
      SciNote(
          'Blumen',
          'In Blumen stecken Nektar und Blütenstaub. Wer davon lebt, freut sich über viele Blüten.',
          'Welche Karte braucht überhaupt Nahrung?',
          'Dinge essen nichts. Wer summt und flattert an einem Sommertag über einer bunten Wiese von Blüte zu Blüte?',
          'Frag dich: Lebt das auf meiner Karte, und frisst es etwas aus Blumen?'),
  'Wer zersetzt Laub im Waldboden zu Humus?': SciNote(
      'zersetzt',
      '„Zersetzen“ heißt: in winzige Teile zerlegen. Aus dem Laub wird so dunkle, lockere Erde.',
      'Welche Lebewesen leben im Boden?',
      'Die Helfer arbeiten im Dunkeln unter dem Laub. Die einen fressen sich durch die Erde, die anderen wachsen als feine Fäden.',
      'Frag dich: Leben beide Lebewesen meiner Karte unter dem Laub im Boden?'),
  'Was machen Zersetzer?': SciNote(
      'Zersetzer',
      'Im Wort steckt „zersetzen“. Zersetzer sind winzige Tiere, Pilze und Bakterien im Boden.',
      'Welche Karte passt zu Lebewesen im Boden?',
      'Ohne Zersetzer würde sich das Laub jedes Jahr höher stapeln. Was tun sie also mit abgefallenen Blättern und toten Tieren?',
      'Frag dich: Erklärt meine Karte, warum der Wald nicht im Laub erstickt?'),
  'Was schützt ein Wald?': SciNote(
      'Wald',
      'Ein Wald besteht aus vielen Bäumen. Ihre Wurzeln halten die Erde fest, und ihre Blätter kühlen die Luft.',
      'Welche Karte gehört zur Natur?',
      'Im Wald finden Rehe und Vögel ein Zuhause. Die Wurzeln halten bei Regen die Erde fest. Was schützt der Wald also alles?',
      'Frag dich: Nennt meine Karte mehrere Dinge aus der Natur?'),
  'Welche Nahrungskette ist richtig?': SciNote(
      'Nahrungskette',
      'In einer Nahrungskette zeigt jeder Pfeil zum Nächsten, der frisst. Die Reihenfolge ist wichtig.',
      'Womit beginnt jede Karte?',
      'Am Anfang steht immer eine Pflanze. Dann frag dich: Wer frisst Pflanzen, und wer frisst Fleisch?',
      'Setz für jeden Pfeil „wird gefressen von“ ein. Klingt jeder Satz wahr?'),
  'Was ist ein Ökosystem?': SciNote(
      'Ökosystem',
      'In einem „System“ hängt alles zusammen wie die Zahnräder einer Uhr. „Öko“ hat mit der Natur zu tun.',
      'Welche Karte beschreibt Natur, in der vieles zusammengehört?',
      'Im Teich brauchen Frösche die Insekten, Insekten die Pflanzen, Pflanzen das Wasser. Was gehört also alles zu einem Ökosystem?',
      'Frag dich: Kommen auf meiner Karte ein Ort, Pflanzen und Tiere vor?'),

  // ─── Stromkreise ───────────────────────────────────────────────────
  'Die Lampe im Batteriestromkreis ist aus. Ein Kabel ist unterbrochen. Was erklärt das?':
      SciNote(
          'unterbrochen',
          '„Unterbrochen“ heißt: Im Kabel ist eine Lücke. Der Weg ist dort zu Ende.',
          'Welche Karte passt zu einer Lampe, die aus ist?',
          'Strom fließt nur im Kreis: von der Batterie zur Lampe und wieder zurück. Was ist mit diesem Kreis, wenn irgendwo eine Lücke ist?',
          'Fahr den Weg des Stroms mit dem Finger nach. Kommst du ohne Sprung wieder bei der Batterie an?'),
  'Was passiert, wenn der Stromkreis unterbrochen ist?': SciNote(
      'Stromkreis',
      'In einem Stromkreis fließt der Strom im Kreis. Er braucht einen Weg ohne Lücke.',
      'Welche Karten haben mit dem Lämpchen zu tun?',
      'Denk an den Lichtschalter im Zimmer: Wenn du ihn ausschaltest, unterbrichst du den Stromkreis. Was siehst du dann?',
      'Frag dich: Kann Strom über eine Lücke springen? Was heißt das für das Lämpchen?'),
  'Womit üben Kinder einen einfachen Stromkreis sicher unter Anleitung?':
      SciNote(
          'sicher',
          '„Sicher“ heißt: Es kann dir nichts passieren. Starker Strom aus der Wand ist lebensgefährlich.',
          'Welche Karten haben mit dem Strom aus der Wand zu tun?',
          'In Taschenlampe und Spielzeug steckt eine schwache Stromquelle. Du darfst sie anfassen, ohne dass etwas passiert.',
          'Frag dich: Darf ich das auf meiner Karte gefahrlos in die Hand nehmen?'),
  'Welcher Stoff ist ein Isolator?': SciNote(
      'Isolator',
      'Ein Isolator lässt keinen Strom durch. Er schützt uns vor dem Strom im Draht.',
      'Welche Stoffe sind Metalle?',
      'Metalle leiten Strom. Woraus sind Handschuhe und Stiefel, die Elektriker zum Schutz tragen? Es ist weich und dehnbar.',
      'Frag dich: Ist mein Stoff ein Metall? Dann leitet er.'),
  'Warum darfst du nie in eine Steckdose greifen?': SciNote(
      'Steckdose',
      'Aus der Steckdose kommt sehr starker Strom für Herd, Staubsauger und Fernseher.',
      'Welche Karte nennt eine echte Gefahr?',
      'Der Strom aus der Wand ist viel stärker als der aus einer kleinen Batterie. Er kann durch den Körper fließen. Was heißt das für dich?',
      'Frag dich: Erklärt meine Karte, warum es Kindersicherungen für Steckdosen gibt?'),
  'Was braucht ein einfacher Stromkreis?': SciNote(
      'einfacher Stromkreis',
      'Ein Stromkreis braucht drei Dinge: eine Stromquelle, einen leitenden Weg und etwas, das den Strom nutzt.',
      'Welche Stoffe leiten keinen Strom?',
      'Prüf jede Karte auf zwei Dinge: Gibt es eine Stromquelle? Und ist die Verbindung aus Metalldraht, damit Strom fließen kann?',
      'Frag dich: Hat meine Karte eine Stromquelle, einen Draht aus Metall und etwas, das leuchtet?'),
  'Welcher Stoff leitet Strom gut?': SciNote(
      'leitet',
      '„Leiten“ heißt: Der Strom kann durch den Stoff hindurchfließen wie Wasser durch ein Rohr.',
      'Welche Stoffe sind keine Metalle?',
      'Strom fließt gut durch Metalle. Der Draht im Inneren eines Kabels glänzt rötlich. Aus welchem Metall ist er?',
      'Frag dich: Ist mein Stoff ein Metall?'),
  'Warum sind elektrische Kabel außen oft mit Kunststoff umhüllt?': SciNote(
      'umhüllt',
      '„Umhüllt“ heißt: rundherum eingepackt. Innen im Kabel ist ein Draht aus Metall.',
      'Was kann Kunststoff wirklich?',
      'Durch den Draht fließt Strom, durch Kunststoff nicht. Was passiert also, wenn du das Kabel außen anfasst?',
      'Frag dich: Erklärt meine Karte, warum man ein Kabel gefahrlos anfassen kann?'),
  'Was macht ein Schalter im Stromkreis?': SciNote(
      'Schalter',
      'Einen Schalter kannst du kippen oder drücken: ein oder aus.',
      'Welche Karte passt zu „ein“ und „aus“?',
      'Ein Schalter ist wie eine Zugbrücke im Weg des Stroms: Ist sie unten, kann der Strom hinüber. Ist sie oben, bleibt er stehen.',
      'Frag dich: Erklärt meine Karte beides, Licht an und Licht aus?'),
  'Warum soll man nicht an Steckdosen spielen?': SciNote(
      'Steckdosen',
      'In Steckdosen wartet starker Strom auf Geräte mit Stecker.',
      'Welche Karte ist ein ernster Grund?',
      'Strom sieht, hört und riecht man nicht. Fließt er durch den Körper, kann er schwer verletzen. Was ist Strom also?',
      'Frag dich: Würden deine Eltern meiner Karte zustimmen?'),
  'Der Schalter wird geöffnet. Was geschieht im einfachen Stromkreis?':
      SciNote(
          'geöffnet',
          'Ein geöffneter Schalter ist wie eine hochgezogene Brücke: Der Weg hat eine Lücke.',
          'Welche Karte passt zu einem Stromkreis mit Lücke?',
          'Bei offenem Schalter kann der Strom nicht mehr im Kreis fließen. Was macht eine Lampe, wenn kein Strom bei ihr ankommt?',
          'Denk an die Taschenlampe: Was passiert, wenn du den Schalter auf „aus“ schiebst?'),
  'Was ist ein Nichtleiter?': SciNote(
      'Nichtleiter',
      'Im Wort steckt „nicht leiten“. Durch einen Nichtleiter kann kein Strom fließen.',
      'Welche Stoffe glänzen metallisch?',
      'Alle Metalle leiten Strom. Woraus sind Lichtschalter, Steckergehäuse und die Hülle von Kabeln gemacht?',
      'Frag dich: Ist mein Stoff ein Metall? Dann ist er ein Leiter.'),
  'Was leitet Strom gut?': SciNote(
      'leitet',
      'Gut leiten heißt: Der Strom kommt leicht hindurch.',
      'Welche Stoffe findest du außen an Kabeln und Schaltern?',
      'Schau ein Kabel an, bei dem das Ende frei liegt: Innen glänzt ein Draht. Aus welcher Art von Stoff ist er?',
      'Frag dich: Glänzt mein Stoff, und fühlt er sich kalt an?'),
  'Wann leuchtet die Lampe im Stromkreis?': SciNote(
      'leuchtet',
      'Die Lampe leuchtet nur, wenn Strom durch sie hindurchfließt.',
      'Bei welchen Karten fehlt etwas oder ist etwas leer?',
      'Der Strom muss von der Batterie zur Lampe und wieder zurück kommen. Wie muss sein Weg dafür sein?',
      'Fahr den Weg mit dem Finger nach: Kommst du ohne Lücke wieder zur Batterie?'),
  'Was macht ein Schalter?': SciNote(
      'Schalter',
      'Schalter gibt es an der Wand, an der Taschenlampe und an vielen Geräten.',
      'Welche Karte hat mit Strom zu tun?',
      'Mit dem Schalter machst du das Licht an und aus. Im Inneren berühren sich dabei zwei Metallteile, oder sie trennen sich.',
      'Frag dich: Passt meine Karte zum Lichtschalter in deinem Zimmer?'),

  // ─── Diagramme lesen (Schlüssel: die eigentliche Frage) ────────────
  'In welchem Monat kannst du deinen Drachen öfter steigen lassen?': SciNote(
      'starkem Wind',
      'Ein Drachen steigt nur, wenn kräftiger Wind weht. Jedes Kästchen ist ein Tag mit starkem Wind.',
      'Was sagt jede Karte über die zwei Zeilen im Diagramm?',
      'Zähl die Kästchen in jeder Zeile. Die längere Zeile hat mehr Windtage. Welcher Monat steht davor?',
      'Zähl beide Zeilen noch einmal mit dem Finger. Welche Zahl ist größer?'),
  'In welchem Monat sind Wege und Pfützen öfter vereist?': SciNote(
      'Frost',
      'Bei Frost gefriert Wasser. Jedes Kästchen im Diagramm ist ein Tag mit Frost.',
      'Was sagt jede Karte über die zwei Monate?',
      'Vereist sind Wege nur an Frosttagen. Zähl die Kästchen beider Monate. Wo sind es mehr?',
      'Zähl beide Zeilen noch einmal. Bei welchem Monat ist die Reihe länger?'),
  'Was zeigt dieser Versuch?': SciNote(
      'Zentimeter',
      'Jedes Kästchen ist ein Zentimeter Höhe. Je länger die Zeile, desto höher ist die Kresse gewachsen.',
      'Welche Karte passt zu den zwei Zeilen im Diagramm?',
      'Vergleich die zwei Zeilen: Welche Kresse ist höher? Was war bei ihr anders als bei der kleineren?',
      'Frag dich: Passt meine Karte zu den Kästchen, die ich gezählt habe?'),
  'Ein Säulendiagramm zeigt den Niederschlag eines Jahres. Im Juli ist die Säule am höchsten. Was bedeutet das?':
      SciNote(
          'Niederschlag',
          'Niederschlag ist alles Wasser, das vom Himmel fällt. Je höher die Säule, desto mehr ist gefallen.',
          'Welche Karte hat mit Niederschlag zu tun?',
          'Lies noch einmal, was das Diagramm misst. Eine hohe Säule heißt: viel davon. Was fiel im Juli also besonders viel?',
          'Frag dich: Hat meine Karte mit dem zu tun, was das Diagramm misst?'),
  'Warum sehen wir im Dezember keine Igel?': SciNote(
      'Igel',
      'Igel fressen Käfer, Würmer und Schnecken. Im Dezember ist es kalt, und sie finden nichts davon.',
      'Was kann ein Igel überhaupt?',
      'Im Herbst frisst sich der Igel dick. Dann verkriecht er sich in einem Laubhaufen und kommt erst im Frühling wieder heraus.',
      'Frag dich: Erklärt meine Karte, wo die Igel im Dezember sind?'),
  'Welcher Schulweg ist bei uns am häufigsten und schont die Luft?': SciNote(
      'am häufigsten',
      '„Am häufigsten“ heißt: Das machen die meisten Kinder. Im Diagramm ist das die längste Zeile.',
      'Welche Karten stehen gar nicht im Diagramm?',
      'Such die längste Zeile im Diagramm. Prüf dann die zweite Bedingung: Kommen bei diesem Schulweg Abgase aus einem Auspuff?',
      'Frag dich: Hat mein Schulweg die meisten Kästchen und keinen Motor?'),
  'Warum ist es im Juni so viel länger hell?': SciNote(
      'Tageslicht',
      'Tageslicht ist die Zeit, in der die Sonne am Himmel steht. Jedes Kästchen ist eine Stunde davon.',
      'Welche Karte passt zu dem, was du im Diagramm siehst?',
      'Im Juni geht die Sonne sehr früh auf und sehr spät unter. In welcher Jahreszeit liegt der Juni?',
      'Frag dich: Erklärt meine Karte, warum du im Juni abends noch draußen spielen kannst?'),
  'Ein Diagramm zeigt die Temperatur an einem Sommertag: um 6 Uhr 14 Grad, um 15 Uhr 28 Grad, um 22 Uhr 19 Grad. Warum ist es am Nachmittag am wärmsten?':
      SciNote(
          'am Nachmittag',
          'Am Nachmittag, um 15 Uhr, zeigt das Diagramm 28 Grad. Das ist der höchste Wert des Tages.',
          'Welche Karte passt zu einem sonnigen Tag?',
          'Seit 6 Uhr scheint die Sonne. Ein Stein in der Sonne wird auch nicht sofort heiß, sondern Stunde um Stunde wärmer.',
          'Frag dich: Erklärt meine Karte, woher die Wärme kommt und warum es dauert?'),
  'In beiden Klassen fahren 8 Kinder mit dem Rad. Worüber sollte die 4b sprechen?':
      SciNote(
          'Fahrradhelm',
          'Jedes Kästchen ist ein Kind mit Fahrradhelm. In beiden Klassen fahren aber gleich viele Kinder Rad.',
          'Welche Karte macht das Radfahren sicherer?',
          'Zähl die Kästchen der 4b und vergleich sie mit den 8 Kindern, die Rad fahren. Wie viele fahren ohne Schutz?',
          'Frag dich: Würden nach meinem Thema mehr Kinder der 4b geschützt fahren?'),
  'Eine Wettertabelle zeigt für Freitag ❄️ und minus 3 Grad. Was ziehst du am Freitag an?':
      SciNote(
          'minus 3 Grad',
          '„Minus 3 Grad“ liegt unter null. Dann gefriert Wasser, und das Zeichen ❄️ steht für Schnee.',
          'Für welches Wetter ist jede Kleidung gedacht?',
          'Bei Frost frieren zuerst Ohren und Finger. Was brauchst du also zusätzlich zu einer dicken Jacke?',
          'Stell dich in Gedanken bei Schneefall an die Bushaltestelle. Ist dir mit deiner Karte warm?'),
  'Wann musst du am Zebrastreifen besonders aufmerksam sein?': SciNote(
      '10 Autos',
      'Jedes Kästchen steht für 10 Autos vor der Schule. Viele Kästchen heißen: viel Verkehr.',
      'Welche Karten stehen als Zeile im Diagramm?',
      'Zähl die Kästchen beider Zeilen. Je mehr Autos fahren, desto mehr musst du aufpassen. Wann sind es mehr?',
      'Frag dich: Ist das die Zeit, zu der alle Kinder in die Schule kommen?'),
  'Wie sparst du laut Diagramm Wasser?': SciNote(
      '10 Liter Wasser',
      'Jedes Kästchen steht für 10 Liter Wasser. Eine lange Zeile bedeutet: viel Wasser verbraucht.',
      'Bei welcher Karte fließt am wenigsten Wasser?',
      'Zähl die Kästchen bei „Duschen“ und bei „Baden“. Wo sind es weniger? Das ist die sparsamere Wahl.',
      'Frag dich: Wähle ich mit meiner Karte die kürzere Zeile im Diagramm?'),
  'Wohin bringt die Klasse den größten Teil ihres Mülls?': SciNote(
      'größten Teil',
      'Der größte Teil ist die Sorte mit den meisten Müllsäcken, also die längste Zeile.',
      'Welche Müllsorte gehört in jede Tonne?',
      'Such die längste Zeile im Diagramm und lies, welche Sorte davor steht. In welche Tonne gehört genau diese Sorte?',
      'Frag dich: Passt meine Tonne zu Heften, Zeitungen und Schachteln?'),
  'Warum gibt es im Sommer mehr Gewitter?': SciNote(
      'Gewitter',
      'Ein Gewitter braucht hohe, dunkle Wolkentürme. Jedes Kästchen ist ein Tag mit Gewitter.',
      'Welche Karte passt zu einem schwülen Sommertag?',
      'An heißen Tagen verdunstet viel Wasser. Die Luft fühlt sich schwül an. Was macht warme Luft: Sinkt sie, oder steigt sie?',
      'Denk an einen Heißluftballon: Was passiert mit warmer Luft?'),
  'Warum kommen im Winter mehr Vögel zum Futterhaus?': SciNote(
      'Futterhaus',
      'Im Futterhaus liegen Körner und Meisenknödel. Jedes Kästchen steht für 5 Vögel.',
      'Welche Karte stimmt für echte Vögel?',
      'Im Winter liegt Schnee auf Wiesen und Feldern. Insekten sind verschwunden, und Samen sind zugedeckt. Was heißt das für hungrige Vögel?',
      'Frag dich: Erklärt meine Karte, warum im Mai fast kein Vogel kommt?'),
  'Was ist im Dezember am Schulweg besonders wichtig?': SciNote(
      'dunkel',
      'Jedes Kästchen ist ein Schultag, an dem es am Schulweg noch dunkel ist. Im Dezember sind das viele.',
      'Bei welcher Karte sehen dich die Autofahrer?',
      'Im Dunkeln erkennen Autofahrer nur, was im Scheinwerferlicht aufblitzt. Was hilft dir also?',
      'Frag dich: Sieht mich ein Autofahrer mit meiner Karte schon von Weitem?'),
};
