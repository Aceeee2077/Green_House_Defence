extends SceneTree

const Catalog = preload("res://scripts/level_manager.gd")
const Progress = preload("res://scripts/save_manager.gd")
const Battle = preload("res://scripts/battle.gd")
const Achievements = preload("res://scripts/achievement_system.gd")
const Endless = preload("res://scripts/endless_mode.gd")
const Combat = preload("res://scripts/combat_system.gd")
const Grid = preload("res://scripts/grid_manager.gd")
const Routes = preload("res://scripts/route_manager.gd")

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

func nearest_plot(b, point: Vector2, radius: int = 3) -> Vector2i:
	var center := Grid.at(point)
	var best := Vector2i(-1, -1)
	var best_distance := 999.0
	for row in range(center.y - radius, center.y + radius + 1):
		for column in range(center.x - radius, center.x + radius + 1):
			var tile := Vector2i(column, row)
			if not b.grid.plantable(tile):
				continue
			var distance: float = Grid.center(tile).distance_to(point)
			if distance < best_distance:
				best = tile
				best_distance = distance
	return best

func adjacent_plots(b) -> Array:
	for row in range(Grid.ROWS):
		for column in range(Grid.COLS - 1):
			var a := Vector2i(column, row)
			var z := Vector2i(column + 1, row)
			if b.grid.plantable(a) and b.grid.plantable(z):
				return [a, z]
	return []

func run() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://.runtime/qa"))
	var data = Catalog.new()
	var stage: Dictionary = data.levels[0]

	var routes = Routes.new(0)
	check(routes.route_count() == 5, "five approach routes")
	for level_index in range(data.levels.size()):
		var probe = Battle.new(data, data.levels[level_index], ["reed", "glow", "bark"])
		check(probe.routes.route_count() == 5, "level %d has five routes" % (level_index + 1))
		check(probe.grid.open_ratio() > 0.12, "level %d keeps enough buildable ground" % (level_index + 1))
		check(probe.core_hp == Battle.CORE_MAX, "level %d starts with a full core" % (level_index + 1))
	check(routes.length(0) > 20.0, "routes have real length")
	check(routes.pos(0, routes.length(0)).distance_to(Routes.CORE) < 0.01, "routes converge on the core")
	check(routes.distance_to(routes.pos(2, 6.0)) < 0.2, "route sampling is self-consistent")

	var b = Battle.new(data, stage, ["reed", "glow", "bark"])
	b.waves.clock = 99999.0
	b.resources.sun = 5000
	check(b.grid.path_tiles.size() > 0, "route corridors reserve build cells")
	check(b.grid.open_ratio() > 0.25, "most of the field remains buildable")

	var pair := adjacent_plots(b)
	check(pair.size() == 2, "found adjacent free plots")
	if pair.size() == 2:
		check(b.plants.add(b, "reed", pair[0]), "free tower placement")
		b.plants.cooldowns["reed"] = 0.0
		check(b.plants.add(b, "reed", pair[1]), "second free tower placement")
		check(b.plants.linked(b, pair[0]) == 1, "orthogonal neighbours link")
		check(b.plants.network_size(b, pair[0]) == 2, "two plants form one network")
		var linked_plant: Dictionary = b.grid.plots[pair[0]]
		linked_plant.hp = 50.0
		tick(b, 1.0)
		check(linked_plant.hp > 50.0, "linked plants regenerate")
		check(linked_plant.hp <= linked_plant.d.hp, "regeneration respects max hp")

	var shooter := Battle.new(data, stage, ["reed"])
	shooter.waves.clock = 99999.0
	shooter.resources.sun = 5000
	var target_point: Vector2 = shooter.routes.pos(0, 4.0)
	var plot_tile := nearest_plot(shooter, target_point)
	check(Grid.inside(plot_tile), "found a plot near route zero")
	if Grid.inside(plot_tile):
		check(shooter.plants.add(shooter, "reed", plot_tile), "plant near a route")
		shooter.enemies.spawn(shooter, "skiff", 0, 3.0)
		var victim: Dictionary = shooter.enemies.actors[-1]
		tick(shooter, 3.0)
		check(victim.hp < victim.d.hp or shooter.kills > 0, "towers acquire targets by range, not lane")
		check(shooter.projectiles.serial > 0, "radial targeting produces projectiles")

	var breach = Battle.new(data, stage, ["reed"])
	breach.waves.clock = 99999.0
	breach.enemies.spawn(breach, "skiff", 0, breach.routes.length(0) - 0.6)
	tick(breach, 2.0)
	check(breach.core_hp < Battle.CORE_MAX, "enemies reaching the core damage it")

	var collapsing = Battle.new(data, stage, ["reed"])
	collapsing.waves.clock = 99999.0
	collapsing.core_hp = 2.0
	collapsing.enemies.spawn(collapsing, "skiff", 0, collapsing.routes.length(0) - 0.4)
	tick(collapsing, 2.0)
	check(collapsing.result == "loss", "zero core durability loses the battle")

	var campaign = Battle.new(data, stage, ["reed"])
	campaign.resources.sun = 6000
	for route_index in range(campaign.routes.route_count()):
		for progress in [6.0, 12.0, 18.0, 24.0]:
			var placement := nearest_plot(campaign, campaign.routes.pos(route_index, progress))
			if not Grid.inside(placement) or campaign.grid.plots.has(placement):
				continue
			campaign.plants.cooldowns["reed"] = 0.0
			campaign.plants.add(campaign, "reed", placement)
	tick(campaign, 140.0)
	check(campaign.kills > 0, "a defended field kills approaching enemies")
	check(campaign.result == "win", "a defended field clears the opening level")
	check(campaign.core_hp > 0.0, "the core survives a defended opening level")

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
	fortified.enemies.spawn(fortified, "bastion", 0, 10.0)
	var bastion: Dictionary = fortified.enemies.actors[-1]
	Combat.enemy_hit(fortified, bastion, 100.0)
	check(is_equal_approx(bastion.hp, bastion.d.hp - 60.0), "fortify reduces direct damage by 40%")

	var blinking = Battle.new(data, stage, ["reed"])
	blinking.waves.clock = 99999.0
	blinking.enemies.spawn(blinking, "wisp", 0, 10.0)
	var wisp: Dictionary = blinking.enemies.actors[-1]
	var start_x: float = wisp.x
	tick(blinking, 8.3)
	check(wisp.x > start_x + 5.5, "wisp blinks farther along its route")

	var acid = Battle.new(data, stage, ["bark"])
	acid.waves.clock = 99999.0
	acid.resources.sun = 500
	var acid_tile := nearest_plot(acid, acid.routes.pos(0, 8.0))
	acid.plants.add(acid, "bark", acid_tile)
	var bark: Dictionary = acid.grid.plots[acid_tile]
	bark.acid = 4.0
	var before: float = bark.hp
	Combat.plant_hit(acid, bark, 100.0)
	check(is_equal_approx(bark.hp, before - 125.0), "acid amplifies incoming damage")

	clean(path)
	clean("res://.runtime/qa/mechanics-roster.cfg")
	print("Mechanics completed with %d failures" % failures)
	quit(1 if failures else 0)
