extends CharacterBody2D

const ORB_SCENE: PackedScene = preload("res://Scenes/boss_orb.tscn")
const BOSS_NAME: String = "GUARDIÃO ORBITAL"

signal health_updated(current_hp: int, maximum_hp: int)
signal health_changed(current_hp: int, maximum_hp: int)
signal phase_changed(new_phase: int, phase_title: String)
signal attack_telegraphed(attack_name: String)
signal boss_defeated

enum State { INTRO, ORBIT, SWEEP, GRAV_SLAM, DEFEATED }

@export var max_health: int = 9
@export var boss_display_name: String = "GUARDIÃO ORBITAL"

@onready var sprite: Sprite2D = $Sprite2D
@onready var contact_area: Area2D = $ContactDamage
@onready var hurtbox: Area2D = $Hurtbox

var health: int:
	get:
		return health_component.current_health if health_component else max_health
	set(value):
		if health_component:
			health_component.set_health_direct(value)

var health_component: EnemyHealth = null
var current_phase: int = 1
var current_state: State = State.INTRO
var is_dead: bool = false

var _cooldown: ProjectileCooldown = ProjectileCooldown.new(ProjectileCooldown.GLOBAL_MIN_INTERVAL)
var _time: float = 0.0
var _state_timer: float = 0.8
var _hit_invuln: float = 0.0
var _sweep_dir: float = -1.0


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	add_to_group("enemy")
	add_to_group("boss")
	add_to_group("projectile_emitter")
	if hurtbox:
		hurtbox.add_to_group("enemy_hurtbox")
	if contact_area:
		contact_area.body_entered.connect(_on_contact_body_entered)

	health_component = EnemyHealth.new()
	health_component.name = "HealthComponent"
	add_child(health_component)
	health_component.setup(max_health)
	health_component.damaged.connect(_on_damaged)
	health_component.died.connect(_on_died)


func get_phase_title(phase: int) -> String:
	if phase == 2:
		return "FASE 2/3 - SOBRECARGA"
	if phase >= 3:
		return "FASE 3/3 - COLAPSO"
	return "FASE 1/3 - ÓRBITA"


func _physics_process(delta: float) -> void:
	if is_dead:
		return
	_time += delta
	_cooldown.advance(delta)
	if _hit_invuln > 0.0:
		_hit_invuln = maxf(0.0, _hit_invuln - delta)
	if sprite:
		sprite.frame = int(_time * 6.0) % 4

	_state_timer -= delta
	match current_state:
		State.INTRO:
			if _state_timer <= 0.0:
				current_state = State.ORBIT
				_state_timer = 2.6
				phase_changed.emit(1, get_phase_title(1))
		State.ORBIT:
			var target := Vector2(320.0 + sin(_time * (1.2 + float(current_phase) * 0.3)) * 180.0, 148.0 + cos(_time * 2.2) * 28.0)
			velocity = (target - global_position) * 3.0
			move_and_slide()
			fire_orbital_orb()
			if _state_timer <= 0.0:
				current_state = State.SWEEP if (int(_time) % 2 == 0) else State.GRAV_SLAM
				_state_timer = 1.4
				_sweep_dir = -1.0 if global_position.x > 320.0 else 1.0
				attack_telegraphed.emit("VARREDURA_ORBITAL" if current_state == State.SWEEP else "IMPACTO_LUNAR")
				CombatVFX.play_boss_attack_sfx(self)
		State.SWEEP:
			velocity = Vector2(_sweep_dir * (175.0 + float(current_phase) * 28.0), (222.0 - global_position.y) * 4.5)
			move_and_slide()
			global_position.x = clampf(global_position.x, 72.0, 568.0)
			if _state_timer <= 0.0:
				current_state = State.ORBIT
				_state_timer = 2.2
		State.GRAV_SLAM:
			var pl := get_tree().get_first_node_in_group("player") as Node2D
			var tx := pl.global_position.x if is_instance_valid(pl) else 320.0
			if _state_timer > 0.65:
				velocity = Vector2((tx - global_position.x) * 3.2, (92.0 - global_position.y) * 4.0)
			else:
				velocity = Vector2(0.0, 260.0)
			move_and_slide()
			global_position.y = minf(global_position.y, 224.0)
			if _state_timer <= 0.0:
				current_state = State.ORBIT
				_state_timer = 2.2


func fire_orbital_orb() -> bool:
	if is_dead or not _cooldown.consume_shot():
		return false
	var pl := get_tree().get_first_node_in_group("player") as Node2D
	var d := (pl.global_position - global_position).normalized() if is_instance_valid(pl) else Vector2.LEFT
	var orb := ORB_SCENE.instantiate()
	orb.global_position = global_position + d * 18.0
	orb.direction = d
	orb.speed = 135.0 + float(current_phase - 1) * 18.0
	get_parent().add_child(orb)
	return true


func take_attack_damage(amount: int, attack_id: int = -1) -> bool:
	if is_dead or _hit_invuln > 0.0 or health_component == null:
		return false
	return health_component.apply_damage(amount, attack_id)


func take_damage(amount: int) -> void:
	take_attack_damage(amount, -1)


func _on_damaged(_amount: int, cur_hp: int, max_hp: int) -> void:
	health_updated.emit(cur_hp, max_hp)
	health_changed.emit(cur_hp, max_hp)
	if is_dead or cur_hp <= 0:
		return
	_hit_invuln = 0.25
	CombatVFX.play_boss_hurt_sfx(self)
	GameSettings.trigger_haptic_event("boss_hit")
	if sprite:
		sprite.modulate = Color(2.0, 0.8, 1.4, 1.0)
		var tw := create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.16)
	var ratio := float(cur_hp) / float(maxi(1, max_hp))
	if current_phase == 1 and ratio <= 0.67:
		current_phase = 2
		CombatVFX.play_boss_phase_sfx(self)
		phase_changed.emit(2, get_phase_title(2))
	elif current_phase == 2 and ratio <= 0.34:
		current_phase = 3
		CombatVFX.play_boss_phase_sfx(self)
		phase_changed.emit(3, get_phase_title(3))


func _on_died() -> void:
	if is_dead:
		return
	is_dead = true
	current_state = State.DEFEATED
	velocity = Vector2.ZERO
	remove_from_group("enemy")
	remove_from_group("projectile_emitter")
	for orb in get_tree().get_nodes_in_group("boss_projectile"):
		if is_instance_valid(orb):
			orb.queue_free()
	CombatVFX.play_boss_defeat_sfx(self)
	CombatVFX.spawn_boss_defeat_explosion(self, global_position)
	boss_defeated.emit()
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.65)
	tw.tween_callback(queue_free)


func _on_contact_body_entered(body: Node2D) -> void:
	if is_dead or not body.is_in_group("player"):
		return
	# Permite saltar por cima/atravessar durante ORBIT; ataques ativos causam dano
	if current_state != State.SWEEP and current_state != State.GRAV_SLAM:
		return
	var pm := GameProgress.ensure(get_tree())
	if pm:
		pm.handle_player_death(body, global_position)
