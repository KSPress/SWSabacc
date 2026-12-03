class_name ArenaLadder
extends RefCounted

const RANKS := ["Bronze", "Silver", "Gold", "Platinum", "Kyber"]
const WINS_PER_RANK := 3
const PROFILES := ["tempo", "aggressive", "tempo", "defensive", "tempo"]


static func tier(wins: int) -> int:
	return clampi(wins / WINS_PER_RANK, 0, RANKS.size() - 1)


static func standing(wins: int) -> String:
	var level := tier(wins)
	return "%s · %d/%d wins" % [RANKS[level], wins % WINS_PER_RANK, WINS_PER_RANK] if level < RANKS.size() - 1 \
		else "%s · %d wins" % [RANKS[level], wins]


static func record(profile: Dictionary, winner: int) -> void:
	if winner not in [0, 1, 2]:
		return
	var field: String = ["wins", "losses", "draws"][winner]
	profile[field] = int(profile.get(field, 0)) + 1


static func deck_problem(lib: CardLibrary, deck: Dictionary, cards: Array) -> String:
	var leader: String = deck.get("leader", "")
	var base: String = deck.get("base", "")
	if lib.get_card(leader).get("type") != "leader" or lib.get_card(base).get("type") != "base":
		return "Choose a Premier leader and base."
	var errors := DeckBuilder.validate(lib, RuleSet.premier(), leader, base, cards)
	return "" if errors.is_empty() else errors[0]


static func rival(lib: CardLibrary, decks: Array, wins: int) -> Dictionary:
	var pool := decks.filter(func(deck): return deck_problem(lib, deck, deck.get("list", Save.deck_list(deck))).is_empty())
	if pool.is_empty():
		return {}
	var rated := pool.map(func(deck): return {"deck": deck, "score": deck_strength(lib, deck)})
	rated.sort_custom(func(a, b):
		if a["score"] != b["score"]:
			return a["score"] < b["score"]
		return str(a["deck"].get("id", a["deck"]["leader"])) < str(b["deck"].get("id", b["deck"]["leader"])))
	var level := tier(wins)
	var start := floori(float(level * pool.size()) / RANKS.size())
	var stop := maxi(start + 1, floori(float((level + 1) * pool.size()) / RANKS.size()))
	return rated[start + wins % (stop - start)]["deck"]


## Sort Premier opponents by how reliably they can put units on the table on curve.
static func deck_strength(lib: CardLibrary, deck: Dictionary) -> float:
	var cards: Array = deck.get("list", Save.deck_list(deck))
	var aspects: Array = lib.get_card(deck["leader"]).get("aspects", []) + lib.get_card(deck["base"]).get("aspects", [])
	var result := 0.0
	for id in cards:
		var card := lib.get_card(id)
		var available := aspects.duplicate()
		var cost := int(card["cost"])
		for aspect in card["aspects"]:
			if aspect in available:
				available.erase(aspect)
			else:
				cost += 2
				result -= 0.6
		if card["type"] == "unit":
			result += 1.2 if cost <= 3 else (0.4 if cost <= 5 else 0.0)
		if cost >= 8:
			result -= 0.3
	return result / maxf(1, cards.size())
