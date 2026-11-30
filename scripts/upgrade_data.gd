## One upgrade in the tech tree.
##
## Each upgrade is saved as a .tres file in data/upgrades/. Double-click one in
## the FileSystem panel to change its cost or effect in the Inspector.
class_name UpgradeData
extends Resource

## Unique name used in code and in other upgrades' "requires" lists.
@export var id: String = ""
## Name shown on the button.
@export var display_name: String = ""
## Shown when you hover the button.
@export_multiline var description: String = ""
## Tech-tree branch (Legs, Mouth, Belly, Herd, Instincts, Pasture, Weeds). Sets the card's colour.
@export var branch: String = ""
## Which stat in game.gd's BASE_STATS this upgrade changes.
@export var stat: String = ""
## "add": the stat goes up by `amount` per level.
## "multiply": the stat is multiplied by (1 + amount) per level.
@export_enum("add", "multiply") var mode: String = "add"
@export var amount: float = 0.0
## Cost of the first level.
@export var base_cost: float = 10.0
## Each level costs this many times more than the last (1.5 = +50%).
@export var cost_growth: float = 1.5
@export var max_level: int = 5
## Ids of upgrades you must own before this one appears.
@export var requires: PackedStringArray = PackedStringArray()
## The field where this upgrade first appears (0 = the first field).
@export var min_field: int = 0
