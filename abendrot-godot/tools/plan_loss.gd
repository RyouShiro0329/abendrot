extends "res://tests/battle_case.gd"
## 給 tools/plan_loss.py 用：把開場空戰那幾秒的鏡頭、每一架飛機、每一艘船在哪裡存成檔案（先複製到 tests/ 再跑）。
## 用法：OUT=檔名.json godot --headless --path 專案 --fixed-fps 30 -s tests/plan_loss.gd -- --norotate --battle --dz=0 --seed=3

func cases() -> void:
	bt._ended = true
	var land: Landing = bt.landing
	var out := {"frames": []}
	while land.active and land.scene != "shore":
		await process_frame
		if land.raid.clock < 3.0:
			continue
		var c: Camera3D = bt.view.camera
		var where := func(p: LandingRaid.Flyer) -> Array: return _v(p.at.origin)
		out.home = _v(land.raid._home)
		out.frames.append({"c": land.raid.clock, "eye": _v(c.global_position), "f": _v(-c.global_basis.z), "sp": land.raid.spits.map(where), "ra": land.raid.ravens.map(where),
			"boats": [_v(land.craft.position)] + land.fleet.runs.map(func(q: CraftRun) -> Array: return _v(q.craft.global_position))})
	FileAccess.open(OS.get_environment("OUT"), FileAccess.WRITE).store_string(JSON.stringify(out))

func _v(a: Vector3) -> Array:
	return [snappedf(a.x, 0.01), snappedf(a.y, 0.01), snappedf(a.z, 0.01)]
