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
		"secret": true,
		"title": "O Milagre da Arca #04 (SECRETO)",
		"locked_hint": "Quando compaixão, ciência e um encontro improvável viajam no mesmo vagão, até o impossível pode acontecer.",
		"unlocked_desc": "Você reuniu as pessoas certas no mesmo barco e alcançou o impossível dentro do abrigo.",
		"color": Color(0.42, 0.98, 0.82)
	},
	{
		"id": ENDING_PEACE,
		"secret": false,
		"title": "Novo Amanhecer — Paz Até Quando?",
		"locked_hint": "Escolha o diálogo e a liberdade, mesmo quando o medo exigir mão pesada.",
		"unlocked_desc": "Os sobreviventes ergueram uma comunidade livre — deixando no ar a dúvida sobre quanto tempo a paz durará.",
		"color": Color(0.38, 0.94, 0.76)
	},
	{
		"id": ENDING_TECHNOCRAT,
		"secret": false,
		"title": "A Paz Tecnocrática",
		"locked_hint": "A ordem absoluta elimina conflitos — mas cobra um preço silencioso.",
		"unlocked_desc": "Um mundo sem guerras nasceu sob comando de ferro, onde a eficiência substituiu a liberdade.",
		"color": Color(0.98, 0.68, 0.22)
	},
	{
		"id": ENDING_ASH,
		"secret": false,
		"title": "Sobreviventes das Cinzas",
		"locked_hint": "Chegue ao dia da abertura por caminhos pragmáticos, sem se render a extremos.",
		"unlocked_desc": "Entre concessões difíceis e perdas, a humanidade saiu do escuro diante de um futuro incerto.",
		"color": Color(0.68, 0.84, 0.96)
	},
	{
		"id": ENDING_SOLITARY,
		"secret": false,
		"title": "Os Últimos Náufragos",
		"locked_hint": "Resista até o último ciclo carregando o silêncio de corredores quase vazios.",
		"unlocked_desc": "Poucos restaram para ver o céu aberto — reflexo do caos que o próprio ser humano carrega.",
		"color": Color(0.92, 0.44, 0.32)
	},
	{
		"id": ENDING_RADIOACTIVE,
		"secret": false,
		"title": "Futuro Radioativo Condenado",
		"locked_hint": "Alguns perigos entram silenciosos e cobram a conta quando as portas se abrem.",
		"unlocked_desc": "A radiação tomou o abrigo e a superfície — sobreviver à explosão não foi o bastante.",
		"color": Color(0.58, 0.96, 0.30)
	}
]
