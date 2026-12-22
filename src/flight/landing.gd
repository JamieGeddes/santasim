class_name Landing
extends RefCounted
## Rules and path for the assisted landing, free of nodes so they can be tested.

const PRESS_SCALE := 1.35  ## Pressing the button works from a little further out.


## Below this speed the sleigh lands by itself. With full assist that includes cruising.
static func auto_speed(assist: float) -> float:
	return lerpf(3.5, 25.0, assist)


static func press_speed(assist: float) -> float:
	return lerpf(11.0, 45.0, assist)


static func can_land(offset: Vector3, speed: float, pressed: bool, radius: float, assist: float) -> bool:
	var reach := radius * (PRESS_SCALE if pressed else 1.0)
	if Vector2(offset.x, offset.z).length() > reach or absf(offset.y) > reach * 1.2:
		return false
	return speed <= (press_speed(assist) if pressed else auto_speed(assist))


## How strongly the sleigh steers itself to a nearby house, 0..1.
static func guidance(distance: float, radius: float, assist: float) -> float:
	var reach := radius * lerpf(1.6, 4.0, assist)
	return assist * clampf(1.6 * (1.0 - distance / reach), 0.0, 1.0)


static func duration(distance: float, speed: float, assist: float) -> float:
	return clampf(distance / clampf(speed, 7.0, 13.0), 1.1, lerpf(2.2, 2.8, assist))


## Smooth curve that starts at the current velocity, clears the roof edge and settles from above.
static func path(from: Vector3, start_velocity: Vector3, to: Transform3D, seconds: float, t: float) -> Vector3:
	var forward := -to.basis.z.normalized()
	var arrive := (forward * 3.0 + Vector3.DOWN * 2.5) * seconds
	var point := _hermite(from, start_velocity.limit_length(14.0) * seconds, to.origin, arrive, t)
	var hump := maxf(to.origin.y + 3.0 - from.y, 0.0)
	point.y += hump * sin(PI * minf(t * 1.25, 1.0)) * 0.8
	return point


static func _hermite(a: Vector3, da: Vector3, b: Vector3, db: Vector3, t: float) -> Vector3:
	var t2 := t * t
	var t3 := t2 * t
	return a * (2.0 * t3 - 3.0 * t2 + 1.0) + da * (t3 - 2.0 * t2 + t) \
		+ b * (3.0 * t2 - 2.0 * t3) + db * (t3 - t2)
