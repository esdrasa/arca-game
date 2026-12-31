extends Node

## Estado persistente entre Fase 1 (Trilho / Portões), Fase 2 (12 Ciclos de Confinamento)
## e Fase 3 (Epílogo Cinematográfico em 4 Atos / 6 Finais Distintos / Derrota).

const MAX_ARK_SLOTS: int = 8
const TOTAL_STATIONS: int = 36
const TOTAL_CYCLES: int = 12

var approved_residents: Array[ResidentData] = []
var rejected_residents: Array[ResidentData] = []

# Recursos principais da Arca (0 a 100) — equilibrados para gerar tensão real ao longo de 12 ciclos!
var power: int = 56
var supplies: int = 54
var morale: int = 56
var political_stability: int = 54
var internal_contamination: int = 0

# Progresso e arcos políticos/ideológicos/emocionais (nível Detroit: Become Human)
var current_cycle: int = 1
var authoritarian_score: int = 0
var democratic_score: int = 0
var despot_influence: int = 0
var technocrat_pact: bool = false
var peace_charter: bool = false
var rejected_terminal_family: bool = false
var event_log: Array[String] = []
var triggered_event_ids: Array[String] = []
var spies_exposed: int = 0

# Mortes reais, perda de especialistas e Assombração Surpresa (pós-Ciclo 10, estilo Roxy/FNAF!)
var deaths_count: int = 0
var exiled_count: int = 0
var last_deceased_name: String = ""
var haunting_active: bool = false
var haunting_pacified: bool = false
var haunting_defeat: bool = false
var haunting_strikes: int = 0
var empty_ark_defeat: bool = false
var phase1_breach_defeat: String = "" # "", "rad_dog", "rad_rat", "maniac"
var child_cured: bool = false
var marrow_donor_name: String = ""
var defeat_reason: String = ""
var run_seed: int = 0

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	run_seed = _rng.randi_range(100000, 999999)


func reset_run(custom_seed: int = 0) -> void:
	if custom_seed != 0:
		run_seed = custom_seed
	else:
		_rng.randomize()
		run_seed = _rng.randi_range(100000, 999999)
	_rng.seed = run_seed
	approved_residents.clear()
	rejected_residents.clear()
	power = 56
	supplies = 54
	morale = 56
	political_stability = 54
	internal_contamination = 0
	current_cycle = 1
	authoritarian_score = 0
	democratic_score = 0
	despot_influence = 0
	technocrat_pact = false
	peace_charter = false
	rejected_terminal_family = false
	event_log.clear()
	triggered_event_ids.clear()
	spies_exposed = 0
	deaths_count = 0
	exiled_count = 0
	last_deceased_name = ""
	haunting_active = false
	haunting_pacified = false
	haunting_defeat = false
	haunting_strikes = 0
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
		internal_contamination = clampi(internal_contamination + 20, 0, 100)
	if resident.has_trait("future_despot"):
		morale = clampi(morale + 8, 0, 100)
		political_stability = clampi(political_stability + 5, 0, 100)
		despot_influence += 2
	if resident.has_trait("terminal_illness"):
		morale = clampi(morale + 5, 0, 100)
		supplies = clampi(supplies - 8, 0, 100)
		power = clampi(power - 4, 0, 100)
	EventBus.resources_changed.emit()
	return true


func reject_resident(resident: ResidentData) -> void:
	rejected_residents.append(resident)
	if resident.has_trait("terminal_illness"):
		rejected_terminal_family = true
		morale = clampi(morale - 12, 0, 100)
		log_entry("Você deixou %s para trás no túnel. O eco da voz da criança não sai da sua cabeça." % resident.display_name)
		EventBus.resources_changed.emit()


func apply_delta(p_power: int = 0, p_supplies: int = 0, p_morale: int = 0, p_politics: int = 0, p_contamination: int = 0) -> void:
	power = clampi(power + p_power, 0, 100)
	supplies = clampi(supplies + p_supplies, 0, 100)
	morale = clampi(morale + p_morale, 0, 100)
	political_stability = clampi(political_stability + p_politics, 0, 100)
	internal_contamination = clampi(internal_contamination + p_contamination, 0, 100)
	EventBus.resources_changed.emit()


func apply_cycle_upkeep() -> void:
	# Desgaste real por ciclo (12 ciclos): sem especialistas vivos, os recursos sangram rápido!
	var alive_n: int = maxi(count_alive(), 1)
	var p_loss: int = -7
	var s_loss: int = -6 - int(alive_n / 3)
	var m_delta: int = -4
	var pol_delta: int = -1
	var rad_delta: int = 0

	if has_profession("nuclear_scientist") or has_profession("engineer"):
		p_loss += 3
	if has_profession("biologist"):
		s_loss += 3
	if has_profession("artist"):
		m_delta += 4
	if has_profession("medic"):
		rad_delta -= 2
		m_delta += 1
	if has_active_trait("contaminated"):
		rad_delta += 9
		m_delta -= 3
	if has_active_trait("spy") and spies_exposed == 0:
		p_loss -= 4
		pol_delta -= 5
	if has_active_trait("future_despot"):
		despot_influence += 1
	if has_active_trait("terminal_illness") and not child_cured:
		s_loss -= 4
		p_loss -= 2

	apply_delta(p_loss, s_loss, m_delta, pol_delta, rad_delta)


func kill_resident_in_room(room_id: String, cause: String) -> ResidentData:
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

	return _mark_resident_dead(candidate, cause)


func kill_specialist_by_tags(tags: Array[String], cause: String) -> ResidentData:
	# Perda real de um especialista (ex.: engenheiro, médico ou biólogo atingido por doença/acidente!),
	# tornando os mini-games seguintes genuinamente difíceis!
	var candidate: ResidentData = null
	for tag: String in tags:
		for r: ResidentData in approved_residents:
			if r.alive and r.profession_tag == tag and not r.has_trait("terminal_illness"):
				candidate = r
				break
		if candidate != null:
			break
	if candidate == null:
		return kill_resident_in_room("medbay", cause)
	return _mark_resident_dead(candidate, cause)


func _mark_resident_dead(candidate: ResidentData, cause: String) -> ResidentData:
	if candidate == null:
		return null
	candidate.alive = false
	deaths_count += 1
	last_deceased_name = candidate.display_name
	apply_delta(0, 0, -12, -6, 0)
	log_entry("ÓBITO NA ARCA: %s (%s) morreu — %s." % [candidate.display_name, candidate.profession, cause])
	return candidate


func maybe_roll_late_haunting() -> bool:
	## Assombração surpresa (estilo Roxy/FNAF): NUNCA aparece antes do Ciclo 10!
	## A partir do Ciclo 10, pode surpreender o jogador de repente (não fica pairando toda hora!).
	if haunting_pacified or current_cycle < 10:
		return false
	var chance: float = 0.55 if (deaths_count > 0 or rejected_terminal_family) else 0.34
	if _rng.randf() < chance:
		haunting_active = true
		return true
	return false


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


func get_any_alive_except(exclude_ids: Array[String]) -> ResidentData:
	for r: ResidentData in approved_residents:
		if r.alive and not exclude_ids.has(r.id):
			return r
	return null


func is_ark_collapsed() -> bool:
	if haunting_defeat:
		defeat_reason = "A entidade nas sombras tomou a Sala de Controle."
		return true
	if count_alive() <= 0:
		defeat_reason = "Nenhum morador sobreviveu aos 12 ciclos de confinamento."
		return true
	if internal_contamination >= 100:
		defeat_reason = "Contaminação radioativa atingiu 100% nos dutos da Arca."
		return true
	if power <= 0:
		defeat_reason = "Colapso total do reator — suporte de vida desligado."
		return true
	if supplies <= 0:
		defeat_reason = "Fome e colapso hídrico — estoques zeraram antes da abertura."
		return true
	if morale <= 0:
		defeat_reason = "Colapso psicológico coletivo — moradores abriram a escotilha no inverno nuclear."
		return true
	if political_stability <= 0:
		defeat_reason = "Guerra civil interna — facções destruíram a Sala de Comando."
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
			"summary": "O vagão blindado atravessou as estações sem aceitar ninguém. A Arca #04 foi selada perfeitamente intacta — mas sem uma única alma para reconstruir o mundo."
		}
	if haunting_defeat:
		return {
			"kind": "haunting",
			"title": "A SOMBRA NA SALA DE CONTROLE",
			"subtitle": "SINAL INTERROMPIDO — ANOMALIA NÃO IDENTIFICADA NAS CÂMERAS",
			"color": Color(0.76, 0.42, 0.96),
			"summary": "Depois do 10º ciclo, algo rompeu a escuridão dos dutos e saltou sobre as câmeras. Quando os holofotes falharam pela segunda vez, todas as portas da Arca se abriram sozinhas para o inverno nuclear."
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
	var alive: int = count_alive()
	var donor_str: String = marrow_donor_name if marrow_donor_name != "" else "um doador compatível"

	# 1) FINAL SECRETO: A CURA MILAGROSA — com as pessoas certas no mesmo barco, até o impossível acontece!
	if child_cured and has_active_trait("terminal_illness"):
		return {
			"id": "miracle_cure",
			"cinematic_mode": "secret_cure",
			"title": "O MILAGRE DA ARCA #04",
			"subtitle": "Com as pessoas certas no mesmo barco, até o impossível foi alcançado.",
			"color": Color(0.42, 0.98, 0.82),
			"sky_tint": Color(0.98, 0.92, 0.80),
			"summary": "A médica que você salvou, a medula compatível de %s e sua escolha de não abandonar uma criança doente provaram que ciência e compaixão juntas vencem até o fim do mundo." % donor_str,
			"acts": [
				{
					"tag": "ATO I — O DIA EM QUE A ESCOTILHA CAIU",
					"title": "A PRIMEIRA CORRIDA SOB O SOL",
					"art": "dawn_child",
					"text": "Quando a rampa hidráulica tocou o solo úmido após 12 ciclos no escuro, ninguém sacou armas. A criança que todos davam como condenada soltou a mão do pai e correu primeiro para sentir o vento no rosto."
				},
				{
					"tag": "ATO II — O MILAGRE NA ENFERMARIA",
					"title": "CIÊNCIA QUE NÃO PERDEU A ALMA",
					"art": "lab_hope",
					"text": "O transplante feito com a medula de %s entrou para os registros da nova humanidade. Sem a médica e sem a coragem de arriscar estoques para salvar uma vida, a Arca #04 teria sido apenas concreto frio." % donor_str
				},
				{
					"tag": "ATO III — RECONSTRUÇÃO",
					"title": "SEMENTES SOBRE AS CINZAS",
					"art": "city_reborn",
					"text": "Os %d sobreviventes ergueram o primeiro hospital aberto no vale. Outras Arcas captaram seu sinal de rádio e descobriram que não era preciso virar monstro para sobreviver ao apocalipse." % alive
				},
				{
					"tag": "ATO IV — LEGADO",
					"title": "ATÉ O IMPOSSÍVEL É ALCANÇÁVEL",
					"art": "horizon_gold",
					"text": "Décadas depois, quando perguntavam como a civilização sobreviveu às ogivas, a resposta era simples: um ex-oficial nos trilhos escolheu as pessoas certas — e não deixou a humanidade para trás."
				}
			]
		}

	# 2) FUTURO RADIOATIVO CONDENADO (radiação interna crítica >= 55% para não esmagar escolhas políticas moderadas)
	if internal_contamination >= 55:
		return {
			"id": "radioactive_doomed",
			"cinematic_mode": "zombies",
			"title": "FUTURO RADIOATIVO CONDENADO",
			"subtitle": "A radiação não destruiu a vida lá fora — ela a corrompeu para sempre.",
			"color": Color(0.58, 0.96, 0.30),
			"sky_tint": Color(0.40, 0.62, 0.32),
			"summary": "A contaminação que entrou no vagão e se espalhou pela Arca era apenas um prenúncio. Do lado de fora, a névoa verde e mutantes radioativos condenam os últimos humanos a uma agonia lenta.",
			"acts": [
				{
					"tag": "ATO I — NÉVOA ESMERALDA",
					"title": "O CONTADOR GEIGER NÃO CALA",
					"art": "toxic_fog",
					"text": "Assim que os selos da Arca #04 romperam, o cheiro metálico de ozônio invadiu os pulmões. O céu continuava coberto por nuvens esverdeadas — o inverno nuclear nunca realmente acabou."
				},
				{
					"tag": "ATO II — OS QUE FICARAM LÁ FORA",
					"title": "SOMBRAS NA NEBLINA",
					"art": "mutants_horde",
					"text": "Figuras cambaleantes e deformadas pela radiação avançaram pela estrada inundada. Os mesmos animais e infectados que rondavam os trilhos agora eram os verdadeiros donos da superfície."
				},
				{
					"tag": "ATO III — SANGUE ENVENENADO",
					"title": "UMA HERANÇA CONDENADA",
					"art": "ruined_sky",
					"text": "Com %d%% de contaminação acumulada nos próprios pulmões dos moradores, cada semana na superfície virou luta por filtros e iodo. A terra rejeitava qualquer semente." % internal_contamination
				},
				{
					"tag": "ATO IV — O ÚLTIMO SINAL",
					"title": "UM MUNDO SEM AMANHÃ",
					"art": "toxic_end",
					"text": "A Arca #04 cumpriu sua função por 12 ciclos, mas abriu tarde demais — ou cedo demais. A humanidade sobreviveu à explosão apenas para assistir ao próprio fim em câmera lenta."
				}
			]
		}

	# 3) POUCOS SOBREVIVENTES — UM MUNDO SOLITÁRIO CONDENADO PELO CAOS HUMANO!
	if alive <= 3:
		return {
			"id": "solitary_chaos",
			"cinematic_mode": "destroyed",
			"title": "OS ÚLTIMOS NÁUFRAGOS",
			"subtitle": "Um mundo solitário — prova do caos que o ser humano provoca a si mesmo.",
			"color": Color(0.92, 0.44, 0.32),
			"sky_tint": Color(0.46, 0.34, 0.30),
			"summary": "Apenas %d sobrevivente(s) pisaram fora da rampa após %d morte(s) lá dentro. Não foram só as bombas que destruíram vocês — foi o medo, a desconfiança e o caos humano dentro do próprio abrigo." % [alive, deaths_count],
			"acts": [
				{
					"tag": "ATO I — CORREDORES VAZIOS",
					"title": "QUEM SOBROU PARA CONTAR?",
					"art": "empty_corridor",
					"text": "Quando a comporta desceu, o eco dos passos na rampa era dolorosamente curto. Apenas %d alma(s) saíram de um bunker feito para oito — deixando camas vazias e nomes riscados no concreto." % alive
				},
				{
					"tag": "ATO II — O VERDADEIRO INIMIGO",
					"title": "O CAOS QUE CARREGAMOS DENTRO",
					"art": "ruined_sky",
					"text": "As bombas lá fora haviam sido disparadas sem coordenação por humanos em pânico. Dentro da Arca, brigas, sabotagens e perdas repetiram em miniatura o mesmo desastre que queimou o planeta."
				},
				{
					"tag": "ATO III — SOLIDÃO ABSOLUTA",
					"title": "NENHUMA RESPOSTA NO RÁDIO",
					"art": "lonely_wasteland",
					"text": "Pequenos demais para reconstruir energia, medicina ou lavoura, os últimos sobreviventes caminharam entre esqueletos de concreto sob um silêncio ensurdecedor. O rádio só devolvia estática."
				},
				{
					"tag": "ATO IV — EPITÁFIO",
					"title": "CONDENADOS PELA PRÓPRIA NATUREZA",
					"art": "lonely_end",
					"text": "O mundo não acabou por falta de abrigos. Acabou porque, mesmo à beira da extinção, o ser humano nunca aprendeu a parar de se destruir."
				}
			]
		}

	# 4) MUNDO TECNOCRÁTICO / DÉSPOTA CARISMÁTICO — SEM GUERRAS, MAS SEM LIBERDADE!
	if technocrat_pact or (has_active_trait("future_despot") and despot_influence >= 5) or authoritarian_score >= democratic_score + 3:
		var ruler_name: String = "Daniel Valen" if has_active_trait("future_despot") else "o Alto Diretório Tecnocrático"
		return {
			"id": "technocratic_despot",
			"cinematic_mode": "destroyed",
			"title": "A PAX TECNOCRÁTICA",
			"subtitle": "Um mundo sem guerras, ordenado com mão de ferro — e sem liberdade.",
			"color": Color(0.98, 0.68, 0.22),
			"sky_tint": Color(0.72, 0.48, 0.28),
			"summary": "Sob o comando carismático e implacável de %s, a Arca #04 ergueu uma tecnocracia perfeita. Nenhuma guerra eclodiu novamente — porque ninguém mais tem permissão para discordar." % ruler_name,
			"acts": [
				{
					"tag": "ATO I — A MARCHA DA ORDEM",
					"title": "O PROFETA DO NOVO MUNDO",
					"art": "despot_march",
					"text": "Os portões abriram sob disciplina absoluta. %s discursou no alto da rampa prometendo que o caos das ogivas não coordenadas jamais se repetiria — desde que todos obedecessem a uma única mente." % ruler_name
				},
				{
					"tag": "ATO II — CIDADES DE VIDRO E FERRO",
					"title": "EFICIÊNCIA ACIMA DE TUDO",
					"art": "techno_citadel",
					"text": "Em cinco anos, usinas limpas, fazendas hidropônicas e câmeras biométricas dominavam o vale. Ninguém passava fome. Nenhum partido brigava. A política antiga fora declarada crime."
				},
				{
					"tag": "ATO III — O SILÊNCIO DOS ARTISTAS",
					"title": "O PREÇO DA PAZ PERFEITA",
					"art": "surveillance_eye",
					"text": "Livros críticos foram selados nos arquivos. Quem questionava o racionamento ou o culto ao líder desaparecia em 'reeducação técnica'. A paz era real — mas respirava atrás de cercas."
				},
				{
					"tag": "ATO IV — PAX TECNOCRÁTICA",
					"title": "UM MUNDO SEM GUERRAS, SEM LIBERDADE",
					"art": "despot_throne",
					"text": "Olhando da torre central sobre a metrópole silenciosa, você sabe que salvou a espécie humana da extinção. Só não tem mais certeza se salvou o que fazia valer a pena estar vivo."
				}
			]
		}

	# 5) FUTURO DE ESPERANÇA E PAZ — MAS PAZ ATÉ QUANDO?
	if peace_charter or (democratic_score > authoritarian_score and morale >= 46 and alive >= 4):
		return {
			"id": "fragile_peace",
			"cinematic_mode": "hope_dawn",
			"title": "NOVO AMANHECER — PAZ ATÉ QUANDO?",
			"subtitle": "Um mundo livre renasce das ruínas... mas por quanto tempo lembrará o preço?",
			"color": Color(0.38, 0.94, 0.76),
			"sky_tint": Color(0.94, 0.86, 0.74),
			"summary": "Unindo ciência, arte e escolhas democráticas nos 12 ciclos, os %d sobreviventes da Arca #04 restauraram uma comunidade livre e pacífica. O sol voltou a brilhar — mas as sementes da ambição humana nunca morrem de todo." % alive,
			"acts": [
				{
					"tag": "ATO I — O SOL ROMPE AS CINZAS",
					"title": "PRIMEIRO RESPIRAR EM LIBERDADE",
					"art": "dawn_child",
					"text": "A rampa desceu diante de um amanhecer dourado. Sem ditadores nem toque de recolher, os %d sobreviventes se abraçaram sob o céu aberto — exaustos, feridos, mas ainda humanos." % alive
				},
				{
					"tag": "ATO II — A CARTA DA ARCA #04",
					"title": "RECONSTRUINDO EM COMUM",
					"art": "city_reborn",
					"text": "Cientistas reergueram energia limpa, agrônomos fizeram o solo brotar e artistas mantiveram viva a memória do colapso. Outras duas Arcas se uniram em uma república livre e sem fronteiras armadas."
				},
				{
					"tag": "ATO III — AS PRIMEIRAS FISSURAS",
					"title": "A MEMÓRIA É CURTA",
					"art": "horizon_gold",
					"text": "Vinte anos depois, as cidades cresceram e a escassez deu lugar a novas disputas por território, influência e poder. Os jovens que não ouviram as sirenes já discutiam fronteiras outra vez."
				},
				{
					"tag": "ATO IV — A PERGUNTA ETERNA",
					"title": "PAZ... MAS ATÉ QUANDO?",
					"art": "fragile_question",
					"text": "Você deu ao mundo uma segunda chance real de paz e liberdade. Olhando os primeiros muros sendo erguidos no horizonte distante, uma única dúvida ecoa: até quando a humanidade lembrará o que quase perdeu?"
				}
			]
		}

	# 6) SOBREVIVENTES DAS CINZAS (final intermediário realista)
	return {
		"id": "ash_survivors",
		"cinematic_mode": "hope_dawn",
		"title": "SOBREVIVENTES DAS CINZAS",
		"subtitle": "Escolhas imperfeitas salvaram o abrigo — agora começa a verdadeira prova.",
		"color": Color(0.68, 0.84, 0.96),
		"sky_tint": Color(0.76, 0.78, 0.80),
		"summary": "Entre concessões difíceis, crises técnicas e perdas ao longo dos 12 ciclos, %d sobreviventes conseguiram alcançar o dia da abertura. O futuro lá fora não é utopia nem condenação — é uma folha em branco manchada de cinza." % alive,
		"acts": [
			{
				"tag": "ATO I — FORA DO SUBTERRÂNEO",
				"title": "O PESO DOS 12 CICLOS",
				"art": "ruined_sky",
				"text": "A porta blindada rangeu pela última vez. Os %d sobreviventes saíram piscando contra a claridade cinzenta, carregando cicatrizes de cada decisão tomada no escuro." % alive
			},
			{
				"tag": "ATO II — ACAMPAMENTO PROVISÓRIO",
				"title": "ALIANÇAS IMPERFEITAS",
				"art": "city_reborn",
				"text": "Sem recursos sobrando e com facções desconfiadas, cada dia fora da Arca exige negociação dura. Não há heróis perfeitos aqui — apenas gente teimando em não desaparecer."
			},
			{
				"tag": "ATO III — NOVAS GERACÕES",
				"title": "ENTRE A ESPERANÇA E O MEDO",
				"art": "horizon_gold",
				"text": "Pequenas hortas brotam entre vigas retorcidas enquanto sentinelas vigiam a estrada. O mundo novo nasce dividido entre quem sonha em cooperar e quem só confia em muros altos."
			},
			{
				"tag": "ATO IV — AMANHÃ INCERTO",
				"title": "A CHAMA AINDA RESISTE",
				"art": "fragile_question",
				"text": "Você os trouxe vivos através das 36 estações e dos 12 ciclos. O que eles farão com a segunda chance nas cinzas... já não depende mais do operador do vagão."
			}
		]
	}
