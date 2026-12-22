class_name DepotStation
extends Node3D
## One conveyor, its labelled pile and the supply of presents for a single kind.

const SLOTS: Array[Vector3] = [
	Vector3(-0.5, 0.12, -0.42), Vector3(0.5, 0.12, -0.42), Vector3(-0.5, 0.12, 0.42),
	Vector3(0.5, 0.12, 0.42), Vector3(0, 0.62, 0),
]
const BELT_SPEED := 1.6
const BELT_HEIGHT := 0.8
const TILE := 2.0  ## Length of one conveyor model.
const RIB_GAP := 0.25

var kind := 0
var _slots: Array[PresentItem] = [null, null, null, null, null]
var _riding: Array[PresentItem] = []
var _wait := 0.0
var _items: Node3D
var _count: Label3D
var _sign: Node3D
var _clock := 0.0
var _ribs: Array[Node3D] = []
var _rib_start := 0.0


func setup(of_kind: int, items: Node3D) -> void:
	kind = of_kind
	_items = items
	_clock = kind * 1.3
	_build()
	for i in SLOTS.size():
		var item := _spawn()
		item.global_position = global_position + SLOTS[i]
		_settle(item, i)


func show_remaining(remaining: int) -> void:
	_count.text = "Need %d" % remaining if remaining > 0 else "Done!"
	_count.modulate = UiKit.CREAM if remaining > 0 else Color("8df0a2")


## Called when a present leaves the pile for any reason.
func forget(item: PresentItem) -> void:
	if item.slot >= 0:
		_slots[item.slot] = null
		var top := _slots[4]
		if item.slot != 4 and top != null and top.state == PresentItem.State.PILE:
			_slots[4] = null
			_hop(top, item.slot, 0.25)
	item.station = null
	item.slot = -1


func _spawn() -> PresentItem:
	var item := PresentItem.create(kind)
	_items.add_child(item)
	item.rotation.y = randf_range(-0.4, 0.4)
	return item


func _settle(item: PresentItem, index: int) -> void:
	item.state = PresentItem.State.PILE
	item.station = self
	item.slot = index
	_slots[index] = item


func _hop(item: PresentItem, index: int, height: float) -> void:
	_slots[index] = item
	item.station = self
	item.slot = index
	var target := global_position + SLOTS[index]
	item.fly(func() -> Vector3: return target, 0.35, height, func() -> void:
		item.state = PresentItem.State.PILE
		item.squash())


func _physics_process(delta: float) -> void:
	_clock += delta
	for ribs in _ribs:
		ribs.position.z = _rib_start - fmod(_clock * BELT_SPEED, RIB_GAP)
	_sign.position.y = 2.75 + sin(_clock * 1.8) * 0.08
	_sign.rotation.y = sin(_clock * 0.7) * 0.6
	var stock := _riding.size()
	for item in _slots:
		stock += int(item != null)
	_wait -= delta
	if stock < SLOTS.size() and _wait <= 0.0:
		_wait = 1.1
		var item := _spawn()
		item.state = PresentItem.State.BELT
		item.position = Vector3(position.x, BELT_HEIGHT, DepotLayout.BAY_FRONT - 0.6)
		_riding.append(item)
	for item: PresentItem in _riding.duplicate():
		item.position.z += BELT_SPEED * delta
		if item.position.z < DepotLayout.BELT_END - 0.25:
			continue
		var free_slot := _slots.find(null)
		if free_slot < 0:
			item.position.z = DepotLayout.BELT_END - 0.25
			continue
		_riding.erase(item)
		_hop(item, free_slot, 0.7)


func _build() -> void:
	var colour: Color = Presents.COLOURS[kind]
	var wood := DepotModels.material(Color("7d4f30"))
	var snow := DepotModels.material(Color("eef4ff"))
	DepotModels.part(self, DepotModels.box(Vector3(2.4, 0.12, 2.1)), wood, Vector3(0, 0.06, 0))
	for side in [-1.0, 1.0]:
		DepotModels.part(self, DepotModels.box(Vector3(0.12, 0.2, 2.2)), DepotModels.material(colour, 0.25), Vector3(1.22 * side, 0.1, 0))
	DepotModels.part(self, DepotModels.box(Vector3(2.55, 0.2, 0.12)), DepotModels.material(colour, 0.25), Vector3(0, 0.1, 1.08))
	_build_belt()
	for side in [-1.0, 1.0]:
		DepotModels.part(self, DepotModels.cone(0.07, 0.07, 2.2), wood, Vector3(1.15 * side, 1.1, -1.25))
	DepotModels.part(self, DepotModels.box(Vector3(2.7, 0.95, 0.12)), DepotModels.material(colour.darkened(0.25)), Vector3(0, 1.75, -1.25))
	DepotModels.part(self, DepotModels.box(Vector3(2.85, 0.12, 0.26)), snow, Vector3(0, 2.27, -1.25))
	_label(Presents.NAMES[kind], 84, Vector3(0, 1.98, -1.17))
	_count = _label("", 100, Vector3(0, 1.55, -1.17))
	_sign = DepotModels.present(kind)
	_sign.position = Vector3(0, 2.75, -1.25)
	_sign.scale = Vector3.ONE * 1.7
	add_child(_sign)


## Conveyor models end to end, turned to travel out of the workshop towards the pile.
func _build_belt() -> void:
	var tiles := ceili((DepotLayout.BELT_END - DepotLayout.BAY_FRONT + 0.6) / TILE)
	var length := tiles * TILE
	var middle := DepotLayout.BELT_END - length * 0.5 - position.z
	for i in tiles:
		var tile := DepotModels.make("conveyor")
		tile.rotation.y = PI
		tile.position.z = DepotLayout.BELT_END - (i + 0.5) * TILE - position.z
		add_child(tile)
		var ribs := tile.find_child("BeltRibs", true, false) as Node3D
		if ribs != null:
			_ribs.append(ribs)
			_rib_start = ribs.position.z
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var hull := BoxShape3D.new()
	hull.size = Vector3(1.4, 2.0, length + 0.4)
	shape.shape = hull
	shape.position = Vector3(0, 1, middle)
	body.add_child(shape)
	add_child(body)


func _label(text: String, size: int, at: Vector3) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = size
	label.pixel_size = 0.0046
	label.outline_size = 20
	label.modulate = UiKit.CREAM
	label.outline_modulate = UiKit.NIGHT
	label.position = at
	add_child(label)
	return label
