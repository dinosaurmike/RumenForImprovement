## Settings for one field. Each field is a .tres file in data/fields/, so you
## can change its size, grass, weeds and obstacles in the Inspector.
class_name FieldData
extends Resource

@export var field_name: String = "Backyard patch"
## Button text shown once this field is cleared (leave empty for the last field).
@export var next_field_text: String = ""
@export var cols: int = 100
@export var rows: int = 70
@export var cell_size: float = 8.0
## How thick the grass is. 3 means each patch takes three times as much
## eating to clear, and pays three times the Cud.
@export var grass_height: float = 1.0
## Share of the field covered in weed clumps (0 = none).
@export_range(0.0, 0.6) var weed_coverage: float = 0.0
## Share of the field covered in dense, lush grass that's worth more Cud.
@export_range(0.0, 0.4) var dense_coverage: float = 0.08
## Rocks block grass until you smash them with Headbutt.
@export var rocks: int = 0
## Trees are permanent obstacles that drop apples.
@export var trees: int = 0
## Bushes and hedges are permanent obstacles.
@export var bushes: int = 0
## A river splits the field until you build the Bridge.
@export var river: bool = false
## Prize flowerbeds: very valuable grass.
@export var flowerbeds: int = 0
## Sand bunkers: no grass, no walking.
@export var bunkers: int = 0
## A pond in the middle of the field.
@export var pond: bool = false
## Clear the field within this many minutes for a second star (60% of it for a third).
@export var par_minutes: float = 8.0
## Which background music loop plays here.
@export var music_track: int = 0
## The farmer's note shown when the herd arrives (an id from scripts/notes.gd).
@export var arrival_note: String = ""
## Changes where weeds, dense grass and obstacles go.
@export var random_seed: int = 1
