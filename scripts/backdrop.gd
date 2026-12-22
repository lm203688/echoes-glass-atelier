extends ColorRect
# Animated deep-night atelier backdrop driven by a small canvas shader.

const Palette = preload("res://scripts/palette.gd")

var chapter := 0
var hc := false
var reduce_motion := false
var _mat: ShaderMaterial

const ACCENTS := [
	Color("#C7A56A"),
	Color("#B891FF"),
	Color("#FFD37A"),
	Color("#F2B45E"),
	Color("#4ED1C7"),
	Color("#FF8FA3"),
]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/backdrop.gdshader")
	material = _mat
	_apply()

func set_chapter(index: int) -> void:
	chapter = clampi(index, 0, ACCENTS.size() - 1)
	_apply()

func set_accessibility(high_contrast: bool, motion_reduced: bool) -> void:
	hc = high_contrast
	reduce_motion = motion_reduced
	_apply()

func _apply() -> void:
	if _mat == null:
		return
	var accent: Color = ACCENTS[chapter]
	if hc:
		_mat.set_shader_parameter("top_color", Color("#03050C"))
		_mat.set_shader_parameter("bottom_color", Color("#091226"))
		_mat.set_shader_parameter("glow_color", Color("#2E4276"))
		_mat.set_shader_parameter("glow_strength", 0.3)
	else:
		_mat.set_shader_parameter("top_color", Color("#060A18"))
		_mat.set_shader_parameter("bottom_color", Color("#0D1733"))
		_mat.set_shader_parameter("glow_color", Color("#223766"))
		_mat.set_shader_parameter("glow_strength", 0.42)
	_mat.set_shader_parameter("accent_color", accent)
	_mat.set_shader_parameter("reduce_motion", 1.0 if reduce_motion else 0.0)
