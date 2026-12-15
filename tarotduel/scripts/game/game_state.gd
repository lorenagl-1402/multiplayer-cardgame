class_name GameState
extends RefCounted

signal game_started
signal turn_changed(player_id: int)
signal game_over(winner_id: int)

const STARTING_HAND_SIZE: int = 7
const MIN_PLAYERS: int = 2
const MAX_PLAYERS: int = 2

enum Phase {
	WAITING_FOR_PLAYERS,
	STARTING,
	PLAYER_TURN,
	RESOLVING_EFFECT,
	AWAITING_COUNTER,
	GAME_OVER,
}

var phase: Phase = Phase.WAITING_FOR_PLAYERS
var players: Array[PlayerState] = []
var turn_order: Array[int] = []
var current_turn_index: int = 0
var deck: Deck = Deck.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()
var pending_effect_card: CardData = null
var pending_effect_source_id: int = -1
var pending_effect_target_id: int = -1
var winner_id: int = -1

# Active match override (used when a Major Arcana effect sets suit/number, e.g. The Magician).
# -2 means "use top card default". -1 means wild/blank.
var active_match_number: int = -2
var active_match_suit: CardData.Suit = CardData.Suit.NONE


func reset() -> void:
	phase = Phase.WAITING_FOR_PLAYERS
	players.clear()
	turn_order.clear()
	current_turn_index = 0
	deck = Deck.new()
	pending_effect_card = null
	pending_effect_source_id = -1
	pending_effect_target_id = -1
	winner_id = -1
	active_match_number = -2
	active_match_suit = CardData.Suit.NONE


func add_player(peer_id: int, display_name: String) -> PlayerState:
	var existing := get_player(peer_id)
	if existing != null:
		return existing
	var player := PlayerState.new(peer_id, display_name)
	players.append(player)
	return player


func get_player(peer_id: int) -> PlayerState:
	for player in players:
		if player.peer_id == peer_id:
			return player
	return null


func get_current_player() -> PlayerState:
	if turn_order.is_empty():
		return null
	var peer_id := turn_order[current_turn_index]
	return get_player(peer_id)


func can_start_game() -> bool:
	return players.size() >= MIN_PLAYERS and players.size() <= MAX_PLAYERS


func start_game(seed_value: int = 0) -> bool:
	if not can_start_game():
		return false

	phase = Phase.STARTING
	rng = RandomNumberGenerator.new()
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()

	deck.setup_new_game(rng)
	_deal_starting_hands()
	_reveal_initial_discard()
	_setup_turn_order()

	phase = Phase.PLAYER_TURN
	game_started.emit()
	turn_changed.emit(get_current_turn_player_id())
	return true


func get_current_turn_player_id() -> int:
	if turn_order.is_empty():
		return -1
	return turn_order[current_turn_index]


func advance_turn() -> void:
	if turn_order.is_empty():
		return

	# End the current player's turn (tick down turn-based restrictions).
	var current_player := get_current_player()
	if current_player != null:
		current_player.consume_turn_restrictions_after_turn_end()

	# Move to next player, skipping players who must lose turns.
	var attempts := 0
	while attempts < turn_order.size():
		current_turn_index = (current_turn_index + 1) % turn_order.size()
		var next_player := get_current_player()
		if next_player == null:
			break
		if next_player.skip_turns > 0:
			next_player.skip_turns -= 1
			attempts += 1
			continue
		break

	turn_changed.emit(get_current_turn_player_id())


func play_card(player_id: int, card_id: String) -> Dictionary:
	# Basic validation. Full effect/counter flow will be implemented later.
	if phase != Phase.PLAYER_TURN:
		return {"ok": false, "error": "Not in a playable phase."}
	if player_id != get_current_turn_player_id():
		return {"ok": false, "error": "It is not this player's turn."}

	var player := get_player(player_id)
	if player == null:
		return {"ok": false, "error": "Player not found."}

	var card := player.get_card_by_id(card_id)
	if card == null:
		return {"ok": false, "error": "Card not found in hand."}

	var top_card := deck.get_top_discard()
	if not card.can_play_on(top_card, active_match_number, active_match_suit):
		return {"ok": false, "error": "Card cannot be played on the current discard."}

	if card.is_major_arcana() and not player.can_play_major_arcana():
		return {"ok": false, "error": "This player cannot use Major Arcana cards right now."}

	player.remove_card_by_id(card_id)
	deck.add_to_discard(card)
	_update_active_match_after_play(card)

	# TODO: If Major Arcana, enter AWAITING_COUNTER / RESOLVING_EFFECT flow.
	# For now, resolve win check and advance turn.
	if player.has_won():
		_finish_game(player_id)
		return {"ok": true, "game_over": true, "winner_id": player_id}

	advance_turn()
	return {"ok": true, "game_over": false}


func draw_card_for_player(player_id: int) -> Dictionary:
	if phase != Phase.PLAYER_TURN:
		return {"ok": false, "error": "Not in a playable phase."}
	if player_id != get_current_turn_player_id():
		return {"ok": false, "error": "It is not this player's turn."}

	var player := get_player(player_id)
	if player == null:
		return {"ok": false, "error": "Player not found."}

	var card := deck.draw_card()
	if card == null:
		return {"ok": false, "error": "No cards available to draw."}

	player.add_card(card)
	advance_turn()
	return {"ok": true, "card_id": card.id}


func _deal_starting_hands() -> void:
	for i in range(STARTING_HAND_SIZE):
		for player in players:
			var card := deck.draw_card()
			if card != null:
				player.add_card(card)


func _reveal_initial_discard() -> void:
	# Reveal one card to start the discard pile.
	# If it is a Major Arcana, reshuffle it back and draw again.
	var max_attempts := 100
	var attempts := 0
	while attempts < max_attempts:
		var card := deck.draw_card()
		if card == null:
			return
		if card.is_major_arcana():
			# Put back and reshuffle until we get a number card.
			deck.draw_pile.insert(0, card)
			deck.shuffle_draw_pile(rng)
			attempts += 1
			continue
		deck.add_to_discard(card)
		return


func _setup_turn_order() -> void:
	turn_order.clear()
	for player in players:
		turn_order.append(player.peer_id)
	# Host/player order can be randomized later; keep deterministic for now.
	current_turn_index = 0


func _update_active_match_after_play(card: CardData) -> void:
	# Reset overrides; the top card's default match applies.
	# The Magician effect will set a chosen suit/number when resolved.
	active_match_number = -2
	active_match_suit = CardData.Suit.NONE

	if card == null:
		return

	# For Magician, default to its own match number (1) with no suit until effect resolves.
	# Future: when resolving Magician, call set_active_match(chosen_number, chosen_suit).
	if card.is_major_arcana() and card.major_arcana == CardData.MajorArcana.THE_MAGICIAN:
		active_match_number = card.get_match_number()
		active_match_suit = CardData.Suit.NONE


func set_active_match(match_number: int, match_suit: CardData.Suit = CardData.Suit.NONE) -> void:
	# Used by effects (e.g. The Magician) to define the required suit/number.
	active_match_number = match_number
	active_match_suit = match_suit


func get_active_match_number() -> int:
	var top := deck.get_top_discard()
	if active_match_number != -2:
		return active_match_number
	if top == null:
		return -2
	return top.get_match_number()


func get_active_match_suit() -> CardData.Suit:
	var top := deck.get_top_discard()
	if active_match_suit != CardData.Suit.NONE:
		return active_match_suit
	if top == null:
		return CardData.Suit.NONE
	return top.get_match_suit()


func _finish_game(p_winner_id: int) -> void:
	phase = Phase.GAME_OVER
	winner_id = p_winner_id
	game_over.emit(winner_id)


func to_dict() -> Dictionary:
	var players_data: Array = []
	for player in players:
		players_data.append(player.to_dict(true))
	return {
		"phase": phase,
		"players": players_data,
		"turn_order": turn_order,
		"current_turn_index": current_turn_index,
		"deck": deck.to_dict(),
		"active_match_number": active_match_number,
		"active_match_suit": active_match_suit,
		"winner_id": winner_id,
	}


func apply_dict(data: Dictionary) -> void:
	phase = int(data.get("phase", Phase.WAITING_FOR_PLAYERS)) as Phase
	current_turn_index = int(data.get("current_turn_index", 0))
	active_match_number = int(data.get("active_match_number", -2))
	active_match_suit = int(data.get("active_match_suit", CardData.Suit.NONE)) as CardData.Suit
	winner_id = int(data.get("winner_id", -1))

	turn_order.clear()
	var turn_data: Array = data.get("turn_order", [])
	for id_value in turn_data:
		turn_order.append(int(id_value))

	players.clear()
	var players_data: Array = data.get("players", [])
	for player_data in players_data:
		if player_data is Dictionary:
			players.append(PlayerState.from_dict(player_data))

	var deck_data: Dictionary = data.get("deck", {})
	deck = Deck.from_dict(deck_data)
