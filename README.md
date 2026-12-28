# Jogo de Plataforma 2D Subterrâneo (Godot)

> **Nome configurado no projeto:** `jogo` (pasta `teste_com_gameover`)

## Descrição

Um jogo de plataforma 2D em **pixel art** desenvolvido na **Godot Engine**, inspirado na atmosfera das fases subterrâneas de *Super Mario World*. O projeto conta com um menu inicial, tela de créditos e uma fase jogável ambientada em um cenário escuro e subterrâneo repleto de plataformas, obstáculos, espinhos, elementos interativos e inimigos.

## Engine e Versão

- **Engine:** Godot Engine **4.8** (`4.8.stable`)
- **Renderizador:** Forward Plus
- **Resolução base (Viewport):** `640 × 320` (`stretch/mode = viewport`)
- **Filtro de textura padrão:** `Nearest` (`default_texture_filter = 0`, ideal para pixel art)

## Objetivo do Projeto

Construir e evoluir um jogo de plataforma 2D em pixel art na Godot Engine, combinando estética retrô subterrânea com mecânicas clássicas de movimentação, desvio de obstáculos e combate contra inimigos.

## Funcionalidades Existentes

- **Menu Principal (`Scenes/MainMenu.tscn`):** tela inicial com opções para iniciar o jogo, visualizar os créditos e sair.
- **Tela de Créditos (`Scenes/titlescream.tscn`):** exibição animada dos créditos da equipe com botão para retornar ao menu principal.
- **Fase Subterrânea (`Scenes/Main.tscn`):**
  - Mapa construído com `TileMapLayer` (`Scenes/word_1.tscn`).
  - Fundo em paralaxe multicamada (`ParallaxBackground`) com arcos, colunas rochosas e estalactites inspirados em cavernas clássicas de plataforma 2D, com transição suave de tonalidade conforme a profundidade.
  - Camadas decorativas sem colisão (`Scripts/underground_environment.gd`) com variações de pedra natural nas paredes, estalactites, pedregulhos, pequenas formações rochosas e aglomerados de cristais subterrâneos.
  - Iluminação ambiental discreta (`CanvasModulate` + `PointLight2D` nos cristais, no personagem e na área final) e partículas sutis de poeira mineral (`CPUParticles2D`).
- **Personagem Jogável (`Scenes/character_body_2d.tscn`):**
  - Movimentação horizontal com aceleração e fricção suaves.
  - Pulo e troca automática de animações (`idle`, `walk`, `jump`, `fall`).
  - Ataque direcional com área de acerto (`AttackArea2D`).
- **Obstáculos e Elementos de Fase:**
  - **Espinhos (`Scenes/spike.tscn`):** levam à tela de Game Over ao contato com o jogador.
  - **Jump Pads (`Scenes/jump_pad.tscn`):** plataformas elásticas com animação que impulsionam o jogador para cima.
  - **Esteiras Rolantes (`Scenes/conveyor_area_2d.tscn` e `Scenes/conveyor_area_2d__1.tscn`):** áreas que aplicam velocidade horizontal ao personagem.
  - **Correntes de Vento (`Scenes/wind.tscn` e `Scenes/wind_area_2d.tscn`):** áreas com animação visual que aplicam impulso vertical ao jogador.
  - **Área de Finalização (`FinishAre` em `Scenes/Main.tscn`):** conclui a fase ao ser alcançada e encaminha para a tela de créditos.
- **Inimigos:**
  - **Inimigo Patrulheiro (`Scenes/character_body_2d_enemy.tscn`):** caminha pelas plataformas, detecta paredes e bordas usando `RayCast2D`, pode ser derrotado pelo ataque do jogador e aciona o Game Over ao contato.
  - **Inimigo Atirador (`Scenes/character_body_2d_bullet_enemy.tscn` e `Scenes/bullet.tscn`):** detecta a aproximação do jogador, vira na sua direção, dispara projéteis periodicamente (que se destroem ao colidir com paredes ou acertar o jogador) e pode ser derrotado pelo ataque do jogador.
- **Tela de Game Over (`Scenes/gameover.tscn`):** exibida quando o jogador é atingido por espinhos, inimigos ou projéteis, com animação de entrada (*fade-in*) e botões *Restart* e *Quit Game*.

## Controles Atuais

| Ação | Teclas |
| --- | --- |
| Mover para a esquerda | `←` (Seta Esquerda) ou `A` |
| Mover para a direita | `→` (Seta Direita) ou `D` |
| Pular | `Z` ou `↑` (Seta para Cima) |
| Mirar ataque (cima/baixo) | `↑` / `↓` |
| Atacar | `X` |

## Como Abrir e Executar na Godot

1. Instale a **Godot Engine 4.8** (disponível em [godotengine.org](https://godotengine.org/)).
2. Clone ou baixe este repositório:
   ```bash
   git clone <URL-DO-REPOSITORIO>
   ```
3. Abra o **Gerenciador de Projetos da Godot** (*Project Manager*).
4. Clique em **Importar** (*Import*), navegue até a pasta do projeto e selecione o arquivo `project.godot`.
5. Clique em **Importar e Editar** (*Import & Edit*).
6. Pressione **`F5`** (ou clique no botão **Executar Projeto / Play** no canto superior direito) para iniciar o jogo a partir do Menu Principal.

## Estrutura de Pastas

```text
.
├── Scenes/          # Cenas do jogo (.tscn), incluindo menu, fase principal, jogador, inimigos e obstáculos
├── Scripts/         # Scripts GDScript (.gd) e seus arquivos .uid
├── pastas/          # Sprites, tilesets, fundos em pixel art e recursos do ambiente subterrâneo (`pastas/underground/`)
├── cenasfim/        # Recursos de tema usados na tela de Game Over
├── default_btn.tres # Tema padrão dos botões de interface
├── project.godot    # Arquivo de configuração principal do projeto Godot
├── .gitignore       # Regras para evitar versionamento de cache e arquivos temporários
└── README.md        # Documentação do projeto
```

## Créditos e Referências

### Equipe (conforme tela de créditos em `pastas/letras.png`)

- **Roteiro:** Ana, Carlos Augusto, Emilly Vitória, João Pedro Almeida, Lara Queeren, Maria Eduarda, Mary Fernanda, Paulo Henrique, Sarah, Stace
- **Desenho:** Yasmim, Sophia, Emanuel, Júlia, Greiciane, João Lucas, João Gomez, Áquila, Emilly Raika, Beatriz
- **Vetorização:** Isaque Miron, Kauã, Cauã Linhares, João Guilherme, Nikalisson, João Pedro Freitas
- **Programação:** Rikelme Moreira, João Victor Oliveira, Juan Riquelme Sardinha, Arthur Martins, Gabriel Peixoto, Lucas Miranda

### Referências

- Inspiração visual e temática: fases subterrâneas de *Super Mario World* (Nintendo).
- Engine: [Godot Engine](https://godotengine.org/).
