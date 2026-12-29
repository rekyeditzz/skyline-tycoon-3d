extends Node3D
class_name Building3D

var building_id: String = ""
var accent_color: Color = Color(0.26, 0.62, 1.0)
var base_color: Color = Color(0.2, 0.24, 0.3)
var max_tiers: int = 5
var is_unlocked: bool = false
var current_level: int = 0

var _visual_root: Node3D
var _locked_site: Node3D
var _tower_root: Node3D
var _beacon_mesh: MeshInstance3D
var _particles: GPUParticles3D
var _hit_area: StaticBody3D
var _tier_nodes: Array[Node3D] = []
var _bounce_tween: Tween
var _pulse_time: float = 0.0


func setup(data: Dictionary) -> void:
	building_id = str(data["id"])
	accent_color = data["accent"]
	base_color = data["base_color"]
	max_tiers = int(data["max_tiers"])
	is_unlocked = bool(data["unlocked"])
	current_level = int(data["level"])
	position = data["pos"]
	_build_geometry()
	_build_particles()
	_build_hitbox()
	apply_state(current_level, is_unlocked, false)


func _process(delta: float) -> void:
	_pulse_time += delta
	if _beacon_mesh and _locked_site.visible:
		_beacon_mesh.position.y = 1.6 + sin(_pulse_time * 3.0) * 0.22
		_beacon_mesh.rotation.y += delta * 1.4


func _build_geometry() -> void:
	_visual_root = Node3D.new()
	add_child(_visual_root)

	# Concrete plot pad
	var pad := MeshInstance3D.new()
	var pad_mesh := BoxMesh.new()
	pad_mesh.size = Vector3(3.2, 0.22, 3.2)
	pad.mesh = pad_mesh
	pad.position.y = 0.11
	var pad_mat := StandardMaterial3D.new()
	pad_mat.albedo_color = Color(0.19, 0.22, 0.27)
	pad_mat.roughness = 0.85
	pad.material_override = pad_mat
	_visual_root.add_child(pad)

	# Accent border rim
	var rim := MeshInstance3D.new()
	var rim_mesh := BoxMesh.new()
	rim_mesh.size = Vector3(3.38, 0.08, 3.38)
	rim.mesh = rim_mesh
	rim.position.y = 0.04
	var rim_mat := StandardMaterial3D.new()
	rim_mat.albedo_color = accent_color
	rim_mat.emission_enabled = true
	rim_mat.emission = accent_color
	rim_mat.emission_energy_multiplier = 0.7
	rim.material_override = rim_mat
	_visual_root.add_child(rim)

	# Locked construction site visual
	_locked_site = Node3D.new()
	_visual_root.add_child(_locked_site)

	var mound := MeshInstance3D.new()
	var mound_mesh := BoxMesh.new()
	mound_mesh.size = Vector3(2.4, 0.18, 2.4)
	mound.mesh = mound_mesh
	mound.position.y = 0.3
	var mound_mat := StandardMaterial3D.new()
	mound_mat.albedo_color = Color(0.38, 0.31, 0.24)
	mound_mat.roughness = 1.0
	mound.material_override = mound_mat
	_locked_site.add_child(mound)

	_beacon_mesh = MeshInstance3D.new()
	var diamond := OctahedronMesh.new() if ClassDB.class_exists("OctahedronMesh") else SphereMesh.new()
	if diamond is SphereMesh:
		diamond.radius = 0.38
		diamond.height = 0.76
	_beacon_mesh.mesh = diamond
	_beacon_mesh.position.y = 1.6
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.albedo_color = accent_color
	beacon_mat.emission_enabled = true
	beacon_mat.emission = accent_color
	beacon_mat.emission_energy_multiplier = 2.4
	_beacon_mesh.material_override = beacon_mat
	_locked_site.add_child(_beacon_mesh)

	# Unlocked multi-tier building root
	_tower_root = Node3D.new()
	_visual_root.add_child(_tower_root)

	var base_mat := StandardMaterial3D.new()
	base_mat.albedo_color = base_color
	base_mat.metallic = 0.35
	base_mat.roughness = 0.28

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = accent_color.lerp(Color(0.95, 0.98, 1.0), 0.35)
	glass_mat.emission_enabled = true
	glass_mat.emission = accent_color
	glass_mat.emission_energy_multiplier = 1.35
	glass_mat.roughness = 0.12
	glass_mat.metallic = 0.8

	for t in range(max_tiers):
		var tier := Node3D.new()
		var w := lerpf(2.35, 1.35, float(t) / float(max(max_tiers - 1, 1)))
		var h := 0.95 if t == 0 else 0.72
		var y_base := 0.22 + (0.95 if t > 0 else 0.0) + maxf(0.0, float(t - 1)) * 0.72

		var body := MeshInstance3D.new()
		var body_mesh := BoxMesh.new()
		body_mesh.size = Vector3(w, h, w)
		body.mesh = body_mesh
		body.position.y = y_base + h * 0.5
		body.material_override = base_mat
		tier.add_child(body)

		# Glowing window band
		var win := MeshInstance3D.new()
		var win_mesh := BoxMesh.new()
		win_mesh.size = Vector3(w + 0.05, h * 0.36, w + 0.05)
		win.mesh = win_mesh
		win.position.y = y_base + h * 0.56
		win.material_override = glass_mat
		tier.add_child(win)

		# Rooftop trim on top tier
		if t == max_tiers - 1:
			var crown := MeshInstance3D.new()
			var crown_mesh := CylinderMesh.new()
			crown_mesh.top_radius = 0.12
			crown_mesh.bottom_radius = 0.45
			crown_mesh.height = 0.9
			crown.mesh = crown_mesh
			crown.position.y = y_base + h + 0.45
			crown.material_override = glass_mat
			tier.add_child(crown)

		_tower_root.add_child(tier)
		_tier_nodes.append(tier)


func _build_particles() -> void:
	_particles = GPUParticles3D.new()
	_particles.emitting = false
	_particles.one_shot = true
	_particles.amount = 18
	_particles.lifetime = 0.75
	_particles.explosiveness = 0.9
	_particles.position = Vector3(0.0, 2.2, 0.0)

	var pmat := ParticleProcessMaterial.new()
	pmat.direction = Vector3(0.0, 1.0, 0.0)
	pmat.spread = 52.0
	pmat.initial_velocity_min = 3.2
	pmat.initial_velocity_max = 6.0
	pmat.gravity = Vector3(0.0, -9.8, 0.0)
	pmat.scale_min = 0.7
	pmat.scale_max = 1.25
	pmat.color = Color(1.0, 0.86, 0.25)
	_particles.process_material = pmat

	var draw_pass := SphereMesh.new()
	draw_pass.radius = 0.12
	draw_pass.height = 0.24
	var mesh_mat := StandardMaterial3D.new()
	mesh_mat.albedo_color = Color(1.0, 0.86, 0.25)
	mesh_mat.emission_enabled = true
	mesh_mat.emission = Color(1.0, 0.78, 0.18)
	mesh_mat.emission_energy_multiplier = 2.0
	draw_pass.material = mesh_mat
	_particles.draw_pass_1 = draw_pass
	add_child(_particles)


func _build_hitbox() -> void:
	_hit_area = StaticBody3D.new()
	_hit_area.set_meta("building_id", building_id)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.2, 4.8, 3.2)
	col.shape = shape
	col.position.y = 2.4
	_hit_area.add_child(col)
	add_child(_hit_area)


func apply_state(level: int, unlocked: bool, animate: bool) -> void:
	current_level = level
	is_unlocked = unlocked
	_locked_site.visible = not unlocked
	_tower_root.visible = unlocked

	if unlocked:
		var visible_tiers := clampi(1 + floori(float(level) / 4.0), 1, _tier_nodes.size())
		for i in range(_tier_nodes.size()):
			_tier_nodes[i].visible = (i < visible_tiers)
		_particles.position.y = 1.2 + float(visible_tiers) * 0.72
		if animate:
			play_bounce(1.16)
			emit_burst()


func play_bounce(peak_scale: float = 1.09) -> void:
	if _bounce_tween and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_bounce_tween = create_tween()
	_bounce_tween.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_visual_root.scale = Vector3(peak_scale, 2.0 - peak_scale, peak_scale)
	_bounce_tween.tween_property(_visual_root, "scale", Vector3.ONE, 0.38)


func emit_burst() -> void:
	if _particles:
		_particles.restart()
		_particles.emitting = true


func get_popup_world_pos() -> Vector3:
	var visible_tiers := clampi(1 + floori(float(current_level) / 4.0), 1, _tier_nodes.size())
	return global_position + Vector3(0.0, 1.8 + float(visible_tiers) * 0.75, 0.0)
