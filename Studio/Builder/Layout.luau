--[[
	REAL OR FAKE - where everything stands. All numbers in studs, world space.
	x: west is negative, east positive.  z: south (arrival) positive, north (auction) negative.  y = 0 is the square.

	            N  z = -76   AUCTION STAGE (faces south)
	   shop 4  |  yard, bid stands  |  shop 8        z = -48
	   shop 3  |  stall      stall  |  shop 7        z = -14
	   shop 2  |  stall  (+) stall  |  shop 6        z =  20     (+) fountain at 0, 18
	   shop 1  |  stall      stall  |  shop 5        z =  54
	   STYLE   |  stairs, terrace   |  FAKE OF DAY   z =  98
	            S  z = 115   GATE with the big logo, spawn at z = 98
]]
local Layout = {}

local function at(x, y, z, yaw) return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw or 0), 0) end
Layout.at = at

-- the paved market
Layout.SQUARE = { x0 = -46, x1 = 46, z0 = -92, z1 = 76 }
Layout.SHOP_X = 60 -- middle of the shop plots
Layout.STREET = { x0 = 32, x1 = 46 } -- paved street in front of the shops, both sides

-- player shops: west side 1-4 (faces east), east side 5-8 (faces west), 1 and 5 next to the arrival
Layout.SHOPS = {
	{ n = 1, color = "red", name = "ROBO", item = "robot", style = 1, wall = "Brick", cf = at(-60, 0, 54, 90) },
	{ n = 2, color = "orange", name = "CARDS", item = "card", style = 3, wall = "Plain", cf = at(-60, 0, 20, 90) },
	{ n = 3, color = "teal", name = "DUCKY", item = "duck", style = 2, wall = "Brick", cf = at(-60, 0, -14, 90) },
	{ n = 4, color = "purple", name = "CROWN", item = "crown", style = 4, wall = "Plank", cf = at(-60, 0, -48, 90) },
	{ n = 5, color = "blue", name = "KICKS", item = "sneaker", style = 2, wall = "Brick", cf = at(60, 0, 54, -90) },
	{ n = 6, color = "pink", name = "TEDDY", item = "teddy", style = 4, wall = "Plain", cf = at(60, 0, 20, -90) },
	{ n = 7, color = "yellow", name = "SNAP", item = "camera", style = 3, wall = "Brick", cf = at(60, 0, -14, -90) },
	{ n = 8, color = "green", name = "PIXEL", item = "handheld", style = 1, wall = "Plank", cf = at(60, 0, -48, -90) },
}

Layout.STAGE = at(0, 0, -76, 0)
Layout.LANDMARK = at(0, 0, 18, 0)
-- six market stalls, open to the north and the south. goods = names from Goods, or "tools" / "snacks"
Layout.STALLS = {
	{ id = "Toys", keeper = "rabbit", name = "TOYS", a = "pink", cf = at(-22, 0, 47, 0), top = "duck", goods = { "teddy", "rocket", "robot", "dino", "duck", "boat" } },
	{ id = "Tools", keeper = "mole", name = "TOOLS", a = "blue", cf = at(22, 0, 47, 0), top = "magnifier", goods = { "magnifier", "scale", "uvlamp", "stamp", "book", "magnifier" } },
	{ id = "Lost", keeper = "raccoon", name = "LOST & FOUND", a = "orange", cf = at(-26, 0, 17, 0), top = "cap", wall = "notes", goods = { "cap", "watch", "camera", "sneaker", "book", "mask" } },
	{ id = "Antiques", keeper = "owl", name = "ANTIQUES", a = "teal", cf = at(26, 0, 17, 0), top = "vase", wall = "paintings", goods = { "vase", "lamp", "globe", "mask", "trophy", "watch" } },
	{ id = "Snacks", keeper = "penguin", name = "SNACKS", a = "curtain", cf = at(-22, 0, -13, 0), top = "popcorn", goods = { "popcorn", "cup", "icecream", "donut", "popcorn", "cup" } },
	{ id = "Gadgets", keeper = "fox", name = "GADGETS", a = "yellow", cf = at(22, 0, -13, 0), top = "radio", goods = { "radio", "handheld", "camera", "snowglobe", "rocket", "radio" } },
}

Layout.KEEPER = at(2, 0.3, 0) -- where the shopkeeper stands inside a stall: between two goods, so the face stays visible
Layout.HOST = Layout.STAGE * at(-10, 5.5, -1, 8) -- the auction host, on the round front of the stage: his face is free from all eight bid stands
-- rooms with a ceiling: inside them the camera comes closer (script ShopCamera). x, z0, z1 = half width and depth of the floor
Layout.ROOMS = { { cf = at(-60, 0, 98, 90), x = 12.5, z0 = -10, z1 = 7 } }
for _, s in Layout.SHOPS do table.insert(Layout.ROOMS, { cf = s.cf, x = 12.5, z0 = -11.5, z1 = 7, shop = s.n }) end
-- not rooms, but the same help: whoever stands at the south counter of TOYS or TOOLS has the Guidebook or the Wanted board right behind the camera
for _, x in { -22, 22 } do table.insert(Layout.ROOMS, { cf = at(x, 0, 47, 0), x = 8, z0 = 5, z1 = 10.2 }) end

--[[ where visitors stroll. Everything named W... also exists mirrored as E...
	nodes  name = { x, z }
	edges  which nodes are joined by a free, straight way
	stops  places to stand still: { x, z, what they look at { x, y, z }, joined to these nodes }
	watch  places behind the benches during the auction: { x, z, nearest node } ]]
Layout.WALK = {
	nodes = {
		W1 = { -39.5, 71 }, W2 = { -39.5, 57.6 }, W3 = { -39.5, 28 }, W4 = { -39.5, -1.4 }, W5 = { -39.5, -23.6 }, W6 = { -39, -55 },
		W7 = { -17, 29.6 }, W8 = { -15.8, 18 }, W9 = { -17, 0 }, W0 = { -25, -24.2 }, -- the lamps stand at x 32, z 62, 38, 8 and -28
		C1 = { 0, 70 }, C2 = { 0, 58.5 }, C3 = { 0, 43 }, C4 = { 0, -9 }, C5 = { 0, -25.5 },
	},
	edges = {
		"W1 W2", "W2 W3", "W3 W4", "W4 W5", "W5 W6", "W3 W7", "W7 W8", "W8 W9", "W9 W4", "W2 C2", "W7 C3", "W9 C4", "W5 W0", "W0 C5",
		"C1 C2", "C2 C3", "C4 C5",
	},
	stops = {
		WA = { -22, 57.2, { -22, 6, 47 }, "C2 W2" }, WB = { -26, 27.6, { -26, 6, 17 }, "W7 W3" }, WC = { -22, -2.6, { -22, 6, -13 }, "W9 W4" },
		WD = { -20, -23.4, { -22, 6, -13 }, "C5 W0" }, WE = { -42.5, 54, { -52, 9, 54 }, "W2 W3" }, WF = { -42.5, 20, { -52, 9, 20 }, "W3 W4" },
		WG = { -42.5, -14, { -52, 9, -14 }, "W4 W5" }, WH = { -42.5, -48, { -52, 9, -48 }, "W5 W6" }, C0 = { 0, 36.5, { 0, 14, 18 }, "C3" },
	},
	watch = { { -10.5, -28.6, "C5" }, { 16.5, -29.6, "E0" }, { -22.5, -31.4, "W0" }, { 28.5, -34.6, "E0" }, { 10.5, -28.6, "C5" }, { -16.5, -29.6, "W0" }, { 22.5, -31.4, "E0" }, { -28.5, -34.6, "W0" } },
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
Layout.TERRACE = { x0 = -30, x1 = 30, z0 = 84, z1 = 120, y = 4 }
Layout.SPAWN = at(0, 4, 98, 0)
Layout.GATE = at(0, 4, 115, 180) -- its front looks north, over the arriving players
Layout.STYLE_SHOP = at(-60, 0, 98, 90)
Layout.FAKE_OF_DAY = at(60, 0, 98, -90)

-- boards
Layout.GUIDE = at(-25, 0, 69, 18)
Layout.WANTED = at(25, 0, 69, -18)
Layout.LEADERBOARDS = {
	{ id = "Richest", title = "RICHEST", icon = "coin", color = "gold", cf = at(-27, 4, 90, 90) },
	{ id = "Bluff", title = "BEST BLUFF", icon = "mask", color = "pink", cf = at(27, 4, 90, -90) },
	-- these two stand back to back with the first two and look outwards, over the style shop and Fake of the Day (beside the gate the towers hid them)
	{ id = "Collectors", title = "COLLECTORS", icon = "star", color = "blue", cf = at(-30, 4, 90, -90) },
	{ id = "Eyes", title = "SHARP EYES", icon = "eye", color = "teal", cf = at(30, 4, 90, 90) },
}

-- nothing the player can reach lies outside this box
Layout.PLAY = { x0 = -82, x1 = 82, z0 = -92, z1 = 122 }
Layout.ALLEYS = { 37, 3, -31 } -- z of the gaps between the shops, on both sides. Closed by plants
Layout.WORLD = 250 -- the scenery ends about this far from the middle

return Layout
