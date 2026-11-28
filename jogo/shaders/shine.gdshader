shader_type canvas_item;
// brilho que passa na diagonal de tempos em tempos (cartões do menu); usa a posição no cartão, não a textura
uniform float period = 4.5;
uniform float offset = 0.0;
uniform vec2 size = vec2(320.0, 268.0);
varying vec2 lp;
void vertex() {
	lp = VERTEX / size;
}
void fragment() {
	vec4 c = COLOR;
	float t = fract((TIME + offset) / period) * 2.4 - 0.7;
	float d = (lp.x + lp.y * 0.45) - t;
	float band = smoothstep(0.08, 0.0, abs(d)) * 0.30 + smoothstep(0.018, 0.0, abs(d - 0.06)) * 0.2;
	band *= step(0.0, lp.x) * step(lp.x, 1.0) * step(0.0, lp.y) * step(lp.y, 1.0);
	c.rgb += vec3(1.0, 0.97, 0.88) * band * c.a;
	COLOR = c;
}
