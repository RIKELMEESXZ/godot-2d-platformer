class_name DPad8Way
extends Control

const DEADZONE_RADIUS: float = 11.0
const TOUCH_PADDING: float = 10.0

var active_direction: String = "neutral"
var active_vec: Vector2i = Vector2i.ZERO
var is_pressed: bool = false
var thumb_local_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func compute_direction_from_offset(offset: Vector2, deadzone: float = DEADZONE_RADIUS) -> Dictionary:
	var dist := offset.length()
	if dist < deadzone:
		return {
			"dir": "neutral",
			"vec": Vector2i.ZERO,
			"left": false,
			"right": false,
			"up": false,
			"down": false,
		}
	var deg := rad_to_deg(atan2(offset.y, offset.x))
	var dir_name := "neutral"
	var vec := Vector2i.ZERO
	if deg >= -22.5 and deg < 22.5:
		dir_name = "right"
		vec = Vector2i(1, 0)
	elif deg >= 22.5 and deg < 67.5:
		dir_name = "down_right"
		vec = Vector2i(1, 1)
	elif deg >= 67.5 and deg < 112.5:
		dir_name = "down"
		vec = Vector2i(0, 1)
	elif deg >= 112.5 and deg < 157.5:
		dir_name = "down_left"
		vec = Vector2i(-1, 1)
	elif deg >= 157.5 or deg < -157.5:
		dir_name = "left"
		vec = Vector2i(-1, 0)
	elif deg >= -157.5 and deg < -112.5:
		dir_name = "up_left"
		vec = Vector2i(-1, -1)
	elif deg >= -112.5 and deg < -67.5:
		dir_name = "up"
		vec = Vector2i(0, -1)
	else:
		dir_name = "up_right"
		vec = Vector2i(1, -1)
	return {
		"dir": dir_name,
		"vec": vec,
		"left": vec.x < 0,
		"right": vec.x > 0,
		"up": vec.y < 0,
		"down": vec.y > 0,
	}


func get_pad_center_global() -> Vector2:
	var r := get_global_rect()
	return r.position + r.size * 0.5


func get_pad_radius() -> float:
	return minf(size.x, size.y) * 0.5


func contains_touch_point(global_pos: Vector2) -> bool:
	if not visible:
		return false
	var center := get_pad_center_global()
	var radius := get_pad_radius() + TOUCH_PADDING
	return global_pos.distance_to(center) <= radius


func update_from_global_point(global_pos: Vector2) -> Dictionary:
	var center := get_pad_center_global()
	var offset := global_pos - center
	var radius := maxf(16.0, get_pad_radius())
	var clamped_len := minf(offset.length(), radius * 0.78)
	thumb_local_offset = offset.normalized() * clamped_len if offset.length() > 0.001 else Vector2.ZERO
	var res := compute_direction_from_offset(offset, DEADZONE_RADIUS)
	active_direction = str(res["dir"])
	active_vec = res["vec"]
	is_pressed = true
	queue_redraw()
	return res


func reset_state() -> void:
	if not is_pressed and active_direction == "neutral":
		return
	active_direction = "neutral"
	active_vec = Vector2i.ZERO
	is_pressed = false
	thumb_local_offset = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	var outer_r := minf(size.x, size.y) * 0.48
	if outer_r <= 4.0:
		return

	# 1. Base circular translúcida estilo console com aro de alto contraste (identidade Android Cavern)
	var base_col := Color(0.03, 0.07, 0.14, 0.72)
	var rim_col := Color(0.24, 0.86, 0.52, 0.86) if (is_pressed and active_direction != "neutral") else Color(0.26, 0.44, 0.70, 0.76)
	draw_circle(center, outer_r, base_col)
	draw_arc(center, outer_r, 0.0, TAU, 36, rim_col, 2.0, true)
	draw_arc(center, outer_r - 3.5, 0.0, TAU, 32, Color(0.14, 0.24, 0.42, 0.55), 1.0, true)

	# 2. Marcadores sutis das 4 diagonais (↖ ↗ ↙ ↘) que iluminam em ciano quando ativos
	var diag_defs := [
		{"key": "up_left", "dir": Vector2(-0.707, -0.707)},
		{"key": "up_right", "dir": Vector2(0.707, -0.707)},
		{"key": "down_left", "dir": Vector2(-0.707, 0.707)},
		{"key": "down_right", "dir": Vector2(0.707, 0.707)},
	]
	for d_item: Dictionary in diag_defs:
		var dv: Vector2 = d_item["dir"]
		var is_d_active := active_direction == str(d_item["key"])
		var d_pos := center + dv * (outer_r * 0.66)
		var d_col := Color(0.22, 0.84, 0.98, 0.95) if is_d_active else Color(0.32, 0.48, 0.72, 0.42)
		draw_circle(d_pos, 4.2 if is_d_active else 2.6, d_col)

	# 3. Cruz ergonômica principal (4 braços conectados ao centro)
	var arm_half_w := outer_r * 0.27
	var arm_len := outer_r * 0.88
	var cross_bg := Color(0.08, 0.14, 0.26, 0.90)
	var cross_border := Color(0.34, 0.52, 0.78, 0.82)

	var h_rect := Rect2(center.x - arm_len, center.y - arm_half_w, arm_len * 2.0, arm_half_w * 2.0)
	var v_rect := Rect2(center.x - arm_half_w, center.y - arm_len, arm_half_w * 2.0, arm_len * 2.0)
	draw_rect(h_rect, cross_bg, true)
	draw_rect(v_rect, cross_bg, true)
	draw_rect(h_rect, cross_border, false, 1.2)
	draw_rect(v_rect, cross_border, false, 1.2)

	# 4. Destaques individuais por eixo ativo (suporta diagonais ativando 2 braços simultaneamente!)
	var hi_green := Color(0.24, 0.86, 0.52, 0.48)
	var hi_cyan := Color(0.38, 0.82, 1.0, 0.52)
	var is_diag := active_vec.x != 0 and active_vec.y != 0
	var active_fill := hi_cyan if is_diag else hi_green

	if active_vec.x < 0:
		draw_rect(Rect2(center.x - arm_len + 1.0, center.y - arm_half_w + 1.0, arm_len - arm_half_w, arm_half_w * 2.0 - 2.0), active_fill, true)
	elif active_vec.x > 0:
		draw_rect(Rect2(center.x + arm_half_w - 1.0, center.y - arm_half_w + 1.0, arm_len - arm_half_w, arm_half_w * 2.0 - 2.0), active_fill, true)

	if active_vec.y < 0:
		draw_rect(Rect2(center.x - arm_half_w + 1.0, center.y - arm_len + 1.0, arm_half_w * 2.0 - 2.0, arm_len - arm_half_w), active_fill, true)
	elif active_vec.y > 0:
		draw_rect(Rect2(center.x - arm_half_w + 1.0, center.y + arm_half_w - 1.0, arm_half_w * 2.0 - 2.0, arm_len - arm_half_w), active_fill, true)

	# 5. Setas direcionais nítidas nos 4 braços
	_draw_arrow(center + Vector2(-arm_len * 0.66, 0.0), Vector2(-1, 0), active_vec.x < 0)
	_draw_arrow(center + Vector2(arm_len * 0.66, 0.0), Vector2(1, 0), active_vec.x > 0)
	_draw_arrow(center + Vector2(0.0, -arm_len * 0.66), Vector2(0, -1), active_vec.y < 0)
	_draw_arrow(center + Vector2(0.0, arm_len * 0.66), Vector2(0, 1), active_vec.y > 0)

	# 6. Pivô central (zona morta neutra)
	draw_circle(center, DEADZONE_RADIUS * 0.64, Color(0.05, 0.09, 0.18, 0.94))
	draw_arc(center, DEADZONE_RADIUS * 0.64, 0.0, TAU, 18, Color(0.32, 0.48, 0.72, 0.65), 1.0, true)

	# 7. Indicador sutil da posição do polegar ao deslizar
	if is_pressed:
		var dot_col := Color(0.49, 0.95, 0.70, 0.78) if active_direction != "neutral" else Color(0.58, 0.72, 0.90, 0.45)
		draw_circle(center + thumb_local_offset, 4.0, dot_col)


func _draw_arrow(pos: Vector2, dir: Vector2, lit: bool) -> void:
	var perp := Vector2(-dir.y, dir.x)
	var tip := pos + dir * 5.0
	var b1 := pos - dir * 3.0 + perp * 4.5
	var b2 := pos - dir * 3.0 - perp * 4.5
	var col := Color(0.95, 1.0, 0.96, 1.0) if lit else Color(0.62, 0.78, 0.95, 0.85)
	draw_colored_polygon(PackedVector2Array([tip, b1, b2]), col)
