# Backend Supabase — Ranking Global (Android Cavern)

Esta pasta contém toda a infraestrutura server-side do ranking online de speedrun do **Android Cavern**, projetada para rodar no **Supabase** (PostgreSQL + RLS + Edge Functions).

## Arquitetura

- `migrations/001_speedrun_ranking.sql`:
  - `speedrun_runs`: histórico auditável de todas as jornadas concluídas (chave única `run_id` para idempotência contra envios duplicados).
  - `speedrun_leaderboard`: classificação global com 1 registro por `player_id` preservando sempre o **melhor tempo válido**.
  - `speedrun_rate_limits`: controle de taxa de submissões por jogador e IP.
  - Políticas **RLS**: `anon` possui somente `SELECT` em `speedrun_leaderboard`; toda escrita ocorre apenas no servidor via `service_role`.
- `functions/submit-run/index.ts`: valida `run_id`, `player_id`, `nickname` (`3..16` chars `[A-Za-z0-9_]`), tempo mínimo/máximo (`15s..24h`), conclusão obrigatória das 3 fases (`stage_1`, `stage_2`, `stage_3`), aplica rate-limit e grava atomicamente via `submit_verified_speedrun`.
- `functions/get-ranking/index.ts`: retorna os **100 melhores tempos** em ordem crescente e, opcionalmente, a colocação individual de um `player_id`.

## Como Conectar ao Projeto Supabase

1. Crie um projeto gratuito em [supabase.com](https://supabase.com/).
2. Aplique a migração SQL (`migrations/001_speedrun_ranking.sql`) pelo **SQL Editor** do painel Supabase ou via CLI (`supabase db push`).
3. Faça o deploy das duas Edge Functions (`submit-run` e `get-ranking`) com verificação JWT pública (`--no-verify-jwt`, pois jogadores não possuem conta):
   ```bash
   supabase functions deploy submit-run --no-verify-jwt
   supabase functions deploy get-ranking --no-verify-jwt
   ```
4. No painel do Supabase (`Project Settings → API`), copie **somente**:
   - **Project URL** (`https://<project-ref>.supabase.co`)
   - **Publishable / anon public key** (NUNCA copie a chave `service_role`!)
5. Configure esses dois valores públicos em `Scripts/ranking_client.gd` (`DEFAULT_SUPABASE_URL` e `DEFAULT_SUPABASE_ANON_KEY`).

## Limitações de Segurança (Cliente Web)

Como o jogo executa no navegador do jogador, qualquer requisição enviada pelo cliente pode ser inspecionada ou forjada por usuários avançados. As medidas implementadas (validação de esquema, tempo mínimo plausível, exigência das 3 fases, idempotência por `run_id`, RLS sem escrita direta pelo cliente e rate-limiting) reduzem abuso e envios corrompidos, mas não tornam um ranking client-side totalmente inviolável sem simulação server-side de replay.
