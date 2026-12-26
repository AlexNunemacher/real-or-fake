--[[
	REAL OR FAKE - the town behind the shops: two rows of tall, cheerful houses. Pure background, nothing here is solid.
	Town.build(parent)            everything, already in world space
	Town.TYPES.<type>(s, o)       one house in the space of builder s: origin = middle of its front on the ground, front faces +Z
	Town.WEST / EAST / NORTH      who stands where. Change a line there to change the skyline.

	Players see mostly what is higher than y = 28 (over the shops), so lower floors are plain and roofs are rich.
	Only the houses behind the little gardens (Layout.CROSS) are seen from top to bottom: they have a door, a shop window with a sign and
	small studs like the market (all other houses have studs of double size, so they stay calm at a distance).
	Between the houses is room for a tree, so the town looks airy and the hills show through.
	Windows with real depth for few parts: one sheet of glass, and in front of it upright piers and wall strips (9 windows = 12 parts).
	THE JOKE: the last house of the west row is only a painted front, one stud thick and held up by beams.
	From the terrace it looks real. Looking back from the square you see its edge, the beams and the sign.
	Tags: WindowGlow (lit windows)
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local C, shade, c = Kit.C, Kit.shade, Kit.c
local Town = {}
local BODY = { solid = false, shadow = true }
local DECO = { solid = false, shadow = false }
local GLOW = { solid = false, shadow = false, tag = "WindowGlow", name = "Glow" }
local function deco() return { solid = false, shadow = false } end -- slope() writes into its options, so it gets a fresh table
local function big() return { solid = false, shadow = true } end

-- calmer than the shops, so the shops stay the stars
local WALL = {
	cream = C.cream, peach = c(255, 206, 166), sky = c(150, 196, 236), mint = c(168, 222, 190), butter = c(255, 226, 150),
	rose = c(246, 176, 176), lavender = c(190, 180, 236), brick = c(214, 122, 90),
	-- the west row never gets sun on its fronts: warm colours turn grey there, so they are painted warmer
	creamW = c(255, 236, 196), peachW = c(255, 200, 150), roseW = c(255, 170, 166),
}
local ROOF = { navy = c(74, 86, 138), teal = c(40, 112, 122), brown = c(164, 82, 62) }
local TRIM, GLASS, TIMBER, POT = C.white, c(118, 182, 226), C.woodDark, C.brickDark
local FLOOR = 8 -- one storey

------------------------------------------------------------------ walls and windows
--[[ o: w, d, y0 (the rich floors start here), rows, cols, win, edge, wall, mat, low, lowMat = ground floor, trim = colour of the sills,
	lit = { {col, row}, .. }, shut = colour of shutters, bar = "h" (one bar across instead of one upright), thin = painted front only ]]
local function facade(s, o)
	local w, y0, rows, cols, win, edge = o.w, o.y0, o.rows, o.cols, o.win or 4, o.edge or 2
	local mat, trim, top, k = o.mat or "PlainBig", o.trim or TRIM, y0 + rows * FLOOR, o.thin and 0.5 or 1
	local gap = cols > 1 and (w - 2 * edge - cols * win) / (cols - 1) or 0
	o.top, o.d = top, o.d or 16
	s:span(-w / 2, 0, -o.d, w / 2, top, -2 * k, o.body or o.wall, mat, BODY)
	s:span(-w / 2, 0, -2 * k, w / 2, y0, -0.25 * k, o.low, o.lowMat or mat, DECO)
	s:span(1 - w / 2, y0, -2 * k, w / 2 - 1, top, -1.25 * k, GLASS, "Smooth", DECO)
	local xs = {}
	for i = 0, cols do
		local x0 = i == 0 and -w / 2 or -w / 2 + edge + i * win + (i - 1) * gap
		local x1 = i == 0 and x0 + edge or i == cols and w / 2 or x0 + gap
		s:span(x0, y0, -2 * k, x1, top, 0, o.wall, mat, DECO)
		if i < cols then
			local x = x1 + win / 2
			xs[i + 1] = x
			if o.bar ~= "h" then s:span(x - 0.25, y0, -1.35 * k, x + 0.25, top, -0.85 * k, TRIM, "Smooth", DECO) end -- one bar for all floors
			-- shutters: one strip for all floors, the wall strips cut it into pieces
			if o.shut then for _, q in { -1, 1 } do s:box(x + q * (win / 2 + 0.5), y0, 0.15, 1, rows * FLOOR, 0.3, o.shut, "Smooth", DECO) end end
		end
	end
	for r = 1, rows do
		local y = y0 + (r - 1) * FLOOR
		local e = w / 2 - (o.shut and 0.75 or 1)
		s:span(-e, y + 6, -2 * k, e, y + 8, o.shut and 0.5 or -0.5 * k, o.wall, mat, DECO)
		s:span(-w / 2 - 0.5, y - 0.25, -1.5 * k, w / 2 + 0.5, y + 0.5, o.shut and 0.9 or 0.6 * k, trim, "Smooth", DECO) -- window sills in one piece
		if o.bar == "h" then s:span(1 - w / 2, y + 3.75, -1.35 * k, w / 2 - 1, y + 4.25, -0.85 * k, TRIM, "Smooth", DECO) end
	end
	for _, q in o.lit or {} do
		local x, y = xs[q[1]], y0 + (q[2] - 1) * FLOOR
		s:span(x - win / 2, y + 0.5, -1.3 * k, x + win / 2, y + 6, -1 * k, C.lamp, "Neon", GLOW)
	end
end
-- a long flower box
local function flowers(s, x, y, w, bloom)
	s:box(x, y, 1.1, w, 1.25, 1.5, C.wood, "Smooth", DECO)
	s:box(x, y + 1.25, 1.1, w - 0.5, 0.75, 1.25, C.grassDark, "Leaf", DECO)
	s:box(x, y + 1.6, 1.35, w - 1.5, 0.9, 1.25, bloom, "Leaf", DECO)
end
-- a white bay window over n floors, y = its bottom, lit = number of the glowing floor
local function bay(s, x, y, n, roof, lit)
	local h = n * FLOOR
	s:span(x - 4, y, 0, x + 4, y + h - 1, 2.5, TRIM, "PlainBig", DECO)
	for i = 1, n do
		local yy, on = y + (i - 1) * FLOOR + 2, lit == i
		s:span(x - 4.25, yy, 0, x + 4.25, yy + 4, 2.75, on and C.lamp or GLASS, on and "Neon" or "Smooth", on and GLOW or DECO)
	end
	for _, q in { -3.75, 0, 3.75 } do s:box(x + q, y, 2.7, 0.75, h - 1, 0.75, TRIM, "Smooth", DECO) end
	s:wedge(x, y + h - 1, 1, 9, 2.5, 4.5, 0, roof, "Plain", DECO)
end
local function groundWindow(s, x, y, z, w, h) -- frame, one bar and a sill
	s:box(x, y, z, w, h, 0.5, GLASS, "Smooth", DECO)
	for _, q in { -1, 1 } do s:box(x + q * (w / 2 + 0.25), y - 0.25, z + 0.1, 0.75, h + 1, 1, TRIM, "Smooth", DECO) end
	s:box(x, y + h, z + 0.1, w, 0.75, 1, TRIM, "Smooth", DECO)
	s:box(x, y, z + 0.1, 0.5, h, 0.8, TRIM, "Smooth", DECO)
	s:box(x, y - 0.5, z + 0.35, w + 2, 0.5, 1.5, TRIM, "Smooth", DECO)
end
local function door(s, x, z, colr, awn) -- awn = colour of an awning over the door and a shop window beside it
	s:box(x, 0, z, 4, 8, 0.5, colr, "Smooth", DECO)
	for _, q in { -1, 1 } do s:box(x + q * 2.25, 0, z + 0.1, 0.75, 8.75, 1, TRIM, "Smooth", DECO) end
	s:box(x, 8, z + 0.1, 4, 0.75, 1, TRIM, "Smooth", DECO)
	for _, y in { 0.9, 4.4 } do s:box(x, y, z + 0.2, 2.8, 2.8, 0.3, shade(colr, 0.78), "Smooth", DECO) end
	s:box(x + 1.4, 3.8, z + 0.4, 0.5, 0.5, 0.5, C.gold, "Smooth", DECO)
	s:box(x, 0, z + 1, 6, 1, 2, C.stone, "Smooth", DECO)
	if awn then
		groundWindow(s, x + 8, 2.5, z, 6, 5.5)
		s:slope(x + 4, 11, z - 0.25, 15, 4, 2, 0.75, 0, awn, "Plain", deco())
	end
end
local function shopSign(s, x, y, z, str) -- a painted name over the door
	s:box(x, y, z + 0.2, 13, 2.75, 0.6, TIMBER, "Smooth", DECO)
	s:box(x, y + 0.3, z + 0.35, 12.4, 2.15, 0.6, C.cream, "Smooth", DECO)
	s:text(CFrame.new(x, y + 1.38, z + 0.68), 12, 2.1, str, { color = C.ink, stroke = false, pad = 0.03, name = "TownSign" })
end
local function chimney(s, x, y, z, h)
	s:box(x, y, z, 3, h, 3, WALL.brick, "Plain", DECO)
	s:box(x, y + h, z, 4, 1, 4, TRIM, "Smooth", DECO)
	s:box(x, y + h + 1, z, 1.5, 1.5, 1.5, POT, "Smooth", DECO)
end
local function clock(s, x, y, z, d)
	s:cylZ(x, y, z, d, 0.6, TRIM, "Smooth", DECO)
	s:cylZ(x, y, z + 0.25, d - 1, 0.6, C.navy, "Smooth", DECO)
	s:box(x, y - 0.25, z + 0.6, 0.5, d * 0.36, 0.4, TRIM, "Smooth", DECO)
	s:box(x + d * 0.13, y - 0.25, z + 0.6, d * 0.26, 0.5, 0.4, TRIM, "Smooth", DECO)
end
local function roundWindow(s, x, y, front, d, glow, len)
	len = len or 3
	s:cylZ(x, y, front - len / 2, d, len, TRIM, "Smooth", DECO)
	s:cylZ(x, y, front - len / 2 + 0.25, d - 1.5, len, glow and C.lamp or GLASS, glow and "Neon" or "Smooth", glow and GLOW or DECO)
end
local function question(s, y, colr) -- a painted "?", 8 high
	for _, q in { { -0.8, 0, 0.8, 1.6 }, { -0.8, 2.4, 0.8, 3.6 }, { -0.8, 3.6, 2.6, 5 }, { 1, 5, 2.6, 6.4 }, { -2.6, 6.4, 2.6, 8 }, { -2.6, 5, -1, 6.4 } } do
		s:span(q[1], y + q[2], -0.25, q[3], y + q[4], 0.35, colr, "Smooth", DECO)
	end
end

------------------------------------------------------------------ roofs
-- two slopes behind a front wall, the ridge runs away from the viewer
local function backRidge(s, o, h)
	for _, q in { -1, 1 } do s:wedge(q * o.w / 4, o.top, -o.d / 2 - 1, o.d - 2, h, o.w / 2, q * 90, o.roof, "RoofBig", BODY) end
end
-- three steps up, z = how thick this wall is. Returns the height of the top
local function steps(s, o, z)
	local y = o.top
	for i = 0, 2 do
		local x = o.w / 2 - i * 3
		s:span(-x, y, -z, x, y + 4, 0, o.wall, o.mat or "PlainBig", DECO)
		s:span(-x - 0.5, y + 3.75, -z - 0.25, x + 0.5, y + 4.5, z * 0.3, TRIM, "Smooth", DECO)
		y += 4
	end
	return y
end
-- pointed front wall with overhanging roof slabs and white edges
local function frontGable(s, o, h)
	local half, th = o.w / 2, 1
	local yTop, run = o.top + h + th / math.cos(math.atan2(h, half)) - 0.1, half + 1.5
	for _, q in { -1, 1 } do
		s:wedge(q * half / 2, o.top, -1.5, 2, h, half, q * 90, o.wall, o.mat or "PlainBig", DECO)
		s:slope(0, yTop, -o.d / 2 + 0.25, o.d + 0.5, run, h * run / half, th, q * 90, o.roof, "RoofBig", big())
		s:slope(0, yTop + 0.25, 1, 1, run + 0.25, h * (run + 0.25) / half, th + 0.75, q * 90, TRIM, "Smooth", deco())
	end
	s:box(0, yTop - 0.75, -o.d / 2 + 0.5, 1.5, 1, o.d + 1.5, TRIM, "Smooth", DECO)
end
-- ridge along the street, tiles towards the viewer
local function eaves(s, o, h)
	local half, th = o.d / 2, 1
	local yTop, run = o.top + h + th / math.cos(math.atan2(h, half)) - 0.1, half + 1.5
	for i, yaw in { 0, 180 } do
		s:wedge(0, o.top, i == 1 and -half / 2 or -half * 1.5, o.w, h, half, yaw, o.wall, o.mat or "PlainBig", DECO)
		s:slope(0, yTop, -half, o.w + 2, run, h * run / half, th, yaw, o.roof, "RoofBig", big())
	end
	s:box(0, yTop - 0.75, -half, o.w + 2.5, 1, 1.5, TRIM, "Smooth", DECO)
	return yTop
end
-- little roof window. The turned block on top makes a pointed roof out of one part
local function dormer(s, x, y, z, w, h, roof, glow)
	s:box(x, y, z - 3, w, h, 6, TRIM, "Smooth", DECO)
	s:box(x, y + 0.75, z, w - 1.5, h - 1.25, 0.5, glow and C.lamp or GLASS, glow and "Neon" or "Smooth", glow and GLOW or DECO)
	local k = (w + 1.4) / math.sqrt(2)
	s:part(CFrame.new(x, y + h, z - 3.25) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(k, k, 6), roof, "Smooth", DECO) -- its lower half hides in the box
end
-- pointed roof out of four corner pieces
local function spire(s, x, y, z, w, h, colr)
	for i = 0, 3 do
		local dx, dz = i < 2 and 1 or -1, (i == 0 or i == 3) and 1 or -1
		s:corner(x + dx * w / 4, y, z + dz * w / 4, w / 2, h, w / 2, i * 90, colr, "RoofBig", DECO)
	end
end

------------------------------------------------------------------ house types
local T = {}
Town.TYPES = T

-- tall and narrow with a stepped gable
function T.step(s, o)
	facade(s, o)
	backRidge(s, o, 11)
	local y = steps(s, o, 2)
	if o.clock then clock(s, 0, o.top + 5.75, 0.6, 6.5) else roundWindow(s, 0, o.top + 5.75, 0.9, 5, true) end
	s:box(0, y, -1, 2, 2, 2, TRIM, "Plain", DECO)
	chimney(s, (o.stack or 1) * (o.w / 2 - 4), o.top + 2, -9, 9)
	if o.hoist then -- beam with a crate on a rope, like in an old harbour town
		s:box(0, y - 2, 1.5, 1, 1, 6, C.woodDark, "Smooth", DECO)
		s:box(0, y - 10.5, 3.5, 0.3, 9, 0.3, C.cream, "Smooth", DECO)
		s:box(0, y - 13, 3.5, 3, 3, 3, C.woodLight, "Plain", DECO)
	end
end

-- round gable with two scrolls
function T.bell(s, o)
	facade(s, o)
	backRidge(s, o, 9)
	local w, y, n = o.w, o.top, o.w - 8
	s:span(-w / 2, y, -2, w / 2, y + 3, 0, o.wall, o.mat or "PlainBig", DECO)
	s:span(-w / 2 - 0.5, y + 2.75, -2.5, w / 2 + 0.5, y + 3.5, 0.6, TRIM, "Smooth", DECO)
	s:span(-n / 2 - 0.75, y + 3, -1.75, n / 2 + 0.75, y + 9, -0.5, TRIM, "Smooth", DECO)
	s:span(-n / 2, y + 3, -2, n / 2, y + 9, 0, o.wall, o.mat or "PlainBig", DECO)
	s:cylZ(0, y + 9, -1.25, n + 1.5, 1.5, TRIM, "Smooth", DECO)
	s:cylZ(0, y + 9, -1.2, n, 2, o.wall, o.mat or "PlainBig", DECO) -- a little behind the box, or their studs would flicker
	for _, q in { -1, 1 } do s:cylZ(q * (n / 2 + 1.5), y + 5, -1, 4, 1.25, TRIM, "Smooth", DECO) end
	if o.mark then question(s, y + 4.5, o.mark) else roundWindow(s, 0, y + 8.5, 0.3, 5, o.attic) end
	s:ball(0, y + 9 + n / 2 + 1.5, -1, 2, TRIM, "Smooth", DECO)
end

-- timber frame with a pointed roof, every floor a little wider than the one below
function T.timber(s, o)
	local w, y0 = o.w, o.y0
	o.d, o.top, o.doorZ = o.d or 16, y0 + 16, -2
	s:span(-w / 2 + 1, 0, -o.d, w / 2 - 1, y0, -2, o.low, o.mat or "PlainBig", BODY)
	s:span(-w / 2, y0, -o.d, w / 2, o.top, -1, o.wall, o.mat or "PlainBig", BODY)
	for _, y in { y0, y0 + 8, o.top } do s:span(-w / 2 - 0.5, y - 0.75, -2, w / 2 + 0.5, y + 0.75, 0.5, o.beam, "Smooth", DECO) end
	for _, x in { -w / 2 + 0.75, -5, 0, 5, w / 2 - 0.75 } do s:box(x, y0, -0.5, 1.5, 16, 1, o.beam, "Smooth", DECO) end
	for r = 0, 1 do
		local y, on = y0 + r * 8, o.glow == r + 1
		s:span(-4.5, y + 1.75, -1.5, 4.5, y + 6.25, -0.6, on and C.lamp or GLASS, on and "Neon" or "Smooth", on and GLOW or DECO)
		for _, q in { -1, 1 } do
			local a, z = r == 0 and w / 2 - 1.5 or 5.5, r == 0 and 5.5 or w / 2 - 1.5
			s:beam(Vector3.new(q * a, y + 0.5, -0.7), Vector3.new(q * z, y + 7.5, -0.7), 0.9, 1.25, o.beam, "Smooth", DECO)
		end
	end
	frontGable(s, o, o.h or 15)
	s:box(0, o.top, -0.4, 1.5, 12, 0.7, o.beam, "Smooth", DECO)
	s:box(0, o.top + 5, -0.4, w * 0.62, 1.25, 0.8, o.beam, "Smooth", DECO)
	s:box(0, o.top + 1.25, -0.6, 6, 3.5, 0.6, GLASS, "Smooth", DECO)
	flowers(s, 0, y0 + 7.5, 10, o.bloom)
	if o.door then for _, x in { -6.5, 6.5 } do groundWindow(s, x, 2.5, -2, 4, 5) end end
end

-- steep dark roof with round windows
function T.mansard(s, o)
	facade(s, o)
	local w, y, h = o.w, o.top, 9
	s:span(-w / 2 - 1, y, -o.d, w / 2 + 1, y + 1, 1, TRIM, "Plain", DECO)
	s:span(-w / 2, y + 1, -o.d, w / 2, y + 1 + h, -4, o.roof, "RoofBig", BODY)
	s:wedge(0, y + 1, -2.5, w, h, 3, 0, o.roof, "RoofBig", BODY)
	s:span(-w / 2 - 0.5, y + 1 + h, -o.d, w / 2 + 0.5, y + 2 + h, -3.5, TRIM, "Plain", DECO)
	for i, x in o.eyes do roundWindow(s, x, y + 5.5, -1.3, 5, i == o.eyeLit) end
	for _, q in o.stacks or { -1, 1 } do chimney(s, q * (w / 2 - 3), y + 2 + h, -8, 3) end
	if o.bay then bay(s, 0, o.y0 + 0.5, o.bay, o.roof, o.bayLit) end
end

-- broad house, tiles towards the street, dormers
function T.eaves(s, o)
	facade(s, o)
	o.ridge = eaves(s, o, o.h or 12)
	for i, x in o.dormers do dormer(s, x, o.top + 2, -0.75, 5, 5, o.roof, i == o.dormerLit) end
	chimney(s, o.stack or 8, o.top + 8, -10, 8)
end

-- house with a corner tower. o.side = 1 or -1
function T.tower(s, o)
	local q, W = o.side or 1, o.w
	local m = s:sub("Main", CFrame.new(-q * 4, 0, 0))
	o.w = W - 8
	facade(m, o)
	eaves(m, o, 10)
	local x, h = q * (W / 2 - 4), o.top + 12
	s:span(x - 4, 0, -7, x + 4, h, 1, o.wall, o.mat or "PlainBig", BODY)
	s:box(x, h - 8, -3, 9, 1, 9, TRIM, "Smooth", DECO)
	-- windows go right through the tower, so two blocks give four of them
	s:box(x, h - 6.5, -3, 5, 5.5, 8.5, TRIM, "Smooth", DECO)
	s:box(x, h - 6.5, -3, 8.5, 5.5, 5, TRIM, "Smooth", DECO)
	s:box(x, h - 6, -3, 3.5, 4.5, 9, C.lamp, "Neon", GLOW)
	s:box(x, h - 6, -3, 9, 4.5, 3.5, GLASS, "Smooth", DECO)
	s:box(x, h - 15.5, -3, 4.5, 6, 8.5, TRIM, "Smooth", DECO)
	s:box(x, h - 15, -3, 3, 5, 9, GLASS, "Smooth", DECO)
	s:box(x, h, -3, 10, 1, 10, TRIM, "Plain", DECO)
	spire(s, x, h + 1, -3, 10, 13, o.roof)
	o.w, o.tip = W, CFrame.new(x, h + 14, -3)
	-- somebody stands in the lit window: { x, y, width, height } from the window sill
	for _, p in o.guest or {} do s:box(x + p[1], h - 6 + p[2], 1.6, p[3], p[4], p[5] or 0.4, C.navy, "Smooth", DECO) end
end

-- flat roof with a garden or a water tank
function T.flat(s, o)
	facade(s, o)
	local w, y, cap = o.w, o.top, o.cap or TRIM
	s:span(-w / 2 - 1, y, -o.d, w / 2 + 1, y + 1, 1, cap, "Plain", DECO)
	s:span(-w / 2, y + 1, -2, w / 2, y + 3, 0, o.wall, o.mat or "PlainBig", DECO)
	s:span(-w / 2 - 0.5, y + 3, -2.5, w / 2 + 0.5, y + 3.75, 0.6, cap, "Smooth", DECO)
	if o.tank then
		local x = o.tank
		s:box(x, y + 1, -8, 6, 5, 6, C.navy, "Plain", DECO)
		s:cyl(x, y + 6, -8, 8, 7, C.woodLight, "Plain", BODY)
		s:cyl(x, y + 8.5, -8, 8.5, 0.75, C.navy, "Smooth", DECO)
		s:cyl(x, y + 13, -8, 9.5, 1, o.roof, "Plain", DECO)
		s:cyl(x, y + 14, -8, 6, 1.5, o.roof, "Plain", DECO)
		s:cyl(x, y + 15.5, -8, 2.5, 1, o.roof, "Smooth", DECO)
	end
	if o.parasol then
		local t = o.tree
		local p = t > 0 and t - 11 or t + 11
		s:span(-w / 2 + 1, y + 1, -5, w / 2 - 1, y + 5, -3, C.grassDark, "LeafBig", DECO)
		s:box(t, y + 1, -8, 1.5, 7, 1.5, C.wood, "Smooth", DECO)
		s:box(t, y + 7, -8, 6, 4, 6, C.grass, "LeafBig", BODY)
		s:box(t, y + 11, -8, 4, 2, 4, shade(C.grass, 1.2), "LeafBig", DECO)
		s:box(p, y + 1, -8, 0.5, 8, 0.5, TRIM, "Smooth", DECO)
		s:cyl(p, y + 7, -8, 9, 0.75, o.parasol, "Smooth", DECO)
		s:cyl(p, y + 7.75, -8, 5.5, 0.75, TRIM, "Smooth", DECO)
		s:cyl(p, y + 8.5, -8, 2.5, 0.75, o.parasol, "Smooth", DECO)
	end
end

-- only a painted front, one stud thick: even the chimney is flat. +X is the side that players see from the square
function T.fake(s, o)
	o.thin, o.d, o.body = true, 1.5, C.sand
	facade(s, o)
	local half, h, y = o.w / 2, 12, o.top
	for _, q in { -1, 1 } do
		s:wedge(q * half / 2, y, -0.5, 1, h, half, q * 90, o.wall, "PlainBig", DECO)
		s:slope(0, y + h + 1.2, -0.5, 1.75, half + 1, h * (half + 1) / half, 1.25, q * 90, TRIM, "Smooth", deco())
	end
	s:box(-5, y + 4, -0.5, 3, 7, 0.75, WALL.brick, "Plain", DECO)
	s:box(-5, y + 11, -0.5, 4, 1, 1.25, TRIM, "Smooth", DECO)
	roundWindow(s, 0, y + 4, 0.5, 5, true, 1)
	-- what holds it up: a post at the edge, two braces that meet on a leg far behind, a tie
	local x = half - 1.5
	s:box(x, 0, -2.25, 1.5, y + 0.5, 1.5, C.sand, "Plain", DECO)
	s:box(x, 0, -26, 1.5, y - 22, 1.5, C.sand, "Plain", DECO)
	s:beam(Vector3.new(x, y, -2), Vector3.new(x, y - 23, -26), 1.25, 1.5, C.sand, "Plain", big())
	s:beam(Vector3.new(1, y + 8, -1.5), Vector3.new(x - 0.5, y - 23, -26), 1.25, 1.5, C.sand, "Plain", big())
	s:span(x - 0.5, y - 10, -12, x + 0.5, y - 8.75, -2, C.wood, "Smooth", DECO)
	-- the sign hangs on a bar and points at the house
	y += 2.5
	s:span(-4, y - 1, -2.75, x + 16, y + 0.25, -0.75, C.wood, "Smooth", DECO)
	local sx, sy = half + 9.75, y - 0.5
	s:box(sx, sy - 3.5, -0.75, 10.5, 7, 0.6, C.cream, "Smooth", DECO)
	s:part(CFrame.new(sx - 5.25, sy, -0.8) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(4.95, 4.95, 0.6), C.cream, "Smooth", DECO)
	s:text(CFrame.new(sx - 0.25, sy, -0.4), 10.5, 6.6, "FAKE\nHOUSE", { color = C.fake, stroke = false, lines = 2, pps = 24, pad = 0.03, name = "FakeHouseSign" }) -- few pixels per stud, because scaled text stops growing at 100 pixels
end

------------------------------------------------------------------ small life
local function cat(s, cf, colr, belly) -- lies on a ridge and looks at the square
	local k = s:sub("Cat", cf)
	k:box(0, 0, 0, 4, 2, 2, colr, "Smooth", DECO)
	k:box(2.2, 1, 0.4, 2.4, 2.2, 2.2, colr, "Smooth", DECO)
	k:box(2.2, 1.2, 1.5, 1.2, 0.8, 0.5, belly, "Smooth", DECO)
	for _, x in { 1.4, 3 } do k:box(x, 3, 0.4, 0.75, 1, 0.75, colr, "Smooth", DECO) end
	k:part(CFrame.new(-2.3, -0.2, 1) * CFrame.Angles(math.rad(-24), 0, 0), Vector3.new(0.75, 3.4, 0.75), colr, "Smooth", DECO)
end
local function vane(s, cf) -- weather vane with a rooster
	local v = s:sub("Weather vane", cf)
	v:box(0, -1, 0, 0.5, 5.5, 0.5, C.navy, "Smooth", DECO)
	v:box(0, 2.5, 0, 6, 0.5, 0.5, C.navy, "Smooth", DECO)
	v:part(CFrame.new(3, 2.75, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.2, 1.2, 0.4), C.gold, "Smooth", DECO)
	v:box(0, 4.5, 0, 2.4, 1.6, 0.6, C.gold, "Smooth", DECO)
	v:box(1, 5.9, 0, 1, 1.4, 0.6, C.gold, "Smooth", DECO)
	v:box(-1.4, 5, 0, 0.8, 2, 0.6, C.curtain, "Smooth", DECO)
end
local function dish(s, cf) -- satellite dish made of blocks
	local d = s:sub("Dish", cf)
	d:box(0, -1, 0, 0.75, 5.25, 0.75, C.navy, "Smooth", DECO)
	local t = CFrame.new(0, 4.25, 0.6) * CFrame.Angles(math.rad(-20), math.rad(18), 0)
	d:part(t, Vector3.new(6, 4, 0.75), TRIM, "Smooth", DECO)
	d:part(t, Vector3.new(4, 6, 0.75), TRIM, "Smooth", DECO)
	d:part(t * CFrame.new(0, 0, 0.25), Vector3.new(3.5, 3.5, 0.75), C.stoneDark, "Smooth", DECO)
	d:part(t * CFrame.new(0, 0, 1.6), Vector3.new(0.75, 0.75, 2.4), C.curtain, "Smooth", DECO)
end
local function pigeons(s, cf, list) -- list = { {x, 1 or -1 = looks right or left}, .. }
	local b = s:sub("Pigeons", cf)
	for _, p in list do
		b:box(p[1], 0, 0, 2, 1.1, 1.2, C.stoneDark, "Smooth", DECO)
		b:box(p[1] + p[2] * 0.9, 0.7, 0, 1, 1.1, 1, shade(C.stoneDark, 0.72), "Smooth", DECO)
	end
end
local function kite(s, cf) -- got stuck on the edge of a roof, the tail hangs over the tiles
	local k = s:sub("Kite", cf)
	local turn = CFrame.Angles(0, 0, math.rad(55))
	k:part(turn, Vector3.new(3.6, 3.6, 0.4), C.yellow, "Smooth", DECO)
	k:part(CFrame.new(0, 0, 0.25) * turn, Vector3.new(1.8, 1.8, 0.4), C.pink, "Smooth", DECO)
	k:beam(Vector3.new(0.3, -2.2, 0), Vector3.new(-1.2, -8, 1.9), 0.25, 0.25, C.cream, "Smooth", DECO)
	k:box(-0.4, -5.4, 0.9, 1.8, 0.9, 0.5, C.pink, "Smooth", DECO)
	k:box(-1.2, -8.2, 1.9, 1.8, 0.9, 0.5, C.white, "Smooth", DECO)
end
local function laundry(b, p0, p1) -- washing between two houses. p0, p1 = ends of the line in world space, p0 is the northern one
	local l = b:sub("Laundry", Layout.at(p0.X, 0, 0, 90)) -- in here X runs north and Z looks at the square
	local inv = l.origin:Inverse()
	local a, z = inv * p0, inv * p1
	l:beam(a, z, 0.25, 0.25, C.cream, "Smooth", DECO)
	local function hang(k, w, h, colr, front)
		local q = a:Lerp(z, k)
		l:box(q.X, q.Y - h, front and 0.2 or 0, w, h + 0.1, 0.4, colr, "Smooth", DECO)
	end
	hang(0.2, 2, 3.4, C.curtain); hang(0.2, 3.4, 1.3, C.curtain, true) -- shirt
	hang(0.5, 1.7, 2.8, C.yellow)
	hang(0.79, 2, 3.6, C.white); hang(0.79, 3.4, 1.3, C.white, true)
end

------------------------------------------------------------------ who stands where. at = middle of the front along the row (z), north to south. back = steps back from the street
local W, R = WALL, ROOF
Town.WEST = {
	{ at = -121, type = "timber", w = 22, y0 = 14, wall = W.creamW, roof = R.brown, beam = TIMBER, low = W.peachW, bloom = C.pink, door = R.teal, glow = 2 },
	{ at = -86, type = "mansard", back = 2, w = 24, edge = 4, y0 = 12, rows = 4, cols = 3, wall = W.mint, roof = R.navy, eyes = { -7, 0, 7 }, eyeLit = 2, stacks = { -1 }, lit = { { 1, 4 } }, pigeons = { { -3, 1 }, { 1, -1 }, { 6, -1 } } },
	{ at = -53, type = "bell", w = 18, y0 = 16, rows = 2, cols = 2, win = 5, wall = W.peachW, roof = R.teal, door = R.brown, awn = R.teal, sign = "LEFT SHOES", shut = R.teal, attic = true, lit = { { 2, 2 } } },
	{ at = -21, type = "flat", back = 1, w = 22, y0 = 18, door = R.navy, awn = C.cream, sign = "OLD BOOKS", rows = 3, cols = 3, wall = W.brick, mat = "BrickBig", roof = R.brown, tank = 5, bloom = C.yellow, bloomRow = 3, lit = { { 1, 3 } } },
	{ at = 14, type = "tower", w = 24, y0 = 16, rows = 2, cols = 2, wall = W.sky, door = R.brown, awn = R.navy, doorX = -4, sign = "TEA ROOM", roof = R.navy, side = 1, vane = true, lit = { { 1, 2 } },
		guest = { { 0, 0, 2.8, 1.4 }, { 0, 1.4, 1.3, 1.2 }, { 0, 2.6, 2.6, 0.4, 0.6 }, { 0, 3, 1.6, 0.9 } } }, -- a stranger with a hat watches the market
	{ at = 51, type = "eaves", back = 2, w = 26, y0 = 18, rows = 2, cols = 4, bar = "h", wall = W.roseW, roof = R.brown, door = R.teal, awn = R.brown, sign = "BAKERY", dormers = { -6, 5 }, dormerLit = 2, bloom = C.yellow, bloomRow = 2, cat = true },
	{ at = 86, type = "step", w = 20, y0 = 22, rows = 3, cols = 3, wall = W.creamW, low = W.brick, lowMat = "BrickBig", roof = R.teal, clock = true, lit = { { 3, 3 } } },
	{ at = 119, type = "flat", back = 1, w = 22, y0 = 12, rows = 2, cols = 3, wall = W.lavender, tree = 5.5, parasol = C.orange, door = R.navy, awn = R.teal, lit = { { 2, 2 } } },
	{ at = 152, type = "fake", w = 20, edge = 3, y0 = 22, rows = 3, cols = 2, win = 5, wall = W.roseW, door = R.teal, lit = { { 1, 3 } } },
}
Town.EAST = {
	{ at = -120, type = "flat", w = 24, edge = 4, y0 = 14, rows = 3, cols = 3, wall = W.butter, tree = -6, parasol = C.pink, door = R.teal, awn = R.teal, lit = { { 2, 3 } } },
	{ at = -85, type = "tower", back = 1, w = 24, y0 = 16, rows = 2, cols = 2, wall = W.peach, roof = R.teal, side = -1, lit = { { 2, 2 } },
		guest = { { 0.3, 0, 1.9, 1.8 }, { 0.3, 1.8, 1.5, 1.1, 0.5 }, { -0.25, 2.9, 0.4, 0.6 }, { 0.85, 2.9, 0.4, 0.6 }, { -1.15, 0, 1, 0.4 } } }, -- a cat
	{ at = -49, type = "eaves", back = 2, w = 26, y0 = 22, rows = 2, cols = 4, wall = W.sky, roof = R.navy, door = R.brown, awn = C.cream, sign = "TOY DOCTOR", dormers = { -5, 6 }, dormerLit = 1, stack = -8, dish = true },
	{ at = -16, type = "step", w = 20, y0 = 20, door = R.teal, awn = R.teal, sign = "USED JOKES", rows = 3, cols = 3, wall = W.mint, mat = "BrickBig", roof = R.teal, hoist = true },
	{ at = 16, type = "timber", back = 1, w = 22, y0 = 18, door = R.navy, sign = "BARBER", wall = W.cream, roof = R.navy, beam = c(70, 96, 150), low = W.butter, bloom = C.yellow, glow = 2 },
	{ at = 50, type = "mansard", back = 2, w = 24, edge = 4, y0 = 20, door = R.teal, awn = R.teal, sign = "FLOWERS", rows = 3, cols = 3, wall = W.lavender, roof = R.teal, eyes = { -7, 7 }, eyeLit = 1, stacks = { 1 }, bay = 2, kite = true },
	{ at = 81, type = "bell", w = 18, y0 = 18, rows = 2, cols = 2, win = 5, wall = W.mint, low = W.cream, lowMat = "StoneBig", roof = R.brown, mark = C.navy, shut = R.brown, lit = { { 1, 2 } } },
	{ at = 112, type = "flat", back = 1, w = 22, y0 = 14, rows = 3, cols = 3, bar = "h", wall = W.rose, cap = R.navy, roof = R.navy, tank = -5, lit = { { 2, 3 } } },
	{ at = 147, type = "eaves", w = 26, y0 = 12, rows = 3, cols = 4, bar = "h", wall = W.butter, roof = R.teal, dormers = { 0 }, dormerLit = 1, door = R.teal, awn = R.teal, bloom = C.pink, bloomRow = 3 },
}
Town.NORTH = { -- between the trees of the landscape
	{ at = -96, z = -147, type = "eaves", w = 18, d = 14, y0 = 12, rows = 1, cols = 2, win = 5, wall = W.butter, roof = R.teal, dormers = { -4.5, 4.5 }, dormerLit = 1, stack = 5, door = R.brown, awn = R.brown, lit = { { 2, 1 } } },
	{ at = 97, z = -144, type = "timber", w = 22, d = 12, y0 = 10, h = 11, wall = W.cream, roof = R.brown, beam = R.teal, low = W.rose, bloom = C.yellow, glow = 1, door = R.navy },
}

local function place(b, list, name, cfOf)
	for i, h in list do
		local o = table.clone(h)
		o.low = o.low or shade(o.wall, 0.9)
		if o.sign then o.mat = o.mat == "BrickBig" and "Brick" or o.mat or "Plain" end -- stands behind a garden: seen from near by
		local s = b:sub(string.format("%s %d %s", name, i, o.type), cfOf(o))
		T[o.type](s, o)
		if o.door then door(s, (o.doorX or 0) + (o.awn and -4 or 0), o.doorZ or 0, o.door, o.awn) end
		if o.sign then shopSign(s, o.doorX or 0, 12, o.doorZ or 0, o.sign) end
		if o.bloomRow then flowers(s, 0, o.y0 + (o.bloomRow - 1) * FLOOR - 1.25, o.w - 5, o.bloom) end
		if o.cat then cat(b, s.origin * CFrame.new(-4, o.ridge, -8), C.orange, C.white) end
		if o.vane then vane(b, s.origin * o.tip) end
		if o.dish then dish(b, s.origin * CFrame.new(3, o.ridge, -8)) end
		if o.kite then kite(b, s.origin * CFrame.new(1.5, o.top + 11.5, -3.3)) end
		if o.pigeons then pigeons(b, s.origin * CFrame.new(0, o.top + 11, -4.25), o.pigeons) end
	end
end

function Town.build(parent)
	local b = Kit.new("Town", parent)
	local F = Layout.PLAY.x1 + 6 -- the fronts of both rows
	place(b, Town.WEST, "West", function(o) return Layout.at(-F - (o.back or 0), -0.5, o.at, 90) end)
	place(b, Town.EAST, "East", function(o) return Layout.at(F + (o.back or 0), -0.5, o.at, -90) end)
	place(b, Town.NORTH, "North", function(o) return Layout.at(o.at, -0.5, o.z, 0) end)
	laundry(b, Vector3.new(-F - 2, 31, 95.8), Vector3.new(-F - 2, 30.4, 108.2))

	-- a tree in every gap between two houses
	for s, list in { [-1] = Town.WEST, [1] = Town.EAST } do
		for i = 2, #list do
			local p, q = list[i - 1], list[i]
			if q.type ~= "fake" then
				local z = (p.at + p.w / 2 + q.at - q.w / 2) / 2
				if i % 3 == 0 then b:pine(s * (F + 7), -0.5, z, 5, C.grassDark, C.grass)
				else b:tree(s * (F + 7), -0.5, z, i % 3 == 1 and 2 or 1.75, shade(C.grass, 0.94), shade(C.grass, 1.1), i) end
			end
		end
	end

	-- hedge between the paving and the houses, so nobody sees bare lawn. Flowers sit where players can see them through the gaps
	local bloom = { [-1] = { -122, -110, -97, 104, 113, 121 }, [1] = { -106, -97, 103, 121 } }
	local X = Layout.PLAY.x1 + 0.5
	for s, spots in bloom do
		local h = b:sub("Hedge")
		for i = 0, 3 do
			local z, odd = Layout.PLAY.z0 + i * 74, i % 2 == 1
			h:span(s * X, odd and -0.5 or -1, z, s * (X + 4), odd and 3.5 or 3, z + 74, odd and shade(C.grassDark, 1.08) or C.grassDark, "LeafBig", DECO)
		end
		for i, z in spots do for k = -1, 1 do -- three blossoms per place
			h:bloom(CFrame.new(s * X, 1.1 + (k + i) % 2 * 0.9 + i % 3 * 0.15, z + k * 1.7) * CFrame.Angles(0, 0, s * math.pi / 2), ({ C.pink, C.yellow, C.white })[(i + (k == 0 and 1 or 0)) % 3 + 1], 1.1)
		end end
	end
	return b
end

return Town
