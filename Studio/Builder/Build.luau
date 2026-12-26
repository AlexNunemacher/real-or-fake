--[[
	REAL OR FAKE - puts the whole market together
	local Build = require(ServerStorage.MapBuilder.Build)
	Build.run()                          everything, and a finished copy of every collectible in ServerStorage.Collectibles
	Build.run({ "Stalls", "Decor" })     only these pieces (the old version of each piece is replaced)
	Everything lands in Workspace.Map.<Piece>.
]]
local dir = script.Parent
local CollectionService = game:GetService("CollectionService")
local Kit = require(dir.Kit)
local Layout = require(dir.Layout)
local function mod(n) return require(dir[n]) end

local Build = {}
Build.ORDER = { "Ground", "Shops", "Stage", "Yard", "Landmark", "Stalls", "Arrival", "Boards", "StyleShop", "FakeOfDay", "Decor", "Gardens", "Corners", "Town", "Nature", "Moon", "Arrows", "Folk", "Visitors" }
Build.PIECES = {
	Ground = function(f) mod("Ground").build(f) end,
	Shops = function(f)
		for _, p in Layout.SHOPS do
			local b = mod("Shop").build(f, p.cf, p)
			mod("Shop").dress(b, p, mod("Collection"))
			task.wait()
		end
		-- the other levels wait in ServerStorage, the game code (Shops) puts them on the street when somebody owns such a shop
		local store = game:GetService("ServerStorage"):FindFirstChild("ShopLevels")
		if store then store:Destroy() end
		store = Instance.new("Folder"); store.Name = "ShopLevels"; store.Parent = game:GetService("ServerStorage")
		for _, name in { "ShopStall", "ShopBoutique", "ShopGallery" } do
			for _, p in dir:FindFirstChild(name) and Layout.SHOPS or {} do mod(name).build(store, p.cf, p); task.wait() end
		end
	end,
	Stage = function(f) mod("Stage").build(f, Layout.STAGE) end,
	Yard = function(f) mod("Stage").yard(f, Layout.STAGE) end,
	Landmark = function(f) mod("Landmark").build(f, Layout.LANDMARK) end,
	Stalls = function(f) for i, s in Layout.STALLS do mod("Stall").build(f, s.cf, s); if i % 2 == 0 then task.wait() end end end,
	Arrival = function(f) mod("Arrival").build(f, Layout.GATE) end,
	Boards = function(f) mod("Boards").buildAll(f) end,
	StyleShop = function(f) mod("StyleShop").build(f, Layout.STYLE_SHOP) end,
	FakeOfDay = function(f) mod("FakeOfDay").build(f, Layout.FAKE_OF_DAY) end,
	Decor = function(f) mod("Decor").build(f) end,
	Gardens = function(f) mod("Gardens").build(f) end,
	Corners = function(f) mod("Corners").build(f) end,
	Town = function(f) mod("Town").build(f) end,
	Nature = function(f) mod("Nature").build(f) end,
	Moon = function(f) mod("Moon").build(f) end,
	Arrows = function(f) mod("Arrows").build(f) end,
	Folk = function(f) -- shopkeepers: one per stall (they turn round to the side where a player stands), the host, the paint shop
		local F, b = mod("Folk"), Kit.new("Shopkeepers", f)
		for _, s in Layout.STALLS do F[s.keeper](b, s.cf * Layout.KEEPER, {}).model:SetAttribute("Turns", true) end
		F.rooster(b, Layout.HOST, {})
		F.chameleon(b, Layout.STYLE_SHOP * CFrame.new(0.6, 1, -5.6), {})
	end,
	Visitors = function(f) mod("Visitors").build(f) end,
}

function Build.run(names)
	local map = workspace:FindFirstChild("Map")
	if not map then map = Instance.new("Folder"); map.Name = "Map"; map.Parent = workspace end
	local report, total = {}, 0
	local Shapes = mod("Shapes")
	if next(Shapes.IDS) then table.insert(report, Shapes.warm()) end
	for _, name in names or Build.ORDER do
		local needs = name == "Shops" and "Shop" or name == "Stalls" and "Stall" or name == "Yard" and "Stage" or name
		if dir:FindFirstChild(needs) then
			local old = map:FindFirstChild(name)
			if old then old:Destroy() end
			local f = Instance.new("Folder")
			f.Name = name
			f.Parent = map
			local before = Kit.made
			local ok, err = xpcall(Build.PIECES[name], function(e) return tostring(e) .. "\n" .. debug.traceback() end, f)
			table.insert(report, string.format("%s %d%s", name, Kit.made - before, ok and "" or (" ERROR " .. err)))
			total += Kit.made - before
			task.wait()
		else
			table.insert(report, name .. " (not written yet)")
		end
	end
	if not names and dir:FindFirstChild("Collection") then
		table.insert(report, mod("Collection").library())
		table.insert(report, Kit.tidyMaterials() .. " stud pictures are used")
	end
	for _, l in CollectionService:GetTagged("LampLight") do l.Enabled = false end
	local open = Shapes.open()
	table.insert(report, #open == 0 and "every curved shape is uploaded" or string.format("ATTENTION: %d curved shapes are not uploaded. In the running game the items that need them are missing, see HOW TO BUILD.md, Shapes. The first ones: %s", #open, table.concat(open, ", ", 1, math.min(#open, 12))))
	return table.concat(report, "\n") .. "\nmade now: " .. total
end

function Build.count()
	local out, sum = {}, 0
	local map = workspace:FindFirstChild("Map")
	for _, f in map and map:GetChildren() or {} do
		local n, g, l = 0, 0, 0
		for _, d in f:GetDescendants() do
			if d:IsA("BasePart") then n += 1 elseif d:IsA("SurfaceGui") then g += 1 elseif d:IsA("Light") then l += 1 end
		end
		sum += n
		table.insert(out, string.format("%s: %d parts, %d signs, %d lights", f.Name, n, g, l))
	end
	return table.concat(out, "\n") .. "\nTOTAL " .. sum
end

return Build
