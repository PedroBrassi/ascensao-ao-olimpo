extends SceneTree
## Clipe do Escudo de Ares contra Hades (essência 2): o herói ergue o escudo quando o golpe sai e bloqueia.
## Uso (com --write-movie): -- <segundos>
var q := 0; var t := 0.0
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1: e.fase_essencia = 2; change_scene_to_file("res://cenas/chefes/chefe_hades.tscn"); return false
	var c := current_scene
	if c == null or not ("chefe" in c) or c.chefe == null: return t > 30
	var ch = c.chefe; var j = c.jogador
	if q == 5: j.global_position.x = ch.global_position.x - 230
	var golpe: bool = ch.fase == ch.Fase.GOLPE or (ch.fase == ch.Fase.PREPARANDO and ch.tempo < 0.12)
	if golpe: Input.action_press("magia")
	else: Input.action_release("magia")
	return t > float(OS.get_cmdline_user_args()[0])
