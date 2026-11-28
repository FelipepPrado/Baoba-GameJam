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
1. O jogador conversa com o NPC. A câmera dá zoom (cerca de 2x) nos dois e o movimento trava.
2. O NPC relata o problema e o `DecisionOverlay` mostra 3 opções: cultural, equilibrada, extremista. O jogador vê só a descrição, sem os valores.
3. A escolha é **definitiva**. O zoom sai e o `ObjetoEscondido` daquela opção é ativado.
4. O jogador procura o objeto camuflado no cenário. Os NPCs podem dar dicas (é opcional). O avô não interage durante o jogo.
5. Ao encontrar o objeto, uma animação de construção toca e o `LocalDeConstrucao` troca para o sprite da opção.
6. Os parâmetros são somados e o HUD se atualiza.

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

Os finais são decididos em `final.gd`, com limites `@export` (provisórios: 15 e 30):

| Final | Condição |
| --- | --- |
| Orgulhoso | `abs(equilibrio) <= limite_equilibrio` e `satisfacao >= satisfacao_minima` |
| Preocupado | senão, `equilibrio >= 0` |
| Decepcionado | senão, `equilibrio < 0` |

## Arquitetura

- **Autoloads**
  - `GameState`: parâmetros, opção escolhida por problema, problemas resolvidos; `escolher(problema, opcao)`, `aplicar_resultado(problema)`.
  - `Events`: só sinais. `conversa_iniciada(npc)`, `conversa_terminada`, `opcao_escolhida`, `objeto_encontrado`, `construcao_concluida`, `parametros_mudaram`, `dialogo_pedido`.
- **Regra:** a vila e a UI nunca se chamam diretamente. A vila escreve no `GameState` e emite sinais; a UI só escuta sinais.
- **Cenas reutilizáveis:** `NPC.tscn` (Area2D), `ObjetoEscondido.tscn` (Area2D), `LocalDeConstrucao.tscn` (Node2D com 4 sprites e um AnimationPlayer), `Player.tscn` (CharacterBody2D com Camera2D).
- **Dados:** um `ProblemaData.tres` por problema, com 3 `OpcaoData`. Os três problemas usam as mesmas cenas; só os dados mudam.
- **Calibragem:** tudo o que ainda vai ser ajustado é `@export` (valores das opções, posição dos 9 objetos, limites dos finais). Não coloque esses números fixos no código.
- **Fading da copa:** a `AreaFading` (Area2D) da Árvore faz um Tween de `Copa.modulate.a` para cerca de 0.3 quando o Player entra e de volta a 1.0 quando ele sai.

### Árvore de cenas da Vila

```
Vila (Node2D)
├── Fundo (ParallaxBackground)
├── Cenario (TileMapLayer)
├── CasaDoAvo (Sprite2D)
├── Arvore
│   ├── Tronco (Sprite2D)
│   ├── Copa (Sprite2D)
│   └── AreaFading (Area2D)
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
├── cenas/      intro, vila, final, npc, objeto_escondido, local_de_construcao, player
├── ui/         dialogue_box, decision_overlay, params_hud, interact_prompt
├── dados/      problema_irrigacao.tres, problema_adubo.tres, problema_praga.tres
├── scripts/    problema_data.gd, opcao_data.gd
└── arte/       sprites, tilesets, fontes
```

## Pixel art

- A referência é o personagem: **32x32 px**. Tiles 32x32, casas de 96 a 128 px, objetos camuflados 16x16.
- Resolução base 640x360, `stretch mode = viewport`, escala inteira, filtro de textura `Nearest`.

## Convenções de código

- GDScript com tipagem estática (`var x: int`, `func f() -> void`).
- Arquivos e pastas em `snake_case`. Nós e `class_name` em `PascalCase`.
- Nomes do domínio em português, sem acento no código (`satisfacao`, `equilibrio`, `irrigacao`).
- Ids de problema: `"irrigacao"`, `"adubo"`, `"praga"`. Ids de opção: `"cultural"`, `"equilibrada"`, `"extremista"`.
- É uma jam: prefira a solução mais simples que funcione e não crie abstrações sem necessidade.

## Em aberto

- Valores finais de calibragem de cada opção
- Posição dos 9 objetos no mapa
- Falas do avô em cada final
- Arte dos 9 objetos camuflados
