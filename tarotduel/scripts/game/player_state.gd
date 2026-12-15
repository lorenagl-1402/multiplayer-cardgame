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
