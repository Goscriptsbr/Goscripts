extends Control
# Truco Paulista (baralho de 40 cartas, vira e manilhas) contra a IA GoScripts.
# Modos: 1 contra 1, ou 2 contra 2 (você + parceiro IA contra duas IAs).

const RANKS := ["4", "5", "6", "7", "Q", "J", "K", "A", "2", "3"]
const SUIT_NAMES := ["Ouros", "Espadas", "Copas", "Paus"]
const STEP := {1: 3, 3: 6, 6: 9, 9: 12}
const CALL := {3: "TRUCO!", 6: "SEIS!", 9: "NOVE!", 12: "DOZE!"}

var game: Node2D
var ui: CanvasLayer
var n := 2
var hands: Array = []
var plays: Array = []           # jogadas da rodada atual: {seat, c, hid}
var last_plays: Array = []      # rodada anterior (mostrada pequena)
var results: Array = []         # por rodada: 0, 1 ou -1 (empate)
var vira: Dictionary = {}
var value := 1
var last_raiser := -1
var pending := 0
var asker := -1
var turn := 0
var starter := 0
var dealer := 0
var score := [0, 0]
var quedas := [0, 0]           # melhor de 3 quedas (cada queda vai até 12)
var seat_peer := {}             # online (anfitrião): assento -> peer
var peer_seat := {}
var nview := 0                   # online (convidado): meu assento no anfitrião
var phase := "idle"
var ferro := false
var onze := -1
var hidden_next := false
var bubbles: Array = []
var msg := ""
var msg_t := 0.0
var t := 0.0
var sim := false
var winner := -1
var busy := false
var face_tex := {}
# online: "" = contra IA, "host" = anfitrião (roda as regras), "guest" = convidado (só mostra e manda ações)
var netmode := ""
var _drop_done := false
var _dbg_last := -1
var names := ["Você", "Adversário"]
var snap_t := 0.0
var beat_t := 0.0
var bw_last := -1
var last_snap := ""
var last_snaps := {}
var bub_id := 0
var seen_bub := 0
var over_shown := false
var prompt_key := ""
var round_win := -2
var queda_win := -1
var auto_t := 0.0
var auto_done := false
# tutorial: a primeira mão vem "arrumada" para ensinar (vira 4, você com o Zap) e a IA não pede truco
var tut := false
var played_all: Array = []      # cartas já jogadas nesta mão (para a IA contar o que ainda pode sair)
var fold_by := -1               # 2x2: quem pediu para correr (o parceiro decide: DEIXA COMIGO ou CORRE TAMBÉM)
var mate_p := -1.0              # 2x2 contra IA: o que o seu parceiro acha da mão quando pedem truco
var btn_corre: Button
# sinais do truco (2x2): só o parceiro vê. Zap = piscada, Copas = sobrancelha, Espada = boca torta,
# Ouros = língua, 3 = três dedos, fraco = cara feia
const SIG := {"zap": ["Zap", "piscou"], "copas": ["Copas", "levantou a sobrancelha"], "espada": ["Espada", "entortou a boca"],
	"ouros": ["Ouros", "mostrou a língua"], "tres": ["Tenho 3", "mostrou 3 dedos"], "fraco": ["Tô fraco", "fez cara feia"]}
const SIG_ORDER := ["zap", "copas", "espada", "ouros", "tres", "fraco"]
var sigs: Array = []            # sinais na tela: {from, k, t, id}
var sig_of: Dictionary = {}     # nesta mão: assento -> sinal que mandou ao parceiro
var sig_caught: Dictionary = {} # IA adversária que pegou o sinal: assento da IA -> {quem fez: sinal}
var sig_id := 0
var seen_sig := 0
var sig_sent := 0               # quantos sinais eu mandei nesta mão
var btn_sig: Button
var rng_ai := RandomNumberGenerator.new()
var tut_hand := 0

var btn_truco: Button
var btn_enc: Button
var btn_exit: Button
var modal: PanelContainer
var modal_box: VBoxContainer


func setup(g: Node2D, players: int, simulate: bool = false, role: String = "", info: Dictionary = {}) -> void:
	rng_ai.randomize()
	game = g
	n = players
	sim = simulate
	netmode = role
	if role != "":
		names = info.get("names", [str(game.my_name()), "Adversário"])
		seat_peer = info.get("peers", {})
		for k in seat_peer.keys():
			peer_seat[int(seat_peer[k])] = int(k)
	if not sim:
		ui = g.ui
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_STOP
		_build_ui()
	score = [0, 0]
	quedas = [0, 0]
	dealer = randi() % n
	if tut:
		dealer = n - 1   # você começa
	# aposta contra a IA (no online já foi descontada quando a partida foi montada)
	if role == "" and not sim and not tut:
		game.bet_begin(mini(int(game.save.get("bet_tr", 0)), TR_AI_MAX))
	if netmode == "guest":
		phase = "wait"
		say("Conectado! Esperando o anfitrião dar as cartas...")
		return
	new_hand()


const TR_AI_MAX := 100


func is_remote(seat: int) -> bool:
	return netmode == "host" and seat_peer.has(seat)


func team_has_remote(tm: int) -> bool:
	for k in seat_peer.keys():
		if int(k) % 2 == tm:
			return true
	return false


func remote_of_team(tm: int) -> int:
	for k in seat_peer.keys():
		if int(k) % 2 == tm:
			return int(k)
	return -1


func seat_dropped(peer: int) -> void:
	# convidado saiu: o assento dele passa para a IA e o jogo continua
	if not peer_seat.has(peer):
		return
	var st: int = peer_seat[peer]
	peer_seat.erase(peer)
	seat_peer.erase(st)
	say("%s saiu. A IA GoScripts assume o lugar." % str(names[st]))
	names[st] = "IA GoScripts"
	if phase == "play" and turn == st:
		_next()
	elif phase == "respond" and 1 - asker == st % 2 and not team_has_remote(st % 2) and st % 2 != 0:
		_later(0.6, _ai_respond)
	elif phase == "onze" and onze == st % 2 and onze != 0 and not team_has_remote(onze):
		_later(0.6, _ai_onze)
	elif phase == "foldask" and (fold_by + 2) % n == st:
		_later(0.6, _ai_foldask)
	elif phase == "foldask" and fold_by == st:
		fold_by = -1
		phase = "play"
		_next()


# simulação IA x IA (testes): roda até alguém fazer 12
func run_sim() -> void:
	var guard := 0
	while not queue.is_empty() and guard < 100000:
		var f: Callable = queue.pop_front()
		f.call()
		guard += 1


# ---------------------------------------------------------------- cartas
func team(seat: int) -> int:
	return seat % 2


func manilha_rank() -> int:
	return (int(vira.r) + 1) % 10


func power(c: Dictionary) -> int:
	if int(c.r) == manilha_rank():
		return 100 + int(c.s)
	return int(c.r)


func is_manilha(c: Dictionary) -> bool:
	return int(c.r) == manilha_rank()


func new_deck() -> Array:
	var d: Array = []
	for s in 4:
		for r in 10:
			d.append({"r": r, "s": s})
	d.shuffle()
	return d


# ---------------------------------------------------------------- fluxo
func new_hand() -> void:
	var deck := new_deck()
	hands = []
	for i in n:
		hands.append([deck.pop_back(), deck.pop_back(), deck.pop_back()])
	vira = deck.pop_back()
	if tut and tut_hand == 0:
		vira = {"r": 0, "s": 1}                                   # vira: 4 de espadas -> manilha é o 5
		hands[0] = [{"r": 9, "s": 2}, {"r": 1, "s": 3}, {"r": 3, "s": 0}]   # 3 de copas, ZAP (5 de paus), 7 de ouros
		hands[1] = [{"r": 0, "s": 3}, {"r": 4, "s": 0}, {"r": 5, "s": 3}]   # 4, Q, J (fracas)
		if n == 4:
			hands[2] = [{"r": 2, "s": 1}, {"r": 6, "s": 2}, {"r": 7, "s": 0}]
			hands[3] = [{"r": 2, "s": 3}, {"r": 4, "s": 2}, {"r": 6, "s": 1}]
	if tut:
		tut_hand += 1
	value = 1
	last_raiser = -1
	pending = 0
	results = []
	plays = []
	last_plays = []
	hidden_next = false
	ferro = false
	onze = -1
	played_all = []
	fold_by = -1
	mate_p = -1.0
	sig_of = {}
	sig_caught = {}
	sig_sent = 0
	if not sim and n == 4 and not tut and netmode != "guest":
		_later(1.4, _ai_signals)
	starter = (dealer + 1) % n
	turn = starter
	phase = "play"
	if score[0] == 11 and score[1] == 11:
		ferro = true
		say("MÃO DE FERRO! Todo mundo joga no escuro.")
	elif score[0] == 11 or score[1] == 11:
		onze = 0 if score[0] == 11 else 1
		phase = "onze"
		if onze == 0 and not sim:
			_show_onze()
			return
		if team_has_remote(onze):
			return
		_later(0.9, _ai_onze)
		return
	_next()


func _next_queda() -> void:
	score = [0, 0]
	queda_win = -1
	dealer = (dealer + 1) % n
	new_hand()


func _ai_onze() -> void:
	# mão de 11: jogar vale 3, correr dá 1. Compensa jogar com mais de ~1/3 de chance (a IA vê as cartas do parceiro)
	var p := 0.0
	for s2 in n:
		if team(s2) == onze:
			p = maxf(p, win_chance(s2))
	if p >= 0.4 + rng_ai.randf_range(-0.04, 0.04):
		value = 3
		phase = "play"
		say("%s %s a MÃO DE 11 (vale 3)." % [team_name(onze), _v(onze, "aceitou", "aceitaram")])
		_next()
	else:
		say("%s %s da MÃO DE 11." % [team_name(onze), _v(onze, "correu", "correram")])
		end_hand(1 - onze, 1)


func _next() -> void:
	if phase != "play":
		return
	_refresh()
	if (turn == 0 and not sim) or is_remote(turn):
		return
	_later(0.75 if not sim else 0.0, _ai_turn)


func play_card(seat: int, idx: int, hid: bool) -> void:
	if phase != "play" or seat != turn:
		return
	var h: Array = hands[seat]
	if idx < 0 or idx >= h.size():
		return
	game.play("card", 0.8)
	var c: Dictionary = h[idx]
	h.remove_at(idx)
	var really_hidden := hid and results.size() >= 1
	plays.append({"seat": seat, "c": c, "hid": really_hidden or ferro, "show": not really_hidden})
	played_all.append({"seat": seat, "c": c, "hid": really_hidden or ferro})
	if not sim:
		game.play("click", 0.9)
	hidden_next = false
	turn = (turn + 1) % n
	if plays.size() == n:
		phase = "resolve"
		_refresh()
		_later(1.1 if not sim else 0.0, _resolve_round)
	else:
		_next()


func _resolve_round() -> void:
	var best := -1
	var best_seat := -1
	var tie := false
	for p in plays:
		var pw: int = -1 if (p.hid and not ferro) else power(p.c)
		if pw > best:
			best = pw
			best_seat = p.seat
			tie = false
		elif pw == best and pw >= 0 and team(p.seat) != team(best_seat):
			tie = true
	var r: int = -1 if tie else team(best_seat)
	results.append(r)
	# mostra as cartas abertas e quem ganhou a rodada antes de recolher
	round_win = -1 if tie else best_seat
	phase = "showround"
	say("Rodada empatou (amarrou)!" if tie else "%s fez a rodada." % seat_name(best_seat))
	msg_who = -1 if tie else best_seat
	_refresh()
	_later(2.2 if not sim else 0.0, _finish_round.bind(tie, best_seat))


func _finish_round(tie: bool, best_seat: int) -> void:
	for p in plays:
		p.show = true
	last_plays = plays
	plays = []
	round_win = -2
	var hw := hand_winner()
	if hw != -2:
		if hw == -1:
			say("Empatou tudo! Ninguém marca.")
			end_hand(-1, 0)
		else:
			end_hand(hw, value)
		return
	if not tie:
		starter = best_seat
	turn = starter
	phase = "play"
	_next()


# -2 = continua; -1 = ninguém; 0/1 = time vencedor
func hand_winner() -> int:
	var k := results.size()
	if k == 0:
		return -2
	var r1: int = results[0]
	if k == 1:
		return -2
	var r2: int = results[1]
	if r1 == -1:
		if r2 != -1:
			return r2
		if k == 2:
			return -2
		return results[2]
	if r2 == r1 or r2 == -1:
		return r1
	if k == 2:
		return -2
	var r3: int = results[2]
	return r1 if r3 == -1 else r3


func end_hand(tm: int, pts: int) -> void:
	phase = "handend"
	_close_modal()
	if tm >= 0:
		score[tm] = mini(12, score[tm] + pts)
		var verbo := "ganhamos" if (tm == 0 and netmode == "") else ("ganharam" if (netmode == "" or n == 4) else "ganhou")
		say("%s %s %d tento%s!" % [team_name(tm), verbo, pts, "" if pts == 1 else "s"] if not sim else "")
		if not sim:
			game.play("pocket" if tm == 0 else "rail", 0.7)
	_refresh()
	if score[0] >= 12 or score[1] >= 12:
		var qw := 0 if score[0] >= 12 else 1
		quedas[qw] += 1
		if quedas[qw] >= (1 if OS.get_cmdline_user_args().has("--oneq") else 2):
			winner = qw
			phase = "over"
			if not sim:
				_later(1.2, _show_over)
			return
		# acabou uma queda: mostra e começa a próxima
		phase = "queda"
		queda_win = qw
		say("%s %s a %dª QUEDA!  (%d x %d)" % [team_name(qw), "venceu" if (qw == 1 or netmode != "") else "vencemos", quedas[0] + quedas[1], quedas[0], quedas[1]] if not sim else "")
		_refresh()
		_later(3.0 if not sim else 0.0, _next_queda)
		return
	dealer = (dealer + 1) % n
	_later(1.8 if not sim else 0.0, new_hand)


# ---------------------------------------------------------------- truco
func can_raise(seat: int) -> bool:
	return phase == "play" and turn == seat and value < 12 and last_raiser != team(seat) and onze == -1 and not ferro


func ask(seat: int) -> void:
	if not can_raise(seat):
		return
	asker = team(seat)
	pending = STEP[value]
	phase = "respond"
	bubble(seat, CALL[pending])
	if not sim:
		game.play("shot", 0.8)
	_refresh()
	var resp := 1 - asker
	if resp == 0 and not sim:
		_show_respond()
	elif team_has_remote(resp):
		pass
	else:
		_later(1.0 if not sim else 0.0, _ai_respond)


func respond(choice: String) -> void:
	if phase != "respond":
		return
	_close_modal()
	var resp_team := 1 - asker
	var who := _speaker(resp_team)
	# 2x2 contra a IA: você quis correr, mas o parceiro tem carta boa -> ele segura
	if choice == "corre" and resp_team == 0 and n == 4 and netmode == "" and not sim and mate_p >= accept_need(0) + 0.12:
		bubble(2, "DEIXA COMIGO!")
		say("Seu parceiro tem carta boa: DEIXA COMIGO! Ele aceitou.")
		choice = "aceita"
		who = 2
	if choice == "corre":
		bubble(who, "CORRO!")
		say("%s %s." % [team_name(resp_team), _v(resp_team, "correu", "correram")])
		end_hand(asker, value)
		return
	value = pending
	last_raiser = asker
	if choice == "aumenta" and value < 12:
		bubble(who, CALL[STEP[value]])
		asker = resp_team
		pending = STEP[value]
		if not sim:
			game.play("shot", 0.8)
		_refresh()
		if 1 - asker == 0 and not sim:
			_show_respond()
		elif team_has_remote(1 - asker):
			pass
		else:
			_later(1.0 if not sim else 0.0, _ai_respond)
		return
	bubble(who, "DESCE!" if value == 3 else "VAMO!")
	say("Valendo %d tentos." % value)
	phase = "play"
	_next()


func _speaker(tm: int) -> int:
	if turn % 2 == tm:
		return turn
	return (turn + 1) % n


func _ai_respond() -> void:
	if phase != "respond":
		return
	if tut:
		respond("aceita")
		return
	var tm := 1 - asker
	var ai_seats: Array = []
	for s2 in n:
		if team(s2) == tm and not is_remote(s2) and not (s2 == 0 and not sim):
			ai_seats.append(s2)
	if ai_seats.is_empty():
		return
	var best_seat: int = ai_seats[0]
	var worst_seat: int = ai_seats[0]
	var pb := -1.0
	var pw := 2.0
	for s2 in ai_seats:
		var p2 := win_chance(s2, true)
		if p2 > pb:
			pb = p2
			best_seat = s2
		if p2 < pw:
			pw = p2
			worst_seat = s2
	var need := accept_need(tm)
	if pb >= need + 0.32 and pending < 12 and randf() < 0.55:
		respond("aumenta")
	elif pb >= need:
		# 2x2: um queria correr e o outro tem carta boa -> "DEIXA COMIGO!"
		if ai_seats.size() == 2 and pw < need and not sim:
			bubble(worst_seat, "VAMOS CORRER?")
			_later(0.7, func():
				if phase == "respond":
					bubble(best_seat, "DEIXA COMIGO!")
					respond("aceita"))
			return
		respond("aceita")
	else:
		respond("corre")


# ---------------------------------------------------------------- IA
func card_score(c: Dictionary) -> float:
	if is_manilha(c):
		return 1.0 + 0.1 * float(c.s)
	return float(c.r) / 10.0


func team_strength(tm: int) -> float:
	# força das cartas que restam do time (2x2: a IA só "sabe" das próprias)
	var best := 0.0
	var second := 0.0
	for seat in n:
		if team(seat) != tm:
			continue
		for c in hands[seat]:
			var s := card_score(c)
			if s > best:
				second = best
				best = s
			elif s > second:
				second = s
	var won := 0.0
	for r in results:
		if r == tm:
			won += 0.35
		elif r == 1 - tm:
			won -= 0.35
	return best + second * 0.6 + won


func _ai_turn() -> void:
	if phase != "play" or (turn == 0 and not sim) or is_remote(turn):
		return
	var seat := turn
	if can_raise(seat) and not tut:
		var p := win_chance(seat)
		var chance := 0.0
		if p > 0.8:
			chance = 0.75
		elif p > 0.65:
			chance = 0.4
		elif p > 0.5:
			chance = 0.12
		elif p < 0.25:
			chance = 0.05   # blefe de vez em quando (com mão ruim, para não ficar previsível)
		# não pede se aumentar a mão só ajuda o outro time a fechar o jogo
		if score[1 - team(seat)] + STEP[value] >= 12 and p < 0.7:
			chance *= 0.3
		if randf() < chance:
			ask(seat)
			return
	var idx := choose_card(seat)
	var hid := false
	if results.size() >= 1 and plays.size() > 0:
		var h: Array = hands[seat]
		if power(h[idx]) < _table_best_opp(seat) and randf() < 0.25:
			hid = true
	play_card(seat, idx, hid)


func _table_best_opp(seat: int) -> int:
	var b := -1
	for p in plays:
		if team(p.seat) != team(seat) and not p.hid:
			b = maxi(b, power(p.c))
	return b


func choose_card(seat: int) -> int:
	var h: Array = hands[seat]
	var order: Array = range(h.size())
	order.sort_custom(func(a, b): return power(h[a]) < power(h[b]))
	if plays.is_empty():
		if results.is_empty():
			# o parceiro tem manilha (sinal): sai com a mais fraca e deixa ele fazer
			if n == 4 and sig_of.has((seat + 2) % n) and _sig_card(str(sig_of[(seat + 2) % n])).size() > 0:
				return order[0]
			return order[order.size() / 2] if h.size() == 3 else order[0]
		if results[results.size() - 1] == team(seat):
			return order[order.size() - 1]
		return order[order.size() - 1]
	# 1ª rodada, o parceiro avisou que tem manilha e ainda vai jogar: deixa a rodada com ele
	if n == 4 and results.is_empty() and sig_of.has((seat + 2) % n) and _sig_card(str(sig_of[(seat + 2) % n])).size() > 0:
		var mate_played := false
		for p in plays:
			if int(p.seat) == (seat + 2) % n:
				mate_played = true
		if not mate_played:
			return order[0]
	var best_opp := _table_best_opp(seat)
	var best_mine := -1
	for p in plays:
		if team(p.seat) == team(seat) and not p.hid:
			best_mine = maxi(best_mine, power(p.c))
	if best_mine > best_opp and plays.size() == n - 1:
		return order[0]
	for i in order:
		if power(h[i]) > best_opp:
			return i
	return order[0]


# ---------------------------------------------------------------- texto
func team_name(tm: int) -> String:
	if netmode != "":
		if n == 4:
			return "%s e %s" % [str(names[tm]), str(names[tm + 2])]
		return str(names[tm])
	return "NÓS" if tm == 0 else "ELES"


# concordância: "ELES correram", "NÓS corremos", "Fulano correu"
func _v(tm: int, sing: String, plur: String) -> String:
	if netmode == "" and tm == 0:
		return plur.replace("ram", "mos")
	if netmode == "" or n == 4:
		return plur
	return sing


func seat_name(seat: int) -> String:
	if netmode != "":
		return "Você" if seat == 0 else str(names[seat])
	if seat == 0:
		return "Você"
	if n == 4 and seat == 2:
		return "Parceiro"
	return "IA %d" % (1 if seat == 1 else 2) if n == 4 else "IA GoScripts"


# mensagem "fulano fez a rodada": no online cada celular tem que ver do seu ponto de vista
# (antes o adversário recebia o texto do anfitrião: "Você fez a rodada." mesmo tendo perdido)
var msg_who := -1


func _msg_for(v: int) -> String:
	if msg_t <= 0.0:
		return ""
	if msg_who >= 0 and msg_who < names.size():
		return "%s fez a rodada." % ("Você" if msg_who == v else str(names[msg_who]))
	return msg


func say(s: String) -> void:
	if s == "":
		return
	msg_who = -1
	msg = s
	msg_t = 3.2


func bubble(seat: int, s: String) -> void:
	bub_id += 1
	bubbles.append({"seat": seat, "txt": s, "t": 0.0, "id": bub_id})


var queue: Array = []


func _later(sec: float, f: Callable) -> void:
	if sim:
		queue.append(f)
		return
	# timer filho: se sair do truco, ele some junto e nada roda depois
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = maxf(sec, 0.01)
	add_child(tm)
	tm.timeout.connect(func():
		tm.queue_free()
		f.call())
	tm.start()


# ---------------------------------------------------------------- interface
func _build_ui() -> void:
	# cartas: cada uma é um nó que só se redesenha quando muda (antes todas as cartas eram desenhadas
	# de novo a cada quadro — era a parte mais pesada do truco em celular fraco). Ordem dos nós = ordem
	# na tela: monte, vira, adversários, rodada anterior, mesa, minha mão. Por cima vem a camada "over"
	# (balões, avisos) e depois os botões e janelas.
	cards_root = Control.new()
	cards_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cards_root)
	for slot in _slot_order():
		var v := Control.new()
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.visible = false
		v.set_meta("k", "")
		v.draw.connect(_cv_draw.bind(v))
		cards_root.add_child(v)
		_cv[slot] = v
	over = Control.new()
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.draw.connect(_draw_over)
	add_child(over)
	btn_truco = ui.mk_btn("TRUCO!", 190, 70, Color("c0392b"), 32)
	btn_truco.pressed.connect(act_ask)
	add_child(btn_truco)
	btn_sig = ui.mk_btn("SINAL", 150, 52, Color("2c3e66"), 22)
	btn_sig.pressed.connect(_sig_picker)
	add_child(btn_sig)
	btn_corre = ui.mk_btn("CORRER", 190, 52, Color("4a2a30"), 22)
	btn_corre.pressed.connect(_ask_fold)
	add_child(btn_corre)
	btn_enc = ui.mk_btn("ENCOBERTA", 190, 52, Color("3b4556"), 20)
	btn_enc.pressed.connect(func():
		hidden_next = not hidden_next
		_refresh())
	add_child(btn_enc)
	btn_exit = ui.mk_btn("SAIR", 120, 50, Color("3b4556"), 22)
	btn_exit.pressed.connect(on_back)
	add_child(btn_exit)
	modal = PanelContainer.new()
	modal.add_theme_stylebox_override("panel", ui.sbox(Color(0.02, 0.05, 0.09, 0.95), 26, Color("f4c542"), 3, 16))
	modal.visible = false
	add_child(modal)
	modal_box = VBoxContainer.new()
	modal_box.add_theme_constant_override("separation", 12)
	modal_box.alignment = BoxContainer.ALIGNMENT_CENTER
	modal.add_child(ui.margin(modal_box, 22))


func _layout() -> void:
	var w := size.x
	var h := size.y
	btn_truco.position = Vector2(w - 220, h - 200)
	btn_corre.position = Vector2(w - 220, h - 266)
	btn_sig.position = Vector2(24, h - 300)
	btn_enc.position = Vector2(w - 220, h - 118)
	btn_exit.position = Vector2(w - 140, 16)
	modal.position = (size - modal.size) / 2.0


func _refresh() -> void:
	if sim:
		return
	var my_turn := phase == "play" and turn == 0
	btn_truco.visible = can_raise(0)
	btn_corre.visible = can_fold(0)
	btn_sig.visible = n == 4 and not tut and phase == "play" and sig_sent < 3 and hands.size() > 0 and (hands[0] as Array).size() > 0
	if value < 12:
		btn_truco.text = CALL[STEP[value]]
	btn_enc.visible = my_turn and results.size() >= 1 and not ferro
	btn_enc.text = "ENCOBERTA: SIM" if hidden_next else "ENCOBERTA"
	btn_enc.add_theme_stylebox_override("normal", ui.sbox(Color("8e44ad") if hidden_next else Color("3b4556"), 20, Color(1, 1, 1, 0.4), 3, 8))
	queue_redraw()


func _close_modal() -> void:
	if modal != null:
		modal.visible = false


func _modal(title: String, sub: String, buttons: Array, extra: Control = null) -> void:
	for c in modal_box.get_children():
		c.queue_free()
	modal_box.add_child(ui.mk_lbl(title, 40, Color("f4c542"), 8))
	if sub != "":
		modal_box.add_child(ui.mk_lbl(sub, 20, Color(1, 1, 1, 0.85), 3))
	if extra != null:
		modal_box.add_child(extra)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	modal_box.add_child(row)
	for b in buttons:
		var tx := str(b[0])
		var bt: Button = ui.mk_btn(tx, maxi(200, tx.length() * 17 + 44), 66, b[1], 26 if tx.length() <= 10 else 23)
		bt.pressed.connect(b[2])
		row.add_child(bt)
	modal.visible = true
	modal.reset_size()
	_layout.call_deferred()


func _show_respond() -> void:
	var sub := "Se aceitar, vale %d. Se correr, %s leva %d." % [pending, team_name(asker), value]
	var ok_txt := "ACEITAR"
	var run_txt := "CORRER"
	# 2x2 contra a IA: o parceiro fala o que acha da mão dele antes de você decidir
	if n == 4 and netmode == "" and asker == 1 and not tut:
		mate_p = win_chance(2, true)
		var need := accept_need(0)
		var op := ""
		if mate_p >= need + 0.25:
			op = "TÔ FORTE! ACEITA!"
		elif mate_p >= need + 0.12:
			op = "DÁ PRA IR!"
		elif mate_p >= need - 0.05:
			op = "TÔ MAIS OU MENOS..."
		else:
			op = "TÔ FRACO... CORRE?"
			ok_txt = "DEIXA COMIGO!"
			run_txt = "CORRE TAMBÉM"
		bubble(2, op)
		sub = "Seu parceiro: \"%s\"\n%s" % [op, sub]
	var bs: Array = [[ok_txt, Color("1fa85a"), func(): act_respond("aceita")], [run_txt, Color("3b4556"), func(): act_respond("corre")]]
	if pending < 12:
		bs.append([CALL[STEP[pending]], Color("c0392b"), func(): act_respond("aumenta")])
	_modal("%s pediu %s" % [team_name(asker), CALL[pending]], sub, bs)


# ---------------------------------------------------------------- CORRER da mão (na sua vez)
# 1x1: o time entrega a mão (o outro leva o que ela vale). 2x2: quem quer correr pergunta ao parceiro,
# que decide: DEIXA COMIGO (a mão continua) ou CORRE TAMBÉM (entrega a mão).
func can_fold(seat: int) -> bool:
	return phase == "play" and turn == seat and not tut and hands.size() > seat and (hands[seat] as Array).size() > 0


func _ask_fold() -> void:
	if not can_fold(0):
		return
	var sub := "%s leva %d tento%s." % [team_name(1), value, "" if value == 1 else "s"]
	if n == 4:
		sub = "Seu parceiro decide: DEIXA COMIGO (continua) ou CORRE TAMBÉM.\nSe correrem, " + sub
	_modal("CORRER DA MÃO?", sub, [["CORRER", Color("c0392b"), act_fold], ["CONTINUAR", Color("3b4556"), _close_modal]])


func act_fold() -> void:
	if net_paused():
		return
	_close_modal()
	if netmode == "guest":
		game.net.send_tact({"a": "fold"})
		return
	fold_request(0)


func fold_request(seat: int) -> void:
	if not can_fold(seat):
		return
	var tm := team(seat)
	if n == 2:
		bubble(seat, "CORRO!")
		say("%s %s da mão." % [team_name(tm), _v(tm, "correu", "correram")])
		end_hand(1 - tm, value)
		return
	var mate := (seat + 2) % n
	bubble(seat, "VAMOS CORRER?")
	if not sim:
		game.play("click", 0.9)
	fold_by = seat
	phase = "foldask"
	_refresh()
	if mate == 0 and not sim:
		_show_foldask()
	elif is_remote(mate):
		pass
	else:
		_later(1.1 if not sim else 0.0, _ai_foldask)


# parceiro IA: segura se a mão dele ainda dá jogo (sabe que você está fraco)
func _ai_foldask() -> void:
	if phase != "foldask":
		return
	var mate := (fold_by + 2) % n
	var p := win_chance(mate, false, true)
	var need := 0.42
	if score[1 - team(mate)] + value >= 12:
		need = 0.3   # correr agora entrega o jogo: vale arriscar
	fold_answer(mate, "deixa" if p >= need + rng_ai.randf_range(-0.03, 0.03) else "corre")


func _show_foldask() -> void:
	_modal("SEU PARCEIRO QUER CORRER", "Se você tem carta boa, segure a mão. Se correrem, %s leva %d." % [team_name(1), value],
		[["DEIXA COMIGO!", Color("1fa85a"), act_foldr.bind("deixa")], ["CORRE TAMBÉM", Color("c0392b"), act_foldr.bind("corre")]])


func act_foldr(c: String) -> void:
	if net_paused():
		return
	_close_modal()
	if netmode == "guest":
		game.net.send_tact({"a": "foldr", "c": c})
		return
	fold_answer(0, c)


func fold_answer(seat: int, c: String) -> void:
	if phase != "foldask" or seat != (fold_by + 2) % n:
		return
	_close_modal()
	var tm := team(seat)
	if c == "deixa":
		bubble(seat, "DEIXA COMIGO!")
		say("%s segurou: DEIXA COMIGO! A mão continua." % seat_name(seat))
		fold_by = -1
		phase = "play"
		_next()
	else:
		bubble(seat, "CORRE TAMBÉM!")
		say("%s %s da mão." % [team_name(tm), _v(tm, "correu", "correram")])
		fold_by = -1
		end_hand(1 - tm, value)


# ---------------------------------------------------------------- IA: chance de ganhar a mão
# Sorteia as cartas que a IA não vê (só sabe a própria mão, a vira e o que já foi jogado aberto)
# e joga o resto da mão várias vezes. opp_forte: quem pediu truco costuma ter carta boa;
# parceiro_fraco: o parceiro pediu para correr, então a mão dele deve ser ruim.
func accept_need(tm: int) -> float:
	# compensa aceitar quando p*vale - (1-p)*vale > -o que já vale  ->  p > (pendente - valor) / (2*pendente)
	var need := float(pending - value) / float(2 * maxi(1, pending))
	if score[1 - tm] + pending >= 12 and score[1 - tm] + value < 12:
		need += 0.12   # perder aqui entrega o jogo
	if score[tm] + pending >= 12:
		need -= 0.05   # ganhar aqui fecha o jogo
	if score[1 - tm] + value >= 12:
		need = 0.0     # correr já perde o jogo: aceita sempre
	return clampf(need + rng_ai.randf_range(-0.04, 0.04), 0.0, 0.9)


func win_chance(seat: int, opp_forte := false, parceiro_fraco := false, samples := 120) -> float:
	if hands.size() <= seat:
		return 0.5
	var tm := team(seat)
	var known := {}
	known["%d_%d" % [int(vira.r), int(vira.s)]] = true
	for c in hands[seat]:
		known["%d_%d" % [int(c.r), int(c.s)]] = true
	for pa in played_all:
		if not pa.hid or int(pa.seat) == seat:
			known["%d_%d" % [int(pa.c.r), int(pa.c.s)]] = true
	var pool: Array = []
	for s3 in 4:
		for r3 in 10:
			if not known.has("%d_%d" % [r3, s3]):
				pool.append(power({"r": r3, "s": s3}))
	var mine: Array = []
	for c in hands[seat]:
		mine.append(power(c))
	var cur: Array = []
	for pl in plays:
		cur.append([int(pl.seat), -1 if (pl.hid and not ferro) else power(pl.c)])
	var mate := (seat + 2) % n
	# sinais que esta IA viu (o do parceiro sempre; o do adversário só se pegou): conta com aquela carta
	var forced := {}      # assento -> [forças garantidas]
	var weak := {}        # assento -> true (fez "cara feia")
	if n == 4:
		var seen := {}
		if sig_of.has(mate):
			seen[mate] = sig_of[mate]
		var cg: Dictionary = sig_caught.get(seat, {})
		for o in cg:
			seen[int(o)] = cg[o]
		for ws in seen:
			if (hands[ws] as Array).is_empty():
				continue
			var sk: String = seen[ws]
			if sk == "fraco":
				weak[ws] = true
				continue
			var sc := _sig_card(sk)
			if sc.is_empty():
				# "tenho 3": um 3 qualquer que ainda não saiu
				for s5 in 4:
					if not known.has("9_%d" % s5) and int(manilha_rank()) != 9:
						sc = {"r": 9, "s": s5}
						break
			if sc.is_empty() or known.has("%d_%d" % [int(sc.r), int(sc.s)]):
				continue
			var still := true
			for pa in played_all:
				if int(pa.c.r) == int(sc.r) and int(pa.c.s) == int(sc.s):
					still = false
			if still:
				var pw := power(sc)
				var pi := pool.find(pw)
				if pi >= 0:
					pool.remove_at(pi)
					forced[ws] = [pw]
	if parceiro_fraco:
		weak[mate] = true
	var wins := 0.0
	for it in samples:
		# embaralha só o começo do monte (o que vai ser usado)
		var hs: Array = []
		for s4 in n:
			hs.append([])
		hs[seat] = mine.duplicate()
		var pos := 0
		for s4 in n:
			if s4 == seat:
				continue
			var k: int = (hands[s4] as Array).size()
			if k == 0:
				continue
			if forced.has(s4):
				k -= (forced[s4] as Array).size()
			var extra := 0
			if weak.has(s4):
				extra = 3
			elif opp_forte and team(s4) != tm and rng_ai.randf() < 0.65:
				extra = 2
			var take: Array = []
			for j in k + extra:
				if pos >= pool.size():
					break
				var sw := rng_ai.randi_range(pos, pool.size() - 1)
				var tmp = pool[pos]
				pool[pos] = pool[sw]
				pool[sw] = tmp
				take.append(pool[pos])
				pos += 1
			take.sort()
			if extra > 0 and weak.has(s4):
				take = take.slice(0, k)                 # quem fez "cara feia" fica com as piores
			elif extra > 0:
				take = take.slice(take.size() - k)      # quem pediu truco costuma ter as melhores
			if forced.has(s4):
				take.append_array(forced[s4])
			hs[s4] = take
		var r := _sim_hand(hs, results.duplicate(), cur.duplicate(true), turn, starter)
		if r == tm:
			wins += 1.0
		elif r == -1:
			wins += 0.5
	return wins / float(samples)


func _hw(res: Array) -> int:
	var k := res.size()
	if k < 2:
		return -2
	var r1: int = res[0]
	var r2: int = res[1]
	if r1 == -1:
		if r2 != -1:
			return r2
		if k == 2:
			return -2
		return res[2]
	if r2 == r1 or r2 == -1:
		return r1
	if k == 2:
		return -2
	return r1 if res[2] == -1 else res[2]


func _sim_hand(hs: Array, res: Array, pl: Array, tn: int, st: int) -> int:
	var guard := 0
	while guard < 20:
		guard += 1
		while pl.size() < n:
			var h: Array = hs[tn]
			if h.is_empty():
				return -1
			var i := _sim_pick(h, pl, tn)
			pl.append([tn, h[i]])
			h.remove_at(i)
			tn = (tn + 1) % n
		var best := -2
		var bs := -1
		var tie := false
		for e in pl:
			if e[1] > best:
				best = e[1]
				bs = e[0]
				tie = false
			elif e[1] == best and e[1] >= 0 and team(e[0]) != team(bs):
				tie = true
		res.append(-1 if tie else team(bs))
		var w := _hw(res)
		if w != -2:
			return w
		if not tie:
			st = bs
		tn = st
		pl = []
	return -1


func _sim_pick(h: Array, pl: Array, seat: int) -> int:
	# h: forças das cartas. Joga como um jogador razoável.
	var lo := 0
	var hi := 0
	for i in h.size():
		if h[i] < h[lo]:
			lo = i
		if h[i] > h[hi]:
			hi = i
	if pl.is_empty():
		if h.size() == 3:
			for i in 3:
				if i != lo and i != hi:
					return i
		return hi
	var bo := -1
	var bm := -1
	for e in pl:
		if team(e[0]) == team(seat):
			bm = maxi(bm, e[1])
		else:
			bo = maxi(bo, e[1])
	if bm > bo and pl.size() == n - 1:
		return lo
	var pick := -1
	for i in h.size():
		if h[i] > bo and (pick < 0 or h[i] < h[pick]):
			pick = i
	return pick if pick >= 0 else lo


func _show_onze() -> void:
	var extra: Control = null
	if n == 4:
		extra = Control.new()
		extra.custom_minimum_size = Vector2(380, 150)
		var p: Array = hands[2]
		var ex := extra
		extra.draw.connect(func():
			ex.draw_string(ThemeDB.fallback_font, Vector2(0, 16), "Cartas do parceiro:", HORIZONTAL_ALIGNMENT_CENTER, 380, 18, Color(1, 1, 1, 0.8))
			for i in p.size():
				draw_card_on(ex, Rect2(40 + i * 110, 26, 90, 120), p[i], true, false))
	_modal("MÃO DE 11", "Jogar vale 3 tentos. Correr dá 1 tento para %s." % team_name(1), [["JOGAR", Color("1fa85a"), func(): act_onze("jogar")], ["CORRER", Color("3b4556"), func(): act_onze("correr")]], extra)


func _show_over() -> void:
	if over_shown:
		return
	over_shown = true
	var won := winner == 0
	var r := 0
	var bt: String = game.bet_settle("win" if won else "lose")
	var btl: String = ("\n" + bt) if bt != "" else ""
	if not sim:
		game.record_match("truco", won, netmode != "")
		if won:
			game.play_victory()
		elif netmode != "":
			game.play_loser_fx()
	game.mission_event("play", 1)
	game.mission_event("truco_play", 1)
	if won:
		game.mission_event("win", 1)
		game.mission_event("truco_win", 1)
	if netmode == "host":
		game.net.world_send({"t": "mresult", "team": winner})
	if netmode != "":
		game.mission_event("online", 1)
		if won:
			game.mission_event("online_win", 1)
		r = 60 if won else 15
		if won:
			game.save.truco_wins = int(game.save.get("truco_wins", 0)) + 1
		else:
			game.save.truco_losses = int(game.save.get("truco_losses", 0)) + 1
		game.save.coins += r
		game.eco(r, 0, "truco")
		game.write_save()
		game.play("win")
		var bts: Array = [["MENU", Color("3b4556"), _quit]]
		if n == 2 and not game.ui.in_lobby() and not game.tour_active():
			bts.push_front(["REVANCHE", Color("1fa85a"), func():
				game.net.ask_rematch()
				say("Revanche pedida! Esperando o adversário aceitar...")])
		_modal("VITÓRIA!" if won else "DERROTA", "Quedas %d x %d   •   +%d moedas%s" % [quedas[0], quedas[1], r, btl], bts)
		return
	if won:
		r = 70 if n == 4 else 50
		game.save.truco_wins = int(game.save.get("truco_wins", 0)) + 1
	else:
		r = 10
		game.save.truco_losses = int(game.save.get("truco_losses", 0)) + 1
	game.save.coins += r
	game.eco(r, 0, "truco")
	game.write_save()
	game.play("win")
	_modal("VITÓRIA!" if won else "DERROTA", "Quedas %d x %d   •   +%d moedas%s" % [quedas[0], quedas[1], r, btl], [["JOGAR DE NOVO", Color("1fa85a"), func():
		_close_modal()
		game.bet_begin(mini(int(game.save.get("bet_tr", 0)), TR_AI_MAX))
		over_shown = false
		score = [0, 0]
		quedas = [0, 0]
		winner = -1
		dealer = randi() % n
		new_hand()], ["MENU", Color("3b4556"), _quit]])


func on_back() -> void:
	if phase == "over":
		_quit()
		return
	ui.confirm("SAIR DO TRUCO?", "A partida atual será perdida." if netmode == "" else "Você vai sair da partida online.", "SAIR", _quit, "CONTINUAR", func(): pass)


func _quit() -> void:
	if phase != "over" and game.bet_cur > 0:
		ui.say("Você saiu da partida e perdeu a aposta de %d moedas." % game.bet_cur)
		game.bet_cur = 0
	game.paused = false
	if netmode != "" and game.net != null:
		game.net.close()
	ui.close_truco()


# ---------------------------------------------------------------- ações (local ou pela rede)
func act_play(i: int) -> void:
	if net_paused():
		return
	if netmode == "guest":
		game.net.send_tact({"a": "play", "i": i, "h": hidden_next})
		hidden_next = false
		return
	play_card(0, i, hidden_next)


func act_ask() -> void:
	if net_paused():
		return
	game.mission_event("truco_call", 1)
	if netmode == "guest":
		game.net.send_tact({"a": "ask"})
		return
	ask(0)


func act_respond(c: String) -> void:
	if net_paused():
		return
	_close_modal()
	if netmode == "guest":
		game.net.send_tact({"a": "resp", "c": c})
		return
	respond(c)


func act_onze(c: String) -> void:
	if net_paused():
		return
	_close_modal()
	if netmode == "guest":
		game.net.send_tact({"a": "onze", "c": c})
		return
	_onze_choice(c)


func _onze_choice(c: String) -> void:
	if phase != "onze":
		return
	if c == "jogar":
		value = 3
		phase = "play"
		say("%s %s a MÃO DE 11 (vale 3)." % [team_name(onze), _v(onze, "aceitou", "aceitaram")])
		_next()
	else:
		say("%s %s da MÃO DE 11." % [team_name(onze), _v(onze, "correu", "correram")])
		end_hand(1 - onze, 1)


# anfitrião recebe a ação de um convidado
func net_action(d: Dictionary, peer: int = 2) -> void:
	if netmode != "host" or not peer_seat.has(peer):
		return
	var st: int = peer_seat[peer]
	match str(d.get("a", "")):
		"play":
			if turn == st:
				play_card(st, int(d.i), bool(d.h))
		"ask":
			ask(st)
		"resp":
			if phase == "respond" and 1 - asker == st % 2:
				respond(str(d.c))
		"onze":
			if phase == "onze" and onze == st % 2:
				_onze_choice(str(d.c))
		"sig":
			sig_send(st, str(d.get("k", "")))
		"fold":
			fold_request(st)
		"foldr":
			fold_answer(st, str(d.get("c", "deixa")))


func _rs(s2: int, v: int) -> int:
	return s2 if s2 < 0 else (s2 - v + n) % n


func _rt(tm: int, v: int) -> int:
	return tm if tm < 0 else (tm + v) % 2


# estado da mesa visto por quem está no assento v (ele vira o assento 0)
func guest_snapshot(v: int = 1) -> Dictionary:
	var pl := []
	for p in plays:
		var q := {"seat": _rs(int(p.seat), v), "c": p.c, "hid": p.hid, "show": p.show}
		if (p.hid and not ferro) or (ferro and phase != "resolve" and phase != "showround"):
			if int(p.seat) != v or ferro:
				q.c = {}
		pl.append(q)
	var lp := []
	for p in last_plays:
		var q2 := {"seat": _rs(int(p.seat), v), "c": p.c, "hid": p.hid, "show": p.show}
		if p.hid and not ferro:
			q2.c = {}
		lp.append(q2)
	var res := []
	for r in results:
		res.append(_rt(r, v))
	var bl := []
	for b in bubbles:
		bl.append({"seat": _rs(int(b.seat), v), "txt": b.txt, "id": b.id})
	var sg := []
	if n == 4:
		for q in sigs:
			sg.append({"seat": _rs(int(q.from), v), "k": q.k, "id": q.id})
	var counts := []
	var nm := []
	for r in n:
		var ab := (r + v) % n
		counts.append(hands[ab].size())
		nm.append(names[ab])
	var partner := []
	if n == 4 and phase == "onze" and onze == v % 2:
		partner = hands[(v + 2) % n]
	var sc: Array = [score[0], score[1]] if v % 2 == 0 else [score[1], score[0]]
	var qd: Array = [quedas[0], quedas[1]] if v % 2 == 0 else [quedas[1], quedas[0]]
	return {"n": n, "score": sc, "quedas": qd, "value": value, "vira": vira, "phase": phase, "turn": _rs(turn, v),
		"results": res, "plays": pl, "last": lp, "hand": hands[v], "counts": counts, "partner": partner, "lr": _rt(last_raiser, v),
		"asker": _rt(asker, v), "pending": pending, "onze": _rt(onze, v), "ferro": ferro, "winner": _rt(winner, v),
		"msg": _msg_for(v), "bub": bl, "names": nm, "tl": tl, "ws": _rs(ws_view, v), "rw": _rs(round_win, v),
		"qw": _rt(queda_win, v), "fb": _rs(fold_by, v), "sg": sg}


func apply_snapshot(s2: Dictionary) -> void:
	n = int(s2.get("n", 2))
	score = s2.score
	quedas = s2.get("quedas", [0, 0])
	value = int(s2.value)
	vira = s2.vira
	phase = str(s2.phase)
	turn = int(s2.turn)
	results = s2.results
	plays = s2.plays
	last_plays = s2.last
	var cnt: Array = s2.get("counts", [])
	hands = [s2.hand]
	for r in range(1, n):
		var h: Array = []
		for i in (int(cnt[r]) if r < cnt.size() else 0):
			h.append({})
		hands.append(h)
	var pt: Array = s2.get("partner", [])
	if n == 4 and not pt.is_empty():
		hands[2] = pt
	last_raiser = int(s2.lr)
	asker = int(s2.asker)
	pending = int(s2.pending)
	onze = int(s2.onze)
	ferro = bool(s2.ferro)
	winner = int(s2.winner)
	queda_win = int(s2.get("qw", -1))
	fold_by = int(s2.get("fb", -1))
	names = s2.names
	tl = float(s2.get("tl", TURN_T))
	round_win = int(s2.get("rw", -2))
	ws_view = int(s2.get("ws", -1))
	if str(s2.msg) != "" and str(s2.msg) != msg:
		say(str(s2.msg))
	for q in s2.get("sg", []):
		if int(q.id) > seen_sig:
			seen_sig = int(q.id)
			if SIG.has(str(q.k)) and int(q.seat) != 0:
				_sig_show(int(q.seat), str(q.k))
	for b in s2.bub:
		if int(b.id) > seen_bub:
			seen_bub = int(b.id)
			bubbles.append({"seat": int(b.seat), "txt": str(b.txt), "t": 0.0})
			game.play("shot", 0.6)
	var pkey := "%s|%d|%d|%d|%d" % [phase, asker, pending, onze, fold_by]
	if pkey != prompt_key:
		prompt_key = pkey
		_close_modal()
		if phase == "respond" and asker == 1:
			_show_respond()
		elif phase == "onze" and onze == 0:
			_show_onze()
		elif phase == "foldask" and fold_by == 2:
			_show_foldask()
		elif phase == "over":
			_show_over()
	_refresh()


# ---------------------------------------------------------------- desenho
func _process(delta: float) -> void:
	if sim:
		return
	t += delta
	if msg_t > 0.0:
		msg_t -= delta
	for i in range(bubbles.size() - 1, -1, -1):
		bubbles[i].t += delta
		if bubbles[i].t > 1.8:
			bubbles.remove_at(i)
	for i in range(sig_view.size() - 1, -1, -1):
		sig_view[i].t += delta
		if sig_view[i].t > 0.9:
			sig_view.remove_at(i)
	_tick_timer(delta)
	_layout()
	queue_redraw()
	if game.net_auto and netmode != "":
		for a9 in OS.get_cmdline_user_args():  # teste de queda no truco
			if a9.begins_with("--dropat=") and not _drop_done and t > float(a9.substr(9)):
				_drop_done = true
				print("TEST drop truco ", netmode, " placar=", score)
				game.net.ws.close()
		if int(t) % 10 == 0 and int(t) != _dbg_last:
			_dbg_last = int(t)
			print("TST ", netmode, " t=", int(t), " placar=", score, " mao=", results, " fase=", phase, " vez=", turn, " pausa=", net_paused())
		_autoplay(delta)
		if netmode == "host" and int(t) % 30 == 0 and int(t) != bw_last and int(t) > 0:
			bw_last = int(t)
			print("TBW t=", int(t), " envios=", game.net.tsends, " bytes=", game.net.tbytes)
	if netmode == "host" and game.net != null and game.net.active:
		# manda só quando algo muda na mesa (o relógio cada celular conta sozinho)
		# + uma conferência a cada 2 s para corrigir quem perdeu alguma mensagem
		snap_t += delta
		beat_t += delta
		if snap_t > 0.05:
			snap_t = 0.0
			var beat := beat_t >= 2.0
			if beat:
				beat_t = 0.0
			for st in seat_peer.keys():
				var sn := guest_snapshot(int(st))
				var cmp := sn.duplicate()
				cmp.erase("tl")
				var key := str(cmp) if not OS.get_cmdline_user_args().has("--oldsnap") else str(sn)
				if beat or key != str(last_snaps.get(st, "")):
					last_snaps[st] = key
					game.net.send_tstate_to(int(seat_peer[st]), sn)


func card_rect_hand(i: int, cnt: int) -> Rect2:
	var w := 120.0
	var hgt := 172.0
	var gap := 18.0
	var total := cnt * w + (cnt - 1) * gap
	var x0 := size.x / 2.0 - total / 2.0
	return Rect2(x0 + i * (w + gap), size.y - hgt - 24.0, w, hgt)


func seat_pos(seat: int) -> Vector2:
	var c := Vector2(size.x / 2.0, size.y / 2.0 - 10.0)
	if n == 2:
		return c + (Vector2(0, 80) if seat == 0 else Vector2(0, -95))
	return c + [Vector2(0, 80), Vector2(170, -8), Vector2(0, -95), Vector2(-170, -8)][seat]


# ponto embaixo da placa do jogador (para o balão do chat)
func plate_anchor(seat: int) -> Vector2:
	if seat == 0:
		return Vector2(96 + 110, size.y - 128)
	var hp := seat_hand_pos(seat)
	if n == 4 and seat != 2:
		return hp + Vector2(0, -150 + 52)
	return hp + Vector2(84 + 100, -40 + 56)


func seat_hand_pos(seat: int) -> Vector2:
	if n == 2 or seat == 2:
		return Vector2(size.x / 2.0, 92)
	return Vector2(size.x - 150.0 if seat == 1 else 150.0, size.y / 2.0 + 20.0)


const TURN_T := 30.0
var tl := 30.0
var wait_key := ""
var ws_view := -1
var mesa_tex: Texture2D


func waiting_seat() -> int:
	if phase == "play":
		if (turn == 0 and not sim) or is_remote(turn):
			return turn
	elif phase == "respond":
		var rt := 1 - asker
		if rt == 0:
			return 0
		if team_has_remote(rt):
			return remote_of_team(rt)
	elif phase == "onze":
		if onze == 0:
			return 0
		if team_has_remote(onze):
			return remote_of_team(onze)
	elif phase == "foldask":
		var mt := (fold_by + 2) % n
		if (mt == 0 and not sim) or is_remote(mt):
			return mt
	return -1


# online: alguém caiu da conexão -> a partida fica pausada (relógio parado, ninguém joga) até voltar
func net_paused() -> bool:
	return netmode != "" and game.mode == game.Mode.ONLINE and (game.self_away or game.opp_away_t > 0.0)


func _tick_timer(delta: float) -> void:
	if sim or net_paused():
		return
	if tut:
		tl = TURN_T   # no tutorial o relógio não corre (dá tempo de ler)
		return
	if netmode == "guest":
		# o relógio desce aqui mesmo; o anfitrião só manda o valor quando a vez muda (e a cada 2 s)
		if ws_view >= 0:
			tl = maxf(0.0, tl - delta)
		return
	var key := "%s|%d|%d|%d|%d|%d" % [phase, turn, asker, pending, onze, results.size()]
	if key != wait_key:
		wait_key = key
		tl = TURN_T
	var ws := waiting_seat()
	ws_view = ws
	if ws < 0:
		return
	tl -= delta
	if tl <= 0.0:
		tl = TURN_T
		_timeout(ws)


func _timeout(ws: int) -> void:
	_close_modal()
	if phase == "play":
		var h: Array = hands[ws]
		if h.is_empty():
			return
		var lo := 0
		for k in h.size():
			if power(h[k]) < power(h[lo]):
				lo = k
		say("Tempo esgotado! Foi jogada a menor carta.")
		play_card(ws, lo, false)
	elif phase == "respond":
		say("Tempo esgotado! Correu.")
		respond("corre")
	elif phase == "onze":
		say("Tempo esgotado! Correu da mão de 11.")
		_onze_choice("correr")
	elif phase == "foldask":
		fold_answer(ws, "deixa")


func _plate(r: Rect2, nm: String, tm: int, active: bool, frac: float) -> void:
	var f: Font = ThemeDB.fallback_font
	var tc := Color("6fd3ff") if tm == 0 else Color("ff8a8a")
	draw_style_box(sbc(Color(0.03, 0.05, 0.08, 0.88), int(r.size.y / 2.0), Color(0.96, 0.77, 0.26, 0.95) if active else Color(1, 1, 1, 0.22), 3 if active else 2, 8), r)
	var ac := r.position + Vector2(r.size.y / 2.0, r.size.y / 2.0)
	var rad := r.size.y / 2.0 - 6.0
	draw_circle(ac, rad, tc.darkened(0.45))
	draw_circle(ac, rad - 3.0, tc.darkened(0.2))
	draw_string(f, ac + Vector2(-rad, rad * 0.42), nm.left(1).to_upper(), HORIZONTAL_ALIGNMENT_CENTER, rad * 2.0, int(rad * 1.2), Color.WHITE)
	if active and frac >= 0.0:
		var col := Color("3ddc84") if frac > 0.5 else (Color("ffb020") if frac > 0.25 else Color("ff4040"))
		draw_arc(ac, rad + 3.0, -PI / 2.0, -PI / 2.0 + TAU * frac, 40, col, 4.0)
	draw_string(f, Vector2(r.position.x + r.size.y + 4, r.position.y + r.size.y * 0.45), nm, HORIZONTAL_ALIGNMENT_LEFT, r.size.x - r.size.y - 10, 18, Color.WHITE)
	draw_string(f, Vector2(r.position.x + r.size.y + 4, r.position.y + r.size.y * 0.82), ("NÓS" if tm == 0 else "ELES") + ("   • %ds" % int(ceil(tl)) if active and frac >= 0.0 else ""), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - r.size.y - 10, 14, tc)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if mesa_tex == null:
		mesa_tex = load("res://cards/mesa.jpg")
	draw_texture_rect(mesa_tex, Rect2(0, 0, w, h), false)
	var f: Font = ThemeDB.fallback_font
	if vira.is_empty() or hands.size() < n:
		draw_string(f, Vector2(0, h / 2.0), "Aguardando o anfitrião...", HORIZONTAL_ALIGNMENT_CENTER, w, 30, Color(1, 1, 1, 0.85))
		_cards_end()
		_win_tags.clear()
		_amarrou = false
		if over != null:
			over.queue_redraw()
		return
	var frac := clampf(tl / TURN_T, 0.0, 1.0)
	# placar
	var sp := Rect2(18, 14, 300, 134)
	draw_style_box(sbc(Color(0.03, 0.05, 0.08, 0.9), 20, Color(0.96, 0.77, 0.26, 0.7), 2, 10), sp)
	draw_style_box(sbc(Color("1d4f8f"), 14), Rect2(28, 24, 84, 80))
	draw_style_box(sbc(Color("8a1c24"), 14), Rect2(120, 24, 84, 80))
	draw_string(f, Vector2(28, 46), "NÓS", HORIZONTAL_ALIGNMENT_CENTER, 84, 17, Color(1, 1, 1, 0.85))
	draw_string(f, Vector2(28, 92), str(score[0]), HORIZONTAL_ALIGNMENT_CENTER, 84, 42, Color.WHITE)
	draw_string(f, Vector2(120, 46), "ELES", HORIZONTAL_ALIGNMENT_CENTER, 84, 17, Color(1, 1, 1, 0.85))
	draw_string(f, Vector2(120, 92), str(score[1]), HORIZONTAL_ALIGNMENT_CENTER, 84, 42, Color.WHITE)
	draw_string(f, Vector2(212, 44), "MÃO VALE", HORIZONTAL_ALIGNMENT_CENTER, 100, 14, Color(1, 1, 1, 0.7))
	draw_string(f, Vector2(212, 86), str(value), HORIZONTAL_ALIGNMENT_CENTER, 100, 38, Color("f4c542"))
	for tq in 2:
		for k in 2:
			var qp := Vector2(48 + tq * 92 + k * 24, 116)
			var on: bool = quedas[tq] > k
			draw_circle(qp, 7, (Color("6fd3ff") if tq == 0 else Color("ff8a8a")) if on else Color(1, 1, 1, 0.14))
			if on:
				draw_circle(qp, 3, Color.WHITE)
	draw_string(f, Vector2(18, 140), "QUEDAS (melhor de 3)", HORIZONTAL_ALIGNMENT_CENTER, 190, 12, Color(1, 1, 1, 0.55))
	for i in 3:
		var cc := Color(1, 1, 1, 0.16)
		if i < results.size():
			cc = Color("6fd3ff") if results[i] == 0 else (Color("ff8a8a") if results[i] == 1 else Color("cccccc"))
		draw_circle(Vector2(240 + i * 20, 100), 6, cc)
	# vira e monte
	var vr := Rect2(336, 14, 104, 150)
	# monte meio escondido atrás da vira (não encosta na mão do parceiro em tela mais estreita)
	for k in 3:
		_card("m%d" % k, Rect2(vr.position + Vector2(56 + k * 3, 6 - k * 2), vr.size), {}, false, false)
	_card("vira", vr, vira, true, false)
	draw_string(f, Vector2(vr.position.x - 10, vr.end.y + 24), "VIRA  •  manilha: %s" % RANKS[manilha_rank()], HORIZONTAL_ALIGNMENT_LEFT, 300, 20, Color("f4c542"))
	draw_string(f, Vector2(vr.position.x - 10, vr.end.y + 45), "Zap > Copas > Espada > Ouros", HORIZONTAL_ALIGNMENT_LEFT, 300, 15, Color(1, 1, 1, 0.65))
	# outros jogadores
	for seat in range(1, n):
		var hp := seat_hand_pos(seat)
		var cnt: int = hands[seat].size()
		var side := n == 4 and seat != 2
		for i in cnt:
			var off := (float(i) - (cnt - 1) / 2.0) * 30.0
			var rr := Rect2(hp + (Vector2(-34, off - 48) if side else Vector2(off - 34, -48)), Vector2(68, 96))
			_card("o%d_%d" % [seat, i], rr, {}, false, false)
		var pr: Rect2
		if side:
			pr = Rect2(hp + Vector2(-90, -150), Vector2(180, 52))
		else:
			pr = Rect2(hp + Vector2(84, -40), Vector2(200, 56))
		_plate(pr, seat_name(seat), team(seat), ws_view == seat or (phase == "play" and turn == seat), frac if ws_view == seat else -1.0)
	# minha placa
	_plate(Rect2(96, h - 128, 220, 60), names[0] if netmode != "" else str(game.my_name()), 0, ws_view == 0, frac if ws_view == 0 else -1.0)
	# rodada anterior
	if not last_plays.is_empty():
		draw_style_box(sbc(Color(0, 0, 0, 0.35), 12), Rect2(w - 306, 84, 290, 140))
		draw_string(f, Vector2(w - 294, 105), "RODADA ANTERIOR", HORIZONTAL_ALIGNMENT_LEFT, 260, 14, Color(1, 1, 1, 0.6))
		for k in last_plays.size():
			var p: Dictionary = last_plays[k]
			_card("l%d" % k, Rect2(Vector2(w - 293 + k * 68, 115), Vector2(60, 84)), p.c, (not p.hid or ferro) and not p.c.is_empty(), false)
	# jogadas da rodada
	_win_tags.clear()
	var pk := 0
	for p in plays:
		var cp := seat_pos(p.seat)
		var face: bool = p.show and not (p.hid and not ferro) and not p.c.is_empty()
		if ferro and phase != "resolve" and phase != "showround":
			face = false
		var cr := Rect2(cp - Vector2(50, 70), Vector2(100, 140))
		var win: bool = phase == "showround" and round_win == int(p.seat)
		if win:
			var pul := 0.5 + 0.5 * sin(t * 6.0)
			cr = cr.grow(6.0)
			draw_style_box(sbc(Color(1.0, 0.85, 0.2, 0.35 + 0.3 * pul), 18), cr.grow(10.0))
		_card("p%d" % pk, cr, p.c, face, win)
		pk += 1
		if win:
			_win_tags.append(cr)
	_amarrou = phase == "showround" and round_win == -1
	# minha mão
	var mine: Array = hands[0] if not hands.is_empty() else []
	var my_turn := phase == "play" and turn == 0
	for i in mine.size():
		var r := card_rect_hand(i, mine.size())
		if my_turn:
			r.position.y -= 12.0 + 4.0 * sin(t * 4.0 + i)
		_card("h%d" % i, r, mine[i], not ferro, my_turn)
	_cards_end()
	if over != null:
		over.queue_redraw()


# por cima das cartas: "GANHOU", "AMARROU", sua vez, balões, pausa e mensagens
func _draw_over() -> void:
	var w := size.x
	var h := size.y
	var f: Font = ThemeDB.fallback_font
	if vira.is_empty() or hands.size() < n:
		return
	var frac := clampf(tl / TURN_T, 0.0, 1.0)
	var c := over
	for cr in _win_tags:
		c.draw_style_box(sbc(Color("f4c542"), 10, Color("7a4a00"), 2), Rect2(cr.get_center().x - 52, cr.end.y - 6, 104, 28))
		c.draw_string(f, Vector2(cr.get_center().x - 52, cr.end.y + 15), "GANHOU", HORIZONTAL_ALIGNMENT_CENTER, 104, 18, Color("3a2a00"))
	if _amarrou:
		c.draw_style_box(sbc(Color("bbbbbb"), 12, Color("333333"), 2), Rect2(w / 2.0 - 80, h / 2.0 - 30, 160, 40))
		c.draw_string(f, Vector2(w / 2.0 - 80, h / 2.0 - 2), "AMARROU!", HORIZONTAL_ALIGNMENT_CENTER, 160, 24, Color("222222"))
	var my_turn := phase == "play" and turn == 0
	if my_turn:
		var tt := "SUA VEZ  •  %ds" % int(ceil(tl)) + ("   (vai ENCOBERTA)" if hidden_next else "")
		if net_paused():
			tt = "SUA VEZ  •  pausada"
		var bw2 := 360.0
		c.draw_style_box(sbc(Color(0, 0, 0, 0.5), 14), Rect2(w / 2.0 - bw2 / 2.0, h - 262, bw2, 34))
		c.draw_rect(Rect2(w / 2.0 - bw2 / 2.0 + 8, h - 234, (bw2 - 16) * frac, 4), Color("3ddc84") if frac > 0.5 else (Color("ffb020") if frac > 0.25 else Color("ff4040")))
		c.draw_string(f, Vector2(0, h - 238), tt, HORIZONTAL_ALIGNMENT_CENTER, w, 20, Color("f4c542"))
	# balões
	for b in bubbles:
		var bp := Vector2(w / 2.0, h - 250)
		if b.seat != 0:
			bp = seat_hand_pos(b.seat) + Vector2(0, 92 if n == 2 or b.seat == 2 else -92)
		var sc := 1.0 + 0.25 * maxf(0.0, 1.0 - b.t * 4.0)
		var bw := 230.0 * sc
		c.draw_style_box(sbc(Color("ffe066"), 22, Color("c0392b"), 4, 8), Rect2(bp - Vector2(bw / 2.0, 34 * sc), Vector2(bw, 60 * sc)))
		c.draw_string(f, bp - Vector2(bw / 2.0, -10 * sc), b.txt, HORIZONTAL_ALIGNMENT_CENTER, bw, int(34 * sc), Color("8a1010"))
	# sinais: a careta aparece rapidinho na placa de quem fez (todo mundo pode ver; tem que estar atento)
	for sv in sig_view:
		var tt := float(sv.t)
		if tt > 0.75:
			continue
		var a := 1.0 if tt < 0.55 else clampf((0.75 - tt) / 0.2, 0.0, 1.0)
		var sc := 0.6 + 0.4 * clampf(tt / 0.08, 0.0, 1.0)
		# a careta aparece no lugar do rosto (bolinha) da placa de quem fez o sinal
		var ss := int(sv.seat)
		var sp := Vector2(96 + 30, size.y - 98)
		if ss != 0:
			var hp2 := seat_hand_pos(ss)
			sp = hp2 + (Vector2(-64, -124) if (n == 4 and ss != 2) else Vector2(112, -12))
		c.draw_circle(sp, 30 * sc, Color(0, 0, 0, 0.45 * a))
		_draw_face(c, sp, 25.0 * sc, str(sv.k))
	if net_paused():
		_draw_pause(w, f, c)
	if msg_t > 0.0:
		var a := clampf(msg_t, 0.0, 1.0)
		var mr := Rect2(w - 300, 80 if n == 4 else 244, 280, 74)
		c.draw_style_box(sbc(Color(0, 0, 0, 0.6 * a), 14, Color(0.96, 0.77, 0.26, 0.5 * a), 2), mr)
		c.draw_multiline_string(f, mr.position + Vector2(12, 26), msg, HORIZONTAL_ALIGNMENT_CENTER, mr.size.x - 24, 17, 3, Color(1, 1, 1, a))


# aviso de pausa: faixa pequena no alto, à direita do placar (não tampa as cartas da mesa)
func _draw_pause(w: float, f: Font, ci: CanvasItem = null) -> void:
	if ci == null:
		ci = self
	var txt := ""
	var col := Color("ffb020")
	if game.self_away:
		txt = "Sua internet caiu, voltando... %ds" % maxi(0, game.NET_AWAY_S - int(game.net.away_t))
		col = Color("e5484d")
	else:
		txt = "%s caiu da conexão  •  %ds" % [game.opp_away_name, int(ceil(game.opp_away_t))]
	var bw := 400.0
	var r := Rect2(w - bw - 18.0, 150.0, bw, 62.0)  # à direita, abaixo do adversário e do SAIR
	ci.draw_style_box(sbc(Color(0.03, 0.05, 0.08, 0.92), 18, col, 3, 10), r)
	# ícone de pausa
	var ic := r.position + Vector2(34, 31)
	ci.draw_circle(ic, 19, col.darkened(0.35))
	ci.draw_rect(Rect2(ic.x - 8, ic.y - 9, 6, 18), Color.WHITE)
	ci.draw_rect(Rect2(ic.x + 2, ic.y - 9, 6, 18), Color.WHITE)
	ci.draw_string(f, Vector2(r.position.x + 62, r.position.y + 27), "PARTIDA PAUSADA", HORIZONTAL_ALIGNMENT_LEFT, bw - 72, 19, col.lightened(0.3))
	ci.draw_string(f, Vector2(r.position.x + 62, r.position.y + 51), txt, HORIZONTAL_ALIGNMENT_LEFT, bw - 72, 17, Color.WHITE)


func _suit(ci: CanvasItem, c: Vector2, sz: float, s: int, col: Color) -> void:
	if s == 0:
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -sz), c + Vector2(sz * 0.72, 0), c + Vector2(0, sz), c + Vector2(-sz * 0.72, 0)]), col)
	elif s == 2:
		ci.draw_circle(c + Vector2(-sz * 0.42, -sz * 0.25), sz * 0.48, col)
		ci.draw_circle(c + Vector2(sz * 0.42, -sz * 0.25), sz * 0.48, col)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-sz * 0.9, -sz * 0.1), c + Vector2(sz * 0.9, -sz * 0.1), c + Vector2(0, sz)]), col)
	elif s == 1:
		ci.draw_circle(c + Vector2(-sz * 0.42, sz * 0.2), sz * 0.48, col)
		ci.draw_circle(c + Vector2(sz * 0.42, sz * 0.2), sz * 0.48, col)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-sz * 0.9, sz * 0.05), c + Vector2(sz * 0.9, sz * 0.05), c + Vector2(0, -sz)]), col)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, sz * 0.3), c + Vector2(sz * 0.35, sz), c + Vector2(-sz * 0.35, sz)]), col)
	else:
		ci.draw_circle(c + Vector2(0, -sz * 0.45), sz * 0.42, col)
		ci.draw_circle(c + Vector2(-sz * 0.45, sz * 0.12), sz * 0.42, col)
		ci.draw_circle(c + Vector2(sz * 0.45, sz * 0.12), sz * 0.42, col)
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, sz * 0.1), c + Vector2(sz * 0.35, sz), c + Vector2(-sz * 0.35, sz)]), col)


const CARDS = preload("res://cards.gd")


var cards_root: Control
var over: Control
var _cv := {}
var _cv_used := {}
var _sbc := {}
var _win_tags: Array = []
var _amarrou := false


func _slot_order() -> Array:
	var o: Array = ["m0", "m1", "m2", "vira"]
	for seat in range(1, 4):
		for i in 3:
			o.append("o%d_%d" % [seat, i])
	for k in 4:
		o.append("l%d" % k)
	for k in 4:
		o.append("p%d" % k)
	for i in 3:
		o.append("h%d" % i)
	return o


# põe a carta do lugar `slot` na tela; só redesenha o nó se a carta/tamanho/estado mudou
func _card(slot: String, r: Rect2, c: Dictionary, face: bool, hl: bool) -> void:
	var v: Control = _cv.get(slot)
	if v == null:
		draw_card_on(self, r, c, face, hl)
		return
	_cv_used[slot] = true
	var key := "%s|%s|%s|%s|%d|%d" % [str(game.save.get("deck", "classico")), str(c), face, hl, int(r.size.x), int(r.size.y)]
	v.position = r.position
	if v.size != r.size:
		v.size = r.size
	if not v.visible:
		v.visible = true
	if str(v.get_meta("k")) != key:
		v.set_meta("k", key)
		v.set_meta("c", c)
		v.set_meta("f", face)
		v.set_meta("h", hl)
		v.queue_redraw()


func _cv_draw(v: Control) -> void:
	draw_card_on(v, Rect2(Vector2.ZERO, v.size), v.get_meta("c"), bool(v.get_meta("f")), bool(v.get_meta("h")))


func _cards_end() -> void:
	for slot in _cv:
		if not _cv_used.has(slot) and (_cv[slot] as Control).visible:
			(_cv[slot] as Control).visible = false
	_cv_used.clear()


# caixinhas de estilo guardadas (antes criava dezenas de caixas novas a cada quadro)
func sbc(col: Color, radius: int = 18, border: Color = Color(1, 1, 1, 0.0), bw: int = 0, shadow: int = 0) -> StyleBoxFlat:
	var key := "%s|%d|%s|%d|%d" % [col.to_html(), radius, border.to_html(), bw, shadow]
	var sb: StyleBoxFlat = _sbc.get(key)
	if sb == null:
		if _sbc.size() > 400:
			_sbc.clear()
		sb = ui.sbox(col, radius, border, bw, shadow)
		_sbc[key] = sb
	return sb


func draw_card_on(ci: CanvasItem, r: Rect2, c: Dictionary, face: bool, hl: bool) -> void:
	var st: Dictionary = CARDS.style(str(game.save.get("deck", "classico")))
	if not face or c.is_empty():
		CARDS.draw_back(ci, r, st)
		return
	CARDS.draw_face(ci, r, c, st, is_manilha(c), hl)
	_draw_manilha_tag(ci, r, c)


func _draw_manilha_tag(ci: CanvasItem, r: Rect2, c: Dictionary) -> void:
	var f: Font = ThemeDB.fallback_font
	if is_manilha(c):
		var tag: String = ["OUROS", "ESPADA", "COPAS", "ZAP"][int(c.s)]
		ci.draw_style_box(sbc(Color("f4c542"), 6), Rect2(r.position.x + 4, r.end.y - r.size.y * 0.2, r.size.x - 8, r.size.y * 0.14))
		ci.draw_string(f, Vector2(r.position.x, r.end.y - r.size.y * 0.09), tag, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(r.size.x * 0.11), Color("3a2a00"))


func _gui_input(e: InputEvent) -> void:
	var pos := Vector2.ZERO
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		pos = e.position
	elif e is InputEventScreenTouch and e.pressed:
		pos = e.position
	else:
		return
	if phase != "play" or turn != 0 or modal.visible or net_paused():
		return
	var mine: Array = hands[0]
	for i in mine.size():
		var r := card_rect_hand(i, mine.size()).grow(8)
		r.position.y -= 14
		if r.has_point(pos):
			act_play(i)
			accept_event()
			return


# teste automático online (dois processos no mesmo computador)
func _autoplay(delta: float) -> void:
	auto_t += delta
	if auto_t < (3.0 if OS.get_cmdline_user_args().has("--slowplay") else 0.35):
		return
	auto_t = 0.0
	if phase == "over":
		if not auto_done:
			auto_done = true
			print("TNET ", netmode, " placar=", score, " vencedor=", winner, " envios=", game.net.tsends, " bytes=", game.net.tbytes, " tempo=", int(t))
			if OS.get_cmdline_user_args().has("--backlobby"):
				var gm = game
				get_tree().create_timer(1.0).timeout.connect(func(): _quit())
				gm.get_tree().create_timer(4.0).timeout.connect(func():
					print("BACK tela=", gm.ui.cur, " lobby=", gm.ui.in_lobby(), " membros=", (gm.ui.lobby.get("members", []) as Array).size())
					gm.get_tree().quit())
			else:
				get_tree().create_timer(1.5).timeout.connect(func(): get_tree().quit())
		return
	if phase == "respond" and asker == 1:
		act_respond(["aceita", "corre", "aumenta"][randi() % 3] if pending < 12 else "aceita")
	elif phase == "onze" and onze == 0:
		act_onze("jogar")
	elif phase == "play" and turn == 0 and not hands.is_empty() and hands[0].size() > 0:
		if can_raise(0) and randf() < 0.15:
			act_ask()
		else:
			act_play(randi() % hands[0].size())


# ---------------------------------------------------------------- SINAIS (2x2)
func _sig_picker() -> void:
	if not btn_sig.visible:
		return
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	for k in SIG_ORDER:
		var b: Button = ui.mk_btn("", 190, 92, Color("223354"), 20)
		var face := Control.new()
		face.custom_minimum_size = Vector2(190, 92)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var kk: String = k
		face.draw.connect(func():
			_draw_face(face, Vector2(48, 46), 26.0, kk)
			face.draw_string(ThemeDB.fallback_font, Vector2(84, 42), str(SIG[kk][0]), HORIZONTAL_ALIGNMENT_LEFT, 100, 22, Color.WHITE)
			face.draw_string(ThemeDB.fallback_font, Vector2(84, 66), str(SIG[kk][1]).left(16), HORIZONTAL_ALIGNMENT_LEFT, 104, 13, Color(1, 1, 1, 0.6)))
		b.add_child(face)
		b.pressed.connect(func():
			_close_modal()
			act_sig(kk))
		grid.add_child(b)
	_modal("SINAL PRO PARCEIRO", "A careta aparece rapidinho na sua placa. O adversário também pode ver se estiver atento!", [["FECHAR", Color("3b4556"), _close_modal]], grid)


func act_sig(k: String) -> void:
	if not SIG.has(k) or sig_sent >= 3:
		return
	sig_sent += 1
	if netmode == "guest":
		game.net.send_tact({"a": "sig", "k": k})
		_sig_show(0, k)
		return
	sig_send(0, k)


# host / local: registra o sinal. Todo mundo na mesa pode ver, mas é rapidinho (como no bar):
# o parceiro (IA) sempre conta com ele; cada IA adversária pega o sinal às vezes.
func sig_send(seat: int, k: String) -> void:
	if not SIG.has(k) or n != 4:
		return
	sig_of[seat] = k
	sig_id += 1
	sigs.append({"from": seat, "k": k, "t": 0.0, "id": sig_id})
	if sigs.size() > 8:
		sigs.pop_front()
	for o in n:
		if team(o) != team(seat) and o != 0 and not is_remote(o) and rng_ai.randf() < 0.35:
			if not sig_caught.has(o):
				sig_caught[o] = {}
			sig_caught[o][seat] = k
	if sim:
		return
	_sig_show(seat, k)


var sig_view: Array = []   # o que aparece na MINHA tela: {seat (na minha visão), k, t}


func _sig_show(view_seat: int, k: String) -> void:
	sig_view.append({"seat": view_seat, "k": k, "t": 0.0})
	if sig_view.size() > 4:
		sig_view.pop_front()


# IA manda sinal no começo da mão (o parceiro IA do jogador quase sempre; os adversários entre si)
func _ai_signals() -> void:
	if phase != "play" and phase != "onze":
		return
	for seat in n:
		if seat == 0 or is_remote(seat) or sig_of.has(seat):
			continue
		var mate := (seat + 2) % n
		var k := _sig_for(seat)
		if k == "":
			continue
		var chance := 0.85 if mate == 0 else 0.5
		if rng_ai.randf() < chance:
			sig_send(seat, k)


func _sig_for(seat: int) -> String:
	var h: Array = hands[seat]
	var best_m := -1
	var has3 := false
	var weak := true
	for c in h:
		if is_manilha(c):
			best_m = maxi(best_m, int(c.s))
		if int(c.r) == 9:
			has3 = true
		if int(c.r) >= 7 or is_manilha(c):
			weak = false
	if best_m >= 0:
		return ["ouros", "espada", "copas", "zap"][best_m]
	if has3:
		return "tres"
	if weak:
		return "fraco"
	return ""


# carta que o sinal do parceiro garante (a IA usa isso para pensar a mão)
func _sig_card(k: String) -> Dictionary:
	match k:
		"zap":
			return {"r": manilha_rank(), "s": 3}
		"copas":
			return {"r": manilha_rank(), "s": 2}
		"espada":
			return {"r": manilha_rank(), "s": 1}
		"ouros":
			return {"r": manilha_rank(), "s": 0}
	return {}


func _draw_face(ci: CanvasItem, c: Vector2, r: float, k: String) -> void:
	ci.draw_circle(c, r, Color("ffd23f"))
	ci.draw_arc(c, r, 0, TAU, 28, Color("b8860b"), 2.0, true)
	var ey := c + Vector2(0, -r * 0.18)
	var ex := r * 0.36
	var ink := Color("3a2400")
	# olhos
	if k == "zap":
		ci.draw_circle(ey + Vector2(-ex, 0), r * 0.11, ink)
		ci.draw_line(ey + Vector2(ex - r * 0.16, 0), ey + Vector2(ex + r * 0.16, 0), ink, 3.0)
	else:
		ci.draw_circle(ey + Vector2(-ex, 0), r * 0.11, ink)
		ci.draw_circle(ey + Vector2(ex, 0), r * 0.11, ink)
	# sobrancelhas
	if k == "copas":
		ci.draw_arc(ey + Vector2(-ex, -r * 0.28), r * 0.18, PI * 1.15, PI * 1.85, 8, ink, 2.5)
		ci.draw_arc(ey + Vector2(ex, -r * 0.28), r * 0.18, PI * 1.15, PI * 1.85, 8, ink, 2.5)
	if k == "fraco":
		ci.draw_line(ey + Vector2(-ex - r * 0.18, -r * 0.30), ey + Vector2(-ex + r * 0.14, -r * 0.20), ink, 2.5)
		ci.draw_line(ey + Vector2(ex + r * 0.18, -r * 0.30), ey + Vector2(ex - r * 0.14, -r * 0.20), ink, 2.5)
	# boca
	var my := c + Vector2(0, r * 0.38)
	match k:
		"espada":
			ci.draw_line(my + Vector2(-r * 0.32, r * 0.08), my + Vector2(r * 0.34, -r * 0.14), ink, 3.0)
		"ouros":
			ci.draw_line(my + Vector2(-r * 0.3, -r * 0.04), my + Vector2(r * 0.3, -r * 0.04), ink, 3.0)
			ci.draw_circle(my + Vector2(r * 0.06, r * 0.1), r * 0.16, Color("e5484d"))
		"fraco":
			ci.draw_arc(my + Vector2(0, r * 0.2), r * 0.28, PI * 1.15, PI * 1.85, 10, ink, 3.0)
		_:
			ci.draw_arc(my + Vector2(0, -r * 0.16), r * 0.3, PI * 0.15, PI * 0.85, 10, ink, 3.0)
	if k == "tres":
		# três dedos levantados em cima da cabeça
		for i in 3:
			var fr := Rect2(c + Vector2(-r * 0.42 + i * r * 0.32, -r * 1.55), Vector2(r * 0.22, r * 0.62))
			ci.draw_style_box(sbc(Color("ffd23f"), 4, Color("b8860b"), 1), fr)

