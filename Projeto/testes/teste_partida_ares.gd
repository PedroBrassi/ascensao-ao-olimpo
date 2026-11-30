extends SceneTree
## Partida normal dos Portões até a arena de Ares: inimigos visíveis, tudo pelas TECLAS (A/D andar, J atacar,
## K ou L magia), nada de teletransporte nem dano direto. Serve de teste (30 e 60 FPS) e de gravação.
## Checa: a muralha barra a passagem a pé enquanto acesa; a Bênção atravessa (com a tecla remapeada em L, K não
## dispara); o vigia cai pela Bênção; os espartanos caem no ciclo aviso → recuo → abertura; o herói não passa da
## grade enquanto não houver folga visível embaixo dela e só sai depois; antecâmara (atrair a estocada, sair da
## faixa, Bênção na recuperação → engrenagem → grade); chegada à arena.
## Uso: godot [--fixed-fps 30|60] --path Projeto -s res://testes/teste_partida_ares.gd -- <normal|remap> [inicio: portoes|antecamara] [pasta_capturas]
var modo := "normal"; var inicio := "portoes"; var saida := ""
var t := 0.0; var q := 0; var d := {}; var marca := 0.0; var etapa := 0
var teclas := {}   # tecla → pressionada
var cena_ant := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0: modo = a[0]
	if a.size() > 1: inicio = a[1]
	if a.size() > 2: saida = a[2]; DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _tecla(k: int, p: bool) -> void:
	if teclas.get(k, false) == p: return
	teclas[k] = p
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _toque(k: int) -> void:   # aperta e solta no quadro seguinte
	if teclas.get(k, false): return
	_tecla(k, true); d["soltar_%d" % k] = q + 2
func _mag() -> int: return KEY_L if modo == "remap" else KEY_K
func _andar(dir: int) -> void:   # -1 esquerda, 0 parado, 1 direita
	_tecla(KEY_A, dir < 0); _tecla(KEY_D, dir > 0)
func _ir(j, x: float, tol: float = 8.0) -> bool:
	var dx: float = x - j.global_position.x
	if absf(dx) < tol: _andar(0); return true
	_andar(1 if dx > 0 else -1); return false
func _virar_direita(j) -> void:   # um toque curto em D para olhar para a direita
	if j.get_node("Visual").scale.x < 0: _tecla(KEY_D, true); d["soltar_%d" % KEY_D] = q + 2

## Gravação em trechos (o renderizador por software da máquina de testes leva ~0,35 s por quadro com o fogo 3D):
## GRAVAR_DE/GRAVAR_ATE (s de jogo) — fora do trecho a tela não é desenhada (a lógica é a mesma, determinística);
## o vídeo de cada execução é cortado no trecho e os trechos são emendados.
func _janela() -> void:
	var de: String = OS.get_environment("GRAVAR_DE"); var ate: String = OS.get_environment("GRAVAR_ATE")
	if de == "" and ate == "": return
	var dentro: bool = t >= (float(de) if de != "" else 0.0) and t <= (float(ate) if ate != "" else 1e9)
	if RenderingServer.render_loop_enabled != dentro: RenderingServer.render_loop_enabled = dentro
	if ate != "" and t > float(ate) + 0.2: print("RESULTADO trecho gravado até %.1f s" % t); quit()

func _process(dt: float) -> bool:
	q += 1; t += dt
	_janela()
	for k in teclas.keys():
		if d.has("soltar_%d" % k) and q >= d["soltar_%d" % k]: d.erase("soltar_%d" % k); _tecla(k, false)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 1; e.fase_id = "ares"; e.conversa_afrodite = true
		if modo == "remap": Controles.definir("magia", KEY_L)
		if inicio == "antecamara": e.entrada_pendente = "ares"; change_scene_to_file("res://cenas/areas/antecamara_ares.tscn")
		else: change_scene_to_file("res://cenas/areas/area03_ares.tscn")
		return false
	var c := current_scene
	if c == null or c.get("jogador") == null: return false
	var nome: String = c.scene_file_path
	if nome != cena_ant: cena_ant = nome; marca = t; etapa = 0; d["t_" + nome.get_file()] = t
	var j = c.jogador
	if j.vida < d.get("vmin", 99): d["vmin"] = j.vida
	if nome.ends_with("area03_ares.tscn"): return _portoes(c, j)
	if nome.ends_with("antecamara_ares.tscn"):
		if inicio == "portoes" and OS.get_environment("PARAR_NA_ANTECAMARA") != "" and t - marca > 1.0:   # gravação em dois trechos
			print("RESULTADO trecho Portões: chegou à antecâmara | barreira x máx=%.0f | Bênção atravessou %s× | vida mínima=%s | grade: x máx antes da folga=%.0f, liberou aos %.2f s com %.0f px, saiu aos %.2f s livre=%s" % [d.get("max_x_fogo", -1.0), d.get("atravessou", "-"), d.get("vmin", "-"), d.get("max_x_grade", -1.0), d.get("livre_t", -1.0), d.get("folga_livre", -1.0), d.get("saiu", -1.0), d.get("saiu_livre", "-")])
			return true
		return _antecamara(c, j)
	if nome.ends_with("chefe_ares.tscn"):
		_andar(0)
		if t - marca > 1.0: _cap("6_arena")
		if t - marca > 2.0: _fim(c, e); return true
		return false
	return t > 240.0

func _portoes(c, j) -> bool:
	var s: float = t - marca
	match etapa:
		0:  # anda contra o fogo por 3 s: a muralha barra
			_andar(1); d["max_x_fogo"] = maxf(d.get("max_x_fogo", 0.0), j.global_position.x)
			if s > 1.2: _cap("1_barrado")
			if s > 3.0: _andar(0); etapa = 1; marca = t; d["k_antes"] = j.get_node("Bencao").recarga if j.has_node("Bencao") else -1.0
		1:  # Bênção através do fogo (com remap: K primeiro, que não deve disparar)
			if modo == "remap" and s > 0.2 and not d.has("k_testado"): d["k_testado"] = true; _toque(KEY_K)
			if modo == "remap" and s > 0.5 and not d.has("k_ok"): d["k_ok"] = true; d["k_disparou"] = c._fogo.atravessaram > 0 or (j.has_node("Bencao") and j.get_node("Bencao").recarga > 0.0)
			if s > 0.8 and not d.has("tiro1"): d["tiro1"] = s; _toque(_mag())
			if d.has("tiro1") and s > d.tiro1 + 0.15: _cap("2_bencao_no_fogo")
			if d.has("tiro1") and s > d.tiro1 + 1.7 and not d.has("tiro2"): d["tiro2"] = s; _toque(_mag())
			if c._fogo._apagando >= 0.0 and not d.has("apagou"): d["apagou"] = s; d["atravessou"] = c._fogo.atravessaram
			if d.has("apagou") and s > d.apagou + 2.4: _cap("3_brasas"); etapa = 2; marca = t
			if s > 12.0: print("FALHA: o vigia não caiu"); return true
		2:  # espartanos: ciclo aviso → recuo → abertura
			var vivos: Array = c.get_tree().get_nodes_in_group(&"inimigos").filter(func(x): return not x.derrotado)
			if vivos.is_empty():
				if c.portao3d.estado >= 1: etapa = 3; marca = t; d["t_portao"] = t
				else: _ir(j, 700.0)
				return false
			var en = vivos[0]
			for v in vivos: if absf(v.global_position.x - j.global_position.x) < absf(en.global_position.x - j.global_position.x): en = v
			var dx: float = en.global_position.x - j.global_position.x; var dist: float = absf(dx); var lado: int = 1 if dx > 0 else -1
			if OS.get_environment("DEPURAR") != "" and q % 15 == 0: print("  t=%.1f j=%.0f vida=%d en=%s x=%.0f fase=%d vida=%d vis=%s" % [t, j.global_position.x, j.vida, en.tipo_ataque, en.global_position.x, en.fase, en.vida, en.visible])
			match en.fase:
				1, 2:  # aviso/golpe: sai da faixa (perto da parede, tenta o lado de cá até onde der)
					if dist < 300.0 and not (lado > 0 and j.global_position.x < 250.0): _andar(-lado)
					else: _andar(0)
					if not d.has("cap_esq"): _cap("4_estocada_aviso"); d["cap_esq"] = 1
				3:  # recuperação: chega e ataca
					if dist > 62.0: _andar(lado)
					else:
						_andar(0)
						if j.get_node("Visual").scale.x * lado < 0: _tecla(KEY_D if lado > 0 else KEY_A, true); d["soltar_%d" % (KEY_D if lado > 0 else KEY_A)] = q + 2
						elif q % 6 == 0: _toque(KEY_J)
				_:  # espera: chega perto da borda do alcance e segura a posição (recuar aqui só encurrala o herói)
					if dist > 215.0: _andar(lado)
					else: _andar(0)
			if t - marca > 70.0: print("FALHA: espartanos não caíram"); return true
		3:  # portão: anda contra a grade enquanto sobe; só sai com folga visível
			_andar(1)
			var livre: bool = c.portao3d.altura_livre_px() >= c.portao3d.ALTURA_LIVRE_PX
			if not livre: d["max_x_grade"] = maxf(d.get("max_x_grade", 0.0), j.global_position.x); d["folga_fechado"] = c.portao3d.altura_livre_px()
			elif not d.has("livre_t"): d["livre_t"] = t - d.t_portao; d["folga_livre"] = c.portao3d.altura_livre_px()
			if s > 1.0: _cap("5_grade_subindo")
			if c.resultado != "" and not d.has("saiu"): d["saiu"] = t - d.t_portao; d["saiu_livre"] = livre
	return false

func _antecamara(c, j) -> bool:
	var s: float = t - marca
	var g = c.guarda
	if OS.get_environment("DEPURAR") != "" and q % 30 == 0: print("DBG t=%.1f etapa=%d x=%d guarda=%s fase=%s aberta=%s livre=%s mec=%s tent=%s" % [t, etapa, int(j.global_position.x), int(g.global_position.x) if is_instance_valid(g) else -1, g.fase if is_instance_valid(g) else -1, c.aberta, c.livre, c.mecanismo.acionado_ja, d.get("ante_tentativas", 0)])
	match etapa:
		0:   # olha o guarda e atrai a estocada
			if s < 1.5: _andar(0); return false
			if is_instance_valid(g) and g.fase in [1, 2]: etapa = 1; marca = t; _cap("7_ante_estocada"); return false
			_ir(j, 655.0)
		1:   # sai da faixa
			_ir(j, 500.0)
			if is_instance_valid(g) and g.fase == 3 and j.global_position.x < 560.0: etapa = 2; marca = t
		2:   # vira para a direita e lança a Bênção na recuperação
			_andar(0); _virar_direita(j)
			if s > 0.08 and not d.has("tiro_ante"): d["tiro_ante"] = true; _toque(_mag())
			if c.aberta: etapa = 3; marca = t; d["ante_abriu"] = true; _cap("8_ante_engrenagem")
			if s > 2.5 and not c.aberta: etapa = 0; marca = t; d.erase("tiro_ante"); d["ante_tentativas"] = d.get("ante_tentativas", 0) + 1
		3:   # espera a passagem e entra
			if c.livre: _andar(1); _cap("9_ante_aberta")
			else: _andar(0)
	if t - marca > 40.0: print("FALHA: antecâmara travou"); return true
	return false

func _fim(c, e) -> void:
	var fps: String = OS.get_environment("FPS") if OS.get_environment("FPS") != "" else "?"
	print("RESULTADO partida %s (%s FPS, início %s): barreira: x máximo andando contra o fogo=%.0f (fogo em 640) | Bênção atravessou %s× e o vigia caiu=%s | K disparou com magia em L=%s | espartanos vencidos pelo ciclo, vida mínima=%s | grade: x máximo antes da folga=%.0f (parede em 1000), folga liberou aos %.2f s com %.0f px (exige %.0f), saiu aos %.2f s com a passagem livre=%s | antecâmara abriu=%s (tentativas extras %d) | arena=%s" % [
		modo, fps, inicio, d.get("max_x_fogo", -1.0), d.get("atravessou", "-"), d.has("apagou"), d.get("k_disparou", "-"), d.get("vmin", "-"),
		d.get("max_x_grade", -1.0), d.get("livre_t", -1.0), d.get("folga_livre", -1.0), c.get("portao3d").ALTURA_LIVRE_PX if c.get("portao3d") else 122.0,
		d.get("saiu", -1.0), d.get("saiu_livre", "-"), d.get("ante_abriu", false), d.get("ante_tentativas", 0), c.scene_file_path.get_file()])
