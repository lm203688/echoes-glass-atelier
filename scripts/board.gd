extends Control
# Hand-drawn stained-glass board: leaded frame, rotating glass, luminous beams.

signal cell_tapped(x: int, y: int)

const Palette = preload("res://scripts/palette.gd")
const LightEngine = preload("res://scripts/engine.gd")

var level: Dictionary = {}
var rots: Dictionary = {}
var sim: Dictionary = {}
var cols := 6
var rows := 6
var cell := 48.0
var grid_origin := Vector2.ZERO
var grid_rect := Rect2()
var hc := false
var reduce_motion := false
var larger_text := false
var _time := 0.0
var _angles: Dictionary = {}
var _pulses: Dictionary = {}
var _hint_key := ""
var _hint_timer := 0.0
var _solve_glow := 0.0
var _solve_target := 0.0
var _solved := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = false

func setup(lv: Dictionary, state_rots: Dictionary) -> void:
	level = lv
	cols = int(lv.get("cols", 6))
	rows = int(lv.get("rows", 6))
	_layout()
	_angles.clear()
	_pulses.clear()
	_hint_key = ""
	_hint_timer = 0.0
	_solve_glow = 0.0
	_solve_target = 0.0
	_solved = false
	refresh(state_rots)
	queue_redraw()

func refresh(state_rots: Dictionary) -> void:
	rots = state_rots
	sim = LightEngine.simulate(level, rots)
	_solved = bool(sim.get("solved", false))
	_solve_target = 1.0 if _solved else 0.0
	var pieces: Dictionary = LightEngine.piece_map(level)
	for k in pieces.keys():
		if LightEngine.is_rotatable(pieces[k]):
			if not _angles.has(k):
				_angles[k] = _target_angle(pieces[k], int(rots.get(k, 0)))
	queue_redraw()

func pulse_cell(x: int, y: int) -> void:
	_pulses[LightEngine.cell_key(x, y)] = 1.0

func show_hint(x: int, y: int) -> void:
	_hint_key = LightEngine.cell_key(x, y)
	_hint_timer = 2.8
	queue_redraw()

func clear_hint() -> void:
	_hint_key = ""
	_hint_timer = 0.0

func _layout() -> void:
	var w := size.x
	var h := size.y
	cell = minf((w - 24.0) / float(cols), (h - 24.0) / float(rows))
	var gw := cell * float(cols)
	var gh := cell * float(rows)
	grid_origin = Vector2((w - gw) * 0.5, (h - gh) * 0.5)
	grid_rect = Rect2(grid_origin, Vector2(gw, gh))

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and cols > 0:
		_layout()
		queue_redraw()

func _process(delta: float) -> void:
	if not reduce_motion:
		_time += delta
	else:
		_time += 0.0
	# Animate glass turns toward target angles.
	var pieces: Dictionary = LightEngine.piece_map(level)
	for k in _angles.keys():
		if not pieces.has(k):
			continue
		var target := _target_angle(pieces[k], int(rots.get(k, 0)))
		var cur: float = float(_angles[k])
		if reduce_motion:
			_angles[k] = target
		else:
			_angles[k] = lerp_angle(cur, target, clampf(delta * 15.0, 0.0, 1.0))
	# Pulse rings decay.
	for k in _pulses.keys():
		_pulses[k] = float(_pulses[k]) - delta * 3.2
		if float(_pulses[k]) <= 0.0:
			_pulses.erase(k)
	if _hint_timer > 0.0:
		_hint_timer = maxf(0.0, _hint_timer - delta)
		if _hint_timer == 0.0:
			_hint_key = ""
	_solve_glow = move_toward(_solve_glow, _solve_target, delta * 1.8)
	queue_redraw()

func _target_angle(p: Dictionary, rot: int) -> float:
	match str(p.get("type", "")):
		"mirror": return float(rot % 2) * PI * 0.5
		"prism": return float(rot % 3) * TAU / 3.0
		_: return 0.0

func _grid_to_px(gx: float, gy: float) -> Vector2:
	return grid_origin + Vector2((gx + 0.5) * cell, (gy + 0.5) * cell)

func _cell_center(x: int, y: int) -> Vector2:
	return _grid_to_px(float(x), float(y))

func _cell_rect(x: int, y: int) -> Rect2:
	return Rect2(grid_origin + Vector2(float(x) * cell, float(y) * cell), Vector2(cell, cell))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var pos := mb.position
			if grid_rect.has_point(pos):
				var gx := clampi(int(floor((pos.x - grid_origin.x) / cell)), 0, cols - 1)
				var gy := clampi(int(floor((pos.y - grid_origin.y) / cell)), 0, rows - 1)
				cell_tapped.emit(gx, gy)
				accept_event()

func _style(fill: Color, radius: int, border: Color = Color.TRANSPARENT, bw: int = 0) -> StyleBoxFlat:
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
	return s

func _rr(rect: Rect2, radius: int, fill: Color, border: Color = Color.TRANSPARENT, bw: int = 0) -> void:
	draw_style_box(_style(fill, radius, border, bw), rect)

func _draw() -> void:
	if level.is_empty():
		return
	var w := size.x
	var h := size.y
	# Soft drop shadow and outer brass frame.
	draw_style_box(_style(Color(0, 0, 0, 0.34), 16), Rect2(3, 6, w - 6, h - 3))
	_rr(Rect2(1, 1, w - 2, h - 2), 15, Color("#090F21"), Palette.BRASS_DARK, 3)
	_rr(Rect2(5, 5, w - 10, h - 10), 12, Color("#0B1329"), Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.55), 1)
	# Glass field background.
	_rr(grid_rect.grow(3.0), 8, Color("#070D1E"), Color(Palette.BRASS_DARK.r, Palette.BRASS_DARK.g, Palette.BRASS_DARK.b, 0.9), 2)
	# Empty leaded panes.
	for y in range(rows):
		for x in range(cols):
			_draw_empty_cell(x, y)
	# Decorative lead grid.
	for i in range(cols + 1):
		var px := grid_origin.x + float(i) * cell
		var lc := Color(Palette.BRASS_DARK.r, Palette.BRASS_DARK.g, Palette.BRASS_DARK.b, 0.52)
		draw_line(Vector2(px, grid_rect.position.y), Vector2(px, grid_rect.end.y), lc, 1.1, true)
		draw_line(Vector2(px + 0.7, grid_rect.position.y), Vector2(px + 0.7, grid_rect.end.y), Color(1, 1, 1, 0.035), 0.7, true)
	for j in range(rows + 1):
		var py := grid_origin.y + float(j) * cell
		var lc2 := Color(Palette.BRASS_DARK.r, Palette.BRASS_DARK.g, Palette.BRASS_DARK.b, 0.52)
		draw_line(Vector2(grid_rect.position.x, py), Vector2(grid_rect.end.x, py), lc2, 1.1, true)
		draw_line(Vector2(grid_rect.position.x, py + 0.7), Vector2(grid_rect.end.x, py + 0.7), Color(1, 1, 1, 0.035), 0.7, true)
	# Fixed and rotatable pieces.
	var pieces: Dictionary = LightEngine.piece_map(level)
	for p in level.get("pieces", []):
		var x := int(p["x"])
		var y := int(p["y"])
		match str(p["type"]):
			"wall": _draw_wall(x, y)
			"filter": _draw_filter(x, y, p)
			"lantern": _draw_lantern(x, y, p)
			"source": _draw_source(x, y, p)
			"mirror": _draw_mirror(x, y, p)
			"prism": _draw_prism(x, y, p)
	# Beams over the glass.
	_draw_beams()
	# Corner brass medallions.
	_draw_frame_ornaments()
	# Tap pulse rings and hint halo.
	for k in _pulses.keys():
		var pp: PackedStringArray = str(k).split(",")
		var cx := int(pp[0])
		var cy := int(pp[1])
		var cc := _cell_center(cx, cy)
		var v := clampf(float(_pulses[k]), 0.0, 1.0)
		var rr := cell * (0.28 + (1.0 - v) * 0.30)
		draw_arc(cc, rr, 0, TAU, 32, Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, v * 0.65), 2.0, true)
	if _hint_key != "" and _hint_timer > 0.0:
		var hp: PackedStringArray = _hint_key.split(",")
		var hr := _cell_rect(int(hp[0]), int(hp[1])).grow(-3.0)
		var a := 0.45 + 0.35 * sin(_time * 6.0)
		_rr(hr, 7, Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, 0.08), Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, a), 2)
	# Solved warm bloom over the whole window.
	if _solve_glow > 0.01:
		var g := _solve_glow
		var pulse := 0.75 + 0.25 * sin(_time * 5.0)
		_rr(Rect2(1, 1, w - 2, h - 2), 15, Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, 0.06 * g), Color(1.0, 0.88, 0.60, 0.85 * g * pulse), 2)
		for i in range(10):
			var a2 := float(i) * 2.39996 + _time * 0.25
			var rad := minf(w, h) * (0.24 + 0.045 * float(i))
			var pos := size * 0.5 + Vector2(cos(a2), sin(a2)) * rad
			var tw := 0.5 + 0.5 * sin(_time * 3.0 + float(i) * 1.7)
			draw_circle(pos, 1.4 + 0.8 * g, Color(1, 0.92, 0.72, 0.35 * g * tw))

func _draw_empty_cell(x: int, y: int) -> void:
	var r := _cell_rect(x, y).grow(-1.4)
	var alt := ((x + y) % 2) == 0
	var base := Color("#0F1A36") if alt else Color("#101C3A")
	if hc:
		base = Color("#101B38") if alt else Color("#152446")
	_rr(r, 6, base)
	# Subtle inner bevel.
	draw_line(r.position + Vector2(4, 4), Vector2(r.end.x - 4, r.position.y + 4), Color(1, 1, 1, 0.035), 1.0, true)
	draw_line(r.position + Vector2(4, 4), Vector2(r.position.x + 4, r.end.y - 4), Color(1, 1, 1, 0.03), 1.0, true)
	# Tiny central diamond watermark on empty panes.
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y) * 0.10
	draw_polyline(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0), c + Vector2(0, -s)]), Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.09), 0.9, true)
	# Diagonal sheen band.
	var band := PackedVector2Array([
		r.position + Vector2(r.size.x * 0.10, 2),
		r.position + Vector2(r.size.x * 0.28, 2),
		r.position + Vector2(r.size.x * 0.08, r.size.y - 2),
		r.position + Vector2(-r.size.x * 0.10, r.size.y - 2),
	])
	draw_colored_polygon(band, Color(0.72, 0.82, 1.0, 0.018))

func _draw_wall(x: int, y: int) -> void:
	var r := _cell_rect(x, y).grow(-3.0)
	_rr(r, 6, Color("#0B1224"), Color(Palette.BRASS_DARK.r, Palette.BRASS_DARK.g, Palette.BRASS_DARK.b, 0.85), 1)
	var c := r.get_center()
	var s := minf(r.size.x, r.size.y) * 0.33
	# Leaded diamond boss.
	var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)])
	draw_colored_polygon(pts, Color("#16213D"))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.38), 1.1, true)
	draw_circle(c, 1.7, Color(Palette.BRASS_LIGHT.r, Palette.BRASS_LIGHT.g, Palette.BRASS_LIGHT.b, 0.5))
	# Cross lead lines.
	draw_line(r.position + Vector2(4, 4), r.end - Vector2(4, 4), Color(0, 0, 0, 0.3), 1.0, true)
	draw_line(Vector2(r.end.x - 4, r.position.y + 4), Vector2(r.position.x + 4, r.end.y - 4), Color(0, 0, 0, 0.3), 1.0, true)

func _draw_filter(x: int, y: int, p: Dictionary) -> void:
	var c := _cell_center(x, y)
	var r := _cell_rect(x, y).grow(-cell * 0.12)
	var col := Palette.mask_color(int(p.get("color", 7)))
	# Coloured glass with inner glow.
	for i in range(3):
		draw_circle(c, cell * (0.37 - 0.04 * float(i)), Color(col.r, col.g, col.b, 0.045 + 0.04 * float(i)))
	_rr(r, 8, Color(col.r * 0.36, col.g * 0.36, col.b * 0.36, 0.92), Color(col.r, col.g, col.b, 0.9), 2)
	_rr(r.grow(-4.0), 5, Color(col.r, col.g, col.b, 0.24), Color(col.r * 1.3, col.g * 1.3, col.b * 1.3, 0.55), 1)
	# Diagonal specular sweep.
	var sh := PackedVector2Array([
		r.position + Vector2(r.size.x * 0.16, 4),
		r.position + Vector2(r.size.x * 0.42, 4),
		r.position + Vector2(r.size.x * 0.62, r.size.y - 4),
		r.position + Vector2(r.size.x * 0.36, r.size.y - 4),
	])
	draw_colored_polygon(sh, Color(1, 1, 1, 0.10))
	# Prism / sun motif.
	var s := cell * 0.16
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.9, s * 0.72), c + Vector2(-s * 0.9, s * 0.72)]), Color(col.r * 1.25, col.g * 1.25, col.b * 1.25, 0.9))
	draw_line(c + Vector2(-s * 1.3, s * 0.72), c + Vector2(s * 1.3, s * 0.72), Color(1, 1, 1, 0.65), 1.2, true)
	draw_circle(c + Vector2(0, -s * 0.05), 1.5, Color(1, 1, 1, 0.85))

func _draw_lantern(x: int, y: int, p: Dictionary) -> void:
	var c := _cell_center(x, y)
	var col := Palette.mask_color(int(p.get("color", 7)))
	var index := -1
	var ls: Array = sim.get("lanterns", [])
	for i in range(ls.size()):
		if int(ls[i]["x"]) == x and int(ls[i]["y"]) == y:
			index = i
			break
	var lit: bool = index >= 0 and index < sim.get("lit", []).size() and bool(sim["lit"][index])
	var rad := cell * 0.34
	var beat := 0.5 + 0.5 * sin(_time * 1.8 + float(x + y) * 0.8)
	if lit:
		# Halo and rays.
		for i in range(5):
			draw_circle(c, rad * (1.25 + 0.26 * float(i)), Color(col.r, col.g, col.b, 0.105 * (1.0 - float(i) * 0.18)))
		for i in range(8):
			var a := float(i) * TAU / 8.0 + _time * 0.12
			var r1 := rad * 1.22
			var r2 := rad * (1.55 + 0.12 * sin(_time * 2.4 + float(i)))
			draw_line(c + Vector2(cos(a), sin(a)) * r1, c + Vector2(cos(a), sin(a)) * r2, Color(col.r, col.g, col.b, 0.45), 1.4, true)
	else:
		draw_circle(c, rad * 1.20, Color(col.r, col.g, col.b, 0.055 + 0.025 * beat))
	# Outer rosette petals.
	for i in range(8):
		var a2 := float(i) * TAU / 8.0
		var petal_c := c + Vector2(cos(a2), sin(a2)) * rad * 1.02
		var pc := col if lit else col.darkened(0.28)
		draw_circle(petal_c, maxf(2.1, cell * 0.058), Color(pc.r, pc.g, pc.b, 0.92 if lit else 0.55))
		draw_arc(petal_c, maxf(2.1, cell * 0.058), 0, TAU, 12, Color(Palette.BRASS_LIGHT.r, Palette.BRASS_LIGHT.g, Palette.BRASS_LIGHT.b, 0.55), 0.8, true)
	# Brass bezel.
	draw_circle(c, rad, Color("#0A1020"))
	draw_arc(c, rad, 0, TAU, 40, Palette.BRASS_DARK, 3.8, true)
	draw_arc(c, rad - 0.8, 0, TAU, 40, Palette.BRASS_LIGHT if lit else Palette.BRASS, 1.3, true)
	# Inner glass.
	if lit:
		for i in range(4):
			draw_circle(c, rad * (0.78 - float(i) * 0.14), Color(col.lerp(Color.WHITE, 0.58 + float(i) * 0.08), 0.55 + 0.10 * float(i)))
		draw_circle(c, rad * 0.38, Color(1, 0.97, 0.88, 0.95))
		# Star flare.
		var fl := rad * (1.05 + 0.15 * beat)
		draw_line(c + Vector2(-fl, 0), c + Vector2(fl, 0), Color(1, 0.96, 0.84, 0.55), 1.4, true)
		draw_line(c + Vector2(0, -fl), c + Vector2(0, fl), Color(1, 0.96, 0.84, 0.55), 1.4, true)
	else:
		draw_circle(c, rad * 0.80, Color(col.r * 0.28, col.g * 0.28, col.b * 0.28, 0.9))
		draw_arc(c, rad * 0.62, 0, TAU, 28, Color(col.r, col.g, col.b, 0.78), 1.5, true)
		# Target gem in the centre.
		draw_circle(c, rad * 0.25, Color(col.r, col.g, col.b, 0.82))
		draw_circle(c + Vector2(-rad * 0.07, -rad * 0.07), rad * 0.08, Color(1, 1, 1, 0.65))
	# Tiny lead diamond points around bezel.
	for i in range(4):
		var a3 := float(i) * PI * 0.5 + PI * 0.25
		draw_circle(c + Vector2(cos(a3), sin(a3)) * rad, 1.4, Palette.BRASS_LIGHT)

func _draw_source(x: int, y: int, p: Dictionary) -> void:
	var c := _cell_center(x, y)
	var dir := int(p.get("dir", 1))
	var col := Palette.mask_color(int(p.get("color", 7)))
	var beat := 0.5 + 0.5 * sin(_time * 2.1 + float(x + y))
	# Emitter cone.
	var dv := Vector2(float(LightEngine.DX[dir]), float(LightEngine.DY[dir]))
	var nv := Vector2(-dv.y, dv.x)
	var cone_len := cell * 0.95
	var cone := PackedVector2Array([c + dv * cell * 0.14 + nv * cell * 0.12, c + dv * cone_len + nv * cell * 0.34, c + dv * cone_len - nv * cell * 0.34, c + dv * cell * 0.14 - nv * cell * 0.12])
	draw_colored_polygon(cone, Color(col.r, col.g, col.b, 0.10 + 0.04 * beat))
	# Halo.
	for i in range(5):
		draw_circle(c, cell * (0.42 - float(i) * 0.06), Color(col.r, col.g, col.b, 0.08 + 0.04 * beat))
	# Brass cradle.
	draw_circle(c, cell * 0.30, Color("#0A1020"))
	draw_arc(c, cell * 0.30, 0, TAU, 32, Palette.BRASS_DARK, 3.2, true)
	draw_arc(c, cell * 0.265, 0, TAU, 32, Palette.BRASS_LIGHT, 1.2, true)
	# Emitting jewel.
	draw_circle(c, cell * 0.20, col)
	draw_circle(c, cell * 0.135, Color(1, 0.98, 0.92, 0.95))
	draw_circle(c + Vector2(-cell * 0.05, -cell * 0.05), cell * 0.06, Color(1, 1, 1, 0.98))
	# Directional spark.
	var tip := c + dv * cell * 0.31
	draw_circle(tip, cell * 0.055, Color(1, 0.96, 0.85, 0.9))
	for i in range(4):
		var a := float(i) * TAU / 4.0 + _time * 0.4
		draw_line(c + Vector2(cos(a), sin(a)) * cell * 0.34, c + Vector2(cos(a), sin(a)) * cell * 0.40, Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, 0.45), 1.0, true)

func _draw_mirror(x: int, y: int, p: Dictionary) -> void:
	var c := _cell_center(x, y)
	var k := LightEngine.cell_key(x, y)
	var angle := float(_angles.get(k, _target_angle(p, int(rots.get(k, int(p.get("start", 0)))))))
	var s := cell * 0.34
	draw_set_transform(c, angle, Vector2.ONE)
	# Dark glass backing diamond.
	var pts := PackedVector2Array([Vector2(0, -s), Vector2(s, 0), Vector2(0, s), Vector2(-s, 0)])
	draw_colored_polygon(pts, Color("#101D3C"))
	# Brass diamond frame.
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Palette.BRASS_DARK, 3.0, true)
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.9), 1.1, true)
	# Inner glass sheen.
	draw_colored_polygon(PackedVector2Array([Vector2(0, -s * 0.62), Vector2(s * 0.62, 0), Vector2(0, s * 0.62), Vector2(-s * 0.62, 0)]), Color(0.42, 0.58, 0.88, 0.18))
	# Reflecting slash surface: base angle 0 is `/` (bottom-left to top-right).
	var p1 := Vector2(-s * 0.68, s * 0.68)
	var p2 := Vector2(s * 0.68, -s * 0.68)
	draw_line(p1, p2, Color(0.60, 0.82, 1.0, 0.22), s * 0.58, true)
	draw_line(p1, p2, Color(0.86, 0.93, 1.0, 0.95), maxf(3.0, s * 0.22), true)
	draw_line(p1 + Vector2(1.0, 1.0), p2 + Vector2(-1.0, -1.0), Color(1, 1, 1, 0.98), maxf(1.2, s * 0.07), true)
	draw_circle(p1, s * 0.10, Color(1, 1, 1, 0.95))
	draw_circle(p2, s * 0.10, Color(1, 1, 1, 0.95))
	# Brass rivets.
	for q in pts:
		draw_circle(q, 1.5, Palette.BRASS_LIGHT)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_prism(x: int, y: int, p: Dictionary) -> void:
	var c := _cell_center(x, y)
	var k := LightEngine.cell_key(x, y)
	var angle := float(_angles.get(k, _target_angle(p, int(rots.get(k, int(p.get("start", 0)))))))
	var s := cell * 0.36
	# Soft aura.
	for i in range(3):
		draw_circle(c, cell * (0.43 - 0.05 * float(i)), Color(0.72, 0.62, 1.0, 0.055 + 0.025 * float(i)))
	draw_circle(c, cell * 0.29, Color("#0A1024"))
	draw_arc(c, cell * 0.29, 0, TAU, 32, Palette.BRASS_DARK, 2.6, true)
	draw_arc(c, cell * 0.265, 0, TAU, 32, Color(Palette.BRASS_LIGHT.r, Palette.BRASS_LIGHT.g, Palette.BRASS_LIGHT.b, 0.8), 0.9, true)
	draw_set_transform(c, angle, Vector2.ONE)
	# Triangular crystal with three coloured facets.
	var top := Vector2(0, -s * 0.86)
	var right := Vector2(s * 0.82, s * 0.62)
	var left := Vector2(-s * 0.82, s * 0.62)
	draw_colored_polygon(PackedVector2Array([top, right, Vector2.ZERO]), Color(0.40, 0.88, 0.66, 0.95))
	draw_colored_polygon(PackedVector2Array([top, left, Vector2.ZERO]), Color(0.95, 0.38, 0.48, 0.95))
	draw_colored_polygon(PackedVector2Array([left, right, Vector2.ZERO]), Color(0.42, 0.60, 1.0, 0.95))
	# Bright facet edges.
	draw_polyline(PackedVector2Array([top, right, left, top]), Palette.BRASS_LIGHT, 1.8, true)
	draw_line(top, Vector2.ZERO, Color(1, 1, 1, 0.75), 1.0, true)
	draw_line(left, Vector2.ZERO, Color(1, 1, 1, 0.45), 0.8, true)
	draw_line(right, Vector2.ZERO, Color(1, 1, 1, 0.45), 0.8, true)
	draw_circle(Vector2.ZERO, s * 0.19, Color(1, 0.98, 0.90, 0.95))
	# Three colour beads orbit as the prism is tapped.
	var bead_cols := [Palette.CRIMSON, Palette.EMERALD, Palette.SAPPHIRE]
	for i in range(3):
		var a := -PI * 0.5 + float(i) * TAU / 3.0
		var pos := Vector2(cos(a), sin(a)) * s * 1.02
		draw_circle(pos, s * 0.16, bead_cols[i])
		draw_circle(pos + Vector2(-0.6, -0.6), s * 0.05, Color(1, 1, 1, 0.85))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _beam_pt(gx: float, gy: float) -> Vector2:
	var p := _grid_to_px(gx, gy)
	var r := grid_rect.grow(2.0)
	return Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))

func _draw_beams() -> void:
	var segs: Array = sim.get("segments", [])
	for i in range(segs.size()):
		var seg: Dictionary = segs[i]
		var a := _beam_pt(float(seg["a"].x), float(seg["a"].y))
		var b := _beam_pt(float(seg["b"].x), float(seg["b"].y))
		if a.distance_to(b) < 0.5:
			continue
		var col := Palette.mask_color(int(seg["color"]))
		var wt := float(seg.get("weight", 1.0))
		# Multi-layer bloom.
		var glow_w := cell * 0.54 * wt
		var mid_w := cell * 0.26 * wt
		var core_w := maxf(2.0, cell * 0.072 * wt)
		draw_line(a, b, Color(col.r, col.g, col.b, 0.085), glow_w, true)
		draw_circle(a, glow_w * 0.5, Color(col.r, col.g, col.b, 0.085))
		draw_circle(b, glow_w * 0.5, Color(col.r, col.g, col.b, 0.085))
		draw_line(a, b, Color(col.r, col.g, col.b, 0.17), mid_w, true)
		draw_circle(a, mid_w * 0.5, Color(col.r, col.g, col.b, 0.17))
		draw_circle(b, mid_w * 0.5, Color(col.r, col.g, col.b, 0.17))
		draw_line(a, b, Color(col.r, col.g, col.b, 0.95), core_w, true)
		draw_circle(a, core_w * 0.5, Color(col.r, col.g, col.b, 0.55))
		draw_circle(b, core_w * 0.5, Color(col.r, col.g, col.b, 0.55))
		# White-hot centre line.
		var hot := col.lerp(Color(1, 1, 1, 1), 0.72)
		draw_line(a, b, Color(hot.r, hot.g, hot.b, 0.85), maxf(1.0, core_w * 0.40), true)
		# Travelling light packets.
		if not reduce_motion or true:
			var u := fmod(_time * 0.62 + float(i) * 0.173, 1.0) if not reduce_motion else 0.5
			var pos := a.lerp(b, u)
			var pr := maxf(1.4, cell * 0.062)
			draw_circle(pos, pr * 1.8, Color(col.r, col.g, col.b, 0.28))
			draw_circle(pos, pr * 0.8, Color(1, 1, 1, 0.9))

func _draw_frame_ornaments() -> void:
	var w := size.x
	var h := size.y
	var corners := [Vector2(11, 11), Vector2(w - 11, 11), Vector2(11, h - 11), Vector2(w - 11, h - 11)]
	for c in corners:
		draw_circle(c, 5.4, Color("#0A1022"))
		draw_arc(c, 5.0, 0, TAU, 20, Palette.BRASS_DARK, 1.8, true)
		draw_circle(c, 2.1, Palette.BRASS_LIGHT)
		draw_circle(c, 0.8, Color(1, 1, 1, 0.9))
	# Centre top and bottom crests.
	for cy in [2.0, float(h) - 2.0]:
		var pts := PackedVector2Array([Vector2(w * 0.5 - 11, cy), Vector2(w * 0.5, cy - 3.5 if cy < 10 else cy + 3.5), Vector2(w * 0.5 + 11, cy), Vector2(w * 0.5, cy + 3.5 if cy < 10 else cy - 3.5)])
		draw_colored_polygon(pts, Palette.BRASS_DARK)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Color(Palette.BRASS_LIGHT.r, Palette.BRASS_LIGHT.g, Palette.BRASS_LIGHT.b, 0.8), 0.8, true)
