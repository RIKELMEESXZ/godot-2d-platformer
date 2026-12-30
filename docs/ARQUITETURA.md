# ANDROID CAVERN — ARQUITETURA (`v1.24.1`)

## 1. Visão Geral
Projeto Godot Engine 4.8 em GDScript, viewport interno pixel-perfect `640×320` com escalonamento responsivo (`integer` desktop / `fractional` Web) e renderizador `gl_compatibility` para Web (GitHub Pages sem threads).

## 2. Autoloads Oficiais (`project.godot`)
1. `ProgressManager` (`Scripts/progress_manager.gd` / `class_name GameProgress`): vidas, checkpoints, moedas, 24 cristais, desbloqueio dos 4 mundos, conquistas, isolamento de Treino/Revanche dos 4 chefes, versão única (`GAME_VERSION = "1.24.1"`) e persistência Desktop + Web.
2. `RankingClient` (`Scripts/ranking_client.gd` / `class_name OnlineRanking`): validação de apelido/run, persistência local (`local_ranking.json` + `localStorage`), semeadura protegida do registro manual `[DEMO]` de Rikelme Moreira (`142000 ms`) e suporte opcional a endpoint Supabase.
3. `StageTransition` (`Scripts/stage_transition.gd` / `class_name PortalTransition`): transições animadas com bloqueio de entrada e fade entre fases e portais.
4. `AudioManager` (`Scripts/audio_manager.gd`): gestão de trilhas BGM por bioma (Menu, Mundo 1–4, 4 Arenas de Chefes, Natal, Procedural e Desafios) em barramento `Music` separado de `SFX`.
5. `ExplorationState` (`Scripts/exploration/exploration_manager.gd` / `class_name ExplorationManager`): missões reais (10), relíquias ativas (4), segredos ativos (4), exploradores (4), desafios opcionais (4) e âncora de retorno seguro para desafios acessados por portal.

## 3. Estrutura de Cenas Principais
- **Menus:** `MainMenu.tscn`, `world_select.tscn`, `stage_select.tscn`, `exploration_journal.tscn`, `ranking.tscn`, `options_menu.tscn`, `titlescream.tscn`, `pause_menu.tscn`, `gameover.tscn`, `journey_complete.tscn`.
- **Mundo 1 (Subterrâneo):** `Main.tscn`, `stage_2_crimson.tscn`, `stage_3_depths.tscn`, `sanctuary_boss_arena.tscn`.
- **Mundo 2 (Lunar):** `world2_stage1.tscn`, `world2_stage2.tscn`, `world2_stage3.tscn`, `world2_boss_arena.tscn` (`Scripts/lunar_stage.gd`).
- **Mundo 3 (Núcleo da Terra):** `world3_stage1.tscn`, `world3_stage2.tscn`, `world3_stage3.tscn`, `world3_boss_arena.tscn` (`Scripts/core_stage.gd`).
- **Mundo 4 (Reino Aquático):** `world4_stage1.tscn`, `world4_stage2.tscn`, `world4_stage3.tscn`, `world4_boss_arena.tscn` (`Scripts/aquatic_stage.gd`).
- **Modos Especiais:** `stage_christmas.tscn`, `procedural_stage.tscn`, `special_challenge.tscn`.

## 4. Controles, Portais e Feedback Tátil
- `Scripts/touch_controls.gd`: D-Pad de 4 direções (`ui_left`, `ui_right`, `ui_up`+`interact`, `ui_down`) + Espada, Escudo, Pulo, Dash, Pausa e botão contextual discreto `ContextInteractBtn` (invisível durante exploração normal; aparece somente quando o jogador entra em um nó do grupo `"active_interactable"`).
- `Scripts/secret_portal.gd`, `Scripts/exploration/challenge_portal.gd`, `Scripts/exploration/special_challenge.gd`, `Scripts/exploration/explorer_npc.gd`: todos implementam o contrato unificado `"active_interactable"` + `trigger_interaction(player)`.
- `Scripts/game_settings.gd`: persistência de Áudio, Música, Qualidade Visual e `VIBRAÇÃO (MOBILE)` com `trigger_haptic_event(event_name)` (coalescing de `45 ms`, Android nativo `Input.vibrate_handheld` e Web `navigator.vibrate`).

## 5. Identidade Visual do Protagonista e Limpeza Estrutural
- **Protagonista 2D Centralizado (`Scripts/character_body_2d.gd` + `Scenes/character_body_2d.tscn` + `Scenes/MainMenu.tscn`):** constantes `CLASSIC_2D_BODY_TEX` (`pastas/player/android/android_player.png`, `64×80`, `4×5` frames `16×16`) e `CLASSIC_2D_SLASH_TEX` (`pastas/player/android/android_slash.png`) aplicadas em `_ready()` via `_enforce_classic_2d_visuals()` com `TEXTURE_FILTER_NEAREST` e `offset` ancorado nos pés (`-4.0` normal / `-5.0` ampliado). Zero referências a `android_3d_sheet.png` ou `android_slash_3d.png` em cenas ou scripts.
- **Zero blocos frágeis/explosivos:** `crumbling_platform.tscn`/`.gd` removidos; pontes sólidas integradas nos `TileMapLayer` dos Mundos 2 e 3.
- **Zero elementos poluídos:** sem baús, sem blocos de poderes, sem barreiras artificiais, sem plataformas suspensas artificiais, sem Kyra/Loja/Inventário.
- **Compatibilidade de saves antigos:** `load_audio_settings()`, `load_profile()`, `load_progress()` e `load_state()` ignoram chaves extras de versões anteriores (`v1.18–v1.23`) e preservam campos legados sem quebrar a execução.
