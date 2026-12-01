extends Node2D
## Primeiro desafio do Estige (roteiro aprovado, 27/11): a corrente do rio — a ordem antiga que barra portadores de
## essência — chicoteia o cais num ciclo fixo. Três bloqueios com o Escudo de Ares partem a corrente e liberam o caminho
## (só então as almas aparecem). Ensina o MOMENTO do bloqueio, sem combate.
##  · ciclo de CICLO s: o aviso (anel verde fechando na água, corrente acendendo, faixa na altura do peito) começa
##    AVISO s antes do golpe; o golpe varre a faixa x ZONA; atrás da coluna (x < ZONA.x) não chega.
##  · escudo erguido no golpe → bloqueio firme (o herói finca os pés: sem o recuo dos combates), um elo trinca.
##  · erro → o herói é jogado para trás da coluna; Fácil sem perder vida, Médio/Difícil 1 de vida. Os acertos ficam.
##  · dois erros → dica com a tecla configurada (Fácil). Com 0,9 s de escudo + 1,6 s de recarga o poder está sempre
##    pronto no aviso seguinte, mesmo depois de um bloqueio no último instante segurando até o fim.
##  · RITMO VARIADO (prévia v14, `variacao`; só Médio e Difícil): o primeiro bloqueio continua sendo o ensino. Depois do
##    primeiro acerto, os avisos seguintes vêm RETIDOS e anunciados desde o começo: anel âmbar com um anel-alvo parado,
##    o anel fecha até a metade, segura RETIDO s pulsando e só então fecha; um segundo sinal sonoro marca a retomada,
##    FECHO s antes do golpe. Quem ergue o escudo no tempo de sempre perde a cobertura (0,9 s) no golpe atrasado.
signal partida
const RETIDO := 0.7
const FECHO := 0.55
const CICLO := 3.7
const AVISO := 1.1
const ZONA := Vector2(360.0, 760.0)
const POSTE_X := 772.0
const COLUNA_X := 255.0
const ORIGEM := Vector2(600.0, 470.0)   # onde a corrente sai da água
const TEX_COLUNA := "res://assets/cenario/hades/coluna_quebrada.png"
## Poste v14 (ComfyUI v14b_poste_verde / v14b_poste_elos_verde → ferramentas/cenarios/estige_v14_camadas.py): pedra
## assentada no cais, cinta de ferro rebitada e argola. Medidas na textura: [arquivo, centro da argola, centro do losango
## de apoio da sapata no chão (entre os cantos laterais), meia-largura e meia-altura desse losango].
## Assentamento (rodada 2): o centro do losango fica na profundidade dos pés do herói (PROF px abaixo da linha do cais)
## e a sapata tem 60 px de meia-largura na tela; a sombra segue as arestas de apoio, não uma elipse solta.
const POSTE_TEX := {"inteiro": ["res://assets/cenario/hades/estige_poste_v14.png", Vector2(203.5, 270.3), Vector2(309.0, 609.0), 306.0, 166.0],
	"elos": ["res://assets/cenario/hades/estige_poste_elos_v14.png", Vector2(183.9, 289.3), Vector2(283.0, 558.0), 289.0, 165.0]}
const POSTE_MEIA_LARGURA := 60.0
const PROF := 4.0
const ARGOLA_RAIO := 8.0   # a corrente prende na parte de baixo da argola
var arena: Node2D
var jogador: Node2D
var hud: CanvasLayer
var y_chao: float = 655.0
var acertos: int = 0
var erros: int = 0
var golpes: int = 0
var pronto_no_aviso: Array = []      # testes: o Escudo estava pronto no começo de cada aviso?
var quebrada: bool = false
var _t: float = -2.6                  # espera o nome do lugar aparecer
var _fase: float = 0.0                # posição no ciclo
var _chicote: float = 0.0             # 1 = varrendo a faixa
var _brilho: float = 0.0
var _parede: StaticBody2D
var _tex_corrente: Texture2D
var _cacos: Array = []
var _estalo: float = 0.0
var _tex_poste := {}
var argola_tela := Vector2(POSTE_X - 22.0, 600.0)   # onde a corrente prende (calculado do sprite)
var apoio_tela: Array = []                          # testes/revisão: [centro, meia-largura, meia-altura] da sapata
var variacao: bool = false            # prévia do ritmo variado (Médio/Difícil); desligada até a aprovação
var retido: bool = false              # o aviso atual é retido
var aviso_atual: float = AVISO
var _ciclo_atual: float = CICLO
var _inicio: float = 0.0
var _retomou: bool = false
var log_avisos: Array = []            # testes/prévia: [tipo, antecedência do sinal, antecedência da retomada]

func iniciar(a: Node2D) -> void:
	arena = a; jogador = a.jogador; hud = a.hud; y_chao = a.y_chao
	z_index = -1
	_tex_corrente = load("res://assets/cenario/ares/corrente_s41.png")
	for k in POSTE_TEX: _tex_poste[k] = load(POSTE_TEX[k][0])
	var col := Sprite2D.new(); col.z_index = -2
	if ResourceLoader.exists(TEX_COLUNA):
		col.texture = load(TEX_COLUNA); col.scale = Vector2.ONE * (250.0 / col.texture.get_height()); col.position = Vector2(COLUNA_X, y_chao - 122.0)   # mais alta que o herói: abrigo para observar
	add_child(col); col.set_meta("coluna", true)
	if quebrada: return   # já partida (retomada, morte): ficam a coluna e o poste com o toco da corrente
	_parede = StaticBody2D.new(); _parede.position = Vector2(POSTE_X - 6.0, 300)
	var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 760); c.shape = r; _parede.add_child(c); add_child(_parede)
	hud.mostrar_objetivo("Uma corrente do rio barra o cais. Observe de trás da coluna e bloqueie o golpe com o Escudo de Ares.", 8.0)

func _escudo() -> Node: return jogador.get_node_or_null("Escudo")

func _process(d: float) -> void:
	_estalo = maxf(_estalo - d * 2.0, 0.0)
	for k in _cacos:
		k[1].y += 600.0 * d; k[0].position += k[1] * d; k[0].rotation += k[2] * d; k[0].modulate.a = maxf(k[0].modulate.a - d * 0.6, 0.0)
	queue_redraw()
	if quebrada: return
	_t += d
	if _t < 0.0: return
	var antes: float = _fase
	_fase = _t - _inicio
	if _fase >= _ciclo_atual:   # começou um aviso
		_inicio += _ciclo_atual; _fase = _t - _inicio; antes = 0.0
		_novo_ciclo()
	elif antes == 0.0 and _fase > 0.0 and golpes == 0 and pronto_no_aviso.is_empty(): _novo_ciclo()
	if retido and not _retomou and _fase >= aviso_atual - FECHO:   # retomada: o anel volta a fechar
		_retomou = true; Audio.tocar("aviso_carga", -9.0, 0.0)
	if antes < aviso_atual and _fase >= aviso_atual: _golpe()
	_brilho = clampf(_fase / aviso_atual, 0.0, 1.0) if _fase < aviso_atual else maxf(0.0, 1.0 - (_fase - aviso_atual) * 3.0)
	_chicote = clampf(1.0 - (_fase - aviso_atual) / 0.45, 0.0, 1.0) if _fase >= aviso_atual else 0.0

func _novo_ciclo() -> void:
	retido = variacao and EstadoTeste.dificuldade > 0 and acertos >= 1
	aviso_atual = AVISO + (RETIDO if retido else 0.0); _ciclo_atual = CICLO + (RETIDO if retido else 0.0); _retomou = false
	log_avisos.append(["retido" if retido else "normal", aviso_atual, FECHO if retido else AVISO])
	_aviso()

## Raio do anel do aviso (fecha sobre a água). No retido: fecha até a metade, segura pulsando e fecha de novo.
func _raio_anel() -> float:
	if not retido: return lerpf(90.0, 14.0, _fase / AVISO)
	var ini: float = aviso_atual - FECHO - RETIDO
	if _fase < ini: return lerpf(90.0, 50.0, _fase / ini)
	if _fase < aviso_atual - FECHO: return 50.0 + 3.0 * sin((_fase - ini) * 18.0)
	return lerpf(50.0, 14.0, (_fase - (aviso_atual - FECHO)) / FECHO)

func _aviso() -> void:
	var e := _escudo()
	pronto_no_aviso.append(e != null and e.disponivel() and e.recarga <= 0.0)
	Audio.tocar("aviso_carga", -12.0, 0.0)

func _golpe() -> void:
	golpes += 1
	Audio.tocar("correntes_irromper", -6.0, 0.05)
	if not is_instance_valid(jogador) or jogador.derrotado: return
	var x: float = jogador.global_position.x
	if x < ZONA.x or x > ZONA.y: return   # atrás da coluna (ou já passou): a corrente não alcança
	var e := _escudo()
	if e and e.erguido() and e.tentar_bloquear(true):   # firma os pés: sem recuo
		acertos += 1; _estalo = 1.0
		jogador._protecao = 0.25
		Efeitos.faiscas(jogador.global_position + Vector2(30, -90), Color(0.5, 1.0, 0.65), 22)
		if acertos >= 3: _partir()
		return
	erros += 1
	if EstadoTeste.dificuldade > 0: jogador.receber_dano(1)
	else: Efeitos.impacto(jogador.global_position + Vector2(0, -90), Color(0.5, 1, 0.6), false); Audio.tocar("jogador_dano", -4.0, 0.0)
	if not jogador.derrotado and jogador.has_method("empurrar"):
		jogador.empurrar(Vector2(-(x - COLUNA_X + 40.0) * 2.6, -180.0), 0.4)   # de volta para trás da coluna
	if erros == 2:   # em toda dificuldade
		if retido: hud.dica("Anel âmbar: o golpe demora. Espere o anel voltar a fechar e segure %s" % Controles.tecla("magia"), 6.0, "", false, true)
		else: hud.dica("%s · segure o Escudo quando o anel fechar" % Controles.tecla("magia"), 6.0, "", false, true)

func _partir() -> void:
	quebrada = true
	Audio.tocar("correntes_irromper", 0.0, 0.0); Audio.tocar("vidro_partir", -6.0, 0.0); Efeitos.tremer(10.0, 0.4)
	for i in 14:
		var s := Polygon2D.new(); s.polygon = PackedVector2Array([Vector2(-5, -3), Vector2(5, -3), Vector2(5, 3), Vector2(-5, 3)])
		s.color = Color(0.45, 0.9, 0.6, 0.9); s.position = Vector2(lerpf(ZONA.x, POSTE_X, i / 13.0), y_chao - 95.0); add_child(s)
		_cacos.append([s, Vector2(randf_range(-160, 160), randf_range(-260, -60)), randf_range(-9, 9)])
	if is_instance_valid(_parede): _parede.queue_free()
	EstadoTeste.corrente_estige = true; EstadoTeste.salvar()
	partida.emit()

func _draw() -> void:
	if quebrada: _poste(y_chao - 95.0)
	if not quebrada:
		var peito := y_chao - 95.0
		# anel do aviso: fecha sobre a água até o golpe
		if _fase < aviso_atual and _t >= 0.0:
			var k: float = _fase / aviso_atual
			var rr: float = _raio_anel()
			var cor_aviso: Color = Color(1.0, 0.72, 0.3) if retido else Color(0.5, 1.0, 0.65)   # âmbar = golpe retido
			if retido:   # anel-alvo parado: "segura aqui" (visível desde o começo do aviso)
				var alvo := PackedVector2Array()
				for i in 41: alvo.append(ORIGEM + Vector2(cos(TAU * i / 40.0) * 50.0, sin(TAU * i / 40.0) * 50.0 * 0.32))
				draw_polyline(alvo, Color(cor_aviso, 0.55), 1.5, true)
			var pts := PackedVector2Array()
			for i in 41: pts.append(ORIGEM + Vector2(cos(TAU * i / 40.0) * rr, sin(TAU * i / 40.0) * rr * 0.32))
			draw_polyline(pts, Color(cor_aviso, 0.35 + 0.6 * k), 3.0, true)
			draw_line(Vector2(ZONA.x, peito), Vector2(ZONA.y, peito), Color(cor_aviso, 0.12 + 0.25 * k), 18.0)   # faixa do golpe
		# corrente em repouso: da água até o poste (barra o cais); no golpe varre a faixa até a coluna
		_poste(peito)   # a corrente passa por cima da argola (o último elo prende nela)
		var argola: Vector2 = argola_tela
		var ponta: Vector2 = argola.lerp(Vector2(ZONA.x - 10.0, peito), _chicote)
		_corrente(ORIGEM, argola, 0.55 + 0.45 * _brilho)
		if _chicote > 0.0: _corrente(argola, ponta, 1.0)
		for i in 3:   # os três elos que precisam trincar
			var c := Vector2(POSTE_X - 30 + i * 30, peito - 66)
			var rachado: bool = i < acertos
			draw_arc(c, 9.0, 0, TAU, 20, Color(1.0, 0.45, 0.3) if rachado else Color(0.55, 1.0, 0.7, 0.9), 3.0, true)
			if rachado: draw_line(c + Vector2(-6, -6), c + Vector2(6, 6), Color(1, 0.8, 0.6), 2.0)
		if _estalo > 0.0: draw_circle(Vector2(POSTE_X - 30 + (acertos - 1) * 30, peito - 66), 16.0 * _estalo + 6.0, Color(1, 0.9, 0.6, 0.6 * _estalo))

## Poste de amarração do cais (sprite v14). A sapata apoia no cais na profundidade do herói; a sombra encosta nas
## arestas de apoio. Depois da ruptura fica o poste com os elos restantes.
func _poste(_peito: float) -> void:
	var qual: String = "elos" if quebrada else "inteiro"
	var tex: Texture2D = _tex_poste.get(qual)
	if tex == null: return
	var m: Array = POSTE_TEX[qual]; var arg: Vector2 = m[1]; var centro: Vector2 = m[2]
	var k: float = POSTE_MEIA_LARGURA / m[3]
	var c := Vector2(POSTE_X, y_chao + PROF)
	var pos: Vector2 = c - centro * k
	sombra_apoio(self, c, POSTE_MEIA_LARGURA, m[4] * k)
	draw_texture_rect(tex, Rect2(pos, tex.get_size() * k), false, Color(0.9, 0.95, 0.93))
	argola_tela = pos + arg * k + Vector2(0, ARGOLA_RAIO)
	apoio_tela = [c, POSTE_MEIA_LARGURA, m[4] * k]

## Sombra de contato de uma peça apoiada num losango (cantos esquerdo, frente, direito e fundo em volta de c): oclusão
## escura colada às arestas da frente e uma sombra curta projetada para a direita e para baixo (luz do alto à esquerda).
static func sombra_apoio(n: CanvasItem, c: Vector2, w: float, h: float) -> void:
	var los := func(cc: Vector2, ww: float, hh: float) -> PackedVector2Array:
		return PackedVector2Array([cc + Vector2(-ww, 0), cc + Vector2(0, hh), cc + Vector2(ww, 0), cc + Vector2(0, -hh)])
	n.draw_colored_polygon(los.call(c + Vector2(9, 3), w * 1.1, h * 1.1), Color(0, 0, 0, 0.16))   # projetada, curta
	n.draw_colored_polygon(los.call(c + Vector2(2, 1), w * 1.05, h * 1.07), Color(0, 0, 0, 0.22))
	n.draw_colored_polygon(los.call(c + Vector2(0, 1), w * 1.0, h * 1.0), Color(0, 0, 0, 0.3))      # oclusão colada
	n.draw_polyline(PackedVector2Array([c + Vector2(-w, 1), c + Vector2(0, h + 1.5), c + Vector2(w, 1)]), Color(0, 0, 0, 0.55), 2.0, true)

func _corrente(a: Vector2, b: Vector2, brilho: float) -> void:
	var dist := a.distance_to(b); if dist < 2.0: return
	var dir := (b - a) / dist; var n := int(dist / 18.0)
	for i in n:
		var p := a + dir * (i * 18.0 + 9.0)
		var vert: bool = i % 2 == 0
		var w: float = 11.0 if vert else 5.0
		draw_set_transform(p, dir.angle(), Vector2(1.0, 0.62 if vert else 1.0))   # elos ovais, um de frente e um de perfil
		draw_arc(Vector2.ZERO, 8.0, 0, TAU, 14, Color(0.4, 0.95, 0.6, 0.22 * brilho), w + 4.0, true)   # brilho verde da ordem antiga
		draw_arc(Vector2.ZERO, 8.0, 0, TAU, 14, Color(0.09, 0.1, 0.11), 4.5 if vert else 3.5, true)   # ferro
		draw_arc(Vector2.ZERO, 8.0, PI * 1.1, PI * 1.6, 6, Color(0.42, 0.46, 0.46, 0.9), 1.5, true)   # luz no ferro
		draw_arc(Vector2.ZERO, 6.0, 0, TAU, 12, Color(0.6, 1.0, 0.75, 0.55 * brilho), 1.2, true)   # veio aceso por dentro
	draw_set_transform(Vector2.ZERO)
