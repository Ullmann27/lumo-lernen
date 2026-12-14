import test from 'node:test';
import assert from 'node:assert/strict';
import {mkdtempSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {TrialLedger} from './minutes.mjs';
function setup(t) {
  const dir=mkdtempSync(join(tmpdir(),'lumo-test-'));
  const path=join(dir,'synthetic.sqlite');
  t.after(()=>rmSync(dir,{recursive:true,force:true}));
  const open=()=>{const db=new TrialLedger(path);t.after(()=>db.close());return db;};
  return [open(),open];
}
test('9,99 ohne Bonus, beide Abos können 60 Minuten simulieren',t=>{
  const [db]=setup(t);
  assert.equal(db.setPlan('A','learn').available,0);
  assert.equal(db.simulatePack('A','r1').available,3600);
  assert.equal(db.setPlan('B','games').available,600);
  assert.equal(db.simulatePack('B','r2').available,4200);
});
test('Nur aktive Sekunden, Testzeit zuerst, Rest nach erneutem Öffnen',t=>{
  const [db,open]=setup(t);
  db.setPlan('A','games');db.simulatePack('A','r1');
  for(const state of ['pause','fault','setup','background'])
    assert.equal(db.record('A',state,state,90).available,4200);
  assert.equal(db.record('A','a','active',225).trial,375);
  assert.equal(open().record('A','b','active',390).paid,3585);
});
test('Kein zweiter Bonus bei Verlängerung, Tarifwechsel oder Reaktivierung',t=>{
  const [db]=setup(t);
  db.setPlan('A','games');db.record('A','a','active',100);
  assert.equal(db.setPlan('A','games').available,500);
  assert.equal(db.setPlan('A','learn').available,0);
  db.setPlan('A','inactive');
  assert.throws(()=>db.simulatePack('A','r'));
  assert.equal(db.setPlan('A','games').available,500);
});
test('Doppelte Ereignisse, fremder Beleg und Überziehung',t=>{
  const [db,open]=setup(t);const other=open();
  db.setPlan('A','learn');db.setPlan('B','games');
  db.simulatePack('A','r');
  assert.equal(other.simulatePack('A','r').available,3600);
  assert.throws(()=>other.simulatePack('B','r'));
  db.record('A','a','active',3600);
  assert.equal(other.record('A','a','active',3600).available,0);
  assert.throws(()=>other.record('A','a','active',1));
  assert.throws(()=>other.record('A','b','active',1));
  assert.throws(()=>db.record('A','c','active',-1));
  assert.equal(db.balance('A').available,0);
});
