import {useState,useEffect,useRef} from 'react';
import {live,api,uploadSigned} from '../services/api.js';
import {load,action,courses,KEY,userKey} from '../services/local.js';
import {fileStore,inspect} from '../services/files.js';
import {initial} from '../data/demo.js';
import {uid} from '../lib/domain.js';
export function useAttendance(session){
 const [db,setDb]=useState(null),[role,setRole]=useState('student'),[studentId,setStudentId]=useState(''),[profId,setProfId]=useState('demo-prof-3');
 const [loading,setLoading]=useState(true),[error,setError]=useState(''),[notice,setNotice]=useState('');const busy=useRef(false);
 async function refresh(){
  try{const d=live?await api('state'):load(session);if(!live)d.courses=courses(d);
   else if(d.me)setRole(current=>d.me.roles.includes(current)?current:d.me.roles[0]);
   setDb(d);setError('');return d;}
  catch(e){setError(e.message);}finally{setLoading(false);}
 }
 useEffect(()=>{refresh();},[]);
 useEffect(()=>{
  const t=setInterval(()=>{if(!document.hidden&&!busy.current&&(!live||session))refresh();},12000);
  const f=e=>{if(!live&&e.key===userKey(session))refresh();};window.addEventListener('storage',f);
  return ()=>{clearInterval(t);window.removeEventListener('storage',f);};
 },[session]);
 useEffect(()=>{if(notice){const t=setTimeout(()=>setNotice(''),7000);return ()=>clearTimeout(t);}},[notice]);
 const student=db?.students?.find(item=>item.id===studentId)||db?.students?.[0];
 const me=live?db?.me:session?student:role==='student'?student:role==='admin'?{id:'demo-admin',name:'관리자',roles:['admin'],accountStatus:'활성'}:db?.professors.find(p=>p.id===profId);
 async function act(name,args={}){
  if(busy.current)throw Error('이전 작업을 처리 중입니다.');busy.current=true;
  try{const result=live?await api(name,args):await action(name,args,{...me,role},session);await refresh();setNotice(live?'반영했어요.':'반영했어요. 시연이라 실제 이메일은 보내지 않았어요.');return result;}
  finally{busy.current=false;}
 }
 async function upload(file,kind){
  const mime=await inspect(file,kind==='manual'),key=`${me.id}/${kind}/${uid()}.${mime==='application/pdf'?'pdf':mime==='image/png'?'png':'jpg'}`;
  if(live){const {signedUrl}=await api('fileUpload',{key});await uploadSigned(signedUrl,file,mime);}else await fileStore('put',key,file,session);
  return {key,name:file.name,mime,size:file.size,kind};
 }
 async function getFile(key){
  if(live){const {signedUrl}=await api('fileRead',{key});const q=await fetch(signedUrl);if(!q.ok)throw Error('파일을 열 수 없습니다.');return q.blob();}
  const b=await fileStore('get',key,null,session);if(!b)throw Error('파일을 찾을 수 없습니다.');return b;
 }
 async function discard(key){if(live){await api('fileDiscard',{key});}else await fileStore('delete',key,null,session);}
 async function reset(){if(live||session)throw Error('운영 초기화는 허용하지 않습니다.');await fileStore('clear');localStorage.setItem(KEY,JSON.stringify(initial()));await refresh();}
 return {db,me,role,setRole:session?value=>{if(me?.roles.includes(value))setRole(value);}:setRole,setStudentId,profId,setProfId,session,live,loading,error,notice,setNotice,refresh,act,upload,getFile,discard,reset};
}
