extends SceneTree

const MessagePack := preload("res://scripts/autoload/MessageDB.gd")

func _initialize() -> void:
	var base := [{
		"id": "test_001",
		"band": "band_a",
		"title": "Test signal",
		"body": "A fictional test transmission.",
		"hint": "Sweep the lower band, then tune the two controls independently.",
		"target_freq": 34,
		"target_amp": 61,
		"tolerance": 6
	}]
	var explicit_coordinates: Array = base.duplicate(true)
	explicit_coordinates[0]["hint"] = "Set frequency to 34 and amplitude to 61."
	var compact_coordinates: Array = base.duplicate(true)
	compact_coordinates[0]["hint"] = "Receiver F34/A61 is the only stable return."
	var partial_coordinate: Array = base.duplicate(true)
	partial_coordinate[0]["hint"] = "The frequency return is near 34; keep searching amplitude."
	var unrelated_numbers: Array = base.duplicate(true)
	unrelated_numbers[0]["hint"] = "The old note marked channel 92.4; search slowly."
	var separated_coordinates: Array = base.duplicate(true)
	separated_coordinates[0]["hint"] = "Log entry 34 was copied from archive 61; no receiver settings are recorded."
	var decimal_coordinates := [{
		"id": "test_decimal",
		"band": "band_a",
		"title": "Decimal signal",
		"body": "A fictional decimal test transmission.",
		"hint": "Receiver F34.5/A61.25 is stable.",
		"target_freq": 34.5,
		"target_amp": 61.25,
		"tolerance": 6
	}]
	var current_pack := MessagePack.validate_message_pack([{
		"id": "test_002",
		"band": "band_a",
		"title": "Current clue",
		"body": "An authored clue.",
		"hint": "Search the lower band and listen for a steady return.",
		"target_freq": 34,
		"target_amp": 61,
		"tolerance": 6
	}])
	var passed := MessagePack.validate_message_pack(base) and not MessagePack.validate_message_pack(explicit_coordinates) and not MessagePack.validate_message_pack(compact_coordinates) and not MessagePack.validate_message_pack(decimal_coordinates) and not MessagePack.validate_message_pack(separated_coordinates) and MessagePack.validate_message_pack(partial_coordinate) and MessagePack.validate_message_pack(unrelated_numbers) and current_pack
	if not passed:
		push_error("Message pack clue validation leaked a complete tuning solution or rejected a safe clue.")
		quit(1)
		return
	print("HINT COORDINATE PRIVACY TEST PASSED")
	quit(0)
