class_name PlayerState
extends RefCounted

var peer_id: int = 0
var display_name: String = ""
var hand: Array[CardData] = []
var is_connected: bool = true

# Status effects applied by Major Arcana cards.
var skip_turns: int = 0
var major_arcana_block_turns: int = 0


func _init(p_peer_id: int = 0, p_display_name: String = "") -> void:
	peer_id = p_peer_id
	display_name = p_display_name


func add_card(card: CardData) -> void:
	if card == null:
		return
	hand.append(card)


func add_cards(cards: Array[CardData]) -> void:
	for card in cards:
		add_card(card)


func remove_card_by_id(card_id: String) -> CardData:
	for i in range(hand.size()):
		if hand[i].id == card_id:
			return hand.pop_at(i)
	return null


func has_card_id(card_id: String) -> bool:
	for card in hand:
		if card.id == card_id:
			return true
	return false


func get_card_by_id(card_id: String) -> CardData:
	for card in hand:
		if card.id == card_id:
			return card
	return null


func get_hand_size() -> int:
	return hand.size()


func has_won() -> bool:
	return hand.is_empty()


func can_play_major_arcana() -> bool:
	return major_arcana_block_turns <= 0


func consume_turn_restrictions_after_turn_end() -> void:
	# Called when the player's turn ends; decrement active turn-based restrictions.
	if major_arcana_block_turns > 0:
		major_arcana_block_turns -= 1


func to_dict(include_hand: bool = true) -> Dictionary:
	var hand_data: Array = []
	if include_hand:
		for card in hand:
			hand_data.append(card.to_dict())
	return {
		"peer_id": peer_id,
		"display_name": display_name,
		"is_connected": is_connected,
		"skip_turns": skip_turns,
		"major_arcana_block_turns": major_arcana_block_turns,
		"hand_count": hand.size(),
		"hand": hand_data,
	}


static func from_dict(data: Dictionary) -> PlayerState:
	var player := PlayerState.new(int(data.get("peer_id", 0)), str(data.get("display_name", "")))
	player.is_connected = bool(data.get("is_connected", true))
	player.skip_turns = int(data.get("skip_turns", 0))
	player.major_arcana_block_turns = int(data.get("major_arcana_block_turns", 0))
	var hand_data: Array = data.get("hand", [])
	for card_data in hand_data:
		if card_data is Dictionary:
			player.hand.append(CardData.from_dict(card_data))
	return player
