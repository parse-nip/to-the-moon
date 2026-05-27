extends BuildPart
class_name RopeAnchorPart


func _ready() -> void:
	mass = 0.12
	super._ready()
	add_to_group("rope_anchors")