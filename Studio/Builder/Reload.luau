--[[
	Loads every builder file from this folder into Studio and rebuilds the named pieces of the market.
	Needs the small file server (Studio/Tools/serve.ps1). In Studio's command bar:

	local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Builder/Reload.luau", true); print(require(m)({ "Stalls" }))

	{}          = only load the files
	{ "Stalls" } = load, then rebuild that piece
	nil         = load, then rebuild everything
]]
local HttpService = game:GetService("HttpService")
local FILES = { "Kit", "Layout", "Build", "Ground", "Shop", "ShopProps", "ShopStall", "Stage", "Landmark", "Stall", "Goods", "Arrival", "Boards", "StyleShop", "FakeOfDay", "Decor", "Corners", "Town", "Nature", "Moon", "Arrows", "Folk", "Visitors", "Light", "Install", "Check" }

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
	require(folder.Kit).installMaterials()
	local note = #missing > 0 and "missing: " .. table.concat(missing, ", ") .. "\n" or ""
	if names and #names == 0 then return note .. "loaded" end
	return note .. require(folder.Build).run(names)
end
