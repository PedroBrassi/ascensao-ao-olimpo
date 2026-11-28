extends SceneTree
## Luta contra Hades só por teclas (A/D, J, K): vencer de dois jeitos.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_hades_luta.gd -- <escudo|esquiva> [dificuldade] [pasta]
##   escudo  — nunca sai do lugar no aviso: ergue o Escudo no fim de cada aviso (correntes e machado) e contra-ataca na abertura
##   esquiva — nunca usa o Escudo: sai da faixa das correntes e recua do arco do machado; contra-ataca na abertura
## Vitória da luta = Hades chega a 1 de vida e se rende (o desfecho é testado em teste_hades_narrativa.gd).
## Checa: vitória, vida que sobra, bloqueios, golpes sofridos, avisos de cada tipo (correntes no chão × machado) e a
## distância de Hades em cada um (as correntes vêm de longe, o machado de perto).
var modo := ""; var dif := 0; var saida := ""; var q := 0; var t := 0.0; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; dif = int(a[1]) if a.size() > 1 else 0; saida = a[2] if a.size() > 2 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _ir(j, x: float, tol: float = 10.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _parar() -> void: _acao("mover_direita", false); _acao("mover_esquerda", false)

func _vida_heroi(a: int, _m: int) -> void:
	if a < d.get("vida_ult", 99):
		d["golpes_sofridos"] = d.get("golpes_sofridos", 0) + 1
		var c := current_scene; var h = c.chefe; var j = c.jogador
		print("GOLPE t=%.2f ataque=%s fase=%d dist=%d escudo erguido=%s recarga=%.2f" % [t, h.atual, h.fase, int(absf(h.global_position.x - j.global_position.x)), j.get_node("Escudo").erguido(), j.get_node("Escudo").recarga])
	d["vida_ult"] = a

func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = dif; e.fase_essencia = 2; e.fase_id = "hades"; e.corrente_estige = true; e.entrada_pendente = ""
		Controles.definir("magia", KEY_K)
		change_scene_to_file("res://cenas/chefes/chefe_hades.tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.ends_with("chefe_hades.tscn") or c.get("chefe") == null: return false
	var j = c.jogador; var h = c.chefe
	if not d.has("ligou"):
		d["ligou"] = true; d["vida0"] = j.vida
		j.get_node("Escudo").bloqueou.connect(func(): d["bloq"] = d.get("bloq", 0) + 1)
		j.vida_alterada.connect(_vida_heroi)
		h.preparando.connect(func():
			var tipo: String = h.atual
			d[tipo] = d.get(tipo, 0) + 1
			var dist: float = absf(h.global_position.x - j.global_position.x)
			d["dist_" + tipo] = d.get("dist_" + tipo, []) + [int(dist)])
		h.vida_alterada.connect(func(a, _m):
			if h.fase == h.Fase.RECUPERANDO: d["contra"] = d.get("contra", 0) + 1)
	var rendeu: bool = c.get("_narr") != null and c._narr.estado != "luta" and c._narr.estado != ""   # com 1 de vida ele para (desfecho em teste_hades_narrativa.gd)
	if h.derrotado or c.resultado == "vitoria" or rendeu:
		_parar(); _tecla(KEY_K, false); _acao("atacar", false)
		var fa: Array = d.get("dist_faixa", []); var co: Array = d.get("dist_corpo", [])
		print("RESULTADO %s dif=%d (%s FPS): venceu=true em %.1f s | vida %d→%d | golpes sofridos=%d | bloqueios=%d | acertos na abertura=%d | avisos: correntes=%d (distância média %d) machado=%d (distância média %d)" % [
			modo, dif, OS.get_environment("FPS"), t, d.vida0, j.vida, d.get("golpes_sofridos", 0), d.get("bloq", 0), d.get("contra", 0),
			d.get("faixa", 0), (fa.reduce(func(a, b): return a + b, 0) / maxi(fa.size(), 1)), d.get("corpo", 0), (co.reduce(func(a, b): return a + b, 0) / maxi(co.size(), 1))])
		return true
	if j.derrotado or c.resultado == "derrota":
		print("RESULTADO %s dif=%d: venceu=false (morreu em %.1f s, Hades com %d) golpes sofridos=%d bloqueios=%d" % [modo, dif, t, h.vida, d.get("golpes_sofridos", 0), d.get("bloq", 0)]); return true
	if t > 240.0: print("RESULTADO %s: tempo esgotado (Hades %d, herói %d)" % [modo, h.vida, j.vida]); return true
	if t < 0.3: return false
	var esc = j.get_node("Escudo")
	var dx: float = h.global_position.x - j.global_position.x; var dist: float = absf(dx)
	var prep: bool = h.fase == h.Fase.PREPARANDO or h.fase == h.Fase.GOLPE
	if d.has("soltar_at") and q >= d.soltar_at: _acao("atacar", false); d.erase("soltar_at")
	if prep:
		_acao("atacar", false)
		if h.fase == h.Fase.PREPARANDO and h.tempo < 0.35: _cap("h_%s" % h.atual)   # aviso quase completo
		if modo == "escudo":
			_parar()
			if (h.fase == h.Fase.GOLPE or h.tempo < 0.45) and not esc.erguido() and esc.recarga <= 0.0 and not d.get("k", false): d["k"] = true; _tecla(KEY_K, true)
		else:
			var z: Rect2 = h._zona_golpe(); z.position += h.global_position
			if h.atual == "faixa":   # sai da faixa pelo lado mais perto, com folga
				var xe: float = j.global_position.x
				if xe > z.position.x - 40.0 and xe < z.end.x + 40.0:
					var esq: float = z.position.x - 60.0; var dir: float = z.end.x + 60.0
					_ir(j, esq if absf(xe - esq) < absf(xe - dir) else dir, 6.0)
				else: _parar()
			else:   # machado: recua para fora do arco
				_ir(j, h.global_position.x - signf(dx) * (h.alcance_corpo + 110.0), 6.0)
		return false
	if d.get("k", false): d["k"] = false; _tecla(KEY_K, false)
	if h.fase == h.Fase.RECUPERANDO:
		if dist > 100.0: _ir(j, h.global_position.x - signf(dx) * 85.0, 8.0)
		else:
			_parar()
			if q % 6 == 0: _acao("atacar", true); d["soltar_at"] = q + 2
	else:
		_parar()   # espera o aviso onde está
	return false
