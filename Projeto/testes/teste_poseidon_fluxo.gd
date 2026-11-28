extends SceneTree
## Fluxo da fase 4: área 07 (vence os afogados → portal) → travessia (atravessa pulando as ondas → mergulho)
## → arena de Poseidon abre com o nome do lugar. Uso: godot --fixed-fps 30 --path Projeto -s res://testes/teste_poseidon_fluxo.gd -- [pasta]
var q := 0; var saida := ""; var etapa := 0; var marca := 0; var d := {}; var cena_ant := ""
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); saida = a[0] if a.size() > 0 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file("res://cenas/areas/area07_poseidon.tscn")
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _process(_dt: float) -> bool:
	q += 1
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	if nome != cena_ant: print("  cena: ", nome, " (q", q, ")"); cena_ant = nome; marca = q
	var j = c.get("jogador")
	if j == null: return false
	j._protecao = 1.0
	if nome.ends_with("area07_poseidon.tscn"):
		# os afogados entram um de cada vez (almas_em_etapas): derruba cada um assim que surge, até o portal abrir
		if q - marca == 30: _cap("01_ruinas")
		if q - marca >= 30 and not d.has("andou") and (q - marca) % 10 == 0:
			for e in get_nodes_in_group(&"inimigos"):
				if not e.get("derrotado"): e.receber_dano(999)
		if q - marca >= 60 and not d.has("andou") and c._portal_aberto:
			d["andou"] = true; d["portal07"] = true; j.global_position.x = 1000.0; _acao("mover_direita", true)
	elif nome.ends_with("travessia_poseidon.tscn"):
		if q - marca == 1: _acao("mover_direita", false); d["chegou_travessia"] = true
		# como o robô atento: espera a onda passar antes de entrar na plataforma longa, pula as que vêm
		var x: float = j.global_position.x
		var onda_perto := false
		for n in c.get_children():
			if n is Area2D and n.get("direcao") != null and n.get("_dissipando") != null and n._dissipando < 0.0:
				var dx: float = n.global_position.x - x
				if dx > 0 and dx < 150: onda_perto = true
		var esperar: bool = x > 520 and x < 600 and not c._jorro < 0.6 and c._anunciando
		_acao("mover_direita", not esperar)
		if j.is_on_floor() and (onda_perto or (x > 290 and x < 330) or (x > 515 and x < 560) or (x > 930 and x < 960)):
			_acao("pular", true); d["pulo"] = q
		if d.has("pulo") and q == d["pulo"] + 10: _acao("pular", false)
		if q - marca == 45: _cap("02_travessia")
		if c._terminou and not d.has("mergulho"): d["mergulho"] = q; d["quedas"] = c.quedas; d["empurroes"] = c.empurroes
		if d.has("mergulho") and q == d["mergulho"] + 12: _cap("03_mergulho")
	elif nome.ends_with("chefe_poseidon.tscn"):
		_acao("mover_direita", false); _acao("pular", false)
		if q - marca == 18: _cap("04_chegada_cupula"); d["titulo"] = c.titulo
		if q - marca == 40:
			print("RESULTADO fluxo: portal da área 07 aberto=%s | chegou à travessia=%s | travessia: quedas=%s empurroes=%s | mergulho=%s | arena=%s titulo='%s'" % [d.get("portal07"), d.get("chegou_travessia", false), str(d.get("quedas", "-")), str(d.get("empurroes", "-")), d.has("mergulho"), nome, d.get("titulo", "")])
			return true
	return q > 4800
