extends Node

## Estado persistente entre Fase 1 (Portão), Fase 2 (Confinamento) e Fase 3 (Abertura).

const MAX_ARK_SLOTS: int = 6
const TOTAL_CYCLES: int = 6

var approved_residents: Array[ResidentData] = []
var rejected_residents: Array[ResidentData] = []

# Recursos principais da Arca (0 a 100)
var power: int = 75
var supplies: int = 72
var morale: int = 70
var political_stability: int = 70
var internal_contamination: int = 0

# Progresso e arcos políticos/emocionais
var current_cycle: int = 1
var authoritarian_score: int = 0
var democratic_score: int = 0
var despot_influence: int = 0 # Arco estilo Duna: carisma que vira tirania messiânica
var rejected_terminal_family: bool = false
var event_log: Array[String] = []
var triggered_event_ids: Array[String] = []
var spies_exposed: int = 0


func reset_run() -> void:
	approved_residents.clear()
	rejected_residents.clear()
	power = 75
	supplies = 72
	morale = 70
	political_stability = 70
	internal_contamination = 0
	current_cycle = 1
	authoritarian_score = 0
	democratic_score = 0
	despot_influence = 0
	rejected_terminal_family = false
	event_log.clear()
	triggered_event_ids.clear()
	spies_exposed = 0
	EventBus.resources_changed.emit()


func approve_resident(resident: ResidentData) -> bool:
	if approved_residents.size() >= MAX_ARK_SLOTS:
		return false
	approved_residents.append(resident)
	if resident.bribe_supplies > 0:
		supplies = clampi(supplies + resident.bribe_supplies, 0, 100)
		log_entry("Acordo no portão com %s rendeu +%d suprimentos." % [resident.display_name, resident.bribe_supplies])
	if resident.has_trait("contaminated"):
		internal_contamination = clampi(internal_contamination + 15, 0, 100)
	if resident.has_trait("future_despot"):
		# O líder carismático entra elevando a esperança inicial!
		morale = clampi(morale + 10, 0, 100)
		political_stability = clampi(political_stability + 8, 0, 100)
		despot_influence += 2
	if resident.has_trait("terminal_illness"):
		# Compaixão comove a equipe, mas aumenta consumo médico/emocional
		morale = clampi(morale + 6, 0, 100)
		supplies = clampi(supplies - 4, 0, 100)
	EventBus.resources_changed.emit()
	return true


func reject_resident(resident: ResidentData) -> void:
	rejected_residents.append(resident)
	if resident.has_trait("terminal_illness"):
		rejected_terminal_family = true
		morale = clampi(morale - 8, 0, 100)
		log_entry("O choro de Marcos e da pequena Sofia atrás da porta blindada ecoa na sua mente.")
		EventBus.resources_changed.emit()


func apply_delta(p_power: int = 0, p_supplies: int = 0, p_morale: int = 0, p_politics: int = 0, p_contamination: int = 0) -> void:
	power = clampi(power + p_power, 0, 100)
	supplies = clampi(supplies + p_supplies, 0, 100)
	morale = clampi(morale + p_morale, 0, 100)
	political_stability = clampi(political_stability + p_politics, 0, 100)
	internal_contamination = clampi(internal_contamination + p_contamination, 0, 100)
	EventBus.resources_changed.emit()


func has_profession(tag: String) -> bool:
	for r: ResidentData in approved_residents:
		if r.alive and r.profession_tag == tag:
			return true
	return false


func has_active_trait(trait_name: String) -> bool:
	for r: ResidentData in approved_residents:
		if r.alive and r.has_trait(trait_name):
			return true
	return false


func get_first_by_trait(trait_name: String) -> ResidentData:
	for r: ResidentData in approved_residents:
		if r.alive and r.has_trait(trait_name):
			return r
	return null


func get_first_by_profession(tag: String) -> ResidentData:
	for r: ResidentData in approved_residents:
		if r.alive and r.profession_tag == tag:
			return r
	return null


func is_ark_collapsed() -> bool:
	return power <= 0 or supplies <= 0 or morale <= 0 or political_stability <= 0 or internal_contamination >= 100


func log_entry(text: String) -> void:
	event_log.append("[Ciclo %d] %s" % [current_cycle, text])


func evaluate_ending() -> Dictionary:
	if internal_contamination >= 100:
		return {
			"id": "radioactive_tomb",
			"title": "TÚMULO RADIOATIVO",
			"subtitle": "A contaminação silenciou a Arca antes da abertura.",
			"color": Color(0.55, 0.95, 0.35),
			"sky_tint": Color(0.35, 0.55, 0.25),
			"summary": "A radiação trazida para dentro da Arca se espalhou pelos dutos e enfermaria. Quando a rampa hidráulica desce, só o vento radioativo entra."
		}
	if power <= 0 or supplies <= 0 or morale <= 0:
		return {
			"id": "collapse",
			"title": "COLAPSO DA ARCA",
			"subtitle": "O abrigo cedeu antes do fim do inverno nuclear.",
			"color": Color(0.95, 0.35, 0.32),
			"sky_tint": Color(0.42, 0.25, 0.24),
			"summary": "Sem recursos vitais suficientes, os sistemas falharam em cascata. A rampa de emergência abre em meio às cinzas para uma Arca vazia."
		}
	if has_active_trait("future_despot") and despot_influence >= 5:
		return {
			"id": "dune_despot",
			"title": "O IMPÉRIO DO MESSIAS",
			"subtitle": "O salvador carismático tornou-se um déspota absoluto.",
			"color": Color(0.96, 0.68, 0.22),
			"sky_tint": Color(0.75, 0.50, 0.22),
			"summary": "Daniel Valen começou unindo os desesperados com esperança — e terminou venerado como profeta incontestável. Quando a rampa da Arca desce, o Novo Mundo não nasce livre: nasce ajoelhado sob sua cruzada."
		}
	if political_stability <= 0 or (has_active_trait("spy") and spies_exposed == 0 and political_stability < 35):
		return {
			"id": "spy_coup",
			"title": "GOLPE DOS INFILTRADOS",
			"subtitle": "Você sobreviveu às bombas, mas perdeu o comando.",
			"color": Color(0.92, 0.52, 0.25),
			"sky_tint": Color(0.48, 0.36, 0.28),
			"summary": "Espiões e facções rivais tomaram a Sala de Controle antes da abertura. A rampa da Arca baixa sob uma nova bandeira."
		}
	if authoritarian_score > democratic_score + 1:
		return {
			"id": "police_state",
			"title": "ESTADO POLICIAL DO BUNKER",
			"subtitle": "Sobrevivência garantida pela força e vigilância.",
			"color": Color(0.84, 0.72, 0.32),
			"sky_tint": Color(0.55, 0.52, 0.45),
			"summary": "A Arca resistiu sob toques de recolher, censura e medo. Ao pisar fora da rampa blindada, os sobreviventes carregam a disciplina — e as cicatrizes — do regime."
		}
	if (has_profession("nuclear_scientist") or has_profession("computer_scientist")) and has_profession("artist") and morale >= 60:
		return {
			"id": "reborn_republic",
			"title": "REPÚBLICA RENASCIDA",
			"subtitle": "Ciência para reconstruir, compaixão para continuar humanos.",
			"color": Color(0.38, 0.92, 0.74),
			"sky_tint": Color(0.92, 0.86, 0.74),
			"summary": "Equilibrando técnica, medicina e humanidade, sua pequena Arca atravessou a tempestade. Quando a rampa desce diante do horizonte ao amanhecer, um novo começo respira."
		}
	return {
		"id": "ash_survivors",
		"title": "SOBREVIVENTES DAS CINZAS",
		"subtitle": "Cicatrizes fundas, mas a humanidade sobreviveu.",
		"color": Color(0.68, 0.84, 0.96),
		"sky_tint": Color(0.76, 0.78, 0.82),
		"summary": "Entre dilemas morais, perdas e alianças imperfeitas, vocês resistiram até a abertura da Arca. A rampa toca o solo úmido do Novo Mundo."
	}
