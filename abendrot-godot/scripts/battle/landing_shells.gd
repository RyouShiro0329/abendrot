class_name LandingShells
extends RefCounted
## 跟拍的那一輪艦砲：四發 38 公分砲彈從船隊頭上飛過去，依序砸在岸上碉堡的前面。只有畫面和聲音，不會真的打壞東西（岸上的工事是玩家的事）。
## 飛行路線壓低、放慢：真的砲彈從十幾公里外落下來，跟拍看不到船隊和灘頭的關係。

const FLIGHT := 3.0              # 第一發從入鏡到落地幾秒
const GAP := 0.17                # 下一發晚幾秒：一座砲塔兩根砲管輪流
const OFFSETS := [Vector3(0, 0, 0), Vector3(3.4, 1.5, 0), Vector3(-3.0, 2.6, 0), Vector3(1.6, 4.4, 0)]      # 四發在空中錯開多少
const LONG := 1.5                # 模型放大：照真的 1.71 公尺畫，隔幾公尺看只剩十幾個像素
const RISE := 9.0                # 路線中段比兩端連線高多少
const START := 172.0             # 從離岸多遠的海面上空開始
const REACH := 170.0             # 岸上的工事離水邊多遠以內才算這一輪的目標

var battle: Node
var clock := 0.0
var _from := Vector3.ZERO
var _at: Array[Vector3] = []             # 每一發落在哪裡
var _nodes: Array[MeshInstance3D] = []

func fire(owner: Node, x: float) -> void:
	battle = owner
	clock = 0.0
	_from = Vector3(x + 5.0, 13.0, MapGeo.shore(x) - START)
	var forts: Array[Unit] = []
	for u: Unit in battle.combat.units:
		if u.alive and Bunkers.PLANS.has(u.scene_file_path.get_file().get_basename()) and absf(u.pos.x - x) < 95.0 and u.pos.z < MapGeo.shore(x) + REACH and u.visible:
			forts.append(u)
	forts.sort_custom(func(a: Unit, b: Unit) -> bool: return absf(a.pos.x - x) < absf(b.pos.x - x))
	var mid := forts[0].pos if not forts.is_empty() else Vector3(x, 0, MapGeo.shore(x) + 125.0)
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	var surface := ShaderMaterial.new()
	surface.shader = Gfx.UNIT_SHADER
	for i in OFFSETS.size():
		var p := mid + Vector3([-7.0, 8.0, -15.0, 3.0][i], 0, [-11.0, -7.0, -4.0, -15.0][i])      # 落在工事前面與兩旁
		p.y = Gfx.height(p.x, p.z)
		_at.append(p)
		var mi := MeshInstance3D.new()
		mi.mesh = load("res://assets/ships/shell_38.res")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Gfx.dress(mi, surface, ident)
		battle.view.world.add_child(mi)
		_nodes.append(mi)
	step(0.0)

## 第 i 發飛到全程的幾成時在哪裡。只有中段抬高，落地前才壓下去
func path(i: int, u: float) -> Vector3:
	var from: Vector3 = _from + OFFSETS[i]
	return from.lerp(_at[i], u) + Vector3.UP * RISE * 4.0 * u * (1.0 - u)

func progress(i: int) -> float:
	return clampf((clock - i * GAP) / FLIGHT, 0.0, 1.0)

func step(dt: float) -> void:
	clock += dt
	for i in _nodes.size():
		var n := _nodes[i]
		if n == null:
			continue
		var u := progress(i)
		var p := path(i, u)
		if u >= 1.0:
			_nodes[i] = null
			n.queue_free()
			Impact.blast(battle.fx, _at[i], 11.0, false)
			Sound.i.boom(_at[i], 2.0)
			battle.rig.shake = maxf(battle.rig.shake, 0.4)
			continue
		var dir := (path(i, minf(1.0, u + 0.01)) - path(i, u - 0.01)).normalized()
		n.global_transform = Transform3D(Basis.looking_at(-dir, Vector3.UP).scaled(Vector3.ONE * LONG), p)
		if dt > 0.0 and i * GAP < clock:
			var glow: Particles.Dot = battle.fx.dot(p - dir * 1.2, dir * 80.0, 0.34, Color(1, 0.62, 0.26), 0.05, 2)      # 彈底的曳光
			glow.stretch = 1.6
			glow.fade = false

## 鏡頭跟著第一發：從後上方追，快到岸上就慢下來停住，讓砲彈自己飛過去砸下來
func view() -> Array[Vector3]:
	var far := _from.distance_to(_at[0])
	var lead := progress(0) * far - 8.0
	var stop := far - 46.0
	var s := -10.0 * log(exp(-lead / 10.0) + exp(-stop / 10.0))
	var u := s / far
	var eye := path(0, u) + Vector3(1.7, 1.5, 0)
	eye.y = maxf(eye.y, Gfx.height(eye.x, eye.z) + 5.0)
	var goal := path(0, clampf(maxf(progress(0), u) + 0.12, 0.0, 1.0))
	return [eye, goal]

func clear() -> void:
	for n in _nodes:
		if n:
			n.queue_free()
	_nodes.clear()
