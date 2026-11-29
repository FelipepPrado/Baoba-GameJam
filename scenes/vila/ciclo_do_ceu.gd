extends Node

## Avança o céu a cada problema resolvido:
## 0 resolvidos = Manhã, 1 resolvido = Pôr do sol, 2+ resolvidos = Noite.
## Quando entra em "Noite", faz a transição suave para o céu estrelado com lua.

const TEXTURA_CEU_NOTURNO := preload("res://assets/placeholder/aldeia/ceu_noturno.svg")

@export var fases: Array[FaseDoCeu] = []
@export var duracao_transicao := 2.5
## O sol anda mais devagar que a troca de cor, para o jogador ver o movimento.
@export var duracao_do_sol := 4.0
@export var cor_personagens_noite := Color(0.82, 0.86, 0.94, 1.0)
## Só para testar no editor: soma este valor à fase atual.
@export var avancar_para_teste := 0

var _tween: Tween
var _ceu_noturno: Sprite2D


func _ready() -> void:
	_garantir_ceu_noturno()
	Events.construcao_concluida.connect(func(_p: ProblemaData) -> void: _aplicar(false))
	_aplicar(true)


func indice_atual() -> int:
	if fases.is_empty():
		return 0
	return clampi(GameState.resolvidos.size() + avancar_para_teste, 0, fases.size() - 1)


func fase_atual() -> FaseDoCeu:
	if fases.is_empty():
		return null
	return fases[indice_atual()]


func eh_noite() -> bool:
	var fase := fase_atual()
	return fase != null and fase.nome == "Noite"


func _garantir_ceu_noturno() -> void:
	if _ceu_noturno:
		return
	var pai := get_parent()
	var camada_ceu := pai.get_node_or_null("Cenario/Ceu") as Node2D if pai else null
	if not camada_ceu:
		return
	_ceu_noturno = Sprite2D.new()
	_ceu_noturno.name = "ArteNoite"
	_ceu_noturno.texture = TEXTURA_CEU_NOTURNO
	_ceu_noturno.modulate.a = 0.0
	var arte_dia := camada_ceu.get_node_or_null("Arte")
	camada_ceu.add_child(_ceu_noturno)
	if arte_dia:
		camada_ceu.move_child(_ceu_noturno, arte_dia.get_index() + 1)


func _aplicar(imediato: bool) -> void:
	var fase := fase_atual()
	if not fase:
		return
	_garantir_ceu_noturno()
	var noite := eh_noite()
	var alfa_noite := 1.0 if noite else 0.0
	var cor_chars := cor_personagens_noite if noite else Color.WHITE

	if _tween:
		_tween.kill()
	if not imediato:
		_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)

	for camada: CamadaDoCenario in get_tree().get_nodes_in_group(CamadaDoCenario.GRUPO):
		var cor := fase.cor(camada.luz)
		if noite and (camada.name == "Nuvens" or camada.name == "NuvensFrente"):
			cor = Color(0.36, 0.42, 0.58, 0.45)
		if imediato:
			camada.modulate = cor
		else:
			_tween.tween_property(camada, "modulate", cor, duracao_transicao)

	if _ceu_noturno:
		if imediato:
			_ceu_noturno.modulate.a = alfa_noite
		else:
			_tween.tween_property(_ceu_noturno, "modulate:a", alfa_noite, duracao_transicao)

	_tingir_personagens(cor_chars, imediato)

	var sol := get_tree().get_first_node_in_group("sol") as Node2D
	if not sol:
		return
	if imediato:
		sol.position = fase.posicao_do_sol
		sol.modulate.a = 0.0 if noite else 1.0
	else:
		_tween.tween_method(func(p: Vector2) -> void: sol.position = p.round(),
				sol.position, fase.posicao_do_sol, duracao_do_sol)
		_tween.tween_property(sol, "modulate:a", 0.0 if noite else 1.0, duracao_transicao)


func _tingir_personagens(cor: Color, imediato: bool) -> void:
	var pai := get_parent()
	if not pai:
		return
	var alvos: Array[CanvasItem] = []
	var player_vis := pai.get_node_or_null("Player/Visual") as CanvasItem
	if player_vis:
		alvos.append(player_vis)
	for morador: Node in get_tree().get_nodes_in_group("moradores"):
		var vis := morador.get_node_or_null("Visual") as CanvasItem
		if vis:
			alvos.append(vis)
	for item: CanvasItem in alvos:
		if imediato:
			item.modulate = cor
		elif _tween:
			_tween.tween_property(item, "modulate", cor, duracao_transicao)
