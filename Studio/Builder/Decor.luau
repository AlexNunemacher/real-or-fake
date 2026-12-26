--[[
	REAL OR FAKE - the small things that make the market feel alive
	Decor.build(parent)   everything in world coordinates
	Lamps, flags and string lights over the garden entrances, benches, flower beds, tree islands, pictures painted on the ground, signpost,
	how-to board, delivery truck, old tree with a cat, pigeons, hedges at every place where an invisible wall stands (see Install.walls).
	Rules: nothing solid stands on a walking line or in front of a shop door. No rope hangs across a street: there it hangs in the players' cameras
	and in front of the shop names. Ropes are one curved Beam each, not many parts.
	Named for game code: DropSpot (behind the truck), Pigeon (tag), Cat (tag)
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)

local CollectionService = game:GetService("CollectionService")
local C, shade = Kit.C, Kit.shade
local Decor = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local V, CF = Vector3.new, CFrame.new
local function yaw(d) return CFrame.Angles(0, math.rad(d), 0) end

------------------------------------------------------------------ a sagging rope: one Beam with two attachments
local function rope(b, p0, p1, sag, width, col)
	local q = (p0 + p1) / 2 - V(0, 2 * sag, 0)
	local d0, d1 = (q - p0) * (2 / 3), (p1 - q) * (2 / 3)
	local holder = b:box(p0.X, p0.Y - 0.1, p0.Z, 0.2, 0.2, 0.2, col, "Smooth", { solid = false, shadow = false, t = 1, name = "Rope" })
	local beam = Instance.new("Beam")
	for i, e in { { p0, d0 }, { p1, d1 } } do
		local a = Instance.new("Attachment")
		a.Parent = holder
		local x = e[2].Unit
		local z = x:Cross(Vector3.yAxis).Unit
		a.WorldCFrame = b.origin * CFrame.fromMatrix(e[1], x, z:Cross(x), z)
		if i == 1 then beam.Attachment0 = a else beam.Attachment1 = a end
	end
	beam.CurveSize0, beam.CurveSize1 = d0.Magnitude, d1.Magnitude
	beam.Width0, beam.Width1 = width or 0.22, width or 0.22
	beam.Segments = 14
	beam.FaceCamera = true
	beam.Color = ColorSequence.new(col)
	beam.Transparency = NumberSequence.new(0)
	beam.LightInfluence, beam.LightEmission = 1, 0
	beam.Parent = holder
	return function(k) return p0:Lerp(p1, k) - V(0, 4 * sag * k * (1 - k), 0) end -- point on the rope, k = 0..1
end
Decor.rope = rope

local FLAGS = { C.red, C.yellow, C.teal, C.pink, C.blue, C.white }
local function flags(b, p0, p1, sag, n, start) -- triangle flags on a rope
	local at = rope(b, p0, p1, sag, 0.16, C.stone)
	for i = 1, n do
		local k = (i - 0.5) / n
		local m, ahead = at(k), at(k + 0.02)
		local dir = V(ahead.X - m.X, 0, ahead.Z - m.Z).Unit
		local face = CFrame.lookAt(m, m + dir:Cross(Vector3.yAxis))
		local col = FLAGS[(i + (start or 0)) % #FLAGS + 1]
		for _, q in { -1, 1 } do
			b:wedgeCF(face * CF(q * 0.5, -1.15, 0) * CFrame.Angles(0, 0, math.pi) * CFrame.Angles(0, q * math.pi / 2, 0), V(0.18, 2.3, 1), col, "Smooth", DECO)
		end
	end
end
local function bulbs(b, p0, p1, sag, n)
	local at = rope(b, p0, p1, sag, 0.2, C.navy)
	for i = 1, n do
		local q = at(i / (n + 1))
		b:box(q.X, q.Y - 0.8, q.Z, 0.7, 0.8, 0.7, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
	end
end

------------------------------------------------------------------ signpost. list from the bottom up: { text, "left", "right", "both" or "up", colour, lines }
-- W = length of an arm. Longer ones hide the market map from new players. On top the live time of the next auction
local function signpost(b, cf, list)
	local s = b:sub("Signpost", cf)
	local W, T = 7.4, 0.8 -- T = length of a tip
	s:box(0, 0, 0, 2.2, 1, 2.2, C.stoneDark, "Smooth", { solid = true })
	local y = 1.3
	for _, q in list do
		local str, dir, col, n = q[1], q[2], C[q[3]], q[4] or 1
		local h = n == 2 and 2.8 or 1.8
		local tips = dir == "both" and { -1, 1 } or dir == "left" and { -1 } or dir == "right" and { 1 } or {}
		local w = W - #tips * T
		local x = #tips == 1 and -tips[1] * T / 2 or 0
		s:box(x, y, 0.7, w, h, 0.5, col, "Smooth", DECO)
		for _, k in tips do for _, v in { -1, 1 } do -- tall side at the board, point outwards
			local hh = h / 2 + 0.3
			s:wedgeCF(CF(x + k * (w / 2 + T / 2), y + h / 2 + v * hh / 2, 0.7) * CFrame.Angles(0, 0, v < 0 and math.pi or 0) * yaw(-v * k * 90), V(0.5, hh, T), col, "Smooth", DECO)
		end end
		if dir == "up" then -- a white arrow on both sides of the word
			for _, a in { -1, 1 } do for _, k in { -1, 1 } do s:wedgeCF(CF(a * 3 + k * 0.27, y + 0.95, 1) * yaw(-k * 90), V(0.14, 1.05, 0.54), C.white, "Smooth", DECO) end end
		end
		s:text(CF(x, y + h / 2, 1), dir == "up" and w - 2.4 or w - 0.3, h - 0.1, str, { strokeW = 0.07, lines = n, pad = 0.03 })
		y += h + 0.25
	end
	-- the next auction, minutes and seconds. Two rows, so the time is big enough on a phone
	s:box(0, y, 0.55, W, 4.4, 0.9, C.gold, "Smooth", DECO)
	s:box(0, y + 0.2, 0.75, W - 0.4, 4, 0.8, C.royal, "Smooth", DECO)
	s:box(0, y + 0.4, 0.9, W - 1, 2.3, 0.6, C.ink, "Smooth", DECO)
	local word = s:text(CF(0, y + 3.44, 1.18), W - 0.7, 1.6, "AUCTION IN", { strokeW = 0.07, pad = 0.02 })
	CollectionService:AddTag(word, "AuctionWord") -- MarketLife makes it "AUCTION IS" (OPEN!) at night
	local t = s:text(CF(0, y + 1.55, 1.23), W - 1.3, 3.3, "3:25", { name = "Time", color = C.gold, stroke = false, pad = 0 })
	CollectionService:AddTag(t, "AuctionTime")
	s:box(0, 1, 0, 1, y + 2.4, 1, C.wood, "Smooth", { solid = true })
	s:box(0, y + 4.4, 0.3, 2, 0.5, 1.6, C.gold, "Smooth", DECO)
end

------------------------------------------------------------------ what the game is about, in three pictures. Stands where new players look first
local function howTo(b, cf)
	local s = b:sub("How to play", cf)
	-- 8 wide, not more: a wider board hides the guidebook behind it from new players
	for _, x in { -3, 3 } do
		s:box(x, 0, -1, 1, 11, 1, C.wood, "Plain", { solid = true })
		s:box(x, 0, -1, 2, 0.8, 2, C.stoneDark, "Smooth", SOFT)
	end
	s:box(0, 1, -0.25, 7, 9, 1, C.navy, "Plain", { solid = true })
	s:box(0, 9.6, -0.15, 8, 1.8, 1.4, C.gold, "Smooth", SOFT)
	s:text(CF(0, 10.5, 0.57), 7.7, 1.7, "REAL OR FAKE?", { color = C.ink, stroke = false, pad = 0.02 })
	for i, q in { { "BUY", C.blue }, { "CHECK", C.teal }, { "TRICK", C.royal } } do
		local y = 10.85 - i * 2.8
		s:box(0, y - 1.28, 0.35, 6.8, 2.56, 0.4, q[2], "Smooth", DECO)
		s:cylZ(-2.2, y, 0.65, 2.2, 0.3, C.white, "Smooth", DECO)
		s:text(CF(1.13, y, 0.58), 4.5, 2.4, q[1], { strokeW = 0.07, pad = 0.01 })
		local p = s:sub("Picture" .. i, CF(-2.2, y, 0.87))
		if i == 1 then -- a coin
			p:cylZ(0, 0, 0, 1.76, 0.3, C.goldDark, "Smooth", DECO)
			p:cylZ(0, 0, 0.08, 1.44, 0.3, C.gold, "Smooth", DECO)
			p:text(CF(0, 0, 0.26), 1.4, 1.4, "$", { stroke = false, pad = 0, dist = 140 })
		elseif i == 2 then -- a magnifying glass
			p:part(CF(0.62, -0.62, 0) * CFrame.Angles(0, 0, math.rad(45)), V(0.38, 1.03, 0.3), C.wood, "Smooth", DECO)
			p:cylZ(-0.18, 0.18, 0.06, 1.47, 0.3, C.navy, "Smooth", DECO)
			p:cylZ(-0.18, 0.18, 0.13, 1.03, 0.3, C.sky, "Smooth", DECO)
			p:part(CF(-0.35, 0.35, 0.29) * CFrame.Angles(0, 0, math.rad(-45)), V(0.15, 0.44, 0.07), C.white, "Smooth", DECO)
		else -- a mask with an honest half and a sly half. The same one stands on the leaderboard BEST BLUFF
			for _, x in { -1, 1 } do
				local col = x < 0 and C.gold or C.pink
				p:box(x * 0.42, -0.12, -0.02, 0.84, 0.82, 0.34, col, "Smooth", DECO)
				p:box(x * 0.34, -0.5, -0.03, 0.68, 0.4, 0.34, col, "Smooth", DECO)
				p:box(x * 0.2, -0.78, -0.04, 0.4, 0.3, 0.34, col, "Smooth", DECO)
			end
			local function line(x, y, deg, w, h) p:part(CF(x, y, 0.2) * CFrame.Angles(0, 0, math.rad(deg)), V(w, h, 0.14), C.ink, "Smooth", DECO) end
			line(-0.42, 0.28, 0, 0.26, 0.36) -- an open eye and half a smile
			line(-0.2, -0.3, -18, 0.44, 0.17)
			line(0.42, 0.24, 14, 0.46, 0.14) -- a half closed eye under a raised brow, half a smirk
			line(0.45, 0.5, 24, 0.5, 0.12)
			line(0.22, -0.3, 30, 0.46, 0.15)
		end
	end
end

------------------------------------------------------------------ animals
local function pigeon(b, x, y, z, deg, col)
	local s = b:sub("Pigeon", CF(x, y, z) * yaw(deg))
	col = col or Color3.fromRGB(150, 160, 196)
	local wing = shade(col, 0.78)
	s:box(0, 0.45, 0, 1.1, 1, 1.7, col, "Smooth", DECO)
	s:box(0, 0.95, -1.05, 0.85, 0.28, 0.8, wing, "Smooth", DECO) -- tail in two steps
	s:box(0, 0.75, -1.4, 0.62, 0.24, 0.8, shade(col, 0.62), "Smooth", DECO)
	for _, x in { -1, 1 } do
		s:box(x * 0.6, 0.65, -0.15, 0.22, 0.62, 1.35, wing, "Smooth", DECO)
		s:box(x * 0.41, 1.98, 0.92, 0.1, 0.27, 0.27, C.ink, "Smooth", DECO)
	end
	s:box(0, 1.2, 0.75, 0.75, 0.5, 0.75, C.teal, "Smooth", DECO)
	s:box(0, 1.65, 0.8, 0.8, 0.7, 0.8, col, "Smooth", DECO)
	s:box(0, 1.8, 1.35, 0.3, 0.25, 0.4, C.orange, "Smooth", DECO)
	s:box(0, 0, 0.1, 0.7, 0.5, 0.25, C.orange, "Smooth", DECO)
	CollectionService:AddTag(s.model, "Pigeon")
end
local function cat(b, cf, col)
	local s = b:sub("Cat", cf)
	local d = shade(col, 0.72)
	s:box(0, 0, -0.2, 1.8, 2.2, 2, col, "Smooth", DECO)
	s:box(0, 0.3, 0.6, 1.2, 1.7, 0.6, C.white, "Smooth", DECO)
	s:box(0, 2.1, 0.25, 2, 1.6, 1.7, col, "Smooth", DECO)
	s:box(0, 2.2, 1.05, 1, 0.7, 0.35, C.white, "Smooth", DECO)
	s:box(0, 2.7, 1.2, 0.35, 0.25, 0.2, C.pink, "Smooth", DECO)
	for _, x in { -1, 1 } do
		s:box(x * 0.55, 2.95, 1.05, 0.35, 0.45, 0.15, C.ink, "Smooth", DECO)
		s:wedgeCF(CF(x * 0.65, 4, 0.2) * yaw(x * 90), V(0.5, 0.7, 0.7), d, "Smooth", DECO)
		s:box(x * 0.5, 0, 0.9, 0.6, 0.5, 0.8, C.white, "Smooth", DECO)
	end
	s:box(1.2, 0, -0.9, 0.6, 0.6, 1.9, d, "Smooth", { solid = false, shadow = false, name = "Tail", keep = true }) -- keep: the script turns it round its back end
	CollectionService:AddTag(s.model, "Cat")
end

------------------------------------------------------------------ the weekly drop truck. The open back faces +Z
local function truck(b, cf)
	local t = b:sub("Weekly drop truck", cf)
	local M, D = C.orange, shade(C.orange, 0.72)
	-- wheels and frame
	t:box(0, 1.3, -2.5, 6, 0.9, 16.8, C.navy, "Smooth", SOFT)
	for _, x in { -1, 1 } do for _, z in { -8.2, 2.6 } do
		t:cylX(x * 3.6, 1.7, z, 3.4, 1.4, C.ink, "Smooth", { solid = false })
		t:cylX(x * 3.75, 1.7, z, 1.7, 1.4, C.white, "Smooth", DECO)
	end end
	-- cargo box, open at the back
	t:box(0, 2, 0, 9, 1, 12, D, "Plain", { solid = true })
	for _, x in { -1, 1 } do
		t:box(x * 4, 3, 0, 1, 8, 12, C.cream, "Plain", { solid = true })
		t:box(x * 4.2, 4, 0, 1, 1, 12.2, M, "Smooth", DECO)
		t:text(CF(x * 4.56, 7.6, -1.9) * yaw(x * 90), 7.4, 3.4, "WEEKLY\nDROP", { lines = 2, color = M, stroke = C.white, strokeW = 0.12 })
		-- the doors are folded back flat against the sides, so they do not reach into the street
		t:box(x * 5.05, 3, 4, 0.6, 8, 4, M, "Plain", SOFT)
		for _, y in { 4.2, 9.2 } do t:box(x * 5.1, y, 4, 0.7, 0.5, 4.2, D, "Smooth", DECO) end
	end
	t:box(0, 3, -5.5, 7, 8, 1, C.cream, "Smooth", { solid = true })
	t:box(0, 11, 0, 10, 1, 13, M, "Plain", SOFT)
	-- sign on the back edge of the roof
	t:box(0, 12, 5.5, 9, 3, 0.8, C.ink, "Smooth", SOFT)
	t:box(0, 11.8, 5.3, 9.8, 3.6, 0.8, C.yellow, "Smooth", DECO)
	t:text(CF(0, 13.5, 5.95), 8.6, 2.5, "NEW STUFF!", { color = C.yellow, strokeW = 0.05 })
	-- cab
	t:box(0, 2, -9, 8, 3, 5, M, "Plain", { solid = true })
	t:box(0, 5, -8.6, 8, 4, 4, M, "Plain", { solid = true })
	t:box(0, 5.4, -10.2, 7, 2.8, 1, C.glass, "Smooth", DECO)
	for _, x in { -1, 1 } do
		t:box(x * 3.8, 5.4, -8.6, 0.8, 2.6, 2.8, C.glass, "Smooth", DECO)
		t:box(x * 2.8, 3, -11.4, 1.4, 1.2, 0.5, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
	end
	t:box(0, 9, -8.6, 8.6, 0.8, 4.8, C.cream, "Smooth", SOFT)
	t:box(0, 1.2, -11.6, 8.6, 1.2, 0.8, C.stone, "Smooth", SOFT)
	-- ramp and boxes with question marks
	t:slope(0, 3, 6, 5, 6, 2.8, 0.5, 0, C.wood, "Plain", { solid = true })
	local function carton(x, y, z, k, deg, col)
		local s = t:sub("Carton", CF(x, y, z) * yaw(deg))
		s:box(0, 0, 0, k, k, k, col or C.woodLight, "Plain", { solid = true })
		s:box(0, k * 0.02, 0, k > 2 and 1 or 0.6, k + 0.06, k + 0.12, C.cream, "Smooth", DECO)
		s:text(CF(-k * 0.3, k * 0.35, k / 2 + 0.08), k * 0.5, k * 0.6, "?", { strokeW = 0.08 })
	end
	carton(-1.8, 3, -2.6, 3, 4)
	carton(1.8, 3, -2.8, 3, -7, C.teal)
	carton(-1.6, 6, -2.7, 2, 14, C.pink)
	carton(1.6, 3, 1.4, 2, 10)

	carton(5.2, 0, 9.6, 3, -12)
	carton(5, 3, 9.6, 2, 20, C.teal)
	t:marker("DropSpot", 0, 0.2, 14, 180)
	return t
end

------------------------------------------------------------------ the old tree with a round bench
local function oldTree(b, x, z)
	local ring = require(script.Parent.Landmark).ring
	local s = b:sub("Old tree", CF(x, 0, z))
	s:cyl(0, 0, 0, 10, 1.4, C.grassDark, "Plain", { solid = true, shadow = false })
	ring(s, 6.24, 1.5, 0.5, 2, 8, { C.woodLight }, "Plain", { solid = true })
	ring(s, 6.24, 0, 1.5, 0.8, 8, { C.navy }, "Smooth", SOFT)
	s:box(0, 0, 0, 3, 12, 3, C.wood, "Plain", { solid = true })
	for _, q in { { 0, 11, 0, 13, 5, 13, 1 }, { 0, 12, 0, 16, 3, 9, 0.93 }, { 0, 12, 0, 9, 3, 16, 0.93 }, { 1, 16, -1, 9, 3, 9, 1.18 }, { -4.5, 14, 4.5, 6, 4, 6, 1.1 }, { 5.5, 10, 4, 6, 4, 6, 1.1 }, { 0, 19, 0, 5, 2, 5, 1.3 } } do
		s:box(q[1], q[2], q[3], q[4], q[5], q[6], shade(C.grass, q[7]), "Leaf", SOFT)
	end
	for _, q in { { -6.6, 10.6, -3 }, { 7, 9.4, 1 }, { 2.4, 10.4, 7.6 }, { -3, 14.4, 7.4 }, { 6.8, 13.4, -5 } } do
		s:ball(q[1], q[2] + 0.6, q[3], 1.5, C.red, "Smooth", DECO)
		s:box(q[1], q[2] + 1.25, q[3], 0.25, 0.6, 0.25, C.woodDark, "Smooth", DECO)
		s:part(CF(q[1] + 0.35, q[2] + 1.6, q[3]) * CFrame.Angles(0, 0, math.rad(25)), V(0.7, 0.2, 0.4), shade(C.grass, 1.3), "Smooth", DECO)
	end
	cat(b, CF(x + 6.2, 2, z + 0.6) * yaw(90), C.orange)
end

------------------------------------------------------------------ a tree in a round bed with a bench all around it: shade in the middle of the square
local function treeIsland(b, x, z, blossom, petal)
	local ring = require(script.Parent.Landmark).ring
	local s = b:sub("Tree island", CF(x, 0, z))
	s:cyl(0, 0, 0, 7, 1.4, C.grassDark, "Plain", { solid = true, shadow = false })
	ring(s, 4.24, 1.5, 0.5, 2, 8, { C.woodLight }, "Plain", { solid = true })
	ring(s, 4.24, 0, 1.5, 0.8, 8, { C.white }, "Smooth", SOFT)
	s:box(0, 0, 0, 2, 9, 2, C.wood, "Plain", { solid = true })
	for _, q in { { 0, 8, 0, 9, 4, 9, 1 }, { 0, 9, 0, 11, 2, 7, 0.93 }, { 0, 9, 0, 7, 2, 11, 0.93 }, { 1, 12, -1, 6, 2, 6, 1.12 }, { -3.5, 11, 3, 4, 3, 4, 1.07 }, { 0, 14, 0, 3, 1, 3, 1.18 } } do
		s:box(q[1], q[2], q[3], q[4], q[5], q[6], shade(blossom, q[7]), "Leaf", SOFT)
	end
	for i, q in { { 1.6, 2 }, { -2.1, 1.2 }, { -0.6, -2.3 }, { 2.2, -1.2 } } do s:flower(q[1], 1.4, q[2], 0.5 + i % 2 * 0.4, petal) end
end

------------------------------------------------------------------ a round flower bed, lower than a player's knees: a tree here would hide the names of the stalls
local function flowerBed(b, x, z, edge, flowers)
	local ring = require(script.Parent.Landmark).ring
	local s = b:sub("Flower bed", CF(x, 0, z))
	s:cyl(0, 0, 0, 9, 0.9, C.grassDark, "Leaf", { solid = true, shadow = false })
	ring(s, 4.6, 0, 1.2, 1, 12, { C.white, edge }, "Smooth", { solid = true, shadow = false })
	s:cyl(0, 0.8, 0, 4.4, 0.7, C.grass, "Leaf", { solid = true, shadow = false })
	for i = 0, 9 do local a = math.rad(i * 36); s:flower(math.sin(a) * 3.2, 0.85, math.cos(a) * 3.2, 0.5 + i % 2 * 0.3, flowers[i % 2 + 1]) end
	for i = 0, 4 do local a = math.rad(i * 72 + 20); s:flower(math.sin(a) * 1.4, 1.45, math.cos(a) * 1.4, 0.5 + i % 2 * 0.3, flowers[3]) end
	s:flower(0, 1.45, 0, 1.1, edge)
end

------------------------------------------------------------------ a bench between two flower tubs, for the quiet end of a street
local function restPlace(b, cf, col, flower)
	local s = b:sub("Rest place", cf)
	s:bench(0, 0.1, 0, 0, C.woodLight)
	for i, x in { -6, 6 } do
		s:box(x, 0, 0, 3, 2, 3, C.white, "Plain", { solid = true })
		s:box(x, 2, 0, 3.4, 0.5, 3.4, col, "Smooth", DECO)
		s:box(x, 2.3, 0, 3, 0.5, 3, C.grassDark, "Leaf", DECO)
		for k, q in { { 0.7, 0.7 }, { -0.7, 0.5 }, { 0, -0.7 } } do s:flower(x + q[1], 2.6, q[2], 0.5 + (i + k) % 3 * 0.35, k == 2 and C.white or flower) end
	end
end

------------------------------------------------------------------ pictures on the ground. Flat paint, nothing to trip over: they fill the wide places without making them narrow
local FLAT = { solid = false, shadow = false }
-- a splash of paint: one big spot and some drops around it
local function splash(b, x, y, z, d, col, turn)
	b:cyl(x, y, z, d, 0.1, col, "Smooth", FLAT)
	for i, q in { { 0.62, 0.42 }, { 0.6, 0.3 }, { 0.78, 0.18 }, { 0.58, 0.36 }, { 0.8, 0.14 } } do
		local a = math.rad(turn + i * 72 + i % 2 * 15)
		b:cyl(x + math.sin(a) * d * q[1], y - 0.01 * i, z + math.cos(a) * d * q[1], d * q[2], 0.1, col, "Smooth", FLAT)
	end
end
-- chalk: a drawing in thin lines. list = { x0, z0, x1, z1 }
local CHALK = C.royal -- white chalk vanishes on sand
local function chalk(b, list, col, w)
	for i, q in list do
		local p0, p1 = V(q[1], 0, q[2]), V(q[3], 0, q[4])
		local m, d = (p0 + p1) / 2, p1 - p0
		b:part(CF(m.X, 0.05 + i % 4 * 0.012, m.Z) * CFrame.Angles(0, math.atan2(-d.Z, d.X), 0), V(d.Magnitude + (w or 0.35), 0.08, w or 0.35), col or CHALK, "Smooth", { solid = false, shadow = false, keep = true })
	end
end
-- hopscotch, eight places long. x runs along the game
local function hopscotch(b, cf)
	local s = b:sub("Hopscotch", cf)
	local K = 3.6 -- one place
	local places = { { 0, 0 }, { 1, -0.5 }, { 1, 0.5 }, { 2, 0 }, { 3, 0 }, { 4, -0.5 }, { 4, 0.5 }, { 5, 0 } }
	local cols = { C.pink, C.yellow, C.teal, C.orange, C.sky, C.pink, C.yellow, C.teal }
	for i, q in places do
		local x, z, h = (q[1] - 2.5) * K, q[2] * K, K / 2 - 0.12
		chalk(s, { { x - h, z - h, x + h, z - h }, { x - h, z + h, x + h, z + h }, { x - h, z - h, x - h, z + h }, { x + h, z - h, x + h, z + h } }, cols[i])
		s:text(CF(x, 0.12, z) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(-math.pi / 2, 0, 0), 2.6, 2.6, tostring(i), { color = CHALK, stroke = false, pad = 0, dist = 70, lit = true, name = "Number" })
	end
	-- a round end, and the stone somebody has left on number three
	local r = K * 0.95
	local x0 = 3 * K + 0.1
	for i = 0, 5 do
		local a, z = math.rad(-90 + i * 30), math.rad(-60 + i * 30)
		chalk(s, { { x0 + math.cos(a) * r, math.sin(a) * r, x0 + math.cos(z) * r, math.sin(z) * r } }, C.sky)
	end
	s:text(CF(x0 + 1.5, 0.12, 0) * CFrame.Angles(0, -math.pi / 2, 0) * CFrame.Angles(-math.pi / 2, 0, 0), 5, 1.5, "SOLD!", { color = CHALK, stroke = false, pad = 0, dist = 70, lit = true, name = "End" })
	s:box(-1.5 * K + 0.5, 0.05, 0.5 * K + 0.9, 0.9, 0.35, 0.8, C.stoneDark, "Smooth", FLAT)
end
-- two chalk Boltbots, drawn by somebody who wants to train new players. The left one is right (red eyes, six rivets, BOLTBOT, like in the Guidebook),
-- the right one has three mistakes: one eye is orange, a rivet is missing, the name has a zero in it
local function robots(b, cf)
	local s = b:sub("Chalk robots", cf)
	for _, side in { -1, 1 } do
		local fake = side > 0
		local r = s:sub(fake and "Wrong one" or "Right one", CF(side * 6.2, 0, 0))
		local function rect(x0, z0, x1, z1, col) chalk(r, { { x0, z0, x1, z0 }, { x0, z1, x1, z1 }, { x0, z0, x0, z1 }, { x1, z0, x1, z1 } }, col) end
		local function dot(px, pz, d, col) r:cyl(px, 0.02, pz, d, 0.09, col, "Smooth", FLAT) end
		chalk(r, { { -2.7, -6, 2.7, -6 }, { -2.1, -6, -1.5, -7.6 }, { -1.5, -7.6, 1.5, -7.6 }, { 1.5, -7.6, 2.1, -6 } }, C.red) -- hat
		rect(-2, -5.8, 2, -2, C.teal) -- head, with the two horns at the sides
		chalk(r, { { -2, -4.4, -3.4, -4.4 }, { 2, -4.4, 3.4, -4.4 } }, C.red)
		chalk(r, { { -3.4, -5.1, -3.4, -3.7 }, { 3.4, -5.1, 3.4, -3.7 } })
		dot(-0.95, -4.5, 1.3, fake and C.orange or C.red); dot(0.95, -4.5, 1.3, C.red)
		chalk(r, { { 0, -4, -0.4, -3.2 }, { -0.4, -3.2, 0.4, -3.2 }, { 0.4, -3.2, 0, -4 } }, C.red) -- nose
		rect(-1, -2.9, 1, -2.35)
		rect(-3.1, -1.6, 3.1, 3.2, C.teal) -- body
		for i = 1, 6 do if not (fake and i == 5) then dot((i - 3.5) * 0.98, -1, 0.55, C.yellow) end end
		dot(-1.7, 0.45, 1.9, CHALK) -- clock
		chalk(r, { { -1.7, 0.45, -1.7, -0.2 }, { -1.7, 0.45, -1.2, 0.7 } }, C.navy)
		rect(0.4, -0.3, 2.4, 1, C.yellow)
		s:text(CF(side * 6.2, 0.13, 2.3) * CFrame.Angles(-math.pi / 2, 0, 0), 5.6, 1.15, fake and "BOLTB0T" or "BOLTBOT", { color = C.gold, stroke = false, pad = 0, dist = 70, lit = true, name = "Name" })
		for _, x in { -1, 1 } do
			chalk(r, { { x * 3.1, -1, x * 4.3, 0.4 }, { x * 4.3, 0.4, x * 4.3, 1.9 }, { x * 4.3, 1.9, x * 3.7, 2.7 }, { x * 4.3, 1.9, x * 4.9, 2.7 } }, C.teal) -- arms with claws
			rect(x * 1.45 - 0.75, 3.2, x * 1.45 + 0.75, 5.3, C.teal)
			rect(x * 1.6 - 1.1, 5.3, x * 1.6 + 1.1, 6.6, C.red) -- shoes
		end
	end
	s:text(CF(0, 0.12, 9.2) * CFrame.Angles(-math.pi / 2, 0, 0), 16, 2, "FIND 3 MISTAKES", { color = CHALK, stroke = false, pad = 0, dist = 90, lit = true, name = "Task" })
end

function Decor.build(parent)
	local b = Kit.new("Decor", parent)

	local K, T, X = Layout.KERB, Layout.TERRACE, Layout.SHOP_X
	-------------------------------------------------------------- lamps on the kerb lines and beside the main path
	for _, s in { -1, 1 } do
		for _, z in Layout.LAMPS do b:lamp(s * K, 0.1, z, { h = 11, light = true, range = 26 }) end
		b:lamp(s * (X - 13), 0.1, -88, { h = 11, light = true, range = 26 }) -- the last one stands at the outer side, behind shop 4 and 8
		for _, q in Layout.AVENUE do b:lamp(s * q[1], 0, q[2], { h = 9, light = true, range = 24 }) end
	end

	-------------------------------------------------------------- the entrance of every garden: two poles with flags and string lights between them. They run along the street, so no name is behind them
	for n, z in Layout.CROSS do for _, s in { -1, 1 } do
		local g = b:sub("Garden entrance", CF(s * (X - 11.5), 0, z))
		for _, q in { -9.5, 9.5 } do
			g:box(0, 0, q, 2, 1, 2, C.white, "Smooth", SOFT)
			g:box(0, 1, q, 0.8, 16, 0.8, C.navy, "Smooth", { solid = true })
			g:box(0, 16.6, q, 1.4, 0.5, 1.4, C.gold, "Smooth", DECO)
			g:ball(0, 17.8, q, 1.5, C.gold, "Smooth", DECO)
		end
		flags(g, V(0, 16.9, 9.4), V(0, 16.9, -9.4), 0.5, 8, n * 2 + s)
		bulbs(g, V(0, 14.4, 9.4), V(0, 14.4, -9.4), 0.5, 6) -- high enough that the name of the house behind the garden stays free
	end end

	-------------------------------------------------------------- string lights from the giant magnifier to the two front lamps. They hang low: seen from the arrival they stay clear of the names on the stalls
	local L = Layout.LANDMARK.Position
	for _, s in { -1, 1 } do bulbs(b, V(s * 1.2, 16.5, L.Z - 3), V(s * K, 14.2, 45), 4.6, 15) end

	-------------------------------------------------------------- places to sit: a bench in the colour of every shop, pushed next to a lamp, so the way to the shop door stays wide open
	for _, p in Layout.SHOPS do
		local s = p.n <= 4 and -1 or 1
		b:bench(s * K, 0.1, p.cf.Z - s * 7.7, s * 90, C[p.color]) -- on the side away from the counter
	end
	flowerBed(b, -31, 43, C.pink, { C.white, C.pink, C.yellow })
	flowerBed(b, 31, 43, C.orange, { C.yellow, C.white, C.orange })
	-- the far ends of the streets: a tree with a bench all around it, a bench with a view down the street, and boxes of the factory
	treeIsland(b, -66, -104, C.pink, C.white)
	treeIsland(b, 66, -104, C.orange, C.yellow)
	restPlace(b, CF(-62, 0, Layout.PLAY.z0 + 3), C.purple, C.yellow)
	for _, q in { { 58, 0, 4 }, { 61.6, 0, -7, C.teal }, { 59.7, 3, 11, C.yellow }, { 68.5, 0, 14 }, { 72, 0, -5, C.pink } } do b:crate(q[1], q[2], Layout.PLAY.z0 + 3, 3, q[3], q[4]) end
	b:barrel(65, 0, Layout.PLAY.z0 + 2.6)
	for _, x in { -71.5, 77 } do b:lamp(x, 0, Layout.PLAY.z0 + 3, { h = 11, light = true, range = 26 }) end

	-------------------------------------------------------------- pictures on the ground in the wide places
	for i, q in { { 53.2, 139.5, 2.6 }, { 56, 136.4, 3.2 }, { 59.2, 140.4, 2.4 }, { 61.6, 137.2, 3.4 }, { 65, 140.8, 2.8 }, { 67.6, 136.6, 2.6 }, { 70.6, 139.6, 3.4 }, { 73.8, 136.8, 2.4 } } do -- somebody has walked to the paint shop
		splash(b, -q[1], 0.1, q[2], q[3], C[({ "purple", "blue", "teal", "green", "yellow", "orange", "red", "pink" })[i]], i * 50)
	end
	for i = 0, 3 do -- stepping spots to the red and white tent
		local x = 54 + i * 6
		b:cyl(x, 0.1, 138, 5, 0.1, i % 2 == 0 and C.curtain or C.cream, "Smooth", DECO)
		b:cyl(x, 0.1, 138, 4.2, 0.13, i % 2 == 0 and C.cream or C.curtain, "Smooth", DECO)
		b:cyl(x, 0.1, 138, 3.2, 0.16, i % 2 == 0 and C.curtain or C.cream, "Smooth", DECO)
	end
	hopscotch(b, CF(-32.5, 0, -8.5))
	robots(b, CF(31, 0, -10))

	-------------------------------------------------------------- hedges where the market ends: nobody should bump into thin air
	local H = b:sub("Hedges")
	local function hedge(x0, z0, x1, z1, h, k) H:span(x0, h % 1 == 0 and -1 or -0.5, z0, x1, h, z1, k and shade(C.grassDark, k) or C.grassDark, "Leaf", { solid = true }) end
	local P = Layout.PLAY
	for _, s in { -1, 1 } do
		hedge(s * 113, P.z0 - 3, s * 84, P.z0, 3.5) -- behind the photo spot and the factory
		hedge(s * 84, P.z0 - 3, s * 53, P.z0, 4, 1.08)
		H:span(s * 110, -0.5, P.z0, s * 53, 0.5, P.z0 + 0.75, C.stoneDark, "Plain", DECO)
		hedge(s * 53, P.z0, s * 50, P.z0 + 3, 4) -- the way behind the stage wings
		hedge(s * 113, -89, s * 103, -86, 4) -- both ends of the lane behind the shops
		hedge(s * 113, 98, s * 103, 101, 4)
	end
	hedge(113, P.z0, 107, -110, 3.5) -- beside the factory
	local n = H:sub("Joke", CF(-76, 0, P.z0 + 0.6) * yaw(6))
	for _, x in { -2.6, 2.6 } do n:box(x, 0, 0, 0.5, 4, 0.5, C.woodDark, "Smooth", DECO) end
	n:box(0, 2.6, 0.2, 7.4, 2.7, 0.4, C.woodLight, "Smooth", DECO)
	n:text(CF(0, 3.95, 0.43), 7.1, 2.4, "NOTHING BEHIND\nHERE. REALLY!", { color = C.ink, stroke = false, lines = 2, pad = 0.03 })
	b:fence(K + 2, P.z1 - 1, 74, P.z1 - 1, { post = C.wood, rail = C.woodLight, cap = C.white, gap = 8, low = true }) -- in front of the bridge at the waterfall

	-------------------------------------------------------------- flower beds under the arrival terrace, with stepped bushes
	for _, s in { -1, 1 } do
		b:planter(s * 29.5, 0, T.z0 - 2.8, 16, 3, C.white, s < 0 and { C.pink, C.yellow, C.white } or { C.yellow, C.red, C.white })

	end

	-------------------------------------------------------------- signs at the top of the stairs
	-- big enough to read on a phone from the spawn, and far enough to the side that the guidebook and the market map stay visible between them
	-- (an arm to the paint shop comes when it has something to sell)
	signpost(b, CF(22.7, 4, 123.2) * yaw(-43), { { "FAKE OF\nTHE DAY", "right", "curtain", 2 }, { "SHOPS", "both", "blue" }, { "MARKET", "up", "orange" } })
	howTo(b, CF(-22.7, 4, 123.2) * yaw(43))

	-------------------------------------------------------------- the two corners between the shops and the arrival
	truck(b, CF(92, 0, 111) * yaw(-90))
	oldTree(b, -91, 111)

	-------------------------------------------------------------- pigeons (at least 3 studs away from the visitors' ways in Layout.WALK)
	for i, q in { { -16, 0.03, 82, 30 }, { -13.8, 0.03, 79, 110 }, { -17, 0.03, 77.4, -60 }, { 16, 0.03, -16, 200 }, { 17, 0.03, -20.5, 80 }, { 55, 0.13, 74, -120 }, { 54, 0.13, 77, 20 }, { -55, 0.13, -14, 60 } } do
		pigeon(b, q[1], q[2], q[3], q[4], i % 4 == 0 and C.white or nil)
	end
	return b
end

return Decor
