--[[
	REAL OR FAKE - the player shop of level 3, "Boutique": the elegant fashion house on the square. White, gold and the color of the shop.
	ShopBoutique.build(parent, originCF, { n = 1, color = "red", name = "ROBO", item = "robot", style = 1, wall = "Brick" })     the same table as for Shop.build
	Plot: 28 wide (x), 24 deep (z), front faces +Z, floor top y = 1.2. Counter, people and cameras stand exactly where they stand in Shop.luau (ShopParts).

	From the ground up: open shop room (y 1 to 15), sign band (15 to 18), white belt (18 to 19) that carries three balconies, second floor (19 to 26),
	white cornice (26 to 27), steep roof (up to 33) with the word in front of it.
	o.style = the roof line: 1 round windows and a crest of golden diamonds, 3 two corner towers, in both the word stands before the dark roof.
	2 and 4: the front wall goes on through the roof behind the word and ends in a round (2) or pointed (4) gable.
	Houses 1 and 2 have tall windows with a round top, the other two straight ones with a little golden gable
	Markers for game code: the ones of ShopParts.spots, ShelfSlot_1..12, PedestalSlot_1..3, RoofSlot, DoorBack, OpenSpot, and the model Blueprint
	Tags for shop themes and the Color Wheel: Theme_Wall, Theme_InnerWall, Theme_Floor, Theme_Counter, Theme_Sign, Theme_Awning
]]
local Kit, Parts = require(script.Parent.Kit), require(script.Parent.ShopParts)
local CollectionService = game:GetService("CollectionService")
local C, shade = Kit.C, Kit.shade
local ShopBoutique = {}
local V, CF = Vector3.new, CFrame.new
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local FLAT = { solid = true, shadow = false } -- things on the walls inside. Solid, or the camera of a player who stands at the wall would slip behind them
local GLOW = { solid = false, shadow = false, tag = "WindowGlow", name = "Glow" }
local LAMP = { solid = false, shadow = false, tag = "LampGlow", name = "Glow" }
local function bump(b, shadow) return { solid = false, shadow = shadow or false, bump = b } end -- for odd sizes: studs of exactly this size
local function rx(d) return CFrame.Angles(math.rad(d), 0, 0) end
local function ry(d) return CFrame.Angles(0, math.rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, math.rad(d)) end
local trim, accent = C.white, C.gold -- build sets the accent anew for every shop

------------------------------------------------------------------ pieces that come more than once
-- a short cloth roof with a bend: flat at the wall, steep at the edge. So it hangs only 3 studs deep and nobody loses the shelves out of sight.
-- (x, y, z) = middle of its back top edge, a1 and a2 = how steep both halves are
local function awning(p, x, y, z, a1, a2, M)
	local s = p:sub("Awning", CF(x, y, z))
	local top, out = 0, 0
	for _, q in { a1, a2 } do
		local run, drop = 2 * math.cos(math.rad(q)), 2 * math.sin(math.rad(q))
		s:slope(0, top, out, 8, run, drop, 0.5, 0, M, "Plain", { solid = false, tag = "Theme_Awning" })
		for _, k in { -1.5, 1.5 } do s:slope(k, top + 0.08, out, 1, run, drop, 0.5, 0, trim, "Plain", { solid = false, shadow = false }) end
		top, out = top - drop, out + run
	end
	-- the stripes end in round tips. They lie in the cloth, so only their lower halves show. A gold cord covers the seam
	local seam = CF(0, top, out) * rx(a2)
	for k = -2, 2 do
		local cloth = k % 2 == 0
		s:cylCF(seam * CF(k * 1.5, -0.25, 0) * rz(90), cloth and 2 or 1.2, cloth and 0.4 or 0.44, cloth and M or trim, "Smooth", { solid = false, shadow = false, tag = cloth and "Theme_Awning" or nil })
	end
	s:part(seam * CF(0, -0.2, -0.1), V(8.1, 0.75, 0.3), accent, "Smooth", { solid = false, shadow = false, keep = true })
end
-- a tall lit window with curtains: round at the top, or straight with a little golden gable. (x, y) = middle of its foot, z = face of the wall
local function window(p, x, y, z, D, round)
	local s = p:sub("Tall window", CF(x, y, z))
	if round then
		s:box(0, 0, 0, 5, 3.5, 1, trim, "Smooth", DECO)
		s:cylZ(0, 3.5, -0.05, 5, 1, trim, "Smooth", DECO)
		s:box(0, 0, 0.15, 4, 3.5, 1, C.lamp, "Neon", GLOW)
		s:cylZ(0, 3.5, 0.1, 4, 1, C.lamp, "Neon", GLOW)
		s:box(0, 5.4, 0.2, 0.8, 1.1, 1.2, accent, "Smooth", DECO) -- the keystone reaches up to the golden line under the cornice
	else
		s:box(0, 0, 0, 5, 5, 1, trim, "Smooth", DECO)
		s:box(0, 0, 0.15, 4, 4.5, 1, C.lamp, "Neon", GLOW)
		s:part(CF(0, 5.2, 0.1) * rz(45), V(1.7, 1.7, 1), accent, "Smooth", DECO) -- only its upper half shows
		s:box(0, 4.7, 0.3, 6, 0.5, 1.2, trim, "Smooth", DECO)
	end
	for _, k in { -1, 1 } do s:box(k * 1.55, 0, 0.25, 0.9, 3.7, 1, D, "Smooth", DECO) end
	s:box(0, 0, 0.32, 0.3, round and 5.4 or 4.8, 0.9, trim, "Smooth", bump(0.3))
	s:box(0, 3.55, 0.35, 4.5, 0.3, 0.9, trim, "Smooth", bump(0.3))
end
-- a balcony that stands on the white belt. Low, and the flowers grow in the handrail: seen from the street nothing else hides the tall window. (x, y, z) = middle of its back edge
local function balcony(p, x, y, z, cols)
	local s = p:sub("Balcony", CF(x, y, z))
	s:box(0, 0, 1, 6.5, 0.5, 2, trim, "Smooth", SOFT)
	for _, k in { -1, 1 } do
		s:box(k * 3, 0.5, 1.6, 0.5, 1.5, 0.5, trim, "Smooth", DECO)
		s:box(k * 3, 1.3, 0.7, 0.4, 0.4, 1.4, accent, "Smooth", DECO)
	end
	for k = 0, 3 do s:box(k * 1.2 - 1.8, 0.5, 1.6, 0.4, 0.9, 0.4, trim, "Smooth", DECO) end
	s:box(0, 1.3, 1.6, 5.5, 0.5, 0.75, accent, "Smooth", SOFT)
	s:box(0, 1.7, 1.6, 5.2, 0.4, 0.8, C.grassDark, "Leaf", DECO)
	for k = -2, 2 do s:ball(k * 1.1, 1.95 + k % 2 * 0.15, 1.7, 0.9, cols[(k + 2) % #cols + 1], "Smooth", DECO) end
end
-- a round window in the steep roof. cf = middle of its front, d = its size
local function eye(p, cf, d)
	local s, g = p:sub("Round window", cf), d - 0.8
	s:cylZ(0, 0, -1.25, d, 2.5, trim, "Smooth", SOFT)
	s:cylZ(0, 0, -0.9, g, 2, C.lamp, "Neon", GLOW)
	s:box(0, -g / 2, 0.05, 0.3, g, 0.3, trim, "Smooth", bump(0.3))
	s:box(0, -0.15, 0.07, g, 0.3, 0.3, trim, "Smooth", bump(0.3))
	s:box(0, d / 2 - 0.15, -0.1, 0.8, 0.8, 0.6, accent, "Smooth", DECO)
end
-- a little house in the steep roof. cf = middle of its front, at the bottom
local function dormer(p, cf, D)
	local s = p:sub("Dormer", cf)
	s:box(0, 0, -1.25, 3, 2.4, 2.5, trim, "Smooth", SOFT)
	s:part(CF(0, 2.4, -1.3) * rz(45), V(2.1, 2.1, 2.5), trim, "Smooth", DECO) -- its lower half is hidden in the house
	for _, q in { -90, 90 } do s:slope(0, 4.3, -1.15, 2.8, 2, 2, 0.4, q, D, "Smooth", { solid = false }) end
	s:box(0, 0.4, 0, 1.8, 2.1, 0.3, C.lamp, "Neon", GLOW)
	s:box(0, 0.4, 0.1, 0.3, 2.1, 0.3, trim, "Smooth", bump(0.3))
	s:ball(0, 4.3, 0.1, 0.8, accent, "Smooth", DECO)
end
-- four corner wedges make a pointed roof. (x, y, z) = middle of its foot
local function spire(p, x, y, z, w, h, D)
	for i = 0, 3 do
		local dx, dz = i < 2 and 1 or -1, (i == 0 or i == 3) and 1 or -1
		p:corner(x + dx * w / 4, y, z + dz * w / 4, w / 2, h, w / 2, i * 90, D, "Roof", SOFT)
	end
end

------------------------------------------------------------------ the shop
function ShopBoutique.build(parent, origin, o)
	local M = C[o.color] or C.red
	local D, L, P = shade(M, 0.72), shade(M, 1.35), shade(M, 1.72) -- dark, light, pastel
	local wallCol, mat = o.wallColor or shade(M, 1.12), o.wall or "Brick"
	local W = { tag = "Theme_Wall" }
	local style = o.style or 1
	local side = (o.n or 1) <= 4 and -1 or 1 -- where the players come from
	accent = o.color == "yellow" and C.goldDark or C.gold -- on yellow walls nobody sees bright gold
	local flowers = ({ { trim, C.yellow, L }, { C.yellow, trim, C.orange }, { C.pink, trim, C.yellow } })[((o.n or 1) - 1) % 3 + 1]
	local b = Kit.new("Shop " .. (o.n or 1), parent, origin)
	b.model:SetAttribute("Plot", o.n or 1)
	b.model:SetAttribute("Color", o.color)
	b.model:SetAttribute("Level", 3)
	CollectionService:AddTag(b.model, "ShopBuilding")

	------------------------------------------------ ground floor
	local base = b:sub("Base")
	base:box(0, 0, -1, 30, 0.45, 24, D, "Smooth") -- ends with the stone at the front, so no coloured lip lies in the way
	base:box(0, 0, -0.5, 28, 1, 23, trim, "Plain")
	base:box(0, 0, 12.5, 18, 0.6, 3, trim, "Plain") -- front step
	base:box(0, 0.6, 0, 24, 0.5, 22, L, "Plain", { shadow = false, tag = "Theme_Floor" })
	for x = 0, 5 do for z = -1, 3 do
		-- the white squares lie a hair higher. Column 1 lies under the carpet
		if (x + z) % 2 == 0 and x ~= 1 then base:box(x * 4 - 10, 0.66, 5 - z * 4, 4, 0.5, 4, trim, "Plain", { shadow = false }) end
	end end
	-- a gold edge in front of floor and step: without it white runs into white, and nobody sees where to go up
	base:box(0, 0.7, 11.15, 22.4, 0.4, 0.3, accent, "Smooth", bump(0.35))
	base:box(0, 0.22, 14.15, 18.2, 0.38, 0.3, accent, "Smooth", bump(0.35))

	------------------------------------------------ walls of the shop room
	local w = b:sub("Walls")
	w:span(-13, 1, -12, 13, 18, -11, wallCol, mat, W)
	for _, s in { -1, 1 } do
		-- side wall with a real window hole (6 wide, 6 high)
		w:span(s * 13, 1, -11, s * 12, 5, 5, wallCol, mat, W)
		w:span(s * 13, 11, -11, s * 12, 18, 5, wallCol, mat, W)
		w:span(s * 13, 5, -11, s * 12, 11, -6, wallCol, mat, W)
		w:span(s * 13, 5, 0, s * 12, 11, 5, wallCol, mat, W)
		w:span(s * 12.7, 5, -6, s * 12.3, 11, 0, C.glass, "Glass", { solid = true, shadow = false, t = 0.55 })
		for _, z in { -6.3, 0.3 } do w:box(s * 12.5, 4.4, z, 1.8, 7.2, 0.9, trim, "Smooth", bump(0.9)) end
		w:box(s * 12.5, 11, -3, 1.8, 0.9, 7.2, trim, "Smooth", bump(0.9))
		w:box(s * 12.6, 4.2, -3, 2.4, 0.8, 8, trim, "Smooth", bump(0.8))
		w:box(s * 12.5, 5, -3, 0.5, 6, 0.4, trim, "Smooth", bump(0.5))
		-- everybody sees these sides from the gardens: a stone foot, corner posts, an awning and flowers at the window
		w:span(s * 12.5, 1, -10, s * 13.5, 2, 5, C.stoneDark, "Plain", DECO)
		w:box(s * 12.5, 1, -11.5, 3, 1, 3, trim, "Plain", { solid = true })
		w:box(s * 12.5, 2, -11.5, 2, 16, 2, trim, "Plain", { solid = true })
		local q = w:sub("Side window", CF(s * 13, 0, -3) * ry(s * 90))
		awning(q, 0, 14.6, 0, 32, 64, M) -- steeper than at the front: the plot ends 3 studs from the wall
		q:box(0, 3, 0.85, 7.2, 1.2, 1.3, trim, "Smooth", SOFT)
		q:box(0, 4.1, 0.85, 7, 0.3, 1, C.grassDark, "Leaf", DECO)
		for k = 0, 3 do q:ball(k * 1.6 - 2.4, 4.5 + k % 2 * 0.15, 0.9, 1.2, flowers[k % 3 + 1], "Smooth", DECO) end
		-- a white post ends the wall, a low wall with a golden rail closes the gap to the column
		w:span(s * 11.5, 1, 5, s * 13.5, 15, 5.5, trim, "Smooth", bump(0.5))
		w:box(s * 12.5, 1, 6.75, 1, 3, 2.5, trim, "Smooth", { solid = true })
		w:box(s * 12.5, 4, 6.8, 1.6, 0.4, 2.6, accent, "Smooth", DECO)
		-- slender column with a gold head and a lantern
		w:box(s * 12.75, 1, 9, 3, 1, 3, trim, "Plain", { solid = true })
		w:cyl(s * 12.75, 2, 9, 2.6, 0.5, accent, "Smooth", DECO)
		w:cyl(s * 12.75, 2.5, 9, 2, 10, trim, "Plain", { solid = true })
		w:cyl(s * 12.75, 12.5, 9, 2.4, 1, accent, "Smooth", DECO)
		w:cyl(s * 12.75, 13.5, 9, 2.8, 0.5, accent, "Smooth", DECO)
		w:box(s * 12.75, 14, 9, 3, 0.55, 3, trim, "Smooth", SOFT)
		w:box(s * 12.75, 11.8, 10.7, 0.4, 0.4, 1.6, accent, "Smooth", DECO)
		w:cyl(s * 12.75, 11.3, 11.2, 1, 0.5, accent, "Smooth", DECO)
		w:ball(s * 12.75, 10.6, 11.2, 1.6, C.lamp, "Neon", LAMP) -- high enough to leave the number sign beside it alone
		-- inside: coloured lower panel and rail
		w:span(s * 12, 1, -11, s * 11.5, 4, 5, M, "Plain", DECO)
		w:span(s * 12, 4, -11, s * 11.25, 4.5, 5, trim, "Smooth", DECO)
	end
	w:span(-12, 1, -11, 12, 4, -10.5, M, "Plain", DECO)
	w:span(-12, 4, -11, 12, 4.5, -10.25, trim, "Smooth", DECO)
	-- upper half inside in a warm cream, the same in every shop: goods in all colours stand out in front of it
	local inner = Color3.fromRGB(255, 236, 196)
	local IN = { solid = false, shadow = false, tag = "Theme_InnerWall" }
	w:span(-12, 4.5, -11, 12, 16.5, -10.8, inner, "Plain", IN)
	w:span(1.2, 15.4, -10.9, 12, 15.8, -10.5, accent, "Smooth", bump(0.4))
	for _, s in { -1, 1 } do
		w:span(s * 12, 4.5, -11, s * 11.8, 16.5, -6, inner, "Plain", IN) -- whole studs, the window frame hides the joints
		w:span(s * 12, 11.5, -6, s * 11.8, 16.5, 0, inner, "Plain", IN)
		w:span(s * 12, 4.5, 0, s * 11.8, 16.5, 5, inner, "Plain", IN)
		w:span(s * 11.9, 15.4, -11, s * 11.5, 15.8, 5, accent, "Smooth", bump(0.4))
	end

	------------------------------------------------ sign band and awnings, one under every window
	local f = b:sub("Front")
	f:span(-14, 15, 5, 14, 18, 10, M, "Plain", { tag = "Theme_Sign" })
	f:span(-14.5, 14.5, 4.75, 14.5, 15.05, 10.35, trim, "Smooth", bump(0.5, true))
	f:span(-11, 14.4, 5.5, 11, 14.6, 10.5, P, "Plain", DECO) -- everybody who comes in looks up at it: a calm ceiling with whole studs
	f:box(0, 15.25, 10.4, 17, 2.5, 1.06, C.ink, "Smooth", bump(0.5)) -- thick: the golden frame that the game lays round it has a crown, and this way it stands before the balcony, not in it
	f:text(CF(0, 16.5, 11), 16, 2.2, "OPENING SOON", { name = "OwnerName", color = C.white, strokeW = 0.05 })
	for _, s in { -1, 1 } do -- the shop number, painted: from blocks a 6 and an 8 looked like an E on the other side of the square
		f:cylZ(s * 11.5, 16.5, 10.1, 3, 0.4, accent, "Smooth", DECO)
		f:cylZ(s * 11.5, 16.5, 10.2, 2.5, 0.4, C.navy, "Smooth", DECO)
		f:text(CF(s * 11.5, 16.5, 10.44), 2.4, 2.6, tostring(o.n or 1), { name = "Number", strokeW = 0.04, pad = 0 })
	end
	for x = -8.5, 8.5, 8.5 do awning(f, x, 14.6, 10.2, 8, 38, M) end

	------------------------------------------------ second floor
	local u = b:sub("Upper floor")
	u:span(-14.5, 18, -12.5, 14.5, 19, 10.5, trim, "Plain", SOFT)
	u:span(-13, 19, -12, 13, 26, 9, wallCol, mat, W)
	for x = -8.5, 8.5, 8.5 do
		window(u, x, 19.5, 9, D, style <= 2)
		balcony(u, x, 19, 9, flowers)
	end
	for _, s in { -1, 1 } do
		u:box(s * 4.25, 19, 9.1, 1.5, 5.5, 0.8, trim, "Smooth", SOFT)
		u:box(s * 4.25, 24.5, 9.2, 2, 1, 1, accent, "Smooth", DECO)
		for _, z in { -11.5, 8.5 } do
			u:box(s * 12.5, 19, z, 1.5, 5.5, 1.5, trim, "Smooth", SOFT)
			u:box(s * 12.5, 24.5, z, 2, 1, 2, accent, "Smooth", DECO)
		end
		for _, z in { -6.5, 3 } do -- two windows on every side
			local q = u:sub("Side window", CF(s * 13, 19.8, z) * ry(s * 90))
			q:box(0, 0, 0, 4, 5, 0.8, trim, "Smooth", DECO)
			q:box(0, 0.5, 0.1, 3, 4, 0.8, D, "Smooth", DECO) -- the cloth
			q:box(0, 0.5, 0.15, 1.6, 4, 0.8, C.lamp, "Neon", GLOW)
			q:box(0, 0.5, 0.2, 0.3, 3.9, 0.9, trim, "Smooth", bump(0.3))
			q:box(0, 5, 0.3, 4.8, 0.6, 1.2, accent, "Smooth", DECO)
			q:box(0, -0.6, 0.3, 4.8, 0.6, 1.2, trim, "Smooth", DECO)
		end
	end
	u:span(-13.75, 25.5, -12.25, 13.75, 26, 9.75, accent, "Smooth", bump(0.5))
	u:span(-14.5, 26, -12.5, 14.5, 27, 10.5, trim, "Plain", SOFT)

	------------------------------------------------ steep roof. It begins inside the house, 7.5 up and 2.8 back: the slope is 8 long, four whole rows of tiles, and three of them show
	local r = b:sub("Roof")
	local R, H, Y = 2.8, 7.5, 25
	for _, q in { { 0, 9, 26, 0 }, { 0, -12, 26, 180 }, { 13, -1.5, 21, 90 }, { -13, -1.5, 21, 270 } } do
		local at = CF(q[1], 0, q[2]) * ry(q[4]) * CF(0, 0, -R / 2)
		r:wedge(at.X, Y, at.Z, q[3] - 2 * R, H, R, q[4], D, "Roof", SOFT)
	end
	for i = 0, 3 do
		local dx, dz = i < 2 and 1 or -1, (i == 0 or i == 3) and 1 or -1
		local x, z = dx * 13, dz > 0 and 9 or -12
		r:corner(x - dx * R / 2, Y, z - dz * R / 2, R, H, R, i * 90, D, "Roof", SOFT)
		r:beam(V(x, Y, z), V(x - dx * R, Y + H, z - dz * R), 0.5, 0.5, trim, "Smooth", bump(0.5))
	end
	r:span(-10.7, 32.5, -9.7, 10.7, 33, 6.7, trim, "Smooth", SOFT)
	r:box(0, 33, 6.4, 20.8, 0.4, 0.4, accent, "Smooth", bump(0.4))
	for _, s in { -1, 1 } do
		r:box(s * 10.4, 33, -1.5, 0.4, 0.4, 15.6, accent, "Smooth", bump(0.4))
		r:ball(s * 10.4, 33.7, -9.4, 1.2, accent, "Smooth", DECO)
		if style ~= 3 then r:ball(s * 10.4, 33.7, 6.4, 1.2, accent, "Smooth", DECO) end -- there the towers have their own
		if style <= 2 then eye(r, CF(s * 12.7, 29.6, -1.5) * ry(s * 90), 3.2) else dormer(r, CF(s * 12.9, 27, -1.5) * ry(s * 90), D) end
	end
	-- four different roof lines, so the street never repeats side by side. All of them rise over the word
	local top = 34
	if style == 1 then
		local long = #(o.name or "") > 4 -- a long word leaves less room beside it
		for _, s in { -1, 1 } do eye(r, CF(s * (long and 9.7 or 9), 29.6, 8.6), long and 2.6 or 3.2) end
		for k = -4, 4 do -- the crest grows towards the middle
			local d = 1.4 - math.abs(k) * 0.13
			r:part(CF(k * 2.2, 33.2 + d / 2, 6.4) * rz(45), V(d, d, 0.4), accent, "Smooth", DECO)
		end
	elseif style == 3 then
		for _, s in { -1, 1 } do
			local x = s * 12
			r:box(x, 27, 7, 4, 4, 4, wallCol, mat, { solid = false, tag = "Theme_Wall" })
			r:box(x, 31, 7, 5, 0.5, 5, trim, "Smooth", SOFT)
			spire(r, x, 31.5, 7, 4.5, 3, D)
			r:ball(x, 34.4, 7, 1, accent, "Smooth", DECO)
			for _, a in { 0, s * 90 } do -- lit to the front and to the side
				local q = r:sub("Tower window", CF(x, 27.9, 7) * ry(a))
				q:box(0, 0, 2, 2, 2.2, 0.3, C.lamp, "Neon", GLOW)
				q:box(0, 0, 2.1, 0.3, 2.1, 0.3, trim, "Smooth", bump(0.3))
			end
		end
	else -- the front wall goes on through the roof and carries the word. On top of it a gable with a round window
		top = 34.5
		r:span(-10.5, 27, 7, 10.5, 31, 9, wallCol, mat, { solid = false, tag = "Theme_Wall" })
		r:box(0, 31, 8.1, 22, 0.5, 3, trim, "Smooth", bump(0.5, true))
		if style == 2 then -- the lower half of the disc is hidden in the wall
			r:cylZ(0, 27.7, 7.8, 14, 1.8, trim, "Plain", SOFT)
			r:cylZ(0, 27.7, 7.9, 12, 1.8, M, "Plain", { solid = false, tag = "Theme_Sign" })
		else
			for _, s in { -1, 1 } do
				r:wedge(s * 4, 31.3, 7.9, 1.8, 3.2, 8, s * 90, wallCol, mat, { solid = false, tag = "Theme_Wall" })
				r:slope(0, 34.9, 8, 2.4, 8.9, 3.8, 0.6, s * 90, trim, "Smooth", { solid = false })
			end
		end
		r:part(CF(0, 34.6, 8) * rz(45), V(0.9, 0.9, 2.6), accent, "Smooth", DECO)
		r:cylZ(0, 32.6, 8.4, 2, 1, accent, "Smooth", DECO)
		r:cylZ(0, 32.6, 8.5, 1.3, 1, C.lamp, "Neon", GLOW)
	end
	r:cyl(0, 33, -0.3, 11, top - 33, trim, "Plain", SOFT) -- lifts the giant item over the roof line
	b:marker("RoofSlot", 0, top, -0.3, 0, { Scale = 1 })
	-- thin letters: seen from close below or from the side, thick ones close their own holes
	if o.name then b:letters(o.name, CF(0, 29.1, 9.9), 0.7, 0.4, trim, "Smooth", { back = C.ink, name = "BigSign", shadow = false }) end

	------------------------------------------------ inside
	local i = b:sub("Inside")
	-- counter: the same size and place in every level. A thick white stone on top, a gold edge below it
	i:box(4, 1, 4, 13, 0.5, 3.5, D, "Smooth", SOFT)
	i:box(4, 1, 4, 12, 3, 3, M, "Plain", { solid = true, tag = "Theme_Counter" })
	for _, x in { 0, 4, 8 } do i:box(x, 1.5, 4, 3, 2, 3.2, trim, "Plain", DECO) end -- they show on both sides
	i:box(4, 3.25, 4, 12.25, 0.25, 3.5, accent, "Smooth", DECO)
	i:box(4, 3.5, 4, 13, 1, 4, trim, "Plain", { solid = true })
	Parts.desk(i, M)
	Parts.spots(b)
	b:marker("OpenSpot", -8.5, 12.9, 14.5, 0) -- here an OPEN sign lies on the edge of the left awning when the owner has one (Client/World)

	-- a wall of shelves: twelve places, white wood with gold edges, and a cupboard below. It ends left of the owner: behind his back are only flat things, so nothing hangs in the camera
	i:box(-5.5, 1.2, -9.7, 12, 3.3, 2.4, trim, "Smooth", { solid = true })
	for k = 1, 4 do i:box(-13 + k * 3, 1.8, -8.5, 2.4, 2.4, 0.3, M, "Smooth", DECO) end
	i:box(-5.5, 3, -8.4, 11, 0.2, 0.3, accent, "Smooth", DECO)
	for _, x in { -11.75, 0.75 } do i:box(x, 1.2, -9.75, 0.5, 14.8, 2.7, D, "Smooth", { solid = true }) end -- solid: the camera goes around it instead of looking at its back
	for row = 0, 2 do
		local y = 4.5 + row * 3.8
		i:box(-5.5, y, -9.75, 12, 0.5, 2.5, trim, "Smooth", SOFT)
		i:box(-5.5, y - 0.04, -8.48, 12, 0.5, 0.14, D, "Smooth", DECO) -- dark, so the yellow price tags stand out
		for k = 1, 4 do
			local n, x = row * 4 + k, -11.5 + (k - 0.5) * 3
			b:marker("ShelfSlot_" .. n, x, y + 0.5, -9.7, 0, { Slot = n, Scale = 0.2 })
			Kit.priceTag(i, x, y - 0.35, -8.42, 1.8, 0.9, 0.7)
		end
	end
	-- a certificate in a golden frame
	i:box(3, 6.2, -10.85, 4, 4.4, 0.3, accent, "Smooth", FLAT)
	i:box(3, 6.45, -10.75, 3.5, 3.9, 0.3, C.cream, "Smooth", FLAT)
	i:text(CF(3, 9.1, -10.56), 3.4, 2.2, "VERY\nHONEST*", { lines = 2, stroke = false, color = C.navy, pad = 0.02 })
	i:text(CF(3, 7.2, -10.56), 3.3, 1.4, "*says\nmy mom", { lines = 2, stroke = false, color = C.curtain, pad = 0.02 })
	-- double door to the back room
	i:box(8.5, 1, -10.8, 6, 9, 0.7, trim, "Smooth", FLAT)
	for _, x in { -1, 1 } do
		i:box(8.5 + x * 1.25, 1.2, -10.5, 2.4, 8.4, 0.5, M, "Smooth", FLAT)
		i:box(8.5 + x * 1.25, 5, -10.4, 1.6, 4, 0.5, trim, "Smooth", FLAT)
		i:box(8.5 + x * 0.3, 3.7, -10.2, 0.3, 0.8, 0.5, accent, "Smooth", DECO)
	end
	i:box(8.5, 10.5, -10.6, 7.2, 1.8, 0.5, C.ink, "Smooth", FLAT)
	i:text(CF(8.5, 11.4, -10.3), 6.6, 1.5, "BACK ROOM", { color = C.gold, strokeW = 0.04 })
	b:marker("DoorBack", 8.5, 1.2, -8, 0)
	-- three show stands for the favourites: two along the wall like in the Corner Shop, one at the front corner for the people on the street
	for k, q in { { -9.7, -4.5, 90 }, { -9.7, 1.5, 90 }, { -9.9, 6.9, 0 } } do
		local x, z = q[1], q[2]
		i:box(x, 1, z, 3, 0.5, 3, accent, "Smooth", SOFT)
		i:box(x, 1.5, z, 2, 2, 2, trim, "Plain", { solid = true })
		i:box(x, 3.5, z, 3, 0.5, 3, M, "Plain", SOFT)
		i:box(x, 4, z, 2.3, 0.3, 2.3, (o.color == "red" or o.color == "pink") and trim or C.curtain, "Smooth", DECO)
		b:marker("PedestalSlot_" .. k, x, 4.3, z, q[3], { Slot = k, Scale = 0.3 })
	end
	i:box(-9.9, 1.9, 7.9, 1.8, 1.2, 0.3, C.ink, "Smooth", DECO)
	i:text(CF(-9.9, 2.5, 8.07), 1.7, 1.1, "NOT FOR\nSALE!", { lines = 2, stroke = false, color = C.gold, pad = 0.02, dist = 90 })
	-- a round tree in a white pot at the other front corner
	i:box(11, 1, 7, 2, 1.6, 2, trim, "Smooth", { solid = true })
	i:box(11, 2.4, 7, 2.3, 0.4, 2.3, accent, "Smooth", DECO)
	i:box(11, 2.8, 7, 0.4, 1.6, 0.4, C.woodDark, "Smooth", DECO)
	i:ball(11, 5, 7, 2.4, C.grassDark, "Smooth", DECO)
	i:ball(11, 6.7, 7, 1.6, shade(C.grassDark, 1.16), "Smooth", DECO)
	-- a carpet with gold edges leads from the street to the shelves
	for _, q in { { 0.6, 14.35, 3 }, { 1.16, 11.35, 19 } } do -- height of the ground, front end, length
		i:span(-8.2, q[1] - 0.34, q[2] - q[3] - 0.2, -4.8, q[1] + 0.06, q[2], accent, "Smooth", bump(0.2))
		i:span(-8, q[1] - 0.2, q[2] - q[3] + 0.05, -5, q[1] + 0.13, q[2] + 0.05, M, "Smooth", DECO)
	end
	-- curtains at the side windows
	for _, s in { -1, 1 } do
		i:box(s * 11.6, 11.2, -3, 0.6, 1, 8.4, accent, "Smooth", DECO)
		for _, z in { -6.3, 0.3 } do i:box(s * 11.55, 4.6, z, 0.6, 6.6, 1.2, L, "Smooth", DECO) end -- soft: a wide thing on a stand may touch them
	end
	-- a light ceiling with a hollow for the chandelier: nothing hangs lower than y = 14
	i:span(-12, 16, 3, 12, 18, 5, C.cream, "Plain", DECO)
	i:span(-12, 16, -11, 12, 18, -7, C.cream, "Plain", DECO)
	for _, s in { -1, 1 } do
		i:span(s * 5, 16, -7, s * 12, 18, 3, C.cream, "Plain", DECO)
		i:box(s * 5, 15.8, -2, 0.4, 0.4, 10.4, accent, "Smooth", bump(0.4))
		i:box(0, 15.8, -2 + s * 5, 9.6, 0.4, 0.4, accent, "Smooth", bump(0.4))
	end
	i:span(-5, 17.8, -7, 5, 18, 3, P, "Plain", DECO)
	local c = i:sub("Chandelier", CF(0, 14.5, -2))
	c:cyl(0, 1, 0, 0.5, 2.5, accent, "Smooth", DECO)
	c:ball(0, 0.45, 0, 1.4, accent, "Smooth", DECO)
	for k = 0, 2 do c:part(ry(k * 60) + V(0, 0.5 + k * 0.02, 0), V(6.3, 0.35, 0.4), accent, "Smooth", DECO) end
	for k = 0, 5 do
		local at = ry(k * 60) * CF(3, 0, 0)
		local g = c:ball(at.X, 1.2, at.Z, 1.2, C.lamp, "Neon", LAMP)
		c:ball(at.X, 0.05, at.Z, 0.7, C.sky, "Smooth", DECO)
		if k == 0 then CollectionService:AddTag(b:light(g, 28, 1.1, Color3.fromRGB(255, 236, 200)), "ShopLight") end
	end

	------------------------------------------------ outside details
	local e = b:sub("Outside")
	-- on the side of the arriving players: the shop's own big thing and a number sign across the street. On the other side the drawing of the next shop, with flowers at its feet
	local Props = script.Parent:FindFirstChild("ShopProps") and require(script.Parent.ShopProps)
	if Props and Props[o.item] then
		Props[o.item](e, CF(side * 12.5, 0.1, 13.2) * ry(side * 20), M)
	else
		e:planter(side * 12.5, 0.1, 13, 4, 3, M, { trim, C.yellow, L })
	end
	local q = e:sub("Next", CF(-side * 13, 0.1, 12.4) * ry(-side * 8))
	Parts.blueprint(q, CF(), 4, M)
	q:box(0, 0, 1, 5, 1, 2, trim, "Plain", { solid = true })
	q:box(0, 0.9, 1, 4.2, 0.3, 1.2, C.grassDark, "Leaf", DECO)
	for k, col in flowers do q:bloom(CF((k - 2) * 1.5, 1.25, 1 + k % 2 * 0.3) * CFrame.Angles(0.4, k, 0), col) end
	e:box(side * 14.3, 10.5, 10.7, 0.5, 0.5, 5, accent, "Smooth", DECO)
	e:box(side * 13.9, 10.55, 9, 0.7, 0.4, 0.5, accent, "Smooth", DECO) -- holds the arm on the column
	e:box(side * 14.3, 10, 11.8, 0.25, 0.5, 0.25, accent, "Smooth", DECO)
	e:cylX(side * 14.3, 8.5, 11.8, 3.2, 0.5, accent, "Smooth", SOFT)
	e:cylX(side * 14.3, 8.5, 11.8, 2.7, 0.7, M, "Smooth", DECO)
	for _, yaw in { 90, -90 } do e:text(CF(side * 14.3, 8.5, 11.8) * ry(yaw) * CF(0, 0, 0.38), 2, 2.2, tostring(o.n or 1), { strokeW = 0.06 }) end

	-- the giant item on the roof. Built last, and only when the caller wants one
	if o.roof then require(script.Parent.Collection).place(b, o.roof, CF(0, top, -0.3), 13, 11, 13, { full = true }) end
	return b
end

return ShopBoutique
