-- ============================================================================
-- Android Cavern — Global Speedrun Ranking Schema (Supabase / PostgreSQL)
-- ============================================================================
-- Segurança:
-- - Leitura pública somente da tabela agregada `speedrun_leaderboard` (Top 100).
-- - Nenhuma permissão de INSERT/UPDATE/DELETE para a role pública `anon`.
-- - Toda gravação ocorre exclusivamente via Edge Function (`submit-run`) com
--   validação server-side, rate limit e função SECURITY DEFINER.
-- ============================================================================

CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Histórico completo de submissões válidas (auditoria e idempotência)
CREATE TABLE IF NOT EXISTS public.speedrun_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    run_id TEXT NOT NULL UNIQUE,
    player_id TEXT NOT NULL,
    nickname TEXT NOT NULL,
    completion_time_ms INTEGER NOT NULL,
    completed_stages TEXT[] NOT NULL,
    completed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    game_version TEXT NOT NULL,
    verified BOOLEAN NOT NULL DEFAULT FALSE,

    CONSTRAINT chk_run_id_len CHECK (char_length(run_id) BETWEEN 8 AND 64),
    CONSTRAINT chk_player_id_len CHECK (char_length(player_id) BETWEEN 8 AND 64),
    CONSTRAINT chk_nickname_format CHECK (
        char_length(nickname) BETWEEN 3 AND 16
        AND nickname ~ '^[A-Za-z0-9_]+$'
    ),
    CONSTRAINT chk_time_bounds CHECK (
        completion_time_ms BETWEEN 15000 AND 86400000
    ),
    CONSTRAINT chk_all_stages_completed CHECK (
        completed_stages @> ARRAY['stage_1', 'stage_2', 'stage_3']::TEXT[]
    ),
    CONSTRAINT chk_game_version_len CHECK (char_length(game_version) BETWEEN 1 AND 32)
);

-- 2. Classificação global principal (1 linha por jogador = melhor tempo válido)
CREATE TABLE IF NOT EXISTS public.speedrun_leaderboard (
    player_id TEXT PRIMARY KEY,
    best_run_id UUID REFERENCES public.speedrun_runs(id) ON DELETE SET NULL,
    nickname TEXT NOT NULL,
    completion_time_ms INTEGER NOT NULL,
    completed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    game_version TEXT NOT NULL,
    verified BOOLEAN NOT NULL DEFAULT FALSE,
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT chk_lb_nickname_format CHECK (
        char_length(nickname) BETWEEN 3 AND 16
        AND nickname ~ '^[A-Za-z0-9_]+$'
    ),
    CONSTRAINT chk_lb_time_bounds CHECK (
        completion_time_ms BETWEEN 15000 AND 86400000
    )
);

CREATE INDEX IF NOT EXISTS idx_speedrun_leaderboard_rank
    ON public.speedrun_leaderboard (completion_time_ms ASC, completed_at ASC);

CREATE INDEX IF NOT EXISTS idx_speedrun_runs_player_time
    ON public.speedrun_runs (player_id, completed_at DESC);

-- 3. Controle de taxa de requisições (anti-abuso server-side)
CREATE TABLE IF NOT EXISTS public.speedrun_rate_limits (
    bucket_key TEXT NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE INDEX IF NOT EXISTS idx_speedrun_rate_limits_bucket
    ON public.speedrun_rate_limits (bucket_key, created_at DESC);

-- 4. Row Level Security (RLS)
ALTER TABLE public.speedrun_runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.speedrun_leaderboard ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.speedrun_rate_limits ENABLE ROW LEVEL SECURITY;

-- Somente leitura pública na tabela principal de classificação
DROP POLICY IF EXISTS "public_read_leaderboard" ON public.speedrun_leaderboard;
CREATE POLICY "public_read_leaderboard"
    ON public.speedrun_leaderboard
    FOR SELECT
    TO anon, authenticated
    USING (true);

-- Bloqueio explícito de escrita direta pelo cliente
REVOKE INSERT, UPDATE, DELETE ON public.speedrun_leaderboard FROM anon, authenticated;
REVOKE ALL ON public.speedrun_runs FROM anon, authenticated;
REVOKE ALL ON public.speedrun_rate_limits FROM anon, authenticated;

-- 5. Função transacional chamada pela Edge Function `submit-run` (service_role)
CREATE OR REPLACE FUNCTION public.submit_verified_speedrun(
    p_run_id TEXT,
    p_player_id TEXT,
    p_nickname TEXT,
    p_completion_time_ms INTEGER,
    p_completed_stages TEXT[],
    p_game_version TEXT,
    p_verified BOOLEAN DEFAULT TRUE
)
RETURNS TABLE (
    duplicate BOOLEAN,
    improved_personal_best BOOLEAN,
    best_time_ms INTEGER,
    rank BIGINT,
    total_players BIGINT,
    verified BOOLEAN
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_existing_run_id UUID;
    v_inserted_run_id UUID;
    v_prev_best_ms INTEGER;
    v_best_ms INTEGER;
    v_best_at TIMESTAMPTZ;
    v_is_duplicate BOOLEAN := FALSE;
    v_improved BOOLEAN := FALSE;
    v_rank BIGINT;
    v_total BIGINT;
BEGIN
    -- Validação defensiva redundante no banco
    IF p_nickname !~ '^[A-Za-z0-9_]{3,16}$' THEN
        RAISE EXCEPTION 'INVALID_NICKNAME';
    END IF;
    IF p_completion_time_ms < 15000 OR p_completion_time_ms > 86400000 THEN
        RAISE EXCEPTION 'INVALID_COMPLETION_TIME';
    END IF;
    IF NOT (p_completed_stages @> ARRAY['stage_1', 'stage_2', 'stage_3']::TEXT[]) THEN
        RAISE EXCEPTION 'INCOMPLETE_JOURNEY';
    END IF;

    -- Idempotência: verificar se o mesmo run_id já foi registrado
    SELECT sr.id INTO v_existing_run_id
    FROM public.speedrun_runs sr
    WHERE sr.run_id = p_run_id;

    IF v_existing_run_id IS NOT NULL THEN
        v_is_duplicate := TRUE;
    ELSE
        INSERT INTO public.speedrun_runs (
            run_id, player_id, nickname, completion_time_ms,
            completed_stages, game_version, verified
        ) VALUES (
            p_run_id, p_player_id, p_nickname, p_completion_time_ms,
            p_completed_stages, p_game_version, p_verified
        )
        RETURNING id INTO v_inserted_run_id;

        SELECT lb.completion_time_ms INTO v_prev_best_ms
        FROM public.speedrun_leaderboard lb
        WHERE lb.player_id = p_player_id
        FOR UPDATE;

        IF v_prev_best_ms IS NULL THEN
            INSERT INTO public.speedrun_leaderboard (
                player_id, best_run_id, nickname, completion_time_ms,
                game_version, verified
            ) VALUES (
                p_player_id, v_inserted_run_id, p_nickname, p_completion_time_ms,
                p_game_version, p_verified
            );
            v_improved := TRUE;
        ELSIF p_completion_time_ms < v_prev_best_ms THEN
            UPDATE public.speedrun_leaderboard
            SET best_run_id = v_inserted_run_id,
                nickname = p_nickname,
                completion_time_ms = p_completion_time_ms,
                completed_at = NOW(),
                game_version = p_game_version,
                verified = p_verified,
                updated_at = NOW()
            WHERE player_id = p_player_id;
            v_improved := TRUE;
        ELSE
            -- Preserva o melhor tempo anterior; apenas atualiza apelido público se alterado
            UPDATE public.speedrun_leaderboard
            SET nickname = p_nickname,
                updated_at = NOW()
            WHERE player_id = p_player_id;
            v_improved := FALSE;
        END IF;
    END IF;

    SELECT lb.completion_time_ms, lb.completed_at
    INTO v_best_ms, v_best_at
    FROM public.speedrun_leaderboard lb
    WHERE lb.player_id = p_player_id;

    SELECT COUNT(*) + 1 INTO v_rank
    FROM public.speedrun_leaderboard lb
    WHERE lb.completion_time_ms < v_best_ms
       OR (lb.completion_time_ms = v_best_ms AND lb.completed_at < v_best_at);

    SELECT COUNT(*) INTO v_total
    FROM public.speedrun_leaderboard;

    RETURN QUERY SELECT v_is_duplicate, v_improved, v_best_ms, v_rank, v_total, p_verified;
END;
$$;

REVOKE ALL ON FUNCTION public.submit_verified_speedrun(TEXT, TEXT, TEXT, INTEGER, TEXT[], TEXT, BOOLEAN) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.submit_verified_speedrun(TEXT, TEXT, TEXT, INTEGER, TEXT[], TEXT, BOOLEAN) TO service_role;
