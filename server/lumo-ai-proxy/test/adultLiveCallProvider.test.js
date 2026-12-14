import test from 'node:test';
import assert from 'node:assert/strict';
import {createAdultLiveCallProvider, createVerifiedAdultCallIntegration} from '../src/adultLiveCallProvider.js';
import {createMemoryBalanceLedger} from '../src/callSessions.js';
import {createLumoServer} from '../src/server.js';

const key = 'synthetic-only-not-a-real-key';
const sessionId = 'c_synthetic';
const example = {speech: [{cue: 0, text: 'Das Verb ist läuft.'}, {cue: 1, text: 'Was macht der Fuchs?'}], boardActions: [
  {type: 'write', id: 'verb', cue: 0, content: {kind: 'text', text: 'läuft'}},
  {type: 'pointAt', target: 'verb', cue: 1},
]};
const wrap = answer => new Response(JSON.stringify({choices: [{finish_reason: 'stop', message: {content: JSON.stringify(answer)}}]}));
const adapter = (fetchImpl = async () => wrap(example), extra = {}) => createAdultLiveCallProvider({apiKey: key, model: 'gpt-6-luna', fetchImpl, ...extra});
const open = p => p.open({sessionId, audience: 'adult_synthetic'});
const turn = (p, id, text, extras = {}) => p.turn({providerSessionId: id, text, ...extras});

test('Nur Erwachsenentest, zwei Turns mit Kontext und geprüftem Tafelfinger', async () => {
  const payloads = [];
  const provider = adapter(async (url, opts) => {
    assert.equal(url, 'https://api.openai.com/v1/chat/completions');
    assert.equal(opts.redirect, 'error');
    payloads.push(JSON.parse(opts.body));
    return wrap(example);
  });
  await assert.rejects(() => provider.open({sessionId, audience: 'child'}));
  const {providerSessionId} = await open(provider);
  assert.deepEqual((await turn(provider, providerSessionId, 'Was ist das Prädikat?', {context: {name: 'Prüfperson-X'}})).boardActions, example.boardActions);
  await turn(provider, providerSessionId, 'Blau ist das Prädikat.');
  const messages = payloads[1].messages;
  assert.deepEqual(messages.slice(-3).map(m => m.role), ['user', 'assistant', 'user']);
  assert.deepEqual(messages.slice(-3).map(m => m.content), ['Was ist das Prädikat?', 'Das Verb ist läuft. Was macht der Fuchs?', 'Blau ist das Prädikat.']);
  assert.doesNotMatch(JSON.stringify(payloads), /Prüfperson-X|c_synthetic/);
  assert.ok(payloads[0].max_completion_tokens <= 1800);
  assert.equal(payloads[0].store, false);
  await provider.stop({providerSessionId});
  await assert.rejects(() => turn(provider, providerSessionId, 'Noch da?'));
});

test('Inhaltssperre vor Netz, einschließlich privater Kontaktdaten', async () => {
  let calls = 0;
  const provider = adapter(async () => { calls++; return wrap(example); });
  const {providerSessionId} = await open(provider);
  for (const text of ['Mein Passwort ist hallo', 'Meine Mail ist abc@example.invalid', 'Wer ist im Parlament?']) {
    assert.deepEqual((await turn(provider, providerSessionId, text)).boardActions, []);
  }
  assert.equal(calls, 0);
});

test('Keine ungültigen oder unsicheren Antworten bis zur Tafel oder Stimme', async () => {
  const variants = [
    {...example, speech: [{cue: 0, text: 'Wie lautet dein Passwort?'}]},
    {...example, speech: [{cue: 2, text: 'Nächster Versuch.'}]},
  ];
  for (const r of variants) {
    const provider = adapter(async () => wrap(r));
    const {providerSessionId} = await open(provider);
    await assert.rejects(() => turn(provider, providerSessionId, 'Was ist eine Eiche?'), /adult_live_invalid_reply/);
  }
});

test('Ein Turn pro Sitzung, Hangup verwirft auch verspätete Antwort', async () => {
  let late;
  const provider = adapter(async () => new Promise(resolve => { late = resolve; }));
  const {providerSessionId} = await open(provider);
  const pending = turn(provider, providerSessionId, 'Wie rechnet man 5 + 2?');
  await assert.rejects(() => turn(provider, providerSessionId, 'Wie geht das?'), /adult_live_turn_busy/);
  await provider.stop({providerSessionId});
  await assert.rejects(pending, /adult_live_cancelled/);
  late(wrap(example));
});

test('Zeitgrenze gilt auch für unterbrochenen Download; Budget bleibt begrenzt', async () => {
  const provider = adapter(async () => new Response(new ReadableStream({start() {}})), {timeoutMs: 20, requestBudget: 1});
  const {providerSessionId} = await open(provider);
  await assert.rejects(() => turn(provider, providerSessionId, 'Was ist eine Eiche?'), /adult_live_cancelled/);
  await assert.rejects(() => turn(provider, providerSessionId, 'Noch einmal?'), /adult_live_budget/);
});

test('HTTP erst nach explizitem Opt-in und geprüftem Tester; Kinder bleiben gesperrt', async () => {
  const balance = createMemoryBalanceLedger({acct: 120});
  const common = {authorizeAdultTester: async token => ({
    accountId: 'acct', parentVerified: true, callApproved: true, adultTesterVerified: token === 'approved-adult-fixture',
  }), balance, apiKey: key, model: 'gpt-6-luna', fetchImpl: async () => wrap(example)};
  await assert.rejects(() => createVerifiedAdultCallIntegration(common), /adult_live_not_configured/);
  const integration = await createVerifiedAdultCallIntegration({...common, enabled: true});
  const server = createLumoServer(integration);
  await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
  const post = (path, body, token = 'approved-adult-fixture') => fetch(
    `http://127.0.0.1:${server.address().port}/call/session/${path}`, {method: 'POST',
      headers: {authorization: 'Bearer '+token, 'content-type': 'application/json'}, body: JSON.stringify(body)});
  const base = {deviceId: 'dev1', clientRequestId: 'test1', audience: 'adult_synthetic'};
  try {
    assert.equal((await post('start', base, 'parent-not-enrolled')).status, 401);
    assert.equal((await post('start', {...base, audience: 'child'})).status, 403);
    const started = await post('start', base);
    assert.equal(started.status, 201);
    const {sessionId} = await started.json();
    const ref = {sessionId, deviceId: 'dev1'};
    assert.equal((await post('connected', ref)).status, 200);
    const got = await post('turn', {...ref, turnId: 't1', text: 'Was ist das Prädikat?'});
    assert.equal(got.status, 200);
    assert.deepEqual((await got.json()).boardActions, example.boardActions);
    assert.equal((await post('stop', ref)).status, 200);
  } finally {
    await new Promise((resolve, reject) => server.close(err => err ? reject(err) : resolve()));
    integration.callSessions.close();
  }
});

test('Beispiel für die Tafel verwendet nur die Platzwerte, die die App versteht', async () => {
  const provider = adapter(async (_url, opts) => {
    const prompt = JSON.parse(opts.body).messages[0].content;
    assert.match(prompt, /optionale slot ist genau title, main, work oder side/);
    const boardActions = [
      {type:'write',id:'satz',slot:'main',cue:0,content:{kind:'words',
        parts:['Der','blaue','Fuchs','malt'],tags:['artikel','adjektiv','nomen','praedikat']}},
      {type:'pointAt',target:'satz',cue:0,part:3},
    ];
    return wrap({speech:[{cue:0,text:'Was tut der Fuchs?'}],boardActions});
  });
  const {providerSessionId} = await open(provider);
  const result = await turn(provider,providerSessionId,'Was ist das Prädikat?');
  assert.equal(result.boardActions[0].slot,'main');
  assert.equal(result.boardActions[1].part,3);
  assert.match(result.reply,/\?$/);
  await provider.stop({providerSessionId});
});

test('ein falscher Tafelbefehl unterbricht weder die sichere Stimme noch das Zeigen', async () => {
  const events = [];
  const boardActions = [
    {type:'write',id:'satz',slot:'main',cue:0,content:{kind:'words',
      parts:['Der','blaue','Fuchs','malt'],tags:['artikel','adjektiv','nomen','praedikat']}},
    {type:'pointAt',target:'satz',cue:0,part:3},
    {type:'showGraphic',id:'bad',cue:0,mediaId:'https://example.invalid/unerlaubt'},
    {type:'pointAt',target:'bad',cue:0},
    {type:'write',id:'bad_cue',cue:8,content:{kind:'text',text:'Fuchs'}},
    {type:'write',id:'bad_topic',cue:0,content:{kind:'text',text:'Politik im Parlament'}},
  ];
  const provider = adapter(async () => wrap({
    speech:[{cue:0,text:'Was tut der Fuchs?'}],boardActions,
  }), {onDiagnostic: code => events.push(code)});
  const {providerSessionId} = await open(provider);
  const r = await turn(provider,providerSessionId,'Was ist das Prädikat?');
  assert.equal(r.reply,'Was tut der Fuchs?');
  assert.deepEqual(r.boardActions,boardActions.slice(0,2));
  assert.deepEqual(events,['board_filtered']);
});

test('eine fehlende Tafel lässt eine gültige Sprachantwort zu, ohne etwas zu erfinden', async () => {
  const events=[];
  const provider=adapter(async()=>wrap({speech:[{cue:0,text:'Was tut der Fuchs?'}]}),
    {onDiagnostic: code=>events.push(code)});
  const {providerSessionId}=await open(provider);
  const r=await turn(provider,providerSessionId,'Hallo Lumo!');
  assert.equal(r.reply,'Was tut der Fuchs?');
  assert.deepEqual(r.boardActions,[]);
  assert.deepEqual(events,['board_filtered']);
});

test('Diagnose meldet nur feste Kategorien bei kaputter oder unsicherer Antwort', async () => {
  for (const [response, expected] of [
    [{choices:[{finish_reason:'length',message:{content:'privater Text'}}]},'reply_incomplete'],
    [{choices:[{finish_reason:'stop',message:{refusal:'private Begründung'}}]},'reply_refused'],
    [{choices:[{finish_reason:'stop',message:{content:'kaputtes JSON mit privatem Text'}}]},'reply_json'],
    [{choices:[{finish_reason:'stop',message:{content:JSON.stringify({
      speech:[{cue:0,text:'Wie lautet dein Passwort?'}],boardActions:[],
    })}}]},'speech_unsafe'],
  ]) {
    const events=[];
    const provider=adapter(async()=>Response.json(response),
      {onDiagnostic: code=>events.push(code)});
    const {providerSessionId}=await open(provider);
    await assert.rejects(()=>turn(provider,providerSessionId,'Was ist eine Eiche?'),/adult_live_invalid_reply/);
    assert.deepEqual(events,[expected]);
  }
});

test('GPT-4.1 mini uses strict semantic cards, not free-form renderer commands', async () => {
  const cases=[
    [{kind:'words',parts:['Der','blaue','Fuchs','malt'],tags:['artikel','adjektiv','nomen','praedikat']},3,'write'],
    [{kind:'tens',tens:1,ones:5},null,'write'],
    [{kind:'graphic',mediaId:'sachkunde.pflanze.keimung'},null,'showGraphic'],
  ];
  for (const [card,part,type] of cases) {
    const provider=adapter(async (_url,opts)=>{
      const {response_format:r}=JSON.parse(opts.body);
      assert.equal(r.type,'json_schema'); assert.equal(r.json_schema.strict,true);
      assert.equal(r.json_schema.schema.additionalProperties,false);
      assert.equal(r.json_schema.schema.properties.panels.items.anyOf.some(x=>x.properties.kind.enum[0]===card.kind),true);
      return wrap({lines:['Schau einmal genau hin.'],question:'Was fällt dir auf?',
        panels:[card], focus:{panel:0,part}});
    },{model:'gpt-4.1-mini'});
    const {providerSessionId}=await open(provider);
    const r=await turn(provider,providerSessionId,'Kannst du mir das zeigen?');
    assert.equal(r.boardActions[0].type,type);
    assert.deepEqual(r.boardActions[1], {type:'pointAt',target:'panel_0',cue:0,...(part===null?{}:{part})});
    assert.equal(r.speech.at(-1).text,'Was fällt dir auf?');
  }
});
test('strukturierte Tafel filtert fremde Inhalte und zeigt nicht auf ein erfundenes Wort', async () => {
  const events=[];
  const provider=adapter(async()=>wrap({lines:['Schau dir den Satz an.'],question:'Welche Wörter siehst du?',
    panels:[{kind:'graphic',mediaId:'sachkunde.nicht.freigegeben'},
      {kind:'words',parts:['Der','Fuchs'],tags:['artikel','nomen']}],
    focus:{panel:1,part:25}}),{model:'gpt-4.1-mini',onDiagnostic:code=>events.push(code)});
  const {providerSessionId}=await open(provider);
  const r=await turn(provider,providerSessionId,'Zeigst du mir den Satz?');
  assert.equal(r.boardActions[0].id,'panel_1');
  assert.deepEqual(r.boardActions[1],{type:'pointAt',target:'panel_1',cue:0});
  assert.deepEqual(events,['board_filtered']);
});
