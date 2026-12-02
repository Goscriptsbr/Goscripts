shader_type canvas_item;
// fita de luz das bordas da mesa animada na GPU: a geometria é montada uma vez só
// (UV.x = distância ao longo da borda ou nº da lâmpada; UV.y = camada) e aqui só muda a cor.
// Antes a CPU recalculava ~800 pedaços 30x por segundo, o que pesava em celular.
uniform int mode = 0; // 0 rainbow 1 neon 2 fire 3 ice 4 gold 5 electric 6 natal
uniform float t = 0.0;
varying vec2 dat;

void vertex() {
	dat = UV;
}

float hsh(float x) {
	return fract(sin(x * 127.1) * 43758.5453);
}

vec3 hsv(float h, float s, float v) {
	vec3 k = clamp(abs(mod(h * 6.0 + vec3(0.0, 4.0, 2.0), 6.0) - 3.0) - 1.0, 0.0, 1.0);
	return v * mix(vec3(1.0), k, s);
}

void fragment() {
	float s2 = dat.x;
	float layer = floor(dat.y + 0.5);
	vec4 c = vec4(1.0);
	if (mode == 6) {
		// cor de cada lâmpada vem fixa no vértice; aqui só o pisca
		float idx = s2;
		vec3 col = COLOR.rgb;
		float ph = mod(t * 1.6 - idx * 0.37, 3.0);
		float on = ph < 1.6 ? 1.0 : 0.25;
		on *= 0.75 + 0.25 * sin(t * 9.0 + idx);
		if (layer < 0.5) c = vec4(0.05, 0.25, 0.1, 0.9);
		else if (layer < 1.5) c = vec4(col, 0.22 * on);
		else if (layer < 2.5) c = vec4(col * on + 0.1, 1.0);
		else c = vec4(1.0, 1.0, 1.0, 0.8 * on);
		COLOR = vec4(c.rgb, c.a * COLOR.a);
	} else {
		vec3 col = vec3(1.0);
		float a = 1.0;
		float pulse = 1.0;
		if (mode == 0) {
			pulse = 0.55 + 0.45 * sin(s2 * 0.035 - t * 6.0);
			col = hsv(fract(s2 / 520.0 - t * 0.22), 0.85, 1.0);
			a = 0.9 * pulse;
		} else if (mode == 1) {
			pulse = 0.5 + 0.5 * pow(0.5 + 0.5 * sin(s2 * 0.02 - t * 4.0), 3.0);
			col = vec3(0.1, 0.9, 1.0);
			a = 0.9 * pulse;
		} else if (mode == 2) {
			float fl = hsh(floor(s2 / 12.0) * 1.3 + floor(t * 10.0));
			pulse = 0.45 + 0.55 * (0.5 + 0.5 * sin(s2 * 0.05 + t * 7.0)) * (0.6 + 0.4 * fl);
			col = vec3(1.0, 0.35 + 0.45 * fl, 0.05);
			a = 0.9 * pulse;
		} else if (mode == 3) {
			pulse = 0.5 + 0.5 * sin(s2 * 0.02 - t * 2.0);
			float gl = pow(max(0.0, sin(s2 * 0.013 - t * 3.0)), 18.0);
			col = vec3(0.6 + 0.4 * gl, 0.9 + 0.1 * gl, 1.0);
			a = 0.55 + 0.4 * pulse;
		} else if (mode == 4) {
			float ch = fract(s2 / 60.0 - t * 1.5);
			pulse = 0.35 + 0.65 * smoothstep(0.75, 1.0, ch);
			col = vec3(1.0, 0.82, 0.3);
			a = 0.9 * pulse;
		} else {
			float on = hsh(floor(s2 / 36.0) + floor(t * 14.0) * 7.7);
			pulse = 0.25 + (on > 0.78 ? 0.75 : 0.0);
			col = vec3(0.45, 0.85, 1.0);
			a = 0.9 * pulse;
		}
		if (layer < 0.5) c = vec4(col, 0.16 * pulse);
		else if (layer < 1.5) c = vec4(col, 0.32 * pulse);
		else c = vec4(col + (vec3(1.0) - col) * 0.3, a);
		COLOR = c * COLOR;
	}
}
