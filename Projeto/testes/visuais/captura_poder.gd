extends SceneTree
## Captura do poder roubado em uso: herói com o poder da fase (essência N) e o ícone no HUD.
## Uso: -- <cena> <essencia> <pasta>   (captura antes, com o poder ativo e no instante de um bloqueio/uso)
var q := 0
func _process(_d: float) -> bool:
	q += 1
	var a := OS.get_cmdline_user_args(); var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1: e.fase_essencia = int(a[1]); change_scene_to_file(a[0]); return false
	var c := current_scene
	if c == null or not ("jogador" in c) or c.jogador == null: return q > 600
	for i in get_nodes_in_group(&"inimigos"): i._protecao = 5.0
	if q == 30: root.get_texture().get_image().save_png(a[2] + "/poder_0.png"); Input.action_press("magia")
	if q == 33: root.get_texture().get_image().save_png(a[2] + "/poder_1.png")
	if q == 36: root.get_texture().get_image().save_png(a[2] + "/poder_1b.png"); c.jogador._protecao = 0.0; c.jogador.receber_dano(1)
	if q == 39: root.get_texture().get_image().save_png(a[2] + "/poder_2.png"); Input.action_release("magia")
	if q == 70: root.get_texture().get_image().save_png(a[2] + "/poder_3.png"); return true
	return false
