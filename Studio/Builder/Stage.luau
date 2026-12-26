--[[
	REAL OR FAKE - the auction stage with the market bell tower, and the yard in front of it
	Stage.build(parent, originCF)   origin = middle of the stage front, on the ground. Front faces +Z.
	Size: about 100 wide, 46 deep (z -40 .. +12), 92 high. The yard in front of it reaches to z +61, its places are in Layout.YARD.
	Markers: ItemSlot, HostSpot, SellerSpot, BidSpot_1..8, StampHome_REAL, StampHome_FAKE, StampHit
	Named for game code: Stamp_REAL, Stamp_FAKE, Bell, ClockLabel, LotScreen, BidScreen, HostBanner, MythicName (also a tag. Attribute Item = whose name it is)
]]
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local C, shade = Kit.C, Kit.shade
local Stage = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }

local PURPLE, DEEP, GOLD, WHITE = C.royal, C.royalDark, C.gold, C.white

------------------------------------------------------------------ side towers of the stage
local function sideTower(b, s)
	local t = b:sub("Side tower", CFrame.new(s * 33, 0, -6))
	t:box(0, 0, 0, 10, 2, 10, C.stoneDark, "Stone")
	t:box(0, 2, 0, 9, 1, 9, GOLD, "Plain", SOFT)
	t:box(0, 3, 0, 8, 47, 8, PURPLE, "Brick")
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do t:box(x * 3.75, 3, z * 3.75, 1.56, 47, 1.56, DEEP, "Smooth", SOFT) end end
	for _, y in { 14, 28 } do
		t:box(0, y, 0, 9.5, 1, 9.5, GOLD, "Smooth", SOFT)
		t:box(0, y + 1, 0, 9.2, 0.5, 9.2, WHITE, "Smooth", DECO)
	end
	-- tall lit windows, front and outer side
	for _, y in { 5, 18 } do
		t:box(0, y, 4.05, 4, 7, 0.4, WHITE, "Smooth", DECO)
		t:box(0, y + 0.5, 4.3, 3, 5, 0.3, C.lamp, "Neon", { solid = false, shadow = false, tag = "WindowGlow" })
		t:cylZ(0, y + 5.5, 4.3, 3, 0.3, C.lamp, "Neon", { solid = false, shadow = false, tag = "WindowGlow" })
		t:box(0, y + 0.5, 4.5, 0.4, 6, 0.3, DEEP, "Smooth", DECO)
		t:box(0, y + 3, 4.5, 3, 0.4, 0.3, DEEP, "Smooth", DECO)
		t:box(0, y - 0.5, 4.6, 5, 0.75, 1.2, GOLD, "Smooth", DECO)
		t:box(s * 4.05, y, 0, 0.4, 7, 4, WHITE, "Smooth", DECO)
		t:box(s * 4.3, y + 0.5, 0, 0.3, 6, 3, C.lamp, "Neon", { solid = false, shadow = false, tag = "WindowGlow" })
		t:box(s * 4.5, y + 3, 0, 0.3, 0.4, 3, DEEP, "Smooth", DECO)
	end
	-- crown and pointed roof
	t:box(0, 50, 0, 11, 1, 11, WHITE, "Plain", SOFT)
	t:box(0, 51, 0, 10, 1, 10, GOLD, "Plain", SOFT)
	for i, w in { 9, 7, 5, 3 } do t:box(0, 50 + i * 2, 0, w, 2, w, i % 2 == 1 and C.curtain or C.curtainDark, "Plain", SOFT) end
	t:box(0, 60, 0, 1, 1, 1, GOLD, "Plain", DECO)
	t:ball(0, 62, 0, 2.4, GOLD, "Smooth", DECO)
	t:box(0, 63, 0, 0.5, 6, 0.5, C.navy, "Smooth", DECO)
	t:wedgeCF(CFrame.new(s * 2.2, 67.6, 0) * CFrame.Angles(0, -s * math.pi / 2, 0), Vector3.new(0.25, 2.6, 4), C.curtain, "Smooth", DECO)
end

------------------------------------------------------------------ clock face, front = +Z of cf
local function clock(b, cf, k, side)
	local f = b:sub("Clock", cf)
	f:cylZ(0, 0, 0.4, 15 * k, 1.2, GOLD, "Plain", DECO)
	f:cylZ(0, 0, 0.75, 13.4 * k, 1, C.ink, "Smooth", DECO)
	f:cylZ(0, 0, 0.95, 12.4 * k, 1, WHITE, "Smooth", { solid = false, shadow = false, name = "Face", tag = "ClockFace" })
	if side == 0 then -- the market day on the dial. One turn = one market day (375 seconds), so 1 degree is about 1 second: gold = the bell (15 s), purple = five lots and the results (210 s), see Config.DAY and Config.LOT of the game code
		for i = -2, 18 do
			local wide = i < 0 and 7.5 or 195 / 19
			local a = math.rad((i + 0.5) * wide)
			f:part(CFrame.new(math.sin(a) * 5.3 * k, math.cos(a) * 5.3 * k, 1.45 + i % 2 * 0.02) * CFrame.Angles(0, 0, -a), Vector3.new((i < 0 and 0.82 or 1.14) * k, 1.7 * k, 0.1), i < 0 and GOLD or C.purple, "Smooth", DECO)
		end
		-- a little bell stands where the 12 would be. Each piece: y, width, height
		for _, q in { { 5.95, 1.1, 0.7 }, { 5.2, 1.7, 1.2 }, { 4.4, 2.5, 0.6 }, { 3.95, 0.7, 0.5 } } do
			f:part(CFrame.new(0, q[1] * k, 1.6), Vector3.new((q[2] + 0.5) * k, (q[3] + 0.5) * k, 0.1), C.ink, "Smooth", DECO)
			f:part(CFrame.new(0, q[1] * k, 1.69), Vector3.new(q[2] * k, q[3] * k, 0.1), GOLD, "Smooth", DECO)
		end
	end
	for h = side == 0 and 1 or 0, 11 do
		local a = h * math.pi / 6
		f:part(CFrame.new(math.sin(a) * 5.2 * k, math.cos(a) * 5.2 * k, 1.5) * CFrame.Angles(0, 0, -a), Vector3.new((h % 3 == 0 and 0.9 or 0.5) * k, (h % 3 == 0 and 1.4 or 0.9) * k, 0.2), h % 3 == 0 and C.curtain or C.ink, "Smooth", DECO)
	end
	local hand1 = f:part(CFrame.Angles(0, 0, math.rad(-300)) * CFrame.new(0, 1.7 * k, 1.65), Vector3.new(0.9 * k, 4 * k, 0.25), C.ink, "Smooth", { solid = false, shadow = false, name = "HourHand", tag = "ClockHand" })
	local hand2 = f:part(CFrame.Angles(0, 0, math.rad(-60)) * CFrame.new(0, 2.4 * k, 1.85), Vector3.new(0.6 * k, 5.4 * k, 0.25), C.curtain, "Smooth", { solid = false, shadow = false, name = "MinuteHand", tag = "ClockHand" })
	hand1:SetAttribute("Side", side)
	hand2:SetAttribute("Side", side)
	-- MarketLife turns the hands: centre of the clock in the world, and where the hand sits on it at 12
	for h, arm in { [hand1] = Vector3.new(0, 1.7 * k, 1.65), [hand2] = Vector3.new(0, 2.4 * k, 1.85) } do h:SetAttribute("Clock", f.origin); h:SetAttribute("Arm", arm) end
	f:cylZ(0, 0, 1.9, 1.4 * k, 0.5, GOLD, "Smooth", DECO)
	return f
end

------------------------------------------------------------------ the market bell tower
local function bellTower(b)
	local t = b:sub("Bell tower", CFrame.new(0, 6, -31))
	t:box(0, -6, 0, 20, 9, 18, C.stoneDark, "Stone")
	t:box(0, 3, 0, 16, 61, 16, C.cream, "Brick")
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do
		t:box(x * 7.5, 3, z * 7.5, 3, 61, 3, PURPLE, "Plain", SOFT)
	end end
	for _, y in { 20, 40 } do t:box(0, y, 0, 18.5, 1, 18.5, GOLD, "Smooth", SOFT) end
	t:box(0, 47, 0, 19, 1, 19, WHITE, "Plain", SOFT)
	t:box(0, 64, 0, 20, 1, 20, WHITE, "Plain", SOFT)
	t:box(0, 65, 0, 19, 1, 19, GOLD, "Plain", SOFT)
	-- clocks on the sides and the back, the big one for the square sits on the sign
	for i = 1, 3 do clock(t, CFrame.new(0, 56, 0) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new(0, 0, 8), 0.9, i) end
	-- open belfry
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do
		t:box(x * 7, 66, z * 7, 3, 12, 3, PURPLE, "Plain", SOFT)
		t:box(x * 7, 66, z * 7, 3.75, 1, 3.75, GOLD, "Smooth", DECO)
		t:box(x * 7, 77, z * 7, 3.75, 1, 3.75, GOLD, "Smooth", DECO)
	end end
	for i = 0, 3 do -- little rails
		local r = t:sub("Rail", CFrame.Angles(0, i * math.pi / 2, 0))
		r:box(0, 68.5, 7, 11, 1, 1, WHITE, "Plain", DECO)
		for _, x in { -3.5, 0, 3.5 } do r:box(x, 66, 7, 1, 2.5, 1, WHITE, "Smooth", DECO) end
	end
	-- the bell: stacked rings make the bell shape
	local bell = t:sub("Bell", CFrame.new(0, 0, 0))
	for _, r in { { 69, 8.6, 1 }, { 70, 7.4, 1 }, { 71, 6.4, 2 }, { 73, 5.6, 1.5 }, { 74.5, 4, 1 } } do bell:cyl(0, r[1], 0, r[2], r[3], GOLD, "Plain", SOFT) end
	bell:cyl(0, 70.2, 0, 7.8, 0.4, C.goldDark, "Smooth", DECO)
	bell:ball(0, 68.8, 0, 2.2, C.navy, "Smooth", DECO)
	bell:box(0, 75.5, 0, 1.5, 2, 1.5, C.navy, "Smooth", DECO)
	t:box(0, 77, 0, 12, 1, 2, C.woodDark, "Plain", SOFT)
	-- roof
	t:box(0, 78, 0, 20, 1, 20, WHITE, "Plain", SOFT)
	for i = 1, 6 do
		local w = 20 - i * 3
		t:box(0, 77 + i * 2, 0, w, 2, w, i % 2 == 1 and C.curtain or C.curtainDark, "Plain", SOFT)
	end
	t:box(0, 91, 0, 1, 3, 1, GOLD, "Plain", DECO)
	t:ball(0, 95, 0, 3, GOLD, "Smooth", DECO)
end

------------------------------------------------------------------ giant stamp, handle up. origin = middle of the printing face
local function stamp(b, name, cf, col, word)
	local s = b:sub("Stamp_" .. name, cf)
	s:box(0, 0, 0, 9, 1, 5, col, "Neon", DECO)
	s:box(0, 1, 0, 10, 3, 6, shade(col, 0.85), "Plain", SOFT)
	s:box(0, 4, 0, 8, 0.75, 4.5, C.woodDark, "Smooth", SOFT)
	s:cyl(0, 4.75, 0, 2.4, 1.75, C.wood, "Smooth", SOFT)
	s:ball(0, 7.6, 0, 3.4, C.wood, "Smooth", SOFT)
	s:box(0, 9, 0, 1, 1.5, 1, C.navy, "Smooth", DECO)
	for _, yaw in { 0, 180 } do
		s:box(0, 1.4, yaw == 0 and 3.05 or -3.05, 8.6, 2.2, 0.2, C.ink, "Smooth", DECO)
		s:text(CFrame.new(0, 2.5, 0) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, 0, 3.2), 8.4, 2.1, word, { strokeW = 0.05, color = shade(col, 1.45) })
	end
	s.model.PrimaryPart = s.model:FindFirstChildWhichIsA("BasePart")
	return s
end

local function screen(b, name, cf, title, body, col)
	local s = b:sub(name, cf)
	s:box(0, -5.5, -0.6, 17, 11, 1, C.navy, "Plain", SOFT)
	s:box(0, -5, -0.05, 16, 10, 0.4, GOLD, "Smooth", DECO)
	s:box(0, -4.5, 0.2, 15, 9, 0.3, C.ink, "Smooth", DECO)
	-- the number above, one short word below: 8 players must read this from 60 studs away on a phone.
	-- (The other way round the host's head and the item covered the number for half of the bid stands)
	s:box(0, -4.45, 0.4, 15, 3.05, 0.2, col, "Smooth", DECO)
	local head = s:text(CFrame.new(0, -2.92, 0.65), 14.6, 2.9, title, { name = "Title", strokeW = 0.07, pad = 0.02 })
	local holder = s:text(CFrame.new(0, 1.65, 0.5), 14.4, 5.4, body, { name = "Body", strokeW = 0.05, pad = 0.03, color = name == "BidScreen" and C.lamp or WHITE })
	if name == "LotScreen" then CollectionService:AddTag(head, "AuctionTitle"); CollectionService:AddTag(holder, "AuctionCountdown") end
	for _, x in { -6, 6 } do s:box(x, 5.5, -0.5, 0.5, 9, 0.5, C.navy, "Smooth", DECO) end
	return s
end

function Stage.build(parent, origin)
	local b = Kit.new("Auction stage", parent, origin)

	-------------------------------------------------------------- deck
	local d = b:sub("Deck")
	d:span(-29, 0, -23, 29, 4, 0, DEEP, "Plain")
	d:span(-29, 4, -23, 29, 5, 0, C.woodLight, "Plank")
	d:span(-29.5, 3.5, -0.2, 29.5, 4.5, 0.75, GOLD, "Smooth", SOFT)
	for i = 0, 3 do for _, s in { -1, 1 } do
		local x = s * (15 + i * 4)
		if i ~= 1 and i ~= 2 then d:box(x, 0.5, 0.1, 3, 3, 0.6, PURPLE, "Plain", DECO) end
	end end
	-- round front part where the item is shown
	d:cyl(0, 0, 0, 24, 4, PURPLE, "Plain")
	d:cyl(0, 0, 0, 25, 1, GOLD, "Smooth", SOFT)
	d:cyl(0, 3.5, 0, 25, 1, GOLD, "Smooth", SOFT)
	d:cyl(0, 4.5, 0, 24, 1, WHITE, "Smooth")
	d:cyl(0, 4.6, 0, 22, 1, PURPLE, "Plain", { solid = false, shadow = false })
	d:cyl(0, 4.7, 0, 13, 1, GOLD, "Smooth", DECO)
	d:cyl(0, 4.75, 0, 12, 1, DEEP, "Plain", DECO)
	-- show table
	d:cyl(0, 5.5, 0, 8, 0.75, GOLD, "Smooth", SOFT)
	d:cyl(0, 6, 0, 5, 2, WHITE, "Plain")
	d:cyl(0, 8, 0, 7, 0.75, GOLD, "Smooth", SOFT)
	d:cyl(0, 8.5, 0, 6, 0.5, C.curtain, "Smooth", { solid = false, shadow = false, name = "Turntable" })
	b:marker("ItemSlot", 0, 9, 0, 0, { Scale = 0.6 }) -- Scale on a slot = the size of the item, so nothing pokes into its neighbour
	-- between two auctions a covered item waits here. Game code hides the model "Mystery item" (tag MysteryItem) when the first lot comes
	local my = b:sub("Mystery item", CFrame.new(0, 9, 0))
	CollectionService:AddTag(my.model, "MysteryItem")
	my:cyl(0, 0, 0, 4.4, 3.4, PURPLE, "Smooth", { solid = false })
	my:ball(0, 3.4, 0, 4.4, PURPLE, "Smooth", { solid = false })
	for i = 0, 9 do -- folds of the cloth
		local a = math.rad(18 + i * 36)
		my:cyl(math.sin(a) * 2.05, 0, math.cos(a) * 2.05, 1.3, i % 2 == 0 and 3.2 or 2.8, i % 2 == 0 and shade(PURPLE, 1.12) or DEEP, "Smooth", DECO)
	end
	my:cyl(0, 0, 0, 5.2, 0.35, GOLD, "Smooth", DECO)
	my:ball(0, 5.7, 0, 0.9, GOLD, "Smooth", DECO)
	my:letters("?", CFrame.new(0, 2.7, 2.6), 0.5, 0.4, GOLD, "Smooth", { back = C.ink, edge = 0.4, name = "Question", shadow = false })
	b:marker("StampHit", 0, 13, 0)

	-- stairs left and right, with a purple runner and low walls
	for _, s in { -1, 1 } do
		local x = s * 21
		d:stairs(x, 0, 10, 10, 1, 2, 5, C.stone, "Stone")
		-- Soft: if the runner were solid, one step would be 1.1 high, and the path finder would want a jump there
		for i = 1, 5 do d:box(x, i - 0.95, 10 - (i - 0.5) * 2, 6, 1.05, 2.05, PURPLE, "Plain", { solid = false, shadow = false, attr = { Soft = true } }) end
		for _, q in { -5.5, 5.5 } do
			for i = 1, 4 do -- side walls: 2 long and 1 higher each, the last one 3 long
				local len = i == 4 and 3 or 2
				d:box(x + q, 0, 11 - i * 2 - len / 2, 1, 2 + i, len, WHITE, "Plain", { solid = i == 4, shadow = false })
			end
			d:box(x + q, 0, 10, 2, 3, 2, GOLD, "Plain")
			d:ball(x + q, 3.9, 10, 1.8, WHITE, "Smooth", DECO)
		end
	end

	-------------------------------------------------------------- frame
	sideTower(b, -1)
	sideTower(b, 1)
	bellTower(b)

	local f = b:sub("Marquee")
	f:span(-33, 32, -3.1, 33, 46, -0.5, DEEP, "Plain", { solid = false })
	f:span(-34, 46, -3.5, 34, 47, 0, GOLD, "Plain", SOFT)
	f:span(-34, 31, -3.5, 34, 32, 0, GOLD, "Plain", SOFT)
	for _, s in { -1, 1 } do f:span(s * 34, 32, -3.5, s * 33, 46, 0, GOLD, "Plain", SOFT) end
	f:letters("AUCTION", CFrame.new(0, 39, -0.5), 2, 1.5, GOLD, "Plain", { gap = 0.5, back = C.ink, edge = 0.3, name = "Sign" })
	-- light bulbs all round the sign
	local k = 0
	local function bulb(x, y) k += 1; f:box(x, y - 0.4, 0.15, 0.8, 0.8, 0.6, k % 2 == 0 and WHITE or C.lamp, "Neon", { solid = false, shadow = false, tag = "MarqueeBulb", attr = { I = k } }) end
	for x = -32, 32, 4 do bulb(x, 46.5) end
	for y = 43, 35, -4 do bulb(33.5, y) end
	for x = 32, -32, -4 do bulb(x, 31.5) end
	for y = 35, 43, 4 do bulb(-33.5, y) end
	-- crest: the host's name, then the big market clock
	f:span(-24, 47, -4, 24, 52, -1, PURPLE, "Plain", SOFT)
	f:span(-24.5, 52, -4.25, 24.5, 52.75, -0.6, WHITE, "Smooth", DECO)
	for _, s in { -1, 1 } do
		f:box(s * 25, 47, -2.5, 2, 6, 3, DEEP, "Plain", SOFT)
		f:box(s * 25, 53, -2.5, 2, 2, 2, GOLD, "Plain", DECO)
		f:box(s * 14, 52.75, -2.5, 4, 1.25, 2.3, GOLD, "Plain", DECO)
		f:box(s * 11, 52.75, -2.5, 4, 3, 2.5, DEEP, "Plain", DECO)
	end
	f:cylZ(0, 60, -2.6, 18, 3, DEEP, "Plain", SOFT)
	clock(f, CFrame.new(0, 60, -1.2), 1.05, 0)
	local hb = b:sub("HostBanner", CFrame.new(0, 49.5, -0.9))
	hb:box(0, -1.9, 0, 38, 3.8, 0.5, C.ink, "Smooth", DECO)
	local line = hb:text(CFrame.new(0, 0, 0.35), 37, 3.6, "AUCTION AT THE BELL", { name = "HostName", strokeW = 0.05, color = C.lamp, dist = 400, pad = 0.02 })
	CollectionService:AddTag(line, "AuctionLine") -- MarketLife shows the countdown here, or the host's name
	-- three soft lamps in front of the big letters, only at night
	for _, x in { -22, 0, 22 } do
		local h = f:box(x, 38.5, 9, 0.5, 0.5, 0.5, WHITE, "Smooth", { solid = false, shadow = false, t = 1, name = "SignLight" })
		CollectionService:AddTag(b:light(h, 24, 1.75, Color3.fromRGB(255, 222, 170)), "StageLight")
	end
	-- ceiling of the opening
	f:span(-29, 30, -22, 29, 31, -3, C.navy, "Plain", { solid = false })

	-------------------------------------------------------------- curtains
	local c = b:sub("Curtains")
	c:span(-29, 5, -23, 29, 31, -21.9, C.navy, "Plain")
	for _, s in { -1, 1 } do c:span(s * 29.9, 5, -22, s * 29, 31, -9, C.navy, "Plain") end
	c:curtain(-28, 28, 5, 30, -20.5, C.curtain, C.curtainDark, 2)
	for _, s in { -1, 1 } do
		local x0, x1 = math.min(s * 29, s * 26), math.max(s * 29, s * 26)
		c:curtain(x0, x1, 5, 30, -4, PURPLE, DEEP, 1.5)
		c:box(s * 27.4, 14, -4, 3.6, 1, 2.6, GOLD, "Smooth", DECO)
	end
	for i = 0, 11 do -- scalloped top cloth
		local x = -27.5 + i * 5
		c:box(x, 28, -2.2, 5, 3, 0.7, i % 2 == 0 and C.curtain or C.curtainDark, "Smooth", DECO)
		c:cylZ(x, 28, -2.2, 5, 0.7, i % 2 == 0 and C.curtain or C.curtainDark, "Smooth", DECO)
		c:cylZ(x, 27.9, -1.75, 1.6, 0.3, GOLD, "Smooth", DECO)
	end
	-- the emblem: tick for real, cross for fake. It stays quiet purple behind the item and lights up only at the reveal:
	-- the game sets Workspace attribute Reveal to "REAL" or "FAKE" (see MarketLife), nil makes it quiet again
	local QUIET, SOFTMARK = Color3.fromRGB(72, 40, 142), Color3.fromRGB(122, 92, 200)
	local function lit(p, half, col) -- remembers both colours for the reveal
		p:SetAttribute("Half", half)
		p:SetAttribute("Quiet", p.Color)
		p:SetAttribute("Bright", col)
		CollectionService:AddTag(p, "Emblem")
	end
	local e = b:sub("Emblem", CFrame.new(0, 19.5, -18.4))
	e:cylZ(0, 0, 0, 17, 0.8, GOLD, "Plain", DECO)
	e:cylZ(0, 0, 0.3, 15.4, 0.8, C.ink, "Smooth", DECO)
	for i = 0, 6 do -- two half discs made of steps
		local x = 0.25 + i
		local h = 2 * math.sqrt(math.max(0, 7.2 * 7.2 - (i + 0.5) * (i + 0.5)))
		lit(e:box(-x - 0.5, -h / 2, 0.75, 1, h, 0.4, QUIET, "Smooth", DECO), "REAL", C.real)
		lit(e:box(x + 0.5, -h / 2, 0.75, 1, h, 0.4, QUIET, "Smooth", DECO), "FAKE", C.fake)
	end
	lit(e:part(CFrame.new(-5.05, -0.7, 1.1) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.2, 2.8, 0.5), SOFTMARK, "Smooth", DECO), "REAL", WHITE)
	lit(e:part(CFrame.new(-3, 0.35, 1.15) * CFrame.Angles(0, 0, math.rad(-38)), Vector3.new(1.2, 5, 0.5), SOFTMARK, "Smooth", DECO), "REAL", WHITE)
	for _, r in { -45, 45 } do lit(e:part(CFrame.new(3.6, 0, r > 0 and 1.1 or 1.15) * CFrame.Angles(0, 0, math.rad(r)), Vector3.new(1.2, 5, 0.5), SOFTMARK, "Smooth", DECO), "FAKE", WHITE) end

	-------------------------------------------------------------- stamps on their rail
	local st = b:sub("Stamps")
	st.model:SetAttribute("Soft", true) -- game code may move them, so they stay soft (Install.solids)
	st:box(0, 30, 2.5, 26, 1, 2, C.navy, "Plain", SOFT)
	for _, x in { -12, 12 } do st:box(x, 30.2, 0.5, 2.2, 1, 4, GOLD, "Smooth", DECO) end
	stamp(st, "REAL", CFrame.new(-6, 20, 2.5), C.real, "REAL")
	stamp(st, "FAKE", CFrame.new(6, 20, 2.5), C.fake, "FAKE")
	b:marker("StampHome_REAL", -6, 20, 2.5)
	b:marker("StampHome_FAKE", 6, 20, 2.5)

	-------------------------------------------------------------- screens, desk, speakers, lights
	screen(b, "LotScreen", CFrame.new(-19.5, 18.5, -8) * CFrame.Angles(0, math.rad(16), 0), "TO GO", "3:25", PURPLE)
	screen(b, "BidScreen", CFrame.new(19.5, 18.5, -8) * CFrame.Angles(0, math.rad(-16), 0), "TOP BID", "$ ?", C.curtain)

	local p = b:sub("Host desk", CFrame.new(-17, 5, -5) * CFrame.Angles(0, math.rad(18), 0))
	p:box(0, 0, 0, 6, 0.5, 4, GOLD, "Smooth", SOFT)
	p:box(0, 0.5, 0, 5, 3.5, 3, C.wood, "Plain")
	p:box(0, 1, 1.6, 3, 2.5, 0.3, C.woodDark, "Smooth", DECO)
	p:box(0, 1.35, 1.8, 1.8, 1.8, 0.2, GOLD, "Smooth", DECO)
	p:box(0, 4, 0, 6, 0.75, 4, C.woodLight, "Plain", SOFT)
	p:cyl(1.4, 4.75, 0.4, 1.6, 0.3, C.woodDark, "Smooth", DECO)
	p:cylX(1.4, 5.7, 0.4, 1, 1.7, C.woodDark, "Smooth", DECO)
	p:part(CFrame.new(1.4, 5.7, -0.9), Vector3.new(0.35, 0.35, 2.2), C.woodLight, "Smooth", DECO)
	p:box(-1.4, 4.75, 0, 1.8, 0.2, 1.4, WHITE, "Smooth", DECO)
	-- a step behind the desk: without it only the top of the player's head shows
	local step = p:sub("Step", CFrame.new(0, 0, -3.6))
	step:box(0, 0, 0, 5, 2, 3, PURPLE, "Plain", { solid = true })
	step:box(0, 1.75, 0, 5.4, 0.3, 3.3, GOLD, "Smooth", { solid = true })
	p:marker("HostSpot", 0, 2.1, -3.6)
	-- the three winners of the results, and the camera for the big moments: table, stamps and both screens in one picture
	for i, q in { { 0, 9 }, { -5.5, 7.5 }, { 5.5, 7.5 } } do b:marker("WinnerSpot_" .. i, q[1], 5.5, q[2], 0, { Place = i }) end
	b:camera("AuctionCam", Vector3.new(0, 13, 36), Vector3.new(0, 14, 0))
	b:marker("SellerSpot", 9, 5.5, 1, -8) -- opposite the host: every bid stand sees who sells, and the item stays free
	d:cyl(9, 5.5, 1, 4, 0.2, WHITE, "Smooth", DECO) -- not wider: the round front of the stage ends here
	d:cyl(9, 5.5, 1, 3.2, 0.25, C.curtain, "Plain", DECO)

	for _, s in { -1, 1 } do
		local v = b:sub("Speaker", CFrame.new(s * 26, 5, 0 - 1.8))
		v:box(0, 0, 0, 4, 8, 3, C.navy, "Plain")
		for _, q in { { 2.4, 3 }, { 5.6, 2.2 } } do
			v:cylZ(0, q[1], 1.55, q[2], 0.3, GOLD, "Smooth", DECO)
			v:cylZ(0, q[1], 1.65, q[2] - 0.6, 0.35, C.ink, "Smooth", DECO)
			v:cylZ(0, q[1], 1.8, q[2] * 0.35, 0.4, C.navyLight, "Smooth", DECO)
		end
	end
	-- foot lights along the front edge
	for _, x in { -27, -15, 15, 27 } do
		d:box(x, 5, -0.6, 1.9, 1, 1.2, C.navy, "Smooth", DECO)
		d:box(x, 5.2, -1.3, 1.5, 0.8, 0.3, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
	end
	-- spot lights hanging under the sign, aimed at the show table
	local l = b:sub("Spot lights")
	for i, x in { -22, -11, 11, 22 } do
		local at, to = Vector3.new(x, 29, 1.5), Vector3.new(0, 9, 0)
		local cf = CFrame.lookAt(at, to)
		l:box(x, 29.8, 1.5, 0.6, 1.5, 0.6, C.navy, "Smooth", DECO)
		l:cylCF(cf * CFrame.Angles(0, math.pi / 2, 0), 2.6, 3, C.navy, "Smooth", DECO)
		local lens = l:cylCF(cf * CFrame.new(0, 0, -1.55) * CFrame.Angles(0, math.pi / 2, 0), 2.1, 0.2, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.WorldCFrame = CFrame.new() -- set after parenting
		a0.Parent, a1.Parent = lens, lens
		a0.WorldPosition = (b.origin * cf * CFrame.new(0, 0, -1.7)).Position
		a1.WorldPosition = (b.origin * CFrame.new(to)).Position
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = a0, a1
		beam.FaceCamera = true
		beam.Width0, beam.Width1 = 1.6, 8
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Color = ColorSequence.new(i % 2 == 0 and Color3.fromRGB(255, 214, 140) or Color3.fromRGB(220, 170, 255))
		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 1) })
		beam.Enabled = false
		beam.Parent = lens
		CollectionService:AddTag(beam, "StageBeam")
		if x == -11 or x == 11 then
			local sp = Instance.new("SpotLight")
			sp.Face, sp.Angle, sp.Range, sp.Brightness, sp.Shadows = Enum.NormalId.Front, 50, 40, 0.48, false
			sp.Color = Color3.fromRGB(255, 240, 215) -- nearly white: players must see the true colours of the item
			local holder = l:part(cf * CFrame.new(0, 0, -1.8), Vector3.new(0.2, 0.2, 0.2), WHITE, "Smooth", { solid = false, shadow = false, t = 1, keep = true })
			sp.Enabled = false
			sp.Parent = holder
			CollectionService:AddTag(sp, "StageLight")
		end
	end
	-- soft fill light, so the curtain and the emblem stay bright all day. Keep it low: at graphics level 8 the white parts burn out quickly
	for _, x in { -13, 13 } do
		local h = b:part(CFrame.new(x, 24, -9), Vector3.new(0.2, 0.2, 0.2), WHITE, "Smooth", { solid = false, shadow = false, t = 1, name = "Fill" })
		CollectionService:AddTag(b:light(h, 34, 1, Color3.fromRGB(255, 226, 190)), "StageFill")
	end
	-------------------------------------------------------------- side wings: the show windows of the Mythics, the items that can only be won here
	local Items, MYTHIC = require(script.Parent.Collection), Color3.fromRGB(255, 112, 182)
	for _, s in { -1, 1 } do
		local w = b:sub("Wing", CFrame.new(s * 45, 0, -7))
		w:box(0, 0, 0, 16, 2, 12, C.stoneDark, "Stone")
		w:span(-7, 2, -5, 7, 17, -1.6, C.cream, "Brick")
		for _, x in { -1, 1 } do w:span(x * 7, 2, -1.6, x * 5.5, 17, 5, C.cream, "Brick") end
		for _, x in { -6.5, 6.5 } do w:box(x, 2, 4.5, 2, 15, 2, PURPLE, "Plain", SOFT) end
		-- one wide window below, two high ones above. Dark cloth behind the items, so they shine
		w:span(-5.5, 2.4, -1.6, 5.5, 14.2, -1.1, C.navy, "Smooth", DECO)
		for _, x in { -1, 1 } do w:span(x * 5.6, 3, -1.1, x * 5.4, 14, 4.6, C.navy, "Smooth", DECO) end
		for _, q in { { 2, 3.2 }, { 8, 9 }, { 14, 17 } } do w:span(-5.5, q[1], -1.6, 5.5, q[2], 5, PURPLE, "Smooth", { solid = true, shadow = false }) end
		w:span(-0.4, 9, -1.1, 0.4, 14, 4.8, PURPLE, "Smooth", DECO)
		local rooms = { { 0, 3.2, 10.6, 4.3, 5.6 }, { -2.95, 9, 4.7, 4.5, 5.2 }, { 2.95, 9, 4.7, 4.5, 5.2 } } -- middle, floor, width, height, depth
		for i, q in rooms do
			local id = Layout.MYTHICS[s < 0 and 1 or 2][i]
			local x, y, half = q[1], q[2], q[3] / 2
			w:box(x, y, 1.8, q[3], 0.25, 6, C.curtain, "Smooth", DECO)
			for _, e in { -1, 1 } do w:box(x + e * (half + 0.1), y - 0.05, 4.95, 0.3, i == 1 and 4.9 or 5.1, 0.4, GOLD, "Smooth", DECO) end
			w:box(x, y + (i == 1 and 4.75 or 4.95), 4.6, q[3], 0.25, 0.8, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
			local info = Items.info[id]
			if info then Items.place(w, id, CFrame.new(x, y + 0.25, 1.9), q[3] - 0.5, q[4] - 0.25, q[5], { full = true, turn = i == 1 and math.sign(info.yaw or 1) * 12 or nil })
			else w:text(CFrame.new(x, y + 2.4, 1), 3, 3.4, "?", { color = MYTHIC }) end
			w:box(x, y - 0.93, 5, math.min(q[3], 9), 0.86, 0.24, C.ink, "Smooth", DECO)
			local plate = w:text(CFrame.new(x, y - 0.5, 5.15), math.min(q[3], 9) - 0.2, 0.86, info and string.upper(info.name) or "?", { color = MYTHIC, stroke = false, pad = 0.02, dist = 90, name = "MythicName" })
			plate:SetAttribute("Item", id) -- two of them arrive with a weekly drop. Until then the game writes COMING SOON on their plates
			CollectionService:AddTag(plate, "MythicName")
		end
		w:box(0, 14.25, 5, 10.6, 2.6, 0.3, C.ink, "Smooth", DECO)
		w:text(CFrame.new(0, 15.95, 5.2), 10.2, 1.7, "MYTHICS", { color = GOLD, strokeW = 0.05, name = "MythicSign" })
		w:text(CFrame.new(0, 14.82, 5.2), 10.2, 0.9, "ONLY AT THE AUCTION", { color = C.white, stroke = false, dist = 120 })
		CollectionService:AddTag(b:light(w:box(0, 13.2, 3.4, 0.3, 0.3, 0.3, WHITE, "Smooth", { solid = false, shadow = false, t = 1, name = "WindowLight" }), 18, 0.8, Color3.fromRGB(255, 236, 214)), "ShopLight")
		w:box(0, 17, 0, 16, 1, 12, WHITE, "Plain", SOFT)
		w:box(0, 18, 0, 14, 2, 10, C.curtain, "Plain", SOFT)
		w:box(0, 20, 0, 10, 2, 6, C.curtainDark, "Plain", SOFT)

	end
	return b
end

------------------------------------------------------------------ yard: bidder stands, carpet, one row of benches
function Stage.yard(parent, origin)
	local b = Kit.new("Auction yard", parent, origin)
	b:pad(0, 0, 0, 1, PURPLE) -- hidden under the stage, keeps the group centred
	-- purple carpet from the crossing up to the round front
	local far = Layout.YARD.floor.z + Layout.YARD.floor.r
	b:span(-6, 0, 12, 6, 0.3, far, GOLD, "Smooth", { solid = false, shadow = false })
	b:span(-5, 0.05, 11.9, 5, 0.4, far + 0.1, PURPLE, "Plain", { solid = false, shadow = false })
	for i, shop in Layout.SHOPS do -- stand 3 has the colour of shop 3, and so on
		local M = C[shop.color]
		local s = b:sub("Bid stand " .. i, Layout.stand(i))
		s:cyl(0, 0, 1, 7, 0.36, WHITE, "Smooth", DECO)
		s:cyl(0, 0, 1, 6, 0.5, M, "Plain", DECO)
		s:box(0, 0, -1.5, 4, 0.75, 2.5, shade(M, 0.7), "Smooth", SOFT)
		s:box(0, 0.5, -1.5, 3, 3, 1.5, M, "Plain")
		s:box(0, 3.5, -1.5, 4, 0.5, 2.5, WHITE, "Smooth", SOFT)
		-- the REAL / FAKE paddle
		s:box(1.1, 4, -1.5, 0.35, 1.4, 0.35, C.wood, "Smooth", DECO)
		s:cylZ(1.1, 6.5, -1.38, 2.6, 0.25, C.real, "Smooth", DECO) -- green tick towards the player, red cross behind
		s:cylZ(1.1, 6.5, -1.62, 2.6, 0.25, C.fake, "Smooth", DECO)
		s:part(CFrame.new(0.66, 6.29, -1.2) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(0.36, 0.84, 0.16), WHITE, "Smooth", DECO)
		s:part(CFrame.new(1.28, 6.6, -1.19) * CFrame.Angles(0, 0, math.rad(-38)), Vector3.new(0.36, 1.5, 0.18), WHITE, "Smooth", DECO)
		for _, r in { -45, 45 } do s:part(CFrame.new(1.1, 6.5, r > 0 and -1.8 or -1.81) * CFrame.Angles(0, 0, math.rad(r)), Vector3.new(0.36, 1.6, r > 0 and 0.16 or 0.18), WHITE, "Smooth", DECO) end
		s:text(CFrame.new(0, 2, -2.3) * CFrame.Angles(0, math.pi, 0), 2.6, 2.6, tostring(i), { strokeW = 0.07, dist = 120 }) -- towards the stage
		s:text(CFrame.new(0, 2, -0.7), 2.6, 2.6, tostring(i), { strokeW = 0.07, dist = 90 }) -- towards the player
		s:text(CFrame.new(0, 0.53, 2.05) * CFrame.Angles(-math.pi / 2, 0, 0), 3.2, 3.2, tostring(i), { strokeW = 0.06, dist = 70 }) -- on the floor, readable for the player
		s:marker("BidSpot_" .. i, 0, 0.5, 1.2, 180, { Seat = i })
	end
	-- one row of benches far behind the stands: between them the bidders and their cameras have room
	for _, s in { -1, 1 } do for i = 1, 3 do b:sub("Bench", Layout.bench(s, i)):bench(0, 0, 0, 0, C.woodLight) end end
	-- at the start of the carpet two words on the ground point at the stands beside the yard
	for _, q in { { -1, "THROW STUFF" }, { 1, "NEXT ITEMS" } } do
		local x = q[1] * 20
		b:text(CFrame.new(x, 0.16, 66) * CFrame.Angles(-math.pi / 2, 0, 0), 13, 2.6, q[2], { color = PURPLE, stroke = false, pad = 0, dist = 90, name = "FloorWord" })
		for _, a in { -1, 1 } do -- an arrow head out of two bars
			b:part(CFrame.new(x + q[1] * 8.6, 0.13 + a * 0.01, 66 + a * 0.75) * CFrame.Angles(0, math.rad(q[1] * a * 45), 0), Vector3.new(2.6, 0.08, 0.7), PURPLE, "Smooth", DECO)
		end
	end
	-- rope posts along the carpet. They start behind the cameras of stand 4 and 5: closer to the stage a post stood in front of the player there
	for _, s in { -1, 1 } do
		local last
		for i = 0, 2 do
			local x, z = s * 6, 45 + i * 5
			b:cyl(x, 0, z, 1.6, 0.4, GOLD, "Smooth", DECO)
			b:cyl(x, 0.4, z, 0.6, 3, GOLD, "Smooth", { solid = true, shadow = false })
			b:ball(x, 3.7, z, 1.1, GOLD, "Smooth", DECO)
			local q = Vector3.new(x, 3.1, z)
			if last then local m = (last + q) / 2 - Vector3.new(0, 0.7, 0); b:beam(last, m, 0.35, 0.35, C.curtain, "Smooth", DECO); b:beam(m, q, 0.35, 0.35, C.curtain, "Smooth", DECO) end
			last = q
		end
	end
	return b
end

return Stage
