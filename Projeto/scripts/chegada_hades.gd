extends Node2D
## Chegada ao trono de Hades pela porta do templo do Estige (Áreas 05–06 da História: os registros da família foram
## enviados à Cidade dos Condenados, e a cidade responde a Hades). Antes da luta: Hades espera, o herói vê os
## registros com a folha de bronze ao pé do trono, três falas curtas e o objetivo. A vitória sobre Hades é outra etapa.
## `Esc` pula a conversa; o objetivo aparece do mesmo jeito.
const REGISTROS := Vector2(1118.0, 0.0)   # x do atril com os registros (y = chão da arena)
var arena: Node2D
var chefe: Node2D
var jogador: Node2D
var hud: CanvasLayer
var dialogo: CanvasLayer
var estado: String = ""          # "conversa", "luta"
var falas_ditas: Array = []      # testes
var _t: float = 0.0
var _brilho: float = 0.0          # a folha acende quando o herói a vê

func iniciar(a: Node2D) -> void:
	arena = a; chefe = a.chefe; jogador = a.jogador; hud = a.hud
	z_index = -1
	dialogo = CanvasLayer.new(); dialogo.set_script(load("res://scripts/dialogo.gd")); dialogo.name = "Dialogo"; add_child(dialogo)
	chefe.contido = true
	_conversa.call_deferred()

func _controle(ligado: bool) -> void:
	jogador.set_physics_process(ligado)
	if jogador.has_node("Ataque"): jogador.get_node("Ataque").set_physics_process(ligado)
	if not ligado: jogador.velocity = Vector2.ZERO
	hud.bloquear_pausa = not ligado

func _conversa() -> void:
	estado = "conversa"
	await get_tree().create_timer(2.4).timeout   # o nome do lugar aparece primeiro
	if not is_inside_tree(): return
	_controle(false)
	if arena.get("_narr"): create_tween().tween_property(arena._narr, "brilho_folha", 1.0, 0.8)   # a folha do atril acende
	Audio.tocar("ui_navegar", -8.0, 0.0)
	var lista := [
		["heroi", "Os registros da minha família foram mandados para a Cidade dos Condenados."],
		["heroi", "E a cidade responde a este trono."],
		["hades", "Responde. O que ela guarda não se entrega a quem chega carregando essências roubadas."],
		["voz", "— A folha dela está ali, aos pés dele. Ele não vai devolver."]]
	falas_ditas = lista.map(func(x): return x[1])
	dialogo.falar(lista)
	await dialogo.terminou
	if not is_inside_tree(): return
	_controle(true)
	chefe.contido = false; chefe.tempo = 1.4
	estado = "luta"
	hud.mostrar_objetivo("Os registros da família estão com Hades, ao pé do trono. Ele marca uma faixa do chão e golpeia com atraso: saia da faixa e avance na abertura.", 9.0)

func _process(dt: float) -> void:
	_t += dt; queue_redraw()

