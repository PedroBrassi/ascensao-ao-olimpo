extends SceneTree
## Medição da mistura no Santuário de Afrodite (gravar com --write-movie e analisar o .avi com ffmpeg).
## Uso: godot --fixed-fps 30 --path Projeto --write-movie x.avi -s res://testes/medir_audio_afrodite.gd
## Trechos (MARCA no log, em segundos do jogo): conversa (música + falas), luta real (herói ataca, Afrodite ataca,
## herói invulnerável), estresse (6 efeitos de combate no mesmo quadro, 3 vezes, por cima da luta), rendição e falas,
## golpe final, preço (espelhos partem) e painel.
var q := 0; var t := 0.0; var f := 0; var d := {}; var held := {}
func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _toque(n: String) -> void: _acao(n, true); d["solta_" + n] = q + 2
func _marca(s: String) -> void: print("MARCA %s t=%.2f" % [s, t])
func _process(dt: float) -> bool:
	q += 1; t += dt
	for k in d.keys(): if k is String and k.begins_with("solta_") and q >= d[k]: _acao(k.substr(6), false); d.erase(k)
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 0; e.conversa_afrodite = false; e.entrada_pendente = "santuario"
		change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn"); return false
	var c := current_scene
	if c == null or c.get("_narr") == null: return false
	var n = c._narr; var j = c.jogador; var h = c.chefe
	j._protecao = maxf(j._protecao, 0.5); j.vida = j.vida_maxima
	var falas: Array = c.find_children("*", "CanvasLayer", true, false).filter(func(x): return x.has_method("completo") and x.get("ativo") == true)
	for dl in falas:
		if dl.completo():
			if not d.has("fala_ok"): d["fala_ok"] = t
			if t > d.fala_ok + 1.6: _toque("ui_accept"); d.erase("fala_ok")
	match f:
		0:
			if not falas.is_empty() and not d.has("conv"): d["conv"] = true; _marca("conversa_inicio")
			if d.has("conv") and falas.is_empty() and n.estado == "luta": _marca("conversa_fim"); _marca("luta_inicio"); f = 1; d["luta"] = t
		1:   # luta de verdade: chega perto e ataca; Afrodite ataca normalmente
			var dx: float = h.global_position.x - j.global_position.x
			_acao("mover_direita", dx > 110.0); _acao("mover_esquerda", dx < -110.0)
			if absf(dx) < 140.0 and q % 9 == 0: _toque("atacar")
			if h.vida <= 3: h.vida = h.vida_maxima   # a luta dura o trecho inteiro
			if t > d.luta + 10.0 and not d.has("est"):
				d["est"] = 0; _marca("estresse_inicio")
			if d.has("est") and d.est < 3 and t > d.luta + 10.0 + d.est * 0.35:
				d.est += 1
				for s in [["espada_golpe", -1.0], ["acerto", 0.0], ["projetil_impacto", 0.0], ["jogador_dano", 0.0], ["aviso_carga", 0.0], ["vidro_partir", 0.0]]: root.get_node("/root/Audio").tocar(s[0], s[1], 0.0)
			if t > d.luta + 12.0 and not d.has("est_fim"): d["est_fim"] = true; _marca("estresse_fim")
			if t > d.luta + 18.0:
				_acao("mover_direita", false); _acao("mover_esquerda", false)
				_marca("luta_fim"); h._protecao = 0.0; h.vida = 51; h.receber_dano(50); f = 2
		2:
			if n.estado == "armado" and n._armar_em <= 0.0 and not d.has("golpe"): d["golpe"] = true; _marca("golpe_final"); _toque("atacar")
			if n.estado == "preco" and not d.has("preco"): d["preco"] = true; _marca("preco")
			if c.hud._resultado.visible and not d.has("painel"): d["painel"] = t; _marca("painel")
			if d.has("painel") and t > d.painel + 3.0: _marca("fim"); return true
	return t > 150.0
