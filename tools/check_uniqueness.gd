extends SceneTree
const Data = preload("res://scripts/data.gd")
const LightEngine = preload("res://scripts/engine.gd")
func _init() -> void:
	for i in range(Data.LEVELS.size()):
		var lv: Dictionary = Data.LEVELS[i]
		var n: int = LightEngine.solution_count(lv)
		var m: int = LightEngine.min_taps(lv)
		print("%s count=%d min=%d par=%d sol_taps=%d" % [str(lv["id"]), n, m, int(lv["par"]), LightEngine.solution_taps(lv)])
	quit(0)
