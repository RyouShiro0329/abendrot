class_name Warship
extends Unit
## 參戰的戰艦（俾斯麥號、羅德尼號、內華達號，78～110 公尺長）：四、五十個部位，每座砲各自轉、各自俯仰、各自打得掉。
## 模型與位置由 tools/blender/ships.py -- --fine 產生，tools/import_warships.gd 組成 assets/units/bismarck.scn、rodney.scn、nevada.scn。船頭朝 +Z，高度 0＝水線。
## 這裡只管「船怎麼動、怎麼畫」；打誰、什麼時候開火、怎麼沉還沒寫。現在只有戰地百科的「友軍」用到（world/ally_roster.gd、ui/book/book_ally.gd）；開場的船是縮小版（world/warships.gd）。
##
## 省繪製次數：同一種零件（八根砲管、八座高射砲…）合成一批畫。每個零件在節點樹上仍有自己的模型節點，但那個節點不畫（layers＝0），
## 只提供位置、命中外形、受損圖；真正畫的是批次。燒黑、閃白、熄燈寫在批次的每件資料裡（unit.gdshader 的 INSTANCE_CUSTOM），打飛的那一件把批次裡的位置縮成零，再把節點本身拿去當碎片。

## 一座會轉的東西
class Mount:
	var key := ""
	var kind := ""
	var battery := ""             # 跟哪一組一起瞄（左舷高射砲、艏主砲…）
	var node: Node3D              # 轉盤
	var arm: Node3D               # 俯仰的那一塊（測距儀、吊車沒有）
	var barrels: Array[Node3D] = []       # 會後座的砲管（主砲一根一根分開）；打掉的那根換成 null
	var spec: Dictionary          # 射界、仰角、速度、砲口…（tools/import_warships.gd 的 GUNS）
	var part: Part                # 屬於哪個部位；機砲這類小東西算在它站的那一塊上面
	var bearing := 0.0            # 現在朝哪裡：相對射界正中央幾弧度，不會超過 spec.from～spec.to
	var pitch := 0.0
	var want := 0.0
	var lift := 0.0
	var kick := PackedFloat32Array()      # 每根砲管開砲後幾秒
	var on := true

	func ready_to_move() -> bool:
		return on and (part == null or part.alive)

const RECOIL := 0.46              # 主砲後座多長（公尺；實砲約 1.05 公尺 × 0.44）
const RUNOUT := 0.9               # 後座之後幾秒推回原位
const FAR := 9999.0

var mounts: Array[Mount] = []
var batteries := {}               # 組名 → [Mount…]
var _batches := {}                # 網格 → {mm, nodes}
var _slot := {}                   # 模型節點 → [網格, 第幾件]
var _scars: MultiMesh             # 打掉以後的斷口：壞了幾座就畫幾個，沒壞的時候一次都不畫
var _mood := {}                   # 部位鑰匙 → 上次寫進批次的（閃白、燒焦、熄燈）
var hurry := 0.0                  # 砲塔每秒至少轉幾弧度（只有百科的示範會調，ui/book/book_ally.gd；0＝照實船）
var _busy := false

func _ready() -> void:
	super._ready()
	for d: Dictionary in data.mounts:
		var m := Mount.new()
		m.key = d.key
		m.kind = d.kind
		m.battery = d.battery
		m.spec = d
		m.node = get_node(d.node)
		m.arm = get_node_or_null(d.get("arm", ^""))
		for b: NodePath in d.get("barrels", []):
			m.barrels.append(get_node(b))
		m.part = parts.get(d.part)
		m.kick.resize(m.barrels.size())
		m.kick.fill(FAR)
		m.bearing = angle_difference(float(d.mid), float(d.rest))
		m.want = m.bearing
		m.pitch = float(d.get("stow", 0.0))
		m.lift = m.pitch
		mounts.append(m)
		if not batteries.has(m.battery):
			batteries[m.battery] = []
		batteries[m.battery].append(m)
	_build_batches()
	for m in mounts:
		_pose_mount(m)
	_sync()

## 停在水面上，不踩海床
func place(x: float, z: float, facing: float) -> void:
	floor_at = func(_x: float, _z: float) -> float: return 0.0
	super.place(x, z, facing)
	pos.y = 0.0
	_pose(0.0)
	set_process(true)

# ---- 畫 ----

## 合批的零件：節點不畫，記下來等一下排進批次；其他照一般單位的畫法
func _paint(mi: MeshInstance3D, surface: ShaderMaterial) -> void:
	if mi.has_meta("scar"):
		return
	if not mi.has_meta("batch"):
		super._paint(mi, surface)
		if mi.has_meta("shade_mesh"):                    # 影子另外用內縮的簡單外形投（tools/blender/ships_kit.py 的 shade）
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var shade := MeshInstance3D.new()
			shade.mesh = mi.get_meta("shade_mesh")
			shade.layers = Gfx.LAYER_COLOR | Gfx.LAYER_IDENT      # 太陽只照顏色那一層；加上編號那一層，受損圖才不會抄到它
			shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			mi.get_node("Ident").add_child(shade)
		return
	mi.layers = 0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if not _batches.has(mi.mesh):
		_batches[mi.mesh] = {"nodes": [], "shade": mi.get_meta("shade", true)}
	_slot[mi] = [mi.mesh, _batches[mi.mesh].nodes.size()]
	_batches[mi.mesh].nodes.append(mi)

func _build_batches() -> void:
	var surface := Gfx.surface_material(data.pal)
	for mesh: Mesh in _batches:
		_batches[mesh].mm = _batch(mesh, _batches[mesh].nodes.size(), surface, _batches[mesh].shade)
		for n: MeshInstance3D in _batches[mesh].nodes:
			_put(n)
	var scars := find_children("*_scar", "MeshInstance3D", true, false)
	_scars = _batch((scars[0] as MeshInstance3D).mesh, scars.size(), surface, false)
	_scars.visible_instance_count = 0
	_batches[_scars.mesh] = {"mm": _scars}

func _batch(mesh: Mesh, count: int, surface: Material, shade: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true                                         # 相容性算繪只開 custom data 時會讀錯位置（全部變成燒黑），要連顏色一起開
	mm.use_custom_data = true
	mm.mesh = mesh
	mm.instance_count = count
	for i in count:
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(0, 0, 0, 0))
	for twin in 2:
		var g := MultiMeshInstance3D.new()
		g.multimesh = mm
		g.custom_aabb = AABB(-Vector3(20, 6, 60), Vector3(40, 36, 120))      # 固定的外框：砲塔一轉就重算外框太浪費
		g.layers = Gfx.LAYER_IDENT if twin else Gfx.LAYER_COLOR
		g.material_override = _ident if twin else surface
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if not twin and shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_base().add_child(g)
	return mm

## 座圈上露出斷口。它站的那座砲塔也一起飛了的話就不必
func _expose(scar: MeshInstance3D) -> void:
	var under: Part = parts.get(scar.get_parent().name)
	if _slot.has(scar) or (under and not under.alive):
		return
	_slot[scar] = [_scars.mesh, _scars.visible_instance_count]
	_scars.visible_instance_count += 1
	_put(scar)

## 批次裡的那一件消失
func _erase(n: MeshInstance3D) -> void:
	if _slot.has(n):
		(_batches[_slot[n][0]].mm as MultiMesh).set_instance_transform(_slot[n][1], Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
		_slot.erase(n)

func _base() -> Node3D:
	return get_node(data.body)

## 這個零件在船上的位置（不經過世界座標，船在動也不必重算）
func _seat_of(n: Node3D) -> Transform3D:
	var base := _base()
	var xf := Transform3D.IDENTITY
	var at: Node = n
	while at != base and at is Node3D:
		xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf

func _put(n: MeshInstance3D) -> void:
	if _slot.has(n):
		var s: Array = _slot[n]
		(_batches[s[0]].mm as MultiMesh).set_instance_transform(s[1], _seat_of(n))

## 要被拆下來拋出去了：批次裡的那一件消失，換成節點本身畫（battle/combat.gd 的 _detach）
func unhook(mi: MeshInstance3D) -> void:
	if mi.has_meta("stump"):
		_expose(mi.get_node(mi.get_meta("stump")))
		for c in mi.get_parent().get_children():              # 砲塔頂上已經被打掉的東西：斷口跟著砲塔走
			if c is MeshInstance3D and c.has_meta("scar"):
				_erase(c)
	for m in mounts:                                          # 飛走的砲管之後歸碎片管，還會被清掉：這座砲塔不能再去動它
		var j := m.barrels.find(mi)
		if j >= 0:
			m.barrels[j] = null
	if not _slot.has(mi):
		return
	_erase(mi)
	var p: Part = parts.get(mi.get_meta("part", ""))
	Gfx.dress(mi, p.materials[0] if p and not p.materials.is_empty() else Gfx.surface_material(data.pal), Gfx.ident_material(obj, 0.0))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if _batches[mi.mesh].shade else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## 部位的閃白、燒焦、熄燈抄進批次（只抄有變的）
func _sync() -> void:
	for k: String in parts:
		var p: Part = parts[k]
		if p.materials.is_empty():
			continue
		var m := p.materials[0]
		var now := Color(_param(m, "hit"), _param(m, "burn"), _param(m, "dark"), 0.0)
		if _mood.get(k) == now:
			continue
		_mood[k] = now
		for mi in p.meshes:
			if is_instance_valid(mi) and _slot.has(mi):
				(_batches[_slot[mi][0]].mm as MultiMesh).set_instance_custom_data(_slot[mi][1], now)

func _param(m: ShaderMaterial, what: String) -> float:
	var v: Variant = m.get_shader_parameter(what)
	return float(v) if v != null else 0.0

# ---- 動 ----

func _tick(dt: float) -> void:
	super._tick(dt)
	_busy = false
	for m in mounts:
		if m.ready_to_move():
			_drive(m, dt)
	_sync()
	if _busy or vel.length() > 0.01:
		set_process(true)

## 朝要瞄的方向轉、把砲管搖上去。先抬過擋路的東西再轉（實船也有射界限制器，砲管不會掃到自己的船）
func _drive(m: Mount, dt: float) -> void:
	var was := Vector2(m.bearing, m.pitch)
	var here := _clear(m, m.bearing)
	var next := _clear(m, move_toward(m.bearing, m.want, 0.09))
	var gap := Vector2(maxf(here.x, next.x), minf(here.y, next.y))
	m.pitch = move_toward(m.pitch, clampf(m.lift, gap.x, gap.y), maxf(float(m.spec.get("raise", 0.0)), hurry * 0.5) * dt)
	if m.arm == null or (m.pitch >= gap.x - 0.01 and m.pitch <= gap.y + 0.01):
		m.bearing = move_toward(m.bearing, m.want, maxf(float(m.spec.turn), hurry) * dt)
	var kicking := false
	for j in m.kick.size():
		if m.kick[j] < RUNOUT:
			m.kick[j] += dt
			kicking = true
	if kicking or was != Vector2(m.bearing, m.pitch):
		_busy = true
		_pose_mount(m)

## 砲管在這個方向最少、最多抬多高（弧度），才不會碰到自己的船
func _clear(m: Mount, bearing: float) -> Vector2:
	var cam: PackedFloat32Array = m.spec.get("cam", PackedFloat32Array())
	if cam.is_empty():
		return Vector2(float(m.spec.get("low", 0.0)), float(m.spec.get("high", 0.0)))
	var lid: PackedFloat32Array = m.spec.lid
	var f := wrapf(float(m.spec.mid) + bearing, 0.0, TAU) / TAU * cam.size()
	var a := int(f) % cam.size()
	var b := (a + 1) % cam.size()
	return Vector2(maxf(cam[a], cam[b]), minf(lid[a], lid[b]))

func _pose_mount(m: Mount) -> void:
	m.node.rotation.y = float(m.spec.mid) + m.bearing
	if m.arm:
		m.arm.rotation.x = -m.pitch
	for j in m.barrels.size():
		if m.barrels[j] == null:
			continue
		var t := m.kick[j]
		m.barrels[j].position.z = -RECOIL * (t / 0.05 if t < 0.05 else maxf(0.0, 1.0 - (t - 0.05) / (RUNOUT - 0.05)))
	for n: MeshInstance3D in m.node.find_children("*", "MeshInstance3D", true, false):
		_put(n)

## 一組砲一起瞄 target（世界座標）：方向與仰角只替整組算一次，轉不到的那幾座停在射界邊上。loft＝要抬多高才打得到（弧度，INF＝直接瞄）
func aim(battery: String, target: Vector3, loft := INF) -> void:
	var group: Array = batteries.get(battery, [])
	var mid := Vector3.ZERO
	var n := 0
	for m: Mount in group:
		if m.ready_to_move():
			mid += m.node.position
			n += 1
	if n == 0:
		return
	var to := _base().global_transform.affine_inverse() * target - mid / n
	var course := atan2(to.x, to.z)
	var up := loft if loft != INF else atan2(to.y, Vector2(to.x, to.z).length())
	for m: Mount in group:
		m.want = clampf(angle_difference(float(m.spec.mid), course), float(m.spec.from), float(m.spec.to))
		m.lift = clampf(up, float(m.spec.get("low", 0.0)), float(m.spec.get("high", 0.0)))
	wake()

## 收回平常的位置
func rest(battery: String) -> void:
	for m: Mount in batteries.get(battery, []):
		m.want = angle_difference(float(m.spec.mid), float(m.spec.rest))
		m.lift = float(m.spec.get("stow", 0.0))
	wake()

## 這一座轉到位、抬到位了沒（被自己的上層建築擋著、抬不到要的仰角，也算還沒）
func laid(m: Mount) -> bool:
	return m.ready_to_move() and absf(m.bearing - m.want) < 0.02 and absf(m.pitch - m.lift) < 0.02

func mount(key: String) -> Mount:
	for m in mounts:
		if m.key == key:
			return m
	return null

## 每個砲口現在的位置與方向（-Z 朝前的慣例不用；這裡 +Z 是砲彈飛出去的方向）
func muzzles(m: Mount) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var from: Node3D = m.arm if m.arm else m.node
	for i in (m.spec.get("muz", []) as Array).size():
		if i < m.barrels.size() and m.barrels[i] == null:
			continue                                              # 這根砲管已經被打掉了
		out.append(from.global_transform * Transform3D(Basis(), m.spec.muz[i]))
	return out

## 第 j 根砲管後座（火光、聲音、砲彈由呼叫的人處理）。只有砲管前後滑，仰角不動：開完砲不會放低再抬起來（主人 2026-12-29），換目標、改距離時才由 aim 改仰角
func kick(m: Mount, j: int) -> void:
	if j < m.kick.size():
		m.kick[j] = 0.0
		wake()

# ---- 壞 ----

## 還有沒有能打的砲：主砲（砲塔與至少一根砲管都在）、副砲、重高射砲都沒了，就算失去戰力
func armed() -> bool:
	for m in mounts:
		if not m.part or not m.part.alive or not ["main", "side", "heavy"].has(m.kind):
			continue
		if m.barrels.is_empty() or m.barrels.any(func(b: Node3D) -> bool: return b != null):
			return true
	return false

## 被打掉的砲往舷外飛：一般單位是往外彈開幾公尺，砲塔會落在自己的甲板上、穿進船裡
func toss(p: Part, _out: Vector3) -> Vector3:
	var at := _base().global_transform.affine_inverse() * p.center()
	var side := signf(at.x) if absf(at.x) > 0.5 else (1.0 if randf() < 0.5 else -1.0)
	return _base().global_transform.basis * Vector3(side * randf_range(8.0, 10.5), 0, randf_range(-1.5, 1.5)) + Vector3.UP * randf_range(8.0, 11.0)
