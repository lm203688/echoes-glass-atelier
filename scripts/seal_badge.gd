extends Control
# Small wax-seal style chapter medal. Earned when every window in a chapter holds 3 stars.

const Palette = preload("res://scripts/palette.gd")

var earned := false
var accent := Palette.GOLD
var seal_size := 30.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(seal_size, seal_size)

func set_earned(value: bool, new_accent: Color = Palette.GOLD) -> void:
	earned = value
	accent = new_accent
	queue_redraw()

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.44
	if earned:
		for i in range(3):
			draw_circle(c, r * (1.0 + 0.16 * float(i + 1)), Color(accent.r, accent.g, accent.b, 0.10 - 0.025 * float(i)))
		var pts := PackedVector2Array()
		for i in range(24):
			var a := float(i) * TAU / 24.0 - PI * 0.5
			var rr := r if i % 3 == 0 else r * 0.88
			pts.append(c + Vector2(cos(a), sin(a)) * rr)
		draw_colored_polygon(pts, Color("#D7A950"))
		var inner := PackedVector2Array()
		for i in range(24):
			var a2 := float(i) * TAU / 24.0 - PI * 0.5
			var rr2 := r * 0.76 if i % 2 == 0 else r * 0.68
			inner.append(c + Vector2(cos(a2), sin(a2)) * rr2)
		draw_colored_polygon(inner, Color("#0A1024"))
		draw_arc(c, r * 0.66, 0, TAU, 36, Color(Palette.BRASS_LIGHT.r, Palette.BRASS_LIGHT.g, Palette.BRASS_LIGHT.b, 0.85), 1.2, true)
		_draw_star(c, r * 0.46, Palette.GOLD)
		_draw_star(c + Vector2(-r * 0.06, -r * 0.07), r * 0.18, Color("#FFF8E8"))
		# Tiny side studs.
		for side in [-1.0, 1.0]:
			draw_circle(c + Vector2(side * r * 0.56, r * 0.42), r * 0.07, Palette.BRASS_LIGHT)
	else:
		draw_circle(c, r * 0.88, Color(0.12, 0.16, 0.28, 0.72))
		draw_arc(c, r * 0.88, 0, TAU, 36, Color(0.45, 0.52, 0.70, 0.40), 1.2, true)
		_draw_star(c, r * 0.40, Color(0.40, 0.46, 0.64, 0.55))

func _draw_star(c: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a := -PI * 0.5 + float(i) * TAU / 10.0
		var rr := r if i % 2 == 0 else r * 0.44
		pts.append(c + Vector2(cos(a), sin(a)) * rr)
	draw_colored_polygon(pts, col)