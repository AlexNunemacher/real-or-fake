--[[
	REAL OR FAKE - the showcase: all collectibles on two long shelves, to film them while they move.

	In building mode (to look at it):
		local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/Parade.luau", true)
		return require(m)({ files = "http" })              all items. families = { "Cars" } or items = { "boltbot" } = only these
		return require(m)({ clear = true })                takes it away again
	In the running game (needs the uploaded shapes, so do it in the Roblox version): paste this file into execute_luau, datamodel "Server",
		and end it with: return build({})                  it uses ServerStorage.MapBuilder
		Then the camera, datamodel "Client": paste only the function "ride" from below and call ride(from, to, seconds) with the two places that build gave back.

	Gives back: first camera place | last camera place
]]
local BASE = "http://localhost:8766/Studio/"
local V, CF = Vector3.new, CFrame.new
local AT = CF(0, 400, 900) -- far away from the map
local CELL, ROW, BACK, WIDE, HIGH, DEEP = 9.6, 7.6, 6.2, 8, 6.3, 6.4 -- one place, how much higher and further back the upper step is, room for an item

local function kit(o) -- the building kit: from the place, or fresh from the file server
	if o.files ~= "http" then
		local dir = game:GetService("ServerStorage").MapBuilder
		return require(dir.Kit), require(dir.Collection)
	end
	local Http = game:GetService("HttpService")
	local lab = Instance.new("Folder")
	shared.rofLabs = shared.rofLabs or {}
	shared.rofLabs.parade = lab
	for _, n in { "Kit", "Shapes", "ShapeIds", "ItemKit", "Thin", "Hidden", "Bake", "Collection", "ItemsRobots", "ItemsCards", "ItemsSneakers", "ItemsCars", "ItemsCharon", "ItemsCarsRare", "ItemsDucks", "ItemsTeddies", "ItemsCameras", "ItemsHandhelds", "ItemsWatches", "ItemsCrowns" } do
		local ok, src = pcall(Http.GetAsync, Http, BASE .. "Builder/" .. n .. ".luau", true)
		if ok then local m = Instance.new("ModuleScript"); m.Name, m.Source, m.Parent = n, src, lab end
	end
	shared.rofLab = shared.rofLab or {}
	shared.rofLab.parade = require(lab.Shapes).live
	return require(lab.Kit), require(lab.Collection)
end

local function build(o)
	local old = workspace:FindFirstChild("Plot_Parade")
	if old then old:Destroy() end
	if shared.rofLab and shared.rofLab.parade then for _, em in shared.rofLab.parade do pcall(em.Destroy, em) end; shared.rofLab.parade = nil end
	if shared.rofLabs then shared.rofLabs.parade = nil end
	if o.clear then return "the showcase is gone" end
	local Kit, Items = kit(o)
	local C = Kit.C
	local list = {}
	if o.items then list = o.items else
		for _, f in o.families or { "Robots", "Cards", "Ducks", "Teddies", "Cameras", "Handheld games", "Sneakers", "Watches", "Crowns", "Cars" } do
			for _, id in Items.families[f] or error("no family " .. f) do table.insert(list, id) end
		end
	end
	local rows = #list > 6 and 2 or 1
	local cols = math.ceil(#list / rows)
	local plot = Instance.new("Folder")
	plot.Name, plot.Parent = "Plot_Parade", workspace
	local b = Kit.new("Showcase", plot, AT)
	local wide = cols * CELL
	local wall = Color3.fromRGB(72, 62, 132)
	b:box(0, -6, -DEEP / 2 - 1, wide + 80, rows * ROW + 20, 1.4, wall, "PlainBig") -- back wall
	for r = 1, rows do
		local y, z = (rows - r) * ROW, (r - 1) * BACK
		b:box(0, y - 1.4, z, wide + 80, 1.4, DEEP + 1, C.white, "Plain")
		b:box(0, y - 1.5, z + DEEP / 2 + 0.6, wide + 80, 1.6, 0.4, Kit.shade(wall, 0.6), "Smooth")
		b:box(0, y - 13.4, z + DEEP / 2, wide + 80, 12, 1, wall, "PlainBig") -- the front of the step
	end
	for i, id in list do
		local c, r = (i - 1) // rows, (i - 1) % rows
		local x, y, z = (c - (cols - 1) / 2) * CELL, (rows - 1 - r) * ROW, r * BACK
		local info = Items.info[id]
		local color = Items.LEVELS[info.level].color
		b:box(x, y, z, CELL - 1.6, 0.35, DEEP - 0.6, color, "Smooth")
		b:text(CF(x, y - 0.7, z + DEEP / 2 + 0.83), CELL - 1, 1.15, string.upper(info.name), { color = C.white, lit = false })
		Items.place(b, id, CF(x, y + 0.35, z), WIDE, HIGH, DEEP - 0.8, { full = true })
		task.wait()
	end
	local side = math.max(wide / 2 - 15, 0)
	local high, away = rows * ROW + 1.3, (rows - 1) * BACK + DEEP / 2 + 12.6
	local a, z = AT * V(-side, high, away), AT * V(side, high, away)
	return string.format("%d items | from %.1f, %.1f, %.1f | to %.1f, %.1f, %.1f | the camera looks 26 degrees down", #list, a.X, a.Y, a.Z, z.X, z.Y, z.Z)
end

-- runs on the player's device: the camera glides from one end to the other
local function ride(from, to, seconds)
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	local t0 = os.clock()
	repeat
		local k = math.clamp((os.clock() - t0) / seconds, 0, 1)
		cam.CFrame = CFrame.new(from:Lerp(to, k)) * CFrame.Angles(math.rad(-26), 0, 0)
		game:GetService("RunService").RenderStepped:Wait()
	until k >= 1
end

return build
