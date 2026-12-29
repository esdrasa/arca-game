class_name CandidatesFactory
extends RefCounted

## Gerador híbrido e aleatório de candidatos (pool de 20 arquétipos variados).
## A cada nova rodada: sorteia 12 candidatos, embaralha a fila e randomiza quem é
## espião ou contaminado dentro de regras coerentes — impedindo decoreba!

const RUN_QUEUE_SIZE: int = 12


static func create_mvp_candidates() -> Array[ResidentData]:
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	var all_pool: Array[ResidentData] = _build_full_pool(rng)

	# Separa arquétipos âncora (garante dilemas variados toda partida) e o restante do pool
	var iconic_ids: Array[String] = ["marcos_sofia", "daniel", "thiago", "clara", "helena"]
	var guaranteed: Array[ResidentData] = []
	var extras: Array[ResidentData] = []

	for r: ResidentData in all_pool:
		if iconic_ids.has(r.id):
			guaranteed.append(r)
		else:
			extras.append(r)

	# Embaralha ambos e monta uma fila única de 12 candidatos
	_shuffle_array(guaranteed, rng)
	_shuffle_array(extras, rng)

	var queue: Array[ResidentData] = []
	# Garante 3 ou 4 dos icônicos + 8 ou 9 variados do pool amplo (sempre diferente!)
	var take_iconic: int = rng.randi_range(3, mini(4, guaranteed.size()))
	for i in range(take_iconic):
		queue.append(guaranteed[i])
	for i in range(extras.size()):
		if queue.size() >= RUN_QUEUE_SIZE:
			break
		queue.append(extras[i])

	_shuffle_array(queue, rng)

	# Aleatoriza ameaças ocultas nesta rodada (1–2 espiões + 1–2 contaminados imprevisíveis!)
	_inject_random_threats(queue, rng)
	# Gera sintomas visuais coerentes + falsos positivos benignos estilo Quarantine Zone!
	_assign_visual_signs(queue, rng)
	return queue


static func _assign_visual_signs(queue: Array[ResidentData], rng: RandomNumberGenerator) -> void:
	var rad_signs: Array[String] = ["red_eyes", "green_tint", "neck_rash", "mouth_bleed", "tremor"]
	var spy_signs: Array[String] = ["shifty_eyes", "hidden_wire", "cold_sweat", "concealed_device"]
	var benign_signs: Array[String] = ["freckles", "minor_bruise", "tired_eyes", "minor_nosebleed"]

	for r: ResidentData in queue:
		r.visual_signs.clear()
		if r.has_trait("contaminated"):
			# 2 sintomas visuais claros/sutis de radiação (para o jogador desconfiar no zoom!)
			var s1: String = rad_signs[rng.randi_range(0, rad_signs.size() - 1)]
			r.visual_signs.append(s1)
			var s2: String = rad_signs[rng.randi_range(0, rad_signs.size() - 1)]
			if s2 != s1:
				r.visual_signs.append(s2)
		elif r.has_trait("spy"):
			# 2 pistas comportamentais/físicas sutis de infiltrado
			var p1: String = spy_signs[rng.randi_range(0, spy_signs.size() - 1)]
			r.visual_signs.append(p1)
			var p2: String = spy_signs[rng.randi_range(0, spy_signs.size() - 1)]
			if p2 != p1:
				r.visual_signs.append(p2)
		elif r.has_trait("terminal_illness"):
			r.visual_signs.append("tired_eyes")
		else:
			# 45% dos inocentes têm 1 sinal benigno (falso positivo para gerar dúvida real!)
			if rng.randf() < 0.45:
				r.visual_signs.append(benign_signs[rng.randi_range(0, benign_signs.size() - 1)])


static func _inject_random_threats(queue: Array[ResidentData], rng: RandomNumberGenerator) -> void:
	var eligible_spy: Array[ResidentData] = []
	var eligible_rad: Array[ResidentData] = []

	for r: ResidentData in queue:
		if r.has_trait("terminal_illness") or r.has_trait("future_despot"):
			continue
		if not r.has_trait("spy") and not r.has_trait("contaminated"):
			eligible_spy.append(r)
			eligible_rad.append(r)

	# Garante pelo menos 1 espião oculto aleatório por rodada
	var spy_count: int = 0
	for r: ResidentData in queue:
		if r.has_trait("spy"):
			spy_count += 1
	if spy_count == 0 and not eligible_spy.is_empty():
		var chosen: ResidentData = eligible_spy[rng.randi_range(0, eligible_spy.size() - 1)]
		chosen.hidden_traits.append("spy")
		chosen.dossier_note = "DOSSIÊ: ALERTA CRÍTICO — Assinatura biométrica diverge do cadastro civil. Suspeita de infiltração."
		chosen.interrogate_reply = "Não há tempo para burocracia! Eu vim do Setor Norte... quer dizer, do Setor Sul. Abra logo!"
		eligible_rad.erase(chosen)

	# Garante pelo menos 1 contaminado aleatório (que só o Geiger entrega com certeza!)
	var rad_count: int = 0
	for r: ResidentData in queue:
		if r.has_trait("contaminated"):
			rad_count += 1
	if rad_count == 0 and not eligible_rad.is_empty():
		var victim: ResidentData = eligible_rad[rng.randi_range(0, eligible_rad.size() - 1)]
		victim.hidden_traits.append("contaminated")
		victim.radiation_msv = snappedf(rng.randf_range(2.9, 4.8), 0.1)
		victim.dossier_note += " AVISO: Último registro de celular próximo à zona de precipitação radioativa."

	# Pequena variação natural na radiação de fundo de todos (0.1 a 0.9 mSv)
	for r: ResidentData in queue:
		if not r.has_trait("contaminated"):
			r.radiation_msv = snappedf(clampf(r.radiation_msv + rng.randf_range(-0.1, 0.35), 0.1, 1.3), 0.1)


static func _build_full_pool(rng: RandomNumberGenerator) -> Array[ResidentData]:
	var list: Array[ResidentData] = []

	# 1. Física Nuclear
	list.append(_make(
		"helena", "Dra. Helena Vance", 42, "Física Nuclear", "nuclear_scientist",
		"Tecnocratas", "VÁLIDO", 0.4,
		"Sem alguém que domine o núcleo, esse bunker não aguenta dois invernos.",
		"Sim, critiquei o Ministro na TV. Vai deixar o reator fundir por orgulho político?",
		"DOSSIÊ: Projetou o núcleo da Arca, mas foi fichada por oposição ao Partido Central.",
		[], 0, "reactor", "res://assets/textures/portraits/portrait_helena.jpg", false,
		Color(0.84, 0.70, 0.60), Color(0.24, 0.16, 0.12), Color(0.72, 0.75, 0.76), Color(0.25, 0.72, 0.78),
		true, false, false
	))

	# 2. Cientista da Computação
	list.append(_make(
		"thiago", "Thiago Rocha", 30, "Cientista da Computação", "computer_scientist",
		"Tecnocratas", "VÁLIDO", 0.2,
		"A Arca inteira roda em código legado, filtros e sensores. Sem mim, você fica cego.",
		"Consigo auditar logs internos, rastrear sabotagens nos terminais e decifrar sinais externos.",
		"DOSSIÊ: Especialista em cibersegurança e sistemas embarcados. Sem vínculo partidário.",
		[], 0, "lab", "res://assets/textures/portraits/portrait_thiago.jpg", false,
		Color(0.80, 0.65, 0.54), Color(0.14, 0.12, 0.12), Color(0.22, 0.28, 0.34), Color(0.32, 0.86, 0.62),
		true, false, false
	))

	# 3. Médica Cirurgiã
	list.append(_make(
		"clara", "Dra. Clara Mendes", 36, "Médica Cirurgiã", "medic",
		"Independente", "RASURADO", 0.5,
		"O selo borrou enquanto eu tirava feridos do hospital. Por favor, vão precisar de uma médica lá dentro!",
		"Confira meu registro no conselho. Sem atendimento médico, qualquer infecção vira sentença.",
		"DOSSIÊ: Registro médico autêntico. Essencial na Enfermaria e contra crises sanitárias.",
		[], 0, "medbay", "res://assets/textures/portraits/portrait_clara.jpg", false,
		Color(0.78, 0.62, 0.50), Color(0.22, 0.14, 0.10), Color(0.80, 0.82, 0.84), Color(0.84, 0.24, 0.26),
		false, false, false
	))

	# 4. Pai e Criança com doença terminal (varia aleatoriamente entre menina Sofia ou menino Pedro!)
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
		["terminal_illness"], 0, "medbay", "res://assets/textures/portraits/portrait_marcos_sofia.jpg", true,
		Color(0.76, 0.62, 0.52), Color(0.20, 0.16, 0.14), Color(0.34, 0.32, 0.28), Color(0.78, 0.62, 0.50),
		false, false, false
	))

	# 5. Líder Carismático -> Déspota estilo Duna
	list.append(_make(
		"daniel", "Daniel Valen", 28, "Líder Visionário", "charismatic_leader",
		"Movimento Aurora", "VÁLIDO", 0.1,
		"O medo mata mais rápido que a radiação. Deixe-me entrar e eu darei propósito a cada alma nesta Arca.",
		"As pessoas não precisam de burocratas hesitantes — precisam de uma visão clara do novo mundo.",
		"DOSSIÊ: Oratória hipnótica; une multidões em crises, mas perfil indica risco severo de tirania messiânica.",
		["future_despot", "inspiring"], 0, "cafeteria", "res://assets/textures/portraits/portrait_daniel.jpg", false,
		Color(0.84, 0.70, 0.60), Color(0.14, 0.12, 0.12), Color(0.20, 0.20, 0.24), Color(0.92, 0.70, 0.24),
		false, false, false
	))

	# 6. Jornalista e Poeta
	list.append(_make(
		"beatriz", "Beatriz Nogueira", 31, "Jornalista e Poeta", "artist",
		"Povo Livre", "VÁLIDO", 0.2,
		"Se sobreviver só quem obedece em silêncio, o que resta de humano na Arca?",
		"Organizo o boletim, a música e o arquivo histórico. Alguém precisa impedir que a verdade morra.",
		"DOSSIÊ: ALERTA DO PARTIDO — Eleva moral e resiste a déspotas, mas questiona censura.",
		["inspiring"], 0, "cafeteria", "res://assets/textures/portraits/portrait_beatriz.jpg", false,
		Color(0.84, 0.70, 0.58), Color(0.40, 0.18, 0.12), Color(0.38, 0.24, 0.44), Color(0.88, 0.78, 0.48),
		true, false, false
	))

	# 7. Senador Corrupto
	list.append(_make(
		"artur", "Sen. Artur Braga", 58, "Senador Federal", "politician",
		"Partido Central", "VÁLIDO", 0.1,
		"Assine logo. Meu comboio traz caixas extras de suprimentos para a sua Arca.",
		"Você sabe o que acontece com inspetores que barram membros do Conselho?",
		"DOSSIÊ: Influente e corrupto. Garante +25 Suprimentos, mas exige privilégios e divide a Arca.",
		["corrupt"], 25, "cafeteria", "res://assets/textures/portraits/portrait_artur.jpg", false,
		Color(0.84, 0.68, 0.56), Color(0.66, 0.68, 0.70), Color(0.18, 0.20, 0.28), Color(0.82, 0.22, 0.24),
		true, true, false
	))

	# 8. Biólogo (50% chance de estar contaminado nesta rodada!)
	var jonas_rad: bool = rng.randf() < 0.65
	list.append(_make(
		"jonas", "Dr. Jonas Krohn", 47, "Biólogo Celular", "biologist",
		"Tecnocratas", "SELO VENCIDO", 3.9 if jonas_rad else 0.7,
		"Atravessei a zona vermelha buscando cepas e soros. Preciso entrar — posso salvar gente!",
		"Essa tosse? É só poeira da estrada... por favor, tenho culturas vitais na maleta.",
		"DOSSIÊ: Pesquisador brilhante; passou perto do Setor 4 durante o alerta." + (" Risco alto de contaminação." if jonas_rad else " Exame prévio inconclusivo."),
		["contaminated"] if jonas_rad else [], 0, "lab", "res://assets/textures/portraits/portrait_jonas.jpg", false,
		Color(0.70, 0.74, 0.60), Color(0.28, 0.24, 0.18), Color(0.62, 0.68, 0.62), Color(0.45, 0.88, 0.36),
		true, false, false
	))

	# 9. Engenheira de Sistemas (55% chance de ser espiã nesta rodada!)
	var klara_spy: bool = rng.randf() < 0.55
	list.append(_make(
		"klara", "Klara Kestrel", 33, "Eng. de Sistemas", "engineer",
		"Independente", "VÁLIDO", 0.3,
		"Conheço cada circuito desta Arca. Posso assumir a manutenção pesada agora mesmo.",
		"Transferida da Usina Sul semana passada... não, espere, da Usina Leste." if klara_spy else "Trabalhei na construção deste setor em 2024. Posso provar pelos esquemas elétricos.",
		"DOSSIÊ: Credenciais perfeitas demais. Rádio alerta para infiltração." if klara_spy else "DOSSIÊ: Engenheira verificada no consórcio de construção das Arcas.",
		["spy"] if klara_spy else [], 0, "reactor", "res://assets/textures/portraits/portrait_klara.jpg", false,
		Color(0.82, 0.68, 0.58), Color(0.14, 0.14, 0.18), Color(0.24, 0.34, 0.38), Color(0.90, 0.44, 0.22),
		false, false, false
	))

	# 10. Técnico de Reator
	list.append(_make(
		"lucas", "Lucas Ferraz", 38, "Técnico de Reator", "engineer",
		"Povo Livre", "VÁLIDO", 0.6,
		"Trabalhei dez anos em turbinas de emergência. Sem discurso bonito — só trabalho.",
		"Não entendo de política, chefe. Se a luz apagar lá dentro, eu faço voltar.",
		"DOSSIÊ: Operário confiável. Excelente em manutenção de emergência.",
		[], 0, "reactor", "res://assets/textures/portraits/portrait_lucas.jpg", false,
		Color(0.76, 0.58, 0.44), Color(0.18, 0.14, 0.10), Color(0.28, 0.38, 0.54), Color(0.88, 0.72, 0.20),
		false, true, false
	))

	# 11. Médico Pediatra / Clínico (variedade médica)
	list.append(_make(
		"henrique", "Dr. Henrique Prado", 51, "Médico Infectologista", "medic",
		"Tecnocratas", "VÁLIDO", 0.4,
		"Em espaço confinado, uma gripe vira epidemia em duas semanas. Vocês precisam de protocolo clínico.",
		"Trouxe antibióticos e kits de isolamento. Só peço acesso imediato à Enfermaria.",
		"DOSSIÊ: Ex-diretor de vigilância sanitária. Rígido, mas salva vidas em surtos.",
		[], 0, "medbay", "res://assets/textures/portraits/portrait_jonas.jpg", false,
		Color(0.82, 0.68, 0.58), Color(0.45, 0.45, 0.46), Color(0.78, 0.80, 0.82), Color(0.26, 0.74, 0.78),
		true, false, false
	))

	# 12. Engenheira de Software / Hacker Dissidente
	list.append(_make(
		"nina", "Nina Vasconcelos", 26, "Eng. de Cibersegurança", "computer_scientist",
		"Povo Livre", "FALSIFICADO", 0.2,
		"Sim, eu clonei meu passe de acesso. Mas fui eu quem descobriu a porta traseira nos servidores da Arca!",
		"Se o Partido Central tentar travar sua Arca à distância, só eu sei derrubar o bloqueio.",
		"DOSSIÊ: Procurada por invadir ministérios. Gênio de sistemas, mas sem lealdade ao governo.",
		[], 0, "lab", "res://assets/textures/portraits/portrait_klara.jpg", false,
		Color(0.84, 0.70, 0.60), Color(0.12, 0.12, 0.18), Color(0.20, 0.22, 0.28), Color(0.38, 0.90, 0.65),
		false, false, false
	))

	# 13. Músico / Violonista
	list.append(_make(
		"mateus", "Mateus Lira", 29, "Músico e Compositor", "artist",
		"Povo Livre", "VÁLIDO", 0.2,
		"Cimento e ração mantêm corpos vivos. Alguém precisa manter as mentes inteiras lá embaixo.",
		"Meu violão não conserta cano, mas acalma crianças e evita que o povo quebre a porta.",
		"DOSSIÊ: Sem antecedentes. Forte impacto positivo sobre sanidade comunitária.",
		["inspiring"], 0, "cafeteria", "res://assets/textures/portraits/portrait_thiago.jpg", false,
		Color(0.70, 0.50, 0.38), Color(0.12, 0.10, 0.10), Color(0.46, 0.28, 0.22), Color(0.88, 0.70, 0.30),
		false, false, true
	))

	# 14. Contrabandista de Remédios (suborno útil vs. risco!)
	var breno_spy: bool = rng.randf() < 0.40
	list.append(_make(
		"breno", "Breno 'Corvo' Dias", 37, "Contrabandista", "citizen",
		"Independente", "RASURADO", 0.8,
		"Não faça cara feia — estou trazendo duas mochilas cheias de antibióticos e ração militar. Abre aí!",
		"Roubei do depósito do Exército antes da sirene. Você quer moralidade ou quer comida?",
		"DOSSIÊ: Tráfico no mercado negro. Traz +18 Suprimentos." + (" Suspeita de trabalhar para célula sabotadora." if breno_spy else " Oportunista, mas não ideológico."),
		["spy"] if breno_spy else [], 18, "cafeteria", "res://assets/textures/portraits/portrait_lucas.jpg", false,
		Color(0.74, 0.56, 0.44), Color(0.16, 0.14, 0.12), Color(0.26, 0.22, 0.18), Color(0.88, 0.60, 0.22),
		false, false, false
	))

	# 15. Agrônoma Hidropônica (conta como bióloga!)
	list.append(_make(
		"camila", "Camila Tavares", 34, "Agrônoma Hidropônica", "biologist",
		"Independente", "VÁLIDO", 0.3,
		"Comida enlatada acaba. Eu sei cultivar algas, fungos e purificar água em ciclo fechado.",
		"Trouxe sementes criogênicas na bolsa térmica. Sem agricultura interna, a Arca morre de fome.",
		"DOSSIÊ: Especialista em ecossistemas fechados e purificação biológica.",
		[], 0, "lab", "res://assets/textures/portraits/portrait_clara.jpg", false,
		Color(0.78, 0.60, 0.48), Color(0.22, 0.14, 0.10), Color(0.28, 0.42, 0.30), Color(0.68, 0.88, 0.38),
		false, false, false
	))

	# 16. Oficial de Segurança (risco de espião/autoritarismo)
	var viktor_spy: bool = rng.randf() < 0.55
	list.append(_make(
		"viktor", "Viktor Salles", 44, "Oficial de Segurança", "citizen",
		"Partido Central", "VÁLIDO", 0.2,
		"Quando o pânico bater no escuro, você vai agradecer por ter alguém armado ao seu lado.",
		"Recebo ordens diretas... quero dizer, do comando da Arca, naturalmente.",
		"DOSSIÊ: Histórico militar lacrado." + (" Forte suspeita de espionagem paramilitar." if viktor_spy else " Veterano disciplinado e inflexível."),
		["spy"] if viktor_spy else [], 0, "reactor", "res://assets/textures/portraits/portrait_artur.jpg", false,
		Color(0.80, 0.66, 0.54), Color(0.20, 0.20, 0.22), Color(0.22, 0.26, 0.22), Color(0.74, 0.22, 0.22),
		false, true, false
	))

	# 17. Professora e Conselheira
	list.append(_make(
		"marta", "Dona Marta", 63, "Professora e Historiadora", "artist",
		"Independente", "VÁLIDO", 1.0,
		"Já vivi o bastante, mas alguém precisa acalmar os jovens e guardar a memória do que fomos.",
		"Meu contador subiu um pouco na fila lá fora, mas não estou doente. Posso organizar a convivência.",
		"DOSSIÊ: Sem antecedentes. Eleva moral coletiva e reduz conflitos entre facções.",
		["inspiring"], 0, "cafeteria", "res://assets/textures/portraits/portrait_helena.jpg", false,
		Color(0.76, 0.58, 0.46), Color(0.78, 0.78, 0.80), Color(0.38, 0.44, 0.34), Color(0.90, 0.78, 0.40),
		true, false, false
	))

	# 18. Química Farmacêutica (pode estar exposta!)
	var elena_rad: bool = rng.randf() < 0.45
	list.append(_make(
		"elena_q", "Dra. Lívia Costa", 39, "Química Farmacêutica", "biologist",
		"Tecnocratas", "VÁLIDO", 3.4 if elena_rad else 0.4,
		"Sei sintetizar iodeto de potássio e filtros químicos de emergência. Me deixe entrar!",
		"Corri três quilômetros debaixo da nuvem de poeira com os reagentes...",
		"DOSSIÊ: Competência técnica impecável." + (" ALERTA: Passou por zona de queda de cinzas!" if elena_rad else " Sem exposição registrada."),
		["contaminated"] if elena_rad else [], 0, "lab", "res://assets/textures/portraits/portrait_beatriz.jpg", false,
		Color(0.84, 0.72, 0.62), Color(0.18, 0.14, 0.14), Color(0.74, 0.78, 0.80), Color(0.42, 0.84, 0.74),
		true, false, false
	))

	# 19. Juiz Corregedor (suborno + tensão política)
	list.append(_make(
		"osvaldo", "Juiz Osvaldo Nery", 55, "Corregedor Federal", "politician",
		"Partido Central", "VÁLIDO", 0.2,
		"Tenho autorização para liberar reservas seladas do depósito vizinho (+20 Suprimentos). Abra a porta.",
		"Sem leis rígidas e tribunal, essa Arca vira selvageria em trinta dias.",
		"DOSSIÊ: Garante +20 Suprimentos no acesso, mas tende a exigir privilégios e leis duras.",
		["corrupt"], 20, "cafeteria", "res://assets/textures/portraits/portrait_artur.jpg", false,
		Color(0.82, 0.66, 0.54), Color(0.60, 0.62, 0.64), Color(0.18, 0.18, 0.22), Color(0.84, 0.66, 0.24),
		true, false, false
	))

	# 20. Operador de Usina (especialista nuclear reserva)
	list.append(_make(
		"rafael", "Rafael Moura", 41, "Engenheiro Nuclear", "nuclear_scientist",
		"Independente", "SELO VENCIDO", 0.9,
		"Meu passe venceu ontem porque fiquei desligando a usina da cidade para não explodir antes da hora!",
		"Olha minhas mãos, ainda estou de uniforme de turno. Deixe-me cuidar do seu reator.",
		"DOSSIÊ: Confirmado no último turno da Usina Central. Baixa exposição residual, alta competência.",
		[], 0, "reactor", "res://assets/textures/portraits/portrait_lucas.jpg", false,
		Color(0.76, 0.58, 0.46), Color(0.20, 0.16, 0.12), Color(0.32, 0.38, 0.46), Color(0.95, 0.76, 0.22),
		false, true, false
	))

	return list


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
	p_portrait: String, p_is_pair: bool,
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
	r.portrait_path = p_portrait
	r.is_pair = p_is_pair
	r.skin_color = p_skin
	r.hair_color = p_hair
	r.suit_color = p_suit
	r.accent_color = p_accent
	r.has_glasses = p_glasses
	r.has_hat = p_hat
	r.has_guitar = p_guitar
	return r
