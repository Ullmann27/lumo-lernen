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
