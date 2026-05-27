extends "res://power_consumer.gd"
class_name MagnetPart

@export var pull_radius := 150.0
@export var pull_force := 1450.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_powered():
		return
	var radius_sq := pull_radius * pull_radius
	for node in get_tree().get_nodes_in_group("build_parts"):
		var part := node as BuildPart
		if part == null or part == self or not is_instance_valid(part):
			continue
		if part.machine == machine:
			continue
		var offset := global_position - part.global_position
		var dist_sq := offset.length_squared()
		if dist_sq <= 1.0 or dist_sq > radius_sq:
			continue
		part.apply_central_force(offset.normalized() * pull_force * delta * 60.0)
