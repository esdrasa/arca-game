extends Node

## Estado persistente entre Fase 1 (Portão), Fase 2 (Confinamento) e Fase 3 (Abertura).

const MAX_ARK_SLOTS: int = 5
const TOTAL_CYCLES: int = 6

var approved_residents: Array[ResidentData] = []
var rejected_residents: Array[ResidentData] = []

# Recursos principais da Arca (0 a 100)
var power: int = 75
var supplies: int = 70
var morale: int = 70
var political_stability: int = 70
var internal_contamination: int = 0

# Progresso na Fase 2
var current_cycle: int = 1
var authoritarian_score: int = 0
var democratic_score: int = 0
var event_log: Array[String] = []
var triggered_event_ids: Array[String] = []
var spies_exposed: int = 0


func reset_run() -> void:
	approved_residents.clear()
	rejected_residents.clear()
	power = 75
	supplies = 70
	morale = 70
	political_stability = 70
	internal_contamination = 0
	current_cycle = 1
	authoritarian_score = 0
	democratic_score = 0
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
	EventBus.resources_changed.emit()
	return true


func reject_resident(resident: ResidentData) -> void:
	rejected_residents.append(resident)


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


func count_profession(tag: String) -> int:
	var total: int = 0
	for r: ResidentData in approved_residents:
		if r.alive and r.profession_tag == tag:
			total += 1
	return total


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
			"title": "TÚMULO RADIOATIVO",
			"subtitle": "A contaminação venceu antes da abertura.",
			"color": Color(0.55, 0.95, 0.35),
			"summary": "A radiação trazida para dentro da Arca se espalhou pelos dutos e enfermaria. Quando o cronômetro zerou, as portas se abriram para o silêncio."
		}
	if power <= 0 or supplies <= 0 or morale <= 0:
		return {
			"title": "COLAPSO DA ARCA",
			"subtitle": "O abrigo não resistiu até o fim do inverno nuclear.",
			"color": Color(0.95, 0.35, 0.32),
			"summary": "Sem recursos vitais suficientes, os sistemas entraram em falha em cascata. As escolhas feitas no portão cobraram seu preço no escuro."
		}
	if political_stability <= 0 or (has_active_trait("spy") and spies_exposed == 0 and political_stability < 35):
		return {
			"title": "GOLPE DOS INFILTRADOS",
			"subtitle": "Você sobreviveu às bombas, mas perdeu a Arca.",
			"color": Color(0.95, 0.62, 0.25),
			"summary": "Espiões e facções rivais tomaram a Sala de Controle semanas antes da abertura. A nova superfície pertence a outro regime."
		}
	if authoritarian_score > democratic_score + 1:
		return {
			"title": "ESTADO POLICIAL DO BUNKER",
			"subtitle": "Ordem absoluta a qualquer custo.",
			"color": Color(0.85, 0.72, 0.3),
			"summary": "A Arca resistiu sob toques de recolher, vigilância e censura. As portas se abrem revelando uma sociedade disciplinada — mas com medo de olhar para trás."
		}
	if has_profession("nuclear_scientist") and has_profession("artist") and morale >= 60:
		return {
			"title": "REPÚBLICA RENASCIDA",
			"subtitle": "Ciência para reconstruir, cultura para não enlouquecer.",
			"color": Color(0.35, 0.9, 0.75),
			"summary": "Equilibrando técnica e humanidade, sua Arca manteve reatores estáveis e esperança viva. Ao abrir a escotilha, nasce o embrião de uma nova civilização."
		}
	return {
		"title": "SOBREVIVENTES DAS CINZAS",
		"subtitle": "Cicatrizes fundas, mas o coração ainda bate.",
		"color": Color(0.65, 0.82, 0.95),
		"summary": "Entre crises, perdas e alianças imperfeitas, vocês chegaram à data da abertura. O mundo lá fora é hostil — e tudo começa agora."
	}
