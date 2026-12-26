--[[
	REAL OR FAKE - the PAINT SHOP (in the code it is called StyleShop): a clean white paint workshop, all eight shop colours run down over its edges
	StyleShop.build(parent, originCF)   origin = middle of the plot, on the ground. Front faces +Z. Floor top is y = 1.
	Markers: KeeperSpot (behind the counter), StyleSpot (customer side, the menu opens here)
	It gets its job with the first update: until then the sign SOON! hangs over the entrance (model Soon)
]]
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent.Kit)
local C, shade = Kit.C, Kit.shade
local StyleShop = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local FIRM = { solid = true, shadow = false }
local rad = math.rad

------------------------------------------------------------------ paint
-- Paint is drawn as a picture: one letter = one stud. Big letter = thick paint that hangs over the roof edge, small letter = thinner paint on the wall.
local PAINT, LETTERS = {}, { "R", "O", "Y", "G", "T", "B", "V", "P" }
for i, k in LETTERS do PAINT[k] = C[Kit.SHOPS[i]]; PAINT[string.lower(k)] = PAINT[k] end
-- cf = top left corner of the picture on the wall, the wall looks at +Z. Every second colour lies a little higher, so the streams overlap
local function paint(b, name, cf, rows, thick, thin, step)
	local d = {}
	for i, k in LETTERS do
		local up = i % 2 == 0 and step or 0
		d[k], d[string.lower(k)] = thick + up, thin + up
	end
	return b:pixels(rows, PAINT, cf * CFrame.new(#rows[1] / 2, -#rows / 2, 0), 1, 1, "Plain", { name = name, depths = d })
end
-- shine: a slim light strip that lies between two rows of studs
local function gloss(b, cf, h, col) b:part(cf, Vector3.new(0.3, h, 0.14), shade(col, 1.55), "Smooth", DECO) end

-- a bucket lying on its side. cf = middle of the mouth, the mouth looks at +Z of cf. d = width of the rim
local function bucket(b, name, cf, d, band, inside, bows)
	local s = b:sub(name, cf)
	s:cylZ(0, 0, -d * 0.24, d * 0.86, d * 0.46, C.stone, "Plain", SOFT)
	s:cylZ(0, 0, 0, d, d * 0.13, C.white, "Smooth", SOFT)
	s:cylZ(0, 0, d * 0.05, d * 0.84, d * 0.05, inside, "Smooth", DECO)
	if band then
		s:cylZ(0, 0, -d * 0.62, d * 0.76, d * 0.36, C.stone, "Plain", SOFT)
		s:cylZ(0, 0, -d * 0.27, d * 0.9, d * 0.26, band, "Smooth", DECO)
		s:cylX(0, 0, -d * 0.12, d * 0.1, d * 1.14, C.navy, "Smooth", DECO)
	end
	s:sub("Handle", CFrame.new(0, 0, -d * 0.12) * CFrame.Angles(rad(-20), 0, 0)):arc(0, 0, 0, band and d * 0.55 or d * 0.48, 0, 180, bows, d * 0.07, d * 0.07, { C.navy }, "Smooth", DECO)
	return s
end

------------------------------------------------------------------ little model shop front, about 4 wide and 4.6 high. cf = middle of its foot, front +Z
local function model(b, cf, wall, cloth, round)
	local m = b:sub("Model shop", cf)
	m:box(0, 0, 0, 4.4, 0.3, 2.8, C.white, "Smooth", DECO)
	m:box(0, 0.3, 0, 3.8, 3.2, 1.9, wall, "Smooth", FIRM)
	m:box(0, 0.3, 0.5, 2.8, 1.8, 1.1, C.navy, "Smooth", DECO)
	m:box(0, 0.3, 0.65, 2.8, 0.7, 1.3, C.woodLight, "Smooth", DECO)
	for _, q in { { 4.2, 0.24, 1.4, cloth }, { 1.4, 0.34, 1.52, C.white } } do m:part(CFrame.new(0, 2.25, 1.35) * CFrame.Angles(rad(26), 0, 0), Vector3.new(q[1], q[2], q[3]), q[4], "Smooth", DECO) end
	m:box(0, 2.65, 0.85, 2.8, 0.7, 0.5, C.white, "Smooth", DECO)
	m:box(0, 3.5, 0, 4.2, 0.3, 2.3, C.white, "Smooth", DECO)
	if round then m:cylZ(0, 3.7, 0, 2.4, 1.2, cloth, "Smooth", DECO) else m:box(0, 3.8, 0, 2.4, 0.8, 1.2, cloth, "Smooth", DECO) end
	return m
end

function StyleShop.build(parent, origin)
	local b = Kit.new("Style shop", parent, origin)

	-------------------------------------------------------------- base: 28 x 24, three steps
	local base = b:sub("Base")
	base:span(-14, 0, -12, 14, 0.5, 12, C.stoneDark, "Smooth")
	base:span(-13.5, 0, -11.5, 13.5, 1, 11.5, C.stone, "Stone")
	base:span(-7, 0, 11.9, 7, 0.55, 13.9, C.stoneDark, "Plain")
	base:span(-11.5, 0.55, -10, 11.5, 1.05, 8, C.sand, "Plank", { shadow = false, turn = true })

	-------------------------------------------------------------- walls: x -12.5..12.5, z -11..8
	local w = b:sub("Walls")
	w:span(-12.5, 1, -11, 12.5, 21, -10, C.white, "Plain")
	w:span(-12.5, 10, 7, 12.5, 21, 8, C.white, "Plain")
	w:span(-11.5, 11, -10, 11.5, 12, 7, C.cream, "Plain", { shadow = false }) -- ceiling
	for _, s in { -1, 1 } do
		w:span(s * 12.5, 1, -10, s * 11.5, 4, 8.95, C.white, "Plain") -- up to the porch post, so there is no slit
		w:span(s * 12.5, 10, -10, s * 11.5, 21, 7, C.white, "Plain")
		w:span(s * 12.5, 4, -10, s * 11.5, 10, -4, C.white, "Plain")
		w:span(s * 12.5, 4, 3, s * 11.5, 10, 8.95, C.white, "Plain")
		w:span(s * 13, 1, -9, s * 12, 2, 8, C.stone, "Stone", SOFT) -- stone foot
		-- window, 7 wide and 6 high
		w:span(s * 12.1, 4, -4, s * 11.8, 10, 3, C.glass, "Glass", { solid = true, shadow = false, t = 0.55 })
		for _, z in { -4.15, 3.15 } do w:box(s * 12.2, 3.9, z, 1.8, 6.2, 0.6, C.navy, "Smooth", DECO) end
		w:box(s * 12.25, 9.8, -0.5, 1.95, 0.7, 9, C.navy, "Smooth", DECO)
		w:box(s * 12.45, 3.4, -0.5, 2.3, 0.75, 9, C.navy, "Smooth", DECO)
		w:box(s * 12, 4, -0.5, 0.5, 6, 0.5, C.navy, "Smooth", DECO)
		-- back corner post
		w:box(s * 12, 1, -10.5, 3, 1, 3, C.navy, "Plain")
		w:box(s * 12, 2, -10.5, 2, 18, 2, C.stone, "Plain")
		w:box(s * 12, 20, -10.5, 3, 1, 3, C.navy, "Plain", SOFT)
		-- porch post
		w:box(s * 12, 1, 9.95, 3, 1, 3, C.navy, "Plain")
		w:box(s * 12, 2, 9.95, 2, 7, 2, C.white, "Plain")
		w:box(s * 12, 8.45, 9.95, 3, 1, 3, C.navy, "Plain", SOFT)
	end

	-------------------------------------------------------------- canopy, sign, stepped roof edge
	local f = b:sub("Front")
	f:span(-13.5, 9.45, 7.5, 13.5, 10.45, 11.5, C.white, "Plain")
	f:span(-13, 21, -11.25, 13, 21.5, 8.25, C.navy, "Smooth", SOFT)
	f:span(-13.5, 21.5, -11.5, 13.5, 22.5, 8.5, C.white, "Plain")
	f:span(-12.5, 22.5, -11, 12.5, 23, 8, C.stone, "Smooth", SOFT)
	f:span(-13.875, 10.475, 9.7, 13.875, 17.725, 10.6, C.ink, "Smooth", SOFT) -- ink plate behind the letters
	f:letters("PAINT", CFrame.new(0, 14.1, 10.4), 1.25, 1, C.white, "Plain", { gap = 0.6, name = "Sign", shadow = false }) -- plain white: rainbow letters under rainbow paint were hard to read
	-- in the gap that the painted canopy leaves free. Not lower: there it would hide the face of the chameleon
	Kit.soon(f, CFrame.new(0, 9.98, 11.66) * CFrame.Angles(0, 0, rad(-4)), 1.6)
	for _, x in { -7, 7 } do -- lamps for the letters, on only at night
		local h = f:box(x, 13, 17, 0.2, 0.2, 0.2, C.white, "Smooth", { solid = false, shadow = false, t = 1, name = "SignLight" })
		CollectionService:AddTag(f:light(h, 17, 0.9, Color3.fromRGB(255, 240, 214)), "LampLight")
	end

	-------------------------------------------------------------- paint
	local p = b:sub("Paint")
	paint(p, "Front", CFrame.new(-14, 23.25, 8), {
		".RRROOOY............GTTTBBB.",
		"RRRROOOYYY..PPPP..GGGTTTBBBB",
		"RRRROOOYYY..PPPP..GGGTTTBBBB",
		"RRR.OOOYY....PP....GGTTT.BBB",
		"RR..OO.YY....P.....G.TTT..BB",
	}, 1.5, 0.9, 0.25)

	paint(p, "Canopy", CFrame.new(-14, 10.7, 11.5), {
		"PPRRROOOYYY......GGGTTTBBBVV",
		"PPRRROOOYY........GGTTTBBBVV",
		"PP.RR.O...........G..T.BB.VV",
		"P...R...................B.VV",
		"P...R...................B..V",
	}, 0.55, 0.55, 0.2)
	paint(p, "Left", CFrame.new(-12.5, 23.25, -10) * CFrame.Angles(0, rad(-90), 0), {
		"..............RRR.",
		".PPPPPP......RRRRR",
		".PPPPPP......RRRRR",
		".PPPPPP.......RRRR",
		".pp.p.P.......r..r",
		".pp.p.P.......r..r",
		".pp.p.P.......r..r",
		".pp...P..........r",
		"..p...P..........r",
		"..p...P...........",
		"..p...P...........",
		"..p...P...........",
		"..p...P...........",
		"..p...P...........",
		"..p...............",
		"..p...............",
		"..p...............",
		"..p...............",
		"..p...............",
		"..pp..............",
		"..pp..............",
		"PPPP..............",
	}, 1.4, 0.75, 0)
	paint(p, "Right", CFrame.new(12.5, 23.25, 8) * CFrame.Angles(0, rad(90), 0), {
		".BBB..............",
		"BBBBB......VVVVVV.",
		"BBBBB......VVVVVV.",
		"BBBB.......VVVVVV.",
		"b..b.......V.v.vv.",
		"b..b.......V.v.vv.",
		"b..b.......V.v.vv.",
		"b..........V...vv.",
		"b..........V...vv.",
		"...........V...v..",
		"...........V...v..",
		"...........V...v..",
		"...........V...v..",
		"...............v..",
		"...............v..",
		"...............v..",
		"...............v..",
		"...............v..",
		"...............v..",
		"...............vv.",
		"...............vv.",
		"..............VVVV",
	}, 1.4, 0.75, 0)
	for _, q in { { -11.98, 9.5, C.red }, { -8.98, 9.75, C.orange }, { 8.02, 9.5, C.teal }, { 11.02, 9.75, C.blue } } do gloss(p, CFrame.new(q[1], 21.1, q[2]), 2.4, q[3]) end
	for _, q in { -1, 1 } do
		gloss(p, CFrame.new(q * 13.9, 21.1, 6.02) * CFrame.Angles(0, rad(90), 0), 2.4, q < 0 and C.red or C.blue)
	end
	gloss(p, CFrame.new(-13, 9.2, 12.25), 1.9, C.pink)
	gloss(p, CFrame.new(7, 9.7, 12.05), 1.4, C.teal)
	-- buckets on the roof
	for _, q in { -1, 1 } do
		local cols = q < 0 and { C.red, C.orange, C.yellow } or { C.blue, C.teal, C.green }
		local g = bucket(p, "Giant bucket", CFrame.new(q * 9.5, 26.6, 6.4) * CFrame.Angles(0, rad(q * 40), 0) * CFrame.Angles(rad(10), 0, 0), 7.4, C.navy, C.ink, 4)
		for i, col in cols do g:box(q * (3.8 - i * 1.9), -3.6, 0.9, 1.9, i == 2 and 3.2 or 2.7, 1.8 + i % 2 * 0.3, col, "Plain", SOFT) end
		local side = q < 0 and C.pink or C.purple
		local k = bucket(p, "Side bucket", CFrame.new(q * 11.9, 25, -6) * CFrame.Angles(0, rad(q * 90), 0) * CFrame.Angles(rad(10), 0, 0), 4.6, nil, C.ink, 3)
		k:box(0, -2.4, 0.6, 3, 2.4, 1.4, side, "Plain", SOFT)
		p:cyl(q * 12.4, 0, 12.5, 3, 0.35, side, "Smooth", DECO)
	end
	-- the left porch post is covered in paint, the right one carries the hanging sign
	p:box(-12.6, 6.9, 10.6, 2, 2, 2, C.pink, "Plain", DECO)
	p:box(-13.1, 1.9, 11.1, 1, 5, 1, C.pink, "Plain", DECO)
	p:box(-12.95, 0.2, 11.6, 2, 2, 1, C.pink, "Plain", FIRM)
	p:cyl(-10.4, 0, 13.1, 1.4, 0.28, C.pink, "Smooth", DECO)

	-------------------------------------------------------------- the giant brush
	local br = b:sub("Giant brush", CFrame.new(0, 22.5, 5))
	br:box(0, 0, 0, 5, 1, 4, C.navy, "Plain", SOFT)
	br:box(0, 1, 0, 2, 3, 2, C.wood, "Plain", SOFT)
	br:box(0, 4, 0, 4, 1, 2, C.wood, "Plain", SOFT)
	br:box(0, 5, 0, 6, 1, 2, C.wood, "Plain", SOFT)
	br:box(0, 5.6, 0, 7.5, 1.9, 3.5, C.gold, "Smooth", SOFT)
	br:box(0, 6.3, 0, 7.8, 0.5, 3.8, C.navy, "Smooth", DECO)
	br:box(0, 7.5, 0, 7, 3, 3, C.cream, "Plain", SOFT)
	br:box(0, 9.25, 0, 8, 2, 4, C.pink, "Plain", SOFT)
	br:box(0, 11, 0, 6, 0.5, 3, C.pink, "Smooth", SOFT)
	br:box(-2.5, 8.25, 0, 1, 1, 4, C.pink, "Plain", DECO)
	br:box(2, 8.25, 0, 2, 1, 4, C.pink, "Plain", DECO)

	-------------------------------------------------------------- inside: counter with colour wheel and stamps
	local i = b:sub("Inside")
	i:box(0, 1, -2, 12, 0.5, 3.6, C.navy, "Smooth", SOFT)
	i:box(0, 1.5, -2, 11, 3, 3, C.white, "Plain", { solid = true })
	i:box(0, 4.05, -2, 12, 0.5, 4, C.woodLight, "Plain", { solid = true })
	b:marker("KeeperSpot", 0.6, 1.2, -5.6, 0, { Role = "Keeper" })
	b:marker("StyleSpot", 0, 1.2, 3, 180, { Role = "Customer" })
	i:cyl(0, 1, 3, 5, 0.12, C.white, "Smooth", DECO)
	i:cyl(0, 1, 3, 4.2, 0.2, C.pink, "Plain", DECO)
	-- W, S = size of the wheel and the stamps. Bigger ones hide the chameleon's eyes behind the counter
	local W, S = 0.75, 0.8
	local wheel = i:sub("Colour wheel", CFrame.new(-3.75, 6.65, -2.2) * CFrame.Angles(rad(-15), 0, 0))
	wheel:cylZ(0, 0, 0, 5.8 * W, 0.5 * W, C.navy, "Smooth", FIRM)
	for k, n in Kit.SHOPS do -- eight swatches, each one leans a little over the next like a fan
		local a = rad(112.5 - k * 45)
		wheel:part(CFrame.new(math.cos(a) * 1.85 * W, math.sin(a) * 1.85 * W, 0.42 * W) * CFrame.Angles(0, 0, a) * CFrame.Angles(rad(9), 0, 0), Vector3.new(1.5, 1.95, 0.3) * W, C[n], "Smooth", DECO)
	end
	wheel:cylZ(0, 0, 0.5 * W, 2.1 * W, 0.7 * W, C.white, "Smooth", DECO)
	-- stamps in other shapes: a star for REAL, a heart for FAKE
	local st = i:sub("Stamps", CFrame.new(4.25, 4.55, -1.7))
	st:box(0, 0, 0, 4.6 * S, 0.3 * S, 2 * S, C.navy, "Smooth", DECO)
	for k = 0, 1 do st:part(CFrame.new(-1.15 * S, 1.35 * S, 0) * CFrame.Angles(0, 0, rad(k * 45)), Vector3.new(1.5, 1.5, 0.9 - k * 0.1) * S, C.real, "Smooth", DECO) end
	st:part(CFrame.new(1.15 * S, 1.18 * S, 0) * CFrame.Angles(0, 0, rad(45)), Vector3.new(1.3, 1.3, 0.8) * S, C.fake, "Smooth", DECO)
	for _, x in { -0.46, 0.46 } do st:cylZ((1.15 + x) * S, 1.64 * S, 0, 1.3 * S, (0.9 - x * 0.1) * S, C.fake, "Smooth", DECO) end
	for _, x in { -1.15, 1.15 } do
		st:cyl(x * S, 1.9 * S, 0, 0.6 * S, 0.6 * S, C.wood, "Smooth", DECO)
		st:ball(x * S, 2.8 * S, 0, 1.1 * S, C.wood, "Smooth", DECO)
	end
	st:text(CFrame.new(-1.15 * S, 1.35 * S, 0.5 * S), 1.7 * S, 0.8 * S, "REAL", { strokeW = 0.08 })
	st:text(CFrame.new(1.15 * S, 1.45 * S, 0.5 * S), 1.7 * S, 0.8 * S, "FAKE", { strokeW = 0.08 })
	-- cans
	i:span(-10.6, 4.4, -10, 10.6, 10.6, -9.7, C.navy, "Smooth", DECO)
	for row = 0, 1 do
		local y = 4.75 + row * 2.9
		i:box(0, y, -8.75, 21, 0.5, 2, C.woodLight, "Plain", { solid = true })
		for k, n in Kit.SHOPS do
			local x = (k - 4.5) * 2.55
			i:cyl(x, y + 0.5, -8.7, 1.8, 1.8, C[n], "Smooth", DECO)
			if row == 0 then i:cyl(x, y + 2.3, -8.7, 1.95, 0.25, C.stone, "Smooth", DECO) end
		end
	end
	-- model shops in the front bays
	for _, q in { -1, 1 } do
		i:box(q * 9, 1, 6.4, 4, 3, 3, C.white, "Plain", { solid = true })
		i:box(q * 9, 3.7, 6.4, 5, 0.5, 4, C.woodLight, "Smooth", { solid = true })
	end
	model(i, CFrame.new(-9, 4.2, 6.3), C.brick, C.yellow, false)
	model(i, CFrame.new(9, 4.2, 6.3), C.teal, C.pink, true)
	-- rolls of wallpaper
	i:box(9.9, 1, 0, 3, 2, 3, C.navy, "Plain", { solid = true })
	for k, r in { { -0.7, -0.6, 4.4, C.pink, 5 }, { 0.6, -0.6, 3.8, C.yellow, -6 }, { -0.6, 0.6, 3.5, C.teal, 7 }, { 0.7, 0.65, 4.1, C.orange, -4 } } do
		i:cylCF(CFrame.new(9.8 + r[1], 2 + r[3] / 2, r[2]) * CFrame.Angles(rad(r[5]), 0, rad(90 + r[5])), 1.1, r[3], r[4], "Smooth", DECO)
	end
	-- lamps
	for _, x in { -6.5, 6.5 } do
		i:box(x, 9.75, 2.5, 0.25, 1.25, 0.25, C.ink, "Smooth", DECO)
		i:box(x, 9.25, 2.5, 2.6, 0.5, 2.6, C.navy, "Smooth", DECO)
		local g = i:box(x, 8.85, 2.5, 1.8, 0.4, 1.8, C.lamp, "Neon", { solid = false, name = "Glow", tag = "LampGlow" })
		if x < 0 then CollectionService:AddTag(b:light(g, 26, 1.1, Color3.fromRGB(255, 236, 200)), "ShopLight") end
	end

	-------------------------------------------------------------- outside
	local o = b:sub("Outside")
	-- hanging sign with a paint drop, readable when you walk along the street
	o:box(11.4, 8.1, 12.4, 0.4, 0.4, 3, C.navy, "Smooth", DECO)
	o:box(11.4, 5.4, 12.95, 0.4, 2.75, 2, C.navy, "Smooth", DECO)
	o:box(11.4, 5.6, 12.95, 0.6, 2.3, 1.6, C.white, "Smooth", DECO)
	o:cylX(11.4, 6.6, 12.95, 1.2, 0.8, C.pink, "Smooth", DECO)
	o:part(CFrame.new(11.4, 7.024, 12.95) * CFrame.Angles(rad(45), 0, 0), Vector3.new(0.8, 0.6, 0.6), C.pink, "Smooth", DECO)
	-- paint-splashed crate with a can that runs over
	o:box(8.9, 0, 12.6, 2, 2, 2, C.woodLight, "Plain", { solid = true })
	for _, y in { 0, 1.7 } do o:box(8.9, y, 12.6, 2.3, 0.4, 2.3, C.wood, "Smooth", DECO) end
	o:cyl(8.9, 2.1, 12.5, 1.6, 1.4, C.white, "Smooth", DECO)
	o:cyl(8.9, 3.3, 12.5, 1.8, 0.35, C.teal, "Smooth", DECO)
	o:box(8.6, 2.6, 13.1, 0.5, 0.95, 0.6, C.teal, "Smooth", DECO)
	o:box(9.3, 0.95, 13.5, 0.8, 1.3, 0.9, C.teal, "Smooth", DECO)
	-- back: a door, and paint that ran over the edge
	o:box(5, 1, -11.1, 5, 8, 0.6, C.navy, "Plain", DECO)
	o:box(5, 1, -11.25, 4, 7, 0.6, C.wood, "Plank", DECO)
	paint(o, "Back", CFrame.new(1, 23.25, -11) * CFrame.Angles(0, rad(180), 0), {
		"TTTTOOOO",
		"TTTTOOOO",
		"TTTTOOOO",
		"tt.t.oo.",
		"tt.t.oo.",
		"tt....o.",
		"tt....o.",
		"tt......",
		"tt......",
	}, 0.75, 0.5, 0.25)
	return b
end

return StyleShop
