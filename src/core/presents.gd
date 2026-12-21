class_name Presents
extends RefCounted
## Four present kinds, told apart by shape and icon as well as colour.

enum Kind { BOX, TEDDY, ROCKET, BALL }

const NAMES := ["Gift Box", "Teddy", "Rocket", "Ball"]
const COLOURS := [Color("e8413c"), Color("f0a531"), Color("3f8cff"), Color("41b85c")]
const MODELS := [
	"res://assets/models/custom/present_box.glb",
	"res://assets/models/custom/present_teddy.glb",
	"res://assets/models/custom/present_rocket.glb",
	"res://assets/models/custom/present_ball.glb",
]
