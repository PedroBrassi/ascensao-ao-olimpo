extends Node
## Controla apenas o objetivo e o resultado deste encontro isolado.
var portal_aberto: bool = false
var resultado: String = ""
var finalizacoes: int = 0
@onready var cena = get_parent()
@onready var inimigo = cena.get_node("EspinheiroEncantado")
@onready var jogador = cena.get_node("JogadorReferencia")
@onready var portal: Area2D = cena.get_node("Portal")
@onready var tela: Control = cena.get_node("HUD/Resultado")

func _ready() -> void:
	tela.get_node("Reiniciar").pressed.connect(reiniciar)

func _physics_process(_delta: float) -> void:
	if resultado != "" or not is_instance_valid(jogador) or not is_instance_valid(inimigo):
		return
	if jogador.derrotado:
		_finalizar("derrota")
		return
	if inimigo.derrotado and not portal_aberto:
		portal_aberto = true
		portal.get_node("Visual").modulate = Color.WHITE
		portal.get_node("Legenda").text = "SAÍDA LIBERADA"
		portal.get_node("Legenda").modulate = Color(0.6, 1, 0.8)
		cena.get_node("HUD/Painel/Escopo").text = "Objetivo: alcance o portal à direita para concluir o trecho."
	# Os contatos da Area2D podem ainda refletir o passo anterior após um retorno.
	# Confere também a posição atual e a chegada caminhando sobre a plataforma.
	if portal_aberto and portal.overlaps_body(jogador) and jogador.is_on_floor() and portal.global_position.distance_to(jogador.global_position) < 70.0:
		_finalizar("vitoria")

func _finalizar(tipo: String) -> void:
	if resultado != "": return
	resultado = tipo
	finalizacoes += 1
	# Desativa também os componentes de ataque dos personagens.
	jogador.process_mode = Node.PROCESS_MODE_DISABLED
	inimigo.process_mode = Node.PROCESS_MODE_DISABLED
	if tipo == "vitoria":
		tela.get_node("Titulo").text = "TRECHO CONCLUÍDO"
		tela.get_node("Descricao").text = "Espinheiro derrotado e saída alcançada.\nVida restante: %d / %d" % [jogador.vida, jogador.vida_maxima]
	else:
		tela.get_node("Titulo").text = "TENTE NOVAMENTE"
		tela.get_node("Descricao").text = "Salte para evitar as raízes.\nAtaque com J durante a preparação ou a recuperação."
	tela.show()
	tela.get_node("Reiniciar").grab_focus()

func reiniciar() -> void:
	get_tree().reload_current_scene()
