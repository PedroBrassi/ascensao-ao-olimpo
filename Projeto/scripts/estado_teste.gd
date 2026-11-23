extends Node
## Progresso salvo em uma pasta própria do teste 10.
## Essências absorvidas (0 = mortal … 5 = Zeus, 6 = Cronos): controla o shader do protagonista.
var fase_essencia: int = 0
var checkpoint_ativo: bool = false
var posicao_checkpoint: Vector2 = Vector2(470, 574)
var inimigo_derrotado: bool = false
var carregado: bool = false
var mensagem: String = "Sem progresso salvo"
var ultimo_erro: int = OK
var _arquivo: String = "user://progresso_v1.json"

func _ready() -> void:
	carregar()

func limpar() -> void:
	fase_essencia = 0
	checkpoint_ativo = false
	inimigo_derrotado = false
	carregado = false
	if salvar(): mensagem = "Nova tentativa salva"

func _dados() -> Dictionary:
	return {"versao": 1, "fase": "jardim_espinheiro", "checkpoint_ativo": checkpoint_ativo, "inimigo_derrotado": inimigo_derrotado and checkpoint_ativo, "fase_essencia": fase_essencia}

func _ler(caminho: String) -> Dictionary:
	if not FileAccess.file_exists(caminho): return {}
	var f := FileAccess.open(caminho, FileAccess.READ)
	if f == null: return {}
	if f.get_length() > 4096:
		f.close()
		return {}
	var texto: String = f.get_as_text()
	f.close()
	var parser := JSON.new()
	if parser.parse(texto) != OK or not parser.data is Dictionary: return {}
	var d: Dictionary = parser.data
	if typeof(d.get("versao")) not in [TYPE_INT, TYPE_FLOAT] or d.get("versao") != 1: return {}
	if d.get("fase") != "jardim_espinheiro": return {}
	if typeof(d.get("checkpoint_ativo")) != TYPE_BOOL or typeof(d.get("inimigo_derrotado")) != TYPE_BOOL: return {}
	if d.inimigo_derrotado and not d.checkpoint_ativo: return {}
	return d

func salvar() -> bool:
	var temporario: String = _arquivo + ".tmp"
	var backup: String = _arquivo + ".bak"
	var f := FileAccess.open(temporario, FileAccess.WRITE)
	if f == null: return _falha(FileAccess.get_open_error())
	f.store_string(JSON.stringify(_dados(), "  "))
	f.flush()
	var erro: int = f.get_error()
	f.close()
	if erro != OK: return _falha(erro)
	if not _ler(_arquivo).is_empty():
		erro = DirAccess.copy_absolute(_arquivo, backup)
		if erro != OK: return _falha(erro)
	erro = DirAccess.rename_absolute(temporario, _arquivo)
	if erro != OK: return _falha(erro)
	ultimo_erro = DirAccess.copy_absolute(_arquivo, backup)
	mensagem = "Progresso salvo" if ultimo_erro == OK else "Progresso salvo · cópia de segurança indisponível"
	return true

func _falha(erro: int) -> bool:
	ultimo_erro = erro
	mensagem = "Não foi possível salvar · progresso mantido nesta execução"
	return false

func carregar() -> bool:
	fase_essencia = 0
	checkpoint_ativo = false
	inimigo_derrotado = false
	carregado = false
	posicao_checkpoint = Vector2(470, 574)
	var dados: Dictionary = _ler(_arquivo)
	var recuperado: bool = false
	if dados.is_empty():
		dados = _ler(_arquivo + ".bak")
		recuperado = not dados.is_empty()
	if dados.is_empty():
		mensagem = "Arquivo inválido · nova tentativa disponível" if FileAccess.file_exists(_arquivo) or FileAccess.file_exists(_arquivo + ".bak") else "Sem progresso salvo"
		return false
	checkpoint_ativo = dados.checkpoint_ativo
	inimigo_derrotado = dados.inimigo_derrotado
	var fe = dados.get("fase_essencia", 0)  # opcional: saves antigos não têm
	fase_essencia = clampi(int(fe), 0, 6) if typeof(fe) in [TYPE_INT, TYPE_FLOAT] else 0
	carregado = true
	if recuperado:
		var reparado: bool = salvar()
		mensagem = "Progresso recuperado da cópia de segurança" if reparado else "Progresso recuperado · não foi possível atualizar o arquivo"
	else:
		mensagem = "Progresso carregado" if checkpoint_ativo else "Nova tentativa carregada"
	return true
