extends RefCounted
# "Pincel em lote": tem os mesmos comandos de desenho do Godot (círculo, linha, polígono, arco,
# retângulo, transformação), mas em vez de mandar cada um separado para a GPU, junta tudo e manda
# UM comando só no flush(). Usado nos efeitos de vitória (centenas de partículas por quadro).
var c: CanvasItem
var xf := Transform2D.IDENTITY
var _p := PackedVector2Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()


func _init(target: CanvasItem) -> void:
	c = target


func _tri(pts: PackedVector2Array, col: Color, idx: PackedInt32Array) -> void:
	var o := _p.size()
	for q in pts:
		_p.append(xf * q)
		_c.append(col)
	for k in idx:
		_i.append(o + k)


func _quad(a: Vector2, b: Vector2, col: Color, w: float) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.0001:
		return
	var n := Vector2(-d.y, d.x) / l * (maxf(w, 1.0) * 0.5)
	_tri(PackedVector2Array([a + n, b + n, b - n, a - n]), col, PackedInt32Array([0, 1, 2, 0, 2, 3]))


func draw_set_transform(pos: Vector2, rot: float = 0.0, scl: Vector2 = Vector2.ONE) -> void:
	xf = Transform2D(rot, scl, 0.0, pos)


func draw_circle(p: Vector2, r: float, col: Color, _filled: bool = true, _w: float = -1.0, _aa: bool = false) -> void:
	if r <= 0.0 or col.a <= 0.003:
		return
	var seg := clampi(int(r * 0.9), 8, 32)
	var pts := PackedVector2Array([p])
	var idx := PackedInt32Array()
	for k in seg:
		pts.append(p + Vector2.from_angle(TAU * float(k) / float(seg)) * r)
		idx.append_array([0, 1 + k, 1 + (k + 1) % seg])
	_tri(pts, col, idx)


func draw_line(a: Vector2, b: Vector2, col: Color, w: float = 1.0, _aa: bool = false) -> void:
	if col.a > 0.003:
		_quad(a, b, col, w)


func draw_polyline(pts: PackedVector2Array, col: Color, w: float = 1.0, _aa: bool = false) -> void:
	for k in pts.size() - 1:
		_quad(pts[k], pts[k + 1], col, w)


func draw_arc(p: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w: float = 1.0, _aa: bool = false) -> void:
	if col.a <= 0.003 or n < 1:
		return
	var prev := p + Vector2.from_angle(a0) * r
	for k in range(1, n + 1):
		var q := p + Vector2.from_angle(lerpf(a0, a1, float(k) / float(n))) * r
		_quad(prev, q, col, w)
		prev = q


func draw_rect(r: Rect2, col: Color, filled: bool = true, w: float = 1.0, _aa: bool = false) -> void:
	if col.a <= 0.003:
		return
	if filled:
		_tri(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col, PackedInt32Array([0, 1, 2, 0, 2, 3]))
	else:
		var q := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
		draw_polyline(q, col, w)


func draw_colored_polygon(pts: PackedVector2Array, col: Color, _uv: PackedVector2Array = PackedVector2Array(), _tex = null) -> void:
	if pts.size() < 3 or col.a <= 0.003:
		return
	var idx := Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		for k in range(1, pts.size() - 1):
			idx.append_array([0, k, k + 1])
	_tri(pts, col, idx)


func draw_polygon(pts: PackedVector2Array, cols: PackedColorArray, _uv: PackedVector2Array = PackedVector2Array(), _tex = null) -> void:
	if pts.size() < 3:
		return
	var idx := Geometry2D.triangulate_polygon(pts)
	if idx.is_empty():
		for k in range(1, pts.size() - 1):
			idx.append_array([0, k, k + 1])
	var o := _p.size()
	for k in pts.size():
		_p.append(xf * pts[k])
		_c.append(cols[k] if k < cols.size() else cols[cols.size() - 1])
	for k in idx:
		_i.append(o + k)


# texto não dá para juntar: manda o lote acumulado, desenha o texto na mesma posição e continua
func draw_string(font: Font, pos: Vector2, text: String, align: int = HORIZONTAL_ALIGNMENT_LEFT, width: float = -1.0, size: int = 16, col: Color = Color.WHITE) -> void:
	flush()
	c.draw_set_transform_matrix(xf)
	c.draw_string(font, pos, text, align, width, size, col)
	c.draw_set_transform_matrix(Transform2D.IDENTITY)


func flush() -> void:
	if not _i.is_empty():
		RenderingServer.canvas_item_add_triangle_array(c.get_canvas_item(), _i, _p, _c)
	_p = PackedVector2Array()
	_c = PackedColorArray()
	_i = PackedInt32Array()
