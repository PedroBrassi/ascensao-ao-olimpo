extends SceneTree
## Vitória sobre Hades: golpe final na recuperação → essência salva → "Continuar" abre o portal que caiu e entrar nele leva à área 07 (Poseidon).
var q := 0
func _initialize() -> void: change_scene_to_file("res://cenas/chefes/chefe_hades.tscn")
func _process(_d: float) -> bool:
	q += 1
	var c := current_scene
	if q == 40 and c and "chefe" in c:
		var a = c.chefe; a.vida = 1; a._protecao = 0.0
		print("golpe final aceito=", a.receber_dano(1))
	if q == 400:
		var e = root.get_node("/root/EstadoTeste")
		print("RESULTADO vitoria Hades: essencia=", e.fase_essencia, " resultado=", c.resultado)
		c._continuar()
	if q == 470 and c and "_portal_t" in c and c._portal_t: c._entrar_portal()  # o herói entra no portal
	if q == 560:
		print("RESULTADO vitoria Hades: cena depois = ", current_scene.scene_file_path if current_scene else "-"); return true
	return q > 700
