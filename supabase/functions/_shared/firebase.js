export const firebaseConfig={
 apiKey:'AIzaSyDXjFjtVFLsrEBlV2NVj31BLm6X_V_BoWw',
 authDomain:'official-absent.firebaseapp.com',
 projectId:'official-absent',
 storageBucket:'official-absent.firebasestorage.app',
 messagingSenderId:'957834683217',
 appId:'1:957834683217:web:7266e68a03fb3fc63aa970',
 measurementId:'G-G4BDTK0JH8'
};
export function firebaseAuth(initializeApp,getAuth,name){
 const app=initializeApp(firebaseConfig,name);
 return getAuth(app);
}
