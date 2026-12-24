--[[
	REAL OR FAKE - ground: lawn, square, streets, crossings, auction yard floor, arrival terrace with stairs
	Ground.build(parent)
	Heights: lawn top -0.5 | square 0 | paths 0.1 | white edges 0.2-0.25 | borders 0.5 | terrace 4
	Stone slabs are 4 x 4: paths are 4, 8, 12 ... wide, so no slab is cut.
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local C, shade = Kit.C, Kit.shade
local Ground = {}
local FLAT = { solid = true, shadow = false }
local DECO = { solid = false, shadow = false }

function Ground.build(parent)
	local b = Kit.new("Ground", parent)
	local T, P, K, X, S = Layout.TERRACE, Layout.PLAY, Layout.KERB, Layout.SHOP_X, Layout.STAGE.Z

	-------------------------------------------------------------- lawn, in large pieces
	local g = b:sub("Lawn")
	local W = 320
	for _, x in { -W / 2, W / 2 } do for _, z in { -W / 2, W / 2 } do g:box(x, -4.5, z, W, 4, W, C.grass, "TileBig", FLAT) end end

	-------------------------------------------------------------- the square
	local q = b:sub("Square")
	-- main floor in pieces of 72, so it streams and lights well. The last strip lies under the gate
	local zs = { P.z0, P.z0 + 72, P.z0 + 144, P.z0 + 216, P.z0 + 288, P.z0 + 296 }
	for i = 1, #zs - 1 do for _, s in { -1, 1 } do q:span(s * 56, -1, zs[i], 0, 0, zs[i + 1], C.plaza, "Plaza", FLAT) end end
	-- the crossings, from kerb to kerb, with white edges like the main path. They begin at the main path, or at the ring round the fountain (54 wide)
	for _, z in Layout.CROSS do for _, s in { -1, 1 } do
		local d = z - Layout.LANDMARK.Z
		local round = math.abs(d) < 27
		q:span(s * K, -0.5, z - 4, s * (round and 22 or 12), 0.1, z + 4, C.stone, "Stone", FLAT)
		for _, e in { -4.5, 4.5 } do
			local from = round and math.sqrt(27 * 27 - (math.abs(d + e) - 0.5) ^ 2) - 0.2 or 12.5
			q:span(s * from, -0.5, z + e - 0.5, s * (K - 0.5), 0.22, z + e + 0.5, C.white, "Smooth", DECO)
		end
	end end
	for _, s in { -1, 1 } do
		-- the paved street in front of the shops, and the plots under them. Both end where the cliffs and the pond begin
		for _, zz in { { P.z0 - 4, P.z0 + 140 }, { P.z0 + 140, P.z1 + 2 } } do
			q:span(s * (X - 12), -1, zz[1], s * K, 0.1, zz[2], C.stone, "Stone", FLAT)
			q:span(s * (X + 20), -1, zz[1], s * (X - 12), 0, zz[2], C.plaza, "Plaza", FLAT)
		end
		q:span(s * (X + 21), -1, P.z0, s * (X + 20), 0.5, P.z1 + 2, C.stoneDark, "Plain", DECO)
		-- a bright kerb from the stage wings to the south wall, open at the crossings and before the side stairs
		local from = S - 1
		local gaps = { { T.side[1], T.side[2] } }
		for _, z in Layout.CROSS do table.insert(gaps, { z - 4, z + 4 }) end
		for i = #gaps, 1, -1 do -- from north to south
			local g = gaps[i]
			q:span(s * (K + 0.5), -1, from, s * (K - 0.5), 0.25, g[1], C.white, "Smooth", DECO)
			from = g[2]
		end
		q:span(s * (K + 0.5), -1, from, s * (K - 0.5), 0.25, P.z1, C.white, "Smooth", DECO)
		q:span(s * K, -0.5, T.side[1], s * (T.x - 2), 0.1, T.side[2], C.stone, "Stone", FLAT) -- from the side stairs to the street
		-- and an edge where sand touches the street, north and south of the shops
		for _, zz in { { P.z0 + 0.75, -87 }, { 99, P.z1 } } do q:span(s * (X - 11.5), -1, zz[1], s * (X - 12.5), 0.2, zz[2], C.white, "Smooth", DECO) end
	end
	-- foundation under the stage and its tower
	q:span(-54, -1, S - 24, 54, 0, S - 16, C.stone, "Stone", FLAT)
	q:span(-34, -1, S - 44, 34, 0, S - 24, C.stone, "Stone", FLAT)
	-- wide path from the arrival to the auction, with white edges that stop at the crossings
	q:span(-12, -0.5, 42, 12, 0.12, T.z0 - 8, C.stone, "Stone", FLAT)
	q:span(-12, -0.5, -52, 12, 0.12, 0, C.stone, "Stone", FLAT)
	for _, s in { -1, 1 } do for _, zz in { { 42, 54 }, { 62, T.z0 - 8 }, { -42, 0 } } do q:span(s * 12.5, -0.5, zz[1], s * 11.5, 0.2, zz[2], C.white, "Smooth", DECO) end end
	-- rings under the fountain
	local L = Layout.LANDMARK.Position
	q:cyl(L.X, -0.7, L.Z, 54, 0.87, C.white, "Smooth", DECO)
	q:cyl(L.X, -0.7, L.Z, 52, 0.92, C.stone, "Stone", DECO)
	q:cyl(L.X, -0.7, L.Z, 41, 0.97, C.white, "Smooth", DECO)
	q:cyl(L.X, -0.7, L.Z, 40, 1.02, C.plaza, "Plaza", DECO)
	-- the round floor of the auction yard. Its back half disappears under the stage
	local Y = Layout.YARD.floor
	q:cyl(0, -0.7, S + Y.z, Y.r * 2, 0.83, C.white, "Smooth", DECO)
	q:cyl(0, -0.7, S + Y.z, Y.r * 2 - 2, 0.87, C.stone, "Stone", DECO)
	q:cyl(0, -0.7, S + Y.z, 78, 0.91, C.royal, "Smooth", DECO)
	q:cyl(0, -0.7, S + Y.z, 76, 0.95, C.plaza, "Plaza", DECO)
	-- coloured door mats, one per shop
	for _, p in Layout.SHOPS do
		local m = b:sub("Mat " .. p.n, p.cf)
		local M = C[p.color]
		m:box(0, 0, 16.5, 18, 0.2, 5, C.white, "Smooth", DECO)
		m:box(0, 0, 16.5, 17, 0.3, 4, shade(M, 1.12), "Plain", DECO)
	end

	-------------------------------------------------------------- arrival terrace, with a notch on both sides for the side stairs
	local t = b:sub("Terrace")
	local y, x, z0, z1, n0, n1, st = T.y, T.x, T.z0, T.z1, T.side[1], T.side[2], T.stairs
	t:span(-x + 7, -1, z0, x - 7, y - 1, z1, C.brick, "Brick")
	t:span(-x + 7, y - 1, z0 - 1, x - 7, y, z1, C.plaza, "Plaza")
	for _, s in { -1, 1 } do
		for i, zz in { { z0 - 1, n0 }, { n1, z1 } } do
			t:span(s * x, -1, math.max(zz[1], z0), s * (x - 7), y - 1, zz[2], C.brick, "Brick")
			t:span(s * (x + 1), y - 1, zz[1], s * (x - 7), y, zz[2], C.plaza, "Plaza")
			t:span(s * (x + 1.5), y - 1.25, zz[1] - (i == 1 and 0.5 or 0), s * (x + 1), y - 0.75, zz[2], C.white, "Smooth", DECO)
		end
		-- side stairs down to the street
		for i = 1, 4 do t:span(s * (x + 3 - i * 2), -1, n0, s * (x + 1 - i * 2), i - 0.05, n1, i % 2 == 0 and C.stone or C.white, "Stone") end
		for _, z in { n0 - 0.5, n1 + 0.5 } do
			t:box(s * (x + 1), 0, z, 2, 5, 2, C.white, "Plain")
			t:box(s * (x + 1), 5, z, 2.5, 0.5, 2.5, C.gold, "Smooth", { solid = false })
		end
	end
	t:span(-x - 1.5, y - 1.25, z0 - 1.5, x + 1.5, y - 0.75, z0 - 1, C.white, "Smooth", DECO)
	-- round arrival mark
	local at = Layout.SPAWN.Z
	t:cyl(0, y - 0.5, at, 22, 0.6, C.white, "Smooth", DECO)
	t:cyl(0, y - 0.5, at, 20.5, 0.68, C.teal, "Plain", DECO)
	t:cyl(0, y - 0.5, at, 12, 0.76, C.white, "Smooth", DECO)
	t:cyl(0, y - 0.5, at, 10.5, 0.84, C.plaza, "Plaza", DECO)
	-- wide stairs down to the square
	for i = 1, 4 do t:span(-st, -1, z0 - 10 + i * 2, st, i - 0.05, z0 - 8 + i * 2, i % 2 == 0 and C.stone or C.white, "Stone") end
	for _, s in { -1, 1 } do
		t:span(s * (st + 3), -1, z0 - 9, s * st, 5, z0, C.white, "Plain")
		t:span(s * (st + 3.5), 5, z0 - 9.5, s * (st - 0.5), 5.5, z0 + 0.5, C.gold, "Smooth", { solid = false })
		t:box(s * (st + 1.5), 5.5, z0 - 7, 3, 1, 3, C.white, "Plain")
		t:box(s * (st + 1.5), 6.5, z0 - 7, 2, 0.5, 2, C.gold, "Smooth", { solid = false }) -- flat on purpose: balls hid the two boards below
		-- railings
		t:fence(s * (st + 4.5), z0, s * (x - 0.5), z0, { y = y, post = C.white, rail = C.gold, gap = 6, cap = C.gold, low = true }) -- low: players look over it at the two boards
		t:fence(s * x, n1 + 2, s * x, z1 - 2.5, { y = y, post = C.white, rail = C.gold, gap = 7, cap = C.gold, skipLast = true }) -- between them stand the leaderboards
	end
	return b
end

return Ground
