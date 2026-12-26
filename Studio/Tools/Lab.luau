--[[
	REAL OR FAKE - a second market far away from the real one, to try changes without touching the map.

	local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/Lab.luau", true)
	print(require(m)())                        everything
	print(require(m)({ "Stalls", "Decor" }))   only these pieces (files are read again every time)
	print(require(m)("remove"))                takes the copy away again. Do this before you play or save

	The copy stands at (1400, 0, 900): add that to every position in Layout. The level 1 shops lie on the same places in ServerStorage.Lab_ShopLevels.
	Things that would move (visitors, pigeons ...) lose their tags, so the market's scripts leave them alone.
	"everything" also builds the collectibles anew and puts them into ServerStorage.Collectibles, in the place of the real ones. Never delete that folder, the game
	builds its items from it. Have you tried changed collectibles? Then build the real market again afterwards.
]]
local HttpService, ServerStorage, CollectionService = game:GetService("HttpService"), game:GetService("ServerStorage"), game:GetService("CollectionService")
local SHIFT = Vector3.new(1400, 0, 900)
local FILES = { "Kit", "Layout", "Light", "Shapes", "ShapeIds", "ItemKit", "Thin", "Studs", "Hidden", "Bake", "Collection", "ItemsRobots", "ItemsCards", "ItemsSneakers", "ItemsCars", "ItemsCharon", "ItemsCarsRare", "ItemsDucks", "ItemsTeddies", "ItemsCameras", "ItemsHandhelds", "ItemsWatches", "ItemsCrowns", "ShopProps", "ShopParts", "Shop", "ShopStall", "ShopBoutique", "ShopGallery", "Ground", "Stage", "Landmark", "Stall", "Arrival", "Boards", "StyleShop", "FakeOfDay", "Decor", "Gardens", "Corners", "Town", "Nature", "Moon", "Arrows", "Folk", "Visitors", "Check", "Build" }
local MOVING = { "Pigeon", "Cat", "Drift", "BeltRobot", "FakeMoon", "Folk", "Visitor", "Cutout", "ShopBuilding", "BellArrow", "WaterFlow", "ClockHand", "MarqueeBulb", "Item" }

local function swap(s, a, b)
	local out, pos, n = {}, 1, 0
	while true do
		local i, j = string.find(s, a, pos, true)
		if not i then break end
		table.insert(out, string.sub(s, pos, i - 1)); table.insert(out, b)
		pos = j + 1; n += 1
	end
	assert(n > 0, "Lab: text not found: " .. a)
	table.insert(out, string.sub(s, pos))
	return table.concat(out)
end

return function(what)
	-- by name, one after the other: a table with a gap in it would stop too early
	local gone = what == "remove" and { ServerStorage:FindFirstChild("Lab_Main") or false, ServerStorage:FindFirstChild("Lab_ShopLevels") or false, workspace:FindFirstChild("Plot_Main") or false } or { ServerStorage:FindFirstChild("Lab_Main") or false }
	for _, x in gone do if x then x:Destroy() end end
	shared.rofLabs = shared.rofLabs or {}
	if shared.rofLabs.Main then shared.rofLabs.Main:Destroy(); shared.rofLabs.Main = nil end
	if what == "remove" then return "the test copy is gone" end
	local lab = Instance.new("Folder"); lab.Name = "Lab_Main"
	for _, n in FILES do
		local m = Instance.new("ModuleScript"); m.Name = n
		local ok, src = pcall(HttpService.GetAsync, HttpService, "http://localhost:8766/Studio/Builder/" .. n .. ".luau", true)
		if not ok then if n == "ShapeIds" or string.sub(n, 1, 5) == "Items" then continue end error(n .. ": " .. src) end -- not written yet
		if n == "Kit" then
			src = swap(src, "function Kit.new(name, parent, origin)", "local function rawNew(name, parent, origin)")
			src = swap(src, "return Kit.new(name, self.model", "return rawNew(name, self.model")
			-- everything on the map is moved, but not the drawings of the light copies (Bake, in a folder outside the game): far away from 0 they would come out a hair different and count as "not uploaded"
			local at, from = nil, 1
			while true do local i = string.find(src, "return Kit", from, true); if not i then break end; at = i; from = i + 1 end
			src = string.sub(src, 1, at - 1) .. string.format("function Kit.new(n, p, o) return rawNew(n, p, (p:IsDescendantOf(game) and CFrame.new(%d, %d, %d) or CFrame.new()) * (o or CFrame.new())) end return Kit", SHIFT.X, SHIFT.Y, SHIFT.Z)
		elseif n == "Build" then
			src = swap(swap(src, '"Map"', '"Plot_Main"'), '"ShopLevels"', '"Lab_ShopLevels"')
		end
		m.Source = src; m.Parent = lab
	end
	shared.rofLabs.Main = lab -- outside the game: Studio would check every script in the background and lose 700 MB each time
	if what == nil and workspace:FindFirstChild("Plot_Main") then workspace.Plot_Main:Destroy() end
	local report = require(lab.Build).run(what)
	for _, root in { workspace.Plot_Main, ServerStorage:FindFirstChild("Lab_ShopLevels") } do
		for _, x in root:GetDescendants() do for _, t in MOVING do if CollectionService:HasTag(x, t) then CollectionService:RemoveTag(x, t) end end end
	end
	return report
end
