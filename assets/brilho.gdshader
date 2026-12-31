shader_type canvas_item;
// faixa de luz que passa por todas as pedras, na diagonal
varying vec2 mundo;

void vertex() {
	mundo = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float f = fract((mundo.x + mundo.y * 0.6) / 2600.0 - TIME * 0.16);
	float luz = smoothstep(0.0, 0.02, f) * (1.0 - smoothstep(0.02, 0.05, f));
	COLOR.rgb += vec3(1.0, 0.97, 0.85) * luz * 0.45;
}
