extends Node
## Loads the supplied vocabulary CSV and builds a category-specific pool for every stage.

const CSV_PATH := "res://data/vocabulary_latest.csv"
const MAX_STAGES := 21
const STAGE_RAID_BOSS := 21
const REGULAR_STAGE_MAX_TOTAL_HP := 10
const BOSS_STAGE_HP := {
	3: 10,
	6: 10,
	9: 12,
	12: 12,
	15: 18,
	18: 18,
	20: 25,
	21: 150,
}

const REGULAR_STAGE_CATEGORIES := {
	1: ["greetings"],
	2: ["pronouns"],
	4: ["family"],
	5: ["numbers"],
	7: ["hobbies and activities"],
	8: ["day"],
	10: ["occupations"],
	11: ["month"],
	13: ["places"],
	14: ["state"],
	16: ["adjectives"],
	17: ["nouns"],
	19: ["weather and seasons"],
}

const BOSS_STAGES := [3, 6, 9, 12, 15, 18, 20, 21]

var _entries_by_category: Dictionary = {}
var _load_error := ""
var _loaded := false


func _ready() -> void:
	reload_vocabulary()


func reload_vocabulary() -> bool:
	_entries_by_category.clear()
	_load_error = ""
	_loaded = false
	if not FileAccess.file_exists(CSV_PATH):
		_load_error = "Vocabulary file is missing: %s" % CSV_PATH
		push_error(_load_error)
		return false
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		_load_error = "Could not open vocabulary file: %s" % CSV_PATH
		push_error(_load_error)
		return false
	var headers := file.get_csv_line()
	if headers.is_empty():
		file.close()
		_load_error = "The vocabulary CSV has no header row."
		push_error(_load_error)
		return false
	headers[0] = headers[0].trim_prefix("\ufeff").strip_edges()
	for required_header in ["UniqueID", "Mandarin", "Pinyin", "English", "Category"]:
		if not headers.has(required_header):
			file.close()
			_load_error = "The vocabulary CSV needs a '%s' column." % required_header
			push_error(_load_error)
			return false
	var seen_ids: Dictionary = {}
	while not file.eof_reached():
		var cells := file.get_csv_line()
		if cells.size() < headers.size():
			continue
		var entry: Dictionary = {}
		for index in range(headers.size()):
			entry[headers[index].strip_edges()] = cells[index].strip_edges()
		var unique_id := str(entry.get("UniqueID", ""))
		var category := _normalize_category(str(entry.get("Category", "")))
		if unique_id.is_empty() or category.is_empty():
			continue
		if str(entry.get("Mandarin", "")).is_empty() or str(entry.get("Pinyin", "")).is_empty() or str(entry.get("English", "")).is_empty():
			continue
		if seen_ids.has(unique_id):
			push_warning("Ignoring duplicate vocabulary ID '%s'." % unique_id)
			continue
		seen_ids[unique_id] = true
		entry["Category"] = category
		if not _entries_by_category.has(category):
			_entries_by_category[category] = []
		var category_entries: Array = _entries_by_category[category]
		category_entries.append(entry)
		_entries_by_category[category] = category_entries
	file.close()
	_loaded = true
	if _entries_by_category.is_empty():
		_load_error = "The vocabulary CSV contains no complete, categorized words."
		push_error(_load_error)
		return false
	return true


func get_vocabulary_for_stage(stage: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if stage < 1 or stage > MAX_STAGES:
		return result
	if not _loaded and not reload_vocabulary():
		return result
	if stage == STAGE_RAID_BOSS:
		return get_all_vocabulary()
	if is_boss_stage(stage):
		var seen_ids: Dictionary = {}
		for preceding_stage in range(1, stage + 1):
			for entry in _get_regular_stage_vocabulary(preceding_stage):
				var unique_id := str(entry.get("UniqueID", ""))
				if not unique_id.is_empty() and not seen_ids.has(unique_id):
					seen_ids[unique_id] = true
					result.append(entry.duplicate(true))
		return result
	return _get_regular_stage_vocabulary(stage)


func _get_regular_stage_vocabulary(stage: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for category in REGULAR_STAGE_CATEGORIES.get(stage, []):
		var category_entries: Array = _entries_by_category.get(_normalize_category(str(category)), [])
		for entry in category_entries:
			result.append((entry as Dictionary).duplicate(true))
	return result


func get_categories_for_stage(stage: int) -> Array[String]:
	var result: Array[String] = []
	if stage == STAGE_RAID_BOSS:
		return get_all_categories()
	if is_boss_stage(stage):
		var seen_categories: Dictionary = {}
		for preceding_stage in range(1, stage + 1):
			for category in REGULAR_STAGE_CATEGORIES.get(preceding_stage, []):
				var normalized := _normalize_category(str(category))
				if not seen_categories.has(normalized):
					seen_categories[normalized] = true
					result.append(normalized)
	elif REGULAR_STAGE_CATEGORIES.has(stage):
		for category in REGULAR_STAGE_CATEGORIES[stage]:
			result.append(str(category))
	return result


func is_boss_stage(stage: int) -> bool:
	return BOSS_STAGES.has(stage)


func has_stage_content(stage: int) -> bool:
	if not _loaded and not reload_vocabulary():
		return false
	return get_vocabulary_for_stage(stage).size() >= 4


## Boss stages have one enemy with its own level-specific HP. Regular stages
## keep their existing HP split between two grunt encounters.
func get_stage_enemy_hp(stage: int) -> Dictionary:
	var pool_size := get_vocabulary_for_stage(stage).size()
	if pool_size <= 0:
		return {"grunt_1": 0, "grunt_2": 0, "boss": 0, "total": 0}
	if is_boss_stage(stage):
		var boss_hp := int(BOSS_STAGE_HP.get(stage, 0))
		return {"grunt_1": 0, "grunt_2": 0, "boss": boss_hp, "total": boss_hp}
	var total_regular_hp := mini(pool_size, REGULAR_STAGE_MAX_TOTAL_HP)
	var first_grunt_hp := floori(float(total_regular_hp) / 2.0)
	var second_grunt_hp := total_regular_hp - first_grunt_hp
	return {"grunt_1": first_grunt_hp, "grunt_2": second_grunt_hp, "boss": 0, "total": total_regular_hp}


func get_stage_title(stage: int) -> String:
	return get_stage_display_topic(stage)


func get_stage_display_topic(stage: int) -> String:
	match stage:
		1: return "Greetings"
		2: return "Pronouns"
		3: return "👑 Huge Knight"
		4: return "Family"
		5: return "Numbers"
		6: return "👑 Pumpkin Jack"
		7: return "Hobbies"
		8: return "Days of Week"
		9: return "👑 Mummy King"
		10: return "Occupations"
		11: return "Months"
		12: return "👑 Stone Golem"
		13: return "Places"
		14: return "States & Moods"
		15: return "👑 Ice Wizard"
		16: return "Adjectives"
		17: return "Common Nouns"
		18: return "👑 Dark Knight"
		19: return "Weather & Seasons"
		20: return "🐉 Red Dragon"
		21: return "🐉 Celestial Sovereign"
		_: return "Vocabulary"


func is_raid_boss_stage(stage: int) -> bool:
	return stage == STAGE_RAID_BOSS


func get_load_error() -> String:
	return _load_error


func get_total_vocabulary_count() -> int:
	var total := 0
	for category in _entries_by_category:
		var category_entries: Array = _entries_by_category[category]
		total += category_entries.size()
	return total


func get_all_vocabulary() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not _loaded and not reload_vocabulary():
		return result
	for category in _entries_by_category:
		for entry in _entries_by_category[category]:
			result.append((entry as Dictionary).duplicate(true))
	return result


func get_all_categories() -> Array[String]:
	var result: Array[String] = []
	if not _loaded and not reload_vocabulary():
		return result
	for category in _entries_by_category:
		result.append(str(category))
	result.sort()
	return result


func _normalize_category(category: String) -> String:
	return category.strip_edges().to_lower().replace("_", " ").replace("-", " ")
