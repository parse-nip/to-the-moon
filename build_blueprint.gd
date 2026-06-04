extends RefCounted
class_name BuildBlueprint

const VERSION := 1
const CODE_PREFIX := "TTM1:"


static func export_machine(machine: Machine) -> String:
	if machine == null or not is_instance_valid(machine):
		return ""
	var payload := machine.export_blueprint_dict()
	if payload.is_empty() or not payload.has("parts"):
		return ""
	var json := JSON.stringify(payload)
	return CODE_PREFIX + Marshalls.raw_to_base64(json.to_utf8_buffer())


static func parse_code(code: String) -> Dictionary:
	var trimmed := code.strip_edges()
	if trimmed.is_empty():
		return {}
	if trimmed.begins_with(CODE_PREFIX):
		trimmed = trimmed.substr(CODE_PREFIX.length())
	var json_bytes: PackedByteArray
	if trimmed.begins_with("{"):
		json_bytes = trimmed.to_utf8_buffer()
	else:
		json_bytes = Marshalls.base64_to_raw(trimmed)
	var text := json_bytes.get_string_from_utf8()
	var parsed: Variant = JSON.parse_string(text)
	if not parsed is Dictionary:
		push_error("BuildBlueprint: invalid JSON payload.")
		return {}
	var data: Dictionary = parsed
	if not data.has("parts"):
		push_error("BuildBlueprint: missing parts array.")
		return {}
	return data
