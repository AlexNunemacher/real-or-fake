--[[
	Loads every builder file from this folder into Studio and rebuilds the named pieces of the market.
	Needs the small file server (Studio/Tools/serve.ps1). Run it with the Studio tool execute_luau (Edit), not in the command bar,
	and run Install afterwards. The lines to run are in HOW TO BUILD.md.

	require(m)(names), with names =

	{}          = only load the files
	{ "Stalls" } = load, then rebuild that piece
	nil         = load, then rebuild everything
]]
local HttpService = game:GetService("HttpService")
local FILES = { "Kit", "Layout", "Shapes", "ShapeIds", "ItemKit", "Thin", "Studs", "Hidden", "Bake", "Collection", "Publish", "Film", "ItemsRobots", "ItemsCards", "ItemsSneakers", "ItemsCars", "ItemsCharon", "ItemsCarsRare", "ItemsDucks", "ItemsTeddies", "ItemsCameras", "ItemsHandhelds", "ItemsWatches", "ItemsCrowns", "Build", "Ground", "Shop", "ShopProps", "ShopParts", "ShopStall", "ShopBoutique", "ShopGallery", "Stage", "Landmark", "Stall", "Arrival", "Boards", "StyleShop", "FakeOfDay", "Decor", "Gardens", "Corners", "Town", "Nature", "Moon", "Arrows", "Folk", "Visitors", "Light", "ShowThings", "GameCode", "Install", "Check" }

return function(names)
	local store = game:GetService("ServerStorage")
	local folder = store:FindFirstChild("MapBuilder") or Instance.new("Folder")
	folder.Name = "MapBuilder"
	folder.Parent = store
	folder:ClearAllChildren()
	local missing = {}
	for _, n in FILES do
		local ok, src = pcall(HttpService.GetAsync, HttpService, "http://localhost:8766/Studio/Builder/" .. n .. ".luau", true)
		if ok then
			local m = Instance.new("ModuleScript")
			m.Name, m.Source, m.Parent = n, src, folder
		else
			table.insert(missing, n)
		end
	end
	-- the texts of the game scripts travel along, because the Roblox version may not read this server. Install puts them in place there
	local scripts = Instance.new("Folder")
	scripts.Name, scripts.Parent = "Scripts", folder
	for _, q in require(folder.Install).FILES do
		local ok, src = pcall(HttpService.GetAsync, HttpService, "http://localhost:8766/Studio/Scripts/" .. q[4], true)
		if ok then
			local v = Instance.new("StringValue")
			v.Name, v.Value, v.Parent = q[2], src, scripts
		else
			table.insert(missing, "script " .. q[2])
		end
	end
	-- so does the game code: MapBuilder.Code, one text for every script ("Server/Shops"). GameCode puts them in place there
	local code = Instance.new("Folder")
	code.Name, code.Parent = "Code", folder
	for _, path in require(folder.GameCode).files() do
		local ok, src = pcall(HttpService.GetAsync, HttpService, "http://localhost:8766/Studio/" .. path, true)
		if ok then
			local v = Instance.new("StringValue")
			v.Name, v.Value, v.Parent = string.match(path, "^Game/(.+)%.luau$"), src, code
		else
			table.insert(missing, path)
		end
	end
	require(folder.Kit).installMaterials()
	local note = #missing > 0 and "missing: " .. table.concat(missing, ", ") .. "\n" or ""
	if names and #names == 0 then return note .. "loaded" end
	return note .. require(folder.Build).run(names)
end
