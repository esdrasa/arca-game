class_name ResidentData
extends Resource

## Representa um cidadão avaliado no Ato 1 e instanciado fisicamente no Ato 2.

@export var id: String = ""
@export var display_name: String = ""
@export var age: int = 30
@export var profession: String = ""
@export var profession_tag: String = "citizen" # nuclear_scientist, biologist, artist, medic, engineer, politician, citizen
@export var faction: String = "Independente"
@export var doc_status: String = "VÁLIDO"
@export var radiation_msv: float = 0.2
@export var quote: String = ""
@export var interrogate_reply: String = ""
@export var dossier_note: String = ""
@export var hidden_traits: Array[String] = [] # spy, contaminated, corrupt, inspiring
@export var bribe_supplies: int = 0
@export var preferred_room: String = "cafeteria" # lab, medbay, reactor, cafeteria

# Aparência pixel-art modular
@export var skin_color: Color = Color(0.88, 0.72, 0.60)
@export var hair_color: Color = Color(0.20, 0.14, 0.10)
@export var suit_color: Color = Color(0.32, 0.45, 0.56)
@export var accent_color: Color = Color(0.85, 0.78, 0.35)
@export var has_glasses: bool = false
@export var has_hat: bool = false
@export var has_guitar: bool = false

# Estado dinâmico na Fase 2
var alive: bool = true
var personal_morale: int = 70
var exposed: bool = false


func has_trait(trait_name: String) -> bool:
	return hidden_traits.has(trait_name)
