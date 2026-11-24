extends SceneTree
## Vitória sobre Ares: golpe final na abertura → essência 2 salva → "Continuar" abre o portal que caiu e entrar nele leva à área 05 (Hades).
var q := 0
func _initialize() -> void: change_scene_to_file("res://cenas/chefes/chefe_ares.tscn")
func _process(_d: float) -> bool:
	q += 1
	var c := current_scene
	if q == 40 and c and "chefe" in c:
		var a = c.chefe; a.vida = 1; a.fase = 3; a.tempo = 1.0; a._protecao = 0.0  # guarda aberta
		print("golpe na abertura aceito=", a.receber_dano(1))
	if q == 400:
		var e = root.get_node("/root/EstadoTeste")
		print("RESULTADO vitoria Ares: essencia=", e.fase_essencia, " resultado=", c.resultado)
		c._continuar()
	if q == 470 and c and "_portal_t" in c and c._portal_t: c._entrar_portal()  # o herói entra no portal
	if q == 560:
		print("RESULTADO vitoria Ares: cena depois = ", current_scene.scene_file_path if current_scene else "-"); return true
	return q > 700
