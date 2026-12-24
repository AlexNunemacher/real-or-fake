--[[
	REAL OR FAKE - the middle of the square: a wishing fountain with the "solid gold" Boltbot statue
	The joke: the gold paint is coming off. Even the market's own statue is a fake. The proof is on its back, behind a giant magnifying glass.
	Landmark.build(parent, originCF)   origin = middle of the fountain, on the ground. The statue looks at +Z (arriving players).
	Named for game code: Lens (magnifier glass), Water
]]
local Kit = require(script.Parent.Kit)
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
	p:box(0, 2, 0, 9, 1, 9, C.stone, "Stone", SOFT)
	p:box(0, 2.25, 0, 9.4, 0.5, 9.4, C.gold, "Smooth", DECO)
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
	local st = b:sub("Statue", CFrame.new(0, 3, 0.75))
	local G = script.Parent:FindFirstChild("Goods") and require(script.Parent.Goods)
	if G and G.robot then
		G.robot(st, CFrame.new(), 1, { colors = { main = C.gold, dark = C.goldDark, accent = C.white }, statue = true })
	end
	-- the punch line, seen from the auction yard through the magnifier: the gold is only paint. x and y as seen from behind
	local back = st:sub("Punchline", CFrame.Angles(0, math.pi, 0))
	local TIN, TINDARK = Color3.fromRGB(26, 186, 208), Color3.fromRGB(16, 128, 146)
	-- an open hatch with loose wires
	back:box(0, 2.4, 2.65, 4.4, 3.2, 0.25, C.goldDark, "Smooth", DECO)
	back:box(0, 2.6, 2.75, 4, 2.8, 0.25, C.ink, "Smooth", DECO)
	back:part(CFrame.new(-2.1, 4, 2.8) * CFrame.Angles(0, math.rad(-62), 0) * CFrame.new(-1.9, 0, 0), Vector3.new(3.8, 2.8, 0.3), C.gold, "Smooth", DECO)
	for i, w in { { -1.3, 3.9, 24, 2.1, C.teal }, { -0.3, 3.6, -16, 2.4, C.red }, { 0.7, 4.1, 32, 1.9, C.yellow }, { 1.4, 3.5, -28, 1.7, C.teal } } do
		back:part(CFrame.new(w[1], w[2], 2.98 + i * 0.05) * CFrame.Angles(0, 0, math.rad(w[3])), Vector3.new(0.38, w[4], 0.3), w[5], "Smooth", DECO)
	end
	back:box(1.35, 2.75, 3, 0.7, 0.7, 0.5, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
	-- a note on the head
	local note = back:sub("Note", CFrame.new(0.5, 8.7, 3.1) * CFrame.Angles(0, 0, math.rad(8)))
	note:box(0, -1.35, 0, 5.4, 2.7, 0.2, C.cream, "Smooth", DECO)
	note:text(CFrame.new(0, 0, 0.13), 5.2, 2.5, "MADE OF\nPAINT", { color = C.ink, stroke = false, lines = 2 })
	note:box(0, 1.1, 0.05, 0.6, 0.6, 0.4, C.red, "Smooth", DECO)
	-- spots where the paint came off: x, y, z (robot units, z = the side it lies on), width, height
	for i, q in { { -3.1, 10.2, 1, 1.4, 1 }, { 3.2, 7, 1, 1, 1.4 }, { -2.4, 6.6, 1, 1.6, 0.7 }, { 3, 10.6, 1, 1, 0.6 } } do
		back:box(q[1], q[2] - q[5] / 2, 3.02, q[4], q[5], 0.12, i % 2 == 0 and TIN or TINDARK, "Smooth", DECO)
	end
	for i, q in { { -3.5, 10.7, 3.02, 1, 0.8 }, { 3.55, 6.5, 3.02, 0.9, 0.6 }, { -2.5, 2.5, 2.02, 0.8, 1 } } do -- and a few on the front
		st:box(q[1], q[2] - q[5] / 2, q[3], q[4], q[5], 0.12, i % 2 == 0 and TINDARK or TIN, "Smooth", DECO)
	end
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
