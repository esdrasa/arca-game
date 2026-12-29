class_name EventsFactory
extends RefCounted

## Seleciona crises da Fase 2 misturando:
## - Emergências técnicas com MINI-GAMES interativos (Among Us / Keep Talking and Nobody Explodes)
## - Dilemas políticos e emocionais profundos (Pai & Filha, Déspota estilo Duna, Senador, etc.)

static func get_event_for_cycle(cycle: int) -> ArkEvent:
	# EVENTO SECRETO: Cura da Criança Doente (se tiver Criança + Médica + Doador Aleatório de Medula Compatível!)
	if cycle >= 3 and not GameState.child_cured and not GameState.triggered_event_ids.has("secret_marrow_cure"):
		if GameState.has_active_trait("terminal_illness") and GameState.has_profession("medic") and GameState.has_active_trait("bone_marrow_match"):
			return _event_secret_marrow_cure()

	# EVENTO RARO SOBRENATURAL: se a Assombração despertou (ex.: após uma morte na Arca!)
	if GameState.haunting_active and not GameState.haunting_pacified and not GameState.triggered_event_ids.has("haunting_manifestation"):
		if cycle >= 3:
			return _event_haunting_manifestation()

	# Ciclo 1: Sempre abre com emergência interativa no Reator (Mini-Game KTANE: Corte de Fios!)
	if cycle == 1:
		return _event_reactor_surge()

	# Ciclo 2: Surto de Radiação (Mini-Game Válvulas) OU Pai & Filha OU Filtro de Água (Mini-Game Válvulas)
	if cycle == 2:
		if GameState.has_active_trait("contaminated") and not GameState.triggered_event_ids.has("rad_outbreak"):
			return _event_radiation_outbreak()
		if GameState.has_active_trait("terminal_illness") and not GameState.triggered_event_ids.has("terminal_daughter"):
			return _event_terminal_daughter()
		return _event_water_filter()

	# Ciclo 3: Falha no Sistema Central (Mini-Game Firewall 3x3) OU Ascensão Carismática (Duna)
	if cycle == 3:
		if GameState.has_active_trait("future_despot") and not GameState.triggered_event_ids.has("despot_rise_1"):
			return _event_despot_charisma()
		return _event_cyber_lockdown()

	# Ciclo 4: Sabotagem de Energia (Mini-Game Distribuidor Among Us) — sempre interativo!
	if cycle == 4:
		if GameState.has_active_trait("spy") and not GameState.triggered_event_ids.has("spy_sabotage"):
			return _event_spy_sabotage()
		return _event_power_distributor()

	# Ciclo 5: Clímax político (O Trono da Arca — Duna / Senador / Firewall ou Válvulas pendente)
	if cycle == 5:
		if GameState.has_active_trait("future_despot") and not GameState.triggered_event_ids.has("despot_rise_2"):
			return _event_despot_cult()
		if not GameState.triggered_event_ids.has("cyber_lockdown"):
			return _event_cyber_lockdown()
		if GameState.has_active_trait("corrupt") and not GameState.triggered_event_ids.has("political_privileges"):
			return _event_political_privileges()
		return _event_radio_signal()

	# Ciclo 6: Contagem final antes da Abertura da Arca
	return _event_final_vote()


static func _event_reactor_surge() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "reactor_surge"
	ev.title = "⚡ SOBRECARGA NO REATOR NUCLEAR"
	ev.room_id = "reactor"
	ev.is_emergency = true
	ev.description = "As barras de controle dispararam após a onda de choque! É preciso abrir a caixa de fusíveis e cortar o fio exato seguindo o manual antes da fusão."
	ev.minigame_type = "wires"
	ev.minigame_specialist_tags = ["nuclear_scientist", "engineer"]
	ev.minigame_success = {
		"delta_power": 14, "delta_supplies": 0, "delta_morale": 10, "delta_politics": 6, "delta_contamination": 0,
		"outcome": "Reator estabilizado na mão! A Arca inteira respirou aliviada."
	}
	ev.minigame_fail = {
		"delta_power": -28, "delta_supplies": -10, "delta_morale": -22, "delta_politics": -12, "delta_contamination": 22,
		"kills_in_room": true,
		"outcome": "EXPLOSÃO NO PAINEL DO REATOR! Um morador não resistiu e a radiação subiu perigosamente."
	}
	ev.options = [
		{
			"label": "Cortar energia dos dormitórios sem mexer no painel (-14 Moral)",
			"required_professions": [],
			"delta_power": -4, "delta_supplies": -4, "delta_morale": -14, "delta_politics": -6, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false,
			"outcome": "Você evitou abrir o reator, mas deixou os moradores no escuro e congelando."
		}
	]
	return ev


static func _event_cyber_lockdown() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "cyber_lockdown"
	ev.title = "💻 BLOQUEIO DO FIREWALL CENTRAL"
	ev.room_id = "lab"
	ev.is_emergency = true
	ev.description = "O computador central travou em protocolo militar antigo, trancando sensores e registros. Resolva a sequência luminosa 3×3 para recuperar o controle!"
	ev.minigame_type = "reactor_seq"
	ev.minigame_specialist_tags = ["computer_scientist"]
	ev.minigame_success = {
		"delta_power": 10, "delta_supplies": 8, "delta_morale": 8, "delta_politics": 12, "delta_contamination": -4,
		"exposes_spy": true,
		"outcome": "Firewall destravado com sucesso! Os logs de segurança foram auditados."
	}
	ev.minigame_fail = {
		"delta_power": -16, "delta_supplies": -10, "delta_morale": -8, "delta_politics": -8, "delta_contamination": 0,
		"outcome": "Falha na autenticação! O sistema reiniciou à força queimando parte dos suprimentos."
	}
	ev.options = [
		{
			"label": "Forçar reinício bruto do servidor (-14 Energia, -8 Suprim.)",
			"required_professions": [],
			"delta_power": -14, "delta_supplies": -8, "delta_morale": -6, "delta_politics": -4, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "As válvulas voltaram, mas parte do controle automatizado queimou."
		}
	]
	return ev


static func _event_spy_sabotage() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "spy_sabotage"
	ev.title = "⚙ SABOTAGEM NO DISTRIBUIDOR!"
	ev.room_id = "reactor"
	ev.is_emergency = true
	var spy := GameState.get_first_by_trait("spy")
	var hint: String = "Alguém desregulou os 3 rotores de energia durante a madrugada!"
	if spy:
		hint = "%s foi visto saindo do painel de energia antes das luzes apagarem!" % spy.display_name
	ev.description = "Há um infiltrado sabotando a Arca! %s Sincronize os 3 rotores antes do apagão total." % hint
	ev.minigame_type = "distributor"
	ev.minigame_specialist_tags = ["engineer", "computer_scientist"]
	ev.minigame_success = {
		"delta_power": 12, "delta_supplies": 0, "delta_morale": 8, "delta_politics": 14, "delta_contamination": 0,
		"exposes_spy": true,
		"outcome": "Distribuidor sincronizado a tempo e o sabotador foi desmascarado diante da Arca!"
	}
	ev.minigame_fail = {
		"delta_power": -26, "delta_supplies": -12, "delta_morale": -20, "delta_politics": -18, "delta_contamination": 0,
		"kills_in_room": true,
		"outcome": "APAGÃO TOTAL NO SETOR! O sabotador eliminou uma testemunha no escuro e escapou!"
	}
	ev.options = [
		{
			"label": "Decretar Lei Marcial e trancar os setores sem calibrar (-15 Moral)",
			"required_professions": [],
			"delta_power": -10, "delta_supplies": 0, "delta_morale": -15, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 3, "demo_delta": 0, "despot_delta": 2, "exposes_spy": true,
			"outcome": "O sabotador foi capturado à força, mas todos agora vivem sob medo constante."
		}
	]
	return ev


static func _event_power_distributor() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "power_distributor"
	ev.title = "⚙ DESSINCRONIA NOS ROTORES"
	ev.room_id = "reactor"
	ev.is_emergency = true
	ev.description = "Os geradores auxiliares saíram de fase e ameaçam derrubar o suporte de vida. Trave os 3 rotores na zona verde!"
	ev.minigame_type = "distributor"
	ev.minigame_specialist_tags = ["engineer", "nuclear_scientist"]
	ev.minigame_success = {
		"delta_power": 14, "delta_supplies": 4, "delta_morale": 8, "delta_politics": 6, "delta_contamination": 0,
		"outcome": "Rotores perfeitamente sincronizados! A rede elétrica voltou a 100%."
	}
	ev.minigame_fail = {
		"delta_power": -18, "delta_supplies": -6, "delta_morale": -10, "delta_politics": -4, "delta_contamination": 0,
		"outcome": "Oscilação queimou fusíveis reservas e derrubou o moral do bunker."
	}
	ev.options = [
		{
			"label": "Queimar reservas de emergência para compensar (-14 Suprim.)",
			"required_professions": [],
			"delta_power": 2, "delta_supplies": -14, "delta_morale": -4, "delta_politics": 0, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "O gerador a diesel segurou a carga, consumindo preciosas reservas."
		}
	]
	return ev


static func _event_radiation_outbreak() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "rad_outbreak"
	ev.title = "☢ SURTO DE RADIAÇÃO NA ENFERMARIA"
	ev.room_id = "medbay"
	ev.is_emergency = true
	var sick := GameState.get_first_by_trait("contaminated")
	var name_str: String = sick.display_name if sick else "Um morador"
	ev.description = "%s trouxe radiação para a Arca! Equilibre manualmente as 3 válvulas de pressão e filtragem para descontaminar o ar." % name_str
	ev.minigame_type = "valves"
	ev.minigame_specialist_tags = ["medic", "biologist"]
	ev.minigame_success = {
		"delta_power": -4, "delta_supplies": -4, "delta_morale": 8, "delta_politics": 6, "delta_contamination": -18,
		"outcome": "Filtragem estabilizada! O foco de contaminação foi controlado com precisão."
	}
	ev.minigame_fail = {
		"delta_power": -12, "delta_supplies": -14, "delta_morale": -22, "delta_politics": -12, "delta_contamination": 34,
		"kills_in_room": true,
		"outcome": "COLAPSO NAS VÁLVULAS! A nuvem radioativa vitimou um morador na enfermaria!"
	}
	ev.options = [
		{
			"label": "Lacrar a Enfermaria em quarentena forçada (-16 Moral)",
			"required_professions": [],
			"delta_power": -4, "delta_supplies": -5, "delta_morale": -16, "delta_politics": -8, "delta_contamination": 4,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false,
			"outcome": "O pânico tomou conta dos corredores, mas o surto foi parcialmente contido."
		}
	]
	return ev


static func _event_water_filter() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "water_filter"
	ev.title = "☢ ESTUFA HIDROPÔNICA & FILTROS"
	ev.room_id = "hydroponics"
	ev.is_emergency = true
	ev.description = "As membranas de purificação atingiram pressão crítica! Estabilize as 3 válvulas na zona verde para purificar o sistema."
	ev.minigame_type = "valves"
	ev.minigame_specialist_tags = ["biologist", "medic", "nuclear_scientist"]
	ev.minigame_success = {
		"delta_power": -2, "delta_supplies": 14, "delta_morale": 10, "delta_politics": 6, "delta_contamination": -10,
		"outcome": "Purificação concluída! Água limpa e suprimentos preservados."
	}
	ev.minigame_fail = {
		"delta_power": -8, "delta_supplies": -12, "delta_morale": -10, "delta_politics": -6, "delta_contamination": 14,
		"outcome": "O filtro rompeu parcialmente, reduzindo o estoque de água potável."
	}
	ev.options = [
		{
			"label": "Racionar água pela metade sem mexer nas válvulas (-14 Moral)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 4, "delta_morale": -14, "delta_politics": -8, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "A sede aumentou a tensão, mas ninguém adoeceu."
		}
	]
	return ev


static func _event_terminal_daughter() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "terminal_daughter"
	ev.title = "A ÚLTIMA NOITE DE SOFIA"
	ev.room_id = "medbay"
	ev.is_emergency = false
	ev.description = "A febre da pequena Sofia piorou na Enfermaria. Marcos segura a mão da filha em silêncio e olha para você. Os outros moradores se reúnem na porta, abalados."
	ev.options = [
		{
			"label": "[Médico] Usar sedativos raros e cuidados paliativos completos",
			"required_professions": ["medic"],
			"delta_power": 0, "delta_supplies": -10, "delta_morale": 22, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": false, "comforts_daughter": true,
			"outcome": "Sofia sorriu sem dor ouvindo histórias antes de adormecer em paz. Toda a Arca reencontrou sua humanidade."
		},
		{
			"label": "[Artista] Fazer uma vigília musical para aliviar o medo dela",
			"required_professions": ["artist"],
			"delta_power": 0, "delta_supplies": -4, "delta_morale": 18, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0, "exposes_spy": false, "comforts_daughter": true,
			"outcome": "A melodia suave encheu a enfermaria. Mesmo no fim do mundo, vocês não se tornaram monstros."
		},
		{
			"label": "Racionar os remédios: guardar tudo para quem pode trabalhar",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 6, "delta_morale": -22, "delta_politics": -10, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false, "comforts_daughter": false,
			"outcome": "Os estoques foram poupados, mas o choro de Marcos ecoou pelos corredores de metal por dias."
		}
	]
	return ev


static func _event_despot_charisma() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "despot_rise_1"
	ev.title = "A VOZ DO PROFETA"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	ev.description = "Daniel Valen fez um discurso eletrizante no refeitório. Os moradores o chamam de 'O Guia'. Ele se oferece para organizar a disciplina interna em seu nome."
	ev.options = [
		{
			"label": "Aceitar a ajuda de Daniel — precisamos de união agora!",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 4, "delta_morale": 18, "delta_politics": 14, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 3, "exposes_spy": false,
			"outcome": "A moral disparou instantaneamente — mas agora os moradores olham para Daniel antes de olhar para você."
		},
		{
			"label": "[Cientista Comp./Artista] Expor a retórica manipuladora em debate aberto",
			"required_professions": ["computer_scientist", "artist"],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": 6, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": -2, "exposes_spy": false,
			"outcome": "O debate quebrou o transe coletivo. Daniel sorriu friamente e recuou... por enquanto."
		},
		{
			"label": "Limitar suas reuniões e reforçar o conselho igualitário",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": -8, "delta_politics": -4, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": -1, "exposes_spy": false,
			"outcome": "Seus seguidores protestaram, mas você manteve o controle civil da Arca."
		}
	]
	return ev


static func _event_despot_cult() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "despot_rise_2"
	ev.title = "O TRONO DA ARCA (DUNA)"
	ev.room_id = "cafeteria"
	ev.is_emergency = true
	ev.description = "A máscara caiu: Daniel Valen reuniu fiéis leais e proclama que só uma liderança absoluta purificará o Novo Mundo. Ele exige o comando da escotilha."
	ev.options = [
		{
			"label": "Ajoelhar-se e governar sob o novo Império de Daniel",
			"required_professions": [],
			"delta_power": 6, "delta_supplies": 6, "delta_morale": 4, "delta_politics": 16, "delta_contamination": 0,
			"auth_delta": 3, "demo_delta": 0, "despot_delta": 4, "exposes_spy": false,
			"outcome": "A ordem é absoluta. O carisma virou tirania messiânica — a Arca agora marcha sob um único nome."
		},
		{
			"label": "[Cientista Comp.] Bloquear acessos eletrônicos do culto e isolar Daniel",
			"required_professions": ["computer_scientist"],
			"delta_power": -6, "delta_supplies": 0, "delta_morale": -4, "delta_politics": 12, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": -4, "exposes_spy": false,
			"outcome": "Os códigos de bloqueio frustraram o golpe sem derramamento de sangue. O mito do profeta rachou."
		},
		{
			"label": "Confrontar Daniel na frente de todos pelo futuro livre da Arca",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -6, "delta_morale": -12, "delta_politics": -10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 3, "despot_delta": -3, "exposes_spy": false,
			"outcome": "O confronto dividiu a Arca ao meio, mas impediu que o culto tomasse o controle total."
		}
	]
	return ev


static func _event_political_privileges() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "political_privileges"
	ev.title = "COBRANÇA POLÍTICA"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	ev.description = "O político influente exige porções maiores e quartos exclusivos, alegando que garantiu suprimentos extras na entrada."
	ev.options = [
		{
			"label": "Recusar privilégios: na Arca todos são iguais",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": 14, "delta_politics": -8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": false,
			"outcome": "Os moradores aplaudiram sua firmeza, mas a elite prometeu retaliação."
		},
		{
			"label": "Ceder em segredo para manter apoio político",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -10, "delta_morale": -14, "delta_politics": 12, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false,
			"outcome": "Os boatos vazaram rápido. A elite está satisfeita, mas o refeitório ferve."
		}
	]
	return ev


static func _event_radio_signal() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "radio_signal"
	ev.title = "SINAL DE OUTRA ARCA"
	ev.room_id = "command"
	ev.is_emergency = false
	ev.description = "O receptor captou outra Arca compacta pedindo coordenadas e troca de remédios quando as rampas abrirem."
	ev.options = [
		{
			"label": "[Cientista da Computação] Decodificar sinal com canal criptografado",
			"required_professions": ["computer_scientist"],
			"delta_power": -2, "delta_supplies": 6, "delta_morale": 16, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": false,
			"outcome": "Vocês estabeleceram uma aliança segura com outra Arca sem expor vulnerabilidades!"
		},
		{
			"label": "Responder em canal aberto e propor aliança",
			"required_professions": [],
			"delta_power": -6, "delta_supplies": 0, "delta_morale": 12, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": false,
			"outcome": "Saber que não estão sozinhos acendeu uma chama nova na Arca."
		},
		{
			"label": "Manter silêncio de rádio por segurança estratégica",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": 4, "delta_morale": -8, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false,
			"outcome": "Nenhuma localização vazou. Prudência fria — ou paranoia."
		}
	]
	return ev


static func _event_final_vote() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "final_vote"
	ev.title = "CONTAGEM PARA A ABERTURA"
	ev.room_id = "command"
	ev.is_emergency = false
	ev.description = "Os sensores externos confirmam a queda da radiação! A rampa hidráulica da Arca está pronta para descer."
	ev.options = [
		{
			"label": "[Médico / Física Nuclear] Checagem completa antes de abrir",
			"required_professions": ["nuclear_scientist", "medic", "biologist"],
			"delta_power": -4, "delta_supplies": -4, "delta_morale": 14, "delta_politics": 10, "delta_contamination": -10,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0, "exposes_spy": false,
			"outcome": "Trajes testados, vacinas prontas. A abertura será segura."
		},
		{
			"label": "Sair em formação armada sob comando central",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -4, "delta_morale": -4, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false,
			"outcome": "A escotilha se abre com disciplina férrea."
		},
		{
			"label": "Abrir as portas celebrando uma nova comunidade",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -6, "delta_morale": 16, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": false,
			"outcome": "A luz do amanhecer invade o concreto da Arca pela primeira vez em anos."
		}
	]
	return ev


static func _event_haunting_manifestation() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "haunting_manifestation"
	ev.title = "👁 PRESENÇA DESCONHECIDA NA ARCA"
	ev.room_id = "medbay"
	ev.is_emergency = true
	var ghost_hint: String = "As câmeras contam UM morador a mais no escuro."
	if GameState.last_deceased_name != "":
		ghost_hint = "Sussurros com a voz de %s ecoam pelos alto-falantes e as câmeras contam um morador a mais no escuro!" % GameState.last_deceased_name
	ev.description = "ALGO ENTROU NA ARCA SEM QUE NINGUÉM PERCEBESSE. %s As luzes morrem e o pânico paralisa o abrigo." % ghost_hint
	ev.minigame_type = "reactor_seq"
	ev.minigame_specialist_tags = ["computer_scientist", "family_terminal"]
	ev.minigame_success = {
		"delta_power": -12, "delta_supplies": 0, "delta_morale": 12, "delta_politics": 8, "delta_contamination": 0,
		"pacifies_haunting": true,
		"outcome": "Você sobrecarregou os refletores de emergência e expulsou a anomalia das sombras!"
	}
	ev.minigame_fail = {
		"delta_power": -30, "delta_supplies": 0, "delta_morale": -50, "delta_politics": -30, "delta_contamination": 0,
		"haunting_defeat": true,
		"outcome": "As luzes se apagaram de vez... e a sombra avançou sobre a Sala de Controle."
	}
	ev.options = [
		{
			"label": "[Criança Doente] \"Ela só está perdida no escuro...\" — Deixar a criança guiar a sombra",
			"required_professions": ["family_terminal"],
			"delta_power": 4, "delta_supplies": 0, "delta_morale": 26, "delta_politics": 14, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": false, "pacifies_haunting": true,
			"outcome": "A criança estendeu a mão no corredor escuro e sussurrou uma canção. A sombra se dissolveu em luz quente — a Arca inteira chorou de alívio."
		},
		{
			"label": "Lacrar metade dos corredores e queimar energia máxima nos holofotes (-28 Energia, -22 Moral)",
			"required_professions": [],
			"delta_power": -28, "delta_supplies": -14, "delta_morale": -22, "delta_politics": -10, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false, "pacifies_haunting": true,
			"outcome": "Os holofotes queimaram boa parte da reserva elétrica, mas os sussurros cessaram."
		}
	]
	return ev


static func _event_secret_marrow_cure() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "secret_marrow_cure"
	ev.title = "★ DESCOBERTA GENÉTICA: MEDULA COMPATÍVEL!"
	ev.room_id = "medbay"
	ev.is_emergency = false
	var medic := GameState.get_first_by_profession("medic")
	var donor := GameState.get_first_by_trait("bone_marrow_match")
	var fam := GameState.get_first_by_trait("terminal_illness")
	var med_name: String = medic.display_name if medic != null else "A médica"
	var donor_name: String = donor.display_name if donor != null else "um morador"
	var child_name: String = fam.display_name if fam != null else "a criança"
	ev.description = "%s cruzou os exames de sangue da Arca e descobriu um milagre: %s tem medula óssea 100%% compatível com %s! Um transplante de emergência pode salvá-la definitivamente." % [med_name, donor_name, child_name]
	ev.minigame_type = "valves"
	ev.minigame_specialist_tags = ["medic"]
	ev.minigame_success = {
		"delta_power": -6, "delta_supplies": -8, "delta_morale": 30, "delta_politics": 18, "delta_contamination": 0,
		"cures_child": true,
		"donor_name": donor_name,
		"outcome": "MILAGRE NA ENFERMARIA! O transplante de medula foi um sucesso — a criança está CURADA!"
	}
	ev.minigame_fail = {
		"delta_power": -8, "delta_supplies": -10, "delta_morale": -12, "delta_politics": -4, "delta_contamination": 0,
		"outcome": "A pressão cirúrgica oscilou e o procedimento precisou ser interrompido por segurança."
	}
	ev.options = [
		{
			"label": "Adiar a cirurgia para poupar medicamentos (-10 Moral)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": -10, "delta_politics": -6, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "Você escolheu não arriscar os estoques médicos."
		}
	]
	return ev
