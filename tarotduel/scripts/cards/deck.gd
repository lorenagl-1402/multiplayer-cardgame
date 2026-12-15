class_name Deck
extends RefCounted

signal deck_emptied

# Full pool of major arcanas available for random selection at game start.
# Rules: 9 major arcana types exist, 5 are randomly selected each game,
# and 2 copies of each selected type are added (56 number + 10 major = 66 cards).
const MAJOR_ARCANA_POOL: Array[CardData.MajorArcana] = [
	CardData.MajorArcana.THE_FOOL,
	CardData.MajorArcana.THE_MAGICIAN,
	CardData.MajorArcana.THE_EMPRESS,
	CardData.MajorArcana.THE_LOVERS,
	CardData.MajorArcana.THE_HANGED_MAN,
	CardData.MajorArcana.DEATH,
	CardData.MajorArcana.TEMPERANCE,
	CardData.MajorArcana.THE_DEVIL,
	CardData.MajorArcana.JUDGEMENT,
]

const NUMBER_MIN_VALUE: int = 1
const NUMBER_MAX_VALUE: int = 14
const MAJOR_ARCANA_TYPES_PER_GAME: int = 5
const COPIES_PER_MAJOR_ARCANA: int = 2

var draw_pile: Array[CardData] = []
var discard_pile: Array[CardData] = []
var selected_major_arcanas: Array[CardData.MajorArcana] = []


func build_starting_deck(rng: RandomNumberGenerator = null) -> Array[CardData]:
	var cards: Array[CardData] = []
	selected_major_arcanas.clear()
	cards.append_array(_build_number_cards())
	cards.append_array(_build_major_arcana_cards(rng))
	return cards


func setup_new_game(rng: RandomNumberGenerator = null) -> void:
	draw_pile = build_starting_deck(rng)
	shuffle_draw_pile(rng)
	discard_pile.clear()


func shuffle_draw_pile(rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		draw_pile.shuffle()
		return
	# Fisher-Yates shuffle with provided RNG for deterministic multiplayer.
	for i in range(draw_pile.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: CardData = draw_pile[i]
		draw_pile[i] = draw_pile[j]
		draw_pile[j] = tmp


func draw_card() -> CardData:
	if draw_pile.is_empty():
		_reshuffle_discard_into_draw_pile()
	if draw_pile.is_empty():
		deck_emptied.emit()
		return null
	return draw_pile.pop_back()


func draw_cards(count: int) -> Array[CardData]:
	var cards: Array[CardData] = []
	for i in range(count):
		var card := draw_card()
		if card == null:
			break
		cards.append(card)
	return cards


func add_to_discard(card: CardData) -> void:
	if card == null:
		return
	discard_pile.append(card)


func get_top_discard() -> CardData:
	if discard_pile.is_empty():
		return null
	return discard_pile.back()


func peek_top_discard() -> CardData:
	return get_top_discard()


func is_empty() -> bool:
	return draw_pile.is_empty()


func draw_pile_size() -> int:
	return draw_pile.size()


func discard_pile_size() -> int:
	return discard_pile.size()


func _build_number_cards() -> Array[CardData]:
	var cards: Array[CardData] = []
	var suits: Array[CardData.Suit] = [
		CardData.Suit.WANDS,
		CardData.Suit.CUPS,
		CardData.Suit.SWORDS,
		CardData.Suit.PENTACLES,
	]
	for suit in suits:
		for value in range(NUMBER_MIN_VALUE, NUMBER_MAX_VALUE + 1):
			cards.append(CardData.create_number(suit, value, 0))
	return cards


func _build_major_arcana_cards(rng: RandomNumberGenerator = null) -> Array[CardData]:
	var cards: Array[CardData] = []
	var pool: Array[CardData.MajorArcana] = []
	pool.assign(MAJOR_ARCANA_POOL)
	_shuffle_major_pool(pool, rng)

	var selected_count := mini(MAJOR_ARCANA_TYPES_PER_GAME, pool.size())
	for i in range(selected_count):
		var major_type: CardData.MajorArcana = pool[i]
		selected_major_arcanas.append(major_type)
		for copy_index in range(COPIES_PER_MAJOR_ARCANA):
			cards.append(CardData.create_major(major_type, copy_index))
	return cards


func _shuffle_major_pool(pool: Array[CardData.MajorArcana], rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		pool.shuffle()
		return
	for i in range(pool.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: CardData.MajorArcana = pool[i]
		pool[i] = pool[j]
		pool[j] = tmp


func _reshuffle_discard_into_draw_pile(rng: RandomNumberGenerator = null) -> void:
	if discard_pile.size() <= 1:
		return
	var top_card: CardData = discard_pile.pop_back()
	draw_pile = discard_pile
	discard_pile = [top_card]
	shuffle_draw_pile(rng)


func to_dict() -> Dictionary:
	var draw_data: Array = []
	for card in draw_pile:
		draw_data.append(card.to_dict())
	var discard_data: Array = []
	for card in discard_pile:
		discard_data.append(card.to_dict())
	var selected_data: Array = []
	for major in selected_major_arcanas:
		selected_data.append(int(major))
	return {
		"draw_pile": draw_data,
		"discard_pile": discard_data,
		"selected_major_arcanas": selected_data,
	}


static func from_dict(data: Dictionary) -> Deck:
	var new_deck := Deck.new()
	var draw_data: Array = data.get("draw_pile", [])
	for card_data in draw_data:
		if card_data is Dictionary:
			new_deck.draw_pile.append(CardData.from_dict(card_data))
	var discard_data: Array = data.get("discard_pile", [])
	for card_data in discard_data:
		if card_data is Dictionary:
			new_deck.discard_pile.append(CardData.from_dict(card_data))
	var selected_data: Array = data.get("selected_major_arcanas", [])
	for major_value in selected_data:
		new_deck.selected_major_arcanas.append(int(major_value) as CardData.MajorArcana)
	return new_deck
