extends PanelContainer

## Building, mouth state, the bark budget, and a separate persistent save status.

signal save_requested
signal nap_requested
signal skip_first_steps_requested

const World = preload("res://games/puppy_kraft/sim/world_state.gd")
const Blocks = preload("res://games/puppy_kraft/sim/blocks.gd")
const Chunk = preload("res://games/puppy_kraft/sim/chunk.gd")
const FirstSteps = preload("res://games/puppy_kraft/ui/first_steps.gd")

var _first_steps: FirstSteps
var _material: Label
var _count: Label
var _target: Label
var _ability: Label
var _mouth: Label
var _status: Label
var _nap: Button
var _save: Button
var _energy: ProgressBar
var _charge: Label
var _margins: MarginContainer
var details: ScrollContainer
var _details_content: VBoxContainer
var _unit := 0.0
var _failed := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color("17202b", 0.18)
	style.set_corner_radius_all(8)
	add_theme_stylebox_override("panel", style)
	_margins = MarginContainer.new()
	add_child(_margins)
	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 5)
	_margins.add_child(layout)
	var row := HBoxContainer.new()
	layout.add_child(row)
	_material = Label.new()
	_material.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_material.clip_text = true
	_material.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_material.add_theme_font_size_override("font_size", 24)
	row.add_child(_material)
	_count = Label.new()
	row.add_child(_count)
	_energy = ProgressBar.new()
	_energy.max_value = 100
	_energy.accessibility_name = "Bark energy"
	row.add_child(_energy)
	_charge = Label.new()
	_charge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_charge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_charge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_charge.add_theme_color_override("font_outline_color", Color("17202b"))
	_energy.add_child(_charge)
	_charge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_save = Button.new()
	_save.icon = preload("res://assets/images/icon_hud_save.svg")
	_save.tooltip_text = "Save world"
	_save.pressed.connect(save_requested.emit)
	row.add_child(_save)
	_nap = Button.new()
	_nap.icon = preload("res://assets/images/icon_home.svg")
	_nap.tooltip_text = "Call it a day. Return to the starting straw bed first."
	_nap.pressed.connect(nap_requested.emit)
	row.add_child(_nap)
	for button in [_save, _nap]:
		button.expand_icon = true
		button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		button.accessibility_name = button.tooltip_text
		for state in ["normal", "hover", "pressed", "disabled"]:
			var button_style := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
			button_style.bg_color.a = 0.16 if state == "normal" else 0.35
			button_style.set_content_margin_all(4)
			button.add_theme_stylebox_override(state, button_style)
	details = ScrollContainer.new()
	details.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	details.follow_focus = true
	details.visibility_changed.connect(_sync_status)
	layout.add_child(details)
	_details_content = VBoxContainer.new()
	_details_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details.add_child(_details_content)
	_first_steps = FirstSteps.new()
	_first_steps.skip_requested.connect(skip_first_steps_requested.emit)
	_details_content.add_child(_first_steps)
	_ability = Label.new()
	_ability.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability.add_theme_font_size_override("font_size", 20)
	_ability.tooltip_text = (
		"Yip is free; Woof costs 3 energy; Ruff costs 8 and has a 1s cooldown. "
		+ "After 1s grounded and inactive, recover 2 energy per second, up to 100."
	)
	_details_content.add_child(_ability)
	_mouth = Label.new()
	_mouth.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mouth.add_theme_font_size_override("font_size", 20)
	_details_content.add_child(_mouth)
	_target = Label.new()
	_target.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_target.add_theme_font_size_override("font_size", 20)
	_details_content.add_child(_target)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 18)
	layout.add_child(_status)
	_status.hide()


func present(world: World, first_steps_prompt: String) -> void:
	_first_steps.present(world.first_steps, first_steps_prompt)
	_material.tooltip_text = "%s x%d  |  %d dug / %d placed" % [
		Blocks.title(world.selected_block), world.inventory[world.selected_block],
		world.blocks_dug, world.blocks_placed,
	]
	_material.text = Blocks.title(world.selected_block)
	_count.text = "x%d" % world.inventory[world.selected_block]
	_count.accessibility_description = _material.tooltip_text
	_material.accessibility_description = _material.tooltip_text
	_ability.text = "Energy %d/100  |  Bark: %s" % [
		floori(world.needs.energy + 0.00000001), world.abilities.charge_caption(),
	]
	_energy.value = world.needs.energy
	_charge.visible = world.abilities.charge_level > 0
	_charge.text = "%d/3" % world.abilities.charge_level
	_energy.show_percentage = not _charge.visible
	_energy.tooltip_text = _ability.text
	_energy.accessibility_description = _ability.text
	var guidance := world.stick.caption
	if guidance.is_empty():
		guidance = "Drop to dig or build; run + Carry to throw." if world.stick.carried \
			else "Sniff for your stick, then Carry nearby."
	_mouth.text = "Mouth: %s  |  %s" % ["stick" if world.stick.carried else "empty", guidance]
	var target := Blocks.title(world.grid.get_block(world.target_cell, world.target_layer))
	if world.sniffing:
		_target.text = world.scent.caption(world.body.position) + " End sniffing to dig."
	else:
		_target.text = "Target: %s / %s / %s%s" % [
			target, "back wall" if world.target_layer == Chunk.BACK else "front",
			"in reach" if world.target_in_reach else "out of reach",
			"  |  " + world.hint if not world.hint.is_empty() else "",
		]
	_nap.disabled = not world.near_bed()


func show_message(message: String, failed: bool = false) -> void:
	_failed = failed
	_status.text = ("SAVE FAILED: " if failed else "") + message
	_status.add_theme_color_override("font_color",
		Color("f1aea3") if failed else Color("d3dfcb"))
	_sync_status()


## Expanding the tray never hides a save error or alters any world state.
func fit_units(unit: float) -> void:
	if is_equal_approx(_unit, unit):
		return
	_unit = unit
	for side in ["left", "right", "top", "bottom"]:
		_margins.add_theme_constant_override("margin_" + side, roundi(4 * unit))
	for label in [_material, _count, _ability, _mouth, _target, _status]:
		label.add_theme_font_size_override("font_size", roundi(14 * unit))
	_energy.custom_minimum_size = Vector2(58, 20) * unit
	_energy.add_theme_font_size_override("font_size", roundi(12 * unit))
	_charge.add_theme_font_size_override("font_size", roundi(12 * unit))
	_charge.add_theme_constant_override("outline_size", maxi(1, roundi(2 * unit)))
	for button in [_save, _nap]:
		button.custom_minimum_size = Vector2.ONE * 44 * unit
		button.add_theme_constant_override("icon_max_width", roundi(22 * unit))
	_first_steps.fit_units(unit)


## Long help scrolls rather than pushing the save controls off a short screen.
func fit_height(available: float) -> void:
	details.custom_minimum_size.y = minf(
		_details_content.get_combined_minimum_size().y, maxf(0, available * 0.35))


func _sync_status() -> void:
	if _status != null:
		_status.visible = _failed or (details.visible and not _status.text.is_empty())
