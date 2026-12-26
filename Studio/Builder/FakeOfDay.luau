--[[
	REAL OR FAKE - "Fake of the Day": a round striped tent with one item in a glass case
	Every player in the world sees the same item and gets one guess a day.
	FakeOfDay.build(parent, originCF)   origin = middle of the tent, on the ground. Front faces +Z. About 31 wide, 31 deep, 38 high.
	Markers: DailyItem (put the item of the day here), VoteReal, VoteFake (where a player stands to vote)
	Named for game code: ButtonReal, ButtonFake, FooledText, Sample (the example item, remove it)
	The game also writes the small text under FooledText (Client/World, World.score): it is the only other text on the board Score. Do not add a third one
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local CollectionService = game:GetService("CollectionService")
local C, shade = Kit.C, Kit.shade
local FakeOfDay = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local RED, CREAM, GOLD, WHITE = C.curtain, C.cream, C.gold, C.white

-- a flat triangle between three local points, made of two wedges
local function tri(b, p, q, r, thick, col, mat, o)
	local pq, pr, qr = q - p, r - p, r - q
	local a, c, d = pq:Dot(pq), pr:Dot(pr), qr:Dot(qr)
	if a > c and a > d then p, r = r, p elseif c > d and c > a then p, q = q, p end
	pq, pr, qr = q - p, r - p, r - q
	local right = pr:Cross(pq).Unit
	local up = qr:Cross(right).Unit
	local back = qr.Unit
	local h = math.abs(pq:Dot(up))
	b:wedgeCF(CFrame.fromMatrix((p + q) / 2, right, up, back), Vector3.new(thick, h, math.abs(pq:Dot(back))), col, mat, o)
	b:wedgeCF(CFrame.fromMatrix((p + r) / 2, -right, up, -back), Vector3.new(thick, h, math.abs(pr:Dot(back))), col, mat, o)
end
FakeOfDay.tri = tri

function FakeOfDay.build(parent, origin)

	local ring = require(script.Parent.Landmark).ring
	local b = Kit.new("Fake of the Day", parent, origin)

	-------------------------------------------------------------- round floor with two steps
	local f = b:sub("Floor")
	f:cyl(0, 0, 0, 31, 0.5, C.stoneDark, "Smooth", { solid = true, shadow = false })
	f:cyl(0, 0, 0, 30, 1, WHITE, "Smooth", { solid = true, shadow = false })
	f:cyl(0, 0, 0, 29, 1.08, C.stone, "Stone", DECO)
	ring(f, 11.63, 1.1, 1, 2, 20, { RED, CREAM }, "Plain", { solid = true, shadow = false })
	f:cyl(0, 0.5, 0, 22.2, 1.55, C.plaza, "Plaza", { solid = true, shadow = false })

	-------------------------------------------------------------- six columns and the ring they carry
	local N = 12
	for i = 0, 5 do
		local s = b:sub("Column", CFrame.Angles(0, math.rad(30 + i * 60), 0) * CFrame.new(0, 2, 10.2))
		s:box(0, 0, 0, 3, 1, 3, GOLD, "Plain", { solid = true })
		s:box(0, 1, 0, 2, 11, 2, WHITE, "Plain", { solid = true })
		s:box(0, 6, 0, 2.5, 0.5, 2.5, RED, "Smooth", DECO)
		s:box(0, 12, 0, 3, 1, 3, GOLD, "Plain", SOFT)
	end
	ring(b, 10.196, 15, 1, 2, N, { WHITE }, "Plain", SOFT)
	ring(b, 10.4, 16, 0.5, 2.6, N, { GOLD }, "Smooth", SOFT)

	-------------------------------------------------------------- tent roof: a pointed top on a flatter skirt, striped
	local t = b:sub("Tent")
	local function at(i, r, y) local a = 2 * math.pi * (i - 0.5) / N return Vector3.new(math.sin(a) * r, y, math.cos(a) * r) end
	local TOP = Vector3.new(0, 30, 0)
	local cloth = { solid = false }
	for i = 1, N do
		local col = i % 2 == 1 and RED or CREAM
		local a0, a1 = at(i, 6.2, 22), at(i + 1, 6.2, 22)
		local b0, b1 = at(i, 15, 16.4), at(i + 1, 15, 16.4)
		tri(t, a0, a1, TOP, 0.4, col, "Smooth", cloth)
		tri(t, a0, b0, b1, 0.4, col, "Smooth", cloth)
		tri(t, a0, a1, b1, 0.4, col, "Smooth", cloth)
		-- hanging edge with three round tips
		local s = t:sub("Edge", CFrame.Angles(0, 2 * math.pi * i / N, 0) * CFrame.new(0, 16.4, 15 * math.cos(math.pi / N) - 0.1))
		local w = 2 * 15 * math.sin(math.pi / N)
		s:box(0, -1.3, 0, w, 1.5, 0.4, col, "Smooth", DECO)
		for q = -1, 1 do s:cylZ(q * w / 3, -1.3, 0, w / 3, 0.4, col, "Smooth", DECO) end
	end
	t:cyl(0, 29, 0, 3, 1, GOLD, "Smooth", DECO)
	t:cyl(0, 30, 0, 2, 1, WHITE, "Smooth", DECO)
	-- big question mark on top, readable from both sides
	for _, yaw in { 0, 180 } do t:letters("?", CFrame.new(0, 35, 0) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, 0, 0.35), 1.5, 0.8, GOLD, "Smooth", { back = C.ink, edge = 0.4, name = "Question" }) end

	-------------------------------------------------------------- sign over the entrance
	local g = b:sub("Sign", CFrame.new(0, 12.9, 15.2))
	-- two lines: a long narrow sign was half hidden from the arrival
	local tilt = CFrame.Angles(math.rad(-6), 0, 0)
	g:part(CFrame.new(0, 2.9, 0) * tilt, Vector3.new(12, 6, 1), GOLD, "Plain", SOFT)
	g:part(CFrame.new(0, 2.9, 0.3) * tilt, Vector3.new(11, 5, 1), C.ink, "Smooth", DECO)
	g:text(CFrame.new(0, 2.9, 0.3) * tilt * CFrame.new(0, 0, 0.55), 10.6, 4.8, "FAKE OF\nTHE DAY", { lines = 2, strokeW = 0.05, pad = 0.03, grad = { WHITE, Color3.fromRGB(255, 214, 120) } })
	for _, x in { -6, 6 } do g:ball(x, 2.9, 0.1, 2.2, RED, "Smooth", DECO) end

	-------------------------------------------------------------- the item in its glass case
	local p = b:sub("Case", CFrame.new(0, 2, 0))
	p:box(0, 0, 0, 6, 1, 6, C.navy, "Plain", { solid = true })
	p:box(0, 1, 0, 5, 2, 5, WHITE, "Plain", { solid = true })
	p:box(0, 3, 0, 6, 0.75, 6, GOLD, "Smooth", { solid = true })
	p:box(0, 3.75, 0, 4.6, 0.3, 4.6, RED, "Smooth", DECO)
	p:box(0, 3.75, 0, 5.4, 7, 5.4, C.glass, "Glass", { solid = true, shadow = false, t = 0.72, name = "Glass" })
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do p:box(x * 2.7, 3.75, z * 2.7, 0.4, 7, 0.4, GOLD, "Smooth", DECO) end end
	p:box(0, 10.7, 0, 6.2, 0.6, 6.2, GOLD, "Smooth", DECO)
	p:box(0, 11.3, 0, 4, 0.4, 4, C.navy, "Smooth", DECO)
	b:marker("DailyItem", 0, 6.05, 0, 0, { Scale = 0.52 })
	require(script.Parent.Collection).place(p:sub("Sample"), Layout.DAILY.item, CFrame.new(0, 4.05, 0), 4.6, 6.3, 4.6, { full = true, fake = Layout.DAILY.fake })
	local lamp = p:box(0, 10.5, 0, 3, 0.2, 3, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
	CollectionService:AddTag(b:light(lamp, 24, 1.1, Color3.fromRGB(255, 236, 200)), "ShopLight")

	-------------------------------------------------------------- the two vote stands, REAL left and FAKE right
	for i, q in { { -6, "REAL", C.real }, { 6, "FAKE", C.fake } } do
		local s = b:sub("Vote " .. q[2], CFrame.new(q[1], 1, 13) * CFrame.Angles(0, math.rad(q[1] * 2.4), 0))
		s:box(0, 0, 0, 3, 0.5, 3, C.navy, "Smooth", { solid = true })
		s:box(0, 0.5, 0, 2, 3, 2, WHITE, "Plain", { solid = true }) -- high enough that the button does not hang over the word
		s:part(CFrame.new(0, 3.9, 0.1) * CFrame.Angles(math.rad(24), 0, 0), Vector3.new(3.4, 0.8, 3.2), GOLD, "Smooth", SOFT)
		s:cylCF(CFrame.new(0, 4.35, 0.3) * CFrame.Angles(math.rad(24), 0, 0) * CFrame.Angles(0, 0, math.pi / 2), 2.4, 0.7, q[3], "Neon", { solid = false, shadow = false, name = i == 1 and "ButtonReal" or "ButtonFake" })
		s:box(0, 0.75, 1.1, 2.8, 1.5, 0.3, q[3], "Smooth", DECO)
		s:text(CFrame.new(0, 1.5, 1.3), 2.7, 1.4, q[2], { strokeW = 0.07 })
		s:marker(i == 1 and "VoteReal" or "VoteFake", 0, 0.2, 3.4, 180)
	end

	-------------------------------------------------------------- board with the score of today. The game writes the number
	-- on the far side, so the way from the side stairs to the two buttons stays free
	local s = b:sub("Score", CFrame.new(15, 0, 11.4) * CFrame.Angles(0, math.rad(-24), 0))
	for _, x in { -2.6, 2.6 } do s:box(x, 0, -0.3, 0.8, 7.4, 0.8, C.wood, "Smooth", { solid = true }) end
	s:box(0, 2, 0, 6.6, 5.6, 0.7, C.woodDark, "Smooth", SOFT)
	s:box(0, 2.35, 0.2, 5.9, 4.9, 0.7, CREAM, "Smooth", DECO)
	s:text(CFrame.new(0, 5.4, 0.62), 5.6, 2.8, "81%", { name = "FooledText", color = C.fake, stroke = WHITE, strokeW = 0.06 })
	s:text(CFrame.new(0, 3.4, 0.62), 5.6, 1.7, "WERE FOOLED\nTODAY", { color = C.ink, stroke = false, lines = 2 })

	b:planter(-13.5, 0, 11.4, 4, 3, RED, { WHITE, C.yellow, C.pink })
	return b
end

return FakeOfDay
