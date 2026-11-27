extends SceneTree
## Morte do chefe: o corpo se desfaz no elemento do deus. Uso: godot --fixed-fps 30 --path Projeto
##   -s res://testes/teste_desintegrar.gd -- <cena_do_chefe> [pasta]   (captura 5 quadros a partir da morte)
var q := 0; var cena := ""; var saida := ""; var morte := -1
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); cena = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file(cena)
func _process(_dt: float) -> bool:
	q += 1
	var c := current_scene
	if c == null or not ("chefe" in c) or c.chefe == null: return q > 600
	var ch = c.chefe
	c.jogador._protecao = 5.0
	if q == 22: c.jogador.global_position.x = ch.global_position.x - 260.0
	var n = c.get("_narr")   # deuses com conversa de abertura: pula as falas e espera a luta começar
	if n and n.get("dialogo") and n.dialogo.ativo: n.dialogo.pular()
	if q >= 40 and morte < 0 and (n == null or n.estado == "luta"):   # só o efeito: sem a parada com 1 de vida das cenas de vitória (cobertas pelos testes de narrativa)
		if "vida_minima" in ch: ch.vida_minima = 0
		ch._protecao = 0.0; ch.escudo_frontal = false; ch.vida = 1; ch.receber_dano(1); morte = q
	if morte > 0:
		var k := q - morte
		if saida != "" and k in [10, 24, 34, 44, 60]: root.get_texture().get_image().save_png("%s/morte_%02d.png" % [saida, k])
		if k == 75:
			print("RESULTADO desintegrar %s: elemento=%s desfaz=%.2f corpo visível=%s partículas=%d" % [cena.get_file(), ch.desintegracao, ch._desfaz, ch.sprite.visible, ch._fxp.size()])
			return true
	return q > 900
