class_name ArkEvent
extends Resource

## Evento/crise disparado durante um ciclo na Fase 2 com foco automático de câmera na sala.
## Pode ser um dilema político/moral (options) OU uma emergência interativa com mini-game
## estilo Among Us / Keep Talking and Nobody Explodes (minigame_type).

@export var id: String = ""
@export var title: String = ""
@export var room_id: String = "cafeteria" # lab, medbay, reactor, cafeteria
@export var description: String = ""
@export var is_emergency: bool = false
@export var options: Array[Dictionary] = []

# Configuração opcional de Mini-Game interativo
@export var minigame_type: String = "" # "", "wires", "distributor", "reactor_seq", "valves"
@export var minigame_specialist_tags: Array[String] = []
@export var minigame_success: Dictionary = {}
@export var minigame_fail: Dictionary = {}
