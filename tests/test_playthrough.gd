extends SceneTree
# End-to-end UI playthrough test: drives the real buttons, modals, daily flow and settings.
const Data = preload("res://scripts/data.gd")
const State = preload("res://scripts/game_state.gd")
const LightEngine = preload("res://scripts/engine.gd")

var main
var checks := 0
var failures := 0
const SAVE := "/tmp/glass_atelier_playthrough_test.json"

func check(c: bool, m: String) -> void:
	checks += 1
	if not c:
		failures += 1
		print("FAIL: ", m)

func _initialize() -> void:
	_run.call_deferred()

func frames(n: int = 2) -> void:
	for i in range(n):
		await process_frame

func find_node(node_name: String) -> Node:
	return main._find_named(main, node_name)

func press(node_name: String, note: String = "") -> bool:
	var b = find_node(node_name)
	if b == null or not (b is Button):
		check(false, "button exists: %s %s" % [node_name, note])
		return false
	if (b as Button).disabled:
		check(false, "button enabled: %s %s" % [node_name, note])
		return false
	(b as Button).pressed.emit()
	return true

func button_text(node_name: String) -> String:
	var b = find_node(node_name)
	return (b as Button).text if b != null and b is Button else ""

func label_texts() -> Array:
	var out: Array = []
	_collect_labels(main, out)
	return out

func _collect_labels(n: Node, out: Array) -> void:
	if n is Label:
		out.append((n as Label).text)
	for c in n.get_children():
		_collect_labels(c, out)

func has_label(fragment: String) -> bool:
	for t in label_texts():
		if str(t).find(fragment) != -1:
			return true
	return false

func tap_cell(x: int, y: int) -> void:
	var board = main._board
	check(board != null, "board exists for tap")
	if board == null:
		return
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	ev.position = board._cell_center(x, y)
	board._gui_input(ev)

func solve_by_clicks(note: String = "") -> void:
	var lv: Dictionary = main.state.level
	var pieces: Array = lv.get("pieces", [])
	var any := false
	for p in pieces:
		if not LightEngine.is_rotatable(p):
			continue
		any = true
		var x := int(p["x"])
		var y := int(p["y"])
		var k: String = LightEngine.cell_key(x, y)
		var states: int = LightEngine.piece_turn_states(p)
		var cur: int = int(main.state.rots.get(k, int(p.get("start", 0))))
		var need: int = posmod(int(p.get("sol", 0)) - cur, states)
		for i in range(need):
			tap_cell(x, y)
	check(any, "level has rotatable pieces %s" % note)
	await frames(3)

func _run() -> void:
	DirAccess.remove_absolute(SAVE) if FileAccess.file_exists(SAVE) else null
	var packed: PackedScene = load("res://scenes/GlassAtelier.tscn")
	check(packed != null, "main scene loads")
	main = packed.instantiate()
	main.save_path_override = SAVE
	root.add_child(main)
	await frames(3)

	# ── 1. Title ─────────────────────────────────────────────────────────
	check(main._screen == "title", "boots to title")
	check(find_node("TitleScreen") != null, "title screen built")
	check(find_node("TitleArt") != null, "title rose window built")
	check(button_text("PrimaryButton") == "BEGIN THE LIGHT", "fresh primary copy")
	check(main.state.windows_done() == 0 and main.state.total_stars() == 0, "fresh save state")
	check(has_label("36 windows  ·  no timer  ·  fully offline"), "title footer")

	# ── 2. How To Play from title ────────────────────────────────────────
	press("HowToButton")
	await frames(1)
	check(main._screen == "howto", "howto opens from title")
	check(find_node("HowToScreen") != null, "howto screen exists")
	check(has_label("MIRRORS") and has_label("PRISMS") and has_label("DYE GLASS"), "howto legends")
	press("BackButton")
	await frames(1)
	check(main._screen == "title", "howto back returns to title")

	# ── 3. Settings: four toggles, each ON→OFF→ON round trip ─────────────
	press("SettingsButton")
	await frames(1)
	check(main._screen == "settings", "settings opens")
	check(button_text("SoundToggle") == "ON" and main.audio.sound_on, "sound starts on")
	check(button_text("MotionToggle") == "OFF" and not main.state.reduce_motion, "motion starts off")
	check(button_text("ContrastToggle") == "OFF" and not main.state.high_contrast, "contrast starts off")
	check(button_text("TextToggle") == "OFF" and not main.state.larger_text, "text starts off")

	press("SoundToggle")
	await frames(1)
	check(not main.state.sound_on and not main.audio.sound_on and button_text("SoundToggle") == "OFF", "sound toggles off")
	press("SoundToggle")
	await frames(1)
	check(main.state.sound_on and main.audio.sound_on and button_text("SoundToggle") == "ON", "sound toggles back on")

	press("MotionToggle")
	await frames(1)
	check(main.state.reduce_motion and main._backdrop.reduce_motion and button_text("MotionToggle") == "ON", "motion toggles on")
	press("MotionToggle")
	await frames(1)
	check(not main.state.reduce_motion and not main._backdrop.reduce_motion and button_text("MotionToggle") == "OFF", "motion toggles off")

	press("ContrastToggle")
	await frames(1)
	check(main.state.high_contrast and main._backdrop.hc and button_text("ContrastToggle") == "ON", "contrast toggles on")
	press("ContrastToggle")
	await frames(1)
	check(not main.state.high_contrast and not main._backdrop.hc and button_text("ContrastToggle") == "OFF", "contrast toggles off")

	press("TextToggle")
	await frames(1)
	check(main.state.larger_text and button_text("TextToggle") == "ON", "larger text toggles on")
	press("TextToggle")
	await frames(1)
	check(not main.state.larger_text and button_text("TextToggle") == "OFF", "larger text toggles off")

	press("BackButton")
	await frames(1)
	check(main._screen == "title", "settings back returns to title")

	# ── 4. Journey locks and first chapter intro ─────────────────────────
	press("JourneyButton")
	await frames(1)
	check(main._screen == "journey", "journey opens")
	check(button_text("GalleryButton").find("0 / 36 RESTORED") != -1, "journey gallery entry shows zero restored")
	var w2 = find_node("Window_w02")
	check(w2 != null and (w2 as Button).disabled, "w02 locked initially")
	var w5 = find_node("Window_w05")
	check(w5 != null and (w5 as Button).disabled, "w05 locked initially")

	# Gallery empty state, locked tile toast, and back navigation.
	press("GalleryButton")
	await frames(1)
	check(main._screen == "gallery" and find_node("GalleryScreen") != null, "gallery opens from journey")
	check(find_node("GalleryScroll") != null and find_node("GalleryGrid1") != null, "gallery scroll and chapter grids built")
	check(has_label("THE ATELIER GALLERY") and has_label("0 / 36"), "gallery title and count")
	var tile1 = find_node("GalleryTile_w01")
	check(tile1 != null and not tile1.done, "tile w01 unlit at fresh save")
	check(find_node("GallerySeal1") != null and not (find_node("GallerySeal1") as Node).earned, "gallery seal starts locked")
	var tile13 = find_node("GalleryTile_w13")
	check(tile13 != null and not tile13.unlocked, "tile w13 locked at fresh save")
	press("GalleryTile_w01")
	await frames(1)
	check(main._screen == "gallery" and main._toast_label.text == "Restore this window to add it to the gallery.", "unlit tile explains how to collect")
	press("GalleryTile_w13")
	await frames(1)
	check(main._screen == "gallery" and main._toast_label.text == "Restore the previous window first.", "sealed tile explains unlock")
	press("BackButton")
	await frames(1)
	check(main._screen == "journey" and main._toast_panel.visible == false, "gallery back returns to journey and hides toast")

	press("Window_w01")
	await frames(1)
	check(main._screen == "journey", "w01 press opens intro overlay before entering")
	check(find_node("ChapterIntroModal") != null and find_node("ChapterPanel") != null, "chapter I intro modal")
	check(button_text("EnterChapterButton") == "ENTER THE WINDOW", "chapter enter button")
	press("EnterChapterButton")
	await frames(2)
	check(main._screen == "game" and main._modal_layer.get_child_count() == 0, "enter chapter starts game")
	check(str(main.state.level.get("id", "")) == "w01", "w01 is active")
	check(main._board != null and main._board.size.x >= 300.0, "board laid out at playable size")
	check(has_label("WINDOW 01 OF 36"), "window counter shown")

	# ── 5. w01: solve by real board clicks → 3★ result modal ─────────────
	await solve_by_clicks("w01")
	check(main.state.solved, "w01 solved by clicks")
	check(find_node("ResultModal") != null and find_node("ResultPanel") != null, "w01 result modal")
	check(find_node("ResultStars") != null and (find_node("ResultStars") as Node).stars == 3, "w01 earns three stars")
	check(main.state.completed.has("w01") and int(main.state.completed["w01"]["stars"]) == 3, "w01 recorded with 3 stars")
	check(has_label("Three stars. Not a ray wasted."), "three-star result line")
	check(button_text("NextWindowButton") == "NEXT WINDOW", "w01 next copy")

	# ── 6. Next → w02; exercise HINT, UNDO, RESET, REPLAY ────────────────
	press("NextWindowButton")
	await frames(2)
	check(main._screen == "game" and str(main.state.level["id"]) == "w02", "advances to w02")
	check(main._modal_layer.get_child_count() == 0, "w02 has no chapter modal mid-chapter")
	var first_piece: Dictionary = {}
	for p in main.state.level["pieces"]:
		if LightEngine.is_rotatable(p):
			first_piece = p
			break
	# One manual tap then reset.
	tap_cell(int(first_piece["x"]), int(first_piece["y"]))
	await frames(1)
	check(main.state.taps == 1 and not main.state.solved, "manual tap registers on w02")
	check(not (find_node("UndoButton") as Button).disabled, "undo enabled after tap")
	press("ResetButton")
	await frames(1)
	check(main.state.taps == 0 and not main.state.solved, "reset clears taps")
	for k in main.state.initial.keys():
		check(int(main.state.rots[k]) == int(main.state.initial[k]), "reset restores rotation %s" % str(k))
	check(main._toast_panel.visible and main._toast_label.text == "Window reset. Hints kept.", "reset toast")
	# Hint once, undo it.
	press("HintButton")
	await frames(1)
	check(main.state.hints == 1 and main.state.taps == 0 and not main.state.solved, "w02 first hint does not solve yet")
	check(main._board._hint_key != "", "hint highlight set on board")
	check(main._toast_panel.visible and main._toast_label.text.begins_with("Hint: "), "hint text shown in toast")
	press("UndoButton")
	await frames(1)
	check(main.state.hints == 0 and main.state.taps == 0 and not main.state.solved, "undo reverses the hint")
	check(main._board._hint_key == "", "undo clears hint highlight")
	for k in main.state.initial.keys():
		check(int(main.state.rots[k]) == int(main.state.initial[k]), "undo restores rotation %s" % str(k))
	# Two hints solve; caps at 2★.
	press("HintButton")
	await frames(1)
	check(main.state.hints == 1 and not main.state.solved, "w02 first hint of pair")
	press("HintButton")
	await frames(3)
	check(main.state.solved and main.state.hints == 2, "second hint solves w02")
	check(find_node("ResultModal") != null, "hint solve opens result modal")
	check((find_node("ResultStars") as Node).stars == 2, "hinted solve caps at two stars")
	check(main.state.completed.has("w02") and int(main.state.completed["w02"]["stars"]) == 2, "recorded two-star w02")
	# Replay with a clean board, then solve by clicks for 3★.
	press("ReplayButton")
	await frames(2)
	check(main._screen == "game" and str(main.state.level["id"]) == "w02", "replay restarts w02")
	check(main._modal_layer.get_child_count() == 0 and main.state.taps == 0 and main.state.hints == 0 and not main.state.solved, "replay resets board state")
	await solve_by_clicks("w02 replay")
	check(main.state.solved, "w02 solved on replay")
	check((find_node("ResultStars") as Node).stars == 3, "clean replay earns three stars")
	check(int(main.state.completed["w02"]["stars"]) == 3, "two-star record upgraded to three")

	# ── 7. w03: in-game help round trip keeps puzzle progress ────────────
	press("NextWindowButton")
	await frames(2)
	check(str(main.state.level["id"]) == "w03", "advances to w03")
	var p3: Dictionary = {}
	for p in main.state.level["pieces"]:
		if LightEngine.is_rotatable(p):
			p3 = p
			break
	tap_cell(int(p3["x"]), int(p3["y"]))
	await frames(1)
	var taps_before: int = main.state.taps
	var rot_before: Dictionary = main.state.rots.duplicate()
	press("GameHelpButton")
	await frames(1)
	check(main._screen == "howto", "in-game help opens howto")
	press("BackButton")
	await frames(2)
	check(main._screen == "game" and str(main.state.level["id"]) == "w03", "help returns to same window")
	check(main.state.taps == taps_before, "help round trip preserves taps")
	for k in rot_before.keys():
		check(int(main.state.rots[k]) == int(rot_before[k]), "help round trip preserves rotation %s" % str(k))
	await solve_by_clicks("w03")
	check(main.state.solved and (find_node("ResultStars") as Node).stars == 3, "w03 solved for three stars")

	# ── 8. Campaign w04..w36 with chapter intros ─────────────────────────
	var intros := {4: "II", 8: "III", 12: "IV", 20: "V", 28: "VI"}
	var intro_titles := {4: "Colour Takes Wing", 8: "The Evening Window", 12: "The Prism Garden", 20: "The Dye Works", 28: "The Master's Window"}
	for idx in range(3, 36):
		var expect_id := "w%02d" % (idx + 1)
		press("NextWindowButton")
		await frames(1)
		if intros.has(idx):
			check(find_node("ChapterIntroModal") != null and find_node("EnterChapterButton") != null, "chapter intro before %s" % expect_id)
			check(has_label("C H A P T E R  %s" % str(intros[idx])), "chapter card numeral before %s" % expect_id)
			check(has_label(str(intro_titles[idx])), "chapter card title before %s" % expect_id)
			press("EnterChapterButton")
			await frames(2)
		else:
			await frames(1)
		check(main._screen == "game" and str(main.state.level.get("id", "")) == expect_id, "entered %s" % expect_id)
		check(main._board != null, "board exists for %s" % expect_id)
		await solve_by_clicks(expect_id)
		check(main.state.solved, "%s solved by clicks" % expect_id)
		check(find_node("ResultModal") != null, "%s result modal" % expect_id)
		check((find_node("ResultStars") as Node).stars == 3, "%s earns three stars" % expect_id)
		check(int(main.state.completed.get(expect_id, {}).get("stars", 0)) == 3, "%s recorded at 3 stars" % expect_id)
		if idx == 3:
			check(main.state.flawless_chapter(0) and main.state.flawless_seals() == 1, "chapter I flawless seal earned after w04 at 3 stars")
			check(has_label("Three stars — flawless chapter seal earned."), "w04 result celebrates the flawless seal")
		if idx == 35:
			check(button_text("NextWindowButton") == "SEE THE ATELIER", "final window copy")
		elif not intros.has(idx + 1):
			check(button_text("NextWindowButton") == "NEXT WINDOW", "mid-chapter next copy at %s" % expect_id)

	# ── 9. Ending, journey completion, title re-entry ────────────────────
	press("NextWindowButton")
	await frames(2)
	check(main._screen == "ending" and find_node("EndingScreen") != null, "ending screen after w36")
	check(main.state.ending_seen, "ending_seen saved")
	check(main.state.windows_done() == 36 and main.state.total_stars() == 108, "all 36 windows at 108 stars before reset")
	check(find_node("EndingArt") != null, "ending rose window built")
	check(has_label("The atelier is awake.") and has_label("36 / 36") and has_label("108 / 108"), "ending copy and totals")
	check(main.state.flawless_seals() == 6 and main.state.flawless_windows() == 36, "all six chapter seals earned at 108 stars")
	check(has_label("Every chapter flawless — all six seals earned."), "ending full-seal caption")
	for seal_i in range(1, Data.CHAPTERS.size() + 1):
		var ending_seal = find_node("EndingSeal%d" % seal_i)
		check(ending_seal != null and ending_seal.earned, "ending seal %d earned" % seal_i)
	press("EndingJourneyButton")
	await frames(1)
	check(main._screen == "journey", "ending journey button")
	check(not (find_node("Window_w36") as Button).disabled, "w36 unlocked and playable")
	check(has_label("108 / 108"), "journey total stars")
	check(find_node("ChapterSeal1") != null and find_node("ChapterSeal6") != null, "journey shows earned chapter seals")
	check(button_text("GalleryButton").find("36 / 36 RESTORED") != -1, "journey gallery entry shows full collection")
	press("GalleryButton")
	await frames(1)
	check(main._screen == "gallery" and has_label("36 / 36") and has_label("6 / 6"), "completed gallery totals")
	var tile36 = find_node("GalleryTile_w36")
	check(tile36 != null and tile36.done and tile36.stars == 3 and tile36.unlocked, "final gallery tile lit at three stars")
	check(find_node("GallerySeal6") != null and (find_node("GallerySeal6") as Node).earned, "final gallery seal earned")
	press("GalleryTile_w01")
	await frames(2)
	check(main._screen == "game" and str(main.state.level["id"]) == "w01" and main._modal_layer.get_child_count() == 0, "gallery tile opens a restored window and skips intro")
	press("BackButton")
	await frames(1)
	check(main._screen == "title", "game back to title")
	check(button_text("PrimaryButton") == "ENTER THE ATELIER", "completed title primary copy")
	press("PrimaryButton")
	await frames(1)
	check(main._screen == "journey", "completed primary opens journey")
	press("BackButton")
	await frames(1)

	# ── 10. Daily windows: streak, gap reset, result → title ─────────────
	for item in [["2026-12-22", 1], ["2026-12-23", 2], ["2026-12-25", 1]]:
		main.set_forced_date(str(item[0]))
		press("DailyButton")
		await frames(2)
		check(main._screen == "game" and main.state.mode == "daily", "daily starts %s" % item[0])
		check(str(main.state.level.get("id", "")) == "daily_%s" % item[0], "daily level id %s" % item[0])
		check(main.state.taps == 0 and main.state.hints == 0 and not main.state.solved, "daily fresh state %s" % item[0])
		check(has_label("DAILY WINDOW"), "daily top label %s" % item[0])
		await solve_by_clicks("daily %s" % item[0])
		check(main.state.solved, "daily solved %s" % item[0])
		check(find_node("ResultModal") != null, "daily result modal %s" % item[0])
		check(has_label("DAILY WINDOW RESTORED"), "daily result kicker %s" % item[0])
		check(button_text("NextWindowButton") == "BACK TO TITLE", "daily result copy %s" % item[0])
		check(main.state.daily_streak == int(item[1]), "daily streak %s == %d" % [item[0], int(item[1])])
		check(main.state.daily_done.has(str(item[0])) and int(main.state.daily_done[str(item[0])]) == 3, "daily best saved %s" % item[0])
		press("NextWindowButton")
		await frames(1)
		check(main._screen == "title", "daily next returns to title %s" % item[0])

	# ── 11. Settings reset-all two-tap arm + timeout + persistence ───────
	press("SettingsButton")
	await frames(1)
	press("SoundToggle")
	await frames(1)
	press("TextToggle")
	await frames(1)
	check(not main.state.sound_on and main.state.larger_text, "pre-reset preferences set")
	press("ResetAllButton")
	await frames(1)
	check(main._reset_armed and button_text("ResetAllButton") == "TAP AGAIN TO CONFIRM", "reset first tap arms")
	check(main.state.windows_done() == 36 and main.state.daily_streak >= 0 and not main.state.completed.is_empty(), "first tap keeps progress")
	main._process(3.1)
	await frames(1)
	check(not main._reset_armed and button_text("ResetAllButton") == "RESET ALL PROGRESS", "reset disarms after timeout")
	check(not main.state.completed.is_empty(), "timeout keeps progress")
	press("ResetAllButton")
	await frames(1)
	check(main._reset_armed, "reset arms again")
	press("ResetAllButton")
	await frames(1)
	check(not main._reset_armed, "reset second tap disarms")
	check(main.state.completed.is_empty() and main.state.daily_done.is_empty() and main.state.daily_streak == 0, "reset clears progress and daily")
	check(main.state.total_stars() == 0 and main.state.windows_done() == 0, "reset clears stars and windows")
	check(not main.state.sound_on and main.state.larger_text, "reset keeps preferences")
	check(button_text("SoundToggle") == "OFF" and button_text("TextToggle") == "ON", "settings UI reflects kept preferences")
	check(main._toast_label.text == "All progress reset. Settings kept.", "reset toast")
	var reloaded = State.new()
	reloaded.save_path = SAVE
	reloaded.load_game()
	check(reloaded.completed.is_empty() and reloaded.daily_streak == 0, "reset persisted")
	check(not reloaded.sound_on and reloaded.larger_text, "preferences persisted across reset")

	# Restore preferences on screen before leaving.
	press("SoundToggle")
	await frames(1)
	press("TextToggle")
	await frames(1)
	press("BackButton")
	await frames(1)
	check(main._screen == "title" and button_text("PrimaryButton") == "BEGIN THE LIGHT", "title back to fresh copy")

	# Cleanup.
	root.remove_child(main)
	main.free()
	await frames(2)
	if FileAccess.file_exists(SAVE):
		DirAccess.remove_absolute(SAVE)
	print("PLAYTHROUGH %s: %d checks, %d failures" % ["PASS" if failures == 0 else "FAIL", checks, failures])
	quit(0 if failures == 0 else 1)