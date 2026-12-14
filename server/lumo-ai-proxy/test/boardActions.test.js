import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {validateBoardActions, validateBoardEnvelope} from '../src/boardActions.js';
import {APPROVED_BOARD_MEDIA_IDS} from '../src/boardMediaIds.js';

const write = (id, text = '8 + 7 = ?') => ({type: 'write', id, content: {kind: 'math', text}});

test('gültige Aktionen aller acht Typen bleiben unverändert', () => {
  const actions = [
    write('eq'),
    {type: 'group', id: 'groups', groups: 5, perGroup: 4, label: '5 Gruppen zu je 4'},
    {type: 'highlight', target: 'eq', part: 0, color: 'green', cue: 1},
    {type: 'arrow', from: 'eq', to: 'groups', label: 'legen'},
    {type: 'pointAt', target: 'groups', part: 2},
    {type: 'showGraphic', id: 'pic', mediaId: 'sachkunde.pflanze.keimung', labels: [{text: 'Samen', x: 0.2, y: 0.8}]},
    {type: 'step', index: 1, total: 3, title: 'Gruppen'},
    {type: 'ask', id: 'q1', question: 'Wie viele?', answerKind: 'number', expected: 20},
  ];
  const r = validateBoardActions(actions);
  assert.deepEqual(r.issues, []);
  assert.deepEqual(r.actions, actions);
});

test('URLs, HTML, Code und unbekannte Medien werden verworfen', () => {
  const bad = [
    {type: 'write', id: 't', content: {kind: 'text', text: 'https://x.org'}},
    {type: 'write', id: 'h', content: {kind: 'text', text: '<script>'}},
    {type: 'write', id: 'm', content: {kind: 'math', text: 'alert(1)'}},
    {type: 'eval', code: '1'},
    {type: 'showGraphic', id: 'p', mediaId: 'sachkunde.pflanze.keimung_zeitraffer'},
    {type: 'highlight', target: 'eq', onclick: 'x'},
  ];
  const r = validateBoardActions([write('eq'), ...bad]);
  assert.equal(r.actions.length, 1);
  assert.deepEqual(r.issues.map((i) => i.code),
    ['forbiddenContent', 'forbiddenContent', 'forbiddenContent', 'unknownType', 'mediaUnknown', 'unknownField']);
  assert.ok(!JSON.stringify(r.issues).includes('x.org'), 'keine Inhalte in Issues');
});

test('Hüllengrenzen: leer, zu viele, zu groß, Textbudget', () => {
  assert.equal(validateBoardActions([]).issues[0].code, 'emptyActions');
  assert.equal(validateBoardActions(Array.from({length: 25}, (_, i) => write('e' + i))).issues[0].code, 'tooManyActions');
  assert.equal(validateBoardActions([write('eq', 'x'.repeat(9000))]).issues[0].code, 'payloadTooLarge');
  const many = Array.from({length: 14}, (_, i) => ({type: 'write', id: 'w' + i, content: {kind: 'text', text: 'a'.repeat(48)}}));
  assert.equal(validateBoardActions(many).issues[0].code, 'textBudget');
});

test('Hülle: Version, Reihenfolge, Wiederholung', () => {
  const env = {schema: 'lumo.board.v1', turnId: 't-1', seq: 1, actions: [write('eq')]};
  assert.equal(validateBoardEnvelope(env).issues.length, 0);
  assert.equal(validateBoardEnvelope({...env, schema: 'v2'}).issues[0].code, 'schemaVersion');
  assert.equal(validateBoardEnvelope(env, {lastSeq: 1}).issues[0].code, 'staleSeq');
  assert.equal(validateBoardEnvelope(env, {seenTurns: new Set(['t-1'])}).issues[0].code, 'duplicateTurn');
});

test('freigegebene Medien-IDs entsprechen dem Katalog der App', () => {
  const catalog = JSON.parse(readFileSync(new URL('../../../assets/lumo_board/media_catalog.json', import.meta.url)));
  const approved = catalog.entries
    .filter((e) => e.review === 'approved' && e.license && e.attribution && e.sources.length > 0)
    .map((e) => e.id);
  assert.deepEqual([...APPROVED_BOARD_MEDIA_IDS], approved);
});

test('alle Offline-Abnahme-Turns der App bestehen auch die Serverprüfung', () => {
  const cases = JSON.parse(readFileSync(new URL('../../../test/lumo_call/board/fixtures/abnahme_turns.json', import.meta.url)));
  assert.ok(cases.length >= 8);
  let lastSeq;
  for (const c of cases) {
    const known = new Set();
    lastSeq = undefined;
    for (const t of c.turns) {
      const r = validateBoardEnvelope(t.board, {lastSeq, knownIds: [...known]});
      assert.deepEqual(r.issues, [], `${c.case}: ${JSON.stringify(t.child)}`);
      lastSeq = t.board.seq;
      for (const a of t.board.actions) {
        if (a.type === 'step' && a.clear) { for (const k of [...known]) if (!(a.keep || []).includes(k)) known.delete(k); }
        if (['write', 'group', 'showGraphic'].includes(a.type)) known.add(a.id);
      }
    }
  }
});

test('Tafel-Nachhilfe: Stellenwerttafel, Einmaleins-Reihe, Punktefeld und Wortarten', () => {
  const ok = [
    {type: 'write', id: 'col', content: {kind: 'column', rows: ['347', '285'], op: '+', carry: '_1_', result: '_?2'}},
    {type: 'write', id: 'stellen', content: {kind: 'column', rows: ['852']}},
    {type: 'write', id: 'reihe', content: {kind: 'timesRow', factor: 8, mark: 7, hide: true}},
    {type: 'write', id: 'feld', content: {kind: 'array', rows: 7, cols: 8, split: 5, color: 'blue'}},
    {type: 'write', id: 'satz', content: {kind: 'words', parts: ['Der', 'kleine', 'Hund', 'bellt'], tags: ['none', 'adjektiv', 'nomen', 'verb']}},
  ];
  const r = validateBoardActions(ok);
  assert.deepEqual(r.issues, []);
  assert.equal(r.actions.length, 5);

  const bad = [
    {type: 'write', id: 'a', content: {kind: 'column', rows: ['12a']}},
    {type: 'write', id: 'b', content: {kind: 'column', rows: ['1', '2', '3', '4']}},
    {type: 'write', id: 'c', content: {kind: 'column', rows: ['12'], op: '/'}},
    {type: 'write', id: 'd', content: {kind: 'column', rows: ['12'], result: '<b>'}},
    {type: 'write', id: 'e', content: {kind: 'timesRow', factor: 11}},
    {type: 'write', id: 'f', content: {kind: 'timesRow', factor: 3, hide: 'ja'}},
    {type: 'write', id: 'g', content: {kind: 'array', rows: 5, cols: 4, split: 5}},
    {type: 'write', id: 'h', content: {kind: 'words', parts: ['Der', 'Hund'], tags: ['none']}},
    {type: 'write', id: 'i', content: {kind: 'words', parts: ['Der', 'Hund'], tags: ['none', 'boese']}},
    {type: 'write', id: 'j', content: {kind: 'words', parts: ['https://x'], tags: ['none']}},
  ];
  const r2 = validateBoardActions(bad);
  assert.equal(r2.actions.length, 0);
  assert.deepEqual(r2.issues.map((i) => i.code), [
    'forbiddenContent', 'outOfRange', 'outOfRange', 'forbiddenContent', 'outOfRange',
    'badType', 'outOfRange', 'badType', 'outOfRange', 'forbiddenContent',
  ]);
});
