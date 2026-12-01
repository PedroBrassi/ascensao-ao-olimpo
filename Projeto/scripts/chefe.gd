extends CharacterBody2D
## Chefe genérico (deuses e inimigos comuns). Ciclo: aproximar → preparar (aviso = área real) → golpe → recuperar (abertura).
## Ataques (tipo_ataque e ataque_perto):
##  "corpo"    área à frente;                     "projetil" esfera rente ao chão (pular);
##  "raio"     cai onde o jogador está (raio_duplo: 2 em sequência na 2ª metade da vida);
##  "estocada" avanço com a lança (Ares);           "faixa"    marca uma faixa do chão e golpeia com atraso (Hades);
##  "onda"     onda baixa que corre pelo chão (pular) (Poseidon).
##  "varrida"  (Zeus, perto) gira os ombros e varre o cajado num arco curto à frente, com um passo: recuar resolve.
##  "descarga" (Zeus, média distância) a ponta do cajado carrega e uma faixa baixa marca a direção (fixada no começo
##             do aviso); o raio corre rente ao chão pela faixa até a borda: pular por cima resolve.
## ataque_medio: entre alcance_corpo e alcance_medio, alterna com o ataque principal (Zeus: descarga ↔ raio).
## tempos_ataque: [preparação, golpe, recuperação] próprios de um ataque (o Difícil encurta como os outros).
## ataque_perto: se o jogador estiver dentro de alcance_corpo, usa este ataque no lugar do principal.
## escudo_frontal: golpes pela frente são bloqueados, exceto na recuperação (Ares).
signal vida_alterada(atual: int, maxima: int)
signal morreu
signal bloqueou
signal furia  # meia vida (Zeus passa a lançar dois raios)
signal preparando   # começou o aviso de um ataque
signal abriu_guarda # entrou na recuperação (abertura)
signal piso_atingido # chegou a vida_minima (Afrodite: começa a contenção)

@export var nome_exibicao: String = "Afrodite"
@export var personagem: String = "afrodite"
@export var indice_essencia: int = 1
@export var vida_maxima: int = 12
@export var escala: float = 0.95
@export var velocidade: float = 70.0
@export var tipo_ataque: String = "projetil"
@export var ataque_perto: String = ""
@export var distancia_preferida: float = 300.0
@export var alcance_corpo: float = 150.0
@export var preparacao: float = 0.8
@export var duracao_golpe: float = 0.2
@export var recuperacao: float = 1.0
@export var intervalo: float = 0.9
@export var dano: int = 1
@export var cor_ataque: Color = Color(1, 0.45, 0.8)
@export var velocidade_projetil: float = 420.0
@export var escudo_frontal: bool = false
@export var avanco_estocada: float = 200.0
@export var largura_faixa: float = 220.0
@export var raio_duplo: bool = false
@export var preparacao_segundo_raio: float = 0.65
@export var ataque_medio: String = ""
@export var alcance_medio: float = 0.0
@export var tempos_ataque: Dictionary = {}
@export var quadros_ataque: Dictionary = {}   # animação nova → [animação de origem, [índices], quadros/s]
var _medio_vez: bool = true
var _fator_tempo: Array = [1.0, 1.0, 1.0]
var log_ataques: Array = []   # testes: "nome@distância"
## Ataque com animação própria montada a partir dos quadros de "atacar" (ex.: Afrodite ergue a crescente e lança).
@export var quadros_preparo: Array = []    # índices de "atacar" tocados durante a preparação (o último fica parado)
@export var quadros_golpe: Array = []      # índices tocados no disparo
@export var estilo_projetil: String = ""   # "petalas" = esfera de pétalas de Afrodite (esfera_petalas.gd)
@export var ponto_carga: Vector2 = Vector2(60, -95)  # onde a esfera se forma (local, olhando para a direita)
## Poses renderizadas à parte (pastas res://assets/characters/<personagem>/<nome>/): nome → [fps, loop].
## Com "guarda/preparo/estocada/recupera/bloqueio" (Ares) cada fase do combate tem uma pose própria.
@export var poses_extras: Dictionary = {}
@export var ponta_lanca: Vector2 = Vector2(164, -110)   # ponta da lança na pose de estocada (local, olhando à direita)
@export var centro_escudo: Vector2 = Vector2(52, -86)   # onde as faíscas do bloqueio saem
## Ataque → [pose de preparo, de golpe, de recuperação] (pastas em poses_extras). Sem isto: preparo/estocada/recupera (Ares).
@export var poses_ataque: Dictionary = {}
## Sons próprios: "<ataque>_preparo", "<ataque>_golpe", "<ataque>_recupera" → nome do efeito em assets/audio/sfx.
@export var sons: Dictionary = {}
var _sobre: Node2D = null
var _pose_furia: float = 0.0
var _atras: Node2D = null
var _semente_raio: int = 0
var _desde_golpe: float = 9.0       # tempo desde o último impacto de raio (faíscas, cicatriz no chão)
var _alvo_impacto: Vector2 = Vector2.ZERO
@export var estilo: String = ""   # "hades": correntes que rompem o chão e afundam; arco espectral do machado
                                  # "poseidon": água sobe pelo tridente, jorro no impacto, jato da estocada, gotas na recuperação
var _bloqueio_t: float = 0.0
var _x_golpe: float = 0.0

enum Fase { ESPERA, PREPARANDO, GOLPE, RECUPERANDO }
const ALTURA_ESFERA := 36.0   # altura do centro da esfera de Afrodite (acima do chão)
const ALTURA_ONDA := 44.0
const ALTURA_DESCARGA := 56.0   # centro da faixa da descarga (a faixa vai de 32 a 80 px do chão; o pulo sobe 136)
var vida: int
var derrotado: bool = false
## Piso de vida (Afrodite = 1): golpe nenhum, por mais forte, passa daqui; ao chegar emite piso_atingido uma vez.
var vida_minima: int = 0
var _piso_emitido: bool = false
## Contido: parado, sem atacar e sem levar dano (cena da contenção; o golpe final vem da narrativa).
var contido: bool = false
var desintegracao_adiada: String = ""
## Guarda de elite da antecâmara de Ares: não cai (imune) e, na recuperação da estocada, deixa a Bênção passar por cima
## dele (corpo curvado, escudo baixo) até o mecanismo da grade.
var imune: bool = false
var deixa_passar_magia: bool = false  # narrativa de Afrodite: ela se desfaz só depois da última fala
## Morte do chefe: o corpo se desfaz no elemento do deus ("afrodite" corações e pétalas, "ares" brasas e cinzas,
## "hades" névoa verde, "poseidon" água que despenca em respingos, "zeus" faíscas e arcos elétricos).
## A arena define pelo fase_id; vazio = morte comum (só a pose de derrota).
var desintegracao: String = ""
var _desfaz := 0.0
var _fx: Node2D = null
var _fxp: Array = []          # [pos, vel, vida, tam, tipo]
const ELEMENTOS := {          # cor da borda, sentido no shader, atraso, duração
	"afrodite": [Color(1.0, 0.55, 0.78), 1.0, 0.35, 1.4],
	"ares": [Color(1.0, 0.5, 0.15), -1.0, 0.35, 1.4],
	"hades": [Color(0.45, 1.0, 0.72), 1.0, 0.35, 1.6],
	"poseidon": [Color(0.55, 0.88, 1.0), -1.0, 0.35, 1.3],
	"zeus": [Color(0.8, 0.92, 1.0), 0.0, 0.8, 1.3],
}
var fase: Fase = Fase.ESPERA
var tempo: float = 0.6
var lado: float = -1.0
var alvo_raio: Vector2
var atual: String = ""        # ataque deste ciclo
var _x0: float = 0.0           # posição no início da estocada
var _avanco: float = 0.0       # avanço desta estocada (para antes de onde o jogador estava)
var _raios: int = 0
var _batida: int = -1   # 2º raio: batida atual do aviso (tique em cada uma; ver marca_raio.gd)
var _furioso: bool = false
var _protecao: float = 0.0
var _flash: float = 0.0
var _atingidos: Dictionary = {}
var sprite: AnimatedSprite2D
var _recuo: float = 0.0
var _t: float = 0.0
var bloqueios_total: int = 0
## Inimigos comuns atacam um de cada vez: ninguém começa a preparar enquanto outro ainda prepara/golpeia,
## e há uma folga mínima entre ataques (assim dá para ver quem ataca primeiro).
static var _proximo_comum_ms: int = 0  # em ms de tempo de jogo (quadros de física)
const FOLGA_ENTRE_COMUNS_MS := 450
var gravidade: float = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))

func _ready() -> void:
	add_to_group(&"inimigos")
	collision_layer = 4
	collision_mask = 1
	vida = vida_maxima
	atual = tipo_ataque
	sprite = AnimatedSprite2D.new()
	if personagem == "poseidon":   # tridente v002 (reforma, aprovado em 29/11): dentes afinados e de frente, padrão
		var rt: String = OS.get_environment("REFORMA_TRIDENTE")   # comparação: 0 = tridente original, 1 = Tripo v001
		personagem = "poseidon" if rt == "0" else ("poseidon_reforma" if rt == "1" else "poseidon_reforma2")
	sprite.sprite_frames = load("res://assets/characters/%s/personagem.tres" % personagem)
	var mat := ShaderMaterial.new(); mat.shader = load("res://shaders/essencia.gdshader")  # realce de leitura (fase 0)
	sprite.material = mat
	mat.set_shader_parameter("cor_realce", Color(cor_ataque.lightened(0.6), 0.7))  # silhueta na cor do personagem
	var sombra := Node2D.new(); sombra.set_script(load("res://scripts/sombra.gd")); sombra.set("largura", 40.0 * _k())
	add_child(sombra)
	sprite.scale = Vector2(escala, escala)
	sprite.position = Vector2(0, -(128 - 16) * escala)
	add_child(sprite)
	if OS.get_environment("SEM_POSES") != "": poses_extras = {}; estilo = ""; sons = {}  # comparação antes/depois
	if estilo in ["poseidon", "zeus"]:
		_sobre = Node2D.new(); _sobre.z_index = 1; add_child(_sobre); _sobre.draw.connect(_desenhar_sobre)
	if estilo == "zeus":  # marca, raio e clarão: por cima do piso e ATRÁS dos personagens (o herói continua visível)
		_atras = Node2D.new(); _atras.draw.connect(_desenhar_atras_zeus)
		_colocar_atras.call_deferred()
	if not quadros_preparo.is_empty() or not poses_extras.is_empty(): _montar_animacoes()
	sprite.play("parado")
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new(); r.size = Vector2(56, 150 * escala / 0.7)
	forma.shape = r; forma.position = Vector2(0, -r.size.y / 2)
	add_child(forma)

func _montar_animacoes() -> void:
	var sf: SpriteFrames = sprite.sprite_frames.duplicate()
	for par in [["preparo", quadros_preparo], ["golpe_esp", quadros_golpe]]:
		sf.add_animation(par[0]); sf.set_animation_loop(par[0], false); sf.set_animation_speed(par[0], 14.0)
		for i in par[1]: sf.add_frame(par[0], sf.get_frame_texture("atacar", int(i)))
	for nome in poses_extras:
		var cfg: Array = poses_extras[nome]
		if sf.has_animation(nome): sf.remove_animation(nome)
		sf.add_animation(nome); sf.set_animation_speed(nome, float(cfg[0])); sf.set_animation_loop(nome, bool(cfg[1]))
		var i := 0
		while ResourceLoader.exists("res://assets/characters/%s/%s/%s_%04d.png" % [personagem, nome, nome, i]):
			sf.add_frame(nome, load("res://assets/characters/%s/%s/%s_%04d.png" % [personagem, nome, nome, i])); i += 1
	for nome in quadros_ataque:   # poses de ataque montadas de quadros de outras animações (Zeus: varrida, descarga)
		var cq: Array = quadros_ataque[nome]
		if sf.has_animation(nome): sf.remove_animation(nome)
		sf.add_animation(nome); sf.set_animation_loop(nome, false); sf.set_animation_speed(nome, float(cq[2]))
		for i in cq[1]: sf.add_frame(nome, sf.get_frame_texture(cq[0], int(i)))
	sprite.sprite_frames = sf

## Duração da fase i (0 preparação, 1 golpe, 2 recuperação) do ataque atual.
func _dur(i: int) -> float:
	if tempos_ataque.has(atual):
		var v: float = float(tempos_ataque[atual][i]) * float(_fator_tempo[i])
		if i == 0 and atual == "varrida": v = maxf(v, VARRIDA_AVISO_MIN)   # recuar 130 px leva ~0,5 s: o Difícil não encurta abaixo disso + reação
		return v
	return [preparacao, duracao_golpe, recuperacao][i]

func _tem(nome: String) -> bool: return sprite.sprite_frames.has_animation(nome) and poses_extras.has(nome)

## Quadros de tamanhos diferentes (poses largas de 384 px) ficam com os pés no mesmo lugar.
func _alinhar_pes() -> void:
	var tex := sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex: sprite.position.y = -(tex.get_height() / 2.0 - 16.0) * escala

func _jogador() -> Node2D:
	return get_tree().get_first_node_in_group(&"jogador")

func _k() -> float:
	return escala / 0.7

func _corpo_a_corpo(tipo: String) -> bool:
	return tipo in ["corpo", "estocada"]

func _escolher(dx: float) -> String:
	if ataque_perto != "" and absf(dx) <= alcance_corpo: return ataque_perto
	if ataque_medio != "" and absf(dx) <= alcance_medio: return ataque_medio if _medio_vez else tipo_ataque
	return tipo_ataque

func _physics_process(delta: float) -> void:
	_protecao = maxf(_protecao - delta, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	velocity.y = 0.0 if is_on_floor() else velocity.y + gravidade * delta
	velocity.x = _recuo
	_recuo = move_toward(_recuo, 0.0, 1600.0 * delta)
	_t += delta
	# linguagem corporal por fase: preparação = recua e brilha quente; golpe = avança e clareia; recuperação = azulado e inclinado
	var aberto: bool = fase == Fase.RECUPERANDO and not derrotado
	var prep: bool = fase == Fase.PREPARANDO and not derrotado
	var ativo: bool = fase == Fase.GOLPE and not derrotado
	var cor := Color.WHITE
	if _flash > 0: cor = Color(1, 0.6, 0.6)
	elif aberto: cor = Color(0.72, 0.8, 1.0)
	elif prep: cor = Color(1.0, 0.92, 0.78).lerp(Color(1.35, 1.1, 0.75), 0.5 + 0.5 * sin(_t * 18.0))
	elif ativo: cor = Color(1.45, 1.4, 1.3)
	sprite.modulate = cor
	var giro: float = 0.16 if atual == "varrida" else 0.06   # varrida: os ombros giram para trás antes do arco
	sprite.rotation = lerpf(sprite.rotation, (-lado * 0.14) if aberto else ((-lado * giro) if prep else 0.0), 0.2)
	var desloc: float = (-lado * 8.0) if prep else ((lado * 14.0) if ativo else 0.0)
	_bloqueio_t = maxf(_bloqueio_t - delta, 0.0)
	if _bloqueio_t > 0.0: desloc = -lado * 14.0 * (_bloqueio_t / 0.3)  # o escudo cede e volta
	sprite.position.x = lerpf(sprite.position.x, desloc * _k(), 0.3)
	if derrotado:
		_atualizar_desfazer(delta); move_and_slide(); return
	if contido:
		fase = Fase.ESPERA; velocity.x = 0.0; _animar("parado", 0.6); move_and_slide(); queue_redraw(); return
	var j := _jogador()
	if j == null:
		_animar("parado"); move_and_slide(); return
	var dx: float = j.global_position.x - global_position.x
	if fase == Fase.ESPERA:
		lado = signf(dx) if absf(dx) > 4 else lado
		var plano: String = _escolher(dx)
		var desejada: float = alcance_corpo * 0.8 if _corpo_a_corpo(tipo_ataque) else distancia_preferida
		if plano == "estocada": desejada = alcance_corpo + avanco_estocada * 0.5
		if plano == "varrida": desejada = alcance_corpo * 0.7   # de perto, Zeus firma o pé e varre (não recua)
		if absf(absf(dx) - desejada) > 30.0:
			velocity.x = signf(dx) * velocidade * (1.0 if absf(dx) > desejada else -1.0)
		if _comum():  # não empilhar: inimigos comuns mantêm ~70 px entre si
			for o in get_tree().get_nodes_in_group(&"inimigos"):
				if o != self and absf(o.global_position.x - global_position.x) < 70.0:
					velocity.x += signf(global_position.x - o.global_position.x + 0.01) * velocidade * 0.8
		tempo -= delta
		var pronto: bool = true
		if plano in ["corpo", "varrida"]: pronto = absf(dx) <= alcance_corpo
		elif plano == "estocada": pronto = absf(dx) <= alcance_corpo + avanco_estocada
		if tempo <= 0 and pronto and is_on_floor():
			if _comum() and not _vez_do_comum(): tempo = 0.12  # espera a vez
			else: _iniciar(j, plano)
	else:
		tempo -= delta
		if atual == "raio" and fase == Fase.PREPARANDO and _raios == 1:   # 2º raio: um tique seco em cada batida
			var bb: int = MarcaRaio.batida(clampf(1.0 - tempo / maxf(preparacao_segundo_raio, 0.01), 0.0, 1.0))
			if bb != _batida: _batida = bb; Audio.tocar("raio_aviso", -9.0 + bb * 2.0, 0.0)
		if fase == Fase.GOLPE:
			if atual == "estocada": velocity.x = lado * _avanco / maxf(duracao_golpe, 0.05)
			if atual == "varrida": velocity.x = lado * 110.0   # o passo da investida
			_aplicar_golpe(j)
		if tempo <= 0:
			match fase:
				Fase.PREPARANDO:
					fase = Fase.GOLPE; tempo = _dur(1)
					if sons.has(atual + "_golpe"): Audio.tocar(sons[atual + "_golpe"], 0.0, 0.04)
					match atual:
						"projetil": _disparar(); Audio.tocar("projetil_disparo", -2.0)
						"onda":
							_soltar_onda()
							if not sons.has("onda_golpe"): Audio.tocar("golpe_inimigo", -2.0, 0.0)
						"raio":
							if not sons.has("raio_golpe"): Audio.tocar("raio_queda")
							Efeitos.tremer(10.0, 0.35)
							_semente_raio = randi(); _desde_golpe = 0.0; _alvo_impacto = alvo_raio
						"descarga":
							if not sons.has("descarga_golpe"): Audio.tocar("raio_queda")
							Efeitos.tremer(8.0, 0.3); _semente_raio = randi()
						"varrida":
							if not sons.has("varrida_golpe"): Audio.tocar("golpe_inimigo", -1.0)
							Efeitos.tremer(5.0, 0.2)
						"faixa":
							if not sons.has("faixa_golpe"): Audio.tocar("golpe_inimigo", 0.0)
							Efeitos.tremer(8.0, 0.3)
						"estocada":
							_x0 = global_position.x; _x_golpe = global_position.x
							Audio.tocar("estocada" if not poses_extras.is_empty() else "golpe_inimigo", -1.0)
							if not poses_extras.is_empty(): _poeira(global_position + Vector2(-lado * 18, 0), 7)
						_: Audio.tocar("golpe_inimigo", -2.0)
				Fase.GOLPE:
					if atual == "estocada" and not poses_extras.is_empty(): _poeira(global_position + Vector2(lado * 20, 0), 5)
					if atual == "raio" and raio_duplo and _furioso and _raios == 0:
						# segundo raio: novo alvo onde o jogador está agora, aviso curto mas visível
						_raios = 1; fase = Fase.PREPARANDO; tempo = preparacao_segundo_raio; _atingidos.clear(); _batida = -1
						alvo_raio = Vector2(clampf(j.global_position.x, 240.0, 1070.0), global_position.y)
						Audio.tocar(sons.get("raio_preparo2", "raio_aviso"), -3.0)
					else:
						fase = Fase.RECUPERANDO; tempo = _dur(2); abriu_guarda.emit()
						if sons.has(atual + "_recupera"): Audio.tocar(sons[atual + "_recupera"], -6.0)
				Fase.RECUPERANDO: fase = Fase.ESPERA; tempo = intervalo
	move_and_slide()
	sprite.flip_h = lado < 0
	if _sobre: _sobre.queue_redraw()
	if _atras and _atras.is_inside_tree(): _atras.global_position = global_position; _atras.queue_redraw()
	_desde_golpe += delta
	if _pose_furia > 0.0 and fase == Fase.ESPERA and not derrotado:
		_pose_furia -= delta; tempo = maxf(tempo, 0.25); velocity.x = 0.0
		_animar("furia"); _alinhar_pes(); queue_redraw(); return
	if _tem("guarda"):  # poses próprias (Ares): cada fase do combate tem uma silhueta diferente
		var nomes: Array = poses_ataque.get(atual, ["preparo", "estocada", "recupera"])
		if fase == Fase.RECUPERANDO: _animar(nomes[2])
		elif fase == Fase.PREPARANDO: _animar(nomes[0], sprite.sprite_frames.get_frame_count(nomes[0]) / sprite.sprite_frames.get_animation_speed(nomes[0]) / maxf(_dur(0) * 0.8, 0.05))
		elif fase == Fase.GOLPE: _animar(nomes[1])
		elif _flash > 0.05: _animar("dano", 2.0)
		elif sprite.animation == &"bloqueio" and sprite.is_playing(): pass
		else: _animar("andar" if absf(velocity.x) > 1 else "guarda")
		_alinhar_pes()
	elif fase == Fase.RECUPERANDO:  # pose de abertura: arma baixa, corpo inclinado, cor fria
		if not (sprite.animation == &"golpe_esp" and sprite.is_playing()): _animar("parado", 0.25)
	elif not quadros_preparo.is_empty() and fase == Fase.PREPARANDO:
		_animar("preparo", quadros_preparo.size() / 14.0 / maxf(preparacao * 0.8, 0.05))  # chega à pose erguida com folga
	elif not quadros_golpe.is_empty() and fase == Fase.GOLPE:
		_animar("golpe_esp", 1.0)
	elif fase != Fase.ESPERA:
		_animar("atacar", sprite.sprite_frames.get_frame_count("atacar") / sprite.sprite_frames.get_animation_speed("atacar") / (preparacao + duracao_golpe))
	elif _flash > 0.05:
		_animar("dano", 2.0)
	else:
		_animar("andar" if absf(velocity.x) > 1 else "parado")
	queue_redraw()

func _animar(nome: String, vel: float = 1.0) -> void:
	sprite.speed_scale = vel
	if sprite.animation != nome:
		sprite.play(nome)

func _agora_ms() -> int:
	return int(Engine.get_physics_frames() * 1000 / Engine.physics_ticks_per_second)

func _comum() -> bool:
	return vida_maxima <= 6

func _vez_do_comum() -> bool:
	if _agora_ms() < _proximo_comum_ms: return false
	for o in get_tree().get_nodes_in_group(&"inimigos"):
		if o != self and o.has_method("_comum") and o._comum() and o.fase in [Fase.PREPARANDO, Fase.GOLPE]: return false
	return true

func _iniciar(j: Node2D, plano: String) -> void:
	atual = plano; _raios = 0
	var dist: float = absf(j.global_position.x - global_position.x)
	if ataque_medio != "" and dist > alcance_corpo and dist <= alcance_medio and plano in [ataque_medio, tipo_ataque]: _medio_vez = not _medio_vez
	log_ataques.append("%s@%d" % [plano, int(dist)])
	fase = Fase.PREPARANDO; tempo = _dur(0); _atingidos.clear()
	if _comum(): _proximo_comum_ms = _agora_ms() + int((preparacao + duracao_golpe) * 1000.0) + FOLGA_ENTRE_COMUNS_MS
	preparando.emit()
	var comum: bool = vida_maxima <= 6
	if sons.has(atual + "_preparo"): Audio.tocar(sons[atual + "_preparo"], -2.0)
	else: Audio.tocar("raio_aviso" if atual == "raio" else "aviso_carga", -10.0 if comum else -3.0)
	alvo_raio = Vector2(clampf(j.global_position.x, 240.0, 1070.0), global_position.y)
	_x0 = global_position.x
	# a estocada para ~60 px antes de onde o jogador estava: recuar um passo durante o aviso basta
	_avanco = clampf(absf(j.global_position.x - global_position.x) - 60.0, 0.0, avanco_estocada)

## Área de dano do ataque atual, em coordenadas locais (o aviso desenha exatamente esta área).
func _zona_golpe() -> Rect2:
	var k := _k()
	match atual:
		"raio":
			return Rect2(alvo_raio.x - 45 - global_position.x, -400, 90, 400)
		"faixa":
			return Rect2(alvo_raio.x - largura_faixa / 2 - global_position.x, -170 * k, largura_faixa, 170 * k)
		"varrida":   # arco curto à frente, do chão ao alto da cabeça (não dá para pular: é recuar)
			return Rect2(0 if lado > 0 else -(alcance_corpo + 30.0), -185 * k, alcance_corpo + 30.0, 185 * k)
		"descarga":  # rente ao chão, da ponta do cajado até a borda (pular por cima)
			return Rect2(40 if lado > 0 else -1240, -ALTURA_DESCARGA - 24.0, 1200, 48)
		"estocada":  # lança na altura do tronco
			return Rect2(20 if lado > 0 else -20 - alcance_corpo, -125 * k, alcance_corpo, 70 * k)
	return Rect2(20 if lado > 0 else -20 - alcance_corpo, -110 * k, alcance_corpo, 110 * k)

## Aviso da estocada: toda a faixa varrida pelo avanço (global), na altura do tronco.
func _zona_estocada_total() -> Rect2:
	var k := _k(); var comp := _avanco + alcance_corpo + 20.0
	var x: float = _x0 - global_position.x
	return Rect2(x + (20.0 if lado > 0 else -comp), -125 * k, comp - 20.0, 70 * k)

func _aplicar_golpe(j: Node2D) -> void:
	if atual in ["projetil", "onda"] or _atingidos.has(j.get_instance_id()):
		return
	var z := _zona_golpe(); z.position += global_position
	var cj := Rect2(j.global_position + Vector2(-25, -146), Vector2(50, 146))
	if z.intersects(cj) and j.has_method("receber_dano"):
		_atingidos[j.get_instance_id()] = true
		if j.receber_dano(dano) and "velocity" in j:
			j.velocity.x = signf(j.global_position.x - global_position.x) * 420.0; j.velocity.y = -260.0  # empurrão

func _disparar() -> void:
	var p: Area2D = (load("res://scripts/esfera_petalas.gd") if estilo_projetil == "petalas" else preload("res://scripts/projetil.gd")).new()
	p.direcao = lado; p.velocidade = velocidade_projetil; p.cor = cor_ataque; p.dano = dano
	p.global_position = global_position + Vector2(lado * 60, -70 * _k())
	p.y_final = global_position.y - ALTURA_ESFERA  # desce até a altura das canelas: pular resolve
	get_parent().add_child(p)

func _soltar_onda() -> void:
	var o := Area2D.new(); o.set_script(load("res://scripts/onda.gd"))
	o.direcao = lado; o.cor = cor_ataque; o.dano = dano; o.altura = ALTURA_ONDA; o.rastro_espuma = estilo == "poseidon"
	o.global_position = Vector2(global_position.x + lado * 50, global_position.y)
	get_parent().add_child(o)
	Efeitos.tremer(5.0, 0.25)

func receber_dano(quantidade: int) -> bool:
	if derrotado or _protecao > 0 or quantidade <= 0 or contido:
		return false
	if vida_minima > 0 and vida <= vida_minima: return false
	var j := _jogador()
	var dir: float = signf(global_position.x - j.global_position.x) if j else -lado
	if escudo_frontal and fase != Fase.RECUPERANDO and j and signf(j.global_position.x - global_position.x) == lado:
		# escudo pela frente: bloqueia e empurra o jogador
		_protecao = 0.2
		var ce := centro_escudo if not poses_extras.is_empty() else Vector2(34, -95 * _k())
		Efeitos.faiscas(global_position + Vector2(lado * ce.x, ce.y), Color(1, 0.85, 0.5), 12)
		Audio.tocar("escudo_bloqueio" if not poses_extras.is_empty() else "projetil_impacto", -2.0, 0.06)
		_bloqueio_t = 0.3
		if _tem("bloqueio") and fase == Fase.ESPERA: sprite.play("bloqueio"); sprite.speed_scale = 1.0
		if "velocity" in j: j.velocity.x = lado * 380.0
		bloqueou.emit(); bloqueios_total += 1
		return false
	if imune:  # a guarda não cede: faíscas de metal, sem dano
		Efeitos.faiscas(global_position + Vector2(-lado * -30, -95 * _k()), Color(1, 0.85, 0.5), 8)
		Audio.tocar("escudo_bloqueio" if not poses_extras.is_empty() else "projetil_impacto", -6.0, 0.06)
		bloqueou.emit(); bloqueios_total += 1
		return false
	vida = maxi(vida - quantidade, vida_minima)
	_protecao = 0.35; _flash = 0.25
	_recuo = dir * (90.0 if vida_maxima > 6 else 240.0)  # chefes recuam pouco, inimigos comuns mais
	Efeitos.impacto(global_position + Vector2(-dir * 20, -95 * _k()), Color(1, 0.85, 0.45), vida == 0)
	vida_alterada.emit(vida, vida_maxima)
	if raio_duplo and not _furioso and vida <= vida_maxima / 2 and vida > 0:
		_furioso = true; furia.emit()
		if _tem("furia"): _pose_furia = 1.2  # postura de fúria (peito aberto, cajado erguido) antes do 1º raio duplo
	if vida_minima > 0 and vida == vida_minima and not _piso_emitido:
		_piso_emitido = true; piso_atingido.emit()
	if vida == 0:
		derrotado = true
		remove_from_group(&"inimigos")
		collision_layer = 0
		fase = Fase.ESPERA
		sprite.speed_scale = 1.0
		sprite.rotation = 0.0
		sprite.play("derrota")
		queue_redraw()  # apaga o aviso que estava na tela (o processo do chefe para aqui)
		if _sobre: _sobre.queue_redraw()  # apaga a carga do cajado / a marca (o processo do chefe para aqui)
		if _atras: _atras.queue_redraw()
		Audio.tocar("inimigo_derrota", -2.0 if vida_maxima > 6 else -6.0)
		if ELEMENTOS.has(desintegracao): _iniciar_desfazer()
		morreu.emit()
	return true

func _draw() -> void:
	if derrotado or fase == Fase.ESPERA:
		return
	if fase == Fase.RECUPERANDO:
		if estilo == "hades" and atual == "faixa":  # as correntes afundam e apagam (já não ferem)
			var zr := _zona_golpe(); var dec: float = recuperacao - tempo
			var f: float = clampf(1.0 - dec / 0.7, 0.0, 1.0)
			if f > 0.0:
				for i in 6:
					var xx: float = zr.position.x + zr.size.x * (i + 0.5) / 6.0
					_corrente(Vector2(xx, 0), zr.size.y * (0.75 + 0.25 * sin(i * 1.7)) * f * f, Color(cor_ataque.lerp(Color(0.4, 0.45, 0.45), 0.7), 0.6 * f), i)
			draw_rect(Rect2(zr.position.x, -4, zr.size.x, 6), Color(0.15, 0.3, 0.2, 0.35 * clampf(1.0 - dec / 1.2, 0.0, 1.0)))  # cicatriz no chão
		desenhar_abertura(self, Vector2(0, -235 * escala), tempo / maxf(_dur(2), 0.01), _t)
		return
	if atual in ["varrida", "descarga"]: return   # Zeus: desenhados em _desenhar_atras_zeus / _zeus_novos
	var z := _zona_golpe()
	var k: float = clampf(1.0 - tempo / maxf(preparacao if _raios == 0 else preparacao_segundo_raio, 0.01), 0.0, 1.0) if fase == Fase.PREPARANDO else 1.0
	var pulso: float = 0.5 + 0.5 * sin(_t * 22.0)
	var mao := Vector2(lado * 60, -70 * _k())
	match atual:
		"projetil":
			if fase == Fase.PREPARANDO and estilo_projetil == "petalas":
				_desenhar_carga_petalas(Vector2(ponto_carga.x * lado, ponto_carga.y), k)
			elif fase == Fase.PREPARANDO:  # esfera cresce na mão
				for i in 3:
					draw_arc(mao, 10 + 22 * k + i * 6, 0, TAU, 32, Color(cor_ataque, (0.5 - i * 0.15) * k), 2.0, true)
				draw_circle(mao, 5 + 14 * k, Color(cor_ataque, 0.4 + 0.5 * k))
				draw_circle(mao, 3 + 6 * k, Color(1, 1, 1, 0.8 * k))
			if fase == Fase.GOLPE and estilo_projetil == "petalas":  # nascimento: clarão na crescente e rastro até a mão
				var f: float = clampf(tempo / maxf(duracao_golpe, 0.01), 0.0, 1.0)
				var pc := Vector2(ponto_carga.x * lado, ponto_carga.y)
				draw_circle(pc, 18.0 + 30.0 * (1.0 - f), Color(1, 0.9, 0.96, 0.6 * f))
				draw_line(pc, mao, Color(1, 0.85, 0.95, 0.8 * f), 8.0 * f, true)
			if fase == Fase.PREPARANDO:  # trilha rente ao chão (= pular)
				var y := -ALTURA_ESFERA
				for i in 14:
					var x0 := lado * (90 + i * 46)
					draw_line(Vector2(x0, y), Vector2(x0 + lado * 24, y), Color(0, 0, 0, 0.35 * (1.0 - i / 16.0)), 8.0, true)
					draw_line(Vector2(x0, y), Vector2(x0 + lado * 24, y), Color(cor_ataque.lightened(0.4), (0.35 + 0.55 * k) * (1.0 - i / 16.0)), 4.0, true)
				_seta_pular(Vector2(lado * 170, y - 46), k)
		"onda":
			if fase == Fase.PREPARANDO:  # água se junta aos pés + faixa baixa no chão até a borda (= pular)
				var comp: float = 1100.0
				var r := Rect2(lado * 50 if lado > 0 else -50 - comp, -ALTURA_ONDA, comp, ALTURA_ONDA)
				draw_rect(r, Color(cor_ataque, 0.05 + 0.1 * k))
				var crista := PackedVector2Array()  # linha de crista ondulada que corre pela faixa
				var x0: float = r.position.x
				while x0 <= r.end.x:
					crista.append(Vector2(x0, -ALTURA_ONDA + 6.0 * sin(x0 * 0.05 - _t * 9.0 * lado)))
					x0 += 12.0
				draw_polyline(crista, Color(0, 0, 0, 0.45), 7.0, true)
				draw_polyline(crista, Color(0.9, 0.97, 1.0, 0.45 + 0.5 * k * pulso), 3.0, true)
				for i in 10:  # espuma
					var fx: float = fmod(i * 0.1 + _t * 0.35, 1.0)
					var ex: float = (r.position.x + fx * r.size.x) if lado > 0 else (r.end.x - fx * r.size.x)
					draw_circle(Vector2(ex, -ALTURA_ONDA + 4 + 3 * sin(i * 2.3)), 3.0 + 2.0 * k, Color(1, 1, 1, 0.35 + 0.35 * k))
				_elipse(Vector2(lado * 40, 0), 30 + 40 * k, 10 + 4 * k, Color(cor_ataque, 0.3 + 0.4 * k), true)
				_seta_pular(Vector2(lado * 170, -ALTURA_ONDA - 50), k)

		"raio":
			var x: float = z.position.x + z.size.x / 2
			if estilo == "zeus": pass  # desenhado em _desenhar_atras_zeus / _desenhar_sobre
			elif fase == Fase.PREPARANDO:  # alvo no chão que se fecha na largura real + coluna
				var meia: float = z.size.x / 2  # zona real de dano
				_borda_elipse(Vector2(x, 0), meia + 50.0 * (1.0 - k), 12.0, 0.4 + 0.6 * k)
				_elipse(Vector2(x, 0), meia, 12.0, Color(cor_ataque, 0.15 + 0.35 * k * pulso), true)
				draw_rect(Rect2(z.position.x, -400, z.size.x, 400), Color(cor_ataque, 0.05 + 0.12 * k))
				draw_rect(Rect2(x - 3, -400, 6, 400), Color(cor_ataque, 0.15 + 0.2 * k))
				_borda_elipse(Vector2(x, 0), meia, 12.0, 0.5 + 0.5 * k * pulso)
				var cm := Color(1, 1, 0.9, 0.5 + 0.5 * k)  # mira no chão: cruz + 4 marcas nas bordas da área
				draw_line(Vector2(x - meia * 0.6, 0), Vector2(x + meia * 0.6, 0), Color(0, 0, 0, 0.5), 5.0); draw_line(Vector2(x - meia * 0.6, 0), Vector2(x + meia * 0.6, 0), cm, 2.0)
				draw_line(Vector2(x, -8), Vector2(x, 8), cm, 2.0)
				for sx in [-1.0, 1.0]:
					draw_line(Vector2(x + sx * meia, -16), Vector2(x + sx * meia, 6), Color(0, 0, 0, 0.5), 6.0)
					draw_line(Vector2(x + sx * meia, -16), Vector2(x + sx * meia, 6), cm, 3.0)
				if _raios == 1: _texto_aviso(Vector2(x, -300), "2º RAIO!")
			elif fase == Fase.GOLPE:
				var pts := PackedVector2Array([Vector2(x + 8, -420), Vector2(x - 22, -300), Vector2(x + 18, -190), Vector2(x - 16, -90), Vector2(x, 0)])
				draw_polyline(pts, Color(cor_ataque, 0.5), 18.0, true)
				draw_polyline(pts, Color(1, 1, 0.92), 6.0, true)
				_elipse(Vector2(x, 0), 80.0, 16.0, Color(1, 1, 0.8, 0.6), true)
		"faixa":
			var cx: float = z.position.x + z.size.x / 2
			if fase == Fase.PREPARANDO:  # faixa do chão marcada, com rachaduras que acendem
				draw_rect(Rect2(z.position.x, -14, z.size.x, 14), Color(cor_ataque, 0.15 + 0.4 * k))
				draw_rect(z, Color(cor_ataque, 0.03 + 0.1 * k))
				_borda(z, 0.4 + 0.6 * k * pulso)
				for i in 4:  # rachaduras em zigue-zague pelo chão, crescendo das bordas para o centro
					var y0: float = -3.0 - i * 3.0
					var pts := PackedVector2Array()
					var passos: int = 9
					for s2 in passos + 1:
						var fx: float = float(s2) / passos
						if fx > 0.35 + 0.65 * k: break
						pts.append(Vector2(z.position.x + fx * z.size.x, y0 + (5.0 if s2 % 2 == 0 else -4.0) * (1 + i % 2)))
					if pts.size() > 1:
						draw_polyline(pts, Color(0, 0, 0, 0.6), 6.0, true)
						draw_polyline(pts, Color(cor_ataque.lightened(0.5), 0.5 + 0.5 * k), 2.5, true)
				for i in 5:  # elos de corrente surgindo
					var xx: float = z.position.x + z.size.x * (i + 0.5) / 5.0
					var yy: float = -12.0 - 22.0 * k
					_elipse_linha(Vector2(xx, yy), 6.0, 9.0, Color(cor_ataque.lightened(0.4), 0.3 + 0.6 * k), 3.0)
				draw_line(Vector2(0, -150 * _k()), Vector2(cx, -8), Color(cor_ataque, 0.15 + 0.2 * k), 2.0, true)  # Hades aponta
				if estilo == "hades":  # o mesmo anel do Estige, fechando NO CHÃO: as correntes vêm de baixo
					var rr: float = lerpf(z.size.x * 0.62, 16.0, k)
					_elipse_linha(Vector2(cx, -2), rr, rr * 0.22, Color(0, 0, 0, 0.5), 6.0)
					_elipse_linha(Vector2(cx, -2), rr, rr * 0.22, Color(cor_ataque.lightened(0.35), 0.45 + 0.5 * k), 3.0)
			elif fase == Fase.GOLPE and estilo == "hades":  # correntes rompem o chão dentro da faixa
				var sub: float = clampf((duracao_golpe - tempo) / 0.1, 0.0, 1.0)  # nascem em 0,1 s
				draw_rect(z, Color(cor_ataque, 0.16))
				draw_rect(Rect2(z.position.x - 6, -8, z.size.x + 12, 10), Color(0.9, 1, 0.92, 0.7 * (1.0 - sub * 0.5)))  # chão rachado brilhando
				_elipse(Vector2(z.get_center().x, 0), z.size.x * (0.5 + 0.4 * sub), 14.0 + 10.0 * sub, Color(cor_ataque, 0.45 * (1.0 - sub * 0.7)), true)  # onda de choque
				for i in 6:
					var xx: float = z.position.x + z.size.x * (i + 0.5) / 6.0
					_corrente(Vector2(xx, 0), z.size.y * (0.75 + 0.25 * sin(i * 1.7)) * (0.25 + 0.75 * sub), cor_ataque, i)
				for i in 5:  # lascas de pedra saltando
					var px: float = z.position.x + z.size.x * fmod(i * 0.37 + 0.1, 1.0)
					draw_rect(Rect2(px, -14 - 40 * sub * (0.5 + 0.5 * sin(i * 2.3)), 7, 6), Color(0.25, 0.3, 0.28, 0.9 * (1.0 - sub * 0.6)))
			elif fase == Fase.GOLPE:  # correntes espectrais sobem do chão
				draw_rect(z, Color(cor_ataque, 0.22))
				for i in 6:
					var xx: float = z.position.x + z.size.x * (i + 0.5) / 6.0
					var h: float = z.size.y * (0.75 + 0.25 * sin(i * 1.7 + _t * 30.0))
					draw_line(Vector2(xx, 0), Vector2(xx, -h), Color(cor_ataque, 0.8), 8.0, true)
					draw_line(Vector2(xx, 0), Vector2(xx, -h), Color(1, 1, 1, 0.7), 2.5, true)
		"estocada":
			var zt := _zona_estocada_total()
			if fase == Fase.PREPARANDO:  # faixa longa na altura do tronco + ponta de seta (= recuar)
				draw_rect(zt, Color(cor_ataque, 0.08 + 0.16 * k))
				_borda(zt, 0.45 + 0.55 * k * pulso)
				var cy: float = zt.get_center().y; var hh: float = zt.size.y * 0.32
				var n: int = int(zt.size.x / 46.0)
				for i in n:  # setas na direção da estocada, deslizando
					var fx: float = fmod(float(i) / n + _t * 0.9, 1.0)
					var x: float = (zt.position.x + 18 + fx * (zt.size.x - 36)) if lado > 0 else (zt.end.x - 18 - fx * (zt.size.x - 36))
					var a: float = (0.25 + 0.6 * k) * sin(fx * PI)
					draw_polyline(PackedVector2Array([Vector2(x - lado * 10, cy - hh), Vector2(x + lado * 6, cy), Vector2(x - lado * 10, cy + hh)]), Color(0, 0, 0, 0.5 * a), 7.0, true)
					draw_polyline(PackedVector2Array([Vector2(x - lado * 10, cy - hh), Vector2(x + lado * 6, cy), Vector2(x - lado * 10, cy + hh)]), Color(1, 0.95, 0.85, a), 3.5, true)
				var ponta := Vector2(zt.end.x if lado > 0 else zt.position.x, cy)
				draw_colored_polygon(PackedVector2Array([ponta + Vector2(lado * 24, 0), ponta + Vector2(-lado * 6, -20), ponta + Vector2(-lado * 6, 20)]), Color(1, 0.95, 0.85, 0.5 + 0.5 * k))
				var tp := Vector2(zt.get_center().x, zt.position.y - 20)
				_texto_aviso(tp, "RECUE")
				_seta(tp + Vector2(lado * 62, -7), lado, Color(1, 0.95, 0.8, 0.9), 14.0)
			elif fase == Fase.GOLPE and not poses_extras.is_empty():
				draw_rect(z, Color(cor_ataque, 0.18))
				var ext: float = clampf(sprite.frame / 3.0, 0.0, 1.0) if sprite.animation == &"estocada" else 1.0  # acompanha o braço
				var pt := Vector2(ponta_lanca.x * lado * lerpf(0.45, 1.0, ext), ponta_lanca.y)
				var ini := Vector2(_x_golpe - global_position.x, 0) + Vector2(ponta_lanca.x * lado * 0.45, ponta_lanca.y)
				for i in 4:  # rastro fino: brilho que afina para trás
					var f: float = i / 4.0
					draw_line(ini.lerp(pt, f), ini.lerp(pt, f + 0.25), Color(1, 0.9, 0.7, 0.15 + 0.6 * f), 1.5 + 3.0 * f, true)
				draw_circle(pt, 5.0 * ext, Color(1, 0.95, 0.8, 0.9 * ext))
			elif fase == Fase.GOLPE:
				draw_rect(z, Color(cor_ataque, 0.35))
				draw_line(Vector2(0, z.get_center().y), Vector2(z.end.x if lado > 0 else z.position.x, z.get_center().y), Color(1, 1, 0.9, 0.9), 5.0, true)
		_:  # corpo: área real + brilho no chão + arma acendendo
			var cx: float = z.position.x + z.size.x / 2
			if fase == Fase.PREPARANDO and estilo == "hades":
				_aviso_machado(z, k, pulso)
			elif fase == Fase.PREPARANDO and estilo == "poseidon":
				_aviso_tridente(z, k, pulso)
			elif fase == Fase.PREPARANDO:
				draw_rect(z, Color(cor_ataque, 0.06 + 0.14 * k))
				_borda(z, 0.4 + 0.6 * k * pulso)
				_elipse(Vector2(cx, 0), z.size.x / 2 * (0.6 + 0.4 * k), 12.0, Color(cor_ataque, 0.15 + 0.35 * k), true)
				_borda_elipse(Vector2(cx, 0), z.size.x / 2, 12.0, 0.5 + 0.5 * k * pulso)
				if estilo != "poseidon": draw_circle(mao, 4 + 8 * k, Color(cor_ataque, 0.5 * k))
			elif fase == Fase.GOLPE and estilo == "poseidon": draw_rect(z, Color(cor_ataque, 0.14))
			elif fase == Fase.GOLPE and estilo == "hades":  # lâmina varre de trás do ombro para a frente, rente ao corpo
				var prog: float = clampf((duracao_golpe - tempo) / maxf(duracao_golpe * 0.6, 0.01), 0.0, 1.0)
				var ombro := Vector2(lado * 6, -150 * _k() * 0.75)
				var raio_a: float = z.size.x * 0.95
				var a_ini: float = (-PI * 0.95) if lado > 0 else (-PI * 0.05)
				var a_fim: float = (PI * 0.12) if lado > 0 else (-PI * 1.12)   # olhando à esquerda o arco passa por cima também (ângulo decrescente)
				var a_atual: float = lerpf(a_ini, a_fim, prog)
				draw_rect(z, Color(COR_MACHADO, 0.08))
				for i in 4:  # rastro em leque que afina para trás
					var f0: float = float(i) / 4.0
					var aa: float = lerpf(a_ini, a_atual, f0)
					draw_arc(ombro, raio_a, aa, a_atual, 16, Color(0.05, 0.12, 0.1, 0.35 * f0), 16.0 - i * 2.0, true)
				draw_arc(ombro, raio_a, lerpf(a_ini, a_atual, 0.4), a_atual, 18, Color(COR_MACHADO, 0.85), 9.0, true)
				draw_arc(ombro, raio_a, lerpf(a_ini, a_atual, 0.7), a_atual, 12, Color(0.92, 1, 0.95, 0.9), 3.0, true)
			elif fase == Fase.GOLPE:  # arco do golpe dentro da área
				var raio: float = minf(z.size.x * 0.85, z.size.y * 0.5)
				var c := Vector2(z.position.x + (0.0 if lado > 0 else z.size.x), z.position.y + z.size.y * 0.5)
				var a0: float = -PI * 0.45 if lado > 0 else PI * 1.45
				draw_rect(z, Color(cor_ataque, 0.18))
				draw_arc(c, raio, a0, a0 + lado * PI * 0.9, 24, Color(cor_ataque, 0.85), 10.0, true)
				draw_arc(c, raio, a0, a0 + lado * PI * 0.9, 24, Color(1, 1, 1, 0.7), 3.0, true)
				_elipse(Vector2(cx, 0), z.size.x / 2, 12.0, Color(cor_ataque, 0.45), true)

## Hades, golpe de machado (perto): aviso FRIO e NA ALTURA DO TRONCO — nada no chão (o chão é das correntes).
## A lâmina erguida acende azul-branco, um arco tracejado mostra até onde o machado varre e a cor esfria até o golpe.
const COR_MACHADO := Color(0.62, 0.86, 1.0)
func _aviso_machado(z: Rect2, k: float, pulso: float) -> void:
	var ombro := Vector2(lado * 6, -150 * _k() * 0.75)
	var raio: float = z.size.x * 0.95
	var a_ini: float = (-PI * 0.95) if lado > 0 else (-PI * 0.05)
	var a_fim: float = (PI * 0.12) if lado > 0 else (-PI * 1.12)   # olhando à esquerda o arco passa por cima também (ângulo decrescente)
	var n := 14
	for i in n:   # arco tracejado do alcance: os traços acendem de trás (onde a lâmina está) para a frente
		var f0: float = float(i) / n; var f1: float = (i + 0.55) / n
		var acesa: float = clampf(k * 1.4 - f0, 0.0, 1.0)
		var a0: float = lerpf(a_ini, a_fim, f0); var a1: float = lerpf(a_ini, a_fim, f1)
		draw_arc(ombro, raio, a0, a1, 4, Color(0, 0, 0, 0.45 * (0.3 + acesa)), 7.0, true)
		draw_arc(ombro, raio, a0, a1, 4, Color(COR_MACHADO, 0.25 + 0.7 * acesa), 3.0, true)
	var a_lam: float = lerpf(a_ini, a_fim, 0.15); var lamina := ombro + Vector2(cos(a_lam), sin(a_lam)) * raio * 0.6   # a lâmina erguida atrás do ombro
	for i in 3: draw_circle(lamina, (10.0 + 18.0 * k) - i * 6.0, Color(COR_MACHADO, (0.12 + 0.2 * k * pulso) * (i + 1) / 3.0))
	draw_circle(lamina, 3.0 + 3.0 * k, Color(1, 1, 1, 0.6 + 0.4 * k))
	var ponta := ombro + Vector2(cos(a_fim), sin(a_fim)) * raio   # onde o golpe termina: marca o fim do alcance
	draw_line(ponta + Vector2(0, -16), ponta + Vector2(0, 16), Color(COR_MACHADO, 0.4 + 0.5 * k), 3.0, true)

## Corrente espectral subindo do chão: elos alternados (anel / elo de lado), brilho na cor do ataque e contorno escuro.
## --- Poseidon (estilo "poseidon"): posições medidas nos quadros das poses (× escala), pés na origem ---
const PONTA_IMPACTO := Vector2(64, 0)          # pontas do tridente cravadas no chão (quadro do impacto)
const CABECA_TRIDENTE_0 := Vector2(85, -210)   # cabeça do tridente no começo da preparação
const CABECA_TRIDENTE_1 := Vector2(-15, -290)  # cabeça do tridente erguido acima da cabeça
const PONTAS_ESTOCADA := Vector2(185, -110)    # pontas na estocada estendida
const PONTAS_RECUADAS := Vector2(114, -117)    # pontas com o braço recuado

func _lx(v: Vector2) -> Vector2: return Vector2(v.x * lado, v.y)

## Aviso da estocada do tridente: faixa na altura do corpo até onde as pontas chegam, o tridente-fantasma já
## estendido no fim da faixa (três pontas) e o texto da reação. A faixa é exatamente a área de dano (_zona_golpe).
func _aviso_tridente(z: Rect2, k: float, pulso: float) -> void:
	draw_rect(z, Color(cor_ataque, 0.05 + 0.12 * k))
	_borda(z, 0.35 + 0.55 * k * pulso)
	var fim: float = z.end.x if lado > 0 else z.position.x
	var cy: float = PONTAS_ESTOCADA.y
	var ini: float = lado * 30.0
	var a: float = 0.25 + 0.65 * k
	draw_line(Vector2(ini, cy), Vector2(fim - lado * 26.0, cy), Color(0, 0, 0, 0.45 * a), 8.0, true)
	draw_line(Vector2(ini, cy), Vector2(fim - lado * 26.0, cy), Color(0.9, 0.97, 1.0, 0.75 * a), 3.0, true)
	for dy in [-22.0, 0.0, 22.0]:   # as três pontas no lugar onde o golpe acerta
		var base := Vector2(fim - lado * 34.0, cy + dy * 0.45)
		var pt := Vector2(fim, cy + dy)
		draw_line(base, pt, Color(0, 0, 0, 0.55 * a), 9.0, true)
		draw_line(base, pt, Color(1, 1, 1, 0.95 * a), 4.0, true)
	draw_line(Vector2(fim, -6), Vector2(fim, z.position.y), Color(1, 1, 1, 0.35 + 0.5 * k * pulso), 2.0, true)   # fim do alcance
	var txt: String = "RECUE ou PASSO" if EstadoTeste.poder_atual() == "hades" else "RECUE"
	_texto_aviso(Vector2(z.get_center().x, z.position.y - 22.0), txt)

## Preparação da onda: a água sobe em espiral pelo tridente até a cabeça erguida e se junta numa bola girando;
## no chão, o ponto do impacto vira uma poça que cresce, com anel de espuma.
func _agua_acumulando(k: float) -> void:
	var cab := _lx(CABECA_TRIDENTE_0.lerp(CABECA_TRIDENTE_1, clampf(k * 1.4, 0.0, 1.0)))
	var imp := _lx(PONTA_IMPACTO)
	# o tridente puxa a água do chão: faixas de espuma correm pelo piso dos dois lados até o ponto do impacto
	for i in 12:
		var lado_f: float = -1.0 if i % 2 == 0 else 1.0
		var f: float = fmod(i / 12.0 + _t * (0.55 + 0.6 * k), 1.0)
		var x0: float = imp.x + lado_f * (110.0 + 190.0 * (1.0 - k * 0.4) + 25.0 * sin(i * 2.7))
		var px: float = lerpf(x0, imp.x + lado_f * 14.0, f * f)
		var comp: float = (26.0 + 18.0 * k) * (1.0 - f * 0.6)
		var a: float = (0.25 + 0.55 * k) * sin(f * PI)
		_sobre.draw_line(Vector2(px, -2.0 - (i % 3) * 2.0), Vector2(px + lado_f * comp, -1.0 - (i % 3) * 2.0), Color(0.25, 0.6, 0.95, minf(a * 1.3, 1.0)), 7.0, true)
		_sobre.draw_line(Vector2(px, -3.0 - (i % 3) * 2.0), Vector2(px + lado_f * comp, -2.0 - (i % 3) * 2.0), Color(0.92, 0.98, 1.0, minf(a * 1.5, 1.0)), 3.0, true)
	_c_elipse(imp, 18.0 + 34.0 * k, 5.0 + 5.0 * k, Color(0.1, 0.35, 0.6, 0.35 + 0.3 * k), true)
	_c_elipse_linha(imp, 18.0 + 34.0 * k, 5.0 + 5.0 * k, Color(0.92, 0.98, 1.0, 0.35 + 0.45 * k), 2.5)
	for i in 18:  # gotas subindo do chão até a cabeça do tridente, girando
		var f: float = fmod(i / 18.0 + _t * (0.8 + 0.9 * k), 1.0)
		if f > 0.25 + 0.75 * k: continue
		var base := Vector2(lado * (20.0 + 30.0 * sin(i * 2.1)), -4.0)
		var p := base.lerp(cab, f * f * (3.0 - 2.0 * f))
		var gira: float = (1.0 - f) * 26.0 * sin(_t * 9.0 + i * 1.3)
		p.x += gira
		_sobre.draw_circle(p, 2.5 + 3.0 * f, Color(0.25, 0.6, 0.95, 0.55 * (0.4 + 0.6 * k)))
		_sobre.draw_circle(p + Vector2(-1, -1), 1.2 + 1.4 * f, Color(0.92, 0.98, 1.0, 0.8 * (0.4 + 0.6 * k)))
	# esfera de água girando na cabeça do tridente: bolhas translúcidas sobrepostas, redemoinho branco e gotas em órbita
	var rb: float = 8.0 + 26.0 * k
	_sobre.draw_circle(cab, rb + 5.0, Color(0.55, 0.85, 1.0, 0.12 * k))
	for i in 5:
		var a: float = _t * (3.0 + i * 0.7) + i * 1.26
		_sobre.draw_circle(cab + Vector2(cos(a), sin(a)) * rb * 0.35, rb * (0.62 + 0.08 * i), Color(0.2 + 0.05 * i, 0.55 + 0.05 * i, 0.95, 0.22 + 0.06 * k))
	for i in 3:
		var a0: float = _t * (7.0 + 2.0 * i) + i * 2.1
		_sobre.draw_arc(cab, rb * (0.35 + 0.22 * i), a0, a0 + 2.2, 12, Color(0.95, 0.99, 1.0, 0.75 - 0.15 * i), 2.5 - 0.5 * i, true)
	for i in 6:
		var a: float = -_t * 6.0 + i * TAU / 6.0
		var o := cab + Vector2(cos(a) * (rb + 8.0), sin(a) * (rb + 8.0) * 0.55)
		_sobre.draw_circle(o, 2.6, Color(0.9, 0.97, 1.0, 0.8 * k))
	_sobre.draw_circle(cab + Vector2(-rb * 0.3, -rb * 0.35), rb * 0.18, Color(1, 1, 1, 0.7 * k))
	# fio de água ligando a poça do impacto à cabeça do tridente (a água "sobe" para a arma)
	var fio := PackedVector2Array()
	for i in 11:
		var u: float = i / 10.0
		fio.append(imp.lerp(cab, u) + Vector2(sin(u * 9.0 - _t * 12.0) * 8.0 * (1.0 - u), 0))
	_sobre.draw_polyline(fio, Color(0.35, 0.7, 1.0, 0.35 * k), 4.0, true)
	_sobre.draw_polyline(fio, Color(0.95, 0.99, 1.0, 0.45 * k), 1.5, true)

## Impacto: o tridente toca o chão → jorro vertical, anel de choque e espuma (a onda nasce aqui).
func _jorro_impacto(sub: float) -> void:
	var imp := _lx(PONTA_IMPACTO)
	if sub < 0.45:  # rastro da descida: curva de água do tridente erguido até as pontas cravadas no chão
		var rs: float = 1.0 - sub / 0.45
		var a := _lx(CABECA_TRIDENTE_1); var ctl := _lx(Vector2(150, -240))
		var pts := PackedVector2Array()
		for i in 15:
			var u: float = i / 14.0
			pts.append(a.lerp(ctl, u).lerp(ctl.lerp(imp + Vector2(0, -6), u), u))
		for i in 4:
			var ini: int = i * 3
			_sobre.draw_polyline(pts.slice(ini), Color(0.35, 0.7, 1.0, 0.3 * rs * (0.5 + i * 0.2)), 8.0 + i * 5.0, true)
		_sobre.draw_polyline(pts.slice(6), Color(0.95, 0.99, 1.0, 0.85 * rs), 4.0, true)
	var a: float = 1.0 - sub * 0.6
	_c_elipse_linha(imp, 20.0 + 90.0 * sub, 6.0 + 10.0 * sub, Color(0.92, 0.98, 1.0, 0.9 * (1.0 - sub)), 4.0)
	for i in 14:
		var ang: float = -PI / 2 + (i / 13.0 - 0.5) * 1.6
		var vel: float = 150.0 + 70.0 * sin(i * 3.7)
		var p := imp + Vector2(cos(ang), sin(ang)) * vel * sub * 0.6 + Vector2(0, 240.0 * sub * sub * 0.3)
		_sobre.draw_circle(p, 5.0 - 2.0 * sub, Color(0.25, 0.62, 0.98, 0.8 * a))
		_sobre.draw_circle(p + Vector2(-1, -1.5), 2.5 - sub, Color(1, 1, 1, 0.9 * a))
	_sobre.draw_rect(Rect2(imp.x - 10, -70.0 * (1.0 - sub * 0.5), 20, 70.0 * (1.0 - sub * 0.5)), Color(0.85, 0.95, 1.0, 0.35 * a))

## Estocada: pontas brilham e pingam enquanto o braço recua.
func _agua_pontas(k: float) -> void:
	var pt := _lx(PONTAS_RECUADAS)
	_sobre.draw_circle(pt, 5.0 + 9.0 * k, Color(0.25, 0.62, 0.98, 0.35 * k))
	for i in 3:
		_sobre.draw_line(pt + Vector2(0, (i - 1) * 9.0), pt + Vector2(lado * (16.0 + 14.0 * k), (i - 1) * 9.0), Color(0.92, 0.98, 1.0, 0.25 + 0.6 * k * (0.5 + 0.5 * sin(_t * 20.0 + i))), 2.0, true)
	var f: float = fmod(_t * 2.5, 1.0)
	_sobre.draw_circle(pt + Vector2(0, 8 + 40 * f), 2.5, Color(0.6, 0.85, 1.0, 0.8 * (1.0 - f)))

func _jato_tridente(z: Rect2, ext: float) -> void:
	var y: float = PONTAS_ESTOCADA.y
	var ini := Vector2(lado * 30.0, y); var fim := Vector2(lado * lerpf(PONTAS_RECUADAS.x, PONTAS_ESTOCADA.x + 18.0, ext), y)
	for i in 3:
		var dy: float = (i - 1) * 10.0
		_sobre.draw_line(ini + Vector2(0, dy * 0.4), fim + Vector2(0, dy), Color(0.0, 0.05, 0.15, 0.4), 9.0 - i * 2.0, true)
		_sobre.draw_line(ini + Vector2(0, dy * 0.4), fim + Vector2(0, dy), Color(0.3, 0.68, 1.0, 0.85), 5.0 - i, true)
		_sobre.draw_line(ini.lerp(fim, 0.4) + Vector2(0, dy * 0.6), fim + Vector2(0, dy), Color(1, 1, 1, 0.9), 2.0, true)
	for i in 6:
		var a: float = _t * 14.0 + i
		_sobre.draw_circle(fim + Vector2(lado * (6 + 5 * i), 10 * sin(a)), 3.5 - i * 0.4, Color(1, 1, 1, 0.85 * ext))

## Recuperação: água escorre do tridente e a poça do impacto encolhe (já não fere).
func _agua_recuperacao(dec: float) -> void:
	var f: float = clampf(1.0 - dec / 0.9, 0.0, 1.0)
	if atual == "onda" and f > 0.0:
		var imp := _lx(PONTA_IMPACTO)
		_c_elipse(imp, 50.0 * f + 8.0, 7.0 * f + 2.0, Color(0.15, 0.4, 0.65, 0.35 * f), true)
		_c_elipse_linha(imp, 50.0 * f + 8.0, 7.0 * f + 2.0, Color(0.85, 0.95, 1.0, 0.35 * f), 2.0)
	for i in 4:  # gotas pingando das pontas
		var g: float = fmod(_t * 1.6 + i * 0.25, 1.0)
		var o := _lx(PONTA_IMPACTO if atual == "onda" else Vector2(150, -70)) + Vector2(lado * (i - 1.5) * 6.0, -50.0 + 50.0 * g)
		_sobre.draw_circle(o, 2.2, Color(0.6, 0.85, 1.0, 0.6 * (1.0 - g)))

func _c_elipse(c: Vector2, rx: float, ry: float, cor: Color, _cheia: bool) -> void:
	var pts := PackedVector2Array()
	for i in 25: pts.append(c + Vector2(cos(TAU * i / 24.0) * rx, sin(TAU * i / 24.0) * ry))
	_sobre.draw_colored_polygon(pts, cor)

func _c_elipse_linha(c: Vector2, rx: float, ry: float, cor: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 25: pts.append(c + Vector2(cos(TAU * i / 24.0) * rx, sin(TAU * i / 24.0) * ry))
	_sobre.draw_polyline(pts, cor, w, true)

## Água de Poseidon por cima do sprite (o _draw do próprio chefe fica atrás do corpo).
func _desenhar_sobre() -> void:
	if estilo == "zeus":
		if atual in ["varrida", "descarga"]: _zeus_novos()
		else: _zeus_cajado()
		return
	if derrotado or fase == Fase.ESPERA: return
	if fase == Fase.RECUPERANDO: _agua_recuperacao(recuperacao - tempo); return
	var k: float = clampf(1.0 - tempo / maxf(preparacao, 0.01), 0.0, 1.0) if fase == Fase.PREPARANDO else 1.0
	if atual == "onda":
		if fase == Fase.PREPARANDO: _agua_acumulando(k)
		else: _jorro_impacto(clampf((duracao_golpe - tempo) / maxf(duracao_golpe, 0.01), 0.0, 1.0))
	elif atual == "corpo":
		if fase == Fase.PREPARANDO: _agua_pontas(k)
		else: _jato_tridente(_zona_golpe(), clampf((duracao_golpe - tempo) / maxf(duracao_golpe * 0.5, 0.01), 0.0, 1.0))

## --- Zeus (estilo "zeus"): posições medidas nos quadros das poses (× escala 0,95), pés na origem ---
const ZEUS_PONTA_0 := Vector2(51, -208)    # ponta do cajado no começo da preparação
const ZEUS_PONTA_1 := Vector2(10, -280)    # cajado erguido acima da cabeça
const ZEUS_PONTA_GOLPE := Vector2(163, -106)  # apontando para o alvo
const ZEUS_PONTA_REC := Vector2(91, -8)       # cajado baixo (guarda aberta)
const COR_MARCA := Color(0.72, 0.9, 1.0)      # azul-elétrico claro: lê sobre o piso dourado (o dourado é o cenário)
const COR_MARCA_2 := Color(0.86, 0.62, 1.0)   # 2º raio: violeta, outra marca e outro som

## Raio com desvios perpendiculares ao trajeto (para a descarga horizontal).
func _raio_lateral(a: Vector2, b: Vector2, semente: int, n: int, amp: float) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new(); rng.seed = semente
	var nrm := (b - a).normalized().orthogonal()
	var pts := PackedVector2Array([a])
	for i in range(1, n): pts.append(a.lerp(b, float(i) / n) + nrm * rng.randf_range(-amp, amp))
	pts.append(b)
	return pts

func _raio_caminho(topo: Vector2, base: Vector2, semente: int, n: int, amp: float) -> PackedVector2Array:
	var rng := RandomNumberGenerator.new(); rng.seed = semente
	var pts := PackedVector2Array([topo])
	for i in range(1, n):
		var u: float = float(i) / n
		var desvio: float = rng.randf_range(-amp, amp) * (1.0 - u * 0.75)
		pts.append(topo.lerp(base, u) + Vector2(desvio, 0))
	pts.append(base)
	return pts

func _traco_eletrico(pts: PackedVector2Array, a: float, larg: float, cor: Color) -> void:
	_atras.draw_polyline(pts, Color(cor, 0.28 * a), larg * 2.6, true)
	_atras.draw_polyline(pts, Color(cor.lerp(Color.WHITE, 0.4), 0.85 * a), larg, true)
	_atras.draw_polyline(pts, Color(1, 1, 1, a), maxf(larg * 0.35, 1.5), true)

func _ponta_cajado_zeus() -> Vector2:
	var k: float = clampf(1.0 - tempo / maxf(preparacao if _raios == 0 else preparacao_segundo_raio, 0.01), 0.0, 1.0)
	if fase == Fase.PREPARANDO: return _lx(ZEUS_PONTA_0.lerp(ZEUS_PONTA_1, clampf(k * 1.5, 0.0, 1.0)))
	if fase == Fase.GOLPE: return _lx(ZEUS_PONTA_GOLPE)
	return _lx(ZEUS_PONTA_REC)

## Marca no chão (área real: 90 px), raio e cicatriz — atrás dos personagens.
func _colocar_atras() -> void:
	var pai := get_parent(); var j := _jogador()
	pai.add_child(_atras); _atras.global_position = global_position
	var i: int = get_index()
	if j and j.get_parent() == pai: i = mini(i, j.get_index())
	pai.move_child(_atras, i)  # logo antes do herói e do chefe (o piso vem antes)

func _desenhar_atras_zeus() -> void:
	if derrotado: return
	var meia: float = 45.0
	# cicatriz e brasas do último impacto (já não fere)
	if _desde_golpe < 1.6:
		var cx: float = _alvo_impacto.x - global_position.x
		var f: float = 1.0 - _desde_golpe / 1.6
		_atras_elipse(Vector2(cx, 0), meia + 10, 9.0, Color(0.12, 0.08, 0.05, 0.45 * f))
		var rng := RandomNumberGenerator.new(); rng.seed = _semente_raio + 7
		for i in 10:
			var ang: float = rng.randf_range(-PI, 0.0); var v: float = rng.randf_range(80, 200)
			var tt: float = _desde_golpe
			var p := Vector2(cx + cos(ang) * v * tt, sin(ang) * v * tt + 420.0 * tt * tt)
			if p.y < 2.0: _atras.draw_circle(p, 2.2 * f + 0.5, Color(1, 0.95, 0.7, 0.9 * f))
	if atual == "descarga": _faixa_descarga(); return
	if atual == "varrida": _alcance_varrida(); return
	if atual != "raio": return
	var x: float = alvo_raio.x - global_position.x
	var cor: Color = COR_MARCA_2 if _raios == 1 else COR_MARCA
	var pulso: float = 0.5 + 0.5 * sin(_t * 22.0)
	if fase == Fase.PREPARANDO:
		var k: float = clampf(1.0 - tempo / maxf(preparacao if _raios == 0 else preparacao_segundo_raio, 0.01), 0.0, 1.0)
		MarcaRaio.desenhar(_atras, Vector2(x, 0), k, _t, _raios == 1, cor)   # onde e quando (ver marca_raio.gd)
		if _furioso:  # contagem: ◆◇ no 1º, ◆◆ no 2º (a abertura só vem depois do 2º)
			for i in 2:
				var pp := Vector2(x - 10 + i * 20, -168)
				var aceso: bool = i <= _raios
				var dia := PackedVector2Array([pp + Vector2(0, -7), pp + Vector2(6, 0), pp + Vector2(0, 7), pp + Vector2(-6, 0)])
				_atras.draw_colored_polygon(dia, Color(cor, 0.95) if aceso else Color(0, 0, 0, 0.45))
				_atras.draw_polyline(dia + PackedVector2Array([dia[0]]), Color(1, 1, 1, 0.8), 1.5, true)
		if _furioso: _texto_aviso_em(_atras, Vector2(x, -190), "1º DE 2 RAIOS" if _raios == 0 else "2º RAIO!")  # acima da cabeça do herói
	elif fase == Fase.GOLPE:
		var sub: float = clampf((duracao_golpe - tempo) / maxf(duracao_golpe, 0.01), 0.0, 1.0)
		var a: float = 1.0 if sub < 0.45 else clampf(1.0 - (sub - 0.45) / 0.55, 0.0, 1.0)
		if int(_t * 30.0) % 3 == 2: a *= 0.6  # tremulação
		var principal := _raio_caminho(Vector2(x + 10, -720), Vector2(x, 0), _semente_raio, 13, 26.0)
		_atras_elipse(Vector2(x, 0), 120.0 * (1.0 - sub * 0.4), 26.0, Color(1, 1, 0.92, 0.55 * (1.0 - sub)))  # clarão localizado
		_atras_elipse(Vector2(x, 0), meia, 11.0, Color(1, 1, 1, 0.85 * (1.0 - sub)))
		_traco_eletrico(principal, a, 9.0, cor)
		for b in 4:  # ramificações a partir do meio do raio, mais curtas perto do chão
			var ini: Vector2 = principal[3 + b * 2]
			var lado_r: float = -1.0 if (b + _semente_raio) % 2 == 0 else 1.0
			var ram := _raio_caminho(ini, ini + Vector2(lado_r * (50.0 + 20.0 * b), 70.0 + 30.0 * b), _semente_raio + b, 5, 12.0)
			_traco_eletrico(ram, a * 0.8, 4.0, cor)
		for i in 3:  # ramos rasteiros no ponto atingido
			var ang: float = PI + (i + 0.5) * PI / 3.0
			_traco_eletrico(_raio_caminho(Vector2(x, 0), Vector2(x, 0) + Vector2(cos(ang) * 60.0, sin(ang) * 22.0), _semente_raio + 11 + i, 4, 8.0), a * 0.9, 3.0, cor)

func _atras_elipse(c: Vector2, rx: float, ry: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 25: pts.append(c + Vector2(cos(TAU * i / 24.0) * rx, sin(TAU * i / 24.0) * ry))
	_atras.draw_colored_polygon(pts, cor)

func _atras_anel(c: Vector2, rx: float, ry: float, cor: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33: pts.append(c + Vector2(cos(TAU * i / 32.0) * rx, sin(TAU * i / 32.0) * ry))
	_atras.draw_polyline(pts, cor, w, true)

func _texto_aviso_em(no: CanvasItem, pos: Vector2, texto: String, tam: int = 20) -> void:
	if not EstadoTeste.com_dicas(): return
	var f: Font = UiEstilo.fonte_titulo(800)
	var w: float = f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	no.draw_string_outline(f, pos + Vector2(-w / 2.0, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.08, 0.04, 0.02))
	no.draw_string(f, pos + Vector2(-w / 2.0, 0), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.95, 0.8))

## Cajado de Zeus (por cima do sprite): eletricidade se concentra na ponta na preparação; no golpe, clarão na ponta e
## um arco fino até o raio; na recuperação, faíscas apagando na ponta baixa.
func _zeus_cajado() -> void:
	if derrotado or atual != "raio": return
	if _furioso and fase in [Fase.PREPARANDO, Fase.GOLPE]:  # sobre Zeus: "1/2" → "2/2" até o 2º impacto (a guarda só abre depois)
		var topo := Vector2(0, -320)
		for i in 2:
			var pp := topo + Vector2(-12 + i * 24, 0)
			var aceso: bool = i <= _raios
			var dia := PackedVector2Array([pp + Vector2(0, -8), pp + Vector2(7, 0), pp + Vector2(0, 8), pp + Vector2(-7, 0)])
			_sobre.draw_colored_polygon(dia, Color(COR_MARCA_2 if i == 1 else COR_MARCA, 0.95) if aceso else Color(0, 0, 0, 0.5))
			_sobre.draw_polyline(dia + PackedVector2Array([dia[0]]), Color(1, 1, 1, 0.85), 1.5, true)
	var pt := _ponta_cajado_zeus()
	var cor: Color = COR_MARCA_2 if _raios == 1 else COR_MARCA
	var rng := RandomNumberGenerator.new(); rng.seed = int(_t * 24.0)
	if fase == Fase.PREPARANDO:
		var k: float = clampf(1.0 - tempo / maxf(preparacao if _raios == 0 else preparacao_segundo_raio, 0.01), 0.0, 1.0)
		var rb: float = 5.0 + 16.0 * k
		_sobre.draw_circle(pt, rb * 2.2, Color(cor, 0.12 * k))
		_sobre.draw_circle(pt, rb, Color(cor, 0.45 + 0.3 * k))
		_sobre.draw_circle(pt, rb * 0.45, Color(1, 1, 1, 0.9))
		for i in int(2 + 6 * k):  # arcos curtos estalando em volta da ponta
			var a: float = rng.randf() * TAU; var l: float = rng.randf_range(12, 22 + 26 * k)
			var fim := pt + Vector2(cos(a), sin(a)) * l
			var meio := pt.lerp(fim, 0.5) + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
			_sobre.draw_polyline(PackedVector2Array([pt, meio, fim]), Color(cor.lerp(Color.WHITE, 0.5), 0.9), 2.0, true)
		if k > 0.5:  # fio subindo para as nuvens: a carga vem do céu
			var topo := pt + Vector2(rng.randf_range(-30, 30), -160)
			_sobre.draw_polyline(_raio_caminho(topo, pt, int(_t * 24.0), 5, 10.0), Color(cor, 0.4 * (k - 0.5) * 2.0), 2.0, true)
	elif fase == Fase.GOLPE:
		var sub: float = clampf((duracao_golpe - tempo) / maxf(duracao_golpe, 0.01), 0.0, 1.0)
		_sobre.draw_circle(pt, 14.0 * (1.0 - sub), Color(1, 1, 0.95, 0.6 * (1.0 - sub)))
		var alvo_topo := Vector2(alvo_raio.x - global_position.x, -330)
		_sobre.draw_polyline(_raio_caminho(pt, alvo_topo, _semente_raio + 3, 6, 14.0), Color(cor, 0.55 * (1.0 - sub)), 2.5, true)
	elif fase == Fase.RECUPERANDO:
		var dec: float = recuperacao - tempo
		var f: float = clampf(1.0 - dec / 0.7, 0.0, 1.0)
		for i in int(1 + 5 * f):
			var a: float = rng.randf() * TAU
			_sobre.draw_circle(pt + Vector2(cos(a), sin(a)) * rng.randf_range(4, 14), 1.6, Color(1, 0.95, 0.75, 0.8 * f))

## --- Zeus: varrida e descarga ---
const ZEUS_OMBRO := Vector2(6, -150)
const VARRIDA_R := 128.0
const VARRIDA_AVISO_MIN := 0.85
const VARRIDA_A0 := -2.3   # cajado erguido atrás da cabeça (ângulo a partir da frente)
const VARRIDA_A1 := 0.55   # cajado à frente, perto do chão

func _k_fase() -> float:
	if fase == Fase.PREPARANDO: return clampf(1.0 - tempo / maxf(_dur(0), 0.01), 0.0, 1.0)
	if fase == Fase.GOLPE: return clampf(1.0 - tempo / maxf(_dur(1), 0.01), 0.0, 1.0)
	return 1.0

func _arco_varrida(a0: float, a1: float, raio: float, n: int = 18) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n + 1:
		var a: float = lerpf(a0, a1, float(i) / n)
		pts.append(_lx(ZEUS_OMBRO) + Vector2(cos(a) * lado, sin(a)) * raio)
	return pts

## Por cima do sprite: o arco que o cajado vai percorrer (varrida) / a ponta carregando e o raio rente ao chão (descarga).
func _zeus_novos() -> void:
	if derrotado or fase == Fase.ESPERA: return
	var k := _k_fase(); var pulso: float = 0.5 + 0.5 * sin(_t * 20.0)
	var dourado := Color(1.0, 0.86, 0.45)
	if atual == "varrida":
		if fase == Fase.PREPARANDO:   # o caminho do arco aparece e engrossa: de trás da cabeça até o chão à frente
			var arco := _arco_varrida(VARRIDA_A0, VARRIDA_A1, VARRIDA_R)
			_sobre.draw_polyline(arco, Color(0, 0, 0, 0.3 * k), 12.0 + 6.0 * k, true)
			_sobre.draw_polyline(arco, Color(dourado, 0.18 + 0.5 * k), 4.0 + 6.0 * k, true)
			var fim: Vector2 = arco[arco.size() - 1]
			_sobre.draw_colored_polygon(PackedVector2Array([fim + Vector2(lado * 14, 4), fim + Vector2(-lado * 6, -12), fim + Vector2(-lado * 8, 12)]), Color(dourado, 0.3 + 0.6 * k))   # ponta de seta: o sentido
		elif fase == Fase.GOLPE:   # o rastro do cajado varre o arco
			var a := lerpf(VARRIDA_A0, VARRIDA_A1, minf(k * 1.4, 1.0))
			var rastro := _arco_varrida(maxf(VARRIDA_A0, a - 1.6), a, VARRIDA_R)
			_sobre.draw_polyline(rastro, Color(1, 0.95, 0.7, 0.35), 26.0, true)
			_sobre.draw_polyline(rastro, Color(1, 1, 0.95, 0.9), 7.0, true)
		elif fase == Fase.RECUPERANDO:
			pass
	elif atual == "descarga":
		var pt := _lx(ZEUS_PONTA_GOLPE)
		var cor := COR_MARCA
		var rng := RandomNumberGenerator.new(); rng.seed = int(_t * 24.0)
		if fase == Fase.PREPARANDO:   # a ponta carrega: bola crescendo e arcos curtos estalando
			var rb: float = 4.0 + 18.0 * k
			_sobre.draw_circle(pt, rb * 2.3, Color(cor, 0.14 * k))
			_sobre.draw_circle(pt, rb, Color(cor, 0.5 + 0.3 * k))
			_sobre.draw_circle(pt, rb * 0.45, Color(1, 1, 1, 0.9))
			for i in int(2 + 7 * k):
				var a: float = rng.randf() * TAU; var l: float = rng.randf_range(10, 20 + 24 * k)
				var fim := pt + Vector2(cos(a), sin(a)) * l
				_sobre.draw_polyline(PackedVector2Array([pt, pt.lerp(fim, 0.5) + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6)), fim]), Color(cor.lerp(Color.WHITE, 0.5), 0.9), 2.0, true)
		elif fase == Fase.GOLPE:   # clarão na ponta (o raio pela faixa é desenhado atrás dos personagens)
			_sobre.draw_circle(pt, 16.0 * (1.0 - k), Color(1, 1, 0.95, 0.7 * (1.0 - k)))

## Atrás dos personagens: o alcance da varrida no chão (só a área que fere).
func _alcance_varrida() -> void:
	if fase == Fase.ESPERA or fase == Fase.RECUPERANDO: return
	var z := _zona_golpe(); var k := _k_fase()
	var cx: float = z.position.x + z.size.x / 2.0
	_atras_elipse(Vector2(cx, 0), z.size.x / 2.0, 9.0, Color(1.0, 0.86, 0.45, 0.1 + 0.25 * k))
	_atras_anel(Vector2(cx, 0), z.size.x / 2.0, 9.0, Color(1.0, 0.95, 0.75, 0.3 + 0.5 * k), 2.0)

## Atrás dos personagens: a faixa baixa da descarga, na direção fixada, e a rota por cima (setas de pulo).
func _faixa_descarga() -> void:
	if fase == Fase.ESPERA or fase == Fase.RECUPERANDO: return
	var z := _zona_golpe(); var k := _k_fase()
	var pulso: float = 0.5 + 0.5 * sin(_t * 18.0)
	var ativo: bool = fase == Fase.GOLPE
	var a: float = 1.0 if ativo else (0.2 + 0.3 * k)
	_atras.draw_rect(z.grow(3), Color(0.02, 0.04, 0.1, 0.22 + 0.2 * k))   # fundo escuro: a faixa lê sobre o piso claro
	_atras.draw_rect(z, Color(COR_MARCA, a * (0.35 if ativo else 0.8)))
	for yy in [z.position.y, z.end.y]:
		_atras.draw_line(Vector2(z.position.x, yy), Vector2(z.end.x, yy), Color(0, 0, 0, 0.45), 5.0)
		_atras.draw_line(Vector2(z.position.x, yy), Vector2(z.end.x, yy), Color(COR_MARCA.lerp(Color.WHITE, 0.5), 0.5 + 0.5 * k * (0.7 + 0.3 * pulso)), 2.5)
	if ativo:   # o raio desce da ponta do cajado e corre rente ao chão pela faixa
		var pt := _lx(ZEUS_PONTA_GOLPE); var y := -ALTURA_DESCARGA
		var aa: float = 1.0 if k < 0.6 else clampf(1.0 - (k - 0.6) / 0.4, 0.0, 1.0)
		var caminho := _raio_caminho(pt, Vector2(lado * 70.0, y), _semente_raio, 3, 6.0)
		caminho.append_array(_raio_lateral(Vector2(lado * 70.0, y), Vector2(lado * 1240.0, y), _semente_raio + 1, 30, 10.0))
		_traco_eletrico(caminho, aa, 8.0, COR_MARCA)
	if not ativo:
		for i in 12:   # setas correndo na direção do disparo
			var f: float = fmod(i / 12.0 + _t * 0.6, 1.0)
			var x: float = (z.position.x + f * z.size.x) if lado > 0 else (z.end.x - f * z.size.x)
			var c := Vector2(x, z.get_center().y)
			_atras.draw_polyline(PackedVector2Array([c + Vector2(-lado * 8, -10), c + Vector2(lado * 4, 0), c + Vector2(-lado * 8, 10)]), Color(1, 1, 1, (0.45 + 0.5 * k) * (1.0 - f * 0.5)), 3.5, true)
		for i in 6:   # a rota de esquiva: por cima da faixa
			var x2: float = lado * (150.0 + i * 170.0)
			var c2 := Vector2(x2, z.position.y - 26.0 - 4.0 * pulso)
			_atras.draw_polyline(PackedVector2Array([c2 + Vector2(-10, 7), c2 + Vector2(0, -5), c2 + Vector2(10, 7)]), Color(0, 0, 0, 0.4), 6.0, true)
			_atras.draw_polyline(PackedVector2Array([c2 + Vector2(-10, 7), c2 + Vector2(0, -5), c2 + Vector2(10, 7)]), Color(1, 0.97, 0.85, 0.45 + 0.5 * k), 3.0, true)
		_texto_aviso_em(_atras, Vector2(lado * 230.0, z.position.y - 52.0), "PULE!")

func _corrente(base: Vector2, altura: float, cor: Color, semente: int) -> void:
	if altura < 4.0: return
	var passo := 19.0; var n: int = int(altura / passo)
	var bal: float = sin(_t * 3.0 + semente) * 3.0
	draw_line(base, base + Vector2(bal, -altura), Color(cor, 0.22 * cor.a), 30.0, true)  # halo
	draw_line(base, base + Vector2(bal, -altura), Color(cor, 0.3 * cor.a), 16.0, true)
	for i in n:
		var c := base + Vector2(bal * float(i) / maxf(n, 1), -passo * (i + 0.5))
		if i % 2 == 0:
			_elipse_linha(c, 7.5, 11.0, Color(0, 0, 0, 0.6 * cor.a), 7.0)
			_elipse_linha(c, 7.5, 11.0, Color(cor.lightened(0.45), cor.a), 3.5)
		else:
			draw_line(c + Vector2(0, -10), c + Vector2(0, 10), Color(0, 0, 0, 0.6 * cor.a), 7.0, true)
			draw_line(c + Vector2(0, -10), c + Vector2(0, 10), Color(cor.lightened(0.45), cor.a), 3.5, true)
	var topo := base + Vector2(bal, -altura)
	draw_colored_polygon(PackedVector2Array([topo + Vector2(-10, 5), topo + Vector2(0, -16), topo + Vector2(10, 5)]), Color(0, 0, 0, 0.6 * cor.a))
	draw_colored_polygon(PackedVector2Array([topo + Vector2(-7, 3), topo + Vector2(0, -12), topo + Vector2(7, 3)]), Color(cor.lightened(0.55), cor.a))  # ponta de gancho

## Contorno legível em qualquer piso (inclusive o vermelho de Ares): halo escuro + traço claro na cor do ataque.
## Preparação da esfera de Afrodite: pétalas espiralam para a crescente erguida e se fundem numa esfera que cresce.
func _desenhar_carga_petalas(c: Vector2, k: float) -> void:
	var cor_p := Color(1, 0.62, 0.8)
	for i in 18:
		var f: float = fmod(i / 18.0 + _t * 0.9, 1.0)  # 0 = longe, 1 = chegou
		var raio: float = 140.0 * (1.0 - f) * (0.4 + 0.6 * (1.0 - k * 0.5))
		var ang: float = i * 2.39 + f * 4.0
		var p := c + Vector2(cos(ang), sin(ang) * 0.75) * raio
		var pet := PackedVector2Array()
		var tam: float = 6.0 * (0.5 + 0.5 * (1.0 - f))
		for a in 9: pet.append(p + Vector2(cos(TAU * a / 8.0) * tam, sin(TAU * a / 8.0) * tam * 0.45).rotated(ang + _t * 3.0))
		draw_colored_polygon(pet, Color(cor_p, minf(k * 1.6, 1.0) * sin(f * PI) * 0.95))
	var r: float = 4.0 + 13.0 * k
	draw_circle(c, r + 14.0, Color(cor_ataque, 0.22 * k))
	draw_circle(c, r + 1.5, Color(0.35, 0.05, 0.22, 0.8 * k))   # contorno escuro: contraste com o fundo rosado
	draw_circle(c, r, Color(cor_ataque, 0.95 * k))
	draw_circle(c, r * 0.5, Color(1, 1, 1, 0.95 * k))
	for i in 4:  # raios girando = energia acumulando
		var v := Vector2.RIGHT.rotated(_t * 4.0 + i * TAU / 4.0)
		draw_line(c + v * (r + 4.0), c + v * (r + 10.0 + 10.0 * k), Color(1, 0.9, 0.96, 0.7 * k), 2.0, true)

## Poeira no chão (estocada): nuvenzinhas que crescem e somem, cor de terra (não parece perigo).
func _poeira(pos: Vector2, n: int) -> void:
	var p := Node2D.new(); p.set_script(load("res://scripts/poeira.gd")); p.global_position = pos; p.set("direcao", -lado); p.set("quantidade", n)
	get_parent().add_child(p)

func _borda(r: Rect2, forca: float) -> void:
	draw_rect(r.grow(1.5), Color(0, 0, 0, 0.55 * forca), false, 6.0)
	draw_rect(r, Color(cor_ataque.lightened(0.55), 0.55 + 0.45 * forca), false, 2.5)

func _borda_elipse(c: Vector2, rx: float, ry: float, forca: float) -> void:
	_elipse_linha(c, rx, ry, Color(0, 0, 0, 0.55 * forca), 7.0)
	_elipse_linha(c, rx, ry, Color(cor_ataque.lightened(0.55), 0.55 + 0.45 * forca), 3.0)

func _elipse_linha(centro: Vector2, rx: float, ry: float, cor: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, cor, w, true)

## Texto centrado pela largura real (nunca corta), com contorno.
func _texto_aviso(pos: Vector2, texto: String, tam: int = 20) -> void:
	if not EstadoTeste.com_dicas(): return  # textos de aviso são dica (Fácil)
	var f: Font = UiEstilo.fonte_titulo(800)
	var w: float = f.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
	var p := pos + Vector2(-w / 2.0, 0)
	draw_string_outline(f, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, 6, Color(0.08, 0.04, 0.02))
	draw_string(f, p, texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(1, 0.95, 0.8))

## Seta horizontal (direção para onde ir).
func _seta(c: Vector2, d: float, cor: Color, tam: float = 18.0) -> void:
	if not EstadoTeste.com_dicas(): return
	draw_colored_polygon(PackedVector2Array([c + Vector2(d * tam, 0), c + Vector2(-d * tam * 0.2, -tam * 0.8), c + Vector2(-d * tam * 0.2, tam * 0.8)]), cor)
	draw_line(c - Vector2(d * tam * 1.1, 0), c, cor, tam * 0.55)

## Seta para cima + "PULE!" (ataques rentes ao chão).
func _seta_pular(pos: Vector2, k: float) -> void:
	if not EstadoTeste.com_dicas(): return
	var c := Color(1, 0.95, 0.8, 0.4 + 0.6 * k)
	draw_colored_polygon(PackedVector2Array([pos + Vector2(0, -16), pos + Vector2(12, 0), pos + Vector2(-12, 0)]), c)
	draw_rect(Rect2(pos.x - 4, pos.y, 8, 14), c)
	_texto_aviso(pos + Vector2(0, -24), "PULE!")

func _elipse(centro: Vector2, rx: float, ry: float, cor: Color, cheia: bool) -> void:
	var pts := PackedVector2Array()
	for i in 33:
		var a := TAU * i / 32.0
		pts.append(centro + Vector2(cos(a) * rx, sin(a) * ry))
	if cheia: draw_colored_polygon(pts, cor)
	else: draw_polyline(pts, cor, 3.0, true)

static func desenhar_abertura(no: CanvasItem, topo: Vector2, restante: float, t: float) -> void:
	if not EstadoTeste.com_dicas(): return  # "ATAQUE!" (janela de contra-ataque) só no Fácil
	var p: float = 0.5 + 0.5 * sin(t * 14.0)
	var c := topo + Vector2(0, -18)
	var r: float = 11.0 + 3.0 * p
	var los := PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)])
	no.draw_colored_polygon(los, Color(1, 0.85, 0.3, 0.75 + 0.25 * p))
	los.append(los[0]); no.draw_polyline(los, Color(0.15, 0.08, 0.02), 2.0, true)
	var f: Font = UiEstilo.fonte_titulo(800)
	no.draw_string_outline(f, c + Vector2(-40, -20), "ATAQUE!", HORIZONTAL_ALIGNMENT_CENTER, 80, 17, 5, Color(0.1, 0.05, 0.0))
	no.draw_string(f, c + Vector2(-40, -20), "ATAQUE!", HORIZONTAL_ALIGNMENT_CENTER, 80, 17, Color(1, 0.88, 0.4))
	no.draw_rect(Rect2(c.x - 34, c.y + 20, 68, 5), Color(0.08, 0.06, 0.05, 0.9))
	no.draw_rect(Rect2(c.x - 34, c.y + 20, 68 * clampf(restante, 0.0, 1.0), 5), Color(1, 0.85, 0.3))

## --- Desintegração na morte (decorativa: sem contorno branco nem pulso de aviso) ---
func _iniciar_desfazer() -> void:
	var el: Array = ELEMENTOS[desintegracao]
	var m := sprite.material as ShaderMaterial
	m.set_shader_parameter("cor_desfazer", el[0]); m.set_shader_parameter("sentido", el[1])
	_fx = Node2D.new(); _fx.z_index = 2; add_child(_fx); _fx.draw.connect(_desenhar_desfazer)
	var tw := create_tween()
	tw.tween_interval(el[2])
	tw.tween_callback(_som_desfazer)
	tw.tween_property(self, "_desfaz", 1.0, el[3]).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

func _som_desfazer() -> void:
	var som: Dictionary = {"hades": ["correntes_afundar", -8.0], "poseidon": ["onda_quebrar", -6.0], "zeus": ["raio_dissipar", -4.0], "ares": ["projetil_impacto", -10.0], "afrodite": ["selo_absorver", -14.0]}
	Audio.tocar(som[desintegracao][0], som[desintegracao][1])

func _corpo() -> Rect2:
	var tex: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	var h: float = (tex.get_height() if tex else 256.0) * escala
	return Rect2(-h * 0.2, -h * 0.82, h * 0.4, h * 0.8)

func _atualizar_desfazer(dt: float) -> void:
	if _fx == null: return
	(sprite.material as ShaderMaterial).set_shader_parameter("desfazer", _desfaz)
	if _desfaz >= 0.999: sprite.visible = false
	var r := _corpo(); var sent: float = ELEMENTOS[desintegracao][1]
	if _desfaz > 0.0 and _desfaz < 1.0:
		for i in 3:  # nasce na frente que avança (ou espalhado, para Zeus)
			var fy: float = _desfaz if sent > 0.5 else (1.0 - _desfaz if sent < -0.5 else randf())
			var p := Vector2(r.position.x + randf() * r.size.x, r.end.y - fy * r.size.y + randf_range(-10, 10))
			match desintegracao:
				"afrodite": _fxp.append([p, Vector2(randf_range(-30, 30), randf_range(-90, -40)), 1.0, randf_range(5, 9), 0 if randf() < 0.6 else 1])
				"ares": _fxp.append([p, Vector2(randf_range(-25, 25), randf_range(-120, -50)), 1.0, randf_range(1.5, 3.5), 0 if randf() < 0.6 else 1])
				"hades": if randf() < 0.7: _fxp.append([p, Vector2(randf_range(-20, 20), randf_range(-60, -25)), 1.0, randf_range(6, 12), 0])
				"poseidon": _fxp.append([p, Vector2(randf_range(-70, 70), randf_range(-60, 20)), 1.0, randf_range(2, 4.5), 0])
				"zeus": _fxp.append([p, Vector2.from_angle(randf() * TAU) * randf_range(60, 220), 0.6, randf_range(1.5, 3), 0])
	for f in _fxp:
		var grav: float = {"poseidon": 900.0, "zeus": 0.0, "ares": -40.0, "hades": -10.0, "afrodite": -20.0}[desintegracao]
		f[1].y += grav * dt; f[1] *= 1.0 - (0.4 if desintegracao == "poseidon" else 1.2) * dt
		f[0] += f[1] * dt; f[2] -= dt * (0.9 if desintegracao != "zeus" else 1.8)
		if desintegracao == "afrodite": f[0].x += sin(f[2] * 9.0 + f[3]) * 30.0 * dt
		if desintegracao == "hades": f[3] += 12.0 * dt; f[0].x += sin(f[2] * 5.0 + f[3]) * 12.0 * dt
		if desintegracao == "poseidon" and f[0].y > 0.0 and f[1].y > 0.0:  # bate no chão e espirra baixinho
			f[0].y = 0.0; f[1] = Vector2(f[1].x * 0.6, -f[1].y * 0.25); f[3] *= 0.7
	_fxp = _fxp.filter(func(f): return f[2] > 0.0)
	_fx.queue_redraw()

func _desenhar_desfazer() -> void:
	var cor: Color = ELEMENTOS[desintegracao][0]
	for f in _fxp:
		var a: float = clampf(f[2], 0.0, 1.0)
		match desintegracao:
			"afrodite":
				if f[4] == 0: _coracao(f[0], f[3], Color(1.0, 0.45 + 0.2 * a, 0.65, 0.9 * a))
				else: _fx.draw_set_transform(f[0], f[2] * 4.0, Vector2(1, 0.5)); _fx.draw_circle(Vector2.ZERO, f[3] * 0.7, Color(1, 0.75, 0.85, 0.85 * a)); _fx.draw_set_transform(Vector2.ZERO)
			"ares":
				if f[4] == 0: _fx.draw_circle(f[0], f[3], Color(1.0, 0.55 + 0.3 * a, 0.2, a))
				else: _fx.draw_rect(Rect2(f[0], Vector2(f[3] * 1.6, f[3])), Color(0.18, 0.15, 0.14, 0.8 * a))
			"hades": _fx.draw_circle(f[0], f[3], Color(0.45, 0.9, 0.7, 0.09 * a)); _fx.draw_circle(f[0], f[3] * 0.45, Color(0.6, 1.0, 0.8, 0.1 * a))
			"poseidon":
				_fx.draw_circle(f[0], f[3], Color(0.3, 0.65, 0.98, 0.85 * a)); _fx.draw_circle(f[0] + Vector2(-0.8, -1), f[3] * 0.45, Color(1, 1, 1, 0.8 * a))
			"zeus":
				_fx.draw_line(f[0], f[0] - f[1] * 0.04, Color(0.85, 0.95, 1.0, a), f[3], true)
	if desintegracao == "zeus" and _desfaz > 0.0 and _desfaz < 1.0:  # arcos curtos atravessando o que resta do corpo
		var r := _corpo()
		for i in 2:
			var a0 := Vector2(r.position.x + randf() * r.size.x, r.position.y + randf() * r.size.y)
			var pts := PackedVector2Array([a0])
			for k in 4: pts.append(pts[-1] + Vector2(randf_range(-18, 18), randf_range(-18, 18)))
			_fx.draw_polyline(pts, Color(0.85, 0.95, 1.0, 0.8 * (1.0 - _desfaz)), 2.0, true)

func _coracao(c: Vector2, t: float, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 20:
		var a: float = TAU * i / 20.0
		pts.append(c + Vector2(16.0 * pow(sin(a), 3), -(13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a))) * t / 16.0)
	_fx.draw_colored_polygon(pts, cor)

## Difícil (só os deuses): aviso ~30% mais curto, recuperação e intervalo menores, um pouco mais de velocidade e
## golpes (corpo, projétil, onda, raio) tirando 2 de vida.
func aplicar_dificil() -> void:
	preparacao *= 0.7; preparacao_segundo_raio *= 0.75
	_fator_tempo = [0.7, 1.0, 0.85]
	recuperacao *= 0.85; intervalo *= 0.75; velocidade *= 1.15
	dano = 2
