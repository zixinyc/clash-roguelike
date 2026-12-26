extends "res://scripts/forest_run.gd"

const NAMES := ["追击者", "截击者"]
const GROUPS := [6, 7]
const AMBUSH := "H6"
const EARLY_HIDEOUT := "D3"
var hunters: Array[String] = []
var hunter_rng := RandomNumberGenerator.new()
var opponent := -1
var flanking := true
var landing_pending := false
var last_trace := ""

func begin_hunt(seed_value: int) -> void:
	hunters.assign([map.start_id, map.start_id])
	hunter_rng.seed = seed_value ^ 0x48554E54
	patrol_node = ""
	patrol_route.clear()
	var hollow = map.get_node(EARLY_HIDEOUT)
	hollow.kind = ForestMapGraph.NodeKind.HIDEOUT
	hollow.name = "月影树洞"
	hollow.icon = ForestMapGraph.kind_icon(hollow.kind)
	for id in [EARLY_HIDEOUT, AMBUSH]:
		map.get_node(id).description = "首次进入后，猎人追踪树洞 2 次。截击者仍先去 H6，同格仍会交战。"
	for id in [EARLY_HIDEOUT, "C2", AMBUSH]:
		known[id] = true
		known_cells[map.cell_of(id)] = true
	var altar = map.get_node(map.center_id)
	altar.kind = ForestMapGraph.NodeKind.SUPPLY
	altar.name = "撤离补给"
	altar.icon = ForestMapGraph.kind_icon(altar.kind)
	altar.description = ForestMapGraph.kind_summary(altar.kind)
	var gate = map.get_node(map.exit_id)
	gate.name = "撤离点"
	gate.description = "甩开或击败猎人，进入此格即可撤离。"
	known[map.exit_id] = true
	known_cells[gate.cell] = true
	roll_action_dice(4)
	action_budget = 4
	actions_left = 4
	journal.clear()
	message = "你先走 4 格。B4 红旗「追」追踪小队，紫旗「截」前往 H6 堵截。去 C2 强化拼点，或经 D3 隐蔽，抵达 I6 撤离。"
	log_event(message)

func enter_node() -> void:
	# A hunter on a destination resolves before its event, even at the exit.
	landing_pending = true
	if not _contact():
		_land()

func _land() -> void:
	landing_pending = false
	if position == map.exit_id:
		finished = true
		won_expedition = true
		message = "成功撤离！"
	else:
		var fresh_hideout: bool = map.get_node(position).kind == ForestMapGraph.NodeKind.HIDEOUT and not cleared.has(position)
		super.enter_node()
		if fresh_hideout:
			last_trace = position
			message = "踪迹留在 %s，持续 2 次猎人行动。尽快离开树洞，同格仍会交战。" % position

func _contact() -> bool:
	if turn == 1 or not hunters.has(position):
		return false
	opponent = hunters.find(position)
	in_battle = true
	current_encounter = GROUPS[opponent]
	message = "%s在 %s 追上了你！" % [NAMES[opponent], position]
	log_event(message)
	return true

func pursuit_target(i: int) -> String:
	if i == 1 and flanking:
		return AMBUSH
	return last_trace if hidden_turns > 0 and not last_trace.is_empty() else position

func pursuit_path(i: int) -> Array[String]:
	if hunters[i].is_empty() or finished:
		return []
	var path: Array[String] = map.shortest_path(hunters[i], pursuit_target(i))
	var contact := path.find(position)
	if contact >= 0:
		path.resize(contact + 1)
	if path.size() > 5:
		path.resize(5)
	return path

func pursuit_hint(i: int) -> String:
	if hunters[i].is_empty():
		return "%s  ·  已击退" % NAMES[i]
	var target := pursuit_target(i)
	var steps := pursuit_path(i).find(position)
	var intent := "封锁" if i == 1 and flanking else ("追踪" if target == position else "搜寻")
	var risk := "不会相遇"
	if steps >= 0 and steps <= 4:
		risk = "接战 %d%%" % (mini(4, 5 - steps) * 25)
	return "%s  %s %s  ·  %s" % [NAMES[i], intent, target, risk]

func end_turn() -> bool:
	# The base turn consumes a hidden turn. Lock both intentions before it ticks.
	var paths := [pursuit_path(0), pursuit_path(1)]
	if not super.end_turn():
		return false
	for i in hunters.size():
		if hunters[i].is_empty() or hunters[i] == position:
			continue
		var path: Array[String] = paths[i]
		var steps := hunter_rng.randi_range(1, 4)
		for j in range(1, mini(steps + 1, path.size())):
			hunters[i] = path[j]
			if i == 1 and hunters[i] == AMBUSH:
				flanking = false
		log_event("%s掷出 %d，停在 %s。" % [NAMES[i], steps, hunters[i]])
	_contact()
	return true

func apply_battle_result(victory: bool, remaining_hp: Array, remaining_cost: int) -> void:
	if finished:
		return
	if opponent < 0 or not victory:
		super.apply_battle_result(victory, remaining_hp, remaining_cost)
		return
	# Hunter fights must not consume the underlying node or its reward.
	in_battle = false
	party_hp.assign(remaining_hp)
	carried_cost = remaining_cost + 6
	message = "击退%s，获得 6 Cost。该猎人已退场。" % NAMES[opponent]
	log_event(message)
	hunters[opponent] = ""
	opponent = -1
	if not _contact() and landing_pending:
		_land()
	version += 1
