--[[
	REAL OR FAKE - the two quiet corners beside the stage. Small jokes for players who look around.
	Corners.photo(parent, originCF)     a giant golden picture frame. Players stand inside it for a screenshot.
	Corners.factory(parent, originCF)   the "NOT A" FAKE FACTORY: three "identical" robots on a belt, the last one is wrong.
	Corners.build(parent)               both, at their places in the market
	Fronts look at +Z. Named for game code: PhotoSpot, CameraSpot, FactoryDoor, BeltRobot1..3 (the wrong one has Mistake = 1)
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local CollectionService = game:GetService("CollectionService")
local C, shade = Kit.C, Kit.shade
local Corners = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local GOLD, WHITE = C.gold, C.white
local V, CF = Vector3.new, CFrame.new
local function rz(deg) return CFrame.Angles(0, 0, math.rad(deg)) end

------------------------------------------------------------------ the painting behind the players: 1 letter = 1 stud
local PAINTING = {
	"SSSSSSSSSSSS",
	"SSYYSSSWWWSS",
	"SSYYSSSSWWWS",
	"TTTTTTTTTTTT",
	"TTTTPPTTTTTT",
	"TTTPPPPTTPPT",
	"TTPPPPPPPPPP",
	"GGGGPPPPLLLL",
	"GGGGGGGLLLLL",
}
local INKS = {
	S = Color3.fromRGB(74, 176, 246), T = Color3.fromRGB(150, 214, 250), Y = C.yellow, W = C.white,
	P = Color3.fromRGB(132, 108, 214), G = C.grass, L = shade(C.grass, 1.2),
}

function Corners.photo(parent, origin)
	local b = Kit.new("Photo spot", parent, origin)
	-- platform with a step all along the front and open sides
	b:box(0, 0, -1, 18, 1, 8, WHITE, "Plain", { solid = true, shadow = false })
	b:box(0, 0, -1, 19, 0.5, 9, C.stoneDark, "Smooth", { solid = true, shadow = false })
	-- painting
	local p = b:sub("Painting")
	p:box(0, 1, -4.6, 14, 12, 0.8, C.woodDark, "Smooth", { solid = true })
	p:pixels(PAINTING, INKS, CF(0, 7.5, -4), 1, 0.6, "Plain", { shadow = false, name = "Landscape" })
	p:box(0, 1, -3.9, 12, 2, 0.4, shade(C.grass, 0.8), "Plain", DECO)
	-- the red step the players stand on
	b:box(0, 1, -1.6, 8, 1, 2, C.curtain, "Plain", { solid = true, shadow = false })
	b:marker("PhotoSpot", 0, 2, -1.6)
	-- golden frame with an open middle: 12 wide, 9 high
	local f = b:sub("Frame", CF(0, 0, 1))
	f:box(0, 1, 0, 16, 2, 2, GOLD, "Plain", { solid = true })
	f:box(0, 12, 0, 16, 2, 2, GOLD, "Plain", SOFT)
	for _, s in { -1, 1 } do
		f:box(s * 7, 3, 0, 2, 9, 2, GOLD, "Plain", { solid = true })
		f:box(s * 5.75, 3, 0.2, 0.5, 9, 1.2, C.goldDark, "Smooth", DECO)
		for _, y in { 0.75, 11.75 } do f:box(s * 7, y, 0, 2.5, 2.5, 2.5, WHITE, "Smooth", SOFT) end
	end
	for _, y in { 3, 11.5 } do f:box(0, y, 0.2, 11, 0.5, 1.2, C.goldDark, "Smooth", DECO) end
	-- crown piece and name plates
	local cr = f:sub("Crown", CF(0, 15, 0))
	cr:cylZ(0, 0, 0, 5, 1.6, GOLD, "Smooth", SOFT)
	cr:cylZ(0, 0, 0.4, 4, 1.4, C.purple, "Smooth", DECO)
	cr:box(0, -0.75, 1.1, 2.2, 1.5, 0.3, WHITE, "Smooth", DECO) -- little camera
	cr:box(-0.5, 0.75, 1.1, 0.8, 0.4, 0.3, WHITE, "Smooth", DECO)
	cr:cylZ(0, 0, 1.25, 1.1, 0.3, C.ink, "Smooth", DECO)
	cr:cylZ(0, 0, 1.35, 0.6, 0.3, C.glass, "Smooth", DECO)
	f:box(0, 1.2, 1, 9, 1.6, 0.4, C.ink, "Smooth", DECO)
	f:text(CF(0, 2, 1.24), 8.8, 1.4, "THE REAL YOU", { color = GOLD, stroke = false })
	-- price tag on a string
	local t = f:sub("Price tag", CF(6.4, 4.7, 1.25) * rz(-10))
	t:box(0, 0, 0, 3.4, 1.9, 0.2, C.yellow, "Smooth", { solid = false, shadow = false }) -- only a joke: no "PriceTag" tag, or the game would write a price here
	t:text(CF(0, 0.95, 0.14), 3.2, 1.7, "PRICE-\nLESS?", { color = C.ink, stroke = false, lines = 2 })
	t:box(0, 1.9, 0, 0.2, 1.6, 0.1, C.ink, "Smooth", DECO)
	-- two show lamps on arms, bright at night
	for _, s in { -1, 1 } do
		f:beam(V(s * 4.5, 14, 0.6), V(s * 4.5, 15.4, 3), 0.4, 0.4, C.ink, "Smooth", DECO)
		f:part(CF(s * 4.5, 15.2, 3.2) * CFrame.Angles(math.rad(-40), 0, 0), V(2, 1, 1.2), C.ink, "Smooth", DECO)
		local g = f:part(CF(s * 4.5, 14.8, 2.9) * CFrame.Angles(math.rad(-40), 0, 0), V(1.6, 0.4, 0.9), C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
		if s == 1 then CollectionService:AddTag(b:light(g, 22, 1.1), "LampLight") end
	end
	-- rope posts and the mark for the friend with the camera
	for _, s in { -1, 1 } do
		b:cyl(s * 9.6, 0, 5, 1.8, 0.4, GOLD, "Smooth", DECO)
		b:cyl(s * 9.6, 0.4, 5, 0.6, 3, GOLD, "Smooth", { solid = true, shadow = false })
		b:ball(s * 9.6, 3.8, 5, 1.1, GOLD, "Smooth", DECO)
	end
	b:pad(0, 0, 11, 4, C.teal, WHITE)
	b:marker("CameraSpot", 0, 0.5, 11, 180)
	return b
end

function Corners.factory(parent, origin)
	local Items = require(script.Parent.Collection)
	local b = Kit.new("Fake factory", parent, origin)
	local WALL, ROOF = C.stone, C.navy
	-- shed
	local w = b:sub("Shed", CF(0, 0, -5))
	w:box(0, 0, 0, 17, 1, 9, C.stoneDark, "Stone", { solid = true })
	w:box(0, 1, 0, 15, 9, 8, WALL, "Brick", { solid = true })
	w:box(0, 10, 0, 16, 1, 9, WHITE, "Plain", SOFT)
	-- saw-tooth roof: the shape everybody reads as "factory"
	for i = -1, 1 do
		w:wedge(i * 5, 11, 0, 8, 4, 5, 90, ROOF, "Plain", SOFT)
		w:box(i * 5 - 2.55, 11.5, 0, 0.3, 2.8, 6, C.lamp, "Neon", { solid = false, shadow = false, tag = "WindowGlow" })
	end
	-- chimney with block smoke
	local ch = b:sub("Chimney", CF(5.5, 11, -7.3))
	ch:box(0, 0, 0, 3, 7, 3, C.curtain, "Plain", SOFT)
	ch:box(0, 7, 0, 4, 1, 4, WHITE, "Plain", SOFT)
	for i, q in { { 0.2, 8.4, 0, 2 }, { 1.2, 10.6, 0.3, 3 }, { 3, 13.8, -0.4, 4 } } do ch:box(q[1], q[2], q[3], q[4], q[4], q[4], shade(WHITE, 1 - i * 0.03), "Plain", DECO) end
	-- the sign says what it is, the crooked plank says it is not
	local s = b:sub("Sign", CF(0, 0, -0.9))
	s:box(0, 6.95, 0, 13, 3, 0.8, C.ink, "Smooth", DECO)
	s:box(0, 6.65, -0.05, 13.6, 3.6, 0.6, GOLD, "Smooth", DECO)
	s:text(CF(0, 8.45, 0.45), 12.6, 2.7, "FAKE FACTORY", { color = C.yellow, strokeW = 0.05 })
	local n = s:sub("Plank", CF(-4.4, 11.4, 0.6) * rz(9))
	n:box(0, -1.1, 0, 6.6, 2.2, 0.5, C.woodLight, "Smooth", DECO)
	n:text(CF(0, 0, 0.3), 6.2, 2, "NOT A", { color = C.fake, stroke = WHITE, strokeW = 0.06 })
	for _, x in { -2.9, 2.9 } do n:cylZ(x, 0.6, 0.3, 0.45, 0.3, C.ink, "Smooth", DECO) end
	-- closed door with an excuse
	local d = b:sub("Door", CF(4.4, 1, -1))
	d:box(0, 0, 0, 5, 6, 0.6, WHITE, "Smooth", DECO)
	d:box(0, 0, 0.2, 4, 5.5, 0.6, C.teal, "Plank", { solid = false, shadow = false, turn = true })
	d:ball(1.4, 2.8, 0.7, 0.6, GOLD, "Smooth", DECO)
	d:part(CF(-0.1, 4, 0.6) * rz(-4), V(3.6, 1.7, 0.2), C.cream, "Smooth", DECO)
	d:text(CF(-0.1, 4, 0.72) * rz(-4), 3.4, 1.5, "NOTHING TO\nSEE HERE", { color = C.ink, stroke = false, lines = 2 })
	b:marker("FactoryDoor", 10, 0.2, -0.5) -- beside the shed: between belt and crate it was too tight
	-- dark hatch where the belt comes out
	local h = b:sub("Hatch", CF(-5, 1, -1))
	h:box(0, 0.5, 0, 4.6, 5.4, 0.6, WHITE, "Smooth", DECO)
	h:box(0, 1, 0.2, 3.6, 4.4, 0.6, C.ink, "Smooth", DECO)
	for i = -1, 1 do h:box(i * 1.2, 3.6 - math.abs(i) * 0.3, 0.6, 1.1, 1.8, 0.15, C.navyLight, "Smooth", DECO) end
	-- the belt: out of the hatch, then along the front into the crate
	local t = b:sub("Belt", CF(0, 0, 2.5))
	t:box(-5, 2, -2.25, 3, 0.95, 2.6, C.navy, "Smooth", { solid = true, shadow = false })
	t:box(-0.5, 2, 0, 12, 1, 3, C.navy, "Plain", { solid = true })
	for _, x in { -6.5, 5.5 } do t:cylZ(x, 2.5, 0, 0.94, 3.14, C.navyLight, "Smooth", DECO) end
	for _, x in { -5.5, 0, 4.5 } do t:box(x, 0, 0, 1, 2, 2, C.yellow, "Plain", SOFT) end
	for i = 0, 5 do t:box(-5.5 + i * 2, 1.9, 1.52, 0.9, 1.2, 0.14, i % 2 == 0 and C.yellow or C.ink, "Smooth", DECO) end
	for i, x in { -4.4, -0.6, 3.2 } do
		-- the third one has a mistake: the wrong eye, like the fake in the guidebook. still: the belt moves them, nothing else
		local r = Items.place(t, "boltbot", CF(x, 3, 0), 2.7, 3.2, 2.6, { turn = 0, still = true, fake = i == 3 and { color = true } or nil })
		if r then
			r.Name = "BeltRobot" .. i
			r:SetAttribute("Slot", i)
			for n, p in { V(-5, 3, -4.4), V(-5, 3, 0), V(5.4, 3, 0), V(8.3, -3.4, 0) } do r:SetAttribute("P" .. n, t.origin * CF(p) * CFrame.Angles(0, math.pi, 0)) end
			CollectionService:AddTag(r, "BeltRobot")
			if i == 3 then r:SetAttribute("Mistake", 1) end
		end
	end
	-- the open crate they hop into
	local k = b:sub("Open crate", CF(8.3, 0, 2.5))
	for i = 0, 3 do
		local q = k:sub("Side", CFrame.Angles(0, i * math.pi / 2, 0))
		q:box(0, 0.4, 1.8, 3, 2, 0.4, C.woodLight, "Plain", { solid = true })
		q:box(0, 2.3, 1.8, 3.4, 0.45, 0.6, C.wood, "Smooth", DECO)
		q:box(0, 0, 1.8, 3.4, 0.45, 0.6, C.wood, "Smooth", DECO)
		q:box(1.8, 0, 1.8, 0.7, 2.9, 0.7, C.woodDark, "Smooth", SOFT)
	end
	k:box(0, 0.1, 0, 3.2, 1.2, 3.2, C.woodDark, "Smooth", DECO)
	for i, q in { { -0.7, 0.6, 12 }, { 0.75, -0.5, -20 } } do -- heads of the ones before
		local h = k:sub("Head", CF(q[1], 1.2, q[2]) * CFrame.Angles(0, math.rad(q[3]), math.rad(i * 6)))
		h:box(0, 0, 0, 1.5, 1.2, 1.3, C.teal, "Smooth", DECO)
		h:cylX(0, 0.68, 0, 0.34, 2.3, C.red, "Smooth", DECO)
		h:cyl(0, 1.16, 0, 1.75, 0.18, C.red, "Smooth", DECO)
		h:cyl(0, 1.3, 0, 1.15, 0.3, C.red, "Smooth", DECO)
		for _, x in { -0.38, 0.38 } do
			h:cylZ(x, 0.68, 0.62, 0.56, 0.16, WHITE, "Smooth", DECO)
			h:cylZ(x, 0.68, 0.7, 0.32, 0.1, i == 1 and C.orange or C.red, "Smooth", DECO)
		end
	end
	k:part(CF(0, 1.45, 2.06) * rz(-7), V(3.2, 1.3, 0.12), C.real, "Smooth", DECO)
	k:text(CF(0, 1.45, 2.16) * rz(-7), 3, 1.2, "100% REAL", { strokeW = 0.07 })
	b:barrel(-9.2, 0, -1.5, 3, 4, C.teal, WHITE)
	-- one lamp over the belt
	b:beam(V(0, 6.2, -1), V(0, 7, 1.6), 0.4, 0.4, C.ink, "Smooth", DECO)
	b:cyl(0, 6.1, 1.8, 2, 0.8, C.teal, "Smooth", DECO)
	local g = b:cyl(0, 5.8, 1.8, 1.3, 0.4, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
	CollectionService:AddTag(b:light(g, 20, 1), "LampLight")
	return b
end

function Corners.build(parent)
	local P = Layout.PLAY
	Corners.photo(parent, CF(P.x0 + 19, 0, P.z0 + 15) * CFrame.Angles(0, math.rad(45), 0))
	Corners.factory(parent, CF(P.x1 - 18.5, 0, P.z0 + 14.5) * CFrame.Angles(0, math.rad(-45), 0))
end

return Corners
