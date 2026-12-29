class_name ArkEvent
extends Resource

## Evento/crise disparado durante um ciclo na Fase 2 com foco automático de câmera na sala.

@export var id: String = ""
@export var title: String = ""
@export var room_id: String = "cafeteria" # lab, medbay, reactor, cafeteria
@export var description: String = ""
@export var is_emergency: bool = false
@export var options: Array[Dictionary] = []
# Cada opção:
# {
#   "label": String,
#   "required_profession": String (opcional),
#   "delta_power": int,
#   "delta_supplies": int,
#   "delta_morale": int,
#   "delta_politics": int,
#   "delta_contamination": int,
#   "auth_delta": int,
#   "demo_delta": int,
#   "exposes_spy": bool,
#   "outcome": String
# }
