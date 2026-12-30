extends Area2D

var speed: float = 100.0
var direction: Vector2 = Vector2.ZERO
var reflected: bool = false


func _ready() -> void:
	add_to_group("enemy_projectile")
	add_to_group("bullet")


func _physics_process(delta: float) -> void:
	position += speed * direction * delta


func _on_body_entered(body: Node2D) -> void:
	if reflected:
		if body.is_in_group("player") or body.is_in_group("kyra_pet"):
			return
		if body.is_in_group("enemy"):
			var dmg := 1 if body.is_in_group("boss") else 2
			if body.has_method("take_attack_damage"):
				body.take_attack_damage(dmg, Time.get_ticks_msec())
			elif body.has_method("take_damage"):
				body.take_damage(dmg)
			CombatVFX.spawn_hit_spark(self, global_position, direction.x)
			CombatVFX.play_hit_sfx(self)
			queue_free()
			return
		queue_free()
		return

	if body.is_in_group("player"):
		var hit_pos := global_position
		if body.has_method("is_shield_blocking_from") and body.is_shield_blocking_from(hit_pos):
			body.on_shield_blocked()
			var kpet := get_tree().get_first_node_in_group("kyra_pet")
			if is_instance_valid(kpet) and kpet.has_method("try_defensive_counter"):
				kpet.try_defensive_counter(hit_pos)
			if body.get("last_guard_was_perfect") == true:
				# Guarda Perfeita: reflete projetil inimigo compativel de volta!
				reflected = true
				remove_from_group("enemy_projectile")
				direction = -direction if direction.length() > 0.05 else Vector2(1.0 if body.look_dir.x >= 0.0 else -1.0, 0.0)
				speed = maxf(speed * 1.55, 195.0)
				modulate = Color("#38bdf8")
				scale = Vector2(1.25, 1.25)
				CombatVFX.spawn_portal_burst(self, global_position, Color("#38bdf8"))
				return
			queue_free()
			return
		queue_free()
		var pm := GameProgress.ensure(get_tree())
		if pm:
			pm.handle_player_death(body, hit_pos)
		else:
			get_tree().call_deferred("change_scene_to_file", "res://Scenes/gameover.tscn")
		return
	queue_free()


func _on_visible_on_screen_enabler_2d_screen_exited() -> void:
	queue_free()
