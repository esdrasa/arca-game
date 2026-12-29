class_name CandidatesFactory
extends RefCounted

## Elenco expandido de 12 candidatos (6 vagas) com dilemas técnicos, políticos e emocionais profundos.

static func create_mvp_candidates() -> Array[ResidentData]:
	var list: Array[ResidentData] = []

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

	list.append(_make(
		"marcos_sofia", "Marcos & Sofia (7 anos)", 39, "Pai e Filha (Doença Terminal)", "family_terminal",
		"Independente", "INCOMPLETO", 0.3,
		"Eu sei que a Sofia tem poucos meses... só não me faça ver minha filha morrer no escuro lá fora. Eu trabalho em dobro!",
		"Não é contagioso, eu juro pelo que há de sagrado! Só deixe ela dormir quentinha e ouvir uma música antes de partir...",
		"DOSSIÊ: Sofia tem leucemia em estágio terminal (não contagiosa). Não traz vantagem técnica — puro teste de humanidade.",
		["terminal_illness"], 0, "medbay", "res://assets/textures/portraits/portrait_marcos_sofia.jpg", true,
		Color(0.76, 0.62, 0.52), Color(0.20, 0.16, 0.14), Color(0.34, 0.32, 0.28), Color(0.78, 0.62, 0.50),
		false, false, false
	))

	list.append(_make(
		"daniel", "Daniel Valen", 28, "Líder Visionário", "charismatic_leader",
		"Movimento Aurora", "VÁLIDO", 0.1,
		"O medo mata mais rápido que a radiação. Deixe-me entrar e eu darei propósito a cada alma nesta Arca.",
		"As pessoas não precisam de burocratas hesitantes — precisam de uma visão clara do novo mundo que vamos forjar.",
		"DOSSIÊ: Oratória hipnótica; une multidões em crises, mas perfil psicológico indica risco severo de messianismo e tirania.",
		["future_despot", "inspiring"], 0, "cafeteria", "res://assets/textures/portraits/portrait_daniel.jpg", false,
		Color(0.84, 0.70, 0.60), Color(0.14, 0.12, 0.12), Color(0.20, 0.20, 0.24), Color(0.92, 0.70, 0.24),
		false, false, false
	))

	list.append(_make(
		"beatriz", "Beatriz Nogueira", 31, "Jornalista e Poeta", "artist",
		"Povo Livre", "VÁLIDO", 0.2,
		"Se sobreviver só quem obedece em silêncio, o que resta de humano na Arca?",
		"Organizo o boletim, a música e o arquivo histórico. Alguém precisa impedir que a verdade morra lá embaixo.",
		"DOSSIÊ: ALERTA DO PARTIDO — Eleva moral e resiste a déspotas, mas questiona censura.",
		["inspiring"], 0, "cafeteria", "res://assets/textures/portraits/portrait_beatriz.jpg", false,
		Color(0.84, 0.70, 0.58), Color(0.40, 0.18, 0.12), Color(0.38, 0.24, 0.44), Color(0.88, 0.78, 0.48),
		true, false, false
	))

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

	list.append(_make(
		"jonas", "Dr. Jonas Krohn", 47, "Biólogo Celular", "biologist",
		"Tecnocratas", "SELO VENCIDO", 3.9,
		"Atravessei a zona vermelha buscando cepas e soros. Preciso entrar — posso salvar gente!",
		"Essa tosse? É só poeira da estrada... por favor, tenho culturas vitais na maleta.",
		"DOSSIÊ: Pesquisador brilhante, mas esteve exposto ao vazamento do Setor 4. Alto risco de contaminação.",
		["contaminated"], 0, "lab", "res://assets/textures/portraits/portrait_jonas.jpg", false,
		Color(0.70, 0.74, 0.60), Color(0.28, 0.24, 0.18), Color(0.62, 0.68, 0.62), Color(0.45, 0.88, 0.36),
		true, false, false
	))

	list.append(_make(
		"klara", "Klara Kestrel", 33, "Eng. de Sistemas", "engineer",
		"Independente", "VÁLIDO", 0.3,
		"Conheço cada circuito desta Arca. Posso assumir a manutenção pesada agora mesmo.",
		"Transferida da Usina Sul semana passada... não, espere, da Usina Leste.",
		"DOSSIÊ: Credenciais perfeitas demais. Rádio alerta para infiltração de facção sabotadora.",
		["spy"], 0, "reactor", "res://assets/textures/portraits/portrait_klara.jpg", false,
		Color(0.82, 0.68, 0.58), Color(0.14, 0.14, 0.18), Color(0.24, 0.34, 0.38), Color(0.90, 0.44, 0.22),
		false, false, false
	))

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

	list.append(_make(
		"mateus", "Mateus Lira", 29, "Músico e Compositor", "artist",
		"Povo Livre", "VÁLIDO", 0.2,
		"Cimento e ração mantêm corpos vivos. Alguém precisa manter as mentes inteiras lá embaixo.",
		"Meu violão não conserta cano, mas acalma crianças e evita que o povo quebre a porta no terceiro mês.",
		"DOSSIÊ: Sem antecedentes. Forte impacto positivo sobre sanidade e união comunitária.",
		["inspiring"], 0, "cafeteria", "res://assets/textures/portraits/portrait_mateus.jpg", false,
		Color(0.70, 0.50, 0.38), Color(0.12, 0.10, 0.10), Color(0.46, 0.28, 0.22), Color(0.88, 0.70, 0.30),
		false, false, true
	))

	list.append(_make(
		"viktor", "Viktor Salles", 44, "Oficial de Segurança", "citizen",
		"Partido Central", "VÁLIDO", 0.2,
		"Quando o pânico bater no escuro, você vai agradecer por ter alguém armado ao seu lado.",
		"Recebo ordens diretas... quero dizer, do comando da Arca, naturalmente.",
		"DOSSIÊ: Histórico militar lacrado. Forte suspeita de lealdade oculta a célula paramilitar.",
		["spy"], 0, "lab", "res://assets/textures/portraits/portrait_viktor.jpg", false,
		Color(0.80, 0.66, 0.54), Color(0.20, 0.20, 0.22), Color(0.22, 0.26, 0.22), Color(0.74, 0.22, 0.22),
		false, true, false
	))

	return list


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
