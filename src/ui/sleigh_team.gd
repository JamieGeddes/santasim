class_name SleighTeam
extends Node3D
## Santa's sleigh and four reindeer for menu scenes, facing -Z. Uses simple shapes until the models exist.


func _ready() -> void:
	var sleigh := UiKit.custom_model("sleigh")
	if sleigh == null:
		sleigh = _shape(BoxMesh.new(), Vector3(1.6, 0.9, 3.0), UiKit.RED)
		sleigh.position.y = 0.6
	add_child(sleigh)
	var santa := UiKit.custom_model("santa")
	if santa == null:
		santa = _shape(CapsuleMesh.new(), Vector3(0.9, 0.8, 0.9), UiKit.RED)
	var seat := sleigh.find_child("Seat", true, false) as Node3D
	add_child(santa)
	santa.position = seat.position if seat != null else Vector3(0, 0.9, 0.2)
	UiKit.animate(santa, "idle")
	for i in 4:
		var deer := UiKit.custom_model("reindeer")
		if deer == null:
			deer = _shape(CapsuleMesh.new(), Vector3(0.6, 0.8, 0.6), Color("9a6238"))
			deer.rotation.x = PI / 2
			deer.position.y = 0.8
		add_child(deer)
		deer.position += Vector3(-0.75 if i % 2 == 0 else 0.75, 0, -3.6 - 2.5 * floorf(i / 2.0))
		UiKit.animate(deer, "gallop")


func _shape(mesh: PrimitiveMesh, amount: Vector3, colour: Color) -> MeshInstance3D:
	var made := MeshInstance3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	mesh.material = material
	made.mesh = mesh
	made.scale = amount
	return made
