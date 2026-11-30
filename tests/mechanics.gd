extends SceneTree

const Catalog = preload("res://scripts/level_manager.gd")
const Progress = preload("res://scripts/save_manager.gd")
const Battle = preload("res://scripts/battle.gd")
const Achievements = preload("res://scripts/achievement_system.gd")
const Endless = preload("res://scripts/endless_mode.gd")
const Combat = preload("res://scripts/combat_system.gd")
const Grid = preload("res://scripts/grid_manager.gd")

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(success: bool, description: String) -> void:
	if not success:
		failures += 1
		push_error("FAIL " + description)

func tick(b, seconds: float) -> void:
	for _frame in range(ceili(seconds * 30.0)):
		b.advance(1.0 / 30.0)

func clean(path: String) -> void:
	for suffix in ["", ".bak", ".tmp"]:
		var absolute := ProjectSettings.globalize_path(path + suffix)
		if FileAccess.file_exists(absolute):
			DirAccess.remove_absolute(absolute)

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.runtime/qa"))
	var data = Catalog.new()
	var stage: Dictionary = data.levels[0]

	var b = Battle.new(data, stage, ["reed", "glow", "bark"])
	b.waves.clock = 99999.0
	b.resources.sun = 5000
	b.plants.add(b, "reed", Vector2i(2, 2))
	b.plants.add(b, "reed", Vector2i(3, 2))
	check(b.plants.linked(b, Vector2i(2, 2)) == 1, "orthogonal neighbours link")
	check(b.plants.network_size(b, Vector2i(2, 2)) == 2, "two plants form one network")
	check(b.plants.linked(b, Vector2i(4, 2)) == 0, "diagonals do not link")

	var linked_plant: Dictionary = b.grid.plots[Vector2i(2, 2)]
	linked_plant.hp = 50.0
	tick(b, 1.0)
	check(linked_plant.hp > 50.0, "linked plants regenerate")
	check(linked_plant.hp <= linked_plant.d.hp, "regeneration respects max hp")

	b.plants.add(b, "reed", Vector2i(3, 3))
	check(b.plants.network_size(b, Vector2i(2, 2)) == 3, "third plant joins the network")
	b.root_clock = 0.01
	b.resources.energy = 0
	tick(b, 0.2)
	check(b.resources.energy == 1, "three-plant network generates pulse energy")
	check(b.plants.shovel(b, Vector2i(3, 3)), "shovel removes a plant")
	check(b.plants.network_size(b, Vector2i(2, 2)) == 2, "cache invalidates after shovel")

	var hard = Battle.new(data, stage, ["reed"], Callable(), 2)
	check(hard.speed_scale > 1.0, "steel difficulty speeds enemies up")
	check(hard.resources.sun == int(stage.sun) - 40, "steel difficulty removes starting sun")

	var first = Endless.build(12345)
	var second = Endless.build(12345)
	check(first.waves.size() == 40, "endless has forty waves")
	check(str(first.waves[7]) == str(second.waves[7]), "endless seed is deterministic")
	var daily = Endless.build_daily(20261130)
	check(daily.waves.size() == 20 and daily.get("daily", false), "daily challenge has twenty waves")

	var roster = Progress.new("res://.runtime/qa/mechanics-roster.cfg")
	roster.medals = {0: 3, 1: 3, 2: 3, 3: 3, 4: 3}
	roster.recipes = ["sol"]
	roster.endless_best = 12
	roster.stats = {"kills": 350, "plants": 210, "sun": 8100}
	var fresh: Array = Achievements.evaluate(data, roster)
	check(fresh.has("first_win") and fresh.has("perfect_5"), "campaign achievements unlock")
	check(fresh.has("kills_300") and fresh.has("plants_200") and fresh.has("sun_8000"), "lifetime achievements unlock")
	check(fresh.has("endless_10"), "endless achievement unlocks")
	check(not fresh.has("campaign_all"), "campaign completion needs every level")

	var path := "res://.runtime/qa/mechanics-save.cfg"
	clean(path)
	var save = Progress.new(path)
	save.frontier = 19
	save.endless_best = 33
	save.daily_date = "2026-11-30"
	save.daily_best = 9
	save.stats = {"kills": 42, "plants": 7, "sun": 999}
	save.achievements = ["first_win"]
	check(save.persist() == OK, "save writes")
	var loaded = Progress.new(path)
	check(loaded.frontier == 19, "frontier round trips")
	check(loaded.endless_best == 33 and loaded.daily_best == 9, "mode records round trip")
	check(loaded.stats.kills == 42 and loaded.achievements.has("first_win"), "stats and achievements round trip")

	var fortified = Battle.new(data, stage, ["reed"])
	fortified.waves.clock = 99999.0
	fortified.enemies.spawn(fortified, "bastion", 0, 1000)
	var bastion: Dictionary = fortified.enemies.actors[-1]
	Combat.enemy_hit(fortified, bastion, 100.0)
	check(is_equal_approx(bastion.hp, bastion.d.hp - 60.0), "fortify reduces direct damage by 40%")

	var blinking = Battle.new(data, stage, ["reed"])
	blinking.waves.clock = 99999.0
	blinking.enemies.spawn(blinking, "wisp", 0, 1200)
	var wisp: Dictionary = blinking.enemies.actors[-1]
	var start_x: float = wisp.x
	tick(blinking, 8.3)
	check(wisp.x < start_x - 200.0, "wisp blinks past its walking distance")

	var acid = Battle.new(data, stage, ["bark"])
	acid.waves.clock = 99999.0
	acid.resources.sun = 500
	acid.plants.add(acid, "bark", Vector2i(2, 2))
	var bark: Dictionary = acid.grid.plots[Vector2i(2, 2)]
	bark.acid = 4.0
	var before: float = bark.hp
	Combat.plant_hit(acid, bark, 100.0)
	check(is_equal_approx(bark.hp, before - 125.0), "acid amplifies incoming damage")

	clean(path)
	clean("res://.runtime/qa/mechanics-roster.cfg")
	print("Mechanics completed with %d failures" % failures)
	quit(1 if failures else 0)
