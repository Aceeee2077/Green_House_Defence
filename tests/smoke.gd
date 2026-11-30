extends SceneTree

const Entry = preload("res://main.tscn")
const Catalog = preload("res://scripts/level_manager.gd")
const Progress = preload("res://scripts/save_manager.gd")
const Battle = preload("res://scripts/battle.gd")
const Grid = preload("res://scripts/grid_manager.gd")
const Combat = preload("res://scripts/combat_system.gd")
const Res = preload("res://scripts/resource_manager.gd")
const Fusion = preload("res://scripts/fusion_system.gd")
var failures := 0
var test_path := ""

func _initialize() -> void:
	run.call_deferred()

func check(success: bool, description: String) -> void:
	if not success:
		failures += 1
		push_error("FAIL " + description)

func tick(b, seconds: float) -> void:
	for _frame in range(ceili(seconds * 30)):
		b.advance(1.0 / 30.0)

func settle() -> void:
	await process_frame
	await process_frame

func press(g, point: Vector2) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = g.get_global_transform_with_canvas() * point
	g._unhandled_input(event)
	await settle()

func key(g, code: Key, shifted: bool = false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	event.shift_pressed = shifted
	g._unhandled_input(event)
	await settle()

func capture(name: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var prefix := "compact-" if img.get_width() < 1000 else ""
	check(img.save_png("res://.runtime/qa/" + prefix + name + ".png") == OK, "capture " + name)

func run() -> void:
	test_path = "res://.runtime/qa/smoke-%s-%d.cfg" % [DisplayServer.get_name(), root.size.x]
	for path in [test_path, test_path + ".bak", test_path + ".tmp"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	var g = Entry.instantiate()
	g.save = Progress.new(test_path)
	root.add_child(g)
	await settle()
	await capture("01-title")
	await press(g, Vector2(306,510))
	check(g.screen == "map" and g.save.frontier == 0, "new campaign opens map")
	await capture("02-map")
	g.open_reference("book")
	await settle()
	await key(g, KEY_ESCAPE)
	check(g.screen == "map", "reference page returns to its map origin")
	await press(g, Vector2(182,630))
	check(g.screen == "loadout", "choose first level")
	await press(g, Vector2(1341,807))
	check(g.screen == "battle", "launch first level")
	if g.battle == null:
		quit(1)
		return
	check(g.arena.visible and g.arena.world == "court", "first battlefield scene is visible")
	check(g.arena.ground is TileMapLayer and g.arena.ground.get_cell_atlas_coords(Vector2i(1,2)).y == 1,
		"plantable terrain is present on native tiles")
	check(g.arena.tile_at(Grid.center(Vector2i(1,2))) == Vector2i(1,2),
		"battle grid and scene floor use the same coordinates")
	var first = g.battle
	await press(g, Vector2(287,170))
	await press(g, Grid.center(Vector2i(1,2)))
	check(first.grid.plots.has(Vector2i(1,2)) and first.resources.sun == 150, "select and plant via UI input")
	check(not first.plants.add(first,"reed",Vector2i(1,3)), "cooldown rejects placement")
	check(g.selection.is_empty(), "successful planting clears the selected seed")
	var second_tile := Vector2i(1,3)
	first.plants.cooldowns.reed = 0
	await press(g, Grid.center(second_tile))
	check(not first.grid.plots.has(second_tile) and first.resources.sun == 150,
		"following click cannot plant even after cooldown expires")
	await press(g, Vector2(287,170))
	await press(g, Grid.center(Vector2i(1,2)))
	check(g.selection == "reed", "an occupied tile preserves the selected seed")
	first.resources.drop(Grid.center(second_tile),25)
	var pickup: Dictionary = first.resources.drops[-1]
	await press(g, Res.position(pickup))
	check(g.selection == "reed" and not first.grid.plots.has(second_tile),
		"picking up a resource does not spend the selected seed")
	await press(g, Grid.center(second_tile))
	check(first.grid.plots.has(second_tile) and g.selection.is_empty(), "reselecting permits one more planting")
	first.plants.shovel(first,second_tile)
	first.resources.sun = 0
	first.plants.cooldowns.reed = 0
	check(not first.plants.add(first,"reed",Vector2i(1,3)), "cannot plant without funds")
	first.resources.sun = 150
	await press(g, Vector2(1311,65))
	check(g.pace == 2.0, "speed button")
	await press(g, Vector2(1457,64))
	var frozen: float = first.trail_time
	await settle()
	check(g.modal == "pause" and is_equal_approx(first.trail_time,frozen), "pause freezes simulation")
	await press(g, Vector2(814,335))
	check(g.modal == "", "resume button")
	g.battle.enemies.spawn(first,"skiff",2,660)
	g.battle.enemies.spawn(first,"ward",1,1070)
	first.plants.add(first,"glow",Vector2i(0,1))
	first.plants.add(first,"bark",Vector2i(5,1))
	tick(first,1.15)
	first.message_time = 0.0
	await capture("03-fight")
	tick(first,5.0)
	check(first.kills >= 1, "projectile hit and enemy death")
	await press(g, Vector2(1397,143))
	check(g.selection == "shovel", "illustrated tool button selects shovel")
	await press(g, Grid.center(Vector2i(1,2)))
	check(not first.grid.plots.has(Vector2i(1,2)), "shovel removes a plant through battle input")
	first.enemies.spawn(first,"skiff",4,Grid.EXIT+1)
	tick(first,0.70)
	check(not first.grid.defenses[4] and first.sweeps.any(func(cart): return cart.row == 4),
		"breach launches the cart and empties the dock")
	await capture("10-tools")
	var sun_point := Grid.center(Vector2i(3,1))
	var bean_point := Grid.center(Vector2i(4,2))
	first.resources.drop(sun_point,25)
	var sun_drop: Dictionary = first.resources.drops[-1]
	first.resources.drop(bean_point,1,"energy")
	var bean_drop: Dictionary = first.resources.drops[-1]
	tick(first,0.6)
	await capture("11-pickups")
	var sun_before: int = first.resources.sun
	await press(g, Res.position(sun_drop))
	check(first.resources.sun == sun_before + 25, "gold dew illustration remains directly collectable")
	var energy_before: int = first.resources.energy
	await press(g, Res.position(bean_drop))
	check(first.resources.energy == energy_before + 1, "pulse bean illustration remains directly collectable")
	await press(g, Vector2(1457,64))
	await press(g, Vector2(815,408))
	check(g.battle != first and g.battle.grid.plots.is_empty(), "retry starts fresh")
	first = g.battle
	for row in range(5):
		first.plants.cooldowns.reed = 0
		first.resources.sun += 75
		first.plants.add(first,"reed",Vector2i(2,row))
	tick(first,120)
	await settle()
	check(g.modal == "result" and first.result == "win", "multiple waves and win UI")
	check(first.waves.spawned == 7 and g.save.frontier == 1, "advance campaign")
	await capture("04-result")
	await press(g, Vector2(807,506))
	check(g.screen == "loadout" and g.level == 1, "next stage action")
	var restarted := Progress.new(test_path)
	check(restarted.frontier == 1 and restarted.medals.get(0,0) > 0, "progress loaded from disk")
	check(Fusion.assemble(g.data.recipes[0],g.data,restarted), "fusion persists")
	check(Progress.new(test_path).recipes.has("sol"), "recipe loaded after restart")
	verify_save_migration()
	g.go("fusion")
	await settle()
	await capture("05-fusion")
	g.go("book")
	await settle()
	await capture("06-book")
	g.set_book("enemies")
	await settle()
	g.settings()
	await settle()
	await key(g, KEY_TAB)
	check(g.view.keyboard_mode and g.view.focus_index == 0, "Tab exposes focus inside the settings dialog")
	await key(g, KEY_TAB)
	await key(g, KEY_TAB)
	await capture("07-settings")
	await key(g,KEY_ENTER)
	check(g.save.reduced_motion and g.modal == "settings", "keyboard focus activates reduced motion setting")
	await key(g,KEY_TAB)
	await key(g,KEY_TAB)
	await key(g,KEY_TAB)
	await key(g,KEY_ENTER)
	check(g.modal.is_empty() and Progress.new(test_path).reduced_motion, "keyboard saves settings and closes modal")
	g.save.reduced_motion = false
	if DisplayServer.get_name() != "headless":
		await capture_regions(g)
	verify_units(g.data)
	verify_campaign(g.data)
	root.remove_child(g)
	g.free()
	await settle()
	print("QA completed with %d failures" % failures)
	quit(1 if failures else 0)

func verify_save_migration() -> void:
	var new_path := test_path + ".renamed"
	for suffix in ["", ".tmp", ".bak"]:
		if FileAccess.file_exists(new_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(new_path + suffix))
	var migrated := Progress.new(new_path, test_path)
	check(migrated.frontier == 1 and migrated.recipes.has("sol"), "renamed project loads existing progress")
	check(Progress.new(new_path).medals.get(0, 0) == 3, "migration writes a valid new save")
	migrated.frontier = 2
	check(migrated.persist() == OK and Progress.new(new_path, test_path).frontier == 2,
		"new progress takes priority over the legacy save")
	check(Progress.new(test_path).frontier == 1, "legacy save is preserved")

func capture_regions(g) -> void:
	g.save.frontier = 14
	g.save.recipes.append_array(["cryo","forge","meteor"])
	g.prepare(7)
	g.deck = ["glow","cryo","fang","spike","heal","forge"]
	g.start_level()
	check(g.arena.world == "wood" and g.arena.scenery.get_child_count() == 6, "wood swaps ground atlas and props")
	var b = g.battle
	b.resources.sun = 1000
	b.plants.add(b,"cryo",Vector2i(2,2))
	b.plants.add(b,"glow",Vector2i(1,3))
	b.plants.add(b,"forge",Vector2i(6,2))
	b.enemies.spawn(b,"veil",1,1190)
	b.enemies.spawn(b,"nest",2,1090)
	b.enemies.spawn(b,"sling",4,1170)
	tick(b,1.5)
	b.resources.energy = 1
	b.plants.boost(b,Vector2i(2,2))
	await settle()
	await capture("08-wood")
	g.prepare(14)
	g.deck = ["glow","nova","meteor","forge","bloom","bind"]
	g.start_level()
	check(g.arena.world == "yard" and g.arena.ground.get_cell_atlas_coords(Vector2i(4,2)).y == 1,
		"yard scene preserves plantable lanes")
	b = g.battle
	b.resources.sun = 1250
	b.plants.add(b,"glow",Vector2i(0,4))
	b.plants.add(b,"meteor",Vector2i(3,1))
	b.plants.add(b,"nova",Vector2i(4,2))
	b.plants.add(b,"forge",Vector2i(6,3))
	b.enemies.spawn(b,"boss",2,1150)
	b.enemies.spawn(b,"maul",1,1170)
	b.enemies.spawn(b,"ward",3,1100)
	tick(b,1.3)
	await settle()
	await capture("09-yard")
	var rail_start: Vector2i = b.grid.rail
	tick(b,7.1)
	g.arena.sync_fixtures()
	check(b.grid.rail != rail_start and g.arena.moving_barrier.get_meta("tile") == b.grid.rail,
		"scene obstacle moves with the gameplay cell")

func scenario(data, deck: Array):
	var b = Battle.new(data,data.levels[0],deck)
	b.waves.clock = 99999
	b.resources.sun = 5000
	return b

func verify_units(data) -> void:
	for id in data.plants:
		var b = scenario(data,[id])
		var tile := Vector2i(4,2)
		check(b.plants.add(b,id,tile),"place " + id)
		b.enemies.spawn(b,"plate",2,805)
		var e: Dictionary = b.enemies.actors[0]
		if id in ["heal","bloom"]:
			b.grid.plots[Vector2i(4,1)] = {"d":data.plants.bark,"tile":Vector2i(4,1),"hp":10.0,"timers":[],"age":0.0,"pulse":0.0,"hit":0.0,"armor":0.0,"acid":0.0}
			b.plants.invalidate()
		tick(b,3.4)
		if id in ["glow","sol"]:
			var expected := 30 if id == "glow" else 38
			check(b.resources.drops.any(func(item): return item.value == expected), id + " produces")
		if id not in ["glow","heal","bloom","bark","lumen","choir"]:
			check(e.hp < e.d.hp, id + " deals damage")
		if id in ["heal","bloom"]:
			check(b.grid.plots[Vector2i(4,1)].hp > 10.0, id + " repairs")
		if id == "cryo":
			check(e.effects.has("slow"), "ice fusion slows")
		if id == "forge":
			check(e.effects.has("burn"), "fire fusion burns")
		if id == "snare":
			check(e.effects.has("poison") and e.effects.has("slow"), "net fusion poisons and slows")
		if id != "blast":
			b.resources.energy = 1
			check(b.plants.boost(b,tile) and b.resources.energy == 0,"spend energy on " + id)
	var b = scenario(data,["bark","frost"])
	var tile := Vector2i(2,0)
	b.plants.add(b,"bark",tile)
	b.enemies.spawn(b,"sling",0,Grid.center(tile).x+160)
	tick(b,3.2)
	check(b.grid.plots[tile].hp < b.grid.plots[tile].d.hp, "ranged enemy attacks plant")
	b.enemies.spawn(b,"ward",1,900)
	var shielded: Dictionary = b.enemies.actors[-1]
	Combat.enemy_hit(b,shielded,60)
	check(shielded.shield == 90 and shielded.hp == shielded.d.hp,"shield absorbs damage")
	b.enemies.spawn(b,"vault",0,Grid.center(tile).x+35)
	var jumper: Dictionary = b.enemies.actors[-1]
	tick(b,0.8)
	check(jumper.jumped and jumper.x < Grid.center(tile).x,"jump over plant")
	b.enemies.spawn(b,"nest",3,1060)
	var prior: int = b.enemies.serial
	tick(b,8.3)
	check(b.enemies.serial > prior,"summoner creates an enemy")
	b.enemies.spawn(b,"veil",3,1300)
	var veil: Dictionary = b.enemies.actors[-1]
	Combat.area(b,Vector2(1300,Grid.center(Vector2i(0,3)).y),45,1)
	check(veil.revealed,"AoE reveals hidden enemy")
	var lava = scenario(data,[])
	lava.enemies.spawn(lava,"skiff",2,Grid.EXIT+1)
	tick(lava,1)
	check(not lava.grid.defenses[2] and lava.kills == 1,"emergency defense sweeps its lane")
	lava.enemies.spawn(lava,"skiff",2,Grid.EXIT+1)
	tick(lava,1)
	check(lava.result == "loss","unprotected breach loses")
	var field = Battle.new(data,data.levels[10],[])
	var rail: Vector2i = field.grid.rail
	tick(field,8.2)
	check(field.grid.rail != rail,"moving terrain activates")
	var producer = scenario(data,["glow"])
	producer.plants.add(producer,"glow",Vector2i(0,0))
	tick(producer,1.1)
	var before: int = producer.resources.sun
	var drop: Dictionary = producer.resources.drops[0]
	check(producer.resources.collect(producer,Res.position(drop)) and producer.resources.sun == before+30,"click to collect produced resource")
	check(producer.plants.shovel(producer,Vector2i(0,0)) and producer.grid.plots.is_empty(),"shovel removes planting")

func verify_campaign(data) -> void:
	var started_at := Time.get_ticks_msec()
	for index in range(data.levels.size()):
		var stage: Dictionary = data.levels[index]
		var deck: Array = ["reed","glow","bark"]
		if index >= 2:
			deck.append("twin")
		if index >= 3:
			deck.append("frost")
		if index >= 4:
			deck.append("blast")
		if index >= 5:
			deck.append("spike")
		if index >= 12:
			deck.append("nova")
		if index >= 6:
			deck.append("bramble")
		if index >= 8:
			deck.append("lumen")
		if index >= 14:
			deck.append("temper")
		if index >= 16:
			deck.append("choir")
		var b = Battle.new(data,stage,deck)
		for elapsed in range(310):
			if b.result != "":
				print("Stage %02d %s, %ds, %d/%d wave spawns, %d kills, %d defenses" % [index+1,b.result,elapsed,b.waves.spawned,b.waves.total,b.kills,b.grid.defenses.count(true)])
				break
			for item in b.resources.drops.duplicate():
				b.resources.collect(b,Res.position(item))
			if elapsed < 12:
				b.plants.add(b,"glow",Vector2i(0,2 + (elapsed/4)%3))
			var priority := [0,1,2,3,4]
			priority.sort_custom(func(a,z): return pressure(b,a) > pressure(b,z))
			var primary: String = "reed"
			if index >= 14 and b.resources.sun >= 210:
				primary = "temper"
			elif deck.has("twin") and b.resources.sun >= 125:
				primary = "twin"
			for row in priority:
				if deck.has("blast") and pressure(b,row) > 9.7:
					b.plants.add(b,"blast",Vector2i(3,row))
				if pressure(b,row) > 0:
					for col in [2,1,3,4,5]:
						if b.plants.add(b,primary,Vector2i(col,row)):
							break
				if b.resources.energy > 0 and pressure(b,row) > 5.4:
					for col in range(1,5):
						var tile := Vector2i(col,row)
						if b.grid.plots.has(tile):
							b.plants.boost(b,tile)
							break
			tick(b,1.0)
		check(b.result == "win","playable campaign stage %d" % (index+1))
	print("Campaign simulation %d ms" % (Time.get_ticks_msec()-started_at))

func pressure(b, row: int) -> float:
	var result := 0.0
	for e in b.enemies.actors:
		if e.row == row and e.hp > 0:
			result += 0.8 + (1430.0-e.x) / 200.0 + e.hp / 420.0
	var wave: Dictionary = b.waves.waves[b.waves.index]
	if not b.waves.finished:
		for offset in range(b.waves.cursor,mini(b.waves.cursor+2,wave.spawns.size())):
			if wave.spawns[offset][1] == row:
				result += 0.2
	return result
