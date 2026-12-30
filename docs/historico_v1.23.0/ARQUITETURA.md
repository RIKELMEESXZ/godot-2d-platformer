# ANDROID CAVERN — ARQUITETURA TÉCNICA

**Engine:** Godot 4.8 (`GDScript`, GL Compatibility Web / Forward+ Desktop) | **Viewport:** `640×320` (escalonamento integer/fractional responsivo)

---

## 1. Autoloads Oficiais (`project.godot`)

| Autoload | Script | Responsabilidade | Persistência |
| :--- | :--- | :--- | :--- |
| `ProgressManager` | `Scripts/progress_manager.gd` | Campanha (vidas, checkpoints, moedas, 24 cristais, cronômetro monotônico, conquistas, versão única `GAME_VERSION`) | `user://save_progress.json` + `player_profile.json` + Web `localStorage` |
| `RankingClient` | `Scripts/ranking_client.gd` | Ranking multi-categoria v2, separação Competitivo vs Demo (`Rikelme Moreira [DEMO]`, `00:43 + 00:31 + 01:08 = 02:22.000`, `30/12/2026`), fila offline e cliente HTTP Supabase | `user://local_ranking.json` + `ranking_sync_queue.json` + Web `localStorage` |
| `StageTransition` | `Scripts/stage_transition.gd` | Fade-out/fade-in com vórtice energético, bloqueio seguro de entrada e início sincronizado do cronômetro da fase | Memória |
| `AudioManager` | `Scripts/audio_manager.gd` | Trilhas dinâmicas por bioma/arena (11 faixas), som ambiente por bioma (4 loops WAV) e mixers independentes `Music` / `SFX` | `user://settings.json` |
| `Exploration` | `Scripts/exploration/exploration_manager.gd` | Segredos (8), Relíquias (8), Baús (8), Barreiras Espirituais, 12 Missões, 4 NPCs e 4 Desafios Especiais | `user://exploration_v1.json` + Web `localStorage` |
| `Powerups` | `Scripts/powerups/powerup_manager.gd` | Evolução por moedas (Normal/Ampliada/Espiritual), 6 Power-Ups (máx. 2 ativos), Combo 5x e proteção em cascata | Integrado ao `save_progress.json` |
| `Progression` | `Scripts/progression/progression_manager.gd` | XP e Níveis (Herói/Kyra 1..50), Árvore de 16 Habilidades, 12 Equipamentos (6 slots), Loja de Gemas e modo Kyra | `user://progression_v1.json` + Web `localStorage` |

## 2. Organização Modular de Scripts e Cenas

- `Scripts/kyra/` — `PetController`, `NaturalEnergy`, `PetEvolution`, `PetAbilities`, `MountController`, `ChakraMantle`, `KyraSystem`, `KyraHUD`, `BijuuOrb`, `SpiritEnergyNode`.
- `Scripts/exploration/` — `ExplorationCatalog`, `ExplorationManager`, `ExplorationSpawner`, `SecretZone`, `SpiritBarrier`, `TreasureChest`, `RelicPickup`, `DialogBox`, `ExplorerNPC`, `ChallengePortal`, `SpecialChallengeRoom`, `ExplorationJournal`.
- `Scripts/powerups/` — `PowerupCatalog`, `PowerupManager`, `PowerupPickup`, `DestructibleRewardBlock`, `EvolutionGate`, `PowerupHUD`, `PowerupSpawner`.
- `Scripts/progression/` — `ProgressionCatalog`, `ProgressionManager`, `ProgressionHub`.
- `Scripts/visual/` — `BiomeAtmosphere25D` (sombras de contato 2.5D, raios volumétricos, cáusticas aquáticas e vinheta atmosférica com modo `LEVE`).
- `supabase/` — `migrations/001_speedrun_ranking.sql`, `migrations/002_global_ranking_v2.sql`, `functions/submit-run/`, `functions/get-ranking/`.
- `tests/` — Suítes automatizadas de validação (`test_stage16..23`, `run_10_campaign_benchmark.gd`).

## 3. Fluxo de Injeção por Fase (`CharacterBody2D._ready()`)

Ao carregar qualquer fase dos 4 mundos, o protagonista (Android clássico 2D em `pastas/player/android/android_player.png`) inicializa automaticamente:
1. `KyraSystem.attach_to_stage()` *(somente quando `GameSettings.is_kyra_enabled() == true`; padrão `false`)*
2. `ExplorationSpawner.attach_to_stage()` *(NPCs atrás do spawn, relíquias/segredos sobre rotas naturais e degraus naturais de 2 saltos exclusivamente para portais secretos/desafio — **0 baús**)*
3. `PowerupSpawner.attach_to_stage()` *(apenas `PowerupHUD` para acompanhar evolução natural por moedas — **0 blocos artificiais**)*
4. `BiomeAtmosphere25D.attach_to_stage()` *(sombras de contato 2.5D, raios volumétricos e vinheta atmosférica)*

## 4. Interação Unificada de Portais & Desafios (`v1.23.0`)

- Portais (`SecretPortal`, `ChallengePortal`, `_ChallengeReturnPortal`) e NPCs (`ExplorerNPC`) registram-se no grupo `"active_interactable"` enquanto o jogador está na área de proximidade e expõem `trigger_interaction(player)`.
- Teclado (`W`/`↑`), Gamepad (`Y`/`D-Pad ↑`) e Touchscreen (D-Pad `↑` + botão contextual temporário `ContextInteractBtn` que aparece somente próximo ao alvo) disparam exatamente o mesmo fluxo.
- Todos os 4 desafios em `SpecialChallengeRoom` possuem `ChallengeStartReturnPortal` (saída imediata no início) e `ChallengeEndReturnPortal` (saída no final após conclusão).

## 4. Desempenho Web & Mobile

- Renderizador `gl_compatibility` sem threads (`Thread Support = false`), 100% compatível com GitHub Pages.
- Exportação `.pck` controlada em `~2,8 MB` (`index.pck`).
- Qualidade Visual (`AUTO` / `ALTO` / `LEVE`) reduz partículas automaticamente em dispositivos móveis Web mantendo `60 FPS`.
- Controles touchscreen em `12` botões organizados sem sobreposição (novas habilidades da Árvore acionadas contextualmente: salto duplo no ar, wall-jump na parede, combo consecutivo no botão Espada, defesa perfeita no botão Escudo).
