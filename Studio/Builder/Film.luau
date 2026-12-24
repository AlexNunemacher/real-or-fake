--[[
	REAL OR FAKE - films the collectibles while they move, in the running game, also when their shapes are not uploaded yet.
	The big models are built on the player's side only. Nothing of this stays when the game stops.

	1. start the game (play mode). For sharp pictures first, datamodel "Edit": local s = game:GetService("StudioDeviceSimulatorService"); s:SetDeviceAsync("xbox"); s:SetResolutionAsync(1286, 764)
	   Afterwards: s:StopSimulationAsync()
	2. datamodel "Server":
		return require(game.ServerStorage.MapBuilder.Film).setup()
	3. datamodel "Client":
		local F = require(game.ReplicatedStorage:WaitForChild("FilmKit").Film)
		F.show("Cars", { 255, 206, 160 })      a family, or a list of items: { "boltbot", "aibark" }. The numbers are the color of the wall
		F.show("Cars", nil, true)              true = draws nothing and only takes what is uploaded, like the finished game
		F.show(F.pairs("Cars"))                every item of a family beside its fake with all four mistakes. "boltbot?" with a ? is a fake
		F.ride({ near = true })                the camera stands at the first item. near = closer, for flat things like cars
		F.ride({ at = 1.5 })                   the camera stands between the first and the second place
		F.check(16)                            watches for 16 seconds which moving pieces really move
	   Now start video_capture, call F.ride({ seconds = 11, near = true }) task.wait(11.3), stop video_capture
		F.clear()                              takes it away

	Shapes that are not uploaded: room for about 140 thousand triangles at once, 3 to 5 items. If one is missing, show says "NOT BUILT": film fewer at once.
]]
local ReplicatedStorage, RunService, AssetService = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("AssetService")
local V, CF = Vector3.new, CFrame.new
local AT = CF(0, 400, 900) -- far away from the map
local CELL, WIDE, HIGH, DEEP, LENS = 9.6, 8, 6.3, 6.4, 42 -- one place, room for an item, angle of the camera
local Film = {}

function Film.setup() -- the players' side cannot see ServerStorage
	local old = ReplicatedStorage:FindFirstChild("FilmKit")
	if old then old:Destroy() end
	local kit = game:GetService("ServerStorage").MapBuilder:Clone()
	kit.Name, kit.Parent = "FilmKit", ReplicatedStorage
	workspace:SetAttribute("Look", "Day")
	return "ready"
end

local now -- { plot, dir, live, cols }
local view -- where the camera is held
function Film.clear()
	view = nil
	RunService:UnbindFromRenderStep("Film")
	workspace.CurrentCamera.FieldOfView = 70
	workspace.CurrentCamera.CameraType = Enum.CameraType.Custom
	if not now then return "nothing there" end
	now.plot:Destroy()
	for _, em in now.live do pcall(em.Destroy, em) end
	now.dir:Destroy()
	now = nil
	return "gone"
end

function Film.pairs(family)
	local list = {}
	for _, id in require(script.Parent.Collection).families[family] do table.insert(list, id); table.insert(list, id .. "?") end
	return list
end

function Film.show(what, rgb, uploaded)
	Film.clear()
	for _ = 1, 24 do -- the memory of the last row comes back a moment later
		local em = AssetService:CreateEditableMesh()
		if em then em:Destroy(); break end
		task.wait(0.5)
	end
	local dir = ReplicatedStorage:WaitForChild("FilmKit"):Clone() -- a new copy, so nothing is remembered from the last row
	dir.Name, dir.Parent = "FilmNow", ReplicatedStorage
	local Kit, Items, Shapes = require(dir.Kit), require(dir.Collection), require(dir.Shapes)
	Shapes.small, Shapes.quick = true, uploaded == true
	local list = type(what) == "table" and what or Items.families[what] or error("no family " .. tostring(what))
	local plot = Instance.new("Folder")
	plot.Name, plot.Parent = "Plot_Film", workspace
	now = { plot = plot, dir = dir, live = Shapes.live, cols = #list }
	local b = Kit.new("Showcase", plot, AT)
	local wide = #list * CELL
	local wall = Color3.fromRGB(table.unpack(rgb or { 150, 205, 232 }))
	b:box(0, -6, -DEEP / 2 - 3, wide + 90, 38, 1.4, wall, "PlainBig")
	b:box(0, -1.4, -1, wide + 90, 1.4, DEEP + 3, Kit.C.white, "Plain")
	b:box(0, -1.9, DEEP / 2 + 0.6, wide + 90, 2, 0.4, Color3.fromRGB(38, 34, 92), "Smooth")
	b:box(0, -13.9, DEEP / 2, wide + 90, 12, 1, wall, "PlainBig")
	local bad = {}
	for i, id in list do
		local x = (i - 1 - (#list - 1) / 2) * CELL
		local fake = string.sub(id, -1) == "?" and { count = true, color = true, label = true, seams = true } or nil
		if fake then id = string.sub(id, 1, -2) end
		local info = Items.info[id]
		b:box(x, 0, 0, CELL - 1.6, 0.35, DEEP - 0.6, Items.LEVELS[info.level].color, "Smooth")
		b:text(CF(x, -0.85, DEEP / 2 + 0.83), CELL - 1, 1.25, string.upper(info.name) .. (fake and " (FAKE)" or ""), { color = Kit.C.white, lit = true })
		local ok, e = pcall(Items.place, b, id, CF(x, 0.35, 0), WIDE, HIGH, DEEP - 0.8, { full = true, fake = fake })
		if not ok then table.insert(bad, id .. ": " .. tostring(e)) end
		task.wait()
	end
	local triangles = 0
	for _, u in Shapes.used do triangles += u.data and #u.data.f or 0 end
	return string.format("%d items, %.0f thousand triangles, %s", #list, triangles / 1000, #bad == 0 and "all built" or "NOT BUILT " .. table.concat(bad, " | "))
end

function Film.ride(o)
	o = o or {}
	local away, high, down = 15.5, 4.75, -8.2
	if o.near then away, high, down = 13, 3.9, -12 end
	local cam = workspace.CurrentCamera
	local half = away * math.tan(math.rad(LENS / 2)) * cam.ViewportSize.X / cam.ViewportSize.Y
	local side = math.max(now.cols * CELL / 2 - half + 3.4 * away / 15.5, 0)
	local a, z = AT * V(-side, high, away), AT * V(side, high, away)
	if o.at then a = AT * V((o.at - (now.cols + 1) / 2) * CELL, high, away); z = a end
	local function see(k) view = CF(a:Lerp(z, k)) * CFrame.Angles(math.rad(down), 0, 0) end
	see(0)
	RunService:UnbindFromRenderStep("Film")
	RunService:BindToRenderStep("Film", Enum.RenderPriority.Last.Value, function()
		if view then cam.CameraType, cam.CFrame, cam.FieldOfView = Enum.CameraType.Scriptable, view, LENS end
	end)
	if not o.seconds then return end
	task.spawn(function()
		local t0, k = os.clock(), 0
		repeat
			k = math.clamp((os.clock() - t0) / o.seconds, 0, 1)
			see(k * 0.6 + 0.4 * k * k * (3 - 2 * k)) -- soft start and end
			RunService.RenderStepped:Wait()
		until k >= 1 or not view
	end)
end

function Film.check(seconds)
	local all, sum, still, out = {}, {}, {}, {}
	for _, m in now.plot:GetDescendants() do
		local p = m:IsA("Model") and m:GetAttribute("Idle") and m:FindFirstChildWhichIsA("BasePart", true)
		if p then
			local top = m
			while top ~= now.plot and not top:GetAttribute("Item") do top = top.Parent end
			table.insert(all, { m = m, p = p, cf = p.CFrame, c = p.Color, t = p.Transparency, item = top:GetAttribute("Item") or "?" })
		end
	end
	local t0 = os.clock()
	while os.clock() - t0 < (seconds or 16) do
		RunService.RenderStepped:Wait()
		for _, q in all do
			local a, b = q.p.CFrame, q.cf
			if not q.ok and ((a.Position - b.Position).Magnitude > 0.002 or a.UpVector:Dot(b.UpVector) < 0.99999 or a.LookVector:Dot(b.LookVector) < 0.99999 or q.p.Color ~= q.c or q.p.Transparency ~= q.t) then q.ok = true end
		end
	end
	for _, q in all do
		local s = sum[q.item] or { 0, 0 }
		sum[q.item] = s
		s[2] += 1
		if q.ok then s[1] += 1 else table.insert(still, q.item .. " " .. q.m.Name) end
	end
	for id, s in sum do table.insert(out, string.format("%s %d of %d", id, s[1], s[2])) end
	table.sort(out)
	return table.concat(out, ", ") .. (#still > 0 and " | stands still: " .. table.concat(still, ", ") or "")
end

return Film
