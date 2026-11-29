class_name ConversaNaCabana
extends Node2D

## Conversa calma entre o avô e o neto diante da cabana do avô, só com balões de fala.
## Usada pela intro e pelos finais: a cena filha chama `await tocar(falas)`.
## Linhas que começam com "Neto: " são do neto; as outras, do avô.
## Uma rubrica no começo da linha, como "(voz fraca) ...", não aparece: só deixa a fala mais lenta.
## Enter, espaço, E ou clique avançam; um botão discreto com confirmação permite pular.

signal _avancou

const PREFIXO_NETO := "Neto: "
## Nome que aparece no balão e que afina a voz (efeitos_sonoros.gd); o prefixo acima só marca a linha.
const NOME_NETO := "João"
const TEMA_UI := preload("res://scenes/ui/aldeia.tres")
const TEXTO_PULAR := "Pular »"
const TEXTO_CONFIRMAR_PULAR := "Confirmar pular »"

@export_group("Ritmo")
@export var letras_por_segundo := 30.0
## Ritmo das falas com rubrica entre parênteses.
@export var letras_por_segundo_lento := 14.0
@export var pausa_antes := 0.9
@export var pausa_depois := 1.2
@export var duracao_fade := 0.25

@export_group("Balão")
@export var largura_maxima := 220.0
## Distância, na tela, entre a cabeça do personagem e a ponta do balão.
@export var distancia_da_cabeca := 4.0
## Altura do personagem em pixels de arte (a cabeça fica acima da posição).
@export var altura_personagem := 22.0
@export var margem_tela := 8.0

var _falante: Node2D
var _nome_falante := "Avô"
var _ultimo_char_voz := -1
var _tween: Tween
var _aguardando := false
var _pulando := false
var _tempo := 0.0
var _botao_pular: Button

@onready var avo: AnimatedSprite2D = $Avo
@onready var neto: AnimatedSprite2D = $Neto
@onready var balao: Control = %Balao
@onready var painel: PanelContainer = %Painel
@onready var texto: Label = %Texto
@onready var ponta: Control = %Ponta
@onready var seguir: Label = %Seguir

## Mostra as falas uma por vez e volta quando a última for lida (ou a conversa for pulada).
func tocar(falas: Array[String]) -> void:
	EfeitosSonoros.garantir(get_tree())
	# Avô e neto respiram fora de compasso: quadro inicial e ritmo diferentes.
	for personagem: AnimatedSprite2D in [avo, neto]:
		personagem.frame = randi() % maxi(1, personagem.sprite_frames.get_frame_count(&"idle"))
		personagem.speed_scale = randf_range(0.85, 1.15)
	balao.modulate.a = 0.0
	seguir.hide()
	_montar_botao_pular()
	ponta.draw.connect(_desenhar_ponta)
	ponta.queue_redraw()
	await get_tree().create_timer(pausa_antes).timeout
	for linha in falas:
		if _pulando:
			break
		await _dizer(linha)
	if _botao_pular:
		_botao_pular.queue_free()
		_botao_pular = null
	if not _pulando:
		await get_tree().create_timer(pausa_depois).timeout

func _process(delta: float) -> void:
	_tempo += delta
	if seguir.visible:
		seguir.modulate.a = 0.45 + 0.35 * sin(_tempo * 3.0)
	_posicionar_balao()

func _unhandled_input(event: InputEvent) -> void:
	var avancar: bool = event.is_action_pressed("ui_accept") or event.is_action_pressed("interagir") \
		or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if avancar:
		if _botao_pular and _botao_pular.text != TEXTO_PULAR:
			_botao_pular.text = TEXTO_PULAR
		get_viewport().set_input_as_handled()
		_avancar()

func _montar_botao_pular() -> void:
	var camada := $Falas as CanvasLayer
	if not camada or _botao_pular:
		return
	_botao_pular = Button.new()
	_botao_pular.name = "BotaoPular"
	_botao_pular.theme = TEMA_UI
	_botao_pular.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_botao_pular.text = TEXTO_PULAR
	_botao_pular.focus_mode = Control.FOCUS_NONE
	_botao_pular.anchor_left = 1.0
	_botao_pular.anchor_right = 1.0
	_botao_pular.anchor_top = 1.0
	_botao_pular.anchor_bottom = 1.0
	_botao_pular.offset_left = -92.0
	_botao_pular.offset_right = -12.0
	_botao_pular.offset_top = -32.0
	_botao_pular.offset_bottom = -10.0
	_botao_pular.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_botao_pular.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_botao_pular.add_theme_font_size_override("font_size", 10)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.06, 0.11, 0.10, 0.65)
	normal.border_color = Color(0.35, 0.44, 0.38, 0.78)
	normal.set_border_width_all(1)
	normal.content_margin_left = 8.0
	normal.content_margin_right = 8.0
	normal.content_margin_top = 4.0
	normal.content_margin_bottom = 4.0
	var realce := normal.duplicate() as StyleBoxFlat
	realce.bg_color = Color(0.16, 0.27, 0.23, 0.92)
	realce.border_color = Color(0.89, 0.77, 0.50, 0.95)
	_botao_pular.add_theme_stylebox_override("normal", normal)
	_botao_pular.add_theme_stylebox_override("hover", realce)
	_botao_pular.add_theme_stylebox_override("pressed", realce)
	_botao_pular.pressed.connect(_clicar_pular)
	camada.add_child(_botao_pular)

func _clicar_pular() -> void:
	if not _botao_pular:
		return
	if _botao_pular.text != TEXTO_CONFIRMAR_PULAR:
		_botao_pular.text = TEXTO_CONFIRMAR_PULAR
		get_tree().call_group("sfx", "tocar_foco")
		return
	_pulando = true
	_avancar()

## Um clique faz uma coisa só: completa o texto que está aparecendo ou, se já
## está completo, passa para a próxima fala. Ao pular (Esc), faz as duas.
func _avancar() -> void:
	var esperando := _aguardando
	if _tween and _tween.is_running():
		_tween.custom_step(1000.0)
		if not _pulando:
			return
	if esperando or _aguardando:
		_aguardando = false
		_avancou.emit()

func _dizer(linha: String) -> void:
	var falante: Node2D = avo
	_nome_falante = "Avô"
	if linha.begins_with(PREFIXO_NETO):
		falante = neto
		_nome_falante = NOME_NETO
		linha = linha.trim_prefix(PREFIXO_NETO)
	var lento := false
	if linha.begins_with("(") and linha.find(")") != -1:
		lento = true
		linha = linha.substr(linha.find(")") + 1).strip_edges()

	_falante = falante
	_ultimo_char_voz = -1
	texto.text = linha
	texto.visible_ratio = 0.0
	var fonte := texto.get_theme_font("font")
	var tamanho := texto.get_theme_font_size("font_size")
	texto.custom_minimum_size.x = minf(fonte.get_string_size(linha, HORIZONTAL_ALIGNMENT_LEFT, -1, tamanho).x + 1.0, largura_maxima)
	painel.reset_size()

	var ritmo := letras_por_segundo_lento if lento else letras_por_segundo
	_tween = create_tween()
	_tween.tween_property(balao, "modulate:a", 1.0, duracao_fade)
	_tween.tween_method(_revelar_texto, 0.0, 1.0, maxf(0.1, linha.length() / ritmo))
	if _tween.is_running():
		await _tween.finished
	if _pulando:
		return

	seguir.show()
	_aguardando = true
	await _avancou
	seguir.hide()

	_tween = create_tween()
	_tween.tween_property(balao, "modulate:a", 0.0, duracao_fade)
	if _tween.is_running():
		await _tween.finished

func _revelar_texto(proporcao: float) -> void:
	texto.visible_ratio = proporcao
	var total := texto.text.length()
	var atual := int(proporcao * total)
	if atual - _ultimo_char_voz >= 4 and atual < total:
		_ultimo_char_voz = atual
		var c := texto.text[atual]
		if c != " " and c != "\n":
			get_tree().call_group("sfx", "tocar_voz", _nome_falante)


## O balão acompanha a cabeça de quem fala, sem sair da tela.
func _posicionar_balao() -> void:
	if not _falante:
		return
	painel.reset_size()
	var cabeca := _falante.global_position + Vector2(0.0, -altura_personagem)
	var alvo := get_viewport().get_canvas_transform() * cabeca
	var tela := get_viewport().get_visible_rect().size
	var tamanho := painel.size
	var x := clampf(alvo.x - tamanho.x * 0.5, margem_tela, maxf(margem_tela, tela.x - tamanho.x - margem_tela))
	var altura_ponta := ponta.size.y
	balao.position = Vector2(x, alvo.y - distancia_da_cabeca - altura_ponta - tamanho.y).round()
	ponta.position = Vector2(clampf(alvo.x - x - ponta.size.x * 0.5, 4.0, tamanho.x - ponta.size.x - 4.0), tamanho.y - 1.0).round()
	seguir.position = Vector2(tamanho.x - seguir.size.x - 3.0, tamanho.y - seguir.size.y + 1.0)

func _desenhar_ponta() -> void:
	var estilo := painel.get_theme_stylebox("panel") as StyleBoxFlat
	var cor := estilo.bg_color if estilo else Color.WHITE
	var s := ponta.size
	ponta.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0.0), Vector2(s.x * 0.5, s.y)]), cor)
