extends Button
# Collectible stained-glass window card used by the Atelier Gallery.

const Palette = preload("res://scripts/palette.gd")
const F_SERIF := preload("res://assets/fonts/NotoSerifDisplay-SemiBold.ttf")
const F_SEMI := preload("res://assets/fonts/Lato-Semibold.ttf")
const F_BODY := preload("res://assets/fonts/Lato-Regular.ttf")

const JEWELS := [
	Color("#FF5573"), Color("#F2B45E"), Color("#41E0A6"), Color("#6495FF"),
	Color("#B891FF"), Color("#FFD37A"), Color("#FF8FA3"), Color("#4ED1C7"),
]

var level_index := 0
var chapter_color := Palette.BRASS
var done := false
var unlocked := false
var stars := 0
var title_text := ""
var reduce_motion := true

var _hover := false

func _ready() -> void:
	flat = true
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	custom_minimum_size = Vector2(150, 170)
	for state_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state_name, StyleBoxEmpty.new())
	mouse_entered.connect(_on_hover.bind(true))
	mouse_exited.connect(_on_hover.bind(false))
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)

func _on_hover(on: bool) -> void:
	_hover = on
	queue_redraw()

func _draw() -> void:
	var w := size.x
	var h := size.y
	var border_col := Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.38)
	if done:
		border_col = Color(chapter_color.r, chapter_color.g, chapter_color.b, 0.88)
	if _hover or has_focus():
		border_col = Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, 0.98)
	var bg := Color(0.045, 0.075, 0.17, 0.92) if done else Color(0.04, 0.06, 0.13, 0.78)
	if _hover and done:
		bg = Color(0.07, 0.11, 0.23, 0.96)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.corner_radius_top_left = 16
	sb.corner_radius_top_right = 16
	sb.corner_radius_bottom_left = 16
	sb.corner_radius_bottom_right = 16
	sb.border_color = border_col
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	sb.shadow_color = Color(0, 0, 0, 0.30)
	sb.shadow_size = 6 if done else 2
	sb.shadow_offset = Vector2(0, 2)
	draw_style_box(sb, Rect2(Vector2.ZERO, size))

	# Arch window art area.
	var art := Rect2(13, 10, w - 26, 102)
	if done:
		for i in range(3):
			var glow_a := 0.055 - float(i) * 0.012
			draw_rect(art.grow(float(i) * 3.0), Color(chapter_color.r, chapter_color.g, chapter_color.b, glow_a))
	_draw_window(art)

	# Overline.
	var over := "WINDOW %02d" % (level_index + 1)
	var over_col := chapter_color if done else Palette.DIM
	_draw_centered(F_SEMI, over, 8.5, 121.0, w, over_col)

	# Title (shrinks to fit the card width).
	var t_size := _fit_size(F_SERIF, title_text, 11.5, 8.2, w - 18.0)
	var t_col := Palette.CREAM if done else Palette.MUTED
	if not done:
		t_col = Palette.DIM
	_draw_centered(F_SERIF, title_text, t_size, 139.0, w, t_col)

	# Stars or state line.
	if done:
		_draw_star_row(Vector2(w * 0.5, 155.0), stars)
	else:
		var status := "UNLIT" if unlocked else "SEALED"
		_draw_centered(F_SEMI, status, 8.0, 154.0, w, Palette.DIM)

func _draw_window(art: Rect2) -> void:
	var left := art.position.x
	var right := art.end.x
	var top := art.position.y
	var bottom := art.end.y
	var mid := (left + right) * 0.5
	var span := right - left

	# Outer pointed-arch brass frame.
	var outer := _arch_points(left, right, top, bottom)
	draw_colored_polygon(outer, Color(0.035, 0.05, 0.11, 0.98))
	var frame_col := Color(Palette.BRASS_DARK.r, Palette.BRASS_DARK.g, Palette.BRASS_DARK.b, 0.95 if done else 0.48)
	var frame_hi := Color(Palette.BRASS_LIGHT.r, Palette.BRASS_LIGHT.g, Palette.BRASS_LIGHT.b, 0.72 if done else 0.28)
	draw_polyline(_closed(outer), frame_col, 2.6, true)
	draw_polyline(_closed(_arch_points(left + 2.0, right - 2.0, top + 1.6, bottom - 1.6)), frame_hi, 0.9, true)

	# Three lancets, each with a slightly different jewel tone.
	var gap := 3.0
	var inner_l := left + 6.0
	var inner_r := right - 6.0
	var inner_top := top + 5.0
	var inner_bottom := bottom - 6.0
	var col_w := (inner_r - inner_l - gap * 2.0) / 3.0
	var base_idx := level_index % JEWELS.size()
	for c in range(3):
		var x0 := inner_l + float(c) * (col_w + gap)
		var x1 := x0 + col_w
		var shape := _lancet_points(x0, x1, inner_top, inner_bottom)
		var col: Color = JEWELS[(base_idx + c * 2) % JEWELS.size()]
		if c == 1:
			col = chapter_color.lerp(JEWELS[(base_idx + 4) % JEWELS.size()], 0.35)
		if not done:
			col = col.darkened(0.68).lerp(Color("#1B2748"), 0.55)
		# Base glass and two lit facets.
		draw_colored_polygon(shape, col.darkened(0.26))
		var cx := (x0 + x1) * 0.5
		var cy := top + (inner_bottom - top) * 0.55
		var facet_hi := col.lightened(0.20 if done else 0.04)
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 1.2, inner_bottom - 1.2),
			Vector2(cx, cy),
			Vector2(x1 - 1.2, inner_bottom - 1.2),
		]), col.darkened(0.10 if done else 0.30))
		draw_colored_polygon(PackedVector2Array([
			Vector2(x0 + 1.2, top + (inner_bottom - top) * 0.55),
			Vector2(cx, inner_top + 2.0),
			Vector2(x1 - 1.2, top + (inner_bottom - top) * 0.55),
			Vector2(cx, cy),
		]), Color(facet_hi.r, facet_hi.g, facet_hi.b, 0.72 if done else 0.40))
		# Lead border.
		draw_polyline(_closed(shape), Color(0.025, 0.035, 0.085, 0.95), 1.6, true)
		if done:
			# Specular streak on each pane.
			draw_line(Vector2(x0 + col_w * 0.28, inner_top + 18.0),
				Vector2(x0 + col_w * 0.38, inner_bottom - 10.0),
				Color(1, 1, 1, 0.12), 0.8, true)

	# Horizontal lead saddle bars.
	for frac in [0.46, 0.74]:
		var f := float(frac)
		var yy := top + (inner_bottom - top) * f
		draw_line(Vector2(inner_l + 1.0, yy), Vector2(inner_r - 1.0, yy),
			Color(0.025, 0.035, 0.085, 0.78), 1.2, true)
		draw_line(Vector2(inner_l + 1.0, yy - 0.8), Vector2(inner_r - 1.0, yy - 0.8),
			Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.22 if done else 0.10), 0.5, true)

	# Central motif, unique per window number.
	var ccx := mid
	var ccy := top + (inner_bottom - top) * 0.58
	var motif_col := Color("#FFF6E2") if done else Color("#53628A")
	var accent_col := chapter_color.lightened(0.18) if done else Color("#3F4C70")
	_draw_motif(ccx, ccy, minf(col_w * 0.72, 19.0), level_index % 6, motif_col, accent_col)

	# Top jewel at the arch apex.
	draw_circle(Vector2(mid, top + 11.5), 3.0, accent_col if done else Color("#394667"))
	draw_circle(Vector2(mid - 0.8, top + 10.7), 1.1, Color(1, 1, 1, 0.60 if done else 0.12))

func _draw_motif(cx: float, cy: float, r: float, kind: int, col: Color, accent: Color) -> void:
	match kind:
		0:
			# Rose.
			for i in range(6):
				var a := float(i) * TAU / 6.0
				var p := Vector2(cx + cos(a) * r * 0.52, cy + sin(a) * r * 0.52)
				draw_circle(p, r * 0.34, Color(col.r, col.g, col.b, 0.82))
			draw_circle(Vector2(cx, cy), r * 0.30, accent)
			draw_circle(Vector2(cx, cy), r * 0.15, col)
		1:
			# Diamond.
			var d := PackedVector2Array([
				Vector2(cx, cy - r), Vector2(cx + r * 0.72, cy),
				Vector2(cx, cy + r), Vector2(cx - r * 0.72, cy),
			])
			draw_colored_polygon(d, Color(accent.r, accent.g, accent.b, 0.90))
			draw_polyline(_closed(d), Color(col.r, col.g, col.b, 0.85), 1.3, true)
			draw_circle(Vector2(cx, cy), r * 0.24, col)
		2:
			# Prism triangle with a split ray.
			var t := PackedVector2Array([
				Vector2(cx, cy - r), Vector2(cx + r * 0.86, cy + r * 0.72),
				Vector2(cx - r * 0.86, cy + r * 0.72),
			])
			draw_colored_polygon(t, Color(col.r, col.g, col.b, 0.22))
			draw_polyline(_closed(t), col, 1.6, true)
			draw_line(Vector2(cx, cy - r), Vector2(cx, cy + r * 0.45), accent, 1.6, true)
			draw_line(Vector2(cx, cy + r * 0.45), Vector2(cx - r * 0.50, cy + r * 0.66), Color("#FF5573"), 1.4, true)
			draw_line(Vector2(cx, cy + r * 0.45), Vector2(cx + r * 0.50, cy + r * 0.66), Color("#6495FF"), 1.4, true)
		3:
			# Sunburst.
			for i in range(8):
				var a2 := float(i) * TAU / 8.0
				draw_line(Vector2(cx, cy), Vector2(cx + cos(a2) * r, cy + sin(a2) * r), accent, 1.5, true)
			draw_circle(Vector2(cx, cy), r * 0.36, col)
			draw_circle(Vector2(cx, cy), r * 0.17, accent)
		4:
			# Quatrefoil.
			for i in range(4):
				var a3 := float(i) * TAU / 4.0 + PI / 4.0
				draw_circle(Vector2(cx + cos(a3) * r * 0.42, cy + sin(a3) * r * 0.42), r * 0.38, Color(col.r, col.g, col.b, 0.78))
			draw_circle(Vector2(cx, cy), r * 0.24, accent)
		_:
			# Crescent / lantern flame.
			draw_circle(Vector2(cx, cy), r * 0.78, Color(col.r, col.g, col.b, 0.28))
			draw_arc(Vector2(cx, cy), r * 0.70, -PI * 0.72, PI * 0.72, 20, col, 1.8, true)
			draw_circle(Vector2(cx, cy), r * 0.28, accent)

func _arch_points(left: float, right: float, top: float, bottom: float) -> PackedVector2Array:
	var mid := (left + right) * 0.5
	var span := right - left
	var spring := top + span * 0.34
	var pts := PackedVector2Array()
	pts.append(Vector2(left, bottom))
	pts.append(Vector2(left, spring))
	# Left shoulder to apex using a quadratic curve sampled evenly.
	for i in range(1, 11):
		var t := float(i) / 10.0
		var x := left + (mid - left) * t
		var y := spring + (top - spring) * pow(t, 1.65)
		pts.append(Vector2(x, y))
	# Right shoulder back down.
	for i in range(9, -1, -1):
		var t2 := float(i) / 10.0
		var x2 := mid + (right - mid) * (1.0 - t2)
		var y2 := spring + (top - spring) * pow(t2, 1.65)
		pts.append(Vector2(x2, y2))
	pts.append(Vector2(right, bottom))
	return pts

func _lancet_points(x0: float, x1: float, top: float, bottom: float) -> PackedVector2Array:
	var mid := (x0 + x1) * 0.5
	var span := x1 - x0
	var spring := top + span * 0.78
	var pts := PackedVector2Array()
	pts.append(Vector2(x0, bottom))
	pts.append(Vector2(x0, spring))
	for i in range(1, 7):
		var t := float(i) / 6.0
		pts.append(Vector2(x0 + (mid - x0) * t, spring + (top - spring) * t))
	for i in range(5, 0, -1):
		var t2 := float(i) / 6.0
		pts.append(Vector2(x1 - (x1 - mid) * t2, spring + (top - spring) * t2))
	pts.append(Vector2(x1, spring))
	pts.append(Vector2(x1, bottom))
	return pts

func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p)
	if out.size() > 0:
		out.append(out[0])
	return out

func _draw_centered(font: Font, text: String, font_size: float, baseline_y: float, width: float, color: Color) -> void:
	var tw := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(font_size))).x
	draw_string(font, Vector2((width - tw) * 0.5, baseline_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(font_size)), color)

func _fit_size(font: Font, text: String, start_size: float, min_size: float, max_w: float) -> float:
	var s := start_size
	while s > min_size:
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(s))).x <= max_w:
			return s
		s -= 0.5
	return min_size

func _draw_star_row(center: Vector2, earned: int) -> void:
	var gap := 12.0
	for i in range(3):
		var c := Vector2(center.x + (float(i) - 1.0) * gap, center.y)
		if i < earned:
			_draw_star(c, 5.2, Palette.GOLD)
			_draw_star(c + Vector2(-0.6, -0.6), 2.0, Color(1, 0.98, 0.90, 0.9))
		else:
			_draw_star(c, 5.0, Color(0.34, 0.40, 0.58, 0.70))

func _draw_star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a := -PI * 0.5 + float(i) * TAU / 10.0
		var rr := r if i % 2 == 0 else r * 0.43
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)