extends RefCounted
class_name PartCatalog

## Single source of truth for Big Rainforest pricing and part metadata.

const FUEL_PRICE_PER_LITER := 0.35

const SHOP_TABS: Array = [
	{"id": "structure", "label": "Structure"},
	{"id": "drive", "label": "Drive"},
	{"id": "propulsion", "label": "Propulsion"},
	{"id": "power", "label": "Power"},
	{"id": "control", "label": "Control"},
	{"id": "fuel", "label": "Fuel"},
]

const SHOP_TAB_BY_ID: Dictionary = {
	"plank": "structure",
	"log": "structure",
	"rock": "structure",
	"trampoline": "structure",
	"landing_leg": "structure",
	"ladder": "structure",
	"door": "structure",
	"seat": "structure",
	"wheel": "drive",
	"powered_wheel": "drive",
	"engine": "propulsion",
	"fin": "propulsion",
	"fuel_tank": "propulsion",
	"oxidizer_tank": "propulsion",
	"parachute": "propulsion",
	"propeller": "propulsion",
	"battery": "power",
	"generator": "power",
	"solar_panel": "power",
	"hand_crank": "power",
	"pump": "power",
	"magnet": "power",
	"stabilizer": "power",
	"winch": "power",
	"light_sensor": "power",
	"lever": "control",
	"altitude_trigger": "control",
	"wire": "control",
	"rope": "control",
	"pipe": "control",
	"fuel_10": "fuel",
	"fuel_50": "fuel",
}

const _SPECIAL_ICON_COLORS: Dictionary = {
	"rope": Color(0.55, 0.42, 0.28),
	"wire": Color(0.85, 0.75, 0.2),
	"pipe": Color(0.25, 0.65, 0.35),
	"fuel": Color(0.9, 0.35, 0.15),
}

static var _preview_cache: Dictionary = {}
const FUEL_TANK_LITERS_PER_AREA := 1.0 / 900.0
const FUEL_CONSUMPTION_LPS := 2.8
const FUEL_LEAK_LPS_UNMOUNTED := 4.5
const FUEL_LEAK_LPS_LOOSE := 1.2

const ITEMS: Dictionary = {
	"plank": {
		"id": "plank",
		"name": "Structural Plank",
		"scene": "res://plank.tscn",
		"price": 5.0,
		"category": "parts",
		"blurb": "Main frame piece. Place, rotate, drag, and Shift+wheel scale it; fixed F joints weld frames together.",
	},
	"rock": {
		"id": "rock",
		"name": "Ballast Rock",
		"scene": "res://rock.tscn",
		"price": 1.0,
		"category": "parts",
		"blurb": "Cheap ballast. Use it to shift balance or add weight; extra mass costs more fuel to lift.",
	},
	"log": {
		"id": "log",
		"name": "Timber Log",
		"scene": "res://log.tscn",
		"price": 2.0,
		"category": "parts",
		"blurb": "Light frame member. Use it like a cheap beam for longer structures.",
	},
	"ladder": {
		"id": "ladder",
		"name": "Climb Ladder",
		"scene": "res://ladder.tscn",
		"price": 4.0,
		"category": "parts",
		"blurb": "Snap to your frame. Hold W on the ladder to climb into cockpits and decks.",
	},
	"door": {
		"id": "door",
		"name": "Hatch Door",
		"scene": "res://door.tscn",
		"price": 6.0,
		"category": "parts",
		"blurb": "Snap to a beam edge. Click to open/close in flight, or wire a signal in.",
	},
	"rope": {
		"id": "rope",
		"name": "Rope Segment",
		"scene": "",
		"price": 3.0,
		"category": "parts",
		"blurb": "Tension link. Click two anchors; scroll while placing to tighten or loosen.",
		"special": "rope",
	},
	"trampoline": {
		"id": "trampoline",
		"name": "Trampoline Pad",
		"scene": "res://trampoline.tscn",
		"price": 4.0,
		"category": "parts",
		"blurb": "Edge-mounted bouncer. Snap it to the outside of a beam for player or part bounce.",
	},
	"wheel": {
		"id": "wheel",
		"name": "Drive Wheel",
		"scene": "res://wheel.tscn",
		"price": 3.0,
		"category": "parts",
		"blurb": "Free-spinning wheel. It intentionally defaults to a hinge so it can rotate.",
	},
	"lever": {
		"id": "lever",
		"name": "Signal Lever",
		"scene": "res://lever_trigger.tscn",
		"price": 6.0,
		"category": "parts",
		"blurb": "Yellow signal source. Mount it, then wire its output to engines, parachutes, or rope knots.",
	},
	"wire": {
		"id": "wire",
		"name": "Wire",
		"scene": "",
		"price": 1.0,
		"category": "parts",
		"blurb": "Connects control or power ports. Scroll while placing to change wire color.",
		"special": "wire",
	},
	"pipe": {
		"id": "pipe",
		"name": "Pipe",
		"scene": "",
		"price": 1.0,
		"category": "parts",
		"blurb": "Green fuel link. Connect tanks or pumps to engines or other pumps.",
		"special": "pipe",
	},
	"engine": {
		"id": "engine",
		"name": "Propulsion Engine",
		"scene": "res://propulsion.tscn",
		"price": 8.0,
		"category": "parts",
		"blurb": "Thrust nozzle. Edge-mount it fixed, add fuel or pipes, then signal it to fire.",
	},
	"fin": {
		"id": "fin",
		"name": "Stabilizer Fin",
		"scene": "res://fin.tscn",
		"price": 4.0,
		"category": "parts",
		"blurb": "Edge-mounted aero fin. Fixed-mount it to help keep fast builds pointed straight.",
	},
	"battery": {
		"id": "battery",
		"name": "Battery",
		"scene": "res://battery.tscn",
		"price": 7.0,
		"category": "parts",
		"blurb": "Finite blue-port power source. Wire it to powered consumers; it drains while supplying power.",
	},
	"generator": {
		"id": "generator",
		"name": "Generator",
		"scene": "res://generator.tscn",
		"price": 9.0,
		"category": "parts",
		"blurb": "Steady heavier power producer. Wire blue output to consumers that need continuous power.",
	},
	"solar_panel": {
		"id": "solar_panel",
		"name": "Solar Panel",
		"scene": "res://solar_panel.tscn",
		"price": 8.0,
		"category": "parts",
		"blurb": "Light power source. Wire it to consumers; output improves higher in the sky.",
	},
	"hand_crank": {
		"id": "hand_crank",
		"name": "Hand Crank Generator",
		"scene": "res://hand_crank.tscn",
		"price": 5.0,
		"category": "parts",
		"blurb": "Motion-based generator. Wire it to small loads; output improves as the machine moves.",
	},
	"powered_wheel": {
		"id": "powered_wheel",
		"name": "Powered Wheel",
		"scene": "res://powered_wheel.tscn",
		"price": 7.0,
		"category": "parts",
		"blurb": "Motorized wheel. Wire the battery to each wheel; hinge it, add a seat, press F to ride.",
	},
	"propeller": {
		"id": "propeller",
		"name": "Propeller",
		"scene": "res://propeller.tscn",
		"price": 7.0,
		"category": "parts",
		"blurb": "Powered air pusher. Wire blue power and yellow signal; the arrow shows thrust direction.",
	},
	"pump": {
		"id": "pump",
		"name": "Pump",
		"scene": "res://pump.tscn",
		"price": 5.0,
		"category": "parts",
		"blurb": "Powered pipe booster. Pipe tank to pump to engine, then wire power for better delivery.",
	},
	"magnet": {
		"id": "magnet",
		"name": "Magnet",
		"scene": "res://magnet.tscn",
		"price": 6.0,
		"category": "parts",
		"blurb": "Powered short-range pull. Wire power to attract nearby loose parts.",
	},
	"stabilizer": {
		"id": "stabilizer",
		"name": "Powered Stabilizer",
		"scene": "res://stabilizer.tscn",
		"price": 6.0,
		"category": "parts",
		"blurb": "Powered attitude assist. Wire power to help keep the machine upright.",
	},
	"winch": {
		"id": "winch",
		"name": "Winch",
		"scene": "res://winch.tscn",
		"price": 6.0,
		"category": "parts",
		"blurb": "Powered rope shortener. Wire power, add a seat, then hold A/D live to wind ropes.",
	},
	"light_sensor": {
		"id": "light_sensor",
		"name": "Light / Sensor",
		"scene": "res://light_sensor.tscn",
		"price": 3.0,
		"category": "parts",
		"blurb": "Small powered indicator/load. Wire power to light it and test blue power flow.",
	},
	"fuel_tank": {
		"id": "fuel_tank",
		"name": "Fuel Tank",
		"scene": "res://fuel_tank.tscn",
		"price": 7.0,
		"category": "parts",
		"blurb": "Fuel source. Pipe it to engines or pumps; fuel-only rockets weaken at altitude.",
	},
	"oxidizer_tank": {
		"id": "oxidizer_tank",
		"name": "Oxidizer Tank",
		"scene": "res://oxidizer_tank.tscn",
		"price": 7.0,
		"category": "parts",
		"blurb": "Oxidizer source. Pipe it alongside fuel to improve rocket performance, especially high up.",
	},
	"parachute": {
		"id": "parachute",
		"name": "Parachute",
		"scene": "res://parachute.tscn",
		"price": 6.0,
		"category": "parts",
		"blurb": "Signal-deployed drag. Wire a signal input to open it; high speed can tear it off.",
	},
	"altitude_trigger": {
		"id": "altitude_trigger",
		"name": "Altitude Trigger",
		"scene": "res://altitude_trigger.tscn",
		"price": 7.0,
		"category": "parts",
		"blurb": "Yellow signal source. Outputs when above its altitude threshold.",
	},
	"seat": {
		"id": "seat",
		"name": "Seat",
		"scene": "res://seat.tscn",
		"price": 5.0,
		"category": "parts",
		"blurb": "Fixed-mount it, release the craft, press F to ride; A/D/W control powered parts.",
	},
	"landing_leg": {
		"id": "landing_leg",
		"name": "Landing Leg",
		"scene": "res://landing_leg.tscn",
		"price": 4.0,
		"category": "parts",
		"blurb": "Impact absorber. Fixed-mount it low on the craft to reduce landing damage.",
	},
	"fuel_10": {
		"id": "fuel_10",
		"name": "Fuel — 10 L",
		"scene": "",
		"price": FUEL_PRICE_PER_LITER * 10.0,
		"category": "fuel",
		"blurb": "Rocket fuel by the liter. Use fixed engine mounts and pipes to avoid leaks.",
		"special": "fuel",
		"fuel_liters": 10.0,
	},
	"fuel_50": {
		"id": "fuel_50",
		"name": "Fuel — 50 L",
		"scene": "",
		"price": FUEL_PRICE_PER_LITER * 50.0,
		"category": "fuel",
		"blurb": "Bulk fuel fill for all engines on your machine. Add tanks/pipes for reusable fuel routing.",
		"special": "fuel",
		"fuel_liters": 50.0,
	},
}


static func all_items() -> Array:
	return ITEMS.values()


static func get_item(item_id: String) -> Dictionary:
	return ITEMS.get(item_id, {})


static func items_in_category(category: String) -> Array:
	var out: Array = []
	for item in ITEMS.values():
		if item.get("category", "") == category:
			out.append(item)
	return out


static func shop_tab_for_item(item: Dictionary) -> String:
	var item_id := str(item.get("id", ""))
	if SHOP_TAB_BY_ID.has(item_id):
		return str(SHOP_TAB_BY_ID[item_id])
	if item.get("category", "") == "fuel":
		return "fuel"
	return "structure"


static func items_in_shop_tab(tab_id: String) -> Array:
	var out: Array = []
	for item in ITEMS.values():
		if shop_tab_for_item(item) == tab_id:
			out.append(item)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("name", "")) < str(b.get("name", ""))
	)
	return out


static func preview_texture_for_item(item: Dictionary) -> Texture2D:
	var item_id := str(item.get("id", ""))
	if _preview_cache.has(item_id):
		return _preview_cache[item_id]

	var scene_path := str(item.get("scene", ""))
	var tex: Texture2D = null
	if not scene_path.is_empty():
		tex = _preview_texture_for_scene(scene_path)
	if tex == null:
		var special := str(item.get("special", ""))
		var color: Color = _SPECIAL_ICON_COLORS.get(special, Color(0.45, 0.48, 0.55))
		if special == "fuel":
			color = _SPECIAL_ICON_COLORS["fuel"]
		tex = _solid_preview_texture(color)
	if tex != null:
		_preview_cache[item_id] = tex
	return tex


static func _solid_preview_texture(color: Color, size: int = 64) -> ImageTexture:
	var image := Image.create(size, size, false, Image.FORMAT_RGBA8)
	image.fill(color)
	var border := color.lightened(0.22)
	for x in size:
		image.set_pixel(x, 0, border)
		image.set_pixel(x, size - 1, border)
	for y in size:
		image.set_pixel(0, y, border)
		image.set_pixel(size - 1, y, border)
	return ImageTexture.create_from_image(image)


static func _preview_texture_for_scene(scene_path: String) -> Texture2D:
	if scene_path.is_empty():
		return null
	var packed := load(scene_path) as PackedScene
	if packed == null:
		return null
	var inst: Node = packed.instantiate()
	var tex := _visual_texture_from_node(inst)
	inst.queue_free()
	return tex


static func _visual_texture_from_node(root: Node) -> Texture2D:
	if root is Sprite2D:
		var sprite := root as Sprite2D
		if sprite.texture != null:
			return sprite.texture
	if root is ColorRect:
		return _solid_preview_texture((root as ColorRect).color)
	for child in root.get_children():
		var found := _visual_texture_from_node(child)
		if found != null:
			return found
	return null


static func price_for_scene_path(scene_path: String) -> float:
	for item in ITEMS.values():
		if item.get("scene", "") == scene_path:
			return float(item.get("price", 0.0))
	return 0.0


static func item_id_for_scene_path(scene_path: String) -> String:
	for item in ITEMS.values():
		if item.get("scene", "") == scene_path:
			return str(item.get("id", ""))
	return ""
