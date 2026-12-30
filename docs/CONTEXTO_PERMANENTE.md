# ANDROID CAVERN — CONTEXTO PERMANENTE DO PROJETO

**Documento oficial de memória e regras permanentes do projeto.**  
**Última atualização:** 30/12/2026 — Versão **`v1.25.3`** (Menu Secreto do Desenvolvedor Simplificado por hash SHA-256 + Modernização da Página Oficial no GitHub e distribuição permanente `Android_Cavern.apk`).

- **Engine:** Godot 4.8 (GDScript, GL Compatibility Web + Desktop)
- **Desenvolvedores:** `RK7 TTS & MR. MAGOO`
- **Repositório:** https://github.com/RIKELMEESXZ/godot-2d-platformer/
- **Jogo publicado:** https://rikelmeesxz.github.io/godot-2d-platformer/
- **Branch de desenvolvimento:** `develop`
- **Branch de backup completo (v1.18.0–v1.23.0):** `backup/pre-restore-v1.23.0` (`31bcc17`)
- **Base oficial restaurada:** Tag `v1.17.0` (`1c6eab3ef132caa4230d9ccae6c67d4624d2b654`), commit `d1c2ddf`
- **Arquivo histórico:** `docs/historico_v1.23.0/`

---

## 1. REGRAS PERMANENTES OBRIGATÓRIAS

1. **Limite de 4 Mundos:** O jogo permanece com **exatamente quatro mundos** (12 fases principais + 4 arenas de chefes + Fase Especial de Natal + 4 desafios opcionais + Procedural). Não criar um quinto mundo sem autorização expressa.
2. **Regra Permanente de Cenário Limpo:** Proibido adicionar blocos que explodem/desabam, baús, blocos de poderes, blocos de ampliação, plataformas artificiais suspensas, pedestais de energia (`spirit_energy_node`), barreiras artificiais, árvores de habilidades ou moedas extras/microtransações.
3. **Identidade Visual Permanente do Protagonista (2D Clássico):** O protagonista utiliza exclusivamente o **Android clássico em 2D** (`pastas/player/android/android_player.png` + `android_slash.png`, CC BY 3.0), com suporte às **6 skins cosméticas 2D** via shader de paleta plana (`android_skin_2d.gdshader`). Zero renderização 3D no protagonista.
4. **Mascotes Opcionais (Padrão `NENHUM`):** Mascotes (`kyra`, `ignis`, `boreal`, `astral`) são 100% opcionais e começam desativados (`selected_mascot_id = "none"`). Kyra é gratuita e desbloqueada; desativar mascotes oculta HUD espiritual e botões touch sem apagar desbloqueios.
5. **Regra Oficial de Game Over por Mundo (`v1.25.2`):** `5` vidas iniciais; perder `1` vida retorna ao checkpoint; perder todas as `5` vidas exibe `GAME OVER` e **reinicia automaticamente na Fase 1 do MUNDO ATUAL** com `5` vidas (Mundo 1 → `Main.tscn`, Mundo 2 → `world2_stage1.tscn`, Mundo 3 → `world3_stage1.tscn`, Mundo 4 → `world4_stage1.tscn`), preservando integralmente a carteira permanente, skins, mascotes comprados, mundos desbloqueados, conquistas e recordes. Tentativas com Game Over nunca entram no ranking; Treino/Revanche/Natal permanecem isolados.
6. **Loja Exclusiva com Moedas do Jogo (2 Abas):** Apenas `SKINS (2D)` e `MASCOTES`, comprados exclusivamente com a **Carteira Permanente** (`coin_wallet`), sem afetar a recuperação de vida a cada `100` moedas da campanha.
7. **Regras de Git e Honestidade Técnica:** Trabalhar em `develop`; nunca modificar `main`, `original`, `backup/pre-restore-v1.23.0` nem tags; nunca usar `push --force`; nunca declarar testes em hardware físico Android sem aparelho real.

---

## 2. FUNCIONALIDADES ATUALMENTE DISPONÍVEIS (`v1.25.3`)

### Estrutura dos 4 Mundos (12 Fases + 4 Arenas)
| Mundo | Cor Temática | Fases | Chefe (9 HP, 3 fases) | Física Especial |
|---|---|---|---|---|
| **Mundo 1 — Cavernas Subterrâneas** | Azul (`#38bdf8`) | 1-1 Caverna Azul, 1-2 Gruta Carmesim, 1-3 Profundezas | Senhor do Santuário | Padrão (`1.0×`) |
| **Mundo 2 — Superfície Lunar** | Violeta (`#c084fc`) | 2-1 Crateras da Lua, 2-2 Plataformas Orbitais, 2-3 Cidadela Estelar | Guardião Orbital | Baixa gravidade (`0.56×`) |
| **Mundo 3 — Núcleo da Terra** | Laranja (`#f97316`) | 3-1 Cavernas de Lava, 3-2 Forja Vulcânica, 3-3 Coração Magmático | Titã Magmático | Gêiseres e lava (`1.0×`) |
| **Mundo 4 — Reino Aquático** | Ciano (`#06b6d4`) | 4-1 Recife Submerso, 4-2 Ruínas Afundadas, 4-3 Fossa Abissal | Leviatã Abissal | Nado livre e mergulho (`0.24×`) |

### Sistemas Ativos e Origens Recuperadas do Git
- **Economia Dual + Carteira Permanente (`ProgressManager`):** `coins` (campanha, `100 = +1 vida`) separado de `coin_wallet` (permanente, salvo em `player_profile.json` + Web `localStorage`, nunca zerado no Game Over).
- **Loja de Personalização (`Scenes/shop_menu.tscn`, `Scripts/customization_catalog.gd`):** 6 skins clássicas 2D (`classic_green` `0`, `glacial_blue` `100`, `magmatic_red` `200`, `cosmic_violet` `300`, `shadow_dark` `400`, `golden_royal` `500`) e 4 mascotes (`kyra` `0`, `ignis` `300`, `boreal` `400`, `astral` `600`) + opção `NENHUM`.
- **Mascote Kyra + Arquitetura Reutilizável de 4 Mascotes (`Scripts/kyra/*`):** Recuperada seletivamente de `backup/pre-restore-v1.23.0` (commits originais `a8c2385`, `70c02ab`, `2297688`), sem `spirit_energy_node`, alimentada por energia natural + moedas + cristais, com cooldowns `1.2s` normal / `3.5s` carregado, evolução em `15` moedas, montaria, manto (exclusivo da evoluída) e modo especial da forma pequena (exclusivo antes da evolução), além de lentidão glacial do Boreal e onda luminosa do Astral.
- **Movimentação, Combate e Gamepad (`Scripts/character_body_2d.gd`, `Scripts/combat_vfx.gd`, `project.godot`):** Recuperados de `backup/pre-restore-v1.23.0` (`f968b48` / `31bcc17`): Pulo Duplo, Wall Slide/Wall Jump, Air Dash, Combo 3 golpes, Golpe Carregado, Pogo aéreo, Guarda Perfeita com reflexão de projéteis (`Scripts/bullet.gd`), hit-stop, arcos de espada, SFX de passos/aterrissagem/combo e suporte completo a Gamepad.
- **Novos Créditos (`Scenes/titlescream.tscn`):** `A REALIDADE DOS DESENVOLVEDORES` (`RK7 TTS & MR. MAGOO`, versão dinâmica `v1.25.0`, barra vermelha decorativa de sanidade mental `2%` e aviso CC BY 3.0).
- **Polimento e Estabilidade (`v1.25.1`):** aceleração/desaceleração refinadas, tolerância de quina no teto, *wall-jump coyote* (`0.09s`), parada segura de Dash na parede, sombra suave de contato 2D no protagonista e mascotes, `recover_to_player()` anti-travamento de mascotes em respawn/portais, paridade completa de escudo/manto/forma ampliada nos Mundos 3 e 4, transições temáticas dos 4 mundos, halo em portais secretos, glow ambiental de lava/água, HUD com contraste reforçado (`CoinPill`), eliminação de alocações repetidas por frame em HUDs e limites otimizados de partículas/SFX para dispositivos móveis.
- **Correções Nativas e Evoluções (`v1.25.2`):**
  - **Botão Voltar Nativo Android:** `SceneTree.quit_on_go_back = false` + roteamento dedicado por tela (`ProgressManager.handle_android_back_request()`): pausa/retoma em gameplay, volta ao menu anterior em submenus, ignora durante transições e abre confirmação `DESEJA SAIR DO JOGO?` (`SIM`/`NÃO`) no Menu Principal salvando os dados antes de sair.
  - **D-Pad 8 Direções Estilo Console (`Scripts/dpad_8way.gd`):** zona morta central, detecção angular em 8 setores (incluindo diagonais com 2 eixos simultâneos), arrasto suave sem levantar o dedo, liberação imediata (anti-travamento), multitouch completo e separação definitiva entre `Cima` no D-Pad e o botão dedicado de `Pulo` em terra (`water_mode` preserva nado para cima).
  - **Menu Secreto do Desenvolvedor (Créditos — `v1.25.3`):** oculto dos jogadores comuns e aberto por `7` toques consecutivos sobre a versão (`VersionValue`); aceita senha fixa do desenvolvedor validada **100% offline via hash SHA-256 com salt** (sem senha em texto puro no repositório), concedendo **uso único de `+5.000` moedas** na carteira permanente por perfil (`dev_grant_redeemed` em `player_profile.json` + Web `localStorage`), sem interferir no ranking, vidas ou campanha.
  - **Balanceamento `CHEFE+` (`Scripts/boss_plus_controller.gd`):** exclusivamente em `CHEFE+`, dobra a vida dos 4 chefes (`9 → 18 HP`) e ativa regeneração gradual contínua (`1 HP` a cada `10s`) **apenas quando houver mascote ativo** (Kyra, Ignis, Boreal ou Astral); `0` regeneração jogando solo (`MASCOTE: NENHUM`); chefes normais da campanha seguem com `9 HP`.
  - **Ranking (`Scripts/ranking_client.gd`, `Scripts/ranking.gd`):** remoção do rótulo visual `[DEMO]` (metadado interno mantido), preservação de **Rikelme Moreira** (`02:22.000` — `00:43.0 / 00:31.0 / 01:08.0`) e inclusão de **Mr. Magoo** (`02:22.500` — `00:43.0 / 00:31.0 / 01:08.5`, `500 ms` atrás), mantendo ordenação dinâmica e exibição clara de milissegundos.
  - **Novo Conjunto de Ícones Android (`pastas/ui/icons/`):** clássico `192×192`, adaptativo foreground/background `432×432`, monocromático Android 13+ `432×432` e Play Store `512×512`.
  - **Apresentação Oficial no GitHub e Web (`docs/images/` + `web/index_shell.html`):** banner horizontal oficial (`banner_official.png`), Social Preview (`social_preview.png`), galeria real atualizada dos 4 mundos + 4 arenas + Natal + 6 skins + 4 mascotes + D-Pad 8 direções, link permanente `releases/latest/download/Android_Cavern.apk` na Release mais recente e botão discreto de download APK na página Web (sem sobrepor canvas ou controles).
- **Preservação Integral:** Fase Especial de Natal (`2×/4×`), 4 Desafios com Portais de Retorno, Exploração, Vibração Mobile calibrada e cooldown global `>= 3.0s` de projéteis inimigos.
