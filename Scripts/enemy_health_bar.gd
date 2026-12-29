extends Node2D

@export var bar_width: float = 14.0
@export var bar_height: float = 3.0
@export var hide_delay: float = 3.5

var current_value: int = 2
var max_value: int = 2

var _hide_timer: float = 0.0
var _flash_timer: float = 0.0
var _has_taken_damage: bool = false


func _ready() -> void:
	z_index = 12
	visible = false


func _process(delta: float) -> void:
	if _flash_timer > 0.0:
		_flash_timer = maxf(0.0, _flash_timer - delta)
		queue_redraw()

	if visible and _hide_timer > 0.0:
		_hide_timer = maxf(0.0, _hide_timer - delta)
		if _hide_timer == 0.0:
			visible = false


func bind_health(health_comp: EnemyHealth) -> void:
	if health_comp == null:
		return
	max_value = maxi(1, health_comp.max_health)
	current_value = clampi(health_comp.current_health, 0, max_value)
	if not health_comp.health_changed.is_connected(_on_health_changed):
		health_comp.health_changed.connect(_on_health_changed)
	if not health_comp.damaged.is_connected(_on_damaged):
		health_comp.damaged.connect(_on_damaged)
	if not health_comp.died.is_connected(_on_died):
		health_comp.died.connect(_on_died)
	visible = false
	queue_redraw()


func _on_health_changed(current: int, maximum: int) -> void:
	max_value = maxi(1, maximum)
	current_value = clampi(current, 0, max_value)
	if current_value <= 0:
		visible = false
	elif _has_taken_damage or current_value < max_value:
		visible = true
		_hide_timer = hide_delay
	queue_redraw()


func _on_damaged(_amount: int, current: int, maximum: int) -> void:
	_has_taken_damage = true
	max_value = maxi(1, maximum)
	current_value = clampi(current, 0, max_value)
	if current_value > 0:
		visible = true
		_hide_timer = hide_delay
		_flash_timer = 0.12
	else:
		visible = false
	queue_redraw()


func _on_died() -> void:
	current_value = 0
	visible = false
	queue_redraw()


func _draw() -> void:
	if not visible or max_value <= 0:
		return

	var half_w := bar_width * 0.5
	var bg_rect := Rect2(-half_w - 1.0, -1.0, bar_width + 2.0, bar_height + 2.0)
	var track_rect := Rect2(-half_w, 0.0, bar_width, bar_height)
	draw_rect(bg_rect, Color(0.03, 0.05, 0.10, 0.92), true)
	draw_rect(track_rect, Color(0.11, 0.15, 0.24, 0.95), true)

	var ratio := clampf(float(current_value) / float(max_value), 0.0, 1.0)
	var fill_w := floorf(bar_width * ratio + 0.5)
	if fill_w > 0.0:
		var fill_col := Color("#3ddc84")
		if ratio <= 0.35:
			fill_col = Color("#ef4444")
		elif ratio <= 0.65:
			fill_col = Color("#f59e0b")
		if _flash_timer > 0.0:
			fill_col = fill_col.lerp(Color.WHITE, 0.65)
		draw_rect(Rect2(-half_w, 0.0, fill_w, bar_height), fill_col, true)
