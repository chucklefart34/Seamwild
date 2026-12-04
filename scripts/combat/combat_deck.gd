class_name CombatDeck
extends RefCounted
## Draw pile, hand and discard for a single combat. The run's permanent deck is never mutated.

var draw_pile: Array[CardData] = []
var hand: Array[CardData] = []
var discard: Array[CardData] = []
var _rng: RandomNumberGenerator


func setup(cards: Array[CardData], rng: RandomNumberGenerator) -> void:
	_rng = rng
	draw_pile.clear()
	draw_pile.append_array(cards)
	hand.clear()
	discard.clear()
	_shuffle(draw_pile)


## Draws up to `count` cards (stops at hand_limit). Reshuffles the discard when the pile empties.
## Returns how many were drawn.
func draw(count: int, hand_limit: int) -> int:
	var drawn: int = 0
	for i: int in count:
		if hand.size() >= hand_limit:
			break
		if draw_pile.is_empty():
			if discard.is_empty():
				break
			draw_pile.append_array(discard)
			discard.clear()
			_shuffle(draw_pile)
		hand.append(draw_pile.pop_back())
		drawn += 1
	return drawn


func discard_hand() -> void:
	discard.append_array(hand)
	hand.clear()


func _shuffle(cards: Array[CardData]) -> void:
	# Fisher–Yates with the combat's seeded RNG (Array.shuffle() would use the global RNG).
	for i: int in range(cards.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: CardData = cards[i]
		cards[i] = cards[j]
		cards[j] = tmp
