// Tafel-Ausbau 14.12.2026: Node-Spiegel der Bausteine fraction, numberLine,
// money und bars. Die Fixture enthält gültige und ungültige Lieferungen mit
// von Hand festgelegten Erwartungen (Status, Zahl angenommener Aktionen und
// Issues im Format von LumoBoardIssue.toJson), damit App und Server dieselben
// Lieferungen gleich beurteilen.
import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {BOARD_LIMITS, boardPartCount, validateBoardActions, validateBoardEnvelope} from '../src/boardActions.js';

const fixture = new URL('../../../test/lumo_call/board/fixtures/bausteine_turns.json', import.meta.url);
const dartSchema = new URL('../../../lib/domain/tutoring/lumo_call/board/lumo_board_schema.dart', import.meta.url);
const status = (r) => (r.envelope === null ? 'rejected' : r.issues.length ? 'partial' : 'ok');

test('Bausteine-Fixture: Server beurteilt jede Lieferung wie erwartet', () => {
  const cases = JSON.parse(readFileSync(fixture, 'utf8'));
  assert.ok(cases.length >= 10);
  const kinds = new Set();
  const seen = {ok: 0, partial: 0, rejected: 0};
  for (const c of cases) {
    const known = new Set();
    let lastSeq;
    for (const t of c.turns) {
      const where = `${c.case} / ${t.board.turnId}`;
      const r = validateBoardEnvelope(t.board, {lastSeq, knownIds: [...known]});
      assert.equal(status(r), t.expect.status, where);
      assert.deepEqual(r.issues, t.expect.issues, where);
      assert.equal(r.envelope?.actions.length ?? 0, t.expect.accepted, where);
      seen[t.expect.status]++;
      for (const a of t.board.actions) if (a.type === 'write') kinds.add(a.content?.kind);
      if (!r.envelope) continue;
      // Angenommene Aktionen bleiben unverändert (der Prüfer schreibt nichts um).
      const dropped = new Set(r.issues.map((i) => i.action));
      assert.deepEqual(r.envelope.actions, t.board.actions.filter((_, i) => !dropped.has(i)), where);
      lastSeq = t.board.seq;
      for (const a of r.envelope.actions) {
        if (a.type === 'step' && a.clear) for (const k of [...known]) if (!(a.keep || []).includes(k)) known.delete(k);
        if (['write', 'group', 'showGraphic'].includes(a.type)) known.add(a.id);
      }
    }
  }
  for (const k of ['fraction', 'numberLine', 'money', 'bars']) assert.ok(kinds.has(k), k);
  assert.ok(seen.ok >= 5 && seen.partial >= 5 && seen.rejected >= 2, JSON.stringify(seen));
});

test('Bausteine-Grenzen entsprechen LumoBoardLimits der App', () => {
  const src = readFileSync(dartSchema, 'utf8');
  const block = src.slice(src.indexOf('abstract final class LumoBoardLimits'), src.indexOf('enum LumoBoardIssueCode'));
  const ints = [...block.matchAll(/static const (\w+) = (\d+);/g)];
  assert.ok(ints.length >= 30);
  for (const [, name, value] of ints) assert.equal(BOARD_LIMITS[name], Number(value), name);
  const cents = block.match(/moneyCents = \[([^\]]*)\]/)[1].split(',').map((s) => s.trim()).filter(Boolean).map(Number);
  assert.deepEqual([...BOARD_LIMITS.moneyCents], cents);
  assert.ok(Object.isFrozen(BOARD_LIMITS.moneyCents));
});

test('Bausteine: Voreinstellungen werden nicht ergänzt, Teile wie partCount in Dart', () => {
  const content = {kind: 'fraction', num: 3, den: 8};
  const r = validateBoardActions([{type: 'write', id: 'k', content}]);
  assert.deepEqual(r.issues, []);
  assert.deepEqual(r.actions[0].content, {kind: 'fraction', num: 3, den: 8});
  assert.equal(boardPartCount(content), 8);
  assert.equal(boardPartCount({kind: 'numberLine', from: 30, to: 70, start: 37, hops: [3, 20, 2]}), 4);
  assert.equal(boardPartCount({kind: 'numberLine', from: 0, to: 20}), 1);
  assert.equal(boardPartCount({kind: 'money', cents: [200, 50, 20, 5]}), 4);
  assert.equal(boardPartCount({kind: 'bars', labels: ['A', 'B', 'C'], values: [1, 2, 3]}), 3);
  // Bestehende Arten wie in Dart.
  assert.equal(boardPartCount({kind: 'words', parts: ['Der', 'Hund'], tags: ['none', 'nomen']}), 2);
  assert.equal(boardPartCount({kind: 'math', text: '37 + 25 = ?'}), 5);
  assert.equal(boardPartCount({kind: 'column', rows: ['347', '285'], op: '+', result: '_?2'}), 3);
  assert.equal(boardPartCount({kind: 'timesRow', factor: 8}), 10);
  assert.equal(boardPartCount({kind: 'array', rows: 7, cols: 8}), 7);
  assert.equal(boardPartCount({kind: 'tens', tens: 2, ones: 3}), 5);
  assert.equal(boardPartCount({kind: 'text', text: 'Hallo'}), 1);
  assert.equal(boardPartCount(null), 0);
});

test('Bausteine: Textbudget zählt Balkenbeschriftungen und Einheit wie Dart', () => {
  const bars = (id, unit) => ({type: 'write', id, content: {kind: 'bars',
    labels: Array.from({length: 6}, (_, i) => `Pflanzreihe${i + 1}`), values: [1, 2, 3, 4, 5, 6], unit}});
  // 8 × (72 + 3) = 600 bleibt erlaubt, 8 × (72 + 4) = 608 nicht.
  assert.deepEqual(validateBoardActions(Array.from({length: 8}, (_, i) => bars('a' + i, 'Std'))).issues, []);
  assert.deepEqual(validateBoardActions(Array.from({length: 8}, (_, i) => bars('a' + i, 'Euro'))).issues,
    [{code: 'textBudget', field: 'actions'}]);
  // Bruch, Zahlenstrahl und Geld zählen keinen Text.
  const quiet = Array.from({length: 24}, (_, i) => ({type: 'write', id: 'q' + i,
    content: [{kind: 'fraction', num: 1, den: 2}, {kind: 'numberLine', from: 0, to: 10}, {kind: 'money', cents: [1]}][i % 3]}));
  assert.deepEqual(validateBoardActions(quiet).issues, []);
});

test('Bausteine: Issues enthalten nie Inhalte', () => {
  const r = validateBoardActions([
    {type: 'write', id: 'a', content: {kind: 'bars', labels: ['https://geheim.example', 'B'], values: [1, 2]}},
    {type: 'write', id: 'b', content: {kind: 'bars', labels: ['A', 'B'], values: [1, 2], unit: '<x>'}},
  ]);
  assert.equal(r.actions.length, 0);
  assert.doesNotMatch(JSON.stringify(r.issues), /geheim|<x>/);
});
