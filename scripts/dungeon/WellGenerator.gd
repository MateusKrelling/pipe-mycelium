class_name WellGenerator
extends Node3D
## Gera inimigos e pontos de coleta de água no Poço conforme a profundidade atual.

@export var enemy_scene: PackedScene = preload("res://scenes/entities/EnemyBase.tscn")
@export var enemy_spawn_count: int = 3

@onready var enemies_container: Node3D = $Enemies


func _ready() -> void:
	generate_sector(GameState.current_depth)


func generate_sector(depth_meters: float) -> void:
	for child: Node in enemies_container.get_children():
		child.queue_free()

	var eligible: Array[String] = DataManager.get_enemies_for_depth(depth_meters)
	if eligible.is_empty():
		eligible.append("shadow_crawler")

	var spawn_offsets: Array[Vector3] = [
		Vector3(-5.5, 0.1, -3.5),
		Vector3(5.5, 0.1, -2.5),
		Vector3(4.0, 0.1, 3.8),
		Vector3(-4.5, 0.1, 3.2),
	]

	for i: int in range(mini(enemy_spawn_count, spawn_offsets.size())):
		var enemy_inst: Node = enemy_scene.instantiate()
		if enemy_inst is EnemyAI:
			var e: EnemyAI = enemy_inst as EnemyAI
			e.enemy_id = eligible[i % eligible.size()]
			e.position = spawn_offsets[i]
			enemies_container.add_child(e)
