## Names, realistic breeds, coat descriptions, and personality quirks for your 6 goats.
class_name HerdData

const NAMES: Array = [
	"Barnaby", "Clover", "Bramble", "Hazel", "Gideon", "Mabel", "Otis", "Fern", "Jasper", "Olive",
	"Gary", "Doris", "Kevin", "Brenda", "Steve", "Margaret", "Dennis", "Linda", "Barry", "Sharon",
	"Nigel", "Pam", "Gordon", "Susan", "Clive", "Janet", "Derek", "Carol", "Trevor", "Glenda",
	"Howard", "Maureen", "Keith", "Beryl", "Malcolm", "Wendy", "Roger", "Pauline", "Colin", "Shirley",
	"Graham", "Hilda", "Terry", "Joan", "Martin", "Edna", "Neil", "Valerie", "Alan", "Rita",
]

## Each of the 12 realistic goat coats is a breed with its own look and specialty.
const BREEDS: Dictionary = {
	"saanen": {
		"name": "Saanen Cream",
		"coat_desc": "Warm ivory dairy coat, pink muzzle",
		"specialty": "All-rounder (+10% speed & belly)",
		"speed": 1.1, "belly": 1.1, "eats_weeds": false, "weed_value": 1.0,
	},
	"boer": {
		"name": "Boer Red-Pied",
		"coat_desc": "White body, chestnut-red head & white blaze",
		"specialty": "Heavy grazer (+35% belly size)",
		"speed": 1.0, "belly": 1.35, "eats_weeds": false, "weed_value": 1.0,
	},
	"valais": {
		"name": "Valais Blackneck",
		"coat_desc": "Black front saddle, snowy white hindquarters",
		"specialty": "Alpine trekker (+25% walking speed)",
		"speed": 1.25, "belly": 1.0, "eats_weeds": false, "weed_value": 1.0,
	},
	"dutch_belted": {
		"name": "Dutch Belted",
		"coat_desc": "Espresso black with crisp white middle belt",
		"specialty": "Belted sprinter (+20% speed, +15% belly)",
		"speed": 1.2, "belly": 1.15, "eats_weeds": false, "weed_value": 1.0,
	},
	"nubian_spotted": {
		"name": "Spotted Nubian",
		"coat_desc": "Russet coat with cream & chocolate dapples",
		"specialty": "Forager (eats weeds early, +25% weed value)",
		"speed": 1.05, "belly": 1.1, "eats_weeds": true, "weed_value": 1.25,
	},
	"toggenburg": {
		"name": "Toggenburg Swiss",
		"coat_desc": "Cocoa taupe with white Swiss face stripes & socks",
		"specialty": "Big belly (+40% belly capacity)",
		"speed": 0.95, "belly": 1.4, "eats_weeds": false, "weed_value": 1.0,
	},
	"oberhasli": {
		"name": "Oberhasli Bay",
		"coat_desc": "Mahogany bay with black dorsal stripe & stockings",
		"specialty": "Mountain dash (+22% speed, +20% weed value)",
		"speed": 1.22, "belly": 1.05, "eats_weeds": false, "weed_value": 1.2,
	},
	"alpine_cou_blanc": {
		"name": "Alpine Cou Blanc",
		"coat_desc": "Silver-white front quarters, raven-slate back",
		"specialty": "Agile grazer (+18% speed, +18% belly)",
		"speed": 1.18, "belly": 1.18, "eats_weeds": false, "weed_value": 1.0,
	},
	"nigerian_tricolor": {
		"name": "Tricolor Calico",
		"coat_desc": "Black, golden-caramel & white calico patches",
		"specialty": "Clover hunter (eats weeds early, +30% weed value)",
		"speed": 1.12, "belly": 1.05, "eats_weeds": true, "weed_value": 1.3,
	},
	"pygmy_agouti": {
		"name": "Silver Agouti",
		"coat_desc": "Frosted silver-grey coat with charcoal points",
		"specialty": "Compact & quick (+28% speed)",
		"speed": 1.28, "belly": 0.95, "eats_weeds": false, "weed_value": 1.0,
	},
	"kiko_gold": {
		"name": "Palomino Kiko",
		"coat_desc": "Honey-gold coat with flaxen back & cream socks",
		"specialty": "Weed lover (eats weeds early, +25% weed value)",
		"speed": 1.08, "belly": 1.12, "eats_weeds": true, "weed_value": 1.25,
	},
	"damascus_roan": {
		"name": "Damascus Roan",
		"coat_desc": "Deep auburn-chestnut with cream roan flecking",
		"specialty": "Hearty stomach (+30% belly, +10% speed)",
		"speed": 1.1, "belly": 1.3, "eats_weeds": false, "weed_value": 1.15,
	},
	# Legacy aliases mapped cleanly:
	"caramel": {
		"name": "Palomino Kiko",
		"coat_desc": "Honey-gold coat with flaxen back & cream socks",
		"specialty": "Weed lover (eats weeds early, +25% weed value)",
		"speed": 1.08, "belly": 1.12, "eats_weeds": true, "weed_value": 1.25,
	},
	"black": {
		"name": "Dutch Belted",
		"coat_desc": "Espresso black with crisp white middle belt",
		"specialty": "Belted sprinter (+20% speed, +15% belly)",
		"speed": 1.2, "belly": 1.15, "eats_weeds": false, "weed_value": 1.0,
	},
}

const QUIRKS: Array = [
	{"id": "stares", "text": "Stares into the distance, then gets a 2x eating burst."},
	{"id": "picky", "text": "Picky eater. +15% value from dense grass and flowers."},
	{"id": "restless", "text": "Restless. Changes spots often and walks 8% faster."},
	{"id": "bottomless", "text": "Bottomless. 15% bigger belly."},
	{"id": "speedy", "text": "Speedy. 10% faster."},
	{"id": "unbothered", "text": "Unbothered. Walks at full speed in thick grass."},
]


static func random_name(taken: Array) -> String:
	var free: Array = []
	for candidate: String in NAMES:
		if not taken.has(candidate):
			free.append(candidate)
	if free.is_empty():
		return "%s %d" % [NAMES.pick_random(), taken.size()]
	return free.pick_random()


static func random_quirk() -> String:
	var quirk: Dictionary = QUIRKS.pick_random()
	return quirk["id"]


static func quirk_text(quirk_id: String) -> String:
	for quirk: Dictionary in QUIRKS:
		if quirk["id"] == quirk_id:
			return quirk["text"]
	return ""
