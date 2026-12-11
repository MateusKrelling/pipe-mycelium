extends Node
## Carrega, analisa e valida a integridade referencial dos arquivos JSON em res://data/.

const DATA_PATHS: Dictionary = {
	"fungi": "res://data/fungi.json",
	"recipes": "res://data/recipes.json",
	"enemies": "res://data/enemies.json",
	"upgrades": "res://data/upgrades.json",
	"asset_manifest": "res://data/asset_manifest.json",
}

var fungi: Dictionary = {}
var recipes: Dictionary = {}
var enemies: Dictionary = {}
var upgrades: Dictionary = {}
var asset_manifest: Dictionary = {}
var is_loaded: bool = false


func _ready() -> void:
	load_all_data()


func load_all_data() -> void:
	fungi = _load_json_dict(DATA_PATHS["fungi"])
	recipes = _load_json_dict(DATA_PATHS["recipes"])
	enemies = _load_json_dict(DATA_PATHS["enemies"])
	upgrades = _load_json_dict(DATA_PATHS["upgrades"])
	asset_manifest = _load_json_dict(DATA_PATHS["asset_manifest"])
	_validate_references()
	is_loaded = true


func _load_json_dict(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		push_error("DataManager: arquivo ausente em %s" % path)
		return {}
	var raw_text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(raw_text)
	if parsed is Dictionary:
		return parsed as Dictionary
	push_error("DataManager: JSON inválido ou não-dicionário em %s" % path)
	return {}


func _validate_references() -> void:
	for recipe_id: String in recipes.keys():
		var recipe: Dictionary = recipes[recipe_id]
		var ingredients: Dictionary = recipe.get("ingredients", {})
		for ing_id: String in ingredients.keys():
			if not fungi.has(ing_id):
				push_warning("DataManager: receita '%s' referencia fungo inexistente '%s'" % [recipe_id, ing_id])

	for enemy_id: String in enemies.keys():
		var enemy: Dictionary = enemies[enemy_id]
		var drops: Dictionary = enemy.get("drops", {})
		for drop_id: String in drops.keys():
			if not fungi.has(drop_id):
				push_warning("DataManager: inimigo '%s' referencia drop inexistente '%s'" % [enemy_id, drop_id])


func get_fungus(fungus_id: String) -> Dictionary:
	return fungi.get(fungus_id, {})


func get_recipe(recipe_id: String) -> Dictionary:
	return recipes.get(recipe_id, {})


func get_enemy(enemy_id: String) -> Dictionary:
	return enemies.get(enemy_id, {})


func get_upgrade(upgrade_id: String) -> Dictionary:
	return upgrades.get(upgrade_id, {})


func get_enemies_for_depth(depth_meters: float) -> Array[String]:
	var eligible: Array[String] = []
	for enemy_id: String in enemies.keys():
		var enemy_data: Dictionary = enemies[enemy_id]
		if float(enemy_data.get("min_depth", 0.0)) <= depth_meters:
			eligible.append(enemy_id)
	return eligible
