extends SceneTree

var failures := 0
const Art = preload("res://scripts/map_visuals.gd")

func check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var setup = preload("res://battle_setup.tscn").instantiate()
	root.add_child(setup)
	await process_frame
	setup.launch_hunt.pressed.emit()
	await process_frame
	var ui = setup.active_battle
	var run = ui.run
	check(ui.hunt_mode and run.actions_left == 4 and run.dice_rolled, "four free steps")
	check(run.hunters == ["B4", "B4"] and run.patrol_node.is_empty(), "only two hunters")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://test-output/hunt.png")
	for id in ["C4", "D4", "D3", "E3"]:
		ui._handle_node_clicked(id)
	check(run.position == "E3" and run.actions_left == 0 and not run.in_battle, "head start")
	check(run.hidden_turns == 2 and run.pursuit_target(0) == "D3" and run.pursuit_target(1) == "H6", "cover vs flank")
	check(run.pursuit_path(0).back() == "D3" and run.pursuit_path(1).size() == 5, "route stops at tree or four steps")
	check(ui.hunt_intents[0].text.contains("不会相遇"), "ending beyond the trace avoids contact")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://test-output/hunt-cover.png")
	ui._on_end_turn_pressed()
	check(run.turn == 2 and run.hunters[0] != "B4" and run.hunters[1] != "B4", "both moved")
	run.hunters.assign(["D3", ""])
	ui._on_end_turn_pressed()
	check(not run.in_battle and run.hunters[0] == "D3" and run.hidden_turns == 0, "second search holds at last trace")
	check(run.pursuit_target(0) == "E3" and run.pursuit_hint(0).contains("100%"), "target reacquired")
	ui._on_end_turn_pressed()
	check(run.in_battle and run.opponent == 0, "contact after cover")
	ui._start_new_run()
	run = ui.run
	for id in ["C4", "D4", "D3"]:
		ui._handle_node_clicked(id)
	run.hunters.assign(["D4", ""])
	ui._on_end_turn_pressed()
	check(run.in_battle and run.hidden_turns == 1, "same cell still fights while hidden")
	ui._start_new_run()
	run = ui.run
	run.position = "H6"
	run.hunters.assign(["", "D6"])
	check(run.pursuit_hint(1).contains("25%"), "four steps requires a four")
	run.position = "F6"
	check(run.pursuit_path(1).back() == "F6" and run.pursuit_hint(1).contains("75%"), "intercept on the way to ambush")
	run.hunters[1] = "G6"
	run.position = "G5"
	run.end_turn()
	check(not run.flanking and run.hunters[1] == "H6" and run.pursuit_target(1) == "G5", "flank converts to pursuit")
	ui._start_new_run()
	run = ui.run
	ui._handle_node_clicked("C4")
	ui._on_end_turn_pressed()
	check(ui.battle != null and run.opponent == 0 and ui.battle.encounter == 6, "hunter starts battle")
	check(ui.battle.stage.light_mode == Art.Light.MOON and ui.battle.hand_view.light_mode == Art.Light.MOON, "moonlit hunt")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://test-output/hunt-battle.png")
	var rules = ui.battle.battle
	check(rules.heroes.size() == 3 and rules.enemies.size() == 2, "real battle roster")
	# Reproduce a full encounter, including resolution of each planned round.
	rules.start(50021, 6, false, false, run.lineup, run.deck, false, run.relics, run.items, rules.evolution_config)
	rules.cost = run.carried_cost
	for round_index in 40:
		ui.battle._auto_plan()
		var events = rules.lock_and_resolve()
		check(not events.is_empty(), "real action resolution")
		if not rules.outcome.is_empty():
			break
		rules.next_round()
	check(rules.outcome == "victory", "full hunter battle")
	ui._return_from_battle()
	check(run.hunters[0].is_empty() and run.carried_cost == rules.cost + 6, "retire and reward")
	ui._start_new_run()
	run = ui.run
	run.turn = 2
	run.position = "H6"
	run.reveal()
	run.hunters.assign(["I6", "I6"])
	ui._handle_node_clicked("I6")
	for i in 2:
		check(not run.finished and run.opponent == i and ui.battle != null, "exit guarded")
		ui.battle.battle.outcome = "victory"
		ui._return_from_battle()
	check(run.finished and run.won_expedition and ui.victory_view != null, "exit after double contact")
	ui._start_new_run()
	run = ui.run
	ui._on_end_turn_pressed()
	ui.battle.battle.outcome = "defeat"
	ui._return_from_battle()
	check(run.finished and not run.won_expedition and not run.end_turn(), "loss ends hunt")
	ui._start_new_run()
	check(ui.run.actions_left == 4 and ui.run.hunters.size() == 2, "retry")
	ui.exploration_finished.emit()
	setup.launch_explore.pressed.emit()
	check(not setup.active_battle.hunt_mode and not setup.active_battle.run.dice_rolled, "normal expedition unchanged")
	check(setup.active_battle.terrain_rect.material == null, "no moon filter in normal expedition")
	setup.active_battle.exploration_finished.emit()
	setup.enemy_picker.selected = 5
	setup.launch.pressed.emit()
	var skirmish = setup.active_battle
	check(skirmish.stage.light_mode == Art.Light.EMBER and skirmish.hand_view.light_mode == Art.Light.EMBER, "ember boss")
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://test-output/hunt-boss.png")
	skirmish.encounter = 0
	skirmish.new_battle()
	check(skirmish.stage.light_mode == Art.Light.DAY and skirmish.hand_view.cards[0].light_mode == Art.Light.DAY, "restore daylight")
	setup.queue_free()
	await process_frame
	print("HUNT failures=", failures)
	quit(int(failures > 0))
