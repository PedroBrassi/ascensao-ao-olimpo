extends Node2D
## Portal do Jardim dos Espelhos (fase 1) → leva a Afrodite. Usa o portal temático (destino "afrodite": arco de mármore
## com roseiras, símbolo da rosa no crescente) e mantém a API antiga usada pelo Jardim:
##  0 APAGADO  — portões fechados, símbolo apagado; o receptor (encaixe no lintel) espera a luz.
##  1 DESPERTO — o feixe do espelho chegou ao receptor: o símbolo acende e a luz rosa corre pelo arco.
##  2 LIBERADO — Espinheiro vencido: os portões se abrem e a passagem fica liberada.
## A origem do nó é o centro da base do arco (no chão).
const ALTURA := 213.0  # com esta altura o encaixe do lintel fica onde o feixe do espelho (−60°) chega: o puzzle não muda
var estado: int = 0
var _p: Node2D

func _ready() -> void:
	_p = Node2D.new(); _p.set_script(load("res://scripts/portal_tematico.gd"))
	_p.destino = "afrodite"; _p.altura = ALTURA; _p.desperto = estado >= 1; add_child(_p)
	definir_estado(estado, false)

## Receptor do feixe (centro do símbolo no lintel), em coordenadas locais.
func encaixe() -> Vector2: return _p.encaixe() if _p and _p._emb else Vector2(0, -ALTURA * 0.85)

func definir_estado(n: int, animar: bool = true) -> void:
	estado = n
	if _p == null: return
	if n >= 1:
		if animar: _p.despertar()
		else: _p.desperto = true; _p._luz = 1.0
	if n == 2:
		if animar: _p.abrir()
		elif _p.estado == 0: _p._abre = 1.0; _p.estado = 2
