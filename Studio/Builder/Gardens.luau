--[[
	REAL OR FAKE - six little gardens in the wide gaps between the shops. Everybody can walk in and sit down.
	THE JOKE: in every garden something is not what it seems.
	Gardens.build(parent)               all six, at the ends of the three crossings (Layout.CROSS)
	Gardens.THEMES.<name>(b)            what stands in one garden
	LOCAL SPACE: x = along the street, +z = towards the street, the garden wall stands at z = -12.5.
	26 wide between the walls of the shops, 22 between their floors. The path in the middle (x -4..4, z 0..12) stays free.
	Marker: GardenSpot (attribute Garden = name of the theme)
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local Landmark = require(script.Parent.Landmark)
local C, shade = Kit.C, Kit.shade
local Gardens = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local HARD = { solid = true }
local V, CF = Vector3.new, CFrame.new
local function ry(d) return CFrame.Angles(0, math.rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, math.rad(d)) end
local TOP = 0.35 -- height of the lawn

------------------------------------------------------------------ plants in white pots, one on each side of the entrance
local PLANT = {
	function(g) -- a round bush
		g:box(0, 2.3, 0, 4, 2, 4, C.grassDark, "Leaf", HARD)
		g:box(0, 4.3, 0, 3, 1, 3, C.grass, "Leaf", SOFT)
		for i, q in { { 1.6, 3.4, 1.9 }, { -1.3, 3.8, 1.9 }, { 1.9, 3.9, -0.9 }, { -1.9, 3, 0.6 }, { 0.6, 5.1, 0.7 } } do g:box(q[1], q[2], q[3], 0.7, 0.7, 0.7, i % 2 == 0 and C.white or C.pink, "Smooth", DECO) end
	end,
	function(g) -- a small round tree
		g:box(0, 2.3, 0, 1, 2.7, 1, C.wood, "Plain", HARD)
		g:box(0, 4.6, 0, 4, 3, 4, C.grass, "Leaf", HARD)
		g:box(0, 5.1, 0, 5, 2, 3, shade(C.grass, 0.93), "Leaf", SOFT)
		g:box(0, 5.1, 0, 3, 2, 5, shade(C.grass, 0.93), "Leaf", SOFT)
		g:box(0, 7.6, 0, 2, 1, 2, shade(C.grass, 1.18), "Leaf", SOFT)
	end,
	function(g) -- a tower of flower pots
		g:box(0, 2.3, 0, 2.6, 0.5, 2.6, C.grassDark, "Leaf", DECO)
		g:box(0, 2.3, 0, 1.6, 2, 1.6, C.white, "Smooth", HARD)
		g:box(0, 4.1, 0, 2.2, 0.4, 2.2, C.gold, "Smooth", DECO)
		g:box(0, 4.3, 0, 1.8, 0.4, 1.8, C.grassDark, "Leaf", DECO)
		for i, q in { { 1, 1 }, { -1, 1 }, { 1, -1 }, { -1, -1 } } do
			g:flower(q[1] * 1.15, 2.6, q[2] * 1.15, 0.5 + i % 2 * 0.35, ({ C.pink, C.yellow, C.white, C.orange })[i])
			g:flower(q[1] * 0.55, 4.5, q[2] * 0.55, 0.4 + i % 2 * 0.5, ({ C.white, C.pink, C.orange, C.yellow })[i])
		end
	end,
}
local function pot(b, x, z, kind)
	local g = b:sub("Pot", CF(x, 0, z))
	g:box(0, 0, 0, 3, 2, 3, C.white, "Plain", HARD)
	g:box(0, 2, 0, 3.4, 0.5, 3.4, C.gold, "Smooth", DECO)
	PLANT[kind](g:sub("Plant"))
end

------------------------------------------------------------------ small signs
local function sign(b, cf, w, h, str, lines, up) -- up = height of the posts
	local s = b:sub("Sign", cf)
	up = up or 1.3
	for _, x in { -w / 2 + 0.7, w / 2 - 0.7 } do s:box(x, 0, 0, 0.5, up + 0.3, 0.5, C.woodDark, "Smooth", DECO) end
	s:box(0, up, 0, w, h, 0.5, C.woodDark, "Smooth", HARD)
	s:box(0, up + 0.2, 0.1, w - 0.4, h - 0.4, 0.5, C.cream, "Smooth", DECO)
	s:text(CF(0, up + h / 2, 0.37), w - 0.6, h - 0.5, str, { color = C.ink, stroke = false, lines = lines, pad = 0.03 })
	return s
end
local function tag(b, cf, str, k) -- a yellow price tag on a string. Only a joke, so no "PriceTag" tag
	k = k or 1
	local t = b:sub("Joke tag", cf)
	t:box(0, -2.1 * k, 0, 3 * k, 1.7 * k, 0.16, C.yellow, "Smooth", DECO)
	t:text(CF(0, -1.25 * k, 0.12), 2.8 * k, 1.5 * k, str, { color = C.ink, stroke = false, pad = 0.03 })
	t:box(0, -0.45 * k, 0, 0.14, 0.9 * k, 0.1, C.ink, "Smooth", DECO)
end

------------------------------------------------------------------ what every garden has: lawn, kerb, path, wall, hedges, bench, lantern
local function plot(b, n, o)
	local g = b:sub("Plot")
	g:span(-10, -0.5, -11.5, 10, TOP, 11, C.grass, "Tile", { solid = true, shadow = false })
	for _, s in { -1, 1 } do
		g:span(s * 10, -0.5, -11.5, s * 11, 0.6, 12, C.white, "Smooth", { solid = true, shadow = false })
		g:span(s * 4, -0.5, 11, s * 10, 0.6, 12, C.white, "Smooth", { solid = true, shadow = false })
		-- low hedges along the shop walls. The front half stays open to the porches
		g:span(s * 8, 0, -11, s * 10, 3, -2, C.grassDark, "Leaf", HARD)
		g:span(s * 8.5, 3, -10, s * 9.5, 3.5, -3, shade(C.grassDark, 1.16), "Leaf", DECO)
		pot(b, s * 8, 9, (n + (s > 0 and 1 or 0)) % 3 + 1)
	end
	g:span(-4, -0.5, 0, 4, 0.45, 12, C.stone, "Stone", { solid = true, shadow = false })
	-- the wall at the back
	local w = b:sub("Garden wall", CF(0, 0, -12.5))
	w:box(0, -0.5, 0, 26, 1.5, 2.5, C.stoneDark, "Stone", HARD)
	w:box(0, 1, 0, 26, 4, 1.5, o.wall, "Brick", HARD)
	w:box(0, 5, 0, 26, 0.75, 2.5, C.white, "Smooth", SOFT)
	for _, x in { -12, 0, 12 } do
		w:box(x, 0, 0, 2, 7, 2, x == 0 and o.main or C.white, "Plain", HARD)
		w:box(x, 7, 0, 2.6, 0.6, 2.6, C.gold, "Smooth", SOFT)
		if x == 0 then w:ball(0, 8.3, 0, 1.6, C.white, "Smooth", DECO) end
	end
	-- green that hangs over it: { x, y, width, height }
	for i, q in { { -8.5, 3, 4, 3 }, { -5.5, 4, 3, 2 }, { 4.5, 4, 4, 2 }, { 7.5, 2, 3, 4 } } do
		local x = n % 2 == 0 and -q[1] or q[1]
		w:box(x, q[2], 0.3, q[3], q[4], 3, i % 2 == 0 and C.grass or C.grassDark, "Leaf", SOFT)
		w:box(x + 0.7, q[2] + 0.5, 1.9, 0.8, 0.8, 0.5, i % 2 == 0 and C.white or o.main, "Smooth", DECO)
	end
	-- a bench on one side and a lantern on the other
	local q = o.flip and 1 or -1
	b:bench(q * 7.4, TOP, 2.6, -q * 90, o.main)
	b:lamp(-q * 7.6, TOP, 2.6, { h = 6, light = true, range = 19 })
	b:marker("GardenSpot", 0, 0.5, 5, 180, { Garden = o.name })
end

------------------------------------------------------------------ the themes
local T = {}
Gardens.THEMES = T

-- 1: two trees. One of them is a painted board
local CROWN = { { 0, 4, 6, 4, 1 }, { 0, 5, 7, 2, 0.93 }, { -0.5, 8, 4, 2, 1.18 }, { 2.5, 7, 2, 2, 1.1 }, { -2.5, 3.5, 2, 2, 1.08 } } -- x, y, width, height, tone
function T.trees(b)
	local r = b:sub("Real tree", CF(-4.4, TOP, -6.6))
	r:box(0, 0, 0, 2, 5, 2, C.wood, "Plain", HARD)
	r:box(0, 0, 0, 3, 1, 3, C.woodDark, "Plain", SOFT)
	for i, q in CROWN do r:box(q[1], q[2], i > 3 and (i - 4) * 4 - 2 or 0, q[3], q[4], i == 2 and 4 or q[3], shade(C.grass, q[5]), "Leaf", SOFT) end
	r:box(0, 5, 0, 4, 2, 7, shade(C.grass, 0.93), "Leaf", SOFT)
	local f = b:sub("Painted tree", CF(4.4, TOP, -6) * ry(-8))
	f:box(0, 0, 0, 2, 5, 0.5, C.wood, "Plain", HARD)
	f:box(0, 0, 0, 3, 1, 0.7, C.woodDark, "Plain", SOFT)
	for i, q in CROWN do f:box(q[1], q[2], i * 0.05, q[3], q[4], 0.5, shade(C.grass, q[5]), "Leaf", { solid = i == 1 }) end
	-- what holds it up
	f:box(0, 0, -1.6, 4.4, 0.5, 3.2, C.woodLight, "Smooth", SOFT)
	f:beam(V(0, 0.4, -2.9), V(0, 5.6, -0.3), 0.7, 0.7, C.woodLight, "Smooth", SOFT)
	tag(f, CF(1.9, 4.5, 0.62) * rz(-7), "TREE $9")
	sign(b, CF(0, TOP, -2.4), 5, 2.5, "ONE OF THEM\nIS REAL", 2)
end

-- 2: a duck pond. One duck is made of rubber
local function duck(b, cf, col, wing)
	local d = b:sub("Duck", cf)
	d:box(0, 0, 0, 1.5, 1, 2.2, col, "Smooth", DECO)
	d:box(0, 0.4, -1.2, 0.9, 0.7, 0.7, wing, "Smooth", DECO)
	for _, x in { -0.8, 0.8 } do d:box(x, 0.3, -0.1, 0.25, 0.6, 1.4, wing, "Smooth", DECO) end
	d:box(0, 0.9, 0.8, 0.9, 1.3, 0.9, wing == C.white and col or C.realDark, "Smooth", DECO)
	d:box(0, 1.35, 1.45, 0.6, 0.3, 0.6, C.orange, "Smooth", DECO)
	for _, x in { -0.47, 0.47 } do d:box(x, 1.6, 1, 0.06, 0.25, 0.25, C.ink, "Smooth", DECO) end
end
function T.pond(b)
	local p = b:sub("Pond", CF(0, 0, -5.4))
	p:cyl(0, -0.4, 0, 11.4, 0.95, C.water, "Plain", { solid = true, shadow = false })
	p:cyl(0, -0.4, 0, 7, 0.98, shade(C.water, 1.18), "Plain", DECO)
	Landmark.ring(p, 5.5, -0.2, 1.3, 1.4, 12, { C.stone, C.stoneDark }, "Plain", { solid = true, shadow = false })
	for i, q in { { -3, 2.4, 2.2 }, { 3.2, -2, 2.6 }, { 2.4, 2.9, 1.6 } } do
		p:cyl(q[1], 0.5, q[2], q[3], 0.2, C.grassDark, "Smooth", DECO)
		if i < 3 then p:box(q[1], 0.7, q[2], 0.8, 0.6, 0.8, i == 1 and C.pink or C.white, "Smooth", DECO) end
	end
	duck(p, CF(-2.2, 0.45, -0.8) * ry(40), Color3.fromRGB(190, 150, 116), Color3.fromRGB(142, 104, 82))
	duck(p, CF(2.4, 0.45, 0.6) * ry(-60), Color3.fromRGB(176, 180, 200), Color3.fromRGB(120, 124, 156))
	-- the third one squeaks
	local Goods = script.Parent:FindFirstChild("Goods") and require(script.Parent.Goods)
	if Goods and Goods.duck then Goods.duck(p, CF(0.2, 0.4, -2.6) * ry(12), 0.32, { low = true }) end
	for _, q in { { -6.8, -3.4, 5 }, { -6.2, -4.4, 3.8 }, { 6.6, -3.8, 4.6 } } do -- reeds
		p:box(q[1], 0, q[2], 0.35, q[3], 0.35, C.grassDark, "Smooth", DECO)
		p:box(q[1], q[3] - 1, q[2], 0.8, 1.8, 0.8, C.woodDark, "Smooth", DECO)
	end
	sign(b, CF(0, TOP, -10.9), 6.4, 2.6, "REAL DUCKS\nONLY!", 2, 6.4)
end

-- 3: the statue has gone for lunch
function T.statue(b)
	local s = b:sub("Pedestal", CF(0, TOP, -6))
	s:box(0, 0, 0, 7, 1, 7, C.stoneDark, "Stone", HARD)
	s:box(0, 1, 0, 5, 3, 5, C.stone, "Plain", HARD)
	s:box(0, 4, 0, 6, 0.75, 6, C.white, "Smooth", HARD)
	s:box(0, 1.5, 2.55, 4.2, 1.7, 0.3, C.goldDark, "Smooth", DECO)
	s:text(CF(0, 2.35, 2.74), 4, 1.5, "OUR HONEST\nFOUNDER", { color = C.cream, stroke = false, lines = 2, pad = 0.03 })
	local stone = shade(C.stone, 0.96)
	for i, q in { { -0.5, -1.5, -78 }, { -0.9, 0.8, -66 } } do -- only the boots are left, big and empty. They point to the steps on the lawn
		local k = s:sub("Boot", CF(q[1], 4.75, q[2]) * ry(q[3]))
		k:box(0, 0, 0.4, 1.7, 0.4, 3.4, C.stoneDark, "Smooth", DECO)
		k:box(0, 0.4, 0.4, 1.5, 1, 3.2, stone, "Smooth", SOFT)
		k:box(0, 1.4, -0.45, 1.5, 2, 1.5, stone, "Smooth", SOFT)
		for j = 0, 2 do k:box(0, 1.3 + j * 0.65, 0.35 - (j > 0 and 0.03 or 0), 1.1, 0.24, 0.2, C.white, "Smooth", DECO) end
		k:box(0, 3.4, -0.45, 1.8, 0.5, 1.8, C.stoneDark, "Smooth", DECO)
		k:box(0, 3.8, -0.45, 1.2, 0.14, 1.2, C.ink, "Smooth", DECO)
	end
	local n = s:sub("Note", CF(1.95, 4.75, 1.7) * ry(-6)) -- a sign on a stick, beside the boots
	n:box(0, 0, 0, 0.35, 1.6, 0.35, C.woodDark, "Smooth", DECO)
	n:part(CF(0, 2.4, 0.1) * rz(-5), V(3.4, 2.2, 0.2), C.white, "Smooth", DECO)
	n:text(CF(0, 2.4, 0.24) * rz(-5), 3.2, 2, "BACK IN\n5 MINUTES", { color = C.fake, stroke = false, lines = 2, pad = 0.03 })
	-- dusty steps lead away over the lawn
	for i = 0, 4 do for _, q in { -1, 1 } do
		if (i + (q > 0 and 1 or 0)) % 2 == 0 then b:part(CF(-4.6 - i * 0.2 + q * 0.6, TOP + 0.03, -3 + i * 2.2) * ry(6), V(0.9, 0.08, 1.7), C.stone, "Smooth", DECO) end
	end end
	for i, x in { -4.6, 4.6 } do for k = 0, 2 do b:flower(x + (k - 1) * 1.1, TOP, -9.4 + (k % 2) * 0.8, 1 + k % 2 * 0.6, ({ C.yellow, C.pink, C.white })[(i + k) % 3 + 1]) end end
end

-- 4: a giant flower with a price tag
function T.flower(b)
	local s = b:sub("Giant flower", CF(0, TOP, -6.6))
	local STEM = shade(C.grassDark, 0.95)
	s:cyl(0, 0, 0, 5, 0.8, C.dirt, "Plain", { solid = true, shadow = false })
	s:box(0, 0.5, 0, 1, 7, 1, STEM, "Plain", HARD)
	for _, q in { { 1, 2.4, 26 }, { -1, 3.8, -26 } } do s:part(CF(q[1] * 1.7, q[2], 0.1) * rz(q[3]), V(3, 1, 0.8), C.grass, "Leaf", SOFT) end
	local h = s:sub("Head", CF(0, 9.2, 0.2) * CFrame.Angles(math.rad(-10), 0, 0))
	h:arc(0, 0, -0.1, 3.1, 0, 360, 12, 2.6, 0.7, { C.yellow, C.orange }, "Plain", SOFT)
	h:cylZ(0, 0, 0.2, 4.6, 1.2, C.woodDark, "Plain", SOFT)
	h:cylZ(0, 0, 0.35, 3.8, 1.2, C.wood, "Smooth", DECO)
	for _, x in { -0.8, 0.8 } do h:box(x, 0.1, 0.98, 0.5, 0.9, 0.16, C.ink, "Smooth", DECO); h:box(x + 0.12, 0.6, 1.06, 0.18, 0.25, 0.08, C.white, "Smooth", DECO) end
	for _, q in { { -0.55, -0.72, -28 }, { 0, -0.88, 0 }, { 0.55, -0.72, 28 } } do h:part(CF(q[1], q[2], 0.99) * rz(q[3]), V(0.7, 0.22, 0.14), C.ink, "Smooth", DECO) end
	tag(s, CF(2.5, 4.7, 1.1) * rz(-8), "PLASTIC $7", 1.15)
	-- somebody waters it every day
	local w = b:sub("Watering can", CF(4.4, TOP, -3.4) * ry(-52))
	w:box(0, 0, 0, 2.2, 2.2, 2.2, C.teal, "Plain", HARD)
	w:box(0, 2.2, 0, 1.8, 0.3, 1.8, shade(C.teal, 0.7), "Smooth", DECO)
	w:beam(V(1, 0.7, 0), V(2.7, 2.5, 0), 0.5, 0.5, C.teal, "Smooth", DECO)
	w:part(CF(2.8, 2.6, 0) * rz(45), V(0.5, 1.2, 1.2), C.gold, "Smooth", DECO)
	w:beam(V(-1, 0.6, 0), V(-1.9, 1.6, 0), 0.4, 0.4, C.gold, "Smooth", DECO)
	w:beam(V(-1.9, 1.5, 0), V(-0.8, 2.7, 0), 0.4, 0.4, C.gold, "Smooth", DECO)
	for i, q in { { -5.6, -7.6 }, { -4.6, -8.8 }, { -5.9, -9.2 }, { 5.2, -8.4 }, { 6.2, -7.4 }, { 5.8, -9.4 } } do b:flower(q[1], TOP, q[2], 0.9 + i % 3 * 0.4, ({ C.pink, C.white, C.yellow })[i % 3 + 1]) end
	sign(b, CF(-4.6, TOP, -3) * ry(14), 6, 2.5, "PLASTIC. BUT\nIT LIKES WATER", 2)
end

-- 5: the lawn comes from a roll
function T.roll(b)
	local G2 = shade(C.grass, 1.14)
	local s = b:sub("Rolled lawn", CF(0.6, TOP, -6))
	s:box(0.5, -0.1, 0, 13, 0.16, 9, C.dirt, "Plain", DECO)
	s:box(-2.5, 0, 0, 7, 0.35, 8, G2, "Tile", { solid = true, shadow = false })
	local function roll(x, y, z, d, len)
		s:cylZ(x, y + d / 2, z, d, len, C.dirt, "Plain", HARD)
		for _, q in { { 1.02, G2, -0.05 }, { 0.8, C.dirt, 0.04 }, { 0.62, G2, 0.08 }, { 0.42, C.dirt, 0.12 }, { 0.24, G2, 0.16 } } do s:cylZ(x, y + d / 2, z, d * q[1], len + q[3], q[2], "Smooth", DECO) end
	end
	roll(2.2, 0, 0, 2.6, 8)
	roll(6, 0, -1.4, 2, 5)
	roll(6.3, 1.9, -1.4, 1.7, 5)
	s:box(6, 0, 0.4, 0.3, 4, 0.3, C.gold, "Smooth", DECO)
	tag(s, CF(6.1, 3.7, 1.3) * rz(6), "LAWN $5", 1.15)
	-- a rubber hammer and two pegs: it is nailed down
	for _, z in { -3.2, 3.2 } do s:box(-5.4, 0.2, z, 0.6, 0.8, 0.6, C.fake, "Smooth", DECO) end
	sign(b, CF(-4.6, TOP, -1) * ry(12), 6, 2.5, "REAL GRASS.\nPLEASE UNROLL", 2)
end

-- 6: a slice is missing from the rock
function T.cake(b)
	local SPONGE, CREAM, JAM = Color3.fromRGB(255, 206, 122), C.white, Color3.fromRGB(240, 84, 118)
	local s = b:sub("Cake rock", CF(-0.6, TOP, -6.4) * ry(-14))
	-- the rock: two blocks, the front right corner is cut out
	s:span(-5, 0, -3, 0, 5, 3, C.stone, "Stone", HARD)
	s:span(0, 0, -3, 5, 5, 0, C.stone, "Stone", HARD)
	s:span(-6, 0, -2, -5, 3, 2, C.stoneDark, "Stone", HARD)
	s:span(5, 0, -2.5, 6, 2.5, -0.5, C.stoneDark, "Stone", HARD)
	s:span(-4, 5, -2, -0.5, 6, 2, shade(C.stone, 1.12), "Plain", SOFT)
	s:span(-0.5, 5, -2.5, 4, 6, -0.75, shade(C.stone, 1.12), "Plain", SOFT)
	s:box(-3.4, 6, -0.6, 2.4, 0.5, 2, C.grassDark, "Leaf", DECO)
	-- the layers inside
	for i, q in { { 0.3, 1.2, SPONGE }, { 1.2, 1.6, CREAM }, { 1.6, 2.6, SPONGE }, { 2.6, 3, JAM }, { 3, 4, SPONGE }, { 4, 4.7, CREAM } } do
		s:span(-0.05, q[1], 0, 0.12 + i % 2 * 0.04, q[2], 2.75, q[3], "Smooth", DECO)
		s:span(0, q[1], -0.05, 4.75, q[2], 0.12 + i % 2 * 0.04, q[3], "Smooth", DECO)
	end
	-- the slice stands on a tree stump, with a fork
	local t = b:sub("Slice", CF(4.6, TOP, -1.6) * ry(-20))
	t:cyl(0, 0, 0, 3.4, 1.8, C.wood, "Plain", HARD)
	t:cyl(0, 1.8, 0, 3.6, 0.2, C.white, "Smooth", DECO)
	for i, q in { { 0, 0.5, SPONGE }, { 0.5, 0.7, CREAM }, { 0.7, 1.2, SPONGE }, { 1.2, 1.4, JAM }, { 1.4, 1.9, SPONGE }, { 1.9, 2.4, C.stone } } do t:span(-0.9, 2 + q[1], -0.8, 0.9, 2 + q[2], 0.8 + i % 2 * 0.03, q[3], "Smooth", DECO) end
	t:box(1.35, 2, 0.1, 0.25, 0.12, 2, C.stoneDark, "Smooth", DECO)
	t:box(1.35, 2, 1.2, 0.7, 0.12, 0.6, C.stoneDark, "Smooth", DECO)
	sign(b, CF(-4.7, TOP, -0.6) * ry(16), 6, 2.5, "PLEASE DO NOT\nEAT THE ROCKS", 2)
end

-- who stands where: side, crossing (1 = next to the arrival), theme, colour of the middle post and the bench, colour of the wall
Gardens.LIST = {
	{ -1, 1, "trees", C.orange, C.cream }, { -1, 2, "pond", C.teal, C.cream }, { -1, 3, "statue", C.purple, C.cream },
	{ 1, 1, "flower", C.pink, C.cream }, { 1, 2, "roll", C.yellow, C.cream }, { 1, 3, "cake", C.green, C.cream },
}
function Gardens.build(parent)
	for n, q in Gardens.LIST do
		local b = Kit.new("Garden " .. n .. " " .. q[3], parent, Layout.at(q[1] * Layout.SHOP_X, 0, Layout.CROSS[q[2]], -q[1] * 90))
		plot(b, n, { name = q[3], main = q[4], wall = q[5], flip = q[1] > 0 })
		T[q[3]](b)
	end
end

return Gardens
