class_name CloudSave
extends RefCounted
## 雲端存檔（網頁版與 Android APK 版）。主人 2026-12-21 決定：放進舊版那份雲端存檔裡，佔一個獨立項目 abendrot-godot，其餘項目原樣保留。
## 雲端每人一份文件（Firestore users/{uid}），payload 是「存檔項目 → 字串」的 JSON。
## 什麼時候上傳、下載由 cloud_sync.gd 決定，這裡只管登入和讀寫。
## 上傳一律先讀回雲端最新內容，只改 abendrot-godot 這一項再寫回去，不動舊版的項目；
## 同時把這一項也寫進這台裝置瀏覽器的存檔，這樣舊版在同一台裝置上傳時會一起帶著。
## 注意：舊版的上傳是「用那台裝置的存檔整份蓋過雲端」。如果在另一台沒下載過的裝置用舊版上傳，雲端裡 Godot 版的這一項會被蓋掉。
## 網頁版登入用 Firebase 的網頁版程式庫（Google 帳號彈出視窗，或不必帳號的幽靈帳號）。
## Android APK 版改走 CloudAndroid（Firebase REST API ＋ Google 登入外掛），文件與規則相同。
## 開發用：桌面版加 -- --cloud-android 也會走 CloudAndroid（沒有 Google 登入，只能用幽靈帳號），給 tests/android-cloud.gd 測 REST。

const ITEM := "abendrot-godot"
const FORMAT := 1                # 存檔格式的版本；雲端的比這個新，代表這台的遊戲太舊，不能動它
## Firebase 的網頁端設定（公開資訊，和舊版 firebase-applet-config.json 相同）
const CONFIG := {
	"apiKey": "AIzaSyAwLjHti6id5O5QyiGh1kBDiQnM2ThdYDg",
	"appId": "1:223701537133:web:45af044c0c3fc387beca64",
	"authDomain": "abiding-spanner-xskhn.firebaseapp.com",
	"projectId": "abiding-spanner-xskhn",
	"storageBucket": "abiding-spanner-xskhn.firebasestorage.app",
	"messagingSenderId": "223701537133",
}
const DATABASE := "abendrot-db"
const SDK := "https://www.gstatic.com/firebasejs/10.12.2/"

const GLUE := """
(function(){
if (window.abCloud) return;
const S = {ready:false, user:null, ghost:false, name:'', busy:false, msg:''};
let done = null;
let F = null;
const load = async () => {
  if (F) return F;
  const [a, u, d] = await Promise.all([import(SDK+'firebase-app.js'), import(SDK+'firebase-auth.js'), import(SDK+'firebase-firestore.js')]);
  const app = a.initializeApp(CONFIG, 'abendrot-godot');
  F = {auth: u.getAuth(app), db: d.getFirestore(app, DATABASE), u, d};
  u.onAuthStateChanged(F.auth, x => { S.ready = true; S.user = x ? x.uid : null; S.ghost = !!(x && x.isAnonymous);
    S.name = x ? (x.isAnonymous ? '幽靈帳號 #' + x.uid.slice(0,4).toUpperCase() : (x.displayName || x.email || '指揮官')) : ''; });
  return F;
};
const run = async (label, f) => {
  if (S.busy) return; S.busy = true; S.msg = label;
  try { S.msg = await f(await load()); } catch (e) { S.msg = '失敗：' + ((e && (e.code || e.message)) || '未知錯誤'); }
  S.busy = false;
};
const quiet = async (op, f) => {
  const uid = S.user; let r;
  try { const x = await load(); r = x.auth.currentUser ? await f(x) : {fail: '請先登入'}; } catch (e) { const why = String((e && (e.code || e.message)) || '未知錯誤'); r = {fail: /unavailable|network|fetch|offline/i.test(why) ? '連不上網路' : why}; }
  done = JSON.stringify(Object.assign({op, uid}, r));
};
const ref = f => f.d.doc(f.db, 'users', f.auth.currentUser.uid);
window.abCloud = {
  state: () => JSON.stringify(S),
  take: () => { const g = done; done = null; return g || ''; },
  init: () => run('', async () => ''),
  google: () => run('正在登入…', async f => { await f.u.signInWithPopup(f.auth, new f.u.GoogleAuthProvider()); return '已登入'; }),
  ghost: () => run('正在建立幽靈帳號…', async f => { if (f.auth.currentUser) return '已經登入了'; await f.u.signInAnonymously(f.auth); return '已用幽靈帳號登入（換裝置或清除瀏覽器資料就找不回來）'; }),
  logout: () => run('正在登出…', async f => { await f.u.signOut(f.auth); return '已登出'; }),
  // 自動同步用（cloud_sync.gd）：安靜地做，不佔 busy、不改 msg，結果放在 S.sync
  peek: () => quiet('peek', async f => {
    const snap = await f.d.getDoc(ref(f));
    if (!snap.exists() || !snap.data().payload) return {text: ''};
    let map; try { map = JSON.parse(snap.data().payload); } catch (e) {}
    if (!map || typeof map != 'object') return {stop: '雲端存檔格式無法辨識，為了不蓋掉它，沒有同步'};
    return {text: typeof map[ITEM] == 'string' ? map[ITEM] : ''};
  }),
  // 上傳：先讀回雲端最新內容，只改 ITEM 這一項，其餘欄位與項目原樣寫回。
  // expect＝剛才看到的雲端內容；這中間別台裝置又寫了新的，就不寫（moved），讓外面重新比一次
  push: (text, expect) => quiet('push', async f => {
    const at = ref(f), who = f.auth.currentUser.uid, snap = await f.d.getDoc(at), old = snap.exists() ? snap.data() : {};
    let map = {};
    if (old.payload) { try { map = JSON.parse(old.payload); } catch (e) { map = null; } }
    if (!map || typeof map != 'object') return {stop: '雲端存檔格式無法辨識，為了不蓋掉它，沒有同步'};
    if ((typeof map[ITEM] == 'string' ? map[ITEM] : '') !== expect) return {moved: true};
    map[ITEM] = text;
    const payload = JSON.stringify(map);
    if (payload.length > 200000) return {stop: '存檔資料過大（超過 200KB），沒有同步'};
    const rec = {uid: who, updatedAt: Date.now(), payload};
    for (const k of ['displayName', 'version', 'total', 'xp', 'tp', 'clearCount']) if (k in old) rec[k] = old[k];
    if (!('displayName' in rec)) rec.displayName = S.name.slice(0, 100);
    await f.d.setDoc(at, rec);
    return {text};
  }),
  // 舊版網頁讀得到的那一份：同一台裝置用舊版上傳時會一起帶著
  mirror: text => { try { localStorage.setItem(ITEM, text); } catch (e) {} },
  // 測試用：直接讀寫整份文件（tests/web-cloud.mjs）
  _raw: async rec => { const f = await load(); if (rec) await f.d.setDoc(ref(f), rec); const s = await f.d.getDoc(ref(f)); return s.exists() ? s.data() : null; },
  // 測試用：刪掉目前帳號的雲端文件與帳號本身，不在專案裡留下測試資料
  _wipe: async () => { const f = await load(); await f.d.deleteDoc(ref(f)); await f.auth.currentUser.delete(); return true; },
};
})();
"""

static var _started := false

static func available() -> bool:
	return OS.has_feature("web") or _android()

## 走 Android 那一套（REST）：Android 版，或開發時加 --cloud-android
static func _android() -> bool:
	return not OS.has_feature("web") and (OS.has_feature("android") or DevArgs.has("cloud-android"))

static func start() -> void:
	if _started or not available():
		return
	_started = true
	if _android():
		CloudAndroid.get_instance()
		return
	var js := "const SDK=%s, CONFIG=%s, DATABASE=%s, ITEM=%s;\n" % [JSON.stringify(SDK), JSON.stringify(CONFIG), JSON.stringify(DATABASE), JSON.stringify(ITEM)]
	JavaScriptBridge.eval("(function(){" + js + GLUE + "})();", true)
	JavaScriptBridge.eval("abCloud.init()", true)

## 目前狀態：{ready 登入狀態查好了沒, user, ghost, name, busy, msg}
static func state() -> Dictionary:
	if not available():
		return {}
	start()
	if _android():
		return CloudAndroid.get_instance().state()
	var s: Variant = JSON.parse_string(str(JavaScriptBridge.eval("window.abCloud ? abCloud.state() : '{}'", true)))
	return s if s is Dictionary else {}

## 登入、登出（google／ghost／logout）
static func call_js(action: String) -> void:
	start()
	if _android():
		CloudAndroid.get_instance().act(action)
		return
	JavaScriptBridge.eval("abCloud.%s()" % action, true)

## 看一眼雲端現在的內容；結果用 take() 拿
static func peek() -> void:
	start()
	if _android():
		CloudAndroid.get_instance().peek()
		return
	JavaScriptBridge.eval("abCloud.peek()", true)

## 把 text 寫上雲端。expect＝剛才 peek() 看到的內容，雲端已經不是它就不寫
static func push(text: String, expect: String) -> void:
	start()
	if _android():
		CloudAndroid.get_instance().push(text, expect)
		return
	JavaScriptBridge.eval("abCloud.push(%s, %s)" % [JSON.stringify(text), JSON.stringify(expect)], true)

## 取走 peek／push 的結果，還沒好就是空的：{op, uid, 然後其中一個：text 內容、moved 別台剛寫過、stop 不能再試的原因、fail 可以再試的原因}
static func take() -> Dictionary:
	if _android():
		return CloudAndroid.get_instance().take()
	var d: Variant = JSON.parse_string(str(JavaScriptBridge.eval("abCloud.take() || 'null'", true)))
	return d if d is Dictionary else {}

## 這台裝置的進度，要存到雲端的樣子
static func snapshot() -> Dictionary:
	Progress.load_all()
	return {"v": FORMAT, "at": Time.get_unix_time_from_system(), "xp": Progress.xp, "talents": Progress.talents, "loadout": Game.loadout.mod, "supply": Supply.snapshot()}

## 舊版網頁讀得到的那一份也跟著更新（只有網頁版有）
static func mirror(text: String) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("abCloud.mirror(%s)" % JSON.stringify(text), true)

## 把雲端的進度套用到這台裝置
static func apply(d: Dictionary) -> void:
	Progress.load_all()
	Progress.xp = int(d.get("xp", Progress.xp))
	var ids := []
	for id in d.get("talents", []):
		if not Progress.node(str(id)).is_empty() and not ids.has(str(id)):
			ids.append(str(id))
	Progress.talents = ids
	Progress.save()
	if d.get("supply") is Dictionary:      # 補給券與買過的東西（要在配備之前，配備會檢查有沒有買）
		Supply.restore(d.supply)
		Supply.save()
	var lo: Variant = d.get("loadout")
	if lo is Dictionary:
		for k in Game.loadout.mod:
			if lo.has(k):
				Game.loadout.mod[k] = lo[k]
		Game.loadout.fix()
		Game.loadout.save()
