--[[
	REAL OR FAKE - loads all collectibles (one file per family, three for the cars) and puts them on shelves, stalls, stands and roofs.
	local Items = require(ServerStorage.MapBuilder.Collection)     everything from ItemKit, plus:

	Items.place(b, "mustank", cf, width, height, depth, o)   -> model or nil when there is no such item yet
		cf      BOTTOM CENTRE of the free room, the front faces +Z
		o       turn = degrees (nothing = the nicest side of the item), max = biggest size of one design unit in studs,
		        full = true: with every part (big ones), otherwise the light copy.  fake = { ... } as in Items.build.  still = true: never moves
		        A full one gets a round size (Items.step) and a stud picture of exactly that size, so every stud is whole. It can be up to 5 % smaller than its room
		Every placed item also gets the one-part copy "Far" for players who are far away (Bake.far), ItemIdle swaps it in
	Where the items stand is written in Layout (SHOPS: roof, shelf, stand. STALLS: top, goods. MYTHICS).

	Items.library()     puts one finished copy of every item into ServerStorage.Collectibles, sorted by family. Runs at the end of a full Build.run()
		Full    all parts, as big as on the inspection table. To look at, to drag into the map, and for the game code to clone
		Shelf   the light copy, as big as on a shelf
		Recipes what every light copy is made of, real and fake. The running game builds light copies from it, see Bake.luau
]]
local dir = script.Parent
local Items = require(dir.ItemKit)
local Kit = require(dir.Kit)
Items.FILES = { "ItemsRobots", "ItemsCards", "ItemsSneakers", "ItemsCars", "ItemsCharon", "ItemsCarsRare", "ItemsDucks", "ItemsTeddies", "ItemsCameras", "ItemsHandhelds", "ItemsWatches", "ItemsCrowns" }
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
	local a = math.rad(turn or 0)
	local along, across = math.abs(math.cos(a)), math.abs(math.sin(a))
	local x, z = s.X * along + s.Z * across, s.X * across + s.Z * along
	return math.min(w / x, h / s.Y, d / z)
end

function Items.place(b, id, cf, w, h, d, o)
	if not Items.info[id] then return nil end
	o = o or {}
	local turn = o.turn or Items.info[id].yaw or 0
	local unit = math.min(Items.room(id, w, h, d, turn), o.max or 1)
	if o.full then unit = Items.step(unit) end
	return Items.build(id, b, cf * CFrame.Angles(0, math.rad(turn), 0), unit, { low = not o.full, far = not o.still, fake = o.fake, still = o.still }).model
end

function Items.library()
	local store = game:GetService("ServerStorage")
	local root, n = Instance.new("Folder"), 0
	root.Name = "Collectibles"
	for _, kind in { "Full", "Shelf" } do
		local top = Instance.new("Folder")
		top.Name, top.Parent = kind, root
		for family, ids in Items.families do
			local f = Instance.new("Folder")
			f.Name, f.Parent = family, top
			local b = Kit.new("Workbench", f, CFrame.new())
			for _, id in ids do
				local low = kind == "Shelf"
				Items.build(id, b, CFrame.new(), low and Items.fit(id, 3.4, 3.2, 2.9) or 0.3, { low = low, far = true }).model.Parent = f
				n += 1
			end
			b.model:Destroy()
			task.wait()
		end
	end
	local list = Instance.new("Folder")
	list.Name, list.Parent = "Recipes", root
	local light = require(dir.Bake).write(list)
	local old = store:FindFirstChild("Collectibles")
	if old then old:Destroy() end
	root.Parent = store
	return string.format("Collectibles: %d models of %d items in ServerStorage, %d light copies written down", n, #Items.names, light)
end

return Items
