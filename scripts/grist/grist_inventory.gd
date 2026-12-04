extends Node
## Autoload singleton (name it GristInventory). Single owner of the amount of each Grist type.
## Static data (types, drop tables, icons) stays in the Grist class.
## Persistence goes through the SaveManager autoload.

signal grist_changed(type: String)  ## type is "" when everything changed (reset).

var counts: Dictionary = {}


func _ready() -> void:
	_load()


func get_count(type: String) -> int:
	return int(counts.get(type, 0))


func add(type: String, amount: int = 1) -> void:
	if not Grist.TYPES.has(type):
		return
	counts[type] = maxi(0, get_count(type) + amount)
	SaveManager.save_grist(counts)
	grist_changed.emit(type)

func spend(type: String, amount: int = 1) -> bool:
	if get_count(type)<amount:
		return false
	else:
		counts.set(type, counts.get(type)-amount)
		grist_changed.emit(type)
		return true


func reset() -> void:
	for t in Grist.ORDER:
		counts[t] = 0
	SaveManager.save_grist(counts)
	grist_changed.emit("")


func _load() -> void:
	var saved: Dictionary = SaveManager.get_grist_data()
	for t in Grist.ORDER:
		counts[t] = maxi(0, int(saved.get(t, 0)))
