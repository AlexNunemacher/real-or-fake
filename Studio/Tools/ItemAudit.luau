--!native
--!optimize 2
--[[
	REAL OR FAKE - measures how well an item is covered with studs. ItemLab.luau runs it for every item it builds.

		require(lab.ItemAudit)(lab)("bleepo")                  -> text, numbers     lab = folder with the scripts of the kit (shared.rofLabs["<key>"])
		require(lab.ItemAudit)(lab)("bleepo", { low = true })  the light copy instead of the big one
		o.all = true    also looks for one name that stands for two drawings (draws every version once more)

	STUDS    how much of what one can see carries studs, and the largest parts without: name [material] share. Flat, Glossy, Neon and see-through ones are plain on purpose
	DOUBLE   two faces in one plane on top of each other. They flicker, and their studs run through each other. Move one by 0.05 or more, or take the hidden one away
	BAD      studs that are pulled long, pressed together or much too big or small
	CUT      studs that an edge cuts through. Under 15 % looks clean. More: draw the part in simpler pieces, each one with room for whole studs
	CLASH    one name for two drawings: the fake would look like the real one
	PAPER    a finished piece without any thickness. Roblox makes nothing out of it, so it cannot be seen
]]
local abs, floor, max, min, sqrt = math.abs, math.floor, math.max, math.min, math.sqrt
local CELLS = 4
local function share(x) return string.format("%.0f %%", x * 100) end
local function clip(poly, ax, ay, bx, by) -- keeps what lies to the left of the line a -> b
	local out, n = {}, #poly
	for i = 1, n, 2 do
		local x, y = poly[i], poly[i + 1]
		local j = i + 2 > n and 1 or i + 2
		local x2, y2 = poly[j], poly[j + 1]
		local d, d2 = (bx - ax) * (y - ay) - (by - ay) * (x - ax), (bx - ax) * (y2 - ay) - (by - ay) * (x2 - ax)
		if d >= 0 then table.insert(out, x); table.insert(out, y) end
		if (d > 0 and d2 < 0) or (d < 0 and d2 > 0) then local t = d / (d - d2); table.insert(out, x + (x2 - x) * t); table.insert(out, y + (y2 - y) * t) end
	end
	return out
end
local function size(poly) local s = 0; for i = 1, #poly, 2 do local j = i + 2 > #poly and 1 or i + 2; s += poly[i] * poly[j + 1] - poly[j] * poly[i + 1] end return s / 2 end

return function(lab)
	local Items, Bake, Studs, Shapes, Kit = require(lab.ItemKit), require(lab.Bake), require(lab.Studs), require(lab.Shapes), require(lab.Kit)
	Bake.trace = true
	local whole, cut = 0, 0
	local function count(list) -- places in the picture of one field. Looks at 16 points on the top of every stud
		local cells = {}
		for _, uv in list do
			local ax, ay, bx, by, cx, cy = uv[1].X * CELLS, uv[1].Y * CELLS, uv[2].X * CELLS, uv[2].Y * CELLS, uv[3].X * CELLS, uv[3].Y * CELLS
			local d = (bx - ax) * (cy - ay) - (by - ay) * (cx - ax)
			if abs(d) < 1e-9 then continue end
			for i = floor(min(ax, bx, cx) * 8), floor(max(ax, bx, cx) * 8) do for j = floor(min(ay, by, cy) * 8), floor(max(ay, by, cy) * 8) do
				local x, y = (i + 0.5) / 8, (j + 0.5) / 8
				local fx, fy = x % 1 - 0.5, y % 1 - 0.5
				if fx * fx + fy * fy < 0.085 then
					local s, t = ((bx - x) * (cy - y) - (by - y) * (cx - x)) / d, ((cx - x) * (ay - y) - (cy - y) * (ax - x)) / d
					if s >= -1e-6 and t >= -1e-6 and s + t <= 1 + 1e-6 then
						local n = floor(x) * 100003 + floor(y)
						cells[n] = cells[n] or {}
						cells[n][i * 100003 + j] = true
					end
				end
			end end
		end
		for _, c in cells do
			local n = 0
			for _ in c do n += 1 end
			if n >= 15 then whole += 1 elseif n > 1 then cut += 1 end
		end
	end
	return function(id, o)
		o = o or {}
		local out, sum = {}, { double = 0, bad = 0, plain = 0, area = 0, clash = 0 }
		local bump = Bake.bump(id)
		Bake.release(id) -- otherwise the finished copy from before comes back and nobody counts its studs. (Of the big copy real and fake are one, so only the real one gets a line CUT)
		for _, version in { "real", "fake" } do
			local r, T
			whole, cut, Studs.watch = 0, 0, count
			if o.low then r = Bake.recipe(id, version == "fake" and { color = true } or nil, true)
			else r = Bake.big(id, true); T = version == "real" and 1 or 2 ^ (2 ^ #r.kinds - 1) end
			Studs.watch = nil
			local at = { [0] = CFrame.new() }
			for i, l in r.limbs do at[i] = at[l.up] * l.rel end
			-- all faces that this version shows
			local tris = {}
			for _, b in r.pieces do
				if T and not bit32.btest(b.T, T) then continue end
				local cf, p = at[b.limb], {}
				for i, v in b.v do p[i] = cf * v end
				for i, t in b.f do
					local a, q, d = p[t[1]], p[t[2]], p[t[3]]
					local n = (q - a):Cross(d - a)
					local m = n.Magnitude
					if m > 1e-7 then
						local u = b.u and b.u[i]
						table.insert(tris, { a, q, d, n = n / m, area = m / 2, s = b.s[i], u = u, studs = u ~= nil and u ~= Studs.PLAIN, clear = b.t, neon = b.mat == "Neon", c = b.c and b.c[i] or b.color or Color3.new(1, 1, 1), piece = b })
					end
				end
			end
			local head = version .. (o.low and " (light)" or "")
			for _, b in r.pieces do
				local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
				for _, p in b.v do lo, hi = lo:Min(p), hi:Max(p) end
				local s = hi - lo
				if #b.v > 0 and min(s.X, s.Y, s.Z) < 0.002 then sum.paper = (sum.paper or 0) + 1; table.insert(out, "  " .. head .. ": PAPER, nothing will be seen of " .. tostring(b.name)) end
			end
			---- how much carries studs
			local all, with, plain, bad = 0, 0, {}, {}
			for _, t in tris do
				local q = t.s
				local name = (q.name or q.class .. (q.shape and q.shape ~= Enum.PartType.Block and "/" .. q.shape.Name or "")) .. " [" .. q.mat .. (t.clear and ", see-through" or "") .. "]"
				t.name = name
				all += t.area
				if t.studs then
					with += t.area
					-- how long is one stud on the surface, both ways?
					local u1, v1, u2, v2 = (t.u[2].X - t.u[1].X) * CELLS, (t.u[2].Y - t.u[1].Y) * CELLS, (t.u[3].X - t.u[1].X) * CELLS, (t.u[3].Y - t.u[1].Y) * CELLS
					local det = u1 * v2 - u2 * v1
					local e1, e2 = t[2] - t[1], t[3] - t[1]
					local x, y = 0, 0
					if abs(det) > 1e-9 then x, y = ((e1 * v2 - e2 * v1) / det).Magnitude, ((e2 * u1 - e1 * u2) / det).Magnitude end
					local wrong = x == 0 or max(x, y) / max(min(x, y), 1e-6) > 1.9 or max(x, y) > 1.7 * bump or min(x, y) < 0.3 * bump
					if wrong then bad[name] = (bad[name] or 0) + t.area end
				else plain[name] = (plain[name] or 0) + t.area end
			end
			local function list(map, least, most)
				local rows, s = {}, 0
				for name, a in map do s += a; table.insert(rows, { name, a / all }) end
				table.sort(rows, function(a, b) return a[2] > b[2] end)
				local words = {}
				for i, w in rows do if i <= most and w[2] >= least then table.insert(words, w[1] .. " " .. string.format("%.1f %%", w[2] * 100)) end end
				return s / all, table.concat(words, ", ")
			end
			local p, names = list(plain, 0.012, 10)
			table.insert(out, string.format("  %s: STUDS on %s of the surface. Plain: %s", head, share(1 - p), names))
			local w, where = list(bad, 0.004, 8)
			if w > 0.004 then table.insert(out, string.format("  %s: BAD studs on %s: %s", head, share(w), where)) end
			if whole + cut > 0 then table.insert(out, string.format("  %s: CUT %s of %d studs", head, share(cut / (whole + cut)), whole + cut)) end
			if version == "real" then sum.plain, sum.area, sum.cut = p, all, cut / max(whole + cut, 1) end
			sum.bad = max(sum.bad, w)
			---- two faces in one plane
			local planes = {}
			for i, t in tris do
				if not t.clear and t.area > 0.004 then
					local d = t.n:Dot(t[1])
					local n = t.n
					local key = string.format("%d,%d,%d,", floor(n.X * 50 + 0.5), floor(n.Y * 50 + 0.5), floor(n.Z * 50 + 0.5))
					t.d = d
					local k = floor(d / 0.06)
					for _, bin in { k, d / 0.06 - k < 0.5 and k - 1 or k + 1 } do
						local g = planes[key .. bin]; if not g then g = { bin = bin }; planes[key .. bin] = g end
						table.insert(g, t)
					end
				end
				if i % 6000 == 0 then task.wait() end
			end
			local found, work = {}, 0
			for _, g in planes do
				if #g < 2 then continue end
				local n = g[1].n
				local A = (abs(n.X) > 0.7 and Vector3.zAxis or Vector3.xAxis)
				A = (A - n * n:Dot(A)).Unit
				local B = n:Cross(A)
				local rows = {}
				for _, t in ipairs(g) do
					local x1, y1, x2, y2, x3, y3 = t[1]:Dot(A), t[1]:Dot(B), t[2]:Dot(A), t[2]:Dot(B), t[3]:Dot(A), t[3]:Dot(B)
					table.insert(rows, { t = t, p = { x1, y1, x2, y2, x3, y3 }, x0 = min(x1, x2, x3), x1 = max(x1, x2, x3), y0 = min(y1, y2, y3), y1 = max(y1, y2, y3) })
				end
				table.sort(rows, function(a, b) return a.x0 < b.x0 end)
				for i, a in rows do
					for j = i + 1, #rows do
						local b = rows[j]
						if b.x0 >= a.x1 - 0.01 then break end
						if b.y0 >= a.y1 - 0.01 or b.y1 <= a.y0 + 0.01 then continue end
						local s, t = a.t, b.t
						if floor(max(s.d, t.d) / 0.06) ~= g.bin and floor(min(s.d, t.d) / 0.06) ~= g.bin or floor(min(s.d, t.d) / 0.06) ~= g.bin then continue end -- counted in the other group
						if abs(s.d - t.d) > 0.03 or s.n:Dot(t.n) < 0.9995 then continue end
						if s.c == t.c and not s.studs and not t.studs then continue end -- one even color, nobody sees it
						if s.studs and t.studs and s.s == t.s then continue end
						work += 1
						if work % 20000 == 0 then task.wait() end
						local q = clip(a.p, b.p[1], b.p[2], b.p[3], b.p[4])
						if #q >= 6 then q = clip(q, b.p[3], b.p[4], b.p[5], b.p[6]) end
						if #q >= 6 then q = clip(q, b.p[5], b.p[6], b.p[1], b.p[2]) end
						local area = #q >= 6 and size(q) or 0
						if area > 0.002 then -- how far are they from each other in the middle of what they share? Two round faces are not quite parallel
							local x, y = 0, 0
							for k = 1, #q, 2 do x += q[k] / (#q / 2); y += q[k + 1] / (#q / 2) end
							local at = A * x + B * y
							if abs((s.d - s.n:Dot(at)) / s.n:Dot(n) - (t.d - t.n:Dot(at)) / t.n:Dot(n)) > 0.012 then area = 0 end
						end
						if area > 0.002 then
							local name = s.name < t.name and s.name .. " / " .. t.name or t.name .. " / " .. s.name
							local e = found[name] or { area = 0, best = 0 }
							found[name] = e
							e.area += area
							if area > e.best then e.best = area; local x, y = 0, 0; for k = 1, #q, 2 do x += q[k] / (#q / 2); y += q[k + 1] / (#q / 2) end; e.at = A * x + B * y + n * s.d; e.n = n end
						end
					end
				end
			end
			local rows, total = {}, 0
			for name, e in found do if e.area > 0.06 then table.insert(rows, { name, e }); total += e.area end end
			table.sort(rows, function(a, b) return a[2].area > b[2].area end)
			sum.double = max(sum.double, total)
			if #rows > 0 then
				local words = {}
				for i, w in rows do if i <= 8 then local e = w[2]; table.insert(words, string.format("%s: %.2f around (%.1f, %.1f, %.1f) looking to (%.1f, %.1f, %.1f)", w[1], e.area, e.at.X, e.at.Y, e.at.Z, e.n.X, e.n.Y, e.n.Z)) end end
				table.insert(out, string.format("  %s: DOUBLE faces, %d pairs, %.1f square units: %s", head, #rows, total, table.concat(words, " | ")))
			end
			task.wait()
		end
		---- does every name stand for one drawing?
		if o.all then
			local first, clash, f = {}, {}, Instance.new("Folder")
			local function look(mask)
				Items.forget()
				local fake = {}
				for i, kind in Bake.KINDS do if bit32.btest(mask, 2 ^ (i - 1)) then fake[kind] = true end end
				local rec = Items.recorder()
				local inner = rec.shape
				function rec.shape(name, make, crease)
					local d = inner(name, make, crease)
					local h = Shapes.hash(d)
					if not first[name] then first[name] = h elseif first[name] ~= h then clash[name] = true end
					return d
				end
				Items.build(id, Kit.new("Audit", f, CFrame.new()), CFrame.new(), 1, { still = true, record = rec, fake = fake })
				f:ClearAllChildren()
				task.wait()
			end
			for _, mask in { 0, 1, 2, 4, 8, 15 } do look(mask) end
			f:Destroy()
			Items.forget()
			for name in clash do sum.clash += 1; table.insert(out, "  CLASH: the name " .. name .. " stands for two different drawings (real and fake need two names)") end
		end
		return table.concat(out, "\n"), sum
	end
end
