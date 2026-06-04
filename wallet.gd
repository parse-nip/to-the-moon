# wallet.gd
extends Node
class_name Wallet

signal cash_changed(new_amount: float)

@export var pixels_per_meter: float = 32.0

var dollars: float = 0.0
# Track the absolute lowest Y coordinate (highest altitude) reached so far
var peak_y_milestone: float = 0.0

func track_earnings(current_y: float, vertical_velocity: float, count_climb: bool = true) -> void:
	if not count_climb:
		peak_y_milestone = current_y
		return
	# CASE 1: Stationary or Falling down
	if vertical_velocity >= 0:
		peak_y_milestone = current_y
		return
		
	# CASE 2: Flying Upward
	# Calculate how many full meters we are currently above our launch baseline
	var current_distance_pixels := peak_y_milestone - current_y
	var current_meters_floored := int(floor(current_distance_pixels / pixels_per_meter))	
	# If we have climbed at least 1 full meter past our peak milestone
	if current_meters_floored >= 1.0:
		# Add only flat, crisp dollar bills
		dollars += current_meters_floored
		
		# Advance our peak milestone line upwards by exactly the number of full meters cleared
		peak_y_milestone -= current_meters_floored * pixels_per_meter
		
		# Emit the flat total directly to your UI layer
		cash_changed.emit(dollars)
