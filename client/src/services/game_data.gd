extends Node
## Autoload "GameData": rules, motion timings and the level index, loaded once.

var rules: RulesConfig
var motion: MotionConfig
var levels: Array[Dictionary] = []


func _ready() -> void:
	rules = DataLoader.load_rules()
	motion = MotionConfig.load_default()
	levels = DataLoader.list_levels()


func load_level(index: int) -> LevelData:
	return DataLoader.load_level(levels[index]["path"], rules)
