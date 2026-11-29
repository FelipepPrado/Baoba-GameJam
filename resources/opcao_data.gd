class_name OpcaoData
extends Resource

@export var id: String
@export var descricao: String
@export var objeto: String
@export var textura: Texture2D
@export var construcao: Texture2D
@export var posicao: Vector2
@export var dica_posicao: String
@export var dica_formato: String
@export var dica_referencia: String
## Onde o objeto escondido está, já com a preposição ("perto do poço coberto, no lado oeste").
## Substitui o trecho [local] das dicas faladas.
@export var local: String
@export var satisfacao: int
@export var equilibrio: int

@export_group("Falas depois da escolha")
## O próprio morador, enquanto o objeto desta opção está sendo procurado.
@export_multiline var dica_propria: String
## Depois que esta opção fica pronta, o morador dá pistas dos outros problemas.
## Chave: id do problema ativo ("irrigacao", "adubo", "praga"). Use [local] para o lugar do objeto.
@export var dicas_para_outros: Dictionary[String, String] = {}
## Os outros moradores comentam enquanto a obra não fica pronta.
## Aparece antes da pista na busca e quando o objeto está sendo levado.
@export_multiline var comentario_em_andamento: String
## Os outros moradores comentam depois que a obra fica pronta.
## Aparece quando o jogador volta a falar com quem ainda tem problema.
@export_multiline var comentario_pronto: String
## O próprio morador, ao conversar de novo depois da obra pronta.
@export_multiline var agradecimento: String
