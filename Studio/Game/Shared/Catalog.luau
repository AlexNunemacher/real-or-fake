--[[
	REAL OR FAKE - what the Guidebook knows about all 47 items. The words come from Item List.md, short enough for a phone.
	The models are built by MapBuilder.Collection, the names of the items (boltbot ...) are the same there.

	Catalog.items.boltbot = {
		id = "boltbot", name = "Boltbot", family = "Robots", level = "Common", launch = true, about = "one short sentence",
		count = { "6 big rivets on the chest", "Only 5 big rivets" },      -- the real one, the fake. The same for color, label, seams
		weight = { 120, 80 },                                          -- gram: real, fake
		uv = { mark = "star", at = "left foot", wrong = { ... } },     -- wrong = what a fake can show: { mark, at } or {} for nothing at all
		serial = { "B", "8" },                                         -- first letters of the number: real, fake. "" = no number, only a line
	}
	Catalog.order     all ids in the order of the Guidebook
	Catalog.families  { Robots = { "boltbot", ... }, ... }   and   Catalog.familyOrder
	Catalog.launch    only the ids that are in the game now
]]
local Catalog = { items = {}, order = {}, families = {}, familyOrder = {}, launch = {} }

local function add(family, launch, level, id, name, about, count, color, label, seams, weight, uv, serial)
	local mark = { mark = uv[1], at = uv[2], wrong = {} }
	for i = 3, #uv do table.insert(mark.wrong, uv[i]) end
	Catalog.items[id] = {
		id = id, name = name, family = family, level = level, launch = launch, about = about,
		count = count, color = color, label = label, seams = seams, weight = weight, uv = mark, serial = serial,
	}
	table.insert(Catalog.order, id)
	if not Catalog.families[family] then Catalog.families[family] = {}; table.insert(Catalog.familyOrder, family) end
	table.insert(Catalog.families[family], id)
	if launch then table.insert(Catalog.launch, id) end
end
-- the usual fake marks: nothing at all, or the right mark in the wrong place
local function mark(name, at, wrongAt) return { name, at, {}, { name, wrongAt } } end

---------------------------------------------------------------- Robots
add("Robots", true, "Common", "boltbot", "Boltbot", "Teal wind-up robot with a red pan as a hat",
	{ "6 big rivets on the chest", "Only 5 big rivets" }, { "Left eye is red", "Left eye is orange" }, { "BOLTBOT", "BOLTB0T" }, { "Fold on the chest is straight", "The fold is crooked" },
	{ 120, 80 }, mark("star", "left foot", "right foot"), { "B", "8" })
add("Robots", true, "Rare", "aibark", "Aibark", "Silver robot puppy with a glass face",
	{ "3 toes on every paw", "One paw has 2 toes" }, { "Gold ring on the chest button", "The ring is gray" }, { "AIBARK", "AIBRAK" }, { "Grooves in the ears are straight", "One groove is crooked" },
	{ 180, 130 }, mark("bone", "belly", "back"), { "A", "4" })
add("Robots", true, "Epic", "grimjaw", "Grimjaw", "Gray robot dinosaur with a big jaw",
	{ "5 plates on the back", "Only 4 plates" }, { "Gold toes", "Gray toes" }, { "GRIMJAW", "GRIMJAV" }, { "2 clean red bars on the legs", "The red bars are smeared" },
	{ 350, 260 }, mark("claw", "tail", "leg"), { "GJ", "CJ" })
add("Robots", true, "Legendary", "goldenboltbot", "Golden Boltbot", "The robot from the fountain, in deep gold",
	{ "8 big rivets on the chest", "Only 6 big rivets" }, { "Left eye is red", "Left eye is orange" }, { "BOLTBOT GOLD", "BOLTBOT G0LD" }, { "Clean gold everywhere", "Teal shines through the gold" },
	{ 900, 120 }, { "crown", "left foot", { "star", "left foot" } }, { "G", "6" })
add("Robots", true, "Mythic", "machinoman", "Machino Man", "Big red tin robot in a coat, full of gears",
	{ "7 gears in the chest", "Only 6 gears" }, { "Both ear lamps are amber", "One ear lamp is white" }, { "MACHINO MAN", "MACHINO MEN" }, { "All gears turn each other", "One gear is only painted" },
	{ 95, 120 }, { "ring", "inside the chest", { "ring", "outside the chest" } }, { "00", "OO" })

---------------------------------------------------------------- Cards
add("Cards", true, "Common", "winklo", "Winklo", "Yellow card, a one-eyed monster waves",
	{ "3 stars beside BIG WINK", "Only 2 stars" }, { "The 40 is red", "The 40 is black" }, { "WINKLO", "WINKL0" }, { "The picture is sharp", "Pink shadow beside the monster" },
	{ 30, 22 }, mark("eye", "top left", "top right"), { "W", "VV" })
add("Cards", true, "Rare", "splashtle", "Splashtle", "Blue card, a water snail with a fountain",
	{ "5 drops beside SPLASH SPIN", "Only 4 drops" }, { "Yellow border", "White border" }, { "SPLASHTLE", "SPLASHTEL" }, { "Border is even on both sides", "Border is wider on the right" },
	{ 32, 24 }, mark("drop", "bottom left", "bottom right"), { "SP", "SB" })
add("Cards", true, "Epic", "blazard", "Blazard", "Red card, a lizard with a burning collar",
	{ "4 flame signs", "Only 3 flame signs" }, { "Gold bar under the picture", "The bar is silver" }, { "BLAZARD", "BLAZZARD" }, { "Shiny streaks run sideways", "Streaks run up and down" },
	{ 36, 27 }, mark("flame", "back", "front"), { "BZ", "B2" })
add("Cards", true, "Legendary", "midnightlotus", "Midnight Lotus", "A night-blue flower in front of the full moon",
	{ "The flower has 7 petals", "Only 6 petals" }, { "Black border", "White border" }, { "MIDNIGHT LOTUS", "MIDNIGHT LOTIS" }, { "Very round corners", "Corners are nearly square" },
	{ 40, 30 }, { "fullmoon", "back", { "halfmoon", "back" } }, { "M", "N" })
add("Cards", true, "Mythic", "winklopainter", "Winklo Painter", "Silver card, Winklo paints with a big brush",
	{ "4 screws in the frame", "Only 3 screws" }, { "The title plate is gold", "The plate is lemon yellow" }, { "Signed Wim", "Signed Vim" }, { "Brush touches the top edge", "There is a gap above the brush" },
	{ 44, 30 }, { "hand", "back", { "eye", "back" } }, { "001", "OO1" })

---------------------------------------------------------------- Sneakers
add("Sneakers", true, "Common", "skyhoopster1", "Sky Hoopster 1", "Red, white and black basketball shoe",
	{ "4 black lace bars", "Only 3 lace bars" }, { "Black collar", "Blue collar" }, { "SKY HOOPSTER", "SKY HOOPSTERR" }, { "2 straight stitch lines", "The stitches jump out of line" },
	{ 400, 320 }, mark("bolt", "tongue", "heel"), { "SH", "5H" })
add("Sneakers", true, "Rare", "yeti350", "Yeti 350", "Ice-blue knitted runner with a snowflake",
	{ "Snowflake has 6 arms", "Only 5 arms" }, { "Milky white sole", "The sole is yellow" }, { "YETI 350", "YETI 530" }, { "2 seams down the toe", "Only 1 seam" },
	{ 380, 300 }, mark("snowflake", "sole", "tongue"), { "Y", "V" })
add("Sneakers", true, "Epic", "timberlog", "Timberlog", "Wheat-colored work boot with rope laces",
	{ "7 lace rings on each side", "Only 6 lace rings" }, { "Red-brown sole", "Black sole" }, { "TIMBERLOG", "TIMBERLOGG" }, { "Lace rings have 6 corners", "The lace rings are round" },
	{ 520, 430 }, mark("bee", "heel", "toe"), { "TL", "TI" })
add("Sneakers", true, "Legendary", "dasherwings", "Dasher Wings", "Gold high-top with beating wings",
	{ "5 long feathers on each wing", "Only 4 feathers" }, { "Gold wings", "Silver wings" }, { "DASHER WINGS", "DASHER WINGZ" }, { "Dark line around every feather", "The dark lines have gaps" },
	{ 450, 360 }, { "stars", "sole", { "star", "sole" } }, { "DW", "OW" })
add("Sneakers", true, "Mythic", "nitemag", "Nite Mag", "Gray boot from the future that laces itself",
	{ "3 colored lights in the heel", "Only 2 lights" }, { "Glows aqua", "Glows violet" }, { "1 OF 100", "1 0F 100" }, { "The sole has speckles", "The sole is plain gray" },
	{ 700, 410 }, { "bolt", "inside the sole", { "bolt", "tongue" } }, { "X", "K" })

---------------------------------------------------------------- Cars
add("Cars", true, "Epic", "mustank", "Mustank", "Red muscle car with two white stripes",
	{ "3 bars in each tail light", "Only 2 bars" }, { "White stripes", "The stripes are cream" }, { "MUSTANK", "MUSTANC" }, { "Stripes run over the roof", "Stripes stop at the glass" },
	{ 2400, 1700 }, mark("horseshoe", "hood", "roof"), { "MK", "NK" })
add("Cars", true, "Epic", "manxter", "Manxter", "Orange beach buggy with fat tires",
	{ "5 spokes in every wheel", "The wheels have 6 spokes" }, { "Tail lights orange and red", "Tail lights are all red" }, { "MANXTER", "MANXTOR" }, { "Deep grooves in the tires", "The tires are flat" },
	{ 2100, 1500 }, mark("sun", "under the floor", "seat"), { "MX", "NX" })
add("Cars", true, "Legendary", "velocari250", "Velocari 250", "Red racing classic with wire wheels",
	{ "3 half-moons in the nose", "Only 2 half-moons" }, { "Silver wire wheels", "Gold wire wheels" }, { "VELOCARI 250", "VELOCARI 205" }, { "Doors close without a gap", "The doors have a wide gap" },
	{ 3200, 2200 }, mark("comet", "trunk", "hood"), { "V", "U" })
add("Cars", true, "Legendary", "bugnottinoir", "Bugnotti Noir", "Black hypercar with a silver line",
	{ "6 exhaust pipes", "Only 5 pipes" }, { "Blue brakes", "Red brakes" }, { "BUGNOTTI", "BUGNOTI" }, { "Red light band in one piece", "The band has a dark gap" },
	{ 2800, 2000 }, mark("owl", "roof", "door"), { "BN", "BM" })
add("Cars", true, "Legendary", "seagull300", "Seagull 300", "Silver classic, its doors open like wings",
	{ "2 chrome bars on each side", "There are 3 chrome bars" }, { "Red leather seats", "Orange seats" }, { "SEAGULL 300", "SEAGUL 300" }, { "Doors are one clean piece", "Yellow glue on the doors" },
	{ 4500, 2100 }, { "wings", "hood", { "wing", "hood" } }, { "SG", "SC" })
add("Cars", true, "Legendary", "bugnotticharon", "Bugnotti Charon", "Hypercar in two blues with a big silver C",
	{ "4 lamps in each headlight", "Only 3 lamps" }, { "The big C is silver", "The big C is gold" }, { "BUGNOTTI", "BUGNOTI" }, { "The blues meet at the C", "Dark blue runs onto the door" },
	{ 2900, 2100 }, mark("oar", "under the wing", "hood"), { "CH", "GH" })
add("Cars", true, "Mythic", "rollschoicezero", "Rolls-Choice Zero", "Open car in mother of pearl, built once",
	{ "12 bars in the grille", "Only 10 bars" }, { "Violet seats", "Blue seats" }, { "ROLLS-CHOICE 0/1", "ROLLS-CHOICE 1/1" }, { "Paint shimmers like pearl", "The paint is plain white" },
	{ 3900, 2600 }, { "ghost", "driver seat", { "ghost", "hood" } }, { "RC", "PC" })

---------------------------------------------------------------- Ducks
add("Ducks", true, "Common", "rubaduck", "Ruba Duck", "Round yellow bath duck",
	{ "3 feathers on each wing", "Only 2 feathers" }, { "Orange beak", "Red beak" }, { "RUBA DUCK", "RUBBA DUCK" }, { "Eyes at the same height", "One eye is lower" },
	{ 60, 40 }, mark("wave", "bottom", "wing"), { "RD", "RO" })
add("Ducks", true, "Common", "captainduckworth", "Captain Duckworth", "Duck in a white captain's jacket",
	{ "2 gold stripes on each sleeve", "There are 3 stripes" }, { "Blue scarf", "Green scarf" }, { "DUCKWORTH", "DUCKWROTH" }, { "The anchor stands straight", "The anchor is tilted" },
	{ 75, 50 }, mark("anchor", "bottom", "hat"), { "CD", "CO" })
add("Ducks", true, "Rare", "floaty92", "Floaty '92", "Lost at sea in 1992, bleached by the sun",
	{ "5 seaweed leaves", "Only 4 leaves" }, { "Pale yellow", "Pure white" }, { "FLOATY 92", "FLOATY 29" }, { "Rough from the salt", "Smooth and shiny" },
	{ 90, 65 }, mark("map", "bottom", "back"), { "92", "29" })
add("Ducks", true, "Epic", "discoducky", "Disco Ducky", "Duck made of mirror tiles on a small stage",
	{ "8 big mirrors on the neck", "Only 7 mirrors" }, { "Pink glasses", "Red glasses" }, { "DISCO DUCKY", "DISKO DUCKY" }, { "Tiles in even rows", "Two rows jump up and down" },
	{ 240, 150 }, mark("note", "bottom", "beak"), { "DD", "OD" })

---------------------------------------------------------------- Teddies
add("Teddies", false, "Common", "theodore1902", "Theodore 1902", "Slim old teddy with very long arms",
	{ "4 claws on each hand", "Only 3 claws" }, { "Red bow", "Pink bow" }, { "THEODORE", "THEODOR" }, { "Mouth like an upside-down V", "The mouth is one line" },
	{ 300, 220 }, mark("paw", "left foot", "right foot"), { "T", "I" })
add("Teddies", false, "Rare", "farnelflyer", "Farnel Flyer", "Pilot bear with helmet and goggles",
	{ "4 patches on the jacket", "Only 3 patches" }, { "Amber goggles", "Blue goggles" }, { "FARNEL", "FARMEL" }, { "Zipper in the middle", "The zipper sits to one side" },
	{ 340, 250 }, mark("propeller", "back", "belly"), { "FF", "EF" })
add("Teddies", false, "Epic", "builditbear", "Build-It Bear", "Bear sewn from colored patches",
	{ "9 squares on the belly", "Only 8 squares" }, { "Green ears", "Blue ears" }, { "BUILD-IT", "BIULD-IT" }, { "Cross stitches", "The stitches are straight" },
	{ 380, 280 }, mark("needle", "left ear", "right ear"), { "BB", "8B" })
add("Teddies", false, "Legendary", "beanyprincess", "Beany Princess", "Purple bean bag bear with a white rose",
	{ "4 leaves under the rose", "Only 3 leaves" }, { "Purple fur", "Blue fur" }, { "BEANY PRINCESS", "BEANY PRINCES" }, { "Double gold edge on the tag", "Flat yellow edge" },
	{ 600, 300 }, { "rose", "back", { "paw", "back" } }, { "BP", "8P" })

---------------------------------------------------------------- Cameras
add("Cameras", false, "Common", "snappo", "Snappo", "Flat family camera with a flash tower",
	{ "5 light rings in the lens", "Only 4 rings" }, { "Red badge", "Orange badge" }, { "SNAPPO", "SNAPO" }, { "Even squares in the window", "The squares are crooked" },
	{ 250, 180 }, mark("eye", "bottom", "lens"), { "S", "5" })
add("Cameras", false, "Rare", "nikonaut", "Nikonaut", "Black diving camera with a huge lens",
	{ "4 screws on the flash shoe", "Only 3 screws" }, { "Orange panels", "Deep red panels" }, { "NIKONAUT", "NIKONUAT" }, { "Grooves are straight", "The grooves are wavy" },
	{ 310, 230 }, mark("fish", "bottom", "strap"), { "NK", "MK" })
add("Cameras", false, "Epic", "rolliflip", "Rolliflip", "Tall black camera with two lenses",
	{ "8 ridges at the name plate", "Only 7 ridges" }, { "Both lenses are blue", "One lens is green" }, { "ROLLIFLIP", "ROLLYFLIP" }, { "Leather is grained", "The leather is smooth" },
	{ 480, 350 }, { "eyes", "back", { "eye", "back" } }, { "RF", "PF" })
add("Cameras", false, "Legendary", "hasselblast", "Hasselblast", "Silver camera that flew to the moon",
	{ "4 arrows on the sticker", "Only 3 arrows" }, { "Orange sticker", "Yellow sticker" }, { "HASSELBLAST", "HASELBLAST" }, { "5 small crosses on the glass", "The crosses are missing" },
	{ 700, 420 }, { "rocket", "inside the lid", { "rocket", "bottom" } }, { "HB", "H8" })

---------------------------------------------------------------- Handheld games
add("Handheld games", true, "Common", "bleepo", "Bleepo", "Gray brick, a ghost walks on its screen",
	{ "2 round buttons", "There are 3 buttons" }, { "Berry-red buttons", "Orange buttons" }, { "BLEEPO", "BLEEP0" }, { "Speaker slots are even", "The slots are uneven" },
	{ 150, 110 }, mark("ghost", "back", "front"), { "BL", "8L" })
add("Handheld games", true, "Common", "tamagotcha", "Tamagotcha", "Red egg on a chain with a tiny pet",
	{ "3 buttons", "Only 2 buttons" }, { "White buttons", "Yellow buttons" }, { "TAMAGOTCHA", "TAMAGOCHA" }, { "The star frame is even", "It is wider on the right" },
	{ 50, 35 }, mark("ghost", "back", "ring"), { "TG", "TC" })
add("Handheld games", true, "Rare", "bleepogrape", "Bleepo Grape", "See-through purple Bleepo",
	{ "4 chips on the board", "Only 3 chips" }, { "Green board", "Blue board" }, { "BLEEPO GRAPE", "BLEEPO GARPE" }, { "Copper lines stand out", "The lines are flat and pale" },
	{ 140, 105 }, mark("ghost", "on a chip", "case"), { "BG", "BC" })
add("Handheld games", true, "Epic", "gameandclock", "Game & Clock", "Orange case with two screens",
	{ "2 hinges", "Only 1 hinge" }, { "Orange case", "Yellow case" }, { "GAME & CLOCK", "GAME & CLOK" }, { "Screens sit in one line", "The upper screen is shifted" },
	{ 280, 200 }, { "ghosts", "inside", { "ghost", "inside" } }, { "GC", "CG" })

---------------------------------------------------------------- Watches
add("Watches", false, "Rare", "walthum", "Walthum", "Old silver pocket watch with an open lid",
	{ "11 Roman numerals", "The IX is missing" }, { "Blue hands", "Black hands" }, { "WALTHUM", "WALTHUN" }, { "Round badge on the lid", "The badge is a narrow oval" },
	{ 110, 75 }, mark("gear", "lid", "back"), { "WA", "VA" })
add("Watches", false, "Epic", "rollosubmarino", "Rollo Submarino", "Steel diving watch with a black ring",
	{ "6 marks on the ring", "The 40 is missing" }, { "Black ring", "Blue ring" }, { "SUBMARINO", "SUBMARINA" }, { "The dot at 4 is straight", "The dot at 4 is crooked" },
	{ 190, 130 }, mark("shell", "back", "strap"), { "RS", "PS" })
add("Watches", false, "Epic", "grandsekai", "Grand Sekai", "Deep blue dial full of waves",
	{ "11 hour bars", "Only 10 hour bars" }, { "Dark blue dial", "Blue-green dial" }, { "Grand Sekai", "Grand Sekia" }, { "Waves run sideways", "Waves run up and down" },
	{ 112, 80 }, mark("wave", "back", "strap"), { "SK", "ZK" })
add("Watches", false, "Legendary", "royalacorn", "Royal Acorn", "Eight-sided watch, you see the wheels turn",
	{ "8 screws on the ring", "Only 7 screws" }, { "Ruby-red stones", "Blue stones" }, { "ROYAL ACORN", "ROYAL ACRON" }, { "All wheels touch", "The big wheel hangs free" },
	{ 160, 115 }, { "acorn", "back", { "leaf", "back" } }, { "RA", "PA" })
add("Watches", false, "Mythic", "patrickgrandmaster", "Patrick Grandmaster", "Thick rose-gold watch with two faces",
	{ "4 buttons at the side", "Only 3 buttons" }, { "Brown strap", "Black strap" }, { "PATRICK", "PATRIK" }, { "Leaves follow the ring", "Some leaves point back" },
	{ 230, 160 }, { "arrowleft", "second face", { "arrowright", "second face" } }, { "99", "66" })

---------------------------------------------------------------- Crowns
add("Crowns", false, "Rare", "tincrownoflombardo", "Tin Crown of Lombardo", "Broad gold ring with flowers and stones",
	{ "4 flowers at the front stone", "Only 3 flowers" }, { "Dark red stones", "Pink stones" }, { "LOMBARDO", "LOMBARDI" }, { "Every flower is different", "All flowers are the same" },
	{ 200, 140 }, mark("nail", "inside", "outside"), { "TC", "IC" })
add("Crowns", false, "Epic", "empresseugenia", "Empress Eugenia", "Gold crown carried by eight birds",
	{ "8 birds", "Only 6 birds" }, { "Green stones", "Blue stones" }, { "EUGENIA", "EUGENA" }, { "Feathers in rows", "The wings are smooth" },
	{ 420, 300 }, mark("eagle", "inside", "outside"), { "EE", "EF" })
add("Crowns", false, "Legendary", "ninedragoncrown", "Nine Dragon Crown", "Blue crown full of gold dragons",
	{ "9 dragons", "Only 8 dragons" }, { "Green cap", "Blue cap" }, { "Stamp shows a 9", "Stamp shows a 6" }, { "Clouds have gold edges", "Clouds are only painted" },
	{ 980, 610 }, { "dragoneye", "inside", { "scale", "inside" } }, { "ND", "MD" })
add("Crowns", false, "Mythic", "henryslostcrown", "Henry's Lost Crown", "Gold crown, one lily is broken off",
	{ "5 crosses", "Only 4 crosses" }, { "Light blue stones", "Dark blue stones" }, { "No stamp at all", "GOLD on the front" }, { "The break is rough", "The break is cut clean" },
	{ 1300, 700 }, { "map", "inside", { "cross", "inside" } }, { "", "H" })

return Catalog
