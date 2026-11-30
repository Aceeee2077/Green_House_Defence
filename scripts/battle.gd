extends RefCounted

enum ClickResult { IGNORED, HANDLED, PLANTED }

const Grid = preload("res://scripts/grid_manager.gd")
const Plants = preload("res://scripts/plant_manager.gd")
const Enemies = preload("res://scripts/enemy_manager.gd")
const Waves = preload("res://scripts/wave_manager.gd")
const Resources = preload("res://scripts/resource_manager.gd")
const Projectiles = preload("res://scripts/projectile_manager.gd")
const Combat = preload("res://scripts/combat_system.gd")

var data
var grid
var waves
var resources
var plants := Plants.new()
var enemies := Enemies.new()
var projectiles := Projectiles.new()
var level: Dictionary
var deck: Array
var rng := RandomNumberGenerator.new()
var sweeps: Array = []
var particles: Array = []
var audio: Callable
var result := ""
var kills := 0
var plants_planted := 0
var sun_collected := 0
var energy_collected := 0
var trail_time := 0.0
var rail_time := 7.0
var trap_time := 8.0
var message := ""
var message_time := 0.0
var speed_scale := 1.0
var damage_scale := 1.0
var auto_collect := false
var root_clock := 12.0

const SCALES := [
	{"speed": 0.90, "damage": 0.80, "sun": 75},
	{"speed": 1.00, "damage": 1.00, "sun": 0},
	{"speed": 1.08, "damage": 1.25, "sun": -40},
]

func _init(catalog, stage: Dictionary, loadout: Array, play_sound: Callable = Callable(), tier: int = 1) -> void:
	data = catalog
	level = stage
	deck = loadout.duplicate()
	grid = Grid.new(stage)
	waves = Waves.new(stage.waves)
	var scale: Dictionary = SCALES[clampi(tier, 0, 2)]
	speed_scale = float(scale.speed)
	damage_scale = float(scale.damage)
	resources = Resources.new(maxi(50, int(stage.sun) + int(scale.sun)))
	audio = play_sound
	rng.seed = int(stage.id) * 811 + 361
	notice("布置防线 · 相邻植株会连成根系")

func notice(line: String) -> void:
	message = line
	message_time = 2.85

func sound(id: String) -> void:
	if audio.is_valid():
		audio.call(id)

func fx(point: Vector2, kind: String, radius: float) -> void:
	if particles.size() > 220:
		return
	particles.append({"p":point, "kind":kind, "size":radius, "t":0.0, "seed": particles.size() * 2.71 + trail_time})

func click(tile: Vector2i, point: Vector2, action: String) -> ClickResult:
	if result != "":
		return ClickResult.IGNORED
	if resources.collect(self, point):
		return ClickResult.HANDLED
	if not grid.inside(tile):
		return ClickResult.IGNORED
	match action:
		"shovel": return ClickResult.HANDLED if plants.shovel(self, tile) else ClickResult.IGNORED
		"boost": return ClickResult.HANDLED if plants.boost(self, tile) else ClickResult.IGNORED
		"": notice("选择一张种子卡再点击地块")
		_: return ClickResult.PLANTED if plants.add(self, action, tile) else ClickResult.IGNORED
	return ClickResult.IGNORED

func advance(delta: float) -> void:
	var remaining := minf(delta, 0.25)
	while remaining > 0.00001 and result.is_empty():
		var dt := minf(remaining, 1.0 / 60.0)
		step(dt)
		remaining -= dt

func step(dt: float) -> void:
	trail_time += dt
	message_time = maxf(0, message_time - dt)
	waves.step(self, dt)
	resources.step(self, dt)
	plants.step(self, dt)
	projectiles.step(self, dt)
	enemies.step(self, dt)
	for i in range(sweeps.size() - 1, -1, -1):
		var s: Dictionary = sweeps[i]
		for e in enemies.actors:
			if e.hp > 0 and e.row == s.row and absf(e.x - s.x) <= 40:
				Combat.enemy_hit(self, e, 10000, "", false)
		s.x += 850.0 * dt
		if s.x > 1490:
			sweeps.remove_at(i)
	if level.rail:
		terrain(dt)
	for i in range(particles.size() - 1, -1, -1):
		particles[i].t += dt
		if particles[i].t >= 0.65:
			particles.remove_at(i)
	if result.is_empty() and waves.finished and enemies.alive() == 0:
		result = "win"

func terrain(dt: float) -> void:
	rail_time -= dt
	trap_time -= dt
	if rail_time <= 0:
		rail_time += 7.0
		for offset in range(1, Grid.ROWS + 1):
			var tile := Vector2i(6, posmod(grid.rail.y + offset, Grid.ROWS))
			if grid.plantable(tile):
				grid.rail = tile
				fx(grid.center(tile), "scrap", 62)
				break
	if trap_time <= 0:
		trap_time += 8.0
		var point := Grid.center(grid.trap)
		Combat.area(self, point, 140, 105, "root", "gold")
		fx(point, "gold", 120)
