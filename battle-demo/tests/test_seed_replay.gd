extends SceneTree

func _initialize() -> void:
	_run.call_deferred()

func _trace(code: String, noise: int) -> Array:
	var setup = preload("res://battle_setup.tscn").instantiate()
	root.add_child(setup)
	setup.seed_code_input.text = code
	setup._start_seeded_exploration()
	var ui = setup.active_battle
	var run = ui.run
	var trace := []
	for floor_index in 5:
		for j in noise:
			randi()
		var layout := []
		for node in run.map.nodes.values():
			layout.append([node.id, node.kind, node.name])
		trace.append([run.floor_level, run.map.seed_value, layout, run.roll_action_dice()])
		run.items.append("gambler_die")
		ui._use_item_in_exploration("gambler_die", run.items.size() - 1)
		trace.append(run.journal.back().message)
		if floor_index < 4:
			run.floor_cleared = true
			ui.selected_enemy_modifier = "fortified"
			ui._on_advance_next_floor_pressed()
	run.items.append("gambler_die")
	run.in_battle = true
	ui._start_battle(0)
	var rules = ui.battle.battle
	trace.append([rules.hand.duplicate(), rules.enemy_slots.duplicate(true), rules.use_item("gambler_die")])
	ui.battle._auto_plan()
	trace.append(rules.lock_and_resolve())
	setup.free()
	return trace

func _run() -> void:
	var first := _trace("forest-42", 0)
	var replay := _trace("forest-42", 41)
	var other := _trace("forest-43", 0)
	var ok: bool = first == replay and first[8][0] == 5 and first[2][2] != other[2][2]
	print("SEED_REPLAY same=", first == replay, " floor=", first[8][0], " different_layout=", first[2][2] != other[2][2])
	quit(0 if ok else 1)
