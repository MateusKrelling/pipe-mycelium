class_name GnomeAI
extends Node
## Máquina de Estados Finitos (FSM) autônoma para Bosque e O Poço.

enum State {
	IDLE_PIPE,
	MOVE_TO_TARGET,
	WORK_FARM,
	CRAFT_RESTOCK,
	DUNGEON_EXPLORE,
	DUNGEON_COMBAT,
	DUNGEON_EXTRACT,
}

var current_state: State = State.IDLE_PIPE
var target_node: Node3D = null
var target_position: Vector3 = Vector3.ZERO
var _decision_timer: float = 0.0
var _attack_cooldown: float = 0.0

const DECISION_INTERVAL: float = 0.45
const INTERACT_DISTANCE: float = 1.6
const ATTACK_RANGE: float = 2.1


func reset_state() -> void:
	current_state = State.IDLE_PIPE
	target_node = null
	_decision_timer = 0.0


func compute_ai_step(gnome: CharacterBody3D, delta: float) -> Dictionary:
	## Retorna um dicionário de intenção: { "velocity": Vector3, "action": String, "target": Node3D }
	var result: Dictionary = {
		"velocity": Vector3.ZERO,
		"action": "idle",
		"target": null,
	}

	_attack_cooldown = maxf(0.0, _attack_cooldown - delta)
	_decision_timer -= delta
	if _decision_timer <= 0.0:
		_decision_timer = DECISION_INTERVAL
		_evaluate_state(gnome)

	match current_state:
		State.IDLE_PIPE:
			result["action"] = "idle"
		State.MOVE_TO_TARGET:
			if is_instance_valid(target_node):
				target_position = target_node.global_position
				var dir: Vector3 = target_position - gnome.global_position
				dir.y = 0.0
				if dir.length() <= INTERACT_DISTANCE:
					current_state = State.WORK_FARM
					result["action"] = "work"
					result["target"] = target_node
				else:
					result["velocity"] = dir.normalized()
					result["action"] = "walk"
			else:
				current_state = State.IDLE_PIPE
		State.WORK_FARM:
			result["action"] = "work"
			result["target"] = target_node
			current_state = State.IDLE_PIPE
		State.CRAFT_RESTOCK:
			result["action"] = "work"
			result["target"] = target_node
			current_state = State.IDLE_PIPE
		State.DUNGEON_EXPLORE:
			var dir_exp: Vector3 = target_position - gnome.global_position
			dir_exp.y = 0.0
			if dir_exp.length() > 1.2:
				result["velocity"] = dir_exp.normalized()
				result["action"] = "walk"
			else:
				result["action"] = "work"
				result["target"] = target_node
		State.DUNGEON_COMBAT:
			if is_instance_valid(target_node):
				var dir_c: Vector3 = target_node.global_position - gnome.global_position
				dir_c.y = 0.0
				if dir_c.length() <= ATTACK_RANGE:
					if _attack_cooldown <= 0.0:
						_attack_cooldown = 0.8
						result["action"] = "attack"
						result["target"] = target_node
				else:
					result["velocity"] = dir_c.normalized()
					result["action"] = "walk"
			else:
				current_state = State.DUNGEON_EXPLORE
		State.DUNGEON_EXTRACT:
			result["action"] = "call_bucket"

	return result


func _evaluate_state(gnome: CharacterBody3D) -> void:
	if GameState.current_area == "forest":
		_evaluate_forest(gnome)
	else:
		_evaluate_well(gnome)


func _evaluate_forest(gnome: CharacterBody3D) -> void:
	## Prioridade no Bosque (GDD 3.2): regar > colher > reabastecer bancadas > descansar com cachimbo.
	var plots: Array[Node] = gnome.get_tree().get_nodes_in_group("farm_plots")

	# 1. Regar ou plantar canteiros que precisam de atenção
	for node: Node in plots:
		if node is Node3D and node.has_method("needs_water") and node.call("needs_water"):
			target_node = node as Node3D
			current_state = State.MOVE_TO_TARGET
			return

	# 2. Colher canteiros prontos
	for node: Node in plots:
		if node is Node3D and node.has_method("is_ready_to_harvest") and node.call("is_ready_to_harvest"):
			target_node = node as Node3D
			current_state = State.MOVE_TO_TARGET
			return

	# 3. Reabastecer bancadas de crafting
	if bool(GameState.idle_rules.get("auto_craft_enabled", true)):
		var stations: Array[Node] = gnome.get_tree().get_nodes_in_group("crafting_stations")
		for st: Node in stations:
			if st is Node3D and st.has_method("can_auto_craft") and st.call("can_auto_craft"):
				target_node = st as Node3D
				current_state = State.MOVE_TO_TARGET
				return

	# 4. Descansar com cachimbo
	target_node = null
	current_state = State.IDLE_PIPE


func _evaluate_well(gnome: CharacterBody3D) -> void:
	## Comportamento Idle no Poço (GDD 3.2): poção se HP < regra, extração se HP crítico, combate, coleta.
	var hp_ratio: float = GameState.gnome_hp / maxf(1.0, GameState.gnome_max_hp)
	var potion_threshold: float = float(GameState.idle_rules.get("auto_potion_hp_threshold", 0.40))
	var bucket_threshold: float = float(GameState.idle_rules.get("auto_bucket_hp_threshold", 0.25))

	if hp_ratio < potion_threshold and GameState.get_item_count("potion_crimson_elixir") > 0:
		if GameState.consume_item("potion_crimson_elixir", 1):
			GameState.heal_gnome(45.0)

	if hp_ratio < bucket_threshold:
		current_state = State.DUNGEON_EXTRACT
		return

	# Procura inimigos próximos
	var enemies: Array[Node] = gnome.get_tree().get_nodes_in_group("enemies")
	var closest_enemy: Node3D = null
	var closest_dist: float = 9.0
	for e: Node in enemies:
		if e is Node3D:
			var dist: float = gnome.global_position.distance_to((e as Node3D).global_position)
			if dist < closest_dist:
				closest_dist = dist
				closest_enemy = e as Node3D

	if closest_enemy != null:
		target_node = closest_enemy
		current_state = State.DUNGEON_COMBAT
		return

	# Procura aquíferos para bombear água
	var pools: Array[Node] = gnome.get_tree().get_nodes_in_group("aquifer_pools")
	for p: Node in pools:
		if p is Node3D:
			target_node = p as Node3D
			target_position = target_node.global_position
			current_state = State.DUNGEON_EXPLORE
			return

	current_state = State.IDLE_PIPE
