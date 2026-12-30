# ANDROID CAVERN — CONTEXTO PERMANENTE DO PROJETO

**Documento oficial de memória e regras permanentes do projeto.**  
**Última atualização:** 30/12/2026 — Versão **`v1.24.1`** (Restauração Definitiva do Protagonista Android Clássico em 2D sobre a Reconstrução Controlada dos Quatro Mundos `v1.24.0`).

- **Engine:** Godot 4.8 (GDScript, GL Compatibility Web + Desktop)
- **Desenvolvedor:** `RK7 TTS`
- **Repositório:** https://github.com/RIKELMEESXZ/godot-2d-platformer/
- **Jogo publicado:** https://rikelmeesxz.github.io/godot-2d-platformer/
- **Branch de desenvolvimento:** `develop`
- **Branch de backup completo (v1.18.0–v1.23.0):** `backup/pre-restore-v1.23.0` (`31bcc17`)
- **Base oficial restaurada:** Tag `v1.17.0` (`1c6eab3ef132caa4230d9ccae6c67d4624d2b654`), commit de restauração `d1c2ddf`
- **Arquivo histórico de ideias anteriores:** `docs/historico_v1.23.0/`

---

## 1. REGRAS PERMANENTES OBRIGATÓRIAS

1. **Limite de 4 Mundos:** O jogo deverá permanecer com **exatamente quatro mundos** (12 fases principais + 4 arenas de chefes + Fase Especial de Natal + 4 desafios opcionais) até nova autorização expressa do proprietário. Não criar um quinto mundo.
2. **Regra Permanente de Cenário Limpo:** É **expressamente proibido** adicionar blocos que explodem/desabam, baús, blocos de poderes, blocos de ampliação, plataformas artificiais suspensas, novas moedas especiais, sistemas de inventário, árvores de habilidades, novos NPCs, mascotes, barreiras artificiais ou novos sistemas complexos sem necessidade comprovada e autorização expressa do proprietário.
3. **Identidade Visual Permanente do Protagonista (Decisão Definitiva `v1.24.1`):** **O protagonista do Android Cavern deverá utilizar o visual clássico do Android em 2D (`pastas/player/android/android_player.png` + `android_slash.png`, CC BY 3.0), sem renderização tridimensional. Qualquer alteração futura dessa identidade visual dependerá de autorização expressa do proprietário.** Inimigos e chefes permanecem preservados em sua aparência atual.
4. **Regras de Git:** Trabalhar sempre em `develop`; nunca modificar `main` ou `original`; nunca sobrescrever `backup/pre-restore-v1.23.0` nem tags/Releases existentes; nunca usar `git push --force`; usar Conventional Commits separados.
5. **Honestidade Técnica:** Nunca declarar testes em hardware físico Android (ex.: vibração física ou teclado virtual físico) sem executar em aparelho real. Separar sempre validação automatizada Godot / emulação Web de testes em hardware real.

---

## 2. FUNCIONALIDADES ATUALMENTE DISPONÍVEIS (`v1.24.1`)

### Estrutura dos 4 Mundos (12 Fases + 4 Arenas)
| Mundo | Cor Temática | Fases | Chefe (9 HP, 3 fases) | Física Especial |
|---|---|---|---|---|
| **Mundo 1 — Cavernas Subterrâneas** | Azul (`#38bdf8`) | 1-1 Caverna Azul, 1-2 Gruta Carmesim, 1-3 Profundezas | Senhor do Santuário | Padrão (`1.0×`) |
| **Mundo 2 — Superfície Lunar** | Violeta (`#c084fc`) | 2-1 Crateras da Lua, 2-2 Plataformas Orbitais, 2-3 Cidadela Estelar | Guardião Orbital | Baixa gravidade (`0.56×`) |
| **Mundo 3 — Núcleo da Terra** | Laranja (`#f97316`) | 3-1 Cavernas de Lava, 3-2 Forja Vulcânica, 3-3 Coração Magmático | Titã Magmático | Gêiseres e lava (`1.0×`) |
| **Mundo 4 — Reino Aquático** | Ciano (`#06b6d4`) | 4-1 Recife Submerso, 4-2 Ruínas Afundadas, 4-3 Fossa Abissal | Leviatã Abissal | Nado livre e mergulho (`0.24×`) |

### Conteúdo Complementar e Mecânicas Ativas
- **Jogabilidade Clássica:** Corrida, pulo variável, espada, escudo frontal com energia finita, Dash Energético (cooldown escalado pelos cristais), pisar em inimigos (*stomp*), 5 vidas iniciais, checkpoints, 24 Cristais Energéticos, moedas douradas (`100 moedas = +1 vida extra`), Forma Ampliada por moedas (`1,25×`, absorve 1 impacto sem descontar vida) e cooldown global obrigatório de `>= 3,0 s` por emissor de projéteis.
- **Fase Especial de Natal (`stage_christmas.tscn`):** Independente da campanha e do ranking, com neve, 6 presentes, música chiptune natalina e pulo especial `2×/4×`.
- **Fases Procedurais com Seed (`procedural_stage.tscn`):** Disponível nos 4 biomas (Caverna, Lunar, Núcleo e Aquático).
- **Menus Reorganizados:**
  - `MainMenu`: barra de comandos na parte inferior (Teclado + Celular) e acesso direto a `JOGAR`, `MUNDOS`, `FASE DE NATAL`, `DESAFIOS`, `EXPLORAÇÃO`, `RANKING`, `OPÇÕES`, `CRÉDITOS`.
  - `MUNDOS` (`world_select.tscn`): 4 cards temáticos com nome, chefe, status de desbloqueio e progresso real.
  - `EXPLORAÇÃO` (`exploration_journal.tscn`): 3 abas sincronizadas com dados reais — `MISSÕES (10)`, `RELÍQUIAS (X/4)` e `MAPA E DESAFIOS (4)` com mapa visual conectando `M1 -- M2 -- M3 -- M4` e portais reais (`1-1 A 2-1 | 2-3 A 3-1 | 3-1 A 4-1 | 4-1 A 1-1`).
  - `DESAFIOS E CONQUISTAS` (`stage_select.tscn`): seletor de 4 mundos (`M1..M4`) com 3 fases de treino, Revanche dos 4 chefes, Desafio Especial do mundo e conquistas com isolamento total do save/ranking oficial.
  - `CRÉDITOS` (`titlescream.tscn`): `RK7 TTS`, versão oficial única `v1.24.1`, colaboradores em branco e atribuição CC BY 3.0.
- **Portais e Desafios:**
  - 5 portais secretos em áreas naturalmente elevadas das fases, com interação intencional (teclado `W`/`↑`, D-Pad `↑` e botão contextual discreto `PORTAL` apenas quando próximo).
  - 4 Desafios Especiais opcionais (1 por mundo), todos jogáveis solo e equipados com **Portal de Retorno Inicial** (`ChallengeStartReturnPortal`) e **Portal de Retorno Final** (`ChallengeEndReturnPortal`), retornando ao menu ou à posição segura de origem na campanha.
- **Feedback Tátil (Vibração Mobile):**
  - Opção persistente `VIBRAÇÃO (MOBILE): ATIVADA / DESATIVADA` em `OPÇÕES`, com durações calibradas (`10–50 ms` + padrão comemorativo ao derrotar chefes), agrupamento anti-excesso (`45 ms`), suporte nativo Android (`Input.vibrate_handheld`) e Web (`navigator.vibrate`), sem erros em Desktop ou navegadores sem suporte.
- **Ranking e Persistência:**
  - Registro manual de demonstração preservado para **Rikelme Moreira**: Fase 1 `00:43`, Fase 2 `00:31`, Fase 3 `01:08`, Total `02:22.000` (`142000 ms` calculado automaticamente), Data `30/12/2026`, marcado `[DEMO]`, sem duplicação e sem apagar outros jogadores.

---

## 3. CLASSIFICAÇÃO HISTÓRICA DE FUNCIONALIDADES

### Removidas (Proibidas sem autorização)
- `crumbling_platform.tscn` / `crumbling_platform.gd` (todas as 14 instâncias de blocos que explodiam/desabavam nos Mundos 1–3 removidas; trechos sobre fossos substituídos por pontes sólidas integradas ao terreno).
- Todos os 8 baús (`treasure_chest.gd`), 28 blocos/pickups de power-ups e portais de evolução (`powerup_spawner.gd`, `destructible_reward_block.gd`, `evolution_gate.gd`), barreiras espirituais (`spirit_barrier.gd`) e plataformas artificiais suspensas (`NaturalRockLedge_*`, `EvoLedge_*`).

### Arquivadas (Preservadas em `backup/pre-restore-v1.23.0` e `docs/historico_v1.23.0/`)
- Mascote espiritual Kyra (raposa de nove caudas, energia natural, evolução, montaria, manto e Bombas Bijuu — v1.18.0 / v1.22.0).
- Árvore de Habilidades, XP/Níveis, Inventário, Loja de Melhorias e Ranking v2 com fila (v1.21.0).
- Refatoração gráfica 2.5D e protagonista 2D alternativo da Etapa 23 (v1.22.0 / v1.23.0).

### Ideias para Eventual Recuperação Futura (Somente sob pedido do proprietário)
- Backend externo Supabase para ranking global multi-dispositivo (credenciais públicas externas).
- Suporte opcional a Gamepad ou novos desafios temáticos dentro dos 4 mundos existentes.
- Eventual retorno seletivo e simplificado de mecânicas arquivadas, sempre preservando os cenários limpos.
