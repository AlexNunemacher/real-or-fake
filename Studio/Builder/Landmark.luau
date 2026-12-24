--[[
	REAL OR FAKE - the middle of the square: a wishing fountain with the "solid gold" Boltbot statue
	The joke: the gold paint is coming off. Even the market's own statue is a fake. The proof is on its back, behind a giant magnifying glass.
	Landmark.build(parent, originCF)   origin = middle of the fountain, on the ground. The statue looks at +Z (arriving players).
	Named for game code: Lens (magnifier glass), Water
]]
local Kit = require(script.Parent.Kit)
local Items = require(script.Parent.ItemKit)
local C, shade = Kit.C, Kit.shade
local CollectionService = game:GetService("CollectionService")
local Landmark = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }

-- round wall made of blocks, standing on y0. radius = middle of the blocks
local function ring(b, r, y0, h, depth, n, colours, mat, o)
	local len = 2 * (r + depth / 2) * math.tan(math.pi / n)
	for i = 1, n do
		local a = (i - 0.5) * 2 * math.pi / n
		local hi = h + (#colours > 1 and i % 2 * 0.05 or 0) -- neighbours overlap a little at the corners: different heights stop flicker
		b:part(CFrame.new(math.sin(a) * r, y0 + hi / 2, math.cos(a) * r) * CFrame.Angles(0, a, 0), Vector3.new(len, hi, depth), colours[(i - 1) % #colours + 1], mat, o)
	end
end
Landmark.ring = ring

-- giant magnifying glass, standing upright. cf = middle of the lens, front +Z
local function magnifier(b, cf, r, handle)
	local m = b:sub("Magnifier", cf)
	local n = 2 * math.floor(math.pi / math.atan(1.5 / (r + 1)) / 2 + 0.5) -- blocks of exactly 3 studs, always an even number
	r = 1.5 / math.tan(math.pi / n) - 1
	m:arc(0, 0, 0, r, 0, 360, n, 2, 2, { C.navy, C.navyLight }, "Plain", SOFT)
	for _, z in { -1.05, 1.05 } do m:arc(0, 0, z, r - 0.75, 0, 360, n, 0.6, 0.5, { C.gold }, "Smooth", DECO) end
	m:cylZ(0, 0, 0, (r - 0.6) * 2, 0.4, Color3.fromRGB(205, 238, 255), "Smooth", { solid = false, shadow = false, t = 0.86, name = "Lens" }) -- not the Glass material: Roblox does not draw text behind it
	for _, q in { { -0.35, 0.7, 0.45 }, { -0.16, 0.35, 0.3 } } do -- two light stripes on the glass
		m:part(CFrame.new(q[1] * r, 0.42 * r, 0.3) * CFrame.Angles(0, 0, math.rad(-35)), Vector3.new(q[2], q[3] * r, 0.1), C.white, "Smooth", { solid = false, shadow = false, t = 0.35 })
	end
	if handle then -- a slanting handle, so everybody sees at once what this is
		local h = m:sub("Handle", CFrame.Angles(0, 0, math.rad(45)))
		h:box(0, -r - 2.2, 0, 2.6, 1.4, 2.6, C.gold, "Smooth", SOFT)
		h:box(0, -r - 2 - handle, 0, 2, handle, 2, C.wood, "Plain", SOFT)
		h:box(0, -r - 2.6 - handle, 0, 2.4, 0.8, 2.4, C.gold, "Smooth", DECO)
	end
	return m
end
Landmark.magnifier = magnifier

function Landmark.build(parent, origin)
	local b = Kit.new("Wishing fountain", parent, origin)

	-------------------------------------------------------------- basin: 18 blocks, each exactly 4 studs long
	local f = b:sub("Basin")
	ring(f, 10.34, 0, 1, 3, 18, { C.stoneDark }, "Stone", { solid = true })
	ring(f, 10.34, 1, 1, 2, 18, { C.white, C.teal }, "Plain", { solid = true })
	ring(f, 10.34, 2, 0.5, 2.75, 18, { C.cream }, "Plain", { solid = true, shadow = false })
	f:cyl(0, 0.2, 0, 19.4, 1.5, C.water, "Plain", { solid = true, shadow = false, name = "Water" })
	f:cyl(0, 0.2, 0, 15.6, 1.55, shade(C.water, 1.35), "Smooth", DECO)
	f:cyl(0, 0.2, 0, 15, 1.6, C.water, "Plain", DECO)
	-- coins people threw in
	for i = 1, 14 do
		local a, r = i * 2.399, 5.9 + (i % 4) * 0.95
		f:cyl(math.sin(a) * r, 1.7, math.cos(a) * r, 1.3, 0.2, C.goldDark, "Smooth", DECO)
		f:cyl(math.sin(a) * r, 1.7, math.cos(a) * r, 0.9, 0.28, C.gold, "Smooth", DECO)
	end

	-------------------------------------------------------------- pedestal
	local p = b:sub("Pedestal")
	-- low on purpose: a higher pedestal hides the AUCTION sign from the main path
	p:box(0, 0, 0, 10, 2, 10, C.stoneDark, "Stone")
	p:box(0, 1.35, 0, 10.4, 0.4, 10.4, C.gold, "Smooth", DECO)
	-- signs on the outside of the basin
	for i = 0, 3 do
		local s = p:sub("Plaque", CFrame.Angles(0, i * math.pi / 2, 0))
		s:box(0, 0.1, 12.2, 8.4, 2.7, 0.5, C.gold, "Smooth", DECO)
		s:box(0, 0.35, 12.35, 7.9, 2.2, 0.4, C.ink, "Smooth", DECO)
		if i == 0 then -- low and to the left: the stamp needs the upper corner, both must stay readable
			s:text(CFrame.new(-0.75, 1.17, 12.6), 6.2, 1.45, "SOLID GOLD", { color = C.gold, strokeW = 0.04 })
		else
			s:text(CFrame.new(0, 1.45, 12.6), 7.7, 1.9, i == 2 and "LOOK CLOSER" or "SOLID GOLD", { color = C.gold, strokeW = 0.04 })
		end
		if i == 0 then -- the stamp somebody put on the plaque
			s:text(CFrame.new(2.95, 2.5, 12.75) * CFrame.Angles(0, 0, math.rad(12)), 3.9, 1.75, "FAKE!", { color = C.fake, stroke = C.white, strokeW = 0.07 })
		end
	end

	-------------------------------------------------------------- statue and magnifier
	-- the statue is the collectible Golden Boltbot, and of course the fake one: 6 rivets instead of 8, one orange eye, BOLTBOT G0LD, brush marks.
	-- sb = its item builder: from here on numbers are design units (0.5 studs), y = 0 is the stone, the back faces -Z
	local stand = CFrame.new(0, 2, 0.6)
	local _, sb = require(script.Parent.Collection).build("goldenboltbot", b, stand, 0.5, { fake = { count = true, color = true, label = true, seams = true } })
	-- the punch line, seen from the auction yard through the magnifier: the gold is only paint
	local TIN, TINDARK, RED, SUN = Color3.fromRGB(22, 150, 146), Color3.fromRGB(14, 104, 108), Color3.fromRGB(204, 28, 38), Color3.fromRGB(236, 176, 30)
	local G, V, CF = Items.G, Vector3.new, CFrame.new
	local BACK = CF(0, 0, -3.62) * CFrame.Angles(0, math.pi, 0) -- flat on the back of the chest, x runs as seen from behind
	-- flakes where the paint came off
	sb:mesh("statue.flakes", function()
		local t = {}
		for i, q in { { -2.9, 18.2, 1.3, 0.9 }, { 2.85, 17.7, 1, 1.5 }, { -2.8, 12.2, 1.2, 1.3 }, { 2.9, 11.9, 1.1, 0.9 }, { -1.1, 18.75, 1.5, 0.5 } } do
			local o = {}
			for k = 0, 8 do local a = math.rad(40 * k); local r = 0.72 + 0.28 * ((k * 5 + i * 3) % 4) / 3; table.insert(o, { math.cos(a) * q[3] / 2 * r, math.sin(a) * q[4] / 2 * r }) end
			table.insert(t, G.move(G.extrude(o, 0.1), BACK * CF(q[1], q[2], 0.03)))
		end
		return G.join(table.unpack(t))
	end, TIN, "Smooth")
	-- wires hang out of the control box
	for i, w in { { -1.3, 7.2, -0.9, TIN }, { -0.45, 5.6, 0.5, RED }, { 0.45, 6.6, 1.1, SUN }, { 1.25, 8, -0.4, TINDARK } } do
		sb:mesh("statue.wire" .. i, function()
			local p = {}
			for k = 0, 12 do local t = k / 12; table.insert(p, BACK * V(w[1] + w[3] * math.sin(t * 2.6) * t, 12.9 - (12.9 - w[2]) * t, 0.75 + 0.9 * math.sin(math.pi * t))) end
			return G.tube(p, 0.2, { n = 8 })
		end, w[4], "Smooth")
		sb:part(BACK * CF(w[1] + w[3] * math.sin(2.6), w[2] - 0.3, 0.75), 0.18, 0.7, 0.18, Color3.fromRGB(190, 112, 60), "Chrome")
	end
	-- a cardboard sign on a string round the neck
	local SIGN = BACK * CF(0, 16.2, 1.3) * CFrame.Angles(math.rad(-4), 0, math.rad(4))
	sb:part(SIGN, 9.6, 4.8, 0.3, C.cream, "Smooth")
	for _, y in { -2.4, 2.4 } do sb:part(SIGN * CF(0, y, 0.02), 9.9, 0.25, 0.42, Color3.fromRGB(196, 160, 110), "Smooth") end
	for _, x in { -1, 1 } do
		sb:beam(SIGN * V(x * 4.2, 2.3, 0), V(-x * 1.9, 20.6, -1.9), 0.18, 0.18, C.wood, "Smooth")
		sb:cylCF(SIGN * CF(x * 4.2, 2, 0.1) * CFrame.Angles(0, math.rad(90), 0), 0.7, 0.4, C.gold, "Smooth")
	end
	sb:text(SIGN * CF(0, 0, 0.17), 9.2, 4.4, "MADE OF\nPAINT", { color = C.ink, stroke = false, lines = 2 })
	-- the evidence: a bucket of gold paint and a brush, forgotten on the stone
	local pot = b:sub("Paint bucket", CF(-3.6, 2, -3.3) * CFrame.Angles(0, math.rad(200), 0))
	pot:cyl(0, 0, 0, 1.9, 1.7, Color3.fromRGB(150, 156, 166), "Plain", SOFT)
	for _, y in { 0, 1.55 } do pot:cyl(0, y, 0, 2.05, 0.2, Color3.fromRGB(112, 118, 128), "Smooth", DECO) end
	pot:cyl(0, 1.6, 0, 1.75, 0.2, C.gold, "Smooth", DECO)
	for _, q in { { -0.5, 1.1, 0.8 }, { 0, 0.75, 0.9 }, { 0.45, 0.95, 0.83 } } do pot:part(CF(q[1], 1.7 - q[2] / 2, q[3]), V(0.32, q[2], 0.24), C.gold, "Smooth", DECO) end -- drips
	pot:part(CF(0.55, 2.15, 0.1) * CFrame.Angles(0, 0, math.rad(-28)), V(0.34, 2, 0.34), C.wood, "Smooth", DECO)
	pot:part(CF(0.2, 1.45, 0.1) * CFrame.Angles(0, 0, math.rad(-28)), V(0.8, 0.7, 0.4), C.goldDark, "Smooth", DECO)
	pot:cyl(1.6, 0, 0.5, 1.3, 0.08, C.gold, "Smooth", DECO) -- a puddle
	magnifier(b, CFrame.new(0, 10, -3), 5.6, 4.4)
	b:box(0, 2, -4.4, 3, 2.4, 2, C.gold, "Plain", SOFT)
	b:marker("LandmarkTop", 0, 17, -3)
	-- lights without shadows. The back is always in the shade, so its two lights burn day and night
	local function spot(at, to, range, angle, bright, tag)
		local h = b:part(CFrame.lookAt(at, to), Vector3.new(0.3, 0.3, 0.3), C.white, "Smooth", { solid = false, shadow = false, t = 1, keep = true, name = "Spot" })
		local l = Instance.new("SpotLight")
		l.Face, l.Range, l.Angle, l.Brightness, l.Shadows = Enum.NormalId.Front, range, angle, bright * Kit.LIGHT, false
		l.Color = C.lamp
		l.Parent = h
		CollectionService:AddTag(l, tag)
	end
	for _, s in { -1, 1 } do spot(Vector3.new(s * 6, 2.6, -10), Vector3.new(s * 0.5, 8.5, -1), 20, 62, 1.1, "ShopLight") end
	spot(Vector3.new(0, 3.2, 12), Vector3.new(0, 10, 0), 30, 65, 1.2, "LampLight")

	-------------------------------------------------------------- four benches with flowers between them
	for i = 0, 3 do
		local a = math.rad(45 + i * 90)
		b:bench(math.sin(a) * 14.6, 0, math.cos(a) * 14.6, 45 + i * 90, C.woodLight)
	end
	return b
end

return Landmark
