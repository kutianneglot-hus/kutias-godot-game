extends Node3D

## NYC Camera Controller and Manhattan Experience Manager
## Supports both Superhero Flight Mode and Street Pedestrian Walk Mode!

@export var fly_speed: float = 40.0
@export var fly_sprint_speed: float = 120.0
@export var walk_speed: float = 6.0
@export var walk_sprint_speed: float = 14.0
@export var mouse_sensitivity: float = 0.002
@export var mouse_y_inversion: float = -1.0

const CAMERA_MAX_PITCH: float = deg_to_rad(85)
const CAMERA_MIN_PITCH: float = deg_to_rad(-85)
const SIDEWALK_Y: float = 1.8

@onready var _camera_pitch: Camera3D = get_node_or_null("Camera3D")
var _sky3d: Node = null
var _time_flowing: bool = false
var _time_flow_speed: float = 0.5

var _is_walk_mode: bool = false
var _vertical_velocity: float = 0.0
var _head_bob_time: float = 0.0
var _spotlight: SpotLight3D = null

var _hud_layer: CanvasLayer
var _time_label: Label
var _info_label: Label
var _mode_label: Label
var _help_panel: PanelContainer


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	_sky3d = get_node_or_null("../Sky3D")
	_build_flashlight()
	_build_hud()
	
	# Start at Sunset (18.6) to showcase the breathtaking Manhattan sunset immediately!
	if _sky3d and "current_time" in _sky3d:
		_sky3d.current_time = 18.6


func _physics_process(delta: float) -> void:
	if _is_walk_mode:
		_process_walk_mode(delta)
	else:
		_process_fly_mode(delta)

	# Dynamic time progression
	if _time_flowing and _sky3d and "current_time" in _sky3d:
		var t: float = _sky3d.current_time + _time_flow_speed * delta
		if t >= 24.0:
			t -= 24.0
		_sky3d.current_time = t

	_update_hud()


func _process_fly_mode(delta: float) -> void:
	var speed := fly_sprint_speed if Input.is_key_pressed(KEY_SHIFT) else fly_speed
	position += get_camera_relative_input().normalized() * speed * delta


func _process_walk_mode(delta: float) -> void:
	var speed := walk_sprint_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed
	var input_dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W):
		input_dir -= global_transform.basis.z
	if Input.is_key_pressed(KEY_S):
		input_dir += global_transform.basis.z
	if Input.is_key_pressed(KEY_A):
		input_dir -= global_transform.basis.x
	if Input.is_key_pressed(KEY_D):
		input_dir += global_transform.basis.x
	
	input_dir.y = 0.0
	if input_dir.length_squared() > 0.001:
		input_dir = input_dir.normalized()
		_head_bob_time += delta * (14.0 if Input.is_key_pressed(KEY_SHIFT) else 8.5)
	
	# Horizontal movement
	position.x += input_dir.x * speed * delta
	position.z += input_dir.z * speed * delta

	# Jump and gravity
	if position.y <= SIDEWALK_Y + 0.05:
		position.y = SIDEWALK_Y
		_vertical_velocity = 0.0
		if Input.is_key_pressed(KEY_SPACE):
			_vertical_velocity = 8.5
	else:
		_vertical_velocity -= 22.0 * delta

	position.y += _vertical_velocity * delta
	if position.y < SIDEWALK_Y:
		position.y = SIDEWALK_Y
		_vertical_velocity = 0.0

	# Head bob
	if _camera_pitch:
		var bob := sin(_head_bob_time) * (0.08 if input_dir.length_squared() > 0.01 else 0.0)
		_camera_pitch.position.y = bob


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		rotation.y -= event.relative.x * mouse_sensitivity
		orthonormalize()
		if _camera_pitch:
			_camera_pitch.rotation.x += event.relative.y * mouse_sensitivity * mouse_y_inversion
			_camera_pitch.rotation.x = clamp(_camera_pitch.rotation.x, CAMERA_MIN_PITCH, CAMERA_MAX_PITCH)
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT and Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			get_viewport().set_input_as_handled()
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			if not _is_walk_mode:
				fly_speed = clamp(fly_speed + 5.0, 5.0, 300.0)
				fly_sprint_speed = fly_speed * 3.0
			return
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			if not _is_walk_mode:
				fly_speed = clamp(fly_speed - 5.0, 5.0, 300.0)
				fly_sprint_speed = fly_speed * 3.0
			return

	if event is InputEventKey and event.pressed:
		match event.keycode:
			KEY_1:
				_set_time(6.5) # Sunrise
			KEY_2:
				_set_time(12.0) # Noon
			KEY_3:
				_set_time(18.6) # Sunset
			KEY_4:
				_set_time(22.2) # Night
			KEY_T:
				_time_flowing = not _time_flowing
			KEY_V:
				_toggle_mode()
			KEY_F:
				_toggle_flashlight()
			KEY_F1:
				if _help_panel:
					_help_panel.visible = not _help_panel.visible
			KEY_F11:
				_toggle_fullscreen()
			KEY_ESCAPE:
				if Input.get_mouse_mode() == Input.MOUSE_MODE_VISIBLE:
					Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
				else:
					Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _toggle_mode() -> void:
	_is_walk_mode = not _is_walk_mode
	if _is_walk_mode:
		position.y = SIDEWALK_Y
		_vertical_velocity = 0.0
	else:
		if _camera_pitch:
			_camera_pitch.position.y = 0.0


func _toggle_flashlight() -> void:
	if _spotlight:
		_spotlight.visible = not _spotlight.visible


func _set_time(t: float) -> void:
	if _sky3d and "current_time" in _sky3d:
		_sky3d.current_time = t


func get_camera_relative_input() -> Vector3:
	var input_dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_A):
		input_dir -= global_transform.basis.x
	if Input.is_key_pressed(KEY_D):
		input_dir += global_transform.basis.x
	if Input.is_key_pressed(KEY_W):
		input_dir -= global_transform.basis.z
	if Input.is_key_pressed(KEY_S):
		input_dir += global_transform.basis.z
	if Input.is_key_pressed(KEY_E) or Input.is_key_pressed(KEY_SPACE):
		input_dir += Vector3.UP
	if Input.is_key_pressed(KEY_Q) or Input.is_key_pressed(KEY_CTRL):
		input_dir -= Vector3.UP
	return input_dir


func _toggle_fullscreen() -> void:
	if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN or \
		DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2(1280, 720))
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)


func _build_flashlight() -> void:
	_spotlight = SpotLight3D.new()
	_spotlight.name = "Flashlight"
	_spotlight.spot_range = 80.0
	_spotlight.spot_angle = 35.0
	_spotlight.light_energy = 3.5
	_spotlight.light_color = Color(1.0, 0.95, 0.85)
	_spotlight.visible = false
	if _camera_pitch:
		_camera_pitch.add_child(_spotlight)
	else:
		add_child(_spotlight)


func _build_hud() -> void:
	_hud_layer = CanvasLayer.new()
	_hud_layer.name = "NYCHud"
	add_child(_hud_layer)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	_hud_layer.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	var title := Label.new()
	title.text = "🗽 NEW YORK CITY — MANHATTAN SKYLINE"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	title.add_theme_constant_override("outline_size", 6)
	vbox.add_child(title)

	_mode_label = Label.new()
	_mode_label.add_theme_font_size_override("font_size", 15)
	_mode_label.add_theme_color_override("font_color", Color(0.4, 0.9, 1.0))
	_mode_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_mode_label.add_theme_constant_override("outline_size", 4)
	vbox.add_child(_mode_label)

	_time_label = Label.new()
	_time_label.add_theme_font_size_override("font_size", 16)
	_time_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.4))
	_time_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_time_label.add_theme_constant_override("outline_size", 5)
	vbox.add_child(_time_label)

	_info_label = Label.new()
	_info_label.add_theme_font_size_override("font_size", 14)
	_info_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_info_label.add_theme_constant_override("outline_size", 4)
	vbox.add_child(_info_label)

	_help_panel = PanelContainer.new()
	_help_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.06, 0.08, 0.82)
	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8
	_help_panel.add_theme_stylebox_override("panel", style)
	vbox.add_child(_help_panel)

	var p_margin := MarginContainer.new()
	p_margin.add_theme_constant_override("margin_left", 14)
	p_margin.add_theme_constant_override("margin_top", 10)
	p_margin.add_theme_constant_override("margin_right", 14)
	p_margin.add_theme_constant_override("margin_bottom", 10)
	_help_panel.add_child(p_margin)

	var help_txt := Label.new()
	help_txt.text = "Управление Нью-Йорком:
• WASD — движение по городу
• Мышь — свободный круговой обзор
• Shift — спринт / супер-полёт
• [V] — Переключить режим: Полёт ↔ Пешеход на тротуаре
• [F] — Фонарик / прожектор камеры
• Колёсико мыши — скорость полёта

Достопримечательности и реклама:
• Таймс-Сквер: экраны Google Pixel 9 Pro, Google Search, Google Gemini, NASDAQ, Coca-Cola, Lion King, Nike
• Улицы: интерактивные терминалы LinkNYC (Google Maps & Search), такси с шашечками, автобусы MTA

Время суток и атмосфера (Sky3D):
• [1] — Золотой рассвет (06:30)
• [2] — Яркий полдень (12:00)
• [3] — Манхэттенхендж / Закат (18:35)
• [4] — Ночной Нью-Йорк (22:15)
• [T] — Вкл / выкл течение времени
• [Esc] — курсор | [F1] — скрыть подсказку"
	help_txt.add_theme_font_size_override("font_size", 13)
	p_margin.add_child(help_txt)


func _update_hud() -> void:
	if _mode_label:
		if _is_walk_mode:
			_mode_label.text = "🚶 Режим: Пешеход на улице (Клавиша [V] — взлететь в режим полёта)"
		else:
			_mode_label.text = "🦅 Режим: Свободный полёт над городом (Клавиша [V] — спуститься на тротуар)"

	if _time_label and _sky3d and "current_time" in _sky3d:
		var ct: float = _sky3d.current_time
		var hours: int = int(ct)
		var mins: int = int(fmod(ct, 1.0) * 60.0)
		var period := "День"
		if ct >= 5.5 and ct < 8.0:
			period = "Рассвет / Golden Hour 🌅"
		elif ct >= 8.0 and ct < 17.5:
			period = "День ☀️"
		elif ct >= 17.5 and ct < 20.0:
			period = "Манхэттенский закат 🌇"
		else:
			period = "Ночной Нью-Йорк 🌃"

		var status := " (идёт время)" if _time_flowing else ""
		_time_label.text = "Время: %02d:%02d — %s%s" % [hours, mins, period, status]

	if _info_label:
		var fps := Engine.get_frames_per_second()
		var alt := global_position.y
		var cur_speed := (walk_sprint_speed if Input.is_key_pressed(KEY_SHIFT) else walk_speed) if _is_walk_mode else ((fly_sprint_speed if Input.is_key_pressed(KEY_SHIFT) else fly_speed))
		_info_label.text = "FPS: %d | Высота: %.1f м | Скорость: %.0f м/с" % [fps, alt, cur_speed]
