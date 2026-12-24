--!native
--!optimize 2
--[[
	REAL OR FAKE - finds moving pieces of the collectibles that sink into something at one end of their movement: a name tag that swings into a head,
	a buckle that dips into a paw, a wing that goes through a shoe. By eye one sees that only in the right second.

	How it works: every moving piece is carried from its rest place to each end of its movement (every mix of its moves that really happens, spinning is one whole round). Every corner of its surface leaves a line behind.
	Where such a line goes through the front of another surface, the piece has sunk in there. The other way round too: does something that stands still poke through the moving piece?
	Two kinds of places are told apart:
		FREE    at rest there is air between the two, and in the movement one goes into the other. Nearly always a mistake
		joint   the two are stuck into each other at rest as well (an arm in its shoulder). Normal, only worth a look when it is deep

	Run it in Edit mode with the tool execute_luau, in pieces of at most 45 seconds:
		local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/ItemSink.luau", true)
		shared.sink = require(m)(game.ServerStorage.MapBuilder)        or a loose copy of the MapBuilder with changed files
		task.spawn(function() shared.sinkReport = shared.sink({ "beanyprincess" }, false) end)      false = the real one, true = all four mistakes
	The report: item, moving piece, how deep it goes in (design units, 1 = one stud bump), how many corners, which shapes, the place and the end of the movement.
	Look at a picture before you change something: a lot of it happens where nobody can see it.
]]
return function(MapBuilder)
	local Items, Kit = require(MapBuilder.Collection), require(MapBuilder.Kit)
	local Motion = require(game:GetService("ReplicatedStorage").ItemMotion)
	local V = Vector3.new
	local cross, dot = vector.cross, vector.dot
	local floor, abs, min, max, ceil = math.floor, math.abs, math.min, math.max, math.ceil
	local CELL, STEP = 0.5, 0.3 -- size of a cell of the search grid, longest piece of way that is looked at in one go
	local DEEP, JOINT = 0.03, 0.2 -- less than this is not worth a line: free pieces, joints
	local TOPS = { [Motion.WAVES.sine] = { -1, 1 }, [Motion.WAVES.shake] = { -0.75, 0.92 } } -- all others: only 1
	local TIMES = 96

	-- the ends of a movement. Moves with the same time go together, so not every mix of their ends exists (a cap that lifts and tips). Moves with different times meet in every mix some day
	local function mixesOf(moves)
		local groups, at = {}, {}
		for i, m in moves do
			if not at[m.time] then at[m.time] = {}; table.insert(groups, at[m.time]) end
			table.insert(at[m.time], i)
		end
		local mixes = { {} }
		for _, g in groups do
			local list, seen = {}, {}
			for s = 0, TIMES - 1 do
				local now, top, name = {}, false, ""
				for _, i in g do
					local m = moves[i]
					local w = m.wave((s / TIMES + m.phase) % 1)
					now[i] = w
					for _, e in TOPS[m.wave] or { 1 } do if abs(w - e) < 0.012 then top = true end end
					name ..= floor(w * 12 + 0.5) .. " "
				end
				if top and not seen[name] then seen[name] = true; table.insert(list, now) end
			end
			local more = {}
			for _, was in mixes do for _, now in list do
				local t = table.clone(was)
				for i, w in now do t[i] = w end
				table.insert(more, t)
			end end
			mixes = more
		end
		return mixes
	end
	local function key(x, y, z) return (x + 512) * 1048576 + (y + 512) * 1024 + z + 512 end

	local function plainPart(p) -- a normal part as corners and triangles that look outwards
		local h, cf = p.Size / 2, p.CFrame
		local v, f = {}, {}
		local shape = p:IsA("Part") and p.Shape or p:IsA("WedgePart") and Enum.PartType.Wedge or Enum.PartType.Block
		local function tri(a, b, c)
			local n = (v[b] - v[a]):Cross(v[c] - v[a])
			if n:Dot((v[a] + v[b] + v[c]) / 3) < 0 then b, c = c, b end
			table.insert(f, { a, b, c })
		end
		if shape == Enum.PartType.Cylinder then
			local r, n = min(h.Y, h.Z), 20
			for i = 0, n - 1 do local a = 2 * math.pi * i / n; table.insert(v, V(-h.X, math.cos(a) * r, math.sin(a) * r)); table.insert(v, V(h.X, math.cos(a) * r, math.sin(a) * r)) end
			table.insert(v, V(-h.X, 0, 0)); table.insert(v, V(h.X, 0, 0))
			for i = 0, n - 1 do
				local a, b, c, d = i * 2 + 1, i * 2 + 2, (i + 1) % n * 2 + 1, (i + 1) % n * 2 + 2
				tri(a, b, d); tri(a, d, c); tri(n * 2 + 1, a, c); tri(n * 2 + 2, b, d)
			end
		elseif shape == Enum.PartType.Ball then
			local r = min(h.X, h.Y, h.Z)
			for i = 0, 8 do for k = 0, 15 do local a, b = math.pi * i / 8, 2 * math.pi * k / 16; table.insert(v, V(math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)) * r) end end
			for i = 0, 7 do for k = 0, 15 do
				local a, b, c, d = i * 16 + k + 1, i * 16 + (k + 1) % 16 + 1, (i + 1) * 16 + k + 1, (i + 1) * 16 + (k + 1) % 16 + 1
				tri(a, b, d); tri(a, d, c)
			end end
		elseif shape == Enum.PartType.Wedge then
			v = { V(-h.X, -h.Y, -h.Z), V(h.X, -h.Y, -h.Z), V(h.X, -h.Y, h.Z), V(-h.X, -h.Y, h.Z), V(-h.X, h.Y, h.Z), V(h.X, h.Y, h.Z) }
			for _, t in { { 1, 2, 3 }, { 1, 3, 4 }, { 4, 3, 6 }, { 4, 6, 5 }, { 1, 2, 6 }, { 1, 6, 5 }, { 1, 4, 5 }, { 2, 3, 6 } } do tri(t[1], t[2], t[3]) end
		else
			for i = 0, 7 do table.insert(v, V(i % 2 == 0 and -h.X or h.X, i // 2 % 2 == 0 and -h.Y or h.Y, i // 4 == 0 and -h.Z or h.Z)) end
			for _, q in { { 1, 2, 4, 3 }, { 5, 6, 8, 7 }, { 1, 2, 6, 5 }, { 3, 4, 8, 7 }, { 1, 3, 7, 5 }, { 2, 4, 8, 6 } } do tri(q[1], q[2], q[3]); tri(q[1], q[3], q[4]) end
		end
		for i, q in v do v[i] = cf * q end
		return v, f
	end

	-- the piece at one end of its movement, k = 0 .. 1 of the way
	local function offset(moves, values, k)
		local cf = CFrame.identity
		for i, m in moves do
			local w = values[i] * k
			if m.kind == "turn" then cf *= CFrame.fromAxisAngle(m.axis, m.by * w)
			else cf *= CFrame.new(m.axis * (m.by * w)) end
		end
		return cf
	end

	return function(ids, fake)
		local out = {}
		for _, id in ids do
			local t0 = os.clock()
			local rec = Items.recorder()
			local folder = Instance.new("Folder")
			Items.build(id, Kit.new("Measure", folder, CFrame.new()), CFrame.new(), 1, { still = true, record = rec, fake = fake and { count = true, color = true, label = true, seams = true } or nil })
			local corners, names, limbOf, glass = {}, {}, {}, {} -- one entry per part
			local A, B, C, N, P = {}, {}, {}, {}, {} -- one entry per triangle
			local grid = {}
			for i, r in rec.parts do
				local p, e = r.part, rec.at[r.part]
				local v, f = {}, nil
				if e then
					local d = e.data
					local scale = e.size / d.size
					for k, q in d.v do v[k] = e.cf * ((q - d.mid) * scale) end
					f = d.f
				else v, f = plainPart(p) end
				corners[i], limbOf[i], glass[i] = v, r.limb or 0, p.Transparency >= 0.4
				names[i] = string.gsub(e and e.name or p.Name, "%d+$", "")
				local used = {}
				for _, t in f do
					local a, b, c = v[t[1]], v[t[2]], v[t[3]]
					local n = cross(b - a, c - a)
					local l = vector.magnitude(n)
					if l > 5e-5 then -- smaller ones are the two specks that hold the box of a studded cell open (G.cells)
						n /= l
						used[t[1]], used[t[2]], used[t[3]] = true, true, true
						local k = #A + 1
						A[k], B[k], C[k], N[k], P[k] = a, b, c, n, i
						local lo, hi = vector.min(a, b, c) / CELL, vector.max(a, b, c) / CELL
						for x = floor(lo.x), floor(hi.x) do for y = floor(lo.y), floor(hi.y) do for z = floor(lo.z), floor(hi.z) do
							local m = V((x + 0.5) * CELL, (y + 0.5) * CELL, (z + 0.5) * CELL)
							if abs(dot(n, m - a)) <= CELL * 0.87 then
								local q = key(x, y, z)
								local list = grid[q]
								if list then list[#list + 1] = k else grid[q] = { k } end
							end
						end end end
					end
				end
				local real = {}
				for k in used do table.insert(real, v[k]) end
				corners[i] = real
				if i % 12 == 0 then task.wait() end
			end
			folder:Destroy()

			-- does the way from p to q go through a triangle? mine: the parts that count. Gives the triangle, or nil. front = only from the front to the back
			local function hit(p, q, mine, want, front)
				local d = q - p
				local lo, hi = vector.min(p, q) / CELL, vector.max(p, q) / CELL
				for x = floor(lo.x), floor(hi.x) do for y = floor(lo.y), floor(hi.y) do for z = floor(lo.z), floor(hi.z) do
					local list = grid[key(x, y, z)]
					if list then
						for _, k in list do
							if (mine[P[k]] == true) == want then
								local n = N[k]
								local dn = dot(n, d)
								if dn < 0 or not front and dn > 0 then
									local a = A[k]
									local t = dot(n, a - p) / dn
									if t >= 0 and t <= 1 then
										local s = p + d * t
										if dot(cross(B[k] - a, s - a), n) >= 0 and dot(cross(C[k] - B[k], s - B[k]), n) >= 0 and dot(cross(a - C[k], s - C[k]), n) >= 0 then return k end
									end
								end
							end
						end
					end
				end end end
				return nil
			end

			local lines, limbs = {}, 0
			for li, L in rec.limbs do
				local moves, round = {}, false
				for _, m in L.idle and Motion.parse(L.idle) or {} do
					if m.kind == "turn" or m.kind == "slide" then table.insert(moves, m)
					elseif m.kind == "spin" or m.kind == "tick" then moves, round = { { kind = "turn", axis = m.axis, by = 2 * math.pi } }, true; break end -- one whole round
				end
				if #moves == 0 then continue end
				limbs += 1
				local mine = {} -- the parts of this piece, and of the pieces that hang on it
				for i, l in limbOf do
					while l and l ~= 0 do
						if l == li then mine[i] = true; break end
						l = rec.limbs[l].up
					end
				end
				local mixes = round and { { 1 } } or mixesOf(moves)
				local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
				for i in mine do for _, p in corners[i] do lo, hi = lo:Min(p), hi:Max(p) end end
				local found = {}
				for _, mix in mixes do

					-- how far does the piece go? That gives the number of steps
					local far, joint = 0, L.joint
					local full = joint * offset(moves, mix, 1) * joint:Inverse()
					for x = 0, 1 do for y = 0, 1 do for z = 0, 1 do
						local p = V(x == 0 and lo.X or hi.X, y == 0 and lo.Y or hi.Y, z == 0 and lo.Z or hi.Z)
						far = max(far, (full * p - p).Magnitude)
					end end end

					if round then -- the way of the outermost corner
						local c, out = joint.Position, joint:VectorToWorldSpace(moves[1].axis)
						for i in mine do for _, p in corners[i] do local d = p - c; far = max(far, (d - out * d:Dot(out)).Magnitude) end end
						far *= 2 * math.pi
					end
					local steps = round and min(ceil(far / STEP), 160) or min(max(ceil(far / STEP), 1), 24)
					local there, back = {}, {}
					for s = 1, steps do there[s] = joint * offset(moves, mix, s / steps) * joint:Inverse(); back[s] = there[s]:Inverse() end
					local function walk(list, poses, want, i)
						for nr, p0 in list do
							local p = p0
							local last = poses[steps] * p0
							if vector.magnitude(last - p0) < 0.02 and not round then continue end
							for s = 1, steps do
								local q = poses[s] * p0
								local k = hit(p, q, mine, want, true)
								if k then
									local deep = 0 -- how far behind this surface does the corner end up?
									for w = s, round and min(s + 2, steps) or steps do deep = max(deep, dot(N[k], A[k] - poses[w] * p0)) end
									local a, b = i, P[k]
									if want then a, b = b, a end -- a = moving part, b = the other one
									local name = names[a] .. " into " .. names[b]
									local f = found[name]
									if not f then f = { n = 0, deep = 0, a = {}, b = {}, spots = {} }; found[name] = f end
									f.n += 1; f.a[a] = true; f.b[b] = true
									if deep > f.deep then f.deep, f.where, f.mix, f.glass = deep, want and p0 or last, mix, glass[b] or glass[a] end
									if #f.spots < 60 then table.insert(f.spots, p0) end
									break
								end
								p = q
							end
							if nr % 4000 == 0 then task.wait() end
						end
					end
					for i in mine do walk(corners[i], there, false, i) end
					local room = round and V(0.3, 0.3, 0.3) + (hi - lo) or V(far, far, far)
					local lo2, hi2 = lo - room, hi + room
					for i, list in corners do
						if not mine[i] then
							local near = {}
							for _, p in list do if p.X > lo2.X and p.Y > lo2.Y and p.Z > lo2.Z and p.X < hi2.X and p.Y < hi2.Y and p.Z < hi2.Z then near[#near + 1] = p end end
							if #near > 0 then walk(near, back, true, i) end
						end
					end
					task.wait()
				end
				for name, f in found do
					if f.deep < DEEP then continue end
					-- are the two stuck into each other at rest, close to this place?
					local stuck = false
					for pass = 1, 2 do
						local from, to = pass == 1 and f.a or f.b, pass == 1 and f.b or f.a
						for k = 1, #A do
							if stuck then break end
							if from[P[k]] then
								local mid = (A[k] + B[k] + C[k]) / 3
								local close = false
								for _, s in f.spots do if vector.magnitude(mid - s) < 0.8 then close = true; break end end
								if close and (hit(A[k], B[k], to, true, false) or hit(B[k], C[k], to, true, false) or hit(C[k], A[k], to, true, false)) then stuck = true end
							end
						end
					end
					if stuck and (f.deep < JOINT or round) then continue end
					local mix = {}
					for i, w in f.mix do mix[i] = string.format("%.2g", w) end
					table.insert(lines, { stuck = stuck, deep = f.deep, text = string.format("   %s %.2f deep, %s: %s, %d corners at (%.1f, %.1f, %.1f), end %s of '%s'%s", stuck and "joint" or "FREE ", f.deep, L.name, name, f.n, f.where.X, f.where.Y, f.where.Z, table.concat(mix, "/"), L.idle, f.glass and " (glass)" or "") })
				end
				task.wait()
			end
			table.sort(lines, function(a, b) if a.stuck ~= b.stuck then return b.stuck end return a.deep > b.deep end)
			local free, text = 0, {}
			for i, l in lines do if not l.stuck then free += 1 end; text[i] = l.text end
			table.insert(out, string.format("%s%s: %d free, %d joints, %d moving pieces, %d triangles, %.1f s%s", id, fake and " (fake)" or "", free, #lines - free, limbs, #A, os.clock() - t0, #text > 0 and "\n" .. table.concat(text, "\n") or ""))
			shared.sinkProgress = table.concat(out, "\n")
			task.wait()
		end
		return table.concat(out, "\n")
	end
end
