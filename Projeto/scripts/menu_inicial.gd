extends Control
## Menu principal: Olimpo ao fundo com movimento lento, título em Cinzel, botões no estilo da HUD,
## Continuar (última área visitada), Novo jogo (com confirmação e escolha da dificuldade), Controles e Sair.
@onready var estado = get_node("/root/EstadoTeste")
const NOMES_FASE := {"afrodite": "Afrodite", "ares": "Ares", "hades": "Hades", "poseidon": "Poseidon", "zeus": "Zeus"}
var _camadas: Array = []
var _t: float = 0.0

func _ready() -> void:
	Audio.ambiente("", 0.0)  # menu sem som de ambiente
	get_tree().paused = false
	theme = UiEstilo.tema()
	_montar_fundo()
	for n in ["Caixa", "Controles"]: get_node(n).hide()
	$Escurecer.color = Color(0.03, 0.02, 0.06, 0.45)
	var titulo: Label = $Titulo
	titulo.text = "ASCENSÃO AO OLIMPO"; titulo.position = Vector2(0, 110); titulo.size = Vector2(1280, 90)
	titulo.add_theme_font_override("font", UiEstilo.fonte_titulo(900)); titulo.add_theme_font_size_override("font_size", 66)
	titulo.add_theme_color_override("font_color", UiEstilo.OURO); titulo.add_theme_constant_override("shadow_offset_x", 3); titulo.add_theme_constant_override("shadow_offset_y", 4)
	titulo.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	var sub: Label = $Subtitulo
	sub.text = "Cinco deuses. Cinco essências. Uma escolha."; sub.position = Vector2(0, 196); sub.size = Vector2(1280, 40)
	sub.add_theme_font_size_override("font_size", 24)
	var x := 640 - 170
	var botoes := [[$Continuar, "Continuar"], [$Novo, "Novo jogo"]]
	var ctl := Button.new(); ctl.name = "BotaoControles"; add_child(ctl); botoes.append([ctl, "Controles"])
	ctl.pressed.connect(func():
		var tc := Control.new(); tc.set_script(load("res://scripts/tela_controles.gd")); tc.name = "TelaControles"; add_child(tc)
		tc.fechou.connect(func(): get_node("Ajuda").text = Controles.resumo(); ctl.grab_focus()))
	botoes.append([$Sair, "Sair"])
	for i in botoes.size():
		var b: Button = botoes[i][0]; b.text = botoes[i][1]
		b.position = Vector2(x, 252 + i * 62); b.size = Vector2(340, 54)
	var concluida: bool = estado.jornada_concluida
	var tem_jogo: bool = estado.cena_atual != "" or concluida
	if concluida: $Continuar.text = "Rever o final"
	$Continuar.disabled = not tem_jogo
	$Continuar.pressed.connect(continuar)
	$Novo.pressed.connect(novo)
	$Sair.pressed.connect(func(): Audio.sair())
	$ConfirmarNovo.dialog_text = "A jornada concluída será apagada e recomeça no Jardim de Afrodite." if estado.jornada_concluida else "O progresso salvo será apagado e a jornada recomeça no Jardim de Afrodite."
	$ConfirmarNovo.ok_button_text = "Começar do zero"
	$ConfirmarNovo.confirmed.connect(_abrir_escolha)
	var info: Label = $Estado
	info.position = Vector2(0, 654); info.size = Vector2(1280, 30); info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_font_size_override("font_size", 18)
	info.text = "Jornada concluída · 5 de 5 essências · Novo jogo recomeça no Jardim" if concluida else ("Jornada salva · Fase de %s · %d de 5 essências · %s" % [NOMES_FASE.get(estado.fase_id, "Afrodite"), estado.fase_essencia, estado.NOMES_DIFICULDADE[estado.dificuldade]]) if tem_jogo else "Nenhuma jornada salva"
	var ajuda := Label.new(); ajuda.text = Controles.resumo(); ajuda.name = "Ajuda"; ajuda.position = Vector2(0, 688); ajuda.size = Vector2(1280, 30)
	ajuda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ajuda.modulate = Color(1, 1, 1, 0.7); ajuda.add_theme_font_size_override("font_size", 17); add_child(ajuda)
	_montar_escolha()
	var vol := Audio.criar_controles_volume(); vol.position = Vector2(640 - 190, 578); add_child(vol)
	move_child(_escolha, -1)
	Audio.ligar_botoes(self); Audio.musica("menu")
	(($Continuar as Button) if tem_jogo else ($Novo as Button)).grab_focus()

func _montar_fundo() -> void:
	# Olimpo (área 09) em camadas, com deriva lenta; depois do final, a folha de bronze do desfecho escolhido
	var cen: Node2D = $Cenario
	for c in cen.get_children(): c.hide()
	var f: String = "res://assets/historia/menu_%s.jpg" % estado.ramo_final
	if estado.jornada_concluida and estado.ramo_final != "" and ResourceLoader.exists(f):
		var s := Sprite2D.new(); s.texture = load(f); s.centered = true; s.position = Vector2(640, 360); s.name = "FundoFinal"
		s.scale = Vector2(1280.0 / s.texture.get_width(), 720.0 / s.texture.get_height()) * 1.06
		cen.add_child(s); _camadas.append([s, 0.006]); return
	for d in [["res://assets/cenario/zeus/area09_L1_ceu.png", 0.004], ["res://assets/cenario/zeus/area09_L2_meio.png", 0.012], ["res://assets/cenario/zeus/area09_L3_frente.png", 0.025]]:
		var s := Sprite2D.new(); s.texture = load(d[0]); s.centered = true; s.position = Vector2(640, 360)
		s.scale = Vector2(1280.0 / s.texture.get_width(), 720.0 / s.texture.get_height()) * 1.08
		cen.add_child(s); _camadas.append([s, d[1]])

func _process(delta: float) -> void:
	_t += delta
	for c in _camadas:
		c[0].position.x = 640 + sin(_t * 0.15) * 1280 * c[1] * 2.5

func continuar() -> void:
	if estado.jornada_concluida:  # rever o final: reproduz a escolha registrada (saves antigos sem escolha: a escolha volta)
		get_tree().change_scene_to_file("res://cenas/historia/epilogo.tscn"); return
	if estado.cena_atual != "":
		get_tree().change_scene_to_file(estado.cena_atual)

func novo() -> void:
	if estado.cena_atual != "" or estado.jornada_concluida:
		$ConfirmarNovo.popup_centered()
	else:
		_abrir_escolha()

## Escolha da dificuldade (só no Novo jogo; fica salva e não muda durante a jornada).
var _escolha: Control
const DESC_DIFICULDADE := [  # quebras de linha à mão (a caixa tem largura fixa)
	"Como o jogo foi pensado para aprender: dicas na tela,\n\"ATAQUE!\" na hora de contra-atacar e o caminho destacado.",
	"Sem dicas nem destaques: só as marcas no chão\nmostram onde cada golpe vai cair.",
	"Como o Médio, mas os deuses avisam menos antes de golpear,\nse recuperam mais rápido e cada golpe deles tira 2 corações."]

func _montar_escolha() -> void:
	_escolha = Control.new(); _escolha.set_anchors_preset(Control.PRESET_FULL_RECT); _escolha.hide(); add_child(_escolha)
	var escuro := ColorRect.new(); escuro.color = Color(0, 0, 0, 0.6); escuro.set_anchors_preset(Control.PRESET_FULL_RECT); _escolha.add_child(escuro)
	var p := UiEstilo.painel(); p.position = Vector2(220, 60); p.size = Vector2(840, 560); _escolha.add_child(p)
	var t := UiEstilo.rotulo_titulo("ESCOLHA A DIFICULDADE", 34); t.position = Vector2(0, 36); t.size = Vector2(840, 50); t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; p.add_child(t)
	var aviso := Label.new(); aviso.text = "Vale para a jornada inteira (para trocar, comece um novo jogo)."; aviso.position = Vector2(0, 86); aviso.size = Vector2(840, 26)
	aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; aviso.modulate = Color(1, 1, 1, 0.75); aviso.add_theme_font_size_override("font_size", 16); p.add_child(aviso)
	for i in 3:
		var b := Button.new(); b.name = "Dif%d" % i; b.text = estado.NOMES_DIFICULDADE[i]; b.position = Vector2(70, 128 + i * 112); b.size = Vector2(220, 56); p.add_child(b)
		b.pressed.connect(_iniciar_novo.bind(i))
		var d := Label.new(); d.text = DESC_DIFICULDADE[i]; d.position = Vector2(310, 122 + i * 112); d.size = Vector2(500, 68)
		d.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; d.add_theme_font_size_override("font_size", 17); p.add_child(d)
	var v := Button.new(); v.name = "Voltar"; v.text = "Voltar"; v.position = Vector2(470, 640); v.size = Vector2(340, 56); _escolha.add_child(v)
	v.pressed.connect(func(): _escolha.hide(); $Novo.grab_focus())
	Audio.ligar_botoes(_escolha)

func _abrir_escolha() -> void:
	_escolha.show(); (_escolha.find_child("Dif0", true, false) as Button).grab_focus()

func _iniciar_novo(dif: int = 0) -> void:
	estado.dificuldade = dif
	estado.limpar()
	get_tree().change_scene_to_file("res://cenas/historia/abertura.tscn")  # abertura → Jardim
