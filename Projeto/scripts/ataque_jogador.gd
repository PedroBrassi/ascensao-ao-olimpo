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
@onready var jogador = get_parent()
@onready var zona: Area2D = $Zona

func _physics_process(delta: float) -> void:
	if jogador.derrotado:
		fase = Fase.PRONTO
		queue_redraw()
		return
	if fase == Fase.PRONTO:
		if Input.is_action_just_pressed("atacar"):
			var input_x: float = Input.get_axis("mover_esquerda", "mover_direita")
			lado = signf(input_x) if input_x != 0 else signf(jogador.get_node("Visual").scale.x)
			zona.position.x = 80.0 * lado
			jogador.get_node("Visual").scale.x = lado
			_atingidos.clear()
			golpes += 1
			Audio.tocar("espada_golpe", -3.0)
			fase = Fase.PREPARANDO
			tempo_restante = preparacao
	else:
		tempo_restante -= delta
		if tempo_restante <= 0.00001:
			match fase:
				Fase.PREPARANDO:
					fase = Fase.GOLPE
					tempo_restante = duracao
				Fase.GOLPE:
					fase = Fase.RECUPERANDO
					tempo_restante = recuperacao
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
				if corpo.receber_dano(dano):
					acertos += 1
					Audio.tocar("acerto")
	queue_redraw()

func _draw() -> void:
	return  # o golpe é mostrado só pela espada (o arco e a linha formavam um "T" sobre o sprite)
	if fase == Fase.PREPARANDO:
		draw_arc(Vector2(0, -73), 48, -0.9 if lado > 0 else PI - 0.9, 0.9 if lado > 0 else PI + 0.9, 20, Color(0.6, 0.85, 1, 0.7), 3, true)
	elif fase == Fase.GOLPE:
		draw_arc(Vector2(50 * lado, -73), 84, -0.55 if lado > 0 else PI - 0.55, 0.55 if lado > 0 else PI + 0.55, 28, Color(0.65, 0.9, 1, 0.9), 7, true)
		draw_line(Vector2(lado * 22, -73), Vector2(lado * 140, -73), Color(1, 1, 0.85), 4, true)
