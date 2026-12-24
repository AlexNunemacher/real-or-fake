--[[
	REAL OR FAKE - loads all collectibles (one file per family, two for the cars) and puts them on shelves, stalls, stands and roofs.
	local Items = require(ServerStorage.MapBuilder.Collection)     everything from ItemKit, plus:

	Items.place(b, "mustank", cf, width, height, depth, o)   -> model or nil when there is no such item yet
		cf      BOTTOM CENTRE of the free room, the front faces +Z
		o       turn = degrees (nothing = the nicest side of the item), max = biggest size of one design unit in studs,
		        full = true: with every part (big ones), otherwise the light copy.  fake = { ... } as in Items.build.  still = true: never moves
	Where the items stand is written in Layout (SHOPS: roof, shelf, stand. STALLS: top, goods. MYTHICS).
]]
local dir = script.Parent
local Items = require(dir.ItemKit)
Items.FILES = { "ItemsRobots", "ItemsCards", "ItemsSneakers", "ItemsCars", "ItemsCarsRare", "ItemsDucks", "ItemsTeddies", "ItemsCameras", "ItemsHandhelds", "ItemsWatches", "ItemsCrowns" }
if #Items.names == 0 then
	Items.installMaterials()
	for _, n in Items.FILES do
		local m = dir:FindFirstChild(n)
		if m then require(m)(Items) end
	end
end


-- the unit that makes an item fit into this room when it is turned
function Items.room(id, w, h, d, turn)
	local s = Items.size(id)
	local a = math.rad(math.abs(turn or 0))
	local x, z = s.X * math.cos(a) + s.Z * math.sin(a), s.X * math.sin(a) + s.Z * math.cos(a)
	return math.min(w / x, h / s.Y, d / z)
end

function Items.place(b, id, cf, w, h, d, o)
	if not Items.info[id] then return nil end
	o = o or {}
	local turn = o.turn or Items.info[id].yaw or 0
	local unit = math.min(Items.room(id, w, h, d, turn), o.max or 1)
	return Items.build(id, b, cf * CFrame.Angles(0, math.rad(turn), 0), unit, { low = not o.full, fake = o.fake, still = o.still }).model
end

return Items
