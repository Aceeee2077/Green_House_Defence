extends Node

const Catalog = preload("res://scripts/level_manager.gd")
const Progress = preload("res://scripts/save_manager.gd")
const Fusion = preload("res://scripts/fusion_system.gd")
const Battle = preload("res://scripts/battle.gd")
const Endless = preload("res://scripts/endless_mode.gd")
const Achievements = preload("res://scripts/achievement_system.gd")
const DIFFICULTY_NAMES := ["芽苗", "标准", "钢甲"]
const Presentation = preload("res://scripts/ui_manager.gd")
const Sound = preload("res://scripts/audio_manager.gd")
const Arena = preload("res://arena.tscn")

var data := Catalog.new()
var save := Progress.new()
var audio := Sound.new()
var arena = Arena.instantiate()
var view: Node2D
var screen := "title"
var modal := ""
var settings_return := ""
var level := 0
var world := 0
var deck: Array = []
var battle
var selection := ""
var pace := 1.0
var mode := "campaign"
var endless_wave := 1
var daily_wave := 1
var new_achievements: Array = []
var stars := 0
var save_ok := true
var encyclopedia_id := "reed"
var encyclopedia_mode := "plants"
var reference_return := "title"
var ui_time := 0.0
var closing := false

func _ready() -> void:
	get_tree().auto_accept_quit = false
	get_window().min_size = Vector2i(800, 450)
	add_child(audio)
	audio.volume(save.music, save.sfx)
	audio.play_music("menu")
	add_child(arena)
	view = Presentation.new(self)
	view.scale = Vector2(1.2, 1.2)
	add_child(view)
	if save.fullscreen and not DisplayServer.get_name() == "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func _process(delta: float) -> void:
	ui_time += delta
	if screen == "battle":
		if modal.is_empty():
			battle.advance(delta * pace)
			if battle.result != "":
				conclude()
		var pointer_over_hud: bool = _over_hud(view.get_local_mouse_position())
		arena.camera_enabled = modal.is_empty()
		arena.sync(battle, selection if modal.is_empty() else "", modal.is_empty() and not pointer_over_hud, save.reduced_motion, save.high_contrast)
	view.queue_redraw()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		exit_game()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var ui_point: Vector2 = view.get_global_transform_with_canvas().affine_inverse() * event.position
		if event.button_index == MOUSE_BUTTON_LEFT:
			if view.activate(ui_point):
				get_viewport().set_input_as_handled()
			elif screen == "battle" and modal.is_empty() and not _over_hud(ui_point):
				var ground = arena.pick_ground(event.position)
				if ground != null:
					if battle.click(arena.tile_at(ground), ground, selection) == Battle.ClickResult.PLANTED:
						selection = ""
				get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			selection = ""
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			back()
		elif event.keycode == KEY_TAB:
			view.step_focus(-1 if event.shift_pressed else 1)
			get_viewport().set_input_as_handled()
		elif event.keycode in [KEY_ENTER, KEY_KP_ENTER]:
			if view.activate_focus():
				get_viewport().set_input_as_handled()
		elif screen == "battle" and modal.is_empty():
			match event.keycode:
				KEY_SPACE: change_pace()
				KEY_F: choose("shovel")
				KEY_E: choose("boost")
				KEY_HOME: arena.reset_camera()
				_:
					var index: int = event.keycode - KEY_1
					if index >= 0 and index < deck.size():
						choose(deck[index])

func _over_hud(point: Vector2) -> bool:
	return point.y < 106.0 or point.y > 802.0 \
		or (point.x < 222.0 and point.y < 296.0) \
		or (point.y < 244.0 and point.x > 224.0)

func go(page: String) -> void:
	screen = page
	modal = ""
	if page != "battle":
		mode = "campaign"
		arena.hide()
		audio.play_music("menu")
		if battle != null:
			battle = null

func show_map() -> void:
	world = int(save.frontier / 5.0)
	go("map")

func open_reference(page: String) -> void:
	reference_return = screen
	go(page)

func inspect(id: String) -> void:
	encyclopedia_id = id

func set_book(kind: String) -> void:
	encyclopedia_mode = kind
	if kind == "plants":
		encyclopedia_id = "reed"
	elif kind == "enemies":
		encyclopedia_id = "skiff"

func switch_world(index: int) -> void:
	world = index

func prepare(index: int) -> void:
	if index > save.frontier:
		return
	level = index
	world = int(index / 5.0)
	var available := Fusion.available(data, save, index)
	deck.clear()
	for id in available:
		if data.plants[id].role != "融合" and deck.size() < 7:
			deck.append(id)
	for id in save.recipes:
		if available.has(id) and deck.size() < 8:
			deck.append(id)
	go("loadout")

func change_deck(id: String) -> void:
	if deck.has(id):
		deck.erase(id)
	elif deck.size() < 8:
		deck.append(id)

func start_level() -> void:
	if deck.is_empty():
		return
	mode = "campaign"
	new_achievements = []
	battle = Battle.new(data, data.levels[level], deck, audio.play, save.difficulty)
	battle.auto_collect = save.auto_collect
	arena.setup(data.worlds[battle.level.world].id, battle.grid, battle.routes, battle)
	selection = ""
	pace = 1.0
	modal = ""
	screen = "battle"
	audio.play_music("frost" if battle.level.world == 3 else "field")

func endless_deck() -> Array:
	var result: Array = []
	var available := Fusion.available(data, save, 19)
	for id in available:
		if data.plants[id].role != "融合" and result.size() < 8:
			result.append(id)
	for id in save.recipes:
		if available.has(id) and result.size() < 8:
			result.append(id)
	return result

func start_endless() -> void:
	var loadout := endless_deck()
	if loadout.is_empty():
		return
	mode = "endless"
	endless_wave = 1
	new_achievements = []
	var seed_value := int(Time.get_unix_time_from_system()) % 100000
	battle = Battle.new(data, Endless.build(seed_value), loadout, audio.play, save.difficulty)
	battle.auto_collect = save.auto_collect
	arena.setup(data.worlds[0].id, battle.grid, battle.routes, battle)
	selection = ""
	pace = 1.0
	modal = ""
	screen = "battle"
	audio.play_music("field")

func today_key() -> String:
	return Time.get_date_string_from_system()

func daily_best_today() -> int:
	return save.daily_best if save.daily_date == today_key() else 0

func start_daily() -> void:
	var loadout := endless_deck()
	if loadout.is_empty():
		return
	mode = "daily"
	daily_wave = 1
	new_achievements = []
	var seed_value := int(today_key().replace("-", ""))
	battle = Battle.new(data, Endless.build_daily(seed_value), loadout, audio.play, save.difficulty)
	battle.auto_collect = save.auto_collect
	arena.setup(data.worlds[1].id, battle.grid, battle.routes, battle)
	selection = ""
	pace = 1.0
	modal = ""
	screen = "battle"
	audio.play_music("field")

func retry() -> void:
	match mode:
		"endless":
			start_endless()
		"daily":
			start_daily()
		_:
			start_level()

func leave_battle() -> void:
	go("title" if mode in ["endless", "daily"] else "map")

func choose(id: String) -> void:
	selection = "" if selection == id else id

func change_pace() -> void:
	pace = 1.0 if pace >= 3.0 else pace + 1.0

func pause() -> void:
	modal = "pause"

func resume() -> void:
	modal = ""

func conclude() -> void:
	if mode == "endless":
		endless_wave = mini(battle.waves.waves.size(), battle.waves.index + 1)
		stars = 0
		save_ok = save.record_endless(endless_wave)
	elif mode == "daily":
		daily_wave = mini(battle.waves.waves.size(), battle.waves.index + 1)
		stars = 0
		save_ok = save.record_daily(today_key(), daily_wave)
	elif battle.result == "win":
		stars = 1
		if battle.core_ratio() >= 0.45:
			stars += 1
		if battle.core_ratio() >= 0.8:
			stars += 1
		save_ok = save.record_win(level, stars)
	else:
		stars = 0
	save.stats.kills = int(save.stats.kills) + battle.kills
	save.stats.plants = int(save.stats.plants) + battle.plants_planted
	save.stats.sun = int(save.stats.sun) + battle.sun_collected
	new_achievements = Achievements.evaluate(data, save)
	if not new_achievements.is_empty():
		save.achievements.append_array(new_achievements)
	save_ok = save.persist() == OK and save_ok
	audio.play(battle.result)
	modal = "result"

func next_level() -> void:
	if level + 1 < data.levels.size():
		prepare(level + 1)
	else:
		go("map")

func settings() -> void:
	settings_return = modal
	modal = "settings"

func close_settings() -> void:
	save_ok = save.persist() == OK
	modal = settings_return

func set_vol(key: String, step: float) -> void:
	if key == "music":
		save.music = clampf(save.music + step, 0, 1)
	else:
		save.sfx = clampf(save.sfx + step, 0, 1)
	audio.volume(save.music, save.sfx)

func toggle_fullscreen() -> void:
	save.fullscreen = not save.fullscreen
	if not DisplayServer.get_name() == "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if save.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)

func toggle_reduced_motion() -> void:
	save.reduced_motion = not save.reduced_motion

func difficulty_name() -> String:
	return DIFFICULTY_NAMES[save.difficulty]

func cycle_difficulty() -> void:
	save.difficulty = (save.difficulty + 1) % DIFFICULTY_NAMES.size()

func toggle_auto_collect() -> void:
	save.auto_collect = not save.auto_collect
	if battle != null:
		battle.auto_collect = save.auto_collect

func toggle_high_contrast() -> void:
	save.high_contrast = not save.high_contrast

func back() -> void:
	match modal:
		"settings": close_settings()
		"pause": resume()
		"result": go("map")
		_:
			match screen:
				"battle": pause()
				"loadout": go("map")
				"book", "fusion", "achievements": go(reference_return)
				"title": pass
				_: go("title")

func craft(id: String) -> void:
	for recipe in data.recipes:
		if recipe.id == id and Fusion.assemble(recipe, data, save):
			audio.play("boost")
			return

func exit_game() -> void:
	if closing:
		return
	closing = true
	set_process(false)
	set_process_unhandled_input(false)
	audio.stop_all()
	await get_tree().create_timer(0.13).timeout
	get_tree().quit()
