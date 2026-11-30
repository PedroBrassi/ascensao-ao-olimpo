extends Node2D
## Arena de chefe reutilizável: monta cenário, chão, jogador, chefe e HUD.
## Na vitória, o protagonista absorve a essência (EstadoTeste.fase_essencia = indice_essencia).
@export var fundos: Array[Texture2D] = []
@export var piso: Texture2D
## Faixa horizontal coberta pelo piso (x inicial, x final) e quanto a pisada fica abaixo do topo detectado da arte
## (px da textura: em arte vista um pouco de cima, o pé fica no meio do tampo, não na quina de trás).
@export var piso_faixa: Vector2 = Vector2(190.0, 1120.0)
@export var piso_afundar: float = 0.0
@export var primeiro_plano: Texture2D
@export var chefe_config: Dictionary = {}
@export var proxima_cena: String = "res://cenas/menu_inicial.tscn"
@export var titulo: String = "Santuário de Afrodite"
## Paralaxe leve guiada pela posição do jogador (câmera fixa): um fator por fundo e outro para o primeiro plano.
## Vazio = sem paralaxe (cenário de Afrodite). Ex.: [0.0, 0.015, 0.03] e paralaxe_frente = 0.06.
@export var paralaxe: Array[float] = []
@export var paralaxe_frente: float = 0.0
@export var cor_fundo: Color = Color(0.05, 0.05, 0.07)
## Modo área de exploração: se houver inimigos comuns, não há chefe. Cada item é um Dictionary com as
## propriedades de chefe.gd + "x" (posição inicial). Derrotados todos, abre um portal à direita → proxima_cena.
@export var inimigos_config: Array = []
@export var cor_portal: Color = Color(1, 0.85, 0.5)
## Fase (tentativas são por fase) e cena onde a fase recomeça quando as tentativas acabam.
@export var fase_id: String = "afrodite"
@export var inicio_fase: String = ""
@export var objetivo: String = ""
## Música da cena (res://assets/audio/musica/<nome>.ogg). Vazio = música da fase (fase_id).
@export var musica: String = ""
## Retângulos do fundo (em pixels de tela) cujo contraste é reduzido localmente (ex.: estátua de Ares).
@export var atenuar: Array[Rect2] = []
@export var atenuar_forca: float = 1.0
## Chão e paredes (padrão: piso desenhado em y 574, arena entre 200 e 1110). Áreas com chão pintado no fundo
## (Estige) usam o chão da própria pintura: y_chao mais baixo, sem `piso`, e limites próprios.
@export var y_chao: float = 574.0
## Áreas com saída própria (Estige: porta do templo no fim da rota): vencer os inimigos não abre o portal da direita.
@export var portal_ao_vencer: bool = true
## Portal temático (cenas/portal_tematico.tscn) com o símbolo do deus do destino. Vazio = transição antiga.
## Fica fora de cena durante a luta; quando o deus morre, o portão cai do céu e crava no chão (fechado).
## Na vitória: selo → salvar (com a retomada apontando para o destino) → "Continuar" fecha o painel e ABRE o portal;
## o herói volta a andar e entra nele para seguir.
@export var portal_destino: String = ""  # "", "afrodite", "ares", "hades", "poseidon", "zeus"
@export var portal_x: float = 1035.0
## Saída por um portão físico em 3D (portao_ares_3d.gd) no lugar do portal de luz: x do centro do vão (0 = sem portão).
## Vencer abre a grade; a saída só libera quando a grade sobe acima da altura do herói.
@export var portao_3d_x: float = 0.0
## Estige: primeiro desafio do Escudo (corrente_estige.gd) antes dos inimigos, até a corrente partir (salvo).
@export var desafio_corrente: bool = false
var corrente: Node2D = null
## Estige: as almas põem o Escudo em prática — a 1ª entra sozinha (aviso longo e abertura larga), as outras só depois
## que ela cai, uma de cada vez, para os avisos não se sobreporem (chefe._vez_do_comum também evita golpes juntos).
@export var almas_em_etapas: bool = false
var almas_visiveis: bool = false   # o contador só aparece quando elas surgem
var primeira_alma: Node = null
var _abertura_dita := false
var chegada: Node2D = null
## Ruínas Alagadas: a onda que ensina o Passo das Sombras (onda_praia.gd) antes dos afogados, até ser atravessada (salvo).
@export var desafio_onda: bool = false
var onda: Node2D = null   # trono de Hades pela porta do templo: registros da família e falas antes da luta
## Script do portão (portao_ares_3d.gd = modelo inteiro em 3D; portao_s41.gd = grade 3D projetada na pintura s41).
@export var portao_script: String = "res://scripts/portao_ares_3d.gd"
var portao3d: Node2D = null
var _portal_t: Node2D = null
@export var objetivo_ao_vencer: String = "O caminho está livre: siga pelo portal à direita."
@export var chao_x: Vector2 = Vector2(206.0, 1103.0)
@export var paredes: Vector2 = Vector2(200.0, 1110.0)
## Integração dos personagens com a pintura (essencia.gdshader): luz ambiente (alfa = força) e cor da luz de recorte
## do chefe. Alfa 0 = como antes. Abismo de Atlântida: azul-esverdeado da cúpula.
@export var luz_personagens: Color = Color(1, 1, 1, 0)
@export var realce_chefe: Color = Color(1, 1, 1, 0)

var jogador: CharacterBody2D
var chefe: CharacterBody2D
var hud: CanvasLayer
var resultado: String = ""
var _brilho: float = 0.0
var _camadas: Array = []  # [Sprite2D, fator]
var _restantes: int = 0
var _pendentes: Array = []
var _reserva: Array = []   # inimigos que só entram quando os outros caem (um de cada vez)
var _fogo: StaticBody2D
var _portal_aberto: bool = false
var _tempo: float = 0.0
var _cen: Node2D          # nó dos fundos (a narrativa põe a rosácea escura/partida aqui)
var _mapa_visto: bool = false
var _vigia_t: float = 0.0          # tempo sem acertar o vigia (dica da tecla se demorar)
var _dica_vigia: bool = false
var _narr: Node2D         # narrativa do Santuário de Afrodite (scripts/narrativa_afrodite.gd)
const PORTAL_X := 1060.0
const TELA := Vector2(1280, 720)

func _enter_tree() -> void:
	for a in [["mover_esquerda", [KEY_A, KEY_LEFT]], ["mover_direita", [KEY_D, KEY_RIGHT]], ["pular", [KEY_SPACE, KEY_W, KEY_UP]], ["atacar", [KEY_J]], ["interagir", [KEY_E]]]:
		if InputMap.has_action(a[0]): continue
		InputMap.add_action(a[0])
		for k in a[1]:
			var e := InputEventKey.new(); e.physical_keycode = k; InputMap.action_add_event(a[0], e)

func _ready() -> void:
	var cam := Camera2D.new(); cam.position = TELA / 2; add_child(cam); cam.make_current()
	var cen := Node2D.new(); cen.z_index = -10; add_child(cen); _cen = cen
	var bg := ColorRect.new(); bg.color = cor_fundo; bg.size = TELA; bg.z_index = -1; cen.add_child(bg)
	for i in fundos.size():
		var fator: float = paralaxe[i] if i < paralaxe.size() else 0.0
		cen.add_child(_camada(fundos[i], fator))
	for r in atenuar:  # máscara suave que escurece e dessatura um trecho do fundo
		var cr := ColorRect.new(); cr.position = r.position; cr.size = r.size; cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/atenuar.gdshader"); cr.material = m; cen.add_child(cr)
		m.set_shader_parameter("escurecer", 0.38 * atenuar_forca); m.set_shader_parameter("dessaturar", 0.55 * atenuar_forca); m.set_shader_parameter("contraste", 1.0 - 0.45 * atenuar_forca)
	var chao := StaticBody2D.new(); chao.position = Vector2(190, y_chao); chao.collision_mask = 6; add_child(chao)
	if piso:
		var v := Sprite2D.new(); v.texture = piso; v.centered = false; v.position = Vector2(piso_faixa.x - 190.0, -4)
		var esc: float = (piso_faixa.y - piso_faixa.x) / piso.get_width()  # o piso cobre a faixa da arena (padrão 190–1120)
		v.scale = Vector2(esc, esc); chao.add_child(v)
		v.position.y = 3.0 - (_topo_piso(piso) + piso_afundar) * esc  # a superfície visível do piso fica na altura da colisão
	var col := CollisionShape2D.new(); var rs := RectangleShape2D.new(); rs.size = Vector2(chao_x.y - chao_x.x, 52); col.shape = rs; col.position = Vector2((chao_x.x + chao_x.y) / 2.0 - 190.0, 26); chao.add_child(col)
	for x in [paredes.x, paredes.y]:  # paredes invisíveis nas bordas da arena
		var p := StaticBody2D.new(); p.position = Vector2(x, 300); var c := CollisionShape2D.new(); var r := RectangleShape2D.new(); r.size = Vector2(20, 700); c.shape = r; p.add_child(c); add_child(p)
	jogador = load("res://cenas/jogador_referencia.tscn").instantiate()
	jogador.position = Vector2(330, y_chao - 54); add_child(jogador)
	jogador.collision_mask |= 4  # na arena o chefe bloqueia a passagem (exceto Ares: dá para passar por trás do escudo)
	if inimigos_config.is_empty():
		chefe = _criar_inimigo(chefe_config, 960.0)
		chefe.desintegracao = fase_id  # o deus se desfaz no próprio elemento ao morrer
		if EstadoTeste.dificil(): chefe.aplicar_dificil()
		if chefe.escudo_frontal: jogador.collision_mask &= ~4
		_luz_personagens.call_deferred()
	else:
		# Encontro de ensino da Bênção (Ares): um "vigia" parado atrás de uma muralha de fogo; os inimigos marcados
		# "depois" só chegam quando ele cai. Sem a bênção (save sem Afrodite), tudo vira encontro normal.
		var ensino: bool = EstadoTeste.tem_bencao() and inimigos_config.any(func(c): return c.get("vigia", false))
		var desafio: bool = desafio_corrente and not EstadoTeste.corrente_estige and EstadoTeste.poder_atual() == "ares"
		var desafio_c: bool = desafio   # só a corrente do Estige
		var desafio_o: bool = desafio_onda and not EstadoTeste.onda_praia and EstadoTeste.poder_atual() == "hades"
		desafio = desafio or desafio_o   # qualquer desafio segura os inimigos
		for cfg in inimigos_config:
			if (ensino and cfg.get("depois", false)) or desafio or almas_em_etapas:
				_pendentes.append(cfg); continue
			var c2: Dictionary = cfg.duplicate()
			if c2.get("vigia", false) and not ensino: c2["velocidade"] = 85.0; c2["alcance_corpo"] = 175.0
			var e := _criar_inimigo(c2, float(cfg.get("x", 900.0)))
			e.morreu.connect(_inimigo_caiu)
			_ligar_dicas(e)
			if chefe == null: chefe = e  # referência para nome, cor e HUD
			if ensino and cfg.get("vigia", false):
				_fogo = StaticBody2D.new(); _fogo.set_script(load("res://scripts/fogo_barreira.gd")); _fogo.position = Vector2(float(cfg.get("fogo_x", 640.0)), y_chao)
				for k in ["elev", "z_perto", "z_longe", "giro"]: if cfg.has("fogo_" + k): _fogo.set(k, float(cfg["fogo_" + k]))
				if cfg.has("fogo_linguas"): _fogo.n_linguas = int(cfg["fogo_linguas"])
				add_child(_fogo); _fogo.alvo = e
				jogador.collision_mask |= 8
				e.morreu.connect(_vigia_caiu, CONNECT_DEFERRED)
		_restantes = inimigos_config.size()
		if desafio_c:   # a corrente do rio primeiro; as almas só depois que ela partir
			corrente = Node2D.new(); corrente.set_script(load("res://scripts/corrente_estige.gd")); corrente.name = "Corrente"; add_child(corrente)
			corrente.partida.connect(_corrente_partida)
		elif almas_em_etapas and not desafio_o:   # corrente já partida / onda já atravessada (retomada, morte): depois do nome do lugar
			get_tree().create_timer(2.4).timeout.connect(_entrar_almas)
		if desafio_o:   # a onda primeiro; os afogados só depois da travessia
			onda = Node2D.new(); onda.set_script(load("res://scripts/onda_praia.gd")); onda.name = "Onda"; add_child(onda)
			onda.atravessou.connect(_onda_atravessada)
		elif desafio_onda:   # já atravessada: ficam os blocos na areia
			onda = Node2D.new(); onda.set_script(load("res://scripts/onda_praia.gd")); onda.name = "Onda"; onda.passou = true; add_child(onda)
		if desafio_onda: _pecas_praia()
		if desafio_corrente and not desafio_c:   # o cais guarda a coluna e o poste de amarração com o toco da corrente
			corrente = Node2D.new(); corrente.set_script(load("res://scripts/corrente_estige.gd")); corrente.name = "Corrente"; corrente.quebrada = true; add_child(corrente)
	if portao_3d_x > 0.0:
		portao3d = Node2D.new(); portao3d.set_script(load(portao_script)); portao3d.position = Vector2(portao_3d_x, y_chao)
		portao3d.z_index = -2; add_child(portao3d)
	if primeiro_plano:
		var pp := _camada(primeiro_plano, paralaxe_frente); pp.z_index = 10; add_child(pp)
	if portal_destino != "":  # portal do destino (atrás do herói): fora de cena na luta, cai do céu quando o deus morre
		_portal_t = Node2D.new(); _portal_t.set_script(load("res://scripts/portal_tematico.gd")); _portal_t.destino = portal_destino; _portal_t.escondido = true
		_portal_t.position = Vector2(portal_x, y_chao); add_child(_portal_t); move_child(_portal_t, jogador.get_index())
		_portal_t.entrou.connect(_entrar_portal)
	EstadoTeste.entrar_cena(scene_file_path, fase_id)
	Audio.musica(musica if musica != "" else fase_id)
	_ambiente()
	_montar_hud()
	_lembrar_poder.call_deferred()
	if fase_id == "afrodite" and inimigos_config.is_empty():  # conversa, contenção, preço e mapa (Área 02 do PDF)
		_narr = Node2D.new(); _narr.set_script(load("res://scripts/narrativa_afrodite.gd")); _narr.name = "Narrativa"; add_child(_narr)
	if fase_id == "hades" and inimigos_config.is_empty():  # rendição, exame dos registros, golpe final, preço, o salão (Áreas 05–06)
		_narr = Node2D.new(); _narr.set_script(load("res://scripts/narrativa_hades.gd")); _narr.name = "Narrativa"; add_child(_narr)
	if fase_id == "ares" and inimigos_config.is_empty():  # rendição, golpe final, absorção, a fortaleza cede (Área 03 do PDF)
		_narr = Node2D.new(); _narr.set_script(load("res://scripts/narrativa_ares.gd")); _narr.name = "Narrativa"; add_child(_narr)
	if fase_id == "zeus" and inimigos_config.is_empty() and scene_file_path.ends_with("chefe_zeus.tscn"):  # rendição, revelação, golpe final, silêncio perdido, o salão cede (Área 10)
		_narr = Node2D.new(); _narr.set_script(load("res://scripts/narrativa_zeus.gd")); _narr.name = "Narrativa"; add_child(_narr)
	if fase_id == "poseidon" and inimigos_config.is_empty() and scene_file_path.ends_with("chefe_poseidon.tscn"):  # rendição, golpe final, fôlego, a cúpula cede (Área 08)
		_narr = Node2D.new(); _narr.set_script(load("res://scripts/narrativa_poseidon.gd")); _narr.name = "Narrativa"; add_child(_narr)
	if EstadoTeste.entrada_pendente != "":
		var ep: String = EstadoTeste.entrada_pendente
		EstadoTeste.entrada_pendente = ""
		const PELO_PORTAL := {  # chegou por um portal temático: a entrada fala do portão que ficou para trás
			"hades": [Color(0.16, 0.36, 0.3, 1.0), "As correntes se fecharam atrás de você"],
			"estige": [Color(0.16, 0.36, 0.3, 1.0), "A escada dos arquivos terminou na água escura"],
			"trono": [Color(0.3, 0.42, 0.6, 1.0), "A porta do templo levou ao salão onde a Cidade dos Condenados presta contas"],
			"subterraneo": [Color(0.05, 0.28, 0.45, 1.0), "O caminho sob o trono terminou na costa alagada"],
			"poseidon": [Color(0.05, 0.28, 0.45, 1.0), "A cortina d'água se fechou atrás de você"],
			"zeus": [Color(1.0, 0.95, 0.82, 1.0), "O portão do Olimpo se fechou atrás de você"],
			"fundacoes": [Color(1.0, 0.95, 0.82, 1.0), "As fundações ficaram para trás: as pontes levam ao Olimpo"]}
		if ep == "trono" and scene_file_path.ends_with("chefe_hades.tscn"):
			chegada = Node2D.new(); chegada.set_script(load("res://scripts/chegada_hades.gd")); chegada.name = "Chegada"; add_child(chegada)
		if PELO_PORTAL.has(ep): hud.entrada(PELO_PORTAL[ep][0], titulo, PELO_PORTAL[ep][1])
		elif fase_id == "poseidon": hud.entrada(Color(0.05, 0.28, 0.45, 1.0), titulo, "Sob a cúpula, Poseidon aguarda")
		elif fase_id == "zeus": hud.entrada(Color(1.0, 0.95, 0.82, 1.0), titulo, "Diante do trono, o rei dos deuses")
		elif fase_id == "ares": hud.entrada(Color(1.0, 0.55, 0.28, 1.0), titulo, "A fortaleza de Ares guarda a estrada para o Olimpo" if not inimigos_config.is_empty() else "O portão de Ares se fechou atrás de você")
		else: hud.entrada(Color(1, 0.8, 0.55, 1.0), titulo, "Afrodite guarda os espelhos que viram aquela noite" if fase_id == "afrodite" else "")
		if chefe and inimigos_config.is_empty(): chefe.tempo = 2.2  # o chefe espera o nome do lugar aparecer antes do primeiro golpe
	if inimigos_config.is_empty():
		chefe.vida_alterada.connect(func(a, m): hud.set_vida_chefe(a, m))
		chefe.morreu.connect(_vitoria)
		_ligar_dicas(chefe)
		chefe.bloqueou.connect(func(): hud.dica("O escudo bloqueia pela frente! Espere a estocada e ataque na abertura.", 3.5, "escudo_ares"))
		chefe.furia.connect(func(): hud.dica("%s furioso: agora são dois raios." % chefe.nome_exibicao, 3.5); Efeitos.tremer(12.0, 0.5); Audio.tocar("raio_queda", -2.0))
	jogador.vida_alterada.connect(func(a, m): hud.set_vida(a, m))
	jogador.morreu.connect(_derrota)
	if _narr: _narr.iniciar(self)
	if corrente: corrente.iniciar(self)
	if onda: onda.iniciar(self)
	if chegada: chegada.iniciar(self)

## Primeira linha em que a maior parte do piso já é opaca (margem transparente/borda de cima da arte).
func _topo_piso(tex: Texture2D) -> float:
	var img := tex.get_image()
	if img == null: return 0.0
	if img.is_compressed(): img.decompress()
	var passo: int = maxi(img.get_width() / 64, 1)
	for y in img.get_height():
		var n := 0; var total := 0
		for x in range(0, img.get_width(), passo):
			total += 1
			if img.get_pixel(x, y).a > 0.5: n += 1
		if n > total / 2: return float(y)
	return 0.0

## Assinatura da fase (ambiente_fase.gd): brasas, névoa, espuma, nuvens. Na arena de Zeus sem trovões ambientes
## (lá o raio é de verdade e o som dele não pode competir).
func _ambiente() -> void:
	if OS.get_environment("SEM_AMBIENTE") != "": return  # comparação de desempenho
	var a := Node2D.new(); a.set_script(load("res://scripts/ambiente_fase.gd")); a.modo = fase_id
	if fase_id == "zeus" and scene_file_path.ends_with("chefe_zeus.tscn"):  # trono: tempestade, feixe no trono, fúria, calmaria
		var az := Node2D.new(); az.set_script(load("res://scripts/ambiente_trono_zeus.gd")); add_child(az)
	if fase_id == "poseidon" and scene_file_path.ends_with("area07_poseidon.tscn"):  # mar agitado, arrebentação, chuva
		var ar := Node2D.new(); ar.set_script(load("res://scripts/ambiente_ruinas_poseidon.gd")); add_child(ar)
	if fase_id == "poseidon" and scene_file_path.ends_with("chefe_poseidon.tscn"):  # dentro da cúpula: raios, cáustica, bolhas
		var ac := Node2D.new(); ac.set_script(load("res://scripts/ambiente_cupula_poseidon.gd")); add_child(ac)
	if fase_id == "ares" and scene_file_path.ends_with("chefe_ares.tscn"): a.forja = Rect2(990, 400, 160, 70)
	if fase_id == "poseidon": a.bordas = [[320.0, y_chao - 8.0], [470.0, y_chao - 4.0], [640.0, y_chao - 2.0], [810.0, y_chao - 4.0], [960.0, y_chao - 8.0]]  # borda da piscina
	if fase_id == "zeus" and chefe_config.size() > 0: a.trovoes = false
	add_child(a)
	if scene_file_path.ends_with("chefe_hades.tscn"):  # câmara do trono: colunas, luz localizada, chamas frias
		var th := Node2D.new(); th.set_script(load("res://scripts/ambiente_trono_hades.gd")); th.name = "AmbienteTrono"; add_child(th)
	if scene_file_path.ends_with("area05_hades.tscn"):  # rio, barqueiro, almas distantes, luz na alavanca e na saída
		var es := Node2D.new(); es.set_script(load("res://scripts/ambiente_estige.gd")); add_child(es)
	if fase_id == "ares" and scene_file_path.ends_with("area03_ares.tscn"):  # braseiros animados e estandartes
		var ae := Node2D.new(); ae.set_script(load("res://scripts/ambiente_entrada_ares.gd")); add_child(ae)
	if fase_id == "ares" and scene_file_path.ends_with("chefe_ares.tscn"):  # estandartes, forja e luz quente
		var aa := Node2D.new(); aa.set_script(load("res://scripts/ambiente_arena_ares.gd")); add_child(aa)
	if fase_id == "afrodite" and inimigos_config.is_empty():  # Santuário: braseiros, rosácea, fachos de fim de tarde
		var s := Node2D.new(); s.set_script(load("res://scripts/ambiente_santuario.gd")); add_child(s)

func _criar_inimigo(cfg: Dictionary, x: float) -> CharacterBody2D:
	var e := CharacterBody2D.new(); e.set_script(load("res://scripts/chefe.gd"))
	for k in cfg:
		if k != "x": e.set(k, cfg[k])
	# sempre dentro do chão e das paredes (um reforço configurado em x 1000 + 120 nascia fora da arena e caía)
	e.position = Vector2(clampf(x, maxf(chao_x.x, paredes.x) + 50.0, minf(chao_x.y, paredes.y) - 60.0), y_chao - 54); add_child(e)
	return e

## Dicas escritas só na primeira ocorrência (as mesmas chaves do tutorial do Jardim: quem já viu lá não vê de novo).
func _ligar_dicas(e: Node) -> void:
	if e.get("estilo") == "hades" and not e._comum():   # Hades: as duas línguas do Estige, cada uma com sua resposta
		e.preparando.connect(func():
			if not hud: return
			var k := Controles.tecla("magia")
			if e.atual == "faixa": hud.dica("Correntes no chão: saia da faixa verde quando o anel fechar — ou erga o Escudo (%s)." % k, 3.5, "hades_correntes")
			else: hud.dica("Machado erguido: recue do arco azul — ou erga o Escudo (%s)." % k, 3.5, "hades_machado"))
		e.abriu_guarda.connect(func(): if hud: hud.dica("Guarda aberta: ataque agora!", 3.0, "abertura"))
		return
	if e.tipo_ataque == "estocada" and fase_id == "ares" and not scene_file_path.ends_with("chefe_ares.tscn"):
		# espartano que ensina a estocada (mesmo aviso de Ares, mais lento)
		e.preparando.connect(func(): if hud: hud.dica("Estocada! A faixa mostra até onde ela chega: recue para fora dela.", 3.5, "estocada"))
		e.abriu_guarda.connect(func(): if hud: hud.dica("Ele baixou a guarda depois da estocada: contra-ataque agora!", 3.5, "estocada_abertura"))
		return
	e.preparando.connect(func(): if hud: hud.dica("Marca no chão = onde o golpe cai. Saia dela.", 3.0, "aviso"))
	e.abriu_guarda.connect(func(): if hud: hud.dica("Guarda aberta: ataque agora!", 3.0, "abertura"))

func _vigia_caiu() -> void:
	if is_instance_valid(_fogo): _fogo.apagar()
	hud.mostrar_objetivo("O fogo baixou! Um espartano vem com estocada lenta: recue da faixa e ataque quando ele baixar a guarda.", 5.5)
	for cfg in _pendentes:  # reforços entram pela direita
		if cfg.get("reserva", false): _reserva.append(cfg); continue
		var e := _criar_inimigo(cfg, float(cfg.get("x", 900.0)) + 120.0)
		e.morreu.connect(_inimigo_caiu); _ligar_dicas(e)
	_pendentes.clear()

func _onda_atravessada() -> void:
	if almas_em_etapas:   # os afogados se erguem um de cada vez, o primeiro sozinho
		get_tree().create_timer(1.2).timeout.connect(_entrar_almas); return
	hud.mostrar_objetivo(objetivo, 7.0)
	hud.set_contador(_restantes, inimigos_config.size())
	for cfg in _pendentes:   # os afogados se erguem da água depois da travessia
		var e := _alma_surge(cfg, float(cfg.get("x", 900.0)))
		e.tempo = 1.4
	_pendentes.clear()

func _corrente_partida() -> void:
	if almas_em_etapas:
		get_tree().create_timer(1.6).timeout.connect(_entrar_almas); return   # respiro: a corrente cai, depois a névoa se mexe
	hud.mostrar_objetivo(objetivo, 7.0)
	for cfg in _pendentes:   # as almas saem da névoa
		if cfg.get("reserva", false): _reserva.append(cfg); continue
		var e := _criar_inimigo(cfg, float(cfg.get("x", 900.0)))
		e.morreu.connect(_inimigo_caiu); _ligar_dicas(e)
		if chefe == null: chefe = e
	_pendentes.clear()

## A 1ª alma, sozinha no meio do cais: aviso mais longo, abertura mais larga. Ensina bloquear (ou esquivar) e contra-atacar.
func _entrar_almas() -> void:
	if resultado != "" or _pendentes.is_empty(): return
	almas_visiveis = true; hud.set_contador(_restantes, inimigos_config.size())
	var cfg: Dictionary = _pendentes.pop_front().duplicate()
	cfg["preparacao"] = 1.15; cfg["recuperacao"] = 1.7; cfg["intervalo"] = 1.6
	var praia: bool = fase_id == "poseidon"
	var e := _alma_surge(cfg, 620.0 if praia else 700.0)   # praia: na passagem já seca, com espaço dos dois lados
	primeira_alma = e
	e.tempo = 2.2   # dá tempo de ler o objetivo antes do primeiro aviso
	if praia: hud.mostrar_objetivo("Um afogado se ergue da água. Quando ele erguer o gancho, recue para fora do alcance — ou atravesse-o com o Passo das Sombras (%s) e contra-ataque pelas costas." % Controles.tecla("magia"), 9.0)
	else: hud.mostrar_objetivo("Uma alma sai da névoa. Quando ela erguer a corrente, segure %s para bloquear com o Escudo ou recue para fora do alcance; ataque quando ela baixar a guarda." % Controles.tecla("magia"), 9.0)
	e.abriu_guarda.connect(func():
		if not _abertura_dita and hud: _abertura_dita = true; hud.dica("Guarda aberta: contra-ataque agora!", 2.5, "", false, true))
	e.morreu.connect(_proximas_almas, CONNECT_DEFERRED)

func _proximas_almas() -> void:
	var lados: Array = [1040.0, 300.0, 1000.0] if fase_id == "poseidon" else [1040.0, 900.0, 820.0]; var i := 0
	while not _pendentes.is_empty():
		await get_tree().create_timer(1.4 if i == 0 else 2.6).timeout   # uma de cada vez: cada aviso fica legível
		while fase_id == "poseidon" and is_inside_tree() and get_tree().get_nodes_in_group(&"inimigos").any(func(n): return not n.derrotado):
			await get_tree().create_timer(0.3).timeout   # praia: o próximo afogado só se ergue quando o anterior cai (lados alternados)
		if not is_inside_tree(): return
		if resultado != "" or not is_inside_tree(): return
		var cfg: Dictionary = _pendentes.pop_front()
		if i == 0 and fase_id == "poseidon": hud.mostrar_objetivo("Mais afogados se erguem, um de cada vez. Recue ou atravesse no aviso e ataque na abertura.", 6.0)
		elif i == 0: hud.mostrar_objetivo("Mais almas saem da névoa, uma de cada vez. Bloqueie ou recue no aviso e ataque na abertura.", 6.0)
		_alma_surge(cfg, lados[mini(i, lados.size() - 1)]).tempo = 1.4
		i += 1

## Alma que sobe da névoa do rio: aparece aos poucos e só ataca depois de inteira.
func _alma_surge(cfg: Dictionary, x: float) -> Node:
	var e := _criar_inimigo(cfg, x)
	e.morreu.connect(_inimigo_caiu); _ligar_dicas(e)
	if chefe == null: chefe = e
	e.modulate.a = 0.0; create_tween().tween_property(e, "modulate:a", 1.0, 0.9)
	Efeitos.faiscas(e.global_position + Vector2(0, -60), Color(0.7, 0.9, 1.0) if fase_id == "poseidon" else Color(0.5, 1, 0.65), 14); Audio.tocar("aviso_carga", -14.0, 0.1)
	return e

## A alavanca do Estige só destrava quando todas as almas desta área caíram (não antes de elas surgirem).
func almas_vencidas() -> bool:
	return _restantes <= 0

func _inimigo_caiu() -> void:
	_restantes -= 1
	hud.set_contador(_restantes, inimigos_config.size())
	if not _reserva.is_empty() and get_tree().get_nodes_in_group(&"inimigos").is_empty():
		var cfg: Dictionary = _reserva.pop_front()
		await get_tree().create_timer(1.0).timeout  # respiro antes do próximo
		if resultado != "": return
		var e := _criar_inimigo(cfg, float(cfg.get("x", 900.0)) + 120.0)
		e.morreu.connect(_inimigo_caiu); _ligar_dicas(e)
		return
	if _restantes <= 0 and resultado == "":
		if portal_ao_vencer and portao3d: portao3d.abrir(); _portal_aberto = true   # a grade sobe (sons no próprio portão)
		elif portal_ao_vencer: _portal_aberto = true; Audio.tocar("portal_abre")
		hud.mostrar_objetivo(objetivo_ao_vencer, 4.5)

## Sprite que cobre a tela; com paralaxe fica um pouco maior para não mostrar a borda ao deslocar.
func _camada(tex: Texture2D, fator: float) -> Sprite2D:
	var s := Sprite2D.new(); s.texture = tex; s.centered = true; s.position = TELA / 2
	var folga: float = 1.0 + absf(fator) * 1.4
	s.scale = Vector2(TELA.x / tex.get_width(), TELA.y / tex.get_height()) * folga
	if fator != 0.0: _camadas.append([s, fator])
	return s

func _montar_hud() -> void:
	hud = CanvasLayer.new(); hud.set_script(load("res://scripts/hud_jogo.gd")); hud.name = "HUD"; add_child(hud)
	hud.set_vida(jogador.vida_maxima, jogador.vida_maxima)
	hud.set_tentativas(EstadoTeste.tentativas)
	if inimigos_config.is_empty():
		hud.configurar_chefe(chefe.nome_exibicao, chefe.cor_ataque, chefe.vida_maxima)
		hud.mostrar_objetivo(objetivo if objetivo != "" else "Derrote %s." % chefe.nome_exibicao)
	else:
		if not almas_em_etapas and not (onda and not onda.passou): hud.set_contador(_restantes, inimigos_config.size())   # no Estige: só quando as almas surgem
		if is_instance_valid(_fogo):
			# ensino pela cena: o vigia parado atrás das chamas, a faixa clara atravessando o fogo até ele e a mira nele;
			# a tecla só aparece se o jogador demorar (ver _dica_vigia em _process)
			hud.mostrar_objetivo("O vigia atrás do fogo mantém a barreira. A Bênção de Afrodite atravessa as chamas.", 7.0)
		else:
			hud.mostrar_objetivo(objetivo if objetivo != "" else "Derrote os inimigos para abrir o caminho.")
	if not is_instance_valid(_fogo): hud.dica("%s · pausa (controles, objetivo e teclas)" % Controles.tecla("pausa"), 3.5, "esc_pausa")  # uma vez por sessão
	hud.pedido_menu.connect(func(): get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn"))
	hud.pedido_reiniciar_area.connect(_reiniciar_area)
	hud.botao_resultado.connect(_continuar)

## Saída por outro caminho (ex.: rota lateral do Estige): vale mesmo com inimigos vivos.
func sair_por_rota(descricao: String = "") -> void:
	if resultado != "": return
	resultado = "vitoria"
	EstadoTeste.salvar(); Audio.tocar("portal_abre")
	if descricao != "": print("SAIDA por ", descricao)
	get_tree().change_scene_to_file(proxima_cena)

func _vitoria() -> void:
	if resultado != "": return
	resultado = "vitoria"; hud.bloquear_pausa = true
	jogador.set_physics_process(false); jogador.velocity = Vector2.ZERO
	if jogador.has_node("Visual"): jogador.get_node("Visual").modulate = Color.WHITE  # não congela no pisca da invulnerabilidade
	if _narr:  # Afrodite: espelhos partem, a perda, a última fala e só então ela se desfaz; o portal cai depois do mapa
		await _narr.preco()
	else:
		if _portal_t: get_tree().create_timer(1.3).timeout.connect(_portal_t.cair)  # o portão do próximo deus cai do céu
		await get_tree().create_timer(2.9 if fase_id == "zeus" else 2.4).timeout  # o deus se desfaz no elemento (Zeus: antes a queda e a tempestade enfraquecendo)
	_brilho = 1.0
	EstadoTeste.fase_essencia = maxi(EstadoTeste.fase_essencia, chefe.indice_essencia)
	Audio.tocar("selo_absorver")
	await hud.animar_selo(chefe.indice_essencia, jogador.get_global_transform_with_canvas().origin + Vector2(0, -85))
	Efeitos.faiscas(jogador.global_position + Vector2(0, -85), chefe.cor_ataque, 30)
	if chefe.indice_essencia >= 5 and _narr == null: EstadoTeste.concluir_jornada()  # (sem a narrativa) Zeus: jornada concluída
	else: EstadoTeste.salvar()   # Zeus com narrativa: a jornada só termina na escolha do epílogo
	if _portal_t: EstadoTeste.cena_atual = proxima_cena; EstadoTeste.salvar()  # retomar pelo menu já vai ao destino
	await get_tree().create_timer(0.8).timeout
	Audio.tocar("vitoria")
	hud.mostrar_resultado("ESSÊNCIA DE %s ABSORVIDA" % chefe.nome_exibicao.to_upper(), _texto_poder_novo(), "Continuar")

## Texto do painel de vitória: o poder roubado deste deus entra no lugar do anterior (só até o fim da próxima fase).
func _texto_poder_novo() -> String:
	var novo: String = EstadoTeste.poder_atual()
	if novo == "zeus": return "Quinta marca: o Raio de Zeus, guardado para o fim.\nPerdeu: o próprio silêncio.\nO Salto da Maré se apagou."
	if novo == "": return "Uma nova marca percorre o corpo do mortal."
	var antigo: String = EstadoTeste.PODERES.get(EstadoTeste.fase_essencia - 1, "")
	var t := "Novo poder até o fim da próxima fase: %s (%s)." % [EstadoTeste.NOMES_PODER[novo], Controles.tecla("magia")]
	if fase_id == "afrodite": t += "\nPerdeu: o som da risada da sua mãe."
	if fase_id == "ares": t += "\nPerdeu: o medo que o fazia recuar."
	if fase_id == "hades": t += "\nPerdeu: o calor das próprias mãos."
	if fase_id == "poseidon": t += "\nPerdeu: o próprio fôlego."
	if antigo != "": t += "\n%s se apagou." % {"afrodite": "A Bênção de Afrodite", "ares": "O Escudo de Ares", "hades": "O Passo das Sombras", "poseidon": "O Salto da Maré"}[antigo]
	return t

## Lembrete do poder carregado ao entrar numa cena da fase (só no Fácil; uma vez por sessão).
func _lembrar_poder() -> void:
	if corrente and not corrente.quebrada: return   # Estige: a tecla só aparece se o jogador errar duas vezes
	if onda and not onda.passou: return   # praia: a tecla do Passo só aparece se o jogador errar duas vezes
	if chegada: return   # trono pela porta do templo: a conversa vem primeiro (o Escudo já foi praticado no Estige)
	if is_instance_valid(_fogo): return  # Portões: o vigia ensina pela posição; a tecla só aparece se o jogador demorar
	hud.lembrar_poder()

func _derrota() -> void:
	if resultado != "": return
	resultado = "derrota"; hud.bloquear_pausa = true
	for e in get_tree().get_nodes_in_group(&"inimigos"): e.set_physics_process(false)
	if is_instance_valid(chefe): chefe.set_physics_process(false)
	Audio.tocar("derrota")
	await get_tree().create_timer(1.8).timeout
	if EstadoTeste.gastar_tentativa():
		hud.set_tentativas(EstadoTeste.tentativas)
		hud.mostrar_resultado("TENTE NOVAMENTE", "Restam %d tentativas nesta fase. Observe o aviso antes de cada golpe e ataque na recuperação." % EstadoTeste.tentativas, "Recomeçar área")
	else:
		resultado = "fim_tentativas"
		hud.set_tentativas(0)
		hud.mostrar_resultado("AS TENTATIVAS ACABARAM", "A fase recomeça do início, com três tentativas e a vida completa.", "Recomeçar fase")

func _reiniciar_area() -> void:
	if EstadoTeste.gastar_tentativa(): get_tree().reload_current_scene()
	else: get_tree().change_scene_to_file(inicio_fase if inicio_fase != "" else scene_file_path)

## O herói entra no portal liberado: caminha até o centro, encolhe e some na luz do destino; a próxima área abre
## com o nome do lugar (entrada_pendente).
func _entrar_portal() -> void:
	if resultado == "saindo": return
	resultado = "saindo"; hud.bloquear_pausa = true
	jogador.set_physics_process(false); jogador.velocity = Vector2.ZERO
	var v: Node2D = jogador.get_node("Visual"); var alvo: float = _portal_t.global_position.x
	var cor: Color = _portal_t.CORES[portal_destino][0]
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(cor, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); f.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(f)
	var tw := create_tween().set_parallel()
	tw.tween_property(jogador, "global_position:x", alvo, 0.4).set_trans(Tween.TRANS_SINE)
	tw.tween_property(v, "modulate", Color(1.6, 1.3, 1.1, 0.0), 0.6).set_delay(0.25)
	tw.tween_property(f, "color:a", 1.0, 0.55).set_delay(0.45)
	tw.chain().tween_callback(func(): EstadoTeste.entrada_pendente = portal_destino; get_tree().change_scene_to_file(proxima_cena))

## Passa pela grade erguida: o herói anda para dentro do vão, some na luz da sala de trás e a próxima cena abre.
func _entrar_portao() -> void:
	hud.bloquear_pausa = true; jogador.set_physics_process(false)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(false)
	var sp: AnimatedSprite2D = jogador.get_node_or_null("Visual/Sprite")
	if sp and sp.sprite_frames and sp.sprite_frames.has_animation("andar"): sp.play("andar")
	var c := CanvasLayer.new(); c.layer = 30; add_child(c)
	var f := ColorRect.new(); f.color = Color(0.12, 0.05, 0.02, 0.0); f.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(f)
	var tw := create_tween()
	tw.tween_property(jogador, "global_position:x", portao_3d_x + 10.0, 0.75)
	tw.parallel().tween_property(jogador, "modulate", Color(1.0, 0.75, 0.5, 0.0), 0.6).set_delay(0.3)
	tw.parallel().tween_property(f, "color:a", 1.0, 0.5).set_delay(0.45)
	tw.tween_callback(func(): EstadoTeste.entrada_pendente = fase_id; get_tree().change_scene_to_file(proxima_cena))

func _continuar() -> void:
	match resultado:
		"vitoria":
			if _narr and (_narr.has_method("fortaleza") or _narr.has_method("salao")):  # Ares: a fortaleza cede · Hades: o salão apaga
				if _mapa_visto: return
				_mapa_visto = true; hud._resultado.hide()
				if _narr.has_method("salao"): await _narr.salao()
				else: await _narr.fortaleza()
				return
			if is_instance_valid(_portal_t) and _portal_t.estado == 0:
				if _mapa_visto: return
				hud._resultado.hide()
				if _narr:  # mapa da rota e a voz; depois o portal de Ares cai e abre
					_mapa_visto = true
					await _narr.mapa()
					_portal_t.cair(); await get_tree().create_timer(1.1).timeout
				hud.bloquear_pausa = false
				jogador.set_physics_process(true)
				if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(true)
				_portal_t.abrir()
				if _narr: hud.mostrar_objetivo("Siga para a fortaleza de Ares: ela controla a estrada até o Olimpo.", 6.0)
				else: hud.mostrar_objetivo("O portal se abriu: entre nele para seguir.", 4.0)
			elif not is_instance_valid(_portal_t): get_tree().change_scene_to_file(proxima_cena)
		"fim_tentativas": get_tree().change_scene_to_file(inicio_fase if inicio_fase != "" else scene_file_path)
		_: get_tree().reload_current_scene()

func _process(delta: float) -> void:
	_tempo += delta
	if is_instance_valid(_fogo) and _fogo._apagando < 0.0 and not _dica_vigia and resultado == "":
		_vigia_t += delta
		var parado_no_fogo: bool = is_instance_valid(jogador) and jogador.global_position.x > _fogo.global_position.x - 140.0
		if _vigia_t > (5.0 if parado_no_fogo else 9.0) and (_fogo.alvo == null or _fogo.alvo.vida == _fogo.alvo.vida_maxima):
			_dica_vigia = true
			hud.dica("%s · Bênção de Afrodite: lance através do fogo" % Controles.tecla("magia"), 5.0, "bencao_ensino")
			_fogo.mostrar_guia()   # faixa e setas até o vigia só agora (antes, nada permanente na tela)
	for e in get_tree().get_nodes_in_group(&"inimigos"):  # rede de segurança: ninguém fica preso no limbo
		if e.global_position.y > y_chao + 250.0:
			e.global_position = Vector2(clampf(e.global_position.x, paredes.x + 50.0, paredes.y - 60.0), y_chao - 54); e.velocity = Vector2.ZERO
	if _portal_aberto:
		queue_redraw()
		var saida_x: float = (portao_3d_x - 80.0) if portao3d else PORTAL_X - 40
		var livre: bool = portao3d == null or portao3d.altura_livre_px() >= portao3d.ALTURA_LIVRE_PX
		if is_instance_valid(jogador) and livre and jogador.global_position.x > saida_x and resultado == "":
			resultado = "vitoria"
			if EstadoTeste.has_method("salvar"): EstadoTeste.salvar()
			if portao3d: _entrar_portao()
			else: get_tree().change_scene_to_file(proxima_cena)
	if is_instance_valid(jogador):
		var dx: float = jogador.global_position.x - TELA.x / 2
		for c in _camadas:
			c[0].position.x = lerpf(c[0].position.x, TELA.x / 2 - dx * c[1], 0.15)
	if _brilho > 0:
		_brilho = maxf(_brilho - delta * 0.6, 0.0)
		queue_redraw()

func _draw() -> void:
	if _portal_aberto and portao3d == null:  # portal de luz na cor da fase (com portão físico, a luz é a da sala de trás)
		var c := Vector2(PORTAL_X, y_chao - 74); var pulso := 0.5 + 0.5 * sin(_tempo * 4.0)
		for i in 6:
			draw_arc(c, 40.0 + i * 9.0 + pulso * 6.0, -PI, PI, 48, Color(cor_portal, 0.55 - i * 0.08), 6.0, true)
		draw_rect(Rect2(c.x - 30, c.y - 70, 60, 140), Color(cor_portal, 0.25 + 0.2 * pulso))
	if _brilho > 0 and is_instance_valid(jogador):
		var c: Color = chefe.cor_ataque
		draw_circle(jogador.global_position + Vector2(0, -85), 40 + 260 * (1.0 - _brilho), Color(c, 0.45 * _brilho))
		draw_line(chefe.global_position + Vector2(0, -85), jogador.global_position + Vector2(0, -85), Color(c, _brilho), 6)


## Ruínas Alagadas: destroços da praia (modelos 3D do Tripo v017, aprovados em 28/11) atrás dos personagens,
## fora da passagem da onda (560–860) e do portal.
func _pecas_praia() -> void:
	var m = preload("res://scripts/modelos_poseidon.gd")
	for d in [["casco_barco", 95.0, 175.0, true], ["destrocos_anforas", 205.0, 105.0, false], ["coluna_quebrada", 288.0, 72.0, false], ["coluna_caida", 1185.0, 150.0, false]]:
		var sp: Sprite2D = m.sprite(d[0], Vector2(d[1], y_chao + 2.0), d[2], d[3])
		add_child(sp); move_child(sp, jogador.get_index())


## Luz do lugar nos personagens (herói e chefe), para integrar os sprites renderizados à pintura da arena.
func _luz_personagens() -> void:
	if luz_personagens.a <= 0.0 and realce_chefe.a <= 0.0: return
	for spr in [jogador.get_node_or_null("Visual/Sprite"), chefe.sprite if chefe else null]:
		if spr == null: continue
		var m = spr.material
		if m is ShaderMaterial:
			if luz_personagens.a > 0.0: m.set_shader_parameter("luz_ambiente", luz_personagens)
			if spr != jogador.get_node_or_null("Visual/Sprite") and realce_chefe.a > 0.0: m.set_shader_parameter("cor_realce", realce_chefe)
