extends SceneTree
## Varredura de enquadramentos (molduras, painéis e quadros com imagem ou texto) na câmera do jogo.
## Uso (com janela/xvfb): godot --fixed-fps 30 --path Projeto -s res://testes/captura_enquadramentos.gd -- <pasta> [parte]
## parte 1: prólogo (molduras da folha), Arquivos (estandarte e registro), menu (dificuldade, controles)
## parte 2: painéis de vitória dos cinco deuses, pausa, epílogo (escolha, confirmação, carga, cartela)
var pasta := ""; var parte := "1"; var q := 0; var t := 0.0; var d := {}; var passo := 0; var marca := 0.0
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); pasta = a[0]; parte = a[1] if a.size() > 1 else "1"
	DirAccess.make_dir_recursive_absolute(pasta)
func _cap(n: String) -> void:
	root.get_texture().get_image().save_png("%s/%s.png" % [pasta, n]); print("CAP ", n)
func _ir(cena: String) -> void:
	change_scene_to_file(cena); marca = t; passo += 1
func _process(dt: float) -> bool:
	q += 1; t += dt
	var e = root.get_node_or_null("/root/EstadoTeste")
	if e == null: return false
	if q == 1:
		e.limpar(); e.dificuldade = 0; e.fase_essencia = 2; e.entrada_pendente = ""
		_ir("res://cenas/historia/abertura.tscn" if parte == "1" else "res://cenas/chefes/chefe_ares.tscn"); return false
	var c := current_scene
	if c == null: return false
	var s: float = t - marca
	if parte == "1": return _parte1(c, e, s)
	return _parte2(c, e, s)

func _parte1(c, e, s: float) -> bool:
	match passo:
		1:   # prólogo: página 0 (oficina + folha) e página 3 (ruínas + folha escurecida)
			if s > 2.5 and not d.has("p0"): d["p0"] = true; _cap("p1_prologo_moldura_folha")
			if s > 2.6 and not d.has("av"): d["av"] = true; c.indice = 2; c._texto.visible_ratio = 1.0; c._avancar()
			if s > 5.5: _cap("p1_prologo_moldura_ruinas"); _ir("res://cenas/areas/sala_arquivos.tscn")
		2:
			if s > 1.5 and not d.has("e1"): d["e1"] = true; c._examinar("estandarte")
			if s > 3.0 and not d.has("c1"): d["c1"] = true; _cap("p1_arquivos_estandarte"); c.dialogo.pular()
			if s > 4.0 and not d.has("e2"): d["e2"] = true; c._examinar("registro")
			if s > 5.5: _cap("p1_arquivos_registro"); c.dialogo.pular(); _ir("res://cenas/menu_inicial.tscn")
		3:
			if s > 1.0 and not d.has("dif"): d["dif"] = true; c._abrir_escolha()
			if s > 1.8 and not d.has("cdif"): d["cdif"] = true; _cap("p1_menu_dificuldade"); c._escolha.hide(); c.get_node("BotaoControles").pressed.emit()
			if s > 3.0: _cap("p1_menu_controles"); return true
	return t > 60.0

const PAINEIS := [
	["ESSÊNCIA DE AFRODITE ABSORVIDA", "Novo poder até o fim da próxima fase: Bênção de Afrodite (K).\nPerdeu: o som da risada da sua mãe."],
	["ESSÊNCIA DE ARES ABSORVIDA", "Novo poder até o fim da próxima fase: Escudo de Ares (K).\nPerdeu: o medo que o fazia recuar.\nA Bênção de Afrodite se apagou."],
	["ESSÊNCIA DE HADES ABSORVIDA", "Novo poder até o fim da próxima fase: Passo das Sombras (K).\nPerdeu: o calor das próprias mãos.\nO Escudo de Ares se apagou."],
	["ESSÊNCIA DE POSEIDON ABSORVIDA", "Novo poder até o fim da próxima fase: Salto da Maré (K).\nPerdeu: o próprio fôlego.\nO Passo das Sombras se apagou."],
	["ESSÊNCIA DE ZEUS ABSORVIDA", "Quinta marca: o Raio de Zeus, guardado para o fim.\nPerdeu: o próprio silêncio.\nO Salto da Maré se apagou."]]

func _parte2(c, e, s: float) -> bool:
	match passo:
		1:   # painéis de vitória (o mesmo painel da HUD, com o texto de cada deus) e a pausa
			if s < 1.5: return false
			var i: int = int((s - 1.5) / 1.2)
			if i < PAINEIS.size():
				if not d.has("pn%d" % i): d["pn%d" % i] = true; c.hud.mostrar_resultado(PAINEIS[i][0], PAINEIS[i][1], "Continuar"); d["pc%d" % i] = s
				elif s > d["pc%d" % i] + 0.9 and not d.has("cp%d" % i): d["cp%d" % i] = true; _cap("p2_painel_%d" % i)
				return false
			if not d.has("pausa"): d["pausa"] = true; c.hud._resultado.hide(); c.hud.bloquear_pausa = false; c.hud._abrir_pausa(); d["tp"] = s
			if s > d.tp + 1.0: _cap("p2_pausa"); get_root().get_tree().paused = false; e.fase_essencia = 5; _ir("res://cenas/historia/epilogo.tscn")
		2:   # epílogo: direto na escolha (retomada), confirmação, carga e cartela
			if s > 1.0 and not d.has("pg"): d["pg"] = true; c.indice = c.paginas.size() - 2; c._texto.visible_ratio = 1.0; c._avancar()
			if s > 3.0 and not d.has("esc"): d["esc"] = true; c._texto.visible_ratio = 1.0; c._mostrar_escolha(); _cap("p2_epilogo_escolha")
			if s > 3.5 and not d.has("conf"): d["conf"] = true; c._pedir_confirmacao()
			if s > 4.5 and not d.has("cconf"): d["cconf"] = true; _cap("p2_epilogo_confirmacao"); c._voltar_escolha(); c._selecionar_romper(); c.carga = 0.55; c.fase_escolha = "aguarda"
			if s > 5.3 and not d.has("ccar"): d["ccar"] = true; c._barra.text = "Carregando o Raio  55%"; _cap("p2_epilogo_carga")
			if s > 5.5 and not d.has("cart"): d["cart"] = true; c.fase_escolha = ""; c._barra.hide(); c._mostrar_cartela({"texto": "Poderes: a serviço de Cronos\nVoz: nunca mais em silêncio"})
			if s > 10.5: _cap("p2_epilogo_cartela"); return true
	return t > 60.0
