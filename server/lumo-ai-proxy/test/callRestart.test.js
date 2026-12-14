import test from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import {createCallSessionService, createMemoryBalanceLedger, createMockCallProvider} from '../src/callSessions.js';

test('Neustart schließt alte Anrufe vor der ersten Anfrage und bucht keine Ausfallzeit', async () => {
  const root = await mkdtemp(join(tmpdir(), 'lumo-restart-'));
  let service;
  try {
    let now = 100_000;
    const accountId = 'adult_synthetic_restart';
    const balance = createMemoryBalanceLedger({[accountId]: 60});
    const provider = createMockCallProvider();
    const options = {dbPath: join(root,'calls.sqlite'), balance, provider, syntheticAdultEnabled:true, now:() => now};
    const request = {accountId, deviceId:'device1', audience:'adult_synthetic', clientRequestId:'start1'};
    service = await createCallSessionService(options);
    const {sessionId} = await service.start(request);
    const key = {accountId, deviceId:request.deviceId, sessionId};
    await service.connected(key);
    now += 3_500;
    await service.heartbeat({...key, seq:1, phase:'listening'});
    service.close(); service = null;
    now += 10_000; // weniger als Timeout; darf nicht an den alten Anruf gehen
    service = await createCallSessionService(options);
    assert.equal(provider.calls.audioOpen.size,0);
    const stopped = await service.status(key);
    assert.equal(stopped.state,'ended');
    assert.equal(stopped.endReason,'server_stop');
    assert.equal(stopped.billedSeconds,3);
    assert.equal((await balance.verifiedBalance(accountId)).availableSeconds,57);
    const next = await service.start({...request, clientRequestId:'start2'});
    assert.notEqual(next.sessionId,sessionId);
    service.close(); service = null;
    service = await createCallSessionService(options);
    assert.equal((await service.status({...key, sessionId:next.sessionId})).billedSeconds,0);
    assert.equal(provider.calls.stop,1);
    assert.equal(balance.posted.size,1);
  } finally {
    service?.close();
    await rm(root,{recursive:true,force:true});
  }
});
