extends SceneTree
const LightEngine = preload("res://scripts/engine.gd")
func _init() -> void:
	var f := FileAccess.open("res://tools/selected_levels.json", FileAccess.READ)
	var data = JSON.parse_string(f.get_as_text())
	var bad := 0
	for i in range(data.size()):
		var lv: Dictionary = data[i]
		var s0: Dictionary = LightEngine.simulate(lv, LightEngine.initial_rots(lv))
		var s1: Dictionary = LightEngine.simulate(lv, LightEngine.solution_rots(lv))
		var cnt: int = LightEngine.solution_count(lv)
		var mt: int = LightEngine.min_taps(lv)
		var st: int = LightEngine.solution_taps(lv)
		var ok: bool = not bool(s0.get("solved", false)) and bool(s1.get("solved", false)) and cnt == 1 and mt == int(lv["par"]) and st == int(lv["par"])
		if not ok: bad += 1
		print("%s %s start_solved=%s canon=%s count=%d min=%d par=%d taps=%d" % [str(lv["id"]), "OK" if ok else "BAD", str(s0.get("solved", false)), str(s1.get("solved", false)), cnt, mt, int(lv["par"]), st])
	print("bad=", bad)
	quit(0 if bad == 0 else 1)
