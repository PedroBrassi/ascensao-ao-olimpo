extends SceneTree
## Prévia do ritmo variado da corrente do Estige (v14, `variacao`): dois jogadores-robô na faixa do golpe, só com a tecla
## do Escudo (K):
##   atento  — lê o aviso: no normal ergue 0,35 s antes do golpe; no retido (âmbar) espera a retomada e ergue 0,35 s antes.
##   habito  — ergue sempre no tempo do aviso normal (0,75 s depois que o anel aparece), sem olhar a cor.
## Imprime cada aviso (tipo, antecedência do sinal e da retomada, escudo pronto?) e o resultado.
## Uso: godot --headless --fixed-fps 30 --path Projeto -s res://testes/teste_ritmo_estige.gd -- <atento|habito> <dificuldade 1|2> [pasta]
var modo := ""; var dif := 1; var saida := ""; var q := 0; var t := 0.0; var d := {}
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; dif = int(a[1]); saida = a[2] if a.size() > 2 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = dif; e.fase_essencia = 2; e.fase_id = "hades"; e.corrente_estige = false
		e.entrada_pendente = ""; e.cena_atual = "res://cenas/areas/area05_hades.tscn"
		Controles.definir("magia", KEY_K)
		change_scene_to_file("res://cenas/areas/area05_hades.tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.ends_with("area05_hades.tscn") or c.get("jogador") == null: return false
	var j = c.jogador; var corr = c.get("corrente")
	if corr == null: return true
	corr.variacao = true
	if not d.has("ini"): d["ini"] = true; j.global_position.x = 600.0; j.assentar(); d["vida0"] = j.vida
	j.vida = maxi(j.vida, 2)   # a prévia não deve acabar em derrota (os erros continuam contados)
	if corr.quebrada or corr.golpes >= 7:
		_tecla(KEY_K, false)
		var linhas: Array = []
		for i in corr.log_avisos.size():
			var a: Array = corr.log_avisos[i]
			linhas.append("%d:%s sinal %.2f s antes · retomada %.2f s antes · escudo pronto=%s" % [i + 1, a[0], a[1], a[2], corr.pronto_no_aviso[i] if i < corr.pronto_no_aviso.size() else "-"])
		print("RITMO %s dif=%d | %s" % [modo, dif, " | ".join(linhas)])
		print("RESULTADO %s dif=%d: golpes=%d acertos=%d erros=%d partiu=%s" % [modo, dif, corr.golpes, corr.acertos, corr.erros, corr.quebrada])
		return true
	if corr.golpes != d.get("g", 0): d["g"] = corr.golpes; print("golpe %d x=%.0f acertos=%d erros=%d escudo=%s" % [corr.golpes, j.global_position.x, corr.acertos, corr.erros, j.get_node("Escudo").erguido()])
	if j.global_position.x < 560.0 and corr._fase > corr.aviso_atual + 1.2: j.global_position.x = 600.0; j.assentar()   # volta à faixa depois de um erro (a prévia mede o tempo, não a caminhada)
	if corr._t < 0.0: return false
	var f: float = corr._fase; var chave := "c%d" % corr.log_avisos.size()
	var erguer_em: float = corr.AVISO - 0.35   # hábito: o tempo do aviso normal
	if modo == "atento": erguer_em = corr.aviso_atual - 0.35
	if f >= erguer_em and f < corr.aviso_atual and not d.has(chave): d[chave] = true; _tecla(KEY_K, true)
	if corr.retido and f > corr.aviso_atual - corr.FECHO - 0.2 and f < corr.aviso_atual - corr.FECHO: _cap("retido_segura")
	if f > corr.aviso_atual + 0.4 and d.has(chave) and not d.has(chave + "s"): d[chave + "s"] = true; _tecla(KEY_K, false)
	return t > 60.0
