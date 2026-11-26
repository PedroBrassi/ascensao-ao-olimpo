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
@onready var estado = get_node("/root/EstadoTeste")
@onready var checkpoint: Area2D = cena.get_node("Checkpoint")

func _ready() -> void:
	tela.get_node("Reiniciar").pressed.connect(reiniciar)
	tela.get_node("Menu").pressed.connect(voltar_menu)
	if estado.checkpoint_ativo:
		_mostrar_checkpoint()
	if estado.checkpoint_ativo and estado.inimigo_derrotado:
		inimigo.receber_dano(inimigo.vida_maxima)

func _physics_process(_delta: float) -> void:
	if resultado != "" or not is_instance_valid(jogador) or not is_instance_valid(inimigo):
		return
	if jogador.derrotado:
		_finalizar("derrota")
		return
	if not estado.checkpoint_ativo and checkpoint.overlaps_body(jogador) and jogador.is_on_floor() and checkpoint.global_position.distance_to(jogador.global_position) < 45:
		estado.checkpoint_ativo = true
		estado.posicao_checkpoint = checkpoint.global_position
		jogador.ponto_de_retorno = estado.posicao_checkpoint
		_mostrar_checkpoint(); Audio.tocar("checkpoint")
		estado.salvar()
	if estado.checkpoint_ativo and inimigo.derrotado and not estado.inimigo_derrotado:
		estado.inimigo_derrotado = true
		estado.salvar()
	if inimigo.derrotado and not portal_aberto and not cena.espelho.resolvido:
		portal.get_node("Legenda").text = "FALTA: ACENDER O DISCO"
	if inimigo.derrotado and not portal_aberto and cena.espelho.resolvido:
		portal_aberto = true
		portal.get_node("Visual").definir_estado(2, true)
		portal.get_node("Legenda").text = "SANTUÁRIO DE AFRODITE  →"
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
		tela.get_node("Descricao").text = "O disco do portal acendeu e o Espinheiro caiu.\nAfrodite aguarda no santuário."
		tela.get_node("Reiniciar").text = "Seguir para o Santuário"
		_concluir_jardim()
		# em vez do painel: o herói atravessa o portal e a luz leva ao Santuário
		estado.entrada_pendente = "santuario"
		cena.atravessar_portal(func(): get_tree().change_scene_to_file(SANTUARIO))
		return
	else:
		tela.get_node("Titulo").text = "TENTE NOVAMENTE"
		tela.get_node("Descricao").text = "No Jardim as tentativas são livres.\nSalte para evitar as raízes e ataque quando surgir ATAQUE!"
		tela.get_node("Reiniciar").text = "Tentar de novo"
		if estado.checkpoint_ativo:
			tela.get_node("Descricao").text = "No Jardim as tentativas são livres.\nVocê volta ao checkpoint com a vida completa."
			tela.get_node("Reiniciar").text = "Voltar ao checkpoint"
	tela.show()
	tela.get_node("Reiniciar").grab_focus()

const SANTUARIO := "res://cenas/chefes/chefe_afrodite.tscn"

func reiniciar() -> void:
	if resultado == "vitoria":
		get_tree().change_scene_to_file(SANTUARIO)
		return
	# Derrota no Jardim (tutorial): não gasta tentativa e não apaga o progresso; volta ao checkpoint se houver.
	get_tree().reload_current_scene()

## Trecho concluído: o checkpoint do Jardim deixa de valer e "Continuar" leva ao santuário.
func _concluir_jardim() -> void:
	estado.checkpoint_ativo = false; estado.inimigo_derrotado = false; estado.espelho_resolvido = false
	estado.cena_atual = SANTUARIO
	estado.salvar()

func nova_tentativa() -> void:
	estado.limpar()
	get_tree().reload_current_scene()

func _mostrar_checkpoint() -> void:
	checkpoint.get_node("Visual").modulate = Color.WHITE
	checkpoint.get_node("Legenda").text = "CHECKPOINT ATIVO"
	checkpoint.get_node("Legenda").modulate = Color(0.6, 1, 0.8)


func voltar_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn")
