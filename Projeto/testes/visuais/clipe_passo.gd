extends SceneTree
## Clipe do Passo das Sombras contra Poseidon (essência 3): quando o golpe vai sair, o herói vira névoa e atravessa
## o chefe para o outro lado. Uso (com --write-movie): -- <segundos>
var q := 0; var t := 0.0; var ultimo := -1
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1: e.fase_essencia = 3; change_scene_to_file("res://cenas/chefes/chefe_poseidon.tscn"); return false
	var c := current_scene
	if c == null or not ("chefe" in c) or c.chefe == null: return t > 30
	var ch = c.chefe; var j = c.jogador
	if q == 5: j.global_position.x = ch.global_position.x - 200
	var lado: float = signf(ch.global_position.x - j.global_position.x)
	if not j.get_node("Passo").em_nevoa(): j.get_node("Visual").scale.x = lado  # sempre de frente para o deus
	var hora: bool = ch.fase == ch.Fase.PREPARANDO and ch.tempo < 0.1 and absf(ch.global_position.x - j.global_position.x) < 260
	if hora and q - ultimo > 30: Input.action_press("magia"); ultimo = q
	elif q - ultimo > 2: Input.action_release("magia")
	return t > float(OS.get_cmdline_user_args()[0])
