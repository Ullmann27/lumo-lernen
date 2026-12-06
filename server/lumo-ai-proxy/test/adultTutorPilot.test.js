import test from 'node:test';
import assert from 'node:assert/strict';
import {createAdultTutorPilot, createOpenAiStrategySelector, parsePilotTurn} from '../src/adultTutorPilot.js';

const sample = {version: 1, exercise: 'times_table', factor: 5, stage: 'practice', observation: 'counted_one_by_one'};
test('only bounded, synthetic exercise data enters the pilot', () => {
  assert.deepEqual(parsePilotTurn(sample), sample);
  for (const invalid of [{...sample, transcript: 'private'}, {...sample, userId: 'private'},
    {...sample, factor: '5'}, {...sample, factor: 11}, {...sample, observation: 'anything'}, null]) {
    assert.throws(() => parsePilotTurn(invalid), TypeError);
  }
});
test('the reply is a verified board, never model-provided text or the answer', async () => {
  const pilot = createAdultTutorPilot({select: async () => ({strategy: 'skip_count', text: 'not permitted'}), limit: 1});
  const result = await pilot.turn(sample);
  assert.equal(result.source, 'offline');
  assert.deepEqual(result.board, {kind: 'array', rows: 3, cols: 5, mode: 'skip_count'});
  assert.equal(Object.hasOwn(result, 'answer'), false);
  assert.equal(Object.hasOwn(result, 'text'), false);
  assert.equal(result.speechCue, 'count_equal_steps');
});
test('concurrent requests cannot exceed the hard budget', async () => {
  let requested = 0;
  const pilot = createAdultTutorPilot({limit: 2, select: async () => {requested++; return {strategy: 'build_from_known'};}});
  const results = await Promise.all(Array.from({length: 7}, () => pilot.turn(sample)));
  assert.equal(requested, 2);
  assert.equal(results.filter(x => x.source === 'pilot').length, 2);
  assert.equal(results.filter(x => x.source === 'offline').length, 5);
  assert.equal(pilot.requestsRemaining, 0);
});
test('the optional OpenAI selector keeps input and output to a structured strategy', async () => {
  const select = createOpenAiStrategySelector({apiKey: 'fixture-only-not-a-real-key', fetchImpl: async (url, opts) => {
    assert.equal(url, 'https://api.openai.com/v1/responses');
    const body = JSON.parse(opts.body);
    assert.equal(body.store, false);
    assert.deepEqual(JSON.parse(body.input), sample);
    assert.equal(body.text.format.strict, true);
    assert.deepEqual(body.text.format.schema.required, ['strategy']);
    return {ok: true, json: async () => ({status: 'completed', output: [{type: 'message', content: [{type: 'output_text', text: '{"strategy":"skip_count"}'}]}]})};
  }});
  assert.deepEqual(await select(sample), {strategy: 'skip_count'});
});

const binding = Object.freeze({
  version: 1, exercise: 'times_table', taskId: 'adult-fixture-5x4',
  groups: 5, itemsPerGroup: 4,
});
const clarify = {taskId: binding.taskId, step: 'clarify', observation: 'counts_unclear'};
const visualize = {taskId: binding.taskId, step: 'visualize', observation: 'items_per_group'};

test('5 × 4 moves from a clarification on the bound expression to a safe groups board', async () => {
  const seen = [];
  const pilot = createAdultTutorPilot({limit: 1, selectFiveByFour: async input => {
    seen.push(input);
    return {mode: 'highlight_one_group'};
  }});
  const call = pilot.startFiveByFour(binding);
  assert.deepEqual(await call.turn(clarify), {
    version: 1, taskId: binding.taskId, step: 'clarify', complete: false,
    speechCue: 'ask_group_count_or_group_contents', choices: ['group_count', 'items_per_group'],
    board: {kind: 'expression', groups: 5, itemsPerGroup: 4},
  });
  assert.equal(seen.length, 0);
  assert.equal(pilot.requestsRemaining, 1);
  assert.deepEqual(await call.turn(visualize), {
    version: 1, taskId: binding.taskId, step: 'visualize', complete: true, source: 'pilot',
    speechCue: 'point_to_groups_and_contents',
    board: {kind: 'equal_groups', groups: 5, itemsPerGroup: 4, mode: 'highlight_one_group'},
  });
  assert.deepEqual(seen, [{taskId: binding.taskId, observation: 'items_per_group'}]);
  await assert.rejects(call.turn(visualize), TypeError);
});

test('the fixed binding rejects swapped factors, foreign identifiers, text and wrong turn order', async () => {
  const pilot = createAdultTutorPilot({selectFiveByFour: async () => assert.fail('must not call')});
  assert.throws(() => parsePilotTurn(binding), TypeError); // existing endpoint remains v1-only
  for (const bad of [null, {...binding, taskId: 'stale'}, {...binding, groups: 4, itemsPerGroup: 5},
    {...binding, answer: 20}, {...binding, transcript: 'private'}]) {
    assert.throws(() => pilot.startFiveByFour(bad), TypeError);
  }
  const call = pilot.startFiveByFour(binding);
  for (const bad of [visualize, {...clarify, taskId: 'stale'}, {...clarify, observation: 'group_count'},
    {...clarify, text: 'private'}]) {
    await assert.rejects(call.turn(bad), TypeError);
  }
  await call.turn(clarify);
  for (const bad of [clarify, {...visualize, taskId: 'stale'}, {...visualize, observation: 'counts_unclear'},
    {...visualize, userId: 'private'}]) {
    await assert.rejects(call.turn(bad), TypeError);
  }
  assert.equal(pilot.requestsRemaining, 12);
});

test('unknown strategies and replies carrying text, an answer or dimensions fall back locally', async () => {
  for (const suggest of [() => ({mode: 'make_up_a_board'}),
    () => ({mode: 'highlight_one_group', text: 'solution', answer: 20}),
    () => ({mode: 'highlight_one_group', groups: 4, itemsPerGroup: 5}),
    () => { throw new Error('provider failure'); }]) {
    const call = createAdultTutorPilot({selectFiveByFour: suggest}).startFiveByFour(binding);
    await call.turn(clarify);
    const result = await call.turn({...visualize, observation: 'group_count'});
    assert.deepEqual(result, {
      version: 1, taskId: binding.taskId, step: 'visualize', complete: true, source: 'offline',
      speechCue: 'point_to_groups_and_contents',
      board: {kind: 'equal_groups', groups: 5, itemsPerGroup: 4, mode: 'outline_groups'},
    });
  }
});

test('a duplicate while waiting for the fake provider neither starts a new call nor emits a board', async () => {
  let finish;
  const result = new Promise(resolve => { finish = resolve; });
  let requests = 0;
  const pilot = createAdultTutorPilot({limit: 1, selectFiveByFour: () => { requests++; return result; }});
  const first = pilot.startFiveByFour(binding);
  const second = pilot.startFiveByFour(binding);
  await first.turn(clarify);
  await second.turn(clarify);
  const pending = first.turn(visualize);
  await assert.rejects(first.turn(visualize), TypeError);
  assert.equal((await second.turn(visualize)).source, 'offline');
  assert.equal(pilot.requestsRemaining, 0);
  finish({mode: 'outline_groups'});
  assert.equal((await pending).source, 'pilot');
  assert.equal(requests, 1);
});

test('abort discards a late provider result and permanently consumes the visual turn', async () => {
  const controller = new AbortController();
  let started;
  const entered = new Promise(resolve => { started = resolve; });
  let respond;
  const reply = new Promise(resolve => { respond = resolve; });
  const call = createAdultTutorPilot({selectFiveByFour: (_, signal) => {
    started(signal);
    return reply;
  }}).startFiveByFour(binding);
  await call.turn(clarify);
  const pending = call.turn(visualize, controller.signal);
  const providerSignal = await entered;
  controller.abort();
  respond({mode: 'outline_groups'});
  await assert.rejects(pending, {name: 'AbortError'});
  assert.equal(providerSignal.aborted, true);
  await assert.rejects(call.turn(visualize), TypeError);
});

test('provider deadline falls back even when the fake ignores abort', {timeout: 2000}, async () => {
  let providerSignal;
  const call = createAdultTutorPilot({selectFiveByFour: (_, signal) => {
    providerSignal = signal;
    return new Promise(() => {});
  }}).startFiveByFour(binding);
  await call.turn(clarify);
  const result = await call.turn(visualize);
  assert.equal(providerSignal.aborted, true);
  assert.equal(result.source, 'offline');
  assert.deepEqual(result.board,
    {kind: 'equal_groups', groups: 5, itemsPerGroup: 4, mode: 'highlight_one_group'});
});

test('the existing selector is never used for the new fixture', async () => {
  let legacyCalls = 0;
  const pilot = createAdultTutorPilot({select: () => { legacyCalls++; return {strategy: 'skip_count'}; }});
  const call = pilot.startFiveByFour(binding);
  await call.turn(clarify);
  assert.equal((await call.turn(visualize)).source, 'offline');
  assert.equal(legacyCalls, 0);
  await pilot.turn(sample);
  assert.equal(legacyCalls, 1);
});
