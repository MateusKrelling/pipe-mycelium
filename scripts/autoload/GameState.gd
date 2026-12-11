extends Node
## Mantém e valida variáveis de execução em tempo real de Pipe Mycelium.

const BASE_BUCKET_DESCENT_SEC: float = 8.0
const MIN_BUCKET_DESCENT_SEC: float = 2.0
const BASE_CARRY_CAPACITY: float = 20.0

var is_manual_mode: bool = false
var current_area: String = "forest" # "forest" ou "well"

var gold: int = 50
var water_stocks: Dictionary = {
	1: 12.0, # Água de Nascente
	2: 0.0,  # Água Mineral Turva
	3: 0.0,  # Água Abissal Pura
}

var inventory: Dictionary = {
	"fungus_lantern": 2,
}

# Loot temporário carregado na expedição atual do Poço
var expedition_water: Dictionary = {
	1: 0.0,
	2: 0.0,
	3: 0.0,
}
var expedition_spores: Dictionary = {}

var upgrades: Dictionary = {
	"pulley_gears": 0,
	"gnome_tools": 0,
	"backpack_capacity": 0,
}

var crafting_queue: Array[Dictionary] = []
var equipped_pipe_blend: String = ""
var active_buffs: Dictionary = {}

# Estado do Gnomo e do Poço
var gnome_max_hp: float = 100.0
var gnome_hp: float = 100.0
var current_depth: float = 5.0

# Regras configuráveis da IA Idle
var idle_rules: Dictionary = {
	"auto_potion_hp_threshold": 0.40,
	"auto_bucket_hp_threshold": 0.25,
	"auto_craft_enabled": true,
	"preferred_fungus": "fungus_lantern",
}


func set_manual_mode(enabled: bool) -> void:
	if is_manual_mode == enabled:
		return
	is_manual_mode = enabled
	EventBus.mode_changed.emit(is_manual_mode)


func toggle_manual_mode() -> void:
	set_manual_mode(not is_manual_mode)


func set_area(area_name: String) -> void:
	if current_area == area_name:
		return
	current_area = area_name
	EventBus.area_changed.emit(current_area)


func add_gold(amount: int) -> void:
	if amount == 0:
		return
	gold = maxi(0, gold + amount)
	EventBus.gold_changed.emit(gold)


func spend_gold(amount: int) -> bool:
	if amount < 0 or gold < amount:
		return false
	gold -= amount
	EventBus.gold_changed.emit(gold)
	return true


func add_item(item_id: String, quantity: int) -> void:
	if quantity <= 0:
		return
	inventory[item_id] = int(inventory.get(item_id, 0)) + quantity
	EventBus.inventory_changed.emit()


func consume_item(item_id: String, quantity: int) -> bool:
	var current_qty: int = int(inventory.get(item_id, 0))
	if quantity <= 0 or current_qty < quantity:
		return false
	var remaining: int = current_qty - quantity
	if remaining == 0:
		inventory.erase(item_id)
	else:
		inventory[item_id] = remaining
	EventBus.inventory_changed.emit()
	return true


func get_item_count(item_id: String) -> int:
	return int(inventory.get(item_id, 0))


func add_water(tier: int, amount: float) -> void:
	if amount <= 0.0 or not water_stocks.has(tier):
		return
	water_stocks[tier] = float(water_stocks[tier]) + amount
	EventBus.water_collected.emit(tier, amount)
	EventBus.inventory_changed.emit()


func consume_water(tier: int, amount: float) -> bool:
	if not water_stocks.has(tier) or amount <= 0.0:
		return false
	if float(water_stocks[tier]) < amount:
		return false
	water_stocks[tier] = float(water_stocks[tier]) - amount
	EventBus.inventory_changed.emit()
	return true


func add_expedition_water(tier: int, amount: float) -> void:
	if not expedition_water.has(tier) or amount <= 0.0:
		return
	var cap: float = get_carry_capacity()
	var current_total: float = get_expedition_water_total()
	var allowed: float = maxf(0.0, minf(amount, cap - current_total))
	if allowed <= 0.0:
		return
	expedition_water[tier] = float(expedition_water[tier]) + allowed
	EventBus.water_collected.emit(tier, allowed)
	EventBus.inventory_changed.emit()


func add_expedition_spore(fungus_id: String, quantity: int) -> void:
	if quantity <= 0:
		return
	expedition_spores[fungus_id] = int(expedition_spores.get(fungus_id, 0)) + quantity
	EventBus.inventory_changed.emit()


func get_expedition_water_total() -> float:
	var total: float = 0.0
	for tier: int in expedition_water.keys():
		total += float(expedition_water[tier])
	return total


func commit_expedition_loot() -> Dictionary:
	var summary: Dictionary = {
		"water": expedition_water.duplicate(true),
		"spores": expedition_spores.duplicate(true),
	}
	for tier: int in expedition_water.keys():
		var qty: float = float(expedition_water[tier])
		if qty > 0.0:
			water_stocks[tier] = float(water_stocks.get(tier, 0.0)) + qty
		expedition_water[tier] = 0.0

	for fungus_id: String in expedition_spores.keys():
		var qty: int = int(expedition_spores[fungus_id])
		if qty > 0:
			inventory[fungus_id] = int(inventory.get(fungus_id, 0)) + qty
	expedition_spores.clear()
	EventBus.inventory_changed.emit()
	EventBus.gnome_extracted.emit(summary)
	return summary


func apply_faint_penalty() -> Dictionary:
	## Penalidade de Derrota (GDD 3.3): perde 100% da água abissal e 50% dos esporos não processados.
	var lost_water: Dictionary = expedition_water.duplicate(true)
	for tier: int in expedition_water.keys():
		expedition_water[tier] = 0.0

	var kept_spores: Dictionary = {}
	for fungus_id: String in expedition_spores.keys():
		var qty: int = int(expedition_spores[fungus_id])
		var kept: int = int(floor(float(qty) * 0.5))
		if kept > 0:
			inventory[fungus_id] = int(inventory.get(fungus_id, 0)) + kept
			kept_spores[fungus_id] = kept
	expedition_spores.clear()

	gnome_hp = gnome_max_hp * 0.5
	EventBus.gnome_hp_changed.emit(gnome_hp, gnome_max_hp)
	EventBus.inventory_changed.emit()
	EventBus.gnome_fainted.emit()
	return {"lost_water": lost_water, "kept_spores": kept_spores}


func damage_gnome(amount: float) -> void:
	if amount <= 0.0:
		return
	gnome_hp = maxf(0.0, gnome_hp - amount)
	EventBus.gnome_hp_changed.emit(gnome_hp, gnome_max_hp)
	if gnome_hp <= 0.0:
		apply_faint_penalty()


func heal_gnome(amount: float) -> void:
	if amount <= 0.0:
		return
	gnome_hp = minf(gnome_max_hp, gnome_hp + amount)
	EventBus.gnome_hp_changed.emit(gnome_hp, gnome_max_hp)


func get_bucket_descent_time() -> float:
	var level: int = int(upgrades.get("pulley_gears", 0))
	var upg_data: Dictionary = DataManager.get_upgrade("pulley_gears")
	var reduction: float = float(upg_data.get("effect_per_level", 1.2)) * float(level)
	return maxf(MIN_BUCKET_DESCENT_SEC, BASE_BUCKET_DESCENT_SEC - reduction)


func get_tool_efficiency_multiplier() -> float:
	var level: int = int(upgrades.get("gnome_tools", 0))
	var upg_data: Dictionary = DataManager.get_upgrade("gnome_tools")
	return 1.0 + float(upg_data.get("effect_per_level", 0.2)) * float(level)


func get_carry_capacity() -> float:
	var level: int = int(upgrades.get("backpack_capacity", 0))
	var upg_data: Dictionary = DataManager.get_upgrade("backpack_capacity")
	return BASE_CARRY_CAPACITY + float(upg_data.get("effect_per_level", 10.0)) * float(level)


func get_upgrade_cost(upgrade_id: String) -> int:
	var upg_data: Dictionary = DataManager.get_upgrade(upgrade_id)
	if upg_data.is_empty():
		return -1
	var level: int = int(upgrades.get(upgrade_id, 0))
	var max_level: int = int(upg_data.get("max_level", 1))
	if level >= max_level:
		return -1
	var base_cost: float = float(upg_data.get("base_cost", 50))
	var mult: float = float(upg_data.get("cost_multiplier", 1.5))
	return int(round(base_cost * pow(mult, float(level))))


func purchase_upgrade(upgrade_id: String) -> bool:
	var cost: int = get_upgrade_cost(upgrade_id)
	if cost < 0 or not spend_gold(cost):
		return false
	var new_level: int = int(upgrades.get(upgrade_id, 0)) + 1
	upgrades[upgrade_id] = new_level
	EventBus.upgrade_purchased.emit(upgrade_id, new_level)
	return true


func sell_item(item_id: String, quantity: int = 1) -> int:
	if quantity <= 0 or get_item_count(item_id) < quantity:
		return 0
	var unit_value: int = 0
	if DataManager.fungi.has(item_id):
		unit_value = int(DataManager.fungi[item_id].get("sell_value", 5))
	elif DataManager.recipes.has(item_id):
		unit_value = int(DataManager.recipes[item_id].get("sell_value", 15))
	if unit_value <= 0:
		return 0
	if not consume_item(item_id, quantity):
		return 0
	var earned: int = unit_value * quantity
	add_gold(earned)
	EventBus.item_sold.emit(item_id, quantity, earned)
	return earned


func get_aquifer_tier_for_depth(depth_meters: float) -> int:
	if depth_meters <= 10.0:
		return 1
	if depth_meters <= 30.0:
		return 2
	return 3


func serialize() -> Dictionary:
	return {
		"gold": gold,
		"water_stocks": {
			"1": float(water_stocks.get(1, 0.0)),
			"2": float(water_stocks.get(2, 0.0)),
			"3": float(water_stocks.get(3, 0.0)),
		},
		"inventory": inventory.duplicate(true),
		"upgrades": upgrades.duplicate(true),
		"equipped_pipe_blend": equipped_pipe_blend,
		"gnome_hp": gnome_hp,
		"current_depth": current_depth,
		"idle_rules": idle_rules.duplicate(true),
	}


func deserialize(data: Dictionary) -> void:
	gold = int(data.get("gold", 50))
	var saved_water: Dictionary = data.get("water_stocks", {})
	water_stocks[1] = float(saved_water.get("1", 12.0))
	water_stocks[2] = float(saved_water.get("2", 0.0))
	water_stocks[3] = float(saved_water.get("3", 0.0))
	inventory = data.get("inventory", {"fungus_lantern": 2}).duplicate(true)
	upgrades = data.get("upgrades", upgrades).duplicate(true)
	equipped_pipe_blend = String(data.get("equipped_pipe_blend", ""))
	gnome_hp = clampf(float(data.get("gnome_hp", gnome_max_hp)), 1.0, gnome_max_hp)
	current_depth = maxf(1.0, float(data.get("current_depth", 5.0)))
	var saved_rules: Dictionary = data.get("idle_rules", {})
	for key: String in saved_rules.keys():
		idle_rules[key] = saved_rules[key]
	EventBus.gold_changed.emit(gold)
	EventBus.gnome_hp_changed.emit(gnome_hp, gnome_max_hp)
	EventBus.inventory_changed.emit()
