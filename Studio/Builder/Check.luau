--[[
	REAL OR FAKE - finds building mistakes that are hard to see by eye
	local Check = require(ServerStorage.MapBuilder.Check)
	print(Check.flicker(workspace.Map))   faces that lie in exactly the same plane (they flicker)
	print(Check.repair(workspace.Map))    fixes them: the smaller part of each pair grows a hair (0.06 to 0.12 studs) out of the plane
	print(Check.studs(workspace.Map))     what has no studs, and parts that cut a row of studs in half
	print(Check.count(workspace.Map))     parts, shadows, texts per piece
	print(Check.leaks())                  can a player get out of the market, or get stuck in a hole? Walks, jumps and falls everywhere from the spawn (3 seconds)
	print(Check.ways())                   can players walk to every marked place, and how long does it take?  (needs a running playtest, server side)
	print(Check.walkways())               does anything stand in the way of the strolling visitors?
	print(Check.levels())                 leaks, views and flicker again, with the shops of level 1, 3 and 4 standing there, one level after the other. Check.levels({ 3 }): only these
	print(Check.views())                  stands on every place, looks in 8 directions and reports where something covers the player's camera (10 seconds)
	print(Check.same())                   one number for every piece of the place. Run it in both copies: equal lines mean equal maps
	print(Check.fakes())                  does every kind of fake of every item look as it should, big and on a shelf?  (needs a running playtest, server side, 30 seconds)
	A test copy of the market needs its offset: Check.leaks(copy, Vector3.new(1400, 0, 900)), Check.views(copy, Vector3.new(1400, 0, 900))
]]
local Check = {}
local MaterialService = game:GetService("MaterialService")
local function studded(p) return p.MaterialVariant ~= "" end
local steps = {}
local function step(p) -- the size of one stud on this part
	local name = p.MaterialVariant
	if not steps[name] then
		local v = MaterialService:FindFirstChild(name)
		steps[name] = v and v.StudsPerTile / 8 or 1
	end
	return steps[name]
end
local function path(p, root)
	local t, x = {}, p.Parent
	while x and x ~= root and x ~= workspace do table.insert(t, 1, x.Name); x = x.Parent end
	return table.concat(t, "/")
end
local function kind(p)
	if p:IsA("WedgePart") then return "wedge" end
	if p:IsA("Part") then return p.Shape == Enum.PartType.Block and "box" or p.Shape == Enum.PartType.Cylinder and "cyl" or p.Shape == Enum.PartType.Wedge and "wedge" or nil end
	return nil
end
local function inside(q, pt, eps) -- is a world point inside this part?
	local l, s = q.cf:PointToObjectSpace(pt), q.size / 2
	if math.abs(l.X) > s.X + eps or math.abs(l.Y) > s.Y + eps or math.abs(l.Z) > s.Z + eps then return false end
	if q.kind == "cyl" then return l.Y * l.Y + l.Z * l.Z <= (math.min(s.Y, s.Z) + eps) ^ 2 end
	if q.kind == "wedge" then return l.Y <= s.Y * (l.Z / s.Z) + eps end
	return true
end

-- the scan is shared by flicker (report) and repair
-- twins = also report pairs of the same colour when they carry studs (two stud patterns can lie across each other). Not the strokes of one word: there every stud lies exactly on another one
-- The collectibles on shelves and stages are left out: they are checked one by one in the lab (Tools/ItemLab.luau), and their parts must stay exactly where they are
local function scan(root, minArea, twins)
	local list, cells, big, skip = {}, {}, {}, {}
	local CELL = 8
	local all = root:GetDescendants()
	for _, m in all do if m:IsA("Model") and m:GetAttribute("Item") then for _, p in m:GetDescendants() do skip[p] = true end end end
	for i, p in all do
		if p:IsA("BasePart") and not skip[p] and (p:GetAttribute("T") or p.Transparency) < 0.95 then -- T: the moon is hidden by day
			local k = kind(p)
			if k then
				local q = { p = p, cf = p.CFrame, size = p.Size, kind = k }
				table.insert(list, q)
				local cf, s = q.cf, q.size / 2
				local ex = math.abs(cf.RightVector.X) * s.X + math.abs(cf.UpVector.X) * s.Y + math.abs(cf.LookVector.X) * s.Z
				local ey = math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z
				local ez = math.abs(cf.RightVector.Z) * s.X + math.abs(cf.UpVector.Z) * s.Y + math.abs(cf.LookVector.Z) * s.Z
				if ex * ey * ez > 4000 then table.insert(big, q) else
					for x = math.floor((cf.X - ex) / CELL), math.floor((cf.X + ex) / CELL) do for y = math.floor((cf.Y - ey) / CELL), math.floor((cf.Y + ey) / CELL) do for z = math.floor((cf.Z - ez) / CELL), math.floor((cf.Z + ez) / CELL) do
						local key = x * 1000003 + y * 10007 + z
						local c = cells[key]; if not c then c = {}; cells[key] = c end
						table.insert(c, q)
					end end end
				end
			end
		end
		if i % 3000 == 0 then task.wait() end
	end
	local function covered(pt, a, b)
		local c = cells[math.floor(pt.X / CELL) * 1000003 + math.floor(pt.Y / CELL) * 10007 + math.floor(pt.Z / CELL)]
		for _, set in { c or {}, big } do for _, q in set do if q ~= a and q ~= b and q.p.Transparency < 0.3 and inside(q, pt, -0.001) then return true end end end
		return false
	end
	-- all flat faces, sorted into planes
	local planes = {}
	for i, q in list do
		local R, U, B = q.cf.RightVector, q.cf.UpVector, -q.cf.LookVector
		local s = q.size
		local F = {}
		if q.kind == "box" then
			F = { { R, U, B, s.X, s.Y, s.Z }, { -R, U, B, s.X, s.Y, s.Z }, { U, R, B, s.Y, s.X, s.Z }, { -U, R, B, s.Y, s.X, s.Z }, { B, R, U, s.Z, s.X, s.Y }, { -B, R, U, s.Z, s.X, s.Y } }
		elseif q.kind == "cyl" then F = { { R, U, B, s.X, s.Y, s.Z }, { -R, U, B, s.X, s.Y, s.Z } }
		else F = { { -U, R, B, s.Y, s.X, s.Z }, { B, R, U, s.Z, s.X, s.Y }, { R, U, B, s.X, s.Y, s.Z }, { -R, U, B, s.X, s.Y, s.Z } } end
		for _, f in F do
			local n = f[1]
			local c = q.cf.Position + n * (f[4] / 2)
			local d = n:Dot(c)
			local key = string.format("%d,%d,%d,", math.floor(n.X * 200 + 0.5), math.floor(n.Y * 200 + 0.5), math.floor(n.Z * 200 + 0.5))
			local face = { q = q, n = n, c = c, u = f[2], v = f[3], hu = f[5] / 2, hv = f[6] / 2, d = d, r = math.sqrt(f[5] ^ 2 + f[6] ^ 2) / 2 }
			local bin = math.floor(d / 0.03 + 0.5)
			local g = planes[key .. bin]; if not g then g = {}; planes[key .. bin] = g end
			table.insert(g, face)
		end
		if i % 1500 == 0 then task.wait() end
	end
	local found, seen, work = {}, {}, 0
	for _, g in planes do
		if #g > 1 then
			local axis = math.abs(g[1].n.X) > 0.7 and Vector3.zAxis or Vector3.xAxis
			for _, f in g do f.m = f.c:Dot(axis) end
			table.sort(g, function(a, b) return a.m - a.r < b.m - b.r end)
			for i = 1, #g - 1 do
				local a = g[i]
				for j = i + 1, #g do
					local b = g[j]
					if b.m - b.r > a.m + a.r then break end
					work += 1
					if work % 20000 == 0 then task.wait() end
					local pa, pb = a.q.p, b.q.p
					local twins = twins and not (pa.Parent == pb.Parent and pa.Parent:GetAttribute("Word"))
					if (a.n.Y > -0.9 or a.c.Y > 4) and math.abs(a.d - b.d) < 0.012 and a.q ~= b.q and (a.c - b.c).Magnitude < a.r + b.r and (pa.Color ~= pb.Color or pa.MaterialVariant ~= pb.MaterialVariant or twins and studded(pa)) then
						local x, y = a, b
						if a.hu * a.hv > b.hu * b.hv then x, y = b, a end
						local hits, open, where = 0, 0, nil
						for iu = -3, 3 do for iv = -3, 3 do
							local pt = x.c + x.u * (iu / 3.5 * x.hu) + x.v * (iv / 3.5 * x.hv)
							if inside(x.q, pt - x.n * 0.004, 0) and inside(y.q, pt - x.n * 0.004, 0) then
								hits += 1
								if not covered(pt + x.n * 0.05, x.q, y.q) then open += 1; where = where or pt end
							end
						end end
						local area = open / 49 * x.hu * x.hv * 4
						if area >= minArea then
							table.insert(found, { area = area, small = x, large = y, text = string.format("%.1f sq at (%.1f, %.1f, %.1f) facing %d,%d,%d | %s [%s] / %s [%s]", area, where.X, where.Y, where.Z, math.floor(x.n.X + 0.5), math.floor(x.n.Y + 0.5), math.floor(x.n.Z + 0.5), path(x.q.p, root), x.q.p.Name, path(y.q.p, root), y.q.p.Name) })
						end
					end
				end
			end
		end
	end
	table.sort(found, function(a, b) return a.area > b.area end)
	return found
end

function Check.flicker(root, minArea, limit, twins)
	local found = scan(root, minArea or 0.35, twins)
	local out = { #found .. " flickering spots" }
	for i = 1, math.min(#found, limit or 60) do table.insert(out, found[i].text) end
	return table.concat(out, "\n")
end

-- the small part of each pair grows a little out of the shared plane. Far away it needs more, because distance hides small steps.
function Check.repair(root, passes)
	local report, P = {}, require(script.Parent.Layout).PLAY
	for pass = 1, passes or 9 do
		local found, done, n = scan(root, 0.12, true), {}, 0
		for _, f in found do
			local a, b = f.small, f.large
			if a.q.kind == "wedge" and b.q.kind ~= "wedge" then a = b end
			local p = a.q.p
			if not done[p] then
				done[p] = true
				local at = p.Position
				local far = math.abs(at.X) > P.x1 - 6 or at.Z < P.z0 or at.Z > P.z1
				-- every part grows by its own amount, or neighbours in a ring would meet again in the next pass
				local own = (at.X * 0.731 + at.Y * 0.417 + at.Z * 0.293 + pass * 0.37) % 1
				local g = (far and 0.1 or 0.045) * (1 + own * 0.6)
				local l = p.CFrame:VectorToObjectSpace(a.n)
				local axis = Vector3.new(math.abs(l.X) > 0.7 and 1 or 0, math.abs(l.Y) > 0.7 and 1 or 0, math.abs(l.Z) > 0.7 and 1 or 0)
				local cf = p.CFrame + a.n * (g / 2)
				p.Size += axis * g
				p.CFrame = cf
				n += 1
			end
		end
		table.insert(report, string.format("%d found, %d moved", #found, n))
		if #found == 0 then break end
		task.wait()
	end
	return "repair: " .. table.concat(report, " | ")
end

-- What has no studs, and studded boxes whose sides cut a row of studs in half. A stud covers the middle 57 % of its square, so up to 22 % of a square may be left over or missing.
-- The strokes of a word and thin edges do not count
function Check.studs(root, limit)
	local n, all, plain, groups = 0, 0, 0, {}
	local function note(p, text, k)
		local key = path(p, root) .. " [" .. p.Name .. "] " .. text
		groups[key] = (groups[key] or 0) + k
	end
	for _, p in root:GetDescendants() do
		if not p:IsA("BasePart") or p.Transparency >= 0.95 or p:IsA("MeshPart") then continue end
		all += 1
		if not studded(p) then
			if p.Material == Enum.Material.Plastic or p.Material == Enum.Material.SmoothPlastic then plain += 1; note(p, "NO STUDS", 1) end
		elseif kind(p) == "box" and not p.Parent:GetAttribute("Word") then
			local one, s, bad = step(p), p.Size, {}
			for _, a in { "X", "Y", "Z" } do
				local r = s[a] / one
				if r > 0.78 and r % 1 > 0.22 and r % 1 < 0.78 then table.insert(bad, a .. "=" .. math.floor(s[a] * 100 + 0.5) / 100) end
			end
			if #bad > 0 then n += 1; note(p, p.MaterialVariant .. " " .. table.concat(bad, " "), 1) end
		end
	end
	local rows = {}
	for k, v in groups do table.insert(rows, { v, k }) end
	table.sort(rows, function(a, b) return a[1] > b[1] end)
	local out = { string.format("%d parts: %d without studs, %d with a row of cut studs", all, plain, n) }
	for i = 1, math.min(#rows, limit or 60) do table.insert(out, rows[i][1] .. "x " .. rows[i][2]) end
	return table.concat(out, "\n")
end

function Check.count(root)
	local out = {}
	for _, piece in root:GetChildren() do
		local parts, shadows, guis, solid, moving = 0, 0, 0, 0, 0
		for _, d in piece:GetDescendants() do
			if d:IsA("BasePart") then
				parts += 1
				if d.CastShadow and d.Transparency < 0.95 then shadows += 1 end
				if d.CanCollide then solid += 1 end
				if not d.Anchored then moving += 1 end
			elseif d:IsA("SurfaceGui") then guis += 1 end
		end
		table.insert(out, { parts, string.format("%-16s parts %5d  shadows %5d  solid %5d  texts %3d  loose %d", piece.Name, parts, shadows, solid, guis, moving) })
	end
	table.sort(out, function(a, b) return a[1] > b[1] end)
	for i, r in out do out[i] = r[2] end
	return table.concat(out, "\n")
end

-- a body as wide as a player's goes from the spawn to every place it can walk, jump or fall to, in steps of 2 studs
local STEP = 2
local function walkEverywhere(map, off)
	local Layout = require(script.Parent.Layout)
	local P, z0 = Layout.PLAY, Layout.SPAWN.Z
	local BODY, JUMP = Vector3.new(1.8, 4.6, 1.8), 7.2
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { map, workspace.Terrain }
	params.RespectCanCollide = true
	local walls = map:FindFirstChild("Walls")
	-- the outer walls are left out of queries (clicks go through them), so for this test they join in
	local switched = {}
	for _, w in walls and walls:GetChildren() or {} do if not w.CanQuery then w.CanQuery = true; table.insert(switched, w) end end
	local function outside(x, z) return x < P.x0 - 1 or x > P.x1 + 1 or z > P.z1 + 1 or z < (math.abs(x) <= 34 and Layout.STAGE.Z - 27 or P.z0 - 1) end
	local drop = workspace:Blockcast(CFrame.new(Vector3.new(0, 12, z0) + off), BODY, Vector3.new(0, -30, 0), params)
	local y0 = drop and 12 - drop.Distance - BODY.Y / 2 or 4
	local seen, queue, head, holes, high, nothing, pause = {}, { { 0, math.floor(z0 / STEP + 0.5), y0 } }, 1, {}, 0, 0, os.clock()
	seen["0," .. queue[1][2] .. "," .. math.floor(y0 * 2 + 0.5)] = 1
	local back = { {} } -- for every place: from where can it be reached
	while head <= #queue do
		local s, here = queue[head], head
		head += 1
		local x, y, z = s[1] * STEP, s[3], s[2] * STEP
		high = math.max(high, y)
		local feet = Vector3.new(x, y + BODY.Y / 2 + 0.15, z) + off
		local up = workspace:Blockcast(CFrame.new(feet), BODY, Vector3.new(0, JUMP, 0), params)
		local room = up and up.Distance or JUMP
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local dir = Vector3.new(d[1] * STEP, 0, d[2] * STEP)
			for _, rise in { 0, 1, 2, 3, 5, JUMP } do
				if rise <= room + 0.01 and not workspace:Blockcast(CFrame.new(feet + Vector3.new(0, rise, 0)), BODY, dir, params) then
					local top = feet + Vector3.new(0, rise, 0) + dir
					local down = workspace:Blockcast(CFrame.new(top), BODY, Vector3.new(0, -80, 0), params)
					if not down then nothing += 1 break end
					local y2 = top.Y - down.Distance - BODY.Y / 2
					local key = (s[1] + d[1]) .. "," .. (s[2] + d[2]) .. "," .. math.floor(y2 * 2 + 0.5)
					if not seen[key] then
						seen[key] = 0
						if outside(top.X - off.X, top.Z - off.Z) then table.insert(holes, string.format("(%d, %.1f, %d) to (%d, %.1f, %d)", x, y, z, top.X - off.X, y2, top.Z - off.Z))
						else
							table.insert(queue, { s[1] + d[1], s[2] + d[2], y2 })
							table.insert(back, {})
							seen[key] = #queue
						end
					end
					if seen[key] > 0 then table.insert(back[seen[key]], here) end
					break
				end
			end
		end
		if os.clock() - pause > 0.05 then task.wait(); pause = os.clock() end
	end
	for _, w in switched do w.CanQuery = false end
	return queue, back, holes, high, nothing
end

-- Where the body crosses the border there is a hole in the outer walls. "stuck" = places it can fall into but never leave again.
function Check.leaks(map, off)
	local queue, back, holes, high, nothing = walkEverywhere(map or workspace.Map, off or Vector3.zero)
	local lane = 0 -- the bare backs of the shops: nobody should ever get there
	local X = require(script.Parent.Layout).SHOP_X + 14
	for _, s in queue do if math.abs(s[1] * STEP) > X and s[2] * STEP > -84 and s[2] * STEP < 96 then lane += 1 end end
	local out = { string.format("%d places walked, highest %.0f studs, ways out of the market: %d, falls into nothing: %d", #queue, high, #holes, nothing) }
	for i = 1, math.min(12, #holes) do table.insert(out, "  " .. holes[i]) end
	-- walk the net backwards from the spawn: what is not found has no way back
	local free, list, i = { [1] = true }, { 1 }, 1
	while list[i] do
		for _, from in back[list[i]] do if not free[from] then free[from] = true; table.insert(list, from) end end
		i += 1
	end
	local spots, n, top = {}, 0, queue[1]
	for k, s in queue do
		if s[3] > top[3] then top = s end
		if not free[k] then
			n += 1
			local key = math.floor(s[1] * STEP / 10) .. "," .. math.floor(s[2] * STEP / 10) .. "," .. math.floor(s[3] / 6)
			spots[key] = spots[key] or { 0, string.format("(%d, %.1f, %d)", s[1] * STEP, s[3], s[2] * STEP) }
			spots[key][1] += 1
		end
	end
	local rows = {}
	for _, q in spots do table.insert(rows, q) end
	table.sort(rows, function(a, b) return a[1] > b[1] end)
	table.insert(out, string.format("highest place: (%d, %.1f, %d)", top[1] * STEP, top[3], top[2] * STEP))
	table.insert(out, "stuck: " .. n .. " places, behind the shops: " .. lane .. " places")
	for k = 1, math.min(12, #rows) do table.insert(out, "  " .. rows[k][1] .. "x around " .. rows[k][2]) end
	return table.concat(out, "\n")
end

-- What does a player really see? Stands on every place (4 studs apart, below 7 studs), turns round in 8 steps and looks with the normal camera,
-- 16 studs behind the head (the script ShopCamera starts the game with that distance). Like Roblox's own camera it stops in front of solid parts. A view is bad when things between the camera and the
-- player cover 70% of the screen, or hide the player. The list shows what hides the player. (Walls left and right in an alley are normal.)
function Check.views(map, off, distance, small)
	map, off = map or workspace.Map, off or Vector3.zero
	local FAR, PITCH, T = distance or 16, math.rad(16), math.tan(math.rad(35))
	local queue, rooms = walkEverywhere(map, off), require(script.Parent.Layout).ROOMS
	local before = {} -- for this test everything you can see can be hit, and nothing else. (A solid part can always be hit, so glass has to go soft)
	for _, p in map:GetDescendants() do
		if p:IsA("BasePart") then
			local want = p.Transparency < 0.25
			if p.CanQuery ~= want or p.CanCollide and not want then
				before[p] = { p.CanQuery, p.CanCollide }
				if not want then p.CanCollide = false end
				p.CanQuery = want
			end
		end
	end
	local views, most, lost, causes, places, pause = 0, 0, 0, {}, 0, os.clock()
	local ok, err = pcall(function()
		local all, solid = RaycastParams.new(), RaycastParams.new()
		for _, q in { all, solid } do q.FilterType = Enum.RaycastFilterType.Include; q.FilterDescendantsInstances = { map } end
		solid.RespectCanCollide = true
		local rays = {}
		local middle = {} -- the six rays on the player's own body
		for ix = -3, 3 do for iy = -2, 2 do
			table.insert(rays, Vector3.new(ix / 3.5 * T * 16 / 9, iy / 2.5 * T, -1))
			if ix == 0 and iy <= 0 or iy == -1 and math.abs(ix) == 1 or iy == 0 and ix == 1 then middle[#rays] = true end
		end end
		for _, s in queue do
			if s[1] % 2 == 0 and s[2] % 2 == 0 and s[3] < 7 then
				places += 1
				local head = Vector3.new(s[1] * STEP, s[3] + 4.5, s[2] * STEP) + off
				local far = FAR -- inside the shops the script ShopCamera brings the camera closer
				for _, r in rooms do
					if small and r.shop then continue end -- the level 1 stall is open, there the camera keeps its distance
					local q = r.cf:PointToObjectSpace(head - off)
					if math.abs(q.X) < r.x and q.Z > r.z0 and q.Z < r.z1 and q.Y < 15 then far = math.min(FAR, 8) end
				end
				for a = 0, 315, 45 do
					local rot = CFrame.Angles(0, math.rad(a), 0) * CFrame.Angles(-PITCH, 0, 0)
					local hit = workspace:Spherecast(head, 0.3, -rot.LookVector * far, solid)
					local d = hit and hit.Distance or far
					views += 1
					if d > 2.5 then
						local eye, n, mid, who, top, best, thing = head - rot.LookVector * d, 0, 0, {}, 0, nil, nil
						for i, r in rays do
							local h = workspace:Raycast(eye, rot:VectorToWorldSpace(r) * (d - 1.5), all)
							if h then
								n += 1
								if middle[i] then mid += 1 end
								local key = path(h.Instance, map)
								who[key] = (who[key] or 0) + 1
								if who[key] > top then top, best, thing = who[key], key, h.Instance end
							end
						end
						local share = n / #rays
						if share >= 0.7 or mid >= 5 then
							if share >= 0.7 then most += 1 end
							if mid >= 5 then lost += 1 end
							local c = causes[best]
							if not c then c = { n = 0, worst = 0 }; causes[best] = c end
							if mid >= 5 then c.n += 1 end
							if mid >= 5 and share > c.worst then c.worst, c.at = share, string.format("stand (%d, %.1f, %d) turn %d, camera %.1f away, %s %s %.1f x %.1f x %.1f", s[1] * STEP, s[3], s[2] * STEP, a, d, thing.CanCollide and "solid" or "soft", thing.Name, thing.Size.X, thing.Size.Y, thing.Size.Z) end
						end
					end
				end
			end
			if os.clock() - pause > 0.1 then task.wait(); pause = os.clock() end
		end
	end)
	for p, v in before do p.CanCollide = v[2]; p.CanQuery = v[1] end
	if not ok then return "views: " .. tostring(err) end
	local rows = {}
	for k, c in causes do if c.n > 0 then table.insert(rows, { c.n, string.format("  %dx %s   worst %d%%: %s", c.n, k, c.worst * 100, c.at) }) end end
	table.sort(rows, function(x, y) return x[1] > y[1] end)
	local out = { string.format("%d places, %d views. Screen covered: %d (%.1f%%), player hidden: %d (%.1f%%)", places, views, most, most / views * 100, lost, lost / views * 100) }
	for i = 1, math.min(30, #rows) do table.insert(out, rows[i][2]) end
	return table.concat(out, "\n")
end

-- these tests again with the other shops on the street. Everything is put back afterwards
function Check.levels(only, map, store, off)
	map, store = map or workspace.Map, store or game:GetService("ServerStorage"):FindFirstChild("ShopLevels")
	local shops = map:FindFirstChild("Shops")
	if not (shops and store) then return "no other shops found" end
	local out = {}
	for _, level in only or { 1, 3, 4 } do
		local now, copies = shops:GetChildren(), {}
		for _, s in now do s.Parent = nil end
		local _, text = pcall(function()
			for _, s in store:GetChildren() do
				if s:GetAttribute("Level") == level then local c = s:Clone(); c.Parent = shops; table.insert(copies, c) end
			end
			return "level " .. level .. ", " .. #copies .. " shops: " .. Check.leaks(map, off) .. "\n" .. Check.views(map, off, nil, level == 1) .. "\n" .. Check.flicker(map, 0.12, 10, true)
		end)
		for _, c in copies do c:Destroy() end
		for _, s in now do s.Parent = shops end
		table.insert(out, text)
		task.wait()
	end
	return table.concat(out, "\n")
end

-- the visitors walk straight lines (Layout.WALK). Reports every part that sticks into such a line: 5.5 studs high, 7 wide on the
-- main ways (every visitor keeps to his own side, see lane in MarketFolk) and 2.4 wide on the last steps to a stall or a seat
function Check.walkways(map)
	map = map or workspace.Map
	local W = require(script.Parent.Layout).WALK
	local CollectionService = game:GetService("CollectionService")
	local skip = {}
	for _, tag in { "Pigeon", "Cat", "Drift", "Folk", "Visitor", "Cutout", "BellArrow", "FakeMoon", "Marker" } do for _, m in CollectionService:GetTagged(tag) do skip[m] = true end end
	if map:FindFirstChild("Walls") then skip[map.Walls] = true end
	local CELL, grid = 8, {}
	local function collect(x)
		for _, p in x:GetChildren() do
			if not skip[p] then
				if p:IsA("BasePart") and p.Transparency < 0.95 then
					local c, s = p.CFrame, p.Size / 2
					local function half(a) return math.abs(c.RightVector[a]) * s.X + math.abs(c.UpVector[a]) * s.Y + math.abs(c.LookVector[a]) * s.Z end
					local hy = half("Y")
					if c.Y + hy > 0.7 and c.Y - hy < 5.5 then
						local hx, hz = half("X"), half("Z")
						for i = math.floor((c.X - hx) / CELL), math.floor((c.X + hx) / CELL) do for k = math.floor((c.Z - hz) / CELL), math.floor((c.Z + hz) / CELL) do
							local key = i .. "," .. k
							grid[key] = grid[key] or {}
							table.insert(grid[key], { cf = c, size = p.Size, kind = kind(p), p = p })
						end end
					end
				end
				collect(p)
			end
		end
	end
	collect(map)
	local hits, order, ways = {}, {}, 0
	local function way(name, a, b, wide)
		ways += 1
		local d = Vector3.new(b[1] - a[1], 0, b[2] - a[2])
		local len = d.Magnitude
		local dir = len > 0 and d.Unit or Vector3.zAxis
		local side = Vector3.new(-dir.Z, 0, dir.X)
		for t = 0, len, 0.5 do for _, o in wide and { -3.5, -2.3, -1.2, 0, 1.2, 2.3, 3.5 } or { -1.2, 0, 1.2 } do for _, y in { 0.9, 2, 3.5, 5.2 } do
			local pt = Vector3.new(a[1], y, a[2]) + dir * t + side * o
			for _, q in grid[math.floor(pt.X / CELL) .. "," .. math.floor(pt.Z / CELL)] or {} do
				if inside(q, pt, 0) then
					local key = name .. "  " .. path(q.p, map)
					if not hits[key] then hits[key] = string.format("%s at %.1f, %.1f, %.1f", key, pt.X, pt.Y, pt.Z); table.insert(order, key) end
				end
			end
		end end end
	end
	local all = {}
	for n, q in W.nodes do all[n] = q end
	for n, q in W.stops do all[n] = q end
	for _, e in W.edges do local a, b = string.match(e, "(%w+) (%w+)"); way(e, all[a], all[b], true) end
	for n, q in W.stops do for near in string.gmatch(q[4], "%w+") do way(n .. " " .. near, q, all[near]) end end
	for i, q in W.watch do way("watch" .. i .. " " .. q[3], q, all[q[3]]) end
	local out = { ways .. " ways, " .. #order .. " things in the way" }
	for i = 1, math.min(20, #order) do table.insert(out, "  " .. hits[order[i]]) end
	return table.concat(out, "\n")
end

-- walking distance from the spawn to every place where a player stands
function Check.ways(speed)
	local PathfindingService, CollectionService = game:GetService("PathfindingService"), game:GetService("CollectionService")
	speed = speed or game:GetService("StarterPlayer").CharacterWalkSpeed
	local function measure(a, b, jump)
		local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = jump or false })
		local ok = pcall(function() path:ComputeAsync(a, b) end)
		if not ok or path.Status ~= Enum.PathStatus.Success then return nil end
		local w, len = path:GetWaypoints(), 0
		for i = 2, #w do len += (w[i].Position - w[i - 1].Position).Magnitude end
		return len
	end
	local start, good, jumps, bad, far = require(script.Parent.Layout).SPAWN.Position + Vector3.new(0, 3, 0), 0, {}, {}, {}
	for _, m in CollectionService:GetTagged("Marker") do
		local n = m.Name
		-- behind the counters stand the shopkeepers, and InspectSpot is a place on the counter: no player walks there
		local walk = n:find("Spot") and n ~= "CameraSpot" and n ~= "InspectSpot" and n ~= "VendorSpot" and n ~= "KeeperSpot"
		if m:IsDescendantOf(workspace.Map) and m:GetAttribute("Role") ~= "Camera" and (walk or n == "FactoryDoor" or n == "DoorBack") then
			local to, name = m.Position + Vector3.new(0, 1.5, 0), m:GetFullName():gsub("Workspace.Map.", "")
			local len = measure(start, to)
			if len then good += 1; table.insert(far, { len, name })
			elseif measure(start, to, true) then table.insert(jumps, name)
			else table.insert(bad, name) end
		end
	end
	table.sort(far, function(a, b) return a[1] > b[1] end)
	local out = { string.format("%d places reachable, %d only with a jump, %d not", good, #jumps, #bad) }
	table.insert(out, "jump: " .. table.concat(jumps, ", "))
	table.insert(out, "not: " .. table.concat(bad, ", "))
	for i = 1, math.min(5, #far) do table.insert(out, string.format("%.1f s  %s", far[i][1] / speed, far[i][2])) end
	return table.concat(out, "\n")
end

-- one number for every piece of the place, made from everything you can see or read in it. The order of the things does not count
function Check.same()
	local CollectionService = game:GetService("CollectionService")
	local function n(x) return math.floor(x * 1000 + 0.5) end
	local function look(d) -- all that counts about one thing, as a text
		local t = { d.ClassName, d.Name, d.Parent and d.Parent.Name or "" }
		local function add(...) for _, x in { ... } do table.insert(t, tostring(x)) end end
		if d:IsA("BasePart") then
			for _, x in { d.CFrame:GetComponents() } do add(n(x)) end
			add(n(d.Size.X), n(d.Size.Y), n(d.Size.Z), d.Color:ToHex(), d.Material.Name, d.MaterialVariant, n(d.Transparency), n(d.Reflectance), d.Anchored, d.CanCollide, d.CanTouch, d.CanQuery, d.CastShadow)
			if d:IsA("Part") then add(d.Shape.Name) elseif d:IsA("MeshPart") then add(d.MeshId, d.TextureID) end
		elseif d:IsA("Decal") then add(d.Texture, d.Color3:ToHex(), n(d.Transparency), d.Face.Name)
			if d:IsA("Texture") then add(n(d.StudsPerTileU), n(d.StudsPerTileV), n(d.OffsetStudsU), n(d.OffsetStudsV)) end
		elseif d:IsA("GuiObject") then add(d.Size, d.Position, d.AnchorPoint, n(d.Rotation), d.BackgroundColor3:ToHex(), n(d.BackgroundTransparency), d.Visible, d.ZIndex)
			if d:IsA("TextLabel") then add(d.Text, d.TextColor3:ToHex(), d.FontFace.Family, d.FontFace.Weight.Name, d.TextScaled, n(d.TextSize)) elseif d:IsA("ImageLabel") then add(d.Image, d.ImageColor3:ToHex()) end
		elseif d:IsA("SurfaceGui") then add(d.Face.Name, n(d.PixelsPerStud), d.CanvasSize, d.Enabled, n(d.LightInfluence), n(d.MaxDistance), d.AutoLocalize)
		elseif d:IsA("Light") then add(n(d.Brightness), d.Color:ToHex(), d.Shadows, d.Enabled)
		elseif d:IsA("ValueBase") then add((d :: any).Value)
		elseif d:IsA("LuaSourceContainer") then add((d :: any).Source)
		elseif d:IsA("Model") and d.PrimaryPart then for _, x in { d:GetPivot():GetComponents() } do add(n(x)) end end -- without a PrimaryPart Studio works out the turning point anew every time the place is opened
		local names = {}
		for k, v in d:GetAttributes() do table.insert(names, k .. "=" .. (type(v) == "number" and n(v) or tostring(v))) end
		table.sort(names)
		local tags = CollectionService:GetTags(d)
		table.sort(tags)
		add(table.concat(names, ";"), table.concat(tags, ";"))
		return table.concat(t, "|")
	end
	local out, all, total = {}, 0, 0
	local function piece(name, root)
		local sum, count = 0, 0
		for i, d in root:GetDescendants() do
			if not string.find(d.Name, "^ShapeIdsNow") then -- only a safety copy of Publish.luau
				local s = look(d)
				local h = #s
				for k = 1, #s do h = (h * 31 + string.byte(s, k)) % 2147483647 end
				sum, count = (sum + h) % 2147483647, count + 1
			end
			if i % 1500 == 0 then task.wait() end
		end
		all, total = (all * 7 + sum) % 2147483647, total + count
		table.insert(out, string.format("%-28s %6d things  %08x", name, count, sum))
	end
	local function pieces(name, root)
		local list = root:GetChildren()
		local function key(x) local level = x:GetAttribute("Level") return x.Name .. (level and " level " .. level or "") end -- the levels of one shop have the same name
		table.sort(list, function(a, b) return key(a) < key(b) end)
		for _, c in list do piece(name .. key(c), c) end
	end
	pieces("Map/", workspace.Map)
	pieces("ShopLevels/", game.ServerStorage.ShopLevels)
	pieces("Collectibles/", game.ServerStorage.Collectibles)
	piece("MapBuilder", game.ServerStorage.MapBuilder)
	for _, s in { "ServerScriptService", "ReplicatedStorage", "StarterPlayer", "Lighting", "MaterialService" } do piece(s, game:GetService(s)) end
	table.insert(out, string.format("%-28s %6d things  %08x", "ALL", total, all))
	return table.concat(out, "\n")
end

-- Every item and every mixture of its four mistakes, big and small, the way the running game builds them. Three rules:
-- 1 everything can be built and no shape is missing.  2 big: all 16 mixtures look different, so every mistake can be found.
-- 3 on a shelf a wrong color shows and nothing else (Bake.luau). A mistake that shows there but not on the big one, or the other way round, would be unfair
function Check.fakes()
	if not game:GetService("RunService"):IsRunning() then return "Only in a running playtest, on the server side" end
	local dir = script.Parent
	local Kit, Items, Shapes, Layout = require(dir.Kit), require(dir.Collection), require(dir.Shapes), require(dir.Layout)
	local KINDS = { "count", "color", "label", "seams" }
	local out, bad, order, built = { Shapes.warm() }, {}, {}, 0
	local function wrong(what, id)
		if not bad[what] then bad[what] = {}; table.insert(order, what) end
		if not table.find(bad[what], id) then table.insert(bad[what], id) end
	end
	local function n(x) return math.floor(x * 1000 + 0.5) end
	local f = Instance.new("Folder")
	local function look(id, fake, low) -- everything that can be seen of it, as one text
		local b = Kit.new("Look", f, CFrame.new())
		local ok, e = pcall(Items.build, id, b, CFrame.new(), 0.3, { low = low, still = true, fake = fake })
		if ok then built += 1 else wrong("cannot be built: " .. tostring(e), id) end
		local t = {}
		for _, p in b.model:GetDescendants() do
			if p:IsA("BasePart") then
				local s, c, a, u = p.Size, p.Position, p.CFrame.LookVector, p.CFrame.UpVector
				table.insert(t, table.concat({ p:IsA("MeshPart") and p.MeshId or p.ClassName, p.Color:ToHex(), p.Material.Name, p.MaterialVariant, n(p.Transparency), n(s.X), n(s.Y), n(s.Z), n(c.X), n(c.Y), n(c.Z), n(a.X), n(a.Y), n(a.Z), n(u.X), n(u.Y), n(u.Z) }, " "))
			elseif p:IsA("TextLabel") then table.insert(t, p.Text .. " " .. p.TextColor3:ToHex())
			elseif p:IsA("SurfaceGui") and p.AutoLocalize then wrong("Roblox would translate the words on it", id) end
		end
		f:ClearAllChildren()
		table.sort(t)
		return table.concat(t, "\n")
	end
	for _, id in Items.names do
		local own = {} -- fakes that stand on the map have a shelf copy of their own, with all their mistakes
		for _, q in Layout.LOW_FAKES do
			if q[1] == id then
				local mask = 0
				for i, k in KINDS do if q[2][k] then mask += 2 ^ (i - 1) end end
				own[mask] = true
			end
		end
		local real, colored, seen = look(id, nil, true), look(id, { color = true }, true), {}
		if real == colored then wrong("on a shelf the wrong color cannot be seen", id) end
		for mask = 0, 15 do
			local fake, names = {}, {}
			for i, k in KINDS do if bit32.btest(mask, 2 ^ (i - 1)) then fake[k] = true; table.insert(names, k) end end
			local name = mask == 0 and "real" or table.concat(names, "+")
			local big = look(id, fake, false)
			if seen[big] then wrong("big: " .. name .. " looks like " .. seen[big], id) end
			seen[big] = name
			if mask > 0 then
				local small = look(id, fake, true)
				if own[mask] then if small == real then wrong("on a shelf: " .. name .. " looks real, but it has a copy of its own", id) end
				elseif small ~= (fake.color and colored or real) then wrong("on a shelf: " .. name .. " looks " .. (small == colored and "wrongly colored, but its color is right" or small == real and "real, but its color is wrong" or "like something else"), id) end
			end
		end
		task.wait()
	end
	f:Destroy()
	local missing = 0
	for _ in Shapes.failed do missing += 1 end
	table.insert(out, string.format("%d items and fakes built, %d shapes missing. %s", built, missing, #order == 0 and "Every mistake shows where it should and nowhere else" or "PROBLEMS:"))
	for _, what in order do table.insert(out, string.format("%s (%d): %s", what, #bad[what], table.concat(bad[what], ", "))) end
	return table.concat(out, "\n")
end

return Check
