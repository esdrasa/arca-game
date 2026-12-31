class_name Tags
extends RefCounted

## Constantes tipadas para traits, profissões, ameaças e finais — evita erros silenciosos de digitação.

# Traits ocultos e visíveis
const TRAIT_CONTAMINATED: String = "contaminated"
const TRAIT_SPY: String = "spy"
const TRAIT_TERMINAL_ILLNESS: String = "terminal_illness"
const TRAIT_FUTURE_DESPOT: String = "future_despot"
const TRAIT_CORRUPT: String = "corrupt"
const TRAIT_BONE_MARROW: String = "bone_marrow_match"

# Profissões / tags de especialista
const PROF_MEDIC: String = "medic"
const PROF_NUCLEAR: String = "nuclear_scientist"
const PROF_CS: String = "computer_scientist"
const PROF_ENGINEER: String = "engineer"
const PROF_BIOLOGIST: String = "biologist"
const PROF_ARTIST: String = "artist"
const PROF_POLITICIAN: String = "politician"
const PROF_RELIGIOUS: String = "religious"
const PROF_FAMILY: String = "family_terminal"

# Ameaças rápidas na Fase 1
const THREAT_MANIAC: String = "maniac"
const THREAT_RAD_DOG: String = "rad_dog"
const THREAT_RAD_RAT: String = "rad_rat"

# IDs dos 6 finais oficiais (usados em GameState + SaveManager + Galeria)
const ENDING_MIRACLE_CURE: String = "miracle_cure"
const ENDING_RADIOACTIVE: String = "radioactive_doomed"
const ENDING_SOLITARY: String = "solitary_chaos"
const ENDING_TECHNOCRAT: String = "technocratic_despot"
const ENDING_PEACE: String = "fragile_peace"
const ENDING_ASH: String = "ash_survivors"

const ALL_ENDINGS: Array[Dictionary] = [
	{
		"id": ENDING_MIRACLE_CURE,
		"title": "O Milagre da Arca #04 (SECRETO)",
		"hint": "Salve a criança doente, embarque uma médica e um doador compatível e vença a cirurgia no Ciclo 9.",
		"color": Color(0.42, 0.98, 0.82)
	},
	{
		"id": ENDING_PEACE,
		"title": "Novo Amanhecer — Paz Até Quando?",
		"hint": "Assine a Carta da Paz Livre ou mantenha decisões democráticas com boa moral e 4+ vivos.",
		"color": Color(0.38, 0.94, 0.76)
	},
	{
		"id": ENDING_TECHNOCRAT,
		"title": "A Pax Tecnocrática",
		"hint": "Proclame a Pax Tecnocrática ou deixe o líder carismático/autoritarismo dominar a Arca.",
		"color": Color(0.98, 0.68, 0.22)
	},
	{
		"id": ENDING_ASH,
		"title": "Sobreviventes das Cinzas",
		"hint": "Chegue ao fim dos 12 ciclos com equilíbrio pragmático sem assinar nenhum pacto extremo.",
		"color": Color(0.68, 0.84, 0.96)
	},
	{
		"id": ENDING_SOLITARY,
		"title": "Os Últimos Náufragos",
		"hint": "Sobreviva aos 12 ciclos, mas com 3 ou menos moradores vivos até a abertura.",
		"color": Color(0.92, 0.44, 0.32)
	},
	{
		"id": ENDING_RADIOACTIVE,
		"title": "Futuro Radioativo Condenado",
		"hint": "Abra a Arca após os 12 ciclos com contaminação interna igual ou superior a 55%.",
		"color": Color(0.58, 0.96, 0.30)
	}
]
