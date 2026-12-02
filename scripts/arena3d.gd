extends Node3D

## 2.5D battlefield: a fully 3D stage with billboard hand-drawn characters.
## Route wrapping, free tower placement and radial combat live in the
## simulation; this node only presents that state and handles camera picking.

const Grid = preload("res://scripts/grid_manager.gd")
const Combat = preload("res://scripts/combat_system.gd")
const Lab = preload("res://scripts/terrain_lab.gd")

const PALETTES := {
	"court": {
		"grass_a": Color("#2f5b2c"), "grass_b": Color("#547a35"), "patch": Color("#7d8f43"),
		"soil": Color("#5b4229"), "rim": Color("#a87b4d"), "glow": Color("#e7c67c"),
		"sky_top": Color("#5f93bd"), "sky_horizon": Color("#efd7a9"), "sun": Color("#ffecc7"),
		"sun_energy": 1.25, "fog": 0.0, "fog_color": Color("#dbe6c6"),
		"accent": Color("#c9e878"), "trunk": Color("#5d432b"), "prop": "tree", "orb": Color("#c9ff9e")
	},
	"wood": {
		"grass_a": Color("#1d3329"), "grass_b": Color("#31483a"), "patch": Color("#4c5b3e"),
		"soil": Color("#3d312b"), "rim": Color("#6f5c4a"), "glow": Color("#b9a8ff"),
		"sky_top": Color("#1d2340"), "sky_horizon": Color("#54527a"), "sun": Color("#cfd8ff"),
		"sun_energy": 0.82, "fog": 0.016, "fog_color": Color("#6b7597"),
		"accent": Color("#9ea7ff"), "trunk": Color("#3a2f2a"), "prop": "tree", "orb": Color("#b9b0ff")
	},
	"yard": {
		"grass_a": Color("#4a3b2c"), "grass_b": Color("#6a5639"), "patch": Color("#8a6a44"),
		"soil": Color("#4a3628"), "rim": Color("#b07a45"), "glow": Color("#ffb45c"),
		"sky_top": Color("#7c6a58"), "sky_horizon": Color("#e2b37c"), "sun": Color("#ffd9a3"),
		"sun_energy": 1.1, "fog": 0.007, "fog_color": Color("#c9a27b"),
		"accent": Color("#ffbe74"), "trunk": Color("#5b4632"), "prop": "gear", "orb": Color("#ffd08a")
	},
	"rime": {
		"grass_a": Color("#3b5968"), "grass_b": Color("#688794"), "patch": Color("#9fb8c2"),
		"soil": Color("#455a66"), "rim": Color("#a9c9d6"), "glow": Color("#c8f4ff"),
		"sky_top": Color("#223b57"), "sky_horizon": Color("#9fc8dd"), "sun": Color("#e6fbff"),
		"sun_energy": 1.05, "fog": 0.013, "fog_color": Color("#a9c9d9"),
		"accent": Color("#c8f2ff"), "trunk": Color("#4a5c68"), "prop": "crystal", "orb": Color("#c8f2ff")
	}
}

const COLORS := {
	"mint": Color("#bcf5a0"), "gold": Color("#ffd06e"), "ice": Color("#a4eeff"),
	"fire": Color("#ff9c57"), "violet": Color("#d2a4ff"), "scrap": Color("#f3cbb0"),
	"heal": Color("#a6ffcd")
}

var world := ""
var grid
var routes
var battle
var selection := ""
var interactive := true
var camera_enabled := true
var reduced_motion := false
var high_contrast := false
var built_world := ""
var palette: Dictionary = PALETTES["court"]

var cam: Camera3D
var env_node: WorldEnvironment
var sun: DirectionalLight3D
var ground_mat: ShaderMaterial

var scenery_root: Node3D
var fixtures_root: Node3D
var core_root: Node3D
var units_root: Node3D
var shots_root: Node3D
var drops_root: Node3D
var fx_root: Node3D
var roots_mesh: MeshInstance3D
var plot_marks: MeshInstance3D
var ghost_root: Node3D
var ghost_sprite: Sprite3D
var ghost_ring: MeshInstance3D
var particles: GPUParticles3D

var plant_nodes: Dictionary = {}
var enemy_nodes: Dictionary = {}
var shot_nodes: Dictionary = {}
var drop_nodes: Dictionary = {}
var fx_nodes: Dictionary = {}
var textures: Dictionary = {}
var ring_good: StandardMaterial3D
var ring_bad: StandardMaterial3D

var rail_beacon: Node3D
var trap_beacon: Node3D
var core_canopy: StandardMaterial3D
var core_orbs: Node3D
var core_light: OmniLight3D
var root_signature := ""
var ring_tex: Texture2D
var dot_tex: Texture2D
var shadow_mat: StandardMaterial3D
var drop_ring_sun: StandardMaterial3D
var drop_ring_energy: StandardMaterial3D
var gate_marks: Array = []
var trauma := 0.0
var shake_clock := 0.0
var core_seen := -1.0

var yaw := -0.08
var elevation := 0.74
var cam_distance := 22.0
var dragging := false

func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 44.0
	cam.near = 0.1
	cam.far = 140.0
	cam.current = true
	add_child(cam)

	scenery_root = Node3D.new()
	add_child(scenery_root)
	fixtures_root = Node3D.new()
	add_child(fixtures_root)
	core_root = Node3D.new()
	add_child(core_root)
	units_root = Node3D.new()
	add_child(units_root)
	shots_root = Node3D.new()
	add_child(shots_root)
	drops_root = Node3D.new()
	add_child(drops_root)
	fx_root = Node3D.new()
	add_child(fx_root)

	roots_mesh = MeshInstance3D.new()
	roots_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var root_material := StandardMaterial3D.new()
	root_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	root_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	root_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	root_material.albedo_color = Color(0.52, 0.98, 0.48, 0.55)
	root_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	root_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	roots_mesh.material_override = root_material
	add_child(roots_mesh)

	plot_marks = MeshInstance3D.new()
	plot_marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plot_marks.visible = false
	var mark_material := StandardMaterial3D.new()
	mark_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mark_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mark_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mark_material.albedo_color = Color(0.7, 1.0, 0.62, 0.42)
	mark_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mark_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	plot_marks.material_override = mark_material
	add_child(plot_marks)

	ghost_root = Node3D.new()
	add_child(ghost_root)
	ghost_sprite = Sprite3D.new()
	ghost_sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	ghost_sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	ghost_sprite.pixel_size = 0.014
	ghost_sprite.shaded = true
	ghost_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_sprite.visible = false
	ghost_root.add_child(ghost_sprite)
	ghost_ring = MeshInstance3D.new()
	var ghost_torus := TorusMesh.new()
	ghost_torus.inner_radius = 0.93
	ghost_torus.outer_radius = 1.0
	ghost_torus.rings = 48
	ghost_torus.ring_segments = 6
	ghost_ring.mesh = ghost_torus
	ghost_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost_ring.visible = false
	ghost_root.add_child(ghost_ring)

	ring_tex = Lab.ring_texture()
	dot_tex = Lab.dot_texture()
	shadow_mat = Lab.decal(dot_tex, Color(0.01, 0.03, 0.03, 0.36), false)
	drop_ring_sun = Lab.decal(ring_tex, Color(1.0, 0.82, 0.42, 0.65), true)
	drop_ring_energy = Lab.decal(ring_tex, Color(0.62, 1.0, 0.78, 0.65), true)
	ring_good = Lab.glow(Color(0.55, 1.0, 0.58, 0.55), 1.4)
	ring_bad = Lab.glow(Color(1.0, 0.35, 0.30, 0.5), 1.2)
	_set_camera()

func setup(world_id: String, stage_grid, stage_routes, stage_battle = null) -> void:
	grid = stage_grid
	routes = stage_routes
	if stage_battle != null:
		battle = stage_battle
	if world != world_id or built_world != world_id:
		world = world_id
		palette = PALETTES.get(world, PALETTES["court"])
		_build_world()
		built_world = world_id
	_build_fixtures()
	_build_plot_marks()
	_clear_units()
	trauma = 0.0
	core_seen = -1.0
	if cam != null:
		cam.h_offset = 0.0
		cam.v_offset = 0.0
	show()

func tile_at(point: Vector2) -> Vector2i:
	return Grid.at(point)

func pick_ground(screen: Vector2):
	if cam == null:
		return null
	var origin := cam.project_ray_origin(screen)
	var direction := cam.project_ray_normal(screen)
	if absf(direction.y) < 0.00001:
		return null
	var distance := -origin.y / direction.y
	if distance <= 0.0:
		return null
	var point := origin + direction * distance
	return Vector2(point.x, point.z)

func sync(stage_battle, selected: String, active: bool, motion_off: bool, contrast: bool) -> void:
	battle = stage_battle
	selection = selected
	interactive = active
	if not camera_enabled:
		dragging = false
	reduced_motion = motion_off
	high_contrast = contrast
	if battle == null:
		return
	var clock: float = battle.trail_time
	_sync_plants(clock)
	_sync_enemies(clock)
	_sync_shots(clock)
	_sync_drops(clock)
	_sync_fx(clock)
	_sync_roots()
	_update_ghost(clock)
	_update_core(clock)
	_update_fixtures(clock)
	_update_route_marks(clock)
	if core_seen >= 0.0 and battle.core_hp < core_seen - 0.01:
		add_trauma(0.5)
	core_seen = battle.core_hp
	if ground_mat != null:
		ground_mat.set_shader_parameter("grid_alpha", 0.0)
	if plot_marks != null:
		plot_marks.visible = interactive and not selection.is_empty() and selection not in ["shovel", "boost"]
	if roots_mesh.material_override is StandardMaterial3D:
		var root_mat: StandardMaterial3D = roots_mesh.material_override
		root_mat.albedo_color = Color(0.7, 1.0, 0.62, 0.82 if high_contrast else 0.55)
	if particles != null:
		particles.emitting = not reduced_motion
	if env_node != null and env_node.environment != null:
		var base_fog: float = float(palette.fog)
		var level_fog: bool = bool(battle.level.get("fog", false))
		env_node.environment.fog_enabled = base_fog > 0.0 or level_fog
		env_node.environment.fog_density = maxf(base_fog, 0.014 if level_fog else 0.0)

func add_trauma(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, 1.0)

func _process(delta: float) -> void:
	if not visible:
		return
	if dragging and not Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		dragging = false
	if trauma <= 0.0:
		if cam.h_offset != 0.0 or cam.v_offset != 0.0:
			cam.h_offset = 0.0
			cam.v_offset = 0.0
		return
	trauma = maxf(0.0, trauma - delta * 1.7)
	shake_clock += delta * 31.0
	var strength: float = trauma * trauma * (0.0 if reduced_motion else 1.0)
	cam.h_offset = sin(shake_clock * 1.7) * 0.16 * strength
	cam.v_offset = sin(shake_clock * 2.3) * 0.12 * strength

func _unhandled_input(event: InputEvent) -> void:
	if not visible or not camera_enabled:
		return
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			cam_distance = clampf(cam_distance - (1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1.1), 9.0, 30.0)
			_set_camera()
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_MIDDLE:
			dragging = event.pressed
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and dragging:
		yaw -= event.relative.x * 0.006
		elevation = clampf(elevation + event.relative.y * 0.004, 0.38, 1.22)
		_set_camera()
		get_viewport().set_input_as_handled()

func reset_camera() -> void:
	yaw = -0.08
	elevation = 0.74
	cam_distance = 22.0
	_set_camera()

func _set_camera() -> void:
	var target := Vector3(-1.0, 0.35, 0.0)
	var offset := Vector3(
		sin(yaw) * cos(elevation),
		sin(elevation),
		cos(yaw) * cos(elevation)
	) * cam_distance
	cam.position = target + offset
	cam.look_at(target, Vector3.UP)

func _build_world() -> void:
	_clear_children(scenery_root)
	if env_node != null:
		env_node.queue_free()
		env_node = null
	if sun != null:
		sun.queue_free()
		sun = null
	if particles != null:
		particles.queue_free()
		particles = null
	_build_environment()
	_build_ground()
	_build_paths()
	_build_props()
	_build_core()
	_build_particles()

func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = palette.sky_top
	sky_material.sky_horizon_color = palette.sky_horizon
	sky_material.ground_bottom_color = palette.grass_a.darkened(0.35)
	sky_material.ground_horizon_color = palette.sky_horizon.darkened(0.2)
	sky_material.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.72
	environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	environment.glow_enabled = true
	environment.glow_intensity = 0.62
	environment.glow_bloom = 0.09
	environment.fog_enabled = float(palette.fog) > 0.0
	environment.fog_light_color = palette.fog_color
	environment.fog_density = float(palette.fog)
	environment.fog_sky_affect = 0.55
	environment.adjustment_enabled = true
	environment.adjustment_saturation = 1.06

	env_node = WorldEnvironment.new()
	env_node.environment = environment
	add_child(env_node)

	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = palette.sun
	sun.light_energy = float(palette.sun_energy)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 46.0
	add_child(sun)

func _build_ground() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(34.0, 24.0)
	var mesh := MeshInstance3D.new()
	mesh.mesh = plane
	ground_mat = ShaderMaterial.new()
	ground_mat.shader = load("res://assets/terrain/ground3d.gdshader")
	ground_mat.set_shader_parameter("grass_a", palette.grass_a)
	ground_mat.set_shader_parameter("grass_b", palette.grass_b)
	ground_mat.set_shader_parameter("patch", palette.patch)
	ground_mat.set_shader_parameter("grid_cell", Grid.CELL.x)
	mesh.material_override = ground_mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scenery_root.add_child(mesh)

func _build_paths() -> void:
	gate_marks.clear()
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/terrain/path3d.gdshader")
	material.set_shader_parameter("soil", palette.soil)
	material.set_shader_parameter("rim", palette.rim)
	material.set_shader_parameter("glow", palette.glow)
	for route_index in range(routes.route_count()):
		var data: Dictionary = routes.routes[route_index]
		var points: PackedVector2Array = data.points
		var mesh := MeshInstance3D.new()
		mesh.mesh = Lab.ribbon(points, 1.75, 0.035)
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		scenery_root.add_child(mesh)
		_add_gate(route_index, points[0])

func _add_gate(route_index: int, point: Vector2) -> void:
	var gate := Node3D.new()
	gate.position = Vector3(point.x, 0.0, point.y)
	var heading: Vector2 = routes.heading(route_index, 0.5)
	gate.rotation.y = atan2(heading.x, heading.y)
	var pillar_material := Lab.solid(palette.rim.darkened(0.25), 0.8)
	for side in [-0.95, 0.95]:
		var pillar := MeshInstance3D.new()
		var cylinder := CylinderMesh.new()
		cylinder.top_radius = 0.14
		cylinder.bottom_radius = 0.2
		cylinder.height = 1.7
		pillar.mesh = cylinder
		pillar.material_override = pillar_material
		pillar.position = Vector3(side, 0.85, 0.0)
		gate.add_child(pillar)
	var lintel := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(2.3, 0.16, 0.24)
	lintel.mesh = box
	lintel.material_override = Lab.glow(palette.glow, 1.4)
	lintel.position = Vector3(0.0, 1.72, 0.0)
	gate.add_child(lintel)
	var mark := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.24
	cone.height = 0.42
	cone.radial_segments = 4
	mark.mesh = cone
	mark.material_override = Lab.glow(Color("#ffd57c"), 2.6)
	mark.position = Vector3(0.0, 2.18, 0.0)
	mark.rotation_degrees = Vector3(180, 0, 45)
	gate.add_child(mark)
	gate_marks.append(mark)
	scenery_root.add_child(gate)

func _build_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(world) + 1977
	var prop_kind: String = palette.prop
	for index in range(26):
		var angle := float(index) / 26.0 * TAU
		var point := Vector2(cos(angle) * 14.2, sin(angle) * 9.5)
		var kind := prop_kind
		if index % 5 == 3:
			kind = "tree" if world != "rime" else "crystal"
		var prop := Lab.make_prop(kind, palette.accent, palette.trunk, rng)
		prop.position = Vector3(point.x, 0.0, point.y)
		prop.rotation.y = rng.randf_range(0.0, TAU)
		var scale := rng.randf_range(0.78, 1.35)
		prop.scale = Vector3(scale, scale, scale)
		scenery_root.add_child(prop)
	for point in [Vector2(-6.8, -6.4), Vector2(1.8, -6.9), Vector2(-3.6, 6.8), Vector2(6.2, 6.7), Vector2(-8.8, 5.2)]:
		if routes != null and routes.distance_to(point) < 2.2:
			continue
		var prop := Lab.make_prop(prop_kind, palette.accent, palette.trunk, rng)
		prop.position = Vector3(point.x, 0.0, point.y)
		prop.rotation.y = rng.randf_range(0.0, TAU)
		prop.scale = Vector3(0.9, 0.9, 0.9)
		scenery_root.add_child(prop)

func _build_core() -> void:
	_clear_children(core_root)
	core_root.position = Vector3(-10.8, 0.0, 0.0)
	var stone := Lab.solid(Color("#6b6152"), 0.9)
	var plinth := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 2.5
	cylinder.bottom_radius = 2.8
	cylinder.height = 0.32
	cylinder.radial_segments = 24
	plinth.mesh = cylinder
	plinth.material_override = stone
	plinth.position.y = 0.16
	core_root.add_child(plinth)

	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 1.8
	torus.outer_radius = 2.0
	torus.rings = 32
	torus.ring_segments = 8
	ring.mesh = torus
	ring.material_override = Lab.glow(palette.glow, 1.2)
	ring.position.y = 0.36
	core_root.add_child(ring)

	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.34
	trunk_mesh.bottom_radius = 0.52
	trunk_mesh.height = 1.6
	trunk.mesh = trunk_mesh
	trunk.material_override = Lab.solid(palette.trunk, 0.92)
	trunk.position.y = 1.15
	core_root.add_child(trunk)

	core_canopy = StandardMaterial3D.new()
	core_canopy.albedo_color = palette.orb
	core_canopy.roughness = 0.45
	core_canopy.emission_enabled = true
	core_canopy.emission = palette.orb
	core_canopy.emission_energy_multiplier = 1.6
	var canopy := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.55
	sphere.height = 2.5
	sphere.radial_segments = 16
	sphere.rings = 8
	canopy.mesh = sphere
	canopy.material_override = core_canopy
	canopy.position.y = 2.55
	core_root.add_child(canopy)

	core_orbs = Node3D.new()
	core_orbs.position.y = 2.5
	core_root.add_child(core_orbs)
	for index in range(5):
		var orb := MeshInstance3D.new()
		var orb_mesh := SphereMesh.new()
		orb_mesh.radius = 0.16
		orb_mesh.height = 0.32
		orb_mesh.radial_segments = 8
		orb_mesh.rings = 4
		orb.mesh = orb_mesh
		orb.material_override = Lab.glow(palette.orb, 2.4)
		var angle := float(index) / 5.0 * TAU
		orb.position = Vector3(cos(angle) * 2.15, 0.0, sin(angle) * 2.15)
		core_orbs.add_child(orb)

	core_light = OmniLight3D.new()
	core_light.light_color = palette.orb
	core_light.light_energy = 1.5
	core_light.omni_range = 9.0
	core_light.position.y = 2.4
	core_root.add_child(core_light)

func _build_particles() -> void:
	particles = GPUParticles3D.new()
	particles.amount = 72
	particles.lifetime = 9.0
	particles.preprocess = 4.0
	particles.position = Vector3(0.0, 1.2, 0.0)
	particles.visibility_aabb = AABB(Vector3(-16, -3, -11), Vector3(32, 10, 22))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(13.0, 0.8, 7.5)
	process.direction = Vector3(0, 1, 0)
	process.spread = 40.0
	process.initial_velocity_min = 0.04
	process.initial_velocity_max = 0.18
	process.gravity = Vector3(0, 0.015, 0)
	process.scale_min = 0.55
	process.scale_max = 1.35
	process.color = palette.accent
	particles.process_material = process
	var quad := QuadMesh.new()
	quad.size = Vector2(0.12, 0.12)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.albedo_texture = dot_tex
	material.albedo_color = palette.accent
	material.vertex_color_use_as_albedo = true
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	quad.material = material
	particles.draw_pass_1 = quad
	add_child(particles)

func _build_fixtures() -> void:
	_clear_children(fixtures_root)
	rail_beacon = null
	trap_beacon = null
	if grid != null:
		for tile in grid.blocked:
			if grid.path_tiles.has(tile):
				continue
			fixtures_root.add_child(_make_blocker(tile))
	if battle == null or not bool(battle.level.get("rail", false)) or routes == null:
		return
	rail_beacon = _make_fixture("rail")
	trap_beacon = _make_fixture("trap")
	fixtures_root.add_child(rail_beacon)
	fixtures_root.add_child(trap_beacon)

func _build_plot_marks() -> void:
	var segments: Array = []
	if grid != null:
		var half := Grid.CELL.x * 0.44
		var tick := 0.24
		for row in range(Grid.ROWS):
			for column in range(Grid.COLS):
				var tile := Vector2i(column, row)
				if not grid.plantable(tile):
					continue
				var center: Vector2 = Grid.center(tile)
				for sx in [-1.0, 1.0]:
					for sz in [-1.0, 1.0]:
						var corner := center + Vector2(sx * half, sz * half)
						segments.append([corner, corner + Vector2(-sx * tick, 0.0)])
						segments.append([corner, corner + Vector2(0.0, -sz * tick)])
	plot_marks.mesh = Lab.links(segments, 0.035, 0.048) if not segments.is_empty() else null

func _make_blocker(tile: Vector2i) -> Node3D:
	var root := Node3D.new()
	var point: Vector2 = Grid.center(tile)
	root.position = Vector3(point.x, 0.0, point.y)
	var stone := Lab.solid(palette.soil.darkened(0.22), 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = tile.x * 73 + tile.y * 131
	for index in range(3):
		var rock := MeshInstance3D.new()
		var sphere := SphereMesh.new()
		sphere.radius = rng.randf_range(0.28, 0.46)
		sphere.height = sphere.radius * 1.5
		sphere.radial_segments = 6
		sphere.rings = 3
		rock.mesh = sphere
		rock.material_override = stone
		rock.position = Vector3(rng.randf_range(-0.35, 0.35), sphere.radius * 0.55, rng.randf_range(-0.35, 0.35))
		rock.rotation.y = rng.randf_range(0.0, TAU)
		root.add_child(rock)
	return root

func _make_fixture(kind: String) -> Node3D:
	var root := Node3D.new()
	var core := MeshInstance3D.new()
	if kind == "rail":
		var box := BoxMesh.new()
		box.size = Vector3(0.55, 0.55, 0.55)
		core.mesh = box
		root.rotation.y = PI * 0.25
		core.material_override = Lab.glow(Color("#ffe6a6"), 1.8)
	else:
		var sphere := SphereMesh.new()
		sphere.radius = 0.32
		sphere.height = 0.64
		core.mesh = sphere
		core.material_override = Lab.glow(Color("#ffd06e"), 2.2)
	root.add_child(core)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.7
	torus.outer_radius = 0.86
	torus.rings = 24
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = Lab.glow(palette.glow, 1.4)
	ring.position.y = -0.05
	root.add_child(ring)
	root.position.y = 0.55
	return root

func _update_route_marks(clock: float) -> void:
	if battle == null or gate_marks.is_empty():
		return
	var active := {}
	if not battle.waves.finished and battle.waves.index < battle.waves.waves.size():
		var wave: Dictionary = battle.waves.waves[battle.waves.index]
		for index in range(battle.waves.cursor, wave.spawns.size()):
			active[int(wave.spawns[index][1])] = true
	for route_index in range(gate_marks.size()):
		var mark: MeshInstance3D = gate_marks[route_index]
		if mark == null or not is_instance_valid(mark):
			continue
		mark.visible = active.has(route_index)
		if mark.visible:
			var pulse: float = 1.0 + sin(clock * 5.0 + route_index) * 0.14
			mark.scale = Vector3(pulse, pulse, pulse)

func _update_fixtures(clock: float) -> void:
	if battle == null or routes == null:
		return
	if rail_beacon != null:
		var point: Vector2 = routes.pos(2, battle.rail_progress)
		rail_beacon.position = Vector3(point.x, 0.55 + sin(clock * 2.0) * 0.12, point.y)
		rail_beacon.rotation.y += 0.02
	if trap_beacon != null:
		var point: Vector2 = routes.pos(2, minf(18.0, routes.length(2) - 2.0))
		trap_beacon.position = Vector3(point.x, 0.55 + sin(clock * 3.0) * 0.1, point.y)
		var pulse := 1.0 + sin(clock * 4.0) * 0.08
		trap_beacon.scale = Vector3(pulse, pulse, pulse)

func _sync_plants(clock: float) -> void:
	var alive := {}
	for tile in battle.grid.plots:
		alive[tile] = true
		var plot: Dictionary = battle.grid.plots[tile]
		var entry = plant_nodes.get(tile)
		if entry == null:
			entry = _make_plant(plot)
			plant_nodes[tile] = entry
		var point: Vector2 = Grid.center(tile)
		var root: Node3D = entry.root
		var sprite: Sprite3D = entry.sprite
		root.position = Vector3(point.x, 0.0, point.y)
		var swell: float = 1.0 + float(plot.pulse) * 0.28
		var grow: float = clampf(float(plot.age) * 6.0, 0.0, 1.0)
		sprite.scale = Vector3(swell * grow, grow / maxf(swell, 0.1), 1.0)
		sprite.position.y = 0.92 + sin(plot.age * 2.3 + float(tile.y) * 0.7) * 0.04 - plot.pulse * 0.12
		var tint := Color.WHITE
		if plot.hit > 0.0:
			tint = Color("#ffc7ad")
		elif plot.get("acid", 0.0) > 0.0:
			tint = Color("#d6ff9a")
		sprite.modulate = tint
		_update_bar(entry.bar, plot.hp / plot.d.hp, plot.hp < plot.d.hp, clock)
	for tile in plant_nodes.keys():
		if not alive.has(tile):
			_free_node(plant_nodes[tile].root)
			plant_nodes.erase(tile)

func _make_plant(plot: Dictionary) -> Dictionary:
	var root := Node3D.new()
	units_root.add_child(root)
	var soil := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.58
	cylinder.bottom_radius = 0.64
	cylinder.height = 0.07
	cylinder.radial_segments = 14
	soil.mesh = cylinder
	soil.material_override = Lab.solid(palette.soil, 0.95)
	soil.position.y = 0.035
	root.add_child(soil)
	var sprite := Sprite3D.new()
	sprite.texture = _texture(plot.d.id)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = 0.014 * (1.07 if plot.d.role == "融合" else 1.0)
	sprite.shaded = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position.y = 0.95
	root.add_child(sprite)
	var bar := _make_bar(1.1, 0.1, Color("#9ff58a"))
	bar.root.position.y = 2.05
	root.add_child(bar.root)
	return {"root": root, "sprite": sprite, "bar": bar}

func _sync_enemies(clock: float) -> void:
	var alive := {}
	for e in battle.enemies.actors:
		alive[e.uid] = true
		var entry = enemy_nodes.get(e.uid)
		if entry == null:
			entry = _make_enemy(e)
			enemy_nodes[e.uid] = entry
		var point: Vector2 = Combat.enemy_pos(battle, e)
		var root: Node3D = entry.root
		var sprite: Sprite3D = entry.sprite
		var big: float = 1.47 if e.d.mode == "boss" else (1.14 if e.d.mode in ["smash", "summon", "armor"] else 0.96)
		root.position = Vector3(point.x, 0.0, point.y)
		var phase: float = e.age * (12.0 if e.d.mode == "rush" else 7.0) + float(e.uid)
		var bounce: float = absf(sin(phase)) * 0.06 if e.moving else 0.0
		sprite.position.y = 0.78 * big + bounce
		var pop: float = clampf(float(e.age) * 5.0, 0.0, 1.0)
		sprite.scale = Vector3.ONE * pop
		var heading: Vector2 = routes.heading(e.row, e.x)
		sprite.flip_h = heading.x > 0.0
		var alpha: float = 1.0
		if not e.revealed:
			alpha = 0.45
		if e.hp <= 0:
			alpha = minf(1.0, e.dead / 0.38)
		var tint := Color(1, 1, 1, alpha)
		if e.hit > 0.0:
			tint = Color(1.0, 0.78, 0.62, alpha)
		elif e.effects.has("freeze"):
			tint = Color(0.62, 0.88, 1.0, alpha)
		elif e.effects.has("slow"):
			tint = Color(0.78, 0.92, 1.0, alpha)
		sprite.modulate = tint
		var show_bar: bool = e.hp > 0 and (e.hp < e.d.hp or e.d.mode == "boss")
		_update_bar(entry.bar, e.hp / e.d.hp, show_bar, clock)
		entry.bar.root.position.y = 1.55 * big + 0.55
	for uid in enemy_nodes.keys():
		if not alive.has(uid):
			_free_node(enemy_nodes[uid].root)
			enemy_nodes.erase(uid)

func _make_enemy(e: Dictionary) -> Dictionary:
	var root := Node3D.new()
	units_root.add_child(root)
	var big: float = 1.47 if e.d.mode == "boss" else (1.14 if e.d.mode in ["smash", "summon", "armor"] else 0.96)
	root.add_child(_make_shadow(1.05 * big))
	var sprite := Sprite3D.new()
	sprite.texture = _texture(e.d.id)
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = 0.0135 * big
	sprite.shaded = true
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sprite.position.y = 0.78 * big
	root.add_child(sprite)
	var bar := _make_bar(1.0 * big, 0.09 * big, Color("#ffb077"))
	bar.root.position.y = 1.55 * big + 0.55
	root.add_child(bar.root)
	return {"root": root, "sprite": sprite, "bar": bar}

func _make_shadow(size: float) -> MeshInstance3D:
	var shadow := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(size, size)
	shadow.mesh = plane
	shadow.material_override = shadow_mat
	shadow.position.y = 0.052
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return shadow

func _sync_shots(clock: float) -> void:
	var alive := {}
	for shot in battle.projectiles.shots:
		if shot.delay > 0.0:
			continue
		alive[shot.uid] = true
		var entry = shot_nodes.get(shot.uid)
		if entry == null:
			entry = _make_shot(shot.color)
			shot_nodes[shot.uid] = entry
		var node: MeshInstance3D = entry
		node.position = Vector3(shot.pos.x, 0.78 + sin(clock * 9.0 + float(shot.uid)) * 0.04, shot.pos.y)
	for uid in shot_nodes.keys():
		if not alive.has(uid):
			_free_node(shot_nodes[uid])
			shot_nodes.erase(uid)

func _make_shot(color_id: String) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.11
	sphere.height = 0.22
	sphere.radial_segments = 8
	sphere.rings = 4
	node.mesh = sphere
	var tint: Color = COLORS.get(color_id, COLORS["mint"])
	node.material_override = Lab.glow(tint, 3.2)
	shots_root.add_child(node)
	return node

func _sync_drops(clock: float) -> void:
	var alive := {}
	for item in battle.resources.drops:
		alive[item.uid] = true
		var entry = drop_nodes.get(item.uid)
		if entry == null:
			entry = _make_drop(item)
			drop_nodes[item.uid] = entry
		var root: Node3D = entry.root
		var sprite: Sprite3D = entry.sprite
		var ring: MeshInstance3D = entry.ring
		root.position = Vector3(item.p.x, 0.0, item.p.y)
		var lift: float = 0.48 + minf(float(item.t) * 2.0, 1.0) * 0.16 + sin(float(item.t) * 4.0) * 0.05
		sprite.position.y = lift
		ring.rotation.y = float(item.t) * 1.6
		var fade: float = 1.0 if float(item.t) < 15.0 else clampf(1.0 - (float(item.t) - 15.0) / 2.0, 0.3, 1.0)
		sprite.modulate = Color(1, 1, 1, fade)
		ring.material_override = drop_ring_sun if item.kind == "sun" else drop_ring_energy
	for uid in drop_nodes.keys():
		if not alive.has(uid):
			_free_node(drop_nodes[uid].root)
			drop_nodes.erase(uid)

func _make_drop(item: Dictionary) -> Dictionary:
	var is_sun: bool = item.kind == "sun"
	var root := Node3D.new()
	drops_root.add_child(root)
	var sprite := Sprite3D.new()
	sprite.texture = _texture("sun_dew" if is_sun else "pulse_bean")
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.pixel_size = 0.0058
	sprite.shaded = true
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(sprite)
	var ring := MeshInstance3D.new()
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var torus := TorusMesh.new()
	torus.inner_radius = 0.28
	torus.outer_radius = 0.42
	torus.rings = 20
	torus.ring_segments = 6
	ring.mesh = torus
	ring.material_override = drop_ring_sun if is_sun else drop_ring_energy
	ring.position.y = 0.055
	root.add_child(ring)
	return {"root": root, "sprite": sprite, "ring": ring}

func _sync_fx(clock: float) -> void:
	var alive := {}
	for spark in battle.particles:
		if not spark.has("uid"):
			continue
		alive[spark.uid] = true
		var entry = fx_nodes.get(spark.uid)
		if entry == null:
			entry = _make_fx(spark)
			fx_nodes[spark.uid] = entry
		var node: MeshInstance3D = entry
		var progress: float = clampf(spark.t / 0.65, 0.0, 1.0)
		var radius: float = maxf(0.12, spark.size / 40.0 * (0.25 + 0.76 * progress))
		node.position = Vector3(spark.p.x, 0.07, spark.p.y)
		node.scale = Vector3(radius, 1.0, radius)
		var tint: Color = COLORS.get(spark.kind, COLORS["gold"])
		tint.a = (1.0 - progress) * 0.85
		var material: StandardMaterial3D = node.material_override
		material.albedo_color = tint
		material.emission = tint
		material.emission_energy_multiplier = 1.5
	for uid in fx_nodes.keys():
		if not alive.has(uid):
			_free_node(fx_nodes[uid])
			fx_nodes.erase(uid)

func _make_fx(spark: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var plane := PlaneMesh.new()
	plane.size = Vector2(2.0, 2.0)
	node.mesh = plane
	var tint: Color = COLORS.get(spark.kind, COLORS["gold"])
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_texture = ring_tex
	material.albedo_color = tint
	material.emission_enabled = true
	material.emission = tint
	material.emission_energy_multiplier = 1.5
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	node.material_override = material
	fx_root.add_child(node)
	return node

func _sync_roots() -> void:
	var keys: Array = battle.grid.plots.keys()
	keys.sort_custom(func(a, z): return (a.x * 100 + a.y) < (z.x * 100 + z.y))
	var parts: PackedStringArray = []
	for key in keys:
		parts.append("%d:%d" % [key.x, key.y])
	var signature := "|".join(parts)
	if signature == root_signature:
		return
	root_signature = signature
	var segments: Array = []
	for tile in keys:
		var point: Vector2 = Grid.center(tile)
		for offset in [Vector2i(1, 0), Vector2i(0, 1)]:
			if battle.grid.plots.has(tile + offset):
				segments.append([point, Grid.center(tile + offset)])
	if segments.is_empty():
		roots_mesh.mesh = null
	else:
		roots_mesh.mesh = Lab.links(segments, 0.14, 0.055)

func _update_ghost(clock: float) -> void:
	ghost_sprite.visible = false
	ghost_ring.visible = false
	if not interactive or selection.is_empty() or battle == null:
		return
	var ground = pick_ground(get_viewport().get_mouse_position())
	if ground == null:
		return
	var tile := Grid.at(ground)
	if not Grid.inside(tile):
		return
	var point: Vector2 = Grid.center(tile)
	if selection in ["shovel", "boost"]:
		var has_plant: bool = battle.grid.plots.has(tile)
		ghost_ring.visible = has_plant
		ghost_ring.position = Vector3(point.x, 0.06, point.y)
		ghost_ring.scale = Vector3(0.75, 1.0, 0.75)
		var ok: bool = has_plant and (selection == "shovel" or battle.resources.energy > 0)
		ghost_ring.material_override = ring_good if ok else ring_bad
		return
	if not battle.deck.has(selection):
		return
	var ok: bool = battle.plants.plantable(battle, selection, tile)
	ghost_sprite.texture = _texture(selection)
	ghost_sprite.visible = true
	ghost_sprite.position = Vector3(point.x, 0.95 + sin(clock * 3.0) * 0.03, point.y)
	ghost_sprite.modulate = Color(1, 1, 1, 0.58) if ok else Color(1, 0.34, 0.3, 0.46)
	var reach := _preview_range(selection)
	ghost_ring.visible = reach > 0.05
	if ghost_ring.visible:
		ghost_ring.position = Vector3(point.x, 0.06, point.y)
		ghost_ring.scale = Vector3(reach, 1.0, reach)
		ghost_ring.material_override = ring_good if ok else ring_bad

func _preview_range(id: String) -> float:
	if not battle.data.plants.has(id):
		return 0.0
	var reach := 0.0
	var data: Dictionary = battle.data.plants[id]
	for action in data.actions:
		if action.type == "shot":
			reach = maxf(reach, 5.4)
		elif action.has("range"):
			reach = maxf(reach, float(action.range) / 40.0)
	return reach

func _update_core(clock: float) -> void:
	if core_canopy == null:
		return
	var ratio: float = battle.core_ratio() if battle != null else 1.0
	var healthy: Color = palette.orb
	var hurt := Color("#ff8a66")
	var tint := healthy.lerp(hurt, 1.0 - ratio)
	core_canopy.albedo_color = tint
	core_canopy.emission = tint
	core_canopy.emission_energy_multiplier = 0.7 + ratio * 1.9
	if core_light != null:
		core_light.light_color = tint
		core_light.light_energy = 0.5 + ratio * 1.2
	if core_orbs != null:
		core_orbs.rotation.y = clock * 0.35

func _make_bar(width: float, height: float, color: Color) -> Dictionary:
	var root := Node3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(width, height)
	var back := MeshInstance3D.new()
	back.mesh = quad
	back.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var back_material := StandardMaterial3D.new()
	back_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	back_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	back_material.albedo_color = Color(0.04, 0.09, 0.10, 0.82)
	back_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	back.material_override = back_material
	root.add_child(back)
	var fill := MeshInstance3D.new()
	fill.mesh = quad
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var fill_material := StandardMaterial3D.new()
	fill_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_material.albedo_color = color
	fill_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	fill.material_override = fill_material
	fill.position.z = 0.002
	root.add_child(fill)
	return {"root": root, "fill": fill, "width": width}

func _update_bar(bar: Dictionary, ratio: float, visible: bool, _clock: float) -> void:
	var root: Node3D = bar.root
	root.visible = visible
	if not root.visible:
		return
	var fill: MeshInstance3D = bar.fill
	var width: float = bar.width
	var value := clampf(ratio, 0.0, 1.0)
	fill.scale = Vector3(maxf(value, 0.02), 1.0, 1.0)
	fill.position.x = -width * (1.0 - value) * 0.5
	var origin: Vector3 = root.global_position
	root.global_transform = Transform3D(cam.global_transform.basis, origin)

func _texture(id: String) -> Texture2D:
	if not textures.has(id):
		var path := "res://assets/plants/%s.svg" % id
		if not ResourceLoader.exists(path):
			path = "res://assets/enemies/%s.svg" % id
		if not ResourceLoader.exists(path):
			path = "res://assets/pickups/%s.svg" % id
		textures[id] = load(path)
	return textures[id]

func _clear_units() -> void:
	for key in plant_nodes:
		_free_node(plant_nodes[key].root)
	plant_nodes.clear()
	for key in enemy_nodes:
		_free_node(enemy_nodes[key].root)
	enemy_nodes.clear()
	for key in shot_nodes:
		_free_node(shot_nodes[key])
	shot_nodes.clear()
	for key in drop_nodes:
		_free_node(drop_nodes[key].root)
	drop_nodes.clear()
	for key in fx_nodes:
		_free_node(fx_nodes[key])
	fx_nodes.clear()
	root_signature = ""

func _clear_children(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _free_node(node: Node) -> void:
	if node != null and is_instance_valid(node):
		node.queue_free()
