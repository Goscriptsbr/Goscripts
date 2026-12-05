shader_type canvas_item;
// Tacos do mês: arte no taco inteiro, animada e com brilho em volta.
// theme: 11 neon, 12 jade, 13 supernova, 14 rosa negra, 15 anjo, 16 buraco negro, 17 zeus, 18 infinito (tacos ELITE)
// theme: 19 coração da jaque, 20 alvinegro do deto, 21 oceano abissal, 22 floresta encantada, 23 chama azul (ELITE)
// theme: 0 fênix, 1 trovão, 2 samurai, 3 lobo da lua, 4 tsunami, 5 esmeralda, 6 vulcão, 7 aurora, 8 pedro, 9 cometa, 10 imperador

uniform int theme = 0;
uniform float pad = 2.2;     // altura do retângulo / altura do corpo do taco (sobra = brilho)
uniform float ulen = 66.0;   // comprimento do taco / meia-altura, para os desenhos não ficarem esticados
uniform vec4 glow : source_color = vec4(1.0, 0.5, 0.1, 1.0);
uniform vec4 shaft : source_color = vec4(0.95, 0.88, 0.7, 1.0);
uniform vec4 ring : source_color = vec4(0.95, 0.78, 0.3, 1.0);

float hash(float x) { return fract(sin(x * 127.1) * 43758.5453); }
float hash2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), f.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vnoise(p) * 0.6 + vnoise(p * 2.1 + 7.3) * 0.28 + vnoise(p * 4.3 + 3.1) * 0.12; }
float tri(float x) { return abs(fract(x) - 0.5) * 2.0; }
vec3 hue(float h) { return 0.5 + 0.5 * cos(6.2831 * (h + vec3(0.0, 0.33, 0.67))); }

float twinkle(vec2 p, float dens, float t) {
	vec2 c = floor(p);
	float h = hash2(c);
	if (h < 1.0 - dens) { return 0.0; }
	vec2 o = vec2(hash2(c + 3.1), hash2(c + 7.7)) * 0.6 + 0.2;
	vec2 d = abs(fract(p) - o);
	float s = 0.5 + 0.5 * sin(t * 3.0 + h * 40.0);
	float star = max(smoothstep(0.09, 0.0, d.x) * smoothstep(0.35, 0.0, d.y), smoothstep(0.09, 0.0, d.y) * smoothstep(0.35, 0.0, d.x));
	return star * s + smoothstep(0.18, 0.0, length(d)) * s;
}

// dígito de 7 segmentos (p em [-0.5,0.5]x[-0.8,0.8])
float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}
float digit(vec2 p, int d) {
	// segmentos: a topo, b dir-cima, c dir-baixo, d base, e esq-baixo, f esq-cima, g meio
	int m[10] = int[](63, 6, 91, 79, 102, 109, 125, 7, 127, 111);
	int k = m[d];
	float r = 9.0;
	vec2 qA = vec2(-0.32, 0.62);
	vec2 qB = vec2(0.32, 0.62);
	vec2 qC = vec2(0.32, 0.0);
	vec2 qD = vec2(0.32, -0.62);
	vec2 qE = vec2(-0.32, -0.62);
	vec2 qF = vec2(-0.32, 0.0);
	if ((k & 1) != 0) { r = min(r, seg(p, qA, qB)); }
	if ((k & 2) != 0) { r = min(r, seg(p, qB, qC)); }
	if ((k & 4) != 0) { r = min(r, seg(p, qC, qD)); }
	if ((k & 8) != 0) { r = min(r, seg(p, qD, qE)); }
	if ((k & 16) != 0) { r = min(r, seg(p, qE, qF)); }
	if ((k & 32) != 0) { r = min(r, seg(p, qF, qA)); }
	if ((k & 64) != 0) { r = min(r, seg(p, qF, qC)); }
	return r;
}
float symbol(vec2 p, int s) {
	if (s == 0) { return min(seg(p, vec2(-0.32, 0.0), vec2(0.32, 0.0)), seg(p, vec2(0.0, -0.32), vec2(0.0, 0.32))); }
	if (s == 1) { return min(seg(p, vec2(-0.28, -0.28), vec2(0.28, 0.28)), seg(p, vec2(-0.28, 0.28), vec2(0.28, -0.28))); }
	if (s == 2) { return min(seg(p, vec2(-0.32, 0.14), vec2(0.32, 0.14)), seg(p, vec2(-0.32, -0.14), vec2(0.32, -0.14))); }
	// pi
	return min(seg(p, vec2(-0.4, 0.5), vec2(0.4, 0.5)), min(seg(p, vec2(-0.18, 0.5), vec2(-0.24, -0.6)), seg(p, vec2(0.2, 0.5), vec2(0.22, -0.6))));
}

// escamas (penas / cobra): retorna x = borda, y = posição dentro da escama
vec2 scales(vec2 p) {
	vec2 q = vec2(p.x * 1.1, p.y * 1.5);
	float row = floor(q.y);
	q.x += mod(row, 2.0) * 0.5;
	vec2 f = fract(q) - vec2(0.5, 0.0);
	float r = length(f);
	return vec2(smoothstep(0.08, 0.0, abs(r - 0.55)), r);
}

// ---------- tacos ELITE ----------
float lemni(vec2 q, float a) {
	// distância aproximada até o símbolo do infinito (lemniscata)
	float v = dot(q, q) * dot(q, q) - a * a * (q.x * q.x - q.y * q.y);
	return abs(v) / (a * a * 2.2 * max(length(q), 0.2));
}


float dot2(vec2 v) { return dot(v, v); }
// coração (distância com sinal; p ~ [-1,1], ponta para baixo)
float sdHeart(vec2 p) {
	p.x = abs(p.x);
	if (p.y + p.x > 1.0) { return sqrt(dot2(p - vec2(0.25, 0.75))) - sqrt(2.0) / 4.0; }
	return sqrt(min(dot2(p - vec2(0.0, 1.0)), dot2(p - 0.5 * max(p.x + p.y, 0.0)))) * sign(p.x - p.y);
}
float sdPentagon(vec2 p, float r) {
	const vec3 k = vec3(0.809016994, 0.587785252, 0.726542528);
	p.x = abs(p.x);
	p -= 2.0 * min(dot(vec2(-k.x, k.y), p), 0.0) * vec2(-k.x, k.y);
	p -= 2.0 * min(dot(vec2(k.x, k.y), p), 0.0) * vec2(k.x, k.y);
	p -= vec2(clamp(p.x, -r * k.z, r * k.z), r);
	return length(p) * sign(p.y);
}
mat2 rot2(float a) { float c = cos(a); float s = sin(a); return mat2(vec2(c, s), vec2(-s, c)); }
// bola de futebol vista de frente: branca com gomos pretos (pentágono no meio + pedaços em volta)
vec3 soccer(vec2 q, float rr, float spin, out float m) {
	float r = length(q);
	m = smoothstep(rr, rr - 0.04, r);
	vec2 b = rot2(spin) * (q / rr);
	float pc = sdPentagon(b * vec2(1.0, -1.0), 0.28);
	float dark = smoothstep(0.02, -0.02, pc);
	for (int i = 0; i < 5; i++) {
		float a = float(i) * 1.2566 + 1.5708;
		vec2 o = vec2(cos(a), sin(a)) * 0.92;
		dark = max(dark, smoothstep(0.02, -0.02, sdPentagon(rot2(-a + 1.5708) * (b - o) * vec2(1.0, 1.0), 0.26)));
	}
	float seams = 0.0;
	for (int i = 0; i < 5; i++) {
		float a = float(i) * 1.2566 + 1.5708;
		vec2 dir = vec2(cos(a), sin(a));
		float along = dot(b, dir);
		float side = abs(dot(b, vec2(-dir.y, dir.x)));
		seams = max(seams, smoothstep(0.03, 0.0, side) * step(0.3, along) * step(along, 0.7));
	}
	vec3 c = mix(vec3(0.97), vec3(0.06), dark);
	c = mix(c, vec3(0.35), seams * (1.0 - dark));
	c *= 0.75 + 0.35 * (1.0 - r / rr) + 0.15 * smoothstep(0.5, 0.0, length(q / rr - vec2(-0.35, 0.4)));
	return c;
}

vec3 art2(int th, vec2 P, float t, out float e) {
	vec3 c = vec3(0.0);
	e = 0.0;
	if (th == 11) {
		// NEON CYBER: grade retrô andando, linha de varredura e falhas de tela
		c = mix(vec3(0.05, 0.0, 0.12), vec3(0.2, 0.0, 0.3), 0.5 + 0.5 * P.y);
		float gx = smoothstep(0.07, 0.0, abs(fract(P.x * 0.7 - t * 0.9) - 0.5) - 0.43);
		float gy = smoothstep(0.06, 0.0, abs(fract(P.y * 2.0 + 0.5) - 0.5) - 0.44);
		c += vec3(1.0, 0.2, 0.85) * gx * 0.9 + vec3(0.2, 0.9, 1.0) * gy * 0.55;
		vec2 sc = vec2(mod(P.x, 5.0) - 2.5, P.y + 0.15);
		float sun = smoothstep(0.75, 0.7, length(sc * vec2(0.9, 1.0))) * step(0.0, sin(P.y * 18.0 + t * 2.0) + 0.3 + P.y);
		c = mix(c, mix(vec3(1.0, 0.85, 0.2), vec3(1.0, 0.2, 0.6), 0.5 - P.y * 0.6), sun);
		float scan = smoothstep(0.08, 0.0, abs(fract(P.x * 0.05 - t * 0.35) - 0.5) - 0.46);
		float gseed = floor(t * 7.0);
		float gb = step(0.9, hash(floor(P.x * 1.3) + gseed * 3.1)) * step(abs(P.y - (hash(gseed + floor(P.x)) * 1.6 - 0.8)), 0.15);
		c = mix(c, vec3(0.3, 1.0, 1.0), gb * 0.8);
		c += vec3(1.0) * scan * 0.5;
		e = gx * 0.8 + gy * 0.4 + sun * 0.5 + gb * 0.5 + scan * 0.5;
	} else if (th == 12) {
		// SERPENTE DE JADE: mármore de jade com escamas e uma serpente dourada ondulando
		float n = fbm(P * vec2(0.5, 1.6) + vec2(0.0, t * 0.05));
		c = mix(vec3(0.01, 0.22, 0.13), vec3(0.25, 0.7, 0.45), n);
		c += vec3(0.5, 1.0, 0.75) * smoothstep(0.05, 0.0, abs(fbm(P * vec2(0.9, 2.4)) - 0.55)) * 0.35;
		vec2 sc2 = scales(P * 1.4);
		c = mix(c, vec3(0.55, 1.0, 0.75), sc2.x * 0.35);
		float y = 0.5 * sin(P.x * 0.65 - t * 1.4);
		float d = abs(P.y - y);
		float body = smoothstep(0.32, 0.24, d);
		float belly = fract(P.x * 1.6 - t * 0.89);
		vec3 sk = mix(vec3(0.75, 0.52, 0.08), vec3(1.0, 0.9, 0.45), smoothstep(0.24, 0.0, d));
		sk = mix(sk, vec3(0.1, 0.25, 0.08), smoothstep(0.1, 0.0, abs(belly - 0.5) - 0.3) * smoothstep(0.1, 0.18, d) * 0.7);
		c = mix(c, sk, body);
		float shine = smoothstep(0.06, 0.0, abs(P.y - y + 0.12)) * body;
		c += vec3(1.0, 0.95, 0.7) * shine * 0.6;
		e = body * 0.3 + shine * 0.6 + sc2.x * 0.15;
	} else if (th == 13) {
		// SUPERNOVA: núcleos explodindo, raios, ondas de choque e nuvens de gás
		c = mix(vec3(0.04, 0.0, 0.1), vec3(0.5, 0.08, 0.45), fbm(P * vec2(0.45, 1.3) + vec2(t * 0.15, 0.0)));
		c += vec3(1.0, 0.45, 0.1) * smoothstep(0.55, 0.9, fbm(P * vec2(0.7, 1.8) - vec2(t * 0.25, 0.0))) * 0.7;
		float cell = floor(P.x / 4.2);
		vec2 lc = vec2(mod(P.x, 4.2) - 2.1, P.y);
		float r = length(lc);
		float pulse = 0.75 + 0.35 * sin(t * 4.0 + cell * 2.0);
		float core = exp(-r * r * 7.0) * pulse;
		float a = atan(lc.y, lc.x);
		float rays = pow(abs(cos(a * 5.0 + t * 0.8 + cell)), 24.0) * exp(-r * 1.1) * pulse;
		float wave = smoothstep(0.08, 0.0, abs(r - fract(t * 0.45 + hash(cell)) * 2.4)) * (1.0 - fract(t * 0.45 + hash(cell)));
		c += vec3(1.0, 0.97, 0.85) * core * 1.8 + vec3(1.0, 0.7, 0.3) * rays * 1.2 + vec3(1.0, 0.6, 0.9) * wave;
		c += vec3(1.0) * twinkle(P * vec2(1.8, 2.6), 0.25, t) * 0.7;
		e = core * 1.4 + rays + wave + fbm(P) * 0.2;
	} else if (th == 14) {
		// ROSA NEGRA: veludo preto, rosas vermelhas girando devagar e ramos com espinhos
		c = mix(vec3(0.02, 0.0, 0.01), vec3(0.12, 0.01, 0.03), fbm(P * vec2(0.6, 1.8)));
		float vine = smoothstep(0.07, 0.0, abs(P.y - 0.62 * sin(P.x * 0.5 + 0.8)));
		float thorn = smoothstep(0.12, 0.0, abs(fract(P.x * 0.8) - 0.5) - 0.1) * smoothstep(0.2, 0.05, abs(P.y - 0.62 * sin(P.x * 0.5 + 0.8)));
		c = mix(c, vec3(0.05, 0.2, 0.06), max(vine, thorn * 0.6));
		float cell = floor(P.x / 2.8);
		vec2 lc = vec2(mod(P.x, 2.8) - 1.4, P.y - (hash(cell) - 0.5) * 0.4);
		float r = length(lc);
		float a = atan(lc.y, lc.x) + t * 0.3 + cell;
		float pet = 0.5 + 0.5 * sin(a * 3.0 + r * 16.0);
		float rose = smoothstep(0.72, 0.66, r);
		vec3 rc = mix(vec3(0.35, 0.0, 0.03), vec3(0.95, 0.08, 0.15), pet * (1.0 - r));
		rc += vec3(1.0, 0.4, 0.45) * pow(pet, 6.0) * (1.0 - r) * 0.4;
		c = mix(c, rc, rose);
		float dew = smoothstep(0.07, 0.0, length(lc - vec2(0.25, -0.3))) * rose;
		c += vec3(1.0) * dew * (0.6 + 0.4 * sin(t * 3.0 + cell));
		float gl = smoothstep(0.05, 0.0, abs(abs(P.y) - 0.88));
		c = mix(c, vec3(0.85, 0.65, 0.3), gl);
		e = rose * pet * 0.35 + dew + gl * 0.3;
	} else if (th == 15) {
		// ANJO CELESTIAL: nuvens brancas, penas, auréolas douradas e raios de luz
		c = mix(vec3(0.78, 0.82, 0.92), vec3(1.0, 0.99, 0.95), fbm(P * vec2(0.35, 1.2) + vec2(t * 0.12, 0.0)));
		vec2 sc2 = scales(P * vec2(1.1, 1.0));
		c = mix(c, vec3(1.0, 0.95, 0.8), sc2.x * 0.5);
		vec2 lc = vec2(mod(P.x, 3.6) - 1.8, P.y);
		float halo = smoothstep(0.08, 0.0, abs(length(lc * vec2(1.0, 2.2)) - 0.62));
		c = mix(c, vec3(1.0, 0.8, 0.25), halo);
		float rays = smoothstep(0.4, 0.0, abs(fract(P.x * 0.08 - P.y * 0.05 - t * 0.2) - 0.5) * 6.0 - 1.4);
		c += vec3(1.0, 0.93, 0.6) * rays * 0.35;
		c += vec3(1.0, 0.9, 0.5) * twinkle(P * vec2(1.6, 2.4), 0.2, t) * 0.6;
		float gl = smoothstep(0.05, 0.0, abs(abs(P.y) - 0.86));
		c = mix(c, vec3(1.0, 0.82, 0.3), gl);
		e = halo * 0.7 + rays * 0.4 + gl * 0.3 + 0.15;
	} else if (th == 16) {
		// BURACO NEGRO: disco de acreção girando, anel de fótons e estrelas sendo puxadas
		c = mix(vec3(0.01, 0.0, 0.03), vec3(0.08, 0.02, 0.16), 0.5 + 0.5 * P.y);
		c += vec3(0.8, 0.85, 1.0) * twinkle(P * vec2(2.0, 2.6), 0.25, t) * 0.6;
		vec2 lc = vec2(mod(P.x, 3.6) - 1.8, P.y) * vec2(0.8, 1.15);
		float r = length(lc);
		float a = atan(lc.y, lc.x);
		float sw = fbm(vec2(a * 1.6 + t * 2.4 - r * 4.0, r * 4.0));
		float disk = smoothstep(1.05, 0.5, r) * smoothstep(0.28, 0.38, r);
		vec3 dc = mix(vec3(0.6, 0.15, 0.9), vec3(1.0, 0.65, 0.2), sw);
		dc = mix(dc, vec3(1.0, 0.95, 0.85), smoothstep(0.7, 0.95, sw));
		c = mix(c, dc, disk * (0.55 + 0.6 * sw));
		float ring2 = smoothstep(0.04, 0.0, abs(r - 0.33));
		c += vec3(1.0, 0.85, 0.6) * ring2 * 1.2;
		c = mix(c, vec3(0.0), smoothstep(0.31, 0.28, r));
		e = disk * sw * 1.1 + ring2 * 1.2;
	} else if (th == 17) {
		// FÚRIA DE ZEUS: mármore branco com veios dourados, faixa grega e raios que estalam
		float m = fbm(P * vec2(0.55, 1.6));
		c = vec3(0.93, 0.92, 0.88) - vec3(0.25, 0.22, 0.18) * smoothstep(0.05, 0.0, abs(m - 0.5));
		c = mix(c, vec3(0.95, 0.75, 0.25), smoothstep(0.03, 0.0, abs(fbm(P * vec2(0.8, 2.0) + 4.0) - 0.5)) * 0.8);
		float bandy = abs(P.y) - 0.78;
		float mk = step(0.0, bandy) * step(0.5, fract(P.x * 1.4 + step(0.88, abs(P.y)) * 0.5));
		c = mix(c, vec3(0.85, 0.62, 0.15), step(0.0, bandy) * 0.6 + mk * 0.4);
		float seed = floor(t * 6.0);
		float on = step(0.25, hash(seed * 1.3));
		for (int k = 0; k < 2; k++) {
			float fk = float(k);
			float path = (tri(P.x * 0.25 + hash(seed + fk * 7.0) * 3.0) - 0.5) * 1.2 + (vnoise(vec2(P.x * 2.0, seed + fk * 3.0)) - 0.5) * 0.5;
			float d = abs(P.y - path);
			c += vec3(1.0, 0.98, 0.8) * smoothstep(0.1, 0.0, d) * on + vec3(1.0, 0.8, 0.2) * smoothstep(0.5, 0.0, d) * on * 0.5;
			e += smoothstep(0.35, 0.0, d) * on;
		}
		e += step(0.0, bandy) * 0.2;
	} else if (th == 19) {
		// CORAÇÃO DA JAQUE: ouro rosé, corações batendo, fita dourada e brilhos de diamante
		c = mix(vec3(0.42, 0.06, 0.2), vec3(0.98, 0.62, 0.66), 0.5 + 0.5 * sin(P.x * 0.18 + P.y * 0.6 + t * 0.4));
		c = mix(c, vec3(1.0, 0.82, 0.78), smoothstep(0.55, 0.9, fbm(P * vec2(0.5, 1.5) + vec2(t * 0.1, 0.0))) * 0.45);
		float rib = 0.55 * sin(P.x * 0.55 - t * 1.1);
		float rb = smoothstep(0.1, 0.03, abs(P.y - rib));
		c = mix(c, mix(vec3(0.9, 0.62, 0.25), vec3(1.0, 0.93, 0.65), smoothstep(0.1, 0.0, abs(P.y - rib + 0.03))), rb);
		float cell = floor(P.x / 2.4);
		float beat = 1.0 + 0.12 * pow(max(sin(t * 5.0 + cell * 1.7), 0.0), 6.0);
		vec2 lc = vec2(mod(P.x, 2.4) - 1.2, P.y + 0.08 + 0.12 * sin(t * 1.4 + cell)) / (0.62 * beat);
		float hd = sdHeart(vec2(lc.x, -lc.y) + vec2(0.0, 0.55));
		float hm = smoothstep(0.03, -0.03, hd);
		vec3 hc = mix(vec3(0.75, 0.02, 0.2), vec3(1.0, 0.3, 0.45), smoothstep(0.0, -0.35, hd));
		hc += vec3(1.0, 0.75, 0.8) * smoothstep(0.18, 0.0, length(lc - vec2(-0.28, 0.12))) * 0.8;
		float rim = smoothstep(0.05, 0.0, abs(hd)) ;
		c = mix(c, hc, hm);
		c = mix(c, vec3(1.0, 0.85, 0.45), rim * 0.9);
		float sp = twinkle(P * vec2(1.7, 2.5), 0.22, t);
		c += vec3(1.0, 0.9, 0.95) * sp * 0.9;
		float gl = smoothstep(0.05, 0.0, abs(abs(P.y) - 0.88));
		c = mix(c, vec3(1.0, 0.8, 0.5), gl);
		e = hm * 0.35 + rim * 0.6 + rb * 0.35 + sp + gl * 0.3;
	} else if (th == 20) {
		// ALVINEGRO DO DETO: listras preto e branco de camisa, bola de futebol rolando e rede
		float strip = step(0.5, fract(P.y * 1.75 + 0.5));
		c = mix(vec3(0.03), vec3(0.95), strip);
		c *= 0.88 + 0.12 * vnoise(P * vec2(3.0, 6.0));
		float net = smoothstep(0.05, 0.0, min(abs(fract((P.x + P.y) * 1.6) - 0.5), abs(fract((P.x - P.y) * 1.6) - 0.5)) - 0.44);
		float band = smoothstep(0.05, 0.0, abs(abs(P.y) - 0.82) - 0.06);
		c = mix(c, vec3(0.5), net * 0.18 * (1.0 - band));
		c = mix(c, mix(vec3(0.95), vec3(0.02), step(0.5, fract(P.x * 1.2))), band);
		float cell = floor((P.x + t * 1.6) / 4.8);
		vec2 lc = vec2(mod(P.x + t * 1.6, 4.8) - 2.4, P.y);
		float bm;
		vec3 bc = soccer(lc, 0.74, -t * 2.2 - cell, bm);
		float sh = smoothstep(0.95, 0.6, length((lc - vec2(0.25, -0.2)) * vec2(1.0, 1.3))) * (1.0 - bm) * 0.5;
		c *= 1.0 - sh;
		c = mix(c, bc, bm);
		float trail = smoothstep(0.5, 0.0, abs(P.y)) * smoothstep(0.0, -2.2, lc.x) * step(-2.2, lc.x) * (1.0 - bm);
		c += vec3(1.0) * trail * 0.15 * (0.6 + 0.4 * sin(lc.x * 9.0 + t * 20.0));
		e = bm * 0.25 + trail * 0.2 + band * 0.1;
	} else if (th == 21) {
		// OCEANO ABISSAL: fundo do mar escuro, luz ondulando, águas-vivas brilhando e bolhas
		c = mix(vec3(0.0, 0.02, 0.08), vec3(0.0, 0.18, 0.32), 0.5 + 0.5 * P.y);
		float ca2 = smoothstep(0.06, 0.0, abs(fbm(P * vec2(0.7, 2.0) + vec2(t * 0.25, t * 0.1)) - 0.5));
		c += vec3(0.1, 0.6, 0.8) * ca2 * 0.35;
		float cell = floor(P.x / 3.2);
		float bob = 0.18 * sin(t * 1.3 + cell * 2.1);
		vec2 lc = vec2(mod(P.x, 3.2) - 1.6, P.y - 0.15 - bob);
		float bell = smoothstep(0.62, 0.55, length(lc * vec2(1.0, 1.4))) * step(-0.05, lc.y);
		float tent = 0.0;
		for (int i = 0; i < 4; i++) {
			float fx2 = -0.36 + float(i) * 0.24;
			tent = max(tent, smoothstep(0.05, 0.0, abs(lc.x - fx2 - 0.08 * sin(lc.y * 6.0 + t * 3.0 + float(i)))) * step(lc.y, 0.0) * step(-0.75, lc.y));
		}
		vec3 jc = mix(vec3(0.85, 0.3, 1.0), vec3(0.3, 1.0, 0.95), hash(cell));
		c += jc * (bell * (0.55 + 0.35 * sin(t * 2.0 + cell)) + tent * 0.7);
		float bub = 0.0;
		vec2 bq = vec2(P.x * 1.4, P.y * 1.4 - t * 0.6);
		vec2 bi = floor(bq);
		float bh = hash2(bi);
		vec2 bo = fract(bq) - vec2(0.5 + 0.3 * (hash2(bi + 2.0) - 0.5), 0.5);
		bub = step(0.8, bh) * smoothstep(0.03, 0.0, abs(length(bo) - 0.12));
		c += vec3(0.7, 0.95, 1.0) * bub;
		e = bell * 0.8 + tent * 0.7 + bub + ca2 * 0.25;
	} else if (th == 22) {
		// FLORESTA ENCANTADA: mata escura, cipós que brilham, folhas e vaga-lumes
		c = mix(vec3(0.01, 0.06, 0.03), vec3(0.05, 0.25, 0.1), fbm(P * vec2(0.5, 1.5)));
		float vine = 0.0;
		for (int i = 0; i < 2; i++) {
			float fi = float(i);
			float y = 0.55 * sin(P.x * (0.4 + fi * 0.17) + fi * 2.0 + t * 0.3);
			vine = max(vine, smoothstep(0.07, 0.0, abs(P.y - y)));
		}
		c = mix(c, vec3(0.25, 1.0, 0.55), vine * (0.5 + 0.5 * sin(P.x * 0.8 - t * 2.0)));
		vec2 lq = vec2(mod(P.x, 1.8) - 0.9, P.y - 0.4 * sin(floor(P.x / 1.8) * 3.0));
		vec2 lr = rot2(0.7) * lq;
		float leaf = smoothstep(0.03, 0.0, length(lr * vec2(1.0, 2.6)) - 0.32);
		c = mix(c, vec3(0.1, 0.55, 0.2) + vec3(0.2, 0.3, 0.0) * smoothstep(0.03, 0.0, abs(lr.y)), leaf * 0.85);
		float ff = twinkle(P * vec2(1.3, 2.0) + vec2(sin(t * 0.7) * 0.3, t * 0.15), 0.18, t * 0.8);
		c += vec3(0.9, 1.0, 0.35) * ff * 1.2;
		e = vine * 0.6 + ff * 1.2 + leaf * 0.1;
	} else if (th == 23) {
		// CHAMA AZUL: fogo azul subindo pelo taco, núcleo branco e faíscas
		float n = fbm(vec2(P.x * 0.9, abs(P.y) * 2.2 - t * 2.6));
		float fl = smoothstep(0.25, 0.85, n + (1.0 - abs(P.y)) * 0.45);
		c = mix(vec3(0.01, 0.02, 0.08), vec3(0.05, 0.3, 1.0), fl);
		c = mix(c, vec3(0.45, 0.85, 1.0), smoothstep(0.65, 0.9, n + (1.0 - abs(P.y)) * 0.3));
		c = mix(c, vec3(1.0), smoothstep(0.85, 1.0, n + (1.0 - abs(P.y)) * 0.35) * 0.8);
		float spk = twinkle(vec2(P.x * 1.5, P.y * 2.0 - t * 1.2), 0.2, t * 1.5);
		c += vec3(0.6, 0.9, 1.0) * spk;
		e = fl * 0.7 + spk;
	} else if (th == 24) {
		// BENGALA DE NATAL: listras de bengala doce, fita dourada, bolinhas de enfeite e flocos de neve
		float sp = fract((P.x * 0.55 + P.y * 0.55) * 0.5 - t * 0.15);
		c = mix(vec3(0.98, 0.96, 0.94), vec3(0.78, 0.04, 0.1), smoothstep(0.48, 0.52, sp) - smoothstep(0.92, 0.96, sp));
		c = mix(c, vec3(0.1, 0.5, 0.2), smoothstep(0.02, 0.0, abs(sp - 0.25) - 0.03) * 0.9);
		c *= 0.85 + 0.25 * smoothstep(1.0, 0.0, abs(P.y + 0.3));
		float cell = floor(P.x / 3.6);
		vec2 lc = vec2(mod(P.x, 3.6) - 1.8, P.y - 0.05 * sin(t * 2.0 + cell));
		float om = smoothstep(0.62, 0.56, length(lc));
		vec3 oc = vec3(0.85, 0.08, 0.12);
		float hc = fract(cell * 0.37);
		if (hc > 0.66) { oc = vec3(0.95, 0.75, 0.15); } else if (hc > 0.33) { oc = vec3(0.1, 0.6, 0.25); }
		oc *= 0.6 + 0.6 * smoothstep(0.6, 0.0, length(lc - vec2(-0.2, 0.2)));
		oc += vec3(1.0) * smoothstep(0.12, 0.0, length(lc - vec2(-0.22, 0.24)));
		float cap = smoothstep(0.03, 0.0, abs(lc.y - 0.62) - 0.07) * step(abs(lc.x), 0.16);
		c = mix(c, oc, om);
		c = mix(c, vec3(1.0, 0.85, 0.4), cap);
		float sn = twinkle(P * vec2(1.6, 2.4) + vec2(0.0, t * 0.4), 0.2, t);
		c += vec3(1.0) * sn;
		float gl = smoothstep(0.05, 0.0, abs(abs(P.y) - 0.86));
		c = mix(c, vec3(1.0, 0.82, 0.35), gl);
		e = om * 0.35 + sn + gl * 0.3 + cap * 0.4;
	} else if (th == 25) {
		// TEMPESTADE: nuvens carregadas, chuva fina e raios que estouram de tempos em tempos
		float n = fbm(P * vec2(0.35, 1.2) + vec2(t * 0.25, 0.0));
		c = mix(vec3(0.03, 0.05, 0.10), vec3(0.32, 0.38, 0.5), n);
		float rain = smoothstep(0.93, 1.0, hash2(floor(vec2(P.x * 3.0 + P.y * 1.2 - t * 6.0, P.y * 9.0))));
		c += vec3(0.6, 0.75, 1.0) * rain * 0.3;
		float cellx = floor(P.x / 6.0);
		float tk = floor(t * 3.0);
		float fl = step(0.8, hash(cellx * 3.7 + tk));
		float lx = mod(P.x, 6.0) - 3.0 + (vnoise(vec2(P.y * 6.0, cellx * 2.0 + tk)) - 0.5) * 1.6;
		float bolt = smoothstep(0.12, 0.0, abs(lx)) * fl;
		float halo = exp(-abs(lx) * 2.0) * fl;
		c += vec3(0.75, 0.88, 1.0) * halo * 0.6 + vec3(1.0) * bolt;
		e = bolt * 1.2 + halo * 0.5 + rain * 0.2;
	} else if (th == 26) {
		// CRISTAL RUBI: prisma lapidado vermelho com facetas que refletem e um brilho correndo por dentro
		vec2 q = P * vec2(0.8, 1.6);
		vec2 g = vec2(q.x + q.y * 0.5, q.y);
		vec2 f = fract(g) - 0.5;
		float facet = hash2(floor(g) + step(f.x, f.y) * 7.0);
		c = mix(vec3(0.25, 0.0, 0.03), vec3(0.95, 0.1, 0.2), 0.35 + 0.65 * facet);
		float ed = min(min(0.5 - abs(f.x), 0.5 - abs(f.y)), abs(f.x - f.y) * 0.7);
		float edge = smoothstep(0.05, 0.0, ed);
		c = mix(c, vec3(1.0, 0.7, 0.75), edge * 0.6);
		float sweep = smoothstep(0.25, 0.0, abs(fract(P.x * 0.08 - t * 0.3) - 0.5) - 0.2);
		c += vec3(1.0, 0.85, 0.9) * sweep * facet * 0.5;
		float sp = pow(0.5 + 0.5 * sin(t * 3.0 + facet * 40.0), 20.0);
		c += vec3(1.0) * sp * 0.6;
		e = edge * 0.5 + sweep * 0.4 + sp * 0.6;
	} else if (th == 27) {
		// CIRCUITO QUÂNTICO: placa escura com trilhas de luz e pulsos de energia correndo nelas
		c = vec3(0.01, 0.05, 0.06) + vec3(0.0, 0.08, 0.06) * vnoise(P * 2.0);
		vec2 q = P * vec2(1.2, 2.2);
		vec2 id = floor(q);
		vec2 f = fract(q);
		float r = hash2(id);
		float hl = smoothstep(0.08, 0.0, abs(f.y - 0.5)) * step(0.45, r);
		float vl = smoothstep(0.08, 0.0, abs(f.x - 0.5)) * step(r, 0.3);
		float tr = max(hl, vl);
		float pd = smoothstep(0.17, 0.12, length(f - 0.5)) * step(0.75, hash2(id + 3.1));
		vec3 tc = mix(vec3(0.1, 1.0, 0.7), vec3(0.2, 0.7, 1.0), hash2(id + 9.0));
		c = mix(c, tc * 0.35, tr);
		float pz = smoothstep(0.15, 0.0, abs(fract(P.x * 0.25 - t * 0.6 + r) - 0.5) - 0.35) * tr;
		c += tc * pz * 1.2;
		c = mix(c, vec3(0.9, 0.85, 0.5), pd);
		e = pz + tr * 0.2 + pd * 0.4;
	} else if (th == 28) {
		// ECLIPSE: céu negro estrelado, sol coberto com a coroa de fogo e o "anel de diamante" girando
		c = vec3(0.01, 0.0, 0.02) + vec3(1.0) * twinkle(P * 2.0, 0.12, t) * 0.8;
		vec2 lc = vec2(mod(P.x, 5.0) - 2.5, P.y * 1.15);
		float r = length(lc);
		float ang = atan(lc.y, lc.x);
		float cor = exp(-max(r - 0.62, 0.0) * 5.0) * (0.55 + 0.45 * vnoise(vec2(ang * 3.0 + 9.0, t * 0.8))) * step(0.6, r);
		c += mix(vec3(1.0, 0.45, 0.05), vec3(1.0, 0.9, 0.6), cor) * cor;
		float disc = smoothstep(0.62, 0.58, r);
		c = mix(c, vec3(0.0), disc);
		float rim = smoothstep(0.04, 0.0, abs(r - 0.62));
		float dia = exp(-length(lc - 0.62 * vec2(cos(t * 0.6), sin(t * 0.6))) * 9.0);
		c += vec3(1.0, 0.95, 0.85) * (rim * 0.8 + dia * 1.2);
		e = cor * 0.6 + rim * 0.6 + dia;
	} else if (th == 29) {
		// SUPREMO: platina escovada com arabescos gravados, safiras incrustadas e reflexo correndo
		float br = 0.82 + 0.1 * hash(floor(P.y * 40.0 + 30.0)) + 0.05 * sin(P.x * 3.0);
		c = vec3(0.62, 0.66, 0.74) * br;
		float fil = smoothstep(0.08, 0.0, abs(P.y - 0.55 * sin(P.x * 1.1)) - 0.02) + smoothstep(0.08, 0.0, abs(P.y + 0.55 * sin(P.x * 1.1)) - 0.02);
		float curl = smoothstep(0.06, 0.0, abs(length(vec2(fract(P.x * 0.55) - 0.5, P.y * 0.45)) - 0.22));
		c = mix(c, vec3(0.14, 0.17, 0.26), clamp(fil + curl * 0.8, 0.0, 1.0) * 0.85);
		c += vec3(0.25, 0.3, 0.4) * smoothstep(0.1, 0.0, abs(P.y - 0.55 * sin(P.x * 1.1) - 0.09)) * 0.6;
		vec2 gc = vec2(mod(P.x, 2.8) - 1.4, P.y);
		float gem = smoothstep(0.24, 0.18, length(gc * vec2(1.0, 1.3)));
		vec3 gcol = mix(vec3(0.05, 0.2, 0.75), vec3(0.5, 0.8, 1.0), smoothstep(0.2, 0.0, length(gc - vec2(-0.06, 0.08))));
		c = mix(c, gcol, gem);
		float sweep = smoothstep(0.2, 0.0, abs(fract(P.x * 0.06 - t * 0.25) - 0.5) - 0.42);
		c += vec3(1.0) * sweep * 0.45;
		e = sweep * 0.45 + gem * 0.6;
	} else {
		// INFINITO: diamante com facetas de arco-íris, símbolos ∞ brilhando e brilhos
		vec2 q = P * vec2(0.9, 1.5);
		vec2 ip = floor(q);
		float d1 = 9.0;
		float d2 = 9.0;
		float id = 0.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = ip + vec2(float(i), float(j));
				vec2 o = g + vec2(hash2(g), hash2(g + 5.3)) * 0.8 + 0.1;
				float dd = length(q - o);
				if (dd < d1) { d2 = d1; d1 = dd; id = hash2(g * 1.3); }
				else if (dd < d2) { d2 = dd; }
			}
		}
		vec3 hc = hue(id + t * 0.15 + P.x * 0.02);
		float sh = 0.5 + 0.5 * sin(t * 2.5 + id * 6.2831);
		c = mix(vec3(0.08, 0.08, 0.14), hc, 0.55 + 0.35 * sh);
		float edge = smoothstep(0.08, 0.0, d2 - d1);
		c = mix(c, vec3(1.0), edge * 0.85);
		c += vec3(1.0) * pow(sh, 16.0) * 0.8;
		vec2 lc = vec2(mod(P.x, 3.4) - 1.7, P.y * 1.2);
		float inf = smoothstep(0.09, 0.02, lemni(lc, 1.05));
		c = mix(c, vec3(1.0) * 1.2, inf);
		e = edge * 0.6 + pow(sh, 8.0) * 0.6 + inf * 1.2 + 0.1;
	}
	return c;
}

vec3 grip2(int th, vec2 P, float t, out float e) {
	e = 0.0;
	vec3 c;
	float dd = abs(fract(P.x * 0.5 + P.y * 0.5) - 0.5) + abs(fract(P.x * 0.5 - P.y * 0.5) - 0.5);
	if (th == 11) {
		c = vec3(0.04, 0.03, 0.08) * (0.8 + 0.4 * tri(P.x * 1.2 + P.y * 0.8));
		float st = smoothstep(0.08, 0.0, abs(fract(P.x * 0.25 - t * 0.5) - 0.5) - 0.42);
		c += mix(vec3(1.0, 0.2, 0.85), vec3(0.2, 0.9, 1.0), step(0.5, fract(P.x * 0.125 - t * 0.25))) * st;
		e = st * 0.8;
	} else if (th == 12) {
		vec2 s2 = scales(P * 1.2);
		c = mix(vec3(0.2, 0.65, 0.4), vec3(0.02, 0.2, 0.12), smoothstep(0.0, 0.6, s2.y));
		c = mix(c, vec3(1.0, 0.82, 0.3), s2.x);
		e = s2.x * 0.35;
	} else if (th == 13) {
		float n = fbm(vec2(P.x * 0.9, P.y * 1.8) + t * 0.1);
		c = vec3(0.1, 0.02, 0.14) + vec3(1.0, 0.5, 0.1) * smoothstep(0.05, 0.0, abs(n - 0.5)) * (0.8 + 0.4 * sin(t * 4.0 + P.x * 0.5));
		e = smoothstep(0.05, 0.0, abs(n - 0.5));
	} else if (th == 14) {
		c = vec3(0.05, 0.01, 0.02) * (0.6 + 0.9 * smoothstep(0.0, 0.5, dd));
		float seam = smoothstep(0.05, 0.0, abs(dd - 0.5));
		c = mix(c, vec3(0.85, 0.08, 0.15), seam);
		e = seam * 0.4;
	} else if (th == 15) {
		c = vec3(0.97, 0.96, 0.92) * (0.75 + 0.35 * smoothstep(0.0, 0.5, dd));
		float seam = smoothstep(0.05, 0.0, abs(dd - 0.5));
		float stud = smoothstep(0.14, 0.07, dd);
		c = mix(c, vec3(1.0, 0.8, 0.3), max(seam * 0.8, stud));
		e = seam * 0.2 + stud * 0.4 + 0.1;
	} else if (th == 16) {
		vec2 lc = vec2(mod(P.x, 2.0) - 1.0, P.y);
		float sp = fract(length(lc) * 3.0 - atan(lc.y, lc.x) / 6.2831 - t * 0.6);
		c = mix(vec3(0.02, 0.0, 0.05), vec3(0.4, 0.15, 0.7), smoothstep(0.3, 0.0, abs(sp - 0.5) - 0.2));
		e = smoothstep(0.1, 0.0, abs(sp - 0.5) - 0.35) * 0.5;
	} else if (th == 17) {
		float rope = fract(P.x * 0.6 + P.y * 0.45);
		c = mix(vec3(0.95, 0.94, 0.9), vec3(0.95, 0.72, 0.2), step(0.5, fract(P.x * 0.3 + P.y * 0.225)));
		c *= 0.7 + 0.3 * smoothstep(0.0, 0.5, rope) * smoothstep(1.0, 0.5, rope);
		e = 0.15;
	} else if (th == 19) {
		c = mix(vec3(0.95, 0.55, 0.62), vec3(0.6, 0.1, 0.28), smoothstep(0.0, 0.5, dd));
		float seam = smoothstep(0.05, 0.0, abs(dd - 0.5));
		float stud = smoothstep(0.13, 0.06, dd);
		c = mix(c, vec3(1.0, 0.85, 0.5), max(seam * 0.8, stud));
		e = seam * 0.25 + stud * 0.5 + 0.08;
	} else if (th == 20) {
		float ck = abs(step(0.5, fract(P.x * 0.7)) - step(0.5, fract(P.y * 1.2 + 0.25)));
		c = mix(vec3(0.04), vec3(0.93), ck) * (0.8 + 0.2 * smoothstep(0.0, 0.5, dd));
		e = 0.05;
	} else if (th == 21) {
		float wv = smoothstep(0.08, 0.0, abs(fract(P.y * 1.2 + 0.3 * sin(P.x * 0.9 + t)) - 0.5) - 0.42);
		c = mix(vec3(0.0, 0.05, 0.14), vec3(0.2, 0.85, 1.0), wv * 0.7);
		e = wv * 0.4;
	} else if (th == 22) {
		float wv2 = step(0.5, fract(P.x * 0.9 + step(0.5, fract(P.y * 1.5)) * 0.5));
		c = mix(vec3(0.22, 0.13, 0.05), vec3(0.08, 0.3, 0.12), wv2) * (0.7 + 0.3 * smoothstep(0.0, 0.5, dd));
		e = 0.05;
	} else if (th == 23) {
		float sm = smoothstep(0.05, 0.0, abs(dd - 0.5));
		c = vec3(0.02, 0.03, 0.08) * (0.7 + 0.5 * smoothstep(0.0, 0.5, dd));
		c = mix(c, vec3(0.2, 0.6, 1.0), sm * (0.6 + 0.4 * sin(t * 6.0 + P.x)));
		e = sm * 0.6;
	} else if (th == 24) {
		float ck = step(0.5, fract(P.x * 0.6 + P.y * 0.6));
		c = mix(vec3(0.05, 0.3, 0.12), vec3(0.7, 0.05, 0.1), ck) * (0.75 + 0.3 * smoothstep(0.0, 0.5, dd));
		float sm = smoothstep(0.05, 0.0, abs(dd - 0.5));
		c = mix(c, vec3(1.0, 0.85, 0.4), sm * 0.8);
		e = sm * 0.3;
	} else if (th == 25) {
		c = vec3(0.05, 0.06, 0.09) * (0.75 + 0.5 * smoothstep(0.0, 0.5, dd));
		float tk = floor(t * 3.0);
		float b = step(0.85, hash(floor(P.x * 0.5) + tk * 1.7)) * smoothstep(0.1, 0.0, abs(P.y - (vnoise(vec2(P.x * 4.0, tk)) - 0.5) * 1.2));
		c += vec3(0.7, 0.85, 1.0) * b;
		e = b;
	} else if (th == 26) {
		c = mix(vec3(0.3, 0.0, 0.04), vec3(0.8, 0.08, 0.15), smoothstep(0.0, 0.5, dd));
		e = 0.1;
	} else if (th == 27) {
		c = vec3(0.02, 0.07, 0.07) * (0.8 + 0.4 * smoothstep(0.0, 0.5, dd));
		float pd = smoothstep(0.2, 0.1, length(fract(P * vec2(0.8, 1.6)) - 0.5));
		c = mix(c, vec3(0.85, 0.75, 0.4), pd * 0.8);
		e = pd * 0.2;
	} else if (th == 28) {
		c = vec3(0.03, 0.02, 0.03) * (0.8 + 0.4 * smoothstep(0.0, 0.5, dd));
		float em = step(0.93, hash2(floor(P * vec2(2.0, 4.0)))) * (0.5 + 0.5 * sin(t * 4.0 + P.x));
		c += vec3(1.0, 0.45, 0.1) * em;
		e = em;
	} else if (th == 29) {
		c = vec3(0.8, 0.84, 0.9) * (0.7 + 0.3 * smoothstep(0.0, 0.5, dd));
		e = 0.05;
	} else {
		float h = fract(P.x * 0.08 + P.y * 0.25 - t * 0.25);
		c = mix(vec3(0.95), hue(h), 0.75) * (0.7 + 0.3 * tri(P.x * 0.6 + P.y * 0.3));
		e = 0.45;
	}
	return c;
}

// arte principal (antebraço do taco). e = brilho próprio (não escurece com a luz)
vec3 art(int th, vec2 P, float t, out float e) {
	vec3 c = vec3(0.0);
	e = 0.0;
	if (th >= 11) { return art2(th, P, t, e); }
	if (th == 0) {
		float n = fbm(vec2(P.x * 0.55 + t * 2.0, P.y * 1.4));
		float fl = smoothstep(0.3, 0.8, n + (1.0 - abs(P.y)) * 0.3);
		c = mix(vec3(0.32, 0.02, 0.01), vec3(1.0, 0.42, 0.04), fl);
		c = mix(c, vec3(1.0, 0.9, 0.5), smoothstep(0.72, 0.95, n));
		float fx = fract(P.x * 0.3 + abs(P.y) * 0.32);
		float edge = smoothstep(0.07, 0.0, abs(fx - 0.5));
		float vein = smoothstep(0.07, 0.0, abs(P.y)) * 0.8;
		c = mix(c, vec3(1.0, 0.82, 0.32), max(edge, vein));
		e = fl * 0.55 + edge * 0.7;
	} else if (th == 1) {
		float cl = fbm(vec2(P.x * 0.4 - t * 0.7, P.y * 1.3));
		c = mix(vec3(0.03, 0.03, 0.12), vec3(0.2, 0.18, 0.46), cl);
		float seed = floor(t * 5.0);
		float on = step(0.3, hash(seed * 1.7));
		for (int k = 0; k < 2; k++) {
			float fk = float(k);
			float path = (tri(P.x * 0.22 + hash(seed + fk * 9.0) * 3.0) - 0.5) * 1.3 + (vnoise(vec2(P.x * 1.6, seed + fk * 5.0)) - 0.5) * 0.45;
			float d = abs(P.y - path);
			c += vec3(0.85, 0.9, 1.0) * smoothstep(0.12, 0.0, d) * on + vec3(0.25, 0.35, 1.0) * smoothstep(0.55, 0.0, d) * on * 0.55;
			e += smoothstep(0.3, 0.0, d) * on;
		}
		float zz = abs(abs(P.y) - 0.82 - 0.09 * (tri(P.x * 0.6) - 0.5));
		float gold = smoothstep(0.06, 0.0, zz);
		c = mix(c, vec3(1.0, 0.85, 0.35), gold);
		e += gold * 0.4;
	} else if (th == 2) {
		c = mix(vec3(0.03, 0.015, 0.015), vec3(0.6, 0.02, 0.06), smoothstep(-0.25, 0.25, sin(P.x * 0.4) * 0.7 - P.y));
		float cell = floor(P.x / 2.6);
		vec2 lc = vec2(mod(P.x, 2.6) - 1.3, P.y - (hash(cell) - 0.5) * 0.5);
		float ang = t * 0.4 + cell;
		lc = mat2(vec2(cos(ang), sin(ang)), vec2(-sin(ang), cos(ang))) * lc;
		float r = length(lc);
		float a = atan(lc.y, lc.x);
		float pr = 0.75 * (0.5 + 0.5 * abs(cos(2.5 * a)));
		float m = smoothstep(pr, pr - 0.07, r);
		c = mix(c, mix(vec3(1.0, 0.86, 0.92), vec3(1.0, 0.45, 0.66), r / max(pr, 0.01)), m);
		c = mix(c, vec3(1.0, 0.85, 0.2), smoothstep(0.16, 0.1, r));
		float gl = smoothstep(0.05, 0.0, abs(abs(P.y) - 0.88));
		c = mix(c, vec3(1.0, 0.8, 0.3), gl);
		e = m * 0.25 + gl * 0.4;
	} else if (th == 3) {
		c = mix(vec3(0.02, 0.04, 0.13), vec3(0.1, 0.16, 0.4), 0.5 + 0.5 * P.y);
		c += vec3(0.85, 0.9, 1.0) * twinkle(P * vec2(1.4, 2.2), 0.35, t);
		vec2 mc = vec2(mod(P.x, 3.4) - 1.7, P.y);
		float moon = smoothstep(0.62, 0.56, length(mc)) * smoothstep(0.42, 0.5, length(mc - vec2(0.26, -0.16)));
		float halo = smoothstep(1.1, 0.5, length(mc)) * 0.35;
		c = mix(c, vec3(0.93, 0.95, 1.0), moon);
		c += vec3(0.4, 0.55, 1.0) * halo;
		float fil = smoothstep(0.06, 0.0, abs(P.y - 0.8 * sin(P.x * 0.95 + 1.0))) * (1.0 - smoothstep(0.5, 0.9, length(mc)) * 1.0);
		c = mix(c, vec3(0.8, 0.86, 0.98), fil * 0.8);
		e = moon * 0.7 + halo + fil * 0.3 + twinkle(P * vec2(1.4, 2.2), 0.35, t);
	} else if (th == 4) {
		float w = sin(P.x * 0.7 - t * 1.6 + sin(P.x * 0.27) * 2.0) * 0.55;
		float cr = P.y - w;
		c = mix(vec3(0.0, 0.1, 0.32), vec3(0.0, 0.62, 0.78), smoothstep(-1.2, 0.6, cr));
		c += vec3(0.85, 1.0, 1.0) * smoothstep(0.08, 0.0, abs(fract(cr * 2.5 - t * 0.6) - 0.5) - 0.38) * 0.35;
		vec2 sc = vec2(mod(P.x, 3.0) - 1.5, P.y);
		float r = length(sc);
		float a = atan(sc.y, sc.x);
		float sp = abs(fract(r * 2.6 - a / 6.2831 - t * 0.5) - 0.5);
		float curl = smoothstep(0.14, 0.04, sp) * smoothstep(0.92, 0.75, r);
		c = mix(c, vec3(0.92, 1.0, 1.0), curl);
		e = curl * 0.5;
	} else if (th == 5) {
		vec2 q = P * vec2(0.9, 1.5);
		vec2 ip = floor(q);
		float d1 = 9.0;
		float d2 = 9.0;
		float id = 0.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 g = ip + vec2(float(i), float(j));
				vec2 o = g + vec2(hash2(g), hash2(g + 5.3)) * 0.8 + 0.1;
				float d = length(q - o);
				if (d < d1) { d2 = d1; d1 = d; id = hash2(g * 1.3); }
				else if (d < d2) { d2 = d; }
			}
		}
		float sh = 0.5 + 0.5 * sin(t * 2.2 + id * 6.2831);
		c = vec3(0.02, 0.42, 0.2) * (0.55 + 0.9 * sh) + vec3(0.1, 0.5, 0.3) * pow(sh, 6.0);
		float edge = smoothstep(0.09, 0.0, d2 - d1);
		c = mix(c, vec3(1.0, 0.83, 0.3), edge);
		c += vec3(1.0) * pow(sh, 18.0) * 0.8;
		e = edge * 0.5 + pow(sh, 8.0) * 0.6;
	} else if (th == 6) {
		c = vec3(0.05, 0.03, 0.03);
		float n = fbm(vec2(P.x * 0.7 + t * 0.25, P.y * 1.6));
		float crack = smoothstep(0.06, 0.0, abs(n - 0.5)) * (0.7 + 0.3 * sin(t * 3.0 + P.x));
		float flow = smoothstep(0.62, 0.85, fbm(vec2(P.x * 0.45 - t * 0.9, P.y * 0.9)));
		c += vec3(1.0, 0.32, 0.02) * crack * 1.6 + vec3(1.0, 0.62, 0.12) * flow;
		e = crack * 1.2 + flow;
	} else if (th == 9) {
		// COMETA: espaço profundo, cometas cruzando o taco com cauda de íons azul
		c = mix(vec3(0.01, 0.01, 0.05), vec3(0.05, 0.09, 0.26), 0.5 + 0.4 * P.y + 0.2 * fbm(P * vec2(0.3, 1.0)));
		c += vec3(0.75, 0.85, 1.0) * twinkle(P * vec2(1.8, 2.6), 0.3, t) * 0.9;
		e = twinkle(P * vec2(1.8, 2.6), 0.3, t) * 0.6;
		for (int k = 0; k < 2; k++) {
			float fk = float(k);
			float hx = mod(t * (5.5 + fk * 2.0) + fk * 23.0, ulen + 18.0) - 9.0;
			float hy = sin(t * 0.7 + fk * 2.4) * 0.35 + (fk - 0.5) * 0.5;
			float dx = hx - P.x;
			float dy = P.y - hy;
			float head = exp(-(dx * dx * 2.2 + dy * dy * 26.0));
			float tail = step(0.0, dx) * exp(-dx * 0.22) * exp(-dy * dy * (14.0 + dx * 0.4 * 0.0) / (1.0 + dx * 0.12));
			float ion = step(0.0, dx) * exp(-dx * 0.1) * smoothstep(0.08, 0.0, abs(dy + sin(dx * 0.9 - t * 6.0) * 0.06 * dx * 0.2)) * 0.6;
			c += vec3(1.0, 0.98, 0.9) * head * 1.6 + vec3(0.35, 0.7, 1.0) * tail * 0.9 + vec3(0.6, 0.9, 1.0) * ion;
			e += head * 1.2 + tail * 0.8 + ion;
		}
		float rim = smoothstep(0.05, 0.0, abs(abs(P.y) - 0.86));
		c = mix(c, vec3(0.7, 0.9, 1.0), rim * 0.8);
		e += rim * 0.4;
	} else if (th == 10) {
		// IMPERADOR: veludo roxo, arabescos de ouro, rubis pulsando e coroas
		c = mix(vec3(0.12, 0.02, 0.18), vec3(0.32, 0.06, 0.42), 0.5 + 0.5 * sin(P.x * 0.6 + P.y * 1.5) * 0.4 + fbm(P * vec2(0.6, 2.0)) * 0.4);
		float sc1 = abs(P.y - 0.55 * sin(P.x * 1.15));
		float sc2 = abs(P.y + 0.55 * sin(P.x * 1.15));
		float gold = smoothstep(0.07, 0.0, min(sc1, sc2));
		vec2 cl = vec2(fract(P.x * 1.15 / 3.14159) - 0.5, P.y);
		float curl = smoothstep(0.06, 0.0, abs(length(cl * vec2(2.2, 1.0)) - 0.3));
		float ruby_d = length(vec2((fract(P.x * 1.15 / 6.28318 + 0.25) - 0.5) * 6.0, P.y * 1.4));
		float ruby = smoothstep(0.42, 0.32, ruby_d);
		float rp = 0.6 + 0.4 * sin(t * 2.5 + floor(P.x * 1.15 / 6.28318) * 1.7);
		vec3 gc = mix(vec3(0.85, 0.6, 0.15), vec3(1.0, 0.92, 0.55), 0.5 + 0.5 * sin(P.x * 2.0 - t * 2.0));
		c = mix(c, gc, max(gold, curl * 0.8));
		c = mix(c, mix(vec3(0.55, 0.0, 0.08), vec3(1.0, 0.25, 0.35), rp), ruby);
		c += vec3(1.0, 0.8, 0.85) * smoothstep(0.18, 0.0, length(vec2((fract(P.x * 1.15 / 6.28318 + 0.25) - 0.5) * 6.0 + 0.12, P.y * 1.4 + 0.12))) * ruby * 0.8;
		float sweep = smoothstep(0.5, 0.0, abs(fract(P.x * 0.04 - t * 0.25) - 0.5) * 12.0 - 2.0);
		c += vec3(1.0, 0.9, 0.6) * sweep * (gold + curl) * 0.6;
		float rim = smoothstep(0.06, 0.0, abs(abs(P.y) - 0.86));
		c = mix(c, vec3(1.0, 0.85, 0.35), rim);
		e = gold * 0.5 + curl * 0.3 + ruby * rp * 0.7 + sweep * 0.3 + rim * 0.3;
	} else if (th == 8) {
		// lousa com números de pi e operações que deslizam
		c = mix(vec3(0.03, 0.12, 0.1), vec3(0.05, 0.2, 0.17), vnoise(P * vec2(1.5, 3.0)) * 0.6);
		float gx = smoothstep(0.05, 0.0, abs(fract(P.x * 1.0) - 0.5) - 0.45) + smoothstep(0.05, 0.0, abs(fract(P.y * 1.5) - 0.5) - 0.45);
		c += vec3(0.2, 0.5, 0.45) * gx * 0.12;
		float xx = P.x * 0.9 - t * 0.9;
		float cell = floor(xx);
		vec2 lp = vec2(fract(xx) - 0.5, P.y / 1.1) * vec2(1.25, 1.0);
		float pidig[20] = float[](3.0, 1.0, 4.0, 1.0, 5.0, 9.0, 2.0, 6.0, 5.0, 3.0, 5.0, 8.0, 9.0, 7.0, 9.0, 3.0, 2.0, 3.0, 8.0, 4.0);
		int idx = int(mod(cell, 20.0));
		float hs = hash(cell * 1.7);
		float dd;
		if (hs > 0.78) {
			dd = symbol(lp * 1.15, int(mod(cell, 4.0)));
		} else {
			dd = digit(lp, int(pidig[idx]));
		}
		float ink = smoothstep(0.11, 0.05, dd);
		float halo = smoothstep(0.35, 0.0, dd);
		vec3 ic = hs > 0.78 ? vec3(1.0, 0.85, 0.3) : (mod(cell, 3.0) == 0.0 ? vec3(0.4, 1.0, 1.0) : vec3(0.95, 0.98, 1.0));
		c = mix(c, ic, ink);
		c += ic * halo * 0.25;
		e = ink * 0.8 + halo * 0.3;
	} else {
		c = vec3(0.01, 0.02, 0.07);
		vec3 cc[3] = vec3[](vec3(0.15, 1.0, 0.6), vec3(0.2, 0.75, 1.0), vec3(0.75, 0.35, 1.0));
		for (int k = 0; k < 3; k++) {
			float fk = float(k);
			float yk = sin(P.x * 0.3 + t * 0.9 + fk * 2.1) * 0.55 + sin(P.x * 0.11 - t * 0.4 + fk) * 0.25;
			float band = exp(-pow((P.y - yk) * 3.2, 2.0));
			c += cc[k] * band * 0.95;
			e += band * 0.6;
		}
		c += vec3(1.0) * twinkle(P * vec2(1.6, 2.4), 0.3, t) * 0.8;
	}
	return c;
}

// empunhadura (onde a mão segura)
vec3 grip(int th, vec2 P, float t, out float e) {
	e = 0.0;
	vec3 c;
	if (th >= 11) { return grip2(th, P, t, e); }
	if (th == 0 || th == 3) {
		vec2 s = scales(P);
		vec3 a = th == 0 ? vec3(0.55, 0.05, 0.02) : vec3(0.06, 0.1, 0.25);
		vec3 b = th == 0 ? vec3(1.0, 0.5, 0.08) : vec3(0.55, 0.65, 0.9);
		vec3 ed = th == 0 ? vec3(1.0, 0.82, 0.3) : vec3(0.85, 0.9, 1.0);
		c = mix(b, a, smoothstep(0.0, 0.6, s.y));
		c = mix(c, ed, s.x);
		e = s.x * 0.35;
	} else if (th == 1) {
		float dd = abs(fract(P.x * 0.45 + P.y * 0.5) - 0.5) + abs(fract(P.x * 0.45 - P.y * 0.5) - 0.5);
		c = vec3(0.05, 0.05, 0.16) * (0.8 + 0.5 * smoothstep(0.3, 0.6, dd));
		float st = smoothstep(0.07, 0.0, abs(P.y - (tri(P.x * 0.7) - 0.5) * 0.6));
		c = mix(c, vec3(1.0, 0.85, 0.35), st);
		e = st * 0.5;
	} else if (th == 2) {
		float dd = abs(fract(P.x * 0.38 + P.y * 0.5) - 0.5) + abs(fract(P.x * 0.38 - P.y * 0.5) - 0.5);
		float silk = smoothstep(0.26, 0.32, dd);
		vec3 skin = vec3(0.92, 0.9, 0.84) * (0.85 + 0.15 * hash2(floor(P * 6.0)));
		c = mix(skin, vec3(0.62, 0.03, 0.07) * (0.8 + 0.4 * tri(P.x * 0.38 + P.y * 0.5)), silk);
	} else if (th == 4) {
		float rope = fract(P.x * 0.6 + P.y * 0.45 - t * 0.3);
		c = mix(vec3(0.0, 0.35, 0.55), vec3(0.6, 0.95, 1.0), smoothstep(0.1, 0.5, rope) * smoothstep(0.95, 0.6, rope));
		e = 0.1;
	} else if (th == 5) {
		float dd = abs(fract(P.x * 0.5 + P.y * 0.5) - 0.5) + abs(fract(P.x * 0.5 - P.y * 0.5) - 0.5);
		c = vec3(0.02, 0.32, 0.16) * (0.7 + 0.6 * dd);
		float gl = smoothstep(0.08, 0.0, abs(dd - 0.5));
		c = mix(c, vec3(1.0, 0.82, 0.3), gl);
		float gem = smoothstep(0.16, 0.08, dd) * (0.6 + 0.4 * sin(t * 3.0 + P.x));
		c = mix(c, vec3(0.6, 1.0, 0.8), gem);
		e = gl * 0.3 + gem * 0.6;
	} else if (th == 6) {
		float n = fbm(vec2(P.x * 0.9, P.y * 1.8));
		c = vec3(0.07, 0.04, 0.035) + vec3(1.0, 0.35, 0.03) * smoothstep(0.05, 0.0, abs(n - 0.5)) * (0.8 + 0.4 * sin(t * 4.0 + P.x * 0.5));
		e = smoothstep(0.05, 0.0, abs(n - 0.5));
	} else if (th == 9) {
		// cristal de gelo em hexágonos com brilho azul
		vec2 q = P * vec2(1.3, 2.0);
		vec2 h1 = mod(q, vec2(1.0, 1.732)) - vec2(0.5, 0.866);
		vec2 h2 = mod(q + vec2(0.5, 0.866), vec2(1.0, 1.732)) - vec2(0.5, 0.866);
		vec2 hh = dot(h1, h1) < dot(h2, h2) ? h1 : h2;
		float hd = max(abs(hh.x) * 0.866 + abs(hh.y) * 0.5, abs(hh.y));
		float ln = smoothstep(0.06, 0.0, abs(hd - 0.45));
		c = mix(vec3(0.08, 0.16, 0.34), vec3(0.45, 0.75, 1.0), smoothstep(0.45, 0.0, hd) * 0.6);
		float sh = 0.5 + 0.5 * sin(t * 2.0 + floor(q.x) * 1.3 + floor(q.y) * 2.1);
		c += vec3(0.6, 0.9, 1.0) * ln * (0.5 + 0.5 * sh);
		e = ln * 0.6 + sh * 0.1;
	} else if (th == 10) {
		// couro roxo capitonê com tachinhas de ouro
		float dd = abs(fract(P.x * 0.55 + P.y * 0.5) - 0.5) + abs(fract(P.x * 0.55 - P.y * 0.5) - 0.5);
		c = vec3(0.22, 0.04, 0.3) * (0.55 + 0.9 * smoothstep(0.0, 0.5, dd));
		float seam = smoothstep(0.05, 0.0, abs(dd - 0.5));
		c = mix(c, vec3(0.95, 0.75, 0.3), seam * 0.7);
		float stud = smoothstep(0.14, 0.07, dd);
		c = mix(c, vec3(1.0, 0.88, 0.45) * (0.8 + 0.4 * sin(t * 3.0 + P.x)), stud);
		e = seam * 0.3 + stud * 0.5;
	} else if (th == 8) {
		vec2 g = abs(fract(P * vec2(1.6, 2.2)) - 0.5);
		float ln = smoothstep(0.06, 0.0, min(g.x, g.y) - 0.0);
		vec2 g2 = abs(fract(P * vec2(0.4, 0.55)) - 0.5);
		float ln2 = smoothstep(0.03, 0.0, min(g2.x, g2.y));
		c = vec3(0.93, 0.95, 1.0) * 0.9;
		c = mix(c, vec3(0.3, 0.55, 0.95), ln * 0.45 + ln2 * 0.6);
		float wave = smoothstep(0.08, 0.0, abs(P.y - 0.6 * sin(P.x * 0.9 - t * 1.5)));
		c = mix(c, vec3(0.95, 0.25, 0.35), wave);
		e = wave * 0.4;
	} else {
		float h = fract(P.x * 0.04 + P.y * 0.25 + t * 0.12);
		c = mix(vec3(0.9, 0.92, 1.0), hue(h), 0.55) * (0.75 + 0.25 * tri(P.x * 0.5 + P.y * 0.3));
		e = 0.25;
	}
	return c;
}

void fragment() {
	float t = TIME;
	float u = UV.x;
	float yy = (UV.y - 0.5) * 2.0 * pad;
	float h = u < 0.52 ? mix(0.40, 0.62, u / 0.52) : mix(0.62, 1.0, (u - 0.52) / 0.48);
	float ny = clamp(yy / h, -1.0, 1.0);
	float body = smoothstep(1.0, 0.9, abs(yy) / h);
	float nz = sqrt(max(1.0 - ny * ny, 0.0));
	vec2 P = vec2(u * ulen, ny);
	vec3 col;
	float e = 0.0;
	float metal = 0.0;
	if (u < 0.012) {
		col = vec3(0.28, 0.58, 0.86);
	} else if (u < 0.038) {
		col = vec3(0.97, 0.96, 0.93);
	} else if (u < 0.52) {
		float g = hash(floor(ny * 9.0 + 20.0));
		col = shaft.rgb * (0.94 + 0.06 * g);
		// espiral de energia subindo pela haste
		float fade = smoothstep(0.08, 0.5, u);
		float hel = smoothstep(0.1, 0.0, abs(fract(P.x * 0.12 + asin(ny) * 0.16 - t * 0.35) - 0.5) - 0.4) * fade;
		col = mix(col, glow.rgb, hel * 0.75);
		e += hel * 0.6;
		// a arte do antebraço invade a haste e vai sumindo em direção à ponta
		float am = smoothstep(0.30, 0.50, u);
		float ea;
		vec3 ac = art(theme, P, t, ea);
		col = mix(col, ac, am * 0.92);
		e += ea * am;
	} else if (u < 0.536 || (u >= 0.70 && u < 0.716) || (u >= 0.93 && u < 0.946)) {
		col = ring.rgb;
		metal = 1.0;
		float gl = smoothstep(0.12, 0.0, abs(fract(ny * 0.4 + u * 9.0 - t * 0.8) - 0.5) - 0.38);
		col += vec3(1.0) * gl * 0.6;
	} else if (u < 0.70) {
		col = art(theme, P, t, e);
	} else if (u < 0.93) {
		col = grip(theme, P, t, e);
	} else if (u < 0.984) {
		col = art(theme, P + vec2(5.0, 0.0), t, e);
		float gem = smoothstep(0.5, 0.35, length(vec2((u - 0.965) * ulen, ny)));
		col = mix(col, glow.rgb * 1.3, gem);
		e += gem;
	} else {
		col = vec3(0.04);
		e = 0.2;
	}
	// pulso de luz que percorre o taco inteiro
	float pulse = smoothstep(0.035, 0.0, abs(u - (fract(t * 0.32) * 1.3 - 0.15)));
	float diff = 0.45 + 0.55 * nz;
	float spec = pow(clamp(1.0 - abs(ny + 0.36) * 2.4, 0.0, 1.0), 3.0) * (0.45 + 0.4 * metal);
	float spec2 = pow(clamp(1.0 - abs(ny - 0.5) * 3.5, 0.0, 1.0), 4.0) * 0.12;
	vec3 lit = col * diff * mix(0.55, 1.0, nz) + vec3(spec + spec2);
	lit = mix(lit, col, clamp(e, 0.0, 1.0) * 0.6) + glow.rgb * pulse * 0.6;
	// aura em volta do taco
	float d = max(abs(yy) - h, 0.0);
	float gp = 0.75 + 0.25 * sin(t * 3.0 + u * 18.0);
	float aura = exp(-d * 2.6) * gp * smoothstep(0.25, 0.6, u) * 0.6;
	aura += exp(-d * 4.0) * pulse * 0.6;
	float sp = twinkle(vec2(u * ulen * 0.9, yy * 2.2), 0.08, t) * smoothstep(0.3, 0.6, u) * step(h, abs(yy));
	vec3 acol = glow.rgb + vec3(sp);
	float aa = clamp(aura + sp, 0.0, 1.0) * (1.0 - body);
	COLOR = vec4(mix(acol, lit, body), max(body, aa));
}
