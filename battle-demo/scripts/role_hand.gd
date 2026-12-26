extends PanelContainer

signal hero_selected(unit: int)
signal group_changed
signal card_selected(hand_index: int)
signal enhancement_changed(enabled: bool)

const Rules = preload("res://scripts/battle_rules.gd")
const Card = preload("res://scripts/card_view.gd")
const ROLE_COLORS := [Color("dfbc80"), Color("8bc8ce"), Color("c3d29b")]
const CARD_ORDER := [
	# 灰烬
	"probe", "observe", "exploit", "follow",
	# 长锋
	"steady_edge", "all_in", "shatter",
	# 织火
	"cover", "support_strike", "light_guard",
	# 十六夜咲夜
	"murder_doll", "private_square", "stopwatch", "the_world",
	# 博丽灵梦
	"yin_yang_orb", "fantasy_seal", "demon_seal", "fantasy_nature",
	# ZiXi
	"zixi_central_limit", "zixi_convergence", "zixi_martingale", "zixi_almost_sure",
	# ZiXingYC
	"zixingyc_attention", "zixingyc_residual", "zixingyc_paradox", "zixingyc_yesterday", "zixingyc_ending",
	# 雾雨魔理沙
	"marisa_stars", "marisa_orrery", "marisa_laser", "marisa_spark",
	# pufufu
	"pufufu_fuzz_friction", "pufufu_soft_guard", "pufufu_static_fuzz", "pufufu_fuzz_heal",
	"pufufu_fuzz_combo", "pufufu_fuzz_bless", "pufufu_fuzz_barrier", "pufufu_warm_echo",
	"pufufu_thick_wall", "pufufu_fluff_hug",
	# ZiWu
	"ziwu_cold_edge", "ziwu_backstab", "ziwu_lone_intercept", "ziwu_meridian_slash",
	# 通用
	"needle", "ember", "steady", "cleave", "risk", "guard", "nova"
]

var show_shared := false
var show_all_playable := false
var visible_indices: Array[int] = []
var detail: Label
var role_summary: Label
var enhance_toggle: CheckButton
var hero_buttons: Array[Button] = []
var all_playable_button: Button
var group_buttons: Array[Button] = []
var cards: Array[DemoCardView] = []
var displayed_hand: Array = []
var card_row: HBoxContainer

const Art = preload("res://scripts/map_visuals.gd")
var light_mode := Art.Light.DAY

func set_lighting(mode: int) -> void:
	light_mode = mode
	var panel := get_theme_stylebox("panel") as StyleBoxFlat
	panel.bg_color = Art.LIGHTS[mode].panel
	panel.border_color = Art.LIGHTS[mode].rim
	panel.set_border_width_all(2)
	panel.border_width_top = 3
	for card in cards:
		card.light_mode = mode
		card.queue_redraw()

func _ready() -> void:
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("241b13")
	panel.border_color = Color("8c6b3b")
	panel.set_border_width_all(2)
	panel.border_width_top = 3
	panel.set_corner_radius_all(8)
	panel.content_margin_left = 8
	panel.content_margin_right = 8
	panel.content_margin_top = 6
	panel.content_margin_bottom = 6
	add_theme_stylebox_override("panel", panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 4)
	add_child(body)
	# Merged Row 1: Hero Tabs + Filter Tabs (saves ~34px height for bigger battlefield)
	var header_bar := HBoxContainer.new()
	header_bar.add_theme_constant_override("separation", 6)
	body.add_child(header_bar)
	for unit in ROLE_COLORS.size():
		var tab := Button.new()
		tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tab.add_theme_font_size_override("font_size", 13)
		tab.pressed.connect(func() -> void: hero_selected.emit(unit))
		header_bar.add_child(tab)
		hero_buttons.append(tab)
	var sep := VSeparator.new()
	header_bar.add_child(sep)
	enhance_toggle = CheckButton.new()
	enhance_toggle.text = "强化 · 3 层"
	enhance_toggle.add_theme_font_size_override("font_size", 12)
	enhance_toggle.toggled.connect(func(enabled: bool) -> void: enhancement_changed.emit(enabled))
	header_bar.add_child(enhance_toggle)
	all_playable_button = Button.new()
	all_playable_button.custom_minimum_size.x = 92
	all_playable_button.add_theme_font_size_override("font_size", 12)
	all_playable_button.visible = false
	all_playable_button.pressed.connect(_choose_all_playable)
	header_bar.add_child(all_playable_button)
	for shared in [false, true]:
		var tab := Button.new()
		tab.custom_minimum_size.x = 76
		tab.add_theme_font_size_override("font_size", 12)
		tab.pressed.connect(_choose_group.bind(shared))
		header_bar.add_child(tab)
		group_buttons.append(tab)
	# Compact Row 2: Active Hero Mechanism + Selected Card Full Detail
	var info_bar := HBoxContainer.new()
	info_bar.add_theme_constant_override("separation", 10)
	body.add_child(info_bar)
	role_summary = Label.new()
	role_summary.add_theme_font_size_override("font_size", 12)
	role_summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	info_bar.add_child(role_summary)
	var info_sep := Label.new()
	info_sep.text = "│"
	info_sep.add_theme_font_size_override("font_size", 12)
	info_sep.add_theme_color_override("font_color", Color("7a6852"))
	info_bar.add_child(info_sep)
	detail = Label.new()
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.add_theme_font_size_override("font_size", 12)
	detail.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	detail.clip_text = true
	detail.custom_minimum_size.y = 20
	info_bar.add_child(detail)
	card_row = HBoxContainer.new()
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card_row.add_theme_constant_override("separation", 6)
	body.add_child(card_row)

func trigger_card_pulse(hand_index: int) -> void:
	if hand_index >= 0 and hand_index < cards.size() and is_instance_valid(cards[hand_index]):
		cards[hand_index].trigger_play_pulse()

func _choose_all_playable() -> void:
	if show_all_playable:
		return
	show_all_playable = true
	group_changed.emit()

func _choose_group(shared: bool) -> void:
	if not show_all_playable and shared == show_shared:
		return
	show_all_playable = false
	show_shared = shared
	group_changed.emit()

func _tab_state(tab: Button, active: bool, accent: Color) -> void:
	var style := StyleBoxFlat.new()
	var base: Color = Art.LIGHTS[light_mode].button
	style.bg_color = base.lerp(accent, 0.24) if active else base.darkened(0.28)
	style.border_color = accent if active else Color(Art.LIGHTS[light_mode].rim, 0.65)
	style.set_border_width_all(1)
	style.border_width_bottom = 3 if active else 1
	style.set_corner_radius_all(5)
	style.set_content_margin_all(6)
	tab.add_theme_stylebox_override("normal", style)
	var hover := style.duplicate() as StyleBoxFlat
	hover.bg_color = style.bg_color.lightened(0.10)
	hover.border_color = accent.lightened(0.15) if active else Art.LIGHTS[light_mode].sun
	tab.add_theme_stylebox_override("hover", hover)
	tab.add_theme_color_override("font_color", Color("fff8e8") if active else Color("c9c0ae" if light_mode != Art.Light.MOON else "a9c1da"))

func _add_cards(hand: Array) -> void:
	for node in card_row.get_children():
		card_row.remove_child(node)
		node.queue_free()
	displayed_hand = hand.duplicate()
	cards.resize(hand.size())
	var order_indices: Array[int] = []
	for i in hand.size():
		order_indices.append(i)
	order_indices.sort_custom(func(a: int, b: int) -> bool:
		var ra := CARD_ORDER.find(hand[a])
		var rb := CARD_ORDER.find(hand[b])
		if ra < 0:
			ra = 1000 + a
		if rb < 0:
			rb = 1000 + b
		return ra < rb if ra != rb else a < b)
	for i in order_indices:
		var key: String = hand[i]
		var card := Card.new()
		card.light_mode = light_mode
		card.skill_key = key
		card.hand_index = i
		card.skill = Rules.SKILLS[key]
		card.pressed.connect(func() -> void: card_selected.emit(i))
		cards[i] = card
		card_row.add_child(card)

func refresh(state: Dictionary, unit: int, selection: int, planning: bool, slot_id: int, enhance: bool) -> void:
	if displayed_hand != state.hand:
		_add_cards(state.hand)
	var assigned := {}
	var support: Dictionary = state.get("shared_support_slot", {})
	if support.get("active", false):
		assigned[support.card_idx] = "共有辅助槽"
	var enhanced_cards := {}
	var counts := [0, 0, 0]
	var limits := [0, 0, 0]
	for slot in state.hero_slots:
		if slot.category == 0 and not slot.get("frozen", false):
			limits[slot.unit] += Rules.group_action_limit(slot)
		if slot.active:
			assigned[slot.card] = state.heroes[slot.unit].name
			if slot.get("enhanced", false):
				enhanced_cards[slot.card] = true
			counts[slot.unit] += 1
	for i in hero_buttons.size():
		hero_buttons[i].visible = i < state.heroes.size()
		if not hero_buttons[i].visible:
			continue
		var hero: Dictionary = state.heroes[i]
		var first_slot: Dictionary = state.hero_slots[i * 3]
		var limit: int = limits[i]
		var status := "%d/%d" % [counts[i], limit] if hero.hp > 0 else "已退场"
		if first_slot.get("frozen", false) and hero.hp > 0:
			status = "停时"
		hero_buttons[i].text = "%s   ·   %s    %s" % [hero.name, hero.role, status]
		hero_buttons[i].disabled = not planning
		_tab_state(hero_buttons[i], i == unit, ROLE_COLORS[i])
	var hero: Dictionary = state.heroes[unit]
	match int(hero.character_id):
		Rules.ASH_ID:
			role_summary.text = "拼点获胜获得准备 · 当前 %d 层" % hero.preparation
		Rules.BLADE_ID:
			role_summary.text = "高费牌拼点威力 +%d · 失败额外损失 %d 生命" % [Rules.clash_bonus("all_in", Rules.BLADE_ID, 0), Rules.BREAKER_HP_LOSS]
		Rules.WEAVER_ID:
			role_summary.text = "防御行动结算时，为其他存活队友提供护盾"
		Rules.SAKUYA_ID:
			role_summary.text = "无视速度接招 · 每次攻击伤害 +%d" % Rules.Sakuya.damage_bonus(hero, state.turn)
		Rules.REIMU_ID:
			role_summary.text = "对幻想乡本土敌人拼点 +1 · 退治叠满 4 层触发"
			if hero.dream_due > 0:
				role_summary.text = "梦想宝玉 %d/3 · 第 %d 回合结束发动" % [hero.dream_orbs, hero.dream_due]
		Rules.ZIXINGYC_ID:
			role_summary.text = Rules.ZiXingYC.summary(hero)
		Rules.MARISA_ID:
			role_summary.text = "火花 %d/10 · 敌方 cost 偷取与星辰轰炸" % int(hero.get("spark", 0))
		Rules.PUFUFU_ID:
			role_summary.text = Rules.Pufufu.summary(hero)
		Rules.ZIWU_ID:
			role_summary.text = Rules.ZiWu.summary(hero)
		Rules.MINGHE_ID:
			role_summary.text = Rules.Minghe.summary(hero, int(state.turn))
	var cycle_on: bool = state.get("deck_cycle_enabled", false)
	all_playable_button.visible = cycle_on
	if not cycle_on:
		show_all_playable = false
	var has_personal: bool = state.hand.any(func(key: String) -> bool: return Rules.card_owner(key) == hero.character_id)
	var has_shared: bool = state.hand.any(func(key: String) -> bool: return Rules.card_owner(key) < 0)
	if not show_all_playable and (not has_personal or not has_shared):
		show_shared = has_shared and not has_personal
	var is_zixi := hero.has("metaphysics")
	var is_pufufu := int(hero.get("character_id", -1)) == Rules.PUFUFU_ID
	var is_ziwu := int(hero.get("character_id", -1)) == Rules.ZIWU_ID
	var is_minghe := int(hero.get("character_id", -1)) == Rules.MINGHE_ID
	var selected_key := String(state.hand[selection]) if selection >= 0 and selection < state.hand.size() else ""
	var selected_skill: Dictionary = Rules.SKILLS.get(selected_key, {})
	enhance_toggle.visible = (is_zixi or is_pufufu or is_ziwu or is_minghe) and (show_all_playable or not show_shared)
	enhance_toggle.text = "强化 · 3 层" if is_zixi else ("强化 · 2 层蓬松" if is_pufufu else "强化 · 2 层绝缘")
	var enhancement_error := ""
	if is_zixi:
		role_summary.text = "超形上学 %d/%d   ·   因果律 %d/%d" % [hero.metaphysics, Rules.ZiXi.METAPHYSICS_MAX, hero.causality, Rules.ZiXi.CAUSALITY_MAX]
		enhancement_error = Rules.ZiXi.enhancement_error(hero, slot_id)
		enhance_toggle.disabled = not planning or selection < 0 or hero.hp <= 0 or not enhancement_error.is_empty()
		enhance_toggle.tooltip_text = enhancement_error if not enhancement_error.is_empty() else "消耗 3 层超形上学。本回合可强化一张，结算后因果律 +1，拼胜分差至少 5 时 +2。"
		enhance_toggle.set_pressed_no_signal(enhance)
	elif is_pufufu:
		enhancement_error = Rules.Pufufu.enhancement_error(hero, slot_id, selected_key)
		enhance_toggle.disabled = not planning or selection < 0 or hero.hp <= 0 or not enhancement_error.is_empty()
		enhance_toggle.tooltip_text = enhancement_error if not enhancement_error.is_empty() else selected_skill.get("enhance_description", "")
		enhance_toggle.set_pressed_no_signal(enhance)
	elif is_ziwu:
		enhance_toggle.text = "强化 · %d 层绝缘" % int(selected_skill.get("enhance_cost", Rules.ZiWu.ENHANCE_COST))
		enhancement_error = Rules.ZiWu.enhancement_error(hero, slot_id, selected_key)
		enhance_toggle.disabled = not planning or selection < 0 or hero.hp <= 0 or not enhancement_error.is_empty()
		enhance_toggle.tooltip_text = enhancement_error if not enhancement_error.is_empty() else selected_skill.get("enhance_description", "")
		enhance_toggle.set_pressed_no_signal(enhance)
	elif is_minghe:
		enhance_toggle.text = "强化 · 律动 %d" % int(selected_skill.get("enhance_cost", 0)) if selected_skill.has("enhance_cost") else "强化 · 律动"
		enhancement_error = Rules.Minghe.enhancement_error(hero, slot_id, selected_key)
		enhance_toggle.disabled = not planning or selection < 0 or hero.hp <= 0 or not enhancement_error.is_empty()
		enhance_toggle.tooltip_text = enhancement_error if not enhancement_error.is_empty() else selected_skill.get("enhance_description", "")
		enhance_toggle.set_pressed_no_signal(enhance)
	role_summary.add_theme_color_override("font_color", ROLE_COLORS[unit])
	detail.add_theme_color_override("font_color", Color("f4e7ce"))
	visible_indices.clear()
	var personal_count := 0
	var shared_count := 0
	for node in card_row.get_children():
		var card := node as DemoCardView
		var i := card.hand_index
		var owner := Rules.card_owner(card.skill_key)
		personal_count += int(owner == hero.character_id)
		shared_count += int(owner < 0)
		if show_all_playable:
			card.visible = owner < 0 or owner == hero.character_id
		else:
			card.visible = owner < 0 if show_shared else owner == hero.character_id
		if not card.visible:
			continue
		visible_indices.append(i)
		card.key_number = visible_indices.size()
		card.selected = i == selection
		card.disabled = not planning or state.heroes[unit].hp <= 0 or state.hero_slots[unit * 3].get("frozen", false)
		card.assigned_to = assigned.get(i, "")
		card.accent = ROLE_COLORS[unit]
		card.bonus = Rules.clash_bonus(card.skill_key, hero.character_id, int(hero.get("preparation", 0)))
		card.ally_shield = Rules.ally_guard_amount(card.skill_key) if hero.character_id == Rules.WEAVER_ID and state.heroes.size() > 1 else 0
		card.enhanced = card.skill.has("enhance_name") and (enhanced_cards.has(i) or (card.selected and enhance))
		card.can_enhance = false
		if is_zixi and card.skill.has("enhance_name") and planning and hero.hp > 0:
			if hero.enhanced_slot < 0:
				card.can_enhance = hero.metaphysics >= Rules.ZiXi.ENHANCE_COST
			else:
				var occupied: Dictionary = state.hero_slots[hero.enhanced_slot]
				card.can_enhance = Rules.SKILLS[occupied.key].kind == card.skill.kind
		elif is_pufufu and card.skill.has("enhance_name") and planning and hero.hp > 0:
			card.can_enhance = Rules.Pufufu.enhancement_error(hero, slot_id, card.skill_key).is_empty()
		elif is_ziwu and card.skill.has("enhance_name") and planning and hero.hp > 0:
			card.can_enhance = Rules.ZiWu.enhancement_error(hero, slot_id, card.skill_key).is_empty()
		elif is_minghe and card.skill.has("enhance_name") and planning and hero.hp > 0:
			card.can_enhance = Rules.Minghe.enhancement_error(hero, slot_id, card.skill_key).is_empty()
		card.queue_redraw()
	all_playable_button.text = "本轮可用 %d" % (personal_count + shared_count)
	all_playable_button.disabled = not planning or (personal_count + shared_count) == 0
	_tab_state(all_playable_button, show_all_playable, ROLE_COLORS[unit])
	group_buttons[0].text = "专属 %d" % personal_count
	group_buttons[1].text = "通用 %d" % shared_count
	for i in group_buttons.size():
		group_buttons[i].disabled = not planning or not (has_shared if i == 1 else has_personal)
		_tab_state(group_buttons[i], (not show_all_playable) and bool(i) == show_shared, ROLE_COLORS[unit])
	# Apply gentle trading-card fan arch across visible cards
	var n_vis := visible_indices.size()
	card_row.add_theme_constant_override("separation", 2 if n_vis >= 7 else 6)
	for k in n_vis:
		var c: DemoCardView = cards[visible_indices[k]]
		if n_vis <= 2:
			c.fan_angle = 0.0
			c.fan_drop = 0.0
		else:
			var norm := (float(k) / float(n_vis - 1)) * 2.0 - 1.0 # -1 .. +1
			c.fan_angle = norm * minf(0.036, 0.012 * float(n_vis - 2))
			c.fan_drop = absf(norm) * absf(norm) * 7.0
		if not c.selected and not c.hovered:
			c.tilt = c.fan_angle
		c.queue_redraw()
