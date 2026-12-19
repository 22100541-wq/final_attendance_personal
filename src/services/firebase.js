import {initializeApp} from 'firebase/app';
import {getAuth,onAuthStateChanged,createUserWithEmailAndPassword,signInWithEmailAndPassword,sendEmailVerification,signOut,reload,verifyBeforeUpdateEmail} from 'firebase/auth';

import {firebaseAuth} from '../../supabase/functions/_shared/firebase.js';
export const auth=firebaseAuth(initializeApp,getAuth);
export const logout=()=>signOut(auth);
let authenticating=false;

export function watchSession(update){
 let version=0;
 const unsubscribe=onAuthStateChanged(auth,async user=>{
  const current=++version;
  if(!user)return update(null);
  if(!user.emailVerified&&authenticating)return;
  try{
   await reload(user);
   if(current!==version||auth.currentUser!==user)return;
   if(user.emailVerified===true)return update(user);
  }catch{
   if(current!==version)return;
   update(null,'로그인 상태를 확인하지 못했습니다. 다시 로그인해 주세요.');
   await logout().catch(()=>{});
   return;
  }
  update(null);
  await logout().catch(()=>{});
 });
 return ()=>{version++;unsubscribe();};
}

export async function changeEmail(id){
 if(!/^[A-Za-z0-9._+-]{1,64}$/.test(id))throw Error('학교 이메일 아이디만 입력하세요.');
 await verifyBeforeUpdateEmail(auth.currentUser,id+'@handong.ac.kr');
}

export function authMessage(error){
 switch(error.code){
  case 'auth/requires-recent-login':return '다시 로그인한 후 이메일을 변경해 주세요.';
  case 'auth/email-already-in-use':return '이미 가입한 이메일입니다. 로그인해 주세요.';
  case 'auth/invalid-email':return '이메일 주소를 확인해 주세요.';
  case 'auth/user-disabled':return '사용이 중지된 계정입니다.';
  case 'auth/invalid-credential':case 'auth/user-not-found':case 'auth/wrong-password':case 'auth/invalid-login-credentials':return '이메일 또는 비밀번호가 올바르지 않습니다.';
  case 'auth/weak-password':case 'auth/password-does-not-meet-requirements':return '비밀번호가 보안 조건을 충족하지 않습니다.';
  case 'auth/too-many-requests':return '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.';
  case 'auth/network-request-failed':return '네트워크 연결을 확인해 주세요.';
  case 'auth/operation-not-allowed':return '이메일 로그인이 활성화되지 않았습니다. 관리자에게 문의해 주세요.';
  default:return error.code?.startsWith('auth/')?'인증에 실패했습니다. 잠시 후 다시 시도해 주세요.':error.message;
 }
}

export async function login(email,password){
 authenticating=true;
 try{
  const {user}=await signInWithEmailAndPassword(auth,email,password);
  if(user.emailVerified===true)return '';
  try{
   if(!window.confirm('이메일 인증이 필요합니다. 인증 메일을 다시 보낼까요?'))return '메일의 인증 링크를 누른 뒤 다시 로그인해 주세요.';
   await sendEmailVerification(user);
   return '인증 메일을 다시 보냈습니다. 메일의 링크를 누른 뒤 로그인해 주세요.';
  }catch{throw Error('인증 메일 재발송에 실패했습니다. 잠시 후 다시 로그인해 주세요.');}
  finally{await logout();}
 }finally{authenticating=false;}
}

export async function signup(email,password,saveProfile){
 authenticating=true;
 try{
  const {user}=await createUserWithEmailAndPassword(auth,email,password);
  try{
   const sent=await sendEmailVerification(user).then(()=>true,()=>false);
   const saved=await saveProfile(user).then(()=>true,()=>false);
   return {sent,saved};
  }finally{await logout();}
 }finally{authenticating=false;}
}
