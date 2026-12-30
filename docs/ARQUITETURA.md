# ANDROID CAVERN — ARQUITETURA (`v1.25.0`)

## 1. Visão Geral
Projeto Godot Engine 4.8 em GDScript (`RK7 TTS & MR. MAGOO`), viewport interno pixel-perfect `640×320` com escalonamento responsivo (`integer` desktop / `fractional` Web) e renderizador `gl_compatibility` para Web (GitHub Pages sem threads).

## 2. Autoloads Oficiais (`project.godot`)
1. `ProgressManager` (`Scripts/progress_manager.gd` / `class_name GameProgress`): vidas (`5`), checkpoints, nova regra de Game Over (reinício automático na Fase 1), economia dual (`coins` da campanha x `coin_wallet` permanente), catálogo de compras/equipamento de skins e mascotes (`selected_skin_id`, `selected_mascot_id` padrão `"none"`), 24 cristais, 4 mundos, conquistas, versão única (`GAME_VERSION = "1.25.0"`) e persistência Desktop + Web (`localStorage`).
2. `RankingClient` (`Scripts/ranking_client.gd` / `class_name OnlineRanking`): validação de apelido/run, persistência local e registro `[DEMO]` protegido de Rikelme Moreira (`142000 ms` / `02:22`).
3. `StageTransition` (`Scripts/stage_transition.gd` / `class_name PortalTransition`): transições animadas com bloqueio de entrada e fade.
4. `AudioManager` (`Scripts/audio_manager.gd`): gestão de trilhas BGM por bioma (incluindo `shop_menu.tscn` na trilha `"menu"`).
5. `ExplorationState` (`Scripts/exploration/exploration_manager.gd` / `class_name ExplorationManager`): missões reais (10), relíquias (4), segredos (4), exploradores (4) e 4 desafios opcionais com portais de retorno.

## 3. Novos Módulos da Etapa 25 (`v1.25.0`)
- **Catálogo e Shader 2D (`Scripts/customization_catalog.gd`, `Scripts/shaders/android_skin_2d.gdshader`):** define as 6 skins cosméticas 2D (mapeamento de paleta plana usando `varying vec4 v_modulate` preservando contorno preto e olhos brancos sobre `android_player.png`) e os 4 mascotes opcionais (`kyra`, `ignis`, `boreal`, `astral`).
- **Loja de Personalização (`Scenes/shop_menu.tscn`, `Scripts/shop_menu.gd`):** interface responsiva com exatamente 2 abas (`SKINS (2D)` e `MASCOTES`), saldo permanente, prévia animada e proteção contra compra duplicada, saldo negativo ou equipamento de itens não possuídos.
- **Sistema Reutilizável de Mascotes (`Scripts/kyra/*`, `Scenes/kyra_pet.tscn`, `Scenes/kyra_hud.tscn`, `Scenes/bijuu_orb.tscn`):**
  - `KyraSystem.attach_to_stage()` instancia pet e `KyraHUD` **somente** quando `GameProgress.has_active_mascot()` é verdadeiro; **zero** `spirit_energy_node` nas fases.
  - `PetController`, `PetAbilities`, `PetEvolution`, `MountController`, `ChakraMantle` e `NaturalEnergy` adaptam-se dinamicamente ao `mascot_id` (sprites originais para `kyra`; sprites pixel art `128×64` em `pastas/mascots/{ignis,boreal,astral}_sheet.png` para os demais; `_FrostSlowNode` em `bijuu_orb.gd` para lentidão glacial do Boreal).
- **Novos Créditos (`Scenes/titlescream.tscn`, `Scripts/titlescreen.gd`):** `A REALIDADE DOS DESENVOLVEDORES` com `RK7 TTS & MR. MAGOO`, versão dinâmica `GameProgress.get_display_version()`, `ProgressBar` decorativa vermelha em `2%` (`SanityBar`), fontes bitmap atualizadas com glifos `&`, `%`, `$` (`pastas/ui/ui_font*.fnt/.png`) e atribuição CC BY 3.0.
- **Movimentação, Combate e Gamepad (`Scripts/character_body_2d.gd`, `Scripts/bullet.gd`, `Scripts/combat_vfx.gd`, `Scripts/touch_controls.gd`, `project.godot`):** Pulo Duplo, Wall Slide/Jump, Air Dash, Combo 3x, Golpe Carregado, Pogo, Guarda Perfeita com reflexão de projéteis, hit-stop, arcos de espada, SFX extras, botões touch de mascote condicionais e mapeamento completo de Gamepad.
