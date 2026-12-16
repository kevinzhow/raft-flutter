import {test} from 'node:test';
import assert from 'node:assert/strict';
import {splitOutput} from '../lib/tailwind.mjs';
import * as cascade from '../lib/cascade.mjs';
test('conditional theme preserves disjunctive atoms',()=>{
 const result=splitOutput('@media (height <= 600px), (width < 768px) and (max-device-height: 699.98px) { :root { --control-height: 20px; } }');
 assert.deepEqual(result.conditionalThemeVars[0].atoms,['any:height<=600|width<768&device-height<=699.98']);
});
test('state witnesses activate each short-head alternative including screen height',()=>{
 for(const atoms of [['any:height<=600|width<768&device-height<=699.98'],['device-height<=699.98']]){
  const states=cascade.statesFor(atoms);
  assert.ok(atoms.every(a=>cascade.atomMatches(a,states)));
 }
});
