# Herkunftsnachweis Audio „Rechnen visuell erklärt“ (Lumo B, 01.12.2026)

| Feld | Wert |
| --- | --- |
| Werkzeug | Piper `piper-tts` 1.8.0 (Python, offline, nur Bauwerkzeug auf der Box unter `/tmp/lumo-b/piper`, NICHT in Repo/APK) |
| Kodierung | FFmpeg 7.1.5 (Debian 13), AAC-LC mono 22,05 kHz 40 kbit/s, `.m4a`, Metadaten entfernt |
| Modell | `de_DE-thorsten-medium.onnx` (SHA-256 `fd270eb3d1ebf91d763f8a0f949b1b1bebdfefaea18c3aaf8577dd34536e064f`), nicht im Repo |
| Quelle | https://huggingface.co/rhasspy/piper-voices/tree/main/de/de_DE/thorsten/medium (MODEL_CARD: Dataset Thorsten-Voice, Lizenz CC0; Feinabstimmung von rdh, CC0) |
| Lizenz der Aufnahmen | CC0 (Stimme/Datensatz), lokal synthetisiert, maschinell erzeugt |
| Datum | 01.12.2026, ca. 15:40 Wien |
| Einstellungen | `length_scale=1.15` (etwas langsamer); Aussprache: ` + `→plus, ` − `→minus, ` · `→mal, ` : `→durch, ` = `→ist (nur gesprochene Form, Text unverändert) |
| Texte | unverändert aus A's `lib/domain/tutoring/erklaer_beispiele.dart` (PR #599 @02eb5473) |
| Verwendungsort | `assets/audio/voice/erklaer/`, Zuordnung in `lib/features/tutoring/rechnen_visuell/lumo_erklaer_aufnahmen.dart`, abgespielt über `LumoErklaerStimmeAssets` im `LumoRechenwegPlayer` |

Hinweis: Wenn A die Sprechtexte ändert, müssen die Aufnahmen neu erzeugt werden; ohne Aufnahme fällt der Player auf Text-only zurück.

| Schlüssel | Datei | Bytes | SHA-256 | Text |
| --- | --- | ---: | --- | --- |
| `plus_8_7_zehner/einleitung` | `plus_8_7_zehner__einleitung.m4a` | 14856 | `9322ddb3bf10301a8e2b14828c2c2fa4ccd942d5008efa47509ee6067288c094` | Wir rechnen 8 + 7 über den Zehner. |
| `plus_8_7_zehner/start` | `plus_8_7_zehner__start.m4a` | 15264 | `0cdd08dc23f0df9216f1149f514c22cea8e77148da67295af3dfff35fc256881` | Im Zehnerfeld liegen 8 Plättchen. |
| `plus_8_7_zehner/luecke` | `plus_8_7_zehner__luecke.m4a` | 13143 | `aa1130750207c1b74e3db133d4f1b14ee691dbf5242b7850bc5edbd08a57d7ce` | Schau, ein paar Felder sind noch leer. |
| `plus_8_7_zehner/luecke/frage` | `plus_8_7_zehner__luecke__frage.m4a` | 13388 | `0c960062fc941c9cb0565f88537a5224a96d8d730a7212847a4f768d331f7414` | Wie viele fehlen noch bis 10? |
| `plus_8_7_zehner/luecke/hilfe` | `plus_8_7_zehner__luecke__hilfe.m4a` | 9058 | `543109e634a5f5b4849df4c60bdc7a34cfbccc649d91cc6eadb6560588b11f31` | Zähl die leeren Felder. |
| `plus_8_7_zehner/zerlegen` | `plus_8_7_zehner__zerlegen.m4a` | 14891 | `dd7ae463106e5bb5b7d454af932fd45faef554b81a7a28580826497e47c5035e` | Wir teilen die 7 in 2 und 5. |
| `plus_8_7_zehner/zerlegen/frage` | `plus_8_7_zehner__zerlegen__frage.m4a` | 14135 | `0a3059a8b5793908869468eeb7391e052e0201f126c3fa6b3a9f33c8fa2f5ede` | Die 7 sind 2 und wie viele noch? |
| `plus_8_7_zehner/zerlegen/hilfe` | `plus_8_7_zehner__zerlegen__hilfe.m4a` | 13575 | `cf31ca001425e42b424ec6b58d6c887d69692029e1165cc0ba89709248999b10` | Zähl von 2 weiter bis 7. |
| `plus_8_7_zehner/zehner` | `plus_8_7_zehner__zehner.m4a` | 21060 | `1d2adffd97a86f138daf6b56309ef19fd32b87ea73468e030c294ad08b54eecc` | 8 und 2 sind 10. Der Zehner ist voll! |
| `plus_8_7_zehner/zehner/frage` | `plus_8_7_zehner__zehner__frage.m4a` | 12831 | `3d2f9e970b16eee67a8ef8a4b6affe83b56c6b0bc4aa085cf1549bb77edae390` | Wie viel ist 8 + 2? |
| `plus_8_7_zehner/rest` | `plus_8_7_zehner__rest.m4a` | 14151 | `4f4e1ba43d8e3f0f2cb3bfa29a1a2d10717dabc6ed53142eb8f1db0464cc5177` | Jetzt kommen noch die 5 dazu. |
| `plus_8_7_zehner/rest/frage` | `plus_8_7_zehner__rest__frage.m4a` | 12259 | `38bd49cca196518582545376f0117a8294f3eb8ce4a4407d5c571b3eb315e8a5` | Wie viel ist 10 + 5? |
| `plus_8_7_zehner/rest/hilfe` | `plus_8_7_zehner__rest__hilfe.m4a` | 14850 | `fb70d71a4fb024082c867adee2620655c28129033fe426758612cc27cb3dcbd5` | Ein voller Zehner und 5 Einer. |
| `plus_8_7_zehner/ergebnis` | `plus_8_7_zehner__ergebnis.m4a` | 13439 | `d280335efdf3f73bce8d1f0800db01fca493e1c681b4e8e5bf4b7305c7bfac11` | Also ist 8 + 7 = 15. |
| `minus_15_7_zehner/einleitung` | `minus_15_7_zehner__einleitung.m4a` | 15188 | `89138778dccae419eaef975110be3e79d6f9b104459ec65a2bb1a14d6936f388` | Wir rechnen 15 − 7 über den Zehner. |
| `minus_15_7_zehner/start` | `minus_15_7_zehner__start.m4a` | 19064 | `f3166099e18f71f3fbf7f0938ed68604e71d2ab41c6857139158c3ab6939fd7e` | Es liegen 15 Plättchen: ein voller Zehner und 5. |
| `minus_15_7_zehner/zerlegen` | `minus_15_7_zehner__zerlegen.m4a` | 15108 | `2276f069be52d56899fdf7ded7f8f557e8ceb469bb43b340941bea0ca9782da6` | Wir teilen die 7 in 5 und 2. |
| `minus_15_7_zehner/zerlegen/frage` | `minus_15_7_zehner__zerlegen__frage.m4a` | 13712 | `454e4118a5e5ebd9fd9e379687bf63f5e9260d37ec3ac7a09cae2c4638b5bd55` | Die 7 sind 5 und wie viele noch? |
| `minus_15_7_zehner/zerlegen/hilfe` | `minus_15_7_zehner__zerlegen__hilfe.m4a` | 14914 | `e5501ca62f863b06858ef49e0d07346e5ce7735db98f099d501971cb448f5d79` | Zähl von 5 weiter bis 7. |
| `minus_15_7_zehner/bisZehner` | `minus_15_7_zehner__bisZehner.m4a` | 20935 | `d673ca4d4222b057fe8fe049dd5d9e3690ae464f519da199459cc5784ea30cc9` | Zuerst nehmen wir 5 weg. Dann bleibt genau der Zehner. |
| `minus_15_7_zehner/bisZehner/frage` | `minus_15_7_zehner__bisZehner__frage.m4a` | 13499 | `90311e5ecfcb10901bf4d5119925461b68d2380abb34e8ba877a6ee79a7a0347` | Wie viel ist 15 − 5? |
| `minus_15_7_zehner/rest` | `minus_15_7_zehner__rest.m4a` | 12026 | `4cea2e36380344213af9df6e6edc93976bc715537f5ec95e7f51786e2ba76b47` | Jetzt nehmen wir noch die 2 weg. |
| `minus_15_7_zehner/rest/frage` | `minus_15_7_zehner__rest__frage.m4a` | 13379 | `7d83f0e9131d31c4fc1329d51a2ed7895064bf1917dea1791a369a86f508a0db` | Wie viel ist 10 − 2? |
| `minus_15_7_zehner/rest/hilfe` | `minus_15_7_zehner__rest__hilfe.m4a` | 14373 | `081d65874085d9dcc3a95155fdbd1ad200c36413dcec4fd41f989b6d6077a12d` | Geh von 10 aus 2 Schritte zurück. |
| `minus_15_7_zehner/ergebnis` | `minus_15_7_zehner__ergebnis.m4a` | 14545 | `38f5f8716ea481cd731b3e6946c46be07e34ed4357c3ce4561911a9aadaa6533` | Also ist 15 − 7 = 8. |
| `mal_4_6_verdoppeln/einleitung` | `mal_4_6_verdoppeln__einleitung.m4a` | 20446 | `23d01c27d46f8e28c4680b756b9edb6c2f2879ff7466ff170d3554755a10f934` | Wir rechnen 4 · 6 mit der Kernaufgabe 2 · 6. |
| `mal_4_6_verdoppeln/start` | `mal_4_6_verdoppeln__start.m4a` | 20506 | `6aa64663755ec3632a658a9ad7fd049c25f1a3699b60c9cc7222d1974703decc` | 4 · 6 heißt: 4 Reihen mit je 6 Punkten. |
| `mal_4_6_verdoppeln/kern` | `mal_4_6_verdoppeln__kern.m4a` | 19309 | `6c80d05f648c0156aea8346b53cd462fb281d3f37edfbccabe9ca76f9d6c88e9` | Die ersten 2 Reihen kennst du schon: 2 · 6. |
| `mal_4_6_verdoppeln/kern/frage` | `mal_4_6_verdoppeln__kern__frage.m4a` | 11244 | `630cf05355da2a0c179a9f3147f43db822914b7d1fd5865745e943f7b89b4a22` | Wie viel ist 2 · 6? |
| `mal_4_6_verdoppeln/kern/hilfe` | `mal_4_6_verdoppeln__kern__hilfe.m4a` | 20783 | `ee1936ce5fb7dd46ee1b245a6f1c22bcaa462e335d2ca9b2814bd36d6cb77735` | 2 · 6 ist das Doppelte von 6: 6 + 6. |
| `mal_4_6_verdoppeln/verdoppeln` | `mal_4_6_verdoppeln__verdoppeln.m4a` | 30833 | `7c9e8adf607b272c93870adb54accc4ba5f46f1057928a08a2b27350c4b3113a` | Unten kommen noch einmal 2 Reihen dazu. 4 Reihen sind das Doppelte von 2 Reihen. |
| `mal_4_6_verdoppeln/verdoppeln/frage` | `mal_4_6_verdoppeln__verdoppeln__frage.m4a` | 12835 | `4b4e5a5553d56f2e05bdd8994611b0124abeff3b75c343464efc873a75f0fa02` | Was ist das Doppelte von 12? |
| `mal_4_6_verdoppeln/verdoppeln/hilfe` | `mal_4_6_verdoppeln__verdoppeln__hilfe.m4a` | 25974 | `01d7f43698611cb50bf41948d945763c3fcb207e4d78e98f54563b8453ae6048` | Rechne 12 + 12: zuerst 10 + 10, dann 2 + 2. |
| `mal_4_6_verdoppeln/ergebnis` | `mal_4_6_verdoppeln__ergebnis.m4a` | 14981 | `5b119bd9d98bae419d98c788f02d0ef289ff964f8756da16d973662350be988a` | Also ist 4 · 6 = 24. |
| `mal_5_7_halbieren/einleitung` | `mal_5_7_halbieren__einleitung.m4a` | 19942 | `84db7d8b44e77bf7c17288ceedfb28bddf5652ab6b9f9b4fde06c90bbd951b86` | Wir rechnen 5 · 7 mit der Kernaufgabe 10 · 7. |
| `mal_5_7_halbieren/start` | `mal_5_7_halbieren__start.m4a` | 19665 | `feb0afce863754bd5c5e1ee3abcf366511c30d82442f3cb8a427339cfb9ee6b2` | 5 · 7 heißt: 5 Reihen mit je 7 Punkten. |
| `mal_5_7_halbieren/zehn` | `mal_5_7_halbieren__zehn.m4a` | 22716 | `6e5771bfa296a620a4763f2c1d97d858268fb74140d0844c64af886ea451f4db` | Stell dir 10 Reihen vor. 10 · 7 sind 7 Zehner. |
| `mal_5_7_halbieren/zehn/frage` | `mal_5_7_halbieren__zehn__frage.m4a` | 11454 | `89fa86b102d868f4614da0f66b5a2b87ecf54582937491785687c2e72473f40d` | Wie viel ist 10 · 7? |
| `mal_5_7_halbieren/zehn/hilfe` | `mal_5_7_halbieren__zehn__hilfe.m4a` | 11766 | `8b24d1b53aee8bdc9b660ebeef9451d355e4cb3659ccc1031514f505e03c7008` | Hänge an die 7 eine 0 an. |
| `mal_5_7_halbieren/haelfte` | `mal_5_7_halbieren__haelfte.m4a` | 16111 | `e5b62b89371472f649ee3859adec3e0867c18fe3b0c9ef9cebc89e93d7b804ae` | 5 Reihen sind die Hälfte von 10 Reihen. |
| `mal_5_7_halbieren/haelfte/frage` | `mal_5_7_halbieren__haelfte__frage.m4a` | 11156 | `efc08720e76eb8e97a4c81fe2089550c5aae511e7c3c180e61691da41e35e7e8` | Was ist die Hälfte von 70? |
| `mal_5_7_halbieren/haelfte/hilfe` | `mal_5_7_halbieren__haelfte__hilfe.m4a` | 35224 | `ee519ef408c5540cf7d3819f5302503cf8270811b6fd278902b9e5b559df10ce` | Die Hälfte von 60 ist 30, die Hälfte von 10 ist 5. Zusammen sind das 35. |
| `mal_5_7_halbieren/ergebnis` | `mal_5_7_halbieren__ergebnis.m4a` | 15991 | `9d41e1165ef590ccd1059d363f96abf08a47b3c230560bbc86421ba68bfffe4c` | Also ist 5 · 7 = 35. |
| `mal_8_9_zehnMinus/einleitung` | `mal_8_9_zehnMinus__einleitung.m4a` | 19643 | `dbebde12e6a507b5001757050858c60ae20a38d6d1d3373e1df5b837ffab816c` | Wir rechnen 8 · 9 mit der Kernaufgabe 8 · 10. |
| `mal_8_9_zehnMinus/start` | `mal_8_9_zehnMinus__start.m4a` | 19139 | `572c9f70aaf3506c1e9517d6d6aaebe39c20af1ccb7cc6fa9a17734266fd5b64` | 8 · 9 heißt: 8 Reihen mit je 9 Punkten. |
| `mal_8_9_zehnMinus/zehn` | `mal_8_9_zehnMinus__zehn.m4a` | 25290 | `ab8d3f42717cf80fe9f482964001797a1c0c604b65a0c0955e1d35206bb8d4fd` | Stell dir vor, jede Reihe hat 10 Punkte. Das ist 8 · 10. |
| `mal_8_9_zehnMinus/zehn/frage` | `mal_8_9_zehnMinus__zehn__frage.m4a` | 12094 | `236fa7a06ae6a1f9b44cc498ada3e948e609a8c66ceebadba0c53b210588e9c4` | Wie viel ist 8 · 10? |
| `mal_8_9_zehnMinus/zehn/hilfe` | `mal_8_9_zehnMinus__zehn__hilfe.m4a` | 15084 | `a0da1127a913ea3ce6dbe56fa375118e5555bf497657424118b86d1acd37c127` | 8 · 10 sind 8 Zehner. |
| `mal_8_9_zehnMinus/zuviel` | `mal_8_9_zehnMinus__zuviel.m4a` | 30088 | `ea9f06dae3794598385bc82c811355df144328e202615cdf60de2148c9e33f7f` | Jede Reihe hat aber nur 9 Punkte, also einen zu viel. Wir schauen alle 8 Reihen an. |
| `mal_8_9_zehnMinus/zuviel/frage` | `mal_8_9_zehnMinus__zuviel__frage.m4a` | 11749 | `6bb676db2f377ff01ef176aebd6769fca53df772a774a9578ef5d3bd49bc3d29` | Wie viele Punkte sind zu viel? |
| `mal_8_9_zehnMinus/zuviel/hilfe` | `mal_8_9_zehnMinus__zuviel__hilfe.m4a` | 15223 | `71ef690fb9a47da9305aa9f56cc1760d9dab1bc53fe0df25578595727da6e1e2` | In jeder Reihe einer: zähl die Reihen. |
| `mal_8_9_zehnMinus/weg` | `mal_8_9_zehnMinus__weg.m4a` | 11395 | `0864a654318f0da2310e0fc544c0115e983a9363908a5136828bfbdcebe8b4a5` | Wir nehmen die 8 Punkte weg. |
| `mal_8_9_zehnMinus/weg/frage` | `mal_8_9_zehnMinus__weg__frage.m4a` | 13101 | `3b10e1193c6421df1a477f653035c208747896710268a1eef668bc75c31dda08` | Wie viel ist 80 − 8? |
| `mal_8_9_zehnMinus/weg/hilfe` | `mal_8_9_zehnMinus__weg__hilfe.m4a` | 15645 | `9444995743fa7415a8994f5c0543f34e05e523fe010a5e2cf8005a3df1220b78` | Geh von 80 aus 8 Schritte zurück. |
| `mal_8_9_zehnMinus/ergebnis` | `mal_8_9_zehnMinus__ergebnis.m4a` | 15514 | `58e81678c4148318b7678e4a17aadb050d58f183ccabe6786fd3197d698b38fc` | Also ist 8 · 9 = 72. |
