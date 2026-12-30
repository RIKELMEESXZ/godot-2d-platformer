# Android Cavern

🎮 **Jogue diretamente no navegador (Desktop e Celular):**  
👉 **https://rikelmeesxz.github.io/godot-2d-platformer/**

**Versão atual:** `v1.24.1` — *Protagonista Android Clássico em 2D + Quatro Mundos Limpos*  
**Engine:** Godot Engine 4.8 (GDScript) | **Desenvolvedor:** `RK7 TTS`

![Menu Principal — Android Cavern v1.24.1](docs/images/v1241_menu_2d.png)

---

## Sobre o Jogo

**Android Cavern** é um jogo de plataforma 2D clássico com exploração, combate corpo a corpo, segredos, desafios opcionais e quatro mundos temáticos distintos — construído sobre a base limpa da `v1.17.0`, com cenários abertos, responsivos e sem poluição de blocos frágeis, baús ou obstáculos artificiais.

---

## Os Quatro Mundos (12 Fases + 4 Arenas de Chefes)

| Mundo | Fases Principais | Chefe (9 HP, 3 Fases) | Destaque |
|---|---|---|---|
| **1 — Cavernas Subterrâneas** | 1-1 Caverna Azul, 1-2 Gruta Carmesim, 1-3 Profundezas | **Senhor do Santuário** | 24 Cristais Energéticos, passagens secretas e exploração clássica |
| **2 — Superfície Lunar** | 2-1 Crateras da Lua, 2-2 Plataformas Orbitais, 2-3 Cidadela Estelar | **Guardião Orbital** | Baixa gravidade (`0.56×`), saltos amplos e inimigos espaciais |
| **3 — Núcleo da Terra** | 3-1 Cavernas de Lava, 3-2 Forja Vulcânica, 3-3 Coração Magmático | **Titã Magmático** | Gêiseres vulcânicos, lava, pontes sólidas e golens de obsidiana |
| **4 — Reino Aquático** | 4-1 Recife Submerso, 4-2 Ruínas Afundadas, 4-3 Fossa Abissal | **Leviatã Abissal** | Física subaquática (`0.24×`), nado livre e mergulho controlado |

### Conteúdos Especiais
- **Fase Especial de Natal:** acessível diretamente pelo menu principal, independente da campanha e do ranking, com neve, 6 presentes, música natalina e pulo especial (`2×` toque rápido / `4×` segurar).
- **Fases Procedurais por Seed:** gerador determinístico nos quatro biomas (Caverna, Lunar, Núcleo e Aquático).
- **4 Desafios Opcionais:** salas de desafio próprias (1 por mundo), todas equipadas com **Portal de Retorno Inicial** (sair imediatamente sem recompensa) e **Portal de Retorno Final** (vitória sem duplicação).

---

## Galeria Real do Jogo (`v1.24.1` — Android Clássico 2D)

| Antes (`v1.24.0` — 3D) | Depois (`v1.24.1` — Android Clássico 2D) |
|---|---|
| ![Antes Menu 3D](docs/images/s24_main_menu.png) | ![Depois Menu 2D](docs/images/v1241_menu_2d.png) |

| Seleção dos 4 Mundos | Menu de Desafios e Conquistas |
|---|---|
| ![Seleção de Mundos](docs/images/s24_world_select.png) | ![Desafios e Conquistas](docs/images/s24_challenges_menu.png) |

| Menu de Exploração — Missões | Menu de Exploração — Mapa Visual |
|---|---|
| ![Exploração Missões](docs/images/s24_exploration_quests.png) | ![Exploração Mapa](docs/images/s24_exploration_map.png) |

| Mundo 1 — Caverna Azul (2D) | Mundo 2 — Superfície Lunar (2D) |
|---|---|
| ![Fase 1 Caverna Azul 2D](docs/images/v1241_world1_idle.png) | ![Mundo 2 Lunar 2D](docs/images/v1241_world2_lunar.png) |

| Mundo 3 — Núcleo da Terra (2D) | Mundo 4 — Reino Aquático (2D) |
|---|---|
| ![Mundo 3 Núcleo 2D](docs/images/v1241_world3_core.png) | ![Mundo 4 Aquático 2D](docs/images/v1241_world4_aquatic.png) |

| Combate 2D (Espada / Chefe) | Controles Touchscreen + Portal (`844×390`) |
|---|---|
| ![Ataque Espada 2D](docs/images/v1241_world1_attack.png) | ![Controles Mobile Portal 2D](docs/images/v1241_mobile_portal_844x390.png) |

| Arena do Senhor do Santuário (2D) | Ranking e Créditos (`v1.24.1`) |
|---|---|
| ![Combate Chefe 2D](docs/images/v1241_boss_combat.png) | ![Ranking](docs/images/s24_ranking.png) |

---

## Principais Funcionalidades

- **Movimentação e Combate:** Corrida responsiva, pulo variável (Coyote Time + Jump Buffer), **Espada**, **Escudo Frontal** com barra de energia e *guard-break*, **Dash Energético** e **Stomp** (pisar em inimigos).
- **Progressão Clássica:** `5` vidas iniciais, checkpoints automáticos, `100 moedas = +1 vida extra`, **Forma Ampliada** por moedas (`1,25×`, absorve 1 impacto) e `24` Cristais Energéticos.
- **Portais entre Mundos:** 5 portais secretos posicionados em áreas naturalmente elevadas das fases, com interação intencional no teclado (`W`/`↑`) e no celular (D-Pad `↑` e botão contextual discreto `PORTAL` exibido somente ao lado do portal).
- **Feedback Tátil (Vibração Mobile):** opção persistente `VIBRAÇÃO (MOBILE): ATIVADA / DESATIVADA` em `OPÇÕES`, com durações curtas calibradas (`10–50 ms` + padrão comemorativo ao vencer chefes) e agrupamento anti-excesso. Compatível com Android nativo e Web Vibration API sem causar erros em computadores.
- **Ranking e Persistência:** salvamento automático local (Desktop e Web `localStorage`), tela de Ranking com tempos por fase (incluindo o registro `[DEMO]` de **Rikelme Moreira** em `00:43 / 00:31 / 01:08 = 02:22.000`, `30/12/2026`) e isolamento total dos modos Treino/Revanche/Natal.
- **Áudio Dinâmico:** trilhas originais para os 4 mundos, 4 chefes, menu e Natal com controles independentes de **Efeitos (SFX)** e **Música**.

---

## Controles

### Computador (Teclado)
| Ação | Teclas |
|---|---|
| Mover / Nadar | `A` / `D` ou `←` / `→` |
| Interagir com Portais / NPCs / Subir na Água | `W` ou `↑` |
| Mergulhar na Água | `S` ou `↓` |
| Pular (toque curto / longo) | `Espaço` ou `Z` |
| Atacar (Espada) | `X` ou `J` |
| Defender (Escudo) | `V` ou `K` |
| Dash Energético | `Shift` ou `C` |
| Pausar / Voltar | `Esc` |

### Celular e Tablet (Touchscreen Web)
- **Esquerda:** D-Pad de 4 direções (`←`, `→`, `↑` interagir/nadar, `↓` mergulhar).
- **Direita:** Botões dedicados de **Espada**, **Escudo**, **Pulo** e **Dash**, além de **Pausa** no canto superior direito.
- **Botão Contextual:** aparece discretamente na base central **apenas** quando o jogador está próximo a um portal ou explorador.

---

## Como Executar Localmente

1. Instale a **Godot Engine 4.8**.
2. Clone o repositório e selecione a branch `develop`:
   ```bash
   git clone https://github.com/RIKELMEESXZ/godot-2d-platformer.git
   cd godot-2d-platformer
   git checkout develop
   ```
3. Abra `project.godot` na Godot 4.8 e pressione `F5` (ou execute a suíte automatizada `tests/test_stage24_4world_reconstruction.gd`).

---

## Documentação e Histórico

- [Contexto Permanente](docs/CONTEXTO_PERMANENTE.md)
- [Roadmap](docs/ROADMAP.md)
- [Balanceamento](docs/BALANCEAMENTO.md)
- [Arquitetura](docs/ARQUITETURA.md)
- [Análise de Ranking Global](docs/RANKING_GLOBAL_ANALISE.md)
- Histórico de versões arquivadas (`v1.18.0`–`v1.23.0`): preservado integralmente na branch `backup/pre-restore-v1.23.0` e em `docs/historico_v1.23.0/`.

---

## Créditos e Atribuições

- **Desenvolvedor:** `RK7 TTS`
- **Mascote Android (CC BY 3.0):** O robô Android é reproduzido ou modificado a partir de trabalho criado e compartilhado pelo Google e utilizado de acordo com os termos descritos na licença [Creative Commons Attribution 3.0](https://creativecommons.org/licenses/by/3.0/). Projeto independente, sem afiliação oficial com o Google.
