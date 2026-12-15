class_name CardData
extends RefCounted

enum CardType {
	NUMBER,
	MAJOR_ARCANA,
}

enum Suit {
	WANDS,
	CUPS,
	SWORDS,
	PENTACLES,
	NONE,
}

enum MajorArcana {
	THE_FOOL,
	THE_MAGICIAN,
	THE_EMPRESS,
	THE_LOVERS,
	THE_HANGED_MAN,
	DEATH,
	TEMPERANCE,
	THE_DEVIL,
	JUDGEMENT,
	NONE,
}

const SUIT_NAMES: Dictionary = {
	Suit.WANDS: "Wands",
	Suit.CUPS: "Cups",
	Suit.SWORDS: "Swords",
	Suit.PENTACLES: "Pentacles",
	Suit.NONE: "None",
}

const MAJOR_ARCANA_NAMES: Dictionary = {
	MajorArcana.THE_FOOL: "The Fool",
	MajorArcana.THE_MAGICIAN: "The Magician",
	MajorArcana.THE_EMPRESS: "The Empress",
	MajorArcana.THE_LOVERS: "The Lovers",
	MajorArcana.THE_HANGED_MAN: "The Hanged Man",
	MajorArcana.DEATH: "Death",
	MajorArcana.TEMPERANCE: "Temperance",
	MajorArcana.THE_DEVIL: "The Devil",
	MajorArcana.JUDGEMENT: "Judgement",
	MajorArcana.NONE: "None",
}

# File name tokens used by card art assets (can be adjusted to match assets).
const MAJOR_ARCANA_ASSET_NAMES: Dictionary = {
	MajorArcana.THE_FOOL: "THEFOOL",
	MajorArcana.THE_MAGICIAN: "THEMAGICIAN",
	MajorArcana.THE_EMPRESS: "THEEMPRESS",
	MajorArcana.THE_LOVERS: "THELOVERS",
	MajorArcana.THE_HANGED_MAN: "THEHANGEDMAN",
	MajorArcana.DEATH: "DEATH",
	MajorArcana.TEMPERANCE: "TEMPERANCE",
	MajorArcana.THE_DEVIL: "THEDEVIL",
	MajorArcana.JUDGEMENT: "JUDGEMENT",
}

# Traditional tarot number (for display/reference).
const MAJOR_ARCANA_NUMBERS: Dictionary = {
	MajorArcana.THE_FOOL: 0,
	MajorArcana.THE_MAGICIAN: 1,
	MajorArcana.THE_EMPRESS: 3,
	MajorArcana.THE_LOVERS: 6,
	MajorArcana.THE_HANGED_MAN: 12,
	MajorArcana.DEATH: 13,
	MajorArcana.TEMPERANCE: 14,
	MajorArcana.THE_DEVIL: 15,
	MajorArcana.JUDGEMENT: 20,
	MajorArcana.NONE: -1,
}

# Match number used when a Major Arcana is on top of the discard pile.
# -1 means wild/blank (matches any number).
# From The Devil (XV) onward, counting restarts from 1.
const MAJOR_ARCANA_MATCH_NUMBERS: Dictionary = {
	MajorArcana.THE_FOOL: -1, # Wild/blank number
	MajorArcana.THE_MAGICIAN: 1,
	MajorArcana.THE_EMPRESS: 3,
	MajorArcana.THE_LOVERS: 6,
	MajorArcana.THE_HANGED_MAN: 12,
	MajorArcana.DEATH: 13,
	MajorArcana.TEMPERANCE: 14,
	MajorArcana.THE_DEVIL: 1, # XV -> restarts at 1
	MajorArcana.JUDGEMENT: 6, # XX -> restarts, maps to 6
	MajorArcana.NONE: -1,
}

var id: String = ""
var card_type: CardType = CardType.NUMBER
var suit: Suit = Suit.NONE
var value: int = 0 # 1-14 for number cards
var major_arcana: MajorArcana = MajorArcana.NONE


static func create_number(p_suit: Suit, p_value: int, p_copy_index: int = 0) -> CardData:
	var card := CardData.new()
	card.card_type = CardType.NUMBER
	card.suit = p_suit
	card.value = p_value
	card.major_arcana = MajorArcana.NONE
	card.id = "num_%s_%d_%d" % [Suit.keys()[p_suit].to_lower(), p_value, p_copy_index]
	return card


static func create_major(p_major_arcana: MajorArcana, p_copy_index: int = 0) -> CardData:
	var card := CardData.new()
	card.card_type = CardType.MAJOR_ARCANA
	card.suit = Suit.NONE
	card.value = 0
	card.major_arcana = p_major_arcana
	card.id = "major_%s_%d" % [MajorArcana.keys()[p_major_arcana].to_lower(), p_copy_index]
	return card


func is_major_arcana() -> bool:
	return card_type == CardType.MAJOR_ARCANA


func get_display_name() -> String:
	if is_major_arcana():
		return MAJOR_ARCANA_NAMES.get(major_arcana, "Unknown Major Arcana")
	return "%d of %s" % [value, SUIT_NAMES.get(suit, "Unknown Suit")]


func get_major_arcana_number() -> int:
	if not is_major_arcana():
		return -1
	return MAJOR_ARCANA_NUMBERS.get(major_arcana, -1)


func get_match_number() -> int:
	# For number cards, this is their value.
	# For major arcanas, this is the mapped match number (-1 = wild).
	if is_major_arcana():
		return MAJOR_ARCANA_MATCH_NUMBERS.get(major_arcana, -1)
	return value


func has_wild_match_number() -> bool:
	return get_match_number() == -1


func get_match_suit() -> Suit:
	# Major arcanas have no suit by default (Magician can set one via game state override).
	return suit


func get_texture_path() -> String:
	if is_major_arcana():
		var number := get_major_arcana_number()
		var token: String = MAJOR_ARCANA_ASSET_NAMES.get(major_arcana, "")
		if token == "":
			return ""
		return "res://assets/cards/major_arcana/%d_%s.png" % [number, token]
	return "res://assets/cards/number/%d_%s.png" % [value, Suit.keys()[suit]]


func to_dict() -> Dictionary:
	return {
		"id": id,
		"card_type": card_type,
		"suit": suit,
		"value": value,
		"major_arcana": major_arcana,
	}


static func from_dict(data: Dictionary) -> CardData:
	var card := CardData.new()
	card.id = str(data.get("id", ""))
	card.card_type = int(data.get("card_type", CardType.NUMBER)) as CardType
	card.suit = int(data.get("suit", Suit.NONE)) as Suit
	card.value = int(data.get("value", 0))
	card.major_arcana = int(data.get("major_arcana", MajorArcana.NONE)) as MajorArcana
	return card


func can_play_on(top_card: CardData, active_match_number: int = -2, active_match_suit: Suit = Suit.NONE) -> bool:
	if top_card == null:
		return true

	# Major Arcana can be played at any time.
	if is_major_arcana():
		return true

	# Number cards must match suit or value.
	if top_card.card_type == CardType.NUMBER:
		return suit == top_card.suit or value == top_card.value

	# Top card is a Major Arcana: match against the active match number/suit.
	# active_match_number: -2 = use top card default, -1 = wild/blank (any number), >=0 = specific number.
	# active_match_suit: NONE = no suit restriction (unless card has one).
	var match_number := top_card.get_match_number() if active_match_number == -2 else active_match_number
	var match_suit := top_card.get_match_suit() if active_match_suit == Suit.NONE else active_match_suit

	if match_number == -1:
		# Wild/blank number (The Fool): any number card can be played by number.
		# Suit can still match if an override suit exists.
		if match_suit == Suit.NONE:
			return true
		return suit == match_suit

	var number_matches := value == match_number
	var suit_matches := match_suit != Suit.NONE and suit == match_suit
	return number_matches or suit_matches
