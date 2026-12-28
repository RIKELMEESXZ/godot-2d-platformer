# Godot 2D Platformer

![Godot 4.8](https://img.shields.io/badge/Godot%20Engine-4.8-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Language-GDScript-355570)
![Style](https://img.shields.io/badge/Art%20Style-Pixel%20Art-153460)
![Platform](https://img.shields.io/badge/Platform-Desktop%20%7C%20Web%20Ready-2ea44f)

Jogo de plataforma 2D em **pixel art** desenvolvido na **Godot Engine 4.8**, inspirado na atmosfera das fases subterrâneas clássicas de plataforma como *Super Mario World*. Explore cavernas escuras, supere obstáculos de precisão, enfrente inimigos e alcance o final da fase.

![Gameplay principal — Caverna subterrânea](docs/images/banner_gameplay.png)

---

## Sobre o Projeto

O **Godot 2D Platformer** propõe uma experiência direta de plataforma 2D retrô ambientada em um mundo subterrâneo dividido entre cavernas azul-profundas e galerias carmesins. O projeto combina estética pixel art nítida (`640 × 320`, filtro `Nearest`), profundidade em paralaxe multicamada, iluminação ambiental discreta e mecânicas clássicas de movimentação, obstáculos e combate.

---

## Galeria de Capturas

Todas as imagens abaixo são capturas reais do jogo executando na **Godot Engine 4.8**:

| Menu Principal | Esteiras, Espinhos e Jump Pad |
| :---: | :---: |
| ![Menu Principal](docs/images/menu_principal.png) | ![Caverna com esteira, espinhos e jump pad](docs/images/caverna_obstaculos.png) |

| Subterrâneo Profundo e Inimigos | Trecho Final da Fase |
| :---: | :---: |
| ![Subterrâneo profundo com inimigos e plataformas](docs/images/subterraneo_profundo.png) | ![Área final com cristais luminosos](docs/images/area_final.png) |

---

## Características e Funcionalidades

- **Menu Principal (`Scenes/MainMenu.tscn`):** tela inicial subterrânea com parallax em movimento, cristais iluminados, protagonista Android animado e botões com tema pixel art unificado (`JOGAR` ou `CONTINUAR` + `NOVO JOGO` com modal de confirmação quando há progresso salvo, `RANKING`, `OPÇÕES`, `CRÉDITOS` e `SAIR`, com `SAIR` ocultado automaticamente em builds Web).
- **Ranking Online de Speedrun (`Scenes/ranking.tscn`, `Scripts/ranking_client.gd` e `supabase/`):**
  - **Cronômetro Geral em Milissegundos (`00:00.000`):** acompanha a jornada completa nas 3 regiões (mantido entre fases, checkpoints, mortes e salvamentos; pausado na tela de pausa/menus; finalizado apenas na conclusão da Fase 3).
  - **Classificação Global (Top 100):** consulta assíncrona via HTTPS com destaques de 1º, 2º e 3º lugar, ordenação crescente pelo menor tempo válido de cada jogador (identificado por UUID único sem necessidade de conta) e apelido público validado (`3–16` caracteres `[A-Za-z0-9_]`).
  - **Backend Supabase (`supabase/`):** migração PostgreSQL com RLS somente-leitura para clientes (`speedrun_leaderboard`), histórico auditável (`speedrun_runs`) e Edge Functions (`submit-run` e `get-ranking`) com validação server-side, idempotência por `run_id` e rate-limiting. Resultados ficam preservados localmente caso não haja conexão.
- **Controles Touchscreen (`Scenes/touch_controls.tscn`):** botões virtuais pixel art (`←`, `→`, `↑` e Pausa) com detecção automática de dispositivos touch e suporte multitoque simultâneo, ocultos por padrão no computador.
- **Tela de Opções (`Scenes/options_menu.tscn`):** configurações funcionais em tempo real (`Modo de Tela` Janela/Tela Cheia, `Tamanho da Janela` 1x/HD/Full HD, `Escala Pixel Art` Inteira/Proporcional e `V-Sync`), preservando o viewport interno `640 × 320`.
- **Tela de Pausa (`Scenes/pause_menu.tscn`):** acessível a qualquer momento na fase com `Esc`, interrompendo jogabilidade, dano e cronômetro mantendo a HUD visível, com opções `CONTINUAR`, `REINICIAR FASE` (preservando as vidas atuais e o último checkpoint ativado) e `MENU PRINCIPAL` (sem apagar o progresso salvo).
- **Sistema de Três Vidas, Checkpoints e Salvamento Automático (`Scripts/progress_manager.gd` e `Scenes/checkpoint.tscn`):**
  - **Três Vidas:** toda nova jornada inicia com exatamente **3 vidas** exibidas na HUD; cada morte válida consome exatamente 1 vida (com trava contra colisões simultâneas no mesmo quadro e breve invulnerabilidade pós-respawn) e reposiciona o jogador no último checkpoint ativado. Ao chegar a zero vidas, o jogo exibe a tela de Game Over e `TENTAR NOVAMENTE` inicia uma nova jornada completa com 3 vidas no checkpoint inicial.
  - **Checkpoints:** três totens de cristal distribuídos pela fase (`CheckpointStart`, `Checkpoint1` na Caverna Azul e `Checkpoint2` na Gruta Carmesim) com ativação ao contato, iluminação verde pulsante e explosão de partículas.
  - **Salvamento Automático em JSON (`user://save_progress.json`):** grava automaticamente ao ativar checkpoints, perder uma vida mantendo a tentativa ou concluir uma fase, registrando versão do formato, fase atual, último checkpoint, posição de retorno, checkpoints ativados, fases concluídas e vidas restantes. Arquivos ausentes, corrompidos ou incompletos são tratados com segurança sem travar o jogo.
  - **Persistência Desktop e Web:** no Desktop o arquivo é gravado no diretório `user://` do sistema operacional; em builds Web (Godot WebAssembly) o caminho `user://` é mapeado nativamente para o **IndexedDB** do navegador (sujeito à limpeza de dados do site ou modo anônimo/privado do navegador).
- **Três Regiões Subterrâneas Conectadas:**
  - **Fase 1 — Caverna Azul (`Scenes/Main.tscn`):** região introdutória construída com `TileMapLayer` (`Scenes/word_1.tscn`), paralaxe multicamada, cristais azuis, iluminação ambiental discreta, partículas de poeira mineral e passagem carmesim na saída conectando para a Fase 2.
  - **Fase 2 — Gruta Carmesim (`Scenes/stage_2_crimson.tscn`):** região vulcânica de desafio intermediário com tons vermelhos e alaranjados, brasas ascendentes, esteiras, jump pads, corrente de vento, 3 checkpoints (`stage_2_start`, `stage_2_cp_1`, `stage_2_cp_2`) e passagem abissal conectando para a Fase 3.
  - **Fase 3 — Profundezas Subterrâneas (`Scenes/stage_3_depths.tscn`):** região abissal mais profunda com tileset mineral violeta/índigo (`Scenes/word_depths.tscn`), cristais ametista maiores, iluminação dramática, 3 checkpoints (`stage_3_start`, `stage_3_cp_1`, `stage_3_cp_2`) e Portal do Santuário conduzindo à conclusão da jornada.
- **Tela de Conclusão da Jornada (`Scenes/journey_complete.tscn`):** exibida ao finalizar as Profundezas Subterrâneas, destacando o tempo final (`00:00.000`), recorde pessoal, entrada de apelido com prévia para envio ao Ranking Global, colocação confirmada pelo servidor e opções `VER RANKING`, `NOVA JORNADA` e `MENU PRINCIPAL`.
- **Personagem Jogável (`Scenes/character_body_2d.tscn`):** protagonizado por uma adaptação em pixel art do robô verde do Android (`pastas/player/android/android_player.png`), com movimentação horizontal com aceleração e fricção, pulo responsivo com *Coyote Time*, *Jump Buffer* e altura variável preservando os parâmetros físicos originais, invulnerabilidade pós-respawn, animações (`idle`, `walk`, `jump`, `fall`, além de `hurt` e `death` preparadas) e ataque direcional.
- **Obstáculos e Elementos Interativos:**
  - **Espinhos (`Scenes/spike.tscn`):** levam à tela de Game Over ao contato.
  - **Jump Pads (`Scenes/jump_pad.tscn`):** plataformas elásticas animadas que impulsionam o personagem para cima.
  - **Esteiras Rolantes (`Scenes/conveyor_area_2d.tscn` e `Scenes/conveyor_area_2d__1.tscn`):** aplicam velocidade horizontal ao jogador sobre a superfície.
  - **Correntes de Vento (`Scenes/wind.tscn` e `Scenes/wind_area_2d.tscn`):** aplicam impulso vertical contínuo para atravessar trechos verticais.
  - **Área de Finalização (`FinishAre`):** encerra a fase ao ser alcançada e encaminha para a tela de créditos.
- **Inimigos:**
  - **Inimigo Patrulheiro (`Scenes/character_body_2d_enemy.tscn`):** patrulha plataformas detectando bordas e paredes com `RayCast2D`, pode ser derrotado pelo ataque do jogador e aciona Game Over ao contato.
  - **Inimigo Atirador (`Scenes/character_body_2d_bullet_enemy.tscn` e `Scenes/bullet.tscn`):** detecta o jogador, vira na sua direção, dispara projéteis periodicamente e pode ser derrotado pelo ataque.
- **HUD em Pixel Art (`Scenes/hud.tscn` e `Scripts/hud.gd`):** interface unificada independente da câmera (`CanvasLayer`) com fonte bitmap PT-BR (`Nearest`) e tema dinâmico por região (`Caverna Azul`, `Gruta Carmesim` e `Profundezas Subterrâneas`), exibindo os **3 corações de vida** atualizados em tempo real, identificação da fase/região, inimigos derrotados e cronômetro da tentativa.
- **Tela de Game Over (`Scenes/gameover.tscn`):** tela subterrânea carmesim animada (*fade-in*) com o protagonista Android derrotado, acionada por espinhos, inimigos ou projéteis, com botões `TENTAR NOVAMENTE`, `MENU PRINCIPAL` e `SAIR` *(oculto na Web)*.
- **Tela de Créditos no Jogo (`Scenes/titlescream.tscn`):** exibe integralmente os créditos originais da equipe e a atribuição oficial do mascote Android (CC BY 3.0), acessível pelo menu principal ou ao completar a fase.

---

## Tecnologias Utilizadas

- **Engine:** [Godot Engine 4.8](https://godotengine.org/) (`4.8.stable`)
- **Linguagem:** GDScript
- **Renderização:** `Forward Plus` (Desktop) e `GL Compatibility` configurado para exportação Web (`WebGL 2.0`)
- **Resolução e Gráficos:** Viewport interno `640 × 320` com filtro `Nearest`, pixel snap 2D ativo e escala `viewport` + `keep` (`scale_mode = integer` no Desktop para nitidez pixel-perfect em HD `1280 × 720` e Full HD `1920 × 1080`, e `fractional` na Web)

---

## Controles

| Ação | Teclas |
| --- | --- |
| Mover para a esquerda | `←` (Seta Esquerda) ou `A` |
| Mover para a direita | `→` (Seta Direita) ou `D` |
| Pular | `Z` ou `↑` (Seta para Cima) |
| Mirar ataque (cima / baixo) | `↑` / `↓` |
| Atacar | `X` |
| Pausar / Continuar | `Esc` |

---

## Como Executar o Projeto na Godot 4.8

1. Baixe e instale a **Godot Engine 4.8** em [godotengine.org](https://godotengine.org/).
2. Clone o repositório:
   ```bash
   git clone https://github.com/RIKELMEESXZ/godot-2d-platformer.git
   ```
3. Abra o **Project Manager** da Godot Engine 4.8.
4. Clique em **Import** (*Importar*), acesse a pasta clonada e selecione o arquivo `project.godot`.
5. Clique em **Import & Edit** (*Importar e Editar*).
6. Pressione **`F5`** (ou clique em **Run Project / Play**) para iniciar o jogo a partir do Menu Principal.

---

## Estrutura do Projeto

```text
.
├── Scenes/          # Cenas do jogo (.tscn): menus, fase principal, jogador, inimigos e obstáculos
├── Scripts/         # Scripts GDScript (.gd) e metadados (.uid)
├── pastas/          # Sprites, tilesets, fundos em pixel art e recursos do ambiente subterrâneo
├── cenasfim/        # Recursos de tema da tela de Game Over
├── docs/images/     # Capturas reais do jogo utilizadas na documentação (ignoradas pela Godot via .gdignore)
├── default_btn.tres # Tema padrão dos botões de interface
├── project.godot    # Configurações principais do projeto Godot 4.8
├── .gitignore       # Regras de exclusão de cache e arquivos temporários
└── README.md        # Documentação do repositório
```

---

## Créditos e Licenças

Os créditos completos da equipe envolvida no desenvolvimento estão preservados e podem ser visualizados diretamente dentro do jogo através do botão **CREDITOS** no Menu Principal.

### Atribuição do Mascote Android (CC BY 3.0)

O robô Android presente no jogo é reproduzido ou modificado a partir de trabalho criado e compartilhado pelo Google e utilizado de acordo com os termos descritos na licença [Creative Commons Attribution 3.0 (CC BY 3.0)](https://creativecommons.org/licenses/by/3.0/).

Este é um projeto independente e não possui afiliação, patrocínio ou endosso oficial do Google LLC.
