extends Node3D

@onready var camera_rig: Node3D = $CameraRig
@onready var camera: Camera3D = $CameraRig/Camera3D
@onready var sun_light: DirectionalLight3D = $SunLight
@onready var world_root: Node3D = $WorldRoot
@onready var hud: CanvasLayer = $HUD

var _building_nodes: Dictionary = {}
var _cars: Array[Dictionary] = []

var _orbit_yaw: float = 0.68
var _orbit_pitch: float = -0.62
var _zoom_dist: float = 21.0
var _dragging: bool = false
var _drag_moved: float = 0.0
var _last_pointer: Vector2 = Vector2.ZERO
var _time: float = 0.0


func _ready() -> void:
	_build_city_island()
	_spawn_buildings()
	_spawn_traffic()
	_update_camera_transform()

	GameManager.building_updated.connect(_on_building_updated)


func _process(delta: float) -> void:
	_time += delta
	# Subtle golden-hour sun breathing
	sun_light.rotation_degrees.y = -32.0 + sin(_time * 0.04) * 18.0

	# Animate loop-road traffic cars
	for car_info in _cars:
		var node: Node3D = car_info["node"]
		var angle: float = float(car_info["angle"]) + float(car_info["speed"]) * delta
		car_info["angle"] = angle
		var rx: float = car_info["rx"]
		var rz: float = car_info["rz"]
		var next_pos := Vector3(cos(angle) * rx, 0.28, sin(angle) * rz)
		node.look_at(next_pos, Vector3.UP)
		node.position = next_pos


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_zoom_dist = clampf(_zoom_dist - 1.4, 12.0, 32.0)
			_update_camera_transform()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_zoom_dist = clampf(_zoom_dist + 1.4, 12.0, 32.0)
			_update_camera_transform()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_dragging = true
				_drag_moved = 0.0
				_last_pointer = mb.position
			else:
				if _dragging and _drag_moved < 14.0:
					_try_raycast_tap(mb.position)
				_dragging = false

	elif event is InputEventMouseMotion and _dragging:
		var mm := event as InputEventMouseMotion
		var delta := mm.position - _last_pointer
		_last_pointer = mm.position
		_drag_moved += delta.length()
		_orbit_yaw -= delta.x * 0.006
		_orbit_pitch = clampf(_orbit_pitch - delta.y * 0.004, -1.15, -0.28)
		_update_camera_transform()


func _update_camera_transform() -> void:
	camera_rig.rotation = Vector3(_orbit_pitch, _orbit_yaw, 0.0)
	camera.position = Vector3(0.0, 0.0, _zoom_dist)


func _try_raycast_tap(screen_pos: Vector2) -> void:
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 120.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result.is_empty():
		return
	var collider: Object = result.get("collider")
	if collider and collider.has_meta("building_id"):
		var id := str(collider.get_meta("building_id"))
		var b_node: Building3D = _building_nodes.get(id)
		var gained := GameManager.tap_building(id)
		if b_node:
			b_node.play_bounce(1.1)
			if gained > 0.0:
				b_node.emit_burst()
				var screen_pt := camera.unproject_position(b_node.get_popup_world_pos())
				if hud and hud.has_method("spawn_floating_text"):
					hud.spawn_floating_text(screen_pt, "+%s" % GameManager.format_cash(gained))


func _on_building_updated(id: String, level: int, unlocked: bool) -> void:
	var node: Building3D = _building_nodes.get(id)
	if node:
		node.apply_state(level, unlocked, true)


func _build_city_island() -> void:
	# Main island slab
	var island := MeshInstance3D.new()
	var island_mesh := BoxMesh.new()
	island_mesh.size = Vector3(22.0, 2.2, 20.0)
	island.mesh = island_mesh
	island.position.y = -1.1
	var island_mat := StandardMaterial3D.new()
	island_mat.albedo_color = Color(0.18, 0.42, 0.28)
	island_mat.roughness = 0.92
	island.material_override = island_mat
	world_root.add_child(island)

	# Stylized ocean plane
	var water := MeshInstance3D.new()
	var water_mesh := PlaneMesh.new()
	water_mesh.size = Vector2(220.0, 220.0)
	water.mesh = water_mesh
	water.position.y = -1.65
	var water_mat := StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.06, 0.22, 0.36)
	water_mat.roughness = 0.14
	water_mat.metallic = 0.55
	water.material_override = water_mat
	world_root.add_child(water)

	# Central avenue asphalt cross
	var road_mat := StandardMaterial3D.new()
	road_mat.albedo_color = Color(0.13, 0.14, 0.17)
	road_mat.roughness = 0.85

	var road_x := MeshInstance3D.new()
	var rx_mesh := BoxMesh.new()
	rx_mesh.size = Vector3(20.5, 0.06, 2.4)
	road_x.mesh = rx_mesh
	road_x.position = Vector3(0.0, 0.02, 0.5)
	road_x.material_override = road_mat
	world_root.add_child(road_x)

	var road_z := MeshInstance3D.new()
	var rz_mesh := BoxMesh.new()
	rz_mesh.size = Vector3(2.4, 0.06, 18.5)
	road_z.mesh = rz_mesh
	road_z.position = Vector3(0.0, 0.02, 0.0)
	road_z.material_override = road_mat
	world_root.add_child(road_z)

	# Decorative low-poly trees around perimeter
	var tree_positions := [
		Vector3(-9.2, 0.0, -7.8), Vector3(-7.6, 0.0, -8.2), Vector3(8.5, 0.0, -7.4),
		Vector3(9.4, 0.0, 7.2), Vector3(-9.0, 0.0, 7.8), Vector3(-6.8, 0.0, 8.2),
		Vector3(0.8, 0.0, 8.1), Vector3(-9.6, 0.0, 0.6), Vector3(9.6, 0.0, 1.4),
	]
	for p in tree_positions:
		_add_tree(p)


func _add_tree(pos: Vector3) -> void:
	var tree := Node3D.new()
	tree.position = pos

	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.14
	trunk_mesh.bottom_radius = 0.2
	trunk_mesh.height = 1.0
	trunk.mesh = trunk_mesh
	trunk.position.y = 0.5
	var t_mat := StandardMaterial3D.new()
	t_mat.albedo_color = Color(0.32, 0.2, 0.12)
	trunk.material_override = t_mat
	tree.add_child(trunk)

	var crown := MeshInstance3D.new()
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 0.72
	crown_mesh.height = 1.35
	crown.mesh = crown_mesh
	crown.position.y = 1.45
	var c_mat := StandardMaterial3D.new()
	c_mat.albedo_color = Color(0.18, 0.58, 0.34)
	c_mat.roughness = 0.8
	crown.material_override = c_mat
	tree.add_child(crown)

	world_root.add_child(tree)


func _spawn_buildings() -> void:
	for b_data in GameManager.buildings:
		var node := Building3D.new()
		world_root.add_child(node)
		node.setup(b_data)
		_building_nodes[str(b_data["id"])] = node


func _spawn_traffic() -> void:
	var colors := [Color(0.95, 0.32, 0.28), Color(0.98, 0.82, 0.2), Color(0.3, 0.72, 1.0), Color(0.96, 0.96, 0.96)]
	for i in range(4):
		var car := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.55, 0.36, 1.05)
		car.mesh = mesh
		var mat := StandardMaterial3D.new()
		mat.albedo_color = colors[i]
		mat.metallic = 0.6
		mat.roughness = 0.22
		car.material_override = mat
		world_root.add_child(car)
		_cars.append({
			"node": car,
			"angle": float(i) * (TAU / 4.0),
			"speed": 0.48 + float(i % 2) * 0.14,
			"rx": 8.6,
			"rz": 7.4,
		})
