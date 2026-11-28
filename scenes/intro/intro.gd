extends ConversaNaCabana

## Cena inicial: o avô passa a missão ao neto diante da cabana e entrega o aparelho.

const VILA := "res://scenes/vila/vila.tscn"

@export var falas: Array[String] = [
	"Eu não estou bem, meu neto. A doença já tomou quase tudo de mim, e não vai me largar.",
	"Neto: Vô, não fala assim...",
	"Escuta com atenção. Séculos atrás, o mundo viveu o auge da tecnologia. Parecia que nada era impossível.",
	"Mas usaram demais, sem medir o que perdiam. Esqueceram a terra, a água e uns aos outros. E tudo ruiu.",
	"Foi dos restos desse mundo que nossa aldeia nasceu, com a Grande Árvore no centro e a natureza como guia.",
	"Agora a aldeia passa por dificuldades. Falta água, a terra enfraqueceu e a praga ataca as plantações.",
	"E eu já não tenho forças para resolver. A responsabilidade de cuidar da aldeia, e de fazê-la prosperar, agora é sua.",
	"Neto: Eu? Mas eu não sei por onde começar...",
	"A tecnologia não é nossa inimiga. O erro do passado foi usá-la sem raízes. Você vai aprender a usá-la sem perder as tradições.",
	"Pegue este aparelho. Ele vai te mostrar caminhos para cada problema, mas a escolha será sempre sua.",
	"Lembre-se: a Grande Árvore tem raízes fundas, e é por isso que alcança o céu.",
	"Neto: Eu vou cuidar de tudo, vô. Prometo.",
	"Eu sei que vai. Agora vá, a aldeia está esperando por você.",
]

func _ready() -> void:
	GameState.reiniciar()
	await tocar(falas)
	Transicao.ir_para(get_tree(), VILA, 0.8)
