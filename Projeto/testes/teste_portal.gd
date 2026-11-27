extends SceneTree
## Portal temático depois da vitória: vence o chefe → o portão cai do céu → selo/salvar → "Continuar" → portal abre → herói entra → destino.
## Também confere a retomada pelo menu logo depois da vitória (sem entrar no portal).
## Uso: godot --fixed-fps 30 --path Projeto -s res://testes/teste_portal.gd -- <cena_do_chefe> <entrar|menu> [pasta]
var q := 0; var cena := ""; var modo := "entrar"; var saida := ""; var d := {}; var marca := 0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); cena = a[0]; modo = a[1] if a.size() > 1 else "entrar"; saida = a[2] if a.size() > 2 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
	change_scene_to_file(cena)
func _cap(n: String) -> void:
	if saida != "": root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var e := InputEventAction.new(); e.action = n; e.pressed = p; Input.parse_input_event(e)
func _process(_dt: float) -> bool:
	q += 1
	var c := current_scene
	if c == null: return false
	var nome: String = c.scene_file_path
	if not d.has("fim") and nome != cena:  # saiu da arena
		d["fim"] = nome; marca = q
	if modo == "menu" and d.has("fim"):  # retomada pelo menu
		if q >= marca + 20 and not d.has("menu_btn") and c.get_node_or_null("Continuar"): d["menu_btn"] = c.get_node("Continuar").text; c.continuar()
		if d.has("menu_btn") and nome != d["fim"] and not d.has("retomou"): d["retomou"] = nome; marca = q
		if d.has("retomou") and q == marca + 20:
			print("RESULTADO portal (menu): cena salva depois da vitória=%s | menu '%s' → %s" % [d.get("cena_salva"), d.get("menu_btn"), d["retomou"]]); return true
		return false
	if d.has("fim"):
		if q == marca + 20:
			_cap("09_destino")
			print("RESULTADO portal (%s): na luta=%s | caiu=%s (y=%s) | depois da vitória: cena salva=%s | abriu=%s | entrou → %s" % [modo, d.get("estado0"), d.has("pousou"), d.get("pousou_y"), d.get("cena_salva"), d.get("abriu"), d["fim"]])
			return true
		return false
	if not ("chefe" in c) or c.chefe == null: return false
	var j = c.jogador; var p = c._portal_t
	j._protecao = 5.0
	if q == 22: j.global_position.x = 880.0; j.velocity = Vector2.ZERO  # herói ao lado do portal (escala)
	if q == 30: _cap("01_luta"); d["estado0"] = ("visível" if p.visible else "fora de cena") if p else "-"
	if p and p._caindo and not d.has("caiu"): d["caiu"] = q
	if d.has("caiu") and q == d["caiu"] + 11: _cap("02_caindo")
	if p and d.has("caiu") and not p._caindo and not d.has("pousou"): d["pousou"] = q; d["pousou_y"] = p.position.y
	if d.has("pousou") and q == d["pousou"] + 3: _cap("03_impacto")
	if d.has("pousou") and q == d["pousou"] + 30: _cap("04_fechado")
	if q == 40:
		if c.get("_narr"): c._narr.vencer_para_teste()   # Afrodite: contenção, golpe final e preço (narrativa de 26/11)
		else: c.chefe._protecao = 0.0; c.chefe.escudo_frontal = false; c.chefe.vida = 1; c.chefe.receber_dano(1)
	if c.get("_narr") and c._narr.dialogo.ativo: c._narr.dialogo.pular()   # a voz no mapa
	if c.resultado == "vitoria" and c.hud._resultado.visible and not d.has("painel"):
		d["painel"] = q; d["cena_salva"] = root.get_node("/root/EstadoTeste").cena_atual
	if d.has("painel") and q == d["painel"] + 10:
		if modo == "menu": change_scene_to_file("res://cenas/menu_inicial.tscn"); d["menu"] = q; return false
		c._continuar(); d["abriu_q"] = q
	if d.has("abriu_q"):
		if q == d["abriu_q"] + 12: _cap("05_abrindo")
		if q == d["abriu_q"] + 30: _cap("06_abrindo_b")
		if q == d["abriu_q"] + 2: j.global_position.x = 880.0; j.velocity = Vector2.ZERO
		if p and p.estado == 2 and not d.has("lib"): d["lib"] = q; d["abriu"] = true; _cap("07_liberado")
		if d.has("lib") and q > d["lib"] + 15: _acao("mover_direita", true)
		if d.has("lib") and q == d["lib"] + 30: _cap("08_entrando")
	return q > 1500
