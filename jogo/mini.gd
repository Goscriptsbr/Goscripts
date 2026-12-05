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

const CW := 9   # colunas de "prata" por quadradinho da raspadinha
const CH := 6

var raspa_card: Control
var raspa_btn: Button
var raspa_info: Label
var raspa_syms: Array = []        # 9 símbolos (índices em RASPA_SYMS)
var raspa_win := -1               # índice do símbolo premiado (-1 = não ganhou)
var raspa_cover := PackedByteArray()  # 1 = ainda tem prata
var raspa_open: Array = []        # quadradinho já revelado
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
		for i in raspa_cover.size():
			raspa_cover[i] = 0
		for k in 9:
			raspa_open[k] = true
		_raspa_check()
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
	raspa_cover = PackedByteArray()
	raspa_cover.resize(9 * CW * CH)
	raspa_cover.fill(1)
	raspa_open = []
	for k in 9:
		raspa_open.append(false)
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


func _cell_rect(k: int) -> Rect2:
	var gx := 40.0
	var gy := 96.0
	var cw := 160.0
	var ch := 92.0
	var gap := 0.0
	return Rect2(gx + (k % 3) * (cw + gap), gy + (k / 3) * (ch + gap + 8.0), cw - 8.0, ch)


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
	if p.x < 0:
		return
	var a := raspa_last if raspa_last.x >= 0 else p
	var changed := false
	var n := maxi(1, int(a.distance_to(p) / 8.0))
	for s in n + 1:
		if _scratch_at(a.lerp(p, float(s) / float(n))):
			changed = true
	raspa_last = p
	if changed:
		if Engine.get_process_frames() % 3 == 0:
			game.play("tick", 0.15)
		_raspa_check()
		raspa_card.queue_redraw()


func _scratch_at(p: Vector2) -> bool:
	var hit := false
	var rad := 20.0
	for k in 9:
		if raspa_open[k]:
			continue
		var r := _cell_rect(k)
		if not r.grow(rad).has_point(p):
			continue
		var tw := r.size.x / CW
		var th := r.size.y / CH
		for j in CH:
			for i in CW:
				var idx := k * CW * CH + j * CW + i
				if raspa_cover[idx] == 0:
					continue
				var tc := r.position + Vector2((i + 0.5) * tw, (j + 0.5) * th)
				if tc.distance_to(p) < rad:
					raspa_cover[idx] = 0
					hit = true
	return hit


func _raspa_check() -> void:
	var all := true
	for k in 9:
		if not raspa_open[k]:
			var left := 0
			for t in CW * CH:
				left += raspa_cover[k * CW * CH + t]
			if left < CW * CH * 0.45:
				raspa_open[k] = true
				for t in CW * CH:
					raspa_cover[k * CW * CH + t] = 0
			else:
				all = false
	if all and raspa_active:
		raspa_active = false
		raspa_done_t = 0.0
		raspa_card.queue_redraw()
		if raspa_win >= 0:
			var sy: Array = RASPA_SYMS[raspa_win]
			var rw: Dictionary = {"grana": int(sy[1])} if sy[0] == "g" else {"coins": int(sy[1])}
			var txt: String = ("+%d GRANA" % int(sy[1])) if sy[0] == "g" else ("+%d MOEDAS" % int(sy[1]))
			ui.get_tree().create_timer(0.7).timeout.connect(func(): ui.show_reward("Raspadinha premiada!", txt, rw))
		else:
			game.play("lose", 0.5)
			ui.say("Não foi dessa vez! Tente outra raspadinha.", 2.5)
		raspa_refresh()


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
	# bilhete dourado
	var sh: StyleBoxFlat = ui.sbox(Color(0, 0, 0, 0), 26)
	sh.shadow_color = Color(1.0, 0.75, 0.2, 0.25)
	sh.shadow_size = 24
	c.draw_style_box(sh, r)
	c.draw_style_box(ui.sbox(Color("f4c542"), 26, Color("fff2b0"), 3, 0), r)
	c.draw_style_box(ui.sbox(Color("2a1606"), 20), r.grow(-10))
	for k in 24:
		var a := float(k) / 24.0 * TAU
		c.draw_circle(Vector2(r.size.x / 2.0, 52) + Vector2.from_angle(a) * Vector2(250, 28), 1.8, Color(1, 0.85, 0.4, 0.25))
	c.draw_string_outline(_f(), Vector2(0, 66), "SINUCOU  •  RASPE E GANHE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, 6, Color("2a1606"))
	c.draw_string(_f(), Vector2(0, 66), "SINUCOU  •  RASPE E GANHE", HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 28, Color("ffd35a"))
	var has := raspa_syms.size() == 9
	for k in 9:
		var cr := _cell_rect(k)
		var win := has and raspa_win >= 0 and int(raspa_syms[k]) == raspa_win and not raspa_active
		c.draw_style_box(ui.sbox(Color("fff6dc") if not win else Color("fff1a8"), 12, Color("ffd35a") if win else Color(0.6, 0.45, 0.2, 0.5), 3 if win else 1, 0), cr)
		if has:
			var sy: Array = RASPA_SYMS[int(raspa_syms[k])]
			_sym(c, sy, cr.get_center() + Vector2(0, -12), 1.0)
			var lab: String = ("%d GRANA" % int(sy[1])) if sy[0] == "g" else str(int(sy[1]))
			c.draw_string(_f(), Vector2(cr.position.x, cr.end.y - 10), lab, HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 18, Color("3a2402"))
		else:
			c.draw_string(_f(), Vector2(cr.position.x, cr.get_center().y + 10), "?", HORIZONTAL_ALIGNMENT_CENTER, cr.size.x, 34, Color(0.6, 0.45, 0.2, 0.35))
	game.tb_flush(c)
	# prata por cima (um único comando de desenho)
	if raspa_active:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		for k in 9:
			if raspa_open[k]:
				continue
			var cr := _cell_rect(k)
			var tw := cr.size.x / CW
			var th := cr.size.y / CH
			for j in CH:
				for i in CW:
					if raspa_cover[k * CW * CH + j * CW + i] == 0:
						continue
					var p0 := cr.position + Vector2(i * tw, j * th)
					var shade := 0.74 + 0.12 * sin(float(i + j) * 0.9 + float(k)) + 0.08 * float((i + j * 3) % 2)
					var col := Color(shade, shade + 0.02, shade + 0.06)
					var o := pts.size()
					pts.append_array([p0, p0 + Vector2(tw + 0.6, 0), p0 + Vector2(tw + 0.6, th + 0.6), p0 + Vector2(0, th + 0.6)])
					cols.append_array([col, col, col.darkened(0.08), col.darkened(0.08)])
					idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
		if not idx.is_empty():
			RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), idx, pts, cols)
	elif not has:
		c.draw_style_box(ui.sbox(Color(0, 0, 0, 0.55), 16), Rect2(120, 170, 320, 90))
		c.draw_string(_f(), Vector2(120, 210), "Compre ou pegue a grátis", HORIZONTAL_ALIGNMENT_CENTER, 320, 20, Color.WHITE)
		c.draw_string(_f(), Vector2(120, 238), "e raspe com o dedo", HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Color(1, 1, 1, 0.7))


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
