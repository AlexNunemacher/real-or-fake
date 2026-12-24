--[[
	REAL OR FAKE - ground: lawn, square, streets, arrival terrace with stairs
	Ground.build(parent)
	Heights: lawn top -0.5 | square 0 | paths 0.1 | borders 0.25-0.5 | terrace 4
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local C, shade = Kit.C, Kit.shade
local Ground = {}
local FLAT = { solid = true, shadow = false }
local DECO = { solid = false, shadow = false }

function Ground.build(parent)
	local b = Kit.new("Ground", parent)
	local T = Layout.TERRACE

	-------------------------------------------------------------- lawn, in large pieces
	local g = b:sub("Lawn")
	local W = 256
	for _, x in { -128, 128 } do for _, z in { -128, 128 } do g:box(x, -4.5, z, W, 4, W, C.grass, "TileBig", FLAT) end end

	-------------------------------------------------------------- the square
	local q = b:sub("Square")
	-- main floor in 6 pieces so it streams and lights well
	local zs = { -92, -36, 20, 76 }
	for i = 1, 3 do for _, s in { -1, 1 } do q:span(s * 32, -1, zs[i], 0, 0, zs[i + 1], C.plaza, "Plaza", FLAT) end end
	for _, s in { -1, 1 } do
		-- paved street in front of the shops, with a bright kerb
		q:span(s * 48, -1, -92, s * 32, 0.1, 12, C.stone, "Stone", FLAT)
		q:span(s * 48, -1, 12, s * 32, 0.1, 124, C.stone, "Stone", FLAT)
		q:span(s * 32.5, -1, -62, s * 31.5, 0.25, 83, C.white, "Smooth", DECO)
		-- the plots under the shops
		q:span(s * 80, -1, -92, s * 48, 0, 12, C.plaza, "Plaza", FLAT)
		q:span(s * 80, -1, 12, s * 48, 0, 124, C.plaza, "Plaza", FLAT)
		q:span(s * 81, -1, -92, s * 80, 0.5, 124, C.stoneDark, "Plain", DECO)
	end
	-- foundation under the stage and its tower
	q:span(-54, -1, -100, 54, 0, -92, C.stone, "Stone", FLAT)
	q:span(-34, -1, -120, 34, 0, -100, C.stone, "Stone", FLAT)
	-- wide path from the arrival to the stage
	q:span(-8, -0.5, 40, 8, 0.12, 76, C.stone, "Stone", FLAT)
	q:span(-8, -0.5, -32, 8, 0.12, -2, C.stone, "Stone", FLAT)
	-- cross street through the middle, past the fountain
	for _, s in { -1, 1 } do
		q:span(s * 8.5, -0.5, 40, s * 7.5, 0.2, 76, C.white, "Smooth", DECO)
		q:span(s * 8.5, -0.5, -32, s * 7.5, 0.2, -2, C.white, "Smooth", DECO)
	end
	-- rings under the fountain
	local L = Layout.LANDMARK.Position
	q:cyl(L.X, -0.7, L.Z, 50, 0.87, C.white, "Smooth", DECO)
	q:cyl(L.X, -0.7, L.Z, 48, 0.92, C.stone, "Stone", DECO)
	q:cyl(L.X, -0.7, L.Z, 37, 0.97, C.white, "Smooth", DECO)
	q:cyl(L.X, -0.7, L.Z, 36, 1.02, C.plaza, "Plaza", DECO)
	-- coloured door mats, one per shop
	for _, p in Layout.SHOPS do
		local m = b:sub("Mat " .. p.n, p.cf)
		local M = C[p.color]
		m:box(0, 0, 16.5, 18, 0.2, 5, C.white, "Smooth", DECO)
		m:box(0, 0, 16.5, 17, 0.3, 4, shade(M, 1.12), "Plain", DECO)
	end

	-------------------------------------------------------------- arrival terrace, with a notch on both sides for the side stairs
	local t = b:sub("Terrace")
	local y = T.y
	t:span(-23, -1, T.z0, 23, y - 1, T.z1, C.brick, "Brick")
	t:span(-23, y - 1, T.z0 - 1, 23, y, T.z1, C.plaza, "Plaza")
	for _, s in { -1, 1 } do
		for _, zz in { { T.z0 - 1, 96 }, { 106, T.z1 } } do
			t:span(s * 30, -1, math.max(zz[1], T.z0), s * 23, y - 1, zz[2], C.brick, "Brick")
			t:span(s * 31, y - 1, zz[1], s * 23, y, zz[2], C.plaza, "Plaza")
			t:span(s * 31.5, y - 1.25, zz[1] - (zz[1] < 90 and 0.5 or 0), s * 31, y - 0.75, zz[2], C.white, "Smooth", DECO)
		end
		-- side stairs down to the street
		for i = 1, 4 do t:span(s * (33 - i * 2), -1, 96, s * (31 - i * 2), i - 0.05, 106, i % 2 == 0 and C.stone or C.white, "Stone") end
		for _, z in { 95.5, 106.5 } do
			t:box(s * 31, 0, z, 2, 5, 2, C.white, "Plain")
			t:box(s * 31, 5, z, 2.5, 0.5, 2.5, C.gold, "Smooth", { solid = false })
		end
	end
	t:span(-31.5, y - 1.25, T.z0 - 1.5, 31.5, y - 0.75, T.z0 - 1, C.white, "Smooth", DECO)
	-- round arrival mark
	t:cyl(0, y - 0.5, 98, 22, 0.6, C.white, "Smooth", DECO)
	t:cyl(0, y - 0.5, 98, 20.5, 0.68, C.teal, "Plain", DECO)
	t:cyl(0, y - 0.5, 98, 12, 0.76, C.white, "Smooth", DECO)
	t:cyl(0, y - 0.5, 98, 10.5, 0.84, C.plaza, "Plaza", DECO)
	-- wide stairs down to the square
	for i = 1, 4 do t:span(-13, -1, 74 + i * 2, 13, i - 0.05, 76 + i * 2, i % 2 == 0 and C.stone or C.white, "Stone") end
	for _, s in { -1, 1 } do
		t:span(s * 16, -1, 75, s * 13, 5, 84, C.white, "Plain")
		t:span(s * 16.5, 5, 74.5, s * 12.5, 5.5, 84.5, C.gold, "Smooth", { solid = false })
		t:box(s * 14.5, 5.5, 77, 3, 1, 3, C.white, "Plain")
		t:box(s * 14.5, 6.5, 77, 2, 0.5, 2, C.gold, "Smooth", { solid = false }) -- flat on purpose: balls hid the two boards below
		-- railings
		t:fence(s * 17.5, 84, s * 29.5, 84, { y = y, post = C.white, rail = C.gold, gap = 6, cap = C.gold, low = true }) -- low: players look over it at the two boards
		t:fence(s * 30, 108, s * 30, 117.5, { y = y, post = C.white, rail = C.gold, gap = 10, cap = C.gold, skipLast = true }) -- between them stand the leaderboards
	end
	return b
end

return Ground
