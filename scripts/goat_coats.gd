## Realistic, distinct goat coats and procedural markings.
##
## Generates 12 authentic goat breeds and coat patterns (Saanen Cream, Boer
## Red-Headed Pied, Valais Blackneck Saddle, Dutch Belted, Nubian Dappled
## Piebald, Toggenburg Swiss, Oberhasli Chamoisee Bay, Alpine Cou Blanc,
## Nigerian Dwarf Tricolor Calico, Pygmy Silver Agouti, Golden Palomino Kiko,
## and Damascus Chestnut Roan) using runtime SVG rasterization that preserves
## the signature bored-eyed goat aesthetic.
##
## Every new game rolls a fresh `run_coat_seed` so all 6 goats in the herd are
## guaranteed to have 100% distinct coats/markings from one another, and look
## different every new game.
class_name GoatCoats

const COAT_IDS: Array = [
	"saanen",
	"boer",
	"valais",
	"dutch_belted",
	"nubian_spotted",
	"toggenburg",
	"oberhasli",
	"alpine_cou_blanc",
	"nigerian_tricolor",
	"pygmy_agouti",
	"kiko_gold",
	"damascus_roan",
]

## Visual contrast families so a 6-goat herd always spans light, pied, belted,
## spotted, warm bay/gold, and dark/roan coats.
const CONTRAST_FAMILIES: Array = [
	["saanen", "kiko_gold"],
	["boer", "alpine_cou_blanc"],
	["valais", "dutch_belted"],
	["nubian_spotted", "nigerian_tricolor"],
	["oberhasli", "damascus_roan"],
	["toggenburg", "pygmy_agouti"],
]

const BREED_SPECS: Dictionary = {
	"saanen": {
		"body": "#F8F5EE", "belly": "#DDD4C5", "back_hi": "#FFFFFF",
		"tail": "#E5DDD0", "neck": "#F8F5EE", "neck_shade": "#DDD4C5",
		"head": "#F8F5EE", "head_shade": "#DDD4C5", "ear": "#E5DDD0", "ear_in": "#EBBFB0",
		"muzzle": "#F2C8B8", "beard": "#E5DDD0", "eyelid": "#DDD4C5", "iris": "#E5C158",
		"horn_near": "#584E4F", "horn_far": "#463E3F", "hoof": "#463E3F",
		"leg_near": "#F8F5EE", "leg_far": "#DDD4C5", "sock": "",
		"pattern": "solid", "face_mark": "none",
	},
	"boer": {
		"body": "#F7F3EA", "belly": "#DFD6C7", "back_hi": "#FFFFFF",
		"tail": "#8B3A23", "neck": "#8B3A23", "neck_shade": "#6B2A18",
		"head": "#8B3A23", "head_shade": "#6B2A18", "ear": "#7A301C", "ear_in": "#D99B88",
		"muzzle": "#E8B8A6", "beard": "#6B2A18", "eyelid": "#7A301C", "iris": "#DFB84B",
		"horn_near": "#4E433E", "horn_far": "#3C332F", "hoof": "#3E3530",
		"leg_near": "#F7F3EA", "leg_far": "#DFD6C7", "sock": "",
		"pattern": "boer_shoulder", "face_mark": "white_blaze",
	},
	"valais": {
		"body": "#F5F1E6", "belly": "#DCD4C4", "back_hi": "#FFFFFF",
		"tail": "#F5F1E6", "neck": "#272423", "neck_shade": "#1B1918",
		"head": "#272423", "head_shade": "#1B1918", "ear": "#23201F", "ear_in": "#6E554D",
		"muzzle": "#3A3330", "beard": "#23201F", "eyelid": "#332E2C", "iris": "#E2BE52",
		"horn_near": "#6E6359", "horn_far": "#574E46", "hoof": "#2E2A28",
		"leg_near": "#F5F1E6", "leg_far": "#272423", "sock": "#272423",
		"pattern": "valais_saddle", "face_mark": "none",
	},
	"dutch_belted": {
		"body": "#2B2624", "belly": "#1E1A19", "back_hi": "#544B47",
		"tail": "#2B2624", "neck": "#2B2624", "neck_shade": "#1E1A19",
		"head": "#2B2624", "head_shade": "#1E1A19", "ear": "#25201E", "ear_in": "#7A5D54",
		"muzzle": "#453B38", "beard": "#F4EFE4", "eyelid": "#38312E", "iris": "#E6C155",
		"horn_near": "#4D4542", "horn_far": "#3A3432", "hoof": "#2B2624",
		"leg_near": "#2B2624", "leg_far": "#1E1A19", "sock": "#F5F0E5",
		"pattern": "dutch_belt", "face_mark": "white_poll",
	},
	"nubian_spotted": {
		"body": "#A45735", "belly": "#824124", "back_hi": "#C87852",
		"tail": "#F4EFE4", "neck": "#A45735", "neck_shade": "#824124",
		"head": "#A45735", "head_shade": "#824124", "ear": "#F4EFE4", "ear_in": "#E2A898",
		"muzzle": "#F4EFE4", "beard": "#4D2919", "eyelid": "#8A4628", "iris": "#E2BD4E",
		"horn_near": "#54473F", "horn_far": "#40352F", "hoof": "#382E29",
		"leg_near": "#A45735", "leg_far": "#824124", "sock": "#F4EFE4",
		"pattern": "dappled_spots", "face_mark": "frosted_snout",
	},
	"toggenburg": {
		"body": "#7D6252", "belly": "#634C3E", "back_hi": "#9E8270",
		"tail": "#F3EEE3", "neck": "#7D6252", "neck_shade": "#634C3E",
		"head": "#7D6252", "head_shade": "#634C3E", "ear": "#6B5243", "ear_in": "#F3EEE3",
		"muzzle": "#F3EEE3", "beard": "#F3EEE3", "eyelid": "#6B5243", "iris": "#E4BF54",
		"horn_near": "#524844", "horn_far": "#3F3734", "hoof": "#3B3330",
		"leg_near": "#7D6252", "leg_far": "#634C3E", "sock": "#F3EEE3",
		"pattern": "swiss_flank", "face_mark": "swiss_stripes",
	},
	"oberhasli": {
		"body": "#9E4C28", "belly": "#26211E", "back_hi": "#26211E",
		"tail": "#26211E", "neck": "#9E4C28", "neck_shade": "#78361A",
		"head": "#9E4C28", "head_shade": "#26211E", "ear": "#26211E", "ear_in": "#7A483B",
		"muzzle": "#26211E", "beard": "#26211E", "eyelid": "#78361A", "iris": "#E6C255",
		"horn_near": "#36302E", "horn_far": "#262220", "hoof": "#221E1C",
		"leg_near": "#9E4C28", "leg_far": "#78361A", "sock": "#26211E",
		"pattern": "chamoisee_dorsal", "face_mark": "dark_mask",
	},
	"alpine_cou_blanc": {
		"body": "#323033", "belly": "#232124", "back_hi": "#58555A",
		"tail": "#323033", "neck": "#F2ECE1", "neck_shade": "#D6CEC0",
		"head": "#F2ECE1", "head_shade": "#D6CEC0", "ear": "#D6CEC0", "ear_in": "#E4B5A5",
		"muzzle": "#E8BFA8", "beard": "#C4956A", "eyelid": "#D6CEC0", "iris": "#DFB94D",
		"horn_near": "#59524E", "horn_far": "#453F3C", "hoof": "#2E2B2E",
		"leg_near": "#F2ECE1", "leg_far": "#323033", "sock": "#323033",
		"pattern": "cou_blanc", "face_mark": "tan_cheeks",
	},
	"nigerian_tricolor": {
		"body": "#292523", "belly": "#F5F0E6", "back_hi": "#524A46",
		"tail": "#D68A40", "neck": "#292523", "neck_shade": "#1D1A18",
		"head": "#292523", "head_shade": "#1D1A18", "ear": "#D68A40", "ear_in": "#E5B49E",
		"muzzle": "#F5F0E6", "beard": "#D68A40", "eyelid": "#3A3431", "iris": "#E5C158",
		"horn_near": "#544B45", "horn_far": "#403934", "hoof": "#2E2927",
		"leg_near": "#292523", "leg_far": "#D68A40", "sock": "#F5F0E6",
		"pattern": "tricolor_calico", "face_mark": "white_blaze",
	},
	"pygmy_agouti": {
		"body": "#8B8E92", "belly": "#3A3C40", "back_hi": "#B4B7BC",
		"tail": "#3A3C40", "neck": "#7A7D82", "neck_shade": "#3A3C40",
		"head": "#7A7D82", "head_shade": "#3A3C40", "ear": "#4A4C50", "ear_in": "#9E7E78",
		"muzzle": "#3A3C40", "beard": "#3A3C40", "eyelid": "#5E6064", "iris": "#E5C158",
		"horn_near": "#3E4044", "horn_far": "#2E3033", "hoof": "#26282A",
		"leg_near": "#8B8E92", "leg_far": "#686B70", "sock": "#3A3C40",
		"pattern": "agouti_frosted", "face_mark": "dark_mask",
	},
	"kiko_gold": {
		"body": "#DCA258", "belly": "#F4E2BE", "back_hi": "#FAEBC8",
		"tail": "#F6E8C8", "neck": "#DCA258", "neck_shade": "#BE863E",
		"head": "#DCA258", "head_shade": "#BE863E", "ear": "#F4E2BE", "ear_in": "#EBBFB0",
		"muzzle": "#F5D0BC", "beard": "#F6E8C8", "eyelid": "#C48C44", "iris": "#DFB444",
		"horn_near": "#6E5D4B", "horn_far": "#574839", "hoof": "#4D3F32",
		"leg_near": "#DCA258", "leg_far": "#BE863E", "sock": "#F6E8C8",
		"pattern": "palomino_blanket", "face_mark": "white_blaze",
	},
	"damascus_roan": {
		"body": "#6E332B", "belly": "#EFE5D4", "back_hi": "#964E44",
		"tail": "#6E332B", "neck": "#6E332B", "neck_shade": "#52231D",
		"head": "#6E332B", "head_shade": "#52231D", "ear": "#EFE5D4", "ear_in": "#DFA596",
		"muzzle": "#EFE5D4", "beard": "#EFE5D4", "eyelid": "#592821", "iris": "#E5C158",
		"horn_near": "#4A3E3B", "horn_far": "#382E2C", "hoof": "#382E2C",
		"leg_near": "#6E332B", "leg_far": "#52231D", "sock": "#EFE5D4",
		"pattern": "roan_flecked", "face_mark": "swiss_stripes",
	},
}

## Legacy fallback dictionary + runtime cache of generated coat textures.
static var ALL: Dictionary = {
	"saanen": {
		"weight": 10,
		"body": preload("res://assets/goat/saanen/body.svg"),
		"head": preload("res://assets/goat/saanen/head.svg"),
		"jaw": preload("res://assets/goat/saanen/jaw.svg"),
		"blink": preload("res://assets/goat/saanen/blink.svg"),
		"leg_near": preload("res://assets/goat/saanen/leg_near.svg"),
		"leg_far": preload("res://assets/goat/saanen/leg_far.svg"),
	},
	"toggenburg": {
		"weight": 10,
		"body": preload("res://assets/goat/toggenburg/body.svg"),
		"head": preload("res://assets/goat/toggenburg/head.svg"),
		"jaw": preload("res://assets/goat/toggenburg/jaw.svg"),
		"blink": preload("res://assets/goat/toggenburg/blink.svg"),
		"leg_near": preload("res://assets/goat/toggenburg/leg_near.svg"),
		"leg_far": preload("res://assets/goat/toggenburg/leg_far.svg"),
	},
	"caramel": {
		"weight": 10,
		"body": preload("res://assets/goat/caramel/body.svg"),
		"head": preload("res://assets/goat/caramel/head.svg"),
		"jaw": preload("res://assets/goat/caramel/jaw.svg"),
		"blink": preload("res://assets/goat/caramel/blink.svg"),
		"leg_near": preload("res://assets/goat/caramel/leg_near.svg"),
		"leg_far": preload("res://assets/goat/caramel/leg_far.svg"),
	},
	"black": {
		"weight": 10,
		"body": preload("res://assets/goat/black/body.svg"),
		"head": preload("res://assets/goat/black/head.svg"),
		"jaw": preload("res://assets/goat/black/jaw.svg"),
		"blink": preload("res://assets/goat/black/blink.svg"),
		"leg_near": preload("res://assets/goat/black/leg_near.svg"),
		"leg_far": preload("res://assets/goat/black/leg_far.svg"),
	},
}

static var _cache: Dictionary = {}
static var _cached_seed: int = -1


## Picks 6 guaranteed-distinct, high-contrast realistic goat coats for a new game run.
static func generate_run_coat_order(run_seed: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(run_seed)) + 7919
	var chosen: Array = []
	# Pick 1 from each of the 6 contrast families first so all 6 goats look maximally distinct
	var families: Array = CONTRAST_FAMILIES.duplicate()
	# Fisher-Yates shuffle families using our seeded RNG
	for i in range(families.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: Variant = families[i]
		families[i] = families[j]
		families[j] = tmp
	for fam: Array in families:
		var pick_idx: int = rng.randi_range(0, fam.size() - 1)
		chosen.append(str(fam[pick_idx]))
	# Also append the remaining 6 breeds in shuffled order as backup
	var rest: Array = []
	for cid: String in COAT_IDS:
		if not chosen.has(cid):
			rest.append(cid)
	for i in range(rest.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp2: Variant = rest[i]
		rest[i] = rest[j]
		rest[j] = tmp2
	return chosen + rest


## Picks a random coat ID, preferring coats not yet used by the current herd.
static func pick_random(exclude: Array = []) -> String:
	for cid: String in Game.run_coat_order:
		if not exclude.has(cid):
			return cid
	for cid: String in COAT_IDS:
		if not exclude.has(cid):
			return cid
	return COAT_IDS.pick_random()


## Returns the 6 SVG textures {body, head, jaw, blink, leg_near, leg_far} for `coat_name`,
## seeded by `Game.run_coat_seed` so markings have unique per-run organic placement.
static func get_coat_parts(coat_name: String) -> Dictionary:
	var run_seed: int = Game.run_coat_seed if Game != null else 1337
	if _cached_seed != run_seed:
		_cached_seed = run_seed
		_cache.clear()
	var mapped: String = _normalize_coat_name(coat_name)
	if _cache.has(mapped):
		return _cache[mapped]
	var parts: Dictionary = _build_coat_textures(mapped, run_seed)
	_cache[mapped] = parts
	ALL[mapped] = parts
	return parts


static func _normalize_coat_name(coat_name: String) -> String:
	if BREED_SPECS.has(coat_name):
		return coat_name
	match coat_name:
		"caramel":
			return "kiko_gold"
		"black":
			return "dutch_belted"
		_:
			return "saanen"


class CleanGoatPreviewControl extends Control:
	const TEX_WHITE: Texture2D = preload("res://assets/goat/clean_white.png")
	const TEX_CARAMEL: Texture2D = preload("res://assets/goat/clean_caramel.png")
	const TEX_SPOTTED: Texture2D = preload("res://assets/goat/clean_spotted.png")
	const TEX_HAT_STRAW: Texture2D = preload("res://assets/goat/hat_straw.svg")
	const TEX_HAT_PROP: Texture2D = preload("res://assets/goat/hat_propeller.svg")

	var coat_name: String = "saanen"
	var hat_id: String = ""

	func _draw() -> void:
		var tex: Texture2D = TEX_SPOTTED
		if coat_name in ["saanen", "angora", "white"]:
			tex = TEX_WHITE
		elif coat_name in ["caramel", "kiko_gold", "alpine", "oberhasli", "golden"]:
			tex = TEX_CARAMEL

		var s: float = minf(size.x / 70.0, size.y / 60.0)
		var origin := Vector2(size.x * 0.5, size.y * 0.86)
		draw_set_transform(origin, 0.0, Vector2(s * 0.88, s * 1.02))

		draw_texture_rect(tex, Rect2(Vector2(-32.0, -50.0), Vector2(64.0, 56.0)), false)

		var active_hat: String = hat_id if hat_id != "" else ("straw_hat" if coat_name in ["saanen", "toggenburg"] else ("propeller_cap" if coat_name == "black" else ""))
		if active_hat == "propeller_cap":
			draw_texture_rect(TEX_HAT_PROP, Rect2(Vector2(-0.5, -46.5), Vector2(21.0, 15.0)), false)
		elif active_hat != "":
			draw_texture_rect(TEX_HAT_STRAW, Rect2(Vector2(-2.5, -45.5), Vector2(25.0, 16.0)), false)

		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Builds a UI Control showing a crisp composite portrait matching the 2D field goats and hats.
static func make_coat_preview_control(coat_name: String, hat_id: String = "", box_size: Vector2 = Vector2(76.0, 62.0)) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = box_size
	holder.clip_contents = true
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var bg := Panel.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg_style := UiStyle.flat(Color(0.89, 0.84, 0.73), 10)
	bg_style.border_color = Color(0.54, 0.42, 0.29, 0.65)
	bg_style.set_border_width_all(1)
	bg.add_theme_stylebox_override("panel", bg_style)
	holder.add_child(bg)

	var preview := CleanGoatPreviewControl.new()
	preview.coat_name = coat_name
	preview.hat_id = hat_id
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(preview)

	return holder


static func _build_coat_textures(coat_id: String, run_seed: int) -> Dictionary:
	var spec: Dictionary = BREED_SPECS.get(coat_id, BREED_SPECS["saanen"]).duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(abs(run_seed)) * 31 + coat_id.hash()

	# Apply subtle per-run realistic coat shade shift so every new game looks fresh
	var hue_nudge: float = rng.randf_range(-0.018, 0.018)
	var val_nudge: float = rng.randf_range(-0.04, 0.04)
	for col_key: String in ["body", "belly", "neck", "head", "leg_near", "leg_far"]:
		spec[col_key] = _shift_hex(str(spec[col_key]), hue_nudge, val_nudge)

	var body_svg: String = _make_body_svg(spec, rng)
	var head_svg: String = _make_head_svg(spec, rng)
	var jaw_svg: String = _make_jaw_svg(spec)
	var blink_svg: String = _make_blink_svg(spec)
	var leg_near_svg: String = _make_leg_svg(spec, true, rng)
	var leg_far_svg: String = _make_leg_svg(spec, false, rng)

	var fallback: Dictionary = ALL["saanen"]
	return {
		"weight": 10,
		"body": _svg_to_tex(body_svg, fallback["body"]),
		"head": _svg_to_tex(head_svg, fallback["head"]),
		"jaw": _svg_to_tex(jaw_svg, fallback["jaw"]),
		"blink": _svg_to_tex(blink_svg, fallback["blink"]),
		"leg_near": _svg_to_tex(leg_near_svg, fallback["leg_near"]),
		"leg_far": _svg_to_tex(leg_far_svg, fallback["leg_far"]),
	}


static func _shift_hex(hex_str: String, dh: float, dv: float) -> String:
	if hex_str == "":
		return ""
	var c := Color.html(hex_str)
	c.h = fposmod(c.h + dh, 1.0)
	c.v = clampf(c.v + dv, 0.12, 0.98)
	return "#" + c.to_html(false).to_upper()


static func _svg_to_tex(svg_xml: String, fallback: Texture2D) -> Texture2D:
	var img := Image.new()
	var err: Error = img.load_svg_from_string(svg_xml, 1.0)
	if err != OK or img.is_empty():
		return fallback
	return ImageTexture.create_from_image(img)


static func _make_body_svg(spec: Dictionary, rng: RandomNumberGenerator) -> String:
	var pat: String = str(spec.get("pattern", "solid"))
	var markings_xml: String = ""

	match pat:
		"dutch_belt":
			var belt_cx: float = rng.randf_range(94.0, 108.0)
			var belt_hw: float = rng.randf_range(16.0, 23.0)
			markings_xml = """
			<path d="M %.1f 60 C %.1f 78 %.1f 102 %.1f 122 L %.1f 122 C %.1f 102 %.1f 78 %.1f 60 Z" fill="#F6F2E8"/>
			<path d="M %.1f 96 L %.1f 96 L %.1f 120 L %.1f 120 Z" fill="#DDD4C5"/>
			""" % [
				belt_cx - belt_hw, belt_cx - belt_hw - 3.0, belt_cx - belt_hw - 2.0, belt_cx - belt_hw + 1.0,
				belt_cx + belt_hw, belt_cx + belt_hw + 2.0, belt_cx + belt_hw + 3.0, belt_cx + belt_hw,
				belt_cx - belt_hw, belt_cx + belt_hw, belt_cx + belt_hw, belt_cx - belt_hw,
			]
		"valais_saddle":
			var split_x: float = rng.randf_range(98.0, 110.0)
			markings_xml = """
			<path d="M %.1f 58 C %.1f 76 %.1f 98 %.1f 122 L 164 122 L 164 58 Z" fill="#272423"/>
			<path d="M %.1f 96 L 164 96 L 164 122 L %.1f 122 Z" fill="#1B1918"/>
			""" % [split_x, split_x - 6.0, split_x + 5.0, split_x - 2.0, split_x - 2.0, split_x - 2.0]
		"cou_blanc":
			var split_x2: float = rng.randf_range(98.0, 112.0)
			markings_xml = """
			<path d="M %.1f 58 C %.1f 76 %.1f 98 %.1f 122 L 164 122 L 164 58 Z" fill="#F2ECE1"/>
			<path d="M %.1f 60 C %.1f 78 %.1f 100 %.1f 122" fill="none" stroke="#C89B6E" stroke-width="6.0"/>
			""" % [
				split_x2, split_x2 - 5.0, split_x2 + 4.0, split_x2,
				split_x2 - 2.0, split_x2 - 7.0, split_x2 + 2.0, split_x2 - 2.0,
			]
		"boer_shoulder":
			var neck_x: float = rng.randf_range(128.0, 138.0)
			markings_xml = """
			<path d="M %.1f 60 C %.1f 78 %.1f 102 %.1f 122 L 164 122 L 164 60 Z" fill="%s"/>
			""" % [neck_x, neck_x - 8.0, neck_x - 4.0, neck_x + 2.0, str(spec["neck"])]
		"dappled_spots":
			var spots: Array = []
			for i in 6:
				var sx: float = rng.randf_range(58.0, 144.0)
				var sy: float = rng.randf_range(70.0, 110.0)
				var rx: float = rng.randf_range(8.5, 16.5)
				var ry: float = rng.randf_range(6.5, 12.5)
				var col: String = "#F5EFE2" if (i % 2 == 0) else "#4A2818"
				spots.append('<ellipse cx="%.1f" cy="%.1f" rx="%.1f" ry="%.1f" fill="%s"/>' % [sx, sy, rx, ry, col])
			markings_xml = "\n".join(spots)
		"tricolor_calico":
			var p1x: float = rng.randf_range(68.0, 92.0)
			var p2x: float = rng.randf_range(108.0, 134.0)
			markings_xml = """
			<ellipse cx="%.1f" cy="84.0" rx="20.0" ry="15.0" fill="#D68A40"/>
			<ellipse cx="%.1f" cy="96.0" rx="18.0" ry="14.0" fill="#F7F3E8"/>
			<ellipse cx="%.1f" cy="74.0" rx="13.0" ry="9.5" fill="#F7F3E8"/>
			""" % [p1x, p2x, (p1x + p2x) * 0.5]
		"chamoisee_dorsal":
			markings_xml = """
			<path d="M 52 65 C 82 66 122 66 152 65 L 152 73 C 122 74 82 74 52 73 Z" fill="#221E1C"/>
			<path d="M 134 65 C 130 82 132 102 138 118 L 145 118 C 140 102 138 82 142 65 Z" fill="#221E1C" opacity="0.65"/>
			"""
		"swiss_flank":
			markings_xml = """
			<ellipse cx="62.0" cy="104.0" rx="16.0" ry="12.0" fill="#F3EEE3"/>
			<ellipse cx="142.0" cy="106.0" rx="12.0" ry="10.0" fill="#F3EEE3"/>
			"""
		"agouti_frosted":
			markings_xml = """
			<ellipse cx="98.0" cy="84.0" rx="34.0" ry="14.0" fill="#B2B5BA" opacity="0.55"/>
			<path d="M 52 65 C 82 66 122 66 152 65 L 152 71 C 122 72 82 72 52 71 Z" fill="#3A3C40"/>
			"""
		"palomino_blanket":
			var bl_x: float = rng.randf_range(76.0, 98.0)
			markings_xml = """
			<ellipse cx="%.1f" cy="74.0" rx="28.0" ry="12.0" fill="#FAF0D7" opacity="0.85"/>
			""" % bl_x
		"roan_flecked":
			var flecks: Array = []
			for i in 8:
				var fx: float = rng.randf_range(58.0, 144.0)
				var fy: float = rng.randf_range(72.0, 106.0)
				flecks.append('<ellipse cx="%.1f" cy="%.1f" rx="6.5" ry="4.2" fill="#EFE5D4" opacity="0.75"/>' % [fx, fy])
			markings_xml = "\n".join(flecks)

	return """<svg xmlns="http://www.w3.org/2000/svg" width="224" height="168" viewBox="0 -8 224 168">
  <defs>
    <clipPath id="torso_clip">
      <path d="M47 88 C47 71 60 64 78 65 C98 66 116 66 134 65 C148 65 156 74 156 89 C156 105 147 118 130 118 L74 118 C56 118 47 106 47 88 Z"/>
    </clipPath>
  </defs>
  <g stroke-linecap="round" stroke-linejoin="round">
    <path d="M53 81 C42 75 34 62 37 52 C40 47 47 51 50 58 C53 53 58 57 58 65 C59 72 57 78 53 81 Z" fill="%s" stroke="#2B211B" stroke-width="2.4"/>
    <path d="M47 88 C47 71 60 64 78 65 C98 66 116 66 134 65 C148 65 156 74 156 89 C156 105 147 118 130 118 L74 118 C56 118 47 106 47 88 Z" fill="%s"/>
    <g clip-path="url(#torso_clip)">
      <path d="M49 95 C64 102 138 102 154 94 C153 108 144 117 130 117 L74 117 C58 117 50 108 49 95 Z" fill="%s"/>
      %s
      <path d="M62 67 C85 68 118 68 140 67" fill="none" stroke="%s" stroke-width="2.5" opacity="0.75"/>
    </g>
    <path d="M47 88 C47 71 60 64 78 65 C98 66 116 66 134 65 C148 65 156 74 156 89 C156 105 147 118 130 118 L74 118 C56 118 47 106 47 88 Z" fill="none" stroke="#2B211B" stroke-width="2.6"/>
    <path d="M146 82 Q151 86 147 91 M64 84 Q60 89 65 93" fill="none" stroke="#2B211B" stroke-width="1.6" opacity="0.45"/>
  </g>
</svg>""" % [
		str(spec["tail"]),
		str(spec["body"]),
		str(spec["belly"]),
		markings_xml,
		str(spec["back_hi"]),
	]


static func _make_head_svg(spec: Dictionary, _rng: RandomNumberGenerator) -> String:
	var fmark: String = str(spec.get("face_mark", "none"))
	var face_xml: String = ""
	match fmark:
		"white_blaze":
			face_xml = """
			<path d="M166 39 C175 43 185 52 191 63 L185 67 C179 56 170 47 161 43 Z" fill="#F7F3EA"/>
			"""
		"swiss_stripes":
			face_xml = """
			<path d="M156 49 C168 51 180 57 188 64" fill="none" stroke="#F4EFE4" stroke-width="3.4"/>
			<path d="M156 64 C168 68 178 72 186 74" fill="none" stroke="#F4EFE4" stroke-width="2.8"/>
			"""
		"dark_mask":
			face_xml = """
			<path d="M162 42 C173 45 184 54 191 64 C185 72 175 74 165 69 Z" fill="#241F1D" opacity="0.72"/>
			"""
		"frosted_snout":
			face_xml = """
			<ellipse cx="160.0" cy="46.0" rx="7.5" ry="4.5" fill="#F5EFE2"/>
			<ellipse cx="176.0" cy="69.0" rx="8.0" ry="5.5" fill="#F5EFE2"/>
			"""
		"white_poll":
			face_xml = """
			<ellipse cx="163.0" cy="42.5" rx="8.5" ry="4.5" fill="#F6F2E8"/>
			"""
		"tan_cheeks":
			face_xml = """
			<ellipse cx="168.0" cy="69.0" rx="10.0" ry="5.5" fill="#C89B6E" opacity="0.75"/>
			"""

	return """<svg xmlns="http://www.w3.org/2000/svg" width="224" height="168" viewBox="0 -8 224 168">
  <g transform="translate(140 86) scale(1.15) translate(-140 -86)" stroke-linecap="round" stroke-linejoin="round">
    <path d="M151 44 C145 25 133 17 125 18 C136 27 141 36 143 47 Z" fill="%s" stroke="#2B211B" stroke-width="2.0"/>
    <path d="M135 75 C139 61 145 50 151 45 L167 55 C163 68 159 80 154 90 C146 90 138 84 135 75 Z" fill="%s" stroke="#2B211B" stroke-width="2.2"/>
    <path d="M139 81 C146 77 153 73 158 70 L154 89 C147 89 142 85 139 81 Z" fill="%s"/>
    <path d="M161 41 C156 20 144 11 136 12 C147 22 151 32 153 44 Z" fill="%s" stroke="#2B211B" stroke-width="2.1"/>
    <path d="M146 21 Q150 20 152 23 M150 29 Q154 28 156 31" fill="none" stroke="#2B211B" stroke-width="1.3"/>
    <path d="M150 47 C156 38 168 34 177 40 C184 45 190 55 194 63 C197 69 195 77 189 82 C183 85 172 85 165 81 C157 77 151 69 149 60 C148 55 148 50 150 47 Z" fill="%s" stroke="#2B211B" stroke-width="2.2"/>
    <path d="M152 67 C160 76 172 80 188 81 C182 85 171 85 164 81 C157 77 153 72 152 67 Z" fill="%s"/>
    %s
    <path d="M182 63 C188 60 193 62 195 67 C196 73 193 79 187 82 C182 83 179 79 179 74 C179 69 180 65 182 63 Z" fill="%s"/>
    <path d="M150 47 C156 38 168 34 177 40 C184 45 190 55 194 63 C197 69 195 77 189 82 C183 85 172 85 165 81 C157 77 151 69 149 60" fill="none" stroke="#2B211B" stroke-width="2.2"/>
    <path d="M153 51 C142 47 132 46 128 50 C126 53 132 59 142 61 C147 62 152 61 154 58 Z" fill="%s" stroke="#2B211B" stroke-width="2.0"/>
    <path d="M150 53 C142 51 135 51 133 53 C134 56 141 58 149 58 Z" fill="%s"/>
    <ellipse cx="167" cy="57.0" rx="8.8" ry="6.2" fill="#F7F2E4" stroke="#2B211B" stroke-width="1.9"/>
    <ellipse cx="167" cy="57.6" rx="7.0" ry="4.6" fill="%s"/>
    <rect x="161.8" y="56.6" width="10.4" height="3.2" rx="1.1" fill="#1E1815"/>
    <path d="M158.0 57.2 C158.2 49.6 175.8 49.6 176.0 57.5 Z" fill="%s" stroke="#2B211B" stroke-width="1.9"/>
    <path d="M157.4 57.1 L176.6 57.6" fill="none" stroke="#2B211B" stroke-width="2.2"/>
    <path d="M160.5 64.2 Q167.0 65.8 173.5 64.0" fill="none" stroke="#2B211B" stroke-width="1.3" opacity="0.55"/>
    <path d="M189.5 68.5 C191 67.5 192.5 68.5 191.5 70.5" fill="none" stroke="#2B211B" stroke-width="1.9"/>
    <path d="M183.0 76.2 L192.5 75.8" fill="none" stroke="#2B211B" stroke-width="1.8"/>
  </g>
</svg>""" % [
		str(spec["horn_far"]),
		str(spec["neck"]),
		str(spec["neck_shade"]),
		str(spec["horn_near"]),
		str(spec["head"]),
		str(spec["head_shade"]),
		face_xml,
		str(spec["muzzle"]),
		str(spec["ear"]),
		str(spec["ear_in"]),
		str(spec["iris"]),
		str(spec["eyelid"]),
	]


static func _make_jaw_svg(spec: Dictionary) -> String:
	return """<svg xmlns="http://www.w3.org/2000/svg" width="224" height="168" viewBox="0 -8 224 168">
  <g transform="translate(140 86) scale(1.15) translate(-140 -86)" stroke-linecap="round" stroke-linejoin="round">
    <path d="M176 82 C175 91 177 99 182 104 C184 98 185 92 184 88 C186 91 187 95 186 99 C189 94 189 87 187 82 Z" fill="%s" stroke="#2B211B" stroke-width="1.9"/>
    <path d="M181 79.5 Q186.5 81.5 192 78.5" fill="none" stroke="#2B211B" stroke-width="2.0"/>
  </g>
</svg>""" % [str(spec["beard"])]


static func _make_blink_svg(spec: Dictionary) -> String:
	return """<svg xmlns="http://www.w3.org/2000/svg" width="224" height="168" viewBox="0 -8 224 168">
  <g transform="translate(140 86) scale(1.15) translate(-140 -86)" stroke-linecap="round" stroke-linejoin="round">
    <ellipse cx="167" cy="56.5" rx="8.8" ry="6.4" fill="%s" stroke="#2B211B" stroke-width="1.8"/>
    <path d="M159 57.5 Q167 62.5 175 57.5" fill="none" stroke="#2B211B" stroke-width="2.0"/>
  </g>
</svg>""" % [str(spec["eyelid"])]


static func _make_leg_svg(spec: Dictionary, is_near: bool, rng: RandomNumberGenerator) -> String:
	var leg_col: String = str(spec["leg_near"] if is_near else spec["leg_far"])
	var sock_col: String = str(spec.get("sock", ""))
	var hoof_col: String = str(spec["hoof"])
	var sock_xml: String = ""
	if sock_col != "":
		var sock_y: float = rng.randf_range(123.0, 128.0)
		sock_xml = """<path d="M 1.4 %.1f L 11.6 %.1f L 10.8 139.0 L 2.2 139.0 Z" fill="%s"/>""" % [sock_y, sock_y, sock_col]
	return """<svg xmlns="http://www.w3.org/2000/svg" width="17" height="41" viewBox="-2 108 17 41">
  <g stroke-linecap="round" stroke-linejoin="round">
    <path d="M0.5 110 C0.5 120 1.8 130 2.2 139 L10.8 139 C11.2 130 12.5 120 12.5 110 Z" fill="%s"/>
    %s
    <path d="M0.5 110 C0.5 120 1.8 130 2.2 139 L10.8 139 C11.2 130 12.5 120 12.5 110 Z" fill="none" stroke="#2B211B" stroke-width="2.0"/>
    <path d="M2 138.5 L11 138.5 L12.2 146.5 C9.2 147.2 7.5 145.5 6.8 143.5 C6.2 145.5 4.2 147.2 1 146.5 Z" fill="%s" stroke="#2B211B" stroke-width="1.8"/>
  </g>
</svg>""" % [leg_col, sock_xml, hoof_col]
