class_name CraftingSystem
extends Node3D
## Bancada de refino e artesanato: processa fungos em chás, fumos de cachimbo e poções.

var active_recipe_id: String = ""
var craft_elapsed: float = 0.0
var craft_duration: float = 0.0


func _ready() -> void:
	add_to_group("crafting_stations")


func _process(delta: float) -> void:
	if active_recipe_id.is_empty():
		return
	craft_elapsed += delta * GameState.get_tool_efficiency_multiplier()
	if craft_elapsed >= craft_duration:
		_complete_craft()


func can_craft(recipe_id: String) -> bool:
	var recipe: Dictionary = DataManager.get_recipe(recipe_id)
	if recipe.is_empty():
		return false
	var ingredients: Dictionary = recipe.get("ingredients", {})
	for ing_id: String in ingredients.keys():
		var req: int = int(ingredients[ing_id])
		if GameState.get_item_count(ing_id) < req:
			return false
	return true


func can_auto_craft() -> bool:
	if not active_recipe_id.is_empty():
		return false
	for recipe_id: String in DataManager.recipes.keys():
		if can_craft(recipe_id):
			return true
	return false


func start_craft(recipe_id: String) -> bool:
	if not active_recipe_id.is_empty() or not can_craft(recipe_id):
		return false
	var recipe: Dictionary = DataManager.get_recipe(recipe_id)
	var ingredients: Dictionary = recipe.get("ingredients", {})
	for ing_id: String in ingredients.keys():
		GameState.consume_item(ing_id, int(ingredients[ing_id]))
	active_recipe_id = recipe_id
	craft_elapsed = 0.0
	craft_duration = maxf(2.0, float(recipe.get("craft_time_sec", 15.0)))
	return true


func interact(_actor: Node, _is_manual: bool) -> void:
	if not active_recipe_id.is_empty():
		return
	for recipe_id: String in DataManager.recipes.keys():
		if can_craft(recipe_id):
			start_craft(recipe_id)
			return


func _complete_craft() -> void:
	var finished_id: String = active_recipe_id
	active_recipe_id = ""
	craft_elapsed = 0.0
	craft_duration = 0.0
	GameState.add_item(finished_id, 1)
	EventBus.recipe_crafted.emit(finished_id, 1)
