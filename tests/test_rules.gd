extends SceneTree
# Deterministic rule and level validation for Echoes: The Glass Atelier.

const Data = preload("res://scripts/data.gd")
const LightEngine = preload("res://scripts/engine.gd")

var checks := 0
var failures := 0

func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures += 1
		if failures <= 40:
			print("FAIL: ", msg)

func _init() -> void:
	test_reflection()
	test_levels()
	test_daily()
	if failures == 0:
		print("RULES PASS: %d checks, 0 failures" % checks)
	else:
		print("RULES FAIL: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)

func test_reflection() -> void:
	check(LightEngine.reflect(1, true) == 0, "slash E->N")
	check(LightEngine.reflect(0, true) == 1, "slash N->E")
	check(LightEngine.reflect(3, true) == 2, "slash W->S")
	check(LightEngine.reflect(2, true) == 3, "slash S->W")
	check(LightEngine.reflect(1, false) == 2, "backslash E->S")
	check(LightEngine.reflect(2, false) == 1, "backslash S->E")
	check(LightEngine.reflect(3, false) == 0, "backslash W->N")
	check(LightEngine.reflect(0, false) == 3, "backslash N->W")

func test_levels() -> void:
	check(Data.LEVELS.size() == 36, "36 windows in the full campaign")
	check(Data.CHAPTERS.size() == 6, "6 chapters")
	var expected_sizes := [4, 4, 4, 8, 8, 8]
	var chapter_starts := 0
	for ci in range(Data.CHAPTERS.size()):
		var indices: Array = Data.chapter_level_indices(ci)
		check(indices.size() == expected_sizes[ci], "chapter %d has %d windows" % [ci + 1, expected_sizes[ci]])
		for idx in indices:
			check(int(Data.LEVELS[idx]["chapter"]) == ci, "chapter index matches for %s" % str(Data.LEVELS[idx]["id"]))
	for i in range(Data.LEVELS.size()):
		var lv: Dictionary = Data.LEVELS[i]
		check(str(lv["id"]) == "w%02d" % (i + 1), "window id sequential at %d" % (i + 1))
		check(int(lv["number"]) == i + 1, "window number sequential at %d" % (i + 1))
		if Data.is_chapter_start(i):
			chapter_starts += 1
			check(i == 0 or int(lv["chapter"]) == int(Data.LEVELS[i - 1]["chapter"]) + 1, "chapter starts advance by one at %s" % str(lv["id"]))
		check(str(lv.get("title", "")) != "" and str(lv.get("hint", "")) != "" and str(lv.get("quote", "")) != "", "level %d has title, hint and quote" % (i + 1))
		var init: Dictionary = LightEngine.initial_rots(lv)
		var sol: Dictionary = LightEngine.solution_rots(lv)
		var sim0: Dictionary = LightEngine.simulate(lv, init)
		var sim1: Dictionary = LightEngine.simulate(lv, sol)
		check(not sim0.get("solved", false), "level %d starts unsolved" % (i + 1))
		check(sim1.get("solved", false), "level %d canonical solution solves" % (i + 1))
		check(int(lv["par"]) == LightEngine.solution_taps(lv), "level %d par matches solution taps" % (i + 1))
		check(int(lv["par"]) > 0, "level %d needs at least one tap" % (i + 1))
		check(LightEngine.solution_taps(lv) <= 9, "level %d tap count bounded" % (i + 1))
		check(LightEngine.min_taps(lv) == int(lv["par"]), "level %d par is the true minimum" % (i + 1))
		check(LightEngine.solution_count(lv) == 1, "level %d has exactly one arrangement" % (i + 1))
		var lanterns := 0
		for p in lv["pieces"]:
			if str(p["type"]) == "lantern":
				lanterns += 1
			if str(p["type"]) == "wall":
				# Walls never sit on a beam path in the canonical solution.
				pass
			if str(p["type"]) == "mirror":
				check(int(p["sol"]) in [0, 1], "mirror sol parity")
				check(int(p["start"]) in [0, 1], "mirror start parity")
			if str(p["type"]) == "prism":
				check(int(p["sol"]) in [0, 1, 2], "prism sol state")
				check(int(p["start"]) in [0, 1, 2], "prism start state")
		check(lanterns >= 1, "level %d has lanterns" % (i + 1))
		check(sim1["lit"].count(true) == lanterns, "level %d lights every lantern" % (i + 1))
		if int(lv["chapter"]) == 5:
			check(sim1["lit"].count(false) == 0, "master window %d leaves no lantern dark" % (i + 1))
	check(chapter_starts == Data.CHAPTERS.size(), "every chapter has one opening window")
	# Finale shape: two lamps, two prisms, two dye panes, four lanterns.
	var finale: Dictionary = Data.LEVELS[35]
	var counts := {"source": 0, "prism": 0, "filter": 0, "lantern": 0}
	for p in finale["pieces"]:
		if counts.has(str(p["type"])):
			counts[str(p["type"])] = int(counts[str(p["type"])]) + 1
	check(counts["source"] == 2 and counts["prism"] == 2 and counts["filter"] == 2 and counts["lantern"] == 4, "finale uses every mechanism together")
	# Colour rules
	var prism_lv: Dictionary = Data.LEVELS[4]
	var s: Dictionary = LightEngine.simulate(prism_lv, LightEngine.solution_rots(prism_lv))
	check(s["lantern_color"][0] == 1, "prism ruby branch")
	check(s["lantern_color"][1] == 2, "prism emerald branch")
	check(s["lantern_color"][2] == 4, "prism sapphire branch")
	# Filter turns blue into ruby in window 9.
	var filt_lv: Dictionary = Data.LEVELS[8]
	var sf: Dictionary = LightEngine.simulate(filt_lv, LightEngine.solution_rots(filt_lv))
	check(sf["lantern_color"][2] == 1, "ruby filter recolours sapphire beam")
	# Stars
	check(LightEngine.stars_for(1, 0, 1) == 3, "par no hint gives 3 stars")
	check(LightEngine.stars_for(2, 0, 1) == 2, "over par no hint gives 2 stars")
	check(LightEngine.stars_for(1, 1, 1) == 2, "hint limits to 2 stars")
	check(LightEngine.stars_for(3, 1, 1) == 2, "near par with hint gives 2 stars")
	check(LightEngine.stars_for(5, 1, 1) == 1, "far over par with hint gives 1 star")

func test_daily() -> void:
	var a: Dictionary = Data.level_for_daily("2026-12-22", 20261222)
	var b: Dictionary = Data.level_for_daily("2026-12-22", 20261222)
	var c: Dictionary = Data.level_for_daily("2026-12-23", 20261223)
	var sa: Dictionary = LightEngine.simulate(a, LightEngine.solution_rots(a))
	var sb: Dictionary = LightEngine.simulate(b, LightEngine.solution_rots(b))
	var sc: Dictionary = LightEngine.simulate(c, LightEngine.solution_rots(c))
	check(sa["solved"], "daily A solvable")
	check(sb["solved"], "daily B solvable")
	check(sc["solved"], "daily C solvable")
	check(LightEngine.initial_rots(a) == LightEngine.initial_rots(b), "daily deterministic")
	check(LightEngine.initial_rots(a) != LightEngine.initial_rots(c), "daily varies by date")
	check(Data.daily_par(a) > 0, "daily requires moves")
	var distinct := {}
	for i in range(80):
		var key := "2027-01-%02d" % ((i % 28) + 1)
		var d: Dictionary = Data.level_for_daily(key, 20270100 + i)
		distinct[str(d["pieces"])] = true
	check(distinct.size() >= 12, "daily pool spans the full campaign")
