class_name Morador
extends Area2D

enum TipoDica { POSICAO, FORMATO, REFERENCIA }
@export var problema: ProblemaData
## Animações do morador (precisa de "idle"), em assets/sprites/personagens/.
@export var animacoes: SpriteFrames
## Quanto o ritmo da animação pode variar entre os moradores (0,15 = ±15%).
@export_range(0.0, 0.5) var variacao_ritmo := 0.15
@export var tipo_dica: TipoDica

const ESTRELA_ENTREGA: Array[String] = [
	"...1...",
	"...1...",
	".11211.",
	"1122211",
	".11211.",
	"..1.1..",
	".1...1.",
]

var _tempo := 0.0
var _fase := 0.0
var _dica_dada := false
var _mostrar_estrela := false
var _player: Node2D
@onready var visual: AnimatedSprite2D = $Visual
@onready var status_label: Label = $Status
@onready var _altura_status: float = status_label.position.y

func _ready() -> void:
	visual.sprite_frames = animacoes
	visual.play(&"idle")
	# Cada morador começa num quadro sorteado e num ritmo um pouco diferente,
	# para não se mexerem juntos.
	if animacoes:
		visual.frame = randi() % maxi(1, animacoes.get_frame_count(&"idle"))
		visual.speed_scale = randf_range(1.0 - variacao_ritmo, 1.0 + variacao_ritmo)
	_fase = position.x * 0.03
	_player = get_parent().get_node_or_null("Player") as Node2D
	Events.conversa_iniciada.connect(func(p: ProblemaData) -> void: if p == problema: _pular())
	Events.opcao_escolhida.connect(_on_nova_busca)
	Events.objeto_encontrado.connect(_atualizar_status)
	Events.construcao_iniciada.connect(func(_p: ProblemaData, _o: OpcaoData) -> void: _atualizar_status())
	Events.construcao_concluida.connect(func(_p: ProblemaData) -> void: _atualizar_status())
	_atualizar_status()

## Pulinho quando o jogador puxa conversa (só mexe em position.y do Visual).
func _pular() -> void:
	var base: float = visual.position.y
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(visual, "position:y", base - 5.0, 0.11).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual, "position:y", base, 0.11).set_ease(Tween.EASE_IN)

func _process(delta: float) -> void:
	_tempo += delta
	if status_label.visible:
		status_label.position.y = _altura_status + sin(_tempo * 4.2 + _fase) * 2.5
	if _mostrar_estrela:
		queue_redraw()
	if _player and absf(_player.position.x - position.x) <= 120.0:
		visual.flip_h = _player.position.x < position.x

func _draw() -> void:
	if not _mostrar_estrela:
		return
	var px := 1.4
	var ox := -3.5 * px
	var oy := _altura_status + 4.0 + sin(_tempo * 4.2 + _fase) * 2.5
	var contorno := Color(0.05, 0.08, 0.06, 0.96)
	var base := Color(0.56, 0.98, 0.64)
	var luz := Color(0.90, 1.0, 0.88)
	for y in ESTRELA_ENTREGA.size():
		for x in ESTRELA_ENTREGA[y].length():
			if ESTRELA_ENTREGA[y][x] != ".":
				draw_rect(Rect2(ox + (x - 1) * px, oy + (y - 1) * px, 3.0 * px, 3.0 * px), contorno)
	for y in ESTRELA_ENTREGA.size():
		for x in ESTRELA_ENTREGA[y].length():
			var c := ESTRELA_ENTREGA[y][x]
			if c != ".":
				draw_rect(Rect2(ox + x * px, oy + y * px, px, px), luz if c == "2" else base)

func _on_nova_busca(_p: ProblemaData, _o: OpcaoData) -> void:
	_dica_dada = false
	_atualizar_status()

func _atualizar_status() -> void:
	_mostrar_estrela = false
	match GameState.etapa:
		GameState.Etapa.LIVRE:
			if not GameState.resolvidos.has(problema.id):
				status_label.text = "!"
				status_label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.42))
				status_label.show()
			else:
				status_label.hide()
		GameState.Etapa.BUSCANDO:
			if not _dica_dada:
				status_label.text = "?"
				status_label.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
				status_label.show()
			else:
				status_label.hide()
		GameState.Etapa.RETORNANDO:
			status_label.hide()
			_mostrar_estrela = GameState.ativo == problema
		_:
			status_label.hide()
	queue_redraw()

## O que o morador diz enquanto o jogador procura o objeto da opção ativa.
## Quem pediu a obra e quem já tem a sua pronta seguem o roteiro (dica_propria e
## dicas_para_outros); os outros comentam a obra em andamento e dão a pista do seu tipo.
func dica(opcao: OpcaoData) -> String:
	_dica_dada = true
	_atualizar_status()
	var roteiro := _dica_do_roteiro(opcao)
	if not roteiro.is_empty():
		return roteiro.replace("[local]", opcao.local)
	if opcao.comentario_em_andamento.is_empty():
		return _pista_do_tipo(opcao)
	return "%s\n\n%s" % [opcao.comentario_em_andamento, _pista_do_tipo(opcao)]

## Versão curta da dica, para a lista de pistas do HUD.
func pista(opcao: OpcaoData) -> String:
	if _dica_do_roteiro(opcao).is_empty() or opcao.local.is_empty():
		return _pista_do_tipo(opcao)
	return opcao.local.left(1).to_upper() + opcao.local.substr(1)

func _dica_do_roteiro(opcao: OpcaoData) -> String:
	if GameState.ativo == problema:
		return opcao.dica_propria
	var minha: OpcaoData = GameState.resolvidos.get(problema.id)
	if minha and GameState.ativo:
		return minha.dicas_para_outros.get(GameState.ativo.id, "")
	return ""

func _pista_do_tipo(opcao: OpcaoData) -> String:
	match tipo_dica:
		TipoDica.POSICAO: return opcao.dica_posicao
		TipoDica.FORMATO: return opcao.dica_formato
		_: return opcao.dica_referencia
