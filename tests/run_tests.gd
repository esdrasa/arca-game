extends Node

## Suite de Testes Automatizados + Simulação Monte Carlo de Balanceamento (A Arca v1.1)
## Executar via CLI: Godot_v4.8 --headless --path . res://tests/test_runner.tscn

var _passed: int = 0
var _failed: int = 0


func _ready() -> void:
	print("=== A ARCA — SUITE DE TESTES AUTOMATIZADOS ===")
	_test_candidates_factory_invariants()
	_test_reproducible_seed()
	_test_all_six_endings()
	_test_all_defeat_conditions()
	_test_phase2_dynamic_event_pool()
	_test_save_manager_roundtrip()
	_run_monte_carlo_balance(500)

	print("=== RESULTADO: %d PASSOU | %d FALHOU ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		printerr("[FAIL] %s" % msg)


func _test_candidates_factory_invariants() -> void:
	for run_i in range(15):
		var stops := CandidatesFactory.create_station_stops(100000 + run_i * 77)
		_assert(stops.size() == GameState.TOTAL_STATIONS, "Total de estações deve ser %d (veio %d)" % [GameState.TOTAL_STATIONS, stops.size()])

		var family_count: int = 0
		var marrow_donors: int = 0
		var has_maniac_early: bool = false
		var has_dog_early: bool = false
		var has_rat_early: bool = false

		for st_idx in range(stops.size()):
			var st: Dictionary = stops[st_idx]
			var ppl: Array = st["people"]
			_assert(ppl.size() == 1, "Estação %d deve ter exatamente 1 passageiro" % (st_idx + 1))
			var r: ResidentData = ppl[0] as ResidentData
			if r.is_pair or r.id == "marcos_sofia":
				family_count += 1
			if r.has_trait("bone_marrow_match"):
				marrow_donors += 1

			var thr: String = String(st.get("rush_threat", ""))
			if st_idx == 0:
				_assert(thr == "", "Estação 1 nunca deve ter invasão letal (onboarding protegido)")
			if st_idx < 12:
				if thr == "maniac":
					has_maniac_early = true
				elif thr == "rad_dog":
					has_dog_early = true
				elif thr == "rad_rat":
					has_rat_early = true

		_assert(family_count == 1, "Família com criança deve aparecer exatamente 1 vez (veio %d)" % family_count)
		_assert(marrow_donors >= 1, "Deve haver doadores de medula compatíveis na fila")
		_assert(has_maniac_early and has_dog_early and has_rat_early, "Primeiras 12 estações devem conter Maníaco, Cachorro e Rato")


func _test_reproducible_seed() -> void:
	var s1 := CandidatesFactory.create_station_stops(424242)
	var s2 := CandidatesFactory.create_station_stops(424242)
	var same_all: bool = true
	for i in range(s1.size()):
		var r1: ResidentData = (s1[i]["people"] as Array)[0]
		var r2: ResidentData = (s2[i]["people"] as Array)[0]
		if r1.id != r2.id or String(s1[i]["rush_threat"]) != String(s2[i]["rush_threat"]):
			same_all = false
			break
	_assert(same_all, "Mesma seed deve gerar exatamente a mesma fila e ameaças")


func _seed_alive_crew(n: int) -> void:
	GameState.reset_run(123456)
	var pool := CandidatesFactory.create_mvp_candidates(123456)
	for i in range(mini(n, pool.size())):
		var r: ResidentData = pool[i]
		r.hidden_traits.clear()
		r.alive = true
		GameState.approved_residents.append(r)


func _test_all_six_endings() -> void:
	# 1) Final secreto: cura milagrosa
	_seed_alive_crew(5)
	GameState.approved_residents[0].hidden_traits.append("terminal_illness")
	GameState.child_cured = true
	_assert(String(GameState.evaluate_ending()["id"]) == Tags.ENDING_MIRACLE_CURE, "Deve retornar final miracle_cure")

	# 2) Radioativo condenado (>= 55%)
	_seed_alive_crew(6)
	GameState.internal_contamination = 58
	_assert(String(GameState.evaluate_ending()["id"]) == Tags.ENDING_RADIOACTIVE, "Deve retornar final radioactive_doomed com rad>=55")

	# 2b) Radiação moderada (45%) NÃO deve esmagar paz democrática!
	_seed_alive_crew(6)
	GameState.internal_contamination = 45
	GameState.peace_charter = true
	_assert(String(GameState.evaluate_ending()["id"]) == Tags.ENDING_PEACE, "Rad 45% não deve esmagar peace_charter")

	# 3) Poucos sobreviventes (<= 3)
	_seed_alive_crew(3)
	_assert(String(GameState.evaluate_ending()["id"]) == Tags.ENDING_SOLITARY, "Deve retornar final solitary_chaos com <= 3 vivos")

	# 4) Paz Tecnocrática
	_seed_alive_crew(6)
	GameState.technocrat_pact = true
	_assert(String(GameState.evaluate_ending()["id"]) == Tags.ENDING_TECHNOCRAT, "Deve retornar final technocratic_despot")

	# 5) Novo Amanhecer (Paz Frágil)
	_seed_alive_crew(6)
	GameState.peace_charter = true
	_assert(String(GameState.evaluate_ending()["id"]) == Tags.ENDING_PEACE, "Deve retornar final fragile_peace")

	# 6) Sobreviventes das Cinzas (neutro)
	_seed_alive_crew(5)
	GameState.democratic_score = 1
	GameState.authoritarian_score = 1
	GameState.morale = 40
	_assert(String(GameState.evaluate_ending()["id"]) == Tags.ENDING_ASH, "Deve retornar final ash_survivors")


func _test_all_defeat_conditions() -> void:
	for kind in ["rad_dog", "rad_rat", "maniac"]:
		GameState.reset_run(111111)
		GameState.phase1_breach_defeat = kind
		var d := GameState.evaluate_defeat()
		_assert(String(d["title"]) != "", "Derrota de invasão %s deve ter título" % kind)

	_seed_alive_crew(4)
	GameState.power = 0
	_assert(GameState.is_ark_collapsed(), "Energia 0 deve colapsar a Arca")

	_seed_alive_crew(4)
	GameState.supplies = 0
	_assert(GameState.is_ark_collapsed(), "Suprimentos 0 deve colapsar a Arca")

	_seed_alive_crew(4)
	GameState.internal_contamination = 100
	_assert(GameState.is_ark_collapsed(), "Radiação 100% deve colapsar a Arca")

	_seed_alive_crew(4)
	GameState.haunting_defeat = true
	_assert(GameState.is_ark_collapsed() and String(GameState.evaluate_defeat()["kind"]) == "haunting", "Assombração deve gerar derrota haunting")


func _test_phase2_dynamic_event_pool() -> void:
	var seen_across_runs: Dictionary = {}
	var valid_mgs: Array[String] = ["", "wires", "distributor", "reactor_seq", "valves", "decon_scan", "signal_tune"]
	var mg_counts: Dictionary = {}

	for run_i in range(20):
		_seed_alive_crew(7)
		GameState.run_seed = 500000 + run_i * 1337
		var seen_this_run: Array[String] = []
		for cyc in range(1, GameState.TOTAL_CYCLES + 1):
			GameState.current_cycle = cyc
			var ev := EventsFactory.get_event_for_cycle(cyc)
			_assert(ev != null and ev.id != "", "Ciclo %d deve gerar evento válido" % cyc)
			_assert(not seen_this_run.has(ev.id), "Evento %s não deve se repetir na mesma partida" % ev.id)
			_assert(valid_mgs.has(ev.minigame_type), "Mini-game '%s' inválido no evento %s" % [ev.minigame_type, ev.id])
			seen_this_run.append(ev.id)
			GameState.triggered_event_ids.append(ev.id)
			seen_across_runs[ev.id] = true
			if ev.minigame_type != "":
				mg_counts[ev.minigame_type] = int(mg_counts.get(ev.minigame_type, 0)) + 1

	_assert(seen_across_runs.size() >= 14, "Pool dinâmico deve gerar >= 14 eventos únicos ao longo de 20 partidas (gerou %d)" % seen_across_runs.size())
	_assert(mg_counts.has("decon_scan") and mg_counts.has("signal_tune"), "Novos mini-games decon_scan e signal_tune devem aparecer nos eventos")
	print("[INFO] Eventos distintos vistos em 20 runs: %d | Mini-games: %s" % [seen_across_runs.size(), str(mg_counts)])


func _test_save_manager_roundtrip() -> void:
	var prev_vol: float = SaveManager.volume_percent
	SaveManager.set_volume(75.0)
	SaveManager.load_all()
	_assert(is_equal_approx(SaveManager.volume_percent, 75.0), "SaveManager deve persistir e recarregar volume")
	SaveManager.set_volume(prev_vol)


func _run_monte_carlo_balance(iterations: int) -> void:
	var endings_dist: Dictionary = {}
	var defeats_n: int = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261231

	for i in range(iterations):
		GameState.reset_run(300000 + i)
		var stops := CandidatesFactory.create_station_stops(GameState.run_seed)
		# Simula jogador embarcando 6 a 8 sobreviventes (filtrando parte dos suspeitos)
		for st: Dictionary in stops:
			if GameState.approved_residents.size() >= GameState.MAX_ARK_SLOTS:
				break
			var r: ResidentData = (st["people"] as Array)[0]
			var accept: bool = true
			if r.has_trait("contaminated") or r.has_trait("spy"):
				accept = rng.randf() < 0.25
			else:
				accept = rng.randf() < 0.55
			if accept:
				GameState.approve_resident(r)
			else:
				GameState.reject_resident(r)

		if GameState.approved_residents.is_empty():
			defeats_n += 1
			continue

		var collapsed: bool = false
		for cyc in range(1, GameState.TOTAL_CYCLES + 1):
			GameState.current_cycle = cyc
			var ev := EventsFactory.get_event_for_cycle(cyc)
			GameState.triggered_event_ids.append(ev.id)
			var opt: Dictionary = {}
			if ev.minigame_type != "" and rng.randf() < 0.72:
				var has_spec: bool = false
				for t: String in ev.minigame_specialist_tags:
					if GameState.has_profession(t):
						has_spec = true
						break
				var win_prob: float = 0.80 if has_spec else 0.45
				opt = ev.minigame_success if rng.randf() < win_prob else ev.minigame_fail
			elif not ev.options.is_empty():
				opt = ev.options[rng.randi_range(0, ev.options.size() - 1)]

			GameState.apply_delta(
				int(opt.get("delta_power", 0)),
				int(opt.get("delta_supplies", 0)),
				int(opt.get("delta_morale", 0)),
				int(opt.get("delta_politics", 0)),
				int(opt.get("delta_contamination", 0))
			)
			GameState.authoritarian_score += int(opt.get("auth_delta", 0))
			GameState.democratic_score += int(opt.get("demo_delta", 0))
			GameState.despot_influence = maxi(GameState.despot_influence + int(opt.get("despot_delta", 0)), 0)
			if bool(opt.get("sets_technocrat_pact", false)):
				GameState.technocrat_pact = true
				GameState.peace_charter = false
			if bool(opt.get("sets_peace_charter", false)):
				GameState.peace_charter = true
				GameState.technocrat_pact = false
			if bool(opt.get("cures_child", false)):
				GameState.child_cured = true
			if not (opt.get("kills_specialist_tags", []) as Array).is_empty():
				var tags_typed: Array[String] = []
				for tk in (opt.get("kills_specialist_tags", []) as Array):
					tags_typed.append(String(tk))
				GameState.kill_specialist_by_tags(tags_typed, ev.title)
			elif bool(opt.get("kills_in_room", false)):
				GameState.kill_resident_in_room(ev.room_id, ev.title)
			GameState.apply_cycle_upkeep()
			if GameState.is_ark_collapsed():
				collapsed = true
				defeats_n += 1
				break

		if not collapsed:
			var eid: String = String(GameState.evaluate_ending()["id"])
			endings_dist[eid] = int(endings_dist.get(eid, 0)) + 1

	print("[BALANCE %d runs] Derrotas: %d (%.1f%%) | Finais: %s" % [
		iterations, defeats_n, (float(defeats_n) / float(iterations)) * 100.0, str(endings_dist)
	])
	_assert(endings_dist.size() >= 4, "Simulação deve alcançar pelo menos 4 finais distintos (alcançou %d)" % endings_dist.size())
