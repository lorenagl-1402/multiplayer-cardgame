class_name CardEffects
extends RefCounted

# Major Arcana effect definitions and resolution helpers.
# Effects resolve when the card is played, unless countered.
# Counter rules:
# - An identical Major Arcana copy can cancel the played Major Arcana.
# - Temperance can cancel any Major Arcana played against you.
# - Each action can receive only one response (no infinite chains).

enum EffectType {
	NONE,
	FOOL,
	MAGICIAN,
	EMPRESS,
	LOVERS,
	HANGED_MAN,
	DEATH,
	TEMPERANCE,
	DEVIL,
	JUDGEMENT,
}

const MAJOR_ARCANA_TO_EFFECT: Dictionary = {
	CardData.MajorArcana.THE_FOOL: EffectType.FOOL,
	CardData.MajorArcana.THE_MAGICIAN: EffectType.MAGICIAN,
	CardData.MajorArcana.THE_EMPRESS: EffectType.EMPRESS,
	CardData.MajorArcana.THE_LOVERS: EffectType.LOVERS,
	CardData.MajorArcana.THE_HANGED_MAN: EffectType.HANGED_MAN,
	CardData.MajorArcana.DEATH: EffectType.DEATH,
	CardData.MajorArcana.TEMPERANCE: EffectType.TEMPERANCE,
	CardData.MajorArcana.THE_DEVIL: EffectType.DEVIL,
	CardData.MajorArcana.JUDGEMENT: EffectType.JUDGEMENT,
}

# Human-readable rule text for UI/tooltips and implementation reference.
const EFFECT_RULES: Dictionary = {
	EffectType.FOOL: "The opponent randomly draws between 2 and 5 cards and loses their next turn.",
	EffectType.MAGICIAN: "Choose a suit and a number. The opponent must discard a card matching both. If they don't have one, they must draw 2 cards.",
	EffectType.EMPRESS: "Draw 3 cards and discard up to 2 cards from your hand immediately.",
	EffectType.LOVERS: "Both players reveal one randomly selected card from their hands. The player with the lower number draws 3 cards. In case of a tie, both players draw 2 cards.",
	EffectType.HANGED_MAN: "The opponent draws 2 cards and loses their next turn.",
	EffectType.DEATH: "The opponent discards 3 cards chosen by the player that used this card and draws 3 new ones. If they have fewer than 3 cards, they discard all of them and draw the same number of cards.",
	EffectType.TEMPERANCE: "Cancels the effect of any Major Arcana card played against you.",
	EffectType.DEVIL: "The opponent draws 2 cards and cannot use Major Arcana cards during their next two turns.",
	EffectType.JUDGEMENT: "The opponent reveals 2-5 randomly selected cards. You choose one card for them to discard. They then draw 2 cards.",
}


static func get_effect_type(card: CardData) -> EffectType:
	if card == null or not card.is_major_arcana():
		return EffectType.NONE
	return MAJOR_ARCANA_TO_EFFECT.get(card.major_arcana, EffectType.NONE)


static func get_rule_text(card: CardData) -> String:
	return EFFECT_RULES.get(get_effect_type(card), "")


static func can_be_countered_by_same_card(card: CardData) -> bool:
	# Any Major Arcana can be countered by an identical copy.
	return card != null and card.is_major_arcana()


static func can_be_countered_by_temperance(card: CardData) -> bool:
	# Temperance can cancel any Major Arcana played against you.
	return card != null and card.is_major_arcana() and get_effect_type(card) != EffectType.TEMPERANCE


static func is_counter_card(card: CardData) -> bool:
	return get_effect_type(card) == EffectType.TEMPERANCE


static func requires_target(card: CardData) -> bool:
	# In a 2-player game the target is always the opponent, but this helps future logic.
	var effect := get_effect_type(card)
	return effect in [
		EffectType.FOOL,
		EffectType.MAGICIAN,
		EffectType.LOVERS,
		EffectType.HANGED_MAN,
		EffectType.DEATH,
		EffectType.DEVIL,
		EffectType.JUDGEMENT,
	]


static func apply_effect(_effect_type: EffectType, _game_state, _source_player_id: int, _target_player_id: int) -> void:
	# TODO: Implement individual effects.
	# This will be called by the game flow once the effect is confirmed (not countered).
	pass
