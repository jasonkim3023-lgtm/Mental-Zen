const {onCall,HttpsError}=require('firebase-functions/v2/https');
const {onSchedule}=require('firebase-functions/v2/scheduler');
const {onDocumentWritten}=require('firebase-functions/v2/firestore');
const {initializeApp}=require('firebase-admin/app');
const {getFirestore,Timestamp}=require('firebase-admin/firestore');
const {getAuth}=require('firebase-admin/auth');
const {getStorage}=require('firebase-admin/storage');
const {LanguageServiceClient}=require('@google-cloud/language');
const {risk,weekly,weekStartFor}=require('./logic');
initializeApp();
const db=getFirestore();
function uidOf(req){if(!req.auth)throw new HttpsError('unauthenticated','Sign in first.');return req.auth.uid;}
exports.analyzeSentiment=onCall(async req=>{
 const uid=uidOf(req), id=req.data?.entryId;
 if(typeof id!=='string'||! /^[A-Za-z0-9_-]{1,128}$/.test(id))throw new HttpsError('invalid-argument','Invalid entry id.');
 const profile=db.doc('users/'+uid), entry=profile.collection('entries').doc(id);
 const [p,e]=await Promise.all([profile.get(),entry.get()]);
 if(p.data()?.aiOptIn!==true)throw new HttpsError('permission-denied','AI is off.');
 if(!e.exists)throw new HttpsError('not-found','Entry missing.');
 const body=e.data().body,title=e.data().title||'';
 if(typeof body!=='string'||body.length<1||body.length>10000)throw new HttpsError('invalid-argument','Invalid entry.');
 if(risk(title+' '+body)||e.data().riskFlag===true)throw new HttpsError('failed-precondition','Safety check.');
 try {
  const [r]=await new LanguageServiceClient().analyzeSentiment({document:{type:'PLAIN_TEXT',content:body}});
  const score=r.documentSentiment?.score;
  if(typeof score!=='number'||!Number.isFinite(score)||Math.abs(score)>1)throw Error('Invalid score');
  await db.runTransaction(async tx=>{
   const [latestProfile,latestEntry]=await Promise.all([tx.get(profile),tx.get(entry)]);
   if(latestProfile.data()?.aiOptIn!==true||!latestEntry.exists||latestEntry.data().body!==body||latestEntry.data().title!==title)throw new HttpsError('failed-precondition','Entry or consent changed.');
   tx.update(entry,{aiScore:score});
  });
  return {score,method:'ai'};
 } catch(e){if(e instanceof HttpsError)throw e;throw new HttpsError('unavailable','Cloud analysis unavailable.');}
});
exports.weeklyInsights=onSchedule('every monday 08:00',async()=>{
 const end=new Date();end.setUTCHours(0,0,0,0);
 const start=new Date(end);start.setUTCDate(start.getUTCDate()-7);
 const key=start.toISOString().slice(0,10),until=end.toISOString().slice(0,10);
 // Profiles may be sparse; collection-group query includes users with check-ins.
 const snapshot=await db.collectionGroup('checkins').where('dayKey','>=',key).where('dayKey','<',until).get();
 const grouped=new Map();
 for(const doc of snapshot.docs){const parent=doc.ref.parent.parent;if(!parent)continue;const path=parent.path;if(!grouped.has(path))grouped.set(path,[]);grouped.get(path).push(doc.data());}
 for(const [path,days] of grouped){
  const user=db.doc(path), entries=await user.collection('entries').where('createdAt','>=',Timestamp.fromDate(start)).where('createdAt','<',Timestamp.fromDate(end)).get();
  const result=weekly(days);
  if(entries.docs.some(d=>risk((d.data().title||'')+' '+(d.data().body||'')))){result.summary='See crisis resources.';result.topPositiveTags=[];result.topNegativeTags=[];result.confidence='insufficient';}
  await user.collection('insights').doc(key).set({...result,weekStart:Timestamp.fromDate(start)});
 }
});
exports.deleteAccount=onCall(async req=>{
 const uid=uidOf(req);
 if(Date.now()/1000-req.auth.token.auth_time>600)throw new HttpsError('failed-precondition','Sign in again before deleting.');
 await getStorage().bucket().deleteFiles({prefix:'users/'+uid+'/'});
 await db.recursiveDelete(db.doc('users/'+uid));
 await getAuth().deleteUser(uid);
 return {deleted:true};
});


// Both triggers use the latest committed state and a deterministic document
// key, making repeated delivery safe. No external AI or journal text logging.
async function refreshWeek(uid,dayKey){
 const key=weekStartFor(dayKey);
 if(!key)return;
 const start=new Date(key+'T00:00:00Z'),end=new Date(start);
 end.setUTCDate(start.getUTCDate()+7);
 const until=end.toISOString().slice(0,10),profile=db.doc('users/'+uid);
 await db.runTransaction(async tx=>{
  const user=await tx.get(profile);
  if(!user.exists)return;
  const checks=await tx.get(profile.collection('checkins').where('dayKey','>=',key).where('dayKey','<',until));
  const entries=await tx.get(profile.collection('entries').where('createdAt','>=',Timestamp.fromDate(start)).where('createdAt','<',Timestamp.fromDate(end)));
  const result=weekly(checks.docs.map(d=>d.data()));
  if(entries.docs.some(d=>risk((d.data().title||'')+' '+(d.data().body||'')))){
   result.summary='See crisis resources.';result.topPositiveTags=[];result.topNegativeTags=[];result.confidence='insufficient';
  }
  tx.set(profile.collection('insights').doc(key),{...result,weekStart:Timestamp.fromDate(start)});
 });
}
exports.refreshCheckinInsights=onDocumentWritten('users/{uid}/checkins/{dayKey}',async e=>{
 await refreshWeek(e.params.uid,e.params.dayKey);
});
exports.refreshJournalInsights=onDocumentWritten('users/{uid}/entries/{entryId}',async e=>{
 const before=e.data?.before?.data(),after=e.data?.after?.data();
 // Server-only score updates do not trigger another weekly calculation.
 if(before&&after&&before.title===after.title&&before.body===after.body)return;
 const stamps=[before?.createdAt,after?.createdAt].filter(x=>x&&typeof x.toDate==='function');
 const days=[...new Set(stamps.map(x=>x.toDate().toISOString().slice(0,10)))];
 for(const day of days)await refreshWeek(e.params.uid,day);
});
