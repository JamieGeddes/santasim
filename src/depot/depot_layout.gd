class_name DepotLayout
extends RefCounted
## Where everything stands in the yard. The camera looks north (-Z) at the workshop.

const HALF_WIDTH := 13.0
const NORTH := -5.2
const SOUTH := 8.6
const CENTRE := Vector3(0, 0, 1.6)
const PILES: Array[Vector3] = [
	Vector3(-8.7, 0, -3.6), Vector3(-2.9, 0, -3.6), Vector3(2.9, 0, -3.6), Vector3(8.7, 0, -3.6),
]
const BAY_FRONT := -11.0
const BELT_END := -5.3
const DOOR := Vector3(0, 0, -11.4)
const DOOR_FRONT := Vector3(0, 0, -1.6)
const SLEIGH := Vector3(-3.6, 0, 6.2)
const ICE: Array[Vector3] = [  # x, z, radius
	Vector3(-6.2, 0.9, 2.1), Vector3(4.9, 1.0, 2.4), Vector3(10.0, 4.6, 1.9), Vector3(-0.4, 2.4, 1.6),
]
const SNOWBALL_LANES: Array[float] = [-0.6, 1.2, 3.0]


## A direction to nudge a loose present that has come down somewhere Santa cannot reach.
static func push_out(at: Vector3) -> Vector3:
	if at.z > SLEIGH.z - 1.5:
		return Vector3.FORWARD
	if at.z < NORTH + 0.6:
		return Vector3.BACK
	if absf(at.x) > HALF_WIDTH - 0.8:
		return Vector3(-signf(at.x), 0, 0)
	return Vector3.ZERO


static func on_ice(at: Vector3, patches: int) -> bool:
	for i in mini(patches, ICE.size()):
		if Vector2(at.x - ICE[i].x, at.z - ICE[i].y).length() < ICE[i].z:
			return true
	return false


## Height of the snow, flat in the yard with drifts beyond. Matches snow_ground.gdshader.
static func ground_height(x: float, z: float) -> float:
	var away := smoothstep(17.0, 42.0, Vector2(x * 0.85, z + 1.0).length())
	return away * (3.0 + 1.6 * sin(x * 0.13 + 1.0) + 1.4 * cos(z * 0.17) + 0.8 * sin((x + z) * 0.31))
