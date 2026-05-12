extends Node

const BATTLE_MAP_DIR := "res://Battle Maps"
const CHARACTER_TOKEN_DIR := "res://Character Tokens"
const RULESBOOK_PATH := "res://Reference/Rules/MonToons_Rules.pdf"

var battle_maps: Array[Dictionary] = []
var character_tokens: Array[Dictionary] = []


func _ready() -> void:
	refresh()


func refresh() -> void:
	battle_maps = _load_png_assets(BATTLE_MAP_DIR)
	character_tokens = _load_png_assets(CHARACTER_TOKEN_DIR)


func has_rulesbook() -> bool:
	return FileAccess.file_exists(RULESBOOK_PATH)


func get_rulesbook_path() -> String:
	return RULESBOOK_PATH


func get_rulesbook_global_path() -> String:
	return ProjectSettings.globalize_path(RULESBOOK_PATH)


func _load_png_assets(dir_path: String) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var dir := DirAccess.open(dir_path)

	if dir == null:
		push_warning("Missing asset directory: %s" % dir_path)
		return entries

	dir.list_dir_begin()

	while true:
		var file_name := dir.get_next()
		if file_name.is_empty():
			break
		if dir.current_is_dir():
			continue
		if file_name.get_extension().to_lower() != "png":
			continue

		var full_path := dir_path.path_join(file_name)
		entries.append({
			"name": _humanize_name(file_name),
			"path": full_path,
		})

	dir.list_dir_end()
	entries.sort_custom(_sort_assets_by_name)
	return entries


func _sort_assets_by_name(a: Dictionary, b: Dictionary) -> bool:
	return String(a.get("name", "")) < String(b.get("name", ""))


func _humanize_name(file_name: String) -> String:
	var cleaned := file_name.get_basename()
	cleaned = cleaned.replace("Copy of ", "")
	cleaned = cleaned.replace(" (Official)", "")
	cleaned = cleaned.replace(" (OFFICIAL)", "")
	cleaned = cleaned.replace(" Token", "")
	cleaned = cleaned.replace("_", " ")
	return cleaned.strip_edges()
