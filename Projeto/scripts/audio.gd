extends Node
## Áudio do jogo (autoload "Audio"): canais Música e Efeitos, volumes salvos em user://opcoes.cfg,
## efeitos com variação leve de tom (golpes não soam repetidos) e música com transição suave entre cenas.
## Música por fase: res://assets/audio/musica/<nome>.ogg (se o arquivo não existir, fica em silêncio).

const PASTA_SFX := "res://assets/audio/sfx/%s.ogg"
const PASTA_MUSICA := "res://assets/audio/musica/%s.ogg"
const ARQ := "user://opcoes.cfg"
## Música um pouco abaixo dos efeitos: avisos de ataque (nivelados em -13 dB médio) sempre audíveis.
const MUSICA_DB := -3.0
var vol_musica: float = 0.7
var vol_efeitos: float = 0.85
var _cache: Dictionary = {}
var _pool: Array[AudioStreamPlayer] = []
var _m: Array[AudioStreamPlayer] = []
var _atual: int = 0
var _musica_nome: String = ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().set_auto_accept_quit(false)  # fechar a janela passa por sair(): o áudio para antes do encerramento
	for b in ["Musica", "Efeitos"]:
		if AudioServer.get_bus_index(b) == -1:
			AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b); AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	_montar_dinamica()
	for i in 12:
		var p := AudioStreamPlayer.new(); p.bus = "Efeitos"; add_child(p); _pool.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new(); p.bus = "Musica"; p.volume_db = -80; add_child(p); _m.append(p)
	_carregar_opcoes(); _aplicar_volumes()

## Mixagem (medida em 30/11 na luta de Afrodite, testes/medir_audio_afrodite.gd): golpes, impactos e avisos juntos
## somavam acima de 0 dBFS (saturação já na luta comum). Os efeitos tocam EFEITOS_DB abaixo do que cada chamada pede
## (a relação entre eles não muda) e a saída geral passa por um limitador com teto de −1 dBFS. A música e as falas
## ficam como estavam.
const EFEITOS_DB := -3.0
const TETO_DB := -1.0
func _montar_dinamica() -> void:
	if AudioServer.get_bus_effect_count(0) == 0:
		var l := AudioEffectHardLimiter.new(); l.ceiling_db = TETO_DB; l.pre_gain_db = 0.0; l.release = 0.1
		AudioServer.add_bus_effect(0, l)

func tocar(nome: String, volume_db: float = 0.0, variacao: float = 0.06) -> void:
	var s := _stream(PASTA_SFX % nome)
	if s == null: return
	var p: AudioStreamPlayer = null
	for q in _pool:
		if not q.playing: p = q; break
	if p == null: p = _pool[0]
	p.stream = s; p.volume_db = volume_db + EFEITOS_DB; p.pitch_scale = 1.0 + randf_range(-variacao, variacao); p.play()

func musica(nome: String, transicao: float = 1.5) -> void:
	if nome == _musica_nome: return
	_musica_nome = nome
	var s := _stream(PASTA_MUSICA % nome) if nome != "" else null
	var velho := _m[_atual]; _atual = 1 - _atual; var novo := _m[_atual]
	var tw := create_tween(); tw.set_parallel(true)
	tw.tween_property(velho, "volume_db", -80.0, transicao)
	if s:
		if s is AudioStreamOggVorbis: s.loop = true
		novo.stream = s; novo.volume_db = -40.0; novo.play()
		tw.tween_property(novo, "volume_db", MUSICA_DB, transicao)
	tw.chain().tween_callback(velho.stop)

func _stream(caminho: String) -> AudioStream:
	if _cache.has(caminho): return _cache[caminho]
	var s: AudioStream = load(caminho) if ResourceLoader.exists(caminho) else null
	_cache[caminho] = s
	return s

## Sons de interface em todos os botões de um nó (foco/seleção e clique).
## Som de ambiente da fase (loop no canal de efeitos, bem baixo). nome "" desliga.
var _amb: AudioStreamPlayer
var _amb_nome: String = ""
func ambiente(nome: String, volume_db: float = -18.0) -> void:
	if _amb == null:
		_amb = AudioStreamPlayer.new(); _amb.bus = "Efeitos"; add_child(_amb)
	if nome == _amb_nome: return
	_amb_nome = nome
	if nome == "": _amb.stop(); return
	var s = _stream("res://assets/audio/sfx/%s.ogg" % nome)
	if s == null: _amb.stop(); return
	if "loop" in s: s.loop = true
	_amb.stream = s; _amb.volume_db = volume_db; _amb.play()

func ligar_botoes(raiz: Node) -> void:
	for n in raiz.find_children("*", "BaseButton", true, false):
		if n.has_meta("audio_ok"): continue
		n.set_meta("audio_ok", true)
		n.focus_entered.connect(func(): tocar("ui_navegar", -8.0, 0.02))
		n.pressed.connect(func(): tocar("ui_confirmar", -4.0, 0.0))

func set_volumes(musica_lin: float, efeitos_lin: float) -> void:
	vol_musica = clampf(musica_lin, 0, 1); vol_efeitos = clampf(efeitos_lin, 0, 1)
	_aplicar_volumes(); _salvar_opcoes()

func _aplicar_volumes() -> void:
	for d in [["Musica", vol_musica], ["Efeitos", vol_efeitos]]:
		var i := AudioServer.get_bus_index(d[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(d[1], 0.0001)))
		AudioServer.set_bus_mute(i, d[1] <= 0.001)

func _carregar_opcoes() -> void:
	var c := ConfigFile.new()
	if c.load(ARQ) == OK:
		vol_musica = clampf(float(c.get_value("audio", "musica", vol_musica)), 0, 1)
		vol_efeitos = clampf(float(c.get_value("audio", "efeitos", vol_efeitos)), 0, 1)

func _salvar_opcoes() -> void:
	var c := ConfigFile.new(); c.set_value("audio", "musica", vol_musica); c.set_value("audio", "efeitos", vol_efeitos); c.save(ARQ)

func _mudar_volume(v: float, e_musica: bool) -> void:
	if e_musica:
		set_volumes(v, vol_efeitos)
	else:
		set_volumes(vol_musica, v); tocar("acerto", -10.0)

## Controle de volume reutilizável (pausa e menu): dois sliders com rótulo.
func criar_controles_volume() -> VBoxContainer:
	var box := VBoxContainer.new(); box.add_theme_constant_override("separation", 6)
	for d in [["Música", vol_musica, true], ["Efeitos", vol_efeitos, false]]:
		var linha := HBoxContainer.new(); var l := Label.new(); l.text = d[0]; l.custom_minimum_size = Vector2(110, 0)
		var sl := HSlider.new(); sl.min_value = 0; sl.max_value = 1; sl.step = 0.05; sl.value = d[1]; sl.custom_minimum_size = Vector2(260, 28)
		sl.value_changed.connect(_mudar_volume.bind(d[2]))
		linha.add_child(l); linha.add_child(sl); box.add_child(linha)
	return box

## Fechar o jogo (botão Sair ou fechar a janela): para e solta música, ambiente e efeitos e só então encerra, alguns
## quadros depois. Antes a música do menu ainda tocava quando a Godot desmontava o servidor de áudio, e o log de saída
## acusava "4 ObjectDB instances were leaked" / "2 resources still in use" (menu.ogg).
func sair() -> void:
	_parar_tudo()
	await get_tree().create_timer(0.15).timeout
	_parar_tudo()   # de novo: o clique do próprio botão Sair toca "ui_confirmar" depois deste sinal
	await get_tree().process_frame
	get_tree().quit()

func _parar_tudo() -> void:
	for p in _m + _pool:
		p.stop(); p.stream = null
	if is_instance_valid(_amb): _amb.stop(); _amb.stream = null
	_cache.clear(); _musica_nome = ""

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST: sair()
