<div align="center">

# Android Cavern

**Jogo de plataforma 2D em pixel art ambientado em cavernas subterrâneas, desenvolvido na Godot Engine 4.8.**

[![Jogar no Navegador](https://img.shields.io/badge/▶_JOGAR_NO_NAVEGADOR-GitHub_Pages-3DDC84?style=for-the-badge)](https://rikelmeesxz.github.io/godot-2d-platformer/)

![Godot 4.8](https://img.shields.io/badge/Godot%20Engine-4.8-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Language-GDScript-355570)
![Art Style](https://img.shields.io/badge/Art%20Style-Pixel%20Art-153460)
![Platform](https://img.shields.io/badge/Platform-Desktop%20%7C%20Web%20%7C%20Mobile%20Touch-2ea44f)

<br>

![Android Cavern — Gameplay na Caverna Azul](docs/images/android_cavern_banner.png)

</div>

---

## Jogar Agora

Acesse a versão Web diretamente pelo navegador (sem instalação), com suporte a **teclado no computador** e **controles virtuais touchscreen em celulares e tablets**:

- **Link oficial:** https://rikelmeesxz.github.io/godot-2d-platformer/

---

## Sobre o Projeto

**Android Cavern** é um jogo de plataforma 2D retrô inspirado na atmosfera das fases subterrâneas clássicas de *Super Mario World*. Você controla uma adaptação em pixel art do robô verde do Android em uma expedição contínua por **três regiões subterrâneas conectadas**, enfrentando obstáculos de precisão, inimigos, um sistema de três vidas com checkpoints e um cronômetro de speedrun integrado.

O projeto combina pixel art nítida em resolução interna `640 × 320` (filtro `Nearest` e `Pixel Snap`), paralaxe multicamada, iluminação ambiental discreta e suporte tanto para **Desktop** (HD/Full HD com escala inteira) quanto para **Web** (WebGL 2.0 / WebAssembly).

---

## As Três Regiões Subterrâneas

A jornada avança progressivamente para níveis mais profundos do mundo subterrâneo, conectados por portais de transição dentro do próprio cenário (com bloqueio de progressão que impede pular fases antes de concluir a anterior):

### 1. Fase 1 — Caverna Azul (`Scenes/Main.tscn`)
Região introdutória com paleta azul-profunda, cristais luminosos, estalactites, primeiros obstáculos, esteiras, jump pads, inimigos e três checkpoints. A passagem carmesim na saída conduz à segunda região.

![Fase 1 — Caverna Azul](docs/images/fase_1_caverna_azul.png)

### 2. Fase 2 — Gruta Carmesim (`Scenes/stage_2_crimson.tscn`)
Região vulcânica de desafio intermediário com tons vermelhos e alaranjados, partículas de brasas, sequências de saltos mais exigentes, esteiras, correntes de vento, inimigos e três checkpoints até o portal abissal.

![Fase 2 — Gruta Carmesim](docs/images/fase_2_gruta_carmesim.png)

### 3. Fase 3 — Profundezas Subterrâneas (`Scenes/stage_3_depths.tscn`)
Região mais profunda e desafiadora da expedição, com estética mineral violeta/índigo, cristais ametista maiores, iluminação mais dramática, obstáculos combinados, três checkpoints e o Portal do Santuário que conclui a jornada.

![Fase 3 — Profundezas Subterrâneas](docs/images/fase_3_profundezas.png)

---

## Principais Funcionalidades

### Personagem Principal (`Scenes/character_body_2d.tscn`)
- Adaptação própria em pixel art do **mascote verde do Android** com animações (`idle`, `walk`, `jump`, `fall`, além de `hurt` e `death` preparadas).
- Movimentação responsiva com aceleração, fricção, **Coyote Time**, **Jump Buffer** e **altura variável de pulo**.
- **Ataque direcional** acionado pela ação `attack` (tecla `X` ou botão virtual `⚔`), com recarga de `0,26s` e proteção contra dano duplicado no mesmo golpe.
- Breve **invulnerabilidade visual pós-respawn** ao retornar a um checkpoint.

### Inimigos e Obstáculos
- **Inimigo Patrulheiro (`Scenes/character_body_2d_enemy.tscn`):** patrulha plataformas detectando bordas e paredes via `RayCast2D`; pode ser derrotado pelo ataque do jogador.
- **Inimigo Atirador (`Scenes/character_body_2d_bullet_enemy.tscn` e `Scenes/bullet.tscn`):** detecta o jogador, vira em sua direção, dispara projéteis periodicamente e pode ser derrotado pelo ataque.
- **Espinhos (`Scenes/spike.tscn`):** consomem uma vida ao contato.
- **Jump Pads (`Scenes/jump_pad.tscn`):** plataformas elásticas que impulsionam o personagem para cima.
- **Esteiras Rolantes (`Scenes/conveyor_area_2d.tscn` e `Scenes/conveyor_area_2d__1.tscn`):** aplicam velocidade horizontal contínua.
- **Correntes de Vento (`Scenes/wind.tscn` e `Scenes/wind_area_2d.tscn`):** geram empuxo vertical para atravessar trechos elevados.

### Sistema de Vidas, Checkpoints e Salvamento Automático (`Scripts/progress_manager.gd`)
- **Três Vidas:** toda nova jornada começa com exatamente **3 vidas** exibidas em corações na HUD. Cada morte válida desconta exatamente 1 vida (com trava contra colisões simultâneas) e reposiciona o personagem no último checkpoint ativado.
- **Game Over (`Scenes/gameover.tscn`):** acionado quando as 3 vidas se esgotam; selecionar `TENTAR NOVAMENTE` inicia uma nova jornada completa com 3 vidas a partir do início.
- **Checkpoints (`Scenes/checkpoint.tscn`):** totens de cristal distribuídos pelas três fases que acendem em verde pulsante com partículas ao contato e atualizam o ponto de retorno.
- **Salvamento Automático (`user://save_progress.json`):** salva automaticamente ao ativar checkpoints, perder uma vida (mantendo a jornada) ou avançar de fase, preservando fase atual, checkpoint, vidas, fases concluídas e tempo acumulado.
  - **Desktop:** salvo em `user://` do sistema operacional com proteção contra arquivos corrompidos ou incompletos.
  - **Web:** persistido via `IndexedDB` da Godot Web com espelho em `localStorage` *(sujeito à limpeza de dados do site ou modo anônimo do navegador)*.

### Interfaces, HUD e Controles Mobile

| Menu Principal | HUD, Vidas, Checkpoint e Cronômetro |
| :---: | :---: |
| ![Menu Principal do Android Cavern](docs/images/android_cavern_menu.png) | ![HUD mostrando vidas, fase, inimigos e cronômetro](docs/images/hud_vidas_cronometro.png) |

| Tela de Pausa | Controles Touchscreen (Mobile) |
| :---: | :---: |
| ![Tela de Pausa](docs/images/tela_pausa.png) | ![Controles touchscreen no celular](docs/images/controles_touchscreen_mobile.png) |

- **Menu Principal (`Scenes/MainMenu.tscn`):** cenário subterrâneo com paralaxe, cristais e protagonista animado; exibe `CONTINUAR` + `NOVO JOGO` (com confirmação) quando há progresso salvo, além de `RANKING`, `OPÇÕES`, `CRÉDITOS` e `SAIR` *(oculto na Web)*.
- **HUD Dinâmica (`Scenes/hud.tscn`):** independente da câmera (`CanvasLayer`), adapta sua paleta à região atual (`Caverna Azul`, `Gruta Carmesim` ou `Profundezas Subterrâneas`) exibindo vidas, nome da fase, inimigos derrotados e cronômetro.
- **Tela de Pausa (`Scenes/pause_menu.tscn`):** ativada por `Esc` ou pelo botão `||`, interrompe jogabilidade, dano e cronômetro mantendo a HUD visível, com `CONTINUAR`, `REINICIAR FASE` (preservando vidas e checkpoint atual) e `MENU PRINCIPAL`.
- **Tela de Opções (`Scenes/options_menu.tscn`):** ajustes reais de modo de tela (Janela / Tela Cheia), tamanho de janela (`1x`, HD, Full HD), escala pixel art (Inteira / Proporcional) e V-Sync.

### Sistema de Ranking (Speedrun)

![Tela de Ranking Global do Android Cavern](docs/images/tela_ranking.png)

O jogo conta com a arquitetura completa de **cronômetro e ranking de speedrun** integrada ao progresso:

- **Cronômetro Geral em Milissegundos (`00:00.000`):** conta de forma monotônica do início da Fase 1 até a conclusão da Fase 3, preservando o tempo entre fases, mortes, checkpoints e salvamentos, e pausando corretamente nos menus de pausa.
- **Tela de Conclusão da Jornada (`Scenes/journey_complete.tscn`):** exibe o tempo final, recorde pessoal, campo de apelido validado (`3–16` caracteres `[A-Za-z0-9_]`, com prévia) e envio do resultado.
- **Tela de Ranking (`Scenes/ranking.tscn` e `Scripts/ranking_client.gd`):** consulta assíncrona do Top 100 em ordem crescente de tempo com identificação por UUID local (sem exigir criação de conta) e preservação local do resultado quando offline.
- **Backend Supabase (`supabase/`):** o repositório inclui a migração SQL PostgreSQL com RLS (`supabase/migrations/001_speedrun_ranking.sql`), as Edge Functions `submit-run` e `get-ranking` e o guia de implantação (`supabase/README.md`). Para ativar o servidor global em produção, basta configurar a URL e a chave pública (`anon`) do projeto Supabase em `Scripts/ranking_client.gd`.

---

## Controles

### Computador (Teclado)

| Ação | Teclas |
| --- | --- |
| Mover para a esquerda | `←` (Seta Esquerda) ou `A` |
| Mover para a direita | `→` (Seta Direita) ou `D` |
| Pular *(altura variável)* | `Z` ou `↑` (Seta para Cima) |
| Atacar | `X` |
| Mirar ataque (cima / baixo no ar) | `↑` / `↓` |
| Pausar / Continuar | `Esc` |

### Celulares e Tablets (Touchscreen)

Os controles virtuais em pixel art aparecem automaticamente em dispositivos com tela sensível ao toque (com suporte a multitoque simultâneo para **Chrome Android**, **Opera Android**, tablets e dispositivos híbridos) e permanecem ocultos em computadores sem touchscreen:

| Botão | Posição na Tela | Ação |
| :---: | --- | --- |
| `←` / `→` | Canto inferior esquerdo | Movimentação contínua para esquerda e direita |
| `⚔` | Canto inferior direito (interno) | Atacar *(mesma ação `attack` do teclado)* |
| `↑` | Canto inferior direito (externo) | Pular *(suporta altura variável, Jump Buffer e Coyote Time)* |
| `\|\|` | Canto superior direito (abaixo da HUD) | Pausar e retomar a partida |

---

## Tecnologias Utilizadas

- **Engine:** [Godot Engine 4.8](https://godotengine.org/) (`4.8.stable`)
- **Linguagem:** GDScript
- **Renderização:** `Forward Plus` (Desktop) e `GL Compatibility` / `WebGL 2.0` (Web, sem `SharedArrayBuffer` / Thread Support desativado para compatibilidade direta com GitHub Pages)
- **Resolução e Gráficos:** Viewport interno `640 × 320`, filtro `Nearest`, `Pixel Snap` 2D, `stretch/mode = viewport`, `aspect = keep`, escala inteira no Desktop e proporcional na Web
- **Backend de Ranking (opcional/configurável):** Supabase (PostgreSQL + Edge Functions em Deno/TypeScript)

---

## Como Executar o Projeto Localmente

1. Instale a **Godot Engine 4.8** em [godotengine.org](https://godotengine.org/).
2. Clone o repositório:
   ```bash
   git clone https://github.com/RIKELMEESXZ/godot-2d-platformer.git
   ```
3. Abra o **Project Manager** da Godot Engine 4.8.
4. Clique em **Import** (*Importar*), selecione o arquivo `project.godot` na pasta clonada e clique em **Import & Edit**.
5. Pressione **`F5`** (ou clique em **Play**) para executar o jogo a partir do Menu Principal.

---

## Estrutura do Projeto

```text
.
├── Scenes/          # Cenas (.tscn): menus, 3 fases, jogador, inimigos, HUD, pausa, ranking e controles touch
├── Scripts/         # Scripts GDScript (.gd): física, combate, ProgressManager, RankingClient e interfaces
├── pastas/          # Sprites, tilesets, fontes bitmap, tema UI e recursos gráficos em pixel art
├── web/             # Shell HTML responsivo para exportação Web (detecção cross-browser de toque e tela cheia)
├── supabase/        # Migração SQL, Edge Functions (submit-run / get-ranking) e instruções de deploy do ranking
├── docs/images/     # Capturas reais do jogo usadas nesta documentação (ignoradas pela Godot via docs/.gdignore)
├── cenasfim/        # Recursos preservados da tela original de Game Over
├── export_presets.cfg # Preset de exportação Web (GL Compatibility, sem threads)
├── project.godot    # Configurações principais do projeto Godot 4.8
└── README.md        # Documentação principal do repositório
```

---

## Créditos e Licenças

Os créditos completos da equipe envolvida no desenvolvimento estão preservados integralmente dentro do jogo e podem ser acessados pelo botão **CRÉDITOS** no Menu Principal (`Scenes/titlescream.tscn` / `pastas/letras.png`).

### Atribuição do Mascote Android (CC BY 3.0)

O robô Android presente no jogo é reproduzido ou modificado a partir de trabalho criado e compartilhado pelo Google e utilizado de acordo com os termos descritos na licença [Creative Commons Attribution 3.0 (CC BY 3.0)](https://creativecommons.org/licenses/by/3.0/).

Este é um projeto independente e não possui afiliação, patrocínio ou endosso oficial do Google LLC.
