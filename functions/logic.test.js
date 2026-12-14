const {test}=require('node:test');
const assert=require('node:assert/strict');
const {risk,weekly}=require('./logic');
test('risk and weekly sparse',()=>{assert.equal(risk('I want to die.'),true);assert.equal(risk('I feel tired.'),false);assert.equal(weekly([]).summary,'Not enough signal yet');});
test('tag means are compared against days without tag',()=>{let w=weekly([{mood:5,tags:['sleep']},{mood:4,tags:['sleep']},{mood:1,tags:['exams']},{mood:2,tags:['exams']}]);assert.deepEqual(w.topPositiveTags,['sleep']);assert.deepEqual(w.topNegativeTags,['exams']);});

test('risk detection normalizes punctuation and case before analysis',()=>{
 assert.equal(risk('I WANT TO DIE!'),true);
 assert.equal(risk('I am thinking about self-harm.'),true);
 assert.equal(risk('I want to rest.'),false);
});
test('weekly safety override suppresses tag rankings even with enough samples',()=>{
 const result=weekly([
  {mood:5,tags:['sleep']},{mood:4,tags:['sleep']},
  {mood:1,tags:['exams'],note:'I want to die.'},{mood:2,tags:['exams']}
 ]);
 assert.equal(result.summary,'See crisis resources.');
 assert.deepEqual(result.topPositiveTags,[]);
 assert.deepEqual(result.topNegativeTags,[]);
 assert.equal(result.confidence,'insufficient');
});
test('tag correlations require observations on both sides',()=>{
 const result=weekly([{mood:5,tags:['sleep']},{mood:5,tags:['sleep']},{mood:4,tags:['sleep']},{mood:4,tags:['exercise']}]);
 assert.deepEqual(result.topPositiveTags,[]);
 assert.deepEqual(result.topNegativeTags,[]);
 assert.equal(result.summary,'Not enough signal yet');
});

test('week start is deterministic and invalid calendar dates fail closed',()=>{
 const {weekStartFor}=require('./logic');
 assert.equal(weekStartFor('2026-12-13'),'2026-12-07');
 assert.equal(weekStartFor('2026-12-14'),'2026-12-14');
 assert.equal(weekStartFor('2026-02-31'),null);
});
