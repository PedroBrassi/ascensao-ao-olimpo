extends SceneTree
## Captura de revisão dos modelos provisórios do Tripo (v017) na câmera do jogo: travessia de Poseidon com o herói
## parado na plataforma curta (x 495) — quadro "parado" aos 1,5 s e "anuncio" quando o altar acumula a água.
## Uso: [TRIPO_V017=1] godot --rendering-driver opengl3 --resolution 1280x720 --path Projeto -s res://testes/captura_tripo_v017.gd -- <pasta> <prefixo>
var q := 0; var saida := ""; var pref := ""; var feitos := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0]; pref = a[1] if a.size() > 1 else "x"
	DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/areas/travessia_poseidon.tscn")
func _cap(n: String) -> void:
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [saida, pref, n]); feitos[n] = true
func _process(_dt: float) -> bool:
	q += 1
	var c := current_scene
	if c == null or c.get("jogador") == null: return false
	var j = c.jogador; j._protecao = 1.0
	if q < 20: j.global_position = Vector2(495, 540); j.velocity = Vector2.ZERO
	if q == 45 and not feitos.has("parado"): _cap("parado")
	if c._anunciando and c._relogio_onda < 0.35 * c.aviso_onda and not feitos.has("anuncio"): _cap("anuncio")
	if feitos.has("anuncio") and not feitos.has("onda"):
		for n in c.get_children():
			if n is Area2D and n.get("direcao") != null and n.global_position.x < 820.0: _cap("onda"); break
	if feitos.size() >= 3 or q > 900:
		print("CAPTURAS ", feitos.keys()); return true
	return false
