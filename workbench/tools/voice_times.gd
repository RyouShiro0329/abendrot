extends "res://tests/battle_case.gd"
## 把搶灘開場從頭演一遍，記下每一句無線電從第幾秒開始、最多可以講多久，給 voice_fit.py 用。跑之前先把 assets/voice/landing/ 的錄音移開，不然會照舊錄音的長度排隊。
## 用法：OUT=時間表.json godot --headless --fixed-fps 30 --path 專案 -s 這個檔 -- --norotate --battle --seed=3 --dz=1
## 一句最多講到下一句開始之前（voice_fit.py 會在頭尾加 0.13 秒的沙沙聲，再留一點空）；喊「放」的要在開火前講完；報岸砲開火的要在近失彈落下前講完（之後耳朵會聾掉）。

const ORDERS := {"fire_1": 0, "rod_fire": 1, "nev_fire": 2, "fire_2": 0}      # 喊「放」的那幾句 → 哪一艘開火
const TAIL := {"rod_ready": 1.6, "rod_open": 1.6, "nev_ready": 2.8, "nev_plot": 1.7, "splash": 1.2, "over": 1.55, "rod_straddle": 1.2, "nev_hit": 2.45, "correct": 2.0, "alarm": 2.65, "tally": 2.0, "ready": 3.2, "permit": 1.0, "straddle": 1.35, "hit": 1.75, "rapid": 1.9}      # 一句接一句排隊講的：各給幾秒

func cases() -> void:
	bt._ended = true
	var land: Landing = bt.landing
	var said := []                     # [第幾秒, 代號]
	var fire := [[], [], []]           # 每艘戰艦有砲塔開火在第幾秒
	var down := []                     # 每一組砲彈落地在第幾秒
	var near := []                     # 近失彈在第幾秒
	var shut := 0.0                    # 過場結束
	while land.active:
		await process_frame
		shut = land._t
		while said.size() < land.radio.said.size():
			said.append([land._t, land.radio.said[said.size()]])
		for n in fire.size() if land.fleet.ships else 0:
			if Array(land.fleet.ships.ships[n]._since).any(func(t: float) -> bool: return t < 0.05):
				fire[n].append(land._t)
		if land.fire.missed:
			near.append(land._t)
		if land.navy._due.any(func(t: float) -> bool: return t <= 0.0 and t > -0.034):
			down.append(land._t)
	var out := {}
	var queue := 0.0
	for i in said.size():
		var key: String = said[i][1]
		var at: float = said[i][0]
		var stop: float = said[i + 1][0] if i + 1 < said.size() else shut + 1.0
		var next := func(times: Array) -> float: return times.filter(func(t: float) -> bool: return t > at).min()
		if ORDERS.has(key):
			stop = minf(stop, next.call(fire[ORDERS[key]]) + 0.1)
		if key == "battery":
			stop = minf(stop, next.call(near))
		if TAIL.has(key):
			at = maxf(at, queue)
			stop = at + TAIL[key] + 0.22
			queue = at + TAIL[key] + 0.13 + LandingRadio.BREATH
		out[key] = {at = snappedf(at - 1.0 / 30.0, 0.001), room = snappedf(stop - at - 0.22, 0.01)}
	FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE).store_string(JSON.stringify(out, " ", false))
	print("［時間表］", out.size(), " 句，全長 %.1f 秒" % shut)
