---
name: godot-jam-collaboration
description: Planejar e integrar tarefas Godot de uma game jam de 24 horas com duas pessoas programando em paralelo. Use ao dividir trabalho, criar interfaces entre cenas, integrar branches ou resolver conflitos de arquivos compartilhados.
---

# Colaboração na jam

## Prioridade

Chegue cedo a um ciclo completo: iniciar → jogar a mecânica central → ganhar/perder → reiniciar. Divida o restante em fatias que possam ser testadas sozinhas. Se uma ideia ameaçar o prazo, reduza seu escopo antes de adicionar infraestrutura. Reserve tempo para integração, execução real e exportação no fim das 24 horas.

## Divisão de trabalho

- Antes de começar uma fatia, veja `git status --short` e identifique quem está alterando cada cena, script, recurso e asset. Não sobrescreva trabalho em andamento.
- Prefira fronteiras por cena ou funcionalidade: por exemplo, uma pessoa cuida de player e combate; outra, fase e UI. Cada uma edita seus próprios arquivos.
- Para dependências entre as fatias, acerte um contrato pequeno antes de codar: caminho da cena, ações de input, nomes e argumentos de sinais, grupos e métodos públicos necessários. Mantenha esses nomes estáveis durante a integração ou avise a outra pessoa.
- `project.godot`, cena principal, Input Map, autoloads e cenas compartilhadas têm um integrador responsável. A outra pessoa comunica a alteração necessária em vez de editar esses arquivos simultaneamente.
- Não faça commits, merges, rebase ou reset em nome da outra pessoa sem pedido explícito. Trabalhe de forma que os arquivos possam ser integrados com um diff pequeno.

## Entrega de cada fatia

Entregue algo que rode com placeholders. Ao terminar, informe: arquivos alterados, contrato usado pela outra fatia, dependências ainda não integradas e checagem feita com a skill `godot-2d-run-check`. Quando a integração estiver disponível, jogue o ciclo completo e corrija primeiro erros de carregamento, input e transição de cenas.
