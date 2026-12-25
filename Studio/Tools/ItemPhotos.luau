--[[
	REAL OR FAKE - photo studio for the collectibles: every item in its own booth, same light, same view. The ring under it shows the level color.

	local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/ItemPhotos.luau", true)
	return require(m)({ items = { "boltbot", "mustank" } })          gives back one camera place per item: id | x y z | x y z
	return require(m)({ clear = true })                              takes everything away and sets the camera back

	items   which ones, nothing = all.  families = { "Cars" }: all of these families
	fake    true = the fake with all its mistakes instead of the real one.  t = movement at this second
	fov     angle of the camera in degrees (30 = like a real product photo). Is set for the whole Studio window until clear = true
	Then: screen_capture for each place, and Studio/Tools/item_sheets.sh makes the pictures for Art/Items
]]
local Http, ServerStorage = game:GetService("HttpService"), game:GetService("ServerStorage")
local BASE = "http://localhost:8766/Studio/"
local V, rad = Vector3.new, math.rad
local ALL = { "ItemsRobots", "ItemsCards", "ItemsSneakers", "ItemsCars", "ItemsCharon", "ItemsCarsRare", "ItemsDucks", "ItemsTeddies", "ItemsCameras", "ItemsHandhelds", "ItemsWatches", "ItemsCrowns" }

return function(o)
	local key = "photos"
	for _, q in { workspace:FindFirstChild("Plot_" .. key), ServerStorage:FindFirstChild("Lab_" .. key) } do q:Destroy() end
	shared.rofLabs = shared.rofLabs or {}
	if shared.rofLabs[key] then shared.rofLabs[key]:Destroy(); shared.rofLabs[key] = nil end
	shared.rofLab = shared.rofLab or {}
	for _, em in shared.rofLab[key] or {} do pcall(em.Destroy, em) end
	shared.rofLab[key] = nil
	if o.clear then workspace.CurrentCamera.FieldOfView = 70; return "photo studio is gone" end
	local lab = Instance.new("Folder"); lab.Name = "Lab_" .. key; shared.rofLabs[key] = lab -- outside the game: Studio would check every script in the background and lose 700 MB each time
	local function load(path, name)
		local ok, src = pcall(Http.GetAsync, Http, BASE .. path .. ".luau", true)
		if not ok then return false end
		local m = Instance.new("ModuleScript")
		m.Name, m.Source, m.Parent = name, src, lab
		return true
	end
	for _, n in { "Kit", "Shapes", "ShapeIds", "ItemKit", "Thin", "Studs", "Hidden", "Bake", "Check", "Layout" } do load("Builder/" .. n, n) end
	load("Scripts/ItemMotion", "ItemMotion")
	local Kit, Items, Motion, Shapes = require(lab.Kit), require(lab.ItemKit), require(lab.ItemMotion), require(lab.Shapes)
	shared.rofLab[key] = Shapes.live
	Kit.installMaterials()
	for _, n in ALL do if load("Builder/" .. n, n) then require(lab[n])(Items) end end
	local list = {}
	if o.families then for _, f in o.families do for _, id in Items.families[f] or {} do table.insert(list, id) end end else list = o.items or Items.names end
	local plot = Instance.new("Folder"); plot.Name = "Plot_" .. key; plot.Parent = workspace
	local fov = o.fov or 30
	local out = {}
	for i, id in list do
		local info = Items.info[id] or error("no item " .. id)
		local b = Kit.new("Booth", plot, CFrame.new((o.x or 3000) + (i - 1) * 130, 0, o.z or 0))
		local level = Items.LEVELS[info.level].color
		local wall = Color3.fromRGB(106, 110, 126) -- calm: black, white, gold and blue all stand out from it
		b:box(0, -2, 0, 128, 2, 92, wall, "PlainBig")
		b:box(0, -2, -47, 128, 92, 2, wall, "PlainBig")
		local size = Items.size(id)
		local yaw = info.yaw or 0
		local a = rad(math.abs(yaw))
		local w, d = size.X * math.cos(a) + size.Z * math.sin(a), size.X * math.sin(a) + size.Z * math.cos(a)
		local r = math.max(w, d)
		b:cyl(0, 0, 0, r + 8, 0.6, level, "Smooth", { solid = false })
		b:cyl(0, 0.6, 0, r + 5, 1, Kit.C.white, "Plain", { solid = false })
		local item = Items.build(id, b, CFrame.new(0, 1.6, 0) * CFrame.Angles(0, rad(yaw), 0), 1, { still = true, fake = o.fake and { count = true, color = true, label = true, seams = true } or nil })
		local rig = Motion.rig(item.model)
		if o.t and rig then
			local ps, cs = {}, {}
			Motion.pose(rig, o.t, ps, cs)
			workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		-- the item fills three quarters of a 4:3 picture
		local see = math.max(size.Y + r * 0.22, w * 0.75) * 1.28
		local dist = see / 2 / math.tan(rad(fov / 2)) + d * 0.3
		local mid = b.origin * V(0, 1.6 + size.Y * 0.47, 0)
		local eye = mid + CFrame.Angles(rad(-13), 0, 0) * V(0, 0, dist)
		table.insert(out, string.format("%s | %.2f, %.2f, %.2f | %.2f, %.2f, %.2f", id, eye.X, eye.Y, eye.Z, mid.X, mid.Y, mid.Z))
		task.wait()
	end
	workspace.CurrentCamera.FieldOfView = fov
	return table.concat(out, "\n")
end
