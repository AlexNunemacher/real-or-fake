--[[
	REAL OR FAKE - the landscape that closes the world: cliffs with dripping grass, hills, trees, event cave, waterfall, balloons
	Nature.build(parent)   everything in world coordinates (x east, z south, the paved square is y = 0, the lawn y = -0.5)

	Cliff faces: south z = 170, west x = -152, east x = 152. North: earth terraces from z = -186, behind them hazy hills.
	THE NUMBERS IN THE LISTS were drawn round the first, smaller market. X, Z and N (see Layout) move every one of them outwards,
	and the grass fringe is repeated until the longer cliff is full. So when the market grows again, only Layout has to change.
	The sun stands in the south-west: the south and west cliffs are always in shade, so they use warmer and lighter colours than the east.

	Marker: EventCave (in front of the boarded-up cave, looks at the square)
	Tags:   WaterFlow (every falling water part), Drift (one Model per balloon, PrimaryPart = basket)
	Names:  CliffBody (big cliff blocks), CavePlank, CaveSign, CaveText, Flame, TorchLight, CaveLight, FallsLight
	        The three kinds of light stay on by day too: they lift corners that never get sun.
]]
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local C, c, shade = Kit.C, Kit.c, Kit.shade
local X, Z, N = Layout.X, Layout.Z, Layout.N
local function near(v) return 2 * math.floor(v / 2 + 0.5) end -- nearest even number: the big studs need even sizes
local Nature = {}
local V, CF = Vector3.new, CFrame.new
local DECO = { solid = false, shadow = false }
local ROCK = { solid = true, shadow = false }
local BODY = { solid = false, shadow = false, name = "CliffBody" }
local CAST = { solid = false, shadow = true, name = "CliffBody" }

------------------------------------------------------------------ colours
local GRASS, DEEP = C.grass, C.grassDark
local LIP = shade(GRASS, 1.3) -- bright line on the front edge of the grass
local DRIP = { shade(DEEP, 1.06), DEEP, shade(DEEP, 0.9), shade(DEEP, 0.82) } -- hanging grass, darker towards the tips
-- cliff earth: front, middle and set-back pieces
local SHADY = { c(226, 146, 98), c(204, 128, 88), c(180, 110, 78) }
local SUNNY = { c(196, 134, 84), c(172, 114, 74), c(152, 100, 68) }
local CLAY, CLAYTOP = c(255, 186, 112), c(255, 214, 150)
-- leaves: SHADE for trees that we see from their dark side (south and west), LIT for the others
local SHADE = { c(150, 222, 92), c(104, 196, 96), c(180, 228, 96), c(84, 176, 108) }
local LIT = { c(96, 184, 78), c(64, 158, 92), c(150, 212, 82), c(52, 138, 92) }
local BLOSSOM, AMBER = c(255, 160, 188), c(255, 148, 66)
local LILAC, LILAC2, PALE, SNOW = c(250, 206, 246), c(222, 176, 230), c(255, 230, 188), c(255, 250, 236)
local PEBBLE, PEBBLE2 = c(236, 212, 190), c(206, 176, 164)
local W1, W2, W3 = C.water, shade(C.water, 1.4), c(52, 154, 236)
local TEAL2 = shade(C.teal, 1.45)

------------------------------------------------------------------ writing on a cliff
-- a wall is { which way it looks, where its face is }. a = along the wall (world x or z), d = studs out of the wall
local S, W, E = { "S", 170, SHADY }, { "W", -152, SHADY }, { "E", 152, SUNNY }
local function put(b, wall, a0, y0, d0, a1, y1, d1, col, mat, o)
	local k, at = wall[1], wall[2]
	if k == "S" then return b:span(a0, y0, at - d0, a1, y1, at - d1, col, mat, o) end -- looks north
	if k == "N" then return b:span(a0, y0, at + d0, a1, y1, at + d1, col, mat, o) end -- looks south
	local q = k == "W" and 1 or -1 -- W looks east, E looks west
	return b:span(at + q * d0, y0, a0, at + q * d1, y1, a1, col, mat, o)
end

-- pixel fringe: one digit per px studs, the digit says how many steps this column hangs down
local BIG, SMALL = { 4, 4, 2, 2, 2 }, { 2, 2, 2, 2, 2 }
local function digit(pat, i) return tonumber(string.sub(pat, i, i)) end
local function fringe(b, wall, a0, y, d, pat, px, steps, cols, thick, inset)
	local top, n, a1 = y, #pat, a0 + #pat * px
	for level = 1, #steps do
		local low, from = top - steps[level], nil
		for i = 1, n + 1 do
			local hit = i <= n and digit(pat, i) >= level
			if hit and not from then from = i end
			if from and not hit then
				local x0, x1 = math.max(a0 + (from - 1) * px, a0 + inset), math.min(a0 + (i - 1) * px, a1 - inset)
				put(b, wall, x0, low, d, x1, top, d + thick - level * 0.1, cols[math.min(level, #cols)], "LeafBig", DECO)
				from = nil
			end
		end
		top = low
	end
end
-- the painted shadow of a fringe: one pixel wider and one step longer, never longer than max steps
local function grow(pat, max)
	local out = ""
	for i = 1, #pat do
		local m = 0
		for j = math.max(1, i - 1), math.min(#pat, i + 1) do m = math.max(m, digit(pat, j)) end
		out = out .. tostring(math.floor(math.min(m + 1, max)))
	end
	return out
end

--[[ one piece of cliff from a0 to a1. o.out = studs towards the square, o.top = height of the grass, o.tone = 1 front .. 3 set back,
	o.pat = fringe, o.px = studs per digit, o.back = how deep, o.y0 = where the body starts, o.foot = height of the light band,
	o.soil = painted shadow, so many steps long, o.lip = bright edge, o.plate = thickness of the grass ]]
local MOVE = { S = X, W = Z, E = Z, N = N }
local function fill(pat, n) -- runs to and fro through the pattern until there are n digits
	local out, len = "", #pat
	for i = 0, n - 1 do
		local k = i % (2 * len)
		k = k < len and k + 1 or 2 * len - k
		out = out .. string.sub(pat, k, k)
	end
	return out
end
local function cliff(b, wall, a0, a1, o)
	local out, top, back, T = o.out, o.top, o.back or -18, o.plate or 4
	a0, a1 = near(MOVE[wall[1]](a0)), near(MOVE[wall[1]](a1))
	local earth = wall[3][o.tone or 2]
	put(b, wall, a0, o.y0 or -2, back, a1, top - T, out, earth, "TileBig", o.cast and CAST or BODY)
	put(b, wall, a0 - 1, top - T, back, a1 + 1, top, out + 2, GRASS, "LeafBig", DECO)
	if o.lip then put(b, wall, a0 - 1.2, top - 1, out + 1, a1 + 1.2, top + 0.2, out + 2.2, LIP, "Plain", DECO) end
	if o.pat then
		local px, steps = o.px or 2, T < 4 and SMALL or BIG
		local pat = fill(o.pat, (a1 - a0) / px)
		fringe(b, wall, a0, top - T, out, pat, px, steps, DRIP, 1.4, 0)
		if o.soil then fringe(b, wall, a0, top - T, out, grow(pat, o.soil), px, steps, { shade(earth, 0.8) }, 0.7, 0.05) end
	end
	if o.foot then
		put(b, wall, a0, -2, out, a1, o.foot, out + 2, CLAY, "TileBig", DECO)
		put(b, wall, a0, o.foot, out, a1, o.foot + 1, out + 2.5, CLAYTOP, "Plain", DECO)
		if wall == S then put(b, wall, a0, -1, out + 2, a1, 0.5, out + 3.5, GRASS, "Plain", DECO) end
	end
end

-- a small shelf in the cliff with something growing on it
local function ledge(b, wall, a, y, d, w, col)
	put(b, wall, a - w / 2, y - 2, d, a + w / 2, y, d + 3, wall[3][1], "Plain", DECO)
	put(b, wall, a - w / 2 - 0.5, y, d, a + w / 2 + 0.5, y + 1, d + 3.5, GRASS, "Leaf", DECO)
	put(b, wall, a - w / 2 + 0.5, y + 1, d + 0.5, a - w / 2 + 3.5, y + 3, d + 2.5, DEEP, "Leaf", DECO)
	put(b, wall, a + w / 2 - 1.6, y + 1, d + 1.2, a + w / 2 - 0.6, y + 2, d + 2.2, col, "Smooth", DECO)
end
-- a hanging plant with flowers
local function vine(b, wall, a, y, d, len, col)
	put(b, wall, a, y - len, d, a + 2, y, d + 0.9, DEEP, "Leaf", DECO)
	put(b, wall, a + 1, y - len - 3, d, a + 2, y - len, d + 0.8, DRIP[4], "Leaf", DECO)
	for i, q in { { -0.4, 3 }, { 1.3, len - 2 } } do put(b, wall, a + q[1], y - q[2] - 1, d + 0.4, a + q[1] + 1.2, y - q[2] + 0.2, d + 1.4, i == 1 and col or SNOW, "Smooth", DECO) end
end

------------------------------------------------------------------ trees for the distance (4 parts)
local function even(v) return math.max(2, math.floor(v / 2 + 0.5) * 2) end
local function puff(b, x, y, z, w, col) -- round tree, w = crown width
	local h, k = math.floor(w * 0.6 + 0.5), math.floor(math.abs(x) * 7 + math.abs(z) * 3) % 4 -- k: every tree leans another way
	local dx, dz, up = k < 2 and 1 or -1, k % 2 == 0 and 1 or -1, even(w * 0.55)
	b:box(x, y, z, 2, h, 2, C.wood, "Plain", DECO)
	b:box(x, y + h - 1, z, w, up, w - 2, col, "Leaf", DECO)
	b:box(x - dx, y + h, z, w - 3, even(w * 0.4), w + 1, shade(col, 0.92), "Leaf", DECO)
	b:box(x + dx, y + h - 1 + up, z + dz, even(w * 0.55), 2, even(w * 0.55), shade(col, 1.18), "Leaf", DECO)
end
local function spire(b, x, y, z, w, h, col) -- pointed tree that touches the ground, w = lowest tier, h = whole height
	for i, q in { { 1, 0, 0.3 }, { 0.74, 0.3, 0.58 }, { 0.48, 0.58, 0.82 }, { 0.2, 0.82, 1 } } do
		local v, y0, y1 = math.max(2, math.floor(w * q[1] + 0.5)), math.floor(h * q[2] + 0.5), math.floor(h * q[3] + 0.5)
		b:box(x, y + y0, z, v, y1 - y0, v, shade(col, i % 2 == 1 and 1 or 1.14), "Leaf", DECO)
	end
end

------------------------------------------------------------------ south cliff
local function south(b)
	local s = b:sub("South cliff")
	for _, q in {
		{ -128, -108, { out = -6, top = 48, tone = 3 } },
		{ -108, -88, { out = -2, top = 42, tone = 2, pat = "1233210110", lip = true } },
		{ -88, -68, { out = -6, top = 46, tone = 3, pat = "0112100133", soil = 3, foot = 4, lip = true } },
		{ -68, -50, { out = -1, top = 40, tone = 1, pat = "210012321", soil = 3, lip = true } },
		{ -28, -10, { out = -4, top = 42, tone = 3, pat = "123321011", soil = 3, lip = true } },
		{ -10, 12, { out = 0, top = 48, tone = 1, pat = "11232100123", lip = true } },
		{ 12, 28, { out = -3, top = 44, tone = 2, pat = "21012344", soil = 3, lip = true, back = -19 } },
		{ 50, 68, { out = 0, top = 46, tone = 1, pat = "443210112", soil = 3, foot = 6, lip = true } },
		{ 68, 88, { out = -4, top = 40, tone = 3, pat = "0123321012", soil = 3, foot = 4, lip = true } },
		{ 88, 106, { out = 0, top = 44, tone = 2, pat = "112100123", soil = 1, foot = 6, lip = true } },
		{ 106, 128, { out = -6, top = 48, tone = 3, pat = "00011232100" } },
	} do cliff(s, S, q[1], q[2], q[3]) end
	-- tall wall behind the cave and the wet wall behind the waterfall
	cliff(s, S, -50, -28, { out = -8, top = 46, tone = 3, pat = "12210001233", soil = 3, y0 = 14, lip = true })
	cliff(s, S, 28, 50, { out = -14, top = 42, tone = 3, pat = "32100000124", soil = 3, back = -20, lip = true })
	-- grass also hangs over the side walls next to the water
	fringe(s, { "E", X(50), SHADY }, Z(130), 42, 0, "2132112", 2, BIG, DRIP, 1.4, 0)
	fringe(s, { "W", X(28), SHADY }, Z(133), 40, 0, "12321", 2, BIG, DRIP, 1.4, 0)
	-- low terraces in front of the wall, so it climbs in steps
	cliff(s, S, -68, -58, { out = 3, top = 10, tone = 2, pat = "12321", back = -1, plate = 2 })
	cliff(s, S, -60, -52, { out = 2, top = 24, tone = 2, pat = "1231", back = -1, plate = 2 })
	cliff(s, S, 54, 64, { out = 4, top = 12, tone = 2, pat = "01232", soil = 1, back = 0, plate = 2 })
	cliff(s, S, 60, 70, { out = 3, top = 26, tone = 2, pat = "13210", soil = 1, back = -4, plate = 2 })
	-- shelves and hanging plants
	ledge(s, S, X(-80), 21, -6, 7, C.pink); ledge(s, S, X(79), 19, -4, 8, C.yellow)
	vine(s, S, X(-74), 26, -6, 9, C.pink); vine(s, S, X(74), 29, -4, 8, C.yellow); vine(s, { "E", X(50), SHADY }, Z(134), 32, 0, 9, C.pink)
end

------------------------------------------------------------------ west and east cliffs: seen above the town houses, and whole beside the stage
local function sides(b)
	local w = b:sub("West cliff")
	for _, q in {
		{ 104, 140, { out = -1, top = 50, tone = 2 } },
		{ 76, 104, { out = -5, top = 56, tone = 3 } },
		{ 44, 76, { out = 0, top = 48, tone = 1 } },
		{ 20, 44, { out = -4, top = 54, tone = 3 } },
		{ -12, 20, { out = 1, top = 58, tone = 1 } },
		{ -40, -12, { out = -3, top = 52, tone = 2 } },
		{ -64, -40, { out = 0, top = 48, tone = 1 } },
		{ -92, -64, { out = -4, top = 56, tone = 3 } },
	} do cliff(w, W, q[1], q[2], q[3]) end
	cliff(w, W, -110, -92, { out = 0, top = 48, tone = 1, pat = "123210000", foot = 6, lip = true })
	cliff(w, W, -132, -110, { out = -4, top = 56, tone = 3, pat = "33210012100", soil = 1, foot = 4, lip = true })
	cliff(w, W, -154, -132, { out = 1, top = 52, tone = 2, pat = "00012321012", soil = 1, foot = 6, lip = true })
	local e = b:sub("East cliff")
	for _, q in {
		{ 108, 140, { out = -4, top = 52, tone = 3 } },
		{ 80, 108, { out = 0, top = 48, tone = 1 } },
		{ 56, 80, { out = -4, top = 54, tone = 3 } },
		{ 24, 56, { out = 0, top = 60, tone = 1 } },
		{ -4, 24, { out = -3, top = 52, tone = 2 } },
		{ -32, -4, { out = 1, top = 48, tone = 1 } },
		{ -64, -32, { out = -4, top = 58, tone = 3 } },
		{ -90, -64, { out = 0, top = 50, tone = 1 } },
	} do q[3].cast = true; cliff(e, E, q[1], q[2], q[3]) end
	cliff(e, E, -112, -90, { out = -4, top = 56, tone = 3, pat = "01233210000", soil = 1, foot = 4, lip = true, cast = true })
	cliff(e, E, -132, -112, { out = 0, top = 50, tone = 1, pat = "2101233210", soil = 1, foot = 6, lip = true, cast = true })
	cliff(e, E, -154, -132, { out = -3, top = 58, tone = 2, pat = "12210012321", soil = 1, foot = 4, lip = true, cast = true })
end

------------------------------------------------------------------ high ground behind the cliffs, with an uneven edge
local function mound(b, x, z, w, d, y, h, col, n)
	for i = 1, n do
		local k = 1 - (i - 1) * 0.3
		b:box(x + (i - 1) * 3, y, z - (i - 1) * 2, even(w * k), h, even(d * k), shade(col, 1 + (i - 1) * 0.09), "LeafBig", DECO)
		y += h
	end
end
local function highland(b)
	local h = b:sub("Highland")
	local g1, g2, g3 = c(104, 192, 84), c(96, 184, 90), c(88, 178, 96)
	for _, q in {
		{ -244, -136, -264, -112, 45, g3 }, { -262, -136, -112, 24, 41, g1 }, { -250, -136, 24, 146, 43, g2 },
		{ 136, 246, -264, -100, 45, g3 }, { 136, 262, -100, 36, 43, g2 }, { 136, 252, 36, 146, 41, g1 },
		{ -236, -58, 146, 250, 37, g1 }, { -58, 82, 146, 262, 41, g2 }, { 82, 240, 146, 244, 39, g3 },
	} do h:span(near(X(q[1])), -4, near(Z(q[3])), near(X(q[2])), q[5], near(Z(q[4])), q[6], "LeafBig", DECO) end
	for _, q in { { -206, -196, 64, 60, 44, 10 }, { -222, -44, 56, 76, 40, 9 }, { -196, 84, 60, 56, 42, 8 }, { 204, -178, 66, 64, 44, 9 }, { 220, -26, 60, 72, 42, 10 }, { 200, 96, 64, 52, 40, 8 }, { -164, 206, 70, 48, 36, 9 }, { 168, 204, 76, 48, 38, 8 } } do
		mound(h, X(q[1]), Z(q[2]), q[3], q[4], q[5], q[6], g3, 2)
	end
	-- the river that feeds the waterfall
	h:span(X(35), 41, Z(150), X(43), 42, Z(190), W1, "Plain", DECO)
	h:span(X(35) + 2, 41, Z(190), X(35) + 16, 41.9, Z(262), W1, "Plain", DECO)
end

------------------------------------------------------------------ the north: earth terraces, then two rows of hills that fade into the haze
local function north(b)
	local n = b:sub("North hills")
	-- terraces: { x0, x1, front z, depth, top, tone, fringe }
	for _, q in {
		{ -122, -98, -156, 20, 16, 2 }, { -98, -64, -150, 26, 8, 1, "00000000000123210" }, { -86, -66, -162, 18, 18, 2 },
		{ -64, -34, -158, 20, 12, 3, "012332100123210" }, { -34, 36, -154, 24, 8, 1, "01232100000000000000000000001232110" }, { 36, 66, -158, 20, 14, 2, "123210001233210" },
		{ 66, 100, -150, 26, 10, 1, "01232100000000000" }, { 74, 96, -164, 18, 20, 2 }, { 100, 124, -156, 20, 18, 3 },
	} do cliff(n, { "N", Z(q[3]), SUNNY }, q[1], q[2], { out = 0, top = q[5], tone = q[6], back = -q[4], plate = 2, pat = q[7] }) end
	-- hills: { x, z, depth, colour, steps { shift, width, top } }, tops stay under 44 behind the clock tower
	local m, f = c(118, 202, 104), c(146, 210, 168)
	for _, q in {
		{ -112, -196, 32, m, { { 0, 72, 24 }, { -6, 46, 36 }, { -2, 24, 44 } } }, { -48, -194, 30, m, { { 0, 66, 18 }, { 5, 40, 26 }, { 1, 18, 32 } } },
		{ 20, -196, 30, m, { { 0, 76, 16 }, { -8, 44, 24 } } }, { 74, -194, 30, m, { { 0, 60, 20 }, { 4, 38, 30 }, { 8, 18, 38 } } }, { 128, -198, 32, m, { { 0, 64, 26 }, { 4, 42, 40 }, { -2, 22, 50 } } },
		{ -176, -236, 48, f, { { 0, 110, 44 }, { 8, 74, 62 }, { 2, 40, 76 } } }, { -96, -238, 44, f, { { 0, 96, 30 }, { -6, 66, 46 }, { -2, 40, 58 }, { -6, 18, 68 } } },
		{ -24, -240, 36, f, { { 0, 84, 26 }, { -8, 50, 36 }, { -4, 24, 43 } } }, { 44, -238, 36, f, { { 0, 80, 24 }, { -6, 48, 34 } } },
		{ 100, -240, 44, f, { { 0, 92, 32 }, { 5, 64, 48 }, { 1, 38, 62 }, { 6, 18, 72 } } }, { 180, -236, 48, f, { { 0, 112, 46 }, { -8, 76, 66 }, { -2, 42, 82 } } },
	} do
		local y = -2
		for i, t in q[5] do
			-- a quarter wider than in the list, because the whole valley is
			n:box((q[1] + t[1]) * 1.25, y, Z(q[2]) - (i - 1) * 2, near(t[2] * 1.25), t[3] - y, q[3] - (i - 1) * 8, shade(q[4], 1 + (i - 1) * 0.1), "LeafBig", DECO)
			y = t[3]
		end
	end
end

------------------------------------------------------------------ boarded-up event cave at the end of the west street
local function cave(b)
	-- local space: +z looks at the square, x = 0 is the middle of the street, the mouth is x -7..7 and 14 high
	local k = b:sub("Event cave", CF(X(-39), 0, Z(129)) * CFrame.Angles(0, math.pi, 0))
	local DARK = { solid = false, shadow = true }
	for _, s in { -1, 1 } do k:span(s * 7, -2, -10, s * 15, 18, -0.4, SHADY[3], "TileBig", { solid = true, shadow = true }) end
	k:span(-7, 14, -10, 7, 18, -0.4, SHADY[3], "TileBig", DARK)
	k:span(-16, 18, -10, 16, 20, 2, GRASS, "LeafBig", DARK)
	fringe(k, { "N", 0 }, -15, 18, -0.4, "123321000012321", 2, SMALL, DRIP, 1.4, 0)
	-- inside: every step back is darker
	local d1, d2, d3 = c(112, 96, 156), c(78, 68, 124), c(44, 42, 86)
	k:span(-7, -1, -10, 7, 0.1, 5, d2, "Stone", ROCK)
	for _, s in { -1, 1 } do
		k:span(s * 6, 0.1, -4, s * 9, 14, 0, d1, "Stone", DECO)
		k:span(s * 5, 0.1, -9, s * 7, 14, -4, d2, "Stone", DECO)
	end
	k:span(-6, 13, -4, 6, 14, 0, d1, "Stone", DECO)
	k:span(-5, 12, -9, 5, 14, -4, d2, "Stone", DECO)
	k:span(-7, 0, -10, 7, 14, -9, d3, "Smooth", DECO)
	-- somebody lives here
	for _, x in { -1.2, 1.2 } do
		k:box(x, 7.4, -8.8, 1.5, 2, 0.4, SNOW, "Smooth", DECO)
		k:box(x - 0.27, 7.65, -8.5, 0.75, 1.1, 0.3, C.ink, "Smooth", DECO)
	end
	-- boulders: { x, y, z, w, h, d, tilt, turn, colour }
	local tones = { LILAC, PALE, LILAC2, SNOW }
	for _, r in {
		{ 9.8, 2.4, 1.6, 6, 6, 5, 9, 12, 1 }, { 10.6, 8, 1.2, 5, 6, 5, -13, -8, 2 }, { 9.6, 13.4, 1.2, 6, 5, 5, 22, 8, 3 }, { 14, 1, 3, 4, 3, 4, -14, 26, 4 }, { 14.4, 5.2, 0.8, 3, 4, 3, 10, -14, 1 },
		{ -9.8, 2.6, 1.6, 6, 6, 5, -8, -12, 2 }, { -10.6, 8.6, 1.2, 5, 6, 5, 14, 9, 1 }, { -9.2, 14, 1.2, 6, 5, 5, -25, -6, 4 }, { -14.2, 1.2, 2.8, 4, 4, 4, 12, -22, 3 }, { -14.4, 6, 0.6, 3, 4, 3, -12, 10, 2 },
		{ -4.4, 17, 1.5, 6, 5, 4, 13, 5, 3 }, { 1.4, 18.2, 1.8, 6, 6, 4, -7, -7, 2 }, { 6.4, 17, 1.4, 5, 5, 4, -24, 9, 1 }, { 11.4, 19.2, 0.4, 4, 4, 3, 34, 0, 4 }, { -9.6, 19.6, 0.4, 4, 3, 3, -18, 12, 1 },
	} do k:part(CF(r[1], r[2], r[3]) * CFrame.Angles(0, math.rad(r[8]), math.rad(r[7])), V(r[4], r[5], r[6]), tones[r[9]], "Plain", { solid = true, shadow = true }) end
	-- planks with nails
	for i, q in { { 2.2, 5 }, { 5.8, -6 }, { 12.2, 3 } } do
		local cf = CF(0, q[1], 4.3) * CFrame.Angles(0, 0, math.rad(q[2]))
		k:part(cf, V(17, 2, 1), i == 2 and C.wood or C.woodLight, "Plain", { solid = true, shadow = true, name = "CavePlank" })
		for _, s in { -1, 1 } do k:part(cf * CF(s * 7.6, 0, 0.6), V(0.8, 0.8, 0.5), C.navy, "Smooth", DECO) end
	end
	-- the sign is nailed to the top plank
	local sg = k:sub("CaveSign", CF(0, 12, 5.2) * CFrame.Angles(0, 0, math.rad(-3)))
	sg:box(0, -1.9, 0, 13, 3.8, 0.8, C.woodDark, "Smooth", { solid = false, shadow = true })
	sg:box(0, -1.5, 0.2, 12.2, 3, 0.8, C.ink, "Smooth", DECO)
	sg:text(CF(0, 0, 0.7), 11.8, 2.6, "COMING SOON", { name = "CaveText", color = C.yellow, strokeW = 0.05 })
	-- torches: tall enough to look over the fence of the terrace
	for _, s in { -1, 1 } do
		local x = s * 9.8
		k:box(x, -1, 6.4, 1, 10, 1, C.woodDark, "Plain", ROCK)
		k:box(x, 9, 6.4, 2, 0.75, 2, C.navy, "Smooth", DECO)
		-- a stepped flame: only its heart shines, or everything burns out to one yellow blob
		k:box(x, 9.75, 6.4, 2, 1, 2, c(255, 138, 44), "Plain", { solid = false, shadow = false, name = "Flame" })
		local f = k:box(x, 10.75, 6.4, 1.2, 0.9, 1.2, c(244, 132, 36), "Neon", { solid = false, shadow = false, name = "Flame" })
		k:box(x, 11.65, 6.4, 0.7, 0.8, 0.7, c(255, 138, 44), "Smooth", { solid = false, shadow = false, name = "Flame" })
		k:light(f, 20, 0.75).Name = "TorchLight"
	end
	-- teal crystals with a pointed tip: { x, y, z, thick, long, tilt }
	for i, q in { { 13.2, 2, 4.6, 1.6, 5, -14 }, { 11.4, 0.8, 5, 1.1, 3, 16 }, { 15.4, 0.6, 4.6, 1.1, 3, -36 }, { -13, 1.4, 4.6, 1.4, 4, 20 }, { 8.6, 20.6, 1.4, 1.3, 3, -14 }, { -4.6, 2, -5.4, 1.4, 4, 14 }, { -2.8, 0.8, -5.8, 1, 2, -22 } } do
		local cf, col = CF(q[1], q[2], q[3]) * CFrame.Angles(0, 0, math.rad(q[6])), i % 2 == 1 and C.teal or TEAL2
		k:part(cf * CFrame.Angles(0, math.pi / 4, 0), V(q[4], q[5], q[4]), col, "Smooth", DECO)
		k:part(cf * CF(0, q[5] / 2, 0) * CFrame.Angles(0, 0, math.pi / 4), V(q[4], q[4], q[4] * 0.9), shade(col, 1.25), "Smooth", DECO)
	end
	-- a teal glow at the back
	local glow = Instance.new("Attachment")
	glow.Name = "CaveGlow"
	glow.Position = V(0, 3, -2)
	glow.Parent = k:box(0, 0.1, -6, 1, 0.2, 1, d2, "Smooth", DECO)
	k:light(glow, 14, 1.6, C.teal).Name = "CaveLight"
	k:marker("EventCave", 0, 1, 8.5, 0)
end

------------------------------------------------------------------ waterfall and pond at the end of the east street
local function falls(b)
	-- local space: +z looks at the square, x = 0 is the middle of the street. The street ends at z = 10
	local w = b:sub("Waterfall", CF(X(39), 0, Z(134)) * CFrame.Angles(0, math.pi, 0))
	local FLOW = { solid = false, shadow = false, tag = "WaterFlow", name = "Water" }
	w:span(-4, 41, -16, 4, 42.4, -8, W1, "Plain", DECO)
	-- rock behind the water
	w:span(-6, -2, -10, 6, 26, -5, PEBBLE2, "StoneBig", DECO)
	w:span(-8, -2, -5, 8, 13, 0, PEBBLE2, "StoneBig", DECO)
	-- stones that step down beside it, most of them wear moss: { x0, x1, top, z0, z1, colour, moss }
	for _, q in { { 6, 10, 20, -10, -4, 1, 1 }, { 8, 12, 10, -6, 0.3, 2, 1 }, { 10, 14, 4, -2, 4, 1 }, { -10, -6, 24, -10, -5, 2, 1 }, { -12, -8, 14, -8, 0, 1, 1 }, { -14, -10, 6, -3, 3, 2, 1 } } do
		w:span(q[1], -2, q[4], q[2], q[3], q[5], q[6] == 1 and PEBBLE or PEBBLE2, "Stone", DECO)
		if q[7] then w:span(q[1] - 0.5, q[3], q[4], q[2] + 0.5, q[3] + 1, q[5] + 0.5, DEEP, "Leaf", DECO) end
	end
	-- the falls, wider with every step: { left, right, bottom, top, back, front, colour }
	for _, q in {
		{ -4, -1, 26, 42.6, -8.6, -7.2, W1 }, { -1, 2, 26, 43, -8.6, -6.6, W2 }, { 2, 4, 26, 42.6, -8.6, -7.6, W3 },
		{ -6, -4, 13, 27, -5, -2.8, W3 }, { -4, -1, 13, 27.4, -5, -2.2, W1 }, { -1, 2, 13, 27, -5, -2.6, W3 }, { 2, 6, 13, 27.4, -5, -2, W2 },
		{ -8, -5, 5, 14, 0, 2.4, W2 }, { -5, -2, 5, 14.4, 0, 3, W1 }, { -2, 1, 5, 14, 0, 2.6, W3 }, { 1, 4, 5, 14.4, 0, 3.2, W2 }, { 4, 8, 5, 14, 0, 2.4, W1 },
		{ -9, 9, 0, 5, 1, 5, W1 }, { -10, 10, -1, 2.2, 3, 7, W3 },
	} do w:span(q[1], q[3], q[5], q[2], q[4], q[6], q[7], "Plain", FLOW) end
	-- foam where the water lands: { x, y, z, w, h, d }
	for _, q in {
		{ -4.4, 26, -4.4, 3, 2, 3 }, { -1, 26, -3.8, 3, 1, 3 }, { 2.4, 26, -4.2, 3, 2, 3 }, { 5, 26, -4.6, 2, 1, 2 },
		{ -6.2, 13, 0.8, 3, 2, 3 }, { -3, 13, 1.4, 3, 1, 3 }, { 0.4, 13, 1, 3, 2, 3 }, { 3.6, 13, 1.6, 3, 1, 3 }, { 6.6, 13, 0.8, 3, 2, 3 },
		{ -7, 4.6, 3.8, 3, 1, 2 }, { -3.4, 4.6, 4.2, 3, 2, 2 }, { 0.2, 4.6, 3.8, 3, 1, 2 }, { 3.6, 4.6, 4.2, 3, 2, 2 }, { 7, 4.6, 3.8, 3, 1, 2 },
		{ -8, 2, 5.7, 3, 1, 2 }, { -4.6, 2, 6.4, 2, 1, 2 }, { -1, 2, 5.7, 3, 1, 2 }, { 2.8, 2, 6.4, 3, 1, 2 }, { 7, 2, 5.7, 3, 1, 2 },
	} do w:box(q[1], q[2], q[3], q[4], q[5], q[6], SNOW, "Plain", DECO) end
	-- pond, round in steps
	w:span(-12, -1.5, 3, 12, -0.1, 9, W1, "Plain", DECO)
	w:span(-9, -1.5, 9, 9, -0.1, 10, W1, "Plain", DECO)
	w:span(-10, -1.5, 6.8, 10, 0.1, 8.6, W2, "Plain", DECO)
	-- stones round it
	for _, q in { { -13, 3.6, 4, 3, 4, 10, 1 }, { -13.4, 7.4, 3, 2, 3, -8, 2 }, { -10.6, 9.8, 4, 2, 2, 20, 1 }, { 13, 3.4, 4, 4, 4, -12, 2 }, { 13.6, 7.2, 3, 2, 4, 10, 1 }, { 10.8, 9.8, 4, 1, 3, -16, 2 }, { -6.4, 10.4, 3, 1, 2, 6, 2 }, { 6.4, 10.4, 4, 1, 2, -6, 1 } } do
		w:part(CF(q[1], -0.7 + q[4] / 2, q[2]) * CFrame.Angles(0, math.rad(q[6]), 0), V(q[3], q[4], q[5]), q[7] == 1 and PEBBLE or PEBBLE2, "Plain", ROCK)
	end
	-- lilies and reeds
	for _, q in { { -7.6, 9.2, 2 }, { 7.4, 9, 2.4 } } do w:cyl(q[1], -0.1, q[2], q[3], 0.3, DEEP, "Smooth", DECO) end
	w:box(7.4, 0.2, 9, 0.9, 0.7, 0.9, C.pink, "Smooth", DECO)
	for _, q in { { -13.6, 9.4, 5 }, { -14.8, 9.2, 3.5 } } do
		w:box(q[1], -0.6, q[2], 0.4, q[3] + 2.2, 0.4, DEEP, "Smooth", DECO)
		w:box(q[1], q[3] - 1.2, q[2], 0.9, 2, 0.9, C.woodDark, "Smooth", DECO)
	end
	-- cool light on the water, which never gets sun
	local lamp = w:box(0, 14, 12, 0.2, 0.2, 0.2, SNOW, "Smooth", { solid = false, shadow = false, t = 1, name = "FallsLight" })
	w:light(lamp, 34, 1.4, c(255, 244, 230)).Name = "FallsLight"
	-- little arched bridge
	local r = b:sub("Bridge", CF(X(39), 0, Z(126.4)) * CFrame.Angles(0, math.pi, 0))
	for _, q in { { -10.5, 3, 0.2 }, { -7, 4, 1 }, { 0, 10, 1.6 }, { 7, 4, 1 }, { 10.5, 3, 0.2 } } do r:box(q[1], q[3], 0, q[2], 0.8, 3, q[2] == 4 and C.wood or C.woodLight, "Plain", ROCK) end
	for _, z in { -1.4, 1.4 } do
		for _, q in { { -11, 0.2 }, { -5, 1.6 }, { 5, 1.6 }, { 11, 0.2 } } do r:box(q[1], q[2], z, 0.8, 3, 0.8, C.woodDark, "Smooth", DECO) end
		r:beam(V(-11, 2.8, z), V(-5, 4.2, z), 0.5, 0.5, C.woodLight, "Smooth", DECO)
		r:beam(V(-5, 4.2, z), V(5, 4.2, z), 0.5, 0.5, C.woodLight, "Smooth", DECO)
		r:beam(V(5, 4.2, z), V(11, 2.8, z), 0.5, 0.5, C.woodLight, "Smooth", DECO)
	end
end

------------------------------------------------------------------ trees
local function trees(b)
	local t = b:sub("Trees")
	local function row(list, cols) -- { x, y, z, width, height (0 = round), colour number or Color3 }
		for _, q in list do
			local col = type(q[6]) == "number" and cols[q[6]] or q[6]
			local z = Z(q[3])
			local x = q[3] < -190 and q[1] * 1.25 or q[3] < -150 and N(q[1]) or X(q[1]) -- on the hills, on the terraces in the north, everywhere else
			if q[5] == 0 then puff(t, x, q[2], z, q[4], col) else spire(t, x, q[2], z, q[4], q[5], col) end
		end
	end
	row({ -- south crest
		{ -98, 42, 138, 9, 0, 3 }, { -90, 42, 141, 8, 16, 2 }, { -79, 46, 142, 10, 0, 1 }, { -71, 46, 141, 8, 18, 4 }, { -62, 40, 137, 9, 0, 3 }, { -54, 40, 139, 8, 16, 2 },
		{ -45, 46, 143, 9, 20, 4 }, { -35, 46, 143, 9, 0, 1 }, { -23, 42, 140, 9, 0, AMBER }, { -14, 42, 141, 8, 18, 2 }, { 7, 48, 139, 10, 0, 3 }, { 17, 44, 140, 9, 20, 4 }, { 25, 44, 139, 8, 0, BLOSSOM },
		{ 55, 46, 138, 9, 18, 2 }, { 63, 46, 139, 9, 0, 1 }, { 73, 40, 140, 10, 0, AMBER }, { 83, 40, 141, 9, 18, 4 }, { 94, 44, 138, 9, 0, 3 }, { 116, 48, 143, 11, 22, 4 },
	}, SHADE)
	t:pine(X(-3), 48, Z(138), 3, SHADE[2])
	puff(t, X(-46), 20, Z(133), 7, BLOSSOM)
	t:bush(X(-63), 10, Z(129), 4, SHADE[3], C.pink); t:bush(X(58), 12, Z(128), 4, SHADE[1], SNOW); spire(t, X(65), 26, Z(130), 6, 12, SHADE[2]); puff(t, X(-56), 24, Z(131), 5, SHADE[1])
	row({ -- west crest
		{ -131, 56, 92, 11, 22, 4 }, { -130, 48, 62, 12, 0, 1 }, { -131, 54, 32, 11, 24, 2 }, { -130, 58, 8, 13, 0, 3 }, { -131, 52, -26, 12, 26, 4 },
		{ -131, 56, -80, 12, 24, 2 }, { -131, 56, -122, 11, 22, 4 }, { -130, 52, -143, 11, 0, AMBER },
	}, SHADE)
	row({ -- east crest
		{ 131, 52, 122, 11, 22, 2 }, { 130, 48, 94, 12, 0, 1 }, { 131, 54, 68, 11, 24, 4 }, { 130, 60, 40, 12, 0, 3 }, { 131, 52, 10, 12, 26, 2 },
		{ 131, 58, -48, 11, 22, 4 }, { 130, 50, -76, 12, 0, BLOSSOM }, { 131, 56, -100, 11, 22, 2 }, { 131, 58, -143, 11, 20, 4 },
	}, LIT)
	row({ -- hills in the north
		{ -58, 12, -168, 9, 18, 4 }, { 50, 14, -168, 9, 0, 1 }, { 85, 20, -172, 9, 20, 2 }, { -118, 44, -200, 9, 20, 4 }, { -46, 32, -198, 8, 0, 1 }, { 82, 38, -198, 8, 18, 2 }, { 126, 50, -202, 10, 0, 3 },
		{ -102, 68, -244, 10, 20, 2 }, { 106, 72, -246, 10, 22, 4 }, { -174, 76, -240, 13, 24, 4 }, { 178, 82, -240, 13, 0, 2 },
	}, LIT)
	-- groups on the lawn beside the stage, clear of the two houses there
	t:tree(-70, -0.5, -148, 1.4, LIT[1]); t:pine(-139, -0.5, -152, 4, LIT[2]); t:bush(-58, -0.5, -157, 4, LIT[2], C.yellow); t:pine(-118, -0.5, -164, 5, LIT[4]); t:tree(-122, -0.5, -140, 1.2, BLOSSOM, nil, 3)
	t:pine(74, -0.5, -150, 4, LIT[4]); t:tree(139, -0.5, -150, 1.2, BLOSSOM); t:bush(61, -0.5, -140, 4, LIT[1], C.pink); t:tree(120, -0.5, -160, 1.5, LIT[1], nil, 5); t:pine(122, -0.5, -138, 3, LIT[2])
	-- on the high ground
	row({ { -110, 37, 172, 13, 28, 2 }, { -166, 43, 60, 14, 28, 4 }, { 166, 41, 70, 14, 0, 3 } }, LIT)
end

------------------------------------------------------------------ rocks, mushrooms and flowers on the lawn at the foot of the cliffs
local function lawn(b)
	local l = b:sub("Lawn corners")
	local function put(x, z) return z < 0 and N(x) or X(x), Z(z) end -- north: the lawn beside the stage. South: the foot of the cliff
	local function rock(x, z, w, h, yaw, col)
		x, z = put(x, z)
		l:part(CF(x, h / 2 - 1, z) * CFrame.Angles(0, math.rad(yaw), 0), V(w, h, w - 1), col, "Plain", ROCK)
		l:part(CF(x + w * 0.55, 0, z - 0.9) * CFrame.Angles(0, math.rad(yaw + 34), 0), V(w - 2, h - 1, w - 2), shade(col, 0.9), "Plain", DECO)
	end
	local function mushroom(x, z, h, col)
		x, z = put(x, z)
		l:box(x, -0.5, z, 1, h, 1, SNOW, "Smooth", DECO)
		l:box(x, h - 0.6, z, 3, 1, 3, col, "Plain", DECO)
		l:box(x, h + 0.4, z, 2, 1, 2, col, "Plain", DECO)
		l:box(x + 0.7, h - 0.3, z - 1.45, 0.8, 0.6, 0.3, SNOW, "Smooth", DECO)
	end
	local function flowers(x, z, cols) -- a patch of leaves with three tulips
		x, z = put(x, z)
		l:box(x, -0.6, z, 5, 1, 3, DEEP, "Leaf", DECO)
		for i, q in { { -1.5, 0.5, 1.4 }, { 0.1, -0.6, 2 }, { 1.6, 0.4, 1.6 } } do
			l:box(x + q[1], 0.4, z + q[2], 0.3, q[3], 0.3, DEEP, "Smooth", DECO)
			l:box(x + q[1], 0.4 + q[3], z + q[2], 1, 1, 1, cols[i % #cols + 1], "Smooth", DECO)
		end
	end
	rock(-71.5, 128, 4, 4, 14, LILAC); mushroom(-56.4, 125.8, 4, C.red); mushroom(-59, 125, 2.6, C.orange)
	flowers(-65, 125.6, { C.pink, C.yellow, SNOW }); flowers(-78, 126.4, { C.yellow, SNOW, C.red })
	rock(74, 129.6, 5, 5, -18, PALE); mushroom(67, 126, 3.6, C.orange); mushroom(69.4, 127, 2.4, C.red)
	flowers(57, 123.8, { SNOW, C.yellow, C.pink }); flowers(79, 126, { C.pink, SNOW, C.yellow })
	-- beside the stage: stepping stones to the two houses, flowers and rocks
	for _, s in { -1, 1 } do for i, q in { { 93.5, -132.5, 3 }, { 96, -137, 4 }, { 98.5, -141.5, 3 } } do l:part(CF(s * q[1], -0.4, q[2]) * CFrame.Angles(0, math.rad(i * 37), 0), V(q[3], 0.5, q[3]), i % 2 == 0 and PEBBLE or PEBBLE2, "Plain", DECO) end end
	flowers(-54, -104, { C.pink, C.yellow, SNOW }); flowers(-70, -99, { C.red, SNOW, C.yellow }); rock(-50, -132, 5, 4, 20, PEBBLE)
	flowers(55, -120, { C.yellow, C.pink, SNOW }); flowers(67, -98, { SNOW, C.red, C.yellow }); rock(48, -134, 5, 5, -14, PEBBLE); mushroom(-46.5, -130, 3, C.red); mushroom(52.6, -132, 3.4, C.red)
end

------------------------------------------------------------------ hot-air balloons, at most 30 parts each
local function balloon(parent, name, at, k, A, B, question)
	local b = Kit.new(name, parent, at)
	local function r(v) return even(v * k) end
	-- basket
	local basket = b:box(0, 0, 0, 6, 4, 6, C.wood, "Plank", DECO)
	b:box(0, 4, 0, 7, 1, 7, C.woodDark, "Plain", DECO)
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do b:beam(V(x * 3, 5, z * 3), V(x * 4, 10, z * 4), 0.4, 0.4, C.cream, "Smooth", DECO) end end
	b:box(0, 6.4, 0, 1.6, 2.4, 1.6, C.lamp, "Neon", DECO)
	-- envelope: { height, width }, two crossed slabs make it round
	local y = 10
	for i, q in { { 2, 10 }, { 4, 18 }, { 4, 26 }, { 6, 32 }, { 6, 32 }, { 4, 28 }, { 4, 20 }, { 2, 12 } } do
		local col, wd = i % 2 == 1 and A or B, r(q[2])
		if q[2] >= 18 and q[2] ~= 20 then
			b:box(0, y, 0, wd, q[1], even(wd * 0.62), col, "PlainBig", DECO)
			b:box(0, y, 0, even(wd * 0.62), q[1], wd, col, "PlainBig", DECO)
		else b:box(0, y, 0, wd, q[1], wd, col, "PlainBig", DECO) end
		y += q[1]
	end
	b:box(0, y, 0, 1, 4, 1, C.navy, "Smooth", DECO)
	b:wedgeCF(CF(2, y + 3, 0) * CFrame.Angles(0, -math.pi / 2, 0), V(0.3, 2, 3), C.gold, "Smooth", DECO)
	if question then b:pixels({ ".###.", "#...#", "...#.", "..#..", ".....", "..#.." }, { ["#"] = question }, CF(0, 25, r(32) / 2 - 0.4), 2, 1, "Plain", { name = "Question", shadow = false }) end
	b.model.PrimaryPart = basket
	CollectionService:AddTag(b.model, "Drift")
	return b
end

function Nature.build(parent)
	local b = Kit.new("Nature", parent)
	south(b)
	sides(b)
	highland(b)
	north(b)
	cave(b)
	falls(b)
	trees(b)
	lawn(b)
	balloon(b.model, "Balloon 1", CF(-98, 85, -212), 1, C.teal, C.white, C.ink)
	balloon(b.model, "Balloon 2", CF(94, 88, -252) * CFrame.Angles(0, math.pi / 2, 0), 0.9, C.orange, C.cream)
	balloon(b.model, "Balloon 3", CF(118, 86, 230) * CFrame.Angles(0, math.rad(180), 0), 0.9, C.pink, C.yellow)
	return b
end

return Nature
