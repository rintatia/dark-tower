class_name Races
extends RefCounted
## Every folk of the dark fantasy world, drawn by one parametric sprite
## painter: body type, skin, clothes, hair, ears, horns, wings, tail, hats...

const ALL := {
	"elf": {"name": "Elf", "body": "human", "skin": "e8d0b0", "cloth": "2a6a3a", "hair": "f0e0a0", "ears": "point"},
	"dark_elf": {"name": "Dark Elf", "body": "human", "skin": "6a5a8a", "cloth": "2a1a3a", "hair": "f0f0ff", "ears": "point", "eyes": "ff4060"},
	"high_elf": {"name": "High Elf", "body": "human", "skin": "f0e0d0", "cloth": "e0e0f0", "hair": "ffe8a0", "ears": "point", "hat": "circlet"},
	"dwarf": {"name": "Dwarf", "body": "small", "skin": "e0b090", "cloth": "6a3a2a", "hair": "c06020", "beard": "c06020", "hat": "helmet"},
	"gnome": {"name": "Gnome", "body": "small", "skin": "f0c0a0", "cloth": "3a5a9a", "hair": "f0f0f0", "beard": "f0f0f0", "hat": "pointy_red"},
	"halfling": {"name": "Halfling", "body": "small", "skin": "e8c098", "cloth": "8a6a2a", "hair": "6a3a1a"},
	"human_knight": {"name": "Knight", "body": "human", "skin": "e0b8a0", "cloth": "8a8aa0", "hair": "4a3020", "hat": "helmet"},
	"orc": {"name": "Orc", "body": "human", "skin": "5a8a3a", "cloth": "4a3a2a", "hair": "1a1a1a", "tusks": true},
	"goblin": {"name": "Goblin", "body": "small", "skin": "7aa040", "cloth": "5a4a2a", "ears": "big"},
	"hobgoblin": {"name": "Hobgoblin", "body": "human", "skin": "c06a30", "cloth": "3a2a2a", "ears": "point", "tusks": true},
	"kobold": {"name": "Kobold", "body": "small", "skin": "8a6a3a", "cloth": "4a3a2a", "tail": "lizard", "snout": true},
	"troll": {"name": "Troll", "body": "large", "skin": "6a7a6a", "cloth": "3a2a1a", "hair": "3a5a3a", "tusks": true},
	"ogre": {"name": "Ogre", "body": "large", "skin": "b09060", "cloth": "5a4a3a"},
	"cyclops": {"name": "Cyclops", "body": "large", "skin": "9a8a7a", "cloth": "5a3a2a", "cyclops": true},
	"minotaur": {"name": "Minotaur", "body": "large", "skin": "5a3a2a", "cloth": "6a1a1a", "horns": "bull", "snout": true},
	"golem": {"name": "Stone Golem", "body": "large", "skin": "7a7a8a", "cloth": "5a5a6a", "eyes": "7affd0", "glow": "7affd0"},
	"giant": {"name": "Frost Giant", "body": "large", "skin": "a0c0e0", "cloth": "3a4a6a", "hair": "f0f8ff", "beard": "f0f8ff"},
	"fairy": {"name": "Fairy", "body": "tiny", "skin": "f0d0e0", "cloth": "e07ad0", "hair": "ffd0f0", "wings": "fairy", "glow": "ff9ae0", "fly": true},
	"pixie": {"name": "Pixie", "body": "tiny", "skin": "c0f0c0", "cloth": "60d080", "hair": "a0ff80", "wings": "fairy", "glow": "a0ff90", "fly": true, "ears": "point"},
	"sprite": {"name": "Will-o-Wisp", "body": "wisp", "skin": "a0e0ff", "cloth": "a0e0ff", "glow": "a0e0ff", "fly": true},
	"dryad": {"name": "Dryad", "body": "human", "skin": "6a8a4a", "cloth": "3a6a2a", "hair": "8ad060", "leaves": true},
	"satyr": {"name": "Satyr", "body": "human", "skin": "d0a080", "cloth": "6a4a2a", "hair": "4a2a1a", "horns": "goat", "goat_legs": true},
	"centaur": {"name": "Centaur", "body": "centaur", "skin": "d0a080", "cloth": "8a5a3a", "hair": "3a2010"},
	"naga": {"name": "Naga", "body": "naga", "skin": "3a8a6a", "cloth": "c0a040", "hair": "1a3a2a"},
	"harpy": {"name": "Harpy", "body": "human", "skin": "d0b090", "cloth": "6a4a2a", "hair": "8a5a3a", "wings": "feather", "fly": true},
	"dragonborn": {"name": "Dragonborn", "body": "human", "skin": "a03020", "cloth": "3a2a1a", "horns": "back", "tail": "dragon", "snout": true},
	"dragon_whelp": {"name": "Dragon Whelp", "body": "dragon", "skin": "c03030", "cloth": "f0a040", "wings": "dragon", "fly": true},
	"wyvern": {"name": "Shadow Wyvern", "body": "dragon", "skin": "3a2a5a", "cloth": "b070ff", "wings": "dragon", "fly": true},
	"phoenix": {"name": "Phoenix", "body": "bird", "skin": "ff7a20", "cloth": "ffd040", "glow": "ff9040", "fly": true},
	"nightmare": {"name": "Nightmare Steed", "body": "horse", "skin": "1a1220", "cloth": "ff4020", "glow": "ff4020", "horn": true},
	"werewolf": {"name": "Werewolf", "body": "human", "skin": "6a5a4a", "cloth": "3a2a2a", "hair": "6a5a4a", "ears": "wolf", "tail": "wolf", "snout": true, "eyes": "ffd040"},
	"vampire": {"name": "Vampire", "body": "human", "skin": "e0e0f0", "cloth": "3a0a14", "hair": "1a1a1a", "cape": "a0101e", "eyes": "ff2030"},
	"witch": {"name": "Witch", "body": "human", "skin": "a0c080", "cloth": "2a3a2a", "hair": "4a2a5a", "hat": "witch"},
	"wizard": {"name": "Wizard", "body": "human", "skin": "e0c0a0", "cloth": "2a3a8a", "hair": "f0f0f0", "beard": "f0f0f0", "hat": "wizard"},
	"necromancer": {"name": "Necromancer", "body": "human", "skin": "c0c0b0", "cloth": "1a1a24", "hat": "hood", "eyes": "6ad0d8"},
	"cultist": {"name": "Cultist", "body": "human", "skin": "d0b0a0", "cloth": "7a1a1a", "hat": "hood", "eyes": "ffd060"},
	"ghost": {"name": "Ghost", "body": "ghost", "skin": "c8d8ff", "cloth": "c8d8ff", "glow": "b9d6ff", "fly": true},
	"banshee": {"name": "Banshee", "body": "ghost", "skin": "e0f0ff", "cloth": "a0c0ff", "hair": "f0f8ff", "glow": "d0e8ff", "fly": true},
	"skeleton": {"name": "Skeleton", "body": "skeleton", "skin": "e8dcc0", "cloth": "4a4040"},
	"zombie": {"name": "Zombie", "body": "human", "skin": "7a9a6a", "cloth": "4a4a3a", "hair": "3a3a2a", "ragged": true},
	"mummy": {"name": "Mummy", "body": "human", "skin": "d8cfa8", "cloth": "c8bf98", "wrapped": true, "eyes": "ffd040"},
	"ghoul": {"name": "Ghoul", "body": "human", "skin": "6a8a5a", "cloth": "2a2a22", "ears": "point", "eyes": "ffe060", "ragged": true},
	"lich": {"name": "Lich", "body": "skeleton", "skin": "e8dcc0", "cloth": "4a2a6a", "hat": "crown", "glow": "c49bff", "robe": true},
	"demon": {"name": "Demon", "body": "human", "skin": "a01818", "cloth": "2a0a0a", "horns": "curl", "tail": "devil", "wings": "bat", "eyes": "ffd040"},
	"imp": {"name": "Imp", "body": "tiny", "skin": "d03020", "cloth": "5a0a0a", "horns": "curl", "tail": "devil", "wings": "bat", "fly": true},
	"succubus": {"name": "Succubus", "body": "human", "skin": "c070a0", "cloth": "3a0a2a", "hair": "1a0a1a", "horns": "curl", "tail": "devil", "wings": "bat"},
	"fallen_angel": {"name": "Fallen Angel", "body": "human", "skin": "e8e0e0", "cloth": "1a1a1a", "hair": "f0f0f0", "wings": "dark_feather", "halo": true},
	"angel": {"name": "Seraph", "body": "human", "skin": "f8f0e8", "cloth": "f0f0ff", "hair": "ffe080", "wings": "feather_white", "halo": true, "glow": "fff0a0"},
	"gargoyle": {"name": "Gargoyle", "body": "small", "skin": "8a8a98", "cloth": "6a6a78", "horns": "curl", "wings": "bat", "eyes": "ff4a2a"},
	"merfolk": {"name": "Merfolk", "body": "naga", "skin": "a0d0e0", "cloth": "3a8ab0", "hair": "3a6aa0"},
	"treant": {"name": "Treant", "body": "large", "skin": "5a3a1a", "cloth": "3a2a10", "leaves": true, "eyes": "c0ff60"},
	"shade": {"name": "Shade", "body": "ghost", "skin": "1a1424", "cloth": "1a1424", "eyes": "ff2040", "glow": "5a2a8a", "fly": true},
	"bard": {"name": "Wandering Bard", "body": "human", "skin": "e0b8a0", "cloth": "8a2a6a", "hair": "c08030", "hat": "feather_cap"},
	"hunter": {"name": "Monster Hunter", "body": "human", "skin": "d0a888", "cloth": "3a3a2a", "hat": "tricorn", "cape": "3a2a1a", "held": "sword"},
	# --- more folk
	"reaper": {"name": "Grim Reaper", "body": "skeleton", "skin": "e8dcc0", "cloth": "2a2438", "hat": "hood", "robe": true, "held": "scythe", "eyes": "7affd0", "glow": "5affd0"},
	"undead_pup": {"name": "Undead Pup", "body": "pup", "skin": "e8dcc0", "cloth": "e8dcc0", "eyes": "5affd0", "bones": true},
	"black_cat": {"name": "Black Cat", "body": "pup", "skin": "1a1626", "cloth": "1a1626", "eyes": "ffd040", "cat": true},
	"hellhound": {"name": "Hellhound", "body": "pup", "skin": "3a1210", "cloth": "ff5020", "eyes": "ff6020", "glow": "ff4010"},
	"slime": {"name": "Gloom Slime", "body": "slime", "skin": "6ad08a", "cloth": "3a9a5a"},
	"void_slime": {"name": "Void Slime", "body": "slime", "skin": "9a6aff", "cloth": "5a3aa0", "glow": "b080ff"},
	"floating_eye": {"name": "Watcher Eye", "body": "eye", "skin": "f0e8f0", "cloth": "a02040", "eyes": "40a0ff", "fly": true},
	"mimic": {"name": "Mimic", "body": "mimic", "skin": "7a4a28", "cloth": "d0a040"},
	"myconid": {"name": "Myconid", "body": "small", "skin": "e8dcc0", "cloth": "8a6aa0", "hat": "mushroom", "eyes": "2a1a30", "glow": "c080ff"},
	"catfolk": {"name": "Catfolk", "body": "human", "skin": "f0d0b0", "cloth": "4a3a7a", "hair": "3a2a2a", "ears": "cat", "tail": "cat", "eyes": "60d060"},
	"foxkin": {"name": "Foxkin", "body": "human", "skin": "f0d8c0", "cloth": "a03030", "hair": "e07020", "ears": "fox", "tail": "fox"},
	"kitsune": {"name": "Kitsune Mystic", "body": "human", "skin": "f8e8e0", "cloth": "f0f0ff", "hair": "f0f0f8", "ears": "fox", "tail": "fox", "glow": "8ad0ff", "held": "lantern"},
	"moon_rabbit": {"name": "Moon Rabbit", "body": "small", "skin": "f8f0f8", "cloth": "6a5ab0", "hair": "f8f0f8", "ears": "bunny"},
	"tiefling": {"name": "Tiefling", "body": "human", "skin": "9a4a8a", "cloth": "2a1a3a", "hair": "1a1028", "horns": "curl", "tail": "devil", "eyes": "ffd040"},
	"paladin": {"name": "Paladin", "body": "human", "skin": "e8c0a0", "cloth": "c0c8e0", "hair": "e0c060", "hat": "helmet", "cape": "3050b0", "held": "sword"},
	"dark_knight": {"name": "Dark Knight", "body": "human", "skin": "4a4a5a", "cloth": "2a2a3a", "hat": "great_helm", "cape": "8a1020", "held": "sword", "eyes": "ff3040"},
	"ranger": {"name": "Shadow Ranger", "body": "human", "skin": "e0c0a0", "cloth": "2a4a3a", "hat": "hood", "cape": "1e3a2a", "held": "bow"},
	"druid": {"name": "Druid", "body": "human", "skin": "d8b890", "cloth": "4a6a2a", "hair": "6a4a2a", "beard": "6a4a2a", "antlers": true, "held": "staff"},
	"alchemist": {"name": "Alchemist", "body": "human", "skin": "e8c8a8", "cloth": "6a4a8a", "hair": "c05a30", "goggles": true, "held": "flask"},
	"plague_doctor": {"name": "Plague Doctor", "body": "human", "skin": "1a1a1a", "cloth": "1e1e24", "hat": "tricorn", "beak": true, "cape": "141418", "held": "lantern"},
	"priestess": {"name": "Moon Priestess", "body": "human", "skin": "f0dcd0", "cloth": "e8e8f8", "hair": "c8c0ff", "hat": "circlet", "robe_skirt": true, "held": "staff", "glow": "c8d0ff"},
	"lamplighter": {"name": "Lamplighter", "body": "small", "skin": "e0c0a0", "cloth": "5a4a3a", "hat": "feather_cap", "held": "lantern"},
	"frost_witch": {"name": "Frost Witch", "body": "human", "skin": "d0e0f0", "cloth": "3a6ab0", "hair": "f0f8ff", "hat": "witch_blue", "held": "staff", "glow": "8ad0ff"},
	"pumpkin_king": {"name": "Pumpkin King", "body": "human", "skin": "2a3a1a", "cloth": "3a2a4a", "pumpkin": true, "cape": "5a2a7a"},
	"scarecrow": {"name": "Scarecrow", "body": "human", "skin": "d8b870", "cloth": "6a5a3a", "hat": "witch_brown", "ragged": true, "eyes": "ff9020"},
	"valkyrie": {"name": "Valkyrie", "body": "human", "skin": "f0d8c8", "cloth": "a0a8c0", "hair": "f0d070", "hat": "wing_helm", "wings": "feather_white", "held": "spear"},
	"dullahan": {"name": "Dullahan", "body": "human", "skin": "6a6a7a", "cloth": "2a2a3a", "headless": true, "cape": "1a1a2a", "glow": "7affd0"},
	"mothfolk": {"name": "Mothfolk", "body": "human", "skin": "d0c8b0", "cloth": "8a7a6a", "hair": "f0f0e0", "wings": "moth", "antennae": true, "eyes": "1a1a1a"},
	"yeti": {"name": "Yeti", "body": "large", "skin": "f0f4ff", "cloth": "d8e0f0", "hair": "f0f4ff", "eyes": "4a8aff"},
	"gnoll": {"name": "Gnoll", "body": "human", "skin": "b09050", "cloth": "5a3a2a", "hair": "4a3a2a", "ears": "wolf", "snout": true, "tail": "wolf", "held": "spear"},
	"lizardfolk": {"name": "Lizardfolk", "body": "human", "skin": "4a9a5a", "cloth": "7a5a3a", "snout": true, "tail": "lizard", "eyes": "ffd040", "held": "spear"},
	"ratfolk": {"name": "Ratfolk", "body": "small", "skin": "8a7a7a", "cloth": "4a3a3a", "ears": "round", "snout": true, "tail": "rat"},
	"bone_golem": {"name": "Bone Golem", "body": "skeleton", "skin": "d8ccb0", "cloth": "3a3030", "big": true, "eyes": "ff4060", "glow": "ff3050"},
	"siren": {"name": "Siren", "body": "naga", "skin": "c0e8f0", "cloth": "6ac0d0", "hair": "4a2a8a"},
	"shadow_imp": {"name": "Shadow Imp", "body": "tiny", "skin": "2a1a3a", "cloth": "1a1028", "horns": "curl", "wings": "bat", "fly": true, "eyes": "c080ff"},
	"bat_familiar": {"name": "Bat Familiar", "body": "batling", "skin": "3a2a4a", "cloth": "ff8ac0", "fly": true},
	"raven_spirit": {"name": "Raven Spirit", "body": "bird", "skin": "1a1a2a", "cloth": "5a5aff", "glow": "6a6aff", "fly": true},
	"necro_mistress": {"name": "Bone Mistress", "body": "human", "skin": "f0e0e8", "cloth": "3a1a4a", "hair": "d8c8f0", "hat": "skull_crown", "eyes": "c080ff", "held": "staff", "glow": "c080ff"},
	"dragon_knight": {"name": "Dragon Knight", "body": "human", "skin": "c8a088", "cloth": "8a2a2a", "hat": "great_helm", "wings": "dragon_small", "tail": "dragon", "held": "spear"},
	# --- unlocked by tower level: undead hosts and creatures of myth
	"yule_elf": {"name": "Yule Elf", "body": "small", "skin": "f0d0b0", "cloth": "2a8a4a", "hair": "c05a30", "ears": "point", "hat": "pointy_red", "lvl": 3},
	"reindeer": {"name": "Ghost Reindeer", "body": "horse", "skin": "8a6a4a", "cloth": "ff3040", "glow": "ff3040", "lvl": 4},
	"krampus": {"name": "Krampus", "body": "large", "skin": "4a3020", "cloth": "2a1a14", "hair": "3a2418", "horns": "curl", "tail": "devil", "eyes": "ff4030", "held": "lantern", "lvl": 5},
	"skeleton_warrior": {"name": "Skeleton Warrior", "body": "skeleton", "skin": "e8dcc0", "cloth": "4a4040", "hat": "helmet", "held": "sword", "lvl": 6},
	"zombie_miner": {"name": "Zombie Miner", "body": "human", "skin": "7a9a6a", "cloth": "5a4a2a", "hat": "helmet", "ragged": true, "held": "lantern", "lvl": 7},
	"skeleton_archer": {"name": "Skeleton Archer", "body": "skeleton", "skin": "e0d4b8", "cloth": "3a3a2a", "hat": "hood", "held": "bow", "lvl": 8},
	"zombie_bride": {"name": "Zombie Bride", "body": "human", "skin": "9ab08a", "cloth": "e8e4f0", "hair": "3a2a2a", "robe_skirt": true, "ragged": true, "hat": "circlet", "lvl": 9},
	"wraith": {"name": "Wraith", "body": "ghost", "skin": "2a2438", "cloth": "3a3450", "eyes": "7affd0", "glow": "3affc0", "fly": true, "lvl": 10},
	"poltergeist": {"name": "Poltergeist", "body": "ghost", "skin": "d8b0ff", "cloth": "b080ff", "eyes": "3a1a5a", "glow": "c090ff", "fly": true, "lvl": 11},
	"skeleton_mage": {"name": "Skeleton Mage", "body": "skeleton", "skin": "e8dcc0", "cloth": "2a3a8a", "hat": "wizard", "robe": true, "held": "staff", "glow": "8ad0ff", "lvl": 12},
	"snow_golem": {"name": "Snow Golem", "body": "large", "skin": "f0f6ff", "cloth": "c8d8f0", "eyes": "2a3a6a", "hat": "tricorn", "lvl": 12},
	"lantern_ghost": {"name": "Lantern Ghost", "body": "ghost", "skin": "ffe8b0", "cloth": "ffd080", "eyes": "6a3a10", "glow": "ffb040", "fly": true, "lvl": 13},
	"plague_zombie": {"name": "Plague Zombie", "body": "human", "skin": "8aa050", "cloth": "3a3a2a", "hair": "2a2a1a", "ragged": true, "eyes": "c0ff40", "glow": "a0ff40", "lvl": 14},
	"unicorn": {"name": "Moon Unicorn", "body": "horse", "skin": "f4f0ff", "cloth": "ff9ae0", "glow": "ff9ae0", "horn": true, "lvl": 15},
	"griffin": {"name": "Griffin", "body": "bird", "skin": "d0a040", "cloth": "f0f0e0", "lvl": 16},
	"kappa": {"name": "Kappa", "body": "small", "skin": "5aa06a", "cloth": "3a6a4a", "hair": "2a5a3a", "snout": true, "lvl": 17},
	"nosferatu": {"name": "Nosferatu", "body": "human", "skin": "c8ccd8", "cloth": "141018", "ears": "point", "cape": "0c0a10", "eyes": "ff2030", "lvl": 18},
	"yuki_onna": {"name": "Yuki-onna", "body": "human", "skin": "f4f8ff", "cloth": "e0ecff", "hair": "101018", "robe_skirt": true, "glow": "a0d8ff", "lvl": 19},
	"bone_knight": {"name": "Bone Knight", "body": "skeleton", "skin": "d8ccb0", "cloth": "2a2a3a", "hat": "great_helm", "held": "sword", "big": true, "eyes": "ff3040", "cape": "5a0a18", "lvl": 20},
	"oni": {"name": "Oni", "body": "large", "skin": "c03028", "cloth": "3a2a6a", "hair": "1a1a1a", "horns": "bull", "tusks": true, "held": "sword", "lvl": 21},
	"vampire_lord": {"name": "Vampire Lord", "body": "human", "skin": "f0f0f8", "cloth": "2a0a18", "hair": "e8e8f0", "hat": "crown", "cape": "8a0a20", "eyes": "ff2030", "big": true, "lvl": 22},
	"baba_yaga": {"name": "Old Hag", "body": "small", "skin": "a0a880", "cloth": "4a3a4a", "hair": "d0d0d0", "hat": "witch_brown", "held": "staff", "glow": "80ff60", "lvl": 23},
	"cerberus": {"name": "Cerberus Pup", "body": "pup", "skin": "2a1a1a", "cloth": "ff4020", "eyes": "ff6020", "glow": "ff4010", "lvl": 24},
	"ghoul_king": {"name": "Ghoul King", "body": "human", "skin": "6a8a5a", "cloth": "3a2a4a", "ears": "point", "eyes": "ffe060", "hat": "crown", "cape": "4a1a3a", "lvl": 25},
	"medusa": {"name": "Medusa", "body": "naga", "skin": "8ab070", "cloth": "c0a040", "hair": "3a8a3a", "eyes": "ffd040", "glow": "c0ff80", "lvl": 26},
	"tengu": {"name": "Tengu", "body": "human", "skin": "e04030", "cloth": "2a2a3a", "beak": true, "wings": "dark_feather", "held": "staff", "lvl": 27},
	"chimera": {"name": "Chimera Cub", "body": "pup", "skin": "d08a30", "cloth": "8a5a2a", "eyes": "ffd040", "lvl": 28},
	"basilisk": {"name": "Basilisk", "body": "naga", "skin": "3a6a3a", "cloth": "8a2a2a", "eyes": "ff4020", "lvl": 30},
	"djinn": {"name": "Djinn", "body": "ghost", "skin": "60a0ff", "cloth": "4a80f0", "eyes": "ffe060", "glow": "60c0ff", "fly": true, "lvl": 32},
	"tentacle_spawn": {"name": "Abyssal Spawn", "body": "eye", "skin": "c0a0e0", "cloth": "6a2a8a", "eyes": "ff3060", "fly": true, "lvl": 34},
	"titan": {"name": "Bronze Titan", "body": "large", "skin": "c08a50", "cloth": "6a4a2a", "hat": "crown", "big": true, "held": "spear", "lvl": 40},
	"phoenix_queen": {"name": "Phoenix Queen", "body": "bird", "skin": "ffd040", "cloth": "ff5020", "glow": "ffb040", "fly": true, "lvl": 45},
	"archdemon": {"name": "Archdemon", "body": "human", "skin": "6a0a10", "cloth": "1a0a0a", "horns": "bull", "tail": "devil", "wings": "bat", "eyes": "ffd040", "glow": "ff3020", "big": true, "lvl": 50},
	"leviathan_priest": {"name": "Leviathan Priest", "body": "naga", "skin": "2a6a8a", "cloth": "d0a040", "hair": "102a3a", "glow": "40e0ff", "lvl": 55},
	"elder_dragon": {"name": "Elder Dragon", "body": "dragon", "skin": "d0a030", "cloth": "fff0a0", "wings": "dragon", "glow": "ffd060", "fly": true, "lvl": 60},
	"void_lord": {"name": "Void Lord", "body": "ghost", "skin": "1a0a2a", "cloth": "2a1040", "eyes": "c080ff", "glow": "8040ff", "fly": true, "lvl": 70},
	"seraph_prime": {"name": "Seraph Prime", "body": "human", "skin": "fff8f0", "cloth": "fff4d0", "hair": "fff0a0", "wings": "feather_white", "halo": true, "glow": "fff0a0", "big": true, "held": "spear", "lvl": 80},
}

## Which folk live in each kind of home (by base archetype).
const HOMES := {
	"cultist_cell": ["cultist", "goblin", "kobold", "hobgoblin", "orc", "ratfolk", "gnoll", "lizardfolk", "scarecrow"],
	"witch_loft": ["witch", "dryad", "gnome", "fairy", "pixie", "elf", "catfolk", "foxkin", "moon_rabbit", "myconid", "frost_witch", "alchemist", "druid", "black_cat", "mothfolk"],
	"vampire_crypt": ["vampire", "succubus", "dark_elf", "werewolf", "tiefling", "dark_knight", "bat_familiar", "plague_doctor", "pumpkin_king"],
	"necro_study": ["necromancer", "skeleton", "mummy", "wizard", "ghoul", "necro_mistress", "undead_pup", "bone_golem", "lamplighter"],
	"wraith_hall": ["ghost", "banshee", "shade", "zombie", "sprite", "reaper", "dullahan", "slime", "void_slime", "floating_eye", "raven_spirit", "shadow_imp"],
	"lich_penthouse": ["lich", "fallen_angel", "demon", "dragonborn", "high_elf", "kitsune", "priestess", "paladin", "valkyrie", "dragon_knight", "siren", "yeti", "mimic", "hellhound", "ranger"],
}

static func ids() -> Array:
	return ALL.keys()

## Tower level at which a folk starts to appear. The more the tower grows,
## the more kinds of creatures move in and visit.
static func unlock_level(id: String) -> int:
	var r: Dictionary = ALL.get(id, {})
	if r.has("lvl"):
		return int(r["lvl"])
	var idx := ids().find(id)
	if idx < 54:
		return 1 + idx / 9
	return 2 + (idx - 54) / 3

static func unlocked(level: int) -> Array:
	var out: Array = []
	for id in ids():
		if unlock_level(String(id)) <= level:
			out.append(id)
	return out

static func unlocked_at(level: int) -> Array:
	var out: Array = []
	for id in ids():
		if unlock_level(String(id)) == level:
			out.append(id)
	return out

static func pick_for_home(base_id: String, rng: RandomNumberGenerator, level: int = 9999) -> String:
	var pool: Array = []
	for id in HOMES.get(base_id, []):
		if unlock_level(String(id)) <= level:
			pool.append(id)
	# tenants of any home can also be newly unlocked folk (more variety higher up)
	if pool.is_empty() or rng.randf() < 0.3:
		var extra := unlocked(level)
		if not extra.is_empty():
			pool.append(extra[rng.randi_range(0, extra.size() - 1)])
	if pool.is_empty():
		pool = ["cultist"]
	return String(pool[rng.randi_range(0, pool.size() - 1)])

static func pick_visitor(rng: RandomNumberGenerator, level: int = 9999) -> String:
	var keys := unlocked(level)
	if keys.is_empty():
		keys = ids()
	# newer folk turn up a little more often
	if rng.randf() < 0.35:
		var recent: Array = []
		for id in keys:
			if unlock_level(String(id)) >= level - 6:
				recent.append(id)
		if not recent.is_empty():
			return String(recent[rng.randi_range(0, recent.size() - 1)])
	return String(keys[rng.randi_range(0, keys.size() - 1)])

static func info(id: String) -> Dictionary:
	return ALL.get(id, ALL["cultist"])

# ------------------------------------------------------------------ painter
## p = feet position. s = scale. Draws a whole creature, facing left/right.
static func draw(ci: CanvasItem, id: String, p: Vector2, s: float, t: float, facing: float, walking: bool, seed: float) -> void:
	var r := info(id)
	var body := String(r.get("body", "human"))
	var skin := Color(String(r["skin"]))
	var cloth := Color(String(r["cloth"]))
	var hair := Color(String(r.get("hair", r["skin"])))
	var f := 1.0 if facing >= 0.0 else -1.0
	var step := sin(t * 10.0 + seed) * 2.0 if walking else 0.0
	var k := s
	if bool(r.get("fly", false)):
		p.y -= (10.0 + sin(t * 3.0 + seed) * 3.0) * s
	if r.has("glow"):
		DarkArt.glow(ci, p + Vector2(0, -14) * s, 12.0 * s, Color(String(r["glow"])), 0.35)
	match body:
		"tiny": k = s * 0.6
		"small": k = s * 0.8
		"large": k = s * 1.35
	match body:
		"ghost":
			_shadow(ci, p, s * 0.7, true)
			_ghost(ci, p, s, t, skin, cloth, r, f, seed)
			return
		"wisp":
			var c := p + Vector2(0, -12) * s
			DarkArt.glow(ci, c, 10.0 * s, skin, 0.6)
			_c(ci, c, 3.0 * s, Color.WHITE)
			return
		"dragon":
			_dragon(ci, p, s, t, skin, cloth, f, seed)
			return
		"bird":
			_bird(ci, p, s, t, skin, cloth, f, seed)
			return
		"horse", "centaur":
			_horse(ci, p, s, t, skin, cloth, hair, r, f, walking, seed, body == "centaur")
			return
		"pup":
			_pup(ci, p, s, t, skin, r, f, walking, seed)
			return
		"slime":
			_slime(ci, p, s, t, skin, cloth, r, seed)
			return
		"eye":
			_eye(ci, p, s, t, skin, cloth, r, f, seed)
			return
		"mimic":
			_mimic(ci, p, s, t, skin, cloth, seed)
			return
		"batling":
			_shadow(ci, p, s * 0.6, true)
			DarkArt.bat(ci, p + Vector2(0, -14) * s, s * 1.4, t + seed)
			_c(ci, p + Vector2(1.5 * f, -15) * s, 0.8 * s, cloth)
			return
	if bool(r.get("big", false)):
		k = s * 1.3
	_shadow(ci, p, k, bool(r.get("fly", false)))
	_wings_back(ci, r, p, k, t, f)
	var ol := OUTLINE
	if r.has("cape"):
		var cc := Color(String(r["cape"]))
		var cape := PackedVector2Array([p + Vector2(-4.5 * f, -19) * k, p + Vector2(3.5 * f, -19) * k, p + Vector2(-1 * f, -2) * k, p + Vector2((-8.5) * f + step * 0.3 * f, -1) * k])
		_outline(ci, cape, 0.9 * k)
		ci.draw_colored_polygon(cape, cc)
		ci.draw_line(cape[0], cape[3], cc.lightened(0.18), 1.0 * k)
	# lower body
	if body == "naga":
		var tail_c := skin.darkened(0.15)
		for i in range(5):
			var w := 5.0 - float(i) * 0.7
			_c(ci, p + Vector2((-float(i) * 3.0 - sin(t * 3.0 + float(i)) * 1.5) * f, -3.0 - float(i) * 0.4) * k, (w + 0.8) * k, ol)
		for i in range(5):
			var w := 5.0 - float(i) * 0.7
			var tcp := p + Vector2((-float(i) * 3.0 - sin(t * 3.0 + float(i)) * 1.5) * f, -3.0 - float(i) * 0.4) * k
			_c(ci, tcp, w * k, tail_c)
			_c(ci, tcp + Vector2(-0.8, -1.2) * k, w * 0.45 * k, tail_c.lightened(0.15))
		ci.draw_rect(Rect2(p + Vector2(-3, -10) * k, Vector2(6, 8) * k), tail_c)
	elif bool(r.get("goat_legs", false)):
		for sx in [-1.0, 1.0]:
			var lf := p + Vector2(3.0 * sx + (step if sx < 0 else -step), 0) * k
			ci.draw_line(p + Vector2(2.0 * sx, -7) * k, lf, ol, 3.4 * k)
			ci.draw_line(p + Vector2(2.0 * sx, -7) * k, lf, Color("5a3a2a"), 2.2 * k)
			ci.draw_rect(Rect2(lf + Vector2(-1.4, -1.2) * k, Vector2(2.8, 1.6) * k), Color("1a1010"))
	elif body == "skeleton" and not bool(r.get("robe", false)):
		for sx in [-1.0, 1.0]:
			var lf2 := p + Vector2(2.0 * sx + (step if sx < 0 else -step), 0) * k
			ci.draw_line(p + Vector2(2.0 * sx, -7) * k, lf2, ol, 2.4 * k)
			ci.draw_line(p + Vector2(2.0 * sx, -7) * k, lf2, skin, 1.2 * k)
	elif not bool(r.get("robe", false)) and not bool(r.get("robe_skirt", false)):
		var leg := cloth.darkened(0.45)
		for sx in [-1.0, 1.0]:
			var lf3 := p + Vector2(2.0 * sx + (step if sx < 0 else -step), 0) * k
			ci.draw_line(p + Vector2(2.0 * sx, -7) * k, lf3, ol, 3.4 * k)
			ci.draw_line(p + Vector2(2.0 * sx, -7) * k, lf3, leg, 2.0 * k)
			# boots
			ci.draw_rect(Rect2(lf3 + Vector2(-1.6 + 0.6 * f, -1.8) * k, Vector2(3.4, 1.8) * k), Color("2a1a14"))
	if r.has("tail"):
		_tail(ci, r, p, k, t, f, seed, skin, hair)
	# torso (outlined, lit from the upper left)
	var torso_w := 6.0 if body != "large" else 7.0
	var robe_len := 7.0 if not (bool(r.get("robe", false)) or bool(r.get("robe_skirt", false))) else 0.0
	if body == "skeleton" and not bool(r.get("robe", false)):
		ci.draw_line(p + Vector2(0, -7) * k, p + Vector2(0, -19) * k, ol, 2.6 * k)
		ci.draw_line(p + Vector2(0, -7) * k, p + Vector2(0, -19) * k, skin, 1.4 * k)
		for i in range(3):
			ci.draw_line(p + Vector2(-3.5, -10 - i * 3) * k, p + Vector2(3.5, -10 - i * 3) * k, ol, 2.0 * k)
			ci.draw_line(p + Vector2(-3, -10 - i * 3) * k, p + Vector2(3, -10 - i * 3) * k, skin, 1.0 * k)
	else:
		var torso := PackedVector2Array([p + Vector2(-torso_w, -robe_len - 0.5) * k, p + Vector2(-torso_w + 2, -20) * k, p + Vector2(torso_w - 2, -20) * k, p + Vector2(torso_w, -robe_len - 0.5) * k])
		ci.draw_colored_polygon(_grow(torso, 0.9 * k), ol)
		ci.draw_colored_polygon(torso, cloth)
		# shade the far side, light the near side
		var shade := PackedVector2Array([p + Vector2(torso_w * 0.25, -20) * k, p + Vector2(torso_w - 2, -20) * k, p + Vector2(torso_w, -robe_len - 0.5) * k, p + Vector2(torso_w * 0.35, -robe_len - 0.5) * k])
		ci.draw_colored_polygon(shade, cloth.darkened(0.22))
		ci.draw_line(p + Vector2(-torso_w + 2.4, -19) * k, p + Vector2(-torso_w + 0.8, -robe_len - 1.2) * k, cloth.lightened(0.25), 1.0 * k)
		# collar trim and belt
		ci.draw_line(p + Vector2(-2.5, -19.5) * k, p + Vector2(2.5, -19.5) * k, cloth.lightened(0.35), 1.0 * k)
		if robe_len > 0.0:
			ci.draw_line(p + Vector2(-torso_w + 0.6, -10.5) * k, p + Vector2(torso_w - 0.6, -10.5) * k, Color("2a1a14"), 1.2 * k)
			ci.draw_rect(Rect2(p + Vector2(-0.8, -11.2) * k, Vector2(1.6, 1.4) * k), Color("e0b040"))
		else:
			ci.draw_line(p + Vector2(-torso_w + 0.5, -1.2) * k, p + Vector2(torso_w - 0.5, -1.2) * k, cloth.lightened(0.3), 1.0 * k)
		if bool(r.get("wrapped", false)):
			for i in range(4):
				ci.draw_line(p + Vector2(-4, -8 - i * 3) * k, p + Vector2(4, -10 - i * 3) * k, cloth.darkened(0.25), 0.8 * k)
		if bool(r.get("ragged", false)):
			ci.draw_line(p + Vector2(-3, -12) * k, p + Vector2(1, -16) * k, cloth.darkened(0.4), 1.0 * k)
			ci.draw_rect(Rect2(p + Vector2(1, -8) * k, Vector2(2, 2) * k), cloth.lightened(0.2))
		if bool(r.get("leaves", false)):
			_c(ci, p + Vector2(-3, -14) * k, 1.5 * k, Color("8ad060"))
			_c(ci, p + Vector2(3, -11) * k, 1.5 * k, Color("5aa040"))
	# arm and hand
	var swing := -step * 0.8
	var shoulder := p + Vector2(2 * f, -17) * k
	var hand := p + Vector2((4 + swing) * f, -10) * k
	var sleeve := cloth.darkened(0.1) if body != "skeleton" else skin
	ci.draw_line(shoulder, hand, ol, 3.0 * k)
	ci.draw_line(shoulder, hand, sleeve, 1.8 * k)
	_c(ci, hand, 1.3 * k, ol)
	_c(ci, hand, 0.9 * k, skin)
	# head
	var head := p + Vector2(0, -25.5) * k
	var hr := 5.6 if body != "large" else 4.8
	if bool(r.get("headless", false)):
		# carries a glowing head under the arm
		ci.draw_rect(Rect2(p + Vector2(-2.5, -22) * k, Vector2(5, 2) * k), cloth.lightened(0.2))
		var hh := hand + Vector2(1.5 * f, -2) * k
		_c(ci, hh, 3.4 * k, ol)
		_c(ci, hh, 2.7 * k, Color("c8c0b0"))
		_c(ci, hh + Vector2(0.8 * f, -0.4) * k, 0.7 * k, Color(String(r.get("glow", "7affd0"))))
		_held(ci, r, hand, k, t, f, seed)
		_wings_front(ci, r, p, k, t, f)
		return
	if bool(r.get("pumpkin", false)):
		_c(ci, head, (hr + 1.9) * k, ol)
		_c(ci, head, (hr + 1.1) * k, Color("e07a18"))
		_c(ci, head + Vector2(-1.6, -1.2) * k, (hr * 0.45) * k, Color("f8a040"))
		ci.draw_line(head + Vector2(-2.2, -hr) * k, head + Vector2(-2.2, hr) * k, Color("a04a0a"), 0.8 * k)
		ci.draw_line(head + Vector2(2.2, -hr) * k, head + Vector2(2.2, hr) * k, Color("a04a0a"), 0.8 * k)
		ci.draw_rect(Rect2(head + Vector2(-0.8, -hr - 2.6) * k, Vector2(1.6, 2.2) * k), Color("3a6a2a"))
		var glow_c := Color(1.0, 0.85, 0.3, 0.8 + 0.2 * sin(t * 6.0 + seed))
		ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-2.8 + f, -1.6) * k, head + Vector2(-1.2 + f, -0.2) * k, head + Vector2(-2.8 + f, 0) * k]), glow_c)
		ci.draw_colored_polygon(PackedVector2Array([head + Vector2(1.2 + f, -1.6) * k, head + Vector2(2.8 + f, -0.2) * k, head + Vector2(1.2 + f, 0) * k]), glow_c)
		ci.draw_line(head + Vector2(-2.5, 2.2) * k, head + Vector2(2.5, 2.2) * k, glow_c, 0.9 * k)
	elif body == "skeleton":
		_c(ci, head, (hr + 0.9) * k, ol)
		_c(ci, head, hr * k, skin)
		_c(ci, head + Vector2(-1.2, -1.4) * k, hr * 0.45 * k, skin.lightened(0.15))
		ci.draw_rect(Rect2(head + Vector2(-2.0, 2.6) * k, Vector2(4.0, 2.2) * k), skin.darkened(0.1))
		var se := Color(String(r.get("eyes", "000000")))
		_c(ci, head + Vector2(1.5 * f - 1.4, -0.3) * k, 1.2 * k, Color("120a14"))
		_c(ci, head + Vector2(1.5 * f + 1.4, -0.3) * k, 1.2 * k, Color("120a14"))
		if r.has("eyes"):
			_c(ci, head + Vector2(1.5 * f - 1.4, -0.3) * k, 0.55 * k, se)
			_c(ci, head + Vector2(1.5 * f + 1.4, -0.3) * k, 0.55 * k, se)
	else:
		var has_hair := r.has("hair") and not (String(r.get("hat", "")) in ["helmet", "great_helm", "hood", "mushroom"])
		if has_hair:
			_c(ci, head + Vector2(-0.9 * f, -0.9) * k, (hr + 1.7) * k, ol)
		_c(ci, head, (hr + 0.9) * k, ol)
		if has_hair:
			_c(ci, head + Vector2(-0.9 * f, -0.9) * k, (hr + 0.9) * k, hair)
			# long hair falling behind for some folk
			if id in ["elf", "high_elf", "dark_elf", "succubus", "siren", "banshee", "kitsune", "priestess", "frost_witch", "necro_mistress", "valkyrie", "catfolk", "foxkin", "dryad", "witch"]:
				ci.draw_rect(Rect2(head + Vector2(-hr - 0.4 - 1.2 * f, -1) * k, Vector2(2.4, 9) * k), hair)
				ci.draw_rect(Rect2(head + Vector2(hr - 2.0 - 1.2 * f, -1) * k, Vector2(2.4, 8) * k), hair.darkened(0.15))
		_c(ci, head, hr * k, skin)
		_c(ci, head + Vector2(-1.3, -1.4) * k, hr * 0.42 * k, skin.lightened(0.12))
		if has_hair:
			# fringe
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-hr, -0.6) * k, head + Vector2(-hr * 0.6, -hr) * k, head + Vector2(hr * 0.7, -hr * 0.95) * k, head + Vector2(hr, -0.8) * k, head + Vector2(hr * 0.2 + f, -2.4) * k, head + Vector2(-1.0, -1.6) * k]), hair)
			ci.draw_line(head + Vector2(-hr * 0.5, -hr * 0.85) * k, head + Vector2(hr * 0.3, -hr * 0.95) * k, hair.lightened(0.3), 0.8 * k)
		if bool(r.get("snout", false)):
			var sn := Rect2(head + Vector2((1.8 if f > 0 else -6.2), 0) * k, Vector2(4.4, 2.8) * k)
			ci.draw_rect(sn.grow(0.7 * k), ol)
			ci.draw_rect(sn, skin.darkened(0.08))
			ci.draw_rect(Rect2(sn.position + Vector2((sn.size.x - 1.2 * k) if f > 0 else 0.0, 0.2 * k), Vector2(1.2, 1.0) * k), Color("1a1010"))
		if bool(r.get("beak", false)):
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(1.5 * f, -0.5) * k, head + Vector2(9 * f, 2.5) * k, head + Vector2(1.5 * f, 2.8) * k]), Color("e8dcc0"))
			_c(ci, head + Vector2(1.6 * f, -1.2) * k, 1.3 * k, Color("2a2a30"))
			_c(ci, head + Vector2(1.6 * f, -1.2) * k, 0.7 * k, Color("ffd040"))
		else:
			var eye := Color(String(r.get("eyes", "2a1a30")))
			if bool(r.get("cyclops", false)):
				_c(ci, head + Vector2(1.2 * f, -0.6) * k, 1.8 * k, Color.WHITE)
				_c(ci, head + Vector2(1.6 * f, -0.6) * k, 0.9 * k, Color.BLACK)
			else:
				for ex in [2.6, -0.2]:
					var ep := head + Vector2(ex * f, 0.2) * k
					ci.draw_rect(Rect2(ep + Vector2(-1.1, -1.7) * k, Vector2(2.2, 3.2) * k), OUTLINE)
					ci.draw_rect(Rect2(ep + Vector2(-0.9, -1.4) * k, Vector2(1.8, 2.8) * k), eye)
					ci.draw_rect(Rect2(ep + Vector2(-0.9, 0.4) * k, Vector2(1.8, 1.0) * k), eye.lightened(0.25))
					ci.draw_rect(Rect2(ep + Vector2(-0.7, -1.3) * k, Vector2(0.8, 0.8) * k), Color(1, 1, 1, 0.95))
					ci.draw_rect(Rect2(ep + Vector2(0.3, 0.5) * k, Vector2(0.4, 0.4) * k), Color(1, 1, 1, 0.7))
				# blush
				if skin.get_luminance() > 0.55 and not bool(r.get("snout", false)):
					ci.draw_rect(Rect2(head + Vector2(-2.4 + 1.0 * f, 2.2) * k, Vector2(1.4, 0.8) * k), Color(1.0, 0.5, 0.6, 0.5))
					ci.draw_rect(Rect2(head + Vector2(3.0 + 1.0 * f, 2.2) * k, Vector2(1.4, 0.8) * k), Color(1.0, 0.5, 0.6, 0.5))
				# tiny mouth
				ci.draw_rect(Rect2(head + Vector2(1.0 * f + 0.2, 3.2) * k, Vector2(1.0, 0.5) * k), OUTLINE)
			if bool(r.get("goggles", false)):
				ci.draw_line(head + Vector2(-hr, -2.2) * k, head + Vector2(hr, -2.2) * k, Color("3a2a1a"), 1.0 * k)
				_c(ci, head + Vector2(0.4 * f, -2.6) * k, 1.3 * k, Color("c8a040"))
				_c(ci, head + Vector2(2.6 * f, -2.6) * k, 1.3 * k, Color("c8a040"))
				_c(ci, head + Vector2(0.4 * f, -2.6) * k, 0.7 * k, Color("8ad0ff"))
				_c(ci, head + Vector2(2.6 * f, -2.6) * k, 0.7 * k, Color("8ad0ff"))
		if bool(r.get("tusks", false)):
			ci.draw_line(head + Vector2(1.5 * f, 2.4) * k, head + Vector2(1.8 * f, 0.8) * k, Color.WHITE, 0.9 * k)
		if r.has("beard"):
			var bc := Color(String(r["beard"]))
			var beard := PackedVector2Array([head + Vector2(-2.2, 1.6) * k, head + Vector2(3.2 * f, 1.6) * k, head + Vector2(0.5 * f, 7.5) * k])
			ci.draw_colored_polygon(_grow(beard, 0.7 * k), ol)
			ci.draw_colored_polygon(beard, bc)
			ci.draw_line(head + Vector2(-0.5, 2.5) * k, head + Vector2(0.4 * f, 5.5) * k, bc.lightened(0.25), 0.7 * k)
	# ears
	match String(r.get("ears", "")):
		"point":
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-2.5 * f, -1) * k, head + Vector2(-7.5 * f, -4.5) * k, head + Vector2(-2.5 * f, 1.2) * k]), skin)
			ci.draw_line(head + Vector2(-3.2 * f, -0.6) * k, head + Vector2(-6.5 * f, -3.8) * k, skin.darkened(0.2), 0.6 * k)
		"big":
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-2.5 * f, -2) * k, head + Vector2(-9.5 * f, -3.5) * k, head + Vector2(-2.5 * f, 2) * k]), skin)
			ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-3.2 * f, -1) * k, head + Vector2(-7.5 * f, -2.6) * k, head + Vector2(-3.2 * f, 1) * k]), Color(1.0, 0.6, 0.6, 0.5))
		"wolf", "cat", "fox":
			var ec := hair if String(r["ears"]) != "cat" else hair
			var tall := 7.5 if String(r["ears"]) != "fox" else 9.0
			for sx in [-1.0, 1.0]:
				var e0 := head + Vector2(sx * 3.6 - 0.6, -2.8) * k
				var tri := PackedVector2Array([e0 + Vector2(-1.6, 0) * k, e0 + Vector2(0.4 * sx, -tall + 3.0) * k, e0 + Vector2(1.8, 0.4) * k])
				ci.draw_colored_polygon(_grow(tri, 0.6 * k), OUTLINE)
				ci.draw_colored_polygon(tri, ec)
				ci.draw_colored_polygon(PackedVector2Array([e0 + Vector2(-0.6, -0.4) * k, e0 + Vector2(0.4 * sx, -tall + 4.6) * k, e0 + Vector2(0.9, -0.2) * k]), Color(1.0, 0.75, 0.75, 0.8) if String(r["ears"]) != "wolf" else ec.darkened(0.3))
		"bunny":
			for sx in [-1.0, 1.0]:
				var b0 := head + Vector2(sx * 2.0, -3.6) * k
				var bt := b0 + Vector2(sx * 1.2 + sin(t * 2.0 + seed) * 0.6, -9.0) * k
				ci.draw_line(b0, bt, OUTLINE, 3.6 * k)
				ci.draw_line(b0, bt, skin, 2.4 * k)
				ci.draw_line(b0 + Vector2(0, -1) * k, bt + Vector2(0, 1) * k, Color(1.0, 0.7, 0.8), 1.0 * k)
		"round":
			for sx in [-1.0, 1.0]:
				_c(ci, head + Vector2(sx * 3.8, -3.6) * k, 2.4 * k, OUTLINE)
				_c(ci, head + Vector2(sx * 3.8, -3.6) * k, 1.8 * k, skin)
				_c(ci, head + Vector2(sx * 3.8, -3.6) * k, 1.0 * k, Color(1.0, 0.65, 0.7))
	if bool(r.get("antlers", false)):
		for sx in [-1.0, 1.0]:
			var a0 := head + Vector2(sx * 2.5, -4) * k
			ci.draw_line(a0, a0 + Vector2(sx * 3.5, -6) * k, Color("8a6a40"), 1.3 * k)
			ci.draw_line(a0 + Vector2(sx * 1.8, -3) * k, a0 + Vector2(sx * 0.5, -6.5) * k, Color("8a6a40"), 1.0 * k)
			ci.draw_line(a0 + Vector2(sx * 3.0, -5) * k, a0 + Vector2(sx * 6.0, -6) * k, Color("8a6a40"), 1.0 * k)
	if bool(r.get("antennae", false)):
		for sx in [-1.0, 1.0]:
			var n0 := head + Vector2(sx * 1.5, -4.5) * k
			ci.draw_line(n0, n0 + Vector2(sx * 3.0, -5.0) * k, Color("6a5a4a"), 0.8 * k)
			_c(ci, n0 + Vector2(sx * 3.0, -5.0) * k, 1.0 * k, Color("f0e0c0"))
	# horns
	match String(r.get("horns", "")):
		"curl", "back":
			for hx in [-1.0, 1.0]:
				var h0 := head + Vector2(hx * 2.2, -3.4) * k
				var h1 := h0 + Vector2(hx * 2.0 - 1.4 * f, -4.0) * k
				ci.draw_line(h0, h1, OUTLINE, 2.4 * k)
				ci.draw_line(h0, h1, Color("e8dcc0"), 1.3 * k)
		"bull":
			for hx in [-1.0, 1.0]:
				ci.draw_line(head + Vector2(hx * 3, -2) * k, head + Vector2(hx * 7.5, -6.5) * k, OUTLINE, 2.8 * k)
				ci.draw_line(head + Vector2(hx * 3, -2) * k, head + Vector2(hx * 7.5, -6.5) * k, Color("e8dcc0"), 1.6 * k)
		"goat":
			ci.draw_arc(head + Vector2(-1.5, -3) * k, 2.5 * k, PI, TAU, 6, Color("c8b898"), 1.3 * k)
	_hat(ci, r, head, hr, k, cloth, f, t, seed)
	if Season.festive() and not r.has("hat") and not bool(r.get("pumpkin", false)) and int(seed) % 3 != 2:
		var sh := PackedVector2Array([head + Vector2(-hr, -2.6) * k, head + Vector2(-0.5 * f, -hr - 5.0) * k, head + Vector2(hr, -2.6) * k])
		var droop := PackedVector2Array([head + Vector2(-0.5 * f, -hr - 5.0) * k, head + Vector2(-5.0 * f, -hr - 2.6) * k, head + Vector2(-1.5 * f, -hr - 2.0) * k])
		ci.draw_colored_polygon(_grow(sh, 0.7 * k), OUTLINE)
		_outline(ci, droop, 0.7 * k)
		ci.draw_colored_polygon(sh, Color("d02030"))
		ci.draw_colored_polygon(droop, Color("b01828"))
		ci.draw_rect(Rect2(head + Vector2(-hr - 0.4, -3.6) * k, Vector2(hr * 2.0 + 0.8, 1.8) * k), Color("f4f8ff"))
		_c(ci, head + Vector2(-5.0 * f, -hr - 3.0) * k, 1.3 * k, Color("f4f8ff"))
	if bool(r.get("halo", false)):
		var hc := Color("ffe080") if id != "fallen_angel" else Color("6a6a6a")
		ci.draw_arc(head + Vector2(0, -9) * k, 3.5 * k, 0, TAU if id != "fallen_angel" else PI * 1.4, 10, hc, 1.0 * k)
	if r.has("horn"):
		ci.draw_line(head + Vector2(1 * f, -3) * k, head + Vector2(3 * f, -9) * k, Color("ffd040"), 1.2 * k)
	_held(ci, r, hand, k, t, f, seed)
	_wings_front(ci, r, p, k, t, f)

const OUTLINE := Color(0.1, 0.05, 0.15, 1.0)

## Tiny circles are drawn as pixel squares (cheap and crisp at this size).
static func _c(ci: CanvasItem, p: Vector2, r: float, col: Color) -> void:
	if r <= 2.2:
		ci.draw_rect(Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), col)
	else:
		ci.draw_circle(p, r, col)

static func _grow(pts: PackedVector2Array, d: float) -> PackedVector2Array:
	var c := Vector2.ZERO
	for q in pts:
		c += q
	c /= float(pts.size())
	var out := PackedVector2Array()
	for q in pts:
		var v := q - c
		out.append(q + (v.normalized() * d if v.length() > 0.01 else Vector2.ZERO))
	return out

## Fan-filled convex polygon without triangulation (never errors).
static func _fill(ci: CanvasItem, pts: PackedVector2Array, col: Color) -> void:
	for i in range(1, pts.size() - 1):
		ci.draw_primitive(PackedVector2Array([pts[0], pts[i], pts[i + 1]]), PackedColorArray([col, col, col]), PackedVector2Array())

## Outline for any polygon (safe for concave shapes): a thick closed line.
static func _outline(ci: CanvasItem, pts: PackedVector2Array, w: float) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, OUTLINE, w * 2.0)

static func _shadow(ci: CanvasItem, p: Vector2, k: float, flying: bool) -> void:
	var w := 6.0 * k * (0.6 if flying else 1.0)
	var pts := PackedVector2Array()
	for i in range(10):
		var a := float(i) / 10.0 * TAU
		pts.append(p + Vector2(cos(a) * w, sin(a) * w * 0.28))
	ci.draw_colored_polygon(pts, Color(0, 0, 0.05, 0.35))

static func _tail(ci: CanvasItem, r: Dictionary, p: Vector2, k: float, t: float, f: float, seed: float, skin: Color, hair: Color) -> void:
	var kind := String(r["tail"])
	var tp := p + Vector2(-4 * f, -8) * k
	var wag := sin(t * 4.0 + seed) * 2.0
	match kind:
		"fox", "cat", "wolf":
			var tc := hair
			var tip := tp + Vector2(-7 * f, -5 + wag) * k
			var mid := tp + Vector2(-5 * f, 0) * k
			var w := 2.4 if kind == "fox" else (1.4 if kind == "cat" else 2.0)
			ci.draw_line(tp, mid, OUTLINE, (w + 1.4) * k)
			ci.draw_line(mid, tip, OUTLINE, (w + 1.4) * k)
			ci.draw_line(tp, mid, tc, w * k)
			ci.draw_line(mid, tip, tc, w * k)
			if kind == "fox":
				_c(ci, tip, 1.6 * k, Color("f8f4f0"))
		"rat":
			ci.draw_line(tp, tp + Vector2(-5 * f, 1) * k, Color("d89a9a"), 0.9 * k)
			ci.draw_line(tp + Vector2(-5 * f, 1) * k, tp + Vector2(-9 * f, -2 + wag) * k, Color("d89a9a"), 0.8 * k)
		_:
			var tc2 := skin.darkened(0.1)
			var tip2 := tp + Vector2(-6 * f, -2 + wag) * k
			ci.draw_line(tp, tip2, OUTLINE, 3.0 * k)
			ci.draw_line(tp, tip2, tc2, 1.6 * k)
			if kind == "devil":
				ci.draw_colored_polygon(PackedVector2Array([tip2 + Vector2(0, -2) * k, tip2 + Vector2(-2.5 * f, 0) * k, tip2 + Vector2(0, 2) * k]), tc2)

static func _hat(ci: CanvasItem, r: Dictionary, head: Vector2, hr: float, k: float, cloth: Color, f: float, t: float, seed: float) -> void:
	var hat := String(r.get("hat", ""))
	match hat:
		"witch", "witch_blue", "witch_brown":
			var hc := Color("1e1a2a") if hat == "witch" else (Color("2a4a8a") if hat == "witch_blue" else Color("6a4a2a"))
			var cone := PackedVector2Array([head + Vector2(-3.8, -4) * k, head + Vector2(-2.5 * f, -15) * k, head + Vector2(3.8, -4) * k])
			ci.draw_colored_polygon(_grow(cone, 0.8 * k), OUTLINE)
			ci.draw_colored_polygon(cone, hc)
			ci.draw_rect(Rect2(head + Vector2(-7, -5) * k, Vector2(14, 2.0) * k).grow(0.6 * k), OUTLINE)
			ci.draw_rect(Rect2(head + Vector2(-7, -5) * k, Vector2(14, 2.0) * k), hc)
			ci.draw_rect(Rect2(head + Vector2(-3.5, -6.6) * k, Vector2(7, 1.4) * k), Color("8a5ad8") if hat != "witch_blue" else Color("d0f0ff"))
		"wizard":
			var wc := PackedVector2Array([head + Vector2(-5, -3) * k, head + Vector2(-1 * f, -15) * k, head + Vector2(5, -3) * k])
			ci.draw_colored_polygon(_grow(wc, 0.8 * k), OUTLINE)
			ci.draw_colored_polygon(wc, cloth)
			_c(ci, head + Vector2(0, -7) * k, 0.9 * k, Color("ffd84a"))
			_c(ci, head + Vector2(1.5, -10) * k, 0.6 * k, Color("ffd84a"))
		"pointy_red":
			var pc := PackedVector2Array([head + Vector2(-4.8, -2) * k, head + Vector2(-1 * f, -13) * k, head + Vector2(4.8, -2) * k])
			ci.draw_colored_polygon(_grow(pc, 0.8 * k), OUTLINE)
			ci.draw_colored_polygon(pc, Color("c02020"))
		"helmet":
			ci.draw_arc(head, (hr + 0.7) * k, PI, TAU, 10, OUTLINE, 3.4 * k)
			ci.draw_arc(head, (hr + 0.7) * k, PI, TAU, 10, Color("a0a0b8"), 2.2 * k)
			ci.draw_line(head + Vector2(-hr * 0.4, -hr - 0.4) * k, head + Vector2(hr * 0.2, -hr - 0.6) * k, Color("e0e0f0"), 0.8 * k)
		"great_helm", "wing_helm":
			var gh := Rect2(head + Vector2(-hr - 0.6, -hr - 0.8) * k, Vector2(hr * 2.0 + 1.2, hr * 2.0 + 0.8) * k)
			ci.draw_rect(gh.grow(0.8 * k), OUTLINE)
			ci.draw_rect(gh, Color("5a5a70") if hat == "great_helm" else Color("b0b8d0"))
			ci.draw_rect(Rect2(gh.position, Vector2(gh.size.x, 1.2 * k)), Color("9a9ab8"))
			ci.draw_rect(Rect2(head + Vector2(-hr + 1.0 + f, -1.0) * k, Vector2(hr * 2.0 - 2.0, 1.0) * k), Color(String(r.get("eyes", "101018"))))
			if hat == "wing_helm":
				for sx in [-1.0, 1.0]:
					ci.draw_colored_polygon(PackedVector2Array([head + Vector2(sx * hr, -2) * k, head + Vector2(sx * (hr + 4.5), -7) * k, head + Vector2(sx * (hr + 1), -4.5) * k]), Color("f0f0ff"))
		"hood":
			var hd := PackedVector2Array([head + Vector2(-hr - 1.2, 2.5) * k, head + Vector2(-hr - 0.8, -2) * k, head + Vector2(-1.5 * f, -hr - 4.5) * k, head + Vector2(hr + 0.8, -2) * k, head + Vector2(hr + 1.2, 2.5) * k, head + Vector2(hr - 0.5, -1) * k, head + Vector2(-hr + 0.5, -1) * k])
			_outline(ci, hd, 0.8 * k)
			ci.draw_colored_polygon(hd, cloth.darkened(0.2))
			ci.draw_line(head + Vector2(-hr - 0.6, -1.5) * k, head + Vector2(-1.5 * f, -hr - 3.8) * k, cloth.lightened(0.15), 0.8 * k)
		"crown", "circlet", "skull_crown":
			var gc := Color("e8c040") if hat == "crown" else (Color("d0d8f0") if hat == "circlet" else Color("e8dcc0"))
			ci.draw_rect(Rect2(head + Vector2(-3.8, -5.8) * k, Vector2(7.6, 1.8) * k).grow(0.5 * k), OUTLINE)
			ci.draw_rect(Rect2(head + Vector2(-3.8, -5.8) * k, Vector2(7.6, 1.8) * k), gc)
			if hat == "crown":
				for i in range(3):
					ci.draw_colored_polygon(PackedVector2Array([head + Vector2(-3.5 + i * 2.8, -5.5) * k, head + Vector2(-2.6 + i * 2.8, -8.5) * k, head + Vector2(-1.8 + i * 2.8, -5.5) * k]), gc)
			elif hat == "circlet":
				_c(ci, head + Vector2(0, -5) * k, 0.9 * k, Color("8ad0ff"))
			else:
				for sx in [-1.0, 1.0]:
					var sk := head + Vector2(sx * 4.2, -6.5) * k
					_c(ci, sk, 1.9 * k, OUTLINE)
					_c(ci, sk, 1.4 * k, Color("e8dcc0"))
					ci.draw_rect(Rect2(sk + Vector2(-0.8, -0.4) * k, Vector2(0.6, 0.6) * k), Color("1a1020"))
					ci.draw_rect(Rect2(sk + Vector2(0.2, -0.4) * k, Vector2(0.6, 0.6) * k), Color("1a1020"))
		"feather_cap":
			ci.draw_rect(Rect2(head + Vector2(-4.5, -5.2) * k, Vector2(9, 2.8) * k).grow(0.6 * k), OUTLINE)
			ci.draw_rect(Rect2(head + Vector2(-4.5, -5.2) * k, Vector2(9, 2.8) * k), cloth.darkened(0.2))
			ci.draw_line(head + Vector2(-2 * f, -5) * k, head + Vector2(-6 * f, -10) * k, Color("e0d040"), 1.1 * k)
		"tricorn":
			var tc := PackedVector2Array([head + Vector2(-6.5, -3.5) * k, head + Vector2(0, -8.5) * k, head + Vector2(6.5, -3.5) * k])
			ci.draw_colored_polygon(_grow(tc, 0.8 * k), OUTLINE)
			ci.draw_colored_polygon(tc, Color("2a2018"))
			ci.draw_line(head + Vector2(-6, -3.8) * k, head + Vector2(6, -3.8) * k, Color("c8a040"), 0.7 * k)
		"mushroom":
			var cap_c := Color("a060e0")
			var cap := PackedVector2Array([head + Vector2(-8, -1.5) * k, head + Vector2(-6, -6.5) * k, head + Vector2(0, -9) * k, head + Vector2(6, -6.5) * k, head + Vector2(8, -1.5) * k])
			ci.draw_colored_polygon(_grow(cap, 0.8 * k), OUTLINE)
			ci.draw_colored_polygon(cap, cap_c)
			for d in [Vector2(-4, -5), Vector2(1, -7), Vector2(4.5, -4)]:
				_c(ci, head + d * k, 1.0 * k, Color("f0e8ff"))
			DarkArt.glow(ci, head + Vector2(0, -5) * k, 8.0 * k, Color("c080ff"), 0.3)

## Items carried in the hand.
static func _held(ci: CanvasItem, r: Dictionary, hand: Vector2, k: float, t: float, f: float, seed: float) -> void:
	match String(r.get("held", "")):
		"sword":
			var tip := hand + Vector2(4 * f, -9) * k
			ci.draw_line(hand, tip, OUTLINE, 2.4 * k)
			ci.draw_line(hand, tip, Color("d8d8e8"), 1.2 * k)
			ci.draw_line(hand + Vector2(-1.6, 0.6) * k, hand + Vector2(1.6, -0.6) * k, Color("c8a040"), 1.2 * k)
		"spear":
			var top := hand + Vector2(2 * f, -16) * k
			ci.draw_line(hand + Vector2(-1 * f, 5) * k, top, OUTLINE, 2.0 * k)
			ci.draw_line(hand + Vector2(-1 * f, 5) * k, top, Color("8a6a40"), 1.0 * k)
			ci.draw_colored_polygon(PackedVector2Array([top + Vector2(-1.4, 0) * k, top + Vector2(0.4 * f, -4) * k, top + Vector2(1.4, 0) * k]), Color("e0e0f0"))
		"staff":
			var top2 := hand + Vector2(1 * f, -15) * k
			ci.draw_line(hand + Vector2(-0.5 * f, 6) * k, top2, OUTLINE, 2.2 * k)
			ci.draw_line(hand + Vector2(-0.5 * f, 6) * k, top2, Color("6a4a2a"), 1.1 * k)
			var gc := Color(String(r.get("glow", "c080ff")))
			DarkArt.glow(ci, top2, 6.0 * k, gc, 0.5)
			_c(ci, top2, 1.6 * k, gc)
			_c(ci, top2 + Vector2(-0.5, -0.5) * k, 0.6 * k, Color.WHITE)
		"scythe":
			var top3 := hand + Vector2(-1 * f, -16) * k
			ci.draw_line(hand + Vector2(0.5 * f, 6) * k, top3, OUTLINE, 2.2 * k)
			ci.draw_line(hand + Vector2(0.5 * f, 6) * k, top3, Color("4a3a2a"), 1.1 * k)
			var blade := PackedVector2Array([top3, top3 + Vector2(8 * f, 1) * k, top3 + Vector2(11 * f, 5) * k, top3 + Vector2(6 * f, 2.5) * k, top3 + Vector2(0, 1.6) * k])
			_outline(ci, blade, 0.6 * k)
			ci.draw_colored_polygon(blade, Color("c8d0e0"))
		"lantern":
			var lp := hand + Vector2(0.5 * f, 3) * k
			ci.draw_line(hand, lp + Vector2(0, -2) * k, Color("2a2030"), 0.8 * k)
			ci.draw_rect(Rect2(lp + Vector2(-1.8, -2) * k, Vector2(3.6, 4.4) * k).grow(0.5 * k), OUTLINE)
			var fl := DarkArt.flicker(t, seed)
			ci.draw_rect(Rect2(lp + Vector2(-1.8, -2) * k, Vector2(3.6, 4.4) * k), Color(1.0, 0.82, 0.4, 0.8 + 0.2 * fl))
			DarkArt.glow(ci, lp, 9.0 * k, Color("ffb040"), 0.45 * fl)
		"flask":
			var fp := hand + Vector2(0.8 * f, -1.5) * k
			_c(ci, fp, 2.0 * k, OUTLINE)
			_c(ci, fp, 1.5 * k, Color("6aff9a"))
			ci.draw_rect(Rect2(fp + Vector2(-0.5, -3.2) * k, Vector2(1.0, 1.6) * k), Color("d0d0e0"))
		"bow":
			ci.draw_arc(hand + Vector2(1.5 * f, 0) * k, 5.0 * k, -PI * 0.5 - 1.0 if f > 0 else PI * 0.5 - 1.0, -PI * 0.5 + 1.0 + PI if f > 0 else PI * 0.5 + 1.0 + PI, 8, Color("8a6a40"), 1.0 * k)

static func _wings_back(ci: CanvasItem, r: Dictionary, p: Vector2, k: float, t: float, f: float) -> void:
	var w := String(r.get("wings", ""))
	if w == "":
		return
	var flap := sin(t * (14.0 if bool(r.get("fly", false)) else 2.0)) * 3.0
	var base := p + Vector2(-1 * f, -17) * k
	match w:
		"fairy":
			var c := Color(String(r.get("glow", "ffffff")))
			ci.draw_colored_polygon(PackedVector2Array([base, base + Vector2(-8 * f, -9 - flap) * k, base + Vector2(-5 * f, 1) * k]), Color(c.r, c.g, c.b, 0.55))
			ci.draw_colored_polygon(PackedVector2Array([base, base + Vector2(-7 * f, 5 + flap * 0.5) * k, base + Vector2(-2 * f, 4) * k]), Color(c.r, c.g, c.b, 0.45))
		"bat", "dragon", "dragon_small":
			var c2 := Color(String(r["skin"])).darkened(0.35) if w != "dragon_small" else Color("8a2a2a")
			var wing := PackedVector2Array([base, base + Vector2(-10 * f, -8 - flap) * k, base + Vector2(-9 * f, -1) * k, base + Vector2(-6 * f, 1) * k, base + Vector2(-3 * f, 3) * k])
			_outline(ci, wing, 0.8 * k)
			for wi in range(1, wing.size() - 1):
				ci.draw_primitive(PackedVector2Array([wing[0], wing[wi], wing[wi + 1]]), PackedColorArray([c2, c2, c2]), PackedVector2Array())
			ci.draw_line(base, base + Vector2(-10 * f, -8 - flap) * k, c2.lightened(0.3), 0.8 * k)
		"moth":
			for sy in [-1.0, 1.0]:
				var mw := PackedVector2Array([base, base + Vector2(-9 * f, (-7 - flap) * (1.0 if sy < 0 else -0.6)) * k, base + Vector2(-6 * f, sy * 2.0) * k])
				_outline(ci, mw, 0.7 * k)
				_fill(ci, mw, Color("d8c8a8"))
				_c(ci, base + Vector2(-6 * f, -3.5 * (1.0 if sy < 0 else -0.5)) * k, 1.2 * k, Color("6a4a8a"))
		"feather", "dark_feather", "feather_white":
			var col := Color("6a4a2a")
			if w == "dark_feather":
				col = Color("1a1a24")
			elif w == "feather_white":
				col = Color("f0f0ff")
			var fw := PackedVector2Array([base, base + Vector2(-11 * f, -10 - flap) * k, base + Vector2(-12 * f, -2) * k, base + Vector2(-5 * f, 4) * k])
			_outline(ci, fw, 0.8 * k)
			_fill(ci, fw, col)
			for i in range(3):
				ci.draw_line(base + Vector2(-4 * f, 1) * k, base + Vector2((-8 - i * 1.5) * f, -6 + i * 3 - flap * 0.5) * k, col.darkened(0.2), 0.6 * k)

static func _wings_front(_ci: CanvasItem, _r: Dictionary, _p: Vector2, _k: float, _t: float, _f: float) -> void:
	pass

static func _ghost(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, cloth: Color, r: Dictionary, f: float, seed: float) -> void:
	var c := p + Vector2(0, -16) * s
	var col := Color(cloth.r, cloth.g, cloth.b, 0.6)
	_c(ci, c + Vector2(0, -4) * s, 5.5 * s, col)
	var pts := PackedVector2Array([c + Vector2(-5.5, -4) * s, c + Vector2(5.5, -4) * s, c + Vector2(5.5, 6) * s])
	for i in range(4):
		pts.append(c + Vector2(5.5 - float(i + 1) * 2.75, 6.0 + (2.0 if i % 2 == 0 else 0.0) + sin(t * 4.0 + float(i) + seed)) * s)
	ci.draw_colored_polygon(pts, col)
	var eye := Color(String(r.get("eyes", "101020")))
	_c(ci, c + Vector2(1.8 * f - 1.5, -4.5) * s, 1.1 * s, eye)
	_c(ci, c + Vector2(1.8 * f + 1.5, -4.5) * s, 1.1 * s, eye)
	if r.has("hair"):
		ci.draw_line(c + Vector2(-5, -8) * s, c + Vector2(-8 * f, 2) * s, Color(String(r["hair"]), 0.6), 1.5 * s)

static func _dragon(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, belly: Color, f: float, seed: float) -> void:
	var c := p + Vector2(0, -14) * s
	var flap := sin(t * 9.0 + seed) * 5.0
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-2 * f, -2) * s, c + Vector2(-9 * f, -12 - flap) * s, c + Vector2(-4 * f, 1) * s]), skin.darkened(0.3))
	_c(ci, c, 5.0 * s, skin)
	ci.draw_rect(Rect2(c + Vector2(-3, 1) * s, Vector2(6, 2.5) * s), belly)
	ci.draw_line(c + Vector2(-4 * f, 1) * s, c + Vector2(-11 * f, 3 + sin(t * 3.0) * 2.0) * s, skin, 1.8 * s)
	var head := c + Vector2(6 * f, -4) * s
	_c(ci, head, 3.2 * s, skin)
	ci.draw_rect(Rect2(head + Vector2((1.0 if f > 0 else -5.0), -0.5) * s, Vector2(4, 2) * s), skin)
	_c(ci, head + Vector2(1 * f, -1) * s, 0.8 * s, Color("ffd040"))
	ci.draw_line(head + Vector2(-1 * f, -2.5) * s, head + Vector2(-3 * f, -6) * s, Color("e8dcc0"), 1.0 * s)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(1 * f, -2) * s, c + Vector2(8 * f, -13 - flap) * s, c + Vector2(4 * f, 0) * s]), skin.darkened(0.15))

static func _bird(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, tail: Color, f: float, seed: float) -> void:
	var c := p + Vector2(0, -14) * s
	var flap := sin(t * 10.0 + seed) * 6.0
	for i in range(3):
		ci.draw_line(c + Vector2(-3 * f, 1) * s, c + Vector2((-10 - i * 2) * f, 4 + i * 2) * s, tail if i % 2 == 0 else skin, 1.5 * s)
	_c(ci, c, 4.0 * s, skin)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-1 * f, -1) * s, c + Vector2(-8 * f, -10 - flap) * s, c + Vector2(3 * f, -2) * s]), tail)
	_c(ci, c + Vector2(4 * f, -3) * s, 2.4 * s, skin)
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(6 * f, -3.5) * s, c + Vector2(8.5 * f, -2.5) * s, c + Vector2(6 * f, -1.8) * s]), Color("ffd040"))
	DarkArt.flame(ci, c + Vector2(-2 * f, -4) * s, s * 0.6, t, seed, Color("ff8030"))

static func _horse(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, cloth: Color, hair: Color, r: Dictionary, f: float, walking: bool, seed: float, centaur: bool) -> void:
	var step := sin(t * 10.0 + seed) * 2.0 if walking else 0.0
	var body_c := p + Vector2(-2 * f, -10) * s
	var coat := skin if not centaur else cloth
	for lx in [-6.0, -3.0, 3.0, 6.0]:
		var ph := step if lx < 0 else -step
		ci.draw_line(body_c + Vector2(lx, 2) * s, p + Vector2(-2 * f + lx + ph, 0) * s, coat.darkened(0.2), 1.6 * s)
	ci.draw_rect(Rect2(body_c + Vector2(-8, -3) * s, Vector2(16, 6) * s), coat)
	ci.draw_line(body_c + Vector2(-8 * f, -2) * s, body_c + Vector2(-12 * f, 3) * s, hair if centaur else Color(String(r["cloth"])), 1.6 * s)
	if centaur:
		var tp := body_c + Vector2(6 * f, -3) * s
		ci.draw_colored_polygon(PackedVector2Array([tp + Vector2(-3, 0) * s, tp + Vector2(-2.5, -9) * s, tp + Vector2(2.5, -9) * s, tp + Vector2(3, 0) * s]), Color("5a3a2a"))
		_c(ci, tp + Vector2(0, -12) * s, 3.4 * s, skin)
		_c(ci, tp + Vector2(-0.5 * f, -12.8) * s, 3.8 * s, hair)
		_c(ci, tp + Vector2(0.6 * f, -12) * s, 3.0 * s, skin)
		_c(ci, tp + Vector2(1.8 * f, -12.4) * s, 0.7 * s, Color.BLACK)
		ci.draw_line(tp + Vector2(1 * f, -7) * s, tp + Vector2(5 * f, -15) * s, Color("8a6a3a"), 1.0 * s)
	else:
		var neck := body_c + Vector2(7 * f, -2) * s
		ci.draw_line(neck, neck + Vector2(3 * f, -7) * s, coat, 3.0 * s)
		var head := neck + Vector2(4.5 * f, -8) * s
		ci.draw_rect(Rect2(head + Vector2((0.0 if f > 0 else -6.0), -1.5) * s, Vector2(6, 3) * s), coat)
		_c(ci, head + Vector2(1.5 * f, -1) * s, 0.8 * s, Color(String(r.get("glow", "ffffff"))))
		DarkArt.flame(ci, neck + Vector2(0, -4) * s, s * 0.7, t, seed, Color(String(r["cloth"])))
		if r.has("horn"):
			ci.draw_line(head + Vector2(1 * f, -1.5) * s, head + Vector2(3 * f, -6) * s, Color("c49bff"), 1.0 * s)

static func _pup(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, r: Dictionary, f: float, walking: bool, seed: float) -> void:
	_shadow(ci, p, s * 0.9, false)
	var step := sin(t * 12.0 + seed) * 1.6 if walking else 0.0
	var c := p + Vector2(0, -6) * s
	var bones := bool(r.get("bones", false))
	for lx in [-4.0, -2.0, 2.5, 4.5]:
		var ph := step if lx < 0 else -step
		ci.draw_line(c + Vector2(lx, 1) * s, p + Vector2(lx + ph, 0) * s, OUTLINE, 2.4 * s)
		ci.draw_line(c + Vector2(lx, 1) * s, p + Vector2(lx + ph, 0) * s, skin.darkened(0.1), 1.2 * s)
	var body := Rect2(c + Vector2(-5.5, -2.5) * s, Vector2(11, 5) * s)
	ci.draw_rect(body.grow(0.8 * s), OUTLINE)
	ci.draw_rect(body, skin)
	if bones:
		for i in range(3):
			ci.draw_line(c + Vector2(-3 + i * 2.2, -2.2) * s, c + Vector2(-3 + i * 2.2, 2.2) * s, Color("2a2a30"), 0.7 * s)
	else:
		ci.draw_rect(Rect2(body.position, Vector2(body.size.x, 1.2 * s)), skin.lightened(0.2))
	# tail
	var wag := sin(t * 9.0 + seed) * 2.0
	ci.draw_line(c + Vector2(-5.5 * f, -1.5) * s, c + Vector2(-8.5 * f, -5 + wag) * s, OUTLINE, 2.2 * s)
	ci.draw_line(c + Vector2(-5.5 * f, -1.5) * s, c + Vector2(-8.5 * f, -5 + wag) * s, skin, 1.1 * s)
	# head
	var hd := c + Vector2(5.5 * f, -4) * s
	_c(ci, hd, 3.6 * s, OUTLINE)
	_c(ci, hd, 2.9 * s, skin)
	ci.draw_rect(Rect2(hd + Vector2((1.2 if f > 0 else -4.2), 0.2) * s, Vector2(3.0, 1.8) * s), skin.darkened(0.08))
	var cat := bool(r.get("cat", false))
	for ex in [-1.6, 1.4]:
		var e0 := hd + Vector2(ex, -2.2) * s
		ci.draw_colored_polygon(PackedVector2Array([e0 + Vector2(-1.2, 0) * s, e0 + Vector2(0, -2.8 if cat else -2.2) * s, e0 + Vector2(1.2, 0) * s]), skin.darkened(0.15))
	var eye := Color(String(r.get("eyes", "ffd040")))
	ci.draw_rect(Rect2(hd + Vector2(1.0 * f - 0.5, -1.2) * s, Vector2(1.1, 1.3) * s), eye)
	if r.has("glow"):
		DarkArt.flame(ci, hd + Vector2(-1.5 * f, -2.5) * s, s * 0.45, t, seed, Color(String(r["glow"])))

static func _slime(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, cloth: Color, r: Dictionary, seed: float) -> void:
	_shadow(ci, p, s, false)
	var squish := sin(t * 4.0 + seed) * 0.12
	var w := 7.0 * (1.0 + squish)
	var h := 8.0 * (1.0 - squish)
	var pts := PackedVector2Array()
	for i in range(14):
		var a := PI + float(i) / 13.0 * PI
		pts.append(p + Vector2(cos(a) * w, sin(a) * h - 0.5) * s)
	pts.append(p + Vector2(w, 0) * s)
	pts.append(p + Vector2(-w, 0) * s)
	_outline(ci, pts, 0.9 * s)
	ci.draw_colored_polygon(pts, Color(skin.r, skin.g, skin.b, 0.92))
	ci.draw_rect(Rect2(p + Vector2(-w + 1.0, -2.0) * s, Vector2(w * 2.0 - 2.0, 2.0) * s), cloth)
	_c(ci, p + Vector2(-3, -h + 2.5) * s, 1.4 * s, Color(1, 1, 1, 0.8))
	ci.draw_rect(Rect2(p + Vector2(-2.8, -h * 0.55) * s, Vector2(1.4, 2.0) * s), OUTLINE)
	ci.draw_rect(Rect2(p + Vector2(1.4, -h * 0.55) * s, Vector2(1.4, 2.0) * s), OUTLINE)
	ci.draw_line(p + Vector2(-0.8, -h * 0.3) * s, p + Vector2(0.8, -h * 0.3) * s, OUTLINE, 0.6 * s)

static func _eye(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, cloth: Color, r: Dictionary, f: float, seed: float) -> void:
	_shadow(ci, p, s * 0.7, true)
	var c := p + Vector2(0, -18 + sin(t * 2.0 + seed) * 2.0) * s
	for i in range(5):
		var a := PI * 0.3 + float(i) * PI * 0.1
		var tip := c + Vector2(cos(a) * 9.0, sin(a) * 9.0 + sin(t * 3.0 + float(i)) * 1.5) * s
		ci.draw_line(c, tip, cloth.darkened(0.2), 1.2 * s)
	_c(ci, c, 6.0 * s, OUTLINE)
	_c(ci, c, 5.2 * s, skin)
	_c(ci, c + Vector2(-1.6, -1.6) * s, 2.0 * s, Color(1, 1, 1, 0.8))
	var look := Vector2(1.6 * f + sin(t * 0.7 + seed), sin(t * 0.9) * 0.8)
	_c(ci, c + look * s, 2.6 * s, Color(String(r.get("eyes", "40a0ff"))))
	_c(ci, c + look * s, 1.3 * s, OUTLINE)
	ci.draw_line(c + Vector2(-5, 2) * s, c + Vector2(-2, 1) * s, cloth, 0.6 * s)

static func _mimic(ci: CanvasItem, p: Vector2, s: float, t: float, skin: Color, trim: Color, seed: float) -> void:
	_shadow(ci, p, s, false)
	var hop := absf(sin(t * 4.0 + seed)) * 2.0
	var b := Rect2(p + Vector2(-7, -8 - hop) * s, Vector2(14, 8) * s)
	ci.draw_rect(b.grow(0.9 * s), OUTLINE)
	ci.draw_rect(b, skin)
	var open := (0.5 + 0.5 * sin(t * 3.0 + seed)) * 3.0
	var lid := Rect2(p + Vector2(-7, -13 - hop - open) * s, Vector2(14, 5) * s)
	ci.draw_rect(Rect2(p + Vector2(-6, -9 - hop - open) * s, Vector2(12, open + 1.0) * s), Color("5a0a1a"))
	for i in range(5):
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(-5 + i * 2.5, -8 - hop) * s, p + Vector2(-4 + i * 2.5, -10 - hop) * s, p + Vector2(-3 + i * 2.5, -8 - hop) * s]), Color.WHITE)
	ci.draw_rect(lid.grow(0.9 * s), OUTLINE)
	ci.draw_rect(lid, skin.lightened(0.1))
	ci.draw_rect(Rect2(lid.position + Vector2(0, lid.size.y - 1.2 * s), Vector2(lid.size.x, 1.2 * s)), trim)
	ci.draw_rect(Rect2(b.position + Vector2(b.size.x * 0.5 - 1.2 * s, 1.0 * s), Vector2(2.4, 2.4) * s), trim)
	_c(ci, p + Vector2(-3, -7 - hop - open) * s, 0.9 * s, Color("ffd040"))
	_c(ci, p + Vector2(3, -7 - hop - open) * s, 0.9 * s, Color("ffd040"))
