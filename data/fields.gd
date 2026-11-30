## Every field in the game, in the order the herd visits them.
##
## To add a field: duplicate a .tres file in data/fields/, edit it in the
## Inspector, add it to this list, and set next_field_text on the field
## before it.
class_name Fields

const ALL: Array = [
	preload("res://data/fields/backyard.tres"),
	preload("res://data/fields/old_meadow.tres"),
	preload("res://data/fields/orchard.tres"),
	preload("res://data/fields/riverbank.tres"),
	preload("res://data/fields/village_edge.tres"),
	preload("res://data/fields/golf_course.tres"),
]
