class_name EventsFactory
extends RefCounted

## Seleciona crises da Fase 2 reagindo diretamente a quem você escolheu na Fase 1.

static func get_event_for_cycle(cycle: int) -> ArkEvent:
	# Prioriza crises causadas por escolhas da Fase 1 (espião / contaminado / político)
	if cycle == 2 and GameState.has_active_trait("contaminated") and not GameState.triggered_event_ids.has("rad_outbreak"):
		return _event_radiation_outbreak()

	if cycle == 3 and GameState.has_active_trait("spy") and not GameState.triggered_event_ids.has("spy_sabotage"):
		return _event_spy_sabotage()

	if cycle == 4 and GameState.has_active_trait("corrupt") and not GameState.triggered_event_ids.has("political_privileges"):
		return _event_political_privileges()

	match cycle:
		1:
			return _event_reactor_surge()
		2:
			return _event_claustrophobia()
		3:
			return _event_water_filter()
		4:
			return _event_ration_debate()
		5:
			if GameState.has_active_trait("spy") and not GameState.triggered_event_ids.has("spy_sabotage"):
				return _event_spy_sabotage()
			return _event_radio_signal()
		_:
			return _event_final_vote()


static func _event_reactor_surge() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "reactor_surge"
	ev.title = "OSCILAÇÃO NO REATOR"
	ev.room_id = "reactor"
	ev.is_emergency = true
	ev.description = "As barras de controle vibram com a onda de choque nuclear na superfície. A energia ameaça cair."
	ev.options = [
		{
			"label": "[Cientista/Eng.] Recalibrar núcleo com precisão",
			"required_professions": ["nuclear_scientist", "engineer"],
			"delta_power": 12, "delta_supplies": 0, "delta_morale": 8, "delta_politics": 5, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 0, "exposes_spy": false,
			"outcome": "O especialista estabilizou o núcleo em minutos. A Arca vibra em alívio."
		},
		{
			"label": "Desviar energia dos dormitórios para o núcleo",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": -5, "delta_morale": -14, "delta_politics": -6, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "exposes_spy": false,
			"outcome": "O reator aguentou, mas os moradores passaram dias no escuro e com frio."
		},
		{
			"label": "Forçar sobrecarga manual de emergência",
			"required_professions": [],
			"delta_power": -14, "delta_supplies": -8, "delta_morale": -6, "delta_politics": 0, "delta_contamination": 8,
			"auth_delta": 0, "demo_delta": 0, "exposes_spy": false,
			"outcome": "A gambiarra evitou o apagão total, mas vazou poeira radioativa no duto."
		}
	]
	return ev


static func _event_claustrophobia() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "claustrophobia"
	ev.title = "PÂNICO DO CONFINAMENTO"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	ev.description = "Meses sem ver o céu cobraram seu preço. Discussões explodem no refeitório e alguns querem abrir a escotilha."
	ev.options = [
		{
			"label": "[Artista] Organizar noite cultural e música ao vivo",
			"required_professions": ["artist"],
			"delta_power": -2, "delta_supplies": -3, "delta_morale": 20, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 1, "exposes_spy": false,
			"outcome": "A música ecoou pelas paredes de aço. As lágrimas viraram abraços e esperança."
		},
		{
			"label": "Distribuir ração extra para acalmar os ânimos",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -16, "delta_morale": 10, "delta_politics": 4, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 1, "exposes_spy": false,
			"outcome": "Barrigas cheias acalmaram o refeitório, mas o estoque sentiu o golpe."
		},
		{
			"label": "Impor toque de recolher rigoroso",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": -12, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "exposes_spy": false,
			"outcome": "As luzes apagaram cedo e o silêncio voltou — mas o ressentimento cresceu."
		}
	]
	return ev


static func _event_radiation_outbreak() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "rad_outbreak"
	ev.title = "SURTO NA ENFERMARIA"
	ev.room_id = "medbay"
	ev.is_emergency = true
	var sick := GameState.get_first_by_trait("contaminated")
	var name_str: String = sick.display_name if sick else "Um morador"
	ev.description = "%s entrou contaminado na Arca! Sintomas de radiação aparecem na enfermaria." % name_str
	ev.options = [
		{
			"label": "[Médico/Biólogo] Protocolo de descontaminação e soro",
			"required_professions": ["medic", "biologist"],
			"delta_power": -5, "delta_supplies": -8, "delta_morale": 4, "delta_politics": 5, "delta_contamination": -15,
			"auth_delta": 0, "demo_delta": 1, "exposes_spy": false,
			"outcome": "A equipe isolou o foco com ciência e calma. A contaminação recuou!"
		},
		{
			"label": "Trancar a Enfermaria em quarentena forçada",
			"required_professions": [],
			"delta_power": -4, "delta_supplies": -5, "delta_morale": -16, "delta_politics": -8, "delta_contamination": 5,
			"auth_delta": 2, "demo_delta": 0, "exposes_spy": false,
			"outcome": "O pânico tomou conta dos corredores, mas o surto foi parcialmente contido."
		},
		{
			"label": "Esconder o diagnóstico para evitar histeria",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": 2, "delta_politics": -4, "delta_contamination": 28,
			"auth_delta": 1, "demo_delta": 0, "exposes_spy": false,
			"outcome": "Ninguém entrou em pânico hoje, mas os níveis de radiação interna dispararam."
		}
	]
	return ev


static func _event_spy_sabotage() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "spy_sabotage"
	ev.title = "SABOTAGEM NOTURNA!"
	ev.room_id = "reactor"
	ev.is_emergency = true
	var spy := GameState.get_first_by_trait("spy")
	var hint: String = "Alguém mexeu nos disjuntores durante a madrugada."
	if spy:
		hint = "Cabos cortados perto do setor onde %s circulava à noite!" % spy.display_name
	ev.description = "Há um infiltrado dentro da Arca! %s" % hint
	ev.options = [
		{
			"label": "Abrir tribunal aberto e expor o infiltrado",
			"required_professions": [],
			"delta_power": -8, "delta_supplies": 0, "delta_morale": -4, "delta_politics": 12, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "exposes_spy": true,
			"outcome": "O espião foi desmascarado diante da comunidade e colocado sob vigilância."
		},
		{
			"label": "Instalar vigilância total e lei marcial",
			"required_professions": [],
			"delta_power": -10, "delta_supplies": 0, "delta_morale": -15, "delta_politics": 15, "delta_contamination": 0,
			"auth_delta": 3, "demo_delta": 0, "exposes_spy": true,
			"outcome": "O sabotador foi neutralizado à força, mas todos agora vivem sob suspeita."
		},
		{
			"label": "Abafar o caso para não rachar a Arca",
			"required_professions": [],
			"delta_power": -18, "delta_supplies": -10, "delta_morale": -6, "delta_politics": -16, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 0, "exposes_spy": false,
			"outcome": "O infiltrado continua livre nas sombras, minando a confiança na sua liderança."
		}
	]
	return ev


static func _event_political_privileges() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "political_privileges"
	ev.title = "COBRANÇA POLÍTICA"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	ev.description = "O Senador Artur exige porções maiores e quartos exclusivos, alegando que trouxe suprimentos no portão."
	ev.options = [
		{
			"label": "Recusar privilégios: na Arca todos são iguais",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": 14, "delta_politics": -8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "exposes_spy": false,
			"outcome": "Os moradores aplaudiram sua firmeza, mas o Senador jurou articular oposição."
		},
		{
			"label": "Ceder em segredo para manter apoio político",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -10, "delta_morale": -14, "delta_politics": 12, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "exposes_spy": false,
			"outcome": "Os boatos vazaram rápido. A elite está satisfeita, mas o refeitório ferve."
		}
	]
	return ev


static func _event_water_filter() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "water_filter"
	ev.title = "FILTRO DE ÁGUA SATURADO"
	ev.room_id = "lab"
	ev.is_emergency = true
	ev.description = "As membranas de purificação atingiram o limite. Sem solução rápida, a água ficará contaminada."
	ev.options = [
		{
			"label": "[Biólogo/Cientista] Sintetizar biofiltro no laboratório",
			"required_professions": ["biologist", "nuclear_scientist"],
			"delta_power": -4, "delta_supplies": 12, "delta_morale": 10, "delta_politics": 6, "delta_contamination": -10,
			"auth_delta": 0, "demo_delta": 0, "exposes_spy": false,
			"outcome": "O novo biofiltro superou o original! Água limpa e suprimentos preservados."
		},
		{
			"label": "Racionar água pela metade neste ciclo",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 4, "delta_morale": -14, "delta_politics": -8, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "exposes_spy": false,
			"outcome": "A sede aumentou a tensão, mas ninguém adoeceu."
		},
		{
			"label": "Ferver água usando energia máxima do reator",
			"required_professions": [],
			"delta_power": -18, "delta_supplies": -4, "delta_morale": 2, "delta_politics": 0, "delta_contamination": 4,
			"auth_delta": 0, "demo_delta": 0, "exposes_spy": false,
			"outcome": "O consumo elétrico disparou, mas a água permaneceu potável."
		}
	]
	return ev


static func _event_ration_debate() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "ration_debate"
	ev.title = "ASSEMBLEIA DE RACIONAMENTO"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	ev.description = "Os moradores exigem transparência sobre os estoques e querem votar o plano até a abertura."
	ev.options = [
		{
			"label": "Abrir os livros e formar Conselho Comunitário",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -6, "delta_morale": 14, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "exposes_spy": false,
			"outcome": "A transparência fortaleceu o senso de propósito coletivo."
		},
		{
			"label": "Censurar os números: o comando decide sozinho",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 8, "delta_morale": -12, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "exposes_spy": false,
			"outcome": "Você economizou estoque à força, consolidando poder absoluto na Arca."
		}
	]
	return ev


static func _event_radio_signal() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "radio_signal"
	ev.title = "SINAL DA SUPERFÍCIE"
	ev.room_id = "lab"
	ev.is_emergency = false
	ev.description = "O receptor captou outro abrigo pedindo coordenadas e troca de remédios quando as portas abrirem."
	ev.options = [
		{
			"label": "Responder ao sinal e propor aliança pós-abertura",
			"required_professions": [],
			"delta_power": -6, "delta_supplies": 0, "delta_morale": 14, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "exposes_spy": false,
			"outcome": "Saber que não estão sozinhos acendeu uma chama nova na Arca."
		},
		{
			"label": "Manter silêncio de rádio por segurança estratégica",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": 4, "delta_morale": -8, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "exposes_spy": false,
			"outcome": "Nenhuma localização vazou. Prudência fria — ou paranoia."
		}
	]
	return ev


static func _event_final_vote() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "final_vote"
	ev.title = "CONTAGEM PARA A ABERTURA"
	ev.room_id = "medbay"
	ev.is_emergency = false
	ev.description = "Os sensores externos indicam queda da radiação! Como a Arca deve preparar a saída para o Novo Mundo?"
	ev.options = [
		{
			"label": "[Cientista/Médico] Checagem completa antes de abrir",
			"required_professions": ["nuclear_scientist", "medic", "biologist"],
			"delta_power": -4, "delta_supplies": -4, "delta_morale": 14, "delta_politics": 10, "delta_contamination": -10,
			"auth_delta": 0, "demo_delta": 1, "exposes_spy": false,
			"outcome": "Trajes testados, vacinas prontas. A abertura será segura."
		},
		{
			"label": "Sair em formação armada sob comando central",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -4, "delta_morale": -4, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "exposes_spy": false,
			"outcome": "A escotilha se abre com disciplina férrea e armas em punho."
		},
		{
			"label": "Abrir as portas celebrando uma nova comunidade",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -6, "delta_morale": 16, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "exposes_spy": false,
			"outcome": "A luz do sol invade o concreto pela primeira vez em anos."
		}
	]
	return ev
