class_name LandingShells
extends RefCounted
## 從登陸艇頭上飛過去的艦砲砲彈：從背後的海面飛向岸上，落地炸開。這裡只管怎麼飛、長什麼樣子、什麼聲音；
## 打哪裡、打壞什麼由 battle/naval_support.gd 決定（落地時呼叫 landed 告訴它是哪一發）。
## 用法：每一組齊射 add() 一次（幾根砲管就給幾個落點），最後 launch()。
## 鏡頭留在船上，不跟著砲彈跑（主人 2026-12-29：「炮彈飛過去的鏡頭可以改掉」）：人站在船上，看到的就是頭上一道光、一聲呼嘯，然後岸上炸開。

const FLIGHT := 1.25             # 從船尾後方的空中飛到岸上幾秒
const LEAD := 0.62               # 呼嘯聲比砲彈早幾秒響：錄音要先由遠而近
const LONG := 1.7                # 模型放大：照真的 1.71 公尺畫，幾十公尺外只剩幾個像素
const FROM := Vector3(3, 21, -30)      # 從船中心的哪個方向飛進來：貼著頭頂過去，才看得到砲彈本身
const PAIR := 5.0                # 同一座砲塔的砲彈，在空中左右隔多遠：看得出是一發一發的
const SHIFT := 2.5               # 下一座砲塔的砲彈往旁邊錯開多遠：排在前一座的兩發中間
const LAYER := 2.6               # 下一座砲塔的砲彈，飛得高多少
const BANG := "impact"           # 落地的爆炸聲（tools/sound/mix_impact.py）

class Shell:
	var at: Vector3              # 落在哪裡
	var off: Vector3             # 在空中錯開多少
	var after: float             # 晚幾秒出現
	var loud: float              # 落地多大聲
	var small := false           # 落得遠：塵土少畫一些
	var node: MeshInstance3D

var battle: Node
var clock := 0.0
var landed := Callable()                 # 落地時呼叫，參數＝第幾發
var shells: Array[Shell] = []
var _from := Vector3.ZERO
var _whooshes: Array[float] = []         # 呼嘯聲：第幾秒播，一組一聲
var _flown := 0                          # 呼嘯聲播了幾次

## 加一組齊射。barrels＝每座砲塔幾根砲管、at＝每一發落在哪裡、after＝這一組晚幾秒、side＝整組往旁邊錯開多遠、
## first、rest＝第一發與其他幾發落地多大聲（全部一樣大會糊成一片）、small＝落得遠，塵土少畫一些
func add(barrels: Array[int], at: Array[Vector3], after: float, side: float, first: float, rest: float, small := false) -> void:
	_whooshes.append(after - LEAD)
	var i := 0
	for turret in barrels.size():
		for j in barrels[turret]:
			var s := Shell.new()
			s.at = at[i]
			s.off = Vector3(side + (j - (barrels[turret] - 1) * 0.5) * PAIR + turret * SHIFT, turret * LAYER, 0)
			s.after = after + turret * Warships.RIPPLE + j * Warships.STAGGER      # 和砲口噴火的順序一樣
			s.loud = first if i == 0 else rest
			s.small = small
			shells.append(s)
			i += 1

## 從 from 飛出去；wait＝幾秒後第一發出現
func launch(owner: Node, from: Vector3, wait: float) -> void:
	battle = owner
	clock = -wait
	_from = from
	var ident := Gfx.ident_material(Gfx.next_obj(), 0.0)
	var surface := ShaderMaterial.new()
	surface.shader = Gfx.UNIT_SHADER
	for s in shells:
		s.node = MeshInstance3D.new()
		s.node.mesh = load("res://assets/ships/shell_38.res")
		s.node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		Gfx.dress(s.node, surface, ident)
		battle.view.world.add_child(s.node)
	step(0.0)

## 第 i 發飛到全程的幾成時在哪裡：越飛越低，最後陡陡地砸下去
func path(i: int, u: float) -> Vector3:
	var from: Vector3 = _from + shells[i].off
	var p := from.lerp(shells[i].at, u)
	p.y = lerpf(from.y, shells[i].at.y, u * u)
	return p

func progress(i: int) -> float:
	return clampf((clock - shells[i].after) / FLIGHT, 0.0, 1.0)

func step(dt: float) -> void:
	clock += dt
	if _flown < _whooshes.size() and clock > _whooshes[_flown]:
		_flown += 1
		Sound.i.play("flyover", 0.85 if _flown == 1 else 0.6)
	for i in shells.size():
		var n := shells[i].node
		if n == null:
			continue
		n.visible = clock > shells[i].after
		var u := progress(i)
		var p := path(i, u)
		if u >= 1.0:
			shells[i].node = null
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
	var s := shells[i]
	NavalBlast.strike(battle.fx, s.at, randf_range(1.1, 1.45), s.small)
	Sound.i.play(BANG, s.loud)
	if landed.is_valid():
		landed.call(i)

## 全部落地了
func over() -> bool:
	return shells.all(func(s: Shell) -> bool: return s.node == null)

func clear() -> void:
	for s in shells:
		if s.node:
			s.node.queue_free()
	shells.clear()
