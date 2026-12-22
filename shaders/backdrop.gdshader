shader_type canvas_item;

uniform vec4 top_color : source_color = vec4(0.024, 0.039, 0.086, 1.0);
uniform vec4 bottom_color : source_color = vec4(0.055, 0.086, 0.176, 1.0);
uniform vec4 glow_color : source_color = vec4(0.24, 0.34, 0.62, 1.0);
uniform vec4 accent_color : source_color = vec4(0.78, 0.65, 0.42, 1.0);
uniform float glow_strength = 0.42;
uniform float reduce_motion = 0.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * (1.0 - reduce_motion);
	vec3 col = mix(top_color.rgb, bottom_color.rgb, smoothstep(0.0, 1.0, uv.y));
	// Soft luminous heart behind the window.
	vec2 p = uv - vec2(0.5, 0.43);
	p.x *= 0.62;
	float glow = exp(-dot(p, p) * 3.4);
	col += glow_color.rgb * glow * glow_strength;
	// Faint diagonal shafts as if moonlight passed old glass.
	float phase = uv.x * 9.0 + uv.y * 2.3 + 0.32 * sin(t * 0.11);
	float shaft = pow(0.5 + 0.5 * sin(phase), 9.0);
	col += accent_color.rgb * shaft * (0.10 + 0.04 * sin(t * 0.17 + uv.y * 5.0)) * (1.0 - uv.y * 0.55);
	// Second, cooler shaft.
	float shaft2 = pow(0.5 + 0.5 * sin(uv.x * 5.0 - uv.y * 1.7 + 1.8 + 0.2 * sin(t * 0.09)), 12.0);
	col += vec3(0.34, 0.45, 0.78) * shaft2 * 0.08;
	// Side and bottom falloff.
	float vx = smoothstep(0.82, 0.28, abs(uv.x - 0.5));
	col *= 0.68 + 0.32 * vx;
	col *= 1.0 - 0.16 * smoothstep(0.62, 1.0, uv.y);
	// Dust motes / far stars.
	vec2 cell = floor(uv * vec2(110.0, 196.0));
	float n = hash(cell);
	float tw = 0.55 + 0.45 * sin(t * 1.3 + n * 41.0);
	col += vec3(0.95, 0.88, 0.72) * step(0.9945, n) * tw * 0.55;
	// Fine grain.
	col += (hash(uv * vec2(480.0, 840.0) + floor(t * 8.0)) - 0.5) * 0.018;
	COLOR = vec4(col, 1.0);
}
