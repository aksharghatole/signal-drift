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
	_test_coarse_frequency_scan()
	_test_coarse_scan_rejects_nonfinite_width()
	_test_coarse_scan_console_feedback()
	_test_optional_clue_reveal_without_lock_attempt()
	_test_clues_remain_available_with_accessibility_modes()
	_test_timed_stability_lock()
	_test_stability_duration_validation_boundaries()
	_test_radio_rejects_invalid_stability_durations()
	_test_stability_rejects_stalled_frame()
	_test_stability_progress_is_scoped_to_target()
	_test_timed_stability_console_lifecycle()
	_test_timed_lock_pause_near_completion_cannot_decode()
	_test_timed_lock_window_focus_recovery()
	_test_timed_lock_overlapping_pause_and_focus()
	_test_radio_lock_axis_grid()
	_test_all_campaign_targets_are_solvable()

	# M5 tests
	_test_messages_json_exists_and_parses()
	_test_messages_have_required_fields()
	_test_optional_miss_hints()
	_test_all_transmissions_have_actionable_clues()
	_test_message_pack_validation()
	_test_message_pack_document_version()
	_test_catalog_isolation()
	_test_message_db_autoload_registered()

	# M6 progression
	_test_progression_unlocks_and_completion()
	_test_codex_shows_only_decoded_messages()
	_test_save_round_trip_and_erase()
	_test_completed_campaign_save_round_trip()
	_test_invalid_save_preserves_progress()
	_test_restore_decoded_ids_is_transactional()
	_test_signal_quality()
	_test_signal_quality_boundary_continuity()
	_test_axis_alignment_feedback()
	_test_faint_signal_target()
	_test_faint_signal_console_discovery()
	_test_rotary_controls()
	_test_audio_streams()
	_test_audio_preferences()
	_test_settings_volume_persists_immediately()
	_test_reduced_motion_preference_persists()
	_test_colorblind_palette_preference_persists()
	_test_waveform_colorblind_palette()
	_test_ambient_mute_and_resume()
	_test_reading_preference()
	_test_accessible_message_reveal()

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
		"Settings":     "res://scenes/Settings.tscn",
	}

	var missing: Array[String] = []
	for screen_name in screen_scripts.keys():
		var path: String = screen_scripts[screen_name]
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
		if instance.get_node_or_null("VBox/BackButton") == null:
			missing.append("%s ($VBox/BackButton)" % screen_name)
		instance.free()

	if missing.is_empty():
		_pass("all 4 sub-screen scripts' @onready paths resolve")
	else:
		_fail("broken @onready paths: %s" % ", ".join(missing))


func _test_radio_lock_result_no_target() -> void:
	var radio: RefCounted = _new_radio()
	if radio == null:
		_fail("cannot instantiate Radio")
		return

	var result: int = radio.try_lock()
	if result == radio.LockResult.NO_TARGET:
		_pass("Radio: try_lock with no target returns NO_TARGET")
	else:
		_fail("Radio: expected NO_TARGET, got %d" % result)


func _test_radio_lock_result_hit() -> void:
	var radio: RefCounted = _new_radio()
	if radio == null:
		_fail("cannot instantiate Radio")
		return

	radio.set_target(40.0, 60.0, 5.0)
	radio.freq = 40.0
	radio.amp = 60.0

	var result: int = radio.try_lock()
	if result == radio.LockResult.HIT:
		_pass("Radio: exact-match lock returns HIT")
	else:
		_fail("Radio: expected HIT, got %d" % result)


func _test_radio_lock_result_miss() -> void:
	var radio: RefCounted = _new_radio()
	if radio == null:
		_fail("cannot instantiate Radio")
		return

	radio.set_target(40.0, 60.0, 5.0)
	radio.freq = 10.0
	radio.amp = 60.0

	var result: int = radio.try_lock()
	if result == radio.LockResult.MISS:
		_pass("Radio: out-of-tolerance lock returns MISS")
	else:
		_fail("Radio: expected MISS, got %d" % result)


func _test_radio_lock_result_on_tolerance_boundary() -> void:
	var radio: RefCounted = _new_radio()
	if radio == null:
		_fail("cannot instantiate Radio")
		return

	radio.set_target(40.0, 60.0, 5.0)
	radio.freq = 45.0
	radio.amp = 55.0

	var result: int = radio.try_lock()
	if result == radio.LockResult.HIT:
		_pass("Radio: boundary lock returns HIT (inclusive tolerance)")
	else:
		_fail("Radio: expected HIT at boundary, got %d" % result)


func _test_coarse_frequency_scan() -> void:
	var radio := RadioModel.new()
	if radio.scan_frequency_band():
		_fail("scan without a target reported a return")
		return
	radio.set_target(34.0, 61.0, 6.0)
	radio.freq = 24.0
	var inclusive_edge := radio.scan_frequency_band(20.0)
	radio.freq = 23.99
	var outside := not radio.scan_frequency_band(20.0)
	radio.freq = 34.0
	radio.amp = 0.0
	var frequency_only := radio.scan_frequency_band(20.0)
	var invalid_width := not radio.scan_frequency_band(0.0) and not radio.scan_frequency_band(101.0)
	if inclusive_edge and outside and frequency_only and invalid_width:
		_pass("coarse scan detects only its frequency window without revealing amplitude")
	else:
		_fail("coarse scan range, boundary, or axis isolation is incorrect")



## Invalid scan windows must fail closed rather than report misleading returns.
func _test_coarse_scan_rejects_nonfinite_width() -> void:
	var radio := RadioModel.new()
	radio.set_target(34.0, 61.0, 6.0)
	radio.freq = 34.0
	var maximum_width := radio.scan_frequency_band(100.0)
	var invalid_widths := [0.0, 100.01, NAN, INF, -INF]
	var all_rejected := true
	for width in invalid_widths:
		if radio.scan_frequency_band(width):
			all_rejected = false
	if maximum_width and all_rejected:
		_pass("coarse scan accepts its maximum valid window and rejects zero, oversized, or nonfinite widths")
	else:
		_fail("coarse scan accepted an invalid width or rejected its maximum valid window")


func _test_coarse_scan_console_feedback() -> void:
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null:
		_fail("radio console scene cannot load for scan feedback test")
		return
	var console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(console)
	var frequency: Range = console.get_node("VBox/Dials/Frequency/FreqDial")
	var label: Label = console.get_node("VBox/ScanLabel")
	frequency.value = 24.0
	console._on_scan_pressed()
	var inclusive_edge := label.text.contains("RETURN DETECTED")
	frequency.value = 23.0
	console._on_scan_pressed()
	var outside_band := label.text.contains("NO RETURN")
	console._radio.clear_target()
	console._on_scan_pressed()
	var no_target := label.text == "NO ACTIVE SIGNAL TO SCAN"
	console.free()
	if inclusive_edge and outside_band and no_target:
		_pass("radio console presents coarse-scan hit, miss, and no-target feedback")
	else:
		_fail("radio console coarse-scan feedback did not match the receiver state")


## Clues are available on demand without requiring a failed lock or changing progress.
func _test_optional_clue_reveal_without_lock_attempt() -> void:
	MessageDB.reset()
	var decoded_before := MessageDB.get_decoded_ids()
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null:
		_fail("radio console scene cannot load for optional clue test")
		return
	var console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(console)
	var button: Button = console.get_node("VBox/ClueButton")
	var label: Label = console.get_node("VBox/ClueLabel")
	var lock_button: Button = console.get_node("VBox/LockButton")
	var wired := button.pressed.is_connected(Callable(console, "_on_clue_pressed"))
	var hidden_until_requested := not label.visible
	console._on_clue_pressed()
	var clue_revealed: bool = label.visible and label.text == str(MessageDB.get_current().get("hint", ""))
	var progress_unchanged := MessageDB.get_decoded_ids() == decoded_before
	var lock_still_available := not lock_button.disabled
	console._on_clue_pressed()
	var clue_can_be_hidden := not label.visible
	console.free()
	if not (wired and hidden_until_requested and clue_revealed and progress_unchanged and lock_still_available and clue_can_be_hidden):
		_fail("optional clue reveal changed progress, required a lock attempt, or failed to wire/toggle")
		MessageDB.reset()
		return

	for message in MessageDB.get_all():
		MessageDB.record_decode(str(message.get("id", "")))
	var completed_console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(completed_console)
	var completed_button: Button = completed_console.get_node("VBox/ClueButton")
	var completed_label: Label = completed_console.get_node("VBox/ClueLabel")
	var no_active_clue := completed_button.disabled and completed_button.text == "NO ACTIVE TRANSMISSION" and not completed_label.visible and completed_label.text.is_empty()
	completed_console.free()
	MessageDB.reset()
	if no_active_clue:
		_pass("radio console reveals and hides authored clues without progress changes and disables clue access after campaign completion")
	else:
		_fail("radio console left clue access active after all transmissions were decoded")

## Every authored clue remains available without audio or waveform motion.
## Revealing clues must not change campaign progress or require a lock attempt.
func _test_clues_remain_available_with_accessibility_modes() -> void:
	var previous_volume: float = AudioManager.master_volume
	var previous_motion: bool = AudioManager.reduced_motion
	MessageDB.reset()
	AudioManager.set_master_volume(0.0)
	AudioManager.reduced_motion = true
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null:
		_fail("radio console scene cannot load for accessible clue coverage")
		AudioManager.set_master_volume(previous_volume)
		AudioManager.reduced_motion = previous_motion
		return
	var console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(console)
	var clue_label: Label = console.get_node("VBox/ClueLabel")
	var all_clues_available := true
	var checked := 0
	while checked < MessageDB.get_count():
		var message: Dictionary = MessageDB.get_current()
		if message.is_empty():
			all_clues_available = false
			break
		var expected_clue := str(message.get("hint", "")).strip_edges()
		var progress_before := MessageDB.get_decoded_ids()
		console._on_clue_pressed()
		var revealed := clue_label.visible and clue_label.text == expected_clue and not expected_clue.is_empty()
		var progress_unchanged := MessageDB.get_decoded_ids() == progress_before
		console._on_clue_pressed()
		var hidden_again := not clue_label.visible
		if not (revealed and progress_unchanged and hidden_again):
			all_clues_available = false
			break
		if not MessageDB.record_decode(str(message.get("id", ""))):
			all_clues_available = false
			break
		checked += 1
	var all_messages_checked := checked == MessageDB.get_count()
	console.free()
	MessageDB.reset()
	AudioManager.set_master_volume(previous_volume)
	AudioManager.reduced_motion = previous_motion
	if all_clues_available and all_messages_checked:
		_pass("all campaign clues remain revealable and progress-neutral with audio muted and reduced motion enabled")
	else:
		_fail("an authored clue was unavailable or changed progress under accessible settings")


func _test_timed_stability_lock() -> void:
	var radio := RadioModel.new()
	if radio.advance_stability(1.0):
		_fail("stability lock completed without a target")
		return
	radio.set_target(40.0, 60.0, 5.0, 1.5)
	radio.freq = 40.0
	radio.amp = 60.0
	var started := not radio.advance_stability(0.25) and is_equal_approx(radio.get_stability_progress(), 1.0 / 6.0)
	radio.freq = 46.0
	var drift_reset := not radio.advance_stability(0.25) and is_zero_approx(radio.get_stability_progress())
	radio.freq = 40.0
	var resumed := not radio.advance_stability(0.25) and is_equal_approx(radio.get_stability_progress(), 1.0 / 6.0)
	var pause_reset := not radio.advance_stability(5.0, true) and is_zero_approx(radio.get_stability_progress())
	var completed := false
	for frame in range(6):
		completed = radio.advance_stability(0.25)
	var full_hold := completed and is_equal_approx(radio.get_stability_progress(), 1.0)
	var invalid_delta := not radio.advance_stability(NAN) and is_zero_approx(radio.get_stability_progress())
	var zero_started := not radio.advance_stability(0.1) and radio.get_stability_progress() > 0.0
	var zero_reset := not radio.advance_stability(0.0) and is_zero_approx(radio.get_stability_progress())
	var negative_started := not radio.advance_stability(0.1) and radio.get_stability_progress() > 0.0
	var negative_reset := not radio.advance_stability(-0.01) and is_zero_approx(radio.get_stability_progress())
	var positive_infinity_started := not radio.advance_stability(0.1) and radio.get_stability_progress() > 0.0
	var positive_infinity_reset := not radio.advance_stability(INF) and is_zero_approx(radio.get_stability_progress())
	var negative_infinity_started := not radio.advance_stability(0.1) and radio.get_stability_progress() > 0.0
	var negative_infinity_reset := not radio.advance_stability(-INF) and is_zero_approx(radio.get_stability_progress())
	var valid_pack := [{"id":"stable", "band":"band_a", "title":"Stable", "body":"Test", "target_freq":40, "target_amp":60, "tolerance":5, "stability_seconds":1.5}]
	var invalid_pack: Array = valid_pack.duplicate(true)
	invalid_pack[0]["stability_seconds"] = 10.1
	if started and drift_reset and resumed and pause_reset and full_hold and invalid_delta and zero_started and zero_reset and negative_started and negative_reset and positive_infinity_started and positive_infinity_reset and negative_infinity_started and negative_infinity_reset and MessageDB.validate_message_pack(valid_pack) and not MessageDB.validate_message_pack(invalid_pack):
		_pass("timed lock accumulates valid frames and resets on drift, pause, or invalid delta")
	else:
		_fail("timed stability lock progression, reset, or configuration validation failed")


func _test_stability_rejects_stalled_frame() -> void:
	var radio := RadioModel.new()
	radio.set_target(40.0, 60.0, 5.0, 1.5)
	radio.freq = 40.0
	radio.amp = 60.0
	var normal_frame := not radio.advance_stability(0.25) and is_equal_approx(radio.get_stability_progress(), 1.0 / 6.0)
	var stalled_frame := not radio.advance_stability(0.251) and is_zero_approx(radio.get_stability_progress())
	var resumed := not radio.advance_stability(0.25) and is_equal_approx(radio.get_stability_progress(), 1.0 / 6.0)
	if normal_frame and stalled_frame and resumed:
		_pass("stalled frames reset stability instead of completing a timed lock")
	else:
		_fail("stability lock counted a long frame gap as sustained alignment")


func _test_stability_progress_is_scoped_to_target() -> void:
	var radio := RadioModel.new()
	radio.set_target(40.0, 60.0, 5.0, 1.5)
	radio.freq = 40.0
	radio.amp = 60.0
	var first_progress := not radio.advance_stability(0.25) and is_equal_approx(radio.get_stability_progress(), 1.0 / 6.0)
	radio.set_target(72.0, 38.0, 5.0, 1.5)
	var replacement_reset := is_zero_approx(radio.get_stability_progress())
	radio.freq = 72.0
	radio.amp = 38.0
	var replacement_starts_fresh := not radio.advance_stability(0.25) and is_equal_approx(radio.get_stability_progress(), 1.0 / 6.0)
	radio.clear_target()
	var clear_reset := is_zero_approx(radio.get_stability_progress()) and not radio.advance_stability(1.5)
	radio.set_target(18.0, 87.0, 5.0, 1.5)
	var next_target_starts_empty := is_zero_approx(radio.get_stability_progress())
	if first_progress and replacement_reset and replacement_starts_fresh and clear_reset and next_target_starts_empty:
		_pass("timed-lock progress is isolated to its active transmission")
	else:
		_fail("timed-lock progress leaked across target replacement or clearing")


func _test_timed_stability_console_lifecycle() -> void:
	MessageDB.reset()
	for message_id in ["msg_001", "msg_002", "msg_003", "msg_004", "msg_005"]:
		if not MessageDB.record_decode(message_id):
			_fail("could not unlock timed stability transmission")
			MessageDB.reset()
			return
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null:
		_fail("radio console scene cannot load for timed-lock lifecycle test")
		MessageDB.reset()
		return
	var console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(console)
	var label: Label = console.get_node("VBox/StabilityLabel")
	var lock_button: Button = console.get_node("VBox/LockButton")
	var configured: bool = console._stability_seconds == 1.5 and label.visible
	console._radio.freq = 27.0
	console._radio.amp = 16.0
	console._on_lock_pressed()
	var manual_lock_blocked: bool = MessageDB.get_decoded_ids().size() == 5 and console.get_node("VBox/StatusLabel").text.contains("Hold both dials steady")
	console._process(0.25)
	var progress_started := is_equal_approx(console._radio.get_stability_progress(), 1.0 / 6.0)
	var tree := console.get_tree()
	var previous_tree_pause := tree.paused
	tree.paused = true
	console._process(0.25)
	var tree_pause_cleared := is_zero_approx(console._radio.get_stability_progress())
	console._process(0.25)
	var remains_tree_paused := is_zero_approx(console._radio.get_stability_progress())
	tree.paused = previous_tree_pause
	console._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var pause_cleared := is_zero_approx(console._radio.get_stability_progress())
	console._process(0.25)
	var remains_paused := is_zero_approx(console._radio.get_stability_progress())
	console._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	console._process(0.25)
	var resumed := is_equal_approx(console._radio.get_stability_progress(), 1.0 / 6.0)
	console._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var focus_cleared := is_zero_approx(console._radio.get_stability_progress())
	console._process(0.25)
	var remains_unfocused := is_zero_approx(console._radio.get_stability_progress())
	console._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	console._process(0.25)
	var focus_resumed := is_equal_approx(console._radio.get_stability_progress(), 1.0 / 6.0)
	console._radio.amp = 30.0
	console._process(0.1)
	var drift_cleared := is_zero_approx(console._radio.get_stability_progress())
	var current_unchanged: bool = MessageDB.get_current().get("id") == "msg_006"
	console.free()
	MessageDB.reset()
	if configured and manual_lock_blocked and progress_started and tree_pause_cleared and remains_tree_paused and pause_cleared and remains_paused and resumed and focus_cleared and remains_unfocused and focus_resumed and drift_cleared and current_unchanged:
		_pass("timed-lock console blocks manual bypass and resets progress on pause, focus loss, or dial drift")
	else:
		_fail("timed-lock console lifecycle, pause reset, or drift reset failed")


## A pause just before the final stability frame must require a fresh full hold.
func _test_timed_lock_pause_near_completion_cannot_decode() -> void:
	MessageDB.reset()
	for message_id in ["msg_001", "msg_002", "msg_003", "msg_004", "msg_005"]:
		if not MessageDB.record_decode(message_id):
			_fail("could not unlock timed transmission for near-completion pause test")
			MessageDB.reset()
			return
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null:
		_fail("radio console scene cannot load for near-completion pause test")
		MessageDB.reset()
		return
	var console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(console)
	console._radio.freq = 27.0
	console._radio.amp = 16.0
	for frame in range(5):
		console._process(0.25)
	var nearly_stable := is_equal_approx(console._radio.get_stability_progress(), 5.0 / 6.0)
	console._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	console._process(0.25)
	var pause_did_not_decode := MessageDB.get_decoded_ids().size() == 5 and is_zero_approx(console._radio.get_stability_progress())
	console._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	for frame in range(5):
		console._process(0.25)
	var resumed_hold_still_incomplete := MessageDB.get_decoded_ids().size() == 5 and is_equal_approx(console._radio.get_stability_progress(), 5.0 / 6.0)
	console._process(0.25)
	var only_fresh_full_hold_decoded: bool = MessageDB.get_decoded_ids().size() == 6 and MessageDB.get_last_decoded().get("id") == "msg_006"
	if is_instance_valid(console):
		console.free()
	MessageDB.reset()
	if nearly_stable and pause_did_not_decode and resumed_hold_still_incomplete and only_fresh_full_hold_decoded:
		_pass("timed transmission cannot decode across a near-completion pause and requires a fresh uninterrupted hold")
	else:
		_fail("timed transmission retained near-complete stability across application pause or decoded early")


## Losing desktop window focus breaks a timed hold just like app backgrounding.
func _test_timed_lock_window_focus_recovery() -> void:
	MessageDB.reset()
	for message_id in ["msg_001", "msg_002", "msg_003", "msg_004", "msg_005"]:
		if not MessageDB.record_decode(message_id):
			_fail("could not unlock timed transmission for window-focus test")
			MessageDB.reset()
			return
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null:
		_fail("radio console scene cannot load for window-focus test")
		MessageDB.reset()
		return
	var console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(console)
	console._radio.freq = 27.0
	console._radio.amp = 16.0
	for frame in range(3):
		console._process(0.25)
	var focus_hold_started: bool = console._radio.get_stability_progress() > 0.0
	console._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	console._process(0.25)
	var focus_loss_cleared: bool = is_zero_approx(console._radio.get_stability_progress())
	console._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	for frame in range(5):
		console._process(0.25)
	var resumed_hold_incomplete: bool = MessageDB.get_decoded_ids().size() == 5 and is_equal_approx(console._radio.get_stability_progress(), 5.0 / 6.0)
	console._process(0.25)
	var fresh_hold_decoded: bool = MessageDB.get_decoded_ids().size() == 6 and MessageDB.get_last_decoded().get("id") == "msg_006"
	if is_instance_valid(console):
		console.free()
	MessageDB.reset()
	if focus_hold_started and focus_loss_cleared and resumed_hold_incomplete and fresh_hold_decoded:
		_pass("timed transmission requires a fresh uninterrupted hold after desktop window focus is lost")
	else:
		_fail("desktop window focus loss retained timed stability or decoded the transmission early")


## App pause and window focus are independent gates; either one must keep a timed lock reset.
func _test_timed_lock_overlapping_pause_and_focus() -> void:
	MessageDB.reset()
	for message_id in ["msg_001", "msg_002", "msg_003", "msg_004", "msg_005"]:
		if not MessageDB.record_decode(message_id):
			_fail("could not unlock timed transmission for overlapping pause/focus test")
			MessageDB.reset()
			return
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null:
		_fail("radio console scene cannot load for overlapping pause/focus test")
		MessageDB.reset()
		return
	var console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(console)
	var label: Label = console.get_node("VBox/StabilityLabel")
	console._radio.freq = 27.0
	console._radio.amp = 16.0
	console._process(0.25)
	var initial_progress := is_equal_approx(console._radio.get_stability_progress(), 1.0 / 6.0)
	var initial_label_updated := label.text == "SIGNAL STABLE — 17%"

	console._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	var focus_loss_cleared_immediately := is_zero_approx(console._radio.get_stability_progress()) and label.text == "HOLD BOTH DIALS STEADY — 0%"
	console._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	console._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	console._process(0.25)
	var app_pause_still_blocks := is_zero_approx(console._radio.get_stability_progress())
	console._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	console._process(0.25)
	var focus_resume_starts_fresh := is_equal_approx(console._radio.get_stability_progress(), 1.0 / 6.0)

	console._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var app_pause_cleared_label := is_zero_approx(console._radio.get_stability_progress()) and label.text == "HOLD BOTH DIALS STEADY — 0%"
	console._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	console._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	console._process(0.25)
	var focus_loss_still_blocks := is_zero_approx(console._radio.get_stability_progress())
	console._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	for frame in range(5):
		console._process(0.25)
	var resumed_hold_incomplete := MessageDB.get_decoded_ids().size() == 5 and is_equal_approx(console._radio.get_stability_progress(), 5.0 / 6.0)
	console._process(0.25)
	var fresh_hold_decoded := MessageDB.get_decoded_ids().size() == 6 and MessageDB.get_last_decoded().get("id") == "msg_006"
	if is_instance_valid(console):
		console.free()
	MessageDB.reset()
	if initial_progress and initial_label_updated and focus_loss_cleared_immediately and app_pause_still_blocks and focus_resume_starts_fresh and app_pause_cleared_label and focus_loss_still_blocks and resumed_hold_incomplete and fresh_hold_decoded:
		_pass("overlapping app-pause and window-focus notifications keep timed locks reset until both gates resume, with immediate label feedback")
	else:
		_fail("overlapping app-pause and window-focus notifications allowed stale progress or delayed reset feedback")


func _new_radio() -> RefCounted:
	var radio_script: GDScript = load("res://scripts/core/Radio.gd")
	if radio_script == null:
		return null
	return radio_script.new()


# ---------------------------------------------------------------------------
# M5 tests
# ---------------------------------------------------------------------------

func _test_messages_json_exists_and_parses() -> void:
	var path := "res://data/messages.json"
	if not FileAccess.file_exists(path):
		_fail("messages.json missing at %s" % path)
		return

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_fail("cannot open messages.json")
		return

	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	if parsed == null or typeof(parsed) != TYPE_DICTIONARY:
		_fail("messages.json is not a valid JSON object")
		return

	if not parsed.has("messages") or typeof(parsed["messages"]) != TYPE_ARRAY:
		_fail("messages.json missing 'messages' array")
		return

	if parsed["messages"].size() < 3:
		_fail("messages.json has %d messages (expected >= 3)" % parsed["messages"].size())
		return

	_pass("messages.json parses and has %d messages" % parsed["messages"].size())


func _test_messages_have_required_fields() -> void:
	var path := "res://data/messages.json"
	if not FileAccess.file_exists(path):
		_fail("messages.json missing")
		return

	var file := FileAccess.open(path, FileAccess.READ)
	var text := file.get_as_text()
	file.close()

	var parsed = JSON.parse_string(text)
	var messages: Array = parsed.get("messages", [])

	var required := ["id", "title", "body", "target_freq", "target_amp", "tolerance"]
	var broken: Array[String] = []

	for i in messages.size():
		var m: Dictionary = messages[i]
		for field in required:
			if not m.has(field):
				broken.append("msg[%d] missing '%s'" % [i, field])

	if broken.is_empty():
		_pass("all %d messages have required fields" % messages.size())
	else:
		_fail("broken messages: %s" % ", ".join(broken))


func _test_message_db_autoload_registered() -> void:
	var autoload_setting: String = ProjectSettings.get_setting("autoload/MessageDB", "")
	if autoload_setting.begins_with("*") and autoload_setting.contains("MessageDB.gd"):
		_pass("MessageDB is registered as an autoload")
	else:
		_fail("MessageDB autoload not registered (got '%s')" % autoload_setting)


# ---------------------------------------------------------------------------
# M6 tests
# ---------------------------------------------------------------------------

func _test_progression_unlocks_and_completion() -> void:
	MessageDB.reset()
	var initial_ok: bool = MessageDB.get_unlocked_bands() == ["band_a"] and MessageDB.get_current().get("id") == "msg_001"
	var locked_rejected: bool = not MessageDB.record_decode("msg_003")
	var first_ok: bool = MessageDB.record_decode("msg_001")
	var duplicate_rejected: bool = not MessageDB.record_decode("msg_001")
	var still_locked: bool = MessageDB.get_unlocked_bands() == ["band_a"] and MessageDB.get_current().get("id") == "msg_002"
	var second_ok: bool = MessageDB.record_decode("msg_002")
	var unlocked: bool = MessageDB.get_unlocked_bands() == ["band_a", "band_b"] and MessageDB.get_current().get("id") == "msg_003"
	var third_ok: bool = MessageDB.record_decode("msg_003")
	var advanced_ok: bool = MessageDB.get_current().get("id") == "msg_004"
	var last_ok: bool = MessageDB.record_decode("msg_004")
	var fifth_ok: bool = MessageDB.get_current().get("id") == "msg_005" and MessageDB.record_decode("msg_005")
	var sixth_ok: bool = MessageDB.get_current().get("id") == "msg_006" and MessageDB.record_decode("msg_006")
	var complete: bool = fifth_ok and sixth_ok and MessageDB.get_current().is_empty() and MessageDB.get_decoded_ids().size() == 6 and MessageDB.get_last_decoded().get("id") == "msg_006"
	MessageDB.reset()
	var reset_ok: bool = MessageDB.get_decoded_ids().is_empty() and MessageDB.get_last_decoded().is_empty()
	if initial_ok and locked_rejected and first_ok and duplicate_rejected and still_locked and second_ok and unlocked and third_ok and advanced_ok and last_ok and complete and reset_ok:
		_pass("progression unlocks bands, rejects invalid decodes, completes and resets")
	else:
		_fail("progression unlock or decode invariant violated")


func _test_codex_shows_only_decoded_messages() -> void:
	MessageDB.reset()
	var scene: PackedScene = load("res://scenes/Codex.tscn")
	var codex: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(codex)
	var entries: VBoxContainer = codex.get_node("VBox/Scroll/Entries")
	var summary: Label = codex.get_node("VBox/Summary")
	var empty_ok: bool = entries.get_child_count() == 1 and summary.text.begins_with("0 /")
	MessageDB.record_decode("msg_001")
	codex.populate()
	var filled_ok: bool = entries.get_child_count() == 3 and summary.text.begins_with("1 /")
	if filled_ok:
		filled_ok = entries.get_child(0).text.contains("First Contact") and not entries.get_child(1).text.contains("canned goods")
	codex.free()
	MessageDB.reset()
	if empty_ok and filled_ok:
		_pass("Codex displays only decoded messages and handles empty state")
	else:
		_fail("Codex contents do not match decoded messages")


func _test_save_round_trip_and_erase() -> void:
	MessageDB.reset()
	var manager_script: GDScript = load("res://scripts/autoload/SaveManager.gd")
	var writer: Node = manager_script.new()
	writer.save_path = "user://signal_drift_test_%d.json" % Time.get_ticks_usec()
	var reader: Node = manager_script.new()
	reader.save_path = writer.save_path
	writer._on_game_started()
	var initial_ok: bool = writer.has_session() and FileAccess.file_exists(writer.save_path)
	MessageDB.record_decode("msg_001")
	MessageDB.record_decode("msg_002")
	MessageDB.record_decode("msg_003")
	var saved: bool = writer.save()
	MessageDB.reset()
	var loaded: bool = reader.load_progress()
	var restored: bool = reader.has_session() and MessageDB.get_decoded_ids() == ["msg_001", "msg_002", "msg_003"] and MessageDB.get_current().get("id") == "msg_004"
	var erased: bool = reader.erase()
	var clean: bool = not FileAccess.file_exists(reader.save_path) and not reader.has_session() and MessageDB.get_decoded_ids().is_empty()
	writer.free()
	reader.free()
	MessageDB.reset()
	if initial_ok and saved and loaded and restored and erased and clean:
		_pass("save round trip restores unlocks and erase removes progress")
	else:
		_fail("save round trip or erase failed")


## The full expanded campaign must survive the actual versioned save contract.
func _test_completed_campaign_save_round_trip() -> void:
	MessageDB.reset()
	var manager_script: GDScript = load("res://scripts/autoload/SaveManager.gd")
	var writer: Node = manager_script.new()
	writer.save_path = "user://signal_drift_complete_campaign_%d.json" % Time.get_ticks_usec()
	var reader: Node = manager_script.new()
	reader.save_path = writer.save_path
	writer._on_game_started()

	var expected_ids: Array[String] = ["msg_001", "msg_002", "msg_003", "msg_004", "msg_005", "msg_006"]
	var decoded_all := true
	for message_id in expected_ids:
		if not MessageDB.record_decode(message_id):
			decoded_all = false
			break
	var saved: bool = decoded_all and writer.save()
	MessageDB.reset()
	var loaded: bool = reader.load_progress()
	var restored: bool = loaded \
		and reader.has_session() \
		and MessageDB.get_decoded_ids() == expected_ids \
		and MessageDB.get_decoded_messages().size() == expected_ids.size() \
		and MessageDB.get_last_decoded().get("id", "") == "msg_006" \
		and MessageDB.get_current().is_empty()
	var erased: bool = reader.erase()
	var clean: bool = not FileAccess.file_exists(reader.save_path) \
		and not reader.has_session() \
		and MessageDB.get_decoded_ids().is_empty()
	writer.free()
	reader.free()
	MessageDB.reset()
	if saved and restored and erased and clean:
		_pass("completed six-message campaign survives versioned save/reload with final Codex state intact")
	else:
		_fail("completed campaign save/reload lost decoded messages, final state, or erase behavior")


func _test_invalid_save_preserves_progress() -> void:
	MessageDB.reset()
	MessageDB.record_decode("msg_001")
	var manager_script: GDScript = load("res://scripts/autoload/SaveManager.gd")
	var manager: Node = manager_script.new()
	manager.save_path = "user://signal_drift_invalid_%d.json" % Time.get_ticks_usec()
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


## A failed restore must roll back the complete session, including its last decoded entry.
func _test_restore_decoded_ids_is_transactional() -> void:
	MessageDB.reset()
	var completed_ids: Array[String] = ["msg_001", "msg_002", "msg_003", "msg_004", "msg_005", "msg_006"]
	var restored_complete_campaign := MessageDB.restore_decoded_ids(completed_ids)
	var complete_state: bool = MessageDB.get_decoded_ids() == completed_ids and MessageDB.get_last_decoded().get("id") == "msg_006" and MessageDB.get_current().is_empty()
	var invalid_sequences: Array = [
		["msg_001", "msg_003"],
		["msg_001", "msg_001"],
		["msg_001", "unknown_message"],
		["msg_001", 42],
		["msg_001", null],
	]
	var rollback_preserved := true
	for sequence in invalid_sequences:
		if MessageDB.restore_decoded_ids(sequence):
			rollback_preserved = false
			break
		if MessageDB.get_decoded_ids() != completed_ids or MessageDB.get_last_decoded().get("id") != "msg_006" or not MessageDB.get_current().is_empty():
			rollback_preserved = false
			break
	var empty_restore := MessageDB.restore_decoded_ids([])
	var empty_state: bool = MessageDB.get_decoded_ids().is_empty() and MessageDB.get_last_decoded().is_empty() and MessageDB.get_current().get("id") == "msg_001"
	var legacy_restore := MessageDB.restore_decoded_ids(["msg_001", "msg_002", "msg_003"])
	var legacy_progress_preserved: bool = legacy_restore and MessageDB.get_decoded_ids() == ["msg_001", "msg_002", "msg_003"] and MessageDB.get_current().get("id") == "msg_004"
	MessageDB.reset()
	if restored_complete_campaign and complete_state and rollback_preserved and empty_restore and empty_state and legacy_progress_preserved:
		_pass("message restore accepts a completed campaign and transactionally rolls back invalid sequences")
	else:
		_fail("message restore corrupted completed progress or accepted an invalid sequence")


func _test_signal_quality() -> void:
	var radio := RadioModel.new()
	var no_target := is_zero_approx(radio.signal_quality())
	radio.set_target(40.0, 60.0, 5.0)
	radio.freq = 0.0
	radio.amp = 0.0
	var far := radio.signal_quality()
	radio.freq = 38.0
	radio.amp = 50.0
	var both_misaligned := radio.signal_quality()
	radio.freq = 40.0
	var one_axis_aligned := radio.signal_quality()
	radio.amp = 55.0
	var edge := radio.signal_quality()
	radio.amp = 60.0
	var exact := radio.signal_quality()
	if no_target and far < both_misaligned and both_misaligned < one_axis_aligned and one_axis_aligned < edge and edge < exact and is_equal_approx(exact, 1.0):
		_pass("signal feedback responds to both axes, including the less-misaligned dial")
	else:
		_fail("signal quality does not respond to both tuning axes")


func _test_signal_quality_boundary_continuity() -> void:
	var radio := RadioModel.new()
	radio.set_target(40.0, 60.0, 5.0)
	radio.freq = 45.0
	radio.amp = 60.0
	var at_boundary := radio.signal_quality()
	radio.freq = 45.001
	var just_outside := radio.signal_quality()
	if absf(at_boundary - just_outside) < 0.0001:
		_pass("signal quality stays continuous across the tuning tolerance boundary")
	else:
		_fail("signal quality jumps at the tuning tolerance boundary")


func _test_axis_alignment_feedback() -> void:
	var radio := RadioModel.new()
	var no_target := not radio.frequency_in_lock_range() and not radio.amplitude_in_lock_range()
	radio.set_target(40.0, 60.0, 5.0)
	radio.freq = 45.0
	radio.amp = 60.0
	var frequency_boundary := radio.frequency_in_lock_range()
	var amplitude_aligned := radio.amplitude_in_lock_range()
	radio.freq = 46.0
	var frequency_outside := not radio.frequency_in_lock_range()
	radio.freq = 40.0
	radio.amp = 55.0
	var amplitude_boundary := radio.amplitude_in_lock_range()
	radio.amp = 54.99
	var amplitude_outside := not radio.amplitude_in_lock_range()
	if no_target and frequency_boundary and amplitude_aligned and frequency_outside and amplitude_boundary and amplitude_outside:
		_pass("per-axis feedback reports alignment independently, including tolerance edges")
	else:
		_fail("per-axis feedback did not report independent alignment correctly")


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


func _test_reading_preference() -> void:
	var script: GDScript = load("res://scripts/autoload/AudioManager.gd")
	var writer: Node = script.new()
	var reader: Node = script.new()
	var path := "user://reading_test_%d.cfg" % Time.get_ticks_usec()
	writer.settings_path = path
	reader.settings_path = path
	writer.large_reading_text = true
	var saved: bool = writer.save_preferences()
	reader.load_preferences()
	var restored: bool = reader.large_reading_text
	DirAccess.remove_absolute(path)
	reader.load_preferences()
	var default_ok: bool = not reader.large_reading_text
	writer.free()
	reader.free()
	if saved and restored and default_ok:
		_pass("large reading text persists and defaults safely")
	else:
		_fail("reading text preference invalid")


func _test_accessible_message_reveal() -> void:
	var old_motion: bool = AudioManager.reduced_motion
	var old_text: bool = AudioManager.large_reading_text
	MessageDB.reset()
	MessageDB.record_decode("msg_001")
	AudioManager.reduced_motion = true
	AudioManager.large_reading_text = true
	var scene: PackedScene = load("res://scenes/MessageView.tscn")
	var view: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(view)
	var body: Label = view.get_node("VBox/BodyScroll/BodyLabel")
	var reveal: Button = view.get_node("VBox/RevealButton")
	var instant: bool = body.visible_characters == -1 and reveal.disabled and body.get_theme_font_size("font_size") == 26
	view.free()
	AudioManager.reduced_motion = false
	AudioManager.large_reading_text = false
	view = scene.instantiate()
	Engine.get_main_loop().root.add_child(view)
	body = view.get_node("VBox/BodyScroll/BodyLabel")
	reveal = view.get_node("VBox/RevealButton")
	var animates: bool = body.visible_characters == 0 and not reveal.disabled
	reveal.pressed.emit()
	var skipped: bool = body.visible_characters == -1 and reveal.disabled
	view.free()
	AudioManager.reduced_motion = old_motion
	AudioManager.large_reading_text = old_text
	MessageDB.reset()
	if instant and animates and skipped:
		_pass("reduced motion shows full message; animated reveal can be skipped")
	else:
		_fail("accessible message reveal failed")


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


func _test_faint_signal_console_discovery() -> void:
	MessageDB.reset()
	var scene: PackedScene = load("res://scenes/RadioConsole.tscn")
	if scene == null:
		_fail("radio console scene cannot load for faint-signal discovery test")
		return
	var console: Node = scene.instantiate()
	Engine.get_main_loop().root.add_child(console)
	console._radio.freq = 0.0
	console._radio.amp = 100.0
	console._on_lock_pressed()
	var discovered: bool = console._faint_signal_found and console.get_node("VBox/StatusLabel").text == "…I thought this band was empty."
	var campaign_untouched: bool = MessageDB.get_decoded_ids().is_empty() and MessageDB.get_current().get("id") == "msg_001"
	console._on_lock_pressed()
	var repeated_response_is_normal: bool = console.get_node("VBox/StatusLabel").text != "…I thought this band was empty."
	var discovery_not_repeated: bool = console._faint_signal_found and repeated_response_is_normal and MessageDB.get_decoded_ids().is_empty() and MessageDB.get_current().get("id") == "msg_001"
	console.free()
	MessageDB.reset()
	if discovered and campaign_untouched and discovery_not_repeated:
		_pass("faint-signal discovery is one-time and never consumes campaign progression")
	else:
		_fail("faint-signal discovery changed campaign progress or repeated its first-contact response")


func _test_message_pack_document_version() -> void:
	var valid_messages := [{
		"id": "versioned",
		"band": "band_a",
		"title": "Versioned transmission",
		"body": "A versioned test message.",
		"target_freq": 50,
		"target_amp": 40,
		"tolerance": 6
	}]
	var valid_document := {"version": 1, "messages": valid_messages}
	var accepts_current := MessageDB.validate_message_pack_document(valid_document)
	var missing_version := MessageDB.validate_message_pack_document({"messages": valid_messages})
	var string_version := MessageDB.validate_message_pack_document({"version": "1", "messages": valid_messages})
	var integral_float_version := MessageDB.validate_message_pack_document({"version": 1.0, "messages": valid_messages})
	var fractional_version := MessageDB.validate_message_pack_document({"version": 1.5, "messages": valid_messages})
	var future_version := MessageDB.validate_message_pack_document({"version": 2, "messages": valid_messages})
	var invalid_messages := MessageDB.validate_message_pack_document({"version": 1, "messages": "not-an-array"})
	var invalid_document := MessageDB.validate_message_pack_document(["version", 1])
	if accepts_current and integral_float_version and not missing_version and not string_version and not fractional_version and not future_version and not invalid_messages and not invalid_document:
		_pass("versioned message-pack validation accepts integral JSON v1 and rejects malformed or unsupported versions")
	else:
		_fail("versioned message-pack validation accepted an unsupported document")


func _test_message_pack_validation() -> void:
	var valid := [{
		"id": "valid",
		"band": "band_a",
		"title": "Valid transmission",
		"body": "A test message.",
		"target_freq": 50,
		"target_amp": 40.0,
		"tolerance": 6
	}]
	if MessageDB.validate_message_pack(valid):
		_pass("valid puzzle content pack is accepted")
	else:
		_fail("valid puzzle content pack was rejected")
	var invalid_range: Array = valid.duplicate(true)
	invalid_range[0]["target_freq"] = 101
	if not MessageDB.validate_message_pack(invalid_range):
		_pass("out-of-range puzzle target is rejected")
	else:
		_fail("out-of-range puzzle target was accepted")
	var invalid_tolerance: Array = valid.duplicate(true)
	invalid_tolerance[0]["tolerance"] = 0
	if not MessageDB.validate_message_pack(invalid_tolerance):
		_pass("zero-tolerance puzzle is rejected")
	else:
		_fail("zero-tolerance puzzle was accepted")

	var valid_scan_widths: Array = valid.duplicate(true)
	valid_scan_widths[0]["scan_width"] = 1.0
	if not MessageDB.validate_message_pack(valid_scan_widths):
		_fail("minimum valid coarse-scan width was rejected")
	valid_scan_widths[0]["scan_width"] = 100.0
	if not MessageDB.validate_message_pack(valid_scan_widths):
		_fail("maximum valid coarse-scan width was rejected")
	for width in [0.0, 100.01, NAN, INF, -INF, "wide", null]:
		var invalid_scan_width: Array = valid.duplicate(true)
		invalid_scan_width[0]["scan_width"] = width
		if MessageDB.validate_message_pack(invalid_scan_width):
			_fail("invalid coarse-scan width was accepted: %s" % str(width))
	for field in ["target_freq", "target_amp", "tolerance"]:
		for value in [NAN, INF, -INF]:
			var invalid_number: Array = valid.duplicate(true)
			invalid_number[0][field] = value
			if MessageDB.validate_message_pack(invalid_number):
				_fail("nonfinite puzzle parameter accepted: %s" % field)
	for field in ["id", "band", "title", "body"]:
		for value in [null, 42, true, []]:
			var invalid_text: Array = valid.duplicate(true)
			invalid_text[0][field] = value
			if MessageDB.validate_message_pack(invalid_text):
				_fail("nonstring message field accepted: %s" % field)
	for field in ["id", "band"]:
		var padded: Array = valid.duplicate(true)
		padded[0][field] = " " + padded[0][field]
		if MessageDB.validate_message_pack(padded):
			_fail("padded identifier accepted: %s" % field)
	for value in [null, 42, true, []]:
		var invalid_hint: Array = valid.duplicate(true)
		invalid_hint[0]["hint"] = value
		if MessageDB.validate_message_pack(invalid_hint):
			_fail("nonstring optional hint accepted")
	var blank_hint: Array = valid.duplicate(true)
	blank_hint[0]["hint"] = ""
	if not MessageDB.validate_message_pack(blank_hint):
		_fail("blank optional hint rejected")
	var second: Dictionary = valid[0].duplicate(true)
	second["id"] = "second"
	second["band"] = "band_b"
	var third: Dictionary = valid[0].duplicate(true)
	third["id"] = "third"
	if not MessageDB.validate_message_pack([valid[0], third, second]):
		_fail("contiguous puzzle bands rejected")
	if MessageDB.validate_message_pack([valid[0], second, third]):
		_fail("interleaved puzzle bands accepted")
	var duplicate_ids: Array = valid.duplicate(true)
	duplicate_ids.append(valid[0].duplicate(true))
	if not MessageDB.validate_message_pack(duplicate_ids):
		_pass("duplicate message IDs are rejected")
	else:
		_fail("duplicate message IDs were accepted")


func _test_optional_miss_hints() -> void:
	var hinted := RadioModel.miss_feedback(MessageDB.get_by_id("msg_002"))
	var first := RadioModel.miss_feedback(MessageDB.get_by_id("msg_001"))
	var legacy := RadioModel.miss_feedback({"id": "legacy"})
	var blank := RadioModel.miss_feedback({"hint": "   "})
	var both_aligned := RadioModel.miss_feedback({"hint": "Keep listening."}, true, true, true)
	var frequency_only := RadioModel.miss_feedback({"hint": "Keep listening."}, true, false, true)
	var amplitude_only := RadioModel.miss_feedback({"hint": "Keep listening."}, false, true, true)
	var neither_aligned := RadioModel.miss_feedback({"hint": "Keep listening."}, false, false, true)
	var observations_distinct := both_aligned.ends_with("Receiver: FREQUENCY IN RANGE; AMPLITUDE IN RANGE.") and frequency_only.ends_with("Receiver: FREQUENCY IN RANGE; AMPLITUDE STILL SEARCHING.") and amplitude_only.ends_with("Receiver: FREQUENCY STILL SEARCHING; AMPLITUDE IN RANGE.") and neither_aligned.ends_with("Receiver: FREQUENCY STILL SEARCHING; AMPLITUDE STILL SEARCHING.")
	var no_coordinates := not both_aligned.contains("34") and not both_aligned.contains("61")
	if hinted == "The ridge beacon is holding. Tune frequency and amplitude independently; both need to settle in range." and first == "The ridge beacon is still holding. Sweep frequency slowly until the return improves, then adjust amplitude separately to steady the signal." and legacy == "No signal at this position." and blank == "No signal at this position." and observations_distinct and no_coordinates:
		_pass("Radio: miss clues combine authored hints with non-coordinate receiver observations")
	else:
		_fail("Radio: contextual miss hint or receiver observation behavior changed")


func _test_all_transmissions_have_actionable_clues() -> void:
	var messages: Array = MessageDB.get_all()
	var seen_hints := {}
	var valid := messages.size() == 6
	for message in messages:
		var hint := str(message.get("hint", "")).strip_edges()
		var frequency := str(int(message.get("target_freq", -1)))
		var amplitude := str(int(message.get("target_amp", -1)))
		if hint.is_empty() or seen_hints.has(hint):
			valid = false
		seen_hints[hint] = true
		if hint.contains(frequency) or hint.contains(amplitude):
			valid = false
		var feedback := RadioModel.miss_feedback(message, false, false, true)
		if not feedback.begins_with(hint + "\nReceiver: FREQUENCY STILL SEARCHING; AMPLITUDE STILL SEARCHING."):
			valid = false
	if valid and seen_hints.size() == messages.size():
		_pass("every transmission presents a distinct clue without exposing target coordinates")
	else:
		_fail("a transmission clue is missing, duplicated, coordinate-revealing, or not surfaced after a miss")


func _test_catalog_isolation() -> void:
	MessageDB.reset()
	var catalog: Array = MessageDB.get_all()
	var original: Dictionary = MessageDB.get_current()
	var original_id: String = original["id"]
	catalog[0]["id"] = "corrupted"
	catalog.clear()
	original["id"] = "corrupted"
	var lookup: Dictionary = MessageDB.get_by_id(original_id)
	lookup["id"] = "corrupted"
	if MessageDB.get_current().get("id") == original_id and MessageDB.get_count() == 6 and MessageDB.record_decode(original_id):
		_pass("catalog queries cannot mutate puzzle progression")
	else:
		_fail("catalog query leaked mutable puzzle data")
	MessageDB.reset()


# Exhaustively exercise both axes around the inclusive lock boundary.
func _test_radio_lock_axis_grid() -> void:
	var radio := RadioModel.new()
	radio.set_target(40.0, 60.0, 5.0)
	for df in [-6.0, -5.0, 0.0, 5.0, 6.0]:
		for da in [-6.0, -5.0, 0.0, 5.0, 6.0]:
			radio.freq = 40.0 + df
			radio.amp = 60.0 + da
			var freq_ok: bool = absf(df) <= 5.0
			var amp_ok: bool = absf(da) <= 5.0
			var hit: bool = radio.try_lock() == RadioModel.LockResult.HIT
			if hit != (freq_ok and amp_ok) or radio.frequency_in_lock_range() != freq_ok or radio.amplitude_in_lock_range() != amp_ok:
				_fail("Radio: lock and axis feedback disagree at offsets %s, %s" % [df, da])
				return
	radio.clear_target()
	if radio.frequency_in_lock_range() or radio.amplitude_in_lock_range() or radio.try_lock() != RadioModel.LockResult.NO_TARGET:
		_fail("Radio: cleared target retains lock feedback")
		return
	_pass("Radio: all 25 axis boundary combinations and target clearing agree")


func _test_waveform_colorblind_palette() -> void:
	var previous_palette: bool = AudioManager.colorblind_palette
	var waveform_script: GDScript = load("res://scripts/core/WaveformDisplay.gd")
	var waveform: Control = waveform_script.new()
	AudioManager.colorblind_palette = false
	var standard_low: Color = waveform.signal_color(0.0)
	var standard_high: Color = waveform.signal_color(1.0)
	AudioManager.colorblind_palette = true
	var accessible_low: Color = waveform.signal_color(0.0)
	var accessible_high: Color = waveform.signal_color(1.0)
	var clamped_low: Color = waveform.signal_color(-1.0)
	var clamped_high: Color = waveform.signal_color(2.0)
	AudioManager.colorblind_palette = previous_palette
	waveform.free()
	if accessible_low.is_equal_approx(Color("#f2c14e")) and accessible_high.is_equal_approx(Color("#4ea5ff")) and not accessible_low.is_equal_approx(standard_low) and not accessible_high.is_equal_approx(standard_high) and clamped_low.is_equal_approx(accessible_low) and clamped_high.is_equal_approx(accessible_high):
		_pass("waveform uses distinct colorblind palette endpoints and clamps signal quality")
	else:
		_fail("waveform colorblind palette or signal-quality clamping failed")


## The optional timed-lock duration keeps its inclusive supported bounds.
func _test_stability_duration_validation_boundaries() -> void:
	var base := [{"id":"stable", "band":"band_a", "title":"Stable", "body":"Test", "target_freq":40, "target_amp":60, "tolerance":5}]
	var legacy_without_duration := MessageDB.validate_message_pack(base)
	var accepted_boundaries := true
	for duration in [0.5, 10.0]:
		var candidate: Array = base.duplicate(true)
		candidate[0]["stability_seconds"] = duration
		accepted_boundaries = accepted_boundaries and MessageDB.validate_message_pack(candidate)
	var rejected_values := [0.49, 10.01, NAN, INF, -INF, "1.5", true, null]
	var rejected_invalid := true
	for duration in rejected_values:
		var candidate: Array = base.duplicate(true)
		candidate[0]["stability_seconds"] = duration
		if MessageDB.validate_message_pack(candidate):
			rejected_invalid = false
			break
	if legacy_without_duration and accepted_boundaries and rejected_invalid:
		_pass("timed-lock duration accepts inclusive 0.5–10 second bounds and rejects malformed values while preserving legacy packs")
	else:
		_fail("timed-lock duration bounds or legacy default validation changed")


## The pure radio model must fail closed even when called outside validated message-pack loading.
func _test_radio_rejects_invalid_stability_durations() -> void:
	var radio := RadioModel.new()
	var rejected_all := true
	for duration in [NAN, INF, -INF, -1.0]:
		radio.set_target(40.0, 60.0, 5.0, duration)
		radio.target.stability_progress = 0.25
		var did_not_complete := not radio.advance_stability(0.1)
		var progress_cleared := is_zero_approx(radio.target.stability_progress)
		var progress_reports_zero := is_zero_approx(radio.get_stability_progress())
		if not (did_not_complete and progress_cleared and progress_reports_zero):
			rejected_all = false
			break
	if rejected_all:
		_pass("radio model rejects nonfinite and negative timed-lock durations and clears stale progress")
	else:
		_fail("invalid timed-lock duration retained progress or exposed a nonzero stability reading")


## Exercise every authored target from the real campaign pack, not only synthetic fixtures.
## This catches content/config regressions that can make a later transmission impossible.
func _test_all_campaign_targets_are_solvable() -> void:
	var messages: Array = MessageDB.get_all()
	var radio := RadioModel.new()
	var all_targets_solve := messages.size() == 6
	var timed_target_count := 0
	for message in messages:
		var frequency := float(message.get("target_freq", -1.0))
		var amplitude := float(message.get("target_amp", -1.0))
		var tolerance := float(message.get("tolerance", -1.0))
		var stability := float(message.get("stability_seconds", 0.0))
		radio.set_target(frequency, amplitude, tolerance, stability)
		radio.freq = frequency
		radio.amp = amplitude
		var exact_target_solves := radio.try_lock() == RadioModel.LockResult.HIT
		radio.freq = frequency + tolerance + 0.01
		var frequency_miss_rejected := radio.try_lock() == RadioModel.LockResult.MISS
		radio.freq = frequency
		radio.amp = amplitude - tolerance - 0.01
		var amplitude_miss_rejected := radio.try_lock() == RadioModel.LockResult.MISS
		var timed_target_solves := true
		if stability > 0.0:
			timed_target_count += 1
			radio.amp = amplitude
			var paused_frame_rejected := not radio.advance_stability(stability, true) and is_zero_approx(radio.get_stability_progress())
			var frames_needed := int(ceil(stability / 0.25))
			var completed := false
			for frame in range(frames_needed):
				completed = radio.advance_stability(0.25)
				if completed:
					break
			timed_target_solves = paused_frame_rejected and completed and is_equal_approx(radio.get_stability_progress(), 1.0)
		if not (exact_target_solves and frequency_miss_rejected and amplitude_miss_rejected and timed_target_solves):
			all_targets_solve = false
			break
	if all_targets_solve and timed_target_count > 0:
		_pass("all six authored campaign targets are lockable, reject just-outside axis values, and timed targets require an unpaused stable hold")
	else:
		_fail("an authored campaign target is unsolvable, has an incorrect axis boundary, or bypasses timed stability")
