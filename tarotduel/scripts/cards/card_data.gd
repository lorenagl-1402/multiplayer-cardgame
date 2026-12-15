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


func can_play_on(top_card: CardData) -> bool:
	if top_card == null:
		return true
	# Major Arcana can be played at any time.
	if is_major_arcana():
		return true
	# Number cards must match suit or value.
	if card_type == CardType.NUMBER and top_card.card_type == CardType.NUMBER:
		return suit == top_card.suit or value == top_card.value
	# A number card can be played on a major arcana only by matching? 
	# By default we allow matching by suit/value when applicable; majors have no suit/value.
	# TODO: Confirm rule for playing a number card on top of a major arcana.
	return false
