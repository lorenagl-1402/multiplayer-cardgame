extends Control

@onready var turn_label: Label = $VBox/TurnLabel
@onready var top_card_label: Label = $VBox/TopCardLabel
@onready var draw_pile_label: Label = $VBox/DrawPileLabel
@onready var hand_container: HBoxContainer = $VBox/HandContainer
@onready var draw_button: Button = $VBox/Actions/DrawButton
@onready var status_label: Label = $VBox/StatusLabel

var local_player_id: int = 1


func _ready() -> void:
	draw_button.pressed.connect(_on_draw_pressed)

	GameManager.game_state.turn_changed.connect(_on_turn_changed)
	GameManager.game_state.game_over.connect(_on_game_over)

	# For local testing: if the game hasn't started, start a local test game.
	if GameManager.game_state.phase == GameState.Phase.WAITING_FOR_PLAYERS:
		GameManager.start_local_test_game()

	_refresh_ui()


func _refresh_ui() -> void:
	var state := GameManager.game_state
	var current_id := state.get_current_turn_player_id()
	local_player_id = current_id

	var current_player := state.get_player(current_id)
	var player_name := current_player.display_name if current_player != null else "Unknown"
	turn_label.text = "Turn: %s (ID %d)" % [player_name, current_id]

	var top_card := state.deck.get_top_discard()
	if top_card != null:
		top_card_label.text = "Top card: %s" % top_card.get_display_name()
		var match_number := state.get_active_match_number()
		var match_suit := state.get_active_match_suit()
		var match_number_text := "Any" if match_number == -1 else str(match_number)
		var match_suit_text := CardData.SUIT_NAMES.get(match_suit, "None")
		top_card_label.text += "\nActive match: Number=%s | Suit=%s" % [match_number_text, match_suit_text]
	else:
		top_card_label.text = "Top card: (none)"

	draw_pile_label.text = "Draw pile: %d | Discard pile: %d" % [
		state.deck.draw_pile_size(),
		state.deck.discard_pile_size(),
	]

	_rebuild_hand(current_player)


func _rebuild_hand(player: PlayerState) -> void:
	for child in hand_container.get_children():
		child.queue_free()

	if player == null:
		return

	for card in player.hand:
		var button := Button.new()
		button.text = card.get_display_name()
		button.tooltip_text = card.id
		button.pressed.connect(_on_card_pressed.bind(card.id))
		hand_container.add_child(button)


func _on_card_pressed(card_id: String) -> void:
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
	var result := GameManager.game_state.draw_card_for_player(local_player_id)
	if not result.get("ok", false):
		status_label.text = "Draw failed: %s" % result.get("error", "Unknown error")
		return
	status_label.text = "Drew a card."
	_refresh_ui()


func _on_turn_changed(_player_id: int) -> void:
	_refresh_ui()


func _on_game_over(winner_id: int) -> void:
	status_label.text = "Game over! Winner: Player %d" % winner_id
	draw_button.disabled = true
	for child in hand_container.get_children():
		if child is Button:
			child.disabled = true
