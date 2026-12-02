const status = () => `<aside class="family-note"><strong>Etwas ist unklar?</strong> Beschreibe die Stelle im <a href="#feedback">lokalen Feedbackentwurf</a>.</aside>`;
const guideRows = [
  ['Einstieg', 'Auf der Startseite kannst du direkt ein Fach öffnen. Alle Übungen funktionieren ohne Profil.', 'start'],
  ['Lernfächer', 'Wähle ein Fach und probiere das Beispiel aus. Jede Fachseite enthält eine Frage für ein gemeinsames Gespräch.', 'lernen'],
  ['Visueller Tutor', 'Wähle ein Fach, betrachte die Denkstütze und versuche eine Antwort. Mit „Hinweis“ bekommst du den nächsten kleinen Schritt.', 'nachhilfe'],
  ['Lernrhythmus', 'Wähle Schwerpunkt, Übungsdauer und Wiederholung. Der Plan bleibt für die Dauer dieser Ansicht sichtbar.', 'lernrhythmus'],
  ['Wissensmissionen', 'Grenze das Gebiet ein oder suche nach einem Stichwort. Gelöste Fragen zählen bis zum Neuladen der Website.', 'wissenswelt'],
  ['Spielwelten', 'Sieh dir die Spielideen an und öffne die Kart-Garage, um zwei Fahrzeuge zu vergleichen.', 'spielen'],
  ['Modelle und Experimente', 'Steuere im Lernatelier jeden Schritt selbst. Im Wissenslabor kannst du Zustände von Wasser untersuchen.', 'lernatelier'],
  ['Tarifplanung für Erwachsene', 'Im Familienbereich stehen die geplanten Preise und Laufzeiten für die Android-App.', 'kauf'],
  ['Barrierefreiheit', 'Tastatur, Vorlesen und reduzierte Bewegung sind im Bereich Bedienung beschrieben.', 'barrierefreiheit'],
  ['Rückmeldung', 'Erzeuge einen Textentwurf und kopiere oder speichere ihn auf deinem Gerät.', 'feedback']
];
const guide = () => wrap('anleitung', 'Der Weg durch LUMO', 'Wähle einen Bereich und öffne seine Anleitung.', 'lumo-tablet.webp',
  `<div class="v6-guide">${guideRows.map(([name, text, route], index) =>
    `<details ${index === 0 ? 'open' : ''}><summary>${name}</summary><div class="v6-detail"><p>${text}</p>${link(titles[route] || name, route)}</div></details>`).join('')}</div>`);
function tutor() {
  const subject = pendingTutorSubject || tutorState.subject;
  if (pendingTutorSubject) tutorState.index = 0;
  pendingTutorSubject = '';
  Object.assign(tutorState, {subject, hint: 0, done: false});
  return wrap('nachhilfe', 'Ein Hinweis nach dem anderen', 'Fünf Fächer, je drei Aufgaben. LUMO zeigt ein Bild oder Begriffe zur Aufgabe. Du entscheidest, wann du einen Tipp brauchst.', 'feat-ai.jpg',
    `<div class="v6-panel tutor-panel"><h2>Mit LUMO üben</h2><form class="v6-form" id="v6-tutor-settings"><div class="v6-cols">
    <label>Fach<select name="subject" id="v6-subject">${opt(Object.keys(tasks), tutorState.subject)}</select></label>
    <label>Vorlesetempo<select id="v6-rate">${[[0.8,'Langsam'],[1,'Normal'],[1.15,'Etwas schneller']].map(([value,label]) =>
    `<option value="${value}" ${value === tutorState.rate ? 'selected' : ''}>${label}</option>`).join('')}</select></label>
    </div></form><div class="v6-task" id="v6-task"></div>
    <p class="v6-note">Vorlesen verwendet eine deutsche Stimme auf deinem Gerät, wenn der Browser eine anbietet. Alle Hinweise und Lösungen stehen auch im Text.</p></div>
    <div class="family-note">Du möchtest etwas selbst zusammenbauen? <a href="#lernatelier">Öffne die vier Modelle im Lernatelier.</a></div>`);
}
const feedback = () => wrap('feedback', 'Was ist dir aufgefallen?', 'Halte eine unklare Aufgabe, einen Fehler oder eine Idee fest. Dein Entwurf bleibt hier, bis du ihn selbst kopierst oder als Textdatei speicherst.', 'lumo-cheer.webp',
  `<div class="v6-panel"><h2>Feedback vorbereiten</h2><form class="v6-form" id="v6-feedback"><div class="v6-cols">
  <label>Kategorie<select name="category">${opt(['Aufgabenfehler','Technischer Fehler','Darstellung / Bedienung','Verbesserungsidee','Sonstiges'],'Aufgabenfehler')}</select></label>
  <label>Bereich<select name="area">${opt(['Lernen','Nachhilfe','Lernatelier','Spiele / LUMO World','Website','Anderes'],'Lernen')}</select></label>
  <label>Version (freiwillig)<input name="version" maxlength="60"></label><label>Gerät (freiwillig)<input name="device" maxlength="100"></label></div>
  <label>Was ist passiert? Beschreibe mindestens zehn Zeichen.<textarea name="description" rows="3" minlength="10" maxlength="1800" required></textarea></label>
  <label>Was hast du erwartet? (freiwillig)<textarea name="expected" rows="2" maxlength="800"></textarea></label>
  <label class="v6-check"><input name="safe" type="checkbox" required>Mein Text enthält keine Passwörter oder persönlichen Daten von Kindern.</label>
  <button class="btn" type="submit">Entwurf erstellen</button></form>
  <div id="v6-report-result" class="v6-result" hidden><label for="v6-report">Dein lokaler Entwurf</label>
  <textarea class="v6-report" id="v6-report" rows="9" readonly></textarea><div class="v6-actions"><button class="btn blue" type="button" data-v6-action="copy">Text kopieren</button>
  <button class="btn blue" type="button" data-v6-action="download">Textdatei speichern</button></div><p id="v6-report-state" role="status"></p></div></div>`);
Object.assign(pages, {lernrhythmus: rhythm, nachhilfe: tutor, anleitung: guide, feedback});
Object.assign(titles, {lernrhythmus:'Lernkompass', nachhilfe:'Visueller Tutor', anleitung:'Anleitung', feedback:'Feedback'});
