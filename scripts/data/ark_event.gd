class_name ArkEvent
extends Resource

## Evento/crise disparado durante um ciclo na Fase 2 com diálogos profundos em múltiplas falas
## (estilo Detroit: Become Human), escolhas com consequências reais e mini-games com dificuldade dinâmica.

@export var id: String = ""
@export var title: String = ""
@export var room_id: String = "cafeteria" # lab, medbay, command, reactor, cafeteria, hydroponics
@export var description: String = ""
@export var is_emergency: bool = false
@export var dialogue_lines: Array[Dictionary] = [] # [{"speaker": "", "role": "", "color": "#...", "text": ""}]
@export var options: Array[Dictionary] = []

# Configuração opcional de Mini-Game interativo
@export var minigame_type: String = "" # "", "wires", "distributor", "reactor_seq", "valves"
@export var minigame_specialist_tags: Array[String] = []
@export var minigame_success: Dictionary = {}
@export var minigame_fail: Dictionary = {}
