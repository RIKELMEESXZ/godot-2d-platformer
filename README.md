<div align="center">

# Android Cavern

**Jogo de plataforma 2D subterrâneo com personagens 3D→2D e cenários modernos, desenvolvido na Godot Engine 4.8.**

[![Jogar no Navegador](https://img.shields.io/badge/▶_JOGAR_NO_NAVEGADOR-GitHub_Pages-3DDC84?style=for-the-badge)](https://rikelmeesxz.github.io/godot-2d-platformer/)

![Godot 4.8](https://img.shields.io/badge/Godot%20Engine-4.8-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/Language-GDScript-355570)
![Art Style](https://img.shields.io/badge/Art%20Style-2D%20Moderno%20%7C%203D%E2%86%922D-153460)
![Platform](https://img.shields.io/badge/Platform-Desktop%20%7C%20Web%20%7C%20Mobile%20Touch-2ea44f)

<br>

![Android Cavern — Gameplay na Caverna Azul](docs/images/android_cavern_banner.png)

</div>

---

## Jogar Agora

Acesse a versão Web diretamente pelo navegador (sem instalação), com suporte a **teclado no computador** e **controles virtuais touchscreen em celulares e tablets**:

- **Link oficial:** https://rikelmeesxz.github.io/godot-2d-platformer/

---

## Novidades — Etapa 23 (`v1.23.0` — Restauração da Jogabilidade Clássica, Android 2D, Limpeza de Fases e Portais Mobile)

- **Restauração do Personagem Android Clássico em 2D (`Scenes/character_body_2d.tscn` + `Scenes/MainMenu.tscn`):**
  - Protagonista restaurado para o sprite original em pixel art 2D (`pastas/player/android/android_player.png` e `android_slash.png`, atribuição **CC BY 3.0** preservada nos Créditos), mantendo toda a física responsiva, espada, escudo, dash, crescimento por moedas, montaria em Kyra e inimigos/chefes atuais.
- **Cenários Mais Limpos & Jogabilidade Clássica (`ExplorationSpawner` + `PowerupSpawner`):**
  - **Removidos todos os 8 baús**, **todos os 28 blocos/pickups/portões de poderes e ampliação** e **16 plataformas flutuantes artificiais** das 12 fases — deixando os percursos principais livres, naturais e sem colisões invisíveis.
  - **Evolução natural por moedas preservada** (`25M → Ampliada`, `50M → Espiritual` solo; `15M → Kyra` quando ativada; `100 moedas = +1 vida`), assim como **24 Cristais**, **4 mundos completos (12 fases + 4 arenas)**, **Fase Especial de Natal** (pulo 2×/4×), **Ancião/Exploradores atrás do protagonista** e **Kyra opcional (`MASCOTE KYRA: DESATIVADA` por padrão)**.
- **Portais de Retorno no Início e no Final de Todos os Desafios (`Scripts/exploration/special_challenge.gd`):**
  - Todos os 4 desafios agora possuem **Portal Inicial de Retorno (`SAIR / VOLTAR`)** próximo ao spawn para desistir imediatamente sem perder progresso da campanha e **Portal Final de Retorno (`CONCLUÍDO! SAIR`)** no encerramento com recompensa única sem duplicação.
- **Portais 100% Funcionais no Celular (`Scripts/touch_controls.gd`, `secret_portal.gd`, `challenge_portal.gd`):**
  - Interação unificada no Teclado (`W`/`↑`), Gamepad (`Y`/`D-Pad ↑`) e Touchscreen (seta para cima do D-Pad **E** botão contextual discreto que aparece **somente** próximo ao portal/Ancião, sem poluir a HUD).
- **Ranking Oficial Preservado (`Rikelme Moreira [DEMO]`):** `Fase 1: 00:43`, `Fase 2: 00:31`, `Fase 3: 01:08`, `Total: 02:22.000`, data `30/12/2026`.

| Menu Principal — Android 2D Restaurado (`v1.23.0`) | Fase 1 Limpa — Zero Baús/Blocos, Ancião Atrás & Android 2D |
| :---: | :---: |
| ![Menu Android 2D v1.23.0](docs/images/after_s23_menu_2d.png) | ![Fase 1 Limpa v1.23.0](docs/images/after_s23_stage1_clean.png) |

| Desafio 1 — Portal de Retorno INICIAL (`SAIR / VOLTAR`) | Desafio 1 — Portal de Retorno FINAL (`CONCLUÍDO! SAIR`) |
| :---: | :---: |
| ![Portal Inicial Desafio](docs/images/after_s23_challenge_start_portal.png) | ![Portal Final Desafio](docs/images/after_s23_challenge_end_portal.png) |

| Controles Mobile — Botão Contextual de Portal (`DESAFIO`) | Mundo 2 — Superfície Lunar Limpa com Android 2D |
| :---: | :---: |
| ![Botão Contextual Mobile](docs/images/after_s23_mobile_portal_ctx.png) | ![Mundo 2 Limpo v1.23.0](docs/images/after_s23_world2.png) |

| Mundo 3 — Núcleo da Terra Limpo com Android 2D | Mundo 4 — Reino Aquático Limpo com Android 2D |
| :---: | :---: |
| ![Mundo 3 Limpo v1.23.0](docs/images/after_s23_world3.png) | ![Mundo 4 Limpo v1.23.0](docs/images/after_s23_world4.png) |

---

## Novidades — Etapa 22 (`v1.22.0` — Megaatualização de Qualidade 2.5D, Combate, Gamepad e 7 Correções Prioritárias)

- **Qualidade Visual 2.5D & Atmosfera por Bioma (`Scripts/visual/biome_atmosphere_25d.gd`):**
  - Sombras de contato elípticas 2.5D sob o protagonista, Kyra, inimigos, chefes e baús; raios de luz volumétricos sutis nas cavernas, gruta carmesim, profundezas, lua, núcleo vulcânico, cáusticas aquáticas e Natal; e vinheta atmosférica otimizada com preset `AUTO / ALTO / LEVE`.
- **7 Correções Prioritárias Aplicadas:**
  - **Fim do quadrado com X na entrada das fases:** `BreakableWall1/2/3` movidas para o interior das fases e `breakable_wall.png` redesenhada como parede de pedra rachada 2.5D natural.
  - **NPCs Exploradores atrás do protagonista:** **Ancião Lúmen**, **Astrônoma Lyra**, **Ferreiro Ignis** e **Oráculo Maris** reposicionados à esquerda do spawn, virados para a direita, sem bloqueio nem diálogo automático.
  - **Baús e Portais em Plataformas Rochosas 2.5D Naturais:** removidas todas as caixas/molduras artificiais da entrada; portais secretos e de desafio elevados em escalonamentos naturais de 2 saltos (`dy = 32 px`), 100% alcançáveis solo sem Kyra e com ativação intencional (`[W]`).
  - **Mascote Kyra Opcional no Menu Principal (`MASCOTE KYRA: DESATIVADO / ATIVADO`):** inicia **DESATIVADA** por padrão, persistindo entre sessões; quando desativada, oculta `KyraPet`, `KyraHUD` e botões touch de Kyra, reposicionando `PowerupHUD` e ativando a evolução física solo do protagonista.
  - **Disparos da Kyra mais responsivos:** recarga da **Bomba Bijuu** reduzida de `2,2s` → **`1,2s`** e **Super Bijuu** de `5,5s` → **`3,5s`** (preservando o intervalo global obrigatório **≥ 3,0s** nos inimigos e chefes).
  - **Ranking Oficial Atualizado (`Rikelme Moreira [DEMO]`):** `Fase 1: 00:43`, `Fase 2: 00:31`, `Fase 3: 01:08`, `Total: 02:22.000` (soma automática), data `30/12/2026`, com rótulo transparente `[DEMO]` e migração sem duplicação.
- **Game Feel, Combate, Áudio Ambiente, Gamepad & Polimento UI:**
  - Câmera suavizada com look-ahead horizontal durante corrida, zoom `0,94×` em montaria e opção `TREMOR DE TELA`; squash & stretch no salto/aterrissagem, poeira de impacto, arco luminoso de corte da espada e hitstop sutil em golpes fortes.
  - **Áudio ambiente exclusivo dos 4 biomas** (caverna, espaço lunar, lava e oceano profundo) + efeitos sonoros de passos e aterrissagem.
  - **Suporte nativo a Gamepad (Xbox/Bluetooth):** analógico/D-Pad, `A` pulo, `X` espada, `B`/`LB` escudo, `RB` dash, `Y` interagir e `Start` pausa, além de `OPACIDADE TOUCH` (`100/80/60 PCT`) e `OptionsMenu` compacto em 2 colunas.

| Antes (`v1.21.0`) — Entrada Poluída com X & Sobreposições | Depois (`v1.22.0`) — 2.5D Limpo, Ancião Atrás & 2 Saltos |
| :---: | :---: |
| ![Antes v1.21.0](docs/images/before_s22_stage1_entrance.png) | ![Depois v1.22.0](docs/images/after_s22_stage1_entrance.png) |

| Menu Principal — Kyra Opcional (`DESATIVADO`) & Gamepad | Ranking Oficial — `Rikelme Moreira [DEMO]` (`02:22.000`) |
| :---: | :---: |
| ![Menu v1.22.0](docs/images/after_s22_menu.png) | ![Ranking v1.22.0](docs/images/after_s22_ranking.png) |

| Mundo 2 — Superfície Lunar 2.5D (`Lyra` atrás do spawn) | Mundo 3 — Núcleo da Terra 2.5D (`Ignis` atrás do spawn) |
| :---: | :---: |
| ![Mundo 2 2.5D](docs/images/after_s22_world2.png) | ![Mundo 3 2.5D](docs/images/after_s22_world3.png) |

| Mundo 4 — Reino Aquático 2.5D (Cáusticas & `Maris`) | Arena do Chefe — `BossHUD` + `KyraHUD` Sem Sobreposição |
| :---: | :---: |
| ![Mundo 4 2.5D](docs/images/after_s22_world4.png) | ![Arena Chefe v1.22.0](docs/images/after_s22_boss1.png) |

---

## Novidades — Etapa 21 (`v1.21.0` — Evolução Avançada, Árvore de Habilidades, XP/Níveis, Inventário, Loja, Dificuldades e Ranking v2)

- **Ranking Global v2 & Validação Definitiva (`Scripts/ranking_client.gd`, `ranking.gd`, `supabase/migrations/002_global_ranking_v2.sql`):**
  - Confirmado o benchmark de **Rikelme Moreira `[DEMO 10X]`** (`00:28.230`, `F1: 00:01`, `F2: 00:00.9`, `F3: 00:26`, ZERO `00:00`), agora separado dos **recordes humanos competitivos** com filtros por categoria (`TODOS`, `COMPETITIVO`, `MUNDOS`, `CHEFES`, `SEED`), filtro por dificuldade, fila offline persistente e status claro do servidor Supabase.
- **Evolução Prioritária da Kyra vs Modo Solo (`CharacterBody2D` + `ProgressionManager`):**
  - **Com Kyra ativa:** o crescimento físico por moedas ocorre exclusivamente na **Kyra** (`15` moedas → Montaria de 9 caudas), mantendo o protagonista em tamanho físico normal (`1,0×`) com melhorias espirituais.
  - **Sem Kyra (Modo Solo):** o protagonista cresce fisicamente ancorado nos pés (**Normal `1,0×` → Ampliada `1,18×` → Espiritual Avançada `1,24×`**).
- **Árvore de Habilidades Persistente (`16` habilidades em 4 categorias):**
  - **Mobilidade:** *Passo Veloz*, *Salto Duplo*, *Agilidade em Paredes (Wall-Slide + Wall-Jump)* e *Fluxo Abissal & Dash*.
  - **Espada:** *Combo Triplo (3 golpes)*, *Golpe Aéreo & Pogo*, *Golpe Carregado* e *Onda de Energia*.
  - **Escudo:** *Núcleo do Escudo*, *Defesa Perfeita (sem custo + XP)*, *Reflexo Espiritual* e *Égide Temporária*.
  - **Kyra:** *Reserva Espiritual (120)*, *Bijuu Aprimorada*, *Onda e Contra-ataque* e *Mestria da Montaria e Manto*.
- **Experiência & Níveis (`Nv. 1..50` para Herói e Kyra):** progressão com curva crescente, concessão de `SP` e `Gemas de Expedição` e proteção anti-farming por fonte única.
- **Equipamentos, Inventário (`12` itens / `6` slots / `4` raridades) e Recompensas Exclusivas por Mundo:** *Espada Cristalina*, *Égide de Quartzo* (Cavernas), *Amuleto Gravitacional*, *Núcleo Cósmico* (Lua), *Lâmina Magmática*, *Armadura de Obsidiana* (Núcleo), *Brânquia Abissal*, *Fita das Marés da Kyra* (Aquático) e *Núcleo do Santuário*.
- **Loja Interna (`Gemas de Expedição`) & Modos de Dificuldade (`Explorador`, `Normal`, `Veterano`):** compras exclusivamente com recursos conquistados no jogo (zero dinheiro real, zero conflito com `100 moedas = +1 vida`), nova tela **`PROGRESSO`** (`Scenes/progression_hub.tscn`) e seletor de dificuldade em `Opções` e `Progresso`.
- **Documentação Técnica Completa:** [CONTEXTO_PERMANENTE.md](docs/CONTEXTO_PERMANENTE.md), [ROADMAP.md](docs/ROADMAP.md), [BALANCEAMENTO.md](docs/BALANCEAMENTO.md) e [ARQUITETURA.md](docs/ARQUITETURA.md).

| Ranking v2 — Filtros, Fila Offline & Rikelme `00:28.230` | Árvore de Habilidades (`16` Habilidades em 4 Categorias) |
| :---: | :---: |
| ![Ranking v2 v1.21.0](docs/images/stage21_ranking_v2.png) | ![Árvore de Habilidades](docs/images/stage21_progression_skills.png) |

| Inventário (`6` Slots & Recompensas dos 4 Mundos) | Loja de Recompensas (`Gemas de Expedição`) |
| :---: | :---: |
| ![Inventário v1.21.0](docs/images/stage21_progression_inventory.png) | ![Loja de Recompensas](docs/images/stage21_progression_shop.png) |

| Evolução Física no Modo Solo (Sem Kyra) |
| :---: |
| ![Evolução Física Modo Solo](docs/images/stage21_solo_vs_kyra_evo.png) |

---

## Novidades — Etapa 20 (`v1.20.0` — Correção do Ranking, Evolução do Personagem por Moedas e 6 Power-Ups)

- **Correção Prioritária do Tempo Zerado no Ranking (`Scripts/progress_manager.gd`, `ranking_client.gd`, `ranking.gd`, `hud.gd`):**
  - Corrigido o truncamento que exibia `864 ms` da Fase 2 de **Rikelme Moreira** como `00:00` — agora exibe **`00:00.9`** na Fase 2 e **`00:28.230`** com precisão completa de milissegundos no TOTAL (e `--:--` para tempos ausentes).
  - Corrigida a vinculação de `_active_stage_timer_id` ao avançar ou continuar entre fases, além de rejeição estrita contra tempos zerados (`0 ms`), negativos, nulos, duplicados ou campanhas incompletas (com autorrecuperação do benchmark legítimo de Rikelme).
- **Evolução Física do Protagonista por Moedas (`Scripts/powerups/` + `CharacterBody2D`):**
  - **Forma Normal (`0..24` moedas):** preserva integralmente o marco de **15 moedas** exclusivo para a evolução da **Kyra**.
  - **Forma Ampliada (`25` moedas):** crescimento proporcional `1,18×` ancorado estritamente nos pés (sem afetar colisão), aura esmeralda-ciano, quebra **Blocos Destrutíveis** e **Portões de Evolução**, e absorve 1 impacto sem perder vida.
  - **Forma Espiritual (`50` moedas):** crescimento `1,24×`, halo dourado com partículas orbitantes, `+1` dano corpo a corpo contra inimigos comuns (preservando os `9 HP` dos chefes), `+40%` regeneração de energia natural para a **Kyra**, compatibilidade total com a **Montaria** e absorção em cascata (`ESPIRITUAL → AMPLIADA → NORMAL`).
  - **Marco `75` moedas:** concede `+35` energia para Kyra e **Cristal de Proteção** temporário. **100 moedas** mantém `+1` vida extra.
- **6 Power-Ups Coletáveis Originais (`pastas/powerups/` + 4 SFX originais, máx. 2 buffs simultâneos):**
  - **Núcleo de Energia** (`+40` energia Kyra + reset Dash), **Cristal de Proteção** (`12s`, absorve 1 impacto + escudo 100%), **Essência de Velocidade** (`10s`, `+24%` velocidade), **Orbe de Salto** (`10s`, `+20%` impulso preservando o pulo 2×/4× do Natal), **Fragmento de Força** (`10s`, `+1` dano corpo a corpo) e **Essência da Kyra** (`12s`, `+30` energia e recarga `0,55×` nas habilidades da Kyra).
- **Combos, Blocos Destrutíveis, Portões de Evolução, HUD e Missões (`12` missões no Diário):**
  - **Sequência de Coleta (`5x` moedas consecutivas)** bonificando `+8` energia para Kyra, **Blocos Destrutíveis** liberando power-ups, **Portões de Evolução** nos 4 mundos, nova barra `PowerupHUD` sem sobreposição e 2 novas missões integradas (*Despertar do Núcleo* e *Mestre dos Power-Ups*).

| Ranking Corrigido — Rikelme Moreira (`00:00.9` / `00:28.230`) | Forma Espiritual, Power-Ups Ativos & Kyra Montaria |
| :---: | :---: |
| ![Ranking Corrigido v1.20.0](docs/images/stage20_ranking_fixed.png) | ![Forma Espiritual e Power-Ups](docs/images/stage20_spiritual_powerups.png) |

| Forma Ampliada, Combo 5x & PowerupHUD Integrada |
| :---: |
| ![PowerupHUD e Combo 5x](docs/images/stage20_mobile_powerup_hud.png) |

---

## Novidades — Etapa 19 (`v1.19.0` — Grande Expansão: Exploração, Segredos, Missões, Relíquias, Baús, Encontros e Desafios Especiais)

- **Áreas Secretas e Barreiras Espirituais (`Scripts/exploration/`):** **8 áreas secretas** distribuídas pelos **4 mundos** (2 por mundo) em passagens opcionais com pistas visuais rúnicas, incluindo **Barreiras Espirituais** quebráveis exclusivamente pelas habilidades da **Kyra** (*Bomba Bijuu*, *Super Bomba* e *Onda de Choque*) e **sentido espiritual `(!)`** da Kyra ao se aproximar de segredos ou selos intactos.
- **Sistema de Missões (`10` missões integradas):** acompanha em tempo real exploração, segredos, moedas, combate, habilidades e montaria da Kyra, relíquias, baús, encontros e desafios, com **resgate explícito de recompensas** no Diário de Exploração e persistência completa.
- **Relíquias dos 4 Mundos (`8` itens colecionáveis exclusivos):** *Prisma Ancestral*, *Selo das Profundezas*, *Fragmento Lunar*, *Astrolábio Estelar*, *Coração de Brasa*, *Runa da Forja*, *Pérola Abissal* e *Coroa das Marés* (`pastas/exploration/relics_sheet.png`) — separadas de Moedas e dos **24 Cristais Energéticos**, com ressonância espiritual com Kyra.
- **Baús de Tesouro em 4 Categorias (`8` baús persistentes sem farming duplicado):** **Comum**, **Raro**, **Espiritual** (bônus de energia natural com a proximidade da Kyra) e **Lendário** (`+1` vida extra respeitando o limite de 5 vidas), com sprites fechado/aberto (`pastas/exploration/chests_sheet.png`) e VFX/SFX exclusivos.
- **Encontros Especiais & Caixa de Diálogo Retrô (`ExplorerNPC` + `DialogBox`):** **4 personagens exploradores originais** — **Ancião Lúmen** (Cavernas), **Astrônoma Lyra** (Lua), **Ferreiro Ignis** (Núcleo) e **Oráculo Maris** (Reino Aquático) — oferecendo lore, pistas de segredos, missões e acesso a desafios com suporte a teclado e toque.
- **4 Desafios Especiais Jogáveis (`Scenes/special_challenge.tscn` + `ChallengePortal`):** *Precisão Subterrânea* (6 orbes em plataformas), *Combate Orbital* (4 inimigos em baixa gravidade), *Corrida Magmática* (contra o tempo) e *Mergulho Espiritual* (nado subaquático + barreira da Kyra + 5 pérolas), com cronômetro, HUD própria e recompensas únicas.
- **Diário e Mapa de Exploração (`Scenes/exploration_journal.tscn`):** acessível diretamente pelo Menu Principal (`EXPLORAÇÃO`) e por `MUNDOS`, organizado em 3 abas (**Missões**, **Relíquias** e **Mapa e Desafios** com conclusão percentual por mundo) e persistência independente (`exploration_v1.json` / `localStorage`) retrocompatível com saves anteriores.

| Encontro com Ancião Lúmen & Caixa de Diálogo | Kyra Sentido Secreto `(!)`, Barreira & Baú Espiritual |
| :---: | :---: |
| ![Encontro com Ancião Lúmen](docs/images/stage19_npc_dialog.png) | ![Barreira Espiritual e Baú da Kyra](docs/images/stage19_secret_barrier_chest.png) |

| Diário de Exploração — Missões & Resgate | Coleção de Relíquias dos 4 Mundos |
| :---: | :---: |
| ![Diário de Missões](docs/images/stage19_journal_quests.png) | ![Coleção de Relíquias](docs/images/stage19_journal_relics.png) |

| Mapa de Exploração & Portais de Desafio | Desafio Especial Jogável (Precisão Subterrânea) |
| :---: | :---: |
| ![Mapa de Exploração](docs/images/stage19_journal_map.png) | ![Desafio Especial Precisão](docs/images/stage19_special_challenge.png) |

---

## Novidades — Etapa 18 (`v1.18.0` — Kyra: Raposa do Núcleo Espiritual, Evolução, Montaria e Manto de Chakra)

- **Nova Companheira Espiritual Original — Kyra (`Scripts/kyra/` + `Scenes/kyra_pet.tscn`):** raposa espiritual de **nove caudas animadas** com sprites 3D→2D originais em 4 formas distintas (`pastas/kyra/`: Mascote Companheira, Modo Baryon, Forma Evoluída/Montaria e Manto de Chakra) + 10 efeitos sonoros originais (`pastas/audio/sfx_kyra_*.wav`).
- **Forma 1 — Mascote Companheira (`PetController`):** acompanha o protagonista naturalmente nas fases dos **4 mundos**, segue saltos/plataformas, evita travar em obstáculos e realiza teletransporte discreto de recuperação quando fica muito distante.
- **Sistema de Energia Natural (`NaturalEnergy` + `Scenes/spirit_energy_node.tscn`):** fontes energéticas adaptadas ao bioma de cada mundo (cristal nas Cavernas, cósmica na Lua, térmica no Núcleo e hidro-energia no Reino Aquático) com barra dedicada na HUD de Kyra (`0..100`, sem acumulação infinita) e persistência integrada ao salvamento.
- **Habilidades de Combate (`PetAbilities` + `Scenes/bijuu_orb.tscn`):**
  - **Bomba Bijuu (`Q` / botão `BIJ`):** projétil espiritual explosivo (custo `20` energia, recarga `2,2s`).
  - **Bomba Bijuu Sobrecarregada (`E`):** versão massiva em área (`AoE`) capaz de atingir vários inimigos próximos (custo `45` energia, recarga `5,5s`, respeitando limite de dano em chefes).
  - **Ondas de Choque Espirituais (`R`):** anel energético que repele inimigos comuns, limpa projéteis próximos e respeita resistência de chefes (custo `15` energia, recarga `3,5s`).
  - **Contra-ataque Defensivo com Bomba Bijuu:** ativado exclusivamente quando o escudo frontal (`V`/`K`/touch) intercepta um golpe válido, devolvendo uma Bomba Bijuu de contra-ataque (custo `10` energia, recarga `5,0s`).
- **Modo Baryon Exclusivo da Forma Mascote (`F` / botão `MOD` antes da evolução):** transformação temporária carmesim-dourada (`7,0s`, custo `50`, recarga `14,0s`) que amplia velocidade e poder das habilidades — **automaticamente bloqueado após a evolução** e nunca ativo simultaneamente ao Manto de Chakra.
- **Evolução de Kyra por Moedas (`PetEvolution`):** ao acumular **15 moedas**, **quem cresce e evolui é Kyra** (mantendo o protagonista em seu tamanho normal e preservando `100 moedas = +1 vida extra`), liberando a Montaria e o Manto de Chakra.
- **Sistema de Montaria (`MountController` — tecla `G` / botão `MNT`):** permite subir nas costas de Kyra com velocidade própria (`1,28×`), alcance de salto ampliado, combate completo montado e **desmontagem automática segura** em mortes, checkpoints, transições e conclusões de fase.
- **Manto de Chakra Compartilhado (`ChakraMantle` — tecla `F` / botão `MOD` após a evolução):** envolve **Kyra e o protagonista montado simultaneamente** em aura dourado-ciano (`8,0s`, custo `35`, recarga `12,0s`), ampliando velocidade (`+22%`), poder espiritual e absorvendo 1 impacto sem descontar vida.
- **HUD Dedicada (`Scenes/kyra_hud.tscn`) e Controles Touchscreen (`12` botões sem sobreposição):** retrato de Kyra, barra de energia natural, progresso de evolução (`EVO X/15` → `MONTARIA`) e botões mobile `BIJ`, `MOD` e `MNT`.

| Kyra Forma Mascote & Energia Natural | Modo Baryon & Bomba Bijuu em Combate |
| :---: | :---: |
| ![Kyra Mascote Companheira](docs/images/stage18_kyra_companion.png) | ![Kyra Modo Baryon e Bomba Bijuu](docs/images/stage18_kyra_baryon.png) |

| Kyra Evoluída (Montaria + Manto de Chakra) | Controles Touchscreen Completos (12 Botões) |
| :---: | :---: |
| ![Kyra Montaria e Manto de Chakra](docs/images/stage18_kyra_mount_mantle.png) | ![Controles Mobile com Kyra](docs/images/stage18_kyra_touch.png) |

---

## Novidades — Etapa 17.1 (`v1.17.1` — 4 Mundos Completos, 12 Fases + 4 Arenas, Pulo 2×/4× no Natal, Painel de Comandos e Benchmark Inicial)

- **Todos os 4 Mundos 100% Jogáveis (12 Fases Normais + 4 Arenas de Chefes + Fase Especial de Natal + Fase Aleatória 4-Biomas):**
  - **Mundo 1 — Cavernas Subterrâneas:** Fases `1-1`, `1-2`, `1-3` + Arena do **Senhor do Santuário** (`9 HP`).
  - **Mundo 2 — Superfície Lunar (`0,56x` gravidade):** Fases `2-1`, `2-2`, `2-3` + Arena do **Guardião Orbital** (`9 HP`, selo `CONQUISTADOR LUNAR`).
  - **Mundo 3 — Núcleo da Terra *(NOVO)*:** Fases `3-1 Cavernas de Lava`, `3-2 Forja Vulcânica`, `3-3 Coração Magmático` com gêiseres de lava periódicos, pontes frágeis, 3 inimigos 3D originais (*Magma Crawler*, *Ember Wisp* e *Obsidian Golem*), trilha vulcânica exclusiva e Arena do chefe **Titã Magmático** (`9 HP`, 3 fases, selo `SENHOR DO MAGMA`).
  - **Mundo 4 — Reino Aquático *(NOVO)*:** Fases `4-1 Recife Submerso`, `4-2 Ruínas Afundadas`, `4-3 Fossa Abissal` com física subaquática de flutuabilidade e nado livre (`water_mode`, `0,24x` gravidade, mergulho com `S`/`↓`), 3 inimigos aquáticos 3D originais (*Abyssal Jelly*, *Coral Crab* e *Trench Stalker*), trilha oceânica exclusiva e Arena do chefe **Leviatã Abissal** (`9 HP`, 3 fases, selo `MESTRE DOS ABISMOS`).
- **Ajuste Exclusivo do Pulo na Fase Especial de Natal (`Scenes/stage_christmas.tscn`):** clique/toque rápido alcança **~2× a altura padrão** (`70,2 px` vs `33,9 px` na Fase 1, `2,07×`) e segurar o botão de pulo alcança **~4× a altura padrão** (`139,6 px`, `4,11×`), facilitando alcançar todos os presentes elevados no teclado e no touchscreen sem alterar a física das demais fases.
- **Painel Visual de Comandos no Menu Inicial (`Scenes/MainMenu.tscn`):** barra inferior integrada ao estilo retrô exibindo os mapeamentos reais do projeto para **Teclado** (`A/D/Setas`, `W/S`, `Espaço/Z`, `X`, `V/K`, `Shift/C`) e **Celular** (D-Pad 4 direções, Espada, Escudo, Pulo e Dash), sem sobrepor os botões do menu.
- **Primeiro Colocado Inicial no Ranking (`Rikelme Moreira [DEMO 10X]`):** registro inicial de demonstração persistente e idempotente (nunca duplica nem apaga corridas reais), calculado pela média aritmética real de **10 execuções automatizadas completas** da campanha (`tests/run_10_campaign_benchmark.gd` → `00:28.230`: `F1=1014ms`, `F2=864ms`, `F3=26352ms`), claramente identificado como benchmark de demonstração.
- **Portais Secretos Conectando os 4 Mundos & Geração Procedural 4-Biomas:** portais animados ligando Caverna ↔ Lua ↔ Núcleo ↔ Reino Aquático preservando moedas e cristais, e `ProceduralStage` gerando fases determinísticas com dificuldade progressiva em **Caverna, Lunar, Núcleo e Aquático**.

| Menu Principal com Painel de Comandos (`v1.17.1`) | Seleção dos 4 Mundos Jogáveis (12 Fases + 4 Arenas) |
| :---: | :---: |
| ![Menu Principal com Comandos](docs/images/stage17_1_main_menu_commands.png) | ![Seleção dos 4 Mundos](docs/images/stage17_1_world_select_4worlds.png) |

| Mundo 3 — Núcleo da Terra (`3-1 Cavernas de Lava`) | Arena Vulcânica — Chefe Titã Magmático |
| :---: | :---: |
| ![Mundo 3 Núcleo da Terra](docs/images/stage17_1_world3_core.png) | ![Chefe Titã Magmático](docs/images/stage17_1_world3_boss.png) |

| Mundo 4 — Reino Aquático (`4-1 Recife Submerso`) | Arena Submersa — Chefe Leviatã Abissal |
| :---: | :---: |
| ![Mundo 4 Reino Aquático](docs/images/stage17_1_world4_aquatic.png) | ![Chefe Leviatã Abissal](docs/images/stage17_1_world4_boss.png) |

| Ranking com Recorde Inicial de Demonstração (`10x`) | Pulo Especial 2×/4× na Fase de Natal |
| :---: | :---: |
| ![Ranking Demo Rikelme Moreira](docs/images/stage17_1_ranking_demo.png) | ![Pulo Especial Fase de Natal](docs/images/stage17_1_christmas_jump.png) |

---

## Novidades — Etapa 17 (`v1.17.0` — Expansão Multimundos, Superfície Lunar, Moedas, Crescimento, Escudo, Stomp, D-Pad e Procedural)

- **Sistema Multimundos e Seleção de Mundos (`Scenes/world_select.tscn` + `Scripts/world_registry.gd`):** novo botão **`MUNDOS`** no Menu Principal reunindo os mundos da aventura:
  - **Mundo 1 — Cavernas Subterrâneas *(Completo: 3 fases + Arena do Senhor do Santuário)*:** preservado e enriquecido com moedas douradas, crescimento, escudo, pulo sobre inimigos e Portal Secreto.
  - **Mundo 2 — Superfície Lunar *(Completo e 100% jogável: 3 fases + Arena Lunar)*:** baixa gravidade (`0,56x`), 3 fases exclusivas (**2-1 Crateras da Lua**, **2-2 Plataformas Orbitais** e **2-3 Cidadela Estelar**), 3 novos inimigos 3D originais (**Drone Lunar**, **Saltador Alienígena** e **Sentinela Cósmica**), 2 trilhas chiptune lunares exclusivas (`bgm_world2_lunar.wav` e `bgm_world2_boss.wav`) e o chefe exclusivo **Guardião Orbital (`9 HP`, 3 fases, intervalo global `>= 3,0s`)**, concedendo o selo **CONQUISTADOR LUNAR**.
  - **Mundo 3 — Núcleo da Terra** e **Mundo 4 — Abismo Aquático:** planejados na arquitetura (`WorldRegistry`) e marcados de forma transparente como **`EM BREVE`** para as próximas subetapas (`17B` e `17C`), sem fases vazias ou incompletas.
- **Economia de Moedas (`100 moedas = +1 vida extra`):** moedas douradas animadas (`Scenes/coin.tscn`), separadas dos **24 Cristais Energéticos**, com contador próprio na HUD, preservação de moedas excedentes ao ganhar vida extra e bloqueio de vidas extras em modo Treino/Revanche.
- **Forma Ampliada (`NORMAL` → `AMPLIADO`):** ao acumular moedas na fase (`15` moedas) ou atingir o marco de 100 moedas já com 5 vidas, o protagonista cresce (`1,25×`) com verificação de segurança contra tetos baixos (`test_move`) e absorve **1 impacto** de inimigo/projétil (encolhendo com `1,0s` de invulnerabilidade sem perder vida).
- **Sistema de Espada & Escudo + Pulo sobre Inimigos (*Stomp*):**
  - **Escudo Frontal (`V` / `K` no teclado ou botão virtual no touchscreen):** bloqueia ataques e projéteis vindos da frente com barra de energia finita (`1,6s`), recarga gradual e *guard-break* (`1,2s`), sem invulnerabilidade permanente.
  - **Stomp (Pulo sobre Inimigos):** cair sobre inimigos pisáveis (*Patrulheiro Clássico*, *Patrulheiro Terrestre*, *Voador*, *Drone Lunar*, *Saltador Alienígena*) aplica `1` de dano com quique (`-215 px/s`) sem ferir o jogador; inimigos blindados (*Sentinela Escudada*, *Atirador*, *Sentinela Cósmica*) e chefes bloqueiam o *stomp*.
- **Controles Clássicos Reformulados (`Scenes/touch_controls.tscn`):** **D-Pad completo em 4 direções** (`↑`, `↓`, `←`, `→`) à esquerda e **Espada**, **Escudo**, **Pulo**, **Dash** e **Pausa** à direita, com multitoque real e zero sobreposição.
- **Portais Secretos Animados (`Scenes/secret_portal.tscn`):** vórtice animado na Fase 1 conectando diretamente à Superfície Lunar (e portal de retorno em `2-1`), preservando moedas e cristais sem alterar o ranking oficial da campanha.
- **Protótipo de Fase Aleatória com Seed (`Scenes/procedural_stage.tscn`):** gerador determinístico por seed numérica com módulos garantidamente completáveis nos biomas **Caverna** e **Lunar**, permitindo jogar a mesma seed ou sortear novas.
- **Diagnóstico Técnico do Ranking Global ([docs/RANKING_GLOBAL_ANALISE.md](docs/RANKING_GLOBAL_ANALISE.md)):** análise completa explicando por que o GitHub Pages (estático) mantém o ranking local hoje e comparando Supabase (já estruturado em `supabase/`), Cloudflare Workers + D1, Firebase e API própria.

| Menu Principal (`v1.17.0` + `MUNDOS`) | Seleção de Mundos (Mundo 1 & 2 Jogáveis) |
| :---: | :---: |
| ![Menu Principal v1.17.0](docs/images/stage17_main_menu.png) | ![Seleção de Mundos](docs/images/stage17_world_select.png) |

| Mundo 2 — Superfície Lunar (Baixa Gravidade) | Arena Lunar — Chefe Guardião Orbital |
| :---: | :---: |
| ![Mundo 2 Superfície Lunar](docs/images/stage17_world2_lunar.png) | ![Chefe Guardião Orbital](docs/images/stage17_world2_boss.png) |

| Controles D-Pad 4-Direções + Escudo + Moedas | Protótipo de Fase Aleatória com Seed |
| :---: | :---: |
| ![Controles D-Pad e Escudo](docs/images/stage17_controls_dpad_shield.png) | ![Fase Procedural com Seed](docs/images/stage17_procedural.png) |

---

## Novidades — Etapa 16 (`v1.16.0` — Créditos, Versão Oficial e Polimento Mobile)

- **Tela de Créditos Reformulada ([Scenes/titlescream.tscn](Scenes/titlescream.tscn)):** identidade retrô preservada exibindo **Desenvolvedor: `RK7 TTS`**, campos de nomes de equipe/colaboradores organizados em branco para preenchimento futuro, atribuição CC BY 3.0 do mascote Android e a **versão oficial `v1.16.0`** alimentada diretamente pela constante única `GameProgress.GAME_VERSION` (`project.godot` + `Scripts/progress_manager.gd`).
- **Correção de Sobreposição Mobile no Shell Web (`web/index_shell.html`):** posicionamento geométrico responsivo do botão `TELA CHEIA`, que se posiciona automaticamente na faixa inferior em telas com margem vertical (`1280×720`, `1920×1080`, `720×1280`, `1024×768`) e muda para ícone compacto na faixa lateral direita fora do canvas em telas largas `>= 2:1` (como `844×390` e `1680×720`), eliminando a sobreposição sobre o botão `VOLTAR`.
- **Isolamento Completo da Revanche do Senhor do Santuário:** iniciar, perder todas as vidas ou vencer a Revanche nunca desbloqueia a Fase 2 ou Fase 3, nunca apaga o save oficial e nunca altera o ranking da campanha — preservando o recorde próprio da Revanche e conquistas legítimas.

| Tela de Créditos (`v1.16.0` — `RK7 TTS`) | Desafios com Isolamento da Revanche |
| :---: | :---: |
| ![Tela de Créditos v1.16.0](docs/images/tela_creditos.png) | ![Desafios e Conquistas](docs/images/desafios_conquistas.png) |

---

## Novidades — Etapa 15 (Evolução de Gameplay, Áudio Dinâmico e Desafios)

- **Dash Energético & Sobrecarga de Cristais:** novo impulso horizontal (`Shift` / `C` no teclado ou botão virtual `⚡` no touchscreen) com rastro luminoso, invulnerabilidade tática e barra de recarga integrada à HUD. Os **24 Cristais Energéticos** agora aceleram a recarga do Dash (de `0,85 s` até `0,55 s`) e, a partir de 4 cristais, desbloqueiam o **Golpe Sobrecarregado** logo após o Dash (dano ampliado contra inimigos comuns, preservando exatamente o balanceamento de `9 HP` do chefe final).
- **Trilha Sonora Dinâmica por Bioma & `AudioManager`:** 5 composições chiptune originais em loop para Menu Principal, Caverna Azul, Gruta Carmesim, Profundezas Subterrâneas e Batalha do Senhor do Santuário (com escalonamento dinâmico de intensidade nas fases do chefe), além de mixer independente de **Música** e **Efeitos** em `Opções`.
- **Novo Inimigo 3D (*Sentinela Escudada*) e Elementos Interativos:** patrulheiro blindado (`3 HP`) que bloqueia golpes frontais com escudo energético (exigindo saltar por cima ou usar o Dash para acertar o núcleo nas costas), **Plataformas Frágeis** que tremem, desabam e regeneram, e **Paredes Rachadas Secretas** quebráveis pela espada nas 3 fases.
- **Seleção de Fases, Revanche do Chefe & 8 Conquistas Persistentes (`Scenes/stage_select.tscn`):** tela `DESAFIOS` no Menu Principal permitindo rejogar fases desbloqueadas, enfrentar o Senhor do Santuário em modo **Revanche** com recorde próprio (isolado da campanha e do ranking principal) e desbloquear **8 medalhas persistentes** com notificações *toast* in-game.
- **Otimização Mobile/Web & Modo de Qualidade Visual:** detecção mobile cross-browser unificada, preset **Qualidade Visual** (`AUTO` / `ALTO` / `LEVE`) nas Opções, HUD com contagem O(1) sem alocação por frame, pools seguros de SFX/partículas para WebAudio e feedback háptico opcional no mobile.

| Desafios, Revanche e 8 Conquistas | Sentinela Escudada 3D e Plataforma Frágil |
| :---: | :---: |
| ![Desafios e Conquistas](docs/images/desafios_conquistas.png) | ![Sentinela Escudada 3D na Fase 2](docs/images/sentinela_escudada_3d.png) |

---

## Sobre o Projeto

**Android Cavern** é um jogo de plataforma 2D retrô-moderno inspirado na atmosfera das fases subterrâneas clássicas de *Super Mario World*. Você controla uma versão modernizada (renderizada em 3D para sprites 2D) do robô verde do Android em uma expedição contínua por **três regiões subterrâneas conectadas**, pela **Arena do Senhor do Santuário** e por uma **Fase Especial de Natal** independente, enfrentando obstáculos de precisão, inimigos, combate corpo a corpo, sistema de cinco vidas com checkpoints e cronômetro de speedrun por fase.

O projeto combina cenários 2D modernos com personagens e inimigos pré-renderizados em 3D com iluminação PBR e contorno nítido em resolução interna preservada de `640 × 320` (filtro `Nearest` e `Pixel Snap`), paralaxe exclusiva por bioma, rochas estratificadas com bevels e sombras suaves de ambiente, reflexos luminosos, shaders leves compatíveis com WebGL 2.0, iluminação dinâmica (`PointLight2D` / `CanvasModulate`) e suporte completo para **Desktop** e **Web** (computadores e celulares).

---

## As Três Regiões Subterrâneas

A jornada avança progressivamente para níveis mais profundos do mundo subterrâneo, conectados por portais de transição dentro do próprio cenário (com bloqueio de progressão que impede pular fases antes de concluir a anterior):

### 1. Fase 1 — Caverna Azul (`Scenes/Main.tscn`)
Região introdutória modernizada com rochas estratificadas em tons safira, paralaxe exclusiva com cachoeiras subterrâneas ao fundo, musgo bioluminescente, cristais azuis com reflexos no piso, raios volumétricos sutis, sombras suaves de ambiente, obstáculos clássicos e checkpoints até a passagem carmesim.

![Fase 1 — Caverna Azul](docs/images/fase_1_caverna_azul.png)

### 2. Fase 2 — Gruta Carmesim (`Scenes/stage_2_crimson.tscn`)
Região vulcânica de desafio intermediário com rochas basálticas detalhadas, cascatas de magma no horizonte, veios incandescentes, cristais vermelhos e alaranjados com reflexos no piso, névoa térmica sutil (`cavern_atmosphere.gdshader`), brasas flutuantes, sequências de saltos exigentes, esteiras, ventos e inimigos até o portal abissal.

![Fase 2 — Gruta Carmesim](docs/images/fase_2_gruta_carmesim.png)

### 3. Fase 3 — Profundezas Subterrâneas (`Scenes/stage_3_depths.tscn`) e Arena do Chefe (`Scenes/sanctuary_boss_arena.tscn`)
Região mais profunda e desafiadora da expedição, com alvenaria antiga esculpida, arcos góticos subterrâneos, correntes suspensas, monolitos e braseiros rúnicos que antecipam o Santuário, iluminação violeta/azul localizada, partículas arcanas e o Portal do Santuário.

![Fase 3 — Profundezas Subterrâneas](docs/images/fase_3_profundezas.png)

### Chefe Final — Senhor do Santuário (`Scenes/sanctuary_lord.tscn` e `Scenes/boss_hud.tscn`)
- **Arena Exclusiva Modernizada (`Scenes/sanctuary_boss_arena.tscn`):** catedral subterrânea antiga em pixel art (`sanctuary_arena_bg.png`) com arcos abobadados, inscrições rúnicas pulsantes (`rune_pulse.gdshader`), colunas esculpidas, iluminação azul, roxa e dourada reativa às fases do chefe, condutores de energia nas extremidades, plataformas flutuantes rúnicas, piso de obsidiana com reflexos (`sanctuary_floor_reflection.gdshader`) e partículas flutuantes.

![Arena do Senhor do Santuário](docs/images/arena_senhor_do_santuario.png)
- **Três Fases de Batalha (`9` HP rebalanceados):** **Fase 1 — Despertar** (`9..7` HP, `Orb Sombrio` + `Avanço do Guardião`), **Fase 2 — Ira** (`6..4` HP, `Onda Sísmica` com alerta visual + cadência mais intensa) e **Fase 3 — Desespero** (`3..1` HP, `Salto Teleporte + Impacto` com coluna luminosa de aviso), todas com sinais visuais claros e efeitos sonoros exclusivos.
- **Proporção 1:3 e Travessia por Salto na Arena:** exclusivamente dentro da arena do chefe, o protagonista possui aproximadamente **1/3 da altura visual do Senhor do Santuário** (mantendo a escala original nas Fases 1–3) e pode **saltar por cima e atravessar o chefe nos dois sentidos** (esquerda ↔ direita) sem travar, enquanto os ataques ativos do chefe (`DASH`, `Onda Sísmica`, `DIVE` e `BossOrb`) continuam causando dano normalmente.
- **Regra Global de Projéteis Preservada:** o chefe utiliza `ProjectileCooldown`, garantindo intervalo mínimo real de `3,0s` entre projéteis (sem rajadas e sem reinício indevido em mudanças de fase ou pausas).
- **HUD Dedicada e Conclusão Integrada:** barra de vida animada (`9/9`) com nome do chefe e indicador de fase sem sobrepor os controles touchscreen; ao ser derrotado, encerra a Fase 3 (contabilizando o tempo da luta dentro da Fase 3, sem criar uma 4ª fase) e conduz à tela final `journey_complete.tscn`. Em caso de Game Over na Fase 3/Chefe, a tela permite retornar diretamente ao checkpoint da Fase 3 com 5 vidas.

---

## Fase Especial de Natal (`Scenes/stage_christmas.tscn`)

Acessível diretamente pelo botão **`FASE DE NATAL`** no Menu Principal — mesmo sem ter concluído a campanha principal — esta fase temática independente leva o jogador a uma caverna nevada sob aurora boreal, decorada com árvores iluminadas, cordões de luzes, pontes de bengala doce, postes festivos, neve caindo em partículas, **6 presentes colecionáveis**, **6 cristais de gelo**, obstáculos de espinhos de gelo, inimigos modernizados e **trilha sonora natalina chiptune em loop** (arranjo de domínio público de *Jingle Bells*, respeitando a opção de áudio do jogo).

- **Isolamento Total da Campanha:** jogar, morrer, reiniciar ou concluir a Fase de Natal **nunca altera nem sobrescreve** o progresso salvo, as vidas, os cristais ou o ranking de speedrun da campanha principal.
- **Suporte Completo:** compatível com teclado, controles touchscreen mobile e tela de pausa, com painel comemorativo de conclusão e retorno direto ao Menu Principal.

| Início da Fase Especial de Natal | Chegada à Árvore Estrela (Meta) |
| :---: | :---: |
| ![Fase Especial de Natal — Início](docs/images/fase_especial_natal.png) | ![Fase Especial de Natal — Meta](docs/images/fase_especial_natal_meta.png) |

---

## Principais Funcionalidades

### Personagem Principal (`Scenes/character_body_2d.tscn`)
- Versão modernizada do **mascote verde do Android** (pré-renderizada em 3D para sprites 2D com materiais metálicos, contorno nítido e transparência preservada em `pastas/modern_chars/android_3d_sheet.png`) com animações completas (`idle`, `walk`, `jump`, `fall`, `attack`, `hurt` e `death`).
- Movimentação responsiva com aceleração, fricção, **Coyote Time**, **Jump Buffer** e **altura variável de pulo**, efeito sonoro de salto e leve tremor de câmera em impactos, preservando exatamente a física e a caixa de colisão originais.
- **Sistema de Combate Corpo a Corpo (`Scripts/character_body_2d.gd` e `Scripts/combat_vfx.gd`):** golpe direcional com efeito de corte 3D (`android_slash_3d.png`) acionado por `X` ou pelo botão virtual `⚔` (no chão ou durante o salto), com recarga de `0,30s`, proteção contra dano duplicado no mesmo ataque, faíscas de impacto e efeitos sonoros retrô.
- **Dash Energético e Sobrecarga de Cristais:** impulso horizontal (`Shift` / `C` ou botão `⚡`) com rastro luminoso, esquiva tática e recarga reduzida conforme os cristais coletados (`0,85s` até `0,55s`), armando o **Golpe Sobrecarregado** (`2` de dano em inimigos comuns) a partir de 4 cristais.
- Breve **invulnerabilidade visual pós-respawn** ao retornar a um checkpoint.

### Inimigos, Sistema de Vida e Obstáculos
- **Sprites 3D Modernizados (`pastas/modern_chars/`):** todos os 5 tipos de inimigos comuns e o chefe final possuem sprites 2D gerados a partir de modelos 3D com silhuetas distintas, sombreamento consistente e animações dedicadas (`walk`/`fly`, `attack`/`shoot`/`block`, `hurt` e `death`).
- **Sentinela Escudada (`Scenes/shielded_sentinel.tscn`):** inimigo blindado (`3` HP) com escudo frontal energético que bloqueia ataques de frente e exige saltar por cima ou usar o Dash para atingir o núcleo vulnerável nas costas.
- **Plataformas Frágeis (`Scenes/crumbling_platform.tscn`) e Paredes Secretas (`Scenes/breakable_wall.tscn`):** plataformas que tremem ao pisar, desabam e regeneram após `2,8s`, além de paredes rachadas quebráveis por golpes de espada.
- **Sistema Unificado de Vida e Barra Visual (`Scripts/enemy_health.gd` e `Scenes/enemy_health_bar.tscn`):** todos os inimigos comuns possuem vida configurável (`2` pontos de vida), barra visual compacta acima do sprite exibida ao receber dano, animações de impacto/derrota e partículas ao serem derrotados.
- **Patrulheiro Terrestre (`Scenes/ground_patroller.tscn`):** patrulha plataformas detectando bordas e obstáculos, com detecção de proximidade do jogador.
- **Inimigo Voador (`Scenes/flying_enemy.tscn`):** movimentação aérea suave em patrulha com aproximação controlada quando o jogador entra no alcance.
- **Inimigo Patrulheiro Clássico (`Scenes/character_body_2d_enemy.tscn`):** patrulha plataformas detectando bordas e paredes via `RayCast2D`.
- **Inimigo Atirador (`Scenes/character_body_2d_bullet_enemy.tscn` e `Scenes/bullet.tscn`):** detecta o jogador e dispara projéteis com controle centralizado e estrito de cadência (intervalo de `3,0s` entre disparos consecutivos nas três fases).
- **Espinhos (`Scenes/spike.tscn`):** consomem uma vida ao contato.
- **Jump Pads (`Scenes/jump_pad.tscn`):** plataformas elásticas que impulsionam o personagem para cima.
- **Esteiras Rolantes (`Scenes/conveyor_area_2d.tscn` e `Scenes/conveyor_area_2d__1.tscn`):** aplicam velocidade horizontal contínua.
- **Correntes de Vento (`Scenes/wind.tscn` e `Scenes/wind_area_2d.tscn`):** geram empuxo vertical para atravessar trechos elevados.

### Cristais Energéticos Colecionáveis (`Scenes/energy_crystal.tscn` e `Scripts/energy_crystal.gd`)
- **24 Cristais Energéticos** em pixel art (8 por fase) distribuídos em rotas principais e trechos de desafio pelas três regiões subterrâneas, com animação de brilho, flutuação suave, iluminação discreta, partículas e som de coleta.
- **Persistência Integrada:** cristais coletados são salvos automaticamente junto ao progresso (Desktop e Web), não reaparecem após respawn ou recarregamento e são exibidos ao vivo na HUD (`X/8` por fase) e no resumo da tela de conclusão da jornada (`CRISTAIS: X/24`).

### Sistema de Vidas, Checkpoints, Transições e Salvamento Automático (`Scripts/progress_manager.gd` e `Scripts/stage_transition.gd`)
- **Cinco Vidas com Restauração por Fase:** toda nova jornada começa com exatamente **5 vidas** exibidas em corações na HUD. Cada morte válida desconta exatamente 1 vida (com trava contra colisões simultâneas) e reposiciona o personagem no último checkpoint ativado. Ao avançar para uma nova fase (Fase 2 ou Fase 3), as vidas são restauradas automaticamente para **5** uma única vez após o carregamento da fase.
- **Game Over (`Scenes/gameover.tscn`):** acionado quando as 5 vidas se esgotam; selecionar `TENTAR NOVAMENTE` inicia uma nova jornada completa com 5 vidas a partir do início.
- **Transição Visual de Portal (`Scripts/stage_transition.gd` e `pastas/audio/sfx_portal.wav`):** ao atravessar a porta de saída, os controles são travados contra acionamentos duplicados, o cronômetro da fase pausa imediatamente, um efeito de energia de portal com `fade-out` e som retrô é reproduzido, a próxima fase é carregada somente após a animação e revelada com `fade-in` antes de liberar os controles.
- **Checkpoints Automáticos e Intermediários (`Scenes/checkpoint.tscn`):** ao carregar cada nova fase, o checkpoint inicial da fase é ativado automaticamente como ponto de retorno (impedindo respawn na fase anterior), além dos totens intermediários distribuídos ao longo dos mapas.
- **Salvamento Automático (`user://save_progress.json`):** salva automaticamente ao ativar checkpoints, coletar cristais, perder uma vida (mantendo a jornada) ou avançar de fase, preservando fase atual, checkpoint, vidas, cristais, fases concluídas e tempos individuais de cada fase.
  - **Desktop:** salvo em `user://` do sistema operacional com proteção contra arquivos corrompidos ou incompletos.
  - **Web:** persistido via `IndexedDB` da Godot Web com espelho em `localStorage` *(sujeito à limpeza de dados do site ou modo anônimo do navegador)*.

### Interfaces, HUD e Controles Mobile

| Menu Principal | HUD, Vidas, Checkpoint e Cronômetro |
| :---: | :---: |
| ![Menu Principal do Android Cavern](docs/images/android_cavern_menu.png) | ![HUD mostrando vidas, fase, inimigos e cronômetro](docs/images/hud_vidas_cronometro.png) |

| Tela de Pausa | Controles Touchscreen (Mobile) |
| :---: | :---: |
| ![Tela de Pausa](docs/images/tela_pausa.png) | ![Controles touchscreen no celular](docs/images/controles_touchscreen_mobile.png) |

- **Menu Principal (`Scenes/MainMenu.tscn`):** cenário subterrâneo com paralaxe, cristais e protagonista 3D animado; exibe `CONTINUAR` + `NOVO JOGO` (com confirmação) quando há progresso salvo, além de **`FASE DE NATAL`** (acesso direto à fase temática independente), **`DESAFIOS`** (Seleção de Fases, Revanche do Chefe e 8 Conquistas), `RANKING`, `OPÇÕES`, `CRÉDITOS` e `SAIR` *(oculto na Web)*.
- **HUD Dinâmica (`Scenes/hud.tscn`):** independente da câmera (`CanvasLayer`), adapta sua paleta à região atual (`Caverna Azul`, `Gruta Carmesim` ou `Profundezas Subterrâneas`) exibindo vidas, barra de energia do Dash, nome da fase, cristais energéticos coletados (`X/8`), inimigos derrotados (contagem O(1)) e cronômetro.
- **Tela de Pausa (`Scenes/pause_menu.tscn`):** ativada por `Esc` ou pelo botão `||`, interrompe jogabilidade, dano e cronômetro mantendo a HUD visível, com `CONTINUAR`, `REINICIAR FASE` (preservando vidas e checkpoint atual) e `MENU PRINCIPAL`.
- **Tela de Opções (`Scenes/options_menu.tscn`):** ajustes reais e persistentes de **Áudio (Efeitos)** (`ALTO`, `MÉDIO`, `MUDO`), **Música (Trilha)** (`ALTO`, `MÉDIO`, `BAIXO`, `MUDO`), **Qualidade Visual** (`AUTO`, `ALTO`, `LEVE` para otimização mobile/Web), modo de tela (Janela / Tela Cheia), tamanho de janela (`1x`, HD, Full HD), escala pixel art (Inteira / Proporcional) e V-Sync.

### Sistema de Ranking por Fase (Speedrun)

![Tela de Ranking Global do Android Cavern](docs/images/tela_ranking.png)

O jogo conta com a arquitetura completa de **cronômetro individual por fase e ranking de speedrun** integrada ao progresso:

- **Cronômetro Individual por Fase e Total (`00:00.000`):** contabiliza separadamente o tempo jogável da **Fase 1**, **Fase 2** e **Fase 3** (excluindo pausas e animações de transição de portal) e soma os três valores para o tempo total da campanha.
- **Tela de Conclusão da Jornada (`Scenes/journey_complete.tscn`):** apresenta ilustração exclusiva em pixel art do santuário subterrâneo (`pastas/ui/victory_sanctuary_bg.png`) com um detalhe secreto escondido para jogadores atentos, protagonista Android em destaque, tempo total, tempos individuais das três fases, cristais coletados (`X/24`), campo de nome com suporte a acentos, espaços e teclado virtual nativo no Android (`3–16` caracteres) e botões para ranking, nova jornada e menu principal.
- **Tela de Ranking por Fase (`Scenes/ranking.tscn` e `Scripts/ranking_client.gd`):** exibe `POS`, `JOGADOR`, `FASE 1`, `FASE 2`, `FASE 3`, `TOTAL` e `DATA` (com layout adaptável em 2 linhas para telas móveis estreitas e retrocompatibilidade `--:--` para registros antigos), ordenado pelo menor tempo total com persistência local automática (Desktop + Web `localStorage`) e suporte a sincronização online.
- **Backend Supabase (`supabase/`):** o repositório inclui a migração SQL PostgreSQL com RLS (`supabase/migrations/001_speedrun_ranking.sql`), as Edge Functions `submit-run` e `get-ranking` e o guia de implantação (`supabase/README.md`). Para ativar o servidor global em produção, basta configurar a URL e a chave pública (`anon`) do projeto Supabase em `Scripts/ranking_client.gd`.

---

## Controles

### Computador (Teclado)

| Ação | Teclas |
| --- | --- |
| Mover para a esquerda | `←` (Seta Esquerda) ou `A` |
| Mover para a direita | `→` (Seta Direita) ou `D` |
| Pular *(altura variável; 2×/4× na Fase de Natal; nadar na Água)* | `Espaço`, `Z` ou `↑` / `W` |
| Cima / Baixo *(mirar ataque, portais secretos e mergulho na Água)* | `W` / `↑` e `S` / `↓` |
| Atacar (Espada) | `X` |
| Defender (Escudo Frontal) | `V` ou `K` |
| Dash Energético *(esquiva + sobrecarga)* | `Shift` ou `C` |
| Kyra — Bomba Bijuu / Sobrecarregada / Onda de Choque | `Q` / `E` / `R` |
| Kyra — Modo Baryon *(Mascote)* / Manto de Chakra *(Evoluída)* | `F` |
| Kyra — Montar / Desmontar *(após evolução)* | `G` |
| Mirar ataque / Entrar em Portais Secretos | `↑` / `W` e `↓` |
| Pausar / Continuar | `Esc` |

### Celulares e Tablets (Touchscreen)

Os controles virtuais em pixel art aparecem automaticamente em dispositivos com tela sensível ao toque (com suporte a multitoque simultâneo para **Chrome Android**, **Opera Android**, tablets e dispositivos híbridos) e permanecem ocultos em computadores sem touchscreen:

| Botão | Posição na Tela | Ação |
| :---: | --- | --- |
| `↑` `↓` `←` `→` (D-Pad) | Canto inferior esquerdo | Movimentação, mira vertical e interação com Portais Secretos |
| `⚔` (Espada) | Canto inferior direito (interno) | Atacar *(mesma ação `attack` do teclado)* |
| `🛡` (Escudo) | Acima da Espada | Defesa frontal com energia finita *(mesma ação `shield`)* |
| `⚡` (Dash) | Acima do Pulo | Dash Energético *(mesma ação `dash` do teclado)* |
| `BIJ` / `MOD` / `MNT` | Lateral interna direita | Habilidades de Kyra: Bomba Bijuu, Baryon/Manto e Montaria |
| `↑` (Pulo) | Canto inferior direito (externo) | Pular *(suporta altura variável, Jump Buffer e Coyote Time)* |
| `\|\|` (Pausa) | Canto superior direito (abaixo da HUD) | Pausar e retomar a partida |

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
├── Scenes/          # Cenas (.tscn): menus, 3 fases, arena do chefe, jogador, inimigos, HUD, pausa, ranking e touch
├── Scripts/         # Scripts GDScript (.gd): física, combate, ambientação, ProgressManager, RankingClient e interfaces
├── Shaders/         # Shaders leves WebGL 2.0 (atmosfera/névoa, brilho rúnico e reflexo no piso da arena)
├── pastas/          # Sprites 3D→2D (modern_chars/), Fase de Natal (christmas/), cenários modernos 2D, fontes, tema UI e áudio retrô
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

- **Desenvolvedor:** **RK7 TTS**
- **Versão atual:** `v1.18.0` *(exibida diretamente na tela **CRÉDITOS** dentro do jogo via `GameProgress.GAME_VERSION`)*
- A tela de créditos interna (`Scenes/titlescream.tscn`) está organizada para futuras atribuições de equipe/colaboradores, preservando o recurso original `pastas/letras.png` no repositório.

### Atribuição do Mascote Android (CC BY 3.0)

O robô Android presente no jogo é reproduzido ou modificado a partir de trabalho criado e compartilhado pelo Google e utilizado de acordo com os termos descritos na licença [Creative Commons Attribution 3.0 (CC BY 3.0)](https://creativecommons.org/licenses/by/3.0/).

Este é um projeto independente e não possui afiliação, patrocínio ou endosso oficial do Google LLC.
