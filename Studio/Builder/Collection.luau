--[[
	REAL OR FAKE - loads all collectibles (one file per family, three for the cars) and puts them on shelves, stalls, stands and roofs.
	local Items = require(ServerStorage.MapBuilder.Collection)     everything from ItemKit, plus:

	Items.place(b, "mustank", cf, width, height, depth, o)   -> model or nil when there is no such item yet
		cf      BOTTOM CENTRE of the free room, the front faces +Z
		o       turn = degrees (nothing = the nicest side of the item), max = biggest size of one design unit in studs,
		        full = true: the big copy with every detail, otherwise the light copy.  fake = { ... } as in Items.build.  still = true: never moves
		Every placed item also gets the one-part copy "Far" for players who are far away (Bake.far), ItemIdle swaps it in
	Where the items stand is written in Layout (SHOPS: roof, shelf, stand. STALLS: top, goods. MYTHICS).

	Items.refar(root)   after a change of Bake.far AND the upload of the new shapes (Publish): every item under root gets its new far copy, nothing else moves. So the map need not be built again
	Items.library()     puts one finished copy of every item into ServerStorage.Collectibles, sorted by family. Runs at the end of a full Build.run()
		Full    every detail, as big as on the inspection table. To look at, to drag into the map, and for the game code to clone
		Shelf   the light copy, as big as on a shelf
		Recipes what every copy is made of, light and big, real and fake. The running game puts all models together from it, see Bake.luau
]]
local dir = script.Parent
local Items = require(dir.ItemKit)
local Kit = require(dir.Kit)
Items.FILES = { "ItemsRobots", "ItemsCards", "ItemsSneakers", "ItemsCars", "ItemsCharon", "ItemsCarsRare", "ItemsDucks", "ItemsTeddies", "ItemsCameras", "ItemsHandhelds", "ItemsWatches", "ItemsCrowns" }
if #Items.names == 0 then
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
	return Items.build(id, b, cf * CFrame.Angles(0, math.rad(turn), 0), unit, { low = not o.full, far = not o.still, fake = o.fake, still = o.still }).model
end

function Items.raw(root) -- the same for things that were built before 2026-12-26: Roblox may not translate the words on them -> how many
	local n = 0
	for _, g in root:GetDescendants() do
		if not g:IsA("SurfaceGui") or not g.AutoLocalize then continue end
		local m = g:FindFirstAncestorWhichIsA("Model")
		while m and not (m:GetAttribute("Item") and Items.info[m:GetAttribute("Item")]) do m = m:FindFirstAncestorWhichIsA("Model") end
		if m then g.AutoLocalize = false; n += 1 end
	end
	return n
end
function Items.refar(root)
	Items.raw(root)
	local Bake, Shapes = require(dir.Bake), require(dir.Shapes)
	local n, bad, quick = 0, {}, Shapes.quick
	Shapes.quick = true -- number, size and middle stand in the list, nothing has to be drawn
	for _, old in root:GetDescendants() do
		local m = old.Name == "Far" and old:IsA("MeshPart") and old.Parent
		local id = m and m:IsA("Model") and m:GetAttribute("Item")
		if not id or not Items.info[id] then continue end
		local fake = m:FindFirstAncestor("FakePage") and { color = true } or nil -- the only wrong color on the map: the page of the Guidebook with the fake
		local function draw() return Bake.far(id, fake) end
		local name, unit = Bake.farName(id, fake), m:GetAttribute("Unit") * m:GetScale()
		local e = Shapes.get(name, draw)
		local cf = m.PrimaryPart.CFrame * CFrame.new(e.mid * unit)
		if (cf.Position - old.Position).Magnitude > 0.15 * m:GetExtentsSize().Magnitude then table.insert(bad, m:GetFullName()) continue end -- it would stand somewhere else: something is wrong here
		local p = Shapes.part(name, cf, e.size * unit, draw)
		for _, x in { "Name", "Color", "Material", "Reflectance", "TextureID", "Transparency", "Anchored", "CanCollide", "CanQuery", "CanTouch", "CastShadow", "Massless", "CollisionGroup" } do p[x] = old[x] end
		p.Parent = m
		old:Destroy()
		n += 1
		if n % 10 == 0 then task.wait() end
	end
	Shapes.quick = quick
	return string.format("%d far copies are new", n) .. (#bad > 0 and ", these stayed: " .. table.concat(bad, ", ") or "")
end

function Items.library()
	local store = game:GetService("ServerStorage")
	local Bake = require(dir.Bake)
	local root, n, written = Instance.new("Folder"), 0, 0
	root.Name = "Collectibles"
	local function folder(name, parent) local f = Instance.new("Folder"); f.Name, f.Parent = name, parent return f end
	local full, shelf, list = folder("Full", root), folder("Shelf", root), folder("Recipes", root)
	for family, ids in Items.families do
		local b = Kit.new("Workbench", root, CFrame.new())
		local f, s = folder(family, full), folder(family, shelf)
		for _, id in ids do
			Items.build(id, b, CFrame.new(), 0.3, { far = true }).model.Parent = f
			Items.build(id, b, CFrame.new(), Items.fit(id, 3.4, 3.2, 2.9), { low = true, far = true }).model.Parent = s
			n += 2
			written += Bake.write(id, list)
			Bake.release(id)
			task.wait()
		end
		b.model:Destroy()
	end
	local old = store:FindFirstChild("Collectibles")
	if old then old:Destroy() end
	root.Parent = store
	return string.format("Collectibles: %d models of %d items in ServerStorage, %d copies written down", n, #Items.names, written)
end

return Items
