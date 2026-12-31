extends SceneTree
# Teste sem tela: abre cada tela e joga uma fase de verdade. Uso: godot --headless -s tests/teste.gd


func _initialize():
	roda()


func roda():
	await process_frame
	var tela = load("res://main.tscn").instantiate()
	root.add_child(tela)
	await create_timer(2.0).timeout
	for d in range(9):
		tela.obra = d
		tela.inicio()
		await process_frame
	tela.expedicao()
	tela.escolhe_fase()
	for n in [1, 5, 10, 14]:
		tela.convite(n)
		await process_frame
		tela.comeca(n)
		await create_timer(1.0).timeout
		var passos = 0
		while passos < 40 and tela.tab != null and not tela.tab.acabou:
			var b = tela.tab.m.best()
			if b != null:
				await tela.tab.joga(b.a, b.b)
			passos += 1
			await process_frame
		for i in range(72):
			if (tela.tab.m.g[i] == null) != (tela.tab.m.box[i] > 0):
				print("FALHOU: casa ", i)
				quit(1)
				return
		if tela.tab.nos.size() + tela.tab.baus.size() != 72 and not tela.tab.ocupado:
			print("FALHOU: desenho diferente do motor")
			quit(1)
			return
		print("fase ", n, " jogada em ", passos, " passos, metas ", tela.tab.m.goals)
		await create_timer(4.0).timeout
	print("TESTE OK")
	quit(0)
