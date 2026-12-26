--!native
--!optimize 2
--[[
	REAL OR FAKE - lays the studs of the market on the light copies of the collectibles (Bake.luau).
	A material starts its pattern at the middle of a part and runs straight through it, so on a melted shape it cuts through the studs at every edge.
	Here every surface gets its own piece of the stud picture (Art/Stud Textures/StudItem_color.png) instead:
		a flat face      whole studs, as many as fit, and the painted shadow falls down (on a flat top towards the viewer). The rows turn with a turned plate
		a round body     the rows run around it like a belt (cylinder), or it gets six fields of whole studs like a ball made of plates
		anything else    one even grid from each of the six sides, whole studs up to the clean line where two sides meet
		thin edges, wires, letters and the plates behind words stay plain

	Studs.lay(points, faces, colors, o)   -> points, faces, colors, places in the picture (three Vector2 per face, 1 = the whole picture)
		points, faces   list of Vector3 around the middle of the part, list of { a, b, c, normal a, normal b, normal c } with the front looking out
		colors          one per face, or nil
		o.bump          size of one stud in the same measure as the points. Narrow parts get smaller ones
		o.turn          CFrame, how the part lies in the item. Down in the item has to be down in the picture
		o.round         1, 2, 3 = round about its x, y or z axis. "ball" = round all over. false = only flat sides. nil = finds out by itself
		o.plain         true = no studs at all
		o.words         list of { at = CFrame, w =, h = } in the space of the part, the words look to +Z of the CFrame: the studs under words are left out, whole studs only
		o.clear         true = one can look through it, so words BEHIND it count too
		o.coarse        true = no face is cut where one field ends, so there are as many faces as before. The studs meet a little less neatly: only for what is seen from far away
	There may be more faces than before, because round surfaces are cut where one field ends and flat ones around words. No gaps: the next face gets the new corners too (stitch).

	Every function says ": any" behind its values. That is no decoration: without it the type checker of Studio tries to find out by itself what these lists of lists are,
	never ends, and takes 1 GB of memory every ten seconds, also after the place was closed (found on 2026-12-25). Tools/TypeTest.luau finds such a file.
]]
local Studs = {}
local V2, V3 = Vector2.new, Vector3.new
local abs, max, min, floor, sqrt, pi, atan2 = math.abs, math.max, math.min, math.floor, math.sqrt, math.pi, math.atan2
local CELLS = 4 -- studs along one side of the picture
local TOP = V2(0.46 / CELLS, 0.46 / CELLS) -- the top of a stud: one even color
Studs.PLAIN = { TOP, TOP, TOP }
Studs.SLIM = 0.42 -- narrower than this share of a stud: plain
Studs.SMALL = 0.8 -- narrower than this share: smaller studs that fill it
Studs.watch = nil -- for Tools/ItemAudit.luau: function(places in the picture of all faces of one field)
local AXES = { Vector3.xAxis, Vector3.yAxis, Vector3.zAxis }
local BELT = 0.79 -- a round surface turns into its end where it looks 38 degrees out of the belt

local function xyz(p: any) return { p.X, p.Y, p.Z } end
local function split(poly: any, k: any, at: any) -- cuts a polygon at x = at (k = 1) or y = at (k = 2). point = { x, y, position, normal, number }. Gives the piece below and the piece above
	local low, high, n = {}, {}, #poly
	for i, p in poly do
		local r = poly[i % n + 1]
		local d, e = p[k] - at, r[k] - at
		if d <= 1e-6 then table.insert(low, p) end
		if d >= -1e-6 then table.insert(high, p) end
		if (d < -1e-6 and e > 1e-6) or (d > 1e-6 and e < -1e-6) then
			local t = d / (d - e)
			local q = { p[1] + (r[1] - p[1]) * t, p[2] + (r[2] - p[2]) * t, p[3]:Lerp(r[3], t), p[4]:Lerp(r[4], t).Unit }
			table.insert(low, q); table.insert(high, q)
		end
	end
	return #low > 2 and low or nil, #high > 2 and high or nil
end
local function whole(length: any, bump: any) return max(1, floor(length / bump + 0.5)) end
local function key(p: any) return string.format("%d,%d,%d", floor(p.X * 500 + 0.5), floor(p.Y * 500 + 0.5), floor(p.Z * 500 + 0.5)) end
local function pair(a: any, b: any) return a < b and a .. "|" .. b or b .. "|" .. a end
-- the size of the studs for a face of this size. nil = too narrow
local function fit(w: any, h: any, bump: any)
	local slim = min(w, h)
	if slim < Studs.SLIM * bump then return nil end
	return slim < Studs.SMALL * bump and slim or bump
end

-- 1..6 = looks to -x +x -y +y -z +z, 7 = belongs to the belt around axis a
local function strength(code: any, g: any, a: any)
	if code == 7 then local b, c = a % 3 + 1, (a + 1) % 3 + 1; return BELT * sqrt(g[b] * g[b] + g[c] * g[c]) end
	return (code % 2 == 0 and 1 or -1) * g[(code + 1) // 2]
end
local function side(g: any, a: any) -- a = axis of the belt or nil
	if a then return abs(g[a]) > strength(7, g, a) and a * 2 - (g[a] < 0 and 1 or 0) or 7 end
	local x, y, z = abs(g[1]), abs(g[2]), abs(g[3])
	x, y = x * 1.0002, y * 1.0001 -- a face that looks exactly between two sides must not be torn into its two triangles
	local k = x >= y and x >= z and 1 or y >= z and 2 or 3
	return k * 2 - (g[k] < 0 and 1 or 0)
end
-- which way is down on a surface that looks to n? The shadow of a stud falls down, on a flat top towards the viewer (+Z)
local function down(n: any) return abs(n.Y) < 0.7 and -Vector3.yAxis or Vector3.zAxis end

local function form(v: any, f: any, q: any, mid: any, H: any) -- what kind of body is this piece? "ball", the axis of a belt, or false
	local total, agree, bad, round = 0, 0, 0, 0
	local belt = { { 0, 0 }, { 0, 0 }, { 0, 0 } } -- area of the side, and how much of it looks straight away from the axis
	for _, i in q do
		local t = f[i]
		local a, b, d = v[t[1]], v[t[2]], v[t[3]]
		local n = (b - a):Cross(d - a)
		local m = n.Magnitude
		if m < 1e-9 then continue end
		n /= m
		local e = (a + b + d) / 3 - mid
		local g = V3(e.X / (H[1] * H[1]), e.Y / (H[2] * H[2]), e.Z / (H[3] * H[3]))
		total += m
		local w = g.Magnitude > 1e-9 and g.Unit:Dot(n) or 0
		agree += w * m
		if w < 0.35 then bad += m end
		for k = 1, 3 do
			local p = v[t[k]] - mid
			local l = sqrt((p.X / H[1]) ^ 2 + (p.Y / H[2]) ^ 2 + (p.Z / H[3]) ^ 2)
			if l > 0.72 and l < 1.22 then round += m / 3 end -- the corners of a box lie at 1.7
		end
		local N, E = xyz(n), xyz(e)
		for k = 1, 3 do
			local x, y = k % 3 + 1, (k + 1) % 3 + 1
			local r = sqrt(N[x] * N[x] + N[y] * N[y])
			if r > 0.785 then
				local gx, gy = E[x] / (H[x] * H[x]), E[y] / (H[y] * H[y])
				local l = sqrt(gx * gx + gy * gy)
				belt[k][1] += m
				if l > 1e-9 and (gx * N[x] + gy * N[y]) / (l * r) > 0.955 then belt[k][2] += m end
			end
		end
	end
	if total <= 0 then return false end
	if agree / total > 0.88 and bad / total < 0.05 and round / total > 0.8 and min(H[1], H[2], H[3]) > 0.4 * max(H[1], H[2], H[3]) then return "ball" end -- something flatter is a cushion: its top is one field
	local best, axis = 0.93, false
	for k = 1, 3 do
		local x, y = k % 3 + 1, (k + 1) % 3 + 1
		local s = belt[k][2] / max(belt[k][1], 1e-9)
		if s > best and belt[k][1] > 0.35 * total and max(H[x], H[y]) < 1.35 * min(H[x], H[y]) then best, axis = s, k end
	end
	return axis
end

local function arc(a: any, k: any) -- how long is a quarter of an oval, 45 degrees to both sides of its tip? k = from the middle to this tip, a = across
	local s = 0
	for i = 0, 15 do local r = ((i + 0.5) / 16 - 0.5) * pi / 2; s += sqrt((a * math.cos(r)) ^ 2 + (k * math.sin(r)) ^ 2) end
	return s / 16 * pi / 2
end

-- A flat plate that is turned in its own plane: the studs turn with it, or its edges would cut through them. border = { from, to, from, to ... }
local function along(border: any, A: any, B: any, area: any)
	local function box(x: any, y: any) -- area of the box around it, when the rows run along x
		local a0, a1, b0, b1 = 1e9, -1e9, 1e9, -1e9
		for _, p in border do local s, t = p:Dot(x), p:Dot(y); a0, a1, b0, b1 = min(a0, s), max(a1, s), min(b0, t), max(b1, t) end
		return max((a1 - a0) * (b1 - b0), 1e-9)
	end
	local straight = box(A, B)
	if area / straight > 0.86 then return A, B end -- it fills its box well already
	local dirs = {}
	for i = 1, #border, 2 do
		local d = border[i + 1] - border[i]
		local s, t = d:Dot(A), d:Dot(B)
		local l = sqrt(s * s + t * t)
		if l > 1e-4 then
			local r = atan2(t, s) % (pi / 2) -- a quarter turn changes nothing
			local slot = floor(r / (pi / 2) * 90 + 0.5) % 90
			dirs[slot] = dirs[slot] or { 0, 0 }
			local q = dirs[slot]
			if slot == 0 and r > pi / 4 then r -= pi / 2 end
			q[1] += l; q[2] += r * l
		end
	end
	local list = {}
	for _, q in dirs do table.insert(list, q) end
	table.sort(list, function(m: any, n: any) return m[1] > n[1] end)
	local best, x, y = straight, A, B
	for i = 1, min(#list, 6) do
		local r = list[i][2] / list[i][1]
		if r > pi / 4 then r -= pi / 2 end -- never more than half a quarter turn, so up stays up
		local p, q = A * math.cos(r) + B * math.sin(r), B * math.cos(r) - A * math.sin(r)
		local s = box(p, q)
		if s < best * 0.995 then best, x, y = s, p, q end
	end
	if best > straight * 0.88 then return A, B end -- not worth it. A round plate always lands here
	return x, y
end

-- Where a field ends its faces were cut. The next face is often not cut there, so a corner ends in the middle of its edge and the sky shines through in single dots.
-- This gives that edge the same corner. from = the first face to look at
local function stitch(V: any, F: any, C: any, U: any, from: any)
	local names, once = {}, {} -- once: edges that only one face has
	local function name(i: any) local k = names[i]; if not k then k = key(V[i]); names[i] = k end return k end
	for i = from, #F do
		local t = F[i]
		for k = 1, 3 do
			local a, b = name(t[k]), name(t[k % 3 + 1])
			if a ~= b then local e = pair(a, b); if once[e] == nil then once[e] = { i, k } else once[e] = false end end
		end
	end
	local ends, seen = {}, {}
	for _, q in once do
		if q then
			local t = F[q[1]]
			for _, i in { t[q[2]], t[q[2] % 3 + 1] } do if not seen[name(i)] then seen[name(i)] = true; table.insert(ends, { V[i], i }) end end
		end
	end
	table.sort(ends, function(a: any, b: any) return a[1].X < b[1].X end)
	local more = {} -- [face] = the new corners on its three edges
	for _, q in once do
		if not q then continue end
		local t, k = F[q[1]], q[2]
		local a, b = V[t[k]], V[t[k % 3 + 1]]
		local l = (b - a).Magnitude
		if l < 0.006 then continue end
		local u, x0, x1, list = (b - a) / l, min(a.X, b.X) - 0.002, max(a.X, b.X) + 0.002, {}
		local lo, hi = 1, #ends + 1
		while lo < hi do local m = (lo + hi) // 2; if ends[m][1].X < x0 then lo = m + 1 else hi = m end end
		for j = lo, #ends do
			local p = ends[j]
			if p[1].X > x1 then break end
			local r = p[1] - a
			local s = r:Dot(u)
			if s > 0.003 and s < l - 0.003 and (r - u * s).Magnitude < 0.0015 then table.insert(list, { p[2], s / l }) end
		end
		if #list > 0 then
			table.sort(list, function(m: any, n: any) return m[2] < n[2] end)
			for j = #list, 2, -1 do if (list[j][2] - list[j - 1][2]) * l < 0.003 then table.remove(list, j) end end
			more[q[1]] = more[q[1]] or {}
			more[q[1]][k] = list
		end
	end
	for i, lists in more do
		local t, u, color, first = F[i], U[i], C and C[i], true
		local function put(a: any, b: any, d: any) -- corner = { number of the point, normal, place in the picture }
			local face, uv = { a[1], b[1], d[1], a[2], b[2], d[2] }, u == Studs.PLAIN and u or { a[3], b[3], d[3] }
			if first then first = false; F[i], U[i] = face, uv else table.insert(F, face); table.insert(U, uv); if C then table.insert(C, color) end end
		end
		local function cut(a: any, b: any, d: any, one: any, two: any, three: any) -- one = the new corners between a and b, two = between b and d, three = between d and a
			if not one then
				if two then cut(b, d, a, two, three) elseif three then cut(d, a, b, three) else put(a, b, d) end
				return
			end
			local last = a
			for j = 1, #one + 1 do
				local q, here = one[j], b
				if q then
					local n = a[2]:Lerp(b[2], q[2])
					here = { q[1], n.Magnitude > 1e-6 and n.Unit or a[2], a[3]:Lerp(b[3], q[2]) }
				end
				cut(last, here, d, nil, not q and two or nil, j == 1 and three or nil)
				last = here
			end
		end
		cut({ t[1], t[4], u[1] }, { t[2], t[5], u[2] }, { t[3], t[6], u[3] }, lists[1], lists[2], lists[3])
	end
end

function Studs.lay(v: any, f: any, c: any, o: any)
	if o.plain or #f == 0 then return v, f, c, table.create(#f, Studs.PLAIN) end
	local bump, turn = o.bump, o.turn.Rotation
	local V, F, C, U = table.clone(v), {}, c and {} or nil, {}
	local function put(a: any, b: any, d: any, color: any, uv: any)
		table.insert(F, { a[1], b[1], d[1], a[2], b[2], d[2] })
		if C then table.insert(C, color) end
		table.insert(U, uv)
	end
	-- pieces that hang together
	local nv = #v
	local up, ids = table.create(nv, 0), {}
	for i = 1, nv do up[i] = i end
	local function find(i: any) while up[i] ~= i do up[i] = up[up[i]]; i = up[i] end return i end
	for i, p in v do local k = key(p); if ids[k] then up[find(i)] = find(ids[k]) else ids[k] = i end end
	for _, t in f do local a = find(t[1]); up[find(t[2])] = a; up[find(t[3])] = a end
	local list, pieces = {}, {}
	for i, t in f do
		local r = find(t[1])
		local q = pieces[r]
		if not q then q = { lo = V3(1e9, 1e9, 1e9), hi = V3(-1e9, -1e9, -1e9), faces = {} }; pieces[r] = q; table.insert(list, q) end
		table.insert(q.faces, i)
		for k = 1, 3 do local p = v[t[k]]; q.lo, q.hi = q.lo:Min(p), q.hi:Max(p) end
	end

	for _, q in list do
		local lo, size = xyz(q.lo), xyz(q.hi - q.lo)
		local order = table.clone(size); table.sort(order)
		if order[2] < Studs.SLIM * bump then
			for _, i in q.faces do local t = f[i]; put({ t[1], t[4] }, { t[2], t[5] }, { t[3], t[6] }, c and c[i], Studs.PLAIN) end
			continue
		end
		local points, laid = #V, #F -- so many were there before this piece
		local mid, half = (q.lo + q.hi) / 2, (q.hi - q.lo) / 2
		local H = { max(half.X, 1e-3), max(half.Y, 1e-3), max(half.Z, 1e-3) }
		local kind = o.round
		if kind == nil then kind = form(v, f, q.faces, mid, H) end
		local ball, axis = kind == "ball", type(kind) == "number" and kind or nil

		---- cut it into fields: every face belongs to one side
		local out = {} -- { corner, corner, corner, code =, color = }, corner = { number of the point, normal, position, where it looks }
		local function keep(poly: any, code: any, color: any) for k = 2, #poly - 1 do table.insert(out, { poly[1], poly[k], poly[k + 1], code = code, color = color }) end end
		local function add(poly: any, color: any, depth: any)
			local g = { 0, 0, 0 }
			for _, p in poly do for k = 1, 3 do g[k] += p[4][k] / #poly end end
			local code = side(g, axis)
			local other
			if depth < 7 then
				local worst = 0.02
				for _, p in poly do
					local s = side(p[4], axis)
					if s ~= code then
						local m = strength(s, p[4], axis) - strength(code, p[4], axis)
						if m > worst then worst, other = m, s end
					end
				end
			end
			if not other then return keep(poly, code, color) end
			local A, B = {}, {}
			for k, p in poly do
				local r = poly[k % #poly + 1]
				local mp, mr = strength(code, p[4], axis) - strength(other, p[4], axis), strength(code, r[4], axis) - strength(other, r[4], axis)
				if mp >= 0 then table.insert(A, p) end
				if mp <= 0 then table.insert(B, p) end
				if (mp > 0 and mr < 0) or (mp < 0 and mr > 0) then
					local t = mp / (mp - mr)
					local at, n = p[3]:Lerp(r[3], t), p[2]:Lerp(r[2], t)
					local look = {}
					for j = 1, 3 do look[j] = p[4][j] + (r[4][j] - p[4][j]) * t end
					table.insert(V, at)
					local s = { #V, n.Magnitude > 1e-6 and n.Unit or p[2], at, look }
					table.insert(A, s); table.insert(B, s)
				end
			end
			if #A < 3 or #B < 3 then return keep(poly, code, color) end
			add(A, color, depth + 1)
			add(B, color, depth + 1)
		end
		for _, i in q.faces do
			local t = f[i]
			local poly = {}
			for k = 1, 3 do
				local p, n = v[t[k]], t[k + 3]
				local e = p - mid
				poly[k] = { t[k], n, p, ball and { e.X / H[1], e.Y / H[2], e.Z / H[3] } or xyz(n) }
			end
			add(poly, c and c[i], o.coarse and 7 or 0)
		end

		---- faces of one side that hang together are one field
		local edges, area, keys, root = {}, {}, {}, table.create(#out, 0)
		for i = 1, #out do root[i] = i end
		local function top(i: any) while root[i] ~= i do root[i] = root[root[i]]; i = root[i] end return i end
		for i, t in out do
			local a, b, d = key(t[1][3]), key(t[2][3]), key(t[3][3])
			keys[i] = { pair(a, b), pair(b, d), pair(d, a) }
			area[i] = (t[2][3] - t[1][3]):Cross(t[3][3] - t[1][3]) / 2
			for _, e in keys[i] do
				e ..= t.code
				if edges[e] then root[top(i)] = top(edges[e]) else edges[e] = i end
			end
		end
		local fields = {}
		for i, t in out do
			local r = top(i)
			local w = fields[r]
			if not w then w = { code = t.code, area = 0, sum = Vector3.zero, border = 0, seen = {}, twice = {}, faces = {} }; fields[r] = w end
			table.insert(w.faces, i)
			w.area += area[i].Magnitude
			w.sum += area[i]
			for k = 1, 3 do
				local e = keys[i][k]
				local l = (t[k][3] - t[k % 3 + 1][3]).Magnitude
				w.border += w.seen[e] and -l or l
				if w.seen[e] then w.twice[e] = true end
				w.seen[e] = true
			end
		end
		local function plain(w: any) for _, i in w.faces do local t = out[i]; put(t[1], t[2], t[3], t.color, Studs.PLAIN) end end
		local function tell(from: any) if Studs.watch then Studs.watch(table.move(U, from + 1, #U, 1, {})) end end

		for _, w in fields do
			local rim = max(w.border, 0) / 2
			local strip, first = (rim - sqrt(max(rim * rim - 4 * w.area, 0))) / 2, #U -- how wide a strip with this area and this border would be
			if w.area < 1e-6 or (w.border > 1e-3 and strip < Studs.SLIM * bump * 0.9) then plain(w) continue end
			if w.code == 7 then
				-- the belt
				local a = axis
				local x, y = a % 3 + 1, (a + 1) % 3 + 1
				local M = xyz(mid)
				local from, to, wide, n = 1e9, -1e9, 0, 0
				for _, i in w.faces do for k = 1, 3 do
					local p = xyz(out[i][k][3])
					from, to = min(from, p[a]), max(to, p[a])
					wide += sqrt((p[x] - M[x]) ^ 2 + (p[y] - M[y]) ^ 2); n += 1
				end end
				local long, d = to - from, 2 * wide / n
				local stud = fit(long, d, bump)
				if not stud then plain(w) continue end
				local many, rows = max(4, whole(pi * d, stud)), whole(long, stud)
				local dir = turn:VectorToWorldSpace(AXES[a])
				local lies = abs(dir.X) > 0.7 -- lies across: the rows climb over it
				local e = dir.X > 0
				if not lies then e = abs(dir.Y) > 0.6 and dir.Y > 0 or abs(dir.Y) <= 0.6 and dir.Z < 0 end -- the axis points up in the picture
				for _, i in w.faces do
					local t, at, uv = out[i], {}, {}
					local first, s, m = nil, 0, 0
					for k = 1, 3 do
						local p = xyz(t[k][3])
						local px, py = p[x] - M[x], p[y] - M[y]
						if px * px + py * py > 1e-6 then
							local r = atan2(py, px)
							if first then r = first + ((r - first + pi) % (2 * pi) - pi) else first = r end
							at[k] = r; s += r; m += 1
						end
					end
					for k = 1, 3 do -- turning from x to y looks from outside like walking to the right while the axis points up
						local r = (at[k] or (m > 0 and s / m or 0)) / (2 * pi) * many
						local h = (xyz(t[k][3])[a] - from) / max(long, 1e-6)
						if lies then uv[k] = V2((e and h or 1 - h) * rows, e and r or -r) / CELLS
						else uv[k] = V2(e and r or -r, (e and 1 - h or h) * rows) / CELLS end
					end
					put(t[1], t[2], t[3], t.color, uv)
				end
				tell(first)
				continue
			end
			local k = (w.code + 1) // 2
			local a, b = k % 3 + 1, (k + 1) % 3 + 1
			local A, B, N = AXES[a], AXES[b], AXES[k] * (w.code % 2 == 0 and 1 or -1)
			local flat = not ball and w.sum.Magnitude / w.area > 0.988
			if flat then -- the rows of a slope run along the slope
				N = w.sum.Unit
				local way = abs(N:Dot(A)) < abs(N:Dot(B)) and A or B
				A = (way - N * N:Dot(way)).Unit
				B = N:Cross(A)
				local border = {}
				for _, i in w.faces do for e = 1, 3 do if not w.twice[keys[i][e]] then table.insert(border, out[i][e][3]); table.insert(border, out[i][e % 3 + 1][3]) end end end
				A, B = along(border, A, B, w.area)
			end
			-- b runs up and down in the picture, a from side to side
			local wn, wa, wb = turn:VectorToWorldSpace(N), turn:VectorToWorldSpace(A), turn:VectorToWorldSpace(B)
			local fall = down(wn)
			if abs(wa:Dot(fall)) > abs(wb:Dot(fall)) then A, B, wa, wb, a, b = B, A, wb, wa, b, a end
			local sb = wb:Dot(fall) < 0 and -1 or 1
			local sa = wa:Dot((-sb * wb):Cross(wn)) < 0 and -1 or 1
			local la, lb, place, stud
			if ball then
				la, lb = arc(H[a], H[k]), arc(H[b], H[k])
				place = function(p: any)
					local g = p[4]
					local d = max(abs(g[k]), 1e-6)
					return 0.5 + atan2(g[a], d) * 2 / pi, 0.5 + atan2(g[b], d) * 2 / pi
				end
			else
				local a0, a1, b0, b1 = 1e9, -1e9, 1e9, -1e9 -- the box around this field, not around the whole piece: whole studs up to the line where it turns into the next side
				for _, i in w.faces do for j = 1, 3 do
					local p = out[i][j][3]
					local x, y = p:Dot(A), p:Dot(B)
					a0, a1, b0, b1 = min(a0, x), max(a1, x), min(b0, y), max(b1, y)
				end end
				if flat then
					local share = w.area / max((a1 - a0) * (b1 - b0), 1e-6)
					if share > 0.72 and share < 0.81 and max(a1 - a0, b1 - b0) < 1.15 * min(a1 - a0, b1 - b0) and min(a1 - a0, b1 - b0) > 1.5 * bump then -- a round plate: a bit smaller, so the studs at the corners stay inside
						local e = min(a1 - a0, b1 - b0) < 2.5 * bump and 0.06 or 0.04
						local da, db = (a1 - a0) * e, (b1 - b0) * e
						a0, a1, b0, b1 = a0 + da, a1 - da, b0 + db, b1 - db
					end
				end
				la, lb = a1 - a0, b1 - b0
				place = function(p: any) return (p[3]:Dot(A) - a0) / la, (p[3]:Dot(B) - b0) / lb end
			end
			stud = fit(la, lb, bump)
			if not stud then plain(w) continue end
			local na, nb = whole(la, stud), whole(lb, stud)
			local function picture(x: any, y: any) return V2(sa > 0 and x or na - x, sb > 0 and y or nb - y) / CELLS end -- x, y in studs
			-- words on it: the studs under them are left out
			local zones, cells, covered = {}, {}, 0
			for _, r in o.words or {} do
				local look = r.at.LookVector * -1
				if look:Dot(N) < (flat and 0.9 or 0.6) then continue end
				local hit = false -- does the middle of the word lie on this side?
				for _, i in w.faces do
					local t = out[i]
					local p, e1, e2 = t[1][3], t[2][3] - t[1][3], t[3][3] - t[1][3]
					local n = e1:Cross(e2)
					local d = n:Dot(look)
					if d > 1e-9 then
						local far = (p - r.at.Position):Dot(n) / d -- so far in front of the word is the surface
						if far < 0.15 and far > -1.2 or o.clear and far > 0 and far < 1.5 then
							local q = r.at.Position + look * far - p
							local u, v2 = q:Cross(e2):Dot(n), e1:Cross(q):Dot(n)
							local m = n:Dot(n)
							if u >= -0.01 * m and v2 >= -0.01 * m and u + v2 <= 1.01 * m then hit = true break end
						end
					end
				end
				if not hit then continue end
				local x0, x1, y0, y1 = 1e9, -1e9, 1e9, -1e9
				for i = -1, 1 do for j = -1, 1 do
					local p = (r.at * CFrame.new(i * r.w / 2, j * r.h / 2, 0)).Position
					local e = p - mid
					local x, y = place({ 0, N, p, { e.X / H[1], e.Y / H[2], e.Z / H[3] } })
					x0, x1, y0, y1 = min(x0, x * na), max(x1, x * na), min(y0, y * nb), max(y1, y * nb)
				end end
				local i0, i1, j0, j1 = max(floor(x0 + 0.25), 0), min(math.ceil(x1 - 0.25), na), max(floor(y0 + 0.25), 0), min(math.ceil(y1 - 0.25), nb)
				if i1 > i0 and j1 > j0 then
					table.insert(zones, { i0, i1, j0, j1 })
					for i = i0, i1 - 1 do for j = j0, j1 - 1 do if not cells[i * 1000 + j] then cells[i * 1000 + j] = true; covered += 1 end end end
				end
			end
			if covered > 0.7 * na * nb then plain(w) continue end
			for _, i in w.faces do
				local t = out[i]
				if #zones == 0 then
					local uv = {}
					for j = 1, 3 do local x, y = place(t[j]); uv[j] = picture(x * na, y * nb) end
					put(t[1], t[2], t[3], t.color, uv)
					continue
				end
				local first = {}
				for j = 1, 3 do local x, y = place(t[j]); first[j] = { x * na, y * nb, t[j][3], t[j][2], t[j][1] } end
				local rest = { first }
				local function lay(poly: any, bare: any)
					for _, p in poly do if not p[5] then table.insert(V, p[3]); p[5] = #V end end
					for j = 2, #poly - 1 do
						local p, q, r = poly[1], poly[j], poly[j + 1]
						if (q[3] - p[3]):Cross(r[3] - p[3]).Magnitude > 1e-6 then
							put({ p[5], p[4] }, { q[5], q[4] }, { r[5], r[4] }, t.color, bare and Studs.PLAIN or { picture(p[1], p[2]), picture(q[1], q[2]), picture(r[1], r[2]) })
						end
					end
				end
				for _, z in zones do
					local new = {}
					for _, poly in rest do
						local left, right, inner = nil, nil, nil
						left, inner = split(poly, 1, z[1]); if left then table.insert(new, left) end
						if inner then inner, right = split(inner, 1, z[2]); if right then table.insert(new, right) end end
						if inner then left, inner = split(inner, 2, z[3]); if left then table.insert(new, left) end end
						if inner then inner, right = split(inner, 2, z[4]); if right then table.insert(new, right) end end
						if inner then lay(inner, true) end
					end
					rest = new
				end
				for _, poly in rest do lay(poly, false) end
			end
			tell(first)
		end

		local some = false
		for i = laid + 1, #U do if U[i] ~= Studs.PLAIN then some = true break end end
		if not some then -- no stud has found room on this piece: it gets its own faces back, without the cuts
			for i = #F, laid + 1, -1 do F[i], U[i] = nil, nil; if C then C[i] = nil end end
			for i = #V, points + 1, -1 do V[i] = nil end
			for _, i in q.faces do local t = f[i]; put({ t[1], t[4] }, { t[2], t[5] }, { t[3], t[6] }, c and c[i], Studs.PLAIN) end
		else stitch(V, F, C, U, laid + 1) end
	end
	return V, F, C, U
end

return Studs
