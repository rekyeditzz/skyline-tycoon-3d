extends Node3D

# Lightweight 3D backdrop host so Main.tscn stays untouched and 100% error-free.
# All RichLife Empire high-graphics fintech UI, cards, and live charts render in HUD.gd.

func _ready() -> void:
	var sun := get_node_or_null("SunLight") as DirectionalLight3D
	if sun:
		sun.visible = false
