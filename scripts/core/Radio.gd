class_name Radio
extends RefCounted
## Radio.gd
##
## Pure gameplay logic for the radio console.
## No UI, no rendering, no scene dependencies — just the rules.
##
## A "signal" is characterized by two numbers:
##   freq: 0-100 (how far up the frequency band)
##   amp:  0-100 (how loud the signal is)
##
## A "target" is a specific (freq, amp) pair plus a tolerance window.
## The player wins a lock when their dials are within `tolerance` on
## BOTH axes.

## Result of a lock attempt.
enum LockResult {
	NO_TARGET,  ## No target has been set yet.
	MISS,       ## Dials are outside tolerance.
	HIT,        ## Dials are within tolerance.
}


## Represents one puzzle the player must solve.
class Target:
	var freq: float
	var amp: float
	var tolerance: float
	var stability_seconds: float
	var stability_progress: float = 0.0

	func _init(f: float, a: float, t: float, stability_duration: float = 0.0) -> void:
		freq = f
		amp = a
		tolerance = t
		stability_seconds = stability_duration

	## Returns true if the given dial values fall inside this target's window.
	func matches(f: float, a: float) -> bool:
		return abs(f - freq) <= tolerance and abs(a - amp) <= tolerance


## The currently-active target, or null if none set.
var target: Target = null

## Cached dial values. Caller updates these as the player drags.
var freq: float = 50.0
var amp: float = 50.0

const FAINT_SIGNAL_FREQ := 0.0
const FAINT_SIGNAL_AMP := 100.0
const FAINT_SIGNAL_TOLERANCE := 1.0


## Optional one-time discovery, independent of the campaign target.
func matches_faint_signal() -> bool:
	return absf(freq - FAINT_SIGNAL_FREQ) <= FAINT_SIGNAL_TOLERANCE and absf(amp - FAINT_SIGNAL_AMP) <= FAINT_SIGNAL_TOLERANCE


## Coarse scan reports only whether the target lies within a band around the dial.
## It deliberately does not reveal the target coordinate or inspect amplitude.
func scan_frequency_band(width: float = 20.0) -> bool:
	if target == null or not is_finite(width) or width <= 0.0 or width > 100.0:
		return false
	return absf(freq - target.freq) <= width * 0.5


## Text shown after a missed lock; legacy messages keep the original generic feedback.
## Optional receiver observations narrow the search without exposing target coordinates.
static func miss_feedback(message: Dictionary, frequency_aligned: bool = false, amplitude_aligned: bool = false, include_observation: bool = false) -> String:
	var hint := str(message.get("hint", "")).strip_edges()
	var feedback := hint if not hint.is_empty() else "No signal at this position."
	if not include_observation:
		return feedback
	var frequency_state := "IN RANGE" if frequency_aligned else "STILL SEARCHING"
	var amplitude_state := "IN RANGE" if amplitude_aligned else "STILL SEARCHING"
	return "%s\nReceiver: FREQUENCY %s; AMPLITUDE %s." % [feedback, frequency_state, amplitude_state]


## Set the current puzzle.
func set_target(f: float, a: float, tolerance: float, stability_seconds: float = 0.0) -> void:
	target = Target.new(f, a, tolerance, stability_seconds)


## Clear the current puzzle.
func clear_target() -> void:
	target = null


## A single stalled frame must not count as sustained signal stability.
## Normal 60/30 FPS frames are accepted; larger gaps reset the hold.
const MAX_STABILITY_FRAME_DELTA := 0.25


## Advance a timed lock only while both dials remain inside the lock window.
## Pausing, invalid deltas, and long frame gaps never contribute progress.
func advance_stability(delta: float, paused: bool = false) -> bool:
	if target == null:
		return false
	if not is_finite(target.stability_seconds) or target.stability_seconds <= 0.0:
		reset_stability()
		return false
	if paused or not is_finite(delta) or delta <= 0.0 or delta > MAX_STABILITY_FRAME_DELTA:
		reset_stability()
		return false
	if not target.matches(freq, amp):
		reset_stability()
		return false
	target.stability_progress = minf(target.stability_progress + delta, target.stability_seconds)
	return target.stability_progress >= target.stability_seconds


func get_stability_progress() -> float:
	if target == null or not is_finite(target.stability_seconds) or target.stability_seconds <= 0.0:
		return 0.0
	return clampf(target.stability_progress / target.stability_seconds, 0.0, 1.0)


func reset_stability() -> void:
	if target != null:
		target.stability_progress = 0.0


## Attempt a lock with the current dial values.
func try_lock() -> LockResult:
	if target == null:
		return LockResult.NO_TARGET
	if target.matches(freq, amp):
		return LockResult.HIT
	return LockResult.MISS


## Reports coarse per-axis alignment without exposing the hidden target values.
func frequency_in_lock_range() -> bool:
	return target != null and absf(freq - target.freq) <= maxf(target.tolerance, 0.0)


func amplitude_in_lock_range() -> bool:
	return target != null and absf(amp - target.amp) <= maxf(target.tolerance, 0.0)

## Feedback reflects both axes instead of flattening the less-misaligned dial.
## Exact target gives 1.0; the lock boundary remains continuous and readable.
func signal_quality() -> float:
	if target == null:
		return 0.0
	var tolerance := maxf(target.tolerance, 0.001)
	var freq_error := absf(freq - target.freq)
	var amp_error := absf(amp - target.amp)
	var within_window := freq_error <= tolerance and amp_error <= tolerance
	var nearest_freq_error := minf(freq_error, tolerance)
	var nearest_amp_error := minf(amp_error, tolerance)
	var nearest_distance := sqrt(pow(nearest_freq_error / tolerance, 2.0)
		+ pow(nearest_amp_error / tolerance, 2.0)) / sqrt(2.0)
	if within_window:
		return 1.0 - 0.15 * nearest_distance
	var outside_freq := maxf(freq_error - tolerance, 0.0)
	var outside_amp := maxf(amp_error - tolerance, 0.0)
	var outside_distance := sqrt(pow(outside_freq, 2.0) + pow(outside_amp, 2.0))
	return (1.0 - 0.15 * nearest_distance) * exp(-outside_distance / (tolerance * 3.6))
