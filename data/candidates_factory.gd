class_name CandidatesFactory
extends RefCounted

## Gera o elenco inicial de 10 candidatos para o MVP (5 vagas na Arca).

static func create_mvp_candidates() -> Array[ResidentData]:
	var list: Array[ResidentData] = []

	list.append(_make(
		"helena", "Dra. Helena Vance", 42, "Física Nuclear", "nuclear_scientist",
		"Tecnocratas", "VÁLIDO", 0.4,
		"Sem alguém que entenda do núcleo, esse bunker não aguenta dois invernos.",
		"Sim, critiquei o Ministro na TV. Vai deixar o reator explodir por orgulho político?",
		"DOSSIÊ: Brilhante no projeto do reator, mas fichada por oposição ao Partido Central.",
		[], 0, "reactor",
		Color(0.90, 0.74, 0.62), Color(0.28, 0.16, 0.12), Color(0.84, 0.87, 0.90), Color(0.25, 0.78, 0.85),
		true, false, false
	))

	list.append(_make(
		"mateus", "Mateus Lira", 29, "Músico e Compositor", "artist",
		"Povo Livre", "VÁLIDO", 0.2,
		"Cimento e ração mantêm corpos vivos. Alguém precisa manter as mentes inteiras.",
		"Meu violão não conserta cano, mas evita que o povo quebre a porta no terceiro mês.",
		"DOSSIÊ: Sem antecedentes criminais. Popular em abrigos comunitários.",
		["inspiring"], 0, "cafeteria",
		Color(0.72, 0.50, 0.36), Color(0.12, 0.10, 0.10), Color(0.58, 0.32, 0.26), Color(0.92, 0.74, 0.30),
		false, false, true
	))

	list.append(_make(
		"artur", "Sen. Artur Braga", 58, "Senador Federal", "politician",
		"Partido Central", "VÁLIDO", 0.1,
		"Assine logo. Meu comboio traz caixas extras de ração para a sua Arca.",
		"Você sabe o que acontece com inspetores que barram membros do Conselho?",
		"DOSSIÊ: Influente e corrupto. Garante +25 Suprimentos, mas gera revolta interna.",
		["corrupt"], 25, "cafeteria",
		Color(0.88, 0.72, 0.58), Color(0.72, 0.74, 0.76), Color(0.22, 0.24, 0.34), Color(0.86, 0.25, 0.28),
		true, true, false
	))

	list.append(_make(
		"jonas", "Dr. Jonas Krohn", 47, "Biólogo Celular", "biologist",
		"Tecnocratas", "SELO VENCIDO", 3.9,
		"Passei pela zona de alerta buscando soros. Preciso entrar — posso salvar gente!",
		"Tosse? É só poeira da estrada... por favor, tenho cepas vitais na maleta.",
		"DOSSIÊ: Pesquisador de ponta, mas esteve perto do vazamento do Setor 4.",
		["contaminated"], 0, "lab",
		Color(0.76, 0.78, 0.64), Color(0.32, 0.28, 0.20), Color(0.78, 0.85, 0.78), Color(0.45, 0.90, 0.38),
		true, false, false
	))

	list.append(_make(
		"sofia", "Sofia Kestrel", 33, "Eng. de Sistemas", "engineer",
		"Independente", "VÁLIDO", 0.3,
		"Conheço cada circuito dessa Arca. Posso assumir a manutenção imediatamente.",
		"Transferida da Usina Sul semana passada... não, espere, da Usina Leste.",
		"DOSSIÊ: Credenciais perfeitas demais. Rádio aponta infiltração de facção externa.",
		["spy"], 0, "reactor",
		Color(0.86, 0.70, 0.58), Color(0.14, 0.14, 0.20), Color(0.26, 0.38, 0.44), Color(0.95, 0.48, 0.24),
		false, false, false
	))

	list.append(_make(
		"clara", "Dra. Clara Mendes", 36, "Médica de Campo", "medic",
		"Independente", "RASURADO", 0.5,
		"O selo borrou na chuva enquanto eu tirava feridos do hospital. Me deixe ajudar!",
		"Confira meu registro no conselho médico. Cada minuto aqui fora custa vidas.",
		"DOSSIÊ: Registro médico confirmado. Alta resistência a crises sanitárias.",
		[], 0, "medbay",
		Color(0.82, 0.64, 0.50), Color(0.24, 0.14, 0.10), Color(0.90, 0.92, 0.94), Color(0.90, 0.24, 0.28),
		false, false, false
	))

	list.append(_make(
		"lucas", "Lucas Ferraz", 38, "Técnico de Reator", "engineer",
		"Povo Livre", "VÁLIDO", 0.6,
		"Trabalhei dez anos em turbinas de emergência. Sem frescura, só trabalho.",
		"Não entendo de política, chefe. Se a luz apagar lá dentro, eu faço voltar.",
		"DOSSIÊ: Operário sindicalizado. Confiável em manutenção pesada.",
		[], 0, "reactor",
		Color(0.78, 0.58, 0.44), Color(0.18, 0.14, 0.10), Color(0.32, 0.42, 0.62), Color(0.92, 0.78, 0.22),
		false, true, false
	))

	list.append(_make(
		"beatriz", "Beatriz Nogueira", 31, "Jornalista e Poeta", "artist",
		"Povo Livre", "VÁLIDO", 0.2,
		"Se sobreviver só quem obedece calado, o que sobra da humanidade?",
		"Escrevo o boletim interno, organizo debates... o povo precisa confiar em alguém.",
		"DOSSIÊ: ALERTA DO PARTIDO — Voz influente; eleva moral, mas questiona censura.",
		["inspiring"], 0, "cafeteria",
		Color(0.88, 0.72, 0.60), Color(0.45, 0.18, 0.12), Color(0.44, 0.28, 0.52), Color(0.92, 0.82, 0.52),
		true, false, false
	))

	list.append(_make(
		"viktor", "Viktor Salles", 44, "Oficial de Segurança", "citizen",
		"Partido Central", "VÁLIDO", 0.2,
		"Vai precisar de pulso firme quando o medo bater. Eu garanto ordem lá dentro.",
		"Recebo ordens diretas... quer dizer, do comando da Arca, claro.",
		"DOSSIÊ: Histórico lacrado. Suspeita de lealdade dupla a grupo paramilitar.",
		["spy"], 0, "lab",
		Color(0.84, 0.68, 0.56), Color(0.22, 0.22, 0.24), Color(0.24, 0.28, 0.24), Color(0.76, 0.24, 0.24),
		false, true, false
	))

	list.append(_make(
		"marta", "Dona Marta", 63, "Professora", "artist",
		"Independente", "VÁLIDO", 1.1,
		"Já vivi o bastante, mas alguém precisa ensinar as crianças e acalmar os jovens.",
		"Meu contador subiu um pouco na fila, mas estou bem. Posso organizar a cozinha.",
		"DOSSIÊ: Leve exposição ambiental não contagiosa. Forte efeito estabilizador.",
		["inspiring"], 0, "medbay",
		Color(0.76, 0.58, 0.46), Color(0.80, 0.80, 0.82), Color(0.42, 0.52, 0.38), Color(0.92, 0.82, 0.42),
		true, false, false
	))

	return list


static func _make(
	p_id: String, p_name: String, p_age: int, p_prof: String, p_tag: String,
	p_faction: String, p_doc: String, p_rad: float, p_quote: String,
	p_interrogate: String, p_dossier: String, p_traits: Array, p_bribe: int, p_room: String,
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
	r.skin_color = p_skin
	r.hair_color = p_hair
	r.suit_color = p_suit
	r.accent_color = p_accent
	r.has_glasses = p_glasses
	r.has_hat = p_hat
	r.has_guitar = p_guitar
	return r
