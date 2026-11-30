extends RefCounted

var plants: Dictionary = {}
var enemies: Dictionary = {}
var levels: Array = []
var worlds: Array = []
var recipes: Array = []

func read_data(path: String) -> Variant:
	return JSON.parse_string(FileAccess.get_file_as_string("res://data/" + path + ".json"))

func _init() -> void:
	for p in read_data("plants"):
		plants[p.id] = p
	for e in read_data("enemies"):
		enemies[e.id] = e
	recipes = read_data("fusions")
	var campaign: Dictionary = read_data("campaign")
	worlds = campaign.worlds
	var enemy_ids: Array = enemies.keys()
	for record in campaign.levels:
		var index := levels.size()
		var groups: PackedStringArray = String(record[2]).split("|")
		var waves: Array = []
		for group in groups:
			var entries: Array = []
			for spawn in group.split(" ", false):
				entries.append([enemy_ids[spawn.unicode_at(0) - 97], int(spawn.substr(1))])
			waves.append({"spawns": entries, "gap": 5.0 if index == 0 else 4.0 - floorf(index / 5.0) * 0.6,
				"prep": 12.0 if waves.is_empty() else 7.0, "flag": waves.size() == groups.size() - 1})
		levels.append({"id": index, "world": int(index / 5.0), "name": record[0], "brief": record[1],
			"sun": record[3], "blocked": record[4], "waves": waves,
			"fog": (index >= 5 and index < 10) or index == 18, "rail": index >= 10})
