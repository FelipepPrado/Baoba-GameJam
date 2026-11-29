extends Node

## Avança o céu a cada problema resolvido: fase = número de resolvidos.
## Para editar cores ou adicionar etapas, mexa nos .tres de resources/ceu/.
## Cada camada do cenário recebe a cor da sua `luz` (ver CamadaDoCenario).
@export var fases: Array[FaseDoCeu] = []
@export var duracao_transicao := 2.5
## Só para testar no editor: soma este valor à fase atual.
@export var avancar_para_teste := 0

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
	if _tween:
		_tween.kill()
	if not imediato:
		_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	for camada: CamadaDoCenario in get_tree().get_nodes_in_group(CamadaDoCenario.GRUPO):
		var cor := fase.cor(camada.luz)
		if imediato:
			camada.modulate = cor
		else:
			_tween.tween_property(camada, "modulate", cor, duracao_transicao)
