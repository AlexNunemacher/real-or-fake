--[[
	REAL OR FAKE - what every player shop has in common, from the Corner Shop (level 2) on: the places the game code needs, the things on the counter,
	and the board with the drawing of the next level. The button BIGGER SHOP hangs on the model Blueprint, so every shop that can still grow needs one.

	ShopParts.spots(b)                          all places for people and cameras. They are the same in every level, so customers walk the same ways after an upgrade
	ShopParts.desk(i, M)                        mat, till, stamps, stool and the round mat of the customer. The counter itself: its top must lie at y = 4.5, x -2.5 to 10.5, z 2 to 6
	ShopParts.blueprint(b, cf, level, M)        a board on two posts with the drawing of this level. cf = on the ground, the front looks to +Z
	ShopParts.PLANS                             [level] = the drawing
]]
local Kit = require(script.Parent.Kit)
local C, shade = Kit.C, Kit.shade
local ShopParts = {}
local DECO = { solid = false, shadow = false }

ShopParts.PLANS = {
	[2] = {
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
	},
	[3] = { -- a steep roof, a floor with three tall windows, below it the open shop with its counter
		"...WWWWWWW...",
		"..W.......W..",
		".W.........W.",
		"WWWWWWWWWWWWW",
		".WW.WW.WW.WW.",
		".WW.WW.WW.WW.",
		"WWWWWWWWWWWWW",
		".W.........W.",
		".W...WWWWW.W.",
		"WWWWWWWWWWWWW",
	},
	[4] = { -- a dome, in front of it a gable with an eye, columns in pairs
		"....WWWWW....",
		"..WW.....WW..",
		"..W.......W..",
		"..W..WWW..W..",
		"...WW.W.WW...",
		".WW.......WW.",
		"WWWWWWWWWWWWW",
		".W.W.....W.W.",
		".W.W.....W.W.",
		"WWWWWWWWWWWWW",
	},
}

function ShopParts.spots(b)
	b:marker("InspectSpot", 4, 4.7, 4.2, 0, { Scale = 0.3 })
	b:marker("OwnerSpot", 4, 1.2, 0.5, 0, { Role = "Owner" })
	b:marker("CustomerSpot", 4, 1.2, 8.5, 180, { Role = "Customer" })
	-- a queue on the street, and the camera while the owner serves: mat and customer both in the picture, no shelf in front
	b:marker("QueueSpot_1", 4, 0.2, 15.5, 180, { Role = "Customer" })
	b:marker("QueueSpot_2", 4, 0.2, 18.5, 180, { Role = "Customer" })
	b:camera("CounterCam", Vector3.new(8.5, 9.3, -1.6), Vector3.new(4, 4.6, 5))
	for k, x in { -5.5, -1.5, 1.5 } do b:marker("BrowseSpot_" .. k, x, 1.2, -6.5, 180, { Role = "Customer" }) end -- customers who look at the shelf
end

function ShopParts.desk(i, M)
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
	i:cyl(4, 1, 8.6, 5, 0.3, C.white, "Smooth", DECO)
	i:cyl(4, 1, 8.6, 4, 0.4, M, "Plain", DECO)
	i:cyl(4, 1, 0.2, 2.4, 0.5, C.gold, "Smooth", DECO); i:cyl(4, 1.5, 0.2, 0.7, 1.4, C.navy, "Smooth", DECO); i:cyl(4, 2.8, 0.2, 2.2, 0.6, M, "Smooth", DECO)
end

function ShopParts.blueprint(b, cf, level, M)
	local p = b:sub("Blueprint", cf)
	for _, s in { -1, 1 } do p:box(s * 1.9, 0, -0.35, 0.5, 6.4, 0.5, C.wood, "Smooth", DECO) end
	p:box(0, 1.9, 0, 5.6, 4.6, 0.4, C.white, "Smooth", { solid = false })
	p:box(0, 2.2, 0.1, 5, 4, 0.4, Color3.fromRGB(38, 92, 178), "Smooth", DECO)
	p:box(0, 6.5, -0.05, 6, 0.5, 0.5, M, "Smooth", DECO)
	p:pixels(ShopParts.PLANS[level], { W = Color3.fromRGB(214, 232, 255) }, CFrame.new(0, 3.85, 0.3), 0.31, 0.12, "Smooth", { shadow = false })
	p:text(CFrame.new(0, 5.75, 0.36), 4.6, 0.75, "NEXT LEVEL", { strokeW = 0 })
	return p
end

return ShopParts
