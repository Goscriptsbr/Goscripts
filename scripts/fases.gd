class_name Fases
extends RefCounted
# x = baú, X = baú com corrente (2 golpes), o = terra. Metas: [cor, quantidade], [6, 0] baús, [7, 0] terra.

const LISTA = [
	{"k": 4, "moves": 11, "goals": [[0, 24]], "map": []},
	{"k": 4, "moves": 12, "goals": [[2, 26], [1, 26]], "map": []},
	{"k": 5, "moves": 18, "goals": [[6, 0]], "map": ["", "", "", "", "", "", "", "xxxxxxxx", "xxxxxxxx"]},
	{"k": 5, "moves": 13, "goals": [[7, 0], [4, 20]], "map": ["", "", "", "..oooo..", "..oooo..", "..oooo..", "..oooo.."]},
	{"k": 5, "moves": 17, "goals": [[6, 0], [0, 25]], "map": ["", "", "", "xx....xx", "xx....xx", "xx....xx", "xx....xx", "xx....xx"]},
	{"k": 5, "moves": 17, "goals": [[7, 0]], "map": ["oo....oo", "oo....oo", "", "", "...oo...", "", "", "oo....oo", "oo....oo"]},
	{"k": 5, "moves": 16, "goals": [[6, 0]], "map": ["", "", "..X..X..", "", ".X.XX.X.", "", "..X..X..", "", "xxxxxxxx"]},
	{"k": 5, "moves": 17, "goals": [[6, 0], [7, 0]], "map": ["", "", "", "x.oooo.x", "x.oooo.x", "x.oooo.x", "x.oooo.x", "x......x", "xxxxxxxx"]},
	{"k": 6, "moves": 19, "goals": [[3, 20], [5, 20], [1, 20]], "map": []},
	{"k": 5, "moves": 20, "goals": [[6, 0], [7, 0], [0, 20]], "map": ["", "", "o..XX..o", "o.X..X.o", "oX....Xo", "o.X..X.o", "o..XX..o", "", "xx.xx.xx"]},
]


static func fase(n):
	if n <= LISTA.size():
		return LISTA[n - 1]
	var r = RandomNumberGenerator.new()
	r.seed = n * 7919
	var tipo = n % 3
	var mapa = []
	var bau = 0
	var terra = 0
	for y in range(9):
		var a = ""
		var b = ""
		for x in range(4):
			var c = "."
			if y >= 2 and r.randf() < 0.32:
				c = "x"
				if tipo == 1 or (tipo == 2 and r.randf() < 0.5):
					c = "o"
			if c == "x":
				bau += 2
			elif c == "o":
				terra += 2
			a = a + c
			b = c + b
		mapa.append(a + b)
	var metas = []
	if terra > 0:
		metas.append([7, 0])
	if bau > 0:
		metas.append([6, 0])
	metas.append([r.randi_range(0, 4), 18 + (n % 5) * 2])
	return {"k": 5, "moves": 14 + (bau + terra) / 6, "goals": metas, "map": mapa}
