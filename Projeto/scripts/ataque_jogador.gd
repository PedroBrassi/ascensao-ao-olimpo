extends Node2D
## Ataque provisório do jogador: um comando, um golpe, com direção fixa.
enum Fase { PRONTO, PREPARANDO, GOLPE, RECUPERANDO }
@export var preparacao: float = 0.1
@export var duracao: float = 0.12
@export var recuperacao: float = 0.35
@export var dano: int = 1
var fase: Fase = Fase.PRONTO
var tempo_restante: float = 0.0
var lado: float = 1.0
var golpes: int = 0
var acertos: int = 0
var _atingidos: Dictionary = {}
## Resultado do golpe (para o efeito visual): "" (ainda no ar), "vazio", "bloqueio", "acerto".
var resultado: String = ""
var _efeito: float = 9.0        # tempo desde o resultado
var _ponto: Vector2 = Vector2.ZERO  # ponto de contato (local)
var _rastro: Array = []         # últimas posições da ponta da lâmina (local)
const OMBRO := Vector2(6, -112)    # centro do arco da lâmina (medido nos quadros de "atacar", escala 0,78)
const RAIO_LAMINA := 78.0
@onready var jogador = get_parent()
@onready var zona: Area2D = $Zona

func _ready() -> void:
	z_index = 2  # rastro e efeitos por cima do inimigo atingido

func _physics_process(delta: float) -> void:
	if jogador.derrotado:
		fase = Fase.PRONTO
		queue_redraw()
		return
	if fase == Fase.PRONTO:
		if Input.is_action_just_pressed("atacar") and not (jogador.has_node("Escudo") and jogador.get_node("Escudo").erguido()):  # escudo erguido: sem golpe
			var input_x: float = Input.get_axis("mover_esquerda", "mover_direita")
			lado = signf(input_x) if input_x != 0 else signf(jogador.get_node("Visual").scale.x)
			zona.position.x = 80.0 * lado
			jogador.get_node("Visual").scale.x = lado
			_atingidos.clear()
			golpes += 1
			resultado = ""; _rastro.clear(); _efeito = 9.0
			fase = Fase.PREPARANDO
			tempo_restante = preparacao
	else:
		tempo_restante -= delta
		if tempo_restante <= 0.00001:
			match fase:
				Fase.PREPARANDO:
					fase = Fase.GOLPE
					tempo_restante = duracao
					Audio.tocar("espada_golpe", -3.0)  # o corte soa no começo da janela de acerto (pose de contato)
				Fase.GOLPE:
					fase = Fase.RECUPERANDO
					tempo_restante = recuperacao
					if resultado == "": resultado = "vazio"; _efeito = 0.0; _ponto = _ponta(1.0)
				Fase.RECUPERANDO:
					fase = Fase.PRONTO
		if fase == Fase.GOLPE:
			for corpo in zona.get_overlapping_bodies():
				if not is_instance_valid(corpo) or corpo.is_queued_for_deletion():
					continue
				if not corpo.is_in_group(&"inimigos") or not corpo.has_method("receber_dano"):
					continue
				var id: int = corpo.get_instance_id()
				if _atingidos.has(id):
					continue
				_atingidos[id] = true
				var bloq0 = corpo.get("bloqueios_total")
				var contato := Vector2(lado * clampf(absf(corpo.global_position.x - jogador.global_position.x) - 26.0, 40.0, 120.0), -104.0)
				if corpo.receber_dano(dano):
					acertos += 1
					Audio.tocar("acerto")
					resultado = "acerto"; _efeito = 0.0; _ponto = contato
				elif bloq0 != null and corpo.get("bloqueios_total") != bloq0:
					resultado = "bloqueio"; _efeito = 0.0; _ponto = contato
	_efeito += delta
	if fase in [Fase.PREPARANDO, Fase.GOLPE] or (fase == Fase.RECUPERANDO and recuperacao - tempo_restante < 0.06):
		_rastro.append(_ponta(_progresso()))
		if _rastro.size() > 6: _rastro.pop_front()
	elif not _rastro.is_empty(): _rastro.pop_front()
	queue_redraw()

## Progresso do arco da lâmina: 0 = erguida atrás (fim do preparo), 1 = à frente (contato).
func _progresso() -> float:
	match fase:
		Fase.PREPARANDO: return 0.55 * (1.0 - tempo_restante / maxf(preparacao, 0.001))
		Fase.GOLPE: return 0.55 + 0.45 * (1.0 - tempo_restante / maxf(duracao, 0.001))
	return 1.0

func _ponta(p: float) -> Vector2:
	var a: float = lerpf(-PI * 0.62, -PI * 0.12, p)  # do alto (atrás da cabeça) até a frente, pouco acima do ombro
	return Vector2(lado * (OMBRO.x + cos(a) * RAIO_LAMINA), OMBRO.y + sin(a) * RAIO_LAMINA)

func _draw() -> void:
	# rastro curto e discreto da ponta da lâmina (a cor muda com o resultado)
	if _rastro.size() > 1:
		var cor := Color(0.85, 0.93, 1.0)
		if resultado == "bloqueio": cor = Color(1.0, 0.8, 0.45)
		elif resultado == "acerto": cor = Color(1.0, 0.95, 0.8)
		for i in range(1, _rastro.size()):
			var f: float = float(i) / (_rastro.size() - 1)
			draw_line(_rastro[i - 1], _rastro[i], Color(cor, 0.15 + 0.5 * f), 1.5 + 4.5 * f, true)
	var e: float = _efeito
	match resultado:
		"vazio":  # só o ar cortado: um fio claro que some (sem brilho, sem partículas)
			if e < 0.18:
				var f: float = 1.0 - e / 0.18
				draw_arc(OMBRO * Vector2(lado, 1), RAIO_LAMINA + 6.0, -PI * 0.42 if lado > 0 else -PI * 0.58, -PI * 0.08 if lado > 0 else -PI * 0.92, 10, Color(0.9, 0.95, 1.0, 0.35 * f), 2.0, true)
		"bloqueio":  # metal no metal: estrela laranja, faíscas em leque voltando para o herói
			if e < 0.28:
				var f: float = 1.0 - e / 0.28
				var rng := RandomNumberGenerator.new(); rng.seed = golpes * 31
				for i in 9:
					var ang: float = PI + rng.randf_range(-1.0, 1.0) if lado > 0 else rng.randf_range(-1.0, 1.0)
					var v: float = rng.randf_range(40, 95)
					var q := _ponto + Vector2(cos(ang), sin(ang)) * v * (1.0 - f * 0.6) + Vector2(0, 60.0 * e * e * 10.0)
					draw_line(q, q - Vector2(cos(ang), sin(ang)) * 9.0 * f, Color(1.0, 0.85, 0.4, f), 2.0, true)
				for k in 4:
					var a: float = k * PI / 4.0 + 0.3
					draw_line(_ponto - Vector2(cos(a), sin(a)) * 14.0 * f, _ponto + Vector2(cos(a), sin(a)) * 14.0 * f, Color(1, 0.95, 0.75, f), 2.5, true)
				draw_circle(_ponto, 6.0 * f, Color(1, 1, 0.9, f))
		"acerto":  # impacto localizado: corte diagonal branco + anel quente que abre
			if e < 0.24:
				var f: float = 1.0 - e / 0.24
				var d := Vector2(lado * 0.7, -0.7).normalized()
				draw_line(_ponto - d * 34.0, _ponto + d * 34.0, Color(0.2, 0.05, 0.02, 0.5 * f), 7.0, true)
				draw_line(_ponto - d * 34.0, _ponto + d * 34.0, Color(1, 1, 0.95, f), 3.5, true)
				draw_arc(_ponto, 10.0 + 34.0 * (1.0 - f), 0, TAU, 20, Color(1.0, 0.7, 0.3, 0.8 * f), 3.0, true)
				for k in 6:
					var a: float = k * TAU / 6.0
					draw_line(_ponto + Vector2(cos(a), sin(a)) * (12.0 + 26.0 * (1.0 - f)), _ponto + Vector2(cos(a), sin(a)) * (20.0 + 34.0 * (1.0 - f)), Color(1, 0.9, 0.6, f), 2.0, true)
	return
	# (efeito antigo: arco + linha formavam um "T" sobre o sprite)
	if fase == Fase.PREPARANDO:
		draw_arc(Vector2(0, -73), 48, -0.9 if lado > 0 else PI - 0.9, 0.9 if lado > 0 else PI + 0.9, 20, Color(0.6, 0.85, 1, 0.7), 3, true)
	elif fase == Fase.GOLPE:
		draw_arc(Vector2(50 * lado, -73), 84, -0.55 if lado > 0 else PI - 0.55, 0.55 if lado > 0 else PI + 0.55, 28, Color(0.65, 0.9, 1, 0.9), 7, true)
		draw_line(Vector2(lado * 22, -73), Vector2(lado * 140, -73), Color(1, 1, 0.85), 4, true)
