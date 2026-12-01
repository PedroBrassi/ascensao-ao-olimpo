extends SceneTree
## Luta contra Zeus só por teclas (essência 4, forma de Poseidon): sai da marca andando, contra-ataca na abertura.
## Ciclo 1: raio simples → esquiva → contra-ataque. Depois Zeus é levado a meia vida+1 e o próximo contra-ataque
## dispara a fúria. Ciclo 2: sequência dupla (1º alvo redondo, 2º losango em batidas) → esquiva das duas →
## contra-ataque só depois da segunda (confere que não abre guarda entre as duas).
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_zeus_duplo.gd -- <padrao|remap|menu>
##   remap: andar para a direita em L e atacar em U.  menu: entra na arena, sai pelo menu e volta com "Continuar".
var modo := ""; var q := 0; var t := 0.0; var d := {}; var etapa := 0
var k_dir := KEY_D; var k_esq := KEY_A; var k_atk := KEY_J
var segurando := {}
func _initialize() -> void:
	modo = OS.get_cmdline_user_args()[0]
	if modo == "remap": k_dir = KEY_L; k_atk = KEY_U
func _tecla(k: int, p: bool) -> void:
	if segurando.get(k, false) == p: return
	segurando[k] = p
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _toque(k: int) -> void: _tecla(k, true); d["solta_%d" % k] = q + 2
func _parar() -> void: _tecla(k_dir, false); _tecla(k_esq, false)
func _ir(j, x: float, tol: float = 10.0) -> bool:
	var dx: float = x - j.global_position.x
	_tecla(k_dir, dx > tol); _tecla(k_esq, dx < -tol)
	return absf(dx) <= tol
func _vida_heroi(a: int, _m: int) -> void:
	if a < d.get("vida_ant", 3): d["golpes_sofridos"] += 1
	d["vida_ant"] = a
func _process(dt: float) -> bool:
	q += 1; t += dt
	for k in d.keys():
		if k.begins_with("solta_") and q >= d[k]: _tecla(int(k.substr(6)), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.fase_essencia = 4; e.fase_id = "zeus"; e.dificuldade = 0; e.dicas_vistas = {}
		Controles.restaurar_padrao()
		if modo == "remap": Controles.definir("mover_direita", KEY_L); Controles.definir("atacar", KEY_U)
		change_scene_to_file("res://cenas/chefes/chefe_zeus.tscn"); return false
	var c := current_scene
	if c == null: return false
	if t > 150.0: print("RESULTADO %s: tempo esgotado na etapa %d %s" % [modo, etapa, d]); return true
	if c.scene_file_path.ends_with("menu_inicial.tscn"):
		if not d.has("menu_t"): d["menu_t"] = t
		if t > d.menu_t + 0.6 and not d.has("cont"): d["cont"] = true; c.continuar()
		return false
	if c.get("chefe") == null or c.chefe == null: return false
	var h = c.chefe; var j = c.jogador
	if modo == "menu":
		if not d.has("ida"):
			if t > 1.5: d["ida"] = true; d["salvo"] = String(e.cena_atual).get_file(); change_scene_to_file("res://cenas/menu_inicial.tscn")
			return false
		if t > d.menu_t + 2.5:
			print("RESULTADO menu (%s FPS): salvo=%s → %s | forma=%s | Salto pronto=%s | fase=%s tentativas=%d" % [OS.get_environment("FPS"), d.salvo, c.scene_file_path.get_file(),
				String(j.get_node("Visual/Sprite").sprite_frames.resource_path).get_base_dir().get_file(), j.get_node("Salto").disponivel(), e.fase_id, e.tentativas])
			return true
		return false
	if not d.has("ligou"):
		d["ligou"] = true; d["v0"] = j.vida; d["golpes_sofridos"] = 0
		h.ataque_perto = ""; h.ataque_medio = ""   # v14b: este teste isola o raio e o raio duplo (a varrida e a descarga têm teste_zeus_combate.gd)
		j.vida_alterada.connect(_vida_heroi)
		h.abriu_guarda.connect(func(): d["aberturas"] = d.get("aberturas", []) + [[h._raios, snappedf(t, 0.01)]])
		d["vida_ant"] = j.vida
	var fase: int = h.fase   # 0 espera, 1 preparando, 2 golpe, 3 recuperando
	# esquiva: durante o aviso, se o herói está na área (±45 + meia largura 25 + folga), anda para o lado com mais espaço
	if fase == 1 and h.atual == "raio":
		var ax: float = h.alvo_raio.x
		var dentro: bool = absf(j.global_position.x - ax) < 95.0
		var chave := "aviso_%d_%d" % [etapa, h._raios]
		if not d.has(chave): d[chave] = t
		if t > d[chave] + 0.15:   # reage depois de ver a marca
			if dentro:
				var destino: float = ax + (150.0 if ax < 655.0 else -150.0)
				_ir(j, destino)
				if h._raios == 1: d["esquiva2_ok"] = true
			else: _parar()
		return false
	if fase == 3:   # abertura: aproxima e ataca com toques novos
		if etapa == 0 and h._raios == 0 or etapa == 2 and h._raios == 1:
			var lado: float = signf(j.global_position.x - h.global_position.x)
			if _ir(j, h.global_position.x + lado * 105.0, 14.0):
				_parar()
				var ch := "atk_%d" % etapa
				if not d.has(ch) or q >= d[ch] + int(0.42 / dt):
					d[ch] = q; d["hv_%d" % etapa] = d.get("hv_%d" % etapa, h.vida); _toque(k_atk)
		else: _parar()
		return false
	_parar()
	if fase == 0:
		match etapa:
			0:
				if d.has("hv_0"):
					d["acerto_1"] = h.vida < d.hv_0; d["vida_zeus_1"] = h.vida
					h._protecao = 0.0; h.vida = h.vida_maxima / 2 + 1; h.vida_alterada.emit(h.vida, h.vida_maxima)
					etapa = 1
			1:
				if h._furioso: etapa = 2; d["furia_t"] = t
				elif not d.has("forca_furia"): d["forca_furia"] = true; h._protecao = 0.0; h.receber_dano(1)   # o golpe que leva à meia vida
			2:
				if d.has("hv_2"):
					d["acerto_2"] = h.vida < d.hv_2
					var ab: Array = d.get("aberturas", [])
					print("RESULTADO %s (%s FPS): golpes sofridos=%d (vida %d→%d) | ciclo simples: contra-ataque acertou=%s | fúria=%s | duplo: esquivou das duas=%s, aberturas=%s, entre os dois=%s, contra-ataque depois do 2º acertou=%s | recuperação=%.2f s | Zeus vida %d" % [
						modo, OS.get_environment("FPS"), d.golpes_sofridos, d.v0, j.vida, d.get("acerto_1"), h._furioso, d.get("esquiva2_ok", false) and d.golpes_sofridos == 0,
						ab, ab.any(func(x): return x[0] == 0 and x[1] > d.get("furia_t", 999.0)), d.get("acerto_2"), h.recuperacao, h.vida])
					return true
	return false
