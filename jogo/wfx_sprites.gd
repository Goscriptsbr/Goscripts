extends RefCounted
# Desenho rápido dos efeitos de vitória: cada figura (confete, carta, bola, presente, moeda...)
# é desenhada UMA vez numa folha de figuras (atlas) e depois, a cada quadro, a placa de vídeo
# só carimba as figuras nas posições certas (MultiMesh = 1 comando para centenas de figuras).
# Antes cada figura era montada ponto por ponto no processador todo quadro — era isso que travava
# celular fraco nas comemorações (cartas do truco, bolas, bolhas, presentes de Natal).

const CS := 96 # tamanho de cada célula da folha
const U := 44.0 # "raio" padrão das figuras dentro da célula
const COLS := 9
const ROWS := 8

enum { C_RECT, C_DOT, C_GLOW, C_HEART, C_STAR, C_COIN, C_PETAL, C_STREAK, C_TWINKLE, C_BUBBLE, C_SNOW }
const C_GEM := 11 # 5 cores
const C_GIFT := 16 # 5 cores
const C_BALL := 21 # bolas 1..15 (21 = bola 1)
const C_CARD := 36 # 4 naipes x 7 valores
const C_BACK := 64

const GEM_COLS := [Color("9fe3ff"), Color("ffffff"), Color("ff9ae0"), Color("b48cff"), Color("7affd0")]
const GIFT_COLS := [Color("e8343c"), Color("2fae5a"), Color("3bb0ff"), Color("ffd34a"), Color("b04aff")]
const BALL_COLS := [Color("f2c21b"), Color("1f4fbf"), Color("d0281f"), Color("5a2a8a"), Color("f07a1a"), Color("1e8a3c"), Color("7a1c1c"), Color("111111")]
const CARD_RANKS := [7, 3, 9, 8, 6, 5, 4] # A 7 3 2 K J Q (índices do cards.gd)

const SHADER := """
shader_type canvas_item;
render_mode blend_premul_alpha;
varying vec4 tint;
void vertex() {
	tint = COLOR;
	UV = INSTANCE_CUSTOM.xy + UV * INSTANCE_CUSTOM.zw;
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	COLOR = vec4(t.rgb * tint.rgb * tint.a, t.a * tint.a);
}
"""

static var atlas: Texture2D = null
static var _baking := false
static var _mesh: ArrayMesh = null
static var _mat: ShaderMaterial = null


# ---------------------------------------------------------------- folha de figuras (feita 1 vez)
static func bake(host: Node) -> void:
	if atlas != null or _baking or host == null or not host.is_inside_tree():
		return
	if DisplayServer.get_name() == "headless":
		return
	_baking = true
	var vp := SubViewport.new()
	vp.size = Vector2i(COLS * CS, ROWS * CS)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cv := Control.new()
	cv.size = Vector2(vp.size)
	cv.draw.connect(func(): _bake_draw(cv))
	vp.add_child(cv)
	host.add_child(vp)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img: Image = vp.get_texture().get_image() if is_instance_valid(vp) else null
	if is_instance_valid(vp):
		vp.queue_free()
	if img != null and not img.is_empty():
		atlas = ImageTexture.create_from_image(img)
	_baking = false


static func _cell_center(i: int) -> Vector2:
	return Vector2((i % COLS) * CS + CS / 2.0, (i / COLS) * CS + CS / 2.0)


static func _bake_draw(c: Control) -> void:
	var o: Vector2
	# retângulo (confete, neon, troféu)
	o = _cell_center(C_RECT)
	c.draw_rect(Rect2(o - Vector2(U, U), Vector2(U, U) * 2.0), Color.WHITE)
	# bolinha
	c.draw_circle(_cell_center(C_DOT), U, Color.WHITE, true, -1.0, true)
	# brilho suave (vários círculos transparentes = degradê)
	o = _cell_center(C_GLOW)
	for k in 14:
		c.draw_circle(o, U * (1.0 - float(k) / 14.0), Color(1, 1, 1, 0.075), true, -1.0, true)
	# coração
	o = _cell_center(C_HEART)
	var hp := PackedVector2Array()
	for j in 40:
		var tt := float(j) / 40.0 * TAU
		hp.append(o + Vector2(16.0 * pow(sin(tt), 3), -(13.0 * cos(tt) - 5.0 * cos(2 * tt) - 2.0 * cos(3 * tt) - cos(4 * tt))) * U / 17.0 - Vector2(0, U * 0.15))
	c.draw_colored_polygon(hp, Color.WHITE)
	# estrela de 4 pontas
	o = _cell_center(C_STAR)
	var st := PackedVector2Array()
	for j in 8:
		st.append(o + Vector2.from_angle(float(j) * TAU / 8.0) * (U if j % 2 == 0 else U * 0.25))
	c.draw_colored_polygon(st, Color.WHITE)
	# moeda
	o = _cell_center(C_COIN)
	c.draw_circle(o, U, Color("b07d12"), true, -1.0, true)
	c.draw_circle(o, U * 0.82, Color("f6c945"), true, -1.0, true)
	c.draw_arc(o, U * 0.6, 0, TAU, 40, Color("b07d12"), 4.0, true)
	c.draw_circle(o + Vector2(-U * 0.3, -U * 0.32), U * 0.14, Color(1, 1, 0.9, 0.7), true, -1.0, true)
	# pétala
	o = _cell_center(C_PETAL)
	c.draw_colored_polygon(PackedVector2Array([o + Vector2(-U, 0), o + Vector2(-U * 0.3, -U * 0.55), o + Vector2(U * 0.6, -U * 0.4), o + Vector2(U, 0), o + Vector2(U * 0.6, U * 0.4), o + Vector2(-U * 0.3, U * 0.55)]), Color.WHITE)
	c.draw_line(o + Vector2(-U * 0.8, 0), o + Vector2(U * 0.7, 0), Color(0.85, 0.85, 0.85), 2.0)
	# rastro (transparente atrás, forte na frente) — ocupa 88 x 16
	o = _cell_center(C_STREAK)
	c.draw_polygon(PackedVector2Array([o + Vector2(-U, -8), o + Vector2(U, -8), o + Vector2(U, 8), o + Vector2(-U, 8)]),
		PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]))
	# brilho em cruz
	o = _cell_center(C_TWINKLE)
	c.draw_line(o - Vector2(U, 0), o + Vector2(U, 0), Color.WHITE, 3.0, true)
	c.draw_line(o - Vector2(0, U), o + Vector2(0, U), Color.WHITE, 3.0, true)
	c.draw_circle(o, U * 0.24, Color.WHITE, true, -1.0, true)
	# bolha de sabão
	o = _cell_center(C_BUBBLE)
	c.draw_circle(o, U, Color(1, 1, 1, 0.13), true, -1.0, true)
	c.draw_arc(o, U - 2.0, 0, TAU, 48, Color(1, 1, 1, 0.85), 4.0, true)
	c.draw_arc(o, U * 0.8, -2.4, -1.4, 14, Color(1, 1, 1, 0.9), 5.0, true)
	c.draw_circle(o + Vector2(-0.4, -0.45) * U, U * 0.12, Color(1, 1, 1, 0.95), true, -1.0, true)
	# floco de neve
	o = _cell_center(C_SNOW)
	c.draw_circle(o, U, Color(1, 1, 1, 0.15), true, -1.0, true)
	c.draw_circle(o, U / 1.8, Color(1, 1, 1, 0.9), true, -1.0, true)
	# diamantes (5 cores)
	for g in 5:
		o = _cell_center(C_GEM + g)
		var dc: Color = GEM_COLS[g]
		var ds := U
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-ds, -ds * 0.3), o + Vector2(-ds * 0.55, -ds * 0.75), o + Vector2(ds * 0.55, -ds * 0.75), o + Vector2(ds, -ds * 0.3)]), dc.lightened(0.35))
		c.draw_colored_polygon(PackedVector2Array([o + Vector2(-ds, -ds * 0.3), o + Vector2(ds, -ds * 0.3), o + Vector2(0, ds)]), dc)
		c.draw_line(o + Vector2(-ds * 0.3, -ds * 0.3), o + Vector2(0, ds), Color(1, 1, 1, 0.5), 2.0)
		c.draw_line(o + Vector2(ds * 0.3, -ds * 0.3), o + Vector2(0, ds), Color(1, 1, 1, 0.5), 2.0)
		c.draw_line(o + Vector2(-ds * 0.55, -ds * 0.75), o + Vector2(-ds * 0.3, -ds * 0.3), Color(1, 1, 1, 0.4), 2.0)
		c.draw_line(o + Vector2(ds * 0.55, -ds * 0.75), o + Vector2(ds * 0.3, -ds * 0.3), Color(1, 1, 1, 0.4), 2.0)
	# presentes (5 cores) — gs = 30 cabe na célula com o laço
	for g in 5:
		o = _cell_center(C_GIFT + g) + Vector2(0, 6)
		var gc: Color = GIFT_COLS[g]
		var gs := 30.0
		var gold := Color(1.0, 0.85, 0.3)
		c.draw_rect(Rect2(o + Vector2(-gs, -gs * 0.8), Vector2(gs * 2.0, gs * 1.6)), gc)
		c.draw_rect(Rect2(o + Vector2(-gs, gs * 0.4), Vector2(gs * 2.0, gs * 0.4)), gc.darkened(0.18))
		c.draw_rect(Rect2(o + Vector2(-gs * 1.1, -gs * 1.05), Vector2(gs * 2.2, gs * 0.4)), gc.darkened(0.2))
		c.draw_rect(Rect2(o + Vector2(-gs * 0.16, -gs * 1.05), Vector2(gs * 0.32, gs * 1.85)), gold)
		c.draw_arc(o + Vector2(-gs * 0.3, -gs * 1.15), gs * 0.3, PI * 0.2, PI * 1.8, 14, gold, 4.0, true)
		c.draw_arc(o + Vector2(gs * 0.3, -gs * 1.15), gs * 0.3, -PI * 0.8, PI * 0.8, 14, gold, 4.0, true)
		c.draw_rect(Rect2(o + Vector2(-gs * 0.9, -gs * 0.7), Vector2(gs * 0.5, gs * 0.18)), Color(1, 1, 1, 0.25))
	# bolas de sinuca 1..15 com número
	var fnt: Font = ThemeDB.fallback_font
	for n in range(1, 16):
		o = _cell_center(C_BALL + n - 1)
		var bc: Color = BALL_COLS[(n - 1) % 8]
		if n > 8:
			c.draw_circle(o, U, Color(0.97, 0.97, 0.95), true, -1.0, true)
			var band := PackedVector2Array()
			var a0 := asin(0.55)
			for j in 13:
				band.append(o + Vector2.from_angle(lerpf(-a0, a0, float(j) / 12.0)) * U)
			for j in 13:
				band.append(o + Vector2.from_angle(PI + lerpf(-a0, a0, float(j) / 12.0)) * U)
			c.draw_colored_polygon(band, bc)
		else:
			c.draw_circle(o, U, bc, true, -1.0, true)
		c.draw_circle(o, U * 0.45, Color.WHITE, true, -1.0, true)
		var fs := int(U * 0.55)
		c.draw_string(fnt, o + Vector2(-U * 0.45, fs * 0.36), str(n), HORIZONTAL_ALIGNMENT_CENTER, U * 0.9, fs, Color(0.05, 0.05, 0.05))
		c.draw_arc(o, U - 1.0, 0, TAU, 48, Color(0, 0, 0, 0.25), 2.0, true)
	# cartas do truco (as mesmas do jogo) e o verso
	var CD = load("res://cards.gd")
	var sty: Dictionary = CD.style("classico")
	var cr := Rect2(-U * 0.7, -U, U * 1.4, U * 2.0)
	for s in 4:
		for j in 7:
			o = _cell_center(C_CARD + s * 7 + j)
			CD.draw_face(c, Rect2(o + cr.position, cr.size), {"s": s, "r": CARD_RANKS[j]}, sty, false, false)
	o = _cell_center(C_BACK)
	CD.draw_back(c, Rect2(o + cr.position, cr.size), sty)


# ---------------------------------------------------------------- camada que carimba as figuras
class Layer:
	var mm: MultiMesh
	var node: MultiMeshInstance2D
	var buf := PackedFloat32Array()
	var cap := 0
	var n := 0

	var cw := 1.0
	var ch := 1.0
	var cols := 1

	func _init(parent: CanvasItem, behind: bool, tex: Texture2D, mesh: Mesh, mat: Material, ncols: int, nrows: int) -> void:
		mm = MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_2D
		mm.use_colors = true
		mm.use_custom_data = true
		# área fixa grande: sem isso o Godot às vezes calcula a área das figuras só com as primeiras
		# partículas e depois "corta" as outras (a comemoração ficava invisível em alguns aparelhos)
		mm.custom_aabb = AABB(Vector3(-20000, -20000, -1), Vector3(40000, 40000, 2))
		mm.mesh = mesh
		node = MultiMeshInstance2D.new()
		node.multimesh = mm
		node.texture = tex
		node.material = mat
		node.show_behind_parent = behind
		parent.add_child(node)
		cols = ncols
		cw = 1.0 / float(ncols)
		ch = 1.0 / float(nrows)

	func begin() -> void:
		n = 0

	# carimba a célula `cell` em p, girada `rot`, com largura w e altura h (pixels da célula inteira)
	func put(cell: int, p: Vector2, rot: float, w: float, h: float, col: Color) -> void:
		if col.a <= 0.004 or w <= 0.01 or h <= 0.01:
			return
		if n >= cap:
			cap = maxi(64, cap * 2)
			buf.resize(cap * 16)
		var cs := cos(rot)
		var sn := sin(rot)
		var i := n * 16
		buf[i] = cs * w
		buf[i + 1] = -sn * h
		buf[i + 2] = 0.0
		buf[i + 3] = p.x
		buf[i + 4] = sn * w
		buf[i + 5] = cs * h
		buf[i + 6] = 0.0
		buf[i + 7] = p.y
		buf[i + 8] = col.r
		buf[i + 9] = col.g
		buf[i + 10] = col.b
		buf[i + 11] = col.a
		buf[i + 12] = float(cell % cols) * cw
		buf[i + 13] = float(cell / cols) * ch
		buf[i + 14] = cw
		buf[i + 15] = ch
		n += 1

	func end() -> void:
		if mm.instance_count != cap:
			mm.instance_count = cap
		if cap > 0:
			RenderingServer.multimesh_set_buffer(mm.get_rid(), buf)
		mm.visible_instance_count = n


static func _quad() -> ArrayMesh:
	if _mesh == null:
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)])
		arr[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
		arr[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_mesh = ArrayMesh.new()
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return _mesh


static func _material() -> ShaderMaterial:
	if _mat == null:
		var sh := Shader.new()
		sh.code = SHADER
		_mat = ShaderMaterial.new()
		_mat.shader = sh
	return _mat


# cria uma camada de figuras dentro de `parent` (behind = desenha atrás do que o parent desenha)
static func layer(parent: CanvasItem, behind: bool) -> Layer:
	return Layer.new(parent, behind, atlas, _quad(), _material(), COLS, ROWS)


static func R(r: float) -> float:
	return r * CS / U
