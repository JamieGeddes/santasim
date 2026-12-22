class_name Globe
extends Node3D
## Toy globe for the world map. Turns to show the region being looked at, while the sleigh circles it.

const RADIUS := 10.0
const PROP_ZOOM := 1.5
const VILLAGE := "res://assets/models/village/%s.gltf"
const CITY := "res://assets/models/city/%s.gltf"
const CUSTOM := "res://assets/models/custom/%s.glb"
## Latitude and longitude in degrees, land colour, and props: path, east and north offset, turn, scale.
const SITES := {
	"village": {"at": Vector2(28, 0), "land": Color("e6eeff"), "props": [
		[VILLAGE % "building_church_blue", 0.2, 0.9, 10, 1.9], [VILLAGE % "building_home_B_red", -1.9, 0.0, 25, 1.8],
		[VILLAGE % "building_home_A_green", 1.9, -0.3, -30, 1.8], [VILLAGE % "building_home_A_yellow", 0.1, -1.7, 0, 1.7],
		[VILLAGE % "trees_A_medium", -2.9, 1.7, 0, 1.7], [VILLAGE % "trees_B_medium", 2.6, 1.7, 0, 1.7],
		[VILLAGE % "trees_A_small", -1.9, -2.2, 0, 1.7]]},
	"city": {"at": Vector2(24, 115), "land": Color("8fa3cf"), "props": [
		[CITY % "building_H_withoutBase", 0.0, 0.9, 0, 0.85], [CITY % "building_D_withoutBase", -2.0, 0.5, 0, 0.8],
		[CITY % "building_G_withoutBase", 2.0, 0.6, 0, 0.8], [CITY % "building_B_withoutBase", -1.1, -1.5, 0, 0.75],
		[CITY % "building_A_withoutBase", 1.1, -1.5, 0, 0.75], [CITY % "watertower", 3.4, -0.9, 0, 0.8],
		[CITY % "car_taxi", 0.0, -2.8, 90, 0.9]]},
	"coast": {"at": Vector2(12, 235), "land": Color("f4d490"), "props": [
		[CUSTOM % "coast_house_a", 0.2, 0.8, 10, 0.2], [CUSTOM % "coast_house_b", -1.8, 0.1, 20, 0.2],
		[CUSTOM % "coast_house_c", 1.9, -0.1, -20, 0.2], [CUSTOM % "lighthouse", 2.7, 1.9, 0, 0.17],
		[CUSTOM % "palm", -0.7, -1.4, 0, 0.3], [CUSTOM % "palm", -2.8, 1.3, 90, 0.28],
		[CUSTOM % "palm", 1.2, -1.9, 200, 0.26], [CUSTOM % "sailing_boat", 0.3, -4.7, 60, 0.26]]},
}

var _ball := Node3D.new()
var _orbit := Node3D.new()
var _turn: Tween


func _ready() -> void:
	add_child(_ball)
	_add_ball()
	for id: String in SITES:
		for prop: Array in SITES[id]["props"]:
			_add_prop(SITES[id]["at"], prop)
	add_child(_orbit)
	_orbit.rotation = Vector3(0.38, 0, -0.3)
	var team := SleighTeam.new()
	team.scale = Vector3.ONE * 0.42
	team.position = Vector3(0, 0, RADIUS + 3.4)
	team.rotation.y = -PI / 2
	_orbit.add_child(team)


func _process(delta: float) -> void:
	_orbit.rotate_object_local(Vector3.UP, delta * 0.45)


## Turns the given region to the front, instantly or with a swing.
func show_region(id: String, instant := false) -> void:
	var at: Vector2 = SITES[id]["at"]
	# Leaves the region a little above centre so its buildings stand up in profile.
	var target := Quaternion(Vector3.RIGHT, deg_to_rad(at.x - 31.0)) * Quaternion(Vector3.UP, deg_to_rad(-at.y))
	if _turn != null:
		_turn.kill()
	if instant:
		_ball.quaternion = target
		return
	_turn = create_tween()
	_turn.tween_property(_ball, "quaternion", target, 0.7).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func _direction(at: Vector2) -> Vector3:
	var latitude := deg_to_rad(at.x)
	var longitude := deg_to_rad(at.y)
	return Vector3(cos(latitude) * sin(longitude), sin(latitude), cos(latitude) * cos(longitude))


func _add_ball() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = RADIUS
	mesh.height = RADIUS * 2.0
	mesh.radial_segments = 96
	mesh.rings = 48
	var material := ShaderMaterial.new()
	material.shader = preload("res://src/ui/globe.gdshader")
	var directions := PackedVector3Array()
	var colours := PackedColorArray()
	for id: String in SITES:
		directions.append(_direction(SITES[id]["at"]))
		colours.append(SITES[id]["land"])
	material.set_shader_parameter("sites", directions)
	material.set_shader_parameter("land_colours", colours)
	mesh.material = material
	var ball := MeshInstance3D.new()
	ball.mesh = mesh
	_ball.add_child(ball)


func _add_prop(at: Vector2, prop: Array) -> void:
	var path: String = prop[0]
	var node := UiKit.model(path)
	if node == null:
		return
	if "/village/" in path:
		UiKit.winterise(node, 0.8)
	var up := _direction(at)
	var east := Vector3.UP.cross(up).normalized()
	var north := up.cross(east)
	var spot := (up * RADIUS + (east * float(prop[1]) + north * float(prop[2])) * PROP_ZOOM * 0.9).normalized()
	var side := north.cross(spot).normalized() * 1.0
	var facing := Basis(side, spot, side.cross(spot)).orthonormalized()
	var holder := Node3D.new()
	_ball.add_child(holder)
	holder.transform = Transform3D(facing * Basis(Vector3.UP, deg_to_rad(prop[3])), spot * (RADIUS - 0.04))
	holder.add_child(node)
	node.scale = Vector3.ONE * float(prop[4]) * PROP_ZOOM
