--[[
	REAL OR FAKE - where everything stands. All numbers in studs, world space.
	x: west is negative, east positive.  z: south (arrival) positive, north (auction) negative.  y = 0 is the square.

	             N  z = -112  AUCTION STAGE (faces south)
	   shop 4   |  yard, bid stands   |  shop 8         z = -72
	  [garden] ====== crossing ======= [garden]         z = -46
	   shop 3   |  stall       stall  |  shop 7         z = -20    (stalls at -27)
	  [garden] ======   (+)    ======= [garden]         z =   6    (+) fountain at 0, 22
	   shop 2   |  stall       stall  |  shop 6         z =  32    (stalls at 21)
	  [garden] ====== crossing ======= [garden]         z =  58
	   shop 1   |  stall       stall  |  shop 5         z =  84    (stalls at 70)
	   PAINT    |  stairs, terrace    |  FAKE OF DAY    z = 138
	             S  z = 155   GATE with the big logo, spawn at z = 134

	ROOM TO WALK: the streets are 26 wide. The shops stand 52 apart, so 26 studs lie between the walls of two neighbours.
]]
local Layout = {}

local function at(x, y, z, yaw) return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0) end
Layout.at = at

-- nothing the player can reach lies outside this box
Layout.PLAY = { x0 = -112, x1 = 112, z0 = -128, z1 = 162 }
-- the paved market, from the middle to the shops
Layout.KERB = 50 -- here the square ends and the street in front of the shops begins. Lamps stand on this line
Layout.LANE = 63 -- middle of both streets
Layout.SHOP_X = 90 -- middle of the shop plots. Their front steps reach 76
Layout.CROSS = { 58, 6, -46 } -- z of the three crossings. At both ends of each one lies a little garden, between two shops
Layout.LAMPS = { 149, 123, 97, 71, 45, 19, -7, -33, -59 } -- z of the street lamps, always 26 apart: 13 left and right of the middle of every shop. None beside the auction yard: there it stood in front of the posters
Layout.AVENUE = { { 15, 88 }, { 15, -37 } } -- lamps beside the main path

-- player shops: west side 1-4 (faces east), east side 5-8 (faces west), 1 and 5 next to the arrival
-- roof, shelf, stand = the collectibles that stand there until a player moves in (names from Item List.md, built in the Items... files). item = what lies in front of the door (ShopProps)
Layout.SHOPS = {
	{ n = 1, color = "red", name = "ROBO", item = "robot", style = 1, wall = "Brick", cf = at(-90, 0, 84, 90),
		roof = "boltbot", shelf = { "boltbot", "aibark", "grimjaw", "goldenboltbot" }, stand = "seagull300" },
	{ n = 2, color = "orange", name = "CARDS", item = "card", style = 3, wall = "Plain", cf = at(-90, 0, 32, 90),
		roof = "winklo", shelf = { "winklo", "splashtle", "blazard", "midnightlotus" }, stand = "bugnotticharon" },
	{ n = 3, color = "teal", name = "DUCKY", item = "duck", style = 2, wall = "Brick", cf = at(-90, 0, -20, 90),
		roof = "rubaduck", shelf = { "rubaduck", "captainduckworth", "floaty92", "discoducky" }, stand = "mustank" },
	{ n = 4, color = "purple", name = "CROWN", item = "crown", style = 4, wall = "Plank", cf = at(-90, 0, -72, 90),
		roof = "empresseugenia", shelf = { "tincrownoflombardo", "empresseugenia", "ninedragoncrown", "royalacorn" }, stand = "velocari250" },
	{ n = 5, color = "blue", name = "KICKS", item = "sneaker", style = 2, wall = "Brick", cf = at(90, 0, 84, -90),
		roof = "skyhoopster1", shelf = { "skyhoopster1", "yeti350", "timberlog", "dasherwings" }, stand = "manxter" },
	{ n = 6, color = "pink", name = "TEDDY", item = "teddy", style = 4, wall = "Plain", cf = at(90, 0, 32, -90),
		roof = "theodore1902", shelf = { "theodore1902", "farnelflyer", "builditbear", "beanyprincess" }, stand = "bugnottinoir" },
	{ n = 7, color = "yellow", name = "SNAP", item = "camera", style = 3, wall = "Brick", cf = at(90, 0, -20, -90),
		roof = "snappo", shelf = { "snappo", "nikonaut", "rolliflip", "hasselblast" }, stand = "grandsekai", standTurn = 45 },
	{ n = 8, color = "green", name = "PIXEL", item = "handheld", style = 1, wall = "Plank", cf = at(90, 0, -72, -90),
		roof = "bleepo", shelf = { "bleepo", "tamagotcha", "bleepogrape", "gameandclock" }, stand = "rollosubmarino", standTurn = 45 },
}
-- the Mythics can only be won at the auction, so they stand behind glass in the two wings of the stage: wide one below, two tall ones above
Layout.MYTHICS = { { "nitemag", "machinoman", "winklopainter" }, { "rollschoicezero", "patrickgrandmaster", "henryslostcrown" } }
Layout.DAILY = { item = "captainduckworth", fake = { count = true, label = true } } -- the example in the case of FAKE OF THE DAY

Layout.STAGE = at(0, 0, -112, 0)
Layout.LANDMARK = at(0, 0, 22, 0)
-- six market stalls, open to the north and the south. top, goods = collectibles (Items...), or tools and snacks from Stall (mini).
-- The stalls sell Commons only, the picture on the roof may be anything that fits. Goods 1 to 3 stand on the north counter, 4 to 6 on the south one. A name with ? at the end is a fake with two mistakes (STALL_FAKE): it stands on the same counter as the real one
Layout.STALLS = {
	{ id = "Toys", keeper = "rabbit", name = "TOYS", a = "pink", cf = at(-32, 0, 70, 0), top = "rubaduck", goods = { "boltbot", "rubaduck", "boltbot?", "theodore1902", "winklo", "captainduckworth" } },
	{ id = "Tools", keeper = "mole", name = "TOOLS", a = "blue", cf = at(32, 0, 70, 0), top = "magnifier", goods = { "magnifier", "scale", "uvlamp", "stamp", "book", "magnifier" } },
	{ id = "Lost", keeper = "raccoon", name = "LOST & FOUND", a = "orange", cf = at(-37, 0, 21, 0), top = "skyhoopster1", wall = "notes", goods = { "skyhoopster1", "snappo", "skyhoopster1?", "tamagotcha", "theodore1902", "winklo" } },
	{ id = "Antiques", keeper = "owl", name = "ANTIQUES", a = "teal", cf = at(37, 0, 21, 0), top = "walthum", wall = "paintings", goods = { "theodore1902", "snappo", "theodore1902?", "boltbot", "captainduckworth", "winklo" } },
	{ id = "Snacks", keeper = "penguin", name = "SNACKS", a = "curtain", cf = at(-32, 0, -27, 0), top = "popcorn", goods = { "popcorn", "cup", "icecream", "donut", "popcorn", "cup" } },
	{ id = "Gadgets", keeper = "fox", name = "GADGETS", a = "yellow", cf = at(32, 0, -27, 0), top = "bleepo", goods = { "bleepo", "tamagotcha", "bleepo?", "snappo", "boltbot", "tamagotcha" } },
}

Layout.STALL_FAKE = { count = true, label = true }
-- light copies of fakes that stand on the map: guidebook, belt of the fake factory, stalls. Publish.luau uploads their shapes too
Layout.LOW_FAKES = { { "boltbot", { count = true, color = true, label = true, seams = true } }, { "boltbot", { color = true } },
	{ "boltbot", Layout.STALL_FAKE }, { "skyhoopster1", Layout.STALL_FAKE }, { "theodore1902", Layout.STALL_FAKE }, { "bleepo", Layout.STALL_FAKE } }

Layout.KEEPER = at(2, 0.3, 0) -- where the shopkeeper stands inside a stall: between two goods, so the face stays visible
Layout.HOST = Layout.STAGE * at(-10, 5.5, -1, 8) -- the auction host, on the round front of the stage: his face is free from all eight bid stands
-- rooms with a ceiling: inside them the camera comes closer (script ShopCamera). x, z0, z1 = half width and depth of the floor
Layout.ROOMS = { { cf = at(-90, 0, 138, 90), x = 12.5, z0 = -10, z1 = 7 } }
for _, s in Layout.SHOPS do table.insert(Layout.ROOMS, { cf = s.cf, x = 12.5, z0 = -11.5, z1 = 7, shop = s.n }) end
for _, x in { -32, 32 } do table.insert(Layout.ROOMS, { cf = at(x, 0, 70, 0), x = 8, z0 = 5, z1 = 10.2 }) end -- the south counters of TOYS and TOOLS: behind the customer stand the guidebook and the market map

--[[ the auction yard, in the stage's own space (0, 0 = middle of the stage front, z = towards the square)
	stands: r studs away, turn degrees apart, gap = extra degrees left and right of the carpet.  benches: the same, first = degrees from the middle.
	Only one row of benches, far behind the stands: a second one filled the way that the bidders and their cameras need ]]
Layout.YARD = { floor = { z = 14, r = 47 }, stands = { r = 34, turn = 16, gap = 6 }, benches = { r = 54, first = 14, turn = 10 } }
local function polar(r, deg, turned)
	local a = math.rad(deg)
	return CFrame.new(math.sin(a) * r, 0, math.cos(a) * r) * CFrame.Angles(0, a + (turned and math.pi or 0), 0)
end
function Layout.stand(i) local s = Layout.YARD.stands; return polar(s.r, (i - 4.5) * s.turn + (i <= 4 and -s.gap or s.gap)) end -- front looks away from the stage
function Layout.bench(side, i) local q = Layout.YARD.benches; return polar(q.r, side * (q.first + (i - 1) * q.turn), true) end -- front looks at the stage

--[[ where visitors stroll. Everything named W... also exists mirrored as E...
	nodes  name = { x, z }
	edges  which nodes are joined by a free, straight way
	stops  places to stand still: { x, z, what they look at { x, y, z }, joined to these nodes }
	watch  places behind the benches during the auction: { x, z, nearest node }. Visitor 1 to 4 come, the others keep strolling, so the yard stays roomy ]]
Layout.WALK = {
	nodes = {
		W1 = { -63, 100 }, W2 = { -63, 58 }, W3 = { -63, 32 }, W4 = { -63, 6 }, W5 = { -63, -46 }, W6 = { -63, -84 }, -- the street
		W7 = { -17, 39 }, W8 = { -21.5, 22 }, W9 = { -17, 6 }, W0 = { -25, -46 }, -- round the fountain, and the crossing before the yard
		C1 = { 0, 104 }, C2 = { 0, 58 }, C3 = { 0, 46 }, C4 = { 0, -4 }, C5 = { 0, -46 }, -- the main path
	},
	edges = {
		"W1 W2", "W2 W3", "W3 W4", "W4 W5", "W5 W6", "W2 C2", "W4 W9", "W5 W0", "W0 C5", "W7 W8", "W8 W9", "W7 C3", "W9 C4",
		"C1 C2", "C2 C3", "C4 C5",
	},
	stops = {
		WA = { -32, 59.6, { -32, 6, 70 }, "C2 W2" }, WB = { -37, 31.8, { -37, 6, 21 }, "W7" }, WC = { -32, -16.4, { -32, 6, -27 }, "W9 C4" },
		WD = { -30, -37.6, { -32, 6, -27 }, "C5 W0" }, WE = { -72.5, 84, { -82, 9, 84 }, "W1 W2" }, WF = { -72.5, 32, { -82, 9, 32 }, "W3 W4" },
		WG = { -72.5, -20, { -82, 9, -20 }, "W4 W5" }, WH = { -72.5, -72, { -82, 9, -72 }, "W5 W6" }, C0 = { 0, 41, { 0, 14, 22 }, "C3" },
		WI = { -76, 58, { -97, 4, 58 }, "W2" }, WJ = { -76, 6, { -97, 2, 6 }, "W4" }, WK = { -76, -46, { -97, 4, -46 }, "W5" }, -- at the entrance of the gardens
	},
	watch = { { -27, -57.9, "W0" }, { 27, -57.9, "E0" }, { -34.2, -62.1, "W0" }, { 34.2, -62.1, "E0" } },
}
do -- add the mirrored half
	local W = Layout.WALK
	local function other(names) return (string.gsub(names, "W", "E")) end
	local nodes, stops, edges = {}, {}, {}
	for n, q in W.nodes do if string.sub(n, 1, 1) == "W" then nodes[other(n)] = { -q[1], q[2] } end end
	for n, q in W.stops do if string.sub(n, 1, 1) == "W" then stops[other(n)] = { -q[1], q[2], { -q[3][1], q[3][2], q[3][3] }, other(q[4]) } end end
	for _, e in W.edges do if string.find(e, "W") then table.insert(edges, other(e)) end end
	for n, q in nodes do W.nodes[n] = q end
	for n, q in stops do W.stops[n] = q end
	for _, e in edges do table.insert(W.edges, e) end
end

-- arrival
Layout.TERRACE = { x = 38, z0 = 118, z1 = 160, y = 4, stairs = 17, side = { 132, 144 } } -- x = half its width, stairs = half the width of the big stairs, side = z of the side stairs
Layout.SPAWN = at(0, 4, 134, 0)
Layout.GATE = at(0, 4, 155, 180) -- its front looks north, over the arriving players
Layout.STYLE_SHOP = at(-90, 0, 138, 90) -- the PAINT SHOP
Layout.FAKE_OF_DAY = at(90, 0, 138, -90)

-- boards
Layout.GUIDE = at(-31, 0, 93, 18) -- whoever reads it has the camera behind him still in front of the terrace, not between its signs
Layout.MAP = at(31, 0, 93, -18)
Layout.WANTED = at(31.65, 4, 154.5, 180) -- beside the gate: it gets its job with the first update, so it does not stand in the first view
Layout.EXTRAS = at(-41, 0, -56, 18) -- the stand THROW STUFF!: throws and hosting are sold here, beside the yard
Layout.TONIGHT = at(41, 0, -56, -18) -- the board NEXT 5 ITEMS
Layout.LEADERBOARDS = {
	{ id = "Richest", title = "RICHEST", icon = "coin", color = "gold", cf = at(-35, 4, 125, 90) },
	{ id = "Bluff", title = "BEST BLUFF", icon = "mask", color = "pink", cf = at(35, 4, 125, -90) },
	-- these two stand back to back with the first two and look outwards, over the paint shop and Fake of the Day (beside the gate the towers hid them)
	{ id = "Collectors", title = "COLLECTORS", icon = "star", color = "blue", cf = at(-38, 4, 125, -90) },
	{ id = "Eyes", title = "SHARP EYES", icon = "eye", color = "teal", cf = at(38, 4, 125, 90) },
}

--[[ THE SCENERY (Town, Nature) was drawn round a smaller market. These functions move its numbers outwards, so its lists can stay as they are.
	The next time the market grows, only the pairs { old place, new place } change. Beyond the last pair everything just moves along ]]
local function moved(v, steps)
	local a, b = steps[1], steps[#steps]
	if v <= a[1] then return v + a[2] - a[1] end
	if v >= b[1] then return v + b[2] - b[1] end
	for i = 2, #steps do
		local p, q = steps[i - 1], steps[i]
		if v <= q[1] then return p[2] + (v - p[1]) * (q[2] - p[2]) / (q[1] - p[1]) end
	end
	return v
end
function Layout.X(x) return moved(x, { { -82, -112 }, { -50, -74 }, { -28, -52 }, { 28, 52 }, { 50, 74 }, { 82, 112 } }) end -- 28 to 50 = cave and waterfall, they keep their size
function Layout.Z(z) return moved(z, { { -92, -128 }, { 122, 162 } }) end
function Layout.N(x) return moved(x, { { -82, -112 }, { -53, -56 }, { 53, 56 }, { 82, 112 } }) end -- the lawn beside the stage, which has not grown

return Layout
