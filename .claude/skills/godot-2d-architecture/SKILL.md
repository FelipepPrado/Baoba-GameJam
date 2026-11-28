---
name: godot-2d-architecture
description: Estrutura de pastas, cenas, autoloads, camadas de colisão e máquinas de estado para o jogo 2D na Godot. Use ao criar uma nova funcionalidade, cena, inimigo, fase, HUD/menu, sistema global (score, save, áudio), ou quando decidir onde um arquivo deve ficar.
---

# Arquitetura 2D do projeto

## Pastas (crie conforme precisar)
```
res://
  scenes/            # uma pasta por "coisa": cena + script juntos
    player/          player.tscn, player.gd, states/
    enemies/<nome>/
    levels/          main.tscn, level_01.tscn ...
    ui/              hud.tscn, main_menu.tscn, pause_menu.tscn
    props/           coin, door, spikes...
  autoload/          game.gd, audio.gd, save.gd
  resources/         .tres de dados (stats de inimigo, itens)
  assets/            arte e som (ver skill godot-2d-assets-pipeline)
    sprites/ tiles/ ui/ fonts/ audio/sfx/ audio/music/ placeholder/
```
Cena + script com o mesmo nome, lado a lado. Defina a cena principal em `project.godot` → `run/main_scene`.

## Composição de cenas
- Cada entidade é uma cena reutilizável e independente (dá F6 nela sozinha e funciona).
- Componentes pequenos e reutilizáveis como cenas/nós: `HealthComponent`, `Hitbox` (Area2D que causa dano),
  `Hurtbox` (Area2D que recebe). Conecte por sinais.
- Raiz visual separada da física: `Player (CharacterBody2D) → Visual (Node2D) → Sprite/AnimatedSprite2D`.
  Trocar arte = mexer só em `Visual`.
- Dados de balanceamento em `Resource` customizado (`class_name EnemyStats extends Resource`) salvo como `.tres`.

## Autoloads (Project Settings → Globals)
- `Game`: estado da partida (score, vidas, fase atual), troca de cena (`get_tree().change_scene_to_file`), pausa.
- `Audio`: tocar SFX/música por nome, com volume nos buses.
- Use **sinais no autoload** como event bus: `Game.score_changed.emit(score)`; o HUD só escuta.
Registre em `project.godot`:
```
[autoload]
Game="*res://autoload/game.gd"
```

## Camadas de colisão (nomeie em Project Settings → Layer Names → 2D Physics)
1 world · 2 player · 3 enemy · 4 player_hitbox · 5 enemy_hitbox · 6 pickup
Regra: `collision_layer` = o que eu sou; `collision_mask` = com o que eu colido/detecto.
Também use grupos (`add_to_group("enemy")`) para checar tipo em vez de comparar nomes.

## Máquina de estados (player/inimigos)
Para mais de 3 estados, use enum simples primeiro; só vá para nós-estado se crescer:
```gdscript
enum State { IDLE, RUN, JUMP, FALL, HURT }
var state: State = State.IDLE
func _physics_process(delta: float) -> void:
	match state:
		State.IDLE: _idle(delta)
		State.RUN: _run(delta)
	move_and_slide()
```
A animação segue o estado (`_play_anim("run")`) — nunca o contrário.

## UI
- HUD em `CanvasLayer` para não seguir a câmera. Controles com `Container`s e anchors (a janela usa
  `stretch/mode=canvas_items` + `aspect=expand`, então layout precisa ser responsivo).
- Menus pausáveis: `process_mode = PROCESS_MODE_ALWAYS` no menu, `get_tree().paused = true`.

## Câmera e mundo
- `Camera2D` filha do player com `position_smoothing_enabled` e `limit_*` por fase.
- Fases com `TileMapLayer` (Godot 4.3+; não use o antigo `TileMap`).

## Ordem para uma funcionalidade nova em game jam
1. Cena + script com placeholder visual. 2. Funciona jogando (F6). 3. Liga no `Game`/HUD por sinal.
4. Só depois polimento (juice: tween, shake, partículas) e arte final.
