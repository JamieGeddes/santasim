class_name HowToPlayPanel
extends OverlayPanel
## The three parts of a delivery night, each with its controls.

const SECTIONS := [
	["1. Load", "Pack the presents on the list onto the sleigh.",
		[["move", "Walk"], ["primary", "Pick up or place"], ["secondary", "Throw"]]],
	["2. Fly", "Follow the light beams and land on the rooftops.",
		[["move", "Steer"], ["boost", "Speed up"], ["brake", "Slow down"], ["primary", "Land"]]],
	["3. Drop", "Choose the right present and time your drop.",
		[["cycle_prev", "Previous present"], ["cycle_next", "Next present"], ["primary", "Drop"]]],
]


func _build() -> void:
	var title := UiKit.label("How to Play", 68, UiKit.GOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.add_child(title)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	body.add_child(columns)
	for section: Array in SECTIONS:
		columns.add_child(_card(section))
	var pause := PromptLabel.new()
	pause.setup("pause", "Take a cocoa break at any time")
	pause.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_child(pause)
	var done := UiKit.button("Got it!", close, 360)
	done.size_flags_horizontal = SIZE_SHRINK_CENTER
	body.add_child(done)
	first_focus = done


func _card(section: Array) -> Control:
	var card := PanelContainer.new()
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2a408f")
	box.set_corner_radius_all(32)
	box.set_content_margin_all(30)
	card.add_theme_stylebox_override("panel", box)
	card.custom_minimum_size = Vector2(500, 0)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 20)
	card.add_child(column)
	column.add_child(UiKit.label(section[0], 52, UiKit.GOLD))
	var words := UiKit.label(section[1], 32)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size.y = 92
	column.add_child(words)
	for pair: Array in section[2]:
		var prompt := PromptLabel.new()
		prompt.glyph_size = 64
		prompt.setup(pair[0], pair[1])
		column.add_child(prompt)
	return card
