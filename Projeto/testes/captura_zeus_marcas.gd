extends SceneTree
## Capturas das marcas do raio de Zeus (1º raio e, na fúria, o 2º): k ≈ 0,25 / 0,6 / 0,92 de cada aviso.
## Uso (com janela): godot --path Projeto -s res://testes/captura_zeus_marcas.gd -- <pasta> [furia]
var pasta := ""; var furia := false; var q := 0; var t := 0.0; var feitos := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); pasta = a[0]; furia = a.size() > 1 and a[1] == "furia"
	DirAccess.make_dir_recursive_absolute(pasta)
func _process(dt: float) -> bool:
	q += 1; t += dt
	if q == 1:
		var e = root.get_node("/root/EstadoTeste"); e.limpar(); e.fase_essencia = 4; e.fase_id = "zeus"; e.dificuldade = 0
		change_scene_to_file("res://cenas/chefes/chefe_zeus.tscn"); t = 0.0; return false
	var c := current_scene
	if c == null or c.get("chefe") == null: return false
	var h = c.chefe; c.jogador._protecao = 1.0
	if furia and not feitos.has("f") and t > 1.0: feitos["f"] = true; h._protecao = 0.0; h.receber_dano(h.vida - h.vida_maxima / 2)
	if h.atual == "raio" and h.fase == 1:   # PREPARANDO
		var prep: float = h.preparacao if h._raios == 0 else h.preparacao_segundo_raio
		var k: float = 1.0 - h.tempo / prep
		for alvo in [0.25, 0.6, 0.92]:
			var n := "r%d_k%02d" % [h._raios + 1, int(alvo * 100)]
			if k >= alvo and not feitos.has(n): feitos[n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n])
	if h.fase == 3 and h._raios == 1 and not feitos.has("abertura"): feitos["abertura"] = t
	if feitos.has("abertura") and t > feitos.abertura + 0.4 and not feitos.has("ab"): feitos["ab"] = true; root.get_texture().get_image().save_png("%s/abertura.png" % pasta)
	var precisa: int = 7 if furia else 3
	return feitos.keys().filter(func(k2): return k2.begins_with("r")).size() >= precisa and (not furia or feitos.has("ab")) or t > 40.0
