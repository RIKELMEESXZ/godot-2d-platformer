# Android Cavern

🎮 **Jogue diretamente no navegador (Desktop e Celular):**  
👉 **https://rikelmeesxz.github.io/godot-2d-platformer/**

**Versão atual:** `v1.25.2` — *Correções Nativas Android, D-Pad 8 Direções, Game Over por Mundo, `CHEFE+`, Ranking e Novos Ícones*  
**Engine:** Godot Engine 4.8 (GDScript) | **Desenvolvedores:** `RK7 TTS & MR. MAGOO`

📦 **Download APK Android (`arm64-v8a`, Android 7.0+ / API 36):**  
👉 **https://github.com/RIKELMEESXZ/godot-2d-platformer/releases/latest**

![Menu Principal — Android Cavern v1.25.0](docs/images/s25_menu.png)

---

## Sobre o Jogo

**Android Cavern** é um jogo de plataforma 2D clássico com exploração, combate corpo a corpo, segredos, desafios opcionais, personalização com moedas do jogo, mascotes opcionais e quatro mundos temáticos limpos — preservando o **Android clássico em 2D** e cenários sem poluição de blocos frágeis, baús, barreiras ou pedestais artificiais.

---

## Novidades da Versão `v1.25.2`

- **Botão Voltar Nativo do Android Corrigido:** o botão/gesto Voltar não encerra mais o jogo abruptamente (`quit_on_go_back = false`) — pausa/retoma durante fases, retorna ao menu anterior em submenus, bloqueia interrupções durante transições e exibe confirmação `DESEJA SAIR DO JOGO?` (`SIM`/`NÃO`) no Menu Principal salvando os dados antes de sair.
- **Game Over Definitivo por Mundo:** perder todas as `5` vidas reinicia automaticamente na **Fase 1 do mundo atual** (`1-1`, `2-1`, `3-1` ou `4-1`) com `5` vidas, preservando carteira permanente, skins, mascotes, mundos desbloqueados, conquistas e recordes.
- **D-Pad 8 Direções Estilo Console:** direcional circular/cruz ergonômico com zona morta central, 8 setores angulares (incluindo diagonais simultâneas), arrasto fluido sem levantar o polegar, liberação imediata anti-travamento, multitouch completo e fim definitivo do pulo automático ao tocar em Cima (pulo exclusivo no botão de Pulo em terra; nado preservado na água).
- **Balanceamento Exclusivo do Modo `CHEFE+`:** dobra a vida máxima dos 4 chefes (`9 → 18 HP`) apenas em `CHEFE+` e ativa regeneração gradual contínua (`1 HP / 10s`) **exclusivamente quando houver mascote ativo** (`0` regeneração jogando solo).
- **Ranking Atualizado:** remoção da marca visual `[DEMO]`, preservação de **Rikelme Moreira** (`02:22.000`) e inclusão de **Mr. Magoo** (`02:22.500`, `500 ms` atrás) com exibição nítida de milissegundos e ordenação dinâmica.
- **Menu Secreto Assinado do Desenvolvedor (Créditos):** validação 100% offline via **RSA-2048** vinculada ao perfil (`+5.000` moedas de uso único na carteira, sem senha universal no código público).
- **Novo Conjunto de Ícones Android:** clássico `192×192`, adaptativo foreground/background `432×432`, monocromático Android 13+ `432×432` e `512×512`.

---

## Novidades da Versão `v1.25.1` (Polimento e Estabilidade)

- **Movimentação e Combate Refinados:** aceleração/frenagem mais responsivas, tolerância de quina no teto, janela de *wall-jump coyote* (`0.09s`), parada limpa de Dash contra paredes, alcance de espada refinado (`14 px`), brilho dourado na janela ativa de **Guarda Perfeita** e sombras suaves de contato no protagonista 2D e mascotes.
- **Mascotes e Mundos 2–4 Blindados:** recuperação imediata dos 4 mascotes após respawn/morte, proteção contra travamento em paredes/portais/transições e paridade completa de Escudo, Contra-Ataque, Manto e Forma Ampliada nos Mundos 2, 3 e 4.
- **Visual, Transições e Desempenho Mobile:** banners temáticos em `StageTransition` para os 4 mundos, brilho de chegada em portais, halo animado nos portais secretos, efeitos ambientais leves em lava e água, contraste reforçado na HUD (`CoinPill`), redução de alocações por frame (`KyraHUD` e HUDs dos Mundos 2–4), limites enxutos de partículas/SFX em modo leve e controles touchscreen refinados com suporte multitouch simultâneo.

---

## Novidades da Versão `v1.25.0`

- **Nova Regra Oficial de Game Over:** O jogador inicia com `5` vidas; perder `1` vida retorna ao último checkpoint válido; perder todas as `5` vidas exibe a tela `GAME OVER` e **reinicia automaticamente a campanha na Fase 1 — Caverna Azul (`Main.tscn`)** com `5` vidas e progresso da tentativa zerado (nunca registrando tentativas interrompidas no ranking), **preservando integralmente a carteira permanente, skins, mascotes comprados, conquistas e recordes**.
- **Carteira Permanente de Moedas (Economia Dual):**
  - **Moedas da Campanha:** `100 moedas = +1 vida extra` (e `15 moedas` ampliam o protagonista quando jogando solo).
  - **Carteira Permanente:** acumula todas as moedas coletadas, **nunca é zerada no Game Over**, não é reduzida ao ganhar vida extra e é usada exclusivamente na Loja.
- **Loja de Personalização (`LOJA` — 2 Abas: `SKINS (2D)` e `MASCOTES`):**
  - **6 Skins Clássicas 2D (100% cosméticas, zero 3D, zero mudança de atributos):** `Clássica Verde` (grátis), `Glacial Azul` (`100`), `Magmática Vermelha` (`200`), `Cósmica Violeta` (`300`), `Sombria` (`400`) e `Dourada` (`500`).
  - **4 Mascotes Opcionais (padrão `MASCOTE: NENHUM`):** **Kyra** — Raposa Espiritual (gratuita e desbloqueada), **Ignis** — Dragão de Fogo (`300`), **Boreal** — Lobo Glacial (`400`, desacelera inimigos comuns) e **Astral** — Dragão Cósmico (`600`, ondas estelares). Cada mascote acompanha o jogador, usa habilidades (`1.2s` normal / `3.5s` carregado), evolui com `15` moedas (em vez de crescer o protagonista), libera **Montaria** e **Manto** (mutuamente exclusivo com a transformação da forma pequena) e oculta completamente sua HUD e botões touch quando definido como `NENHUM`.
- **Movimentação, Combate e Gamepad Recuperados:** Pulo Duplo, Wall Slide e Wall Jump, Air Dash, Combo de Espada em 3 golpes, Golpe Carregado, Ataque Aéreo Descendente (Pogo), **Guarda Perfeita** com reflexão de projéteis inimigos compatíveis, efeitos de impacto/*hit-stop*/passos/aterrissagem e suporte completo a controles **Gamepad** (Xbox/Bluetooth).
- **Novos Créditos (`A REALIDADE DOS DESENVOLVEDORES`):** tela bem-humorada creditando `RK7 TTS & MR. MAGOO`, versão oficial dinâmica `v1.25.0`, barra decorativa vermelha de sanidade mental em `2%` e atribuição separada da licença CC BY 3.0.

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
- **4 Desafios Opcionais:** salas próprias (1 por mundo), equipadas com Portal de Retorno Inicial e Portal de Retorno Final.

---

## Galeria Real do Jogo (`v1.25.0`)

| Menu Principal (`LOJA` + `MASCOTE: NENHUM`) | Novos Créditos (`A REALIDADE DOS DESENVOLVEDORES`) |
|---|---|
| ![Menu Principal v1.25.0](docs/images/s25_menu.png) | ![Créditos v1.25.0](docs/images/s25_credits_humor.png) |

| Loja — Aba Skins Clássicas 2D (6 Paletas) | Loja — Aba Mascotes (`NENHUM` + 4 Mascotes) |
|---|---|
| ![Loja Skins 2D](docs/images/s25_shop_skins.png) | ![Loja Mascotes](docs/images/s25_shop_mascots.png) |

| Skin 2D em Gameplay (Modo Solo) | Mascote Kyra Opcional + HUD Espiritual |
|---|---|
| ![Skin Glacial Azul 2D](docs/images/s25_skin_gameplay.png) | ![Kyra em Gameplay](docs/images/s25_kyra_gameplay.png) |

| Nova Tela de Game Over (Reinicio Fase 1) | Controles Mobile + Mascote (`844×390`) |
|---|---|
| ![Game Over Auto-Restart](docs/images/s25_gameover.png) | ![Mobile Touch com Kyra](docs/images/s25_mobile_844x390.png) |

---

## Controles

### Computador (Teclado e Gamepad)
| Ação | Teclado | Gamepad |
|---|---|---|
| Mover / Nadar | `A` / `D` ou `←` / `→` | D-Pad / Analógico Esq. |
| Interagir / Subir na Água | `W` ou `↑` | `Y` / D-Pad Cima |
| Mergulhar / Ataque Pogo | `S` ou `↓` | D-Pad Baixo |
| Pular / Pulo Duplo / Wall Jump | `Espaço` ou `Z` | `A` |
| Espada (Combo 3x / Segurar: Carregado) | `X` | `X` |
| Escudo Frontal / Guarda Perfeita | `V` ou `K` | `B` ou `LB` |
| Dash / Air Dash | `Shift` ou `C` | `RB` |
| Habilidades do Mascote (quando ativo) | `Q` (Orb) / `E` (Super) / `R` (Onda) / `F` (Modo/Manto) / `G` (Montaria) | `LT` / `RT` / `L3` / `R3` |
| Pausar / Voltar | `Esc` | `Start` |

### Celular e Tablet (Touchscreen Web e APK Android)
- **Esquerda:** **D-Pad de 8 direções estilo console** (arrasto contínuo, zona morta central e diagonais; `Cima` mira espada/interage/nada sem disparar pulo automático em terra).
- **Direita:** **Espada**, **Escudo**, **Pulo**, **Dash** e **Pausa** (mais `HAB`, `MOD` e `MNT` exibidos **apenas** quando um mascote está ativo).
- **Botão Voltar Android:** pausa/retoma durante partidas, volta em submenus e pede confirmação no Menu Principal.
- **Botão Contextual:** aparece na base central somente próximo a portais ou exploradores.

---

## Como Executar Localmente

1. Instale a **Godot Engine 4.8**.
2. Clone o repositório e selecione a branch `develop`:
   ```bash
   git clone https://github.com/RIKELMEESXZ/godot-2d-platformer.git
   cd godot-2d-platformer
   git checkout develop
   ```
3. Abra `project.godot` na Godot 4.8 e pressione `F5` (ou execute a suíte automatizada `tests/test_stage25_complete.gd`).

---

## Documentação e Histórico

- [Contexto Permanente](docs/CONTEXTO_PERMANENTE.md)
- [Roadmap](docs/ROADMAP.md)
- [Balanceamento](docs/BALANCEAMENTO.md)
- [Arquitetura](docs/ARQUITETURA.md)
- [Análise de Ranking Global](docs/RANKING_GLOBAL_ANALISE.md)
- Histórico de versões arquivadas (`v1.18.0`–`v1.23.0`): preservado em `backup/pre-restore-v1.23.0` e `docs/historico_v1.23.0/`.

---

## Créditos e Atribuições

- **Desenvolvedores:** `RK7 TTS & MR. MAGOO`
- **Mascote Android (CC BY 3.0):** O robô Android é reproduzido ou modificado a partir de trabalho criado e compartilhado pelo Google e utilizado de acordo com os termos descritos na licença [Creative Commons Attribution 3.0](https://creativecommons.org/licenses/by/3.0/). Projeto independente, sem afiliação oficial com o Google.
