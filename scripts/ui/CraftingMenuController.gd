class_name CraftingMenuController
extends PanelContainer
## Menu de receitas, escambo (venda de itens) e upgrades estruturais.

@onready var list_container: VBoxContainer = $Margin/VBox/Scroll/ListContainer
@onready var close_button: Button = $Margin/VBox/Header/CloseButton


func _ready() -> void:
	close_button.pressed.connect(func() -> void: visible = false)
	EventBus.inventory_changed.connect(_rebuild)
	EventBus.gold_changed.connect(func(_g: int) -> void: _rebuild())
	EventBus.upgrade_purchased.connect(func(_u: String, _l: int) -> void: _rebuild())
	_rebuild()


func _rebuild() -> void:
	if list_container == null:
		return
	for child: Node in list_container.get_children():
		child.queue_free()

	# Seção de Receitas
	var r_title: Label = Label.new()
	r_title.text = "=== Bancada de Receitas ==="
	list_container.add_child(r_title)

	for recipe_id: String in DataManager.recipes.keys():
		var recipe: Dictionary = DataManager.recipes[recipe_id]
		var btn: Button = Button.new()
		var owned: int = GameState.get_item_count(recipe_id)
		btn.text = "%s (Possui: %d) — Vender: %dg" % [String(recipe.get("name", recipe_id)), owned, int(recipe.get("sell_value", 0))]
		btn.pressed.connect(func() -> void:
			if owned > 0:
				GameState.sell_item(recipe_id, 1)
			else:
				_craft_direct(recipe_id)
		)
		list_container.add_child(btn)

	# Seção de Upgrades
	var u_title: Label = Label.new()
	u_title.text = "=== Upgrades Estruturais ==="
	list_container.add_child(u_title)

	for upg_id: String in DataManager.upgrades.keys():
		var upg: Dictionary = DataManager.upgrades[upg_id]
		var level: int = int(GameState.upgrades.get(upg_id, 0))
		var max_lv: int = int(upg.get("max_level", 1))
		var cost: int = GameState.get_upgrade_cost(upg_id)
		var btn: Button = Button.new()
		if cost < 0:
			btn.text = "%s (Nv. %d/%d — MÁX)" % [String(upg.get("name", upg_id)), level, max_lv]
			btn.disabled = true
		else:
			btn.text = "%s (Nv. %d/%d) — %dg" % [String(upg.get("name", upg_id)), level, max_lv, cost]
			btn.disabled = GameState.gold < cost
			btn.pressed.connect(func() -> void: GameState.purchase_upgrade(upg_id))
		list_container.add_child(btn)


func _craft_direct(recipe_id: String) -> void:
	var recipe: Dictionary = DataManager.get_recipe(recipe_id)
	var ingredients: Dictionary = recipe.get("ingredients", {})
	for ing_id: String in ingredients.keys():
		if GameState.get_item_count(ing_id) < int(ingredients[ing_id]):
			return
	for ing_id: String in ingredients.keys():
		GameState.consume_item(ing_id, int(ingredients[ing_id]))
	GameState.add_item(recipe_id, 1)
	EventBus.recipe_crafted.emit(recipe_id, 1)
