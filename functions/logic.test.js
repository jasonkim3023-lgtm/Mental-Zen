const {test}=require('node:test');
const assert=require('node:assert/strict');
const {risk,weekly}=require('./logic');
test('risk and weekly sparse',()=>{assert.equal(risk('I want to die.'),true);assert.equal(risk('I feel tired.'),false);assert.equal(weekly([]).summary,'Not enough signal yet');});
test('tag means are compared against days without tag',()=>{let w=weekly([{mood:5,tags:['sleep']},{mood:4,tags:['sleep']},{mood:1,tags:['exams']},{mood:2,tags:['exams']}]);assert.deepEqual(w.topPositiveTags,['sleep']);assert.deepEqual(w.topNegativeTags,['exams']);});
