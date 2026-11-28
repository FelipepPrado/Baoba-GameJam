extends Node

## Avança o céu a cada problema resolvido: fase = número de resolvidos.
## Para editar cores ou adicionar etapas, mexa nos .tres de resources/ceu/.
@export var fases: Array[FaseDoCeu] = []
@export var duracao_transicao := 2.5
## Só para testar no editor: soma este valor à fase atual.
@export var avancar_para_teste := 0
@export_group("Camadas")
@export var ceu: CanvasItem
@export var distante: CanvasItem
@export var arvore: CanvasItem
@export var mundo: CanvasItem

var _tween: Tween


func _ready() -> void:
	Events.construcao_concluida.connect(func(_p: ProblemaData) -> void: _aplicar(false))
	_aplicar(true)


func fase_atual() -> FaseDoCeu:
	if fases.is_empty():
		return null
	return fases[clampi(GameState.resolvidos.size() + avancar_para_teste, 0, fases.size() - 1)]


func _aplicar(imediato: bool) -> void:
	var fase := fase_atual()
	if not fase:
		return
	var alvos := {ceu: fase.cor_ceu, distante: fase.cor_distante, arvore: fase.cor_arvore, mundo: fase.cor_mundo}
	if _tween:
		_tween.kill()
	if not imediato:
		_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	for camada: CanvasItem in alvos:
		if not camada:
			continue
		if imediato:
			camada.modulate = alvos[camada]
		else:
			_tween.tween_property(camada, "modulate", alvos[camada], duracao_transicao)
