extends RefCounted

enum ClickResult { IGNORED, HANDLED, PLANTED }

const Grid = preload("res://scripts/grid_manager.gd")
const Routes = preload("res://scripts/route_manager.gd")
const Plants = preload("res://scripts/plant_manager.gd")
const Enemies = preload("res://scripts/enemy_manager.gd")
const Waves = preload("res://scripts/wave_manager.gd")
const Resources = preload("res://scripts/resource_manager.gd")
const Projectiles = preload("res://scripts/projectile_manager.gd")
const Combat = preload("res://scripts/combat_system.gd")
const Status = preload("res://scripts/status_effect_system.gd")

const CORE_MAX := 100.0
const RAIL_ROUTE := 2

var data
var routes
var grid
var waves
var resources
var plants := Plants.new()
var enemies := Enemies.new()
var projectiles := Projectiles.new()
var level: Dictionary
var deck: Array
var rng := RandomNumberGenerator.new()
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
var rail_progress := 7.0
var message := ""
var message_time := 0.0
var fx_serial := 0
var speed_scale := 1.0
var damage_scale := 1.0
var auto_collect := false
var root_clock := 12.0
var core_hp := CORE_MAX

const SCALES := [
	{"speed": 0.90, "damage": 0.80, "sun": 75},
	{"speed": 1.00, "damage": 1.00, "sun": 0},
	{"speed": 1.08, "damage": 1.25, "sun": -40},
]

func _init(catalog, stage: Dictionary, loadout: Array, play_sound: Callable = Callable(), tier: int = 1) -> void:
	data = catalog
	level = stage
	deck = loadout.duplicate()
	routes = Routes.new(int(stage.get("world", 0)))
	grid = Grid.new(stage, routes)
	waves = Waves.new(stage.waves)
	var scale: Dictionary = SCALES[clampi(tier, 0, 2)]
	speed_scale = float(scale.speed)
	damage_scale = float(scale.damage)
	resources = Resources.new(maxi(50, int(stage.sun) + int(scale.sun)))
	audio = play_sound
	rng.seed = int(stage.id) * 811 + 361
	core_hp = CORE_MAX
	notice("自由布塔 · 攻击按范围索敌，守住左侧温室核心")

func notice(line: String) -> void:
	message = line
	message_time = 2.85

func sound(id: String) -> void:
	if audio.is_valid():
		audio.call(id)

func fx(point: Vector2, kind: String, radius: float) -> void:
	if particles.size() > 220:
		return
	fx_serial += 1
	particles.append({"uid": fx_serial, "p": point, "kind": kind, "size": radius, "t": 0.0, "seed": particles.size() * 2.71 + trail_time})

func core_ratio() -> float:
	return clampf(core_hp / CORE_MAX, 0.0, 1.0)

func breach(cause: Dictionary) -> void:
	var damage := Enemies.leak_damage(cause)
	core_hp = maxf(0.0, core_hp - damage)
	fx(Combat.enemy_pos(self, cause), "gold", 78)
	sound("blast")
	notice("防线被突破 · 温室核心 -%d" % int(damage))
	if core_hp <= 0.0 and result.is_empty():
		result = "loss"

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
	if level.get("rail", false):
		terrain(dt)
	for i in range(particles.size() - 1, -1, -1):
		particles[i].t += dt
		if particles[i].t >= 0.65:
			particles.remove_at(i)
	if result.is_empty() and core_hp <= 0.0:
		result = "loss"
	if result.is_empty() and waves.finished and enemies.alive() == 0:
		result = "win"

func terrain(dt: float) -> void:
	rail_time -= dt
	trap_time -= dt
	if rail_time <= 0.0:
		rail_time += 7.0
		rail_progress = fposmod(rail_progress + 7.5, maxf(2.0, routes.length(RAIL_ROUTE) - 3.0))
		var point: Vector2 = routes.pos(RAIL_ROUTE, rail_progress)
		for actor in enemies.actors:
			if actor.hp > 0 and actor.row == RAIL_ROUTE and absf(actor.x - rail_progress) <= 2.4:
				actor.x = maxf(0.0, actor.x - 1.6)
				Status.apply(actor, "slow", 1.1)
				fx(Combat.enemy_pos(self, actor), "scrap", 46)
		fx(point, "scrap", 62)
		sound("blast")
	if trap_time <= 0.0:
		trap_time += 8.0
		var point: Vector2 = routes.pos(RAIL_ROUTE, minf(18.0, routes.length(RAIL_ROUTE) - 2.0))
		Combat.area(self, point, 3.4, 105, "root", "gold")
		fx(point, "gold", 120)
