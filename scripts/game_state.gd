extends RefCounted
# Save data and current-puzzle state for Echoes: The Glass Atelier.

const Data = preload("res://scripts/data.gd")
const LightEngine = preload("res://scripts/engine.gd")

var save_path := "user://glass_atelier_save.json"
var forced_date := ""

var completed: Dictionary = {}
var daily_done: Dictionary = {}
var daily_last := ""
var daily_streak := 0
var ending_seen := false

var sound_on := true
var reduce_motion := false
var high_contrast := false
var larger_text := false

var level: Dictionary = {}
var level_index := 0
var mode := "campaign"
var rots: Dictionary = {}
var initial: Dictionary = {}
var taps := 0
var hints := 0
var undo_stack: Array = []
var solved := false

func load_game() -> void:
	if not FileAccess.file_exists(save_path):
		return
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return
	var raw := f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(raw) != OK or typeof(parser.data) != TYPE_DICTIONARY:
		return
	var d: Dictionary = parser.data
	completed = d.get("completed", {}) if typeof(d.get("completed", {})) == TYPE_DICTIONARY else {}
	daily_done = d.get("daily_done", {}) if typeof(d.get("daily_done", {})) == TYPE_DICTIONARY else {}
	daily_last = str(d.get("daily_last", ""))
	daily_streak = int(d.get("daily_streak", 0))
	ending_seen = bool(d.get("ending_seen", false))
	sound_on = bool(d.get("sound_on", true))
	reduce_motion = bool(d.get("reduce_motion", false))
	high_contrast = bool(d.get("high_contrast", false))
	larger_text = bool(d.get("larger_text", false))

func save_game() -> void:
	var d := {
		"completed": completed,
		"daily_done": daily_done,
		"daily_last": daily_last,
		"daily_streak": daily_streak,
		"ending_seen": ending_seen,
		"sound_on": sound_on,
		"reduce_motion": reduce_motion,
		"high_contrast": high_contrast,
		"larger_text": larger_text,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()

func today_key() -> String:
	if forced_date != "":
		return forced_date
	return Time.get_date_string_from_system()

func today_daily_level() -> Dictionary:
	var key := today_key()
	var parts := key.split("-")
	var seed_val := 0
	if parts.size() == 3:
		seed_val = int(parts[0]) * 10000 + int(parts[1]) * 100 + int(parts[2])
	return Data.level_for_daily(key, seed_val)

func start_level(lv: Dictionary, new_mode: String, index: int) -> void:
	level = lv
	mode = new_mode
	level_index = index
	rots = LightEngine.initial_rots(lv)
	initial = rots.duplicate()
	taps = 0
	hints = 0
	undo_stack.clear()
	solved = false

func _snapshot() -> Dictionary:
	return {"rots": rots.duplicate(), "taps": taps, "hints": hints, "solved": solved}

func can_rotate(x: int, y: int) -> bool:
	if solved:
		return false
	var map: Dictionary = LightEngine.piece_map(level)
	var k: String = LightEngine.cell_key(x, y)
	if not map.has(k):
		return false
	return LightEngine.is_rotatable(map[k])

func rotate(x: int, y: int) -> bool:
	if not can_rotate(x, y):
		return false
	undo_stack.append(_snapshot())
	if undo_stack.size() > 120:
		undo_stack.pop_front()
	var map: Dictionary = LightEngine.piece_map(level)
	var k: String = LightEngine.cell_key(x, y)
	var p: Dictionary = map[k]
	var states: int = LightEngine.piece_turn_states(p)
	rots[k] = posmod(int(rots.get(k, 0)) + 1, states)
	taps += 1
	var sim: Dictionary = LightEngine.simulate(level, rots)
	solved = bool(sim.get("solved", false))
	return true

func hint() -> Dictionary:
	if solved:
		return {}
	var map: Dictionary = LightEngine.piece_map(level)
	var sol: Dictionary = LightEngine.solution_rots(level)
	for k in sol.keys():
		if not map.has(k):
			continue
		var p: Dictionary = map[k]
		var states: int = LightEngine.piece_turn_states(p)
		var cur: int = posmod(int(rots.get(k, 0)), states)
		var target: int = posmod(int(sol[k]), states)
		if cur == target:
			continue
		undo_stack.append(_snapshot())
		rots[k] = posmod(cur + 1, states)
		hints += 1
		var sim: Dictionary = LightEngine.simulate(level, rots)
		solved = bool(sim.get("solved", false))
		var ks := str(k)
		var parts: PackedStringArray = ks.split(",")
		return {"ok": true, "x": int(parts[0]), "y": int(parts[1])}
	return {}

func undo() -> bool:
	if undo_stack.is_empty():
		return false
	var snap: Dictionary = undo_stack.pop_back()
	rots = snap["rots"].duplicate()
	taps = int(snap["taps"])
	hints = int(snap["hints"])
	solved = bool(snap["solved"])
	return true

func reset_board() -> void:
	if solved:
		return
	undo_stack.append(_snapshot())
	rots = initial.duplicate()
	taps = 0
	solved = false

func stars() -> int:
	return LightEngine.stars_for(taps, hints, int(level.get("par", 1)))

func record_solved() -> void:
	if mode == "daily":
		var key := today_key()
		var prev := int(daily_done.get(key, 0))
		daily_done[key] = max(prev, stars())
		if daily_last != key:
			var prev_day := _prev_date_key(key)
			if daily_last == prev_day:
				daily_streak += 1
			else:
				daily_streak = 1
			daily_last = key
		else:
			daily_streak = max(daily_streak, 1)
	else:
		var id := str(level.get("id", ""))
		var prev_stars := int(completed.get(id, {}).get("stars", 0)) if typeof(completed.get(id, null)) == TYPE_DICTIONARY else 0
		var prev_taps := int(completed.get(id, {}).get("taps", 999)) if typeof(completed.get(id, null)) == TYPE_DICTIONARY else 999
		completed[id] = {
			"stars": max(prev_stars, stars()),
			"taps": min(prev_taps, taps),
			"hints": hints,
		}
	save_game()

func _prev_date_key(key: String) -> String:
	# Manual civil-date arithmetic avoids timezone or DST surprises.
	var p := key.split("-")
	if p.size() != 3:
		return ""
	var y := int(p[0])
	var m := int(p[1])
	var d := int(p[2]) - 1
	if d < 1:
		m -= 1
		if m < 1:
			m = 12
			y -= 1
		d = _days_in_month(y, m)
	return "%04d-%02d-%02d" % [y, m, d]

func _days_in_month(y: int, m: int) -> int:
	if m == 2:
		var leap := (y % 4 == 0 and y % 100 != 0) or y % 400 == 0
		return 29 if leap else 28
	if m in [4, 6, 9, 11]:
		return 30
	return 31

func level_stars(index: int) -> int:
	var lv: Dictionary = Data.LEVELS[index]
	if completed.has(str(lv["id"])):
		return int(completed[str(lv["id"])].get("stars", 0))
	return 0

func is_level_unlocked(index: int) -> bool:
	if index <= 0:
		return true
	if index >= Data.LEVELS.size():
		return false
	return completed.has(str(Data.LEVELS[index - 1]["id"]))

func chapter_progress(chapter: int) -> Dictionary:
	var done := 0
	var stars := 0
	var total := 0
	for i in range(Data.LEVELS.size()):
		if int(Data.LEVELS[i]["chapter"]) == chapter:
			total += 1
			if completed.has(str(Data.LEVELS[i]["id"])):
				done += 1
				stars += int(completed[str(Data.LEVELS[i]["id"])].get("stars", 1))
	return {"done": done, "total": total, "stars": stars}

func chapter_three_star_count(chapter: int) -> int:
	var n := 0
	for i in range(Data.LEVELS.size()):
		if int(Data.LEVELS[i]["chapter"]) == chapter and level_stars(i) >= 3:
			n += 1
	return n

func flawless_chapter(chapter: int) -> bool:
	var prog: Dictionary = chapter_progress(chapter)
	var total := int(prog["total"])
	return total > 0 and int(prog["done"]) >= total and int(prog["stars"]) >= total * 3

func flawless_seals() -> int:
	var n := 0
	for ci in range(Data.CHAPTERS.size()):
		if flawless_chapter(ci):
			n += 1
	return n

func flawless_windows() -> int:
	var n := 0
	for i in range(Data.LEVELS.size()):
		if level_stars(i) >= 3:
			n += 1
	return n

func total_stars() -> int:
	var s := 0
	for i in range(Data.LEVELS.size()):
		s += level_stars(i)
	return s

func windows_done() -> int:
	var n := 0
	for i in range(Data.LEVELS.size()):
		if completed.has(str(Data.LEVELS[i]["id"])):
			n += 1
	return n

func next_unlocked_index() -> int:
	for i in range(Data.LEVELS.size()):
		if is_level_unlocked(i) and not completed.has(str(Data.LEVELS[i]["id"])):
			return i
	return Data.LEVELS.size() - 1

func reset_all_progress() -> void:
	completed = {}
	daily_done = {}
	daily_last = ""
	daily_streak = 0
	ending_seen = false
	save_game()
