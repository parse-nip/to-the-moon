extends "res://power_consumer.gd"
class_name PumpPart

@onready var pipe_in: Node2D = $PipeIn
@onready var pipe_out: Node2D = $PipeOut


func has_pipe_port_in() -> bool:
	return true


func has_pipe_port_out() -> bool:
	return true


func get_pipe_port_in_world() -> Vector2:
	return pipe_in.global_position if pipe_in != null else global_position


func get_pipe_port_out_world() -> Vector2:
	return pipe_out.global_position if pipe_out != null else global_position
