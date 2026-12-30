# Análise Técnica — Por que o Ranking Global ainda salva apenas localmente?

**Projeto:** Android Cavern (`v1.17.0` · Godot 4.8)  
**Hospedagem atual:** GitHub Pages (`https://rikelmeesxz.github.io/godot-2d-platformer/`)

---

## 1. Diagnóstico da Causa Raiz

Hoje, ao concluir a jornada oficial (Fases 1, 2 e 3 + Senhor do Santuário), o tempo e o apelido do jogador **são salvos com sucesso**, mas **apenas no navegador/dispositivo local**. Isso acontece por dois motivos técnicos objetivos:

1. **GitHub Pages é hospedagem 100% estática:**  
   Ele serve apenas arquivos estáticos (`index.html`, `index.js`, `index.wasm`, `index.pck`). Não possui servidor de aplicação, banco de dados compartilhado nem API REST capaz de receber `POST` e gravar registros entre jogadores diferentes.
2. **Cliente HTTP configurado em modo local por padrão:**  
   Em `Scripts/ranking_client.gd`, as constantes públicas de conexão estão vazias:
   ```gdscript
   const DEFAULT_SUPABASE_URL: String = ""
   const DEFAULT_SUPABASE_ANON_KEY: String = ""
   ```
   Quando `is_configured()` retorna `false`, o `OnlineRanking` aciona automaticamente o fallback local (`user://local_ranking.json` no Desktop e `window.localStorage["android_cavern_ranking_v1"]` na Web).

> **Importante:** Por segurança e transparência, **nenhuma credencial privada ou chave `service_role` deve ser embutida no código-fonte público ou no `.pck`**, nem deve-se simular um ranking global falso via `localStorage`.

---

## 2. O que já está pronto no repositório

A infraestrutura de backend para Supabase já foi estruturada no repositório:

- **Schema SQL + índices + RLS:** `supabase/migrations/001_speedrun_ranking.sql`
- **Edge Function de envio validado:** `supabase/functions/submit-run/index.ts` (valida apelido, intervalo de tempo, conclusão das 3 fases, anti-duplicação por `run_id`, rate limit por IP/jogador)
- **Edge Function de leitura Top 100:** `supabase/functions/get-ranking/index.ts` (ordena por menor tempo total e retorna posição do jogador)
- **Cliente Godot compatível com Web/Desktop:** `Scripts/ranking_client.gd` (faz `GET` e `POST` via `HTTPRequest` com CORS e fallback local caso o dispositivo fique offline)

---

## 3. Comparação das Melhores Opções de Backend Real

| Critério | **Supabase (Recomendado)** | **Cloudflare Workers + D1** | **Firebase (Firestore + Cloud Functions)** | **API Própria (Node/Python + Postgres)** |
| :--- | :--- | :--- | :--- | :--- |
| **Custo gratuito** | Generoso (500 MB DB + 500k Edge req/mês) | Muito alto (100k req/dia + 5 GB D1) | Spark gratuito (Functions exigem plano Blaze) | Requer VPS/Render/Railway (cold start no free) |
| **Prontidão no projeto** | **Já implementado em `supabase/`** | Exige reescrever endpoints/SQL | Exige SDK/REST custom + regras Firestore | Exige criar e manter servidor completo |
| **Segurança no cliente Web** | Chave `anon` pública + RLS + Edge Function com `service_role` apenas no servidor | Zero segredo no cliente + validações no Worker | Web API key pública + Security Rules | JWT/API key + CORS manual |
| **Compatibilidade Godot 4.8 Web** | Nativa via `HTTPRequest` (HTTPS + CORS) | Nativa via `HTTPRequest` (HTTPS + CORS) | Via REST API (mais verbosa) | Nativa via `HTTPRequest` |
| **Manutenção** | Baixa (pausa após 7 dias sem uso no plano free) | Muito baixa (sem pausa automática) | Média | Alta |

### Recomendação objetiva
1. **Curto prazo (menor esforço):** Ativar o **Supabase** já pronto em `supabase/`, preenchendo apenas `DEFAULT_SUPABASE_URL` e `DEFAULT_SUPABASE_ANON_KEY` (ambas são públicas por design quando protegidas por RLS + Edge Functions).
2. **Alternativa sem pausa por inatividade:** **Cloudflare Workers + D1** (plano gratuito não hiberna e tem latência global mínima para jogadores no Brasil).

---

## 4. Passo a Passo Seguro para Ativar o Ranking Global Real (Supabase)

1. Criar uma conta/projeto gratuito em `https://supabase.com/`.
2. Executar a migração `supabase/migrations/001_speedrun_ranking.sql` no SQL Editor do projeto.
3. Configurar os segredos das Edge Functions no painel Supabase (nunca no Git): `SUPABASE_SERVICE_ROLE_KEY` e `ALLOWED_ORIGIN=https://rikelmeesxz.github.io`.
4. Publicar as duas funções:
   ```bash
   supabase functions deploy submit-run
   supabase functions deploy get-ranking
   ```
5. Inserir em `Scripts/ranking_client.gd` **apenas** a URL pública (`https://<ref>.supabase.co`) e a chave pública `anon` (nunca `service_role`).
6. Reexportar a versão Web, publicar em `gh-pages` e validar `GET /functions/v1/get-ranking` e `POST /functions/v1/submit-run` entre dois dispositivos distintos.

---

## 5. Proteções Anti-Fraude e Privacidade Recomendadas

- **Validação server-side obrigatória:** rejeitar tempos impossíveis (`< 25s` para a campanha completa de 3 fases + chefe), nomes inválidos ou execuções sem `stage_1`, `stage_2` e `stage_3`.
- **Idempotência:** chave única por `run_id` para impedir reenvio duplicado da mesma corrida.
- **Rate limiting:** limitar envios por IP e por `player_id` (ex.: máximo 5 envios por minuto).
- **Zero dados pessoais sensíveis:** armazenar apenas `player_id` (UUID aleatório local), apelido escolhido pelo jogador e tempos das fases.
