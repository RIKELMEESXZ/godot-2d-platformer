-- ============================================================================
-- Android Cavern — Global Multi-Category Ranking v2 (Supabase / PostgreSQL)
-- Etapa 21 (v1.21.0): Suporte a Campanha, Mundos, Fases, Chefes, Seeds,
-- Dificuldade, Separacao Competitivo vs Demo e Tempos por Fase.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.global_ranking_runs (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    run_id TEXT NOT NULL UNIQUE,
    player_id TEXT NOT NULL,
    nickname TEXT NOT NULL,
    category TEXT NOT NULL DEFAULT 'campaign',
    scope_id TEXT NOT NULL DEFAULT 'all',
    difficulty TEXT NOT NULL DEFAULT 'normal',
    record_type TEXT NOT NULL DEFAULT 'competitive',
    stage_1_time_ms INTEGER NOT NULL DEFAULT -1,
    stage_2_time_ms INTEGER NOT NULL DEFAULT -1,
    stage_3_time_ms INTEGER NOT NULL DEFAULT -1,
    completion_time_ms INTEGER NOT NULL,
    game_version TEXT NOT NULL DEFAULT '1.21.0',
    completed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    verified BOOLEAN NOT NULL DEFAULT TRUE,

    CONSTRAINT chk_v2_run_id CHECK (char_length(run_id) BETWEEN 8 AND 80),
    CONSTRAINT chk_v2_player_id CHECK (char_length(player_id) BETWEEN 8 AND 80),
    CONSTRAINT chk_v2_nick CHECK (char_length(nickname) BETWEEN 3 AND 16),
    CONSTRAINT chk_v2_category CHECK (category IN ('campaign', 'world', 'stage', 'boss', 'procedural')),
    CONSTRAINT chk_v2_difficulty CHECK (difficulty IN ('explorador', 'normal', 'veterano')),
    CONSTRAINT chk_v2_record_type CHECK (record_type IN ('competitive', 'demo_benchmark')),
    CONSTRAINT chk_v2_time_positive CHECK (completion_time_ms BETWEEN 1 AND 86400000)
);

CREATE TABLE IF NOT EXISTS public.global_ranking_board (
    player_id TEXT NOT NULL,
    category TEXT NOT NULL,
    scope_id TEXT NOT NULL,
    difficulty TEXT NOT NULL,
    record_type TEXT NOT NULL DEFAULT 'competitive',
    best_run_id UUID REFERENCES public.global_ranking_runs(id) ON DELETE SET NULL,
    nickname TEXT NOT NULL,
    stage_1_time_ms INTEGER NOT NULL DEFAULT -1,
    stage_2_time_ms INTEGER NOT NULL DEFAULT -1,
    stage_3_time_ms INTEGER NOT NULL DEFAULT -1,
    completion_time_ms INTEGER NOT NULL,
    game_version TEXT NOT NULL DEFAULT '1.21.0',
    completed_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    PRIMARY KEY (player_id, category, scope_id, difficulty, record_type),
    CONSTRAINT chk_v2_board_time_positive CHECK (completion_time_ms BETWEEN 1 AND 86400000)
);

CREATE INDEX IF NOT EXISTS idx_global_board_lookup
    ON public.global_ranking_board (category, scope_id, difficulty, record_type, completion_time_ms ASC, completed_at ASC);

ALTER TABLE public.global_ranking_runs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.global_ranking_board ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "public_read_global_board" ON public.global_ranking_board;
CREATE POLICY "public_read_global_board"
    ON public.global_ranking_board
    FOR SELECT
    TO anon, authenticated
    USING (true);

REVOKE INSERT, UPDATE, DELETE ON public.global_ranking_board FROM anon, authenticated;
REVOKE ALL ON public.global_ranking_runs FROM anon, authenticated;

CREATE OR REPLACE FUNCTION public.submit_global_ranking_v2(
    p_run_id TEXT,
    p_player_id TEXT,
    p_nickname TEXT,
    p_category TEXT,
    p_scope_id TEXT,
    p_difficulty TEXT,
    p_record_type TEXT,
    p_s1_ms INTEGER,
    p_s2_ms INTEGER,
    p_s3_ms INTEGER,
    p_completion_ms INTEGER,
    p_game_version TEXT
)
RETURNS TABLE (
    duplicate BOOLEAN,
    improved_personal_best BOOLEAN,
    best_time_ms INTEGER,
    rank BIGINT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_existing UUID;
    v_new_id UUID;
    v_prev_best INTEGER;
    v_best INTEGER;
    v_best_at TIMESTAMPTZ;
    v_dup BOOLEAN := FALSE;
    v_imp BOOLEAN := FALSE;
    v_rank BIGINT;
BEGIN
    IF p_completion_ms IS NULL OR p_completion_ms < 1 OR p_completion_ms > 86400000 THEN
        RAISE EXCEPTION 'INVALID_TIME_MS';
    END IF;
    IF p_category NOT IN ('campaign', 'world', 'stage', 'boss', 'procedural') THEN
        RAISE EXCEPTION 'INVALID_CATEGORY';
    END IF;
    IF p_difficulty NOT IN ('explorador', 'normal', 'veterano') THEN
        RAISE EXCEPTION 'INVALID_DIFFICULTY';
    END IF;

    SELECT id INTO v_existing FROM public.global_ranking_runs WHERE run_id = p_run_id;
    IF v_existing IS NOT NULL THEN
        v_dup := TRUE;
    ELSE
        INSERT INTO public.global_ranking_runs (
            run_id, player_id, nickname, category, scope_id, difficulty, record_type,
            stage_1_time_ms, stage_2_time_ms, stage_3_time_ms, completion_time_ms, game_version
        ) VALUES (
            p_run_id, p_player_id, p_nickname, p_category, p_scope_id, p_difficulty, p_record_type,
            p_s1_ms, p_s2_ms, p_s3_ms, p_completion_ms, p_game_version
        ) RETURNING id INTO v_new_id;

        SELECT completion_time_ms INTO v_prev_best
        FROM public.global_ranking_board
        WHERE player_id = p_player_id AND category = p_category AND scope_id = p_scope_id
          AND difficulty = p_difficulty AND record_type = p_record_type
        FOR UPDATE;

        IF v_prev_best IS NULL THEN
            INSERT INTO public.global_ranking_board (
                player_id, category, scope_id, difficulty, record_type, best_run_id,
                nickname, stage_1_time_ms, stage_2_time_ms, stage_3_time_ms,
                completion_time_ms, game_version
            ) VALUES (
                p_player_id, p_category, p_scope_id, p_difficulty, p_record_type, v_new_id,
                p_nickname, p_s1_ms, p_s2_ms, p_s3_ms, p_completion_ms, p_game_version
            );
            v_imp := TRUE;
        ELSIF p_completion_ms < v_prev_best THEN
            UPDATE public.global_ranking_board
            SET best_run_id = v_new_id, nickname = p_nickname,
                stage_1_time_ms = p_s1_ms, stage_2_time_ms = p_s2_ms, stage_3_time_ms = p_s3_ms,
                completion_time_ms = p_completion_ms, game_version = p_game_version,
                completed_at = NOW(), updated_at = NOW()
            WHERE player_id = p_player_id AND category = p_category AND scope_id = p_scope_id
              AND difficulty = p_difficulty AND record_type = p_record_type;
            v_imp := TRUE;
        END IF;
    END IF;

    SELECT completion_time_ms, completed_at INTO v_best, v_best_at
    FROM public.global_ranking_board
    WHERE player_id = p_player_id AND category = p_category AND scope_id = p_scope_id
      AND difficulty = p_difficulty AND record_type = p_record_type;

    SELECT COUNT(*) + 1 INTO v_rank
    FROM public.global_ranking_board
    WHERE category = p_category AND scope_id = p_scope_id AND difficulty = p_difficulty
      AND record_type = p_record_type
      AND (completion_time_ms < v_best OR (completion_time_ms = v_best AND completed_at < v_best_at));

    RETURN QUERY SELECT v_dup, v_imp, v_best, v_rank;
END;
$$;

REVOKE ALL ON FUNCTION public.submit_global_ranking_v2(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, INTEGER, INTEGER, INTEGER, INTEGER, TEXT) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.submit_global_ranking_v2(TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, TEXT, INTEGER, INTEGER, INTEGER, INTEGER, TEXT) TO service_role;
