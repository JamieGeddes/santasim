class_name RegionCard
extends ChoiceButton
## One place on the world map: name, best stars, or a lock and how many stars it needs.

const BLURBS := {
	"village": "Snowy roofs and cosy chimneys",
	"city": "Tall towers and twinkling streets",
	"coast": "Palm trees and a warm sea breeze",
}

var region_id := ""
var locked := false


func _init(id: String) -> void:
	super(540, 236)
	region_id = id
	locked = not Game.is_unlocked(id)
	column.add_theme_constant_override("separation", 10)
	add_text(Game.REGIONS[id]["name"], 50, true)
	if not locked:
		add_text(BLURBS.get(id, ""), 32, true)
		var stars := StarIcon.row(int(Game.best_stars.get(id, 0)), 68)
		stars.alignment = BoxContainer.ALIGNMENT_CENTER
		column.add_child(stars)
		return
	var needed := int(Game.REGIONS[id]["stars_needed"])
	var missing := needed - Game.total_stars()
	add_text("%d more %s to open" % [missing, "star" if missing == 1 else "stars"], 32, true)
	var line := HBoxContainer.new()
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.mouse_filter = MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 18)
	column.add_child(line)
	line.add_child(LockIcon.new())
	var count := UiKit.label("%d / %d" % [Game.total_stars(), needed], 46)
	_labels.append(count)
	line.add_child(count)
	line.add_child(StarIcon.create(56, true))
