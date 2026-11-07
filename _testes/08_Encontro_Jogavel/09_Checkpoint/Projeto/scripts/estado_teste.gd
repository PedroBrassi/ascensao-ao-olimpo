extends Node
## Progresso somente em memória, durante esta execução do projeto.
var checkpoint_ativo: bool = false
var posicao_checkpoint: Vector2 = Vector2(470, 574)
var inimigo_derrotado: bool = false

func limpar() -> void:
	checkpoint_ativo = false
	inimigo_derrotado = false
