extends Control
# Procedural stained-glass rose window used on the title, ending and result modal.

const Palette = preload("res://scripts/palette.gd")

var t := 0.0
var reduce_motion := false
var pulse := 0.0
var halo_scale := 1.0
var _spark_phase := 0.0

const PETAL_COLORS := [
	Color("#FF5573"), Color("#F2B45E"), Color("#41E0A6"), Color("#6495FF"),
	Color("#B891FF"), Color("#FFD37A"), Color("#FF5573"), Color("#41E0A6"),
	Color("#6495FF"), Color("#F2B45E"), Color("#B891FF"), Color("#FFD37A"),
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(delta: float) -> void:
	if not reduce_motion:
		t += delta
	pulse = maxf(0.0, pulse - delta * 1.2)
	queue_redraw()

func burst() -> void:
	pulse = 1.0

func _draw() -> void:
	var c := size * 0.5
	var r := minf(size.x, size.y) * 0.47
	var slow := 0.0 if reduce_motion else t
	var breathe := 0.5 + 0.5 * sin(slow * 0.9)
	var glow_col := Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, (0.10 + 0.04 * breathe + 0.15 * pulse) * halo_scale)
	# Outer atmospheric halo.
	for i in range(7):
		var rr := r * (1.05 + 0.10 * float(i))
		draw_circle(c, rr, Color(glow_col.r, glow_col.g, glow_col.b, glow_col.a * (1.0 - float(i) / 8.0) * 0.5))
	# Rotating light rays.
	var ray_count := 24
	for i in range(ray_count):
		var a := float(i) * TAU / float(ray_count) + slow * 0.035
		var len_r := r * (1.12 + 0.12 * sin(slow * 0.6 + i * 1.7))
		var w := 0.035 if i % 2 == 0 else 0.018
		var p1 := c + Vector2(cos(a - w), sin(a - w)) * r * 0.9
		var p2 := c + Vector2(cos(a), sin(a)) * len_r
		var p3 := c + Vector2(cos(a + w), sin(a + w)) * r * 0.9
		draw_colored_polygon(PackedVector2Array([p1, p2, p3]), Color(Palette.GOLD.r, Palette.GOLD.g, Palette.GOLD.b, (0.05 if i % 2 == 0 else 0.03) * (0.7 + 0.3 * breathe) * halo_scale))
	# Outer brass ring with shadow.
	draw_arc(c, r, 0, TAU, 96, Color(0.02, 0.03, 0.07, 0.75), 10.0, true)
	draw_arc(c, r, 0, TAU, 96, Palette.BRASS_DARK, 6.0, true)
	draw_arc(c, r - 2.0, 0, TAU, 96, Palette.BRASS, 2.0, true)
	draw_arc(c, r - 5.5, 0, TAU, 96, Palette.BRASS_LIGHT, 0.9, true)
	# Outer petal ring: 12 leaded petals.
	for i in range(12):
		var base_a := float(i) * TAU / 12.0 - PI * 0.5 + slow * 0.018
		var col: Color = PETAL_COLORS[i]
		_petal(c, r * 0.56, r * 0.92, base_a, 0.205, col, 0.88 + 0.04 * breathe, 0.96)
		# Small jewel bead at outer tip.
		var tip := c + Vector2(cos(base_a), sin(base_a)) * r * 0.86
		draw_circle(tip, 2.1, Color(1, 0.95, 0.85, 0.8))
	# Scalloped lead separators.
	for i in range(12):
		var a := float(i) * TAU / 12.0 - PI * 0.5 + slow * 0.018 + PI / 12.0
		var q1 := c + Vector2(cos(a), sin(a)) * r * 0.54
		var q2 := c + Vector2(cos(a), sin(a)) * r * 0.96
		draw_line(q1, q2, Color(0.04, 0.05, 0.10, 0.85), 2.0, true)
		draw_line(q1, q2, Color(Palette.BRASS.r, Palette.BRASS.g, Palette.BRASS.b, 0.55), 0.8, true)
	# Middle ring.
	draw_circle(c, r * 0.55, Color("#0A1024"))
	draw_arc(c, r * 0.55, 0, TAU, 72, Palette.BRASS_DARK, 5.0, true)
	draw_arc(c, r * 0.55 - 1.8, 0, TAU, 72, Palette.BRASS, 1.6, true)
	# Inner 8-point star petals.
	for i in range(8):
		var a := float(i) * TAU / 8.0 + PI / 8.0 - slow * 0.03
		var col2: Color = [Color("#FFF6E2"), Color("#FFD37A"), Color("#B891FF"), Color("#6495FF")][i % 4]
		_petal(c, r * 0.12, r * 0.52, a, 0.19, col2, 0.92, 0.98)
	# Inner brass ring.
	draw_arc(c, r * 0.20, 0, TAU, 48, Palette.BRASS_DARK, 3.2, true)
	draw_arc(c, r * 0.20, 0, TAU, 48, Palette.BRASS_LIGHT, 1.0, true)
	# Heart of light.
	for i in range(5):
		draw_circle(c, r * (0.19 - float(i) * 0.032), Color(1.0, 0.96, 0.84, 0.08 + 0.03 * breathe))
	draw_circle(c, r * 0.095, Color("#FFF8E8"))
	draw_circle(c + Vector2(-r * 0.02, -r * 0.02), r * 0.045, Color(1, 1, 1, 0.95))
	# Shimmering highlights.
	for i in range(18):
		var ang := float(i) * 2.39996 + slow * 0.07
		var dist := r * (0.18 + 0.70 * fmod(float(i) * 0.381 + 0.11, 1.0))
		var pos := c + Vector2(cos(ang), sin(ang)) * dist
		var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(slow * 1.7 + i * 2.1))
		draw_circle(pos, 1.25, Color(1, 0.93, 0.78, 0.24 + 0.35 * tw))
	# Pulse burst ring.
	if pulse > 0.0:
		var rr2 := r * (1.0 + (1.0 - pulse) * 0.35)
		draw_arc(c, rr2, 0, TAU, 80, Color(1.0, 0.86, 0.55, pulse * 0.65), 3.0, true)

func _petal(c: Vector2, r0: float, r1: float, angle: float, half_w: float, col: Color, bright: float, alpha: float) -> void:
	var dir := Vector2(cos(angle), sin(angle))
	var nrm := Vector2(-dir.y, dir.x)
	var p_in := c + dir * r0
	var p_tip := c + dir * r1
	var p_l := c + dir * lerpf(r0, r1, 0.42) + nrm * half_w * r1
	var p_r := c + dir * lerpf(r0, r1, 0.42) - nrm * half_w * r1
	var c_in := Color(col.r * 1.12, col.g * 1.12, col.b * 1.12, alpha).clamp()
	var c_mid := Color(col.r, col.g, col.b, alpha * 0.95)
	var c_tip := Color(col.r * 0.72, col.g * 0.72, col.b * 0.78, alpha * 0.92)
	# Two lit facets with a soft central ridge.
	draw_polygon(PackedVector2Array([p_in, p_l, p_tip]), PackedColorArray([c_in, c_mid, c_tip]))
	draw_polygon(PackedVector2Array([p_in, p_tip, p_r]), PackedColorArray([c_in, c_tip, c_mid.lightened(0.08)]))
	# Lead outline.
	var outline := PackedVector2Array([p_in, p_l, p_tip, p_r, p_in])
	draw_polyline(outline, Color(0.03, 0.04, 0.08, 0.78), 1.25, true)
	# Bright specular ridge.
	draw_line(p_in, p_tip, Color(1, 1, 1, 0.16 * bright), 0.8, true)
