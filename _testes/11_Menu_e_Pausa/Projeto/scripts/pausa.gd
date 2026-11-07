extends CanvasLayer
@onready var cena = get_parent()

func _ready() -> void:
	$Tela/Retomar.pressed.connect(retomar)
	$Tela/Menu.pressed.connect(voltar_menu)

func _unhandled_key_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode == KEY_ESCAPE:
		alternar()
		get_viewport().set_input_as_handled()

func alternar() -> void:
	if cena.get_node("Encontro").resultado != "": return
	if get_tree().paused:
		retomar()
	else:
		$Tela.show()
		get_tree().paused = true
		$Tela/Retomar.grab_focus()

func retomar() -> void:
	get_tree().paused = false
	$Tela.hide()

func voltar_menu() -> void:
	var estado = get_node("/root/EstadoTeste")
	if estado.checkpoint_ativo: estado.salvar()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn")

func _exit_tree() -> void:
	get_tree().paused = false
