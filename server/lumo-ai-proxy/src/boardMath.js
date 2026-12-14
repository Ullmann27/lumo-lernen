// Exaktes Nachrechnen von Rechnungen auf der Anruf-Tafel (nur ganze Zahlen).
// Wertet nie Code aus (kein eval): eigener kleiner Parser mit BigInt.
// Ergebnis ist immer nur 'open' | 'ok' | 'wrong', nie der Inhalt selbst.

const PLUS = new Set(['+']);
const MINUS = new Set(['-', '−']);
const TIMES = new Set(['×', '·']);
const DIVIDE = new Set(['÷', ':']);
const TOKEN = /\s+|\d+|[+\-−×·÷:()]/gy;

function tokenize(side) {
  const out = [];
  TOKEN.lastIndex = 0;
  let spaced = false;
  while (TOKEN.lastIndex < side.length) {
    const at = TOKEN.lastIndex;
    const m = TOKEN.exec(side);
    if (!m || m.index !== at) return null;
    const t = m[0];
    if (/^\s+$/.test(t)) { spaced = true; continue; }
    const prev = out.at(-1);
    // Tausendergruppen wie "1 000" oder "12 500": eine Zahl direkt nach einer
    // Zahl (nur Leerzeichen dazwischen) mit genau drei Ziffern.
    if (/^\d+$/.test(t) && prev?.num !== undefined) {
      if (!spaced || t.length !== 3) return null;
      prev.num = prev.num * 1000n + BigInt(t);
    } else {
      out.push(/^\d+$/.test(t) ? {num: BigInt(t)} : {op: t});
    }
    spaced = false;
  }
  return out;
}

/** Wertet eine Seite aus: Punkt vor Strich, Klammern, links nach rechts. */
function evaluate(side) {
  const tokens = tokenize(side);
  if (!tokens || tokens.length === 0) return null;
  let i = 0;
  const peek = () => tokens[i]?.op;
  function factor() {
    const t = tokens[i];
    if (!t) return null;
    if (t.num !== undefined) { i++; return t.num; }
    if (MINUS.has(t.op)) { i++; const v = factor(); return v === null ? null : -v; }
    if (t.op === '(') {
      i++;
      const v = expr();
      if (v === null || peek() !== ')') return null;
      i++;
      return v;
    }
    return null;
  }
  function term() {
    let v = factor();
    while (v !== null && (TIMES.has(peek()) || DIVIDE.has(peek()))) {
      const op = tokens[i++].op;
      const r = factor();
      if (r === null) return null;
      if (TIMES.has(op)) { v *= r; continue; }
      // Division nur ganzzahlig ohne Rest.
      if (r === 0n || v % r !== 0n) return null;
      v /= r;
    }
    return v;
  }
  function expr() {
    let v = term();
    while (v !== null && (PLUS.has(peek()) || MINUS.has(peek()))) {
      const op = tokens[i++].op;
      const r = term();
      if (r === null) return null;
      v = PLUS.has(op) ? v + r : v - r;
    }
    return v;
  }
  const value = expr();
  return value === null || i !== tokens.length ? null : value;
}

/**
 * Prüft eine math-Tafelzeile. 'open': keine vollständige Gleichung (kein `=`,
 * eine leere Seite, oder `?`/`_` als Lücke einer offenen Aufgabe). 'ok': alle
 * Seiten ergeben exakt dieselbe ganze Zahl. 'wrong': sonst (falsches Ergebnis,
 * Rest bei Division, Teilen durch 0 oder nicht lesbarer Ausdruck).
 */
export function checkBoardEquation(text) {
  if (typeof text !== 'string') return 'wrong';
  if (!text.includes('=') || /[?_]/.test(text)) return 'open';
  const sides = text.split('=');
  if (sides.some((s) => s.trim() === '')) return 'open';
  const values = sides.map(evaluate);
  if (values.some((v) => v === null)) return 'wrong';
  return values.every((v) => v === values[0]) ? 'ok' : 'wrong';
}

/**
 * Prüft das Ergebnis einer Stellenwerttafel (column). Nur ein vollständiges
 * Ergebnis aus Ziffern wird nachgerechnet: `+` addiert alle Zeilen, `−`
 * zieht die weiteren Zeilen von der ersten ab, `×` nur bei genau zwei Zeilen.
 * Ohne Rechenzeichen oder mit `_`/`?` bleibt es eine offene Aufgabe.
 */
export function checkBoardColumn(content) {
  const rows = content?.rows;
  const result = content?.result;
  if (typeof result !== 'string' || !/^\d+$/.test(result) || !Array.isArray(rows) ||
      rows.length === 0 || !rows.every((r) => typeof r === 'string' && /^\d+$/.test(r))) return 'open';
  const n = rows.map((r) => BigInt(r));
  let expected;
  if (content.op === '+') expected = n.reduce((a, b) => a + b, 0n);
  else if (content.op === '−') expected = n.slice(1).reduce((a, b) => a - b, n[0]);
  else if (content.op === '×' && n.length === 2) expected = n[0] * n[1];
  else return 'open';
  return expected === BigInt(result) ? 'ok' : 'wrong';
}

/** Urteil für einen Tafelinhalt; nur math und column werden nachgerechnet. */
export function checkBoardContent(content) {
  if (content?.kind === 'math') return checkBoardEquation(content.text);
  if (content?.kind === 'column') return checkBoardColumn(content);
  return 'open';
}
