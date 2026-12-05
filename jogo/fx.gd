extends RefCounted
# Efeitos animados na ponta (cabo) dos tacos premium.
# cn = camada normal, ca = camada aditiva. ang = direção do taco para fora da ponta do cabo.


class Sink:
	# junta tudo que o efeito desenha num ÚNICO comando para a GPU (chame flush() no fim).
	# Antes cada bolinha/linha era um comando separado e isso pesava no celular.
	var t: CanvasItem = null
	var _p := PackedVector2Array()
	var _c := PackedColorArray()
	var _i := PackedInt32Array()

	func _quad(a: Vector2, b: Vector2, col: Color, w: float) -> void:
		var d := b - a
		var l := d.length()
		if l < 0.0001:
			return
		var nn := Vector2(-d.y, d.x) / l * (w * 0.5)
		var o := _p.size()
		_p.append_array([a + nn, b + nn, b - nn, a - nn])
		_c.append_array([col, col, col, col])
		_i.append_array([o, o + 1, o + 2, o, o + 2, o + 3])

	func draw_circle(c: Vector2, r: float, col: Color) -> void:
		if t == null or r <= 0.0:
			return
		var seg := clampi(int(r * 1.2), 8, 28)
		var o := _p.size()
		_p.append(c)
		_c.append(col)
		for k in seg:
			_p.append(c + Vector2.from_angle(TAU * float(k) / float(seg)) * r)
			_c.append(col)
		for k in seg:
			_i.append_array([o, o + 1 + k, o + 1 + (k + 1) % seg])

	func draw_line(a: Vector2, b: Vector2, col: Color, w: float = 1.0) -> void:
		if t != null:
			_quad(a, b, col, w)

	func draw_polyline(p: PackedVector2Array, col: Color, w: float = 1.0) -> void:
		if t != null:
			for k in p.size() - 1:
				_quad(p[k], p[k + 1], col, w)

	func draw_colored_polygon(p: PackedVector2Array, col: Color) -> void:
		if t == null or p.size() < 3:
			return
		# triangula aqui (aceita a lua/forma côncava sem o erro "triangulation failed" a cada quadro)
		var tri := Geometry2D.triangulate_polygon(p)
		if tri.is_empty():
			return
		var o := _p.size()
		_p.append_array(p)
		for k in p.size():
			_c.append(col)
		for k in tri:
			_i.append(o + k)

	func flush() -> void:
		if t != null and not _i.is_empty():
			RenderingServer.canvas_item_add_triangle_array(t.get_canvas_item(), _i, _p, _c)
		_p = PackedVector2Array()
		_c = PackedColorArray()
		_i = PackedInt32Array()

	func draw_text(p: Vector2, s: String, size: int, col: Color) -> void:
		if t != null:
			var fnt: Font = ThemeDB.fallback_font
			t.draw_string_outline(fnt, p + Vector2(-30, size * 0.35), s, HORIZONTAL_ALIGNMENT_CENTER, 60, size, 4, Color(0, 0, 0, 0.45 * col.a))
			t.draw_string(fnt, p + Vector2(-30, size * 0.35), s, HORIZONTAL_ALIGNMENT_CENTER, 60, size, col)

	func draw_arc(c: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w: float = 1.0) -> void:
		if t == null or n < 1:
			return
		var prev := c + Vector2.from_angle(a0) * r
		for k in range(1, n + 1):
			var q := c + Vector2.from_angle(lerpf(a0, a1, float(k) / float(n))) * r
			_quad(prev, q, col, w)
			prev = q


static func hsh(x: float) -> float:
	return fposmod(sin(x * 127.1) * 43758.5453, 1.0)


static func pt(ax: Vector2, pp: Vector2, sc: float, u: float, v: float) -> Vector2:
	return ax * u * sc + pp * v * sc


static func poly(ax: Vector2, pp: Vector2, sc: float, pts: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(pt(ax, pp, sc, p.x, p.y))
	return out


static func sparkle(ca, c: Vector2, r: float, col: Color) -> void:
	ca.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), col, 1.4)
	ca.draw_line(c - Vector2(0, r), c + Vector2(0, r), col, 1.4)
	ca.draw_circle(c, r * 0.35, col)


static func draw(cn, ca, kind: String, t: float, ang: float, sc: float) -> void:
	var ax := Vector2.from_angle(ang)
	var pp := ax.orthogonal()
	match kind:
		"dragon":
			_dragon(cn, ca, t, ax, pp, sc)
		"ice":
			_ice(cn, ca, t, ax, pp, sc)
		"galaxy":
			_galaxy(cn, ca, t, ax, pp, sc)
		"arc":
			_arc(cn, ca, t, ax, pp, sc)
		"eyes":
			_eyes(cn, ca, t, ax, pp, sc)
		"phoenix":
			_phoenix(cn, ca, t, ax, pp, sc)
		"storm":
			_storm(cn, ca, t, ax, pp, sc)
		"raincloud":
			_raincloud(cn, ca, t, ax, pp, sc)
		"prism":
			_prism(cn, ca, t, ax, pp, sc)
		"circuit":
			_circuit(cn, ca, t, ax, pp, sc)
		"corona":
			_corona(cn, ca, t, ax, pp, sc)
		"laurel":
			_laurel(cn, ca, t, ax, pp, sc)
		"blade":
			_blade(cn, ca, t, ax, pp, sc)
		"moon":
			_moon(cn, ca, t, ax, pp, sc)
		"wave":
			_wave(cn, ca, t, ax, pp, sc)
		"gems":
			_gems(cn, ca, t, ax, pp, sc)
		"lava":
			_lava(cn, ca, t, ax, pp, sc)
		"aurora":
			_aurora(cn, ca, t, ax, pp, sc)
		"math":
			_math(cn, ca, t, ax, pp, sc)
		"comet":
			_comet(cn, ca, t, ax, pp, sc)
		"crown":
			_crown(cn, ca, t, ax, pp, sc)
		"neon":
			_neon(cn, ca, t, ax, pp, sc)
		"jade":
			_jade(cn, ca, t, ax, pp, sc)
		"nova":
			_nova(cn, ca, t, ax, pp, sc)
		"rose":
			_rose(cn, ca, t, ax, pp, sc)
		"angel":
			_angel(cn, ca, t, ax, pp, sc)
		"void":
			_void(cn, ca, t, ax, pp, sc)
		"zeus":
			_zeus(cn, ca, t, ax, pp, sc)
		"infinity":
			_infinity(cn, ca, t, ax, pp, sc)
		"heart":
			_heart(cn, ca, t, ax, pp, sc)
		"natal":
			_natal(cn, ca, t, ax, pp, sc)
		"soccer":
			_soccer(cn, ca, t, ax, pp, sc)
		"bluefire":
			_bluefire(cn, ca, t, ax, pp, sc)


static func _dragon(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var o := Vector2.ZERO
	# chifres
	cn.draw_colored_polygon(poly(ax, pp, sc, [Vector2(5, -8), Vector2(-14, -20), Vector2(14, -11)]), Color("e3d3a6"))
	cn.draw_colored_polygon(poly(ax, pp, sc, [Vector2(5, 8), Vector2(-14, 20), Vector2(14, 11)]), Color("e3d3a6"))
	# cabeça
	var head := poly(ax, pp, sc, [Vector2(0, -9), Vector2(10, -13), Vector2(24, -11), Vector2(36, -7), Vector2(43, -4), Vector2(32, -1), Vector2(42, 5), Vector2(35, 9), Vector2(21, 7), Vector2(8, 10), Vector2(0, 9)])
	cn.draw_colored_polygon(head, Color("a31515"))
	var hl := poly(ax, pp, sc, [Vector2(4, -7), Vector2(14, -10), Vector2(28, -8), Vector2(36, -5), Vector2(24, -4), Vector2(10, -4)])
	cn.draw_colored_polygon(hl, Color(1.0, 0.45, 0.25, 0.35))
	head.append(head[0])
	cn.draw_polyline(head, Color("2a0404"), 1.6)
	# espinhos
	for k in 4:
		var u := 6.0 + k * 7.0
		cn.draw_colored_polygon(poly(ax, pp, sc, [Vector2(u, -11), Vector2(u + 3, -17 + k), Vector2(u + 6, -11)]), Color("5a0a0a"))
	# dentes
	for k in 3:
		var u := 33.0 + k * 3.0
		cn.draw_colored_polygon(poly(ax, pp, sc, [Vector2(u, -1.5), Vector2(u + 1.5, 2.0), Vector2(u + 3, -1.5)]), Color("f4efe0"))
	# olho
	var eye := pt(ax, pp, sc, 21.0, -4.5)
	ca.draw_circle(eye, 6.0 * sc, Color(1.0, 0.8, 0.1, 0.30 + 0.18 * sin(t * 6.0)))
	cn.draw_circle(eye, 2.6 * sc, Color("ffe14a"))
	cn.draw_line(eye - pp * 2.0 * sc, eye + pp * 2.0 * sc, Color(0.1, 0.0, 0.0), 1.2)
	# brilho da boca + fogo
	var mouth := pt(ax, pp, sc, 40.0, 1.0)
	ca.draw_circle(mouth, (10.0 + 2.0 * sin(t * 14.0)) * sc, Color(1.0, 0.5, 0.1, 0.35))
	for i in 26:
		var life := fposmod(t * 1.15 + float(i) / 26.0, 1.0)
		var u := 42.0 + life * 86.0
		var v := 1.0 + sin(float(i) * 5.1 + t * 5.0) * life * 17.0
		var r := ((1.0 - life) * 8.5 + 2.0) * sc
		var col := Color(1.0, 1.0 - life * 0.72, 0.25 * (1.0 - life), (1.0 - life) * 0.85)
		ca.draw_circle(pt(ax, pp, sc, u, v), r, col)
		if life < 0.55:
			ca.draw_circle(pt(ax, pp, sc, u, v), r * 0.5, Color(1, 1, 0.8, 0.55 * (1.0 - life)))
	# fagulhas
	for i in 8:
		var life := fposmod(t * 0.7 + float(i) * 0.137, 1.0)
		var u := 44.0 + life * 120.0
		var v := sin(float(i) * 9.1 + t * 2.0) * (10.0 + life * 30.0)
		ca.draw_circle(pt(ax, pp, sc, u, v), 1.5 * sc, Color(1.0, 0.75, 0.2, 1.0 - life))


static func _ice(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	for k in 7:
		var a := (k - 3) * 0.3
		var d := ax.rotated(a)
		var n := d.orthogonal()
		var l := (24.0 + float(k % 3) * 9.0 + 4.0 * sin(t * 1.5 + k)) * sc
		var w := (4.5 + float(k % 2) * 1.5) * sc
		var base := d * 3.0 * sc
		var pts := PackedVector2Array([base, base + d * l * 0.45 + n * w, base + d * l, base + d * l * 0.45 - n * w])
		cn.draw_colored_polygon(pts, Color(0.55, 0.88, 1.0, 0.82))
		var inner := PackedVector2Array([base + d * l * 0.1, base + d * l * 0.5 + n * w * 0.3, base + d * l * 0.9, base + d * l * 0.5 - n * w * 0.5])
		cn.draw_colored_polygon(inner, Color(0.95, 1.0, 1.0, 0.55))
		var edge := PackedVector2Array([pts[0], pts[1], pts[2], pts[3], pts[0]])
		cn.draw_polyline(edge, Color(1, 1, 1, 0.95), 1.3)
	ca.draw_circle(ax * 14.0 * sc, 16.0 * sc, Color(0.4, 0.8, 1.0, 0.16 + 0.06 * sin(t * 2.0)))
	for i in 9:
		var tw := 0.5 + 0.5 * sin(t * 3.0 + float(i) * 1.7)
		var u := 14.0 + float(i) * 7.0
		var v := sin(t * 1.2 + float(i) * 2.1) * (10.0 + float(i) * 1.6)
		sparkle(ca, pt(ax, pp, sc, u, v), (2.0 + tw * 4.5) * sc, Color(0.85, 0.97, 1.0, 0.35 + 0.65 * tw))
	for i in 10:
		var life := fposmod(t * 0.25 + float(i) * 0.1, 1.0)
		var p := pt(ax, pp, sc, 8.0 + hsh(float(i)) * 60.0, (hsh(float(i) + 4.0) - 0.5) * 36.0 + life * 20.0)
		ca.draw_circle(p, 1.4 * sc, Color(1, 1, 1, 0.8 * (1.0 - life)))


static func _galaxy(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 28.0, 0.0)
	ca.draw_circle(c, 30.0 * sc, Color(0.55, 0.25, 1.0, 0.12 + 0.05 * sin(t * 2.0)))
	ca.draw_circle(c, 20.0 * sc, Color(0.3, 0.6, 1.0, 0.10))
	var tilt := 0.45
	var back := PackedVector2Array()
	var front := PackedVector2Array()
	for i in 41:
		var a := float(i) / 40.0 * TAU
		var p := Vector2(cos(a) * 21.0, sin(a) * 6.5).rotated(tilt)
		var q := c + (ax * p.x + pp * p.y) * sc
		if sin(a) < 0.0:
			back.append(q)
		else:
			front.append(q)
	if back.size() > 1:
		cn.draw_polyline(back, Color(0.85, 0.7, 1.0, 0.6), 2.0 * sc)
	cn.draw_circle(c, 11.0 * sc, Color("2b1466"))
	cn.draw_circle(c, 10.0 * sc, Color("5a2fc4"))
	cn.draw_circle(c + Vector2(-2.5, -3.0) * sc, 6.5 * sc, Color("8d63f0"))
	cn.draw_circle(c + Vector2(-4.0, -4.5) * sc, 2.6 * sc, Color(1, 1, 1, 0.55))
	if front.size() > 1:
		cn.draw_polyline(front, Color(0.95, 0.85, 1.0, 0.95), 2.2 * sc)
	# luas
	for m in 2:
		var ph := t * (1.4 + m * 0.9) + m * 2.4
		var p := Vector2(cos(ph) * (30.0 + m * 9.0), sin(ph) * (12.0 + m * 4.0))
		var q := c + (ax * p.x + pp * p.y) * sc
		ca.draw_circle(q, 5.0 * sc, Color(0.5, 0.9, 1.0, 0.28))
		cn.draw_circle(q, 2.6 * sc, Color(0.85, 1.0, 1.0))
	for i in 14:
		var tw := 0.5 + 0.5 * sin(t * 2.5 + float(i) * 2.3)
		var p := pt(ax, pp, sc, 4.0 + hsh(float(i)) * 80.0, (hsh(float(i) + 9.0) - 0.5) * 60.0)
		sparkle(ca, p, (1.5 + tw * 3.2) * sc, Color(1, 1, 1, 0.3 + 0.7 * tw))


static func _arc(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var o := ax * 9.0 * sc
	ca.draw_circle(o, (13.0 + 2.0 * sin(t * 20.0)) * sc, Color(0.3, 0.6, 1.0, 0.28))
	cn.draw_circle(o, 5.0 * sc, Color(0.75, 0.9, 1.0))
	cn.draw_circle(o, 2.4 * sc, Color.WHITE)
	var seed := floorf(t * 14.0)
	for b in 5:
		var a := (hsh(seed * 3.1 + float(b) * 7.7) - 0.5) * 2.6
		var d := ax.rotated(a)
		var n := d.orthogonal()
		var pts := PackedVector2Array([o])
		var cur := o
		for s in 7:
			cur += d * 9.0 * sc + n * (hsh(seed * 5.3 + float(b) * 11.0 + float(s)) - 0.5) * 14.0 * sc
			pts.append(cur)
		ca.draw_polyline(pts, Color(0.35, 0.65, 1.0, 0.28), 6.0 * sc)
		ca.draw_polyline(pts, Color(0.75, 0.92, 1.0, 0.95), 1.8 * sc)
	for i in 6:
		var life := fposmod(t * 1.6 + float(i) * 0.17, 1.0)
		ca.draw_circle(o + ax.rotated((hsh(float(i) + seed) - 0.5) * 3.0) * life * 34.0 * sc, 1.5 * sc, Color(0.7, 0.9, 1.0, 1.0 - life))


static func _eyes(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var blink := fposmod(t, 3.4) < 0.12
	for s in [-1.0, 1.0]:
		var e := pt(ax, pp, sc, 16.0, s * 7.0)
		ca.draw_circle(e, (9.0 + 1.5 * sin(t * 3.0)) * sc, Color(1.0, 0.55, 0.1, 0.33))
		if blink:
			cn.draw_line(e - ax * 5.0 * sc, e + ax * 5.0 * sc, Color(1.0, 0.7, 0.2), 1.8 * sc)
		else:
			var pts := PackedVector2Array([e + ax * 6.0 * sc, e + pp * 3.4 * sc, e - ax * 6.0 * sc, e - pp * 3.4 * sc])
			cn.draw_colored_polygon(pts, Color(1.0, 0.72, 0.15))
			cn.draw_line(e + pp * 2.6 * sc, e - pp * 2.6 * sc, Color(0.05, 0.02, 0.0), 1.6 * sc)
	for i in 3:
		var life := fposmod(t * 0.8 + float(i) * 0.33, 1.0)
		ca.draw_circle(pt(ax, pp, sc, 22.0 + life * 40.0, sin(float(i) * 3.0 + t) * 10.0), 1.8 * sc, Color(1.0, 0.6, 0.2, 1.0 - life))


static func _phoenix(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	ca.draw_circle(ax * 14.0 * sc, 24.0 * sc, Color(1.0, 0.45, 0.1, 0.16 + 0.06 * sin(t * 5.0)))
	for s in [-1.0, 1.0]:
		for k in 6:
			var a: float = s * (0.45 + float(k) * 0.24)
			var d := ax.rotated(a)
			var n := d.orthogonal()
			var ln := (30.0 + float(k) * 7.0) * (1.0 + 0.09 * sin(t * 8.0 + float(k) * 1.3 + s)) * sc
			var w := (6.5 - float(k) * 0.3) * sc
			var b := ax * 5.0 * sc
			var outer := PackedVector2Array([b, b + d * ln * 0.4 + n * w, b + d * ln, b + d * ln * 0.4 - n * w])
			cn.draw_colored_polygon(outer, Color(0.78, 0.1, 0.04, 0.95))
			var mid := PackedVector2Array([b + d * 2.0, b + d * ln * 0.4 + n * w * 0.62, b + d * ln * 0.88, b + d * ln * 0.4 - n * w * 0.62])
			cn.draw_colored_polygon(mid, Color(1.0, 0.5, 0.08, 0.95))
			var inner := PackedVector2Array([b + d * 3.0, b + d * ln * 0.38 + n * w * 0.25, b + d * ln * 0.6, b + d * ln * 0.38 - n * w * 0.25])
			cn.draw_colored_polygon(inner, Color(1.0, 0.92, 0.5, 0.95))
			ca.draw_circle(b + d * ln, 3.2 * sc, Color(1.0, 0.7, 0.2, 0.45))
	cn.draw_circle(ax * 12.0 * sc, 7.0 * sc, Color("ffcf4a"))
	cn.draw_colored_polygon(PackedVector2Array([ax * 17.0 * sc + pp * 3.0 * sc, ax * 27.0 * sc, ax * 17.0 * sc - pp * 3.0 * sc]), Color("ffe9a0"))
	cn.draw_circle(ax * 13.0 * sc + pp * 3.0 * sc, 1.5 * sc, Color(0.4, 0.02, 0.0))
	for i in 16:
		var life := fposmod(t * 0.8 + float(i) * 0.0625, 1.0)
		var p := pt(ax, pp, sc, 10.0 + life * 70.0, sin(float(i) * 6.7 + t * 2.0) * (6.0 + life * 30.0))
		ca.draw_circle(p, (1.0 + (1.0 - life) * 2.6) * sc, Color(1.0, 0.65, 0.15, 1.0 - life))


static func _storm(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 20.0 * sc
	var flash := maxf(0.0, sin(t * 9.0)) * maxf(0.0, sin(t * 3.7))
	ca.draw_circle(c, 34.0 * sc, Color(0.45, 0.5, 1.0, 0.12 + 0.3 * flash))
	for i in 9:
		var a := t * 1.3 + float(i) * TAU / 9.0
		var p := c + Vector2(cos(a), sin(a) * 0.7).rotated(ang_of(ax)) * (15.0 + 4.0 * sin(t * 2.0 + float(i))) * sc
		cn.draw_circle(p, (8.0 + 2.0 * sin(float(i) * 2.0)) * sc, Color(0.2, 0.18, 0.4, 0.82))
		cn.draw_circle(p + Vector2(-1.5, -1.5) * sc, 5.0 * sc, Color(0.35, 0.33, 0.6, 0.85))
	cn.draw_circle(c, 7.0 * sc, Color(0.85, 0.9, 1.0))
	ca.draw_circle(c, 11.0 * sc, Color(0.6, 0.7, 1.0, 0.4))
	var seed := floorf(t * 11.0)
	for b in 5:
		var a := hsh(seed * 3.3 + float(b) * 5.7) * TAU
		var d := Vector2.from_angle(a)
		var n := d.orthogonal()
		var pts := PackedVector2Array([c])
		var cur := c
		for s in 6:
			cur += d * 8.0 * sc + n * (hsh(seed * 7.1 + float(b) * 13.0 + float(s)) - 0.5) * 12.0 * sc
			pts.append(cur)
		ca.draw_polyline(pts, Color(0.5, 0.6, 1.0, 0.3), 6.0 * sc)
		ca.draw_polyline(pts, Color(1.0, 0.97, 0.7, 0.95), 1.8 * sc)


# ---- efeitos exclusivos dos tacos do passe 110-150
# TEMPESTADE: nuvenzinha escura com chuva caindo e um raio de vez em quando
static func _raincloud(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 22.0 * sc
	for i in 5:
		var o := Vector2((float(i) - 2.0) * 7.0, -absf(float(i) - 2.0) * -2.0 - 4.0) * sc
		cn.draw_circle(c + o, (9.0 - absf(float(i) - 2.0)) * sc, Color(0.32, 0.36, 0.46, 0.95))
	cn.draw_circle(c + Vector2(-4, -8) * sc, 7.0 * sc, Color(0.46, 0.5, 0.6, 0.95))
	for k in 7:
		var x := (hsh(float(k) * 3.1) - 0.5) * 30.0
		var ph := fposmod(t * 1.6 + hsh(float(k) * 7.7), 1.0)
		var p := c + Vector2(x, 6.0 + ph * 26.0) * sc
		ca.draw_line(p, p + Vector2(-1.5, 5.0) * sc, Color(0.6, 0.8, 1.0, 0.8 * (1.0 - ph)), 1.6 * sc)
	if fposmod(t, 2.2) < 0.18:
		var pts := PackedVector2Array([c + Vector2(0, 4) * sc])
		var cur: Vector2 = pts[0]
		for s2 in 4:
			cur += Vector2((hsh(floorf(t * 5.0) + float(s2)) - 0.5) * 10.0, 7.0) * sc
			pts.append(cur)
		ca.draw_polyline(pts, Color(0.7, 0.85, 1.0, 0.4), 5.0 * sc)
		ca.draw_polyline(pts, Color(1, 1, 0.9, 1.0), 1.6 * sc)


# CRISTAL RUBI: cristal vermelho lapidado girando, com raios de luz saindo
static func _prism(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 24.0 * sc
	for k in 6:
		var a := t * 0.8 + float(k) * TAU / 6.0
		var d := Vector2.from_angle(a)
		ca.draw_colored_polygon(PackedVector2Array([c + d.orthogonal() * 2.5 * sc, c + d * 40.0 * sc, c - d.orthogonal() * 2.5 * sc]), Color(1.0, 0.35, 0.45, 0.10 + 0.08 * sin(t * 3.0 + float(k))))
	var w := 13.0 * sc * (0.75 + 0.25 * cos(t * 1.7))
	var h := 18.0 * sc
	var top := c + Vector2(0, -h)
	var bot := c + Vector2(0, h)
	var l := c + Vector2(-w, 0)
	var r := c + Vector2(w, 0)
	var mid := c + Vector2(w * sin(t * 1.7) * 0.6, 0)
	cn.draw_colored_polygon(PackedVector2Array([top, l, mid]), Color("b3122a"))
	cn.draw_colored_polygon(PackedVector2Array([top, mid, r]), Color("ff3b56"))
	cn.draw_colored_polygon(PackedVector2Array([bot, mid, l]), Color("7a0618"))
	cn.draw_colored_polygon(PackedVector2Array([bot, r, mid]), Color("d81e3c"))
	cn.draw_polyline(PackedVector2Array([top, l, bot, r, top]), Color(1, 0.8, 0.85, 0.8), 1.2 * sc)
	ca.draw_circle(top + Vector2(2, 5) * sc, 2.5 * sc, Color(1, 1, 1, 0.5 + 0.5 * sin(t * 4.0)))


# CIRCUITO QUÂNTICO: núcleo com trilhas em ângulo reto e pulsos de luz correndo para fora
static func _circuit(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 22.0 * sc
	for k in 6:
		var a := float(k) * TAU / 6.0 + 0.3
		var d := Vector2.from_angle(a)
		var bend := d.rotated(PI / 4.0 * (1.0 if k % 2 == 0 else -1.0))
		var p1 := c + d * 14.0 * sc
		var p2 := p1 + bend * 16.0 * sc
		cn.draw_line(c, p1, Color(0.1, 0.9, 0.7, 0.75), 2.0 * sc)
		cn.draw_line(p1, p2, Color(0.1, 0.9, 0.7, 0.75), 2.0 * sc)
		cn.draw_circle(p2, 3.0 * sc, Color("e8d27a"))
		var ph := fposmod(t * 1.2 + float(k) * 0.17, 1.0)
		var pz: Vector2 = c.lerp(p1, minf(1.0, ph * 2.0)) if ph < 0.5 else p1.lerp(p2, (ph - 0.5) * 2.0)
		ca.draw_circle(pz, 4.0 * sc, Color(0.4, 1.0, 0.85, 0.9))
	var q := PackedVector2Array([c + Vector2(-7, -7) * sc, c + Vector2(7, -7) * sc, c + Vector2(7, 7) * sc, c + Vector2(-7, 7) * sc])
	cn.draw_colored_polygon(q, Color(0.03, 0.12, 0.12))
	cn.draw_polyline(q + PackedVector2Array([q[0]]), Color(0.2, 1.0, 0.8, 0.9), 1.5 * sc)
	ca.draw_circle(c, 5.0 * sc, Color(0.3, 1.0, 0.8, 0.5 + 0.4 * sin(t * 5.0)))


# ECLIPSE: disco negro com a coroa de fogo tremulando e o "anel de diamante" girando
static func _corona(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 24.0 * sc
	var R := 15.0 * sc
	for k in 24:
		var a := float(k) * TAU / 24.0
		var ln := R * (1.35 + 0.45 * hsh(float(k) * 1.7 + floorf(t * 6.0) * 0.13) + 0.15 * sin(t * 3.0 + float(k)))
		ca.draw_line(c + Vector2.from_angle(a) * R, c + Vector2.from_angle(a) * ln, Color(1.0, 0.55, 0.12, 0.55), 3.0 * sc)
	ca.draw_circle(c, R * 1.25, Color(1.0, 0.7, 0.3, 0.25))
	cn.draw_circle(c, R, Color(0.0, 0.0, 0.0))
	cn.draw_arc(c, R, 0, TAU, 36, Color(1.0, 0.85, 0.6, 0.9), 1.4 * sc)
	var dp := c + Vector2.from_angle(t * 0.9) * R
	ca.draw_circle(dp, 6.0 * sc, Color(1, 0.95, 0.85, 0.5))
	ca.draw_circle(dp, 2.6 * sc, Color.WHITE)


# SUPREMO: coroa de louros de platina com uma estrela de safira flutuando no centro
static func _laurel(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 24.0 * sc
	ca.draw_circle(c, 30.0 * sc, Color(0.6, 0.85, 1.0, 0.10 + 0.05 * sin(t * 2.0)))
	for side: float in [-1.0, 1.0]:
		for k in 6:
			var a := PI * 0.5 + side * (0.35 + float(k) * 0.38)
			var p := c + Vector2.from_angle(a) * 18.0 * sc
			var dir := Vector2.from_angle(a + side * PI * 0.5)
			var leaf := PackedVector2Array([p - dir * 5.0 * sc, p + dir.orthogonal() * 2.6 * sc, p + dir * 5.0 * sc, p - dir.orthogonal() * 2.6 * sc])
			cn.draw_colored_polygon(leaf, Color(0.86, 0.9, 0.96) if k % 2 == 0 else Color(0.7, 0.76, 0.86))
	var st := PackedVector2Array()
	var bob := sin(t * 2.0) * 2.0 * sc
	for k in 10:
		var rr := (9.0 if k % 2 == 0 else 4.0) * sc
		st.append(c + Vector2(0, bob) + Vector2.from_angle(-PI / 2.0 + float(k) * TAU / 10.0 + t * 0.5) * rr)
	cn.draw_colored_polygon(st, Color("2a6fe0"))
	cn.draw_polyline(st + PackedVector2Array([st[0]]), Color("bfe2ff"), 1.2 * sc)
	ca.draw_circle(c + Vector2(-2, -3) * sc + Vector2(0, bob), 2.0 * sc, Color(1, 1, 1, 0.8))


static func ang_of(v: Vector2) -> float:
	return v.angle()


static func _blade(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	ca.draw_circle(pt(ax, pp, sc, 46.0, 0.0), 46.0 * sc, Color(1.0, 0.18, 0.3, 0.12 + 0.05 * sin(t * 2.0)))
	# sol vermelho
	var sun := pt(ax, pp, sc, 50.0, -4.0)
	ca.draw_circle(sun, 46.0 * sc, Color(1.0, 0.25, 0.3, 0.16 + 0.05 * sin(t * 1.6)))
	cn.draw_circle(sun, 32.0 * sc, Color("c4142e"))
	cn.draw_circle(sun, 28.0 * sc, Color("e32a40"))
	ca.draw_arc(sun, 32.0 * sc, 0, TAU, 40, Color(1.0, 0.6, 0.6, 0.5), 2.0 * sc)
	# galho de cerejeira
	var br := PackedVector2Array()
	for i in 13:
		var s := float(i) / 12.0
		br.append(pt(ax, pp, sc, 4.0 + s * 100.0, 14.0 - sin(s * 3.0) * 24.0 + s * s * 14.0))
	cn.draw_polyline(br, Color("2a140c"), 4.2 * sc)
	cn.draw_polyline(br, Color("4a2616"), 2.4 * sc)
	var twig := [[4, -12.0], [7, 14.0], [9, -10.0]]
	var tips := []
	for tw in twig:
		var p0: Vector2 = br[tw[0]]
		var p1 := p0 + (ax * 14.0 + pp * float(tw[1]) * 1.4) * sc
		cn.draw_line(p0, p1, Color("3a1d10"), 2.2 * sc)
		tips.append(p1)
	var fl := [br[3], br[6], br[8], br[11], br[12]] + tips
	for i in fl.size():
		var p: Vector2 = fl[i]
		var big := 7.2 if i % 2 == 0 else 5.6
		var r := float(i) * 1.3 + sin(t * 0.8 + float(i)) * 0.15
		ca.draw_circle(p, big * 2.0 * sc, Color(1.0, 0.5, 0.7, 0.18))
		for k in 5:
			var d := Vector2.from_angle(r + float(k) * TAU / 5.0)
			cn.draw_circle(p + d * big * 0.62 * sc, big * 0.52 * sc, Color("ffb3cf"))
			cn.draw_circle(p + d * big * 0.5 * sc, big * 0.3 * sc, Color("ffe1ec"))
		cn.draw_circle(p, big * 0.3 * sc, Color("ffd34a"))
	for i in 18:
		var life := fposmod(t * 0.3 + float(i) * 0.0556, 1.0)
		var sway := sin(t * 1.7 + float(i) * 2.3) * 8.0
		var p := pt(ax, pp, sc, 4.0 + hsh(float(i)) * 96.0 + life * 10.0, (hsh(float(i) + 3.0) - 0.5) * 60.0 + life * 30.0 + sway)
		var r := t * 1.5 + float(i) * 1.7
		var al := sin(life * PI)
		var big := 3.4 if i % 3 == 0 else 2.3
		var pc := Color(1.0, 0.62, 0.78, 0.95 * al)
		for k in 5:
			var d := Vector2.from_angle(r + float(k) * TAU / 5.0)
			cn.draw_colored_polygon(PackedVector2Array([p, p + d.rotated(0.45) * big * 1.3 * sc, p + d * big * 2.0 * sc, p + d.rotated(-0.45) * big * 1.3 * sc]), pc)
		cn.draw_circle(p, big * 0.45 * sc, Color(1.0, 0.86, 0.3, al))
		ca.draw_circle(p, big * 2.2 * sc, Color(1.0, 0.4, 0.6, 0.12 * al))


static func _moon(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 26.0, 0.0)
	ca.draw_circle(c, 34.0 * sc, Color(0.6, 0.72, 1.0, 0.13 + 0.05 * sin(t * 1.5)))
	var pts := PackedVector2Array()
	for i in 21:
		var a := -2.4 + float(i) / 20.0 * 4.8
		pts.append(c + (ax * cos(a) + pp * sin(a)) * 17.0 * sc)
	for i in 21:
		var a := 2.2 - float(i) / 20.0 * 4.4
		pts.append(c + (ax * (cos(a) * 14.0 + 8.0) + pp * sin(a) * 15.0) * sc)
	cn.draw_colored_polygon(pts, Color("f4f1d6"))
	ca.draw_colored_polygon(pts, Color(1.0, 1.0, 0.85, 0.25))
	for e in [-1.0, 1.0]:
		var ep := pt(ax, pp, sc, 40.0, e * 5.0)
		ca.draw_circle(ep, 4.0 * sc, Color(1.0, 0.85, 0.2, 0.4))
		cn.draw_colored_polygon(PackedVector2Array([ep + ax * 3.0 * sc, ep + pp * 1.4 * sc, ep - ax * 3.0 * sc, ep - pp * 1.4 * sc]), Color(1.0, 0.9, 0.3))
	for i in 12:
		var tw := 0.5 + 0.5 * sin(t * 2.7 + float(i) * 2.1)
		sparkle(ca, pt(ax, pp, sc, 4.0 + hsh(float(i)) * 80.0, (hsh(float(i) + 7.0) - 0.5) * 60.0), (1.4 + tw * 3.0) * sc, Color(0.85, 0.92, 1.0, 0.3 + 0.7 * tw))
	for i in 5:
		var life := fposmod(t * 0.2 + float(i) * 0.2, 1.0)
		ca.draw_circle(pt(ax, pp, sc, 6.0 + life * 70.0, sin(float(i) * 3.0 + t * 0.7) * 14.0), (6.0 + life * 8.0) * sc, Color(0.7, 0.8, 1.0, 0.09 * (1.0 - life)))


static func _wave(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 22.0 * sc
	ca.draw_circle(c, 30.0 * sc, Color(0.2, 0.7, 1.0, 0.14))
	for arm in 2:
		var pts := PackedVector2Array()
		for i in 44:
			var a := float(i) * 0.3 - t * 3.0 + float(arm) * PI
			var r := (4.0 + float(i) * 0.65) * sc
			pts.append(c + Vector2(cos(a), sin(a) * 0.8).rotated(ax.angle()) * r)
		cn.draw_polyline(pts, Color(0.1, 0.55, 0.9, 0.9), 5.0 * sc)
		cn.draw_polyline(pts, Color(0.35, 0.85, 0.95, 0.95), 3.0 * sc)
		ca.draw_polyline(pts, Color(0.9, 1.0, 1.0, 0.5), 1.2 * sc)
	for i in 12:
		var life := fposmod(t * 0.6 + float(i) * 0.083, 1.0)
		var p := pt(ax, pp, sc, 6.0 + life * 62.0, sin(float(i) * 4.1 + t) * (8.0 + life * 20.0))
		ca.draw_arc(p, (1.5 + life * 3.0) * sc, 0, TAU, 12, Color(0.8, 0.97, 1.0, 1.0 - life), 1.2)


static func _gems(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 22.0 * sc
	ca.draw_circle(c, 32.0 * sc, Color(0.2, 1.0, 0.55, 0.12 + 0.05 * sin(t * 2.0)))
	for i in 5:
		var a := t * 1.2 + float(i) * TAU / 5.0
		var p := c + Vector2(cos(a), sin(a) * 0.6).rotated(ax.angle()) * 20.0 * sc
		var z := 0.75 + 0.25 * sin(a)
		var r := (7.0 + 2.0 * z) * sc
		var hexa := PackedVector2Array()
		for k in 6:
			hexa.append(p + Vector2.from_angle(float(k) * TAU / 6.0 + 0.5) * r)
		cn.draw_colored_polygon(hexa, Color(0.05, 0.62, 0.35))
		var top := PackedVector2Array([p, hexa[0], hexa[1], hexa[2]])
		cn.draw_colored_polygon(top, Color(0.35, 0.95, 0.65, 0.9))
		cn.draw_colored_polygon(PackedVector2Array([p, hexa[3], hexa[4], hexa[5]]), Color(0.02, 0.4, 0.22))
		hexa.append(hexa[0])
		cn.draw_polyline(hexa, Color(0.85, 1.0, 0.9, 0.9), 1.1)
		sparkle(ca, p + Vector2(-r * 0.3, -r * 0.3), (1.0 + 2.5 * maxf(0.0, sin(t * 4.0 + float(i) * 2.0))) * sc, Color(1, 1, 1, 0.9))
	var cr := c
	cn.draw_colored_polygon(PackedVector2Array([cr + pp * 8.0 * sc, cr + pp * 5.0 * sc + ax * 9.0 * sc, cr + ax * 4.0 * sc, cr - pp * 5.0 * sc + ax * 9.0 * sc, cr - pp * 8.0 * sc, cr]), Color("e8c548"))


static func _lava(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := ax * 20.0 * sc
	for i in 7:
		var life := fposmod(t * 0.35 + float(i) * 0.143, 1.0)
		cn.draw_circle(c + ax * (10.0 + life * 60.0) * sc + pp * sin(float(i) * 3.0 + t) * 10.0 * sc, (6.0 + life * 10.0) * sc, Color(0.12, 0.1, 0.1, 0.5 * (1.0 - life)))
	ca.draw_circle(c, (30.0 + 3.0 * sin(t * 4.0)) * sc, Color(1.0, 0.35, 0.05, 0.2))
	cn.draw_circle(c, 14.0 * sc, Color(0.28, 0.07, 0.03))
	cn.draw_circle(c, 12.0 * sc, Color(0.85, 0.2, 0.03))
	cn.draw_circle(c + Vector2(-1.0, -1.0) * sc, 8.5 * sc, Color(1.0, 0.55, 0.05))
	cn.draw_circle(c + Vector2(-2.0, -2.0) * sc, 4.5 * sc, Color(1.0, 0.92, 0.45))
	for k in 5:
		var a := float(k) * 1.26 + 0.4
		var d := Vector2.from_angle(a)
		cn.draw_line(c + d * 8.0 * sc, c + d * 13.0 * sc, Color(0.2, 0.04, 0.02), 2.0 * sc)
	for i in 20:
		var life := fposmod(t * 0.9 + float(i) * 0.05, 1.0)
		var p := pt(ax, pp, sc, 14.0 + life * 80.0, sin(float(i) * 5.3 + t * 2.0) * (5.0 + life * 24.0))
		ca.draw_circle(p, (1.0 + (1.0 - life) * 2.4) * sc, Color(1.0, 0.55 + 0.3 * (1.0 - life), 0.1, 1.0 - life))


static func _aurora(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var cols := [Color(0.2, 1.0, 0.65), Color(0.35, 0.8, 1.0), Color(0.75, 0.45, 1.0)]
	for r in 3:
		var prev := Vector2.ZERO
		for i in 26:
			var u := 4.0 + float(i) * 4.2
			var v := sin(u * 0.11 - t * 2.2 + float(r) * 1.7) * (5.0 + u * 0.16) + (float(r) - 1.0) * 9.0
			var p := pt(ax, pp, sc, u, v)
			if i > 0:
				var fade := 1.0 - float(i) / 26.0
				var col: Color = cols[r]
				ca.draw_line(prev, p, Color(col.r, col.g, col.b, 0.28 * fade), 9.0 * sc)
				ca.draw_line(prev, p, Color(col.r, col.g, col.b, 0.9 * fade), 2.6 * sc)
			prev = p
	ca.draw_circle(ax * 6.0 * sc, 9.0 * sc, Color(0.6, 1.0, 0.9, 0.3))
	for i in 12:
		var tw := 0.5 + 0.5 * sin(t * 3.0 + float(i) * 1.9)
		sparkle(ca, pt(ax, pp, sc, 6.0 + hsh(float(i)) * 90.0, (hsh(float(i) + 5.0) - 0.5) * 50.0), (1.2 + tw * 3.0) * sc, Color(1, 1, 1, 0.3 + 0.7 * tw))


# katana de verdade: cabo trançado, guarda dourada e lâmina curva com hamon
static func _katana(cn, ca, t: float, o: Vector2, d: Vector2, sc: float, ph: float) -> void:
	var n := d.orthogonal()
	var P := func(u: float, v: float) -> Vector2:
		return o + (d * u + n * v) * sc
	# cabo
	var hw := 3.6
	cn.draw_colored_polygon(PackedVector2Array([P.call(0.0, -hw), P.call(24.0, -hw), P.call(24.0, hw), P.call(0.0, hw)]), Color("1a0b0b"))
	for k in 6:
		var u := 2.0 + float(k) * 3.8
		cn.draw_colored_polygon(PackedVector2Array([P.call(u, 0.0), P.call(u + 1.9, -hw), P.call(u + 3.8, 0.0), P.call(u + 1.9, hw)]), Color("b0121f"))
		cn.draw_circle(P.call(u + 1.9, 0.0), 0.9 * sc, Color("f2e8d8"))
	cn.draw_circle(P.call(0.0, 0.0), 3.4 * sc, Color("c9a23a"))
	# guarda (tsuba)
	cn.draw_circle(P.call(25.5, 0.0), 7.5 * sc, Color("7a5a14"))
	cn.draw_circle(P.call(25.5, 0.0), 6.2 * sc, Color("e2bb4a"))
	cn.draw_circle(P.call(25.5, 0.0), 3.0 * sc, Color("3a2a08"))
	cn.draw_colored_polygon(PackedVector2Array([P.call(27.0, -3.0), P.call(31.0, -3.0), P.call(31.0, 3.0), P.call(27.0, 3.0)]), Color("e8c45a"))
	# lâmina curva
	var back := PackedVector2Array()
	var edge := PackedVector2Array()
	var hamon := PackedVector2Array()
	var N := 16
	for i in N + 1:
		var s := float(i) / float(N)
		var u := 31.0 + s * 74.0
		var c := -s * s * 7.0
		var w := 3.4 * (1.0 - 0.3 * s)
		if s > 0.9:
			w *= (1.0 - s) / 0.1
		back.append(P.call(u, c - w))
		edge.append(P.call(u, c + w))
		hamon.append(P.call(u, c + w * (0.15 + 0.22 * sin(s * 40.0))))
	var blade := back.duplicate()
	var er := edge.duplicate()
	er.reverse()
	blade.append_array(er)
	cn.draw_colored_polygon(blade, Color("9aa3b0"))
	var hi := hamon.duplicate()
	hi.append_array(er)
	cn.draw_colored_polygon(hi, Color("eef3f8"))
	cn.draw_polyline(back, Color("5c6470"), 1.0)
	ca.draw_polyline(edge, Color(1.0, 0.45, 0.6, 0.35 + 0.25 * sin(t * 3.0 + ph * 6.0)), 3.0 * sc)
	ca.draw_polyline(edge, Color(1, 1, 1, 0.5), 1.0)
	var g := fposmod(t * 0.7 + ph, 1.5)
	if g < 1.0:
		var gi := clampi(int(g * float(N)), 0, N)
		sparkle(ca, edge[gi], (5.0 + 4.0 * sin(g * PI)) * sc, Color(1, 1, 1, sin(g * PI)))


static func _math(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 34.0, 0.0)
	ca.draw_circle(c, 40.0 * sc, Color(0.2, 0.9, 1.0, 0.12 + 0.04 * sin(t * 2.0)))
	# órbitas como um átomo / gráfico
	for o in 2:
		var pts := PackedVector2Array()
		for i in 33:
			var a := float(i) / 32.0 * TAU
			pts.append(c + Vector2(cos(a) * 30.0, sin(a) * 12.0).rotated(ax.angle() + float(o) * 1.1 + t * 0.3) * sc)
		ca.draw_polyline(pts, Color(0.4, 0.95, 1.0, 0.45), 1.6 * sc)
	cn.draw_circle(c, 12.0 * sc, Color("0d2a24"))
	ca.draw_arc(c, 12.0 * sc, 0, TAU, 32, Color(0.4, 1.0, 1.0, 0.9), 2.0 * sc)
	cn.draw_text(c, "π", int(18.0 * sc), Color("ffd34a"))
	var syms := ["+", "×", "÷", "=", "√", "7", "3", "1", "4", "∞"]
	for i in syms.size():
		var a := t * 0.9 + float(i) * TAU / float(syms.size())
		var r := (34.0 + 6.0 * sin(t * 1.7 + float(i))) * sc
		var p := c + Vector2(cos(a) * r, sin(a) * r * 0.55).rotated(ax.angle())
		var tw := 0.6 + 0.4 * sin(t * 3.0 + float(i) * 1.3)
		var col: Color = [Color(0.4, 1.0, 1.0), Color(1.0, 0.85, 0.3), Color(1, 1, 1), Color(1.0, 0.45, 0.6)][i % 4]
		col.a = tw
		cn.draw_text(p, syms[i], int(15.0 * sc), col)


# COMETA: uma bola de luz orbitando a ponta com cauda azul e poeira de estrelas
static func _comet(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 22.0, 0.0)
	ca.draw_circle(c, 26.0 * sc, Color(0.3, 0.6, 1.0, 0.10 + 0.04 * sin(t * 2.0)))
	for k in 2:
		var ph := t * (2.2 + k * 0.7) + k * PI
		var tail := PackedVector2Array()
		for i in 18:
			var a := ph - float(i) * 0.09
			var r := 20.0 + 3.0 * sin(a * 2.0)
			tail.append(c + (ax * cos(a) * r + pp * sin(a) * r * 0.55) * sc)
		for i in range(tail.size() - 1):
			var f := 1.0 - float(i) / tail.size()
			ca.draw_line(tail[i], tail[i + 1], Color(0.45, 0.8, 1.0, 0.55 * f), (6.0 * f + 1.0) * sc)
			ca.draw_line(tail[i], tail[i + 1], Color(0.9, 0.97, 1.0, 0.8 * f), (2.0 * f + 0.5) * sc)
		var hd: Vector2 = tail[0]
		ca.draw_circle(hd, 7.0 * sc, Color(0.6, 0.85, 1.0, 0.35))
		cn.draw_circle(hd, 3.6 * sc, Color(1.0, 1.0, 0.95))
	# núcleo: pequeno planeta gelado
	cn.draw_circle(c, 7.5 * sc, Color("123a7a"))
	cn.draw_circle(c + Vector2(-1.5, -1.5) * sc, 5.5 * sc, Color("3d8bff"))
	cn.draw_circle(c + Vector2(-2.6, -2.8) * sc, 2.2 * sc, Color(1, 1, 1, 0.7))
	for i in 12:
		var life := fposmod(t * 0.4 + float(i) / 12.0, 1.0)
		var p := pt(ax, pp, sc, 6.0 + life * 70.0, (hsh(float(i)) - 0.5) * 40.0 * (0.3 + life))
		sparkle(ca, p, (1.2 + (1.0 - life) * 2.8) * sc, Color(0.8, 0.95, 1.0, 0.9 * (1.0 - life)))


# IMPERADOR: coroa de ouro flutuando, joias brilhando e chuva de faíscas douradas
static func _crown(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var bob := sin(t * 2.0) * 2.0
	var u0 := 16.0 + bob
	ca.draw_circle(pt(ax, pp, sc, u0 + 12.0, 0.0), 24.0 * sc, Color(1.0, 0.8, 0.3, 0.14 + 0.06 * sin(t * 3.0)))
	# a coroa fica "em pé" apontando para fora da ponta do taco
	var base := [Vector2(u0, -13), Vector2(u0 + 7, -13), Vector2(u0 + 7, 13), Vector2(u0, 13)]
	cn.draw_colored_polygon(poly(ax, pp, sc, base), Color("b8860b"))
	var top := [Vector2(u0 + 7, -13), Vector2(u0 + 24, -16), Vector2(u0 + 13, -7), Vector2(u0 + 27, 0), Vector2(u0 + 13, 7), Vector2(u0 + 24, 16), Vector2(u0 + 7, 13)]
	cn.draw_colored_polygon(poly(ax, pp, sc, top), Color("f2c230"))
	cn.draw_polyline(poly(ax, pp, sc, top + [top[0]]), Color("fff1a8"), 1.4 * sc)
	cn.draw_line(pt(ax, pp, sc, u0 + 3.5, -13), pt(ax, pp, sc, u0 + 3.5, 13), Color("ffe58a"), 1.6 * sc)
	# joias nas pontas e na faixa
	var gems := [[Vector2(u0 + 24, -16), Color("ff2d55")], [Vector2(u0 + 27, 0), Color("3ddc84")], [Vector2(u0 + 24, 16), Color("4f8bff")], [Vector2(u0 + 3.5, 0), Color("ff2d55")]]
	for i in gems.size():
		var gp: Vector2 = pt(ax, pp, sc, gems[i][0].x, gems[i][0].y)
		var gc: Color = gems[i][1]
		var tw := 0.5 + 0.5 * sin(t * 4.0 + i * 1.7)
		ca.draw_circle(gp, (4.0 + tw * 3.0) * sc, Color(gc.r, gc.g, gc.b, 0.35))
		cn.draw_circle(gp, 2.6 * sc, gc)
		cn.draw_circle(gp + Vector2(-0.8, -0.8) * sc, 1.0 * sc, Color(1, 1, 1, 0.8))
	# faíscas douradas caindo
	for i in 14:
		var life := fposmod(t * 0.35 + float(i) / 14.0, 1.0)
		var p := pt(ax, pp, sc, u0 + 30.0 + hsh(float(i)) * 30.0 - life * 10.0, (hsh(float(i) + 3.0) - 0.5) * 50.0)
		var tw2 := 0.5 + 0.5 * sin(t * 6.0 + float(i))
		sparkle(ca, p, (1.4 + tw2 * 2.6) * sc, Color(1.0, 0.86, 0.4, 0.85 * (1.0 - life)))


# ---------------------------------------------------------------- tacos ELITE

# NEON CYBER: anéis de neon pulsando, quadradinhos de "pixel" saindo e um losango holográfico
static func _neon(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 20.0, 0.0)
	for k in 3:
		var ph := fposmod(t * 0.9 + float(k) / 3.0, 1.0)
		var col := Color(1.0, 0.24, 0.94, (1.0 - ph) * 0.7) if k % 2 == 0 else Color(0.24, 0.94, 1.0, (1.0 - ph) * 0.7)
		ca.draw_arc(c, (6.0 + ph * 30.0) * sc, 0, TAU, 32, col, 2.4 * sc)
	var rot := t * 1.6
	var dm := PackedVector2Array()
	for k in 4:
		var a := rot + float(k) * PI / 2.0
		dm.append(c + (ax * cos(a) + pp * sin(a)) * 11.0 * sc)
	cn.draw_colored_polygon(dm, Color(0.08, 0.02, 0.16, 0.9))
	var dl := dm.duplicate()
	dl.append(dm[0])
	ca.draw_polyline(dl, Color(0.24, 0.94, 1.0, 0.95), 2.2 * sc)
	ca.draw_circle(c, 4.0 * sc, Color(1.0, 0.3, 0.95, 0.8 + 0.2 * sin(t * 9.0)))
	for i in 14:
		var life := fposmod(t * 0.8 + float(i) / 14.0, 1.0)
		var p := pt(ax, pp, sc, 12.0 + life * 80.0, (hsh(float(i) * 3.3) - 0.5) * 50.0 * (0.4 + life))
		var sz := (1.0 + (1.0 - life) * 3.5) * sc
		var col2 := Color(1.0, 0.24, 0.94, 1.0 - life) if i % 2 == 0 else Color(0.24, 0.94, 1.0, 1.0 - life)
		if fposmod(t * 12.0 + float(i), 3.0) < 2.4:
			ca.draw_colored_polygon(PackedVector2Array([p + Vector2(-sz, -sz), p + Vector2(sz, -sz), p + Vector2(sz, sz), p + Vector2(-sz, sz)]), col2)


# SERPENTE DE JADE: cabeça de cobra de jade com olhos dourados e língua que sai
static func _jade(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var sway := sin(t * 2.2) * 3.0
	var o := Vector2(0, sway)
	# pescoço ondulando
	var neck := PackedVector2Array()
	for i in 10:
		var u := float(i) * 2.2
		neck.append(pt(ax, pp, sc, u, sin(t * 2.2 - u * 0.25) * 3.0))
	cn.draw_polyline(neck, Color("0f6a42"), 9.0 * sc)
	cn.draw_polyline(neck, Color("2fbf78"), 4.0 * sc)
	var head := [Vector2(18, -8), Vector2(30, -9), Vector2(40, -5), Vector2(44, 0), Vector2(40, 5), Vector2(30, 9), Vector2(18, 8), Vector2(14, 0)]
	var hp := PackedVector2Array()
	for q in head:
		hp.append(pt(ax, pp, sc, q.x, q.y + o.y))
	cn.draw_colored_polygon(hp, Color("138a55"))
	var hl := PackedVector2Array()
	for q in [Vector2(20, -6), Vector2(32, -6), Vector2(40, -3), Vector2(30, -2), Vector2(20, -2)]:
		hl.append(pt(ax, pp, sc, q.x, q.y + o.y))
	cn.draw_colored_polygon(hl, Color(0.6, 1.0, 0.75, 0.35))
	var hc := hp.duplicate()
	hc.append(hp[0])
	cn.draw_polyline(hc, Color("e3b341"), 1.6 * sc)
	for sgn in [-1.0, 1.0]:
		var eye := pt(ax, pp, sc, 32.0, 4.5 * sgn + o.y)
		ca.draw_circle(eye, 4.5 * sc, Color(1.0, 0.85, 0.2, 0.35 + 0.2 * sin(t * 5.0)))
		cn.draw_circle(eye, 2.2 * sc, Color("ffd34a"))
		cn.draw_line(eye - ax * 1.6 * sc, eye + ax * 1.6 * sc, Color(0.05, 0.05, 0.0), 1.0 * sc)
	var tl := fposmod(t * 1.3, 1.0)
	if tl < 0.35:
		var ext := sin(tl / 0.35 * PI) * 14.0
		var tip := pt(ax, pp, sc, 44.0 + ext, o.y)
		cn.draw_line(pt(ax, pp, sc, 43.0, o.y), tip, Color("e0203a"), 1.6 * sc)
		cn.draw_line(tip, tip + (ax * 3.0 + pp * 2.5) * sc, Color("e0203a"), 1.2 * sc)
		cn.draw_line(tip, tip + (ax * 3.0 - pp * 2.5) * sc, Color("e0203a"), 1.2 * sc)
	for i in 8:
		var life := fposmod(t * 0.5 + float(i) / 8.0, 1.0)
		var p := pt(ax, pp, sc, 10.0 + life * 60.0, sin(float(i) * 2.3 + t) * 22.0 * life)
		sparkle(ca, p, (1.0 + (1.0 - life) * 2.5) * sc, Color(0.4, 1.0, 0.65, 0.9 * (1.0 - life)))


# SUPERNOVA: estrela pulsando com raios girando e faíscas sendo lançadas
static func _nova(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 22.0, 0.0)
	var pul := 0.8 + 0.25 * sin(t * 5.0)
	ca.draw_circle(c, 30.0 * sc * pul, Color(1.0, 0.45, 0.1, 0.12))
	ca.draw_circle(c, 18.0 * sc * pul, Color(0.8, 0.3, 1.0, 0.18))
	for k in 10:
		var a := t * 0.7 + float(k) * TAU / 10.0
		var ln := (16.0 + 10.0 * hsh(float(k) + floor(t * 3.0))) * pul
		var d := ax * cos(a) + pp * sin(a)
		ca.draw_line(c, c + d * ln * sc, Color(1.0, 0.75, 0.35, 0.55), 2.6 * sc)
	var ph := fposmod(t * 0.7, 1.0)
	ca.draw_arc(c, (8.0 + ph * 40.0) * sc, 0, TAU, 36, Color(1.0, 0.6, 0.9, 0.7 * (1.0 - ph)), 2.0 * sc)
	cn.draw_circle(c, 8.0 * sc * pul, Color(1.0, 0.7, 0.3))
	ca.draw_circle(c, 6.0 * sc * pul, Color(1.0, 1.0, 0.9, 0.95))
	for i in 18:
		var life := fposmod(t * 0.9 + float(i) / 18.0, 1.0)
		var a2 := hsh(float(i) * 7.1) * TAU
		var p := c + (ax * cos(a2) + pp * sin(a2)) * (10.0 + life * 55.0) * sc
		ca.draw_circle(p, (2.4 * (1.0 - life) + 0.6) * sc, Color(1.0, 0.8 - life * 0.5, 0.4, 1.0 - life))


# ROSA NEGRA: rosa vermelha girando devagar com pétalas caindo
static func _rose(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 20.0, 0.0)
	ca.draw_circle(c, 24.0 * sc, Color(1.0, 0.1, 0.2, 0.10 + 0.05 * sin(t * 2.0)))
	# folhas
	for sgn in [-1.0, 1.0]:
		var lf := PackedVector2Array()
		for j in 12:
			var a := float(j) / 12.0 * TAU
			lf.append(pt(ax, pp, sc, 8.0 + cos(a) * 9.0, sgn * (12.0 + sin(a) * 4.0)))
		cn.draw_colored_polygon(lf, Color("0f4a18"))
	# camadas de pétalas
	for layer in 4:
		var rr := 13.0 - float(layer) * 3.0
		var n := 6 - layer
		var col := Color(0.45 + 0.15 * layer, 0.02, 0.06 + 0.02 * layer)
		for k in n:
			var a := t * (0.25 + 0.1 * layer) + float(k) * TAU / float(n) + float(layer)
			var pc := c + (ax * cos(a) + pp * sin(a)) * rr * 0.55 * sc
			cn.draw_circle(pc, rr * 0.62 * sc, col)
	cn.draw_circle(c, 3.0 * sc, Color("3a0008"))
	ca.draw_circle(c + (ax * 3.0 - pp * 4.0) * sc, 1.6 * sc, Color(1, 1, 1, 0.6 + 0.4 * sin(t * 3.0)))
	for i in 7:
		var life := fposmod(t * 0.35 + float(i) / 7.0, 1.0)
		var p := pt(ax, pp, sc, 14.0 + life * 70.0, sin(t * 1.5 + float(i) * 2.0) * 10.0 + (hsh(float(i)) - 0.5) * 30.0)
		var a3 := t * 2.0 + float(i)
		var pet := PackedVector2Array()
		for j in 10:
			var aa := float(j) / 10.0 * TAU
			pet.append(p + (ax * cos(aa + a3) * 4.0 + pp * sin(aa + a3) * 2.2) * sc)
		cn.draw_colored_polygon(pet, Color(0.85, 0.05, 0.12, 1.0 - life))


# ANJO CELESTIAL: asas brancas batendo devagar, auréola dourada e brilhinhos
static func _angel(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var flap := sin(t * 2.4) * 0.18
	var c := pt(ax, pp, sc, 12.0, 0.0)
	ca.draw_circle(c, 30.0 * sc, Color(1.0, 0.95, 0.7, 0.10 + 0.05 * sin(t * 2.0)))
	for sgn in [-1.0, 1.0]:
		for f in 6:
			var a: float = (0.35 + float(f) * 0.2 + flap) * float(sgn)
			var ln := 30.0 - float(f) * 2.5
			var dir := (ax * cos(a) + pp * sin(a)).normalized()
			var base := c
			var tip := base + dir * ln * sc
			var side := dir.orthogonal() * 3.6 * sc
			var fe := PackedVector2Array([base + side * 0.4, base.lerp(tip, 0.5) + side, tip, base.lerp(tip, 0.5) - side, base - side * 0.4])
			cn.draw_colored_polygon(fe, Color(1.0, 1.0, 1.0, 0.95) if f % 2 == 0 else Color(0.93, 0.94, 1.0, 0.95))
			cn.draw_line(base, tip, Color(0.85, 0.75, 0.45, 0.6), 0.8 * sc)
	# auréola (elipse) acima da ponta
	var hc := pt(ax, pp, sc, 34.0, 0.0)
	var hl := PackedVector2Array()
	for j in 33:
		var aa := float(j) / 32.0 * TAU
		hl.append(hc + (ax * cos(aa) * 3.5 + pp * sin(aa) * 11.0) * sc)
	ca.draw_polyline(hl, Color(1.0, 0.85, 0.3, 0.5), 5.0 * sc)
	ca.draw_polyline(hl, Color(1.0, 0.95, 0.7, 0.95), 2.0 * sc)
	for i in 10:
		var life := fposmod(t * 0.4 + float(i) / 10.0, 1.0)
		var p := pt(ax, pp, sc, 6.0 + life * 60.0, (hsh(float(i) * 5.0) - 0.5) * 50.0)
		sparkle(ca, p, (1.0 + (1.0 - life) * 2.6) * sc, Color(1.0, 0.92, 0.6, 0.9 * (1.0 - life)))


# BURACO NEGRO: disco de acreção girando com partículas sendo sugadas
static func _void(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 22.0, 0.0)
	ca.draw_circle(c, 32.0 * sc, Color(0.55, 0.25, 1.0, 0.10))
	for k in 3:
		var rr := 13.0 + float(k) * 5.0
		var pts := PackedVector2Array()
		for j in 41:
			var a := float(j) / 40.0 * TAU
			pts.append(c + (ax * cos(a) * rr + pp * sin(a) * rr * 0.4) * sc)
		var col := Color(1.0, 0.6, 0.2, 0.55) if k == 0 else (Color(0.8, 0.4, 1.0, 0.45) if k == 1 else Color(0.5, 0.3, 1.0, 0.3))
		ca.draw_polyline(pts, col, (4.0 - float(k)) * sc)
	for i in 16:
		var life := fposmod(t * 0.6 + float(i) / 16.0, 1.0)
		var a2 := hsh(float(i) * 3.7) * TAU + life * 6.0
		var rr2 := (40.0 * (1.0 - life) + 6.0)
		var p := c + (ax * cos(a2) * rr2 + pp * sin(a2) * rr2 * 0.4) * sc
		ca.draw_circle(p, (1.0 + life * 1.8) * sc, Color(1.0, 0.75, 0.4, life))
	cn.draw_circle(c, 9.0 * sc, Color(0, 0, 0))
	ca.draw_arc(c, 9.5 * sc, 0, TAU, 32, Color(1.0, 0.8, 0.5, 0.8 + 0.2 * sin(t * 4.0)), 1.6 * sc)


# FÚRIA DE ZEUS: esfera de energia dourada com raios estalando para todo lado
static func _zeus(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 20.0, 0.0)
	var pul := 0.85 + 0.2 * sin(t * 8.0)
	ca.draw_circle(c, 26.0 * sc * pul, Color(1.0, 0.85, 0.3, 0.12))
	ca.draw_circle(c, 12.0 * sc * pul, Color(1.0, 0.9, 0.5, 0.35))
	var seed: float = floor(t * 12.0)
	for k in 4:
		var a := hsh(seed + float(k) * 3.1) * TAU
		var pts := PackedVector2Array([c])
		var q := c
		var ln := 14.0 + hsh(seed * 1.7 + float(k)) * 22.0
		for j in 5:
			var aj := a + (hsh(seed + float(k) * 9.0 + float(j)) - 0.5) * 1.2
			q += (ax * cos(aj) + pp * sin(aj)) * ln / 5.0 * sc
			pts.append(q)
		ca.draw_polyline(pts, Color(1.0, 0.85, 0.3, 0.5), 4.0 * sc)
		ca.draw_polyline(pts, Color(1.0, 1.0, 0.9, 0.95), 1.4 * sc)
	cn.draw_circle(c, 6.5 * sc, Color(1.0, 0.95, 0.75))
	ca.draw_circle(c, 5.0 * sc, Color(1, 1, 1, 0.9))


# INFINITO: diamante girando que solta feixes de arco-íris e um ∞ brilhando
static func _infinity(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	var c := pt(ax, pp, sc, 22.0, 0.0)
	for k in 7:
		var a := t * 0.8 + float(k) * TAU / 7.0
		var d := ax * cos(a) + pp * sin(a)
		ca.draw_line(c, c + d * (30.0 + 8.0 * sin(t * 3.0 + k)) * sc, Color.from_hsv(fposmod(float(k) / 7.0 + t * 0.2, 1.0), 0.7, 1.0, 0.45), 3.0 * sc)
	var rot := t * 1.2
	var dm := PackedVector2Array()
	for k in 6:
		var a2 := rot + float(k) * TAU / 6.0
		dm.append(c + (ax * cos(a2) * 12.0 + pp * sin(a2) * 12.0) * sc)
	for k in 6:
		var tri := PackedVector2Array([c, dm[k], dm[(k + 1) % 6]])
		cn.draw_colored_polygon(tri, Color.from_hsv(fposmod(float(k) / 6.0 + t * 0.25, 1.0), 0.45, 1.0))
	var dl := dm.duplicate()
	dl.append(dm[0])
	ca.draw_polyline(dl, Color(1, 1, 1, 0.9), 1.6 * sc)
	# ∞ desenhado com a lemniscata
	var li := PackedVector2Array()
	var lc := pt(ax, pp, sc, 46.0, 0.0)
	for j in 49:
		var s := float(j) / 48.0 * TAU
		var den := 1.0 + sin(s) * sin(s)
		li.append(lc + (pp * (cos(s) / den) * 13.0 + ax * (sin(s) * cos(s) / den) * 9.0) * sc)
	ca.draw_polyline(li, Color.from_hsv(fposmod(t * 0.3, 1.0), 0.6, 1.0, 0.6), 5.0 * sc)
	ca.draw_polyline(li, Color(1, 1, 1, 0.95), 1.8 * sc)
	for i in 10:
		var life := fposmod(t * 0.5 + float(i) / 10.0, 1.0)
		var p := pt(ax, pp, sc, 8.0 + life * 70.0, (hsh(float(i) * 4.4) - 0.5) * 50.0)
		sparkle(ca, p, (1.0 + (1.0 - life) * 2.8) * sc, Color.from_hsv(fposmod(float(i) * 0.13 + t * 0.2, 1.0), 0.5, 1.0, 0.9 * (1.0 - life)))


# coração desenhado com polígono (centro c, tamanho r, eixo ax/pp do taco)
static func heart_pts(c: Vector2, r: float, up: Vector2, side: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for j in 28:
		var s := float(j) / 28.0 * TAU
		var x := 16.0 * pow(sin(s), 3.0)
		var y := 13.0 * cos(s) - 5.0 * cos(2.0 * s) - 2.0 * cos(3.0 * s) - cos(4.0 * s)
		out.append(c + (side * x + up * y) * r / 17.0)
	return out


static func _heart(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	# CORAÇÃO DA JAQUE: coração batendo na ponta, anel dourado e coraçõezinhos subindo
	var c := pt(ax, pp, sc, 22.0, 0.0)
	var beat := 1.0 + 0.16 * pow(maxf(sin(t * 5.0), 0.0), 6.0)
	ca.draw_circle(c, 28.0 * sc * beat, Color(1.0, 0.3, 0.55, 0.12))
	ca.draw_circle(c, 18.0 * sc * beat, Color(1.0, 0.4, 0.6, 0.16))
	var hp := heart_pts(c, 14.0 * sc * beat, ax, pp)
	cn.draw_colored_polygon(hp, Color("e0164e"))
	var hl := heart_pts(c + (ax * 2.0 - pp * 3.0) * sc, 7.0 * sc * beat, ax, pp)
	cn.draw_colored_polygon(hl, Color(1.0, 0.55, 0.7, 0.55))
	var hpo := hp.duplicate()
	hpo.append(hp[0])
	ca.draw_polyline(hpo, Color(1.0, 0.85, 0.5, 0.95), 2.0 * sc)
	ca.draw_arc(c, 24.0 * sc, t * 1.5, t * 1.5 + TAU * 0.75, 32, Color(1.0, 0.82, 0.45, 0.55), 2.0 * sc)
	for i in 9:
		var life := fposmod(t * 0.4 + float(i) / 9.0, 1.0)
		var p := pt(ax, pp, sc, 12.0 + life * 72.0, sin(t * 2.0 + float(i) * 1.9) * 9.0 + (hsh(float(i) * 3.3) - 0.5) * 34.0)
		var r := (3.0 + 4.0 * hsh(float(i))) * (1.0 - life * 0.5)
		var col := Color(1.0, 0.35 + 0.3 * hsh(float(i) + 1.0), 0.6, 0.85 * (1.0 - life))
		ca.draw_colored_polygon(heart_pts(p, r * sc, ax, pp), col)
	for i in 6:
		var life2 := fposmod(t * 0.6 + float(i) / 6.0, 1.0)
		var p2 := pt(ax, pp, sc, 6.0 + life2 * 60.0, (hsh(float(i) * 7.7) - 0.5) * 44.0)
		sparkle(ca, p2, (1.0 + (1.0 - life2) * 2.5) * sc, Color(1.0, 0.92, 0.75, 0.9 * (1.0 - life2)))


static func _soccer(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	# ALVINEGRO DO DETO: bola de futebol girando na ponta, com listras preto e branco atrás
	var c := pt(ax, pp, sc, 22.0, 0.0)
	for k in 6:
		var y := -15.0 + float(k) * 6.0
		var a := pt(ax, pp, sc, 4.0, y)
		var b := pt(ax, pp, sc, 4.0 + 30.0 + 6.0 * sin(t * 4.0 + k), y)
		cn.draw_line(a, b, Color(1, 1, 1, 0.5) if k % 2 == 0 else Color(0, 0, 0, 0.55), 5.0 * sc)
	ca.draw_circle(c, 20.0 * sc, Color(1, 1, 1, 0.08))
	cn.draw_circle(c, 13.0 * sc, Color(0.97, 0.97, 0.97))
	var rot := -t * 3.0
	var pent := PackedVector2Array()
	for k in 5:
		var a2 := rot + float(k) * TAU / 5.0
		pent.append(c + (ax * cos(a2) + pp * sin(a2)) * 4.6 * sc)
	cn.draw_colored_polygon(pent, Color(0.05, 0.05, 0.05))
	for k in 5:
		var a3 := rot + (float(k) + 0.5) * TAU / 5.0
		var o := c + (ax * cos(a3) + pp * sin(a3)) * 11.0 * sc
		var sp := PackedVector2Array()
		for j in 5:
			var a4 := a3 + PI + float(j) * TAU / 5.0
			var q := o + (ax * cos(a4) + pp * sin(a4)) * 3.4 * sc
			if q.distance_to(c) <= 13.0 * sc:
				sp.append(q)
		if sp.size() >= 3:
			cn.draw_colored_polygon(sp, Color(0.05, 0.05, 0.05))
		cn.draw_line(pent[k], c + (ax * cos(a3 - 0.63) + pp * sin(a3 - 0.63)) * 12.6 * sc, Color(0.3, 0.3, 0.3), 1.0 * sc)
	cn.draw_arc(c, 13.0 * sc, 0, TAU, 28, Color(0.2, 0.2, 0.2), 1.2 * sc)
	ca.draw_circle(c + (pp * -4.0 + ax * -3.0) * sc, 3.5 * sc, Color(1, 1, 1, 0.35))
	for i in 7:
		var life := fposmod(t * 0.55 + float(i) / 7.0, 1.0)
		var p := pt(ax, pp, sc, 14.0 + life * 66.0, (hsh(float(i) * 5.1) - 0.5) * 40.0)
		var col := Color(1, 1, 1, 0.85 * (1.0 - life)) if i % 2 == 0 else Color(0.1, 0.1, 0.1, 0.8 * (1.0 - life))
		cn.draw_circle(p, (2.0 + 2.0 * (1.0 - life)) * sc, col)


static func _bluefire(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	# CHAMA AZUL: labaredas azuis saindo da ponta e faíscas
	var c := pt(ax, pp, sc, 18.0, 0.0)
	ca.draw_circle(c, 26.0 * sc, Color(0.2, 0.5, 1.0, 0.12))
	for i in 14:
		var life := fposmod(t * 1.3 + float(i) / 14.0, 1.0)
		var side := (hsh(float(i) * 2.7) - 0.5) * 22.0 * (1.0 - life)
		var p := pt(ax, pp, sc, 6.0 + life * 48.0, side + sin(t * 6.0 + float(i)) * 3.0)
		var r := (11.0 * (1.0 - life) + 2.0) * sc
		ca.draw_circle(p, r, Color(0.15, 0.45, 1.0, 0.35 * (1.0 - life)))
		ca.draw_circle(p, r * 0.5, Color(0.7, 0.9, 1.0, 0.5 * (1.0 - life)))
	cn.draw_circle(c, 6.0 * sc, Color(0.85, 0.95, 1.0))
	for i in 8:
		var life2 := fposmod(t * 0.8 + float(i) / 8.0, 1.0)
		var p2 := pt(ax, pp, sc, 10.0 + life2 * 75.0, (hsh(float(i) * 9.1) - 0.5) * 40.0)
		sparkle(ca, p2, (1.0 + (1.0 - life2) * 2.0) * sc, Color(0.6, 0.85, 1.0, 0.9 * (1.0 - life2)))


static func _natal(cn, ca, t: float, ax: Vector2, pp: Vector2, sc: float) -> void:
	# BENGALA DE NATAL: estrela dourada girando na ponta, bolinhas de enfeite e neve caindo
	var c := pt(ax, pp, sc, 22.0, 0.0)
	ca.draw_circle(c, 26.0 * sc, Color(1.0, 0.85, 0.3, 0.12))
	var st := PackedVector2Array()
	for j in 10:
		var a := -t * 1.2 + float(j) * TAU / 10.0
		var r := (14.0 if j % 2 == 0 else 6.0) * sc
		st.append(c + (ax * cos(a) + pp * sin(a)) * r)
	cn.draw_colored_polygon(st, Color("ffd34a"))
	var sto := st.duplicate()
	sto.append(st[0])
	ca.draw_polyline(sto, Color(1, 1, 0.8, 0.9), 1.5 * sc)
	ca.draw_circle(c, 4.0 * sc, Color(1, 1, 1, 0.8))
	var cols := [Color("e8343c"), Color("2fae5a"), Color("ffd34a"), Color("3bb0ff")]
	for i in 4:
		var a2 := t * 0.9 + float(i) * TAU / 4.0
		var o := c + (ax * cos(a2) + pp * sin(a2)) * 24.0 * sc
		cn.draw_circle(o, 4.5 * sc, cols[i])
		cn.draw_circle(o - (ax + pp) * 1.3 * sc, 1.4 * sc, Color(1, 1, 1, 0.8))
	for i in 10:
		var life := fposmod(t * 0.35 + float(i) / 10.0, 1.0)
		var p := pt(ax, pp, sc, 8.0 + life * 70.0, (hsh(float(i) * 4.3) - 0.5) * 44.0 + sin(t * 2.0 + float(i)) * 4.0)
		var rr := (1.5 + 1.5 * hsh(float(i))) * sc
		ca.draw_circle(p, rr * 2.0, Color(1, 1, 1, 0.2 * (1.0 - life)))
		cn.draw_circle(p, rr, Color(1, 1, 1, 0.9 * (1.0 - life)))
