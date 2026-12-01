extends Control
## Show the last decoded transmission; animation is optional and skippable.
const CHARACTERS_PER_SECOND := 55.0

@onready var title_label: Label = $VBox/TitleLabel
@onready var body_label: Label = $VBox/BodyScroll/BodyLabel
@onready var back_button: Button = $VBox/BackButton
@onready var reveal_button: Button = $VBox/RevealButton
var _reveal: Tween


func _ready() -> void:
	back_button.pressed.connect(_on_back_pressed)
	reveal_button.pressed.connect(reveal_all)
	body_label.add_theme_font_size_override("font_size", 26 if AudioManager.large_reading_text else 20)
	title_label.add_theme_font_size_override("font_size", 34 if AudioManager.large_reading_text else 28)
	_display_current_message()


func _display_current_message() -> void:
	reveal_all()
	var msg: Dictionary = MessageDB.get_last_decoded()
	if msg.is_empty():
		title_label.text = "No message"
		body_label.text = "No signal is currently being decoded."
		return
	title_label.text = msg.get("title", "Untitled")
	body_label.text = msg.get("body", "")
	var character_count := body_label.get_total_character_count()
	if character_count == 0 or AudioManager.reduced_motion:
		return
	body_label.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	body_label.visible_characters = 0
	reveal_button.disabled = false
	_reveal = create_tween()
	_reveal.tween_property(body_label, "visible_characters", character_count, character_count / CHARACTERS_PER_SECOND)
	_reveal.finished.connect(_on_reveal_finished)


func reveal_all() -> void:
	if _reveal != null and _reveal.is_valid():
		_reveal.kill()
	_reveal = null
	body_label.visible_characters = -1
	reveal_button.disabled = true


func _on_reveal_finished() -> void:
	_reveal = null
	body_label.visible_characters = -1
	reveal_button.disabled = true


func _on_back_pressed() -> void:
	SceneRouter.go_back()
