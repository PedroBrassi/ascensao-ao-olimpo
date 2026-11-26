extends SceneTree
## Jardim sem Ponto Seguro. Uso: godot --headless --fixed-fps 30 --path Projeto -s res://testes/teste_jardim_retomada.gd -- <morte_menu|save_antigo>
## morte_menu: no Jardim, morre → "Tentar de novo" volta à entrada (vida cheia) → menu → Continuar → Jardim na entrada
## save_antigo: save com checkpoint_ativo=true e sem cena → carregar → Continuar abre o Jardim pela entrada; espelho e portal funcionam
var modo := ""; var q := 0; var f := 0; var d := {}; var marca := 0
const ARQ := "user://progresso_v1.json"
func _initialize() -> void:
	modo = OS.get_cmdline_user_args()[0]
func _process(_dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	var c := current_scene
	match f:
		0:
			if modo == "save_antigo":
				var fa := FileAccess.open(ARQ, FileAccess.WRITE)
				fa.store_string('{"versao":1,"fase":"jardim_espinheiro","checkpoint_ativo":true,"inimigo_derrotado":false,"fase_essencia":0,"tentativas":3,"fase_id":"afrodite","espelho_resolvido":true}'); fa.close()
				e.carregar(); d["cena_carregada"] = e.cena_atual; d["msg"] = e.mensagem
				change_scene_to_file("res://cenas/menu_inicial.tscn"); f = 10; marca = q
			else:
				e.limpar(); e.fase_essencia = 0; change_scene_to_file("res://cenas/teste_afrodite.tscn"); f = 1; marca = q
		1:
			if c and c.scene_file_path.ends_with("teste_afrodite.tscn") and q > marca + 20:
				d["sem_pedestal"] = c.get_node_or_null("Checkpoint") == null
				c.jogador.global_position.x = 700.0  # longe da entrada
				c.jogador._protecao = 0.0; c.jogador.vida = 1; c.jogador.receber_dano(1); f = 2; marca = q
		2:
			if q == marca + 45:
				d["desc"] = c.get_node("HUD/Resultado/Descricao").text.replace("\n", " ")
				c.get_node("HUD/Resultado/Reiniciar").pressed.emit(); f = 3; marca = q
		3:
			if q == marca + 25:
				d["x_retorno"] = c.jogador.global_position.x; d["vida"] = c.jogador.vida
				change_scene_to_file("res://cenas/menu_inicial.tscn"); f = 10; marca = q
		10:
			if c and c.scene_file_path.ends_with("menu_inicial.tscn") and q > marca + 10:
				d["botao"] = c.get_node("Continuar").text; c.continuar(); f = 11; marca = q
		11:
			if c and c.scene_file_path.ends_with("teste_afrodite.tscn") and q > marca + 20:
				d["x_retomada"] = c.jogador.global_position.x; d["espelho"] = c.espelho.resolvido
				if modo == "morte_menu":
					print("RESULTADO morte_menu: pedestal removido=%s | derrota='%s' | volta x=%.0f vida=%d | menu='%s' | retomada x=%.0f" % [d.sem_pedestal, d.desc, d.x_retorno, d.vida, d.botao, d.x_retomada]); return true
				print("RESULTADO save_antigo: cena carregada='%s' | msg='%s' | menu='%s' | retomada no Jardim x=%.0f | espelho resolvido mantido=%s" % [d.cena_carregada, d.msg, d.botao, d.x_retomada, d.espelho]); return true
	return q > 1500
