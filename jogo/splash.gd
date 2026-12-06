extends CanvasLayer
# Abertura animada da GoScripts.

const NAME_TXT := "GoScripts"
const TOTAL := 4.1

var game: Node2D
var t := 0.0
var root: Control
var bg: Control
var glow_c: Control
var logo_c: Control
var txt_c: Control
var logo_tex: Texture2D
var glow_tex: Texture2D
var font: Font
var parts: Array = []
var vw := 1280.0
var snd_p: AudioStreamPlayer
var logo_mat: ShaderMaterial
# carregamento: só começa a animação depois de preparar os gráficos (evita travadinha no texto)
var loading := true
var load_t := 0.0
var load_frames := 0
var warm: Control
var load_c: Control


func start(g: Node2D) -> void:
	game = g
	layer = 30
	font = ThemeDB.fallback_font
	logo_tex = load("res://assets/goscripts_logo.png")
	glow_tex = load("res://assets/goscripts_glow.png")
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(root)
	bg = _layer()
	bg.draw.connect(_draw_bg)
	glow_c = _layer()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow_c.material = add
	glow_c.draw.connect(_draw_glow)
	logo_c = _layer()
	logo_mat = ShaderMaterial.new()
	logo_mat.shader = load("res://shaders/logo_fx.gdshader")
	logo_c.material = logo_mat
	logo_c.draw.connect(_draw_logo)
	txt_c = _layer()
	txt_c.draw.connect(_draw_text)
	root.gui_input.connect(_on_input)
	if not game.bot and game.save.sfx:
		snd_p = AudioStreamPlayer.new()
		snd_p.stream = game.snd["intro"]
		add_child(snd_p)
		snd_p.play()
	for i in 46:
		parts.append({"x": randf(), "y": randf(), "s": randf_range(10.0, 40.0), "r": randf_range(1.5, 4.5), "p": randf() * TAU})
	_build_warmup()
	load_c = _layer()
	load_c.draw.connect(_draw_loading)
	if snd_p != null:
		snd_p.stop()


# desenha uma vez, quase invisível, tudo que tem shader pesado: o celular compila agora, no carregamento
func _build_warmup() -> void:
	warm = Control.new()
	warm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	warm.modulate.a = 0.02
	root.add_child(warm)
	root.move_child(warm, 0)
	# fica DENTRO da tela (atrás da tela de carregamento): fora da tela o Godot nem desenha e o shader
	# só compilaria no meio da partida, causando a "travadinha" da primeira vez
	var d := DirAccess.open("res://shaders")
	var names: Array = []
	if d != null:
		for fn in d.get_files():
			var base := fn.trim_suffix(".remap")
			if base.ends_with(".gdshader") and not names.has(base):
				names.append(base)
	var i := 0
	for fn in names:
		var r := ColorRect.new()
		r.size = Vector2(24, 24)
		r.position = Vector2(4 + (i % 20) * 26, 4 + (i / 20) * 26)
		var mt := ShaderMaterial.new()
		mt.shader = load("res://shaders/" + str(fn))
		r.material = mt
		warm.add_child(r)
		# o mesmo shader desenhado do jeito "em lote" (triângulos), que é como a partida usa
		var tri := Control.new()
		tri.position = r.position + Vector2(0, 60)
		tri.size = Vector2(24, 24)
		tri.material = mt
		tri.draw.connect(func():
			RenderingServer.canvas_item_add_triangle_array(tri.get_canvas_item(), PackedInt32Array([0, 1, 2]),
				PackedVector2Array([Vector2.ZERO, Vector2(20, 0), Vector2(0, 20)]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]),
				PackedVector2Array([Vector2.ZERO, Vector2(1, 0), Vector2(0, 1)])))
		warm.add_child(tri)
		i += 1
	var plain := Control.new()
	plain.position = Vector2(4, 120)
	plain.size = Vector2(24, 24)
	plain.draw.connect(func():
		RenderingServer.canvas_item_add_triangle_array(plain.get_canvas_item(), PackedInt32Array([0, 1, 2]),
			PackedVector2Array([Vector2.ZERO, Vector2(20, 0), Vector2(0, 20)]), PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE]))
		plain.draw_circle(Vector2(10, 10), 6, Color.WHITE)
		plain.draw_line(Vector2.ZERO, Vector2(20, 20), Color.WHITE, 3.0))
	warm.add_child(plain)
	# shader das figuras dos efeitos de vitória (compila agora, não na hora da comemoração)
	var SPR = load("res://wfx_sprites.gd")
	var sl = SPR.layer(warm, false)
	sl.node.position = Vector2(80, 120)
	sl.begin()
	sl.put(0, Vector2(10, 10), 0.0, 20.0, 20.0, Color.WHITE)
	sl.end()
	var tx := TextureRect.new()
	tx.texture = logo_tex
	tx.size = Vector2(32, 32)
	tx.position = Vector2(40, 120)
	warm.add_child(tx)
	var lb := Label.new()
	lb.text = NAME_TXT + " SINUCOU 0123456789 ÁÉÍÓÚÇÃÕ"
	lb.position = Vector2(4, 160)
	lb.add_theme_font_size_override("font_size", 64)
	warm.add_child(lb)


const TIPS := [
	"Dica: batida de raspão faz a branca desviar muito e a bola alvo sair fraca",
	"Dica: tacos melhores aumentam a linha da mira",
	"Dica: jogue online para subir no ranking da Temporada",
	"Dica: no truco, pedir truco na hora certa vale mais que boa carta",
	"Dica: gire a roleta todo dia para ganhar moedas e itens",
	"Dica: complete as missões do passe para liberar tacos exclusivos",
]
var _bg_tex: Texture2D
var _hero_s: Texture2D
var _hero_t: Texture2D


# tela de carregamento com arte (como os jogos grandes): enquanto ela aparece o celular prepara
# todos os gráficos, assim o menu e a partida não engasgam depois
func _draw_loading() -> void:
	if not loading and load_c.modulate.a <= 0.01:
		return
	var vh := 720.0
	if _bg_tex == null:
		_bg_tex = load("res://assets/menu_bg.jpg")
		_hero_s = load("res://assets/hero_sinuca.png")
		_hero_t = load("res://assets/hero_truco.png")
	var c := load_c
	var cx := vw / 2.0
	var ap := clampf(load_t / 0.35, 0.0, 1.0)  # entra suave
	c.draw_rect(Rect2(0, 0, vw, vh), Color("02050d"))
	if _bg_tex != null:
		var ts := _bg_tex.get_size()
		var sc := maxf(vw / ts.x, vh / ts.y) * (1.04 + 0.02 * sin(load_t * 0.6))
		var sz := ts * sc
		c.draw_texture_rect(_bg_tex, Rect2((vw - sz.x) / 2.0, (vh - sz.y) / 2.0, sz.x, sz.y), false, Color(1, 1, 1, ap))
	# luz central e escurecido nas bordas
	c.draw_circle(Vector2(cx, 300), 420, Color(0.15, 0.75, 0.55, 0.06 * ap))
	c.draw_polygon(PackedVector2Array([Vector2(0, vh * 0.55), Vector2(vw, vh * 0.55), Vector2(vw, vh), Vector2(0, vh)]),
		PackedColorArray([Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0, 0.01, 0.03, 0.85 * ap), Color(0, 0.01, 0.03, 0.85 * ap)]))
	# artes da sinuca e do truco, inclinadas e flutuando
	for k in 2:
		var tex: Texture2D = _hero_s if k == 0 else _hero_t
		if tex == null:
			continue
		var side := -1.0 if k == 0 else 1.0
		var ein := ease_out(clampf((load_t - 0.1 - k * 0.12) / 0.6, 0.0, 1.0))
		var pos := Vector2(cx + side * (vw * 0.26 + (1.0 - ein) * 160.0), 300.0 + sin(load_t * 1.4 + k * 2.0) * 6.0)
		var w := minf(vw * 0.26, 330.0)
		var h := w * 300.0 / 360.0
		c.draw_set_transform(pos, side * 0.09, Vector2.ONE)
		var r := Rect2(-w / 2.0, -h / 2.0, w, h)
		var col := Color("2fbf71") if k == 0 else Color("e5484d")
		var gl := StyleBoxFlat.new()
		gl.bg_color = Color(0, 0, 0, 0)
		gl.shadow_color = Color(col.r, col.g, col.b, 0.45 * ein)
		gl.shadow_size = 26
		gl.set_corner_radius_all(22)
		c.draw_style_box(gl, r)
		c.draw_texture_rect(tex, r, false, Color(1, 1, 1, ein))
		var bd := StyleBoxFlat.new()
		bd.bg_color = Color(0, 0, 0, 0)
		bd.border_color = Color(col.lightened(0.4).r, col.lightened(0.4).g, col.lightened(0.4).b, 0.8 * ein)
		bd.set_border_width_all(3)
		bd.set_corner_radius_all(18)
		c.draw_style_box(bd, r.grow(2))
		c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	# título
	var ty := 150.0
	var tin := ease_back(clampf((load_t - 0.05) / 0.5, 0.0, 1.0))
	c.draw_set_transform(Vector2(cx, ty), 0.0, Vector2.ONE * (0.6 + 0.4 * tin))
	c.draw_string(font, Vector2(-vw / 2.0, 10), "SINUCOU", HORIZONTAL_ALIGNMENT_CENTER, vw, 104, Color(0, 0, 0, 0.5 * ap))
	c.draw_string_outline(font, Vector2(-vw / 2.0, 0), "SINUCOU", HORIZONTAL_ALIGNMENT_CENTER, vw, 104, 18, Color(0.23, 0.14, 0.01, ap))
	c.draw_string_outline(font, Vector2(-vw / 2.0, 0), "SINUCOU", HORIZONTAL_ALIGNMENT_CENTER, vw, 104, 6, Color(1.0, 0.91, 0.63, ap))
	c.draw_string(font, Vector2(-vw / 2.0, 0), "SINUCOU", HORIZONTAL_ALIGNMENT_CENTER, vw, 104, Color(0.97, 0.76, 0.23, ap))
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	c.draw_string(font, Vector2(0, ty + 44), "S I N U C A   E   T R U C O", HORIZONTAL_ALIGNMENT_CENTER, vw, 22, Color(1, 1, 1, 0.8 * ap))
	# barra de progresso com brilho correndo
	var p := clampf(load_t / 1.8, 0.0, 0.97) if loading else 1.0
	var bw := minf(560.0, vw * 0.5)
	var br := Rect2(cx - bw / 2.0, vh - 118, bw, 14)
	var sb := StyleBoxFlat.new()
	sb.set_corner_radius_all(7)
	sb.bg_color = Color(1, 1, 1, 0.10)
	sb.border_color = Color(1, 1, 1, 0.18)
	sb.set_border_width_all(1)
	c.draw_style_box(sb, br.grow(2))
	if p > 0.02:
		var fr := Rect2(br.position, Vector2(br.size.x * p, br.size.y))
		var fsb := StyleBoxFlat.new()
		fsb.set_corner_radius_all(7)
		fsb.bg_color = Color("f7c33a")
		c.draw_style_box(fsb, fr)
		var hx := fr.position.x + fmod(load_t * 320.0, maxf(1.0, fr.size.x + 80.0)) - 40.0
		if hx > fr.position.x and hx < fr.end.x - 6:
			c.draw_rect(Rect2(hx, fr.position.y + 2, minf(30.0, fr.end.x - hx - 4), 4), Color(1, 1, 1, 0.45))
	c.draw_string(font, Vector2(br.position.x, br.position.y - 12), "Preparando mesas, tacos e efeitos...", HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(1, 1, 1, 0.75))
	c.draw_string(font, Vector2(br.position.x, br.position.y - 12), "%d%%" % int(p * 100.0), HORIZONTAL_ALIGNMENT_RIGHT, br.size.x, 17, Color("ffd35a"))
	var tip: String = TIPS[int(Time.get_unix_time_from_system() / 4.0 + randi_seed_tip) % TIPS.size()]
	c.draw_string(font, Vector2(0, br.end.y + 40), tip, HORIZONTAL_ALIGNMENT_CENTER, vw, 17, Color(1, 1, 1, 0.55))
	c.draw_string(font, Vector2(20, vh - 18), "GoScripts", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.35))


var randi_seed_tip := randi() % 6


func _layer() -> Control:
	var c := Control.new()
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(c)
	return c


func _on_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and t > 0.6 and not loading:
		t = maxf(t, TOTAL - 0.45)


func _process(delta: float) -> void:
	vw = get_viewport().get_visible_rect().size.x
	if loading:
		# espera alguns quadros lisos seguidos (gráficos prontos) ou no máximo 3 s
		load_t += minf(delta, 0.1)
		load_frames = load_frames + 1 if delta < 0.04 else 0
		load_c.queue_redraw()
		if (load_frames >= 12 and load_t > 1.8) or load_t > 4.5:
			loading = false
			warm.queue_free()
			load_c.queue_redraw()
			create_tween().tween_property(load_c, "modulate:a", 0.0, 0.4)
			if snd_p != null:
				snd_p.play()
		return
	# um quadro lento não faz a animação "pular"
	t += minf(delta, 1.0 / 30.0)
	vw = get_viewport().get_visible_rect().size.x
	if snd_p != null and t > TOTAL - 0.45:
		snd_p.volume_db = linear_to_db(maxf(0.001, (TOTAL - t) / 0.45))
	var fade := clampf((TOTAL - t) / 0.45, 0.0, 1.0)
	root.modulate.a = fade
	bg.queue_redraw()
	glow_c.queue_redraw()
	logo_c.queue_redraw()
	txt_c.queue_redraw()
	if t >= TOTAL:
		game.music_ok = true
		queue_free()


func ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - clampf(x, 0.0, 1.0), 3.0)


func ease_back(x: float) -> float:
	var c1 := 1.70158
	var c3 := c1 + 1.0
	var k := clampf(x, 0.0, 1.0) - 1.0
	return 1.0 + c3 * k * k * k + c1 * k * k


func logo_center() -> Vector2:
	return Vector2(vw / 2.0, 255.0 + sin(t * 1.9) * 3.0 * clampf(t - 1.0, 0.0, 1.0))


func logo_w() -> float:
	return minf(vw * 0.42, 440.0)


func _draw_bg() -> void:
	var vh := 720.0
	var top := Color("0a1c3a")
	var bot := Color("02050d")
	bg.draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(vw, 0), Vector2(vw, vh), Vector2(0, vh)]), PackedColorArray([top, top, bot, bot]))
	var c := logo_center()
	var a := clampf(t / 1.2, 0.0, 1.0)
	for k in 8:
		bg.draw_circle(c, 90.0 + k * 70.0 + sin(t * 1.6) * 8.0, Color(0.05, 0.5, 0.85, 0.03 * (1.0 - k / 8.0) * a))
	for p in parts:
		var y: float = fposmod(p.y * vh - t * p.s, vh + 20.0)
		var x: float = p.x * vw + sin(t * 0.8 + p.p) * 12.0
		var tw := 0.35 + 0.35 * sin(t * 2.0 + p.p)
		bg.draw_circle(Vector2(x, y), p.r, Color(0.2, 0.85, 1.0, tw * 0.5 * a))


func _draw_glow() -> void:
	var c0 := logo_center()
	# raios de luz girando atrás da logo
	var ra := clampf((t - 0.3) / 1.0, 0.0, 1.0) * 0.55
	for r in 12:
		var ang := t * 0.22 + r * TAU / 12.0
		var wd := 0.075 + 0.03 * sin(t * 1.3 + r)
		var len := 560.0
		var pa := PackedVector2Array([c0, c0 + Vector2.from_angle(ang - wd) * len, c0 + Vector2.from_angle(ang + wd) * len])
		var c_in := Color(0.2, 0.7, 1.0, 0.11 * ra)
		var c_out := Color(0.1, 0.4, 0.9, 0.0)
		glow_c.draw_polygon(pa, PackedColorArray([c_in, c_out, c_out]))
	# onda de choque no impacto
	var rk := (t - 1.0) / 0.9
	if rk > 0.0 and rk < 1.0:
		var rad := 30.0 + ease_out(rk) * 620.0
		glow_c.draw_arc(c0, rad, 0, TAU, 96, Color(0.4, 0.9, 1.0, 0.55 * (1.0 - rk)), 5.0 * (1.0 - rk) + 1.0)
		glow_c.draw_arc(c0, rad * 0.8, 0, TAU, 96, Color(0.2, 0.6, 1.0, 0.3 * (1.0 - rk)), 3.0)
		glow_c.draw_rect(Rect2(0, 0, vw, 720), Color(0.15, 0.5, 0.9, 0.1 * (1.0 - rk)), true)
	var s := logo_w() / 450.0
	var sz := Vector2(glow_tex.get_width(), glow_tex.get_height()) * s
	var a := clampf(t / 0.9, 0.0, 1.0) * (0.55 + 0.25 * sin(t * 3.0))
	var sc := 0.9 + 0.1 * ease_out(t / 1.0)
	glow_c.draw_texture_rect(glow_tex, Rect2(logo_center() - sz * sc / 2.0, sz * sc), false, Color(1, 1, 1, a))


func _draw_logo() -> void:
	var p := clampf(t / 1.0, 0.0, 1.0)
	var e := ease_out(p)
	var lw := logo_w()
	var lh := lw * float(logo_tex.get_height()) / float(logo_tex.get_width())
	var sc := 0.84 + 0.16 * ease_back(p)
	var sz := Vector2(lw, lh) * sc
	logo_mat.set_shader_parameter("reveal", e * 1.18)
	logo_mat.set_shader_parameter("alpha", clampf(t / 0.45, 0.0, 1.0))
	logo_mat.set_shader_parameter("shine", -0.4 + clampf((t - 1.9) / 1.0, 0.0, 1.0) * 2.0)
	logo_c.draw_texture_rect(logo_tex, Rect2(logo_center() - sz / 2.0, sz), false)


func _draw_text() -> void:
	var fs := 92
	var sp := 7.0
	var widths: Array = []
	var total := 0.0
	for ch in NAME_TXT:
		var w := font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		widths.append(w)
		total += w + sp
	total -= sp
	var x0 := vw / 2.0 - total / 2.0
	var base_y := 540.0
	var shine_x := lerpf(x0 - 120.0, x0 + total + 120.0, clampf((t - 2.15) / 0.9, 0.0, 1.0))
	var x := x0
	var n := NAME_TXT.length()
	for i in n:
		var ch := NAME_TXT[i]
		var st := 1.0 + i * 0.075
		var k := clampf((t - st) / 0.4, 0.0, 1.0)
		var w: float = widths[i]
		if k > 0.0:
			var sc := 0.55 + 0.45 * ease_back(k)
			var cx := x + w / 2.0
			var grad := float(i) / float(n - 1)
			var col := Color("19e3f6").lerp(Color("2a7be8"), grad)
			var br := smoothstep(90.0, 0.0, absf(cx - shine_x))
			col = col.lerp(Color.WHITE, br * 0.85)
			var pos := Vector2(cx - w * sc / 2.0, base_y + (1.0 - k) * 34.0)
			var fsz := int(fs * sc)
			txt_c.draw_string_outline(font, pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 16, Color(0.1, 0.7, 1.0, 0.16 * k))
			txt_c.draw_string_outline(font, pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 8, Color(0.1, 0.8, 1.0, 0.3 * k))
			txt_c.draw_string(font, pos, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(col, k))
		x += w + sp
	# linha de luz
	var lk := ease_out((t - 1.9) / 0.7)
	if lk > 0.0:
		var lw := 440.0 * lk
		var cy := 566.0
		txt_c.draw_rect(Rect2(vw / 2.0 - lw / 2.0, cy - 5, lw, 10), Color(0.1, 0.8, 1.0, 0.12), true)
		txt_c.draw_rect(Rect2(vw / 2.0 - lw / 2.0, cy - 1.5, lw, 3), Color(0.5, 0.95, 1.0, 0.9), true)
	# apresenta
	var ak := clampf((t - 2.2) / 0.6, 0.0, 1.0)
	if ak > 0.0:
		var word := "A P R E S E N T A"
		txt_c.draw_string(font, Vector2(vw / 2.0 - 400.0, 618.0), word, HORIZONTAL_ALIGNMENT_CENTER, 800, 24, Color(1, 1, 1, 0.7 * ak))
