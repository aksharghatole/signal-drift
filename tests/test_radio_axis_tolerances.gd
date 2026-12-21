extends SceneTree
const Radio := preload("res://scripts/core/Radio.gd")
const MessageDB := preload("res://scripts/autoload/MessageDB.gd")


func _initialize() -> void:
	var radio = Radio.new()
	radio.set_target(50.0, 50.0, 6.0, 2.0, 8.0)
	radio.freq = 52.0
	radio.amp = 58.0
	assert(radio.frequency_in_lock_range(), "frequency should use its narrower axis window")
	assert(radio.amplitude_in_lock_range(), "amplitude should use its wider axis window")
	assert(radio.try_lock() == Radio.LockResult.HIT, "both independent boundaries should be inclusive")
	radio.freq = 52.01
	assert(not radio.frequency_in_lock_range(), "frequency just outside its window must be rejected")
	assert(radio.amplitude_in_lock_range(), "frequency miss must not alter amplitude feedback")
	assert(radio.try_lock() == Radio.LockResult.MISS, "one axis outside must prevent a lock")
	radio.set_target(50.0, 50.0, 6.0)
	radio.freq = 56.0
	radio.amp = 56.0
	assert(radio.try_lock() == Radio.LockResult.HIT, "legacy shared tolerance remains inclusive")
	var message = {"id":"axis", "band":"band_a", "title":"Axis", "body":"Test", "target_freq":50, "target_amp":50, "tolerance":6, "frequency_tolerance":2, "amplitude_tolerance":8}
	assert(MessageDB.validate_message_pack([message]), "valid per-axis configuration should load")
	message["frequency_tolerance"] = 0
	assert(not MessageDB.validate_message_pack([message]), "zero axis tolerance must be rejected")
	message["frequency_tolerance"] = 21
	assert(not MessageDB.validate_message_pack([message]), "axis tolerance above the supported range must be rejected")
	quit(0)
