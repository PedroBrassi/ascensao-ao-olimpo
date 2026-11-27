extends SceneTree
## Vitória sobre Ares: golpe final na abertura → essência 2 salva → o jogo salvo já aponta para os Arquivos Militares (a fortaleza cai depois do painel).
var q := 0
var bateu := false
func _initialize() -> void: change_scene_to_file("res://cenas/chefes/chefe_ares.tscn")
func _process(_d: float) -> bool:
	q += 1
	var c := current_scene
	var n = c.get("_narr") if c else null   # rendição: fala pulada e o golpe final (detalhado em teste_ares_narrativa.gd)
	if not bateu and n and n.estado == "luta" and q > 40:
		bateu = true; var a = c.chefe; a.vida = 2; a.fase = 3; a.tempo = 1.0; a._protecao = 0.0; a.escudo_frontal = false  # guarda aberta
		print("golpe na abertura aceito=", a.receber_dano(1))
	if n and n.estado == "rendicao" and n.dialogo.ativo: n.dialogo.pular()
	if n and n.estado == "armado": n._golpe_final()
	if q > 60 and c.hud._resultado.visible:   # o painel vem depois da absorção
		var e = root.get_node("/root/EstadoTeste")
		print("RESULTADO vitoria Ares: essencia=", e.fase_essencia, " resultado=", c.resultado)
		# o resto (absorção, fortaleza, Arquivos, Estige) é coberto por teste_ares_narrativa.gd
		print("RESULTADO vitoria Ares: cena salva = ", e.cena_atual, " | próxima = ", c.proxima_cena); return true
	return q > 1500
