extends Control
# Small didactic vignettes for the How To Play legend.

const Palette = preload("res://scripts/palette.gd")
var kind := "mirror"
var _t := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(92, 62)

func _process(delta: float) -> void:
	_t += delta
	queue_redraw()

func _draw() -> void:
	var r := Rect2(1, 1, size.x - 2, size.y - 2)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#0B1329")
	sb.corner_radius_top_left = 10
	sb.corner_radius_top_right = 10
	sb.corner_radius_bottom_left = 10
	sb.corner_radius_bottom_right = 10
	sb.border_color = Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.35)
	sb.border_width_left = 1
	sb.border_width_right = 1
	sb.border_width_top = 1
	sb.border_width_bottom = 1
	draw_style_box(sb, r)
	var w := size.x
	var h := size.y
	match kind:
		"mirror":
			_beam(Vector2(10, h * 0.70), Vector2(w * 0.52, h * 0.70), Palette.WHITE_LIGHT)
			_beam(Vector2(w * 0.52, h * 0.70), Vector2(w * 0.52, 10), Palette.WHITE_LIGHT)
			_diamond(Vector2(w * 0.52, h * 0.70), 11, true)
		"prism":
			_beam(Vector2(9, h * 0.5), Vector2(w * 0.45, h * 0.5), Palette.WHITE_LIGHT)
			_beam(Vector2(w * 0.45, h * 0.5), Vector2(w * 0.45, 9), Palette.CRIMSON)
			_beam(Vector2(w * 0.45, h * 0.5), Vector2(w - 9, h * 0.5), Palette.EMERALD)
			_beam(Vector2(w * 0.45, h * 0.5), Vector2(w * 0.45, h - 9), Palette.SAPPHIRE)
			_crystal(Vector2(w * 0.45, h * 0.5), 11)
		"filter":
			_beam(Vector2(9, h * 0.5), Vector2(w - 17, h * 0.5), Palette.SAPPHIRE)
			_beam(Vector2(w - 17, h * 0.5), Vector2(w - 8, h * 0.5), Palette.CRIMSON)
			var c := Vector2(w - 17, h * 0.5)
			draw_rect(Rect2(c - Vector2(7, 12), Vector2(14, 24)), Color(Palette.CRIMSON.r, Palette.CRIMSON.g, Palette.CRIMSON.b, 0.5))
			draw_rect(Rect2(c - Vector2(7, 12), Vector2(14, 24)), Palette.CRIMSON, false, 1.4)
		"lantern":
			_beam(Vector2(9, h * 0.5), Vector2(w * 0.62, h * 0.5), Palette.EMERALD)
			var c2 := Vector2(w * 0.68, h * 0.5)
			for i in range(3):
				draw_circle(c2, 15 - i * 3, Color(Palette.EMERALD.r, Palette.EMERALD.g, Palette.EMERALD.b, 0.18 + 0.1 * i))
			draw_arc(c2, 13, 0, TAU, 24, Palette.BRASS_LIGHT, 2.0, true)
			draw_circle(c2, 5, Color("#FFF6E2"))
		_:
			pass

func _beam(a: Vector2, b: Vector2, col: Color) -> void:
	draw_line(a, b, Color(col.r, col.g, col.b, 0.16), 10.0, true)
	draw_line(a, b, Color(col.r, col.g, col.b, 0.95), 2.4, true)
	draw_line(a, b, Color(1, 1, 1, 0.65), 0.9, true)

func _diamond(c: Vector2, s: float, slash: bool) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s, 0), c + Vector2(0, s), c + Vector2(-s, 0)])
	draw_colored_polygon(pts, Color("#13234A"))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]]), Palette.BRASS, 1.6, true)
	draw_line(c + Vector2(-s * 0.5, s * 0.5), c + Vector2(s * 0.5, -s * 0.5), Color(0.9, 0.96, 1.0, 0.95), 2.2, true)

func _crystal(c: Vector2, s: float) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.8, s * 0.6), c + Vector2(-s * 0.8, s * 0.6)])
	draw_colored_polygon(pts, Color(0.55, 0.52, 0.92, 0.85))
	draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Palette.BRASS_LIGHT, 1.4, true)
	draw_circle(c, 2.2, Color("#FFF6E2"))
