--[[
	REAL OR FAKE - the first shop of a new player (level 1, "Stall"): a small kiosk on a grass plot.
	ShopStall.build(parent, originCF, { n = 1, color = "red", name = "ROBO", item = "robot", wall = "Brick" })
	Same plot as Shop.luau (level 2): 28 wide (x), 24 deep (z), front faces +Z, floor top y = 1.2.
	The counter stands in the same place in both, so customers walk to the same spot after an upgrade.
	Markers: OwnerSpot, CustomerSpot, InspectSpot, ShelfSlot_1..4, RoofSlot
]]
local Kit = require(script.Parent.Kit)
local C, shade = Kit.C, Kit.shade
local ShopStall = {}
local DECO = { solid = false, shadow = false }
local SOFT = { solid = false }
local function place(k) return -7.7 + (k - 1) * 2.6 end -- x of the four places on the shelf. Further left big goods stand in the post

-- the next shop as a drawing
local PLAN = {
	"....WWWWW....",
	"...WW...WW...",
	".WWWWWWWWWWW.",
	".W.........W.",
	".WWWWWWWWWWW.",
	".W.WWW.WWW.W.",
	".W.W.W.W.W.W.",
	".W.WWW.W.W.W.",
	".W.....W.W.W.",
	"WWWWWWWWWWWWW",
}

function ShopStall.build(parent, origin, o)
	local Items = require(script.Parent.Collection)
	local M = C[o.color] or C.red
	local D, L, P = shade(M, 0.72), shade(M, 1.35), shade(M, 1.72)
	local wallCol, trim, accent = o.wallColor or shade(M, 1.12), C.white, C.gold
	local mat = o.wall or "Brick"
	local b = Kit.new("Shop " .. (o.n or 1), parent, origin)
	b.model:SetAttribute("Plot", o.n or 1)
	b.model:SetAttribute("Color", o.color)
	b.model:SetAttribute("Level", 1)
	game:GetService("CollectionService"):AddTag(b.model, "ShopBuilding")

	------------------------------------------------ plot: grass with a kerb, wooden deck, front step
	local g = b:sub("Base")
	g:box(0, 0, -1, 30, 0.45, 24, D, "Smooth")
	g:box(0, 0, -0.5, 28, 1, 23, C.grass, "Plain")
	g:box(0, 0, 12.5, 16, 0.5, 3, C.stoneDark, "Plain")
	g:box(0, 0.3, 0.5, 23, 0.8, 16, D, "Smooth", DECO)
	g:box(0, 0.7, 0.5, 22, 0.5, 15, C.woodLight, "Plank", { shadow = false, tag = "Theme_Floor", turn = true })

	------------------------------------------------ kiosk
	local w = b:sub("Walls")
	-- the back is only a low wall with the shelf on top: a high one pushed the owner's camera into the goods
	w:span(-9, 1, -6, 9, 4, -5, wallCol, mat, { tag = "Theme_Wall" })
	w:span(-9, 1, -5, 9, 4, -4.6, M, "Plain", { solid = false, shadow = false, tag = "Theme_InnerWall" })
	-- the rolled-up cloth that closes the back at night
	w:cylX(0, 11.15, -5.5, 1.3, 17.6, L, "Smooth", { solid = false, shadow = false, tag = "Theme_Awning" })
	for _, x in { -6, 0, 6 } do w:cylX(x, 11.15, -5.5, 1.5, 0.5, accent, "Smooth", DECO) end
	for _, s in { -1, 1 } do
		w:column(s * 9.5, 1, -5.5, 1, 11, M, trim)
		w:column(s * 9.5, 1, 6, 1, 11, M, trim)
		w:span(s * 10, 1, -4.5, s * 9, 4, 1.5, C.wood, "Plank")
		w:span(s * 10.25, 4, -4.5, s * 8.75, 4.5, 2, trim, "Smooth", SOFT)
		w:box(s * 9.5, 6.5, 6, 1.5, 0.5, 1.5, accent, "Smooth", DECO)
	end

	------------------------------------------------ roof, cloth, sign
	local r = b:sub("Roof", CFrame.new(0, 1, 0))
	r:span(-11, 11, -7, 11, 12, 7, trim, "Plain", SOFT)
	r:span(-10, 12, -6, 10, 13, 4, M, "Plain", SOFT)
	r:span(-10, 12, 4, 10, 15, 6, M, "Plain", { solid = false, tag = "Theme_Sign" })
	r:span(-10.5, 15, 3.5, 10.5, 15.5, 6.5, trim, "Smooth", SOFT)
	r:box(0, 12.25, 6, 14, 2.5, 0.4, C.ink, "Smooth", DECO)
	r:text(CFrame.new(0, 13.5, 6.25), 13.2, 2.2, "OPENING SOON", { name = "OwnerName", color = C.white, strokeW = 0.05 })
	for _, s in { -1, 1 } do r:box(s * 8.5, 12.5, 6, 2, 2, 0.5, accent, "Plain", DECO) end
	r:awning(0, 11.55, 7.5, 21, 3.873, 1, M, trim, { stripe = 3, tag = "Theme_Awning", rail = D })
	-- plinth for the item, name in block letters: the same look as the big shop, a size smaller
	r:span(-4, 13, -5, 4, 19, 1, wallCol, mat, { solid = false, tag = "Theme_Wall" })
	r:span(-5, 19, -6, 5, 20, 2, trim, "Plain", SOFT)
	b:marker("RoofSlot", 0, 21, -2, 0, { Scale = 0.6 })
	if o.name then b:letters(o.name, CFrame.new(0, 18.3, 5), 0.6, 0.8, C.white, "Smooth", { back = C.ink, name = "BigSign", shadow = false }) end

	------------------------------------------------ inside
	local i = b:sub("Inside")
	-- counter: a thick plank on two barrels, a cloth in the shop colour over it
	for _, x in { -0.6, 8.6 } do i:barrel(x, 1, 4, 3, 3, C.wood, accent) end
	i:box(4, 4, 4, 13, 0.5, 4, C.woodLight, "Plain", { solid = true })
	i:box(4, 1, 4, 6, 3, 2, C.wood, "Plank", { solid = true, shadow = false })
	i:box(4, 1.45, 5.9, 5, 3, 0.25, M, "Plain", { solid = false, shadow = false, tag = "Theme_Counter" })
	i:box(4, 1.35, 5.9, 5, 0.4, 0.4, accent, "Smooth", DECO)
	i:box(4, 4.5, 4.2, 5.5, 0.12, 3.2, C.real, "Smooth", DECO)
	i:box(4, 4.55, 4.2, 5, 0.12, 2.7, shade(C.real, 0.7), "Smooth", { solid = false, shadow = false, name = "InspectMat" })
	-- cash tin and the two stamps
	i:box(-0.6, 4.5, 3.9, 2.4, 1, 1.8, C.navy, "Smooth", DECO)
	i:box(-0.6, 5.5, 3.9, 2.6, 0.4, 2, C.navyLight, "Smooth", DECO)
	i:box(-0.6, 5.1, 4.85, 0.6, 0.6, 0.2, accent, "Smooth", DECO)
	for k, col in { C.real, C.fake } do
		local x = 7.9 + (k - 1) * 1.5
		i:box(x, 4.5, 4.6, 1.2, 0.6, 1.2, col, "Smooth", DECO)
		i:box(x, 5.1, 4.6, 0.5, 0.7, 0.5, C.woodDark, "Smooth", DECO)
		i:box(x, 5.7, 4.6, 0.8, 0.5, 0.8, C.wood, "Smooth", DECO)
	end
	b:marker("InspectSpot", 4, 4.7, 4.2, 0, { Scale = 0.3 })
	b:marker("OwnerSpot", 4, 1.2, 0.5, 0, { Role = "Owner" })
	b:marker("CustomerSpot", 4, 1.2, 8.5, 180, { Role = "Customer" })
	b:marker("OpenSpot", -7.5, 10.1, 11.5, 0) -- here an OPEN sign lies on the edge of the cloth roof when the owner has one (Client/World)
	-- a queue on the street, and the camera while the owner serves: mat and customer both in the picture, no shelf in front
	b:marker("QueueSpot_1", 4, 0.2, 15.5, 180, { Role = "Customer" })
	b:marker("QueueSpot_2", 4, 0.2, 18.5, 180, { Role = "Customer" })
	b:camera("CounterCam", Vector3.new(8.5, 9.3, -1.6), Vector3.new(4, 4.6, 5))
	i:cyl(4, 0.9, 8.6, 5, 0.4, trim, "Smooth", DECO)
	i:cyl(4, 0.9, 8.6, 4, 0.5, M, "Plain", DECO)
	i:cyl(4, 1, 0.2, 2.4, 0.5, accent, "Smooth", DECO); i:cyl(4, 1.5, 0.2, 0.7, 1.4, C.navy, "Smooth", DECO); i:cyl(4, 2.8, 0.2, 2.2, 0.6, M, "Smooth", DECO)
	-- one shelf with four places. All of them on the left: the owner's camera looks over the shelf, and goods in front of the counter hid the customer
	i:box(0, 4, -5, 19, 0.75, 3, C.woodLight, "Plain", { solid = true, shadow = false })
	for _, x in { -7.5, 0, 7.5 } do i:box(x, 3.1, -4.3, 0.6, 0.9, 1.2, C.woodDark, "Smooth", DECO) end
	for k = 1, 4 do
		local x = place(k)
		b:marker("ShelfSlot_" .. k, x, 4.75, -5, 0, { Slot = k, Scale = 0.2 }) -- Scale: the size of the item that a player puts there. Bigger ones poke into each other
		Kit.priceTag(i, x, 3.75, -3.4, 1.8, 0.9, 0.7)
	end
	-- an order book and a pile of coins lie flat on the free half
	i:box(6.3, 4.75, -5, 2.6, 0.3, 1.9, D, "Smooth", DECO)
	i:box(6.3, 4.95, -5, 2.3, 0.25, 1.6, C.cream, "Smooth", DECO)
	for k, y in { 4.75, 4.95, 5.15 } do i:cyl(8.4, y, -4.8, 0.95 - k * 0.05, 0.2, k == 2 and C.goldDark or C.gold, "Smooth", DECO) end
	-- stock on the floor, lantern under the roof
	i:crate(-7, 1.2, -2.4, 2.3, 0, C.woodLight) -- stays below the first price tag, also after the flicker repair makes it grow
	i:crate(-7.2, 1.2, 0.6, 2, 14, L)
	local s = i:box(-2, 10.25, 1, 1.8, 1.5, 1.8, C.lamp, "Neon", { solid = false, shadow = false, name = "Glow", tag = "LampGlow" })
	i:box(-2, 11.75, 1, 2.4, 0.4, 2.4, accent, "Smooth", DECO)
	game:GetService("CollectionService"):AddTag(b:light(s, 22, 1, Color3.fromRGB(255, 236, 200)), "ShopLight")

	------------------------------------------------ outside: the bigger shop is already planned
	local e = b:sub("Outside")
	e:planter(-12.5, 0.1, 13, 4, 3, M, { trim, C.yellow, L })
	e:planter(12.5, 0.1, 13, 4, 3, M, { trim, C.yellow, L })
	-- blueprint on an easel
	local p = e:sub("Blueprint", e:at(-11.6, 1, 8.4, 14))
	for _, s2 in { -1, 1 } do p:box(s2 * 1.9, 0, -0.35, 0.5, 6.4, 0.5, C.wood, "Smooth", DECO) end
	p:box(0, 1.9, 0, 5.6, 4.6, 0.4, trim, "Smooth", SOFT)
	p:box(0, 2.2, 0.1, 5, 4, 0.4, Color3.fromRGB(38, 92, 178), "Smooth", DECO)
	p:pixels(PLAN, { W = Color3.fromRGB(214, 232, 255) }, CFrame.new(0, 3.85, 0.3), 0.31, 0.12, "Smooth", { shadow = false })
	p:text(CFrame.new(0, 5.75, 0.36), 4.6, 0.75, "NEXT LEVEL", { strokeW = 0 })
	-- bricks on a pallet, a cone
	local q = e:sub("Bricks", e:at(-12, 1, 1.8, 0))
	for _, z in { -1.5, 0, 1.5 } do q:box(0, 0, z, 3.6, 0.35, 0.8, C.woodDark, "Smooth", DECO) end
	for k, h in { 3, 3, 2, 1 } do
		local x, z = (k % 2 * 2 - 1) * 0.95, k <= 2 and -0.95 or 0.95
		for y = 1, h do q:box(x, 0.35 + (y - 1), z, 1.8, 0.94, 1.8, y % 2 == 0 and wallCol or shade(wallCol, 0.86), "Smooth", { solid = false, shadow = y == h }) end
	end
	local k = e:sub("Cone", CFrame.new(11.9, 1, 8.6))
	k:box(0, 0, 0, 2.2, 0.35, 2.2, C.navy, "Smooth", DECO)
	for n, d in { 1.6, 1.25, 0.9, 0.55 } do k:cyl(0, 0.35 + (n - 1) * 0.7, 0, d, 0.7, n % 2 == 1 and C.orange or trim, "Smooth", DECO) end
	-- green corners
	e:pine(12.2, 1, -8.5, 2)
	e:bush(12, 1, -1.5, 3, nil, L)
	e:bush(-12.2, 1, -5, 3, nil, C.yellow)
	e:pine(-11.8, 1, -9.4, 2)
	-- a low hedge at the end of the garden. The invisible wall in it keeps players away from the bare backs of the neighbours
	e:box(0.5, 1, -11, 20, 2, 2, C.grassDark, "Leaf", { solid = true })
	for _, x in { -6, 1, 7 } do e:box(x, 3, -11, 3, 1, 2, shade(C.grassDark, 1.12), "Leaf", { solid = false, shadow = false }) end
	for i, x in { -8.4, -2.6, 4.3, 9.6 } do e:bloom(CFrame.new(x, 1.9 + i % 2 * 0.5, -10) * CFrame.Angles(math.pi / 2, 0, 0), i % 2 == 0 and C.pink or trim) end
	local back = e:box(0, 0, -12, 29, 16, 1, C.white, "Smooth", { solid = true, t = 1, shadow = false, name = "Block" })
	back.CanQuery = false
	-- house number on a post
	e:box(13.1, 1, 11, 0.8, 8, 0.8, C.navy, "Smooth", SOFT)
	e:box(13.1, 9, 11, 1.2, 0.5, 1.2, accent, "Smooth", DECO)
	e:box(13.1, 5.4, 11.1, 2.6, 3, 1, trim, "Smooth", SOFT)
	for _, yaw in { 0, 180 } do
		e:part(CFrame.new(13.1, 6.9, 11.1) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, 0, 0.55), Vector3.new(2.1, 2.5, 0.1), M, "Smooth", DECO)
		e:text(CFrame.new(13.1, 6.9, 11.1) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, 0, 0.64), 2, 2.2, tostring(o.n or 1), { strokeW = 0.06 })
	end

	------------------------------------------------ small item on the roof, two sample goods
	Items.place(b, o.roof, CFrame.new(0, 21, -2), 8, 7, 7.5, { full = true })
	local s3 = b:sub("Samples")
	for i, k in { 1, 3 } do Items.place(s3, o.shelf[i], CFrame.new(place(k), 4.75, -5), 3, 3.2, 2.8) end
	return b
end

return ShopStall
