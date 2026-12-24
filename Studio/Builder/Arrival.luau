--[[
	REAL OR FAKE - the arrival gate: the logo between two towers, and the spawn point
	THE JOKE: one of the two towers is a fake with five mistakes. It teaches the game before the game starts.
	Arrival.build(parent, originCF)   origin = on the terrace floor. The front (+Z) looks over the arriving players.
	Size: 62 wide, z -5 .. +5, about 42 high.
	Named for game code: TowerReal, TowerFake (every wrong part has the attribute Mistake = 1..5)
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local CollectionService = game:GetService("CollectionService")
local C, shade = Kit.C, Kit.shade
local Arrival = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local TEAL, GOLD, WHITE, CREAM = C.teal, C.gold, C.white, C.cream
local DARK = shade(C.teal, 0.62)

------------------------------------------------------------------ tick and cross made of two turned blocks, front +Z
local function tick(b, cf, k, col)
	b:part(cf * CFrame.new(-1.05 * k, -0.45 * k, 0) * CFrame.Angles(0, 0, math.rad(-45)), Vector3.new(2.1 * k, 0.95 * k, 0.5), col, "Smooth", DECO)
	b:part(cf * CFrame.new(0.6 * k, 0.1 * k, 0) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(3.6 * k, 0.95 * k, 0.56), col, "Smooth", DECO)
end
local function cross(b, cf, k, col)
	for i, a in { 45, -45 } do b:part(cf * CFrame.Angles(0, 0, math.rad(a)), Vector3.new(3.8 * k, 0.95 * k, 0.5 + i * 0.05), col, "Smooth", DECO) end
end
Arrival.tick, Arrival.cross = tick, cross

------------------------------------------------------------------ the towers. fake = the copy with five mistakes
local function tower(b, x, fake)
	local t = b:sub(fake and "TowerFake" or "TowerReal", CFrame.new(x, 0, -1))
	local function wrong(p, n) if fake and p then p:SetAttribute("Mistake", n) end return p end
	t:box(0, 0, 0.5, 10, 2, 9, C.stoneDark, "Stone")
	t:box(0, 2, 0, 8, 17, 8, CREAM, "Brick")
	for _, s in { -1, 1 } do t:box(s * 3.75, 2, 3.75, 1.5, 17, 1.5, TEAL, "Smooth", SOFT) end
	-- 1: the gold band is missing its shine (white instead of gold)
	wrong(t:box(0, 10, 0, 9.5, 1, 9.5, fake and WHITE or GOLD, "Plain", SOFT), 1)
	-- cloth banner with a tick
	t:box(0, 9.1, 4.3, 5, 0.5, 0.8, GOLD, "Smooth", DECO)
	t:box(0, 4, 4.2, 4, 5.2, 0.4, C.navy, "Smooth", DECO)
	for _, s in { -1, 1 } do t:wedgeCF(CFrame.new(s, 3.2, 4.2) * CFrame.Angles(0, 0, math.pi) * CFrame.Angles(0, s * math.pi / 2, 0), Vector3.new(0.4, 1.6, 2), C.navy, "Smooth", DECO) end
	tick(t, CFrame.new(0, 6.7, 4.55), 0.85, GOLD)
	-- window, 2: the cross bar is missing
	t:box(0, 11.75, 4, 5, 6.5, 0.6, WHITE, "Smooth", DECO)
	t:box(0, 12.25, 4.2, 4, 5.5, 0.5, C.lamp, "Neon", { solid = false, shadow = false, tag = "WindowGlow" })
	t:box(0, 12.25, 4.45, 0.5, 5.5, 0.4, DARK, "Smooth", DECO)
	if not fake then t:box(0, 14.75, 4.45, 4, 0.5, 0.4, DARK, "Smooth", DECO) end
	t:box(0, 11.25, 4.4, 6, 0.75, 1.6, GOLD, "Smooth", DECO)
	-- crown, 3: the middle tooth is missing
	t:box(0, 19, 0, 10, 1, 9.8, WHITE, "Plain", SOFT)
	for _, q in { { -4, 3.9 }, { 0, 3.9 }, { 4, 3.9 }, { -4, -3.9 }, { 4, -3.9 } } do
		if not (fake and q[1] == 0) then t:box(q[1], 20, q[2], 2, 2.06, 2, CREAM, "Plain", SOFT) end
	end
	-- roof
	for i, w in { 7, 5, 3 } do t:box(0, 18 + i * 2, 0, w, 2, w, i % 2 == 1 and TEAL or DARK, "Plain", SOFT) end
	t:box(0, 26, 0, 1, 1, 1, GOLD, "Plain", DECO)
	-- 4: the ball on top is a cube
	if fake then wrong(t:box(0, 27, 0, 2, 2, 2, GOLD, "Plain", DECO), 4) else t:ball(0, 28.1, 0, 2.6, GOLD, "Smooth", DECO) end
	-- 5: the flag has the wrong colour. (Both blow the same way. The towers stand left and right of the name, so a flag that only blew the other way looked right)
	t:box(0, 29, 0, 0.4, 6, 0.4, C.navy, "Smooth", DECO)
	wrong(t:wedgeCF(CFrame.new(2.2, 33.6, 0) * CFrame.Angles(0, -math.pi / 2, 0), Vector3.new(0.25, 2.6, 4), fake and C.blue or C.curtain, "Smooth", DECO), 5)
	return t
end

------------------------------------------------------------------ a how-to panel on the wall
local function panel(b, x, n, title, draw)
	local s = b:sub("How to " .. n, CFrame.new(x, 3, -2))
	s:box(0, 0, 0.3, 8, 8, 0.6, C.woodDark, "Smooth", SOFT)
	s:box(0, 0.4, 0.45, 7.2, 7.2, 0.6, CREAM, "Smooth", DECO)
	s:box(0, 5.6, 0.6, 7.28, 2.06, 0.6, TEAL, "Smooth", DECO)
	s:text(CFrame.new(0, 6.6, 0.95), 7, 1.7, title, { strokeW = 0.06 })
	s:cylZ(-3.7, 7.7, 0.8, 2.4, 0.9, GOLD, "Smooth", DECO)
	s:text(CFrame.new(-3.7, 7.7, 1.3), 2.1, 2.1, tostring(n), { color = C.ink, stroke = false })
	draw(s)
end

------------------------------------------------------------------ the market from above, made of little blocks. All places come from Layout, so the map is always right
local function marketMap(b, x)
	local s = b:sub("Market map", CFrame.new(x, 1.4, -2))
	s:box(0, 0, 0.3, 13, 10.2, 0.6, C.woodDark, "Smooth", SOFT)
	s:box(0, 0.4, 0.45, 12.2, 9.4, 0.6, CREAM, "Smooth", DECO)
	s:box(0, 8.3, 0.6, 12.28, 1.56, 0.6, TEAL, "Smooth", DECO)
	s:text(CFrame.new(0, 9.08, 0.95), 11.6, 1.45, "MARKET MAP", { strokeW = 0.06 })
	local k, cx, cy, face = 1 / 38, -2.85, 4.3 + 17 / 38, 0.7
	local function area(x0, z0, x1, z1, h, col) s:span(cx + x0 * k, cy - z1 * k, face, cx + x1 * k, cy - z0 * k, face + h, col, "Smooth", DECO) end
	local function disc(px, pz, d, h, col) s:cylZ(cx + px * k, cy - pz * k, face + h / 2, d * k, h, col, "Smooth", DECO) end
	local P, K, X, S = Layout.PLAY, Layout.KERB, Layout.SHOP_X, Layout.STAGE.Z
	area(P.x0 - 4, P.z0 - 4, P.x1 + 4, P.z1 + 4, 0.1, C.grass)
	area(-X - 18, P.z0, X + 18, P.z1, 0.15, C.sand)
	for _, q in { -1, 1 } do area(q * K, P.z0, q * (X - 12), P.z1, 0.2, C.stone) end
	area(-11, S + 60, 11, 110, 0.2, C.stone)
	for _, z in Layout.CROSS do
		area(-K, z - 5, K, z + 5, 0.21, C.stone)
		for _, q in { -1, 1 } do area(q * (X - 11), z - 9, q * (X + 12), z + 9, 0.3, C.grassDark) end
	end
	area(-38, 118, 38, 160, 0.25, C.plaza)
	disc(0, S + 14, 88, 0.24, C.purple)
	area(-42, S - 26, 42, S + 2, 0.5, C.royal)
	disc(0, Layout.LANDMARK.Z, 40, 0.4, C.water)
	for _, p in Layout.SHOPS do local v = p.cf.Position; area(v.X - 12, v.Z - 13, v.X + 12, v.Z + 13, 0.5, C[p.color]) end
	for _, p in Layout.STALLS do local v = p.cf.Position; area(v.X - 9, v.Z - 7, v.X + 9, v.Z + 7, 0.4, C.orange) end
	local a, f = Layout.STYLE_SHOP.Position, Layout.FAKE_OF_DAY.Position
	area(a.X - 13, a.Z - 14, a.X + 13, a.Z + 14, 0.5, TEAL)
	disc(f.X, f.Z, 30, 0.5, C.curtain)
	s:ball(cx, cy - Layout.SPAWN.Z * k, face + 0.45, 0.6, C.fake, "Smooth", DECO)
	for i, q in { { "YOU ARE HERE", C.fake }, { "AUCTION", C.royal }, { "SHOPS 1 - 8", C.blue }, { "STALLS", C.orange }, { "GARDENS", C.grassDark }, { "STYLE SHOP", TEAL }, { "FAKE OF THE DAY", C.curtain } } do
		local y = 8.35 - i * 1.07
		if i == 1 then s:ball(1.05, y, face + 0.3, 0.7, q[2], "Smooth", DECO) else s:box(1.05, y - 0.3, face, 0.6, 0.6, 0.3, q[2], "Smooth", DECO) end
		s:text(CFrame.new(3.75, y, face + 0.1), 4.5, 0.95, q[1], { color = C.ink, stroke = false, pad = 0, align = Enum.TextXAlignment.Left, dist = 110 })
	end
end

------------------------------------------------------------------ the newspaper. Game code can change the text "Headline", for example on the day of an update
local function newspaper(b, x)
	local s = b:sub("The Daily Fake", CFrame.new(x, 1.5, -1.95) * CFrame.Angles(0, 0, math.rad(-1.5)))
	s:box(0.25, -0.2, 0.25, 12.4, 10, 0.3, shade(CREAM, 0.78), "Smooth", SOFT) -- the page below
	s:box(0, 0, 0.4, 12.4, 10, 0.4, WHITE, "Smooth", DECO)
	s:text(CFrame.new(0, 8.75, 0.64), 11.8, 2, "THE DAILY FAKE", { color = C.ink, stroke = false, pad = 0.01 })
	for _, y in { 7.55, 6.75 } do s:box(0, y, 0.5, 11.4, 0.14, 0.3, C.ink, "Smooth", DECO) end
	s:text(CFrame.new(0, 7.22, 0.64), 11, 0.72, "100% TRUE. MOSTLY.", { color = C.ink, stroke = false, pad = 0, dist = 90 })
	s:text(CFrame.new(0, 5.75, 0.64), 11.6, 1.7, "GRAND OPENING!", { color = C.fake, stroke = false, pad = 0.01, name = "Headline" })
	-- a photo of the golden robot, and lines that nobody reads
	s:box(-3.1, 0.6, 0.5, 5.4, 4.1, 0.3, C.sky, "Smooth", DECO)
	local GOLDS = { Y = C.goldDark, T = GOLD, D = C.goldDark, N = C.ink }
	s:pixels({ "....Y....", ".TTTTTTT.", ".TTTTTTT.", ".TTTTTTT.", "..TTTTT..", "..TTTTT..", ".DDD.DDD." }, GOLDS, CFrame.new(-3.1, 2.55, 0.66), 0.5, 0.2, "Smooth", { shadow = false, name = "Photo" })
	for _, q in { -0.75, 0.75 } do s:box(-3.1 + q, 2.9, 0.75, 0.5, 0.5, 0.25, C.ink, "Smooth", DECO) end
	for i, w in { 5, 4.6, 5, 4.8, 3.2 } do s:box(0.3 + w / 2, 4.55 - i * 0.78, 0.5, w, 0.36, 0.26, C.stoneDark, "Smooth", DECO) end
	for _, q in { -5.6, 5.6 } do s:ball(q, 9.5, 0.7, 0.7, C.fake, "Smooth", DECO) end
end

function Arrival.build(parent, origin)
	local b = Kit.new("Arrival gate", parent, origin)

	-------------------------------------------------------------- wall and closed doors
	local w = b:sub("Wall")
	for _, q in { { -39, -24 }, { -16, 16 }, { 24, 39 } } do
		w:span(q[1] * 1.004, 0, -4.5, q[2] * 1.004, 2, -1.5, C.stoneDark, "Stone")
		w:span(q[1] * 0.998, 2, -3.95, q[2] * 0.998, 12, -2.05, CREAM, "Brick")
		w:span(q[1], 12, -4.5, q[2], 13, -1.5, WHITE, "Plain", SOFT)
	end
	local d = b:sub("Doors", CFrame.new(0, 0, -1.68))
	d:cylZ(0, 7, 0, 10, 0.7, C.wood, "Smooth", DECO)
	for _, s in { -1, 1 } do
		d:box(s * 2.5, 0, 0.1, 4.9, 7, 0.8, C.wood, "Plank", { solid = false, turn = true })
		for _, y in { 1.2, 5.4 } do d:box(s * 2.7, y, 0.45, 4.4, 0.75, 0.4, GOLD, "Smooth", DECO) end
		d:cylZ(s * 0.9, 3.6, 0.75, 1.3, 0.4, C.navy, "Smooth", DECO)
		d:box(s * 5.5, 0, 0.3, 1, 7, 1.6, WHITE, "Plain", SOFT)
		d:box(s * 5.5, 0, 0.5, 2, 1, 2, C.stoneDark, "Smooth", SOFT)
	end
	d:arc(0, 7, 0.3, 5.5, 0, 180, 9, 1, 1.6, { WHITE, TEAL }, "Smooth", SOFT)
	-- the notice on the doors
	d:part(CFrame.new(0, 8.7, 1) * CFrame.Angles(0, 0, math.rad(-2)), Vector3.new(10.4, 5.6, 0.4), C.woodDark, "Smooth", DECO)
	d:part(CFrame.new(0, 8.7, 1.15) * CFrame.Angles(0, 0, math.rad(-2)), Vector3.new(9.8, 5, 0.4), CREAM, "Smooth", DECO)
	d:text(CFrame.new(0, 8.7, 1.4) * CFrame.Angles(0, 0, math.rad(-2)), 9.6, 4.8, 'ONE TOWER IS\n<font color="#EE4248">A FAKE!</font> FIND\n5 MISTAKES', { color = C.ink, stroke = false, name = "TowerNotice", lines = 3, rich = true, pad = 0.03 })

	-------------------------------------------------------------- towers. The viewer sees the real one on the left
	tower(b, -20, false)
	tower(b, 20, true)

	-------------------------------------------------------------- the logo
	local l = b:sub("Logo", CFrame.new(0, 13, -3))
	l:box(0, 0.05, 0, 31.8, 20.9, 2, C.navy, "Plain", SOFT)
	l:box(0, 1, 0.9, 30, 19, 0.5, shade(C.navy, 1.12), "Plain", DECO)
	for _, y in { 0, 20 } do l:box(0, y, 0.7, 32, 1, 1.6, GOLD, "Plain", SOFT) end
	for _, s in { -1, 1 } do
		l:box(s * 15.5, 1, 0.7, 1, 19, 1.6, GOLD, "Plain", SOFT)
		for _, y in { -0.5, 19.5 } do l:box(s * 15.5, y, 0.9, 2, 2, 2, WHITE, "Plain", DECO) end
	end
	-- letters: 1.5 studs per block, one stud on every block. The last E of FAKE hangs loose
	local face = 1.95
	l:letters("REAL", CFrame.new(0, 15, face), 1.5, 1.4, C.real, "PlainMid", { gap = 0.6, back = WHITE, edge = 0.35, name = "Real" })
	l:letters("FAK", CFrame.new(-3.45, 5.9, face), 1.5, 1.4, C.fake, "PlainMid", { gap = 0.6, back = WHITE, edge = 0.35, name = "Fak" })
	l:letters("E", CFrame.new(10.5, 5.2, face) * CFrame.Angles(0, 0, math.rad(-13)), 1.5, 1.4, C.fake, "PlainMid", { gap = 0.6, back = WHITE, edge = 0.35, name = "Loose E" })
	l:cylZ(0, 10.4, 3.1, 5.4, 1, C.ink, "Smooth", DECO)
	l:cylZ(0, 10.4, 3.25, 4.8, 1, GOLD, "Smooth", DECO)
	l:text(CFrame.new(0, 10.4, 3.82), 4.6, 3.3, "OR", { color = C.ink, stroke = false, pad = 0.01, dist = 400, name = "Or" }) -- painted: small blocks vanish far away
	-- stepped crest with the question mark
	l:box(0, 21, 0, 20, 1, 2, TEAL, "Plain", SOFT)
	l:box(0, 22, 0, 12, 1, 2, WHITE, "Plain", SOFT)
	l:cylZ(0, 24, 0.3, 7, 1.6, GOLD, "Plain", SOFT)
	l:cylZ(0, 24, 0.6, 5.6, 1.6, C.ink, "Smooth", DECO)
	l:letters("?", CFrame.new(0, 24, 1.4), 0.8, 0.5, WHITE, "Smooth", { name = "Question" })
	-- the gate faces away from the sun, so two soft lights keep the logo bright all day
	for _, x in { -8, 8 } do
		local h = l:box(x, 10, 9, 0.5, 0.5, 0.5, WHITE, "Smooth", { solid = false, shadow = false, t = 1, name = "LogoLight" })
		CollectionService:AddTag(b:light(h, 26, 1.6, Color3.fromRGB(255, 240, 214)), "ShopLight")
	end
	-- three lamps that light the logo at night
	for _, x in { -11, 0, 11 } do
		l:beam(Vector3.new(x, -0.4, 1.2), Vector3.new(x, -0.4, 3.4), 0.5, 0.5, C.ink, "Smooth", DECO)
		local g = l:part(CFrame.new(x, -0.1, 3.6) * CFrame.Angles(math.rad(35), 0, 0), Vector3.new(2.4, 1, 1.4), C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
		if x == 0 then CollectionService:AddTag(b:light(g, 30, 1.2), "LampLight") end
	end

	-------------------------------------------------------------- how the game works, in two pictures
	panel(b, -10.9, 1, "LOOK CLOSELY", function(s)
		s:part(CFrame.new(1.7, 1.5, 0.9) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.9, 3, 0.4), C.wood, "Smooth", DECO)
		s:cylZ(-0.4, 3.4, 0.95, 4.2, 0.5, C.navy, "Smooth", DECO)
		s:cylZ(-0.4, 3.4, 1.05, 3.5, 0.5, C.glass, "Smooth", DECO)
		s:cylZ(-0.4, 3.4, 1.2, 2.3, 0.5, C.fake, "Smooth", DECO)
		s:cylZ(-0.4, 3.4, 1.3, 1.1, 0.5, C.ink, "Smooth", DECO)
		s:box(-0.9, 3.8, 1.5, 0.5, 0.5, 0.2, WHITE, "Smooth", DECO)
	end)
	panel(b, 10.9, 2, "THEN STAMP IT", function(s)
		for i, x in { -1.75, 1.75 } do s:box(x, 1.3, 0.85, 3.1, 3.7, 0.3, i == 1 and C.real or C.fake, "Smooth", DECO) end
		tick(s, CFrame.new(-1.75, 3.1, 1.15), 0.72, WHITE)
		cross(s, CFrame.new(1.75, 3.1, 1.15), 0.72, WHITE)
	end)

	-------------------------------------------------------------- on the walls beside the towers
	marketMap(b, -31.4)
	newspaper(b, 31.4)

	-------------------------------------------------------------- flowers at the tower feet
	for _, s in { -1, 1 } do
		b:planter(s * 12, 0, 1.6, 5, 3, TEAL, { C.pink, C.yellow, WHITE })
	end

	-------------------------------------------------------------- where new players appear, looking at the market
	local sp = Instance.new("SpawnLocation")
	sp.Name = "Spawn"
	sp.Anchored, sp.CanCollide, sp.CanQuery = true, false, false
	sp.Transparency, sp.CastShadow = 1, false
	sp.Size = Vector3.new(12, 1, 12)
	sp.CFrame = Layout.SPAWN * CFrame.new(0, -0.45, 0)
	sp.Neutral, sp.Duration = true, 0
	sp.TopSurface = Enum.SurfaceType.Smooth
	sp.Parent = b.model
	return b
end

return Arrival
