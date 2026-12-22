extends SceneTree
const Data = preload("res://scripts/data.gd")
const State = preload("res://scripts/game_state.gd")
var checks := 0
var failures := 0
func check(c: bool, m: String) -> void:
	checks += 1
	if not c:
		failures += 1
		print("FAIL: ", m)
func _init() -> void:
	var path := "/tmp/glass_atelier_state_test.json"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	var s = State.new()
	s.save_path = path
	s.load_game()
	check(s.sound_on and not s.reduce_motion, "defaults")
	s.start_level(Data.LEVELS[0], "campaign", 0)
	check(not s.solved, "starts unsolved")
	# Wrong cell is refused.
	check(not s.rotate(0, 0), "wall is not rotatable")
	# Solve via hint while checking undo snapshot and hint count.
	var h: Dictionary = s.hint()
	check(not h.is_empty(), "hint returns a move")
	check(s.hints == 1 and s.taps == 0 and s.solved, "hint solves level 1 without counting taps")
	check(s.stars() == 2, "hint caps at two stars")
	check(s.undo(), "undo after hint")
	check(not s.solved and s.hints == 0, "undo restores unsolved and hint count")
	# Rotate to solve.
	check(s.rotate(2, 2), "mirror rotates")
	check(s.solved and s.taps == 1 and s.stars() == 3, "par solve earns three stars")
	s.record_solved()
	check(s.is_level_unlocked(1), "next level unlocks")
	check(not s.is_level_unlocked(2), "later level still locked")
	check(s.total_stars() == 3, "total stars")
	check(s.flawless_windows() == 1 and not s.flawless_chapter(0) and s.flawless_seals() == 0, "first window alone is not a flawless chapter")
	check(s.chapter_three_star_count(0) == 1, "chapter three-star count")
	var sf = State.new()
	sf.completed = {"w01": {"stars": 3}, "w02": {"stars": 3}, "w03": {"stars": 3}, "w04": {"stars": 2}}
	check(sf.flawless_chapter(0) == false and sf.flawless_seals() == 0, "one two-star window blocks the chapter seal")
	sf.completed["w04"] = {"stars": 3}
	check(sf.flawless_chapter(0) and sf.flawless_seals() == 1, "four three-star windows earn the chapter seal")
	check(sf.flawless_windows() == 4 and sf.chapter_three_star_count(0) == 4, "flawless totals")
	sf.completed["w05"] = {"stars": 3}
	check(sf.flawless_windows() == 5 and sf.flawless_seals() == 1, "partial next chapter does not earn a second seal")
	# Reset resets rotations and taps, keeps hints.
	s.start_level(Data.LEVELS[1], "campaign", 1)
	s.hint()
	check(s.hints == 1, "hint counted on level 2")
	s.rotate(3, 4)
	s.reset_board()
	check(s.taps == 0 and not s.solved and s.hints == 1, "reset restores start and preserves hints")
	# Save/load roundtrip.
	s.save_game()
	var s2 = State.new()
	s2.save_path = path
	s2.load_game()
	check(s2.completed.has("w01") and int(s2.completed["w01"]["stars"]) == 3, "save roundtrip completion")
	# Daily streak.
	s2.forced_date = "2026-12-22"
	s2.start_level(s2.today_daily_level(), "daily", 0)
	s2.record_solved()
	check(s2.daily_streak == 1, "first daily streak")
	s2.forced_date = "2026-12-23"
	s2.start_level(s2.today_daily_level(), "daily", 0)
	s2.record_solved()
	check(s2.daily_streak == 2, "consecutive daily streak")
	s2.forced_date = "2026-12-25"
	s2.start_level(s2.today_daily_level(), "daily", 0)
	s2.record_solved()
	check(s2.daily_streak == 1, "gap resets streak")
	# Malformed save fallback.
	var f := FileAccess.open("/tmp/glass_atelier_bad.json", FileAccess.WRITE)
	f.store_string("{not json")
	f.close()
	var s3 = State.new()
	s3.save_path = "/tmp/glass_atelier_bad.json"
	s3.load_game()
	check(s3.completed.is_empty() and s3.sound_on, "malformed save falls back safely")
	# Reset all.
	s2.reset_all_progress()
	check(s2.completed.is_empty() and s2.daily_streak == 0 and s2.sound_on, "reset keeps settings")
	if failures == 0:
		print("STATE PASS: %d checks, 0 failures" % checks)
	else:
		print("STATE FAIL: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)
