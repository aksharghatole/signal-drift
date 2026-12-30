extends Node
## MessageDB.gd
##
## Loads messages from data/messages.json and exposes queries.
## Autoloaded as a singleton so every screen can call it.
##
## Usage:
##   MessageDB.get_all()             -> Array[Dictionary]
##   MessageDB.get_by_id("msg_001")  -> Dictionary or {}
##   MessageDB.get_current()         -> Dictionary or {}
##   MessageDB.record_decode(id)     -> records the current signal once

const DATA_PATH := "res://data/messages.json"

var _messages: Array = []
var _decoded_ids: Array[String] = []
var _last_decoded_id: String = ""


func _ready() -> void:
	_load()


func _load() -> void:
	if not FileAccess.file_exists(DATA_PATH):
		push_error("MessageDB: file not found: %s" % DATA_PATH)
		return

	var file := FileAccess.open(DATA_PATH, FileAccess.READ)
	if file == null:
		push_error("MessageDB: cannot open %s" % DATA_PATH)
		return

	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if parsed == null or typeof(parsed) != TYPE_DICTIONARY:
		push_error("MessageDB: invalid JSON in %s" % DATA_PATH)
		return

	if not validate_message_pack_document(parsed):
		push_error("MessageDB: unsupported version or invalid message pack")
		return

	_messages = parsed["messages"]
	reset()


func get_all() -> Array:
	return _messages.duplicate(true)


func get_count() -> int:
	return _messages.size()


func get_by_id(message_id: String) -> Dictionary:
	for m in _messages:
		if m.get("id", "") == message_id:
			return m.duplicate(true)
	return {}


## Bands unlock in order of their first appearance in the message pack.
## Every message in an earlier band must be decoded before the next opens.
func get_unlocked_bands() -> Array[String]:
	var bands: Array[String] = []
	for message in _messages:
		var band := str(message.get("band", "band_a"))
		if not bands.has(band):
			bands.append(band)
	var unlocked: Array[String] = []
	for band in bands:
		unlocked.append(band)
		for message in _messages:
			if str(message.get("band", "band_a")) == band:
				if not _decoded_ids.has(str(message.get("id", ""))):
					return unlocked
	return unlocked


func get_current() -> Dictionary:
	var unlocked := get_unlocked_bands()
	for message in _messages:
		if unlocked.has(str(message.get("band", "band_a"))) and not _decoded_ids.has(str(message.get("id", ""))):
			return message.duplicate(true)
	return {}


## Only the active target can be decoded; duplicate or locked IDs are rejected.
func record_decode(message_id: String) -> bool:
	var current := get_current()
	if current.is_empty() or current.get("id", "") != message_id or message_id.is_empty():
		return false
	_decoded_ids.append(message_id)
	_last_decoded_id = message_id
	return true


func get_decoded_ids() -> Array[String]:
	return _decoded_ids.duplicate()


func get_decoded_messages() -> Array[Dictionary]:
	var messages: Array[Dictionary] = []
	for message_id in _decoded_ids:
		var message := get_by_id(message_id)
		if not message.is_empty():
			messages.append(message)
	return messages


func get_last_decoded() -> Dictionary:
	return get_by_id(_last_decoded_id)


func reset() -> void:
	_decoded_ids.clear()
	_last_decoded_id = ""


## Only restore a valid ordered prefix; roll back any invalid input.
func restore_decoded_ids(ids: Array) -> bool:
	var previous := _decoded_ids.duplicate()
	var previous_last := _last_decoded_id
	reset()
	for id in ids:
		if not id is String or not record_decode(id):
			_decoded_ids = previous
			_last_decoded_id = previous_last
			return false
	return true


## Validates the versioned content document before its messages can drive gameplay.
static func validate_message_pack_document(document: Variant) -> bool:
	if typeof(document) != TYPE_DICTIONARY:
		return false
	if not document.has("version"):
		return false
	var version = document["version"]
	# JSON has one numeric type; Godot parses integral JSON numbers as floats.
	# Accept only the exact supported integral value, not fractional versions.
	if typeof(version) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(version)) or float(version) != 1.0:
		return false
	if not document.has("messages") or typeof(document["messages"]) != TYPE_ARRAY:
		return false
	return validate_message_pack(document["messages"])


## Returns true when a clue explicitly includes both hidden tuning coordinates.
static func _hint_reveals_target_coordinates(hint: String, target_freq: float, target_amp: float) -> bool:
	var numeric_tokens := RegEx.new()
	# Match complete decimal tokens without lookbehind/lookahead features that
	# differ between Godot's bundled PCRE build and desktop PCRE implementations.
	if numeric_tokens.compile("[0-9]+(?:\\.[0-9]+)?") != OK:
		return false
	var frequency_seen := false
	var amplitude_seen := false
	for match in numeric_tokens.search_all(hint):
		var value := float(match.get_string())
		frequency_seen = frequency_seen or is_equal_approx(value, target_freq)
		amplitude_seen = amplitude_seen or is_equal_approx(value, target_amp)
	return frequency_seen and amplitude_seen


## Validates a content pack before it can drive the receiver.
static func validate_message_pack(messages: Variant) -> bool:
	if typeof(messages) != TYPE_ARRAY or messages.is_empty():
		return false
	var ids := {}
	var seen_bands := {}
	var previous_band := ""
	for item in messages:
		if typeof(item) != TYPE_DICTIONARY:
			return false
		var message: Dictionary = item
		for field in ["id", "band", "title", "body"]:
			if typeof(message.get(field)) != TYPE_STRING:
				return false
		if message.has("hint") and typeof(message["hint"]) != TYPE_STRING:
			return false
		if message.has("scan_width"):
			var scan_width = message["scan_width"]
			if typeof(scan_width) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(scan_width)):
				return false
			if float(scan_width) < 1.0 or float(scan_width) > 100.0:
				return false
		for field in ["id", "band"]:
			if message[field] != message[field].strip_edges():
				return false
		var message_id := str(message.get("id", "")).strip_edges()
		var band := str(message.get("band", "")).strip_edges()
		var title := str(message.get("title", "")).strip_edges()
		var body := str(message.get("body", "")).strip_edges()
		if message_id.is_empty() or ids.has(message_id) or band.is_empty() or title.is_empty() or body.is_empty():
			return false
		ids[message_id] = true
		# Progression unlocks complete bands in order; reject a band that reappears later.
		if band != previous_band:
			if seen_bands.has(band):
				return false
			seen_bands[band] = true
			previous_band = band
		for field in ["target_freq", "target_amp", "tolerance"]:
			var value = message.get(field)
			if typeof(value) not in [TYPE_INT, TYPE_FLOAT]:
				return false
			if not is_finite(float(value)):
				return false
		if float(message["target_freq"]) < 0.0 or float(message["target_freq"]) > 100.0:
			return false
		if float(message["target_amp"]) < 0.0 or float(message["target_amp"]) > 100.0:
			return false
		if float(message["tolerance"]) <= 0.0 or float(message["tolerance"]) > 20.0:
			return false
		if _hint_reveals_target_coordinates(str(message.get("hint", "")), float(message["target_freq"]), float(message["target_amp"])):
			return false
		if message.has("stability_seconds"):
			var stability = message["stability_seconds"]
			if typeof(stability) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(float(stability)):
				return false
			if float(stability) < 0.5 or float(stability) > 10.0:
				return false
	return true
