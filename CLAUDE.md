@AGENTS.md

# Jogo da Aldeia — contexto do projeto

Jogo narrativo de escolhas em side scroll 2D, feito em **Godot 4** com **pixel art**, por um time de 5 pessoas numa **game jam de 24 horas**. Idioma do jogo: **português**.

Glossário dos termos do jogo: veja `CONTEXT.md`. Use sempre esses nomes no código, nas cenas e nas conversas.

## Premissa

Anos depois do colapso da sociedade atual, no auge da tecnologia, uma aldeia com cultura centrada na natureza se reconstrói em volta de uma Grande Árvore centenária. Um avô xamã, doente, que viveu o velho mundo, entrega ao neto um aparelho auricular azul vibrante e a missão de resolver os problemas da aldeia.

**Tema:** avançar para o futuro sem abandonar as raízes. A tecnologia melhora o que a aldeia faz; não muda o que ela faz.

## Fluxo do jogo

1. `Intro.tscn`: cena não interativa. O avô passa a missão e entrega o aparelho.
2. `Vila.tscn`: o jogador anda livremente e resolve os 3 problemas **em qualquer ordem**.
3. `Final.tscn`: o avô reage às escolhas. Um de 3 finais. A morte do avô fica implícita.

Ciclo de cada problema:
1. O jogador conversa com o NPC. A câmera aproxima os dois em 1,5×, mantendo a copa ao fundo, e o movimento trava.
2. O NPC relata o problema e o `DecisionOverlay` mostra 3 opções: cultural, equilibrada, extremista. O jogador vê só a descrição, sem os valores.
3. A escolha é **definitiva**. O zoom sai e o `ObjetoEscondido` daquela opção é ativado.
4. Só um problema pode estar ativo. Até a entrega, os outros moradores conversam sobre a solução escolhida. Lina (irrigação) indica a posição, Bento (adubo) descreve o formato e Tião (praga) cita um objeto próximo. Consultar pistas é opcional.
5. O jogador recolhe o objeto escondido com o clique esquerdo e volta ao NPC solicitante para entregá-lo.
6. A entrega abre no aparelho o **puzzle da entrega** daquele problema (canais na irrigação, canteiros no adubo, horta na praga). É só habilidade: não há escolha nem efeito nos parâmetros.
7. Resolvido o puzzle, começa a animação de construção. Ao terminar, a aldeia aplica os parâmetros uma vez, atualiza o HUD e libera a escolha do próximo problema.

## Problemas e opções

| Problema | Cultural | Equilibrada (tecnologia de hoje) | Extremista (tecnologia muito avançada) |
| --- | --- | --- | --- |
| Irrigação | Canais à mão e mutirão | Gotejamento com timer e cisternas | Torres de controle climático |
| Adubo | Compostagem e descanso da terra | Biodigestor e medidor de pH | Nanorrobôs no solo |
| Praga | Plantas repelentes e catação manual | Joaninhas e armadilhas adesivas | Insetos predadores modificados |

Não há rituais na cultura da aldeia. A tradição aparece no conhecimento e nas práticas.

## Parâmetros e finais

- `satisfacao`: quanto a aldeia está contente com as soluções.
- `equilibrio`: negativo = tradição, positivo = tecnologia. O ideal é perto de 0.
- Os dois aparecem sempre no HUD.

Os 4 finais são decididos em `final.gd`, com limites `@export` (`limite_equilibrio = 13`, `limite_cauteloso = 6`, `satisfacao_minima = 30`):

| Final | Condição |
| --- | --- |
| Orgulhoso | `abs(equilibrio) <= limite_equilibrio` e `satisfacao >= satisfacao_minima` |
| Cauteloso | senão, `abs(equilibrio) <= limite_cauteloso` (compensou extremos com desgaste) |
| Preocupado | senão, `equilibrio > 0` |
| Decepcionado | senão, `equilibrio < 0` |

## Arquitetura

- **Autoloads**
  - `GameState`: parâmetros, opção escolhida por problema, problemas resolvidos; `escolher(problema, opcao)`, `aplicar_resultado(problema)`.
  - `Events`: só sinais. `conversa_iniciada(npc)`, `conversa_terminada`, `opcao_escolhida`, `objeto_encontrado`, `construcao_concluida`, `parametros_mudaram`, `dialogo_pedido`.
- **Regra:** a vila e a UI nunca se chamam diretamente. A vila escreve no `GameState` e emite sinais; a UI só escuta sinais.
- **Cenas reutilizáveis:** `NPC.tscn` (Area2D), `ObjetoEscondido.tscn` (Area2D), `LocalDeConstrucao.tscn` (Node2D com 4 sprites e um AnimationPlayer), `Player.tscn` (CharacterBody2D com Camera2D).
- **Puzzles da entrega:** `scenes/puzzles/puzzle_<problema>.tscn`, raiz estendendo `Puzzle` (`comecar(opcao)`, sinais `resolvido` e `status_mudou`). Cada `ProblemaData` aponta para o seu em `puzzle`. O `PuzzleOverlay` da UI mostra o puzzle quando sai `Events.puzzle_iniciado`; ao terminar, emite `Events.puzzle_resolvido` e a vila chama `GameState.construir()`.
- **Dados:** um `ProblemaData.tres` por problema, com 3 `OpcaoData`. Os três problemas usam as mesmas cenas; só os dados mudam.
- **Calibragem:** tudo o que ainda vai ser ajustado é `@export` (valores das opções, posição dos 9 objetos, limites dos finais). Não coloque esses números fixos no código.
- **Cenário em camadas:** `scenes/vila/cenario.tscn` espelha as camadas da página Assets do Figma ("GJ - Design"). Cada filho de `Cenario` é uma `CamadaDoCenario` (`camada_no_figma`, `luz`, `paralaxe`, `na_frente`), na ordem do painel do Figma de baixo para cima; o `z_index` sai dessa ordem. Camada nova = duplicar uma parecida, trocar a textura e pôr na posição do Figma. Casas e marcos de cada cena vão em `Cenario/Casas` e `Cenario/Marcos`. O `CicloDoCeu` tinge cada camada pela sua `luz`.
- **Uma vila só:** toda tela com a vila ao fundo usa a mesma cena, para qualquer mudança na vila aparecer em todas. Vila, intro, finais e cabana instanciam `cenario.tscn`; menu (que também faz a abertura "Game Jam Cuca apresenta"), configurações e créditos usam `paisagem.tscn` (o cenário dentro de um SubViewport). O ambiente (`Folhas` e `Atmosfera`) também fica no `cenario.tscn`. Nunca copie camadas, PNGs ou ajustes do cenário para outra cena, e evite sobrescrever propriedades do cenário numa instância: ajuste no arquivo de origem.
- **Grande Árvore:** camada `Big_Tree 1`. A copa ultrapassa a largura da tela, acompanha o zoom da câmera e se desloca horizontalmente em paralaxe. Ajuste `paralaxe`, `centro_da_aldeia`, `position` (altura do solo) e `scale` no nó raiz de `scenes/vila/grande_arvore.tscn`. Só a cabana sobrescreve a posição, para a árvore aparecer atrás dela.

### Árvore de cenas da Vila

```
Vila (Node2D)
├── Cenario (cenario.tscn, camadas do Figma de trás para a frente)
│   ├── Ceu, Montanhas (provisórias)
│   ├── ArvoresDistantes, ArvoresMedias (ocultas, como no Figma)
│   ├── GrandeArvore (Tronco, Copa)
│   ├── ArvoresProximas, Chao
│   ├── Casas, Marcos (preenchidas por cena)
│   └── Grama, Rio (na frente dos personagens)
├── NPCs (NPC_Irrigacao, NPC_Adubo, NPC_Praga)
├── ObjetosEscondidos (9 x ObjetoEscondido, 3 por problema)
├── LocaisDeConstrucao (3 x LocalDeConstrucao)
├── Player (CharacterBody2D)
│   ├── Camera2D
│   └── AreaInteracao (Area2D)
└── UI (CanvasLayer)
    ├── DialogueBox
    ├── DecisionOverlay
    ├── ParamsHUD
    └── InteractPrompt
```

### Pastas

```
res://
├── autoload/   game_state.gd, events.gd
├── scenes/     intro, vila, final, npc, objeto_escondido, local_de_construcao, player, ui
├── resources/  problema_data.gd, opcao_data.gd e problemas/{irrigacao,adubo,praga}.tres
└── assets/     arte e som, incluindo placeholder/aldeia/
```

## Pixel art

- A referência é o personagem: **32x32 px**. Tiles 32x32, casas de 96 a 128 px, objetos camuflados 16x16.
- Janela inicial de 1440×900 (16:10), com interface lógica de 720×450 em `canvas_items` e aspecto `expand`. A arte usa `Nearest` e, na exploração em 1440×900, cada pixel do cenário ocupa 3×3 pixels da janela. Os controles usam filtragem linear e fontes dinâmicas.

## Convenções de código

- GDScript com tipagem estática (`var x: int`, `func f() -> void`).
- Arquivos e pastas em `snake_case`. Nós e `class_name` em `PascalCase`.
- Nomes do domínio em português, sem acento no código (`satisfacao`, `equilibrio`, `irrigacao`).
- Ids de problema: `"irrigacao"`, `"adubo"`, `"praga"`. Ids de opção: `"cultural"`, `"equilibrada"`, `"extremista"`.
- É uma jam: prefira a solução mais simples que funcione e não crie abstrações sem necessidade.

## Em aberto

- Substituição opcional dos sprites provisórios restantes pelos assets finais do Figma, se entrarem antes do envio
