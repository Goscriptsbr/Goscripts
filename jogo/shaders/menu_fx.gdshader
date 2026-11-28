shader_type canvas_item;
render_mode blend_add;
// Luz do menu: abajur de sinuca em cima do logo, poeira brilhando no ar e bolinhas de luz desfocadas
uniform vec2 lamp = vec2(0.40, 0.02);
uniform vec2 aspect = vec2(1.7778, 1.0);

float h1(float x) { return fract(sin(x * 91.7) * 43758.5453); }

void fragment() {
	vec2 uv = UV;
	vec2 p = (uv - lamp) * aspect;
	// cone de luz quente do abajur
	float cone = smoothstep(0.62, 0.0, abs(p.x) - p.y * 0.55) * smoothstep(0.0, 0.08, p.y) * smoothstep(1.05, 0.15, p.y);
	float halo = exp(-dot(p * vec2(1.0, 1.6), p * vec2(1.0, 1.6)) * 7.0);
	vec3 col = vec3(1.0, 0.82, 0.45) * (cone * 0.15 + halo * 0.30);
	// poeira dentro do cone
	vec2 g = uv * vec2(90.0, 50.0) + vec2(0.0, -TIME * 1.2);
	vec2 id = floor(g);
	float hh = fract(sin(dot(id, vec2(12.9, 78.2))) * 43758.5);
	vec2 f = fract(g) - vec2(0.5 + 0.3 * sin(hh * 40.0 + TIME), 0.5);
	float dust = step(0.965, hh) * smoothstep(0.12, 0.0, length(f)) * (0.5 + 0.5 * sin(TIME * 2.0 + hh * 30.0));
	col += vec3(1.0, 0.9, 0.7) * dust * cone * 1.6;
	// bolinhas de luz desfocadas subindo devagar
	for (int i = 0; i < 12; i++) {
		float fi = float(i);
		float sp = 0.012 + 0.02 * h1(fi + 3.0);
		vec2 c = vec2(h1(fi) , fract(1.0 - h1(fi + 7.0) - TIME * sp));
		c.x += 0.03 * sin(TIME * 0.3 + fi);
		float r = 0.025 + 0.05 * h1(fi + 11.0);
		float d = length((uv - c) * aspect);
		float b = smoothstep(r, r * 0.55, d) * (0.5 + 0.5 * sin(TIME * 0.8 + fi * 2.0));
		vec3 bc = mix(vec3(1.0, 0.75, 0.3), vec3(0.3, 0.9, 0.8), step(0.6, h1(fi + 19.0)));
		col += bc * b * 0.10;
	}
	COLOR = vec4(col, 1.0);
}
