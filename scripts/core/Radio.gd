class_name Radio
extends RefCounted
## Radio.gd
##
## Pure gameplay logic for the radio console.
## No UI, no rendering, no scene dependencies — just the rules.
##
## A signal has frequency and amplitude coordinates. Each axis may use
## its own lock window so puzzle designers can teach independent alignment.

enum LockResult {
	NO_TARGET,
	MISS,
	HIT,
}

class Target:
	var freq: float
	var amp: float
	var tolerance: float
	var freq_tolerance: float
	var amp_tolerance: float

	func _init(f: float, a: float, t: float, ft: float, at: float) -> void:
		freq = f
		amp = a
		tolerance = t
		freq_tolerance = ft
		amp_tolerance = at

	func matches(f: float, a: float) -> bool:
		return absf(f - freq) <= freq_tolerance and absf(a - amp) <= amp_tolerance


var target: Target = null
var freq: float = 50.0
var amp: float = 50.0

const FAINT_SIGNAL_FREQ := 0.0
const FAINT_SIGNAL_AMP := 100.0
const FAINT_SIGNAL_TOLERANCE := 1.0


func matches_faint_signal() -> bool:
	return absf(freq - FAINT_SIGNAL_FREQ) <= FAINT_SIGNAL_TOLERANCE and absf(amp - FAINT_SIGNAL_AMP) <= FAINT_SIGNAL_TOLERANCE


static func miss_feedback(message: Dictionary) -> String:
	var hint := str(message.get("hint", "")).strip_edges()
	return hint if not hint.is_empty() else "No signal at this position."


func set_target(f: float, a: float, tolerance: float, frequency_tolerance: float = -1.0, amplitude_tolerance: float = -1.0) -> void:
	var base_tolerance := maxf(tolerance, 0.001)
	var freq_window := base_tolerance if frequency_tolerance <= 0.0 else frequency_tolerance
	var amp_window := base_tolerance if amplitude_tolerance <= 0.0 else amplitude_tolerance
	target = Target.new(f, a, base_tolerance, freq_window, amp_window)


func clear_target() -> void:
	target = null


func try_lock() -> LockResult:
	if target == null:
		return LockResult.NO_TARGET
	return LockResult.HIT if target.matches(freq, amp) else LockResult.MISS


func frequency_in_lock_range() -> bool:
	return target != null and absf(freq - target.freq) <= target.freq_tolerance


func amplitude_in_lock_range() -> bool:
	return target != null and absf(amp - target.amp) <= target.amp_tolerance


## Quality uses each axis' own window, preserving independent feedback.
func signal_quality() -> float:
	if target == null:
		return 0.0
	var freq_window := maxf(target.freq_tolerance, 0.001)
	var amp_window := maxf(target.amp_tolerance, 0.001)
	var freq_error := absf(freq - target.freq)
	var amp_error := absf(amp - target.amp)
	var nearest_freq := minf(freq_error / freq_window, 1.0)
	var nearest_amp := minf(amp_error / amp_window, 1.0)
	var nearest_distance := sqrt(pow(nearest_freq, 2.0) + pow(nearest_amp, 2.0)) / sqrt(2.0)
	if freq_error <= freq_window and amp_error <= amp_window:
		return 1.0 - 0.15 * nearest_distance
	var outside_freq := maxf(freq_error - freq_window, 0.0)
	var outside_amp := maxf(amp_error - amp_window, 0.0)
	var outside_distance := sqrt(pow(outside_freq, 2.0) + pow(outside_amp, 2.0))
	return (1.0 - 0.15 * nearest_distance) * exp(-outside_distance / (maxf(freq_window, amp_window) * 3.6))
