extends Control

@onready var turn_label: Label = $VBox/TurnLabel
@onready var top_card_label: Label = $VBox/TopCardLabel
@onready var draw_pile_label: Label = $VBox/DrawPileLabel
@onready var hand_container: HBoxContainer = $VBox/HandContainer
@onready var draw_button: Button = $VBox/Actions/DrawButton
@onready var status_label: Label = $VBox/StatusLabel
@onready var reveal_overlay: ColorRect = $RevealOverlay
@onready var major_arcana_container: HBoxContainer = $RevealOverlay/Center/Panel/MajorArcanaContainer
@onready var continue_button: Button = $RevealOverlay/Center/Panel/ContinueButton

const CARD_SIZE := Vector2(120, 180)

var local_player_id: int = 1
var _reveal_shown: bool = false
var _card_tooltip: PanelContainer
var _card_tooltip_label: Label


func _ready() -> void:
	reveal_overlay.visible = false
	draw_button.pressed.connect(_on_draw_pressed)
	continue_button.pressed.connect(_on_continue_pressed)

	GameManager.game_state.turn_changed.connect(_on_turn_changed)
	GameManager.game_state.game_over.connect(_on_game_over)
	_build_card_tooltip()

	# For local testing: if the game hasn't started, start a local test game.
	if GameManager.game_state.phase == GameState.Phase.WAITING_FOR_PLAYERS and not _is_networked():
		GameManager.start_local_test_game()

	_refresh_ui()
	_show_reveal_if_needed()


func _is_networked() -> bool:
	return multiplayer.multiplayer_peer != null


func _get_local_player_id() -> int:
	if _is_networked():
		return multiplayer.get_unique_id()
	# Hot-seat local test: act as the current turn player.
	return GameManager.game_state.get_current_turn_player_id()


func _build_card_tooltip() -> void:
	_card_tooltip = PanelContainer.new()
	_card_tooltip.visible = false
	_card_tooltip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_tooltip.z_index = 100
	_card_tooltip.custom_minimum_size = Vector2(240, 0)

	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.08, 0.1, 0.96)
	style.border_color = Color(0.9, 0.78, 0.45, 1.0)
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.set_content_margin_all(10)
	_card_tooltip.add_theme_stylebox_override("panel", style)

	_card_tooltip_label = Label.new()
	_card_tooltip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_tooltip_label.custom_minimum_size = Vector2(220, 0)
	_card_tooltip_label.add_theme_font_size_override("font_size", 14)
	_card_tooltip_label.add_theme_color_override("font_color", Color(1, 1, 1, 1))
	_card_tooltip.add_child(_card_tooltip_label)

	add_child(_card_tooltip)


func _show_card_tooltip(card: CardData, anchor: Control) -> void:
	if card == null or not card.is_major_arcana() or _card_tooltip == null:
		return
	_card_tooltip_label.text = CardEffects.get_rule_text(card)
	_card_tooltip.reset_size()
	var tooltip_size := _card_tooltip.get_combined_minimum_size()
	if tooltip_size.x < 240.0:
		tooltip_size.x = 240.0
	_card_tooltip.size = tooltip_size

	var anchor_rect := anchor.get_global_rect()
	var viewport_size := get_viewport_rect().size
	var pos := Vector2(
		anchor_rect.position.x + (anchor_rect.size.x - tooltip_size.x) * 0.5,
		anchor_rect.position.y - tooltip_size.y - 10.0
	)
	pos.x = clampf(pos.x, 8.0, maxf(8.0, viewport_size.x - tooltip_size.x - 8.0))
	if pos.y < 8.0:
		pos.y = anchor_rect.position.y + anchor_rect.size.y + 10.0
	pos.y = clampf(pos.y, 8.0, maxf(8.0, viewport_size.y - tooltip_size.y - 8.0))

	_card_tooltip.global_position = pos
	_card_tooltip.visible = true


func _hide_card_tooltip() -> void:
	if _card_tooltip != null:
		_card_tooltip.visible = false


func _refresh_ui() -> void:
	var state := GameManager.game_state
	local_player_id = _get_local_player_id()

	var current_id := state.get_current_turn_player_id()
	var current_player := state.get_player(current_id)
	var current_name := current_player.display_name if current_player != null else "Unknown"
	var is_my_turn := local_player_id == current_id
	turn_label.text = "Turn: %s (ID %d)%s" % [current_name, current_id, " - Your turn" if is_my_turn else ""]

	var top_card := state.deck.get_top_discard()
	if top_card != null:
		top_card_label.text = "Top card: %s" % top_card.get_display_name()
		var match_number := state.get_active_match_number()
		var match_suit := state.get_active_match_suit()
		var match_number_text := "Any" if match_number == -1 else str(match_number)
		var match_suit_text: String = str(CardData.SUIT_NAMES.get(match_suit, "None"))
		top_card_label.text += "\nActive match: Number=%s | Suit=%s" % [match_number_text, match_suit_text]
	else:
		top_card_label.text = "Top card: (none)"

	draw_pile_label.text = "Draw pile: %d | Discard pile: %d" % [
		state.deck.draw_pile_size(),
		state.deck.discard_pile_size(),
	]

	var my_player := state.get_player(local_player_id)
	_rebuild_hand(my_player, is_my_turn)
	_update_opponent_info(state)
	draw_button.disabled = not is_my_turn or state.phase == GameState.Phase.GAME_OVER


func _show_reveal_if_needed() -> void:
	var state := GameManager.game_state
	if _reveal_shown:
		return
	if state.phase == GameState.Phase.WAITING_FOR_PLAYERS:
		reveal_overlay.visible = false
		return

	_rebuild_major_arcana_display(state)
	reveal_overlay.visible = true
	_reveal_shown = true


func _on_continue_pressed() -> void:
	reveal_overlay.visible = false


func _update_opponent_info(state: GameState) -> void:
	# Show opponent hand count only (no card contents).
	for player in state.players:
		if player.peer_id == local_player_id:
			continue
		status_label.text = "Opponent: %s | Cards in hand: %d" % [player.display_name, player.get_hand_size()]
		return
	if status_label.text.begins_with("Opponent:"):
		status_label.text = "Status: Ready"


func _rebuild_major_arcana_display(state: GameState) -> void:
	_hide_card_tooltip()
	for child in major_arcana_container.get_children():
		child.queue_free()

	for major in state.deck.selected_major_arcanas:
		var card := CardData.create_major(major, 0)
		major_arcana_container.add_child(_create_card_visual(card, false, ""))

	if major_arcana_container.get_child_count() == 0:
		var empty_label := Label.new()
		empty_label.text = "No Major Arcana cards selected."
		major_arcana_container.add_child(empty_label)


func _rebuild_hand(player: PlayerState, is_my_turn: bool) -> void:
	_hide_card_tooltip()
	for child in hand_container.get_children():
		child.queue_free()

	if player == null:
		return

	for card in player.hand:
		var card_control := _create_card_visual(card, is_my_turn, card.id)
		hand_container.add_child(card_control)


func _resolve_card_texture_path(card: CardData) -> String:
	var direct_path := card.get_texture_path()
	if direct_path != "" and (ResourceLoader.exists(direct_path) or FileAccess.file_exists(direct_path)):
		return direct_path

	# Fallback: try to find a file by prefix in the expected folder.
	if card.is_major_arcana():
		var dir_path := "res://assets/cards/major_arcana"
		var prefix := "%d_" % card.get_major_arcana_number()
		return _find_texture_by_prefix(dir_path, prefix)

	var dir_path := "res://assets/cards/number"
	var prefix := "%d_%s" % [card.value, CardData.Suit.keys()[card.suit]]
	return _find_texture_by_prefix(dir_path, prefix)


func _find_texture_by_prefix(dir_path: String, prefix: String) -> String:
	var dir := DirAccess.open(dir_path)
	if dir == null:
		return ""
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if not dir.current_is_dir() and file_name.begins_with(prefix) and file_name.to_lower().ends_with(".png"):
			dir.list_dir_end()
			return dir_path + "/" + file_name
		file_name = dir.get_next()
	dir.list_dir_end()
	return ""


func _create_card_visual(card: CardData, clickable: bool, card_id: String) -> Control:
	var wrapper := PanelContainer.new()
	wrapper.custom_minimum_size = CARD_SIZE

	var button := TextureButton.new()
	button.custom_minimum_size = CARD_SIZE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
	button.ignore_texture_size = true

	var texture_path := _resolve_card_texture_path(card)
	if texture_path != "":
		if ResourceLoader.exists(texture_path):
			button.texture_normal = load(texture_path)
		elif FileAccess.file_exists(texture_path):
			var image := Image.load_from_file(ProjectSettings.globalize_path(texture_path))
			if image != null and not image.is_empty():
				button.texture_normal = ImageTexture.create_from_image(image)

	if card.is_major_arcana():
		button.mouse_entered.connect(func() -> void:
			button.self_modulate = Color(0.72, 0.72, 0.72, 1.0)
			_show_card_tooltip(card, button)
		)
		button.mouse_exited.connect(func() -> void:
			button.self_modulate = Color(1, 1, 1, 1)
			_hide_card_tooltip()
		)

	if clickable and card_id != "":
		button.pressed.connect(_on_card_pressed.bind(card_id))
	else:
		button.mouse_default_cursor_shape = Control.CURSOR_ARROW

	wrapper.add_child(button)
	return wrapper


func _on_card_pressed(card_id: String) -> void:
	if _is_networked():
		if multiplayer.is_server():
			GameManager.request_play_card(card_id)
		else:
			GameManager.request_play_card.rpc_id(1, card_id)
		return

	var result := GameManager.game_state.play_card(local_player_id, card_id)
	if not result.get("ok", false):
		status_label.text = "Play failed: %s" % result.get("error", "Unknown error")
		_refresh_ui()
		return

	status_label.text = "Played card."
	if result.get("game_over", false):
		return
	_refresh_ui()


func _on_draw_pressed() -> void:
	if _is_networked():
		if multiplayer.is_server():
			GameManager.request_draw_card()
		else:
			GameManager.request_draw_card.rpc_id(1)
		return

	var result := GameManager.game_state.draw_card_for_player(local_player_id)
	if not result.get("ok", false):
		status_label.text = "Draw failed: %s" % result.get("error", "Unknown error")
		return
	status_label.text = "Drew a card."
	_refresh_ui()


func _on_turn_changed(_player_id: int) -> void:
	_refresh_ui()
	_show_reveal_if_needed()


func _on_game_over(winner_id: int) -> void:
	var my_id := _get_local_player_id()
	if winner_id == my_id:
		status_label.text = "Game over! You won."
	else:
		status_label.text = "Game over! You lost. Winner: Player %d" % winner_id
	draw_button.disabled = true
	for child in hand_container.get_children():
		var button := child.find_child("", true, false)
		# Disable any buttons inside.
		for inner in child.get_children():
			if inner is TextureButton:
				(inner as TextureButton).disabled = true
