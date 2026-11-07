extends Area2D
## Percepção por proximidade, independente da patrulha e sem combate.
## O raio mede a partir do centro desta Area2D até a colisão do jogador.

signal entrou_em_alerta(jogador: Node2D)
signal saiu_de_alerta

@export_range(32.0, 500.0, 1.0) var raio: float = 180.0
@export var mostrar_area: bool = true:
	set(valor):
		mostrar_area = valor
		queue_redraw()

var alvo: Node2D = null
var alerta: bool = false
var _id_alvo: int = 0

func _ready() -> void:
	# Cada instância recebe sua própria forma, sem mudar recursos compartilhados.
	var forma := CircleShape2D.new()
	forma.radius = raio
	$Colisao.shape = forma
	queue_redraw()

func _physics_process(_delta: float) -> void:
	var novo_alvo: Node2D = null
	var menor_distancia: float = INF
	for corpo in get_overlapping_bodies():
		if not is_instance_valid(corpo) or corpo.is_queued_for_deletion():
			continue
		if not corpo.is_in_group(&"jogador"):
			continue
		# Mantém o alvo atual enquanto ele estiver presente.
		if corpo.get_instance_id() == _id_alvo:
			novo_alvo = corpo
			break
		var distancia: float = global_position.distance_squared_to(corpo.global_position)
		if distancia < menor_distancia:
			menor_distancia = distancia
			novo_alvo = corpo
	var novo_id: int = novo_alvo.get_instance_id() if is_instance_valid(novo_alvo) else 0
	if novo_id == _id_alvo:
		return
	var estava_alerta: bool = alerta
	alvo = novo_alvo
	_id_alvo = novo_id
	alerta = novo_id != 0
	$Alerta.visible = alerta
	queue_redraw()
	if estava_alerta:
		saiu_de_alerta.emit()
	if alerta:
		entrou_em_alerta.emit(alvo)

func _draw() -> void:
	if not mostrar_area:
		return
	var cor: Color = Color(1, 0.4, 0.22, 0.8) if alerta else Color(0.96, 0.8, 0.4, 0.65)
	draw_circle(Vector2.ZERO, raio, Color(cor.r, cor.g, cor.b, 0.04))
	draw_arc(Vector2.ZERO, raio, 0.0, TAU, 96, cor, 1.5, true)
