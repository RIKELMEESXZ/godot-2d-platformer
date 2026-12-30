# ANDROID CAVERN — BALANCEAMENTO (`v1.24.1`)

## 1. Protagonista e Física dos 4 Mundos
- **Velocidade horizontal:** `150.0 px/s` (`0.78×` em modo subaquático).
- **Pulo clássico:** `JUMP_HEIGHT = -250.0`, `GRAVITY = 870.0`, `COYOTE_TIME = 0.10 s`, `JUMP_BUFFER = 0.10 s`, corte variável `0.60×`.
- **Gravidade por Mundo:**
  - Mundo 1 (Cavernas Subterrâneas): `1.00×`
  - Mundo 2 (Superfície Lunar): `0.56×`
  - Mundo 3 (Núcleo da Terra): `1.00×` (gêiseres periódicos e lava)
  - Mundo 4 (Reino Aquático): `0.24×` com nado livre (`water_mode = true`)
  - Fase Especial de Natal: pulo especial `2×` (toque rápido) até `~4×` (segurar).

## 2. Combate, Vidas, Economia e Crescimento
- **Vidas iniciais:** `5` (`MAX_LIVES = 5`).
- **Moedas:** `100 moedas = +1 vida extra` (preservando sobra; desativado em Treino/Revanche).
- **Crescimento natural por moedas:** ao atingir `15` moedas na fase (`COINS_FOR_GROWTH`), o protagonista Android clássico em 2D cresce `1,25×` com ajuste de offset vertical (`-4.0 -> -5.0`, mantendo os pés alinhados ao chão e colisão `7×7` intacta), checagem de segurança de teto (`test_move`) e absorção de `1` impacto sem descontar vida. Não depende de blocos de ampliação.
- **Cristais Energéticos:** `24` na campanha do Mundo 1 (`8` por fase); a partir de `4` cristais habilita Sobrecarga de Dash e reduz o cooldown do Dash (`0.85 s` até `0.55 s`).
- **Escudo Frontal:** energia máxima `1.60 s`, recarga `0.75/s`, bloqueio consome `0.45` e *guard-break* de `1.20 s` (nunca invulnerável permanentemente).
- **Stomp (Pulo sobre Inimigos):** causa `1` dano + quique (`-215 px/s`) em inimigos pisáveis; bloqueado em inimigos blindados e chefes.
- **Cooldown Global de Projéteis:** intervalo mínimo obrigatório de **`>= 3,0 segundos`** por emissor em todas as fases e arenas.

## 3. Chefes das 4 Arenas
| Arena | Chefe | HP Total | Fases | Selo |
|---|---|---:|---:|---|
| Mundo 1 | Senhor do Santuário | 9 | 3 | Lenda do Santuário |
| Mundo 2 | Guardião Orbital | 9 | 3 | Conquistador Lunar |
| Mundo 3 | Titã Magmático | 9 | 3 | Senhor do Magma |
| Mundo 4 | Leviatã Abissal | 9 | 3 | Mestre dos Abismos |

## 4. Calibração de Feedback Tátil (Vibração Mobile)
- **Janela de agrupamento (anti-excesso):** `45 ms` (eventos de maior prioridade sobrepõem pulsos menores; caminhada/corrida nunca vibra).
- **Durações calibradas:** Menu `10 ms`, Moeda `10 ms`, Pulo `15 ms`, Espada `20 ms`, Dash `20 ms`, Escudo `25 ms`, Acertar Chefe `30 ms`, Receber Dano `50 ms`, Derrotar Chefe `[40, 50, 60, 50, 90]`.

## 5. Desafios Opcionais e Recompensas Únicas
- **4 Desafios (1 por mundo):** recompensa concedida **uma única vez** na primeira conclusão (`25–40 moedas`; Desafio 4 concede `+1 vida extra` na 1ª vitória). Sair pelo portal inicial nunca concede recompensa.
