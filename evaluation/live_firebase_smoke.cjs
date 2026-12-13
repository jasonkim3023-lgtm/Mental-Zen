// Live Firebase smoke test: synthetic temporary accounts only. No tokens or passwords printed.
const fs=require('node:fs');
const crypto=require('node:crypto');
const cfg=JSON.parse(fs.readFileSync('android/app/google-services.json','utf8'));
const project=cfg.project_info.project_id,key=cfg.client[0].api_key[0].current_key;
const idBase='https://identitytoolkit.googleapis.com/v1/accounts:';
const dbBase='https://firestore.googleapis.com/v1/projects/'+project+'/databases/(default)/documents/';
const results=[], accounts=[], created=[];
async function request(url,method='GET',body,token){
 const res=await fetch(url,{method,headers:{'Content-Type':'application/json',...(token?{Authorization:'Bearer '+token}:{})},...(body?{body:JSON.stringify(body)}:{})});
 const data=await res.json().catch(()=>({}));
 return {status:res.status,data};
}
function verify(name,r,success){const pass=success?r.status>=200&&r.status<300:r.status===403||r.status===401;results.push({name,status:r.status,pass});console.log((pass?'PASS ':'FAIL ')+name+' HTTP '+r.status);}
async function signup(){
 const email='mentalzen-smoke-'+crypto.randomUUID()+'@example.test',password=crypto.randomBytes(20).toString('base64url')+'!a1';
 const r=await request(idBase+'signUp?key='+key,'POST',{email,password,returnSecureToken:true});
 verify('Temporary email account created',r,true);
 if(!r.data.idToken)throw Error('Could not create test account: '+(r.data.error?.message||r.status));
 const account={uid:r.data.localId,token:r.data.idToken,email,password};accounts.push(account);return account;
}
const field=value=>({stringValue:value}),num=value=>({integerValue:String(value)}),ts=()=>({timestampValue:new Date().toISOString()});
(async()=>{
 try{
 const a=await signup(), b=await signup();
 const auth=await request(idBase+'signInWithPassword?key='+key,'POST',{email:a.email,password:a.password,returnSecureToken:true});
 verify('Sign in to owned test account',auth,true);
 const path='users/'+a.uid+'/checkins/2026-12-13';
 const fields={dayKey:field('2026-12-13'),mood:num(4),tags:{arrayValue:{values:[field('sleep')]}},note:field('Synthetic integration test'),createdAt:ts()};
 const write=await request(dbBase+path,'PATCH',{fields},a.token);
 verify('Owner writes valid mood',write,true);if(write.status===200)created.push([path,a.token]);
 verify('Owner reads own mood',await request(dbBase+path,'GET',null,a.token),true);
 verify('Other account cannot read mood',await request(dbBase+path,'GET',null,b.token),false);
 verify('Other account cannot update mood',await request(dbBase+path,'PATCH',{fields},b.token),false);
 verify('Unauthenticated user cannot read mood',await request(dbBase+path),false);
 verify('Out-of-range mood rejected',await request(dbBase+path,'PATCH',{fields:{...fields,mood:num(6)}},a.token),false);
 const entry='users/'+a.uid+'/entries/synthetic-smoke';
 const entryFields={title:field('Synthetic check'),body:field('I feel calm and happy.'),tags:{arrayValue:{}},createdAt:ts(),updatedAt:ts(),baselineScore:{doubleValue:1},riskFlag:{booleanValue:false},aiScore:{nullValue:null}};
 const journal=await request(dbBase+entry,'PATCH',{fields:entryFields},a.token);
 verify('Owner saves synthetic journal',journal,true);if(journal.status===200)created.push([entry,a.token]);
 verify('Other account cannot read journal',await request(dbBase+entry,'GET',null,b.token),false);
 verify('Client cannot forge cloud insight',await request(dbBase+'users/'+a.uid+'/insights/smoke','PATCH',{fields:{summary:field('not trusted')}},a.token),false);
 }catch(e){console.error('Smoke test stopped: '+e.message);process.exitCode=1;}
 finally{
 for(const [path,token] of created)verify('Remove test document',await request(dbBase+path,'DELETE',null,token),true);
 for(const a of accounts)verify('Remove temporary account',await request(idBase+'delete?key='+key,'POST',{idToken:a.token}),true);
 const total=results.filter(r=>r.pass).length;console.log('Passed '+total+'/'+results.length+' checks (includes cleanup).');
 if(total!==results.length)process.exitCode=1;
 }
})();

