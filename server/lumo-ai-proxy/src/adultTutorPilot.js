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

// A single authored adult fixture. Its ID identifies the exercise, not a person.
const fiveByFour = Object.freeze({
  version: 1, exercise: 'times_table', taskId: 'adult-fixture-5x4',
  groups: 5, itemsPerGroup: 4,
});
const groupModes = new Map([
  ['group_count', 'outline_groups'],
  ['items_per_group', 'highlight_one_group'],
]);
const fiveByFourTimeoutMs = 250;

async function boundedGroupChoice(select, input, signal) {
  const controller = new AbortController();
  const abort = () => controller.abort();
  signal?.addEventListener('abort', abort, {once: true});
  const timer = setTimeout(abort, fiveByFourTimeoutMs);
  try {
    const stopped = new Promise(resolve =>
      controller.signal.addEventListener('abort', () => resolve(null), {once: true}));
    const suggestion = await Promise.race([
      stopped,
      Promise.resolve().then(() => controller.signal.aborted
        ? null : select(input, controller.signal)),
    ]);
    if (!exact(suggestion, ['mode'])) return null;
    const mode = suggestion.mode;
    return [...groupModes.values()].includes(mode) ? mode : null;
  } catch {
    return null;
  } finally {
    clearTimeout(timer);
    signal?.removeEventListener('abort', abort);
  }
}

export function createAdultTutorPilot({select, selectFiveByFour, limit = 12} = {}) {
  if (!Number.isInteger(limit) || limit < 0 || limit > 100) throw new RangeError('Ungültiges Pilot-Kontingent.');
  if ([select, selectFiveByFour].some(adapter => adapter !== undefined && typeof adapter !== 'function')) {
    throw new TypeError('Ungültiger Pilot-Adapter.');
  }
  let requestsRemaining = limit;
  return {
    get requestsRemaining() { return requestsRemaining; },
    // Direct operator-only entry. The existing HTTP sandbox and OpenAI adapter
    // do not call this entry or supply its separate selector.
    startFiveByFour(binding) {
      const keys = Object.keys(fiveByFour);
      if (!exact(binding, keys) || !keys.every(key => binding[key] === fiveByFour[key])) {
        throw new TypeError('Unbekannte synthetische Aufgabenbindung.');
      }
      const {taskId, groups, itemsPerGroup} = fiveByFour;
      let step = 'clarify';
      return {
        async turn(request, signal) {
          signal?.throwIfAborted();
          if (step === 'done' || !exact(request, ['taskId', 'step', 'observation'])
            || request.taskId !== taskId || request.step !== step
            || (step === 'clarify' ? request.observation !== 'counts_unclear'
              : !groupModes.has(request.observation))) {
            throw new TypeError('Aufgabe oder Turn stimmt nicht mit dem Pilotstand überein.');
          }
          if (step === 'clarify') {
            step = 'visualize';
            return {version: 1, taskId, step: 'clarify', complete: false,
              speechCue: 'ask_group_count_or_group_contents',
              choices: [...groupModes.keys()],
              board: {kind: 'expression', groups, itemsPerGroup}};
          }

          step = 'done'; // Consume before awaiting, including on abort or timeout.
          const observation = request.observation;
          let mode = groupModes.get(observation);
          let source = 'offline';
          if (selectFiveByFour && requestsRemaining > 0) {
            requestsRemaining--;
            const suggestion = await boundedGroupChoice(selectFiveByFour,
              Object.freeze({taskId, observation}), signal);
            if (suggestion !== null) {
              mode = suggestion;
              source = 'pilot';
            }
          }
          signal?.throwIfAborted();
          return {version: 1, taskId, step: 'visualize', complete: true, source,
            speechCue: 'point_to_groups_and_contents',
            board: {kind: 'equal_groups', groups, itemsPerGroup, mode}};
        },
      };
    },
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
