--[[
	REAL OR FAKE - market stall, open to the front and the back
	Stall.build(parent, originCF, { id, name, a = "pink", top = "duck", goods = {6 names} })
	Footprint about 17 x 14. Markers: VendorSpot, PickSlot_1..6 (1-3 front, 4-6 back)
	Stall.mini.<name>(builder, cf, unit) = tiny goods that only stalls sell (tools and snacks)
]]
local Kit = require(script.Parent.Kit)
local C, shade = Kit.C, Kit.shade
local Stall = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }

------------------------------------------------------------------ little goods. unit = studs per design unit, about 10 units tall
local mini = {}
Stall.mini = mini
local function maker(b, cf, u, name)
	local s = b:sub(name, cf)
	local m = {}
	function m.box(x, y, z, sx, sy, sz, col, mat) return s:box(x * u, y * u, z * u, sx * u, sy * u, sz * u, col, mat or "Smooth", DECO) end
	function m.cyl(x, y, z, d, h, col, mat) return s:cyl(x * u, y * u, z * u, d * u, h * u, col, mat or "Smooth", DECO) end
	function m.cylZ(x, y, z, d, l, col, mat, o) return s:cylZ(x * u, y * u, z * u, d * u, l * u, col, mat or "Smooth", o or DECO) end
	function m.ball(x, y, z, d, col, mat) return s:ball(x * u, y * u, z * u, d * u, col, mat or "Smooth", DECO) end
	function m.part(c, size, col, mat) return s:part(CFrame.new(c.Position * u) * c.Rotation, size * u, col, mat or "Smooth", DECO) end
	return m, s
end
function mini.magnifier(b, cf, u)
	local m = maker(b, cf * CFrame.Angles(0, 0, math.rad(-18)), u, "Magnifier")
	m.box(0, -0.4, 0, 1.4, 4.2, 1.4, C.wood)
	m.box(0, 3.6, 0, 1.8, 0.8, 1.8, C.gold)
	m.cylZ(0, 7.6, 0, 7.2, 1.2, C.navy)
	m.cylZ(0, 7.6, 0, 6.2, 1.3, C.gold)
	m.cylZ(0, 7.6, 0, 5.4, 1.4, C.glass)
	m.part(CFrame.new(-1, 8.3, 0.75) * CFrame.Angles(0, 0, math.rad(-35)), Vector3.new(0.8, 3, 0.1), C.white)
end
function mini.scale(b, cf, u)
	local m = maker(b, cf, u, "Scale")
	m.box(0, 0, 0, 8, 1, 6, C.navy)
	m.box(0, 1, 0, 6, 4, 4.5, C.blue)
	m.cylZ(0, 3, 2.2, 3.4, 0.4, C.white)
	m.box(0, 3, 2.5, 0.4, 1.5, 0.2, C.fake)
	m.box(0, 5, 0, 1.2, 1.6, 1.2, C.navy)
	m.cyl(0, 6.4, 0, 8, 0.8, C.gold)
	m.box(0, 7.2, 0, 2.6, 2.6, 2.6, C.orange)
end
function mini.uvlamp(b, cf, u)
	local m = maker(b, cf, u, "UV lamp")
	m.cyl(0, 0, 0, 5.5, 1, C.navy)
	m.box(0, 1, 0, 1, 6, 1, C.navyLight)
	m.box(0, 6.5, 1.4, 2.4, 2.4, 6, C.purple)
	m.box(0, 6.2, 1.9, 1.6, 0.4, 4, Color3.fromRGB(196, 150, 255), "Neon")
	m.box(0, 8.9, -0.6, 1, 0.6, 1, C.gold)
end
function mini.stamp(b, cf, u)
	local m = maker(b, cf, u, "Stamp")
	m.box(0, 0, 0, 7, 1, 5, C.fake)
	m.box(0, 1, 0, 6.4, 1.4, 4.4, C.woodDark)
	m.cyl(0, 2.4, 0, 2, 3, C.wood)
	m.ball(0, 6.4, 0, 3.6, C.wood)
end
function mini.book(b, cf, u)
	local m = maker(b, cf, u, "Book")
	local red = Color3.fromRGB(150, 40, 70)
	m.box(0.2, 0.5, 0, 7.2, 10, 3.6, C.cream)
	for _, z in { -2.1, 2.1 } do m.box(0, 0, z, 8, 11, 0.8, red) end
	m.box(-4, 0, 0, 1, 11.2, 5.2, shade(red, 0.72))
	for _, y in { 1.8, 8.2 } do m.box(-4.2, y, 0, 1.2, 1, 5.5, C.gold) end
	m.box(3.9, 4.8, 0, 0.7, 1.6, 5.3, C.gold)
	m.part(CFrame.new(0, 5.7, 2.6) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(2.8, 2.8, 0.5), C.gold)
	m.part(CFrame.new(0, 5.7, 2.8) * CFrame.Angles(0, 0, math.rad(45)), Vector3.new(1.7, 1.7, 0.5), C.sky)
end
function mini.popcorn(b, cf, u)
	local m = maker(b, cf, u, "Popcorn")
	m.box(0, 0, 0, 5, 6.4, 5, C.white)
	for _, x in { -1.8, 0, 1.8 } do m.box(x, 0.2, 0, 0.9, 6, 5.3, C.curtain) end
	m.box(0, 6, 0, 5.8, 1, 5.8, C.white)
	m.box(-0.8, 7, 0.4, 3, 2.2, 3, C.cream)
	m.box(1.4, 7, -0.8, 2.4, 1.6, 2.4, Color3.fromRGB(255, 232, 160))
	m.box(1, 7, 1.6, 1.8, 1.4, 1.8, C.cream)
end
function mini.cup(b, cf, u)
	local m = maker(b, cf, u, "Drink")
	m.cyl(0, 0, 0, 4.4, 6, C.teal)
	m.cyl(0, 2, 0, 4.6, 1.8, C.white)
	m.cyl(0, 6, 0, 5, 0.8, C.white)
	m.part(CFrame.new(0.7, 8.2, 0) * CFrame.Angles(0, 0, math.rad(-14)), Vector3.new(0.7, 4.5, 0.7), C.curtain)
end
function mini.icecream(b, cf, u)
	local m = maker(b, cf, u, "Ice cream")
	m.cyl(0, 0, 0, 3.4, 0.8, C.navy)
	m.cyl(0, 0.8, 0, 1.8, 1.6, C.woodLight)
	m.cyl(0, 2.4, 0, 2.8, 2.4, C.woodLight)
	m.ball(0, 6, 0, 4.4, C.pink)
	m.ball(0, 8.4, 0, 3.4, C.cream)
	m.ball(0, 10.2, 0, 1.2, C.curtain)
end
function mini.donut(b, cf, u)
	local m = maker(b, cf, u, "Donut")
	m.box(0, 0, 0, 5, 1, 3, C.navy)
	m.cylZ(0, 5, 0, 7.6, 2.2, C.woodLight)
	m.cylZ(0, 5, 0.3, 6.8, 2.2, C.pink)
	m.cylZ(0, 5, 0.2, 2.4, 2.6, C.ink)
	for i = 1, 4 do local a = i * 1.57 + 0.5; m.box(math.cos(a) * 2.3, 4.8 + math.sin(a) * 2.3, 1.45, 0.9, 0.5, 0.3, i % 2 == 0 and C.white or C.yellow) end
end

local function placeItem(b, name, cf, unit) -- unit = size for tools and snacks (about 10 high). Collectibles are made to fit into the same room
	if mini[name] then return mini[name](b, cf, unit) end
	local id, fake = string.gsub(name, "%?$", "")
	local item = require(script.Parent.Collection).place(b, id, cf, unit * 13, unit * 11.5, unit * 11, { fake = fake > 0 and require(script.Parent.Layout).STALL_FAKE or nil })
	if item then return item end
	b:part(cf * CFrame.new(0, unit * 5, 0), Vector3.new(unit * 6, unit * 10, unit * 6), C.stone, "Smooth", DECO) -- not built yet
end
Stall.placeItem = placeItem

------------------------------------------------------------------ the stall
function Stall.build(parent, origin, o)
	local A = C[o.a] or C.orange
	local D, P = shade(A, 0.72), shade(A, 1.5)
	local b = Kit.new("Stall " .. o.id, parent, origin)
	b.model:SetAttribute("Stall", o.id)

	-- rug
	b:box(0, 0, 0, 20, 0.2, 14, C.white, "Smooth", DECO)
	b:box(0, 0, 0, 19, 0.3, 13, P, "Plain", DECO)

	-- posts and beams
	for _, x in { -7, 7 } do for _, z in { -4, 4 } do
		b:box(x, 0, z, 2, 1, 2, D, "Plain")
		b:box(x, 1, z, 1, 8, 1, C.white, "Plain", { solid = true })
		b:box(x, 9, z, 2, 1, 2, D, "Plain", SOFT)
	end end
	for _, x in { -7, 7 } do
		b:box(x, 0, 0, 1, 3, 6, C.woodLight, "Plank", { solid = true, shadow = false })
		b:box(x, 3, 0, 1.5, 0.55, 7, D, "Smooth", DECO)
	end

	-- cloth roof on both sides, five wide stripes, and closed ends
	for _, yaw in { 0, 180 } do
		b:sub("Side", CFrame.Angles(0, math.rad(yaw), 0)):awning(0, 13, 0, 15, 6.325, 3, A, C.white, { stripe = 3, rail = D, tips = 2, flap = 0.7 })
	end
	for _, x in { -7, 7 } do for _, q in { { 2.7, 0 }, { -2.7, 180 } } do b:wedge(x, 9.95, q[1], 0.6, 2.8, 5.4, q[2], P, "Smooth", DECO) end end
	b:box(0, 12.9, 0, 16, 0.75, 1.75, D, "Smooth", SOFT)
	-- the two ends: a round sign that shows from the side what is sold here, coloured squares, and goods on the side of the main path
	for _, s in { -1, 1 } do
		b:cylX(s * 7.45, 10.5, 0, 3.4, 0.5, C.gold, "Smooth", DECO)
		b:cylX(s * 7.55, 10.5, 0, 2.9, 0.55, C.navy, "Smooth", DECO)
		placeItem(b, o.top, CFrame.new(s * 7.95, 9.55, 0) * CFrame.Angles(0, s * math.pi / 2, 0), 0.19)
		for i, z in { -1.5, 1.5 } do b:box(s * 7.55, 0.5, z, 0.3, 2, 2, i == 1 and A or C.white, "Plain", DECO) end
	end
	local inner = origin.Position.X < 0 and 1 or -1
	for i, z in { -1.7, 1.7 } do placeItem(b, o.goods[i == 1 and 2 or 5], CFrame.new(inner * 7, 3.55, z) * CFrame.Angles(0, inner * math.pi / 2, 0), 0.19) end

	--[[ the two stalls opposite shop 2 and 6 are closed towards the street. Whoever looks at such a shop has the camera exactly here:
		it stops at this wall instead of looking at the shop from behind a post ]]
	if o.wall then
		local e = b:sub("Street wall", CFrame.new(-inner * 7, 0, 0) * CFrame.Angles(0, -inner * math.pi / 2, 0)) -- front = the street
		e:box(0, 3, 0, 7, 6, 0.6, P, "Plain", { solid = true })
		for _, y in { 3.55, 8.6 } do e:box(0, y, 0.35, 7, 0.4, 0.3, D, "Smooth", DECO) end
		if o.wall == "notes" then -- things people have lost
			local paper = { C.white, C.yellow, C.cream }
			for i, x in { -2.2, 0, 2.2 } do
				local n = e:sub("Note", CFrame.new(x, i == 2 and 4.5 or 4.9, 0.4) * CFrame.Angles(0, 0, math.rad(({ 5, -3, -6 })[i])))
				n:box(0, 0, 0, 1.9, 2.8, 0.2, paper[i], "Smooth", DECO)
				n:box(0, 2.45, 0.1, 0.4, 0.4, 0.3, C.red, "Smooth", DECO)
				if i == 1 then -- one sock
					n:box(-0.15, 1, 0.12, 0.6, 1.1, 0.15, C.teal, "Smooth", DECO)
					n:box(0.15, 0.5, 0.12, 1.2, 0.6, 0.15, C.teal, "Smooth", DECO)
					n:box(-0.15, 1.75, 0.12, 0.7, 0.35, 0.2, C.curtain, "Smooth", DECO)
				elseif i == 2 then -- a key
					n:cylZ(0, 1.75, 0.15, 0.9, 0.15, C.navy, "Smooth", DECO)
					n:cylZ(0, 1.75, 0.18, 0.4, 0.15, paper[i], "Smooth", DECO)
					n:box(0, 0.4, 0.12, 0.25, 1, 0.15, C.navy, "Smooth", DECO)
					for _, y in { 0.45, 0.85 } do n:box(0.25, y, 0.12, 0.35, 0.22, 0.15, C.navy, "Smooth", DECO) end
				else -- an umbrella
					n:box(0, 1.5, 0.12, 1.5, 0.4, 0.15, C.pink, "Smooth", DECO)
					n:box(0, 1.9, 0.12, 0.9, 0.35, 0.15, C.pink, "Smooth", DECO)
					n:box(0, 0.45, 0.12, 0.15, 1.1, 0.12, C.navy, "Smooth", DECO)
					n:box(0.2, 0.35, 0.12, 0.5, 0.15, 0.12, C.navy, "Smooth", DECO)
				end
			end
		else -- three small paintings: a duck as a lady, a vase, a hill in the sun
			for i, x in { -2.25, 0, 2.25 } do
				local n = e:sub("Painting", CFrame.new(x, i == 2 and 4.6 or 5, 0.4))
				n:box(0, 0, 0, 2, 2.7, 0.3, C.gold, "Smooth", DECO)
				n:box(0, 0.3, 0.1, 1.4, 2.1, 0.25, ({ C.teal, C.cream, C.sky })[i], "Smooth", DECO)
				if i == 1 then
					n:box(0, 0.3, 0.2, 1, 0.8, 0.2, C.navy, "Smooth", DECO)
					n:box(0, 1.1, 0.2, 0.7, 0.7, 0.2, C.yellow, "Smooth", DECO)
					n:box(0.15, 1.2, 0.3, 0.4, 0.2, 0.2, C.orange, "Smooth", DECO)
				elseif i == 2 then
					n:box(0, 0.5, 0.2, 0.8, 0.9, 0.2, C.blue, "Smooth", DECO)
					n:box(0, 1.4, 0.2, 0.4, 0.35, 0.2, C.blue, "Smooth", DECO)
					n:box(0, 1.75, 0.2, 0.65, 0.2, 0.2, C.blue, "Smooth", DECO)
				else
					n:box(0, 0.3, 0.2, 1.4, 0.7, 0.2, C.grass, "Smooth", DECO)
					n:box(-0.25, 1, 0.2, 0.7, 0.25, 0.2, C.grass, "Smooth", DECO)
					n:cylZ(0.3, 1.9, 0.3, 0.5, 0.2, C.yellow, "Smooth", DECO)
				end
			end
		end
	end

	-- name board on the ridge, readable from both sides
	b:box(0, 13.5, 0, 13, 3, 1, A, "Plain", SOFT)
	b:box(0, 16.5, 0, 14, 0.5, 1.5, C.gold, "Smooth", DECO)
	b:box(0, 13.8, 0, 12.2, 2.4, 1.3, C.ink, "Smooth", DECO)
	for _, yaw in { 0, 180 } do b:text(CFrame.new(0, 15, 0) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, 0, 0.72), 12, 3.1, o.name, { strokeW = 0.05 }) end -- higher than the board on purpose: letters fill only 60 % of their line
	placeItem(b, o.top, CFrame.new(0, 17, 0), 0.38)

	-- counters with goods, front and back
	for side, yaw in { 0, 180 } do
		local s = b:sub(side == 1 and "Front" or "Back", CFrame.Angles(0, math.rad(yaw), 0))
		s:box(0, 0, 3.5, 12, 3, 2, C.woodLight, "Plain")
		for i, x in { -4, 0, 4 } do s:box(x, 0.5, 4.6, 3, 2, 0.4, i == 2 and C.white or A, "Plain", DECO) end
		s:box(0, 3, 3.6, 13, 0.5, 4, C.wood, "Smooth", { solid = true, shadow = false })
		for i, x in { -4, 0, 4 } do
			local n = (side - 1) * 3 + i
			s:box(x, 3.5, 3.6, 3.2, 0.3, 3, i == 2 and D or P, "Smooth", DECO)
			Kit.priceTag(s, x, 2.6, 5.7, 2, 1.2, 0.9)
			placeItem(s, o.goods[n], CFrame.new(x, 3.8, 3.5) * CFrame.Angles(0, math.rad((n % 3 - 1) * 14), 0), 0.24)
			local mk = s:marker("PickSlot_" .. n, x, 3.8, 3.5, 0, { Slot = n, Scale = 0.24 })
			mk.Parent = b.model
		end
		-- bulbs under the cloth
		for _, x in { -4.5, -1.5, 1.5, 4.5 } do s:box(x, 9.1, 5.2, 0.6, 0.7, 0.6, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" }) end
	end
	b:marker("VendorSpot", 2, 0.3, 0, 0)

	-- lantern in the middle
	b:box(0, 11, 0, 0.25, 2, 0.25, C.ink, "Smooth", DECO)
	local g = b:box(0, 9.6, 0, 1.5, 1.5, 1.5, C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" })
	game:GetService("CollectionService"):AddTag(b:light(g, 20, 1), "LampLight")

	-- extras beside the stall
	if o.id == "Snacks" then
		b:barrel(9.6, 0, 3, 3, 3, C.curtain, C.white)
		b:barrel(9.6, 0, -2.6, 3, 3, C.teal, C.white)
	elseif o.id == "Tools" then
		b:crate(9.8, 0, 3, 3, 0, C.blue)
		b:crate(9.8, 0, -1, 3, 12, C.woodLight)
	elseif o.id == "Toys" then
		b:crate(-9.8, 0, 2.5, 3, 0, C.yellow)
		b:crate(-9.8, 3, 2.5, 2, 20, C.teal)
		b:crate(-9.6, 0, -2, 3, -8, C.pink)
	elseif o.id == "Gadgets" then -- LOST & FOUND and ANTIQUES stand beside the fountain, there the way round it stays free
		b:crate(9.8, 0, 2.8, 3, 0, C.yellow)
		b:barrel(9.8, 0, -1.6, 3, 4, C.navyLight, C.yellow)
	end
	return b
end

return Stall
