class_name Dawn
extends Node3D
## Turns the region's night into a gentle sunrise. Works on a copy of its environment.

const SKY_LOW := Color("ffb27a")
const SKY_TOP := Color("6f8fd8")

var _environment: Environment
var _painted: ShaderMaterial  ## The regions' own sky, which has a "dawn" setting.
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _night := {}


func setup(world: RegionWorld) -> void:
	_sun = DirectionalLight3D.new()
	_sun.light_color = Color("ffc48a")
	_sun.light_energy = 0.0
	_sun.rotation_degrees = Vector3(-14, 130, 0)
	_sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_sun.visible = false
	add_child(_sun)
	_moon = world.find_child("KeyLight", true, false) as DirectionalLight3D
	if _moon != null:
		_night["moon"] = _moon.light_energy
	for node in world.find_children("*", "WorldEnvironment", true, false):
		var holder := node as WorldEnvironment
		if holder.environment == null:
			continue
		_environment = holder.environment.duplicate() as Environment
		if _environment.sky != null:
			_environment.sky = _environment.sky.duplicate() as Sky
			_painted = _environment.sky.sky_material as ShaderMaterial
			if _painted != null:
				_painted = _painted.duplicate() as ShaderMaterial
				_environment.sky.sky_material = _painted
			_sky = _environment.sky.sky_material as ProceduralSkyMaterial
			if _sky != null:
				_sky = _sky.duplicate() as ProceduralSkyMaterial
				_environment.sky.sky_material = _sky
				for key: String in ["sky_top_color", "sky_horizon_color", "ground_horizon_color"]:
					_night[key] = _sky.get(key)
		_night["ambient"] = _environment.ambient_light_color
		_night["ambient_energy"] = _environment.ambient_light_energy
		_night["fog"] = _environment.fog_light_color
		_night["back"] = _environment.background_color
		holder.environment = _environment
		return


## 0 is night, 1 is a warm sunrise.
func set_amount(amount: float) -> void:
	amount = clampf(amount, 0.0, 1.0)
	_sun.visible = amount > 0.0
	_sun.light_energy = amount * 0.8
	if _moon != null:
		_moon.light_energy = lerpf(_night["moon"], float(_night["moon"]) * 0.35, amount)
	if _environment == null:
		return
	_environment.ambient_light_color = (_night["ambient"] as Color).lerp(Color("ffd9b8"), amount * 0.7)
	_environment.ambient_light_energy = lerpf(_night["ambient_energy"], maxf(_night["ambient_energy"], 0.9), amount)
	_environment.fog_light_color = (_night["fog"] as Color).lerp(SKY_LOW, amount * 0.8)
	_environment.background_color = (_night["back"] as Color).lerp(SKY_LOW, amount)
	if _painted != null:
		_painted.set_shader_parameter("dawn", amount)
	if _sky != null:
		_sky.sky_top_color = (_night["sky_top_color"] as Color).lerp(SKY_TOP, amount)
		_sky.sky_horizon_color = (_night["sky_horizon_color"] as Color).lerp(SKY_LOW, amount)
		_sky.ground_horizon_color = (_night["ground_horizon_color"] as Color).lerp(SKY_LOW, amount)
