--[[
	REAL OR FAKE - finds tiny cracks and crumbs in the collectibles.
	Cracks: places where one can look right through a model and sees the shelf behind it.
	Crumbs: a few squares of another color in the middle of a surface, nearly as high as the surface: something from inside pokes through the paint by a hair.
	The skins are hollow and only visible from outside, so a gap as thin as a hair shows up as a bright dot. By eye one finds them only by luck.

	How it works: every item is drawn from 10 sides into a grid of small squares (0.04 design units), only with the triangles that look at the viewer.
	A spot of a few empty squares with the model all around it is a hole. When everything around it is equally deep, it lies in the middle of a smooth surface: a crack.
	Otherwise it is a gap between two things (spokes, chains, laces, handles), these are only counted. Cracks close to each other are counted as one place.

	Run it in Edit mode with the tool execute_luau, in pieces of at most 45 seconds:
		local m = Instance.new("ModuleScript"); m.Source = game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/ItemHoles.luau", true)
		shared.holes = require(m)(game.ServerStorage.MapBuilder)        or a loose copy of the MapBuilder with changed files
		task.spawn(function() shared.holeReport = shared.holes({ "velocari250" }, false) end)      false = the real one, true = all four mistakes
	The report: item, how many empty squares, the place in design units (x right, y up, z to the front), the shapes around it and the views that show it.
	Look at a picture before you change something.
]]
return function(MapBuilder)
	local Items, Kit = require(MapBuilder.Collection), require(MapBuilder.Kit)
	local V = Vector3.new
	local CELL, MOST, SMOOTH, CRUMB = 0.04, 9, 0.25, 8 -- size of a square, biggest hole that counts, how different the depth around a crack may be, biggest crumb
	local VIEWS = { { "front", 0, 12 }, { "front left", -40, 16 }, { "front right", 40, 16 }, { "left", -90, 10 }, { "right", 90, 10 }, { "back left", -140, 16 }, { "back right", 140, 16 }, { "back", 180, 12 }, { "above front", 20, 52 }, { "above back", 200, 52 } }

	local function plainPart(p) -- a normal part as triangles
		local h, list = p.Size / 2, {}
		local cf = p.CFrame
		local function quad(a, b, c, d) table.insert(list, { cf * a, cf * b, cf * c }); table.insert(list, { cf * a, cf * c, cf * d }) end
		local shape = p:IsA("Part") and p.Shape or p:IsA("WedgePart") and Enum.PartType.Wedge or Enum.PartType.Block
		if shape == Enum.PartType.Cylinder then
			local r, n = math.min(h.Y, h.Z), 20
			for i = 1, n do
				local a, b = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
				local y1, z1, y2, z2 = math.cos(a) * r, math.sin(a) * r, math.cos(b) * r, math.sin(b) * r
				quad(V(-h.X, y1, z1), V(h.X, y1, z1), V(h.X, y2, z2), V(-h.X, y2, z2))
				table.insert(list, { cf * V(h.X, 0, 0), cf * V(h.X, y1, z1), cf * V(h.X, y2, z2) }); table.insert(list, { cf * V(-h.X, 0, 0), cf * V(-h.X, y1, z1), cf * V(-h.X, y2, z2) })
			end
		elseif shape == Enum.PartType.Ball then
			local r = math.min(h.X, h.Y, h.Z)
			local function at(i, k) local a, b = math.pi * i / 8, 2 * math.pi * k / 16; return V(math.sin(a) * math.cos(b), math.cos(a), math.sin(a) * math.sin(b)) * r end
			for i = 0, 7 do for k = 0, 15 do quad(at(i, k), at(i + 1, k), at(i + 1, k + 1), at(i, k + 1)) end end
		elseif shape == Enum.PartType.Wedge then
			local a, b, c, d, e, f = V(-h.X, -h.Y, -h.Z), V(h.X, -h.Y, -h.Z), V(h.X, -h.Y, h.Z), V(-h.X, -h.Y, h.Z), V(-h.X, h.Y, h.Z), V(h.X, h.Y, h.Z)
			quad(a, b, c, d); quad(d, c, f, e); quad(a, b, f, e)
			table.insert(list, { cf * a, cf * d, cf * e }); table.insert(list, { cf * b, cf * c, cf * f })
		else
			for _, q in { { V(1, 0, 0), V(0, 1, 0), V(0, 0, 1) }, { V(0, 1, 0), V(0, 0, 1), V(1, 0, 0) }, { V(0, 0, 1), V(1, 0, 0), V(0, 1, 0) } } do for _, k in { 1, -1 } do
				quad((q[1] * k - q[2] - q[3]) * h, (q[1] * k + q[2] - q[3]) * h, (q[1] * k + q[2] + q[3]) * h, (q[1] * k - q[2] + q[3]) * h)
			end end
		end
		return list
	end

	return function(ids, fake)
		local out = {}
		for _, id in ids do
			local t0 = os.clock()
			local rec = Items.recorder()
			local f = Instance.new("Folder")
			Items.build(id, Kit.new("Measure", f, CFrame.new()), CFrame.new(), 1, { still = true, record = rec, fake = fake and { count = true, color = true, label = true, seams = true } or nil })
			-- all triangles, x y z behind each other. Drawn shapes only show their front, normal parts are closed anyway
			local P, open, name, paint = {}, {}, {}, {}
			for _, r in rec.parts do
				local p = r.part
				if p.Transparency < 0.4 then
					local e = rec.at[p]
					if e then
						local d = e.data
						local scale, W = e.size / d.size, {}
						for i, v in d.v do W[i] = e.cf * ((v - d.mid) * scale) end
						local own = e.name or p.Name
						for i, t in d.f do
							table.insert(P, W[t[1]]); table.insert(P, W[t[2]]); table.insert(P, W[t[3]]); table.insert(open, true); table.insert(name, own)
							local col = d.c and d.c[i]
							if typeof(col) == "Color3" then col = Color3.new(col.R * p.Color.R, col.G * p.Color.G, col.B * p.Color.B) else col = p.Color end
							table.insert(paint, math.floor(col.R * 255 + 0.5) * 65536 + math.floor(col.G * 255 + 0.5) * 256 + math.floor(col.B * 255 + 0.5))
						end
					else
						for _, t in plainPart(p) do table.insert(P, t[1]); table.insert(P, t[2]); table.insert(P, t[3]); table.insert(open, false); table.insert(name, p.Name); table.insert(paint, math.floor(p.Color.R * 255 + 0.5) * 65536 + math.floor(p.Color.G * 255 + 0.5) * 256 + math.floor(p.Color.B * 255 + 0.5)) end
					end
				end
			end
			f:Destroy()
			local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
			for _, p in P do lo, hi = lo:Min(p), hi:Max(p) end
			local mid, R = (lo + hi) / 2, (hi - lo).Magnitude / 2 + CELL * 4
			local found, gaps, crumbs = {}, 0, {}
			local function unlike(a, b) -- are two colors clearly different?
				if a == b then return false end
				local d = math.abs(a // 65536 - b // 65536) + math.abs(a // 256 % 256 - b // 256 % 256) + math.abs(a % 256 - b % 256)
				return d > 90
			end
			for _, view in VIEWS do
				local a, b = math.rad(view[2]), math.rad(view[3])
				local out3 = V(math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b)) -- from the model to the viewer
				local right = V(math.cos(a), 0, -math.sin(a))
				local up = out3:Cross(right)
				local N = math.ceil(2 * R / CELL)
				local seen, depth, whose = buffer.create(N * N), buffer.create(N * N * 4), buffer.create(N * N * 4)
				buffer.fill(depth, 0, 0)
				local x0, y0 = right:Dot(mid) - R, up:Dot(mid) - R
				for i = 1, #open do
					local A, B, C = P[i * 3 - 2], P[i * 3 - 1], P[i * 3]
					if not open[i] or (B - A):Cross(C - A):Dot(out3) > 0 then
						local ax, ay, bx, by, cx, cy = (A:Dot(right) - x0) / CELL, (A:Dot(up) - y0) / CELL, (B:Dot(right) - x0) / CELL, (B:Dot(up) - y0) / CELL, (C:Dot(right) - x0) / CELL, (C:Dot(up) - y0) / CELL
						local da, db, dc = A:Dot(out3), B:Dot(out3), C:Dot(out3)
						local area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
						local Ax, Ay, d0, dx, dy = ax, ay, da, 0, 0
						if math.abs(area) > 1e-9 then dx, dy = ((db - da) * (cy - ay) - (dc - da) * (by - ay)) / area, ((dc - da) * (bx - ax) - (db - da) * (cx - ax)) / area end
						if ay > by then ax, ay, bx, by = bx, by, ax, ay end
						if by > cy then bx, by, cx, cy = cx, cy, bx, by end
						if ay > by then ax, ay, bx, by = bx, by, ax, ay end
						for y = math.ceil(ay - 0.5), math.floor(cy - 0.5) do -- middle of the square = y + 0.5
							local yy = y + 0.5
							local x1 = cy > ay and ax + (cx - ax) * (yy - ay) / (cy - ay) or ax
							local x2 = yy < by and (by > ay and ax + (bx - ax) * (yy - ay) / (by - ay) or bx) or (cy > by and bx + (cx - bx) * (yy - by) / (cy - by) or bx)
							if x1 > x2 then x1, x2 = x2, x1 end
							local s, e = math.ceil(x1 - 0.5 - 1e-4), math.floor(x2 - 0.5 + 1e-4)
							if e >= s then
								buffer.fill(seen, y * N + s, 1, e - s + 1)
								-- how near to the viewer is the surface here? Written as plane: d = d0 + dx * x + dy * y
								local base = 1000 + d0 + dy * (yy - Ay)
								for x = s, e do
									local at = (y * N + x) * 4
									local d = base + dx * (x + 0.5 - Ax)
									if d > buffer.readf32(depth, at) then buffer.writef32(depth, at, d); buffer.writeu32(whose, at, i) end
								end
							end
						end
					end
					if i % 20000 == 0 then task.wait() end
				end
				-- small empty spots. 0 = empty, 1 = model, 2 = outside or a big opening, 3 = looked at
				for y = 1, N - 2 do
					local row = y * N
					for x = 1, N - 2 do
						local at = row + x
						if buffer.readu8(seen, at) == 0 then
							if buffer.readu8(seen, at - 1) == 2 or buffer.readu8(seen, at - N) == 2 or x == 1 or y == 1 then buffer.writeu8(seen, at, 2) else
								local spot, big = { at }, false
								buffer.writeu8(seen, at, 3)
								local k = 1
								while k <= #spot and not big do
									for _, d in { 1, -1, N, -N, N + 1, N - 1, 1 - N, -N - 1 } do
										local q = buffer.readu8(seen, spot[k] + d)
										if q == 2 then big = true elseif q == 0 then
											buffer.writeu8(seen, spot[k] + d, 3); table.insert(spot, spot[k] + d)
											if #spot > MOST then big = true end
										end
									end
									k += 1
								end
								if big then for _, q in spot do buffer.writeu8(seen, q, 2) end else
									-- the squares around the spot: how deep are they, and which shapes are they?
									local near, far, who, sum, count = 1e9, -1e9, {}, 0, 0
									for _, q in spot do for _, d in { 1, -1, N, -N, N + 1, N - 1, 1 - N, -N - 1 } do
										if buffer.readu8(seen, q + d) == 1 then
											local z = buffer.readf32(depth, (q + d) * 4) - 1000
											near, far, sum, count = math.min(near, z), math.max(far, z), sum + z, count + 1
											who[string.gsub(name[buffer.readu32(whose, (q + d) * 4)] or "?", "%d+$", "")] = true
										end
									end end
									if far - near < SMOOTH then table.insert(found, { n = #spot, view = view[1], who = who, where = right * (x0 + (x + 0.5) * CELL) + up * (y0 + (y + 0.5) * CELL) + out3 * (sum / count) }) else gaps += 1 end
								end
							end
						end
					end
					if y % 400 == 0 then task.wait() end
				end
				-- crumbs: a short run of another color, the same color left and right of it
				local tested = {}
				for y = 1, N - 2 do
					local x, before = 1, nil
					while x < N - 1 do
						local at = y * N + x
						if buffer.readu8(seen, at) ~= 1 then before = nil; x += 1; continue end
						local own = paint[buffer.readu32(whose, at * 4)]
						local e = x
						while e < N - 1 and buffer.readu8(seen, y * N + e) == 1 and paint[buffer.readu32(whose, (y * N + e) * 4)] == own do e += 1 end
						if before and e - x <= CRUMB and not tested[at] and unlike(own, before) and buffer.readu8(seen, y * N + e) == 1 and paint[buffer.readu32(whose, (y * N + e) * 4)] == before then
							local spot, k, big, around, high = { at }, 1, false, 0, 0
							local has = { [at] = true }
							while k <= #spot and not big do
								for _, d in { 1, -1, N, -N, N + 1, N - 1, 1 - N, -N - 1 } do
									local q = spot[k] + d
									if not has[q] then
										if buffer.readu8(seen, q) ~= 1 then big = true; break end
										local col = paint[buffer.readu32(whose, q * 4)]
										if col == own then has[q] = true; table.insert(spot, q); if #spot > CRUMB then big = true; break end
										elseif unlike(col, before) then big = true; break
										else around += 1; high = math.max(high, math.abs(buffer.readf32(depth, spot[k] * 4) - buffer.readf32(depth, q * 4))) end
									end
								end
								k += 1
							end
							for _, q in spot do tested[q] = true end
							if not big and high < 0.1 then
								local z = buffer.readf32(depth, at * 4) - 1000
								table.insert(crumbs, { n = #spot, view = view[1], who = { [name[buffer.readu32(whose, at * 4)] .. " in " .. name[buffer.readu32(whose, (at - 1) * 4)]] = true }, where = right * (x0 + (x + 0.5) * CELL) + up * (y0 + (y + 0.5) * CELL) + out3 * z })
							end
						end
						before = own
						x = e
					end
					if y % 300 == 0 then task.wait() end
				end
			end
			local lines = {}
			local function sum(list, word)
			local places = {}
			for _, h in list do
				local same
				for _, q in places do if (q.where - h.where).Magnitude < 0.7 then same = q; break end end
				if same then same.n += h.n; same.spots += 1; same.views[h.view] = true; for w in h.who do same.who[w] = true end
				else table.insert(places, { where = h.where, n = h.n, spots = 1, views = { [h.view] = true }, who = h.who }) end
			end
			table.sort(places, function(p, q) return p.n > q.n end)
			for i, q in places do
				if i > 10 then table.insert(lines, string.format("   ... and %d more places", #places - 10)); break end
				local names, who = {}, {}
				for v in q.views do table.insert(names, v) end
				for v in q.who do table.insert(who, v) end
				table.sort(names); table.sort(who)
				table.insert(lines, string.format("   %s: %d squares in %d spots at (%.2f, %.2f, %.2f) in %s, seen from: %s", word, q.n, q.spots, q.where.X, q.where.Y, q.where.Z, table.concat(who, " + "), table.concat(names, ", ")))
			end
			return #places
			end
			local cracks, bits = sum(found, "crack"), sum(crumbs, "crumb")
			table.insert(out, string.format("%s%s: %d cracks, %d crumbs (and %d gaps between two things), %d triangles, %.1f s%s", id, fake and " (fake)" or "", cracks, bits, gaps, #open, os.clock() - t0, #lines > 0 and "\n" .. table.concat(lines, "\n") or ""))
			shared.holeProgress = table.concat(out, "\n")
			task.wait()
		end
		return table.concat(out, "\n")
	end
end
