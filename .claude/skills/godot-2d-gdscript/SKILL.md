---
name: godot-2d-gdscript
description: Convenções de GDScript (Godot 4.x) para este jogo 2D. Use sempre que for escrever ou editar qualquer arquivo .gd, criar um script para um nó 2D (CharacterBody2D, Area2D, Sprite2D, etc.), ou revisar código GDScript do projeto.
---

# GDScript 2D — convenções do projeto

Projeto: Godot **4.7**, renderer **GL Compatibility** (roda na Web). Nunca use sintaxe do Godot 3
(`onready var`, `export var`, `yield`, `KinematicBody2D`, `move_and_slide(velocity)`, `connect("x", self, "y")`).

## Estilo
- Tipagem estática sempre: `var speed: float = 200.0`, `func take_damage(amount: int) -> void:`.
  Use `:=` só quando o tipo é óbvio pelo lado direito.
- Nomes: arquivos e pastas `snake_case` (`player.gd`, `player.tscn`); `class_name` em `PascalCase`;
  variáveis/funções `snake_case`; constantes `UPPER_SNAKE`; sinais no passado (`died`, `health_changed`).
- Ordem no arquivo: `class_name` → `extends` → sinais → enums → constantes → `@export` → vars públicas →
  vars privadas (`_x`) → `@onready` → `_ready` → `_process`/`_physics_process` → métodos públicos → privados.
- Indentação com tabs (padrão do Godot e do `.editorconfig`).

## Padrões 2D
- Movimento de personagem: `CharacterBody2D` + `velocity` + `move_and_slide()` dentro de `_physics_process(delta)`.
  Use `get_gravity()` para gravidade em plataforma; `Input.get_vector(...)` para top-down.
- Gatilhos (moeda, dano, porta): `Area2D` com sinal `body_entered` / `area_entered`.
- Tudo que é tunável vira `@export` (velocidade, vida, pulo) — permite ajustar no Inspector sem mexer no código.
  Agrupe com `@export_group("Movimento")`.
- Referências a filhos: `@onready var sprite: Sprite2D = $Sprite2D` ou `%Nome` (Unique Name) — prefira `%` quando
  o nó pode mudar de lugar na árvore.
- Input: nunca teclas fixas no código; use ações do Input Map (`move_left`, `jump`, `attack`...). Se a ação não
  existe, adicione em `project.godot` na seção `[input]` ou avise o usuário.
- Sinais: `button.pressed.connect(_on_button_pressed)`; emita com `health_changed.emit(health)`.
- Timers simples: `await get_tree().create_timer(0.5).timeout`. Animações de valores: `create_tween()`.
- Instanciar cenas: `const BULLET := preload("res://scenes/bullet/bullet.tscn")` e `BULLET.instantiate()`.
- Comunicação: filho → pai por **sinal**; pai → filho por chamada direta; sistemas globais por **autoload**
  (ver skill `godot-2d-architecture`). Evite `get_parent().get_parent()`.

## Código desacoplado da arte
O código não deve depender da arte final (ver skill `godot-2d-assets-pipeline`): não fixe tamanhos de sprite,
caminhos de PNG ou número de frames no script. Leia de `@export` ou de colisores/`SpriteFrames` da cena.

## Depois de editar
Rode a checagem da skill `godot-2d-run-check` para pegar erros de parse antes de dizer que terminou.
