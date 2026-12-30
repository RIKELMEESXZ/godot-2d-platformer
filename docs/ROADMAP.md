# ANDROID CAVERN — ROADMAP OFICIAL DO PROJETO

**Versão atual:** `v1.23.0` | **Branch ativa:** `develop` | **Engine:** Godot 4.8  
**Classificações utilizadas:** `Validada em produção` · `Implementada` · `Parcialmente implementada` · `Em teste` · `Pendente`

---

## 1. Núcleo de Plataforma, Mundos e Chefes

| Funcionalidade | Versão | Status | Observações |
| :--- | :--- | :--- | :--- |
| Mundo 1 — Cavernas Subterrâneas (3 fases + Senhor do Santuário 9 HP) | v1.12.0–v1.14.0 | **Validada em produção** | 24 Cristais, 5 vidas, checkpoints, proporção 1:3 |
| Mundo 2 — Superfície Lunar (baixa gravidade `0,56x`, 3 fases + Guardião Orbital) | v1.17.0 | **Validada em produção** | 3 inimigos lunares 3D + 2 trilhas exclusivas |
| Mundo 3 — Núcleo da Terra (lava, gêiseres, 3 fases + Titã Magmático) | v1.17.1 | **Validada em produção** | 3 inimigos vulcânicos 3D + selo `SENHOR DO MAGMA` |
| Mundo 4 — Reino Aquático (nado `water_mode`, 3 fases + Leviatã Abissal) | v1.17.1 | **Validada em produção** | 3 inimigos aquáticos 3D + selo `MESTRE DOS ABISMOS` |
| Fase Especial de Natal (independente, pulo `2×` rápido / `4×` segurando) | v1.14.0 / v1.17.1 | **Validada em produção** | Neve, presentes, chiptune natalino |
| Geração Procedural 4-Biomas com Seed determinística | v1.17.0 / v1.17.1 | **Validada em produção** | Caverna, Lunar, Núcleo, Aquático (6 módulos) |
| Portais Secretos entre Mundos | v1.17.0 / v1.17.1 | **Validada em produção** | Preserva moedas/cristais sem afetar ranking |
| Intervalo global obrigatório ≥ 3,0s por emissor de projéteis | v1.10.0+ | **Validada em produção** | Verificado em fases, chefes e `time_scale` |

## 2. Kyra, Evolução, Power-Ups e Progressão RPG-Lite

| Funcionalidade | Versão | Status | Observações |
| :--- | :--- | :--- | :--- |
| Kyra — Raposa Espiritual de 9 Caudas (4 formas 3D→2D, 10 SFX, HUD, 12 botões touch) | v1.18.0 | **Validada em produção** | Mascote, Baryon, Montaria, Manto de Chakra |
| Evolução natural por moedas (solo `25M/50M`; Kyra `15M` quando ativada) — sem blocos artificiais nas fases | v1.20.0–v1.23.0 | **Validada em produção** | Blocos/pickups/baús removidos na v1.23.0; sistemas internos e Loja preservados |
| Restauração Clássica 2D (Android 2D, limpeza de baús/blocos/plataformas, portais mobile + início/fim nos desafios) | v1.23.0 | **Validada em produção** | 8 baús, 28 blocos/pickups e 16 plataformas artificiais removidos; 4 mundos preservados |
| 6 Power-Ups coletáveis originais (máx. 2 buffs simultâneos) | v1.20.0 | **Validada em produção** | Núcleo, Proteção, Velocidade, Salto, Força, Essência da Kyra |
| Combo 5x de moedas, Blocos Destrutíveis e Portões de Evolução | v1.20.0 | **Validada em produção** | Integrado aos 4 mundos e missões |
| Sistema de Exploração (8 segredos, 8 baús 4 tiers, 8 relíquias, 12 missões, 4 NPCs, 4 desafios) | v1.19.0–v1.20.0 | **Validada em produção** | Diário de Exploração + persistência independente |
| Árvore de Habilidades (16 habilidades em 4 categorias: Mobilidade, Espada, Escudo, Kyra) | v1.21.0 | **Implementada** | Salto duplo, wall-jump, combo 3 hits, pogo, defesa perfeita |
| Sistema de XP e Níveis (Herói 1..50 + Kyra 1..50 + anti-farming) | v1.21.0 | **Implementada** | Concede SP e Gemas de Expedição |
| Equipamentos e Inventário (12 itens, 6 slots, 4 raridades, recompensas dos 4 mundos) | v1.21.0 | **Implementada** | Persistente em `progression_v1.json` |
| Loja Interna de Recompensas (Gemas de Expedição, sem dinheiro real, sem conflito com moedas) | v1.21.0 | **Implementada** | Equipamentos, power-ups, elixir, tomos SP e cosméticos |
| Modos de Dificuldade (`Explorador`, `Normal`, `Veterano`) | v1.21.0 | **Implementada** | Altera velocidade inimiga, escudo, invuln, XP e gemas |

## 3. Ranking, Infraestrutura e Pendências Reais

| Funcionalidade | Versão | Status | Observações |
| :--- | :--- | :--- | :--- |
| Megaatualização 2.5D (sombras de contato, raios volumétricos, áudio ambiente, câmera suave, hitstop, gamepad e 7 correções) | v1.22.0 | **Validada em produção** | Zero X na entrada, NPCs atrás do spawn, portais em 2 saltos, BossHUD & OptionsMenu sem sobreposição |
| Correção definitiva do tempo zerado + Ranking demo `Rikelme Moreira [DEMO]` (`00:43 + 00:31 + 01:08 = 02:22.000`, `30/12/2026`) | v1.20.0–v1.22.0 | **Validada em produção** | Soma automática das fases + migração sem duplicação + rejeição estrita de `<= 0` |
| Ranking multi-categoria v2 (Campanha, Competitivo, Mundos, Chefes, Seeds, Dificuldade + Fila Offline) | v1.21.0 | **Implementada** | Schema SQL `002_global_ranking_v2.sql` pronto |
| Ativação de servidor externo Supabase (ranking global multi-dispositivo ao vivo) | — | **Pendente** | Aguardando URL pública e chave `anon` do projeto Supabase |
| Validação em aparelho Android físico (além de emulação desktop/mobile Web) | — | **Pendente** | Validado em Godot 4.8 e viewports Web emulados |
| Integração (`merge`) de `develop` → `main` | — | **Pendente** | Aguardando autorização explícita do autor |
