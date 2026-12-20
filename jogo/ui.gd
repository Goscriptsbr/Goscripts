extends CanvasLayer
const AV = preload("res://avatars.gd")
# Menus: principal, modos, loja, estatísticas, ajustes, pausa e fim de jogo.

var game: Node2D
var root: Control
var dim: ColorRect
var screens := {}
var topbar: Control
var coin_lbl: Label
var level_lbl: Label
var level_bar: ProgressBar
var toast: Label
var cur := ""
var diff_sel := 1
var shop_tab := "felt"
var shop_row: HBoxContainer
var shop_scroll: ScrollContainer
var fx_nodes: Array = []
var fx_t := 0.0
var mini  # central de minijogos (mini.gd)
var main_tiles: HBoxContainer
var main_cards: HBoxContainer
var offers_layer: Control
var offers_panel: Control
var offer_card: Button
var top_pf: Control
var top_gpn: Control
var drag_id := -1
var drag_moved := 0.0
var swallow_click := false
const FxScript := preload("res://fx.gd")
var tab_btns := {}
var over_title: Label
var over_sub: Label
var over_reward: Label
var diff_btns: Array = []
var rule_cards: Array = []
var rule_online_box: Control
var lobby_info: HBoxContainer   # [ {"r": regra, "b": Button} ] (tela da sinuca e tela online)
const RULE_INFO := {
	"classic": ["CLÁSSICA", "Regra oficial da bola 8: lisas ou listradas, depois a preta  •  após o toque, alguma bola tem que cair ou bater na tabela", "8"],
	"bar": ["REGRA DE BAR", "Matou bola do outro, passa a vez  •  falta dá 2 tacadas  •  preta + bola do outro = chance", "🍺"],
	"cantada": ["BOLA CANTADA", "Na hora da preta, toque na caçapa: ela tem que cair exatamente lá  •  após o toque, alguma bola cai ou bate na tabela", "🎯"],
}
var diff_desc: Label
var inv_sub := "cue"
var hero_nodes: Array = []
var truco_node: Control
var online_from := "play"
var shop_title: Label
var inv_btns := {}
var name_lbl: Label
var name_edit: LineEdit
var grana_lbl: Label
var top_center: HBoxContainer
var spin_top_btn: Button
var top_av: Control
var anim_t := 0.0
var pf_box: VBoxContainer
var pf_tab := "perfil"
var rk_box: VBoxContainer
var rk_head: Control
var rk_tab := "todos"
var rk_data := {}
var friend_av := {}
var fr_head: Control
var page_scroll: ScrollContainer
var mis_btn: Button
var mis_box: VBoxContainer
var mis_head: Label
var stake_btns := {}
var bet_hint_on: Label
var bet_hint_ai: Label
var bet_hint_tr: Label
var pass_top_btn: Button
var wheel: Control
var wheel_rim: Control
var wheel_rays: Control
var wheel_tick := 0.0
var wheel_last_seg := -1
var spin_btn: Button
var spin_lbl: Label
var spinning := false
var pass_scroll: ScrollContainer
var pass_row: HBoxContainer
var pass_head: Label
var pass_bar: ProgressBar
const PURPLE := Color("8e44ad")
var online_edit: LineEdit
var online_lbl: Label
var online_code: Label
var radar: Control
var online_game_btns := {}
var team_btns := {}
var online_mode := "world"
var online_mode_btns := {}
var code_row: HBoxContainer
var friends_box: VBoxContainer
var friend_edit: LineEdit
var search_box: VBoxContainer
var fr_btn: Button
var inv_btn: Button
var mis_ev_btn: Button
var ref_box: VBoxContainer
var ref_last := {}
var friends_t := 0.0
var invite_panel: PanelContainer
var invite_box: VBoxContainer
var search_btn: Button
var over_rematch: Button
var rk_cue: Control
var solo_wait := 0.0
var over_rank: Label
var month_box: VBoxContainer
var month_fx: Array = []
var ev_box: VBoxContainer       # página do evento no painel da direita (alterna com o taco do mês)
var ev_fx: Array = []
var promo_page := 0
var promo_t := 0.0
var promo_dots: Control
var online_pill: Control
var sfx_btn: Button
var timer_btn: Button
var vib_btn: Button
var stats_box: VBoxContainer

const GREEN := Color("1fa85a")
const GOLD := Color("e3a928")
const BLUE := Color("2f7fd6")
const GRAY := Color("3b4556")
const RED := Color("c94444")
const NAVY := Color(0.04, 0.08, 0.11, 0.9)


func sbox(col: Color, radius: int = 18, border: Color = Color(1, 1, 1, 0.0), bw: int = 0, shadow: int = 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(radius)
	s.border_color = border
	s.set_border_width_all(bw)
	if shadow > 0:
		s.shadow_color = Color(0, 0, 0, 0.45)
		s.shadow_size = shadow
		s.shadow_offset = Vector2(0, 4)
	return s


func mk_btn(text: String, w: float, h: float, col: Color, fs: int = 30) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(w, h)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_stylebox_override("normal", sbox(col, 20, col.lightened(0.35), 3, 8))
	b.add_theme_stylebox_override("hover", sbox(col.lightened(0.12), 20, Color.WHITE, 3, 8))
	b.add_theme_stylebox_override("pressed", sbox(col.darkened(0.2), 20, col.lightened(0.2), 3, 2))
	b.add_theme_stylebox_override("disabled", sbox(col.darkened(0.45), 20, Color(1, 1, 1, 0.15), 2, 0))
	b.add_theme_font_size_override("font_size", fs)
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color(1, 1, 1, 0.85))
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.55))
	b.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.55))
	b.add_theme_constant_override("outline_size", 5)
	b.pressed.connect(game.play.bind("click", 0.6))
	return b


func mk_lbl(text: String, size: int, col: Color = Color.WHITE, outline: int = 0) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if outline > 0:
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		l.add_theme_constant_override("outline_size", outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func mk_screen(sname: String, sep: int = 14) -> VBoxContainer:
	var s := Control.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.visible = false
	root.add_child(s)
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.add_child(cc)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	cc.add_child(v)
	screens[sname] = s
	return v


func panel(w: float, h: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(w, h)
	p.add_theme_stylebox_override("panel", sbox(NAVY, 26, Color(0.89, 0.66, 0.16, 0.55), 3, 16))
	return p


func margin(c: Control, m: int) -> MarginContainer:
	var mc := MarginContainer.new()
	for k in ["left", "right", "top", "bottom"]:
		mc.add_theme_constant_override("margin_" + k, m)
	mc.add_child(c)
	return mc


func build() -> void:
	layer = 10
	get_tree().node_added.connect(_track_scroll)
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	dim = ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.05, 0.04, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(dim)
	_build_main()
	_build_play()
	_build_online()
	_build_truco_menu()
	_build_amigos()
	_build_roleta()
	mini = load("res://mini.gd").new()
	mini.setup(self)
	_build_passe()
	_build_missoes()
	_build_perfil()
	_build_ranking()
	_build_torneio()
	_build_shop()
	_build_stats()
	_build_settings()
	_build_pause()
	_build_over()
	_build_topbar()
	toast = mk_lbl("", 22, Color.WHITE, 4)
	toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	toast.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_toast_sb = StyleBoxFlat.new()
	_toast_sb.bg_color = Color(0.055, 0.07, 0.11, 0.96)
	_toast_sb.set_corner_radius_all(22)
	_toast_sb.set_border_width_all(2)
	_toast_sb.border_color = Color("4aa3ff")
	_toast_sb.shadow_color = Color(0, 0, 0, 0.45)
	_toast_sb.shadow_size = 8
	_toast_sb.shadow_offset = Vector2(0, 4)
	_toast_sb.content_margin_left = 60
	_toast_sb.content_margin_right = 22
	_toast_sb.content_margin_top = 12
	_toast_sb.content_margin_bottom = 12
	toast.add_theme_stylebox_override("normal", _toast_sb)
	toast.size = Vector2(640, 54)
	toast.position = Vector2(-320, -110)
	toast.modulate.a = 0.0
	_toast_ic = Control.new()
	_toast_ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast.add_child(_toast_ic)
	_toast_ic.draw.connect(func(): game.kind_icon(_toast_ic, Vector2(0, 0), 15.0, _toast_kind, 1.0))
	root.add_child(toast)


var _say_tw: Tween
var _toast_sb: StyleBoxFlat
var _toast_ic: Control
var _toast_kind := "info"
func say(t: String, secs: float = 0.0) -> void:
	toast.text = t
	_toast_kind = game.msg_kind(t)
	var l := t.to_lower()
	if l.contains("erro") or l.contains("não foi") or l.contains("falhou") or l.contains("sem internet") or l.contains("sem conexão"):
		_toast_kind = "err"
	elif l.contains("conectad") or l.contains("salv") or l.contains("pronto") or l.contains("+"):
		_toast_kind = "ok"
	_toast_sb.border_color = game.kind_color(_toast_kind)
	# largura conforme o texto (até 640) e altura conforme as linhas
	var fnt := toast.get_theme_font("font")
	var txw := fnt.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var w := clampf(txw + 90.0, 260.0, 640.0)
	var nl := maxi(1, int(ceil(txw / (w - 86.0))))
	var th := 24.0 + 30.0 * nl
	# âncora no meio de baixo da tela: usa offsets (position dentro da árvore já conta a âncora)
	toast.offset_left = -w / 2.0
	toast.offset_right = w / 2.0
	toast.offset_top = -th - 72.0
	toast.offset_bottom = -72.0
	_toast_ic.position = Vector2(32, th / 2.0)
	_toast_ic.queue_redraw()
	toast.modulate.a = 1.0
	# por cima de qualquer janela (antes ficava escondido atrás da janela aberta)
	toast.z_index = 100
	toast.get_parent().move_child(toast, -1)
	if _say_tw != null and _say_tw.is_valid():
		_say_tw.kill()
	var tw := create_tween()
	_say_tw = tw
	tw.tween_interval(secs if secs > 0.0 else clampf(1.4 + t.length() * 0.035, 1.4, 6.0))
	tw.tween_property(toast, "modulate:a", 0.0, 0.5)


# ---------------------------------------------------------------- barra superior
func coin_icon(sz: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(sz, sz)
	c.draw.connect(func(): draw_coin(c, Vector2(sz / 2, sz / 2), sz / 2 - 1))
	return c


# moeda de ouro: borda serrilhada, face com degradê, estrela em relevo e brilho
func draw_coin(c: CanvasItem, ctr: Vector2, r: float) -> void:
	c.draw_circle(ctr + Vector2(0, r * 0.1), r, Color(0, 0, 0, 0.3))
	c.draw_circle(ctr + Vector2(0, r * 0.06), r, Color("8a5208"))
	c.draw_circle(ctr, r, Color("d18f12"))
	# serrilhado da borda
	if r > 9.0:
		for i in 28:
			var a := float(i) / 28.0 * TAU
			c.draw_line(ctr + Vector2.from_angle(a) * r * 0.86, ctr + Vector2.from_angle(a) * r * 0.98, Color("a86d0c"), maxf(1.0, r * 0.06))
	# face: do centro claro até a borda mais escura
	var steps := 6
	for k in steps:
		var t := float(k) / float(steps - 1)
		c.draw_circle(ctr, r * (0.84 - 0.5 * t), Color("f0b324").lerp(Color("ffe27a"), t))
	c.draw_arc(ctr, r * 0.66, 0, TAU, 32, Color("c98a12"), maxf(1.0, r * 0.07))
	c.draw_arc(ctr, r * 0.72, PI * 1.05, PI * 1.6, 16, Color(1, 1, 1, 0.55), maxf(1.0, r * 0.06))
	# estrela em relevo
	var st := PackedVector2Array()
	var st2 := PackedVector2Array()
	for i in 10:
		var rr := r * (0.42 if i % 2 == 0 else 0.18)
		var a2 := -PI / 2.0 + float(i) * PI / 5.0
		st.append(ctr + Vector2.from_angle(a2) * rr + Vector2(0, r * 0.05))
		st2.append(ctr + Vector2.from_angle(a2) * rr)
	c.draw_colored_polygon(st, Color("b0700a"))
	c.draw_colored_polygon(st2, Color("fff1b0"))
	# brilho
	c.draw_circle(ctr + Vector2(-r * 0.42, -r * 0.42), r * 0.13, Color(1, 1, 1, 0.7))
	c.draw_circle(ctr + Vector2(-r * 0.42, -r * 0.42), r * 0.25, Color(1, 1, 1, 0.12))


func grana_icon(sz: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(sz, sz)
	var f := func():
		var ctr := Vector2(sz / 2, sz / 2)
		var r := sz / 2 - 2
		var pts := PackedVector2Array([ctr + Vector2(0, -r), ctr + Vector2(r * 0.85, -r * 0.25), ctr + Vector2(0, r), ctr + Vector2(-r * 0.85, -r * 0.25)])
		c.draw_colored_polygon(pts, Color("a24cff"))
		c.draw_colored_polygon(PackedVector2Array([ctr + Vector2(0, -r), ctr + Vector2(r * 0.85, -r * 0.25), ctr + Vector2(0, -r * 0.1), ctr + Vector2(-r * 0.85, -r * 0.25)]), Color("d9a8ff"))
		c.draw_colored_polygon(PackedVector2Array([ctr + Vector2(0, -r * 0.1), ctr + Vector2(r * 0.85, -r * 0.25), ctr + Vector2(0, r)]), Color("6a1fb0"))
		pts.append(pts[0])
		c.draw_polyline(pts, Color("f3e3ff"), 1.5)
		c.draw_circle(ctr + Vector2(-r * 0.25, -r * 0.45), r * 0.12, Color(1, 1, 1, 0.8))
	c.draw.connect(f)
	return c


func _build_topbar() -> void:
	topbar = Control.new()
	topbar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	topbar.custom_minimum_size = Vector2(0, 90)
	topbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(topbar)
	# perfil
	var pf := PanelContainer.new()
	pf.add_theme_stylebox_override("panel", sbox(NAVY, 40, Color(1, 1, 1, 0.25), 2, 6))
	pf.position = Vector2(16, 14)
	topbar.add_child(pf)
	top_pf = pf
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	pf.add_child(margin(hb, 8))
	var av := Control.new()
	av.custom_minimum_size = Vector2(54, 54)
	var avf := func():
		AV.draw(av, Vector2(27, 27), 27, str(game.save.get("av", "b8")), str(game.save.get("frame", "simples")), anim_t)
	av.draw.connect(avf)
	top_av = av
	# tocar no seu nome abre o perfil
	var pbtn := Button.new()
	pbtn.flat = true
	pbtn.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]:
		pbtn.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	pbtn.set_anchors_preset(Control.PRESET_FULL_RECT)
	pbtn.pressed.connect(func():
		if cur != "" and cur != "pause" and cur != "over":
			show_screen("perfil"))
	pf.add_child(pbtn)
	hb.add_child(av)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	hb.add_child(vb)
	var nm := mk_lbl("Jogador", 24, Color.WHITE)
	name_lbl = nm
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(nm)
	level_lbl = mk_lbl("Nível 1", 18, Color("ffe066"))
	level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	vb.add_child(level_lbl)
	level_bar = ProgressBar.new()
	level_bar.custom_minimum_size = Vector2(150, 8)
	level_bar.show_percentage = false
	level_bar.add_theme_stylebox_override("background", sbox(Color(0, 0, 0, 0.5), 4))
	level_bar.add_theme_stylebox_override("fill", sbox(GOLD, 4))
	vb.add_child(level_bar)
	# moedas
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", sbox(NAVY, 30, Color(0.89, 0.66, 0.16, 0.7), 2, 6))
	cp.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	cp.position = Vector2(-250, 22)
	cp.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	topbar.add_child(cp)
	var hb2 := HBoxContainer.new()
	hb2.add_theme_constant_override("separation", 10)
	cp.add_child(margin(hb2, 8))
	hb2.add_child(coin_icon(40))
	coin_lbl = mk_lbl("0", 30, Color("ffe066"), 5)
	coin_lbl.custom_minimum_size = Vector2(90, 0)
	hb2.add_child(coin_lbl)
	var gpn := PanelContainer.new()
	gpn.add_theme_stylebox_override("panel", sbox(NAVY, 30, Color(0.64, 0.3, 1.0, 0.7), 2, 6))
	gpn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gpn.position = Vector2(-450, 22)
	gpn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	topbar.add_child(gpn)
	top_gpn = gpn
	var hb3 := HBoxContainer.new()
	hb3.add_theme_constant_override("separation", 8)
	gpn.add_child(margin(hb3, 8))
	hb3.add_child(grana_icon(38))
	grana_lbl = mk_lbl("0", 30, Color("e2c4ff"), 5)
	grana_lbl.custom_minimum_size = Vector2(56, 0)
	hb3.add_child(grana_lbl)
	# "+" nas moedas e na Grana: abre a loja de pacotes
	for pill in [cp, gpn]:
		var hbx: HBoxContainer = (pill.get_child(0) as MarginContainer).get_child(0)
		var plus := Control.new()
		plus.custom_minimum_size = Vector2(30, 30)
		plus.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plus.draw.connect(func():
			plus.draw_circle(Vector2(15, 15), 14, Color("2fae5a"))
			plus.draw_circle(Vector2(15, 13), 12, Color("3ddc84"))
			plus.draw_rect(Rect2(8, 11, 14, 4), Color.WHITE)
			plus.draw_rect(Rect2(13, 6, 4, 14), Color.WHITE))
		var cc2 := CenterContainer.new()
		cc2.add_child(plus)
		hbx.add_child(cc2)
		var pb := Button.new()
		pb.flat = true
		pb.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed", "focus"]:
			pb.add_theme_stylebox_override(st, StyleBoxEmpty.new())
		pb.set_anchors_preset(Control.PRESET_FULL_RECT)
		pb.pressed.connect(func():
			if cur == "main" or cur == "shop" or cur == "inv":
				# os pacotes agora ficam em MINIJOGOS
				game.play("click", 0.6)
				show_screen("caixas"))
		pill.add_child(pb)
	top_center = HBoxContainer.new()
	top_center.add_theme_constant_override("separation", 14)
	top_center.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_center.position = Vector2(-380, 20)
	topbar.add_child(top_center)

	refresh_top()


func refresh_top() -> void:
	var s: Dictionary = game.save
	if top_av != null:
		top_av.queue_redraw()
	coin_lbl.text = str(s.coins)
	if name_lbl != null:
		name_lbl.text = game.my_name()
	grana_lbl.text = str(int(s.get("grana", 0)))
	if spin_top_btn != null:
		_set_badge(spin_top_btn, "!" if (mini != null and mini.any_free()) or game.can_spin() else "")
		var nin: int = game.save.get("f_in", []).size() + unread_total()
		_set_badge(fr_btn, str(nin) if nin > 0 else "")
		var pp: int = game.pass_pending()
		_set_badge(pass_top_btn, str(pp) if pp > 0 else "")
	level_lbl.text = "Nível %d" % game.player_level()
	level_bar.value = int(game.xp_norm()) % 100


# ---------------------------------------------------------------- telas
func _gloss(c: Control, r: Rect2, rad: int) -> void:
	c.draw_style_box(sbox(Color(1, 1, 1, 0.13), rad), Rect2(r.position + Vector2(4, 3), Vector2(r.size.x - 8, r.size.y * 0.45)))


func icon_btn(text: String, kind: String, col: Color, w: float) -> Button:
	var b := mk_btn("", w, 58, col, 19)
	var ic := Control.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := func():
		var r := Rect2(Vector2.ZERO, ic.size)
		_gloss(ic, r, 18)
		_small_icon(ic, kind, Vector2(30, r.size.y / 2.0))
		var fnt: Font = ThemeDB.fallback_font
		ic.draw_string_outline(fnt, Vector2(52, r.size.y / 2.0 + 7), text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 58, 19, 4, Color(0, 0, 0, 0.45))
		ic.draw_string(fnt, Vector2(52, r.size.y / 2.0 + 7), text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 58, 19, Color.WHITE)
		var bd: String = ic.get_meta("badge", "")
		if bd != "":
			var bc := Vector2(r.size.x - 6, 6)
			ic.draw_circle(bc, 13, Color("e53935"))
			ic.draw_arc(bc, 13, 0, TAU, 24, Color.WHITE, 2.0)
			ic.draw_string(fnt, bc + Vector2(-13, 6), bd, HORIZONTAL_ALIGNMENT_CENTER, 26, 16, Color.WHITE)
	ic.draw.connect(f)
	b.add_child(ic)
	b.set_meta("ic", ic)
	return b


func _set_badge(b: Button, t: String, key := "badge") -> void:
	var ic: Control = b.get_meta("ic")
	ic.set_meta(key, t)
	ic.queue_redraw()


var friends_online := 0
var presence_t := 0.0


func _friends_badge() -> void:
	if fr_btn != null:
		_set_badge(fr_btn, str(friends_online) if friends_online > 0 else "", "badge2")


# pergunta ao servidor quem dos amigos está online (para a bolinha azul do menu)
func presence_poll() -> void:
	var codes := []
	for f in game.save.friends:
		codes.append(str(f.code))
	if codes.is_empty():
		friends_online = 0
		_friends_badge()
		return
	if game.net.server_ok:
		game.net.world_send({"t": "friends", "codes": codes})


func _small_icon(c: Control, kind: String, p: Vector2) -> void:
	if kind == "wheel":
		var cols := [Color("f4c542"), Color("e53935"), Color("2f7fd6"), Color("1fa85a"), Color("ff8f00"), Color("8e24aa")]
		for k in 6:
			var pts := PackedVector2Array([p])
			for j in 7:
				pts.append(p + Vector2.from_angle(float(k) * TAU / 6.0 + float(j) * TAU / 36.0) * 15.0)
			c.draw_colored_polygon(pts, cols[k])
		c.draw_arc(p, 15, 0, TAU, 32, Color.WHITE, 2.5)
		c.draw_circle(p, 4, Color.WHITE)
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -19), p + Vector2(5, -19), p + Vector2(0, -11)]), Color("e53935"))
	elif kind == "ticket":
		var r := Rect2(p - Vector2(16, 11), Vector2(32, 22))
		c.draw_style_box(sbox(Color("f4c542"), 4), r)
		c.draw_circle(p + Vector2(-16, 0), 4, Color("16897f"))
		c.draw_circle(p + Vector2(16, 0), 4, Color("16897f"))
		for y in [-7, -2, 3, 8]:
			c.draw_line(p + Vector2(6, y), p + Vector2(6, y + 3), Color("8a5a10"), 1.5)
		c.draw_colored_polygon(_star(p + Vector2(-4, 0), 7, 3), Color("8a5a10"))
	elif kind == "globe":
		c.draw_circle(p, 15, Color("2fe6f6"))
		c.draw_arc(p, 15, 0, TAU, 32, Color.WHITE, 2.0)
		c.draw_line(p + Vector2(-15, 0), p + Vector2(15, 0), Color.WHITE, 1.5)
		c.draw_arc(p, 7, -PI / 2.0, PI / 2.0, 16, Color.WHITE, 1.5)
		c.draw_arc(p, 7, PI / 2.0, PI * 1.5, 16, Color.WHITE, 1.5)
		c.draw_line(p + Vector2(0, -15), p + Vector2(0, 15), Color.WHITE, 1.5)
	elif kind == "target":
		c.draw_circle(p, 15, Color.WHITE)
		c.draw_circle(p, 11, Color("e53935"))
		c.draw_circle(p, 7, Color.WHITE)
		c.draw_circle(p, 3.5, Color("e53935"))
		c.draw_line(p + Vector2(16, -16), p + Vector2(2, -2), Color("f4c542"), 3.0)
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(16, -16), p + Vector2(20, -10), p + Vector2(10, -20)]), Color("f4c542"))
	elif kind == "people":
		c.draw_circle(p + Vector2(8, -6), 6, Color(1, 1, 1, 0.65))
		c.draw_colored_polygon(_arcpoly(p + Vector2(8, 12), 11), Color(1, 1, 1, 0.65))
		c.draw_circle(p + Vector2(-4, -5), 7, Color.WHITE)
		c.draw_colored_polygon(_arcpoly(p + Vector2(-4, 14), 13), Color.WHITE)


func _arcpoly(base: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 13:
		pts.append(base + Vector2.from_angle(PI + float(i) * PI / 12.0) * r)
	return pts


func _star(c: Vector2, r1: float, r2: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(c + Vector2.from_angle(-PI / 2.0 + float(i) * PI / 5.0) * (r1 if i % 2 == 0 else r2))
	return pts


func game_btn(title: String, sub: String, kind: String, col: Color) -> Button:
	var b := mk_btn("", 234, 118, col, 20)
	var ic := Control.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := func():
		var r := Rect2(Vector2.ZERO, ic.size)
		_gloss(ic, r, 20)
		var fnt: Font = ThemeDB.fallback_font
		var p := Vector2(52, r.size.y / 2.0)
		if kind == "ball":
			ic.draw_circle(p + Vector2(2, 4), 33, Color(0, 0, 0, 0.3))
			ic.draw_circle(p, 33, Color("111111"))
			ic.draw_circle(p + Vector2(-3, -3), 15, Color("f4f4ee"))
			ic.draw_string(fnt, p + Vector2(-18, 6), "8", HORIZONTAL_ALIGNMENT_CENTER, 30, 22, Color("111111"))
			ic.draw_circle(p + Vector2(-14, -16), 7, Color(1, 1, 1, 0.35))
		else:
			for k in 3:
				var a := (float(k) - 1.0) * 0.32
				ic.draw_set_transform(p + Vector2(0, 26), a, Vector2.ONE)
				ic.draw_style_box(sbox(Color(0, 0, 0, 0.3), 5), Rect2(-17, -64, 36, 52))
				ic.draw_style_box(sbox(Color("fbfaf4"), 5, Color(0.2, 0.2, 0.2, 0.6), 1), Rect2(-19, -66, 36, 52))
				var red := k != 1
				var cc := Color("c0262d") if red else Color("161616")
				ic.draw_string(fnt, Vector2(-16, -50), ["3", "A", "7"][k], HORIZONTAL_ALIGNMENT_LEFT, -1, 14, cc)
				if red:
					ic.draw_circle(Vector2(-5, -36), 6, cc)
					ic.draw_circle(Vector2(5, -36), 6, cc)
					ic.draw_colored_polygon(PackedVector2Array([Vector2(-11, -34), Vector2(11, -34), Vector2(0, -22)]), cc)
				else:
					ic.draw_circle(Vector2(0, -44), 6, cc)
					ic.draw_circle(Vector2(-6, -36), 6, cc)
					ic.draw_circle(Vector2(6, -36), 6, cc)
					ic.draw_rect(Rect2(-2, -36, 4, 12), cc)
			ic.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		ic.draw_string_outline(fnt, Vector2(96, r.size.y / 2.0 + 6), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 100, 32, 6, Color(0, 0, 0, 0.45))
		ic.draw_string(fnt, Vector2(96, r.size.y / 2.0 + 6), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 100, 32, Color.WHITE)
		ic.draw_string(fnt, Vector2(97, r.size.y / 2.0 + 32), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 100, 14, Color(1, 1, 1, 0.8))
		# seta de jogar
		var ap := Vector2(r.size.x - 22, r.size.y - 22)
		ic.draw_circle(ap, 11, Color(0, 0, 0, 0.25))
		ic.draw_colored_polygon(PackedVector2Array([ap + Vector2(-3, -6), ap + Vector2(6, 0), ap + Vector2(-3, 6)]), Color.WHITE)
	ic.draw.connect(f)
	b.add_child(ic)
	return b


func menu_tile(title: String, kind: String, col: Color) -> Button:
	var b := mk_btn("", 111, 112, col, 20)
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	b.add_child(vb)
	var gl := Control.new()
	gl.set_anchors_preset(Control.PRESET_FULL_RECT)
	gl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gl.draw.connect(func(): _gloss(gl, Rect2(Vector2.ZERO, gl.size), 18))
	b.add_child(gl)
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(0, 58)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := func():
		_tile_icon(ic, kind, 111.0)
	ic.draw.connect(f)
	vb.add_child(ic)
	var t := mk_lbl(title, 15, Color.WHITE, 4)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t)
	return b


func _tile_icon(c: Control, kind: String, w: float) -> void:
	var p := Vector2(w / 2.0, 30)
	var sh := Color(0, 0, 0, 0.28)
	if kind == "shop":
		# sacola de compras com moeda
		var bag := Rect2(p.x - 22, p.y - 12, 44, 36)
		c.draw_style_box(sbox(sh, 6), Rect2(bag.position + Vector2(2, 3), bag.size))
		c.draw_style_box(sbox(Color("fff3d6"), 6, Color("8a5a10"), 2), bag)
		c.draw_arc(p + Vector2(0, -12), 11, PI, TAU, 20, Color("8a5a10"), 3.0)
		c.draw_circle(p + Vector2(0, 7), 11, Color("f6c945"))
		c.draw_arc(p + Vector2(0, 7), 11, 0, TAU, 24, Color("b07d12"), 2.0)
		c.draw_string(ThemeDB.fallback_font, p + Vector2(-8, 13), "$", HORIZONTAL_ALIGNMENT_CENTER, 16, 16, Color("8a5a10"))
	elif kind == "inv":
		# baú
		var body := Rect2(p.x - 26, p.y - 4, 52, 28)
		c.draw_style_box(sbox(sh, 5), Rect2(body.position + Vector2(2, 3), body.size))
		c.draw_style_box(sbox(Color("8a5226"), 4, Color("3a2008"), 2), body)
		c.draw_style_box(sbox(Color("a8682f"), 10, Color("3a2008"), 2), Rect2(p.x - 26, p.y - 22, 52, 22))
		for x in [-18, 14]:
			c.draw_rect(Rect2(p.x + x, p.y - 22, 4, 46), Color("f4c542"))
		c.draw_style_box(sbox(Color("f4c542"), 3, Color("8a5a10"), 1), Rect2(p.x - 7, p.y - 9, 14, 16))
		c.draw_circle(p + Vector2(0, -2), 2.5, Color("3a2008"))
	elif kind == "person":
		c.draw_circle(p + Vector2(0, -8), 12, Color("8fd3ff"))
		c.draw_colored_polygon(_arcpoly(p + Vector2(0, 24), 22), Color("8fd3ff"))
		c.draw_circle(p + Vector2(-4, -12), 4, Color(1, 1, 1, 0.6))
	elif kind == "stats":
		# troféu
		c.draw_colored_polygon(PackedVector2Array([p + Vector2(-18, -22), p + Vector2(18, -22), p + Vector2(14, -2), p + Vector2(0, 6), p + Vector2(-14, -2)]), Color("f6c945"))
		c.draw_arc(p + Vector2(-18, -12), 9, PI * 0.5, PI * 1.5, 16, Color("f6c945"), 4.0)
		c.draw_arc(p + Vector2(18, -12), 9, -PI * 0.5, PI * 0.5, 16, Color("f6c945"), 4.0)
		c.draw_rect(Rect2(p.x - 4, p.y + 4, 8, 10), Color("d9a521"))
		c.draw_style_box(sbox(Color("8a5226"), 3), Rect2(p.x - 15, p.y + 14, 30, 9))
		c.draw_colored_polygon(_star(p + Vector2(0, -10), 7, 3), Color("fff3c0"))
		c.draw_line(p + Vector2(-12, -19), p + Vector2(-10, -6), Color(1, 1, 1, 0.5), 2.0)
	else:
		# engrenagem
		var teeth := PackedVector2Array()
		for i in 48:
			var a := float(i) / 48.0 * TAU
			var rr := 24.0 if (i / 3) % 2 == 0 else 18.0
			teeth.append(p + Vector2.from_angle(a) * rr)
		c.draw_colored_polygon(teeth, Color("e8edf2"))
		c.draw_circle(p, 17, Color("cfd6de"))
		c.draw_circle(p, 8, Color("3b4556"))
		c.draw_arc(p, 17, PI * 1.1, PI * 1.6, 12, Color(1, 1, 1, 0.8), 2.0)


func _open_site() -> void:
	OS.shell_open("https://goscripts.com.br")


const RAIL_W := 130.0
const CARD_W := 330.0


var tut_refs := {}   # partes do menu que o tutorial aponta


func _build_main() -> void:
	var s := Control.new()
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.visible = false
	root.add_child(s)
	screens["main"] = s
	var bg := TextureRect.new()
	bg.texture = load("res://assets/menu_bg.jpg")
	opaque_screens["main"] = true  # fundo cheio: a mesa atrás não é desenhada
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(bg)
	# luz do abajur, poeira e bolinhas de luz (shader leve) + escurecido nas bordas
	var vig := ColorRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = load("res://shaders/vignette.gdshader")
	vig.material = vm
	s.add_child(vig)
	var lamp := ColorRect.new()
	lamp.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lm := ShaderMaterial.new()
	lm.shader = load("res://shaders/menu_fx.gdshader")
	lamp.material = lm
	s.add_child(lamp)
	# bolinhas de luz desfocadas subindo devagar (desenhadas aqui: bem mais leve que no shader)
	var bok := Control.new()
	bok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bok.draw.connect(func():
		if game.lite():
			return
		var sz := bok.size
		for i in 12:
			var fi := float(i)
			var h1 := fposmod(sin(fi * 91.7) * 43758.5453, 1.0)
			var h2 := fposmod(sin((fi + 7.0) * 91.7) * 43758.5453, 1.0)
			var h3 := fposmod(sin((fi + 11.0) * 91.7) * 43758.5453, 1.0)
			var h4 := fposmod(sin((fi + 19.0) * 91.7) * 43758.5453, 1.0)
			var sp := 0.012 + 0.02 * fposmod(sin((fi + 3.0) * 91.7) * 43758.5453, 1.0)
			var p := Vector2((h1 + 0.03 * sin(fx_t * 0.3 + fi)) * sz.x, fposmod(1.0 - h2 - fx_t * sp, 1.0) * sz.y)
			var r := (0.025 + 0.05 * h3) * sz.y
			var a := (0.5 + 0.5 * sin(fx_t * 0.8 + fi * 2.0)) * 0.10
			var col := Color(1.0, 0.75, 0.3) if h4 < 0.6 else Color(0.3, 0.9, 0.8)
			game.tb_circle(p, r, Color(col.r, col.g, col.b, a * 0.5), 24)
			game.tb_circle(p, r * 0.75, Color(col.r, col.g, col.b, a * 0.6), 20)
		game.tb_flush(bok))
	s.add_child(bok)
	hero_nodes.append(bok)
	# faixa escura do topo (cabeçalho como em jogo profissional) com filete dourado
	var head := Control.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	head.offset_bottom = 104
	head.draw.connect(func():
		var w := head.size.x
		for k in 13:
			head.draw_rect(Rect2(0, k * 7, w, 7), Color(0.0, 0.02, 0.04, 0.62 - 0.035 * k))
		head.draw_rect(Rect2(0, 92, w, 2), Color(0.96, 0.77, 0.26, 0.55))
		head.draw_rect(Rect2(0, 94, w, 6), Color(0, 0, 0, 0.18))
		if game.event_active():
			_draw_garland(head, w, 93.0))
	s.add_child(head)
	hero_nodes.append(head)
	# neve caindo no lobby durante o evento de Natal
	var snow := Control.new()
	snow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	snow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	snow.draw.connect(func():
		if not game.event_active() or game.lite():
			return
		var sz := snow.size
		for i in 46:
			var fi := float(i)
			var h1 := fposmod(sin(fi * 12.9898) * 43758.5453, 1.0)
			var h2 := fposmod(sin(fi * 78.233) * 43758.5453, 1.0)
			var sp := 0.035 + 0.05 * fposmod(sin(fi * 3.7) * 9631.1, 1.0)
			var y := fposmod(h2 + fx_t * sp, 1.0) * (sz.y + 20.0) - 10.0
			var x := h1 * sz.x + sin(fx_t * 0.8 + fi) * 14.0
			var r := 1.4 + 2.4 * fposmod(sin(fi * 5.1) * 4375.5, 1.0)
			game.tb_circle(Vector2(x, y), r, Color(1, 1, 1, 0.75), 8)
		game.tb_flush(snow))
	s.add_child(snow)
	hero_nodes.append(snow)
	var shift := 0.0
	# logo
	var tt := Control.new()
	tt.custom_minimum_size = Vector2(600, 118)
	tt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tf := func():
		var f: Font = ThemeDB.fallback_font
		var w := 600.0
		tt.draw_string(f, Vector2(0, 84), "SINUCOU", HORIZONTAL_ALIGNMENT_CENTER, w, 92, Color(0, 0, 0, 0.5))
		tt.draw_string_outline(f, Vector2(0, 76), "SINUCOU", HORIZONTAL_ALIGNMENT_CENTER, w, 92, 16, Color("3a2402"))
		tt.draw_string_outline(f, Vector2(0, 76), "SINUCOU", HORIZONTAL_ALIGNMENT_CENTER, w, 92, 6, Color("ffe9a0"))
		tt.draw_string(f, Vector2(0, 76), "SINUCOU", HORIZONTAL_ALIGNMENT_CENTER, w, 92, Color("f7c33a"))
		if game.event_active():
			var sx := w / 2.0 - f.get_string_size("SINUCOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 92).x / 2.0 + 30.0
			tt.draw_colored_polygon(PackedVector2Array([Vector2(sx - 30, 14), Vector2(sx + 30, 8), Vector2(sx + 44, -12 + 3.0 * sin(fx_t * 2.0)), Vector2(sx + 8, -20)]), Color("d0182a"))
			tt.draw_colored_polygon(PackedVector2Array([Vector2(sx - 6, -14), Vector2(sx + 30, -22), Vector2(sx + 48, -10 + 3.0 * sin(fx_t * 2.0))]), Color("a8101f"))
			tt.draw_rect(Rect2(sx - 34, 6, 70, 12), Color(1, 1, 1, 0.95))
			tt.draw_circle(Vector2(sx + 50, -8 + 3.0 * sin(fx_t * 2.0)), 8, Color.WHITE)
		var rb := Rect2(w / 2.0 - 120, 84, 240, 32)
		tt.draw_colored_polygon(PackedVector2Array([rb.position + Vector2(-18, 5), rb.position + Vector2(0, 5), rb.position + Vector2(0, 28), rb.position + Vector2(-18, 28), rb.position + Vector2(-9, 16)]), Color("7a1820"))
		tt.draw_colored_polygon(PackedVector2Array([rb.end + Vector2(18, -27), rb.end + Vector2(0, -27), rb.end + Vector2(0, -4), rb.end + Vector2(18, -4), rb.end + Vector2(9, -16)]), Color("7a1820"))
		tt.draw_style_box(sbox(Color("c0303a"), 6, Color("f4c542"), 2), rb)
		tt.draw_string(f, Vector2(rb.position.x, rb.position.y + 23), "SINUCA  &  TRUCO", HORIZONTAL_ALIGNMENT_CENTER, rb.size.x, 18, Color.WHITE)
		# brilho que passa pelas letras de tempos em tempos
		var gt := fmod(fx_t, 5.0) / 1.1
		if gt < 1.0:
			var gx := lerpf(w / 2.0 - 205.0, w / 2.0 + 205.0, gt)
			var gy := 30.0 + 10.0 * sin(gt * PI)
			var ga := sin(gt * PI)
			var gs := 16.0 * ga
			tt.draw_circle(Vector2(gx, gy), gs * 0.9, Color(1, 0.95, 0.7, 0.25 * ga))
			tt.draw_line(Vector2(gx - gs * 1.6, gy), Vector2(gx + gs * 1.6, gy), Color(1, 1, 0.9, 0.9 * ga), 2.5)
			tt.draw_line(Vector2(gx, gy - gs * 1.6), Vector2(gx, gy + gs * 1.6), Color(1, 1, 0.9, 0.9 * ga), 2.5)
			tt.draw_circle(Vector2(gx, gy), gs * 0.25, Color(1, 1, 1, ga))
	tt.draw.connect(tf)
	hero_nodes.append(tt)
	s.add_child(tt)
	tt.anchor_left = 0.5
	tt.anchor_right = 0.5
	tt.anchor_top = 0.0
	tt.anchor_bottom = 0.0
	tt.offset_left = -300 + shift
	tt.offset_right = 300 + shift
	tt.offset_top = 104
	tt.offset_bottom = 104 + 118
	tt.pivot_offset = Vector2(300, 0)
	tt.scale = Vector2(0.84, 0.84)
	online_pill = Control.new()
	online_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	online_pill.custom_minimum_size = Vector2(240, 26)
	online_pill.draw.connect(func():
		var n: int = game.net.online_n if game.net != null else 0
		if n <= 0 or game.net == null or not game.net.server_ok:
			return
		var txt := "%d jogando agora" % n
		var f2: Font = ThemeDB.fallback_font
		var tw := f2.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 40.0
		var r := Rect2(120.0 - tw / 2.0, 0, tw, 26)
		online_pill.draw_style_box(sbox(Color(0, 0, 0, 0.45), 13, Color(0.24, 0.86, 0.52, 0.6), 1), r)
		var pul := 0.6 + 0.4 * sin(fx_t * 3.0)
		online_pill.draw_circle(r.position + Vector2(16, 13), 7, Color(0.24, 0.86, 0.52, 0.25 * pul))
		online_pill.draw_circle(r.position + Vector2(16, 13), 4, Color(0.3, 0.95, 0.55))
		online_pill.draw_string(f2, r.position + Vector2(28, 19), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.85, 1, 0.9)))
	s.add_child(online_pill)
	hero_nodes.append(online_pill)
	online_pill.anchor_left = 0.5
	online_pill.anchor_right = 0.5
	online_pill.offset_left = -120 + shift
	online_pill.offset_right = 120 + shift
	online_pill.offset_top = 210
	online_pill.offset_bottom = 236
	online_pill.visible = false  # o contador agora fica no cartão ONLINE
	# ---- MENU NOVO (organizado como jogo grande): em cima a barra com PASSE, MISSÕES, RANKING, LOJA e
	# INVENTÁRIO; no meio só os cartões grandes do que é JOGAR; embaixo AMIGOS e AJUSTES.
	var tiles := HBoxContainer.new()
	tiles.add_theme_constant_override("separation", 6)
	tiles.alignment = BoxContainer.ALIGNMENT_CENTER
	s.add_child(tiles)
	main_tiles = tiles
	tut_refs["rail"] = tiles
	pass_top_btn = top_tile("PASSE", "ticket", [Color("2ec4b0"), Color("13786c")])
	pass_top_btn.pressed.connect(show_screen.bind("passe"))
	tiles.add_child(pass_top_btn)
	mis_btn = top_tile("MISSÕES", "target", [Color("ff8a3d"), Color("b34a0c")])
	mis_btn.pressed.connect(show_screen.bind("missoes"))
	tiles.add_child(mis_btn)
	var rk := top_tile("RANKING", "stats", [Color("c084ff"), Color("7a2fc0")])
	rk.pressed.connect(show_screen.bind("ranking"))
	tiles.add_child(rk)
	var sh := top_tile("LOJA", "shop", [Color("f6c945"), Color("c98a12")])
	sh.pressed.connect(show_screen.bind("shop"))
	tiles.add_child(sh)
	var iv := top_tile("INVENTÁRIO", "inv", [Color("ff9a4a"), Color("c2541a")])
	iv.pressed.connect(show_screen.bind("inv"))
	tiles.add_child(iv)
	# cartões grandes
	var hr := HBoxContainer.new()
	hr.add_theme_constant_override("separation", 18)
	hr.alignment = BoxContainer.ALIGNMENT_CENTER
	s.add_child(hr)
	main_cards = hr
	var tex_s: Texture2D = load("res://assets/hero_sinuca.png")
	var tex_t: Texture2D = load("res://assets/hero_truco.png")
	var h1 := menu_card("SINUCA", "8 bolas  •  IA e 2 jogadores", Color("2fbf71"), func(c: Control, r: Rect2): _art_tex(c, r, tex_s))
	h1.pressed.connect(show_screen.bind("play"))
	hr.add_child(h1)
	tut_refs["sinuca"] = h1
	var h2 := menu_card("TRUCO", "paulista  •  1x1 e 2x2", Color("e5484d"), func(c: Control, r: Rect2): _art_tex(c, r, tex_t))
	h2.pressed.connect(show_screen.bind("truco"))
	hr.add_child(h2)
	tut_refs["truco"] = h2
	var h3 := menu_card("ONLINE", "jogadores do mundo todo", Color("3b8cff"), _art_online)
	h3.pressed.connect(open_online_pick)
	hr.add_child(h3)
	var h4 := menu_card("MINIJOGOS", "roleta  •  raspadinha  •  pacotes", Color("b45cff"), _art_mini)
	h4.pressed.connect(func(): show_screen("roleta" if game.can_spin() or not mini.any_free() else ("raspa" if mini.raspa_free() else "caixas")))
	hr.add_child(h4)
	spin_top_btn = h4
	var h5 := menu_card("OFERTAS", "taco do mês  •  evento", Color("f4c542"), _art_offer)
	h5.pressed.connect(func():
		game.play("click", 0.6)
		_month_refresh()
		offers_layer.visible = true
		_pop_in(offers_panel))
	hr.add_child(h5)
	offer_card = h5
	# embaixo à esquerda: AMIGOS e AJUSTES (redondos, como nos jogos grandes)
	var bl := HBoxContainer.new()
	bl.add_theme_constant_override("separation", 12)
	s.add_child(bl)
	tut_refs["nav"] = bl
	fr_btn = round_corner_btn("AMIGOS", "person", Color("2f7fd6"))
	fr_btn.pressed.connect(show_screen.bind("amigos"))
	bl.add_child(fr_btn)
	inv_btn = round_corner_btn("CONVIDAR", "gift", Color("d63c6e"))
	inv_btn.pressed.connect(open_invite)
	bl.add_child(inv_btn)
	var pf2 := round_corner_btn("PERFIL", "person", Color("16897f"))
	pf2.pressed.connect(show_screen.bind("perfil"))
	bl.add_child(pf2)
	var st2 := round_corner_btn("AJUSTES", "gear", Color("4f5d72"))
	st2.pressed.connect(show_screen.bind("settings"))
	bl.add_child(st2)
	bl.anchor_left = 0.0
	bl.anchor_top = 1.0
	bl.anchor_bottom = 1.0
	bl.offset_left = 20
	bl.offset_top = -98
	bl.offset_bottom = -12
	# ofertas (taco do mês + evento): abre por cima, com o painel que já existia
	offers_layer = Control.new()
	offers_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	offers_layer.visible = false
	s.add_child(offers_layer)
	var odim := ColorRect.new()
	odim.color = Color(0, 0.01, 0.03, 0.75)
	odim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	odim.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			offers_layer.visible = false)
	offers_layer.add_child(odim)
	var occ := CenterContainer.new()
	occ.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	occ.mouse_filter = Control.MOUSE_FILTER_IGNORE
	offers_layer.add_child(occ)
	var mc := PanelContainer.new()
	mc.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.97), 26, Color(0.96, 0.77, 0.26, 0.85), 2, 16))
	occ.add_child(mc)
	offers_panel = mc
	tut_refs["month"] = h5
	var pages := VBoxContainer.new()
	pages.add_theme_constant_override("separation", 4)
	mc.add_child(margin(pages, 12))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(348, 452)
	pages.add_child(holder)
	month_box = VBoxContainer.new()
	month_box.add_theme_constant_override("separation", 3)
	month_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(month_box)
	ev_box = VBoxContainer.new()
	ev_box.add_theme_constant_override("separation", 4)
	ev_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ev_box.visible = false
	holder.add_child(ev_box)
	promo_dots = Control.new()
	promo_dots.custom_minimum_size = Vector2(348, 18)
	promo_dots.draw.connect(func():
		if not game.event_active():
			return
		for i in 2:
			var on := i == promo_page
			promo_dots.draw_circle(Vector2(174.0 + (float(i) - 0.5) * 26.0, 9), 6.0 if on else 4.5, Color("f4c542") if on else Color(1, 1, 1, 0.35)))
	promo_dots.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			_promo_show(1 - promo_page))
	pages.add_child(promo_dots)
	var ox := mk_btn("FECHAR", 348, 46, GRAY, 18)
	ox.pressed.connect(func(): offers_layer.visible = false)
	pages.add_child(ox)
	# crédito GoScripts (canto de baixo à direita)
	var cr := Button.new()
	cr.flat = true
	cr.focus_mode = Control.FOCUS_NONE
	cr.custom_minimum_size = Vector2(230, 70)
	var ce := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus"]:
		cr.add_theme_stylebox_override(st, ce)
	var lg: Texture2D = load("res://assets/goscripts_logo.png")
	var crd := Control.new()
	crd.set_anchors_preset(Control.PRESET_FULL_RECT)
	crd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crd.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		crd.draw_texture_rect(lg, Rect2(8, 10, 70, 50), false)
		crd.draw_string(f, Vector2(84, 30), "DESENVOLVIDO POR", HORIZONTAL_ALIGNMENT_LEFT, 150, 11, Color(1, 1, 1, 0.55))
		crd.draw_string(f, Vector2(84, 52), "GoScripts", HORIZONTAL_ALIGNMENT_LEFT, 150, 22, Color("2fe6f6"))
		crd.draw_string(f, Vector2(84, 66), "goscripts.com.br", HORIZONTAL_ALIGNMENT_LEFT, 150, 11, Color(0.6, 0.95, 1.0, 0.8)))
	cr.add_child(crd)
	cr.pressed.connect(game.play.bind("click", 0.6))
	cr.pressed.connect(_open_site)
	s.add_child(cr)
	cr.anchor_left = 1.0
	cr.anchor_right = 1.0
	cr.anchor_top = 1.0
	cr.anchor_bottom = 1.0
	cr.offset_left = -246
	cr.offset_right = -16
	cr.offset_top = -82
	cr.offset_bottom = -12
	s.resized.connect(_main_layout)
	_main_layout.call_deferred()


# posições do menu novo conforme a largura da tela (20:9, 16:9, tablet)
func _main_layout() -> void:
	var s: Control = screens.get("main")
	if s == null or main_cards == null:
		return
	var vw2 := s.size.x
	# barra de cima: entre o seu perfil e a Grana
	var left := 330.0
	var right := vw2 - 620.0
	if top_pf != null and top_gpn != null and top_pf.size.x > 10.0:
		left = top_pf.position.x + top_pf.size.x + 12.0
		right = top_gpn.global_position.x - 12.0
	var room := right - left
	var tw := clampf((room - 24.0) / 5.0, 64.0, 124.0)
	for t in main_tiles.get_children():
		t.custom_minimum_size = Vector2(tw, 84)
		t.set_meta("compact", tw < 92.0)
		t.queue_redraw()
	main_tiles.position = Vector2(left + (room - (tw * 5.0 + 24.0)) / 2.0, 8)
	main_tiles.size = Vector2(tw * 5.0 + 24.0, 84)
	# cartões: 5 lado a lado, centralizados
	var cw := clampf((vw2 - 70.0 - 4.0 * 18.0) / 5.0, 190.0, 268.0)
	var chh := clampf(cw * 1.16, 230.0, 300.0)
	for c in main_cards.get_children():
		c.custom_minimum_size = Vector2(cw, chh)
		c.size = Vector2(cw, chh)
		c.pivot_offset = c.size / 2.0
	var totw := cw * 5.0 + 4.0 * 18.0
	main_cards.position = Vector2((vw2 - totw) / 2.0, 236)
	main_cards.size = Vector2(totw, chh)
	_offer_cue.call_deferred()


# taco do mês desenhado de verdade no cartão OFERTAS (com o mesmo shader da loja)
var _offer_key := ""
func _offer_cue() -> void:
	if offer_card == null:
		return
	var ac: Control = offer_card.get_child(0).get_child(0)
	var it: Dictionary = game.month_cue()
	var key := "%s_%d_%d" % [str(it.id), int(ac.size.x), int(ac.size.y)]
	if key == _offer_key or ac.size.x < 10.0:
		return
	_offer_key = key
	for ch in ac.get_children():
		ch.queue_free()
	var hold := Control.new()
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hold.size = ac.size
	ac.add_child(hold)
	var fx: Array = []
	_cue_preview(hold, it, Vector2(ac.size.x * 0.5, ac.size.y * 0.52), ac.size.x * 0.95, -22.0, 16.0, 0.7, fx)
	for n in fx:
		hero_nodes.append(n)


# bloco da barra de cima (ícone colorido + nome) com bolinha de aviso
func top_tile(text: String, kind: String, cc: Array) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(112, 84)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", sbox(Color(1, 1, 1, 0.06), 16))
	b.add_theme_stylebox_override("pressed", sbox(Color(1, 1, 1, 0.12), 16))
	var ic := Control.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func():
		var w := ic.size.x
		var compact: bool = b.get_meta("compact", false)
		var c := Vector2(w / 2.0, 32 if not compact else 40)
		ic.draw_style_box(sbox(Color(0, 0, 0, 0.35), 14), Rect2(c - Vector2(23, 20), Vector2(46, 46)))
		ic.draw_style_box(sbox(cc[1], 14), Rect2(c - Vector2(23, 23), Vector2(46, 46)))
		ic.draw_style_box(sbox(cc[0], 14), Rect2(c - Vector2(23, 23), Vector2(46, 36)))
		ic.draw_style_box(sbox(Color(1, 1, 1, 0.22), 10), Rect2(c - Vector2(19, 20), Vector2(38, 10)))
		if kind == "ticket" or kind == "target":
			ic.draw_set_transform(c, 0.0, Vector2(0.95, 0.95))
			_small_icon(ic, kind, Vector2.ZERO)
			ic.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			_glyph(ic, kind, c)
		if not compact:
			ic.draw_string(ThemeDB.fallback_font, Vector2(0, 76), text, HORIZONTAL_ALIGNMENT_CENTER, w, 13, Color(1, 1, 1, 0.92))
		var bd: String = ic.get_meta("badge", "")
		if bd != "":
			var bc := c + Vector2(22, -22)
			ic.draw_circle(bc, 11, Color("e53935"))
			ic.draw_arc(bc, 11, 0, TAU, 20, Color.WHITE, 2.0)
			ic.draw_string(ThemeDB.fallback_font, bc + Vector2(-12, 5), bd, HORIZONTAL_ALIGNMENT_CENTER, 24, 13, Color.WHITE))
	b.add_child(ic)
	b.set_meta("ic", ic)
	b.pressed.connect(game.play.bind("click", 0.6))
	return b


# botão redondo do canto (amigos/perfil/ajustes) com bolinhas de aviso
func round_corner_btn(text: String, kind: String, col: Color) -> Button:
	var b := Button.new()
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	b.custom_minimum_size = Vector2(86, 86)
	var ic := Control.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func():
		var c := Vector2(43, 34)
		ic.draw_circle(c + Vector2(0, 3), 30, Color(0, 0, 0, 0.4))
		ic.draw_circle(c, 30, col.darkened(0.25))
		ic.draw_circle(c + Vector2(0, -3), 27, col)
		ic.draw_arc(c, 30, 0, TAU, 32, col.lightened(0.45), 2.0)
		if text == "AMIGOS":
			ic.draw_set_transform(c, 0.0, Vector2(1.05, 1.05))
			_small_icon(ic, "people", Vector2.ZERO)
			ic.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		else:
			_glyph(ic, kind, c + Vector2(0, -2))
		ic.draw_string_outline(ThemeDB.fallback_font, Vector2(0, 82), text, HORIZONTAL_ALIGNMENT_CENTER, 86, 13, 4, Color(0, 0, 0, 0.6))
		ic.draw_string(ThemeDB.fallback_font, Vector2(0, 82), text, HORIZONTAL_ALIGNMENT_CENTER, 86, 13, Color.WHITE)
		var bd: String = ic.get_meta("badge", "")
		if bd != "":
			var bc := Vector2(70, 10)
			ic.draw_circle(bc, 12, Color("e53935"))
			ic.draw_arc(bc, 12, 0, TAU, 20, Color.WHITE, 2.0)
			ic.draw_string(ThemeDB.fallback_font, bc + Vector2(-12, 5), bd, HORIZONTAL_ALIGNMENT_CENTER, 24, 14, Color.WHITE)
		var b2: String = ic.get_meta("badge2", "")
		if b2 != "":
			var c2 := Vector2(16, 10)
			ic.draw_circle(c2, 12, Color("1e88e5"))
			ic.draw_arc(c2, 12, 0, TAU, 20, Color.WHITE, 2.0)
			ic.draw_string(ThemeDB.fallback_font, c2 + Vector2(-12, 5), b2, HORIZONTAL_ALIGNMENT_CENTER, 24, 14, Color.WHITE))
	b.add_child(ic)
	b.set_meta("ic", ic)
	b.button_down.connect(func(): create_tween().tween_property(b, "scale", Vector2(0.93, 0.93), 0.06))
	b.button_up.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	b.resized.connect(func(): b.pivot_offset = b.size / 2.0)
	b.pressed.connect(game.play.bind("click", 0.6))
	return b


# cartão grande do menu: arte em cima (recortada nos cantos), faixa com nome e botão
func menu_card(title: String, sub: String, col: Color, art: Callable) -> Button:
	var card := Button.new()
	card.flat = true
	card.focus_mode = Control.FOCUS_NONE
	for st2 in ["normal", "hover", "pressed", "focus"]:
		card.add_theme_stylebox_override(st2, StyleBoxEmpty.new())
	card.custom_minimum_size = Vector2(250, 290)
	card.button_down.connect(func(): create_tween().tween_property(card, "scale", Vector2(0.96, 0.96), 0.07))
	card.button_up.connect(func(): create_tween().tween_property(card, "scale", Vector2.ONE, 0.12))
	card.pressed.connect(game.play.bind("click", 0.6))
	card.draw.connect(func():
		var r := Rect2(Vector2.ZERO, card.size)
		var pul := 0.5 + 0.5 * sin(fx_t * 2.2 + float(title.length()))
		var gl := sbox(Color(0, 0, 0, 0), 24)
		gl.shadow_color = Color(col.r, col.g, col.b, 0.22 + 0.14 * pul)
		gl.shadow_size = 16
		card.draw_style_box(gl, r)
		card.draw_style_box(sbox(col.darkened(0.6), 24), r)
		var band := Rect2(0, r.size.y - 78, r.size.x, 78)
		var bsb := sbox(Color(0.02, 0.03, 0.06, 0.95), 0)
		bsb.corner_radius_bottom_left = 24
		bsb.corner_radius_bottom_right = 24
		card.draw_style_box(bsb, band)
		card.draw_line(Vector2(0, band.position.y), Vector2(r.size.x, band.position.y), col, 3.0)
		var f: Font = ThemeDB.fallback_font
		var fs := 28 if r.size.x >= 230.0 else 24
		card.draw_string(f, Vector2(18, band.position.y + 38), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 70, fs, Color.WHITE)
		card.draw_string(f, Vector2(18, band.position.y + 62), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 66, 13, Color(1, 1, 1, 0.58))
		var pc := Vector2(r.size.x - 32, band.position.y + 39)
		card.draw_circle(pc, 18, col.lightened(0.08 * pul))
		card.draw_colored_polygon(PackedVector2Array([pc + Vector2(-5, -8), pc + Vector2(8, 0), pc + Vector2(-5, 8)]), Color.WHITE)
		card.draw_style_box(sbox(Color(0, 0, 0, 0), 24, Color(col.lightened(0.4).r, col.lightened(0.4).g, col.lightened(0.4).b, 0.55 + 0.3 * pul), 2, 0), r))
	var clip := Panel.new()
	clip.add_theme_stylebox_override("panel", _top_round(24))
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(clip)
	var ac := Control.new()
	ac.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(ac)
	ac.draw.connect(func(): art.call(ac, Rect2(Vector2.ZERO, ac.size)))
	card.resized.connect(func():
		clip.position = Vector2(2, 2)
		clip.size = Vector2(card.size.x - 4, card.size.y - 80)
		ac.size = clip.size
		card.pivot_offset = card.size / 2.0)
	hero_nodes.append(card)
	hero_nodes.append(ac)
	# bolinha de aviso (minijogos grátis etc.)
	var ic := Control.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func():
		var bd: String = ic.get_meta("badge", "")
		if bd == "":
			return
		var bc := Vector2(ic.size.x - 18, 18)
		ic.draw_circle(bc, 15, Color("e53935"))
		ic.draw_arc(bc, 15, 0, TAU, 24, Color.WHITE, 2.0)
		ic.draw_string(ThemeDB.fallback_font, bc + Vector2(-15, 6), bd, HORIZONTAL_ALIGNMENT_CENTER, 30, 17, Color.WHITE))
	card.add_child(ic)
	card.set_meta("ic", ic)
	return card


# arte = imagem preenchendo o espaço sem esticar (corta as sobras) + escurecido embaixo
func _art_tex(c: Control, r: Rect2, tex: Texture2D) -> void:
	if tex == null:
		return
	var ts := tex.get_size()
	var ar := r.size.x / r.size.y
	var src := Rect2(Vector2.ZERO, ts)
	if ts.x / ts.y > ar:
		var w := ts.y * ar
		src = Rect2((ts.x - w) / 2.0, 0, w, ts.y)
	else:
		var h := ts.x / ar
		src = Rect2(0, (ts.y - h) / 2.0, ts.x, h)
	c.draw_texture_rect_region(tex, r, src)
	c.draw_polygon(PackedVector2Array([Vector2(0, r.size.y * 0.6), Vector2(r.size.x, r.size.y * 0.6), r.size, Vector2(0, r.size.y)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.03, 0.06, 0.7), Color(0.02, 0.03, 0.06, 0.7)]))


func _art_bg(c: Control, r: Rect2, col: Color) -> void:
	c.draw_rect(r, col.darkened(0.35))
	var ctr := r.get_center()
	for k in 3:
		game.tb_circle(ctr, r.size.y * (0.9 - k * 0.25), Color(col.lightened(0.3).r, col.lightened(0.3).g, col.lightened(0.3).b, 0.08), 40)
	for k in 10:
		var x := -100.0 + k * 40.0
		game.tb_line(Vector2(x, r.size.y), Vector2(x + 110, 0), Color(1, 1, 1, 0.03), 12.0)
	game.tb_flush(c)


func _art_online(c: Control, r: Rect2) -> void:
	_art_bg(c, r, Color("2a6fd6"))
	var gc := r.get_center() + Vector2(0, 4)
	var R0 := minf(r.size.x, r.size.y) * 0.32
	c.draw_circle(gc, R0 + 10, Color(0.4, 0.75, 1.0, 0.12))
	c.draw_circle(gc, R0, Color("1f6fd0"))
	c.draw_circle(gc, R0, Color(0.5, 0.85, 1.0, 0.25))
	c.draw_arc(gc, R0, 0, TAU, 40, Color("bfe6ff"), 2.5)
	c.draw_line(gc - Vector2(R0, 0), gc + Vector2(R0, 0), Color("bfe6ff"), 1.5)
	for k in 3:
		var ph := fposmod(fx_t * 0.25 + k / 3.0, 1.0)
		var wx := cos(ph * PI) * R0
		var pts := PackedVector2Array()
		for j in 17:
			var a := -PI / 2.0 + PI * j / 16.0
			pts.append(gc + Vector2(wx * cos(a), R0 * sin(a)))
		c.draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.7), 1.5)
	# jogadores em volta
	for k in 4:
		var a := fx_t * 0.4 + k * TAU / 4.0
		var pp := gc + Vector2(cos(a) * (R0 + 26), sin(a) * (R0 + 14))
		var pcol := Color("6fb4ff") if k % 2 == 0 else Color("ff7a7a")
		c.draw_circle(pp, 13, Color(0.05, 0.08, 0.14))
		c.draw_arc(pp, 13, 0, TAU, 20, pcol, 2.5)
		c.draw_circle(pp + Vector2(0, -3), 4.5, pcol)
		c.draw_colored_polygon(_arcpoly(pp + Vector2(0, 9), 7), pcol)
	var n: int = game.net.online_n if game.net != null else 0
	if n > 0:
		var t := "%d online" % n
		var f: Font = ThemeDB.fallback_font
		var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 30
		c.draw_style_box(sbox(Color(0, 0, 0, 0.55), 13, Color(0.24, 0.86, 0.52, 0.5), 1, 0), Rect2(12, 12, tw, 26))
		c.draw_circle(Vector2(25, 25), 4.5, Color("3ddc84"))
		c.draw_string(f, Vector2(34, 30), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)


func _art_mini(c: Control, r: Rect2) -> void:
	_art_bg(c, r, Color("7a3ad6"))
	var ctr := r.get_center()
	c.draw_set_transform(ctr + Vector2(-r.size.x * 0.2, -14), sin(fx_t * 0.8) * 0.4, Vector2(2.3, 2.3))
	_small_icon(c, "wheel", Vector2.ZERO)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	mini.draw_pack(c, ctr + Vector2(r.size.x * 0.24, 2 + sin(fx_t * 2.0) * 3.0), 62.0, Color("e39a1c"), "", fx_t)
	mini.icon(c, "raspa", ctr + Vector2(-4, r.size.y * 0.3), 1.3)


func _art_offer(c: Control, r: Rect2) -> void:
	var it: Dictionary = game.month_cue()
	var rc := rare_color(str(it.rare))
	_art_bg(c, r, Color("8a6a1a"))
	c.draw_circle(r.get_center(), r.size.y * 0.42, Color(rc.r, rc.g, rc.b, 0.16))
	var f: Font = ThemeDB.fallback_font
	c.draw_string(f, Vector2(0, 30), "TACO DE " + game.month_name().to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, Color("ffd35a"))
	c.draw_string(f, Vector2(0, r.size.y - 50), str(it.name), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 18, Color.WHITE)
	var ob := Rect2(r.size.x - 74, r.size.y - 40, 62, 28)
	c.draw_style_box(sbox(RED, 10, Color.WHITE, 2, 0), ob)
	c.draw_string(f, Vector2(ob.position.x, ob.position.y + 21), "-30%", HORIZONTAL_ALIGNMENT_CENTER, ob.size.x, 16, Color.WHITE)
	if game.event_active():
		c.draw_style_box(sbox(Color("c0303a"), 10, Color("f4c542"), 2, 0), Rect2(12, r.size.y - 40, 94, 28))
		c.draw_string(f, Vector2(12, r.size.y - 19), "NATAL", HORIZONTAL_ALIGNMENT_CENTER, 94, 15, Color.WHITE)


func hero_btn(title: String, sub: String, img: String, glow: Color, sz: Vector2 = Vector2(320, 268), tsz: int = 46, badge: String = "") -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = sz
	var e := StyleBoxEmpty.new()
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, e)
	b.pivot_offset = sz / 2.0
	var tex: Texture2D = load(img)
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var r := Rect2(Vector2.ZERO, c.size)
		var pul := 0.5 + 0.5 * sin(fx_t * 2.2)
		c.draw_style_box(sbox(Color(glow.r, glow.g, glow.b, 0.16 + 0.12 * pul), 34), r.grow(6))
		c.draw_style_box(sbox(Color(0, 0, 0, 0.45), 28), Rect2(r.position + Vector2(4, 10), r.size))
		c.draw_texture_rect(tex, r, false)
		var f: Font = ThemeDB.fallback_font
		c.draw_string_outline(f, Vector2(22, r.size.y - 44), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, tsz, 8, Color(0, 0, 0, 0.6))
		c.draw_string(f, Vector2(22, r.size.y - 44), title, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, tsz, Color.WHITE)
		if badge != "":
			var bw := f.get_string_size(badge, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x + 22
			c.draw_style_box(sbox(Color(0, 0, 0, 0.55), 12, glow, 2), Rect2(14, 14, bw, 28))
			c.draw_string(f, Vector2(14, 33), badge, HORIZONTAL_ALIGNMENT_CENTER, bw, 14, glow.lightened(0.4))
		c.draw_string(f, Vector2(24, r.size.y - 18), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 40, 15, Color(1, 1, 1, 0.82))
		var big := r.size.x >= 315.0
		var pr := 25.0 if big else 17.0
		var pc := Vector2(r.size.x - 42, r.size.y - 50) if big else Vector2(r.size.x - 30, 34)
		c.draw_circle(pc, pr, glow.darkened(0.2))
		c.draw_arc(pc, pr, 0, TAU, 32, Color.WHITE, 2.5)
		var ts := pr / 25.0
		c.draw_colored_polygon(PackedVector2Array([pc + Vector2(-7, -11) * ts, pc + Vector2(12, 0) * ts, pc + Vector2(-7, 11) * ts]), Color.WHITE))
	b.add_child(c)
	hero_nodes.append(c)
	var shm := ShaderMaterial.new()
	shm.shader = load("res://shaders/shine.gdshader")
	shm.set_shader_parameter("size", sz)
	shm.set_shader_parameter("offset", float(hero_nodes.size()) * 1.3)
	c.material = shm
	b.mouse_entered.connect(func(): create_tween().tween_property(b, "scale", Vector2(1.04, 1.04), 0.12))
	b.mouse_exited.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.12))
	b.button_down.connect(func(): create_tween().tween_property(b, "scale", Vector2(0.96, 0.96), 0.06))
	b.button_up.connect(func(): create_tween().tween_property(b, "scale", Vector2.ONE, 0.1))
	b.pressed.connect(game.play.bind("click", 0.6))
	return b


func rail_btn(text: String, kind: String, col: Color) -> Button:
	var b := mk_btn("", 104, 104, col, 16)
	for st in ["normal", "hover", "pressed"]:
		var sb := sbox(col if st != "pressed" else col.darkened(0.2), 52, col.lightened(0.4) if st == "normal" else Color.WHITE, 3, 10 if st != "pressed" else 2)
		b.add_theme_stylebox_override(st, sb)
	var ic := Control.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func():
		var r := Rect2(Vector2.ZERO, ic.size)
		ic.draw_circle(Vector2(52, 38), 40, Color(1, 1, 1, 0.08))
		ic.draw_set_transform(Vector2(52, 40), 0.0, Vector2(1.45, 1.45))
		_small_icon(ic, kind, Vector2.ZERO)
		ic.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		var f: Font = ThemeDB.fallback_font
		ic.draw_string_outline(f, Vector2(0, 84), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, 4, Color(0, 0, 0, 0.5))
		ic.draw_string(f, Vector2(0, 84), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color.WHITE)
		var bd: String = ic.get_meta("badge", "")
		if bd != "":
			var bc := Vector2(r.size.x - 12, 12)
			ic.draw_circle(bc, 14, Color("e53935"))
			ic.draw_arc(bc, 14, 0, TAU, 24, Color.WHITE, 2.0)
			ic.draw_string(f, bc + Vector2(-14, 6), bd, HORIZONTAL_ALIGNMENT_CENTER, 28, 16, Color.WHITE)
		# bolinha azul: quantos amigos estão online agora
		var b2: String = ic.get_meta("badge2", "")
		if b2 != "":
			var c2 := Vector2(12, 12)
			ic.draw_circle(c2, 14, Color("1e88e5"))
			ic.draw_arc(c2, 14, 0, TAU, 24, Color.WHITE, 2.0)
			ic.draw_circle(c2 + Vector2(10, 10), 5, Color("3ddc84"))
			ic.draw_arc(c2 + Vector2(10, 10), 5, 0, TAU, 16, Color.WHITE, 1.5)
			ic.draw_string(f, c2 + Vector2(-14, 6), b2, HORIZONTAL_ALIGNMENT_CENTER, 28, 16, Color.WHITE))
	b.add_child(ic)
	b.set_meta("ic", ic)
	return b


func nav_btn(text: String, kind: String) -> Button:
	var cols := {"shop": [Color("f6c945"), Color("c98a12")], "inv": [Color("ff9a4a"), Color("c2541a")], "person": [Color("5aa9ff"), Color("1f5fc0")], "stats": [Color("c084ff"), Color("7a2fc0")], "gear": [Color("9aa8bc"), Color("4f5d72")]}
	var cc: Array = cols.get(kind, [GRAY, GRAY])
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(112, 74)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", sbox(Color(1, 1, 1, 0.06), 18))
	b.add_theme_stylebox_override("pressed", sbox(Color(1, 1, 1, 0.12), 18))
	var ic := Control.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func():
		var c := Vector2(56, 28)
		# bloco colorido com brilho em cima e o desenho branco
		ic.draw_style_box(sbox(Color(0, 0, 0, 0.35), 14), Rect2(c - Vector2(22, 19), Vector2(44, 44)))
		ic.draw_style_box(sbox(cc[1], 14), Rect2(c - Vector2(22, 22), Vector2(44, 44)))
		ic.draw_style_box(sbox(cc[0], 14), Rect2(c - Vector2(22, 22), Vector2(44, 34)))
		ic.draw_style_box(sbox(Color(1, 1, 1, 0.22), 10), Rect2(c - Vector2(18, 19), Vector2(36, 10)))
		_glyph(ic, kind, c)
		ic.draw_string(ThemeDB.fallback_font, Vector2(0, 68), text, HORIZONTAL_ALIGNMENT_CENTER, 112, 13, Color(1, 1, 1, 0.92)))
	b.add_child(ic)
	b.pressed.connect(game.play.bind("click", 0.6))
	return b


# desenhos brancos simples (barra de baixo e botões redondos)
func _glyph(c: Control, kind: String, p: Vector2, col: Color = Color.WHITE, k: float = 1.0) -> void:
	var sh := Color(0, 0, 0, 0.25)
	match kind:
		"shop":
			c.draw_style_box(sbox(col, 4), Rect2(p + Vector2(-12, -6) * k, Vector2(24, 18) * k))
			c.draw_arc(p + Vector2(0, -6) * k, 7 * k, PI, TAU, 14, col, 3.0 * k)
			c.draw_circle(p + Vector2(0, 3) * k, 4 * k, sh)
		"inv":
			c.draw_style_box(sbox(col, 3), Rect2(p + Vector2(-13, -2) * k, Vector2(26, 14) * k))
			c.draw_style_box(sbox(col, 8), Rect2(p + Vector2(-13, -12) * k, Vector2(26, 9) * k))
			c.draw_rect(Rect2(p + Vector2(-3, -5) * k, Vector2(6, 7) * k), sh)
		"person":
			c.draw_circle(p + Vector2(0, -6) * k, 6.5 * k, col)
			c.draw_colored_polygon(_arcpoly(p + Vector2(0, 13) * k, 12 * k), col)
		"stats":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -12) * k, p + Vector2(10, -12) * k, p + Vector2(7, 0) * k, p + Vector2(0, 4) * k, p + Vector2(-7, 0) * k]), col)
			c.draw_arc(p + Vector2(-10, -6) * k, 5 * k, PI * 0.5, PI * 1.5, 10, col, 2.5 * k)
			c.draw_arc(p + Vector2(10, -6) * k, 5 * k, -PI * 0.5, PI * 0.5, 10, col, 2.5 * k)
			c.draw_rect(Rect2(p + Vector2(-2, 3) * k, Vector2(4, 6) * k), col)
			c.draw_style_box(sbox(col, 2), Rect2(p + Vector2(-8, 9) * k, Vector2(16, 4) * k))
		"gear":
			var teeth := PackedVector2Array()
			for i in 32:
				var a := float(i) / 32.0 * TAU
				teeth.append(p + Vector2.from_angle(a) * (13.0 if (i / 2) % 2 == 0 else 9.5) * k)
			c.draw_colored_polygon(teeth, col)
			c.draw_circle(p, 4.5 * k, sh.lightened(0.0) if col == Color.WHITE else Color(0, 0, 0, 0.4))
		"ball":
			c.draw_circle(p, 13 * k, Color("141414"))
			c.draw_circle(p, 6.5 * k, Color.WHITE)
			c.draw_string(ThemeDB.fallback_font, p + Vector2(-6, 4.5) * k, "8", HORIZONTAL_ALIGNMENT_CENTER, 12 * k, int(12 * k), Color("141414"))
		"cards":
			for j in 2:
				c.draw_set_transform(p + Vector2(-4 + j * 8, 1) * k, -0.25 + j * 0.5, Vector2.ONE)
				c.draw_style_box(sbox(Color.WHITE, 3, Color(0, 0, 0, 0.3), 1), Rect2(Vector2(-7, -10) * k, Vector2(14, 20) * k))
				c.draw_string(ThemeDB.fallback_font, Vector2(-6, 2) * k, "A" if j == 1 else "7", HORIZONTAL_ALIGNMENT_CENTER, 12 * k, int(11 * k), Color("c0303a") if j == 1 else Color("141414"))
			c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		"lobby":
			c.draw_circle(p + Vector2(-4, -5) * k, 5.5 * k, col)
			c.draw_colored_polygon(_arcpoly(p + Vector2(-4, 11) * k, 10 * k), col)
			c.draw_rect(Rect2(p + Vector2(7, -4) * k, Vector2(3, 12) * k), col)
			c.draw_rect(Rect2(p + Vector2(2.5, 0.5) * k, Vector2(12, 3) * k), col)
		"chat":
			c.draw_style_box(sbox(col, 8), Rect2(p + Vector2(-12, -10) * k, Vector2(24, 17) * k))
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-6, 6) * k, p + Vector2(0, 6) * k, p + Vector2(-8, 13) * k]), col)
			for j in 3:
				c.draw_circle(p + Vector2(-6 + j * 6, -1.5) * k, 1.8 * k, Color(0, 0, 0, 0.35))
		"x":
			c.draw_line(p + Vector2(-6, -6) * k, p + Vector2(6, 6) * k, col, 3.0 * k)
			c.draw_line(p + Vector2(6, -6) * k, p + Vector2(-6, 6) * k, col, 3.0 * k)
		"check":
			c.draw_polyline(PackedVector2Array([p + Vector2(-8, 0) * k, p + Vector2(-2, 6) * k, p + Vector2(9, -7) * k]), col, 3.5 * k)
		"copy":
			c.draw_style_box(sbox(Color(0, 0, 0, 0), 3, col, 2), Rect2(p + Vector2(-8, -6) * k, Vector2(12, 14) * k))
			c.draw_style_box(sbox(Color(0, 0, 0, 0), 3, col, 2), Rect2(p + Vector2(-3, -10) * k, Vector2(12, 14) * k))
		"trade":
			c.draw_line(p + Vector2(-10, -5) * k, p + Vector2(8, -5) * k, col, 3.0 * k)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(12, -5) * k, p + Vector2(5, -11) * k, p + Vector2(5, 1) * k]), col)
			c.draw_line(p + Vector2(10, 6) * k, p + Vector2(-8, 6) * k, col, 3.0 * k)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-12, 6) * k, p + Vector2(-5, 0) * k, p + Vector2(-5, 12) * k]), col)
		"gift":
			c.draw_style_box(sbox(col, 3), Rect2(p + Vector2(-12, -3) * k, Vector2(24, 15) * k))
			c.draw_style_box(sbox(col, 3), Rect2(p + Vector2(-14, -9) * k, Vector2(28, 7) * k))
			c.draw_rect(Rect2(p + Vector2(-2, -9) * k, Vector2(4, 21) * k), Color(0, 0, 0, 0.3))
			c.draw_arc(p + Vector2(-5, -12) * k, 4.5 * k, PI * 0.1, PI * 1.6, 10, col, 2.5 * k)
			c.draw_arc(p + Vector2(5, -12) * k, 4.5 * k, -PI * 0.6, PI * 0.9, 10, col, 2.5 * k)
		"search":
			c.draw_arc(p + Vector2(-2, -2) * k, 7 * k, 0, TAU, 20, col, 2.5 * k)
			c.draw_line(p + Vector2(3, 3) * k, p + Vector2(9, 9) * k, col, 3.0 * k)


# botão redondo com desenho e legenda (lista de amigos)
func round_btn(kind: String, col: Color, caption: String, badge: int = 0, w: float = 66.0) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(w, 64)
	b.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.add_theme_stylebox_override("hover", sbox(Color(1, 1, 1, 0.06), 16))
	b.add_theme_stylebox_override("pressed", sbox(Color(1, 1, 1, 0.12), 16))
	var ic := Control.new()
	ic.set_anchors_preset(Control.PRESET_FULL_RECT)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func():
		var c := Vector2(w / 2.0, 23)
		ic.draw_circle(c + Vector2(0, 3), 21, Color(0, 0, 0, 0.35))
		ic.draw_circle(c, 21, col.darkened(0.25))
		ic.draw_circle(c + Vector2(0, -2), 19, col)
		ic.draw_arc(c, 21, PI * 1.15, PI * 1.85, 12, Color(1, 1, 1, 0.35), 2.0)
		_glyph(ic, kind, c + Vector2(0, -1), Color.WHITE, 0.9)
		if badge > 0:
			ic.draw_circle(c + Vector2(16, -15), 10, Color("e53935"))
			ic.draw_string(ThemeDB.fallback_font, c + Vector2(6, -10), str(badge), HORIZONTAL_ALIGNMENT_CENTER, 20, 13, Color.WHITE)
		if caption != "":
			ic.draw_string(ThemeDB.fallback_font, Vector2(0, 60), caption, HORIZONTAL_ALIGNMENT_CENTER, w, 12, Color(1, 1, 1, 0.8)))
	b.add_child(ic)
	b.pressed.connect(game.play.bind("click", 0.5))
	return b


func mode_card(title: String, desc: String, icon: String, col: Color, badge: String = "") -> Button:
	var b := mk_btn("", 330, 262, col, 20)
	b.add_theme_stylebox_override("normal", sbox(Color(0.03, 0.07, 0.12, 0.93), 28, col.lightened(0.1), 3, 14))
	b.add_theme_stylebox_override("hover", sbox(Color(0.06, 0.12, 0.2, 0.96), 28, Color.WHITE, 4, 18))
	b.add_theme_stylebox_override("pressed", sbox(Color(0.02, 0.05, 0.09, 0.96), 28, col, 3, 4))
	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 8)
	b.add_child(vb)
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(0, 118)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := func():
		ic.draw_circle(Vector2(165, 58), 62, Color(col.r, col.g, col.b, 0.16))
		ic.draw_circle(Vector2(165, 58), 48, Color(col.r, col.g, col.b, 0.18))
		ic.draw_arc(Vector2(165, 58), 62, 0, TAU, 48, Color(col.r, col.g, col.b, 0.6), 2.0)
		_icon(ic, icon, 330.0, col)
	ic.draw.connect(f)
	vb.add_child(ic)
	var t := mk_lbl(title, 31, Color.WHITE, 5)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(t)
	var d := mk_lbl(desc, 19, Color(1, 1, 1, 0.78))
	d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(d)
	if badge != "":
		var pill := PanelContainer.new()
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_theme_stylebox_override("panel", sbox(Color(col.r, col.g, col.b, 0.3), 14, col.lightened(0.2), 2, 0))
		var pl := mk_lbl(badge, 14, col.lightened(0.5))
		pl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pill.add_child(margin(pl, 5))
		vb.add_child(pill)
	return b


func _icon(c: Control, kind: String, w: float, col: Color) -> void:
	var ctr := Vector2(w / 2, 52)
	if kind == "tr1" or kind == "tr2":
		var cnt := 2 if kind == "tr1" else 4
		for i in cnt:
			var a := (float(i) - (cnt - 1) / 2.0) * 0.32
			c.draw_set_transform(ctr + Vector2(0, 30), a, Vector2.ONE)
			c.draw_rect(Rect2(-20, -78, 40, 58), Color("fbfaf4"), true)
			c.draw_rect(Rect2(-20, -78, 40, 58), Color(0.1, 0.1, 0.1, 0.6), false, 1.5)
			var red := i % 2 == 0
			c.draw_string(ThemeDB.fallback_font, Vector2(-16, -60), ["3", "A", "2", "K"][i], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("c0262d") if red else Color("161616"))
			c.draw_circle(Vector2(0, -46), 7, Color("c0262d") if red else Color("161616"))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		return
	if kind == "ai":
		c.draw_rect(Rect2(ctr.x - 46, ctr.y - 34, 92, 60), Color("e9eef2"), true)
		c.draw_rect(Rect2(ctr.x - 40, ctr.y - 28, 80, 48), Color("123526"), true)
		c.draw_circle(ctr + Vector2(-12, -4), 9, Color("d12a1e"))
		c.draw_circle(ctr + Vector2(14, 6), 9, Color("f4f4ee"))
		c.draw_rect(Rect2(ctr.x - 14, ctr.y + 26, 28, 8), Color("e9eef2"), true)
		c.draw_rect(Rect2(ctr.x - 26, ctr.y + 32, 52, 6), Color("c8d0d6"), true)
	elif kind == "two":
		for sx in [-1.0, 1.0]:
			c.draw_circle(ctr + Vector2(sx * 34, -14), 17, Color("f1d3a8") if sx < 0 else Color("e0b88a"))
			c.draw_circle(ctr + Vector2(sx * 34, 34), 28, Color("2f7fd6") if sx < 0 else Color("c94444"))
		c.draw_rect(Rect2(0, 0, 0, 0), Color.WHITE)
	else:
		var cols := [Color("f2c200"), Color("1a4fb4"), Color("d12a1e"), Color("5a2a82"), Color("0b0b0b"), Color("12823f")]
		var k := 0
		for row in 3:
			for j in row + 1:
				var p := ctr + Vector2(-28 + row * 26, (j - row / 2.0) * 28 - 0)
				c.draw_circle(p, 13, cols[k % cols.size()])
				c.draw_circle(p + Vector2(-4, -4), 4, Color(1, 1, 1, 0.45))
				k += 1
		c.draw_circle(ctr + Vector2(-74, 0), 13, Color("f4f4ee"))


var opaque_screens := {}  # telas com fundo cheio: a mesa atrás não precisa ser desenhada


func add_bg(sname: String, tex_path: String, dark: float = 0.25) -> void:
	opaque_screens[sname] = true
	var scr: Control = screens[sname]
	var bg := TextureRect.new()
	bg.texture = load(tex_path)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scr.add_child(bg)
	scr.move_child(bg, 0)
	if dark > 0.0:
		var d := ColorRect.new()
		d.color = Color(0, 0, 0, dark)
		d.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		scr.add_child(d)
		scr.move_child(d, 1)


func _seg_paint(btns: Array, sel: int, cols: Array) -> void:
	# seletor estilo jogo grande: escolhido = cor cheia com brilho; os outros = vidro escuro discreto
	for k in btns.size():
		var b: Button = btns[k]
		var on := k == sel
		var col: Color = cols[k % cols.size()]
		var sb: StyleBoxFlat
		if on:
			sb = sbox(col, 16, col.lightened(0.45), 2, 6)
			sb.shadow_color = Color(col.r, col.g, col.b, 0.45)
			sb.shadow_size = 8
		else:
			sb = sbox(Color(1, 1, 1, 0.04), 16, Color(1, 1, 1, 0.16), 1, 0)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sbox(col.lightened(0.1) if on else Color(1, 1, 1, 0.09), 16, col.lightened(0.45) if on else Color(1, 1, 1, 0.3), 2 if on else 1, 6 if on else 0))
		b.add_theme_color_override("font_color", Color.WHITE if on else Color(1, 1, 1, 0.62))
		b.add_theme_color_override("font_hover_color", Color.WHITE)


# faixa escura em volta de um grupo de botões (parece um seletor só)
func _track(h: Control) -> PanelContainer:
	var pc := PanelContainer.new()
	var sb := sbox(Color(0, 0, 0, 0.35), 26, Color(1, 1, 1, 0.08), 1, 0)
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	pc.add_theme_stylebox_override("panel", sb)
	pc.add_child(h)
	return pc


func _section(t: String) -> Label:
	var l := mk_lbl(t, 13, Color("f4c542"), 2)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.draw.connect(func():
		var tw := ThemeDB.fallback_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 10.0
		var y := l.size.y * 0.55
		l.draw_line(Vector2(tw, y), Vector2(l.size.x, y), Color(0.96, 0.77, 0.26, 0.25), 1.0))
	return l


func _build_play() -> void:
	var v := mk_screen("play", 12)
	add_bg("play", "res://assets/menu_bg.jpg", 0.15)
	var hd := Control.new()
	hd.custom_minimum_size = Vector2(700, 58)
	hd.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hd.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		hd.draw_string_outline(f, Vector2(0, 50), "SINUCA", HORIZONTAL_ALIGNMENT_CENTER, 700, 54, 10, Color("3a2402"))
		hd.draw_string(f, Vector2(0, 50), "SINUCA", HORIZONTAL_ALIGNMENT_CENTER, 700, 54, Color("f7c33a")))
	v.add_child(hd)
	v.add_child(rule_row())
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var c1 := hero_btn("CONTRA A IA", "Desafie a IA GoScripts", "res://assets/mode_ai.png", Color("3ddc84"), Vector2(300, 236), 34, "GANHE MOEDAS")
	c1.pressed.connect(_start.bind(game.Mode.AI))
	var c2 := hero_btn("2 JOGADORES", "Revezando no mesmo celular", "res://assets/mode_2p.png", Color("6fb4ff"), Vector2(300, 236), 34, "DUELO LOCAL")
	c2.pressed.connect(_start.bind(game.Mode.TWO))
	var c3 := hero_btn("TREINO LIVRE", "Sem regras e sem tempo", "res://assets/mode_train.png", Color("ffd35a"), Vector2(300, 236), 34, "PRATIQUE")
	c3.pressed.connect(_start.bind(game.Mode.TRAIN))
	row.add_child(c1)
	row.add_child(c2)
	row.add_child(c3)
	# opções da partida contra a IA: dificuldade e aposta lado a lado, num painel só
	var op := PanelContainer.new()
	op.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	op.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.88), 24, Color(1, 1, 1, 0.16), 2, 10))
	v.add_child(op)
	var oh := HBoxContainer.new()
	oh.add_theme_constant_override("separation", 22)
	op.add_child(margin(oh, 10))
	var g1 := VBoxContainer.new()
	g1.add_theme_constant_override("separation", 4)
	oh.add_child(g1)
	var dh := HBoxContainer.new()
	dh.add_theme_constant_override("separation", 8)
	g1.add_child(dh)
	var dl := mk_lbl("IA", 18, Color("f4c542"), 2)
	dl.custom_minimum_size = Vector2(34, 0)
	dh.add_child(dl)
	var names := ["★ FÁCIL", "★★ MÉDIO", "★★★ DIFÍCIL"]
	diff_btns.clear()
	for i in 3:
		var b := mk_btn(names[i], 146, 44, GRAY, 17)
		b.pressed.connect(_set_diff.bind(i))
		diff_btns.append(b)
		dh.add_child(b)
	diff_desc = mk_lbl("", 14, Color(1, 1, 1, 0.7))
	g1.add_child(diff_desc)
	var sep := ColorRect.new()
	sep.color = Color(1, 1, 1, 0.12)
	sep.custom_minimum_size = Vector2(2, 70)
	oh.add_child(sep)
	var g2 := VBoxContainer.new()
	g2.add_theme_constant_override("separation", 4)
	oh.add_child(g2)
	var shh := HBoxContainer.new()
	shh.add_theme_constant_override("separation", 8)
	g2.add_child(shh)
	var sl := mk_lbl("APOSTA", 18, Color("f4c542"), 2)
	shh.add_child(sl)
	shh.add_child(stake_row("bet_ai", game.AI_STAKES))
	bet_hint_ai = mk_lbl("", 14, Color("ffe08a"), 2)
	g2.add_child(bet_hint_ai)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 18)
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(brow)
	var back := mk_btn("◀  VOLTAR", 200, 60, GRAY, 24)
	back.pressed.connect(show_screen.bind("main"))
	brow.add_child(back)
	var onl := icon_btn("JOGAR ONLINE  •  1x1 OU 2x2", "globe", Color("1f6fd0"), 440)
	onl.custom_minimum_size = Vector2(440, 60)
	onl.pressed.connect(open_online_pick.bind("sinuca"))
	brow.add_child(onl)
	_set_diff(diff_sel)


# escolha da regra da sinuca: três abas com ícone (Clássica, Regra de Bar, Bola Cantada)
# e uma linha só embaixo explicando a regra escolhida
var rule_desc: Label
func rule_row(compact: bool = false) -> Control:
	var pc := PanelContainer.new()
	pc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pc.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.88), 24, Color(1, 1, 1, 0.16), 2, 10))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	pc.add_child(margin(vb, 10))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	var lb := mk_lbl("REGRA", 18, Color("f4c542"), 2)
	lb.custom_minimum_size = Vector2(70, 0)
	hb.add_child(lb)
	var short := {"classic": "CLÁSSICA", "bar": "DE BAR", "cantada": "BOLA CANTADA"}
	for r in game.RULES:
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(230, 50)
		b.text = ""
		var rr := str(r)
		var ic := Control.new()
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ic.position = Vector2(14, 9)
		ic.size = Vector2(32, 32)
		ic.draw.connect(_rule_icon.bind(ic, rr))
		b.add_child(ic)
		var t := mk_lbl(str(short[rr]), 19, Color.WHITE, 3)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.position = Vector2(52, 0)
		t.size = Vector2(170, 50)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		b.add_child(t)
		b.pressed.connect(_set_rule.bind(r))
		rule_cards.append({"r": r, "b": b})
		hb.add_child(b)
	rule_desc = mk_lbl("", 15, Color(1, 1, 1, 0.82), 2)
	vb.add_child(rule_desc)
	call_deferred("_paint_rules")
	return pc


# ícones desenhados: bola 8 (clássica), copo de chope (bar), alvo na caçapa (cantada)
func _rule_icon(c: Control, r: String) -> void:
	var ctr := Vector2(16, 16)
	match r:
		"classic":
			c.draw_circle(ctr + Vector2(1, 2), 14, Color(0, 0, 0, 0.35))
			c.draw_circle(ctr, 14, Color("111111"))
			c.draw_circle(ctr, 6.5, Color.WHITE)
			c.draw_string(ThemeDB.fallback_font, ctr + Vector2(-6, 4.5), "8", HORIZONTAL_ALIGNMENT_CENTER, 12, 12, Color.BLACK)
			c.draw_circle(ctr + Vector2(-5, -6), 3, Color(1, 1, 1, 0.35))
		"bar":
			var body := Rect2(6, 8, 16, 21)
			c.draw_rect(body, Color("f2a81d"))
			c.draw_rect(Rect2(6, 4, 16, 7), Color("fff6dc"))
			c.draw_circle(Vector2(9, 5), 3.2, Color("fff6dc"))
			c.draw_circle(Vector2(19, 5), 3.2, Color("fff6dc"))
			c.draw_arc(Vector2(23, 18), 5.5, -PI / 2.0, PI / 2.0, 12, Color("fff6dc"), 2.6)
			c.draw_line(Vector2(11, 14), Vector2(11, 26), Color(1, 1, 1, 0.35), 2.0)
		"cantada":
			c.draw_circle(ctr, 14, Color("e5484d"))
			c.draw_circle(ctr, 10, Color.WHITE)
			c.draw_circle(ctr, 6, Color("e5484d"))
			c.draw_circle(ctr, 2.5, Color.WHITE)


func _set_rule(r: String) -> void:
	game.save["rule"] = r
	game.write_save()
	if game.net != null:
		game.net.send_rule()
	game.play("click", 0.6)
	_paint_rules()


func _paint_rules() -> void:
	var cur := str(game.save.get("rule", "classic"))
	var cols := {"classic": Color("1f8f4e"), "bar": Color("b5651d"), "cantada": Color("2e6fd8")}
	for e in rule_cards:
		var b: Button = e.b
		if not is_instance_valid(b):
			continue
		_seg_paint([b], 0 if str(e.r) == cur else -1, [cols[e.r]])
	if rule_desc != null and is_instance_valid(rule_desc):
		var info: Array = RULE_INFO.get(cur, RULE_INFO["classic"])
		rule_desc.text = str(info[1])
		rule_desc.add_theme_color_override("font_color", (cols.get(cur, Color.WHITE) as Color).lightened(0.55))


func _build_online() -> void:
	var v := mk_screen("online", 10)
	add_bg("online", "res://assets/menu_bg.jpg", 0.2)
	online_bg_truco = TextureRect.new()
	online_bg_truco.texture = load("res://assets/menu_bg.jpg")
	online_bg_truco.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	online_bg_truco.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	online_bg_truco.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	online_bg_truco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	online_bg_truco.modulate = Color(1.0, 0.42, 0.42)
	screens["online"].add_child(online_bg_truco)
	screens["online"].move_child(online_bg_truco, 1)
	var hd := Control.new()
	hd.custom_minimum_size = Vector2(700, 58)
	hd.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		hd.draw_string_outline(f, Vector2(0, 44), "JOGAR ONLINE", HORIZONTAL_ALIGNMENT_CENTER, 700, 44, 10, Color("3a2402"))
		hd.draw_string(f, Vector2(0, 44), "JOGAR ONLINE", HORIZONTAL_ALIGNMENT_CENTER, 700, 44, Color("f7c33a")))
	v.add_child(hd)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(body)
	# ---- coluna de opções
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.88), 26, Color(1, 1, 1, 0.18), 2, 12))
	body.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 5)
	lv.alignment = BoxContainer.ALIGNMENT_CENTER
	lp.add_child(margin(lv, 14))
	lv.add_child(_section("JOGO"))
	var gs := HBoxContainer.new()
	gs.add_theme_constant_override("separation", 10)
	lv.add_child(_track(gs))
	for k in [["sinuca", "SINUCA"], ["truco", "TRUCO"]]:
		var gb := mk_btn(k[1], 186, 44, GRAY, 20)
		gb.pressed.connect(_online_game.bind(k[0]))
		online_game_btns[k[0]] = gb
		gs.add_child(gb)
	lv.add_child(_section("MESA"))
	var ts := HBoxContainer.new()
	ts.add_theme_constant_override("separation", 10)
	lv.add_child(_track(ts))
	for k in [[false, "1 CONTRA 1"], [true, "2 CONTRA 2"]]:
		var tb := mk_btn(k[1], 186, 44, GRAY, 19)
		tb.pressed.connect(_online_team.bind(k[0]))
		team_btns[k[0]] = tb
		ts.add_child(tb)
	# regra da sinuca (vale para salas e convites com amigos; partida rápida é sempre a clássica)
	rule_online_box = VBoxContainer.new()
	rule_online_box.add_theme_constant_override("separation", 4)
	lv.add_child(rule_online_box)
	rule_online_box.add_child(_section("REGRA  (SÓ COM AMIGOS)"))
	var rs := HBoxContainer.new()
	rs.add_theme_constant_override("separation", 8)
	rule_online_box.add_child(_track(rs))
	for r in game.RULES:
		var rb := mk_btn({"classic": "CLÁSSICA", "bar": "DE BAR", "cantada": "CANTADA"}[r], 122, 38, GRAY, 16)
		rb.pressed.connect(_set_rule.bind(r))
		rule_cards.append({"r": r, "b": rb})
		rs.add_child(rb)
	call_deferred("_paint_rules")
	# conexão: o normal é internet; o Wi-Fi (sem internet) fica num link discreto lá embaixo
	var cs := HBoxContainer.new()
	cs.add_theme_constant_override("separation", 10)
	var cst := _track(cs)
	cst.visible = false
	lv.add_child(cst)
	for k in [["world", "INTERNET"], ["lan", "MESMO WI-FI"]]:
		var mb := mk_btn(k[1], 186, 44, GRAY, 18)
		mb.pressed.connect(_online_mode.bind(k[0]))
		online_mode_btns[k[0]] = mb
		cs.add_child(mb)
	var lbr := HBoxContainer.new()
	lbr.add_theme_constant_override("separation", 10)
	lv.add_child(lbr)
	lobby_btn = mk_btn("CRIAR LOBBY", 186, 46, Color("8e44ad"), 18)
	lobby_btn.pressed.connect(func(): lobby_create_ask(""))
	lbr.add_child(lobby_btn)
	tour_btn = mk_btn("CRIAR TORNEIO", 186, 46, Color("c0392b"), 18)
	tour_btn.pressed.connect(tour_create_ask)
	lbr.add_child(tour_btn)
	var fb := icon_btn("AMIGOS  •  CONVIDAR", "people", Color("16897f"), 390)
	fb.custom_minimum_size = Vector2(382, 46)
	fb.pressed.connect(show_screen.bind("amigos"))
	lv.add_child(fb)
	lv.add_child(_section("APOSTA (MOEDAS)"))
	lv.add_child(stake_row("bet_on", game.STAKES))
	bet_hint_on = mk_lbl("", 15, Color("ffe066"), 2)
	bet_hint_on.custom_minimum_size = Vector2(390, 0)
	bet_hint_on.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(bet_hint_on)
	wifi_link = Button.new()
	wifi_link.flat = true
	wifi_link.focus_mode = Control.FOCUS_NONE
	wifi_link.add_theme_font_size_override("font_size", 15)
	wifi_link.add_theme_color_override("font_color", Color(0.6, 0.85, 1.0, 0.85))
	wifi_link.add_theme_color_override("font_hover_color", Color(0.8, 0.95, 1.0))
	wifi_link.text = "Sem internet? Jogue no mesmo Wi-Fi  ›"
	wifi_link.pressed.connect(func(): _online_mode("world" if online_mode == "lan" else "lan"))
	lv.add_child(wifi_link)
	# ---- painel de busca
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.9), 26, Color("5aa9ff"), 3, 14))
	body.add_child(rp)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 8)
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	rp.add_child(margin(pv, 16))
	radar = Control.new()
	radar.custom_minimum_size = Vector2(620, 330)
	radar.draw.connect(_draw_seats)
	pv.add_child(radar)
	lobby_info = HBoxContainer.new()
	lobby_info.add_theme_constant_override("separation", 8)
	lobby_info.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(lobby_info)
	lobby_row = HBoxContainer.new()
	lobby_row.add_theme_constant_override("separation", 8)
	lobby_row.alignment = BoxContainer.ALIGNMENT_CENTER
	lobby_row.custom_minimum_size = Vector2(600, 38)
	pv.add_child(lobby_row)
	online_lbl = mk_lbl("", 16, Color(1, 1, 1, 0.85), 3)
	online_lbl.custom_minimum_size = Vector2(600, 40)
	online_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(online_lbl)
	var sbr := HBoxContainer.new()
	sbr.add_theme_constant_override("separation", 12)
	sbr.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(sbr)
	search_btn = mk_btn("CANCELAR BUSCA", 300, 54, RED, 22)
	search_btn.pressed.connect(_online_toggle_search)
	sbr.add_child(search_btn)
	start_btn = mk_btn("JOGAR AGORA", 300, 54, Color("e67e22"), 22)
	start_btn.pressed.connect(func():
		game.net.world_send({"t": "lstart"})
		online_status("Sorteando a chave do torneio..." if bool(lobby.get("tour", false)) else "Montando a mesa com seu lobby..."))
	start_btn.visible = false
	sbr.add_child(start_btn)
	# ---- código de sala (só no Wi-Fi)
	var mr := HBoxContainer.new()
	mr.add_theme_constant_override("separation", 10)
	mr.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(mr)
	code_row = mr
	mr.add_child(mk_lbl("Não achou? Use código:", 17, Color(1, 1, 1, 0.75), 2))
	var hb := mk_btn("CRIAR SALA", 170, 50, GREEN, 20)
	hb.pressed.connect(_online_host)
	mr.add_child(hb)
	online_code = mk_lbl("", 26, Color("ffe066"), 4)
	mr.add_child(online_code)
	online_edit = LineEdit.new()
	online_edit.placeholder_text = "código ou IP"
	online_edit.custom_minimum_size = Vector2(200, 50)
	online_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	online_edit.add_theme_font_size_override("font_size", 22)
	online_edit.add_theme_stylebox_override("normal", sbox(Color(0.02, 0.05, 0.09, 0.95), 14, Color(1, 1, 1, 0.35), 2, 0))
	online_edit.add_theme_stylebox_override("focus", sbox(Color(0.02, 0.05, 0.09, 0.95), 14, Color("5aa9ff"), 3, 0))
	mr.add_child(online_edit)
	var jb := mk_btn("ENTRAR", 130, 50, BLUE, 20)
	jb.pressed.connect(_online_join)
	mr.add_child(jb)
	var back := mk_btn("◀  VOLTAR", 220, 50, GRAY, 22)
	back.pressed.connect(_online_back)
	v.add_child(back)


var wifi_link: Button
var online_bg_truco: TextureRect
var wait_have := 1
var wait_need := 2
var wait_left := -1.0
var _last_busy := false
var lobby := {}
var lobby_row: HBoxContainer
var start_btn: Button
var lobby_btn: Button
var tour_btn: Button
var tour_canvas: Control
var tour_info: Label
var tour_leave_btn: Button
var lobby_invite_after := ""


# antes de criar o lobby: qual jogo e quantos jogadores
func lobby_create_ask(invite_code: String) -> void:
	close_modal()
	var sel := {"g": game.net_game, "four": true}
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.65)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.03, 0.05, 0.1, 0.97), 28, Color("b07cff"), 3, 24))
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(margin(vb, 26))
	vb.add_child(mk_lbl("CRIAR LOBBY DE AMIGOS", 34, Color("f4c542"), 6))
	vb.add_child(mk_lbl("Monte a mesa com seus amigos e jogue quando quiser.", 18, Color(1, 1, 1, 0.75), 2))
	vb.add_child(_section("QUAL JOGO?"))
	var gr := HBoxContainer.new()
	gr.add_theme_constant_override("separation", 12)
	gr.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(gr)
	var gb := []
	for k in [["sinuca", "SINUCA"], ["truco", "TRUCO"]]:
		var b := mk_btn(k[1], 220, 64, GRAY, 26)
		gr.add_child(b)
		gb.append(b)
	vb.add_child(_section("QUANTOS JOGADORES?"))
	var tr := HBoxContainer.new()
	tr.add_theme_constant_override("separation", 12)
	tr.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(tr)
	var tb := []
	for k in [[false, "1 CONTRA 1"], [true, "2 CONTRA 2"]]:
		var b2 := mk_btn(k[1], 220, 64, GRAY, 22)
		tr.add_child(b2)
		tb.append(b2)
	var paint := func():
		_seg_paint(gb, 0 if sel.g == "sinuca" else 1, [GREEN, Color("b8323a")])
		_seg_paint(tb, 1 if sel.four else 0, [Color("e67e22")])
	for i in 2:
		gb[i].pressed.connect(func():
			sel.g = "sinuca" if i == 0 else "truco"
			paint.call())
		tb[i].pressed.connect(func():
			sel.four = i == 1
			paint.call())
	paint.call()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	var ok := mk_btn("CRIAR LOBBY", 240, 64, GREEN, 24)
	ok.pressed.connect(func():
		close_modal()
		if not game.net.server_ok:
			game.net.connect_server()
			say("Conectando ao servidor... tente de novo em alguns segundos.")
			return
		game.net.stop_search()
		game.net.world_cancel()
		game.net_game = str(sel.g)
		game.net_team = bool(sel.four)
		online_mode = "world"
		lobby_invite_after = invite_code
		game.net.world_send({"t": "lcreate", "game": sel.g, "four": sel.four, "stake": int(game.save.get("bet_on", 0))}))
	row.add_child(ok)
	var no := mk_btn("CANCELAR", 200, 64, GRAY, 22)
	no.pressed.connect(close_modal)
	row.add_child(no)

var _keep_search := false


func in_lobby() -> bool:
	return (lobby.get("members", []) as Array).size() >= 1 and str(lobby.get("leader", "")) != ""


func lobby_leader() -> bool:
	return in_lobby() and str(lobby.get("leader", "")) == game.my_code()


# o servidor manda o estado do lobby (amigos juntos procurando mesa)
func lobby_update(m: Dictionary) -> void:
	var was := in_lobby()
	lobby = m
	var msg := str(m.get("msg", ""))
	if not in_lobby():
		lobby = {}
		if was:
			game.net.pending_queue = ""
			game.net.queued = false
			if msg != "":
				say(msg)
			if cur == "online":
				online_status((msg + " Toque em PROCURAR OPONENTE para jogar sozinho.") if msg != "" else "Você saiu do lobby.")
		_lobby_paint()
		_online_btn_refresh()
		return
	if game.tour_active() or cur == "torneio":
		return
	# no meio de uma partida: só guarda o lobby (volta para ele quando a partida acabar)
	if game.net.active or (truco_node != null and is_instance_valid(truco_node)) or (game.mode == game.Mode.ONLINE and game.st != game.St.MENU):
		return
	game.net_game = str(m.get("game", "sinuca"))
	game.net_team = bool(m.get("four", true))
	_stake_paint("bet_on")
	if not lobby_leader():
		game.net.pending_queue = ""
		game.net.queued = false
	elif not bool(m.get("searching", false)):
		game.net.pending_queue = ""
		game.net.queued = false
	if cur != "online":
		if truco_node != null and is_instance_valid(truco_node):
			return
		online_mode = "world"
		_keep_search = true
		show_screen("online")
		_keep_search = false
	_online_paint_opts()
	_lobby_paint()
	if msg != "":
		say(msg)
	if lobby_invite_after != "" and lobby_leader():
		var code := lobby_invite_after
		lobby_invite_after = ""
		game.net.world_send({"t": "invite", "code": code, "game": game.net_game, "lobby": true})
	if bool(m.get("tour", false)):
		var nm: int = (m.members as Array).size()
		var fee := int(m.get("stake", 0))
		var ft := "sem inscrição" if fee <= 0 else "inscrição %d  •  o campeão leva %d + bônus" % [fee, fee * nm]
		if lobby_leader():
			online_status("TORNEIO de %s: %d de 8 jogadores (mínimo 3)  •  %s. Chame em AMIGOS • LOBBY +." % ["TRUCO" if game.net_game == "truco" else "SINUCA", nm, ft])
		else:
			online_status("Você está no TORNEIO de %s (%d jogadores)  •  %s. Esperando o dono começar." % [_lobby_name(str(m.leader)), nm, ft])
		_online_btn_refresh()
		return
	if lobby_leader():
		if bool(m.get("searching", false)):
			online_status("Lobby pronto! Procurando adversários... a IA completa se demorar.")
		elif (m.members as Array).size() < 2:
			online_status("Sala criada! Convide seus amigos pelo botão AMIGOS.")
		elif game.net_team:
			online_status("%d no lobby. Toque no nome (⇄) para trocar de time. JOGAR AGORA começa já (a IA completa)." % (m.members as Array).size())
		else:
			online_status("Toque em JOGAR 1x1 para jogar contra seu amigo.")
	else:
		online_status("Você está no lobby de %s. %s" % [_lobby_name(str(m.leader)), "Procurando adversários..." if bool(m.get("searching", false)) else "Esperando o dono começar a partida."])
	_online_btn_refresh()


var update_seen := false


# o servidor diz qual é a versão mais nova; se for maior que a nossa, oferece baixar
func check_update(info: Dictionary) -> void:
	if OS.has_feature("store"):
		return  # versão da Play Store: quem atualiza é a própria loja
	var nv: int = int(info.get("versao", 0))
	if nv <= game.APP_VERSION or update_seen or str(info.get("url", "")) == "":
		return
	if game.net.active or (truco_node != null and is_instance_valid(truco_node)) or game.st != game.St.MENU:
		return  # não atrapalha no meio de uma partida; aparece na próxima vez que conectar
	update_seen = true
	# baixa direto do GitHub (não gasta o tráfego do servidor); o servidor fica de reserva
	upd_alt = str(info.url)
	show_update(nv, str(info.get("apk", info.url)), str(info.get("notas", "")))


# versão da Play Store com atualização: botão abre a tela de atualizar da própria Play (sem sair do jogo)
var _store_upd_pending := -1
func show_store_update(vc: int) -> void:
	if has_modal() or game.st != game.St.MENU or (game.trade != null and game.trade.is_open()):
		# ocupado: mostra quando voltar ao menu
		_store_upd_pending = vc
		return
	_store_upd_pending = -1
	confirm("ATUALIZAÇÃO DISPONÍVEL!", "Tem uma versão nova do Sinucou na Play Store.\nAtualize para jogar online com todo mundo e ver as novidades.\n(seus tacos, moedas e amigos continuam)", "ATUALIZAR", func():
		close_modal()
		Engine.get_singleton("SinucouGoogle").call("startUpdate"), "DEPOIS", close_modal)


func show_update(nv: int, url: String, notas: String) -> void:
	close_modal()
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.72)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.03, 0.05, 0.1, 0.97), 28, Color("3ddc84"), 3, 24))
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(margin(vb, 24))
	vb.add_child(mk_lbl("NOVA VERSÃO DO SINUCOU!", 36, Color("3ddc84"), 8))
	if notas != "":
		var nl := mk_lbl(notas, 18, Color(1, 1, 1, 0.85), 2)
		nl.custom_minimum_size = Vector2(640, 0)
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(nl)
	var steps := PanelContainer.new()
	steps.add_theme_stylebox_override("panel", sbox(Color(1, 1, 1, 0.05), 16, Color(1, 1, 1, 0.15), 1, 0))
	vb.add_child(steps)
	var sl := mk_lbl("1.  Toque em ATUALIZAR AGORA e espere a barra encher\n2.  Se o Android pedir, permita o Sinucou \"instalar apps\" e volte\n3.  Toque em ATUALIZAR na tela do Android\n     (seus tacos, moedas e amigos continuam)", 17, Color.WHITE, 2)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	steps.add_child(margin(sl, 14))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	upd_bar = ProgressBar.new()
	upd_bar.custom_minimum_size = Vector2(600, 26)
	upd_bar.show_percentage = true
	upd_bar.visible = false
	upd_bar.add_theme_stylebox_override("background", sbox(Color(0, 0, 0, 0.55), 10))
	upd_bar.add_theme_stylebox_override("fill", sbox(GREEN, 10))
	upd_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(upd_bar)
	upd_lbl = mk_lbl("", 16, Color(1, 1, 1, 0.75), 2)
	vb.add_child(upd_lbl)
	var ok := mk_btn("ATUALIZAR AGORA", 300, 64, GREEN, 24)
	ok.pressed.connect(func():
		ok.disabled = true
		_update_download(url))
	row.add_child(ok)
	var web := mk_btn("PELO NAVEGADOR", 220, 64, BLUE, 18)
	web.pressed.connect(func(): OS.shell_open(url))
	row.add_child(web)
	var no := mk_btn("DEPOIS", 160, 64, GRAY, 22)
	no.pressed.connect(func():
		if upd_req != null:
			upd_req.cancel_request()
			upd_req.queue_free()
			upd_req = null
		close_modal())
	row.add_child(no)


var upd_req: HTTPRequest
var upd_bar: ProgressBar
var upd_lbl: Label
const UPD_FILE := "user://update.apk"
var upd_try := 0
var upd_alt := ""


# baixa o APK novo dentro do próprio jogo e abre a instalação do Android
func _update_download(url: String) -> void:
	if upd_req != null:
		upd_req.queue_free()
	upd_req = HTTPRequest.new()
	upd_req.download_file = UPD_FILE
	upd_req.max_redirects = 10
	upd_req.timeout = 600.0
	# sem pedir compactado: o GitHub dava erro 504 tentando compactar o APK inteiro na hora
	upd_req.accept_gzip = false
	upd_req.use_threads = true
	add_child(upd_req)
	upd_req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray):
		var rq := upd_req
		upd_req = null
		if rq != null:
			rq.queue_free()
		if result != HTTPRequest.RESULT_SUCCESS or code != 200:
			if upd_try < 3 and upd_lbl != null and is_instance_valid(upd_lbl):
				upd_try += 1
				# GitHub falhou: tenta pelo servidor do jogo
				var nxt := url
				if upd_alt != "" and upd_alt != url:
					nxt = upd_alt
				upd_lbl.text = "Tentando de novo (%d/3)..." % upd_try
				get_tree().create_timer(2.0).timeout.connect(func(): _update_download(nxt))
				return
			if upd_lbl != null and is_instance_valid(upd_lbl):
				upd_lbl.text = "Não consegui baixar (erro %d/%d). Toque em PELO NAVEGADOR." % [result, code]
			return
		if upd_bar != null and is_instance_valid(upd_bar):
			upd_bar.value = 100
		if upd_lbl != null and is_instance_valid(upd_lbl):
			upd_lbl.text = "Pronto! Abrindo a instalação..."
		var path := ProjectSettings.globalize_path(UPD_FILE)
		if OS.get_cmdline_user_args().has("--updtest"):
			print("UPDTEST baixou ", FileAccess.get_file_as_bytes(UPD_FILE).size(), " bytes em ", path)
			return
		OS.shell_open(path))
	var err := upd_req.request(url, PackedStringArray(["User-Agent: Sinucou/" + str(game.APP_VERSION), "Accept: */*"]))
	if err != OK:
		upd_lbl.text = "Não consegui começar o download. Tente PELO NAVEGADOR."
		return
	upd_bar.visible = true
	upd_bar.value = 0
	upd_lbl.text = "Baixando..."


# fim da partida com lobby: volta todo mundo para a tela do lobby
func back_to_lobby() -> void:
	game.net_game = str(lobby.get("game", "sinuca"))
	game.net_team = bool(lobby.get("four", true))
	online_mode = "world"
	_keep_search = true
	show_screen("online")
	_keep_search = false
	lobby_update(lobby.duplicate())


func _lobby_name(code: String) -> String:
	for o in lobby.get("members", []):
		if str(o.code) == code:
			return str(o.name)
	return "amigo"


func _pill(txt: String, col: Color, border: Color = Color(1, 1, 1, 0.25)) -> Control:
	var pc := PanelContainer.new()
	pc.add_theme_stylebox_override("panel", sbox(col, 14, border, 2, 0))
	var l := mk_lbl(txt, 15, Color.WHITE, 2)
	pc.add_child(margin(l, 5))
	return pc


func _lobby_info_paint() -> void:
	if lobby_info == null:
		return
	for ch in lobby_info.get_children():
		ch.queue_free()
	lobby_info.visible = in_lobby()
	if not in_lobby():
		return
	var is_t: bool = bool(lobby.get("tour", false))
	var gname := "Truco" if str(lobby.get("game", "")) == "truco" else "Sinuca"
	var mesa := "Torneio" if is_t else ("2x2" if bool(lobby.get("four", true)) else "1x1")
	var parts: Array = ["SALA DE AMIGOS", gname, mesa]
	if gname == "Sinuca" and not is_t:
		parts.append({"classic": "Clássica", "bar": "De bar", "cantada": "Cantada"}.get(str(lobby.get("rule", "classic")), "Clássica"))
	var stv := int(lobby.get("stake", 0))
	parts.append("sem aposta" if stv <= 0 else "aposta %d" % stv)
	lobby_info.add_child(mk_lbl("  •  ".join(parts), 15, Color("c9b3ff"), 2))


func _lobby_paint() -> void:
	_lobby_info_paint()
	if lobby_row == null:
		return
	for ch in lobby_row.get_children():
		ch.queue_free()
	var lock: bool = in_lobby() and not lobby_leader()
	for d in [online_game_btns, team_btns, online_mode_btns]:
		for b in d.values():
			(b as Control).modulate = Color(1, 1, 1, 0.45) if lock else Color.WHITE
	lobby_row.visible = in_lobby()
	if not in_lobby():
		return
	var is_t: bool = bool(lobby.get("tour", false))
	for o in lobby.members:
		var lead: bool = str(o.code) == str(lobby.leader)
		var me: bool = str(o.code) == game.my_code()
		var nm := str(o.name)
		var mx := 6 if is_t and (lobby.members as Array).size() > 4 else 12
		if nm.length() > mx:
			nm = nm.substr(0, mx - 1) + "…"
		var four_l: bool = bool(lobby.get("four", true)) and not is_t
		var my_t := 0
		for o2 in lobby.members:
			if str(o2.code) == game.my_code():
				my_t = int(o2.get("team", 0))
		var same: bool = int(o.get("team", 0)) == my_t
		var ccol: Color = (Color("1d5c9e") if same else Color("a83232")) if four_l else Color("16897f")
		var txt: String = ("♛ " if lead else "") + (nm + " (você)" if me else nm)
		var oc := str(o.code)
		var onm := str(o.name)
		var fr_mark: String = "" if me or _has("friends", oc) or mx < 12 else "  +"
		if me:
			var chip := PanelContainer.new()
			chip.add_theme_stylebox_override("panel", sbox(ccol, 14, Color("ffe066") if lead else Color(1, 1, 1, 0.3), 2, 0))
			chip.add_child(margin(mk_lbl(txt, 15, Color.WHITE, 2), 6))
			lobby_row.add_child(chip)
		else:
			# tocar no nome abre o perfil (estatísticas) e dá para pedir amizade
			var nb := mk_btn(txt + fr_mark, 0, 36, ccol, 15)
			nb.add_theme_stylebox_override("normal", sbox(ccol, 14, Color("ffe066") if lead else Color(1, 1, 1, 0.3), 2, 6))
			nb.pressed.connect(func(): open_player(oc, onm))
			lobby_row.add_child(nb)
		if lobby_leader() and four_l and not lead:
			# o dono toca no ⇄ para mudar o amigo de time
			var cb := mk_btn("⇄", 44, 36, ccol.darkened(0.25), 17)
			cb.pressed.connect(func(): game.net.world_send({"t": "lteam", "code": oc}))
			lobby_row.add_child(cb)
	if lobby_leader():
		var lv := mk_btn("SAIR", 90, 36, Color("7a2a2a"), 15)
		lv.pressed.connect(_lobby_leave)
		lobby_row.add_child(lv)


func _lobby_leave() -> void:
	if in_lobby():
		game.net.world_send({"t": "lleave"})
	lobby = {}
	game.net.pending_queue = ""
	game.net.queued = false
	_lobby_paint()
	_online_btn_refresh()
	online_status("Você saiu do lobby.")


func _lobby_locked() -> bool:
	if in_lobby() and not lobby_leader():
		say("No lobby, quem escolhe o jogo e a mesa é o líder (♛).")
		return true
	return false


# pinta os botões de jogo/mesa/conexão conforme o estado atual (sem iniciar busca)
func _online_paint_opts() -> void:
	if online_bg_truco != null:
		online_bg_truco.visible = game.net_game == "truco"
	_team_paint()
	_seg_paint([online_game_btns["sinuca"], online_game_btns["truco"]], 0 if game.net_game == "sinuca" else 1, [GREEN, Color("b8323a")])
	var mk: Array = online_mode_btns.keys()
	var mb: Array = []
	for k in mk:
		mb.append(online_mode_btns[k])
	if not mb.is_empty():
		_seg_paint(mb, maxi(0, mk.find(online_mode)), [BLUE])
	if code_row != null:
		code_row.visible = online_mode == "lan"


func online_wait(have: int, need: int, left_ms: int) -> void:
	wait_have = have
	wait_need = need
	wait_left = float(left_ms) / 1000.0 if left_ms >= 0 else -1.0
	if need == 4:
		if wait_left >= 0.0:
			online_status("Achamos %d de 4 jogadores." % have)
		else:
			online_status("Esperando mais 1 jogador para começar (a IA completa o resto)...")


# mesa com os lugares: mostra quem já entrou e quanto falta para a IA completar
func _draw_seats() -> void:
	var r := Rect2(Vector2.ZERO, radar.size)
	var c := r.get_center() + Vector2(0, -6)
	var f: Font = ThemeDB.fallback_font
	var busy: bool = _online_busy() or game.net.active
	var four: bool = game.net_team
	var truco: bool = game.net_game == "truco"
	var tw := 290.0
	var th := 140.0
	var tr := Rect2(c - Vector2(tw, th) / 2.0, Vector2(tw, th))
	# luz de cima sobre a mesa
	for k in 6:
		radar.draw_circle(c, 220.0 - k * 26.0, Color(1.0, 0.85, 0.5, 0.025))
	# sombra
	radar.draw_style_box(sbox(Color(0, 0, 0, 0.45), 46), tr.grow(18).grow_individual(0, -6, 0, 10))
	var felt_l: Color = Color("c02035") if truco else Color(game.felt_def().get("light", Color("1f8a4c")))
	var felt_d: Color = Color("5a0a14") if truco else Color(game.felt_def().get("dark", Color("0b4a28")))
	# madeira com brilho em cima
	radar.draw_style_box(sbox(Color("3a1e0c"), 40), tr.grow(17))
	radar.draw_style_box(sbox(Color("6b3a18"), 38), tr.grow(14))
	radar.draw_style_box(sbox(Color("8a5126"), 36), Rect2(tr.position + Vector2(-14, -14), Vector2(tw + 28, 16)).grow_individual(-20, 0, -20, 0))
	# tabela (borracha) e pano com luz no meio
	radar.draw_style_box(sbox(felt_d.darkened(0.25), 30), tr.grow(4))
	radar.draw_style_box(sbox(felt_d, 28), tr)
	for k in 9:
		var g := 1.0 - k / 9.0
		radar.draw_style_box(sbox(felt_d.lerp(felt_l, 0.12 + 0.085 * k), int(24 * g) + 8), tr.grow(-6.0 - k * 6.0))
	if not truco:
		# caçapas e losangos
		for pk in [Vector2(-1, -1), Vector2(0, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1)]:
			var pp := c + Vector2(pk.x * (tw / 2.0 - 4.0), pk.y * (th / 2.0 - 2.0))
			radar.draw_circle(pp, 11, Color(0, 0, 0, 0.9))
			radar.draw_arc(pp, 11, 0, TAU, 20, Color(0.75, 0.75, 0.8, 0.6), 2.0)
		for dx in [-0.5, -0.25, 0.25, 0.5]:
			for sy in [-1.0, 1.0]:
				radar.draw_circle(c + Vector2(dx * tw, sy * (th / 2.0 + 9.0)), 2.2, Color(1, 0.95, 0.8, 0.8))
		# bolinhas no pano
		var bc := [Color("f2c21b"), Color("1f4fbf"), Color("d0281f"), Color("111111"), Color("1e8a3c")]
		for i in 5:
			var bp := c + Vector2(70 + (i % 3) * 13.0, -12 + (i / 3) * 14.0 + (i % 3) * 7.0 - 7.0)
			radar.draw_circle(bp + Vector2(1.5, 2), 6.5, Color(0, 0, 0, 0.3))
			radar.draw_circle(bp, 6.5, bc[i])
			radar.draw_circle(bp + Vector2(-2, -2), 2, Color(1, 1, 1, 0.6))
		radar.draw_circle(c + Vector2(-80, 0), 6.5, Color(0.97, 0.97, 0.95))
	else:
		# cartas viradas no meio da mesa de truco
		for i in 3:
			var cp := c + Vector2(-46 + i * 46, 0)
			radar.draw_set_transform(cp, (i - 1) * 0.18, Vector2.ONE)
			radar.draw_style_box(sbox(Color("f6f1e6"), 5, Color(0, 0, 0, 0.3), 1), Rect2(-17, -24, 34, 48))
			radar.draw_style_box(sbox(Color("1d3f8a"), 4), Rect2(-13, -20, 26, 40))
			radar.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if busy:
		for k in 3:
			var ph := fposmod(fx_t * 0.5 + k / 3.0, 1.0)
			radar.draw_arc(c, 30.0 + ph * 150.0, 0, TAU, 56, Color(0.5, 0.9, 1.0, 0.5 * (1.0 - ph)), 2.5)
	var seats: Array = [c + Vector2(0, th / 2.0 + 44), c + Vector2(0, -th / 2.0 - 44)]
	if four:
		seats = [c + Vector2(0, th / 2.0 + 44), c + Vector2(tw / 2.0 + 62, 0), c + Vector2(0, -th / 2.0 - 44), c + Vector2(-tw / 2.0 - 62, 0)]
	var have: int = wait_have if (four and busy) else 1
	# quem está em cada lugar (visão: 0 = você embaixo, 2 = parceiro em cima)
	var vnames: Array = ["", "", "", ""]
	var vfill: Array = [true, false, false, false]
	var vfriend: Array = [false, false, false, false]
	if in_lobby():
		var ms: Array = lobby.members
		var mi := 0
		for k in ms.size():
			if str(ms[k].code) == game.my_code():
				mi = k
		var absd: Array = []
		var used := [0, 0]
		for k in ms.size():
			if four:
				var tm: int = int(ms[k].get("team", 0))
				absd.append([0, 2][mini(used[0], 1)] if tm == 0 else [1, 3][mini(used[1], 1)])
				used[tm] += 1
			else:
				absd.append(k % 2)
		for k in ms.size():
			var vs: int = (int(absd[k]) - int(absd[mi]) + 4) % 4 if four else (k - mi + 2) % 2
			if k != mi:
				vfill[vs] = true
				vfriend[vs] = true
				vnames[vs] = str(ms[k].name)
		var extra: int = maxi(0, have - ms.size()) if four else 0
		for vq in [1, 3, 2]:
			if extra > 0 and not vfill[vq]:
				vfill[vq] = true
				extra -= 1
	else:
		for k in range(1, 4):
			vfill[k] = four and k < have
	for i in seats.size():
		var p: Vector2 = seats[i]
		var filled: bool = bool(vfill[i]) or (game.net.active)
		var mine_team: bool = i % 2 == 0
		var col: Color = Color("2f8fff") if mine_team else Color("ff4a4a")
		radar.draw_circle(p + Vector2(0, 4), 31, Color(0, 0, 0, 0.4))
		if i == 0:
			radar.draw_circle(p, 34, Color(col.r, col.g, col.b, 0.25 + 0.1 * sin(fx_t * 3.0)))
			AV.draw(radar, p, 28, str(game.save.get("av", "b8")), str(game.save.get("frame", "simples")), fx_t)
		elif filled:
			radar.draw_circle(p, 30, col.darkened(0.45))
			radar.draw_circle(p, 26, col.darkened(0.15))
			radar.draw_circle(p + Vector2(0, -6), 9, Color.WHITE)
			radar.draw_colored_polygon(_arcpoly(p + Vector2(0, 17), 15), Color.WHITE)
			radar.draw_arc(p, 30, 0, TAU, 40, col.lightened(0.3), 3.0)
		else:
			var pul := 0.5 + 0.5 * sin(fx_t * 3.5 + i)
			radar.draw_circle(p, 30, Color(0.06, 0.09, 0.14, 0.95))
			var segs := 16
			for k in segs:
				if k % 2 == 0:
					var a0 := float(k) / segs * TAU + fx_t * 0.6
					radar.draw_arc(p, 30, a0, a0 + TAU / segs, 6, Color(col.r, col.g, col.b, 0.35 + 0.45 * pul), 3.0)
			radar.draw_rect(Rect2(p + Vector2(-9, -2), Vector2(18, 4)), Color(1, 1, 1, 0.45 + 0.4 * pul))
			radar.draw_rect(Rect2(p + Vector2(-2, -9), Vector2(4, 18)), Color(1, 1, 1, 0.45 + 0.4 * pul))
		var lab := "VOCÊ" if i == 0 else ("JOGADOR" if filled else ("VAGA • IA" if in_lobby() else "PROCURANDO"))
		if four and i == 2:
			lab = "PARCEIRO" if filled else ("VAGA • IA" if in_lobby() else "PARCEIRO")
		if vfriend[i]:
			lab = str(vnames[i]).substr(0, 12).to_upper()
			radar.draw_arc(p, 35, 0, TAU, 40, Color("3ddc84"), 3.0)
		# plaquinha do nome
		var tsz := f.get_string_size(lab, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x + 22.0
		var pr := Rect2(p + Vector2(-tsz / 2.0, 34), Vector2(tsz, 22))
		if i != 0 and not (four and (i == 1 or i == 3)):
			pr.position.y = p.y - 34 - 26
		radar.draw_style_box(sbox(Color(0.02, 0.04, 0.08, 0.9), 11, Color(col.r, col.g, col.b, 0.8 if filled else 0.35), 2), pr)
		radar.draw_string(f, pr.position + Vector2(0, 16), lab, HORIZONTAL_ALIGNMENT_CENTER, pr.size.x, 13, Color(1, 1, 1, 0.95 if filled else 0.6))
	if four:
		radar.draw_string(f, Vector2(14, r.size.y - 12), "● SEU TIME", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("6fb4ff"))
		radar.draw_string(f, Vector2(r.size.x - 130, r.size.y - 12), "ADVERSÁRIOS ●", HORIZONTAL_ALIGNMENT_RIGHT, 116, 14, Color("ff7a7a"))
	# centro: contagem da IA ou VS
	if four and busy and wait_left >= 0.0:
		var s := int(ceil(wait_left))
		radar.draw_circle(c, 42, Color(0, 0, 0, 0.6))
		radar.draw_arc(c, 42, -PI / 2.0, -PI / 2.0 + TAU * clampf(wait_left / 60.0, 0.0, 1.0), 40, Color("f4c542"), 5.0)
		radar.draw_string(f, c + Vector2(-40, 12), str(s), HORIZONTAL_ALIGNMENT_CENTER, 80, 34, Color.WHITE)
		radar.draw_string_outline(f, c + Vector2(-100, 64), "IA ENTRA EM %ds" % s, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, 4, Color(0, 0, 0, 0.7))
		radar.draw_string(f, c + Vector2(-100, 64), "IA ENTRA EM %ds" % s, HORIZONTAL_ALIGNMENT_CENTER, 200, 14, Color("ffe066"))
	else:
		var vc := c if truco else c + Vector2(-8, 0)
		radar.draw_circle(vc, 34, Color(0, 0, 0, 0.35))
		radar.draw_circle(vc, 30, Color("1a1206"))
		radar.draw_arc(vc, 30, 0, TAU, 40, Color("f4c542"), 3.0)
		radar.draw_arc(vc, 36, fx_t, fx_t + PI * 0.6, 20, Color(1, 0.85, 0.4, 0.7), 2.0)
		radar.draw_arc(vc, 36, fx_t + PI, fx_t + PI * 1.6, 20, Color(1, 0.85, 0.4, 0.7), 2.0)
		radar.draw_string_outline(f, vc + Vector2(-40, 11), "VS", HORIZONTAL_ALIGNMENT_CENTER, 80, 30, 5, Color("3a2402"))
		radar.draw_string(f, vc + Vector2(-40, 11), "VS", HORIZONTAL_ALIGNMENT_CENTER, 80, 30, Color("ffd34a"))


func _online_team(t: bool) -> void:
	if _lobby_locked():
		return
	if in_lobby() and not t and (lobby.members as Array).size() > 2:
		say("1 contra 1 só com 2 no lobby.")
		return
	game.net_team = t
	_team_paint()
	if cur == "online":
		if t and online_mode == "lan":
			_online_mode("world")
		else:
			_online_start()


func _team_paint() -> void:
	_seg_paint([team_btns[false], team_btns[true]], 1 if game.net_team else 0, [Color("e67e22")])


func _online_game(g: String) -> void:
	if _lobby_locked():
		return
	game.net_game = g
	if online_bg_truco != null:
		online_bg_truco.visible = g == "truco"
	if rule_online_box != null:
		rule_online_box.visible = g != "truco"
	_seg_paint([online_game_btns["sinuca"], online_game_btns["truco"]], 0 if g == "sinuca" else 1, [GREEN, Color("b8323a")])
	if cur == "online":
		_online_start()


func _online_mode(m: String) -> void:
	if m == "lan" and in_lobby():
		say("O lobby com amigos é só pela INTERNET.")
		m = "world"
	if m == "lan" and game.net_team:
		say("2 contra 2 é só pela INTERNET.")
		game.net_team = false
		_team_paint()
	online_mode = m
	if wifi_link != null:
		wifi_link.text = "← Voltar para a internet" if m == "lan" else "Sem internet? Jogue no mesmo Wi-Fi  ›"
	for k in online_mode_btns.keys():
		var b: Button = online_mode_btns[k]
		var col: Color = BLUE if k == m else GRAY
		b.add_theme_stylebox_override("normal", sbox(col, 18, col.lightened(0.35), 3, 6))
	if code_row != null:
		code_row.visible = m == "lan"
	if cur == "online":
		_online_start()


func _online_start() -> void:
	if _keep_search:
		return
	if in_lobby():
		# no lobby nada procura sozinho: o líder escolhe e aperta PROCURAR ou JOGAR AGORA
		_online_btn_refresh()
		if not lobby_leader():
			return
		game.net.world_send({"t": "lset", "game": game.net_game, "four": game.net_team, "stake": int(game.save.get("bet_on", 0))})
		return
	game.net.stop_search()
	game.net.world_cancel()
	if game.net.active:
		game.net.close()
	online_code.text = ""
	if online_mode == "world":
		game.net.world_search(game.net_game)
	else:
		game.net.start_search()
	_online_btn_refresh()


func _online_busy() -> bool:
	if in_lobby():
		return bool(lobby.get("searching", false))
	return game.net.searching or game.net.pending_queue != ""


func _online_toggle_search() -> void:
	if in_lobby() and bool(lobby.get("tour", false)):
		_lobby_leave()
		return
	if in_lobby() and not lobby_leader():
		_lobby_leave()
		return
	if in_lobby() and not game.net_team:
		game.net.world_send({"t": "lstart"})
		online_status("Começando o 1x1...")
		return
	if in_lobby():
		if _online_busy():
			game.net.world_send({"t": "unqueue"})
		else:
			game.net.world_send({"t": "queue", "game": game.net_game + "4"})
		return
	if _online_busy():
		game.net.stop_search()
		game.net.world_cancel()
		game.net.close()
		online_status("Busca cancelada.")
	else:
		_online_start()
	_online_btn_refresh()


func _online_btn_refresh() -> void:
	if search_btn == null:
		return
	var tourl: bool = in_lobby() and bool(lobby.get("tour", false))
	if tour_btn != null:
		tour_btn.visible = not in_lobby()
	if tourl and start_btn != null:
		var nt: int = (lobby.get("members", []) as Array).size()
		start_btn.visible = lobby_leader()
		start_btn.disabled = nt < 3
		start_btn.text = ("COMEÇAR TORNEIO (%d)" % nt) if nt >= 3 else "CHAME MAIS AMIGOS (%d/3)" % nt
		if lobby_btn != null:
			lobby_btn.visible = false
		search_btn.text = "CANCELAR TORNEIO" if lobby_leader() else "SAIR DO TORNEIO"
		search_btn.add_theme_stylebox_override("normal", sbox(GRAY, 20, GRAY.lightened(0.35), 3, 8))
		return
	if start_btn != null:
		var lead4: bool = lobby_leader() and game.net_team
		start_btn.visible = lead4
		var nm: int = (lobby.get("members", []) as Array).size()
		start_btn.disabled = nm < 2
		start_btn.text = "JOGAR AGORA  ▶" if nm >= 2 else "CHAME 1 AMIGO"
	if lobby_btn != null:
		lobby_btn.visible = not in_lobby()
	if in_lobby() and not lobby_leader():
		search_btn.text = "SAIR DO LOBBY"
		search_btn.add_theme_stylebox_override("normal", sbox(GRAY, 20, GRAY.lightened(0.35), 3, 8))
		return
	if in_lobby() and not game.net_team:
		search_btn.text = "JOGAR 1x1"
		search_btn.add_theme_stylebox_override("normal", sbox(GREEN, 20, GREEN.lightened(0.35), 3, 8))
		return
	if in_lobby() and not _online_busy():
		search_btn.text = "PROCURAR ADVERSÁRIOS"
		search_btn.add_theme_stylebox_override("normal", sbox(GREEN, 20, GREEN.lightened(0.35), 3, 8))
		return
	if _online_busy():
		search_btn.text = "CANCELAR BUSCA"
		search_btn.add_theme_stylebox_override("normal", sbox(RED, 20, RED.lightened(0.35), 3, 8))
	else:
		search_btn.text = "PROCURAR OPONENTE"
		search_btn.add_theme_stylebox_override("normal", sbox(GREEN, 20, GREEN.lightened(0.35), 3, 8))


func _online_reset() -> void:
	if _keep_search:
		_online_paint_opts()
		_lobby_paint()
		return
	wait_have = 1
	wait_left = -1.0
	if online_bg_truco != null:
		online_bg_truco.visible = game.net_game == "truco"
	_team_paint()
	for k in online_game_btns.keys():
		var b: Button = online_game_btns[k]
		var col: Color = (GREEN if k == "sinuca" else Color("b8323a")) if k == game.net_game else GRAY
		b.add_theme_stylebox_override("normal", sbox(col, 20, col.lightened(0.35), 3, 8))
	_online_mode(online_mode)
	_online_start()


func online_status(t: String) -> void:
	if online_lbl != null:
		online_lbl.text = t


func _online_host() -> void:
	if not game.net.start_host():
		_online_btn_refresh()
		online_status("Não consegui criar a sala. Tente de novo.")
		return
	var ip: String = game.net.local_ip()
	var code: String = game.net.code_for_ip(ip)
	if ip == "":
		online_code.text = "sem Wi-Fi"
		online_status("Não encontrei sua rede. Conecte ao Wi-Fi e tente de novo.")
	elif code != "":
		online_code.text = code
		online_status("Sala criada! Passe o código %s ao amigo (ou o IP %s). Aguardando o adversário..." % [code, ip])
	else:
		online_code.text = ip
		online_status("Sala criada! Passe o IP %s ao amigo. Aguardando o adversário..." % ip)


func _online_join() -> void:
	var addr: String = game.net.ip_for_code(online_edit.text)
	if addr == "":
		online_status("Digite o código da sala (números) ou o IP do amigo.")
		return
	if game.net.start_join(addr):
		_online_btn_refresh()
		online_status("Conectando em %s ..." % addr)
	else:
		online_status("Endereço inválido.")


func _online_back() -> void:
	if in_lobby():
		_lobby_leave()
	game.net.stop_search()
	game.net.world_cancel()
	if game.net != null and game.net.active:
		game.net.close()
	show_screen(online_from)


# ---------------------------------------------------------------- amigos
func _build_amigos() -> void:
	var v := mk_screen("amigos", 10)
	add_bg("amigos", "res://assets/menu_bg.jpg", 0.25)
	var hd := Control.new()
	hd.custom_minimum_size = Vector2(700, 60)
	hd.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		hd.draw_string_outline(f, Vector2(0, 48), "AMIGOS", HORIZONTAL_ALIGNMENT_CENTER, hd.size.x, 50, 10, Color("3a2402"))
		hd.draw_string(f, Vector2(0, 48), "AMIGOS", HORIZONTAL_ALIGNMENT_CENTER, hd.size.x, 50, Color("f7c33a")))
	v.add_child(hd)
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(body)
	# ---- coluna esquerda: seu código e adicionar amigo
	var lp := PanelContainer.new()
	lp.custom_minimum_size = Vector2(360, 470)
	lp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.88), 26, Color(1, 1, 1, 0.18), 2, 12))
	body.add_child(lp)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 10)
	lp.add_child(margin(lv, 18))
	# cartão com o seu avatar, nome e código
	var me := Control.new()
	me.custom_minimum_size = Vector2(324, 150)
	me.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		me.draw_style_box(sbox(Color(0.1, 0.16, 0.28, 0.95), 20, Color(1, 1, 1, 0.12), 1), Rect2(0, 0, 324, 150))
		me.draw_style_box(sbox(Color(0.18, 0.3, 0.55, 0.55), 20), Rect2(0, 0, 324, 56))
		AV.draw(me, Vector2(52, 62), 38, str(game.save.get("av", "b8")), str(game.save.get("frame", "simples")), anim_t)
		me.draw_string(f, Vector2(102, 52), game.my_name(), HORIZONTAL_ALIGNMENT_LEFT, 214, 24, Color.WHITE)
		var ti: Dictionary = AV.find(AV.TITLES, str(game.save.get("title", "novato")))
		me.draw_string(f, Vector2(102, 76), str(ti.name), HORIZONTAL_ALIGNMENT_LEFT, 214, 15, Color("f4c542"))
		me.draw_string(f, Vector2(16, 112), "SEU CÓDIGO", HORIZONTAL_ALIGNMENT_LEFT, 120, 12, Color(1, 1, 1, 0.55))
		me.draw_string(f, Vector2(16, 138), game.my_code(), HORIZONTAL_ALIGNMENT_LEFT, 200, 22, Color("ffe066")))
	lv.add_child(me)
	var cl := Label.new()
	cl.name = "MyCode"
	cl.visible = false
	lv.add_child(cl)
	var cpb := round_btn("copy", Color("16897f"), "")
	cpb.custom_minimum_size = Vector2(56, 48)
	cpb.position = Vector2(258, 100)
	cpb.pressed.connect(func():
		DisplayServer.clipboard_set(game.my_code())
		say("Código copiado! Mande para seus amigos."))
	me.add_child(cpb)
	lv.add_child(_section("ADICIONAR AMIGO"))
	friend_edit = LineEdit.new()
	friend_edit.placeholder_text = "nome ou código"
	friend_edit.max_length = 16
	friend_edit.custom_minimum_size = Vector2(320, 52)
	friend_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	friend_edit.add_theme_font_size_override("font_size", 22)
	friend_edit.add_theme_stylebox_override("normal", sbox(Color(0.02, 0.05, 0.09, 0.95), 14, Color(1, 1, 1, 0.35), 2, 0))
	friend_edit.add_theme_stylebox_override("focus", sbox(Color(0.02, 0.05, 0.09, 0.95), 14, Color("5aa9ff"), 3, 0))
	lv.add_child(friend_edit)
	friend_edit.text_submitted.connect(func(_t): _friend_search())
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 8)
	lv.add_child(brow)
	var sb := mk_btn("BUSCAR NOME", 156, 50, BLUE, 17)
	sb.pressed.connect(_friend_search)
	brow.add_child(sb)
	var ab := mk_btn("PEDIR CÓDIGO", 156, 50, GREEN, 17)
	ab.pressed.connect(_friend_add)
	brow.add_child(ab)
	lv.add_child(_section("CONVIDAR"))
	var wab := mk_btn("CONVIDAR NO WHATSAPP", 320, 50, Color("1fa855"), 17)
	wab.pressed.connect(func():
		var msg := "Bora jogar Sinucou comigo? Me adiciona: %s  •  https://play.google.com/store/apps/details?id=br.com.goscripts.sinucou" % game.my_code()
		OS.shell_open("https://wa.me/?text=" + msg.uri_encode()))
	lv.add_child(wab)
	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lv.add_child(sp)
	var back := mk_btn("◀  VOLTAR", 320, 54, GRAY, 22)
	back.pressed.connect(func(): show_screen("online" if _came_from_online else "main"))
	lv.add_child(back)
	# ---- coluna direita: resultados da busca + lista de amigos (rola com o dedo)
	var rp := PanelContainer.new()
	rp.custom_minimum_size = Vector2(780, 470)
	rp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.88), 26, Color(1, 1, 1, 0.18), 2, 12))
	body.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rp.add_child(margin(rv, 14))
	fr_head = Control.new()
	fr_head.custom_minimum_size = Vector2(740, 40)
	fr_head.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		fr_head.draw_string(f, Vector2(4, 30), "MEUS AMIGOS", HORIZONTAL_ALIGNMENT_LEFT, 300, 24, Color("f4c542"))
		var tot: int = (game.save.friends as Array).size()
		var pill := "● %d online" % friends_online
		fr_head.draw_style_box(sbox(Color(0.12, 0.4, 0.22, 0.9), 14), Rect2(210, 8, 120, 28))
		fr_head.draw_string(f, Vector2(210, 28), pill, HORIZONTAL_ALIGNMENT_CENTER, 120, 15, Color("b8ffcf"))
		fr_head.draw_string(f, Vector2(0, 28), "%d amigos" % tot, HORIZONTAL_ALIGNMENT_RIGHT, 736, 15, Color(1, 1, 1, 0.55))
		fr_head.draw_line(Vector2(0, 39), Vector2(740, 39), Color(1, 1, 1, 0.1), 1.0))
	rv.add_child(fr_head)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(sc)
	friends_scroll = sc
	var inner := VBoxContainer.new()
	inner.add_theme_constant_override("separation", 10)
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(inner)
	search_box = VBoxContainer.new()
	search_box.add_theme_constant_override("separation", 6)
	inner.add_child(search_box)
	friends_box = VBoxContainer.new()
	friends_box.add_theme_constant_override("separation", 8)
	friends_box.custom_minimum_size = Vector2(740, 0)
	inner.add_child(friends_box)
	# convite (aparece por cima de qualquer tela)
	invite_panel = PanelContainer.new()
	invite_panel.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.09, 0.96), 24, Color("f4c542"), 3, 16))
	invite_panel.visible = false
	root.add_child(invite_panel)
	invite_box = VBoxContainer.new()
	invite_box.add_theme_constant_override("separation", 12)
	invite_panel.add_child(margin(invite_box, 20))


var _came_from_online := false
var cur_prev := ""


func _amigos_open() -> void:
	var cl: Label = screens["amigos"].find_child("MyCode", true, false)
	if cl != null:
		cl.text = game.my_code()
	game.net.connect_server()
	_friends_render([])
	if search_box != null:
		for ch in search_box.get_children():
			ch.queue_free()
	friends_refresh()


func _friend_search() -> void:
	var q := friend_edit.text.strip_edges()
	if q.length() < 2:
		say("Digite pelo menos 2 letras do nome.")
		return
	if not game.net.server_ok:
		game.net.connect_server()
		say("Conectando ao servidor... tente de novo em alguns segundos.")
		return
	game.net.world_send({"t": "search", "q": q})


func search_results(q: String, list: Array) -> void:
	if search_box == null:
		return
	for c in search_box.get_children():
		c.queue_free()
	if list.is_empty():
		search_box.add_child(mk_lbl("Ninguém encontrado com o nome \"%s\". O amigo precisa ter aberto o jogo pelo menos uma vez (ou use o código dele)." % q, 16, Color(1, 1, 1, 0.7), 2))
		return
	search_box.add_child(mk_lbl("Jogadores encontrados:", 15, Color("f4c542"), 2))
	for p in list:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		search_box.add_child(row)
		var pon: bool = bool(p.get("online", false))
		var dot := Control.new()
		dot.custom_minimum_size = Vector2(20, 30)
		var dcol: Color = Color("3ddc84") if pon else Color(0.5, 0.5, 0.55)
		dot.draw.connect(func(): dot.draw_circle(Vector2(10, 15), 7, dcol))
		row.add_child(dot)
		var nl := mk_lbl("%s   (%s)  •  %s" % [str(p.name), str(p.code), "ONLINE" if pon else "offline"], 20, Color.WHITE if pon else Color(1, 1, 1, 0.75), 2)
		nl.custom_minimum_size = Vector2(420, 0)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_child(nl)
		var already := _has("friends", str(p.code))
		var sent := _has("f_out", str(p.code))
		var b := mk_btn("JÁ É AMIGO" if already else ("PEDIDO ENVIADO" if sent else "PEDIR AMIZADE"), 200, 46, GRAY if (already or sent) else GREEN, 17)
		b.disabled = already or sent
		b.pressed.connect(_friend_add_code.bind(str(p.code), str(p.name)))
		row.add_child(b)


func _friend_add_code(c: String, nm: String) -> void:
	_friend_request(c, nm)
	for ch in search_box.get_children():
		ch.queue_free()
	friend_edit.text = ""
	friends_refresh()


func _friend_add() -> void:
	var c := friend_edit.text.strip_edges().to_upper()
	if c.length() < 4:
		say("Digite o código do seu amigo.")
		return
	_friend_request(c, "")
	friend_edit.text = ""


func _has(list_key: String, c: String) -> bool:
	for f in game.save.get(list_key, []):
		if str(f.code) == c:
			return true
	return false


func _drop(list_key: String, c: String) -> void:
	var l: Array = game.save.get(list_key, [])
	for i in range(l.size() - 1, -1, -1):
		if str(l[i].code) == c:
			l.remove_at(i)


func _friend_request(c: String, nm: String) -> void:
	if c == game.my_code():
		say("Esse é o seu código!")
		return
	if _has("friends", c):
		say("Vocês já são amigos.")
		return
	if _has("f_in", c):
		_friend_accept(c, nm)
		return
	if _has("f_out", c):
		say("Pedido já enviado. Esperando aceitar.")
		return
	game.save.f_out.append({"code": c, "name": nm if nm != "" else c})
	var dl: Array = game.save.f_dec
	dl.erase(c)
	game.write_save()
	game.net.connect_server()
	game.net.world_send({"t": "fsend", "kind": "req", "to": c})
	say("Pedido de amizade enviado!")
	friends_refresh()


func friend_sent_offline(_c: String) -> void:
	pass


func _friend_accept(c: String, nm: String) -> void:
	var nm2 := nm
	for f in game.save.f_in:
		if str(f.code) == c:
			nm2 = str(f.name)
	_drop("f_in", c)
	_drop("f_out", c)
	if not _has("friends", c):
		game.save.friends.append({"code": c, "name": nm2 if nm2 != "" else c})
	game.write_save()
	game.net.world_send({"t": "fsend", "kind": "acc", "to": c})
	say("Agora vocês são amigos!")
	refresh_top()
	friends_refresh()


func _friend_decline(c: String) -> void:
	_drop("f_in", c)
	var dl: Array = game.save.f_dec
	if not dl.has(c):
		dl.append(c)
	game.write_save()
	game.net.world_send({"t": "fsend", "kind": "dec", "to": c})
	refresh_top()
	friends_refresh()


func _friend_cancel(c: String) -> void:
	_drop("f_out", c)
	game.write_save()
	friends_refresh()


# mensagens de amizade vindas de outro jogador
# ---------------------------------------------------------------- conversa com amigos
const PM_QUICK := ["Bora jogar?", "Entra no lobby!", "Já vou!", "Agora não dá", "Kkkkkk", "Boa partida!"]
var pm_code := ""
var pm_name := ""
var pm_list: VBoxContainer
var pm_scroll: ScrollContainer
var pm_edit: LineEdit


func unread_total() -> int:
	var tot := 0
	for k in game.save.get("chat_unread", {}).keys():
		tot += int(game.save.chat_unread[k])
	return tot


func _pm_store(code: String, me: bool, txt: String, ts: int) -> void:
	if not game.save.has("chats"):
		game.save.chats = {}
	var arr: Array = game.save.chats.get(code, [])
	arr.append({"me": me, "txt": txt, "ts": ts})
	while arr.size() > 60:
		arr.pop_front()
	game.save.chats[code] = arr


func got_pm(code: String, nm: String, txt: String, ts: int) -> void:
	_pm_store(code, false, txt, ts)
	if pm_code == code and has_modal():
		_pm_render()
	else:
		if not game.save.has("chat_unread"):
			game.save.chat_unread = {}
		game.save.chat_unread[code] = int(game.save.chat_unread.get(code, 0)) + 1
		say("Mensagem de %s: %s" % [nm, txt])
		if cur == "amigos":
			friends_refresh()
	game.write_save()
	refresh_top()


func open_pm(code: String, nm: String) -> void:
	close_modal()
	pm_code = code
	pm_name = nm
	if game.save.has("chat_unread"):
		game.save.chat_unread.erase(code)
		game.write_save()
		refresh_top()
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.6)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.03, 0.05, 0.1, 0.97), 26, Color("2f7fd6"), 3, 20))
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	p.add_child(margin(vb, 18))
	var hr := HBoxContainer.new()
	vb.add_child(hr)
	var tl := mk_lbl("Conversa com " + nm, 28, Color("f4c542"), 4)
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	hr.add_child(tl)
	var xb := mk_btn("FECHAR", 130, 48, GRAY, 18)
	xb.pressed.connect(func():
		pm_code = ""
		close_modal()
		if cur == "amigos":
			friends_refresh())
	hr.add_child(xb)
	pm_scroll = ScrollContainer.new()
	pm_scroll.custom_minimum_size = Vector2(760, 300)
	pm_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pm_scroll.add_theme_stylebox_override("panel", sbox(Color(0, 0, 0, 0.3), 16))
	vb.add_child(pm_scroll)
	pm_list = VBoxContainer.new()
	pm_list.add_theme_constant_override("separation", 6)
	pm_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pm_scroll.add_child(pm_list)
	var qr := HBoxContainer.new()
	qr.add_theme_constant_override("separation", 6)
	vb.add_child(qr)
	for q in PM_QUICK:
		var qb := mk_btn(q, 0, 40, Color("24304a"), 15)
		qb.pressed.connect(func(): _pm_send(q))
		qr.add_child(qb)
	var er := HBoxContainer.new()
	er.add_theme_constant_override("separation", 8)
	vb.add_child(er)
	pm_edit = LineEdit.new()
	pm_edit.placeholder_text = "escreva uma mensagem..."
	pm_edit.max_length = 120
	pm_edit.custom_minimum_size = Vector2(620, 52)
	pm_edit.add_theme_font_size_override("font_size", 20)
	pm_edit.text_submitted.connect(func(_t): _pm_send(pm_edit.text))
	er.add_child(pm_edit)
	var sb := mk_btn("ENVIAR", 130, 52, GREEN, 20)
	sb.pressed.connect(func(): _pm_send(pm_edit.text))
	er.add_child(sb)
	_pm_render()


func _pm_send(txt: String) -> void:
	txt = txt.strip_edges().left(120)
	if txt == "" or pm_code == "":
		return
	if not game.net.server_ok:
		say("Sem conexão com o servidor agora.")
		return
	game.net.world_send({"t": "pm", "to": pm_code, "txt": txt})
	_pm_store(pm_code, true, txt, int(Time.get_unix_time_from_system() * 1000))
	game.write_save()
	if pm_edit != null and is_instance_valid(pm_edit):
		pm_edit.text = ""
	_pm_render()


func _pm_render() -> void:
	if pm_list == null or not is_instance_valid(pm_list):
		return
	for ch in pm_list.get_children():
		ch.queue_free()
	var arr: Array = game.save.get("chats", {}).get(pm_code, [])
	if arr.is_empty():
		pm_list.add_child(mk_lbl("Nenhuma mensagem ainda. Mande um oi!", 18, Color(1, 1, 1, 0.5), 2))
	for msg in arr:
		var me: bool = bool(msg.me)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_END if me else BoxContainer.ALIGNMENT_BEGIN
		pm_list.add_child(row)
		var bub := PanelContainer.new()
		bub.add_theme_stylebox_override("panel", sbox(Color("1d6b45") if me else Color("2a3346"), 14))
		var l := mk_lbl(str(msg.txt), 19, Color.WHITE, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(minf(520.0, 30.0 + str(msg.txt).length() * 11.0), 0)
		bub.add_child(margin(l, 8))
		row.add_child(bub)
	await get_tree().process_frame
	if pm_scroll != null and is_instance_valid(pm_scroll):
		pm_scroll.scroll_vertical = 100000


func friend_msg(kind: String, c: String, nm: String) -> void:
	match kind:
		"req":
			if _has("friends", c):
				game.net.world_send({"t": "fsend", "kind": "acc", "to": c})
				return
			if game.save.f_dec.has(c):
				game.net.world_send({"t": "fsend", "kind": "dec", "to": c})
				return
			if _has("f_out", c):
				# os dois pediram ao mesmo tempo: vira amizade
				_friend_accept(c, nm)
				return
			if not _has("f_in", c):
				game.save.f_in.append({"code": c, "name": nm})
				game.write_save()
				say("%s te mandou um pedido de amizade!" % nm)
		"acc":
			var was := _has("f_out", c)
			_drop("f_out", c)
			if not _has("friends", c):
				game.save.friends.append({"code": c, "name": nm})
				if was:
					say("%s aceitou seu pedido de amizade!" % nm)
			game.write_save()
		"dec":
			_drop("f_out", c)
			game.write_save()
		"rem":
			_drop("friends", c)
			_drop("f_out", c)
			game.write_save()
	refresh_top()
	friends_refresh()


func _friend_remove(c: String) -> void:
	_drop("friends", c)
	game.write_save()
	game.net.world_send({"t": "fsend", "kind": "rem", "to": c})
	friends_refresh()


func friends_refresh() -> void:
	var codes := []
	for f in game.save.friends:
		codes.append(str(f.code))
	if codes.is_empty():
		_friends_render([])
		return
	if game.net.server_ok:
		game.net.world_send({"t": "friends", "codes": codes})
	else:
		_friends_render([])


func friends_offline() -> void:
	friends_online = 0
	_friends_badge()
	if cur == "amigos":
		_friends_render([])


func friends_update(list: Array) -> void:
	for p0 in list:
		if p0.has("av"):
			friend_av[str(p0.code)] = [str(p0.av), str(p0.get("fr", "simples"))]
	var fl: Array = game.save.friends
	var changed := false
	for p in list:
		if bool(p.get("online", false)):
			for f in fl:
				if str(f.code) == str(p.code) and str(f.name) != str(p.name):
					f.name = str(p.name)
					changed = true
	if changed:
		game.write_save()
	var on := 0
	for p in list:
		if bool(p.get("online", false)):
			on += 1
	friends_online = on
	_friends_badge()
	if fr_head != null:
		fr_head.queue_redraw()
	if cur == "amigos":
		_friends_render(list)


func _friends_render(list: Array) -> void:
	if friends_box == null:
		return
	for c in friends_box.get_children():
		c.queue_free()
	var st := {}
	for p in list:
		st[str(p.code)] = p
	var fin: Array = game.save.get("f_in", [])
	if not fin.is_empty():
		friends_box.add_child(_flist_head("PEDIDOS DE AMIZADE  •  %d" % fin.size(), Color("f4c542")))
		for q in fin:
			var rq := PanelContainer.new()
			rq.add_theme_stylebox_override("panel", sbox(Color(0.12, 0.09, 0.02, 0.92), 18, Color("f4c542"), 2, 4))
			friends_box.add_child(rq)
			var qh := HBoxContainer.new()
			qh.add_theme_constant_override("separation", 12)
			rq.add_child(margin(qh, 10))
			var ql := mk_lbl("%s  quer ser seu amigo" % str(q.name), 20, Color.WHITE, 2)
			ql.custom_minimum_size = Vector2(520, 0)
			ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			qh.add_child(ql)
			var qa := round_btn("check", GREEN, "ACEITAR", 0, 78)
			qa.pressed.connect(_friend_accept.bind(str(q.code), str(q.name)))
			qh.add_child(qa)
			var qr := round_btn("x", Color("6a3038"), "RECUSAR", 0, 78)
			qr.pressed.connect(_friend_decline.bind(str(q.code)))
			qh.add_child(qr)
	var fout: Array = game.save.get("f_out", [])
	var fl: Array = game.save.friends
	if fl.is_empty() and fout.is_empty() and fin.is_empty():
		friends_box.add_child(_friends_empty())
		return
	if not game.net.server_ok:
		friends_box.add_child(mk_lbl("Conectando ao servidor para ver quem está online...", 18, Color(1, 1, 1, 0.6), 2))
	var on_list := []
	var off_list := []
	for f in fl:
		var p: Dictionary = st.get(str(f.code), {})
		if bool(p.get("online", false)):
			on_list.append([f, p])
		else:
			off_list.append([f, p])
	if not on_list.is_empty():
		friends_box.add_child(_flist_head("ONLINE  •  %d" % on_list.size(), Color("3ddc84")))
	for k in on_list.size() + off_list.size():
		if k == on_list.size() and not off_list.is_empty():
			friends_box.add_child(_flist_head("OFFLINE  •  %d" % off_list.size(), Color(1, 1, 1, 0.5)))
		var pair: Array = on_list[k] if k < on_list.size() else off_list[k - on_list.size()]
		var f: Dictionary = pair[0]
		var p: Dictionary = pair[1]
		var online := bool(p.get("online", false))
		var status := str(p.get("status", "offline")) if online else "offline"
		var dc := Color("3ddc84") if online else Color(0.5, 0.5, 0.55)
		if status == "jogando":
			dc = Color("ffb020")
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", sbox(Color(0.06, 0.1, 0.17, 0.96) if online else Color(0.035, 0.05, 0.08, 0.88), 20, Color(dc.r, dc.g, dc.b, 0.55) if online else Color(1, 1, 1, 0.07), 2, 6))
		friends_box.add_child(row)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		row.add_child(margin(hb, 8))
		# avatar com a inicial e a bolinha de status
		var av := Control.new()
		av.custom_minimum_size = Vector2(58, 58)
		var nm := str(f.name)
		var hue := float(hash(str(f.code)) % 360) / 360.0
		var acol := Color.from_hsv(hue, 0.55, 0.75 if online else 0.4)
		var avcode := str(f.code)
		av.draw.connect(func():
			if friend_av.has(avcode):
				AV.draw(av, Vector2(29, 29), 28, str(friend_av[avcode][0]), str(friend_av[avcode][1]))
				if not online:
					av.draw_circle(Vector2(29, 29), 28, Color(0, 0, 0, 0.45))
			else:
				av.draw_circle(Vector2(29, 29), 27, acol)
				av.draw_arc(Vector2(29, 29), 27, 0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)
				var fnt: Font = ThemeDB.fallback_font
				av.draw_string(fnt, Vector2(0, 40), nm.substr(0, 1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, 58, 30, Color.WHITE)
			av.draw_circle(Vector2(49, 49), 9, Color(0.03, 0.05, 0.08))
			av.draw_circle(Vector2(49, 49), 6.5, dc))
		# tocar no avatar abre o perfil do amigo
		var avb := Button.new()
		avb.flat = true
		avb.focus_mode = Control.FOCUS_NONE
		for st2 in ["normal", "hover", "pressed", "focus"]:
			avb.add_theme_stylebox_override(st2, StyleBoxEmpty.new())
		avb.set_anchors_preset(Control.PRESET_FULL_RECT)
		avb.pressed.connect(func():
			game.net.world_send({"t": "prof", "code": avcode})
			say("Abrindo perfil..."))
		av.add_child(avb)
		hb.add_child(av)
		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", -2)
		nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nv.alignment = BoxContainer.ALIGNMENT_CENTER
		hb.add_child(nv)
		var nl := mk_lbl(nm, 22, Color.WHITE if online else Color(1, 1, 1, 0.7), 2)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		nv.add_child(nl)
		# selo de status
		var stt: String = {"online": "ONLINE", "procurando": "PROCURANDO", "jogando": "JOGANDO"}.get(status, "OFFLINE")
		var pill := Control.new()
		pill.custom_minimum_size = Vector2(240, 22)
		pill.draw.connect(func():
			var f2: Font = ThemeDB.fallback_font
			var tw: float = f2.get_string_size(stt, HORIZONTAL_ALIGNMENT_LEFT, -1, 12).x + 26.0
			pill.draw_style_box(sbox(Color(dc.r, dc.g, dc.b, 0.2), 10, Color(dc.r, dc.g, dc.b, 0.6), 1), Rect2(0, 2, tw, 19))
			pill.draw_circle(Vector2(10, 11.5), 4, dc)
			pill.draw_string(f2, Vector2(18, 16), stt, HORIZONTAL_ALIGNMENT_LEFT, 200, 12, dc.lightened(0.3)))
		nv.add_child(pill)
		var can := online and status != "jogando"
		if can:
			hb.add_child(_fr_btn(round_btn("ball", Color("1b8f4c"), "SINUCA"), _invite.bind(str(f.code), "sinuca", false)))
			hb.add_child(_fr_btn(round_btn("cards", Color("b8323a"), "TRUCO"), _invite.bind(str(f.code), "truco", false)))
			var inl := false
			for o in lobby.get("members", []):
				if str(o.code) == str(f.code):
					inl = true
			var lb := round_btn("check" if inl else "lobby", GRAY if inl else Color("8e44ad"), "NO LOBBY" if inl else "LOBBY")
			lb.disabled = inl
			hb.add_child(_fr_btn(lb, _invite.bind(str(f.code), "", true)))
			var tcode := str(f.code)
			var tnm := nm
			hb.add_child(_fr_btn(round_btn("trade", Color("d68a10"), "NEGOCIAR"), func(): game.trade.start_with(tcode, tnm)))
		elif status == "jogando":
			hb.add_child(mk_lbl("em partida...", 15, Color("ffb020"), 2))
		# conversa (funciona até com o amigo offline: ele recebe quando entrar)
		var un: int = int(game.save.get("chat_unread", {}).get(str(f.code), 0))
		var fc2 := str(f.code)
		var fn2 := nm
		hb.add_child(_fr_btn(round_btn("chat", Color("e67e22") if un > 0 else Color("2f7fd6"), "MSG", un), func(): open_pm(fc2, fn2)))
		var rb := round_btn("x", Color("3a2a30"), "", 0, 50)
		var fcode := str(f.code)
		rb.pressed.connect(func(): confirm("REMOVER AMIGO?", "Tirar %s da sua lista de amigos?" % nm, "REMOVER", _friend_remove.bind(fcode), "CANCELAR", func(): pass))
		hb.add_child(rb)
	if not fout.is_empty():
		friends_box.add_child(mk_lbl("PEDIDOS ENVIADOS (esperando aceitar)", 15, Color(1, 1, 1, 0.6), 2))
		for o in fout:
			var oh := HBoxContainer.new()
			oh.add_theme_constant_override("separation", 12)
			oh.alignment = BoxContainer.ALIGNMENT_CENTER
			friends_box.add_child(oh)
			var ol := mk_lbl("%s  (%s)" % [str(o.name), str(o.code)], 18, Color(1, 1, 1, 0.75), 2)
			ol.custom_minimum_size = Vector2(500, 0)
			ol.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			oh.add_child(ol)
			var oc := mk_btn("CANCELAR", 150, 42, GRAY, 16)
			oc.pressed.connect(_friend_cancel.bind(str(o.code)))
			oh.add_child(oc)


func _flist_head(t: String, col: Color) -> Control:
	# cabeçalho de seção da lista (bolinha colorida + nome + linha)
	var c := Control.new()
	c.custom_minimum_size = Vector2(740, 30)
	c.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		c.draw_circle(Vector2(8, 16), 5, col)
		c.draw_string(f, Vector2(22, 21), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, col)
		var tw := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		c.draw_line(Vector2(34 + tw, 16), Vector2(c.size.x - 4, 16), Color(col.r, col.g, col.b, 0.25), 1.0))
	return c


# lista vazia: ilustração + jeitos fáceis de chamar amigos (copiar código / mandar no WhatsApp)
func _friends_empty() -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var art := Control.new()
	art.custom_minimum_size = Vector2(740, 170)
	art.draw.connect(func():
		var c := Vector2(art.size.x / 2.0, 92)
		art.draw_circle(c, 78, Color(0.25, 0.55, 1.0, 0.08))
		art.draw_circle(c, 56, Color(0.25, 0.55, 1.0, 0.10))
		for k in 2:
			var pc := c + Vector2(-34 + k * 68, 6)
			var col := Color("6fb4ff") if k == 0 else Color("3ddc84")
			art.draw_circle(pc + Vector2(0, 3), 30, Color(0, 0, 0, 0.35))
			art.draw_circle(pc, 30, Color(0.06, 0.09, 0.15))
			art.draw_arc(pc, 30, 0, TAU, 32, col, 3.0)
			art.draw_circle(pc + Vector2(0, -8), 10, col)
			art.draw_colored_polygon(_arcpoly(pc + Vector2(0, 22), 17), col)
		var pl := c + Vector2(0, -44)
		art.draw_circle(pl, 16, Color("f4c542"))
		art.draw_line(pl + Vector2(-7, 0), pl + Vector2(7, 0), Color("3a2402"), 3.5)
		art.draw_line(pl + Vector2(0, -7), pl + Vector2(0, 7), Color("3a2402"), 3.5))
	v.add_child(art)
	var t1 := mk_lbl("Chame seus amigos para jogar!", 24, Color.WHITE, 2)
	v.add_child(t1)
	var t2 := mk_lbl("Mande seu código ou busque o amigo pelo nome (ele precisa estar online).", 16, Color(1, 1, 1, 0.6), 2)
	v.add_child(t2)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var cp := mk_btn("COPIAR MEU CÓDIGO", 260, 56, Color("16897f"), 18)
	cp.pressed.connect(func():
		DisplayServer.clipboard_set(game.my_code())
		say("Código copiado! Mande para seus amigos."))
	row.add_child(cp)
	var wa := mk_btn("CONVIDAR NO WHATSAPP", 300, 56, Color("1fa855"), 18)
	wa.pressed.connect(func():
		var msg := "Bora jogar Sinucou comigo? Me adiciona: %s  •  https://play.google.com/store/apps/details?id=br.com.goscripts.sinucou" % game.my_code()
		OS.shell_open("https://wa.me/?text=" + msg.uri_encode()))
	row.add_child(wa)
	return v


func _invite(code: String, g: String, to_lobby: bool) -> void:
	if to_lobby and not in_lobby():
		lobby_create_ask(code)
		return
	if to_lobby:
		g = game.net_game
	else:
		game.net_game = g
	var stk := 0 if to_lobby else int(game.save.get("bet_on", 0))
	game.net.world_send({"t": "invite", "code": code, "game": g, "lobby": to_lobby, "stake": stk})
	say("Enviando convite..." if stk <= 0 else "Enviando convite (valendo %d moedas)..." % stk)


func show_invite(from: String, nm: String, g: String, to_lobby := false, stake := 0, is_tour := false, rule := "classic") -> void:
	for c in invite_box.get_children():
		c.queue_free()
	invite_box.add_child(mk_lbl("CONVITE!", 34, Color("f4c542"), 6))
	if to_lobby and is_tour:
		invite_box.add_child(mk_lbl("%s te chamou para um TORNEIO de %s" % [nm, "TRUCO" if g == "truco" else "SINUCA"], 22, Color.WHITE, 3))
		invite_box.add_child(mk_lbl("Mata-mata 1x1 até sair o campeão." + ("" if stake <= 0 else "  Inscrição: %d moedas." % stake), 17, Color("ffe066"), 2))
	elif to_lobby:
		invite_box.add_child(mk_lbl("%s te chamou para o LOBBY de %s" % [nm, "TRUCO" if g == "truco" else "SINUCA"], 22, Color.WHITE, 3))
		invite_box.add_child(mk_lbl("Vocês procuram mesa juntos, no mesmo time (2 contra 2).", 17, Color(1, 1, 1, 0.75), 2))
	else:
		invite_box.add_child(mk_lbl("%s te chamou para um x1 de %s" % [nm, "TRUCO" if g == "truco" else "SINUCA"], 22, Color.WHITE, 3))
		if stake > 0:
			invite_box.add_child(mk_lbl("APOSTA: %d moedas cada  •  quem ganhar leva %d" % [stake, stake * 2], 19, Color("ffe066"), 3))
			if int(game.save.coins) < stake:
				invite_box.add_child(mk_lbl("Você não tem moedas suficientes para essa aposta.", 16, Color("ff8a80"), 2))
	if g != "truco" and not is_tour and rule != "classic" and RULE_INFO.has(rule):
		invite_box.add_child(mk_lbl("REGRA: %s  —  %s" % [RULE_INFO[rule][0], RULE_INFO[rule][1]], 16, Color("ffb347"), 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	invite_box.add_child(row)
	var ac := mk_btn("ACEITAR", 180, 60, GREEN, 24)
	ac.pressed.connect(func():
		invite_panel.visible = false
		if truco_node != null and is_instance_valid(truco_node):
			say("Termine a partida atual antes.")
			return
		game.net_game = g
		game.net.world_send({"t": "accept", "from": from, "game": g, "lobby": to_lobby, "stake": stake, "coins": int(game.save.coins)}))
	row.add_child(ac)
	var rc := mk_btn("RECUSAR", 180, 60, GRAY, 24)
	rc.pressed.connect(func():
		invite_panel.visible = false
		game.net.world_send({"t": "decline", "from": from}))
	row.add_child(rc)
	if to_lobby and OS.get_cmdline_user_args().has("--autolobby"):
		get_tree().create_timer(1.0).timeout.connect(func(): ac.pressed.emit())
	invite_panel.visible = true
	invite_panel.reset_size()
	await get_tree().process_frame
	invite_panel.position = (root.size - invite_panel.size) / 2.0
	root.move_child(invite_panel, root.get_child_count() - 1)


func _build_truco_menu() -> void:
	var v := mk_screen("truco", 14)
	var scr: Control = screens["truco"]
	var bg := Control.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mesa: Texture2D = load("res://cards/mesa.jpg")
	var faces := [load("res://cards/face_6_2.png"), load("res://cards/face_4_1.png"), load("res://cards/face_5_0.png"), load("res://cards/face_6_3.png"), load("res://cards/face_4_2.png"), load("res://cards/face_5_3.png")]
	var bgf := func():
		var w := bg.size.x
		var h := bg.size.y
		bg.draw_texture_rect(mesa, Rect2(0, 0, w, h), false)
		bg.draw_rect(Rect2(0, 0, w, h), Color(0, 0, 0, 0.25))
		for side in [-1, 1]:
			for k in 3:
				var ang: float = (float(k) - 1.0) * 0.26 + side * 0.18
				var base: Vector2 = Vector2(w / 2.0 + side * (w / 2.0 - 165.0), h - 30.0)
				bg.draw_set_transform(base, ang, Vector2.ONE)
				var cr := Rect2(-62, -250, 124, 178)
				bg.draw_style_box(sbox(Color(0, 0, 0, 0.35), 12), Rect2(cr.position + Vector2(4, 6), cr.size))
				bg.draw_style_box(sbox(Color("fbfaf4"), 12, Color(0.2, 0.2, 0.2, 0.6), 1), cr)
				var tx: Texture2D = faces[k + (0 if side < 0 else 3)]
				bg.draw_texture_rect(tx, Rect2(cr.position.x + 12, cr.position.y + 8, cr.size.x - 24, cr.size.y - 16), false)
		bg.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	bg.draw.connect(bgf)
	scr.add_child(bg)
	scr.move_child(bg, 0)
	v.add_child(mk_lbl("TRUCO PAULISTA", 52, Color("f4c542"), 10))
	v.add_child(mk_lbl("◆   CONTRA A IA GOSCRIPTS   ◆", 18, Color(1, 1, 1, 0.7), 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var c1 := mode_card("1 CONTRA 1", "Você contra a IA", "tr1", Color("b8323a"), "VITÓRIA +50")
	c1.pressed.connect(open_truco.bind(2))
	var c2 := mode_card("2 CONTRA 2", "Você e um parceiro IA", "tr2", BLUE, "VITÓRIA +70")
	c2.pressed.connect(open_truco.bind(4))
	row.add_child(c1)
	row.add_child(c2)
	var tsp := PanelContainer.new()
	tsp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tsp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.85), 28, Color(0.96, 0.77, 0.26, 0.45), 2, 10))
	v.add_child(tsp)
	var tsh := HBoxContainer.new()
	tsh.add_theme_constant_override("separation", 10)
	tsp.add_child(margin(tsh, 8))
	tsh.add_child(mk_lbl("APOSTA CONTRA A IA:", 17, Color("f4c542"), 2))
	tsh.add_child(stake_row("bet_tr", [0, 50, 100]))
	bet_hint_tr = mk_lbl("", 15, Color("ffe066"), 2)
	bet_hint_tr.custom_minimum_size = Vector2(250, 0)
	tsh.add_child(bet_hint_tr)
	var ob := icon_btn("JOGAR ONLINE  •  1x1 OU 2x2", "globe", Color("1f6fd0"), 560)
	ob.custom_minimum_size = Vector2(560, 56)
	ob.pressed.connect(open_online_pick.bind("truco"))
	v.add_child(ob)
	var rl := mk_lbl("Manilhas: a carta seguinte à vira  •  Zap > Copas > Espada > Ouros\nTRUCO 3 → SEIS → NOVE → DOZE  •  Jogo até 12 tentos  •  Mão de 11 e mão de ferro", 16, Color(1, 1, 1, 0.75), 3)
	v.add_child(rl)
	var back := mk_btn("◀  VOLTAR", 240, 58, GRAY, 26)
	back.pressed.connect(show_screen.bind("main"))
	v.add_child(back)


func open_truco(players: int, tut: bool = false) -> void:
	show_screen("")
	dim.visible = false
	game.paused = true
	if truco_node != null and is_instance_valid(truco_node):
		truco_node.queue_free()
	truco_node = load("res://truco.gd").new()
	truco_node.tut = tut
	root.add_child(truco_node)
	root.move_child(truco_node, root.get_child_count() - 1)
	truco_node.setup(game, players)


func open_truco_net(role: String, info) -> void:
	if not (info is Dictionary):
		info = {"names": [game.my_name(), str(info)], "peers": {1: 2}} if role == "host" else {}
	show_screen("")
	dim.visible = false
	game.paused = true
	if truco_node != null and is_instance_valid(truco_node):
		truco_node.queue_free()
	truco_node = load("res://truco.gd").new()
	root.add_child(truco_node)
	root.move_child(truco_node, root.get_child_count() - 1)
	var np := 2
	if info is Dictionary and info.has("names"):
		np = info.names.size()
	truco_node.setup(game, np, false, role, info)


func close_truco() -> void:
	if truco_node != null and is_instance_valid(truco_node):
		truco_node.queue_free()
	truco_node = null
	game.paused = false
	if in_lobby():
		back_to_lobby()
	else:
		show_screen("truco")


func _set_diff(i: int) -> void:
	call_deferred("_stake_paint", "bet_ai")
	diff_sel = i
	var cols := [GREEN, GOLD, RED]
	var descs := ["Erra mais  •  vitória +50", "Equilibrada  •  vitória +75", "Precisa e com efeito  •  vitória +100"]
	for k in diff_btns.size():
		var b: Button = diff_btns[k]
		var col: Color = cols[k] if k == i else Color(0.13, 0.17, 0.24)
		var bc: Color = Color.WHITE if k == i else Color(1, 1, 1, 0.2)
		b.add_theme_stylebox_override("normal", sbox(col, 20, bc, 3 if k == i else 2, 8 if k == i else 0))
		b.add_theme_stylebox_override("hover", sbox(col.lightened(0.12), 20, Color.WHITE, 3, 8))
	if diff_desc != null:
		diff_desc.text = descs[i]


func _start(m: int) -> void:
	show_screen("")
	game.start_game(m, diff_sel)


# ---------------------------------------------------------------- roleta diária
func _build_roleta() -> void:
	var scr := mk_screen("roleta", 6)
	add_bg("roleta", "res://assets/menu_bg.jpg", 0.35)
	var row0 := HBoxContainer.new()
	row0.add_theme_constant_override("separation", 30)
	row0.alignment = BoxContainer.ALIGNMENT_CENTER
	scr.add_child(row0)
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(520, 560)
	row0.add_child(holder)
	# raios de luz girando atrás da roleta
	wheel_rays = Control.new()
	wheel_rays.size = Vector2(700, 700)
	wheel_rays.position = Vector2(260 - 350, 300 - 350)
	wheel_rays.pivot_offset = Vector2(350, 350)
	wheel_rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel_rays.draw.connect(func():
		var c := Vector2(350, 350)
		for k in 18:
			var a0 := float(k) * TAU / 18.0
			wheel_rays.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a0 - 0.08) * 350.0, c + Vector2.from_angle(a0 + 0.08) * 350.0]), Color(1.0, 0.85, 0.4, 0.05))
		for k in 5:
			wheel_rays.draw_circle(c, 120.0 + k * 45.0, Color(1.0, 0.8, 0.3, 0.025)))
	holder.add_child(wheel_rays)
	# base (pé) da roleta
	var base := Control.new()
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.draw.connect(func():
		var bc := Vector2(260, 520)
		base.draw_colored_polygon(PackedVector2Array([bc + Vector2(-70, -60), bc + Vector2(70, -60), bc + Vector2(110, 26), bc + Vector2(-110, 26)]), Color("5a3a12"))
		base.draw_colored_polygon(PackedVector2Array([bc + Vector2(-60, -60), bc + Vector2(60, -60), bc + Vector2(92, 18), bc + Vector2(-92, 18)]), Color("8a5a1c"))
		base.draw_style_box(sbox(Color("f4c542"), 8, Color("8a5a10"), 2), Rect2(bc + Vector2(-120, 18), Vector2(240, 18))))
	holder.add_child(base)
	wheel = Control.new()
	wheel.size = Vector2(440, 440)
	wheel.position = Vector2(40, 80)
	wheel.pivot_offset = Vector2(220, 220)
	wheel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel.draw.connect(_draw_wheel)
	holder.add_child(wheel)
	# aro dourado com luzes piscando, ponteiro e o botão do meio (não giram)
	wheel_rim = Control.new()
	wheel_rim.set_anchors_preset(Control.PRESET_FULL_RECT)
	wheel_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wheel_rim.draw.connect(_draw_wheel_rim)
	holder.add_child(wheel_rim)
	var hub := Button.new()
	hub.flat = true
	hub.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed", "focus"]:
		hub.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	hub.position = Vector2(260 - 58, 300 - 58)
	hub.size = Vector2(116, 116)
	hub.pressed.connect(_spin)
	holder.add_child(hub)
	# ---- painel da direita
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", sbox(Color(0.03, 0.05, 0.1, 0.92), 28, Color(0.96, 0.77, 0.26, 0.6), 2, 16))
	row0.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	rv.custom_minimum_size = Vector2(430, 0)
	rp.add_child(margin(rv, 22))
	var tt := Control.new()
	tt.custom_minimum_size = Vector2(430, 70)
	tt.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		tt.draw_string_outline(f, Vector2(0, 44), "ROLETA DIÁRIA", HORIZONTAL_ALIGNMENT_CENTER, 430, 40, 8, Color("3a2402"))
		tt.draw_string(f, Vector2(0, 44), "ROLETA DIÁRIA", HORIZONTAL_ALIGNMENT_CENTER, 430, 40, Color("f7c33a"))
		tt.draw_string(f, Vector2(0, 66), "1 giro grátis por dia  •  giros extras no Passe", HORIZONTAL_ALIGNMENT_CENTER, 430, 15, Color(1, 1, 1, 0.6)))
	rv.add_child(tt)
	rv.add_child(_section("PRÊMIOS POSSÍVEIS"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 8)
	rv.add_child(grid)
	var tot := 0
	for w in game.WHEEL:
		tot += int(w[2])
	var order := range(game.WHEEL.size())
	order.sort_custom(func(a, b): return (int(game.WHEEL[a][1]) * (40 if game.WHEEL[a][0] == "g" else 1)) > (int(game.WHEEL[b][1]) * (40 if game.WHEEL[b][0] == "g" else 1)))
	for i in order:
		var w: Array = game.WHEEL[i]
		var chance := float(w[2]) / float(tot)
		var rar := "LENDÁRIO" if chance <= 0.03 else ("ÉPICO" if chance <= 0.07 else ("RARO" if chance <= 0.13 else "COMUM"))
		var rc: Color = {"LENDÁRIO": Color("ffd34a"), "ÉPICO": Color("c084ff"), "RARO": Color("5aa9ff"), "COMUM": Color(1, 1, 1, 0.6)}[rar]
		var cell := Control.new()
		cell.custom_minimum_size = Vector2(210, 44)
		var isg: bool = w[0] == "g"
		var val := int(w[1])
		cell.draw.connect(func():
			var f: Font = ThemeDB.fallback_font
			cell.draw_style_box(sbox(Color(1, 1, 1, 0.05), 12, Color(rc.r, rc.g, rc.b, 0.4), 1), Rect2(0, 0, 210, 44))
			if isg:
				_gem(cell, Vector2(24, 22), 12)
			else:
				_coin(cell, Vector2(24, 22), 12)
			cell.draw_string(f, Vector2(44, 21), ("%d GRANA" % val) if isg else ("%d moedas" % val), HORIZONTAL_ALIGNMENT_LEFT, 160, 17, Color.WHITE)
			cell.draw_string(f, Vector2(44, 38), rar, HORIZONTAL_ALIGNMENT_LEFT, 160, 11, rc))
		grid.add_child(cell)
	spin_lbl = mk_lbl("", 17, Color(1, 1, 1, 0.85), 3)
	spin_lbl.custom_minimum_size = Vector2(430, 48)
	spin_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(spin_lbl)
	spin_btn = mk_btn("GIRAR", 430, 66, GREEN, 30)
	spin_btn.pressed.connect(_spin)
	rv.add_child(spin_btn)
	var back := mk_btn("◀  VOLTAR", 430, 54, GRAY, 22)
	back.pressed.connect(func():
		if not spinning:
			show_screen("main"))
	rv.add_child(back)


func _coin(c: CanvasItem, p: Vector2, r: float) -> void:
	draw_coin(c, p, r)


func _gem(c: CanvasItem, p: Vector2, r: float) -> void:
	var pts := PackedVector2Array([p + Vector2(-r, -r * 0.3), p + Vector2(-r * 0.5, -r * 0.85), p + Vector2(r * 0.5, -r * 0.85), p + Vector2(r, -r * 0.3), p + Vector2(0, r)])
	c.draw_colored_polygon(pts, Color("a463ff"))
	c.draw_colored_polygon(PackedVector2Array([p + Vector2(-r * 0.5, -r * 0.85), p + Vector2(r * 0.5, -r * 0.85), p + Vector2(r * 0.25, -r * 0.3), p + Vector2(-r * 0.25, -r * 0.3)]), Color("e2c4ff"))
	c.draw_line(p + Vector2(-r, -r * 0.3), p + Vector2(r, -r * 0.3), Color(1, 1, 1, 0.5), 1.0)


func _draw_wheel() -> void:
	var c := Vector2(220, 220)
	var n: int = game.WHEEL.size()
	var step := TAU / float(n)
	var f: Font = ThemeDB.fallback_font
	var R := 196.0
	var pal := [[Color("2f7fd6"), Color("16407a")], [Color("1fa85a"), Color("0d5a30")], [Color("e05050"), Color("7a1c1c")], [Color("f2a91f"), Color("8a5208")], [Color("ff8a3d"), Color("8a3a0a")], [Color("17a3a3"), Color("0a4f55")]]
	for i in n:
		var a0 := float(i) * step - PI / 2.0
		var w: Array = game.WHEEL[i]
		var cc: Array = pal[i % pal.size()]
		if w[0] == "g":
			cc = [Color("9b4dff"), Color("3d1478")]
		elif int(w[1]) >= 1000:
			cc = [Color("2b2b33"), Color("09090c")]
		# fatia com degradê: escura no meio, clara na borda
		for ring in 6:
			var r0 := R * float(ring) / 6.0
			var r1 := R * float(ring + 1) / 6.0
			var col: Color = (cc[1] as Color).lerp(cc[0], float(ring) / 5.0)
			var pts := PackedVector2Array()
			for k in 11:
				pts.append(c + Vector2.from_angle(a0 + step * float(k) / 10.0) * r1)
			for k in 11:
				pts.append(c + Vector2.from_angle(a0 + step * float(10 - k) / 10.0) * r0)
			wheel.draw_colored_polygon(pts, col)
		wheel.draw_line(c, c + Vector2.from_angle(a0) * R, Color(1, 0.9, 0.6, 0.85), 3.0)
		var mid := a0 + step / 2.0
		wheel.draw_set_transform(c, mid + PI / 2.0, Vector2.ONE)
		var big: bool = int(w[1]) >= 1000 and w[0] != "g"
		if w[0] == "g":
			_gem(wheel, Vector2(0, -150), 17)
		else:
			_coin(wheel, Vector2(0, -150), 16 if not big else 19)
		var txt: String = str(int(w[1])) if not big else "1K"
		var tc := Color.WHITE if not big else Color("ffd34a")
		wheel.draw_string_outline(f, Vector2(-60, -100), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 34, 7, Color(0, 0, 0, 0.55))
		wheel.draw_string(f, Vector2(-60, -100), txt, HORIZONTAL_ALIGNMENT_CENTER, 120, 34, tc)
		wheel.draw_string(f, Vector2(-60, -80), "GRANA" if w[0] == "g" else "MOEDAS", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(1, 1, 1, 0.75))
		wheel.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# brilho de vidro por cima
	wheel.draw_arc(c, R * 0.82, PI * 1.08, PI * 1.62, 30, Color(1, 1, 1, 0.08), R * 0.3)


func _draw_wheel_rim() -> void:
	var c := Vector2(260, 300)
	var rc := wheel_rim
	var t := anim_t
	rc.draw_arc(c + Vector2(0, 8), 214, 0, TAU, 80, Color(0, 0, 0, 0.35), 26)
	rc.draw_arc(c, 212, 0, TAU, 80, Color("8a5a10"), 26)
	rc.draw_arc(c, 214, 0, TAU, 80, Color("f4c542"), 20)
	rc.draw_arc(c, 223, 0, TAU, 80, Color("fff0b0"), 2)
	rc.draw_arc(c, 204, 0, TAU, 80, Color("b07d12"), 3)
	# lâmpadas piscando (mais rápido enquanto gira)
	var sp := 9.0 if spinning else 3.0
	for i in 24:
		var p := c + Vector2.from_angle(float(i) * TAU / 24.0 - PI / 2.0) * 214.0
		var on := (int(t * sp) + i) % 2 == 0
		rc.draw_circle(p, 8.5, Color(0, 0, 0, 0.3))
		rc.draw_circle(p, 6.5, Color("fff6c8") if on else Color("c98a12"))
		if on:
			rc.draw_circle(p, 11, Color(1, 0.95, 0.6, 0.25))
	# ponteiro
	var pc := c + Vector2(0, -222)
	var tilt := wheel_tick * 0.45
	rc.draw_set_transform(pc, tilt, Vector2.ONE)
	rc.draw_colored_polygon(PackedVector2Array([Vector2(-24, -22), Vector2(24, -22), Vector2(0, 34)]), Color(0, 0, 0, 0.35))
	rc.draw_colored_polygon(PackedVector2Array([Vector2(-22, -26), Vector2(22, -26), Vector2(0, 30)]), Color("c0392b"))
	rc.draw_colored_polygon(PackedVector2Array([Vector2(-22, -26), Vector2(0, -26), Vector2(0, 30)]), Color("e74c3c"))
	rc.draw_polyline(PackedVector2Array([Vector2(-22, -26), Vector2(22, -26), Vector2(0, 30), Vector2(-22, -26)]), Color("fff0b0"), 3.0)
	rc.draw_circle(Vector2(0, -14), 7, Color("f4c542"))
	rc.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# botão do meio
	var can: bool = game.can_spin() and not spinning
	var pulse := 1.0 + (0.05 * sin(t * 5.0) if can else 0.0)
	rc.draw_circle(c + Vector2(0, 5), 60 * pulse, Color(0, 0, 0, 0.4))
	rc.draw_circle(c, 60 * pulse, Color("8a5a10"))
	rc.draw_circle(c, 55 * pulse, Color("f4c542"))
	rc.draw_circle(c, 46 * pulse, Color("1fa85a") if can else Color("3b4556"))
	rc.draw_arc(c, 46 * pulse, PI * 1.1, PI * 1.9, 20, Color(1, 1, 1, 0.3), 4)
	var f: Font = ThemeDB.fallback_font
	rc.draw_string_outline(f, c + Vector2(-50, 9), "GIRAR" if can else ("..." if spinning else "AMANHÃ"), HORIZONTAL_ALIGNMENT_CENTER, 100, 22 if can or spinning else 17, 5, Color(0, 0, 0, 0.45))
	rc.draw_string(f, c + Vector2(-50, 9), "GIRAR" if can else ("..." if spinning else "AMANHÃ"), HORIZONTAL_ALIGNMENT_CENTER, 100, 22 if can or spinning else 17, Color.WHITE)


func _roleta_refresh() -> void:
	if mini != null:
		mini.refresh_tabs()
	var ex: int = int(game.save.get("spins", 0))
	if game.can_spin():
		var daily: bool = str(game.save.spin_day) != game.today_str()
		spin_lbl.text = ("Giro grátis de hoje disponível!" if daily else "Usando giro extra do Passe.") + ("   •   Giros extras: %d" % ex if ex > 0 else "")
		spin_btn.disabled = false
		spin_btn.text = "GIRAR"
	else:
		var tm := Time.get_time_dict_from_system()
		var left := (23 - int(tm.hour)) * 3600 + (59 - int(tm.minute)) * 60 + (60 - int(tm.second))
		spin_lbl.text = "Você já girou hoje. Próximo giro grátis em %dh %02dmin." % [left / 3600, (left % 3600) / 60]
		spin_btn.disabled = true
		spin_btn.text = "AMANHÃ"


func _spin() -> void:
	if spinning or not game.can_spin():
		return
	spinning = true
	spin_btn.disabled = true
	var i: int = game.spin_pick()
	var txt: String = game.spin_award(i)
	game.mission_event("spin", 1)
	var step := TAU / float(game.WHEEL.size())
	var jitter := randf_range(-0.32, 0.32) * step
	wheel.rotation = fposmod(wheel.rotation, TAU)
	var target := -(float(i) * step + step / 2.0) - TAU * 6.0 + jitter
	var tw := create_tween()
	tw.tween_property(wheel, "rotation", target, 4.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		spinning = false
		var wv: Array = game.WHEEL[i]
		var rw: Dictionary = {"grana": int(wv[1])} if wv[0] == "g" else {"coins": int(wv[1])}
		show_reward("Prêmio da Roleta", txt.trim_suffix("!").to_upper(), rw)
		refresh_top()
		_roleta_refresh())


# ---------------------------------------------------------------- passe de nível
func _build_passe() -> void:
	var v := mk_screen("passe", 10)
	add_bg("passe", "res://assets/menu_bg.jpg", 0.25)  # mesmo fundo do lobby em todos os menus (e a mesa atrás não gasta nada)
	v.add_child(mk_lbl("PASSE DE NÍVEL", 50, Color("f4c542"), 10))
	pass_head = mk_lbl("", 20, Color(1, 1, 1, 0.85), 3)
	v.add_child(pass_head)
	pass_bar = ProgressBar.new()
	pass_bar.custom_minimum_size = Vector2(520, 14)
	pass_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pass_bar.show_percentage = false
	pass_bar.add_theme_stylebox_override("background", sbox(Color(0, 0, 0, 0.55), 7))
	pass_bar.add_theme_stylebox_override("fill", sbox(GOLD, 7))
	v.add_child(pass_bar)
	pass_scroll = ScrollContainer.new()
	pass_scroll.custom_minimum_size = Vector2(1120, 330)
	pass_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(pass_scroll)
	pass_row = HBoxContainer.new()
	pass_row.add_theme_constant_override("separation", 12)
	pass_scroll.add_child(pass_row)
	v.add_child(mk_lbl("Ganhe XP jogando: vitória +35  •  derrota +15   |   níveis 1-100: 100 XP  •  101-125: 250 XP  •  126-150: 350 XP", 16, Color(1, 1, 1, 0.6)))
	var back := mk_btn("◀  VOLTAR", 240, 58, GRAY, 26)
	back.pressed.connect(show_screen.bind("main"))
	v.add_child(back)


# estado de cada cartão do passe (só refaz o cartão que mudou: abrir o passe não engasga)
var _pass_state := {}
var _pass_cards := {}
var _pass_building := false
var _pass_dirty := false


func _pass_card(lv: int, lvl: int) -> Control:
	var got: bool = game.save.pass_got.has(lv)
	var open: bool = lv <= lvl
	var r: Dictionary = game.pass_reward(lv)
	var big: bool = r.has("item")
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(170 if big else 150, 316)
	var bc: Color = GOLD if (open and not got) else (Color(1, 1, 1, 0.18) if not big else Color("a24cff"))
	card.add_theme_stylebox_override("panel", sbox(Color(0.03, 0.06, 0.1, 0.92) if open else Color(0.02, 0.03, 0.05, 0.85), 20, bc, 3, 8))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	card.add_child(margin(vb, 10))
	vb.add_child(mk_lbl("NÍVEL %d" % lv, 22, Color("f4c542") if open else Color(1, 1, 1, 0.45), 4))
	var ic: Control
	if r.has("item"):
		var item: Dictionary = {}
		for it in game.FELTS + game.CUES + game.RAILS:
			if it.id == r.item:
				item = it
		ic = Control.new()
		ic.custom_minimum_size = Vector2(130, 90)
		ic.clip_contents = true
		if item.has("shaft"):
			_cue_preview(ic, item, Vector2(56, 52), 120.0, -30.0, 16.0, 0.6, [])
		else:
			_mini_table(ic, item, 130.0)
	elif r.has("spins"):
		ic = Control.new()
		ic.custom_minimum_size = Vector2(64, 64)
		var icn: Control = ic
		var sf := func():
			var cc := [Color("2f7fd6"), Color("1fa85a"), Color("c94444"), Color("e3a928"), Color("8e44ad"), Color("16897f")]
			for k in 6:
				var pts := PackedVector2Array([Vector2(32, 32)])
				for j in 7:
					pts.append(Vector2(32, 32) + Vector2.from_angle(float(k) * TAU / 6.0 + float(j) * TAU / 36.0) * 28.0)
				icn.draw_colored_polygon(pts, cc[k])
			icn.draw_arc(Vector2(32, 32), 29, 0, TAU, 32, Color("f4c542"), 3.0)
			icn.draw_circle(Vector2(32, 32), 7, Color("1b1e2b"))
			icn.draw_colored_polygon(PackedVector2Array([Vector2(25, 0), Vector2(39, 0), Vector2(32, 12)]), Color("c0392b"))
		ic.draw.connect(sf)
	elif r.has("grana"):
		ic = grana_icon(64)
	else:
		ic = coin_icon(64)
	ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not open:
		ic.modulate = Color(1, 1, 1, 0.35)
	vb.add_child(ic)
	var lb := mk_lbl(r.txt, 17, Color.WHITE if open else Color(1, 1, 1, 0.5), 3)
	lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lb.custom_minimum_size = Vector2(130, 48)
	vb.add_child(lb)
	var b: Button
	if got:
		b = mk_btn("✓ PEGO", 130, 50, Color(0.12, 0.3, 0.2), 20)
		b.disabled = true
	elif open:
		b = mk_btn("PEGAR", 130, 50, GREEN, 22)
		b.pressed.connect(_pass_claim.bind(lv))
	else:
		b = mk_btn("BLOQUEADO", 130, 50, GRAY, 16)
		b.disabled = true
	vb.add_child(b)
	return card


func _pass_refresh() -> void:
	var lvl: int = game.player_level()
	var xl: Vector2i = game.xp_in_level()
	pass_head.text = "%s  •  termina em %d dias   •   Seu nível: %d   •   %d/%d XP" % [str(game.SEASON.name), game.season_days_left(), lvl, xl.x, xl.y]
	pass_bar.value = int(game.xp_norm()) % 100
	var first := -1
	var gotset := {}
	for x in game.save.pass_got:
		gotset[int(x)] = true
	for lv in range(2, mini(lvl, game.PASS_MAX) + 1):
		if not gotset.has(lv):
			first = lv
			break
	var target := first if first != -1 else mini(lvl, game.PASS_MAX)
	_pass_build(lvl, target)


# monta/atualiza os cartões aos poucos (no máximo ~4 ms por quadro), começando pelos que aparecem
func _pass_build(lvl: int, target: int = -1, budget: int = 4000) -> void:
	if target >= 0:
		get_tree().create_timer(0.05).timeout.connect(func(): pass_scroll.scroll_horizontal = maxi(0, (target - 2) * 162 - 320))
	if _pass_building:
		_pass_dirty = true
		return
	_pass_building = true
	_pass_dirty = false
	var t0 := Time.get_ticks_usec()
	var gotset := {}
	for x in game.save.pass_got:
		gotset[int(x)] = true
	for lv in range(2, game.PASS_MAX + 1):
		var stt := "g" if gotset.has(lv) else ("o" if lv <= lvl else "c")
		if _pass_state.get(lv, "") == stt and is_instance_valid(_pass_cards.get(lv)):
			continue
		var old: Control = _pass_cards.get(lv)
		var card := _pass_card(lv, lvl)
		if old != null and is_instance_valid(old):
			var idx := old.get_index()
			pass_row.add_child(card)
			pass_row.move_child(card, idx)
			old.queue_free()
		else:
			pass_row.add_child(card)
		_pass_cards[lv] = card
		_pass_state[lv] = stt
		if Time.get_ticks_usec() - t0 > (4000 if cur == "passe" else budget):
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
	_pass_building = false
	# se algo mudou enquanto montava (pegou prêmio, subiu de nível), confere de novo
	if _pass_dirty or lvl != game.player_level():
		_pass_build(game.player_level())


# deixa o passe pronto em segundo plano (menu parado), para abrir na hora depois
func pass_prebuild() -> void:
	if pass_row != null and _pass_cards.is_empty():
		_pass_build(game.player_level(), -1, 2500)


func _pass_claim(lv: int) -> void:
	if game.pass_claim(lv):
		var r: Dictionary = game.pass_reward(lv)
		show_reward("Passe de Nível  •  Nível %d" % lv, str(r.txt).to_upper(), r)
		refresh_top()
		_pass_refresh()


# ---------------------------------------------------------------- loja
func _build_shop() -> void:
	var v := mk_screen("shop", 12)
	add_bg("shop", "res://assets/menu_bg.jpg", 0.25)  # mesmo fundo do lobby em todos os menus (e a mesa atrás não gasta nada)
	shop_title = mk_lbl("LOJA", 52, Color("f4c542"), 10)
	v.add_child(shop_title)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 14)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(tabs)
	for k in [["felt", "MESAS"], ["rail", "BORDAS"], ["cue", "TACOS"], ["elite", "★ ELITE"], ["deck", "BARALHOS"], ["wfx", "EFEITOS"]]:
		var b := mk_btn(k[1], 152, 54, GRAY, 20)
		b.pressed.connect(_shop_tab.bind(k[0]))
		tab_btns[k[0]] = b
		tabs.add_child(b)
	for k in [["cue", "TACOS"], ["felt", "MESAS"], ["rail", "BORDAS"], ["deck", "BARALHOS"], ["wfx", "EFEITOS"], ["gift", "PRESENTES"]]:
		var sb := mk_btn(k[1], 168, 54, GRAY, 20)
		sb.pressed.connect(_inv_sub.bind(k[0]))
		inv_btns[k[0]] = sb
		tabs.add_child(sb)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 8)
	srow.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(srow)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1120, 416)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	srow.add_child(sc)
	shop_scroll = sc
	shop_row = HBoxContainer.new()
	shop_row.add_theme_constant_override("separation", 16)
	sc.add_child(shop_row)
	var back := mk_btn("VOLTAR", 240, 58, GRAY, 28)
	back.pressed.connect(show_screen.bind("main"))
	v.add_child(back)
	_shop_tab("felt")


func _cue_preview(pv: Control, it: Dictionary, center: Vector2, clen: float, ang_deg: float, thick: float, fxs: float, store: Array) -> void:
	var mythic: bool = it.has("theme")
	if mythic:
		thick *= 2.2
	var cr := ColorRect.new()
	cr.size = Vector2(clen, thick)
	cr.position = center - cr.size / 2.0
	cr.pivot_offset = cr.size / 2.0
	cr.rotation_degrees = ang_deg
	var cm := ShaderMaterial.new()
	cm.shader = load("res://shaders/cue.gdshader")
	if mythic:
		cm.shader = load("res://shaders/cue_mythic.gdshader")
		cm.set_shader_parameter("theme", int(it.theme))
		cm.set_shader_parameter("glow", it.glow)
		cm.set_shader_parameter("pad", 2.2)
		cm.set_shader_parameter("ulen", clen / (thick / 2.2 / 2.0))
	cm.set_shader_parameter("shaft", it.shaft)
	cm.set_shader_parameter("butt", it.butt)
	cm.set_shader_parameter("accent", it.accent)
	cm.set_shader_parameter("ring", it.ring)
	cm.set_shader_parameter("wrap", it.wrap)
	cm.set_shader_parameter("pat", int(it.pat))
	cm.set_shader_parameter("shine", int(it.get("shine", 0)))
	cm.set_shader_parameter("butt2", it.get("butt2", it.butt))
	cr.material = cm
	pv.add_child(cr)
	var kind: String = it.get("fx", "")
	if kind == "":
		return
	var fxn := Control.new()
	fxn.set_anchors_preset(Control.PRESET_FULL_RECT)
	fxn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fxa := Control.new()
	fxa.set_anchors_preset(Control.PRESET_FULL_RECT)
	fxa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var am := CanvasItemMaterial.new()
	am.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	fxa.material = am
	var ang := deg_to_rad(ang_deg)
	var butt := center + Vector2.from_angle(ang) * (clen / 2.0)
	var fdn := func():
		var sn := FxScript.Sink.new()
		sn.t = fxn
		fxn.draw_set_transform(butt)
		FxScript.draw(sn, FxScript.Sink.new(), kind, fx_t, ang, fxs)
		sn.flush()
	var fda := func():
		var sa := FxScript.Sink.new()
		sa.t = fxa
		fxa.draw_set_transform(butt)
		FxScript.draw(FxScript.Sink.new(), sa, kind, fx_t, ang, fxs)
		sa.flush()
	fxn.draw.connect(fdn)
	fxa.draw.connect(fda)
	pv.add_child(fxn)
	pv.add_child(fxa)
	store.append(fxn)
	store.append(fxa)


var _month_key := ""


func _month_refresh() -> void:
	if month_box == null:
		return
	# só remonta o painel de ofertas quando algo que aparece nele mudou (antes remontava toda vez que
	# voltava ao menu e ao abrir OFERTAS — isso dava a engasgada)
	var sv: Dictionary = game.save
	var key := "%s|%d|%s|%d|%d|%d|%s|%d|%s" % [str(game.month_cue().id), (sv.owned as Array).size(), str(sv.cue), int(sv.coins), int(sv.get("grana", 0)),
		game.month_days_left(), str(game.event_active()), game.event_days_left() if game.event_active() else 0, str(sv.get("ev_kit", ""))]
	if key == _month_key and month_box.get_child_count() > 0:
		return
	_month_key = key
	_event_refresh()
	month_fx.clear()
	for c in month_box.get_children():
		c.queue_free()
	var it: Dictionary = game.month_cue()
	var owned: bool = game.save.owned.has(it.id)
	var rc := rare_color(str(it.rare))
	month_box.add_child(mk_lbl("★ TACO DE %s ★" % game.month_name().to_upper(), 23, Color("f4c542"), 6))
	var pv := Control.new()
	pv.custom_minimum_size = Vector2(348, 168)
	pv.clip_contents = true
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bgf := func():
		bg.draw_rect(Rect2(0, 0, 348, 168), Color(0.01, 0.02, 0.05, 0.75), true)
		bg.draw_circle(Vector2(230, 60), 120, Color(rc.r, rc.g, rc.b, 0.10))
		bg.draw_circle(Vector2(230, 60), 70, Color(rc.r, rc.g, rc.b, 0.10))
		bg.draw_rect(Rect2(1, 1, 346, 166), Color(rc.r, rc.g, rc.b, 0.5), false, 2.0)
	bg.draw.connect(bgf)
	pv.add_child(bg)
	_cue_preview(pv, it, Vector2(92, 120), 250.0, -10.0, 28.0, 0.85, month_fx)
	var tag := mk_lbl(it.rare, 15, rc, 4)
	tag.position = Vector2(10, 6)
	pv.add_child(tag)
	var ob := PanelContainer.new()
	ob.add_theme_stylebox_override("panel", sbox(RED, 14, Color.WHITE, 2, 4))
	ob.add_child(margin(mk_lbl("-30%", 22, Color.WHITE, 5), 4))
	ob.position = Vector2(270, 8)
	pv.add_child(ob)
	month_box.add_child(pv)
	month_box.add_child(mk_lbl(it.name, 28, Color.WHITE, 5))
	month_box.add_child(_stat_row("Mira", float(it.aim)))
	month_box.add_child(_stat_row("Força", float(it.pow)))
	month_box.add_child(_stat_row("Precisão", float(it.prec)))
	month_box.add_child(_stat_row("Efeito", float(it.spin)))
	var promo: int = game.month_price(it)
	var pr := HBoxContainer.new()
	pr.alignment = BoxContainer.ALIGNMENT_CENTER
	pr.add_theme_constant_override("separation", 10)
	month_box.add_child(pr)
	var old := mk_lbl(str(int(it.price)), 20, Color(1, 1, 1, 0.5))
	var oldf := func():
		old.draw_line(Vector2(0, old.size.y * 0.55), Vector2(old.size.x, old.size.y * 0.55), Color(1, 0.4, 0.4, 0.9), 2.0)
	old.draw.connect(oldf)
	pr.add_child(old)
	pr.add_child(mk_lbl("➜  %d" % promo, 26, Color("ffd35a"), 5))
	var dl: int = game.month_days_left()
	month_box.add_child(mk_lbl("Oferta termina em %d dia%s" % [dl, "" if dl == 1 else "s"], 15, Color(1, 1, 1, 0.6)))
	var btn: Button
	if game.save.cue == it.id:
		btn = mk_btn("EM USO", 330, 54, GREEN, 24)
		btn.disabled = true
	elif owned:
		btn = mk_btn("USAR", 330, 54, BLUE, 26)
		btn.pressed.connect(_month_equip.bind(it.id))
	else:
		var hbx := HBoxContainer.new()
		hbx.add_theme_constant_override("separation", 8)
		hbx.alignment = BoxContainer.ALIGNMENT_CENTER
		month_box.add_child(hbx)
		btn = mk_btn("COMPRAR  %d" % promo, 228, 54, GOLD if game.save.coins >= promo else RED, 22)
		btn.pressed.connect(_month_buy.bind(it.id, promo))
		hbx.add_child(btn)
		var gp: int = game.grana_price(it, true)
		var gb := mk_btn("◆ %d" % gp, 94, 54, PURPLE if int(game.save.grana) >= gp else GRAY, 22)
		gb.pressed.connect(_buy_grana.bind(it.id, gp, true))
		hbx.add_child(gb)
		return
	month_box.add_child(btn)


func _month_equip(id: String) -> void:
	game.save.cue = id
	game.write_save()
	_month_refresh()


func _month_buy(id: String, price: int) -> void:
	if game.save.coins < price:
		say("Moedas insuficientes! Vença partidas para ganhar mais.")
		return
	game.save.coins -= price
	game.eco(-price, 0, "compra")
	game.play("cash", 0.8)
	game.save.owned.append(id)
	game.write_save()
	refresh_top()
	_month_equip(id)
	say("Taco do mês comprado!")


func _shop_nudge(dir: int) -> void:
	var tw := create_tween()
	tw.tween_property(shop_scroll, "scroll_horizontal", clampi(shop_scroll.scroll_horizontal + dir * 460, 0, 100000), 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	anim_t += delta
	# 1x1 sem ninguém em 1 minuto: começa contra a IA (não vale ranking)
	if cur == "online" and not game.net_team and not in_lobby() and _online_busy() and game.net.queued:
		var sw0 := int(solo_wait)
		solo_wait += delta
		if int(solo_wait) != sw0:
			online_status("Procurando adversário... %ds (com 60s sem ninguém, você joga contra a IA)" % int(solo_wait))
		if solo_wait > 60.0:
			solo_wait = 0.0
			game.net.stop_search()
			game.net.world_cancel()
			game.net.close()
			say("Ninguém online agora — jogando contra a IA! (não vale ranking)")
			if game.net_game == "truco":
				open_truco(2)
			else:
				show_screen("")
				game.start_game(game.Mode.AI, game.diff)
	else:
		solo_wait = 0.0
	if cur == "over" and over_fx != null:
		over_t += delta
		over_fx.queue_redraw()
		over_cards.queue_redraw()
	# economia de bateria/calor: parado no lobby (sem tocar na tela) as animações rodam a 30 quadros;
	# ao tocar, na partida, na loja etc. volta para 60
	var want := 30 if (cur == "main" and not has_modal() and Time.get_ticks_msec() - _last_input_ms > 1500) else 0
	if Engine.max_fps != want:
		Engine.max_fps = want
	_process_settings(delta)
	if cur == "roleta" and wheel_rim != null:
		wheel_rays.rotation += delta * 0.15
		# ponteiro bate em cada divisão da roleta
		var n: int = game.WHEEL.size()
		var seg := int(floor(fposmod(-wheel.rotation, TAU) / (TAU / float(n)) + 0.5))
		if spinning and seg != wheel_last_seg:
			wheel_tick = 1.0
			game.play("click", 0.35)
		wheel_last_seg = seg
		wheel_tick = maxf(0.0, wheel_tick - delta * 8.0)
		wheel_rim.queue_redraw()
	if top_av != null and topbar.visible:
		var fr := str(game.save.get("frame", ""))
		if fr == "mestre" or fr == "fogo" or str(game.save.get("av", "")) == "fire":
			top_av.queue_redraw()
	if upd_req != null and upd_bar != null and is_instance_valid(upd_bar):
		var tot := upd_req.get_body_size()
		if tot > 0:
			upd_bar.value = 100.0 * float(upd_req.get_downloaded_bytes()) / float(tot)
			upd_lbl.text = "Baixando...  %.1f de %.1f MB" % [upd_req.get_downloaded_bytes() / 1048576.0, tot / 1048576.0]
	presence_t += delta
	if presence_t > 15.0:
		presence_t = 0.0
		# na partida (cur == "") não atualiza a lista de amigos por trás: só no menu
		if cur != "amigos" and cur != "":
			presence_poll()
	if cur == "amigos":
		friends_t += delta
		if friends_t > 5.0:
			friends_t = 0.0
			friends_refresh()
	if cur == "online" and radar != null:
		if wait_left > 0.0:
			wait_left = maxf(0.0, wait_left - delta)
		fx_t += delta
		radar.queue_redraw()
		var bz: bool = _online_busy()
		if bz != _last_busy:
			_last_busy = bz
			_online_btn_refresh()
	if cur == "raspa" and mini != null:
		mini.tick(delta)
	if cur == "caixas" and mini != null:
		fx_t += delta
		_fx_frame += 1
		if _fx_frame % 2 == 0:
			for n in mini.box_btns:
				n.queue_redraw()
	# abriu uma janela (evento, compra, prêmio...) por cima das OFERTAS: o painel de ofertas sai,
	# senão as duas ficam uma em cima da outra
	if offers_layer != null and offers_layer.visible and modal_layer != null and is_instance_valid(modal_layer):
		offers_layer.visible = false
	if cur == "main":
		for hn in hero_nodes:
			hn.queue_redraw()
		fx_t += delta
		for n in month_fx:
			if is_instance_valid(n):
				n.queue_redraw()
		for n in ev_fx:
			if is_instance_valid(n):
				n.queue_redraw()
		if game.event_active() and not has_modal():
			promo_t += delta
			if promo_t > 7.0:
				_promo_show(1 - promo_page)
	if (cur == "shop" or cur == "inv") and shop_tab != "felt":
		fx_t += delta
		_fx_frame += 1
		if _fx_frame % 2 == 0:  # 30 quadros por segundo bastam para os brilhos das miniaturas
			for n in fx_nodes:
				if is_instance_valid(n) and on_screen(n):
					n.queue_redraw()


var _fx_frame := 0
var _shop_tok := 0


# só vale redesenhar o que está aparecendo na tela (cartões fora da rolagem não gastam nada)
func on_screen(n: CanvasItem) -> bool:
	if not n.is_visible_in_tree():
		return false
	if n is Control:
		var c := n as Control
		var xf := c.get_global_transform()
		var r := Rect2(xf.origin, c.size * xf.get_scale())
		return r.intersects(root.get_viewport_rect().grow(40))
	return true


var friends_scroll: ScrollContainer
var hear_btn: Button
var tfx_btn: Button
var micb_btn: Button
var _synth_release := false


# arrastar o dedo em cima dos botões rola a lista (e não aperta o botão)
var _last_input_ms := 0


# Rolagem com o dedo em QUALQUER lista do jogo (missões, janelas, loja, amigos, passe...): o Godot só rola
# quando o dedo começa num espaço vazio; em cima de um botão/cartão a lista não mexia. Aqui, ao encostar,
# guardamos as listas debaixo do dedo; quando o dedo anda mais de 14 px, a lista certa (a de dentro primeiro,
# na direção do movimento) rola e o botão que foi tocado é solto sem disparar.
var _scrolls: Array = []
var _drag_cands: Array = []
var _drag_acc := Vector2.ZERO
var _drag_sv: ScrollContainer
var _drag_vert := true


func _track_scroll(n: Node) -> void:
	if n is ScrollContainer:
		_scrolls.append(weakref(n))


func _scroll_layer(c: Control) -> int:
	var cl := c.get_canvas_layer_node()
	return cl.layer if cl != null else 0


func _scrolls_at(pos: Vector2) -> Array:
	var out: Array = []
	var alive: Array = []
	var only_modal := has_modal()
	for w in _scrolls:
		var sc = w.get_ref()
		if sc == null or not is_instance_valid(sc):
			continue
		alive.append(w)
		var c := sc as ScrollContainer
		if not c.is_visible_in_tree():
			continue
		if only_modal and not modal_layer.is_ancestor_of(c):
			continue
		var xf := c.get_global_transform_with_canvas()
		var r := Rect2(xf.origin, c.size * xf.get_scale())
		if r.has_point(pos):
			out.append(c)
	_scrolls = alive
	# de cima para baixo: camada maior primeiro; na mesma camada, o que vem depois na árvore (mais de dentro/por cima)
	out.sort_custom(func(a, b):
		var la := _scroll_layer(a)
		var lb := _scroll_layer(b)
		if la != lb:
			return la > lb
		return a.is_greater_than(b))
	return out


func _can_scroll(c: ScrollContainer, vert: bool) -> bool:
	if vert:
		if c.vertical_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
			return false
		var vb := c.get_v_scroll_bar()
		return vb != null and vb.max_value > c.size.y + 2.0
	if c.horizontal_scroll_mode == ScrollContainer.SCROLL_MODE_DISABLED:
		return false
	var hb := c.get_h_scroll_bar()
	return hb != null and hb.max_value > c.size.x + 2.0


func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventScreenDrag or e is InputEventMouseMotion:
		_last_input_ms = Time.get_ticks_msec()
	if e is InputEventScreenTouch:
		if e.pressed:
			_drag_cands = _scrolls_at(e.position)
			drag_id = e.index if not _drag_cands.is_empty() else -1
			drag_moved = 0.0
			_drag_acc = Vector2.ZERO
			_drag_sv = null
		elif e.index == drag_id:
			drag_id = -1
			_drag_sv = null
			if drag_moved > 14.0:
				swallow_click = true
	elif e is InputEventScreenDrag and e.index == drag_id:
		var was := drag_moved
		_drag_acc += e.relative
		drag_moved = _drag_acc.length()
		if _drag_sv == null:
			if drag_moved <= 14.0:
				return
			# decide a lista pela direção do dedo (lista de dentro primeiro)
			_drag_vert = absf(_drag_acc.y) >= absf(_drag_acc.x)
			for c in _drag_cands:
				if is_instance_valid(c) and _can_scroll(c, _drag_vert):
					_drag_sv = c
					break
			if _drag_sv == null:
				for c in _drag_cands:
					if is_instance_valid(c) and _can_scroll(c, not _drag_vert):
						_drag_sv = c
						_drag_vert = not _drag_vert
						break
			if _drag_sv == null:
				drag_id = -1
				return
			# aplica o que o dedo já andou antes de virar rolagem
			if _drag_vert:
				_drag_sv.scroll_vertical -= int(_drag_acc.y - e.relative.y)
			else:
				_drag_sv.scroll_horizontal -= int(_drag_acc.x - e.relative.x)
		if not is_instance_valid(_drag_sv):
			drag_id = -1
			return
		if _drag_vert:
			_drag_sv.scroll_vertical -= int(e.relative.y)
		else:
			_drag_sv.scroll_horizontal -= int(e.relative.x)
		if was <= 14.0 and drag_moved > 14.0:
			# virou rolagem: solta o botão que o dedo apertou, longe dele, para ele não disparar
			# o botão só desiste se o "mouse" sair de cima dele antes de soltar
			var mv := InputEventMouseMotion.new()
			mv.position = Vector2(-5000, -5000)
			mv.global_position = mv.position
			mv.button_mask = MOUSE_BUTTON_MASK_LEFT
			_synth_release = true
			get_viewport().push_input(mv)
			_synth_release = false
			var rel := InputEventMouseButton.new()
			rel.button_index = MOUSE_BUTTON_LEFT
			rel.pressed = false
			rel.position = Vector2(-5000, -5000)
			rel.global_position = rel.position
			_synth_release = true
			get_viewport().push_input(rel)
			_synth_release = false
			swallow_click = true
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and not e.pressed and swallow_click and not _synth_release:
		swallow_click = false
		get_viewport().set_input_as_handled()


func _inv_sub(s: String) -> void:
	inv_sub = s
	shop_scroll.scroll_horizontal = 0
	_shop_tab("inv")


func _shop_tab(t: String) -> void:
	shop_tab = t
	for k in inv_btns.keys():
		var sb: Button = inv_btns[k]
		sb.visible = t == "inv"
		var sc: Color = Color("16897f") if k == inv_sub else GRAY
		sb.add_theme_stylebox_override("normal", sbox(sc, 20, sc.lightened(0.35), 3, 8))
		if k == "gift" and game.gift != null:
			var ng: int = game.gift.pending().size()
			sb.text = "PRESENTES" + (" (%d)" % ng if ng > 0 else "")
			if ng > 0 and k != inv_sub:
				sb.add_theme_stylebox_override("normal", sbox(Color("c2185b"), 20, Color("ff8ab8"), 3, 8))
	for k in tab_btns.keys():
		var tb: Button = tab_btns[k]
		tb.visible = t != "inv"
	if shop_title != null:
		shop_title.text = "INVENTÁRIO" if t == "inv" else "LOJA"
	for k in tab_btns.keys():
		var b: Button = tab_btns[k]
		var col: Color = GOLD if k == t else GRAY
		b.add_theme_stylebox_override("normal", sbox(col, 20, col.lightened(0.35), 3, 8))
	_shop_refresh()


func rare_color(r: String) -> Color:
	match r:
		"LENDÁRIO":
			return Color("ffb21a")
		"MÍTICO":
			return Color("c070ff")
		"DIVINO":
			return Color("ff6af0")
		"EVENTO":
			return Color("ff4a4a")
		"SUPREMO":
			return Color("9fdcff")
	return Color("4fc3ff")


func _stat_row(label: String, val: float) -> Control:
	# barra contínua + porcentagem (cada ponto do taco = 20%; tacos ELITE passam de 100%, até 165%)
	var c := Control.new()
	c.custom_minimum_size = Vector2(212, 20)
	var f: Font = ThemeDB.fallback_font
	var pct: int = int(round(clampf(val, 0.0, 8.25) * 20.0))  # teto 165%
	var fn := func():
		c.draw_string(f, Vector2(0, 15), label, HORIZONTAL_ALIGNMENT_LEFT, 74, 14, Color(1, 1, 1, 0.85))
		var bx := 76.0
		var bw := 92.0
		c.draw_rect(Rect2(bx, 5, bw, 11), Color(1, 1, 1, 0.12), true)
		var col := Color("4cd37b") if pct >= 60 else (Color("f4c542") if pct >= 40 else Color("e0733a"))
		if pct > 0:
			c.draw_rect(Rect2(bx, 5, bw * minf(float(pct), 100.0) / 100.0, 11), col, true)
		if pct > 100:
			# parte acima de 100%: faixa dourada/rosa por cima, com um brilho andando
			var ex := minf(1.0, float(pct - 100) / 65.0)
			c.draw_rect(Rect2(bx, 5, bw * ex, 11), Color("ffcf3a"), true)
			c.draw_rect(Rect2(bx, 5, bw * ex, 4), Color(1, 1, 1, 0.45), true)
		for k in range(1, 5):
			c.draw_line(Vector2(bx + bw * k / 5.0, 5), Vector2(bx + bw * k / 5.0, 16), Color(0, 0, 0, 0.35), 1.0)
		c.draw_string(f, Vector2(bx + bw + 6, 15), "%d%%" % pct, HORIZONTAL_ALIGNMENT_LEFT, 44, 14, Color("ffcf3a") if pct > 100 else Color.WHITE)
	c.draw.connect(fn)
	return c


# cache das abas da loja: trocar de aba não remonta os cartões (só remonta se algo mudou:
# moedas, diamantes, itens comprados ou o que está em uso)
var _shop_cache := {}      # aba -> {"sig": String, "nodes": Array, "fx": Array}
var _shop_cur_key := ""
var _shop_cur_done := false
var _shop_cur_sig := ""


func _shop_sig() -> String:
	var sv: Dictionary = game.save
	return "%d|%d|%d|%s|%s|%s|%s|%s|%d" % [int(sv.coins), int(sv.get("grana", 0)), (sv.owned as Array).size(), str(sv.cue), str(sv.felt), str(sv.get("deck", "")), str(sv.get("wfx", "")), str(sv.get("rail", "")), game.dup_total()]


func _shop_stash() -> void:
	# guarda os cartões da aba atual escondidos (continuam na árvore: mostrar de novo é instantâneo)
	var kids: Array = []
	for c in shop_row.get_children():
		if c.visible and not c.is_queued_for_deletion():
			kids.append(c)
	if _shop_cur_key != "" and _shop_cur_done and not kids.is_empty():
		var old: Dictionary = _shop_cache.get(_shop_cur_key, {})
		for n in old.get("nodes", []):
			if is_instance_valid(n) and not kids.has(n):
				n.queue_free()
		for c in kids:
			c.visible = false
		_shop_cache[_shop_cur_key] = {"sig": _shop_cur_sig, "nodes": kids, "fx": fx_nodes.duplicate()}
	else:
		for c in kids:
			c.queue_free()
	_shop_cur_key = ""
	_shop_cur_done = false


func _shop_refresh() -> void:
	_shop_tok += 1
	var tok := _shop_tok
	_shop_stash()
	fx_nodes.clear()
	var key := shop_tab + ("/" + inv_sub if shop_tab == "inv" else "")
	var cached: Dictionary = _shop_cache.get(key, {})
	if not cached.is_empty():
		_shop_cache.erase(key)
		var all_ok := true
		for n in cached.nodes:
			if not is_instance_valid(n) or n.is_queued_for_deletion():
				all_ok = false
		if all_ok and str(cached.sig) == _shop_sig():
			for n in cached.nodes:
				n.visible = true
			for n in cached.fx:
				if is_instance_valid(n):
					fx_nodes.append(n)
			_shop_cur_key = key
			_shop_cur_sig = str(cached.sig)
			_shop_cur_done = true
			return
		for n in cached.nodes:
			if is_instance_valid(n):
				n.queue_free()
	if shop_tab != "pack" and not (shop_tab == "inv" and inv_sub == "gift"):
		_shop_cur_key = key
		_shop_cur_sig = _shop_sig()
	var items: Array = []
	var owned_l: Array = game.save.owned
	if shop_tab == "pack":
		_packs_render()
		return
	var srcmap := {"cue": game.CUES + game.MONTHLY + game.ELITE, "elite": game.ELITE, "rail": game.RAILS, "deck": game.DECKS, "felt": game.FELTS, "wfx": game.WFX}
	if shop_tab == "inv" and inv_sub == "gift" and game.gift != null:
		game.gift.render_tab(shop_row)
		return
	if shop_tab == "inv":
		var src: Array = srcmap.get(inv_sub, game.FELTS)
		for it in src:
			if owned_l.has(it.id) or int(it.get("price", 1)) == 0 and not it.has("missao") and (str(it.id).begins_with("dk_") or str(it.id).begins_with("wf_") or str(it.id).begins_with("rb_")):
				items.append(it)
	else:
		var src2: Array = game.CUES if shop_tab == "cue" else srcmap.get(shop_tab, game.FELTS)
		for it in src2:
			# a loja mostra tudo (o que você já tem fica com "JÁ É SEU", mas dá para dar de presente)
			if it.has("event") or it.has("season") or it.has("pass"):
				continue  # evento: painel do evento; temporada: ranking; passe: só no passe (a loja mostra só o que dá para comprar)
			if it.id != "dk_classico" and it.id != "wf_confete" and it.id != "rb_padrao" and (not owned_l.has(it.id) or (game.gift != null and game.gift.can_gift(it))):
				items.append(it)
	if items.is_empty():
		var el := mk_lbl("Você já tem todos os itens desta aba!\nVeja tudo em INVENTÁRIO.", 26, Color(1, 1, 1, 0.8), 4)
		el.custom_minimum_size = Vector2(1100, 380)
		el.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		shop_row.add_child(el)
		_shop_cur_done = true
		return
	var t0 := Time.get_ticks_usec()
	for it in items:
		# monta os cartões aos poucos: no máximo ~4 ms por quadro (celular fraco monta 1 por quadro)
		if Time.get_ticks_usec() - t0 > 4000:
			await get_tree().process_frame
			t0 = Time.get_ticks_usec()
			if tok != _shop_tok or not is_instance_valid(shop_row):
				return
		var is_cue: bool = it.has("shaft")
		var is_deck: bool = it.has("deck")
		var is_wfx: bool = it.has("wfx")
		var is_rail: bool = str(it.id).begins_with("rb_")
		var equipped: String = game.save.cue if is_cue else ("dk_" + str(game.save.get("deck", "classico")) if is_deck else (str(game.save.get("wfx", "wf_confete")) if is_wfx else (str(game.save.get("rail", "rb_padrao")) if is_rail else game.save.felt)))
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(212, 404)
		card.add_theme_stylebox_override("panel", sbox(NAVY, 22, Color(1, 1, 1, 0.22) if it.id != equipped else GOLD, 3 if it.id != equipped else 5, 10))
		if is_cue and it.has("rare") and str(it.id).begins_with("e_"):
			var rcol: Color = rare_color(str(it.rare))
			card.add_theme_stylebox_override("panel", sbox(Color(0.04, 0.03, 0.09), 22, GOLD if it.id == equipped else rcol, 5 if it.id == equipped else 3, 10))
		shop_row.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 8)
		card.add_child(margin(vb, 14))
		var pv := Control.new()
		pv.custom_minimum_size = Vector2(184, 150)
		pv.clip_contents = true
		if is_cue:
			_cue_preview(pv, it, Vector2(60, 100), 140.0, -40.0, 22.0, 0.85, fx_nodes)
			if it.has("rare"):
				var rt := mk_lbl(str(it.rare), 14, rare_color(str(it.rare)), 4)
				rt.position = Vector2(4, 2)
				pv.add_child(rt)
		elif is_deck:
			_deck_preview(pv, str(it.deck))
		elif is_wfx:
			_wfx_preview(pv, str(it.wfx))
		elif is_rail:
			_rail_preview(pv, it, game.felt_def())
		else:
			_rail_preview(pv, game.rail_for(str(it.get("rail", ""))), it)
		vb.add_child(pv)
		if shop_tab == "inv":
			var cnt: int = game.item_count(str(it.id))
			if cnt > 1:
				# item repetido: selo "2x" (as cópias extras dá para trocar com outros jogadores)
				var ct := Control.new()
				ct.mouse_filter = Control.MOUSE_FILTER_IGNORE
				ct.position = Vector2(126, 4)
				ct.size = Vector2(54, 30)
				ct.draw.connect(func():
					ct.draw_style_box(sbox(Color("e3a928"), 15, Color(1, 1, 1, 0.85), 2, 0), Rect2(0, 0, 54, 30))
					ct.draw_string(ThemeDB.fallback_font, Vector2(0, 22), "%dx" % cnt, HORIZONTAL_ALIGNMENT_CENTER, 54, 19, Color("3a2402")))
				pv.add_child(ct)
		vb.add_child(mk_lbl(it.name, 24, Color.WHITE, 4))
		if is_cue:
			vb.add_child(_stat_row("Mira", float(it.aim)))
			vb.add_child(_stat_row("Força", float(it.pow)))
			vb.add_child(_stat_row("Precisão", float(it.prec)))
			vb.add_child(_stat_row("Efeito", float(it.spin)))
		else:
			var tg := mk_lbl(it.tag, 16, Color(1, 1, 1, 0.65))
			tg.custom_minimum_size = Vector2(184, 46)
			tg.vertical_alignment = VERTICAL_ALIGNMENT_TOP
			tg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(tg)
		if shop_tab != "inv" and game.gift != null and game.gift.can_gift(it):
			# botão rosa de presente no canto da prévia
			var gb: Button = game.gift.gift_btn(game.gift.open_send.bind(it))
			gb.position = Vector2(132, 96)
			pv.add_child(gb)
		var bbox := VBoxContainer.new()
		vb.add_child(bbox)
		card.set_meta("it", it)
		card.set_meta("bb", bbox)
		_card_fill_btn(card)
	if tok == _shop_tok:
		_shop_cur_done = true


# botão(ões) e borda do cartão da loja conforme o que a pessoa tem / usa agora
func _card_fill_btn(card: PanelContainer) -> void:
	var it: Dictionary = card.get_meta("it")
	var bb: VBoxContainer = card.get_meta("bb")
	for ch in bb.get_children():
		ch.queue_free()
	var is_cue: bool = it.has("shaft")
	var is_deck: bool = it.has("deck")
	var is_wfx: bool = it.has("wfx")
	var is_rail: bool = str(it.id).begins_with("rb_")
	var equipped: String = game.save.cue if is_cue else ("dk_" + str(game.save.get("deck", "classico")) if is_deck else (str(game.save.get("wfx", "wf_confete")) if is_wfx else (str(game.save.get("rail", "rb_padrao")) if is_rail else game.save.felt)))
	if is_cue and it.has("rare") and str(it.id).begins_with("e_"):
		var rcol: Color = rare_color(str(it.rare))
		card.add_theme_stylebox_override("panel", sbox(Color(0.04, 0.03, 0.09), 22, GOLD if it.id == equipped else rcol, 5 if it.id == equipped else 3, 10))
	else:
		card.add_theme_stylebox_override("panel", sbox(NAVY, 22, Color(1, 1, 1, 0.22) if it.id != equipped else GOLD, 3 if it.id != equipped else 5, 10))
	var owned: bool = game.save.owned.has(it.id) or it.id == "dk_classico" or it.id == "wf_confete" or it.id == "rb_padrao"
	var btn: Button
	if shop_tab != "inv" and owned:
		btn = mk_btn("✓ JÁ É SEU", 184, 56, Color("24303f"), 22)
		btn.disabled = true
	elif it.id == equipped:
		btn = mk_btn("EM USO", 184, 56, GREEN, 24)
		btn.disabled = true
	elif owned:
		btn = mk_btn("USAR", 184, 56, BLUE, 26)
		btn.pressed.connect(_equip.bind(it.id))
	elif it.has("pass"):
		btn = mk_btn("PASSE • NÍVEL %d" % int(it.pass), 184, 56, GRAY, 18)
		btn.disabled = true
	else:
		var gp: int = game.grana_price(it)
		if gp > 0:
			var hbx := HBoxContainer.new()
			hbx.add_theme_constant_override("separation", 6)
			bb.add_child(hbx)
			btn = mk_btn("%d" % it.price, 110, 56, GOLD if game.save.coins >= it.price else RED, 22)
			btn.pressed.connect(_buy.bind(it.id, it.price))
			hbx.add_child(btn)
			var gb := mk_btn("◆ %d" % gp, 68, 56, PURPLE if int(game.save.grana) >= gp else GRAY, 20)
			gb.pressed.connect(_buy_grana.bind(it.id, gp, false))
			hbx.add_child(gb)
			return
		btn = mk_btn("COMPRAR  %d" % it.price, 184, 56, GOLD if game.save.coins >= it.price else RED, 22)
		btn.pressed.connect(_buy.bind(it.id, it.price))
	bb.add_child(btn)


# depois de usar/comprar: só troca os botões e bordas dos cartões (não remonta nem volta para o começo)
func _shop_soft_refresh() -> void:
	if not (cur == "shop" or cur == "inv") or shop_tab == "pack" or not _shop_cur_done:
		_shop_refresh()
		return
	for c in shop_row.get_children():
		if c.visible and c.has_meta("bb") and not c.is_queued_for_deletion():
			_card_fill_btn(c)
	_shop_cur_sig = _shop_sig()


# miniatura de mesa: a mesa de verdade em escala pequena (mesmo pano, madeira, caçapas com prata e luz na madeira)
# as miniaturas paradas (madeira, pano, tabelas, caçapas e bolas) são desenhadas UMA vez numa textura e
# reaproveitadas: rolar a loja não precisa mais rodar os shaders do pano e da madeira em cada cartão
var _pv_cache := {}          # "borda|mesa" -> Texture2D
var _pv_holder: Node


func _rail_preview(pv: Control, rd: Dictionary, felt: Dictionary) -> void:
	var k := 184.0 / 1104.0
	var ctr := Vector2(92, 66)
	var key := "%s|%s" % [str(rd.get("id", "?")), str(felt.get("id", "?"))]
	var tex: Texture2D = _pv_cache.get(key)
	if tex == null:
		if _pv_holder == null:
			_pv_holder = Node.new()
			add_child(_pv_holder)
		var vp := SubViewport.new()
		vp.size = Vector2i(368, 264)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ONCE
		vp.disable_3d = true
		_pv_holder.add_child(vp)
		var root2 := Control.new()
		root2.scale = Vector2(2, 2)
		root2.size = Vector2(184, 132)
		vp.add_child(root2)
		_rail_preview_static(root2, rd, felt, k, ctr)
		tex = vp.get_texture()
		_pv_cache[key] = tex
	var tr := TextureRect.new()
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.texture = tex
	tr.custom_minimum_size = Vector2(184, 132)
	tr.size = Vector2(184, 132)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(tr)
	var edge := str(rd.get("edge", ""))
	if edge == "":
		edge = str(felt.get("edge", ""))
	var anim := str(felt.get("anim", ""))
	if anim == "" and edge == "":
		return
	# camada animada (por cima): brilhos do pano e luz na madeira
	var wood_r := Rect2(ctr - Vector2(1104, 604) * k / 2.0, Vector2(1104, 604) * k)
	var frect := Rect2(ctr - Vector2(1012, 512) * k / 2.0, Vector2(1012, 512) * k)
	var under := Control.new()
	under.set_anchors_preset(Control.PRESET_FULL_RECT)
	under.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fnu := func():
		var t := fx_t
		if anim != "":
			for i in 12:
				var hx := fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)
				var hy := fposmod(sin(float(i) * 78.233) * 43758.5453, 1.0)
				var a := 0.5 + 0.5 * sin(t * 2.0 + float(i) * 1.7)
				var col: Color = {"stars": Color(1, 0.95, 0.8), "aurora": Color(0.4, 1, 0.75), "matrix": Color(0.2, 1, 0.45), "lava": Color(1, 0.55, 0.15), "sakura": Color(1, 0.85, 0.9), "sea": Color(0.8, 1, 1), "storm": Color(0.75, 0.85, 1), "glints": Color(1, 1, 1), "snow": Color(1, 1, 1)}.get(anim, Color.WHITE)
				var p := frect.position + Vector2(8 + hx * (frect.size.x - 16), 6 + fposmod(hy + (t * 0.08 if anim in ["matrix", "sakura", "storm", "snow"] else (-t * 0.06 if anim in ["lava", "sea"] else 0.0)), 1.0) * (frect.size.y - 12))
				under.draw_circle(p, 0.8 + a, Color(col.r, col.g, col.b, 0.3 + 0.45 * a))
		if edge != "":
			under.draw_set_transform(ctr, 0.0, Vector2(k, k))
			game.draw_table_preview(under, rd, felt, true)
			under.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	under.draw.connect(fnu)
	pv.add_child(under)
	fx_nodes.append(under)
	var _u = wood_r


func _rail_preview_static(pv: Control, rd: Dictionary, felt: Dictionary, k: float, ctr: Vector2) -> void:
	var wood := ColorRect.new()
	wood.size = Vector2(1104, 604) * k
	wood.position = ctr - wood.size / 2.0
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/wood.gdshader")
	wm.set_shader_parameter("size", Vector2(1104, 604))
	wm.set_shader_parameter("c1", rd.get("c1", Color(0.45, 0.25, 0.1)))
	wm.set_shader_parameter("c2", rd.get("c2", Color(0.2, 0.1, 0.04)))
	wm.set_shader_parameter("trim", rd.get("trim", Color(0.86, 0.68, 0.32)))
	wm.set_shader_parameter("mat", int(rd.get("mat", 0)))
	wood.material = wm
	pv.add_child(wood)
	var fr := ColorRect.new()
	fr.size = Vector2(1012, 512) * k
	fr.position = ctr - fr.size / 2.0
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/felt.gdshader")
	fm.set_shader_parameter("size", Vector2(1012, 512))
	fm.set_shader_parameter("c_light", felt.light)
	fm.set_shader_parameter("c_dark", felt.dark)
	fm.set_shader_parameter("pat", int(felt.pat))
	fm.set_shader_parameter("accent", felt.get("accent", Color.WHITE))
	fm.set_shader_parameter("accent2", felt.get("accent2", Color.WHITE))
	fr.material = fm
	pv.add_child(fr)
	var top := Control.new()
	top.size = Vector2(184, 132)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(func():
		top.draw_set_transform(ctr, 0.0, Vector2(k, k))
		game.draw_table_preview(top, rd, felt, false)
		for b in [[Vector2(-250, 0), Color("f4f4ee")], [Vector2(150, -30), Color("d12a1e")], [Vector2(200, 25), Color("1a4fb4")], [Vector2(205, -45), Color("f2c230")]]:
			top.draw_circle(b[0] + Vector2(0, 8), 34, Color(0, 0, 0, 0.35))
			top.draw_circle(b[0], 32, b[1])
			top.draw_circle(b[0] + Vector2(-10, -12), 9, Color(1, 1, 1, 0.55))
		top.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	pv.add_child(top)


# mesa de verdade em miniatura dentro de um espaço de largura w (prêmios do passe, janela de prêmio)
func _mini_table(ic: Control, felt: Dictionary, w: float) -> void:
	var pv := Control.new()
	pv.size = Vector2(184, 132)
	pv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := w / 184.0
	pv.scale = Vector2(k, k)
	pv.position = Vector2(0, -14.0 * k)
	ic.add_child(pv)
	if str(felt.get("id", "")).begins_with("rb_"):
		_rail_preview(pv, felt, game.felt_def())  # borda: mostra na mesa que a pessoa usa
	else:
		_rail_preview(pv, game.rail_for(str(felt.get("rail", ""))), felt)


func _deck_preview(pv: Control, style_id: String) -> void:
	var CARDS = load("res://cards.gd")
	var st: Dictionary = CARDS.style(style_id)
	var dc := Control.new()
	dc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dc.draw.connect(func():
		dc.draw_set_transform(Vector2(62, 78), -0.18, Vector2.ONE)
		CARDS.draw_back(dc, Rect2(-36, -52, 72, 104), st)
		dc.draw_set_transform(Vector2(120, 78), 0.16, Vector2.ONE)
		CARDS.draw_face(dc, Rect2(-36, -52, 72, 104), {"r": 6, "s": 2}, st, false, false)
		dc.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE))
	pv.add_child(dc)


func _equip(id: String) -> void:
	if id.begins_with("rb_"):
		game.save["rail"] = id
		game.write_save()
		game.apply_felt()
		game.net.send_hello()
		_shop_soft_refresh()
		return
	if id.begins_with("wf_"):
		game.save["wfx"] = id
		game.write_save()
		_shop_soft_refresh()
		game.play_victory()
		return
	if id.begins_with("dk_"):
		game.save.deck = id.substr(3)
		game.write_save()
		_shop_soft_refresh()
		return
	var is_felt := false
	for f in game.FELTS:
		if f.id == id:
			is_felt = true
	if is_felt:
		game.save.felt = id
		game.apply_felt()
		game.net.send_hello()
	else:
		game.save.cue = id
	game.write_save()
	_shop_soft_refresh()


func _buy_grana(id: String, gp: int, month: bool) -> void:
	if int(game.save.grana) < gp:
		say("Grana insuficiente! Ganhe Grana no Passe e na Roleta.")
		return
	game.save.grana = int(game.save.grana) - gp
	game.eco(0, -gp, "compra")
	game.play("cash", 0.8)
	game.save.owned.append(id)
	game.write_save()
	refresh_top()
	if month:
		_month_equip(id)
	else:
		_equip(id)
	game.check_achs()
	say("Comprado com Grana! Está no seu INVENTÁRIO.")


func _buy(id: String, price: int) -> void:
	if game.save.coins < price:
		say("Moedas insuficientes! Vença partidas para ganhar mais.")
		return
	game.save.coins -= price
	game.eco(-price, 0, "compra")
	game.save.owned.append(id)
	game.write_save()
	refresh_top()
	_equip(id)
	game.check_achs()
	say("Comprado! Está no seu INVENTÁRIO.")


# ---------------------------------------------------------------- estatísticas / ajustes
func _build_stats() -> void:
	var v := mk_screen("stats", 16)
	add_bg("stats", "res://assets/menu_bg.jpg", 0.25)  # mesmo fundo do lobby em todos os menus (e a mesa atrás não gasta nada)
	v.add_child(mk_lbl("ESTATÍSTICAS", 60, Color("f4c542"), 12))
	var p := panel(560, 330)
	v.add_child(p)
	stats_box = VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 12)
	p.add_child(margin(stats_box, 26))
	var back := mk_btn("VOLTAR", 240, 64, GRAY, 28)
	back.pressed.connect(show_screen.bind("main"))
	v.add_child(back)


func _stats_refresh() -> void:
	for c in stats_box.get_children():
		c.queue_free()
	var s: Dictionary = game.save
	var rate := 0
	if s.wins + s.losses > 0:
		rate = int(100.0 * s.wins / (s.wins + s.losses))
	var rows := [["Partidas jogadas", str(s.played)], ["Vitórias", str(s.wins)], ["Derrotas", str(s.losses)], ["Aproveitamento", "%d%%" % rate], ["Moedas", str(s.coins)]]
	for r in rows:
		var hb := HBoxContainer.new()
		var a := mk_lbl(r[0], 26, Color(1, 1, 1, 0.85))
		a.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := mk_lbl(r[1], 28, Color("ffe066"), 4)
		b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hb.add_child(a)
		hb.add_child(b)
		stats_box.add_child(hb)


func _build_settings() -> void:
	var v := mk_screen("settings", 12)
	add_bg("settings", "res://assets/menu_bg.jpg", 0.25)  # mesmo fundo do lobby em todos os menus (e a mesa atrás não gasta nada)
	v.add_child(mk_lbl("AJUSTES", 52, Color("f4c542"), 10))
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 22)
	cols.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(cols)
	# ---------- cartão CONTA
	var lc := _set_card("CONTA", Color("5aa9ff"), "person")
	cols.add_child(lc)
	var lv: VBoxContainer = lc.get_meta("body")
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	lv.add_child(top)
	var avc := Control.new()
	avc.custom_minimum_size = Vector2(92, 92)
	avc.draw.connect(func():
		AV.draw(avc, Vector2(46, 46), 40, str(game.save.get("av", "b8")), str(game.save.get("frame", "simples")), Time.get_ticks_msec() / 1000.0))
	top.add_child(avc)
	set_avc = avc
	var nv := VBoxContainer.new()
	nv.add_theme_constant_override("separation", 6)
	nv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(nv)
	var nr := HBoxContainer.new()
	nr.add_theme_constant_override("separation", 8)
	nv.add_child(nr)
	name_edit = LineEdit.new()
	name_edit.placeholder_text = "Seu nome"
	name_edit.max_length = 15
	name_edit.custom_minimum_size = Vector2(270, 54)
	name_edit.add_theme_font_size_override("font_size", 24)
	name_edit.add_theme_stylebox_override("normal", sbox(Color(0.02, 0.05, 0.09, 0.95), 14, Color(1, 1, 1, 0.25), 2, 10))
	name_edit.add_theme_stylebox_override("focus", sbox(Color(0.02, 0.05, 0.09, 0.95), 14, Color("5aa9ff"), 3, 10))
	nr.add_child(name_edit)
	var sv := mk_btn("SALVAR", 120, 54, GREEN, 20)
	sv.pressed.connect(_save_name)
	nr.add_child(sv)
	set_code_lbl = mk_lbl("", 17, Color(1, 1, 1, 0.65), 2)
	set_code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	nv.add_child(set_code_lbl)
	# status da conta Google
	set_g_chip = PanelContainer.new()
	lv.add_child(set_g_chip)
	set_g_lbl = mk_lbl("", 18, Color.WHITE, 2)
	set_g_chip.add_child(margin(set_g_lbl, 8))
	var gg := mk_btn("G   CONTA GOOGLE E BACKUP", 520, 58, Color("4285f4"), 21)
	gg.pressed.connect(open_cloud)
	lv.add_child(gg)
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 12)
	lv.add_child(br)
	var tub := mk_btn("?  COMO JOGAR", 254, 56, Color("1fa85a"), 20)
	tub.pressed.connect(open_tutorial_menu)
	br.add_child(tub)
	var rpb := mk_btn("●  MEUS REPLAYS", 254, 56, Color("b8323a"), 20)
	rpb.pressed.connect(open_replays)
	br.add_child(rpb)
	_set_row(lv, "push_rem", "Lembretes no celular", "Roleta, missões e eventos (no máximo 1 por dia)", "bell")
	# ---------- cartão SOM E JOGO
	var rc := _set_card("SOM E JOGO", Color("3ddc84"), "gear")
	cols.add_child(rc)
	var rv: VBoxContainer = rc.get_meta("body")
	sfx_btn = _set_row(rv, "sfx", "Sons do jogo", "Tacadas, cartas e efeitos", "snd")
	vib_btn = _set_row(rv, "vib", "Vibração", "Treme ao acertar e ganhar", "vib")
	tfx_btn = _set_row(rv, "table_fx", "Animação da mesa", "Efeitos das mesas animadas", "fx")
	_set_row(rv, "gfx_lite", "Modo leve", "Para celular mais simples: tira animações", "fx")
	_set_row(rv, "show_fps", "Mostrar FPS", "Contador de quadros no canto da tela", "fx")
	hear_btn = _set_row(rv, "voice_hear", "Ouvir a voz dos outros", "Chat de voz nas partidas", "ear")
	var mrow := HBoxContainer.new()
	mrow.add_theme_constant_override("separation", 8)
	rv.add_child(mrow)
	micb_btn = _set_row(mrow, "voice_mic", "Meu microfone", "Falar com a mesa", "mic")
	micb_btn.custom_minimum_size = Vector2(390, 60)
	var mt := mk_btn("TESTAR", 130, 52, Color("16897f"), 18)
	mt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mt.button_down.connect(func():
		if game.chat.mic_test_start():
			mt.text = "FALE..."
		else:
			say("Permita o MICROFONE para o Sinucou e tente de novo."))
	mt.button_up.connect(func():
		var pk: float = game.chat.mic_test_stop()
		mt.text = "TESTAR"
		if pk < 0.0:
			return
		if pk < 0.003:
			say("O microfone não captou som. Confira a permissão de MICROFONE do Sinucou nas configurações do Android.")
		else:
			say("Microfone OK! Você deve ouvir sua voz agora."))
	mrow.add_child(mt)
	# ---------- rodapé
	var back := mk_btn("VOLTAR", 260, 60, GRAY, 26)
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	back.pressed.connect(show_screen.bind("main"))
	v.add_child(back)
	var lrow := HBoxContainer.new()
	lrow.add_theme_constant_override("separation", 26)
	lrow.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(lrow)
	var lks: Array = [["Termos de Uso", "https://goscripts.com.br/sinucou/termos/"], ["Política de Privacidade", "https://goscripts.com.br/sinucou/privacidade/"], ["Bloqueados", "#blk"], ["Excluir minha conta", "#del"]]
	lks.append(["Denúncias", "#rep"])  # só aparece para o dono (ver _settings_refresh)
	lks.append(["Desempenho", "#perf"])
	for lk in lks:
		var lb := LinkButton.new()
		lb.text = str(lk[0])
		lb.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		lb.add_theme_font_size_override("font_size", 17)
		lb.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))
		lb.add_theme_color_override("font_hover_color", Color("f4c542"))
		var url := str(lk[1])
		lb.pressed.connect(_settings_link.bind(url))
		lrow.add_child(lb)
		if url == "#rep":
			set_rep_lb = lb
		if url == "#perf":
			set_perf_lb = lb
	_settings_refresh()


var set_avc: Control
var set_rep_lb: LinkButton
var set_perf_lb: LinkButton


func _settings_link(url: String) -> void:
	if url == "#blk":
		game.safety.open_blocked()
	elif url == "#del":
		game.safety.delete_flow()
	elif url == "#rep":
		game.safety.open_reports()
	elif url == "#perf":
		game.safety.open_perf()
	else:
		OS.shell_open(url)

var set_code_lbl: Label
var set_g_chip: PanelContainer
var set_g_lbl: Label


# cartão com título e ícone
func _set_card(title: String, col: Color, icon: String) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size = Vector2(580, 430)
	p.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.045, 0.08, 0.93), 26, Color(col.r, col.g, col.b, 0.45), 2, 18))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(vb)
	var hd := Control.new()
	hd.custom_minimum_size = Vector2(0, 40)
	hd.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		hd.draw_circle(Vector2(20, 20), 19, Color(col.r, col.g, col.b, 0.18))
		_glyph(hd, icon, Vector2(20, 20), col, 0.75)
		hd.draw_string(f, Vector2(50, 29), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, col)
		hd.draw_line(Vector2(50 + f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x + 14, 21), Vector2(hd.size.x, 21), Color(col.r, col.g, col.b, 0.25), 2.0))
	vb.add_child(hd)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	vb.add_child(body)
	p.set_meta("body", body)
	return p


# linha com ícone, texto e chave liga/desliga (a linha toda é clicável)
func _set_row(parent: Container, key: String, title: String, sub: String, icon: String) -> Button:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(540, 50)
	b.add_theme_stylebox_override("normal", sbox(Color(1, 1, 1, 0.03), 14))
	b.add_theme_stylebox_override("hover", sbox(Color(1, 1, 1, 0.07), 14))
	b.add_theme_stylebox_override("pressed", sbox(Color(1, 1, 1, 0.1), 14))
	b.set_meta("k", key)
	b.set_meta("anim", 1.0 if bool(game.save.get(key, true)) else 0.0)
	b.pressed.connect(func():
		_toggle(key)
		game.play("click", 0.6))
	var cv := Control.new()
	cv.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(cv)
	cv.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		var on := bool(game.save.get(key, true))
		var t: float = b.get_meta("anim")
		var w := cv.size.x
		var h := cv.size.y
		var ic := Color("3ddc84") if on else Color(1, 1, 1, 0.35)
		_set_icon(cv, icon, Vector2(30, h / 2), ic, on)
		cv.draw_string(f, Vector2(62, h / 2 - 2), title, HORIZONTAL_ALIGNMENT_LEFT, w - 150, 18, Color.WHITE if on else Color(1, 1, 1, 0.6))
		cv.draw_string(f, Vector2(62, h / 2 + 15), sub, HORIZONTAL_ALIGNMENT_LEFT, w - 150, 13, Color(1, 1, 1, 0.42))
		# chave
		var sw := Rect2(w - 82, h / 2 - 15, 62, 30)
		var track := Color(0.25, 0.28, 0.34).lerp(Color("1fa85a"), t)
		cv.draw_style_box(sbox(track, 15), sw)
		var kx := lerpf(sw.position.x + 15, sw.end.x - 15, t)
		cv.draw_circle(Vector2(kx, sw.get_center().y + 1.5), 12, Color(0, 0, 0, 0.25))
		cv.draw_circle(Vector2(kx, sw.get_center().y), 12, Color.WHITE))
	b.set_meta("cv", cv)
	parent.add_child(b)
	set_rows.append(b)
	return b


var set_rows: Array = []


func _set_icon(c: Control, kind: String, p: Vector2, col: Color, on: bool) -> void:
	match kind:
		"snd":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-10, -5), p + Vector2(-4, -5), p + Vector2(4, -12), p + Vector2(4, 12), p + Vector2(-4, 5), p + Vector2(-10, 5)]), col)
			if on:
				c.draw_arc(p + Vector2(6, 0), 7, -0.9, 0.9, 10, col, 2.5)
				c.draw_arc(p + Vector2(6, 0), 13, -0.9, 0.9, 12, col, 2.5)
			else:
				c.draw_line(p + Vector2(8, -6), p + Vector2(18, 6), col, 2.5)
				c.draw_line(p + Vector2(18, -6), p + Vector2(8, 6), col, 2.5)
		"vib":
			c.draw_style_box(sbox(Color(0, 0, 0, 0), 4, col, 2), Rect2(p + Vector2(-6, -12), Vector2(12, 24)))
			if on:
				for sd in [-1, 1]:
					c.draw_line(p + Vector2(11 * sd, -6), p + Vector2(14 * sd, -2), col, 2.0)
					c.draw_line(p + Vector2(14 * sd, -2), p + Vector2(11 * sd, 2), col, 2.0)
					c.draw_line(p + Vector2(11 * sd, 2), p + Vector2(14 * sd, 6), col, 2.0)
		"fx":
			for k in 4:
				var a := k * PI / 2 + PI / 4
				c.draw_line(p, p + Vector2.from_angle(a) * 12, col, 2.5)
			c.draw_circle(p, 5, col)
			c.draw_circle(p + Vector2(11, -10), 2.5, col)
		"bell":
			c.draw_arc(p + Vector2(0, -3), 8, PI, TAU, 14, col, 3.0)
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(-8, -3), p + Vector2(8, -3), p + Vector2(10, 7), p + Vector2(-10, 7)]), col)
			c.draw_rect(Rect2(p + Vector2(-12, 6), Vector2(24, 3)), col)
			c.draw_circle(p + Vector2(0, 11), 3, col)
			if not on:
				c.draw_line(p + Vector2(-11, -12), p + Vector2(11, 12), Color("ff6a4a"), 2.5)
		"ear":
			c.draw_arc(p + Vector2(0, -2), 9, PI, TAU + 0.6, 16, col, 3.0)
			c.draw_line(p + Vector2(7, 3), p + Vector2(1, 12), col, 3.0)
			c.draw_arc(p + Vector2(0, -2), 4, PI, TAU, 10, col, 2.0)
		"mic":
			c.draw_style_box(sbox(col, 6), Rect2(p + Vector2(-5, -13), Vector2(10, 17)))
			c.draw_arc(p + Vector2(0, -2), 9, 0.2, PI - 0.2, 12, col, 2.5)
			c.draw_line(p + Vector2(0, 7), p + Vector2(0, 12), col, 2.5)
			if not on:
				c.draw_line(p + Vector2(-11, -12), p + Vector2(11, 12), Color("ff6a4a"), 2.5)


func _process_settings(delta: float) -> void:
	if not screens.has("settings") or not screens["settings"].visible:
		return
	for b in set_rows:
		if not is_instance_valid(b):
			continue
		var want := 1.0 if bool(game.save.get(str(b.get_meta("k")), true)) else 0.0
		var cur: float = b.get_meta("anim")
		if absf(cur - want) > 0.001:
			b.set_meta("anim", move_toward(cur, want, delta * 6.0))
			(b.get_meta("cv") as Control).queue_redraw()
	if set_avc != null and is_instance_valid(set_avc):
		set_avc.queue_redraw()


# ---------------------------------------------------------------- tutorial
func open_tutorial_menu() -> void:
	var vb := _modal_box("COMO JOGAR")
	vb.add_child(mk_lbl("O Oitão te ensina! Escolha o que quer aprender:", 20, Color(1, 1, 1, 0.85), 2))
	for it in [["TUDO (menu, sinuca e truco)", "full", Color("1fa85a")], ["SÓ A SINUCA", "sinuca", BLUE], ["SÓ O TRUCO", "truco", Color("c0392b")]]:
		var b := mk_btn(it[0], 420, 60, it[2], 22)
		var k: String = it[1]
		b.pressed.connect(func():
			close_modal()
			show_screen("main")
			if k == "full":
				game.tutorial.start_full()
			elif k == "sinuca":
				game.tutorial.start_sinuca()
			else:
				game.tutorial.start_truco())
		vb.add_child(b)
	var c := mk_btn("FECHAR", 200, 50, GRAY, 20)
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.pressed.connect(close_modal)
	vb.add_child(c)


# ---------------------------------------------------------------- backup na nuvem e recuperar conta
var cloud_box: VBoxContainer = null


func _edit(ph: String, secret: bool, maxl: int) -> LineEdit:
	var e := LineEdit.new()
	e.placeholder_text = ph
	e.secret = secret
	e.max_length = maxl
	e.custom_minimum_size = Vector2(360, 58)
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.add_theme_font_size_override("font_size", 26)
	e.add_theme_stylebox_override("normal", sbox(Color(0.02, 0.05, 0.09, 0.95), 16, Color(1, 1, 1, 0.35), 2, 0))
	e.add_theme_stylebox_override("focus", sbox(Color(0.02, 0.05, 0.09, 0.95), 16, Color("5aa9ff"), 3, 0))
	return e


func _modal_box(title: String) -> VBoxContainer:
	close_modal()
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.65)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.97), 26, Color("5aa9ff"), 3, 20))
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(margin(vb, 22))
	vb.add_child(mk_lbl(title, 32, Color("8fd0ff"), 6))
	_pop_in(p, dimr)
	return vb


# janela entrando: cresce um pouquinho com mola e o fundo escurece suave
func _pop_in(p: Control, dimr: CanvasItem = null) -> void:
	game.play("pop", 0.6)
	p.modulate.a = 0.0
	p.scale = Vector2(0.86, 0.86)
	p.resized.connect(func(): p.pivot_offset = p.size / 2.0)
	p.pivot_offset = p.size / 2.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(p, "modulate:a", 1.0, 0.16)
	tw.tween_property(p, "scale", Vector2.ONE, 0.32).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if dimr != null:
		dimr.modulate.a = 0.0
		tw.tween_property(dimr, "modulate:a", 1.0, 0.2)


func open_cloud() -> void:
	game.net.connect_server()
	cloud_box = _modal_box("☁  CONTA GOOGLE / BACKUP")
	cloud_refresh()


func cloud_refresh() -> void:
	_settings_refresh()
	if cloud_box == null or not is_instance_valid(cloud_box) or not has_modal():
		return
	while cloud_box.get_child_count() > 1:
		var ch := cloud_box.get_child(1)
		cloud_box.remove_child(ch)
		ch.queue_free()
	var n = game.net
	var st := "✓ Seu progresso está guardado na nuvem (último: %s)" % n.cloud_last if n.cloud_ok else ("⚠ Esta conta está sendo usada em outro celular." if n.cloud_fail else "Conectando ao servidor...")
	cloud_box.add_child(mk_lbl("Seu código:  %s" % game.my_code(), 26, Color("f4c542"), 4))
	# conta Google (o jeito mais fácil de nunca perder a conta)
	if n.g_mail != "":
		cloud_box.add_child(mk_lbl("✓ Conectado ao Google:  %s" % n.g_mail, 20, Color("7dffa8"), 3))
	else:
		if game.player_level() <= 1:
			# conta nova: o mais provável é que a pessoa já jogava e quer ENTRAR
			cloud_box.add_child(mk_lbl("Já jogava em outro celular ou no APK antigo?", 18, Color(1, 1, 1, 0.75), 2))
			var gt := mk_btn("G   ENTRAR NA MINHA CONTA (GOOGLE)", 420, 60, GREEN, 21)
			gt.pressed.connect(func():
				game.net.send_glink("login")
				say("Abrindo o Google... escolha a conta."))
			cloud_box.add_child(gt)
			cloud_box.add_child(mk_lbl("É novo? Guarde esta conta no seu Google:", 16, Color(1, 1, 1, 0.5), 2))
		var gb := mk_btn("G   CONECTAR COM GOOGLE", 420, 60 if game.player_level() > 1 else 48, Color("4285f4"), 22 if game.player_level() > 1 else 18)
		gb.pressed.connect(func():
			game.net.send_glink("link")
			say("Abrindo o Google... escolha sua conta."))
		cloud_box.add_child(gb)
	cloud_box.add_child(mk_lbl(st, 18, Color("7dffa8") if n.cloud_ok else Color(1, 0.85, 0.5), 2))
	cloud_box.add_child(mk_lbl("Senha: " + ("criada ✓" if n.cloud_pass else "ainda não criada (opcional se conectou o Google)"), 17, Color(1, 1, 1, 0.8), 2))
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	prow.alignment = BoxContainer.ALIGNMENT_CENTER
	cloud_box.add_child(prow)
	var pe := _edit("Nova senha (4 a 20)", true, 20)
	pe.custom_minimum_size = Vector2(300, 54)
	prow.add_child(pe)
	var b1 := mk_btn("TROCAR SENHA" if n.cloud_pass else "CRIAR SENHA", 220, 54, GREEN, 20)
	b1.pressed.connect(func():
		var pw := pe.text.strip_edges()
		if pw.length() < 4:
			say("A senha precisa ter pelo menos 4 caracteres.")
			return
		game.net.send_setpass(pw)
		say("Salvando senha..."))
	prow.add_child(b1)
	if n.g_last_err != "":
		var el := mk_lbl("Login rápido falhou: " + n.g_last_err, 14, Color(1, 0.45, 0.45), 2)
		el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		el.custom_minimum_size.x = 440
		cloud_box.add_child(el)
	if n.g_mail != "" or game.player_level() > 1:
		# o botão verde de cima já faz isso na conta nova; aqui só aparece para quem já tem progresso
		cloud_box.add_child(mk_lbl("— Quer entrar em outra conta? —", 18, Color(1, 1, 1, 0.6), 2))
		var gl := mk_btn("G   ENTRAR COM GOOGLE", 420, 58, Color("4285f4"), 22)
		gl.pressed.connect(func():
			game.net.send_glink("login")
			say("Abrindo o Google... escolha a conta."))
		cloud_box.add_child(gl)
	cloud_box.add_child(mk_lbl("Entrar com código e senha:", 16, Color(1, 1, 1, 0.5), 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	cloud_box.add_child(row)
	var ce := _edit("Código", false, 8)
	ce.custom_minimum_size = Vector2(150, 54)
	row.add_child(ce)
	var cpe := _edit("Senha", true, 20)
	cpe.custom_minimum_size = Vector2(160, 54)
	row.add_child(cpe)
	var b2 := mk_btn("ENTRAR", 200, 54, BLUE, 20)
	b2.pressed.connect(func():
		var cd := ce.text.strip_edges().to_upper()
		var pw2 := cpe.text
		if cd.length() < 4 or pw2.length() < 4:
			say("Digite o código e a senha da conta.")
			return
		if cd == game.my_code():
			say("Esse já é o código deste celular.")
			return
		game.net.send_recover(cd, pw2)
		say("Procurando a conta..."))
	row.add_child(b2)
	var lo := mk_btn("SAIR DA CONTA (trocar de conta)", 420, 54, Color("8a3b3b"), 19)
	lo.pressed.connect(func(): game.safety.logout_flow())
	cloud_box.add_child(mk_lbl(" ", 8, Color(1, 1, 1, 0), 1))
	cloud_box.add_child(lo)
	var b3 := mk_btn("FECHAR", 200, 52, GRAY, 20)
	b3.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b3.pressed.connect(close_modal)
	cloud_box.add_child(b3)


func cloud_recover_result(m: Dictionary) -> void:
	if not bool(m.get("ok", false)):
		say(str(m.get("msg", "Não deu certo.")))
		return
	var cd := str(m.get("code", ""))
	var sv = m.get("save", {})
	var coins := int(float((sv as Dictionary).get("coins", 0))) if sv is Dictionary else 0
	var ed = m.get("eco", null)
	if ed is Dictionary:
		coins = int(float(ed.get("coins", coins)))
	confirm("ENTRAR NA CONTA %s?" % cd, "Conta encontrada (%d moedas).\nO progresso DESTE celular será trocado pelo da conta %s." % [coins, cd], "ENTRAR", func():
		game.apply_recovered(cd, str(m.get("tok", "")), sv if sv is Dictionary else {}, m.get("eco", null))
		show_screen("main")
		say("Pronto! Você entrou na conta %s." % cd), "CANCELAR", func(): pass)


# ---------------------------------------------------------------- replays salvos dentro do jogo
var rp_list: VBoxContainer
var rp_view: TextureRect
var rp_cur := ""
var rp_title: Label
var rp_hint: Label


func _build_replays() -> void:
	var v := mk_screen("replays", 12)
	add_bg("replays", "res://assets/menu_bg.jpg", 0.25)  # mesmo fundo do lobby em todos os menus (e a mesa atrás não gasta nada)
	rp_title = mk_lbl("MEUS REPLAYS", 48, Color("f4c542"), 10)
	v.add_child(rp_title)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	v.add_child(row)
	var left := PanelContainer.new()
	left.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.09, 0.9), 20, Color(1, 1, 1, 0.2), 2, 10))
	row.add_child(left)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(420, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	left.add_child(sc)
	rp_list = VBoxContainer.new()
	rp_list.add_theme_constant_override("separation", 10)
	rp_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(rp_list)
	var right := PanelContainer.new()
	right.add_theme_stylebox_override("panel", sbox(Color(0, 0, 0, 0.85), 20, Color("f4c542"), 2, 8))
	row.add_child(right)
	rp_view = TextureRect.new()
	rp_view.custom_minimum_size = Vector2(612, 344)
	rp_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rp_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rp_view.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/gif_pal.gdshader")
	rp_view.material = pm
	right.add_child(rp_view)
	rp_hint = mk_lbl("Toque em ▶ VER para assistir\nem tela cheia, com câmera lenta.\n\nLá você também salva na\nGALERIA ou ENVIA no WhatsApp.", 24, Color(1, 1, 1, 0.85), 3)
	rp_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	right.add_child(rp_hint)
	var back := mk_btn("◀  VOLTAR", 260, 60, GRAY, 26)
	back.pressed.connect(func():
		game.replay.stop_play()
		show_screen("settings"))
	v.add_child(back)


func open_replays() -> void:
	if not screens.has("replays"):
		_build_replays()
	show_screen("replays")
	_replays_refresh()


func _replays_refresh() -> void:
	for c in rp_list.get_children():
		c.queue_free()
	var lst: Array = game.replay.list_local()
	rp_title.text = "MEUS REPLAYS  (%d/%d)" % [lst.size(), game.replay.MAX_SAVED]
	if lst.is_empty():
		var el := mk_lbl("Nenhum replay ainda.\n\nNa partida, toque no botão\n● 30s (embaixo do pause)\npara salvar a jogada.", 22, Color(1, 1, 1, 0.75), 3)
		el.custom_minimum_size = Vector2(400, 300)
		rp_list.add_child(el)
		rp_view.texture = null
		return
	if rp_cur == "" or not lst.has(rp_cur):
		rp_cur = str(lst[0])
	rp_hint.visible = false
	if game.replay.is_state(rp_cur):
		rp_view.texture = null
		rp_hint.visible = true
	elif not game.replay.play_local(rp_cur, rp_view):
		rp_view.texture = null
	for nm in lst:
		var n: String = nm
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", sbox(Color(0.08, 0.12, 0.2) if n != rp_cur else Color(0.2, 0.15, 0.04), 14, GOLD if n == rp_cur else Color(1, 1, 1, 0.15), 2, 8))
		rp_list.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)
		# Sinucou_20261119_211704 -> 19/11 21:17
		var ds := n.get_slice("_", 1)
		var ts := n.get_slice("_", 2)
		var label := "Replay  %s/%s  %s:%s" % [ds.substr(6, 2), ds.substr(4, 2), ts.substr(0, 2), ts.substr(2, 2)] if ds.length() >= 8 and ts.length() >= 4 else n
		vb.add_child(mk_lbl(label, 20, Color.WHITE, 3))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		hb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(hb)
		var bv := mk_btn("▶ VER", 110, 46, BLUE, 18)
		bv.pressed.connect(func():
			rp_cur = n
			if game.replay.is_state(n):
				game.replay.start_watch(n)
			else:
				_replays_refresh())
		hb.add_child(bv)
		var bo := mk_btn("ENVIAR", 170, 46, GREEN, 18)
		bo.pressed.connect(func(): game.replay.open_local(n))
		hb.add_child(bo)
		var bd := mk_btn("APAGAR", 96, 46, RED, 16)
		bd.pressed.connect(func():
			confirm("APAGAR REPLAY", "Apagar este replay?", "APAGAR", func():
				game.replay.delete_local(n)
				_replays_refresh(), "CANCELAR", func(): pass))
		hb.add_child(bd)


func _save_name() -> void:
	var n: String = game.name_tidy(name_edit.text).left(15)
	var why: String = game.name_problem(n)
	if why != "":
		say(why, 3.5)
		return
	game.save.name = n
	game.write_save()
	game.net.send_hello()
	refresh_top()
	say("Nome salvo: " + game.my_name())


func _cycle_timer() -> void:
	var opts := [20, 30, 45, 0]
	var i := opts.find(int(game.save.timer))
	game.save.timer = opts[(i + 1) % opts.size()]
	game.write_save()
	_settings_refresh()


func _toggle(k: String) -> void:
	game.save[k] = not bool(game.save.get(k, true))
	game.write_save()
	if k == "push_rem" and game.net != null:
		game.net.world_send({"t": "push_pref", "rem": bool(game.save[k])})
	_settings_refresh()


func _settings_refresh() -> void:
	if set_rep_lb != null and is_instance_valid(set_rep_lb):
		set_rep_lb.visible = game.safety != null and game.safety.is_owner()
	if set_perf_lb != null and is_instance_valid(set_perf_lb):
		set_perf_lb.visible = game.safety != null and game.safety.is_owner()
	if name_edit != null and not name_edit.has_focus():
		name_edit.text = str(game.save.get("name", ""))
	for b in set_rows:
		if is_instance_valid(b):
			(b.get_meta("cv") as Control).queue_redraw()
	if set_code_lbl != null:
		set_code_lbl.text = "Seu código:  " + game.my_code()
	if set_g_chip != null:
		var gm: String = game.net.g_mail if game.net != null else ""
		var ok := gm != ""
		var col := Color("1fa85a") if ok else Color("c98a12")
		set_g_chip.add_theme_stylebox_override("panel", sbox(Color(col.r, col.g, col.b, 0.16), 14, Color(col.r, col.g, col.b, 0.6), 2))
		set_g_lbl.text = ("✓  Conta Google conectada:  " + gm) if ok else ("⚠  Já jogava? Toque abaixo e ENTRE COM GOOGLE" if game.player_level() <= 1 else "⚠  Google não conectado — conecte e não perca nada")
		set_g_lbl.add_theme_color_override("font_color", Color("7dffa8") if ok else Color("ffd27a"))


# ---------------------------------------------------------------- pausa / fim
func _build_pause() -> void:
	var v := mk_screen("pause", 14)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.95), 30, Color(0.96, 0.77, 0.26, 0.85), 3, 20))
	v.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	p.add_child(margin(vb, 26))
	var hd := Control.new()
	hd.custom_minimum_size = Vector2(420, 86)
	hd.draw.connect(func():
		var c := Vector2(210, 40)
		hd.draw_circle(c, 34, Color("f4c542"))
		hd.draw_circle(c, 29, Color("1b1e2b"))
		hd.draw_rect(Rect2(c.x - 13, c.y - 15, 9, 30), Color("f4c542"))
		hd.draw_rect(Rect2(c.x + 4, c.y - 15, 9, 30), Color("f4c542")))
	vb.add_child(hd)
	vb.add_child(mk_lbl("JOGO PAUSADO", 40, Color("f4c542"), 8))
	pause_info = mk_lbl("", 18, Color(1, 1, 1, 0.75), 2)
	vb.add_child(pause_info)
	var b1 := mk_btn("▶  CONTINUAR", 400, 72, GREEN, 30)
	b1.pressed.connect(_resume)
	vb.add_child(b1)
	pause_sfx = mk_btn("", 400, 56, GRAY, 22)
	pause_sfx.pressed.connect(func():
		_toggle("sfx")
		_pause_refresh())
	vb.add_child(pause_sfx)
	var b2 := mk_btn("SAIR DA PARTIDA", 400, 56, Color("8a2a2a"), 22)
	b2.pressed.connect(func():
		confirm("SAIR DA PARTIDA?", "A partida atual será perdida.", "SAIR", _to_menu, "VOLTAR AO JOGO", func(): pass))
	vb.add_child(b2)
	vb.add_child(mk_lbl("Dica: o botão VOLTAR do celular só pausa, não fecha o jogo.", 14, Color(1, 1, 1, 0.5), 1))


func _pause_refresh() -> void:
	if pause_sfx == null:
		return
	pause_sfx.text = "SOM: " + ("LIGADO" if game.save.sfx else "DESLIGADO")
	var mt := {0: "Contra a IA", 1: "2 Jogadores", 2: "Treino", 3: "Online"}
	pause_info.text = "%s   •   vez de %s" % [mt.get(int(game.mode), ""), str(game.players[game.turn])]
	if int(game.mode) == 3:
		pause_info.text += "\n(online não pausa: o tempo continua correndo)"


# ---------------------------------------------------------------- janela de confirmação
var modal_layer: Control
var pause_info: Label
var pause_sfx: Button


func has_modal() -> bool:
	return modal_layer != null and is_instance_valid(modal_layer)


func close_modal() -> void:
	if has_modal():
		modal_layer.queue_free()
	modal_layer = null


# ícone grande do prêmio (moedas, Grana, giro ou o item: taco/mesa)
func reward_icon(r: Dictionary, sz: float) -> Control:
	if r.has("item"):
		var item: Dictionary = {}
		for it in game.FELTS + game.CUES + game.ELITE + game.DECKS + game.WFX + game.RAILS:
			if it.id == r.item:
				item = it
		var ic := Control.new()
		ic.custom_minimum_size = Vector2(sz * 2.2, sz * 1.3)
		if item.has("deck") or item.has("wfx"):
			ic.custom_minimum_size = Vector2(184, 150)
			if item.has("deck"):
				_deck_preview(ic, str(item.deck))
			else:
				_wfx_preview(ic, str(item.wfx))
			return ic
		if item.has("shaft"):
			_cue_preview(ic, item, Vector2(sz * 1.1, sz * 0.65), sz * 2.0, -24.0, sz * 0.22, 1.0, fx_nodes)
		elif not item.is_empty():
			_mini_table(ic, item, sz * 2.2)
		return ic
	if r.has("spins"):
		var w := Control.new()
		w.custom_minimum_size = Vector2(sz, sz)
		w.draw.connect(func():
			var c := Vector2(sz, sz) / 2.0
			var rr := sz * 0.45
			var cc := [Color("2f7fd6"), Color("1fa85a"), Color("c94444"), Color("e3a928"), Color("8e44ad"), Color("16897f")]
			for k in 6:
				var pts := PackedVector2Array([c])
				for j in 7:
					pts.append(c + Vector2.from_angle(float(k) * TAU / 6.0 + float(j) * TAU / 36.0) * rr)
				w.draw_colored_polygon(pts, cc[k])
			w.draw_arc(c, rr, 0, TAU, 48, Color("f4c542"), sz * 0.05)
			w.draw_circle(c, sz * 0.1, Color("1b1e2b")))
		return w
	if r.has("grana") and not r.has("coins"):
		return grana_icon(sz)
	return coin_icon(sz)


# janela de prêmio: raios girando, brilhos e o que você ganhou
func show_reward(head: String, big: String, r: Dictionary) -> void:
	close_modal()
	game.play("win")
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0.0, 0.01, 0.03, 0.82)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	# dois feixes de luz girando em sentidos opostos
	var rays := Control.new()
	rays.size = Vector2(1000, 1000)
	rays.pivot_offset = Vector2(500, 500)
	rays.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays.draw.connect(func():
		var c := Vector2(500, 500)
		for k in 12:
			var a0 := float(k) * TAU / 12.0
			rays.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a0 - 0.11) * 500.0, c + Vector2.from_angle(a0 + 0.11) * 500.0]), Color(1.0, 0.82, 0.3, 0.08))
		for k in 8:
			rays.draw_circle(c, 40.0 + k * 30.0, Color(1.0, 0.78, 0.25, 0.04)))
	modal_layer.add_child(rays)
	var rays2 := Control.new()
	rays2.size = Vector2(800, 800)
	rays2.pivot_offset = Vector2(400, 400)
	rays2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rays2.draw.connect(func():
		var c := Vector2(400, 400)
		for k in 16:
			var a0 := float(k) * TAU / 16.0 + 0.1
			rays2.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a0 - 0.04) * 400.0, c + Vector2.from_angle(a0 + 0.04) * 400.0]), Color(1, 1, 1, 0.05)))
	modal_layer.add_child(rays2)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var p := PanelContainer.new()
	var psb := sbox(Color(0.05, 0.07, 0.13, 0.98), 30, Color("f4c542"), 3, 30)
	psb.shadow_color = Color(1.0, 0.75, 0.2, 0.25)
	psb.shadow_size = 26
	p.add_theme_stylebox_override("panel", psb)
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.custom_minimum_size = Vector2(480, 0)
	p.add_child(margin(vb, 22))
	# faixa vermelha com o título do prêmio
	var rib := Control.new()
	rib.custom_minimum_size = Vector2(480, 54)
	rib.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		var w := 440.0
		var x0 := 20.0
		rib.draw_colored_polygon(PackedVector2Array([Vector2(x0 - 18, 14), Vector2(x0 + 10, 14), Vector2(x0 + 10, 48), Vector2(x0 - 18, 48), Vector2(x0 - 6, 31)]), Color("8a1c24"))
		rib.draw_colored_polygon(PackedVector2Array([Vector2(x0 + w + 18, 14), Vector2(x0 + w - 10, 14), Vector2(x0 + w - 10, 48), Vector2(x0 + w + 18, 48), Vector2(x0 + w + 6, 31)]), Color("8a1c24"))
		rib.draw_style_box(sbox(Color("d23a44"), 8, Color("ffd34a"), 2), Rect2(x0, 6, w, 38))
		rib.draw_style_box(sbox(Color(1, 1, 1, 0.12), 6), Rect2(x0 + 6, 9, w - 12, 12))
		var ht := head.to_upper()
		var fs := 20 if ht.length() < 34 else 15
		rib.draw_string(f, Vector2(x0, 32), ht, HORIZONTAL_ALIGNMENT_CENTER, w, fs, Color.WHITE))
	vb.add_child(rib)
	var ttl := Control.new()
	ttl.custom_minimum_size = Vector2(480, 64)
	ttl.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		ttl.draw_string_outline(f, Vector2(0, 52), "VOCÊ GANHOU!", HORIZONTAL_ALIGNMENT_CENTER, 480, 50, 12, Color("3a2402"))
		ttl.draw_string_outline(f, Vector2(0, 52), "VOCÊ GANHOU!", HORIZONTAL_ALIGNMENT_CENTER, 480, 50, 4, Color("fff0b0"))
		ttl.draw_string(f, Vector2(0, 52), "VOCÊ GANHOU!", HORIZONTAL_ALIGNMENT_CENTER, 480, 50, Color("f7c33a")))
	vb.add_child(ttl)
	# ícone grande sobre um brilho redondo
	var glow := Control.new()
	glow.custom_minimum_size = Vector2(480, 170)
	glow.draw.connect(func():
		var c := Vector2(240, 85)
		for k in 6:
			glow.draw_circle(c, 80.0 - k * 10.0, Color(1.0, 0.8, 0.3, 0.05 + k * 0.025)))
	vb.add_child(glow)
	var ic := reward_icon(r, 120.0)
	glow.add_child(ic)
	ic.position = Vector2(240, 85) - ic.custom_minimum_size / 2.0
	var bl := mk_lbl(big, 34, Color.WHITE, 6)
	bl.custom_minimum_size = Vector2(460, 0)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(bl)
	var amount := int(r.get("coins", 0)) if r.has("coins") and not r.has("item") else 0
	if amount > 0:
		# número subindo até o valor ganho
		var nt := bl.create_tween()
		nt.tween_method(func(v: float): bl.text = big.replace(str(amount), str(int(v))), 0.0, float(amount), 0.9).set_delay(0.35)
	var ok := mk_btn("PEGAR!", 300, 70, GOLD, 30)
	for stn in ["normal", "hover", "pressed"]:
		var sbb := sbox(Color("f4b923") if stn != "pressed" else Color("d99a10"), 22, Color("fff0b0") if stn == "normal" else Color.WHITE, 3, 10 if stn != "pressed" else 2)
		ok.add_theme_stylebox_override(stn, sbb)
	ok.add_theme_color_override("font_color", Color("3a2402"))
	ok.add_theme_color_override("font_hover_color", Color("3a2402"))
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func():
		if amount > 0:
			_fly_coins(ic.get_global_rect().get_center(), amount)
		close_modal())
	vb.add_child(ok)
	# brilhos subindo
	for k in 16:
		var sp := Label.new()
		sp.text = "✦"
		sp.add_theme_font_size_override("font_size", randi_range(16, 32))
		sp.add_theme_color_override("font_color", [Color("ffe066"), Color.WHITE, Color("ffcf6a")][k % 3])
		sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
		modal_layer.add_child(sp)
		var vs: Vector2 = root.size
		var x0 := vs.x * 0.5 + randf_range(-420, 420)
		sp.position = Vector2(x0, vs.y * 0.5 + randf_range(40, 280))
		sp.modulate.a = 0.0
		var tw := sp.create_tween().set_loops()
		tw.tween_interval(randf_range(0.0, 1.6))
		tw.tween_property(sp, "modulate:a", 1.0, 0.25)
		tw.parallel().tween_property(sp, "position:y", sp.position.y - randf_range(180, 320), 1.7).from(sp.position.y)
		tw.tween_property(sp, "modulate:a", 0.0, 0.4)
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	rays.position = root.size / 2.0 - rays.size / 2.0
	rays2.position = root.size / 2.0 - rays2.size / 2.0
	var rt := rays.create_tween().set_loops()
	rt.tween_property(rays, "rotation", TAU, 18.0).from(0.0)
	var rt2 := rays2.create_tween().set_loops()
	rt2.tween_property(rays2, "rotation", -TAU, 26.0).from(0.0)
	p.pivot_offset = p.size / 2.0
	p.scale = Vector2(0.4, 0.4)
	p.modulate.a = 0.0
	var pt := p.create_tween().set_parallel()
	pt.tween_property(p, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	pt.tween_property(p, "modulate:a", 1.0, 0.2)
	ic.pivot_offset = ic.custom_minimum_size / 2.0
	var it := ic.create_tween().set_loops()
	it.tween_property(ic, "position:y", ic.position.y - 8, 0.9).set_trans(Tween.TRANS_SINE)
	it.tween_property(ic, "position:y", ic.position.y, 0.9).set_trans(Tween.TRANS_SINE)


# ao pegar o prêmio: moedas voam até o contador lá em cima, que vai subindo
func _fly_coins(from: Vector2, amount: int) -> void:
	if coin_lbl == null or not topbar.visible:
		refresh_top()
		return
	var to := coin_lbl.get_global_rect().get_center() + Vector2(-40, 0)
	var final := int(game.save.coins)
	var start := final - amount
	coin_lbl.text = str(start)
	var n := 10
	for i in n:
		var cn := Control.new()
		cn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cn.size = Vector2(36, 36)
		cn.draw.connect(func(): draw_coin(cn, Vector2(18, 18), 16))
		root.add_child(cn)
		cn.position = from - Vector2(18, 18) + Vector2(randf_range(-50, 50), randf_range(-30, 30))
		var mid := cn.position.lerp(to, 0.5) + Vector2(randf_range(-120, 120), -120)
		var tw := cn.create_tween()
		tw.tween_interval(i * 0.06)
		var p0 := cn.position
		tw.tween_method(func(t: float):
			var a := p0.lerp(mid, t)
			var b := mid.lerp(to - Vector2(18, 18), t)
			cn.position = a.lerp(b, t)
			cn.scale = Vector2.ONE * (1.0 - 0.4 * t), 0.0, 1.0, 0.65).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		var idx := i
		tw.tween_callback(func():
			cn.queue_free()
			game.play("click", 0.4)
			coin_lbl.text = str(start + int(float(amount) * float(idx + 1) / float(n)))
			if idx == n - 1:
				coin_lbl.text = str(final)
				var bt := coin_lbl.create_tween()
				coin_lbl.pivot_offset = coin_lbl.size / 2.0
				bt.tween_property(coin_lbl, "scale", Vector2(1.25, 1.25), 0.08)
				bt.tween_property(coin_lbl, "scale", Vector2.ONE, 0.15))


func confirm(title: String, msg: String, yes: String, yes_cb: Callable, no: String, no_cb: Callable) -> void:
	close_modal()
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.6)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.97), 26, Color("f4c542"), 3, 20))
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(margin(vb, 24))
	vb.add_child(mk_lbl(title, 34, Color("f4c542"), 6))
	vb.add_child(mk_lbl(msg, 20, Color(1, 1, 1, 0.85), 2))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	var by := mk_btn(yes, 220, 62, GREEN if yes != "SAIR" else RED, 22)
	by.pressed.connect(func():
		close_modal()
		yes_cb.call())
	row.add_child(by)
	var bn := mk_btn(no, 220, 62, GRAY, 20)
	bn.pressed.connect(func():
		close_modal()
		if no_cb.is_valid():
			no_cb.call())
	bn.visible = no != ""
	row.add_child(bn)


# botão voltar do celular nos menus
func menu_back() -> void:
	match cur:
		"main", "":
			confirm("SAIR DO JOGO?", "Quer mesmo fechar o jogo?", "SAIR", func(): get_tree().quit(), "FICAR", func(): pass)
		"online":
			_online_back()
		"amigos":
			show_screen("online" if _came_from_online else "main")
		"over":
			_to_menu()
		_:
			show_screen("main")


func _resume() -> void:
	game.paused = false
	show_screen("")


func _to_menu() -> void:
	game.go_menu()


var over_fx: Control          # fundo animado (raios, brilho)
var over_cards: Control       # você x adversário
var over_coins: Label
var over_xp: Control
var over_lvl: Label
var over_bet: Label
var over_won := false
var over_t := 0.0
var over_xp_from := 0.0
var over_xp_to := 0.0
var over_xp_shown := 0.0
var over_lvl_up := false
var over_box: Control


func _build_over() -> void:
	var v := mk_screen("over", 10)
	over_fx = Control.new()
	over_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	over_fx.draw.connect(_draw_over_fx)
	v.get_parent().add_child(over_fx)
	v.get_parent().move_child(over_fx, 0)
	over_box = VBoxContainer.new()
	(over_box as VBoxContainer).add_theme_constant_override("separation", 8)
	(over_box as VBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(over_box)
	over_title = mk_lbl("VITÓRIA!", 70, Color("f4c542"), 14)
	over_title.resized.connect(func(): over_title.pivot_offset = over_title.size / 2.0)
	over_box.add_child(over_title)
	over_sub = mk_lbl("", 26, Color.WHITE, 5)
	over_box.add_child(over_sub)
	over_cards = Control.new()
	over_cards.custom_minimum_size = Vector2(620, 150)
	over_cards.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	over_cards.draw.connect(_draw_over_cards)
	over_box.add_child(over_cards)
	# recompensas
	var rp := PanelContainer.new()
	rp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.09, 0.92), 22, Color(1, 0.82, 0.3, 0.55), 2, 10))
	over_box.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 6)
	rp.add_child(margin(rv, 14))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	rv.add_child(row)
	var cic := Control.new()
	cic.custom_minimum_size = Vector2(46, 46)
	cic.draw.connect(func():
		var bounce := 1.0 + 0.12 * maxf(0.0, sin(over_t * 14.0)) * clampf(1.6 - over_t, 0.0, 1.0)
		cic.draw_circle(Vector2(23, 25), 21 * bounce, Color("b7791f"))
		cic.draw_circle(Vector2(23, 23), 20 * bounce, Color("f4c542"))
		cic.draw_circle(Vector2(23, 23), 14 * bounce, Color("ffd96a"))
		cic.draw_string(ThemeDB.fallback_font, Vector2(0, 31), "$", HORIZONTAL_ALIGNMENT_CENTER, 46, 24, Color("8a5a10")))
	row.add_child(cic)
	over_coins = mk_lbl("+0", 44, Color("ffe066"), 8)
	row.add_child(over_coins)
	over_reward = mk_lbl("", 20, Color(1, 1, 1, 0.7), 3)
	row.add_child(over_reward)
	over_lvl = mk_lbl("", 18, Color("8fd0ff"), 3)
	rv.add_child(over_lvl)
	over_xp = Control.new()
	over_xp.custom_minimum_size = Vector2(520, 24)
	over_xp.draw.connect(func():
		var w := over_xp.size.x
		over_xp.draw_style_box(sbox(Color(0, 0, 0, 0.55), 12, Color(1, 1, 1, 0.15), 1), Rect2(0, 2, w, 20))
		var fr := fposmod(over_xp_shown, 100.0) / 100.0
		if over_xp_shown >= over_xp_to - 0.01 and int(over_xp_to) % 100 == 0 and over_xp_to > over_xp_from:
			fr = 1.0
		if fr > 0.01:
			over_xp.draw_style_box(sbox(Color("3aa0ff"), 10), Rect2(2, 4, (w - 4) * fr, 16))
			over_xp.draw_style_box(sbox(Color(1, 1, 1, 0.25), 8), Rect2(4, 5, (w - 8) * fr, 6))
			var gx := 2.0 + (w - 4) * fr
			over_xp.draw_circle(Vector2(gx, 12), 8, Color(0.6, 0.85, 1.0, 0.5 + 0.3 * sin(over_t * 8.0))))
	rv.add_child(over_xp)
	over_bet = mk_lbl("", 18, Color("ffd35a"), 3)
	rv.add_child(over_bet)
	over_rank = mk_lbl("", 20, Color("8dffb0"), 4)
	over_rank.visible = false
	rv.add_child(over_rank)
	var bh := HBoxContainer.new()
	bh.alignment = BoxContainer.ALIGNMENT_CENTER
	bh.add_theme_constant_override("separation", 14)
	over_box.add_child(bh)
	var b1 := mk_btn("REVANCHE", 300, 70, GREEN, 30)
	over_rematch = b1
	b1.pressed.connect(_rematch)
	var b2 := mk_btn("MENU", 240, 70, GRAY, 28)
	b2.pressed.connect(_to_menu)
	bh.add_child(b1)
	bh.add_child(b2)
	var b3 := mk_btn("● SALVAR REPLAY (30s)", 300, 46, Color("8a2630"), 18)
	b3.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b3.pressed.connect(func(): game.replay.save_clip())
	over_box.add_child(b3)


func _draw_over_fx() -> void:
	if cur != "over":
		return
	var sz := over_fx.size
	var c := Vector2(sz.x / 2.0, 150)
	if over_won:
		# raios dourados girando atrás do título
		for i in 14:
			var a0 := over_t * 0.25 + float(i) * TAU / 14.0
			var rr := sz.x * 0.75
			over_fx.draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a0) * rr, c + Vector2.from_angle(a0 + 0.12) * rr]), Color(1.0, 0.82, 0.3, 0.07))
		for k in 5:
			over_fx.draw_circle(c, 260.0 - k * 45.0, Color(1.0, 0.78, 0.25, 0.04))
		# brilhos subindo
		for i in 30:
			var fi := float(i)
			var life := fposmod(over_t * (0.12 + fposmod(fi * 0.37, 1.0) * 0.1) + fposmod(sin(fi * 12.9) * 437.5, 1.0), 1.0)
			var x := fposmod(sin(fi * 78.2) * 4375.5, 1.0) * sz.x
			var y := sz.y * (1.0 - life)
			var a := sin(life * PI) * 0.8
			over_fx.draw_circle(Vector2(x, y), 1.5 + fposmod(fi * 0.71, 1.0) * 2.5, Color(1.0, 0.9, 0.55, a))
	else:
		for k in 5:
			over_fx.draw_circle(c, 240.0 - k * 42.0, Color(0.35, 0.5, 0.8, 0.035))


func _draw_over_cards() -> void:
	var f: Font = ThemeDB.fallback_font
	var w := over_cards.size.x
	var sides := _over_people()
	for k in 2:
		var cx := w * (0.22 if k == 0 else 0.78)
		var person: Dictionary = sides[k]
		var won: bool = person.won
		var appear := clampf((over_t - 0.25 - k * 0.12) * 4.0, 0.0, 1.0)
		if appear <= 0.0:
			continue
		var off := (1.0 - appear) * (-60.0 if k == 0 else 60.0)
		var p := Vector2(cx + off, 62)
		var col := Color("f4c542") if won else Color(0.6, 0.65, 0.75)
		over_cards.draw_circle(p, 50, Color(col.r, col.g, col.b, 0.18 * appear))
		AV.draw(over_cards, p, 38, str(person.av), str(person.frame), over_t)
		if won:
			# coroa do vencedor
			var cp := p + Vector2(0, -56 + 3.0 * sin(over_t * 3.0))
			over_cards.draw_colored_polygon(PackedVector2Array([cp + Vector2(-20, 10), cp + Vector2(-22, -8), cp + Vector2(-10, 2), cp + Vector2(0, -12), cp + Vector2(10, 2), cp + Vector2(22, -8), cp + Vector2(20, 10)]), Color("f4c542"))
			over_cards.draw_rect(Rect2(cp + Vector2(-20, 8), Vector2(40, 6)), Color("d4a017"))
			for gx in [-12.0, 0.0, 12.0]:
				over_cards.draw_circle(cp + Vector2(gx, 4), 2.5, Color("ff4a6a"))
		var nm := str(person.name).substr(0, 14)
		over_cards.draw_string_outline(f, Vector2(p.x - 150, 128), nm, HORIZONTAL_ALIGNMENT_CENTER, 300, 22, 5, Color(0, 0, 0, 0.6))
		over_cards.draw_string(f, Vector2(p.x - 150, 128), nm, HORIZONTAL_ALIGNMENT_CENTER, 300, 22, Color.WHITE if won else Color(1, 1, 1, 0.7))
		over_cards.draw_string(f, Vector2(p.x - 150, 148), "VENCEU" if won else "", HORIZONTAL_ALIGNMENT_CENTER, 300, 14, Color("f4c542"))
	var vs := clampf((over_t - 0.4) * 3.0, 0.0, 1.0)
	if vs > 0.0:
		over_cards.draw_string_outline(f, Vector2(w / 2.0 - 60, 76), "VS", HORIZONTAL_ALIGNMENT_CENTER, 120, int(40 * vs), 6, Color(0, 0, 0, 0.6))
		over_cards.draw_string(f, Vector2(w / 2.0 - 60, 76), "VS", HORIZONTAL_ALIGNMENT_CENTER, 120, int(40 * vs), Color(1, 1, 1, 0.85))


func _over_people() -> Array:
	var me := {"name": "Você", "av": str(game.save.get("av", "b8")), "frame": str(game.save.get("frame", "simples")), "won": false}
	var op := {"name": "Adversário", "av": "b1", "frame": "simples", "won": false}
	var w: int = game.winner
	if game.mode == game.Mode.AI:
		me.won = w == 0
		op.name = "IA GoScripts"
		op.av = "b8"
		op.won = not me.won
	elif game.mode == game.Mode.ONLINE:
		var ms: int = game.net_seat
		me.won = w == ms % 2
		op.won = not me.won
		var os2: int = (ms + 1) % maxi(2, game.seat_names.size())
		if game.net4:
			op.name = "Dupla adversária"
			me.name = "Sua dupla"
		elif game.players.size() > 1:
			op.name = str(game.players[1 - mini(ms, 1)])
		var _u = os2
	else:
		me.name = str(game.players[0]) if game.players.size() > 0 else "Jogador 1"
		op.name = str(game.players[1]) if game.players.size() > 1 else "Jogador 2"
		me.won = w == 0
		op.won = w == 1
	return [me, op]


func _rematch() -> void:
	if game.mode == game.Mode.ONLINE:
		game.net.ask_rematch()
		over_rematch.disabled = true
		over_rematch.text = "ESPERANDO..."
		say("Revanche pedida! Esperando o adversário aceitar...")
		return
	show_screen("")
	game.start_game(game.mode, game.diff)


# o adversário pediu revanche (sinuca na tela de fim, ou truco no quadro de fim)
func rematch_req(nm: String) -> void:
	if truco_node != null and is_instance_valid(truco_node):
		truco_node.say("%s quer REVANCHE! Toque em REVANCHE para jogar de novo." % nm)
		return
	if cur == "over" and over_rematch != null:
		over_sub.text = "%s quer REVANCHE!" % nm
		say("%s quer revanche! Toque em REVANCHE." % nm)


func show_over() -> void:
	var w: int = game.winner
	var won := true
	if game.mode == game.Mode.AI:
		won = w == 0
		over_sub.text = "Você venceu a IA GoScripts!" if won else "A IA GoScripts venceu desta vez."
		over_title.text = "VITÓRIA!" if won else "DERROTA"
	elif game.mode == game.Mode.ONLINE:
		won = w == game.net_seat % 2
		over_title.text = "VITÓRIA!" if won else "DERROTA"
		if game.net4:
			over_sub.text = "Sua dupla venceu a partida!" if won else "A dupla adversária venceu desta vez."
		else:
			over_sub.text = "Você venceu a partida online!" if won else "Seu adversário venceu desta vez."
	else:
		over_title.text = "FIM DE JOGO"
		over_sub.text = "%s venceu!" % game.players[w]
	over_won = won
	over_title.add_theme_color_override("font_color", Color("f4c542") if won else Color("8fa6c8"))
	# moedas ganhas (primeira linha do texto de prêmio) e aposta (linhas seguintes)
	var lines: PackedStringArray = str(game.reward_txt).split("\n")
	var coins := 0
	var rx := RegEx.new()
	rx.compile("([+-]?\\d+)")
	if lines.size() > 0:
		var m := rx.search(lines[0])
		if m != null:
			coins = int(m.get_string(1))
	over_reward.text = "moedas"
	over_bet.text = "\n".join(lines.slice(1)) if lines.size() > 1 else ""
	over_bet.visible = over_bet.text != ""
	var show_xp: bool = game.mode == game.Mode.AI or game.mode == game.Mode.ONLINE
	over_xp.visible = show_xp
	over_lvl.visible = show_xp
	over_xp_from = float(game.xp_before)
	over_xp_to = game.xp_norm()
	over_xp_shown = over_xp_from
	over_lvl_up = game.player_level() > game.lvl_before
	over_lvl.text = "NÍVEL %d   •   +%d XP" % [game.lvl_before, maxi(0, game.xp() - game.xp_raw_before)]
	over_coins.text = "+0"
	over_rank.visible = false
	over_rematch.visible = game.mode != game.Mode.ONLINE or (not game.net4 and not in_lobby() and not game.tour_active())
	over_rematch.disabled = false
	over_rematch.text = "REVANCHE"
	refresh_top()
	show_screen("over")
	over_t = 0.0
	# título entra pulando
	over_title.scale = Vector2(0.2, 0.2)
	over_title.pivot_offset = over_title.size / 2.0
	var tw := create_tween()
	tw.tween_property(over_title, "scale", Vector2(1.12, 1.12), 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(over_title, "scale", Vector2.ONE, 0.14)
	# moedas contando, depois a barra de XP enchendo
	var tc := create_tween()
	tc.tween_interval(0.6)
	var last := [0]
	tc.tween_method(func(v: float):
		var n := int(round(v))
		over_coins.text = ("+%d" % n) if n >= 0 else str(n)
		if n != last[0] and n % maxi(1, int(abs(coins) / 8.0)) == 0:
			game.play("coin", 0.45)
		last[0] = n, 0.0, float(coins), clampf(absf(coins) / 60.0, 0.5, 1.1))
	if show_xp:
		tc.tween_method(func(v: float):
			over_xp_shown = v
			over_xp.queue_redraw(), over_xp_from, over_xp_to, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tc.tween_callback(func():
			if over_lvl_up:
				game.play("levelup", 0.9)
				over_lvl.text = "SUBIU PARA O NÍVEL %d!" % game.player_level()
				over_lvl.add_theme_color_override("font_color", Color("ffd35a"))
				var tl := create_tween()
				over_lvl.pivot_offset = over_lvl.size / 2.0
				tl.tween_property(over_lvl, "scale", Vector2(1.25, 1.25), 0.15)
				tl.tween_property(over_lvl, "scale", Vector2.ONE, 0.2)
			else:
				over_lvl.add_theme_color_override("font_color", Color("8fd0ff")))


# ---------------------------------------------------------------- navegação
func show_screen(sname: String) -> void:
	cur_prev = cur
	cur = sname
	var real := "shop" if sname == "inv" else sname
	for k in screens.keys():
		var s: Control = screens[k]
		s.visible = k == real
		if k == real:
			s.modulate.a = 0.0
			var tw := create_tween().set_parallel(true)
			tw.tween_property(s, "modulate:a", 1.0, 0.22)
			if sname != "" and sname != cur_prev:
				s.position.y = 18.0
				tw.tween_property(s, "position:y", 0.0, 0.26).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var menus := ["main", "play", "online", "shop", "inv", "stats", "settings", "roleta", "raspa", "caixas", "passe", "truco", "amigos", "missoes"]
	if sname != cur_prev and sname != "" and sname != "over" and cur_prev != "":
		game.play("whoosh", 0.35)
	topbar.visible = menus.has(sname)
	dim.visible = sname != ""
	dim.color = Color(0.01, 0.05, 0.04, 0.62 if menus.has(sname) else (0.8 if sname == "over" else 0.5))
	if top_center != null:
		top_center.visible = false
	if sname == "amigos":
		_came_from_online = cur_prev == "online"
		_amigos_open()
	if sname == "online" and cur_prev != "amigos":
		_online_reset()
	elif sname == "roleta":
		_roleta_refresh()
		mini.refresh_tabs()
	elif sname == "raspa":
		mini.raspa_refresh()
	elif sname == "caixas":
		mini.caixas_refresh()
	elif sname == "passe":
		_pass_refresh()
	elif sname == "missoes":
		_missoes_refresh()
	elif sname == "perfil":
		_perfil_refresh()
	elif sname == "ranking":
		_ranking_refresh()
	elif sname == "torneio":
		_tour_paint()
	if sname == "online" or sname == "play" or sname == "truco":
		for k in ["bet_on", "bet_ai", "bet_tr"]:
			_stake_paint(k)
	if sname == "pause":
		_pause_refresh()
	if sname == "main":
		_month_refresh()
		missions_badge()
		if game.gift != null:
			game.gift.on_menu()
		game.net.store_update_check()
		# quem jogava antes do tutorial existir nunca ganhou "tut_done": vale também quem já jogou
		if bool(game.save.get("tut_done", false)) or int(game.save.get("played", 0)) > 0 \
				or int(game.save.get("truco_wins", 0)) + int(game.save.get("truco_losses", 0)) > 0:
			game.net.push_setup()
		if _store_upd_pending >= 0:
			show_store_update.call_deferred(_store_upd_pending)
	elif sname == "shop":
		if shop_tab == "inv":
			shop_tab = "felt"
		_shop_tab(shop_tab)
	elif sname == "inv":
		_shop_tab("inv")
	elif sname == "stats":
		_stats_refresh()
	elif sname == "settings":
		_settings_refresh()
	refresh_top()



# ---------------------------------------------------------------- apostas: seletor de valor
func stake_row(key: String, opts: Array) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	var arr := []
	for v in opts:
		var b := mk_btn("SEM" if int(v) == 0 else game.stake_txt(int(v)), 74, 44, GRAY, 17)
		b.pressed.connect(_stake_pick.bind(key, int(v)))
		b.set_meta("v", int(v))
		h.add_child(b)
		arr.append(b)
	stake_btns[key] = arr
	return h


func _stake_max(key: String) -> int:
	if key == "bet_ai":
		return game.ai_stake_max(diff_sel)
	if key == "bet_tr":
		return 100
	return 1000


func _stake_pick(key: String, v: int) -> void:
	if key == "bet_on" and in_lobby() and not lobby_leader():
		say("Só o dono do lobby escolhe a aposta.")
		return
	if v > int(game.save.coins):
		say("Você não tem moedas suficientes para apostar %d." % v)
		return
	if v > _stake_max(key):
		say("Contra a IA nessa dificuldade a aposta vai até %d moedas." % _stake_max(key))
		return
	game.save[key] = v
	game.write_save()
	_stake_paint(key)
	if key == "bet_on":
		if in_lobby():
			if lobby_leader():
				game.net.world_send({"t": "lset", "game": game.net_game, "four": game.net_team, "stake": v})
		elif _online_busy():
			_online_start()


func _stake_paint(key: String) -> void:
	if not stake_btns.has(key):
		return
	var sel := int(game.save.get(key, 0))
	if key == "bet_on" and in_lobby():
		sel = int(lobby.get("stake", 0))
	var mx := _stake_max(key)
	if key != "bet_on" or not in_lobby():
		# valor guardado maior do que dá agora (moedas ou dificuldade): mostra o maior possível
		while sel > 0 and (sel > int(game.save.coins) or sel > mx):
			var opts: Array = []
			for b in stake_btns[key]:
				opts.append(int(b.get_meta("v")))
			var i := opts.find(sel)
			sel = int(opts[i - 1]) if i > 0 else 0
		if sel != int(game.save.get(key, 0)):
			game.save[key] = sel
	for b in stake_btns[key]:
		var v := int(b.get_meta("v"))
		var on := v == sel
		var can := v <= int(game.save.coins) and v <= mx
		var col: Color = GOLD if on else (Color(0.09, 0.12, 0.17, 0.95) if can else Color(0.22, 0.08, 0.08, 0.9))
		b.add_theme_stylebox_override("normal", sbox(col, 16, Color.WHITE if on else Color(1, 1, 1, 0.18), 3 if on else 2, 6 if on else 0))
		b.add_theme_color_override("font_color", Color("2a1a00") if on else (Color.WHITE if can else Color(1, 1, 1, 0.4)))
	var hint := "Sem aposta: vitória +60  •  derrota +15" if sel == 0 else "Cada um aposta %d  •  quem ganhar leva %d" % [sel, sel * 2]
	if key == "bet_on" and bet_hint_on != null:
		bet_hint_on.text = hint
	elif key == "bet_ai" and bet_hint_ai != null:
		bet_hint_ai.text = "Sem aposta" if sel == 0 else "Ganhou: +%d  •  Perdeu: -%d" % [sel, sel]
	elif key == "bet_tr" and bet_hint_tr != null:
		bet_hint_tr.text = "Sem aposta" if sel == 0 else "Ganhou: +%d  •  Perdeu: -%d" % [sel, sel]


# ---------------------------------------------------------------- missões diárias
func _build_missoes() -> void:
	var v := mk_screen("missoes", 12)
	add_bg("missoes", "res://assets/menu_bg.jpg", 0.2)
	v.add_child(mk_lbl("MISSÕES DO DIA", 42, Color("f4c542"), 10))
	# linha do relógio + botão das missões do evento (na mesma linha: a tela não cresce)
	var hrow := HBoxContainer.new()
	hrow.add_theme_constant_override("separation", 18)
	hrow.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(hrow)
	mis_head = mk_lbl("", 18, Color(1, 1, 1, 0.8), 3)
	hrow.add_child(mis_head)
	mis_ev_btn = mk_btn("★ MISSÕES DE NATAL", 330, 44, Color("c0303a"), 18)
	mis_ev_btn.pressed.connect(open_evm)
	hrow.add_child(mis_ev_btn)
	# 5 missões por dia: lista com rolagem (cabe em qualquer tela)
	var msc := ScrollContainer.new()
	msc.custom_minimum_size = Vector2(980, 440)
	msc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	msc.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(msc)
	mis_box = VBoxContainer.new()
	mis_box.add_theme_constant_override("separation", 10)
	mis_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msc.add_child(mis_box)
	var back := mk_btn("◀  VOLTAR", 240, 58, GRAY, 26)
	back.pressed.connect(show_screen.bind("main"))
	v.add_child(back)


var _mis_key := ""


func _missoes_refresh() -> void:
	var t := Time.get_time_dict_from_system()
	var left_h := 23 - int(t.hour)
	var left_m := 59 - int(t.minute)
	mis_head.text = "Novas missões em %dh %02dmin  •  Dias seguidos: %d%s" % [left_h, left_m, int(game.save.get("daily_streak", 0)), "  •  1 troca grátis hoje" if game.mission_can_swap() else ""]
	if mis_ev_btn != null:
		mis_ev_btn.visible = game.event_active()
		var er: int = game.evm_ready()
		mis_ev_btn.text = "★ MISSÕES DE NATAL" + ("  (%d!)" % er if er > 0 else "")
	# lista igual à última vez: não remonta (abrir MISSÕES fica na hora)
	var ms: Array = game.missions()
	var key := "sw%s|" % str(game.mission_can_swap())
	for m in ms:
		key += "%s:%d:%s;" % [str(m.get("id", m.txt)), int(m.prog), str(m.claimed)]
	if key == _mis_key and mis_box.get_child_count() > 0:
		return
	_mis_key = key
	for c in mis_box.get_children():
		c.queue_free()
	for m in ms:
		var row := PanelContainer.new()
		var done: bool = int(m.prog) >= int(m.n)
		var claimed: bool = bool(m.claimed)
		row.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.9), 18, GOLD if done and not claimed else Color(1, 1, 1, 0.18), 3 if done and not claimed else 2, 6))
		mis_box.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 18)
		row.add_child(margin(h, 8))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 4)
		col.custom_minimum_size = Vector2(460, 0)
		h.add_child(col)
		var tl := mk_lbl(str(m.txt), 20, Color.WHITE, 3)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(tl)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(460, 12)
		pb.show_percentage = false
		pb.max_value = int(m.n)
		pb.value = int(m.prog)
		pb.add_theme_stylebox_override("background", sbox(Color(0, 0, 0, 0.55), 8))
		pb.add_theme_stylebox_override("fill", sbox(GREEN if done else BLUE, 8))
		col.add_child(pb)
		var pl := mk_lbl("%d / %d" % [int(m.prog), int(m.n)], 14, Color(1, 1, 1, 0.7))
		pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(pl)
		var rw := HBoxContainer.new()
		rw.add_theme_constant_override("separation", 6)
		rw.alignment = BoxContainer.ALIGNMENT_CENTER
		rw.custom_minimum_size = Vector2(130, 0)
		rw.add_child(coin_icon(30))
		rw.add_child(mk_lbl("+%d" % int(m.r), 26, Color("ffe066"), 4))
		h.add_child(rw)
		var b: Button
		if claimed:
			b = mk_btn("FEITO ✓", 180, 50, GRAY, 20)
			b.disabled = true
		elif done:
			b = mk_btn("COLETAR", 180, 50, GREEN, 22)
			var mid := str(m.id)
			b.pressed.connect(func():
				game.mission_claim(mid)
				_missoes_refresh())
		else:
			b = mk_btn("EM ANDAMENTO", 180, 50, Color(0.12, 0.16, 0.22), 16)
			b.disabled = true
		# trocar 1 missão por dia, de graça
		var sw := Control.new()
		sw.custom_minimum_size = Vector2(100, 50)
		if not claimed and not done and game.mission_can_swap():
			var sb := mk_btn("TROCAR", 100, 50, Color("6b4fb8"), 15)
			var sid := str(m.id)
			sb.pressed.connect(func():
				confirm("TROCAR MISSÃO?", "Você troca esta missão por outra. Dá para trocar 1 por dia, de graça.", "TROCAR", func():
					if game.mission_swap(sid):
						say("Missão trocada!")
					_missoes_refresh(), "CANCELAR", func(): pass))
			sw = sb
		h.add_child(sw)
		h.add_child(b)


func missions_badge() -> void:
	if mis_btn != null:
		var k: int = game.missions_ready() + game.evm_ready()
		_set_badge(mis_btn, str(k) if k > 0 else "")


# ---------------------------------------------------------------- prêmio por dias seguidos
func show_daily(streak: int, coins: int, gems: int) -> void:
	show_reward("DIA %d SEGUIDO JOGANDO!" % streak, ("+%d MOEDAS" % coins) + ("  +%d GRANA" % gems if gems > 0 else ""), {"coins": coins})
	if modal_layer == null:
		return
	# fileira dos 7 dias embaixo do prêmio
	var strip := Control.new()
	strip.custom_minimum_size = Vector2(7 * 74, 92)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		for i in 7:
			var r := Rect2(i * 74 + 3, 4, 66, 84)
			var got := i < streak
			var today := i == streak - 1
			strip.draw_style_box(sbox(GOLD if today else (Color("1fa85a") if got else Color(0.1, 0.13, 0.19)), 12, Color.WHITE if today else Color(1, 1, 1, 0.2), 3 if today else 1), r)
			var tc := Color("2a1a00") if today else Color.WHITE
			strip.draw_string(f, Vector2(r.position.x, r.position.y + 24), "DIA %d" % (i + 1), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 15, tc)
			strip.draw_string(f, Vector2(r.position.x, r.position.y + 54), str(game.STREAK_REWARDS[i]), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 22, tc)
			strip.draw_string(f, Vector2(r.position.x, r.position.y + 74), "+5 GRANA" if i == 6 else ("✓" if got else ""), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, tc))
	var pc: PanelContainer = modal_layer.find_children("*", "PanelContainer", true, false)[0]
	var vb: VBoxContainer = pc.get_child(0).get_child(0)
	vb.add_child(strip)
	vb.move_child(strip, vb.get_child_count() - 2)
	strip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER



# ---------------------------------------------------------------- perfil do jogador
func _build_perfil() -> void:
	var v := mk_screen("perfil", 10)
	add_bg("perfil", "res://assets/menu_bg.jpg", 0.2)
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 10)
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(tabs)
	for k in [["perfil", "MEU PERFIL"], ["conq", "CONQUISTAS"], ["visual", "AVATAR E TÍTULO"]]:
		var b := mk_btn(k[1], 250, 54, GRAY, 20)
		b.pressed.connect(func():
			pf_tab = k[0]
			_perfil_refresh())
		b.set_meta("tab", k[0])
		tabs.add_child(b)
	tabs.name = "Tabs"
	pf_box = VBoxContainer.new()
	pf_box.add_theme_constant_override("separation", 10)
	pf_box.custom_minimum_size = Vector2(1100, 470)
	v.add_child(pf_box)
	var back := mk_btn("◀  VOLTAR", 220, 54, GRAY, 24)
	back.pressed.connect(show_screen.bind("main"))
	v.add_child(back)


func _perfil_refresh() -> void:
	for c in pf_box.get_children():
		c.queue_free()
	var tabs: HBoxContainer = screens["perfil"].find_child("Tabs", true, false)
	for b in tabs.get_children():
		var on: bool = str(b.get_meta("tab")) == pf_tab
		b.add_theme_stylebox_override("normal", sbox(BLUE if on else Color(0.09, 0.12, 0.17, 0.95), 20, Color.WHITE if on else Color(1, 1, 1, 0.18), 3 if on else 2, 6))
	if pf_tab == "conq":
		_perfil_conq()
	elif pf_tab == "visual":
		_perfil_visual()
	else:
		_perfil_main()


func _div_badge(c: Control, ctr: Vector2, r: float, dv: int) -> void:
	var col: Color = game.DIVS[dv].col
	var pts := PackedVector2Array()
	for k in 6:
		pts.append(ctr + Vector2.from_angle(-PI / 2.0 + float(k) * TAU / 6.0) * r)
	c.draw_colored_polygon(pts, col.darkened(0.45))
	var pts2 := PackedVector2Array()
	for k in 6:
		pts2.append(ctr + Vector2.from_angle(-PI / 2.0 + float(k) * TAU / 6.0) * r * 0.78)
	c.draw_colored_polygon(pts2, col)
	c.draw_colored_polygon(_star(ctr, r * 0.42, r * 0.18), Color(1, 1, 1, 0.9))
	for k in dv:
		c.draw_circle(ctr + Vector2((k - (dv - 1) / 2.0) * r * 0.32, r * 0.62), r * 0.08, Color.WHITE)


func _perfil_main() -> void:
	var d: Dictionary = game.profile_data()
	var lg: Dictionary = game.league()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	pf_box.add_child(row)
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.9), 26, Color(1, 1, 1, 0.2), 2, 12))
	row.add_child(card)
	var cv := Control.new()
	cv.custom_minimum_size = Vector2(400, 440)
	card.add_child(cv)
	cv.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		AV.draw(cv, Vector2(200, 100), 80, str(d.av), str(d.fr), anim_t)
		cv.draw_string(f, Vector2(0, 222), game.my_name(), HORIZONTAL_ALIGNMENT_CENTER, 400, 34, Color.WHITE)
		var ti: Dictionary = AV.find(AV.TITLES, str(d.ti))
		cv.draw_string(f, Vector2(0, 254), str(ti.name), HORIZONTAL_ALIGNMENT_CENTER, 400, 20, Color("f4c542"))
		cv.draw_string(f, Vector2(0, 284), "Nível %d   •   código %s" % [int(d.lvl), game.my_code()], HORIZONTAL_ALIGNMENT_CENTER, 400, 17, Color(1, 1, 1, 0.65))
		var dv := int(d.div)
		_div_badge(cv, Vector2(110, 360), 42, dv)
		cv.draw_string(f, Vector2(165, 350), "RANKING DA TEMPORADA", HORIZONTAL_ALIGNMENT_LEFT, 230, 15, Color(1, 1, 1, 0.6))
		cv.draw_string(f, Vector2(165, 378), str(game.DIVS[dv].name), HORIZONTAL_ALIGNMENT_LEFT, 230, 26, game.DIVS[dv].col)
		cv.draw_string(f, Vector2(165, 404), "%d pontos" % int(lg.pts), HORIZONTAL_ALIGNMENT_LEFT, 230, 18, Color.WHITE))
	var tick := create_tween().set_loops()
	tick.tween_callback(cv.queue_redraw).set_delay(0.05)
	cv.tree_exiting.connect(tick.kill)
	var sp := PanelContainer.new()
	sp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.9), 26, Color(1, 1, 1, 0.2), 2, 12))
	row.add_child(sp)
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 10)
	sp.add_child(margin(g, 18))
	var s: Dictionary = game.save
	var played: int = int(s.played) + int(s.get("truco_wins", 0)) + int(s.get("truco_losses", 0))
	var wins: int = int(s.wins) + int(s.get("truco_wins", 0))
	var rate: int = int(round(100.0 * wins / maxf(1.0, float(played))))
	var cd: Dictionary = game.cue_by_id(str(s.cue)) if game.has_method("cue_by_id") else {}
	var items := [
		["Partidas jogadas", str(played)], ["Vitórias", str(wins)], ["Aproveitamento", "%d%%" % rate],
		["Vitórias na sinuca", str(s.wins)], ["Vitórias no truco", str(int(s.get("truco_wins", 0)))],
		["Sequência atual", str(game.stat("streak"))], ["Maior sequência", str(game.stat("best_streak"))],
		["Bolas encaçapadas", str(game.stat("pockets"))], ["Apostas ganhas", str(game.stat("bets_won"))],
		["Conquistas", "%d / %d" % [(s.get("achs", []) as Array).size(), game.ACHS.size()]],
		["Taco favorito", str(cd.get("name", s.cue))], ["Dias seguidos", str(int(s.get("daily_streak", 0)))],
	]
	for it in items:
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", sbox(Color(1, 1, 1, 0.05), 14))
		var hv := VBoxContainer.new()
		hv.add_theme_constant_override("separation", 0)
		hv.custom_minimum_size = Vector2(270, 0)
		box.add_child(margin(hv, 8))
		var l1 := mk_lbl(str(it[0]), 15, Color(1, 1, 1, 0.6))
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hv.add_child(l1)
		var l2 := mk_lbl(str(it[1]), 24, Color.WHITE, 2)
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		hv.add_child(l2)
		g.add_child(box)


func _perfil_conq() -> void:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1100, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pf_box.add_child(sc)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	sc.add_child(g)
	page_scroll = sc
	var got: Array = game.save.get("achs", [])
	for a in game.ACHS:
		var done := got.has(str(a.id))
		var val: int = mini(game.ach_val(str(a.k)), int(a.n))
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.92), 18, GOLD if done else Color(1, 1, 1, 0.14), 3 if done else 2, 6))
		g.add_child(box)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		h.custom_minimum_size = Vector2(345, 0)
		box.add_child(margin(h, 10))
		var md := Control.new()
		md.custom_minimum_size = Vector2(60, 60)
		md.draw.connect(func():
			var col := Color("ffd34a") if done else Color(0.3, 0.33, 0.4)
			md.draw_colored_polygon(PackedVector2Array([Vector2(18, 0), Vector2(26, 0), Vector2(30, 18), Vector2(22, 22)]), Color("c0303a") if done else Color(0.25, 0.25, 0.3))
			md.draw_colored_polygon(PackedVector2Array([Vector2(42, 0), Vector2(34, 0), Vector2(30, 18), Vector2(38, 22)]), Color("2f7fd6") if done else Color(0.25, 0.25, 0.3))
			md.draw_circle(Vector2(30, 38), 21, col.darkened(0.35))
			md.draw_circle(Vector2(30, 38), 17, col)
			md.draw_colored_polygon(_star(Vector2(30, 38), 11, 5), Color(1, 1, 1, 0.85) if done else Color(1, 1, 1, 0.25)))
		h.add_child(md)
		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", 0)
		tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(tv)
		var n1 := mk_lbl(str(a.name), 19, Color.WHITE if done else Color(1, 1, 1, 0.75), 2)
		n1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tv.add_child(n1)
		var n2 := mk_lbl(str(a.desc), 14, Color(1, 1, 1, 0.6))
		n2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tv.add_child(n2)
		var n3 := mk_lbl(("✓ FEITA  •  +%d moedas" % int(a.r)) if done else ("%d / %d  •  prêmio %d" % [val, int(a.n), int(a.r)]), 14, Color("3ddc84") if done else Color("ffe066"))
		n3.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		tv.add_child(n3)


func _perfil_visual() -> void:
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(1100, 470)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pf_box.add_child(sc)
	page_scroll = sc
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	vb.add_child(_section("AVATAR"))
	var ga := HFlowContainer.new()
	ga.add_theme_constant_override("h_separation", 10)
	ga.add_theme_constant_override("v_separation", 10)
	ga.custom_minimum_size = Vector2(1080, 0)
	vb.add_child(ga)
	for it in AV.AVATARS:
		ga.add_child(_pick_tile(it, "av"))
	vb.add_child(_section("MOLDURA"))
	var gf := HFlowContainer.new()
	gf.add_theme_constant_override("h_separation", 10)
	gf.add_theme_constant_override("v_separation", 10)
	gf.custom_minimum_size = Vector2(1080, 0)
	vb.add_child(gf)
	for it in AV.FRAMES:
		gf.add_child(_pick_tile(it, "frame"))
	vb.add_child(_section("TÍTULO (aparece embaixo do seu nome)"))
	var gt := HFlowContainer.new()
	gt.add_theme_constant_override("h_separation", 10)
	gt.add_theme_constant_override("v_separation", 10)
	gt.custom_minimum_size = Vector2(1080, 0)
	vb.add_child(gt)
	for it in AV.TITLES:
		var ok: bool = game.unlocked(str(it.need))
		var on: bool = str(game.save.get("title", "novato")) == str(it.id)
		var b := mk_btn(str(it.name) if ok else "🔒 " + str(it.name), 250, 50, GOLD if on else (BLUE if ok else Color(0.15, 0.17, 0.22)), 17)
		if not ok:
			b.text = str(it.name)
			b.modulate = Color(1, 1, 1, 0.5)
		var iid := str(it.id)
		var need := str(it.need)
		b.pressed.connect(func():
			if not game.unlocked(need):
				say("Bloqueado: " + game.need_txt(need))
				return
			game.save["title"] = iid
			game.write_save()
			game.net.send_profile()
			_perfil_refresh())
		gt.add_child(b)


func _pick_tile(it: Dictionary, key: String) -> Control:
	var ok: bool = game.unlocked(str(it.need))
	var on: bool = str(game.save.get(key, "b8" if key == "av" else "simples")) == str(it.id)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(124, 140)
	b.add_theme_stylebox_override("normal", sbox(Color(0.03, 0.06, 0.1, 0.95), 18, GOLD if on else Color(1, 1, 1, 0.15), 4 if on else 2, 4))
	b.add_theme_stylebox_override("hover", sbox(Color(0.05, 0.09, 0.15, 0.95), 18, Color.WHITE, 3, 4))
	b.add_theme_stylebox_override("pressed", sbox(Color(0.02, 0.04, 0.07, 0.95), 18, GOLD, 3, 2))
	var dc := Control.new()
	dc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var iid := str(it.id)
	dc.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		if key == "av":
			AV.draw(dc, Vector2(62, 56), 42, iid, str(game.save.get("frame", "simples")), anim_t)
		else:
			AV.draw(dc, Vector2(62, 56), 42, str(game.save.get("av", "b8")), iid, anim_t)
		if not ok:
			dc.draw_circle(Vector2(62, 56), 42, Color(0, 0, 0, 0.6))
			dc.draw_style_box(sbox(Color(0.85, 0.85, 0.9), 4), Rect2(52, 52, 20, 16))
			dc.draw_arc(Vector2(62, 52), 7, PI, TAU, 12, Color(0.85, 0.85, 0.9), 3.0)
		dc.draw_string(f, Vector2(0, 118), str(it.name), HORIZONTAL_ALIGNMENT_CENTER, 124, 14, Color.WHITE if ok else Color(1, 1, 1, 0.5))
		if not ok:
			dc.draw_string(f, Vector2(0, 134), game.need_txt(str(it.need)).left(22), HORIZONTAL_ALIGNMENT_CENTER, 124, 10, Color("ffb3a0")))
	b.add_child(dc)
	var need := str(it.need)
	b.pressed.connect(func():
		if not game.unlocked(need):
			say("Bloqueado: " + game.need_txt(need))
			return
		game.save[key] = iid
		game.write_save()
		game.net.send_profile()
		refresh_top()
		_perfil_refresh())
	return b


# perfil de um amigo (chega do servidor)
var prof_hint := {}


# abre o perfil de qualquer jogador (lobby, ranking...) pelo código
func open_player(code: String, nm: String) -> void:
	prof_hint[code.to_upper()] = nm
	game.net.connect_server()
	game.net.world_send({"t": "prof", "code": code})
	say("Abrindo perfil...")


# botão de amizade do perfil (some se já forem amigos)
func _prof_friend_btn(code: String, nm: String) -> Button:
	if code == "" or code == game.my_code().to_upper() or _has("friends", code):
		return null
	var b: Button
	if _has("f_in", code):
		b = mk_btn("ACEITAR AMIZADE", 260, 58, GREEN, 20)
	elif _has("f_out", code):
		b = mk_btn("PEDIDO ENVIADO", 260, 58, GRAY, 20)
		b.disabled = true
		return b
	else:
		b = mk_btn("+ PEDIR AMIZADE", 260, 58, GREEN, 20)
	b.pressed.connect(func():
		_friend_request(code, nm)
		close_modal())
	return b


func profile_remote(m: Dictionary) -> void:
	var d = m.get("data", null)
	var pcode := str(m.get("code", "")).to_upper()
	var pnm := str(m.get("name", "?"))
	if (pnm == "?" or pnm == "") and prof_hint.has(pcode):
		pnm = str(prof_hint[pcode])
		m["name"] = pnm
	if not (d is Dictionary):
		var fb0 := _prof_friend_btn(pcode, pnm)
		if fb0 != null and not fb0.disabled:
			confirm(pnm, "Esse jogador ainda não tem perfil (precisa atualizar o jogo).\nQuer pedir amizade?", "PEDIR AMIZADE", func(): _friend_request(pcode, pnm), "FECHAR", func(): pass)
		else:
			say("%s ainda não tem perfil (precisa atualizar o jogo)." % pnm)
		return
	close_modal()
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.7)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.03, 0.05, 0.1, 0.97), 28, Color("5aa9ff"), 3, 24))
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	p.add_child(margin(vb, 22))
	var cv := Control.new()
	cv.custom_minimum_size = Vector2(520, 300)
	vb.add_child(cv)
	var nm := str(m.get("name", "?"))
	var online := bool(m.get("online", false))
	cv.draw.connect(func():
		var f: Font = ThemeDB.fallback_font
		AV.draw(cv, Vector2(260, 78), 68, str(d.get("av", "b8")), str(d.get("fr", "simples")), anim_t)
		cv.draw_circle(Vector2(312, 130), 11, Color(0.03, 0.05, 0.08))
		cv.draw_circle(Vector2(312, 130), 8, Color("3ddc84") if online else Color(0.5, 0.5, 0.55))
		cv.draw_string(f, Vector2(0, 184), nm, HORIZONTAL_ALIGNMENT_CENTER, 520, 32, Color.WHITE)
		var ti: Dictionary = AV.find(AV.TITLES, str(d.get("ti", "novato")))
		cv.draw_string(f, Vector2(0, 212), str(ti.name) + "   •   Nível %d" % int(d.get("lvl", 1)), HORIZONTAL_ALIGNMENT_CENTER, 520, 18, Color("f4c542"))
		var dv := clampi(int(d.get("div", 0)), 0, game.DIVS.size() - 1)
		_div_badge(cv, Vector2(70, 268), 26, dv)
		cv.draw_string(f, Vector2(104, 264), "%s  •  %d pts" % [game.DIVS[dv].name, int(d.get("pts", 0))], HORIZONTAL_ALIGNMENT_LEFT, 200, 16, game.DIVS[dv].col)
		cv.draw_string(f, Vector2(104, 286), "ranking • temporada %d" % int(game.SEASON.n), HORIZONTAL_ALIGNMENT_LEFT, 200, 12, Color(1, 1, 1, 0.5))
		var pl := maxi(1, int(d.get("played", 0)))
		cv.draw_string(f, Vector2(300, 254), "Vitórias: %d (%d%%)" % [int(d.get("wins", 0)), int(round(100.0 * int(d.get("wins", 0)) / pl))], HORIZONTAL_ALIGNMENT_LEFT, 220, 16, Color.WHITE)
		cv.draw_string(f, Vector2(300, 276), "Maior sequência: %d" % int(d.get("best", 0)), HORIZONTAL_ALIGNMENT_LEFT, 220, 16, Color.WHITE)
		cv.draw_string(f, Vector2(300, 298), "Conquistas: %d / %d" % [int(d.get("achs", 0)), game.ACHS.size()], HORIZONTAL_ALIGNMENT_LEFT, 220, 16, Color.WHITE))
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 14)
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(brow)
	var fb := _prof_friend_btn(pcode, nm)
	if fb != null:
		brow.add_child(fb)
	if online and _has("friends", pcode):
		var tb := mk_btn("⇄ NEGOCIAR", 220, 58, Color("d68a10"), 22)
		tb.pressed.connect(func():
			close_modal()
			game.trade.start_with(pcode, nm))
		brow.add_child(tb)
	var ok := mk_btn("FECHAR", 220, 58, GRAY, 22)
	ok.pressed.connect(close_modal)
	brow.add_child(ok)
	if pcode != "" and pcode != game.my_code() and game.safety != null:
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 14)
		srow.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_child(srow)
		var isb: bool = game.safety.is_blocked(pcode)
		var bb := mk_btn("DESBLOQUEAR" if isb else "⊘ BLOQUEAR", 220, 50, Color("3b4556") if isb else Color("5a3a3a"), 18)
		bb.pressed.connect(func():
			close_modal()
			game.safety.toggle_block(pcode, nm))
		srow.add_child(bb)
		var rb := mk_btn("⚑ DENUNCIAR", 220, 50, Color("7a2a2a"), 18)
		rb.pressed.connect(func():
			close_modal()
			game.safety.open_report(pcode, nm))
		srow.add_child(rb)


# conquista nova: aviso que desce do topo
func ach_toast(nm: String, coins: int) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.05, 0.07, 0.12, 0.97), 22, GOLD, 3, 16))
	root.add_child(p)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	p.add_child(margin(h, 12))
	var md := Control.new()
	md.custom_minimum_size = Vector2(50, 50)
	md.draw.connect(func():
		md.draw_circle(Vector2(25, 25), 22, Color("8a5a10"))
		md.draw_circle(Vector2(25, 25), 18, Color("ffd34a"))
		md.draw_colored_polygon(_star(Vector2(25, 25), 12, 5), Color.WHITE))
	h.add_child(md)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	h.add_child(tv)
	var l1 := mk_lbl("CONQUISTA DESBLOQUEADA!", 15, Color("f4c542"), 2)
	l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tv.add_child(l1)
	var l2 := mk_lbl("%s   +%d moedas" % [nm, coins], 22, Color.WHITE, 3)
	l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	tv.add_child(l2)
	await get_tree().process_frame
	if not is_instance_valid(p):
		return
	var k := get_tree().get_nodes_in_group("ach_toast").size()
	p.add_to_group("ach_toast")
	p.position = Vector2((root.size.x - p.size.x) / 2.0, -120)
	game.play("win", 0.5)
	var tw := p.create_tween()
	tw.tween_interval(0.6 * k)
	tw.tween_property(p, "position:y", 100.0 + 0.0 * k, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(3.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)
	refresh_top()


# ---------------------------------------------------------------- ranking (liga semanal)
func _build_ranking() -> void:
	var v := mk_screen("ranking", 10)
	add_bg("ranking", "res://assets/menu_bg.jpg", 0.2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(row)
	var lp := PanelContainer.new()
	lp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.9), 26, Color(1, 1, 1, 0.2), 2, 12))
	row.add_child(lp)
	rk_head = Control.new()
	rk_head.custom_minimum_size = Vector2(380, 500)
	lp.add_child(rk_head)
	rk_head.draw.connect(_rank_head_draw)
	rk_cue = Control.new()
	rk_cue.position = Vector2(30, 344)
	rk_cue.size = Vector2(320, 86)
	rk_cue.clip_contents = true
	rk_cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rk_head.add_child(rk_cue)
	var rp := PanelContainer.new()
	rp.add_theme_stylebox_override("panel", sbox(Color(0.02, 0.05, 0.08, 0.9), 26, Color("5aa9ff"), 3, 12))
	row.add_child(rp)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rp.add_child(margin(rv, 12))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	tabs.name = "RkTabs"
	rv.add_child(tabs)
	for k in [["todos", "TOP 50"], ["amigos", "AMIGOS"]]:
		var b := mk_btn(k[1], 200, 48, GRAY, 19)
		b.set_meta("tab", k[0])
		b.pressed.connect(func():
			rk_tab = k[0]
			_rank_render())
		tabs.add_child(b)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(640, 430)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.name = "RkScroll"
	rv.add_child(sc)
	rk_box = VBoxContainer.new()
	rk_box.add_theme_constant_override("separation", 6)
	rk_box.custom_minimum_size = Vector2(620, 0)
	sc.add_child(rk_box)
	rv.add_child(mk_lbl("Toque num jogador para ver o perfil e pedir amizade", 15, Color(1, 1, 1, 0.5), 2))
	var back := mk_btn("◀  VOLTAR", 220, 54, GRAY, 24)
	back.pressed.connect(show_screen.bind("main"))
	v.add_child(back)


func _rank_head_draw() -> void:
	var c := rk_head
	var f: Font = ThemeDB.fallback_font
	var lg: Dictionary = game.league()
	var pts := int(lg.pts)
	var dv: int = game.div_of(pts)
	c.draw_string(f, Vector2(0, 36), "RANKING • %s" % str(game.SEASON.name), HORIZONTAL_ALIGNMENT_CENTER, 380, 24, Color("f4c542"))
	c.draw_string(f, Vector2(0, 60), "termina em %d dias" % game.season_days_left(), HORIZONTAL_ALIGNMENT_CENTER, 380, 15, Color(1, 1, 1, 0.6))
	var col: Color = game.DIVS[dv].col
	for k in 4:
		c.draw_circle(Vector2(190, 122), 74.0 - k * 10.0, Color(col.r, col.g, col.b, 0.05))
	_div_badge(c, Vector2(190, 122), 52, dv)
	c.draw_string(f, Vector2(0, 210), str(game.DIVS[dv].name), HORIZONTAL_ALIGNMENT_CENTER, 380, 30, col)
	c.draw_string(f, Vector2(0, 238), "%d pontos  •  %d partidas" % [pts, int(lg.games)], HORIZONTAL_ALIGNMENT_CENTER, 380, 18, Color.WHITE)
	var me := int(rk_data.get("me", 0))
	c.draw_string(f, Vector2(0, 262), ("%dº lugar de %d" % [me, int(rk_data.get("total", 0))]) if me > 0 else "Jogue online (Procurar adversários) para subir", HORIZONTAL_ALIGNMENT_CENTER, 380, 15, Color(1, 1, 1, 0.75))
	if dv < game.DIVS.size() - 1:
		var nx: int = int(game.DIVS[dv + 1].min)
		var lo: int = int(game.DIVS[dv].min)
		var fr := clampf(float(pts - lo) / float(nx - lo), 0.0, 1.0)
		c.draw_style_box(sbox(Color(0, 0, 0, 0.5), 7), Rect2(40, 274, 300, 14))
		c.draw_style_box(sbox(game.DIVS[dv + 1].col, 7), Rect2(40, 274, maxf(14.0, 300.0 * fr), 14))
		c.draw_string(f, Vector2(0, 306), "faltam %d para %s" % [nx - pts, game.DIVS[dv + 1].name], HORIZONTAL_ALIGNMENT_CENTER, 380, 14, Color(1, 1, 1, 0.65))
	# prêmio do elo atual (taco da temporada) — aparece na prévia ao lado
	c.draw_string(f, Vector2(0, 334), "SE A TEMPORADA ACABASSE AGORA:", HORIZONTAL_ALIGNMENT_CENTER, 380, 13, Color("f4c542"))
	var lst: Array = game.SEASON_PRIZE.get(int(game.SEASON.n), [])
	var nm := str(game.item_def(str(lst[dv])).get("name", "")) if dv < lst.size() else ""
	c.draw_string(f, Vector2(0, 446), "Taco %s  +  %d moedas" % [nm, int(game.DIVS[dv].prize)], HORIZONTAL_ALIGNMENT_CENTER, 380, 15, Color.WHITE)
	# os 8 elos em duas linhas
	for i in game.DIVS.size():
		var dd: Dictionary = game.DIVS[i]
		var cx: float = 47.5 + (i % 4) * 95.0
		var cy: float = 470.0 + (i / 4) * 20.0
		var nm2: String = str(dd.name).replace("GRÃO-MESTRE", "GRÃO-M.")
		c.draw_string(f, Vector2(cx - 47, cy), nm2, HORIZONTAL_ALIGNMENT_CENTER, 95, 12, dd.col if i == dv else Color(dd.col.r, dd.col.g, dd.col.b, 0.55))


func _ranking_refresh() -> void:
	page_scroll = screens["ranking"].find_child("RkScroll", true, false)
	rk_head.queue_redraw()
	for ch in rk_cue.get_children():
		ch.queue_free()
	var lst: Array = game.SEASON_PRIZE.get(int(game.SEASON.n), [])
	var dv: int = game.div_of(int(game.league().pts))
	if dv < lst.size():
		_cue_preview(rk_cue, game.item_def(str(lst[dv])), Vector2(20, 60), 280.0, -10.0, 22.0, 0.9, fx_nodes)
	if not game.net.server_ok:
		game.net.connect_server()
		rk_data = {}
		_rank_render()
		_rank_msg("Conectando ao servidor... (se estiver dormindo, pode levar até 1 minuto)")
		get_tree().create_timer(3.0).timeout.connect(func():
			if cur == "ranking" and game.net.server_ok:
				game.net.ask_rank())
		return
	_rank_msg("Carregando ranking...")
	game.net.ask_rank()


func _rank_msg(t: String) -> void:
	for c in rk_box.get_children():
		c.queue_free()
	var l := mk_lbl(t, 18, Color(1, 1, 1, 0.7), 2)
	l.custom_minimum_size = Vector2(600, 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rk_box.add_child(l)


func rank_update(m: Dictionary) -> void:
	rk_data = m
	if cur == "ranking":
		rk_head.queue_redraw()
		_rank_render()


func _rank_render() -> void:
	var tabs: HBoxContainer = screens["ranking"].find_child("RkTabs", true, false)
	for b in tabs.get_children():
		var on: bool = str(b.get_meta("tab")) == rk_tab
		b.add_theme_stylebox_override("normal", sbox(BLUE if on else Color(0.09, 0.12, 0.17, 0.95), 18, Color.WHITE if on else Color(1, 1, 1, 0.18), 3 if on else 2, 4))
	if rk_data.is_empty():
		return
	for c in rk_box.get_children():
		c.queue_free()
	var list: Array = rk_data.get("top", []) if rk_tab == "todos" else rk_data.get("friends", [])
	if list.is_empty():
		_rank_msg("Ninguém pontuou ainda nesta temporada. Jogue online e seja o primeiro!" if rk_tab == "todos" else "Nenhum amigo pontuou ainda nesta temporada.")
		return
	for e in list:
		var mine: bool = str(e.code) == game.my_code().to_upper()
		var pos := int(e.pos)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", sbox(Color(0.12, 0.2, 0.32, 0.95) if mine else Color(0.04, 0.07, 0.11, 0.92), 14, GOLD if mine else Color(1, 1, 1, 0.08), 2, 2))
		rk_box.add_child(row)
		var dc := Control.new()
		dc.custom_minimum_size = Vector2(610, 54)
		row.add_child(dc)
		var dv: int = game.div_of(int(e.pts))
		var nm := str(e.name)
		var av := str(e.get("av", "b8"))
		var fr := str(e.get("fr", "simples"))
		dc.draw.connect(func():
			var f: Font = ThemeDB.fallback_font
			var pc := [Color("ffd34a"), Color("d6dde5"), Color("d08a4a")]
			if pos <= 3:
				dc.draw_circle(Vector2(34, 27), 19, pc[pos - 1])
				dc.draw_string(f, Vector2(15, 35), str(pos), HORIZONTAL_ALIGNMENT_CENTER, 38, 20, Color("2a1a00"))
			else:
				dc.draw_string(f, Vector2(4, 35), "%dº" % pos, HORIZONTAL_ALIGNMENT_CENTER, 60, 19, Color(1, 1, 1, 0.8))
			AV.draw(dc, Vector2(92, 27), 22, av, fr)
			dc.draw_string(f, Vector2(126, 35), nm + ("  (você)" if mine else ""), HORIZONTAL_ALIGNMENT_LEFT, 280, 21, Color.WHITE)
			_div_badge(dc, Vector2(452, 27), 17, dv)
			dc.draw_string(f, Vector2(476, 33), str(game.DIVS[dv].name).left(4), HORIZONTAL_ALIGNMENT_LEFT, 60, 13, game.DIVS[dv].col)
			dc.draw_string(f, Vector2(500, 35), str(int(e.pts)), HORIZONTAL_ALIGNMENT_RIGHT, 100, 22, Color("ffe066")))
		# tocar no jogador abre o perfil (estatísticas + pedir amizade); arrastar continua rolando a lista
		var pcode := str(e.code)
		row.mouse_filter = Control.MOUSE_FILTER_PASS
		dc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		row.gui_input.connect(func(ev: InputEvent):
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				var mb := ev as InputEventMouseButton
				if mb.pressed:
					row.set_meta("tp", mb.global_position)
				elif row.has_meta("tp"):
					var d: float = (mb.global_position - (row.get_meta("tp") as Vector2)).length()
					row.remove_meta("tp")
					if d < 16.0:
						game.play("click", 0.6)
						if mine:
							show_screen("perfil")
						else:
							open_player(pcode, nm))



# prévia animada do efeito de vitória na loja
# leve: desenha em lote, anima a 20 quadros/s, limita as partículas e PARA quando o cartão
# não está aparecendo (outra aba, rolado para fora da tela ou loja fechada)
func _wfx_preview(pv: Control, kind: String) -> void:
	var VF = load("res://victory_fx.gd")
	var B = load("res://batch.gd")
	var SPR = load("res://wfx_sprites.gd")
	var st := {"ps": [], "t": 0.0, "L": null, "K": null}
	var rng := RandomNumberGenerator.new()
	var dc := Control.new()
	dc.set_anchors_preset(Control.PRESET_FULL_RECT)
	dc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dc.clip_contents = true
	# fundo e texto ficam em nós separados para as figuras (placa de vídeo) ficarem entre eles
	var bgc := Control.new()
	bgc.set_anchors_preset(Control.PRESET_FULL_RECT)
	bgc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bgc.draw.connect(func():
		bgc.draw_style_box(sbox(Color(0.02, 0.04, 0.08), 14), Rect2(Vector2.ZERO, Vector2(184, 150))))
	dc.draw.connect(func():
		var bb = B.new(dc)
		if st.L != null:
			VF.draw_layers(bb, Vector2(184, 150), st.t, kind, st.K)
			VF.draw_extra(bb, Vector2(184, 150), st.ps, st.t, kind)
			st.K.end()
			st.L.end()
		else:
			VF.draw_fx(bb, Vector2(184, 150), st.ps, st.t, kind)
		bb.flush())
	var txc := Control.new()
	txc.set_anchors_preset(Control.PRESET_FULL_RECT)
	txc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txc.draw.connect(func():
		txc.draw_string(ThemeDB.fallback_font, Vector2(0, 84), "VITÓRIA!", HORIZONTAL_ALIGNMENT_CENTER, 184, 26, Color("f4c542")))
	pv.add_child(bgc)
	pv.add_child(dc)
	pv.add_child(txc)
	var tw := dc.create_tween().set_loops()
	tw.tween_callback(func():
		# anima na loja e também dentro de uma janela aberta (prêmio de pacote, por exemplo)
		var in_modal: bool = modal_layer != null and is_instance_valid(modal_layer) and modal_layer.is_ancestor_of(dc)
		if not dc.is_visible_in_tree() or (cur != "shop" and not in_modal):
			return
		var vr := dc.get_viewport_rect()
		if not vr.intersects(dc.get_global_rect()):
			return
		st.t = float(st.t) + 0.05
		VF.t_global = float(st.t)
		if (st.ps as Array).size() < 60:
			VF.spawn(st.ps, Vector2(184, 150), kind, 0.05 * 0.6, rng)
		VF.step(st.ps, 0.05, kind)
		if st.L == null and SPR.atlas != null:
			st.L = SPR.layer(dc, false)
			st.K = SPR.layer(dc, true)
		if st.L != null:
			st.K.begin()
			st.L.begin()
			VF.fill(st.L, Vector2(184, 150), st.ps, st.t, kind)
		dc.queue_redraw()).set_delay(0.05)


func _packs_render() -> void:
	for pk in game.PACKS:
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(300, 404)
		var col: Color = pk.col
		card.add_theme_stylebox_override("panel", sbox(NAVY, 22, col, 3, 10))
		shop_row.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 10)
		card.add_child(margin(vb, 16))
		var pv := Control.new()
		pv.custom_minimum_size = Vector2(268, 190)
		pv.draw.connect(func(): _draw_pack(pv, Vector2(134, 100), 1.0, col, 0.0))
		vb.add_child(pv)
		vb.add_child(mk_lbl(str(pk.name), 28, Color.WHITE, 4))
		var tg := mk_lbl(str(pk.tag), 17, Color(1, 1, 1, 0.7))
		tg.custom_minimum_size = Vector2(268, 0)
		tg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(tg)
		var pid := str(pk.id)
		var b: Button
		if int(pk.grana) > 0:
			b = mk_btn("ABRIR  ◆ %d" % int(pk.grana), 268, 60, PURPLE if int(game.save.grana) >= int(pk.grana) else GRAY, 24)
		else:
			b = mk_btn("ABRIR  %d" % int(pk.price), 268, 60, GOLD if int(game.save.coins) >= int(pk.price) else RED, 24)
		b.pressed.connect(_pack_buy.bind(pid))
		vb.add_child(b)


func _draw_pack(c: Control, ctr: Vector2, sc: float, col: Color, shake: float) -> void:
	c.draw_set_transform(ctr, sin(shake * 40.0) * 0.08 * minf(shake, 1.0), Vector2(sc, sc))
	var r := Rect2(-70, -50, 140, 110)
	c.draw_style_box(sbox(Color(0, 0, 0, 0.35), 14), Rect2(r.position + Vector2(5, 8), r.size))
	c.draw_style_box(sbox(col.darkened(0.25), 14, col.lightened(0.3), 3), r)
	c.draw_style_box(sbox(col, 10, col.lightened(0.4), 3), Rect2(-78, -70, 156, 34))
	c.draw_rect(Rect2(-12, -70, 24, 130), Color("c0303a"))
	c.draw_rect(Rect2(-78, -58, 156, 12), Color("c0303a"))
	c.draw_circle(Vector2(-16, -76), 14, Color("e0404a"))
	c.draw_circle(Vector2(16, -76), 14, Color("e0404a"))
	c.draw_string(ThemeDB.fallback_font, Vector2(-70, 34), "?", HORIZONTAL_ALIGNMENT_CENTER, 140, 54, Color(1, 1, 1, 0.85))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _pack_buy(id: String) -> void:
	var pk: Dictionary = {}
	for p in game.PACKS:
		if str(p.id) == id:
			pk = p
	if game.pack_items(int(pk.tier)).is_empty() and int(pk.tier) < 2:
		say("Você já tem todos os itens deste pacote! Experimente outro pacote.")
		return
	if int(pk.grana) > 0:
		if int(game.save.grana) < int(pk.grana):
			say("Grana insuficiente! Ganhe Grana no Passe, na Roleta e no prêmio do 7º dia.")
			return
		game.save.grana = int(game.save.grana) - int(pk.grana)
		game.eco(0, -int(pk.grana), "pacote")
	else:
		if int(game.save.coins) < int(pk.price):
			say("Moedas insuficientes!")
			return
		game.save.coins -= int(pk.price)
		game.eco(-int(pk.price), 0, "pacote")
	game.write_save()
	refresh_top()
	var res: Dictionary = game.open_pack(id)
	# animação: o pacote treme e abre
	close_modal()
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.75)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	var box := Control.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_layer.add_child(box)
	var st := {"t": 0.0}
	var col: Color = pk.col
	box.draw.connect(func():
		var sc := 1.6 + float(st.t) * 0.3
		_draw_pack(box, box.size / 2.0, sc, col, float(st.t)))
	game.play("click", 0.8)
	var tw := box.create_tween()
	tw.tween_method(func(v: float):
		st.t = v
		box.queue_redraw(), 0.0, 1.4, 1.4)
	tw.tween_callback(func():
		game.play("pocket")
		var r := {"coins": int(res.coins)} if res.has("coins") else {"item": str(res.item)}
		show_reward(str(pk.name) + " aberto!", str(res.txt), r)
		_shop_refresh())



# ---------------------------------------------------------------- torneio
func tour_create_ask() -> void:
	close_modal()
	var sel := {"g": game.net_game, "fee": 0}
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0, 0, 0, 0.65)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", sbox(Color(0.03, 0.05, 0.1, 0.97), 28, Color("ff7a6a"), 3, 24))
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(margin(vb, 26))
	vb.add_child(mk_lbl("CRIAR TORNEIO", 34, Color("f4c542"), 6))
	vb.add_child(mk_lbl("De 3 a 8 amigos, mata-mata 1 contra 1. O campeão leva tudo!", 18, Color(1, 1, 1, 0.75), 2))
	vb.add_child(_section("QUAL JOGO?"))
	var gr := HBoxContainer.new()
	gr.add_theme_constant_override("separation", 12)
	gr.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(gr)
	var gb := []
	for k in [["sinuca", "SINUCA"], ["truco", "TRUCO"]]:
		var b := mk_btn(k[1], 220, 60, GRAY, 26)
		gr.add_child(b)
		gb.append(b)
	vb.add_child(_section("INSCRIÇÃO (cada jogador paga; o campeão leva tudo + bônus)"))
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 10)
	fr.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(fr)
	var fb := []
	var fees := [0, 50, 100, 500]
	for v in fees:
		var b2 := mk_btn("GRÁTIS" if v == 0 else str(v), 106, 54, GRAY, 20)
		fr.add_child(b2)
		fb.append(b2)
	var paint := func():
		_seg_paint(gb, 0 if sel.g == "sinuca" else 1, [GREEN, Color("b8323a")])
		_seg_paint(fb, fees.find(int(sel.fee)), [GOLD])
	for i in 2:
		gb[i].pressed.connect(func():
			sel.g = "sinuca" if i == 0 else "truco"
			paint.call())
	for i in fees.size():
		fb[i].pressed.connect(func():
			if int(fees[i]) > int(game.save.coins):
				say("Você não tem moedas para essa inscrição.")
				return
			sel.fee = fees[i]
			paint.call())
	paint.call()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	var ok := mk_btn("CRIAR TORNEIO", 260, 64, Color("c0392b"), 24)
	ok.pressed.connect(func():
		close_modal()
		if not game.net.server_ok:
			game.net.connect_server()
			say("Conectando ao servidor... tente de novo em alguns segundos.")
			return
		game.net.stop_search()
		game.net.world_cancel()
		game.net_game = str(sel.g)
		game.net_team = false
		online_mode = "world"
		game.save["bet_on"] = int(sel.fee)
		game.net.world_send({"t": "tcreate", "game": sel.g, "stake": int(sel.fee)}))
	row.add_child(ok)
	var no := mk_btn("CANCELAR", 200, 64, GRAY, 22)
	no.pressed.connect(close_modal)
	row.add_child(no)


func _build_torneio() -> void:
	var v := mk_screen("torneio", 8)
	add_bg("torneio", "res://assets/menu_bg.jpg", 0.25)
	v.add_child(mk_lbl("TORNEIO", 44, Color("f4c542"), 8))
	tour_canvas = Control.new()
	tour_canvas.custom_minimum_size = Vector2(1180, 470)
	tour_canvas.draw.connect(_tour_draw)
	v.add_child(tour_canvas)
	tour_info = mk_lbl("", 19, Color.WHITE, 3)
	tour_info.custom_minimum_size = Vector2(1100, 0)
	tour_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(tour_info)
	tour_leave_btn = mk_btn("SAIR DO TORNEIO", 300, 54, GRAY, 22)
	tour_leave_btn.pressed.connect(func():
		if game.tour_active():
			confirm("SAIR DO TORNEIO?", "Se sair agora, você é eliminado e perde a inscrição.", "SAIR", func():
				game.net.world_send({"t": "tleave"})
				game.tour = {}
				back_to_lobby() if in_lobby() else show_screen("online"), "CONTINUAR", close_modal)
		else:
			game.tour = {}
			back_to_lobby() if in_lobby() else show_screen("online"))
	v.add_child(tour_leave_btn)


func _tname(code) -> String:
	if code == null or str(code) == "" or str(code) == "<null>":
		return ""
	var nm: Dictionary = game.tour.get("names", {})
	return str(nm.get(str(code), "?"))


func _tour_draw() -> void:
	var t: Dictionary = game.tour
	if t.is_empty():
		return
	var c := tour_canvas
	var f: Font = ThemeDB.fallback_font
	var rounds: Array = t.rounds
	var size0: int = (rounds[0] as Array).size() * 2
	var nr := 1
	while (1 << nr) < size0:
		nr += 1
	var W := c.size.x
	var H := c.size.y
	var colw := (W - 200.0) / float(nr)
	var bw := minf(colw - 40.0, 230.0)
	var me: String = game.my_code().to_upper()
	var names_r := ["FINAL", "SEMIFINAL", "QUARTAS"]
	for r in nr:
		var cnt: int = size0 >> (r + 1)
		var x := 10.0 + r * colw
		var lbl: String = names_r[nr - 1 - r] if nr - 1 - r < names_r.size() else "RODADA %d" % (r + 1)
		c.draw_string(f, Vector2(x, 18), lbl, HORIZONTAL_ALIGNMENT_CENTER, bw, 15, Color("f4c542"))
		for i in cnt:
			var mt: Dictionary = {}
			if r < rounds.size() and i < (rounds[r] as Array).size():
				mt = rounds[r][i]
			var slot_h := (H - 30.0) / float(cnt)
			var cy := 30.0 + slot_h * (i + 0.5)
			var bh := 58.0
			var rr := Rect2(x, cy - bh / 2.0, bw, bh)
			var live: bool = bool(mt.get("live", false))
			var mine: bool = str(mt.get("a", "")) == me or str(mt.get("b", "")) == me
			c.draw_style_box(sbox(Color(0.03, 0.06, 0.1, 0.95), 12, Color("ff5a5a") if live else (GOLD if mine else Color(1, 1, 1, 0.18)), 3 if live or mine else 1, 4), rr)
			var w = mt.get("w", null)
			for k in 2:
				var code = mt.get("a" if k == 0 else "b", null)
				var nm := _tname(code)
				var y := rr.position.y + 22.0 + k * 26.0
				var won: bool = w != null and str(w) == str(code) and nm != ""
				var lost: bool = w != null and str(w) != str(code) and nm != ""
				var col := Color("3ddc84") if won else (Color(1, 1, 1, 0.35) if lost else Color.WHITE)
				var shown: String = nm if nm != "" else ("—" if mt.is_empty() else "(passa direto)")
				if str(code) == me:
					shown += " (você)"
				c.draw_string(f, Vector2(rr.position.x + 10, y), shown.left(22), HORIZONTAL_ALIGNMENT_LEFT, bw - 20, 17, col)
				if won:
					c.draw_string(f, Vector2(rr.position.x, y), "✓", HORIZONTAL_ALIGNMENT_RIGHT, bw - 10, 17, col)
			if live:
				c.draw_style_box(sbox(Color("e53935"), 6), Rect2(rr.position + Vector2(bw - 70, -10), Vector2(64, 18)))
				c.draw_string(f, rr.position + Vector2(bw - 70, 4), "AO VIVO", HORIZONTAL_ALIGNMENT_CENTER, 64, 12, Color.WHITE)
			# linha até a próxima rodada
			var nx := x + colw
			var ny := 30.0 + ((H - 30.0) / float(maxi(1, cnt >> 1))) * (i / 2 + 0.5) if cnt > 1 else cy
			c.draw_line(Vector2(rr.end.x, cy), Vector2(rr.end.x + 18, cy), Color(1, 1, 1, 0.3), 2.0)
			c.draw_line(Vector2(rr.end.x + 18, cy), Vector2(rr.end.x + 18, ny), Color(1, 1, 1, 0.3), 2.0)
			c.draw_line(Vector2(rr.end.x + 18, ny), Vector2(nx if r < nr - 1 else W - 180.0, ny), Color(1, 1, 1, 0.3), 2.0)
	# campeão
	var ch := Rect2(W - 180.0, H / 2.0 - 70.0, 170.0, 140.0)
	var champ = t.get("champ", null)
	c.draw_style_box(sbox(Color(0.12, 0.09, 0.02, 0.95), 18, GOLD, 3, 10), ch)
	var crown := ch.position + Vector2(85, 40)
	c.draw_colored_polygon(PackedVector2Array([crown + Vector2(-30, 14), crown + Vector2(-30, -10), crown + Vector2(-15, 2), crown + Vector2(0, -20), crown + Vector2(15, 2), crown + Vector2(30, -10), crown + Vector2(30, 14)]), Color("ffd34a"))
	c.draw_string(f, ch.position + Vector2(0, 84), "CAMPEÃO", HORIZONTAL_ALIGNMENT_CENTER, 170, 16, Color("f4c542"))
	c.draw_string(f, ch.position + Vector2(0, 114), _tname(champ) if champ != null else "?", HORIZONTAL_ALIGNMENT_CENTER, 170, 22, Color.WHITE)


func _tour_paint() -> void:
	if tour_canvas == null:
		return
	tour_canvas.queue_redraw()
	var t: Dictionary = game.tour
	if t.is_empty():
		tour_info.text = "Nenhum torneio agora."
		return
	var me: String = game.my_code().to_upper()
	var out: Array = t.get("out", [])
	var fee := int(t.fee)
	var prize := int(t.pot) + 50 * int(t.n)
	var head := "%s  •  %d jogadores  •  %s  •  prêmio do campeão: %d moedas" % ["TRUCO" if str(t.game) == "truco" else "SINUCA", int(t.n), "grátis" if fee <= 0 else "inscrição %d" % fee, prize]
	var st := ""
	if bool(t.done):
		st = "VOCÊ É O CAMPEÃO! 🏆" if str(t.get("champ", "")) == me else "Torneio encerrado. Campeão: %s" % _tname(t.get("champ", ""))
		st = st.replace(" 🏆", "")
		tour_leave_btn.text = "VOLTAR AO LOBBY"
	elif out.has(me):
		st = "Você foi eliminado. Acompanhe a chave até o fim."
		tour_leave_btn.text = "SAIR"
	else:
		st = "Você está na disputa! Sua próxima partida começa assim que a rodada estiver pronta."
		tour_leave_btn.text = "SAIR DO TORNEIO"
	tour_info.text = head + "\n" + st


func tour_refresh() -> void:
	var t: Dictionary = game.tour
	if cur == "torneio":
		_tour_paint()
	var playing: bool = (game.mode == game.Mode.ONLINE and game.st != game.St.MENU and game.st != game.St.OVER) or (truco_node != null and is_instance_valid(truco_node) and truco_node.phase != "over")
	if playing:
		return
	var in_over: bool = cur == "over" or (truco_node != null and is_instance_valid(truco_node))
	if in_over:
		# deixa ver o resultado da partida e depois volta para a chave
		get_tree().create_timer(3.5).timeout.connect(func():
			var still_over: bool = cur == "over" or (truco_node != null and is_instance_valid(truco_node) and truco_node.phase == "over")
			if not still_over or game.tour.is_empty():
				return
			if truco_node != null and is_instance_valid(truco_node):
				truco_node.queue_free()
				truco_node = null
				game.paused = false
			if game.mode == game.Mode.ONLINE and game.st == game.St.OVER:
				game.go_menu()
			show_screen("torneio"))
		return
	if cur in ["online", "main", "torneio", "amigos", "play", "truco"] or str(t.get("phase", "")) == "start":
		show_screen("torneio")



func _fr_btn(b: Button, cb: Callable) -> Button:
	b.pressed.connect(cb)
	return b



# ---------------------------------------------------------------- evento (Natal etc.)
func _promo_show(pg: int) -> void:
	promo_t = 0.0
	if not game.event_active():
		pg = 0
	if pg == promo_page and (pg == 0) == month_box.visible:
		return
	promo_page = pg
	var show: Control = month_box if pg == 0 else ev_box
	var hide: Control = ev_box if pg == 0 else month_box
	hide.visible = false
	show.visible = true
	show.modulate.a = 0.0
	show.position.x = 30.0
	var tw := create_tween().set_parallel(true)
	tw.tween_property(show, "modulate:a", 1.0, 0.35)
	tw.tween_property(show, "position:x", 0.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if promo_dots != null:
		promo_dots.queue_redraw()


# pisca-pisca pendurado na faixa do topo
func _draw_garland(c: Control, w: float, y: float) -> void:
	# tudo num único comando para a GPU (antes eram ~140 chamadas por quadro só no pisca-pisca do topo)
	var cols := [Color("ff3b3b"), Color("ffd34a"), Color("3bd16f"), Color("3bb0ff"), Color("ff6ad5")]
	var step := 46.0
	var n := int(w / step) + 1
	var prev := Vector2(0, y)
	for i in n:
		var x := float(i) * step + step * 0.5
		var p := Vector2(x, y + 7.0 + 3.0 * sin(float(i) * 1.3))
		game.tb_line(prev, p, Color(0.08, 0.3, 0.12), 2.0)
		prev = p
		var col: Color = cols[i % cols.size()]
		var on := 1.0 if fposmod(fx_t * 1.5 - float(i) * 0.35, 2.6) < 1.5 else 0.3
		game.tb_circle(p + Vector2(0, 7), 10.0, Color(col.r, col.g, col.b, 0.18 * on), 14)
		game.tb_circle(p + Vector2(0, 8), 5.0, Color(col.r * on + 0.08, col.g * on + 0.08, col.b * on + 0.08), 10)
		game.tb_circle(p + Vector2(-1.5, 6.5), 1.5, Color(1, 1, 1, 0.7 * on), 6)
	game.tb_flush(c)


func _event_kit_left() -> Array:
	var out := []
	for it in game.event_items():
		if not game.save.owned.has(str(it.id)):
			out.append(it)
	return out


func _event_kit_price(grana: bool) -> int:
	var sum := 0
	for it in _event_kit_left():
		sum += game.event_item_grana(it) if grana else int(it.price)
	return mini(sum, int(game.EVENT.kit_grana if grana else game.EVENT.kit))


func _event_refresh() -> void:
	if ev_box == null:
		return
	ev_fx.clear()
	for ch in ev_box.get_children():
		ch.queue_free()
	if not game.event_active():
		_promo_show(0)
		if promo_dots != null:
			promo_dots.queue_redraw()
		return
	var ev: Dictionary = game.EVENT
	var t := mk_lbl("★ %s ★" % str(ev.name), 23, Color("ff6a6a"), 6)
	ev_box.add_child(t)
	var pv := Control.new()
	pv.custom_minimum_size = Vector2(348, 176)
	pv.clip_contents = true
	var cue: Dictionary = game.item_def("ev_bengala")
	var felt: Dictionary = game.item_def("ev_noite_feliz")
	var bg := Control.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.draw.connect(func():
		bg.draw_rect(Rect2(0, 0, 348, 176), Color(0.06, 0.01, 0.03, 0.85), true)
		bg.draw_circle(Vector2(250, 70), 130, Color(1.0, 0.25, 0.25, 0.10))
		bg.draw_circle(Vector2(80, 120), 90, Color(0.2, 0.8, 0.4, 0.08))
		for i in 26:
			var fi := float(i)
			var x := fposmod(sin(fi * 12.9) * 4375.5, 1.0) * 348.0 + sin(fx_t + fi) * 6.0
			var y := fposmod(fposmod(sin(fi * 78.2) * 4375.5, 1.0) + fx_t * (0.05 + 0.03 * fposmod(fi * 0.37, 1.0)), 1.0) * 176.0
			bg.draw_circle(Vector2(x, y), 1.6 + fposmod(fi * 0.61, 1.0) * 1.6, Color(1, 1, 1, 0.75))
		bg.draw_rect(Rect2(1, 1, 346, 174), Color(1.0, 0.35, 0.35, 0.55), false, 2.0))
	pv.add_child(bg)
	ev_fx.append(bg)
	var tb := Control.new()
	tb.position = Vector2(150, 6)
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pv.add_child(tb)
	_mini_table(tb, felt, 190.0)
	for ch in tb.get_children():
		ev_fx.append(ch)
	_cue_preview(pv, cue, Vector2(26, 160), 230.0, -24.0, 24.0, 0.85, ev_fx)
	var tag := mk_lbl("EVENTO", 15, Color("ff6a6a"), 4)
	tag.position = Vector2(10, 6)
	pv.add_child(tag)
	ev_box.add_child(pv)
	ev_box.add_child(mk_lbl("Taco + Mesa + Borda + Efeito", 21, Color.WHITE, 5))
	ev_box.add_child(mk_lbl("Itens exclusivos: só enquanto durar o evento", 14, Color(1, 1, 1, 0.65)))
	var left := _event_kit_left()
	var sum := 0
	for it in game.event_items():
		sum += int(it.price)
	var pr := HBoxContainer.new()
	pr.alignment = BoxContainer.ALIGNMENT_CENTER
	pr.add_theme_constant_override("separation", 10)
	ev_box.add_child(pr)
	if not left.is_empty():
		var old := mk_lbl(str(sum), 20, Color(1, 1, 1, 0.5))
		old.draw.connect(func():
			old.draw_line(Vector2(0, old.size.y * 0.55), Vector2(old.size.x, old.size.y * 0.55), Color(1, 0.4, 0.4, 0.9), 2.0))
		pr.add_child(old)
		pr.add_child(mk_lbl("➜  %d" % _event_kit_price(false), 26, Color("ffd35a"), 5))
	var dl: int = game.event_days_left()
	ev_box.add_child(mk_lbl("Termina em %d dia%s" % [dl, "" if dl == 1 else "s"], 15, Color(1, 0.75, 0.75, 0.8)))
	var chips := HBoxContainer.new()
	chips.alignment = BoxContainer.ALIGNMENT_CENTER
	chips.add_theme_constant_override("separation", 6)
	ev_box.add_child(chips)
	for it in game.event_items():
		var own: bool = game.save.owned.has(str(it.id))
		var kind := "TACO" if it.has("shaft") else ("EFEITO" if it.has("wfx") else ("BORDA" if str(it.id).begins_with("rb_") else "MESA"))
		var ch := PanelContainer.new()
		ch.add_theme_stylebox_override("panel", sbox(Color(0.2, 0.6, 0.3, 0.35) if own else Color(1, 1, 1, 0.07), 10, Color(0.3, 0.9, 0.5, 0.7) if own else Color(1, 0.4, 0.4, 0.4), 1, 4))
		ch.add_child(margin(mk_lbl(("✓ " if own else "") + kind, 13, Color(0.8, 1, 0.85) if own else Color(1, 0.85, 0.85), 3), 3))
		chips.add_child(ch)
	var btn := mk_btn("VER EVENTO" if not left.is_empty() else "✓ KIT COMPLETO", 330, 54, Color("c8202c") if not left.is_empty() else GREEN, 24)
	btn.pressed.connect(open_event)
	ev_box.add_child(btn)


func open_event() -> void:
	if not game.event_active():
		say("O evento terminou.")
		return
	var ev: Dictionary = game.EVENT
	var vb := _modal_box("★  %s  ★" % str(ev.name))
	(vb.get_child(0) as Label).add_theme_color_override("font_color", Color("ff7a7a"))
	var dl: int = game.event_days_left()
	vb.add_child(mk_lbl("Itens exclusivos do evento  •  termina em %d dia%s  •  depois não voltam para a loja" % [dl, "" if dl == 1 else "s"], 17, Color(1, 1, 1, 0.75)))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	for it in game.event_items():
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", sbox(Color(0.06, 0.02, 0.04, 0.95), 18, Color(1.0, 0.35, 0.35, 0.6), 2, 10))
		row.add_child(card)
		var cv := VBoxContainer.new()
		cv.add_theme_constant_override("separation", 6)
		card.add_child(margin(cv, 10))
		cv.add_child(game.gift.item_preview(str(it.id), 1.0))
		var kind := "TACO" if it.has("shaft") else ("EFEITO" if it.has("wfx") else ("BORDA" if str(it.id).begins_with("rb_") else "MESA"))
		cv.add_child(mk_lbl(kind, 13, Color("ff8a8a"), 3))
		cv.add_child(mk_lbl(str(it.name), 20, Color.WHITE, 4))
		if it.has("shaft"):
			cv.add_child(mk_lbl("%d%% / %d%% / %d%% / %d%%" % [int(round(float(it.aim) * 20)), int(round(float(it.pow) * 20)), int(round(float(it.prec) * 20)), int(round(float(it.spin) * 20))], 13, Color("8dffb0"), 3))
		else:
			cv.add_child(mk_lbl(str(it.get("tag", "")), 12, Color(1, 1, 1, 0.6), 2))
		if game.save.owned.has(str(it.id)):
			var ub := mk_btn("✓ JÁ É SEU", 184, 46, GRAY, 18)
			ub.disabled = true
			cv.add_child(ub)
		else:
			var b1 := mk_btn("%d" % int(it.price), 184, 46, GOLD if int(game.save.coins) >= int(it.price) else RED, 20)
			b1.pressed.connect(_event_buy.bind([it], int(it.price), false))
			cv.add_child(b1)
			var gp: int = game.event_item_grana(it)
			var b2 := mk_btn("◆ %d" % gp, 184, 40, PURPLE if int(game.save.grana) >= gp else GRAY, 18)
			b2.pressed.connect(_event_buy.bind([it], gp, true))
			cv.add_child(b2)
	var left := _event_kit_left()
	var kb := HBoxContainer.new()
	kb.alignment = BoxContainer.ALIGNMENT_CENTER
	kb.add_theme_constant_override("separation", 12)
	vb.add_child(kb)
	if left.size() >= 2:
		var kp := _event_kit_price(false)
		var kg := _event_kit_price(true)
		kb.add_child(mk_lbl("KIT COMPLETO:", 22, Color("ffd35a"), 5))
		var k1 := mk_btn("%d moedas" % kp, 250, 56, GOLD if int(game.save.coins) >= kp else RED, 22)
		k1.pressed.connect(_event_buy.bind(left, kp, false))
		kb.add_child(k1)
		var k2 := mk_btn("◆ %d" % kg, 150, 56, PURPLE if int(game.save.grana) >= kg else GRAY, 22)
		k2.pressed.connect(_event_buy.bind(left, kg, true))
		kb.add_child(k2)
	var emb := mk_btn("★ MISSÕES", 190, 50, Color("c0303a"), 20)
	emb.pressed.connect(open_evm)
	kb.add_child(emb)
	var close := mk_btn("FECHAR", 200, 50, GRAY, 22)
	close.pressed.connect(close_modal)
	kb.add_child(close)


func _event_buy(items: Array, price: int, grana: bool) -> void:
	if not game.event_active():
		say("O evento terminou.")
		close_modal()
		return
	if grana:
		if int(game.save.grana) < price:
			say("Grana insuficiente! Ganhe Grana no Passe e na Roleta.")
			return
		game.save.grana = int(game.save.grana) - price
		game.eco(0, -price, "compra")
	else:
		if int(game.save.coins) < price:
			say("Moedas insuficientes! Vença partidas para ganhar mais.")
			return
		game.save.coins = int(game.save.coins) - price
		game.eco(-price, 0, "compra")
	for it in items:
		var id := str(it.id)
		if game.save.owned.has(id):
			continue
		game.save.owned.append(id)
	# já coloca em uso o que comprou
	for it in items:
		var id2 := str(it.id)
		if it.has("shaft"):
			game.save.cue = id2
		elif it.has("wfx"):
			game.save["wfx"] = id2
		elif id2.begins_with("rb_"):
			game.save["rail"] = id2
		else:
			game.save.felt = id2
	game.write_save()
	game.apply_felt()
	if game.net != null:
		game.net.send_hello()
	refresh_top()
	game.check_achs()
	game.play("cash", 0.8)
	say("Itens de Natal comprados e já em uso!" if items.size() > 1 else "Comprado e já em uso!")
	_event_refresh()
	open_event()



# o servidor mandou quantos pontos de ranking a partida deu
func rank_delta(d: int, up: bool) -> void:
	var lg: Dictionary = game.league()
	var dv: int = game.div_of(int(lg.pts))
	var txt := "%s%d pontos de ranking  •  %s (%d)" % ["+" if d >= 0 else "", d, str(game.DIVS[dv].name), int(lg.pts)]
	if over_rank != null:
		over_rank.text = ("⬆ SUBIU PARA %s!  " % str(game.DIVS[dv].name) if up else "") + txt
		over_rank.add_theme_color_override("font_color", Color("8dffb0") if d >= 0 else Color("ff8a8a"))
		over_rank.visible = true
		if up:
			game.play("levelup", 0.9)
	if cur != "over":
		say(txt)



# escolha rápida do online em 2 passos: primeiro o jogo (sinuca/truco), depois 1x1 ou 2x2 (já busca no mundo)
# visual de "seleção de modo" de jogo profissional: cartões grandes com arte, passo 1/2, contador online e X para fechar
func open_online_pick(g: String = "") -> void:
	game.play("click", 0.6)
	close_modal()
	modal_layer = Control.new()
	modal_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(modal_layer)
	var dimr := ColorRect.new()
	dimr.color = Color(0.0, 0.01, 0.03, 0.78)
	dimr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimr.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			close_modal())
	modal_layer.add_child(dimr)
	var cc := CenterContainer.new()
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	modal_layer.add_child(cc)
	var W := 860.0
	var H := 470.0 if g == "" else 524.0
	var p := Control.new()
	p.custom_minimum_size = Vector2(W, H)
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	cc.add_child(p)
	var acc := Color("4aa3ff") if g == "" else (Color("2fbf71") if g == "sinuca" else Color("e5484d"))
	var f: Font = ThemeDB.fallback_font
	var on_n: int = game.net.online_n if game.net != null else 0
	# fundo: vidro escuro com degradê, linha de destaque no topo e brilho suave
	p.draw.connect(func():
		var r := Rect2(Vector2.ZERO, p.size)
		var sh := sbox(Color(0, 0, 0, 0.0), 28)
		sh.shadow_color = Color(0, 0, 0, 0.6)
		sh.shadow_size = 30
		p.draw_style_box(sh, r)
		p.draw_style_box(sbox(Color("0b1220"), 28, Color(1, 1, 1, 0.10), 1, 0), r)
		p.draw_polygon(PackedVector2Array([Vector2(2, 92), Vector2(r.size.x - 2, 92), Vector2(r.size.x - 2, r.size.y - 40), Vector2(2, r.size.y - 40)]),
			PackedColorArray([Color(1, 1, 1, 0.025), Color(1, 1, 1, 0.025), Color(0, 0, 0, 0.18), Color(0, 0, 0, 0.18)]))
		p.draw_circle(Vector2(r.size.x * 0.5, -40), 260, Color(acc.r, acc.g, acc.b, 0.06))
		p.draw_style_box(sbox(acc, 2), Rect2(r.size.x * 0.5 - 70, 0, 140, 4))
		p.draw_line(Vector2(30, 92), Vector2(r.size.x - 30, 92), Color(1, 1, 1, 0.07), 1.0)
		# título e subtítulo
		var tx := 34.0 if g == "" else 92.0
		p.draw_string(f, Vector2(tx, 50), "JOGAR ONLINE" if g == "" else ("SINUCA ONLINE" if g == "sinuca" else "TRUCO ONLINE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color.WHITE)
		var stx := ("Escolha o jogo" if g == "" else "Escolha o modo")
		p.draw_string(f, Vector2(tx, 76), stx, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.55))
		if on_n > 0:
			var sw := f.get_string_size(stx, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
			p.draw_circle(Vector2(tx + sw + 18, 70), 4.5, Color("3ddc84"))
			p.draw_string(f, Vector2(tx + sw + 28, 76), "%d jogando agora" % on_n, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("8ff0b6"))
		# passos 1 → 2
		var sx := r.size.x - 330.0
		for k in 2:
			var done := k == 0 and g != ""
			var cur_s := (k == 0 and g == "") or (k == 1 and g != "")
			var c := Vector2(sx + k * 92.0, 46)
			p.draw_circle(c, 13, acc if cur_s or done else Color(1, 1, 1, 0.10))
			p.draw_string(f, c + Vector2(-13, 6), "✓" if done else str(k + 1), HORIZONTAL_ALIGNMENT_CENTER, 26, 15, Color.WHITE if cur_s or done else Color(1, 1, 1, 0.45))
			p.draw_string(f, c + Vector2(19, 6), "JOGO" if k == 0 else "MODO", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.85 if cur_s else 0.4))
			if k == 0:
				p.draw_line(c + Vector2(62, 0), c + Vector2(76, 0), Color(1, 1, 1, 0.2), 2.0)
		# rodapé
		var foot := "Jogadores reais do mundo todo  •  partidas valem pontos no ranking da temporada" if g == "" else "Se ninguém aparecer em 1 minuto, você joga contra a IA (e a dupla é completada por IA no 2x2)"
		p.draw_string(f, Vector2(0, r.size.y - 20), foot, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 14, Color(1, 1, 1, 0.42)))
	# botão X
	var xb := Button.new()
	xb.flat = true
	xb.focus_mode = Control.FOCUS_NONE
	for st2 in ["normal", "hover", "pressed", "focus"]:
		xb.add_theme_stylebox_override(st2, StyleBoxEmpty.new())
	xb.position = Vector2(W - 64, 22)
	xb.size = Vector2(46, 46)
	xb.draw.connect(func():
		var c := xb.size / 2.0
		xb.draw_circle(c, 21, Color(1, 1, 1, 0.16 if xb.is_pressed() else 0.07))
		xb.draw_arc(c, 21, 0, TAU, 32, Color(1, 1, 1, 0.18), 1.5)
		xb.draw_line(c + Vector2(-7, -7), c + Vector2(7, 7), Color(1, 1, 1, 0.85), 3.0)
		xb.draw_line(c + Vector2(7, -7), c + Vector2(-7, 7), Color(1, 1, 1, 0.85), 3.0))
	xb.pressed.connect(close_modal)
	p.add_child(xb)
	# voltar (passo 2)
	if g != "":
		var bkb := Button.new()
		bkb.flat = true
		bkb.focus_mode = Control.FOCUS_NONE
		for st2 in ["normal", "hover", "pressed", "focus"]:
			bkb.add_theme_stylebox_override(st2, StyleBoxEmpty.new())
		bkb.position = Vector2(26, 26)
		bkb.size = Vector2(50, 50)
		bkb.draw.connect(func():
			var c := bkb.size / 2.0
			bkb.draw_circle(c, 23, Color(1, 1, 1, 0.16 if bkb.is_pressed() else 0.07))
			bkb.draw_arc(c, 23, 0, TAU, 32, Color(1, 1, 1, 0.18), 1.5)
			bkb.draw_polyline(PackedVector2Array([c + Vector2(4, -9), c + Vector2(-5, 0), c + Vector2(4, 9)]), Color.WHITE, 3.5))
		bkb.pressed.connect(func(): open_online_pick(""))
		p.add_child(bkb)
	# cartões
	var opts: Array = []
	if g == "":
		opts = [["sinuca", "SINUCA", "8 bolas  •  1x1 ou 2x2", Color("1e8a4c"), "res://assets/hero_sinuca.png"], ["truco", "TRUCO", "Paulista  •  1x1 ou 2x2", Color("c0303c"), "res://assets/hero_truco.png"]]
	else:
		opts = [[false, "1 x 1", "Você contra um jogador", Color("2b7fd6"), ""], [true, "2 x 2", "Dupla contra dupla", Color("8a4ad6"), ""]]
	var cw := 380.0
	var ch := 300.0
	var gap := 28.0
	var x0 := (W - cw * 2.0 - gap) / 2.0
	for i in opts.size():
		var opt: Array = opts[i]
		var col: Color = opt[3]
		var tt: String = opt[1]
		var sub: String = opt[2]
		var tex: Texture2D = load(str(opt[4])) if str(opt[4]) != "" else null
		var four: bool = opt[0] if opt[0] is bool else false
		var card := Button.new()
		card.flat = true
		card.focus_mode = Control.FOCUS_NONE
		for st2 in ["normal", "hover", "pressed", "focus"]:
			card.add_theme_stylebox_override(st2, StyleBoxEmpty.new())
		card.position = Vector2(x0 + i * (cw + gap), 116)
		card.size = Vector2(cw, ch)
		card.pivot_offset = card.size / 2.0
		p.add_child(card)
		card.button_down.connect(func(): create_tween().tween_property(card, "scale", Vector2(0.97, 0.97), 0.08))
		card.button_up.connect(func(): create_tween().tween_property(card, "scale", Vector2.ONE, 0.12))
		card.mouse_entered.connect(func(): card.queue_redraw())
		card.mouse_exited.connect(func(): card.queue_redraw())
		var t0 := Time.get_ticks_msec()
		card.draw.connect(func():
			var r := Rect2(Vector2.ZERO, card.size)
			var hov := card.is_hovered() or card.is_pressed()
			# brilho atrás do cartão
			var gl := sbox(Color(0, 0, 0, 0), 24)
			gl.shadow_color = Color(col.r, col.g, col.b, 0.55 if hov else 0.28)
			gl.shadow_size = 22 if hov else 14
			card.draw_style_box(gl, r)
			card.draw_style_box(sbox(col.darkened(0.55), 24), r)
			var art := Rect2(0, 0, r.size.x, r.size.y - 92)
			if tex != null:
				# arte ocupando o cartão inteiro (cantos de cima arredondados pelo recorte do Panel abaixo)
				pass
			else:
				_draw_mode_art(card, art, col, four)
			# faixa inferior com título
			var band := Rect2(0, r.size.y - 92, r.size.x, 92)
			var bsb := sbox(Color(0.02, 0.03, 0.06, 0.92), 0)
			bsb.corner_radius_bottom_left = 24
			bsb.corner_radius_bottom_right = 24
			card.draw_style_box(bsb, band)
			card.draw_line(Vector2(0, band.position.y), Vector2(r.size.x, band.position.y), Color(col.r, col.g, col.b, 0.9), 3.0)
			card.draw_string(f, Vector2(24, band.position.y + 44), tt, HORIZONTAL_ALIGNMENT_LEFT, -1, 32, Color.WHITE)
			card.draw_string(f, Vector2(24, band.position.y + 72), sub, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 150, 15, Color(1, 1, 1, 0.6))
			# botão "JOGAR"
			var pr := Rect2(r.size.x - 124, band.position.y + 24, 104, 44)
			var pul := 0.5 + 0.5 * sin(float(Time.get_ticks_msec() - t0) / 1000.0 * 3.0 + i)
			card.draw_style_box(sbox(col.lightened(0.1 + 0.1 * pul), 22), pr)
			card.draw_string(f, Vector2(pr.position.x, pr.position.y + 29), "JOGAR", HORIZONTAL_ALIGNMENT_CENTER, pr.size.x - 14, 17, Color.WHITE)
			card.draw_colored_polygon(PackedVector2Array([pr.end - Vector2(24, 28), pr.end - Vector2(24, 16), pr.end - Vector2(15, 22)]), Color.WHITE)
			# borda
			card.draw_style_box(sbox(Color(0, 0, 0, 0), 24, Color(col.lightened(0.45).r, col.lightened(0.45).g, col.lightened(0.45).b, 0.95 if hov else 0.55), 3 if hov else 2, 0), r))
		if tex != null:
			var clip := Panel.new()
			clip.add_theme_stylebox_override("panel", _top_round(24))
			clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
			clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			clip.position = Vector2.ZERO
			clip.size = Vector2(cw, ch - 92)
			card.add_child(clip)
			var tr := TextureRect.new()
			tr.texture = tex
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.size = clip.size
			clip.add_child(tr)
			var shade := Control.new()
			shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
			shade.size = clip.size
			clip.add_child(shade)
			shade.draw.connect(func():
				var sz := shade.size
				shade.draw_polygon(PackedVector2Array([Vector2(0, sz.y * 0.45), Vector2(sz.x, sz.y * 0.45), Vector2(sz.x, sz.y), Vector2(0, sz.y)]),
					PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.02, 0.03, 0.06, 0.85), Color(0.02, 0.03, 0.06, 0.85)])))
			# chip "AO VIVO"
			var chip := Control.new()
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.position = Vector2(16, 16)
			chip.size = Vector2(110, 30)
			card.add_child(chip)
			chip.draw.connect(func():
				chip.draw_style_box(sbox(Color(0, 0, 0, 0.6), 15, Color(1, 1, 1, 0.15), 1, 0), Rect2(Vector2.ZERO, chip.size))
				chip.draw_circle(Vector2(16, 15), 5, Color("3ddc84"))
				chip.draw_string(f, Vector2(28, 21), "AO VIVO", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE))
		if g == "":
			var gg: String = opt[0]
			card.pressed.connect(func(): open_online_pick(gg))
		else:
			card.pressed.connect(func():
				close_modal()
				game.net_game = g
				game.net_team = four
				online_from = "main"
				show_screen("online")
				_online_start())
	# ação secundária do passo 2: sala com amigos (discreta, como link)
	if g != "":
		var lb := Button.new()
		lb.flat = true
		lb.focus_mode = Control.FOCUS_NONE
		for st2 in ["normal", "hover", "pressed", "focus"]:
			lb.add_theme_stylebox_override(st2, StyleBoxEmpty.new())
		lb.size = Vector2(300, 40)
		lb.position = Vector2((W - 300) / 2.0, H - 92)
		lb.draw.connect(func():
			var r := Rect2(Vector2.ZERO, lb.size)
			lb.draw_style_box(sbox(Color(1, 1, 1, 0.12 if lb.is_pressed() else 0.04), 20, Color(1, 1, 1, 0.22), 1, 0), r)
			# ícone de 2 pessoas
			var ic := Vector2(30, 20)
			lb.draw_circle(ic + Vector2(-4, -5), 4.5, Color(1, 1, 1, 0.85))
			lb.draw_circle(ic + Vector2(6, -4), 3.8, Color(1, 1, 1, 0.6))
			lb.draw_colored_polygon(_arcpoly(ic + Vector2(-4, 9), 8), Color(1, 1, 1, 0.85))
			lb.draw_string(f, Vector2(50, 26), "Criar sala com amigos", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.WHITE))
		lb.pressed.connect(func():
			close_modal()
			game.net_game = g
			online_from = "main"
			show_screen("online"))
		p.add_child(lb)
	# animação suave do botão JOGAR
	var tk := Timer.new()
	tk.wait_time = 0.05
	tk.autostart = true
	p.add_child(tk)
	tk.timeout.connect(func():
		for c in p.get_children():
			if c is Button:
				c.queue_redraw())
	_pop_in(p, dimr)


func _top_round(rad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color.WHITE
	sb.corner_radius_top_left = rad
	sb.corner_radius_top_right = rad
	return sb


# arte dos cartões 1x1 / 2x2: mesa vista de cima com os jogadores (avatares) de cada lado e VS no meio
func _draw_mode_art(c: CanvasItem, art: Rect2, col: Color, four: bool) -> void:
	var tsb := sbox(col.darkened(0.25), 0)
	tsb.corner_radius_top_left = 24
	tsb.corner_radius_top_right = 24
	c.draw_style_box(tsb, art)
	var ctr := art.get_center()
	c.draw_circle(ctr, art.size.y * 0.75, Color(col.lightened(0.3).r, col.lightened(0.3).g, col.lightened(0.3).b, 0.10))
	c.draw_circle(ctr, art.size.y * 0.45, Color(col.lightened(0.3).r, col.lightened(0.3).g, col.lightened(0.3).b, 0.10))
	# listras diagonais sutis
	for k in 14:
		var x := art.position.x - 120.0 + k * 40.0
		c.draw_line(Vector2(x, art.end.y), Vector2(x + 120, art.position.y), Color(1, 1, 1, 0.025), 14.0)
	var n := 2 if four else 1
	for side in 2:
		var pcol := Color("6fb4ff") if side == 0 else Color("ff7a7a")
		for k in n:
			var px := ctr.x + (-105.0 if side == 0 else 105.0) + (k - (n - 1) / 2.0) * 62.0 * (1 if side == 0 else -1)
			var pc := Vector2(px, ctr.y + (k - (n - 1) / 2.0) * 10.0)
			var rr := 30.0 if n == 1 else 25.0
			c.draw_circle(pc + Vector2(0, 3), rr + 4, Color(0, 0, 0, 0.35))
			c.draw_circle(pc, rr + 3, pcol)
			c.draw_circle(pc, rr, Color(0.07, 0.09, 0.14))
			c.draw_circle(pc + Vector2(0, -rr * 0.28), rr * 0.32, pcol.lightened(0.2))
			c.draw_colored_polygon(_arcpoly(pc + Vector2(0, rr * 0.62), rr * 0.6), pcol.lightened(0.2))
	# VS
	c.draw_circle(ctr, 26, Color(0, 0, 0, 0.45))
	c.draw_circle(ctr, 23, Color("ffd35a"))
	c.draw_circle(ctr, 20, Color("1a1306"))
	c.draw_string(ThemeDB.fallback_font, ctr + Vector2(-23, 8), "VS", HORIZONTAL_ALIGNMENT_CENTER, 46, 20, Color("ffd35a"))
	# legenda VOCÊ
	c.draw_string(ThemeDB.fallback_font, Vector2(ctr.x - 105.0 - 60.0, art.end.y - 18), "VOCÊ" if not four else "VOCÊ + PARCEIRO", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(1, 1, 1, 0.7))
	c.draw_string(ThemeDB.fallback_font, Vector2(ctr.x + 105.0 - 60.0, art.end.y - 18), "ADVERSÁRIO" if not four else "DUPLA RIVAL", HORIZONTAL_ALIGNMENT_CENTER, 120, 13, Color(1, 1, 1, 0.7))


# ---------------------------------------------------------------- CONVIDE E GANHE
const STORE_URL := "https://play.google.com/store/apps/details?id=br.com.goscripts.sinucou"


func _ref_share_text() -> String:
	return "Bora jogar Sinucou, sinuca e truco online comigo! Baixe aqui: %s e coloque meu código %s em CONVIDAR pra ganhar 1.500 moedas e 10 de grana." % [STORE_URL, game.my_code()]


func open_invite() -> void:
	game.net.connect_server()
	ref_box = _modal_box("CONVIDE E GANHE")
	(ref_box.get_child(0) as Label).add_theme_color_override("font_color", Color("ff8ab0"))
	_ref_render()
	if game.net != null:
		game.net.world_send({"t": "ref_info"})


func ref_info(m: Dictionary) -> void:
	ref_last = m
	if inv_btn != null:
		_set_badge(inv_btn, "!" if bool(m.get("canUse", false)) else "")
	_ref_render()


func ref_result(m: Dictionary) -> void:
	if bool(m.get("ok", false)):
		say("Pronto! Você entrou com o código de %s." % str(m.get("name", "")), 4.0)
	else:
		say(str(m.get("msg", "Não deu certo.")), 4.0)


func _ref_render() -> void:
	if ref_box == null or not is_instance_valid(ref_box) or not has_modal():
		return
	while ref_box.get_child_count() > 1:
		var ch := ref_box.get_child(1)
		ref_box.remove_child(ch)
		ch.queue_free()
	var m := ref_last
	var pi: Dictionary = m.get("pi", {"c": 3000, "g": 25})
	var pn: Dictionary = m.get("pn", {"c": 1500, "g": 10})
	var info := mk_lbl("Mande o Sinucou para um amigo. Quando ele colocar o seu código e jogar 3 partidas,\nvocê ganha %s moedas + %d de grana. Ele ganha %s moedas + %d de grana na hora!" % [_milhar(int(pi.c)), int(pi.g), _milhar(int(pn.c)), int(pn.g)], 18, Color(1, 1, 1, 0.85), 2)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ref_box.add_child(info)
	var cp := PanelContainer.new()
	cp.add_theme_stylebox_override("panel", sbox(Color(0.3, 0.05, 0.12, 0.6), 18, Color("ff8ab0"), 2, 8))
	cp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ref_box.add_child(cp)
	var ch2 := VBoxContainer.new()
	cp.add_child(margin(ch2, 8))
	ch2.add_child(mk_lbl("SEU CÓDIGO", 15, Color(1, 1, 1, 0.6), 2))
	ch2.add_child(mk_lbl(game.my_code(), 44, Color("ffe066"), 6))
	var br := HBoxContainer.new()
	br.add_theme_constant_override("separation", 12)
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	ref_box.add_child(br)
	var wb := mk_btn("ENVIAR NO WHATSAPP", 330, 58, Color("1fa85a"), 21)
	wb.pressed.connect(func():
		OS.shell_open("https://wa.me/?text=" + _ref_share_text().uri_encode()))
	br.add_child(wb)
	var cb := mk_btn("COPIAR CONVITE", 250, 58, BLUE, 21)
	cb.pressed.connect(func():
		DisplayServer.clipboard_set(_ref_share_text())
		say("Convite copiado! Cole no grupo ou na conversa com seu amigo."))
	br.add_child(cb)
	if not m.is_empty():
		ref_box.add_child(mk_lbl("Amigos que entraram com seu código: %d   •   Prêmios ganhos: %d de %d" % [int(m.get("joined", 0)), int(m.get("n", 0)), int(m.get("max", 10))], 17, Color("8dffb0"), 2))
	else:
		ref_box.add_child(mk_lbl("Conectando ao servidor...", 16, Color(1, 1, 1, 0.5), 2))
	# quem é novo: lugar para pôr o código do amigo
	if str(m.get("by", "")) != "":
		var pl := int(m.get("plays", 0))
		var nd := int(m.get("need", 3))
		var t := "Você entrou com o código de %s." % str(m.get("byName", m.by))
		t += ("  Jogue mais %d partida%s para ele ganhar o prêmio!" % [nd - pl, "" if nd - pl == 1 else "s"]) if pl < nd else "  Ele já ganhou o prêmio. Valeu!"
		ref_box.add_child(mk_lbl(t, 16, Color(1, 1, 1, 0.65), 2))
	elif bool(m.get("canUse", false)):
		var sep := ColorRect.new()
		sep.color = Color(1, 1, 1, 0.12)
		sep.custom_minimum_size = Vector2(600, 2)
		sep.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		ref_box.add_child(sep)
		var dl := int(m.get("daysLeft", 7))
		ref_box.add_child(mk_lbl("Um amigo te convidou? Coloque o código dele (vale por mais %d dia%s):" % [dl, "" if dl == 1 else "s"], 17, Color("ffd27a"), 2))
		var er := HBoxContainer.new()
		er.add_theme_constant_override("separation", 10)
		er.alignment = BoxContainer.ALIGNMENT_CENTER
		ref_box.add_child(er)
		var e := _edit("CÓDIGO DO AMIGO", false, 8)
		e.custom_minimum_size = Vector2(260, 54)
		er.add_child(e)
		var ub := mk_btn("USAR CÓDIGO", 200, 54, GOLD, 20)
		ub.pressed.connect(func():
			var c := e.text.strip_edges().to_upper()
			if c.length() < 4:
				say("Digite o código do seu amigo (6 letras e números).")
				return
			if game.net == null or not game.net.server_ok:
				say("Sem conexão com o servidor. Tente de novo em instantes.")
				return
			game.net.world_send({"t": "ref_use", "code": c}))
		er.add_child(ub)
	var close := mk_btn("FECHAR", 200, 50, GRAY, 22)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_modal)
	ref_box.add_child(close)


func _milhar(n: int) -> String:
	var t := str(n)
	var out := ""
	while t.length() > 3:
		out = "." + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return t + out


# ---------------------------------------------------------------- MISSÕES DE NATAL
var evm_box: VBoxContainer


func open_evm() -> void:
	if not game.event_active():
		say("O evento terminou.")
		return
	evm_box = _modal_box("★  MISSÕES DE NATAL  ★")
	(evm_box.get_child(0) as Label).add_theme_color_override("font_color", Color("ff7a7a"))
	_evm_render()


func _evm_render() -> void:
	if evm_box == null or not is_instance_valid(evm_box) or not has_modal():
		return
	while evm_box.get_child_count() > 1:
		var ch := evm_box.get_child(1)
		evm_box.remove_child(ch)
		ch.queue_free()
	var dl: int = game.event_days_left()
	evm_box.add_child(mk_lbl("Valem até o fim do evento (faltam %d dia%s). Complete todas e ganhe o Baralho Noel!" % [dl, "" if dl == 1 else "s"], 17, Color(1, 1, 1, 0.75), 2))
	var d: Dictionary = game.evm()
	var got: Array = d.got
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(860, 330)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	evm_box.add_child(sc)
	var lst := VBoxContainer.new()
	lst.add_theme_constant_override("separation", 6)
	lst.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lst)
	for m in game.EVENT_MISSIONS:
		var id := str(m.id)
		var pr: int = game.evm_prog(id)
		var done: bool = pr >= int(m.n)
		var claimed: bool = got.has(id)
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", sbox(Color(0.08, 0.02, 0.03, 0.9), 14, GOLD if done and not claimed else Color(1, 1, 1, 0.14), 2, 4))
		lst.add_child(row)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 12)
		row.add_child(margin(h, 6))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		col.custom_minimum_size = Vector2(470, 0)
		h.add_child(col)
		var tl := mk_lbl(str(m.txt), 18, Color.WHITE, 3)
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		col.add_child(tl)
		var pb := ProgressBar.new()
		pb.custom_minimum_size = Vector2(470, 10)
		pb.show_percentage = false
		pb.max_value = int(m.n)
		pb.value = pr
		pb.add_theme_stylebox_override("background", sbox(Color(0, 0, 0, 0.55), 6))
		pb.add_theme_stylebox_override("fill", sbox(GREEN if done else Color("e5484d"), 6))
		col.add_child(pb)
		var rw := HBoxContainer.new()
		rw.add_theme_constant_override("separation", 4)
		rw.alignment = BoxContainer.ALIGNMENT_CENTER
		rw.custom_minimum_size = Vector2(160, 0)
		if int(m.c) > 0:
			rw.add_child(coin_icon(24))
			rw.add_child(mk_lbl("+%d" % int(m.c), 20, Color("ffe066"), 3))
		if int(m.g) > 0:
			rw.add_child(grana_icon(22))
			rw.add_child(mk_lbl("+%d" % int(m.g), 20, Color("d9a6ff"), 3))
		h.add_child(rw)
		var b: Button
		if claimed:
			b = mk_btn("FEITO ✓", 170, 44, GRAY, 18)
			b.disabled = true
		elif done:
			b = mk_btn("COLETAR", 170, 44, GREEN, 20)
			b.pressed.connect(func():
				game.evm_claim(id))
		else:
			b = mk_btn("%d / %d" % [pr, int(m.n)], 170, 44, Color(0.16, 0.1, 0.12), 18)
			b.disabled = true
		h.add_child(b)
	# prêmio final
	var fr := PanelContainer.new()
	fr.add_theme_stylebox_override("panel", sbox(Color(0.2, 0.03, 0.06, 0.95), 18, Color("ffd34a"), 2, 6))
	evm_box.add_child(fr)
	var fh := HBoxContainer.new()
	fh.add_theme_constant_override("separation", 16)
	fr.add_child(margin(fh, 6))
	if game.gift != null:
		fh.add_child(game.gift.item_preview(str(game.EVENT_FINAL.item), 0.62))
	var fv := VBoxContainer.new()
	fv.alignment = BoxContainer.ALIGNMENT_CENTER
	fv.custom_minimum_size = Vector2(420, 0)
	fh.add_child(fv)
	var fl := mk_lbl("PRÊMIO FINAL: BARALHO NOEL + %d GRANA" % int(game.EVENT_FINAL.g), 20, Color("ffd34a"), 4)
	fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fv.add_child(fl)
	var fs := mk_lbl("Exclusivo: só sai aqui, nas Missões de Natal (%d de %d feitas)" % [got.size(), game.EVENT_MISSIONS.size()], 15, Color(1, 1, 1, 0.65), 2)
	fs.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	fv.add_child(fs)
	var fb: Button
	if bool(d.final):
		fb = mk_btn("✓ JÁ É SEU", 200, 50, GRAY, 18)
		fb.disabled = true
	elif game.evm_all_done():
		fb = mk_btn("PEGAR PRÊMIO", 200, 50, GOLD, 20)
		fb.pressed.connect(game.evm_claim_final)
	else:
		fb = mk_btn("FALTAM %d" % (game.EVENT_MISSIONS.size() - got.size()), 200, 50, Color(0.16, 0.1, 0.12), 18)
		fb.disabled = true
	fb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fh.add_child(fb)
	var close := mk_btn("FECHAR", 200, 48, GRAY, 20)
	close.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close.pressed.connect(close_modal)
	evm_box.add_child(close)


# ---------------------------------------------------------------- BOAS-VINDAS (1ª vez: Google e nome)
# Passos: "welcome" (conectar o Google) -> "wait" (esperando o Google) -> "login" (achou conta antiga) -> "name".
# Um vigia reabre o passo atual se alguma outra janela fechar a nossa (nunca fica travado sem nome).
var onb_active := false
var onb_step := ""
var onb_cb := Callable()
var onb_note := ""
var onb_gname := ""
var onb_login := {}
var onb_timer: Timer
var name_edit_onb: LineEdit
var name_err_lbl: Label


func open_welcome(cb: Callable) -> void:
	onb_cb = cb
	onb_active = true
	onb_note = ""
	_onb_go("welcome")


func open_name_pick(cb: Callable) -> void:
	onb_cb = cb
	onb_active = true
	_onb_go("name")


func _onb_go(step: String) -> void:
	onb_step = step
	if onb_timer == null:
		onb_timer = Timer.new()
		onb_timer.wait_time = 1.0
		onb_timer.timeout.connect(_onb_watch)
		add_child(onb_timer)
	if onb_timer.is_stopped():
		onb_timer.start()
	match step:
		"welcome":
			_welcome_render()
		"wait":
			_wait_render()
		"login":
			_login_render()
		"name":
			_name_render()


# alguma janela (prêmio, aviso...) fechou a nossa: abre de novo quando a tela estiver livre
func _onb_watch() -> void:
	if not onb_active:
		onb_timer.stop()
		return
	if has_modal() or game.st != game.St.MENU or (truco_node != null and is_instance_valid(truco_node)):
		return
	if game.splash_node != null and is_instance_valid(game.splash_node):
		return
	_onb_go(onb_step)


func _welcome_render() -> void:
	var vb := _modal_box("BEM-VINDO AO SINUCOU!")
	(vb.get_child(0) as Label).add_theme_color_override("font_color", Color("f4c542"))
	var t := mk_lbl("Conecte sua conta Google: suas moedas, itens e nível ficam guardados\ne você nunca perde nada, nem se trocar de celular.", 20, Color(1, 1, 1, 0.9), 2)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var t2 := mk_lbl("Já jogava em outro celular? Escolha o mesmo Google e sua conta volta.", 17, Color("8dffb0"), 2)
	t2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t2)
	if onb_note != "":
		var nl := mk_lbl(onb_note, 17, Color("ffb36b"), 2)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vb.add_child(nl)
	var gb := mk_btn("G    CONTINUAR COM GOOGLE", 500, 70, Color("4285f4"), 25)
	gb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	gb.pressed.connect(func():
		onb_note = ""
		game.net.send_glink("auto")
		_onb_go("wait"))
	vb.add_child(gb)
	var sk := mk_btn("AGORA NÃO", 240, 48, GRAY, 18)
	sk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sk.pressed.connect(_onb_after_google)
	vb.add_child(sk)
	vb.add_child(mk_lbl("Dá para conectar depois em AJUSTES.", 14, Color(1, 1, 1, 0.45), 2))


func _wait_render() -> void:
	var vb := _modal_box("CONECTANDO COM O GOOGLE...")
	var t := mk_lbl("Escolha sua conta Google na janela que abriu e depois volte para o jogo.", 19, Color(1, 1, 1, 0.85), 2)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var dots := Control.new()
	dots.custom_minimum_size = Vector2(200, 40)
	dots.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dots.draw.connect(func():
		var tt := Time.get_ticks_msec() / 1000.0
		for i in 3:
			var a := 0.35 + 0.65 * maxf(0.0, sin(tt * 4.0 - i * 0.7))
			dots.draw_circle(Vector2(70 + i * 30, 20), 8, Color(0.36, 0.66, 1.0, a))
		dots.queue_redraw())
	vb.add_child(dots)
	var bk := mk_btn("VOLTAR", 220, 50, GRAY, 20)
	bk.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bk.pressed.connect(func():
		game.net.g_busy = false
		_onb_go("welcome"))
	vb.add_child(bk)


# resposta do Google durante as boas-vindas
func onb_glink(st: String, m: Dictionary) -> void:
	if not onb_active:
		return
	onb_gname = str(m.get("gname", onb_gname))
	match st:
		"linked":
			say("Google conectado ✓  " + str(m.get("msg", "")), 4.0)
			game.save["onb_done"] = true
			game.write_save()
			_onb_after_google()
		"login":
			if str(m.get("code", "")) == game.my_code():
				_onb_after_google()
				return
			onb_login = m
			_onb_go("login")
		_:
			onb_note = str(m.get("msg", "Não deu certo, tente de novo."))
			if onb_step == "wait" or onb_step == "welcome":
				_onb_go("welcome")


# esse Google já tem uma conta: entrar nela (traz moedas, itens e nível) ou seguir com a conta nova
func _login_render() -> void:
	var m := onb_login
	var vb := _modal_box("ACHAMOS SUA CONTA!")
	(vb.get_child(0) as Label).add_theme_color_override("font_color", Color("7dffa8"))
	var sv = m.get("save", {})
	var coins := int(float((sv as Dictionary).get("coins", 0))) if sv is Dictionary else 0
	var ed = m.get("eco", null)
	if ed is Dictionary:
		coins = int(float(ed.get("coins", coins)))
	var nm := str(m.get("name", ""))
	var t := mk_lbl("Esse Google já tem uma conta do Sinucou%s com %s moedas.\nQuer entrar nela? Suas moedas, itens e nível voltam." % [(" (" + nm + ")") if nm != "" else "", _milhar(coins)], 20, Color(1, 1, 1, 0.9), 2)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var eb := mk_btn("ENTRAR NA MINHA CONTA", 460, 66, GREEN, 24)
	eb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	eb.pressed.connect(func():
		game.save["onb_done"] = true
		var cd := str(m.get("code", ""))
		close_modal()
		game.apply_recovered(cd, str(m.get("tok", "")), sv if sv is Dictionary else {}, m.get("eco", null))
		game.save["onb_done"] = true
		game.write_save()
		refresh_top()
		say("Pronto! Você entrou na sua conta.", 4.0)
		_onb_after_google())
	vb.add_child(eb)
	var nb := mk_btn("COMEÇAR UMA CONTA NOVA", 360, 50, GRAY, 18)
	nb.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	nb.pressed.connect(_onb_after_google)
	vb.add_child(nb)


func _onb_after_google() -> void:
	game.save["onb_done"] = true
	game.write_save()
	if game.needs_name():
		_onb_go("name")
	else:
		_onb_finish()


# escolher o nome (obrigatório: ninguém fica como "Jogador")
func _name_render() -> void:
	var vb := _modal_box("ESCOLHA SEU NOME")
	(vb.get_child(0) as Label).add_theme_color_override("font_color", Color("f4c542"))
	# janela no alto da tela: o teclado do celular não cobre o campo
	var cc: Control = modal_layer.get_child(modal_layer.get_child_count() - 1)
	cc.set_anchors_preset(Control.PRESET_TOP_WIDE)
	cc.offset_top = 16
	cc.offset_bottom = 380
	var t := mk_lbl("É assim que os outros jogadores vão te ver no online, no ranking e nos amigos.", 18, Color(1, 1, 1, 0.85), 2)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(t)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(row)
	name_edit_onb = _edit("Seu nome (3 a 15 letras)", false, 15)
	name_edit_onb.custom_minimum_size = Vector2(380, 60)
	name_edit_onb.add_theme_font_size_override("font_size", 26)
	var pre := ""
	var cur := str(game.save.get("name", "")).strip_edges()
	if cur != "" and cur.to_lower() != "jogador":
		pre = cur
	elif onb_gname != "":
		var rx := RegEx.new()
		rx.compile("[^\\p{L}\\p{N} _.\\-]")
		pre = game.name_tidy(rx.sub(onb_gname, "", true)).left(15)
	name_edit_onb.text = pre
	name_edit_onb.text_submitted.connect(func(_t): _name_confirm())
	row.add_child(name_edit_onb)
	var ok := mk_btn("CONFIRMAR", 200, 60, GREEN, 22)
	ok.pressed.connect(_name_confirm)
	row.add_child(ok)
	name_err_lbl = mk_lbl("", 17, Color("ff8a7a"), 2)
	vb.add_child(name_err_lbl)


func _name_confirm() -> void:
	if name_edit_onb == null or not is_instance_valid(name_edit_onb):
		return
	var n: String = game.name_tidy(name_edit_onb.text)
	var why: String = game.name_problem(n)
	if why != "":
		name_err_lbl.text = why
		game.play("lose", 0.4)
		return
	game.save["name"] = n
	game.write_save()
	if game.net != null:
		game.net.send_hello()
	DisplayServer.virtual_keyboard_hide()
	refresh_top()
	say("Prazer, %s! Bom jogo!" % n, 3.0)
	_onb_finish()


func _onb_finish() -> void:
	onb_active = false
	onb_step = ""
	if onb_timer != null:
		onb_timer.stop()
	game.save["onb_done"] = true
	game.write_save()
	close_modal()
	var cb := onb_cb
	onb_cb = Callable()
	if cb.is_valid():
		cb.call_deferred()
