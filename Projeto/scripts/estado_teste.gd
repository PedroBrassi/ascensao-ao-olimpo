extends Node
## Progresso salvo em uma pasta própria do teste 10.
## Essências absorvidas (0 = mortal … 5 = Zeus, 6 = Cronos): controla o shader do protagonista.
var fase_essencia: int = 0
## Tentativas (pré-projeto 1.5): 3 por fase. Morrer gasta 1 e volta ao início da área;
## sem tentativas, a fase recomeça da primeira área com 3 tentativas. Nova fase restaura.
const TENTATIVAS_POR_FASE := 3
var tentativas: int = TENTATIVAS_POR_FASE
var fase_id: String = ""
## Dificuldade (escolhida no Novo jogo, salva): 0 Fácil = como sempre, com dicas; 1 Médio = sem dicas (textos,
## "ATAQUE!", setas e brilhos de caminho; as marcas de onde o golpe cai continuam); 2 Difícil = Médio + deuses
## mais rápidos (aviso ~30% mais curto, recuperação menor) e golpes dos deuses tirando 2 de vida.
var dificuldade: int = 0
const NOMES_DIFICULDADE := ["Fácil", "Médio", "Difícil"]
var cena_atual: String = ""     # para "Continuar" no menu
var jornada_concluida: bool = false  # Zeus vencido (saves antigos: deduzido de fase_essencia >= 5)
var dica_mostrada: bool = false  # dica de controles só na primeira vez
## Ponto Seguro do Jardim removido (26/11): a morte volta à entrada da área. checkpoint_ativo só existe para ler
## saves antigos (que passam a retomar pela entrada do Jardim); é sempre gravado como false.
var checkpoint_ativo: bool = false
const JARDIM := "res://cenas/teste_afrodite.tscn"
var inimigo_derrotado: bool = false   # Espinheiro do Jardim vencido (salvo; antes dependia do checkpoint)
var corrente_estige: bool = false
var onda_praia: bool = false          # Ruínas Alagadas: a onda que ensina o Passo das Sombras já foi atravessada
var sala_espelhos: bool = false       # porta do Galeria dos Espelhos aberta (dois espelhos)
var conversa_afrodite: bool = false   # conversa antes da luta já vista (não repete ao morrer ou retomar)
var espelho_resolvido: bool = false   # puzzle do Jardim
var dicas_vistas: Dictionary = {}     # dicas do tutorial já mostradas nesta sessão
var entrada_pendente: String = ""   # transição de chegada a mostrar na próxima cena (não salva)
var ramo_final: String = ""           # escolha do epílogo ("romper"/"entregar"; salva: "Rever o final" reproduz a escolha registrada)
var carregado: bool = false
var mensagem: String = "Sem progresso salvo"
var ultimo_erro: int = OK
var _arquivo: String = "user://progresso_v1.json"

func _ready() -> void:
	carregar()
	Controles.carregar()  # todas as ações com as teclas escolhidas pelo jogador (ou as padrão)

## Bênção de Afrodite: desbloqueada para sempre ao absorver a 1ª essência. Derivada de fase_essencia (já salva),
## então saves antigos de quem passou por Afrodite já a têm; "Novo jogo" zera.
func com_dicas() -> bool:
	if dificuldade == 0: return true
	# o Jardim é o tutorial: ensina em qualquer dificuldade (Médio e Difícil tiram as dicas só do Santuário em diante)
	var c: Node = get_tree().current_scene if is_inside_tree() else null
	return c != null and c.scene_file_path.ends_with("teste_afrodite.tscn")
func dificil() -> bool: return dificuldade == 2

## Poder roubado: o herói carrega o poder do ÚLTIMO deus vencido, só durante a fase seguinte (tecla K); na próxima
## vitória ele se apaga e entra o novo. Sai direto de fase_essencia (nada novo no save; retomar/recomeçar devolve o certo).
## Zeus (5) não tem fase seguinte: o poder dele aparece no epílogo.
const PODERES := {1: "afrodite", 2: "ares", 3: "hades", 4: "poseidon", 5: "zeus"}
const NOMES_PODER := {"afrodite": "Bênção de Afrodite", "ares": "Escudo de Ares", "hades": "Passo das Sombras", "poseidon": "Salto da Maré", "zeus": "Raio de Zeus"}
const USO_PODER := {"afrodite": "lança pétalas à frente", "ares": "segure na hora do golpe para bloquear",
	"hades": "vira névoa e atravessa um golpe", "poseidon": "no ar, pule de novo (ou K) para um segundo pulo", "zeus": ""}
func poder_atual() -> String: return PODERES.get(fase_essencia, "")

func tem_bencao() -> bool:  # Bênção de Afrodite: só na fase de Ares (depois, o Escudo de Ares toma o lugar)
	return poder_atual() == "afrodite"

## Atalhos de desenvolvimento (E, G, N, R…) só existem rodando pelo editor da Godot.
static func modo_dev() -> bool:
	return OS.has_feature("editor")

## Chamado na escolha do epílogo (romper: carga completa; entregar: depois da confirmação). Sem ramo: saves antigos.
func concluir_jornada(ramo: String = "") -> void:
	jornada_concluida = true
	if ramo in ["romper", "entregar"]: ramo_final = ramo
	fase_essencia = maxi(fase_essencia, 5)
	cena_atual = ""; fase_id = ""; tentativas = TENTATIVAS_POR_FASE
	salvar()

## Chamado por cada área/arena ao começar.
func entrar_cena(cena: String, fase: String) -> void:
	if fase != fase_id:
		fase_id = fase; tentativas = TENTATIVAS_POR_FASE
	cena_atual = cena
	salvar()

## Retorna true se ainda há tentativa (repete a área); false = recomeçar a fase.
func gastar_tentativa() -> bool:
	tentativas -= 1
	if tentativas <= 0:
		tentativas = TENTATIVAS_POR_FASE
		salvar(); return false
	salvar(); return true

func limpar() -> void:
	fase_essencia = 0; jornada_concluida = false; ramo_final = ""
	tentativas = TENTATIVAS_POR_FASE; fase_id = ""; cena_atual = ""
	checkpoint_ativo = false
	inimigo_derrotado = false; espelho_resolvido = false; sala_espelhos = false; conversa_afrodite = false; corrente_estige = false
	inimigo_derrotado = false; espelho_resolvido = false; sala_espelhos = false; conversa_afrodite = false; onda_praia = false
	carregado = false
	if salvar(): mensagem = "Nova tentativa salva"

func _dados() -> Dictionary:
	return {"versao": 1, "fase": "jardim_espinheiro", "checkpoint_ativo": false, "inimigo_derrotado": inimigo_derrotado, "sala_espelhos": sala_espelhos, "conversa_afrodite": conversa_afrodite, "corrente_estige": corrente_estige, "onda_praia": onda_praia, "fase_essencia": fase_essencia, "tentativas": tentativas, "fase_id": fase_id, "cena": cena_atual, "jornada_concluida": jornada_concluida, "espelho_resolvido": espelho_resolvido, "dificuldade": dificuldade, "ramo_final": ramo_final}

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
	dificuldade = 0
	fase_essencia = 0; tentativas = TENTATIVAS_POR_FASE; fase_id = ""; cena_atual = ""; jornada_concluida = false; espelho_resolvido = false; ramo_final = ""
	checkpoint_ativo = false
	inimigo_derrotado = false; sala_espelhos = false; conversa_afrodite = false; corrente_estige = false
	inimigo_derrotado = false; sala_espelhos = false; conversa_afrodite = false; onda_praia = false
	carregado = false
	var dados: Dictionary = _ler(_arquivo)
	var recuperado: bool = false
	if dados.is_empty():
		dados = _ler(_arquivo + ".bak")
		recuperado = not dados.is_empty()
	if dados.is_empty():
		mensagem = "Arquivo inválido · nova tentativa disponível" if FileAccess.file_exists(_arquivo) or FileAccess.file_exists(_arquivo + ".bak") else "Sem progresso salvo"
		return false
	inimigo_derrotado = dados.inimigo_derrotado
	sala_espelhos = dados.get("sala_espelhos", false) == true
	conversa_afrodite = dados.get("conversa_afrodite", false) == true
	corrente_estige = dados.get("corrente_estige", false) == true
	onda_praia = dados.get("onda_praia", false) == true
	var fe = dados.get("fase_essencia", 0)  # opcional: saves antigos não têm
	fase_essencia = clampi(int(fe), 0, 6) if typeof(fe) in [TYPE_INT, TYPE_FLOAT] else 0
	var te = dados.get("tentativas", TENTATIVAS_POR_FASE)
	tentativas = clampi(int(te), 1, TENTATIVAS_POR_FASE) if typeof(te) in [TYPE_INT, TYPE_FLOAT] else TENTATIVAS_POR_FASE
	var fi = dados.get("fase_id", ""); fase_id = fi if fi is String else ""
	var c = dados.get("cena", "")
	cena_atual = c if c is String and c.begins_with("res://cenas/") and ResourceLoader.exists(c) else ""
	espelho_resolvido = dados.get("espelho_resolvido", false) == true
	var di = dados.get("dificuldade", 0)  # saves antigos: Fácil
	dificuldade = clampi(int(di), 0, 2) if typeof(di) in [TYPE_INT, TYPE_FLOAT] else 0
	var jc = dados.get("jornada_concluida", false)
	var rf = dados.get("ramo_final", null)
	if rf is String:   # save novo: a jornada só termina na escolha; com a 5ª essência e sem escolha, retoma o salão quebrado ou a escolha
		ramo_final = rf if rf in ["romper", "entregar"] else ""
		jornada_concluida = jc == true
	else:   # saves anteriores à escolha registrada: Zeus vencido = jornada concluída
		jornada_concluida = (jc == true) or fase_essencia >= 5
	if jornada_concluida: cena_atual = ""  # não reabre a luta com Zeus
	var antigo_checkpoint: bool = dados.checkpoint_ativo == true
	if antigo_checkpoint and cena_atual == "": cena_atual = JARDIM  # save antigo com o Ponto Seguro: retoma pela entrada do Jardim
	carregado = true
	if recuperado:
		var reparado: bool = salvar()
		mensagem = "Progresso recuperado da cópia de segurança" if reparado else "Progresso recuperado · não foi possível atualizar o arquivo"
	else:
		mensagem = "Progresso carregado" if cena_atual != "" else "Nova tentativa carregada"
	return true
