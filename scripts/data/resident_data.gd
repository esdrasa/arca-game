class_name ResidentData
extends Resource

## Representa um cidadão (ou dupla, como Pai e Filha) avaliado no Ato 1 e vivo no Ato 2.

@export var id: String = ""
@export var display_name: String = ""
@export var age: int = 30
@export var profession: String = ""
@export var profession_tag: String = "citizen" # nuclear_scientist, computer_scientist, biologist, artist, medic, engineer, politician, charismatic_leader, family_terminal, citizen
@export var faction: String = "Independente"
@export var doc_status: String = "VÁLIDO"
@export var radiation_msv: float = 0.2
@export var quote: String = ""
@export var interrogate_reply: String = ""
@export var dossier_note: String = ""
@export var hidden_traits: Array[String] = [] # spy, contaminated, corrupt, inspiring, terminal_illness, future_despot, bone_marrow_match
@export var bribe_supplies: int = 0
@export var preferred_room: String = "cafeteria" # lab, medbay, command, reactor, cafeteria, hydroponics
@export var portrait_path: String = ""
@export var is_pair: bool = false # Ex.: Pai carregando a criança doente
@export var station_group_size: int = 1 # 1 ou 2 pessoas esperando juntas na estação
@export var threat_kind: String = "" # "", "invader", "rad_dog", "rad_rat"
# Sinais visuais inspecionáveis no corpo/rosto (estilo Quarantine Zone):
# Contaminação: "red_eyes", "green_tint", "neck_rash", "mouth_bleed", "tremor"
# Espião/Infiltrado: "shifty_eyes", "hidden_wire", "cold_sweat", "concealed_device"
# Benignos (falsos positivos): "freckles", "minor_bruise", "tired_eyes", "minor_nosebleed"
@export var visual_signs: Array[String] = []

# Aparência pixel-art modular (usada nos personagens dentro da Arca e fallback de retrato)
@export var skin_color: Color = Color(0.84, 0.69, 0.58)
@export var hair_color: Color = Color(0.18, 0.14, 0.12)
@export var suit_color: Color = Color(0.26, 0.32, 0.36)
@export var accent_color: Color = Color(0.78, 0.66, 0.30)
@export var has_glasses: bool = false
@export var has_hat: bool = false
@export var has_guitar: bool = false

# Estado dinâmico na Fase 2
var alive: bool = true
var personal_morale: int = 70
var exposed: bool = false
var despot_power: int = 0 # Cresce para o líder carismático estilo Duna
var daughter_comforted: bool = false


func has_trait(trait_name: String) -> bool:
	return hidden_traits.has(trait_name)
