shader_type canvas_item;
uniform float strength = 0.55;
void fragment() {
	vec2 q = UV - 0.5;
	float v = smoothstep(0.35, 0.85, length(q * vec2(1.0, 1.25)));
	COLOR = vec4(0.0, 0.0, 0.0, v * strength);
}
