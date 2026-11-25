extends SceneTree
## Captura do Salto da Maré na Subida (essência 4): parado (gotas nos tornozelos), 1º pulo, 2º pulo (jorro), topo.
## Uso: -- <pasta>
var q := 0
func _process(_d: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste"); var a := OS.get_cmdline_user_args()
	if e == null: return false
	if q == 1: e.fase_essencia = 4; change_scene_to_file("res://cenas/areas/subida_olimpo.tscn"); return false
	var c := current_scene
	if c == null or not ("jogador" in c) or c.jogador == null: return q > 600
	c._relogio = 99.0
	if q == 20: c.jogador.global_position = Vector2(1000, c.CAMINHO[2].y - 30.0)
	if q == 40: root.get_texture().get_image().save_png(a[0] + "/salto_0.png"); Input.action_press("pular")
	if q == 48: root.get_texture().get_image().save_png(a[0] + "/salto_1.png"); Input.action_release("pular")
	if q == 52: Input.action_press("pular")
	if q == 55: root.get_texture().get_image().save_png(a[0] + "/salto_2.png")
	if q == 66: root.get_texture().get_image().save_png(a[0] + "/salto_3.png"); Input.action_release("pular"); return true
	return false
