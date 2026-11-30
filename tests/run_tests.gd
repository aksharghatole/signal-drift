Warning: truncated output (original token count: 6155)
Total output lines: 750

extends RefCounted
const RadioModel := preload("res://scripts/core/Radio.gd")
## run_tests.gd
##
## Test runner for Signal Drift.
## Invoked by Main.gd when the "--test" flag is present.
##
## Returns the number of failed tests (0 = all passed).

var _failures: int = 0


func run_all() -> int:
	print("== Signal Drift test suite ==")

	# M1 / M2 / M3 tests
	_test_main_scene_exists()
	_test_project_file_parses()
	_test_all_registered_screens_exist()
	_test_signals_script_declares_expected_signals()
	_test_scene_router_navigates_and_returns()
	_test_main_menu_has_five_buttons()
	_test_main_menu_wires_new_game_to_radio_console()
	_test_sub_screens_have_back_button()
	_test_all_sub_screen_back_buttons_resolve()
	_test_radio_lock_result_no_target()
	_test_radio_lock_result_hit()
	_test_radio_lock_result_miss()
	_test_radio_lock_result_on_tolerance_boundary()

	# M5 tests
	_test_messages_json_exists_and_parses()
	_test_messages_have_required_fields()
	_test_message_db_autoload_registered()

	# M6 progression
	_test_progression_unlocks_and_completion()
	_test_codex_shows_only_decoded_messages()
	_test_save_round_trip_and_erase()
	_test_invalid_save_preserves_progress()
	_test_signal_quality()
	_test_faint_signal_target()
	_test_rotary_controls()
	_test_audio_streams()
	_test_audio_preferences()
	_test_settings_volume_persists_immediately()
	_test_reduced_motion_preference_persists()
	_test_colorblind_palette_preference_persists()
	_test_ambient_mute_and_resume()

	print("")
	if _failures == 0:
		print("ALL TESTS PASSED")
	else:
		print("FAILED: %d test(s)" % _failures)

	return _failures


# ---------------------------------------------------------------------------
# M1 / M2 / M3 tests
# ---------------------------------------------------------------------------

func _test_main_scene_exists() -> void:
	var path := "res://scenes/Main.tscn"
	if ResourceLoader.exists(path):
		_pass("main scene exists: %s" % path)
	else:
		_fail("main scene missing: %s" % path)


func _test_project_file_parses() -> void:
	var app_name: String = ProjectSettings.get_setting("application/config/name", "")
	if app_name == "Signal Drift":
		_pass("project name is 'Signal Drift'")
	else:
		_fail("project name unexpected: '%s'" % app_name)


func _test_all_registered_screens_exist() -> void:
	var router_script: GDScript = load("res://scripts/autoload/SceneRouter.gd")
	if router_script == null:
		_fail("cannot load SceneRouter.gd")
		return

	var constants: Dictionary = router_script.get_script_constant_map()
	if not constants.has("SCREENS"):
		_fail("SceneRouter.SCREENS constant missing")
		return

	var screens: Dictionary = constants["SCREENS"]
	if screens.is_empty():
		_fail("SCREENS dictionary empty")
		return

	var missing: Array[String] = []
	for screen_name in screens.keys():
		var path: String = screens[screen_name]
		if not ResourceLoader.exists(path):
			missing.append("%s -> %s" % [screen_name, path])

	if missing.is_empty():
		_pass("all %d registered screens exist" % screens.size())
	else:
		_fail("missing screens: %s" % ", ".join(missing))


func _test_signals_script_declares_expected_signals() -> void:
	var signals_script: GDScript = load("res://scripts/autoload/Signals.gd")
	if signals_script == null:
		_fail("cannot load Signals.gd")
		return

	var signals_instance: Object = signals_script.new()
	if signals_instance == null:
		_fail("cannot instantiate Signals.gd")
		return

	var expected := ["screen_requested", "screen_changed", "game_started", "message_decoded"]
	var present: Array = []
	for s in signals_instance.get_signal_list():
		present.append(s["name"])

	var missing: Array[String] = []
	for sig in expected:
		if not present.has(sig):
			missing.append(sig)

	if missing.is_empty():
		_pass("Signals script declares all expected signals")
	else:
		_fail("Signals missing: %s" % ", ".join(missing))

	signals_instance.free()


func _test_scene_router_navigates_and_returns() -> void:
	var router_script: GDScript = load("res://scripts/autoload/SceneRouter.gd")
	if router_script == null:
		_fail("cannot load SceneRouter.gd")
		return

	var router: Node = router_script.new()
	if router == null:
		_fail("cannot instantiate SceneRouter")
		return

	var container := Node.new()
	Engine.get_main_loop().root.add_child(container)
	router.attach_container(container)

	router.go_to("main_menu")
	if router.current_screen() != "main_menu":
		_fail("router did not navigate to main_menu")
		container.queue_free()
		router.free()
		return

	router.go_to("radio_console")
	if router.current_screen() != "radio_console":
		_fail("router did not navigate to radio_console")
		container.queue_free()
		router.free()
		return

	router.go_back()
	if router.current_screen() != "main_menu":
		_fail("router go_back() did not return to main_menu")
		container.queue_free()
		router.free()
		return

	_pass("router navigates and returns correctly")
	container.queue_free()
	router.free()


func _test_main_menu_has_five_buttons() -> void:
	var path := "res://scenes/MainMenu.tscn"
	if not ResourceLoader.exists(path):
		_fail("MainMenu.tscn missing")
		return

	var scene: PackedScene = load(path)
	if scene == null:
		_fail("MainMenu.tscn failed to load")
		return

	var instance: Node = scene.instantiate()
	if instance == null:
		_fail("MainMenu.tscn failed to instantiate")
		return

	var buttons_root: Node = instance.get_node_or_null("Center/Buttons")
	if buttons_root == null:
		_fail("MainMenu: Buttons container not found at Center/Buttons")
		instance.free()
		return

	var count: int = 0
	for child in buttons_root.get_children():
		if child is Button:
			count += 1

	if count == 5:
		_pass("MainMenu has exactly 5 buttons")
	else:
		_fail("MainMenu has %d buttons (expected 5)" % count)

	instance.free()


func _test_main_menu_wires_new_game_to_radio_console() -> void:
	var path := "res://scenes/MainMenu.tscn"
	if not ResourceLoader.exists(path):
		_fail("MainMenu.tscn missing")
		return

	var scene: PackedScene = load(path)
	if scene == null:
		_fail("MainMenu.tscn failed to load")
		return

	var instance: Node = scene.instantiate()
	if instance == null:
		_fail("MainMenu.tscn failed to instantiate")
		return

	var required_paths := [
		"Center/Buttons/NewGameButton",
		"Center/Buttons/ContinueButton",
		"Center/Buttons/CodexButton",
		"Center/Buttons/SettingsButton",
		"Center/Buttons/QuitButton",
		"Center/VersionLabel",
	]

	var missing: Array[String] = []
	for p in required_paths:
		if instance.get_node_or_null(p) == null:
			missing.append(p)

	if missing.is_empty():
		_pass("MainMenu.gd @onready paths all resolve")
	else:
		_fail("MainMenu missing nodes: %s" % ", ".join(missing))

	instance.free()


func _test_sub_screens_have_back_button() -> void:
	var screens := {
		"RadioConsole": "res://scenes/RadioConsole.tscn",
		"MessageView":  "res://scenes/MessageView.tscn",
		"Codex":        "res://scenes/Codex.tscn",
		"Settings":     "res://scenes/Settings.tscn",
	}

	var missing: Array[String] = []
	for screen_name in screens.keys():
		var path: String = screens[screen_name]
		if not ResourceLoader.exists(path):
			missing.append("%s (file missing)" % screen_name)
			continue
		var scene: PackedScene = load(path)
		if scene == null:
			missing.append("%s (load failed)" % screen_name)
			continue
		var instance: Node = scene.instantiate()
		if instance == null:
			missing.append("%s (instantiate failed)" % screen_name)
			continue
		var back: Node = instance.get_node_or_null("VBox/BackButton")
		if back == null:
			missing.append("%s (no VBox/BackButton)" % screen_name)
		instance.free()

	if missing.is_empty():
		_pass("all 4 sub-screens have VBox/BackButton")
	else:
		_fail("missing back buttons: %s" % ", ".join(missing))


func _test_all_sub_screen_back_buttons_resolve() -> void:
	var screen_scripts := {
		"RadioConsole": "res://scenes/RadioConsole.tscn",
		"MessageView":  "res://scenes/MessageView.tscn",
		"Codex":        "res://scenes/Codex.tscn",
		"Settings":     "res://scenes/Settings.tscn"…2155 tokens truncated…son" % Time.get_ticks_usec()
	var rejected: bool = true
	for payload in ["not json", '{"version":999,"decoded_ids":[]}', '{"version":1,"decoded_ids":["msg_001","msg_003"]}', '{"version":1,"decoded_ids":["msg_001","msg_001"]}']:
		var file := FileAccess.open(manager.save_path, FileAccess.WRITE)
		if file == null:
			rejected = false
			break
		file.store_string(payload)
		file.close()
		if manager.load_progress() or MessageDB.get_decoded_ids() != ["msg_001"]:
			rejected = false
	manager.erase()
	manager.free()
	MessageDB.reset()
	if rejected:
		_pass("invalid saves rejected without modifying the current session")
	else:
		_fail("invalid save accepted or live progress was modified")


func _test_signal_quality() -> void:
	var radio := RadioModel.new()
	var no_target := is_zero_approx(radio.signal_quality())
	radio.set_target(40.0, 60.0, 5.0)
	radio.freq = 0.0
	radio.amp = 0.0
	var far := radio.signal_quality()
	radio.freq = 38.0
	radio.amp = 50.0
	var freq_close := radio.signal_quality()
	radio.freq = 40.0
	var freq_aligned := radio.signal_quality()
	radio.amp = 55.0
	var edge := radio.signal_quality()
	radio.amp = 60.0
	var exact := radio.signal_quality()
	if no_target and far < freq_close and freq_close < freq_aligned and freq_aligned < edge and edge < exact and is_equal_approx(exact, 1.0):
		_pass("signal feedback responds to both axes, including the less-misaligned dial")
	else:
		_fail("signal quality does not respond to both tuning axes")


func _test_rotary_controls() -> void:
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null or not scene.can_instantiate():
		_fail("radio scene cannot instantiate")
		return
	var console: Node = scene.instantiate()
	var freq: Range = console.get_node("VBox/Dials/Frequency/FreqDial")
	var amp: Range = console.get_node("VBox/Dials/Amplitude/AmpDial")
	freq.value = -10.0
	amp.value = 110.0
	var valid := freq.value == 0.0 and amp.value == 100.0 and freq.get_script() != null and amp.get_script() != null
	console.free()
	if valid:
		_pass("rotary controls are wired and clamp to tuning range")
	else:
		_fail("rotary controls missing or outside range")


func _test_audio_streams() -> void:
	var valid := true
	for key in ["ui_click", "decode_success", "decode_fail", "ambient_hum"]:
		var stream: AudioStreamWAV = AudioManager.make_sound(key)
		if stream == null or stream.data.is_empty() or stream.mix_rate != 22050:
			valid = false
			continue
		if key == "ambient_hum":
			valid = valid and stream.loop_mode == AudioStreamWAV.LOOP_FORWARD and stream.loop_end == stream.data.size() / 2
		else:
			valid = valid and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED
	if valid and AudioManager.make_sound("unknown") == null:
		_pass("original audio samples have valid PCM and loop settings")
	else:
		_fail("generated audio stream invalid")


func _test_audio_preferences() -> void:
	var script: GDScript = load("res://scripts/autoload/AudioManager.gd")
	var writer: Node = script.new()
	writer.settings_path = "user://audio_test_%d.cfg" % Time.get_ticks_usec()
	writer.set_master_volume(1.5)
	var upper: bool = is_equal_approx(writer.master_volume, 1.0)
	writer.set_master_volume(-0.5)
	var lower: bool = is_zero_approx(writer.master_volume)
	writer.set_master_volume(0.42)
	var saved: bool = writer.save_preferences()
	var reader: Node = script.new()
	reader.settings_path = writer.settings_path
	reader.load_preferences()
	var restored: bool = is_equal_approx(reader.master_volume, 0.42)
	DirAccess.remove_absolute(writer.settings_path)
	writer.free()
	reader.free()
	if upper and lower and saved and restored:
		_pass("master volume clamps and persists independently of progression")
	else:
		_fail("master volume persistence failed")


func _test_settings_volume_persists_immediately() -> void:
	var scene: PackedScene = load("res://scenes/Settings.tscn")
	var settings: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(settings)
	var previous_path: String = AudioManager.settings_path
	var test_path := "user://settings_volume_test_%d.cfg" % Time.get_ticks_usec()
	AudioManager.settings_path = test_path
	settings._on_volume_changed(35.0)
	var reader_script: GDScript = load("res://scripts/autoload/AudioManager.gd")
	var reader: Node = reader_script.new()
	reader.settings_path = test_path
	reader.load_preferences()
	var persisted := is_equal_approx(reader.master_volume, 0.35)
	reader.free()
	DirAccess.remove_absolute(test_path)
	AudioManager.settings_path = previous_path
	settings.free()
	if persisted:
		_pass("settings persist master volume as soon as it changes")
	else:
		_fail("settings volume change was not persisted immediately")


func _test_reduced_motion_preference_persists() -> void:
	var script: GDScript = load("res://scripts/autoload/AudioManager.gd")
	var writer: Node = script.new()
	var test_path := "user://reduced_motion_test_%d.cfg" % Time.get_ticks_usec()
	writer.settings_path = test_path
	writer.reduced_motion = true
	writer.save_preferences()
	var reader: Node = script.new()
	reader.settings_path = test_path
	reader.load_preferences()
	var persisted: bool = reader.reduced_motion
	reader.free()
	writer.free()
	DirAccess.remove_absolute(test_path)
	if persisted:
		_pass("reduced motion preference persists")
	else:
		_fail("reduced motion preference did not persist")


func _test_colorblind_palette_preference_persists() -> void:
	var script: GDScript = load("res://scripts/autoload/AudioManager.gd")
	var waveform_script: GDScript = load("res://scripts/core/WaveformDisplay.gd")
	var waveform: Control = waveform_script.new()
	var previous: bool = AudioManager.colorblind_palette
	AudioManager.colorblind_palette = false
	var standard: Color = waveform.signal_color(0.0)
	AudioManager.colorblind_palette = true
	var alternate: Color = waveform.signal_color(0.0)
	var writer: Node = script.new()
	var test_path := "user://colorblind_palette_test_%d.cfg" % Time.get_ticks_usec()
	writer.settings_path = test_path
	writer.colorblind_palette = true
	writer.save_preferences()
	var reader: Node = script.new()
	reader.settings_path = test_path
	reader.load_preferences()
	var persisted: bool = reader.colorblind_palette
	AudioManager.colorblind_palette = previous
	waveform.free()
	reader.free()
	writer.free()
	DirAccess.remove_absolute(test_path)
	if persisted and standard != alternate:
		_pass("blue/amber palette changes waveform colors and persists")
	else:
		_fail("colorblind palette did not change or persist")


func _test_ambient_mute_and_resume() -> void:
	var script: GDScript = load("res://scripts/autoload/AudioManager.gd")
	var manager: Node = script.new()
	manager._current_screen = "radio_console"
	manager._ambient = AudioStreamPlayer.new()
	manager._ambient.stream = AudioManager.make_sound("ambient_hum")
	manager.add_child(manager._ambient)
	Engine.get_main_loop().root.add_child(manager)
	manager.set_master_volume(0.0)
	manager._on_screen_changed("radio_console")
	var stays_muted: bool = not manager._ambient.playing
	manager.set_master_volume(0.5)
	var resumes: bool = manager._ambient.playing
	manager.set_master_volume(0.0)
	var stops_again: bool = not manager._ambient.playing
	manager.free()
	if stays_muted and resumes and stops_again:
		_pass("ambient audio stays muted at zero and resumes only after volume is restored")
	else:
		_fail("ambient audio mute or resume behavior is incorrect")


# --- helpers ---

func _pass(msg: String) -> void:
	print("  [PASS] %s" % msg)


func _fail(msg: String) -> void:
	_failures += 1
	print("  [FAIL] %s" % msg)


func _test_faint_signal_target() -> void:
	var radio := RadioModel.new()
	radio.freq = 0.0
	radio.amp = 100.0
	var exact := radio.matches_faint_signal()
	radio.freq = 1.0
	radio.amp = 99.0
	var boundary := radio.matches_faint_signal()
	radio.freq = 1.01
	var outside := not radio.matches_faint_signal()
	if exact and boundary and outside:
		_pass("faint signal has a tight independent tuning window")
	else:
		_fail("faint signal tuning window is invalid")
