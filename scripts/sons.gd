extends Node
# Sons criados por código, sem arquivos.

const TAXA = 22050
var tocadores = []
var prontos = {}
var vez = 0
var ligado = true


func _ready():
	for i in range(8):
		var t = AudioStreamPlayer.new()
		add_child(t)
		tocadores.append(t)


func tom(de, ate, dur, forma = "seno", volume = 0.35):
	if not ligado:
		return
	var chave = "%d_%d_%d_%s" % [int(de), int(ate), int(dur * 1000), forma]
	if not prontos.has(chave):
		prontos[chave] = cria(de, ate, dur, forma)
	var t = tocadores[vez]
	vez = (vez + 1) % tocadores.size()
	t.stream = prontos[chave]
	t.volume_db = linear_to_db(volume)
	t.play()


func cria(de, ate, dur, forma):
	var n = int(dur * TAXA)
	var dados = PackedByteArray()
	dados.resize(n * 2)
	var fase = 0.0
	for i in range(n):
		var p = float(i) / n
		fase += lerpf(de, ate, p) / TAXA
		var v = sin(fase * TAU)
		if forma == "sino":
			v = v * 0.7 + sin(fase * TAU * 2.76) * 0.3 * (1.0 - p)
		elif forma == "ruido":
			v = v * 0.5 + randf_range(-0.5, 0.5)
		elif forma == "quadrado":
			v = signf(v) * 0.5
		v *= pow(1.0 - p, 2.0) * minf(1.0, i / 60.0)
		dados.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 30000.0))
	var s = AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = TAXA
	s.data = dados
	return s


func vibra(ms):
	if ligado:
		Input.vibrate_handheld(ms)


func fanfarra():
	for f in [523, 659, 784, 1046]:
		tom(f, f, 0.45, "sino", 0.4)
		await get_tree().create_timer(0.12).timeout
