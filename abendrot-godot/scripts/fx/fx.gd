class_name Fx
extends Node3D
## 戰場特效：煙、塵、火花、閃光、火焰、爆炸、砲口焰、腳印、碎塊、飛脫的零件、焦痕。數值照舊版。

const SMOKE := Color(0.17, 0.15, 0.13)
const DUST := Color(0.72, 0.62, 0.44)

var particles := Particles.new(2200)
var decals := Decals.new(260)
var tracks := Decals.new(420)        # 友軍戰車的履帶印：自己一份，才不會把腳印、彈坑蓋掉
var chips := Chips.new()
var debris := Debris.new()
var trees := TreeFall.new()
var ruins := Collapse.new()
var screen := SmokeScreen.new()
var _flash := Vector4.ZERO

func _init() -> void:
	add_child(decals)
	add_child(tracks)
	add_child(particles)
	add_child(chips)
	add_child(debris)
	debris.fx = self
	add_child(trees)
	trees.fx = self
	add_child(ruins)
	ruins.fx = self
	add_child(screen)
	screen.fx = self

## 煙火、碎屑、地上的焦痕全部收掉（百科換一台單位）
func clear() -> void:
	particles.clear()
	chips.clear()
	decals.clear()

func _process(dt: float) -> void:
	_flash.w *= exp(-dt * 22.0)      # 閃光照亮周圍，很快熄掉
	RenderingServer.global_shader_parameter_set("px_flash", _flash)

func _dot(p: Vector3, v: Vector3, size: float, color: Color, alpha: float, life: float) -> Particles.Dot:
	var d := Particles.Dot.new()
	d.pos = p
	d.vel = v
	d.size = size
	d.color = Color(color, alpha)
	d.life = life
	return d

## 往上飄的煙
## along＝噴出來的東西原本的速度（飛機上冒的煙、火會先跟著飛機走一段）
func smoke(p: Vector3, count: int, size: float, color := SMOKE, life := 1.5, rise := 1.0, grow := 1.6, alpha := 0.95, along := Vector3.ZERO) -> void:
	for i in count:
		var d := _dot(p + Vector3(randf_range(-0.2, 0.2), randf_range(-0.1, 0.2), randf_range(-0.2, 0.2)),
			along + Vector3(randf_range(-0.4, 0.4) + 0.5, randf_range(0.8, 1.8) * rise, randf_range(-0.4, 0.4) + 0.3),
			size * randf_range(0.7, 1.2), color, alpha, randf_range(0.8, 1.3) * life)
		d.grow = grow
		d.drag = 0.5
		particles.add(d)

## 貼地往四周散開的塵土（腳步、落地）
func dust(p: Vector3, count: int, size: float, color := DUST) -> void:
	for i in count:
		var a := randf() * TAU
		var r := randf_range(1.0, 3.0)
		var d := _dot(p + Vector3(0, 0.15, 0), Vector3(cos(a) * r, randf_range(0.3, 1.2), sin(a) * r), size * randf_range(0.6, 1.1), color, 0.75, randf_range(0.4, 0.9))
		d.grow = 1.3
		d.drag = 2.5
		particles.add(d)

## 命中時噴出的火花
func sparks(p: Vector3, count: int, dir: Vector3, power := 9.0) -> void:
	for i in count:
		var v := (Vector3(randf_range(-1, 1), randf_range(-0.3, 1.2), randf_range(-1, 1)).normalized() + dir * randf() * 1.2) * power * randf_range(0.4, 1.2)
		var d := _dot(p, v, 0.11, Color(1, 0.66, 0.2), 1.0, randf_range(0.15, 0.5))
		d.kind = 2
		d.stretch = randf_range(2.5, 6.0)
		d.gravity = -18.0
		d.drag = 1.0
		particles.add(d)

## 一閃的星芒，並照亮周圍（light 越大照得越亮越遠）
func flash(p: Vector3, size: float, light := 3.0) -> void:
	var d := _dot(p, Vector3.ZERO, size, Color(1, 0.6, 0.2), 1.0, 0.09)
	d.kind = 1
	d.fade = false
	particles.add(d)
	_flash = Vector4(p.x, p.y + 0.4, p.z, light)

## 只照亮周圍，不畫星芒（開火特效自己畫火光，見 fx/gunfire.gd）
func light(p: Vector3, power: float) -> void:
	if power >= _flash.w:
		_flash = Vector4(p.x, p.y + 0.4, p.z, power)

## 一小團往上竄的火（持續呼叫就是燃燒）
func fire(p: Vector3, size := 0.5, along := Vector3.ZERO) -> void:
	var d := _dot(p + Vector3(randf_range(-0.25, 0.25), 0, randf_range(-0.25, 0.25)), along + Vector3(0.2, randf_range(1.2, 2.2), 0.1), size * randf_range(0.7, 1.3), Color(1, 0.5, 0.1), 1.0, randf_range(0.25, 0.5))
	d.kind = 3
	d.grow = -0.6
	particles.add(d)

## 某個地方猛然一震（爆炸、重砲開火、重物落地）。strength 是貼著震源時的幅度，reach 公尺外就感覺不到；由 battle.gd 換算成畫面震動
signal jolted(at: Vector3, strength: float, reach: float)

func jolt(at: Vector3, strength: float, reach := 70.0) -> void:
	jolted.emit(at, strength, reach)

## 爆炸：火球、上竄的火、貼地衝擊波與揚塵、土柱與土塊、焦痕、火花與拖尾的火星、殘煙、濃煙。爆炸聲也在這裡播，叫了這個就不要再叫 Sound.i.boom（疊兩份會破音）
func boom(p: Vector3, scale := 1.0) -> void:
	if Sound.i:
		Sound.i.boom(p, scale)
	flash(p, 3.6 * scale, 7.0 * scale)
	jolt(p, 0.5 * scale, 50.0 + 55.0 * scale)      # 小爆炸 80 公尺內、最大的約 200 公尺內感覺得到
	var s := scale
	var q := minf(scale, 2.8)
	var gy := Gfx.height(p.x, p.z)
	for i in int(12 * q):
		var a := randf() * TAU
		var r := randf_range(0.3, 1.4) * s
		var d := _dot(p + Vector3(cos(a) * r * 0.5, randf_range(0, 0.8) * s, sin(a) * r * 0.5), Vector3(cos(a) * r * 2.2, randf_range(1, 4.5) * s, sin(a) * r * 2.2), randf_range(0.8, 1.6) * s, Color(1, 0.5, 0.1), 1.0, randf_range(0.25, 0.6))
		d.kind = 3; d.grow = 0.7; d.drag = 2.6
		particles.add(d)
	for i in int(5 * q):
		var d := _dot(p + Vector3(randf_range(-0.4, 0.4) * s, randf_range(0.3, 1.2) * s, randf_range(-0.4, 0.4) * s), Vector3(randf_range(-0.6, 0.6), randf_range(2.5, 4.5) * s, randf_range(-0.6, 0.6)), randf_range(0.6, 1.0) * s, Color(0.95, 0.35, 0.08), 1.0, randf_range(0.5, 0.85))
		d.kind = 3; d.grow = 0.4; d.drag = 1.6
		particles.add(d)
	if p.y - gy < 2.0:               # 貼近地面才有的部分
		var n := int(26 * q)
		for i in n:
			var a := float(i) / n * TAU
			var v0 := randf_range(14, 20) * s
			var d := _dot(Vector3(p.x, gy + 0.25, p.z), Vector3(cos(a) * v0, randf_range(0.1, 0.5), sin(a) * v0), 0.55 * s, Color(0.82, 0.76, 0.62), 0.85, randf_range(0.35, 0.55))
			d.grow = 2.8; d.drag = 5.0
			particles.add(d)
		for i in int(16 * q):
			var a := randf() * TAU
			var v0 := randf_range(9, 13) * s
			var d := _dot(Vector3(p.x, gy + 0.2, p.z), Vector3(cos(a) * v0, randf_range(0.2, 0.8), sin(a) * v0), 0.9 * s, DUST, 0.8, randf_range(0.6, 1.0))
			d.grow = 2.2; d.drag = 4.0
			particles.add(d)
		for i in int(14 * q):
			var a := randf() * TAU
			var r := randf_range(0, 1.5)
			var d := _dot(Vector3(p.x + cos(a) * r * 0.4, gy + 0.3, p.z + sin(a) * r * 0.4), Vector3(cos(a) * r * 1.6, randf_range(6, 13) * s, sin(a) * r * 1.6), randf_range(0.5, 0.9) * s, Color(0.38, 0.31, 0.22), 0.9, randf_range(1.0, 1.7))
			d.grow = 2.2; d.drag = 2.2
			particles.add(d)
		for i in int(6 * q):
			var d := _dot(Vector3(p.x + randf_range(-1, 1) * s, gy + 0.3, p.z + randf_range(-1, 1) * s), Vector3(randf_range(-0.3, 0.3) + 0.3, randf_range(0.1, 0.4), randf_range(-0.3, 0.3) + 0.15), randf_range(0.8, 1.3) * s, Color(0.3, 0.28, 0.26), 0.7, randf_range(4.0, 6.5))
			d.grow = 1.2; d.drag = 0.6; d.delay = randf_range(0.5, 1.0)
			particles.add(d)
		splinter(Vector3(p.x, gy + 0.3, p.z), int(8 * q), Color(0.42, 0.34, 0.24), 8.0 * sqrt(s), 0.24)
		scorch(p, 1.6 + 1.7 * s)
		scorch(p, 0.8 + 0.9 * s)
	sparks(p, int(10 * q), Vector3.UP, 13.0)
	for i in int(6 * q):                 # 往外拋的燃燒碎屑，拖著尾巴劃弧線落下
		var d := _dot(p + Vector3(0, 0.3, 0), Vector3(randf_range(-1, 1), randf_range(0.6, 1.6), randf_range(-1, 1)).normalized() * randf_range(8, 15) * sqrt(s), 0.13, Color(1, 0.6, 0.2), 1.0, randf_range(0.8, 1.4))
		d.kind = 2; d.stretch = 4.0; d.gravity = -14.0; d.drag = 0.3
		particles.add(d)
	for i in int(10 * q):
		var d := _dot(p + Vector3(randf_range(-0.5, 0.5) * s, randf_range(0.5, 1.5) * s, randf_range(-0.5, 0.5) * s), Vector3(randf_range(-0.8, 0.8) + 0.4, randf_range(2, 4.2) * s, randf_range(-0.8, 0.8) + 0.2), randf_range(1.0, 1.6) * s, Color(0.2, 0.19, 0.18), 0.95, randf_range(2.6, 4.2))
		d.grow = 2.2; d.drag = 1.1; d.delay = randf_range(0.12, 0.3)
		particles.add(d)

## 砲口焰。big＝主砲（有閃光和較長的火舌），否則是機砲
func muzzle(p: Vector3, dir: Vector3, big: bool) -> void:
	for i in (8 if big else 3):
		var k := randf_range(0.3, 1.0)
		var d := _dot(p + dir * k * (1.2 if big else 0.4), dir * randf_range(4, 16) * (1.0 if big else 0.5) + Vector3(randf_range(-1, 1), randf_range(-0.5, 1), randf_range(-1, 1)), randf_range(0.45, 0.9) if big else randf_range(0.14, 0.28), Color(1, 0.62, 0.2), 1.0, randf_range(0.05, 0.13))
		d.kind = 3; d.grow = 1.8; d.drag = 7.0
		particles.add(d)
	if not big:
		if randf() < 0.5:
			var d := _dot(p + dir * 0.3, Vector3.ZERO, randf_range(0.4, 0.6), Color(1, 0.75, 0.35), 1.0, 0.04)
			d.kind = 1; d.fade = false
			particles.add(d)
		return
	flash(p, 2.2, 3.5)
	var star := _dot(p + dir * 1.2, Vector3.ZERO, 1.6, Color(1, 0.7, 0.3), 1.0, 0.06)
	star.kind = 1; star.fade = false
	particles.add(star)
	for i in 5:
		var d := _dot(p + dir * randf_range(0.6, 2.2), dir * randf_range(1, 3), randf_range(0.6, 1.0), Color(1, 0.55, 0.15), 1.0, randf_range(0.08, 0.16))
		d.kind = 3; d.grow = 0.8; d.drag = 4.0
		particles.add(d)

## 往四周噴的碎塊
func splinter(p: Vector3, count: int, color: Color, power := 5.0, size := 0.16) -> void:
	for i in count:
		var f := randf_range(0.7, 1.15)
		chips.add(p, Vector3(randf_range(-1, 1) * power, randf_range(0.5, 1.4) * power, randf_range(-1, 1) * power),
			Vector3(randf_range(0.4, 1.4), randf_range(0.3, 0.8), randf_range(0.6, 1.9)) * size, Color(color.r * f, color.g * f, color.b * f))

## 一顆自訂的粒子（曳光、火舌等零星效果用）
func dot(p: Vector3, v: Vector3, size: float, color: Color, life: float, kind := 0) -> Particles.Dot:
	var d := _dot(p, v, size, color, color.a, life)
	d.kind = kind
	particles.add(d)
	return d

## 地面焦痕
func scorch(p: Vector3, size: float) -> void:
	decals.stamp(Vector3(p.x, Gfx.height(p.x, p.z) + 0.05, p.z), size, Color(0.16, 0.14, 0.12, 0.8), true)

## 腳印。座機是長方形，敵機是一攤壓痕
func footprint(p: Vector3, foot_yaw: float, is_player: bool) -> void:
	decals.stamp(p + Vector3(0, 0.04, 0), 0.7 if is_player else 1.15, Color(0.5, 0.4, 0.28, 0.62), not is_player, 1.6 if is_player else 1.0, foot_yaw)
