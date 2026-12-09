import test from 'node:test';
import assert from 'node:assert/strict';
import { createPrivateAdultQaGrants } from '../src/privateAdultQaGrants.js';

const provision = { accountId: 'adultqa_heinz_fixture', deviceId: 'dev_fold_fixture',
  speechConsentVerified: true };
const start = { method: 'POST', path: '/call/session/start', deviceId: provision.deviceId,
  audience: 'adult_synthetic', clientRequestId: 'req_1' };
const connected = { method: 'POST', path: '/call/session/connected',
  deviceId: provision.deviceId, sessionId: 'call_fixture' };
const speech = { ...connected, path: '/call/session/speech' };

function setup() {
  let ms = 100;
  const guard = createPrivateAdultQaGrants({enabled: true, now: () => ms,
    inviteTtlMs: 1000, grantTtlMs: 2000});
  return {guard, tick(delta) { ms += delta; }, clockBack(delta) { ms -= delta; }};
}
const exchange = (guard, invite, fields = {}) => guard.redeem({
  inviteCode: invite.code, deviceId: provision.deviceId, audience: 'adult_synthetic', ...fields,
});
const initial = (guard, opts = {}) => {
  const invite = guard.operator.issueInvite({...provision, ...opts});
  const redeemed = exchange(guard, invite);
  assert.match(redeemed.bearer, /^lumoqa1\.[A-Za-z0-9_-]{43}$/);
  return {...invite, ...redeemed};
};
const bind = (guard, bearer, fields = {}) => guard.operator.bindStartedSession({
  bearer, deviceId: provision.deviceId, clientRequestId: start.clientRequestId,
  sessionId: connected.sessionId, ...fields,
});

test('fail closed when disabled or outside synthetic private tester namespace', () => {
  const off = createPrivateAdultQaGrants();
  assert.throws(() => off.operator.issueInvite(provision), /adult_qa_disabled/);
  assert.equal(exchange(off, {code: 'anything'}), null);
  const {guard} = setup();
  assert.throws(() => guard.operator.issueInvite({...provision, accountId: 'family_prod'}), /adult_qa_invalid_invite/);
  assert.throws(() => guard.operator.issueInvite({...provision, audience: 'child'}), /adult_qa_invalid_invite/);
  assert.equal(guard.authorizeCall('standard-family-bearer', start), null);
});

test('one-use out-of-band invite, bound to intended adult test device', () => {
  const {guard} = setup();
  const i = guard.operator.issueInvite(provision);
  assert.match(i.code, /^lumoinvite1\.[A-Za-z0-9_-]{43}$/);
  assert.equal(exchange(guard, i, {deviceId: 'someone_else'}), null);
  assert.equal(exchange(guard, i, {audience: 'child'}), null);
  assert.equal(exchange(guard, i, {inviteCode: i.code+'x'}), null);
  const g = exchange(guard, i);
  assert.ok(g);
  assert.equal(exchange(guard, i), null);
  assert.equal(guard.authorizeCall(i.code, start), null);
  assert.throws(() => guard.operator.issueInvite(provision), /adult_qa_existing_grant/);
});

test('request-scoped verifier: atomically reserve one start, then bind server-issued session', () => {
  const {guard} = setup();
  const {bearer} = initial(guard);
  assert.equal(guard.authorizeCall(bearer), null);
  assert.equal(guard.authorizeCall(bearer, {...start, audience: 'child'}), null);
  assert.equal(guard.authorizeCall(bearer, {...start, path: '/v1/billing/purchases'}), null);
  assert.equal(guard.authorizeCall(bearer, {...start, path: '/admin/delete'}), null);
  assert.equal(guard.authorizeCall(bearer, {...start, deviceId: 'dev_other'}), null);
  assert.equal(guard.authorizeCall(bearer, speech), null);
  assert.equal(bind(guard, bearer), false); // cannot attach arbitrary session before reserving
  const identity = guard.authorizeCall(bearer, start);
  assert.deepEqual(identity, {accountId: provision.accountId, parentVerified: true,
    adultTesterVerified: true, callApproved: true, speechConsentVerified: true});
  assert.equal(guard.authorizeCall(bearer, {...start, clientRequestId: 'new_req'}), null);
  assert.deepEqual(guard.authorizeCall(bearer, start), identity);
  assert.equal(bind(guard, bearer, {clientRequestId: 'new_req'}), false);
  assert.equal(bind(guard, bearer), true);
  assert.equal(bind(guard, bearer), true);
  assert.equal(bind(guard, bearer, {sessionId: 'other_session'}), false);
  assert.equal(guard.authorizeCall(bearer, {...speech, sessionId: 'other_session'}), null);
  assert.equal(guard.authorizeCall(bearer, {...speech, method: 'GET'}), null);
  assert.deepEqual(guard.authorizeCall(bearer, speech), identity);
  assert.deepEqual(guard.authorizeCall(bearer, {...speech, method: 'GET', path: '/call/session/status'}), identity);
});

test('authority and speech consent separate, test identity cannot enter another scope', () => {
  const {guard} = setup();
  const {bearer} = initial(guard, {speechConsentVerified: false});
  assert.equal(guard.authorizeCall(bearer, start).speechConsentVerified, false);
  assert.equal(bind(guard, bearer), true);
  assert.ok(guard.authorizeCall(bearer, connected));
  assert.equal(guard.authorizeCall(bearer, speech), null);
});

test('expired and revoked invites/bearers are never accepted; no time rollback', () => {
  const {guard,tick,clockBack} = setup();
  const i = guard.operator.issueInvite(provision);
  tick(1000);
  assert.equal(exchange(guard, i), null);
  const g = initial(guard);
  assert.ok(guard.authorizeCall(g.bearer, start));
  tick(2000);
  assert.equal(guard.authorizeCall(g.bearer, start), null);
  clockBack(1000);
  assert.equal(guard.authorizeCall(g.bearer, start), null);
  const fresh = initial(guard);
  assert.equal(guard.operator.revoke(fresh.inviteId), true);
  assert.equal(guard.authorizeCall(fresh.bearer, start), null);
  const pending = guard.operator.issueInvite(provision);
  assert.equal(guard.operator.revoke(pending.inviteId), true);
  assert.equal(exchange(guard, pending), null);
});

test('trusted end consumes the bearer only for the bound session', () => {
  const {guard} = setup();
  const g = initial(guard);
  assert.ok(guard.authorizeCall(g.bearer, start));
  assert.equal(bind(guard, g.bearer), true);
  assert.equal(guard.operator.finishSession({...connected, bearer: g.bearer, sessionId: 'other'}), false);
  assert.ok(guard.authorizeCall(g.bearer, speech));
  assert.equal(guard.operator.finishSession({...connected, bearer: g.bearer}), true);
  assert.equal(guard.authorizeCall(g.bearer, start), null);
  assert.equal(guard.authorizeCall(g.bearer, speech), null);
});
