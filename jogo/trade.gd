extends Node
# NEGOCIAÇÃO entre amigos: cada um coloca itens (mesa, borda, taco, baralho, efeito) e moedas,
# os dois marcam PRONTO e depois CONFIRMAR. O servidor confere tudo (senha do aparelho, saldo,
# se cada um tem o que oferece e se a troca não é desigual demais: cada lado recebe pelo menos 25%
# do valor do que dá) e só aí troca. Quem dá um item pode comprar de novo na loja depois.

const MIN_PCT := 0.25
const DEFAULTS := {"felt": "verde", "rail": "rb_padrao", "cue": "classico", "deck": "classico", "wfx": "wf_confete"}

var game: Node
var ui
var layer: CanvasLayer
var root: Control
var st: Dictionary = {}      # último estado vindo do servidor
var tid := ""
var with_name := ""
var waiting := false
var my_items: Array = []
var my_coins := 0
var picker: Control
var _sent_has := false


func setup(g: Node) -> void:
	game = g
	ui = g.ui
	layer = CanvasLayer.new()
	layer.layer = 40
	add_child(layer)


# ---------------------------------------------------------------- itens
var _info_cache := {}


# procura o item uma vez só e guarda (a lista de troca chamava isso milhares de vezes e engasgava)
func info(id: String) -> Dictionary:
	if _info_cache.has(id):
		return _info_cache[id]
	var r := _info_find(id)
	_info_cache[id] = r
	return r


func _info_find(id: String) -> Dictionary:
	for f in game.FELTS:
		if str(f.id) == id:
			return {"cat": "MESA", "k": "felt", "d": f}
	for r in game.RAILS:
		if str(r.id) == id:
			return {"cat": "BORDA", "k": "rail", "d": r}
	for c in game.CUES + game.MONTHLY:
		if str(c.id) == id:
			return {"cat": "TACO", "k": "cue", "d": c}
	for c in game.ELITE:
		if str(c.id) == id:
			return {"cat": "TACO ELITE", "k": "cue", "d": c}
	for d in game.DECKS:
		if str(d.id) == id:
			return {"cat": "BARALHO", "k": "deck", "d": d}
	for w in game.WFX:
		if str(w.id) == id:
			return {"cat": "EFEITO", "k": "wfx", "d": w}
	return {}


func value(id: String) -> int:
	var i := info(id)
	if i.is_empty():
		return 0
	var d: Dictionary = i.d
	var v := int(d.get("price", 0))
	if v == 0 and d.has("pass"):
		v = int(d.pass) * 100
	return v


func offer_value(items: Array, coins: int) -> int:
	var t := coins
	for it in items:
		t += value(str(it))
	return t


func tradable() -> Array:
	var out: Array = []
	var val := {}
	for id in game.save.owned:
		var s := str(id)
		if val.has(s):
			continue
		var v := value(s)
		if v > 0:
			val[s] = v
			out.append(s)
	out.sort_custom(func(a, b): return int(val[a]) > int(val[b]))
	return out


func rare_col(id: String) -> Color:
	var i := info(id)
	if i.is_empty():
		return Color.WHITE
	if (i.d as Dictionary).has("rare"):
		return ui.rare_color(str(i.d.rare))
	var v := value(id)
	if v >= 10000:
		return Color("ffd34a")
	if v >= 3000:
		return Color("c77dff")
	if v >= 1000:
		return Color("5aa9ff")
	return Color("cfd8e3")


func fmt(n: int) -> String:
	var s := str(absi(n))
	var o := ""
	while s.length() > 3:
		o = "." + s.substr(s.length() - 3) + o
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + o


# ---------------------------------------------------------------- iniciar
func start_with(code: String, nm: String) -> void:
	if not game.net.server_ok:
		ui.say("Sem conexão com o servidor.")
		return
	if tradable().is_empty() and int(game.save.coins) <= 0:
		ui.say("Você ainda não tem itens para negociar.")
		return
	with_name = nm
	waiting = true
	tid = ""
	game.net.world_send({"t": "trade_req", "to": code.to_upper()})
	_build()


# ---------------------------------------------------------------- conversa (texto e voz)
var _chat_log: Label
var _chat_edit: LineEdit
var _chat_lines: Array = []
var _mic_btn: Button


func _chat_row() -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", ui.sbox(Color(0.03, 0.06, 0.1, 0.92), 16, Color(1, 1, 1, 0.14), 2))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	pc.add_child(ui.margin(hb, 6))
	_chat_log = ui.mk_lbl("", 15, Color(1, 1, 1, 0.85), 2)
	_chat_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_chat_log.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_chat_log.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chat_log.custom_minimum_size = Vector2(300, 44)
	_chat_log.clip_text = true
	hb.add_child(_chat_log)
	_chat_edit = LineEdit.new()
	_chat_edit.custom_minimum_size = Vector2(300, 46)
	_chat_edit.max_length = 80
	_chat_edit.placeholder_text = "Escreva para %s..." % with_name
	_chat_edit.add_theme_font_size_override("font_size", 18)
	_chat_edit.add_theme_stylebox_override("normal", ui.sbox(Color(0.08, 0.11, 0.17), 12, Color(1, 1, 1, 0.25), 2))
	_chat_edit.add_theme_stylebox_override("focus", ui.sbox(Color(0.1, 0.14, 0.2), 12, Color.WHITE, 2))
	_chat_edit.text_submitted.connect(func(_t: String): _chat_send())
	hb.add_child(_chat_edit)
	var sb: Button = ui.mk_btn("ENVIAR", 110, 46, Color("2f7fd6"), 17)
	sb.pressed.connect(_chat_send)
	hb.add_child(sb)
	_mic_btn = ui.mk_btn("🎤 SEGURE P/ FALAR", 200, 46, Color("1b8f4c"), 15)
	_mic_btn.button_down.connect(func():
		if game.chat != null and game.chat.trade_talk_start():
			_mic_btn.text = "🔴 FALANDO..."
		elif game.chat != null:
			_chat_add("", "Permita o microfone e segure de novo."))
	_mic_btn.button_up.connect(func():
		if game.chat != null:
			game.chat.trade_talk_stop()
		_mic_btn.text = "🎤 SEGURE P/ FALAR")
	hb.add_child(_mic_btn)
	_chat_paint()
	return pc


func _chat_send() -> void:
	if _chat_edit == null:
		return
	var t := _chat_edit.text.strip_edges()
	if t == "":
		return
	_chat_edit.text = ""
	if game.safety != null:
		t = game.safety.clean(t)
	game.net.world_send({"t": "trade_chat", "id": tid, "txt": t})
	_chat_add("Você", t)


func _chat_add(who: String, txt: String) -> void:
	_chat_lines.append(("%s: %s" % [who, txt]) if who != "" else txt)
	while _chat_lines.size() > 2:
		_chat_lines.pop_front()
	_chat_paint()


func _chat_paint() -> void:
	if _chat_log == null or not is_instance_valid(_chat_log):
		return
	_chat_log.text = "\n".join(_chat_lines) if not _chat_lines.is_empty() else "💬 Converse aqui (texto ou voz)"


func send_voice(data: PackedByteArray) -> void:
	if tid != "" and not data.is_empty():
		game.net.world_send({"t": "trade_voice", "id": tid, "d": Marshalls.raw_to_base64(data)})


func on_msg(m: Dictionary) -> void:
	match str(m.t):
		"trade_chat":
			_chat_add(str(m.get("from", with_name)), str(m.get("txt", "")))
			game.play("click", 0.5)
			return
		"trade_voice":
			if game.chat != null:
				game.chat.got_trade_voice(Marshalls.base64_to_raw(str(m.get("d", ""))))
			return
		"trade_invite":
			var id := str(m.id)
			var nm := str(m.get("name", "?"))
			ui.confirm("NEGOCIAÇÃO", "%s quer negociar com você!\nTrocar itens e moedas." % nm, "ABRIR", func():
				with_name = nm
				game.net.world_send({"t": "trade_resp", "id": id, "ok": true}), "RECUSAR", func():
				game.net.world_send({"t": "trade_resp", "id": id, "ok": false}))
		"trade_wait":
			tid = str(m.id)
			with_name = str(m.get("name", with_name))
			waiting = true
			_build()
		"trade":
			var first := tid != str(m.id) or waiting or root == null
			tid = str(m.id)
			st = m
			waiting = false
			with_name = str(m.get("withName", with_name))
			var mine: Dictionary = m.get("mine", {})
			my_items = (mine.get("items", []) as Array).duplicate()
			my_coins = int(mine.get("coins", 0))
			if first:
				ui.close_modal()
				_sent_has = false
				_build()
			else:
				_refresh()
			if not _sent_has:
				_sent_has = true
				game.net.world_send({"t": "trade_has", "id": tid, "owned": game.save.owned, "dup": true})
		"trade_end":
			var why := str(m.get("why", ""))
			close()
			if why != "":
				ui.confirm("NEGOCIAÇÃO", why, "OK", func(): pass, "", Callable())
		"trade_done":
			_done(m)


func _done(m: Dictionary) -> void:
	var give: Array = m.get("give", [])
	var got: Array = m.get("get", [])
	# dar: tira 1 cópia (se tinha repetido, continua com o item); receber: se já tinha, vira repetido
	for it in give:
		game.remove_item(str(it))
	for it in got:
		game.add_item(str(it))
	var owned: Array = game.save.owned
	if not owned.has("verde"):
		owned.append("verde")
	if not owned.has("classico"):
		owned.append("classico")
	game.eco_result(m)
	game.write_save()
	game.apply_felt()
	game.net.send_hello()
	game.net.send_csave()
	ui.refresh_top()
	var gc := int(st.get("theirs", {}).get("coins", 0))
	await _transfer_anim(give, got, my_coins, gc)
	close()
	var names: Array = []
	for it in got:
		names.append(str(info(str(it)).get("d", {}).get("name", it)))
	if gc > 0:
		names.append("%s moedas" % fmt(gc))
	var msg := "Você recebeu: " + (", ".join(names) if not names.is_empty() else "nada") + "\nOs itens novos já estão no seu inventário."
	ui.confirm("TROCA FEITA! ✓", msg, "LEGAL!", func(): pass, "", Callable())


# ---------------------------------------------------------------- transição: enviando itens
var _exec_ov: Control
var _exec_lbl: Label
var _exec_sub: Label
var _exec_t0 := 0


func _show_exec() -> void:
	if not is_open() or (_exec_ov != null and is_instance_valid(_exec_ov)):
		return
	_exec_t0 = Time.get_ticks_msec()
	_exec_ov = Control.new()
	_exec_ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_exec_ov.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(_exec_ov)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.0)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_exec_ov.add_child(dimr)
	dimr.create_tween().tween_property(dimr, "color:a", 0.72, 0.3)
	var spin := Control.new()
	spin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	spin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exec_ov.add_child(spin)
	spin.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0
		var c := Vector2(spin.size.x / 2, spin.size.y * 0.36)
		spin.draw_circle(c, 62 + 4 * sin(t * 3), Color(1, 0.8, 0.2, 0.1))
		spin.draw_circle(c, 52, Color("2a1c04"))
		spin.draw_arc(c, 52, 0, TAU, 48, Color(1, 0.83, 0.3, 0.35), 3.0)
		for k in 2:
			var a0 := t * 3.2 + k * PI
			spin.draw_arc(c, 38, a0, a0 + 2.0, 20, Color("ffe08a"), 6.0)
			var tip := c + Vector2.from_angle(a0 + 2.0) * 38
			var nrm := Vector2.from_angle(a0 + 2.0)
			var dir := Vector2.from_angle(a0 + 2.0 + PI / 2)
			spin.draw_colored_polygon(PackedVector2Array([tip + dir * 11, tip + nrm * 9, tip - nrm * 9]), Color("ffe08a")))
	_cards.append(spin)
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_exec_ov.add_child(vb)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(0, 150)
	vb.add_child(sp)
	_exec_lbl = ui.mk_lbl("ENVIANDO ITENS...", 38, Color("ffd34a"), 8)
	vb.add_child(_exec_lbl)
	_exec_sub = ui.mk_lbl("Os dois confirmaram. Conferindo as duas contas com segurança.", 19, Color(1, 1, 1, 0.75), 3)
	vb.add_child(_exec_sub)


func _fly_card(id: String, coins: int, from: Vector2, to: Vector2, delay: float) -> void:
	var box: Control
	if id != "":
		box = preview(id, 130, 96)
	else:
		box = Control.new()
		box.custom_minimum_size = Vector2(130, 96)
		box.size = Vector2(130, 96)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cv := Control.new()
		cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(cv)
		cv.draw.connect(func():
			var f: Font = ThemeDB.fallback_font
			cv.draw_style_box(ui.sbox(Color(0.16, 0.12, 0.02, 0.95), 12, Color("ffd34a"), 2), Rect2(Vector2.ZERO, Vector2(130, 96)))
			for k in 3:
				var c := Vector2(48 + k * 14, 44 - k * 6)
				cv.draw_circle(c, 18, Color("b8860b"))
				cv.draw_circle(c, 15, Color("ffd34a"))
			cv.draw_string(f, Vector2(0, 86), fmt(coins), HORIZONTAL_ALIGNMENT_CENTER, 130, 18, Color.WHITE))
	box.position = from - box.size / 2
	box.pivot_offset = box.size / 2
	box.modulate.a = 0.0
	_exec_ov.add_child(box)
	var tw := box.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(box, "modulate:a", 1.0, 0.2)
	var mid := (from + to) / 2 + Vector2(0, -90 if to.x > from.x else 70)
	tw.tween_method(func(k: float):
		var a := from.lerp(mid, k)
		var b := mid.lerp(to, k)
		box.position = a.lerp(b, k) - box.size / 2
		box.scale = Vector2.ONE * (1.0 + 0.25 * sin(k * PI))
		box.rotation = 0.25 * sin(k * TAU), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(box, "scale", Vector2.ONE * 1.15, 0.12)
	tw.tween_property(box, "scale", Vector2.ONE, 0.12)


func _transfer_anim(give: Array, got: Array, gave_coins: int, got_coins: int) -> void:
	if not is_open():
		return
	_show_exec()
	# deixa o "enviando" na tela pelo menos um pouquinho
	var el := (Time.get_ticks_msec() - _exec_t0) / 1000.0
	if el < 1.2:
		await get_tree().create_timer(1.2 - el).timeout
	if not is_open():
		return
	var sz := root.size
	var lx := sz.x * 0.22
	var rx := sz.x * 0.78
	var mine: Array = give.duplicate()
	if gave_coins > 0:
		mine.append("$")
	var theirs: Array = got.duplicate()
	if got_coins > 0:
		theirs.append("$")
	# cada lado numa fileira (os seus em cima, os dele embaixo), espaçados
	var i := 0
	for it in mine:
		var off := (i % 4 - (mini(mine.size(), 4) - 1) / 2.0) * 145.0
		var y := sz.y * 0.56 + int(i / 4) * 30.0
		_fly_card("" if str(it) == "$" else str(it), gave_coins, Vector2(lx + off, y), Vector2(rx + off, y), i * 0.12)
		i += 1
	var j := 0
	for it in theirs:
		var off2 := (j % 4 - (mini(theirs.size(), 4) - 1) / 2.0) * 145.0
		var y2 := sz.y * 0.80 + int(j / 4) * 30.0
		_fly_card("" if str(it) == "$" else str(it), got_coins, Vector2(rx + off2, y2), Vector2(lx + off2, y2), 0.06 + j * 0.12)
		j += 1
	await get_tree().create_timer(1.5 + 0.12 * maxi(i, j)).timeout
	if not is_open():
		return
	_exec_lbl.text = "TROCA CONCLUÍDA! ✓"
	_exec_lbl.add_theme_color_override("font_color", Color("3ddc84"))
	_exec_sub.text = "Os itens já estão no inventário de vocês dois."
	_exec_lbl.pivot_offset = _exec_lbl.size / 2
	var tw := _exec_lbl.create_tween()
	tw.tween_property(_exec_lbl, "scale", Vector2.ONE * 1.25, 0.15)
	tw.tween_property(_exec_lbl, "scale", Vector2.ONE, 0.2)
	game.play_victory()
	await get_tree().create_timer(1.6).timeout


func close() -> void:
	if game != null and game.chat != null:
		game.chat.trade_talk_stop()
	_chat_lines.clear()
	_exec_ov = null
	if root != null and is_instance_valid(root):
		root.queue_free()
	root = null
	picker = null
	tid = ""
	st = {}
	waiting = false


func is_open() -> bool:
	return root != null and is_instance_valid(root)


func _cancel() -> void:
	if tid != "":
		game.net.world_send({"t": "trade_cancel", "id": tid})
	close()


# ---------------------------------------------------------------- tela
const AV = preload("res://avatars.gd")
var _my_list: HFlowContainer
var _their_list: HFlowContainer
var _my_scroll: ScrollContainer
var _their_scroll: ScrollContainer
var _top: Control
var _bal: Control
var _frame := 0
var _pick_tok := 0
var _lp: Control
var _rp: Control
var _coin_edit: LineEdit
var _fair_lbl: Label
var _ready_btn: Button
var _conf_btn: Button
var _add_btn: Button
var _coin_btns: Array = []
var _anim: Control
var _cards: Array = []
var _scroll_end := false
var _sig := ""
var _pick_cat := ""
var _pick_row: HBoxContainer
var _pick_scroll: ScrollContainer
var _pick_tabs: Array = []


func _build() -> void:
	if is_open():
		root.queue_free()
	picker = null
	_sig = ""
	_cards.clear()
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(root)
	var bg := Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	_anim = bg
	bg.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0
		var sz := bg.size
		bg.draw_rect(Rect2(Vector2.ZERO, sz), Color(0.012, 0.025, 0.05, 0.97))
		bg.draw_circle(Vector2(sz.x * 0.25, sz.y * 0.55), sz.y * 0.75, Color(0.1, 0.8, 0.45, 0.035))
		bg.draw_circle(Vector2(sz.x * 0.75, sz.y * 0.55), sz.y * 0.75, Color(0.2, 0.5, 1.0, 0.035))
		for k in 22:
			var x := fposmod(k * 97.0 + t * 14.0 * (1 + k % 3), sz.x)
			var y := fposmod(k * 53.0 - t * 10.0 * (1 + k % 2), sz.y)
			bg.draw_circle(Vector2(x, y), 1.2 + k % 3, Color(1, 0.85, 0.3, 0.07 + 0.05 * sin(t * 2 + k))))
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right"]:
		mc.add_theme_constant_override("margin_" + k, 26)
	mc.add_theme_constant_override("margin_top", 10)
	mc.add_theme_constant_override("margin_bottom", 12)
	root.add_child(mc)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	mc.add_child(vb)
	# cabeçalho: você  ⇄  ele
	_top = Control.new()
	_top.custom_minimum_size = Vector2(0, 92)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_top)
	_top.draw.connect(_draw_top)
	if waiting:
		var sp := Control.new()
		sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(sp)
		vb.add_child(ui.mk_lbl("Esperando %s aceitar a negociação..." % with_name, 28, Color.WHITE, 5))
		vb.add_child(ui.mk_lbl("Ele recebe um aviso na tela para ABRIR ou RECUSAR.", 18, Color(1, 1, 1, 0.6), 3))
		var sp2 := Control.new()
		sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.add_child(sp2)
		var cb: Button = ui.mk_btn("CANCELAR", 260, 64, ui.GRAY, 22)
		cb.pressed.connect(_cancel)
		vb.add_child(cb)
		return
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(cols)
	# --- você
	var lp := _col_panel(Color("3ddc84"), "VOCÊ DÁ")
	_lp = lp
	cols.add_child(lp)
	var lv: VBoxContainer = lp.get_child(0).get_child(0)
	_my_scroll = _mk_scroll()
	lv.add_child(_my_scroll)
	_my_list = _my_scroll.get_child(0)
	var crow := HBoxContainer.new()
	crow.alignment = BoxContainer.ALIGNMENT_CENTER
	crow.add_theme_constant_override("separation", 5)
	lv.add_child(crow)
	_coin_btns.clear()
	for dv in [-1000, -100]:
		crow.add_child(_coin_btn(dv))
	# campo para digitar o valor (abre o teclado de números)
	_coin_edit = LineEdit.new()
	_coin_edit.custom_minimum_size = Vector2(150, 46)
	_coin_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coin_edit.max_length = 9
	_coin_edit.placeholder_text = "digite"
	_coin_edit.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	_coin_edit.select_all_on_focus = true
	_coin_edit.add_theme_font_size_override("font_size", 22)
	_coin_edit.add_theme_color_override("font_color", Color("ffd34a"))
	_coin_edit.add_theme_color_override("font_placeholder_color", Color(1, 0.85, 0.3, 0.4))
	_coin_edit.add_theme_stylebox_override("normal", ui.sbox(Color(0.14, 0.1, 0.02, 0.95), 14, Color("ffd34a"), 2))
	_coin_edit.add_theme_stylebox_override("focus", ui.sbox(Color(0.2, 0.15, 0.03, 0.98), 14, Color.WHITE, 3))
	_coin_edit.text_submitted.connect(func(_t: String): _coin_typed())
	_coin_edit.focus_exited.connect(_coin_typed)
	crow.add_child(_coin_edit)
	for dv in [100, 1000, 10000]:
		crow.add_child(_coin_btn(dv))
	_add_btn = ui.mk_btn("+  COLOCAR ITEM", 320, 52, Color("2f7fd6"), 21)
	_add_btn.pressed.connect(_open_picker)
	lv.add_child(_add_btn)
	# --- ele
	var rp := _col_panel(Color("5aa9ff"), "%s DÁ  (VOCÊ RECEBE)" % with_name.to_upper())
	_rp = rp
	cols.add_child(rp)
	var rv: VBoxContainer = rp.get_child(0).get_child(0)
	_their_scroll = _mk_scroll()
	rv.add_child(_their_scroll)
	_their_list = _their_scroll.get_child(0)
	var hint: Label = ui.mk_lbl("O que %s colocar aparece aqui na hora.\nToque num item seu para tirar da troca." % with_name, 15, Color(1, 1, 1, 0.45), 2)
	hint.custom_minimum_size = Vector2(0, 44)
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rv.add_child(hint)
	# --- balança (justa / desigual)
	_bal = Control.new()
	_bal.custom_minimum_size = Vector2(0, 48)
	_bal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(_bal)
	_bal.draw.connect(_draw_bal)
	_fair_lbl = ui.mk_lbl("", 17, Color.WHITE, 3)
	vb.add_child(_fair_lbl)
	vb.add_child(_chat_row())
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 16)
	vb.add_child(brow)
	var cb2: Button = ui.mk_btn("CANCELAR", 220, 62, ui.GRAY, 20)
	cb2.pressed.connect(func(): _ask("CANCELAR?", "Sair da negociação?", "SAIR", _cancel))
	brow.add_child(cb2)
	_ready_btn = ui.mk_btn("✓  PRONTO", 250, 62, Color("1b8f4c"), 22)
	_ready_btn.pressed.connect(func():
		game.net.world_send({"t": "trade_ready", "id": tid, "v": not bool(st.get("ready", false))}))
	brow.add_child(_ready_btn)
	_conf_btn = ui.mk_btn("⇄  CONFIRMAR TROCA", 320, 62, Color("d68a10"), 22)
	_conf_btn.pressed.connect(_confirm)
	brow.add_child(_conf_btn)
	_refresh()


func _mk_scroll() -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var fl := HFlowContainer.new()
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.add_theme_constant_override("h_separation", 8)
	fl.add_theme_constant_override("v_separation", 8)
	sc.add_child(fl)
	return sc


func _status(rdy: bool, conf: bool) -> Array:
	if conf:
		return ["✓ CONFIRMOU", Color("ffd34a")]
	if rdy:
		return ["✓ PRONTO", Color("3ddc84")]
	return ["montando a oferta...", Color(1, 1, 1, 0.5)]


func _draw_top() -> void:
	var c := _top
	var f: Font = ThemeDB.fallback_font
	var t := Time.get_ticks_msec() / 1000.0
	var w := c.size.x
	var cx := w / 2.0
	c.draw_style_box(ui.sbox(Color(0.03, 0.07, 0.11, 0.9), 22, Color(1, 0.83, 0.3, 0.35), 2), Rect2(0, 4, w, 84))
	var me := [str(game.save.get("av", "b8")), str(game.save.get("frame", "simples"))]
	AV.draw(c, Vector2(52, 46), 32, me[0], me[1], t)
	c.draw_string(f, Vector2(96, 40), "VOCÊ", HORIZONTAL_ALIGNMENT_LEFT, 300, 24, Color("3ddc84"))
	var s1: Array = _status(bool(st.get("ready", false)), bool(st.get("conf", false))) if not waiting else ["", Color.WHITE]
	c.draw_string(f, Vector2(96, 66), str(s1[0]), HORIZONTAL_ALIGNMENT_LEFT, 300, 16, s1[1])
	AV.draw(c, Vector2(w - 52, 46), 32, str(st.get("withAv", "b8")), str(st.get("withFr", "simples")), t)
	c.draw_string(f, Vector2(w - 396, 40), with_name.to_upper(), HORIZONTAL_ALIGNMENT_RIGHT, 300, 24, Color("8fd0ff"))
	var s2: Array = _status(bool(st.get("theirReady", false)), bool(st.get("theirConf", false))) if not waiting else ["esperando aceitar...", Color(1, 1, 1, 0.5)]
	c.draw_string(f, Vector2(w - 396, 66), str(s2[0]), HORIZONTAL_ALIGNMENT_RIGHT, 300, 16, s2[1])
	# medalhão do meio com as setas girando
	var mc := Vector2(cx, 46)
	c.draw_circle(mc, 40, Color(1, 0.8, 0.2, 0.12 + 0.05 * sin(t * 3)))
	c.draw_circle(mc, 33, Color("2a1c04"))
	c.draw_arc(mc, 33, 0, TAU, 40, Color("ffd34a"), 3.0)
	for k in 2:
		var a0 := t * 1.6 + k * PI
		c.draw_arc(mc, 24, a0, a0 + 2.2, 18, Color("ffe08a"), 4.0)
		var tip := mc + Vector2.from_angle(a0 + 2.2) * 24
		var dir := Vector2.from_angle(a0 + 2.2 + PI / 2)
		var nrm := Vector2.from_angle(a0 + 2.2)
		c.draw_colored_polygon(PackedVector2Array([tip + dir * 8, tip + nrm * 7, tip - nrm * 7]), Color("ffe08a"))
	c.draw_string(f, Vector2(cx - 250, 54), "NEGOCIAÇÃO", HORIZONTAL_ALIGNMENT_RIGHT, 190, 22, Color("f4c542"))
	c.draw_string(f, Vector2(cx + 56, 54), "TROCA SEGURA", HORIZONTAL_ALIGNMENT_LEFT, 200, 15, Color(1, 0.85, 0.4, 0.75))


func _vals() -> Array:
	var th: Dictionary = st.get("theirs", {})
	return [offer_value(my_items, my_coins), offer_value(th.get("items", []), int(th.get("coins", 0)))]


func _draw_bal() -> void:
	var c := _bal
	var f: Font = ThemeDB.fallback_font
	var v := _vals()
	var mv: int = v[0]
	var tv: int = v[1]
	var w := c.size.x
	var ok := fair_msg(mv, tv) == ""
	var tot := float(mv + tv)
	var fr := 0.5 if tot <= 0 else float(mv) / tot
	var bx := 250.0
	var bw := w - bx * 2
	var cy := 18.0
	# lados: o que você dá (verde) e o que recebe (azul), com moeda
	for side in [0, 1]:
		var col: Color = Color("3ddc84") if side == 0 else Color("8fd0ff")
		var txt: String = ("VOCÊ DÁ" if side == 0 else "VOCÊ RECEBE")
		var n: int = mv if side == 0 else tv
		var r := Rect2(0 if side == 0 else w - bx + 12, 2, bx - 12, 32)
		c.draw_style_box(ui.sbox(Color(col.r, col.g, col.b, 0.12), 16, Color(col.r, col.g, col.b, 0.5), 1), r)
		c.draw_string(f, r.position + Vector2(12, 22), txt, HORIZONTAL_ALIGNMENT_LEFT, 120, 14, col)
		ui.draw_coin(c, Vector2(r.end.x - 16 - f.get_string_size(fmt(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x - 14, cy), 9)
		c.draw_string(f, Vector2(r.position.x, r.position.y + 23), fmt(n), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 12, 18, Color.WHITE)
	# trilho: vermelho nas pontas (desigual), verde no meio (justo)
	var tr := Rect2(bx, cy - 6, bw, 12)
	c.draw_style_box(ui.sbox(Color(0.5, 0.15, 0.12, 0.45), 6), tr)
	c.draw_style_box(ui.sbox(Color(0.2, 0.75, 0.4, 0.45), 6), Rect2(bx + bw * 0.2, cy - 6, bw * 0.6, 12))
	c.draw_line(Vector2(bx + bw * 0.5, cy - 9), Vector2(bx + bw * 0.5, cy + 9), Color(1, 1, 1, 0.35), 2.0)
	var mx := bx + bw * fr
	var kc := Color("3ddc84") if ok else Color("ff6a4a")
	c.draw_circle(Vector2(mx, cy), 15, Color(kc.r, kc.g, kc.b, 0.25))
	c.draw_circle(Vector2(mx, cy), 11, kc)
	c.draw_circle(Vector2(mx, cy), 5, Color.WHITE)
	# veredito no meio
	var vt := "TROCA JUSTA" if ok else "TROCA DESIGUAL"
	if mv + tv == 0:
		vt = "COLOQUEM ITENS OU MOEDAS"
	elif ok and tv > mv:
		vt = "JUSTA  •  você ganha +" + fmt(tv - mv)
	elif ok and mv > tv:
		vt = "JUSTA  •  você dá +" + fmt(mv - tv) + " a mais"
	var vw2 := f.get_string_size(vt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 24
	var vr := Rect2(bx + bw / 2.0 - vw2 / 2.0, cy + 10, vw2, 20)
	c.draw_style_box(ui.sbox(Color(0.03, 0.05, 0.09, 0.95), 10, Color(kc.r, kc.g, kc.b, 0.7), 1), vr)
	c.draw_string(f, vr.position + Vector2(0, 15), vt, HORIZONTAL_ALIGNMENT_CENTER, vw2, 13, kc.lightened(0.25))


func _process(_d: float) -> void:
	if is_open():
		ui.fx_t += _d
		if _anim != null and is_instance_valid(_anim):
			_anim.queue_redraw()
		if _top != null and is_instance_valid(_top):
			_top.queue_redraw()
		_frame += 1
		if _frame % 2 == 0:  # 30 quadros por segundo e só o que está na tela
			var keep: Array = []
			for c in _cards:
				if is_instance_valid(c):
					if ui.on_screen(c):
						(c as Control).queue_redraw()
					keep.append(c)
			_cards = keep


func _col_panel(col: Color, title: String = "") -> PanelContainer:
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", ui.sbox(Color(0.025, 0.05, 0.085, 0.96), 22, Color(col.r, col.g, col.b, 0.55), 3, 12))
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	p.add_child(ui.margin(v, 12))
	if title != "":
		# faixa de título com o valor total do lado (o valor de cada item é o preço dele na loja)
		var hd := PanelContainer.new()
		hd.add_theme_stylebox_override("panel", ui.sbox(Color(col.r, col.g, col.b, 0.14), 14, Color(col.r, col.g, col.b, 0.35), 1, 0))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hd.add_child(ui.margin(hb, 6))
		var tl: Label = ui.mk_lbl(title, 18, col.lightened(0.2), 3)
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hb.add_child(tl)
		hb.add_child(ui.mk_lbl("valor total", 13, Color(1, 1, 1, 0.55), 2))
		var pill := val_pill(0, 18)
		pill.name = "Pill"
		hb.add_child(pill)
		v.add_child(hd)
		p.set_meta("pill", pill)
	return p


# selo de valor: moeda + número (valor real = preço do item na loja)
func val_pill(n: int, fs: int = 15) -> PanelContainer:
	var pc := PanelContainer.new()
	pc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb: StyleBoxFlat = ui.sbox(Color(0.18, 0.13, 0.02, 0.95), 20, Color("ffd34a"), 1, 0)
	sb.content_margin_left = 6
	sb.content_margin_right = 10
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	pc.add_theme_stylebox_override("panel", sb)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 5)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(hb)
	var ic: Control = ui.coin_icon(fs + 4)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ic)
	var lb: Label = ui.mk_lbl(fmt(n), fs, Color("ffe08a"), 2)
	lb.name = "N"
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(lb)
	pc.set_meta("lbl", lb)
	return pc


func _set_pill(p: Control, n: int) -> void:
	if p != null and is_instance_valid(p) and p.has_meta("pill"):
		var pill: Control = p.get_meta("pill")
		(pill.get_meta("lbl") as Label).text = fmt(n)


func _coin_btn(dv: int) -> Button:
	var b: Button = ui.mk_btn(("+" if dv > 0 else "−") + (str(absi(dv) / 1000) + "k" if absi(dv) >= 1000 else str(absi(dv))), 70, 44, Color("8a6a10") if dv > 0 else Color("5a3a3a"), 17)
	b.pressed.connect(func():
		var nv := clampi(my_coins + dv, 0, int(game.save.coins))
		if dv > 0 and my_coins + dv > int(game.save.coins):
			ui.say("Você só tem %s moedas." % fmt(int(game.save.coins)))
		if nv != my_coins:
			my_coins = nv
			_scroll_end = true
			_send_offer())
	_coin_btns.append(b)
	return b


func _coin_typed() -> void:
	if _coin_edit == null or not is_instance_valid(_coin_edit):
		return
	var digits := ""
	for ch in _coin_edit.text:
		if ch >= "0" and ch <= "9":
			digits += ch
	var want := int(digits) if digits != "" else 0
	var nv := clampi(want, 0, int(game.save.coins))
	if want > int(game.save.coins):
		ui.say("Você só tem %s moedas." % fmt(int(game.save.coins)))
	_coin_edit.release_focus()
	_coin_edit.text = fmt(nv) if nv > 0 else ""
	if nv != my_coins:
		my_coins = nv
		_scroll_end = true
		_send_offer()


func _send_offer() -> void:
	game.net.world_send({"t": "trade_set", "id": tid, "items": my_items, "coins": my_coins})
	_refresh()


# toque sem arrastar (deixa a lista rolar com o dedo sem escolher item sem querer)
func _tap(c: Control, cb: Callable) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var mb := e as InputEventMouseButton
			if mb.pressed:
				c.set_meta("tp", mb.global_position)
				c.set_meta("tt", Time.get_ticks_msec())
			elif c.has_meta("tp"):
				var d: float = (mb.global_position - (c.get_meta("tp") as Vector2)).length()
				var dt: int = Time.get_ticks_msec() - int(c.get_meta("tt"))
				c.remove_meta("tp")
				if d < 16.0 and dt < 700:
					game.play("click", 0.6)
					cb.call())


# prévia igual à da loja (taco com o efeito, mesa com a borda e brilho, baralho, efeito de vitória)
func preview(id: String, w: float, h: float) -> Control:
	var i := info(id)
	var d: Dictionary = i.get("d", {})
	var rc := rare_col(id)
	var box := Control.new()
	box.custom_minimum_size = Vector2(w, h)
	box.size = Vector2(w, h)
	box.clip_contents = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var glow := Control.new()
	glow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(glow)
	glow.draw.connect(func():
		var t := Time.get_ticks_msec() / 1000.0
		glow.draw_style_box(ui.sbox(Color(0.01, 0.02, 0.05, 0.85), 12), Rect2(Vector2.ZERO, Vector2(w, h)))
		var pulse := 0.08 + 0.04 * sin(t * 2.4)
		glow.draw_circle(Vector2(w * 0.62, h * 0.4), h * 0.62, Color(rc.r, rc.g, rc.b, pulse))
		glow.draw_circle(Vector2(w * 0.62, h * 0.4), h * 0.36, Color(rc.r, rc.g, rc.b, pulse)))
	_cards.append(glow)
	var pv := Control.new()
	pv.size = Vector2(184, 150)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := minf(w / 184.0, h / 150.0)
	pv.scale = Vector2(k, k)
	pv.position = Vector2((w - 184 * k) / 2.0, (h - 150 * k) / 2.0)
	box.add_child(pv)
	var store: Array = []
	match str(i.get("k", "")):
		"cue":
			ui._cue_preview(pv, d, Vector2(84, 86), 148.0, -32.0, 22.0, 0.8, store)
		"deck":
			ui._deck_preview(pv, str(d.deck))
		"wfx":
			ui._wfx_preview(pv, str(d.wfx))
		"rail":
			ui._rail_preview(pv, d, game.felt_def())
		"felt":
			ui._rail_preview(pv, game.rail_for(str(d.get("rail", ""))), d)
	for ch in pv.get_children():
		if ch is Control:
			(ch as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			_cards.append(ch)
	if d.has("rare"):
		var rt: Label = ui.mk_lbl(str(d.rare), 13, ui.rare_color(str(d.rare)), 4)
		rt.position = Vector2(6, 2)
		box.add_child(rt)
	return box


func _item_card(id: String, mine: bool, w: float = 136.0, h: float = 168.0) -> Control:
	var rc := rare_col(id)
	var i := info(id)
	var d: Dictionary = i.get("d", {})
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(w, h)
	card.add_theme_stylebox_override("panel", ui.sbox(Color(0.05, 0.08, 0.14, 0.97), 14, Color(rc.r, rc.g, rc.b, 0.85), 2, 4))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(ui.margin(vb, 5))
	var cat: Label = ui.mk_lbl(str(i.get("cat", "")), 11 if w < 180 else 13, Color(rc.r, rc.g, rc.b, 0.95), 2)
	cat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(cat)
	var pw := w - 10
	var ph := h - 70 if w < 180 else 200.0
	vb.add_child(preview(id, pw, ph))
	var nm: Label = ui.mk_lbl(str(d.get("name", id)), 14 if w < 180 else 19, Color.WHITE, 3)
	nm.clip_text = true
	nm.custom_minimum_size = Vector2(pw, 0)
	nm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(nm)
	var vrow := CenterContainer.new()
	vrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vrow.add_child(val_pill(value(id), 13 if w < 180 else 16))
	vb.add_child(vrow)
	if w >= 180:
		if str(i.get("k", "")) == "cue":
			for sr in [["Mira", "aim"], ["Força", "pow"], ["Precisão", "prec"], ["Efeito", "spin"]]:
				var row: Control = ui._stat_row(str(sr[0]), float(d.get(sr[1], 0)))
				row.mouse_filter = Control.MOUSE_FILTER_IGNORE
				vb.add_child(row)
		else:
			var tg: Label = ui.mk_lbl(str(d.get("tag", "")), 15, Color(1, 1, 1, 0.65), 2)
			tg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			tg.custom_minimum_size = Vector2(pw, 0)
			tg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb.add_child(tg)
	if mine:
		var x := Control.new()
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		x.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		x.draw.connect(func():
			var p := Vector2(w - 14, 14)
			x.draw_circle(p, 11, Color("c94444"))
			x.draw_line(p + Vector2(-5, -5), p + Vector2(5, 5), Color.WHITE, 2.5)
			x.draw_line(p + Vector2(5, -5), p + Vector2(-5, 5), Color.WHITE, 2.5))
		card.add_child(x)
		_tap(card, func():
			my_items.erase(id)
			_send_offer())
	else:
		card.mouse_filter = Control.MOUSE_FILTER_PASS
	return card


func _coin_card(n: int) -> Control:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(136, 168)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", ui.sbox(Color(0.16, 0.12, 0.02, 0.97), 14, Color("ffd34a"), 2, 4))
	var cv := Control.new()
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(cv)
	cv.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		var t := Time.get_ticks_msec() / 1000.0
		cv.draw_circle(Vector2(68, 64), 52, Color(1, 0.8, 0.2, 0.1 + 0.05 * sin(t * 3)))
		for k in 3:
			var c := Vector2(48 + k * 18, 76 - k * 12 + sin(t * 2 + k) * 2)
			cv.draw_circle(c, 25, Color("b8860b"))
			cv.draw_circle(c, 21, Color("ffd34a"))
			cv.draw_arc(c, 16, PI * 1.1, PI * 1.7, 8, Color(1, 1, 1, 0.6), 2.0)
			cv.draw_string(f, c + Vector2(-7, 8), "$", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("8a5c0c"))
		cv.draw_string(f, Vector2(0, 136), fmt(n), HORIZONTAL_ALIGNMENT_CENTER, 136, 22, Color.WHITE)
		cv.draw_string(f, Vector2(0, 156), "MOEDAS", HORIZONTAL_ALIGNMENT_CENTER, 136, 12, Color("ffd34a")))
	_cards.append(cv)
	return p


# reaproveita os cartões que já estavam na lista (só cria os itens novos): trocar oferta não engasga
func _sync_list(list: Control, ids: Array, mine: bool) -> void:
	var old := {}
	for ch in list.get_children():
		if ch.has_meta("iid") and not ch.is_queued_for_deletion():
			old[str(ch.get_meta("iid"))] = ch
		else:
			list.remove_child(ch)
			ch.queue_free()
	var idx := 0
	for it in ids:
		var sid := str(it)
		var card: Control
		if old.has(sid):
			card = old[sid]
			old.erase(sid)
		else:
			card = _item_card(sid, mine)
			card.set_meta("iid", sid)
			list.add_child(card)
		list.move_child(card, idx)
		idx += 1
	for k in old.keys():
		list.remove_child(old[k])
		old[k].queue_free()


func _refresh() -> void:
	if not is_open() or waiting or _my_list == null or not is_instance_valid(_my_list):
		return
	if str(st.get("stage", "")) == "exec":
		_show_exec()
	var th: Dictionary = st.get("theirs", {})
	var t_items: Array = th.get("items", [])
	var t_coins := int(th.get("coins", 0))
	# só redesenha as listas quando mudam (assim a animação e a rolagem não pulam)
	var sig := JSON.stringify([my_items, my_coins, t_items, t_coins])
	if sig != _sig:
		var grew_t := t_items.size() + (1 if t_coins > 0 else 0) > _their_list.get_child_count() and _sig != ""
		_sig = sig
		_sync_list(_my_list, my_items, true)
		if my_coins > 0:
			_my_list.add_child(_coin_card(my_coins))
		if my_items.is_empty() and my_coins == 0:
			_my_list.add_child(_empty_lbl("Toque em  + COLOCAR ITEM\nou coloque moedas"))
		_sync_list(_their_list, t_items, false)
		if t_coins > 0:
			_their_list.add_child(_coin_card(t_coins))
		if t_items.is_empty() and t_coins == 0:
			_their_list.add_child(_empty_lbl("%s ainda não colocou nada" % with_name))
		if _scroll_end:
			_scroll_end = false
			_to_end.call_deferred(_my_scroll)
		if grew_t:
			_to_end.call_deferred(_their_scroll)
	var v := _vals()
	var mv: int = v[0]
	var tv: int = v[1]
	var rdy := bool(st.get("ready", false))
	var trdy := bool(st.get("theirReady", false))
	var conf := bool(st.get("conf", false))
	if not _coin_edit.has_focus():
		_coin_edit.text = fmt(my_coins) if my_coins > 0 else ""
	_coin_edit.editable = not conf
	var why := fair_msg(mv, tv)
	if why != "":
		_fair_lbl.text = "⚠ " + why
		_fair_lbl.add_theme_color_override("font_color", Color("ff8a6a"))
	elif conf:
		_fair_lbl.text = "Você confirmou. Esperando %s confirmar..." % with_name
		_fair_lbl.add_theme_color_override("font_color", Color("ffd34a"))
	elif rdy and trdy:
		_fair_lbl.text = "Os dois estão prontos! Confira tudo e toque em CONFIRMAR TROCA."
		_fair_lbl.add_theme_color_override("font_color", Color("3ddc84"))
	else:
		_fair_lbl.text = "Montem a troca e toquem em PRONTO. Se alguém mudar algo, o PRONTO dos dois sai."
		_fair_lbl.add_theme_color_override("font_color", Color(1, 1, 1, 0.7))
	_ready_btn.text = "TIRAR PRONTO" if rdy else "✓  PRONTO"
	_ready_btn.disabled = why != "" or conf
	_conf_btn.disabled = not (rdy and trdy) or conf or why != ""
	_add_btn.disabled = conf
	for b in _coin_btns:
		(b as Button).disabled = conf
	_set_pill(_lp, mv)
	_set_pill(_rp, tv)
	if _bal != null:
		_bal.queue_redraw()


func _empty_lbl(t: String) -> Label:
	var l: Label = ui.mk_lbl(t, 16, Color(1, 1, 1, 0.42), 2)
	l.custom_minimum_size = Vector2(520, 150)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_PASS
	return l


func _to_end(sc: ScrollContainer) -> void:
	if sc == null or not is_instance_valid(sc):
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)


func fair_msg(mv: int, tv: int) -> String:
	if mv == 0 and tv == 0:
		return "Coloque alguma coisa na troca."
	if tv < ceili(mv * MIN_PCT):
		return "Troca muito desigual: você precisa receber pelo menos %s (25%% do que está dando)." % fmt(ceili(mv * MIN_PCT))
	if mv < ceili(tv * MIN_PCT):
		return "Troca muito desigual: %s precisa receber pelo menos %s (25%% do que dá)." % [with_name, fmt(ceili(tv * MIN_PCT))]
	return ""


func _confirm() -> void:
	var th: Dictionary = st.get("theirs", {})
	var names: Array = []
	for it in th.get("items", []):
		names.append(str(info(str(it)).get("d", {}).get("name", it)))
	if int(th.get("coins", 0)) > 0:
		names.append("%s moedas" % fmt(int(th.get("coins", 0))))
	var gv: Array = []
	for it in my_items:
		gv.append(str(info(str(it)).get("d", {}).get("name", it)))
	if my_coins > 0:
		gv.append("%s moedas" % fmt(my_coins))
	var msg := "Você DÁ: %s\nVocê RECEBE: %s\n\nA troca NÃO pode ser desfeita." % [", ".join(gv) if not gv.is_empty() else "nada", ", ".join(names) if not names.is_empty() else "nada"]
	_ask("CONFIRMAR TROCA?", msg, "CONFIRMAR", func():
		game.net.send_eco()
		game.net.world_send({"t": "trade_confirm", "id": tid, "tok": game.my_tok(), "owned": game.save.owned, "dup": true}))


# pergunta por cima da tela de troca
func _ask(title: String, msg: String, yes: String, cb: Callable) -> void:
	if not is_open():
		return
	var ov := Control.new()
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(ov)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.7)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color(0.02, 0.05, 0.08, 0.98), 26, Color("f4c542"), 3, 20))
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(ui.margin(vb, 24))
	vb.add_child(ui.mk_lbl(title, 32, Color("f4c542"), 6))
	var ml: Label = ui.mk_lbl(msg, 20, Color(1, 1, 1, 0.9), 2) as Label
	ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ml.custom_minimum_size = Vector2(620, 0)
	vb.add_child(ml)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	var by: Button = ui.mk_btn(yes, 220, 60, Color("1b8f4c") if yes != "SAIR" else Color("c94444"), 22) as Button
	by.pressed.connect(func():
		ov.queue_free()
		cb.call())
	row.add_child(by)
	var bn: Button = ui.mk_btn("VOLTAR", 220, 60, Color("3b4556"), 20) as Button
	bn.pressed.connect(func(): ov.queue_free())
	row.add_child(bn)


# ---------------------------------------------------------------- escolher item
const PICK_CATS := [["", "TODOS"], ["cue", "TACOS"], ["felt", "MESAS"], ["rail", "BORDAS"], ["deck", "BARALHOS"], ["wfx", "EFEITOS"]]


func _open_picker() -> void:
	if picker != null and is_instance_valid(picker):
		picker.queue_free()
	picker = Control.new()
	picker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(picker)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.8)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picker.add_child(dimr)
	var mc := MarginContainer.new()
	mc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right"]:
		mc.add_theme_constant_override("margin_" + k, 30)
	for k in ["top", "bottom"]:
		mc.add_theme_constant_override("margin_" + k, 24)
	picker.add_child(mc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ui.sbox(Color(0.02, 0.045, 0.08, 0.98), 24, Color("5aa9ff"), 3, 16))
	mc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(ui.margin(vb, 16))
	vb.add_child(ui.mk_lbl("ESCOLHA O QUE OFERECER", 30, Color("8fd0ff"), 6))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	vb.add_child(tabs)
	_pick_tabs.clear()
	for c in PICK_CATS:
		var n := _count_cat(str(c[0]))
		var tb: Button = ui.mk_btn("%s (%d)" % [c[1], n], 160, 46, Color("2f7fd6"), 17)
		var key := str(c[0])
		tb.set_meta("k", key)
		tb.disabled = n == 0
		tb.pressed.connect(func(): _pick_show(key))
		tabs.add_child(tb)
		_pick_tabs.append(tb)
	_pick_scroll = ScrollContainer.new()
	_pick_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pick_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pick_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	vb.add_child(_pick_scroll)
	_pick_row = HBoxContainer.new()
	_pick_row.add_theme_constant_override("separation", 14)
	_pick_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_pick_scroll.add_child(_pick_row)
	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	vb.add_child(foot)
	foot.add_child(ui.mk_lbl("Arraste para o lado para ver mais  •  toque no item para colocar", 15, Color(1, 1, 1, 0.5), 2))
	var bc: Button = ui.mk_btn("VOLTAR", 200, 54, ui.GRAY, 20)
	bc.pressed.connect(func():
		picker.queue_free()
		picker = null)
	foot.add_child(bc)
	_pick_show(_pick_cat if _count_cat(_pick_cat) > 0 else "")


# selo "2x" no canto do cartão (item repetido)
func _count_tag(n: int, w: float) -> Control:
	var t := Control.new()
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.position = Vector2(w - 60, 26)
	t.size = Vector2(50, 28)
	t.draw.connect(func():
		t.draw_style_box(ui.sbox(Color("e3a928"), 14, Color(1, 1, 1, 0.8), 2, 0), Rect2(0, 0, 50, 28))
		t.draw_string(ThemeDB.fallback_font, Vector2(0, 21), "%dx" % n, HORIZONTAL_ALIGNMENT_CENTER, 50, 18, Color("3a2402")))
	return t


func _count_cat(k: String) -> int:
	var n := 0
	for id in tradable():
		if my_items.has(id):
			continue
		if k == "" or str(info(id).get("k", "")) == k:
			n += 1
	return n


func _pick_show(k: String) -> void:
	_pick_cat = k
	for tb in _pick_tabs:
		var on: bool = str((tb as Button).get_meta("k")) == k
		var col := Color("e3a928") if on else Color("23364f")
		(tb as Button).add_theme_stylebox_override("normal", ui.sbox(col, 20, col.lightened(0.35), 3, 6))
	for ch in _pick_row.get_children():
		ch.queue_free()
	_pick_scroll.scroll_horizontal = 0
	_pick_tok += 1
	var tok := _pick_tok
	var has: Array = st.get("theirHas", [])
	var n := 0
	var t0 := Time.get_ticks_usec()
	for id in tradable():
		if my_items.has(id):
			continue
		if k != "" and str(info(id).get("k", "")) != k:
			continue
		n += 1
		# monta aos poucos: no máximo ~4 ms por quadro (não engasga com muitos itens)
		if Time.get_ticks_usec() - t0 > 4000:
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			if tok != _pick_tok or _pick_row == null or not is_instance_valid(_pick_row):
				return
		var sid := str(id)
		var card := _item_card(sid, false, 228.0, 330.0)
		var cnt: int = game.item_count(sid)
		# camada por cima do cartão (o cartão é um contêiner: o que vai solto precisa desta camada)
		var ov := Control.new()
		ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(ov)
		if cnt > 1:
			ov.add_child(_count_tag(cnt, 228.0))
		if has.has(sid) and bool(st.get("theirDup", false)):
			# o outro já tem: dá para mandar mesmo assim (para ele vira repetido)
			var tg2: Label = ui.mk_lbl("%s JÁ TEM • VIRA REPETIDO" % with_name.to_upper(), 13, Color("ffcf6a"), 4)
			tg2.position = Vector2(0, 300)
			tg2.size = Vector2(228, 24)
			tg2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tg2.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ov.add_child(tg2)
		if has.has(sid) and not bool(st.get("theirDup", false)):
			var dim := ColorRect.new()
			dim.color = Color(0, 0, 0, 0.6)
			dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(dim)
			var tag: Label = ui.mk_lbl("%s JÁ TEM" % with_name.to_upper(), 17, Color("ff8a6a"), 5)
			tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
			tag.position = Vector2(0, 140)
			tag.size = Vector2(228, 30)
			card.add_child(tag)
		else:
			_tap(card, func():
				if my_items.size() >= 30 or my_items.has(sid):
					return
				my_items.append(sid)
				_scroll_end = true
				if picker != null and is_instance_valid(picker):
					picker.queue_free()
				picker = null
				_send_offer())
		_pick_row.add_child(card)
	if n == 0:
		var l: Label = ui.mk_lbl("Você não tem mais itens para oferecer aqui.\n(Itens grátis, como a mesa verde e o taco clássico, não entram.)", 18, Color(1, 1, 1, 0.6), 2)
		l.custom_minimum_size = Vector2(900, 300)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_pick_row.add_child(l)
