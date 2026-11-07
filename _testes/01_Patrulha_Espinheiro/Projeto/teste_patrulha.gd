extends Node2D

@onready var inimigo = $EspinheiroEncantado

func _draw() -> void:
	for x in [330.0, 480.0, 630.0]:
		draw_line(Vector2(x, 210), Vector2(x, 420), Color(0.7, 0.65, 0.4, 0.5), 1.0)

func _process(_delta: float) -> void:
	var estado: String = "Pausa / idle" if inimigo.esperando else "Caminhando / walk"
	$HUD/Estado.text = "%s   |   Deslocamento: %.1f px   |   No chão: %s" % [estado, inimigo.global_position.x - inimigo.origem_x, str(inimigo.is_on_floor())]
