extends Control
@onready var estado = get_node("/root/EstadoTeste")

func _ready() -> void:
	get_tree().paused = false
	$Continuar.disabled = not estado.checkpoint_ativo
	$Continuar.pressed.connect(continuar)
	$Novo.pressed.connect(novo)
	$Sair.pressed.connect(func(): get_tree().quit())
	$ConfirmarNovo.confirmed.connect(_iniciar_novo)
	$Estado.text = estado.mensagem if estado.checkpoint_ativo else estado.mensagem + "\nAtive o altar durante o jogo para liberar Continuar."
	if estado.checkpoint_ativo:
		$Continuar.grab_focus()
	else:
		$Novo.grab_focus()

func continuar() -> void:
	if estado.checkpoint_ativo:
		get_tree().change_scene_to_file("res://cenas/teste_afrodite.tscn")

func novo() -> void:
	if estado.checkpoint_ativo:
		$ConfirmarNovo.popup_centered()
	else:
		_iniciar_novo()

func _iniciar_novo() -> void:
	estado.limpar()
	get_tree().change_scene_to_file("res://cenas/teste_afrodite.tscn")
