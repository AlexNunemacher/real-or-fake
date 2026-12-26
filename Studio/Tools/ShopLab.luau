--[[
	REAL OR FAKE - tries out player shops (levels 1 to 4) without touching the map. Reads the files from disk every time.

	local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/ShopLab.luau", true)
	return require(m)({ key = "boutique", level = 3, x = 15000, shops = { 1, 6 } })

	key     your own name: scripts in shared.rofLabs.<key> (outside the game on purpose, see ItemLab), plot Workspace.Plot_<key>. Emptied on every run
	level   1 to 4, the file is taken from FILE below
	shops   which of the eight shops (Layout.SHOPS): color, name, wall and style are theirs. They stand in a row, 56 studs apart, the front faces +Z
	beside  { 1, 2 }: also build these levels of the first shop, left of it, to compare
	goods   false = without the giant item on the roof and the goods (faster). Otherwise the items of the family of robots stand everywhere
	fill    true = put an item on every shelf place and every stand, as a full shop of a player looks
	check   false = only build
	clear   true = take everything away

	The report: parts, height, what sticks out of the plot, missing markers, markers that are not where the game needs them, things in the way of the customers,
	things in front of the owner's camera, shelf places without room, surfaces without studs, cut studs, flicker. And where to put the camera for pictures.
	Known and fine: level 1 has crates and a column in the way, and at level 2 the first show stand stands a little in the way to shelf place 1.
]]
local Http, CollectionService, MaterialService = game:GetService("HttpService"), game:GetService("CollectionService"), game:GetService("MaterialService")
local BASE = "http://localhost:8766/Studio/Builder/"
local FILE = { "ShopStall", "Shop", "ShopBoutique", "ShopGallery" }
local LOAD = { "Kit", "Layout", "Light", "Shapes", "ShapeIds", "ItemKit", "Thin", "Studs", "Hidden", "Bake", "Collection", "ItemsRobots", "ShopProps", "ShopParts", "ShopStall", "Shop", "ShopBoutique", "ShopGallery", "Check" }
local PLACES = { { 4, 0 }, { 8, 2 }, { 12, 3 }, { 16, 4 } } -- [level] = shelf places, show stands
local ROOM = { Vector3.new(2.5, 3.2, 2.8), Vector3.new(2.9, 3.2, 2.9), Vector3.new(2.9, 3.2, 2.9), Vector3.new(2.9, 3.2, 2.9) } -- an item on a shelf, as in Config.ROOM. The back of a deep one may stand in the wall
local ROBOTS = { "boltbot", "aibark", "grimjaw", "goldenboltbot" }
local V, CF = Vector3.new, CFrame.new

return function(o)
	shared.rofLabs = shared.rofLabs or {}
	local old = workspace:FindFirstChild("Plot_" .. o.key)
	if old then old:Destroy() end
	if shared.rofLabs[o.key] then shared.rofLabs[o.key]:Destroy(); shared.rofLabs[o.key] = nil end
	if o.clear then return "cleared" end
	local lab = Instance.new("Folder")
	lab.Name = "Lab_" .. o.key
	shared.rofLabs[o.key] = lab
	for _, n in LOAD do
		if o.goods == false and string.sub(n, 1, 5) == "Items" then continue end
		local ok, src = pcall(Http.GetAsync, Http, BASE .. n .. ".luau", true)
		if not ok then if n == "ShopBoutique" or n == "ShopGallery" then continue end error(n .. ": " .. src) end -- not written yet
		local m = Instance.new("ModuleScript")
		m.Name, m.Source, m.Parent = n, src, lab
	end
	local Kit, Layout = require(lab.Kit), require(lab.Layout)
	if not MaterialService:FindFirstChild("StudItem300") then Kit.installMaterials() end
	local plot = Instance.new("Folder")
	plot.Name = "Plot_" .. o.key
	plot.Parent = workspace
	local x, z, shops, out, views = o.x or 15000, o.z or 0, o.shops or { 1 }, {}, {}
	local row = {} -- what to build: { level, shop }
	for _, l in o.beside or {} do table.insert(row, { l, shops[1] }) end
	for _, n in shops do table.insert(row, { o.level, n }) end
	Kit.new("Ground", plot, CF(x, 0, z)):box((#row - 1) * 28, -1, 14, #row * 56 + 30, 1, 100, Kit.C.plaza, "Plaza")
	local Items = o.goods ~= false and require(lab.Collection)

	local function build(level, n, at)
		local p = table.clone(Layout.SHOPS[n])
		p.roof, p.shelf, p.stand = "boltbot", ROBOTS, "grimjaw"
		local file = require(lab[FILE[level]])
		local b = file.build(plot, at, p)
		if file.dress and Items then file.dress(b, p, Items) end
		CollectionService:RemoveTag(b.model, "ShopBuilding")
		return b
	end
	local function marker(model, name) return model:FindFirstChild(name, true) end
	for i, q in row do
		local level, n = q[1], q[2]
		local at = CF(x + (i - 1) * 56, 0, z)
		local t0, made = os.clock(), Kit.made
		local b = build(level, n, at)
		local m = b.model
		local lines = {}
		local function bad(...) table.insert(lines, "  " .. string.format(...)) end
		local parts, texts, lights, shadows, top, stick = 0, 0, 0, 0, 0, {}
		for _, d in m:GetDescendants() do
			if d:IsA("SurfaceGui") then texts += 1 elseif d:IsA("Light") then lights += 1 end
			if not d:IsA("BasePart") then continue end
			parts += 1
			local s = d.Size
			if d.CastShadow and s.X * s.Y * s.Z >= 2.1 and d.Transparency <= 0.9 then shadows += 1 end
			if d.Transparency >= 1 then continue end
			local c = at:ToObjectSpace(d.CFrame)
			local r, u, l = c.RightVector, c.UpVector, c.LookVector
			local e = V(math.abs(r.X) * s.X + math.abs(u.X) * s.Y + math.abs(l.X) * s.Z, math.abs(r.Y) * s.X + math.abs(u.Y) * s.Y + math.abs(l.Y) * s.Z, math.abs(r.Z) * s.X + math.abs(u.Z) * s.Y + math.abs(l.Z) * s.Z) / 2
			local a, k = c.Position - e, c.Position + e
			top = math.max(top, k.Y)
			if a.X < -16.05 or k.X > 16.05 or a.Z < -13.05 or k.Z > 16.05 then stick[d.Name .. string.format(" (x %.1f to %.1f, y %.1f to %.1f, z %.1f to %.1f)", a.X, k.X, a.Y, k.Y, a.Z, k.Z)] = true end
		end
		table.insert(out, string.format("SHOP %d, level %d: %d parts, %d texts, %d lights, %d shadows, %.1f high, built in %.2f s", n, level, parts, texts, lights, shadows, top, os.clock() - t0))
		if o.check ~= false then
			local count = 0
			for text in stick do count += 1; if count <= 8 then bad("STICKS OUT OF THE PLOT: %s", text) end end
			------------------------------------------------ markers
			local function place(name, want) -- in the space of the shop
				local k = marker(m, name)
				if not k then bad("MISSING MARKER %s", name) return nil end
				local c = at:ToObjectSpace(k.CFrame)
				if want and (c.Position - want).Magnitude > 0.05 then bad("%s stands at (%.1f, %.1f, %.1f), the game needs it at (%.1f, %.1f, %.1f)", name, c.X, c.Y, c.Z, want.X, want.Y, want.Z) end
				return c
			end
			place("OwnerSpot", V(4, 1.2, 0.5)); place("CustomerSpot", V(4, 1.2, 8.5)); place("InspectSpot", V(4, 4.7, 4.2))
			place("QueueSpot_1", V(4, 0.2, 15.5)); place("QueueSpot_2", V(4, 0.2, 18.5)); place("CounterCam", V(8.5, 9.3, -1.6))
			place("RoofSlot"); place("OpenSpot"); place("OwnerName")
			if not marker(m, "InspectMat") then bad("MISSING: the part InspectMat") end
			if level > 1 then place("DoorBack"); for k = 1, 3 do place("BrowseSpot_" .. k) end end
			if level < 4 and not marker(m, "Blueprint") then bad("MISSING: the model Blueprint, the button BIGGER SHOP hangs on it") end
			for key, want in { Plot = n, Color = Layout.SHOPS[n].color, Level = level } do if m:GetAttribute(key) ~= want then bad("the attribute %s is %s, not %s", key, tostring(m:GetAttribute(key)), tostring(want)) end end
			local tags = 0
			for _, d in m:GetDescendants() do if d:HasTag("PriceTag") then tags += 1 end end
			if tags ~= PLACES[level][1] then bad("%d price tags, but %d shelf places", tags, PLACES[level][1]) end
			------------------------------------------------ room on the shelves
			local params = OverlapParams.new()
			params.FilterType = Enum.RaycastFilterType.Include
			params.FilterDescendantsInstances = { m }
			params.MaxParts = 60
			local samples = m:FindFirstChild("Samples")
			local function within(cf, size, skip) -- what is in this box
				local list = {}
				for _, p in workspace:GetPartBoundsInBox(cf, size, params) do
					if p.Transparency < 1 and not (samples and p:IsDescendantOf(samples)) and not (skip and skip(p)) then list[p.Parent.Name .. "/" .. p.Name .. string.format(" %.1f x %.1f x %.1f", p.Size.X, p.Size.Y, p.Size.Z)] = true end
				end
				local names = {}
				for k in list do table.insert(names, k) end
				return names
			end
			local function pokes(cf, size) -- the same, also with soft parts: the engine does not find those. Turned parts count as the box around them
				local names = {}
				for _, p in m:GetDescendants() do
					if p:IsA("BasePart") and p.Transparency < 1 and p.Name ~= "PriceTag" and not (samples and p:IsDescendantOf(samples)) then -- the tag of the row above hangs in front of very deep goods, that is fine
						local q, s, deep = cf:ToObjectSpace(p.CFrame), p.Size / 2, {}
						for i, a in { "X", "Y", "Z" } do
							local half = math.abs(q.RightVector[a]) * s.X + math.abs(q.UpVector[a]) * s.Y + math.abs(q.LookVector[a]) * s.Z
							deep[i] = size[a] / 2 + half - math.abs(q.Position[a])
						end
						if math.min(deep[1], deep[2], deep[3]) > 0.06 then table.insert(names, string.format("%s/%s %.1f x %.1f x %.1f (%.2f)", p.Parent.Name, p.Name, p.Size.X, p.Size.Y, p.Size.Z, math.min(deep[1], deep[2], deep[3]))) end
					end
				end
				return names
			end
			local slots = {}
			for k = 1, PLACES[level][1] do
				local c = place("ShelfSlot_" .. k)
				if c then
					slots[k] = c
					local r = ROOM[level]
					local list = pokes(at * c * CF(0, r.Y / 2 + 0.08, -0.3), r - V(0, 0, 0.6)) -- 0.6 of the depth at the back does not count: there is the wall. (-Z = to the front)
					if #list > 0 then bad("SHELF PLACE %d has no room: %s", k, table.concat(list, ", ", 1, math.min(#list, 3))) end
				end
			end
			for k = 1, PLACES[level][2] do
				local c = place("PedestalSlot_" .. k)
				local list = c and within(at * c * CF(0, 1.95, 0), V(3.6, 3.7, 3.6)) or {}
				if #list > 0 then bad("STAND %d has no room: %s", k, table.concat(list, ", ", 1, math.min(#list, 3))) end
			end
			------------------------------------------------ the ways of the customers: 3 wide, 6.5 high
			local function walk(name, a, c)
				local list = within(at * CFrame.lookAt((a + c) / 2 + V(0, 5.1, 0), c + V(0, 5.1, 0)), V(3, 6, (c - a).Magnitude), function(p) return p.Position.Y + p.Size.Y / 2 < 2.2 end)
				if #list > 0 then bad("IN THE WAY of the customers (%s): %s", name, table.concat(list, ", ", 1, math.min(#list, 5))) end
			end
			walk("street to the counter", V(4, 0, 24), V(4, 0, 9))
			walk("beside the counter while he talks", V(1.5, 0, 12), V(1.5, 0, 10))
			walk("into the shop 1", V(-4, 0, 17), V(-6.5, 0, 10)); walk("into the shop 2", V(-6.5, 0, 10), V(-6.5, 0, -1))
			for k, c in slots do local to = V(math.clamp(c.X, -9, 8.5), 0, c.Z + 3.4); if k <= 4 then walk("to shelf place " .. k, V(-6.5, 0, -1), to) end end
			walk("the owner, left of the counter to his place", V(-4.5, 0, 6), V(-4.5, 0, -1)); walk("the owner behind the counter", V(-3, 0, 0.2), V(7, 0, 0.2))
			------------------------------------------------ what the owner sees while he serves
			local ray = RaycastParams.new()
			ray.FilterType, ray.FilterDescendantsInstances = Enum.RaycastFilterType.Include, { m }
			local before = {}
			for _, d in m:GetDescendants() do if d:IsA("BasePart") and d.CanQuery ~= (d.Transparency < 0.4) then before[d] = d.CanQuery; pcall(function() d.CanQuery = d.Transparency < 0.4 end) end end
			local function free(name, a, c)
				local hit = workspace:Raycast((at * CF(a)).Position, (at * CF(c)).Position - (at * CF(a)).Position, ray)
				if hit then bad("HIDDEN from the camera (%s) by %s/%s", name, hit.Instance.Parent.Name, hit.Instance.Name) end
			end
			local eye = V(8.5, 9.3, -1.6)
			for _, s in { V(4, 6.5, 4.2), V(2.5, 5.5, 4.2), V(5.5, 8, 4.2) } do free("the item on the counter", eye, s) end
			for _, s in { V(4, 6, 8.5), V(1.5, 6, 10.1), V(1.5, 3.5, 10.1) } do free("the customer", eye, s) end
			for _, s in { V(4, 6.7, 14.5), V(10, 6.7, 12), V(-4, 6.7, 14) } do free("the owner, seen from the street", s + V(0, 0.5, 3), V(4, 6, 0.5)) end
			for d, was in before do d.CanQuery = was end
		end
		for _, l in lines do table.insert(out, l) end
		if o.fill and Items then
			local f = b:sub("Filled")
			for k = 1, PLACES[level][1] do
				local s = marker(m, "ShelfSlot_" .. k)
				if s then Items.place(f, ROBOTS[k % 4 + 1], at:ToObjectSpace(s.CFrame) * CFrame.Angles(0, math.pi, 0), 2.9, 3.2, 2.9) end
			end
			for k = 1, PLACES[level][2] do
				local s = marker(m, "PedestalSlot_" .. k)
				if s then Items.place(f, "grimjaw", at:ToObjectSpace(s.CFrame) * CFrame.Angles(0, math.pi, 0), 4.4, 3.6, 3.6) end
			end
			task.wait()
		end
		local c = at.Position
		local function view(name, a, k) return string.format("%s [%d, %.1f, %d] -> [%d, %.1f, %d]", name, c.X + a[1], a[2], c.Z + a[3], c.X + k[1], k[2], c.Z + k[3]) end
		table.insert(views, "shop " .. n .. " level " .. level .. ": " .. table.concat({ view("across the square", { 0, 14, 88 }, { 0, 16, 0 }), view("street", { 10, 8, 42 }, { 0, 14, 0 }), view("left", { -44, 14, 34 }, { 0, 14, 0 }), view("right", { 44, 14, 34 }, { 0, 14, 0 }),
			view("customer at the door", { 2, 7, 22 }, { 0, 7, -6 }), view("owner's camera", { 4, 7.4, -7 }, { 4, 5, 8 }), view("while serving", { 8.5, 9.3, -1.6 }, { 4, 4.6, 5 }), view("shelf wall", { 0, 8, 6 }, { -4, 9, -10 }), view("side and back", { 40, 20, -30 }, { 0, 14, -2 }), view("from above", { 0, 62, 40 }, { 0, 14, -2 }) }, " | "))
		task.wait()
	end
	if o.check ~= false then
		local Check = require(lab.Check)
		table.insert(out, "STUDS " .. Check.studs(plot, 14))
		table.insert(out, "FLICKER, this is what is left after the repair of the full build: " .. string.match(Check.repair(plot), "[^\n]*") .. "\n" .. tostring(Check.flicker(plot, 0.12, 14, true)))
	end
	return table.concat(out, "\n") .. "\nCAMERA from -> to\n" .. table.concat(views, "\n")
end
