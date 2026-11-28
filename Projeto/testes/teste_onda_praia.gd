extends SceneTree
## Primeiro uso do Passo das Sombras: a onda da praia das Ruínas Alagadas, só por eventos de tecla.
## Uso: godot --headless --fixed-fps 30|60 --path Projeto -s res://testes/teste_onda_praia.gd -- <normal|remap|salvo> [dificuldade] [pasta]
## Roteiro por ciclo (3,2 s; aviso 1,0 s com a água recuando e a crista se formando; quebra 0,5 s):
##   1 entra andando no aviso e NÃO usa o Passo → a crista o pega (falha) · 2 idem (falha → dica com a tecla)
##   3 entra andando no aviso e atravessa a crista em névoa → do outro lado; os afogados surgem
## Checa: erros, dano por dificuldade, empurrão para trás do bloco, dica com a tecla configurada só depois do 2º erro,
## Passo com a duração e a recarga atuais (0,2 s / 1,4 s), pronto em cada aviso, travessia salva, inimigos depois.
## remap: magia em L — K não vira névoa. salvo: onda já atravessada → sem parede, afogados direto.
var modo := ""; var dif := 0; var saida := ""; var q := 0; var t := 0.0; var d := {}; var log_ev: Array = []
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); modo = a[0]; dif = int(a[1]) if a.size() > 1 else 0; saida = a[2] if a.size() > 2 else ""
	if saida != "": DirAccess.make_dir_recursive_absolute(saida)
func _cap(n: String) -> void:
	if saida != "" and not d.has("cap_" + n): d["cap_" + n] = true; root.get_texture().get_image().save_png("%s/%s.png" % [saida, n])
func _acao(n: String, p: bool) -> void:
	var ev := InputEventAction.new(); ev.action = n; ev.pressed = p; Input.parse_input_event(ev)
func _tecla(k: int, p: bool) -> void:
	var ev := InputEventKey.new(); ev.keycode = k; ev.physical_keycode = k; ev.pressed = p; Input.parse_input_event(ev)
func _mag() -> int: return KEY_L if modo == "remap" else KEY_K
func _ir(j, x: float, tol: float = 8.0) -> bool:
	var dx: float = x - j.global_position.x
	_acao("mover_direita", dx > tol); _acao("mover_esquerda", dx < -tol)
	return absf(dx) <= tol
func _textos(no: Node) -> Array:
	return no.find_children("*", "Label", true, false).filter(func(l): return l.is_visible_in_tree()).map(func(l): return l.text)

func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = dif; e.fase_essencia = 3; e.fase_id = "poseidon"; e.onda_praia = (modo == "salvo")
		e.entrada_pendente = "subterraneo"; e.cena_atual = "res://cenas/areas/area07_poseidon.tscn"
		Controles.definir("magia", _mag())
		change_scene_to_file("res://cenas/areas/area07_poseidon.tscn"); return false
	var c := current_scene
	if c == null or not c.scene_file_path.ends_with("area07_poseidon.tscn") or c.get("jogador") == null: return false
	var j = c.jogador; var o = c.get("onda")
	if d.has("soltar_k") and q >= d.soltar_k: _tecla(d.k_tecla, false); d.erase("soltar_k")
	if modo == "salvo":
		if t > 3.0:
			print("RESULTADO salvo: onda ativa=%s (blocos na areia=%s) | parede=%s | inimigos em cena=%d | contador='%s'" % [o != null and not o.passou, o != null, o != null and is_instance_valid(o._parede), c.get_tree().get_nodes_in_group(&"inimigos").size(), c.hud._contador.text]); return true
		return false
	if o == null: print("RESULTADO %s: sem onda" % modo); return true
	var p = j.get_node("Passo")
	if not d.has("ini"):
		d["ini"] = true; d["vida0"] = j.vida; d["contador0"] = c.hud._contador.text; d["inim0"] = c.get_tree().get_nodes_in_group(&"inimigos").size()
		d["passo"] = "%.1f/%.1f" % [p.DURACAO, p.RECARGA]
		p.usou.connect(func(): log_ev.append("%.1f passo x=%d" % [t, int(j.global_position.x)]))
	if o.passou:
		_acao("mover_direita", false); _acao("mover_esquerda", false)
		if not d.has("fim"): d["fim"] = t; d["vida_trav"] = j.vida; _cap("o4_atravessou"); log_ev.append("%.1f atravessou" % t)
		if t > d.fim + 0.8:
			print("RESULTADO %s dif=%d (%s FPS): atravessou=true | ondas=%d erros=%d | usou o Passo na travessia=%s | vida %d→%d na travessia | empurrões=%s | dica após 2 erros=%s (com '%s') | K com remap virou névoa=%s | Passo %s s | pronto nos avisos=%s | contador antes='%s' | inimigos antes=%d depois=%d | salvo=%s | eventos=%s" % [
				modo, dif, OS.get_environment("FPS"), o.ondas, o.erros, o.usou_passo_na_travessia, d.vida0, d.vida_trav, d.get("emp", []), d.get("dica", false), Controles.tecla("magia"),
				d.get("k_nevoa", "-"), d.passo, o.pronto_no_aviso, d.contador0, d.inim0, c.get_tree().get_nodes_in_group(&"inimigos").size(), e.onda_praia, log_ev])
			return true
		return false
	if t > 60.0: print("RESULTADO %s: não atravessou (erros %d) %s" % [modo, o.erros, log_ev]); return true
	# remap: um toque em K antes de tudo não pode virar névoa
	if modo == "remap" and t > 1.0 and not d.has("k_t"): d["k_t"] = true; _tecla(KEY_K, true); d["k_q"] = q
	if modo == "remap" and d.has("k_q") and q == d.k_q + 3: d["k_nevoa"] = p.em_nevoa() or p.recarga > 0.0; _tecla(KEY_K, false)
	var f: float = o._fase if o._t >= 0.0 else -1.0
	if f >= 0.0 and f < 0.1 and d.get("tent_ciclo", -1) != o.ondas: d["tent_ciclo"] = o.ondas; d["tent"] = o.erros + 1   # tentativa fixada no começo do aviso
	var tent: int = d.get("tent", 1)
	if OS.get_environment("DEPURAR") != "" and f >= o.AVISO - 0.2 and f < o.AVISO + o.QUEBRA + 0.3: print("DBG t=%.2f f=%.2f x=%d crista=%d nevoa=%s rec=%.2f vel=%d esc=%.1f desab=%s parede=%s y=%d" % [t, f, int(j.global_position.x), int(o.crista_x()), p.em_nevoa(), p.recarga, int(j.velocity.x), j.get_node("Visual").scale.x, o._col.disabled, j.is_on_wall(), int(j.global_position.y)])
	if o.erros != d.get("erros_v", 0):
		d["erros_v"] = o.erros; log_ev.append("%.1f pego pela crista (erro %d)" % [t, o.erros]); _cap("o2_erro%d" % o.erros)
		d["x_erro"] = j.global_position.x; d["t_erro"] = t
	if d.has("t_erro") and t > d.t_erro + 0.6 and not d.has("emp_%d" % o.erros): d["emp_%d" % o.erros] = true; d["emp"] = d.get("emp", []) + [int(j.global_position.x)]
	if o.erros >= 2 and not d.has("dica"): d["dica"] = _textos(c.hud).any(func(x): return x.contains("crista quebrar") and x.contains(Controles.tecla("magia")))
	if o.erros < 2 and _textos(c.hud).any(func(x): return x.contains("crista quebrar")): d["dica_cedo"] = true
	# atrás do bloco na água alta; avança no aviso; na tentativa 3 vira névoa quando a crista chega perto
	if f < 0.0 or f >= o.AVISO + o.QUEBRA:
		if f > o.AVISO + o.QUEBRA + 0.6: _cap("o0_alta")
		_ir(j, 500.0)
		d.erase("n_%d" % tent)
	elif f < o.AVISO:
		_acao("mover_esquerda", false); _acao("mover_direita", true)
		if f > 0.2: _cap("o1a_recuando")
		if f > 0.75: _cap("o1b_crista")
	else:
		_acao("mover_direita", true)
		if f > o.AVISO + 0.15: _cap("o2q_quebra")
		if tent >= 3 and not d.has("n_%d" % tent) and o.crista_x() - j.global_position.x < 90.0 and p.pronto():
			d["n_%d" % tent] = true; d["k_tecla"] = _mag(); _tecla(_mag(), true); d["soltar_k"] = q + 2; _cap("o3_nevoa")
	return false
