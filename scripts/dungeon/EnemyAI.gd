class_name EnemyAI
extends CharacterBody3D
## Inimigo orientado a dados (enemies.json) com reação ao ruído do balde (bucket_noise_alert).

@export var enemy_id: String = "shadow_crawler"

@onready var sprite: Sprite3D = $Sprite3D

var max_hp: float = 40.0
var hp: float = 40.0
var damage: float = 8.0
var move_speed: float = 3.2
var aggro_on_bucket: bool = true
var drops: Dictionary = {}

var _is_aggro: bool = false
var _attack_cd: float = 0.0
var _target_gnome: Node3D = null

const AGGRO_RANGE: float = 7.0
const ATTACK_RANGE: float = 1.6


func _ready() -> void:
	add_to_group("enemies")
	_load_stats()
	EventBus.bucket_noise_alert.connect(_on_bucket_noise_alert)


func _load_stats() -> void:
	var data: Dictionary = DataManager.get_enemy(enemy_id)
	if data.is_empty():
		return
	max_hp = float(data.get("hp", 40.0))
	hp = max_hp
	damage = float(data.get("damage", 8.0))
	move_speed = float(data.get("speed", 65.0)) * 0.05
	aggro_on_bucket = bool(data.get("aggro_on_bucket_noise", true))
	drops = data.get("drops", {}).duplicate(true)

	var tex_path: String = "res://assets/sprites/enemies/%s/body.png" % enemy_id
	if sprite != null and ResourceLoader.exists(tex_path):
		sprite.texture = load(tex_path) as Texture2D


func _physics_process(delta: float) -> void:
	_attack_cd = maxf(0.0, _attack_cd - delta)
	if _target_gnome == null or not is_instance_valid(_target_gnome):
		var gnomes: Array[Node] = get_tree().get_nodes_in_group("gnome")
		if not gnomes.is_empty() and gnomes[0] is Node3D:
			_target_gnome = gnomes[0] as Node3D

	if _target_gnome == null:
		return

	var offset: Vector3 = _target_gnome.global_position - global_position
	offset.y = 0.0
	var dist: float = offset.length()

	if dist <= AGGRO_RANGE:
		_is_aggro = true

	if _is_aggro:
		if dist <= ATTACK_RANGE:
			velocity = Vector3.ZERO
			if _attack_cd <= 0.0:
				_attack_cd = 1.15
				if _target_gnome.has_method("take_damage"):
					_target_gnome.call("take_damage", damage)
		else:
			velocity = offset.normalized() * move_speed
			if sprite != null and absf(velocity.x) > 0.05:
				sprite.flip_h = velocity.x < 0.0
	else:
		velocity = Vector3.ZERO

	move_and_slide()


func _on_bucket_noise_alert(origin: Vector3, radius: float) -> void:
	if not aggro_on_bucket:
		return
	if global_position.distance_to(origin) <= radius:
		_is_aggro = true


func take_damage(amount: float) -> void:
	hp -= amount
	if sprite != null:
		sprite.modulate = Color(1.0, 0.35, 0.35, 1.0)
		var tw: Tween = create_tween()
		tw.tween_property(sprite, "modulate", Color.WHITE, 0.16)
	if hp <= 0.0:
		_die()


func _die() -> void:
	for fungus_id: String in drops.keys():
		var chance: float = float(drops[fungus_id])
		if randf() <= chance:
			GameState.add_expedition_spore(fungus_id, 1)
	queue_free()
