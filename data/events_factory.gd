class_name EventsFactory
extends RefCounted

## Motor Narrativo de 12 Ciclos da Fase 2 (nível Detroit: Become Human):
## - Diálogos profundos em múltiplas falas estrelados pelos personagens REAIS que você embarcou!
## - Consequências reais: perda de especialistas por doença/acidente/motim dificulta mini-games futuros!
## - Decisões ideológicas sobre o Novo Mundo definindo 6 finais distintos em múltiplos atos.

static func _who(tags: Array[String], fallback: String) -> String:
	for t: String in tags:
		var r := GameState.get_first_by_profession(t)
		if r != null:
			return r.display_name
	return fallback


static func _who_trait(trait_name: String, fallback: String) -> String:
	var r := GameState.get_first_by_trait(trait_name)
	return r.display_name if r != null else fallback


static func _line(speaker: String, role: String, color_hex: String, text: String) -> Dictionary:
	return {"speaker": speaker, "role": role, "color": color_hex, "text": text}


static func _set_cycle_title(ev: ArkEvent, cycle: int, icon: String, short_title: String) -> ArkEvent:
	ev.title = "%s CICLO %d — %s" % [icon, cycle, short_title]
	return ev


static func _pick_from_pool(candidates: Array[Dictionary], cycle: int) -> ArkEvent:
	## Escolhe um evento não repetido da faixa com pesos reativos aos moradores reais da Arca,
	## determinístico pela seed da partida (GameState.run_seed)!
	var available: Array[Dictionary] = []
	for item: Dictionary in candidates:
		var eid: String = String(item["id"])
		if not GameState.triggered_event_ids.has(eid):
			available.append(item)
	if available.is_empty():
		available = candidates

	var rng := RandomNumberGenerator.new()
	rng.seed = hash(str(GameState.run_seed) + "_" + str(cycle) + "_" + str(GameState.triggered_event_ids.size()))

	var total_w: float = 0.0
	for item: Dictionary in available:
		total_w += maxf(float(item.get("weight", 1.0)), 0.1)

	var roll: float = rng.randf() * total_w
	var accum: float = 0.0
	var chosen: Dictionary = available[0]
	for item: Dictionary in available:
		accum += maxf(float(item.get("weight", 1.0)), 0.1)
		if roll <= accum:
			chosen = item
			break

	var fn: Callable = chosen["fn"]
	var ev: ArkEvent = fn.call()
	return _set_cycle_title(ev, cycle, String(chosen["icon"]), String(chosen["label"]))


static func get_event_for_cycle(cycle: int) -> ArkEvent:
	# Âncoras narrativas fixas: Ciclo 1 (Reator), Ciclo 11 (Assembleia do Novo Mundo), Ciclo 12 (Comporta Final)
	if cycle == 1:
		return _event_c1_reactor_surge()
	if cycle == 11:
		return _event_c11_new_world_assembly()
	if cycle >= 12:
		return _event_c12_final_breach_check()

	# Eventos condicionais de marcos emocionais / Final Secreto!
	if cycle == 6 and GameState.has_active_trait("terminal_illness"):
		return _event_c6_child_fever()
	if cycle == 9 and not GameState.child_cured and GameState.has_active_trait("terminal_illness") and GameState.has_profession("medic") and GameState.has_active_trait("bone_marrow_match"):
		return _event_c9_secret_marrow_cure()

	var has_spy: bool = GameState.has_active_trait("spy") and GameState.spies_exposed == 0
	var has_rad: bool = GameState.has_active_trait("contaminated") or GameState.internal_contamination >= 20
	var has_despot: bool = GameState.has_active_trait("future_despot")

	# Faixa Inicial (Ciclos 2–4): pool dinâmico com 5 eventos distintos!
	if cycle <= 4:
		var early_pool: Array[Dictionary] = [
			{"id": "c2_ration_war", "icon": "🍞", "label": "GUERRA DE RAÇÕES NO REFEITÓRIO", "weight": 1.3, "fn": _event_c2_ration_war},
			{"id": "c3_specialist_illness", "icon": "☣", "label": "FEBRE DOS DUTOS (RISCO DE PERDA!)", "weight": 1.6 if has_rad else 1.2, "fn": _event_c3_specialist_illness},
			{"id": "c4_firewall_spy", "icon": "💻", "label": "CAÇA AO INFILTRADO NO FIREWALL", "weight": 2.1 if has_spy else 1.1, "fn": _event_c4_firewall_and_spy},
			{"id": "c_early_water_reclaimer", "icon": "💧", "label": "COLAPSO DO PURIFICADOR DE ÁGUA", "weight": 1.1, "fn": _event_early_water_reclaimer},
			{"id": "c_early_radio_distress", "icon": "📡", "label": "SINAL DE SOCORRO DA ESTAÇÃO 14", "weight": 1.3, "fn": _event_early_radio_distress}
		]
		return _pick_from_pool(early_pool, cycle)

	# Faixa Intermediária (Ciclos 5–8): pool dinâmico com 6 eventos distintos!
	if cycle <= 8:
		var mid_pool: Array[Dictionary] = [
			{"id": "c5_prophet_sermon", "icon": "✦", "label": "O DISCURSO DO NOVO MUNDO", "weight": 2.2 if has_despot else 1.1, "fn": _event_c5_prophet_sermon},
			{"id": "c6_hydro_collapse", "icon": "🌿", "label": "PRAGA NA ESTUFA HIDROPÔNICA", "weight": 1.2, "fn": _event_c6_hydroponics_collapse},
			{"id": "c7_rotor_blackout", "icon": "⚡", "label": "APAGÃO NA TURBINA CENTRAL", "weight": 1.3, "fn": _event_c7_rotor_blackout},
			{"id": "c8_faction_brawl", "icon": "🔥", "label": "CONFRONTO ENTRE FACÇÕES", "weight": 1.3, "fn": _event_c8_faction_brawl},
			{"id": "c_mid_medbay_quarantine", "icon": "☢", "label": "SURTO DE RADIAÇÃO NA ENFERMARIA", "weight": 2.1 if has_rad else 1.1, "fn": _event_mid_medbay_quarantine},
			{"id": "c_mid_black_market", "icon": "⚖", "label": "MERCADO NEGRO DE REMÉDIOS", "weight": 1.2, "fn": _event_mid_black_market}
		]
		return _pick_from_pool(mid_pool, cycle)

	# Faixa Final (Ciclos 9–10): pool dinâmico com 4 eventos de alta tensão!
	var late_pool: Array[Dictionary] = [
		{"id": "c9_filter_rupture", "icon": "☢", "label": "RUPTURA DOS FILTROS ATMOSFÉRICOS", "weight": 1.4, "fn": _event_c9_filter_rupture},
		{"id": "c10_surface_echoes", "icon": "📡", "label": "ECOS DA SUPERFÍCIE E SOMBRAS", "weight": 1.6, "fn": _event_c10_surface_echoes},
		{"id": "c_late_airlock_sabotage", "icon": "🔐", "label": "SABOTAGEM NA CÂMARA DE AR", "weight": 2.2 if has_spy else 1.1, "fn": _event_late_airlock_sabotage},
		{"id": "c_late_radiation_storm", "icon": "☣", "label": "TEMPESTADE DE POEIRA RADIOATIVA", "weight": 1.7 if has_rad else 1.1, "fn": _event_late_radiation_storm}
	]
	return _pick_from_pool(late_pool, cycle)


static func _event_c1_reactor_surge() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c1_reactor_surge"
	ev.title = "⚡ CICLO 1 — SOBRECARGA NO NÚCLEO"
	ev.room_id = "reactor"
	ev.is_emergency = true
	var eng := _who(["nuclear_scientist", "engineer"], "O operador de turno")
	var art := _who(["artist"], "Um civil assustado")
	ev.dialogue_lines = [
		_line(eng, "REATOR NUCLEAR", "#ffd166", "\"Os tremores da superfície deslocaram as barras de grafite! A caixa de fusíveis está fritando agora!\""),
		_line(art, "CONFINAMENTO", "#72efdd", "\"Acabamos de selar a escotilha! Se a luz cair no primeiro ano, ninguém sai vivo daqui!\""),
		_line(eng, "REATOR NUCLEAR", "#ffd166", "\"Alguém precisa abrir o painel e cortar o fio certo pelo manual técnico — ou cortar o aquecimento dos dormitórios!\"")
	]
	ev.description = "As barras de controle dispararam no primeiro abalo! Abra a caixa de junção e corte o fio certo antes da sobrecarga."
	ev.minigame_type = "wires"
	ev.minigame_specialist_tags = ["nuclear_scientist", "engineer"]
	ev.minigame_success = {
		"delta_power": 14, "delta_supplies": 0, "delta_morale": 8, "delta_politics": 6, "delta_contamination": 0,
		"outcome": "Reator estabilizado na mão! A equipe ganhou confiança no seu comando."
	}
	ev.minigame_fail = {
		"delta_power": -22, "delta_supplies": -6, "delta_morale": -18, "delta_politics": -10, "delta_contamination": 16,
		"kills_specialist_tags": ["engineer", "nuclear_scientist"],
		"outcome": "ARCO ELÉTRICO NO PAINEL! O especialista no reator foi vitimado — sem ele, os próximos reparos serão brutais!"
	}
	ev.options = [
		{
			"label": "Desligar aquecimento dos dormitórios sem abrir o painel (-14 Moral, -6 Polít.)",
			"required_professions": [],
			"delta_power": -4, "delta_supplies": -4, "delta_morale": -14, "delta_politics": -6, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 1,
			"outcome": "Você poupou o reator, mas o frio intenso deixou o abrigo amargurado logo no Ciclo 1."
		}
	]
	return ev


static func _event_c2_ration_war() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c2_ration_war"
	ev.title = "🍽 CICLO 2 — A GUERRA DAS RAÇÕES"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	var pol := _who(["politician"], "Um líder de facção")
	var bio := _who(["biologist", "medic"], "Um técnico exausto")
	ev.dialogue_lines = [
		_line(pol, "REFEITÓRIO", "#ffd166", "\"Olhe esse estoque, comandante. Não dura 12 ciclos com porções iguais. Quem sustenta o reator e o comando merece o dobro!\""),
		_line(bio, "ESTUFA / SAÚDE", "#7ae582", "\"Se criarmos castas de comida aqui dentro, vai ter sangue no corredor antes do Ciclo 5! Podemos racionar igualmente e esticar o cultivo.\""),
		_line(pol, "REFEITÓRIO", "#ffd166", "\"Igualdade bonita não impede desmaio na turbina. Escolha que tipo de sociedade você está comandando aqui embaixo!\"")
	]
	ev.description = "O estoque caiu mais rápido do que o previsto. Como você define a distribuição de alimentos na Arca #04?"
	ev.options = [
		{
			"label": "[Biólogo] Expandir cultivo hidropônico de emergência (+16 Suprim., -6 Energia)",
			"required_professions": ["biologist"],
			"delta_power": -6, "delta_supplies": 16, "delta_morale": 8, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": -1,
			"outcome": "A estufa dobrou a colheita de algas e raízes — esperança real sem privilégios!"
		},
		{
			"label": "Racionamento estritamente igualitário para todos (-6 Suprim., +10 Moral, +8 Polít.)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -6, "delta_morale": 10, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": -1,
			"outcome": "Todos apertaram o cinto juntos. A fome incomoda, mas o respeito mútuo cresceu."
		},
		{
			"label": "Criar casta técnica: ração dobrada para especialistas (+10 Energia, +8 Suprim., -16 Moral)",
			"required_professions": [],
			"delta_power": 10, "delta_supplies": 8, "delta_morale": -16, "delta_politics": -10, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 2,
			"outcome": "A eficiência subiu, mas metade do refeitório já olha para o comando com ódio contido."
		}
	]
	return ev


static func _event_c3_specialist_illness() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c3_specialist_illness"
	ev.title = "☣ CICLO 3 — FEBRE DOS DUTOS (RISCO DE PERDA!)"
	ev.room_id = "medbay"
	ev.is_emergency = true
	var target_spec := _who(["engineer", "nuclear_scientist", "biologist"], "Um dos técnicos")
	var med := _who(["medic"], "Os moradores na enfermaria")
	var rad_note: String = "A radiação interna acelerou a infecção!" if GameState.internal_contamination >= 15 else "Mofo tóxico e gás escaparam pela ventilação antiga!"
	ev.dialogue_lines = [
		_line(med, "ENFERMARIA", "#ff6b6b", "\"%s desmaiou tossindo sangue perto das turbinas! %s\"" % [target_spec, rad_note]),
		_line(target_spec, "PACIENTE CRÍTICO", "#ffd166", "\"*tosse forte* ...Se eu morrer aqui, quem vai operar o reator nos próximos anos? Estabiliza os filtros... agora!\""),
		_line(med, "ENFERMARIA", "#ff6b6b", "\"Se as válvulas de purificação falharem ou não gastarmos nossos antibióticos, vamos perder %s hoje!\"" % target_spec)
	]
	ev.description = "Doença grave atingiu %s! Use o Bio-Scanner de Descontaminação para purgar os focos — perdê-lo deixará os mini-games futuros no modo DIFÍCIL!" % target_spec
	ev.minigame_type = "decon_scan"
	ev.minigame_specialist_tags = ["medic", "biologist"]
	ev.minigame_success = {
		"delta_power": -4, "delta_supplies": -6, "delta_morale": 10, "delta_politics": 6, "delta_contamination": -14,
		"outcome": "Ar purificado a tempo! %s sobreviveu e voltou ao posto!" % target_spec
	}
	ev.minigame_fail = {
		"delta_power": -6, "delta_supplies": -8, "delta_morale": -20, "delta_politics": -10, "delta_contamination": 18,
		"kills_specialist_tags": ["engineer", "nuclear_scientist", "biologist"],
		"outcome": "TRAGÉDIA NA ENFERMARIA: os filtros falharam e %s morreu pela infecção! A Arca perdeu um especialista vital!" % target_spec
	}
	ev.options = [
		{
			"label": "[Médico] Queimar reserva pesada de antibióticos para salvá-lo sem risco (-18 Suprim.)",
			"required_professions": ["medic"],
			"delta_power": 0, "delta_supplies": -18, "delta_morale": 8, "delta_politics": 6, "delta_contamination": -8,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0,
			"outcome": "Os estoques médicos despencaram, mas o especialista foi salvo."
		},
		{
			"label": "Isolar o paciente em quarentena seca para poupar suprimentos (ÓBITO DO ESPECIALISTA!)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 4, "delta_morale": -22, "delta_politics": -12, "delta_contamination": -4,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1,
			"kills_specialist_tags": ["engineer", "nuclear_scientist", "biologist"],
			"outcome": "Decisão fria: você salvou os remédios, mas deixou %s morrer isolado atrás do vidro." % target_spec
		}
	]
	return ev


static func _event_c4_firewall_and_spy() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c4_firewall_spy"
	ev.title = "💻 CICLO 4 — CAÇA AO INFILTRADO NO FIREWALL"
	ev.room_id = "lab"
	ev.is_emergency = true
	var cs := _who(["computer_scientist"], "O terminal de auditoria")
	var spy := GameState.get_first_by_trait("spy")
	var suspect_txt: String = "Os logs apontam acesso não autorizado à meia-noite perto de %s!" % spy.display_name if spy != null else "Alguém tentou alterar as senhas do suporte de vida durante a madrugada!"
	ev.dialogue_lines = [
		_line(cs, "LABORATÓRIO", "#72efdd", "\"Comandante! O firewall central travou em alerta vermelho! %s\"" % suspect_txt),
		_line(_who(["politician", "citizen"], "Morador nervoso"), "CORREDOR", "#ff8a8a", "\"Tem traidor dentro da Arca! Tranca logo os suspeitos na câmara externa antes que matem todos nós!\""),
		_line(cs, "LABORATÓRIO", "#72efdd", "\"Se eu destravar o teclado 3×3 de auditoria, teremos prova real. Sem prova, você pode condenar um inocente!\"")
	]
	ev.description = "Audite o Firewall 3×3 para recuperar o sistema e desmascarar sabotadores — ou recorra a um expurgo às cegas."
	ev.minigame_type = "reactor_seq"
	ev.minigame_specialist_tags = ["computer_scientist"]
	ev.minigame_success = {
		"delta_power": 8, "delta_supplies": 6, "delta_morale": 10, "delta_politics": 14, "delta_contamination": 0,
		"exposes_spy": true,
		"outcome": "Logs auditados com precisão! Qualquer sabotador oculto foi desmascarado e contido sem sangue inocente."
	}
	ev.minigame_fail = {
		"delta_power": -18, "delta_supplies": -10, "delta_morale": -14, "delta_politics": -12, "delta_contamination": 0,
		"outcome": "Falha no código! O sistema reiniciou queimando circuitos e o sabotador apagou seus rastros."
	}
	ev.options = [
		{
			"label": "Fazer expurgo imediato e banir o principal suspeito para a câmara (-14 Moral, ÓBITO!)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 6, "delta_morale": -14, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 3, "demo_delta": 0, "despot_delta": 2, "exposes_spy": true,
			"kills_in_room": true,
			"outcome": "Você impôs o terror para calar a paranoia. Alguém foi sacrificado na escotilha externa."
		}
	]
	return ev


static func _event_c5_prophet_sermon() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c5_prophet_sermon"
	ev.title = "✦ CICLO 5 — O DISCURSO DO NOVO MUNDO"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	var leader := _who_trait("future_despot", _who(["politician", "nuclear_scientist"], "Um tecnocrata influente"))
	var artist := _who(["artist", "medic"], "Uma voz dissidente")
	ev.dialogue_lines = [
		_line(leader, "ASSEMBLEIA", "#ffb703", "\"Pensem bem por que estamos trancados debaixo da terra! Porque governos fracos, partidos e multidões brigaram até apertar os botões!\""),
		_line(artist, "ASSEMBLEIA", "#72efdd", "\"Cuidado com esse discurso, %s! Foi gente que se achava acima de todos que lançou aquelas ogivas não coordenadas!\"" % leader),
		_line(leader, "ASSEMBLEIA", "#ffb703", "\"Não falo de guerra — falo de PAZ ETERNA pela técnica e obediência. Um mundo sem guerras, sem caos... mesmo que custe a ilusão de liberdade.\""),
		_line(artist, "ASSEMBLEIA", "#72efdd", "\"Comandante, todos estão olhando para você. Vai apoiar essa cruzada ou defender um conselho livre?\"")
	]
	ev.description = "A visão de futuro divide a Arca em dois blocos irreconciliáveis. Seu posicionamento molda o destino político do Novo Mundo."
	ev.options = [
		{
			"label": "Apoiar a visão de ordem absoluta: \"Paz exige comando único e firme!\" (+14 Polít., +10 Moral, +3 Déspota)",
			"required_professions": [],
			"delta_power": 6, "delta_supplies": 6, "delta_morale": 10, "delta_politics": 14, "delta_contamination": 0,
			"auth_delta": 3, "demo_delta": 0, "despot_delta": 3,
			"outcome": "A multidão aplaudiu a promessa de segurança. O culto à ordem absoluta começou a tomar a Arca."
		},
		{
			"label": "[Artista / Cientista Comp.] Rebater em debate aberto e fundar o Conselho Livre (+12 Moral, +10 Polít.)",
			"required_professions": ["artist", "computer_scientist"],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": 12, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 3, "despot_delta": -2,
			"outcome": "O debate desmontou a retórica autoritária com argumentos e humanidade. A liberdade ganhou fôlego."
		},
		{
			"label": "Proibir discursos políticos e focar apenas na sobrevivência técnica (-6 Moral, +4 Energia)",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": 4, "delta_morale": -6, "delta_politics": -4, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 1, "despot_delta": 0,
			"outcome": "Você silenciou os dois lados, mas a tensão continuou fermentando nos corredores."
		}
	]
	return ev


static func _event_c6_child_fever() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c6_child_fever"
	ev.title = "♥ CICLO 6 — A FEBRE DA CRIANÇA"
	ev.room_id = "medbay"
	ev.is_emergency = false
	var fam := _who_trait("terminal_illness", "Marcos & Sofia")
	var med := _who(["medic"], "Os moradores na enfermaria")
	ev.dialogue_lines = [
		_line(fam, "ENFERMARIA", "#ffd6c2", "\"Comandante... a febre voltou mais alta. Ela me perguntou se o sol ainda existe lá em cima...\""),
		_line(med, "ENFERMARIA", "#7ae582", "\"Precisamos gastar nossas ampolas raras e energia do aquecedor para estabilizá-la. O conselho reclama que estamos desperdiçando recursos.\""),
		_line(fam, "ENFERMARIA", "#ffd6c2", "\"Eu dou minha ração da semana inteira! Só não deixe minha filha sofrer no escuro!\"")
	]
	ev.description = "A doença da criança entrou em fase crítica. Cuidar dela custa caro — mas pode abrir um milagre mais adiante."
	ev.options = [
		{
			"label": "[Médico] Investir tratamento paliativo intensivo (-14 Suprim., -6 Energia, +20 Moral)",
			"required_professions": ["medic"],
			"delta_power": -6, "delta_supplies": -14, "delta_morale": 20, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "comforts_daughter": true,
			"outcome": "A febre cedeu! E nos exames feitos durante o cuidado, a médica notou uma pista genética incomum..."
		},
		{
			"label": "[Artista] Organizar vigília musical e compartilhar cobertores (-6 Suprim., +16 Moral)",
			"required_professions": ["artist"],
			"delta_power": -2, "delta_supplies": -6, "delta_morale": 16, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0, "comforts_daughter": true,
			"outcome": "A melodia acalmou a criança e lembrou a todos por que ainda vale a pena sobreviver."
		},
		{
			"label": "Cortar gastos médicos: guardar estoques apenas para adultos produtivos (+8 Suprim., -22 Moral)",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": 8, "delta_morale": -22, "delta_politics": -10, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 2, "comforts_daughter": false,
			"outcome": "O pragmatismo frio poupou suprimentos, mas quebrou o coração da Arca inteira."
		}
	]
	return ev


static func _event_c6_hydroponics_collapse() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c6_hydro_collapse"
	ev.title = "☢ CICLO 6 — COLAPSO NA ESTUFA HIDROPÔNICA"
	ev.room_id = "hydroponics"
	ev.is_emergency = true
	var bio := _who(["biologist", "medic"], "O responsável pela estufa")
	ev.dialogue_lines = [
		_line(bio, "ESTUFA HIDROPÔNICA", "#7ae582", "\"As bombas de nutrientes travaram em alta pressão! Metade da nossa colheita do ano vai apodrecer em minutos!\""),
		_line(bio, "ESTUFA HIDROPÔNICA", "#7ae582", "\"Sem comida fresca para os próximos 6 ciclos, vamos morrer de inanição antes de a radiação baixar!\"")
	]
	ev.description = "Equilibre as 3 válvulas da estufa hidropônica antes que os tanques estourem!"
	ev.minigame_type = "valves"
	ev.minigame_specialist_tags = ["biologist", "engineer"]
	ev.minigame_success = {
		"delta_power": -4, "delta_supplies": 18, "delta_morale": 10, "delta_politics": 6, "delta_contamination": -6,
		"outcome": "Estufa salva! Colheita abundante garantiu alimento para a segunda metade do confinamento."
	}
	ev.minigame_fail = {
		"delta_power": -6, "delta_supplies": -20, "delta_morale": -16, "delta_politics": -8, "delta_contamination": 10,
		"outcome": "Os tanques romperam! Uma onda de fome imediata abalou a Arca."
	}
	ev.options = [
		{
			"label": "Cortar água da estufa e abrir latas de reserva (-10 Suprim., -12 Moral)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -10, "delta_morale": -12, "delta_politics": -6, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0,
			"outcome": "A estufa secou parcialmente e o racionamento apertou ainda mais."
		}
	]
	return ev


static func _event_c7_rotor_blackout() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c7_rotor_blackout"
	ev.title = "⚙ CICLO 7 — SABOTAGEM E APAGÃO NOS ROTORES"
	ev.room_id = "reactor"
	ev.is_emergency = true
	var spy := GameState.get_first_by_trait("spy")
	var eng := _who(["engineer", "nuclear_scientist"], "A sala de máquinas")
	var cause_line: String = "\"%s foi visto mexendo nos disjuntores antes das luzes apagarem!\"" % spy.display_name if (spy != null and not spy.exposed) else "\"As turbinas de seis anos entraram em dessincronia crítica — tudo vai apagar em segundos!\""
	ev.dialogue_lines = [
		_line(eng, "REATOR NUCLEAR", "#ff6b6b", cause_line),
		_line(_who(["artist", "citizen"], "Moradores no escuro"), "CORREDORES", "#ffd166", "\"O oxigênio parou de circular! Não consigo enxergar nada! Liga os geradores logo!\""),
		_line(eng, "REATOR NUCLEAR", "#ff6b6b", "\"Calibre os 3 osciloscópios agora — se errar, alguém não aguenta o colapso no escuro!\"")
	]
	ev.description = "Sincronize os 3 rotores no osciloscópio (velocidade elevada de Ciclo 7!) antes do apagão letal."
	ev.minigame_type = "distributor"
	ev.minigame_specialist_tags = ["engineer", "nuclear_scientist", "computer_scientist"]
	ev.minigame_success = {
		"delta_power": 18, "delta_supplies": 0, "delta_morale": 10, "delta_politics": 10, "delta_contamination": 0,
		"exposes_spy": true,
		"outcome": "Rotores travados em sincronia perfeita! A energia voltou rugindo por toda a Arca!"
	}
	ev.minigame_fail = {
		"delta_power": -26, "delta_supplies": -10, "delta_morale": -22, "delta_politics": -14, "delta_contamination": 0,
		"kills_in_room": true,
		"outcome": "APAGÃO VIOLENTO! No pânico da escuridão total, um morador foi morto no setor das máquinas!"
	}
	ev.options = [
		{
			"label": "Queimar gerador diesel reserva e decretar toque de recolher (-16 Suprim., -12 Moral)",
			"required_professions": [],
			"delta_power": 8, "delta_supplies": -16, "delta_morale": -12, "delta_politics": -4, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1,
			"outcome": "O diesel segurou o suporte de vida, mas a fumaça e o toque de recolher sufocaram a Arca."
		}
	]
	return ev


static func _event_c8_faction_brawl() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c8_faction_brawl"
	ev.title = "🔥 CICLO 8 — CONFRONTO SANGRENTO NO REFEITÓRIO"
	ev.room_id = "cafeteria"
	ev.is_emergency = true
	var pol := _who(["politician", "citizen"], "Líder da ala dura")
	var opp := _who(["artist", "biologist", "medic"], "Porta-voz dos trabalhadores")
	ev.dialogue_lines = [
		_line(opp, "REFEITÓRIO", "#ff6b6b", "\"Chega! Achamos caixas escondidas de remédio e comida trancadas pelo grupo de %s enquanto a gente passa fome!\"" % pol),
		_line(pol, "REFEITÓRIO", "#ffd166", "\"Eram reservas estratégicas! Essa ralé vai quebrar a Arca inteira! Comandante, dê ordem de força agora!\""),
		_line(opp, "REFEITÓRIO", "#ff6b6b", "\"Eles pegaram barras de ferro! Se você não intervier agora, vai morrer gente neste refeitório!\"")
	]
	ev.description = "O confinamento prolongado explodiu em luta física entre facções! Sua decisão tem consequências permanentes."
	ev.options = [
		{
			"label": "[Artista / Médico] Intervir no meio da multidão e redistribuir tudo em assembleia (+14 Suprim., +12 Moral, +10 Polít.)",
			"required_professions": ["artist", "medic"],
			"delta_power": 0, "delta_supplies": 14, "delta_morale": 12, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 3, "despot_delta": -2,
			"outcome": "A mediação evitou o massacre e devolveu os estoques escondidos ao bem comum."
		},
		{
			"label": "Reprimir o motim à força e punir os líderes (ÓBITO NO CONFRONTO, +14 Polít., -18 Moral)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 8, "delta_morale": -18, "delta_politics": 14, "delta_contamination": 0,
			"auth_delta": 3, "demo_delta": 0, "despot_delta": 2,
			"kills_in_room": true,
			"outcome": "O motim foi esmagado a ferro e fogo. Um morador tombou no refeitório — ninguém mais ousa levantar a voz."
		},
		{
			"label": "Cedê-los acesso livre aos depósitos para evitar sangue (-18 Suprim., -12 Polít., +6 Moral)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -18, "delta_morale": 6, "delta_politics": -12, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 1,
			"outcome": "Ninguém morreu hoje, mas o saque deixou os depósitos perigosamente baixos."
		}
	]
	return ev


static func _event_c9_secret_marrow_cure() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "secret_marrow_cure"
	ev.title = "★ CICLO 9 — MILAGRE GENÉTICO: MEDULA COMPATÍVEL!"
	ev.room_id = "medbay"
	ev.is_emergency = false
	var medic := GameState.get_first_by_profession("medic")
	var donor := GameState.get_first_by_trait("bone_marrow_match")
	var fam := GameState.get_first_by_trait("terminal_illness")
	var med_name: String = medic.display_name if medic != null else "A médica"
	var donor_name: String = donor.display_name if donor != null else "um morador"
	var child_name: String = fam.display_name if fam != null else "a criança"
	ev.dialogue_lines = [
		_line(med_name, "ENFERMARIA", "#55ff99", "\"Comandante, pare tudo! Eu cruzei o sangue de todos na Arca... e encontrei uma compatibilidade de 1 em 100.000!\""),
		_line(donor_name, "DOADOR COMPATÍVEL", "#72efdd", "\"Minha medula é 100%% compatível com a pequena de %s! Eu topo fazer a doação agora mesmo — sem pensar duas vezes!\"" % child_name),
		_line(child_name, "ENFERMARIA", "#ffd6c2", "\"*lágrimas* ...Você salvou a gente nos trilhos, trouxe a médica certa e a pessoa certa no mesmo vagão... por favor, tente!\"")
	]
	ev.description = "Transplante de medula de emergência! Estabilize as válvulas cirúrgicas para curar a criança definitivamente e desbloquear o FINAL SECRETO!"
	ev.minigame_type = "valves"
	ev.minigame_specialist_tags = ["medic"]
	ev.minigame_success = {
		"delta_power": -6, "delta_supplies": -8, "delta_morale": 30, "delta_politics": 18, "delta_contamination": 0,
		"cures_child": true,
		"donor_name": donor_name,
		"outcome": "MILAGRE NA ENFERMARIA! O transplante foi um sucesso absoluto — a criança está CURADA!"
	}
	ev.minigame_fail = {
		"delta_power": -8, "delta_supplies": -10, "delta_morale": -14, "delta_politics": -6, "delta_contamination": 0,
		"outcome": "A pressão cirúrgica oscilou e o transplante precisou ser abortado a tempo de salvar o doador."
	}
	ev.options = [
		{
			"label": "Recusar a cirurgia para não arriscar energia e estoques (-16 Moral)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 0, "delta_morale": -16, "delta_politics": -8, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1,
			"outcome": "A chance única passou. A enfermaria mergulhou em silêncio."
		}
	]
	return ev


static func _event_c9_filter_rupture() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c9_filter_rupture"
	ev.title = "☢ CICLO 9 — RUPTURA DOS FILTROS ATMOSFÉRICOS"
	ev.room_id = "medbay"
	ev.is_emergency = true
	var tech := _who(["biologist", "medic", "engineer"], "A central de ar")
	ev.dialogue_lines = [
		_line(tech, "SISTEMA DE AR", "#a7f432", "\"Nove ciclos filtrando cinza radioativa saturaram as membranas! Poeira externa está entrando pelos dutos!\""),
		_line(tech, "SISTEMA DE AR", "#ff6b6b", "\"Se não estabilizarmos as válvulas de pressão agora, a radiação interna vai disparar — e alguém aqui não resiste!\"")
	]
	ev.description = "Poeira radioativa invadindo a Arca no Ciclo 9! Estabilize as válvulas no Nível III antes da contaminação massiva."
	ev.minigame_type = "valves"
	ev.minigame_specialist_tags = ["medic", "biologist", "engineer"]
	ev.minigame_success = {
		"delta_power": -4, "delta_supplies": -4, "delta_morale": 10, "delta_politics": 6, "delta_contamination": -18,
		"outcome": "Filtros purgados! O ar limpo voltou a circular pelos três andares."
	}
	ev.minigame_fail = {
		"delta_power": -10, "delta_supplies": -10, "delta_morale": -18, "delta_politics": -10, "delta_contamination": 30,
		"kills_specialist_tags": ["medic", "biologist"],
		"outcome": "RUPTURA TOTAL! A nuvem tóxica vitimou um especialista e contaminou os dutos da Arca!"
	}
	ev.options = [
		{
			"label": "Fechar dutos de emergência e sacrificar reservas de oxigênio (-14 Energia, -10 Suprim., +8% Rad)",
			"required_professions": [],
			"delta_power": -14, "delta_supplies": -10, "delta_morale": -10, "delta_politics": -6, "delta_contamination": 8,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0,
			"outcome": "A vedação improvisada evitou mortes, mas drenou recursos críticos."
		}
	]
	return ev


static func _event_c10_surface_echoes() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c10_surface_echoes"
	ev.title = "📡 CICLO 10 — ECOS DA SUPERFÍCIE E SOMBRAS"
	ev.room_id = "command"
	ev.is_emergency = false
	var cs := _who(["computer_scientist", "nuclear_scientist"], "A sala de rádio")
	var art := _who(["artist", "citizen"], "Um sobrevivente abatido")
	ev.dialogue_lines = [
		_line(cs, "SALA DE COMANDO", "#72efdd", "\"Décimo ciclo... finalmente a antena externa captou sinais reais lá fora! Outra Arca sobreviveu a 40 km — mas o sinal vem cortado por ruídos estranhos.\""),
		_line(art, "SALA DE COMANDO", "#d8b4fe", "\"Não é só o rádio... você também ouviu passos no corredor vazio ontem à noite? As câmeras piscaram e juram que tem alguém a mais aqui dentro.\""),
		_line(cs, "SALA DE COMANDO", "#72efdd", "\"Faltam apenas 2 ciclos para a escotilha destravar. Como respondemos à outra Arca lá fora?\"")
	]
	ev.description = "Restam apenas 2 ciclos antes da abertura. Decifre a frequência da outra Arca no Sintonizador ou decida como responder ao rádio."
	ev.minigame_type = "signal_tune"
	ev.minigame_specialist_tags = ["computer_scientist", "nuclear_scientist"]
	ev.minigame_success = {
		"delta_power": -4, "delta_supplies": 10, "delta_morale": 16, "delta_politics": 12, "delta_contamination": 0,
		"demo_delta": 2, "despot_delta": -1,
		"outcome": "Transmissão decifrada com clareza! A outra Arca confirmou rota segura e pacto de ajuda mútua!"
	}
	ev.minigame_fail = {
		"delta_power": -10, "delta_supplies": 0, "delta_morale": -10, "delta_politics": -6, "delta_contamination": 0,
		"outcome": "O sinal se perdeu em estática perturbadora — a paranoia nos corredores só aumentou."
	}
	ev.options = [
		{
			"label": "[Cientista Comp.] Abrir canal criptografado e propor pacto de cooperação (+10 Suprim., +14 Moral, +10 Polít.)",
			"required_professions": ["computer_scientist"],
			"delta_power": -4, "delta_supplies": 10, "delta_morale": 14, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": -1,
			"outcome": "Aliança segura confirmada! Saber que há outros sobreviventes acendeu a esperança."
		},
		{
			"label": "Responder em canal aberto anunciando nossa posição (+10 Moral, +4 Polít., -6 Energia)",
			"required_professions": [],
			"delta_power": -6, "delta_supplies": 0, "delta_morale": 10, "delta_politics": 4, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 2, "despot_delta": 0,
			"outcome": "Uma voz humana respondeu do outro lado da estática — vocês não estão sozinhos."
		},
		{
			"label": "Manter silêncio total de rádio e preparar defesa armada (+8 Energia, +6 Polít., -10 Moral)",
			"required_professions": [],
			"delta_power": 8, "delta_supplies": 4, "delta_morale": -10, "delta_politics": 6, "delta_contamination": 0,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 2,
			"outcome": "Silêncio absoluto. Segurança fria — mas a paranoia nos corredores ficou cortante."
		}
	]
	return ev


static func _event_c11_new_world_assembly() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c11_new_world_assembly"
	ev.title = "⚖ CICLO 11 — O JULGAMENTO DO NOVO MUNDO"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	var despot := _who_trait("future_despot", _who(["politician", "nuclear_scientist"], "O líder tecnocrata"))
	var voice_free := _who(["artist", "medic", "biologist"], "Um sobrevivente exausto")
	var sci := _who(["nuclear_scientist", "computer_scientist", "engineer"], "A bancada técnica")
	ev.dialogue_lines = [
		_line(despot, "ASSEMBLEIA FINAL", "#ffb703", "\"Amanhã a rampa desce. Olhem o que nos destruiu lá fora: egoísmo, guerra e liberdade sem freio. Eu proponho a PAZ TECNOCRÁTICA: um único comando, zero guerras, ordem total!\""),
		_line(voice_free, "ASSEMBLEIA FINAL", "#72efdd", "\"Um mundo sem guerras mas sem liberdade é só uma Arca maior feita de grades! Se perdermos o direito de escolher, os mísseis venceram!\""),
		_line(sci, "ASSEMBLEIA FINAL", "#a8e6cf", "\"Mas a paz livre também é frágil... daqui a vinte anos, nossos filhos não vão esquecer o horror e brigar de novo?\""),
		_line(despot, "ASSEMBLEIA FINAL", "#ffb703", "\"A decisão final é sua, comandante. Você nos tirou dos trilhos — agora assine o destino da humanidade!\"")
	]
	ev.description = "O clímax moral da Arca #04. A carta que você assinar hoje define o destino político do Novo Mundo!"
	ev.options = [
		{
			"label": "ASSINAR A CARTA DA PAZ LIVRE — Democracia, reconstrução e liberdade (mesmo frágil!)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -4, "delta_morale": 16, "delta_politics": 12, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 4, "despot_delta": -4, "sets_peace_charter": true,
			"outcome": "A Carta da Paz Livre foi assinada! Uma aposta corajosa na esperança — mas até quando ela resistirá?"
		},
		{
			"label": "PROCLAMAR A PAZ TECNOCRÁTICA — Comando de ferro: um mundo sem guerras, mas sem liberdade!",
			"required_professions": [],
			"delta_power": 10, "delta_supplies": 10, "delta_morale": -8, "delta_politics": 16, "delta_contamination": 0,
			"auth_delta": 4, "demo_delta": 0, "despot_delta": 5, "sets_technocrat_pact": true,
			"outcome": "A Paz Tecnocrática foi selada. O líder assumiu o comando absoluto sob silêncio disciplinado."
		},
		{
			"label": "RECUSAR AMBOS — Cada um responde por si quando a comporta abrir (-10 Polít., -8 Moral)",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": 4, "delta_morale": -8, "delta_politics": -10, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 1, "despot_delta": 0,
			"outcome": "Nenhum pacto foi assinado. A Arca abrirá sem promessas — apenas sobreviventes diante das cinzas."
		}
	]
	return ev


static func _event_c12_final_breach_check() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c12_final_countdown"
	ev.title = "🚀 CICLO 12 — DESPRESSURIZAÇÃO DA COMPORTA FINAL"
	ev.room_id = "command"
	ev.is_emergency = true
	var tech := _who(["nuclear_scientist", "engineer", "computer_scientist"], "O painel da comporta")
	ev.dialogue_lines = [
		_line(tech, "SALA DE COMANDO", "#55ff99", "\"Sensores externos confirmam o fim do inverno pesado! Mas as travas hidráulicas de 12 ciclos congelaram sob sobrecarga!\""),
		_line(tech, "SALA DE COMANDO", "#ffd166", "\"Último teste no painel manual — destrave os circuitos agora para baixar a rampa da Arca #04 com segurança!\"")
	]
	ev.description = "Último desafio antes da Abertura da Arca! Destrave a caixa de circuitos da comporta no Nível III!"
	ev.minigame_type = "wires"
	ev.minigame_specialist_tags = ["nuclear_scientist", "engineer", "computer_scientist"]
	ev.minigame_success = {
		"delta_power": 10, "delta_supplies": 6, "delta_morale": 16, "delta_politics": 10, "delta_contamination": -6,
		"outcome": "TRAVAS HIDRÁULICAS LIBERADAS! A Arca Reserva #04 está pronta para abrir ao Novo Mundo!"
	}
	ev.minigame_fail = {
		"delta_power": -18, "delta_supplies": -8, "delta_morale": -18, "delta_politics": -8, "delta_contamination": 14,
		"kills_in_room": true,
		"outcome": "EXPLOSÃO NA TRAVA HIDRÁULICA! A comporta cedeu, mas custou uma última vida no limiar da saída!"
	}
	ev.options = [
		{
			"label": "Detonar os pinos de emergência da comporta (-14 Energia, -10 Moral, +8% Rad)",
			"required_professions": [],
			"delta_power": -14, "delta_supplies": -6, "delta_morale": -10, "delta_politics": -4, "delta_contamination": 8,
			"auth_delta": 0, "demo_delta": 0, "despot_delta": 0,
			"outcome": "Os pinos explodiram liberando a rampa principal entre faíscas e poeira!"
		}
	]
	return ev


# ==============================================================================
# NOVOS EVENTOS DINÂMICOS PARA REJOGABILIDADE (5 NOVAS HISTÓRIAS + 2 NOVOS MINIGAMES)
# ==============================================================================
static func _event_early_water_reclaimer() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c_early_water_reclaimer"
	ev.title = "💧 COLAPSO DO PURIFICADOR DE ÁGUA"
	ev.room_id = "hydroponics"
	ev.is_emergency = true
	var bio := _who(["biologist", "engineer"], "O técnico das bombas")
	var civ := _who(["artist", "citizen"], "Um morador preocupado")
	ev.dialogue_lines = [
		_line(bio, "ESTUFA / ÁGUA", "#72efdd", "\"As bombas de reciclagem entupiram com lodo ferroso! A água potável está ficando turva em todos os bebedouros!\""),
		_line(civ, "CORREDOR", "#ffd166", "\"Sem água limpa a gente não dura duas semanas! Alguém precisa equilibrar as válvulas de retorno agora!\"")
	]
	ev.description = "Purificador de água entupido! Regule as válvulas de pressão ou queime energia nos destiladores elétricos."
	ev.minigame_type = "valves"
	ev.minigame_specialist_tags = ["biologist", "engineer"]
	ev.minigame_success = {
		"delta_power": -2, "delta_supplies": 14, "delta_morale": 8, "delta_politics": 6, "delta_contamination": -6,
		"outcome": "Purificador desobstruído! Os reservatórios voltaram a encher com água cristalina."
	}
	ev.minigame_fail = {
		"delta_power": -8, "delta_supplies": -16, "delta_morale": -12, "delta_politics": -8, "delta_contamination": 10,
		"outcome": "A bomba cedeu e parte do reservatório foi contaminada por resíduos químicos!"
	}
	ev.options = [
		{
			"label": "Desviar energia pesada para destiladores elétricos (-16 Energia, +6 Suprim.)",
			"required_professions": [],
			"delta_power": -16, "delta_supplies": 6, "delta_morale": 2, "delta_politics": 2, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0,
			"outcome": "Os destiladores seguraram o abastecimento, mas o consumo elétrico disparou."
		},
		{
			"label": "Racionar água pela metade até o conserto natural (+4 Energia, -12 Moral, -6 Polít.)",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": -4, "delta_morale": -12, "delta_politics": -6, "delta_contamination": 4,
			"auth_delta": 2, "demo_delta": 0, "despot_delta": 1,
			"outcome": "Sede e irritação tomaram conta dos dormitórios."
		}
	]
	return ev


static func _event_early_radio_distress() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c_early_radio_distress"
	ev.title = "📡 SINAL DE SOCORRO DA ESTAÇÃO 14"
	ev.room_id = "command"
	ev.is_emergency = false
	var cs := _who(["computer_scientist", "nuclear_scientist"], "O operador de rádio")
	var pol := _who(["politician", "citizen"], "Um morador desconfiado")
	ev.dialogue_lines = [
		_line(cs, "SALA DE COMANDO", "#72efdd", "\"Comandante! Um código de emergência está piscando na linha ferroviária da Estação 14 — parece um cofre de suprimentos lacrado com senha!\""),
		_line(pol, "SALA DE COMANDO", "#ffb703", "\"Ou pode ser uma armadilha de sabotagem drenando nossa antena! Se tentar sintonizar, faça direito!\"")
	]
	ev.description = "Sintonize a portadora no Osciloscópio para recuperar códigos de reserva logística — ou silencie a antena."
	ev.minigame_type = "signal_tune"
	ev.minigame_specialist_tags = ["computer_scientist", "engineer"]
	ev.minigame_success = {
		"delta_power": 6, "delta_supplies": 14, "delta_morale": 10, "delta_politics": 6, "delta_contamination": 0,
		"outcome": "Frequência decifrada! O código liberou reservas seladas nos vagões de serviço da Arca!"
	}
	ev.minigame_fail = {
		"delta_power": -12, "delta_supplies": -4, "delta_morale": -8, "delta_politics": -6, "delta_contamination": 0,
		"outcome": "Interferência severa queimou fusíveis da antena antes da decodificação."
	}
	ev.options = [
		{
			"label": "Cortar a antena externa para proteger a energia do bunker (+8 Energia, -6 Moral)",
			"required_professions": [],
			"delta_power": 8, "delta_supplies": 0, "delta_morale": -6, "delta_politics": 2, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0,
			"outcome": "Você silenciou a linha externa. Mais energia, mas ninguém mais soube quem pedia socorro."
		}
	]
	return ev


static func _event_mid_medbay_quarantine() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c_mid_medbay_quarantine"
	ev.title = "☢ SURTO DE RADIAÇÃO NA ENFERMARIA"
	ev.room_id = "medbay"
	ev.is_emergency = true
	var med := _who(["medic"], "O plantão médico")
	var victim_name := _who(["artist", "biologist", "engineer"], "Um morador febril")
	ev.dialogue_lines = [
		_line(med, "ENFERMARIA", "#a7f432", "\"Os dosímetros dos corredores dispararam! Alguém trouxe partículas quentes nas roupas e %s está apresentando queimaduras!\"" % victim_name),
		_line(med, "ENFERMARIA", "#ff6b6b", "\"Precisamos passar o Bio-Scanner setor por setor agora mesmo antes que a contaminação se espalhe pela Arca inteira!\"")
	]
	ev.description = "Varra os 12 setores do Bio-Scanner e neutralize os focos radioativos antes que o surto mate um morador!"
	ev.minigame_type = "decon_scan"
	ev.minigame_specialist_tags = ["medic"]
	ev.minigame_success = {
		"delta_power": -4, "delta_supplies": -4, "delta_morale": 12, "delta_politics": 8, "delta_contamination": -18,
		"outcome": "Focos neutralizados com perfeição! A radiação interna despencou e ninguém se feriu."
	}
	ev.minigame_fail = {
		"delta_power": -6, "delta_supplies": -10, "delta_morale": -18, "delta_politics": -10, "delta_contamination": 22,
		"kills_in_room": true,
		"outcome": "DESCONTAMINAÇÃO FALHOU! A exposição aguda cobrou uma vida na enfermaria!"
	}
	ev.options = [
		{
			"label": "Aplicar protocolo de iodo em massa (-14 Suprim., -10% Rad, +4 Moral)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": -14, "delta_morale": 4, "delta_politics": 4, "delta_contamination": -10,
			"auth_delta": 0, "demo_delta": 1, "despot_delta": 0,
			"outcome": "O estoque de iodo caiu bastante, mas o surto foi contido sem mortes."
		}
	]
	return ev


static func _event_mid_black_market() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c_mid_black_market"
	ev.title = "⚖ MERCADO NEGRO DE REMÉDIOS"
	ev.room_id = "cafeteria"
	ev.is_emergency = false
	var suspect := _who(["politician", "citizen"], "Um morador influente")
	var moral_voice := _who(["religious", "medic", "artist"], "Um sobrevivente indignado")
	ev.dialogue_lines = [
		_line(moral_voice, "REFEITÓRIO", "#ff8a8a", "\"Comandante! Descobrimos caixas de analgésicos e baterias escondidas debaixo da cama de %s — estavam trocando por favores!\"" % suspect),
		_line(suspect, "REFEITÓRIO", "#ffd166", "\"Eu só guardei reservas para quem realmente mantém este lugar funcionando! Me puna e metade das alianças aqui dentro quebra!\""),
		_line(moral_voice, "REFEITÓRIO", "#72efdd", "\"Se você passar pano pra privilégio dentro de um bunker, a lei aqui morre hoje!\"")
	]
	ev.description = "Um esquema de desvio de remédios veio à tona. Sua sentença molda o caráter moral e político da Arca."
	ev.options = [
		{
			"label": "Confiscar tudo em tribunal aberto e devolver à enfermaria (+12 Suprim., +12 Moral, +8 Polít.)",
			"required_professions": [],
			"delta_power": 0, "delta_supplies": 12, "delta_morale": 12, "delta_politics": 8, "delta_contamination": 0,
			"auth_delta": 0, "demo_delta": 3, "despot_delta": -2,
			"outcome": "A transparência venceu! Os estoques voltaram ao coletivo e a confiança disparou."
		},
		{
			"label": "Impor punição exemplar na solitária e toque de recolher (+10 Suprim., +10 Polít., -10 Moral)",
			"required_professions": [],
			"delta_power": 4, "delta_supplies": 10, "delta_morale": -10, "delta_politics": 10, "delta_contamination": 0,
			"auth_delta": 3, "demo_delta": 0, "despot_delta": 2,
			"outcome": "O medo acabou com o mercado negro na hora — mas o clima nos corredores congelou."
		},
		{
			"label": "Fazer vista grossa em troca de parte do estoque (+8 Energia, +8 Suprim., -14 Moral, -8 Polít.)",
			"required_professions": [],
			"delta_power": 8, "delta_supplies": 8, "delta_morale": -14, "delta_politics": -8, "delta_contamination": 0,
			"auth_delta": 1, "demo_delta": -2, "despot_delta": 2,
			"outcome": "Os estoques encheram em silêncio, mas a podridão política já se espalhou pelo abrigo."
		}
	]
	return ev


static func _event_late_airlock_sabotage() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c_late_airlock_sabotage"
	ev.title = "🔐 SABOTAGEM NA CÂMARA DE AR"
	ev.room_id = "command"
	ev.is_emergency = true
	var cs := _who(["computer_scientist", "engineer"], "O sistema de segurança")
	ev.dialogue_lines = [
		_line(cs, "SALA DE COMANDO", "#ff595e", "\"ALERTA VERMELHO! Alguém inseriu um comando remoto para abrir a câmara de ar externa antes do fim do inverno!\""),
		_line(cs, "SALA DE COMANDO", "#ffd166", "\"Temos segundos para digitar a sequência de contrassenha no Teclado 3×3 e abortar a abertura fatal!\"")
	]
	ev.description = "Abertura prematura acionada! Repita a contrassenha no Teclado 3×3 para travar a escotilha e expor o sabotador!"
	ev.minigame_type = "reactor_seq"
	ev.minigame_specialist_tags = ["computer_scientist", "engineer"]
	ev.minigame_success = {
		"delta_power": 8, "delta_supplies": 0, "delta_morale": 12, "delta_politics": 14, "delta_contamination": -4,
		"exposes_spy": true,
		"outcome": "Abertura abortada a segundos do colapso! O rastro digital entregou o sabotador!"
	}
	ev.minigame_fail = {
		"delta_power": -18, "delta_supplies": -10, "delta_morale": -18, "delta_politics": -12, "delta_contamination": 24,
		"kills_in_room": true,
		"outcome": "DESPRESSURIZAÇÃO PARCIAL! A escotilha abriu por três segundos fatais — radiação invadiu o corredor!"
	}
	ev.options = [
		{
			"label": "Cortar toda a energia do andar superior para travar a porta (-20 Energia, -8 Moral)",
			"required_professions": [],
			"delta_power": -20, "delta_supplies": 0, "delta_morale": -8, "delta_politics": -4, "delta_contamination": 4,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0,
			"outcome": "O apagão manual travou a comporta a tempo, ao custo de pesada perda elétrica."
		}
	]
	return ev


static func _event_late_radiation_storm() -> ArkEvent:
	var ev := ArkEvent.new()
	ev.id = "c_late_radiation_storm"
	ev.title = "☣ TEMPESTADE DE POEIRA RADIOATIVA"
	ev.room_id = "medbay"
	ev.is_emergency = true
	var sci := _who(["nuclear_scientist", "medic", "biologist"], "Os sensores externos")
	ev.dialogue_lines = [
		_line(sci, "ENFERMARIA", "#a7f432", "\"Uma frente de vento trouxe nuvens de cinza radioativa das capitais destruídas! O selo da ventilação vazou!\""),
		_line(sci, "ENFERMARIA", "#ffd166", "\"Varra imediatamente os focos no Bio-Scanner para salvar os moradores expostos antes da abertura!\"")
	]
	ev.description = "Tempestade radioativa tardia! Purgue os focos no Bio-Scanner Nível III para evitar contaminação irreversível."
	ev.minigame_type = "decon_scan"
	ev.minigame_specialist_tags = ["medic", "nuclear_scientist"]
	ev.minigame_success = {
		"delta_power": -4, "delta_supplies": -4, "delta_morale": 10, "delta_politics": 8, "delta_contamination": -20,
		"outcome": "Descontaminação impecável! A Arca atravessou a tempestade ilesa."
	}
	ev.minigame_fail = {
		"delta_power": -8, "delta_supplies": -8, "delta_morale": -16, "delta_politics": -8, "delta_contamination": 28,
		"kills_specialist_tags": ["medic", "nuclear_scientist"],
		"outcome": "A poeira tóxica saturou a ala médica — um especialista não resistiu à exposição!"
	}
	ev.options = [
		{
			"label": "Selar a ala médica e consumir filtros reservas (-12 Energia, -12 Suprim., +6% Rad)",
			"required_professions": [],
			"delta_power": -12, "delta_supplies": -12, "delta_morale": -8, "delta_politics": -4, "delta_contamination": 6,
			"auth_delta": 1, "demo_delta": 0, "despot_delta": 0,
			"outcome": "Filtros extras seguraram o pior, mas o estoque despencou às vésperas da abertura."
		}
	]
	return ev
