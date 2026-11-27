extends SceneTree
## Primeiro desafio do Escudo nas Margens do Estige (corrente_estige.gd), só por eventos de tecla.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_corrente_estige.gd -- <normal|remap> <dificuldade 0|1|2> [pasta]
## Roteiro por ciclo (3,7 s; aviso 1,1 s antes do golpe), o herói esperando dentro da faixa:
##   1 bloqueio · 2 erro · 3 erro (→ dica com a tecla configurada) · 4 bloqueio no ÚLTIMO instante, escudo mantido até
##   esgotar (pior caso da recarga) · 5 bloqueio → a corrente parte
## Checa: acerto preservado depois dos erros; Fácil sem perda de vida, Médio/Difícil −1 por erro; erro empurra para trás
## da coluna; bloqueio firma os pés (sem recuo); Escudo pronto no aviso seguinte ao bloqueio no último instante;
## com remap (L) a tecla K não ergue o escudo; almas só depois que a corrente parte; salvo → ao voltar não há corrente.
var modo := ""; var dif := 0; var saida := ""; var q := 0; var t := 0.0; var d := {}
const PLANO := ["bloco", "erro", "erro", "ultimo", "bloco"]
var log_ciclos: Array = []
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; dif = int(a[1]) if a.size() > 1 else 0; saida = a[2] if a.size() > 2 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _mag() -> int: return KEY_L if modo == "remap" else KEY_K
func _ir(j, x: float) -> void:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > 12.0); _acao("mover_esquerda", dx < -12.0)
func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).map(func(l): return l.text)

func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = dif; e.fase_essencia = 2; e.fase_id = "hades"; e.corrente_estige = (modo == "salvo")
		e.entrada_pendente = "estige"; e.cena_atual = "res://cenas/areas/area05_hades.tscn"
		Controles.definir("magia", KEY_L if modo == "remap" else KEY_K)   # o padrão é K (as opções salvas podem ter outra)
		change_scene_to_file("res://cenas/areas/area05_hades.tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.ends_with("area05_hades.tscn") or c.get("jogador") == null: return false
	var j = c.jogador; var corr = c.get("corrente")
	if modo == "salvo":
		if t > 6.0:
			var almas := c.get_tree().get_nodes_in_group("inimigos").size()
			print("RESULTADO salvo: desafio ativo=%s (poste e coluna no cais=%s) | inimigos em cena=%d | objetivo='%s'" % [corr != null and not corr.quebrada, corr != null, almas, c.hud.objetivo]); return true
		return false
	if corr == null: print("RESULTADO %s: sem corrente" % modo); return true
	if not d.has("ini"):
		d["ini"] = true; d["vida0"] = j.vida; d["inimigos_antes"] = c.get_tree().get_nodes_in_group("inimigos").size(); d["obj0"] = c.hud.objetivo
		d["tecla"] = Controles.tecla("magia")
	if corr.quebrada:
		if not d.has("fim"): d["fim"] = t; _acao("mover_direita", false); _acao("mover_esquerda", false); _tecla(_mag(), false); _cap("e5_partida")
		if t > d.fim + 3.4:   # a 1ª alma sai da névoa 1,6 s depois (as outras só quando ela cair)
			var inim := c.get_tree().get_nodes_in_group("inimigos").size()
			print("RESULTADO %s dif=%d (%s FPS): golpes=%d acertos=%d erros=%d | ciclos=%s | vida %d→%d | dica após 2 erros=%s (com '%s') | K com remap ergueu=%s | último instante: escudo subiu %s antes do golpe=%s | pronto nos avisos=%s | inimigos antes=%d depois=%d | salvo=%s | objetivo antes='%s' depois='%s'" % [
				modo, dif, OS.get_environment("FPS"), corr.golpes, corr.acertos, corr.erros, log_ciclos, d.vida0, j.vida, d.get("dica", false), d.tecla, d.get("k_ergueu", "-"),
				"%.3f s" % d.get("ultimo_folga", -1.0), d.get("ultimo_antes_do_golpe", "-"), corr.pronto_no_aviso, d.inimigos_antes, inim, e.corrente_estige, d.obj0, c.hud.objetivo])
			return true
		return false
	var k: int = maxi(corr.pronto_no_aviso.size() - 1, 0)   # ciclo atual (conta os avisos; o golpe vem 1,1 s depois)
	if k >= PLANO.size() + 3: print("RESULTADO %s: a corrente não partiu (acertos %d erros %d) %s pronto=%s" % [modo, corr.acertos, corr.erros, log_ciclos, corr.pronto_no_aviso]); return true
	var plano: String = PLANO[mini(k, PLANO.size() - 1)] if k < PLANO.size() else "bloco"
	var fase: float = corr._fase if corr._t >= 0.0 else -1.0
	var esc = j.get_node("Escudo")
	# posição: espera atrás da coluna até o primeiro aviso e então fica dentro da faixa
	if corr._t < -0.3: _ir(j, 200.0)
	elif not j.derrotado:
		if fase < 0.95 or fase > 1.5: _ir(j, 470.0)
		else: _acao("mover_direita", false); _acao("mover_esquerda", false)   # parado na hora do golpe
	if fase < 0.0: return false
	var chave := "c%d" % k
	# remap: no primeiro ciclo, um toque em K (fora do golpe) não deve erguer o escudo
	if modo == "remap" and k == 0 and fase > 0.2 and not d.has("k_t"):
		d["k_t"] = true; _tecla(KEY_K, true)
	if modo == "remap" and d.has("k_t") and not d.has("k_ergueu") and fase > 0.3: d["k_ergueu"] = esc.erguido(); _tecla(KEY_K, false)
	match plano:
		"bloco":
			if fase >= 0.72 and fase < 1.0 and not d.has(chave + "p"): d[chave + "p"] = true; _tecla(_mag(), true)
			if fase >= 1.35 and d.has(chave + "p") and not d.has(chave + "s"): d[chave + "s"] = true; _tecla(_mag(), false)
		"ultimo":
			# o escudo sobe UM quadro antes do golpe: o _process deste roteiro roda antes do da corrente e a tecla só é lida
			# na física do quadro seguinte, então aperta quando faltam entre 1 e 2 quadros para o golpe
			if fase >= corr.AVISO - dt * 2.0 and fase < corr.AVISO - dt and not d.has(chave + "p"): d[chave + "p"] = true; d["ultimo_folga"] = corr.AVISO - fase; _tecla(_mag(), true)
			if d.has(chave + "p") and not d.has(chave + "ergueu_em") and esc.erguido(): d[chave + "ergueu_em"] = true; d["ultimo_antes_do_golpe"] = corr.golpes == k   # subiu antes do golpe?
			if fase >= 2.4 and d.has(chave + "p") and not d.has(chave + "s"): d[chave + "s"] = true; _tecla(_mag(), false)   # segurou até esgotar
	if fase >= 1.0 and fase < 1.1 and not d.has(chave + "x0"): d[chave + "x0"] = j.global_position.x
	if fase >= 1.4 and not d.has(chave + "x1") and d.has(chave + "x0"):
		d[chave + "x1"] = j.global_position.x
		log_ciclos.append("%s:%s Δx=%d vida=%d" % [k + 1, plano, int(d[chave + "x1"] - d[chave + "x0"]), j.vida])
		_cap("e%d_%s" % [k + 1, plano])
	if corr.erros >= 2 and not d.has("dica"):
		d["dica"] = _textos(c.hud).any(func(x): return x.contains("segure o Escudo") and x.contains(String(d.tecla)))
	if t > 80.0: print("RESULTADO %s: tempo esgotado (golpes %d)" % [modo, corr.golpes]); return true
	return false
