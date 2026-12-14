// Erwachsenen-Probeanruf (nur adult_synthetic): Tafelkarten aus dem strengen
// Modellformat. Kein Netzwerk: das Modell wird über fetchImpl simuliert.
import test from 'node:test';
import assert from 'node:assert/strict';
import {adultLessonResponseFormat, createAdultLiveCallProvider} from '../src/adultLiveCallProvider.js';
import {validateBoardActions, validateBoardEnvelope} from '../src/boardActions.js';
import {checkBoardColumn, checkBoardEquation} from '../src/boardMath.js';

const key = 'synthetic-only-not-a-real-key';
const wrap = (answer) => new Response(JSON.stringify({choices: [{finish_reason: 'stop', message: {content: JSON.stringify(answer)}}]}));
const lesson = (panels, {lines = ['Schau einmal genau hin.'], question = 'Was fällt dir auf?', focus = null} = {}) =>
  ({lines, question, panels, focus});

// Ein Probeanruf mit gemocktem Modell; liefert Ergebnis, Diagnosen und Anfragen.
async function ask(answer, {model = 'gpt-4.1-mini', text = 'Kannst du mir das zeigen?'} = {}) {
  const events = [];
  const payloads = [];
  const provider = createAdultLiveCallProvider({apiKey: key, model, onDiagnostic: (c) => events.push(c),
    fetchImpl: async (_url, opts) => { payloads.push(JSON.parse(opts.body)); return wrap(answer); }});
  const {providerSessionId} = await provider.open({sessionId: 'c_synthetic', audience: 'adult_synthetic'});
  try {
    const result = await provider.turn({providerSessionId, text});
    return {result, events, payloads};
  } finally {
    await provider.stop({providerSessionId});
  }
}

const writes = (r) => r.boardActions.filter((a) => a.type === 'write');
const isValidBoard = (r) => {
  assert.deepEqual(validateBoardActions(r.boardActions).issues, []);
  const env = {schema: 'lumo.board.v1', turnId: 't-1', seq: 1, actions: r.boardActions};
  assert.deepEqual(validateBoardEnvelope(env).issues, []);
};

test('Schema: neue Tafelkarten sind streng beschrieben und jede Karte hat line', () => {
  const panels = adultLessonResponseFormat.json_schema.schema.properties.panels.items.anyOf;
  const kinds = panels.map((p) => p.properties.kind.enum[0]);
  for (const k of ['words', 'syllables', 'text', 'math', 'dots', 'tens', 'process', 'graphic',
    'column', 'timesRow', 'array', 'fraction', 'numberLine', 'money', 'bars']) assert.ok(kinds.includes(k), k);
  for (const p of panels) {
    assert.equal(p.additionalProperties, false);
    assert.deepEqual([...p.required].sort(), Object.keys(p.properties).sort());
    assert.deepEqual(p.properties.line, {anyOf: [{type: 'integer'}, {type: 'null'}]});
  }
  // Kein Antippen-Bruch ohne Frage aus dem KI-Weg.
  assert.equal(panels.find((p) => p.properties.kind.enum[0] === 'fraction').properties.pick, undefined);
});

test('Prompt nennt die neuen Karten, die Satzzuordnung und das Nachrechnen', async () => {
  const {payloads} = await ask(lesson([]));
  const system = payloads[0].messages[0].content;
  for (const word of ['fraction', 'numberLine', 'money', 'bars', 'column', 'timesRow', 'array',
    'line ist der Index', 'ein bis vier', 'exakt nach']) assert.ok(system.includes(word), word);
  const {payloads: raw} = await ask({speech: [{cue: 0, text: 'Hallo!'}], boardActions: []}, {model: 'gpt-6-luna'});
  const free = raw[0].messages[0].content;
  for (const word of ['fraction', 'numberLine', 'money', 'bars', 'exakt nach', 'cue des Satzes']) assert.ok(free.includes(word), word);
  assert.match(free, /optionale slot ist genau title, main, work oder side/);
});

test('neue Bausteine werden zu gültigen Tafelaktionen kompiliert', async () => {
  const a = await ask(lesson([
    {kind: 'fraction', num: 3, den: 8, shape: null, away: 1, cut: null, label: false, color: 'green', line: null},
    {kind: 'numberLine', from: 30, to: 70, start: 37, hops: [3, 20, 2], color: null, line: null},
    {kind: 'money', cents: [200, 50, 20, 5], line: null},
    {kind: 'bars', labels: ['Äpfel', 'Birnen', 'Kirschen'], values: [40, 35, 25], unit: '%', style: 'pie', line: null},
  ], {focus: {panel: 1, part: 3}}));
  isValidBoard(a.result);
  assert.deepEqual(writes(a.result).map((x) => x.content), [
    {kind: 'fraction', num: 3, den: 8, away: 1, label: false, color: 'green'},
    {kind: 'numberLine', from: 30, to: 70, start: 37, hops: [3, 20, 2]},
    {kind: 'money', cents: [200, 50, 20, 5]},
    {kind: 'bars', labels: ['Äpfel', 'Birnen', 'Kirschen'], values: [40, 35, 25], unit: '%', style: 'pie'},
  ]);
  assert.deepEqual(writes(a.result).map((x) => [x.id, x.slot, x.cue]),
    [['panel_0', 'main', 0], ['panel_1', 'work', 0], ['panel_2', 'work', 0], ['panel_3', 'work', 0]]);
  assert.deepEqual(a.result.boardActions.at(-1), {type: 'pointAt', target: 'panel_1', cue: 0, part: 3});
  assert.equal(a.result.droppedPanels, 0);
  assert.deepEqual(a.events, []);

  const b = await ask(lesson([
    {kind: 'column', rows: ['347', '285'], op: '+', carry: '11_', result: '_?2', line: null},
    {kind: 'timesRow', factor: 8, mark: 7, hide: true, line: null},
    {kind: 'array', rows: 7, cols: 8, split: 5, color: null, line: null},
    {kind: 'math', text: '7 × 8 = 5 × 8 + 2 × 8', line: null},
  ], {focus: {panel: 2, part: 6}}));
  isValidBoard(b.result);
  assert.deepEqual(writes(b.result).map((x) => x.content.kind), ['column', 'timesRow', 'array', 'math']);
  assert.deepEqual(b.result.boardActions.at(-1), {type: 'pointAt', target: 'panel_2', cue: 0, part: 6});
  assert.equal(b.result.droppedPanels, 0);
});

test('fünf Karten sind eine ungültige Antwort, vier sind erlaubt', async () => {
  const card = (n) => ({kind: 'dots', count: n, line: null});
  const four = await ask(lesson([card(1), card(2), card(3), card(4)]));
  assert.equal(writes(four.result).length, 4);
  await assert.rejects(() => ask(lesson([card(1), card(2), card(3), card(4), card(5)])), /adult_live_invalid_reply/);
});

test('Schritt für Schritt: line wird zu cue, Reihenfolge steigt nie ab', async () => {
  const {result} = await ask(lesson([
    {kind: 'math', text: '37 + 25 = ?', line: 0},
    {kind: 'numberLine', from: 30, to: 70, start: 37, hops: [3, 20, 2], color: null, line: 2},
    {kind: 'tens', tens: 3, ones: 7, line: 1},
    {kind: 'text', text: 'Erst bis zur 40', line: null},
  ], {lines: ['Wir rechnen 37 plus 25.', 'Das sind 3 Zehner und 7 Einer.', 'Jetzt springen wir.'],
    question: 'Wo landen wir?', focus: {panel: 1, part: 1}}));
  isValidBoard(result);
  assert.deepEqual(result.boardActions.map((a) => [a.type, a.target ?? a.id, a.cue]), [
    ['write', 'panel_0', 0],
    ['write', 'panel_3', 0],
    ['write', 'panel_2', 1],
    ['write', 'panel_1', 2],
    ['pointAt', 'panel_1', 2],
  ]);
  assert.equal(result.boardActions.at(-1).part, 1);
  assert.equal(result.speech.length, 4);
  // Die Hauptkarte bleibt die erste des Modells, auch wenn sie später kommt.
  assert.equal(result.boardActions.find((a) => a.id === 'panel_0').slot, 'main');

  // Zeigen direkt hinter den Karten seines Satzes, nicht erst am Ende.
  const early = await ask(lesson([
    {kind: 'dots', count: 8, line: 0},
    {kind: 'dots', count: 7, line: 1},
  ], {lines: ['Acht Plättchen.', 'Und noch sieben.'], focus: {panel: 0, part: 2}}));
  assert.deepEqual(early.result.boardActions.map((a) => [a.type, a.target ?? a.id, a.cue]),
    [['write', 'panel_0', 0], ['pointAt', 'panel_0', 0], ['write', 'panel_1', 1]]);
  assert.equal(early.result.boardActions[1].part, 2);
});

test('ungültige line-Werte fallen auf cue 0 zurück, die Karte bleibt', async () => {
  const {result} = await ask(lesson([
    {kind: 'dots', count: 3, line: 7},
    {kind: 'dots', count: 4, line: -1},
    {kind: 'dots', count: 5, line: 1.5},
    {kind: 'dots', count: 6, line: 1},
  ], {lines: ['Eins.', 'Zwei.']}));
  assert.deepEqual(writes(result).map((a) => a.cue), [0, 0, 0, 1]);
  assert.equal(result.droppedPanels, 0);
  isValidBoard(result);
});

test('falsche Gleichung wird verworfen, richtige und offene Aufgabe bleiben', async () => {
  const {result, events} = await ask(lesson([
    {kind: 'math', text: '37 + 25 = 63', line: null},
    {kind: 'math', text: '37 + 25 = 62', line: null},
    {kind: 'math', text: '6 × 7 = ?', line: null},
    {kind: 'math', text: '42 : 6 = 7', line: null},
  ], {focus: {panel: 0, part: null}}));
  assert.deepEqual(writes(result).map((a) => [a.id, a.content.text]),
    [['panel_1', '37 + 25 = 62'], ['panel_2', '6 × 7 = ?'], ['panel_3', '42 : 6 = 7']]);
  // Fokus auf die verworfene Karte: gezeigt wird auf die erste verbliebene.
  assert.deepEqual(result.boardActions.at(-1), {type: 'pointAt', target: 'panel_1', cue: 0});
  assert.equal(result.droppedPanels, 1);
  assert.deepEqual(events, ['board_filtered', 'board_math_rejected']);
  assert.doesNotMatch(JSON.stringify(events), /37|63/);
  isValidBoard(result);

  const more = await ask(lesson([
    {kind: 'math', text: '62 − 25 = 37', line: null},
    {kind: 'math', text: '17 : 5 = 3', line: null},
    {kind: 'math', text: '2 + 3 × 4 = 20', line: null},
    {kind: 'math', text: '2 + 3 · 4 = 14', line: null},
  ]));
  assert.deepEqual(writes(more.result).map((a) => a.content.text), ['62 − 25 = 37', '2 + 3 · 4 = 14']);
  assert.equal(more.result.droppedPanels, 2);
});

test('falsches Ergebnis im Stellenwertrechnen und Zahlenstrahl außerhalb fallen weg', async () => {
  const {result, events} = await ask(lesson([
    {kind: 'column', rows: ['347', '285'], op: '+', carry: null, result: '622', line: null},
    {kind: 'column', rows: ['702', '358'], op: '−', carry: null, result: '344', line: null},
    {kind: 'numberLine', from: 0, to: 20, start: 18, hops: [5], color: null, line: null},
    {kind: 'fraction', num: 9, den: 8, shape: null, away: null, cut: null, label: null, color: null, line: null},
  ]));
  assert.deepEqual(writes(result).map((a) => a.id), ['panel_1']);
  assert.equal(result.droppedPanels, 3);
  assert.deepEqual(events, ['board_filtered', 'board_math_rejected']);
});

test('freier Modellweg: falsche Rechnung und das Zeigen darauf fallen weg', async () => {
  const {result, events} = await ask({speech: [{cue: 0, text: 'Wir rechnen.'}, {cue: 1, text: 'Stimmt das?'}], boardActions: [
    {type: 'write', id: 'gut', cue: 0, content: {kind: 'math', text: '8 + 7 = 15'}},
    {type: 'write', id: 'falsch', cue: 0, content: {kind: 'math', text: '8 + 7 = 16'}},
    {type: 'pointAt', target: 'falsch', cue: 1},
    {type: 'write', id: 'offen', cue: 1, content: {kind: 'math', text: '8 + _ = 15'}},
  ]}, {model: 'gpt-6-luna'});
  assert.deepEqual(result.boardActions.map((a) => a.id ?? a.target), ['gut', 'offen']);
  assert.deepEqual(events, ['board_math_rejected', 'board_filtered']);
  assert.equal(result.droppedPanels, undefined);
});

test('Nachrechnen: Punkt vor Strich, Klammern, nur ganzzahlige Division', () => {
  for (const t of ['37 + 25 = 62', '62 − 25 = 37', '62 - 25 = 37', '6 × 7 = 42', '6 · 7 = 42', '42 : 6 = 7',
    '42 ÷ 6 = 7', '37 + 3 = 40', '2 + 3 × 4 = 14', '(2 + 3) × 4 = 20', '7 × 8 = 5 × 8 + 2 × 8',
    '37 + 25 = 37 + 3 + 22 = 62', '1 000 + 500 = 1 500', '0 = 5 − 5', '100 : 10 : 2 = 5', '3 − 5 = −2'])
    assert.equal(checkBoardEquation(t), 'ok', t);
  for (const t of ['37 + 25 = 63', '17 : 5 = 3', '5 : 0 = 0', '2 + 3 × 4 = 20', '37 + 3 = 40 + 22 = 62',
    '3 + + = 4', '(2 + 3 = 5', '12 34 = 1234', '6 × 7 = 42 = 43'])
    assert.equal(checkBoardEquation(t), 'wrong', t);
  for (const t of ['37 + 25 = ?', '? + 25 = 62', '6 × _ = 42', '37 + 25', '37 + 25 =', '62', '= 5'])
    assert.equal(checkBoardEquation(t), 'open', t);
  // Exakt auch jenseits von 2^53.
  assert.equal(checkBoardEquation('9007199254740993 + 0 = 9007199254740992'), 'wrong');
  assert.equal(checkBoardColumn({rows: ['347', '285'], op: '+', result: '632'}), 'ok');
  assert.equal(checkBoardColumn({rows: ['347', '285'], op: '+', result: '_?2'}), 'open');
  assert.equal(checkBoardColumn({rows: ['12', '34'], op: '×', result: '408'}), 'ok');
  assert.equal(checkBoardColumn({rows: ['12', '34', '48'], op: '×', result: '1'}), 'open');
  assert.equal(checkBoardColumn({rows: ['852'], result: '852'}), 'open');
});

test('Politik-Sperre und Kinderschutz greifen weiterhin, auch auf neuen Karten', async () => {
  // Eingabe: gesperrt vor jedem Netzaufruf.
  let calls = 0;
  const provider = createAdultLiveCallProvider({apiKey: key, model: 'gpt-4.1-mini',
    fetchImpl: async () => { calls++; return wrap(lesson([])); }});
  const {providerSessionId} = await provider.open({sessionId: 'c_synthetic', audience: 'adult_synthetic'});
  for (const text of ['Wer ist im Parlament?', 'Welche Partei soll ich wählen?', 'Erklär mir Politik mit Balken.']) {
    const r = await provider.turn({providerSessionId, text});
    assert.deepEqual(r.boardActions, []);
  }
  assert.equal(calls, 0);
  // Kinder bleiben ausgeschlossen.
  await assert.rejects(() => provider.open({sessionId: 'c_synthetic', audience: 'child'}));
  await provider.stop({providerSessionId});

  // Ausgabe: politische oder gesperrte Beschriftungen auf neuen Karten fallen weg.
  const {result, events} = await ask(lesson([
    {kind: 'bars', labels: ['Politik', 'Schule'], values: [1, 2], unit: null, style: null, line: null},
    {kind: 'bars', labels: ['Partei A', 'Partei B'], values: [40, 60], unit: '%', style: 'pie', line: null},
    {kind: 'bars', labels: ['Äpfel', 'Birnen'], values: [3, 5], unit: null, style: null, line: null},
  ]));
  assert.deepEqual(writes(result).map((a) => a.id), ['panel_2']);
  assert.equal(result.droppedPanels, 2);
  assert.deepEqual(events, ['board_filtered']);
  // Politische Sätze in der Sprache machen die ganze Antwort ungültig.
  await assert.rejects(() => ask(lesson([], {lines: ['Im Parlament wird abgestimmt.']})), /adult_live_invalid_reply/);
});

test('Verlauf: unverändert drei Dialogwechsel, Turn-Grenze bleibt bei zehn', async () => {
  const payloads = [];
  const provider = createAdultLiveCallProvider({apiKey: key, model: 'gpt-6-luna', requestBudget: 24,
    fetchImpl: async (_url, opts) => { payloads.push(JSON.parse(opts.body));
      return wrap({speech: [{cue: 0, text: 'Gut gemacht.'}], boardActions: []}); }});
  const {providerSessionId} = await provider.open({sessionId: 'c_synthetic', audience: 'adult_synthetic'});
  for (let i = 1; i <= 10; i++) await provider.turn({providerSessionId, text: `Aufgabe ${i}?`});
  const last = payloads.at(-1).messages;
  assert.equal(last.length, 1 + 6 + 1);
  assert.deepEqual(last.slice(1, -1).filter((m) => m.role === 'user').map((m) => m.content),
    ['Aufgabe 7?', 'Aufgabe 8?', 'Aufgabe 9?']);
  await assert.rejects(() => provider.turn({providerSessionId, text: 'Aufgabe 11?'}), /adult_live_budget/);
  assert.equal(payloads.length, 10);
  await provider.stop({providerSessionId});
});
