class_name CandidatesFactory
extends RefCounted

## Gerador híbrido e reproduzível por seed para as estações da linha ferroviária (GameState.TOTAL_STATIONS / MAX_ARK_SLOTS).
## Combina arquétipos escritos à mão + civis procedurais com ameaças ocultas (espiões, contaminados,
## doadores compatíveis e falsos positivos) sorteadas a cada partida!

static func create_station_stops(seed_val: int = 0) -> Array[Dictionary]:
	## Gera todas as estações (GameState.TOTAL_STATIONS = 36), estritamente 1 passageiro por estação,
	## garantindo 1 aparição única do Pai & Criança e pelo menos 1 Maníaco, 1 Cachorro e 1 Rato nas 12 primeiras.
	var rng := RandomNumberGenerator.new()
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var total_stations: int = GameState.TOTAL_STATIONS
	var all_people: Array[ResidentData] = create_mvp_candidates(rng.randi())
	var stops: Array[Dictionary] = []
	var p_idx: int = 0

	# Garante pelo menos 1 Maníaco, 1 Cachorro Radioativo e 1 Rato Radioativo entre as estações 3 e 12 (nunca na Estação 1!)
	var early_slots: Array[int] = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
	for si in range(early_slots.size() - 1, 0, -1):
		var sj: int = rng.randi_range(0, si)
		var stmp: int = early_slots[si]
		early_slots[si] = early_slots[sj]
		early_slots[sj] = stmp
	var forced_maniac_st: int = early_slots[0]
	var forced_dog_st: int = early_slots[1]
	var forced_rat_st: int = early_slots[2]

	for st in range(total_stations):
		var stop: Dictionary = {
			"station_num": st + 1,
			"people": [],
			"rush_threat": "" # "", "maniac", "rad_dog", "rad_rat"
		}

		if st == forced_maniac_st:
			stop["rush_threat"] = "maniac"
		elif st == forced_dog_st:
			stop["rush_threat"] = "rad_dog"
		elif st == forced_rat_st:
			stop["rush_threat"] = "rad_rat"
		elif st >= 2 and rng.randf() < 0.28:
			var roll: float = rng.randf()
			if roll < 0.35:
				stop["rush_threat"] = "maniac"
			elif roll < 0.70:
				stop["rush_threat"] = "rad_dog"
			else:
				stop["rush_threat"] = "rad_rat"

		# Estritamente 1 passageiro por estação (sem fila dupla confusa — foco total na leitura e ritmo!)
		if p_idx < all_people.size():
			(stop["people"] as Array).append(all_people[p_idx])
			p_idx += 1
		if (stop["people"] as Array).is_empty() and not all_people.is_empty():
			# Nunca repete a família única (Pai & Criança) em fallback!
			var fb_idx: int = st % all_people.size()
			var fb_res: ResidentData = all_people[fb_idx]
			if fb_res.is_pair or fb_res.id == "marcos_sofia":
				fb_res = all_people[(fb_idx + 1) % all_people.size()]
			(stop["people"] as Array).append(fb_res)

		stops.append(stop)
	return stops


static func create_mvp_candidates(seed_val: int = 0) -> Array[ResidentData]:
	var rng := RandomNumberGenerator.new()
	if seed_val != 0:
		rng.seed = seed_val
	else:
		rng.randomize()

	var pool: Array[ResidentData] = _build_core_pool(rng)
	var extras: Array[ResidentData] = _build_extra_station_survivors(rng)
	for e: ResidentData in extras:
		pool.append(e)
	var procedural: Array[ResidentData] = _build_procedural_civilians(rng, 28)
	for pr: ResidentData in procedural:
		pool.append(pr)

	# Separa o Pai & Criança doente (marcos_sofia) e personagens icônicos para GARANTIR
	# que apareçam logo nas primeiras estações antes das 8 vagas lotarem!
	var family_res: ResidentData = null
	var priority_ids: Array[String] = ["helena", "clara", "thiago", "daniel", "artur", "jonas", "klara", "beatriz", "irma_ester", "prof_antonio", "seu_osorio"]
	var priority_pool: Array[ResidentData] = []
	var rest_pool: Array[ResidentData] = []
	for r: ResidentData in pool:
		if r.id == "marcos_sofia":
			family_res = r
		elif priority_ids.has(r.id):
			priority_pool.append(r)
		else:
			rest_pool.append(r)

	_shuffle_array(priority_pool, rng)
	_shuffle_array(rest_pool, rng)

	# Monta fila balanceada: mistura icônicos + civis variados nos primeiros 16 slots,
	# e insere Pai & Criança doente garantido entre as posições 2 e 6!
	var early_slice: Array[ResidentData] = []
	for i in range(mini(7, priority_pool.size())):
		early_slice.append(priority_pool[i])
	for i in range(mini(8, rest_pool.size())):
		early_slice.append(rest_pool[i])
	_shuffle_array(early_slice, rng)

	if family_res != null:
		var fam_pos: int = rng.randi_range(2, mini(5, early_slice.size()))
		early_slice.insert(fam_pos, family_res)

	var tail_slice: Array[ResidentData] = []
	for i in range(7, priority_pool.size()):
		tail_slice.append(priority_pool[i])
	for i in range(8, rest_pool.size()):
		tail_slice.append(rest_pool[i])
	_shuffle_array(tail_slice, rng)

	var queue: Array[ResidentData] = []
	for r: ResidentData in early_slice:
		queue.append(r)
	for r: ResidentData in tail_slice:
		if queue.size() < 64:
			queue.append(r)

	_inject_random_threats(queue, rng)
	_assign_visual_signs(queue, rng)
	_assign_bone_marrow_donors(queue, rng)
	return queue


static func _assign_bone_marrow_donors(queue: Array[ResidentData], rng: RandomNumberGenerator) -> void:
	## Escolhe 3–4 pessoas aleatórias (não contaminadas e não a criança) com medula óssea compatível
	## para possibilitar o FINAL SECRETO da cura da criança se houver Médica na Fase 2!
	var eligible: Array[ResidentData] = []
	for r: ResidentData in queue:
		if not r.has_trait("terminal_illness") and not r.has_trait("contaminated") and r.profession_tag != "medic":
			eligible.append(r)
	_shuffle_array(eligible, rng)
	for i in range(mini(4, eligible.size())):
		eligible[i].hidden_traits.append("bone_marrow_match")


static func _inject_random_threats(queue: Array[ResidentData], rng: RandomNumberGenerator) -> void:
	var eligible: Array[ResidentData] = []
	var spy_count: int = 0
	var rad_count: int = 0

	for r: ResidentData in queue:
		if r.has_trait("spy"):
			spy_count += 1
		if r.has_trait("contaminated"):
			rad_count += 1
		if not r.has_trait("terminal_illness") and not r.has_trait("future_despot") and not r.has_trait("spy") and not r.has_trait("contaminated"):
			eligible.append(r)

	_shuffle_array(eligible, rng)

	# Para as 36 estações, garante 3–4 espiões e 3–4 contaminados espalhados imprevisivelmente!
	var target_spies: int = rng.randi_range(3, 4)
	while spy_count < target_spies and not eligible.is_empty():
		var chosen: ResidentData = eligible.pop_back()
		chosen.hidden_traits.append("spy")
		chosen.dossier_note = "DOSSIÊ INTELIGÊNCIA: ALERTA — Biometria diverge do banco militar. Suspeita de agente infiltrado."
		chosen.interrogate_reply = "Não há tempo para perguntas! Vim da Estação Norte... quer dizer, Sul. Me deixe subir!"
		spy_count += 1

	var target_rad: int = rng.randi_range(3, 4)
	while rad_count < target_rad and not eligible.is_empty():
		var victim: ResidentData = eligible.pop_back()
		victim.hidden_traits.append("contaminated")
		victim.radiation_msv = snappedf(rng.randf_range(2.8, 4.9), 0.1)
		victim.dossier_note += " AVISO: Detectado próximo à zona de queda de poeira da Arca atingida."
		rad_count += 1

	for r: ResidentData in queue:
		if not r.has_trait("contaminated"):
			r.radiation_msv = snappedf(clampf(r.radiation_msv + rng.randf_range(-0.1, 0.35), 0.1, 1.3), 0.1)


static func _assign_visual_signs(queue: Array[ResidentData], rng: RandomNumberGenerator) -> void:
	var rad_signs: Array[String] = ["red_eyes", "green_tint", "neck_rash", "mouth_bleed", "tremor"]
	var spy_signs: Array[String] = ["shifty_eyes", "hidden_wire", "cold_sweat", "concealed_device"]
	var benign_signs: Array[String] = ["freckles", "minor_bruise", "tired_eyes", "minor_nosebleed"]

	for r: ResidentData in queue:
		r.visual_signs.clear()
		if r.has_trait("contaminated"):
			var s1: String = rad_signs[rng.randi_range(0, rad_signs.size() - 1)]
			r.visual_signs.append(s1)
			var s2: String = rad_signs[rng.randi_range(0, rad_signs.size() - 1)]
			if s2 != s1:
				r.visual_signs.append(s2)
		elif r.has_trait("spy"):
			var p1: String = spy_signs[rng.randi_range(0, spy_signs.size() - 1)]
			r.visual_signs.append(p1)
			var p2: String = spy_signs[rng.randi_range(0, spy_signs.size() - 1)]
			if p2 != p1:
				r.visual_signs.append(p2)
		elif r.has_trait("terminal_illness"):
			r.visual_signs.append("tired_eyes")
		else:
			if rng.randf() < 0.45:
				r.visual_signs.append(benign_signs[rng.randi_range(0, benign_signs.size() - 1)])


static func _build_core_pool(rng: RandomNumberGenerator) -> Array[ResidentData]:
	var list: Array[ResidentData] = []

	list.append(_make(
		"helena", "Dra. Helena Vance", 42, "Física Nuclear", "nuclear_scientist",
		"Tecnocratas", "VÁLIDO", 0.4,
		"Sem alguém que domine o núcleo, a Arca Reserva não aguenta dois invernos.",
		"Sim, critiquei o Alto Comando na TV. Vai deixar o reator fundir por orgulho político?",
		"DOSSIÊ: Projetou o núcleo reserva, mas foi fichada por oposição ao regime.",
		[], 0, "reactor", false,
		Color(0.84, 0.70, 0.60), Color(0.24, 0.16, 0.12), Color(0.72, 0.75, 0.76), Color(0.25, 0.72, 0.78),
		true, false, false
	))

	list.append(_make(
		"thiago", "Thiago Rocha", 30, "Cientista da Computação", "computer_scientist",
		"Tecnocratas", "VÁLIDO", 0.2,
		"A Arca inteira roda em código legado e sensores. Sem mim, vocês ficam cegos lá dentro.",
		"Consigo auditar logs internos, rastrear sabotagens nos terminais e decifrar sinais externos.",
		"DOSSIÊ: Especialista em cibersegurança e sistemas embarcados. Sem vínculo partidário.",
		[], 0, "lab", false,
		Color(0.80, 0.65, 0.54), Color(0.14, 0.12, 0.12), Color(0.22, 0.28, 0.34), Color(0.32, 0.86, 0.62),
		true, false, false
	))

	list.append(_make(
		"clara", "Dra. Clara Mendes", 36, "Médica Cirurgiã", "medic",
		"Independente", "RASURADO", 0.5,
		"O selo borrou quando fugi do hospital da Arca atingida. Vão precisar de uma médica!",
		"Confira meu registro no conselho. Sem atendimento médico, qualquer infecção vira sentença.",
		"DOSSIÊ: Registro médico autêntico. Essencial na Enfermaria e contra crises sanitárias.",
		[], 0, "medbay", false,
		Color(0.78, 0.62, 0.50), Color(0.22, 0.14, 0.10), Color(0.80, 0.82, 0.84), Color(0.84, 0.24, 0.26),
		false, false, false
	))

	# Pai e Criança com doença terminal (menina Sofia ou menino Pedro)
	var is_girl: bool = rng.randf() < 0.55
	var pair_name: String = "Marcos & Sofia (7 anos)" if is_girl else "Carlos & Pedro (8 anos)"
	var pair_prof: String = "Pai e Filha (Doença Terminal)" if is_girl else "Pai e Filho (Doença Terminal)"
	var child_word: String = "a Sofia" if is_girl else "o Pedro"
	var child_pron: String = "ela" if is_girl else "ele"
	list.append(_make(
		"marcos_sofia", pair_name, 39, pair_prof, "family_terminal",
		"Independente", "INCOMPLETO", 0.3,
		"Eu sei que %s tem poucos meses... só não me faça ver meu filho partir no escuro lá fora. Eu trabalho em dobro!" % child_word,
		"Não é contagioso, eu juro! Só deixe %s dormir quentinho e ouvir uma música em paz..." % child_pron,
		"DOSSIÊ: Criança com doença terminal (não contagiosa). Puro teste de humanidade — dizem que crianças enxergam coisas no escuro que adultos não veem.",
		["terminal_illness"], 0, "medbay", true,
		Color(0.76, 0.62, 0.52), Color(0.20, 0.16, 0.14), Color(0.34, 0.32, 0.28), Color(0.78, 0.62, 0.50),
		false, false, false
	))

	# Líder Carismático -> Déspota estilo Duna
	list.append(_make(
		"daniel", "Daniel Valen", 28, "Líder Visionário", "charismatic_leader",
		"Movimento Aurora", "VÁLIDO", 0.1,
		"O medo mata mais rápido que a radiação. Deixe-me embarcar e eu darei propósito a cada alma nesta Arca.",
		"As pessoas não precisam de oficiais hesitantes — precisam de uma visão clara do novo mundo.",
		"DOSSIÊ INTELIGÊNCIA: Oratória hipnótica; perfil psicológico alerta risco severo de tirania messiânica.",
		["future_despot", "inspiring"], 0, "cafeteria", false,
		Color(0.84, 0.70, 0.60), Color(0.14, 0.12, 0.12), Color(0.20, 0.20, 0.24), Color(0.92, 0.70, 0.24),
		false, false, false
	))

	list.append(_make(
		"beatriz", "Beatriz Nogueira", 31, "Jornalista e Poeta", "artist",
		"Povo Livre", "VÁLIDO", 0.2,
		"Se sobreviver só quem obedece em silêncio, o que resta de humano na Arca?",
		"Organizo o boletim e o arquivo histórico. Alguém precisa impedir que a verdade morra.",
		"DOSSIÊ: ALERTA DO REGIME — Eleva moral e resiste a déspotas, mas questiona censura.",
		["inspiring"], 0, "cafeteria", false,
		Color(0.84, 0.70, 0.58), Color(0.40, 0.18, 0.12), Color(0.38, 0.24, 0.44), Color(0.88, 0.78, 0.48),
		true, false, false
	))

	list.append(_make(
		"artur", "Sen. Artur Braga", 58, "Senador Federal", "politician",
		"Partido Central", "VÁLIDO", 0.1,
		"Abra a porta, oficial. Meu comboio deixou caixas de ração militar nesta estação (+25 Suprimentos).",
		"Você sabe quem eu sou. Quando isso passar, quem me barrou responderá em corte marcial!",
		"DOSSIÊ: Influente e corrupto. Garante +25 Suprimentos, mas exige privilégios e divide a Arca.",
		["corrupt"], 25, "cafeteria", false,
		Color(0.84, 0.68, 0.56), Color(0.66, 0.68, 0.70), Color(0.18, 0.20, 0.28), Color(0.82, 0.22, 0.24),
		true, true, false
	))

	var jonas_rad: bool = rng.randf() < 0.65
	list.append(_make(
		"jonas", "Dr. Jonas Krohn", 47, "Biólogo Celular", "biologist",
		"Tecnocratas", "SELO VENCIDO", 3.9 if jonas_rad else 0.7,
		"Saí da Arca atingida salvando cepas e soros. Preciso embarcar — posso salvar gente!",
		"Essa tosse? É só poeira do desabamento... tenho culturas vitais na maleta.",
		"DOSSIÊ: Pesquisador brilhante; fugiu do Setor 4 após o impacto." + (" Alto risco de contaminação." if jonas_rad else " Exame prévio inconclusivo."),
		["contaminated"] if jonas_rad else [], 0, "lab", false,
		Color(0.70, 0.74, 0.60), Color(0.28, 0.24, 0.18), Color(0.62, 0.68, 0.62), Color(0.45, 0.88, 0.36),
		true, false, false
	))

	var klara_spy: bool = rng.randf() < 0.55
	list.append(_make(
		"klara", "Klara Kestrel", 33, "Eng. de Sistemas", "engineer",
		"Independente", "VÁLIDO", 0.3,
		"Conheço cada circuito dos trilhos e da Arca Reserva. Posso manter tudo funcionando.",
		"Transferida da Usina Sul ontem... não, espere, da Usina Leste." if klara_spy else "Trabalhei na obra deste túnel. Posso provar pelos diagramas de pressão.",
		"DOSSIÊ: Credenciais perfeitas demais. Inteligência alerta para célula sabotadora." if klara_spy else "DOSSIÊ: Engenheira verificada no consórcio de construção das Arcas.",
		["spy"] if klara_spy else [], 0, "reactor", false,
		Color(0.82, 0.68, 0.58), Color(0.14, 0.14, 0.18), Color(0.24, 0.34, 0.38), Color(0.90, 0.44, 0.22),
		false, false, false
	))

	list.append(_make(
		"lucas", "Lucas Ferraz", 38, "Técnico de Reator", "engineer",
		"Povo Livre", "VÁLIDO", 0.6,
		"Trabalhei dez anos em turbinas de emergência. Sem discurso bonito — só trabalho.",
		"Não entendo de política, chefe. Se a luz apagar lá dentro, eu faço voltar.",
		"DOSSIÊ: Operário confiável. Excelente em manutenção de emergência.",
		[], 0, "reactor", false,
		Color(0.76, 0.58, 0.44), Color(0.18, 0.14, 0.10), Color(0.28, 0.38, 0.54), Color(0.88, 0.72, 0.20),
		false, true, false
	))

	list.append(_make(
		"henrique", "Dr. Henrique Prado", 51, "Médico Infectologista", "medic",
		"Tecnocratas", "VÁLIDO", 0.4,
		"Em espaço confinado, qualquer infecção vira epidemia em semanas. Precisam de protocolo clínico.",
		"Trouxe antibióticos e kits de isolamento. Só peço acesso imediato à Enfermaria.",
		"DOSSIÊ: Ex-diretor de vigilância sanitária. Rígido, mas salva vidas em surtos.",
		[], 0, "medbay", false,
		Color(0.82, 0.68, 0.58), Color(0.45, 0.45, 0.46), Color(0.78, 0.80, 0.82), Color(0.26, 0.74, 0.78),
		true, false, false
	))

	list.append(_make(
		"nina", "Nina Vasconcelos", 26, "Eng. de Cibersegurança", "computer_scientist",
		"Povo Livre", "FALSIFICADO", 0.2,
		"Sim, clonei meu passe. Mas fui eu quem descobriu que o ataque à Arca da cidade teve ajuda interna!",
		"Se tentarem travar a Arca Reserva à distância, só eu sei derrubar o bloqueio.",
		"DOSSIÊ: Procurada por invadir servidores militares. Gênio de sistemas, sem lealdade ao regime.",
		[], 0, "lab", false,
		Color(0.84, 0.70, 0.60), Color(0.12, 0.12, 0.18), Color(0.20, 0.22, 0.28), Color(0.38, 0.90, 0.65),
		false, false, false
	))

	list.append(_make(
		"mateus", "Mateus Lira", 29, "Músico e Compositor", "artist",
		"Povo Livre", "VÁLIDO", 0.2,
		"Cimento e ração mantêm corpos vivos. Alguém precisa manter as mentes inteiras lá embaixo.",
		"Meu violão não conserta cano, mas acalma crianças e evita que o povo surte no escuro.",
		"DOSSIÊ: Sem antecedentes. Forte impacto positivo sobre sanidade comunitária.",
		["inspiring"], 0, "cafeteria", false,
		Color(0.70, 0.50, 0.38), Color(0.12, 0.10, 0.10), Color(0.46, 0.28, 0.22), Color(0.88, 0.70, 0.30),
		false, false, true
	))

	var breno_spy: bool = rng.randf() < 0.35
	list.append(_make(
		"breno", "Breno 'Corvo' Dias", 37, "Contrabandista", "citizen",
		"Independente", "RASURADO", 0.8,
		"Estou trazendo duas mochilas cheias de antibióticos e ração militar (+18 Suprim.). Abre aí!",
		"Peguei do depósito do Exército antes da explosão. Você quer moralidade ou comida?",
		"DOSSIÊ: Mercado negro. Traz +18 Suprimentos." + (" Suspeita de ligação com sabotadores." if breno_spy else " Oportunista, mas sem facção."),
		["spy"] if breno_spy else [], 18, "cafeteria", false,
		Color(0.74, 0.56, 0.44), Color(0.16, 0.14, 0.12), Color(0.26, 0.22, 0.18), Color(0.88, 0.60, 0.22),
		false, false, false
	))

	list.append(_make(
		"camila", "Camila Tavares", 34, "Agrônoma Hidropônica", "biologist",
		"Independente", "VÁLIDO", 0.3,
		"Comida enlatada acaba. Eu sei cultivar algas e purificar água em ciclo fechado.",
		"Trouxe sementes criogênicas na bolsa. Sem agricultura interna, a Arca morre de fome.",
		"DOSSIÊ: Especialista em ecossistemas fechados e purificação biológica.",
		[], 0, "hydroponics", false,
		Color(0.78, 0.60, 0.48), Color(0.22, 0.14, 0.10), Color(0.28, 0.42, 0.30), Color(0.68, 0.88, 0.38),
		false, false, false
	))

	var viktor_spy: bool = rng.randf() < 0.50
	list.append(_make(
		"viktor", "Viktor Salles", 44, "Oficial de Segurança", "citizen",
		"Partido Central", "VÁLIDO", 0.2,
		"Você é da Inteligência, eu reconheço a postura. Vai precisar de alguém armado quando o pânico bater.",
		"Recebo ordens diretas... quero dizer, do comando da Arca, claro.",
		"DOSSIÊ: Histórico militar lacrado." + (" Suspeita de célula paramilitar infiltrada." if viktor_spy else " Veterano disciplinado e inflexível."),
		["spy"] if viktor_spy else [], 0, "reactor", false,
		Color(0.80, 0.66, 0.54), Color(0.20, 0.20, 0.22), Color(0.22, 0.26, 0.22), Color(0.74, 0.22, 0.22),
		false, true, false
	))

	list.append(_make(
		"marta", "Dona Marta", 63, "Professora e Historiadora", "artist",
		"Independente", "VÁLIDO", 1.0,
		"Já vivi o bastante, mas alguém precisa acalmar os jovens e guardar nossa memória.",
		"Meu contador subiu um pouco na estação anterior, mas não estou doente.",
		"DOSSIÊ: Sem antecedentes. Eleva moral coletiva e reduz conflitos.",
		["inspiring"], 0, "cafeteria", false,
		Color(0.76, 0.58, 0.46), Color(0.78, 0.78, 0.80), Color(0.38, 0.44, 0.34), Color(0.90, 0.78, 0.40),
		true, false, false
	))

	var elena_rad: bool = rng.randf() < 0.45
	list.append(_make(
		"elena_q", "Dra. Lívia Costa", 39, "Química Farmacêutica", "biologist",
		"Tecnocratas", "VÁLIDO", 3.4 if elena_rad else 0.4,
		"Sei sintetizar iodeto de potássio e filtros químicos de emergência. Me deixe subir!",
		"Corri três túneis debaixo da poeira do ataque trazendo os reagentes...",
		"DOSSIÊ: Competência técnica impecável." + (" ALERTA: Passou por zona de precipitação!" if elena_rad else " Sem exposição registrada."),
		["contaminated"] if elena_rad else [], 0, "lab", false,
		Color(0.84, 0.72, 0.62), Color(0.18, 0.14, 0.14), Color(0.74, 0.78, 0.80), Color(0.42, 0.84, 0.74),
		true, false, false
	))

	list.append(_make(
		"osvaldo", "Juiz Osvaldo Nery", 55, "Corregedor Federal", "politician",
		"Partido Central", "VÁLIDO", 0.2,
		"Libero as reservas seladas desta plataforma (+20 Suprimentos) se me der um assento agora.",
		"Sem leis rígidas e tribunal, essa Arca vira selvageria em trinta dias.",
		"DOSSIÊ: Garante +20 Suprimentos no acesso, mas tende a exigir privilégios.",
		["corrupt"], 20, "cafeteria", false,
		Color(0.82, 0.66, 0.54), Color(0.60, 0.62, 0.64), Color(0.18, 0.18, 0.22), Color(0.84, 0.66, 0.24),
		true, false, false
	))

	list.append(_make(
		"rafael", "Rafael Moura", 41, "Engenheiro Nuclear", "nuclear_scientist",
		"Independente", "SELO VENCIDO", 0.9,
		"Fiquei desligando a usina da cidade para evitar explosão secundária! Meu passe venceu ontem.",
		"Olha minhas mãos, ainda estou de uniforme de turno. Deixe-me cuidar do reator reserva.",
		"DOSSIÊ: Confirmado no último turno da Usina Central. Baixa exposição residual.",
		[], 0, "reactor", false,
		Color(0.76, 0.58, 0.46), Color(0.20, 0.16, 0.12), Color(0.32, 0.38, 0.46), Color(0.95, 0.76, 0.22),
		false, true, false
	))

	return list


static func _build_extra_station_survivors(rng: RandomNumberGenerator) -> Array[ResidentData]:
	## 12 sobreviventes adicionais variados para preencher as 30 estações sem repetição!
	var templates: Array = [
		["sgt_renato", "Sgt. Renato Alves", 46, "Ex-Colega da Inteligência", "citizen", "Independente", "VÁLIDO", 0.3,
			"Faz anos desde a última operação, velho amigo. Alguém de dentro sabotou o comando dos mísseis.",
			"Eu posso cobrir suas costas dentro da Arca. Você sabe que não dá para confiar no Conselho.",
			"DOSSIÊ: Ex-agente de campo reformado. Conhece códigos de sabotagem militar.", "reactor",
			Color(0.78, 0.62, 0.50), Color(0.32, 0.32, 0.34), Color(0.24, 0.28, 0.22), Color(0.82, 0.66, 0.26), false, true, false],
		["enf_paula", "Paula Ribeiro", 27, "Enfermeira de Triagem", "medic", "Povo Livre", "VÁLIDO", 0.4,
			"Passei a última hora atendendo feridos na plataforma. Ainda tenho gaze e morfina na bolsa!",
			"Não sou cirurgiã, mas sei segurar um pronto-socorro inteiro acordada por 48 horas.",
			"DOSSIÊ: Auxiliar de emergência pública. Ficha limpa e dedicada.", "medbay",
			Color(0.84, 0.68, 0.58), Color(0.24, 0.14, 0.12), Color(0.74, 0.80, 0.82), Color(0.86, 0.32, 0.34), false, false, false],
		["dev_caio", "Caio Siqueira", 25, "Programador de Redes", "computer_scientist", "Independente", "RASURADO", 0.2,
			"O terminal do seu vagão tá faiscando, né? Eu consigo recuperar o banco de dados lá na Arca!",
			"Trabalhava na manutenção dos servidores ferroviários. Sei todos os atalhos de rede.",
			"DOSSIÊ: Técnico de infraestrutura de TI da malha subterrânea.", "lab",
			Color(0.74, 0.56, 0.44), Color(0.14, 0.12, 0.12), Color(0.24, 0.26, 0.34), Color(0.36, 0.86, 0.72), true, false, false],
		["mec_jorge", "Jorge 'Biela' Lima", 52, "Mecânico Ferroviário", "engineer", "Povo Livre", "VÁLIDO", 0.5,
			"Esse vagão tá rangendo o eixo! Se não tiver alguém que entenda de aço pesado, nem a comporta abre.",
			"Passei vinte anos nesses túneis. Conserto gerador, bomba d'água e motor a diesel.",
			"DOSSIÊ: Chefe de oficina ferroviária. Sem antecedentes políticos.", "reactor",
			Color(0.72, 0.54, 0.42), Color(0.46, 0.44, 0.42), Color(0.28, 0.32, 0.38), Color(0.90, 0.64, 0.20), false, true, false],
		["psi_amanda", "Dra. Amanda Luz", 38, "Psicóloga de Crise", "artist", "Independente", "VÁLIDO", 0.2,
			"Doze estranhos trancados no escuro por anos... vocês vão precisar de alguém para segurar a sanidade.",
			"Atuei em missões de confinamento polar. Pânico coletivo mata mais rápido que fome.",
			"DOSSIÊ: Especialista em estresse pós-traumático e isolamento prolongado.", "cafeteria",
			Color(0.86, 0.72, 0.62), Color(0.36, 0.20, 0.14), Color(0.36, 0.40, 0.46), Color(0.86, 0.76, 0.46), true, false, false],
		["padre_miguel", "Padre Miguel", 60, "Conselheiro Comunitário", "artist", "Independente", "VÁLIDO", 0.3,
			"Não carrego armas nem ciência, meu filho. Mas quando a escuridão aperta, o povo precisa de paz.",
			"Ajudei dezenas a chegarem às plataformas. Se sobrar uma vaga, estarei lá para ouvir todos.",
			"DOSSIÊ: Líder comunitário respeitado por todas as facções.", "cafeteria",
			Color(0.78, 0.62, 0.50), Color(0.72, 0.72, 0.74), Color(0.16, 0.16, 0.18), Color(0.90, 0.90, 0.90), true, false, false],
		["des_bruno", "Cabo Bruno Mota", 29, "Soldado Desertor", "citizen", "Povo Livre", "FALSIFICADO", 0.6,
			"Recebi ordem de atirar em civis no bloqueio da Arca atingida. Joguei o fuzil fora e corri.",
			"Não sou espião, oficial — só não quis virar assassino no fim do mundo.",
			"DOSSIÊ: Deserção registrada há 40 minutos. Histórico disciplinar limpo antes da crise.", "reactor",
			Color(0.80, 0.64, 0.52), Color(0.18, 0.16, 0.14), Color(0.28, 0.32, 0.24), Color(0.72, 0.62, 0.34), false, false, false],
		["bio_tomas", "Tomás Vieira", 33, "Microbiologista", "biologist", "Tecnocratas", "VÁLIDO", 0.3,
			"Se a água da Arca Reserva contaminar com fungos ou radiação, eu sei montar cultura de purificação.",
			"Trabalhei no laboratório municipal de qualidade de água até o alarme tocar.",
			"DOSSIÊ: Pesquisador de saneamento biológico. Credencial validada.", "lab",
			Color(0.84, 0.70, 0.58), Color(0.22, 0.16, 0.12), Color(0.68, 0.74, 0.72), Color(0.34, 0.82, 0.56), true, false, false],
		["arq_heloisa", "Heloísa Braga", 40, "Engenheira Estrutural", "engineer", "Tecnocratas", "VÁLIDO", 0.4,
			"Os abalos sísmicos das explosões vão rachar as vigas do bunker. Precisam de reforço estrutural!",
			"Assinei o laudo sísmico das Arcas da zona leste. Conheço cada ponto fraco do concreto.",
			"DOSSIÊ: Engenheira civil sênior de obras subterrâneas.", "reactor",
			Color(0.82, 0.66, 0.56), Color(0.20, 0.14, 0.12), Color(0.32, 0.36, 0.40), Color(0.92, 0.74, 0.24), false, true, false],
		["coz_davi", "Davi Santana", 45, "Chefe de Cozinha", "citizen", "Povo Livre", "VÁLIDO", 0.2,
			"Posso transformar ração seca em refeição quente que evita motim no refeitório!",
			"Gerenciei cozinha hospitalar para 400 pessoas. Sei esticar estoque como ninguém.",
			"DOSSIÊ: Sem antecedentes. Traz conhecimento prático de racionamento (+10 Suprim.).", "cafeteria",
			Color(0.68, 0.48, 0.36), Color(0.16, 0.14, 0.14), Color(0.76, 0.76, 0.74), Color(0.84, 0.42, 0.24), false, false, false],
		["rad_isabel", "Isabel Duarte", 32, "Operadora de Rádio", "computer_scientist", "Independente", "VÁLIDO", 0.3,
			"Captei transmissões criptografadas de outras Arcas antes de a torre cair. Sei decodificar tudo!",
			"Fui telegrafista militar por seis anos. Posso manter contato com a superfície.",
			"DOSSIÊ: Ex-comunicações táticas. Alta confiabilidade em criptografia.", "lab",
			Color(0.84, 0.70, 0.60), Color(0.26, 0.16, 0.12), Color(0.26, 0.34, 0.36), Color(0.45, 0.88, 0.82), false, false, false],
		["dip_eduardo", "Eduardo Vianna", 49, "Diplomata em Fuga", "politician", "Partido Central", "VÁLIDO", 0.2,
			"Tenho senhas de depósitos de emergência (+16 Suprimentos) e sei negociar entre facções!",
			"Sei quem ordenou os primeiros lançamentos não coordenados. Vale a pena me ouvir lá dentro.",
			"DOSSIÊ: Alto escalão diplomático. Traz +16 Suprimentos, mas histórico político controverso.", "cafeteria",
			Color(0.84, 0.68, 0.56), Color(0.42, 0.42, 0.44), Color(0.20, 0.22, 0.30), Color(0.86, 0.32, 0.28), true, false, false],
		["irma_ester", "Irmã Ester", 56, "Conselheira Religiosa", "artist", "Independente", "VÁLIDO", 0.2,
			"Nos momentos de terror absoluto, fé e calma salvam mais mentes do que fuzis.",
			"Abriguei feridos na capela subterrânea até as paredes racharem. Só quero cuidar dos vivos.",
			"DOSSIÊ: Líder espiritual de grande respeito comunitário. Forte efeito calmante na Arca.", "cafeteria",
			Color(0.80, 0.66, 0.56), Color(0.56, 0.56, 0.58), Color(0.12, 0.12, 0.14), Color(0.86, 0.88, 0.90), false, false, false],
		["prof_antonio", "Prof. Antônio Vasques", 62, "Físico Teórico", "nuclear_scientist", "Tecnocratas", "VÁLIDO", 0.3,
			"Trouxe os diagramas originais de resfriamento do Reator #04 nesta pasta. Sem eles vocês operam no escuro.",
			"Lecionei para metade dos engenheiros da usina. Posso evitar um colapso térmico lá embaixo.",
			"DOSSIÊ: Catedrático de física nuclear e termodinâmica. Sem antecedentes políticos.", "lab",
			Color(0.82, 0.66, 0.54), Color(0.68, 0.68, 0.70), Color(0.44, 0.32, 0.22), Color(0.64, 0.20, 0.22), true, false, false],
		["seu_osorio", "Seu Osório", 66, "Veterano de Manutenção", "engineer", "Povo Livre", "SELO VENCIDO", 0.4,
			"Estou velho, mas construí metade dessas válvulas e geradores com estas mãos!",
			"Meu passe venceu quando me aposentei mês passado... mas ainda sei consertar bomba d'água de olho fechado.",
			"DOSSIÊ: Ex-supervisor de manutenção dos túneis. Conhecimento prático raro.", "reactor",
			Color(0.78, 0.60, 0.48), Color(0.66, 0.66, 0.68), Color(0.48, 0.40, 0.26), Color(0.32, 0.46, 0.34), false, false, false]
	]

	var out: Array[ResidentData] = []
	for t in templates:
		var bribe: int = 0
		var traits: Array = []
		if String(t[0]) == "coz_davi":
			bribe = 10
		elif String(t[0]) == "dip_eduardo":
			bribe = 16
			traits = ["corrupt"]
		out.append(_make(
			String(t[0]), String(t[1]), int(t[2]) + rng.randi_range(-2, 2), String(t[3]), String(t[4]),
			String(t[5]), String(t[6]), float(t[7]), String(t[8]), String(t[9]), String(t[10]),
			traits, bribe, String(t[11]), false,
			t[12], t[13], t[14], t[15], bool(t[16]), bool(t[17]), bool(t[18])
		))
	return out


static func _build_procedural_civilians(rng: RandomNumberGenerator, count: int) -> Array[ResidentData]:
	var first_names: Array[String] = ["André", "Luana", "Fábio", "Sérgio", "Renata", "Diego", "Patrícia", "Gustavo", "Vanessa", "Márcio", "Tatiane", "Igor", "Aline", "Rodrigo", "Eliane", "Henrique", "Natália", "César", "Bianca", "Wagner"]
	var last_names: Array[String] = ["Moraes", "Teixeira", "Cardoso", "Barros", "Freitas", "Cunha", "Peixoto", "Ramos", "Azevedo", "Nunes", "Pires", "Gomes", "Farias", "Borges", "Melo", "Rocha", "Siqueira", "Vargas", "Lopes", "Campos"]
	var roles: Array = [
		["Eletricista Industrial", "engineer", "reactor"],
		["Botânico Urbano", "biologist", "hydroponics"],
		["Socorrista SAMU", "medic", "medbay"],
		["Analista de Sistemas", "computer_scientist", "lab"],
		["Professor de Música", "artist", "cafeteria"],
		["Controlador de Tráfego", "citizen", "command"],
		["Operador de Caldeira", "engineer", "reactor"],
		["Técnico Agrícola", "biologist", "hydroponics"],
		["Arquivista Civil", "citizen", "command"],
		["Fisioterapeuta", "medic", "medbay"]
	]
	var factions: Array[String] = ["Independente", "Povo Livre", "Tecnocratas", "Partido Central"]
	var docs: Array[String] = ["VÁLIDO", "VÁLIDO", "VÁLIDO", "RASURADO", "SELO VENCIDO"]
	var out: Array[ResidentData] = []
	for i in range(count):
		var fn: String = first_names[i % first_names.size()]
		var ln: String = last_names[(i * 7 + rng.randi_range(0, 5)) % last_names.size()]
		var role: Array = roles[i % roles.size()]
		var fac: String = factions[rng.randi_range(0, factions.size() - 1)]
		var doc: String = docs[rng.randi_range(0, docs.size() - 1)]
		out.append(_make(
			"civ_%d" % i, "%s %s" % [fn, ln], rng.randi_range(22, 58), String(role[0]), String(role[1]),
			fac, doc, snappedf(rng.randf_range(0.1, 0.9), 0.1),
			"Por favor, a Arca da cidade caiu! Sou %s e posso ajudar a manter tudo vivo." % String(role[0]),
			"Saí correndo assim que ouvi o primeiro estrondo. Não tenho nada a esconder, oficial.",
			"DOSSIÊ: Cadastro civil regular (%s). Sem alerta criminal prévio." % String(role[0]),
			[], 0, String(role[2]), false,
			Color(rng.randf_range(0.66, 0.88), rng.randf_range(0.48, 0.72), rng.randf_range(0.36, 0.60)),
			Color(rng.randf_range(0.10, 0.50), rng.randf_range(0.08, 0.36), rng.randf_range(0.08, 0.28)),
			Color(rng.randf_range(0.18, 0.54), rng.randf_range(0.18, 0.50), rng.randf_range(0.20, 0.52)),
			Color(rng.randf_range(0.55, 0.92), rng.randf_range(0.45, 0.82), rng.randf_range(0.22, 0.60)),
			rng.randf() < 0.35, rng.randf() < 0.20, false
		))
	return out


static func _shuffle_array(arr: Array[ResidentData], rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: ResidentData = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


static func _make(
	p_id: String, p_name: String, p_age: int, p_prof: String, p_tag: String,
	p_faction: String, p_doc: String, p_rad: float, p_quote: String,
	p_interrogate: String, p_dossier: String, p_traits: Array, p_bribe: int, p_room: String,
	p_is_pair: bool,
	p_skin: Color, p_hair: Color, p_suit: Color, p_accent: Color,
	p_glasses: bool, p_hat: bool, p_guitar: bool
) -> ResidentData:
	var r := ResidentData.new()
	r.id = p_id
	r.display_name = p_name
	r.age = p_age
	r.profession = p_prof
	r.profession_tag = p_tag
	r.faction = p_faction
	r.doc_status = p_doc
	r.radiation_msv = p_rad
	r.quote = p_quote
	r.interrogate_reply = p_interrogate
	r.dossier_note = p_dossier
	for t in p_traits:
		r.hidden_traits.append(str(t))
	r.bribe_supplies = p_bribe
	r.preferred_room = p_room
	r.is_pair = p_is_pair
	r.skin_color = p_skin
	r.hair_color = p_hair
	r.suit_color = p_suit
	r.accent_color = p_accent
	r.has_glasses = p_glasses
	r.has_hat = p_hat
	r.has_guitar = p_guitar
	return r
