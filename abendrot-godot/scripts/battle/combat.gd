class_name Combat
extends Node
## 傷害規則（照舊版）：裝甲（打不打得穿的判定在 battle/pierce.gd）、擊穿與致命一擊、爆風、部位破壞的後果、殉爆、擊毀、場景物件受擊。
## 座機的手臂、腿、背部掛載打壞是停擺、不會掉（_stall），裝甲板會被打飛（_tear），空投維修箱有新的可以換上（refit）；怎麼修在 battle/repair.gd。
## 沒有做：連線同步、反應爐熔毀（諸神黃昏，等級一戰區用不到）。

## 戰場上要跳出的文字（位置、內容、樣式：r 紅、y 黃、g 灰、w 白、o 橘）。介面做好之前先由 battle.gd 印出來
signal noted(at: Vector3, text: String, style: String)
## 要用橫幅顯示的重要訊息
signal announced(text: String)
## 有單位被擊毀（ammo＝彈藥殉爆）
signal killed(unit: Unit, ammo: bool)
## 畫面要震一下
signal shaken(amount: float)
## 有敵方單位中彈（小隊會因此進入交戰）
signal hit(unit: Unit)
## 座機的手臂、腿或背部掛載停擺了（噴火器的油瓶會因此起火，battle/close_arms.gd）
signal stalled(part: Part)
## 座機最近一次打中敵人：{unit, text, style, at}（右上角受損圖用，顯示 2.5 秒）
var last_hit := {}

const SHOCK := 0.12                  # 打在外掛部位的傷害，另外有這麼多會傳到車體
const STATIC_ARMOR := "agkqryojf"    # 這些種類的車體不分正面側面，一律用部位自己的裝甲值

var fx: Fx
var map: GameMap
var units: Array[Unit] = []          # 還活著的敵方單位
var wrecks: Array[Unit] = []
var player: Unit
var ai: EnemyAI                      # 接管火砲與載具「還能不能打」要問它（動力壞掉後的存量記在那裡）
var last_result := Pierce.THROUGH       # 最近一發直射彈的結果（battle/pierce.gd）
var last_damage := 0.0               # 那一發扣了多少
var focus: Part                      # 座機目前鎖定的部位（天賦「弱點分析」用）
var player_era := 0                  # 座機還剩幾塊反應裝甲
var player_hit_time := -1e9          # 座機上次中彈的時間
# 下面幾項由 battle/player_control.gd 在出擊時設定、戰鬥中更新
var player_loud := 1.0               # 被發現距離的倍率（引擎、液壓、套件）
var player_noise := 0.0              # 開火的聲響還剩幾秒（期間附近的敵人會被驚動）
var player_smoke_until := -1e9       # 座機的煙幕放到什麼時候
var player_mesh := 0.0               # 側裙鐵絲網還剩多少耐久（0＝沒裝或破了）
var player_kit_hp := 0.0             # 英系套件還剩多少耐久（0＝沒裝或被打掉）
var player_rack := 0.08              # 座機被打穿車體時彈架誘爆的機率（濕式彈架 3%）
var player_rkt := 1.0                # 座機的爆風打在敵方腿與履帶上的倍率（英系套件）
## 側裙網破了、英系套件被打掉
signal fitting_lost(what: String)
var clock := 0.0
var _small_label := 0.0              # 機砲命中的數字不要每發都跳
var _tally := HitTally.new()          # 座機被小口徑打中的傷害字
var stats := BattleStats.new()        # 命中率、傷害來源等數字，給戰後數據報告

func _process(dt: float) -> void:
	clock += dt
	_small_label -= dt
	_tally.step(dt, self)
	var burning: Array[Unit] = wrecks.duplicate()
	if player and not player.alive:
		burning.append(player)
	for w in burning:
		if is_instance_valid(w) and w.burn_tick(dt):
			var c := ember(w) + Vector3(randf_range(-0.6, 0.6), 0.3, randf_range(-0.8, 0.8))
			fx.smoke(c, 1, 1.3 * minf(1.0, w.burn / 8.0 + 0.3), Fx.SMOKE, 2.8)
			if w.burn > 4.0 and randf() < 0.5:
				fx.fire(c, 0.6)

## 殘骸從哪裡悶燒冒煙：車體中心；整座垮掉的建築是瓦礫堆的頂端（fx/collapse.gd 記的）
func ember(w: Unit) -> Vector3:
	if w.has_meta("ember"):
		return w.get_meta("ember")
	var hull := w.hull()
	return hull.center() if hull else w.pos + Vector3(0, 1, 0)

func _later(sec: float, f: Callable) -> void:
	get_tree().create_timer(sec, false).timeout.connect(f)

func _tone(u: Unit) -> Color:
	var v := Gfx.hex(int(u.data.pal[1]))
	return Color(v.x, v.y, v.z)

## 車體裝甲用各單位自己的值（主人 2026-12-23 看過前後差異後同意打開）。正面＝資料裡的裝甲值，側面六成、頂面四成、背面三成五。
## 原本沿襲舊版的通用表：不管資料寫多少，機動部隊與接管火砲的車體一律正面 75／側面 45／背面 25／頂面 30——重戰車和機車一樣硬。
## 開發參數 --oldarmor 可以切回舊表比較。
static var own_armor := true

## 座機的加掛裝甲：從 from 這個方向（由座機指向來襲的一側）打來，車體多加多少裝甲值。左右各 45 度以內算正面，
## 再往後到 135 度算側面，背後沒有；裝甲板跟著上半身轉，所以看上半身的朝向
func cover(p: Part, from: Vector3) -> float:
	if p.front <= 0.0 and p.side <= 0.0:
		return 0.0
	var v := Vector2(from.x, from.z).rotated(p.unit.aim_yaw)
	if absf(v.x) > absf(v.y):
		return p.side
	return p.front if v.y > 0.0 else 0.0

## 車體依中彈方向決定裝甲：正面最厚、背面最薄、頂部和底部也薄
func _armor(p: Part, n: Vector3) -> float:
	var u := p.unit
	if not p.main or u.is_player or (u.kind != "" and STATIC_ARMOR.contains(u.kind)):
		return p.armor
	var ln := (u.get_node(u.data.root) as Node3D).global_transform.basis.inverse() * n
	var tank := u.kind == "t"
	if u.kind == "i":
		return 170.0 if ln.z > 0.5 else (60.0 if ln.z < -0.5 else (50.0 if absf(ln.y) > 0.6 else 100.0))
	if own_armor and not u.data.get("cas", false):
		# 各單位用自己資料裡的裝甲值當正面，側面六成、頂面四成、背面三成五（比例照原本通用表的 75／45／30／25）
		var k := 1.0 if ln.z > 0.5 else (0.35 if ln.z < -0.5 else (0.4 if absf(ln.y) > 0.6 else 0.6))
		return maxf(1.0, p.armor * k) * (0.75 if u.data.get("hover", false) else 1.0)
	var a := 0.0
	if ln.z > 0.5:
		a = 165.0 if u.data.get("cas", false) else (120.0 if tank else 75.0)
	elif ln.z < -0.5:
		a = 35.0 if tank else 25.0
	elif absf(ln.y) > 0.6:
		a = 30.0
	else:
		a = 60.0 if tank else 45.0
	return a * (0.75 if u.data.get("hover", false) else 1.0)

## 一發直射彈命中某個部位。pen 穿深、dmg 傷害、n 命中面的法線、dir 彈道方向、at 命中點、big＝主砲等級的大口徑；mine＝座機打的；
## src＝誰打的（數據報告用：座機的武器名稱，或敵方單位、地雷等的名稱）；blunt＝高爆彈（碰到就炸，不會跳彈）；quiet＝不跳字（霰彈一發好幾顆，合起來只跳一次，見 shots.gd 的 Volley）
func hurt(p: Part, pen: float, dmg: float, n: Vector3, dir: Vector3, at: Vector3, big: bool, mine := false, src := "", blunt := false, quiet := false) -> void:
	var u := p.unit
	var tell := not u.is_player and u.alive and not quiet      # 殘骸被打到還是有火花與聲音，但不跳字（主人 2026-12-26）
	if not p.alive and u.alive and not u.is_player:
		p = u.hull()
	u.wake()
	u.struck = dir
	var ca := clampf(-n.dot(dir), 0.12, 1.0)          # 入射角越斜，等效裝甲越厚
	var wall := Pierce.masonry(p)
	var result := Pierce.judge(pen, _armor(p, n) + cover(p, -dir), ca, wall, blunt)
	var held := result != Pierce.THROUGH               # 沒打穿
	var d := dmg * randf_range(0.85, 1.15)
	if mine and not u.is_player:
		if p == focus and Progress.has("f6"):
			d *= 1.1                                  # 弱點分析
		if not big and Progress.has("sX") and ai and ai.brain(u):
			ai.brain(u).suppressed_until = clock + 3.0   # 壓制射擊
		if not big and Progress.has("s4"):
			u.tagged_until = clock + TAG_TIME            # 曳光指示
	var crit := not held and big and randf() < 0.12
	var size := Gunfire.tier(dmg, big)                # 口徑等級，決定火花與聲音的大小
	p.set_hit(1.0 if big else 0.55)
	var side := p.key == "plL" or p.key == "plR"
	if p.bolted and p.down:                           # 凹陷的加掛裝甲還擋在前面：裝甲值照算，打得穿的才傷到後面的車體
		p = u.hull()
	if held:
		d *= 0.5 if p.kind == "plate" else 0.25
		if result == Pierce.GLANCE:
			Impact.ricochet(fx, at, dir - n * 2.0 * dir.dot(n), size)
			Sound.i.ricochet(at, size)
		else:
			Impact.stopped(fx, at, n, size, _tone(u), wall)
			Sound.i.stopped(at, size, wall)
		if tell and big:
			last_hit = {unit = u, text = Pierce.WORD[result], style = "g", at = clock, pos = at}
		if tell and (big or _small_label <= 0.0):
			noted.emit(at, Pierce.WORD[result], "g")
			_small_label = 0.3
	else:
		if crit:
			d *= 1.7
		Impact.pierce(fx, at, n, size, _tone(u))
		if big:
			Sound.i.hit(at, size)
			if tell:
				noted.emit(at, ("致命一擊 -" if crit else "-") + str(roundi(d)), "r" if crit else "w")
				last_hit = {unit = u, text = "擊穿 -%d" % roundi(d), style = "y", at = clock, pos = at}
		elif tell and _small_label <= 0.0:
			noted.emit(at, "-" + str(roundi(d * 3.0)), "w")
			last_hit = {unit = u, text = "擊穿 -%d" % roundi(d * 3.0), style = "y", at = clock, pos = at}
			_small_label = 0.3
	if u.is_player:
		player_hit_time = clock
		if not held and big and player_era > 0 and (p.main or p.kind == "plate"):
			d *= 0.2
			player_era -= 1
			noted.emit(at, "反應裝甲作動（剩 %d）" % player_era, "y")
			fx.flash(at, 1.8, 3.0)
		if not held and big and p.main and randf() < player_rack:
			d += 28.0
			noted.emit(at, "彈架誘爆", "r")
		if player_mesh > 0.0 and side:    # 側裙鐵絲網：側面中彈就耗損，小口徑傷害打七折
			player_mesh -= 6.0 if big else 10.0
			if not big:
				d *= 0.7
			_mesh_check()
		_kit_wear(d)
		var lp := at + Vector3(0, 1.35, 0)
		if held:                                      # 對座機來說只分「彈開」和「擋下來」：打不打得過是對方的事
			var word: String = Pierce.WORD[Pierce.GLANCE if result == Pierce.GLANCE else Pierce.STUCK]
			var said := "%s -%d" % [word, roundi(d)] if big else _tally.held(word, d)
			if said != "":
				noted.emit(lp, said, "g")
		elif big:
			noted.emit(lp, ("致命一擊 " if crit else "") + p.label + " -" + str(roundi(d)), "r")
		else:
			_tally.add(p, d, at)
	var shock := SHOCK if u.alive and not p.main and not held and big else 0.0      # 大口徑打穿外掛部位，震波也傷到車體
	if u.is_player:
		stats.took(src, d * (1.0 + shock))
	elif mine and u.alive:
		u.claimed = true
		stats.dealt(src, d * (1.0 + shock))
	p.hp -= d
	last_result = result
	last_damage = d * (1.0 + shock)
	if p.down and big and not held:
		p.fix = 0.0                                   # 停擺的部位又被大口徑打穿：應急從頭來
	if mine and big and not held and Progress.has("fX") and p.main and u.alive and p.alive and not u.is_player and randf() < Progress.rack_chance():
		p.hp = 0.0                                    # 彈藥架獵手
		noted.emit(at + Vector3(0, 1.5, 0), "彈藥架命中", "r")
	if not u.is_player and u.alive:
		hit.emit(u)
	u.hull().hp -= d * shock
	p.raise_burn((1.0 - maxf(p.hp, 0.0) / p.max_hp) * 0.5)
	if u.alive:
		if p.hp <= 0.0 and p.alive:
			break_part(p, dir)
		if u.alive and u.hull().hp <= 0.0:
			break_part(u.hull(), dir)
	elif p.hp <= 0.0 and p.main and Bunkers.stands(u):
		cave_in(u)                               # 失去戰力但還站著的碉堡：繼續轟，牆撐不住了照樣垮
	elif p.hp <= 0.0 and p.kind != "":
		break_part(p, dir, true)
	if u.is_player:
		shaken.emit(0.45 if big else 0.06)

## 曳光指示：被座機機砲打中的敵人標記 TAG_TIME 秒。標記中的敵人不管多遠小地圖都看得到（ui/hud.gd），支援轟炸對它的傷害 +6%（battle/support.gd）
const TAG_TIME := 8.0

func tagged(u: Unit) -> bool:
	return u.alive and clock < u.tagged_until

func _mesh_check() -> void:
	if player_mesh <= 0.0:
		player_mesh = 0.0
		noted.emit(player.pos + Vector3(0, 3.5, 0), "側裙鐵絲網被打斷", "r")
		fitting_lost.emit("mesh")

## 英系套件會被打掉：每次受傷扣傷害的 35%
func _kit_wear(d: float) -> void:
	if player_kit_hp <= 0.0:
		return
	player_kit_hp -= d * 0.35
	if player_kit_hp <= 0.0:
		player_kit_hp = 0.0
		noted.emit(player.pos + Vector3(0, 3.5, 0), "野戰套件被打掉", "r")
		fitting_lost.emit("kit")

## 座機的噴火器燒到一個部位：不看裝甲厚薄，照實扣；混凝土、沙包和建築燒不動。回傳扣了多少
func scorch(p: Part, dmg: float, src: String) -> float:
	var u := p.unit
	if not p.alive or not u.alive or Pierce.masonry(p):
		return 0.0
	u.wake()
	u.claimed = true
	stats.dealt(src, dmg)
	p.hp -= dmg
	p.raise_burn((1.0 - maxf(p.hp, 0.0) / p.max_hp) * 0.7)
	hit.emit(u)
	if p.hp <= 0.0:
		break_part(p, Vector3.UP)
	return dmg

## 炸點在座機的側面（左右兩邊各 90 度）還是前後。裝甲板與側裙跟著上半身轉，所以看上半身的朝向
func _from_side(t: Unit, at: Vector3) -> bool:
	var v := Vector2(at.x - t.pos.x, at.z - t.pos.z).rotated(t.aim_yaw)
	return absf(v.x) > absf(v.y)

## 爆風：半徑 radius 內還活著的部位都分到傷害，越近越重，裝甲會抵掉一部分。src 同 hurt()。回傳一共造成多少傷害
func splash(t: Unit, at: Vector3, radius: float, dmg: float, skip: Part = null, src := "") -> float:
	if t == null or not is_instance_valid(t):
		return 0.0
	var was_alive := t.alive
	t.struck = t.pos - at
	if t.is_player and was_alive:
		stats.hit_by(src)                          # 要在扣血之前記：這一下可能就把座機打掉了
	var any := false
	var total := 0.0
	var shaken_hull := 0.0                       # 外掛部位挨炸，震波分到車體的
	var top: Part = null
	var top_x := 0.0
	var mesh := t.is_player and player_mesh > 0.0 and _from_side(t, at)
	for k in t.parts:
		var p: Part = t.parts[k]
		if not p.alive or p == skip:
			continue
		var d := p.center().distance_to(at)
		if d > radius:
			continue
		var x := dmg * (1.0 - d / radius) * 60.0 / (60.0 + p.armor + cover(p, at - t.pos)) * randf_range(0.85, 1.15)
		if mesh:
			x *= 0.7                              # 側裙鐵絲網：從側面來的火箭、飛彈提前引爆
		elif not t.is_player and (p.kind == "leg" or p.kind == "track"):
			x *= player_rkt
		p.hp -= x
		any = true
		total += x
		if x > top_x:
			top_x = x
			top = p
		p.set_hit(0.6)
		p.raise_burn((1.0 - maxf(p.hp, 0.0) / p.max_hp) * 0.5)
		if not p.main and t.alive:
			t.hull().hp -= x * SHOCK
			shaken_hull += x * SHOCK
		if p.hp <= 0.0 and t.alive:
			var o := p.center() - t.pos
			o.y = 0.4
			break_part(p, o.normalized())
	if not any:
		return 0.0
	t.wake()
	if t.is_player:
		_kit_wear(total)
		stats.took(src, total + shaken_hull)
	elif was_alive:
		t.claimed = true
		stats.dealt(src, total + shaken_hull)
	if t.is_player and top and total >= 1.0:
		noted.emit(t.pos + Vector3(0, 2.8, 0), "爆風 %s -%d" % [top.label, roundi(total)], "r" if total >= 25.0 else "o")
	if t.alive and t.hull().hp <= 0.0:
		break_part(t.hull(), Vector3.UP)
	if t.is_player:
		shaken.emit(0.4)
	return total

func _detach(p: Part, mi: MeshInstance3D, vel: Vector3) -> void:
	if not is_instance_valid(mi) or not mi.is_inside_tree():
		return
	if p.unit.is_player:
		_tear(p, mi, vel)
		return
	p.unit.unhook(mi)
	for c in mi.get_children():
		if c is StaticBody3D:
			p.unit.hit_rids.erase(c.get_rid())
			c.queue_free()
		elif c.name == "Ident" and c is MeshInstance3D:
			c.material_override = Gfx.ident_material(p.unit.obj, 0.0)
	fx.debris.throw(mi, vel)

## 座機的裝甲板被打飛：飛出去的是一份複製品，本尊藏起來、不擋子彈，空投維修箱才有新的可以換（refit）
func _tear(p: Part, mi: MeshInstance3D, vel: Vector3) -> void:
	p.torn = true
	if not mi.is_visible_in_tree():                  # 上一層的零件已經帶著它飛走了
		return
	var bit := mi.duplicate(0) as MeshInstance3D
	for c in bit.find_children("*", "StaticBody3D", true, false):
		c.free()
	for c: MeshInstance3D in bit.find_children("Ident", "MeshInstance3D", true, false):
		c.material_override = Gfx.ident_material(p.unit.obj, 0.0)
	mi.get_parent().add_child(bit)
	bit.global_transform = mi.global_transform
	fx.debris.throw(bit, vel)
	mi.visible = false
	_solid(mi, false)

func _solid(mi: MeshInstance3D, on: bool) -> void:
	for body: StaticBody3D in mi.find_children("*", "StaticBody3D", true, false):
		body.collision_layer = Gfx.HIT_UNIT if on else 0

## 換上全新的裝甲板
func refit(p: Part) -> void:
	p.torn = false
	p.alive = true
	p.light(true)
	p.mend(1.0)
	for mi in p.meshes:
		if is_instance_valid(mi):
			mi.visible = true
			_solid(mi, true)

## 整個部位飛出去，掛在它身上的東西跟著一起掉（battle/hanging.gd）
func _come_off(p: Part, vel: Callable) -> void:
	for m in Hanging.loose(p):                       # 不算部位的零件：飛出去的是複製品，本尊藏起來（和裝甲板一樣，敵人命中螢幕照著本尊的位置畫）
		fx.debris.throw(Wreckage.copy(m, m.mesh, p.unit.obj), vel.call())
		m.visible = false
	for q: Part in [p] + Hanging.parts(p):
		q.alive = false
		q.hp = 0.0
		for m in q.meshes.duplicate():
			_detach(q, m, vel.call())

## 還架著砲的砲架、整間的附屋：燒黑、卡死在原地，不再擋砲彈（後面的砲、控制櫃、發電機才打得到）
func _seize(p: Part, burn := 0.85) -> void:
	p.set_burn(burn)
	for m in p.meshes:
		for b in m.get_children():
			if b is StaticBody3D:
				p.unit.hit_rids.erase(b.get_rid())
				b.queue_free()

const FLING := 9.0               # 天線被打飛的那一角落在離中心幾公尺外

## 裝在座上的大天線：整件飛出去會插進旁邊的牆，也不合理。鎖住俯仰軸的插銷斷了，沿自己的轉軸倒下去、燒黑留在原地；標成 chip 的那一角打飛，挑一個沒有房子的方向，落在圍牆外面。
## 資料的 slump＝[轉哪個節點, 倒到幾度, 幾秒]（tools/import_buildings.gd）；倒下去會不會撞到別的由 tools/blender/check_radar.py 檢查，那一角落在哪由 tests/radar-set.gd 檢查
func _slump(p: Part, out: Vector3) -> void:
	for q: Part in p.unit.parts.values():
		var to := ((q.center() - p.unit.pos) * Vector3(1, 0, 1)).normalized()
		if q != p and not q.main and out.dot(to) > 0.35:
			var side := out.slide(to)
			out = side.normalized() if side.length() > 0.05 else to.cross(Vector3.UP)
	for m in p.meshes:
		if is_instance_valid(m) and m.get_meta("bit", "") == "chip":
			var at := m.global_transform * m.get_aabb().get_center()
			var up := randf_range(4.0, 6.0)
			var air := (up + sqrt(up * up + 2.0 * Debris.G * maxf(0.0, at.y - p.unit.pos.y))) / Debris.G
			var way := (p.unit.pos + out * FLING - at) / air
			_detach(p, m, Vector3(way.x, up, way.z))
	_seize(p, 0.7)
	var how: Array = p.info.slump
	var node := p.unit.get_node_or_null(how[0]) as Node3D
	if node:
		node.create_tween().tween_property(node, "rotation:x", deg_to_rad(how[1]), how[2]).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## 友軍戰車打壞了一個部位（allied_armour.gd 呼叫）：和座機打壞的走同一套，但不跳字、不算座機的戰果——除非座機先打傷過它
func allied_break(p: Part, dir: Vector3) -> void:
	var u := p.unit
	u.by_ally = not u.claimed
	break_part(p, dir, true)
	if u.alive and u.hull().hp <= 0.0:
		break_part(u.hull(), dir, true)
	if u.alive and not u.doomed:
		u.by_ally = false

## 部位炸掉的震動。友軍在遠處打掉的，座機這裡感覺不到
func _shake(u: Unit, amount: float) -> void:
	if u.by_ally and player and u.pos.distance_to(player.pos) > 90.0:
		return
	shaken.emit(amount)


## 部位被打掉。依部位種類決定後果：腿斷裂、風扇墜落、履帶斷、彈藥殉爆、裝甲板脫落、砲塔癱瘓或殉爆、火箭莢艙殉爆、引擎起火…
func break_part(p: Part, dir: Vector3, quiet := false) -> void:
	if not p.alive:
		return
	var u := p.unit
	p.hp = 0.0
	if u.is_player and u.alive and Repair.mends(p):
		_stall(p, dir)
		return
	p.alive = false
	u.wake()
	var c := p.center()
	var out := c - u.pos
	out.y = 0.0
	out = out.normalized() if out.length() > 0.01 else Vector3(dir.x, 0, dir.z).normalized()
	var vel := func() -> Vector3: return u.toss(p, out)
	fx.splinter(c, 8, _tone(u), 5.0)
	Sound.i.rubble(c)
	fx.sparks(c, 14, out)
	fx.smoke(c, 3, 0.7)
	if u.is_player and (p.key == "cannon" or p.key == "gat"):      # 手臂武器壞了，同側的肩甲也跟著掉
		var q: Part = u.parts.get("plR" if p.key == "cannon" else "plL")
		if q and q.alive:
			q.alive = false
			q.hp = 0.0
			for m in q.meshes.duplicate():
				_detach(q, m, vel.call())
	if p.kind == "leg":
		var shield: Part = u.parts.get("sh" + p.key.substr(3))
		if shield and shield.alive:
			shield.alive = false
		for m in p.meshes.duplicate():
			_detach(p, m, vel.call())
		u.lost += 1
		if p.leg:
			u.tilt_target.x += 0.1 if p.leg.home.z > 0.0 else -0.1
			u.tilt_target.z += -0.1 if float(p.info.get("side", p.leg.home.x)) > 0.0 else 0.1
		var biped: bool = u.data.get("biped", false)
		u.drop_target = 2.4 if biped else (1.35 if u.lost > 1 else 0.2)
		if u.lost > 1 or biped:
			u.mobile = false
			u.tilt_target *= 0.8
			if not quiet:
				_later(0.35, func(): if is_instance_valid(u) and u.alive: noted.emit(u.hull().center(), "失去行動能力", "r"))
		_shake(u, 0.4)
		if not quiet:
			noted.emit(c, p.label + " 斷裂", "r")
	elif p.kind == "fan" or Hanging.lifts(p):
		_come_off(p, vel)
		u.lost += 1
		u.tilt_target.x += 0.12 if float(p.info.get("z", 0)) > 0.0 else -0.12
		u.tilt_target.z += -0.12 if float(p.info.get("side", 0)) > 0.0 else 0.12
		_shake(u, 0.35)
		if not quiet:
			noted.emit(c, p.label + " 摧毀", "r")
		if u.lost > 1 or p.flag("crash") or Hanging.lifts(p):
			u.mobile = false
			u.drop_target = (u.body_height() if u.data.get("air", false) else float(u.data.get("bodyH", 1.0))) - Wreckage.rest(u)
			if not quiet:
				_later(0.35, func(): if is_instance_valid(u) and u.alive: noted.emit(u.hull().center(), "墜落　失去行動能力", "r"))
	elif p.kind == "track":
		p.set_burn(0.7)
		u.mobile = false
		u.lost = 2
		_shake(u, 0.3)
		if not quiet:
			noted.emit(c, p.label + " 斷裂　無法移動", "r")
	elif p.flag("fuel_tank"):                         # 整座炸開，火球在 fx/collapse.gd
		if not (u.alive and Bunkers.blows(u)):
			for m in p.meshes.duplicate():
				_detach(p, m, vel.call())
			fx.boom(c, 2.4)
		_shake(u, 0.65)
		if u.alive:
			noted.emit(c, "油槽殉爆", "r")
			for other in units.duplicate() + ([player] if player and player.alive else []):
				if other != u and is_instance_valid(other) and other.pos.distance_to(c) < 18.0:
					splash(other, c, 18.0, 110.0, null, "油槽殉爆")
			kill(u, true)
			return
	elif p.flag("mag"):
		if Hanging.room(p):
			_seize(p, 0.6)
		else:
			for m in p.meshes.duplicate():
				_detach(p, m, vel.call())
		fx.boom(c, 1.5)
		_shake(u, 0.45)
		if u.alive:
			noted.emit(c, "彈藥庫殉爆　自動填彈停擺", "r")
			u.hull().hp -= 180.0
			if u.hull().hp <= 0.0:
				kill(u, true)
				return
	elif p.flag("power"):
		p.set_burn(0.85)
		fx.boom(c, 0.75)
		fx.sparks(c, 24, out, 14.0)
		u.burn = maxf(u.burn, 8.0)
		if not quiet:
			noted.emit(c, "發電機摧毀　" + str(p.info.get("lost", "機庫斷電停擺")), "r")
	elif p.flag("repair"):
		for m in p.meshes.duplicate():
			_detach(p, m, vel.call())
		if not quiet:
			noted.emit(c, "維修天車摧毀　無法維修飛機", "y")
	elif p.flag("fab"):
		p.set_burn(0.75)
		for m in p.meshes.duplicate():
			_detach(p, m, vel.call())
		if not quiet:
			noted.emit(c, "組裝滑軌摧毀　停止製造新機", "y")
	elif p.flag("pump"):
		p.set_burn(0.8)
		fx.boom(c, 0.65)
		fx.sparks(c, 18, out, 12.0)
		if not quiet:
			noted.emit(c, "電動泵房摧毀　停止供油", "y")
	elif p.flag("pipe"):
		for m in p.meshes.duplicate():
			_detach(p, m, vel.call())
		fx.fire(c, 1.4)
		u.burn = maxf(u.burn, 12.0)
		if u.alive:
			u.hull().hp -= 60.0
		if not quiet:
			noted.emit(c, "輸油管架破裂　油料起火", "r")
	elif p.flag("ammo"):
		if not (u.alive and Bunkers.blows(u)):
			for m in p.meshes.duplicate():
				_detach(p, m, vel.call())
			fx.boom(c, 1.3)
		if u.alive:
			noted.emit(c, "彈藥殉爆", "r")
			kill(u, true)
			return
	elif p.kind == "plate":
		for m in p.meshes.duplicate():
			_detach(p, m, vel.call())
		if not quiet:
			noted.emit(c, p.label + " 脫落", "y")
	elif p.main and _alive(u, "tank") and u.parts.tank.flag("fuel_tank"):      # 油庫的圍堰被打穿、炸藥貼著炸：裡面的油槽跟著爆
		p.alive = false
		break_part(u.parts.tank, dir)
	elif p.main:
		kill(u, true)
	elif p.flag("core"):
		p.set_burn(0.95)
		u.burn = 99.0
		if u.alive:                                   # 舊版是反應爐熔毀的過場，這裡先直接殉爆
			noted.emit(c, p.label + " 摧毀", "r")
			u.doomed = true
			_later(1.5, func(): if is_instance_valid(u) and u.alive: kill(u, true))
	elif p.flag("cap") or p.flag("rad"):
		for m in p.meshes.duplicate():
			_detach(p, m, vel.call())
		fx.boom(c, 1.1 if p.flag("cap") else 0.6)
		fx.sparks(c, 30, out, 16.0)
		if not quiet:
			noted.emit(c, p.label + " 摧毀", "r")
		if p.flag("cap") and u.alive:
			u.hull().hp -= 80.0
			_later(0.3, func(): if is_instance_valid(u) and u.alive: noted.emit(c, "電容放電", "y"))
	elif p.key == "tur":
		# 砲塔被打穿＝戰鬥室和待發彈：車輛多半殉爆，砲位要打到彈藥才會
		var vehicle := not u.is_player and "utm".contains(u.kind if u.kind != "" else "u")
		var amm: Part = u.parts.get("amm")
		if u.alive and not u.is_player and (randf() < 0.75 if vehicle else (amm != null and amm.alive and randf() < 0.45)):
			if amm and amm.alive:
				amm.alive = false
			noted.emit(c, "彈藥殉爆", "r")
			u.doomed = true
			_later(randf_range(0.15, 0.45), func(): if is_instance_valid(u) and u.alive: kill(u, true))
			p.set_burn(0.8)
			u.burn = maxf(u.burn, 10.0)
		else:
			if u.alive:
				noted.emit(c, "砲塔 癱瘓", "r")
			p.set_burn(0.7)
			u.burn = maxf(u.burn, 6.0)
	elif p.flag("pod"):
		for m in p.meshes.duplicate():
			_detach(p, m, vel.call())
		if not quiet:
			noted.emit(c, p.label + " 摧毀", "r")
		if u.alive and not (u.is_player and Progress.has("a4")) and randf() < 0.55:
			fx.boom(c, 0.8)
			u.hull().hp -= 70.0
			if u.is_player:
				stats.took("背部彈藥殉爆", 70.0)
			_later(0.25, func(): noted.emit(c, "火箭殉爆", "r"))
			if u.hull().hp <= 0.0:
				kill(u, true)
				return
	elif p.key == "eng":
		p.set_burn(0.85)
		fx.boom(c, 0.7)
		u.burn = 99.0
		if not quiet:
			noted.emit(c, "引擎 摧毀", "r")
		if not u.is_player and randf() < 0.45:
			u.doomed = true
			_later(randf_range(1.8, 3.6), func():
				if is_instance_valid(u) and u.alive:
					noted.emit(u.hull().center(), "油料起火　殉爆", "r")
					kill(u, true))
	else:
		if p.info.has("blast"):                       # 裝著待發彈的大砲塔：炸開
			fx.boom(c, float(p.info.blast))
		if p.flag("weld"):                            # 戰艦的上層建築：和船焊在一起，燒黑留在原地、照樣擋砲彈；架在上面的砲與測距儀震落
			p.set_burn(0.8)
			for q in Hanging.parts(p):
				_come_off(q, vel)
		elif Hanging.carries_gun(p):
			_seize(p)
		elif Hanging.room(p):
			_seize(p, 0.6)
		elif p.info.has("slump"):
			_slump(p, out)
		else:
			_come_off(p, vel)
		if not quiet:
			noted.emit(c, p.label + " 摧毀", "r")
	if not u.is_player and u.alive and not _armed(u):
		var mg: Part = u.parts.get("mg")
		if not (mg and mg.alive) or not u.mobile:
			kill(u, false)                            # 武器全壞：喪失戰鬥能力

## 座機的手臂、腿或背部掛載停擺：還掛在身上但不能用，過幾秒自動應急（battle/repair.gd）。已經停擺的再中彈不會更糟
func _stall(p: Part, dir: Vector3) -> void:
	if p.down:
		return
	p.down = true
	p.fix = 0.0
	if not p.bolted:
		stats.stalls += 1
	var c := p.center()
	fx.splinter(c, 5, _tone(p.unit), 4.0)
	fx.sparks(c, 14, -dir)
	Sound.i.rubble(c)
	p.set_burn(0.6)
	shaken.emit(0.35)
	noted.emit(c, p.label + (" 凹陷" if p.bolted else " 停擺"), "r")
	stalled.emit(p)

func _alive(u: Unit, key: String) -> bool:
	var p: Part = u.parts.get(key)
	return p != null and p.alive

## 這台單位還有沒有能用的武器（各種類的判斷照舊版）
func _armed(u: Unit) -> bool:
	match u.kind:
		"e", "m":                                    # 接管火砲與載具：照規格表判斷（spec.gd）
			var b := ai.brain(u) if ai else null
			return Spec.armed(u, b.reserve if b else 0)
		"r", "y", "o", "j", "i", "b":
			return true
		"f":
			return (u as Warship).armed()
		"n":
			return _alive(u, "tur") and _alive(u, "gun")
		"w":                                         # 三聯砲兩足機：三根砲一根一根打，最後一根沒了才算沒有武器
			return _alive(u, "tur") and (_alive(u, "gunL") or _alive(u, "gunM") or _alive(u, "gunR"))
		"d":
			return _alive(u, "gun")
		"v":
			return _alive(u, "gun") or _alive(u, "podL") or _alive(u, "podR")
		"c":
			return _alive(u, "gun") or _alive(u, "ant")
		"z":
			return _alive(u, "whlL") and _alive(u, "whlR")      # 斷一條履帶就趴窩
		"s":
			return _alive(u, "gun") or (_alive(u, "opt") and u.mobile)
		"g":
			return _alive(u, "mg")
		"u":
			return _alive(u, "tur") and (_alive(u, "podL") or _alive(u, "podR"))
	return _alive(u, "tur") and (_alive(u, "gun") or _alive(u, "podL") or _alive(u, "podR") or _alive(u, "how"))

## 擊毀。ammo＝彈藥殉爆（大爆炸、砲塔炸飛），否則是失去戰力（小爆炸，稍後再爆一次）
func kill(u: Unit, ammo: bool) -> void:
	if not u.alive:
		return
	if Swarm.is_one(u) and (ammo or ai and ai.brain(u) and ai.brain(u).mem.has("lit")):
		detonate(u)
		return
	var hull := u.hull()
	var c := hull.center() if hull else u.pos + Vector3(0, 1.5, 0)
	u.wreck(ammo)
	if not ammo and Swarm.is_one(u):              # 趴窩：裝藥沒爆，只冒煙
		fx.smoke(c, 5, 0.6, Fx.SMOKE, 2.0)
		fx.sparks(c, 12, Vector3.UP)
	elif not ammo and not u.is_player:
		fx.boom(c, 1.15)
		fx.splinter(c, 14, _tone(u), 6.0, 0.3)
		fx.smoke(c, 6, 1.0, Fx.SMOKE, 2.5)
		_shake(u, 0.2)
		_later(randf_range(0.7, 1.5), func():
			if is_instance_valid(u):
				var q := u.hull().center()
				fx.boom(q, 0.8)
				fx.sparks(q, 18, Vector3.UP))
	if ammo and not Bunkers.blows(u):                 # 裝著油料、彈藥的建築：一處接一處炸，在 fx/collapse.gd
		fx.boom(c, 2.2)
	if ammo:
		fx.smoke(c, 10, 1.4, Fx.SMOKE, 3.0)
		fx.splinter(c, 24, _tone(u), 8.0, 0.3)
		var t: Part = u.parts.get("tur")
		if t and t.alive:                             # 砲塔連同上面的東西一起炸飛
			t.alive = false
			t.set_burn(0.75)
			var tur := u.get_node_or_null(u.data.get("tur", ^"")) as Node3D
			if tur:
				for b in tur.find_children("*", "StaticBody3D", true, false):
					u.hit_rids.erase(b.get_rid())
					b.queue_free()
				u.lose_turret()
				fx.debris.throw(tur, Vector3(randf_range(-3, 3), 13, randf_range(-3, 3)))
		elif u.is_player:
			for k in ["cannon", "gat"]:
				if _alive(u, k):
					break_part(u.parts[k], Vector3.UP, true)
	if ammo and Bunkers.stands(u):
		cave_in(u)
	if not u.is_player:
		if not u.by_ally:
			noted.emit(c + Vector3(0, 2.5, 0), KillText.big(u, ammo), "k")
		units.erase(u)
		wrecks.append(u)
	killed.emit(u, ammo)

## 刺蝟的裝藥炸開：整台炸碎，什麼都不剩。self_set＝衝到目標旁邊自己引爆的（不算座機的戰果）。
## 同伴不會跟著爆、也不受傷：要一台一台打掉（主人 2027-01-01）
func detonate(u: Unit, self_set := false) -> void:
	if not u.alive:
		return
	var c := u.hull().center()
	var near := self_set or ai != null and ai.brain(u) != null and ai.brain(u).mem.has("lit")
	var blast: Array = Swarm.SELF if near else Swarm.SHOT
	if self_set:
		u.by_ally = true
	u.alive = false
	u.mobile = false
	fx.boom(c, 1.2 if near else 0.95)
	fx.splinter(c, 14, _tone(u), 8.0, 0.2)
	for k: String in u.parts:
		var p: Part = u.parts[k]
		p.alive = false
		p.hp = 0.0
		for mi in p.meshes.duplicate():
			if p.main:
				(mi as Node3D).visible = false            # 裝藥就在車體裡，車體炸成碎片
			else:
				_detach(p, mi, Vector3(randf_range(-6, 6), randf_range(5, 11), randf_range(-6, 6)))
	if player and player.alive:
		splash(player, c, blast[0], blast[1], null, "自爆車")
	for o: Unit in units.duplicate():
		if o != u and is_instance_valid(o) and o.alive and not Swarm.is_one(o) and o.pos.distance_to(c) < 12.0:
			splash(o, c, 3.5, 30.0, null, "自爆車")
	blast_allies(c, blast[0], float(blast[1]) * 0.5)      # 五台全衝到一輛滿血的雪曼，大約打掉一半；照座機的算法不打折，五台就炸掉一輛還有剩
	for j in map.props_near(c.x, c.z):
		var z: Dictionary = map.prop_info[j]
		if map.props[j] != null and z.has("hp") and not z.has("bodied") and Vector2(z.x - c.x, z.z - c.z).length() < 3.5:
			hit_prop(j, Vector3(z.x, Gfx.height(z.x, z.z) + 0.6, z.z), 90.0, true, false, Vector3(z.x - c.x, 0, z.z - c.z))
	if not u.by_ally:
		noted.emit(c + Vector3(0, 2.0, 0), KillText.big(u, true), "k")
	killed.emit(u, true)
	if ai:
		ai.withdraw(u)
	else:
		units.erase(u)

## 碉堡、指揮所整座垮掉，留下瓦礫（主體打穿、彈藥殉爆、貼牆爆破）。只是打掉火砲、觀測鏡而失去戰力的不會垮：混凝土沒壞，燒黑、熄燈，照樣站著擋路擋砲彈（主人 2026-12-29 同意）
func cave_in(u: Unit) -> void:
	fx.ruins.walker = player
	fx.ruins.fell(u, map, u.struck)
	fx.trees.wake(u.pos.x, u.pos.z)

## 敵方的爆風也會傷到上岸的友軍戰車（battle/allied_armour.gd），和傷座機同一個範圍、同一個傷害
func blast_allies(at: Vector3, radius: float, dmg: float) -> void:
	if ai and ai.armour:
		ai.armour.blast(at, radius, dmg)

## 場景物件中彈或被撞。i＝物件序號，push＝受力的方向（樹往那邊倒；被撞時就是撞的速度），沒給就照中彈的位置推算；by＝被誰撞的
func hit_prop(i: int, at: Vector3, dmg: float, big: bool, crushed := false, push := Vector3.ZERO, by: Unit = null) -> void:
	if i < 0 or i >= map.props.size() or map.props[i] == null:
		return
	var p: Dictionary = map.prop_info[i]
	var size := Gunfire.tier(dmg, big)
	if p.kind == "hedge" and big:
		dmg *= 2.2                                    # 主砲轟樹籬特別有效
	var v := Gfx.hex(int(p.col))
	var col := Color(v.x, v.y, v.z)
	if crushed:
		Impact.crush(fx, at, big, col)
	elif p.get("metal", false) and size <= Gunfire.AUTO:       # 鋼殼（登陸艇）：小口徑打在上面是火花，不是塵土
		Impact.ricochet(fx, at, Vector3(at.x - p.x, 1.0, at.z - p.z).normalized(), size)
		if randf() < 0.3:
			Sound.i.ricochet(at, size)
	else:
		Impact.scenery(fx, at, size, col, p.kind == "hedge" or p.kind == "tree" or p.kind == "bush")
	if p.kind == "tree" and not p.has("hp"):
		p.hp = 60.0                                   # 莊園裡的樹地圖資料沒寫耐久：和別的樹一樣，不然座機會直接穿過去
	if not p.has("hp"):
		return                                        # 打不壞的（房屋、碉堡）
	if p.has("tank"):                                 # 友軍戰車：耐久與殘骸在 battle/allied_armour.gd。直射彈有自己的算法（shots.gd），不走這裡
		(p.tank as AlliedTank).duck()
		if size > Gunfire.AUTO:
			ai.armour.wound(p.tank, dmg, push)
		return
	p.hp -= dmg
	if p.hp > 0.0:
		return
	var o := Vector3(p.x, Gfx.height(p.x, p.z) + 0.7, p.z)
	var node := map.take_prop(i)
	for b in node.find_children("*", "StaticBody3D", true, false):
		b.queue_free()
	if p.has("ruin"):
		_leave_ruin(node, p)
	if push.is_zero_approx():
		push = Vector3(p.x - at.x, 0, p.z - at.z)
	var falls := not p.has("ruin") and node is MeshInstance3D and not Masonry.plan((node as MeshInstance3D).mesh).is_empty()
	if falls:                                         # 大型建築：一路垮下來，留下瓦礫（聲音也在那邊）
		fx.ruins.walker = player
		fx.ruins.start(node as MeshInstance3D, map, p, push)
		fx.trees.wake(p.x, p.z)
	elif p.kind == "tree":
		fx.trees.walker = player
		fx.trees.fell(node, map, push, clampf(push.length() / 6.0, 0.3, 0.8) if crushed else [0.1, 0.15, 0.3, 0.4, 0.6][size], by)
	else:
		node.queue_free()
		fx.trees.wake(p.x, p.z)                       # 有樹靠在上面的，接著倒下去
	if p.kind == "drum":                              # 油桶：爆炸，炸傷附近的腿，連帶引爆旁邊的東西
		fx.boom(o, 1.1)
		fx.splinter(o, 8, col, 7.0, 0.25)
		for u: Unit in [player] + units:
			if u == null or not u.alive:
				continue
			var d := u.pos.distance_to(o)
			if d < 4.5:
				for k in u.parts:
					var q: Part = u.parts[k]
					if q.kind == "leg" and q.alive:
						hurt(q, 200.0, 45.0 * (1.0 - d / 6.0), Vector3.UP, Vector3.DOWN, q.center(), true, false, "油桶爆炸")
		for j in map.props_near(p.x, p.z):
			var z: Dictionary = map.prop_info[j]
			if map.props[j] != null and z.kind != "solid" and Vector2(z.x - p.x, z.z - p.z).length() < 2.5:
				hit_prop(j, Vector3(z.x, 0.6, z.z), 60.0, true, false, Vector3(z.x - p.x, 0, z.z - p.z))
	elif p.has("boom"):
		_cook_off(o + Vector3(0, 1.0, 0), float(p.boom[0]), float(p.boom[1]), col)
	else:
		if p.kind != "tree" and p.kind != "net" and not falls or TreeFall.species(node) in TreeFall.IRON:      # 樹是木頭，折斷聲在 fx/tree_fall.gd
			Sound.i.rubble(o, 1.4)         # 碎塊彈一秒多就停了
		fx.splinter(o, 30 if p.kind == "brick" else 16, col, 4.5, 0.36 if p.kind == "brick" else 0.28)
		fx.dust(o, 12, 1.3, col)

## 建築炸掉之後換成殘骸（物件資料的 ruin 是模型路徑）：照樣擋路、擋砲彈，但打不壞
func _leave_ruin(old: Node3D, p: Dictionary) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = load("res://assets/%s.res" % str(p.ruin))
	mi.transform = old.transform
	Gfx.dress(mi, Gfx.surface_material([0, 0, 0, 0, 0, 0, 0, 0]), Gfx.ident_material(Gfx.next_obj(), 0.0))
	old.get_parent().add_child(mi)
	map.add_prop(mi, {"kind": "solid", "r": p.r, "col": p.col, "x": p.x, "z": p.z})

## 彈藥庫殉爆（物件資料的 boom＝[範圍, 傷害]）：不分敵我，越近越重；範圍七成以內的東西一起炸掉（偽裝網、台車、照明桿）
func _cook_off(at: Vector3, radius: float, dmg: float, col: Color) -> void:
	fx.boom(at, 2.8)
	fx.splinter(at, 40, col, 11.0, 0.42)
	fx.sparks(at, 30, Vector3.UP)
	_later(0.35, func(): fx.boom(at + Vector3(randf_range(-2, 2), 0.5, randf_range(-2, 2)), 1.7))
	for u: Unit in [player] + units.duplicate():
		if u != null and is_instance_valid(u) and u.alive and u.pos.distance_to(at) < radius + 8.0:
			splash(u, at, radius, dmg, null, "彈藥庫殉爆")
	blast_allies(at, radius, dmg)
	for j in map.props_near(at.x, at.z):
		var z: Dictionary = map.prop_info[j]
		if map.props[j] != null and z.has("hp") and not z.has("hit") and Vector2(z.x - at.x, z.z - at.z).length() < radius * 0.7:
			hit_prop(j, Vector3(z.x, Gfx.height(z.x, z.z) + 0.6, z.z), 9999.0, true, false, Vector3(z.x - at.x, 0, z.z - at.z))
