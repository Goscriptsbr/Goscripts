class_name Motor
extends RefCounted
# Regras do jogo, sem desenho. Peça: {id, t, s}; t = cor (0 a 5) ou -1 quando é poder.
# Poderes (s): h/v carrinho, b barril, p arara, m muiraquitã. Metas (w): 0 a 5 cor, 6 baú, 7 terra.

const W = 8
const H = 9
const N = 72
const BAU = 6
const TERRA = 7

var sorte
var k = 5
var moves = 0
var score = 0
var nid = 1
var box = []
var gr = []
var g = []
var goals = []


func _init(lv, semente):
	self.sorte = RandomNumberGenerator.new()
	self.sorte.seed = semente
	self.k = lv.k
	self.moves = lv.moves
	self.box = []
	self.gr = []
	self.g = []
	self.goals = []
	for i in range(N):
		self.box.append(0)
		self.gr.append(0)
		self.g.append(null)
	for y in range(lv.map.size()):
		var l = lv.map[y]
		for x in range(l.length()):
			var i = y * W + x
			if l[x] == "x":
				self.box[i] = 1
			elif l[x] == "X":
				self.box[i] = 2
			elif l[x] == "o":
				self.gr[i] = 1
	for m in lv.goals:
		var n = m[1]
		if m[0] == BAU:
			n = self.conta(self.box)
		elif m[0] == TERRA:
			n = self.conta(self.gr)
		self.goals.append({"w": m[0], "left": n})
	var ok = false
	while not ok:
		for i in range(N):
			if self.box[i] == 0:
				self.g[i] = self.nova("")
				while self.faz3(i):
					self.g[i] = self.nova("")
		ok = self.matches([]).some.size() == 0 and self.best() != null


func conta(a):
	var n = 0
	for v in a:
		if v > 0:
			n += 1
	return n


func dado(n):
	return self.sorte.randi_range(0, n - 1)


func nova(s):
	var p = {"id": self.nid, "t": -1, "s": s}
	if s == "":
		p.t = self.dado(self.k)
	self.nid += 1
	return p


func cor(i):
	var p = self.g[i]
	if p == null:
		return -1
	return p.t


func perto(i):
	var r = []
	if i % W > 0:
		r.append(i - 1)
	if i % W < W - 1:
		r.append(i + 1)
	if i >= W:
		r.append(i - W)
	if i < N - W:
		r.append(i + W)
	return r


func faz3(i):
	var t = self.cor(i)
	if t < 0:
		return false
	if i % W > 1 and self.cor(i - 1) == t and self.cor(i - 2) == t:
		return true
	return i >= 2 * W and self.cor(i - W) == t and self.cor(i - 2 * W) == t


func won():
	for m in self.goals:
		if m.left > 0:
			return false
	return self.goals.size() > 0


func trilhas(runs, inicio, passo, tam, dir):
	var a = 0
	while a < tam:
		var t = self.cor(inicio + a * passo)
		var b = a + 1
		while b < tam and t >= 0 and self.cor(inicio + b * passo) == t:
			b += 1
		if t >= 0 and b - a >= 3:
			var c = []
			for q in range(a, b):
				c.append(inicio + q * passo)
			runs.append({"dir": dir, "c": c})
		a = b


func nasce(c, pref):
	for i in pref:
		if c.has(i):
			return i
	return c[c.size() >> 1]


func poe(r, usado, i, s, c):
	for q in c:
		if usado.has(q):
			return
	for q in c:
		usado[q] = true
	r.make.append({"i": i, "s": s})


# Acha as combinações. pref = casas que o dedo mexeu, onde o poder nasce.
func matches(pref):
	var runs = []
	var r = {"some": {}, "make": []}
	var usado = {}
	for y in range(H):
		self.trilhas(runs, y * W, 1, W, "h")
	for x in range(W):
		self.trilhas(runs, x, W, H, "v")
	for u in runs:
		for i in u.c:
			r.some[i] = true
	for u in runs:
		if u.c.size() >= 5:
			self.poe(r, usado, self.nasce(u.c, pref), "m", u.c)
	for a in runs:
		if a.dir == "h":
			for b in runs:
				if b.dir == "v":
					for i in a.c:
						if b.c.has(i):
							self.poe(r, usado, i, "b", a.c + b.c)
	for u in runs:
		if u.c.size() == 4:
			var s = "h"
			if u.dir == "h":
				s = "v"
			self.poe(r, usado, self.nasce(u.c, pref), s, u.c)
	for i in range(N - W):
		if i % W < W - 1:
			var t = self.cor(i)
			if t >= 0 and self.cor(i + 1) == t and self.cor(i + W) == t and self.cor(i + W + 1) == t:
				var q = [i, i + 1, i + W, i + W + 1]
				var livre = true
				for j in q:
					if usado.has(j):
						livre = false
				if livre:
					for j in q:
						r.some[j] = true
					self.poe(r, usado, self.nasce(q, pref), "p", q)
	return r


func falta(w):
	for m in self.goals:
		if m.w == w and m.left > 0:
			return true
	return false


func alvo(fora):
	var top = 0
	var c = []
	for i in range(N):
		if fora.has(i):
			continue
		var v = 0
		if self.box[i] > 0:
			v = 2
			if self.falta(BAU):
				v = 5
		elif self.g[i] != null and self.g[i].s == "":
			v = 1
			if self.gr[i] > 0 and self.falta(TERRA):
				v = 5
			elif self.falta(self.g[i].t):
				v = 4
		if v > top:
			top = v
			c = []
		if v > 0 and v == top:
			c.append(i)
	if c.size() == 0:
		return -1
	return c[self.dado(c.size())]


func comum():
	var n = []
	for i in range(self.k):
		n.append(0)
	for i in range(N):
		if self.cor(i) >= 0:
			n[self.cor(i)] += 1
	var m = 0
	for i in range(self.k):
		if n[i] > n[m]:
			m = i
	return m


func fere(e, i, d):
	if self.box[i] > 0 and not e.hit.has(i):
		e.hit[i] = true
		self.box[i] -= 1
		e.ev.box.append({"i": i, "d": d, "left": self.box[i]})


func mata(e, i, d):
	if i < 0 or i >= N:
		return
	if self.box[i] > 0 or e.hit.has(i):
		self.fere(e, i, d)
		return
	var p = self.g[i]
	if p == null or e.dead.has(i):
		return
	e.dead[i] = d
	if p.s != "":
		e.q.append({"s": p.s, "i": i, "d": d})


func conta_meta(w):
	for m in self.goals:
		if m.w == w and m.left > 0:
			m.left -= 1


# Um passo: limpa, dispara poderes em cadeia e devolve o que animar (d = atraso em ms).
func blast(limpa, nascem, acoes, gastas, mult):
	var ev = {"rem": [], "box": [], "fx": [], "make": [], "gr": []}
	var e = {"ev": ev, "dead": {}, "hit": {}, "q": acoes.duplicate()}
	var mirados = {}
	for i in gastas:
		e.dead[i] = 0
	for i in limpa:
		self.mata(e, i, 0)
		for j in self.perto(i):
			self.fere(e, j, 0)
	while e.q.size() > 0:
		var a = e.q.pop_front()
		var i = a.i
		var d = a.get("d", 0)
		var r = a.get("r", 2)
		var leva = a.get("leva", "")
		var y = i / W
		var x = i % W
		var f = {"s": a.s, "i": i, "d": d, "r": r, "to": -1, "hits": []}
		ev.fx.append(f)
		if a.s == "h":
			for c in range(W):
				self.mata(e, y * W + c, d + absi(c - x) * 28)
		elif a.s == "v":
			for l in range(H):
				self.mata(e, l * W + x, d + absi(l - y) * 28)
		elif a.s == "b":
			for l in range(maxi(0, y - r), mini(H - 1, y + r) + 1):
				for c in range(maxi(0, x - r), mini(W - 1, x + r) + 1):
					self.mata(e, l * W + c, d + 40 + 25 * maxi(absi(l - y), absi(c - x)))
		elif a.s == "p":
			for j in self.perto(i):
				self.mata(e, j, d)
			var fora = mirados.duplicate()
			for j in e.dead:
				fora[j] = true
			var to = self.alvo(fora)
			f.to = to
			if to >= 0:
				mirados[to] = true
				self.mata(e, to, d + 420)
				if leva != "":
					e.q.append({"s": leva, "i": to, "d": d + 420})
		elif a.s == "m":
			var c = a.get("t", -1)
			if c < 0:
				c = self.comum()
			var n = 0
			for j in range(N):
				if self.cor(j) == c and not e.dead.has(j):
					var dd = d + 120 + 30 * n
					n += 1
					f.hits.append(j)
					self.mata(e, j, dd)
					if leva != "":
						var s = leva
						if leva == "h" or leva == "v":
							s = "h"
							if n % 2 == 0:
								s = "v"
						e.q.append({"s": s, "i": j, "d": dd + 150})
	for i in e.dead:
		var p = self.g[i]
		if p == null:
			continue
		ev.rem.append({"i": i, "d": e.dead[i], "id": p.id, "t": p.t})
		self.score += 10 * mult
		if p.t >= 0:
			self.conta_meta(p.t)
		if self.gr[i] > 0:
			self.gr[i] = 0
			ev.gr.append({"i": i, "d": e.dead[i]})
			self.conta_meta(TERRA)
			self.score += 20
		self.g[i] = null
	for b in ev.box:
		self.score += 25
		if b.left == 0:
			self.conta_meta(BAU)
	for m in nascem:
		if self.g[m.i] == null and self.box[m.i] == 0:
			self.g[m.i] = self.nova(m.s)
			self.score += 50
			ev.make.append({"i": m.i, "p": self.g[m.i]})
	return ev


func fall():
	var saida = []
	for x in range(W):
		var livres = []
		var ps = []
		for q in range(H):
			var y = H - 1 - q
			if self.box[y * W + x] == 0:
				livres.append(y)
				if self.g[y * W + x] != null:
					ps.append([y, self.g[y * W + x]])
		var novas = 0
		for n in range(livres.size()):
			var de = 0
			var p = null
			if n < ps.size():
				de = ps[n][0]
				p = ps[n][1]
			else:
				novas += 1
				de = -novas
				p = self.nova("")
			self.g[livres[n] * W + x] = p
			if de != livres[n]:
				saida.append({"p": p, "x": x, "from": de, "to": livres[n]})
	return saida


# Jogada do dedo: devolve o primeiro passo, ou null quando não vale.
func swap(a, b):
	var pa = self.g[a]
	var pb = self.g[b]
	if pa == null or pb == null or not self.perto(a).has(b):
		return null
	self.g[a] = pb
	self.g[b] = pa
	var m = self.matches([b, a])
	if pa.s != "" and pb.s != "":
		return self.blast({}, [], self.combo(pa.s, pb.s, b), [a, b], 1)
	if pa.s != "":
		return self.blast(m.some, m.make, [{"s": pa.s, "i": b, "t": pb.t}], [b], 1)
	if pb.s != "":
		return self.blast(m.some, m.make, [{"s": pb.s, "i": a, "t": pa.t}], [a], 1)
	if m.some.size() == 0:
		self.g[a] = pa
		self.g[b] = pb
		return null
	return self.blast(m.some, m.make, [], [], 1)


func tap(i):
	var p = self.g[i]
	if p == null or p.s == "":
		return null
	return self.blast({}, [], [{"s": p.s, "i": i}], [i], 1)


func combo(s, z, b):
	var la = s == "h" or s == "v"
	var lb = z == "h" or z == "v"
	if s == "m" and z == "m":
		return [{"s": "b", "i": b, "r": 9}]
	if s == "m":
		return [{"s": "m", "i": b, "leva": z}]
	if z == "m":
		return [{"s": "m", "i": b, "leva": s}]
	if s == "p" and z == "p":
		return [{"s": "p", "i": b, "d": 0}, {"s": "p", "i": b, "d": 90}, {"s": "p", "i": b, "d": 180}]
	if s == "p":
		return [{"s": "p", "i": b, "leva": z}]
	if z == "p":
		return [{"s": "p", "i": b, "leva": s}]
	if s == "b" and z == "b":
		return [{"s": "b", "i": b, "r": 4}]
	if la and lb:
		return [{"s": "h", "i": b}, {"s": "v", "i": b}]
	var r = []
	for q in range(-1, 2):
		if b / W + q >= 0 and b / W + q < H:
			r.append({"s": "h", "i": b + q * W})
		if b % W + q >= 0 and b % W + q < W:
			r.append({"s": "v", "i": b + q})
	return r


func proximo(mult):
	var m = self.matches([])
	if m.some.size() == 0:
		return null
	return self.blast(m.some, m.make, [], [], mult)


# Melhor jogada: serve para a dica e para o robô que testa as fases.
func best():
	var top = null
	for a in range(N):
		for lado in range(2):
			var b = a + 1
			if lado == 1:
				b = a + W
			elif a % W == W - 1:
				continue
			if b >= N:
				continue
			var pa = self.g[a]
			var pb = self.g[b]
			if pa == null or pb == null:
				continue
			var v = 0
			if pa.s != "" and pb.s != "":
				v = 40
			elif pa.s == "m" or pb.s == "m":
				v = 20
			elif pa.s != "" or pb.s != "":
				v = 11
			elif pa.t != pb.t:
				self.g[a] = pb
				self.g[b] = pa
				# só procura tudo se uma das duas casas combinou
				if self.toca(a) or self.toca(b):
					var m = self.matches([b, a])
					v = m.make.size() * 6
					for i in m.some:
						v += 1
						if self.falta(self.cor(i)):
							v += 2
						if self.gr[i] > 0:
							v += 3
						for j in self.perto(i):
							if self.box[j] > 0:
								v += 3
				self.g[a] = pa
				self.g[b] = pb
			if v > 0 and (top == null or v > top.v):
				top = {"v": v, "a": a, "b": b}
	return top


func toca(i):
	var t = self.cor(i)
	if t < 0:
		return false
	var x = i % W
	var y = i / W
	var e = self.anda(i, t, -1, x)
	var d = self.anda(i, t, 1, W - 1 - x)
	var c = self.anda(i, t, -W, y)
	var f = self.anda(i, t, W, H - 1 - y)
	if e + d >= 2 or c + f >= 2:
		return true
	for q in [[-1, -W, e, c], [1, -W, d, c], [-1, W, e, f], [1, W, d, f]]:
		if q[2] > 0 and q[3] > 0 and self.cor(i + q[0] + q[1]) == t:
			return true
	return false


func anda(i, t, passo, maximo):
	var n = 0
	while n < maximo and self.cor(i + passo * (n + 1)) == t:
		n += 1
	return n


func soltas():
	var r = []
	for i in range(N):
		if self.g[i] != null and self.g[i].s == "":
			r.append(i)
	return r


func shuffle():
	var c = self.soltas()
	for vez in range(400):
		for q in range(c.size() - 1, 0, -1):
			var j = self.dado(q + 1)
			var tmp = self.g[c[q]]
			self.g[c[q]] = self.g[c[j]]
			self.g[c[j]] = tmp
		if vez > 200:
			for i in c:
				self.g[i].t = self.dado(self.k)
		if self.matches([]).some.size() == 0 and self.best() != null:
			return true
	return false


# Jogadas que sobraram viram carrinhos no fim da fase.
func rush():
	var c = self.soltas()
	var a = []
	for n in range(mini(self.moves, 8)):
		if c.size() == 0:
			break
		var q = self.dado(c.size())
		var s = "h"
		if self.dado(2) == 0:
			s = "v"
		a.append({"s": s, "i": c[q], "d": n * 130})
		c.remove_at(q)
	self.moves = 0
	if a.size() == 0:
		return null
	return self.blast({}, [], a, [], 3)
