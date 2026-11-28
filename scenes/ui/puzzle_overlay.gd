class_name PuzzleOverlay
extends Control

## Prancheta do aparelho com o mini puzzle do problema, entre a entrega e a construção.
## Uso: mostrar(problema, opcao). Emite resolvido quando o puzzle termina ou é pulado.
## Sem puzzle no ProblemaData, emite resolvido na hora.

signal resolvido

@export_group("Folha")
@export var tamanho_folha := Vector2(640, 356)
@export var cor_papel := Color(0.06, 0.2, 0.38, 0.97)
@export var cor_linha := Color(0.55, 0.85, 1.0)
@export var passo_grade := 12.0
@export_group("Textos")
## %s vira o título do puzzle.
@export var texto_titulo := "APARELHO  ·  PLANTA DA OBRA  ·  %s"
@export var texto_resolvido := "PLANTA MONTADA  ·  a aldeia vai construir"
@export_group("Ritmo")
@export var duracao_desenho := 0.5
## Segundos até aparecer o botão de pular o puzzle. 0 nunca mostra.
@export var tempo_para_pular := 40.0
## Quanto tempo o puzzle resolvido fica na tela antes da obra começar.
@export var pausa_ao_resolver := 1.3

var _revelado := 0.0:
	set(valor):
		_revelado = valor
		queue_redraw()
var _brilho := 0.0:
	set(valor):
		_brilho = valor
		queue_redraw()
var _puzzle: Puzzle
var _conteudo: VBoxContainer
var _titulo: Label
var _instrucao: Label
var _area: CenterContainer
var _status: Label
var _recomecar: Button
var _pular: Button
var _terminando := false
var _abertura := 0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	# Segura os cliques: nada no mundo reage enquanto a prancheta está aberta.
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()
	_conteudo = VBoxContainer.new()
	_conteudo.add_theme_constant_override("separation", 6)
	add_child(_conteudo)
	_titulo = _label(13, cor_linha)
	_conteudo.add_child(_titulo)
	_instrucao = _label(12, Color(0.9, 0.96, 1.0))
	_instrucao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_conteudo.add_child(_instrucao)
	_area = CenterContainer.new()
	_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_conteudo.add_child(_area)
	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 8)
	_conteudo.add_child(rodape)
	_status = _label(12, cor_linha)
	_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rodape.add_child(_status)
	_recomecar = _botao("Recomeçar", func() -> void:
		if _puzzle and not _terminando:
			_puzzle.recomecar())
	rodape.add_child(_recomecar)
	_pular = _botao("Pular", func() -> void:
		if _puzzle and not _terminando:
			_puzzle.resolver_sozinho())
	rodape.add_child(_pular)
	resized.connect(_posicionar)


func mostrar(problema: ProblemaData, opcao: OpcaoData) -> void:
	_abertura += 1
	var abertura := _abertura
	_terminando = false
	_tirar_puzzle()
	if problema.puzzle:
		var cena := problema.puzzle.instantiate()
		_puzzle = cena as Puzzle
		if not _puzzle:
			push_warning("O puzzle de %s não estende Puzzle." % problema.id)
			cena.free()
	if not _puzzle:
		resolvido.emit.call_deferred()
		return
	_area.add_child(_puzzle)
	_puzzle.status_mudou.connect(func(texto: String) -> void: _status.text = texto)
	_puzzle.resolvido.connect(_ao_resolver)
	_puzzle.comecar(opcao)
	_titulo.text = texto_titulo % _puzzle.titulo
	_instrucao.text = _puzzle.instrucao
	_recomecar.disabled = false
	_pular.disabled = false
	_pular.hide()
	modulate.a = 1.0
	_conteudo.modulate.a = 0.0
	_revelado = 0.0
	_brilho = 0.0
	show()
	_posicionar()
	get_tree().call_group("sfx", "tocar_blueprint")
	var tween := create_tween()
	tween.tween_property(self, "_revelado", 1.0, duracao_desenho).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_conteudo, "modulate:a", 1.0, 0.2)
	if tempo_para_pular > 0.0:
		get_tree().create_timer(tempo_para_pular).timeout.connect(func() -> void:
			if abertura == _abertura and not _terminando and visible:
				_pular.show())


func _ao_resolver() -> void:
	if _terminando:
		return
	_terminando = true
	var abertura := _abertura
	_recomecar.disabled = true
	_pular.disabled = true
	_status.text = texto_resolvido
	get_tree().call_group("sfx", "tocar_puzzle_resolvido")
	var tween := create_tween()
	tween.tween_property(self, "_brilho", 1.0, 0.12)
	tween.tween_property(self, "_brilho", 0.0, 0.5)
	tween.tween_interval(maxf(0.0, pausa_ao_resolver - 0.62))
	tween.tween_property(self, "modulate:a", 0.0, 0.25)
	await tween.finished
	if abertura != _abertura:
		return
	hide()
	modulate.a = 1.0
	_tirar_puzzle()
	resolvido.emit()


func _tirar_puzzle() -> void:
	if _puzzle:
		# Remove na hora para o container não somar o puzzle antigo ao novo.
		_area.remove_child(_puzzle)
		_puzzle.queue_free()
		_puzzle = null


func _folha() -> Rect2:
	var tamanho := tamanho_folha.min(size - Vector2(24, 24))
	return Rect2((size - tamanho) * 0.5, tamanho)


func _posicionar() -> void:
	if not _conteudo:
		return
	var folha := _folha().grow(-14.0)
	# A instrução quebra linha pela própria largura. Na primeira abertura ela ainda
	# tem largura 0, mede uma letra por linha e o puzzle sai da folha. Dá a largura
	# certa e descarta a medida antiga antes de montar a coluna.
	_instrucao.size.x = folha.size.x
	_instrucao.update_minimum_size()
	_conteudo.position = folha.position
	# Volta ao tamanho da folha; o container nunca encolhe sozinho.
	_conteudo.size = Vector2.ZERO
	_conteudo.size = folha.size


func _draw() -> void:
	var folha := _folha()
	var largura := folha.size.x * _revelado
	if largura <= 0.0:
		return
	var papel := Rect2(folha.position, Vector2(largura, folha.size.y))
	draw_rect(papel, cor_papel)
	var fina := Color(cor_linha, 0.1)
	var grossa := Color(cor_linha, 0.22)
	var x := 0.0
	var i := 0
	while x <= largura:
		draw_line(folha.position + Vector2(x, 0), folha.position + Vector2(x, folha.size.y), grossa if i % 4 == 0 else fina)
		x += passo_grade
		i += 1
	var y := 0.0
	i = 0
	while y <= folha.size.y:
		draw_line(folha.position + Vector2(0, y), folha.position + Vector2(largura, y), grossa if i % 4 == 0 else fina)
		y += passo_grade
		i += 1
	draw_rect(papel, Color(cor_linha, 0.7), false, 1.0)
	if _revelado < 1.0:
		draw_line(folha.position + Vector2(largura, 0), folha.position + Vector2(largura, folha.size.y), cor_linha, 2.0)
	# Clarão quando a planta fica pronta.
	if _brilho > 0.0:
		draw_rect(papel, Color(cor_linha, 0.22 * _brilho))
		draw_rect(papel.grow(2.0), Color(cor_linha, _brilho), false, 2.0)


func _label(tamanho: int, cor: Color) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", tamanho)
	label.add_theme_color_override("font_color", cor)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _botao(texto: String, acao: Callable) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.add_theme_font_size_override("font_size", 12)
	botao.focus_mode = Control.FOCUS_NONE
	botao.pressed.connect(acao)
	return botao
