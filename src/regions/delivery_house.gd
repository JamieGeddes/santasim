class_name DeliveryHouse
extends Node3D
## A house Santa can deliver to. Region scenes place these; flight and delivery read them.
## Required children: Marker3D "LandingAnchor" (where the sleigh parks, -Z is its heading)
## and Marker3D "ChimneyTop" (centre of the chimney opening).

signal completed(house: DeliveryHouse)

var wanted := -1  ## Presents.Kind, or -1 when the house is not a target this run.
var is_done := false

@onready var landing_anchor: Marker3D = $LandingAnchor
@onready var chimney_top: Marker3D = $ChimneyTop


func is_target() -> bool:
	return wanted >= 0 and not is_done


func complete() -> void:
	if is_done:
		return
	is_done = true
	completed.emit(self)
