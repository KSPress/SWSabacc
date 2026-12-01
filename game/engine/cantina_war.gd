extends RefCounted

const CAPTURE_CREDITS := 10
const TABLE_VERSION := 2
const BACK := 9
const DECK_SIZE := 8
const UNLOCK_CHAPTER := "ep4_ch1_tatooine"


static func deal(seed_value: int) -> Dictionary:
	var decks := shuffle_decks(seed_value)
	return resolve(decks[0], decks[1], seed_value)


static func shuffle_decks(seed_value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var decks := [range(1, DECK_SIZE + 1), range(1, DECK_SIZE + 1)]
	for deck in decks:
		_shuffle(deck, rng)
	return decks


static func resolve(player: Array, gambler: Array, seed_value := 0) -> Dictionary:
	var decks := [player.duplicate(), gambler.duplicate()]
	var pot := [[], []]
	var reveals: Array = []
	var winner := -1
	while not decks[0].is_empty() and not decks[1].is_empty():
		var cards := [int(decks[0].pop_front()), int(decks[1].pop_front())]
		for side in 2:
			pot[side].append(cards[side])
		if cards[0] != cards[1]:
			winner = 0 if cards[0] > cards[1] else 1
			reveals.append(_reveal(decks, cards, "%d vs %d" % cards))
			break
		reveals.append(_reveal(decks, cards, "%d vs %d · War" % cards))
		if decks[0].is_empty() or decks[1].is_empty():
			if decks[0].size() != decks[1].size():
				winner = 0 if decks[1].is_empty() else 1
			break
		var down := [mini(3, decks[0].size() - 1), mini(3, decks[1].size() - 1)]
		for stage in 3:
			var burned := [0, 0]
			for side in 2:
				if stage < down[side]:
					pot[side].append(decks[side].pop_front())
					burned[side] = BACK
			if burned != [0, 0]:
				reveals.append(_reveal(decks, burned, "War · Face-down cards"))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var captured := 0
	if winner >= 0:
		captured = pot[1 - winner].size()
		decks[winner].append_array(pot[0])
		decks[winner].append_array(pot[1])
		_shuffle(decks[winner], rng)
	else:
		for side in 2:
			decks[side].append_array(pot[side])
			_shuffle(decks[side], rng)
	return {"winner": winner, "captured": captured, "delta": captured * CAPTURE_CREDITS if winner == 0 else 0,
		"reveals": reveals, "decks": decks}


static func _shuffle(deck: Array, rng: RandomNumberGenerator) -> void:
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var value: int = deck[i]
		deck[i] = deck[j]
		deck[j] = value


static func _reveal(decks: Array, cards: Array, caption: String) -> Dictionary:
	return {"cards": cards, "caption": caption, "remaining": [decks[0].size(), decks[1].size()]}
