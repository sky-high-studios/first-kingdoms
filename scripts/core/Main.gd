extends Node2D

const RESOURCE_TYPES := ["wood", "food", "stone", "gold"]
const MAP_SIZE := Vector2(2600, 1700)
const SELECT_COLOR := Color(1.0, 0.92, 0.35, 1.0)
const PLAYER := "player"
const ENEMY := "enemy"

var units: Array[Dictionary] = []
var buildings: Array[Dictionary] = []
var resource_nodes: Array[Dictionary] = []
var projectiles: Array[Dictionary] = []
var selected_units: Array[int] = []
var selected_building := -1
var hovered_world := Vector2.ZERO
var resources := {
	PLAYER: {"wood": 220, "food": 180, "stone": 120, "gold": 80},
	ENEMY: {"wood": 500, "food": 500, "stone": 250, "gold": 160}
}
var camera_pos := Vector2(560, 690)
var zoom := 1.0
var drag_start := Vector2.ZERO
var drag_current := Vector2.ZERO
var dragging := false
var next_id := 1
var build_mode := ""
var notice := "Select villagers. Right-click trees, berries, stone, or gold to gather."
var game_over := false
var enemy_timer := 0.0
var match_time := 0.0
var steward_timer := 2.0
var steward_hint := "Steward: gather wood, food, stone, and gold before the first raid."
var last_enemy_tactic := "opening"
var post_match_recap := ""
var train_queue: Array[Dictionary] = []
var font := ThemeDB.fallback_font
var stats := {
	"houses_built": 0,
	"farms_built": 0,
	"barracks_built": 0,
	"buildings_completed": 0,
	"repairs_done": 0,
	"villagers_trained": 0,
	"spearmen_trained": 0,
	"first_barracks_time": -1.0,
	"population_block_events": 0,
	"failed_placements": 0,
	"enemy_raids": 0,
	"resources_returned": {"wood": 0, "food": 0, "stone": 0, "gold": 0}
}

var unit_defs := {}
var building_defs := {}

func _ready() -> void:
	set_process(true)
	_load_data()
	_seed_map()


func _process(delta: float) -> void:
	match_time += delta
	_update_camera(delta)
	_update_units(delta)
	_update_training(delta)
	_update_enemy_ai(delta)
	_update_steward(delta)
	_check_game_over()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if game_over:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_handle_key(event)
	if event.is_action_pressed("build_house"):
		_start_build_mode("house")
	if event.is_action_pressed("build_barracks"):
		_start_build_mode("barracks")
	if event.is_action_pressed("train_spearman"):
		_train_from_selected("spearman")
	if event.is_action_pressed("capture_screenshot"):
		get_viewport().get_texture().get_image().save_png("res://captures/first-kingdoms-slice.png")
		notice = "Captured first-kingdoms-slice.png"
	if event is InputEventMouseButton:
		_handle_mouse_button(event)
	if event is InputEventMouseMotion:
		hovered_world = _screen_to_world(event.position)
		drag_current = _screen_to_world(event.position)


func _handle_key(event: InputEventKey) -> void:
	match event.keycode:
		KEY_V:
			_train_from_selected("villager")
		KEY_L:
			_start_build_mode("lumber_camp")
		KEY_M:
			_start_build_mode("mining_camp")
		KEY_F:
			_start_build_mode("mill")
		KEY_R:
			_start_build_mode("farm")


func _draw() -> void:
	_draw_world()
	_draw_resources()
	_draw_buildings()
	_draw_units()
	_draw_selection_box()
	_draw_hud()


func _load_data() -> void:
	unit_defs = _load_json("res://data/units.json")
	building_defs = _load_json("res://data/buildings.json")


func _load_json(path: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(path)
	if text == "":
		return {}
	var parsed = JSON.parse_string(text)
	return parsed if typeof(parsed) == TYPE_DICTIONARY else {}


func _seed_map() -> void:
	_add_building(PLAYER, "town_center", Vector2(420, 840), true)
	_add_building(PLAYER, "house", Vector2(310, 730), true)
	_add_building(PLAYER, "lumber_camp", Vector2(505, 620), true)
	_add_building(ENEMY, "town_center", Vector2(2030, 830), true)
	_add_building(ENEMY, "barracks", Vector2(1900, 720), true)
	_add_building(ENEMY, "house", Vector2(2125, 735), true)
	for offset in [Vector2(-42, -24), Vector2(18, -42), Vector2(-12, 36), Vector2(52, 26)]:
		_add_unit(PLAYER, "villager", Vector2(420, 840) + offset)
	_add_unit(PLAYER, "scout", Vector2(520, 760))
	for offset in [Vector2(-64, -30), Vector2(12, -42), Vector2(58, 24)]:
		_add_unit(ENEMY, "villager", Vector2(2030, 830) + offset)
	for offset in [Vector2(-95, 80), Vector2(-58, 112)]:
		_add_unit(ENEMY, "spearman", Vector2(2030, 830) + offset)
	_seed_resource_cluster("wood", Vector2(210, 520), 12)
	_seed_resource_cluster("wood", Vector2(650, 555), 10)
	_seed_resource_cluster("food", Vector2(295, 1040), 8)
	_seed_resource_cluster("stone", Vector2(765, 930), 6)
	_seed_resource_cluster("gold", Vector2(850, 710), 5)
	_seed_resource_cluster("wood", Vector2(1850, 1050), 12)
	_seed_resource_cluster("food", Vector2(2130, 1040), 7)
	_seed_resource_cluster("stone", Vector2(1810, 620), 5)
	_seed_resource_cluster("gold", Vector2(2200, 600), 5)


func _seed_resource_cluster(kind: String, center: Vector2, count: int) -> void:
	for i in range(count):
		var angle := TAU * float(i) / float(count)
		var radius := 34.0 + float((i * 19) % 62)
		resource_nodes.append({
			"id": _next_id(),
			"type": kind,
			"pos": center + Vector2(cos(angle), sin(angle)) * radius,
			"amount": 120 if kind == "wood" else 180,
			"radius": 18 if kind == "wood" else 15
		})


func _add_unit(owner: String, unit_type: String, pos: Vector2) -> int:
	var def: Dictionary = unit_defs.get(unit_type, {})
	var id := _next_id()
	units.append({
		"id": id,
		"owner": owner,
		"type": unit_type,
		"pos": pos,
		"target": pos,
		"hp": int(def.get("hp", 50)),
		"max_hp": int(def.get("hp", 50)),
		"carry_type": "",
		"carry_amount": 0,
		"task": "idle",
		"resource_id": -1,
		"build_id": -1,
		"attack_id": -1,
		"attack_kind": "",
		"cooldown": 0.0
	})
	return id


func _add_building(owner: String, building_type: String, pos: Vector2, free := false) -> int:
	var def: Dictionary = building_defs.get(building_type, {})
	if not free and not _spend(owner, def.get("cost", {})):
		notice = "Need resources for %s." % _display_building(building_type)
		return -1
	var id := _next_id()
	var hp := int(def.get("hp", 200))
	if owner == PLAYER:
		hp = int(float(hp) * 1.12)
	var build_time := float(def.get("build_time", 8.0))
	var complete := free
	var starting_hp := hp if complete else maxi(1, int(float(hp) * 0.22))
	buildings.append({
		"id": id,
		"owner": owner,
		"type": building_type,
		"pos": pos,
		"hp": starting_hp,
		"max_hp": hp,
		"complete": complete,
		"build_progress": build_time if complete else 0.0,
		"build_time": build_time
	})
	if bool(def.get("food_source", false)) and complete:
		_add_farm_food_source(id)
	if owner == PLAYER and not free:
		if building_type == "house":
			stats.houses_built += 1
		if building_type == "farm":
			stats.farms_built += 1
		if building_type == "barracks":
			stats.barracks_built += 1
			if float(stats.first_barracks_time) < 0:
				stats.first_barracks_time = match_time
	return id


func _complete_building(building: Dictionary) -> void:
	if bool(building.get("complete", true)):
		return
	building.complete = true
	building.build_progress = float(building.get("build_time", 8.0))
	building.hp = int(building.max_hp)
	if bool(building_defs.get(building.type, {}).get("food_source", false)):
		_add_farm_food_source(int(building.id))
	if building.owner == PLAYER:
		stats.buildings_completed = int(stats.buildings_completed) + 1
		notice = "%s complete." % _display_building(building.type)


func _add_farm_food_source(building_id: int) -> void:
	var building := _building_by_id(building_id)
	if building.is_empty():
		return
	for node in resource_nodes:
		if str(node.get("source", "")) == "farm" and int(node.get("building_id", -1)) == building_id:
			return
	var def: Dictionary = building_defs.get(building.type, {})
	resource_nodes.append({
		"id": _next_id(),
		"type": "food",
		"source": "farm",
		"building_id": building_id,
		"owner": building.owner,
		"pos": building.pos + Vector2(0, 8),
		"amount": int(def.get("food_amount", 300)),
		"radius": 18
	})


func _handle_mouse_button(event: InputEventMouseButton) -> void:
	var world := _screen_to_world(event.position)
	if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
		zoom = clamp(zoom * 1.08, 0.65, 1.8)
	if event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
		zoom = clamp(zoom / 1.08, 0.65, 1.8)
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if build_mode != "":
				_place_building(build_mode, world)
				return
			dragging = true
			drag_start = world
			drag_current = world
		else:
			if dragging:
				dragging = false
				_finish_selection(world)
	if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
		if build_mode != "":
			build_mode = ""
			notice = "Build cancelled."
		else:
			_issue_right_click(world)


func _finish_selection(world: Vector2) -> void:
	selected_units.clear()
	selected_building = -1
	if drag_start.distance_to(world) > 8.0:
		var rect := Rect2(drag_start, world - drag_start).abs()
		for unit in units:
			if unit.owner == PLAYER and rect.has_point(unit.pos):
				selected_units.append(unit.id)
		notice = "%d unit(s) selected." % selected_units.size()
		return
	var unit_id := _unit_at(world, PLAYER)
	if unit_id != -1:
		selected_units.append(unit_id)
		notice = "%s selected." % _display_unit(_unit_by_id(unit_id).type)
		return
	selected_building = _building_at(world, PLAYER)
	if selected_building != -1:
		notice = "%s selected. Press T if it can train." % _display_building(_building_by_id(selected_building).type)
	else:
		notice = "Nothing selected."


func _issue_right_click(world: Vector2) -> void:
	if selected_units.is_empty():
		return
	var enemy_unit := _unit_at(world, ENEMY)
	var enemy_building := _building_at(world, ENEMY)
	var own_building := _building_at(world, PLAYER)
	var resource_id := _resource_at(world)
	for id in selected_units:
		var unit := _unit_by_id(id)
		if unit.is_empty():
			continue
		if enemy_unit != -1:
			_set_unit_attack(unit, "unit", enemy_unit)
		elif enemy_building != -1:
			_set_unit_attack(unit, "building", enemy_building)
		elif own_building != -1 and unit.type == "villager":
			_set_unit_construct(unit, own_building)
		elif resource_id != -1 and unit.type == "villager":
			unit.task = "gather"
			unit.resource_id = resource_id
			unit.build_id = -1
			unit.target = _resource_by_id(resource_id).pos
			unit.attack_id = -1
		else:
			unit.task = "move"
			unit.target = world
			unit.build_id = -1
			unit.attack_id = -1
	notice = "Command issued."


func _set_unit_attack(unit: Dictionary, attack_kind: String, target_id: int) -> void:
	unit.task = "attack"
	unit.attack_kind = attack_kind
	unit.attack_id = target_id
	unit.build_id = -1
	var target := _target_position(attack_kind, target_id)
	unit.target = target


func _set_unit_construct(unit: Dictionary, building_id: int) -> void:
	var building := _building_by_id(building_id)
	if building.is_empty():
		return
	unit.task = "construct"
	unit.build_id = building_id
	unit.resource_id = -1
	unit.attack_id = -1
	unit.target = building.pos
	if bool(building.get("complete", true)) and int(building.hp) >= int(building.max_hp):
		notice = "%s is already sound." % _display_building(building.type)
	else:
		notice = "Villager assigned to %s." % _display_building(building.type)


func _start_build_mode(kind: String) -> void:
	var has_builder := false
	for id in selected_units:
		var unit := _unit_by_id(id)
		if not unit.is_empty() and unit.type == "villager":
			has_builder = true
	if not has_builder:
		notice = "Select a villager before building."
		return
	build_mode = kind
	notice = "Place %s with left click. Right click cancels." % _display_building(kind)


func _place_building(kind: String, pos: Vector2) -> void:
	if not _can_place_building(kind, pos):
		stats.failed_placements += 1
		notice = "Cannot place %s there." % _display_building(kind)
		return
	var building_id := _add_building(PLAYER, kind, pos)
	if building_id == -1:
		return
	for id in selected_units:
		var unit := _unit_by_id(id)
		if not unit.is_empty() and unit.type == "villager":
			_set_unit_construct(unit, building_id)
	build_mode = ""
	notice = "Placed %s foundation. Villagers will build it." % _display_building(kind)


func _train_from_selected(unit_type: String) -> void:
	if selected_building == -1:
		notice = "Select a production building first."
		return
	var building := _building_by_id(selected_building)
	if not bool(building.get("complete", true)):
		notice = "%s is still under construction." % _display_building(building.type)
		return
	var def: Dictionary = building_defs.get(building.type, {})
	var trains: Array = def.get("trains", [])
	if not trains.has(unit_type):
		notice = "%s cannot train %s." % [_display_building(building.type), _display_unit(unit_type)]
		return
	if _population_used(PLAYER) + int(unit_defs[unit_type].get("population", 1)) > _population_cap(PLAYER):
		stats.population_block_events += 1
		notice = "Build houses for more population."
		return
	if not _spend(PLAYER, unit_defs[unit_type].get("cost", {})):
		notice = "Need resources for %s." % _display_unit(unit_type)
		return
	train_queue.append({"owner": PLAYER, "type": unit_type, "building_id": selected_building, "time": _train_time(unit_type)})
	notice = "Training %s." % _display_unit(unit_type)


func _update_units(delta: float) -> void:
	for unit in units:
		unit.cooldown = maxf(0.0, float(unit.cooldown) - delta)
		if unit.task == "gather":
			_update_gatherer(unit, delta)
		elif unit.task == "construct":
			_update_constructor(unit, delta)
		elif unit.task == "attack":
			_update_attacker(unit, delta)
		else:
			_move_toward(unit, unit.target, delta)
	_remove_dead()


func _update_gatherer(unit: Dictionary, delta: float) -> void:
	var node := _resource_by_id(int(unit.resource_id))
	if node.is_empty() or int(node.amount) <= 0:
		unit.task = "idle"
		return
	if int(unit.carry_amount) >= 10:
		var dropoff := _nearest_dropoff(unit.owner, unit.carry_type, unit.pos)
		if dropoff.is_empty():
			unit.task = "idle"
			return
		if unit.pos.distance_to(dropoff.pos) < 34:
			resources[unit.owner][unit.carry_type] += int(unit.carry_amount)
			if unit.owner == PLAYER:
				stats.resources_returned[unit.carry_type] = int(stats.resources_returned.get(unit.carry_type, 0)) + int(unit.carry_amount)
			unit.carry_amount = 0
			unit.target = node.pos
		else:
			_move_toward(unit, dropoff.pos, delta)
		return
	if unit.pos.distance_to(node.pos) > 25:
		_move_toward(unit, node.pos, delta)
		return
	if unit.cooldown <= 0:
		var amount := 2
		if node.type == "stone" and unit.owner == PLAYER:
			amount = 3
		node.amount = max(0, int(node.amount) - amount)
		unit.carry_type = node.type
		unit.carry_amount = int(unit.carry_amount) + amount
		unit.cooldown = 0.55


func _update_constructor(unit: Dictionary, delta: float) -> void:
	var building := _building_by_id(int(unit.build_id))
	if building.is_empty():
		unit.task = "idle"
		unit.build_id = -1
		return
	var def: Dictionary = building_defs.get(building.type, {})
	var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
	var work_range := maxf(size.x, size.y) * 0.58 + 18.0
	if unit.pos.distance_to(building.pos) > work_range:
		_move_toward(unit, building.pos, delta)
		return
	if not bool(building.get("complete", true)):
		var build_time := maxf(1.0, float(building.get("build_time", 8.0)))
		building.build_progress = minf(build_time, float(building.build_progress) + delta)
		var progress_ratio := clampf(float(building.build_progress) / build_time, 0.0, 1.0)
		building.hp = maxi(int(building.hp), int(float(building.max_hp) * (0.22 + progress_ratio * 0.78)))
		if progress_ratio >= 1.0:
			_complete_building(building)
			unit.task = "idle"
			unit.build_id = -1
		return
	if int(building.hp) < int(building.max_hp):
		var repaired := mini(int(building.max_hp) - int(building.hp), int(24.0 * delta) + 1)
		building.hp = int(building.hp) + repaired
		if unit.owner == PLAYER:
			stats.repairs_done = int(stats.repairs_done) + repaired
		return
	unit.task = "idle"
	unit.build_id = -1


func _update_attacker(unit: Dictionary, delta: float) -> void:
	var target_pos := _target_position(unit.attack_kind, int(unit.attack_id))
	if target_pos == Vector2.INF:
		unit.task = "idle"
		return
	var range := float(unit_defs[unit.type].get("attack_range", 20))
	if unit.pos.distance_to(target_pos) > range:
		_move_toward(unit, target_pos, delta)
		return
	if unit.cooldown <= 0:
		var damage := int(unit_defs[unit.type].get("damage", 4))
		_damage_target(unit.attack_kind, int(unit.attack_id), damage)
		unit.cooldown = 0.9


func _move_toward(unit: Dictionary, target: Vector2, delta: float) -> void:
	var distance: float = unit.pos.distance_to(target)
	if distance < 2:
		unit.pos = target
		return
	var speed := float(unit_defs[unit.type].get("speed", 70))
	unit.pos = unit.pos.move_toward(target, speed * delta)


func _update_training(delta: float) -> void:
	for item in train_queue:
		item.time = float(item.time) - delta
	for item in train_queue.duplicate():
		if float(item.time) > 0:
			continue
		var building := _building_by_id(int(item.building_id))
		if not building.is_empty():
			var spawn: Vector2 = building.pos + Vector2(70, 54).rotated(randf() * TAU)
			_add_unit(item.owner, item.type, spawn)
			if item.owner == PLAYER:
				if item.type == "villager":
					stats.villagers_trained += 1
				if item.type == "spearman":
					stats.spearmen_trained += 1
		train_queue.erase(item)


func _update_enemy_ai(delta: float) -> void:
	enemy_timer -= delta
	if enemy_timer > 0:
		return
	enemy_timer = 5.0
	var enemy_tc := _first_building(ENEMY, "town_center")
	if enemy_tc.is_empty():
		return
	var enemy_units := _units_for(ENEMY)
	if enemy_units.size() < 10 and _spend(ENEMY, {"food": 45, "wood": 20}):
		_add_unit(ENEMY, "spearman", enemy_tc.pos + Vector2(randf_range(-90, 90), randf_range(-90, 90)))
	var player_tc := _first_building(PLAYER, "town_center")
	if player_tc.is_empty():
		return
	last_enemy_tactic = _choose_enemy_tactic()
	var target_kind := "building"
	var target_id := int(player_tc.id)
	if last_enemy_tactic == "punish_lumber":
		var lumber := _nearest_player_building("lumber_camp", enemy_tc.pos)
		if not lumber.is_empty():
			target_id = int(lumber.id)
	if last_enemy_tactic == "punish_greed":
		var worker := _nearest_player_unit("villager", enemy_tc.pos)
		if not worker.is_empty():
			target_kind = "unit"
			target_id = int(worker.id)
	if last_enemy_tactic == "defend":
		target_id = int(enemy_tc.id)
		target_kind = "building"
	stats.enemy_raids += 1
	for unit in enemy_units:
		if unit.type == "spearman":
			if last_enemy_tactic == "defend":
				unit.task = "move"
				unit.target = enemy_tc.pos + Vector2(randf_range(-120, 120), randf_range(-90, 90))
			else:
				_set_unit_attack(unit, target_kind, target_id)


func _choose_enemy_tactic() -> String:
	var enemy_tc := _first_building(ENEMY, "town_center")
	if not enemy_tc.is_empty() and int(enemy_tc.hp) < int(enemy_tc.max_hp) * 0.65:
		return "defend"
	if _military_count(PLAYER) == 0 and match_time > 80.0:
		return "punish_greed"
	if _military_count(PLAYER) < 3 and match_time > 120.0:
		return "punish_lumber"
	if _building_count(PLAYER, "barracks") == 0 and match_time > 90.0:
		return "early_spear_raid"
	return "town_center_pressure"


func _update_steward(delta: float) -> void:
	steward_timer -= delta
	if steward_timer > 0:
		return
	steward_timer = 8.0
	steward_hint = "Steward: " + _steward_hint()


func _steward_hint() -> String:
	if _population_used(PLAYER) >= _population_cap(PLAYER):
		return "Return: the missing house comes back as stopped production."
	if _idle_villager_count(PLAYER) >= 2:
		return "Mirrors: idle villagers show idle attention. Put them on wood, food, stone, or gold."
	if _building_count(PLAYER, "barracks") == 0 and match_time > 55.0:
		if _building_count_any(PLAYER, "barracks") > 0:
			return "Arising: the barracks is promised, but villagers must finish the work."
		return "Arising: defense comes from a barracks, food, wood, and time."
	if _military_count(PLAYER) == 0 and match_time > 90.0:
		return "Tides: the first enemy wave is forming. Train spearmen before it arrives."
	if int(resources[PLAYER].food) < 70 and _active_gatherers(PLAYER, "food") == 0:
		return "Arising: your food shortage has a cause. Build a farm or gather berries."
	if int(resources[PLAYER].wood) > 220 and _building_count(PLAYER, "barracks") == 0:
		return "Return: banked wood only helps when turned into buildings."
	if _long_carry_villagers(PLAYER) >= 2:
		return "Arising: long walks slow the village. A nearby camp removes the cause."
	if last_enemy_tactic == "defend":
		return "Tides: the rival pulled back. This is an opening to expand or rebuild."
	if last_enemy_tactic == "punish_lumber":
		return "The rival saw your wood line. Spearmen near the lumber camp answer the cause."
	if _military_count(PLAYER) >= 4 and _building_count(ENEMY, "town_center") > 0:
		return "Tides: you have a fighting group. Scout, then choose the moment to push."
	return "Return: every villager second returns later as army, buildings, or safety."


func _update_camera(delta: float) -> void:
	var input := Vector2.ZERO
	if Input.is_action_pressed("camera_pan_left"):
		input.x -= 1
	if Input.is_action_pressed("camera_pan_right"):
		input.x += 1
	if Input.is_action_pressed("camera_pan_up"):
		input.y -= 1
	if Input.is_action_pressed("camera_pan_down"):
		input.y += 1
	if input != Vector2.ZERO:
		camera_pos += input.normalized() * 520 * delta / zoom
	camera_pos.x = clamp(camera_pos.x, 0, MAP_SIZE.x)
	camera_pos.y = clamp(camera_pos.y, 0, MAP_SIZE.y)


func _draw_world() -> void:
	draw_rect(_world_rect(Rect2(Vector2.ZERO, MAP_SIZE)), Color(0.36, 0.52, 0.31), true)
	for x in range(0, int(MAP_SIZE.x), 160):
		draw_line(_world_to_screen(Vector2(x, 0)), _world_to_screen(Vector2(x, MAP_SIZE.y)), Color(0.31, 0.45, 0.28, 0.35), 1)
	for y in range(0, int(MAP_SIZE.y), 160):
		draw_line(_world_to_screen(Vector2(0, y)), _world_to_screen(Vector2(MAP_SIZE.x, y)), Color(0.31, 0.45, 0.28, 0.35), 1)
	draw_rect(Rect2(Vector2.ZERO, get_viewport_rect().size), Color(0, 0, 0, 0.0), false)
	if build_mode != "":
		var mouse := _screen_to_world(get_viewport().get_mouse_position())
		var def: Dictionary = building_defs.get(build_mode, {})
		var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
		var ok := _can_place_building(build_mode, mouse)
		var fill := Color(0.25, 0.85, 0.32, 0.30) if ok else Color(0.95, 0.18, 0.12, 0.30)
		var outline := Color(0.45, 1.0, 0.55) if ok else Color(1.0, 0.28, 0.20)
		draw_rect(_world_rect(Rect2(mouse - size * 0.5, size)), fill, true)
		draw_rect(_world_rect(Rect2(mouse - size * 0.5, size)), outline, false, 2)


func _draw_resources() -> void:
	for node in resource_nodes:
		if int(node.amount) <= 0:
			continue
		if str(node.get("source", "")) == "farm":
			var source_building := _building_by_id(int(node.get("building_id", -1)))
			if source_building.is_empty() or not bool(source_building.get("complete", true)):
				continue
		var color := _resource_color(node.type)
		if str(node.get("source", "")) == "farm":
			var farm_rect := Rect2(node.pos - Vector2(28, 20), Vector2(56, 40))
			draw_rect(_world_rect(farm_rect), Color(0.55, 0.42, 0.18), true)
			for stripe in range(4):
				var y: float = node.pos.y - 15 + stripe * 10
				draw_line(_world_to_screen(Vector2(node.pos.x - 24, y)), _world_to_screen(Vector2(node.pos.x + 24, y + 6)), Color(0.86, 0.72, 0.32), 1.5 * zoom)
			continue
		draw_circle(_world_to_screen(node.pos), float(node.radius) * zoom, color)
		if node.type == "wood":
			draw_line(_world_to_screen(node.pos), _world_to_screen(node.pos + Vector2(0, -24)), Color(0.24, 0.14, 0.07), 4 * zoom)


func _draw_buildings() -> void:
	for building in buildings:
		var def: Dictionary = building_defs.get(building.type, {})
		var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
		var rect := Rect2(building.pos - size * 0.5, size)
		var base := Color(0.67, 0.52, 0.32) if building.owner == PLAYER else Color(0.48, 0.24, 0.22)
		if not bool(building.get("complete", true)):
			base = Color(0.43, 0.34, 0.24) if building.owner == PLAYER else Color(0.36, 0.22, 0.19)
		draw_rect(_world_rect(rect), base, true)
		draw_rect(_world_rect(rect), Color(0.18, 0.13, 0.08), false, 2)
		if not bool(building.get("complete", true)):
			for beam in range(3):
				var y: float = rect.position.y + 10.0 + float(beam) * maxf(8.0, size.y / 4.0)
				draw_line(_world_to_screen(Vector2(rect.position.x + 6, y)), _world_to_screen(Vector2(rect.end.x - 6, y - 8)), Color(0.83, 0.69, 0.45), 2.0 * zoom)
		draw_string(font, _world_to_screen(building.pos + Vector2(-size.x * 0.35, 4)), _short_building(building.type), HORIZONTAL_ALIGNMENT_LEFT, -1, 12 * zoom, Color.WHITE)
		_draw_health_bar(building.pos + Vector2(-size.x * 0.5, -size.y * 0.65), size.x, building.hp, building.max_hp)
		if not bool(building.get("complete", true)):
			_draw_build_progress_bar(building.pos + Vector2(-size.x * 0.5, -size.y * 0.65 - 8), size.x, building)
		if int(building.id) == selected_building:
			draw_rect(_world_rect(rect.grow(5)), SELECT_COLOR, false, 3)


func _draw_units() -> void:
	for unit in units:
		var color := Color(0.22, 0.42, 0.78) if unit.owner == PLAYER else Color(0.76, 0.19, 0.16)
		if unit.type == "villager":
			color = Color(0.30, 0.68, 0.92) if unit.owner == PLAYER else Color(0.9, 0.42, 0.35)
		if unit.type == "scout":
			color = Color(0.95, 0.85, 0.28)
		draw_circle(_world_to_screen(unit.pos), 11 * zoom, color)
		draw_circle(_world_to_screen(unit.pos), 11 * zoom, Color(0.08, 0.08, 0.08), false, 1.5)
		if selected_units.has(int(unit.id)):
			draw_circle(_world_to_screen(unit.pos), 17 * zoom, SELECT_COLOR, false, 2)
		_draw_health_bar(unit.pos + Vector2(-17, -23), 34, unit.hp, unit.max_hp)


func _draw_health_bar(pos: Vector2, width: float, hp: int, max_hp: int) -> void:
	var screen := _world_to_screen(pos)
	var w := width * zoom
	draw_rect(Rect2(screen, Vector2(w, 5)), Color(0.16, 0.06, 0.05), true)
	draw_rect(Rect2(screen, Vector2(w * float(hp) / float(max_hp), 5)), Color(0.2, 0.82, 0.25), true)


func _draw_build_progress_bar(pos: Vector2, width: float, building: Dictionary) -> void:
	var screen := _world_to_screen(pos)
	var w := width * zoom
	var build_time := maxf(1.0, float(building.get("build_time", 8.0)))
	var progress := clampf(float(building.get("build_progress", 0.0)) / build_time, 0.0, 1.0)
	draw_rect(Rect2(screen, Vector2(w, 4)), Color(0.12, 0.10, 0.08), true)
	draw_rect(Rect2(screen, Vector2(w * progress, 4)), Color(0.86, 0.72, 0.32), true)


func _draw_selection_box() -> void:
	if dragging:
		draw_rect(_world_rect(Rect2(drag_start, drag_current - drag_start).abs()), Color(1, 0.94, 0.45, 0.16), true)
		draw_rect(_world_rect(Rect2(drag_start, drag_current - drag_start).abs()), SELECT_COLOR, false, 1.5)


func _draw_hud() -> void:
	var panel := Rect2(0, 0, get_viewport_rect().size.x, 100)
	draw_rect(panel, Color(0.08, 0.075, 0.055, 0.86), true)
	var text := "Wood %d   Food %d   Stone %d   Gold %d   Pop %d/%d" % [
		resources[PLAYER].wood,
		resources[PLAYER].food,
		resources[PLAYER].stone,
		resources[PLAYER].gold,
		_population_used(PLAYER),
		_population_cap(PLAYER)
	]
	draw_string(font, Vector2(18, 29), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color(0.98, 0.94, 0.82))
	draw_string(font, Vector2(18, 58), "V Villager   T Spearman   H House   B Barracks   L Lumber   M Mining   F Mill   R Farm   Right-click move/gather/attack", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.86, 0.82, 0.70))
	draw_string(font, Vector2(18, 84), steward_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.72, 0.9, 1.0))
	_draw_selection_panel()
	draw_rect(Rect2(0, get_viewport_rect().size.y - 52, get_viewport_rect().size.x, 52), Color(0.08, 0.075, 0.055, 0.78), true)
	draw_string(font, Vector2(18, get_viewport_rect().size.y - 21), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color.WHITE)
	if game_over:
		draw_rect(get_viewport_rect(), Color(0, 0, 0, 0.55), true)
		draw_string(font, Vector2(420, 330), notice, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, Color(1, 0.93, 0.66))
		draw_string(font, Vector2(250, 374), post_match_recap, HORIZONTAL_ALIGNMENT_LEFT, 790, 18, Color.WHITE)


func _check_game_over() -> void:
	if game_over:
		return
	if _first_building(ENEMY, "town_center").is_empty():
		game_over = true
		post_match_recap = _build_match_recap(true)
		notice = "Victory. Enemy Town Center destroyed."
	if _first_building(PLAYER, "town_center").is_empty():
		game_over = true
		post_match_recap = _build_match_recap(false)
		notice = "Defeat. Your Town Center was destroyed."


func _remove_dead() -> void:
	for unit in units.duplicate():
		if int(unit.hp) <= 0:
			selected_units.erase(int(unit.id))
			units.erase(unit)
	for building in buildings.duplicate():
		if int(building.hp) <= 0:
			if int(building.id) == selected_building:
				selected_building = -1
			_remove_farm_food_source(int(building.id))
			buildings.erase(building)


func _remove_farm_food_source(building_id: int) -> void:
	for node in resource_nodes.duplicate():
		if str(node.get("source", "")) == "farm" and int(node.get("building_id", -1)) == building_id:
			resource_nodes.erase(node)


func _damage_target(kind: String, id: int, damage: int) -> void:
	if kind == "unit":
		var unit := _unit_by_id(id)
		if not unit.is_empty():
			unit.hp = int(unit.hp) - damage
	if kind == "building":
		var building := _building_by_id(id)
		if not building.is_empty():
			building.hp = int(building.hp) - damage


func _spend(owner: String, cost: Dictionary) -> bool:
	for resource in cost.keys():
		if int(resources[owner].get(resource, 0)) < int(cost[resource]):
			return false
	for resource in cost.keys():
		resources[owner][resource] = int(resources[owner][resource]) - int(cost[resource])
	return true


func _population_used(owner: String) -> int:
	var pop := 0
	for unit in units:
		if unit.owner == owner:
			pop += int(unit_defs[unit.type].get("population", 1))
	for item in train_queue:
		if item.owner == owner:
			pop += int(unit_defs[item.type].get("population", 1))
	return pop


func _population_cap(owner: String) -> int:
	var cap := 0
	for building in buildings:
		if building.owner == owner and bool(building.get("complete", true)):
			cap += int(building_defs[building.type].get("population_cap", 0))
	return maxi(cap, 1)


func _building_count(owner: String, kind: String) -> int:
	var count := 0
	for building in buildings:
		if building.owner == owner and building.type == kind and bool(building.get("complete", true)):
			count += 1
	return count


func _building_count_any(owner: String, kind: String) -> int:
	var count := 0
	for building in buildings:
		if building.owner == owner and building.type == kind:
			count += 1
	return count


func _military_count(owner: String) -> int:
	var count := 0
	for unit in units:
		if unit.owner == owner and unit.type != "villager":
			count += 1
	return count


func _idle_villager_count(owner: String) -> int:
	var count := 0
	for unit in units:
		if unit.owner == owner and unit.type == "villager" and unit.task == "idle":
			count += 1
	return count


func _active_gatherers(owner: String, resource_type: String) -> int:
	var count := 0
	for unit in units:
		if unit.owner == owner and unit.type == "villager" and unit.task == "gather":
			var node := _resource_by_id(int(unit.resource_id))
			if not node.is_empty() and node.type == resource_type:
				count += 1
	return count


func _long_carry_villagers(owner: String) -> int:
	var count := 0
	for unit in units:
		if unit.owner != owner or unit.type != "villager" or unit.task != "gather":
			continue
		var node := _resource_by_id(int(unit.resource_id))
		if node.is_empty():
			continue
		var dropoff := _nearest_dropoff(owner, node.type, node.pos)
		if not dropoff.is_empty() and node.pos.distance_to(dropoff.pos) > 260.0:
			count += 1
	return count


func _nearest_player_building(kind: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_dist := INF
	for building in buildings:
		if building.owner != PLAYER or building.type != kind:
			continue
		var dist: float = pos.distance_to(building.pos)
		if dist < best_dist:
			best_dist = dist
			best = building
	return best


func _nearest_player_unit(kind: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_dist := INF
	for unit in units:
		if unit.owner != PLAYER or unit.type != kind:
			continue
		var dist: float = pos.distance_to(unit.pos)
		if dist < best_dist:
			best_dist = dist
			best = unit
	return best


func _build_match_recap(victory: bool) -> String:
	var style := "Builder"
	if _military_count(PLAYER) >= 6:
		style = "Commander"
	elif int(stats.farms_built) >= 3:
		style = "Steward"
	elif int(stats.population_block_events) >= 2:
		style = "Blocked Builder"
	var result := "Victory" if victory else "Defeat"
	var barracks_line := "no barracks timing recorded"
	if float(stats.first_barracks_time) >= 0:
		barracks_line = "first barracks at %.0fs" % float(stats.first_barracks_time)
	var returned: Dictionary = stats.resources_returned
	var strongest_resource := "wood"
	var strongest_amount := 0
	for resource in RESOURCE_TYPES:
		if int(returned.get(resource, 0)) > strongest_amount:
			strongest_resource = resource
			strongest_amount = int(returned.get(resource, 0))
	return "%s. This match played like a %s opening: %s, %d villager(s) trained, %d spearman/men trained, strongest return was %s +%d. Steward lesson: %s" % [
		result,
		style,
		barracks_line,
		int(stats.villagers_trained),
		int(stats.spearmen_trained),
		strongest_resource,
		strongest_amount,
		_steward_hint()
	]


func _can_place_building(kind: String, pos: Vector2) -> bool:
	var def: Dictionary = building_defs.get(kind, {})
	var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
	var rect := Rect2(pos - size * 0.5, size)
	if pos.x < 40 or pos.y < 100 or pos.x > MAP_SIZE.x - 40 or pos.y > MAP_SIZE.y - 40:
		return false
	for building in buildings:
		var other_def: Dictionary = building_defs.get(building.type, {})
		var other_size := _dict_size(other_def.get("size", {"x": 50, "y": 40}))
		var other_rect := Rect2(building.pos - other_size * 0.5, other_size).grow(12)
		if rect.intersects(other_rect):
			return false
	for node in resource_nodes:
		if int(node.amount) > 0 and str(node.get("source", "")) != "farm" and rect.grow(8).has_point(node.pos):
			return false
	return true


func _train_time(unit_type: String) -> float:
	match unit_type:
		"villager":
			return 2.5
		"spearman":
			return 3.0
	return 3.0


func _draw_selection_panel() -> void:
	var x: float = get_viewport_rect().size.x - 315
	var rect := Rect2(x, 88, 296, 126)
	draw_rect(rect, Color(0.08, 0.075, 0.055, 0.76), true)
	draw_rect(rect, Color(0.78, 0.68, 0.42, 0.55), false, 1)
	var title := "No selection"
	var lines: Array[String] = []
	if selected_building != -1:
		var building := _building_by_id(selected_building)
		if not building.is_empty():
			title = _display_building(building.type)
			var def: Dictionary = building_defs.get(building.type, {})
			lines.append("HP %d/%d" % [int(building.hp), int(building.max_hp)])
			if not bool(building.get("complete", true)):
				var build_time := maxf(1.0, float(building.get("build_time", 8.0)))
				var percent := int(round(100.0 * clampf(float(building.get("build_progress", 0.0)) / build_time, 0.0, 1.0)))
				lines.append("Construction %d%%" % percent)
				lines.append("Right-click with villagers to build")
			elif int(building.hp) < int(building.max_hp):
				lines.append("Right-click with villagers to repair")
			var trains: Array = def.get("trains", [])
			if bool(building.get("complete", true)) and trains.has("villager"):
				lines.append("V: train Villager")
			if bool(building.get("complete", true)) and trains.has("spearman"):
				lines.append("T: train Spearman")
	elif not selected_units.is_empty():
		title = "%d unit(s)" % selected_units.size()
		var workers := 0
		var soldiers := 0
		for id in selected_units:
			var unit := _unit_by_id(id)
			if unit.is_empty():
				continue
			if unit.type == "villager":
				workers += 1
			else:
				soldiers += 1
		lines.append("Villagers %d   Military %d" % [workers, soldiers])
		if workers > 0:
			lines.append("Build: H B L M F R")
			lines.append("Right-click resources to gather")
	for item in train_queue:
		if selected_building != -1 and int(item.building_id) == selected_building:
			lines.append("Queue: %s %.1fs" % [_display_unit(item.type), float(item.time)])
	draw_string(font, Vector2(x + 12, 112), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.98, 0.94, 0.82))
	var y: float = 139
	for line in lines.slice(0, 5):
		draw_string(font, Vector2(x + 12, y), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color.WHITE)
		y += 20


func _nearest_dropoff(owner: String, resource_type: String, pos: Vector2) -> Dictionary:
	var best := {}
	var best_dist := INF
	for building in buildings:
		var def: Dictionary = building_defs.get(building.type, {})
		var dropoff: Array = def.get("dropoff", [])
		if building.owner == owner and bool(building.get("complete", true)) and dropoff.has(resource_type):
			var dist: float = pos.distance_to(building.pos)
			if dist < best_dist:
				best_dist = dist
				best = building
	return best


func _unit_at(pos: Vector2, owner: String) -> int:
	for unit in units:
		if unit.owner == owner and unit.pos.distance_to(pos) < 20:
			return int(unit.id)
	return -1


func _building_at(pos: Vector2, owner: String) -> int:
	for building in buildings:
		if building.owner != owner:
			continue
		var def: Dictionary = building_defs.get(building.type, {})
		var size := _dict_size(def.get("size", {"x": 50, "y": 40}))
		if Rect2(building.pos - size * 0.5, size).has_point(pos):
			return int(building.id)
	return -1


func _resource_at(pos: Vector2) -> int:
	for node in resource_nodes:
		if int(node.amount) > 0 and node.pos.distance_to(pos) < float(node.radius) + 8:
			return int(node.id)
	return -1


func _unit_by_id(id: int) -> Dictionary:
	for unit in units:
		if int(unit.id) == id:
			return unit
	return {}


func _building_by_id(id: int) -> Dictionary:
	for building in buildings:
		if int(building.id) == id:
			return building
	return {}


func _resource_by_id(id: int) -> Dictionary:
	for node in resource_nodes:
		if int(node.id) == id:
			return node
	return {}


func _units_for(owner: String) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for unit in units:
		if unit.owner == owner:
			found.append(unit)
	return found


func _first_building(owner: String, kind: String) -> Dictionary:
	for building in buildings:
		if building.owner == owner and building.type == kind:
			return building
	return {}


func _target_position(kind: String, id: int) -> Vector2:
	if kind == "unit":
		var unit := _unit_by_id(id)
		return unit.pos if not unit.is_empty() else Vector2.INF
	if kind == "building":
		var building := _building_by_id(id)
		return building.pos if not building.is_empty() else Vector2.INF
	return Vector2.INF


func _world_to_screen(world: Vector2) -> Vector2:
	return (world - camera_pos) * zoom + get_viewport_rect().size * 0.5


func _screen_to_world(screen: Vector2) -> Vector2:
	return (screen - get_viewport_rect().size * 0.5) / zoom + camera_pos


func _world_rect(rect: Rect2) -> Rect2:
	return Rect2(_world_to_screen(rect.position), rect.size * zoom)


func _resource_color(kind: String) -> Color:
	match kind:
		"wood":
			return Color(0.18, 0.40, 0.18)
		"food":
			return Color(0.72, 0.22, 0.18)
		"stone":
			return Color(0.56, 0.56, 0.55)
		"gold":
			return Color(0.95, 0.72, 0.18)
	return Color.WHITE


func _dict_size(value) -> Vector2:
	if typeof(value) == TYPE_DICTIONARY:
		return Vector2(float(value.get("x", 50)), float(value.get("y", 40)))
	return Vector2(50, 40)


func _display_unit(unit_type: String) -> String:
	return unit_defs.get(unit_type, {}).get("display_name", unit_type.capitalize())


func _display_building(building_type: String) -> String:
	return building_defs.get(building_type, {}).get("display_name", building_type.capitalize())


func _short_building(building_type: String) -> String:
	match building_type:
		"town_center":
			return "TC"
		"barracks":
			return "BAR"
		"house":
			return "HSE"
		"lumber_camp":
			return "LUM"
		"mining_camp":
			return "MIN"
		"mill":
			return "MILL"
	return building_type.left(3).to_upper()


func _next_id() -> int:
	var id := next_id
	next_id += 1
	return id
