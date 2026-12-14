// Serverseitige Prüfung der Anruf-Tafel (Schema lumo.board.v1).
// Gleiche Regeln wie lib/domain/tutoring/lumo_call/board/lumo_board_schema.dart.
// Vertrag: SCHNITTSTELLEN.md, Abschnitt "boardActions (Bot 3)".
// Führt nie Code aus; Strings sind reine Anzeigetexte.
import {APPROVED_BOARD_MEDIA_IDS} from './boardMediaIds.js';

export const BOARD_SCHEMA = 'lumo.board.v1';
export const BOARD_LIMITS = Object.freeze({
  maxPayloadBytes: 8192, maxActions: 24, maxElements: 32, maxText: 48, maxQuestion: 120,
  maxTextBudget: 600, maxCue: 15, maxSeq: 1000000, maxChoices: 4, maxChoiceText: 20,
  maxLabels: 6, maxSyllables: 8, maxSyllableLength: 12, maxProcessSteps: 6,
  maxProcessStepText: 20, maxGroups: 10, maxPerGroup: 10, maxPool: 100, maxDots: 100,
  maxTens: 10, maxOnes: 20, maxStep: 12, maxPart: 31,
  // Tafel-Nachhilfe (additiv, 8.12.2026), gleich wie LumoBoardLimits in Dart.
  maxColumnRows: 3, maxColumnWidth: 7, maxTimesFactor: 10, maxArray: 10,
  maxWords: 10, maxWordLength: 16,
  // Tafel-Ausbau (additiv, 14.12.2026): Bruchstücke, Zahlenstrahl, Geld und
  // Balken/Anteile, gleich wie LumoBoardLimits in Dart.
  maxFractionParts: 12, maxFractionCut: 4, maxFractionPieces: 24,
  maxLineValue: 1000, maxLineSpan: 100, maxLineHops: 6,
  maxMoneyItems: 12, maxBars: 6, maxBarLabel: 12, maxBarValue: 1000,
  moneyCents: Object.freeze([1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 2000, 5000, 10000]),
});

const ID = /^[a-z][a-z0-9_-]{0,23}$/;
const TURN = /^[A-Za-z0-9_-]{1,40}$/;
const MATH = /^[0-9 +\-−×·÷:=?()_]{1,32}$/;
const SYLLABLE = /^[A-Za-zÄÖÜäöüß]{1,12}$/;
const MEDIA = /^[a-z0-9]+(\.[a-z0-9_]+){1,5}$/;
const FORBIDDEN = /:\/\/|www\.|javascript:|data:|file:|[<>]|\{\{|\$\{|\\u|\\x/i;
const COLORS = ['yellow', 'green', 'red', 'blue', 'orange', 'purple'];
const SLOTS = ['title', 'main', 'work', 'side'];
const ANSWER = ['number', 'choice', 'syllables', 'yesNo', 'free'];

const ACTION_KEYS = {
  write: ['type', 'cue', 'id', 'content', 'slot'],
  highlight: ['type', 'cue', 'target', 'part', 'color'],
  group: ['type', 'cue', 'id', 'groups', 'perGroup', 'pool', 'label'],
  arrow: ['type', 'cue', 'from', 'to', 'fromPart', 'toPart', 'label'],
  pointAt: ['type', 'cue', 'target', 'part'],
  showGraphic: ['type', 'cue', 'id', 'mediaId', 'labels'],
  step: ['type', 'cue', 'index', 'total', 'title', 'clear', 'keep'],
  ask: ['type', 'cue', 'id', 'question', 'answerKind', 'choices', 'expected'],
};
const CONTENT_KEYS = {
  text: ['kind', 'text'], math: ['kind', 'text'], tens: ['kind', 'tens', 'ones', 'color'],
  dots: ['kind', 'count', 'color'], syllables: ['kind', 'parts'],
  wordCard: ['kind', 'text', 'note'], process: ['kind', 'steps'],
  column: ['kind', 'rows', 'op', 'carry', 'result'],
  timesRow: ['kind', 'factor', 'mark', 'hide'],
  array: ['kind', 'rows', 'cols', 'split', 'color'],
  words: ['kind', 'parts', 'tags'],
  fraction: ['kind', 'num', 'den', 'shape', 'away', 'cut', 'pick', 'label', 'color'],
  numberLine: ['kind', 'from', 'to', 'start', 'hops', 'color'],
  money: ['kind', 'cents'],
  bars: ['kind', 'labels', 'values', 'unit', 'style'],
};
const COLUMN_ROW = /^[0-9]{1,7}$/;
const COLUMN_MARKS = /^[0-9_?]{1,7}$/;
const WORD = /^[A-Za-zÄÖÜäöüß0-9][A-Za-zÄÖÜäöüß0-9'-]{0,15}$/;
const WORD_TAGS = ['none', 'nomen', 'verb', 'adjektiv', 'artikel', 'pronomen', 'subjekt', 'praedikat', 'andere'];
const UNIT = /^[A-Za-zÄÖÜäöüß€%]{1,4}$/;
const FRACTION_SHAPES = ['circle', 'bar'];
const BAR_STYLES = ['bars', 'pie'];
const isBool = (v) => typeof v === 'boolean';
const given = (v) => v !== undefined && v !== null;

class Reject extends Error {
  constructor(code, field) { super(code); this.code = code; this.field = field; }
}
const isObj = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);
const isInt = (v) => Number.isInteger(v);

function checkKeys(obj, allowed, prefix = '') {
  for (const k of Object.keys(obj)) if (!allowed.includes(k)) throw new Reject('unknownField', prefix + k);
}
function text(obj, k, max, required = false) {
  const v = obj[k];
  if (v === undefined || v === null) { if (required) throw new Reject('missingField', k); return undefined; }
  if (typeof v !== 'string') throw new Reject('badType', k);
  checkText(v, k, max);
  return v;
}
function checkText(v, k, max) {
  if (v.trim() === '') throw new Reject('missingField', k);
  if ([...v].length > max) throw new Reject('textTooLong', k);
  if (FORBIDDEN.test(v) || /[\u0000-\u001f]/.test(v)) throw new Reject('forbiddenContent', k);
}
function int(obj, k, min, max, required = false) {
  const v = obj[k];
  if (v === undefined || v === null) { if (required) throw new Reject('missingField', k); return undefined; }
  if (!isInt(v)) throw new Reject('badType', k);
  if (v < min || v > max) throw new Reject('outOfRange', k);
  return v;
}
function oneOf(obj, k, values) {
  const v = obj[k];
  if (v === undefined || v === null) return undefined;
  if (typeof v !== 'string') throw new Reject('badType', k);
  if (!values.includes(v)) throw new Reject('outOfRange', k);
  return v;
}
function id(obj, k) {
  const v = obj[k];
  if (v === undefined || v === null) throw new Reject('missingField', k);
  if (typeof v !== 'string' || !ID.test(v)) throw new Reject('badId', k);
  return v;
}
function target(obj, k, ids) {
  const v = id(obj, k);
  if (!ids.has(v)) throw new Reject('unknownTarget', k);
  return v;
}
function strings(v, k, maxCount, maxLen) {
  if (v === undefined || v === null) return [];
  if (!Array.isArray(v)) throw new Reject('badType', k);
  if (v.length > maxCount) throw new Reject('outOfRange', k);
  for (const s of v) { if (typeof s !== 'string') throw new Reject('badType', k); checkText(s, k, maxLen); }
  return v;
}
function textLength(a) {
  const len = (s) => (typeof s === 'string' ? [...s].length : 0);
  const sum = (arr) => (Array.isArray(arr) ? arr.reduce((n, s) => n + len(s), 0) : 0);
  switch (a.type) {
    case 'write': {
      const c = a.content;
      // bars: Summe der Beschriftungen plus Einheit (wie LumoBoardBars.textLength).
      const bars = c.kind === 'bars' ? sum(c.labels) + len(c.unit) : 0;
      return len(c.text) + len(c.note) + sum(c.parts) + sum(c.steps) + bars;
    }
    case 'group': case 'arrow': return len(a.label);
    case 'showGraphic': return (a.labels || []).reduce((n, l) => n + len(l.text), 0);
    case 'step': return len(a.title);
    case 'ask': return len(a.question) + sum(a.choices);
    default: return 0;
  }
}

function content(raw) {
  if (raw === undefined || raw === null) throw new Reject('missingField', 'content');
  if (!isObj(raw)) throw new Reject('badType', 'content');
  const allowed = CONTENT_KEYS[raw.kind];
  if (!allowed) throw new Reject('unknownType', 'content.kind');
  checkKeys(raw, allowed, 'content.');
  const L = BOARD_LIMITS;
  switch (raw.kind) {
    case 'text': text(raw, 'text', L.maxText, true); break;
    case 'math': if (!MATH.test(text(raw, 'text', L.maxText, true))) throw new Reject('forbiddenContent', 'content.text'); break;
    case 'tens': int(raw, 'tens', 0, L.maxTens, true); int(raw, 'ones', 0, L.maxOnes, true); oneOf(raw, 'color', COLORS); break;
    case 'dots': int(raw, 'count', 0, L.maxDots, true); oneOf(raw, 'color', COLORS); break;
    case 'syllables': {
      const parts = strings(raw.parts, 'content.parts', L.maxSyllables, L.maxSyllableLength);
      if (parts.length === 0) throw new Reject('missingField', 'content.parts');
      if (!parts.every((p) => SYLLABLE.test(p))) throw new Reject('forbiddenContent', 'content.parts');
      break;
    }
    case 'wordCard': text(raw, 'text', L.maxText, true); text(raw, 'note', L.maxText); break;
    case 'process':
      if (strings(raw.steps, 'content.steps', L.maxProcessSteps, L.maxProcessStepText).length < 2) throw new Reject('outOfRange', 'content.steps');
      break;
    case 'column': {
      const rows = strings(raw.rows, 'content.rows', L.maxColumnRows, L.maxColumnWidth);
      if (rows.length === 0) throw new Reject('missingField', 'content.rows');
      if (!rows.every((r) => COLUMN_ROW.test(r))) throw new Reject('forbiddenContent', 'content.rows');
      if (raw.op !== undefined && raw.op !== null && !['+', '−', '×'].includes(raw.op)) throw new Reject('outOfRange', 'op');
      for (const k of ['carry', 'result']) {
        const v = text(raw, k, L.maxColumnWidth);
        if (v !== undefined && !COLUMN_MARKS.test(v)) throw new Reject('forbiddenContent', 'content.' + k);
      }
      break;
    }
    case 'timesRow':
      int(raw, 'factor', 1, L.maxTimesFactor, true); int(raw, 'mark', 1, 10);
      if (raw.hide !== undefined && raw.hide !== null && typeof raw.hide !== 'boolean') throw new Reject('badType', 'hide');
      break;
    case 'array': {
      const rows = int(raw, 'rows', 1, L.maxArray, true); int(raw, 'cols', 1, L.maxArray, true);
      const split = int(raw, 'split', 1, L.maxArray);
      if (split !== undefined && split >= rows) throw new Reject('outOfRange', 'split');
      oneOf(raw, 'color', COLORS);
      break;
    }
    case 'words': {
      const parts = strings(raw.parts, 'content.parts', L.maxWords, L.maxWordLength);
      if (parts.length === 0) throw new Reject('missingField', 'content.parts');
      if (!parts.every((p) => WORD.test(p))) throw new Reject('forbiddenContent', 'content.parts');
      if (!Array.isArray(raw.tags) || raw.tags.length !== parts.length) throw new Reject('badType', 'content.tags');
      if (!raw.tags.every((t) => WORD_TAGS.includes(t))) throw new Reject('outOfRange', 'content.tags');
      break;
    }
    // Tafel-Ausbau (14.12.2026). Reihenfolge der Prüfungen wie im Dart-Prüfer.
    case 'fraction': {
      const den = int(raw, 'den', 1, L.maxFractionParts, true);
      const num = int(raw, 'num', 0, den, true);
      int(raw, 'away', 0, num);
      const cut = int(raw, 'cut', 1, L.maxFractionCut) ?? 1;
      if (den * cut > L.maxFractionPieces) throw new Reject('outOfRange', 'cut');
      if (given(raw.pick) && !isBool(raw.pick)) throw new Reject('badType', 'pick');
      if (given(raw.label) && !isBool(raw.label)) throw new Reject('badType', 'label');
      oneOf(raw, 'shape', FRACTION_SHAPES);
      oneOf(raw, 'color', COLORS);
      break;
    }
    case 'numberLine': {
      const from = int(raw, 'from', 0, L.maxLineValue, true);
      const to = int(raw, 'to', 0, L.maxLineValue, true);
      if (to <= from || to - from > L.maxLineSpan) throw new Reject('outOfRange', 'to');
      const start = int(raw, 'start', from, to);
      if (given(raw.hops)) {
        if (!Array.isArray(raw.hops)) throw new Reject('badType', 'content.hops');
        if (raw.hops.length > L.maxLineHops) throw new Reject('outOfRange', 'content.hops');
        let at = start ?? from;
        for (const h of raw.hops) {
          if (!isInt(h)) throw new Reject('badType', 'content.hops');
          at += h;
          if (h === 0 || at < from || at > to) throw new Reject('outOfRange', 'content.hops');
        }
      }
      oneOf(raw, 'color', COLORS);
      break;
    }
    case 'money': {
      const cents = raw.cents;
      if (!given(cents)) throw new Reject('missingField', 'content.cents');
      if (!Array.isArray(cents)) throw new Reject('badType', 'content.cents');
      if (cents.length === 0 || cents.length > L.maxMoneyItems) throw new Reject('outOfRange', 'content.cents');
      for (const c of cents) {
        if (!isInt(c)) throw new Reject('badType', 'content.cents');
        if (!L.moneyCents.includes(c)) throw new Reject('outOfRange', 'content.cents');
      }
      break;
    }
    case 'bars': {
      const labels = strings(raw.labels, 'content.labels', L.maxBars, L.maxBarLabel);
      if (labels.length < 2) throw new Reject('outOfRange', 'content.labels');
      const values = raw.values;
      if (!Array.isArray(values) || values.length !== labels.length) throw new Reject('badType', 'content.values');
      for (const v of values) {
        if (!isInt(v)) throw new Reject('badType', 'content.values');
        if (v < 0 || v > L.maxBarValue) throw new Reject('outOfRange', 'content.values');
      }
      if (values.every((v) => v === 0)) throw new Reject('outOfRange', 'content.values');
      const unit = text(raw, 'unit', 4);
      if (unit !== undefined && !UNIT.test(unit)) throw new Reject('forbiddenContent', 'content.unit');
      oneOf(raw, 'style', BAR_STYLES);
      break;
    }
  }
}

/**
 * Zahl adressierbarer Teile eines Inhalts (wie `partCount` in Dart). Der
 * Prüfer begrenzt `part` bei highlight/pointAt/arrow – wie in Dart – nur mit
 * maxPart; diese Zählung dient Aufrufern (z. B. dem Erwachsenen-Probeanruf),
 * die nur auf tatsächlich vorhandene Teile zeigen wollen. Unbekannt: 0.
 */
export function boardPartCount(content) {
  if (!isObj(content)) return 0;
  const n = (v) => (Array.isArray(v) ? v.length : 0);
  const chars = (v) => (typeof v === 'string' ? v.length : 0);
  switch (content.kind) {
    case 'text': case 'wordCard': return 1;
    case 'math': return typeof content.text === 'string' ? (content.text.match(/\d+|[^\s\d]/g) || []).length : 0;
    case 'tens': return (content.tens || 0) + (content.ones || 0);
    case 'dots': return content.count || 0;
    case 'syllables': case 'words': return n(content.parts);
    case 'process': return n(content.steps);
    case 'column': return Math.max(0, ...(Array.isArray(content.rows) ? content.rows : []).map(chars), chars(content.carry), chars(content.result));
    case 'timesRow': return 10;
    case 'array': return content.rows || 0;
    case 'fraction': return content.den || 0;
    case 'numberLine': return n(content.hops) + 1;
    case 'money': return n(content.cents);
    case 'bars': return n(content.labels);
    default: return 0;
  }
}

function action(raw, ids, isLast, media) {
  const L = BOARD_LIMITS;
  if (!isObj(raw)) throw new Reject('badType', 'action');
  if (raw.type === undefined) throw new Reject('missingField', 'type');
  if (typeof raw.type !== 'string') throw new Reject('badType', 'type');
  const allowed = ACTION_KEYS[raw.type];
  if (!allowed) throw new Reject('unknownType', 'type');
  checkKeys(raw, allowed);
  int(raw, 'cue', 0, L.maxCue);
  switch (raw.type) {
    case 'write': id(raw, 'id'); content(raw.content); oneOf(raw, 'slot', SLOTS); return raw.id;
    case 'highlight': target(raw, 'target', ids); int(raw, 'part', 0, L.maxPart); oneOf(raw, 'color', COLORS); return null;
    case 'group':
      id(raw, 'id'); int(raw, 'groups', 1, L.maxGroups, true); int(raw, 'perGroup', 0, L.maxPerGroup, true);
      int(raw, 'pool', 0, L.maxPool); text(raw, 'label', L.maxText); return raw.id;
    case 'arrow':
      target(raw, 'from', ids); target(raw, 'to', ids); int(raw, 'fromPart', 0, L.maxPart);
      int(raw, 'toPart', 0, L.maxPart); text(raw, 'label', L.maxText); return null;
    case 'pointAt': target(raw, 'target', ids); int(raw, 'part', 0, L.maxPart); return null;
    case 'showGraphic': {
      const m = text(raw, 'mediaId', 64, true);
      if (!MEDIA.test(m)) throw new Reject('badId', 'mediaId');
      if (!media.has(m)) throw new Reject('mediaUnknown', 'mediaId');
      id(raw, 'id');
      const labels = raw.labels;
      if (labels !== undefined) {
        if (!Array.isArray(labels)) throw new Reject('badType', 'labels');
        if (labels.length > L.maxLabels) throw new Reject('outOfRange', 'labels');
        for (const l of labels) {
          if (!isObj(l)) throw new Reject('badType', 'labels');
          checkKeys(l, ['text', 'x', 'y'], 'labels.');
          text(l, 'text', L.maxChoiceText, true);
          for (const k of ['x', 'y']) {
            if (typeof l[k] !== 'number' || Number.isNaN(l[k])) throw new Reject('badType', 'labels.' + k);
            if (l[k] < 0 || l[k] > 1) throw new Reject('outOfRange', 'labels.' + k);
          }
        }
      }
      return raw.id;
    }
    case 'step': {
      const index = int(raw, 'index', 1, L.maxStep, true);
      const total = int(raw, 'total', 1, L.maxStep, true);
      if (index > total) throw new Reject('outOfRange', 'index');
      if (raw.clear !== undefined && typeof raw.clear !== 'boolean') throw new Reject('badType', 'clear');
      if (raw.keep !== undefined) {
        if (!Array.isArray(raw.keep) || raw.keep.length > L.maxElements) throw new Reject('badType', 'keep');
        if (!raw.keep.every((k) => typeof k === 'string' && ID.test(k))) throw new Reject('badId', 'keep');
      }
      text(raw, 'title', L.maxText);
      return null;
    }
    case 'ask': {
      if (!isLast) throw new Reject('askNotLast');
      const kind = oneOf(raw, 'answerKind', ANSWER);
      if (!kind) throw new Reject('missingField', 'answerKind');
      const choices = strings(raw.choices, 'choices', L.maxChoices, L.maxChoiceText);
      if (kind === 'choice' && choices.length < 2) throw new Reject('missingField', 'choices');
      id(raw, 'id');
      text(raw, 'question', L.maxQuestion, true);
      const e = raw.expected;
      if (e !== undefined && e !== null && typeof e !== 'boolean') {
        if (isInt(e)) { if (Math.abs(e) > 1000000) throw new Reject('outOfRange', 'expected'); }
        else if (typeof e === 'string') checkText(e, 'expected', L.maxText);
        else if (Array.isArray(e)) strings(e, 'expected', L.maxSyllables, L.maxSyllableLength);
        else throw new Reject('badType', 'expected');
      }
      return null;
    }
  }
  throw new Reject('unknownType', 'type');
}

/**
 * Prüft Bot-2s `boardActions[]` (ohne Hülle). Ungültige Aktionen werden
 * verworfen, gültige unverändert zurückgegeben. Issues enthalten nur Codes.
 */
export function validateBoardActions(actions, {knownIds = [], mediaIds = APPROVED_BOARD_MEDIA_IDS} = {}) {
  const L = BOARD_LIMITS;
  const reject = (code, field) => ({actions: [], issues: [{code, ...(field && {field})}]});
  let size;
  try { size = Buffer.byteLength(JSON.stringify(actions ?? null), 'utf8'); } catch { return reject('notJson'); }
  if (size > L.maxPayloadBytes) return reject('payloadTooLarge');
  if (!Array.isArray(actions)) return reject('badType', 'actions');
  if (actions.length === 0) return reject('emptyActions', 'actions');
  if (actions.length > L.maxActions) return reject('tooManyActions', 'actions');
  const ids = new Set(knownIds);
  const media = new Set(mediaIds);
  const createdBy = new Map();
  const out = [];
  const issues = [];
  let budget = 0;
  actions.forEach((raw, i) => {
    if (budget < 0) return;
    try {
      const created = action(raw, ids, i === actions.length - 1, media);
      budget += textLength(raw);
      if (budget > L.maxTextBudget) { budget = -1; return; }
      if (created) {
        const prev = createdBy.get(created);
        if (prev && prev !== raw.type) throw new Reject('duplicateId', 'id');
        createdBy.set(created, raw.type);
        if (!ids.has(created)) {
          if (ids.size >= L.maxElements) throw new Reject('boardFull');
          ids.add(created);
        }
      }
      if (raw.type === 'step' && raw.clear === true) {
        const keep = new Set(raw.keep || []);
        for (const k of [...ids]) if (!keep.has(k)) ids.delete(k);
        for (const k of [...createdBy.keys()]) if (!keep.has(k)) createdBy.delete(k);
      }
      out.push(raw);
    } catch (e) {
      if (!(e instanceof Reject)) throw e;
      issues.push({code: e.code, action: i, ...(e.field && {field: e.field})});
    }
  });
  if (budget < 0) return reject('textBudget', 'actions');
  return {actions: out, issues};
}

/** Prüft eine vollständige Hülle {schema, turnId, seq, actions}. */
export function validateBoardEnvelope(env, {lastSeq, seenTurns = new Set(), knownIds = [], mediaIds} = {}) {
  const reject = (code, field) => ({envelope: null, issues: [{code, ...(field && {field})}]});
  if (!isObj(env)) return reject('badType', 'envelope');
  for (const k of Object.keys(env)) if (!['schema', 'turnId', 'seq', 'actions'].includes(k)) return reject('unknownField', k);
  if (env.schema !== BOARD_SCHEMA) return reject('schemaVersion', 'schema');
  if (env.turnId === undefined) return reject('missingField', 'turnId');
  if (typeof env.turnId !== 'string' || !TURN.test(env.turnId)) return reject('badType', 'turnId');
  if (seenTurns.has(env.turnId)) return reject('duplicateTurn', 'turnId');
  if (env.seq === undefined) return reject('missingField', 'seq');
  if (!isInt(env.seq)) return reject('badType', 'seq');
  if (env.seq < 0 || env.seq > BOARD_LIMITS.maxSeq) return reject('outOfRange', 'seq');
  if (lastSeq !== undefined && env.seq <= lastSeq) return reject('staleSeq', 'seq');
  const r = validateBoardActions(env.actions, {knownIds, ...(mediaIds && {mediaIds})});
  if (r.actions.length === 0) return {envelope: null, issues: r.issues};
  return {envelope: {...env, actions: r.actions}, issues: r.issues};
}
