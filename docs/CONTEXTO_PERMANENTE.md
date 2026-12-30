# ANDROID CAVERN — CONTEXTO PERMANENTE DO PROJETO

**Este documento deve ser considerado e atualizado em toda nova etapa de desenvolvimento.**

- **Projeto:** Android Cavern
- **Engine:** Godot 4.8 (`GDScript`)
- **Repositório:** https://github.com/RIKELMEESXZ/godot-2d-platformer/
- **Jogo publicado:** https://rikelmeesxz.github.io/godot-2d-platformer/
- **Branch principal de desenvolvimento:** `develop`
- **Última versão concluída:** `v1.21.0` (Release: https://github.com/RIKELMEESXZ/godot-2d-platformer/releases/tag/v1.21.0)

---

## 1. VISÃO GERAL

Android Cavern é um jogo original de plataforma 2D com exploração, combate, progressão, chefes, segredos, personagens evolutivos e sistemas de habilidades.

Proposta central:
- Plataforma clássica com movimentação responsiva.
- Exploração de mundos diferentes.
- Coleta de moedas, cristais e recompensas.
- Combate com espada, escudo e habilidades especiais.
- Inimigos e chefes exclusivos.
- Mascotes companheiros e montarias.
- Evolução de personagens.
- Portais secretos.
- Progressão persistente.
- Experiência adaptada para computador e celular.

A inspiração em jogos clássicos permanece restrita às mecânicas gerais. Personagens, músicas, artes, nomes e demais elementos devem ser originais.

---

## 2. MUNDOS E FASES (12 Fases Normais + 4 Arenas + Natal + Procedural)

| Mundo | Fases (3) | Arena & Chefe (9 HP, 3 fases, ≥3,0s) | Status em `v1.18.0` |
| :--- | :--- | :--- | :--- |
| **Mundo 1 — Cavernas Subterrâneas** | `1-1`, `1-2`, `1-3` | Senhor do Santuário (`sanctuary_boss_arena.tscn`) | **Implementado e validado** |
| **Mundo 2 — Superfície Lunar** | `2-1`, `2-2`, `2-3` | Guardião Orbital (`world2_boss_arena.tscn`) | **Implementado e validado** |
| **Mundo 3 — Núcleo da Terra** | `3-1`, `3-2`, `3-3` | Titã Magmático (`world3_boss_arena.tscn`) | **Implementado e validado** |
| **Mundo 4 — Reino Aquático** | `4-1`, `4-2`, `4-3` | Leviatã Abissal (`world4_boss_arena.tscn`) | **Implementado e validado** |

Modos extras implementados e validados:
- **Fase Especial de Natal** (`Scenes/stage_christmas.tscn`) — independente da campanha, com pulo exclusivo (`~2x` clique rápido / `~4x` segurando).
- **Geração Procedural** (`Scenes/procedural_stage.tscn`) — seeds reproduzíveis, 6 módulos de dificuldade progressiva, alcova secreta bônus e suporte aos 4 biomas (`cavern`, `lunar`, `core`, `aquatic`).

---

## 3. MECÂNICAS DO PERSONAGEM PRINCIPAL

Preservar e aprimorar:
- Movimentação horizontal responsiva, Coyote Time, Jump Buffer, pulo curto e carregado.
- Dash Energético e Crystal Overload (24 Cristais Energéticos).
- Espada (`X`) e Escudo frontal com energia finita e guard-break (`V`/`K`).
- Checkpoints, sistema de 5 vidas e salvamento persistente.
- Moedas (`100 moedas = +1 vida extra` na campanha, nunca em Treino/Revanche).
- Pulo sobre inimigos pisáveis (*stomp*), bloqueado em inimigos blindados e chefes.
- Intervalo mínimo global obrigatório de `3,0s` entre projéteis por emissor (`ProjectileCooldown`).
- **Fase de Natal (exclusivo):** clique rápido `~2×` altura padrão e segurar `~4×` altura padrão, sem afetar demais fases.

---

## 4. CONTROLES VERIFICADOS (`project.godot`)

**Computador (Teclado):**
- `A`/`D` ou `←`/`→`: movimentação horizontal.
- `W`/`S` ou `↑`/`↓`: movimentação vertical (quando permitida), mira de ataque, nado/mergulho na água e entrada em portais secretos.
- `Espaço` / `Z`: pulo (e nado no Reino Aquático).
- `X`: espada.
- `V` / `K`: escudo frontal.
- `Shift` / `C`: Dash Energético.
- `Q`: Kyra — Bomba Bijuu.
- `E`: Kyra — Bomba Bijuu Sobrecarregada (AoE).
- `R`: Kyra — Ondas de Choque Espirituais.
- `F`: Kyra — Modo Baryon *(Mascote)* / Manto de Chakra *(Evoluída)*.
- `G`: Kyra — Montar / Desmontar *(após evolução)*.
- `Esc`: Pausa.

**Celular (Touchscreen — 12 botões sem sobreposição):**
- D-Pad de 4 direções (`↑`, `↓`, `←`, `→`), Espada, Escudo, Pulo, Dash, `BIJ`, `MOD`, `MNT` e Pausa (`||`).

---

## 5. MOEDAS, RANKING E PROGRESSÃO

- 100 moedas = +1 vida extra (preservando excedentes; bloqueado em Treino/Revanche).
- 15 moedas evoluem **Kyra** para a forma de Montaria (o protagonista permanece em seu tamanho normal).
- Ranking local persistente (`user://local_ranking.json` + Web `localStorage`).
- Primeiro colocado inicial de demonstração idempotente: **`Rikelme Moreira [DEMO 10X]`** (`00:28.230`, média aritmética real de 10 execuções automatizadas em `tests/run_10_campaign_benchmark.gd`).
- **Ranking global multi-dispositivo (pendente de credenciais externas):** arquitetura pronta em `supabase/` e documentada em `docs/RANKING_GLOBAL_ANALISE.md`; não simular sincronização global apenas com `localStorage`.

---

## 6. SISTEMA DE KYRA — RAPOSA DO NÚCLEO ESPIRITUAL (`v1.18.0`)

Arquitetura modular em `Scripts/kyra/`:
- `PetController` + `KyraSystem` + `KyraHUD`: acompanhamento natural nos 4 mundos, salto/plataforma, recuperação por teletransporte, 9 caudas independentes e HUD própria.
- `NaturalEnergy`: fontes nos 4 biomas (`0..100`, sem acumulação infinita, persistente).
- `PetAbilities`: Bomba Bijuu, Bomba Bijuu Sobrecarregada (`AoE`), Ondas de Choque, Contra-ataque Defensivo com Bomba Bijuu (somente com escudo ativo) e **Modo Baryon** (exclusivo da forma mascote).
- `PetEvolution`: evolução por moedas crescendo apenas Kyra e bloqueando Modo Baryon após evoluir.
- `MountController`: montaria integrada com desmontagem automática segura em morte/checkpoint/transição.
- `ChakraMantle`: substitui Modo Baryon após evolução, envolvendo Kyra e protagonista simultaneamente com bônus de velocidade, dano e absorção de 1 impacto.

---

## 7. MODOS, ÁUDIO, ARTE E CRÉDITOS

- `AudioManager` com trilhas exclusivas por bioma e arena (11 faixas + 10 SFX de Kyra), mixers independentes (Efeitos e Música) e Qualidade Visual (`AUTO` / `ALTO` / `LEVE`).
- Menu inicial com painel visual de comandos na parte inferior.
- Seleção de Fases (`DESAFIOS`), Boss Rematch isolado da campanha oficial, 8 conquistas persistentes, Seleção de Mundos (`MUNDOS`).
- Tela de Créditos com Desenvolvedor **`RK7 TTS`** e versão oficial a partir da fonte única `GameProgress.GAME_VERSION`.

---

## 8. REGRAS PERMANENTES DE DESENVOLVIMENTO

1. Auditar o projeto e consultar este documento antes de alterar arquivos.
2. Nunca remover sistemas antigos nem duplicar mecânicas existentes.
3. Priorizar expansões completas, integradas e jogáveis; trabalhar com autonomia.
4. Commits convencionais organizados exclusivamente na branch `develop`.
5. Proibido `git push --force`; nunca alterar `original`; nunca fazer merge para `main` sem autorização explícita.
6. Validar funcionalidades novas e regressões em Godot 4.8 (teclado, touchscreen, desktop e mobile).
7. Atualizar README e capturas reais, exportar Web, publicar em `gh-pages`, conferir HTTP 200, SHA-256 do `index.pck` e testar no navegador.
8. Nunca declarar como concluído um recurso fictício, incompleto ou não testado.

---

## 9. ESTADO ATUAL & PENDÊNCIAS (`v1.18.0`)

- **Concluído e publicado (`develop` `e107afa`, `gh-pages` `032c19b`, Release `v1.18.0`):** 4 mundos jogáveis (12 fases + 4 arenas), Fase de Natal (pulo 2×/4×), Procedural 4-biomas, Painel de Comandos, Benchmark `Rikelme Moreira [DEMO 10X]`, sistema completo de Kyra (mascotes, energia natural, habilidades, Modo Baryon, evolução, montaria, Manto de Chakra, HUD e controles mobile).
- **Pendente / Limitações reais:**
  - Ativação do servidor externo Supabase para ranking global multi-dispositivo (aguardando URL pública e chave `anon` do projeto Supabase).
  - Validação em aparelho Android físico (todos os testes mobile foram feitos em Godot 4.8 e viewports emulados no navegador).
  - Integração (`merge`) de `develop` → `main` (aguardando autorização explícita).

---

## 10. ETAPA 19 — GRANDE EXPANSÃO: EXPLORAÇÃO, SEGREDOS, MISSÕES E RECOMPENSAS (`v1.19.0`)

- **Versão atualizada:** `v1.19.0` (fonte única `GameProgress.GAME_VERSION` + `project.godot`).
- **Novo Autoload & Persistência Independente (`Scripts/exploration/exploration_manager.gd` + `exploration_catalog.gd`):**
  - Salva integralmente em `user://exploration_v1.json` (Desktop) e `localStorage["android_cavern_exploration_v1"]` (Web), 100% retrocompatível e isolado de `save_progress.json` / `player_profile.json` / ranking.
  - Controle anti-farming garantido: cada segredo, relíquia, baú, desafio especial e resgate de missão concede recompensas no máximo uma vez.
- **Áreas Secretas e Barreiras Espirituais (`SecretZone` + `SpiritBarrier` + `ExplorationSpawner`):**
  - **8 áreas secretas** (2 por mundo nos 4 mundos) com plataformas rúnicas opcionais (`one_way_collision = true`) que não obstruem rotas de campanha ou speedrun.
  - **Barreiras Espirituais (`SpiritBarrier`):** só podem ser rompidas pelas habilidades espirituais da **Kyra** (*Bomba Bijuu*, *Super Bomba Bijuu* ou *Onda de Choque*), e seu estado rompido persiste no save.
  - **Sentido Espiritual da Kyra (`PetController`):** sinalizador pulsante `(!)` acima da Kyra ao se aproximar (`<= 165px`) de segredos não descobertos ou barreiras intactas.
- **Sistema de Missões (`10` missões integradas):**
  - Cobre progressão principal, descoberta de segredos, coleta de moedas, combate, habilidades da Kyra, evolução/montaria da Kyra, coleção de relíquias, abertura de baús, encontros com NPCs e desafios especiais.
  - Progresso em tempo real + resgate explícito de recompensas (`RESGATAR +XXM`) no Diário de Exploração, preservando 100% a aritmética exata de moedas (`100 = +1 vida`).
- **Relíquias dos 4 Mundos (`RelicPickup` — 8 itens exclusivos):**
  - *Prisma Ancestral*, *Selo das Profundezas*, *Fragmento Lunar*, *Astrolábio Estelar*, *Coração de Brasa*, *Runa da Forja*, *Pérola Abissal* e *Coroa das Marés* — independentes de Moedas e dos **24 Cristais Energéticos**, com sprites originais (`pastas/exploration/relics_sheet.png`) e ressonância espiritual com Kyra.
- **Baús de Tesouro em 4 Categorias (`TreasureChest` — 8 baús persistentes):**
  - **Comum**, **Raro**, **Espiritual** (reage à proximidade da Kyra com bônus de `+20` energia natural) e **Lendário** (recompensa máxima incluindo `+1` vida extra respeitando o teto de 5 vidas), com sprites animado fechado/aberto (`pastas/exploration/chests_sheet.png`).
- **Personagens Originais & Caixa de Diálogo Reutilizável (`ExplorerNPC` + `DialogBox`):**
  - **4 NPCs exploradores** (1 por mundo — `pastas/exploration/npcs_sheet.png`): **Ancião Lúmen** (Cavernas), **Astrônoma Lyra** (Lua), **Ferreiro Ignis** (Núcleo) e **Oráculo Maris** (Reino Aquático), com retratos, efeito typewriter, suporte a teclado e toque/clique, dicas de segredos e registro de missões.
- **4 Salas Jogáveis de Desafios Especiais (`ChallengePortal` + `Scenes/special_challenge.tscn`):**
  - *Desafio 1 — Precisão Subterrânea* (6 orbes em plataformas suspensas), *Desafio 2 — Combate Orbital* (4 inimigos em baixa gravidade), *Desafio 3 — Corrida Magmática* (contra o tempo na forja) e *Desafio 4 — Mergulho Espiritual* (nado submerso + barreira da Kyra + 5 pérolas), com cronômetro, HUD própria e recompensas únicas.
- **Diário e Mapa de Exploração (`Scenes/exploration_journal.tscn`):**
  - Acessível pelo Menu Principal (`EXPLORAÇÃO (X PCT)`) e por `MUNDOS`, com 3 abas (**Missões**, **Relíquias** e **Mapa e Desafios** com percentual por mundo e acesso direto aos 4 Desafios Especiais).
  - 6 efeitos sonoros originais (`pastas/audio/sfx_exp_*.wav`).

---

## 11. ETAPA 20 — CORREÇÃO DO RANKING, EVOLUÇÃO DO PERSONAGEM POR MOEDAS E POWER-UPS (`v1.20.0`)

- **Versão atualizada:** `v1.20.0` (fonte única `GameProgress.GAME_VERSION` + `project.godot`).
- **Correção Prioritária — Tempo Zerado no Ranking (`Scripts/progress_manager.gd`, `ranking_client.gd`, `ranking.gd`, `hud.gd`):**
  - **Diagnóstico real da origem do tempo zerado:**
    1. `GameProgress.format_time_short_ms(total_ms)` usava divisão inteira `(total_ms % 60000) / 1000`, truncando o tempo legítimo da Fase 2 de **Rikelme Moreira** (`864 ms`) para **`00:00`** na tela de Ranking (além de ocultar os milissegundos do TOTAL `28230 ms` → `00:28`).
    2. `on_stage_loaded()` e `resume_journey_timer()` não reatribuíam `_active_stage_timer_id` ao trocar ou recarregar a Fase 2/Fase 3 fora de `StageTransition`, podendo acumular tempo na `stage_1` e deixar `stage_2_time_ms` zerado.
    3. `OnlineRanking.record_local_run()`, `normalize_entry()` e `_sort_entries_asc()` não rejeitavam registros com `completion_time_ms <= 0`, nulos ou incompletos — permitindo que registros corrompidos ou zerados ocupassem `#1`.
  - **Solução implementada:**
    - `format_time_short_ms(ms)` exibe `"--:--"` para `<= 0` e décimos `"00:00.9"` para `0 < ms < 1000` (nunca `"00:00"`), preservando `MM:SS` para `>= 1000 ms`; coluna **TOTAL** no Ranking exibe precisão completa em milissegundos (`00:28.230`).
    - `_active_stage_timer_id`, `_run_started_msec` e `_stage_started_msec` sincronizados em `start_new_journey()`, `on_stage_loaded()`, `begin_stage_timer()`, `HUD._init_stage_refs()` e fallback monotônico seguro em `complete_stage()`.
    - Rejeição estrita de tempos zero, negativos, nulos, duplicados e campanhas sem as 3 fases em `validate_run_payload()`, `is_valid_ranking_entry()`, `record_local_run()`, `_sort_entries_asc()` e `ranking.gd`.
    - **Situação do registro de Rikelme Moreira:** tempo legítimo intacto (`F1 = 1014 ms` → `00:01`, `F2 = 864 ms` → `00:00.9`, `F3 = 26352 ms` → `00:26`, `TOTAL = 28230 ms` → `00:28.230`, proveniente de `tests/run_10_campaign_benchmark.gd`) com autorrecuperação caso algum save local antigo tenha sido corrompido com `0 ms`.
- **Evolução Física do Protagonista por Moedas (`PowerupCatalog` + `PowerupManager` + `CharacterBody2D`):**
  - **Forma 0 — Normal (`0..24` moedas):** preserva 100% o marco de **15 moedas** exclusivo da evolução da **Kyra** (Etapa 18 intacta).
  - **Forma 1 — Ampliada (`25` moedas):** crescimento proporcional `1,18×` ancorado estritamente nos pés (sem deslocar colisão nem prender em tetos/paredes), aura esmeralda-ciano, `+6%` responsividade, quebra **Blocos Destrutíveis** e **Portões de Evolução** e absorve 1 impacto regredindo para Normal.
  - **Forma 2 — Espiritual (`50` moedas):** crescimento proporcional `1,24×` ancorado nos pés, halo dourado-ciano com partículas orbitantes, `+10%` velocidade, `+1` dano corpo a corpo em inimigos comuns (preservando dificuldade 9 HP dos chefes), `+40%` regeneração passiva de energia natural da Kyra, compatibilidade total com Montaria da Kyra e absorção em cascata (`ESPIRITUAL → AMPLIADA → NORMAL`).
  - **Marco Complementar (`75` moedas):** concede `+35` energia para Kyra + **Cristal de Proteção** temporário. **100 moedas** mantém `+1` vida extra preservando excedentes.
- **Sistema Modular de 6 Power-Ups Coletáveis (`Scripts/powerups/` + `pastas/powerups/` + 4 SFX originais):**
  - **Núcleo de Energia** (`+40` energia Kyra + reset do Dash), **Cristal de Proteção** (`12s`, absorve 1 impacto antes da evolução/vida + escudo 100%), **Essência de Velocidade** (`10s`, `+24%` velocidade com teto seguro), **Orbe de Salto** (`10s`, `+20%` impulso preservando pulo 2×/4× do Natal), **Fragmento de Força** (`10s`, `+1` dano corpo a corpo balanceado) e **Essência da Kyra** (`12s`, `+30` energia, recarga `0,55×` e regen `+50%` na Kyra). Limite máximo de **2 buffs temporários simultâneos** (re-coleta renova o timer).
- **Jogabilidade Complementar, HUD & Persistência:**
  - **Sequência de Coleta (Combo `5x`):** coletar moedas em janela de `2,4s` acumula combo e concede `+8` energia Kyra + chime a cada 5 moedas sem distorcer a contagem exata de moedas.
  - **Blocos Destrutíveis (`DestructibleRewardBlock`)** e **Portões de Evolução (`EvolutionGate`)** distribuídos pelos 4 mundos.
  - **2 novas missões integradas** no Diário de Exploração (`DESPERTAR DO NÚCLEO` e `MESTRE DOS POWER-UPS` — total **12 missões**).
  - **`PowerupHUD`** (`x=8, y=74`, abaixo da `KyraHUD`, zero sobreposição) exibindo Forma atual, progresso para o próximo marco, timers dos power-ups ativos e Combo.
  - Persistência retrocompatível de `hero_form_tier` e `hero_evo_coins` em `save_progress.json`; buffs temporários limpam na morte e sobrevivem a transições normais de fase.
- **Testes validados (`0` falhas):** `test_stage20_ranking_fix.gd` (`12/12`), `test_stage20_powerups_evolution.gd` (`26/26` em `1280×720`, `1920×1080`, `1024×768` e `1680×720`) + 12 suítes de regressão (`Stage 19`, `18`, `17.1`, `17`, `16`, `touch`, `14`, `gameplay`, `lives_5`, `9`, `12 Boss` e `ranking_phase_times`).
- **Pendências / Próximas Ideias:**
  - Ativação do servidor externo Supabase para ranking global multi-dispositivo (aguardando credenciais públicas `URL` + `anon key`).
  - Teste em dispositivo Android físico (atualmente validado em Godot 4.8 e viewports mobile emulados).
  - Integração (`merge`) de `develop` → `main` quando autorizada.
  - Ideias futuras: loja de melhorias cosméticas com moedas excedentes, desafios de coleta cronometrados por mundo e efeitos combinados adicionais entre Kyra Baryon/Manto e Forma Espiritual.

---

## 12. ETAPA 21 — EVOLUÇÃO AVANÇADA, ÁRVORE DE HABILIDADES, XP/NÍVEIS, INVENTÁRIO, LOJA, DIFICULDADES E RANKING V2 (`v1.21.0`)

- **Versão atualizada:** `v1.21.0` (fonte única `GameProgress.GAME_VERSION` + `project.godot`).
- **Validação Definitiva do Ranking & Arquitetura Global v2 (`Scripts/ranking_client.gd`, `ranking.gd`, `supabase/migrations/002_global_ranking_v2.sql`):**
  - Confirmados os **10 tempos originais** do benchmark de **Rikelme Moreira** em `benchmark_10_runs.json` (`28467, 28206, 28195, 28197, 28220, 28206, 28209, 28202, 28191, 28205 ms`; média exata `28.229,8 ms`, arredondado `28.230 ms` → `00:28.230`, `F2 = 00:00.9`, ZERO `00:00`).
  - Separação clara entre resultados automatizados (`DEMO 10X`) e recordes humanos competitivos (`COMPETITIVO`), filtros por categoria (`TODOS`, `COMPETITIVO`, `MUNDOS`, `CHEFES`, `SEED`) e por dificuldade (`EXPLORADOR`, `NORMAL`, `VETERANO`).
  - Fila offline persistente (`ranking_sync_queue.json` + Web `localStorage`) e mensagem transparente de status do servidor.
  - Migração SQL v2 (`supabase/migrations/002_global_ranking_v2.sql`) pronta para ativação externa assim que URL pública + chave `anon` forem fornecidas.
- **Regra Definitiva de Evolução Prioritária da Kyra (`CharacterBody2D` + `KyraSystem` + `ProgressionManager`):**
  - **Com Kyra ativa (`kyra_companion_enabled = true`):** o crescimento físico por moedas ocorre exclusivamente na **Kyra** (`15` moedas → Montaria); o protagonista permanece em tamanho físico normal (`1,0×`) recebendo melhorias espirituais (aura, defesa em cascata e sinergia).
  - **Sem Kyra (`kyra_companion_enabled = false`, modo solo):** o protagonista cresce fisicamente (`1,18×` Ampliada / `1,24×` Espiritual Avançada) ancorado estritamente nos pés.
- **Novo Autoload `Progression` (`Scripts/progression/` + `Scenes/progression_hub.tscn`):**
  - **Experiência & Níveis:** Herói (`Nv. 1..50`) + Kyra (`Nv. 1..50`) com curva progressiva, pontos de habilidade (`SP`), `Gemas de Expedição` e proteção anti-farming por `granted_xp_sources`.
  - **Árvore de Habilidades (`16` habilidades em 4 categorias com pré-requisitos):** Mobilidade (*Passo Veloz*, *Salto Duplo*, *Agilidade em Paredes / Wall Jump*, *Fluxo Abissal & Dash*), Espada (*Combo Triplo*, *Golpe Aéreo & Pogo*, *Golpe Carregado*, *Onda de Energia*), Escudo (*Núcleo do Escudo*, *Defesa Perfeita*, *Reflexo Espiritual*, *Égide Temporária*) e Kyra (*Reserva Espiritual 120*, *Bijuu Aprimorada*, *Onda e Contra-ataque*, *Mestria da Montaria*).
  - **Equipamentos & Inventário (`12` itens em 6 slots e 4 raridades):** recompensas exclusivas para os 4 mundos (*Espada Cristalina*, *Égide de Quartzo*, *Amuleto Gravitacional*, *Núcleo Cósmico*, *Lâmina Magmática*, *Armadura de Obsidiana*, *Brânquia Abissal*, *Fita das Marés da Kyra*, *Núcleo do Santuário*, etc.).
  - **Loja Interna (`Gemas de Expedição`):** equipamentos, power-ups, elixir de energia, tomos SP (máx. 3) e auras cosméticas — sem dinheiro real e sem conflitar com `100 moedas = +1 vida`.
  - **Dificuldades (`Explorador`, `Normal`, `Veterano`):** configuráveis em `Opções` e `Progresso`, alterando velocidade inimiga, escudo, invulnerabilidade, regeneração da Kyra e multiplicadores de XP/Gemas.
- **Documentação Permanente Expandida:** criados `docs/ROADMAP.md`, `docs/BALANCEAMENTO.md` e `docs/ARQUITETURA.md`.
- **Testes validados (`0` falhas):** `test_stage21_progression_ranking.gd` (`19/19` em **6 resoluções**: `1280×720`, `1920×1080`, `1024×768`, `1680×720`, `844×390`, `720×1280`) + todas as **13 suítes de regressão** (`Stage 20 Ranking` `12/12`, `Stage 20 Powerups` `26/26`, `Stage 19` `34/34`, `Stage 18` `25/25`, `Stage 17.1` `31/31`, `Stage 17` `32/32`, `Stage 16` `21/21`, `touch`, `Stage 14` `24/24`, `gameplay`, `lives_5` `12/12`, `Stage 9` `35/35`, `Stage 12 Boss` `21/21`).
- **Pendências reais:** ativação de credenciais externas Supabase, teste em smartphone Android físico e `merge` `develop` → `main` após autorização.

---

## 13. ETAPA 22 — MEGAATUALIZAÇÃO DE QUALIDADE: GRÁFICOS 2.5D, JOGABILIDADE, COMBATE, GAMEPAD E 7 CORREÇÕES PRIORITÁRIAS (`v1.22.0`)

- **Versão atualizada:** `v1.22.0` (fonte única `GameProgress.GAME_VERSION` + `project.godot`).
- **Escopo estrito respeitado:** preservados exatamente os **4 mundos**, **12 fases principais**, **4 arenas de chefes**, **Fase Especial de Natal** e **4 desafios especiais**, concentrando 100% do esforço em qualidade gráfica 2.5D, jogabilidade, estabilidade e correções reportadas.
- **7 Correções Prioritárias Aplicadas e Validadas:**
  1. **Eliminação do quadrado com X nas entradas das fases (`Main.tscn`, `stage_2_crimson.tscn`, `stage_3_depths.tscn`, `breakable_wall.png`):** `BreakableWall1/2/3` reposicionadas no meio das fases (`x = 624 / 880 / 920`) e textura `pastas/underground/modern/breakable_wall.png` redesenhada como parede de pedra rachada 2.5D natural (zero X ciano).
  2. **Reposicionamento dos NPCs Exploradores ATRÁS (à esquerda) do protagonista (`ExplorationSpawner`, `ExplorerNPC`, `Main.tscn`, `lunar/core/aquatic_stage.gd`):** **Ancião Lúmen** (`x=50` vs spawn `x=92`), **Astrônoma Lyra**, **Ferreiro Ignis** e **Oráculo Maris** (`x=44` vs spawn `x=96`) posicionados com pés rentes ao piso, virados à direita, área de detecção reduzida (`30×44 px`), zero bloqueio e zero diálogo automático no spawn.
  3. **Baús, Relíquias e Plataformas Naturais 2.5D (`ExplorationSpawner`, `SecretZone`, `PowerupSpawner`):** removidas todas as caixas artificiais `SecretRunicLedge` e molduras quadradas sobre a entrada; substituídas por plataformas rochosas chanfradas 2.5D por bioma (`NaturalRockLedge_*`) em alcovas elevadas 100% alcançáveis solo sem Kyra, e aura orgânica de partículas rúnicas em `SecretZone`.
  4. **Portais Secretos e de Desafio em Escalonamento de 2 Saltos (`ExplorationSpawner`, `Main.tscn`, `lunar/core/aquatic_stage.gd`):** todos os portais secretos (`SecretPortalLunar`, `ReturnSecretPortal`, `SecretPortalCore`, `SecretPortalAquatic`, `SecretPortalReturnCavern`) e portais de desafio elevados em degraus naturais (`dy = 32 px` por salto), fora do corredor principal, ativação exclusivamente intencional (`[W]`).
  5. **Atualização do Ranking de Demonstração — `Rikelme Moreira [DEMO]` (`Scripts/ranking_client.gd`, `Scripts/ranking.gd`):** `Fase 1 = 43.000 ms (00:43)`, `Fase 2 = 31.000 ms (00:31)`, `Fase 3 = 68.000 ms (01:08)`, `Total = 142.000 ms (02:22.000)` calculado automaticamente pela soma das fases, data `30/12/2026` (`30/12/26`), rótulo transparente `[DEMO]` (sem `[DEMO 10X]`), migração automática sem duplicar de registros antigos (`28230 ms` ou `0 ms`), preservando todos os demais jogadores e o histórico em `tests/run_10_campaign_benchmark.gd`.
  6. **Mascote Kyra Opcional no Menu Principal — DESATIVADA POR PADRÃO (`GameSettings`, `MainMenu`, `KyraSystem`, `ProgressionManager`, `ProgressionHub`, `TouchControls`, `PowerupHUD`):** botão `MASCOTE KYRA: DESATIVADO / ATIVADO` visível diretamente no Menu Principal (padrão `false`), persistente em `settings.json` + Web `localStorage`. Quando desativada: não instancia `KyraPet`, oculta `KyraHUD` e botões touch `BIJ`/`MOD`/`MNT`, reaproveita espaço vertical subindo `PowerupHUD` para `y=36` e habilita evolução física solo do protagonista (`25M/50M`), preservando todo progresso salvo da Kyra.
  7. **Redução da Recarga dos Disparos da Kyra (`Scripts/kyra/pet_abilities.gd`, `bijuu_orb.gd`):** `BIJUU_COOLDOWN` reduzido de `2,2s` → **`1,2s`** (custo `18`) e `SUPER_BIJUU_COOLDOWN` reduzido de `5,5s` → **`3,5s`** (custo `40`), com rastro luminoso nos projéteis e preservação absoluta do intervalo global obrigatório **≥ 3,0s** em todos os inimigos e chefes.
- **Evolução de Qualidade 2.5D, Combate, Câmera, IA, Áudio, Gamepad e Polimento UI:**
  - **`BiomeAtmosphere25D` (`Scripts/visual/biome_atmosphere_25d.gd`):** sombras de contato elípticas 2.5D sob protagonista, Kyra, inimigos, chefes e baús; raios volumétricos por bioma (caverna, carmesim, profundezas, lunar, núcleo, cáusticas aquáticas e natal); vinheta atmosférica sutil; escalonamento automático no modo `LEVE`.
  - **Física, Câmera & Game Feel (`Scripts/character_body_2d.gd`, `Scripts/combat_vfx.gd`):** câmera suavizada (`position_smoothing_enabled`), look-ahead horizontal durante corrida retornando limpo a `Vector2.ZERO` em repouso, zoom `0,94×` em montaria, opção `TREMOR DE TELA` (`LIGADO/DESLIGADO`), squash & stretch em salto/aterrissagem (`pre_move_vy > 110`), poeira de aterrissagem, arco luminoso de corte da espada (`_SwordArcVFX`), hitstop seguro (`0,024–0,030s`) em golpes fortes/finalizadores e `sfx_footstep.wav` + `sfx_land.wav`.
  - **Áudio Ambiente dos 4 Biomas (`Scripts/audio_manager.gd`):** loops contínuos leves (`~66 KB` cada) de gotejamento de caverna (`amb_cavern_drip.wav`), zumbido cósmico lunar (`amb_lunar_space.wav`), magma vulcânico (`amb_core_lava.wav`) e corrente abissal (`amb_aquatic_deep.wav`).
  - **IA & Chefes:** `GroundPatroller` e `FlyingEnemy` integrados ao multiplicador de dificuldade com telégrafo visual de alerta; `BossHUD` reposicionada com folga limpa tanto para `KyraHUD` (esquerda) quanto para o botão mobile de pausa (direita); todos os 4 chefes preservam exatamente `9 HP`, 3 fases e cooldown ≥ 3,0s.
  - **Gamepad & Mobile:** mapeamento Xbox/Bluetooth nativo em `project.godot` (analógico/D-pad, `A` pulo, `X` espada, `B`/`LB` escudo, `RB` dash, `Y` interagir, gatilhos/sticks Kyra); opção `OPACIDADE TOUCH` (`100/80/60 PCT`) e grade compacta de 2 pares no `OptionsMenu` cabendo com folga em `640×320`.
- **Benchmark Real de Desempenho (`Main.tscn` em `1280×720`):**
  - Antes (`v1.21.0`): `avg_frame_ms = 5,85 ms` (`~171,0 FPS`, `441` nós, `70,04 MB`).
  - Depois (`v1.22.0`): `avg_frame_ms = 5,72 ms` (`~174,7 FPS`, `451` nós, `87,55 MB`).
- **Diretrizes Permanentes Consolidadas a partir da Etapa 22:**
  - Priorizar qualidade visual 2.5D, clareza de entrada das fases e responsividade de combate sobre criação desnecessária de novos mundos/fases.
  - Manter `MASCOTE KYRA` opcional (padrão `DESATIVADO`), NPCs exploradores atrás do spawn, portais/baús fora do corredor principal e `Rikelme Moreira [DEMO]` transparente (`00:43 + 00:31 + 01:08 = 02:22.000`, `30/12/2026`).
- **Testes validados (`0` falhas):** `test_stage22_quality_megaupdate.gd` (`30/30` em **6 resoluções** = `180/180`) + todas as **8 suítes oficiais anteriores** (`Stages 16–21`: `200/200`) + todas as **8 suítes legadas críticas** (`Stage 12 Boss 21/21`, `Global 3s Cooldown`, `Stage 14 Natal`, `Touch`, `Lives 5 12/12`, `Gameplay`, `Stage 9 35/35`, `Stage 15 P4 16/16`).
- **Pendências reais:** ativação de credenciais externas Supabase, teste em smartphone Android físico e `merge` `develop` → `main` após autorização explícita.

---

## 14. ETAPA 23 — RESTAURAÇÃO DA JOGABILIDADE CLÁSSICA, SIMPLIFICAÇÃO, ANDROID 2D, PORTAIS MOBILE E PORTAIS DE RETORNO NOS DESAFIOS (`v1.23.0`)

- **Versão atualizada:** `v1.23.0` (fonte única `GameProgress.GAME_VERSION` + `project.godot`).
- **Auditoria de Segurança & Referência 29/12/2026:**
  - Tag de segurança criada antes das alterações: `backup/pre-stage23-v1.22.0` (`4186d8b`).
  - Último commit em 29/12/2026 (horário brasileiro `-03:00`): `25782a9` (`2026-12-29 23:59:21 -0300`, Etapa 15, anterior à criação dos Mundos 2, 3 e 4).
  - **Plano de contingência não acionado:** todas as simplificações, correções e a restauração do Android 2D foram aplicadas cirurgicamente em `develop`, preservando os 4 mundos, 12 fases, 4 arenas, Fase Especial de Natal, Kyra opcional e Ranking `02:22` sem reverter histórico nem perder funcionalidades.
- **Limpeza Profunda de Obstáculos, Baús e Blocos Artificiais:**
  - **8 baús removidos** (`2 Comuns`, `2 Raros`, `2 Espirituais`, `2 Lendários`) de todas as 12 fases, sem colisões invisíveis residuais; histórico `opened_chests` preservado em saves antigos e excluído do denominador de 100% de exploração.
  - **28 blocos/pickups/portões de poderes removidos** das fases (`17 PowerupPickup`, `6 DestructibleRewardBlock`, `5 EvolutionGate`), preservando integralmente a evolução natural por moedas (`25M/50M` solo, `15M` Kyra), `+1` vida a cada `100` moedas, 24 Cristais e sistemas internos de progressão/loja.
  - **16 plataformas flutuantes artificiais removidas** (`5 EvoLedge_*` + `11` plataformas exclusivas de baús/barreiras), mantendo apenas terreno original, obstáculos característicos de cada mundo e degraus naturais estritamente necessários para subir em 2 saltos aos portais secretos e de desafio.
  - **2 missões impossíveis desativadas** do catálogo ativo (`q_chest_raider` e `q_powerup_collector`), mantendo `10` missões 100% concluíveis e preservando missões já registradas em saves antigos.
- **Restauração do Protagonista Android Clássico em 2D (`Scenes/character_body_2d.tscn`, `Scenes/MainMenu.tscn`, `Scripts/character_body_2d.gd`):**
  - Restaurado o recurso original já existente no repositório: `pastas/player/android/android_player.png` (escala `1,0×` gameplay / `4,0×` menu, `offset (0, -4)`, `hframes=4, vframes=5`) e `pastas/player/android/android_slash.png`, preservando a atribuição **CC BY 3.0** nos créditos (`Scenes/titlescream.tscn` e `ATTRIBUTION.txt`).
  - Todas as animações preservadas e ajustadas para escala 2D (`idle`, `walk`/corrida adaptativa, `jump`, `fall`, `attack`, `hurt`, `death`, dash, escudo, crescimento ancorado nos pés, portais e montaria em Kyra). Inimigos e chefes preservados integralmente.
- **Portais de Retorno nos Desafios (`Scripts/exploration/special_challenge.gd`):**
  - **Portal Inicial de Retorno (`ChallengeStartReturnPortal`)** adicionado ao lado do ponto inicial de todos os 4 desafios (sem exigir 2 saltos), permitindo desistir imediatamente e retornar à fase de origem sem recompensa indevida e preservando o progresso da campanha.
  - **Portal Final de Retorno (`ChallengeEndReturnPortal`)** adicionado ao final de todos os 4 desafios, registrando vitória e recompensa única (sem duplicação) e permitindo retornar pelo portal com restauração do contexto de origem.
- **Portais Corrigidos no Celular (`Scripts/touch_controls.gd`, `secret_portal.gd`, `challenge_portal.gd`, `explorer_npc.gd`):**
  - Interação unificada (`trigger_interaction`) para Teclado (`W`/`↑`), Gamepad (`Y`/`D-Pad ↑`) e Touchscreen (seta para cima do D-Pad **E** botão contextual discreto `ContextInteractBtn` que aparece **somente** próximo a portais/NPC — zero botão permanente extra na HUD).
- **Decisões Permanentes Consolidadas a partir da Etapa 23 (substituem conflitos anteriores):**
  1. **Não expandir a quantidade de mundos sem solicitação explícita** (preservar os 4 mundos completos, 12 fases, 4 arenas e Fase de Natal).
  2. **Priorizar jogabilidade clássica, limpa e intuitiva.**
  3. **Manter o Android clássico em 2D como protagonista oficial** (com atribuição CC BY 3.0).
  4. **Não adicionar baús novamente sem autorização explícita.**
  5. **Não adicionar blocos de poderes ou blocos de ampliação nas fases.**
  6. **Evitar plataformas flutuantes artificiais** (usar apenas terreno original e degraus naturais de 2 saltos para portais secretos/desafio).
  7. **Manter o Ancião/Exploradores atrás (à esquerda) do protagonista**, sem bloqueio nem diálogo automático.
  8. **Manter todos os portais 100% compatíveis com teclado, gamepad e touchscreen** (D-Pad `↑` + botão contextual).
  9. **Manter portais de retorno no início e no final de todos os desafios.**
  10. **Manter Kyra opcional e DESATIVADA por padrão no Menu Principal** (`MASCOTE KYRA: DESATIVADA`), com recarga reduzida (`1,2s / 3,5s`).
  11. **Preservar o ranking oficial de Rikelme Moreira `[DEMO]`** (`00:43 + 00:31 + 01:08 = 02:22`, `142000 ms`, `30/12/2026`).
- **Testes validados (`0` falhas):** `test_stage23_classic_restoration.gd` (`24/24` em **6 resoluções** = `144/144`) + **9 suítes oficiais (`Stages 16–22`)** + **8 regressões legadas críticas** (`18/18` suítes 100% PASS).
- **Pendências reais:** ativação de credenciais externas Supabase, teste em smartphone Android físico e `merge` `develop` → `main` após autorização explícita.
