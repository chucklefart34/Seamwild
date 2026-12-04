class_name EventData
extends Resource
## A Curio: a short story beat with choices. One .tres per event in res://data/events/.

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var body: String = ""
## Acts this event can appear in (empty = any).
@export var acts: PackedInt32Array = PackedInt32Array()
## EventOptionData list. Untyped for .tres robustness.
@export var options: Array = []


func get_options() -> Array[EventOptionData]:
	var out: Array[EventOptionData] = []
	for entry: Variant in options:
		if entry is EventOptionData:
			out.append(entry)
	return out
