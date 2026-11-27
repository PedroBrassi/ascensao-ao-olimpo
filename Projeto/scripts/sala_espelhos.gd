extends Node2D
## Galeria dos Espelhos (entre o Jardim e o Santuário de Afrodite; "Palácio das Ilusões" no PDF).
## Enigma de dois espelhos: luz da janela → 1º espelho (pedestal) → 2º espelho (no alto da coluna) → disco sobre a porta.
## - Cada espelho gira com a ação "interagir" (tecla configurável) e só reage perto dele; a tecla aparece só junto
##   do espelho que o herói alcança, e esse espelho ganha um contorno de luz (fica claro qual está girando).
## - O feixe é sempre visível. Quando a luz chega ao 2º espelho, ele acende de leve e passa a refletir (progresso
##   parcial). Quando o reflexo dele toca o disco, o disco carrega, acende e a porta abre (confirmação principal).
## - Experimentação livre: girar errado só desvia a luz; nada se perde. Parado tempo demais (Fácil), uma dica curta.
## - A solução se deduz olhando: a janela, os dois espelhos e o disco estão sempre à vista.
## - Ilusão (uma vez por tentativa): ~2,5 s depois de a luz chegar ao 2º espelho, uma ilusão de Afrodite sai de um
##   espelho da parede, vai até o 1º espelho e, após ~1 s de aviso, gira-o uma posição (o 2º fica como estava).
##   Um golpe antes disso a desfaz e nada muda. Se o enigma for resolvido antes, ela some e a porta fica aberta.
signal porta_aberta

const CHAO := 574.0
const FONTE := Vector2(150, 72)             # onde o facho de sol entra (janela alta à esquerda, pintada no fundo)
const M1 := Vector2(430, 487)              # pivô do 1º espelho (modelo 3D apoiado no chão: laje em y 574)
const M2 := Vector2(760, 300)              # centro do 2º espelho (no alto da coluna)
const RECEPTOR := Vector2(1120, 206)       # disco sobre a porta
const PORTA_X := 1120.0
const RAIO_M := 30.0                       # raio útil de cada espelho (o feixe precisa acertar dentro)
const RAIO_RECEPTOR := 28.0
const ALCANCE := 85.0
const CARGA := 0.7
const OCIOSO := 14.0                       # segundos sem girar → dica (Fácil)
const SALA := "res://cenas/areas/sala_espelhos.tscn"
const SANTUARIO := "res://cenas/chefes/chefe_afrodite.tscn"
const C := "res://assets/cenario/afrodite/"

var jogador: CharacterBody2D
var hud: CanvasLayer
var angulos: Array = [[], []]   # 6 posições por espelho (graus); a certa é calculada pela geometria
var certo: Array = [0, 0]       # índice da posição certa
var estado: Array = [0, 0]      # posição atual (índice)
var _ang: Array = [0.0, 0.0]    # ângulo visual animado
var _corpo: Array = []          # Sprite2D das molduras
var _vidro: Array = []
var _perto: int = -1            # espelho ao alcance do herói (-1 = nenhum)
var m2_aceso: bool = false      # a luz chegou ao 2º espelho
var resolvido: bool = false     # disco aceso e porta aberta
var _carga: float = -1.0
var _flash: float = 0.0
var _t: float = 0.0
var _ocioso: float = 0.0
var giros: int = 0
var _disco: Sprite2D
var _porta_f: Sprite2D
var _porta_a: Sprite2D
var _legenda: Label
var _fonte: Font
var _saindo: bool = false
var _dicas_dadas: Dictionary = {}
const ESPERA_ILUSAO := 2.5                 # tempo para o jogador perceber que acertou o 2º espelho
const SAIDA_ILUSAO := Vector2(624, 574)    # sob o espelho pintado na parede de onde ela sai (centro ~ 624, 306)
var ilusao: CharacterBody2D
var _ilusao_feita: bool = false
var _m2_desde: float = 0.0
var _desalinhado: float = 0.0              # > 0: placa "DESALINHADO" e brilho vermelho no 1º espelho
var ilusao_golpes: int = 0                 # testes
var ilusao_desfeitas: int = 0
const DEMORA_CORRIGIR := 8.0               # sem corrigir o espelho sabotado por este tempo → dica de correção (Fácil)
var _sabotado_desde: float = -1.0          # >= 0: o 1º espelho foi sabotado e ainda não voltou
var _no_lugar: float = 0.0                 # > 0: placa "NO LUGAR" (ilusão desfeita a tempo)

func _ready() -> void:
	_fonte = UiEstilo.fonte_titulo(700)
	var cam := Camera2D.new(); cam.position = Vector2(640, 360); add_child(cam); cam.make_current()
	_montar_cenario()
	_calcular_angulos()
	_montar_espelhos()
	_montar_porta()
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate()
	jogador.position = Vector2(250, CHAO - 54); jogador.z_index = 2; add_child(jogador); jogador.ponto_de_retorno = jogador.position  # na frente da coluna e dos pedestais
	var frente := C + "sala_frente.png"
	if ResourceLoader.exists(frente):
		var fr := _camada(load(frente), 10); fr.position.y = 80.0; fr.modulate = Color(0.9, 0.86, 0.88); add_child(fr)  # roseiras do primeiro plano mais baixas: não cobrem o herói
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); add_child(hud)
	EstadoTeste.entrar_cena(SALA, "jardim")  # parte da Fase 1 (o Santuário começa com 3 tentativas)
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima); hud.set_tentativas_livres()
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(func(): get_tree().reload_current_scene())
	Audio.musica("afrodite")
	if EstadoTeste.sala_espelhos: _restaurar()
	if EstadoTeste.entrada_pendente != "":
		EstadoTeste.entrada_pendente = ""
		hud.entrada(Color(1, 0.86, 0.93, 1.0), "Galeria dos Espelhos", "A luz da janela abre o caminho até Afrodite")
	if resolvido: _objetivo_saida(6.0)
	else: hud.mostrar_objetivo("Leve a luz da janela até o disco sobre a porta. Os dois espelhos precisam trabalhar juntos.", 7.0)

func _camada(tex: Texture2D, z: int) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = tex; s.centered = false; s.scale = Vector2(1280.0 / tex.get_width(), 720.0 / tex.get_height()); s.z_index = z
	return s

func _montar_cenario() -> void:
	var fundo := C + "sala_fundo.png"
	if ResourceLoader.exists(fundo):
		add_child(_camada(load(fundo), -10))
	else:
		var r := ColorRect.new(); r.color = Color(0.45, 0.32, 0.36); r.size = Vector2(1280, 720); r.z_index = -10; add_child(r)
	var chao := StaticBody2D.new(); chao.position = Vector2(0, CHAO); chao.collision_mask = 6; add_child(chao)
	var col := CollisionShape2D.new(); var rs := RectangleShape2D.new(); rs.size = Vector2(1200, 52); col.shape = rs; col.position = Vector2(660, 26); chao.add_child(col)
	for x in [150.0, 1150.0]:
		var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r2 := RectangleShape2D.new(); r2.size = Vector2(20, 700); c.shape = r2; p.add_child(c); add_child(p)

# ---------- geometria ----------
static func refletir(d: Vector2, ang_graus: float) -> Vector2:
	var n := Vector2.RIGHT.rotated(deg_to_rad(ang_graus))
	return d - 2.0 * d.dot(n) * n

## A posição certa de cada espelho sai da geometria (normal na bissetriz entre a luz que chega e a que deve sair);
## as outras 5 posições ficam a 30° umas das outras. Cada espelho começa numa posição errada.
func _calcular_angulos() -> void:
	var entra := [(M1 - FONTE).normalized(), (M2 - M1).normalized()]
	var sai := [(M2 - M1).normalized(), (RECEPTOR - M2).normalized()]
	var inicio := [2, 3]
	for i in 2:
		var a: float = rad_to_deg((entra[i] - sai[i]).angle())
		certo[i] = 4 if i == 0 else 2
		var lista: Array = []
		for k in 6: lista.append(snappedf(fposmod(a + (k - certo[i]) * 30.0 + 180.0, 360.0) - 180.0, 0.01))
		angulos[i] = lista; estado[i] = inicio[i]; _ang[i] = lista[inicio[i]]

## Caminho da luz: lista de pontos e até onde chegou ("m2", "receptor" ou "").
func trajeto(visual: bool = false) -> Array:
	var a1: float = _ang[0] if visual else angulos[0][estado[0]]
	var pts := [FONTE, M1]
	var d := refletir((M1 - FONTE).normalized(), a1)
	var acerto := _acerta(M1, d, M2, RAIO_M)
	if not acerto:
		pts.append(_fim(M1, d)); return [pts, ""]
	pts.append(M2)
	var a2: float = _ang[1] if visual else angulos[1][estado[1]]
	var d2 := refletir(d, a2)
	if _acerta(M2, d2, RECEPTOR, RAIO_RECEPTOR):
		pts.append(RECEPTOR); return [pts, "receptor"]
	pts.append(_fim(M2, d2)); return [pts, "m2"]

func _acerta(o: Vector2, d: Vector2, alvo: Vector2, raio: float) -> bool:
	var rel := alvo - o; var proj := rel.dot(d)
	return proj > 0.0 and (rel - d * proj).length() <= raio

func _fim(o: Vector2, d: Vector2) -> Vector2:  # chão, teto ou paredes
	var t := 2000.0
	if d.y > 0.01: t = minf(t, (CHAO - o.y) / d.y)
	if d.y < -0.01: t = minf(t, (30.0 - o.y) / d.y)
	if d.x > 0.01: t = minf(t, (1200.0 - o.x) / d.x)
	if d.x < -0.01: t = minf(t, (80.0 - o.x) / d.x)
	return o + d * t

# ---------- montagem ----------
## Os dois espelhos são o MESMO modelo 3D (scripts/espelho_3d.gd). O 1º fica no chão; o 2º sobre a coluna de
## mármore (sprite: espelho_coluna.png sem o garfo de cima, que no 3D já vem no modelo).
const ALTURA_PIVO := 87.0                  # do pivô até o pé do modelo na tela (medido: espelho_3d.pe = (5,5; 86,7))
func _montar_espelhos() -> void:
	var col: Texture2D = load(C + "espelho_coluna.png")
	var topo_col: float = M2.y + ALTURA_PIVO                     # onde a laje do modelo apoia
	var at := AtlasTexture.new(); at.atlas = col; var corte: float = col.get_height() * 0.14
	at.region = Rect2(0, corte, col.get_width(), col.get_height() - corte)
	var base2 := Sprite2D.new(); base2.texture = at; var alt_col: float = CHAO - topo_col + 6.0
	base2.scale = Vector2.ONE * (alt_col / at.region.size.y); base2.position = Vector2(M2.x + 5.5, CHAO - alt_col / 2.0); base2.z_index = 1; add_child(base2)
	for i in 2:
		var e := Node2D.new(); e.set_script(load("res://scripts/espelho_3d.gd")); e.position = [M1, M2][i]; e.z_index = 3  # na frente do herói: a peça sabotada fica sempre à vista
		e.angulo = _ang[i]; add_child(e); _corpo.append(e); _vidro.append(e)

func _montar_porta() -> void:
	var alt := 330.0
	for i in 2:
		var p := C + ("porta_fechada.png" if i == 0 else "porta_aberta.png")
		if not ResourceLoader.exists(p): continue
		var s := Sprite2D.new(); s.texture = load(p); s.scale = Vector2.ONE * (alt / s.texture.get_height())
		s.position = Vector2(PORTA_X, CHAO + 4.0 - alt / 2.0); s.z_index = 1; add_child(s)
		if i == 0: _porta_f = s
		else: _porta_a = s; s.modulate.a = 0.0
	_disco = Sprite2D.new(); _disco.texture = load(C + "receptor.png"); _disco.scale = Vector2.ONE * (RAIO_RECEPTOR * 2.0 / _disco.texture.get_height())
	_disco.position = RECEPTOR; _disco.z_index = 3; add_child(_disco)
	_legenda = Label.new(); _legenda.position = Vector2(PORTA_X - 170, RECEPTOR.y - 84); _legenda.size = Vector2(340, 26)
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _legenda.add_theme_font_size_override("font_size", 16)
	_legenda.add_theme_color_override("font_color", Color(1, 0.85, 0.65)); _legenda.add_theme_color_override("font_outline_color", Color(0.08, 0.07, 0.07))
	_legenda.add_theme_constant_override("outline_size", 4); _legenda.text = "FECHADA: ACENDA O DISCO"; _legenda.z_index = 4; add_child(_legenda)

func _restaurar() -> void:
	estado = certo.duplicate(); _ang = [angulos[0][certo[0]], angulos[1][certo[1]]]
	for i in 2: _corpo[i].angulo = _ang[i]; _vidro[i].set_shader_parameter("aceso", 1.0)
	m2_aceso = true; resolvido = true; _abrir_porta(false)

# ---------- jogo ----------
func centro_espelho(i: int) -> Vector2: return [M1, M2][i]

func girar(i: int, pelo_jogador: bool = true) -> void:
	if resolvido or _carga >= 0.0: return
	estado[i] = (estado[i] + 1) % 6
	if pelo_jogador: giros += 1; _ocioso = 0.0
	Audio.tocar("ui_navegar", 0.0, 0.1)
	var alvo: float = angulos[i][estado[i]]
	if alvo - _ang[i] > 180.0: _ang[i] += 360.0
	elif _ang[i] - alvo > 180.0: _ang[i] -= 360.0
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v: float): _ang[i] = v, _ang[i], alvo, 0.38).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): _vidro[i].set_shader_parameter("varredura", v), 0.0, 1.0, 0.45)
	tw.chain().tween_callback(func(): _vidro[i].set_shader_parameter("varredura", -1.0))
	_avaliar()

func _avaliar() -> void:
	var r: String = trajeto()[1]
	var aceso_antes := m2_aceso
	m2_aceso = r in ["m2", "receptor"]
	_vidro[0].set_shader_parameter("aceso", 1.0 if m2_aceso else 0.0)
	_vidro[1].set_shader_parameter("aceso", 1.0 if r == "receptor" else (0.45 if m2_aceso else 0.0))
	if m2_aceso and not aceso_antes:  # progresso parcial, discreto
		Audio.tocar("ui_confirmar", -10.0, 0.0); Efeitos.faiscas(M2, Color(1, 0.9, 0.75), 8)
	if r == "receptor":
		_carga = 0.0; Audio.tocar("ui_confirmar", -4.0, 0.0)

func _process(delta: float) -> void:
	_t += delta; _flash = maxf(_flash - delta * 0.8, 0.0)
	for i in _corpo.size(): _corpo[i].angulo = _ang[i]
	if is_instance_valid(jogador):
		var x: float = jogador.global_position.x; _perto = -1
		if jogador.is_on_floor():
			if absf(x - M1.x) < ALCANCE: _perto = 0
			elif absf(x - M2.x) < ALCANCE: _perto = 1
		if _perto >= 0 and not resolvido and _carga < 0.0 and Input.is_action_just_pressed("interagir"): girar(_perto)
		if absf(x - 250.0) > 30.0 or giros > 0: _ocioso += delta
	_ilusao_processar(delta)
	if _carga >= 0.0 and not resolvido:
		_carga += delta
		_disco.modulate = Color(1, 1, 1).lerp(Color(1.6, 1.2, 1.45), _carga / CARGA)
		if _carga >= CARGA: _acender()
	if resolvido:
		_disco.modulate = Color(1, 1, 1).lerp(Color(1.5, 1.25, 1.4), 0.5 + 0.5 * sin(_t * 3.0))
		if not _saindo and is_instance_valid(jogador) and absf(jogador.global_position.x - PORTA_X) < 40.0 and jogador.is_on_floor(): _sair()
	elif _ocioso > OCIOSO and EstadoTeste.com_dicas():
		_ocioso = 0.0
		var chave := "sala_m2" if m2_aceso else "sala_m1"
		if not _dicas_dadas.has(chave):
			_dicas_dadas[chave] = true
			hud.dica("Agora gire o espelho da coluna até o reflexo tocar o disco sobre a porta." if m2_aceso else "Gire o primeiro espelho até a luz alcançar o espelho no alto da coluna.", 5.0)
	queue_redraw()

func _ilusao_processar(delta: float) -> void:
	_no_lugar = maxf(_no_lugar - delta, 0.0)
	if _sabotado_desde >= 0.0:
		if m2_aceso or resolvido: _sabotado_desde = -1.0; _desalinhado = minf(_desalinhado, 0.6)  # corrigiu
		else:
			_sabotado_desde += delta; _desalinhado = maxf(_desalinhado, 1.0)  # a marca fica no espelho até ele voltar
			if _sabotado_desde > DEMORA_CORRIGIR and EstadoTeste.com_dicas() and not _dicas_dadas.has("corrigir"):
				_dicas_dadas["corrigir"] = true
				hud.dica("Gire o primeiro espelho de volta até a luz chegar de novo ao espelho da coluna.", 5.0)
	_desalinhado = maxf(_desalinhado - delta, 0.0)
	_m2_desde = _m2_desde + delta if m2_aceso else 0.0
	if not _ilusao_feita and not resolvido and _carga < 0.0 and m2_aceso and _m2_desde > ESPERA_ILUSAO and not EstadoTeste.sala_espelhos:
		_ilusao_feita = true
		ilusao = CharacterBody2D.new(); ilusao.set_script(load("res://scripts/ilusao_espelho.gd"))
		ilusao.sala = self; ilusao.espelho = 0; ilusao.alvo_x = M1.x + 78.0; ilusao.position = SAIDA_ILUSAO; add_child(ilusao)
		ilusao.golpeou.connect(_ilusao_golpeou); ilusao.desfeita.connect(_ilusao_desfeita)
	# o 1º espelho treme durante o aviso
	var treme: bool = is_instance_valid(ilusao) and ilusao.fase == "aviso"
	if _corpo.size() > 0: _corpo[0].position = M1 + (Vector2(sin(_t * 70.0) * 2.5, 0) if treme else Vector2.ZERO)
	if (resolvido or _carga >= 0.0) and is_instance_valid(ilusao) and ilusao.fase in ["surgindo", "indo", "aviso"]:
		ilusao._sumir(0.0)  # resolveu antes: ela some e a porta fica aberta

func _ilusao_golpeou() -> void:
	if resolvido or _carga >= 0.0: return
	ilusao_golpes += 1
	girar(0, false)            # só o 1º espelho, uma posição; o 2º mantém o ângulo
	_desalinhado = 1.0; _sabotado_desde = 0.0   # a marca fica na própria peça; dica só se demorar
	Efeitos.tremer(5.0, 0.25); Efeitos.faiscas(M1, Color(1, 0.4, 0.55), 16)
	Audio.tocar("vidro_partir", -14.0, 0.1)
	var tw := create_tween(); tw.tween_property(_corpo[0], "modulate", Color(1.6, 0.6, 0.7), 0.08); tw.tween_property(_corpo[0], "modulate", Color.WHITE, 0.5)

func _ilusao_desfeita() -> void:
	ilusao_desfeitas += 1
	_no_lugar = 2.5   # confirmação na própria peça

func _acender() -> void:
	resolvido = true; _carga = -1.0; _flash = 1.0
	_disco.texture = load(C + "receptor_aceso.png")
	Audio.tocar("checkpoint", 0.0); Efeitos.faiscas(RECEPTOR, Color(1, 0.75, 0.85), 30)
	EstadoTeste.sala_espelhos = true; EstadoTeste.salvar()
	_abrir_porta(true)
	hud.dica("A luz abriu a porta!", 3.5)
	_objetivo_saida(7.0)
	porta_aberta.emit()

func _abrir_porta(animar: bool) -> void:
	_disco.texture = load(C + "receptor_aceso.png")
	_legenda.text = "SANTUÁRIO DE AFRODITE  →"; _legenda.modulate = Color(0.75, 1, 0.85)
	if _porta_a == null:
		if _porta_f: _porta_f.modulate = Color(1.3, 1.1, 1.2)
		return
	if animar:
		Audio.tocar("portal_abre", -4.0, 0.0)
		var tw := create_tween().set_parallel()
		tw.tween_property(_porta_a, "modulate:a", 1.0, 0.9).set_delay(0.3); tw.tween_property(_porta_f, "modulate:a", 0.0, 0.9).set_delay(0.3)
	else:
		_porta_a.modulate.a = 1.0; _porta_f.modulate.a = 0.0

func _objetivo_saida(dur: float) -> void:
	hud.mostrar_objetivo("A porta leva ao Santuário de Afrodite. Os espelhos dela viram aquela noite: lá pode estar o caminho até Zeus.", dur)

func _sair() -> void:
	_saindo = true; hud.bloquear_pausa = true
	jogador.process_mode = Node.PROCESS_MODE_DISABLED
	Audio.tocar("portal_abre", 0.0)
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(1, 0.86, 0.93, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var v: Node2D = jogador.get_node("Visual")
	var tw := create_tween().set_parallel()
	tw.tween_property(jogador, "global_position:x", PORTA_X, 0.4)
	tw.tween_property(v, "modulate", Color(2.0, 1.6, 1.9, 0.0), 0.7).set_delay(0.2)
	tw.tween_property(f, "color:a", 1.0, 0.6).set_delay(0.45)
	tw.chain().tween_property(f, "color", Color(1, 0.8, 0.55, 1.0), 0.35)
	tw.chain().tween_callback(_ir_santuario)

func _ir_santuario() -> void:
	EstadoTeste.cena_atual = SANTUARIO; EstadoTeste.salvar()
	EstadoTeste.entrada_pendente = "santuario"; get_tree().change_scene_to_file(SANTUARIO)

# ---------- desenho: feixe, destaques e tecla ----------
func _draw() -> void:
	var tr: Array = trajeto(true); var pts: Array = tr[0]; var ate: String = tr[1]
	var pulso := 0.5 + 0.5 * sin(_t * 3.0)
	var sol := Color(1, 0.95, 0.72)
	for k in range(pts.size() - 1):
		var a: Vector2 = pts[k]; var b: Vector2 = pts[k + 1]
		var cor: Color = sol if k == 0 else (Color(1, 0.7, 0.85) if (k == 2 and ate == "receptor") else Color(1, 0.9, 0.75))
		var largo: float = 22.0 if k == 0 else 14.0 + 24.0 * _flash
		draw_line(a, b, Color(cor, 0.14 + 0.06 * pulso), largo, true)
		draw_line(a, b, Color(cor, 0.85), 4.0, true)
		if not resolvido and k > 0:  # setas correndo: para onde a luz vai
			var d: Vector2 = (b - a).normalized(); var comp: float = (b - a).length(); var passo := 46.0
			for i in int(comp / passo):
				var dd: float = i * passo + fmod(_t * 120.0, passo)
				if dd < 30.0 or dd > comp - 18.0: continue
				var p: Vector2 = a + d * dd; var o := d.orthogonal() * 6.0
				draw_polyline(PackedVector2Array([p - d * 7.0 + o, p, p - d * 7.0 - o]), Color(1, 1, 1, 0.7 * sin(PI * dd / comp)), 2.5, true)
	var fim: Vector2 = pts[-1]
	if ate == "" or ate == "m2":
		if not (ate == "m2" and fim == M2):
			draw_circle(fim, 9.0 + 3.0 * pulso, Color(1, 0.92, 0.75, 0.5))
			for k in 4: draw_line(fim, fim + Vector2.RIGHT.rotated(k * PI / 2.0 + _t) * (10.0 + 4.0 * pulso), Color(1, 1, 1, 0.7), 2.0, true)
	if m2_aceso:  # o 2º espelho recebeu a luz: halo discreto
		draw_circle(M2, RAIO_M + 10.0 + 3.0 * pulso, Color(1, 0.92, 0.75, 0.16))
	# alvo
	if not resolvido and _carga < 0.0:
		draw_arc(RECEPTOR, RAIO_RECEPTOR + 8.0 + 4.0 * pulso, 0, TAU, 40, Color(1, 0.85, 0.5, 0.5), 3.0, true)
		var w: float = fmod(_t * 0.8, 1.0)
		draw_arc(RECEPTOR, RAIO_RECEPTOR + 20.0 + 10.0 * w, 0, TAU, 40, Color(1, 0.9, 0.6, 0.45 * (1.0 - w)), 2.0, true)
	if _carga >= 0.0 and not resolvido:
		draw_arc(RECEPTOR, RAIO_RECEPTOR + 9.0, -PI / 2.0, -PI / 2.0 + TAU * clampf(_carga / CARGA, 0.0, 1.0), 40, Color(1, 0.85, 0.95, 0.95), 5.0, true)
	if resolvido:
		draw_circle(RECEPTOR, RAIO_RECEPTOR + 14.0 + 4.0 * pulso, Color(1, 0.7, 0.85, 0.22))
		if _flash > 0.0: draw_arc(RECEPTOR, RAIO_RECEPTOR + 10.0 + 90.0 * (1.0 - _flash), 0, TAU, 48, Color(1, 0.85, 0.95, _flash), 5.0, true)
	if _desalinhado > 0.0:  # o espelho que a ilusão girou
		var a: float = clampf(_desalinhado, 0.0, 1.0)
		draw_arc(M1, RAIO_M + 14.0, 0, TAU, 40, Color(1, 0.3, 0.4, 0.8 * a), 4.0, true)
		var tx := "DESALINHADO"; var w: float = _fonte.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string_outline(_fonte, M1 + Vector2(-w / 2.0, -RAIO_M - 104.0), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.1, 0.02, 0.03, a))
		draw_string(_fonte, M1 + Vector2(-w / 2.0, -RAIO_M - 104.0), tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 0.45, 0.5, a))
	if _no_lugar > 0.0:
		var a2: float = clampf(_no_lugar, 0.0, 1.0)
		draw_arc(M1, RAIO_M + 14.0, 0, TAU, 40, Color(0.6, 1, 0.75, 0.8 * a2), 4.0, true)
		var t2 := "NO LUGAR"; var w2: float = _fonte.get_string_size(t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
		draw_string_outline(_fonte, M1 + Vector2(-w2 / 2.0, -RAIO_M - 104.0), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, 6, Color(0.02, 0.08, 0.04, a2))
		draw_string(_fonte, M1 + Vector2(-w2 / 2.0, -RAIO_M - 104.0), t2, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.7, 1, 0.8, a2))
	# espelho ao alcance: contorno de luz e a tecla junto dele
	if _perto >= 0 and not resolvido and _carga < 0.0:
		var c: Vector2 = [M1, M2][_perto]
		draw_arc(c, RAIO_M + 16.0 + 3.0 * pulso, 0, TAU, 40, Color(1, 0.92, 0.6, 0.8), 3.0, true)
		if _perto == 1:  # da base da coluna, uma linha leve liga o herói ao espelho lá em cima
			var y0: float = jogador.global_position.y - 120.0
			for k in 8:
				var f0 := float(k) / 8.0
				draw_line(Vector2(c.x, lerpf(y0, c.y + 50.0, f0)), Vector2(c.x, lerpf(y0, c.y + 50.0, f0 + 0.06)), Color(1, 0.92, 0.6, 0.5), 2.0)
		_tecla(c + Vector2(0, -RAIO_M - 40.0 - 2.0 * pulso), "Girar este espelho")

func _tecla(pos: Vector2, txt: String) -> void:
	var tam := 18; var kt := Controles.tecla("interagir")
	var kw: float = maxf(30.0, _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 14.0)
	var w: float = _fonte.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var x0: float = pos.x - (kw + 8.0 + w) / 2.0
	var r := Rect2(x0, pos.y - 22, kw, 30)
	draw_rect(r.grow(2), Color(0.05, 0.03, 0.02, 0.85)); draw_rect(r, Color(1, 0.9, 0.6)); draw_rect(r, Color(0.4, 0.25, 0.1), false, 2.0)
	draw_string(_fonte, Vector2(x0 + (kw - _fonte.get_string_size(kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x) / 2.0, pos.y), kt, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.2, 0.1, 0.05))
	draw_string_outline(_fonte, Vector2(x0 + kw + 8, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.05, 0.03, 0.02))
	draw_string(_fonte, Vector2(x0 + kw + 8, pos.y), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.92, 0.65))
