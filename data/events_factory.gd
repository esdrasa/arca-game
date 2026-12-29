class_name EventsFactory
extends RefCounted

## Seleciona crises da Fase 2 reagindo diretamente às escolhas da Fase 1
## (Cientista da Computação, Médico, Pai & Filha terminal, Déspota estilo Duna, Espiões e Contaminados).

static func get_event_for_cycle(cycle: int) -> ArkEvent:
	# Arco 1: Doença terminal da filha (Marcos & Sofia)
	if cycle == 2 and GameState.has_active_trait("terminal_illness") and not GameState.triggered_event_ids.has("terminal_daughter"):
		return _event_terminal_daughter()

	# Arco 2: Ascensão do líder carismático (Daniel Valen — estilo Duna)
	if cycle == 3 and GameState.has_active_trait("future_despot") and not GameState.triggered_event_ids.has("despot_rise_1"):
		return _event_despot_charisma()

	if cycle == 5 and GameState.has_active_trait("future_despot") and not GameState.triggered_event_ids.has("despot_rise_2"):
		return _event_despot_cult()

	# Arco 3: Contaminação interna
	if cycle == 2 and GameState.has_active_trait("contaminated") and not GameState.triggered_event_ids.has("rad_outbreak"):
		return _event_radiation_outbreak()

	# Arco 4: Espião sabotando (Cientista da Computação pode rastrear pelos logs!)
	if cycle == 4 and GameState.has_active_trait("spy") and not GameState.triggered_event_ids.has("spy_sabotage"):
		return _event_spy_sabotage()

	# Arco 5: Senador exigindo privilégios
	if cycle == 4 and GameState.has_active_trait("corrupt") and not GameState.triggered_event_ids.has("political_privileges"):
		return _event_political_privileges()

	match cycle:
		1:
			return _event_reactor_surge()
		2:
			return _event_claustrophobia()
		3:
			return _event_cyber_lockdown()
		4:
			return _event_water_filter()
		5:
			if GameState.has_active_trait("spy") and not GameState.triggered_event_ids.has("spy_sabotage"):
				return _event_spy_sabotage()
			return _event_radio_signal()
		_:
			return _event_final_vote()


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
			"outcome": "Sofia sorriu sem dor ouvindo histórias no refeitório antes de adormecer em paz. Marcos jurou lealdade eterna e toda a Arca reencontrou sua humanidade."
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
			"outcome": "Os estoques foram poupados, mas o choro de Marcos ecoou pelos corredores de metal por dias. O clima na Arca esfriou."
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
	ev.description = "A máscara caiu: Daniel Valen reuniu fiéis leais e proclama que só uma liderança absoluta purificará o Novo Mundo. Ele exige que você entregue o comando da escotilha."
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


static func _event_cyber_lockdown() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "cyber_lockdown"
	ev.title = "FALHA NO SISTEMA CENTRAL"
	ev.room_id = "lab"
	ev.is_emergency = true
	ev.description = "O computador central da Arca travou em modo de protocolo militar antigo, bloqueando válvulas de ventilação e registros de estoque."
	ev.options = [
		{
			"label": "[Cientista da Computação] Reescrever firmware e auditar acessos",
			"required_professions": ["computer_scientist"],
			"delta_power": 10, "delta_supplies": 8, "delta_morale": 8, "delta_politics": 10, "delta_contamination": -4,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0, "exposes_spy": true,
			"outcome": "Firmware reescrito em tempo recorde! De quebra, a auditoria revelou anomalias de segurança nos logs."
		},
		{
			"label": "Reiniciar o servidor à força (perde dados e energia)",
			"required_professions": [],
			"delta_power": -14, "delta_supplies": -8, "delta_morale": -6, "delta_politics": -4, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "As válvulas voltaram, mas parte do controle automatizado queimou no processo."
		}
	]
	return ev


static func _event_reactor_surge() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "reactor_surge"
	ev.title = "OSCILAÇÃO NO REATOR"
	ev.room_id = "reactor"
	ev.is_emergency = true
	ev.description = "As barras de controle vibram com a onda de choque nuclear na superfície. A energia ameaça cair."
	ev.options = [
		{
			"label": "[Física Nuclear / Eng.] Recalibrar núcleo com precisão",
			"required_professions": ["nuclear_scientist", "engineer"],
			"delta_power": 12, "delta_supplies": 0, "delta_morale": 8, "delta_politics": 5, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "O especialista estabilizou o núcleo em minutos. A Arca vibra em alívio."
		},
		{
			"label": "Desviar energia dos dormitórios para o núcleo",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": -5, "delta_morale": -14, "delta_politics": -6, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false,
			"outcome": "O reator aguentou, mas os moradores passaram dias no escuro e com frio."
		},
		{
			"label": "Forçar sobrecarga manual de emergência",
			"required_professions": [],
			"delta_power": -14, "delta_supplies": -8, "delta_morale": -6, "delta_politics": 0, "delta_contamination": 8,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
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
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0, "exposes_spy": false,
			"outcome": "A música ecoou pelas paredes de aço. As lágrimas viraram abraços e esperança."
		},
		{
			"label": "Distribuir ração extra para acalmar os ânimos",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -16, "delta_morale": 10, "delta_politics": 4, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0, "exposes_spy": false,
			"outcome": "Barrigas cheias acalmaram o refeitório, mas o estoque sentiu o golpe."
		},
		{
			"label": "Impor toque de recolher rigoroso",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": -12, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false,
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
			"label": "[Médico / Biólogo] Protocolo de descontaminação e soro",
			"required_professions": ["medic", "biologist"],
			"delta_power": -5, "delta_supplies": -8, "delta_morale": 4, "delta_politics": 5, "delta_contamination": -15,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0, "exposes_spy": false,
			"outcome": "A equipe isolou o foco com ciência e calma. A contaminação recuou!"
		},
		{
			"label": "Trancar a Enfermaria em quarentena forçada",
			"required_professions": [],
			"delta_power": -4, "delta_supplies": -5, "delta_morale": -16, "delta_politics": -8, "delta_contamination": 5,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1, "exposes_spy": false,
			"outcome": "O pânico tomou conta dos corredores, mas o surto foi parcialmente contido."
		},
		{
			"label": "Esconder o diagnóstico para evitar histeria",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": 2, "delta_politics": -4, "delta_contamination": 28,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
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
			"label": "[Cientista da Computação] Rastrear crachá digital e capturar sem pânico",
			"required_professions": ["computer_scientist"],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": 6, "delta_politics": 16, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": true,
			"outcome": "Logs biométricos provaram a sabotagem com precisão cirúrgica. O infiltrado foi neutralizado."
		},
		{
			"label": "Instalar vigilância total e lei marcial",
			"required_professions": [],
			"delta_power": -10, "delta_supplies": 0, "delta_morale": -15, "delta_politics": 14, "delta_contamination": 0,
			"auth_delta": 3, "demo_delta": 0, "despot_delta": 2, "exposes_spy": true,
			"outcome": "O sabotador foi neutralizado à força, mas todos agora vivem sob suspeita."
		},
		{
			"label": "Abafar o caso para não rachar a Arca",
			"required_professions": [],
			"delta_power": -18, "delta_supplies": -10, "delta_morale": -6, "delta_politics": -16, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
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
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": false,
			"outcome": "Os moradores aplaudiram sua firmeza, mas o Senador jurou articular oposição."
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


static func _event_water_filter() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "water_filter"
	ev.title = "FILTRO DE ÁGUA SATURADO"
	ev.room_id = "lab"
	ev.is_emergency = true
	ev.description = "As membranas de purificação atingiram o limite. Sem solução rápida, a água ficará contaminada."
	ev.options = [
		{
			"label": "[Biólogo / Física Nuclear] Sintetizar biofiltro no laboratório",
			"required_professions": ["biologist", "nuclear_scientist"],
			"delta_power": -4, "delta_supplies": 12, "delta_morale": 10, "delta_politics": 6, "delta_contamination": -10,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "O novo biofiltro superou o original! Água limpa e suprimentos preservados."
		},
		{
			"label": "Racionar água pela metade neste ciclo",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 4, "delta_morale": -14, "delta_politics": -8, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "A sede aumentou a tensão, mas ninguém adoeceu."
		},
		{
			"label": "Ferver água usando energia máxima do reator",
			"required_professions": [],
			"delta_power": -18, "delta_supplies": -4, "delta_morale": 2, "delta_politics": 0, "delta_contamination": 4,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0, "exposes_spy": false,
			"outcome": "O consumo elétrico disparou, mas a água permaneceu potável."
		}
	]
	return ev


static func _event_radio_signal() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "radio_signal"
	ev.title = "SINAL DA SUPERFÍCIE"
	ev.room_id = "lab"
	ev.is_emergency = false
	ev.description = "O receptor captou outra Arca compacta pedindo coordenadas e troca de remédios quando as rampas abrirem."
	ev.options = [
		{
			"label": "[Cientista da Computação] Decodificar sinal com canal criptografado seguro",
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
	ev.room_id = "medbay"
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
			"label": "Baixar a rampa celebrando uma nova comunidade",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -6, "delta_morale": 16, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "exposes_spy": false,
			"outcome": "A luz do amanhecer invade o concreto da Arca pela primeira vez em anos."
		}
	]
	return ev
