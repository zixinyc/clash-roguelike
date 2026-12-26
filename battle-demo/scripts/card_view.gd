class_name DemoCardView
extends Button

const Art = preload("res://scripts/map_visuals.gd")
const Rules = preload("res://scripts/battle_rules.gd")
const SELECTION_LIFT := 18.0
const HOVER_LIFT := 11.0
const CARD_MAX_WIDTH := 164.0
const CARD_HEIGHT := 178.0
const GLINT_PATH := "res://art/card-selection-glint.png"
static var selection_glint: Texture2D
const USE_HINTS := {
	"ziwu_afterimage": "拼胜回费 · 独行提高拼点",
	"ziwu_blood_pact": "扣队友盾或生命 · 自身获盾",
	"ziwu_lone_break": "独行加伤获盾 · 可强化",
	"ziwu_shadow_chase": "追击半血 · 退场后降费",
	"ziwu_frost_turn": "拼胜获跨回合盾 · 独行增强",
	"pufufu_round_shell": "叠蓬松 · 首次受击减伤",
	"pufufu_fuzz_padding": "治疗全队 · 高蓬松附带护盾",
	"pufufu_fluff_proxy": "给队友跨回合盾 · 可强化",
	"pufufu_bounce": "蓬松加伤 · 有盾拼胜自疗",
	"pufufu_fluff_lantern": "为队友套盾 · 拼胜治疗",
	"minghe_tuning": "积累律动 · 拼胜回费",
	"minghe_prelude": "提高队友下次拼点",
	"minghe_infusion": "提高队友下次攻击 · 回费",
	"minghe_crane": "降低敌方下回合拼点",
	"minghe_concerto": "队友加拼点和护盾 · 可强化",
	"minghe_rally": "队友下次攻击增伤 · 拼胜回费",
	"minghe_harmony": "全队加拼点和护盾 · 可强化",
	"minghe_omni": "消耗律动 · 全队增益并回费",
	"probe": "低费接招", "observe": "积累准备", "exploit": "消耗准备强化拼点",
	"follow": "拼赢后追加攻击", "steady_edge": "同费下限更高", "all_in": "同费上限更高",
	"shatter": "三枚硬币 · 爆发",
	"support_strike": "拼赢后给队友护盾", "steady": "同费下限更高", "ember": "同费上限更高",
	"needle": "低费进攻", "cleave": "高威力进攻", "guard": "低费防御", "nova": "三枚硬币 · 爆发",
	"murder_doll": "单体 · 伤害 8", "stopwatch": "敌方减速 2 回合", "private_square": "自身提速和增伤", "the_world": "停止时间一回合",
	"yin_yang_orb": "命中积累退治", "fantasy_seal": "多段积累退治", "demon_seal": "防御拼点 · 降威力", "fantasy_nature": "拼赢后蓄能 3 回合",
	"zixi_central_limit": "拼赢后下次拼点 +1", "zixi_convergence": "拼赢后下次拼点 +2",
	"zixi_martingale": "跨回合护盾", "zixi_almost_sure": "强化后可全体轰炸",
	"zixingyc_attention": "拼赢写入观测 · 整理推理",
	"zixingyc_residual": "已整理记忆加伤 · 整理生成",
	"zixingyc_paradox": "削弱目标拼点 · 整理检索",
	"zixingyc_yesterday": "拼点防御 · 拼败减伤",
	"zixingyc_ending": "全体轰炸 · 每场两次",
	"pufufu_fuzz_friction": "0 费起手 · 叠 2 层蓬松",
	"pufufu_soft_guard": "拼赢 10 盾 · 拼输 7 盾",
	"pufufu_static_fuzz": "拼赢追加伤害 · 拼输换蓬松",
	"pufufu_fuzz_heal": "治疗血量最低的队友",
	"pufufu_fuzz_combo": "拼赢叠 2 层蓬松",
	"pufufu_fuzz_bless": "给最低血队友挂跨回合护盾",
	"pufufu_fuzz_barrier": "自身 16 点跨回合护盾",
	"pufufu_warm_echo": "全体回血 · 消耗 1 层蓬松",
	"pufufu_thick_wall": "跨回合厚盾 · 可强化",
	"pufufu_fluff_hug": "消耗全部蓬松 · 全体回血加盾",
	"ziwu_cold_edge": "双正面 +3 伤 · 拼输下回合易伤",
	"ziwu_backstab": "残血拼点 +3 · 可处决友军获绝缘",
	"ziwu_lone_intercept": "拼赢 +4 伤 · 耗 2 绝缘强化",
	"ziwu_meridian_slash": "耗全部绝缘爆发 · 自损 5 HP",
}

var skill: Dictionary = {}
var light_mode := Art.Light.DAY
var skill_key := ""
var hand_index := -1
var key_number := 1
var fan_angle := 0.0
var fan_drop := 0.0
var selected := false:
	set(value):
		if value == selected:
			return
		selected = value
		if selected:
			trigger_play_pulse()
		_update_z()
		_tween_pose()
var lift := 0.0
var tilt := 0.0
var scale_pop := 1.0
var select_flash := 0.0
var pose_tween: Tween
var enhanced := false
var can_enhance := false
var hovered := false:
	set(value):
		if value == hovered:
			return
		hovered = value
		_update_z()
		_tween_pose()
var assigned_to := ""
var accent := Color("dfbc80")
var bonus := 0
var ally_shield := 0
var chinese_font: Font
var number_font: Font

func trigger_play_pulse() -> void:
	select_flash = 1.0
	queue_redraw()

func _update_z() -> void:
	z_index = 10 if selected else (8 if hovered else 0)

func _target_lift() -> float:
	if selected:
		return SELECTION_LIFT
	if hovered and not disabled:
		return HOVER_LIFT
	return 0.0

func _target_tilt() -> float:
	if selected or (hovered and not disabled):
		return 0.0
	return fan_angle

func _target_scale() -> float:
	if selected:
		return 1.045
	if hovered and not disabled:
		return 1.03
	return 1.0

func _tween_pose() -> void:
	if pose_tween != null:
		pose_tween.kill()
	var t_lift := _target_lift()
	var t_tilt := _target_tilt()
	var t_scale := _target_scale()
	if is_visible_in_tree():
		pose_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		pose_tween.tween_method(func(v: float) -> void: lift = v; queue_redraw(), lift, t_lift, 0.18)
		pose_tween.tween_method(func(v: float) -> void: tilt = v; queue_redraw(), tilt, t_tilt, 0.18)
		pose_tween.tween_method(func(v: float) -> void: scale_pop = v; queue_redraw(), scale_pop, t_scale, 0.18)
	else:
		lift = t_lift
		tilt = t_tilt
		scale_pop = t_scale
		queue_redraw()

func _ready() -> void:
	custom_minimum_size = Vector2(124, CARD_HEIGHT + SELECTION_LIFT)
	if selection_glint == null and ResourceLoader.exists(GLINT_PATH):
		selection_glint = load(GLINT_PATH) as Texture2D
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	chinese_font = get_theme_font("font")
	number_font = SystemFont.new()
	number_font.font_names = PackedStringArray(["Bahnschrift", "Consolas"])
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	mouse_entered.connect(func() -> void: hovered = true; queue_redraw())
	mouse_exited.connect(func() -> void: hovered = false; queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)
	tooltip_text = "%s · %d cost\n%s" % [skill.name, skill.cost, skill.description]
	if skill.has("enhance_name"):
		tooltip_text += "\n%s · %s" % [skill.enhance_name, skill.enhance_description]

func _process(delta: float) -> void:
	if select_flash > 0.0:
		select_flash = maxf(0.0, select_flash - delta * 2.8)
		queue_redraw()

func _get_drag_data(_at_position: Vector2) -> Variant:
	var preview := PanelContainer.new()
	var kind_col: Color = _kind_palette(String(skill.get("kind", "attack")), light_mode == Art.Light.MOON).outer
	var pstyle := StyleBoxFlat.new()
	pstyle.bg_color = Color("1f2e45", 0.94) if light_mode == Art.Light.MOON else Color("2a1f16", 0.94)
	pstyle.border_color = kind_col.lightened(0.25)
	pstyle.set_border_width_all(2)
	pstyle.set_corner_radius_all(6)
	pstyle.content_margin_left = 10
	pstyle.content_margin_right = 10
	pstyle.content_margin_top = 6
	pstyle.content_margin_bottom = 6
	preview.add_theme_stylebox_override("panel", pstyle)
	var lbl := Label.new()
	lbl.text = "[%d费] %s · 拖向目标槽" % [int(skill.get("cost", 0)), String(skill.get("name", ""))]
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color("fff4d4"))
	preview.add_child(lbl)
	set_drag_preview(preview)
	return {"type": "card", "index": hand_index, "key": skill_key}

func effect_text() -> String:
	if not Rules.targets_enemy(skill_key):
		var effect := "行动结算时，自身 +%d 护盾" % Rules.GUARD_AMOUNT
		if ally_shield > 0:
			effect += "，其他存活队友各 +%d" % ally_shield
		return effect
	match skill_key:
		"steady": return "和「余烬斩」同费，拼点下限更高"
		"ember": return "和「定锋」同费，拼点上限更高"
		"steady_edge": return "和「破阵」同费，拼点下限更高"
		"all_in": return "和「稳斩」同费，拼点上限更高"
		"exploit":
			return "消耗 1 层准备，拼点威力 +%d" % bonus if bonus > 0 else "获得准备后，下次用它拼点可强化威力"
	return skill.description

func _kind_palette(kind: String, moon: bool) -> Dictionary:
	if moon:
		match kind:
			"guard":
				return {"outer": Color("47a89b"), "art_bg": Color("102c32"), "ribbon": Color("17464d"), "bright": Color("8ce6db"), "orb": Color("246f75"), "tag": "防"}
			"support":
				return {"outer": Color("5faed4"), "art_bg": Color("10253d"), "ribbon": Color("1a3e5c"), "bright": Color("a4dfee"), "orb": Color("245b87"), "tag": "辅"}
			"ultimate":
				return {"outer": Color("be7ce0"), "art_bg": Color("25173c"), "ribbon": Color("3d255e"), "bright": Color("e9b8ff"), "orb": Color("673a91"), "tag": "大"}
			_:
				return {"outer": Color("d99e57"), "art_bg": Color("212540"), "ribbon": Color("343957"), "bright": Color("f6cd7b"), "orb": Color("8a5c24"), "tag": "攻"}
	match kind:
		"guard":
			return {"outer": Color("3f8c73"), "art_bg": Color("122a22"), "ribbon": Color("1c4738"), "bright": Color("2a6952"), "orb": Color("24634c"), "tag": "防"}
		"support":
			return {"outer": Color("4996ad"), "art_bg": Color("122733"), "ribbon": Color("1d4352"), "bright": Color("2a6578"), "orb": Color("265f73"), "tag": "辅"}
		"ultimate":
			return {"outer": Color("a35db8"), "art_bg": Color("281430"), "ribbon": Color("562857"), "bright": Color("7d3a78"), "orb": Color("783676"), "tag": "大"}
		_:
			return {"outer": Color("b8613d"), "art_bg": Color("2b1814"), "ribbon": Color("612e1d"), "bright": Color("8f3e22"), "orb": Color("8a3e1f"), "tag": "攻"}

func _draw() -> void:
	if skill.is_empty() or chinese_font == null:
		return
	var active := selected or has_focus()
	var moon := light_mode == Art.Light.MOON
	var ember := light_mode == Art.Light.EMBER
	var pal := _kind_palette(String(skill.get("kind", "attack")), moon)
	var body_bg := Art.PARCHMENT if active or hovered else Art.PARCHMENT_SOFT
	var ink := Art.INK_DARK
	var muted := Art.INK_MUTED
	var bright: Color = pal.bright
	var outer_frame: Color = pal.outer
	var ribbon_col: Color = pal.ribbon
	var art_bg: Color = pal.art_bg
	var rivet_col := Color("e6c273")
	var coin_gold := Color("d9a33c")
	var coin_spec := Color("fff0b8")
	var effect_bg := Color("e7dac0")
	if moon and not disabled:
		body_bg = Color("1f3854") if active or hovered else Color("14243d")
		ink = Color("fdf0d1")
		muted = Color("a6c5e2")
		rivet_col = Color("b6e7f5")
		coin_gold = Color("e5c16c")
		coin_spec = Color("fff5d1")
		effect_bg = Color("0f1d32")
	elif ember and not disabled:
		body_bg = Color("fce6c7") if active or hovered else Color("efd4ae")
		effect_bg = Color("e5c69e")
	if disabled:
		body_bg = Color("b7ab94") if not moon else Color("1c2533")
		art_bg = Color("2e2a24") if not moon else Color("141a24")
		ribbon_col = Color("4c4235") if not moon else Color("263040")
		outer_frame = Color("5d5142") if not moon else Color("3c495c")
		bright = Color("594c39") if not moon else Color("778799")
		rivet_col = Color("8c7d68")
		effect_bg = Color("a89c86") if not moon else Color("171f2b")

	var cw := minf(size.x - 4.0, CARD_MAX_WIDTH)
	var ch := minf(size.y - SELECTION_LIFT, CARD_HEIGHT)
	var base_drop := 0.0 if (selected or hovered) else fan_drop
	var cx := size.x * 0.5
	var cy := SELECTION_LIFT + ch * 0.5 + base_drop - lift
	var card_rect := Rect2(-cw * 0.5, -ch * 0.5, cw, ch)

	# Contact shadow anchored on card baseline
	var lift_ratio := clampf(lift / SELECTION_LIFT, 0.0, 1.2)
	var s_rect := Rect2(Vector2(cx - cw * 0.5 + 2.0, SELECTION_LIFT + base_drop - lift * 0.25 + 4.0 + lift * 0.35), Vector2(cw, ch))
	var s_style := StyleBoxFlat.new()
	s_style.bg_color = Color(0.01, 0.01, 0.02, 0.48 - lift_ratio * 0.16)
	s_style.set_corner_radius_all(9)
	draw_style_box(s_style, s_rect)

	draw_set_transform(Vector2(cx, cy), tilt, Vector2(scale_pop, scale_pop))

	# Outer selection glow / aura halo
	if active or enhanced:
		var halo_col: Color = (Color("efb6ff") if moon else Color("c96bc9")) if enhanced else Art.LIGHTS[light_mode].sun
		var halo := StyleBoxFlat.new()
		halo.bg_color = Color(halo_col, 0.22 if active else 0.14)
		halo.set_corner_radius_all(11)
		draw_style_box(halo, card_rect.grow(4.5))
	if lift > 2.0 and selection_glint != null:
		var glint := Rect2(card_rect.position.x, card_rect.end.y - 10, cw, 22)
		draw_texture_rect(selection_glint, glint, false, Color(1, 1, 1, clampf(lift / SELECTION_LIFT, 0.0, 1.0) * 0.85))

	# Outer trading-card body & metallic border
	var frame := StyleBoxFlat.new()
	frame.bg_color = body_bg
	var rim_col: Color = (Color("efb6ff") if moon else Color("a852a8")) if enhanced else (Art.LIGHTS[light_mode].sun if active else (outer_frame.lightened(0.22) if hovered else outer_frame))
	frame.border_color = rim_col
	frame.set_border_width_all(3 if active else 2)
	frame.border_width_bottom = 4 if active else 3
	frame.set_corner_radius_all(8)
	draw_style_box(frame, card_rect)

	# Upper framed artwork window
	var art_rect := Rect2(card_rect.position + Vector2(6, 6), Vector2(cw - 12, 54))
	var art_style := StyleBoxFlat.new()
	art_style.bg_color = art_bg
	art_style.border_color = Color(rivet_col, 0.55)
	art_style.set_border_width_all(1)
	art_style.corner_radius_top_left = 5
	art_style.corner_radius_top_right = 5
	draw_style_box(art_style, art_rect)
	_draw_card_art(art_rect, String(skill.get("kind", "attack")), pal.outer.lightened(0.35), rivet_col)

	# Title ribbon overlapping art bottom border
	var title_rect := Rect2(card_rect.position + Vector2(4, 57), Vector2(cw - 8, 24))
	var title_style := StyleBoxFlat.new()
	title_style.bg_color = ribbon_col
	title_style.border_color = rivet_col
	title_style.border_width_top = 1
	title_style.border_width_bottom = 2
	title_style.set_corner_radius_all(3)
	draw_style_box(title_style, title_rect)
	var name_col := Color("fff6e0") if not disabled else Color("cfc7b8")
	var name_size := 14 if String(skill.name).length() <= 5 else 12
	var nw := chinese_font.get_string_size(String(skill.name), HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x
	_text(String(skill.name), Vector2(title_rect.get_center().x - nw * 0.5 - 6.0, title_rect.position.y + 17.0), name_size, name_col)
	# Compact kind stamp on ribbon right
	var tag_rect := Rect2(Vector2(title_rect.end.x - 20.0, title_rect.position.y + 4.0), Vector2(16.0, 15.0))
	draw_rect(tag_rect, Color(0.05, 0.04, 0.03, 0.45), true)
	draw_rect(tag_rect, Color(rivet_col, 0.65), false, 1.0)
	_text(String(pal.tag), Vector2(tag_rect.position.x + 3.0, tag_rect.position.y + 12.0), 10, rivet_col)

	# Power & Coin Tokens band (y = +84 .. +116 from card top)
	var top_y := card_rect.position.y
	var left_x := card_rect.position.x
	if skill.has("enhance_name"):
		var rng_txt := "初始 %d" % int(skill.base)
		var rw := number_font.get_string_size(rng_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		_text(rng_txt, Vector2(left_x + 10.0, top_y + 101.0), 16, bright)
		_text("%d×+%d" % [int(skill.coins), int(skill.power)], Vector2(left_x + 16.0 + rw, top_y + 100.0), 12, muted, number_font)
		_draw_coin_pips(Vector2(left_x + 10.0, top_y + 111.0), int(skill.coins), coin_gold, coin_spec)
		_text("可蓄能强化", Vector2(left_x + 14.0 + clampi(int(skill.coins), 0, 5) * 11.5, top_y + 114.5), 10, Color("efb6ff") if moon and not disabled else Color("743677"))
	elif not Rules.targets_enemy(skill_key):
		_text("+%d" % Rules.GUARD_AMOUNT, Vector2(left_x + 10.0, top_y + 106.0), 22, bright, number_font)
		_text("自身护盾", Vector2(left_x + 56.0, top_y + 104.0), 11, muted)
	else:
		var base := int(skill.base) + bonus
		var values := "%d–%d" % [base, base + int(skill.power) * int(skill.coins)]
		var vw := number_font.get_string_size(values, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x
		_text(values, Vector2(left_x + 10.0, top_y + 102.0), 21, bright, number_font)
		_text("拼点", Vector2(left_x + 15.0 + vw, top_y + 100.0), 11, muted)
		_draw_coin_pips(Vector2(left_x + 10.0, top_y + 112.0), int(skill.coins), coin_gold, coin_spec)
		_text("+%d/正" % int(skill.power), Vector2(left_x + 14.0 + clampi(int(skill.coins), 0, 5) * 11.5, top_y + 115.5), 10, muted, number_font)

	# Framed Effect Text Box (auto-wraps cleanly inside card width)
	var eff_rect := Rect2(Vector2(left_x + 7.0, top_y + 122.0), Vector2(cw - 14.0, 32.0))
	var eff_style := StyleBoxFlat.new()
	eff_style.bg_color = effect_bg
	eff_style.border_color = Color(outer_frame, 0.35)
	eff_style.set_border_width_all(1)
	eff_style.set_corner_radius_all(4)
	draw_style_box(eff_style, eff_rect)
	var usage: String = USE_HINTS.get(Rules.Minghe.canonical_key(skill_key), skill.description)
	if skill.kind == "guard" and ally_shield > 0:
		usage = "队友各 +%d 护盾" % ally_shield
	draw_multiline_string(chinese_font, eff_rect.position + Vector2(5.0, 13.0), usage, HORIZONTAL_ALIGNMENT_LEFT, eff_rect.size.x - 10.0, 11, 2, ink)

	# Footer status strip & hotkey cap
	var foot_y := card_rect.end.y - 7.0
	if enhanced:
		var state_label: String = "★ " + String(skill.enhance_name) if assigned_to.is_empty() else "★ 已强化安排"
		_text(state_label, Vector2(left_x + 9.0, foot_y), 10, Color("efb6ff") if moon and not disabled else Color("743677"))
	elif not assigned_to.is_empty():
		_text("已安排·%s" % assigned_to, Vector2(left_x + 9.0, foot_y), 10, muted)
	elif can_enhance:
		_text("✦ 可强化", Vector2(left_x + 9.0, foot_y), 10, Color("efb6ff") if moon and not disabled else Color("743677"))
	var cap_rect := Rect2(Vector2(card_rect.end.x - 22.0, card_rect.end.y - 19.0), Vector2(15.0, 14.0))
	draw_rect(cap_rect, Color(0.05, 0.04, 0.03, 0.25 if not moon else 0.55), true)
	draw_rect(cap_rect, Color(outer_frame, 0.55), false, 1.0)
	var kw := number_font.get_string_size(str(key_number), HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
	_text(str(key_number), Vector2(cap_rect.get_center().x - kw * 0.5, cap_rect.end.y - 3.0), 10, ink if active else muted, number_font)

	# Floating Stamped Cost Orb (top-left corner overlapping frame & art window)
	var orb := card_rect.position + Vector2(14.0, 14.0)
	draw_circle(orb + Vector2(0.0, 2.0), 13.0, Color(0.02, 0.02, 0.03, 0.58))
	draw_circle(orb, 12.6, Color(pal.orb).lightened(0.15 if active else 0.0))
	draw_arc(orb, 12.6, 0, TAU, 24, rivet_col, 2.0, true)
	draw_arc(orb, 9.8, 0, TAU, 20, Color(1, 1, 1, 0.22), 1.0, true)
	var cost_txt := str(int(skill.cost))
	var cost_w := number_font.get_string_size(cost_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_text(cost_txt, Vector2(orb.x - cost_w * 0.5, orb.y + 5.8), 16, Color("fff8e6"), number_font)

	# 4 corner ornamental rivets on outer frame
	for corner in [
		card_rect.position + Vector2(cw - 6.0, 6.0),
		card_rect.position + Vector2(6.0, ch - 6.0),
	]:
		draw_circle(corner, 1.6, rivet_col)

	# Diagonal Foil Shimmer Sweep on click/select
	if select_flash > 0.0:
		var prog := 1.0 - select_flash
		var sx := lerpf(card_rect.position.x - 20.0, card_rect.end.x + 20.0, prog)
		var band := PackedVector2Array([
			Vector2(clampf(sx - 18.0, card_rect.position.x, card_rect.end.x), card_rect.position.y + 2.0),
			Vector2(clampf(sx + 6.0, card_rect.position.x, card_rect.end.x), card_rect.position.y + 2.0),
			Vector2(clampf(sx - 16.0, card_rect.position.x, card_rect.end.x), card_rect.end.y - 2.0),
			Vector2(clampf(sx - 40.0, card_rect.position.x, card_rect.end.x), card_rect.end.y - 2.0),
		])
		draw_colored_polygon(band, Color(1.0, 0.96, 0.84, select_flash * 0.36))

	draw_set_transform(Vector2.ZERO)

func _draw_card_art(rect: Rect2, kind: String, glow: Color, trim: Color) -> void:
	var c := rect.get_center() + Vector2(4.0, 0.0)
	# Concentric radial mystic glow inside art frame
	for r in [24.0, 17.0, 10.0]:
		draw_circle(c, r, Color(glow, 0.08 if r > 20.0 else (0.14 if r > 12.0 else 0.22)))
	match kind:
		"guard":
			# Heraldic kite shield + inner cross crest + ward arcs
			var sh := PackedVector2Array([
				c + Vector2(0, -17), c + Vector2(14, -12),
				c + Vector2(11, 5), c + Vector2(0, 17),
				c + Vector2(-11, 5), c + Vector2(-14, -12)
			])
			draw_colored_polygon(sh, Color(glow.darkened(0.45), 0.92))
			draw_polyline(sh + PackedVector2Array([sh[0]]), trim, 1.8, true)
			draw_line(c + Vector2(0, -11), c + Vector2(0, 11), glow, 1.6, true)
			draw_line(c + Vector2(-8, -3), c + Vector2(8, -3), glow, 1.6, true)
			draw_arc(c, 22, -PI * 0.72, -PI * 0.28, 16, Color(glow, 0.55), 1.2, true)
			draw_arc(c, 22, PI * 0.28, PI * 0.72, 16, Color(glow, 0.55), 1.2, true)
		"support":
			# Double astrolabe ring + 4-point compass star + harmonic arcs
			draw_arc(c, 18, 0, TAU, 32, Color(trim, 0.72), 1.3, true)
			draw_arc(c, 12, 0, TAU, 24, Color(glow, 0.55), 1.0, true)
			var star := PackedVector2Array([
				c + Vector2(0, -15), c + Vector2(4, -4), c + Vector2(15, 0), c + Vector2(4, 4),
				c + Vector2(0, 15), c + Vector2(-4, 4), c + Vector2(-15, 0), c + Vector2(-4, -4)
			])
			draw_colored_polygon(star, Color(glow, 0.85))
			draw_circle(c, 3.0, Color("fff8e8"))
		"ultimate":
			# 8-point radiant sunburst + rune circle + orbital dots
			draw_arc(c, 19, 0, TAU, 36, Color(trim, 0.78), 1.5, true)
			for i in 8:
				var ang := i * TAU / 8.0
				var outer := 18.0 if i % 2 == 0 else 12.0
				draw_line(c + Vector2(cos(ang), sin(ang)) * 4.0, c + Vector2(cos(ang), sin(ang)) * outer, glow if i % 2 == 0 else trim, 1.8 if i % 2 == 0 else 1.1, true)
			draw_circle(c, 5.5, Color("fff0ff", 0.92))
			draw_circle(c + Vector2(-19, -8), 2.2, trim)
			draw_circle(c + Vector2(19, 8), 2.2, glow)
		_:
			# Crossed blades + sweeping slash arc + sparks
			draw_arc(c + Vector2(-2, 4), 19, -PI * 0.85, -PI * 0.08, 20, Color(glow, 0.72), 2.0, true)
			for s in [-1.0, 1.0]:
				var tip := c + Vector2(14.0 * s, -13.0)
				var hilt := c + Vector2(-11.0 * s, 12.0)
				draw_line(hilt, tip, Color("fff3dc"), 2.2, true)
				var guard_mid := c + Vector2(-5.5 * s, 6.5)
				var perp := Vector2(1.0, s).normalized() * 5.5
				draw_line(guard_mid - perp, guard_mid + perp, trim, 2.0, true)
			draw_circle(c + Vector2(16, -5), 1.8, glow)
			draw_circle(c + Vector2(-16, -7), 1.5, trim)

func _draw_coin_pips(origin: Vector2, count: int, fill: Color, spec: Color) -> void:
	for i in clampi(count, 0, 5):
		var c := origin + Vector2(4.5 + i * 11.5, 0)
		draw_circle(c + Vector2(0, 0.8), 4.0, Color(0.05, 0.04, 0.03, 0.45))
		draw_circle(c, 3.8, fill)
		draw_arc(c, 3.8, 0, TAU, 14, spec.darkened(0.20), 0.9, true)
		draw_circle(c + Vector2(-1.1, -1.1), 1.2, spec)

func _text(value: String, origin: Vector2, font_size: int, color: Color, font: Font = null) -> void:
	var used_font := chinese_font if font == null else font
	draw_string(used_font, origin, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)

func _right(value: String, origin: Vector2, font_size: int, color: Color, font: Font = null) -> void:
	var used_font := chinese_font if font == null else font
	var width := used_font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	_text(value, origin - Vector2(width, 0), font_size, color, used_font)
