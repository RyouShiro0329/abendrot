class_name Landing
extends Node
## 開場的搶灘過場，約 77 秒，可以按「跳過」：先是一小段開頭——黑的，聽到海浪、看到地名，慢慢亮起來，看到戰艦隊伍和海平面上的船團，鏡頭貼著水面滑向俾斯麥號，計算室報告裝填完畢 → 沿著戰艦隊伍一路滑過俾斯麥號、羅德尼號、內華達號，喊完「放」就齊射（俾斯麥號分兩批、羅德尼號九門一次打、內華達號分兩批），第一砲在第 6.5 秒；背後遠遠的天上，噴火編隊已經在飛過來 → 遠景，載著戰車的登陸艇從三艘戰艦前面開過去
## → 從座機頭上看出去，三艘的砲彈照開火的順序飛過去：右邊打遠了、中間和左邊各掃掉一座 → 座機開機，羅德尼號的瞭望喊敵機來襲，座機轉頭 → 鏡頭繞到它背後往岸上看：五架戰鬥機護航三架俯衝轟炸機，五架噴火迎上去攔截 → 護航的先散開、對頭交火、五對五纏鬥，岸上的防空砲也在打噴火；帶頭的轟炸機俯衝炸登陸艇，被咬在後面的噴火打下來（battle/landing_raid.gd） → 黑煙還沒散，遠處的岸砲就開火，砲彈一路飛過來：一發落在船邊、一發炸掉旁邊的船 → 艙裡看著第三發掉在自己船邊 → 擱淺
## → 從座機背後看跳板倒下、灘頭整個露出來 → 俾斯麥號近景，第二次齊射（砲管一直瞄著，不再抬一次） → 下船 → 右邊剛才沒打中的那座先被跨射、再被炸垮，鏡頭剛好交還；旁邊的船放下跳板，友軍戰車開上沙灘。
## 一開始就是主砲齊射，中間不拖（主人 2026-12-30：「先去掉開戰演講好了　直接從之前艦炮開始攻擊那開始」、「畫面可以緊湊一點」、「一開始的部分有點太拖沓了 開場的部分沒有很緊湊」）。
## 節奏照業界的做法：一開頭就是大場面、早點交還操作（櫻井政博）；不讓一個鏡頭撐太久、一點一點露出戰場（史匹柏談搶救雷恩）；下一個鏡頭的聲音先進來（J 剪接）；戰艦近景一個約 4 秒、鏡頭自己也在動（動作片平均 4 秒）。
## 射擊程序（備便、請求、准許）留到第二輪之前講：砲彈剛落在船邊、跳板還沒放，先靜下來一問一答，再一起爆開。
## 鏡頭照戰爭片的做法（主人 2026-12-29：「希望可以弄得像電影鏡頭一樣可以參考看看業界怎麼處理」）：鏡頭留在人的位置上，不跟著砲彈飛；前景一定有東西擋一角；
## 岸砲從開火到落地整條彈道都看得到；炸在旁邊之後耳朵先聾掉；灘頭到跳板倒下才整個露出來；最大聲之前先靜下來。
## 這裡只管先後順序與座機，其他各有檔案：
##   無線電 landing_radio.gd、鏡頭 landing_cams.gd、並排的船與戰艦 landing_fleet.gd、遠處的船團與氣球 landing_armada.gd、空戰 landing_raid.gd、上岸的友軍戰車 allied_armour.gd、艦砲打哪裡 naval_support.gd、從頭上飛過的砲彈 landing_shells.gd、打過來的砲彈與機槍 landing_fire.gd、
##   每艘船的全程 craft_run.gd、看不到的東西先不畫 landing_stage.gd。
## 船速照真的 LCM(6)（最高約 11 節），靠換鏡頭省掉中間的路程，不讓船飆速。
## 過場期間敵人不會發現座機；結束後還有 6 秒保護時間。
## 配樂：第一輪齊射的那一刻就放戰場曲（主人 2026-12-29 選定），之前只有海浪和引擎；放了之後一路照原本的大小播到戰場上，不為任何音效讓開
## （主人 2026-12-29：「為什麼播某些音效的時候音樂直接不見超詭異　例如閘門放下的時候」）。灘頭的機槍坑在岸上那個鏡頭升起來。
## 兩輪齊射把登陸點面前右、中、左三座工事都掃掉，是真的打掉（battle/naval_support.gd）。
## 連線時一人一艘船：航道已經預留（landing_fleet.gd 的 PLAYERS），連線合作本身延後，見 docs/HANDOFF.md T-017。

## 鏡頭、幾秒、開始時船頭離岸幾公尺。battery 演多久看砲彈要飛多遠，由 LandingFire.plan() 算；距離寫 0 的接著前一個鏡頭走，eye 從多遠開始也由 plan() 算；bow 演到擱淺為止。
## 名字是照「演到哪裡」分的，不是照切鏡頭分：哪幾個連成一鏡到底，見 landing_cams.gd 的 TAKES
const SCENES := [["dawn", 6.6, 311.0], ["bismarck", 4.0, 0.0], ["rodney", 5.0, 0.0], ["nevada", 7.2, 0.0], ["guns", 2.0, 211.0], ["over", 8.2, 200.0], ["eye", 4.2, 0.0], ["inbound", 5.6, 0.0], ["raid", 4.4, 0.0], ["chase", 2.4, 0.0], ["battery", 0.0, 0.0], ["well", 4.0, 0.0], ["shore", 2.9, 0.0], ["bow", 0.0, 0.0]]
const FIRED_ON := 10              # 從第幾個鏡頭開始挨打
const DARK := [2.9, 4.1]          # 開頭先是黑的，聽得到海浪、主機，和羅德尼號艦長對全隊講的第一句話（主人 2027-01-01：「一開始黑畫面的時候可以播放適合的台詞」），看得到地名；第幾秒開始亮、第幾秒全亮（主人 2027-01-01：「進圖之後直接就開始播感覺缺少一個開頭」）
const TOUCHING := 5.4            # 換到船頭撞沙灘那個鏡頭時，船頭離岸幾公尺
const GLANCE := [-0.40, -5.6, -4.7]      # 聽到「左舷警報」，座機轉頭看過去（敵機從岸上來）：轉多少弧度、空戰時鐘第幾秒開始、第幾秒轉到
const HULL := 0.3                    # 在船艙裡聽，外面的槍砲聲剩三成
const CALM := 0.5                # 擱淺之後，在艙裡安靜地等幾秒才鬆開跳板
const STAND := 2.6               # 座機站在船中心往前幾公尺
const WALK := 2.7                 # 走到定位的時候，第二輪剛好打中（太快就會站在那裡乾等）
const LOOK := 0.95               # 跳板砸下去之後，鏡頭再停幾秒看灘頭
const OUT := 2.4                 # 走出船頭幾公尺，換成從船艙看岸上
const AGAIN := 3.1               # 跳板放下之後，俾斯麥號第二次齊射的近景演幾秒（這段期間岸上的時間停著，回來才接得上）
const BROADSIDE := 2.0           # 下船那個鏡頭開始後幾秒，第二次齊射的砲彈飛進來：鏡頭剛好轉到岸上，看著它們從頭上過去
## 報彈著的都等砲彈落下、看得到土柱才開口（主人 2026-12-31：「還沒看到彈著點就說台詞了」）
const CALL := 0.0                # 第一發落地後幾秒，計算室喊「注意，彈著」：照著碼表數，喊到的時候剛好落下
const REPORT := 0.65             # 落地後幾秒報命中、遠近
const REPORTS := {"over": 1, "rod_straddle": 2, "nev_hit": 3}      # 第一輪：哪一句等第幾批落地才報（俾斯麥號等兩批落完，羅德尼號只有一批，內華達號第一批就命中）
const STRADDLE := 0.4            # 落地後幾秒報跨射
const CRY := 0.6                 # 岸砲開火、旁邊的船中彈之後幾秒，觀測員喊出來
const ORDER := 0.5               # 跳板砸下去之後幾秒，槍砲官下令第二輪：聲音先進來，畫面才換過去，喊完「放」剛好開火
const END := 9.0                 # 座機走到靠岸點前面幾公尺，交出操作

var battle: Node
var player: Unit
var active := false
var caption := ""
var craft: LandingCraft
var fleet := LandingFleet.new()
var fire := LandingFire.new()
var raid := LandingRaid.new()     # 敵機編隊來襲、噴火攔截、五對五纏鬥
var navy := NavalSupport.new()    # 第二次齊射與之後背景的艦砲
var radio := LandingRadio.new()
var scene := ""
var _cams := LandingCams.new()
var _stage := LandingStage.new()
var _seen := ""                  # 哪個鏡頭已經挑過「太小不畫」的單位
var _x := 0.0
var _gap := 0.0                  # 船頭離靠岸點還有幾公尺
var _t := 0.0                    # 整段演了幾秒
var _left := 0.0                 # 這個鏡頭還剩幾秒
var _index := -1
var _aground := -1.0             # 擱淺後幾秒（負的＝還沒）
var _ramp_down := -1.0           # 跳板放下後幾秒（負的＝還沒）
var _aside := 0.0                # 第二次齊射的近景還剩幾秒
var _spray := 0.0
var _lit := false
var _span := {}                  # 每個鏡頭實際演幾秒
var _coast := 0.0                # 看岸砲那一段要演幾秒
var shove := 0.0                 # 船被近失彈推歪，還剩多少（1＝剛推）
var _scored := false             # 戰場曲放了
var _calls := {}                 # 跟著砲彈落地走的那幾句，講過了沒
var _own: CraftRun               # 過場結束後，座機那艘自己退灘

func _init() -> void:
	process_priority = -10       # 先移動船和座機，單位再算姿勢：反過來的話換鏡頭那一幀，腳還留在幾十公尺外，腿會被拉長

func start(x: float, zone_name: String) -> void:
	_x = x
	caption = "搶灘登陸　" + zone_name
	craft = LandingCraft.new(false, 27)
	battle.view.world.add_child(craft)
	_cams.landing = self
	fire.landing = self
	battle.add_child(navy)
	battle.view.world.add_child(raid)
	active = true
	battle.fx.particles.vivid = true       # 幾百公尺外的砲口火光、爆炸要看得清楚，不能被霧染成天空的顏色
	battle.pilot.set_process(false)
	battle.rig.set_process(false)
	battle.ai.grace = 1e9
	battle.hud.cine = caption
	battle.hud.blackout = 1.0
	player.yaw = 0.0
	player.aim_yaw = 0.0
	player.floor_at = craft.floor_y
	fire.muster()
	navy.setup(battle, x)
	_stage.clear(battle, x, fire.guns, navy.targets)
	raid.setup(self)
	Sound.i.hush(0.6)
	fleet.start(battle, x, SCENES[0][2])
	_cut()
	_process(0.0)

func berth_z() -> float:
	return CraftRun.berth(_x)

func _cut() -> void:
	_index += 1
	scene = SCENES[_index][0]
	radio.cut()
	if _index > 0:
		battle.hud.cine = " "              # 地名只在第一個鏡頭出現（空白：還在過場，但不寫字）
	_left += SCENES[_index][1]             # 用加的：前一個鏡頭多演的零頭從這個鏡頭扣，跟著時鐘走的東西才不會越差越多
	if SCENES[_index][2] > 0.0:
		_gap = SCENES[_index][2]
	if scene == "battery":
		_left += _coast
	if scene == "eye":                     # 從這裡到船艙是一鏡到底：船在哪裡、砲彈什麼時候打過來，現在就排好
		_coast = fire.plan(_left + LandingCams.seconds(["inbound", "raid", "chase"]))
	_span[scene] = _left
	if SCENES[_index][2] > 0.0 or scene == "eye":
		fleet.jump(_gap)
	_float()
	_ride()
	match scene:
		"dawn", "eye":                       # 到開機那個鏡頭之前，座機都還沒開機
			_power(0.0)
		"over":
			navy.open_fire(craft.position)
	if _index == 0 or SCENES[_index][2] > 0.0 or scene == "eye":      # 船換了位置，空戰的時鐘跟著重對：噴火從第一個鏡頭就在外海的天上往這裡飛
		var lead := _left
		for s: Array in SCENES.slice(_index + 1):
			if s[0] == "raid":
				break
			lead += s[1]
		raid.begin(lead)
	_enter()

## 換鏡頭：該藏的藏起來，鏡頭站好
func _enter() -> void:
	var near := Warships.CLOSE_UPS.has(scene)      # 戰艦是縮小的，近看的時候旁邊不能有照實際大小畫的登陸艇
	fleet.show_boats(not near)
	craft.visible = not near
	player.visible = not near
	raid.sight(scene)
	_cams.cut(scene)

## 這個鏡頭演了幾秒
func played() -> float:
	return _span[scene] - _left if _span.has(scene) else 0.0

func _show(next: String) -> void:
	scene = next
	_enter()

func _process(dt: float) -> void:
	fleet.step(dt)
	if not active:
		if radio.live():                   # 最後一句「命中」報完，字幕才收
			radio.step("", 0.0, dt)
			battle.hud.radio = radio.words
		if _own:
			_own.step(dt)
			if _own.done:
				_own = null
				craft = null
		return
	_t += dt
	_left -= dt
	if DevArgs.has("cinelog") and int(_t * 30.0) % 30 == 0:
		print("cine t=%.1f %s gap=%.1f z=%.1f" % [_t, scene, _gap, player.pos.z])
	if _left <= 0.0 and scene != "bow" and _index < SCENES.size() - 1:
		_cut()
	battle.hud.blackout = 1.0 - smoothstep(DARK[0], DARK[1], _t)
	_engine_sound(dt)
	_talk(dt)
	fire.step(dt)
	raid.step(dt)
	if not _scored and (_index > 1 or (_index == 1 and fleet.ships and fleet.ships._cue > 0)):
		_scored = true
		Sound.i.cue("combat")
	if _aground < 0.0:
		_sail(dt)
	else:
		_beached(dt)
	if active:
		_cams.frame(scene, dt)
		raid.draw()
		if scene != _seen:
			_seen = scene
			_stage.sight(battle, battle.view.camera, scene in ["follow", "hand"])
		fleet.sight(scene, battle.view.camera)
		battle.rig.shake = maxf(battle.rig.shake, fleet.jolt())
	battle.rig.shake *= exp(-dt * 6.0)
	shove = move_toward(shove, 0.0, dt / 2.4)

func _float() -> void:
	var s := CraftRun.swell(_t, _gap)
	var rock := shove * sin((1.0 - shove) * 9.0)      # 被水柱推歪，盪兩下；水把船整個抬高一點
	craft.float_at(Vector3(_x, s.x + 0.4 * shove * (1.0 - shove), berth_z() - _gap), 0.0, s.y, s.z - rock * 0.085)

## 座機站在甲板上，跟著船搖
func _ride() -> void:
	player.pos = Vector3(_x, craft.floor_y(_x, craft.position.z + STAND), craft.position.z + STAND)
	player.vel = Vector3.ZERO
	player.tilt_target = Vector3(craft.rotation.x, 0, craft.rotation.z)

# ---- 開進來 ----

func _sail(dt: float) -> void:
	_gap -= CraftRun.speed(_gap) * dt
	craft.set_wake(CraftRun.speed(_gap) / CraftRun.CRUISE)
	if _index >= FIRED_ON:
		fire.approach(dt)
	var t := played()
	_bow_spray(dt)
	if scene == "shore" or scene == "bow":
		battle.beach.raise(dt)
		fleet.suppress(dt, craft)
	if scene == "eye":                 # 座機開機：感測鏡片閃兩下亮起來
		_power(t)
	match scene:
		"eye", "inbound", "raid":      # 聽到警報轉過去看，打起來之後轉回來朝前
			player.aim_yaw = GLANCE[0] * smoothstep(GLANCE[1], GLANCE[2], raid.clock) * (1.0 - smoothstep(1.0, 2.5, raid.clock))
		"well":                        # 炸完之後砲塔左右找一下，歸零朝前
			player.aim_yaw = sin(clampf((t - LandingFire.NEAR_MISS) / 1.4, 0.0, 1.0) * TAU) * 0.22
		_:
			player.aim_yaw = 0.0
	if _gap <= 0.0:
		_gap = 0.0
		_aground = 0.0
		craft.obstruct(battle.map)
		battle.map.ensure_bodies(_x, craft.position.z)
		battle.rig.shake = 0.45
		Sound.i.play("sand", 1.2, 1.0, craft.position)      # 鋼底磨過沙子
		Sound.i.play("thump", 0.7, 0.5, craft.position)
	_float()
	_ride()

## 船頭撞碎的浪：水珠往上噴，被風往船尾吹
func _bow_spray(dt: float) -> void:
	_spray -= dt
	if _spray > 0.0:
		return
	_spray = randf_range(0.25, 0.7)
	var side := randf_range(-2.8, 2.8)
	for i in 9:
		var p := craft.to_global(Vector3(side + randf_range(-0.7, 0.7), randf_range(1.4, 2.9), LandingCraft.BOW + 0.7))
		var d: Particles.Dot = battle.fx.dot(p, Vector3(randf_range(-1.6, 1.6), randf_range(2.2, 5.0), randf_range(-2.0, 1.5)), randf_range(0.12, 0.32), Impact.FOAM.darkened(randf() * 0.12), randf_range(0.6, 1.0), 0)
		d.gravity = -9.8
	if randf() < 0.5:
		Sound.i.play("spray", 0.25, 1.0, craft.position)

# ---- 擱淺、放跳板、下船 ----

func _beached(dt: float) -> void:
	_aground += dt
	craft.set_wake(0.0)
	battle.beach.raise(dt)
	fleet.suppress(dt, craft)
	craft.float_at(Vector3(_x, 0.0, berth_z()), 0.0, 0.035 * exp(-_aground * 3.5) * cos(_aground * 9.0))      # 撞上去往前點頭，晃兩下停住
	if _ramp_down < 0.0:
		_ride()
		player.tilt_target.x += 0.09 * exp(-_aground * 4.0)      # 座機跟著往前晃
		if _aground > 0.35 and scene == "bow":
			_show("gate")
			Sound.i.shelter = HULL
		if _aground > CALM:
			if craft.angle <= LandingCraft.RAMP_UP:
				Sound.i.play("chain", 0.4, 1.0, craft.position)      # 絞盤鬆開，鏈條一路跑
			if craft.drop_ramp(dt):
				_ramp_down = 0.0
				battle.rig.shake = 0.5
				CraftRun.slam(battle.fx, craft)
				Sound.i.shelter = 1.0          # 跳板砸下去，外面的槍聲一下子全進來
		return
	if scene == "again":                 # 俾斯麥號的近景：座機還沒動，岸上的時間停著
		_aside -= dt
		if _aside <= 0.0:
			_show("walk")
			navy.salvo(craft.position, BROADSIDE)
		return
	_ramp_down += dt
	if _ramp_down < 4.6:
		fire.rake(dt)
	if _ramp_down < 0.25:
		_ride()
		return
	player.tilt_target = Vector3.ZERO
	var goal := CraftRun.berth(_x) + LandingCraft.BOW + END
	if player.pos.z < goal:            # 座機自己走下跳板
		player.vel = Vector3(0, 0, WALK)
		player.pos.z = minf(goal, player.pos.z + WALK * dt)
	else:
		player.vel = player.vel.lerp(Vector3.ZERO, minf(1.0, dt * 4.0))
	var out := player.pos.z - berth_z() - LandingCraft.BOW      # 離船頭多遠
	match scene:
		"bow", "gate":
			if _ramp_down > LOOK:
				_aside = AGAIN
				_show("again")
		"walk":
			if out > OUT:
				_show("follow")
		"follow":
			if navy.watched():             # 座機剛走到定位，砲廓也剛好炸垮：馬上交還鏡頭（主人 2026-12-30：「最後下船了我們還傻站在那看砲墎被炸掉就有點尷尬」）
				_show("hand")
		"hand":
			if _cams.handed():
				_finish()

## 座機的感測鏡片：t＝開機幾秒。先暗著，閃兩下，亮起來
func _power(t: float) -> void:
	var on := t > 1.0 or (t > 0.45 and t < 0.52) or (t > 0.72 and t < 0.84)
	for k: String in player.parts:
		var p: Part = player.parts[k]
		p.light(on and p.alive)
	if on and not _lit and t < 90.0:
		Sound.i.play("tick", 0.5, 0.8)
	_lit = on

## 無線電：平常照 LandingRadio.CUES 的時間；觀測員報彈著的那幾句，跟著砲彈真的落地的那一刻走
func _talk(dt: float) -> void:
	radio.step(scene, played(), dt)
	if scene == "over":
		_call("splash", navy.eta(0) < -CALL)
		for key: String in REPORTS:
			_call(key, navy.eta(REPORTS[key]) < -REPORT)
	elif _index == FIRED_ON or scene == "well":
		_call("battery", fire.first > CRY)
		_call("boat_hit", fire.lost > CRY)
	elif _aground >= 0.0:
		_call("fire_2", _ramp_down > ORDER)
		_call("straddle", navy.fired and navy.eta(0) < -STRADDLE)
		_call("hit", navy.fired and navy.eta(1) < -REPORT)
		_call("rapid", navy.fired and navy.eta(1) < -REPORT)      # 命中了才下令急速射，排在觀測員那一句後面
	battle.hud.radio = radio.words

func _call(key: String, now: bool) -> void:
	if now and not _calls.has(key):
		_calls[key] = true
		radio.say(key)

## 柴油引擎：開進來時轉得快，靠岸後降成怠速
func _engine_sound(dt: float) -> void:
	var rev := 1.0 if _aground < 0.0 else 0.55
	Sound.i.engine(craft.get_instance_id(), "diesel", lerpf(0.3, 0.55, rev), lerpf(0.55, 0.95, rev), craft.position, dt)      # 要讓出位置給配樂和對話

## 跳過過場：直接站到沙灘上
func skip() -> void:
	if not active:
		return
	if _aground < 0.0:
		craft.obstruct(battle.map)
	craft.float_at(Vector3(_x, 0.0, berth_z()))
	craft.set_ramp(craft.ramp_floor())
	fleet.jump(3.0)
	fleet.lose_one()
	radio.stop(true)                       # 按了跳過就整個停，講到一半的也停；正常演完才讓最後一句講完
	_finish()

func _finish() -> void:
	active = false
	battle.fx.particles.vivid = false
	radio.stop(_ramp_down < 0.0)
	Sound.i.shelter = 1.0
	if not _scored:
		Sound.i.music("combat")
	_power(99.0)
	battle.hud.radio = radio.words
	fleet.show_boats(true)
	craft.visible = true
	player.visible = true
	_stage.restore()
	raid.queue_free()
	fleet.dismiss_ships()
	navy.stay(craft.position)
	_own = CraftRun.new(battle, craft, _x, 0.0).leave_after(7.0)
	var z := berth_z() + LandingCraft.BOW + END
	player.floor_at = Callable()
	player.tilt_target = Vector3.ZERO
	player.place(_x, z, 0.0)
	player.vel = Vector3.ZERO
	battle.pilot.set_process(true)
	battle.rig.set_process(true)
	battle.ai.grace = battle.ai.now() + 6.0
	battle.hud.cine = ""
	battle.hud.blackout = 0.0
	battle.hud.fade_in()
	var cam: Camera3D = battle.view.camera
	cam.near = 2.0
	cam.far = PixelView.FAR
	battle.combat.announced.emit("%s　開始" % battle.mission.title)
