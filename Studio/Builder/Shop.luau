--[[
	REAL OR FAKE - the player shop (level 2, "Corner Shop")
	Shop.build(parent, originCF, { n = 1, color = "red", name = "ROBO", style = 1, wall = "Brick" })
	Plot: 28 wide (x), 24 deep (z). Front faces +Z. Floor top is y = 1.
	Markers for game code: OwnerSpot, CustomerSpot, InspectSpot, ShelfSlot_1..8, PedestalSlot_1..2, RoofSlot, DoorBack
	Tags for shop themes and the Color Wheel: Theme_Wall, Theme_Floor, Theme_Counter, Theme_Sign
]]
local Kit = require(script.Parent.Kit)
local C, shade = Kit.C, Kit.shade
local Shop = {}
local DECO = { solid = false, shadow = false }
Shop.EDGES = { "round", "square", "point" } -- neighbours never have the same awning
Shop.SLOT = 3 -- width of one place on the wall shelves
Shop.STAND = -9.7 -- x of the two show stands

function Shop.build(parent, origin, o)
	local M = C[o.color] or C.red
	local D, L, P = shade(M, 0.72), shade(M, 1.35), shade(M, 1.72) -- dark, light, pastel
	local wallCol = o.wallColor or shade(M, 1.12)
	local trim, accent = C.white, C.gold
	local b = Kit.new("Shop " .. (o.n or 1), parent, origin)
	b.model:SetAttribute("Plot", o.n or 1)
	b.model:SetAttribute("Color", o.color)
	b.model:SetAttribute("Level", 2)
	game:GetService("CollectionService"):AddTag(b.model, "ShopBuilding")

	------------------------------------------------ ground floor
	local base = b:sub("Base")
	base:box(0, 0, -1, 30, 0.45, 24, D, "Smooth") -- ends with the stone at the front, so no coloured lip lies in the way
	base:box(0, 0, -0.5, 28, 1, 23, C.stone, "Stone")
	base:box(0, 0, 12.5, 16, 0.5, 3, C.stoneDark, "Plain") -- front step
	base:box(0, 0.7, -2, 24, 0.5, 18, C.woodLight, "Plank", { shadow = false, tag = "Theme_Floor", turn = true })

	------------------------------------------------ walls
	local w = b:sub("Walls")
	local mat = o.wall or "Brick"
	local W = { tag = "Theme_Wall" }
	w:span(-13, 1, -12, 13, 16, -11, wallCol, mat, W)
	for _, s in { -1, 1 } do
		-- side wall with a real window hole (6 wide, 5 high)
		w:span(s * 13, 1, -11, s * 12, 5, 5, wallCol, mat, W)
		w:span(s * 13, 10, -11, s * 12, 16, 5, wallCol, mat, W)
		w:span(s * 13, 5, -11, s * 12, 10, -6, wallCol, mat, W)
		w:span(s * 13, 5, 0, s * 12, 10, 5, wallCol, mat, W)
		w:span(s * 12.7, 5, -6, s * 12.3, 10, 0, C.glass, "Glass", { solid = true, shadow = false, t = 0.55 })
		for _, z in { -6.25, 0.25 } do w:box(s * 12.5, 4.5, z, 1.75, 6, 0.75, trim, "Smooth", DECO) end
		w:box(s * 12.5, 9.95, -3, 1.75, 0.8, 7.25, trim, "Smooth", DECO)
		w:box(s * 12.6, 4.25, -3, 2.5, 0.8, 8, trim, "Smooth", DECO)
		w:box(s * 12.5, 5, -3, 0.5, 5, 0.4, trim, "Smooth", DECO)
		-- everybody sees these sides from the gardens: a stone foot, a corner post, a little awning and flowers at the window
		w:span(s * 12.5, 1, -10, s * 13.5, 2, 5, C.stoneDark, "Plain", { solid = false, shadow = false })
		w:box(s * 12.5, 1, -11.5, 3, 1, 3, trim, "Plain", { solid = true })
		w:box(s * 12.5, 2, -11.5, 2, 13, 2, M, "Plain", { solid = true })
		w:box(s * 12.5, 15, -11.5, 3, 1, 3, trim, "Plain", { solid = false })
		local q = w:sub("Side window", CFrame.new(s * 13, 0, -3) * CFrame.Angles(0, math.rad(s * 90), 0))
		q:awning(0, 12.9, 0, 9, 2.4, 1.8, M, trim, { stripe = 3, tag = "Theme_Awning", rail = D, tips = 2, flap = 0.4 })
		q:box(0, 3, 0.85, 7, 1.2, 1.3, C.wood, "Smooth", { solid = false })
		q:box(0, 4.1, 0.85, 6.6, 0.3, 1, C.grassDark, "Leaf", DECO)
		for k = -1, 1 do q:bloom(CFrame.new(k * 2.2, 4.35, 0.95) * CFrame.Angles(0.5, k, 0), k == 0 and C.white or C.yellow) end
		-- inside: coloured lower panel and rail
		w:span(s * 12, 1, -11, s * 11.5, 4, 5, M, "Plain", DECO)
		w:span(s * 12, 4, -11, s * 11.25, 4.5, 5, trim, "Smooth", DECO)
		-- front corner columns
		w:box(s * 12.5, 1, 8.5, 3, 1, 3, trim, "Plain")
		-- a different column for every roof style
		if o.style == 2 then
			w:cyl(s * 12.5, 2, 8.5, 2, 12, trim, "Plain", { solid = true })
			for _, y in { 2, 4.5, 11, 13 } do w:cyl(s * 12.5, y, 8.5, 2.4, 1, M, "Smooth", { solid = false, shadow = false }) end
		elseif o.style == 3 then
			for k = 0, 5 do w:box(s * 12.5, 2 + k * 2, 8.5, 2, 2, 2, k % 2 == 0 and M or trim, "Plain") end
		elseif o.style == 4 then
			w:box(s * 12.5, 2, 8.5, 2, 12, 2, M, "Plain")
			for _, y in { 4, 6, 10.5, 12.5 } do w:box(s * 12.5, y, 8.5, 2.4, 0.5, 2.4, trim, "Smooth", DECO) end
		else
			w:box(s * 12.5, 2, 8.5, 2, 12, 2, M, "Plain")
		end
		w:box(s * 12.5, 14, 8.5, 3, 1, 3, trim, "Plain")
		w:box(s * 12.5, 8, 8.5, 2.5, 0.5, 2.5, accent, "Smooth", DECO)
	end
	w:span(-12, 1, -11, 12, 4, -10.5, M, "Plain", DECO)
	w:span(-12, 4, -11, 12, 4.5, -10.25, trim, "Smooth", DECO)
	-- upper half inside in a warm cream, the same in every shop: goods in all colours stand out in front of it
	local inner = Color3.fromRGB(255, 236, 196)
	local IN = { solid = false, shadow = false, tag = "Theme_InnerWall" }
	w:span(-12, 4.5, -11, 12, 15.5, -10.8, inner, "Plain", IN)
	for _, s in { -1, 1 } do
		w:span(s * 12, 4.5, -11, s * 11.8, 15.5, -6, inner, "Plain", IN) -- whole studs, the window frame hides the joints
		w:span(s * 12, 10.5, -6, s * 11.8, 15.5, 0, inner, "Plain", IN)
		w:span(s * 12, 4.5, 0, s * 11.8, 15.5, 5, inner, "Plain", IN)
	end

	------------------------------------------------ sign board, cloth roof, roof
	local f = b:sub("Front", CFrame.new(0, 2, 0))
	f:span(-14, 13, 7, 14, 16, 10, M, "Plain", { tag = "Theme_Sign" })
	f:span(-14.5, 12.5, 6.75, 14.5, 13.05, 10.35, trim, "Smooth", { solid = false })
	f:span(-14.5, 16, 6.5, 14.5, 17, 10.5, trim, "Plain", { solid = false })
	f:box(0, 13.25, 10, 17, 2.5, 0.35, C.ink, "Smooth", DECO)
	f:text(CFrame.new(0, 14.5, 10.25), 16, 2.2, "OPENING SOON", { name = "OwnerName", color = C.white, strokeW = 0.05 })
	for _, s in { -1, 1 } do -- the shop number, big enough for the other side of the square
		f:box(s * 11.25, 13, 10.05, 3, 3, 0.4, C.lamp, "Smooth", DECO)
		f:box(s * 11.25, 13.25, 10.2, 2.5, 2.5, 0.4, C.navy, "Smooth", DECO)
		f:letters(tostring(o.n or 1), CFrame.new(s * 11.25, 14.5, 10.35), 0.44, 0.3, trim, "Smooth", { name = "Number", shadow = false })
	end
	f:awning(0, 12.78, 10.25, 27, 4.583, 2, M, trim, { stripe = 3, tag = "Theme_Awning", rail = D, edge = Shop.EDGES[((o.n or 1) - 1) % 3 + 1] })

	local r = b:sub("Roof", CFrame.new(0, 2, 0))
	r:span(-14, 14, -13, 14, 15, 7, trim, "Plain")
	r:span(-14, 15, -13, 14, 16, -12, M, "Plain", { solid = false })
	for _, s in { -1, 1 } do r:span(s * 14, 15, -12, s * 13, 16, 7, M, "Plain", { solid = false }) end
	r:cyl(0, 15, -3, 14, 1, accent, "Plain", { solid = false })
	r:cyl(0, 16, -3, 12, 1, trim, "Plain", { solid = false })
	-- a small roof tower lifts the giant item above the letters
	local style = o.style or 1
	local top = style == 1 and 28 or style == 2 and 30 or 25.5
	b:span(-6, 17, 0, 6, top - 1, 8, wallCol, mat, { solid = false, tag = "Theme_Wall" })
	b:span(-7, top - 1, -1, 7, top, 8.9, trim, "Plain", { solid = false })
	b:span(-6.5, 17, -0.5, 6.5, 18, 8.4, D, "Plain", { solid = false, shadow = false })
	for _, s in { -1, 1 } do
		b:box(s * 6.1, top - 6, 4, 0.5, 3.5, 3, C.ink, "Smooth", DECO)
		b:box(s * 6.2, top - 5.75, 4, 0.5, 3, 2.5, C.lamp, "Neon", { solid = false, shadow = false, tag = "WindowGlow" })
	end
	b:marker("RoofSlot", 0, top, 4, 0, { Scale = 1 })

	-- roof line: four different crowns so the street never repeats side by side
	if style == 1 then -- stepped gable
		r:span(-11, 17, 7.5, 11, 19, 9.5, M, "Plain", { solid = false })
		r:span(-11.5, 19, 7.25, 11.5, 19.5, 9.75, trim, "Smooth", DECO)
		for _, s in { -1, 1 } do r:box(s * 13, 17, 8.5, 2, 2, 2, accent, "Plain", { solid = false }); r:box(s * 13, 19, 8.5, 1, 1, 1, trim, "Plain", DECO) end
	elseif style == 2 then -- half round crown behind the letters
		r:arc(0, 16.2, 8, 11, 0, 180, 13, 2, 2, { M, trim }, "Plain", { solid = false })
		r:box(0, 26.1, 8, 2, 2, 2.5, accent, "Plain", DECO)
	elseif style == 3 then -- twin towers with pointed roofs and flags
		for _, s in { -1, 1 } do
			local x = s * 12
			r:box(x, 17, 8, 4, 4, 4, M, "Plain", { solid = false })
			r:box(x, 21, 8, 5, 0.5, 5, trim, "Smooth", DECO)
			r:box(x, 21.5, 8, 4, 1, 4, D, "Plain", { solid = false })
			r:box(x, 22.5, 8, 3, 1, 3, D, "Plain", { solid = false })
			r:box(x, 23.5, 8, 2, 1, 2, D, "Plain", DECO)
			r:box(x, 24.5, 8, 0.4, 4, 0.4, C.navy, "Smooth", DECO)
			r:wedgeCF(CFrame.new(x + 1.3, 27.5, 8) * CFrame.Angles(0, -math.pi / 2, 0), Vector3.new(0.2, 1.6, 2.4), accent, "Smooth", DECO)
			r:box(x, 18, 10.05, 1.6, 2, 0.3, C.lamp, "Neon", DECO)
		end
	else -- tiled roof strip with little dormers
		r:slope(0, 21, 5.5, 28.9, 5, 4, 1, 0, D, "Roof", { solid = false })
		r:slope(0, 21, 5.5, 28.9, 5, 4, 1, 180, D, "Roof", { solid = false })
		r:box(0, 20.75, 5.5, 30, 1, 2, trim, "Plain", { solid = false })
		for _, s in { -1, 1 } do for _, yaw in { 0, 180 } do r:wedge(s * 13.5, 17, yaw == 0 and 7.75 or 3.25, 1, 3.6, 4.5, yaw, trim, "Plain", DECO) end end
	end
	if o.name then
		b:letters(o.name, CFrame.new(0, style == 1 and 24.54 or 22.04, style == 4 and 10 or 9.6), 1, 1, C.white, "Plain", { back = C.ink, name = "BigSign", shadow = false })
	end

	------------------------------------------------ inside
	local i = b:sub("Inside")
	-- counter: 12 wide, front panel with cream squares under a thin gold strip
	i:box(4, 1, 4, 13, 0.5, 3.5, D, "Smooth", { solid = false })
	i:box(4, 1.5, 4, 12, 2.5, 3, M, "Plain", { solid = true, tag = "Theme_Counter" })
	for _, x in { 0, 4, 8 } do i:box(x, 1.75, 5.5, 3, 2, 0.4, C.cream, "Plain", DECO) end
	i:box(4, 3.76, 5.5, 12.2, 0.2, 0.3, accent, "Smooth", DECO)
	i:box(4, 4, 4, 13, 0.5, 4, C.woodLight, "Plain", { solid = true })
	-- mat, till, lamp, stamps
	i:box(4, 4.5, 4.2, 5.5, 0.12, 3.2, C.real, "Smooth", DECO)
	i:box(4, 4.55, 4.2, 5, 0.12, 2.7, shade(C.real, 0.7), "Smooth", { solid = false, shadow = false, name = "InspectMat" })
	i:box(-0.6, 4.5, 3.8, 2.2, 1.4, 2, C.navy, "Smooth", DECO)
	i:part(CFrame.new(-0.6, 6.3, 3.4) * CFrame.Angles(math.rad(-18), 0, 0), Vector3.new(2, 1.2, 0.4), C.navyLight, "Smooth", DECO)
	i:part(CFrame.new(-0.6, 6.32, 3.63) * CFrame.Angles(math.rad(-18), 0, 0), Vector3.new(1.6, 0.8, 0.1), C.real, "Neon", DECO)
	for k, col in { C.real, C.fake } do
		local x = 7.9 + (k - 1) * 1.5
		i:box(x, 4.5, 4.6, 1.2, 0.6, 1.2, col, "Smooth", DECO)
		i:box(x, 5.1, 4.6, 0.5, 0.7, 0.5, C.woodDark, "Smooth", DECO)
		i:box(x, 5.7, 4.6, 0.8, 0.5, 0.8, C.wood, "Smooth", DECO)
	end
	b:marker("InspectSpot", 4, 4.7, 4.2, 0, { Scale = 0.3 })
	b:marker("OwnerSpot", 4, 1.2, 0.5, 0, { Role = "Owner" })
	b:marker("CustomerSpot", 4, 1.2, 8.5, 180, { Role = "Customer" })
	-- a queue on the street, and the camera while the owner serves: mat and customer both in the picture, no shelf in front
	b:marker("QueueSpot_1", 4, 0.2, 15.5, 180, { Role = "Customer" })
	b:marker("QueueSpot_2", 4, 0.2, 18.5, 180, { Role = "Customer" })
	b:camera("CounterCam", Vector3.new(8.5, 9.3, -1.6), Vector3.new(4, 4.6, 5))
	for k, x in { -5.5, -1.5, 1.5 } do b:marker("BrowseSpot_" .. k, x, 1.2, -6.5, 180, { Role = "Customer" }) end -- customers who look at the shelf
	i:cyl(4, 1.15, 8.6, 5, 0.15, trim, "Smooth", DECO)
	i:cyl(4, 1.15, 8.6, 4, 0.25, M, "Plain", DECO)
	-- stool
	i:cyl(4, 1, 0.2, 2.4, 0.5, accent, "Smooth", DECO); i:cyl(4, 1.5, 0.2, 0.7, 1.4, C.navy, "Smooth", DECO); i:cyl(4, 2.8, 0.2, 2.2, 0.6, M, "Smooth", DECO)

	-- wall shelves: two boards, eight slots. They end left of the owner: behind the owner's back is only a flat sign, so nothing hangs in the camera
	for row = 0, 1 do
		local y = 5.5 + row * 4
		i:box(-5.5, y, -9.75, 12, 0.5, 2.5, C.woodLight, "Plain", { solid = false })
		for _, x in { -11, -5.5, 0 } do i:box(x, y - 1, -10.3, 0.6, 1, 1.6, C.woodDark, "Smooth", DECO) end
		for k = 1, 4 do
			local x = -11.5 + (k - 0.5) * Shop.SLOT
			b:marker("ShelfSlot_" .. (row * 4 + k), x, y + 0.5, -9.7, 0, { Slot = row * 4 + k, Scale = 0.2 })
			Kit.priceTag(i, x, y - 0.35, -8.45, 1.8, 0.9, 0.7)
		end
	end
	i:box(3, 6.2, -10.85, 4, 4.4, 0.3, accent, "Smooth", DECO)
	i:box(3, 6.45, -10.75, 3.5, 3.9, 0.3, C.ink, "Smooth", DECO)
	i:text(CFrame.new(3, 8.9, -10.56), 3.3, 2.4, "100%\nREAL*", { lines = 2, strokeW = 0.05, color = C.white })
	i:text(CFrame.new(3, 7.05, -10.56), 3.2, 0.95, "*mostly", { stroke = false, color = C.gold })
	-- door to the back room
	i:box(8.5, 1, -10.8, 6, 9, 0.7, trim, "Smooth", DECO)
	i:box(8.5, 1, -10.5, 5, 8, 0.6, C.wood, "Plank", DECO)
	i:box(10.2, 4.8, -10.1, 0.5, 0.5, 0.5, accent, "Smooth", DECO)
	i:box(8.5, 10.5, -10.6, 7, 1.8, 0.5, C.ink, "Smooth", DECO)
	i:text(CFrame.new(8.5, 11.4, -10.3), 6.6, 1.5, "BACK ROOM", { color = C.gold, strokeW = 0.04 })
	b:marker("DoorBack", 8.5, 1.2, -8, 0)
	-- two show stands for the favourites, close to the wall: beside the counter 6 studs stay free
	for k, z in { -4.5, 1.5 } do
		local x = Shop.STAND
		i:box(x, 1, z, 3, 0.5, 3, accent, "Smooth", { solid = false })
		i:box(x, 1.5, z, 2, 2, 2, trim, "Plain", { solid = true })
		i:box(x, 3.5, z, 3, 0.5, 3, M, "Plain", { solid = false })
		i:box(x, 4, z, 2.3, 0.3, 2.3, C.curtain, "Smooth", DECO)
		b:marker("PedestalSlot_" .. k, x, 4.3, z, 90, { Slot = k, Scale = 0.3 })
	end
	-- round rug, ceiling beams, hanging lamps
	i:cyl(-2.5, 1.15, -4, 8, 0.12, trim, "Smooth", DECO)
	i:cyl(-2.5, 1.15, -4, 7, 0.2, M, "Plain", DECO)
	for _, z in { -7, -1, 4.5 } do i:box(0, 15, z, 24, 1, 1, C.wood, "Plain", { solid = false }) end
	for _, x in { -5, 5 } do
		-- high up: lower lamps hid the BACK ROOM sign and filled the top of the screen
		i:box(x, 14.5, -1, 0.25, 0.5, 0.25, C.ink, "Smooth", DECO)
		i:box(x, 13.75, -1, 3, 0.75, 3, accent, "Smooth", DECO)
		local g = i:box(x, 13.25, -1, 1.8, 0.5, 1.8, C.lamp, "Neon", { solid = false, name = "Glow", tag = "LampGlow" })
		if x < 0 then game:GetService("CollectionService"):AddTag(b:light(g, 26, 1.1, Color3.fromRGB(255, 236, 200)), "ShopLight") end
	end

	------------------------------------------------ outside details
	local e = b:sub("Outside")
	-- on the side of the arriving players: the shop's own big thing and a number sign across the street. On the other side a planter
	local side = (o.n or 1) <= 4 and -1 or 1
	local Props = script.Parent:FindFirstChild("ShopProps") and require(script.Parent.ShopProps)
	if Props and Props[o.item] then
		Props[o.item](e, CFrame.new(side * 12.5, 0.1, 13.2) * CFrame.Angles(0, math.rad(side * 20), 0), M, script.Parent:FindFirstChild("Goods") and require(script.Parent.Goods))
	else
		e:planter(side * 12.5, 0.1, 13, 4, 3, M, { trim, C.yellow, L })
	end
	e:planter(-side * 12.5, 0.1, 13, 4, 3, M, ({ { trim, C.yellow, L }, { C.yellow, trim, C.orange }, { C.pink, trim, C.yellow } })[((o.n or 1) - 1) % 3 + 1])
	e:box(side * 14.3, 10.5, 10.6, 0.5, 0.5, 5.2, C.navy, "Smooth", DECO)
	e:box(side * 14.3, 10, 11.6, 0.25, 0.5, 0.25, C.navy, "Smooth", DECO)
	e:box(side * 14.3, 7, 11.6, 0.5, 3, 2.6, trim, "Smooth", { solid = false })
	e:box(side * 14.3, 7.25, 11.6, 0.7, 2.5, 2.1, M, "Smooth", DECO)
	for _, yaw in { 90, -90 } do e:text(CFrame.new(side * 14.3, 8.5, 11.6) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.new(0, 0, 0.38), 2, 2.2, tostring(o.n or 1), { strokeW = 0.06 }) end
	return b
end

-- the giant item on the roof, and a few cheap sample goods so the shop does not look empty.
-- Game code removes the model "Samples" when a player opens the shop.
local SAMPLES = {
	robot = { "robot", "rocket", "radio", "dino" }, card = { "card", "trophy", "book", "cap" },
	duck = { "duck", "boat", "snowglobe", "cap" }, crown = { "crown", "gem", "vase", "trophy" },
	sneaker = { "sneaker", "cap", "watch", "trophy" }, teddy = { "teddy", "lamp", "boat", "dino" },
	camera = { "camera", "radio", "globe", "lamp" }, handheld = { "handheld", "radio", "watch", "rocket" },
}
function Shop.dress(b, p, Goods)
	local style = p.style or 1
	local top = style == 1 and 28 or style == 2 and 30 or 25.5
	Goods[p.item](b, CFrame.new(0, top, 4), 1)
	local s = b:sub("Samples")
	local list = SAMPLES[p.item] or SAMPLES.robot
	-- shelves: slots 2, 4, 5 and 7 (see ShelfSlot_n), one favourite on a stand
	for i, slot in { 2, 4, 5, 7 } do
		local row, k = (slot - 1) // 4, (slot - 1) % 4 + 1
		Goods[list[i]](s, CFrame.new(-11.5 + (k - 0.5) * Shop.SLOT, 6 + row * 4, -9.7), 0.25, { low = true })
	end
	Goods[p.item](s, CFrame.new(Shop.STAND, 4.3, 1.5) * CFrame.Angles(0, math.rad(35), 0), 0.3, { low = true })
end

return Shop
