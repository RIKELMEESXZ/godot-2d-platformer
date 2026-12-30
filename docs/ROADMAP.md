# ANDROID CAVERN — ROADMAP OFICIAL

**Versão atual:** `v1.25.0` (Etapa 25 — Recuperação de Funcionalidades, Mascotes Opcionais, Skins 2D, Loja, Novo Game Over e Novos Créditos).  
**Desenvolvedores:** `RK7 TTS & MR. MAGOO`  
**Regras permanentes:** Manter exatamente **4 mundos**, **protagonista Android clássico em 2D** (com skins cosméticas 2D), **mascotes 100% opcionais** (`NENHUM` padrão), **loja somente com moedas do jogo** e **cenários limpos** (zero baús, blocos de poderes, blocos que desabam ou pedestais).

---

## Histórico Consolidado

- **Etapas 1–17.1 (`v1.14.0`–`v1.17.1`):** Base 2D, combate, 24 cristais, 5 vidas, 4 mundos completos (Subterrâneo, Lunar, Núcleo, Aquático), 4 chefes (9 HP), Natal (`2×/4×`), Procedural e D-Pad mobile.
- **Etapas 18–23 (`v1.18.0`–`v1.23.0` — Arquivadas em `backup/pre-restore-v1.23.0`):** Sistemas históricos utilizados como fonte de recuperação seletiva.
- **Etapa 24 (`v1.24.0`–`v1.24.1`):** Restauração da base limpa `v1.17.0` + Mundos 3 e 4, remoção total de poluição de fase, vibração mobile, portais de retorno e restauração definitiva do Android clássico em 2D.
- **Etapa 25 (`v1.25.0` — Atual):**
  - **Game Over clássico:** perda de todas as 5 vidas reinicia automaticamente a campanha na Fase 1 — Caverna Azul (`Main.tscn`), preservando carteira permanente, loja, conquistas e recordes.
  - **Carteira Permanente de Moedas:** contadores independentes de campanha (`100 = +1 vida`) e carteira permanente (loja).
  - **Loja de Personalização (2 abas: `SKINS (2D)` e `MASCOTES`):** 6 skins clássicas 2D + `NENHUM` + 4 mascotes (`kyra` gratuita, `ignis`, `boreal` e `astral`).
  - **Recuperação seletiva do Git (`backup/pre-restore-v1.23.0`):** Kyra opcional (sem pedestais), Pulo Duplo, Wall Slide/Jump, Air Dash, Combo 3x, Golpe Carregado, Pogo, Guarda Perfeita com reflexão de projéteis, VFX/SFX/hit-stop e suporte completo a Gamepad.
  - **Novos Créditos Humorísticos:** `A REALIDADE DOS DESENVOLVEDORES` (`RK7 TTS & MR. MAGOO`, `v1.25.0`, barra vermelha de sanidade `2%` e CC BY 3.0).

---

## Próximos Passos Possíveis (Mediante Autorização)

1. **Testes em Hardware Real Android:** Validar fisicamente resposta tátil, Gamepad Bluetooth e botões touch em Chrome/Opera Android.
2. **Ranking Global Compartilhado (Supabase):** Conectar credenciais públicas externas quando configuradas pelo proprietário.
3. **Promoção `develop -> main`:** Integrar `v1.25.0` à branch `main` mediante autorização expressa.
