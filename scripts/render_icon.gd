extends SceneTree
# Renders the 1024×1024 App icon from the in-game rose-window artwork.
const TitleArtScript = preload("res://scripts/title_art.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets")
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.transparent_bg = false
	root.add_child(vp)

	var bg := ColorRect.new()
	bg.size = Vector2(1024, 1024)
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = UV - vec2(0.5, 0.47);
	float d = length(p * vec2(1.0, 1.06));
	vec3 inner = vec3(0.075, 0.125, 0.300);
	vec3 outer = vec3(0.012, 0.022, 0.062);
	vec3 col = mix(inner, outer, smoothstep(0.05, 0.72, d));
	float glow = smoothstep(0.42, 0.0, d);
	col += vec3(0.16, 0.13, 0.07) * glow * 0.32;
	float grain = fract(sin(dot(FRAGCOORD.xy, vec2(12.9898, 78.233))) * 43758.5453) - 0.5;
	col += vec3(grain * 0.018);
	COLOR = vec4(col, 1.0);
}
"""
	mat.shader = sh
	bg.material = mat
	vp.add_child(bg)

	var art := TitleArtScript.new()
	art.position = Vector2(88, 88)
	art.size = Vector2(848, 848)
	art.reduce_motion = true
	art.pulse = 0.0
	art.halo_scale = 0.28
	vp.add_child(art)

	for i in range(6):
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	if img == null:
		print("ICON FAIL: no image")
		quit(1)
		return
	img.convert(Image.FORMAT_RGB8)
	var out_path := "res://assets/icon.png"
	var err := img.save_png(out_path)
	print("ICON %s -> %s (%dx%d)" % ["OK" if err == OK else "FAIL", ProjectSettings.globalize_path(out_path), img.get_width(), img.get_height()])
	quit(0 if err == OK else 1)