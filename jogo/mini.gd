extends RefCounted
# Central de MINIJOGOS: Roleta (tela que já existia), Raspadinha e Caixas.
# Tudo só com MOEDAS do jogo (nada de dinheiro de verdade). Cada um tem 1 grátis por dia.
# Desempenho: a raspadinha desenha a "prata" toda num único comando para a GPU e só
# redesenha quando o dedo raspa; as caixas só animam enquanto estão abrindo.

var ui
var game

const RASPA_PRICE := 500
# símbolos da raspadinha: [tipo, valor, peso]  (o resto do peso = não ganhou nada)
const RASPA_SYMS := [["c", 300, 24.0], ["c", 700, 13.0], ["c", 1500, 6.0], ["c", 5000, 1.5], ["g", 5, 2.5]]
const RASPA_LOSE := 53.0

# caixas: preço, prêmio em moedas (mín/máx), chance de vir item, faixa de preço do item
const BOXES := [
	{"id": "comum", "name": "CAIXA COMUM", "price": 1500, "cmin": 500, "cmax": 1600, "item": 0.40, "imin": 1, "imax": 1300, "col": Color("2f7fd6"), "free": true},
	{"id": "rara", "name": "CAIXA RARA", "price": 4500, "cmin": 1500, "cmax": 4800, "item": 0.45, "imin": 900, "imax": 2700, "col": Color("8a4ad6"), "free": false},
	{"id": "lendaria", "name": "CAIXA LENDÁRIA", "price": 12000, "cmin": 4000, "cmax": 12500, "item": 0.45, "imin": 2200, "imax": 11000, "col": Color("e0a82e"), "free": false},
]


var raspa_card: Control
var raspa_fx: Control
var raspa_btn: Button
var raspa_info: Label
var raspa_syms: Array = []        # 9 símbolos (índices em RASPA_SYMS)
var raspa_win := -1               # índice do símbolo premiado (-1 = não ganhou)
var raspa_active := false
var raspa_last := Vector2(-1, -1)
var raspa_done_t := -1.0
var box_btns: Array = []
var tabs_nodes: Array = []


func setup(u) -> void:
	ui = u
	game = u.game
	_build_raspa()
	_build_caixas()
	add_tabs("roleta")


func _f() -> Font:
	return ThemeDB.fallback_font


func today() -> String:
	return game.today_str()


func raspa_free() -> bool:
	return str(game.save.get("raspa_day", "")) != today()


func box_free() -> bool:
	return str(game.save.get("box_day", "")) != today()


func any_free() -> bool:
	return game.can_spin() or raspa_free() or box_free()


# ------------------------------------------------------------------ abas da esquerda
func add_tabs(sname: String) -> void:
	var scr: Control = ui.screens[sname]
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	col.position = Vector2(14, 120)
	scr.add_child(col)
	for t in [["roleta", "ROLETA", "wheel"], ["raspa", "RASPADINHA", "raspa"], ["caixas", "CAIXAS", "box"]]:
		var b := Button.new()
		b.flat = true
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		b.custom_minimum_size = Vector2(112, 118)
		var key: String = t[0]
		var label: String = t[1]
		var kind: String = t[2]
		var on: bool = key == sname
		b.draw.connect(func():
			var r := Rect2(Vector2.ZERO, b.size)
			var bg: StyleBoxFlat = ui.sbox(Color(0.10, 0.16, 0.26, 0.96) if on else Color(0.03, 0.05, 0.09, 0.88), 18, Color("f4c542") if on else Color(1, 1, 1, 0.14), 3 if on else 1, 0)
			b.draw_style_box(bg, r)
			if on:
				b.draw_style_box(ui.sbox(Color("f4c542"), 3), Rect2(r.size.x - 6, 22, 6, r.size.y - 44))
			var c := Vector2(r.size.x / 2.0, 48)
			b.draw_circle(c, 32, Color(1, 1, 1, 0.06))
			icon(b, kind, c, 1.25)
			b.draw_string(_f(), Vector2(0, r.size.y - 16), label, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13 if label.length() > 7 else 15, Color.WHITE if on else Color(1, 1, 1, 0.7))
			var free: bool = (key == "roleta" and game.can_spin()) or (key == "raspa" and raspa_free()) or (key == "caixas" and box_free())
			if free:
				var bc := Vector2(r.size.x - 14, 14)
				b.draw_circle(bc, 12, Color("e53935"))
				b.draw_arc(bc, 12, 0, TAU, 20, Color.WHITE, 2.0)
				b.draw_string(_f(), bc + Vector2(-12, 6), "!", HORIZONTAL_ALIGNMENT_CENTER, 24, 15, Color.WHITE))
		b.pressed.connect(func():
			if key != sname:
				game.play("click", 0.5)
				ui.show_screen(key))
		col.add_child(b)
		tabs_nodes.append(b)


func refresh_tabs() -> void:
	for b in tabs_nodes:
		if is_instance_valid(b):
			b.queue_redraw()


# ícones desenhados (sem imagem: leve e nítido em qualquer tela)
func icon(c: CanvasItem, kind: String, p: Vector2, s: float = 1.0) -> void:
	if kind == "wheel":
		c.draw_set_transform(p, 0.0, Vector2(s, s))
		ui._small_icon(c, "wheel", Vector2.ZERO)
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	elif kind == "raspa":
		var r := Rect2(p - Vector2(20, 14) * s, Vector2(40, 28) * s)
		c.draw_style_box(ui.sbox(Color("f4c542"), int(5 * s)), r)
		c.draw_style_box(ui.sbox(Color("c9ced6"), int(3 * s)), Rect2(r.position + Vector2(5, 5) * s, r.size - Vector2(10, 10) * s))
		c.draw_line(p + Vector2(-10, 4) * s, p + Vector2(10, -4) * s, Color("8a5a10"), 3.0 * s)
		c.draw_circle(p + Vector2(12, -8) * s, 4 * s, Color.WHITE)
	elif kind == "box":
		draw_box(c, p + Vector2(0, 4) * s, 34.0 * s, Color("e0a82e"), 0.0)


# baú desenhado: corpo, faixas, fechadura; lid = 0 fechado .. 1 aberto
func draw_box(c: CanvasItem, p: Vector2, w: float, col: Color, lid: float) -> void:
	var h := w * 0.62
	var body := Rect2(p.x - w / 2.0, p.y - h * 0.15, w, h * 0.75)
	c.draw_style_box(ui.sbox(Color(0, 0, 0, 0.35), int(w * 0.08)), Rect2(body.position + Vector2(0, w * 0.06), body.size))
	c.draw_style_box(ui.sbox(col.darkened(0.25), int(w * 0.08)), body)
	c.draw_rect(Rect2(body.position.x, body.position.y, w, h * 0.12), col.darkened(0.45))
	for fx in [0.22, 0.78]:
		c.draw_rect(Rect2(body.position.x + w * fx - w * 0.05, body.position.y, w * 0.1, body.size.y), Color("f4d27a"))
	var lid_y := body.position.y - h * 0.32 - lid * h * 0.5
	var lr := Rect2(p.x - w / 2.0 - w * 0.03, lid_y, w * 1.06, h * 0.36)
	c.draw_style_box(ui.sbox(col, int(w * 0.1)), lr)
	c.draw_style_box(ui.sbox(Color(1, 1, 1, 0.18), int(w * 0.08)), Rect2(lr.position + Vector2(w * 0.06, h * 0.04), Vector2(lr.size.x - w * 0.12, h * 0.1)))
	for fx in [0.22, 0.78]:
		c.draw_rect(Rect2(lr.position.x + lr.size.x * fx - w * 0.05, lr.position.y, w * 0.1, lr.size.y), Color("f4d27a"))
	var lk := Vector2(p.x, body.position.y + h * 0.06)
	c.draw_style_box(ui.sbox(Color("f4d27a"), int(w * 0.04)), Rect2(lk - Vector2(w * 0.09, w * 0.07), Vector2(w * 0.18, w * 0.16)))
	c.draw_circle(lk + Vector2(0, w * 0.01), w * 0.025, Color("5a3a0a"))


# ------------------------------------------------------------------ RASPADINHA
func _build_raspa() -> void:
	var v: VBoxContainer = ui.mk_screen("raspa", 10)
	ui.add_bg("raspa", "res://assets/menu_bg.jpg", 0.35)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	raspa_card = Control.new()
	raspa_card.custom_minimum_size = Vector2(560, 420)
	raspa_card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	raspa_card.mouse_filter = Control.MOUSE_FILTER_STOP
	raspa_card.draw.connect(_draw_raspa)
	raspa_card.gui_input.connect(_raspa_input)
	row.add_child(raspa_card)
	cover_node = ColorRect.new()
	cover_node.position = COVER.position
	cover_node.size = COVER.size
	cover_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = COVER_SHADER
	sm.shader = sh
	cover_node.material = sm
	cover_node.visible = false
	raspa_card.add_child(cover_node)
	# camada por cima da prata: pozinho e brilhos
	var fxl := Control.new()
	fxl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fxl.set_anchors_preset(Control.PRESET_FULL_RECT)
	fxl.draw.connect(_draw_raspa_fx.bind(fxl))
	raspa_card.add_child(fxl)
	raspa_fx = fxl
	_mask_reset()
	# painel da direita
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", ui.sbox(Color(0.03, 0.05, 0.1, 0.92), 28, Color(0.96, 0.77, 0.26, 0.6), 2, 16))
	row.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	rv.custom_minimum_size = Vector2(380, 0)
	rp.add_child(ui.margin(rv, 20))
	var tt := Control.new()
	tt.custom_minimum_size = Vector2(380, 64)
	tt.draw.connect(func():
		tt.draw_string_outline(_f(), Vector2(0, 40), "RASPADINHA", HORIZONTAL_ALIGNMENT_CENTER, 380, 38, 8, Color("3a2402"))
		tt.draw_string(_f(), Vector2(0, 40), "RASPADINHA", HORIZONTAL_ALIGNMENT_CENTER, 380, 38, Color("f7c33a"))
		tt.draw_string(_f(), Vector2(0, 62), "Ache 3 iguais e ganhe o prêmio!", HORIZONTAL_ALIGNMENT_CENTER, 380, 15, Color(1, 1, 1, 0.6)))
	rv.add_child(tt)
	rv.add_child(ui._section("PRÊMIOS (3 IGUAIS)"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	rv.add_child(grid)
	var tot := RASPA_LOSE
	for sy in RASPA_SYMS:
		tot += float(sy[2])
	for i in range(RASPA_SYMS.size() - 1, -1, -1):
		var sy: Array = RASPA_SYMS[i]
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(186, 46)
		var ch := float(sy[2]) / tot * 100.0
		cell.draw.connect(func():
			cell.draw_style_box(ui.sbox(Color(1, 1, 1, 0.05), 12, Color(1, 1, 1, 0.12), 1, 0), Rect2(Vector2.ZERO, cell.size))
			_sym(cell, sy, Vector2(26, 23), 0.62)
			game.tb_flush(cell)
			cell.draw_string(_f(), Vector2(52, 21), ("%d GRANA" % int(sy[1])) if sy[0] == "g" else ("%d moedas" % int(sy[1])), HORIZONTAL_ALIGNMENT_LEFT, 130, 16, Color.WHITE)
			cell.draw_string(_f(), Vector2(52, 38), "chance %.1f%%" % ch, HORIZONTAL_ALIGNMENT_LEFT, 130, 11, Color(1, 1, 1, 0.5)))
		grid.add_child(cell)
	raspa_info = ui.mk_lbl("", 15, Color(1, 1, 1, 0.8), 3)
	raspa_info.custom_minimum_size = Vector2(380, 40)
	raspa_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(raspa_info)
	raspa_btn = ui.mk_btn("", 380, 64, ui.GREEN, 24)
	raspa_btn.pressed.connect(_raspa_buy)
	rv.add_child(raspa_btn)
	var back: Button = ui.mk_btn("◀  VOLTAR", 380, 52, ui.GRAY, 22)
	back.pressed.connect(func(): ui.show_screen("main"))
	rv.add_child(back)
	add_tabs("raspa")


func raspa_refresh() -> void:
	refresh_tabs()
	if raspa_active:
		raspa_btn.text = "REVELAR TUDO"
		raspa_info.text = "Raspe com o dedo os 9 quadradinhos."
	elif raspa_free():
		raspa_btn.text = "RASPADINHA GRÁTIS"
		raspa_info.text = "Você tem 1 raspadinha grátis hoje!"
	else:
		raspa_btn.text = "COMPRAR  •  %d moedas" % RASPA_PRICE
		raspa_info.text = "A grátis volta amanhã. Ou compre uma com moedas."
	raspa_btn.disabled = not raspa_active and not raspa_free() and int(game.save.coins) < RASPA_PRICE
	raspa_card.queue_redraw()


func _raspa_buy() -> void:
	if raspa_active:
		for k in 9:
			if cell_left[k] > 0:
				_clear_cell(k)
		_raspa_check()
		_mask_push()
		return
	var free := raspa_free()
	if not free:
		if int(game.save.coins) < RASPA_PRICE:
			ui.say("Moedas insuficientes.")
			return
		game.save.coins = int(game.save.coins) - RASPA_PRICE
		game.eco(-RASPA_PRICE, 0, "raspa")
	else:
		game.save["raspa_day"] = today()
	# sorteia o resultado já na compra (o prêmio é creditado agora; raspar só revela)
	var tot := RASPA_LOSE
	for sy in RASPA_SYMS:
		tot += float(sy[2])
	var roll := randf() * tot
	raspa_win = -1
	var acc := RASPA_LOSE
	if roll >= acc:
		for i in RASPA_SYMS.size():
			acc += float(RASPA_SYMS[i][2])
			if roll < acc:
				raspa_win = i
				break
	raspa_syms = _raspa_layout(raspa_win)
	if raspa_win >= 0:
		var sy: Array = RASPA_SYMS[raspa_win]
		if sy[0] == "g":
			game.save["grana"] = int(game.save.get("grana", 0)) + int(sy[1])
			game.eco(0, int(sy[1]), "raspa")
		else:
			game.save.coins = int(game.save.coins) + int(sy[1])
			game.eco(int(sy[1]), 0, "raspa")
	game.write_save()
	ui.refresh_top()
	_mask_reset()
	dust.clear()
	spark.clear()
	raspa_active = true
	raspa_done_t = -1.0
	game.mission_event("raspa", 1)
	game.play("card", 0.8)
	raspa_refresh()


# monta os 9 símbolos: se ganhou, 3 do prêmio e os outros no máximo 2 de cada (nunca outro trio)
func _raspa_layout(win: int) -> Array:
	var out: Array = []
	var cnt := {}
	if win >= 0:
		for k in 3:
			out.append(win)
		cnt[win] = 3
	while out.size() < 9:
		var s := randi() % RASPA_SYMS.size()
		if s == win:
			continue
		if int(cnt.get(s, 0)) >= 2:
			continue
		cnt[s] = int(cnt.get(s, 0)) + 1
		out.append(s)
	out.shuffle()
	return out


# ---- RASPAGEM DE VERDADE: uma "máscara" fina (240x150) cobre os 9 quadradinhos; cada toque/arrasto
# apaga um círculo exatamente onde o dedo passa. A prata é desenhada por um shader (brilho metálico,
# moedas em relevo) que lê essa máscara: 1 desenho só, e a imagem só é atualizada quando raspa.
const MW := 240
const MH := 150
const COVER := Rect2(36, 92, 480, 300)  # área da prata no bilhete (3x3 quadradinhos de 160x100)
const BRUSH := 11                       # raio do "dedo" na máscara (≈ 22 px na tela)
var mask_data := PackedByteArray()
var mask_img: Image
var mask_tex: ImageTexture
var cover_node: ColorRect
var cell_left: PackedInt32Array = PackedInt32Array()  # pixels de prata que ainda restam em cada quadradinho
var cell_total := 0
var dust: Array = []       # pozinho de prata que cai ao raspar
var spark: Array = []      # moedinhas/brilhos quando ganha
var raspa_t := 0.0

const COVER_SHADER := """
shader_type canvas_item;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform float t = 0.0;
float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	float m = texture(mask, uv).r;
	if (m < 0.02) { discard; }
	vec2 cell = uv * vec2(3.0, 3.0);
	vec2 cuv = fract(cell);
	// metal escovado com variação fina
	float g = 0.55 + 0.10 * sin((uv.x * 5.0 + uv.y * 2.0) * 3.14159) + 0.08 * h21(floor(uv * vec2(480.0, 300.0))) + 0.10 * (1.0 - fract(cell.y));
	vec3 col = vec3(g * 0.96, g, g * 1.06);
	// moeda em relevo no centro de cada quadradinho
	vec2 q = (cuv - 0.5) * vec2(1.6, 1.0);
	float r = length(q);
	float ring = smoothstep(0.03, 0.0, abs(r - 0.25)) ;
	float inner = smoothstep(0.17, 0.15, r);
	col += vec3(0.22) * ring * (q.y < 0.0 ? 1.0 : -0.9);
	col += vec3(0.08) * inner * (0.5 - q.y);
	// "S" do Sinucou dentro da moeda (traço simples)
	float s1 = smoothstep(0.025, 0.0, abs(length(q - vec2(0.0, -0.05)) - 0.06)) * step(q.x, 0.02 + q.y * 0.0) ;
	float s2 = smoothstep(0.025, 0.0, abs(length(q - vec2(0.0, 0.06)) - 0.06)) * step(-0.02, q.x);
	col -= vec3(0.18) * clamp(s1 + s2, 0.0, 1.0) * inner;
	// separação entre quadradinhos
	float bd = min(min(cuv.x, 1.0 - cuv.x), min(cuv.y, 1.0 - cuv.y));
	col *= 1.0 - 0.28 * smoothstep(0.035, 0.0, bd);
	// brilho que passa
	float sw = smoothstep(0.06, 0.0, abs(fract(uv.x * 0.8 - uv.y * 0.35 - t * 0.22) - 0.5) - 0.42);
	col += vec3(0.30) * sw;
	// borda da parte raspada mais escura (dá profundidade)
	float edge = smoothstep(0.75, 0.25, m);
	col *= 1.0 - 0.35 * edge;
	COLOR = vec4(col, smoothstep(0.02, 0.5, m));
}
"""


func _mask_reset() -> void:
	mask_data = PackedByteArray()
	mask_data.resize(MW * MH)
	mask_data.fill(255)
	cell_total = (MW / 3) * (MH / 3)
	cell_left = PackedInt32Array()
	cell_left.resize(9)
	cell_left.fill(cell_total)
	_mask_push()


func _mask_push() -> void:
	if mask_img == null:
		mask_img = Image.create_from_data(MW, MH, false, Image.FORMAT_L8, mask_data)
		mask_tex = ImageTexture.create_from_image(mask_img)
		(cover_node.material as ShaderMaterial).set_shader_parameter("mask", mask_tex)
	else:
		mask_img.set_data(MW, MH, false, Image.FORMAT_L8, mask_data)
		mask_tex.update(mask_img)


# apaga um círculo da prata no ponto p (coordenadas do bilhete). Devolve quantos pixels saíram.
func _stamp(p: Vector2) -> int:
	var mx := int((p.x - COVER.position.x) / COVER.size.x * MW)
	var my := int((p.y - COVER.position.y) / COVER.size.y * MH)
	if mx < -BRUSH or my < -BRUSH or mx > MW + BRUSH or my > MH + BRUSH:
		return 0
	var n := 0
	var r2 := BRUSH * BRUSH
	var cw := MW / 3
	var chh := MH / 3
	for y in range(maxi(0, my - BRUSH), mini(MH, my + BRUSH + 1)):
		var dy := y - my
		var row := y * MW
		for x in range(maxi(0, mx - BRUSH), mini(MW, mx + BRUSH + 1)):
			var dx := x - mx
			var d2 := dx * dx + dy * dy
			if d2 > r2:
				continue
			var i := row + x
			var v := mask_data[i]
			if v == 0:
				continue
			# borda do "dedo" macia e um pouco irregular, como raspadinha de verdade
			var nv := 0 if d2 < r2 * 0.6 else mini(int(v), int(255.0 * (float(d2) / float(r2) - 0.6) / 0.4) + ((x * 7 + y * 13) % 40))
			if nv < 30:
				nv = 0
			if nv < v:
				mask_data[i] = nv
				if nv == 0:
					var k := mini(2, y / chh) * 3 + mini(2, x / cw)
					cell_left[k] -= 1
					n += 1
	return n


func _clear_cell(k: int) -> void:
	var cw := MW / 3
	var chh := MH / 3
	var x0 := (k % 3) * cw
	var y0 := (k / 3) * chh
	for y in range(y0, y0 + chh):
		for x in range(x0, x0 + cw):
			mask_data[y * MW + x] = 0
	cell_left[k] = 0
	# pozinho saindo do quadradinho inteiro
	var cr := _cell_rect(k)
	for i in 10:
		dust.append({"p": cr.position + Vector2(randf() * cr.size.x, randf() * cr.size.y), "v": Vector2(randf_range(-40, 40), randf_range(-80, 10)), "life": 0.7})


func _cell_open(k: int) -> bool:
	return cell_left.size() == 9 and cell_left[k] <= 0


func _cell_rect(k: int) -> Rect2:
	return Rect2(COVER.position.x + (k % 3) * 160.0 + 4.0, COVER.position.y + (k / 3) * 100.0 + 4.0, 152.0, 92.0)


func _raspa_input(ev: InputEvent) -> void:
	if not raspa_active:
		return
	var p := Vector2(-1, -1)
	if ev is InputEventMouseButton:
		if ev.pressed:
			p = ev.position
			raspa_last = p
		else:
			raspa_last = Vector2(-1, -1)
	elif ev is InputEventMouseMotion and (ev.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
		p = ev.position
	elif ev is InputEventScreenDrag:
		p = ev.position
	elif ev is InputEventScreenTouch:
		if ev.pressed:
			p = ev.position
			raspa_last = p
		else:
			raspa_last = Vector2(-1, -1)
	if p.x < 0:
		return
	var a := raspa_last if raspa_last.x >= 0 else p
	var got := 0
	var steps := maxi(1, int(a.distance_to(p) / 6.0))
	for s in steps + 1:
		got += _stamp(a.lerp(p, float(s) / float(steps)))
	raspa_last = p
	if got > 0:
		if dust.size() < 60:
			for i in mini(4, 1 + got / 30):
				dust.append({"p": p + Vector2(randf_range(-14, 14), randf_range(-10, 10)), "v": Vector2(randf_range(-60, 60), randf_range(-40, 60)), "life": 0.6})
		if Engine.get_process_frames() % 4 == 0:
			game.play("tick", 0.12)
		_raspa_check()
		_mask_push()


func _scratch_at(p: Vector2) -> bool:
	return _stamp(p) > 0


func _raspa_check() -> void:
	var all := true
	for k in 9:
		if cell_left[k] > 0:
			# raspou ~65% do quadradinho: revela o resto sozinho
			if cell_left[k] < int(cell_total * 0.35):
				_clear_cell(k)
			else:
				all = false
	if all and raspa_active:
		raspa_active = false
		raspa_done_t = 0.0
		_mask_push()
		if raspa_win >= 0:
			var sy: Array = RASPA_SYMS[raspa_win]
			var rw: Dictionary = {"grana": int(sy[1])} if sy[0] == "g" else {"coins": int(sy[1])}
			var txt: String = ("+%d GRANA" % int(sy[1])) if sy[0] == "g" else ("+%d MOEDAS" % int(sy[1]))
			for k in 9:
				if int(raspa_syms[k]) == raspa_win:
					var cc := _cell_rect(k).get_center()
					for i in 14:
						spark.append({"p": cc, "v": Vector2.from_angle(randf() * TAU) * randf_range(80, 220), "life": 1.2, "g": sy[0] == "g"})
			game.play("cash", 0.8)
			ui.get_tree().create_timer(1.1).timeout.connect(func(): ui.show_reward("Raspadinha premiada!", txt, rw))
		else:
			game.play("lose", 0.5)
			ui.say("Não foi dessa vez! Tente outra raspadinha.", 2.5)
		raspa_refresh()


# chamado a cada quadro pela tela (só quando a raspadinha está aberta)
func tick(delta: float) -> void:
	raspa_t += delta
	if cover_node != null and cover_node.visible:
		(cover_node.material as ShaderMaterial).set_shader_parameter("t", raspa_t)
	var busy := not dust.is_empty() or not spark.is_empty() or (raspa_done_t >= 0.0 and raspa_done_t < 3.0)
	for arr in [dust, spark]:
		for i in range(arr.size() - 1, -1, -1):
			var d: Dictionary = arr[i]
			d.life = float(d.life) - delta
			if float(d.life) <= 0.0:
				arr.remove_at(i)
				continue
			d.v = Vector2(d.v) + Vector2(0, 420.0 * delta)
			d.p = Vector2(d.p) + Vector2(d.v) * delta
	if raspa_done_t >= 0.0:
		raspa_done_t += delta
	if busy:
		raspa_card.queue_redraw()


# símbolo: moedas (pilha com valor) ou Grana
func _sym(c: CanvasItem, sy: Array, p: Vector2, s: float) -> void:
	# desenhado em lote (quem chama faz game.tb_flush): moeda leve, poucos triângulos
	if sy[0] == "g":
		var r := 20.0 * s
		game.tb_poly(PackedVector2Array([p + Vector2(-r, -r * 0.3), p + Vector2(-r * 0.5, -r * 0.85), p + Vector2(r * 0.5, -r * 0.85), p + Vector2(r, -r * 0.3), p + Vector2(0, r)]), Color("a463ff"))
		game.tb_poly(PackedVector2Array([p + Vector2(-r * 0.5, -r * 0.85), p + Vector2(r * 0.5, -r * 0.85), p + Vector2(r * 0.25, -r * 0.3), p + Vector2(-r * 0.25, -r * 0.3)]), Color("e2c4ff"))
		return
	var v := int(sy[1])
	var n := 1 if v < 500 else (2 if v < 1000 else (3 if v < 3000 else 4))
	for k in n:
		var cp := p + Vector2((k - (n - 1) / 2.0) * 9.0 * s, -k * 3.0 * s + 2.0)
		var r := 17.0 * s
		game.tb_circle(cp + Vector2(0, 2.0 * s), r, Color("8a5a10"), 18)
		game.tb_circle(cp, r, Color("e0a32a"), 18)
		game.tb_circle(cp, r * 0.76, Color("f6c945"), 16)
		game.tb_ring(cp, r * 0.5, Color("c98a12"), 2.0 * s, 14)
		game.tb_circle(cp + Vector2(-r * 0.35, -r * 0.4), r * 0.2, Color(1, 1, 1, 0.6), 8)


func _draw_raspa() -> void:
	var c := raspa_card
	var r := Rect2(Vector2.ZERO, c.size)
	var f := _f()
	# bilhete: borda dourada com brilho, "picotes" nas laterais e fundo vinho com raios de luz
	var sh: StyleBoxFlat = ui.sbox(Color(0, 0, 0, 0), 26)
	sh.shadow_color = Color(1.0, 0.72, 0.2, 0.30)
	sh.shadow_size = 26
	c.draw_style_box(sh, r)
	c.draw_style_box(ui.sbox(Color("c98a12"), 26), r)
	c.draw_style_box(ui.sbox(Color("f6c945"), 24), r.grow(-3))
	c.draw_style_box(ui.sbox(Color("fff2b0"), 22), Rect2(r.position + Vector2(6, 5), Vector2(r.size.x - 12, 10)))
	var inner := r.grow(-12)
	var ib: StyleBoxFlat = ui.sbox(Color("3a0718"), 18)
	c.draw_style_box(ib, inner)
	var ctop := Vector2(r.size.x / 2.0, 40)
	for k in 16:
		var a0 := PI * (0.05 + 0.9 * float(k) / 15.0)
		var d0 := Vector2.from_angle(a0 - 0.035)
		var d1 := Vector2.from_angle(a0 + 0.035)
		game.tb_poly(PackedVector2Array([ctop, ctop + d0 * 420.0, ctop + d1 * 420.0]), Color(1, 0.75, 0.3, 0.05))
	game.tb_circle(Vector2(r.size.x / 2.0, 250), 230, Color(0.75, 0.1, 0.25, 0.18), 48)
	for k in 26:
		var sp := Vector2(24 + fposmod(float(k) * 97.3, r.size.x - 48), 24 + fposmod(float(k) * 53.7, r.size.y - 48))
		var tw := 0.5 + 0.5 * sin(raspa_t * 2.0 + float(k))
		game.tb_circle(sp, 1.4 + tw, Color(1, 0.9, 0.6, 0.35 * tw), 6)
	game.tb_flush(c)
	# picotes (meia-lua) nas laterais
	for side in [0.0, r.size.x]:
		c.draw_circle(Vector2(side, r.size.y * 0.5), 16, Color("07101c"))
	# faixa do título
	var rib := Rect2(70, 22, r.size.x - 140, 50)
	c.draw_colored_polygon(PackedVector2Array([rib.position + Vector2(-26, 8), rib.position, rib.position + Vector2(0, rib.size.y), rib.position + Vector2(-26, rib.size.y + 8), rib.position + Vector2(-14, rib.size.y * 0.5 + 6)]), Color("a8740c"))
	c.draw_colored_polygon(PackedVector2Array([Vector2(rib.end.x + 26, rib.position.y + 8), Vector2(rib.end.x, rib.position.y), rib.end, Vector2(rib.end.x + 26, rib.end.y + 8), Vector2(rib.end.x + 14, rib.position.y + rib.size.y * 0.5 + 6)]), Color("a8740c"))
	c.draw_style_box(ui.sbox(Color("f6c945"), 10, Color("fff2b0"), 2, 0), rib)
	c.draw_string_outline(f, Vector2(rib.position.x, rib.position.y + 35), "RASPADINHA DA SORTE", HORIZONTAL_ALIGNMENT_CENTER, rib.size.x, 26, 4, Color("fff6c8"))
	c.draw_string(f, Vector2(rib.position.x, rib.position.y + 35), "RASPADINHA DA SORTE", HORIZONTAL_ALIGNMENT_CENTER, rib.size.x, 26, Color("5a2a02"))
	c.draw_string(f, Vector2(0, 86), "ache 3 iguais e ganhe o prêmio", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 13, Color(1, 0.88, 0.6, 0.75))
	# quadradinhos (papel creme); os premiados brilham quando revelados
	var has := raspa_syms.size() == 9
	for k in 9:
		var cr := _cell_rect(k)
		var win := has and raspa_win >= 0 and int(raspa_syms[k]) == raspa_win and not raspa_active
		if win:
			var pul := 0.5 + 0.5 * sin(raspa_t * 6.0)
			var gl: StyleBoxFlat = ui.sbox(Color(0, 0, 0, 0), 12)
			gl.shadow_color = Color(1.0, 0.85, 0.3, 0.55 + 0.35 * pul)
			gl.shadow_size = int(10 + 8 * pul)
			c.draw_style_box(gl, cr)
		c.draw_style_box(ui.sbox(Color("fff3d6") if not win else Color("fff0a0"), 12, Color("ffd35a") if win else Color(0.55, 0.35, 0.15, 0.6), 3 if win else 1, 0), cr)
		c.draw_style_box(ui.sbox(Color(1, 1, 1, 0.5), 10), Rect2(cr.position + Vector2(4, 3), Vector2(cr.size.x - 8, 10)))
		if has:
			var sy: Array = RASPA_SYMS[int(raspa_syms[k])]
			_sym(c, sy, cr.get_center() + Vector2(0, -12), 1.0)
	game.tb_flush(c)
	if has:
		for k in 9:
			var cr := _cell_rect(k)
			var sy: Array = RASPA_SYMS[int(raspa_syms[k])]
			var lab: String = ("%d GRANA" % int(sy[1])) if sy[0] == "g" else str(int(sy[1]))
			c.draw_string(f, Vector2(cr.position.x, cr.end.y - 10), lab, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 18, Color("4a2a06"))
	c.draw_string(f, Vector2(0, r.size.y - 14), "SINUCOU  •  SÉRIE NATAL 2026", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 11, Color(1, 0.85, 0.5, 0.5))
	# prata (shader) por cima dos símbolos
	cover_node.visible = raspa_active or not has
	if raspa_fx != null:
		raspa_fx.queue_redraw()


# por cima da prata: aviso "compre/raspe", pozinho e moedinhas da vitória
func _draw_raspa_fx(c: Control) -> void:
	var has := raspa_syms.size() == 9
	if not has and not raspa_active:
		var br := Rect2(130, 196, 300, 92)
		c.draw_style_box(ui.sbox(Color(0.02, 0.03, 0.06, 0.82), 18, Color(1, 0.85, 0.4, 0.6), 2, 0), br)
		c.draw_string(_f(), Vector2(br.position.x, br.position.y + 40), "Pegue a grátis ou compre", HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 19, Color.WHITE)
		c.draw_string(_f(), Vector2(br.position.x, br.position.y + 68), "e raspe com o dedo", HORIZONTAL_ALIGNMENT_CENTER, br.size.x, 15, Color(1, 1, 1, 0.7))
	elif raspa_active and cell_left.size() == 9 and cell_left[0] == cell_total and cell_left[4] == cell_total and cell_left[8] == cell_total:
		var bob := sin(raspa_t * 3.0) * 6.0
		var hp := Vector2(COVER.get_center().x + 40, COVER.get_center().y + 40 + bob)
		c.draw_string_outline(_f(), Vector2(0, COVER.position.y + 160), "RASPE AQUI", HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 30, 6, Color(0.15, 0.15, 0.2, 0.7))
		c.draw_string(_f(), Vector2(0, COVER.position.y + 160), "RASPE AQUI", HORIZONTAL_ALIGNMENT_CENTER, c.size.x, 30, Color(1, 1, 1, 0.92))
		c.draw_circle(hp, 12, Color(1, 1, 1, 0.85))
		c.draw_circle(hp, 18, Color(1, 1, 1, 0.25))
	for d in dust:
		var a := clampf(float(d.life) / 0.6, 0.0, 1.0)
		game.tb_circle(d.p, 2.2, Color(0.85, 0.87, 0.92, a), 6)
	for d in spark:
		var a2 := clampf(float(d.life) / 1.2, 0.0, 1.0)
		if bool(d.g):
			game.tb_circle(d.p, 5.0, Color(0.7, 0.45, 1.0, a2), 8)
		else:
			game.tb_circle(d.p, 6.0, Color(0.88, 0.62, 0.15, a2), 10)
			game.tb_circle(d.p, 4.2, Color(1.0, 0.85, 0.3, a2), 10)
	game.tb_flush(c)


# ------------------------------------------------------------------ CAIXAS
func _build_caixas() -> void:
	var v: VBoxContainer = ui.mk_screen("caixas", 14)
	ui.add_bg("caixas", "res://assets/menu_bg.jpg", 0.35)
	var tt := Control.new()
	tt.custom_minimum_size = Vector2(900, 70)
	tt.draw.connect(func():
		tt.draw_string_outline(_f(), Vector2(0, 44), "CAIXAS", HORIZONTAL_ALIGNMENT_CENTER, 900, 44, 8, Color("3a2402"))
		tt.draw_string(_f(), Vector2(0, 44), "CAIXAS", HORIZONTAL_ALIGNMENT_CENTER, 900, 44, Color("f7c33a"))
		tt.draw_string(_f(), Vector2(0, 68), "Moedas ou um item que você ainda não tem  •  Caixa Comum grátis todo dia", HORIZONTAL_ALIGNMENT_CENTER, 900, 15, Color(1, 1, 1, 0.6)))
	v.add_child(tt)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	box_btns.clear()
	for bx in BOXES:
		var card := Control.new()
		card.custom_minimum_size = Vector2(300, 400)
		var b: Dictionary = bx
		card.draw.connect(func():
			var r := Rect2(Vector2.ZERO, card.size)
			var col: Color = b.col
			var gl: StyleBoxFlat = ui.sbox(Color(0, 0, 0, 0), 24)
			gl.shadow_color = Color(col.r, col.g, col.b, 0.35)
			gl.shadow_size = 18
			card.draw_style_box(gl, r)
			card.draw_style_box(ui.sbox(Color(0.03, 0.05, 0.1, 0.94), 24, Color(col.lightened(0.3).r, col.lightened(0.3).g, col.lightened(0.3).b, 0.8), 2, 0), r)
			var top := Rect2(2, 2, r.size.x - 4, 200)
			var tsb: StyleBoxFlat = ui.sbox(col.darkened(0.45), 0)
			tsb.corner_radius_top_left = 22
			tsb.corner_radius_top_right = 22
			card.draw_style_box(tsb, top)
			card.draw_circle(top.get_center(), 90, Color(col.r, col.g, col.b, 0.18))
			card.draw_circle(top.get_center(), 60, Color(col.r, col.g, col.b, 0.18))
			var bob := sin(ui.fx_t * 2.0 + float(b.price) * 0.001) * 4.0
			draw_box(card, top.get_center() + Vector2(0, 14 + bob), 130.0, col, 0.0)
			card.draw_string(_f(), Vector2(0, 236), str(b.name), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 24, Color.WHITE)
			card.draw_string(_f(), Vector2(0, 262), "%d a %d moedas" % [int(b.cmin), int(b.cmax)], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(1, 1, 1, 0.65))
			card.draw_string(_f(), Vector2(0, 284), "ou item de até %d (%d%%)" % [int(b.imax), int(float(b.item) * 100.0)], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color(1, 1, 1, 0.65))
			if bool(b.free) and box_free():
				var fr := Rect2(r.size.x / 2.0 - 60, 14, 120, 30)
				card.draw_style_box(ui.sbox(Color("3ddc84"), 15), fr)
				card.draw_string(_f(), Vector2(fr.position.x, fr.position.y + 21), "GRÁTIS HOJE", HORIZONTAL_ALIGNMENT_CENTER, fr.size.x, 15, Color("06301c")))
		var bb: Button = ui.mk_btn("", 256, 58, b.col.darkened(0.1), 21)
		bb.position = Vector2(22, 318)
		bb.pressed.connect(func(): _box_open(b))
		card.add_child(bb)
		card.set_meta("btn", bb)
		card.set_meta("box", b)
		box_btns.append(card)
		row.add_child(card)
	var back: Button = ui.mk_btn("◀  VOLTAR", 300, 54, ui.GRAY, 22)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(func(): ui.show_screen("main"))
	v.add_child(back)
	add_tabs("caixas")


func caixas_refresh() -> void:
	refresh_tabs()
	for card in box_btns:
		var b: Dictionary = card.get_meta("box")
		var bb: Button = card.get_meta("btn")
		if bool(b.free) and box_free():
			bb.text = "ABRIR GRÁTIS"
			bb.disabled = false
		else:
			bb.text = "ABRIR  •  %d" % int(b.price)
			bb.disabled = int(game.save.coins) < int(b.price)
		card.queue_redraw()


# itens que podem sair (só os vendidos na loja, que a pessoa ainda não tem)
func _pool(lo: int, hi: int) -> Array:
	var out: Array = []
	for lst in [game.CUES, game.FELTS, game.RAILS, game.WFX, game.DECKS, game.ELITE]:
		for it in lst:
			var p := int(it.get("price", 0))
			if p < lo or p > hi or p <= 0:
				continue
			var skip := false
			for k in ["pass", "event", "season", "gift_only", "month_only", "promo"]:
				if it.has(k):
					skip = true
			if skip or game.save.owned.has(str(it.id)):
				continue
			out.append(it)
	return out


func _box_open(b: Dictionary) -> void:
	var free: bool = bool(b.free) and box_free()
	if not free and int(game.save.coins) < int(b.price):
		ui.say("Moedas insuficientes.")
		return
	if free:
		game.save["box_day"] = today()
	else:
		game.save.coins = int(game.save.coins) - int(b.price)
		game.eco(-int(b.price), 0, "caixa")
	# sorteio
	var reward := {}
	var big := ""
	var pool := _pool(int(b.imin), int(b.imax))
	if randf() < float(b.item) and not pool.is_empty():
		var it: Dictionary = pool[randi() % pool.size()]
		game.save.owned.append(str(it.id))
		reward = {"item": str(it.id)}
		big = str(it.name).to_upper()
	else:
		var span := int(b.cmax) - int(b.cmin)
		# mais chance de valores baixos, raros os altos
		var v := int(b.cmin) + int(float(span) * pow(randf(), 2.2))
		v = int(round(v / 50.0)) * 50
		game.save.coins = int(game.save.coins) + v
		game.eco(v, 0, "caixa")
		reward = {"coins": v}
		big = "+%d MOEDAS" % v
	game.mission_event("box", 1)
	game.write_save()
	ui.refresh_top()
	caixas_refresh()
	_box_anim(b, func(): ui.show_reward(str(b.name).capitalize(), big, reward))


# abertura: a caixa treme, a tampa pula e sai um clarão; aí mostra o prêmio
func _box_anim(b: Dictionary, done: Callable) -> void:
	ui.close_modal()
	var ml := Control.new()
	ml.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ml.mouse_filter = Control.MOUSE_FILTER_STOP
	ui.root.add_child(ml)
	ui.modal_layer = ml
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0.01, 0.03, 0.8)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ml.add_child(dimr)
	var c := Control.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ml.add_child(c)
	var st := {"t": 0.0}
	var col: Color = b.col
	c.draw.connect(func():
		var t: float = st.t
		var ctr := c.size / 2.0 + Vector2(0, 30)
		var shake := 0.0 if t > 0.9 else sin(t * 60.0) * 6.0 * minf(1.0, t * 2.0)
		var lid := clampf((t - 0.9) / 0.25, 0.0, 1.0)
		if t > 0.85:
			var fl := clampf((t - 0.85) / 0.4, 0.0, 1.0)
			for k in 14:
				var a := float(k) / 14.0 * TAU + t
				c.draw_colored_polygon(PackedVector2Array([ctr + Vector2(0, -40), ctr + Vector2(0, -40) + Vector2.from_angle(a - 0.09) * 520.0 * fl, ctr + Vector2(0, -40) + Vector2.from_angle(a + 0.09) * 520.0 * fl]), Color(1, 0.85, 0.4, 0.10 * fl))
			c.draw_circle(ctr + Vector2(0, -40), 160.0 * fl, Color(1, 0.95, 0.7, 0.35 * (1.0 - fl)))
		draw_box(c, ctr + Vector2(shake, 0), 220.0, col, lid))
	game.play("whoosh", 0.6)
	var tw: Tween = ui.create_tween()
	tw.tween_method(func(x: float):
		st.t = x
		c.queue_redraw()
		, 0.0, 1.35, 1.35)
	tw.tween_callback(func():
		game.play("gift", 0.9)
		done.call())
