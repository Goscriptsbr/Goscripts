extends CanvasLayer
# Efeitos de vitória (comprados na loja): partículas desenhadas por cima da tela do fim da partida

var kind := "confete"
var t := 0.0
var dur := 4.5
var parts: Array = []
var canvas: Control
var rng := RandomNumberGenerator.new()


var front = null # camada de figuras na frente (wfx_sprites.Layer)
var back = null # camada de figuras atrás dos desenhos (corpo do dragão, rastro do trenó)
var SP = load("res://wfx_sprites.gd")


func play(k: String) -> void:
	kind = k
	layer = 40
	canvas = Control.new()
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(canvas)
	var g = get_node_or_null("/root/Main")
	mul = 0.6 if (g != null and g.has_method("lite") and g.lite()) else 1.0
	# a folha de figuras normalmente já foi feita na tela de carregamento
	if SP.atlas == null:
		SP.bake(self)
	var B = load("res://batch.gd")
	canvas.draw.connect(func():
		var bb = B.new(canvas)
		var vs: Vector2 = canvas.get_viewport_rect().size
		if front != null:
			draw_layers(bb, vs, t, kind, back)
			draw_extra(bb, vs, parts, t, kind)
			back.end()
			front.end()
		else:
			draw_fx(bb, vs, parts, t, kind)
		bb.flush())
	rng.randomize()


func _process(delta: float) -> void:
	t += delta
	t_global = t
	var vs: Vector2 = canvas.get_viewport_rect().size if canvas != null else Vector2(1280, 720)
	if t < dur - 1.2:
		spawn(parts, vs, kind, delta, rng)
	step(parts, delta, kind)
	if front == null and SP.atlas != null and canvas != null:
		front = SP.layer(canvas, false)
		back = SP.layer(canvas, true)
	if front != null:
		back.begin()
		front.begin()
		fill(front, vs, parts, t, kind)
		# o corpo do dragão e o rastro do trenó entram na camada de trás durante o draw_layers
	if canvas != null:
		canvas.queue_redraw()
	if t > dur and parts.is_empty():
		queue_free()


static var t_global := 0.0
static var mul := 1.0 # 0.6 no modo leve


# quantas partículas nascem neste quadro (taxa por segundo, sem arredondar sempre para cima)
static func _n(rate: float, delta: float, r: RandomNumberGenerator) -> int:
	var x := rate * mul * delta
	var n := int(x)
	if r.randf() < x - float(n):
		n += 1
	return n


# posição da cabeça do dragão (k = atraso ao longo do corpo, em segundos)
static func dragon_pos(t: float, vs: Vector2, k: float) -> Vector2:
	var tt := t - k
	var x := fposmod(tt * 0.28, 1.4) - 0.2
	return Vector2(x * vs.x, vs.y * (0.42 + 0.2 * sin(tt * 2.3) + 0.08 * sin(tt * 5.1)))


static func spawn(ps: Array, vs: Vector2, k: String, delta: float, r: RandomNumberGenerator) -> void:
	match k:
		"confete":
			for i in _n(110.0, delta, r):
				ps.append({"p": Vector2(r.randf() * vs.x, -20), "v": Vector2(r.randf_range(-60, 60), r.randf_range(120, 260)), "c": Color.from_hsv(r.randf(), 0.8, 1.0), "a": r.randf() * TAU, "w": r.randf_range(-6, 6), "s": r.randf_range(6, 12), "life": 6.0})
		"moedas":
			for i in _n(40.0, delta, r):
				ps.append({"p": Vector2(r.randf() * vs.x, -30), "v": Vector2(r.randf_range(-30, 30), r.randf_range(160, 320)), "a": r.randf() * TAU, "w": r.randf_range(3, 8), "s": r.randf_range(14, 22), "life": 6.0})
		"coracoes":
			for i in _n(30.0, delta, r):
				ps.append({"p": Vector2(r.randf() * vs.x, vs.y + 20), "v": Vector2(r.randf_range(-20, 20), r.randf_range(-160, -90)), "c": [Color("ff3d6e"), Color("ff7aa8"), Color("e01e4f")][r.randi() % 3], "s": r.randf_range(12, 24), "a": r.randf() * TAU, "w": r.randf_range(1, 3), "life": 6.0})
		"estrelas":
			for i in _n(40.0, delta, r):
				ps.append({"p": Vector2(r.randf() * vs.x, r.randf() * vs.y), "v": Vector2.ZERO, "c": [Color("ffe066"), Color.WHITE, Color("7fe3ff")][r.randi() % 3], "s": r.randf_range(10, 26), "a": 0.0, "w": r.randf_range(-2, 2), "life": r.randf_range(0.8, 1.6), "max": 0.0})
		"fogos":
			if ps.size() < 30 or r.randf() < delta * 1.5:
				var c := Vector2(r.randf_range(0.15, 0.85) * vs.x, r.randf_range(0.15, 0.5) * vs.y)
				var col := Color.from_hsv(r.randf(), 0.75, 1.0)
				for j in 46:
					var an := float(j) / 46.0 * TAU
					ps.append({"p": c, "v": Vector2.from_angle(an) * r.randf_range(160, 300), "c": col, "s": 3.0, "life": r.randf_range(0.9, 1.4), "spark": true})
		"cadentes":
			for i in _n(16.0, delta, r):
				var sp := r.randf_range(700, 1100) * (vs.x / 1280.0)
				ps.append({"p": Vector2(r.randf_range(-0.2, 0.9) * vs.x, r.randf_range(-0.1, 0.4) * vs.y), "v": Vector2(1.0, 0.45).normalized() * sp, "c": [Color("ffffff"), Color("9fe3ff"), Color("ffe9a0")][r.randi() % 3], "s": r.randf_range(2.0, 3.5) * (vs.x / 1280.0) + 1.0, "life": 1.2})
			for i in _n(24.0, delta, r):
				ps.append({"p": Vector2(r.randf() * vs.x, r.randf() * vs.y), "v": Vector2.ZERO, "c": Color(1, 1, 1), "s": r.randf_range(1.5, 3.0), "life": r.randf_range(0.6, 1.4), "tw": true})
		"petalas":
			for i in _n(36.0, delta, r):
				ps.append({"p": Vector2(r.randf_range(-0.1, 1.0) * vs.x, -20), "v": Vector2(r.randf_range(20, 80), r.randf_range(60, 130)), "c": [Color("ffc0d6"), Color("ff9ec4"), Color("fff0f5"), Color("ff7aa8")][r.randi() % 4], "s": r.randf_range(7, 13) * (vs.x / 1280.0) + 2.0, "a": r.randf() * TAU, "w": r.randf_range(-3, 3), "life": 7.0, "sway": r.randf() * TAU})
		"neon":
			if r.randf() < delta * 2.2 or ps.is_empty():
				ps.append({"p": vs / 2.0, "v": Vector2.ZERO, "c": [Color("ff3df0"), Color("3df0ff"), Color("a6ff3d"), Color("ffe03d")][r.randi() % 4], "s": 10.0, "life": 1.4, "ring": true})
			for i in _n(36.0, delta, r):
				var an := r.randf() * TAU
				ps.append({"p": vs / 2.0, "v": Vector2.from_angle(an) * r.randf_range(200, 520) * (vs.x / 1280.0), "c": [Color("ff3df0"), Color("3df0ff"), Color("ffffff")][r.randi() % 3], "s": r.randf_range(3, 6) * (vs.x / 1280.0) + 1.0, "life": 1.3, "sq": true, "a": an, "w": 0.0})
		"bolhas":
			for i in _n(18.0, delta, r):
				ps.append({"p": Vector2(r.randf() * vs.x, vs.y + 30), "v": Vector2(r.randf_range(-15, 15), r.randf_range(-130, -60)), "s": r.randf_range(14, 40) * (vs.x / 1280.0) + 3.0, "a": r.randf() * TAU, "w": r.randf_range(0.5, 1.5), "life": r.randf_range(3.0, 6.0), "c": Color.WHITE})
		"diamantes":
			if ps.size() < 5 or r.randf() < delta * 0.8:
				var c := Vector2(r.randf_range(0.25, 0.75) * vs.x, r.randf_range(0.25, 0.55) * vs.y)
				for j in 22:
					var an := float(j) / 22.0 * TAU + r.randf() * 0.2
					ps.append({"p": c, "v": Vector2.from_angle(an) * r.randf_range(150, 380) * (vs.x / 1280.0), "ci": r.randi() % 5, "c": Color.WHITE, "s": r.randf_range(7, 14) * (vs.x / 1280.0) + 2.0, "a": r.randf() * TAU, "w": r.randf_range(-5, 5), "life": r.randf_range(1.4, 2.2), "g": 220.0, "gem": true})
		"bolas":
			for i in _n(14.0, delta, r):
				var sz := r.randf_range(16, 26) * (vs.x / 1280.0) + 4.0
				ps.append({"p": Vector2(r.randf_range(0.05, 0.95) * vs.x, -30), "v": Vector2(r.randf_range(-90, 90), r.randf_range(0, 80)), "n": r.randi_range(1, 15), "s": sz, "a": 0.0, "w": r.randf_range(-4, 4), "life": 5.0, "g": 900.0, "floor": vs.y - sz, "c": Color.WHITE})
		"cartas":
			for i in _n(18.0, delta, r):
				ps.append({"p": Vector2(r.randf() * vs.x, -40), "v": Vector2(r.randf_range(-40, 40), r.randf_range(110, 220)), "n": r.randi_range(0, 3), "r": ["A", "7", "3", "2", "K", "J", "Q"][r.randi() % 7], "s": r.randf_range(18, 28) * (vs.x / 1280.0) + 4.0, "a": r.randf() * TAU, "w": r.randf_range(-2.5, 2.5), "f": r.randf() * TAU, "life": 7.0, "c": Color.WHITE})
		"aurora", "trofeu":
			for i in _n(20.0 if k == "aurora" else 60.0, delta, r):
				if k == "aurora":
					ps.append({"p": Vector2(r.randf() * vs.x, r.randf_range(0.0, 0.6) * vs.y), "v": Vector2(0, r.randf_range(-10, 10)), "c": Color(0.85, 1.0, 0.95), "s": r.randf_range(1.5, 3.0), "life": r.randf_range(0.8, 1.6), "tw": true})
				else:
					ps.append({"p": Vector2(r.randf() * vs.x, -20), "v": Vector2(r.randf_range(-60, 60), r.randf_range(140, 260)), "c": [Color("ffd34a"), Color("fff2a6"), Color("e3a521"), Color("ffffff")][r.randi() % 4], "a": r.randf() * TAU, "w": r.randf_range(-6, 6), "s": r.randf_range(6, 11) * (vs.x / 1280.0) + 2.0, "life": 6.0, "conf": true})
		"natal":
			for i in _n(50.0, delta, r):
				ps.append({"p": Vector2(r.randf() * vs.x, -10), "v": Vector2(r.randf_range(-20, 20), r.randf_range(50, 120)), "c": Color.WHITE, "s": r.randf_range(1.5, 4.0) * (vs.x / 1280.0) + 0.8, "a": r.randf() * TAU, "w": 0.0, "life": 9.0, "snow": true})
			for i in _n(9.0, delta, r):
				var sz := r.randf_range(14, 24) * (vs.x / 1280.0) + 4.0
				ps.append({"p": Vector2(r.randf_range(0.05, 0.95) * vs.x, -30), "v": Vector2(r.randf_range(-60, 60), r.randf_range(0, 60)), "ci": r.randi() % 5, "c": Color.WHITE, "s": sz, "a": r.randf_range(-0.4, 0.4), "w": r.randf_range(-2, 2), "life": 3.2, "g": 700.0, "floor": vs.y - sz, "gift": true})
		"dragao":
			for i in _n(40.0, delta, r):
				var hp := dragon_pos(t_global, vs, 0.0)
				ps.append({"p": hp + Vector2(r.randf_range(-14, 14), r.randf_range(-14, 14)), "v": Vector2(r.randf_range(-60, 60), r.randf_range(-120, -30)), "c": [Color("ffd24a"), Color("ff7a1a"), Color("ff3d1f")][r.randi() % 3], "s": r.randf_range(2.0, 5.0) * (vs.x / 1280.0) + 1.0, "life": r.randf_range(0.5, 1.1), "ember": true})
		"raios":
			if ps.is_empty() and r.randf() < maxf(delta * 4.0, 0.04):
				var x := r.randf_range(0.1, 0.9) * vs.x
				var pts := PackedVector2Array([Vector2(x, 0)])
				var y := 0.0
				while y < vs.y * 0.75:
					y += r.randf_range(30, 70)
					pts.append(Vector2(x + r.randf_range(-50, 50), y))
				ps.append({"pts": pts, "life": 0.35, "c": Color("bfe9ff")})


static func step(ps: Array, delta: float, k: String) -> void:
	for i in range(ps.size() - 1, -1, -1):
		var q: Dictionary = ps[i]
		q.life = float(q.life) - delta
		if q.has("p"):
			if q.has("spark"):
				q.v = (q.v as Vector2) * (1.0 - 1.6 * delta) + Vector2(0, 160) * delta
			if q.has("g"):
				q.v = (q.v as Vector2) + Vector2(0, float(q.g)) * delta
			if q.has("sq"):
				q.v = (q.v as Vector2) * (1.0 - 1.2 * delta)
			if q.has("sway"):
				q.v = Vector2(40.0 * sin(float(q.life) * 1.6 + float(q.sway)) + 30.0, (q.v as Vector2).y)
			if q.has("floor") and (q.p as Vector2).y > float(q.floor) and (q.v as Vector2).y > 0.0:
				q.v = Vector2((q.v as Vector2).x * 0.9, -(q.v as Vector2).y * 0.55)
				q.p = Vector2((q.p as Vector2).x, float(q.floor))
				q.w = -float(q.w)
			q.p = (q.p as Vector2) + (q.v as Vector2) * delta
			q.a = float(q.get("a", 0.0)) + float(q.get("w", 0.0)) * delta
		if float(q.life) <= 0.0:
			ps.remove_at(i)


static func heart_poly(p: Vector2, sz: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for j in 20:
		var tt := float(j) / 20.0 * TAU
		pts.append(p + Vector2(16.0 * pow(sin(tt), 3), -(13.0 * cos(tt) - 5.0 * cos(2 * tt) - 2.0 * cos(3 * tt) - cos(4 * tt))) * sz / 17.0)
	return pts


const BALL_COLS := [Color("f2c21b"), Color("1f4fbf"), Color("d0281f"), Color("5a2a8a"), Color("f07a1a"), Color("1e8a3c"), Color("7a1c1c"), Color("111111")]


static func draw_layers(c, vs: Vector2, t: float, k: String, bk = null) -> void:
	var sc := vs.x / 1280.0
	match k:
		"aurora":
			# cortinas de luz ondulando no alto da tela
			for band in 3:
				var col: Color = [Color(0.2, 1.0, 0.6), Color(0.3, 0.7, 1.0), Color(0.8, 0.4, 1.0)][band]
				var n := 28
				for i in n:
					var x0 := float(i) / n * vs.x
					var x1 := float(i + 1) / n * vs.x
					var y0 := vs.y * (0.18 + 0.07 * band + 0.06 * sin(x0 / vs.x * 7.0 + t * (0.9 + band * 0.3) + band))
					var y1 := vs.y * (0.18 + 0.07 * band + 0.06 * sin(x1 / vs.x * 7.0 + t * (0.9 + band * 0.3) + band))
					var hgt := vs.y * (0.16 + 0.05 * sin(x0 / vs.x * 11.0 + t * 1.7 + band))
					var a := 0.28 + 0.14 * sin(x0 / vs.x * 13.0 - t * 2.0 + band)
					var poly := PackedVector2Array([Vector2(x0, y0 - hgt), Vector2(x1, y1 - hgt), Vector2(x1, y1), Vector2(x0, y0)])
					var cols := PackedColorArray([Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, 0.0), Color(col.r, col.g, col.b, a), Color(col.r, col.g, col.b, a)])
					c.draw_polygon(poly, cols)
		"trofeu":
			# raios girando atrás de um troféu dourado que sobe e brilha
			var ctr := Vector2(vs.x / 2.0, vs.y * 0.42 + maxf(0.0, 1.0 - t * 1.5) * vs.y * 0.4)
			var rr := vs.y * 0.6
			for i in 12:
				var a0 := t * 0.4 + float(i) * TAU / 12.0
				c.draw_colored_polygon(PackedVector2Array([ctr, ctr + Vector2.from_angle(a0) * rr, ctr + Vector2.from_angle(a0 + 0.16) * rr]), Color(1.0, 0.85, 0.35, 0.10))
			c.draw_circle(ctr, 70.0 * sc + 6.0, Color(1.0, 0.85, 0.4, 0.15 + 0.05 * sin(t * 4.0)))
			var s2 := sc * 2.1 + 0.3
			var gold := Color("f6c33a")
			var dark := Color("b07d12")
			# taça
			var cup := PackedVector2Array()
			for j in 17:
				var u := float(j) / 16.0
				cup.append(ctr + Vector2(lerpf(-46.0, 46.0, u), -40.0 + 46.0 * pow(absf(u - 0.5) * 2.0, 0.0) * 0.0 + 30.0 * (1.0 - pow((u - 0.5) * 2.0, 2.0))) * s2)
			cup.append(ctr + Vector2(46, -40) * s2)
			var bowl := PackedVector2Array([ctr + Vector2(-46, -40) * s2])
			for j in 17:
				var u2 := float(j) / 16.0
				bowl.append(ctr + Vector2(lerpf(-46.0, 46.0, u2), -40.0 + 62.0 * sin(u2 * PI) * 0.75) * s2)
			c.draw_colored_polygon(bowl, gold)
			c.draw_arc(ctr + Vector2(-46, -18) * s2, 16.0 * s2, PI * 0.5, PI * 1.5, 16, dark, 6.0 * s2)
			c.draw_arc(ctr + Vector2(46, -18) * s2, 16.0 * s2, -PI * 0.5, PI * 0.5, 16, dark, 6.0 * s2)
			c.draw_rect(Rect2(ctr + Vector2(-7, 6) * s2, Vector2(14, 22) * s2), dark)
			c.draw_rect(Rect2(ctr + Vector2(-30, 28) * s2, Vector2(60, 12) * s2), gold)
			c.draw_rect(Rect2(ctr + Vector2(-38, 40) * s2, Vector2(76, 10) * s2), dark)
			c.draw_colored_polygon(PackedVector2Array([ctr + Vector2(-30, -34) * s2, ctr + Vector2(-20, -34) * s2, ctr + Vector2(-26, 4) * s2]), Color(1, 1, 0.85, 0.5))
			var gl := fposmod(t * 0.7, 1.0)
			if gl < 0.3:
				var gp := ctr + Vector2(lerpf(-40.0, 40.0, gl / 0.3), -30) * s2
				c.draw_line(gp - Vector2(12, 0) * s2, gp + Vector2(12, 0) * s2, Color(1, 1, 1, 0.9), 2.0)
				c.draw_line(gp - Vector2(0, 12) * s2, gp + Vector2(0, 12) * s2, Color(1, 1, 1, 0.9), 2.0)
		"natal":
			# trenó do Papai Noel com renas cruzando o céu, deixando rastro de brilho
			var x0 := fposmod(t * 0.22, 1.5) - 0.3
			var base := Vector2(x0 * vs.x, vs.y * (0.2 + 0.04 * sin(t * 2.0)))
			for i in 24:
				var tp := base - Vector2(float(i) * 9.0 * sc + 30.0 * sc, -sin(t * 2.0 - float(i) * 0.2) * 6.0 * sc)
				var tw := 0.5 + 0.5 * sin(t * 12.0 + float(i))
				var tcol := Color(1.0, 0.9, 0.5, (1.0 - float(i) / 24.0) * 0.7 * tw)
				var trr := (3.0 - float(i) * 0.1) * sc + 0.5
				if bk != null:
					bk.put(1, tp, 0.0, trr * 96.0 / 44.0, trr * 96.0 / 44.0, tcol)
				else:
					c.draw_circle(tp, trr, tcol)
			var sil := Color(0.12, 0.06, 0.04)
			# trenó
			var sl := base
			c.draw_colored_polygon(PackedVector2Array([sl + Vector2(-34, -10) * sc, sl + Vector2(12, -10) * sc, sl + Vector2(20, -24) * sc, sl + Vector2(26, -24) * sc, sl + Vector2(18, 6) * sc, sl + Vector2(-30, 6) * sc]), Color("b0101e"))
			c.draw_line(sl + Vector2(-38, 12) * sc, sl + Vector2(24, 12) * sc, Color("ffd34a"), 3.0 * sc)
			c.draw_arc(sl + Vector2(24, 6) * sc, 6.0 * sc, -PI / 2.0, PI / 2.0, 8, Color("ffd34a"), 3.0 * sc)
			# Papai Noel
			c.draw_circle(sl + Vector2(-8, -18) * sc, 9.0 * sc, Color("d0182a"))
			c.draw_circle(sl + Vector2(-8, -32) * sc, 6.0 * sc, Color("f2c9a0"))
			c.draw_circle(sl + Vector2(-8, -27) * sc, 5.0 * sc, Color.WHITE)
			c.draw_colored_polygon(PackedVector2Array([sl + Vector2(-15, -36) * sc, sl + Vector2(-1, -36) * sc, sl + Vector2(-14, -48) * sc]), Color("d0182a"))
			c.draw_circle(sl + Vector2(-14, -48) * sc, 2.5 * sc, Color.WHITE)
			c.draw_rect(Rect2(sl + Vector2(-26, -26) * sc, Vector2(12, 14) * sc), Color("2fae5a"))
			# renas
			for rn in 3:
				var rp := sl + Vector2(60.0 + rn * 38.0, -4.0 + sin(t * 6.0 + rn) * 4.0) * sc
				c.draw_line(sl + Vector2(24, -4) * sc, rp + Vector2(-12, 0) * sc, Color(0.6, 0.45, 0.2), 1.5 * sc)
				c.draw_colored_polygon(PackedVector2Array([rp + Vector2(-14, -4) * sc, rp + Vector2(10, -6) * sc, rp + Vector2(12, 4) * sc, rp + Vector2(-12, 5) * sc]), Color("7a4a22"))
				var leg := sin(t * 10.0 + rn) * 4.0
				c.draw_line(rp + Vector2(-10, 4) * sc, rp + Vector2(-14 - leg, 14) * sc, Color("5a3414"), 2.0 * sc)
				c.draw_line(rp + Vector2(8, 3) * sc, rp + Vector2(12 + leg, 13) * sc, Color("5a3414"), 2.0 * sc)
				c.draw_circle(rp + Vector2(15, -10) * sc, 5.0 * sc, Color("7a4a22"))
				c.draw_line(rp + Vector2(14, -14) * sc, rp + Vector2(10, -24) * sc, Color("e8d0a0"), 1.5 * sc)
				c.draw_line(rp + Vector2(17, -14) * sc, rp + Vector2(22, -23) * sc, Color("e8d0a0"), 1.5 * sc)
				if rn == 2:
					c.draw_circle(rp + Vector2(20, -9) * sc, 2.5 * sc, Color("ff2a2a"))
			var _u = sil
		"dragao":
			# serpente de fogo atravessando a tela
			var segs := 26
			for i in range(segs - 1, -1, -1):
				var p := dragon_pos(t, vs, float(i) * 0.045)
				var rr2 := (22.0 - float(i) * 0.65) * sc + 3.0
				var col := Color("ff3d1f").lerp(Color("ffd24a"), float(i) / segs)
				if bk != null:
					var gq := rr2 * 1.9 * 96.0 / 44.0
					bk.put(2, p, 0.0, gq, gq, Color(1.0, 0.45, 0.1, 0.35))
					bk.put(1, p, 0.0, rr2 * 96.0 / 44.0, rr2 * 96.0 / 44.0, col)
				else:
					c.draw_circle(p, rr2 * 1.6, Color(1.0, 0.45, 0.1, 0.12))
					c.draw_circle(p, rr2, col)
				if i % 3 == 0 and i > 0:
					var q2 := dragon_pos(t, vs, float(i) * 0.045 - 0.01)
					var dir := (q2 - p).normalized()
					var nrm := Vector2(-dir.y, dir.x)
					c.draw_colored_polygon(PackedVector2Array([p + nrm * rr2 * 0.6, p + nrm * rr2 * 1.8 - dir * rr2 * 0.5, p - dir * rr2 * 0.6]), Color("ffb347"))
			var hd := dragon_pos(t, vs, 0.0)
			var hd2 := dragon_pos(t, vs, -0.02)
			var fw := (hd2 - hd).normalized()
			var nn := Vector2(-fw.y, fw.x)
			var hs := 26.0 * sc + 4.0
			c.draw_colored_polygon(PackedVector2Array([hd - nn * hs * 0.8, hd + fw * hs * 1.6, hd + nn * hs * 0.8, hd - fw * hs * 0.4]), Color("c0180c"))
			c.draw_circle(hd + fw * hs * 0.3 + nn * hs * 0.35, hs * 0.16, Color("fff2a6"))
			c.draw_line(hd - fw * hs * 0.2 + nn * hs * 0.6, hd - fw * hs * 1.1 + nn * hs * 1.3, Color("ffe08a"), 3.0)
			c.draw_line(hd - fw * hs * 0.2 - nn * hs * 0.6, hd - fw * hs * 1.1 - nn * hs * 1.3, Color("ffe08a"), 3.0)


# desenhos que continuam no pincel em lote quando as figuras estão na folha (poucos por quadro)
static func draw_extra(c, vs: Vector2, ps: Array, t: float, k: String) -> void:
	if k == "neon":
		for q in ps:
			if q.has("ring"):
				var nc: Color = q.c
				var la := clampf(float(q.life) / 1.3, 0.0, 1.0)
				var rr := (1.0 - float(q.life) / 1.4) * vs.length() * 0.45
				c.draw_arc(q.p, rr, 0, TAU, 48, Color(nc.r, nc.g, nc.b, la * 0.35), 14.0)
				c.draw_arc(q.p, rr, 0, TAU, 48, Color(nc.r, nc.g, nc.b, la), 4.0)
				c.draw_arc(q.p, rr, 0, TAU, 48, Color(1, 1, 1, la * 0.8), 1.5)
	elif k == "raios":
		var flash := 0.0
		for q in ps:
			var ca: Color = q.c
			ca.a = clampf(float(q.life) / 0.35, 0.0, 1.0)
			c.draw_polyline(q.pts, Color(ca.r, ca.g, ca.b, ca.a * 0.5), 12.0)
			c.draw_polyline(q.pts, Color(1, 1, 1, ca.a), 4.0)
			flash = maxf(flash, float(q.life) / 0.35)
		if flash > 0.0:
			c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.75, 0.9, 1.0, 0.12 * flash))


# monta as figuras de todas as partículas na camada (L = wfx_sprites.Layer). Só contas simples:
# quem desenha é a placa de vídeo.
static func fill(L, vs: Vector2, ps: Array, t: float, k: String) -> void:
	const F := 96.0 / 44.0 # raio da figura -> tamanho da célula
	for q in ps:
		var p: Vector2 = q.get("p", Vector2.ZERO)
		var life: float = q.life
		if q.has("tw"):
			var a0 := clampf(minf(life * 2.0, 1.0), 0.0, 1.0) * absf(sin(life * 5.0))
			var cc0: Color = q.c
			var r0: float = float(q.s) * 2.5 * F
			L.put(8, p, 0.0, r0, r0, Color(cc0.r, cc0.g, cc0.b, a0))
			continue
		match k:
			"confete", "trofeu":
				var s0: float = q.s
				var a: float = q.a
				L.put(0, p, a, s0 * 0.5 * F, s0 * 0.25 * F * (absf(sin(a * 2.0)) * 0.8 + 0.2), q.c)
			"moedas":
				var s1: float = float(q.s) * F
				L.put(5, p, 0.0, s1 * maxf(0.15, absf(cos(float(q.a)))), s1, Color.WHITE)
			"coracoes":
				var cc: Color = q.c
				cc.a = clampf(life, 0.0, 1.0)
				var s2: float = float(q.s) * F
				L.put(3, p + Vector2(sin(t * 3.0 + float(q.a)) * 10.0, 0), 0.0, s2, s2, cc)
			"estrelas":
				var col: Color = q.c
				col.a = clampf(minf(life * 2.0, 1.0), 0.0, 1.0)
				var s3: float = float(q.s) * (0.4 + 0.6 * absf(sin(life * 4.0))) * F
				L.put(4, p, 0.0, s3, s3, col)
			"fogos":
				var cf: Color = q.c
				cf.a = clampf(life, 0.0, 1.0)
				var v: Vector2 = q.v
				var tl := v.length() * 0.05
				if tl > 0.5:
					L.put(7, p - v * 0.025, v.angle(), tl * 96.0 / 88.0, 2.0 * 6.0, Color(cf.r, cf.g, cf.b, cf.a * 0.6))
				L.put(1, p, 0.0, 3.0 * F, 3.0 * F, cf)
			"cadentes":
				var cv: Color = q.c
				var al := clampf(life / 0.4, 0.0, 1.0)
				var v2: Vector2 = q.v
				var tail := v2.length() * 0.16
				var ang := v2.angle()
				var dirv := v2.normalized()
				var ss: float = q.s
				L.put(7, p - dirv * tail * 0.5, ang, tail * 96.0 / 88.0, ss * 2.2 * 6.0, Color(cv.r, cv.g, cv.b, 0.3 * al))
				L.put(7, p - dirv * tail * 0.3, ang, tail * 0.6 * 96.0 / 88.0, ss * 6.0, Color(cv.r, cv.g, cv.b, 0.75 * al))
				L.put(1, p, 0.0, ss * 1.3 * F, ss * 1.3 * F, Color(1, 1, 1, al))
			"petalas":
				var pc: Color = q.c
				pc.a = clampf(life, 0.0, 1.0)
				var sp: float = float(q.s) * F
				var a2: float = q.a
				L.put(6, p, a2, sp, sp * (0.45 + 0.35 * absf(sin(a2 * 1.5))), pc)
			"neon":
				if not q.has("ring"):
					var nc: Color = q.c
					var la := clampf(life / 1.3, 0.0, 1.0)
					var sz: float = q.s
					L.put(0, p, float(q.a), 2.0 * sz * F, 0.35 * sz * F, Color(nc.r, nc.g, nc.b, la))
			"bolhas":
				var la2 := clampf(life, 0.0, 1.0)
				var hue := fposmod(float(q.a) * 0.15 + t * 0.2, 1.0)
				var bs: float = float(q.s) * F
				L.put(9, p + Vector2(sin(t * 1.5 + float(q.a)) * 8.0, 0), 0.0, bs, bs, Color.from_hsv(hue, 0.45, 1.0, 0.85 * la2))
			"diamantes":
				var la3 := clampf(life, 0.0, 1.0)
				var ds: float = float(q.s) * F
				L.put(11 + int(q.get("ci", 0)), p, float(q.a), ds, ds, Color(1, 1, 1, la3))
				if fposmod(t * 3.0 + float(q.a), 1.0) < 0.15:
					L.put(8, p, 0.0, ds, ds, Color(1, 1, 1, la3))
			"bolas":
				var la4 := clampf(life, 0.0, 1.0)
				var b0: float = q.s
				var bq := b0 * F
				L.put(1, p + Vector2(3, 5), 0.0, bq, bq, Color(0, 0, 0, 0.25 * la4))
				L.put(21 + int(q.n) - 1, p, float(q.a), bq, bq, Color(1, 1, 1, la4))
				L.put(1, p + Vector2(-0.4, -0.45) * b0, 0.0, bq * 0.18, bq * 0.18, Color(1, 1, 1, 0.55 * la4))
			"cartas":
				var la5 := clampf(life, 0.0, 1.0)
				var cq: float = float(q.s) * F
				var flip := cos(float(q.f) + t * 2.5)
				var cell := 36 + int(q.n) * 7 + (["A", "7", "3", "2", "K", "J", "Q"] as Array).find(str(q.r)) if flip > 0.0 else 64
				L.put(cell, p, float(q.a) * 0.3, cq * maxf(0.08, absf(flip)), cq, Color(1, 1, 1, la5))
			"natal":
				if q.has("snow"):
					var sq: float = float(q.s) * 1.8 * F
					L.put(10, p + Vector2(sin(t * 1.2 + float(q.a)) * 12.0, 0), 0.0, sq, sq, Color.WHITE)
				else:
					var gq: float = float(q.s) * 96.0 / 30.0
					L.put(16 + int(q.get("ci", 0)), p, float(q.a) * 0.25, gq, gq, Color(1, 1, 1, clampf(life, 0.0, 1.0)))
			"dragao":
				var ec: Color = q.c
				ec.a = clampf(life * 1.5, 0.0, 1.0)
				var eq: float = float(q.s) * F
				L.put(1, p, 0.0, eq, eq, ec)


static func draw_fx(c, vs: Vector2, ps: Array, t: float, k: String) -> void:
	draw_layers(c, vs, t, k)
	for q in ps:
		if q.has("tw"):
			var lf0: float = q.life
			var a0 := clampf(minf(lf0 * 2.0, 1.0), 0.0, 1.0) * absf(sin(lf0 * 5.0))
			var r0: float = float(q.s) * 2.5
			var cc0: Color = q.c
			c.draw_line((q.p as Vector2) - Vector2(r0, 0), (q.p as Vector2) + Vector2(r0, 0), Color(cc0.r, cc0.g, cc0.b, a0), 1.4)
			c.draw_line((q.p as Vector2) - Vector2(0, r0), (q.p as Vector2) + Vector2(0, r0), Color(cc0.r, cc0.g, cc0.b, a0), 1.4)
			c.draw_circle(q.p, float(q.s) * 0.6, Color(cc0.r, cc0.g, cc0.b, a0))
			continue
		match k:
			"cadentes":
				var cv: Color = q.c
				var al := clampf(float(q.life) / 0.4, 0.0, 1.0)
				var tail := (q.v as Vector2) * 0.16
				c.draw_line(q.p, (q.p as Vector2) - tail, Color(cv.r, cv.g, cv.b, 0.25 * al), float(q.s) * 2.2)
				c.draw_line(q.p, (q.p as Vector2) - tail * 0.6, Color(cv.r, cv.g, cv.b, 0.6 * al), float(q.s))
				c.draw_circle(q.p, float(q.s) * 1.3, Color(1, 1, 1, al))
			"petalas":
				var pc: Color = q.c
				pc.a = clampf(float(q.life), 0.0, 1.0)
				c.draw_set_transform(q.p, q.a, Vector2(1.0, 0.45 + 0.35 * absf(sin(float(q.a) * 1.5))))
				var sp := float(q.s)
				c.draw_colored_polygon(PackedVector2Array([Vector2(-sp, 0), Vector2(-sp * 0.3, -sp * 0.55), Vector2(sp * 0.6, -sp * 0.4), Vector2(sp, 0), Vector2(sp * 0.6, sp * 0.4), Vector2(-sp * 0.3, sp * 0.55)]), pc)
				c.draw_line(Vector2(-sp * 0.8, 0), Vector2(sp * 0.7, 0), Color(1, 1, 1, pc.a * 0.4), 1.0)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"neon":
				var nc: Color = q.c
				var la := clampf(float(q.life) / 1.3, 0.0, 1.0)
				if q.has("ring"):
					var rr := (1.0 - float(q.life) / 1.4) * vs.length() * 0.45
					c.draw_arc(q.p, rr, 0, TAU, 64, Color(nc.r, nc.g, nc.b, la * 0.35), 14.0)
					c.draw_arc(q.p, rr, 0, TAU, 64, Color(nc.r, nc.g, nc.b, la), 4.0)
					c.draw_arc(q.p, rr, 0, TAU, 64, Color(1, 1, 1, la * 0.8), 1.5)
				else:
					var sz: float = q.s
					c.draw_set_transform(q.p, q.a, Vector2.ONE)
					c.draw_rect(Rect2(-sz * 2.0, -sz * 0.35, sz * 4.0, sz * 0.7), Color(nc.r, nc.g, nc.b, la))
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"bolhas":
				var bs: float = q.s
				var la2 := clampf(float(q.life), 0.0, 1.0)
				var hue := fposmod(float(q.a) * 0.15 + t * 0.2, 1.0)
				var bp: Vector2 = (q.p as Vector2) + Vector2(sin(t * 1.5 + float(q.a)) * 8.0, 0)
				c.draw_circle(bp, bs, Color.from_hsv(hue, 0.25, 1.0, 0.10 * la2))
				c.draw_arc(bp, bs, 0, TAU, 32, Color.from_hsv(hue, 0.5, 1.0, 0.75 * la2), 2.0)
				c.draw_arc(bp, bs * 0.8, -2.4, -1.4, 10, Color(1, 1, 1, 0.8 * la2), 2.5)
				c.draw_circle(bp + Vector2(-0.4, -0.45) * bs, bs * 0.12, Color(1, 1, 1, 0.9 * la2))
			"diamantes":
				var dc: Color = q.c
				dc.a = clampf(float(q.life), 0.0, 1.0)
				var ds: float = q.s
				c.draw_set_transform(q.p, q.a, Vector2.ONE)
				var top := PackedVector2Array([Vector2(-ds, -ds * 0.3), Vector2(-ds * 0.55, -ds * 0.75), Vector2(ds * 0.55, -ds * 0.75), Vector2(ds, -ds * 0.3)])
				c.draw_colored_polygon(top, dc.lightened(0.35))
				c.draw_colored_polygon(PackedVector2Array([Vector2(-ds, -ds * 0.3), Vector2(ds, -ds * 0.3), Vector2(0, ds)]), dc)
				c.draw_line(Vector2(-ds * 0.3, -ds * 0.3), Vector2(0, ds), Color(1, 1, 1, dc.a * 0.5), 1.0)
				c.draw_line(Vector2(ds * 0.3, -ds * 0.3), Vector2(0, ds), Color(1, 1, 1, dc.a * 0.5), 1.0)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				if fposmod(t * 3.0 + float(q.a), 1.0) < 0.15:
					var gp: Vector2 = q.p
					c.draw_line(gp - Vector2(ds, 0), gp + Vector2(ds, 0), Color(1, 1, 1, dc.a), 1.5)
					c.draw_line(gp - Vector2(0, ds), gp + Vector2(0, ds), Color(1, 1, 1, dc.a), 1.5)
			"bolas":
				var bs2: float = q.s
				var n: int = q.n
				var bc: Color = BALL_COLS[(n - 1) % 8]
				var la3 := clampf(float(q.life), 0.0, 1.0)
				var bp2: Vector2 = q.p
				c.draw_circle(bp2 + Vector2(3, 5), bs2, Color(0, 0, 0, 0.25 * la3))
				if n > 8:
					c.draw_circle(bp2, bs2, Color(0.97, 0.97, 0.95, la3))
					c.draw_set_transform(bp2, 0.0, Vector2.ONE)
					c.draw_rect(Rect2(-bs2 * 0.95, -bs2 * 0.5, bs2 * 1.9, bs2), Color(bc.r, bc.g, bc.b, la3))
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					c.draw_circle(bp2, bs2, Color(bc.r, bc.g, bc.b, la3))
				var off := Vector2(cos(float(q.a)), sin(float(q.a))) * bs2 * 0.2
				c.draw_circle(bp2 + off, bs2 * 0.45, Color(1, 1, 1, la3))
				var fnt: Font = ThemeDB.fallback_font
				var fs := int(bs2 * 0.6)
				c.draw_string(fnt, bp2 + off + Vector2(-bs2 * 0.45, fs * 0.36), str(n), HORIZONTAL_ALIGNMENT_CENTER, bs2 * 0.9, fs, Color(0.05, 0.05, 0.05, la3))
				c.draw_circle(bp2 + Vector2(-0.4, -0.45) * bs2, bs2 * 0.18, Color(1, 1, 1, 0.55 * la3))
			"cartas":
				var cs: float = q.s
				var la4 := clampf(float(q.life), 0.0, 1.0)
				var flip := cos(float(q.f) + t * 2.5)
				c.draw_set_transform(q.p, q.a * 0.3, Vector2(maxf(0.08, absf(flip)), 1.0))
				var rc := Rect2(-cs * 0.7, -cs, cs * 1.4, cs * 2.0)
				if flip > 0.0:
					c.draw_rect(rc, Color(0.98, 0.97, 0.94, la4))
					c.draw_rect(rc, Color(0.2, 0.2, 0.2, la4 * 0.6), false, 1.0)
					var red: bool = int(q.n) % 2 == 1
					var sc2 := Color(0.8, 0.1, 0.15, la4) if red else Color(0.08, 0.08, 0.1, la4)
					var fnt2: Font = ThemeDB.fallback_font
					c.draw_string(fnt2, Vector2(-cs * 0.62, -cs * 0.55), str(q.r), HORIZONTAL_ALIGNMENT_LEFT, cs, int(cs * 0.5), sc2)
					var sy: String = ["♦", "♥", "♠", "♣"][int(q.n)]
					c.draw_string(fnt2, Vector2(-cs * 0.5, cs * 0.35), sy, HORIZONTAL_ALIGNMENT_CENTER, cs, int(cs * 0.9), sc2)
				else:
					c.draw_rect(rc, Color(0.12, 0.25, 0.55, la4))
					c.draw_rect(rc.grow(-cs * 0.12), Color(0.9, 0.75, 0.3, la4), false, 2.0)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"trofeu":
				var s3: float = q.s
				c.draw_set_transform(q.p, q.a, Vector2(1.0, absf(sin(float(q.a) * 2.0)) * 0.8 + 0.2))
				c.draw_rect(Rect2(-s3 / 2, -s3 / 4, s3, s3 / 2), q.c)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"natal":
				if q.has("snow"):
					var sp: Vector2 = (q.p as Vector2) + Vector2(sin(t * 1.2 + float(q.a)) * 12.0, 0)
					c.draw_circle(sp, float(q.s) * 1.8, Color(1, 1, 1, 0.15))
					c.draw_circle(sp, float(q.s), Color(1, 1, 1, 0.9))
				else:
					var gs: float = q.s
					var gc: Color = q.c
					var la5 := clampf(float(q.life), 0.0, 1.0)
					c.draw_set_transform(q.p, q.a * 0.25, Vector2.ONE)
					c.draw_rect(Rect2(-gs, -gs * 0.8, gs * 2.0, gs * 1.6), Color(gc.r, gc.g, gc.b, la5))
					c.draw_rect(Rect2(-gs * 1.1, -gs * 1.05, gs * 2.2, gs * 0.4), Color(gc.r * 0.8, gc.g * 0.8, gc.b * 0.8, la5))
					c.draw_rect(Rect2(-gs * 0.16, -gs * 1.05, gs * 0.32, gs * 1.85), Color(1.0, 0.85, 0.3, la5))
					c.draw_arc(Vector2(-gs * 0.3, -gs * 1.15), gs * 0.3, PI * 0.2, PI * 1.8, 10, Color(1.0, 0.85, 0.3, la5), 3.0)
					c.draw_arc(Vector2(gs * 0.3, -gs * 1.15), gs * 0.3, -PI * 0.8, PI * 0.8, 10, Color(1.0, 0.85, 0.3, la5), 3.0)
					c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"dragao":
				var ec: Color = q.c
				ec.a = clampf(float(q.life) * 1.5, 0.0, 1.0)
				c.draw_circle(q.p, float(q.s), ec)
		match k:
			"confete":
				var s: float = q.s
				c.draw_set_transform(q.p, q.a, Vector2(1.0, absf(sin(float(q.a) * 2.0)) * 0.8 + 0.2))
				c.draw_rect(Rect2(-s / 2, -s / 4, s, s / 2), q.c)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"moedas":
				var sx := absf(cos(float(q.a)))
				c.draw_set_transform(q.p, 0.0, Vector2(maxf(0.15, sx), 1.0))
				c.draw_circle(Vector2.ZERO, q.s, Color("b07d12"))
				c.draw_circle(Vector2.ZERO, float(q.s) * 0.82, Color("f6c945"))
				c.draw_arc(Vector2.ZERO, float(q.s) * 0.6, 0, TAU, 16, Color("b07d12"), 2.0)
				c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			"coracoes":
				var pts := PackedVector2Array()
				var sz: float = q.s
				for j in 24:
					var tt := float(j) / 24.0 * TAU
					pts.append((q.p as Vector2) + Vector2(16.0 * pow(sin(tt), 3), -(13.0 * cos(tt) - 5.0 * cos(2 * tt) - 2.0 * cos(3 * tt) - cos(4 * tt))) * sz / 17.0 + Vector2(sin(t * 3.0 + float(q.a)) * 10.0, 0))
				var cc: Color = q.c
				cc.a = clampf(float(q.life), 0.0, 1.0)
				c.draw_colored_polygon(pts, cc)
			"estrelas":
				var lf: float = q.life
				var al := clampf(minf(lf * 2.0, 1.0), 0.0, 1.0)
				var sz2: float = float(q.s) * (0.4 + 0.6 * absf(sin(lf * 4.0)))
				var col: Color = q.c
				col.a = al
				var st := PackedVector2Array()
				for j in 8:
					st.append((q.p as Vector2) + Vector2.from_angle(float(j) * TAU / 8.0) * (sz2 if j % 2 == 0 else sz2 * 0.25))
				c.draw_colored_polygon(st, col)
			"fogos":
				var cf: Color = q.c
				cf.a = clampf(float(q.life), 0.0, 1.0)
				c.draw_circle(q.p, 3.0, cf)
				c.draw_line(q.p, (q.p as Vector2) - (q.v as Vector2) * 0.05, Color(cf.r, cf.g, cf.b, cf.a * 0.5), 2.0)
			"raios":
				var ca: Color = q.c
				ca.a = clampf(float(q.life) / 0.35, 0.0, 1.0)
				c.draw_polyline(q.pts, Color(1, 1, 1, ca.a), 4.0)
				c.draw_polyline(q.pts, Color(ca.r, ca.g, ca.b, ca.a * 0.5), 12.0)
	if k == "raios":
		var flash := 0.0
		for q in ps:
			flash = maxf(flash, float(q.life) / 0.35)
		if flash > 0.0:
			c.draw_rect(Rect2(Vector2.ZERO, vs), Color(0.75, 0.9, 1.0, 0.12 * flash))
