extends RefCounted

const FILE := "user://campaign.cfg"
const PREVIOUS_TITLE := "苔光防线"
var path: String
var config := ConfigFile.new()
var frontier := 0
var medals: Dictionary = {}
var recipes: Array = []
var endless_best := 0
var achievements: Array = []
var stats: Dictionary = {"kills": 0, "plants": 0, "sun": 0}
var daily_date := ""
var daily_best := 0
var music := 0.64
var sfx := 0.76
var fullscreen := false
var reduced_motion := false
var difficulty := 1
var auto_collect := false
var high_contrast := false

func _init(save_path: String = FILE, previous_path: String = "") -> void:
	path = save_path
	var migrate := false
	if config.load(path) != OK and config.load(path + ".bak") != OK:
		var old_file := previous_path
		if old_file.is_empty() and path == FILE:
			var userdata := ProjectSettings.globalize_path(FILE).get_base_dir().get_base_dir()
			old_file = userdata.path_join(PREVIOUS_TITLE).path_join("campaign.cfg")
		if not old_file.is_empty():
			migrate = config.load(old_file) == OK or config.load(old_file + ".bak") == OK
	frontier = clampi(int(config.get_value("campaign", "frontier", 0)), 0, 19)
	medals = config.get_value("campaign", "medals", {})
	recipes = config.get_value("campaign", "recipes", [])
	endless_best = clampi(int(config.get_value("campaign", "endless_best", 0)), 0, 40)
	achievements = config.get_value("campaign", "achievements", [])
	var stored: Dictionary = config.get_value("campaign", "stats", {})
	stats = {"kills": int(stored.get("kills", 0)), "plants": int(stored.get("plants", 0)), "sun": int(stored.get("sun", 0))}
	daily_date = str(config.get_value("campaign", "daily_date", ""))
	daily_best = clampi(int(config.get_value("campaign", "daily_best", 0)), 0, 20)
	music = clampf(float(config.get_value("sound", "music", 0.64)), 0.0, 1.0)
	sfx = clampf(float(config.get_value("sound", "sfx", 0.76)), 0.0, 1.0)
	fullscreen = bool(config.get_value("video", "fullscreen", false))
	reduced_motion = bool(config.get_value("video", "reduced_motion", false))
	difficulty = clampi(int(config.get_value("game", "difficulty", 1)), 0, 2)
	auto_collect = bool(config.get_value("game", "auto_collect", false))
	high_contrast = bool(config.get_value("video", "high_contrast", false))
	if migrate:
		persist()

func record_win(index: int, stars: int) -> bool:
	medals[index] = maxi(medals.get(index, 0), stars)
	frontier = maxi(frontier, mini(19, index + 1))
	return persist() == OK

func record_endless(wave: int) -> bool:
	if wave <= endless_best:
		return true
	endless_best = clampi(wave, 0, 40)
	return persist() == OK

func record_daily(date_key: String, wave: int) -> bool:
	if date_key != daily_date:
		daily_date = date_key
		daily_best = clampi(wave, 0, 20)
	elif wave <= daily_best:
		return true
	else:
		daily_best = clampi(wave, 0, 20)
	return persist() == OK

func persist() -> int:
	config.set_value("campaign", "frontier", frontier)
	config.set_value("campaign", "medals", medals)
	config.set_value("campaign", "recipes", recipes)
	config.set_value("campaign", "endless_best", endless_best)
	config.set_value("campaign", "achievements", achievements)
	config.set_value("campaign", "stats", stats)
	config.set_value("campaign", "daily_date", daily_date)
	config.set_value("campaign", "daily_best", daily_best)
	config.set_value("sound", "music", music)
	config.set_value("sound", "sfx", sfx)
	config.set_value("video", "fullscreen", fullscreen)
	config.set_value("video", "reduced_motion", reduced_motion)
	config.set_value("game", "difficulty", difficulty)
	config.set_value("game", "auto_collect", auto_collect)
	config.set_value("video", "high_contrast", high_contrast)
	var err := config.save(path + ".tmp")
	if err != OK:
		return err
	var target := ProjectSettings.globalize_path(path)
	if FileAccess.file_exists(path):
		err = DirAccess.copy_absolute(target, target + ".bak")
		if err != OK:
			return err
	return DirAccess.rename_absolute(target + ".tmp", target)
