let pendingTutorSubject = '';
const subjectsData = [
  {id:'mathe', title:'Mathematik', icon:'calc', color:'#a0caff', theme:'Rechnen mit dem Zehnerfeld', action:'Fülle den Zehner erst auf. Zähle dann, was von der zweiten Menge übrig bleibt.', talk:'Warum kannst du 8 + 7 auch als 10 + 5 schreiben?', next:'lernatelier', nextName:'Mit Zehnerfeldern weiterüben', tutor:'Mathematik'},
  {id:'deutsch', title:'Deutsch', icon:'book', color:'#ffce92', theme:'Wörter aus Silben bauen', action:'Sprich Sonnenblume langsam. Tippe die Silben in der Reihenfolge an, in der du sie hörst.', talk:'Hörst du das Wort „Sonne“ in Sonnenblume? Welche Silben hat es allein?', next:'lernatelier', nextName:'Silbenmodell öffnen', tutor:'Deutsch'},
  {id:'englisch', title:'Englisch', icon:'language', color:'#ccb9ff', theme:'Ein Wort, ein Bild', action:'Lies die englische Frage. Welches Bild passt zu dem gesuchten Wort?', talk:'Wie würdest du jemanden am Morgen begrüßen? Sage es erst auf Deutsch, dann auf Englisch.', next:'nachhilfe', nextName:'Englische Wörter üben', tutor:'Englisch'},
  {id:'sach', title:'Sachunterricht', icon:'leaf', color:'#9ee8bd', theme:'Lebensräume entdecken', action:'Überlege für jedes Tier, wo es Futter, Wasser und Schutz findet. Wähle den passenden Lebensraum.', talk:'Was würde einer Forelle fehlen, wenn der Bach austrocknet?', next:'wissenswelt', nextName:'Tiere im Katalog vergleichen', tutor:'Sachunterricht'},
  {id:'logik', title:'Logik', icon:'logic', color:'#eab7ff', theme:'Welche Form folgt?', action:'Suche die kleinste Gruppe, die sich wiederholt. Tippe auf die Form für die nächste Stelle.', talk:'Kannst du dieselbe Regel mit Klatschen, Stampfen und Schnipsen nachspielen?', next:'wissenslabor', nextName:'Ein zweites Muster entdecken', tutor:'Logik'},
  {id:'kreativ', title:'Kreativwerkstatt', icon:'spark', color:'#a1e4dc', theme:'Eine Geschichte aus drei Bildern', action:'Zeichne, wie LUMO einen Schlüssel findet. Zeichne dann eine Tür und dahinter etwas Überraschendes.', talk:'Wie verändert sich die Geschichte, wenn die Bilder in einer anderen Reihenfolge liegen?', next:'fach-deutsch', nextName:'Mit Wörtern weitererzählen'}
];
const workshops = [
  ['wissenswelt', 'Wissenswelt', 'Woran erkennst du eine Tanne? Finde Merkmale, vergleiche und löse die Frage.', 'portal-book.webp'],
  ['lernatelier', 'Lernatelier', 'Baue Zahlen, Wörter, Pflanzen und Formen Schritt für Schritt auf.', 'portal-cube.webp'],
  ['nachhilfe', 'Visueller Tutor', 'Nimm dir eine Aufgabe vor. LUMO gibt dir auf Wunsch einen Hinweis.', 'feat-ai.jpg'],
  ['kartgarage', 'Kart-Garage', 'Wähle zwei Karts und vergleiche Tempo, Bremsen und Handling.', 'kart.jpg']
];
const pageHead = (area, title, lead) => `<header class="family-head"><p class="family-label">${area}</p><h1>${title}</h1><p>${lead}</p></header>`;
const wrapPage = body => `<section class="family-page">${body}</section>`;
function cards(items) {
  return `<div class="explore-grid">${items.map(([id, title, desc, art]) => `<a class="explore-card" href="#${id}">
    <img src="assets/${art}" loading="lazy" decoding="async" alt=""><div><h3>${title}<span aria-hidden="true">↗</span></h3><p>${desc}</p></div></a>`).join('')}</div>`;
}
const compassLinks = () => `<nav class="compass-links" aria-label="Lernkompass">
  ${[['lernrhythmus','Lernzeit planen'],['nachhilfe','Tutor besuchen'],['anleitung','Anleitung lesen'],['feedback','Feedback vorbereiten']].map(([id,title]) => button(title,id,'blue')).join('')}</nav>`;
function subjectLinks() {
  return `<nav class="family-subjects" aria-label="Lernfächer">${subjectsData.map(s =>
    `<a href="#fach-${s.id}" style="--subject:${s.color}">${icon(s.icon)}${s.title}</a>`).join('')}</nav>`;
}
function subjectPage(s) {
  const tutorLink = s.tutor ? `<a class="btn" href="#nachhilfe" data-subject-tutor="${s.tutor}">Mit LUMO üben</a>` : '';
  return wrapPage(pageHead(s.title, s.theme, s.action) + `<div class="subject-work"><div>${subjectDemos[s.id] ? subjectDemos[s.id]() :
    '<div class="creative-task"><img src="assets/feat-creative.jpg" alt="Stifte und eine gezeichnete Landschaft"><h2>Hol dir Papier und drei Farben.</h2><p>Erzähle deine Idee in drei Bildern. Du kannst jemandem deine Geschichte zeigen oder eine eigene dazuerzählen.</p></div>'}</div>
    <aside class="talk-card"><p class="family-label">Gemeinsam überlegen</p><h2>${s.talk}</h2><div class="family-actions">${tutorLink}${s.next === 'nachhilfe' ? '' : button(s.nextName,s.next,'blue')}</div></aside></div>
    <h2>Weitere Fächer</h2>${subjectLinks()}`);
}
for (const s of subjectsData) {
  pages['fach-' + s.id] = () => subjectPage(s);
  titles['fach-' + s.id] = s.title;
}
document.addEventListener('click', event => {
  const trigger = event.target.closest('[data-subject-tutor]');
  if (trigger) pendingTutorSubject = trigger.dataset.subjectTutor;
});
function trailer() {
  return `<section class="family-film" aria-labelledby="film-title"><div class="film-frame">
    <video id="lumo-trailer" playsinline preload="none" poster="assets/trailer-poster.webp" aria-label="LUMO Vorschaufilm"></video></div>
    <div><p class="family-label">Film zur Lernwelt</p><h2 id="film-title">Ein Blick in LUMOs Welt</h2>
    <p>Der Vorschaufilm verbindet gestaltete LUMO-Szenen. Die Untertitel des neuen Schnitts lassen sich im Player einschalten.</p>
    <div class="family-actions"><button type="button" class="btn" data-film="vorschau">${icon('play')} Vorschaufilm starten</button>
    <button type="button" class="btn blue" data-film="original">Originaltrailer ansehen</button></div><p class="film-state" role="status"></p></div></section>`;
}
document.addEventListener('click', event => {
  const trigger = event.target.closest('[data-film]');
  if (!trigger) return;
  const player = document.querySelector('#lumo-trailer');
  const status = document.querySelector('.film-state');
  const primary = trigger.dataset.film === 'vorschau';
  player.pause();
  player.replaceChildren();
  const file = primary ? 'medien/lumo-vorschau.mp4' : 'medien/original.mp4';
  if (primary) {
    const track = document.createElement('track');
    Object.assign(track, {kind:'captions', label:'Deutsch', srclang:'de', default:true});
    track.src = location.protocol === 'file:' && localCaptions ? 'data:text/vtt;charset=utf-8,' + encodeURIComponent(localCaptions) : 'medien/lumo.vtt';
    player.append(track);
  }
  player.controls = true;
  player.onerror = () => { status.textContent = 'Dieser Film lässt sich hier nicht laden. Du kannst die andere Fassung wählen.'; };
  status.textContent = primary ? 'Vorschaufilm mit deutschen Untertiteln ausgewählt.' : 'Originaltrailer ausgewählt.';
  player.src = file;
  player.play().catch(() => {
    if (!player.error && player.getAttribute('src') === file) status.textContent = 'Film ausgewählt. Starte die Wiedergabe über den Videoplayer.';
  });
});
function home() {
  return `<section class="family-hero" style="--landscape:url('assets/cinematic-world.webp')">
    <div class="hero-words"><p class="family-label"><span class="preview-dot"></span>Interne Familienvorschau</p>
    <h1>Die Welt steckt<br>voller <em>Fragen.</em></h1><p>Geh mit LUMO auf Entdeckungstour. Rechne mit bunten Plättchen, erforsche Tiere und finde deinen eigenen Lösungsweg.</p>
    <div class="family-actions">${button('Wissenswelt entdecken','wissenswelt','','book')}${button('Fach auswählen','lernen','blue')}</div></div>
    <img class="family-fox" src="assets/lumo-cheer.webp" alt="LUMO, der Fuchs mit Fliegerbrille, winkt dir zu."></section>
    <div class="family-page home-below"><section><p class="family-label">Selbst ausprobieren</p><h2>Wo beginnt deine Entdeckung?</h2>${cards(workshops)}</section>
    <section><h2>Direkt zu deinem Fach</h2>${subjectLinks()}</section>${trailer()}
    <section><h2>Der Lernkompass für Familien</h2>${compassLinks()}</section></div>`;
}
function pricing() {
  return wrapPage(pageHead('Für Erwachsene · Interne Tarifplanung', 'Was für Familien geplant ist', 'Diese Preise sind ein Entwurf für die Android-App. Eine Buchung wird erst nach gesonderter Freigabe möglich.') +
    `<div class="price-grid"><article class="price-card"><p class="family-label">Zum Kennenlernen</p><h2>Gratis</h2><p class="amount">0 <span>€</span></p>
    <p>Drei Beispiel-Lernwege, beliebig oft wiederholbar.</p></article>
    <article class="price-card family-plan"><p class="family-label">Für denselben Haushalt</p><h2>Familie</h2>
    <div class="plan-row"><div><h3>Monatlich</h3><p class="amount">5,90 <span>€ / Monat</span></p></div>
    <p>Der Einführungsmonat kostet einmalig <strong>3,90 €</strong>. Ab dem zweiten Monat gelten 5,90 € je Monat.</p></div>
    <div class="plan-row"><div><h3>Jährlich</h3><p class="amount">59 <span>€ / Jahr</span></p></div>
    <p>Der Jahrespreis gilt ab Beginn. Die Einführungskondition gehört zum Monatstarif.</p></div></article></div>
    <div class="family-note"><h2>Gerät und Laufzeit</h2><p>Familiennutzung im selben Haushalt auf einem Android-Gerät. Der Monatstarif verlängert sich um einen Monat, der Jahrestarif um ein Jahr. Vor der jeweiligen Verlängerung ist die Kündigung zum Laufzeitende vorgesehen.</p></div>
    ${button('Zur Übersicht für Eltern','eltern','blue')}`);
}
function infoPage(area, title, intro, sections, links=[]) {
  return wrapPage(pageHead(area,title,intro) + `<div class="reading">${sections.map(([h,p]) => `<section><h2>${h}</h2><p>${p}</p></section>`).join('')}</div>
    <div class="family-actions">${links.map(([label,route]) => button(label,route,'blue')).join('')}</div>`);
}
const games = [
  ['kartgarage','LUMO Kart','Vergleiche zwölf Fahrzeuge anhand ihrer fünf Grundwerte.','kart.jpg'],
  ['fach-logik','Musterwerkstatt','Setze eine Formenreihe fort und überprüfe deine Vermutung.','cards.jpg'],
  ['wissenslabor','Wissenslabor','Experimentiere mit Wasser und erkenne Muster.','workshop.jpg']
];
Object.assign(pages,{
  start:home, kauf:pricing, checkout:pricing,
  lernen:() => wrapPage(pageHead('Lernen mit LUMO','Welches Fach interessiert dich?', 'Wähle eine Frage aus. Auf jeder Fachseite findest du eine Aufgabe und eine Idee zum Weiterdenken.') +
    `<div class="lesson-grid">${subjectsData.map(s=>`<a class="lesson" href="#fach-${s.id}" style="--subject:${s.color}"><span>${icon(s.icon)} ${s.title}</span><h2>${s.theme}</h2><p>${s.action}</p></a>`).join('')}</div>
    <h2>Experimente und Lernpfade</h2>${cards(workshops.slice(0,3))}${compassLinks()}`),
  spielen:() => wrapPage(pageHead('LUMO Spielwelt','Welches Kart passt zu dir?', 'Entdecke die Fahrzeugmodelle und Spielideen der Vorschau. Die Garage zeigt schematische Ansichten der Karts.') + cards(games)) + window.labKart(),
  welt:() => wrapPage(pageHead('LUMO World','Von der Insel zur Rennstrecke','Die Illustrationen zeigen Entwürfe der LUMO-Welt. Bei den Werkstätten kannst du direkt mitmachen.') +
    `<img class="world-art" src="assets/world.jpg" alt="Eine schwebende Insel mit einem Schloss und einem Luftschiff.">${cards(games)}`),
  eltern:() => wrapPage(pageHead('Für Familien','Zusammen üben', 'Lass dein Kind zuerst selbst versuchen. Frage danach, welchen Schritt es gewählt hat und was es noch einmal ausprobieren möchte.') +
    `<h2>Eure Werkzeuge</h2>${compassLinks()}<div class="family-note"><h2>Geplante Familientarife</h2><p>Für Erwachsene stehen Geräteumfang, Preise und Laufzeiten im Tarifentwurf.</p>${button('Tarifplanung ansehen','kauf','blue')}</div>`),
  produkt:() => infoPage('Über die App','LUMO Lernen','LUMO ist ein Lern- und Spieleprojekt für Android. Hier könnt ihr ausgewählte Ideen direkt im Browser ausprobieren.',[
    ['Ein Beispiel zum Anfassen','Im Lernatelier wandern zwei Plättchen vom zweiten ins erste Zehnerfeld. So wird aus 8 + 7 die Rechnung 10 + 5.'],
    ['Eigener Lernweg','Der Kompass erstellt aus euren Angaben einen Vorschlag für eine kurze Übungseinheit. Die Seite arbeitet ohne Konto.']], [['Fächer erkunden','lernen'],['Anleitung lesen','anleitung']]),
  funktionen:() => wrapPage(pageHead('Werkstätten','So funktioniert die Vorschau','Diese Bereiche könnt ihr hier im Browser bedienen.') + cards(workshops) + compassLinks()),
  ueber:() => infoPage('Über LUMO','Ein Fuchs begleitet die Lernwelt','Der orangefarbene Fuchs mit seiner Fliegerbrille führt durch die Übungen.',[
    ['Gestaltung und Entwicklung','Heinz Ullmann entwickelt das LUMO-Projekt. Die Lernwelt verbindet Fächer, Modelle und Spielideen.'],
    ['Mit der Familie ausprobieren','Welche Begriffe sind verständlich? Wo braucht ein Kind einen Hinweis? Rückmeldungen lassen sich auf dieser Website lokal vorbereiten.']], [['Feedback vorbereiten','feedback'],['Projektinformationen','pressroom']]),
  warum:() => infoPage('Lernidee','Wie kamst du darauf?', 'Ein gutes Gespräch beginnt oft bei einem Zwischenschritt. Drei Beispiele zeigen, wie ihr den Lösungsweg gemeinsam anschauen könnt.',[
    ['Sehen','Zähle die freien Plätze im Zehnerfeld. Wie viele von den sieben Plättchen passen noch hinein?'],
    ['Ausprobieren','Lege die Silben von Sonnenblume zusammen. Sprich das Wort laut und trenne es an den Stellen, die du hörst.'],
    ['Erklären','Vergleiche Fichte und Tanne im Katalog. Erkläre jemandem, an welchen Merkmalen du sie unterscheiden kannst.']], [['Modelle öffnen','lernatelier'],['Bäume entdecken','wissenswelt']]),
  lehrplan:() => infoPage('Orientierung für Eltern','Fächer und Lernziele','Die Beispiele greifen Themen der Grundschule und Volksschule auf. Die Zuordnung zu Schulstufen und regionalen Lehrplänen bleibt Gegenstand der Fachprüfung.',[
    ['Mathematik und Sprache','Das Zehnerfeld zeigt das Zerlegen und Bündeln von Mengen. Silbenmodelle unterstützen das Gespräch über den Aufbau von Wörtern. Im Englischen geht es um einzelne Alltagswörter.'],
    ['Sachunterricht und Logik','Tiere nach ihrem Lebensraum ordnen, Pflanzen beschreiben oder die Regel einer Formenreihe entdecken sind konkrete Ziele der Beispiele.'],
    ['Österreich, Deutschland und Schweiz','Schulstufe, Bundesland oder Kanton und die gerade behandelten Inhalte bestimmen, welche Aufgaben zur Lerngruppe passen.']], [['Fach auswählen','lernen'],['Lernrhythmus planen','lernrhythmus']]),
  barrierefreiheit:() => infoPage('Bedienung','LUMO zugänglich bedienen','Du kannst die Übungen mit Tastatur, Touch oder Maus steuern.',[
    ['Tastatur','Tab wechselt zum nächsten Bedienelement. Mit Enter öffnest du Links und mit der Leertaste aktivierst du Schaltflächen. Escape schließt das mobile Menü. Der erste Link überspringt die Navigation.'],
    ['Bewegung und Sprache','Die Seite übernimmt die Bewegungsreduktion deines Geräts. Katalog und Labor haben zusätzlich einen Bewegungsschalter. Im Tutor kannst du Hinweise lesen oder mit einer lokal verfügbaren deutschen Stimme hören.'],
    ['Film und Text','Der Vorschaufilm hat deutsche Untertitel. Die Aufgaben sind auch ohne den Film vollständig nutzbar.']], [['Bedienproblem festhalten','feedback']]),
  ki:() => infoPage('Für Familien','Wie der Tutor antwortet','Der Tutor verwendet fünfzehn vorbereitete Aufgaben. Zu jeder Aufgabe gehören feste Antworten, Hinweise und eine Erklärung.',[
    ['Hinweise','Der erste Tipp lenkt den Blick auf einen konkreten Aspekt. Mit einem weiteren Tipp oder dem Lösungsweg kannst du deine Idee prüfen.'],
    ['Daten und Stimme','Die Auswahl wird im Browser verarbeitet. Für das Vorlesen kommt nur eine vom Browser als lokal gemeldete deutsche Stimme in Frage.']], [['Tutor ausprobieren','nachhilfe']]),
  pressroom:() => infoPage('Projektinformationen','Das LUMO-Projekt','Interner Überblick für die Familienvorschau.',[
    ['Entwicklung','Heinz Ullmann verantwortet Konzeption und Entwicklung. Winona Ullmann ist nach Projektangaben für Vermarktung und Vertrieb vorgesehen.'],
    ['Bilder und Film','Die vorhandenen Illustrationen und Filmszenen visualisieren die Lernwelt und die Kart-Idee. Eine Nutzung des Materials außerhalb dieser Vorschau erfordert eine gesonderte Rechtefreigabe.']], [['Über LUMO','ueber'],['Anbieterangaben','impressum']]),
  impressum:() => infoPage('Projektangaben','Impressum zur internen Vorschau','Die folgenden Angaben stammen aus dem LUMO-Projektstand.',[
    ['Vorgesehene Anbieterin','Winona Ullmann · Einzelunternehmen, Geschäftsbezeichnung LUMO<br>Leopoldsgasse 117, 2230 Gänserndorf, Österreich'],
    ['Projekt','Heinz Ullmann, Konzeption und Entwicklung. Die öffentlichen Anbieter- und Kontaktangaben sind vor Veröffentlichung zu bestätigen.']], [['Projektinformationen','pressroom']]),
  datenschutz:() => infoPage('Für Familien','Datenschutz in dieser Vorschau','Übungen, Lernplan und Feedback arbeiten lokal im Browser. Die Website richtet keine Benutzerkonten ein.',[
    ['Lernen und Feedback','Die Übungsauswahl und die gelösten Wissensfragen liegen im Arbeitsspeicher. Neuladen löscht diesen Stand. Ein Feedbackentwurf bleibt nur als Textdatei erhalten, wenn du ihn selbst speicherst.'],
    ['Medien und Vorlesen','Die Website enthält ihre Illustrationen. Beide Filme werden erst nach deiner Auswahl aus dem Medienordner geladen. Die Vorlesefunktion prüft, ob dein Browser eine lokale deutsche Stimme anbietet.'],
    ['Interner Betrieb','Diese Vorschau verwendet keine Analyse- oder Marketingdienste und versendet keine Feedbackeingaben. Bei Bereitstellung über einen internen Webserver entstehen technisch erforderliche Abrufe an diesen Server.']], [['Projektangaben','impressum']]),
  agb:() => infoPage('Information für Erwachsene','Nutzung und Laufzeit','Diese interne Website zeigt die Tarifplanung vor der Abnahme. Hier entsteht kein Vertrag.',[
    ['Familiennutzung','Geplant ist die gemeinsame Nutzung in einem Haushalt auf einem Android-Gerät.'],
    ['Laufzeit','Die geplanten Monats- und Jahrestarife können vor ihrer Verlängerung zum Laufzeitende gekündigt werden. Die vollständigen Vertragsbedingungen sind vor einem Verkaufsstart zu prüfen.']], [['Preise und Einführungskondition','kauf']]),
  widerruf:() => infoPage('Information für Erwachsene','Rücktritt und Vertragsfragen','Die interne Vorschau nimmt keine Bestellungen entgegen.',[
    ['Vor einem Verkaufsstart','Die verbindlichen Rücktrittsinformationen und Kontaktwege müssen mit den endgültigen Vertragsbedingungen bereitgestellt werden. In dieser Vorschau werden keine Bestell- oder Kontaktdaten erhoben.']], [['Nutzung und Laufzeit','agb']])
});
const faqs = [
  ['Wie beginne ich mit einer Übung?', 'Öffne Lernen und wähle ein Fach. Die Aufgabe und die Bedienelemente stehen auf der jeweiligen Fachseite.'],
  ['Wie bekomme ich einen Hinweis?', 'Im visuellen Tutor kannst du „Hinweis“ wählen. „Lösungsweg“ zeigt die gesamte Erklärung.'],
  ['Wo finde ich meine gelösten Wissensfragen?', 'Die Wissenswelt zählt jede gelöste Frage einmal. Die Zählung bleibt beim Wechsel zwischen den Seiten erhalten und endet beim Neuladen.'],
  ['Warum höre ich beim Vorlesen keinen Ton?', 'Der Browser benötigt eine lokal verfügbare deutsche Stimme. Alle Anweisungen und Antworten stehen zusätzlich im Text.'],
  ['Wie melde ich eine unklare Aufgabe?', 'Im Feedbackbereich kannst du die Aufgabe benennen und deine Beobachtung lokal als Textdatei speichern.'],
  ['Wie werden Preise und Laufzeiten angegeben?', 'Unter Tarife stehen die geplanten Monats- und Jahrespreise und die Einführungskondition für Erwachsene.']
];
pages.hilfe = () => wrapPage(pageHead('Hilfe','Wie können wir helfen?', 'Suche nach einem Thema oder öffne eine Frage.') +
  `<div class="v6-panel"><label for="help-search">Hilfe durchsuchen</label><input id="help-search" type="search" autocomplete="off">
  <p id="help-count" role="status">${faqs.length} Fragen</p><div class="v6-guide">${faqs.map(([q,a])=>`<details data-faq><summary>${q}</summary><div class="v6-detail"><p>${a}</p></div></details>`).join('')}</div></div>${compassLinks()}`);
document.addEventListener('input', event => {
  if (event.target.id !== 'help-search') return;
  const query = event.target.value.trim().toLocaleLowerCase('de');
  let matches = 0;
  for (const item of main.querySelectorAll('[data-faq]')) {
    item.hidden = !item.textContent.toLocaleLowerCase('de').includes(query);
    item.open = Boolean(query) && !item.hidden;
    if (!item.hidden) matches++;
  }
  document.querySelector('#help-count').textContent = matches ? `${matches} passende Frage${matches === 1 ? '' : 'n'}` : 'Keine Treffer. Versuche ein anderes Wort.';
});
Object.assign(titles, {start:'Start',lernen:'Lernen',spielen:'Spielen',welt:'LUMO World',eltern:'Für Eltern',kauf:'Tarifplanung',checkout:'Tarifplanung',
  produkt:'Über die App',funktionen:'Funktionen',ueber:'Über LUMO',warum:'Lernidee',lehrplan:'Fächer und Lernziele',barrierefreiheit:'Barrierefreiheit',
  ki:'Tutor und Technik',pressroom:'Projektinformationen',impressum:'Impressum',datenschutz:'Datenschutz',agb:'Nutzung und Laufzeit',widerruf:'Rücktritt',hilfe:'Hilfe',wissenslabor:'Wissenslabor'});
nav.innerHTML = ['start','lernen','lernrhythmus','nachhilfe','spielen','eltern'].map(id=>`<a href="#${id}">${titles[id]}</a>`).join('');
const account = document.querySelector('.account');
account.href = '#kauf';
account.textContent = 'Tarifplanung';
const footerGroups = [
  ['Entdecken', ['lernen','wissenswelt','lernatelier','wissenslabor','spielen','kartgarage','welt']],
  ['Für Familien', ['eltern','lernrhythmus','nachhilfe','anleitung','hilfe','feedback','kauf']],
  ['Über LUMO', ['produkt','funktionen','ueber','warum','lehrplan','pressroom','ki']],
  ['Information', ['barrierefreiheit','datenschutz','impressum','agb','widerruf']]
];
document.querySelector('.legal-footer').innerHTML = footerGroups.map(([title, ids]) =>
  `<div><h2>${title}</h2>${ids.map(id=>`<a href="#${id}">${titles[id]}</a>`).join('')}</div>`).join('');
