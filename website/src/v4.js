/* ===== LUMO V4 – Erweiterungen (Stand 1. Dezember 2026) =====
   Neu: Fach-Didaktik mit interaktiven Aufgabenbeispielen, Lehrplanbezug AT/DE/CH,
   „Warum LUMO“, Barrierefreiheit, KI-Transparenz, ergänzte Rechtsangaben mit Platzhaltern.
   Keine Netzwerkzugriffe, keine Cookies, kein Speicher. */
(function(){
const A=k=>ASSET_MAP['assets/'+k]||('assets/'+k);
const B={ok:t=>`<span class="badge ok">● ${t||'In der Entwicklungsversion'}</span>`,dev:t=>`<span class="badge dev">◐ ${t||'In Entwicklung'}</span>`,plan:t=>`<span class="badge plan">○ ${t||'Geplant'}</span>`,law:t=>`<span class="badge law">§ ${t||'Juristisch prüfen'}</span>`};
const PH=t=>`<span class="ph">[${t}]</span>`;
const svg={
 cat:'<svg viewBox="0 0 48 48" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M10 20 8 6l10 7h12l10-7-2 14c2 3 3 6 3 9 0 9-8 14-17 14S7 38 7 29c0-3 1-6 3-9z"/><circle cx="18" cy="27" r="1.6" fill="currentColor"/><circle cx="30" cy="27" r="1.6" fill="currentColor"/><path d="m22 33 2 1.6 2-1.6M4 30l8 1m-8 5 8-2m32-4-8 1m8 5-8-2"/></svg>',
 sun:'<svg viewBox="0 0 48 48" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"><circle cx="24" cy="24" r="9"/><path d="M24 4v6m0 28v6M4 24h6m28 0h6M9.9 9.9l4.2 4.2m19.8 19.8 4.2 4.2m0-28.2-4.2 4.2M14.1 33.9l-4.2 4.2"/></svg>',
 apple:'<svg viewBox="0 0 48 48" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M24 14c-4-3-14-3-15 8-1 10 6 20 10 20 2 0 3-1 5-1s3 1 5 1c4 0 11-10 10-20-1-11-11-11-15-8z"/><path d="M24 14c0-4 1-7 4-9m-4 9c-2-3-5-4-8-4"/></svg>',
 tri:'<svg viewBox="0 0 40 40"><path d="M20 5 36 34H4z" fill="#ffce3b"/></svg>',
 circ:'<svg viewBox="0 0 40 40"><circle cx="20" cy="20" r="15" fill="#59dcff"/></svg>',
 sq:'<svg viewBox="0 0 40 40"><rect x="6" y="6" width="28" height="28" rx="5" fill="#a87bff"/></svg>'
};
const helper=t=>`<div class="d-help" aria-live="polite"><img src="${A('lumo-cheer.webp')}" alt=""><span>${t}</span></div>`;
const demoBox=(id,label,inner)=>`<div class="demo" data-demo="${id}" role="group" aria-label="Aufgabenbeispiel ${label}"><div class="d-top"><span class="d-label">Aufgabenbeispiel · ${label}</span><button type="button" class="btn blue small" data-restart>↻ Nochmal</button></div><div class="d-body">${inner}</div></div>`;

/* ---------- Fächer: Didaktik, Aufgabenbild, Nutzen, Lehrplanbezug, Status ---------- */
const subjectsV4=[
 {id:'mathe',t:'Mathematik',i:'calc',c:'#1080d9',status:B.ok()+B.dev('Einfliegende Aufgaben in Arbeit'),
  how:'Kinder lernen Mathematik, indem sie Mengen erst <strong>sehen und bewegen</strong>, dann <strong>beschreiben</strong> und erst danach <strong>symbolisch rechnen</strong> (vom Handeln über das Bild zum Zeichen). LUMO baut eine Aufgabe deshalb Schritt für Schritt auf: Plättchen fliegen ins Zehnerfeld, der Zehner wird sichtbar voll, erst dann erscheint die Gleichung.',
  task:['Zehnerübergang mit dem Zehnerfeld (8 + 7 → 10 + 5)','Zahlen zerlegen, Mengen vergleichen, Stellenwerte bündeln','Rechenwege erklären statt nur Ergebnis tippen','Sachaufgaben aus dem Alltag (Geld, Uhr, Maße)'],
  kid:'Versteht, warum eine Rechnung stimmt, und kann den Weg erklären.',parent:'Sieht, welcher Schritt sicher sitzt und wo noch Hilfe nötig ist.',
  at:'Zahlen und Daten · Operationen · Größen · Ebene und Raum',de:'Zahl und Operation · Größen und Messen · Raum und Form · Muster/Strukturen · Daten und Zufall',ch:'Zahl und Variable · Form und Raum · Grössen, Funktionen, Daten und Zufall'},
 {id:'deutsch',t:'Deutsch · Lesen · Schreiben',i:'book',c:'#df7917',status:B.ok()+B.ok('Schreibtrainer & Journal'),
  how:'Lesen lernt man über <strong>Laute, Silben und Wörter</strong>. LUMO zerlegt Wörter in Silbenbögen, liest auf Wunsch vor, lässt Pausen und langsameres Tempo zu und führt vom Wort zum Satz und zur eigenen kleinen Geschichte. Rechtschreibung wird über <strong>Strategien</strong> (mitsprechen, ableiten, merken) geübt, nicht über bloßes Abschreiben.',
  task:['Silben klatschen und Wörter aus Silben bauen','Wort-, Silben- und Satzmodelle zum Antippen','Geschichte lesen und Ereignisse ordnen','Schreibtrainer und Journal für eigene Texte'],
  kid:'Liest flüssiger, traut sich eigene Sätze zu und erlebt Fehler als Hinweis.',parent:'Kann Vorlesen, Tempo und Pausen passend zum Kind einstellen.',
  at:'(Zu-)Hören und Sprechen · Lesen · Verfassen von Texten · (Recht-)Schreiben und Sprachbetrachtung',de:'Sprechen und Zuhören · Schreiben · Lesen · Texte und Medien · Sprache und Sprachgebrauch untersuchen',ch:'Hören · Lesen · Sprechen · Schreiben · Sprache(n) im Fokus · Literatur im Fokus'},
 {id:'englisch',t:'Englisch',i:'language',c:'#8246cb',status:B.ok(),
  how:'Eine Fremdsprache beginnt mit <strong>Hören und Verstehen</strong>. LUMO verbindet Bild, Klang und Wort, bevor Kinder selbst sprechen oder schreiben. In der 1. und 2. Schulstufe bleibt es spielerisch; ab der 3. Schulstufe kommen Lesen kurzer Texte und einfache Sätze dazu.',
  task:['Bild und Wort zuordnen („Where is the cat?“)','Alltagsthemen: Klasse, Familie, Farben, Essen','Kurze Dialoge nachspielen','Lerncheck ohne Notendruck'],
  kid:'Verbindet Wörter mit Bildern und Situationen und spricht angstfrei nach.',parent:'Sieht, welche Themen schon vertraut sind.',
  at:'Lebende Fremdsprache: Hören · Sprechen · Lesen · Schreiben (1./2. Schulstufe verbindliche Übung, ab 3. Pflichtgegenstand)',de:'Länderlehrpläne; Beginn je nach Bundesland (häufig ab Klasse 3)',ch:'Lehrplan 21: erste Fremdsprache ab 3. Klasse (je nach Kanton Englisch oder Französisch)'},
 {id:'sach',t:'Sachunterricht',i:'leaf',c:'#15a663',status:B.ok(),
  how:'Sachunterricht heißt <strong>beobachten, vermuten, prüfen, begründen</strong>. LUMO stellt Fragen aus der Lebenswelt („Wo lebt die Forelle?“), lässt Kinder zuordnen und erklärt danach, warum. So entsteht Wissen, das sich in größere Zusammenhänge einordnen lässt.',
  task:['Tiere und Lebensräume zuordnen','Jahreszeiten, Wetter, Körper, Verkehr','Orientierung: Karte, Weg, Himmelsrichtung','Ursache und Wirkung in kleinen Experimenten'],
  kid:'Lernt, Beobachtungen zu begründen statt nur Fakten zu merken.',parent:'Bekommt Anlässe für gemeinsame Gespräche und Ausflüge.',
  at:'Sechs Kompetenzbereiche: sozialwissenschaftlich, naturwissenschaftlich, geografisch, historisch, technisch, wirtschaftlich',de:'Länderlehrpläne; fachdidaktische Orientierung: Perspektivrahmen Sachunterricht (GDSU)',ch:'Natur, Mensch, Gesellschaft (NMG)'},
 {id:'logik',t:'Logik & Denken',i:'logic',c:'#a23bc7',status:B.ok('Erste Lernführungen')+B.plan('Ausbau'),
  how:'Muster erkennen ist eine Grundlage für Mathematik, Sprache und Informatik. LUMO zeigt Folgen, lässt das Kind die Regel finden und fragt danach: <strong>„Woran hast du es erkannt?“</strong> Fehler führen zu einem Hinweis, nicht zu einem roten X.',
  task:['Formen- und Zahlenfolgen fortsetzen','Vergleichen, sortieren, ordnen','Kleine Strategie- und Knobelaufgaben','Regeln in eigenen Worten erklären'],
  kid:'Übt geduldiges, planvolles Denken.',parent:'Sieht, wie das Kind Probleme angeht.',
  at:'Überfachlich (u. a. kritisches Denken) · Mathematik: Problemlösen',de:'Prozessbezogen: Probleme mathematisch lösen · Muster und Strukturen',ch:'Überfachliche Kompetenzen · Mathematik: Erforschen und Argumentieren'},
 {id:'kreativ',t:'Kreativ · Musik · Gestalten',i:'spark',c:'#127e9b',status:B.dev()+B.plan('Lehrplanbezug Musik/Kunst'),
  how:'Kreative Fächer werden <strong>nicht</strong> als Multiple-Choice-Test umgesetzt. LUMO bietet offene Aufgaben: eine Geschichte planen, ein Muster zeichnen, einen Rhythmus nachspielen. Bewertet wird nichts, gezeigt wird, was das Kind gestaltet hat.',
  task:['Geschichten planen, zeichnen und erzählen','Rhythmen nachspielen und verändern','Eigene Ideen im Kreativstudio','Brücken zu Deutsch (Erzählen) und Mathematik (Muster)'],
  kid:'Erlebt sich als Gestalterin oder Gestalter.',parent:'Sieht Ergebnisse, die zum Gespräch einladen.',
  at:'Kunst und Gestaltung · Musik · Technik und Design',de:'Kunst · Musik (Länderlehrpläne)',ch:'Gestalten · Musik'}
];

const demos={
 mathe:()=>demoBox('mathe','Zehnerübergang',`<div class="d-task">8 + 7 = ?</div><div class="frames"><div class="tenframe" data-f="a"></div><span class="eq">+</span><div class="tenframe" data-f="b"></div></div><div class="d-answer"></div>${helper('Schau zu: Acht Sterne liegen schon im Zehnerfeld.')}<div class="d-actions"><button type="button" class="btn small" data-next>Nächster Schritt</button></div>`),
 deutsch:()=>demoBox('deutsch','Silben bauen',`<div class="d-task">Baue das Wort: <span class="gold">Sonnenblume</span></div><div class="slots" data-slots aria-label="Dein Wort"></div><div class="syl" data-pool style="margin-top:12px"></div>${helper('Sprich das Wort langsam und klatsche mit. Welche Silbe kommt zuerst?')}`),
 englisch:()=>demoBox('englisch','Hören & Zuordnen',`<div class="d-task">Where is the <span class="gold">cat</span>?</div><div class="pics">${[['sun','sun'],['cat','cat'],['apple','apple']].map(([k,w],n)=>`<button type="button" class="pic fly" style="--d:${n*.12}s" data-w="${w}">${svg[k]}<span>${w}</span></button>`).join('')}</div>${helper('Tippe auf das passende Bild.')}`),
 sach:()=>demoBox('sach','Lebensräume',`<div class="d-task" data-q></div><div class="habitat"><div><h5>Wald</h5><div class="in" data-h="Wald"></div></div><div><h5>Bach</h5><div class="in" data-h="Bach"></div></div></div><div class="d-actions"><button type="button" class="chip" data-pick="Wald">Wald</button><button type="button" class="chip" data-pick="Bach">Bach</button></div>${helper('Überlege: Wo findet das Tier Nahrung und Schutz?')}`),
 logik:()=>demoBox('logik','Muster fortsetzen',`<div class="d-task">Was kommt als Nächstes?</div><div class="pattern">${['tri','circ','sq','tri','circ'].map((k,n)=>`<span class="shape fly" style="--d:${n*.12}s">${svg[k]}</span>`).join('')}<span class="q" data-q>?</span></div><div class="d-actions">${[['sq','Quadrat'],['tri','Dreieck'],['circ','Kreis']].map(([k,l])=>`<button type="button" class="chip" data-s="${k}" aria-label="${l}">${svg[k].replace('<svg','<svg width="26" height="26"')}</button>`).join('')}</div>${helper('Finde die Regel: Was wiederholt sich?')}`)
};

const subjectSection=s=>`<article class="subject-v4 reveal" id="fach-${s.id}" style="--accent:${s.c}"><div><div class="s-title">${icon(s.i)}<h3>${s.t}</h3></div><div class="badges">${s.status}</div><h4>So lernt dein Kind</h4><p>${s.how}</p><h4>So sehen die Aufgaben aus</h4><ul>${s.task.map(x=>`<li>${x}</li>`).join('')}</ul><div class="benefit"><div><b>Nutzen für das Kind</b><span>${s.kid}</span></div><div><b>Nutzen für Eltern</b><span>${s.parent}</span></div></div><h4>Lehrplanbezug</h4><div class="curr"><span><b>AT</b>${s.at}</span><span><b>DE</b>${s.de}</span><span><b>CH</b>${s.ch}</span></div></div><div>${demos[s.id]?demos[s.id]():`<div class="v4-card gold"><h3>${icon('spark')}Offene Aufgabe</h3><p>Kreativaufgaben haben kein „richtig“ oder „falsch“. Deshalb zeigen wir hier bewusst kein Quiz.</p><ul><li>Plane deine Geschichte in drei Bildern.</li><li>Zeichne, was als Nächstes passiert.</li><li>Erzähle sie LUMO.</li></ul></div>`}</div></article>`;

const learnFlow=()=>`<ol class="v4-steps"><li><strong>Ankommen</strong>LUMO stellt die Aufgabe in einer Szene vor, mit Bild und auf Wunsch vorgelesen.</li><li><strong>Sehen &amp; Handeln</strong>Die Aufgabe baut sich sichtbar auf: Teile fliegen ein, das Kind tippt, schiebt, ordnet.</li><li><strong>Verstehen</strong>Bei einem Fehler gibt es einen gezielten Hinweis zum nächsten Schritt statt eines roten X.</li><li><strong>Festigen</strong>Wiederholen, ein alternativer Lösungsweg oder eine kleine Variation, dann ein Stern als Etappenziel.</li></ol>`;

const fachIntro=()=>`<div class="v4-band reveal" id="faecher-paedagogik"><div class="v4-head"><p class="eyebrow">Pädagogik · Fach für Fach</p><h2>Wie LUMO jedes Fach <span class="cyan">erklärt</span></h2><p>Jedes Fach folgt demselben Lernweg: vom Sehen und Handeln über das Verstehen zum sicheren Können. Die Beispiele unten sind <strong>echte, bedienbare Mini-Aufgaben</strong> im Stil der App. Sie laufen nur hier auf der Seite und speichern nichts.</p></div>${learnFlow()}</div>${subjectsV4.map(subjectSection).join('')}<div class="note-box"><strong>Ehrlicher Stand:</strong> Die Fächer Mathematik, Deutsch (Lesen, Rechtschreibung, Schreiben), Englisch, Sachunterricht und Logik sind in der aktuellen Entwicklungsversion mit lokalen Lernführungen enthalten. Die Lernführungen orientieren sich am österreichischen Lehrplan. Eine vollständige Abdeckung eines Lehrplans wird nicht behauptet. Markierungen: ● in der Entwicklungsversion · ◐ in Entwicklung · ○ geplant. LUMO ist noch nicht veröffentlicht; maßgeblich ist der Funktionsumfang der freigegebenen Version.</div>`;

/* ---------- Seite: Warum LUMO ---------- */
const whyPoints=[
 ['Verstehen statt Durchklicken','target','Aufgaben bauen sich sichtbar auf (Zehnerfeld, Silbenbögen, Bild-Wort). Das Kind sieht den Lösungsweg, bevor es rechnet oder schreibt.',B.ok('Lernführungen')+B.dev('Einflug-Animationen')],
 ['Eine Welt statt einzelner Übungen','globe','Lernen, Lernabenteuer und Spiele hängen in einer Welt zusammen. Ein Beispiel ist das Lernabenteuer „Die Sternenkristalle“ für die 2. bis 4. Schulstufe.',B.dev()],
 ['Baby-LUMO als geduldiger Begleiter','heart','Vorlesen, Pause, Wiederholen und langsameres Tempo. Fehler führen zu einem Hinweis für den nächsten Schritt, nicht zur Bloßstellung.',B.ok()],
 ['Lokal statt Cloud','shield','Lernstände bleiben auf dem Gerät. Laut technischer Bestandsaufnahme: kein Konto, keine Werbung, keine In-App-Käufe, keine Analyse-SDKs. Die Online-KI ist ab Werk aus und nur über einen Eltern-Schalter aktivierbar.',B.ok('Entwicklungsstand')+B.law('Vor Release prüfen')],
 ['Österreich als Ausgangspunkt','school','Inhalte orientieren sich am Lehrplan der Volksschule 2023 und an österreichischer Sprache. Deutschland und die Schweiz werden als eigene Zuordnung ergänzt.',B.ok('AT-Orientierung')+B.plan('DE/CH-Zuordnung')],
 ['Sterne statt Noten, ohne Ranglisten','star','Sterne markieren Etappen. Es gibt keine öffentlichen Ranglisten und keinen Kaufzwang. Tests dienen der eigenen Standortbestimmung.',B.ok()],
 ['Kreativ heißt offen','spark','Kreativaufgaben werden nicht als Quiz bewertet. Kinder planen, gestalten und erzählen.',B.dev()],
 ['Für Familien gebaut','people','Kauf und Einstellungen sind für Erwachsene gedacht. Mikrofon, Kamera und Online-KI sind ab Werk aus.',B.ok('Entwicklungsstand')]
];
const categories=[
 ['Große Übungs- und Aufgaben-Apps','book','Sehr viele Übungen zu vielen Fächern und Klassenstufen, oft kostenlos oder Freemium, häufig auch in Schulen eingesetzt.','Kurze Abfrageaufgaben mit Richtig-falsch-Rückmeldung. Der Lösungsweg wird oft nur kurz erklärt.','Weniger Aufgaben, dafür sichtbar aufgebaute Lernwege mit Hinweisen zum nächsten Schritt.'],
 ['Sprachlern-Apps mit Tages-Serien','language','Starke Routinen durch tägliche Ziele, Serien und Wiederholung.','Motivation entsteht stark über Serien, Punkte und Vergleich.','Motivation entsteht über Geschichte, Neugier und Etappen-Sterne, ohne öffentliche Ranglisten.'],
 ['Abo-Lernplattformen mit Videos','video','Erklärvideos, adaptive Übungen und Lernstandsberichte, meist im Abo und mit Benutzerkonto.','Lernen läuft häufig über ein Konto und eine Online-Verbindung.','Lernstände bleiben lokal auf dem Gerät. Kein Konto für das Kind vorgesehen.'],
 ['Lernspiel-Apps mit Figuren','game','Hohe Motivation durch Figuren und Minispiele, oft für jüngere Kinder.','Das Spiel steht im Vordergrund, der Bezug zum Lehrplan ist oft locker.','Spiele und Lernen sind verbunden. Die Lernführungen orientieren sich am Lehrplan.'],
 ['KI-Hausaufgabenhelfer und Chatbots','spark','Schnelle Antworten auf fast jede Frage.','Oft kommt die fertige Antwort statt eines Lernwegs, meist cloudbasiert und eher für ältere Nutzer gedacht.','Schrittweise, vorbereitete Lernführungen. Die Online-KI ist optional, ab Werk aus und durch Eltern freizugeben.']
];
const pageWarum=()=>`<section class="section"><div class="v4-band"><div class="v4-hero"><div><p class="eyebrow">Warum LUMO</p><h1>Weil Verstehen mehr ist als <span class="gold">richtig tippen.</span></h1><p>Viele gute Lern-Apps setzen auf möglichst viele Übungen. LUMO setzt auf einen sichtbaren Lernweg in einer Welt, die Kinder gerne betreten. Hier zeigen wir sachlich, worin wir uns unterscheiden.</p><div class="hero-actions" style="margin-top:18px">${button('Fächer erklärt','lernen','','book')}${button('Lehrpläne','lehrplan','blue','school')}</div></div><img src="${A('lumo-tablet.webp')}" alt="LUMO mit Tablet"></div></div>
<div class="v4-head reveal"><p class="eyebrow">Was LUMO auszeichnet</p><h2>Acht Unterschiede, die man in der App sehen soll</h2></div><div class="v4-grid">${whyPoints.map(([t,i,d,b],n)=>`<article class="v4-card reveal" style="transition-delay:${(n%4)*.06}s"><h3>${icon(i)}${t}</h3><p>${d}</p><div class="badges">${b}</div></article>`).join('')}</div>
<div class="v4-band reveal"><div class="v4-head"><p class="eyebrow">Vergleich nach Kategorien</p><h2>Die derzeit führenden Lern-App-Typen und wie sich LUMO unterscheidet</h2><p>Wir nennen bewusst keine Produkte. Die Einordnung beruht auf einer Recherche öffentlich zugänglicher Store- und Ratgeberinformationen im Dezember 2026 und beschreibt typische Schwerpunkte. Einzelne Apps können davon abweichen, und viele davon sind hochwertig.</p></div><div class="cmp">${categories.map(([t,i,s,a,b])=>`<article class="v4-card them"><h3>${icon(i)}${t}</h3><p><strong>Stärke:</strong> ${s}</p><div class="vs"><div class="a"><b>Typischer Schwerpunkt</b>${a}</div><div class="b"><b>LUMO-Ansatz</b>${b}</div></div></article>`).join('')}</div></div>
<div class="v4-head reveal"><h2>Auf einen Blick</h2></div><div class="table-wrap reveal"><table class="v4-table stack"><thead><tr><th>Merkmal</th><th>Typisch bei vielen führenden Lern-Apps</th><th>LUMO</th><th>Stand</th></tr></thead><tbody>
<tr><td>Aufgabendarstellung</td><td>Statische Aufgabe, Antwort, Richtig-falsch-Rückmeldung</td><td>Aufgabe baut sich in Schritten auf, mit Hinweisen und einem alternativen Weg</td><td>${B.dev()}</td></tr>
<tr><td>Rahmen</td><td>Liste von Übungen oder Kursen</td><td>Zusammenhängende Lern- und Spielwelt mit Lernabenteuern</td><td>${B.dev()}</td></tr>
<tr><td>Begleitfigur</td><td>Maskottchen oder keine</td><td>Baby-LUMO mit Vorlesen, Pause, Wiederholen und Tempo</td><td>${B.ok()}</td></tr>
<tr><td>Daten</td><td>Häufig Konto und Cloud-Synchronisation</td><td>Lokal auf dem Gerät, kein Kinderkonto vorgesehen</td><td>${B.ok('Entwicklungsstand')}</td></tr>
<tr><td>KI</td><td>Teilweise generative KI im Mittelpunkt</td><td>Vorbereitete Lernführungen; Online-KI optional und ab Werk aus</td><td>${B.ok('Entwicklungsstand')}</td></tr>
<tr><td>Motivation</td><td>Serien, Punkte, teilweise Ranglisten</td><td>Etappen-Sterne, keine öffentlichen Ranglisten</td><td>${B.ok()}</td></tr>
<tr><td>Lehrplan</td><td>Oft breite Abdeckung, meist für Deutschland</td><td>Österreich als Ausgangspunkt, Deutschland und Schweiz in Vorbereitung</td><td>${B.ok('AT')}${B.plan('DE/CH')}</td></tr>
</tbody></table></div><p class="table-hint">Tabelle seitlich wischen, um alle Spalten zu sehen.</p>
<div class="note-box">Hinweis zur Fairness: Dieser Vergleich bezieht sich auf Kategorien und nicht auf ein bestimmtes Unternehmen. Wir behaupten keine Studien, Testsiege, Nutzerzahlen oder Auszeichnungen. Alle LUMO-Angaben beschreiben den Entwicklungsstand vom 1. Dezember 2026 und werden mit der freigegebenen Version bestätigt.</div>
${cta('Selbst ausprobieren','Die Aufgabenbeispiele auf der Lernseite sind bedienbar.','lernen','Aufgaben ansehen')}</section>`;

/* ---------- Seite: Lehrpläne ---------- */
const pageLehrplan=()=>`<section class="section"><div class="v4-band"><div class="v4-hero"><div><p class="eyebrow">Schulstoff &amp; Lehrpläne</p><h1>Ein Lernweg, <span class="cyan">drei Lehrpläne.</span></h1><p>LUMO orientiert sich am österreichischen Lehrplan der Volksschule. Damit Familien in Deutschland und der Schweiz ihr Kind ebenso gut begleiten können, ordnen wir die Inhalte zusätzlich den KMK-Bildungsstandards und dem Lehrplan 21 zu.</p><div class="badges" style="margin-top:14px">${B.ok('Österreich: Orientierung umgesetzt')}${B.plan('Deutschland: Zuordnung geplant')}${B.plan('Schweiz: Zuordnung geplant')}</div></div><img src="${A('lumo-cheer.webp')}" alt="LUMO jubelt"></div></div>
<div class="v4-head reveal"><p class="eyebrow">Klassenstufen übersetzen</p><h2>Welche Klasse ist welche?</h2><p>In der Schweiz werden die zwei Kindergartenjahre mitgezählt (HarmoS). Die 1. Klasse entspricht dort dem 3. Schuljahr.</p></div>
<div class="table-wrap reveal"><table class="v4-table stack"><thead><tr><th>Alter (ca.)</th><th>Österreich</th><th>Deutschland</th><th>Schweiz (Lehrplan 21)</th><th>LUMO</th></tr></thead><tbody>
<tr><td>6–7</td><td>1. Schulstufe Volksschule</td><td>1. Klasse Grundschule</td><td>1. Klasse · 3. HarmoS-Jahr · Zyklus 1</td><td>${B.ok('Klasse 1–4')}</td></tr>
<tr><td>7–8</td><td>2. Schulstufe</td><td>2. Klasse</td><td>2. Klasse · 4. HarmoS-Jahr · Zyklus 1</td><td>${B.ok()}</td></tr>
<tr><td>8–9</td><td>3. Schulstufe</td><td>3. Klasse</td><td>3. Klasse · 5. HarmoS-Jahr · Zyklus 2</td><td>${B.ok()}</td></tr>
<tr><td>9–10</td><td>4. Schulstufe</td><td>4. Klasse</td><td>4. Klasse · 6. HarmoS-Jahr · Zyklus 2</td><td>${B.ok()}</td></tr>
<tr><td>10–12</td><td>5./6. Schulstufe (Mittelschule, AHS-Unterstufe)</td><td>5./6. Klasse (meist weiterführende Schule, in Berlin und Brandenburg noch Grundschule)</td><td>5./6. Klasse · 7./8. HarmoS-Jahr · Zyklus 2</td><td>${B.plan('Ausbau geplant')}</td></tr>
</tbody></table></div><p class="table-hint">Tabelle seitlich wischen, um alle Spalten zu sehen.</p>
<div class="v4-head reveal" style="margin-top:26px"><p class="eyebrow">Fach für Fach</p><h2>So deckt LUMO die Lehrpläne ab</h2></div>
<div class="table-wrap reveal"><table class="v4-table stack"><thead><tr><th>Fach</th><th>Österreich · Lehrplan der Volksschule (2023)</th><th>Deutschland · KMK-Bildungsstandards Primarbereich (2022) / Länder</th><th>Schweiz · Lehrplan 21</th><th>LUMO heute</th></tr></thead><tbody>
${subjectsV4.map(s=>`<tr><td>${s.t}</td><td>${s.at}</td><td>${s.de}</td><td>${s.ch}</td><td>${s.status}</td></tr>`).join('')}
<tr><td>Bewegung und Sport</td><td>Pflichtgegenstand</td><td>Sport (Länder)</td><td>Bewegung und Sport</td><td>Nicht Teil der App (Bewegung gehört nach draußen)</td></tr>
</tbody></table></div><p class="table-hint">Tabelle seitlich wischen, um alle Spalten zu sehen.</p>
<div class="v4-grid" style="margin-top:20px">
<article class="v4-card reveal"><h3>${icon('school')}Wie wir zuordnen</h3><ul><li>Jede Lernführung erhält Schlagworte zu Fach, Schulstufe und Kompetenzbereich, zuerst für Österreich.</li><li>Die Zuordnung für Deutschland (KMK, Länderlehrpläne) und die Schweiz (Lehrplan 21) folgt als eigene Ebene ${B.plan()}.</li><li>Sprachvarianten sind vorgesehen ${B.plan()}, zum Beispiel „Jänner“ in Österreich und „ss“ statt „ß“ in der Schweiz.</li><li>Eine fachliche Durchsicht durch Lehrkräfte ist vorgesehen ${B.plan()}.</li></ul></article>
<article class="v4-card gold reveal"><h3>${icon('info')}Was wir nicht behaupten</h3><ul><li>Keine Schulbuch-Approbation und keine behördliche Anerkennung.</li><li>Keine vollständige Abdeckung eines Lehrplans.</li><li>Kein Ersatz für Unterricht, Lehrkräfte oder Förderdiagnostik.</li><li>In Deutschland regeln die 16 Länder die Lehrpläne; die KMK-Standards gelten nur für Deutsch und Mathematik bis Klasse 4.</li></ul></article>
<article class="v4-card purple reveal"><h3>${icon('book')}Quellen</h3><ul><li><a class="cyan" href="https://www.ris.bka.gv.at/GeltendeFassung.wxe?Abfrage=Bundesnormen&amp;Gesetzesnummer=10009275" rel="noopener noreferrer">RIS: Lehrplan der Volksschule, geltende Fassung</a> (Novelle BGBl. II Nr. 1/2023, seit 2023/24 schulstufenweise)</li><li><a class="cyan" href="https://www.kmk.org/fileadmin/veroeffentlichungen_beschluesse/2022/2022_06_23-Bista-Primarbereich-Mathe.pdf" rel="noopener noreferrer">KMK: Bildungsstandards Mathematik Primarbereich (2022)</a></li><li><a class="cyan" href="https://www.kmk.org/fileadmin/veroeffentlichungen_beschluesse/2022/2022_06_23-Bista-Primarbereich-Deutsch.pdf" rel="noopener noreferrer">KMK: Bildungsstandards Deutsch Primarbereich (2022)</a></li><li><a class="cyan" href="https://www.lehrplan21.ch/" rel="noopener noreferrer">Lehrplan 21 (D-EDK)</a></li></ul></article></div></section>`;

/* ---------- Seite: Barrierefreiheit ---------- */
const pageBarriere=()=>legalHead('Barrierefreiheit',`<p>Wir möchten, dass alle Familien LUMO nutzen können. Diese Website orientiert sich an den Erfolgskriterien der <strong>WCAG 2.1, Stufe AA</strong> (Maßstab der harmonisierten Norm EN 301 549).</p><h2>Was bereits umgesetzt ist</h2><ul><li>„Zum Inhalt springen“-Link, sichtbare Fokusrahmen und Bedienung per Tastatur</li><li>Reduzierte Bewegung: Bei aktivierter Systemeinstellung „Bewegung reduzieren“ laufen keine Einflug-Animationen.</li><li>Textalternativen für Bilder sowie Aufgabenbeispiele mit Beschriftungen und Live-Hinweisen für Screenreader</li><li>Große Tippflächen (mindestens 44 px) für Kinderhände und Handys</li><li>Keine Inhalte, die nur über Farbe unterscheidbar sind; Statusmarkierungen haben zusätzlich ein Symbol.</li></ul><h2>Bekannte Einschränkungen</h2><ul><li>Es gibt noch keine unabhängige Prüfung (Audit). Kontraste einzelner Bildhintergründe sind noch zu prüfen.</li><li>Der Werbetrailer hat noch keine Untertitel und keine Audiodeskription ${B.plan()}.</li></ul><h2>Rechtlicher Rahmen</h2><p>Das Barrierefreiheitsgesetz (BaFG) gilt seit 28. Juni 2025 unter anderem für Dienstleistungen im elektronischen Geschäftsverkehr. Kleinstunternehmen, die Dienstleistungen erbringen, sind nach § 6 BaFG ausgenommen. Ob diese Ausnahme auf LUMO zutrifft und ob App-Verkauf als Dienstleistung gilt, ist vor dem Verkaufsstart zu prüfen ${B.law()}. Unabhängig davon setzen wir Barrierefreiheit freiwillig um.</p><h2>Barriere melden</h2><p>Kontakt: ${PH('PFLICHT vor Veröffentlichung: E-Mail-Adresse für Barrierefreiheit')}. Marktüberwachung in Österreich: Sozialministeriumservice.</p>`);

/* ---------- Seite: KI-Transparenz ---------- */
const pageKI=()=>legalHead('KI-Transparenz &amp; Kinderschutz',`<p>Hier erklären wir verständlich, wo in LUMO künstliche Intelligenz vorkommt und wo nicht. Grundlage sind die Transparenzpflichten nach Art. 50 der EU-KI-Verordnung (Verordnung (EU) 2024/1689), die seit 2. August 2026 gelten.</p><h2>In der App (Entwicklungsstand)</h2><ul><li><strong>Baby-LUMO-Lernführungen</strong> sind vorbereitete Inhalte, also Erklärungen, Hinweise und Lösungswege, die vorab geschrieben und geprüft werden. Sie laufen lokal auf dem Gerät.</li><li><strong>Online-KI (optional):</strong> Sie ist ab Werk <strong>ausgeschaltet</strong> und nur über einen Eltern-Schalter aktivierbar. Ist sie aktiv, wird das im Gespräch klar als KI gekennzeichnet ${B.plan('Kennzeichnung in der App prüfen')}. KI-Antworten können Fehler enthalten und ersetzen keine Lehrkraft.</li><li>Keine Emotionserkennung, keine biometrische Auswertung, keine Werbung und kein Profiling von Kindern.</li></ul><h2>Auf dieser Website</h2><ul><li>Der Trailer ist eine Werbevisualisierung, die mit Unterstützung von KI-Werkzeugen erstellt wurde, und zeigt kein Live-Gameplay ${B.law('Kennzeichnung prüfen')}.</li><li>Illustrationen: Herkunft und Rechte sind im Lizenzinventar zu dokumentieren ${PH('Heinz: Welche Bilder wurden mit KI erstellt?')}.</li></ul><h2>Kinderdaten</h2><p>Bei Diensten, die sich direkt an Kinder richten und auf einer Einwilligung beruhen, braucht es in Österreich unter 14 Jahren die Zustimmung der Erziehungsberechtigten (Art. 8 DSGVO in Verbindung mit § 4 Abs. 4 DSG). LUMO ist so geplant, dass für das Lernen keine personenbezogenen Daten an LUMO übermittelt werden.</p><p class="minor-note">Dieser Text ist ein Entwurf und ersetzt keine Rechtsberatung ${B.law()}.</p>`);

/* ---------- Ergänzungen bestehender Rechtsseiten ---------- */
const impressumPlus=`<h2>Pflichtangaben – noch zu ergänzen</h2><div class="table-wrap"><table class="v4-table stack"><tbody>
<tr><td>E-Mail (Pflicht, § 5 ECG)</td><td>${PH('PFLICHT: offizielle E-Mail-Adresse')}</td></tr>
<tr><td>Telefon</td><td>${PH('empfohlen: Telefonnummer')}</td></tr>
<tr><td>Gewerbe / Berufsrecht</td><td>${PH('PFLICHT, falls Gewerbe: Gewerbewortlaut, Gewerbebehörde')} · Rechtsvorschriften: Gewerbeordnung, <a class="cyan" href="https://www.ris.bka.gv.at" rel="noopener noreferrer">www.ris.bka.gv.at</a></td></tr>
<tr><td>Kammer</td><td>${PH('falls zutreffend: z. B. Wirtschaftskammer Niederösterreich – bitte bestätigen')}</td></tr>
<tr><td>UID-Nummer</td><td>${PH('falls vorhanden: ATU…')}</td></tr>
<tr><td>Firmenbuch</td><td>${PH('falls eingetragen: FN und Firmenbuchgericht')}</td></tr>
<tr><td>Adresse</td><td>${PH('Bitte bestätigen: Die Website nennt „Leopoldsgasse 117“, eine interne Projektdatei „Leo-Porsch-Gasse 1/1/7“. Welche ist richtig?')}</td></tr>
</tbody></table></div>
<h2>Verbraucherstreitbeilegung</h2><p>${PH('PFLICHT vor Verkaufsstart (§ 19 AStG): Angabe, ob an einem Verfahren vor einer Verbraucherschlichtungsstelle teilgenommen wird')}. Hinweis: Die frühere EU-Plattform zur Online-Streitbeilegung wurde am 20. Juli 2025 eingestellt; ein Link darauf wird daher bewusst nicht angeführt.</p>
<h2>Urheberrecht und Bildnachweis</h2><p>Die Figur LUMO, Name, Logo, Texte, Illustrationen, Animationen und der Trailer sind urheberrechtlich geschützt (UrhG). Rechteinhaber nach Projektangaben: Heinz Ullmann. Eine Nutzung, auch für Pressezwecke, ist nur nach vorheriger Freigabe erlaubt. Verwendete Drittmaterialien (Schriften, Klänge, Werkzeuge, KI-generierte Elemente) werden im Lizenzinventar nachgewiesen ${PH('Lizenzinventar vor Veröffentlichung vervollständigen')}.</p>
<h2>Haftung für Links</h2><p>Für Inhalte verlinkter externer Seiten (z. B. RIS, KMK, Lehrplan 21) sind deren Betreiber verantwortlich.</p>
<p class="minor-note">Weitere Informationen: <a class="cyan" href="#barrierefreiheit">Barrierefreiheit</a> · <a class="cyan" href="#ki">KI-Transparenz</a></p>`;
const datenschutzPlus=`<h2>Kontakt zum Datenschutz</h2><p>${PH('PFLICHT: E-Mail-Adresse für Datenschutzanfragen')}. Ein Datenschutzbeauftragter ist nach derzeitiger Einschätzung nicht verpflichtend ${B.law()}.</p>
<h2>Hosting</h2><p>${PH('PFLICHT vor Veröffentlichung: Hosting-Anbieter, Serverstandort, Auftragsverarbeitungsvertrag, Speicherdauer der Server-Logdateien')}</p>
<h2>Trailer vom externen Medienhost</h2><p>Der Trailer wird erst nach deinem Klick von einem externen Content-Delivery-Netzwerk (Amazon CloudFront, im Auftrag des Videowerkzeugs) geladen. Dabei werden IP-Adresse und technische Browserdaten übertragen; eine Übermittlung in ein Drittland ist möglich ${B.law('Rechtsgrundlage und Drittlandtransfer prüfen')}. Empfehlung: Vor der Veröffentlichung den Film auf dem eigenen Hosting bereitstellen.</p>
<h2>Interaktive Aufgabenbeispiele</h2><p>Die Mini-Aufgaben auf dieser Website laufen vollständig im Browser. Sie speichern nichts, setzen keine Cookies und übertragen keine Daten.</p>
<h2>Lern-App</h2><p>Für die App gilt eine eigene Datenschutzerklärung. Nach dem technischen Entwicklungsstand bleiben Lernstände lokal auf dem Gerät. Die optionale Online-KI ist ab Werk aus. Mehr dazu unter <a class="cyan" href="#ki">KI-Transparenz</a>.</p>
<h2>Beschwerde</h2><p>Österreichische Datenschutzbehörde, Barichgasse 40–42, 1030 Wien, <a class="cyan" href="https://www.dsb.gv.at/" rel="noopener noreferrer">www.dsb.gv.at</a>.</p>`;
const insertBeforeStand=(html,add)=>{const k='<p class="minor-note">Stand:';const i=html.lastIndexOf(k);return i<0?html+add:html.slice(0,i)+add+html.slice(i)};
const oImp=pages.impressum,oDs=pages.datenschutz;
pages.impressum=()=>insertBeforeStand(oImp(),impressumPlus);
pages.datenschutz=()=>insertBeforeStand(oDs(),datenschutzPlus);

/* ---------- Start & Lernen erweitern ---------- */
const startBand=()=>`<div class="section"><div class="v4-band reveal"><div class="v4-hero"><div><p class="eyebrow">So lernt dein Kind mit LUMO</p><h2>Aufgaben, die sich <span class="gold">aufbauen</span>, statt plötzlich da zu sein</h2><p style="margin-top:10px">Teile fliegen ein, setzen sich zusammen und lassen sich antippen. So sieht das Kind den Lösungsweg, bevor es rechnet. Probier es gleich aus:</p><div class="hero-actions" style="margin-top:16px">${button('Warum LUMO?','warum','','star')}${button('Lehrpläne AT · DE · CH','lehrplan','blue','school')}</div></div><div>${demos.mathe()}</div></div><div style="margin-top:20px">${learnFlow()}</div></div></div>`;
const oStart=pages.start;pages.start=()=>{const h=oStart();const k='<div class="section"><div class="cinema-app">';const i=h.indexOf(k);return i<0?h+startBand():h.slice(0,i)+startBand()+h.slice(i)};
const oLern=pages.lernen;pages.lernen=()=>{const h=oLern();const k='<div class="section-title"><h2>3D-Lernwerkstatt';const i=h.indexOf(k);return i<0?h+`<div class="section">${fachIntro()}</div>`:h.slice(0,i)+fachIntro()+h.slice(i)};

Object.assign(pages,{warum:pageWarum,lehrplan:pageLehrplan,barrierefreiheit:pageBarriere,ki:pageKI});
Object.assign(titles,{warum:'Warum LUMO',lehrplan:'Schulstoff & Lehrpläne',barrierefreiheit:'Barrierefreiheit',ki:'KI-Transparenz'});
routes.splice(2,0,['lehrplan','Lehrpläne','school'],['warum','Warum LUMO','star']);
nav.innerHTML=routes.map(([id,n,k])=>`<a href="#${id}" data-route="${id}" class="${id==='kauf'?'buy':''}">${icon(k)}${n}</a>`).join('');

/* ---------- Interaktion der Aufgabenbeispiele ---------- */
const reduce=()=>matchMedia('(prefers-reduced-motion: reduce)').matches;
const say=(box,t)=>{const s=box.querySelector('.d-help span');if(s)s.innerHTML=t};
function initMathe(box){
 const fa=box.querySelector('[data-f="a"]'),fb=box.querySelector('[data-f="b"]'),ans=box.querySelector('.d-answer'),next=box.querySelector('[data-next]'),task=box.querySelector('.d-task');
 const fill=(el,g,b)=>{el.innerHTML=Array.from({length:10},(_,n)=>`<span class="cell">${n<g?`<span class="dot fly" style="--d:${n*.06}s"></span>`:n<g+b?`<span class="dot b fly" style="--d:${(n-g)*.08}s"></span>`:''}</span>`).join('')};
 let step=0;
 const run=()=>{
  if(step===0){fill(fa,8,0);fill(fb,0,0);ans.innerHTML='';task.textContent='8 + 7 = ?';next.hidden=false;say(box,'Schau zu: Acht Sterne liegen schon im Zehnerfeld.')}
  if(step===1){fill(fb,0,7);say(box,'Sieben kommen dazu. Wie viele fehlen noch bis zur vollen Zehn?')}
  if(step===2){fa.innerHTML=Array.from({length:10},(_,n)=>`<span class="cell">${n<8?'<span class="dot"></span>':`<span class="dot b fly" style="--d:${(n-8)*.15}s"></span>`}</span>`).join('');fill(fb,0,5);say(box,'Zwei Sterne füllen den Zehner. Fünf bleiben übrig.')}
  if(step===3){task.textContent='10 + 5 = ?';next.hidden=true;ans.innerHTML=`<div class="d-actions">${[14,15,16].map((v,n)=>`<button type="button" class="chip fly" style="--d:${n*.1}s" data-v="${v}">${v}</button>`).join('')}</div>`;say(box,'Jetzt du: Ein voller Zehner und noch fünf. Wie viele sind das?')}
 };
 next.onclick=()=>{step=Math.min(step+1,3);run()};
 ans.onclick=e=>{const b=e.target.closest('[data-v]');if(!b)return;if(b.dataset.v==='15'){b.classList.add('right');task.textContent='8 + 7 = 15 ✓';say(box,'Super! Du hast über den Zehner gerechnet: 8 + 2 = 10, dann + 5 = 15. ★')}else{b.classList.add('wrong');say(box,'Fast! Zähl zuerst den vollen Zehner, dann die fünf einzelnen Sterne.')}};
 box.querySelector('[data-restart]').onclick=()=>{step=0;run()};
 step=0;run();
 if(!reduce()){let t=setInterval(()=>{if(!document.body.contains(box)||step>=2){clearInterval(t);return}step++;run()},2200)}
}
function initDeutsch(box){
 const parts=['Son','nen','blu','me'],pool=box.querySelector('[data-pool]'),slots=box.querySelector('[data-slots]');
 const reset=()=>{let order=[2,0,3,1];slots.innerHTML='';pool.innerHTML=order.map((n,k)=>`<button type="button" class="chip fly" style="--d:${k*.1}s" data-i="${n}">${parts[n]}</button>`).join('');say(box,'Sprich das Wort langsam und klatsche mit. Welche Silbe kommt zuerst?')};
 pool.onclick=e=>{const b=e.target.closest('[data-i]');if(!b)return;const need=slots.children.length;if(+b.dataset.i===need){b.classList.remove('fly');slots.appendChild(b);if(need===3){say(box,'Son – nen – blu – me: vier Silben, vier Klatscher. Toll gelesen! ★')}else say(box,'Richtig! Und welche Silbe hörst du danach?')}else{b.classList.add('wrong');setTimeout(()=>b.classList.remove('wrong'),700);say(box,'Hör noch einmal hin: „'+parts.slice(0,need+1).join('')+'…“. Welche Silbe fehlt?')}};
 box.querySelector('[data-restart]').onclick=reset;reset();
}
function initEnglisch(box){
 box.onclick=e=>{const b=e.target.closest('[data-w]');if(!b)return;box.querySelectorAll('[data-w]').forEach(x=>x.classList.remove('right','wrong'));if(b.dataset.w==='cat'){b.classList.add('right');say(box,'Yes! That is the cat. ★ Sag es mit mir: „cat“.')}else{b.classList.add('wrong');say(box,'That is the '+b.dataset.w+'. Eine Katze hat Ohren und Schnurrhaare. Versuch es noch einmal!')}};
 box.querySelector('[data-restart]').onclick=e=>{e.stopPropagation();box.querySelectorAll('[data-w]').forEach(x=>x.classList.remove('right','wrong'));say(box,'Tippe auf das passende Bild.')};
}
function initSach(box){
 const list=[['die Forelle','Forelle','Bach','Die Forelle braucht kühles, fließendes Wasser.'],['das Eichhörnchen','Eichhörnchen','Wald','Das Eichhörnchen findet im Wald Nüsse und baut sein Nest (Kobel) in Bäumen.'],['der Wasserläufer','Wasserläufer','Bach','Der Wasserläufer läuft auf der Wasseroberfläche.'],['der Specht','Specht','Wald','Der Specht klopft Löcher in Baumstämme.']];
 let k=0;const q=box.querySelector('[data-q]');
 const show=()=>{if(k<list.length){q.innerHTML='Wo lebt <span class="gold">'+list[k][0]+'</span>?'}else{q.textContent='Alle Tiere sind zu Hause! ★';say(box,'Super sortiert! Wald und Bach bieten verschiedenen Tieren Nahrung und Schutz.')}};
 box.querySelectorAll('[data-pick]').forEach(b=>b.onclick=()=>{if(k>=list.length)return;const [,n,h,why]=list[k];if(b.dataset.pick===h){box.querySelector(`[data-h="${h}"]`).insertAdjacentHTML('beforeend',`<span class="chip right fly" style="font-size:.85rem;min-height:34px">${n}</span>`);say(box,'Richtig! '+why);k++;setTimeout(show,reduce()?0:500)}else{say(box,'Überleg noch einmal: Wo findet '+list[k][0]+' Nahrung und Schutz?')}});
 box.querySelector('[data-restart]').onclick=()=>{k=0;box.querySelectorAll('[data-h]').forEach(x=>x.innerHTML='');say(box,'Überlege: Wo findet das Tier Nahrung und Schutz?');show()};
 show();
}
function initLogik(box){
 const q=box.querySelector('[data-q]');
 box.querySelectorAll('[data-s]').forEach(b=>b.onclick=()=>{if(b.dataset.s==='sq'){q.innerHTML=svg.sq;q.style.borderStyle='solid';b.classList.add('right');say(box,'Genau! Dreieck, Kreis, Quadrat, dann beginnt es von vorn. Du hast die Regel gefunden. ★')}else{b.classList.add('wrong');setTimeout(()=>b.classList.remove('wrong'),700);say(box,'Schau auf den Anfang: Dreieck, Kreis, … Was kam danach?')}});
 box.querySelector('[data-restart]').onclick=()=>{q.textContent='?';q.style.borderStyle='dashed';box.querySelectorAll('[data-s]').forEach(x=>x.classList.remove('right','wrong'));say(box,'Finde die Regel: Was wiederholt sich?')};
}
const inits={mathe:initMathe,deutsch:initDeutsch,englisch:initEnglisch,sach:initSach,logik:initLogik};
let io=null;
function bindV4(){
 main.querySelectorAll('table.stack:not([data-l])').forEach(t=>{t.dataset.l='1';const h=[...t.querySelectorAll('thead th')].map(x=>x.textContent);t.querySelectorAll('tbody tr').forEach(r=>[...r.children].forEach((c,n)=>{if(h[n])c.dataset.label=h[n]}))});
 main.querySelectorAll('[data-demo]:not([data-bound])').forEach(b=>{b.dataset.bound='1';(inits[b.dataset.demo]||(()=>{}))(b)});
 const rv=main.querySelectorAll('.reveal:not(.in)');
 if(reduce()||!('IntersectionObserver' in window)){rv.forEach(x=>x.classList.add('in'));return}
 if(!io)io=new IntersectionObserver(es=>es.forEach(e=>{if(e.isIntersecting){e.target.classList.add('in');io.unobserve(e.target)}}),{rootMargin:'0px 0px -8% 0px'});
 rv.forEach(x=>io.observe(x));
}
new MutationObserver(bindV4).observe(main,{childList:true});
window.__lumoV4=bindV4;
})();
