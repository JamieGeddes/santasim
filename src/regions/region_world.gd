class_name RegionWorld
extends Node3D
## Root of every region scene. Required child: Marker3D "SleighSpawn" (-Z is the start heading).

@export var region_id := ""
@export var flight_radius := 260.0  ## Soft boundary; flight steers the sleigh back inside.
@export var min_altitude := 4.0
@export var max_altitude := 110.0
@export var wind_direction := Vector3(1, 0, 0.3)

@onready var sleigh_spawn: Marker3D = $SleighSpawn


func houses() -> Array[DeliveryHouse]:
	var found: Array[DeliveryHouse] = []
	for node in find_children("*", "Node3D", true, false):
		if node is DeliveryHouse:
			found.append(node)
	return found


## Picks one well-spread house per order and returns the targets.
func assign_orders(orders: Array[int]) -> Array[DeliveryHouse]:
	var pool := houses()
	var chosen: Array[DeliveryHouse] = []
	pool.shuffle()
	for kind in orders:
		if pool.is_empty():
			push_error("%s has too few delivery houses" % region_id)
			break
		var best := pool[0]
		var best_gap := -1.0
		for house in pool:
			var gap := INF
			for other in chosen:
				gap = minf(gap, house.global_position.distance_to(other.global_position))
			if gap > best_gap:
				best_gap = gap
				best = house
		best.wanted = kind
		chosen.append(best)
		pool.erase(best)
	return chosen
