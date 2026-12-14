const risk = text => /\b(suicid[a-z]*|kill myself|end my life|want to die|hurt myself|harm myself|self harm|take my own life|don't want to live|do not want to live|better off dead)\b/.test((text.toLowerCase().replaceAll('’',"'").match(/[a-z]+(?:'[a-z]+)?/g)||[]).join(' '));
const mean = a => a.length ? a.reduce((x,y)=>x+y,0)/a.length : 0;
function weekly(days) {
 const avgMood=mean(days.map(d=>d.mood)), sampleSize=days.length;
 const effects=[...new Set(days.flatMap(d=>d.tags))].map(tag=>{
  const withTag=days.filter(d=>d.tags.includes(tag)), without=days.filter(d=>!d.tags.includes(tag));
  return {tag,difference:mean(withTag.map(d=>d.mood))-mean(without.map(d=>d.mood)),withCount:withTag.length,withoutCount:without.length};
 }).filter(e=>e.withCount>=2&&e.withoutCount>=2&&Math.abs(e.difference)>=.2).sort((a,b)=>b.difference-a.difference||a.tag.localeCompare(b.tag));
 const safe=!days.some(d=>risk(d.note||'')); const enough=safe&&sampleSize>=4&&effects.length;
 return {avgMood,sampleSize,topPositiveTags:enough?effects.filter(e=>e.difference>0).slice(0,2).map(e=>e.tag):[],topNegativeTags:enough?effects.filter(e=>e.difference<0).slice(-2).reverse().map(e=>e.tag):[],summary:days.some(d=>risk(d.note||''))?'See crisis resources.':enough?'Some tags appear alongside higher or lower moods; this is an association, not a cause.':'Not enough signal yet',method:'baseline',confidence:enough?(sampleSize>=7?'moderate':'low'):'insufficient'};
}
module.exports={risk,weekly};

/** Monday UTC key; invalid date strings are rejected instead of normalized. */
function weekStartFor(dayKey) {
 if(typeof dayKey!=='string'||!/^\d{4}-\d{2}-\d{2}$/.test(dayKey))return null;
 const date=new Date(dayKey+'T00:00:00Z');
 if(!Number.isFinite(date.getTime())||date.toISOString().slice(0,10)!==dayKey)return null;
 date.setUTCDate(date.getUTCDate()-((date.getUTCDay()+6)%7));
 return date.toISOString().slice(0,10);
}
module.exports.weekStartFor=weekStartFor;
