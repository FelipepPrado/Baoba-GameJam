extends ConversaNaCabana

## Cena inicial: o avô passa a missão ao neto diante da cabana e entrega o aparelho.

const VILA := "res://scenes/vila/vila.tscn"

@export var falas: Array[String] = [
	"Eu não estou bem, meu neto. A doença já tomou quase tudo de mim, e não vai me largar.",
	"Neto: Vô, não fala assim...",
	"Séculos atrás, a tecnologia levou o mundo ao seu auge. Mas, ao esquecerem a natureza e uns aos outros, os homens perderam tudo.",
	"Das ruínas desse mundo nasceu nossa aldeia, sob as raízes da Grande Árvore. Agora, ela enfrenta dificuldades, e cabe a você fazê-la prosperar.",
	"Neto: Eu? Mas eu não sei por onde começar...",
	"A tecnologia nunca foi nossa inimiga. O erro foi usá-la sem raízes.",
	"Pegue este aparelho. Ele vai te mostrar caminhos para cada problema, mas a escolha será sempre sua.",
	"Neto: Eu vou cuidar de tudo, vô. Prometo.",
	"Eu sei que vai. Agora vá, a aldeia está esperando por você.",
]

func _ready() -> void:
	GameState.reiniciar()
	await tocar(falas)
	Transicao.ir_para(get_tree(), VILA, 0.8)
