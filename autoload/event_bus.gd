extends Node

## Barramento global de sinais para desacoplar HUD, salas e eventos da Arca.

signal resources_changed()
signal room_selected(room_id: String)
signal crisis_started(room_id: String, event_data: ArkEvent)
signal crisis_resolved(room_id: String, outcome_text: String)
