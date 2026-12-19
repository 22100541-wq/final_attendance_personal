import {auth} from './firebase.js';
const config=window.__APP_CONFIG__||{};
export const live=Boolean(config.url&&config.anon);
export async function uploadSigned(signedUrl,file,mime){
 const r=await fetch(signedUrl,{method:'PUT',headers:{apikey:config.anon,'Content-Type':mime,'x-upsert':'false'},body:file});
 if(!r.ok)throw Error('첨부파일 업로드에 실패했습니다.');
}
export async function api(action,args={}){
 if(!live)throw Error('학교 서버 연결이 필요한 기능입니다.');
 const token=await auth.currentUser?.getIdToken();
 const r=await fetch(config.url+'/functions/v1/attendance-api',{method:'POST',headers:{'Content-Type':'application/json',apikey:config.anon,...(token?{Authorization:'Bearer '+token}:{})},body:JSON.stringify({action,args})});
 let d;try{d=await r.json();}catch{throw Error('서버 응답을 읽지 못했습니다.');}
 if(!r.ok||d.error)throw Error(d.error||'처리 실패');return d;
}
