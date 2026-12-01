extends SceneTree
## Combate completo contra Zeus, do início à rendição, só por teclas (A/D, espaço, J) — sem invulnerabilidade e sem dano
## aplicado pelo teste. O robô lê os avisos como um jogador:
##   raio      → se está na marca, sai pelo lado mais perto da borda (ou pelo outro, se der na parede);
##   varrida   → recua para fora do arco (o alcance no chão mostra até onde vai);
##   descarga  → fica na faixa e pula por cima quando a ponta do cajado está para soltar (faltando ~0,15 s);
##   abertura  → aproxima e golpeia com toques novos; quando a guarda fecha, volta para a média distância.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_zeus_combate.gd -- <dificuldade 1|2> [pasta]
var dif := 1; var saida := ""; var q := 0; var t := 0.0; var d := {}; var segurando := {}
var golpes_sofridos := 0; var acertos := 0; var vida_ant := 3
var por_ataque := {}   # nome → [vezes, golpes sofridos]
var REACAO: float = float(OS.get_environment("REACAO")) if OS.get_environment("REACAO") != "" else 0.2
var aberturas := 0; var contra := 0; var duplos := 0; var sem_pulo := false
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); dif = int(a[0]); sem_pulo = a.size() > 1 and a[1] == "sem_pulo"; saida = a[1] if a.size() > 1 and not sem_pulo else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n]); print("CAP ", n, " t=", snappedf(t, 0.01))
func _tecla(k: int, p: bool) -> void:
	if segurando.get(k, false) == p: return
	segurando[k] = p
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _toque(k: int, quadros: int = 2) -> void: _tecla(k, true); d["solta_%d" % k] = q + quadros
func _parar() -> void: _tecla(KEY_D, false); _tecla(KEY_A, false)
func _ir(j, x: float, tol: float = 10.0) -> bool:
	x = clampf(x, 200.0, 1110.0)
	var dx: float = x - j.global_position.x
	_tecla(KEY_D, dx > tol); _tecla(KEY_A, dx < -tol)
	return absf(dx) <= tol
func _process(dt: float) -> bool:
	q += 1; t += dt
	for k in d.keys():
		if k.begins_with("solta_") and q >= d[k]: _tecla(int(k.substr(6)), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 4; e.fase_id = "zeus"; e.dificuldade = dif; e.dicas_vistas = {}
		Controles.restaurar_padrao()
		change_scene_to_file("res://cenas/chefes/chefe_zeus.tscn"); return false
	var c := current_scene
	if c == null or c.get("chefe") == null or c.chefe == null: return false
	var h = c.chefe; var j = c.jogador; var n = c.get("_narr")
	if not d.has("ligou"):
		d["ligou"] = true; vida_ant = j.vida; d["vida0"] = j.vida
		j.vida_alterada.connect(func(a, _m):
			if a < vida_ant:
				golpes_sofridos += 1; var at: String = h.atual if h.fase in [1, 2] else "contato"
				print("GOLPE em t=%.2f: %s raios=%d fase=%d herói x=%.0f y=%.0f zeus x=%.0f alvo=%.0f" % [t, h.atual, h._raios, h.fase, j.global_position.x, j.global_position.y, h.global_position.x, h.alvo_raio.x])
				por_ataque[at] = por_ataque.get(at, [0, 0]); por_ataque[at][1] += 1
			vida_ant = a)
		h.vida_alterada.connect(func(_a, _m): acertos += 1)
		h.abriu_guarda.connect(func(): aberturas += 1)
		h.preparando.connect(func(): por_ataque[h.atual] = por_ataque.get(h.atual, [0, 0]); por_ataque[h.atual][0] += 1)
	if j.derrotado or c.get("resultado") == "derrota":
		_fim(c, h, j, "MORREU"); return true
	if n and n.estado != "luta":
		_fim(c, h, j, "rendição"); return true
	if t > 240.0: _fim(c, h, j, "tempo esgotado"); return true
	var fase: int = h.fase   # 0 espera, 1 preparando, 2 golpe, 3 recuperando
	var lado_h: float = signf(j.global_position.x - h.global_position.x)
	var dist: float = absf(j.global_position.x - h.global_position.x)
	if fase == 1 or fase == 2:
		var ch := "av_%d_%s_%d" % [h.log_ataques.size(), h.atual, h._raios]
		if not d.has(ch):
			d[ch] = t
			if h.atual == "raio" and h._raios == 1: duplos += 1
		var reagir: bool = t > d[ch] + REACAO   # tempo de reação depois de ver o aviso (REACAO=0.3 simula um jogador mais lento)
		match h.atual:
			"raio":
				_cap("raio_aviso")
				var ax: float = h.alvo_raio.x
				var lado_saida: float = signf(j.global_position.x - ax + 0.01)   # sai pelo lado mais perto da borda da marca
				if ax + lado_saida * 150.0 < 210.0 or ax + lado_saida * 150.0 > 1100.0: lado_saida = -lado_saida
				if reagir and absf(j.global_position.x - ax) < 95.0: _ir(j, ax + lado_saida * 150.0)
				elif reagir: _parar()
			"varrida":
				_cap("varrida_aviso" if fase == 1 else "varrida_golpe")
				if reagir: _ir(j, h.global_position.x + lado_h * 250.0, 12.0)
			"descarga":
				_cap("descarga_aviso" if fase == 1 else "descarga_golpe")
				_parar()
				if sem_pulo and h.log_ataques.size() > 0:   # controle: quem não pula leva a descarga
					if golpes_sofridos > 0: _fim(c, h, j, "sem pulo: atingido pela descarga"); return true
				elif fase == 1 and h.tempo <= 0.16 and not d.has(ch + "pulo"): d[ch + "pulo"] = true; _toque(KEY_SPACE, int(0.3 / dt))
		return false
	if fase == 3:   # abertura: aproxima e golpeia
		if not d.has("ab_%d" % aberturas): d["ab_%d" % aberturas] = true; _cap("abertura_%s" % h.atual)
		if _ir(j, h.global_position.x + lado_h * 100.0, 14.0):
			_parar()
			if not d.has("atk") or q >= d.atk + int(0.42 / dt): d["atk"] = q; _toque(KEY_J); contra += 1
		return false
	# espera: a cada duas aberturas fica perto (Zeus varre); nas outras volta para a média distância (descarga ↔ raio)
	if aberturas % 2 == 1:
		_ir(j, h.global_position.x + lado_h * 100.0, 14.0); return false
	var alvo_x: float = h.global_position.x + lado_h * 270.0
	if alvo_x < 220.0 or alvo_x > 1090.0: alvo_x = h.global_position.x - lado_h * 270.0
	_ir(j, alvo_x, 20.0)
	return false

func _fim(c, h, j, como: String) -> void:
	var ataques: Array = []
	for k in por_ataque: ataques.append("%s=%d (golpes %d)" % [k, por_ataque[k][0], por_ataque[k][1]])
	print("RESULTADO dif=%d (%s FPS): %s em %.1f s | vida herói %d→%d golpes sofridos=%d | Zeus vida=%d aberturas=%d acertos=%d | raios duplos=%d | ataques: %s | sequência: %s" % [
		dif, OS.get_environment("FPS"), como, t, d.get("vida0", 3), j.vida, golpes_sofridos, h.vida, aberturas, acertos, duplos, ", ".join(ataques), " ".join(h.log_ataques)])
