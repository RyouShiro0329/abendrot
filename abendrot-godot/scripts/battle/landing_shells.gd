class_name LandingShells
extends RefCounted
## 從登陸艇頭上飛過去的那一輪艦砲：俾斯麥號四發、羅德尼號三發，從背後的海面飛向岸上，砸在碉堡前面。只有畫面和聲音，不會真的打壞東西（岸上的工事是玩家的事）。
## 鏡頭留在船上，不跟著砲彈跑（主人 2026-12-29：「炮彈飛過去的鏡頭可以改掉」）：人站在船上，看到的就是頭上一道光、一聲呼嘯，然後岸上炸開。

const FLIGHT := 1.25             # 從船尾後方的空中飛到岸上幾秒
const WAIT := 0.55               # 換到這個鏡頭後幾秒，第一發飛進來
const LEAD := 0.62               # 呼嘯聲比砲彈早幾秒響：錄音要先由遠而近
const OFFSETS := [Vector3(0, 0, 0), Vector3(6, 3, 0), Vector3(-5, 5, 0), Vector3(3, 8, 0), Vector3(-9, 2, 0), Vector3(-4, 7, 0), Vector3(-13, 6, 0)]      # 每一發在空中錯開多少
const AFTER := [0.0, 0.16, 0.3, 0.45, 1.05, 1.2, 1.36]      # 每一發晚幾秒：前四發俾斯麥號，後三發羅德尼號
const SPREAD := [Vector2(-7, -13), Vector2(12, -9), Vector2(-21, -5), Vector2(4, -19), Vector2(26, -14), Vector2(-34, -11), Vector2(17, -22)]      # 落在工事前面與兩旁多遠
const LONG := 1.7                # 模型放大：照真的 1.71 公尺畫，幾十公尺外只剩幾個像素
const FROM := Vector3(3, 21, -30)      # 從船中心的哪個方向飛進來：貼著頭頂過去，才看得到砲彈本身
const BANG := "impact"           # 落地的爆炸聲（tools/sound/mix_impact.py）
const REACH := 170.0             # 岸上的工事離水邊多遠以內才算這一輪的目標

var battle: Node
var clock := 0.0
var _from := Vector3.ZERO
var _at: Array[Vector3] = []             # 每一發落在哪裡
var _nodes: Array[MeshInstance3D] = []
var _flown := 0                          # 呼嘯聲播到第幾輪

func fire(owner: Node, boat: Vector3) -> void:
	battle = owner
	clock = -WAIT
	var x := boat.x
	_from = Vector3(x, 0, boat.z) + FROM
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
		var p := mid + Vector3(SPREAD[i].x, 0, SPREAD[i].y)
		p.y = Gfx.height(p.x, p.z)
		_at.append(p)
		var mi := MeshInstance3D.new()
		mi.mesh = load("res://assets/ships/shell_38.res")
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Gfx.dress(mi, surface, ident)
		battle.view.world.add_child(mi)
		_nodes.append(mi)
	step(0.0)

## 第 i 發飛到全程的幾成時在哪裡：越飛越低，最後陡陡地砸下去
func path(i: int, u: float) -> Vector3:
	var from: Vector3 = _from + OFFSETS[i]
	var p := from.lerp(_at[i], u)
	p.y = lerpf(from.y, _at[i].y, u * u)
	return p

func progress(i: int) -> float:
	return clampf((clock - AFTER[i]) / FLIGHT, 0.0, 1.0)

func step(dt: float) -> void:
	clock += dt
	if _flown < 2 and clock > (AFTER[4] if _flown == 1 else 0.0) - LEAD:
		_flown += 1
		Sound.i.play("flyover", 0.85 if _flown == 1 else 0.6)
	for i in _nodes.size():
		var n := _nodes[i]
		if n == null:
			continue
		n.visible = clock > AFTER[i]
		var u := progress(i)
		var p := path(i, u)
		if u >= 1.0:
			_nodes[i] = null
			n.queue_free()
			_strike(i)
			continue
		var dir := (path(i, minf(1.0, u + 0.01)) - path(i, u - 0.01)).normalized()
		n.global_transform = Transform3D(Basis.looking_at(-dir, Vector3.UP).scaled(Vector3.ONE * LONG), p)
		if dt > 0.0 and n.visible:
			var pace := p.distance_to(path(i, u - dt / FLIGHT))      # 這一幀飛了多遠：光尾和白痕要連成一條，不能一點一點的
			var glow: Particles.Dot = battle.fx.dot(p - dir * (pace * 0.5 + 1.0), dir * 180.0, 0.32, Color(1, 0.6, 0.26), 0.07, 2)      # 彈底的曳光
			glow.stretch = pace / 0.32
			glow.fade = false
			if u < 0.8:                  # 空氣被撕開的白痕，很快就散
				for k in 4:
					var trail: Particles.Dot = battle.fx.dot(p - dir * (2.4 + pace * k / 4.0), Vector3(randf_range(-0.6, 0.6), randf_range(-0.4, 0.4), 0), 0.9, Color(0.84, 0.76, 0.68, 0.7), randf_range(0.3, 0.5), 0)
					trail.grow = 1.2

## 砸在岸上：火光、土柱、爆炸聲同一刻（主人 2026-12-29：「音效要配合畫面」；照聲速算要晚 0.6 秒，聽起來像沒對準）。長什麼樣子見 fx/naval_blast.gd
func _strike(i: int) -> void:
	NavalBlast.strike(battle.fx, _at[i], randf_range(1.1, 1.45))
	Sound.i.play(BANG, [1.5, 0.85, 0.85, 0.85, 1.25, 0.7, 0.7][i])      # 兩波的第一發最響：全部一樣大會糊成一片

func clear() -> void:
	for n in _nodes:
		if n:
			n.queue_free()
	_nodes.clear()
