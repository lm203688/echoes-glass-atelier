extends Control
# Three hand-cut brass stars with pop animation.

const Palette = preload("res://scripts/palette.gd")
var stars := 0
var total := 3
var star_size := 14.0
var gap := 10.0
var _t := 0.0
var _pop: Array = [0.0, 0.0, 0.0]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_stars(n: int, animate: bool = false) -> void:
	var prev := stars
	stars = clampi(n, 0, total)
	if animate and stars > prev:
		for i in range(prev, stars):
			if i < _pop.size():
				_pop[i] = 1.0
	queue_redraw()

func _process(delta: float) -> void:
	var dirty := false
	_t += delta
	for i in range(_pop.size()):
		if float(_pop[i]) > 0.0:
			_pop[i] = maxf(0.0, float(_pop[i]) - delta * 2.4)
			dirty = true
	if dirty or stars > 0:
		queue_redraw()

func _draw() -> void:
	var n := total
	var r := star_size
	var step := r * 2.0 + gap
	var total_w := step * float(n - 1)
	var start_x := size.x * 0.5 - total_w * 0.5
	var cy := size.y * 0.5
	for i in range(n):
		var cx := start_x + float(i) * step
		var filled := i < stars
		var sc := 1.0 + 0.28 * float(_pop[i])
		var c := Vector2(cx, cy)
		if filled:
			for k in range(3):
				draw_circle(c, r * (1.25 - 0.22 * float(k)) * sc, Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, 0.09))
		_draw_star(c, r * sc, filled, i)
		# Tiny sparks on pop.
		if float(_pop[i]) > 0.0:
			var p := float(_pop[i])
			for k in range(6):
				var a := float(k) * TAU / 6.0
				var d := r * (1.4 + (1.0 - p) * 1.2)
				draw_circle(c + Vector2(cos(a), sin(a)) * d, 1.2, Color(1, 0.95, 0.75, p * 0.8))

func _draw_star(c: Vector2, r: float, filled: bool, idx: int) -> void:
	var pts := PackedVector2Array()
	for i in range(10):
		var a := -PI * 0.5 + float(i) * PI / 5.0
		var rad := r if i % 2 == 0 else r * 0.45
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	if filled:
		draw_colored_polygon(pts, Palette.GOLD)
		var inner := PackedVector2Array()
		for p in pts:
			inner.append(c + (p - c) * 0.62 + Vector2(-r * 0.08, -r * 0.08))
		draw_colored_polygon(inner, Color(1.0, 0.93, 0.72, 0.9))
		draw_polyline(PackedVector2Array(pts + PackedVector2Array([pts[0]])), Palette.BRASS_LIGHT, 1.1, true)
	else:
		draw_colored_polygon(pts, Color(0.16, 0.22, 0.40, 0.55))
		draw_polyline(PackedVector2Array(pts + PackedVector2Array([pts[0]])), Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.55), 1.2, true)
