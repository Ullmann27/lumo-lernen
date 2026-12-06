// Local operator harness for synthetic exercises. Not mounted on the child
// app proxy. No child voice, transcript, identifier or free model text crosses it.
const exercises = new Set(['times_table']);
const stages = new Map([['practice', 3], ['transfer', 4]]);
const observations = new Map([
  ['counted_one_by_one', 'skip_count'], ['single_group', 'separate_rows'],
  ['missed_row', 'build_from_known'], ['unsure', 'separate_rows'],
]);
const cues = new Map([
  ['skip_count', 'count_equal_steps'], ['separate_rows', 'point_each_row'],
  ['build_from_known', 'add_one_known_row'],
]);
const fields = ['version', 'exercise', 'factor', 'stage', 'observation'];
function exact(value, keys) {
  return value !== null && typeof value === 'object' && !Array.isArray(value)
    && Object.keys(value).length === keys.length && keys.every(k => Object.hasOwn(value, k));
}

export function parsePilotTurn(value) {
  if (!exact(value, fields) || value.version !== 1 || !exercises.has(value.exercise)
    || !Number.isInteger(value.factor) || value.factor < 1 || value.factor > 10
    || !stages.has(value.stage) || !observations.has(value.observation)) {
    throw new TypeError('Nur synthetische, freigegebene Pilotaufgaben sind erlaubt.');
  }
  return Object.freeze(Object.fromEntries(fields.map(k => [k, value[k]])));
}

export function createAdultTutorPilot({select, limit = 12} = {}) {
  if (!Number.isInteger(limit) || limit < 0 || limit > 100) throw new RangeError('Ungültiges Pilot-Kontingent.');
  if (select !== undefined && typeof select !== 'function') throw new TypeError('Ungültiger Pilot-Adapter.');
  let requestsRemaining = limit;
  return {
    get requestsRemaining() { return requestsRemaining; },
    async turn(request, signal) {
      const task = parsePilotTurn(request);
      let strategy = observations.get(task.observation);
      let source = 'offline';
      if (select && requestsRemaining > 0) {
        signal?.throwIfAborted();
        requestsRemaining--; // Reserve before awaiting: concurrency cannot overspend.
        try {
          const suggested = await select(task, signal);
          if (exact(suggested, ['strategy']) && cues.has(suggested.strategy)) {
            strategy = suggested.strategy;
            source = 'pilot';
          }
        } catch {
          // A failed request never speaks model text or falls back to another provider.
        }
      }
      signal?.throwIfAborted();
      return {version: 1, source, speechCue: cues.get(strategy),
        board: {kind: 'array', rows: stages.get(task.stage), cols: task.factor, mode: strategy}};
    },
  };
}

export function createOpenAiStrategySelector({apiKey, fetchImpl = globalThis.fetch}) {
  if (typeof apiKey !== 'string' || apiKey.length < 20 || /\s/.test(apiKey)) {
    throw new TypeError('Der private Erwachsenenpilot ist nicht konfiguriert.');
  }
  return async (request, signal) => {
    const task = parsePilotTurn(request);
    const response = await fetchImpl('https://api.openai.com/v1/responses', {
      method: 'POST', redirect: 'error', signal,
      headers: {authorization: `Bearer ${apiKey}`, 'content-type': 'application/json'},
      body: JSON.stringify({
        model: 'gpt-4.1-mini', store: false, max_output_tokens: 80,
        instructions: 'Select exactly one teaching strategy for the synthetic multiplication exercise. '
          + 'For a missed row try building from known rows; for counting dots one by one try counting in equal steps; '
          + 'for only one group try pointing at separate rows. Return no wording, answer or other actions.',
        input: JSON.stringify(task),
        text: {format: {type: 'json_schema', name: 'lumo_tutor_strategy', strict: true,
          schema: {type: 'object', additionalProperties: false, required: ['strategy'],
            properties: {strategy: {type: 'string', enum: [...cues.keys()]}}}}},
      }),
    });
    if (!response.ok) return null;
    const body = await response.json();
    if (body?.status !== 'completed' || !Array.isArray(body.output) || body.output.length !== 1) return null;
    const [item] = body.output;
    if (item?.type !== 'message' || !Array.isArray(item.content) || item.content.length !== 1) return null;
    const [payload] = item.content;
    if (payload?.type !== 'output_text' || typeof payload.text !== 'string' || payload.text.length > 128) return null;
    try {
      const value = JSON.parse(payload.text);
      return exact(value, ['strategy']) && cues.has(value.strategy) ? value : null;
    } catch { return null; }
  };
}
