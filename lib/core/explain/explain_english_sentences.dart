import 'explain_english_notes.dart';

/// Englische Sätze: Schlüssel ist der Satz wie im Wortschatz.
const englishSentences = <String, EnSentence>{
  // ─── Kennenlernen ──────────────────────────────────────────────────
  'How are you?': EnSentence(
      'Das wichtige Wort steht vorne: „How“. Es ist ein Fragewort und klingt ähnlich wie das deutsche „wie“.',
      '„you“ heißt „du“ oder „dir“. Diese Frage stellt man gleich nach dem Grüßen, wenn man einen Freund trifft.',
      'Das wichtige Wort ist „Wie“. Englische Fragen mit „wie“ beginnen mit einem Wort mit „H“.',
      'Die englische Frage ist ganz kurz. Ihr letztes Wort ist das englische Wort für „du“.'),
  'I am fine.': EnSentence(
      'Das wichtige Wort ist „fine“. Du sprichst es „fain“. Es beschreibt, wie sich jemand fühlt.',
      'So antwortet man auf „How are you?“, wenn alles in Ordnung ist und nichts wehtut.',
      'Das wichtige Wort ist „gut“. So antwortest du, wenn jemand wissen will, wie du dich fühlst.',
      'Der englische Satz beginnt mit „I“ für „ich“. Am Ende steht ein Wort mit „f“, das wie „fein“ klingt.'),
  "I'm fine.": EnSentence(
      'Das wichtige Wort ist „fine“. Du sprichst es „fain“. „I\'m“ ist die kurze Form von „I am“, also „ich bin“.',
      'So antwortet man, wenn ein Freund wissen will, wie man sich fühlt, und alles in Ordnung ist.',
      'Das wichtige Wort ist „gut“. So antwortest du einem Freund, der wissen will, wie du dich fühlst.',
      'Der englische Satz beginnt mit der kurzen Form von „I am“. Am Ende steht ein Wort, das wie „fein“ klingt.'),
  'My name is Lumo.': EnSentence(
      'Das wichtige Wort ist „name“. Man schreibt es wie im Deutschen, spricht es aber „näim“.',
      '„My“ heißt „mein“. Wörtlich steht da: Mein Name ist Lumo. Wie sagst du das kürzer, wenn du dich vorstellst?',
      'Das wichtige Wort ist „heiße“. Auf Englisch sagt man das anders: Man nennt seinen Namen mit „ist“.',
      'Der englische Satz beginnt mit dem Wort für „mein“. Danach folgt ein Wort, das man wie im Deutschen schreibt.'),
  'What is your name?': EnSentence(
      'Das wichtige Wort steht vorne: „What“. Es ist ein Fragewort. Mit ihm will jemand etwas wissen.',
      '„your name“ heißt „dein Name“. Wer das wissen will, möchte dich kennenlernen.',
      'Das wichtige Wort ist „heißt“. Im englischen Satz steht dafür das Wort „name“.',
      'Die englische Frage beginnt mit „What“. Am Ende steht ein Wort, das man wie im Deutschen schreibt.'),

  // ─── Bitten und danken ─────────────────────────────────────────────
  'Please help me.': EnSentence(
      'Das wichtige Wort ist „help“. Es klingt fast wie das deutsche Wort, das man in der Not ruft.',
      '„Please“ ist das Zauberwort für einen höflichen Wunsch. „me“ heißt „mir“ oder „mich“.',
      'Das wichtige Wort ist „hilf“. Das englische Wort dafür beginnt auch mit „h“ und klingt ähnlich.',
      'Der englische Satz beginnt mit dem Zauberwort mit „Pl“. Am Ende steht ein ganz kurzes Wort für „mir“.'),
  'Please say it again.': EnSentence(
      'Das wichtige Wort ist „again“. Du sprichst es „egän“. Es heißt: Etwas soll ein weiteres Mal passieren.',
      '„say“ klingt ähnlich wie das deutsche „sag“. Den Satz brauchst du, wenn du etwas nicht gehört hast.',
      'Das wichtige Wort ist „noch einmal“. Dafür gibt es im Englischen ein einziges Wort, das mit „a“ beginnt.',
      'Der englische Satz beginnt mit dem Zauberwort. Dann folgt ein Wort, das ähnlich klingt wie „sag“.'),
  'Please wait for me.': EnSentence(
      'Das wichtige Wort ist „wait“. Du sprichst es „wäit“. Es beginnt mit „w“ wie das deutsche Wort dafür.',
      'Das rufst du, wenn deine Freunde zu schnell vorausgehen. „for me“ heißt hier „auf mich“.',
      'Das wichtige Wort ist „warte“. Das englische Wort dafür beginnt auch mit „w“.',
      'Der englische Satz beginnt mit dem Zauberwort. Am Ende stehen die Wörter „for me“.'),
  'Thank you for your help.': EnSentence(
      'Das wichtige Wort ist „help“. Es klingt fast wie das deutsche Wort dafür und beginnt gleich.',
      '„Thank you“ sagst du, wenn du etwas bekommen hast. „for your“ heißt „für deine“.',
      'Das wichtige Wort ist „Danke“. Im Englischen sind das mehrere Wörter. Das erste beginnt mit „Th“.',
      'Der englische Satz endet auf ein Wort mit „h“, das fast wie „Hilfe“ klingt.'),
  'Could you explain it, please?': EnSentence(
      'Das wichtige Wort ist „explain“. Du sprichst es „ekspläin“. Das tut Lumo gerade für dich.',
      '„Could you“ ist eine sehr höfliche Frage. Am Ende steht noch das Zauberwort „please“.',
      'Das wichtige Wort ist „Könntest“. Sehr höfliche englische Fragen beginnen mit „Could“.',
      'Am Ende des englischen Satzes steht das Zauberwort, nach einem Beistrich. Davor steht ein Wort mit „ex“.'),
  'I need help.': EnSentence(
      'Das wichtige Wort ist „need“. Du sprichst es „nied“. Es heißt: Ohne das geht es nicht.',
      '„help“ beginnt wie das deutsche Wort, das man in der Not ruft. Den Satz sagst du, wenn du allein nicht weiterkommst.',
      'Das wichtige Wort ist „brauche“. Das englische Wort dafür beginnt mit „n“ und hat ein doppeltes „e“.',
      'Der englische Satz ist ganz kurz. Sein letztes Wort beginnt mit „h“ wie „Hilfe“.'),
  'May I borrow a pencil?': EnSentence(
      'Das wichtige Wort ist „pencil“. Du sprichst es „pensl“. Es ist eine Schulsache zum Schreiben.',
      '„May I“ ist eine höfliche Frage um Erlaubnis. „borrow“ klingt ähnlich wie „borgen“.',
      'Das wichtige Wort ist „Bleistift“. Das englische Wort dafür beginnt mit „pen“.',
      'Höfliche Fragen um Erlaubnis beginnen mit „May I“. Das Tunwort danach klingt ähnlich wie „borgen“.'),
  'Please open your book.': EnSentence(
      'Das wichtige Wort ist „open“. Es steht auch auf Schildern an Geschäftstüren, wenn du hinein darfst.',
      '„your book“ heißt „dein Buch“. Den Satz sagt die Lehrerin am Beginn der Stunde.',
      'Das wichtige Wort ist „öffne“. Das englische Wort dafür beginnt mit „o“ und steht oft auf Geschäftstüren.',
      'Der englische Satz beginnt mit dem Zauberwort. Am Ende steht das Wort mit „b“ und einem doppelten „o“.'),
  'Can I have some water?': EnSentence(
      'Das wichtige Wort ist „water“. Es klingt fast wie das deutsche Wort für das, was aus der Leitung fließt.',
      '„Can I have“ klingt fast wie auf Deutsch: So fragt man höflich um etwas. „some“ heißt: ein bisschen.',
      'Das wichtige Wort ist „Wasser“. Das englische Wort dafür beginnt auch mit „wa“.',
      'Die englische Frage beginnt mit „Can I“. Das klingt fast wie die ersten Wörter im deutschen Satz.'),
  'I would like a sandwich.': EnSentence(
      'Das wichtige Wort ist „sandwich“. Das sind Scheiben mit Käse, Wurst oder Gemüse dazwischen.',
      '„I would like“ ist die höfliche Art, sich etwas zu wünschen, zum Beispiel am Schulbuffet.',
      'Das wichtige Wort ist „hätte gerne“. Im Englischen sagt man dafür höflich „would like“.',
      'Für „belegtes Brot“ gibt es ein englisches Wort, das auch wir oft sagen. Es beginnt mit „s“.'),

  // ─── Miteinander lernen und spielen ────────────────────────────────
  'See you tomorrow.': EnSentence(
      'Das wichtige Wort ist „tomorrow“. Es meint den Tag, der nach einmal Schlafen da ist.',
      '„See you“ sagt man beim Abschied: Man wird einander wiedersehen. Wann genau, sagt das letzte Wort.',
      'Das wichtige Wort ist das letzte im Satz. Das englische Wort dafür ist lang und beginnt mit „to“.',
      'Beim Abschied sagen Engländer wörtlich „Sehe dich“. Der Satz beginnt also mit dem Wort für „sehen“.'),
  'I do not understand.': EnSentence(
      'Das wichtige Wort ist „not“. Es macht aus einem Satz das Gegenteil, wie das deutsche „nicht“.',
      '„understand“ hat zwei Teile: „under“ und „stand“. Auch das deutsche Wort dafür hat mit „stehen“ zu tun.',
      'Das wichtige Wort ist „nicht“. Das englische Wort dafür beginnt auch mit „n“ und ist ganz kurz.',
      'Das letzte englische Wort ist lang. Es beginnt mit dem englischen Wort für „unter“.'),
  'I cannot find my book.': EnSentence(
      'Das wichtige Wort ist „cannot“. Darin stecken „can“ und „not“: Etwas gelingt gerade nicht.',
      '„find“ steckt ganz im deutschen Wort dafür. „book“ kennst du von den Schulsachen: Es hat viele Seiten.',
      'Das wichtige Wort ist „Buch“. Das englische Wort dafür beginnt auch mit „b“ und endet auf „k“.',
      'Im englischen Satz stehen „kann“ und „nicht“ in einem einzigen Wort zusammen. Danach folgt gleich das Tunwort.'),
  'I have a different idea.': EnSentence(
      'Das wichtige Wort ist „idea“. Es klingt fast wie das deutsche Wort für einen guten Einfall.',
      '„different“ heißt: nicht dasselbe. Der Satz passt, wenn du etwas Neues vorschlagen willst.',
      'Das wichtige Wort ist „andere“. Das englische Wort dafür ist lang und beginnt mit „diff“.',
      'Der englische Satz beginnt mit „I have“. Am Ende steht ein Wort, das fast wie „Idee“ aussieht.'),
  'I agree with you.': EnSentence(
      'Das wichtige Wort ist „agree“. Du sprichst es „egrie“. Es heißt: derselben Meinung sein.',
      '„with you“ heißt „mit dir“. Den Satz sagst du, wenn du den Vorschlag eines anderen gut findest.',
      'Das wichtige Wort ist „stimme“. Zusammen mit „zu“ ist es im Englischen ein einziges Wort, das mit „a“ beginnt.',
      'Der englische Satz endet auf „with you“, also „mit dir“. Davor steht das Wort für „einverstanden sein“.'),
  'It is my turn.': EnSentence(
      'Das wichtige Wort ist „turn“. Hier meint es den Moment, in dem jemand beim Spiel drankommt.',
      '„my“ heißt „mein“. Wer sagt das also beim Würfeln: du selbst oder dein Mitspieler?',
      'Das wichtige Wort ist „Ich“. Im englischen Satz steckt es als „my“ in der Mitte.',
      'Der englische Satz beginnt mit „It is“. Am Ende steht ein kurzes Wort mit „t“, das auch „drehen“ heißt.'),
  'It is your turn.': EnSentence(
      'Das wichtige Wort ist „your“. Es heißt „dein“. Es geht also nicht um den, der spricht.',
      '„turn“ meint den Moment, in dem jemand beim Spiel drankommt. Wem gibst du mit diesem Satz den Würfel?',
      'Das wichtige Wort ist „Du“. Im englischen Satz steckt es als „your“ in der Mitte.',
      'Der englische Satz beginnt mit „It is“. Achte auf das Wort in der Mitte: Es beginnt mit „y“.'),
  "Let's check the answer.": EnSentence(
      'Das wichtige Wort ist „check“. Du kennst es vom „Check“ beim Arzt oder am Flughafen: genau nachschauen.',
      '„answer“ beginnt mit „an“ wie das deutsche Wort dafür. „Let\'s“ ist ein Vorschlag für alle gemeinsam.',
      'Das wichtige Wort ist „prüfen“. Das englische Wort dafür sagen wir auch im Deutschen: Es beginnt mit „ch“.',
      'Ein Vorschlag für alle beginnt auf Englisch mit „Let\'s“. Am Ende steht ein Wort, das mit „an“ beginnt.'),
  "Let's play.": EnSentence(
      'Das wichtige Wort ist „play“. Du kennst es von der „Playstation“ und vom „Playmobil“.',
      '„Let\'s“ ist ein Vorschlag für alle gemeinsam: Kommt, wir machen das jetzt!',
      'Das wichtige Wort ist „spielen“. Das englische Wort dafür steckt vorne in „Playmobil“.',
      'Ein Vorschlag für alle beginnt auf Englisch mit „Let\'s“. Dieser englische Satz ist besonders kurz.'),
  'May I join the game?': EnSentence(
      'Das wichtige Wort ist „game“. Du kennst es von „Game over“, wenn eine Runde am Bildschirm vorbei ist.',
      '„May I“ ist eine höfliche Frage um Erlaubnis. „join“ heißt: zu einer Gruppe dazukommen.',
      'Das wichtige Wort ist „Darf“. Höfliche englische Fragen um Erlaubnis beginnen mit „May I“.',
      'Am Ende des englischen Satzes steht das Wort, das du von „… over“ kennst.'),
  'We can work together.': EnSentence(
      'Das wichtige Wort ist „together“. Du sprichst es „tugether“. Es heißt: nicht allein, sondern gemeinsam.',
      '„We“ klingt wie „wir“. „work“ ist das, was man in der Schule oder im Beruf tut.',
      'Das wichtige Wort ist „Wir“. Das englische Wort dafür beginnt auch mit „W“ und ist ganz kurz.',
      'Im englischen Satz steht „work“ für die Arbeit. Das letzte Wort ist lang und beginnt mit „to“.'),

  // ─── Unterwegs ─────────────────────────────────────────────────────
  'Where is my bag?': EnSentence(
      'Das wichtige Wort steht vorne: „Where“. Es ist ein Fragewort und fragt nach einem Ort.',
      '„bag“ kennst du von den Schulsachen: Darin trägst du Hefte und Jause. „my“ heißt „meine“.',
      'Das wichtige Wort ist „Wo“. Das englische Fragewort für den Ort beginnt mit „Wh“.',
      'Am Ende des englischen Satzes steht ein kurzes Wort mit „b“ für das Ding, in dem du Hefte trägst.'),
  'Where is the bus stop?': EnSentence(
      'Der Satz beginnt mit dem Fragewort „Where“. Wer so beginnt, sucht einen Ort.',
      '„bus“ ist in beiden Sprachen gleich. „stop“ heißt anhalten. An welchem Ort hält der Bus an?',
      'Das wichtige Wort ist „Bushaltestelle“. Im Englischen sind das zwei kurze Wörter.',
      'Das Fragewort für den Ort beginnt mit „Wh“. Am Ende steht ein Wort, das du von roten Verkehrsschildern kennst.'),
  'How much does it cost?': EnSentence(
      'Das wichtige Wort ist „cost“. Es klingt fast wie das deutsche Wort, das du im Geschäft hörst.',
      '„How much“ fragt nach einer Menge. Die Frage stellst du an der Kassa, bevor du zahlst.',
      'Das wichtige Wort ist „kostet“. Das englische Wort dafür klingt fast gleich und beginnt mit „c“.',
      'Die englische Frage beginnt mit „How“ wie viele Fragen mit „wie“. Sie hat mehr Wörter als die deutsche.'),
  'Go straight ahead.': EnSentence(
      'Das wichtige Wort ist „Go“. Es klingt ähnlich wie das deutsche Wort für: einen Fuß vor den anderen setzen.',
      '„straight“ heißt gerade, wie eine Linie mit dem Lineal. Du sollst also nicht abbiegen.',
      'Das wichtige Wort ist „geradeaus“. Im Englischen sind das zwei Wörter. Das erste beginnt mit „str“.',
      'Der englische Satz beginnt mit einem ganz kurzen Wort mit „G“. Es klingt ähnlich wie das deutsche.'),
  'Turn left at the bridge.': EnSentence(
      'Das wichtige Wort ist „left“. Es beginnt mit „l“ wie die deutsche Richtung auf der Herzseite.',
      '„bridge“ beginnt mit „br“ wie das deutsche Wort: Sie führt über einen Fluss. „Turn“ heißt abbiegen.',
      'Das wichtige Wort ist „links“. Das englische Wort dafür beginnt auch mit „l“.',
      'Am Ende des englischen Satzes steht der Ort. „Brücke“ beginnt auf Englisch auch mit „br“.'),
  'Turn right at the school.': EnSentence(
      'Das wichtige Wort ist „right“. Es beginnt mit „r“ wie die deutsche Richtung. Die meisten schreiben mit dieser Hand.',
      '„school“ klingt fast wie das deutsche Wort für den Ort, an dem du lernst. „Turn“ heißt abbiegen.',
      'Das wichtige Wort ist „rechts“. Das englische Wort dafür beginnt auch mit „r“.',
      'Am Ende des englischen Satzes steht der Ort. „Schule“ schreibt man auf Englisch mit „sch“, gesprochen „sk“.'),

  // ─── Hunger, Durst und Wetter ──────────────────────────────────────
  'I am hungry.': EnSentence(
      'Das wichtige Wort ist „hungry“. Es klingt fast wie das deutsche Wort für das Gefühl bei leerem Magen.',
      '„I am“ heißt „ich bin“. Wörtlich sagt man auf Englisch also: Ich bin hungrig.',
      'Das wichtige Wort ist „Hunger“. Das englische Wort dafür beginnt gleich und endet auf „y“.',
      'Auf Englisch sagt man nicht „ich habe“, sondern „ich bin“. Der Satz beginnt also mit „I am“.'),
  'I am thirsty.': EnSentence(
      'Das wichtige Wort ist „thirsty“. Du sprichst es „thörsti“. Das Gefühl hast du nach dem Laufen an heißen Tagen.',
      '„I am“ heißt „ich bin“. Wer das sagt, möchte gleich ein Glas Wasser oder Saft.',
      'Das wichtige Wort ist „Durst“. Das englische Wort dafür beginnt mit „th“ und endet auf „y“.',
      'Auf Englisch sagt man hier „ich bin“ statt „ich habe“. Welche Karte beginnt mit „I am“ und hat ein Wort mit „th“?'),
  'It is raining.': EnSentence(
      'Das wichtige Wort ist „raining“. Vorne steckt „rain“. Es beginnt mit „r“ wie das deutsche Wort dafür.',
      '„It is“ heißt „es ist“. Bei diesem Wetter brauchst du Schirm und Gummistiefel.',
      'Das wichtige Wort ist „regnet“. Das englische Wort dafür beginnt auch mit „r“ und endet auf „ing“.',
      'Englische Wettersätze beginnen oft mit „It is“. Danach folgt das Wetterwort mit „r“.'),
  'It is snowing.': EnSentence(
      'Das wichtige Wort ist „snowing“. Vorne steckt „snow“, das du vom „Snowboard“ kennst.',
      '„It is“ heißt „es ist“. Bei diesem Wetter wird draußen alles weiß.',
      'Das wichtige Wort ist „schneit“. Das englische Wort dafür beginnt mit „sn“ und endet auf „ing“.',
      'Englische Wettersätze beginnen oft mit „It is“. Welches Wetterwort auf den Karten passt zu weißen Flocken?'),
  'The sun is shining.': EnSentence(
      'Das wichtige Wort ist „sun“. Es beginnt mit „s“ wie das deutsche Wort für den hellen Stern am Tag.',
      '„shining“ klingt vorne ähnlich wie das deutsche Tunwort für Lampen und Sterne. Bei diesem Wetter brauchst du eine Kappe.',
      'Das wichtige Wort ist „Sonne“. Das englische Wort dafür hat nur drei Buchstaben und beginnt mit „s“.',
      'Das letzte englische Wort beginnt mit „sh“, gesprochen „sch“, wie das deutsche Tunwort.'),
  'Take your umbrella.': EnSentence(
      'Das wichtige Wort ist „umbrella“. Du sprichst es „ambrella“. Es ist ein Ding für schlechtes Wetter.',
      '„Take“ kennst du von „Take-away“. „your“ heißt „deinen“. Welches Ding hält dich bei schlechtem Wetter trocken?',
      'Das wichtige Wort ist „Regenschirm“. Das englische Wort dafür ist lang und beginnt mit „um“.',
      'Der englische Satz beginnt mit „Take“, das du von „Take-away“ kennst. In der Mitte steht „your“ für „deinen“.'),
};
