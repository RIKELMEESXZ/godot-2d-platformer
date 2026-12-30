# ANDROID CAVERN — BALANCEAMENTO (`v1.25.2`)

## 1. Protagonista, Movimentação e Física dos 4 Mundos
- **Velocidade horizontal:** `150.0 px/s` (`0.78×` subaquático; até `1.28×` montado em mascote evoluído).
- **Pulo clássico + Mobilidade recuperada:** `JUMP_HEIGHT = -250.0`, `GRAVITY = 870.0`, `COYOTE_TIME = 0.10 s`, `JUMP_BUFFER = 0.10 s`, corte variável `0.60×`, **Pulo Duplo** (`1` salto aéreo extra a `0.90×`, `0.72×` no Natal), **Wall Slide** (`68 px/s`) + **Wall Jump** e **Air Dash** (`340 px/s` por `0.16 s`).
- **Gravidade por Mundo:** M1 `1.00×`, M2 Lunar `0.56×`, M3 Núcleo `1.00×`, M4 Aquático `0.24×` (`water_mode`), Natal pulo especial `2×/4×`.

## 2. Combate, Escudo e Guarda Perfeita
- **Combo de Espada (3 golpes):** janela de `0.65 s`; golpes 1 e 2 mais ágeis (`0.85×` cooldown); 3º golpe e **Golpe Carregado** (segurar `>= 0.42 s` e soltar) causam `+1` dano em inimigos comuns com arco dourado e *hit-stop* (`0.024 s`). Contra chefes, o dano mantém equilíbrio para preservar os `9 HP`.
- **Ataque Aéreo Descendente (Pogo):** acertar inimigo abaixo no ar aplica quique vertical (`-210 px/s`).
- **Escudo Frontal e Guarda Perfeita:** energia `1.60 s`, recarga `0.75/s`, *guard-break* `1.20 s`. Bloqueio comum consome `0.45`; **Guarda Perfeita** (levantar escudo até `0.22 s` antes do impacto) reduz consumo para `0.22`, aplica contra-impulso reduzido, invulnerabilidade `0.38 s` e **reflete projéteis inimigos compatíveis** (`2` dano em inimigos comuns / `1` em chefes).
- **Cooldown Global de Projéteis Inimigos:** intervalo mínimo obrigatório de **`>= 3,0 segundos`** por emissor mantido integralmente.

## 3. Vidas, Game Over e Economia Dual de Moedas
- **Vidas e Game Over por Mundo (`v1.25.2`):** `5` vidas iniciais (`MAX_LIVES = 5`). Perder `1` vida retorna ao checkpoint; perder todas as `5` vidas exibe `GAME OVER` (`2.2 s`) e reinicia automaticamente na **Fase 1 do mundo atual** (`M1 → Main.tscn`, `M2 → world2_stage1.tscn`, `M3 → world3_stage1.tscn`, `M4 → world4_stage1.tscn`) com `5` vidas, mantendo carteira permanente, compras, mundos desbloqueados, conquistas e recordes intactos.
- **Moedas da Campanha (`coins`):** `100 = +1 vida extra` (somente campanha oficial); `15` moedas ampliam o protagonista (`1.25×`, absorve 1 impacto) quando `MASCOTE: NENHUM`.
- **Carteira Permanente (`coin_wallet`):** acumula cada moeda única coletada; **nunca reseta no Game Over**; gastar na Loja nunca reduz `coins` da campanha.

## 4. Tabela de Preços da Loja (`SKINS (2D)` e `MASCOTES`)
| Categoria | Item | Preço (Carteira) | Efeito |
|---|---|---:|---|
| Skin 2D | Clássica Verde | `0` (Grátis) | 100% cosmética |
| Skin 2D | Glacial Azul | `100` | 100% cosmética |
| Skin 2D | Magmática Vermelha | `200` | 100% cosmética |
| Skin 2D | Cósmica Violeta | `300` | 100% cosmética |
| Skin 2D | Sombria | `400` | 100% cosmética |
| Skin 2D | Dourada | `500` | 100% cosmética |
| Mascote | Nenhum (Padrão) | `0` | Modo solo clássico |
| Mascote | Kyra (Raposa Espiritual) | `0` (Grátis) | Orbe `1.2s`, Super `3.5s`, Onda, Baryon/Manto, Montaria |
| Mascote | Ignis (Dragão de Fogo) | `300` | Orbes ígneos rápidos (`275 px/s`), Montaria `1.28×` |
| Mascote | Boreal (Lobo Glacial) | `400` | Orbes gélidos + lentidão `2.4 s` em inimigos comuns |
| Mascote | Astral (Dragão Cósmico) | `600` | Onda estelar ampliada (`1.15×`), Montaria salto `1.22×` |

- **Equilíbrio de Mascotes contra Chefes:** teto de `2` dano por orbe e `1` por onda em chefes (`9 HP`); Boreal não congela chefes; `15` moedas evoluem o mascote ativo (sem crescer o protagonista); Transformação Especial (pequena) e Manto (evoluída) nunca coexistem.

## 5. Balanceamento Exclusivo do Modo `CHEFE+` (`v1.25.2`)
- **Chefes Normais da Campanha (1ª batalha):** preservam **`9 HP`** (3 fases) e **zero regeneração**.
- **Modo `CHEFE+` (revanche/desafio de chefes já derrotados nos 4 mundos):**
  - **Vida Máxima Dobrada:** `9 HP → 18 HP` (`BossPlusController.HP_MULTIPLIER = 2`), com transições proporcionais de Fase 2 (`<= 67%`, `12 HP`) e Fase 3 (`<= 34%`, `6 HP`).
  - **Regeneração Gradual Condicional (Somente com Mascote Ativo):**
    - Com qualquer mascote equipado (`kyra`, `ignis`, `boreal` ou `astral`): o chefe recupera continuamente **`1 HP` a cada `10,0 s`** (`0,1 HP/s`), com progresso contínuo visível na barra da `BossHUD`, respeitando o teto de `18 HP`, pausando durante a Pausa e cessando imediatamente na derrota.
    - Jogando solo (`MASCOTE: NENHUM`): **zero regeneração (`0 HP/s`)**, garantindo equilíbrio justo para quem enfrenta `18 HP` sem companheiro.
  - **Cooldown de Projéteis:** intervalo mínimo global de `>= 3,0 s` mantido inalterado.
