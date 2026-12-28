// Supabase Edge Function: submit-run
// Recebe, valida, aplica rate limit e grava resultados de speedrun no PostgreSQL.
// A chave SUPABASE_SERVICE_ROLE_KEY existe SOMENTE no ambiente do servidor Supabase.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
};

const NICKNAME_RE = /^[A-Za-z0-9_]{3,16}$/;
const UUID_RE = /^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$/;
const MIN_TIME_MS = 15_000; // 15 segundos mínimos razoáveis para atravessar as 3 fases
const MAX_TIME_MS = 86_400_000; // 24 horas
const REQUIRED_STAGES = ["stage_1", "stage_2", "stage_3"];
const RATE_WINDOW_MS = 10 * 60 * 1000; // 10 minutos
const RATE_MAX_REQ = 8;

function jsonResp(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: CORS_HEADERS });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }
  if (req.method !== "POST") {
    return jsonResp({ status: "error", error: "METHOD_NOT_ALLOWED" }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!supabaseUrl || !serviceKey) {
    return jsonResp({ status: "error", error: "SERVER_MISCONFIGURED" }, 500);
  }

  let payload: Record<string, unknown>;
  try {
    payload = await req.json();
  } catch {
    return jsonResp({ status: "error", error: "INVALID_JSON" }, 400);
  }

  const runId = String(payload.run_id ?? "").trim();
  const playerId = String(payload.player_id ?? "").trim();
  const nickname = String(payload.nickname ?? "").trim();
  const gameVersion = String(payload.game_version ?? "").trim();
  const timeMs = Number(payload.completion_time_ms);
  const stages = Array.isArray(payload.completed_stages)
    ? payload.completed_stages.map((s) => String(s))
    : [];

  if (!UUID_RE.test(runId) || !UUID_RE.test(playerId)) {
    return jsonResp({ status: "error", error: "INVALID_IDENTIFIERS" }, 400);
  }
  if (!NICKNAME_RE.test(nickname)) {
    return jsonResp({ status: "error", error: "INVALID_NICKNAME" }, 400);
  }
  if (!Number.isInteger(timeMs) || timeMs < MIN_TIME_MS || timeMs > MAX_TIME_MS) {
    return jsonResp({ status: "error", error: "INVALID_COMPLETION_TIME" }, 400);
  }
  if (gameVersion.length < 1 || gameVersion.length > 32) {
    return jsonResp({ status: "error", error: "INVALID_GAME_VERSION" }, 400);
  }
  for (const reqStage of REQUIRED_STAGES) {
    if (!stages.includes(reqStage)) {
      return jsonResp({ status: "error", error: "INCOMPLETE_JOURNEY" }, 400);
    }
  }

  const supabase = createClient(supabaseUrl, serviceKey, {
    auth: { persistSession: false },
  });

  // Rate limit por player_id e por IP
  const clientIp = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
  const cutoffIso = new Date(Date.now() - RATE_WINDOW_MS).toISOString();
  for (const bucket of [`player:${playerId}`, `ip:${clientIp}`]) {
    const { count } = await supabase
      .from("speedrun_rate_limits")
      .select("bucket_key", { count: "exact", head: true })
      .eq("bucket_key", bucket)
      .gte("created_at", cutoffIso);

    if ((count ?? 0) >= RATE_MAX_REQ) {
      return jsonResp({ status: "error", error: "RATE_LIMIT_EXCEEDED" }, 429);
    }
  }

  await supabase.from("speedrun_rate_limits").insert([
    { bucket_key: `player:${playerId}` },
    { bucket_key: `ip:${clientIp}` },
  ]);

  const { data, error } = await supabase.rpc("submit_verified_speedrun", {
    p_run_id: runId,
    p_player_id: playerId,
    p_nickname: nickname,
    p_completion_time_ms: timeMs,
    p_completed_stages: stages,
    p_game_version: gameVersion,
    p_verified: true,
  });

  if (error || !Array.isArray(data) || data.length === 0) {
    return jsonResp(
      { status: "error", error: error?.message ?? "DATABASE_ERROR" },
      400,
    );
  }

  const row = data[0];
  return jsonResp({
    status: "ok",
    duplicate: Boolean(row.duplicate),
    improved_personal_best: Boolean(row.improved_personal_best),
    best_time_ms: Number(row.best_time_ms),
    rank: Number(row.rank),
    total_players: Number(row.total_players),
    verified: Boolean(row.verified),
  });
});
