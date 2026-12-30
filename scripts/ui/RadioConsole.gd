extends Control
const Radio := preload("res://scripts/core/Radio.gd")
## RadioConsole.gd
##
## UI layer for the radio console.
## Reads the current target from MessageDB, updates the waveform display,
## and on a successful lock routes the player to the MessageView screen.

const COOLDOWN_SECONDS := 2.0

@onready var freq_slider: Range           = $VBox/Dials/Frequency/FreqDial
@onready var amp_slider: Range            = $VBox/Dials/Amplitude/AmpDial
@onready var freq_value: Label            = $VBox/Dials/Frequency/FreqValue
@onready var amp_value: Label             = $VBox/Dials/Amplitude/AmpValue
@onready var waveform: Control            = $VBox/Waveform
@onready var lock_button: Button          = $VBox/LockButton
@onready var status_label: Label          = $VBox/StatusLabel
@onready var back_button: Button          = $VBox/BackButton
@onready var signal_meter: ProgressBar    = $VBox/SignalMeter
@onready var signal_label: Label          = $VBox/SignalLabel
@onready var scan_button: Button           = $VBox/ScanButton
@onready var scan_label: Label             = $VBox/ScanLabel
@onready var stability_label: Label         = $VBox/StabilityLabel
@onready var clue_button: Button             = $VBox/ClueButton
@onready var clue_label: Label               = $VBox/ClueLabel

var _radio: Radio = null
var _cooldown_remaining: float = 0.0
var _faint_signal_found := false
var _scan_width := 20.0
var _stability_seconds := 0.0
var _application_active := true
var _window_focused := true


func _ready() -> void:
	_radio = Radio.new()

	freq_slider.value_changed.connect(_on_freq_changed)
	amp_slider.value_changed.connect(_on_amp_changed)
	lock_button.pressed.connect(_on_lock_pressed)
	scan_button.pressed.connect(_on_scan_pressed)
	back_button.pressed.connect(_on_back_pressed)
	clue_button.pressed.connect(_on_clue_pressed)

	_load_current_target()

	_on_freq_changed(freq_slider.value)
	_on_amp_changed(amp_slider.value)


func _load_current_target() -> void:
	var msg: Dictionary = MessageDB.get_current()
	if msg.is_empty():
		_radio.clear_target()
		status_label.text = "All signals decoded."
		lock_button.disabled = true
		scan_button.disabled = true
		stability_label.visible = false
		scan_label.text = "NO ACTIVE SIGNAL TO SCAN"
		clue_button.disabled = true
		clue_button.text = "NO ACTIVE TRANSMISSION"
		clue_label.visible = false
		return

	lock_button.disabled = false
	_stability_seconds = float(msg.get("stability_seconds", 0.0))
	_radio.set_target(
		float(msg.get("target_freq", 50)),
		float(msg.get("target_amp", 50)),
		float(msg.get("tolerance", 6)),
		_stability_seconds
	)
	_scan_width = float(msg.get("scan_width", 20.0))
	_radio.reset_stability()
	stability_label.visible = _stability_seconds > 0.0
	stability_label.text = "HOLD BOTH DIALS STEADY — 0%" if _stability_seconds > 0.0 else ""
	scan_button.disabled = false
	scan_label.text = "COARSE SCAN READY — SWEEP THE FREQUENCY DIAL"
	var clue := str(msg.get("hint", "")).strip_edges()
	clue_button.disabled = clue.is_empty()
	clue_button.text = "REVEAL TRANSMISSION CLUE" if not clue.is_empty() else "NO CLUE AVAILABLE"
	clue_label.text = ""
	clue_label.visible = false
	status_label.text = "%s • %d/%d decoded" % [str(msg.get("band", "band_a")).replace("_", " ").to_upper(), MessageDB.get_decoded_ids().size(), MessageDB.get_count()]


func _process(delta: float) -> void:
	if _stability_seconds > 0.0 and _radio.target != null:
		var inactive := get_tree().paused or not _application_active or not _window_focused
		var locked := _radio.advance_stability(delta, inactive)
		stability_label.text = "SIGNAL STABLE — %d%%" % int(round(_radio.get_stability_progress() * 100.0))
		if locked:
			stability_label.text = "SIGNAL STABLE — LOCKED"
			_on_hit()
	if _cooldown_remaining > 0.0:
		_cooldown_remaining -= delta
		if _cooldown_remaining <= 0.0:
			lock_button.disabled = false


func _on_freq_changed(value: float) -> void:
	_radio.freq = value
	_reset_timed_lock_on_dial_drift()
	freq_value.text = "%d" % int(value)
	_update_feedback()


func _on_amp_changed(value: float) -> void:
	_radio.amp = value
	_reset_timed_lock_on_dial_drift()
	amp_value.text = "%d" % int(value)
	_update_feedback()


## A dial leaving the lock window breaks the continuous-hold requirement immediately,
## even if the player returns it before the next process frame.
func _reset_timed_lock_on_dial_drift() -> void:
	if _stability_seconds <= 0.0 or _radio == null or _radio.target == null:
		return
	if not _radio.target.matches(_radio.freq, _radio.amp):
		_radio.reset_stability()
		stability_label.text = "HOLD BOTH DIALS STEADY — 0%"


func _update_feedback() -> void:
	var quality := _radio.signal_quality()
	AudioManager.set_signal_quality(quality)
	waveform.set_values(_radio.freq, _radio.amp, quality)
	signal_meter.value = quality * 100.0
	if _radio.target == null:
		signal_label.text = "NO ACTIVE SIGNAL"
	else:
		var frequency_status := "IN RANGE" if _radio.frequency_in_lock_range() else "SEARCHING"
		var amplitude_status := "IN RANGE" if _radio.amplitude_in_lock_range() else "SEARCHING"
		signal_label.text = "FREQUENCY: %s   AMPLITUDE: %s" % [frequency_status, amplitude_status]


func _on_scan_pressed() -> void:
	if _radio.target == null:
		scan_label.text = "NO ACTIVE SIGNAL TO SCAN"
		return
	if _radio.scan_frequency_band(_scan_width):
		scan_label.text = "BAND SCAN: RETURN DETECTED — FINE-TUNE BOTH DIALS"
	else:
		scan_label.text = "BAND SCAN: NO RETURN — SWEEP TO ANOTHER BAND"


## Optional authored clue: revealing it never attempts a lock or changes progress.
func _on_clue_pressed() -> void:
	var msg: Dictionary = MessageDB.get_current()
	var clue := str(msg.get("hint", "")).strip_edges()
	if clue.is_empty():
		clue_label.text = ""
		clue_label.visible = false
		clue_button.disabled = true
		clue_button.text = "NO CLUE AVAILABLE"
		return
	clue_label.text = clue
	clue_label.visible = not clue_label.visible
	clue_button.text = "HIDE TRANSMISSION CLUE" if clue_label.visible else "REVEAL TRANSMISSION CLUE"


func _on_lock_pressed() -> void:
	if _stability_seconds > 0.0:
		status_label.text = "Hold both dials steady to lock this transmission."
		return
	if _cooldown_remaining > 0.0:
		return

	var result: Radio.LockResult = _radio.try_lock()
	match result:
		Radio.LockResult.HIT:
			_on_hit()
		Radio.LockResult.MISS:
			if not _faint_signal_found and _radio.matches_faint_signal():
				_faint_signal_found = true
				status_label.text = "…I thought this band was empty."
				return
			AudioManager.play_sfx("decode_fail")
			var msg: Dictionary = MessageDB.get_current()
			status_label.text = Radio.miss_feedback(msg, _radio.frequency_in_lock_range(), _radio.amplitude_in_lock_range(), true)
		Radio.LockResult.NO_TARGET:
			status_label.text = "No target set."


func _on_hit() -> void:
	var msg: Dictionary = MessageDB.get_current()
	var msg_id: String = msg.get("id", "")
	if not MessageDB.record_decode(msg_id):
		return

	Signals.message_decoded.emit(msg_id)
	AudioManager.play_sfx("decode_success")

	_cooldown_remaining = COOLDOWN_SECONDS
	lock_button.disabled = true

	# Route to the message view. The player reads the message, then
	# presses Back to return to the next unlocked signal.
	SceneRouter.go_to("message_view")


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_application_active = false
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		_application_active = true
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_window_focused = false
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_IN:
		_window_focused = true

	if (not _application_active or not _window_focused) and _radio != null:
		_radio.reset_stability()


func _on_back_pressed() -> void:
	SceneRouter.go_back()
