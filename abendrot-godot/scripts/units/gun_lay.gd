class_name GunLay
extends RefCounted
## 曲射火砲怎麼擺砲管：要抬多高才打、抬得多快、裝填時放多低、真正的砲口在哪裡。
## 為什麼有這個檔（主人 2026-12-29：「大口徑火砲不會正常抬起砲管射擊……百科內他開火的時候是直接平射，但是飛出去的砲彈是曲線的」）：
## 以前「砲彈用幾度射出去」和「砲管擺幾度」是兩套各寫各的數字，散在百科和戰場好幾個檔案裡，榴彈砲的砲管根本沒有人去抬。
## 現在只有一條規則：砲彈從砲口出來、沿著砲管的方向飛。仰角只寫在這裡（砲管抬多高），砲彈的方向一律拿砲口節點的指向（bore），不另外寫角度。
## 用到的地方：百科 ui/book/book_fire.gd、book_demo.gd；戰場 battle/ai/gunnery.gd、beach_fire.gd、battle/theater.gd。砲彈怎麼飛在 battle/rockets.gd 的 lob()。
## 列車砲的高低機比較慢，自己一套（battle/ai/rail_gun.gd）。

const RATE := 0.35               # 高低機每秒搖幾弧度（20 度）：榴彈砲從放平抬到射擊仰角兩秒多
const READY := 0.01              # 差多少弧度以內算搖到位
const AIMED := 0.03              # 方位差多少弧度以內才擊發（1.7 度）
const LEAD := 4.0                # 裝好之前幾秒開始抬
const HOLD := 1.2                # 打完停多久才放下來裝填

## 能俯仰的砲：[裝填時的角度, 射擊的角度]（弧度）。
##   榴彈砲每發都要把砲身放回水平才裝得進去（模型檢視頁的說明本來就這樣寫）；火箭砲放平，吊架才吊得到彈。
##   海岸砲廓的射口上緣只容得下 0.11 弧度，再高砲管就從混凝土裡穿出來（以前擺 0.25，穿出射口上緣），所以固定擺 0.1，讓砲彈配合它。
const LAY := {"lefh": [0.0, 0.85], "sfh": [0.0, 0.85], "nw41": [0.0, 0.7], "m272": [0.1, 0.1]}

## 輓歌車體兩側的火箭框（rkF）：[收著的角度, 抬滿的角度]
const FRAME := [0.15, 0.7]

## 真正的砲口，和砲管比它所在的模型仰起幾弧度。模型資料裡的砲口點是照零件外框估的：迫擊砲（管子和轉盤是同一塊模型）估在立柱頂上、
## 擺渡人估在砲管中段、榴彈砲比砲管中線低 20 公分。數字是從模型網格的砲口端面量出來的
const MOUTH := {
	"lefh": [Vector3(0, 0, 1.66), 0.0], "sfh": [Vector3(0, 0, 2.473), 0.0], "m272": [Vector3(0, 0, 3.202), 0.0],
	"gw34": [Vector3(0, 0.107, 0.161), PI / 3.0], "tbmo": [Vector3(0, 0.0696, 0.0776), PI / 180.0 * 70.0],
	"m_fm": [Vector3(0, 0, 0.944), 0.0],
}

## 座機背上的曲射砲射出去是 0.85（battle/player_control.gd），砲座照著架
const BACK := 0.85

## 砲彈飛多久：照這種砲原本調好的彈道算（弧度，越大飛越久），玩家看到落點之後有多少時間可以躲都不變。砲彈往哪裡飛不看這個，只看砲管
const HANG := {"mort": 1.15, "rock": 0.7, "coast": 0.32, "how": 0.85}

static func _id(u: Unit) -> String:
	return str(u.data.get("eid", ""))

## 單位進場時（units/unit.gd）：把砲口節點擺到真的砲口上，前方對齊砲管
static func fit(u: Unit) -> void:
	var m := u.get_node_or_null(u.data.muz) as Node3D if u.data.get("muz") is NodePath else null
	if m and MOUTH.has(_id(u)):
		m.position = MOUTH[_id(u)][0]
		m.rotation.x = -float(MOUTH[_id(u)][1])
	if u.is_player and u.data.get("muzH") is NodePath:
		((u.get_node(u.data.muzH) as Node3D).get_parent() as Node3D).rotation.x = -BACK

## 砲管現在指哪裡（從砲口出去的方向）
static func bore(muzzle: Node3D) -> Vector3:
	return muzzle.global_basis.z.normalized()

static func lifts(u: Unit) -> bool:
	return LAY.has(_id(u))

## 每幀搖高低機：raised＝要打了，抬到射擊角度；否則放回裝填的角度
static func lay(u: Unit, raised: bool, dt: float) -> void:
	if not lifts(u):
		return
	var want := float(LAY[_id(u)][1 if raised else 0])
	if absf(u.pitch - want) > 0.0001:
		u.pitch = move_toward(u.pitch, want, RATE * dt)
		u.wake()

## 砲管抬到射擊角度了嗎（不能俯仰的迫擊砲永遠是）
static func up(u: Unit) -> bool:
	return not lifts(u) or absf(u.pitch - float(LAY[_id(u)][1])) < READY

## 從收著抬到能打要幾秒
static func seconds(u: Unit) -> float:
	return absf(float(LAY[_id(u)][1]) - float(LAY[_id(u)][0])) / RATE if lifts(u) else 0.0

## 火箭框抬多高：0 收著、1 抬滿
static func frames(u: Unit, lift: float) -> void:
	for path: NodePath in u.data.rkF:
		var frame := u.get_node_or_null(path) as Node3D
		if frame:
			frame.rotation.x = -lerpf(FRAME[0], FRAME[1], lift)

## 沿著砲管的方位，和 to 一樣遠的地面：砲彈實際會落在這裡
static func fall(from: Vector3, dir: Vector3, to: Vector3) -> Vector3:
	var flat := Vector2(dir.x, dir.z).normalized() * Vector2(to.x - from.x, to.z - from.z).length()
	return Vector3(from.x + flat.x, Gfx.height(from.x + flat.x, from.z + flat.y), from.z + flat.y)

## 打到 d 公尺外要飛幾秒
static func hang(mode: String, d: float) -> float:
	return sqrt(2.0 * maxf(d, 6.0) * tan(float(HANG[mode])) / 9.8)
