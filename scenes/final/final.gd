extends ConversaNaCabana

## Final: o avô reage às escolhas diante da cabana. A morte dele fica implícita.
## Rubricas como "(quase sem voz)" não aparecem: só deixam a fala mais lenta.

const CREDITOS := "res://scenes/creditos/creditos.tscn"

@export var limite_equilibrio := 10
@export var satisfacao_minima := 30

@export_group("Falas")
@export var falas_orgulhoso: Array[String] = [
	"Eu vi o que você fez, meu neto. A água corre, a terra respira e a aldeia está de pé.",
	"Você usou o novo sem soltar as raízes. Foi isso que eu quis te ensinar, e você aprendeu sozinho.",
	"Agora posso descansar em paz. A Grande Árvore está em boas mãos, e a aldeia também.",
	"Estou orgulhoso de você. Vá, cuide dela.",
]
## Equilíbrio dentro do limite, mas a satisfação não chegou ao mínimo.
@export var falas_cauteloso: Array[String] = [
	"Você manteve o prumo, meu neto, mas a aldeia ainda precisa de coragem para florescer.",
]
@export var falas_preocupado: Array[String] = [
	"(quase sem voz) Então foi isso... Você escolheu a máquina antes de ouvir a terra.",
	"Eu vi tudo isso uma vez, na história. Foi assim que o mundo antigo caiu.",
	"Tenho medo, meu neto. Medo de que tudo se repita e que a aldeia desapareça.",
	"Ainda dá tempo. Volte às raízes, antes que não sobre nada...",
]
@export var falas_decepcionado: Array[String] = [
	"(voz fraca) Você cuidou da aldeia com o coração, e isso não é pouco...",
	"Mas a aldeia ainda sofre. Sem usar o que o mundo antigo nos deixou, como vamos nos salvar dos problemas?",
	"As tradições são raízes, meu neto, mas uma árvore também precisa crescer para o alto.",
	"Eu temo pelo futuro. Prometa que vai aprender mais, antes que seja tarde.",
]

func _ready() -> void:
	GameState.limpar_progresso()
	await tocar(_falas_do_final())
	Transicao.ir_para(get_tree(), CREDITOS, 2.0)

func _falas_do_final() -> Array[String]:
	if absi(GameState.equilibrio) <= limite_equilibrio and GameState.satisfacao >= satisfacao_minima:
		return falas_orgulhoso
	if absi(GameState.equilibrio) <= limite_equilibrio:
		return falas_cauteloso
	if GameState.equilibrio > 0:
		return falas_preocupado
	return falas_decepcionado
