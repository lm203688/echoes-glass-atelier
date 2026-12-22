extends SceneTree
# Deterministic screenshot driver for Echoes: The Glass Atelier.
# Set GLASS_SHOT_DIR and run under xvfb-run at the desired resolution.

const Data = preload("res://scripts/data.gd")
const LightEngine = preload("res://scripts/engine.gd")
var main: Control
var out_dir := ""
var shot_count := 0
var save_path := "/tmp/glass_atelier_capture_save.json"

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func _shot(filename: String) -> void:
	await _frames(3)
	await RenderingServer.frame_post_draw
	var img: Image = get_root().get_texture().get_image()
	var path: String = out_dir.path_join(filename)
	var err: int = img.save_png(path)
	if err != OK:
		push_error("failed to save " + path)
	else:
		shot_count += 1
		print("shot ", filename, " ", img.get_width(), "x", img.get_height())

func _set_fixture(complete_windows: int = 8, all_three: bool = false) -> void:
	var s = main.state
	s.completed = {}
	s.daily_done = {}
	s.daily_last = ""
	s.daily_streak = 0
	s.ending_seen = false
	s.sound_on = true
	s.reduce_motion = false
	s.high_contrast = false
	s.larger_text = false
	var pattern := [3, 3, 3, 3, 2, 3, 2, 3, 3, 2, 3, 3]
	for i in range(mini(complete_windows, Data.LEVELS.size())):
		var lv: Dictionary = Data.LEVELS[i]
		var stars: int = 3 if all_three else pattern[i % pattern.size()]
		s.completed[str(lv["id"])] = {"stars": stars, "taps": int(lv["par"]) + (1 if stars == 2 else 0), "hints": 1 if stars == 2 else 0}
	s.daily_done["2026-12-20"] = 3
	s.daily_done["2026-12-21"] = 3
	s.daily_done["2026-12-22"] = 2
	s.daily_last = "2026-12-22"
	s.daily_streak = 3
	s.save_game()

func _open_fixture(index: int, build: bool = true) -> void:
	main._start_level(index)
	await _frames(2)

func _partial_solve(index: int, steps: int) -> void:
	var s = main.state
	var sol: Dictionary = LightEngine.solution_rots(Data.LEVELS[index])
	var map: Dictionary = LightEngine.piece_map(Data.LEVELS[index])
	var done := 0
	for k in sol.keys():
		if done >= steps:
			break
		var p: Dictionary = map[k]
		var states: int = LightEngine.piece_turn_states(p)
		while int(s.rots.get(k, 0)) != int(sol[k]):
			s.rotate(int(p["x"]), int(p["y"]))
			done += 1
			if done >= steps:
				break
	main._board.refresh(s.rots)
	main._update_hud()
	await _frames(2)

func _solve_current() -> void:
	var s = main.state
	var sol: Dictionary = LightEngine.solution_rots(s.level)
	var map: Dictionary = LightEngine.piece_map(s.level)
	for k in sol.keys():
		var p: Dictionary = map[k]
		var states: int = LightEngine.piece_turn_states(p)
		while int(s.rots.get(k, 0)) != int(sol[k]):
			s.rotate(int(p["x"]), int(p["y"]))
	main._board.refresh(s.rots)
	main._update_hud()
	main._handle_solved()
	await _frames(2)

func _run() -> void:
	out_dir = OS.get_environment("GLASS_SHOT_DIR")
	if out_dir == "":
		out_dir = ProjectSettings.globalize_path("res://shots")
	DirAccess.make_dir_recursive_absolute(out_dir)
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(save_path)

	var scene: PackedScene = load("res://scenes/GlassAtelier.tscn")
	main = scene.instantiate()
	main.save_path_override = save_path
	root.add_child(main)
	await _frames(4)
	main.set_forced_date("2026-12-22")
	main.state.forced_date = "2026-12-22"

	# 01 — fresh title
	main._show_title()
	await _shot("01_title.png")

	# 02 — journey mid-progress (20 windows: chapters I-IV restored, V open, VI sealed)
	_set_fixture(20)
	main._show_journey()
	await _shot("02_journey.png")
	var journey_scroll = main._find_named(main, "JourneyScroll")
	var card5 = main._find_named(main, "ChapterCard5")
	if journey_scroll != null and card5 != null:
		journey_scroll.scroll_vertical = int(card5.position.y) - 4
		await _frames(2)
	await _shot("02b_journey_master.png")

	# 02c/02d — Atelier Gallery with Chapters I-IV restored and Chapter V half lit
	_set_fixture(24)
	main._show_gallery()
	await _shot("02c_gallery.png")
	var gallery_scroll = main._find_named(main, "GalleryScroll")
	var gallery_head5 = main._find_named(main, "GalleryChapterHead5")
	if gallery_scroll != null and gallery_head5 != null:
		gallery_scroll.scroll_vertical = int(gallery_head5.position.y) - 4
		await _frames(2)
	await _shot("02d_gallery_late.png")

	# 03 — chapter intro, chapter V The Dye Works
	main._backdrop.set_chapter(4)
	main._show_chapter_intro(20)
	await _shot("03_chapter_intro.png")
	main._clear_modal()
	await _frames(1)

	# 04 — window 29 start (7x7, two lamps, two prisms)
	main._start_level(28)
	await _frames(2)
	await _shot("04_window_start.png")

	# 05 — dye window after smart partial solve (colours split, one dye pane active)
	_set_fixture(28)
	main._start_level(23)
	await _frames(2)
	await _partial_solve(23, 4)
	await _shot("05_beams_partial.png")

	# 06 — hint highlight with hint text toast
	main._on_hint_pressed()
	await _frames(2)
	await _shot("06_hint.png")

	# 07 — finale solved board and result modal (window 36 of 36)
	_set_fixture(35)
	main._start_level(35)
	await _frames(2)
	await _partial_solve(35, 8)
	await _shot("07_solved_board.png")
	main._handle_solved()
	await _frames(2)
	await _shot("08_result.png")
	main._clear_modal()
	await _frames(1)

	# 09 — how to play
	main._show_howto("title")
	await _shot("09_howto.png")

	# 10 — settings
	main._show_settings()
	await _shot("10_settings.png")

	# 11 — daily window
	main._start_daily()
	await _frames(2)
	await _shot("11_daily.png")

	# 12 — ending (all 36 windows, 108 stars, all six flawless seals)
	_set_fixture(36, true)
	main._show_ending()
	await _shot("12_ending.png")

	# 13 — high contrast board
	main.state.high_contrast = true
	main.state.reduce_motion = false
	main.state.larger_text = false
	main._start_level(25)
	await _frames(2)
	await _partial_solve(25, 3)
	await _shot("13_high_contrast.png")

	# 14 — larger text board
	main.state.high_contrast = false
	main.state.larger_text = true
	main._start_level(20)
	await _frames(2)
	await _shot("14_larger_text.png")

	print("CAPTURE DONE: ", shot_count, " shots -> ", out_dir)
	quit(0)
