extends SceneTree
## Conferência visual do Estige: almas derrotadas, alavanca puxada, herói parado em cima de cada ruína.
## Uso: -- <pasta>
var q := 0; var i := 0
func _initialize() -> void: change_scene_to_file("res://cenas/areas/area05_hades.tscn")
func _process(_d: float) -> bool:
	q += 1
	var c := current_scene
	if c == null or not c.has_node("RotaLateral"): return q > 600
	var r = c.get_node("RotaLateral"); var j = c.jogador
	j._protecao = 5.0
	if q == 10:
		for e in get_nodes_in_group(&"inimigos"): e._protecao = 0.0; e.receber_dano(999)
	if q == 40: r.puxar()
	if q >= 240 and q % 40 == 0 and i < r.RUINAS.size():
		var ru: Array = r.RUINAS[i]; j.global_position = Vector2((ru[0] + ru[1]) / 2.0, ru[2] - 60.0); j.velocity = Vector2.ZERO
	if q >= 240 and q % 40 == 30 and i < r.RUINAS.size():
		root.get_texture().get_image().save_png("%s/ruina_%d.png" % [OS.get_cmdline_user_args()[0], i]); print("ruina %d: pé y=%.1f topo=%.1f no chão=%s" % [i, j.global_position.y, r.RUINAS[i][2], j.is_on_floor()]); i += 1
	return i >= 4 or q > 900
