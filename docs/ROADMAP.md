# ANDROID CAVERN — ROADMAP OFICIAL

**Versão atual:** `v1.24.0` (Reconstrução Controlada dos Quatro Mundos sobre a base limpa `v1.17.0`).  
**Regra permanente:** Manter exatamente **4 mundos** (12 fases + 4 arenas + Natal + 4 desafios) e **zero poluição visual** (sem baús, blocos de poderes, plataformas que desabam ou obstáculos artificiais) até nova diretriz expressa do proprietário.

---

## Histórico Consolidado

- **Etapas 1–14 (`v1.14.0`):** Base de plataforma 2D, combate, 24 cristais, áudio, cooldown global de `3,0 s`, transições, 5 vidas, chefe Senhor do Santuário (9 HP), cenários modernizados, sprites 3D e Fase Especial de Natal.
- **Etapa 15 (`v1.15.0`):** Dash Energético, trilha dinâmica por bioma, Sentinela Escudada e menu de Desafios/Conquistas.
- **Etapa 16 (`v1.16.0`):** Créditos `RK7 TTS`, versão única e isolamento de revanche.
- **Etapa 17 (`v1.17.0` — Base Oficial Restaurada):** Sistema Multimundos, Mundo 2 Lunar (`0.56×`), moedas (`100 = +1 vida`), Forma Ampliada, Escudo, Stomp, D-Pad 4 direções, Portais Secretos e Gerador Procedural.
- **Etapa 17.1 (`v1.17.1`):** Criação dos Mundos 3 (Núcleo da Terra) e 4 (Reino Aquático), pulo especial `2×/4×` no Natal e barra de comandos no menu.
- **Etapas 18–23 (`v1.18.0`–`v1.23.0` — Arquivadas em `backup/pre-restore-v1.23.0`):** Kyra, Exploração expandida com baús, Power-Ups temporários, Árvore de Habilidades/Loja e Megaatualização 2.5D.
- **Reconstrução Controlada (`v1.24.0` — Atual):**
  - Restauração fiel da base `v1.17.0` na `develop` (`d1c2ddf`).
  - Recuperação seletiva apenas dos Mundos 3 e 4 (`v1.17.1`) com física vulcânica e aquática.
  - Remoção total das 14 plataformas `CrumblingPlatform` (com pontes sólidas nos trechos sobre fossos) e ausência total de baús/blocos de poderes/barreiras/plataformas artificiais.
  - Reorganização completa dos menus `MUNDOS`, `EXPLORAÇÃO` (3 abas reais + mapa visual) e `DESAFIOS E CONQUISTAS` (4 mundos + 4 revanches + 4 desafios).
  - Portais de retorno no início e fim de todos os 4 desafios + interação mobile contextual nos portais.
  - Feedback tátil calibrado (vibração mobile persistente com agrupamento anti-excesso).
  - Ranking de demonstração Rikelme Moreira (`00:43 / 00:31 / 01:08 = 02:22`, `142000 ms`, `30/12/2026`).

---

## Próximos Passos Possíveis (Mediante Autorização)

1. **Testes em Hardware Real Android:** Validar fisicamente a resposta tátil (`navigator.vibrate`) e ergonomia do D-Pad/botão contextual em Chrome e Opera para Android.
2. **Ranking Global Compartilhado (Supabase):** Conectar credenciais públicas `DEFAULT_SUPABASE_URL` e `DEFAULT_SUPABASE_ANON_KEY` quando houver instância Supabase configurada pelo proprietário.
3. **Integração `develop -> main`:** Promover `v1.24.0` para `main` quando autorizado pelo proprietário.
4. **Polimento de Fase ou Equilíbrio:** Ajustes pontuais nos 4 mundos existentes, sem criação de 5º mundo nem sistemas complexos adicionais.
