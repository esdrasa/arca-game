extends Node

## Estado persistente entre Fase 1 (Trilho / Portões), Fase 2 (Confinamento) e Fase 3 (Abertura / Derrota).
## Inclui dificuldade punitiva, mortes reais de moradores e sistema sobrenatural raro (Assombração).

const MAX_ARK_SLOTS: int = 8
const TOTAL_STATIONS: int = 36
const TOTAL_CYCLES: int = 6

var approved_residents: Array[ResidentData] = []
var rejected_residents: Array[ResidentData] = []

# Recursos principais da Arca (0 a 100) — mais apertados para tornar a sobrevivência tensa!
var power: int = 58
var supplies: int = 56
var morale: int = 58
var political_stability: int = 56
var internal_contamination: int = 0

# Progresso e arcos políticos/emocionais/sobrenaturais
var current_cycle: int = 1
var authoritarian_score: int = 0
var democratic_score: int = 0
var despot_influence: int = 0
var rejected_terminal_family: bool = false
var event_log: Array[String] = []
var triggered_event_ids: Array[String] = []
var spies_exposed: int = 0

# Mortes e Assombração Rara (elemento sobrenatural surpresa!)
var deaths_count: int = 0
var last_deceased_name: String = ""
var haunting_active: bool = false
var haunting_pacified: bool = false
var haunting_defeat: bool = false
var empty_ark_defeat: bool = false
var phase1_breach_defeat: String = "" # "", "rad_dog", "rad_rat", "maniac"
var child_cured: bool = false
var marrow_donor_name: String = ""
var defeat_reason: String = ""

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()


func reset_run() -> void:
	approved_residents.clear()
	rejected_residents.clear()
	power = 58
	supplies = 56
	morale = 58
	political_stability = 56
	internal_contamination = 0
	current_cycle = 1
	authoritarian_score = 0
	democratic_score = 0
	despot_influence = 0
	rejected_terminal_family = false
	event_log.clear()
	triggered_event_ids.clear()
	spies_exposed = 0
	deaths_count = 0
	last_deceased_name = ""
	haunting_active = false
	haunting_pacified = false
	haunting_defeat = false
	empty_ark_defeat = false
	phase1_breach_defeat = ""
	child_cured = false
	marrow_donor_name = ""
	defeat_reason = ""
	EventBus.resources_changed.emit()


func approve_resident(resident: ResidentData) -> bool:
	if approved_residents.size() >= MAX_ARK_SLOTS:
		return false
	approved_residents.append(resident)
	if resident.bribe_supplies > 0:
		supplies = clampi(supplies + resident.bribe_supplies, 0, 100)
		political_stability = clampi(political_stability - 6, 0, 100)
		log_entry("Acordo no trilho com %s rendeu +%d suprimentos, mas gerou revolta." % [resident.display_name, resident.bribe_supplies])
	if resident.has_trait("contaminated"):
		internal_contamination = clampi(internal_contamination + 22, 0, 100)
	if resident.has_trait("future_despot"):
		morale = clampi(morale + 10, 0, 100)
		political_stability = clampi(political_stability + 6, 0, 100)
		despot_influence += 2
	if resident.has_trait("terminal_illness"):
		morale = clampi(morale + 5, 0, 100)
		# Criança doente consome mais recursos médicos/aquecimento logo na entrada!
		supplies = clampi(supplies - 10, 0, 100)
		power = clampi(power - 4, 0, 100)
	EventBus.resources_changed.emit()
	return true


func reject_resident(resident: ResidentData) -> void:
	rejected_residents.append(resident)
	if resident.has_trait("terminal_illness"):
		rejected_terminal_family = true
		morale = clampi(morale - 12, 0, 100)
		log_entry("Você deixou %s para trás no túnel. O remorso abala a equipe." % resident.display_name)
		EventBus.resources_changed.emit()


func apply_delta(p_power: int = 0, p_supplies: int = 0, p_morale: int = 0, p_politics: int = 0, p_contamination: int = 0) -> void:
	power = clampi(power + p_power, 0, 100)
	supplies = clampi(supplies + p_supplies, 0, 100)
	morale = clampi(morale + p_morale, 0, 100)
	political_stability = clampi(political_stability + p_politics, 0, 100)
	internal_contamination = clampi(internal_contamination + p_contamination, 0, 100)
	EventBus.resources_changed.emit()


func apply_cycle_upkeep() -> void:
	# Sobreviver consome recursos reais a cada ciclo!
	var p_loss: int = -7
	var s_loss: int = -8
	var m_delta: int = -4
	var pol_delta: int = 0
	var rad_delta: int = 0

	if has_profession("nuclear_scientist") or has_profession("engineer"):
		p_loss += 3
	if has_profession("biologist"):
		s_loss += 3
	if has_profession("artist"):
		m_delta += 5
	if has_active_trait("contaminated"):
		rad_delta += 12
		m_delta -= 3
	if has_active_trait("spy") and spies_exposed == 0:
		p_loss -= 6
		pol_delta -= 7
	if has_active_trait("future_despot"):
		despot_influence += 1
	if has_active_trait("terminal_illness") and not child_cured:
		# Criança doente exige cuidado contínuo pesado até ser curada!
		s_loss -= 6
		p_loss -= 4
	if haunting_active and not haunting_pacified:
		m_delta -= 10

	apply_delta(p_loss, s_loss, m_delta, pol_delta, rad_delta)


func kill_resident_in_room(room_id: String, cause: String) -> ResidentData:
	# Tenta vitimar alguém na sala da emergência (ou qualquer morador vivo, poupando a criança terminal se possível)
	var candidate: ResidentData = null
	for r: ResidentData in approved_residents:
		if r.alive and r.preferred_room == room_id and not r.has_trait("terminal_illness"):
			candidate = r
			break
	if candidate == null:
		for r: ResidentData in approved_residents:
			if r.alive and not r.has_trait("terminal_illness"):
				candidate = r
				break
	if candidate == null:
		for r: ResidentData in approved_residents:
			if r.alive:
				candidate = r
				break

	if candidate != null:
		candidate.alive = false
		deaths_count += 1
		last_deceased_name = candidate.display_name
		apply_delta(0, 0, -14, -8, 0)
		log_entry("ÓBITO NA ARCA: %s morreu (%s)." % [candidate.display_name, cause])
		# Chance elevada (65%) de uma assombração despertar após uma morte dentro da Arca!
		if not haunting_active and not haunting_pacified and _rng.randf() < 0.65:
			haunting_active = true
			log_entry("...As luzes dos corredores piscaram em silêncio após a morte de %s." % candidate.display_name)
	return candidate


func maybe_roll_rare_haunting() -> void:
	# Assombração rara e arrepiante na Fase 2:
	# - 65% após um óbito na Arca
	# - 45% a partir do Ciclo 2 se você recusou a família com a criança doente nos trilhos
	# - 22% de chance misteriosa por ciclo a partir do Ciclo 2 (ou 35% se a moral estiver baixa)
	if haunting_active or haunting_pacified:
		return
	if deaths_count > 0 and _rng.randf() < 0.65:
		haunting_active = true
		log_entry("...As câmeras internas detectaram uma silhueta a mais nos corredores.")
	elif current_cycle >= 2 and rejected_terminal_family and _rng.randf() < 0.45:
		haunting_active = true
		log_entry("...Alguém sussurrou nos alto-falantes da Arca. As luzes piscam.")
	elif current_cycle >= 2 and ((morale <= 48 and _rng.randf() < 0.35) or _rng.randf() < 0.22):
		haunting_active = true
		log_entry("...Anomalia nas câmeras: o sensor conta um ocupante a mais na Arca #04.")


func count_alive() -> int:
	var n: int = 0
	for r: ResidentData in approved_residents:
		if r.alive:
			n += 1
	return n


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
	if haunting_defeat:
		defeat_reason = "A entidade sobrenatural tomou a Arca na escuridão."
		return true
	if count_alive() <= 0:
		defeat_reason = "Nenhum morador sobreviveu ao confinamento."
		return true
	if internal_contamination >= 100:
		defeat_reason = "Contaminação radioativa atingiu 100% nos dutos da Arca."
		return true
	if power <= 0:
		defeat_reason = "Colapso total do reator — suporte de vida desligado."
		return true
	if supplies <= 0:
		defeat_reason = "Fome e colapso de água — estoques zeraram antes da abertura."
		return true
	if morale <= 0:
		defeat_reason = "Colapso psicológico coletivo — moradores abriram a escotilha no inverno nuclear."
		return true
	if political_stability <= 0:
		defeat_reason = "Guerra civil interna — facções destruíram a Sala de Controle."
		return true
	return false


func log_entry(text: String) -> void:
	event_log.append("[Ciclo %d] %s" % [current_cycle, text])


func evaluate_defeat() -> Dictionary:
	if phase1_breach_defeat == "rad_dog":
		return {
			"kind": "radiation",
			"title": "VAGÃO INVADIDO POR FERA RADIOATIVA",
			"subtitle": "AS PORTAS NÃO FORAM FECHADAS A TEMPO — CABINE COMPROMETIDA",
			"color": Color(0.58, 0.98, 0.28),
			"summary": "O cachorro radioativo atravessou a porta aberta do vagão antes que você conseguisse selar as travas. Em segundos, o ataque e a contaminação letal encerraram a viagem nos trilhos."
		}
	if phase1_breach_defeat == "rad_rat":
		return {
			"kind": "radiation",
			"title": "VAGÃO INFECTADO — RATO RADIOATIVO",
			"subtitle": "AS PORTAS NÃO FORAM FECHADAS A TEMPO — SURTO LETAL NA CABINE",
			"color": Color(0.58, 0.98, 0.28),
			"summary": "O rato radioativo esgueirou-se pela porta aberta do vagão antes do fechamento das travas. O animal contaminou a cabine confinada e atacou os ocupantes — a viagem terminou nos trilhos antes de chegar à Arca #04."
		}
	if phase1_breach_defeat == "maniac":
		return {
			"kind": "mutiny",
			"title": "INVASÃO FATAL — O MANÍACO ENTROU",
			"subtitle": "CABINE TOMADA À FORÇA NOS TRILHOS — OPERADOR ABATIDO",
			"color": Color(0.98, 0.26, 0.22),
			"summary": "O maníaco armado forçou entrada pelas portas abertas antes do fechamento. Com o controle da cabine perdido, o vagão blindado seguiu desgovernado pelos túneis e nunca chegou à Arca #04."
		}
	if empty_ark_defeat:
		return {
			"kind": "empty",
			"title": "ARCA SELADA VAZIA",
			"subtitle": "ZERO SOBREVIVENTES EMBARCADOS ANTES DO IMPACTO",
			"color": Color(0.95, 0.42, 0.28),
			"summary": "O vagão blindado atravessou os 12 portões sem aceitar ninguém. A Arca #04 foi selada perfeitamente intacta — mas sem uma única alma para reconstruir o mundo."
		}
	if haunting_defeat:
		return {
			"kind": "haunting",
			"title": "A ARCA NÃO ESTAVA SOZINHA",
			"subtitle": "SINAL INTERROMPIDO — ANOMALIA NÃO IDENTIFICADA NAS CÂMERAS",
			"color": Color(0.76, 0.42, 0.96),
			"summary": "Algo entrou nos corredores depois da morte dentro da Arca — ou esteve escondido desde os trilhos. As câmeras gravaram todas as portas abrindo sozinhas antes de o sinal virar estática pura."
		}
	if internal_contamination >= 100:
		return {
			"kind": "radiation",
			"title": "TÚMULO RADIOATIVO",
			"subtitle": "NÍVEL LETAL DE RADIAÇÃO INTERNA — 100%",
			"color": Color(0.55, 0.95, 0.35),
			"summary": "A radiação trazida para dentro da Arca saturou os filtros e a enfermaria. Os sensores continuam apitando em um bunker completamente silencioso."
		}
	if political_stability <= 0:
		return {
			"kind": "mutiny",
			"title": "MOTIM E DESTRUIÇÃO",
			"subtitle": "COMANDO DERRUBADO ANTES DO FIM DO CONFINAMENTO",
			"color": Color(0.95, 0.50, 0.22),
			"summary": "Traições, privilégios e paranóia dividiram os sobreviventes. No confronto pela Sala de Controle, os sistemas vitais foram destruídos."
		}
	return {
		"kind": "collapse",
		"title": "FALHA CATASTRÓFICA DA ARCA #04",
		"subtitle": "SUPORTE DE VIDA OFF-LINE — NENHUM SINAL DETECTADO",
		"color": Color(0.96, 0.28, 0.26),
		"summary": "%s O inverno nuclear lá fora nunca chegou a ver a rampa desta Arca descer." % defeat_reason
	}


func evaluate_ending() -> Dictionary:
	# FINAL SECRETO: A criança doente foi curada via transplante de medula compatível!
	if child_cured and has_active_trait("terminal_illness"):
		return {
			"id": "secret_cure",
			"cinematic_mode": "secret_cure",
			"title": "FINAL SECRETO: O MILAGRE DA ARCA #04",
			"subtitle": "A ciência e a compaixão venceram até o impossível.",
			"color": Color(0.45, 0.98, 0.82),
			"sky_tint": Color(0.98, 0.92, 0.80),
			"summary": "Graças à médica especialista e à medula compatível de %s, a criança sobreviveu à doença terminal. Quando a rampa da Arca desce diante do novo amanhecer, ela corre livre na frente de todos — prova viva de que valeu a pena não perder a humanidade." % (marrow_donor_name if marrow_donor_name != "" else "um doador compatível")
		}
	# FINAL SOMBRIO: Mundo com Zumbis / Mutantes Radioativos (alta radiação interna ou saída sem controle biológico!)
	if internal_contamination >= 45:
		return {
			"id": "radioactive_zombies",
			"cinematic_mode": "zombies",
			"title": "MUNDO DOS MUTANTES RADIOATIVOS",
			"subtitle": "A radiação não matou tudo lá fora... ela transformou.",
			"color": Color(0.60, 0.96, 0.32),
			"sky_tint": Color(0.42, 0.62, 0.34),
			"summary": "Quando a rampa hidráulica desce sob uma neblina esverdeada, figuras cambaleantes e deformadas pela radiação avançam pela costa. Vocês sobreviveram ao bunker — mas o mundo lá fora pertence agora aos infectados."
		}
	if has_active_trait("future_despot") and despot_influence >= 5:
		return {
			"id": "dune_despot",
			"cinematic_mode": "destroyed",
			"title": "O IMPÉRIO DO MESSIAS",
			"subtitle": "O salvador carismático tornou-se um déspota absoluto.",
			"color": Color(0.96, 0.68, 0.22),
			"sky_tint": Color(0.75, 0.44, 0.24),
			"summary": "Daniel Valen começou unindo os desesperados com esperança — e terminou venerado como profeta incontestável. Sobre um mundo em ruínas e cinzas, a Arca marcha ajoelhada sob sua cruzada."
		}
	if haunting_pacified:
		return {
			"id": "reborn_republic",
			"cinematic_mode": "hope_dawn",
			"title": "A LUZ QUE ACALMOU A SOMBRA",
			"subtitle": "Final Raro — A compaixão salvou a Arca do impossível.",
			"color": Color(0.58, 0.92, 0.98),
			"sky_tint": Color(0.94, 0.90, 0.82),
			"summary": "Mesmo quando algo inexplicável despertou na escuridão do bunker, a inocência da criança que você salvou nos trilhos guiou a presença para a paz. A rampa desce sob um amanhecer silencioso."
		}
	if has_active_trait("spy") and spies_exposed == 0 and political_stability < 40:
		return {
			"id": "spy_coup",
			"cinematic_mode": "destroyed",
			"title": "GOLPE DOS INFILTRADOS",
			"subtitle": "Você sobreviveu às bombas, mas perdeu o comando.",
			"color": Color(0.92, 0.52, 0.25),
			"sky_tint": Color(0.48, 0.34, 0.26),
			"summary": "Espiões tomaram a Sala de Comando antes da abertura. A rampa da Arca baixa diante de um horizonte devastado sob uma nova bandeira."
		}
	if authoritarian_score > democratic_score + 1:
		return {
			"id": "police_state",
			"cinematic_mode": "destroyed",
			"title": "ESTADO POLICIAL DAS CINZAS",
			"subtitle": "Um mundo destruído governado pela força e vigilância.",
			"color": Color(0.84, 0.72, 0.32),
			"sky_tint": Color(0.52, 0.46, 0.40),
			"summary": "A Arca resistiu sob toques de recolher e censura. Ao pisar fora da rampa blindada diante das ruínas fumegantes, os sobreviventes carregam as cicatrizes do regime."
		}
	if (has_profession("nuclear_scientist") or has_profession("computer_scientist")) and has_profession("artist") and morale >= 52:
		return {
			"id": "reborn_republic",
			"cinematic_mode": "hope_dawn",
			"title": "NOVO AMANHECER",
			"subtitle": "Um mundo ferido, mas com esperança real de renascer.",
			"color": Color(0.38, 0.92, 0.74),
			"sky_tint": Color(0.94, 0.86, 0.74),
			"summary": "Equilibrando técnica, medicina e humanidade, sua pequena Arca atravessou a tempestade. Entre as ruínas ao longe, o sol rompe as nuvens de cinza — a humanidade tem uma segunda chance."
		}
	return {
		"id": "ash_survivors",
		"cinematic_mode": "hope_dawn",
		"title": "SOBREVIVENTES DAS CINZAS",
		"subtitle": "O mundo está em ruínas, mas a chama ainda vive.",
		"color": Color(0.68, 0.84, 0.96),
		"sky_tint": Color(0.76, 0.78, 0.80),
		"summary": "Entre dilemas morais, perdas e alianças imperfeitas, vocês resistiram até a abertura da Arca. A rampa toca o solo cinzento do Novo Mundo."
	}
