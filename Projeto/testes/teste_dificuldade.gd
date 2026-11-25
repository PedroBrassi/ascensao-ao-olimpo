extends SceneTree
## Dificuldade. Uso: godot --headless --fixed-fps 60 --path Projeto -s res://testes/teste_dificuldade.gd -- <menu|medio|dificil|facil>
## menu: Novo jogo → painel de escolha → "Difícil" → save com dificuldade 2 (e volta 2 ao carregar)
## medio/facil: na arena de Ares, dica() só aparece no Fácil; o chefe mantém os valores originais
## dificil: na arena de Ares o deus fica mais rápido (preparação ×0,7) e o golpe tira 2 de vida
var cen := ""; var q := 0; var d := {}
func _initialize() -> void:
	cen = OS.get_cmdline_user_args()[0]
	if cen == "menu": change_scene_to_file("res://cenas/menu_inicial.tscn")
func _process(_d: float) -> bool:
	q += 1
	if q == 1 and cen != "menu":  # (o autoload ainda não existe em _initialize)
		root.get_node("/root/EstadoTeste").dificuldade = {"facil": 0, "medio": 1, "dificil": 2}[cen]
		change_scene_to_file("res://cenas/chefes/chefe_ares.tscn"); return false
	var c := current_scene; var e = root.get_node("/root/EstadoTeste")
	if c == null: return false
	if cen == "menu":
		if q == 10: c._abrir_escolha(); d["painel"] = c._escolha.visible
		if q == 14: (c._escolha.find_child("Dif2", true, false) as Button).pressed.emit()
		if q == 30:
			var lido = JSON.parse_string(FileAccess.get_file_as_string("user://progresso_v1.json"))
			e.carregar()
			print("RESULTADO menu: painel aberto=%s | salvo dificuldade=%s | carregado=%d | cena=%s" % [d.painel, str(lido.get("dificuldade")), e.dificuldade, c.scene_file_path]); return true
		return false
	if q == 20:
		var ch = c.chefe; var j = c.jogador
		d["prep"] = ch.preparacao; d["dano"] = ch.dano
		c.hud.dica("teste de dica", 2.0); d["dica"] = c.hud.get_node("Raiz").get_node_or_null("Dica") != null
		var v0: int = j.vida; j._protecao = 0.0; j.receber_dano(ch.dano); d["perdeu"] = v0 - j.vida
	if q == 30:
		print("RESULTADO %s: dicas=%s | preparação do deus=%.2f | dano=%d | vida perdida num golpe=%d" % [cen, d.dica, d.prep, d.dano, d.perdeu]); return true
	return q > 300
