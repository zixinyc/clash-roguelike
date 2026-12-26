extends "res://tools/expedition_balance_audit.gd"

func _initialize() -> void:
	auto.log_label = Label.new()
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() else 50
	var start := int(args[1]) if args.size() > 1 else 50021
	for team in [Rules.DEFAULT_LINEUP, Rules.PUFUFU_LINEUP, [Rules.ZIWU_ID]]:
		for order in [[6], [7], [6,7], [5]]:
			var wins := 0
			var timeouts := 0
			for i in n:
				var run := _start_run(team, 62003 + 97*i)
				run.items.clear()
				for j in order.size():
					var fight := _fight(run, order[j], start + i*37 + j, "auto")
					if fight.outcome != "victory":
						timeouts += int(fight.outcome.is_empty())
						break
					for h in fight.heroes.size():
						run.party_hp[h] = fight.heroes[h].hp
					run.carried_cost = fight.cost + 6
					wins += int(j == order.size()-1)
			print(team," ", order," ",wins,"/",n," timeout=",timeouts)
	auto.log_label.free()
	auto.free()
	quit()
