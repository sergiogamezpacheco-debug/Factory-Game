extends Node
## Flujo de partida: qué nivel se juega y su estado.

const LEVEL_PATH: String = "res://data/levels/level_001.json"


func new_game() -> PuzzleState:
	var level: LevelData = LevelData.load_level(LEVEL_PATH)
	assert(level != null and level.validate().is_empty(), "Nivel inválido")
	return PuzzleState.new(level)
