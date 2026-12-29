extends Node

## Localización mínima. Carga CSV si las traducciones importadas no están disponibles.

const CSV_PATH: String = "res://data/localization/strings.csv"

var current_locale: String = "es"
var _csv_table: Dictionary = {}


func _ready() -> void:
	_load_csv_fallback()
	set_locale("es")


func set_locale(locale: String) -> void:
	current_locale = locale
	TranslationServer.set_locale(locale)
	EventBus.locale_changed.emit(locale)


func t(key: String) -> String:
	var translated: String = tr(key)
	if translated != key:
		return translated
	if _csv_table.has(key):
		var row: Dictionary = _csv_table[key]
		if row.has(current_locale):
			return str(row[current_locale])
		if row.has("es"):
			return str(row["es"])
	return key


func _load_csv_fallback() -> void:
	if not FileAccess.file_exists(CSV_PATH):
		return
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	if file == null:
		return
	var header: PackedStringArray = file.get_csv_line()
	if header.size() < 2:
		return
	while not file.eof_reached():
		var cols: PackedStringArray = file.get_csv_line()
		if cols.size() == 0 or cols[0].is_empty():
			continue
		var row: Dictionary = {}
		for i in range(1, min(header.size(), cols.size())):
			row[header[i]] = cols[i]
		_csv_table[cols[0]] = row
