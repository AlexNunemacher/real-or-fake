--[[
	REAL OR FAKE - the visitors of the market, and the cardboard audience of the auction

	Visitors.make(parentBuilder, cf, { kind = "bear", seed = 3 }) -> the figure's own Kit builder (its .model is the finished Model)
		cf = middle between the feet on the ground, the front looks to +Z. At most 20 parts.
		kind = one of Visitors.KINDS. seed = 1, 2, 3 ... picks the outfit: seeds 1 to 8 give eight shirts and eight things to wear or carry,
		only 72 outfits later they repeat. wear = "balloon" and shirt = "teal" can also be set by hand.
	Visitors.cutout(parentBuilder, cf, n) -> a cardboard guest, n = 1 to 6. cf = its lower edge on the bench seat, front +Z. About 20 parts.
	Visitors.audience(parentBuilder)      -> six cardboard guests on the benches of the auction yard
	Visitors.build(parent)                -> the audience and eight visitors at their start points
	Visitors.show(parent, originCF)       -> showroom: twelve visitors, six cardboard guests

	The visitor's model (tag "Visitor", attribute Kind) holds the child models Body, Head, ArmL, ArmR, LegL, LegR, the cardboard guest (tag "Cutout")
	holds the child model Paddle. The pivot of a child lies in its joint and looks to the front. L = left for somebody who stands in front of it.
	child:PivotTo(child:GetPivot() * CFrame.Angles(x, 0, z)):  +x swings a hand or foot to the front,  +z lifts ArmL sideways, -z lifts ArmR.
]]
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local C, c, shade = Kit.C, Kit.c, Kit.shade
local V, CF = Vector3.new, CFrame.new
local function rx(d) return CFrame.Angles(math.rad(d), 0, 0) end
local function ry(d) return CFrame.Angles(0, math.rad(d), 0) end
local function rz(d) return CFrame.Angles(0, 0, math.rad(d)) end
local DECO = { solid = false, shadow = false }
local SIDES = { -1, 1 } -- left and right as the viewer sees them
local MAX = 20 -- parts per visitor
local Visitors = {}

local function pivot(b) b.model.WorldPivot = b.origin * CFrame.Angles(0, math.pi, 0) end
local function box(b, x, y, z, sx, sy, sz, col, mat) return b:box(x, y, z, sx, sy, sz, col, mat or "Smooth", DECO) end
local function turned(b, cf, sx, sy, sz, col, mat) return b:part(cf, V(sx, sy, sz), col, mat or "Smooth", DECO) end
local function rod(b, p0, p1, d, col) return b:beam(p0, p1, d, d, col, "Smooth", DECO) end

---------------------------------------------------------------- the six kinds
--[[ fur, arms       colours (arms: only when they differ from the fur)
	 avoid           clothes colours that would melt into the fur (trousers = what it wears instead of avoided trousers)
	 eye, apart      lower edge of the eyes and how far they stand from the middle
	 front, lip      z of the face for glasses, z under the nose for a moustache
	 swap            things this kind cannot wear -> what it gets instead
	 head(h, k, hat) h = head builder, 0 = neck. hat = wears a hat: the ears move aside
	 more            parts that are only made while there are parts left (tail, tongue) ]]
local TAN, SNOUT = c(244, 204, 150), c(240, 110, 150)
local function cube(h, fur) -- studded skull with a smooth face
	box(h, 0, 0, 0, 2, 2, 2, fur, "Plain")
	box(h, 0, 0.05, 1, 1.9, 1.9, 0.16, fur)
end
local KINDS = {
	bear = { fur = c(150, 92, 56), avoid = { orange = true, red = true, brown = true }, trousers = "denim", eye = 1, head = function(h, k, hat)
		cube(h, k.fur)
		box(h, 0, 0.2, 1.3, 1, 0.72, 0.5, TAN)
		box(h, 0, 0.65, 1.52, 0.46, 0.32, 0.2, C.ink)
		for _, q in SIDES do h:cylZ(q * (hat and 1.12 or 0.85), 2.05, -0.1, 0.95, 0.5, k.fur, "Smooth", DECO) end
	end, more = { function(f, k) box(f.body, 0, 0.1, -0.7, 0.6, 0.6, 0.5, k.fur) end } },

	cat = { fur = c(250, 152, 66), avoid = { orange = true, yellow = true }, eye = 0.92, head = function(h, k, hat)
		cube(h, k.fur)
		box(h, 0, 0.2, 1.2, 0.95, 0.5, 0.3, C.white)
		box(h, 0, 0.5, 1.33, 0.3, 0.22, 0.16, C.pink)
		for _, q in SIDES do h:wedgeCF(CF(q * (hat and 1.05 or 0.62), 2.42, 0) * ry(90 * q), V(0.5, 0.95, 0.76), k.fur, "Smooth", DECO) end
	end, more = { function(f, k) turned(f.body, CF(0, 1.05, -0.95) * rx(-14), 0.42, 2.1, 0.42, k.fur) end } },

	dog = { fur = c(240, 196, 130), avoid = { orange = true, yellow = true, khaki = true }, trousers = "navy", eye = 1, lip = 1.72, head = function(h, k)
		cube(h, k.fur)
		box(h, 0, 0.25, 1.4, 1, 0.65, 0.7, C.white)
		box(h, 0, 0.65, 1.7, 0.5, 0.35, 0.26, C.ink)
		for _, q in SIDES do turned(h, CF(q * 1.22, 1.15, 0) * rz(q * 12), 0.42, 1.5, 0.95, c(132, 82, 52)) end
	end, more = {
		function(f) box(f.head, 0, -0.08, 1.62, 0.4, 0.45, 0.12, C.pink) end,
		function(f, k) turned(f.body, CF(0, 0.75, -0.95) * rx(40), 0.4, 0.4, 1.3, k.fur) end,
	} },

	pig = { fur = c(255, 160, 190), avoid = { pink = true, red = true, purple = true }, eye = 1, apart = 0.6, lip = 1.5, swap = { glasses = "moustache" }, head = function(h, k, hat)
		cube(h, k.fur)
		box(h, 0, 0.3, 1.25, 1.05, 0.75, 0.5, SNOUT)
		for _, q in SIDES do
			box(h, q * 0.24, 0.5, 1.5, 0.2, 0.36, 0.08, c(170, 50, 96))
			turned(h, CF(q * (hat and 1.1 or 0.95), 1.95, 0.35) * rz(45), 0.72, 0.72, 0.4, SNOUT)
		end
	end, more = { function(f) f.body:cylX(0, 0.4, -0.7, 0.6, 0.25, SNOUT, "Smooth", DECO) end } },

	sheep = { fur = C.white, avoid = {}, eye = 0.62, apart = 0.42, front = 1.5, lip = 1.55, head = function(h, k, hat)
		local skin = c(140, 138, 166)
		box(h, 0, 0.2, 0, 3, 2, 2, k.fur, "Plain")
		if not hat then box(h, 0, 2.1, 0, 2, 0.6, 1.9, k.fur, "Plain") end
		box(h, 0, 0, 1.15, 1.5, 1.5, 0.7, skin)
		box(h, 0, 0.16, 1.5, 0.5, 0.26, 0.24, c(246, 150, 172))
		for _, q in SIDES do turned(h, CF(q * 1.14, 1, 1.12) * rz(q * -34), 1.05, 0.46, 0.36, shade(skin, 0.82)) end
	end, more = { function(f, k) box(f.body, 0, 0.2, -0.75, 0.8, 0.8, 0.5, k.fur) end } },

	panda = { fur = C.white, arms = C.navy, avoid = {}, eye = 0.92, apart = 0.5, front = 1.12, lip = 1.1, swap = { glasses = "moustache" }, head = function(h, k, hat)
		cube(h, k.fur)
		for _, q in SIDES do
			h:cylZ(q * 0.52, 1.18, 1.06, 0.98, 0.12, C.navy, "Smooth", DECO)
			h:cylZ(q * (hat and 1.12 or 0.85), 2.05, -0.1, 0.95, 0.5, C.navy, "Smooth", DECO)
		end
		box(h, 0, 0.34, 1.15, 0.46, 0.3, 0.24, C.ink)
	end, more = { function(f, k) box(f.body, 0, 0.1, -0.7, 0.6, 0.6, 0.5, k.fur) end } },
}
Visitors.KINDS = { "bear", "cat", "dog", "pig", "sheep", "panda" }

local function eyes(h, k, z)
	for _, q in SIDES do
		local x = q * (k.apart or 0.52)
		box(h, x, k.eye, z, 0.36, 0.62, 0.12, C.ink)
		box(h, x - 0.08, k.eye + 0.36, z + 0.07, 0.15, 0.17, 0.06, C.white)
	end
end

---------------------------------------------------------------- what they wear or carry: two or three parts each
-- col = second colour of the outfit. The returned function makes one more part, if there are parts left.
local STRAW, LENS = c(246, 208, 120), c(204, 238, 255)
local WEAR = {
	cap = function(f, k, col)
		box(f.head, 0, 1.95, 0, 2.1, 1, 2.1, col, "Plain")
		box(f.head, 0, 1.92, (k.front or 1.1) + 0.2, 1.8, 0.2, 0.9, shade(col, 0.72))
	end,
	straw = function(f, k, col)
		if col == C.red then col = C.blue end -- no red band on a straw hat: that is somebody else's hat
		f.head:cyl(0, 1.98, 0, 3.4, 0.24, STRAW, "Smooth", DECO)
		f.head:cyl(0, 2.1, 0, 1.9, 0.75, STRAW, "Smooth", DECO)
		return function() f.head:cyl(0, 2.16, 0, 2, 0.26, col, "Smooth", DECO) end
	end,
	scarf = function(f, k, col)
		box(f.body, 0, 1.4, 0, 2.3, 0.66, 1.56, col)
		box(f.body, 0.6, 0.3, 0.62, 0.55, 1.4, 0.24, shade(col, 0.78))
	end,
	glasses = function(f, k, col)
		local x, y, z = k.apart or 0.52, k.eye, k.front or 1.08
		box(f.head, 0, y - 0.12, z + 0.02, math.min(1.96, x * 2 + 0.92), 0.86, 0.12, col)
		for _, q in SIDES do box(f.head, q * x, y - 0.02, z + 0.06, 0.72, 0.66, 0.1, LENS) end
	end,
	backpack = function(f, k, col)
		box(f.body, 0, 0.1, -0.95, 1.8, 1.8, 1, col)
		turned(f.body, CF(-0.55, 1.2, -0.45), 0.34, 1.66, 2.1, shade(col, 0.72))
		return function() turned(f.body, CF(0.55, 1.2, -0.45), 0.34, 1.66, 2.1, shade(col, 0.72)) end
	end,
	bag = function(f, k, col)
		box(f.armR, 0.14, -3.05, 0.05, 0.9, 1.1, 1.2, col)
		box(f.armR, 0.14, -1.97, 0.05, 0.14, 0.4, 0.7, C.woodDark)
		return function() box(f.armR, 0.14, -2.7, 0.05, 0.94, 0.42, 1.24, C.white) end
	end,
	balloon = function(f, k, col) -- tied to the body, so it does not whip around when the arms swing
		rod(f.body, V(0.85, 0.2, -0.55), V(1.9, 5.4, -1.25), 0.09, C.ink)
		f.body:ball(1.95, 6.05, -1.28, 1.6, col, "Smooth", DECO)
	end,
	camera = function(f, k, col)
		box(f.body, 0, 0.5, 0.72, 1.15, 0.72, 0.45, C.navy)
		f.body:cylZ(0, 0.84, 1.02, 0.56, 0.3, c(160, 220, 255), "Smooth", DECO)
		return function() turned(f.body, CF(0, 1.15, 0) * rz(38), 0.24, 2.6, 1.08, C.woodDark) end
	end,
	moustache = function(f, k) -- a disguise. Totally real!
		for _, q in SIDES do turned(f.head, CF(q * 0.31, 0.15, k.lip or 1.5) * rz(q * -17), 0.68, 0.34, 0.22, c(74, 44, 40)) end
	end,
}
Visitors.WEAR = { "cap", "straw", "scarf", "glasses", "backpack", "bag", "balloon", "camera", "moustache" }
local HATS = { cap = true, straw = true }
-- one outfit for each shirt colour: second colour, trousers, shoes, second colour for kinds whose fur is too close to the first one
local CLOTH = { denim = c(70, 104, 196), khaki = c(232, 206, 158), brown = c(150, 104, 72), plum = c(104, 86, 150), navy = C.navyLight }
local OUTFIT = {
	red = { "teal", "denim", C.white },
	orange = { "blue", "navy", C.white },
	yellow = { "blue", "brown", C.red },
	green = { "yellow", "brown", C.white, "blue" },
	teal = { "orange", "navy", C.white, "pink" },
	blue = { "yellow", "khaki", C.red, "red" },
	purple = { "teal", "navy", C.white },
	pink = { "blue", "plum", C.white },
}

---------------------------------------------------------------- one visitor
function Visitors.make(parent, cf, o)
	local kind, seed = o.kind, o.seed or 1
	local k = KINDS[kind]
	local s = parent:sub(kind, cf)
	local before = Kit.made
	local function room() return MAX - (Kit.made - before) end
	local f = { -- the joints
		body = s:sub("Body", CF(0, 1.5, 0)), head = s:sub("Head", CF(0, 3.5, 0)),
		armL = s:sub("ArmL", CF(-1.5, 3.25, 0)), armR = s:sub("ArmR", CF(1.5, 3.25, 0)),
		legL = s:sub("LegL", CF(-0.53, 1.5, 0)), legR = s:sub("LegR", CF(0.53, 1.5, 0)),
	}
	local n = (seed * 3 - 1) % 8
	while k.avoid[Kit.SHOPS[n + 1]] do n = (n + 1) % 8 end
	local shirt = o.shirt or Kit.SHOPS[n + 1]
	local fit = OUTFIT[shirt]
	local second = C[k.avoid[fit[1]] and fit[4] or fit[1]]
	local trousers = CLOTH[k.avoid[fit[2]] and k.trousers or fit[2]]
	local wear = o.wear or Visitors.WEAR[(seed - 1) % 9 + 1]
	wear = k.swap and k.swap[wear] or wear

	k.head(f.head, k, HATS[wear])
	eyes(f.head, k, (k.front or 1.08) + (wear == "glasses" and 0.12 or 0.02))
	box(f.body, 0, 0, 0, 2, 2, 1, C[shirt], "Plain")
	for q, a in { [-1] = f.armL, [1] = f.armR } do turned(a, rz(q * 5) * CF(0, -0.75, 0), 1, 2, 1, k.arms or k.fur, "Plain") end
	for _, l in { f.legL, f.legR } do
		box(l, 0, -1, 0, 1, 1, 1, trousers, "Plain")
		box(l, 0, -1.5, 0.15, 1.04, 0.5, 1.34, fit[3])
	end
	local extra = WEAR[wear](f, k, second)
	if extra and room() > 0 then extra() end
	for _, fn in k.more do if room() > 0 then fn(f, k) end end

	for _, x in f do pivot(x) end
	s.model:SetAttribute("Kind", kind)
	CollectionService:AddTag(s.model, "Visitor")
	pivot(s)
	return s
end

---------------------------------------------------------------- CARDBOARD AUDIENCE: the auction house puts them up so it always looks busy
--[[ Every picture: { layer, colour, x, y, width, height, form, tilt }. x = its middle, y = its lower edge, in studs.
	 layer 0 is the cardboard itself, higher layers are paint and lie on top of each other. Bare cardboard is the skin.
	 form: nil = smooth, "Plain" = studs, "disc" = round, -1 / 1 = a triangle with its upright side on the left / right ]]
local CARD, TAPE, WHITE, INK = c(196, 146, 92), c(244, 232, 190), C.white, C.ink
local STEEL, WOLF, MUZZLE = c(206, 214, 236), c(124, 116, 126), c(224, 216, 214)
local BUST, HEAD = { 0, CARD, 0, 0, 4.1, 2.1 }, { 0, CARD, 0, 2.1, 3.1, 3.05 }
local function shirt(col) return { 1, col, 0, 0.05, 4, 2, "Plain" } end
local PICTURES = {
	{ "King", BUST, HEAD, shirt(C.royal),
		{ 1, C.gold, 0, 4.1, 3, 1, "Plain" }, { 2, CARD, -0.5, 4.6, 0.3, 0.52 }, { 2, CARD, 0.5, 4.6, 0.3, 0.52 },
		{ 1, INK, 0, 3.12, 1.75, 0.72 }, { 2, WHITE, 0, 0.95, 2.4, 2 }, { 3, CARD, 0, 2.55, 0.8, 1.35 } }, -- one dark bar and a nose over it make two eyes
	{ "Robot", BUST, HEAD, { 0, CARD, 0, 4.85, 0.75, 0.75, "disc" }, shirt(C.orange),
		{ 1, STEEL, 0, 2.1, 3, 3, "Plain" }, { 2, C.navy, 0, 2.25, 2.7, 1.75 },
		{ 3, C.real, -0.62, 3, 0.75, 0.75, "disc" }, { 3, C.fake, 0.62, 3, 0.75, 0.75, "disc" }, { 3, WHITE, 0, 2.5, 1.2, 0.24 } },
	{ "Astronaut", BUST, { 0, CARD, 0, 1.9, 3.25, 3.25, "disc" }, shirt(WHITE),
		{ 2, WHITE, 0, 1.98, 3.1, 3.1, "disc" }, { 3, C.blue, 0, 2.33, 2.4, 2.4, "disc" }, { 4, CARD, 0, 2.68, 1.6, 1.5 }, -- helmet, glass, face
		{ 5, INK, -0.38, 3.18, 0.32, 0.62 }, { 5, INK, 0.38, 3.18, 0.32, 0.62 }, { 3, C.orange, 0, 1.84, 2.5, 0.4 } },
	{ "Cat", BUST, { 0, CARD, 0, 2.1, 2.8, 2.1 }, { 0, CARD, -0.9, 4.2, 1, 0.95, -1 }, { 0, CARD, 0.9, 4.2, 1, 0.95, 1 }, shirt(C.pink),
		{ 1, INK, 0, 3.05, 2.5, 0.75 }, { 2, WHITE, -0.75, 3.17, 0.18, 0.5, nil, -28 }, { 1, WHITE, 0, 2.25, 1.1, 0.62 }, { 2, SNOUT, 0, 2.67, 0.4, 0.24 } },
	{ "Pirate", BUST, { 0, CARD, 0, 2.1, 2.6, 2 }, { 0, CARD, 0, 4.1, 4.1, 1.1 }, shirt(C.red),
		{ 2, C.navy, 0, 4.15, 4, 1, "Plain" }, { 3, WHITE, 0, 4.22, 0.86, 0.86, "disc" },
		{ 1, INK, -0.55, 3, 0.85, 1.1 }, { 1, INK, 0.6, 3.1, 0.4, 0.68 }, { 2, c(232, 104, 44), 0, 1.05, 2.1, 1.75 } },
	{ "Wolf", { 0, CARD, 0, 0, 4.1, 5.1 }, { 1, WHITE, 0, 0.05, 4, 5, "Plain" }, -- in a sheep costume
		{ 2, WOLF, 0, 1.9, 2.4, 1.9 }, { 2, WOLF, -0.85, 3.8, 0.7, 0.85, -1 }, { 2, WOLF, 0.85, 3.8, 0.7, 0.85, 1 },
		{ 3, C.yellow, -0.6, 3, 0.6, 0.4, nil, -14 }, { 3, C.yellow, 0.6, 3, 0.6, 0.4, nil, 14 }, { 3, MUZZLE, 0, 1.95, 1.1, 0.95 }, { 4, INK, 0, 2.6, 0.6, 0.38 } },
}

-- The paddle is held up high: up there it turns freely, nothing is in its way. The joint is the lower end of the stick.
-- The tick and the cross are the same two white bars. They go right through both discs and lean forward a little:
-- in front only their upper ends come out (a tick), behind you see all of them (a cross).
local function paddle(s, x, y, z, h) -- h = middle of the discs above the joint
	local p = s:sub("Paddle", CF(x, y, z))
	box(p, 0, 0, 0, 0.26, h - 0.6, 0.22, C.wood)
	p:cylZ(0, h, 0.06, 1.5, 0.12, C.real, "Smooth", DECO)
	p:cylZ(0, h, -0.06, 1.5, 0.12, C.fake, "Smooth", DECO)
	for _, q in { { -45, -0.42, 0.75, 4.7 }, { 45, -0.55, 0.38, 7.2 } } do -- angle, from, to, lean
		turned(p, CF(-0.08, h - 0.15, 0.12) * rz(q[1]) * CF(0, -0.1, 0) * rx(q[4]) * CF(0, (q[2] + q[3]) / 2 + 0.1, -0.175), 0.2, q[3] - q[2], 0.35, WHITE)
	end
	pivot(p)
end

function Visitors.cutout(parent, cf, n)
	local pic = PICTURES[(n - 1) % #PICTURES + 1]
	local s = parent:sub("Cutout " .. pic[1], cf)
	for i = 2, #pic do
		local layer, col, x, y, w, h, form, tilt = table.unpack(pic[i], 1, 8)
		local z0, z1 = layer == 0 and -0.15 or 0.1, 0.15 + layer * 0.04
		local at, d = CF(x, y + h / 2, (z0 + z1) / 2), z1 - z0
		if form == "disc" then s:cylZ(at.X, at.Y, at.Z, w, d, col, "Smooth", DECO)
		elseif type(form) == "number" then s:wedgeCF(at * ry(90 * form), V(d, h, w), col, "Smooth", DECO)
		else turned(s, tilt and at * rz(tilt) or at, w, h, d, col, form) end
	end
	-- from behind you see how it stands (a stick and a strip of tape) and what it is made of: an old parcel
	rod(s, V(0, 3.3, -0.02), V(0, 0.1, -1.05), 0.28, C.wood)
	turned(s, CF(0, 3, -0.21) * rz(-7), 1.5, 0.38, 0.16, TAPE)
	box(s, 0, 0, -0.21, 4, 2, 0.12, shade(CARD, 0.86), "Plain")
	s:text(CF(0, 3.72, -0.17) * ry(180), 2.3, 1, "GUEST\n" .. (n - 1) % #PICTURES + 1 .. " OF 6", { lines = 2, color = INK, stroke = false, pad = 0, dist = 60, name = "Parcel" }) -- on the head: the backrest hides everything below
	paddle(s, 1.85, 0.9, 0.42, 5.1)
	CollectionService:AddTag(s.model, "Cutout")
	pivot(s)
	return s
end

-- seat = the bench's own space. at = how far along the bench. "fallen" = it slid off that end and leans against the bench
local function seated(b, seat, n, at, yaw, fallen)
	if not fallen then return Visitors.cutout(b, seat * CF(at, 2, 0.4) * ry(yaw), n) end
	local lean, half = 28, 2.05
	return Visitors.cutout(b, seat * CF(4.52, 0, 0.3) * rz(lean) * CF(half, 0, 0) * ry(yaw), n)
end

-- the benches stand as in Stage.yard. { picture, side, bench, place along the bench, yaw, fallen }
local GUESTS = {
	{ 1, -1, 1, 1.5, 3 }, { 2, -1, 2, 0, -4 }, { 4, 1, 1, -1.5, -3 }, { 6, 1, 2, 0, 5 },
	{ 3, 1, 3, -1.5, 4 }, { 5, -1, 3, nil, 0, true },
}
function Visitors.audience(parent)
	local b = parent:sub("Cardboard audience", Layout.STAGE)
	for _, q in GUESTS do
		seated(b, Layout.bench(q[2], q[3]), q[1], q[4], q[5], q[6])
	end
	return b
end

---------------------------------------------------------------- the market's eight visitors: kind, seed, x, z
local START = {
	{ "bear", 1, -20, 58 }, { "dog", 2, 20, 58 }, { "sheep", 3, -63, 44 }, { "pig", 4, 63, 38 },
	{ "cat", 5, -63, -4 }, { "sheep", 6, 63, -12 }, { "panda", 7, -17, 6 }, { "cat", 8, 17, 2 },
}
function Visitors.build(parent)
	local b = Kit.new("Visitors", parent)
	Visitors.audience(b)
	for i, q in START do
		local m = Visitors.make(b, CF(q[3], 0, q[4]), { kind = q[1], seed = q[2] })
		m = m.model or m
		m:SetAttribute("Seat", i) -- 1 to 4: his place behind the benches during the auction (Layout.WALK.watch). The others keep strolling
	end
	return b
end

---------------------------------------------------------------- showroom
function Visitors.show(parent, origin)
	local b = Kit.new("Visitors showroom", parent, origin)
	b:box(0, -1, 0, 44, 1, 32, C.plaza, "Plaza")
	local ROWS = { { "bear", 1, "dog", 2, "sheep", 3, "pig", 4, "cat", 5, "panda", 7 }, { "sheep", 6, "cat", 8, "panda", 9, "dog", 10, "bear", 11, "pig", 12 } }
	for r, list in ROWS do for i = 1, 6 do
		Visitors.make(b, CF((i - 3.5) * 6 + (r == 1 and -1.5 or 1.5), 0, r == 1 and 9 or 1), { kind = list[i * 2 - 1], seed = list[i * 2] })
	end end
	for i = 1, 6 do
		local bench = (i + 1) // 2
		local seat = b:at((bench - 2) * 13 - 2, 0, -9, 0)
		if i % 2 == 1 then b:bench(seat.X, 0, seat.Z, 0) end
		seated(b, seat, i, i % 2 == 1 and -2 or 2.2, 0, i == 6)
	end
	return b
end

return Visitors
