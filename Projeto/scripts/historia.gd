extends Control
## Telas de história (abertura e epílogo): ilustração do cenário com zoom lento, texto que surge aos poucos,
## avançar com Espaço/J/Enter/clique, Esc pula. O epílogo tem a escolha final (o "Uma escolha" do menu).
## Fonte: Drive/_doc_base_/Historia_Completa.pdf (prólogo e desfecho), resumidos.
@export_enum("abertura", "epilogo") var modo: String = "abertura"

const C := "res://assets/cenario/"
const H := "res://assets/historia/"  # ilustrações (Drive/07_documentos/historia_ilustracoes)
## Prólogo (Fase 1, revisão de 26/11): a oficina com a mãe e a folha de bronze, os sonhos, Zeus tentando arrancar a
## força (o desabamento mata a mãe), a folha amassada nos escombros, a VOZ (sem nome: não revela Cronos) apontando os
## espelhos de Afrodite e a tarefa concreta. Chaves extras: "inset" (detalhe em moldura), "voz" (fala da voz, outro
## estilo e sussurro), "tarefa" (cartão de objetivo).
const ABERTURA := [
	{"fundo": H + "a1_oficina.jpg", "tom": Color(1, 1, 1), "inset": H + "a1b_folha.jpg", "texto": "Você consertava ferramentas com sua mãe. Quando a raiva vinha, ela batia duas vezes na bancada e esperava. No pescoço, levava a folha de bronze que você fez para ela."},
	{"fundo": H + "a2_sonhos.jpg", "tom": Color(1, 1, 1), "texto": "Vieram os sonhos: um gigante acorrentado e cinco luzes ao redor de um abismo. Ao acordar, algo pulsava no seu peito."},
	{"fundo": H + "a3_zeus_porta.jpg", "tom": Color(1, 1, 1), "raio": true, "texto": "Zeus surgiu à porta e tentou arrancar de você aquela força. Ela reagiu, e o raio partiu as vigas. A casa caiu sobre sua mãe."},
	{"fundo": H + "a4_ruinas.jpg", "tom": Color(1, 1, 1), "inset": H + "a1b_folha.jpg", "inset_tom": Color(0.55, 0.5, 0.55), "texto": "À noite, entre as pedras, você encontrou a folha de bronze, amassada. Então uma voz falou, clara pela primeira vez."},
	{"fundo": H + "a4_ruinas.jpg", "tom": Color(0.55, 0.45, 0.65), "voz": true, "texto": "— Os espelhos de Afrodite mostram o que seus olhos não viram. E podem mostrar o caminho até Zeus."},
	{"fundo": H + "a4_ruinas.jpg", "tom": Color(0.35, 0.3, 0.4), "tarefa": true, "texto": "Procure os espelhos no Jardim de Afrodite."},
]
## Epílogo (roteiro aprovado por Pedro em 29/11). Antes do nome, a VOZ interrompe em frases curtas no alto à esquerda
## (nunca sobre o texto, a moldura ou a escolha); depois da revelação, as falas dela levam o nome CRONOS.
## Chaves extras: "fala" (quem fala: cronos/heroi), "voz_diz" (interrupção curta), "revela" (a partir daqui: CRONOS),
## "marcas" (as cinco marcas em volta do emblema), "cartela" (resumo final, depois de um breve silêncio).
const EPILOGO := [
	{"fundo": H + "e6_poco.jpg", "tom": Color(1, 1, 1), "marcas": true, "voz_diz": "Mais fundo.", "texto": "O salão cedeu e você caiu por muito tempo. Lá embaixo, as cinco marcas no seu corpo iluminavam correntes grossas como colunas."},
	{"fundo": H + "e2_cronos_v14.jpg", "tom": Color(1, 1, 1), "voz_diz": "Olhe para mim.", "texto": "Acorrentado no fundo estava o gigante dos sonhos. Os olhos se abriram, e a voz que você ouvia desde o começo veio de dentro dele."},
	{"fundo": H + "e2_cronos_v14.jpg", "tom": Color(1, 0.92, 0.9), "revela": true, "texto": "Cronos. Era a voz desde o jardim."},
	{"fundo": H + "e2_cronos_v14.jpg", "tom": Color(1, 0.92, 0.9), "fala": "cronos", "texto": "— Filho. Você chegou."},
	{"fundo": H + "e2_cronos_v14.jpg", "tom": Color(1, 0.92, 0.9), "fala": "heroi", "texto": "— Você não é meu pai."},
	{"fundo": H + "e2_cronos_v14.jpg", "tom": Color(0.9, 0.82, 0.82), "fala": "cronos", "texto": "— Eu precisava de alguém que carregasse o fragmento que deixei nos seus antepassados. Alguém capaz de trazer as cinco chaves até aqui. Separadas, as essências me prendem; reunidas em você, invertem os selos."},
	{"fundo": H + "e7_folha_sinal.jpg", "tom": Color(1, 1, 1), "texto": "Na folha de bronze, sua mãe tinha gravado um sinal pequeno. O mesmo sinal estava riscado nas pedras da prisão, por quem fugiu do serviço de Cronos: os seus antepassados."},
	{"fundo": H + "e7_folha_sinal.jpg", "tom": Color(0.85, 0.82, 0.8), "fala": "heroi", "texto": "— Ela guardou o sinal de quem disse não."},
	{"fundo": H + "e2_cronos_v14.jpg", "tom": Color(0.7, 0.6, 0.62), "fala": "cronos", "marcas": true, "escolha": true, "texto": "— Fique imóvel. Há um lugar para você na nova era."},
]
const FINAL_ROMPER := [
	{"fundo": H + "e3_romper_v14.jpg", "tom": Color(1, 1, 1), "texto": "O Raio de Zeus atravessou o vínculo no seu peito. As cinco marcas se apagaram uma a uma, e a voz se calou no meio de uma palavra."},
	{"fundo": H + "e4_reconstruir_v14.jpg", "tom": Color(1, 1, 1), "texto": "As correntes já tinham se rompido: a era dos Titãs começou. Entre as ruínas, você ajudou a erguer uma viga. Consertar exige mais paciência que quebrar."},
	{"cartela": true, "texto": "Poderes: nenhum\nMarcas: cinco cicatrizes\nVoz: silêncio"},
]
const FINAL_ENTREGAR := [
	{"fundo": H + "e5_entregar_v14.jpg", "tom": Color(1, 1, 1), "texto": "Você ficou imóvel. As cinco essências deixaram o seu peito e correram para as correntes, que se partiram. Cronos cumpriu a promessa: um lugar ao lado do trono, como servo."},
	{"fundo": H + "e5_entregar_v14.jpg", "tom": Color(0.6, 0.5, 0.55), "texto": "A folha de bronze escorregou da sua mão. A era dos Titãs começou, e desde então você nunca mais ouviu os próprios pensamentos sem ouvir a voz dele."},
	{"cartela": true, "texto": "Poderes: a serviço de Cronos\nVoz: nunca mais em silêncio"},
]
const PREVIA := {
	"entregar": "Cronos fica com as cinco essências. Você ganha um lugar ao lado dele, e a voz nunca mais se cala.",
	"romper": "Segure %s por 2 s. O raio queima o vínculo e as cinco marcas: você perde todos os poderes, e a voz se cala."}
const CARGA_S := 2.0
const COR_MARCAS := [Color(1.0, 0.55, 0.75), Color(1.0, 0.5, 0.25), Color(0.4, 1.0, 0.6), Color(0.35, 0.7, 1.0), Color(1.0, 0.88, 0.4)]
const CENTRO_RAIO := Vector2(640, 250)

var paginas: Array = []
var indice: int = -1
var _fundo: TextureRect
var _tom: ColorRect
var _flash: ColorRect
var _texto: Label
var _quem: Label
var _dica: Label
var _faixa: Array = []
var _escolhas: HBoxContainer
var _btn_entregar: Button
var _btn_romper: Button
var _previa_romper: Label
var _confirmar: Panel
var _btn_confirma: Button
var _btn_volta: Button
var _barra: Label
var _cartela: Label
var _tw: Tween
var _saindo: bool = false
var _espera: bool = false     # silêncio antes da cartela / transferência: avançar não pula
var voz: CanvasLayer
var _cronos_nomeado: bool = false
## Escolha final: "" (fora dela) · "escolha" (os dois botões) · "aguarda" (Romper selecionado: espera um toque NOVO
## na tecla de magia) · "carga" (segurando; soltar cedo volta à escolha) · "confirmar" (Entregar: confirmação
## explícita) · "feito" (decisão salva; o desfecho toca).
var fase_escolha: String = ""
var carga: float = 0.0          # 0 → 1 em CARGA_S segurando a magia
var cancelamentos: int = 0      # testes
var _armado: bool = false
var _falas_carga: int = 0
var rever: bool = false         # "Rever o final": reproduz a escolha registrada, sem perguntar de novo
var _raio: Control
var _raio_estado := ""      # "", "pulsa", "romper", "entregar"
var _raio_t := 0.0
var _marcas: float = 0.0    # cinco marcas em volta do emblema (1 = acesas)
var _marcas_modo := ""      # "", "orbita", "apagam", "escorrem"
var _marcas_t := 0.0
var _tex_zeus: Texture2D
var _inset: TextureRect      # detalhe em moldura (a folha de bronze)
var _moldura: Panel
var _tw_inset: Tween
var _rotulo_tarefa: Label

func _ready() -> void:
	get_tree().paused = false
	set_anchors_preset(Control.PRESET_FULL_RECT); theme = UiEstilo.tema()
	var preto := ColorRect.new(); preto.color = Color.BLACK; preto.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(preto)
	_fundo = TextureRect.new(); _fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fundo.size = Vector2(1280, 720); _fundo.pivot_offset = Vector2(640, 360); add_child(_fundo)
	_tom = ColorRect.new(); _tom.set_anchors_preset(Control.PRESET_FULL_RECT); _tom.color = Color(0, 0, 0, 0.12); add_child(_tom)
	var faixa := ColorRect.new(); faixa.color = Color(0.02, 0.015, 0.01, 0.82); faixa.position = Vector2(0, 500); faixa.size = Vector2(1280, 220); add_child(faixa)
	var linha := ColorRect.new(); linha.color = UiEstilo.OURO; linha.position = Vector2(0, 500); linha.size = Vector2(1280, 2); add_child(linha)
	_texto = Label.new(); _texto.position = Vector2(150, 538); _texto.size = Vector2(980, 130); _texto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _texto.add_theme_font_size_override("font_size", 25); add_child(_texto)
	_quem = Label.new(); _quem.position = Vector2(150, 508); _quem.size = Vector2(980, 26); _quem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_quem.add_theme_font_override("font", UiEstilo.fonte_titulo(700)); _quem.add_theme_font_size_override("font_size", 18); add_child(_quem)
	_dica = Label.new(); _dica.position = Vector2(0, 680); _dica.size = Vector2(1280, 30); _dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.add_theme_font_size_override("font_size", 16); _dica.modulate = Color(1, 1, 1, 0.65); _dica.text = "Espaço  continuar      Esc  pular"; add_child(_dica)
	_faixa = [faixa, linha, _texto, _quem, _dica]
	_cartela = Label.new(); _cartela.position = Vector2(0, 240); _cartela.size = Vector2(1280, 240); _cartela.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cartela.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; _cartela.add_theme_font_override("font", UiEstilo.fonte_titulo(700)); _cartela.add_theme_font_size_override("font_size", 36)
	_cartela.add_theme_color_override("font_color", UiEstilo.OURO); _cartela.add_theme_constant_override("line_spacing", 14); _cartela.modulate.a = 0.0; add_child(_cartela)
	_montar_escolhas()
	_moldura = UiEstilo.painel(true); _moldura.position = Vector2(856, 40); _moldura.size = Vector2(380, 230); _moldura.modulate.a = 0.0; _moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_moldura)
	_inset = TextureRect.new(); _inset.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; _inset.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_inset.position = Vector2(16, 14); _inset.size = Vector2(348, 202); _moldura.add_child(_inset)
	_rotulo_tarefa = UiEstilo.rotulo_titulo("OBJETIVO", 22); _rotulo_tarefa.position = Vector2(0, 470); _rotulo_tarefa.size = Vector2(1280, 30)
	_rotulo_tarefa.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; _rotulo_tarefa.hide(); add_child(_rotulo_tarefa)
	_raio = Control.new(); _raio.set_anchors_preset(Control.PRESET_FULL_RECT); _raio.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_raio)
	_raio.draw.connect(_desenhar_raio); _tex_zeus = load("res://assets/portais/zeus/emblema.png")
	move_child(_escolhas, -1); move_child(_barra, -1); move_child(_confirmar, -1)
	_flash = ColorRect.new(); _flash.set_anchors_preset(Control.PRESET_FULL_RECT); _flash.color = Color(1, 1, 0.9, 0); _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(_flash)
	Audio.ligar_botoes(self)
	if modo == "abertura":
		paginas = ABERTURA.duplicate()
	else:
		voz = CanvasLayer.new(); voz.set_script(load("res://scripts/voz_interrompe.gd")); voz.name = "Voz"; add_child(voz)
		voz.posicionar(Vector2(40, 36), HORIZONTAL_ALIGNMENT_LEFT)
		paginas = EPILOGO.duplicate()
		rever = EstadoTeste.jornada_concluida and EstadoTeste.ramo_final != ""
		var veio_da_queda: bool = EstadoTeste.entrada_pendente == "queda"
		EstadoTeste.entrada_pendente = ""
		if rever:   # a escolha registrada no lugar dos botões
			var ult: Dictionary = paginas[-1].duplicate(); ult.erase("escolha"); ult["auto"] = EstadoTeste.ramo_final; paginas[-1] = ult
		elif not EstadoTeste.jornada_concluida:
			EstadoTeste.cena_atual = scene_file_path; EstadoTeste.salvar()   # sair antes da decisão: volta à escolha
			if not veio_da_queda:   # retomada pelo menu: direto à escolha, com o Raio disponível
				_cronos_nomeado = true; voz.rotulo = "CRONOS"
				indice = paginas.size() - 2
	Audio.musica("menu" if modo == "abertura" else "encerramento")
	_avancar()

func _montar_escolhas() -> void:
	_escolhas = HBoxContainer.new(); _escolhas.position = Vector2(120, 330); _escolhas.size = Vector2(1040, 150); _escolhas.alignment = BoxContainer.ALIGNMENT_CENTER
	_escolhas.add_theme_constant_override("separation", 40); _escolhas.hide(); add_child(_escolhas)
	for d in [["Entregar as essências", "entregar"], ["Romper com o Raio de Zeus", "romper"]]:
		var col := VBoxContainer.new(); col.custom_minimum_size = Vector2(470, 150); col.add_theme_constant_override("separation", 8); _escolhas.add_child(col)
		var b := Button.new(); b.text = d[0]; b.name = d[1].capitalize(); b.custom_minimum_size = Vector2(470, 60); col.add_child(b)
		var l := Label.new(); l.text = PREVIA[d[1]]; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size = Vector2(470, 70)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_font_size_override("font_size", 16)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); l.add_theme_constant_override("outline_size", 5); col.add_child(l)
		if d[1] == "entregar": _btn_entregar = b; b.pressed.connect(_pedir_confirmacao)
		else: _btn_romper = b; _previa_romper = l; b.pressed.connect(_selecionar_romper)
	_barra = Label.new(); _barra.position = Vector2(390, 390); _barra.size = Vector2(500, 28); _barra.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER   # texto da carga (a barra é desenhada)
	_barra.add_theme_font_size_override("font_size", 17); _barra.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9)); _barra.add_theme_constant_override("outline_size", 5)
	_barra.hide(); add_child(_barra)
	# confirmação (v14): a moldura de painel.png tem 48 px nas laterais e 44 px no topo/base; o texto e os botões ficam
	# dentro dessa área útil, com folga, para a primeira linha não encostar na borda dourada
	_confirmar = UiEstilo.painel(); _confirmar.position = Vector2(320, 236); _confirmar.size = Vector2(640, 260); _confirmar.hide(); add_child(_confirmar)   # acima do nome de quem fala (y≈520)
	var t := Label.new(); t.text = "Entregar as cinco essências a Cronos?\nNão há como desfazer."; t.position = Vector2(64, 60); t.size = Vector2(512, 72)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; t.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; t.add_theme_font_size_override("font_size", 22); _confirmar.add_child(t)
	_btn_confirma = Button.new(); _btn_confirma.text = "Entregar"; _btn_confirma.position = Vector2(84, 150); _btn_confirma.size = Vector2(216, 54); _confirmar.add_child(_btn_confirma)
	_btn_volta = Button.new(); _btn_volta.text = "Voltar"; _btn_volta.position = Vector2(340, 150); _btn_volta.size = Vector2(216, 54); _confirmar.add_child(_btn_volta)
	_btn_confirma.name = "ConfEntregar"; _btn_volta.name = "ConfVoltar"
	for b in [_btn_confirma, _btn_volta]:   # ← e → alternam só entre os dois; ↑ e ↓ não saem do painel
		for lado in ["left", "right", "top", "bottom"]: b.set("focus_neighbor_" + lado, NodePath("../ConfVoltar" if b == _btn_confirma else "../ConfEntregar"))
	for b in [_btn_confirma, _btn_volta]:   # no teclado o foco precisa ler de longe: o outro botão escurece
		b.self_modulate = Color(0.62, 0.6, 0.58)
		b.focus_entered.connect(func(): b.self_modulate = Color(1.12, 1.06, 0.95))
		b.focus_exited.connect(func(): b.self_modulate = Color(0.62, 0.6, 0.58))
	_btn_confirma.pressed.connect(_entregar_confirmado); _btn_volta.pressed.connect(_voltar_escolha)

func _avancar() -> void:
	if _saindo or _espera: return
	if _texto.visible_ratio < 1.0:  # primeiro toque completa o texto
		if _tw: _tw.kill()
		_texto.visible_ratio = 1.0; _mostrar_escolha(); return
	if indice >= 0 and paginas[indice].get("escolha", false): return  # espera a escolha
	if indice >= 0 and paginas[indice].has("auto"):   # rever o final: a escolha registrada acontece sozinha
		var ramo: String = paginas[indice].auto; paginas[indice] = paginas[indice].duplicate(); paginas[indice].erase("auto")
		_decidir(ramo); return
	indice += 1
	if indice >= paginas.size(): _terminar(); return
	var p: Dictionary = paginas[indice]
	if p.get("cartela", false): _mostrar_cartela(p); return
	var nova: Texture2D = _brasa() if p.fundo == "brasa" else _textura(p.fundo)
	var t := create_tween()
	if _fundo.texture != nova:
		t.tween_property(_fundo, "modulate:a", 0.0, 0.35 if indice > 0 else 0.0)
		t.tween_callback(func(): _fundo.texture = nova; _fundo.scale = Vector2.ONE)
		t.tween_property(_fundo, "modulate", Color(p.tom, 1.0), 0.6)
	else:
		t.tween_property(_fundo, "modulate", Color(p.tom, 1.0), 0.6)
	var z := create_tween(); z.tween_property(_fundo, "scale", Vector2(1.08, 1.08), 14.0).set_trans(Tween.TRANS_SINE)
	if p.get("raio", false):
		var f := create_tween(); f.tween_interval(0.7); f.tween_property(_flash, "color:a", 0.9, 0.05); f.tween_property(_flash, "color:a", 0.0, 0.5)
		f.tween_callback(func(): Audio.tocar("raio_queda", -4.0))
	if has_node("Fagulhas"): get_node("Fagulhas").emitting = p.fundo == "brasa"
	# detalhe em moldura (folha de bronze): entra devagar depois do fundo
	if _tw_inset and _tw_inset.is_valid(): _tw_inset.kill()  # avançar rápido não deixa a moldura da página anterior aparecer
	if p.has("inset"):
		_inset.texture = load(p.inset); _inset.modulate = p.get("inset_tom", Color.WHITE)
		_tw_inset = create_tween(); _tw_inset.tween_interval(0.9); _tw_inset.tween_property(_moldura, "modulate:a", 1.0, 0.6)
	else: _moldura.modulate.a = 0.0
	# quem fala: a voz (violeta, sem nome) e, depois da revelação, CRONOS (vermelho) ou VOCÊ (ouro)
	var fala: String = p.get("fala", "")
	_quem.text = {"cronos": "CRONOS", "heroi": "VOCÊ"}.get(fala, "")
	_quem.add_theme_color_override("font_color", Color(0.95, 0.45, 0.4) if fala == "cronos" else UiEstilo.OURO)
	var cor_texto := Color(1, 0.96, 0.88)
	if p.get("voz", false) or fala == "cronos": cor_texto = Color(0.82, 0.7, 1.0) if p.get("voz", false) else Color(1.0, 0.82, 0.78)
	elif p.get("tarefa", false): cor_texto = UiEstilo.OURO
	_texto.add_theme_color_override("font_color", cor_texto)
	_texto.add_theme_font_size_override("font_size", 30 if p.get("tarefa", false) or p.get("revela", false) else 25)
	if p.get("tarefa", false) or p.get("revela", false): _texto.add_theme_font_override("font", UiEstilo.fonte_titulo(700))
	else: _texto.remove_theme_font_override("font")
	_rotulo_tarefa.visible = p.get("tarefa", false)
	if p.get("voz", false): Audio.tocar("correntes_afundar", -14.0, 0.0); Audio.tocar("raio_dissipar", -18.0, 0.0)
	if p.get("tarefa", false): Audio.tocar("checkpoint", -6.0, 0.0); EstadoTeste.dicas_vistas["tarefa_prologo"] = true
	if p.get("revela", false):
		_cronos_nomeado = true; voz.rotulo = "CRONOS"; Audio.tocar("correntes_irromper", -8.0, 0.0)
	if voz and p.has("voz_diz") and not rever:   # a voz interrompe a narração (alto à esquerda; não cobre o texto)
		var frase: String = p.voz_diz; var pag: int = indice
		get_tree().create_timer(1.2).timeout.connect(func(): if is_instance_valid(voz) and indice == pag and not _cronos_nomeado: voz.dizer(frase))
	if p.get("marcas", false) and _marcas_modo == "":
		_marcas_modo = "orbita"; var tm := create_tween(); tm.tween_property(self, "_marcas", 1.0, 0.8)
	elif not p.get("marcas", false) and _marcas_modo == "orbita":
		var tm2 := create_tween(); tm2.tween_property(self, "_marcas", 0.0, 0.4); tm2.tween_callback(func(): _marcas_modo = "")
	_texto.text = p.texto; _texto.visible_ratio = 0.0; _escolhas.hide()
	_tw = create_tween(); _tw.tween_property(_texto, "visible_ratio", 1.0, p.texto.length() / 55.0); _tw.tween_callback(_mostrar_escolha)

func _textura(caminho: String) -> Texture2D:
	if ResourceLoader.exists(caminho): return load(caminho)
	return load(H + "e2_cronos_v14.jpg")   # ilustração nova ausente: não quebra a página

## Breve silêncio (música e voz param, a tela escurece) e então a cartela com o que restou.
func _mostrar_cartela(p: Dictionary) -> void:
	_espera = true
	Audio.musica("", 1.2)
	for n in _faixa: n.hide()
	_moldura.modulate.a = 0.0; _escolhas.hide()
	var t := create_tween(); t.tween_property(_fundo, "modulate", Color(0.08, 0.07, 0.08, 1.0), 1.2)
	t.tween_interval(1.4)
	t.tween_callback(func(): _cartela.text = p.texto; Audio.tocar("selo_absorver", -12.0, 0.0))
	t.tween_property(_cartela, "modulate:a", 1.0, 0.9)
	t.tween_callback(func():
		_espera = false; _dica.text = "Espaço  voltar ao menu"; _dica.show(); _texto.text = ""; _texto.visible_ratio = 1.0)

## Oficina destruída (sem ilustração): brilho de brasa e fagulhas subindo.
var _tex_brasa: Texture2D
func _brasa() -> Texture2D:
	if _tex_brasa == null:
		var g := Gradient.new(); g.colors = PackedColorArray([Color(0.55, 0.24, 0.08), Color(0.18, 0.07, 0.03), Color(0.02, 0.01, 0.01)]); g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		var t := GradientTexture2D.new(); t.gradient = g; t.fill = GradientTexture2D.FILL_RADIAL; t.fill_from = Vector2(0.5, 0.85); t.fill_to = Vector2(1.1, 0.0)
		t.width = 640; t.height = 360; _tex_brasa = t
		var p := CPUParticles2D.new(); p.position = Vector2(640, 520); p.amount = 70; p.lifetime = 5.0; p.preprocess = 4.0
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE; p.emission_rect_extents = Vector2(560, 10)
		p.direction = Vector2(0, -1); p.spread = 25; p.gravity = Vector2(0, -12); p.initial_velocity_min = 25; p.initial_velocity_max = 70
		p.scale_amount_min = 1.5; p.scale_amount_max = 3.5; p.color = Color(1, 0.6, 0.25, 0.9); p.name = "Fagulhas"
		add_child(p); move_child(p, _tom.get_index() + 1)
	return _tex_brasa

# ---------- a escolha ----------
func _mostrar_escolha() -> void:
	if indice < 0: return
	if paginas[indice].has("auto"):
		_raio_estado = "pulsa"; _raio_t = 0.0
		_dica.text = "Escolha registrada: %s      Espaço  continuar" % ("Romper com o Raio de Zeus" if paginas[indice].auto == "romper" else "Entregar as essências")
		return
	if not paginas[indice].get("escolha", false) or fase_escolha != "": return
	_voltar_escolha()
	_raio_t = 0.0; Audio.tocar("raio_carga", -10.0)

func _voltar_escolha() -> void:
	fase_escolha = "escolha"
	_confirmar.hide(); _barra.hide(); _escolhas.show(); carga = 0.0
	_previa_romper.text = PREVIA.romper % Controles.tecla("magia")
	_btn_romper.grab_focus()
	_dica.text = "Escolha      %s  selecionar Romper com o Raio de Zeus" % Controles.tecla("magia")
	_raio_estado = "pulsa"

func _selecionar_romper() -> void:
	if fase_escolha != "escolha": return
	fase_escolha = "aguarda"; carga = 0.0; _falas_carga = 0
	_armado = not Input.is_action_pressed("magia")   # a tecla que selecionou (ou presa) não conta: exige um toque novo
	_escolhas.hide(); _barra.text = "Segure %s" % Controles.tecla("magia"); _barra.show()
	_dica.text = "Segure  %s  para carregar o Raio      solte cedo ou Esc  voltar à escolha" % Controles.tecla("magia")
	Audio.tocar("ui_confirmar", -6.0)

func _pedir_confirmacao() -> void:
	if fase_escolha != "escolha": return
	fase_escolha = "confirmar"
	_escolhas.hide(); _confirmar.show(); _btn_volta.grab_focus()
	_dica.text = "Confirme a entrega      Esc  voltar à escolha"

func _entregar_confirmado() -> void:
	if fase_escolha != "confirmar": return
	_confirmar.hide()
	EstadoTeste.concluir_jornada("entregar")
	_decidir("entregar")

func _cancelar_carga() -> void:
	cancelamentos += 1
	Audio.tocar("raio_dissipar", -8.0)
	_voltar_escolha()

## Decisão tomada (ou reproduzida em "Rever o final"): efeito sobre o emblema e as marcas, depois o desfecho.
func _decidir(ramo: String) -> void:
	fase_escolha = "feito"; _espera = true
	_escolhas.hide(); _barra.hide(); _confirmar.hide(); _dica.text = ""
	_raio_estado = ramo; _raio_t = 0.0; _marcas_t = 0.0; _marcas = 1.0
	if ramo == "romper":
		Audio.musica("", 0.15); if voz: voz.parar()
		Audio.tocar("raio_queda", -2.0); Efeitos.tremer(10.0, 0.4)
		var f := create_tween(); f.tween_property(_flash, "color:a", 0.95, 0.05); f.tween_property(_flash, "color:a", 0.0, 0.7)
		_marcas_modo = "apagam"
	else:
		Audio.tocar("raio_dissipar", -4.0); Audio.tocar("correntes_afundar", -6.0)
		_marcas_modo = "escorrem"
		if voz and not rever: voz.dizer("Isso. Fique imóvel.", 2.0)
	await get_tree().create_timer(2.6 if ramo == "romper" else 3.0).timeout   # romper: o silêncio depois do raio · entregar: a transferência
	if not is_inside_tree(): return
	_espera = false; _marcas = 0.0; _marcas_modo = ""; fase_escolha = ""   # desfecho: páginas comuns de novo
	paginas = paginas.slice(0, indice + 1) + (FINAL_ROMPER if ramo == "romper" else FINAL_ENTREGAR)
	paginas[indice] = paginas[indice].duplicate(); paginas[indice].erase("escolha")
	_avancar()

func _process(delta: float) -> void:
	if fase_escolha == "aguarda":
		if not _armado:
			if not Input.is_action_pressed("magia"): _armado = true
		elif Input.is_action_just_pressed("magia"):
			fase_escolha = "carga"; carga = 0.0; Audio.tocar("raio_carga", -4.0)
	elif fase_escolha == "carga":
		if Input.is_action_pressed("magia"):
			carga = minf(carga + delta / CARGA_S, 1.0); _barra.text = "Carregando o Raio  %d%%" % int(carga * 100.0)
			var limites := [0.12, 0.45, 0.75]; var falas := ["Pare.", "Você vai morrer.", "Fique imóvel!"]
			if _falas_carga < 3 and carga >= limites[_falas_carga]:
				voz.dizer(falas[_falas_carga], 1.0); _falas_carga += 1; Efeitos.tremer(2.0 + 3.0 * _falas_carga, 0.2)
			if carga >= 1.0:
				EstadoTeste.concluir_jornada("romper")
				_decidir("romper")
		else: _cancelar_carga()
	if _raio_estado == "" and _marcas <= 0.0: return
	_raio_t += delta; _marcas_t += delta
	if _raio_estado != "pulsa" and _raio_t > 1.6: _raio_estado = ""
	_raio.queue_redraw()

func _desenhar_raio() -> void:
	var c := CENTRO_RAIO; var t := _raio_t
	if _marcas > 0.0:   # as cinco marcas em volta do emblema
		for i in 5:
			var ang: float = _marcas_t * 0.9 + TAU * i / 5.0
			var p := c + Vector2(cos(ang) * 120.0, sin(ang) * 46.0)
			var a: float = _marcas
			if _marcas_modo == "apagam": a = clampf(1.0 - (_marcas_t - 0.3 - 0.3 * i) * 3.0, 0.0, 1.0)
			elif _marcas_modo == "escorrem": p += Vector2(0, 260.0 * clampf(_marcas_t - 0.25 * i, 0.0, 1.5)); a = clampf(1.6 - _marcas_t * 0.5, 0.0, 1.0)
			var cor: Color = COR_MARCAS[i] if _marcas_modo != "apagam" or a > 0.6 else Color(0.35, 0.3, 0.3)
			_raio.draw_circle(p, 6.0, Color(cor, 0.9 * a)); _raio.draw_circle(p, 12.0, Color(cor, 0.22 * a))
			if _marcas_modo == "apagam" and a <= 0.0: _raio.draw_circle(p, 4.0, Color(0.3, 0.25, 0.25, 0.6))   # a cicatriz
	if _raio_estado == "": return
	var d: float = 92.0; var a: float = 1.0; var desce: float = 0.0
	if _raio_estado == "pulsa": d = 88.0 + 6.0 * sin(t * 6.0) + 30.0 * carga; a = minf(0.5 + t * 2.5, 1.0)
	elif _raio_estado == "romper": a = clampf(1.0 - (t - 0.35) * 2.0, 0.0, 1.0); d = 92.0 + 120.0 * clampf(t * 3.0, 0.0, 1.0)
	else: a = clampf(1.0 - t * 0.9, 0.0, 1.0); desce = 60.0 * t
	var cor_e := Color(1, 1, 1, a) if _raio_estado != "entregar" else Color(0.6, 0.6, 0.65, a)
	_raio.draw_circle(c + Vector2(0, desce), d * 0.62, Color(1.0, 0.92, 0.6, (0.18 + 0.3 * carga) * a))
	_raio.draw_texture_rect(_tex_zeus, Rect2(c + Vector2(0, desce) - Vector2(d, d) / 2.0, Vector2(d, d)), false, cor_e)
	if fase_escolha in ["aguarda", "carga"]:   # anel de progresso da carga em volta do emblema
		_raio.draw_arc(c, d * 0.72, -PI / 2, TAU - PI / 2, 64, Color(1, 1, 1, 0.18), 6.0, true)
		if carga > 0.0: _raio.draw_arc(c, d * 0.72, -PI / 2, -PI / 2 + TAU * carga, 64, Color(0.8, 0.92, 1.0, 0.95), 6.0, true)
	if fase_escolha in ["aguarda", "carga"]:   # barra de progresso sob o emblema
		var b := Rect2(440, 368, 400, 14)
		_raio.draw_rect(b.grow(2), Color(0, 0, 0, 0.7)); _raio.draw_rect(b, Color(1, 1, 1, 0.12))
		_raio.draw_rect(Rect2(b.position, Vector2(b.size.x * carga, b.size.y)), Color(0.8, 0.92, 1.0, 0.95))
		_raio.draw_rect(b.grow(2), UiEstilo.OURO, false, 1.5)
	if _raio_estado == "pulsa" or _raio_estado == "romper":  # arcos elétricos em volta do emblema
		for i in 5 + int(carga * 8.0):
			var ang: float = TAU * randf(); var r0: float = d * 0.45; var r1: float = d * (0.7 + 0.4 * randf())
			var pts := PackedVector2Array([c + Vector2.from_angle(ang) * r0])
			for k in 4: pts.append(c + Vector2.from_angle(ang + randf_range(-0.3, 0.3)) * lerpf(r0, r1, (k + 1) / 4.0))
			_raio.draw_polyline(pts, Color(0.8, 0.92, 1.0, 0.8 * a), 2.0, true)
	if _raio_estado == "romper" and t < 0.45:  # o raio cai do céu sobre o emblema (o golpe contra o vínculo)
		var pts := PackedVector2Array([Vector2(c.x + randf_range(-40, 40), 0)])
		for k in 9: pts.append(Vector2(c.x + randf_range(-36, 36), lerpf(0.0, c.y, (k + 1) / 9.0)))
		_raio.draw_polyline(pts, Color(0.75, 0.88, 1.0, 0.6), 14.0, true); _raio.draw_polyline(pts, Color(1, 1, 1, 1), 4.0, true)
	if _raio_estado == "entregar":  # faíscas escorrendo para baixo, apagando
		for i in 14:
			var f: float = fmod(i * 0.137 + t * 0.6, 1.0)
			_raio.draw_circle(c + Vector2(sin(i * 2.3) * 50.0, 30.0 + f * 160.0 + desce), 2.2, Color(1.0, 0.9, 0.55, a * (1.0 - f)))

func _unhandled_input(ev: InputEvent) -> void:
	var esc: bool = ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_ESCAPE
	match fase_escolha:
		"escolha":   # só os botões; a magia seleciona Romper (e a carga pede outro toque)
			if ev.is_action_pressed("magia") and not ev.is_echo(): _selecionar_romper(); accept_event()
			elif esc: accept_event()   # a decisão não é pulada
			return
		"aguarda", "carga":
			if esc: _cancelar_carga(); accept_event()
			return
		"confirmar":
			if esc: _voltar_escolha(); accept_event()
			return
		"feito":
			if _espera: return
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.keycode == KEY_ESCAPE: _pular(); accept_event()
		elif ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_J]: _avancar(); accept_event()
	elif ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		_avancar()

func _pular() -> void:
	if _espera: return
	if modo == "epilogo" and fase_escolha == "":
		# no epílogo, Esc leva direto à escolha (a decisão não é pulada; ao rever, à escolha registrada)
		var i := -1
		for k in paginas.size(): if paginas[k].get("escolha", false) or paginas[k].has("auto"): i = k
		if i >= 0 and indice < i:
			if _tw: _tw.kill()
			if not _cronos_nomeado: _cronos_nomeado = true; voz.rotulo = "CRONOS"
			indice = i - 1; _texto.visible_ratio = 1.0; _avancar(); return
	_terminar()

func _terminar() -> void:
	if _saindo: return
	_saindo = true
	if voz: voz.parar()
	var t := create_tween(); t.tween_property(self, "modulate", Color.BLACK, 0.6); await t.finished
	if modo == "abertura":
		get_tree().change_scene_to_file("res://cenas/teste_afrodite.tscn")
	else:
		get_tree().change_scene_to_file("res://cenas/menu_inicial.tscn")
