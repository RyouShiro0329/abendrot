class_name DevArgs
extends RefCounted
## 開發用參數。電腦上寫在指令列「--」後面（--shot=a.png），網頁版寫在網址（?debug=1&orbit=0.5）。

static var _map := {}
static var _read := false

static func _load() -> void:
	_read = true
	var args := OS.get_cmdline_user_args()
	if OS.has_feature("web"):
		for kv in str(JavaScriptBridge.eval("location.search.slice(1)")).split("&", false):
			args.append("--" + kv)
	for a in args:
		var kv := a.trim_prefix("--").split("=", true, 1)
		_map[kv[0]] = kv[1] if kv.size() > 1 else "1"

static func has(name: String) -> bool:
	if not _read:
		_load()
	return _map.has(name)

static func text(name: String, fallback := "") -> String:
	return _map[name] if has(name) else fallback

static func number(name: String, fallback := 0.0) -> float:
	return float(_map[name]) if has(name) else fallback
