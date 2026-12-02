extends SceneTree

## Headless integration smoke test. Builds the real main scene, starts battles,
## drives the 3D arena sync and checks the simulation/UI hand-off. It never
## opens a window and never captures screenshots.

const Entry = preload("res://main.tscn")
const Catalog = preload("res://scripts/level_manager.gd")
const Progress = preload("res://scripts/save_manager.gd")
const Grid = preload("res://scripts/grid_manager.gd")

var failures := 0
var test_path := ""

func _initialize() -> void:
	run.call_deferred()

func check(success: bool, description: String) -> void:
	if not success:
		failures += 1
		push_error("FAIL " + description)

func settle() -> void:
	await process_frame
	await process_frame

func find_plantable_near(b, point: Vector2, radius: int = 4) -> Vector2i:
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

func run() -> void:
	test_path = "res://.runtime/qa/smoke-3d.cfg"
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + suffix))
	var g = Entry.instantiate()
	g.save = Progress.new(test_path)
	root.add_child(g)
	await settle()

	check(g.screen == "title", "main scene opens on the title screen")
	check(g.arena is Node3D, "battlefield root is a 3D node")
	check(g.arena.cam is Camera3D and g.arena.cam.current, "3D arena owns the current camera")
	check(not g.arena.visible, "arena stays hidden outside battle")

	g.level = 0
	g.deck = ["reed", "glow", "bark"]
	g.start_level()
	await settle()
	check(g.screen == "battle", "campaign battle starts")
	check(g.arena.visible and g.arena.world == "court", "court world is built")
	check(g.arena.env_node != null and g.arena.env_node.environment != null, "world environment exists")
	check(g.arena.sun != null and g.arena.sun.shadow_enabled, "directional light casts shadows")
	check(g.arena.routes.route_count() == 5, "arena exposes all five approach routes")
	check(g.arena.scenery_root.get_child_count() > 5, "procedural scenery is generated")
	check(g.arena.ground_mat != null and g.arena.ground_mat.shader != null, "ground shader loads")
	check(load("res://assets/terrain/path3d.gdshader") != null, "path shader loads")
	check(g.arena.ring_tex != null and g.arena.dot_tex != null, "procedural textures generate")

	var b = g.battle
	check(b != null, "battle simulation exists")
	b.waves.clock = 99999.0
	b.resources.sun = 5000
	var approach: Vector2 = b.routes.pos(0, 4.0)
	var tile := find_plantable_near(b, approach)
	check(Grid.inside(tile), "a build plot is available")
	check(b.plants.add(b, "reed", tile), "tower plants on the free field")
	b.enemies.spawn(b, "skiff", 0, 4.0)
	b.resources.drop(Grid.center(tile) + Vector2(0.3, -0.3), 25)
	b.fx(Grid.center(tile), "gold", 40)
	for _step in range(30):
		b.advance(1.0 / 60.0)
	await settle()

	check(g.arena.plant_nodes.has(tile), "3D arena mirrors a planted tower")
	check(not g.arena.enemy_nodes.is_empty(), "3D arena mirrors enemies")
	check(not g.arena.drop_nodes.is_empty(), "3D arena mirrors pickups")
	check(not g.arena.fx_nodes.is_empty(), "3D arena mirrors effects")
	check(b.projectiles.serial > 0, "radial towers fire at the approaching enemy")

	var center_ray = g.arena.pick_ground(Vector2(root.size.x * 0.5, root.size.y * 0.5))
	check(center_ray != null, "camera ray picks the ground plane")
	check(g._over_hud(Vector2(100, 60)), "top HUD is treated as UI")
	check(not g._over_hud(Vector2(800, 500)), "battlefield clicks bypass the HUD guard")

	b.core_hp = 85.0
	b.result = "win"
	await settle()
	check(g.modal == "result", "win opens the result overlay")
	check(g.stars == 3, "core durability grants three medals")
	check(g.save.frontier == 1, "campaign progress is recorded")

	g.retry()
	await settle()
	check(g.battle != b and g.arena.plant_nodes.is_empty(), "retry rebuilds the 3D arena")
	check(g.battle.core_hp == 100.0, "retry restores core durability")

	g.save.frontier = 19
	g.level = 15
	g.deck = ["reed", "glow", "bark"]
	g.start_level()
	await settle()
	check(g.arena.world == "rime" and g.arena.built_world == "rime", "frost world rebuild switches scenery")
	check(g.arena.scenery_root.get_child_count() > 5, "frost scenery survives the rebuild")

	g.go("title")
	await settle()
	check(not g.arena.visible, "leaving battle hides the 3D arena")

	root.remove_child(g)
	g.free()
	await settle()
	for suffix in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path + suffix))
	print("Smoke completed with %d failures" % failures)
	quit(1 if failures else 0)
