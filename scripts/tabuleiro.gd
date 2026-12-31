class_name Tabuleiro
extends Node2D
# Desenha o tabuleiro, lê o dedo e anima os passos que o motor devolve.

signal mudou
signal venceu
signal perdeu
signal fala(texto)
signal ajuda_usada(nome)

const C = 86.0
const BORDA = 14.0
const CORES = [Color("ffd23e"), Color("b45cff"), Color("2fe07c"), Color("4fe4ff"), Color("ff8f3a"), Color("ff5a90")]
const PALAVRAS = ["Boa!", "Eita!", "Que brilho!", "Arretado!", "Tá rico!"]
const TEX = {
	"0": preload("res://assets/pedra0.png"), "1": preload("res://assets/pedra1.png"), "2": preload("res://assets/pedra2.png"),
	"3": preload("res://assets/pedra3.png"), "4": preload("res://assets/pedra4.png"), "5": preload("res://assets/pedra5.png"),
	"h": preload("res://assets/carrinho_h.png"), "v": preload("res://assets/carrinho_v.png"), "b": preload("res://assets/barril.png"),
	"p": preload("res://assets/arara.png"), "m": preload("res://assets/muiraquita.png"),
	"bau": preload("res://assets/bau.png"), "bau2": preload("res://assets/bau_corrente.png"), "terra": preload("res://assets/terra.png"),
}
const CACO = preload("res://assets/caco.png")
const BRILHO = preload("res://assets/brilho.png")
const FAGULHA = preload("res://assets/fagulha.png")

var m = null
var bloqueado = false
var ocupado = false
var acabou = false
var ferramenta = ""
var nos = {}
var baus = {}
var terras = {}
var camada_terra = Node2D.new()
var camada_pedra = Node2D.new()
var camada_bau = Node2D.new()
var camada_fx = Node2D.new()
var material_pedra = ShaderMaterial.new()
var soma = CanvasItemMaterial.new()
var moldura = StyleBoxFlat.new()
var fundo = StyleBoxFlat.new()
var casa_a = StyleBoxFlat.new()
var casa_b = StyleBoxFlat.new()
var marca = StyleBoxFlat.new()
var dedo = -1
var dedo_em = Vector2.ZERO
var escolhida = -1
var fila = null
var parado = 0.0
var dica = []
var casa_pos = Vector2.ZERO


func _ready():
	material_pedra.shader = preload("res://assets/brilho.gdshader")
	soma.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	estilo(moldura, Color("d9952a"), 26, Color("5b2d0f"), 5)
	moldura.shadow_color = Color(0, 0, 0, 0.45)
	moldura.shadow_size = 14
	moldura.shadow_offset = Vector2(0, 8)
	estilo(fundo, Color("0b2230"), 18, Color("ffe08a"), 3)
	estilo(casa_a, Color("1d4f68"), 14, Color("2f7391"), 2)
	estilo(casa_b, Color("184358"), 14, Color("29657f"), 2)
	estilo(marca, Color(1, 1, 1, 0.18), 14, Color("fff6b0"), 4)
	for c in [camada_terra, camada_pedra, camada_bau, camada_fx]:
		add_child(c)


func estilo(s, cor, raio, borda, largura):
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.border_color = borda
	s.set_border_width_all(largura)


func _draw():
	var tam = Vector2(Motor.W, Motor.H) * C
	draw_style_box(moldura, Rect2(Vector2(-BORDA, -BORDA), tam + Vector2(BORDA, BORDA) * 2.0))
	draw_style_box(fundo, Rect2(Vector2(-5, -5), tam + Vector2(10, 10)))
	for i in range(Motor.N):
		var x = i % Motor.W
		var y = i / Motor.W
		var s = casa_a
		if (x + y) % 2 == 1:
			s = casa_b
		draw_style_box(s, Rect2(x * C + 2, y * C + 2, C - 4, C - 4))
	if escolhida >= 0:
		draw_style_box(marca, Rect2((escolhida % Motor.W) * C + 1, (escolhida / Motor.W) * C + 1, C - 2, C - 2))


func centro(i):
	return Vector2((i % Motor.W + 0.5) * C, (i / Motor.W + 0.5) * C)


func ponto(x, y):
	return Vector2((x + 0.5) * C, (y + 0.5) * C)


func sprite(tex, pos, pai, lado):
	var s = Sprite2D.new()
	s.texture = tex
	s.position = pos
	s.scale = Vector2.ONE * lado / tex.get_width()
	pai.add_child(s)
	return s


func nome_tex(p):
	if p.s != "":
		return p.s
	return str(p.t)


func tamanho(p):
	if p.s != "":
		return C * 1.0
	return C * 0.92


func faz_no(p, pos):
	var s = sprite(TEX[nome_tex(p)], pos, camada_pedra, tamanho(p))
	s.material = material_pedra
	s.set_meta("base", s.scale)
	nos[p.id] = s
	return s


func comeca(fase, semente):
	m = Motor.new(fase, semente)
	for i in range(Motor.N):
		if m.gr[i] > 0:
			terras[i] = sprite(TEX["terra"], centro(i), camada_terra, C)
		if m.box[i] > 0:
			poe_bau(i)
		if m.g[i] != null:
			var alvo_pos = centro(i)
			var s = faz_no(m.g[i], alvo_pos - Vector2(0, C * 12))
			var espera = (Motor.H - 1 - i / Motor.W) * 0.025 + (i % Motor.W) * 0.012
			var t = s.create_tween()
			t.tween_property(s, "position", alvo_pos, 0.5).set_delay(espera).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	ocupado = true
	await pausa(0.82)
	ocupado = false
	mudou.emit()


func poe_bau(i):
	if baus.has(i):
		baus[i].queue_free()
	var nome = "bau"
	if m.box[i] > 1:
		nome = "bau2"
	baus[i] = sprite(TEX[nome], centro(i), camada_bau, C * 0.98)


func pausa(s):
	await get_tree().create_timer(maxf(0.01, s)).timeout


func pecas_livres():
	return m != null and not ocupado and not acabou and not bloqueado


# ---------- dedo ----------
func casa_em(p):
	var x = int(floor(p.x / C))
	var y = int(floor(p.y / C))
	if x < 0 or y < 0 or x >= Motor.W or y >= Motor.H:
		return -1
	return y * Motor.W + x


func _input(evento):
	if bloqueado or acabou or m == null:
		dedo = -1
		return
	if evento is InputEventMouseButton and evento.button_index == MOUSE_BUTTON_LEFT:
		var p = make_input_local(evento).position
		if evento.pressed:
			dedo = casa_em(p)
			dedo_em = p
		elif dedo >= 0:
			var i = dedo
			dedo = -1
			toque(i)
	elif evento is InputEventMouseMotion and dedo >= 0 and ferramenta == "":
		var d = make_input_local(evento).position - dedo_em
		if maxf(absf(d.x), absf(d.y)) < C * 0.32:
			return
		var i = dedo
		var x = i % Motor.W
		var y = i / Motor.W
		dedo = -1
		escolhe(-1)
		if absf(d.x) > absf(d.y):
			x += int(signf(d.x))
		else:
			y += int(signf(d.y))
		if x >= 0 and y >= 0 and x < Motor.W and y < Motor.H:
			joga(i, y * Motor.W + x)


func escolhe(i):
	escolhida = i
	queue_redraw()


func toque(i):
	if ferramenta != "":
		usa_ferramenta(i)
		return
	if escolhida >= 0 and m.perto(escolhida).has(i):
		var a = escolhida
		escolhe(-1)
		joga(a, i)
		return
	if m.g[i] != null and m.g[i].s != "":
		escolhe(-1)
		joga(i, -1)
		return
	if escolhida == i or m.g[i] == null:
		escolhe(-1)
	else:
		escolhe(i)


# ---------- jogada ----------
func joga(a, b):
	if ocupado:
		fila = [a, b]
		return
	if acabou:
		return
	limpa_dica()
	var pa = m.g[a]
	if pa == null:
		return
	var ev = null
	if b < 0:
		ev = m.tap(a)
	else:
		var pb = m.g[b]
		if pb == null:
			return
		ocupado = true
		ev = m.swap(a, b)
		var na = nos[pa.id]
		var nb = nos[pb.id]
		na.z_index = 1
		Sons.tom(300, 420, 0.07, "seno", 0.25)
		anda(na, centro(b), 0.13)
		anda(nb, centro(a), 0.13)
		await pausa(0.14)
		if ev == null:
			Sons.tom(200, 130, 0.12, "quadrado", 0.12)
			anda(na, centro(a), 0.13)
			anda(nb, centro(b), 0.13)
			await pausa(0.14)
		na.z_index = 0
		ocupado = false
	if ev == null:
		return
	m.moves -= 1
	mudou.emit()
	await cadeia(ev)
	depois()


func anda(no, para, dur):
	var t = no.create_tween()
	t.tween_property(no, "position", para, dur).set_trans(Tween.TRANS_SINE)


func usa_ferramenta(i):
	if ocupado:
		return
	if m.g[i] == null and m.box[i] == 0:
		return
	var f = ferramenta
	ferramenta = ""
	limpa_dica()
	ajuda_usada.emit(f)
	var ev = null
	if f == "carrinho":
		ev = m.blast({}, [], [{"s": "h", "i": i}], [], 1)
	else:
		ev = m.blast({i: true}, [], [], [], 1)
	await cadeia(ev)
	depois()


func cadeia(ev):
	ocupado = true
	var n = 1
	while ev != null:
		await mostra(ev, n)
		n += 1
		ev = m.proximo(n)
	if n > 3:
		fala.emit(PALAVRAS[mini(n - 4, 4)])
	ocupado = false


func depois():
	if m.won():
		acabou = true
		venceu.emit()
		return
	if m.moves <= 0:
		acabou = true
		perdeu.emit()
		return
	if m.best() == null:
		fala.emit("Mexe tudo!")
		await mistura()
	if fila != null:
		var q = fila
		fila = null
		joga(q[0], q[1])


func mistura():
	ocupado = true
	limpa_dica()
	m.shuffle()
	Sons.tom(200, 700, 0.4, "ruido", 0.2)
	for i in range(Motor.N):
		var p = m.g[i]
		if p != null:
			nos[p.id].texture = TEX[nome_tex(p)]
			anda(nos[p.id], centro(i), 0.4)
	await pausa(0.45)
	ocupado = false


func final_da_fase():
	var ev = m.rush()
	mudou.emit()
	if ev != null:
		await cadeia(ev)


# ---------- animação de um passo ----------
func depois_de(ms, acao):
	if ms <= 0:
		acao.call()
		return
	var t = create_tween()
	t.tween_interval(ms / 1000.0)
	t.tween_callback(acao)


func mostra(ev, n):
	var fim = 0
	for f in ev.fx:
		depois_de(f.d, efeito.bind(f))
	var junta = -1
	if ev.make.size() > 0 and ev.fx.size() == 0:
		junta = ev.make[0].i
	for r in ev.rem:
		if not nos.has(r.id):
			continue
		fim = maxi(fim, r.d)
		var no = nos[r.id]
		nos.erase(r.id)
		var t = no.create_tween()
		if junta >= 0:
			t.set_parallel(true)
			t.tween_property(no, "position", centro(junta), 0.17).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			t.tween_property(no, "scale", no.scale * 0.3, 0.17)
			t.set_parallel(false)
		else:
			t.tween_interval(maxf(0.001, r.d / 1000.0))
			t.tween_property(no, "scale", no.scale * 1.22, 0.07)
			t.tween_property(no, "scale", no.scale * 0.05, 0.11)
		t.tween_callback(no.queue_free)
		if r.t >= 0:
			depois_de(r.d + 60, estoura.bind(centro(r.i), CORES[r.t], 6))
	for b in ev.box:
		fim = maxi(fim, b.d)
		depois_de(b.d, bate_bau.bind(b.i, b.left))
	for o in ev.gr:
		depois_de(o.d + 60, tira_terra.bind(o.i))
	if ev.rem.size() > 0:
		var nota = 392.0 * pow(1.122, mini(n * 2, 16))
		Sons.tom(nota, nota, 0.3, "sino", 0.35)
	await pausa(fim / 1000.0 + 0.19)
	for q in ev.make:
		var s = faz_no(q.p, centro(q.i))
		var cheio = s.scale
		s.scale = cheio * 0.3
		var t = s.create_tween()
		t.tween_property(s, "scale", cheio, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		clarao(centro(q.i), C * 2.6, 0.35)
		Sons.tom(660, 1320, 0.25, "sino", 0.35)
	mudou.emit()
	var maior = 0.0
	for q in m.fall():
		var no = null
		if nos.has(q.p.id):
			no = nos[q.p.id]
		else:
			no = faz_no(q.p, ponto(q.x, q["from"]))
			no.modulate.a = 0.0
			no.create_tween().tween_property(no, "modulate:a", 1.0, 0.12)
		var dur = 0.13 + 0.085 * sqrt(q.to - q["from"])
		maior = maxf(maior, dur)
		cai(no, ponto(q.x, q.to), dur)
	if maior > 0.0:
		await pausa(maior + 0.02)


func cai(no, para, dur):
	var base = no.get_meta("base")
	var t = no.create_tween()
	t.tween_property(no, "position", para, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(no, "scale", base * Vector2(1.1, 0.88), 0.05)
	t.tween_property(no, "scale", base, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func bate_bau(i, resta):
	if not baus.has(i):
		return
	Sons.tom(180, 80, 0.14, "ruido", 0.3)
	estoura(centro(i), Color("ffcf5a"), 9)
	if resta > 0:
		baus[i].queue_free()
		baus[i] = sprite(TEX["bau"], centro(i), camada_bau, C * 0.98)
		treme(baus[i])
	else:
		some(baus[i])
		baus.erase(i)
		clarao(centro(i), C * 2.0, 0.3)


func treme(no):
	var t = no.create_tween()
	for r in [0.12, -0.1, 0.05, 0.0]:
		t.tween_property(no, "rotation", r, 0.05)


func some(no):
	var t = no.create_tween()
	t.tween_property(no, "scale", no.scale * 1.2, 0.06)
	t.tween_property(no, "scale", no.scale * 0.05, 0.12)
	t.tween_callback(no.queue_free)


func tira_terra(i):
	if terras.has(i):
		estoura(centro(i), Color("c97a3a"), 8)
		some(terras[i])
		terras.erase(i)


# ---------- efeitos ----------
func estoura(pos, cor, quantos):
	if camada_fx.get_child_count() > 45:
		return
	var p = CPUParticles2D.new()
	p.texture = CACO
	p.position = pos
	p.amount = quantos
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.6
	p.spread = 180.0
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 380.0
	p.gravity = Vector2(0, 900)
	p.angle_max = 360.0
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.scale_amount_min = 0.35
	p.scale_amount_max = 0.95
	p.color = cor.lightened(0.15)
	camada_fx.add_child(p)
	p.emitting = true
	var t = p.create_tween()
	t.tween_interval(0.4)
	t.tween_property(p, "modulate:a", 0.0, 0.2)
	t.tween_callback(p.queue_free)


func clarao(pos, lado, dur):
	var s = sprite(BRILHO, pos, camada_fx, lado * 0.4)
	s.material = soma
	s.modulate = Color("ffe9a0")
	var t = s.create_tween()
	t.set_parallel(true)
	t.tween_property(s, "scale", Vector2.ONE * lado / 64.0, dur).set_ease(Tween.EASE_OUT)
	t.tween_property(s, "modulate:a", 0.0, dur)
	t.set_parallel(false)
	t.tween_callback(s.queue_free)


func efeito(f):
	var pos = centro(f.i)
	if f.s == "h" or f.s == "v":
		corre(pos, f.s == "v")
	elif f.s == "b":
		Sons.tom(120, 35, 0.5, "ruido", 0.6)
		Sons.vibra(35)
		var lado = C * (minf(f.r, 6) * 2.0 + 3.0)
		clarao(pos, lado, 0.4)
		clarao(pos, lado * 0.6, 0.3)
		estoura(pos, Color("ff8a1a"), 22)
		sacode(6.0 + minf(f.r, 6) * 2.0)
	elif f.s == "p" and f.to >= 0:
		voa(pos, centro(f.to))
	elif f.s == "m":
		raios(pos, f.hits)


func corre(pos, vertical):
	Sons.tom(240, 950, 0.32, "ruido", 0.3)
	Sons.vibra(15)
	var eixo = Vector2.RIGHT
	if vertical:
		eixo = Vector2.DOWN
	var luz = sprite(BRILHO, pos, camada_fx, C)
	luz.material = soma
	luz.modulate = Color("ffd66b")
	luz.rotation = eixo.angle()
	luz.scale = Vector2(1.0, C * 1.5 / 64.0)
	var tl = luz.create_tween()
	tl.tween_property(luz, "scale", Vector2(C * 20.0 / 64.0, C * 1.1 / 64.0), 0.26)
	tl.tween_property(luz, "modulate:a", 0.0, 0.16)
	tl.tween_callback(luz.queue_free)
	for lado in [-1.0, 1.0]:
		var s = sprite(TEX["h"], pos, camada_fx, C * 1.1)
		s.rotation = eixo.angle()
		if lado < 0.0:
			s.flip_h = true
		var t = s.create_tween()
		t.tween_property(s, "position", pos + eixo * lado * C * 9.5, 0.36)
		t.tween_property(s, "modulate:a", 0.0, 0.06)
		t.tween_callback(s.queue_free)


func voa(de, para):
	Sons.tom(700, 1500, 0.3, "seno", 0.25)
	var s = sprite(TEX["p"], de, camada_fx, C * 1.1)
	s.flip_h = para.x > de.x
	var meio = (de + para) / 2.0 - Vector2(0, C * 2.4)
	var t = s.create_tween()
	t.tween_method(curva.bind(s, de, meio, para, s.scale), 0.0, 1.0, 0.42).set_trans(Tween.TRANS_SINE)
	t.tween_callback(s.queue_free)


func curva(p, s, de, meio, para, base):
	s.position = de.lerp(meio, p).lerp(meio.lerp(para, p), p)
	s.scale = base * (1.0 + sin(p * PI) * 0.6)
	s.rotation = sin(p * 22.0) * 0.16


func raios(pos, alvos):
	Sons.tom(300, 1800, 0.7, "sino", 0.35)
	Sons.vibra(40)
	clarao(pos, C * 5.0, 0.8)
	var n = 0
	for i in alvos:
		var l = Line2D.new()
		l.width = 9.0
		l.default_color = Color("8dffb8")
		l.material = soma
		l.begin_cap_mode = Line2D.LINE_CAP_ROUND
		l.end_cap_mode = Line2D.LINE_CAP_ROUND
		l.points = PackedVector2Array([pos, pos])
		camada_fx.add_child(l)
		var t = l.create_tween()
		t.tween_interval(0.02 + n * 0.03)
		t.tween_method(estica.bind(l, pos, centro(i)), 0.0, 1.0, 0.11)
		t.tween_property(l, "modulate:a", 0.0, 0.3)
		t.tween_callback(l.queue_free)
		n += 1


func estica(p, l, de, para):
	l.points = PackedVector2Array([de, de.lerp(para, p)])


func sacode(forca):
	var t = create_tween()
	t.tween_method(balanca.bind(forca), 1.0, 0.0, 0.35)
	t.tween_callback(assenta)


func assenta():
	position = casa_pos


func balanca(p, forca):
	position = casa_pos + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * forca * p


# ---------- dica e fagulhas ----------
func limpa_dica():
	parado = 0.0
	for t in dica:
		t.kill()
	dica = []
	for id in nos:
		nos[id].rotation = 0.0


func _process(delta):
	if not pecas_livres():
		parado = 0.0
		return
	var antes = parado
	parado += delta
	if int(antes / 1.3) != int(parado / 1.3):
		var i = randi_range(0, Motor.N - 1)
		if m.cor(i) >= 0:
			fagulha(centro(i) + Vector2(-0.16, -0.18) * C)
	if antes < 6.0 and parado >= 6.0:
		var b = m.best()
		if b != null:
			for i in [b.a, b.b]:
				var no = nos[m.g[i].id]
				var t = no.create_tween().set_loops()
				t.tween_property(no, "rotation", 0.14, 0.14)
				t.tween_property(no, "rotation", -0.14, 0.28)
				t.tween_property(no, "rotation", 0.0, 0.14)
				t.tween_interval(0.5)
				dica.append(t)


func fagulha(pos):
	var s = sprite(FAGULHA, pos, camada_fx, C)
	s.material = soma
	s.scale = Vector2.ZERO
	var t = s.create_tween()
	t.tween_property(s, "scale", Vector2.ONE * C * 0.95 / 64.0, 0.25)
	t.parallel().tween_property(s, "rotation", 0.8, 0.5)
	t.tween_property(s, "scale", Vector2.ZERO, 0.25)
	t.tween_callback(s.queue_free)
