extends Control
# Echoes: The Glass Atelier — prototype interface and screen flow.

const Data = preload("res://scripts/data.gd")
const State = preload("res://scripts/game_state.gd")
const Palette = preload("res://scripts/palette.gd")
const LightEngine = preload("res://scripts/engine.gd")
const BackdropScript = preload("res://scripts/backdrop.gd")
const TitleArtScript = preload("res://scripts/title_art.gd")
const BoardScript = preload("res://scripts/board.gd")
const SynthAudio = preload("res://scripts/synth_audio.gd")
const StarRowScript = preload("res://scripts/star_row.gd")
const RuleDiagramScript = preload("res://scripts/rule_diagram.gd")
const WindowTileScript = preload("res://scripts/window_tile.gd")
const SealBadgeScript = preload("res://scripts/seal_badge.gd")

const F_SERIF := preload("res://assets/fonts/NotoSerifDisplay-SemiBold.ttf")
const F_SERIF_REG := preload("res://assets/fonts/NotoSerifDisplay-Regular.ttf")
const F_BODY := preload("res://assets/fonts/Lato-Regular.ttf")
const F_BOLD := preload("res://assets/fonts/Lato-Bold.ttf")
const F_SEMI := preload("res://assets/fonts/Lato-Semibold.ttf")
const F_ITALIC := preload("res://assets/fonts/Lato-Italic.ttf")

var save_path_override := ""
var state
var audio: Node
var _screen := "title"
var _return_screen := "title"
var _backdrop: ColorRect
var _screen_layer: Control
var _modal_layer: Control
var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_left := 0.0
var _board
var _title_art
var _hud_lantern_row: HBoxContainer
var _hud_status: Label
var _hud_taps: Label
var _btn_hint: Button
var _btn_undo: Button
var _btn_reset: Button
var _result_shown := false
var _pending_intro_index := -1
var _reset_armed := false
var _reset_timer := 0.0
var _active_modal_panel: Panel

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	state = State.new()
	if save_path_override != "":
		state.save_path = save_path_override
	state.load_game()

	_backdrop = BackdropScript.new()
	_backdrop.name = "Backdrop"
	add_child(_backdrop)
	_full_rect(_backdrop)

	_screen_layer = Control.new()
	_screen_layer.name = "ScreenLayer"
	_screen_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_screen_layer)
	_full_rect(_screen_layer)

	_modal_layer = Control.new()
	_modal_layer.name = "ModalLayer"
	_modal_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_modal_layer)
	_full_rect(_modal_layer)

	_build_toast()
	audio = SynthAudio.new()
	audio.name = "Audio"
	add_child(audio)
	audio.set_enabled(state.sound_on)
	resized.connect(_on_resized)
	_show_title()

func _build_toast() -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.name = "Toast"
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.anchor_left = 0.5
	_toast_panel.anchor_right = 0.5
	_toast_panel.anchor_top = 1.0
	_toast_panel.anchor_bottom = 1.0
	_toast_panel.offset_left = -142
	_toast_panel.offset_right = 142
	_toast_panel.offset_top = -70
	_toast_panel.offset_bottom = -26
	_toast_panel.add_theme_stylebox_override("panel", _style(Color(0.05, 0.08, 0.17, 0.96), 16, Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.6), 1))
	_toast_label = _label("", 11, Palette.CREAM, F_BODY, HORIZONTAL_ALIGNMENT_CENTER)
	_toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_toast_panel.add_child(_toast_label)
	_toast_panel.visible = false
	add_child(_toast_panel)

func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0:
			_toast_panel.visible = false
	if _reset_armed:
		_reset_timer -= delta
		if _reset_timer <= 0.0:
			_reset_armed = false
			if _screen == "settings":
				var b: Button = _find_named(_screen_layer, "ResetAllButton")
				if b != null:
					b.text = "RESET ALL PROGRESS"

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_on_resized()

func _on_resized() -> void:
	if _active_modal_panel != null and is_instance_valid(_active_modal_panel):
		var blocker := _active_modal_panel.get_parent() as Control
		if blocker != null:
			_active_modal_panel.position = (blocker.size - _active_modal_panel.size) * 0.5

func _full_rect(c: Control) -> void:
	c.anchor_left = 0.0
	c.anchor_top = 0.0
	c.anchor_right = 1.0
	c.anchor_bottom = 1.0
	c.offset_left = 0.0
	c.offset_top = 0.0
	c.offset_right = 0.0
	c.offset_bottom = 0.0

func _fs(base: int) -> int:
	return int(round(float(base) * (1.15 if state.larger_text else 1.0)))

func _style(fill: Color, radius: int, border: Color = Color.TRANSPARENT, bw: int = 0, shadow: bool = false) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.corner_radius_top_left = radius
	s.corner_radius_top_right = radius
	s.corner_radius_bottom_left = radius
	s.corner_radius_bottom_right = radius
	s.border_color = border
	s.border_width_left = bw
	s.border_width_right = bw
	s.border_width_top = bw
	s.border_width_bottom = bw
	s.anti_aliasing = true
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.35)
		s.shadow_size = 8
		s.shadow_offset = Vector2(0, 4)
	return s

func _label(text: String, base_size: int, color: Color, font: Font = null, align: int = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font if font != null else F_BODY)
	l.add_theme_font_size_override("font_size", _fs(base_size))
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _wrap_label(text: String, base_size: int, color: Color, font: Font = null, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := _label(text, base_size, color, font, align)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

func _button(text: String, node_name: String, primary: bool = false, height: int = 46, font_size: int = 14) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.custom_minimum_size = Vector2(0, height)
	b.add_theme_font_override("font", F_BOLD)
	b.add_theme_font_size_override("font_size", _fs(font_size))
	b.add_theme_color_override("font_color", Color("#1A1424") if primary else Palette.CREAM)
	b.add_theme_color_override("font_hover_color", Color("#1A1424") if primary else Color("#FFF9EC"))
	b.add_theme_color_override("font_pressed_color", Color("#110D18") if primary else Palette.GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.48, 0.58, 0.75))
	if primary:
		b.add_theme_stylebox_override("normal", _button_style(Color("#E8C27A"), Color("#FFE7B0"), 1.5, true))
		b.add_theme_stylebox_override("hover", _button_style(Color("#F5D799"), Color("#FFF1C9"), 1.5, true))
		b.add_theme_stylebox_override("pressed", _button_style(Color("#C9A25B"), Color("#E8CDA0"), 1.5, false))
		b.add_theme_stylebox_override("disabled", _button_style(Color(0.28, 0.29, 0.35, 0.7), Color(0.5, 0.5, 0.55, 0.35), 1, false))
	else:
		b.add_theme_stylebox_override("normal", _button_style(Color(0.08, 0.13, 0.27, 0.88), Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.55), 1.2, false))
		b.add_theme_stylebox_override("hover", _button_style(Color(0.13, 0.20, 0.40, 0.97), Color(Palette.BRASS_LIGHT.r, Palette.BRASS_LIGHT.g, Palette.BRASS_LIGHT.b, 0.9), 1.3, false))
		b.add_theme_stylebox_override("pressed", _button_style(Color(0.06, 0.10, 0.22, 0.98), Palette.GOLD, 1.3, false))
		b.add_theme_stylebox_override("disabled", _button_style(Color(0.06, 0.09, 0.18, 0.55), Color(0.36, 0.40, 0.55, 0.35), 1, false))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	return b

func _button_style(fill: Color, border: Color, bw: float, shadow: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.corner_radius_top_left = 14
	s.corner_radius_top_right = 14
	s.corner_radius_bottom_left = 14
	s.corner_radius_bottom_right = 14
	s.border_color = border
	s.border_width_left = int(ceil(bw))
	s.border_width_right = int(ceil(bw))
	s.border_width_top = int(ceil(bw))
	s.border_width_bottom = int(ceil(bw))
	s.anti_aliasing = true
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if shadow:
		s.shadow_color = Color(0, 0, 0, 0.34)
		s.shadow_size = 7
		s.shadow_offset = Vector2(0, 4)
	return s

func _hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

func _vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

func _margin(l: int, t: int, r: int, b: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", l)
	m.add_theme_constant_override("margin_top", t)
	m.add_theme_constant_override("margin_right", r)
	m.add_theme_constant_override("margin_bottom", b)
	return m

func _page_margin(l: int, t: int, r: int, b: int, max_width: float = 400.0) -> MarginContainer:
	# On wide iPad canvases keep a comfortable centered content column.
	var w := size.x if size.x > 0.0 else 360.0
	var extra := maxf(0.0, (w - max_width) * 0.5)
	return _margin(int(round(float(l) + extra)), t, int(round(float(r) + extra)), b)

func _clear_screen() -> void:
	_hide_toast()
	for c in _screen_layer.get_children():
		_screen_layer.remove_child(c)
		c.queue_free()
	_board = null
	_title_art = null
	_hud_lantern_row = null
	_hud_status = null
	_hud_taps = null
	_btn_hint = null
	_btn_undo = null
	_btn_reset = null

func _clear_modal() -> void:
	for c in _modal_layer.get_children():
		_modal_layer.remove_child(c)
		c.queue_free()
	_active_modal_panel = null

func _hide_toast() -> void:
	_toast_left = 0.0
	if _toast_panel != null:
		_toast_panel.visible = false

func _toast(msg: String, hold: float = 2.4) -> void:
	_toast_label.text = msg
	var line_count: int = maxi(1, int(ceil(float(msg.length()) / 48.0)))
	_toast_panel.offset_top = -26.0 - (24.0 + 14.0 * float(line_count))
	_toast_panel.offset_bottom = -26.0
	_toast_panel.visible = true
	_toast_left = hold

func _find_named(node: Node, target: String) -> Node:
	if node == null:
		return null
	if node.name == target:
		return node
	for c in node.get_children():
		var f: Node = _find_named(c, target)
		if f != null:
			return f
	return null

func set_forced_date(d: String) -> void:
	state.forced_date = d
	if _screen == "game" and state.mode == "daily":
		_start_daily()

# ── Title ────────────────────────────────────────────────────────────────

func _show_title() -> void:
	_clear_screen()
	_clear_modal()
	_screen = "title"
	_backdrop.set_chapter(0)
	_backdrop.set_accessibility(state.high_contrast, state.reduce_motion)
	var root := Control.new()
	root.name = "TitleScreen"
	_screen_layer.add_child(root)
	_full_rect(root)
	var margin := _page_margin(30, 20, 30, 18, 400.0)
	root.add_child(margin)
	_full_rect(margin)
	var v := _vbox(9)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(v)

	var brand := _label("E C H O E S", 10, Palette.BRASS_LIGHT, F_SEMI)
	v.add_child(brand)
	var art_center := CenterContainer.new()
	_title_art = TitleArtScript.new()
	_title_art.name = "TitleArt"
	_title_art.custom_minimum_size = Vector2(226, 226)
	_title_art.reduce_motion = state.reduce_motion
	art_center.add_child(_title_art)
	v.add_child(art_center)
	var title := _label("The Glass Atelier", 29, Palette.CREAM, F_SERIF)
	v.add_child(title)
	var tag := _label("Bend the light. Wake the glass.", 12, Palette.MUTED, F_ITALIC)
	v.add_child(tag)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 6)
	v.add_child(spacer)

	var next_idx: int = state.next_unlocked_index()
	var primary_text := "BEGIN THE LIGHT"
	if state.windows_done() >= Data.LEVELS.size():
		primary_text = "ENTER THE ATELIER"
	elif state.windows_done() > 0:
		primary_text = "CONTINUE · WINDOW %02d" % (next_idx + 1)
	var primary := _button(primary_text, "PrimaryButton", true, 52, 15)
	primary.pressed.connect(_on_title_primary)
	v.add_child(primary)

	var row1 := _hbox(10)
	var journey := _button("JOURNEY", "JourneyButton", false, 46, 13)
	journey.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	journey.pressed.connect(_show_journey)
	row1.add_child(journey)
	var daily := _button("DAILY WINDOW", "DailyButton", false, 46, 13)
	daily.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	daily.pressed.connect(_start_daily)
	row1.add_child(daily)
	v.add_child(row1)

	var row2 := _hbox(10)
	var howto := _button("HOW TO PLAY", "HowToButton", false, 42, 12)
	howto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	howto.pressed.connect(_show_howto.bind("title"))
	row2.add_child(howto)
	var settings := _button("SETTINGS", "SettingsButton", false, 42, 12)
	settings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	settings.pressed.connect(_show_settings)
	row2.add_child(settings)
	v.add_child(row2)

	var footer := _label("%d windows  ·  no timer  ·  fully offline" % Data.LEVELS.size(), 10, Palette.DIM, F_BODY)
	v.add_child(footer)

func _on_title_primary() -> void:
	if state.windows_done() >= Data.LEVELS.size():
		_show_journey()
	else:
		_open_window(state.next_unlocked_index())

# ── Chapter intro & level entry ──────────────────────────────────────────

func _open_window(index: int) -> void:
	if index < 0 or index >= Data.LEVELS.size():
		return
	if not state.is_level_unlocked(index):
		_toast("Restore the previous window first.")
		audio.play("deny")
		return
	if Data.is_chapter_start(index) and not state.completed.has(str(Data.LEVELS[index]["id"])):
		_show_chapter_intro(index)
	else:
		_start_level(index)

func _show_chapter_intro(index: int) -> void:
	_pending_intro_index = index
	_clear_modal()
	var ch: Dictionary = Data.chapter_of(index)
	var blocker := ColorRect.new()
	blocker.name = "ChapterIntroModal"
	blocker.color = Color(0.015, 0.025, 0.06, 0.78)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(blocker)
	_full_rect(blocker)
	var panel := Panel.new()
	panel.name = "ChapterPanel"
	panel.size = Vector2(304, 408)
	panel.position = (blocker.size - panel.size) * 0.5
	if blocker.size.x <= 0 or blocker.size.y <= 0:
		panel.position = Vector2((size.x - 304) * 0.5, (size.y - 408) * 0.5)
	panel.add_theme_stylebox_override("panel", _style(Color("#0B1330"), 20, Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.75), 2, true))
	blocker.add_child(panel)
	_active_modal_panel = panel

	var art := TitleArtScript.new()
	art.name = "ChapterArt"
	art.position = Vector2(92, 18)
	art.size = Vector2(120, 120)
	art.reduce_motion = state.reduce_motion
	panel.add_child(art)
	var lab := _label("C H A P T E R  %s" % str(ch["numeral"]), 10, Palette.BRASS_LIGHT, F_SEMI)
	lab.position = Vector2(20, 144)
	lab.size = Vector2(264, 18)
	panel.add_child(lab)
	var title := _label(str(ch["title"]), 25, Palette.CREAM, F_SERIF)
	title.position = Vector2(20, 166)
	title.size = Vector2(264, 34)
	panel.add_child(title)
	var tag := _label(str(ch["tagline"]), 12, Palette.MUTED, F_ITALIC)
	tag.position = Vector2(20, 204)
	tag.size = Vector2(264, 22)
	panel.add_child(tag)
	var quote := _wrap_label("“%s”" % str(ch["quote"]), 11, Color("#C9D3F0"), F_ITALIC, HORIZONTAL_ALIGNMENT_CENTER)
	quote.position = Vector2(26, 238)
	quote.size = Vector2(252, 78)
	panel.add_child(quote)
	var enter := _button("ENTER THE WINDOW", "EnterChapterButton", true, 46, 13)
	enter.position = Vector2(32, 338)
	enter.size = Vector2(240, 46)
	enter.pressed.connect(_on_chapter_enter)
	panel.add_child(enter)

func _on_chapter_enter() -> void:
	var idx := _pending_intro_index
	_clear_modal()
	_start_level(idx)

func _start_level(index: int) -> void:
	_clear_modal()
	_result_shown = false
	_pending_intro_index = -1
	_screen = "game"
	state.start_level(Data.LEVELS[index], "campaign", index)
	_build_game_screen()

func _start_daily() -> void:
	_clear_modal()
	_result_shown = false
	_pending_intro_index = -1
	_screen = "game"
	var lv: Dictionary = state.today_daily_level()
	state.start_level(lv, "daily", 0)
	_build_game_screen()

# ── Game screen ──────────────────────────────────────────────────────────

func _build_game_screen() -> void:
	_clear_screen()
	_screen = "game"
	_result_shown = false
	var chapter_idx := 2 if state.mode == "daily" else int(state.level.get("chapter", 0))
	_backdrop.set_chapter(chapter_idx)
	_backdrop.set_accessibility(state.high_contrast, state.reduce_motion)

	var root := Control.new()
	root.name = "GameScreen"
	_screen_layer.add_child(root)
	_full_rect(root)
	var margin := _page_margin(14, 10, 14, 10, 352.0)
	root.add_child(margin)
	_full_rect(margin)
	var v := _vbox(7)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(v)

	# Top bar.
	var topbar := _hbox(8)
	topbar.custom_minimum_size = Vector2(0, 34)
	var back := _button("<", "BackButton", false, 34, 16)
	back.custom_minimum_size = Vector2(40, 34)
	back.pressed.connect(_show_title)
	topbar.add_child(back)
	var top_label: Label
	var ch: Dictionary = Data.chapter_of(state.level_index) if state.mode == "campaign" else {}
	if state.mode == "daily":
		var dk: String = state.today_key()
		top_label = _label("DAILY WINDOW  ·  %s" % _pretty_date(dk), 10, Palette.BRASS_LIGHT, F_SEMI)
	else:
		top_label = _label("CHAPTER %s  ·  %s" % [str(ch["numeral"]), str(ch["title"]).to_upper()], 10, Palette.BRASS_LIGHT, F_SEMI)
	top_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topbar.add_child(top_label)
	var help := _button("?", "GameHelpButton", false, 34, 15)
	help.custom_minimum_size = Vector2(40, 34)
	help.pressed.connect(_show_howto.bind("game"))
	topbar.add_child(help)
	v.add_child(topbar)

	# Window number and name.
	var num_text := "FRESH EACH DAY"
	if state.mode == "daily":
		var today_best: int = int(state.daily_done.get(state.today_key(), 0))
		if state.daily_streak > 0:
			num_text = "STREAK %d DAY%s  ·  BEST %d STAR%s" % [state.daily_streak, "" if state.daily_streak == 1 else "S", today_best, "" if today_best == 1 else "S"]
	else:
		num_text = "WINDOW %02d OF %d" % [state.level_index + 1, Data.LEVELS.size()]
	var wnum := _label(num_text, 9, Palette.BRASS, F_SEMI)
	v.add_child(wnum)
	var wtitle := _label(str(state.level.get("title", "Window")), 22, Palette.CREAM, F_SERIF)
	v.add_child(wtitle)

	# Board.
	var board_center := CenterContainer.new()
	_board = BoardScript.new()
	_board.name = "Board"
	_board.custom_minimum_size = Vector2(320, 320)
	_board.hc = state.high_contrast
	_board.reduce_motion = state.reduce_motion
	_board.setup(state.level, state.rots)
	_board.cell_tapped.connect(_on_cell_tapped)
	board_center.add_child(_board)
	v.add_child(board_center)

	# HUD card.
	var hud := PanelContainer.new()
	hud.name = "HudPanel"
	hud.custom_minimum_size = Vector2(0, 48)
	hud.add_theme_stylebox_override("panel", _style(Color(0.05, 0.08, 0.18, 0.86), 14, Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.35), 1))
	v.add_child(hud)
	var hud_margin := _margin(12, 7, 12, 7)
	hud.add_child(hud_margin)
	var hud_row := _hbox(8)
	hud_margin.add_child(hud_row)
	_hud_lantern_row = _hbox(5)
	_hud_lantern_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hud_row.add_child(_hud_lantern_row)
	_hud_status = _label("", 11, Palette.CREAM, F_SEMI, HORIZONTAL_ALIGNMENT_LEFT)
	_hud_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hud_row.add_child(_hud_status)
	_hud_taps = _label("", 10, Palette.BRASS_LIGHT, F_SEMI, HORIZONTAL_ALIGNMENT_RIGHT)
	hud_row.add_child(_hud_taps)

	# Controls.
	var controls := _hbox(8)
	_btn_hint = _button("HINT", "HintButton", true, 44, 13)
	_btn_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_hint.pressed.connect(_on_hint_pressed)
	controls.add_child(_btn_hint)
	_btn_undo = _button("UNDO", "UndoButton", false, 44, 13)
	_btn_undo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_undo.pressed.connect(_on_undo_pressed)
	controls.add_child(_btn_undo)
	_btn_reset = _button("RESET", "ResetButton", false, 44, 13)
	_btn_reset.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_reset.pressed.connect(_on_reset_pressed)
	controls.add_child(_btn_reset)
	v.add_child(controls)

	var quote := _wrap_label("“%s”" % str(state.level.get("quote", "")), 10, Palette.MUTED, F_ITALIC, HORIZONTAL_ALIGNMENT_CENTER)
	quote.custom_minimum_size = Vector2(0, 28)
	v.add_child(quote)

	_update_hud()

func _pretty_date(dk: String) -> String:
	var p := dk.split("-")
	if p.size() != 3:
		return dk
	var months := ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
	var mi := clampi(int(p[1]) - 1, 0, 11)
	return "%d %s %s" % [int(p[2]), months[mi], p[0]]

func _update_hud() -> void:
	if _board == null or _hud_lantern_row == null:
		return
	var sim: Dictionary = _board.sim
	var lanterns: Array = sim.get("lanterns", [])
	var lit: Array = sim.get("lit", [])
	var lit_count := 0
	for c in _hud_lantern_row.get_children():
		_hud_lantern_row.remove_child(c)
		c.queue_free()
	for i in range(lanterns.size()):
		var is_lit := i < lit.size() and bool(lit[i])
		if is_lit:
			lit_count += 1
		var col := Palette.mask_color(int(lanterns[i].get("color", 7)))
		var dot := Panel.new()
		dot.custom_minimum_size = Vector2(12, 12)
		dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_lit:
			dot.add_theme_stylebox_override("panel", _style(col.lightened(0.18), 7, Color("#FFF7E6"), 1))
		else:
			dot.add_theme_stylebox_override("panel", _style(Color(col.r * 0.25, col.g * 0.25, col.b * 0.25, 0.9), 7, Color(col.r, col.g, col.b, 0.85), 1))
		_hud_lantern_row.add_child(dot)
	if lit_count >= lanterns.size():
		_hud_status.text = "Every lantern awake"
	else:
		_hud_status.text = "%d of %d lanterns awake" % [lit_count, lanterns.size()]
	var par: int = int(state.level.get("par", 1))
	_hud_taps.text = "TAPS %d  ·  PAR %d" % [state.taps, par]
	if state.hints > 0:
		_hud_taps.text += "  ·  HINTS %d" % state.hints
	if _btn_hint != null:
		_btn_hint.disabled = state.solved
	if _btn_undo != null:
		_btn_undo.disabled = state.undo_stack.is_empty()
	if _btn_reset != null:
		_btn_reset.disabled = state.solved

func _on_cell_tapped(x: int, y: int) -> void:
	if _screen != "game" or _modal_layer.get_child_count() > 0:
		return
	if state.solved:
		return
	var pieces: Dictionary = LightEngine.piece_map(state.level)
	var k: String = LightEngine.cell_key(x, y)
	if not pieces.has(k):
		return
	var ptype := str(pieces[k].get("type", ""))
	if not state.can_rotate(x, y):
		if ptype in ["wall", "filter", "lantern"]:
			audio.play("deny", 1.0, -14.0)
		return
	state.rotate(x, y)
	_board.clear_hint()
	_board.refresh(state.rots)
	_board.pulse_cell(x, y)
	if ptype == "prism":
		audio.play("prism", 1.0, -6.0)
	else:
		audio.play("rotate", 0.96 + 0.05 * float((x + y) % 3), -6.0)
	_update_hud()
	if state.solved:
		audio.play("lantern", 1.0, -4.0)
		call_deferred("_handle_solved")

func _on_hint_pressed() -> void:
	if _screen != "game" or state.solved:
		return
	var h: Dictionary = state.hint()
	if h.is_empty():
		_toast("Every piece is already in place.")
		return
	var hx := int(h["x"])
	var hy := int(h["y"])
	_board.refresh(state.rots)
	_board.show_hint(hx, hy)
	_board.pulse_cell(hx, hy)
	var hint_text: String = str(state.level.get("hint", ""))
	if hint_text != "":
		_toast("Hint: " + hint_text, 4.0)
	audio.play("hint", 1.0, -6.0)
	_update_hud()
	if state.solved:
		audio.play("lantern", 1.0, -4.0)
		call_deferred("_handle_solved")

func _on_undo_pressed() -> void:
	if _screen != "game":
		return
	if state.undo():
		_board.clear_hint()
		_board.refresh(state.rots)
		audio.play("click", 1.0, -8.0)
		_update_hud()
	else:
		audio.play("deny", 1.0, -12.0)

func _on_reset_pressed() -> void:
	if _screen != "game" or state.solved:
		return
	state.reset_board()
	_board.clear_hint()
	_board.refresh(state.rots)
	audio.play("click", 0.9, -8.0)
	_update_hud()
	_toast("Window reset. Hints kept.")

func _handle_solved() -> void:
	if _result_shown or _screen != "game" or not state.solved:
		return
	_result_shown = true
	state.record_solved()
	audio.play("solve", 1.0, -4.0)
	_update_hud()
	_show_result_modal()

# ── Result modal ─────────────────────────────────────────────────────────

func _show_result_modal() -> void:
	_hide_toast()
	_clear_modal()
	var blocker := ColorRect.new()
	blocker.name = "ResultModal"
	blocker.color = Color(0.012, 0.02, 0.055, 0.68)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_layer.add_child(blocker)
	_full_rect(blocker)
	var panel := Panel.new()
	panel.name = "ResultPanel"
	panel.size = Vector2(306, 410)
	panel.position = (blocker.size - panel.size) * 0.5
	panel.add_theme_stylebox_override("panel", _style(Color("#0B1430"), 20, Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, 0.72), 2, true))
	blocker.add_child(panel)
	_active_modal_panel = panel

	var art := TitleArtScript.new()
	art.name = "ResultArt"
	art.position = Vector2(95, 10)
	art.size = Vector2(116, 116)
	art.reduce_motion = state.reduce_motion
	art.pulse = 0.7
	panel.add_child(art)
	var kicker := _label("DAILY WINDOW RESTORED" if state.mode == "daily" else "WINDOW RESTORED", 10, Palette.BRASS_LIGHT, F_SEMI)
	kicker.position = Vector2(20, 128)
	kicker.size = Vector2(266, 16)
	panel.add_child(kicker)
	var title_text := str(state.level.get("title", "")) if state.mode == "campaign" else "Today's Window"
	var title := _label(title_text, 21, Palette.CREAM, F_SERIF)
	title.position = Vector2(18, 148)
	title.size = Vector2(270, 30)
	panel.add_child(title)

	var stars_row := StarRowScript.new()
	stars_row.name = "ResultStars"
	stars_row.star_size = 17.0
	stars_row.gap = 16.0
	stars_row.position = Vector2(63, 186)
	stars_row.size = Vector2(180, 38)
	panel.add_child(stars_row)
	stars_row.set_stars(state.stars(), true)

	var par: int = int(state.level.get("par", 1))
	var stats := _label("TAPS %d  ·  HINTS %d  ·  PAR %d" % [state.taps, state.hints, par], 10, Palette.MUTED, F_SEMI)
	stats.position = Vector2(18, 232)
	stats.size = Vector2(270, 18)
	panel.add_child(stats)
	var st: int = state.stars()
	var msg := "Three stars. Not a ray wasted." if st == 3 else "The glass remembers your hand."
	if state.mode == "daily":
		msg = "Come back tomorrow for a new window."
	elif st == 3:
		var ch_i: int = int(state.level.get("chapter", 0))
		var ch_indices: Array = Data.chapter_level_indices(ch_i)
		if not ch_indices.is_empty() and state.level_index == int(ch_indices[-1]) and state.flawless_chapter(ch_i):
			msg = "Three stars — flawless chapter seal earned."
	var sub := _wrap_label(msg, 11, Color("#D4DCF4"), F_ITALIC, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(26, 256)
	sub.size = Vector2(254, 44)
	panel.add_child(sub)

	var next_text := "NEXT WINDOW"
	if state.mode == "daily":
		next_text = "BACK TO TITLE"
	elif state.level_index >= Data.LEVELS.size() - 1:
		next_text = "SEE THE ATELIER"
	var next_btn := _button(next_text, "NextWindowButton", true, 46, 13)
	next_btn.position = Vector2(28, 310)
	next_btn.size = Vector2(250, 46)
	next_btn.pressed.connect(_on_result_next)
	panel.add_child(next_btn)
	var replay := _button("REPLAY", "ReplayButton", false, 38, 12)
	replay.position = Vector2(78, 362)
	replay.size = Vector2(150, 34)
	replay.pressed.connect(_on_result_replay)
	panel.add_child(replay)
	audio.play("star", 1.0, -8.0)

func _on_result_next() -> void:
	_clear_modal()
	if state.mode == "daily":
		_show_title()
		return
	if state.level_index >= Data.LEVELS.size() - 1:
		_show_ending()
		return
	var next_idx: int = state.level_index + 1
	if Data.is_chapter_start(next_idx):
		_show_chapter_intro(next_idx)
	else:
		_start_level(next_idx)

func _on_result_replay() -> void:
	_clear_modal()
	if state.mode == "daily":
		_start_daily()
	else:
		_start_level(state.level_index)

# ── Ending ───────────────────────────────────────────────────────────────

func _show_ending() -> void:
	_clear_modal()
	_clear_screen()
	_screen = "ending"
	state.ending_seen = true
	state.save_game()
	_backdrop.set_chapter(2)
	audio.play("ending", 1.0, -4.0)
	var root := Control.new()
	root.name = "EndingScreen"
	_screen_layer.add_child(root)
	_full_rect(root)
	var margin := _page_margin(30, 26, 30, 24, 400.0)
	root.add_child(margin)
	_full_rect(margin)
	var v := _vbox(10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	margin.add_child(v)

	v.add_child(_label("E C H O E S", 10, Palette.BRASS_LIGHT, F_SEMI))
	var art_center := CenterContainer.new()
	var art := TitleArtScript.new()
	art.name = "EndingArt"
	art.custom_minimum_size = Vector2(246, 246)
	art.reduce_motion = state.reduce_motion
	art_center.add_child(art)
	v.add_child(art_center)
	v.add_child(_label("The atelier is awake.", 27, Palette.CREAM, F_SERIF))
	v.add_child(_label("%d windows. Every colour home." % Data.LEVELS.size(), 12, Palette.MUTED, F_ITALIC))
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", _style(Color(0.06, 0.10, 0.22, 0.84), 16, Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.42), 1))
	v.add_child(card)
	var card_m := _margin(14, 12, 14, 12)
	card.add_child(card_m)
	var stats_row := _hbox(6)
	card_m.add_child(stats_row)
	stats_row.add_child(_stat_block("WINDOWS", "%d / %d" % [state.windows_done(), Data.LEVELS.size()]))
	stats_row.add_child(_stat_block("STARS", "%d / %d" % [state.total_stars(), Data.LEVELS.size() * 3]))
	stats_row.add_child(_stat_block("DAILY STREAK", "%d" % state.daily_streak))
	var seal_row := _hbox(7)
	seal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	for ci in range(Data.CHAPTERS.size()):
		var badge := SealBadgeScript.new()
		badge.name = "EndingSeal%d" % (ci + 1)
		badge.seal_size = 28.0
		badge.custom_minimum_size = Vector2(28, 28)
		badge.set_earned(state.flawless_chapter(ci), Data.CHAPTERS[ci].get("color", Palette.GOLD))
		seal_row.add_child(badge)
	v.add_child(seal_row)
	var seal_lbl := "Every chapter flawless — all six seals earned." if state.flawless_seals() >= Data.CHAPTERS.size() else "%d of %d flawless chapter seals" % [state.flawless_seals(), Data.CHAPTERS.size()]
	v.add_child(_label(seal_lbl, 10, Palette.GOLD if state.flawless_seals() >= Data.CHAPTERS.size() else Palette.MUTED, F_SEMI))
	var row := _hbox(8)
	var jb := _button("JOURNEY", "EndingJourneyButton", false, 42, 12)
	jb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jb.pressed.connect(_show_journey)
	row.add_child(jb)
	var gb := _button("GALLERY", "EndingGalleryButton", false, 42, 12)
	gb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gb.pressed.connect(_show_gallery)
	row.add_child(gb)
	var tb := _button("TITLE", "EndingTitleButton", true, 42, 12)
	tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tb.pressed.connect(_show_title)
	row.add_child(tb)
	v.add_child(row)
	v.add_child(_label("Thank you for keeping the light.", 10, Palette.DIM, F_ITALIC))

func _stat_block(caption: String, value: String) -> VBoxContainer:
	var v := _vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(_label(value, 16, Palette.CREAM, F_SERIF))
	v.add_child(_label(caption, 8, Palette.BRASS_LIGHT, F_SEMI))
	return v

# ── Journey ──────────────────────────────────────────────────────────────

func _show_journey() -> void:
	_clear_screen()
	_clear_modal()
	_screen = "journey"
	_backdrop.set_chapter(0)
	var root := Control.new()
	root.name = "JourneyScreen"
	_screen_layer.add_child(root)
	_full_rect(root)
	var margin := _page_margin(16, 12, 16, 12, 400.0)
	root.add_child(margin)
	_full_rect(margin)
	var v := _vbox(8)
	margin.add_child(v)

	var top := _hbox(8)
	top.custom_minimum_size = Vector2(0, 38)
	var back := _button("<", "BackButton", false, 36, 16)
	back.custom_minimum_size = Vector2(40, 36)
	back.pressed.connect(_show_title)
	top.add_child(back)
	var title_wrap := _vbox(0)
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t1 := _label("THE JOURNEY", 20, Palette.CREAM, F_SERIF, HORIZONTAL_ALIGNMENT_LEFT)
	title_wrap.add_child(t1)
	var t2 := _label("Restore every window in the old atelier.", 10, Palette.MUTED, F_BODY, HORIZONTAL_ALIGNMENT_LEFT)
	title_wrap.add_child(t2)
	top.add_child(title_wrap)
	var stars_lbl := _label("%d / %d" % [state.total_stars(), Data.LEVELS.size() * 3], 12, Palette.GOLD, F_SEMI, HORIZONTAL_ALIGNMENT_RIGHT)
	stars_lbl.custom_minimum_size = Vector2(66, 0)
	top.add_child(stars_lbl)
	v.add_child(top)

	var gallery_btn := _button("ATELIER GALLERY  ·  %d / %d RESTORED" % [state.windows_done(), Data.LEVELS.size()], "GalleryButton", false, 38, 11)
	gallery_btn.pressed.connect(_show_gallery)
	v.add_child(gallery_btn)

	var scroll := ScrollContainer.new()
	scroll.name = "JourneyScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := _vbox(12)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	for ci in range(Data.CHAPTERS.size()):
		var ch: Dictionary = Data.CHAPTERS[ci]
		var prog: Dictionary = state.chapter_progress(ci)
		var level_indices: Array = Data.chapter_level_indices(ci)
		if level_indices.is_empty():
			continue
		var first_idx: int = int(level_indices[0])
		var unlocked: bool = ci == 0 or state.is_level_unlocked(first_idx)
		var card := PanelContainer.new()
		card.name = "ChapterCard%d" % (ci + 1)
		var accent: Color = ch.get("color", Palette.BRASS)
		card.add_theme_stylebox_override("panel", _style(Color(0.055, 0.09, 0.20, 0.88 if unlocked else 0.55), 16, Color(accent.r, accent.g, accent.b, 0.45 if unlocked else 0.18), 1))
		if not unlocked:
			card.modulate = Color(1, 1, 1, 0.62)
		list.add_child(card)
		var cm := _margin(12, 11, 12, 12)
		card.add_child(cm)
		var cv := _vbox(8)
		cm.add_child(cv)
		var head := _hbox(8)
		cv.add_child(head)
		var hv := _vbox(1)
		hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hv.add_child(_label("CHAPTER %s" % str(ch["numeral"]), 9, accent, F_SEMI, HORIZONTAL_ALIGNMENT_LEFT))
		hv.add_child(_label(str(ch["title"]), 17, Palette.CREAM, F_SERIF, HORIZONTAL_ALIGNMENT_LEFT))
		hv.add_child(_label(str(ch["tagline"]), 10, Palette.MUTED, F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
		head.add_child(hv)
		if state.flawless_chapter(ci):
			var seal := SealBadgeScript.new()
			seal.name = "ChapterSeal%d" % (ci + 1)
			seal.seal_size = 30.0
			seal.custom_minimum_size = Vector2(30, 30)
			seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			seal.set_earned(true, accent)
			head.add_child(seal)
		var pv := _vbox(1)
		pv.add_child(_label("%d / %d" % [int(prog["done"]), int(prog["total"])], 11, Palette.CREAM, F_SEMI, HORIZONTAL_ALIGNMENT_RIGHT))
		pv.add_child(_label("%d stars" % int(prog["stars"]), 9, Palette.BRASS_LIGHT, F_SEMI, HORIZONTAL_ALIGNMENT_RIGHT))
		head.add_child(pv)
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_child(grid)
		for idx in level_indices:
			var li: int = int(idx)
			var lv: Dictionary = Data.LEVELS[li]
			var is_unlocked: bool = state.is_level_unlocked(li)
			var done: bool = state.completed.has(str(lv["id"]))
			var lbl := "%02d  %s" % [li + 1, str(lv["title"])]
			var wb := _button(lbl, "Window_%s" % str(lv["id"]), false, 46, 11)
			wb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			wb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			wb.clip_text = true
			wb.disabled = not is_unlocked
			if done:
				wb.add_theme_stylebox_override("normal", _button_style(Color(0.16, 0.22, 0.30, 0.95), Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, 0.85), 1.2, false))
				wb.add_theme_color_override("font_color", Palette.GOLD)
			wb.pressed.connect(_open_window.bind(li))
			grid.add_child(wb)
		if not unlocked:
			cv.add_child(_label("Complete the previous chapter to open these windows.", 9, Palette.DIM, F_ITALIC, HORIZONTAL_ALIGNMENT_LEFT))
		elif prog["done"] == prog["total"]:
			var perfect: bool = int(prog["stars"]) >= int(prog["total"]) * 3
			if perfect:
				cv.add_child(_label("Chapter restored with every star.", 9, Palette.GOLD, F_ITALIC, HORIZONTAL_ALIGNMENT_LEFT))
			else:
				var flawless_n: int = state.chapter_three_star_count(ci)
				cv.add_child(_label("Chapter restored. %d of %d windows at three stars." % [flawless_n, int(prog["total"])], 9, Palette.MUTED, F_ITALIC, HORIZONTAL_ALIGNMENT_LEFT))
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(0, 2)
		list.add_child(pad)

# ── Atelier Gallery ──────────────────────────────────────────────────────

func _show_gallery() -> void:
	_clear_screen()
	_clear_modal()
	_screen = "gallery"
	_backdrop.set_chapter(5)
	_backdrop.set_accessibility(state.high_contrast, state.reduce_motion)
	var root := Control.new()
	root.name = "GalleryScreen"
	_screen_layer.add_child(root)
	_full_rect(root)
	var margin := _page_margin(16, 12, 16, 12, 400.0)
	root.add_child(margin)
	_full_rect(margin)
	var v := _vbox(8)
	margin.add_child(v)

	var top := _hbox(8)
	top.custom_minimum_size = Vector2(0, 38)
	var back := _button("<", "BackButton", false, 36, 16)
	back.custom_minimum_size = Vector2(40, 36)
	back.pressed.connect(_show_journey)
	top.add_child(back)
	var title_wrap := _vbox(0)
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_wrap.add_child(_label("THE ATELIER GALLERY", 20, Palette.CREAM, F_SERIF, HORIZONTAL_ALIGNMENT_LEFT))
	title_wrap.add_child(_label("Every restored window returns a pane of light.", 10, Palette.MUTED, F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
	top.add_child(title_wrap)
	var count_lbl := _label("%d / %d" % [state.windows_done(), Data.LEVELS.size()], 12, Palette.GOLD, F_SEMI, HORIZONTAL_ALIGNMENT_RIGHT)
	count_lbl.name = "GalleryCount"
	count_lbl.custom_minimum_size = Vector2(56, 0)
	top.add_child(count_lbl)
	v.add_child(top)

	var summary := PanelContainer.new()
	summary.add_theme_stylebox_override("panel", _style(Color(0.06, 0.09, 0.21, 0.82), 14, Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.35), 1))
	v.add_child(summary)
	var sm := _margin(10, 8, 10, 8)
	summary.add_child(sm)
	var sh := _hbox(4)
	sm.add_child(sh)
	sh.add_child(_stat_block("RESTORED", "%d / %d" % [state.windows_done(), Data.LEVELS.size()]))
	sh.add_child(_stat_block("FLAWLESS", "%d / %d" % [state.flawless_windows(), Data.LEVELS.size()]))
	sh.add_child(_stat_block("SEALS", "%d / %d" % [state.flawless_seals(), Data.CHAPTERS.size()]))

	var scroll := ScrollContainer.new()
	scroll.name = "GalleryScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := _vbox(12)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	for ci in range(Data.CHAPTERS.size()):
		var ch: Dictionary = Data.CHAPTERS[ci]
		var accent: Color = ch.get("color", Palette.BRASS)
		var prog: Dictionary = state.chapter_progress(ci)
		var level_indices: Array = Data.chapter_level_indices(ci)
		if level_indices.is_empty():
			continue
		var first_idx: int = int(level_indices[0])
		var unlocked: bool = ci == 0 or state.is_level_unlocked(first_idx)
		var head_card := PanelContainer.new()
		head_card.name = "GalleryChapterHead%d" % (ci + 1)
		head_card.add_theme_stylebox_override("panel", _style(Color(0.055, 0.085, 0.19, 0.88 if unlocked else 0.50), 14, Color(accent.r, accent.g, accent.b, 0.42 if unlocked else 0.16), 1))
		list.add_child(head_card)
		var hm := _margin(11, 8, 11, 8)
		head_card.add_child(hm)
		var hh := _hbox(8)
		hm.add_child(hh)
		var hv := _vbox(0)
		hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hv.add_child(_label("CHAPTER %s" % str(ch["numeral"]), 8, accent, F_SEMI, HORIZONTAL_ALIGNMENT_LEFT))
		hv.add_child(_label(str(ch["title"]), 15, Palette.CREAM, F_SERIF, HORIZONTAL_ALIGNMENT_LEFT))
		hh.add_child(hv)
		var hv2 := _vbox(0)
		hv2.add_child(_label("%d / %d lit" % [int(prog["done"]), int(prog["total"])], 10, Palette.CREAM, F_SEMI, HORIZONTAL_ALIGNMENT_RIGHT))
		var perfect: bool = state.flawless_chapter(ci)
		hv2.add_child(_label("FLAWLESS" if perfect else "SEAL LOCKED", 8, Palette.GOLD if perfect else Palette.DIM, F_SEMI, HORIZONTAL_ALIGNMENT_RIGHT))
		hh.add_child(hv2)
		var seal := SealBadgeScript.new()
		seal.name = "GallerySeal%d" % (ci + 1)
		seal.seal_size = 28.0
		seal.custom_minimum_size = Vector2(28, 28)
		seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		seal.set_earned(perfect, accent)
		hh.add_child(seal)

		var grid := GridContainer.new()
		grid.name = "GalleryGrid%d" % (ci + 1)
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(grid)
		for idx in level_indices:
			var li: int = int(idx)
			var lv: Dictionary = Data.LEVELS[li]
			var is_done: bool = state.completed.has(str(lv["id"]))
			var tile := WindowTileScript.new()
			tile.name = "GalleryTile_%s" % str(lv["id"])
			tile.level_index = li
			tile.chapter_color = accent
			tile.done = is_done
			tile.unlocked = state.is_level_unlocked(li)
			tile.stars = state.level_stars(li)
			tile.title_text = str(lv["title"])
			tile.reduce_motion = state.reduce_motion
			tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tile.pressed.connect(_on_gallery_tile.bind(li))
			grid.add_child(tile)
		if not unlocked:
			list.add_child(_label("Restore the previous chapter to unveil these windows.", 9, Palette.DIM, F_ITALIC, HORIZONTAL_ALIGNMENT_LEFT))
		var pad := Control.new()
		pad.custom_minimum_size = Vector2(0, 2)
		list.add_child(pad)

func _on_gallery_tile(index: int) -> void:
	if index < 0 or index >= Data.LEVELS.size():
		return
	var id := str(Data.LEVELS[index]["id"])
	if state.completed.has(id):
		_open_window(index)
		return
	if not state.is_level_unlocked(index):
		_toast("Restore the previous window first.")
	else:
		_toast("Restore this window to add it to the gallery.")
	audio.play("deny")

# ── How To Play ──────────────────────────────────────────────────────────

func _show_howto(return_to: String = "title") -> void:
	_return_screen = return_to
	_clear_screen()
	_clear_modal()
	_screen = "howto"
	var root := Control.new()
	root.name = "HowToScreen"
	_screen_layer.add_child(root)
	_full_rect(root)
	var margin := _page_margin(16, 12, 16, 12, 400.0)
	root.add_child(margin)
	_full_rect(margin)
	var v := _vbox(8)
	margin.add_child(v)

	var top := _hbox(8)
	top.custom_minimum_size = Vector2(0, 36)
	var back := _button("<", "BackButton", false, 36, 16)
	back.custom_minimum_size = Vector2(40, 36)
	back.pressed.connect(_on_howto_back)
	top.add_child(back)
	var title_wrap := _vbox(0)
	title_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_wrap.add_child(_label("HOW TO PLAY", 20, Palette.CREAM, F_SERIF, HORIZONTAL_ALIGNMENT_LEFT))
	title_wrap.add_child(_label("Light every lantern. No timer, no fail.", 10, Palette.MUTED, F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
	top.add_child(title_wrap)
	v.add_child(top)

	var scroll := ScrollContainer.new()
	scroll.name = "HowToScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := _vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	var intro := _card_panel()
	list.add_child(intro)
	var im := _margin(12, 10, 12, 10)
	intro.add_child(im)
	im.add_child(_wrap_label("Every window hides a path for light. Tap any glass piece that turns and watch the beams answer in real time. When every lantern wears its true colour, the window is restored. Late windows may have two lamps and a larger 7×7 grid; every beam still obeys the same rules.", 12, Color("#D8E0F4"), F_BODY))

	var legend := [
		["mirror", "MIRRORS", "Tap a mirror to turn it 90°. A silver slash bends the beam around the corner."],
		["prism", "PRISMS", "White light shatters into Ruby, Emerald and Sapphire. Tap to cycle which colour travels straight. Coloured light passes through unchanged."],
		["filter", "DYE GLASS", "Tinted panes recolor any beam that crosses them. Ruby glass turns sapphire light red."],
		["lantern", "LANTERNS", "A lantern wakes only when the matching colour reaches it. Wrong colours fade into the lead."],
	]
	for item in legend:
		var card := _card_panel()
		list.add_child(card)
		var cm := _margin(10, 8, 12, 8)
		card.add_child(cm)
		var h := _hbox(10)
		cm.add_child(h)
		var dia := RuleDiagramScript.new()
		dia.kind = str(item[0])
		dia.custom_minimum_size = Vector2(92, 62)
		h.add_child(dia)
		var tv := _vbox(2)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tv.add_child(_label(str(item[1]), 11, Palette.BRASS_LIGHT, F_SEMI, HORIZONTAL_ALIGNMENT_LEFT))
		tv.add_child(_wrap_label(str(item[2]), 11, Palette.CREAM, F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
		h.add_child(tv)

	var rules_card := _card_panel()
	list.add_child(rules_card)
	var rm := _margin(12, 10, 12, 10)
	rules_card.add_child(rm)
	var rv := _vbox(5)
	rm.add_child(rv)
	rv.add_child(_label("THE QUIET RULES", 10, Palette.BRASS_LIGHT, F_SEMI, HORIZONTAL_ALIGNMENT_LEFT))
	rv.add_child(_wrap_label("• Lead walls block light. Empty panes let any beam pass, even two colours at once.\n• Every tap turns one piece; HINT turns the next piece toward a valid window, and UNDO can take that hint back.\n• Finish at or under par with no hints for three stars. With no hints you always earn at least two; hints earn one or two.\n• Each window has one true arrangement. Late windows add a second lamp, a larger grid, and dye panes that truly change a beam.", 11, Color("#D8E0F4"), F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
	var daily_card := _card_panel()
	list.add_child(daily_card)
	var dm := _margin(12, 10, 12, 10)
	daily_card.add_child(dm)
	dm.add_child(_wrap_label("DAILY WINDOW\nOne fresh arrangement of an old window every day, computed from your local date with no network call. Restore it once a day to grow your morning streak.\n\nATELIER GALLERY\nEvery restored window returns a jewel-toned pane to the collection. Bring all windows in a chapter to three stars to earn that chapter's flawless seal.", 11, Color("#D8E0F4"), F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 8)
	list.add_child(pad)

func _card_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _style(Color(0.055, 0.09, 0.20, 0.86), 14, Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.34), 1))
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return p

func _on_howto_back() -> void:
	if _return_screen == "game" and not state.level.is_empty():
		_build_game_screen()
	else:
		_show_title()

# ── Settings ─────────────────────────────────────────────────────────────

func _show_settings() -> void:
	_clear_screen()
	_clear_modal()
	_screen = "settings"
	_reset_armed = false
	var root := Control.new()
	root.name = "SettingsScreen"
	_screen_layer.add_child(root)
	_full_rect(root)
	var margin := _page_margin(16, 12, 16, 12, 400.0)
	root.add_child(margin)
	_full_rect(margin)
	var v := _vbox(8)
	margin.add_child(v)

	var top := _hbox(8)
	top.custom_minimum_size = Vector2(0, 36)
	var back := _button("<", "BackButton", false, 36, 16)
	back.custom_minimum_size = Vector2(40, 36)
	back.pressed.connect(_show_title)
	top.add_child(back)
	var tw := _vbox(0)
	tw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tw.add_child(_label("SETTINGS", 20, Palette.CREAM, F_SERIF, HORIZONTAL_ALIGNMENT_LEFT))
	tw.add_child(_label("Best played in a quiet room.", 10, Palette.MUTED, F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
	top.add_child(tw)
	v.add_child(top)

	var scroll := ScrollContainer.new()
	scroll.name = "SettingsScroll"
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(scroll)
	var list := _vbox(9)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	list.add_child(_setting_row("SOUND", "Glass chimes, soft solve chords and a low atelier pad.", "SoundToggle", "ON" if state.sound_on else "OFF", _toggle_sound, true))
	list.add_child(_setting_row("REDUCE MOTION", "Stills drifting dust, light rays and glass rotation.", "MotionToggle", "ON" if state.reduce_motion else "OFF", _toggle_motion, true))
	list.add_child(_setting_row("HIGH CONTRAST", "Deepens the night and strengthens pane edges.", "ContrastToggle", "ON" if state.high_contrast else "OFF", _toggle_contrast, true))
	list.add_child(_setting_row("LARGER TEXT", "Increases interface copy by 15%.", "TextToggle", "ON" if state.larger_text else "OFF", _toggle_text, true))
	var reset_card := _card_panel()
	list.add_child(reset_card)
	var rm := _margin(12, 11, 12, 12)
	reset_card.add_child(rm)
	var rv := _vbox(8)
	rm.add_child(rv)
	rv.add_child(_label("RESET ALL PROGRESS", 11, Palette.BRASS_LIGHT, F_SEMI, HORIZONTAL_ALIGNMENT_LEFT))
	rv.add_child(_wrap_label("Clears campaign stars, daily history and streak. Sound, contrast, motion and text preferences stay as they are.", 11, Palette.CREAM, F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
	var reset_btn := _button("RESET ALL PROGRESS", "ResetAllButton", false, 42, 12)
	reset_btn.add_theme_color_override("font_color", Color("#FFB3B3"))
	reset_btn.pressed.connect(_on_reset_all_pressed)
	rv.add_child(reset_btn)
	var note := _wrap_label("This prototype stores everything locally. No account, no analytics, no network.", 10, Palette.DIM, F_ITALIC, HORIZONTAL_ALIGNMENT_CENTER)
	list.add_child(note)
	var pad := Control.new()
	pad.custom_minimum_size = Vector2(0, 8)
	list.add_child(pad)

func _setting_row(title: String, desc: String, btn_name: String, btn_text: String, cb: Callable, second_row: bool) -> PanelContainer:
	var card := _card_panel()
	var cm := _margin(12, 9, 12, 9)
	card.add_child(cm)
	var h := _hbox(10)
	cm.add_child(h)
	var tv := _vbox(2)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(_label(title, 11, Palette.BRASS_LIGHT, F_SEMI, HORIZONTAL_ALIGNMENT_LEFT))
	tv.add_child(_wrap_label(desc, 10, Palette.CREAM, F_BODY, HORIZONTAL_ALIGNMENT_LEFT))
	h.add_child(tv)
	var b := _button(btn_text, btn_name, false, 38, 12)
	b.custom_minimum_size = Vector2(70, 38)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(cb)
	h.add_child(b)
	return card

func _toggle_sound() -> void:
	state.sound_on = not state.sound_on
	audio.set_enabled(state.sound_on)
	state.save_game()
	_rebuild_settings()

func _toggle_motion() -> void:
	state.reduce_motion = not state.reduce_motion
	_backdrop.set_accessibility(state.high_contrast, state.reduce_motion)
	state.save_game()
	_rebuild_settings()

func _toggle_contrast() -> void:
	state.high_contrast = not state.high_contrast
	_backdrop.set_accessibility(state.high_contrast, state.reduce_motion)
	state.save_game()
	_rebuild_settings()

func _toggle_text() -> void:
	state.larger_text = not state.larger_text
	state.save_game()
	_rebuild_settings()

func _rebuild_settings() -> void:
	_show_settings()

func _on_reset_all_pressed() -> void:
	if not _reset_armed:
		_reset_armed = true
		_reset_timer = 3.0
		var b: Button = _find_named(_screen_layer, "ResetAllButton")
		if b != null:
			b.text = "TAP AGAIN TO CONFIRM"
		_toast("Progress stays until you tap again.")
		audio.play("click", 0.9, -8.0)
		return
	_reset_armed = false
	state.reset_all_progress()
	audio.play("click", 0.8, -8.0)
	_show_settings()
	_toast("All progress reset. Settings kept.")
