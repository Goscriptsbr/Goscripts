extends Control
# Telas: abertura, expedição, fases e jogo.

const SALVO = "user://tesouros.cfg"
const FONTE = preload("res://assets/fonte/Poppins-Bold.ttf")
const MUNDOS = ["Minas de Ouro Preto", "Chapada Diamantina", "Floresta Amazônica", "Lençóis Maranhenses"]
const OBRAS = [
	["Limpar o mato do portal", 1], ["Acender as tochas", 1], ["Consertar a ponte", 1], ["Montar a barraca", 2],
	["Fazer a fogueira", 2], ["Trazer a canoa", 2], ["Chamar a arara", 2], ["Abrir o portal do tesouro", 3],
]
const AJUDAS = [
	["picareta", "Picareta", "Toque numa casa para quebrar só ela."],
	["carrinho", "Carrinho", "Toque numa casa para limpar a linha inteira."],
	["bateia", "Bateia", "Mistura todas as pedras."],
]
const METAS = ["pedra0", "pedra1", "pedra2", "pedra3", "pedra4", "pedra5", "bau", "terra"]
const LICOES = {
	1: [["carrinho_h", "barril", "arara", "muiraquita"], "4 em linha: carrinho de mina. Quadrado: arara. L ou T: barril de pólvora. 5 em linha: muiraquitã. Toque no poder para usar, ou junte dois."],
	3: [["bau"], "Baús abrem com combinações ao lado deles."],
	4: [["terra"], "A terra sai quando você combina em cima dela."],
	7: [["bau_corrente"], "Baús com corrente precisam de 2 golpes."],
}
const TINTA = Color("3a1a10")
const DICA = "Junte 3. Com 4, 5 ou um quadrado nasce um poder."

var fase = 1
var estrelas = 0
var moedas = 200
var obra = 0
var ajudas = {"picareta": 3, "carrinho": 2, "bateia": 2}
var tela = null
var cartao_no = null
var tab = null
var atual = 1
var r_jogadas = null
var r_metas = null
var r_dica = null
var r_ajudas = null
var topo = 0.0


func _ready():
	randomize()
	var t = Theme.new()
	t.default_font = FONTE
	t.default_font_size = 28
	theme = t
	carrega()
	var janela = DisplayServer.window_get_size()
	if OS.has_feature("mobile") and janela.y > 0:
		topo = clampf(DisplayServer.get_display_safe_area().position.y * get_viewport_rect().size.y / janela.y, 0.0, 110.0)
	abertura()


func _notification(o_que):
	if o_que == NOTIFICATION_WM_GO_BACK_REQUEST:
		if cartao_no != null:
			return
		if tab != null:
			pausa()
		else:
			get_tree().quit()


func carrega():
	var c = ConfigFile.new()
	if c.load(SALVO) != OK:
		return
	fase = c.get_value("jogo", "fase", 1)
	estrelas = c.get_value("jogo", "estrelas", 0)
	moedas = c.get_value("jogo", "moedas", 200)
	obra = c.get_value("jogo", "obra", 0)
	ajudas = c.get_value("jogo", "ajudas", ajudas)
	Sons.ligado = c.get_value("jogo", "som", true)


func salva():
	var c = ConfigFile.new()
	c.set_value("jogo", "fase", fase)
	c.set_value("jogo", "estrelas", estrelas)
	c.set_value("jogo", "moedas", moedas)
	c.set_value("jogo", "obra", obra)
	c.set_value("jogo", "ajudas", ajudas)
	c.set_value("jogo", "som", Sons.ligado)
	c.save(SALVO)


# ---------- peças de interface ----------
func img(nome):
	return load("res://assets/%s.png" % nome)


func nova_tela():
	fecha()
	if tela != null:
		tela.queue_free()
	tab = null
	tela = Control.new()
	tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tela)
	tela.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return tela


func figura(pai, tex, pos, tam):
	var t = TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.custom_minimum_size = tam
	pai.add_child(t)
	t.position = pos
	t.size = tam
	return t


func cobre(pai, arquivo, rodape):
	var t = TextureRect.new()
	t.texture = load("res://assets/%s.webp" % arquivo)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(t)
	t.position = Vector2.ZERO
	t.size = get_viewport_rect().size - Vector2(0, rodape)
	return t


func caixa(cor, raio, borda, larg):
	var s = StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.border_color = borda
	s.set_border_width_all(larg)
	s.set_content_margin_all(12)
	return s


func rotulo(pai, texto, tam, cor = TINTA, contorno = 0, cor_contorno = Color("3a1a10")):
	var l = Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	if contorno > 0:
		l.add_theme_constant_override("outline_size", contorno)
		l.add_theme_color_override("font_outline_color", cor_contorno)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pai.add_child(l)
	return l


func frase(pai, texto, tam = 28):
	var l = rotulo(pai, texto, tam)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(500, 0)
	return l


func botao(pai, texto, tipo, acao, tam = 34):
	var cores = {"verde": ["2fae5a", "17703a"], "ouro": ["ffc52e", "b87400"], "fogo": ["ee5030", "93260f"]}[tipo]
	var b = Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", tam)
	var letra = Color.WHITE
	if tipo == "ouro":
		letra = TINTA
	for q in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(q, letra)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	for q in ["normal", "hover", "pressed", "disabled"]:
		var c = Color(cores[0])
		var s2 = Color(cores[1])
		if q == "disabled":
			c = Color("7d8a86")
			s2 = Color("55605d")
		var s = caixa(c, 26, s2, 0)
		s.border_width_bottom = 9
		s.content_margin_bottom = 20
		if q == "pressed":
			s.border_width_bottom = 3
			s.expand_margin_top = -6.0
		b.add_theme_stylebox_override(q, s)
	b.pressed.connect(func(): Sons.tom(420, 620, 0.08, "sino", 0.3))
	b.pressed.connect(acao)
	pai.add_child(b)
	return b


func placa(pai, nome, valor, pos):
	var p = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s = caixa(Color("fff1cf"), 34, Color("8a4f1c"), 4)
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	s.content_margin_right = 22
	p.add_theme_stylebox_override("panel", s)
	var h = HBoxContainer.new()
	p.add_child(h)
	figura(h, img(nome), Vector2.ZERO, Vector2(52, 52))
	rotulo(h, str(valor), 34)
	pai.add_child(p)
	p.position = pos
	return p


func cartao(titulo):
	fecha()
	var v = ColorRect.new()
	v.color = Color(0.02, 0.1, 0.12, 0.8)
	cartao_no = v
	add_child(v)
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if tab != null:
		tab.bloqueado = true
	var c = CenterContainer.new()
	v.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var p = PanelContainer.new()
	var s = caixa(Color("fff4d6"), 44, Color("c07a22"), 10)
	s.set_content_margin_all(36)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_size = 18
	p.add_theme_stylebox_override("panel", s)
	c.add_child(p)
	var caixa_v = VBoxContainer.new()
	caixa_v.custom_minimum_size = Vector2(540, 0)
	caixa_v.add_theme_constant_override("separation", 18)
	p.add_child(caixa_v)
	rotulo(caixa_v, titulo, 48, Color("c93a1c"))
	v.modulate.a = 0.0
	v.create_tween().tween_property(v, "modulate:a", 1.0, 0.15)
	return caixa_v


func fecha():
	if cartao_no != null:
		cartao_no.queue_free()
		cartao_no = null
	if tab != null:
		tab.bloqueado = false


func fileira(pai):
	var h = HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 22)
	pai.add_child(h)
	return h


func mostra_metas(pai, metas, lado):
	for o in metas:
		var v = VBoxContainer.new()
		v.add_theme_constant_override("separation", -4)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pai.add_child(v)
		figura(v, img(METAS[o.w]), Vector2.ZERO, Vector2(lado, lado))
		if o.left > 0:
			rotulo(v, str(o.left), 32)
		else:
			rotulo(v, "Feito", 26, Color("1c7a38"))


# ---------- abertura e expedição ----------
func abertura():
	var t = nova_tela()
	var c = CenterContainer.new()
	t.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v = VBoxContainer.new()
	c.add_child(v)
	var logo = figura(v, img("logo"), Vector2.ZERO, Vector2(380, 380))
	logo.pivot_offset = Vector2(190, 190)
	logo.scale = Vector2.ONE * 0.6
	rotulo(v, "GoScripts", 64, Color.WHITE)
	rotulo(v, "apresenta", 30, Color("8fd8f0"))
	v.modulate.a = 0.0
	Sons.tom(330, 660, 0.7, "sino", 0.3)
	logo.create_tween().tween_property(logo, "scale", Vector2.ONE, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var a = v.create_tween()
	a.tween_property(v, "modulate:a", 1.0, 0.4)
	a.tween_interval(1.0)
	a.tween_property(v, "modulate:a", 0.0, 0.3)
	a.tween_callback(inicio)


func particulas(pai, pos, cor):
	var p = CPUParticles2D.new()
	p.texture = preload("res://assets/brilho.png")
	var mat = CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = mat
	p.position = pos
	p.color = cor
	pai.add_child(p)
	return p


func inicio():
	var t = nova_tela()
	var tam = get_viewport_rect().size
	var rodape = 150.0
	cobre(t, "cena%d" % obra, rodape)
	# pontos do desenho (400 x 760) convertidos para a tela
	var esc = maxf(tam.x / 400.0, (tam.y - rodape) / 760.0)
	var meio = Vector2(tam.x, tam.y - rodape) / 2.0
	var fogos = []
	if obra > 1:
		fogos.append([92, 424, 1.0])
		fogos.append([308, 424, 1.0])
	if obra > 4:
		fogos.append([306, 700, 1.5])
	for f in fogos:
		var q = particulas(t, meio + (Vector2(f[0], f[1]) - Vector2(200, 380)) * esc, Color(1.0, 0.5, 0.12, 0.55))
		q.amount = 16
		q.lifetime = 0.7
		q.direction = Vector2.UP
		q.spread = 14.0
		q.gravity = Vector2(0, -160)
		q.initial_velocity_min = 40.0
		q.initial_velocity_max = 110.0
		q.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		q.emission_sphere_radius = 10.0 * f[2]
		q.scale_amount_min = 0.5 * f[2]
		q.scale_amount_max = 1.2 * f[2]
	var vaga = particulas(t, tam / 2.0, Color(1.0, 0.95, 0.55, 0.7))
	vaga.amount = 22
	vaga.lifetime = 6.0
	vaga.preprocess = 6.0
	vaga.gravity = Vector2(0, -6)
	vaga.spread = 180.0
	vaga.initial_velocity_min = 8.0
	vaga.initial_velocity_max = 30.0
	vaga.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	vaga.emission_rect_extents = tam / 2.0
	vaga.scale_amount_min = 0.12
	vaga.scale_amount_max = 0.35
	var y = topo + 18.0
	placa(t, "estrela", estrelas, Vector2(20, y))
	placa(t, "pedra0", moedas, Vector2(tam.x - 200, y))
	var bf = botao(t, "Fases", "ouro", escolhe_fase, 28)
	bf.position = Vector2(tam.x / 2.0 - 75, y)
	bf.size = Vector2(150, 72)
	var nome = rotulo(t, "Tesouros\ndo Brasil", 88, Color("ffd84a"), 26, Color("6e2a0c"))
	nome.add_theme_constant_override("line_spacing", -34)
	nome.position = Vector2(0, y + 80)
	nome.size = Vector2(tam.x, 230)
	var be = botao(t, "Expedição", "ouro", expedicao, 32)
	be.position = Vector2(24, tam.y - 138)
	be.size = Vector2(270, 108)
	if obra >= OBRAS.size():
		be.text = "Completa"
		be.disabled = true
	var bj = botao(t, "Fase %d" % fase, "fogo", convite.bind(fase), 44)
	bj.position = Vector2(312, tam.y - 138)
	bj.size = Vector2(tam.x - 336, 108)


func expedicao():
	var v = cartao("Expedição")
	frase(v, "Cada fase nova vencida dá 1 estrela. Você tem %d." % estrelas, 26)
	for i in range(OBRAS.size()):
		var h = HBoxContainer.new()
		h.custom_minimum_size = Vector2(0, 66)
		v.add_child(h)
		var l = rotulo(h, OBRAS[i][0], 27)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i < obra:
			rotulo(h, "Feito", 26, Color("1c7a38"))
		elif i == obra:
			var b = botao(h, "%d" % OBRAS[i][1], "verde", faz_obra, 28)
			b.icon = img("estrela")
			b.expand_icon = true
			b.custom_minimum_size = Vector2(130, 66)
			b.disabled = estrelas < OBRAS[i][1]
		else:
			h.modulate.a = 0.5
			var n = "%d estrelas" % OBRAS[i][1]
			if OBRAS[i][1] == 1:
				n = "1 estrela"
			rotulo(h, n, 24)
	botao(v, "Fechar", "fogo", fecha)


func faz_obra():
	estrelas -= OBRAS[obra][1]
	obra += 1
	salva()
	inicio()
	Sons.fanfarra()
	# clarão rápido para mostrar a mudança no cenário
	var c = ColorRect.new()
	c.color = Color(1, 0.95, 0.7)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tela.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var a = c.create_tween()
	a.tween_property(c, "modulate:a", 0.0, 0.7)
	a.tween_callback(c.queue_free)


func escolhe_fase():
	var v = cartao("Fases")
	var r = ScrollContainer.new()
	r.custom_minimum_size = Vector2(540, 620)
	r.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(r)
	var g = GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	r.add_child(g)
	for n in range(1, maxi(30, fase + 5) + 1):
		var tipo = "fogo"
		if n < fase:
			tipo = "verde"
		var b = botao(g, str(n), tipo, convite.bind(n), 30)
		b.custom_minimum_size = Vector2(94, 88)
		b.disabled = n > fase
		b.mouse_filter = Control.MOUSE_FILTER_PASS
	botao(v, "Fechar", "ouro", fecha)


# ---------- jogo ----------
func dificil(n):
	return n % 5 == 0


func mundo(n):
	return ((n - 1) / 10) % MUNDOS.size()


func convite(n):
	var f = Fases.fase(n)
	var prova = Motor.new(f, n)
	var v = cartao("Fase %d" % n)
	frase(v, MUNDOS[mundo(n)], 26)
	if dificil(n):
		rotulo(v, "Fase difícil: vale mais 30 moedas", 26, Color("c93a1c"))
	if LICOES.has(n):
		var h = fileira(v)
		for q in LICOES[n][0]:
			figura(h, img(q), Vector2.ZERO, Vector2(96, 96))
		frase(v, LICOES[n][1], 26)
	frase(v, "Encontre em %d jogadas:" % f.moves, 28)
	mostra_metas(fileira(v), prova.goals, 100)
	botao(v, "Jogar", "verde", comeca.bind(n), 40)
	botao(v, "Voltar", "ouro", volta)


func volta():
	if tab == null:
		fecha()
	else:
		inicio()


func comeca(n):
	atual = n
	var t = nova_tela()
	var tam = get_viewport_rect().size
	cobre(t, "fundo%d" % mundo(n), 0.0)
	var y = topo + 14.0
	var marrom = Color("8a4f1c")
	var pj = PanelContainer.new()
	pj.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pj.add_theme_stylebox_override("panel", caixa(Color("fff1cf"), 26, marrom, 5))
	t.add_child(pj)
	pj.position = Vector2(16, y)
	pj.size = Vector2(140, 156)
	var vj = VBoxContainer.new()
	vj.add_theme_constant_override("separation", -12)
	pj.add_child(vj)
	r_jogadas = rotulo(vj, "0", 62)
	rotulo(vj, "jogadas", 22)
	var pm = PanelContainer.new()
	pm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pm.add_theme_stylebox_override("panel", caixa(Color("fff1cf"), 26, marrom, 5))
	t.add_child(pm)
	pm.position = Vector2(170, y)
	pm.size = Vector2(tam.x - 170 - 116, 156)
	r_metas = fileira(pm)
	var bp = botao(t, "II", "fogo", pausa, 34)
	bp.position = Vector2(tam.x - 100, y + 32)
	bp.size = Vector2(84, 90)
	# tabuleiro no meio do espaço que sobra
	var alto = y + 176.0
	var baixo = tam.y - 250.0
	var larg = Motor.W * Tabuleiro.C + Tabuleiro.BORDA * 2.0
	var altu = Motor.H * Tabuleiro.C + Tabuleiro.BORDA * 2.0
	var e = minf((tam.x - 4.0) / larg, (baixo - alto) / altu)
	tab = Tabuleiro.new()
	t.add_child(tab)
	tab.scale = Vector2.ONE * e
	tab.casa_pos = Vector2((tam.x - Motor.W * Tabuleiro.C * e) / 2.0, alto + (baixo - alto - Motor.H * Tabuleiro.C * e) / 2.0)
	tab.position = tab.casa_pos
	tab.mudou.connect(placar)
	tab.venceu.connect(vitoria)
	tab.perdeu.connect(derrota)
	tab.fala.connect(diz)
	tab.ajuda_usada.connect(gasta)
	r_dica = rotulo(t, DICA, 22, Color.WHITE, 8, Color(0, 0, 0, 0.6))
	r_dica.position = Vector2(0, tam.y - 238)
	r_dica.size = Vector2(tam.x, 40)
	r_ajudas = Control.new()
	r_ajudas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(r_ajudas)
	r_ajudas.position = Vector2(tam.x / 2.0 - 276, tam.y - 182)
	mostra_ajudas()
	tab.comeca(Fases.fase(n), randi())
	placar()


func placar():
	if tab == null or tab.m == null:
		return
	r_jogadas.text = str(tab.m.moves)
	var c = TINTA
	if tab.m.moves <= 4:
		c = Color("d42a14")
	r_jogadas.add_theme_color_override("font_color", c)
	for q in r_metas.get_children():
		q.queue_free()
	mostra_metas(r_metas, tab.m.goals, 84)


func mostra_ajudas():
	for q in r_ajudas.get_children():
		q.queue_free()
	for i in range(AJUDAS.size()):
		var a = AJUDAS[i]
		var b = botao(r_ajudas, "", "ouro", usa.bind(i))
		b.position = Vector2(i * 188, 0)
		b.size = Vector2(176, 150)
		if tab != null and tab.ferramenta == a[0]:
			b.modulate = Color(1.25, 1.25, 1.0)
		var nome = a[0]
		if nome == "carrinho":
			nome = "carrinho_h"
		figura(b, img(nome), Vector2(44, 6), Vector2(88, 88))
		var l = rotulo(b, a[1], 24)
		l.position = Vector2(0, 94)
		l.size = Vector2(176, 36)
		var n = str(ajudas[a[0]])
		if ajudas[a[0]] == 0:
			n = "+"
		var p = PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s = caixa(Color("e2472a"), 24, Color("fff1cf"), 3)
		s.set_content_margin_all(2)
		p.add_theme_stylebox_override("panel", s)
		b.add_child(p)
		p.position = Vector2(134, -12)
		p.custom_minimum_size = Vector2(48, 48)
		rotulo(p, n, 26, Color.WHITE)


func usa(i):
	if not tab.pecas_livres():
		return
	var nome = AJUDAS[i][0]
	if ajudas[nome] == 0:
		compra(i)
		return
	if nome == "bateia":
		gasta(nome)
		tab.mistura()
		return
	if tab.ferramenta == nome:
		tab.ferramenta = ""
		r_dica.text = DICA
	else:
		tab.ferramenta = nome
		r_dica.text = AJUDAS[i][2]
	mostra_ajudas()


func gasta(nome):
	ajudas[nome] -= 1
	salva()
	r_dica.text = DICA
	mostra_ajudas()


func compra(i):
	var v = cartao(AJUDAS[i][1])
	frase(v, AJUDAS[i][2])
	frase(v, "Mais 2 por 100 moedas. Você tem %d." % moedas, 26)
	var b = botao(v, "Comprar", "verde", paga.bind(i))
	b.disabled = moedas < 100
	botao(v, "Voltar", "ouro", fecha)


func paga(i):
	moedas -= 100
	ajudas[AJUDAS[i][0]] += 2
	salva()
	fecha()
	mostra_ajudas()


func diz(texto):
	var tam = get_viewport_rect().size
	var l = rotulo(tela, texto, 84, Color("ffd84a"), 26, Color("5b1f08"))
	l.size = Vector2(tam.x, 140)
	l.position = Vector2(0, tam.y * 0.44)
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2.ONE * 0.2
	l.rotation = -0.06
	var t = l.create_tween()
	t.tween_property(l, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_interval(0.45)
	t.tween_property(l, "modulate:a", 0.0, 0.25)
	t.tween_callback(l.queue_free)


func vitoria():
	var este = tab
	diz("Achou tudo!")
	Sons.fanfarra()
	var sobra = este.m.moves
	var nova = atual == fase
	var ganho = 20 + sobra * 3
	if dificil(atual):
		ganho += 30
	moedas += ganho
	if nova:
		estrelas += 1
		fase += 1
	salva()
	await get_tree().create_timer(1.0).timeout
	if tab != este:
		return
	await este.final_da_fase()
	if tab != este:
		return
	var v = cartao("Fase %d vencida!" % atual)
	var h = fileira(v)
	if nova:
		figura(h, img("estrela"), Vector2.ZERO, Vector2(130, 130))
	figura(h, img("pedra0"), Vector2.ZERO, Vector2(130, 130))
	var texto = "%d moedas" % ganho
	if nova:
		texto = "1 estrela e " + texto
	frase(v, texto, 32)
	frase(v, "Sobraram %d jogadas. Pontos: %d" % [sobra, este.m.score], 26)
	botao(v, "Próxima fase", "verde", convite.bind(atual + 1), 38)
	botao(v, "Ver a expedição", "ouro", inicio)


func derrota():
	Sons.tom(300, 90, 0.6, "sino", 0.4)
	var v = cartao("Acabaram as jogadas")
	frase(v, "Faltou pouco:")
	var faltam = []
	for o in tab.m.goals:
		if o.left > 0:
			faltam.append(o)
	mostra_metas(fileira(v), faltam, 100)
	frase(v, "Você tem %d moedas." % moedas, 26)
	var b = botao(v, "Mais 5 jogadas por 100", "verde", continua)
	b.disabled = moedas < 100
	botao(v, "Tentar de novo", "fogo", comeca.bind(atual))
	botao(v, "Sair", "ouro", inicio)


func continua():
	moedas -= 100
	salva()
	tab.m.moves += 5
	tab.acabou = false
	fecha()
	placar()


func pausa():
	if tab == null or tab.acabou:
		return
	var v = cartao("Pausa")
	frase(v, "Se sair agora, perde o progresso desta fase.", 26)
	botao(v, "Continuar", "verde", fecha)
	var s = "Som: ligado"
	if not Sons.ligado:
		s = "Som: desligado"
	botao(v, s, "ouro", troca_som)
	botao(v, "Sair da fase", "fogo", inicio)


func troca_som():
	Sons.ligado = not Sons.ligado
	salva()
	pausa()
