--[[
	REAL OR FAKE - one big thing in front of every shop, 4 to 6 studs high.
	The giant item on the roof is off the screen when you walk in the street. This one stands at eye level, so every player
	knows their own shop at once: key = ROBO, card boxes = CARDS, bath tub = DUCKY, crown = CROWN, shoe boxes = KICKS,
	toy chest = TEDDY, camera = SNAP, arcade machine = PIXEL.
	Props[item](builder, cf, colour of the shop)   cf = middle of its foot, front +Z. Footprint 4 x 3.4
]]
local Kit = require(script.Parent.Kit)
local C, c, shade = Kit.C, Kit.c, Kit.shade
local Props = {}
local V, CF = Vector3.new, CFrame.new
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local BODY = { solid = true }
local function ry(d) return CFrame.Angles(0, math.rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, math.rad(d)) end
local function rx(d) return CFrame.Angles(math.rad(d), 0, 0) end

local function foot(b, name, cf, M)
	local s = b:sub(name, cf)
	s:box(0, 0, 0, 4, 1, 3.4, shade(M, 0.72), "Plain", BODY)
	s:box(0, 1, 0, 4.4, 0.4, 3.8, C.white, "Smooth", SOFT)
	return s:sub("Top", CF(0, 1.4, 0))
end
local function star(s, x, y, z, d, col)
	for i, a in { 0, 45 } do s:part(CF(x, y, z + i * 0.02) * rz(a), V(d, d, 0.16), col, "Smooth", DECO) end
end

function Props.robot(b, cf, M) -- a giant wind-up key
	local s = foot(b, "Prop key", cf, M)
	s:box(0, 0, 0, 1.8, 0.6, 1.8, C.navy, "Smooth", SOFT)
	s:cyl(0, 0.6, 0, 0.9, 1.7, C.gold, "Smooth", SOFT)
	s:box(0, 2, 0, 1.2, 0.5, 1.2, C.goldDark, "Smooth", DECO)
	for _, x in { -1.05, 1.05 } do
		s:cylZ(x, 3.55, 0, 2.2, 0.8, C.gold, "Smooth", SOFT)
		s:cylZ(x, 3.55, 0, 1.1, 0.9, M, "Smooth", DECO) -- in black they looked like the eyes of an owl
	end
	s:box(0, 2.5, 0, 0.9, 1.7, 0.7, C.gold, "Smooth", DECO)
end

function Props.card(b, cf, M) -- a stack of booster boxes and three cards
	local s = foot(b, "Prop card boxes", cf, M)
	for i, q in { { C.red, 6, 3.3 }, { C.blue, -9, 3.1 }, { C.royal, 12, 2.9 } } do
		local k = s:sub("Box" .. i, CF(0, (i - 1) * 1.2, 0) * ry(q[2]))
		k:box(0, 0, 0, q[3], 1.2, 2.4, q[1], "Smooth", { solid = true, turn = true })
		k:box(0, 0.9, 0, q[3] + 0.06, 0.18, 2.46, C.white, "Smooth", DECO)
		star(k, 0, 0.45, 1.22, 0.55, C.yellow)
	end
	for i, q in { { -0.75, 16, C.pink }, { 0, 0, C.cream }, { 0.75, -16, C.teal } } do
		local k = s:sub("Card" .. i, CF(q[1], 4.35, 0.1 * i) * rz(q[2]))
		k:box(0, -0.95, 0, 1.25, 1.8, 0.12, C.white, "Smooth", DECO)
		k:box(0, -0.8, 0.05, 1, 1.5, 0.12, q[3], "Smooth", DECO)
	end
end

function Props.duck(b, cf, M) -- a bath tub with three ducks
	local s = b:sub("Prop bath tub", cf)
	for _, x in { -1.3, 1.3 } do for _, z in { -0.9, 0.9 } do s:box(x, 0, z, 0.6, 0.6, 0.6, C.gold, "Smooth", DECO) end end
	s:box(0, 0.5, 0, 4, 1.9, 3, C.white, "Smooth", BODY)
	s:box(0, 2.2, 0, 4.5, 0.4, 3.5, C.white, "Smooth", SOFT)
	s:box(0, 1.1, 0, 4.08, 0.5, 3.08, M, "Smooth", DECO)
	s:box(0, 2.3, 0, 3.7, 0.4, 2.7, C.water, "Plain", DECO)
	for i, q in { { -1.15, 0.5, 20, 1 }, { 1.15, 0.55, -24, 1 }, { 0, -0.5, 4, 1.45 } } do
		local d = s:sub("Duck" .. i, CF(q[1], 2.6, q[2]) * ry(q[3]))
		local k, BEAK = q[4], c(255, 122, 30)
		d:box(0, 0, -0.2 * k, 0.95 * k, 0.6 * k, 1.25 * k, C.yellow, "Smooth", DECO)
		d:box(0, 0.4 * k, -0.85 * k, 0.55 * k, 0.45 * k, 0.35 * k, C.yellow, "Smooth", DECO)
		d:box(0, 0.5 * k, 0.15 * k, 0.72 * k, 0.95 * k, 0.72 * k, C.yellow, "Smooth", DECO)
		d:box(0, 0.72 * k, 0.72 * k, 0.5 * k, 0.2 * k, 0.55 * k, BEAK, "Smooth", DECO)
		for _, x in { -0.24, 0.24 } do d:box(x * k, 1.02 * k, 0.5 * k, 0.15 * k, 0.2 * k, 0.08 * k, C.ink, "Smooth", DECO) end
	end
	for _, q in { { -1.75, 2.8, -0.9, 0.7 }, { -1.3, 2.85, -1.1, 0.5 }, { 1.7, 2.8, -0.8, 0.8 } } do s:ball(q[1], q[2], q[3], q[4], c(214, 240, 255), "Smooth", DECO) end
end

function Props.crown(b, cf, M) -- a crown on a cushion
	local s = foot(b, "Prop crown", cf, M)
	s:box(0, 0, 0, 2.2, 1.2, 2.2, C.white, "Plain", BODY)
	s:box(0, 1.2, 0, 2.9, 0.35, 2.7, C.gold, "Smooth", SOFT)
	s:box(0, 1.5, 0, 3, 0.7, 2.6, C.curtain, "Smooth", SOFT)
	for _, x in { -1.5, 1.5 } do for _, z in { -1.3, 1.3 } do s:ball(x, 1.75, z, 0.5, C.gold, "Smooth", DECO) end end
	s:cyl(0, 2.2, 0, 2.3, 0.75, C.gold, "Smooth", SOFT)
	s:cyl(0, 2.3, 0, 2.4, 0.2, C.goldDark, "Smooth", DECO)
	for i = 0, 5 do
		local a = math.rad(i * 60)
		s:part(CF(math.sin(a) * 0.95, 3.35, math.cos(a) * 0.95) * CFrame.Angles(0, a, 0), V(0.6, 0.9, 0.35), C.gold, "Smooth", DECO)
		s:ball(math.sin(a) * 0.95, 3.95, math.cos(a) * 0.95, 0.42, i % 2 == 0 and C.red or C.teal, "Smooth", DECO)
	end
	s:part(CF(0, 2.6, 1.12) * rz(45), V(0.5, 0.5, 0.25), C.red, "Smooth", DECO)
end

function Props.sneaker(b, cf, M, Goods) -- a leaning tower of shoe boxes
	local s = foot(b, "Prop shoe boxes", cf, M)
	for i, q in { { C.orange, C.white, 4, 0 }, { C.white, C.red, -10, 0.15 }, { C.navyLight, C.yellow, 8, -0.1 } } do
		local k = s:sub("Box" .. i, CF(q[4], (i - 1) * 1.15, 0) * ry(q[3]))
		k:box(0, 0, 0, 3.3, 0.85, 2, q[1], "Smooth", { solid = true, turn = true })
		k:box(0, 0.78, 0, 3.5, 0.37, 2.2, q[2], "Smooth", SOFT)
		k:box(-0.9, 0.2, 1.02, 0.9, 0.42, 0.1, C.cream, "Smooth", DECO)
	end
	if Goods and Goods.sneaker then Goods.sneaker(s, CF(0, 3.45, 0) * ry(24), 0.24, { low = true }) end
end

function Props.teddy(b, cf, M) -- an open toy chest
	local s = b:sub("Prop toy chest", cf)
	local D = shade(M, 0.72)
	s:box(0, 0, 0, 4, 2, 2.8, M, "Plain", BODY)
	for _, x in { -1.55, 1.55 } do s:box(x, 0, 0, 0.5, 2.1, 3, C.gold, "Smooth", DECO) end
	s:box(0, 1.85, 0, 4.3, 0.4, 3.1, D, "Smooth", SOFT)
	s:box(0, 0.95, 1.4, 0.8, 0.8, 0.3, C.gold, "Smooth", DECO)
	local lid = s:sub("Lid", CF(0, 2.2, -1.4) * rx(-68))
	lid:box(0, 0, 1.4, 4, 0.7, 2.8, M, "Plain", { solid = false, turn = true })
	for _, x in { -1.55, 1.55 } do lid:box(x, -0.05, 1.4, 0.5, 0.82, 2.9, C.gold, "Smooth", DECO) end
	-- a bear looks out
	local FUR, SNOUT = c(178, 108, 60), c(236, 196, 146)
	local t = s:sub("Bear", CF(-0.6, 2.1, 0.1) * ry(12))
	t:ball(0, 0.75, 0, 1.9, FUR, "Smooth", DECO)
	for _, x in { -0.75, 0.75 } do t:ball(x, 1.55, 0, 0.7, FUR, "Smooth", DECO); t:box(x * 0.45, 0.95, 0.78, 0.24, 0.3, 0.2, C.ink, "Smooth", DECO) end
	t:ball(0, 0.55, 0.72, 0.8, SNOUT, "Smooth", DECO)
	t:box(0, 0.62, 1.05, 0.3, 0.2, 0.15, C.ink, "Smooth", DECO)
	for _, x in { -1, 1 } do t:box(x * 0.75, 0, 1, 0.55, 0.4, 0.5, FUR, "Smooth", DECO) end
	-- ball and block beside it
	s:ball(1.15, 2.55, 0.35, 1.4, C.blue, "Smooth", DECO)
	s:cylX(1.15, 2.55, 0.35, 1.45, 0.3, C.white, "Smooth", DECO)
	s:part(CF(1.2, 2.7, -0.8) * ry(20) * rz(14), V(1, 1, 1), C.yellow, "Smooth", DECO)
end

function Props.camera(b, cf, M) -- an old camera on three legs
	local s = b:sub("Prop camera", cf)
	for i = 0, 2 do
		local a = math.rad(60 + i * 120)
		s:beam(V(math.sin(a) * 1.7, 0, math.cos(a) * 1.4), V(math.sin(a) * 0.25, 3.3, math.cos(a) * 0.25), 0.4, 0.4, C.wood, "Smooth", { solid = i == 1, shadow = true })
		s:box(math.sin(a) * 1.7, 0, math.cos(a) * 1.4, 0.6, 0.3, 0.6, C.navy, "Smooth", DECO)
	end
	s:cyl(0, 3.1, 0, 1.3, 0.5, C.gold, "Smooth", DECO)
	s:box(0, 3.6, 0, 3, 1.9, 1.5, M, "Smooth", BODY)
	s:box(0, 3.6, 0, 3.08, 0.7, 1.58, C.navy, "Smooth", DECO)
	s:box(0, 5.4, 0, 1.3, 0.5, 1, C.navy, "Smooth", DECO)
	s:cyl(-1, 5.5, 0, 0.6, 0.3, C.red, "Smooth", DECO)
	s:cylZ(0, 4.5, 0.9, 1.6, 0.6, C.gold, "Smooth", DECO)
	s:cylZ(0, 4.5, 1.05, 1.25, 0.6, C.ink, "Smooth", DECO)
	s:cylZ(0, 4.5, 1.15, 0.85, 0.6, C.glass, "Smooth", DECO)
	s:box(0.2, 4.6, 1.42, 0.25, 0.25, 0.1, C.white, "Smooth", DECO)
	s:box(1.1, 4.9, 0.72, 0.6, 0.45, 0.2, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
end

function Props.handheld(b, cf, M) -- an arcade machine
	local s = b:sub("Prop arcade machine", cf)
	local D = shade(M, 0.6)
	s:box(0, 0, -0.3, 2.6, 2.6, 2.6, M, "Plain", BODY)
	s:box(0, 2.6, -0.8, 2.6, 2.9, 1.6, M, "Smooth", BODY)
	for _, x in { -1.45, 1.45 } do
		s:box(x, 0, -0.3, 0.35, 2.8, 2.9, D, "Smooth", SOFT)
		s:box(x, 2.8, -0.75, 0.35, 2.9, 2, D, "Smooth", SOFT)
	end
	s:part(CF(0, 3.55, 0.1) * rx(-14), V(2.3, 1.9, 0.3), C.ink, "Smooth", DECO)
	s:part(CF(0, 3.55, 0.2) * rx(-14), V(1.95, 1.55, 0.3), c(28, 60, 74), "Neon", DECO)
	s:pixels({ ".#.#.", "#####", "#.#.#", "#####", "#...#" }, { ["#"] = c(150, 255, 120) }, CF(0, 3.58, 0.36) * rx(-14), 0.22, 0.12, "Neon", { shadow = false, name = "Alien" })
	s:box(0, 5, 0.15, 2.7, 0.8, 1, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
	s:letters("OOPS", CF(0, 5.4, 0.62), 0.12, 0.12, C.ink, "Smooth", { gap = 1, shadow = false })
	-- desk with stick and buttons
	s:part(CF(0, 2.7, 0.75) * rx(12), V(2.6, 0.35, 1.2), C.navy, "Smooth", DECO)
	s:cyl(-0.65, 2.8, 0.75, 0.18, 0.6, C.stone, "Smooth", DECO)
	s:ball(-0.65, 3.5, 0.75, 0.5, C.red, "Smooth", DECO)
	for i, col in { C.yellow, C.blue } do s:cyl(0.1 + i * 0.45, 2.75, 0.8, 0.36, 0.25, col, "Smooth", DECO) end
	s:box(0, 0.7, 1, 1.1, 1.2, 0.14, C.navy, "Smooth", DECO)
	s:box(0, 1.35, 1.05, 0.16, 0.4, 0.12, C.gold, "Smooth", DECO)
end

function Props.build(parent, origin) -- all eight in a row, for a look
	local Goods = script.Parent:FindFirstChild("Goods") and require(script.Parent.Goods)
	local b = Kit.new("Shop props", parent, origin)
	for i, q in { { "robot", C.red }, { "card", C.orange }, { "duck", C.teal }, { "crown", C.purple }, { "sneaker", C.blue }, { "teddy", C.pink }, { "camera", C.yellow }, { "handheld", C.green } } do
		Props[q[1]](b, CF((i - 4.5) * 6.5, 0, 0), q[2], Goods)
	end
	return b
end

return Props
