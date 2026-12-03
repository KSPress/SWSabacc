class_name ConquestGalaxy
extends RefCounted

const PLAYER_FACTIONS := 3
const SHADOW_COLLECTIVE := PLAYER_FACTIONS
const ANCIENT_SITH := 4
const FACTIONS := [
	{"name": "Empire", "leader": "SOR_010", "base": "SOR_023", "home": "Coruscant", "trait": "imperial", "emblem": "galactic_empire", "color": Color.WHITE},
	{"name": "Rebels", "leader": "SOR_005", "base": "SOR_029", "home": "Yavin", "trait": "rebel", "emblem": "rebel_alliance", "color": Color("#ff9d41")},
	{"name": "Hutts", "leader": "LAW_015", "base": "LAW_023", "home": "Nal Hutta", "trait": "underworld", "emblem": "fett_crest", "color": Color("#63d88c")},
	{"name": "Shadow Collective", "leader": "TS26_003", "home": "", "trait": "underworld", "color": Color("#c3aaf6")},
	{"name": "Ancient Sith", "leader": "LOF_017", "home": "", "trait": "sith", "color": Color("#f46776")},
]
const LOCAL_CONTROL := {
	"Kamino": {"name": "Republic", "emblem": "galactic_republic", "color": Color("#f0525e")},
	"Geonosis": {"name": "Separatists", "emblem": "separatists", "color": Color("#68a5ff")},
}
const NEUTRAL := {"name": "Neutral", "color": Color("#9ca9b3")}
const FACTION_ICONS := ["empire", "rebels", "hutts", "shadow-raiders", "ancient-sith"]
const PLANET_ICONS := {
	"Bespin": "bespin", "Dathomir": "dathomir", "Kashyyyk": "kashyyyk", "Mandalore": "mandalore",
	"Naboo": "naboo", "Tatooine": "tatooine", "Geonosis": "separatists", "Kamino": "republic",
}

# World coordinates are in pixels on the supplied 1280 × 960 map.
const WORLDS := {
	"Coruscant": Vector2(592, 404), "Yavin": Vector2(899, 223), "Nal Hutta": Vector2(1127, 493),
	"Corellia": Vector2(702, 490), "Naboo": Vector2(907, 731), "Geonosis": Vector2(1110, 746),
	"Kamino": Vector2(1217, 588), "Mandalore": Vector2(903, 184),
	"Kuat": Vector2(734, 467), "Kashyyyk": Vector2(1030, 416), "Kessel": Vector2(1188, 376),
	"Scarif": Vector2(1101, 656), "Hoth": Vector2(609, 824), "Endor": Vector2(454, 652),
	"Tatooine": Vector2(1094, 710), "Dathomir": Vector2(885, 107),
	"Bespin": Vector2(611, 805), "Mustafar": Vector2(681, 838), "Fondor": Vector2(647, 610),
	"Lothal": Vector2(1200, 285), "Mon Cala": Vector2(1170, 261), "Felucia": Vector2(1081, 256),
	"Jakku": Vector2(483, 586), "Crait": Vector2(885, 833), "Dagobah": Vector2(772, 875),
	"Utapau": Vector2(746, 900), "Ryloth": Vector2(1080, 771), "Eriadu": Vector2(749, 802),
	"Taris": Vector2(934, 138), "Alderaan": Vector2(708, 410), "Jedha": Vector2(430, 410),
	"Onderon": Vector2(832, 379),
	"Sullust": Vector2(732, 772), "Umbara": Vector2(964, 440), "Tantiss": Vector2(837, 292),
}

const SPECIALTIES := {
	"Geonosis": "separatist", "Kamino": "clone", "Mandalore": "mandalorian",
	"Tatooine": "tusken", "Kashyyyk": "wookiee", "Kuat": "imperial", "Kessel": "underworld", "Dathomir": "night",
}

const NATIVE_RECRUITS := {
	"Tatooine": {"native_tusken": "Tusken Raiders", "native_jawa": "Jawas and sandcrawlers"},
	"Kashyyyk": {"native_wookiee": "Wookiees", "native_wookiee_vehicle": "Wookiee vehicles"},
	"Geonosis": {"native_battle_droid": "Separatist battle droids and vehicles"},
	"Kamino": {"native_clone": "Clone veterans", "native_republic_vehicle": "Republic vehicles"},
	"Naboo": {"native_naboo": "Naboo security and starfighters", "native_gungan": "Gungan forces"},
	"Dathomir": {"native_nightsister": "Nightsisters"},
	"Bespin": {"native_bespin": "Cloud City patrols and smugglers", "native_bounty_hunter": "Bounty hunters and ships"},
	"Mandalore": {"native_mandalorian": "Mandalorian warriors and ships"},
}
const THEMED_WORLDS := ["Jedha", "Tantiss", "Jakku"]
const THEMED_RECRUITS := {
	"Jedha": "Rogue One forces", "Tantiss": "The Bad Batch forces", "Jakku": "Sequel trilogy forces",
}
const THEMED_LEADERS := {
	"Mandalore": {
		0: ["Gar Saxon", "Moff Gideon"],
		1: ["The Mandalorian", "Bo-Katan Kryze", "Sabine Wren"],
	},
	"Jedha": {
		0: ["Director Krennic"],
		1: ["Jyn Erso", "Cassian Andor", "Chirrut Îmwe", "Saw Gerrera"],
	},
	"Tantiss": {
		0: ["Doctor Hemlock"],
		1: ["Hunter", "Omega"],
	},
	"Jakku": {
		0: ["Kylo Ren", "Supreme Leader Snoke", "General Hux", "Captain Phasma", "Major Vonreg"],
		1: ["Rey", "Finn", "Poe Dameron"],
	},
}
const JEDHA_REBEL_SUPPORT := ["SOR_158", "LAW_119", "JTL_070", "JTL_260"]
const JEDHA_REBELS := ["Cassian Andor", "Jyn Erso", "Chirrut Îmwe", "Baze Malbus", "Bodhi Rook",
	"K-2SO", "K-2S0", "Saw Gerrera", "Saw Gerrera's U-Wing", "Partisan Insurgent", "Honor-Bound Partisan",
	"Partisan Infantry", "Partisan U-Wing", "U-Wing Reinforcement", "Scarif Lieutenant", "Galen Erso"]
const JEDHA_EMPIRE := ["Director Krennic", "Death Trooper", "Death Trooper Squad", "Death Star Stormtrooper",
	"Seasoned Shoretrooper", "Beach Patrol AT-ACT", "Persecutor", "Galen Erso"]
const MANDALORE_SUPPORT := ["ASH_097", "ASH_048", "JTL_188", "SHD_242", "ASH_062", "ASH_063",
	"ASH_064", "ASH_079", "ASH_169", "ASH_135", "ASH_203", "ASH_263", "ASH_114"]
const TANTISS_REBELS := ["Hunter", "Omega", "Tech", "Wrecker", "Echo", "Crosshair", "The Marauder"]
const TANTISS_EMPIRE := ["Doctor Hemlock", "Scorch", "Crosshair", "Nala Se", "Vice Admiral Rampart", "Rampart"]
const TANTISS_SUPPORT := ["TWI_144", "TWI_168", "TS26_069"]
# These official prints depict the two eras but use Sith or Nihil instead of an era trait.
const ANCIENT_SITH_PRINTS := ["LOF_234", "LOF_238", "LOF_182", "LOF_131", "LOF_130", "LOF_138",
	"SEC_244", "SEC_035", "SEC_188", "SEC_238", "SEC_028", "LAW_209", "LAW_086", "HMW_055"]
const SHADOW_COLLECTIVE_PRINTS := ["HMW_204", "LAW_054", "SHD_090", "LOF_140"]
const FACTION_RECRUITS := {
	"Lothal": {
		0: {"native_lothal_imperial": "Lothal Imperial forces"},
		1: {"native_spectre": "The Spectres"},
	},
	"Endor": {
		0: {"native_death_star": "Death Star and Tempest forces"},
		1: {"native_ewok": "Ewok warriors"},
	},
}
const LOCAL_UNIT_PRINTS := {
	"native_lothal_imperial": ["IC27_024", "SEC_136", "SOR_180", "JTL_163"],
	"native_death_star": ["SOR_128", "SOR_083", "SHD_085", "SOR_084", "ASH_143", "JTL_107", "SOR_232"],
	"native_bespin": ["SOR_063", "LAW_108"],
}
const LOCAL_CATALOG_TRAITS := {
	"native_bounty_hunter": ["underworld"], "native_nightsister": ["night", "nightsister"],
	"native_spectre": ["spectre"], "native_wookiee": ["wookiee"],
	"native_jawa": ["jawa"], "native_tusken": ["tusken"], "native_ewok": ["ewok"],
}
const LOCAL_SUPPORT_PRINTS := {
	"native_bespin": ["LAW_111", "SOR_214", "SHD_123", "SHD_228", "LAW_169"],
	"native_nightsister": ["ASH_104"],
	"native_spectre": ["ASH_114"],
	"native_lothal_imperial": ["LAW_003", "SEC_011", "SOR_115", "LAW_076", "JTL_163"],
	"native_death_star": ["JTL_260", "HMW_206"],
	"native_ewok": ["HMW_193"],
	"native_wookiee": ["HMW_127", "SHD_205"],
	"native_tusken": ["HMW_240"],
	"native_clone": ["TWI_051", "TWI_102", "TWI_129", "TWI_169", "TWI_200", "TWI_251", "TS26_069"],
}
const LOCAL_VARIANTS := {
	"Dathomir": {0: ["LOF_005"], 1: ["HMW_001"]},
	"Endor": {0: ["SOR_007", "HMW_004"], 1: ["HMW_014"]},
	"Kamino": {0: ["HMW_003"], 1: ["SHD_009", "TS26_006", "HMW_006"]},
}
const OUT_OF_ERA_UNDERWORLD_LEADERS := ["LAW_004", "TWI_016", "TWI_009", "SEC_018", "TS26_003", "TS26_005", "ASH_012"]

# Planet-specific recruitment supplements each faction's home roster.
const REGIONAL_COMMANDERS := {
	"Coruscant": {0: ["SOR_006", "SEC_006", "SEC_014"]},
	"Yavin": {1: ["SOR_009", "LAW_010", "IBH_001", "SOR_018", "LAW_005"]},
	"Nal Hutta": {2: ["SOR_012", "SHD_010", "HMW_015"]},
	"Corellia": {0: ["SOR_002"], 1: ["JTL_017", "SEC_015"], 2: ["SOR_017", "LAW_017", "SHD_013", "JTL_015"]},
	"Naboo": {0: ["SOR_011", "LOF_014"], 1: ["LAW_006"], 2: ["LAW_014"]},
	"Kuat": {0: ["JTL_005"]},
	"Kashyyyk": {1: ["HMW_009"], 2: ["SOR_003", "LAW_013"]},
	"Kessel": {2: ["SEC_007", "SHD_015"]},
	"Scarif": {0: ["SOR_001", "LAW_008"], 1: ["SOR_013", "SEC_012"]},
	"Hoth": {1: ["JTL_008"]},
	"Tatooine": {2: ["SOR_015", "LAW_007", "JTL_009"]},
	"Lothal": {0: ["SOR_016", "JTL_002", "SEC_011"], 1: ["SOR_008", "LAW_009", "LOF_004"]},
	"Mon Cala": {1: ["JTL_016"]},
	"Felucia": {2: ["SHD_005"]},
	"Alderaan": {1: ["SEC_013"]},
	"Fondor": {0: ["SEC_010"]},
}
const LOCAL_COMMANDERS := {
	"Bespin": ["JTL_003", "LAW_018", "SHD_017"],
}
const LATER_OR_EARLIER_TRAITS := ["first order", "resistance", "new republic", "high republic", "old republic", "sith eternal"]
const ERA_NAMED_UNITS := [
	"0-0-0", "2-1B Surgical Droid", "4-LOM", "A'Koba", "Admiral Ackbar", "Admiral Motti", "Admiral Ozzel",
	"Admiral Piett", "Alexsandr Kallus", "Bail Organa", "Ben Kenobi", "Bib Fortuna", "Biggs Darklighter",
	"Boba Fett", "Bodhi Rook", "Bossk", "BT-1", "C-3PO", "Cassian Andor", "Cham Syndulla", "Chewbacca",
	"Chirrut Îmwe", "Chopper", "Colonel Yularen", "Crix Madine", "Darth Vader", "Dedra Meero", "Dengar",
	"Director Krennic", "Doctor Aphra", "Dryden Vos", "Eighth Brother", "Emperor Palpatine", "Enfys Nest",
	"Ezra Bridger", "Fenn Rau", "Fifth Brother", "Gar Saxon", "General Dodonna", "General Draven",
	"General Rieekan", "General Tagge", "General Veers", "Grand Admiral Thrawn", "Grand Inquisitor",
	"Grand Moff Tarkin", "Greedo", "Han Solo", "Hera Syndulla", "Highsinger", "Hondo Ohnaka", "IG-88",
	"Iden Versio", "Jabba the Hutt", "Jyn Erso", "K-2SO", "K-2S0", "Kanan Jarrus", "Ketsu Onyo",
	"King Grakchawwaa", "Krrsantan", "L3-37", "Lando Calrissian", "Leia Organa", "Lieutenant Childsen",
	"Luke Skywalker", "Luthen Rael", "Major Partagaz", "Mas Amedda", "Max Rebo", "Merrin", "Moff Jerjerrod", "Morgan Elsbeth", "Jar Jar Binks",
	"Mon Mothma", "Owen Lars", "Qi'ra", "R2-D2", "R5-D4", "Rex", "Rio Durant", "Ryder Azadi",
	"Sabine Wren", "Salacious Crumb", "Saw Gerrera", "Seventh Sister", "Sly Moore", "Syril Karn",
	"Tarfful", "Teeka", "The Chieftain", "The Ghost", "Phantom", "Third Sister", "Tobias Beckett", "Urrr'k", "Vaneé", "Vel Sartha",
	"Wedge Antilles", "Wicket", "Wolffe", "Yanna", "Zeb Orrelios", "Arihnda Pryce", "Chief Chirpa", "Teebo",
]
const ERA_EXCLUDED_PRINTS := [
	"HMW_225", "TWI_211", "ASH_033", "ASH_060", "ASH_158",
]
const FULL_SIZE := 32
const HOME_NAMES := {"Yavin": "Yavin 4"}
const LEGACY_ORBITAL_ART := {"Kessel": "kessel", "Mustafar": "mustafar", "Felucia": "felucia"}


static func display_name(world: String) -> String:
	return HOME_NAMES.get(world, world)


static func territory_identity(world: String, owner: int) -> Dictionary:
	return FACTIONS[owner] if owner >= 0 else LOCAL_CONTROL.get(world, NEUTRAL)


static func planet_icon(world: String, owner: int) -> String:
	match world:
		"Endor", "Lothal":
			return world.to_lower() + ("-empire" if owner == 0 else "-rebels")
		"Mandalore":
			if owner == 2:
				return "shadow-collective"
	return PLANET_ICONS.get(world, "")


static func territory_icon(world: String, owner: int) -> String:
	var local := planet_icon(world, owner)
	return local if not local.is_empty() else (FACTION_ICONS[owner] if owner >= 0 else "")


static func worlds_for_size(count: int) -> Array:
	var worlds := WORLDS.keys().slice(0, count)
	if count == FULL_SIZE:
		worlds[worlds.find("Crait")] = "Sullust"
		worlds[worlds.find("Taris")] = "Umbara"
		worlds[worlds.find("Utapau")] = "Tantiss"
	return worlds


static func roll_worlds(count: int, seed_value: int) -> Array:
	var available := worlds_for_size(FULL_SIZE)
	if count >= available.size():
		return available
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var homes := FACTIONS.slice(0, PLAYER_FACTIONS).map(func(faction): return faction["home"])
	var selected := homes.duplicate()
	# Every faction can expand without first having to fight another homeworld.
	for home in homes:
		var neighbors := []
		for lane in LANES:
			if lane[0] == home and lane[1] not in homes:
				neighbors.append(lane[1])
			elif lane[1] == home and lane[0] not in homes:
				neighbors.append(lane[0])
		var opening: String = neighbors[rng.randi_range(0, neighbors.size() - 1)]
		if opening not in selected:
			selected.append(opening)
	var specialties := available.filter(func(world): return not planet_icon(world, -1).is_empty())
	var special_count := selected.filter(func(world): return world in specialties).size()
	while selected.size() < count:
		var pool := specialties if special_count < 2 else available
		var candidates := pool.filter(func(world): return world not in selected)
		var world: String = candidates[rng.randi_range(0, candidates.size() - 1)]
		selected.append(world)
		special_count += int(world in specialties)
	return available.filter(func(world): return world in selected)


static func supplied_planet(world: String) -> Texture2D:
	var path := "res://assets/conquest/planets/%s.png" % world.to_lower().replace(" ", "-")
	return load(path) as Texture2D if ResourceLoader.exists(path, "Texture2D") else null


static func leader_variants(lib: CardLibrary, faction: int, world := "", starters := false) -> Array:
	var original := lib.get_card(FACTIONS[faction]["leader"])
	var local: Array = LOCAL_COMMANDERS.get(world, [])
	var local_alignment: Array = LOCAL_VARIANTS.get(world, {}).get(faction, [])
	var rosters := native_recruits(world, faction)
	var found := []
	for id in lib.cards:
		var card := lib.get_card(id)
		if card.get("type") != "leader" or card.get("custom", false):
			continue
		var eligible: bool = card["name"] == original["name"] and (starters or world == FACTIONS[faction]["home"])
		if faction >= PLAYER_FACTIONS:
			eligible = not starters and raider_leader(card, faction)
		elif not starters and world in THEMED_LEADERS:
			eligible = _themed_leader(card, faction, world)
		elif not starters:
			eligible = eligible or id in REGIONAL_COMMANDERS.get(world, {}).get(faction, []) or id in local or id in local_alignment
			if not eligible:
				eligible = rosters.keys().any(func(roster):
					return not roster in ["native_nightsister", "native_clone", "native_mandalorian"] and local_catalog_match(card, roster))
		if eligible:
			found.append(id)
	found.sort_custom(func(a, b):
		return "%s %s" % [lib.get_card(a)["name"], lib.get_card(a).get("subtitle", "")] \
			< "%s %s" % [lib.get_card(b)["name"], lib.get_card(b).get("subtitle", "")])
	return found


static func _themed_leader(card: Dictionary, faction: int, world: String) -> bool:
	if world == "Mandalore" and faction == 2:
		return "mandalorian" in card["traits"]
	if faction not in [0, 1] or not fits_alignment(card, faction):
		return false
	if world == "Mandalore" and not ("villainy" if faction == 0 else "heroism") in card["aspects"]:
		return false
	var name: String = card["name"]
	return name in THEMED_LEADERS[world].get(faction, [])


static func fits_alignment(card: Dictionary, faction: int) -> bool:
	return (faction != 0 or not "heroism" in card["aspects"]) and (faction != 1 or not "villainy" in card["aspects"])


static func themed_card(card: Dictionary, world: String, faction: int) -> bool:
	if not fits_alignment(card, faction):
		return false
	var name: String = card["name"]
	var id: String = card["id"]
	match world:
		"Jedha":
			return (faction != 0 and (name in JEDHA_REBELS or id in JEDHA_REBEL_SUPPORT)) \
				or (faction != 1 and name in JEDHA_EMPIRE)
		"Tantiss":
			return (faction != 0 and (id in TANTISS_SUPPORT or (name in TANTISS_REBELS and id not in ["TWI_090", "SEC_162"]))) \
				or (faction != 1 and name in TANTISS_EMPIRE and id not in ["HMW_169", "HMW_082"]) \
				or (faction != 1 and id in ["HMW_063", "HMW_069", "SEC_083", "ASH_146"])
		"Jakku":
			return (faction != 0 and ("resistance" in card["traits"] or name in ["Rey", "Finn", "Poe Dameron"])) \
				or (faction != 1 and card["traits"].any(func(tag): return tag in ["first order", "sith eternal"]))
	return false


static func raider_leader(card: Dictionary, faction: int) -> bool:
	if not fits_alignment(card, 0):
		return false
	return card["name"] in (["Maul", "Darth Maul"] if faction == SHADOW_COLLECTIVE else ["Darth Revan"]) \
		or (raider_card(card, faction) and "villainy" in card["aspects"])


static func raider_card(card: Dictionary, faction: int) -> bool:
	var traits: Array = card["traits"]
	if faction == ANCIENT_SITH:
		return "villainy" in card["aspects"] and (card["id"] in ANCIENT_SITH_PRINTS \
			or traits.any(func(tag): return tag in ["old republic", "high republic"]))
	return fits_alignment(card, 0) and ("underworld" in traits or card["id"] in SHADOW_COLLECTIVE_PRINTS) \
		and not traits.any(func(tag): return tag in LATER_OR_EARLIER_TRAITS or tag == "nihil")


static func era_unit(card: Dictionary) -> bool:
	if card.get("type") != "unit" or card["id"] in ERA_EXCLUDED_PRINTS:
		return false
	var traits: Array = card["traits"]
	if traits.any(func(tag): return tag in LATER_OR_EARLIER_TRAITS):
		return false
	# Unnamed troops, ships and droids may be in service after their original war.
	if not card.get("unique", false) or card.get("subtitle", "").is_empty():
		return true
	return card["name"] in ERA_NAMED_UNITS or card["id"] in ["TWI_085", "TWI_097", "SEC_048", "IC27_041"]


static func native_recruits(world: String, faction: int) -> Dictionary:
	if faction >= PLAYER_FACTIONS:
		return {"native_raiders": FACTIONS[faction]["name"]}
	if world in THEMED_WORLDS:
		return {"native_region": THEMED_RECRUITS[world]}
	return FACTION_RECRUITS.get(world, {}).get(faction, NATIVE_RECRUITS.get(world, {}))


static func local_catalog_match(card: Dictionary, roster: String) -> bool:
	var id: String = card["id"]
	if roster == "native_mandalorian" and id in MANDALORE_SUPPORT:
		return true
	if roster == "native_lothal_imperial" and card["name"] == "Grand Admiral Thrawn":
		return true
	if id in LOCAL_SUPPORT_PRINTS.get(roster, []):
		return true
	var traits: Array = card["traits"]
	if id in ERA_EXCLUDED_PRINTS or traits.any(func(tag): return tag in LATER_OR_EARLIER_TRAITS):
		return false
	if roster == "native_clone":
		return "clone" in traits and not "imperial" in traits
	if roster == "native_bounty_hunter" and card["type"] == "leader":
		return "underworld" in traits and not id in OUT_OF_ERA_UNDERWORLD_LEADERS
	return LOCAL_CATALOG_TRAITS.get(roster, []).any(func(tag): return tag in traits)


static func native_match(card: Dictionary, roster: String) -> bool:
	var traits: Array = card["traits"]
	if LOCAL_UNIT_PRINTS.has(roster):
		return card["id"] in LOCAL_UNIT_PRINTS[roster]
	match roster:
		"native_tusken": return "tusken" in traits
		"native_jawa": return "jawa" in traits or card["id"] == "LAW_238"
		"native_wookiee": return "wookiee" in traits
		"native_wookiee_vehicle": return card["id"] in ["HMW_093", "SOR_195"]
		"native_battle_droid":
			return "separatist" in traits and ("droid" in traits or "vehicle" in traits) and (not card["unique"] or card["id"] == "TWI_085")
		"native_clone": return "clone" in traits and "trooper" in traits and not "imperial" in traits
		"native_republic_vehicle": return "republic" in traits and "vehicle" in traits
		"native_spectre": return "spectre" in traits and "rebel" in traits
		"native_ewok": return "ewok" in traits
		"native_naboo": return "naboo" in traits and ("vehicle" in traits or "trooper" in traits)
		"native_gungan": return "gungan" in traits and (not card["unique"] or card["id"] == "SEC_111")
		"native_nightsister":
			return "night" in traits and not "undead" in traits and (not card["unique"] or card["id"] in ["LOF_160", "ASH_050"])
		"native_bounty_hunter":
			return "bounty hunter" in traits or ("underworld" in traits and "vehicle" in traits and card["arena"] == "space")
		"native_mandalorian":
			return "mandalorian" in traits and (not card["unique"] or card["name"] in [
				"Sabine Wren", "Gar Saxon", "Ketsu Onyo", "Fenn Rau", "Bo-Katan Kryze", "Mandalorian Warrior"])
	return false

# Long routes connect through intervening junctions on the map.
const LANES := [
	["Yavin", "Tantiss"], ["Tantiss", "Onderon"],
	["Coruscant", "Corellia", Vector2(656, 431)],
	["Coruscant", "Yavin", Vector2(655, 369), Vector2(775, 350), Vector2(851, 244)],
	["Yavin", "Mandalore", Vector2(855, 201)],
	["Yavin", "Nal Hutta", Vector2(979, 301), Vector2(1095, 361), Vector2(1075, 476)],
	["Corellia", "Naboo", Vector2(812, 590), Vector2(919, 629)],
	["Naboo", "Geonosis", Vector2(951, 693), Vector2(1030, 730)],
	["Nal Hutta", "Kamino", Vector2(1150, 558), Vector2(1210, 550)],
	["Kamino", "Geonosis", Vector2(1188, 623), Vector2(1157, 638), Vector2(1141, 713)],
	["Coruscant", "Kuat"], ["Corellia", "Kuat"], ["Kuat", "Kashyyyk", Vector2(862, 452), Vector2(967, 440)],
	["Kashyyyk", "Nal Hutta"], ["Nal Hutta", "Kessel", Vector2(1132, 386)],
	["Kamino", "Scarif", Vector2(1188, 623)], ["Scarif", "Tatooine"], ["Tatooine", "Geonosis"],
	["Corellia", "Endor", Vector2(601, 543), Vector2(486, 586)], ["Endor", "Hoth", Vector2(493, 738)],
	["Hoth", "Naboo", Vector2(612, 774), Vector2(735, 767)], ["Mandalore", "Dathomir", Vector2(934, 140)],
	["Hoth", "Bespin"], ["Bespin", "Mustafar"], ["Mustafar", "Eriadu"], ["Hoth", "Eriadu"],
	["Eriadu", "Utapau"], ["Utapau", "Dagobah"], ["Eriadu", "Dagobah", Vector2(746, 900)], ["Dagobah", "Crait"], ["Crait", "Naboo"],
	["Eriadu", "Naboo"], ["Tatooine", "Ryloth"], ["Ryloth", "Geonosis"],
	["Corellia", "Fondor"], ["Fondor", "Jakku"], ["Jakku", "Endor"],
	["Coruscant", "Alderaan"], ["Alderaan", "Kuat"], ["Coruscant", "Jedha"], ["Jedha", "Jakku"],
	["Alderaan", "Onderon"], ["Onderon", "Yavin"], ["Onderon", "Kashyyyk"],
	["Dathomir", "Taris"], ["Taris", "Mandalore"], ["Taris", "Felucia", Vector2(1008, 180)],
	["Felucia", "Mon Cala"], ["Mon Cala", "Lothal"], ["Lothal", "Kessel"], ["Felucia", "Kashyyyk"],
	["Eriadu", "Sullust"], ["Sullust", "Naboo"],
	["Onderon", "Umbara"], ["Umbara", "Kashyyyk"], ["Umbara", "Naboo", Vector2(947, 635)],
]


static func playable_lanes(active_worlds: Array) -> Array:
	var links := LANES.filter(func(lane): return lane[0] in active_worlds and lane[1] in active_worlds)
	var connected := {FACTIONS[0]["home"]: true}
	while connected.size() < active_worlds.size():
		# Keep all original connections, then link isolated groups via the existing chart.
		var frontier := connected.keys()
		while not frontier.is_empty():
			var world: String = frontier.pop_front()
			for lane in links:
				var next := _other_end(lane, world)
				if not next.is_empty() and not connected.has(next):
					connected[next] = true
					frontier.append(next)
		if connected.size() == active_worlds.size():
			break
		var connector := _nearest_connection(connected, active_worlds)
		if connector.is_empty():
			break
		links.append(connector)
	return links


static func _other_end(lane: Array, world: String) -> String:
	if lane[0] == world:
		return lane[1]
	return lane[0] if lane[1] == world else ""


static func _nearest_connection(connected: Dictionary, active_worlds: Array) -> Array:
	# Start from the whole connected network. The first unconnected active world
	# reached is the closest by flight distance; gray planets are waypoints only.
	var pending := WORLDS.keys().filter(func(world): return connected.has(world))
	var costs := {}
	var previous := {}
	for world in pending:
		costs[world] = 0.0
	while not pending.is_empty():
		pending.sort_custom(func(a, b):
			return costs[a] < costs[b] if costs[a] != costs[b] else a < b)
		var world: String = pending.pop_front()
		if not connected.has(world) and world in active_worlds:
			var route := [world]
			while previous.has(route[0]):
				route.push_front(previous[route[0]])
			var waypoint_path := PackedVector2Array()
			for i in range(1, route.size()):
				var leg := points_between(route[i - 1], route[i])
				waypoint_path.append_array(leg.slice(0, leg.size() - 1))
			waypoint_path.remove_at(0)
			return [route[0], route[-1]] + Array(waypoint_path)
		for lane in LANES:
			var next := _other_end(lane, world)
			if next.is_empty():
				continue
			var distance := float(costs[world]) + _path_distance(lane_points(lane))
			if distance < float(costs.get(next, INF)):
				costs[next] = distance
				previous[next] = world
				if next not in pending:
					pending.append(next)
	return []


static func lane_points(lane: Array) -> PackedVector2Array:
	return PackedVector2Array([WORLDS[lane[0]]] + lane.slice(2) + [WORLDS[lane[1]]])


static func lane_distance(from: String, to: String, lanes := LANES) -> float:
	return _path_distance(points_between(from, to, lanes))


static func _path_distance(points: PackedVector2Array) -> float:
	var distance := 0.0
	for i in range(1, points.size()):
		distance += points[i - 1].distance_to(points[i])
	return distance


static func points_between(from: String, to: String, lanes := LANES) -> PackedVector2Array:
	for lane in lanes:
		if lane[0] == from and lane[1] == to:
			return lane_points(lane)
		if lane[0] == to and lane[1] == from:
			var points := lane_points(lane)
			points.reverse()
			return points
	return PackedVector2Array()


static func travel_position(from: String, to: String, progress: float, lanes := LANES) -> Vector2:
	var points := points_between(from, to, lanes)
	var left := _path_distance(points) * clampf(progress, 0.0, 1.0)
	for i in range(1, points.size()):
		var leg := points[i - 1].distance_to(points[i])
		if left <= leg:
			return points[i - 1].lerp(points[i], left / maxf(leg, 1.0))
		left -= leg
	return WORLDS[to]
