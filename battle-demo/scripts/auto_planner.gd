extends RefCounted

const Rules = preload("res://scripts/battle_rules.gd")

# Estimate danger from visible enemy type and slot category only. The actual
# card, coin results and RNG state stay hidden until the turn is locked.
static func _threat(kind: String, category: int) -> float:
	if kind == "training_dummy":
		return 0.0
	if kind == "wyvern":
		return 35.0 if category == 0 else 14.0
	if category == 1:
		return 25.0 if kind != "lich" else 4.0
	return 19.0 if kind in ["marauder", "phantom", "elite"] else 14.0

static func _damage(card: Dictionary, rate: float) -> float:
	if card.get("no_damage", false):
		return 0.0
	var coins: int = card.coins
	if card.has("damage_base"):
		return float(card.damage_base) + float(card.damage_power) * coins * rate
	return coins * (float(card.base) + (coins + 1) * 0.5 * float(card.power) * rate)

# Score legal plans by expected damage and threat coverage without sampling future rolls.
static func fill(battle: Rules) -> void:
	if battle.phase != "response" or not battle.outcome.is_empty():
		return
	var covered := {}
	var planned_damage := {}
	var targets := []
	var threats := {}
	var unopposed_targets := {}
	var slots := []
	var bonus := 0
	if battle.unopposed_bonus_enabled:
		bonus = 5 if battle.has_relic("broken_crest") else Rules.UNOPPOSED_BONUS
	for slot in battle.hero_slots:
		if slot.active:
			if slot.get("targeted", false) and not slot.has("ally_target"):
				var current: Dictionary = battle.enemy_slots[slot.target]
				var opposed := battle.can_clash(slot, current)
				if opposed:
					covered[current.id] = true
				var estimate := _damage(Rules.SKILLS[slot.key], 0.65)
				planned_damage[current.unit] = float(planned_damage.get(current.unit, 0)) + estimate * (0.5 if opposed else 1.0)
			continue
		if battle.heroes[slot.unit].hp > 0 and not slot.get("frozen", false):
			slots.append(slot)
	for target in battle.enemy_slots:
		if battle.enemies[target.unit].hp <= 0:
			continue
		if target.active and target.category != 2:
			targets.append(target)
			threats[target.id] = _threat(battle.enemies[target.unit].kind, target.category)
		elif not unopposed_targets.has(target.unit):
			targets.append(target)
			unopposed_targets[target.unit] = true
	while not slots.is_empty():
		var spare := battle.cost - battle.reserved_cost()
		var best := []
		var best_score := 0.0
		for slot in slots:
			var hero: Dictionary = battle.heroes[slot.unit]
			for card_index in battle.hand.size():
				var key := battle.hand[card_index]
				var card: Dictionary = Rules.SKILLS[key]
				var owner := Rules.card_owner(key)
				if not battle.slot_accepts_category(slot, key) or (owner >= 0 and owner != hero.character_id):
					continue
				var damage := _damage(card, 0.65)
				var cost := battle.card_effective_cost(card_index)
				var price := cost * (0.65 if spare >= 12 else 1.7)
				if cost > spare:
					continue
				if not Rules.targets_enemy(key):
					var incoming := 0.0
					for target in targets:
						if target.target == slot.unit and not covered.has(target.id):
							incoming += float(threats.get(target.id, 0))
					var score := minf(incoming, Rules.ally_guard_amount(key) + 3) * 0.6 - price
					if key in ["cover", "light_guard", "pufufu_soft_guard"] and not threats.is_empty():
						score += 4.0
					if score > best_score and battle.can_assign(card_index, slot.id, -1).is_empty():
						best = [card_index, slot, -1, false, false, 0.0]
						best_score = score
					continue
				for target in targets:
					var clashes := battle.can_clash(slot, target)
					if clashes and covered.has(target.id):
						continue
					var foe: Dictionary = battle.enemies[target.unit]
					var enhanced: bool = card.has("enhance_name") and battle.enhancement_error(hero, slot.id, key).is_empty()
					var expected := damage + (bonus if damage > 0 else 0)
					var score := expected
					if clashes:
						var danger := float(threats[target.id])
						var ally_power := float(card.base) + float(card.coins) * (float(card.power) + 1.0) * battle.ally_clash_heads_chance
						ally_power += Rules.clash_bonus(key, hero.character_id, int(hero.get("preparation", 0))) + (2.0 if enhanced else 0.0)
						var enemy_power := 4.8 + danger * 0.30
						var odds := clampf(0.53 + (ally_power - enemy_power) * 0.105 + (card.coins - (3 if danger >= 24 else 2)) * 0.07, 0.03, 0.98)
						expected = damage * odds * 0.82
						score = expected + float(threats[target.id]) * (odds * 2.0 - 0.22)
						if battle.heroes[target.target].hp <= 22:
							score += odds * 6.0
					if key == "pufufu_soft_guard" and not threats.is_empty():
						score += 5.0
					if hero.character_id == Rules.ZIXINGYC_ID and key == Rules.ZiXingYC.preferred_attack(hero):
						score += 12.0
					var remaining := float(foe.hp + foe.shield) - float(planned_damage.get(target.unit, 0.0))
					score -= price + maxf(0.0, expected - maxf(remaining, 1.0)) * 0.8
					if remaining > 0.0 and expected >= remaining:
						score += 9.0 if battle.enemies.size() > 1 else 3.0
					if score > best_score and battle.can_assign(card_index, slot.id, target.id, enhanced).is_empty():
						best = [card_index, slot, target.id, enhanced, clashes, expected]
						best_score = score
		if best.is_empty():
			break
		if not battle.assign(best[0], best[1].id, best[2], best[3]).is_empty():
			break
		if best[2] >= 0:
			var unit: int = battle.enemy_slots[best[2]].unit
			planned_damage[unit] = float(planned_damage.get(unit, 0.0)) + best[5]
			if best[4]:
				covered[best[2]] = true
		slots.erase(best[1])
	_fill_guard(battle, targets, threats, covered)

static func _fill_guard(battle: Rules, targets: Array, threats: Dictionary, covered: Dictionary) -> void:
	if battle.shared_support_slot.active:
		return
	var danger := {}
	for target in targets:
		if threats.has(target.id) and not covered.has(target.id):
			danger[target.target] = float(danger.get(target.target, 0)) + threats[target.id]
	if danger.is_empty():
		return
	var candidates := []
	for i in battle.hand.size():
		var key := battle.hand[i]
		if key not in ["guard", "light_guard", "cover"]:
			continue
		for h in battle.heroes.size():
			var score := minf(9, danger.get(h, 0))
			if key != "guard":
				for other in danger:
					if other != h:
						score += minf(Rules.ally_guard_amount(key), danger[other])
			score -= battle.card_effective_cost(i) * 1.7
			if score > 0:
				candidates.append([score, i, h])
	candidates.sort_custom(func(a, b): return a[0] > b[0])
	for choice in candidates:
		if battle.assign_support(choice[1], choice[2]).is_empty():
			return
