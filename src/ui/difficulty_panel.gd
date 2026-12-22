class_name DifficultyPanel
extends OverlayPanel
## Picks how tricky the night should be, then reports the choice.

signal chosen(level: Tuning.Level)

const BLURBS := [
	"%d houses, no rush, and lots of help with landing.",
	"%d houses and a friendly clock. Match each present!",
	"%d houses, strong winds and fragile presents.",
]

var _title := UiKit.label("", 60, UiKit.GOLD)
var _choices: Array[ChoiceButton] = []


func _build() -> void:
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(_title)
	for level: int in Tuning.TABLE:
		var choice := ChoiceButton.new(1000, 144)
		choice.add_text(Tuning.NAMES[level], 50)
		choice.add_text(BLURBS[level] % Tuning.TABLE[level]["house_count"], 34)
		choice.pressed.connect(func() -> void:
			Audio.play("ui_accept")
			chosen.emit(level as Tuning.Level))
		body.add_child(choice)
		_choices.append(choice)


func open_for(place: String) -> void:
	_title.text = "%s: how tricky tonight?" % place
	first_focus = _choices[Game.difficulty]
	open()
