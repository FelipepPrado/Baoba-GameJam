extends Node

signal conversa_iniciada(problema: ProblemaData)
signal conversa_terminada
signal escolha_pedida(opcao: OpcaoData)
signal opcao_escolhida(problema: ProblemaData, opcao: OpcaoData)
signal objeto_encontrado
## A entrega abre o mini puzzle do problema no aparelho; resolvido, começa a obra.
signal puzzle_iniciado(problema: ProblemaData, opcao: OpcaoData)
signal puzzle_resolvido
signal construcao_iniciada(problema: ProblemaData, opcao: OpcaoData)
signal construcao_concluida(problema: ProblemaData)
signal parametros_mudaram
signal aviso_mudou(texto: String)
signal dica_pedida(texto: String)
signal entrega_pedida
