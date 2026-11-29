extends SceneTree
## Abismo de Atlântida, só com eventos de tecla (sem teleporte): o herói na forma de Hades (essência 3, Passo pronto)
## reage aos dois ataques de Poseidon e contra-ataca na recuperação.
##   pulo  — onda: pula quando a crista chega; tridente: recua para fora da faixa avisada
##   passo — onda e tridente: atravessa em névoa (Passo das Sombras, K) no fim do aviso
## Mede: ondas e estocadas vistas, quantas foram evitadas, golpes sofridos (por ataque), contra-ataques que acertaram,
## e se a ponta do tridente (efeito) coincide com o fim da área de dano.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_poseidon_reacoes.gd -- <pulo|passo> [pasta]
var modo := ""; var saida := ""; var q := 0; var t := 0.0; var d := {}; var log_ev: Array = []
var c: Node; var h: Node; var j: Node
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; saida = a[1] if a.size() > 1 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _ev(s: String) -> void: log_ev.append("%.1f %s" % [t, s])
func _parar() -> void: _acao("mover_direita", false); _acao("mover_esquerda", false)
func _ir(x: float, tol: float = 8.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _olhar(x: float) -> void:   # vira para x sem sair do lugar (um toque curto)
	var s: float = signf(x - j.global_position.x)
	if signf(j.get_node("Visual").scale.x) != s: _acao("mover_direita" if s > 0 else "mover_esquerda", true); d["soltar_mov"] = q + 1
func _onda() -> Node:
	for n in c.get_children():
		if n is Area2D and n.get_script() and String(n.get_script().resource_path).ends_with("onda.gd") and n._dissipando < 0.0: return n
	return null
func _vida(a: int, _m: int) -> void:
	if a < d.get("vida_ult", 99):
		var qual: String = "onda" if _onda() != null and absf(_onda().global_position.x - j.global_position.x) < 80.0 else h.atual
		d["dano_" + qual] = d.get("dano_" + qual, 0) + 1; _ev("golpe sofrido (%s)" % qual)
	d["vida_ult"] = a

func _process(dt: float) -> bool:
	q += 1; t += dt
	if d.has("soltar_mov") and q >= d.soltar_mov: _parar(); d.erase("soltar_mov")
	if d.has("solta_k") and q >= d.solta_k: _tecla(KEY_K, false); d.erase("solta_k")
	if d.has("solta_pulo") and q >= d.solta_pulo: _acao("pular", false); d.erase("solta_pulo")
	if d.has("solta_at") and q >= d.solta_at: _acao("atacar", false); d.erase("solta_at")
	if d.has("cap_pulo_q") and q >= d.cap_pulo_q: _cap("r1_pulo_onda"); d.erase("cap_pulo_q")
	if c != null and "chefe" in c and c.chefe != null and c.chefe.atual == "onda" and c.chefe.fase == 1 and c.chefe.tempo < 0.3: _cap("r0_puxa_agua")
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 3; e.fase_id = "poseidon"; e.onda_praia = true
		Controles.definir("magia", KEY_K)
		change_scene_to_file("res://cenas/chefes/chefe_poseidon.tscn"); return false
	c = current_scene
	if c == null or not ("chefe" in c) or c.chefe == null or c.get("jogador") == null: return false
	h = c.chefe; j = c.jogador
	if not d.has("ini"):
		d["ini"] = t; d["vida0"] = j.vida; d["hv0"] = h.vida; j.vida_alterada.connect(_vida)
		d["poder"] = e.poder_atual()
	var tmax: float = float(OS.get_environment("TEMPO_MAX")) if OS.get_environment("TEMPO_MAX") != "" else 75.0
	if t > tmax or h.derrotado or j.vida <= 1: return _fim(e)
	if saida != "" and d.has("cap_r2_aviso_tridente") and d.has("cap_r3_contra") and t > 25.0: return _fim(e)   # capturas: basta um ciclo de cada
	var p = j.get_node("Passo")
	var hx: float = h.global_position.x; var dist: float = absf(hx - j.global_position.x)
	if OS.get_environment("OCULTAR_PERSONAGENS") != "":   # mockup: cena, efeitos e HUD sem os sprites; posições num JSON
		j.get_node("Visual").visible = false; h.sprite.visible = false
		var oo := _onda()
		var quadro := ""
		if oo != null and absf(oo.global_position.x - j.global_position.x) < 230.0 and absf(oo.global_position.x - j.global_position.x) > 150.0: quadro = "m1_onda"
		if h.atual == "corpo" and h.fase == 1 and h.tempo < 0.35: quadro = "m2_tridente"
		if quadro != "" and not d.has("cap_" + quadro):
			var info := {"heroi": [j.global_position.x, j.global_position.y, signf(j.get_node("Visual").scale.x)], "chefe": [h.global_position.x, h.global_position.y, h.lado, h.escala]}
			var fa := FileAccess.open("%s/%s.json" % [saida, quadro], FileAccess.WRITE); fa.store_string(JSON.stringify(info)); fa.close()
			_cap(quadro)
		if d.has("cap_m1_onda") and d.has("cap_m2_tridente"): return _fim(e)
	# --- onda ---
	var o := _onda()
	if o != null:
		if not d.has("onda_id") or d.onda_id != o.get_instance_id():
			d["onda_id"] = o.get_instance_id(); d["ondas"] = d.get("ondas", 0) + 1; d["onda_vida"] = j.vida; _ev("onda")
		var dx: float = o.global_position.x - j.global_position.x
		var vindo: bool = signf(dx) == -signf(o.direcao) or absf(dx) < 4.0
		if vindo:
			_parar()
			if modo == "pulo" and absf(dx) < 112.0 and j.is_on_floor() and not d.has("solta_pulo"):
				_acao("pular", true); d["solta_pulo"] = q + int(0.35 / dt); d["cap_pulo_q"] = q + 4
			if modo == "passo":
				_olhar(o.global_position.x)
				if absf(dx) < 115.0 and p.pronto() and not d.has("solta_k"):
					_tecla(KEY_K, true); d["solta_k"] = q + 2; d["passos"] = d.get("passos", 0) + 1; _cap("r1_passo_onda")
			return false
	if d.has("onda_id") and not d.has("onda_ok_%d" % d.onda_id) and o == null:
		d["onda_ok_%d" % d.onda_id] = true
		if j.vida == d.onda_vida: d["ondas_ok"] = d.get("ondas_ok", 0) + 1
	# --- tridente (estocada de perto) ---
	if h.atual == "corpo" and h.fase in [1, 2]:
		if not d.has("est_marca") or d.est_marca != h.get_instance_id() * 1000 + d.get("ests", 0):
			pass
		if h.fase == 1 and not d.has("est_ativa"):
			d["est_ativa"] = true; d["ests"] = d.get("ests", 0) + 1; d["est_vida"] = j.vida; _ev("estocada (aviso)")
		if h.fase == 1 and h.tempo < 0.35: _cap("r2_aviso_tridente")
		if modo == "pulo":
			_acao("atacar", false)
			_ir(hx - signf(hx - j.global_position.x) * (h.alcance_corpo + 120.0), 6.0)
		else:
			_olhar(hx)
			if (h.fase == 2 or h.tempo < 0.3) and p.pronto() and dist < 175.0 and not d.has("solta_k") and not d.has("passo_est_%d" % d.ests):
				d["passo_est_%d" % d.ests] = true; _tecla(KEY_K, true); d["solta_k"] = q + 2; d["passos"] = d.get("passos", 0) + 1; _cap("r2_passo_tridente")
			elif dist >= 175.0: _ir(hx, 60.0)
		if h.fase == 2 and h.tempo < 0.15: _cap("r2b_golpe_tridente")
		if h.fase == 2 and not d.has("medida_ponta"):   # ponta do efeito × fim da área de dano
			var z: Rect2 = h._zona_golpe()
			d["medida_ponta"] = "área até %d px, ponta do tridente em %d px" % [int(maxf(absf(z.position.x), absf(z.end.x))), int(h.PONTAS_ESTOCADA.x)]
		return false
	if d.has("est_ativa") and h.fase in [0, 3]:
		d.erase("est_ativa")
		if j.vida == d.est_vida: d["ests_ok"] = d.get("ests_ok", 0) + 1
	# --- contra-ataque na recuperação ---
	if h.fase == 3:
		if dist > 95.0: _ir(hx - signf(hx - j.global_position.x) * 80.0, 10.0)
		else:
			_parar(); _olhar(hx)
			if q % 5 == 0 and not d.has("solta_at"):
				if not d.has("hv_at"): d["hv_at"] = h.vida
				_acao("atacar", true); d["solta_at"] = q + 2
		if h.vida < d.get("hv_at", 999): d["contras"] = d.get("contras", 0) + 1; d["hv_at"] = h.vida; _cap("r3_contra")
		return false
	d.erase("hv_at")
	# --- espera: a meia distância (a onda vem de longe; de perto ele usa o tridente) ---
	var alvo: float = hx - signf(hx - j.global_position.x + 0.01) * (300.0 if int(t / 12.0) % 2 == 0 else 150.0)
	_ir(clampf(alvo, 240.0, 1060.0), 20.0)
	return false

func _fim(e) -> bool:
	var spr_h: String = String(j.get_node("Visual/Sprite").sprite_frames.resource_path).get_base_dir().get_file()
	print("RESULTADO %s (%s FPS): sprites herói=%s chefe=%s | poder=%s | ondas=%d evitadas=%d | estocadas=%d evitadas=%d | golpes sofridos: onda=%d tridente=%d | Passos=%d | contra-ataques que acertaram=%d (Poseidon %d -> %d) | %s | eventos=%s" % [
		modo, OS.get_environment("FPS"), spr_h, h.personagem, d.get("poder", "-"), d.get("ondas", 0), d.get("ondas_ok", 0), d.get("ests", 0), d.get("ests_ok", 0),
		d.get("dano_onda", 0), d.get("dano_corpo", 0), d.get("passos", 0), d.get("contras", 0), d.get("hv0", 0), h.vida, d.get("medida_ponta", "ponta não medida"), log_ev.slice(0, 24)])
	return true
