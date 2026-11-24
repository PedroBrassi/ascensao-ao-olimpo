extends Node2D
## Golpe provisório desenhado em código, sem modificar os sprites aprovados.

enum Fase { PRONTO, PREPARANDO, GOLPE, RECUPERANDO }
@export var habilitado: bool = true
@export var alcance_inicio: float = 110.0
@export var preparacao: float = 0.65
@export var duracao_golpe: float = 0.15
@export var recuperacao: float = 1.1
@export var dano: int = 1

var fase: Fase = Fase.PRONTO
var tempo_restante: float = 0.0
var lado_golpe: float = 1.0
var golpes_iniciados: int = 0
var acertos: int = 0
var _atingidos: Dictionary = {}
var ocupado: bool:
	get:
		return habilitado and fase != Fase.PRONTO

@onready var inimigo = get_parent()
@onready var zona: Area2D = $ZonaGolpe

func _physics_process(delta: float) -> void:
	if not habilitado:
		fase = Fase.PRONTO
		queue_redraw()
		return
	if fase == Fase.PRONTO:
		_tentar_iniciar()
	else:
		tempo_restante = maxf(tempo_restante - delta, 0.0)
		if tempo_restante <= 0.00001:
			match fase:
				Fase.PREPARANDO:
					fase = Fase.GOLPE
					tempo_restante = duracao_golpe
				Fase.GOLPE:
					fase = Fase.RECUPERANDO
					tempo_restante = recuperacao
				Fase.RECUPERANDO:
					fase = Fase.PRONTO
		if fase == Fase.GOLPE:
			_aplicar_golpe()
	queue_redraw()

func _tentar_iniciar() -> void:
	if not inimigo.is_on_floor() or not inimigo.em_alerta:
		return
	var alvo: Node2D = inimigo.deteccao.alvo
	if not is_instance_valid(alvo) or alvo.is_queued_for_deletion():
		return
	if not alvo.has_method("receber_dano") or not alvo.is_in_group(&"jogador"):
		return
	var dx: float = alvo.global_position.x - inimigo.global_position.x
	if absf(dx) > alcance_inicio or absf(alvo.global_position.y - inimigo.global_position.y) > 36.0:
		return
	lado_golpe = signf(dx) if absf(dx) > 4.0 else inimigo._direcao_alerta
	zona.position = Vector2(lado_golpe * 75.0, -25.0)
	_atingidos.clear()
	golpes_iniciados += 1
	fase = Fase.PREPARANDO
	tempo_restante = preparacao

func _aplicar_golpe() -> void:
	for corpo in zona.get_overlapping_bodies():
		if not is_instance_valid(corpo) or corpo.is_queued_for_deletion():
			continue
		if not corpo.is_in_group(&"jogador") or not corpo.has_method("receber_dano"):
			continue
		var id: int = corpo.get_instance_id()
		if _atingidos.has(id):
			continue
		_atingidos[id] = true
		if corpo.receber_dano(dano):
			acertos += 1

func nome_estado() -> String:
	match fase:
		Fase.PREPARANDO: return "PREPARANDO GOLPE"
		Fase.GOLPE: return "GOLPE DAS RAÍZES"
		Fase.RECUPERANDO: return "RECUPERANDO"
	return "PRONTO"

func interromper() -> void:
	if not habilitado:
		return
	var restante: float = tempo_restante if fase == Fase.RECUPERANDO else 0.0
	fase = Fase.RECUPERANDO
	tempo_restante = maxf(restante, 0.6)
	queue_redraw()

func _draw() -> void:
	if not ocupado:
		return
	var retangulo := Rect2(20 if lado_golpe > 0 else -130, -50, 110, 50)
	if fase == Fase.PREPARANDO:
		var pulso: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.018)
		draw_rect(retangulo, Color(1, 0.55, 0.1, 0.22 + 0.12 * pulso))
		# faixa forte no chão: contrasta com o mármore claro do Jardim
		var faixa := Rect2(retangulo.position.x, -7, retangulo.size.x, 12)
		draw_rect(faixa.grow(2), Color(0.25, 0.08, 0.02, 0.85)); draw_rect(faixa, Color(1, 0.5, 0.08, 0.9))
		draw_rect(retangulo, Color(1, 0.6, 0.15, 0.95), false, 3)
		draw_rect(Rect2(-40, -171, 80, 6), Color(0.1, 0.08, 0.06, 0.9))
		draw_rect(Rect2(-40, -171, 80 * (1.0 - tempo_restante / maxf(preparacao, 0.01)), 6), Color(1, 0.7, 0.2))
	elif fase == Fase.GOLPE:
		draw_rect(retangulo, Color(1, 0.3, 0.12, 0.16))
		var raiz := PackedVector2Array([Vector2(20 * lado_golpe, -4), Vector2(50 * lado_golpe, -22), Vector2(82 * lado_golpe, -9), Vector2(130 * lado_golpe, -25)])
		draw_polyline(raiz, Color(0.34, 0.18, 0.08), 12, true)
		draw_polyline(raiz, Color(0.82, 0.6, 0.27), 5, true)
		for x in [55.0, 90.0, 120.0]:
			draw_colored_polygon(PackedVector2Array([Vector2((x - 8) * lado_golpe, -12), Vector2(x * lado_golpe, -49), Vector2((x + 8) * lado_golpe, -12)]), Color(0.62, 0.4, 0.17))
	else:  # recuperação = abertura para contra-atacar
		preload("res://scripts/chefe.gd").desenhar_abertura(self, Vector2(0, -160), tempo_restante / maxf(recuperacao, 0.01), Time.get_ticks_msec() / 1000.0)
