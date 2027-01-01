class_name BookArms
extends RefCounted
## 百科「開火」示範要用的武器清單：砲口在哪、用什麼方式打、多久一發、多大口徑。怎麼播在 book_demo.gd。
## 規則：示範的攻擊方式要和戰場上一樣（主人 2026-12-27：俯衝轟炸機在戰場上是投彈，百科卻從機身射機槍）。所以數值一律從戰場程式拿，不在這裡另外編：
##   等級一的敵人      單位規格表 sp（ai/gunnery.gd、ai/driving.gd 用的同一份）
##   飛機             ai/air.gd 的 DIVE、BOMB、HELI
##   武裝列車         train_guns.gd 的 SPEC
##   座機             arsenal.gd 與出擊前選的武裝
##   友軍             world/ally_roster.gd（組裝時照戰場的數值寫好）
##   還沒上戰場的二、三、四代：LATER，照舊版 game.js 的開火程式抄過來，等它們上戰場就改成讀戰場的
## tests/book-attack.gd 會把每一種敵人放到戰場上真的打一輪，和這裡逐項比對。

## kind：gun 單發砲、burst 機槍機砲（一串之後停）、salvo 火箭飛彈齊射、lob 曲射砲、bomb 投彈、flame 噴火、missile 大型導彈、rail 軌道砲、beam 光束砲、scatter 霰彈砲、ram 打樁機
## gap 每發間隔、count 一串幾發、rest 兩串之間停多久、first 按下開火後多久打第一發、tier 口徑等級、hull 固定在車體上（不跟砲塔轉）
## 曲射的（ARC 裡的幾種）往哪裡飛不寫在這裡：砲彈一律沿著砲管飛，砲管抬多高在 units/gun_lay.gd（主人 2026-12-29）

const ARC: Array[String] = ["lob", "salvo", "missile"]
const HULL_MG := {"kind": "burst", "gap": 0.11, "count": 9, "rest": 3.5, "first": 1.8, "tier": Gunfire.MG}
const LATER := {
	"": {"kind": "gun", "gap": 3.8, "tier": Gunfire.MEDIUM},                                  # 四足機甲、一代戰車的主砲
	"big": {"kind": "gun", "gap": 6.6, "tier": Gunfire.HEAVY},                                # 斷頭台的長砲
	"k": {"kind": "gun", "gap": 5.7, "tier": Gunfire.HEAVY},                                  # 8.8 公分反戰車砲
	"a": {"kind": "lob", "gap": 9.0, "lob": "how"},                                           # 輕榴彈砲（戰場 14～18 秒一發，示範縮短）
	"g": {"kind": "burst", "gap": 0.09, "count": 17, "rest": 1.3, "tier": Gunfire.MG},        # 機槍碉堡
	"q": {"kind": "burst", "gap": 0.05, "count": 36, "rest": 1.6, "tier": Gunfire.MG},        # 四聯機槍：四根輪流
	"s": {"kind": "burst", "gap": 0.11, "count": 4, "rest": 2.7, "tier": Gunfire.AUTO},       # 偵察艇雙聯 2 公分機砲
	"c": {"kind": "burst", "gap": 0.08, "count": 14, "rest": 3.7, "tier": Gunfire.MG},        # 指揮機的自衛機槍
	"n": {"kind": "burst", "gap": 0.09, "count": 6, "rest": 2.1, "tier": Gunfire.MG},         # 機槍爬蟲
	"d": {"kind": "burst", "gap": 0.08, "count": 8, "rest": 2.3, "tier": Gunfire.MG},         # 四旋翼機槍無人機
	"w": {"kind": "burst", "gap": 0.4, "count": 3, "rest": 6.0, "tier": Gunfire.MEDIUM},      # 三根砲輪流各一發；後座與裝填在 units/triple_gun.gd，停 6 秒夠三根都裝好
	"i": {"kind": "rail", "gap": 6.5, "first": 3.5, "tier": Gunfire.HEAVY},                   # 電磁軌道砲：充能 3.5 秒後一發
	"M": {"kind": "missile", "gap": 10.0, "first": 5.0, "big": true},                         # 導彈車：導彈豎起來高拋，一次一枚
}
const PODS := {"kind": "salvo", "gap": 0.15, "count": 4, "rest": 7.0, "first": 2.6}      # 二代的肩掛飛彈莢艙：一輪 4 枚
const BEAM := {"kind": "beam", "gap": 7.0, "first": 2.0, "count": 1}                                # 終焉的光束砲：充能 2 秒，左右橫掃 2.2 秒

## 百科不示範開火的：沒有武器的設施、自爆車、觀測機具、還在井裡的彈道導彈
static func unarmed(u: Unit) -> bool:
	return "yjoz".contains(str(u.data.get("kind", "-"))) or str(Spec.of(u).get("mode", "")) == "obs"

static func of(u: Unit) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if AllyRoster.is_ally(u):              # 友軍：組的時候就寫好了（world/ally_roster.gd）；軍艦的砲在 book_ally.gd
		for facts: Dictionary in u.data.get("arms", []):
			_put(out, facts.muz, facts)
		return out
	if unarmed(u):
		return out
	if u.is_player:
		_player(u, out)
		return out
	var d := u.data
	var kind := str(d.get("kind", ""))
	var s := Spec.of(u)
	if kind == "r":
		s = TrainGuns.SPEC.get(str(d.get("sub", "")), {})
	var main: Array = [d.get("muz")]
	for key: String in ["muzQ", "muzW"]:
		if d.get(key) is Array:
			main = d[key]
	if d.get("air", false) and (not s.is_empty() or "bv".contains(kind)):
		_plane(u, s, out)
	elif not s.is_empty():
		_foe(u, s, main, out)
	else:
		var key := "M" if kind == "r" else ("big" if d.get("big", false) else ("" if not LATER.has(kind) else kind))
		_put(out, [d.get("muzR")] if key == "M" else main, LATER[key])
		if d.get("muz2") is NodePath and d.muz2 != d.get("muz") and u.parts.has("mg"):
			_put(out, [d.muz2], HULL_MG)
		if d.get("muzP") is Dictionary:
			_put(out, (d.muzP as Dictionary).values(), PODS, {"count": 6} if kind == "u" else {})
		if d.get("muzH") is NodePath:
			_put(out, [d.muzH], {"kind": "lob", "gap": 6.0, "first": 2.0, "lob": "how"})
		if d.get("bmuz") is NodePath:
			_put(out, [d.bmuz], BEAM)
		if kind == "u":                    # 送葬者沒有主砲，砲塔上只有火箭莢艙；第一件是車體機槍
			out = out.filter(func(w: Dictionary) -> bool: return w.kind != "gun")
	return out

static func _put(out: Array[Dictionary], muzzles: Array, facts: Dictionary, more := {}) -> void:
	var w := facts.duplicate()
	w.merge(more, true)
	w["muz"] = muzzles.filter(func(p: Variant) -> bool: return p is NodePath)
	if not (w.muz as Array).is_empty():
		out.append(w)

## 等級一的地面敵人與武裝列車（ai/gunnery.gd、ai/driving.gd）
static func _foe(u: Unit, s: Dictionary, main: Array, out: Array[Dictionary]) -> void:
	var mode := str(s.get("mode", ""))
	var cd := float(s.get("cd", 4.0))
	var dmg := float(s.get("dmg", 0.0))
	match mode:
		"flame":
			_put(out, main, {"kind": "flame", "gap": 0.05, "count": 50, "rest": 2.0})
		"mg":
			var mt := float(s.get("mt", 0.1))
			_put(out, main, {"kind": "burst", "gap": mt, "count": roundi(1.6 / mt), "rest": 1.3, "tier": Gunfire.tier(dmg, false)})
		"auto":
			_put(out, main, {"kind": "burst", "gap": float(s.get("mt", 0.15)), "count": int(s.get("clip", 6)), "rest": maxf(cd, 1.0), "tier": Gunfire.tier(dmg, false)})
		"rock":
			_put(out, main, {"kind": "salvo", "gap": float(s.get("st", 0.3)), "count": int(s.get("salvo", 6)), "rest": minf(cd, 9.0), "first": 2.2})
		"mort", "coast", "how":            # 重砲的裝填很久，示範最多縮短成 9 秒
			var style := Gunfire.lob_style(s)
			_put(out, main, {"kind": "lob", "gap": 9.0 if mode == "how" else clampf(cd, 2.0, 9.0), "lob": style, "first": 3.0 if s.get("blast", false) else 0.6})      # 榴彈砲的規格沒有裝填時間（由戰區連動決定），照最久的算
		_:
			_put(out, main, {"kind": "gun", "gap": clampf(cd, 1.5, 9.0), "tier": Gunfire.tier(dmg, true)})
	if u.parts.has("mg") and mode != "mg" and not u.is_static and u.data.get("muz2") is NodePath and u.data.muz2 != u.data.get("muz"):
		_put(out, [u.data.muz2], HULL_MG)
	var sec: Variant = s.get("sec")
	if sec is Dictionary and u.data.get("muzH") is NodePath:
		_put(out, [u.data.muzH], {"kind": "gun", "gap": clampf(float(sec.cd), 1.5, 9.0), "first": 2.0, "tier": Gunfire.tier(float(sec.dmg), true), "hull": true})

## 飛機（ai/air.gd）
static func _plane(u: Unit, s: Dictionary, out: Array[Dictionary]) -> void:
	if u.kind == "b":
		_put(out, _racks(u), AirAI.BOMB, {"kind": "bomb", "rest": 5.0, "first": 1.0})
	elif str(s.get("mode", "")) == "dive":
		_put(out, (u.data.muzP as Dictionary).values(), {"kind": "burst", "gap": AirAI.DIVE.gap / 2.0, "count": 6, "rest": 3.0, "tier": Gunfire.tier(AirAI.DIVE.dmg, true)})
	else:
		var k: Dictionary = AirAI.HELI["v" if u.kind == "v" else "th"]
		_put(out, u.data.muzQ if u.data.get("muzQ") is Array else [u.data.get("muz")], {"kind": "burst", "gap": k.gap, "count": k.burst, "rest": (float(k.rest[0]) + float(k.rest[1])) / 2.0, "tier": Gunfire.tier(float(AirAI.bite(u).dmg), false)})
		if k.bombs:
			_put(out, _racks(u), AirAI.BOMB, {"kind": "bomb", "rest": 6.0, "first": 3.0})
		if u.data.get("muzP") is Dictionary:
			_put(out, (u.data.muzP as Dictionary).values(), AirAI.PODS, {"kind": "salvo", "rest": 7.0, "first": 2.6})

static func _racks(u: Unit) -> Array:
	return u.data.bombQ if u.data.get("bombQ") is Array else [u.get_path_to(u.hull().meshes[0])]

## 座機：照出擊前選的武裝（battle/player_control.gd）
static func _player(u: Unit, out: Array[Dictionary]) -> void:
	var mod: Dictionary = Game.loadout.mod
	for sl: Dictionary in u.data.get("slots", []):
		match str(sl.get("w", "")):
			"gat":
				var g: Dictionary = Arsenal.GATLINGS.get(str(mod.get("gat", "std")), Arsenal.GATLINGS.std)
				_put(out, [sl.get("muz")], {"kind": "burst", "gap": g.cd, "count": 28, "rest": 1.6, "first": 2.2, "tier": Gunfire.tier(float(g.dmg), false)})
			"rkt":
				_put(out, [sl.get("muz")], {"kind": "salvo", "gap": 0.1, "count": 6, "rest": 6.0, "first": 2.2})
			"sct":
				var w: Dictionary = Arsenal.CLOSE.sct
				_put(out, [sl.get("muz")], {"kind": "scatter", "gap": w.cd, "count": w.drum, "rest": float(w.load) * int(w.drum), "tier": Gunfire.LIGHT, "moves": sl.get("drum", ^"")})
			"flm":
				_put(out, [sl.get("muz")], {"kind": "flame", "gap": 0.04, "count": 75, "rest": 2.0, "first": 2.2, "far": 16.0})      # 戰場噴 30 公尺，百科的台子放不下
			"pil":
				_put(out, [sl.get("muz")], {"kind": "ram", "gap": Arsenal.CLOSE.pil.cd, "tier": Gunfire.LIGHT, "moves": sl.get("barrel", ^"")})
			_:
				_put(out, [sl.get("muz")], {"kind": "gun", "gap": float(Arsenal.SHELLS.ap.cd), "tier": Gunfire.tier(float(Arsenal.SHELLS.ap.dmg), true)})
	if u.data.get("muzP") is Dictionary:
		_put(out, (u.data.muzP as Dictionary).values(), {"kind": "salvo", "gap": 0.18, "count": 4, "rest": 9.0, "first": 3.4})
	if u.data.get("muzH") is NodePath:
		_put(out, [u.data.muzH], {"kind": "lob", "gap": 7.0, "first": 3.4, "lob": "how"})
	if u.data.get("muzR") is NodePath:
		_put(out, [u.data.muzR], {"kind": "salvo", "gap": Arsenal.RACK.gap, "count": Arsenal.RACK.salvo, "rest": Arsenal.RACK.cd, "first": 3.4, "rack": true})
