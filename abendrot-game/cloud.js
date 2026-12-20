// Google 帳號登入與 Firestore 雲端存檔模組（往日餘暉專用 Starter Tier 專案 abiding-spanner-xskhn）
import { initializeApp } from 'firebase/app';
import { getAuth, GoogleAuthProvider, signInWithPopup, signOut, onAuthStateChanged } from 'firebase/auth';
import { getFirestore, doc, getDoc, setDoc } from 'firebase/firestore';
import firebaseConfig from '../firebase-applet-config.json';

const app = initializeApp(firebaseConfig);
export const auth = getAuth(app);
export const db = getFirestore(app, firebaseConfig.firestoreDatabaseId);
const provider = new GoogleAuthProvider();
const PREFIX = 'abendrot-';
const SAVE_VERSION = '0.88.0';
const LOCAL_TS_KEY = 'abendrot-cloud-ts';

function handleFirestoreError(error, operationType, path) {
  const u = auth.currentUser;
  const info = {
    error: error instanceof Error ? error.message : String(error),
    operationType,
    path,
    authInfo: {
      userId: u?.uid || null,
      email: u?.email || null,
      emailVerified: u?.emailVerified ?? null,
      isAnonymous: u?.isAnonymous ?? null,
      tenantId: u?.tenantId || null,
      providerInfo: u?.providerData?.map(p => ({ providerId: p.providerId, email: p.email })) || []
    }
  };
  console.error('Firestore Error:', JSON.stringify(info));
  return info;
}

export function collectLocalSave() {
  const data = {};
  try {
    for (let i = 0; i < localStorage.length; i++) {
      const k = localStorage.key(i);
      if (k && k.startsWith(PREFIX) && k !== LOCAL_TS_KEY) {
        data[k] = localStorage.getItem(k);
      }
    }
  } catch (e) {}
  return data;
}

function getLocalSummary(data) {
  let clearCount = 0;
  try { clearCount = JSON.parse(data['abendrot-clear'] || '[]').length; } catch (e) {}
  return {
    total: Math.max(0, Number(data['abendrot-total'] || 0) || 0),
    xp: Math.max(0, Number(data['abendrot-xp'] || 0) || 0),
    tp: Math.max(0, Number(data['abendrot-tp'] || 0) || 0),
    clearCount
  };
}

export function applyLocalSave(payloadStr, updatedAt) {
  const data = JSON.parse(payloadStr);
  if (!data || typeof data !== 'object') throw new Error('存檔格式錯誤');
  for (const [k, v] of Object.entries(data)) {
    if (k.startsWith(PREFIX) && typeof v === 'string') {
      localStorage.setItem(k, v);
    }
  }
  if (updatedAt) localStorage.setItem(LOCAL_TS_KEY, String(updatedAt));
}

export function getLocalTs() {
  try { return Number(localStorage.getItem(LOCAL_TS_KEY) || 0) || 0; } catch (e) { return 0; }
}

export function initCloudSave(onState) {
  let curUser = null;
  let lastCloud = null;
  let busy = false;
  let msg = '';

  const emit = () => onState({ user: curUser, cloud: lastCloud, busy, msg });

  async function fetchCloud(user) {
    if (!user) { lastCloud = null; return null; }
    const path = `users/${user.uid}`;
    try {
      const snap = await getDoc(doc(db, 'users', user.uid));
      lastCloud = snap.exists() ? snap.data() : null;
      return lastCloud;
    } catch (e) {
      handleFirestoreError(e, 'get', path);
      msg = '讀取雲端失敗：請確認網路或稍後再試';
      return null;
    }
  }

  onAuthStateChanged(auth, async (user) => {
    curUser = user || null;
    msg = '';
    if (curUser) {
      busy = true; emit();
      const cloud = await fetchCloud(curUser);
      busy = false;
      if (cloud) {
        const lts = getLocalTs();
        if (cloud.updatedAt > lts) msg = '雲端有較新存檔，可按「從雲端還原」套用';
        else msg = '已連線雲端存檔';
      } else {
        msg = '尚未建立雲端存檔，可按「上傳至雲端」備份目前進度';
      }
    } else {
      lastCloud = null;
    }
    emit();
  });

  return {
    async login() {
      if (busy) return;
      busy = true; msg = '正在開啟 Google 登入...'; emit();
      try {
        await signInWithPopup(auth, provider);
      } catch (e) {
        const code = e?.code || '';
        if (code === 'auth/popup-blocked') msg = '登入視窗被瀏覽器攔截，請允許彈出視窗';
        else if (code === 'auth/popup-closed-by-user') msg = '已取消登入';
        else if (code === 'auth/unauthorized-domain') msg = '此網域尚未授權（請稍候 1 分鐘再試）';
        else msg = '登入失敗：' + (code || e?.message || '未知錯誤');
      } finally {
        busy = false; emit();
      }
    },
    async logout() {
      if (busy) return;
      busy = true; emit();
      try { await signOut(auth); msg = '已登出 Google 帳號'; }
      finally { busy = false; emit(); }
    },
    async upload(silent = false) {
      if (!curUser || busy) return false;
      busy = true; if (!silent) msg = '正在上傳存檔至雲端...'; emit();
      const path = `users/${curUser.uid}`;
      try {
        const data = collectLocalSave();
        const payload = JSON.stringify(data);
        if (payload.length > 200000) { msg = '存檔資料過大（超過 200KB）'; return false; }
        const now = Date.now();
        const sum = getLocalSummary(data);
        const rec = {
          uid: curUser.uid,
          displayName: (curUser.displayName || curUser.email || '指揮官').slice(0, 100),
          updatedAt: now,
          version: SAVE_VERSION,
          ...sum,
          payload
        };
        await setDoc(doc(db, 'users', curUser.uid), rec);
        localStorage.setItem(LOCAL_TS_KEY, String(now));
        lastCloud = rec;
        if (!silent) msg = '已成功備份至雲端！';
        return true;
      } catch (e) {
        handleFirestoreError(e, 'write', path);
        if (!silent) msg = '上傳失敗，請稍後再試';
        return false;
      } finally {
        busy = false; emit();
      }
    },
    async download() {
      if (!curUser || busy) return false;
      busy = true; msg = '正在下載雲端存檔...'; emit();
      try {
        const cloud = await fetchCloud(curUser);
        if (!cloud || !cloud.payload) { msg = '雲端尚無存檔'; return false; }
        applyLocalSave(cloud.payload, cloud.updatedAt);
        msg = '已還原雲端存檔，正在重新載入套用...';
        emit();
        setTimeout(() => location.reload(), 650);
        return true;
      } catch (e) {
        msg = '還原失敗：' + (e?.message || '未知錯誤');
        return false;
      } finally {
        busy = false; emit();
      }
    }
  };
}
