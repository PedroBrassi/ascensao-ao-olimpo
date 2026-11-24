class_name Controles
## Teclas configuráveis: ações do jogo, teclas padrão, nomes para mostrar na tela e salvamento em user://opcoes.cfg
## (seção [controles]). Carregado pelo autoload EstadoTeste antes de qualquer cena; as cenas só criam ações
## que ainda não existem, então respeitam a escolha do jogador.
const ARQ := "user://opcoes.cfg"
const ACOES := [
	["mover_esquerda", "Mover para a esquerda", [KEY_A, KEY_LEFT]],
	["mover_direita", "Mover para a direita", [KEY_D, KEY_RIGHT]],
	["pular", "Pular", [KEY_SPACE, KEY_W, KEY_UP]],
	["atacar", "Atacar com a espada", [KEY_J]],
	["magia", "Bênção de Afrodite", [KEY_K]],
	["interagir", "Interagir (espelho, alavanca)", [KEY_E]],
	["pausa", "Pausa", [KEY_ESCAPE]],
]
const NOMES := {KEY_SPACE: "Espaço", KEY_LEFT: "←", KEY_RIGHT: "→", KEY_UP: "↑", KEY_DOWN: "↓", KEY_ESCAPE: "Esc",
	KEY_ENTER: "Enter", KEY_TAB: "Tab", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_BACKSPACE: "Backspace", KEY_CAPSLOCK: "Caps"}

static func padrao(acao: String) -> Array:
	for a in ACOES:
		if a[0] == acao: return a[2]
	return []

static func teclas(acao: String) -> Array:
	var r := []
	if not InputMap.has_action(acao): return r
	for ev in InputMap.action_get_events(acao):
		if ev is InputEventKey: r.append(ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode)
	return r

static func nome_tecla(codigo: int) -> String:
	if NOMES.has(codigo): return NOMES[codigo]
	var s := OS.get_keycode_string(codigo)
	return s if s != "" else "?"

## Nome curto para dicas ("J", "Espaço", "A / ←").
static func tecla(acao: String, todas: bool = false) -> String:
	var t := teclas(acao)
	if t.is_empty(): return "—"
	if not todas: return nome_tecla(t[0])
	return " / ".join(t.map(func(c): return nome_tecla(c)))

static func _definir_eventos(acao: String, codigos: Array) -> void:
	if not InputMap.has_action(acao): InputMap.add_action(acao)
	for ev in InputMap.action_get_events(acao):
		if ev is InputEventKey: InputMap.action_erase_event(acao, ev)
	for c in codigos:
		var e := InputEventKey.new(); e.physical_keycode = c; InputMap.action_add_event(acao, e)

static func carregar() -> void:
	var cfg := ConfigFile.new(); cfg.load(ARQ)
	for a in ACOES:
		var salvo = cfg.get_value("controles", a[0]) if cfg.has_section_key("controles", a[0]) else null
		var cods: Array = salvo if salvo is Array and not salvo.is_empty() else a[2]
		_definir_eventos(a[0], cods)

static func salvar() -> void:
	var cfg := ConfigFile.new(); cfg.load(ARQ)  # mantém volumes
	for a in ACOES: cfg.set_value("controles", a[0], teclas(a[0]))
	cfg.save(ARQ)

## Define a tecla de uma ação. Se ela já era de outra ação, as duas trocam (ninguém fica sem tecla).
## Devolve o nome da ação que trocou ("" se nenhuma).
static func definir(acao: String, codigo: int) -> String:
	var antigas := teclas(acao)
	var trocou := ""
	for a in ACOES:
		if a[0] == acao: continue
		var t := teclas(a[0])
		if codigo in t:
			t.erase(codigo)
			if t.is_empty() and not antigas.is_empty(): t.append(antigas[0])
			_definir_eventos(a[0], t); trocou = a[1]
	_definir_eventos(acao, [codigo])
	salvar()
	return trocou

static func restaurar_padrao() -> void:
	for a in ACOES: _definir_eventos(a[0], a[2])
	salvar()

## Linha com todos os controles (pausa e menu).
static func resumo() -> String:
	return "%s / %s  mover     %s  pular     %s  atacar     %s  bênção     %s  interagir     %s  pausa" % [
		tecla("mover_esquerda"), tecla("mover_direita"), tecla("pular"), tecla("atacar"), tecla("magia"), tecla("interagir"), tecla("pausa")]
