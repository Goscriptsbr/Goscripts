extends SceneTree
# Tira fotos das telas para conferir o visual. A pasta vem da variável FOTOS.


func _initialize():
	roda()


func foto(nome):
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_environment("FOTOS") + "/" + nome + ".png")


func roda():
	await process_frame
	var tela = load("res://main.tscn").instantiate()
	root.add_child(tela)
	await create_timer(0.9).timeout
	await foto("1_abertura")
	await create_timer(1.8).timeout
	await foto("2_inicio")
	tela.obra = 8
	tela.inicio()
	await create_timer(1.0).timeout
	await foto("3_portal")
	tela.expedicao()
	await create_timer(0.5).timeout
	await foto("4_expedicao")
	tela.convite(1)
	await create_timer(0.5).timeout
	await foto("5_convite")
	tela.comeca(8)
	await create_timer(1.6).timeout
	await foto("6_jogo")
	var tab = tela.tab
	var n = 0
	for i in range(8, 24):
		if n < 4 and tab.m.g[i] != null and tab.m.g[i].s == "":
			tab.nos[tab.m.g[i].id].queue_free()
			tab.nos.erase(tab.m.g[i].id)
			tab.m.g[i] = tab.m.nova(["b", "h", "p", "m"][n])
			tab.faz_no(tab.m.g[i], tab.centro(i))
			n += 1
	await foto("7_poderes")
	tab.joga(8, 9)
	await create_timer(0.4).timeout
	await foto("8_explosao")
	await create_timer(4.0).timeout
	tab.acabou = true
	tela.derrota()
	await create_timer(0.5).timeout
	await foto("9_derrota")
	quit(0)
