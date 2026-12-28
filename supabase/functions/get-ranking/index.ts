// Supabase Edge Function: get-ranking
// Consulta os 100 melhores tempos válidos na tabela speedrun_leaderboard.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Content-Type": "application/json; charset=utf-8",
};

function jsonResp(body: Record<string, unknown>, status = 200) {
  return new Response(JSON.stringify(body), { status, headers: CORS_HEADERS });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: CORS_HEADERS });
  }
  if (req.method !== "GET") {
    return jsonResp({ status: "error", error: "METHOD_NOT_ALLOWED" }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!supabaseUrl || !anonKey) {
    return jsonResp({ status: "error", error: "SERVER_MISCONFIGURED" }, 500);
  }

  const url = new URL(req.url);
  const rawLimit = Number(url.searchParams.get("limit") ?? "100");
  const limit = Number.isFinite(rawLimit) ? Math.min(100, Math.max(1, Math.floor(rawLimit))) : 100;
  const playerId = (url.searchParams.get("player_id") ?? "").trim();

  const supabase = createClient(supabaseUrl, anonKey, {
    auth: { persistSession: false },
  });

  const { data: rows, error, count } = await supabase
    .from("speedrun_leaderboard")
    .select("player_id, nickname, completion_time_ms, completed_at, game_version, verified", { count: "exact" })
    .order("completion_time_ms", { ascending: true })
    .order("completed_at", { ascending: true })
    .limit(limit);

  if (error) {
    return jsonResp({ status: "error", error: "DATABASE_QUERY_FAILED" }, 500);
  }

  const entries = (rows ?? []).map((r, idx) => ({
    rank: idx + 1,
    player_id: r.player_id,
    nickname: r.nickname,
    completion_time_ms: r.completion_time_ms,
    completed_at: r.completed_at,
    game_version: r.game_version,
    verified: r.verified,
  }));

  let playerEntry: Record<string, unknown> | null = null;
  if (playerId) {
    const found = entries.find((e) => e.player_id === playerId);
    if (found) {
      playerEntry = found;
    } else {
      const { data: selfRow } = await supabase
        .from("speedrun_leaderboard")
        .select("player_id, nickname, completion_time_ms, completed_at, game_version, verified")
        .eq("player_id", playerId)
        .maybeSingle();

      if (selfRow) {
        const { count: fasterCount } = await supabase
          .from("speedrun_leaderboard")
          .select("player_id", { count: "exact", head: true })
          .or(
            `completion_time_ms.lt.${selfRow.completion_time_ms},and(completion_time_ms.eq.${selfRow.completion_time_ms},completed_at.lt.${selfRow.completed_at})`,
          );

        playerEntry = {
          rank: (fasterCount ?? 0) + 1,
          ...selfRow,
        };
      }
    }
  }

  return jsonResp({
    status: "ok",
    total_players: count ?? entries.length,
    entries,
    player_entry: playerEntry,
  });
});
