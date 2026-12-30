extends SceneTree

var passed: int = 0
var failed: int = 0
const SHOT_DIR := "C:/Users/Xbox/.gemini/antigravity/brain/f16a3b15-0ec7-40d1-9dbb-bbe382906a84/scratch"
const TEST_RANKING_FILE := "user://test_stage20_ranking_fix.json"


func _check(cond: bool, msg: String) -> void:
	if cond:
		passed += 1
		print("[PASS] ", msg)
	else:
		failed += 1
		printerr("[FAIL] ", msg)


func _goto(path: String) -> void:
	change_scene_to_file(path)
	for _i: int in range(80):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			break
	for _f: int in range(6):
		await physics_frame


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	print("=== TEST STAGE 20: PRIORITY ZERO RANKING & ZERO-TIME FIX ===")
	var pm := GameProgress.ensure(self)
	var rc := OnlineRanking.ensure(self)

	# Limpar arquivo temporario de ranking de teste
	if FileAccess.file_exists(TEST_RANKING_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_RANKING_FILE))

	# 1. Reproducao direta do bug original: tempos sub-segundo e valores oficiais de Rikelme nunca exibem "00:00"
	var f1_str := GameProgress.format_time_short_ms(OnlineRanking.DEMO_BENCHMARK_S1_MS)
	var f2_str := GameProgress.format_time_short_ms(OnlineRanking.DEMO_BENCHMARK_S2_MS)
	var f3_str := GameProgress.format_time_short_ms(OnlineRanking.DEMO_BENCHMARK_S3_MS)
	var tot_str := GameProgress.format_time_ms(OnlineRanking.DEMO_BENCHMARK_TOTAL_MS)
	var subsec_str := GameProgress.format_time_short_ms(864)
	_check(subsec_str == "00:00.9" and f1_str == "00:43" and f2_str == "00:31" and f3_str == "01:08" and tot_str == "02:22.000",
		"1. Rikelme Moreira tempos exibidos sem zeramento: F1=%s F2=%s F3=%s TOTAL=%s (subsec=%s)" % [f1_str, f2_str, f3_str, tot_str, subsec_str])
	_check(GameProgress.format_time_short_ms(0) == "--:--" and GameProgress.format_time_short_ms(-100) == "--:--",
		"2. Tempo zero ou negativo nunca formatado como 00:00 (%s)" % GameProgress.format_time_short_ms(0))

	# 2. Recuperacao automatica caso registro de Rikelme no disco tenha sido corrompido com tempo 0
	var corrupted := {
		"version": 1,
		"entries": [
			{
				"run_id": OnlineRanking.DEMO_BENCHMARK_RUN_ID,
				"player_id": OnlineRanking.DEMO_BENCHMARK_PLAYER_ID,
				"nickname": "Rikelme Moreira",
				"stage_1_time_ms": 0,
				"stage_2_time_ms": 0,
				"stage_3_time_ms": 0,
				"completion_time_ms": 0,
				"is_demo_benchmark": true,
			}
		]
	}
	var f := FileAccess.open(TEST_RANKING_FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(corrupted))
	f.close()
	rc.ensure_demo_benchmark_seeded(TEST_RANKING_FILE)
	var healed := rc.load_local_ranking(TEST_RANKING_FILE)
	_check(healed.size() == 1 and int(healed[0]["completion_time_ms"]) == 142000 and int(healed[0]["stage_2_time_ms"]) == 31000,
		"3. Registro corrompido de Rikelme com 0ms recuperado automaticamente para 142000ms (F2=31000ms)")

	# 3. Fluxo real completo: iniciar campanha -> passar tempo nas 3 fases -> concluir -> salvar -> recarregar -> ordenar
	await process_frame
	await process_frame
	pm.clear_save_file()
	pm.reset_in_memory()
	pm.start_new_journey()
	await create_timer(0.08, true).timeout
	pm.complete_stage("stage_1")
	pm.on_stage_loaded("stage_2")
	pm.begin_stage_timer("stage_2")
	await create_timer(0.08, true).timeout
	pm.complete_stage("stage_2")
	pm.on_stage_loaded("stage_3")
	pm.begin_stage_timer("stage_3")
	await create_timer(0.08, true).timeout
	pm.complete_stage("stage_3")

	var lcr: Dictionary = pm.last_completed_run
	var s1 := int(lcr.get("stage_1_time_ms", 0))
	var s2 := int(lcr.get("stage_2_time_ms", 0))
	var s3 := int(lcr.get("stage_3_time_ms", 0))
	var tot := int(lcr.get("completion_time_ms", 0))
	_check(s1 > 0 and s2 > 0 and s3 > 0 and tot == s1 + s2 + s3 and tot >= 180,
		"4. Campanha concluida grava tempos validos > 0 em todas as 3 fases (F1=%dms F2=%dms F3=%dms TOT=%dms)" % [s1, s2, s3, tot])

	# Simular envio e persistencia + reinicio (recarregar do disco)
	var run_ok := lcr.duplicate(true)
	run_ok["nickname"] = "ExploradorReal"
	var rec_ok := rc.record_local_run(run_ok, TEST_RANKING_FILE)
	var rec_dup := rc.record_local_run(run_ok, TEST_RANKING_FILE)
	var reloaded := rc.load_local_ranking(TEST_RANKING_FILE)
	_check(str(rec_ok.get("status", "")) == "ok" and bool(rec_dup.get("duplicate", false)) and reloaded.size() == 2,
		"5. Resultado valido salvo, recuperado apos recarga e duplicado bloqueado (total=%d)" % reloaded.size())
	_check(int(reloaded[0]["completion_time_ms"]) < int(reloaded[1]["completion_time_ms"]),
		"6. Ordenacao crescente preservada (#1=%dms < #2=%dms)" % [int(reloaded[0]["completion_time_ms"]), int(reloaded[1]["completion_time_ms"])])

	# 4. Rejeicao estrita de tempos invalidos (zero, negativo, nulo, incompleto)
	var bad_zero := run_ok.duplicate(true)
	bad_zero["run_id"] = "bad-zero-run-0001"
	bad_zero["stage_1_time_ms"] = 0
	bad_zero["stage_2_time_ms"] = 0
	bad_zero["stage_3_time_ms"] = 0
	bad_zero["completion_time_ms"] = 0
	var res_zero := rc.record_local_run(bad_zero, TEST_RANKING_FILE)
	var val_zero := OnlineRanking.validate_run_payload(bad_zero)
	_check(str(res_zero.get("status", "")) == "rejected" and not bool(val_zero["valid"]),
		"7. Tempo zero (0ms) estritamente rejeitado no payload e na persistencia")

	var bad_neg := run_ok.duplicate(true)
	bad_neg["run_id"] = "bad-neg-run-0002"
	bad_neg["stage_1_time_ms"] = -10
	bad_neg["stage_2_time_ms"] = -10
	bad_neg["stage_3_time_ms"] = -10
	bad_neg["completion_time_ms"] = -500
	var res_neg := rc.record_local_run(bad_neg, TEST_RANKING_FILE)
	_check(str(res_neg.get("status", "")) == "rejected",
		"8. Tempo negativo (-500ms) estritamente rejeitado")

	var bad_null := run_ok.duplicate(true)
	bad_null["run_id"] = "bad-null-run-0003"
	bad_null["stage_1_time_ms"] = null
	bad_null["stage_2_time_ms"] = null
	bad_null["stage_3_time_ms"] = null
	bad_null["completion_time_ms"] = null
	var val_null := OnlineRanking.validate_run_payload(bad_null)
	var res_null := rc.record_local_run(bad_null, TEST_RANKING_FILE)
	_check(not bool(val_null["valid"]) and str(res_null.get("status", "")) == "rejected",
		"9. Tempo nulo (null) estritamente rejeitado")

	var bad_inc := run_ok.duplicate(true)
	bad_inc["run_id"] = "bad-inc-run-0004"
	bad_inc["completed_stages"] = ["stage_1", "stage_2"]
	var val_inc := OnlineRanking.validate_run_payload(bad_inc)
	var res_inc := rc.record_local_run(bad_inc, TEST_RANKING_FILE)
	_check(not bool(val_inc["valid"]) and str(res_inc.get("status", "")) == "rejected",
		"10. Campanha incompleta (sem Fase 3) estritamente rejeitada")

	# 5. Compatibilidade com registros antigos sem tempos por fase (apenas completion_time_ms > 0)
	var legacy_entry := {
		"run_id": "legacy-v1-run-0009",
		"player_id": "legacy-player-0009",
		"nickname": "Veterano",
		"completion_time_ms": 95420,
		"completed_at": "2026-12-20T12:00:00Z",
	}
	var res_leg := rc.record_local_run(legacy_entry, TEST_RANKING_FILE)
	var after_leg := rc.load_local_ranking(TEST_RANKING_FILE)
	_check(str(res_leg.get("status", "")) == "ok" and after_leg.size() == 3,
		"11. Compatibilidade retroativa preserva registros antigos validos sem tempos por fase")

	# 6. Tela de Ranking exibe Rikelme Moreira sem nenhum campo "00:00"
	await _goto("res://Scenes/ranking.tscn")
	await create_timer(0.15, true).timeout
	var rows := current_scene.get_node_or_null("UI/Margin/Panel/Content/ListFrame/Scroll/Rows")
	var found_zero_txt := false
	var found_rikelme := false
	var found_precise_total := false
	if rows != null:
		for child in rows.get_children():
			for lbl in child.find_children("*", "Label", true, false):
				var t: String = (lbl as Label).text
				if t == "00:00" or t == "00:00.000":
					found_zero_txt = true
				if t.contains("Rikelme Moreira"):
					found_rikelme = true
				if t.contains("02:22.000"):
					found_precise_total = true
	_check(found_rikelme and found_precise_total and not found_zero_txt,
		"12. Tela de Ranking exibe Rikelme Moreira com 02:22.000 e ZERO campos '00:00'")
	if root.size == Vector2i(1280, 720):
		root.get_texture().get_image().save_png(SHOT_DIR + "/stage20_ranking_fixed.png")

	# Limpar arquivo temporario
	if FileAccess.file_exists(TEST_RANKING_FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_RANKING_FILE))
	pm.clear_save_file()
	pm.reset_in_memory()

	print("=== STAGE 20 RANKING FIX SUMMARY: %d PASSED, %d FAILED ===" % [passed, failed])
	quit(0 if failed == 0 else 1)
