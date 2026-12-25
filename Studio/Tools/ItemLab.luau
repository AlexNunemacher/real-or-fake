--[[
	REAL OR FAKE - tries out items without touching the map. Reads the files from disk every time.

	local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/ItemLab.luau", true)
	return require(m)({ key = "cars", files = { "ItemsCars" }, items = { "mustank" }, x = 3400 })

	swap    { Bake = "Export/next/Bake" }: take this file instead of the real one, to try a change of the kit without disturbing anybody
	key     your own name: scripts in shared.rofLabs.<key>, plot Workspace.Plot_<key>. The plot is emptied on every run.
	        The scripts stay OUTSIDE the game on purpose: Studio checks every script that is put into the game in the background, and that costs
	        700 MB each time, which it never gives back. So never put scripts into the game for a test
	files   the item files from Studio/Builder to load
	items   which items to build, nothing = all of these files. They stand in a row, 1 design unit = 1 stud
	x, z    middle of your plot
	t       show the movement at this second (nothing = at rest)
	fake    { count = true, color = true, label = true, seams = true }: build these mistakes in. fake = "both" puts the real one and a fake with all four mistakes side by side
	small   false = without the light copy next to it (Bake.luau), the one that stands on the shelves of the shops
	far     true = one more stand with the far copy
	check   false = only build, no measuring (faster, for a second look)
	Gives back a report: size, parts, studs, problems (floating pieces, double faces, wrong height), and where to put the camera. What STUDS, DOUBLE, BAD and CLASH mean: ItemAudit.luau
	require(m)({ key = "cars", clear = true }) takes everything away.
]]
local Http, ServerStorage = game:GetService("HttpService"), game:GetService("ServerStorage")
shared.rofLabs = shared.rofLabs or {}
local BASE = "http://localhost:8766/Studio/"
local V = Vector3.new

local function bounds(model)
	local a, z = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
	for _, p in model:GetDescendants() do
		if p:IsA("BasePart") and (p.Transparency < 1 or p.Name == "Text") and p.Name ~= "Root" then
			local h, c = p.Size / 2, p.CFrame
			local r, u, l = c.RightVector, c.UpVector, c.LookVector
			local e = V(math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z, math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z, math.abs(r.Z) * h.X + math.abs(u.Z) * h.Y + math.abs(l.Z) * h.Z)
			a, z = a:Min(c.Position - e), z:Max(c.Position + e)
		end
	end
	return a, z
end
local function where(p, model)
	local t, x = { p.Name }, p.Parent
	while x and x ~= model do table.insert(t, 1, x.Name); x = x.Parent end
	return table.concat(t, "/")
end
-- groups of parts that touch nothing else
local function floating(model)
	local list, index = {}, {}
	for _, p in model:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then table.insert(list, p); index[p] = #list; p.CanQuery = true end end
	local up = {}
	for i = 1, #list do up[i] = i end
	local function find(i) while up[i] ~= i do up[i] = up[up[i]]; i = up[i] end return i end
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	params.MaxParts = 400
	for i, p in list do
		local s = p.Size + V(0.08, 0.08, 0.08)
		for _, q in workspace:GetPartBoundsInBox(p.CFrame, s, params) do local j = index[q]; if j then up[find(i)] = find(j) end end
	end
	local count, best = {}, nil
	for i = 1, #list do local r = find(i); count[r] = count[r] or {}; table.insert(count[r], list[i]) end
	for r, g in count do if not best or #g > #count[best] then best = r end end
	local out = {}
	for r, g in count do if r ~= best then table.insert(out, where(g[1], model) .. (#g > 1 and " (+" .. (#g - 1) .. " more)" or "")) end end
	return out, #list
end

return function(o)
	local key = o.key or error("key is missing")
	while key ~= "lead" and (shared.rofPause or 0) > DateTime.now().UnixTimestamp do task.wait(0.25) end -- the lead is measuring something, goes on in a moment
	local plot = workspace:FindFirstChild("Plot_" .. key)
	if plot then plot:Destroy() end
	if shared.rofLabs[key] then shared.rofLabs[key]:Destroy(); shared.rofLabs[key] = nil end
	shared.rofLab = shared.rofLab or {}
	for _, em in shared.rofLab[key] or {} do em:Destroy() end -- frees the memory of the last run
	shared.rofLab[key] = nil
	if o.clear then return "plot " .. key .. " is gone" end
	local lab = Instance.new("Folder"); lab.Name = "Lab_" .. key; shared.rofLabs[key] = lab
	local function load(path, name)
		local m = Instance.new("ModuleScript")
		m.Name, m.Source = name, Http:GetAsync(BASE .. (o.swap and o.swap[name] or path) .. ".luau", true)
		m.Parent = lab
		return m
	end
	for _, n in { "Kit", "Shapes", "ShapeIds", "ItemKit", "Thin", "Studs", "Hidden", "Bake", "Layout" } do local ok, err = pcall(load, "Builder/" .. n, n); if not ok and n ~= "ShapeIds" then error(n .. ": " .. err) end end
	load("Scripts/ItemMotion", "ItemMotion")
	load("Tools/ItemAudit", "ItemAudit")
	for _, n in o.files or {} do load("Builder/" .. n, n) end
	do local m = Instance.new("ModuleScript"); m.Name, m.Source = "Collection", "return require(script.Parent.ItemKit)"; m.Parent = lab end -- so ItemHoles and ItemSink can look at this lab
	local Kit, Items, Motion, Shapes, Bake = require(lab.Kit), require(lab.ItemKit), require(lab.ItemMotion), require(lab.Shapes), require(lab.Bake)
	shared.rofLab[key] = Shapes.live
	Kit.installMaterials()
	for _, n in o.files or {} do require(lab[n])(Items) end
	local audit = require(lab.ItemAudit)(lab)
	plot = Instance.new("Folder"); plot.Name = "Plot_" .. key; plot.Parent = workspace
	local names = o.items or Items.names
	local out, X, Z = {}, o.x or 3000, o.z or 0
	local b = Kit.new("Stands", plot, CFrame.new(X, 0, Z))
	-- how wide is the row?
	local entries = {}
	for _, id in names do
		if not Items.info[id] then error("no item '" .. id .. "'. There are: " .. table.concat(Items.names, ", ")) end
		local s = Items.size(id)
		if o.fake == "both" then
			table.insert(entries, { id = id, w = s.X, d = s.Z, h = s.Y })
			table.insert(entries, { id = id, w = s.X, d = s.Z, h = s.Y, fake = { count = true, color = true, label = true, seams = true }, second = true })
		else
			table.insert(entries, { id = id, w = s.X, d = s.Z, h = s.Y, fake = o.fake })
		end
	end
	local total = 0
	for _, e in entries do total += math.max(e.w, e.d) + 8 end
	local ground = math.ceil(total + 24)
	b:box(0, -1, 0, ground + ground % 2, 1, 60, Kit.C.plaza, "Plaza")
	local x = -total / 2
	for _, e in entries do
		local w = math.max(e.w, e.d) + 8
		local cx = x + w / 2
		x += w
		b:cyl(cx, 0, 0, math.max(e.w, e.d) + 5, 1, Kit.C.white, "Plain", { solid = false })
		local item, s = Items.build(e.id, b, CFrame.new(cx, 1, 0), 1, { still = true, fake = e.fake })
		local model = item.model
		local parts, texts = 0, 0
		for _, p in model:GetDescendants() do if p:IsA("BasePart") then if p.Name == "Text" then texts += 1 elseif p.Name ~= "Root" then parts += 1 end end end
		local a, z = bounds(model)
		local size, mid = z - a, (a + z) / 2
		local rig = Motion.rig(model)
		local big = Bake.big(e.id, true)
		if not e.second then
			-- the drawing, part by part: does everything touch something?
			local raw = Items.build(e.id, b, CFrame.new(cx, 1, 0), 1, { still = true, record = Items.recorder(), fake = e.fake })
			local loose, drawn = floating(raw.model)
			raw.model:Destroy()
			table.insert(out, string.format("%s: %.1f wide, %.1f high, %.1f deep, one stud = %.2f | drawn with %d parts, finished %d parts + %d words, %.1f thousand triangles, %d moving pieces | place on shelf at scale %.3f",
				e.id, size.X, size.Y, size.Z, Bake.bump(e.id), drawn, parts, texts, big.triangles / 1000, rig and #rig.limbs or 0, Items.fit(e.id, 3.3, 3.2, 2.4)))
			if math.abs(a.Y - 1) > 0.06 then table.insert(out, string.format("  PROBLEM: the lowest point is at y = %.2f, it must be 0", a.Y - 1)) end
			if not rig or #rig.limbs == 0 then table.insert(out, "  PROBLEM: nothing moves") end
			if parts > 34 then table.insert(out, "  PROBLEM: more than 34 finished parts: fewer moving pieces or fewer differences between real and fake") end
			if big.triangles > 40000 then table.insert(out, "  PROBLEM: more than 40 thousand triangles, use fewer points (n = ...)") end
			for _, q in big.pieces do if #q.f > 18000 then table.insert(out, "  PROBLEM: the piece " .. q.name .. " has more than 18000 triangles, Roblox refuses more than 20000") end end
			local miss = {}
			for _, k in { "count", "color", "label", "seams" } do if not s.checks[k] then table.insert(miss, k) end end
			if #miss > 0 then table.insert(out, "  PROBLEM: no s:check for " .. table.concat(miss, ", ")) end
			if #loose > 0 then table.insert(out, "  FLOATING (touch nothing else): " .. table.concat(loose, ", ")) end
			if o.check ~= false then table.insert(out, (audit(e.id, { all = true }))) end
		else table.insert(out, e.id .. " (fake), the same with all four mistakes") end
		-- the copy for the shelves
		local k, front = Items.fit(e.id, 3.3, 3.2, 2.4), math.max(e.d, e.w) / 2 + 9
		if o.small ~= false then
			local light = Items.build(e.id, b, CFrame.new(cx, 1, front), k, { still = true, low = true, fake = e.fake })
			local n = 0
			for _, p in light.model:GetDescendants() do if p:IsA("BasePart") and p.Name ~= "Root" then n += 1 end end
			table.insert(out, string.format("  light copy for the shelves: %d parts, %.1f thousand triangles", n, Bake.recipe(e.id, e.fake and { color = true } or nil).triangles / 1000))
			b:cyl(cx, 0, front, 5, 1, Kit.C.woodLight, "Plain", { solid = false })
		end
		if o.far then
			local far = Items.build(e.id, b, CFrame.new(cx + 6, 1, front), k, { still = true, low = true, far = true, fake = e.fake })
			for _, p in far.model:GetDescendants() do if p:IsA("BasePart") then p.Transparency = p.Name == "Far" and 0 or 1; if p.Name == "Text" then p:Destroy() end end end
			b:cyl(cx + 6, 0, front, 5, 1, Kit.C.woodLight, "Plain", { solid = false })
			table.insert(out, string.format("  far copy, right of the light one: %d triangles", #Bake.far(e.id, e.fake and { color = true } or nil).f))
		end
		if o.t and rig then
			local ps, cs = {}, {}
			Motion.pose(rig, o.t, ps, cs)
			workspace:BulkMoveTo(ps, cs, Enum.BulkMoveMode.FireCFrameChanged)
		end
		-- camera places
		local r = math.max(size.X, size.Y * 1.5, 6)
		local function cam(name, yaw, pitch, dist, target)
			local dir = CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(-pitch), 0, 0) * V(0, 0, 1)
			local q, f = target or mid, (target or mid)
			q += dir * dist
			return string.format("%s [%.1f, %.1f, %.1f] -> [%.1f, %.1f, %.1f]", name, q.X, q.Y, q.Z, f.X, f.Y, f.Z)
		end
		Bake.release(e.id) -- the drawings of a few items fill the memory of Studio
		for _, u in Shapes.used do u.data = nil end
		table.insert(out, "  camera_position -> look_at_position: " .. table.concat({ cam("front", 0, 8, r * 1.0 + size.Z / 2), cam("quarter", 35, 18, r * 1.05 + size.Z / 2), cam("quarter left", -35, 18, r * 1.05 + size.Z / 2), cam("side right", 90, 8, math.max(size.Z, size.Y * 1.5, 6) + size.X / 2), cam("back", 180, 12, r * 1.05 + size.Z / 2), cam("top", 5, 62, r * 1.15), cam("close", 12, 10, r * 0.5 + size.Z / 2), cam("light copy", 10, 12, 6, V(X + cx, 1 + size.Y * k / 2, Z + front)) }, " | "))
		task.wait()
	end
	table.insert(out, "(the scripts of this test: shared.rofLabs[\"" .. key .. "\"]. Never put scripts into the game yourself, Studio needs 700 MB for each set)")
	return table.concat(out, "\n")
end
