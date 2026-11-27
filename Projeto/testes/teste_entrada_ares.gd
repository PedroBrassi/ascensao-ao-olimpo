extends SceneTree
## Entrada da fortaleza (área 03): muralha de fogo bloqueia o herói → Bênção derruba o vigia → espartano de
## estocada lenta (recuar da faixa, contra-atacar na abertura) → segundo espartano entra sozinho depois → portal → Ares.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_entrada_ares.gd -- [pasta_capturas]
var q := 0; var t := 0.0; var c: Node; var j: Node; var etapa := 0; var marca := 0; var d := {}; var saida := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0] if a.size() > 0 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/areas/area03_ares.tscn")
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _inimigos() -> Array: return get_nodes_in_group(&"inimigos")
func _process(dt: float) -> bool:
	# relógio em "quadros de 30 FPS": a lógica avança pelo tempo, então roda igual a 30 e a 60 FPS
	t += dt; var qn := int(t * 30.0)
	if qn == q: return false
	q = qn; c = current_scene
	if c == null or not ("jogador" in c) or c.jogador == null: return false
	j = c.jogador
	match etapa:
		0:
			if q == 20: _acao("mover_direita", true)
			if q == 80:
				_acao("mover_direita", false); d["barrado_x"] = snappedf(j.global_position.x, 1); _cap("01_fogo_vigia")
				_acao("magia", true); marca = q; etapa = 1
		1:
			if q == marca + 1: _acao("magia", false)
			if q == marca + 6: _cap("02_magia_passando")
			if q == marca + 50: _acao("magia", true)
			if q == marca + 51: _acao("magia", false)
			if q > marca + 60 and not is_instance_valid(c._fogo) or (q > marca + 60 and c._fogo._apagando >= 0.0):
				d["vigia_caiu"] = true; marca = q; etapa = 2
			if q > marca + 400: print("FALHA: vigia não caiu"); return true
		2:  # espartano da estocada
			var es: Array = _inimigos().filter(func(e): return e.tipo_ataque == "estocada")
			if es.is_empty():
				if q > marca + 30 and not d.has("esp_estocada_morto"): d["esp_estocada_morto"] = q; d["reserva_ainda_fora"] = _inimigos().is_empty()
				if d.has("esp_estocada_morto") and not _inimigos().is_empty(): d["segundo_entrou_q"] = q - d["esp_estocada_morto"]; etapa = 3; marca = q
				return false
			var e = es[0]
			if not d.has("vida_j"): d["vida_j"] = j.vida
			if d.has("vmin2") and j.vida < d["vmin2"]: print("  dano q", q, " esp x=", e.global_position.x, " fase=", e.fase, " lado=", e.lado, " jog x=", j.global_position.x, " zona=", e._zona_estocada_total())
			d["vmin2"] = mini(d.get("vmin2", 99), j.vida)
			if e.fase == 0 and absf(j.global_position.x - e.global_position.x) < 220.0:
				var lado_livre: float = -1.0 if e.global_position.x > 655.0 else 1.0   # fica do lado com mais espaço para recuar
				j.global_position.x = clampf(e.global_position.x + lado_livre * 250.0, 230.0, 1080.0)
			if e.fase == 1 and not d.has("prep_%d" % e.get_instance_id()):
				d["prep_%d" % e.get_instance_id()] = q; d["n_estocadas"] = d.get("n_estocadas", 0) + 1
				if d["n_estocadas"] == 1: _cap("03_estocada_aviso")
			if e.fase == 1 and q == d["prep_%d" % e.get_instance_id()] + 10:
				j.global_position.x = clampf(j.global_position.x + signf(j.global_position.x - e.global_position.x) * 120.0, 230.0, 1080.0)
			if e.fase == 2 and d.get("n_estocadas", 0) == 1 and not d.has("cap4"): d["cap4"] = 1; _cap("04_estocada")
			if e.fase == 3 and not d.has("rec_%d" % e.get_instance_id()):
				d["rec_%d" % e.get_instance_id()] = q; d.erase("prep_%d" % e.get_instance_id())
			if e.fase == 3 and q == d["rec_%d" % e.get_instance_id()] + 4:
				j.global_position.x = e.global_position.x + e.lado * 75.0
				if d.get("n_estocadas", 0) == 1: _cap("05_abertura")
			if e.fase == 3 and q == d["rec_%d" % e.get_instance_id()] + 6: _acao("atacar", true)
			if e.fase == 3 and q == d["rec_%d" % e.get_instance_id()] + 7: _acao("atacar", false)
			if e.fase == 0 and d.has("rec_%d" % e.get_instance_id()): d.erase("rec_%d" % e.get_instance_id())
			if q > marca + 1500: print("FALHA: espartano da estocada não caiu"); return true
		3:
			if q == marca + 40:  # o segundo espartano precisa estar em pé dentro da arena (antes nascia em x 1120 e caía)
				for e in _inimigos(): d["segundo_pos"] = "x=%.0f y=%.0f no_chao=%s" % [e.global_position.x, e.global_position.y, e.is_on_floor()]; d["segundo_ok"] = e.global_position.x < c.paredes.y and e.is_on_floor() and absf(e.global_position.y - c.y_chao) < 4
				_cap("06_segundo_espartano")
			if q == marca + 45:
				for e in _inimigos(): e.receber_dano(999)
			if q == marca + 70 and c._portal_aberto:
				d["portal"] = true; j.global_position.x = 950.0; _acao("mover_direita", true)   # diante da grade: a saída espera a grade subir
			if q == marca + 250: _acao("mover_direita", false)
			if q == marca + 260:
				print("RESULTADO segundo espartano: %s dentro da arena=%s" % [d.get("segundo_pos", "-"), d.get("segundo_ok", false)])
				print("RESULTADO entrada: herói barrado pelo fogo em x=%s (fogo em 640) | vigia caiu com a Bênção=%s | estocadas vistas=%d | dano levado no espartano=%d | segundo espartano entrou sozinho %s quadros depois (antes não havia ninguém=%s) | portal=%s | cena=%s" % [d.get("barrado_x"), d.get("vigia_caiu", false), d.get("n_estocadas", 0), d.get("vida_j", 0) - d.get("vmin2", d.get("vida_j", 0)), d.get("segundo_entrou_q", "-"), d.get("reserva_ainda_fora", false), d.get("portal", false), current_scene.scene_file_path if current_scene else "(trocando)"])
				return true
	if j.vida < d.get("vmin", 99): d["vmin"] = j.vida
	return q > 3000
