## Hats bought with Cud in the Barn's Hat Rack tab.
## Each hat sits on the goat's head in both 2D and 3D and grants a unique gameplay perk!
class_name Hats

const ALL: Array = [
	{
		"id": "straw_hat",
		"name": "Straw Sun-Hat",
		"price": 150,
		"perk": "+25% Munch Speed & +15% Walk Speed",
		"eat_mult": 1.25,
		"speed_mult": 1.15,
		"texture": preload("res://assets/hats/straw_hat.svg"),
	},
	{
		"id": "traffic_cone",
		"name": "Safety Cone",
		"price": 500,
		"perk": "+35% Chomp Radius & +1 Rock Smash",
		"radius_mult": 1.35,
		"rock_bonus": 1,
		"texture": preload("res://assets/hats/traffic_cone.svg"),
	},
	{
		"id": "flower_crown",
		"name": "Flower Crown",
		"price": 1600,
		"perk": "+45% Cud Value from all grass",
		"value_mult": 1.45,
		"texture": preload("res://assets/hats/flower_crown.svg"),
	},
	{
		"id": "beanie",
		"name": "Cozy Beanie",
		"price": 6000,
		"perk": "+60% Belly Capacity & 2x Blarf Speed",
		"belly_mult": 1.60,
		"barf_speed": 2.0,
		"texture": preload("res://assets/hats/beanie.svg"),
	},
	{
		"id": "party_hat",
		"name": "Party Hat",
		"price": 28000,
		"perk": "2x Pet Boost Duration & Cheers Nearby Goats",
		"pet_dur_mult": 2.0,
		"party_aura": true,
		"texture": preload("res://assets/hats/party_hat.svg"),
	},
	{
		"id": "top_hat",
		"name": "Gentleman Top Hat",
		"price": 180000,
		"perk": "+85% Cud Value & +30% Munch Speed",
		"value_mult": 1.85,
		"eat_mult": 1.30,
		"texture": preload("res://assets/hats/top_hat.svg"),
	},
	{
		"id": "propeller_cap",
		"name": "Propeller Cap",
		"price": 1200000,
		"perk": "+65% Trot Speed & +40% Chomp Radius",
		"speed_mult": 1.65,
		"radius_mult": 1.40,
		"texture": preload("res://assets/hats/propeller_cap.svg"),
	},
	{
		"id": "crown",
		"name": "Royal Crown",
		"price": 15000000,
		"perk": "2x All Stats (Speed, Munch, Belly & Value)!",
		"speed_mult": 2.0,
		"eat_mult": 2.0,
		"radius_mult": 1.50,
		"belly_mult": 2.0,
		"value_mult": 2.0,
		"texture": preload("res://assets/hats/crown.svg"),
	},
]


static func find(hat_id: String) -> Dictionary:
	for hat: Dictionary in ALL:
		if hat["id"] == hat_id:
			return hat
	return {}


static func perk_text(hat_id: String) -> String:
	var h: Dictionary = find(hat_id)
	return str(h.get("perk", "")) if not h.is_empty() else ""
