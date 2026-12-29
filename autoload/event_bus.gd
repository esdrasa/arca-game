extends Node

## Barramento global de sinais para desacoplar UI, salas, moradores e eventos.

signal resources_changed()
signal room_selected(room_id: String)
signal camera_reset_requested()
signal crisis_started(room_id: String, event_data: ArkEvent)
signal crisis_resolved(room_id: String, outcome_text: String)
signal resident_status_changed(resident_id: String, new_state: String)
