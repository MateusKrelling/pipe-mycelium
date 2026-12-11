class_name GnomeController
extends CharacterBody3D
## Controlador principal do Gnomo em 2.5D, integrando PlayerInputController e GnomeAI.

@export var move_speed: float = 5.5
@export var dash_speed: float = 13.5
@export var dash_duration: float = 0.22
@export var dash_cooldown: float = 0.85
@export var base_attack_damage: float = 14.0

@onready var input_controller: PlayerInputController = $PlayerInputController
@onready var ai_controller: GnomeAI = $GnomeAI
@onready var visual_sprite: Sprite3D = $BillboardSprite

var is_dashing: bool = false
var is_invulnerable: bool = false
var _dash_timer: float = 0.0
var _dash_cd_timer: float = 0.0
var _dash_dir: Vector3 = Vector3.RIGHT
var _current_anim: String = "idle"
var _anim_frame_timer: float = 0.0
var is_riding_bucket: bool = false


func _ready() -> void:
	add_to_group("gnome")
	input_controller.interact_requested.connect(_on_manual_interact)
	input_controller.attack_requested.connect(_on_manual_attack)
	input_controller.dash_requested.connect(_on_manual_dash)
	input_controller.bucket_call_requested.connect(_on_bucket_call_requested)
	EventBus.mode_changed.connect(_on_mode_changed)


func _physics_process(delta: float) -> void:
	if is_riding_bucket:
		velocity = Vector3.ZERO
		_play_rig_animation("ride_bucket")
		return

	_dash_cd_timer = maxf(0.0, _dash_cd_timer - delta)

	if is_dashing:
		_dash_timer -= delta
		velocity = _dash_dir * dash_speed
		move_and_slide()
		if _dash_timer <= 0.0:
			is_dashing = false
			is_invulnerable = false
		return

	if GameState.is_manual_mode:
		_process_manual(delta)
	else:
		_process_idle_ai(delta)

	move_and_slide()


func _process_manual(_delta: float) -> void:
	var dir: Vector3 = input_controller.move_vector
	velocity = dir * move_speed
	if dir.length_squared() > 0.01:
		_update_facing(dir.x)
		_play_rig_animation("walk")
	else:
		_play_rig_animation("idle")


func _process_idle_ai(delta: float) -> void:
	var step: Dictionary = ai_controller.compute_ai_step(self, delta)
	var dir: Vector3 = step.get("velocity", Vector3.ZERO)
	var action: String = String(step.get("action", "idle"))
	var target: Node3D = step.get("target", null)

	velocity = dir * (move_speed * 0.85)
	if dir.length_squared() > 0.01:
		_update_facing(dir.x)

	match action:
		"walk":
			_play_rig_animation("walk")
		"work":
			_play_rig_animation("work")
			if is_instance_valid(target) and target.has_method("interact"):
				target.call("interact", self, false)
		"attack":
			_play_rig_animation("attack")
			if is_instance_valid(target) and target.has_method("take_damage"):
				var dmg: float = base_attack_damage * GameState.get_tool_efficiency_multiplier()
				target.call("take_damage", dmg)
		"call_bucket":
			_play_rig_animation("call_bucket")
			EventBus.bucket_called.emit(GameState.current_depth)
		_:
			_play_rig_animation("idle")


func _on_manual_interact() -> void:
	## Interage com o objeto interativo mais próximo (bônus de 20% na velocidade no modo manual).
	var groups: Array[String] = ["farm_plots", "crafting_stations", "aquifer_pools", "well_entrance"]
	var best_node: Node3D = null
	var best_dist: float = 2.6
	for g: String in groups:
		for n: Node in get_tree().get_nodes_in_group(g):
			if n is Node3D:
				var d: float = global_position.distance_to((n as Node3D).global_position)
				if d < best_dist:
					best_dist = d
					best_node = n as Node3D
	if best_node != null and best_node.has_method("interact"):
		_play_rig_animation("work")
		best_node.call("interact", self, true)


func _on_manual_attack(_dir: Vector3) -> void:
	_play_rig_animation("attack")
	var dmg: float = base_attack_damage * GameState.get_tool_efficiency_multiplier()
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if e is Node3D and global_position.distance_to((e as Node3D).global_position) <= 2.6:
			if e.has_method("take_damage"):
				e.call("take_damage", dmg)


func _on_manual_dash(dir: Vector3) -> void:
	if _dash_cd_timer > 0.0 or is_dashing:
		return
	is_dashing = true
	is_invulnerable = true
	_dash_timer = dash_duration
	_dash_cd_timer = dash_cooldown
	_dash_dir = dir.normalized() if dir.length_squared() > 0.01 else Vector3.RIGHT


func _on_bucket_call_requested() -> void:
	if GameState.current_area == "well":
		_play_rig_animation("call_bucket")
		EventBus.bucket_called.emit(GameState.current_depth)


func _on_mode_changed(is_manual: bool) -> void:
	if not is_manual:
		ai_controller.reset_state()


func take_damage(amount: float) -> void:
	if is_invulnerable or is_riding_bucket:
		return
	_play_rig_animation("hurt")
	GameState.damage_gnome(amount)


func _update_facing(x_dir: float) -> void:
	if absf(x_dir) > 0.05 and visual_sprite != null:
		visual_sprite.flip_h = x_dir < 0.0


func _play_rig_animation(anim_name: String) -> void:
	_current_anim = anim_name
	if visual_sprite == null:
		return
	if anim_name == "hurt":
		visual_sprite.modulate = Color(1.0, 0.4, 0.4, 1.0)
		var tw: Tween = create_tween()
		tw.tween_property(visual_sprite, "modulate", Color.WHITE, 0.16)
		return
	var fps: float = 16.0 if anim_name in ["walk", "work", "attack"] else 10.0
	_anim_frame_timer += get_physics_process_delta_time() * fps
	if visual_sprite.hframes > 1:
		visual_sprite.frame = int(_anim_frame_timer) % visual_sprite.hframes
