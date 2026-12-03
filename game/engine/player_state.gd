class_name PlayerState
extends RefCounted
var free_copies := {}
var next_exploit: Array[Dictionary] = []

var index := 0
var display_name := "Player"
var is_ai := false
var ai_profile := "tempo"
var ai_level := -1
var command_aspect := ""
var leader: CardInst
var support_leader: CardInst
var base: CardInst
var deck: Array = []
var hand: Array = []
var discard: Array = []
var resources: Array = []
var units: Array = []          # CardInst in ground/space
var out_of_round := false      # claimed initiative / a claimable token this round
var turn_done := false         # BURST turn mode
var force_token := false
var credits := 0
var credit_payment_priority := 0
var preferred_droid_payments: Array = []
var played_for_cost: Array[Dictionary] = []
var next_play_discounts: Array[Dictionary] = []
var next_unit_modifiers: Array[Dictionary] = []
var repeat_when_played_phase := -1
var repeat_when_played_count := 0
var base_hp_bonus := 0
var first_unit_experience := 0  # campaign treasure
var first_unit_shield := 0
var card_upgrades: Dictionary = {}  # Spotlight run: card id -> ["experience"|"shield"] on every copy
var hero_skin := ""


## Ready resources plus Credit tokens (each Credit can be defeated to pay 1).
func available() -> int:
	var game: Match = base.battle.get_ref() if base and base.battle else null
	return ready_resources() + spendable_credits() + (game.payment_droids(index).size() if game else 0)


func spendable_credits() -> int:
	if credits <= 0:
		return 0
	var game: Match = base.battle.get_ref() if base and base.battle else null
	return credits if game == null or game.can_use_credits(index) else 0


func ready_resources() -> int:
	var n := 0
	for r in resources:
		if not r.exhausted:
			n += 1
	return n


func leaders() -> Array[CardInst]:
	var result: Array[CardInst] = []
	if leader:
		result.append(leader)
	if support_leader:
		result.append(support_leader)
	return result


func units_in(arena: String) -> Array:
	var out: Array = []
	for u in units:
		if u.zone == arena:
			out.append(u)
	return out


## Aspect icons available for cost purposes: leader + base (a multiset).
func aspect_pool() -> Array:
	var out: Array = []
	for commander in leaders():
		out.append_array(commander.aspects())
	if base and base != leader:
		out.append_array(base.aspects())
	if not command_aspect.is_empty():
		out.append(command_aspect)
	for unit in units:
		if not unit.is_leader() and unit.has_constant("provides_aspects"):
			out.append_array(unit.aspects())
	return out


func base_max_hp() -> int:
	return base.max_hp() if base else 0


func base_remaining() -> int:
	return base.remaining_hp() if base else 0
