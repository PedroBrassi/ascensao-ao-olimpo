extends SceneTree
## Regressão (v14): no primeiro diálogo do Santuário de Afrodite a física do herói fica desligada; antes ele ficava
## ~52 px acima do piso até o controle voltar. Mede, do 1º quadro com o herói em cena até o fim da conversa:
## - a base da colisão (origem) contra a superfície do piso logo abaixo (raio na camada 1);
## - a linha dos pés do sprite (última linha opaca do quadro atual) contra a mesma superfície.
## Imprime "SANTUARIO pés ..." e "pés no chão=true" quando as duas folgas ficam entre -3 e +1 px o tempo todo.
var q := 0; var t := 0.0; var d := {"max_col": -INF, "min_col": INF, "max_spr": -INF, "min_spr": INF, "n": 0}; var held := {}
var _base_cache := {}

func _acao(n: String, p: bool) -> void:
	if held.get(n, false) == p: return
	held[n] = p; var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)

func _piso(j) -> float:
	var p := PhysicsRayQueryParameters2D.create(j.global_position + Vector2(0, -20), j.global_position + Vector2(0, 600), 1, [j.get_rid()])
	var r: Dictionary = j.get_world_2d().direct_space_state.intersect_ray(p)
	return INF if r.is_empty() else r.position.y

## Linha dos pés do sprite em coordenadas globais: última linha com alfa > 0.15 do quadro atual.
func _pes_sprite(j) -> float:
	var s: AnimatedSprite2D = j.get_node("Visual/Sprite")
	var tex: Texture2D = s.sprite_frames.get_frame_texture(s.animation, s.frame)
	var k := tex.resource_path
	if not _base_cache.has(k):
		var img := tex.get_image(); var fundo := img.get_height() - 1
		while fundo > 0:
			var achou := false
			for x in range(0, img.get_width(), 2):
				if img.get_pixel(x, fundo).a > 0.15: achou = true; break
			if achou: break
			fundo -= 1
		_base_cache[k] = fundo + 1 - img.get_height() / 2.0
	return s.to_global(Vector2(0, _base_cache[k])).y

func _process(dt: float) -> bool:
	q += 1
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.conversa_afrodite = false; e.entrada_pendente = "santuario"
		change_scene_to_file("res://cenas/chefes/chefe_afrodite.tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.ends_with("chefe_afrodite.tscn"): return q > 300
	var j = c.get("jogador")
	if j == null or not is_instance_valid(j) or not j.is_inside_tree(): return q > 300
	t += dt
	var n = c.get("_narr")
	var falando: bool = false
	for dl in c.find_children("*", "CanvasLayer", true, false).filter(func(x): return x.has_method("completo") and x.get("ativo") == true):
		falando = true
		if dl.completo() and q % 20 == 0: _acao("ui_accept", true); d["solta"] = q + 2
	if d.has("solta") and q >= d.solta: _acao("ui_accept", false); d.erase("solta")
	if not d.has("t_fala") and falando: d["t_fala"] = t
	var em_conversa: bool = not j.is_physics_processing()
	if d.n == 0 or em_conversa:   # 1º quadro e toda a conversa com a física pausada
		var piso := _piso(j)
		var gc: float = piso - j.global_position.y; var gs: float = piso - _pes_sprite(j)
		d.max_col = maxf(d.max_col, gc); d.min_col = minf(d.min_col, gc); d.max_spr = maxf(d.max_spr, gs); d.min_spr = minf(d.min_spr, gs)
		if d.n == 0: d["q1"] = "colisão=%.1f sprite=%.1f física=%s" % [gc, gs, j.is_physics_processing()]
		d.n += 1
		if em_conversa: d["pausada"] = d.get("pausada", 0) + 1
	if d.has("pausada") and not em_conversa and not d.has("fim") or t > 40.0:
		d["fim"] = true
		print("SANTUARIO pés 1º quadro: %s" % d.get("q1", "?"))
		print("SANTUARIO pés na conversa: quadros com física pausada=%d colisão %.1f..%.1f sprite %.1f..%.1f" % [d.get("pausada", 0), d.min_col, d.max_col, d.min_spr, d.max_spr])
		var ok: bool = d.get("pausada", 0) > 30 and d.min_col > -3.0 and d.max_col < 1.0 and d.min_spr > -3.0 and d.max_spr < 1.0
		print("pés no chão=%s" % ok)
		return true
	return false
