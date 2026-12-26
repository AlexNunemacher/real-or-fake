--[[
	REAL OR FAKE - collectibles: trading cards in clear cases, after photos of real cards (References/Item Photos, brief.md in each folder)
	Loaded by Collection.luau: require(...)(Items). How it works: HOW TO BUILD ITEMS.md

	Only the way such a card is laid out comes from the photos. All creatures, names, signs, words and pictures are our own.
	A card is drawn on a flat field: middle at 0, 0, x right, y up, the paper is at z = 0, everything stands out towards +Z.
	The case is open in front, its front edge is at z = 2.2 of the card: nothing on a card may reach further than 2.1, nothing on a back further than 0.48.
	Tools at the top: smooth (soft closed line), puff (a cushion with that outline), patch (a colored field that lies on a puff), cap (eyes, lids),
	letters (raised letters and numbers), small (small print, painted), encase (stand, clear case, label plate), paper and monster (what all monster cards share).
	For even studs: chain (a frame as four bars with whole studs), rays and field (several colors in one plane, the studs run through them), layers (strewn flat pieces that never lie in one plane).
	Fields full of words and small printed pictures are Flat.
]]
return function(Items: any)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local rad, sin, cos, pi, abs, sqrt, min, max, floor, clamp = math.rad, math.sin, math.cos, math.pi, math.abs, math.sqrt, math.min, math.max, math.floor, math.clamp
	local ALL = c(255, 255, 255) -- for shapes with several colors: every piece brings its own
	local INK, NIGHT, NAVY, CREAM = c(20, 21, 26), c(36, 38, 46), c(30, 34, 74), c(234, 226, 204)
	local GOLD, GOLD_L, GOLD_D = c(216, 160, 40), c(250, 204, 72), c(196, 134, 26)
	local STEEL, SILVER = c(142, 147, 156), c(172, 177, 185)

	---------------------------------------------------------------- tools
	local plain = false -- true while the light shelf copy is drawn (Bake.luau). Every item sets it first: plain = s.rec ~= nil
	local function few(n, least) return plain and least or n end
	local function scaled(b, k) b = b:turn(CF()); b.u *= k; return b end -- the same place, but everything that is drawn in it gets k times as big
	-- several pieces with their own colors in one shape: { { mesh, color or function(i, n, middle, normal), crease }, ... }
	local function tint(list, crease)
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		for _, q in list do
			local v, f, corner = require(script.Parent.Shapes).prepare(q[1], q[3] or crease or 40)
			local first, own = #out.v, type(q[2]) == "function"
			for _, p in v do table.insert(out.v, p) end
			for i, t in f do
				table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, corner[i])
				local a, b, d = v[t[1]], v[t[2]], v[t[3]]
				table.insert(out.c, own and q[2](i, #f, (a + b + d) / 3, (b - a):Cross(d - a).Unit) or q[2])
			end
		end
		return out
	end
	local function join(list) return G.join(table.unpack(list)) end
	local function outline(w, h, r, n) -- rectangle with round corners around 0, 0
		n = few(n or 5, 2)
		local t = {}
		for i, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do for _, p in G.arc(q[1] * (w / 2 - r), q[2] * (h / 2 - r), r, (i - 1) * 90, i * 90, n) do table.insert(t, p) end end
		return t
	end
	local function plate(points, h, b) -- flat outline with thickness: back at z = 0 (open), front at z = h, b = slanted edge
		local m = G.extrude(points, h * 2, { bevel = b })
		local f = {}
		for _, t in m.f do if m.v[t[1]].Z > 0 or m.v[t[2]].Z > 0 or m.v[t[3]].Z > 0 then table.insert(f, t) end end
		local v = {}
		for i, p in m.v do v[i] = V(p.X, p.Y, max(p.Z, 0)) end
		return { v = v, f = f }
	end
	-- the flat front and back of a plate or a frame become four bars around the opening. They overlap by a hair and share no edge, so every bar gets whole studs of its own:
	-- they run around like a chain. x, y = half the opening in front, X, Y = at the back, solid = true: nobody sees the middle, it is left out. off = the opening in front sits aside
	local function chain(m, x, y, X, Y, solid, off)
		local front, back, rest = {}, {}, {}
		for _, t in m.f do
			local a, b, d = m.v[t[1]], m.v[t[2]], m.v[t[3]]
			local n = (b - a):Cross(d - a).Unit.Z
			table.insert(n > 0.99 and front or n < -0.99 and back or rest, t)
		end
		local out = { v = m.v, f = rest }
		local function put(poly, z)
			local k = #out.v
			for i, p in poly do table.insert(out.v, p + V(0, 0, z)); if i > 2 then table.insert(out.f, { k + 1, k + i - 1, k + i }) end end
		end
		local function cutoff(list, side, far, hair, z) -- draws what lies further out than far and gives back the rest
			local left = {}
			for _, poly in list do
				local on, off = {}, {}
				for i, p in poly do
					local q = poly[i % #poly + 1]
					local a, b = p:Dot(side) - far, q:Dot(side) - far
					if a <= 0 then table.insert(off, p) end
					if a * b < 0 then table.insert(off, p:Lerp(q, a / (a - b))) end
					a += hair; b += hair
					if a >= 0 then table.insert(on, p) end
					if a * b < 0 then table.insert(on, p:Lerp(q, a / (a - b))) end
				end
				if #on > 2 then put(on, z) end
				if #off > 2 then table.insert(left, off) end
			end
			return left
		end
		for s, q in { { front, x, y, off or 0 }, { back, X or x, Y or y, 0 } } do
			local list = {}
			for i, t in q[1] do list[i] = { m.v[t[1]], m.v[t[2]], m.v[t[3]] } end
			for i, side in { V(1, 0, 0), V(-1, 0, 0), V(0, 1, 0), V(0, -1, 0) } do list = cutoff(list, side, i > 2 and q[3] or q[2] + side.X * q[4], 0.01, (s == 1 and -0.004 or 0.004) * i) end
			for _, poly in solid and {} or list do put(poly, 0) end
		end
		return out
	end
	-- a flat field with rays of light. They are only a different color of the same field, so the studs run through everything. x, y = half its size, list = where the rays go in degrees,
	-- d = half as wide as a ray in degrees, from = height of the point they come from, r = radius of a hole around it
	local function rays(x, y, list, d, dark, light, from, r)
		local marks, t, tone = {}, {}, dark
		local function at(a, far) local u, v = cos(rad(a)), sin(rad(a)); far = far or min(x / max(abs(u), 1e-6), (v > 0 and y - from or y + from) / max(abs(v), 1e-6)); return V(u * far, v * far + from, 0) end
		for _, a in list do table.insert(marks, { (a - d) % 360, light }); table.insert(marks, { (a + d) % 360, dark }) end
		for _, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do table.insert(marks, { math.deg(math.atan2(q[2] * y - from, q[1] * x)) % 360 }) end
		table.sort(marks, function(a, b) return a[1] < b[1] end)
		for i = 1, 2 * #marks do -- the first time around only finds the color to begin with
			local a, b = marks[(i - 1) % #marks + 1], marks[i % #marks + 1]
			tone = a[2] or tone
			if i > #marks and a[1] ~= b[1] then table.insert(t, { { v = { at(a[1], r), at(a[1]), at(b[1]), at(b[1], r) }, f = r > 0 and { { 1, 2, 3 }, { 1, 3, 4 } } or { { 1, 2, 3 } } }, tone }) end
		end
		local edge = { v = {}, f = {} } -- and its thin edge
		for i, q in { { -x, -y }, { x, -y }, { x, y }, { -x, y } } do
			local a, b = 2 * i - 1, 2 * (i % 4) + 1
			edge.v[a], edge.v[a + 1] = V(q[1], q[2], 0), V(q[1], q[2], -0.05)
			table.insert(edge.f, { a, a + 1, b + 1 }); table.insert(edge.f, { a, b + 1, b })
		end
		table.insert(t, { edge, dark })
		return t
	end
	-- small flat pieces that are strewn over a field: gives every piece the number of its layer, so that no two of them lie in one plane where they cover each other
	local function layers()
		local done = {}
		return function(x0, y0, x1, y1)
			local z = 0
			for _, q in done do if x0 < q[3] and x1 > q[1] and y0 < q[4] and y1 > q[2] then z = max(z, q[5] + 1) end end
			table.insert(done, { x0, y0, x1, y1, z })
			return z
		end
	end
	local function box(w, h, x, y) x, y = x or 0, y or 0; return { { x - w / 2, y - h / 2 }, { x + w / 2, y - h / 2 }, { x + w / 2, y + h / 2 }, { x - w / 2, y + h / 2 } } end
	local function tile(x0, y0, x1, y1, d) -- a little block without a back
		return { v = { V(x0, y0, 0), V(x1, y0, 0), V(x1, y1, 0), V(x0, y1, 0), V(x0, y0, d), V(x1, y0, d), V(x1, y1, d), V(x0, y1, d) },
			f = { { 5, 6, 7 }, { 5, 7, 8 }, { 1, 2, 6 }, { 1, 6, 5 }, { 2, 3, 7 }, { 2, 7, 6 }, { 3, 4, 8 }, { 3, 8, 7 }, { 4, 1, 5 }, { 4, 5, 8 } } }
	end
	local function smooth(pts, n) -- soft closed line through points { x, y }, n steps between two points
		local t, N = {}, #pts
		n = few(n or 3, 2)
		for i = 1, N do
			local a, b, q, d = pts[(i - 2) % N + 1], pts[i], pts[i % N + 1], pts[(i + 1) % N + 1]
			for k = 0, n - 1 do
				local u = k / n
				local u2, u3 = u * u, u * u * u
				local function f(j) return 0.5 * (2 * b[j] + (q[j] - a[j]) * u + (2 * a[j] - 5 * b[j] + 4 * q[j] - d[j]) * u2 + (3 * b[j] - a[j] - 3 * q[j] + d[j]) * u3) end
				table.insert(t, { f(1), f(2) })
			end
		end
		return t
	end
	local function mirror(pts) -- right half from bottom to top -> the whole line
		local t = {}
		for _, p in pts do table.insert(t, p) end
		for i = #pts, 1, -1 do if abs(pts[i][1]) > 1e-3 then table.insert(t, { -pts[i][1], pts[i][2] }) end end
		return t
	end
	local function flip(pts, q) local t = {}; for i, p in pts do t[i] = { p[1] * q, p[2] } end; return t end -- q = -1: the same outline on the other side
	local function inside(line, w, low, high) -- keeps an outline inside the picture: x from -w to w, y from low to high
		for _, p in line do p[1], p[2] = clamp(p[1], -w, w), clamp(p[2], low or -99, high or 99) end
		return line
	end
	local function wider(line, d) -- outline moved outwards by d
		local n, s, t = #line, 0, {}
		for i, p in line do local q = line[i % n + 1]; s += p[1] * q[2] - q[1] * p[2] end
		s = s > 0 and d or -d
		for i, p in line do
			local a, b = line[(i - 2) % n + 1], line[i % n + 1]
			local x, y = b[2] - a[2], a[1] - b[1]
			local l = max(sqrt(x * x + y * y), 1e-6)
			t[i] = { p[1] + x / l * s, p[2] + y / l * s }
		end
		return t
	end
	local function oval(x, y, w, h, n, turn) local t = {}; n = few(n or 20, 10); for i = 0, n - 1 do local a = 2 * pi * i / n; local p, q = cos(a) * w / 2, sin(a) * h / 2; local k = rad(turn or 0); t[i + 1] = { x + p * cos(k) - q * sin(k), y + p * sin(k) + q * cos(k) } end; return t end
	local function middle(line) local x, y = 0, 0; for _, p in line do x += p[1]; y += p[2] end; return x / #line, y / #line end
	local function cover(line, z) -- only the flat front of an outline
		local m, out = G.extrude(line, 2 * z), { v = {}, f = {} }
		local n = #m.v / 2
		for i = 1, n do out.v[i] = m.v[n + i] end
		for _, t in m.f do if min(t[1], t[2], t[3]) > n then table.insert(out.f, { t[1] - n, t[2] - n, t[3] - n }) end end
		return out
	end
	-- a flat field with spots that are only a different color of it, so the studs run through everything. line = its outline (counter-clockwise), z = its height, spots = { { outline, color }, ... },
	-- they touch nothing. From every spot the field is cut open to the right, so that it is one single outline without holes. Afterwards the cuts are closed again.
	-- In the light copy the edges get a little rougher: there the spots lie deeper and are wider than their holes, so no gap can open
	local function field(line, z, tone, spots)
		local function far(q) local k = 1; for i, p in q do if p[1] > q[k][1] then k = i end end; return k end
		local function side(a, b, q) return (b[1] - a[1]) * (q[2] - a[2]) - (b[2] - a[2]) * (q[1] - a[1]) end
		table.sort(spots, function(a, b) return a[1][far(a[1])][1] > b[1][far(b[1])][1] end)
		local poly, list = {}, {}
		for i, p in line do poly[i] = { p[1], p[2], p } end
		for _, s in spots do
			local hole = s[1]
			local k = far(hole)
			local from, best, near = hole[k], 0, 1e9
			for i, p in poly do -- the nearest corner that can be seen from the spot
				local d = (p[1] - from[1]) ^ 2 + (p[2] - from[2]) ^ 2
				if p[1] > from[1] and d < near then
					local free = true
					for j, a in poly do
						local b = poly[j % #poly + 1]
						if a ~= p and b ~= p and side(from, p, a) * side(from, p, b) < 0 and side(a, b, from) * side(a, b, p) < 0 then free = false break end
					end
					if free then best, near = i, d end
				end
			end
			local p, l = poly[best], sqrt(near) / 0.002
			local x, y = (from[2] - p[2]) / l, (p[1] - from[1]) / l
			local new = table.move(poly, 1, best, 1, {})
			for i = 0, #hole - 1 do local q = hole[(k - 1 - i) % #hole + 1]; table.insert(new, { q[1], q[2], q }) end
			table.insert(new, { from[1] + x, from[2] + y, from }); table.insert(new, { p[1] + x, p[2] + y, p[3] })
			poly = table.move(poly, best + 1, #poly, #new + 1, new)
			table.insert(list, { plain and cover(wider(hole, 0.12), z - 0.03) or cover(hole, z), s[2] })
		end
		local m, edge = cover(poly, z), plate(line, z)
		for i, p in poly do m.v[i] = V(p[3][1], p[3][2], z) end
		local walls = {}
		for _, t in edge.f do if min(edge.v[t[1]].Z, edge.v[t[2]].Z, edge.v[t[3]].Z) < z / 2 then table.insert(walls, t) end end
		table.insert(list, { { v = edge.v, f = walls }, tone }); table.insert(list, { m, tone })
		return list
	end
	-- a cushion with this outline: back at z = 0 (open), highest point h in the middle. o = { p = 2.4 steeper edge, mid = { x, y }, rows }
	-- gives back the mesh and z(x, y), the height of the cushion at a place
	local function puff(line, h, o)
		o = o or {}
		local rows, p, n = few(o.rows or 5, 3), o.p or 2.4, #line
		local mx, my = middle(line)
		if o.mid then mx, my = o.mid[1], o.mid[2] end
		local m = { v = {}, f = {} }
		for i = 0, rows - 1 do
			local q = rad(90 * i / rows)
			local k, z = cos(q) ^ (2 / p), sin(q) ^ (2 / p) * h
			for _, a in line do table.insert(m.v, V(mx + (a[1] - mx) * k, my + (a[2] - my) * k, z)) end
		end
		table.insert(m.v, V(mx, my, h))
		for i = 0, rows - 2 do for k = 1, n do
			local j = k % n + 1
			table.insert(m.f, { i * n + k, i * n + j, (i + 1) * n + j }); table.insert(m.f, { i * n + k, (i + 1) * n + j, (i + 1) * n + k })
		end end
		for k = 1, n do table.insert(m.f, { (rows - 1) * n + k, (rows - 1) * n + k % n + 1, rows * n + 1 }) end
		local function height(x, y)
			local dx, dy = x - mx, y - my
			if dx * dx + dy * dy < 1e-6 then return h end
			local best = 1e9 -- how far the edge is in this direction, in lengths of (dx, dy)
			for k = 1, n do
				local a, b = line[k], line[k % n + 1]
				local ex, ey, ax, ay = b[1] - a[1], b[2] - a[2], a[1] - mx, a[2] - my
				local det = dx * -ey + dy * ex
				if abs(det) > 1e-9 then
					local t, u = (ax * -ey + ay * ex) / det, (dx * ay - dy * ax) / det
					if t > 0 and u >= -1e-6 and u <= 1.000001 and t < best then best = t end
				end
			end
			local k = 1 / best
			return k >= 1 and 0 or h * (1 - k ^ p) ^ (1 / p)
		end
		return m, height
	end
	-- a colored field that lies on a puff: line = its outline, z = height function, lift = how much it stands out, dome = extra in the middle
	local function patch(line, z, lift, dome, rows)
		local n = #line
		rows = few(rows or 3, 2)
		local mx, my = middle(line)
		local m = { v = {}, f = {} }
		for i = 0, rows do
			local k = i == 0 and 1 or 1 - (i - 1) / rows
			for _, a in line do
				local x, y = mx + (a[1] - mx) * k, my + (a[2] - my) * k
				table.insert(m.v, V(x, y, z(x, y) + (i == 0 and -0.12 or lift + (dome or 0) * (1 - k * k))))
			end
		end
		table.insert(m.v, V(mx, my, z(mx, my) + lift + (dome or 0)))
		for i = 0, rows - 1 do for k = 1, n do
			local j = k % n + 1
			table.insert(m.f, { i * n + k, i * n + j, (i + 1) * n + j }); table.insert(m.f, { i * n + k, (i + 1) * n + j, (i + 1) * n + k })
		end end
		for k = 1, n do table.insert(m.f, { rows * n + k, rows * n + k % n + 1, (rows + 1) * n + 1 }) end
		return m
	end
	-- a stripe that lies on a puff along points { x, y }: w = width, lift = how much it stands out. For lines on bellies, toes, veins
	local function stripe(pts, w, z, lift)
		local m, n = { v = {}, f = {} }, #pts
		for i, p in pts do
			local a, b = pts[max(i - 1, 1)], pts[min(i + 1, n)]
			local x, y = b[1] - a[1], b[2] - a[2]
			local l = max(sqrt(x * x + y * y), 1e-6)
			local k = (type(w) == "table" and w[i] or w) / 2
			x, y = -y / l * k, x / l * k
			for _, q in { { p[1] - x, p[2] - y, -0.1 }, { p[1] - x, p[2] - y, lift }, { p[1], p[2], lift }, { p[1] + x, p[2] + y, lift }, { p[1] + x, p[2] + y, -0.1 } } do table.insert(m.v, V(q[1], q[2], z(q[1], q[2]) + q[3])) end
		end
		for i = 0, n - 2 do for k = 1, 4 do local a, b = i * 5 + k, i * 5 + 5 + k; table.insert(m.f, { a, b, b + 1 }); table.insert(m.f, { a, b + 1, a + 1 }) end end
		for _, i in { 0, (n - 1) * 5 } do for k = 2, 4 do table.insert(m.f, i == 0 and { i + 1, i + k, i + k + 1 } or { i + 1, i + k + 1, i + k }) end end
		return m
	end
	-- a piece of a ball around 0, 0, 0 that looks towards +Z: R = radius of the ball, a = how far down it goes in degrees (90 = half a ball)
	local function cap(R, a, n, rows)
		n, rows = few(n or 18, 10), few(rows or 4, 2)
		local m = { v = { V(0, 0, R) }, f = {} }
		for i = 1, rows do local q = rad(a * i / rows); for k = 0, n - 1 do local w = 2 * pi * k / n; table.insert(m.v, V(cos(w) * sin(q) * R, sin(w) * sin(q) * R, cos(q) * R)) end end
		for k = 1, n do table.insert(m.f, { 1, 1 + k, 1 + k % n + 1 }) end
		for i = 0, rows - 2 do for k = 1, n do local j = k % n + 1; table.insert(m.f, { 1 + i * n + k, 1 + (i + 1) * n + k, 1 + (i + 1) * n + j }); table.insert(m.f, { 1 + i * n + k, 1 + (i + 1) * n + j, 1 + i * n + j }) end end
		return m
	end
	-- a flat band along points { x, y }, with sharp corners. w = width, d = height above z = 0
	local function band(pts, w, d)
		local n = #pts
		local closed = pts[1][1] == pts[n][1] and pts[1][2] == pts[n][2]
		if closed then n -= 1 end
		local P = {}
		for i = 1, n do P[i] = Vector2.new(pts[i][1], pts[i][2]) end
		local m = { v = {}, f = {} }
		for i = 1, n do
			local a, b = P[i - 1] or closed and P[n], P[i + 1] or closed and P[1]
			local d1, d2 = a and (P[i] - a).Unit, b and (b - P[i]).Unit
			local n1 = d1 and Vector2.new(-d1.Y, d1.X) or Vector2.new(-d2.Y, d2.X)
			local n2 = d2 and Vector2.new(-d2.Y, d2.X) or n1
			local mid = (n1 + n2).Magnitude > 0.05 and (n1 + n2).Unit or n1
			local far = min(1 / max(mid:Dot(n1), 0.2), 1.7) * w / 2
			local p = P[i]
			if not closed and i == 1 then p -= d2 * w / 2 elseif not closed and i == n then p += d1 * w / 2 end
			for _, q in { p + mid * far, p - mid * far } do table.insert(m.v, V(q.X, q.Y, 0)); table.insert(m.v, V(q.X, q.Y, d)) end
		end
		local function quad(a, b, e, g) table.insert(m.f, { a, b, e }); table.insert(m.f, { a, e, g }) end
		for i = 1, closed and n or n - 1 do
			local a, b = (i - 1) * 4, (i % n) * 4
			quad(a + 4, b + 4, b + 2, a + 2); quad(a + 3, b + 3, b + 4, a + 4); quad(b + 1, a + 1, a + 2, b + 2)
		end
		if not closed then local b = (n - 1) * 4; quad(1, 3, 4, 2); quad(b + 3, b + 1, b + 2, b + 4) end
		return m
	end
	local RING = { { 1.1, 0 }, { 0, 1.1 }, { 0, 4.9 }, { 1.1, 6 }, { 2.9, 6 }, { 4, 4.9 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 } }
	local STROKES = { -- capital letters and numbers on a field 4 wide, 6 high
		A = { { { 0, 0 }, { 2.3, 6 }, { 4.6, 0 } }, { { 1.4, 1.5 }, { 3.2, 1.5 } } }, B = { { { 0, 0 }, { 0, 6 }, { 3.1, 6 }, { 4, 5.2 }, { 4, 3.9 }, { 3.2, 3.1 }, { 0, 3.1 } }, { { 3.2, 3.1 }, { 4, 2.3 }, { 4, 0.8 }, { 3.1, 0 }, { 0, 0 } } },
		C = { { { 4, 4.9 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 4.9 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 } } }, D = { { { 0, 0 }, { 0, 6 }, { 2.6, 6 }, { 4, 4.6 }, { 4, 1.4 }, { 2.6, 0 }, { 0, 0 } } },
		E = { { { 3.7, 6 }, { 0, 6 }, { 0, 0 }, { 3.7, 0 } }, { { 0, 3 }, { 3.1, 3 } } }, F = { { { 3.7, 6 }, { 0, 6 }, { 0, 0 } }, { { 0, 3 }, { 3.1, 3 } } }, G = { { { 4, 4.9 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 4.9 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 2.8 }, { 2.3, 2.8 } } },
		H = { { { 0, 0 }, { 0, 6 } }, { { 4, 0 }, { 4, 6 } }, { { 0, 3 }, { 4, 3 } } }, I = { { { 0, 0 }, { 0, 6 } } }, K = { { { 0, 0 }, { 0, 6 } }, { { 3.9, 6 }, { 0.3, 2.6 } }, { { 2.0, 2.96 }, { 4, 0 } } },
		L = { { { 0, 6 }, { 0, 0 }, { 3.6, 0 } } }, M = { { { 0, 0 }, { 0, 6 }, { 2.7, 2.2 }, { 5.4, 6 }, { 5.4, 0 } } }, N = { { { 0, 0 }, { 0, 6 }, { 4.2, 0 }, { 4.2, 6 } } }, O = { RING },
		P = { { { 0, 0 }, { 0, 6 }, { 3, 6 }, { 4, 5 }, { 4, 3.6 }, { 3, 2.6 }, { 0, 2.6 } } }, R = { { { 0, 0 }, { 0, 6 }, { 3, 6 }, { 4, 5 }, { 4, 3.7 }, { 3, 2.7 }, { 0, 2.7 } }, { { 1.9, 2.7 }, { 4, 0 } } },
		S = { { { 4, 5 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 5 }, { 0, 4 }, { 1.1, 3.2 }, { 2.9, 2.8 }, { 4, 2 }, { 4, 1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 1 } } }, T = { { { 0, 6 }, { 4, 6 } }, { { 2, 6 }, { 2, 0 } } },
		U = { { { 0, 6 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 6 } } }, W = { { { 0, 6 }, { 1.6, 0 }, { 3.3, 4.4 }, { 5.0, 0 }, { 6.6, 6 } } }, Z = { { { 0, 6 }, { 4, 6 }, { 0, 0 }, { 4, 0 } } },
		["0"] = { RING }, ["1"] = { { { 0, 4.7 }, { 1.5, 6 }, { 1.5, 0 } } }, ["2"] = { { { 0, 4.9 }, { 1.1, 6 }, { 2.9, 6 }, { 4, 4.9 }, { 4, 4.7 } }, { { 4, 3.8 }, { 0, 0 }, { 4, 0 } } }, ["3"] = { { { 0.2, 6 }, { 3.9, 6 }, { 2.1, 3.7 }, { 3, 3.6 }, { 4, 2.6 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 1 } } },
		["4"] = { { { 3, 0 }, { 3, 6 }, { 0, 1.9 }, { 4.2, 1.9 } } }, ["5"] = { { { 3.8, 6 }, { 0.4, 6 }, { 0.2, 3.4 }, { 2.8, 3.6 }, { 4, 2.5 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 0.9 } } }, ["6"] = { { { 3.4, 6 }, { 1.2, 4.8 }, { 0, 2.8 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 2.4 }, { 2.9, 3.5 }, { 1.1, 3.5 }, { 0.1, 2.6 } } },
		["7"] = { { { 0, 6 }, { 4, 6 }, { 1.4, 0 } } }, ["8"] = { { { 1.1, 3.2 }, { 0.2, 4.1 }, { 0.2, 5.1 }, { 1.1, 6 }, { 2.9, 6 }, { 3.8, 5.1 }, { 3.8, 4.1 }, { 2.9, 3.2 }, { 1.1, 3.2 } }, { { 1.1, 3.2 }, { 0, 2.1 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 2.1 }, { 2.9, 3.2 }, { 1.1, 3.2 } } },
		["9"] = { { { 0.6, 0 }, { 2.8, 1.2 }, { 4, 3.2 }, { 4, 4.9 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 4.9 }, { 0, 3.6 }, { 1.1, 2.5 }, { 2.9, 2.5 }, { 3.9, 3.4 } } }, ["%"] = { RING, { { 1.05, 1.5 }, { 2.95, 4.5 } } }, -- % = a zero with a slash
		J = { { { 4, 6 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 1.1 } } }, Q = { RING, { { 2.3, 1.7 }, { 4, 0 } } }, V = { { { 0, 6 }, { 2.3, 0 }, { 4.6, 6 } } }, X = { { { 0, 6 }, { 4, 0 } }, { { 0, 0 }, { 4, 6 } } }, Y = { { { 0, 6 }, { 2.2, 2.9 }, { 4.4, 6 } }, { { 2.2, 2.9 }, { 2.2, 0 } } },
		["."] = { { { 0, 0 }, { 0, 0.1 } } }, ["-"] = { { { 0, 3 }, { 2, 3 } } }, ["/"] = { { { 0, 0 }, { 2.4, 6 } } },
	}
	local WIDE = { I = 0, A = 4.6, M = 5.4, N = 4.2, V = 4.6, W = 6.6, Y = 4.4, ["1"] = 1.5, ["."] = 0, [" "] = 1.6, ["-"] = 2, ["/"] = 2.4, L = 3.6, E = 3.7, F = 3.7 }
	-- the long slanted strokes of these letters are drawn one by one, so that they are as wide as all others (a band gets thin in a sharp corner)
	local SLANTED = {}
	for ch in string.gmatch("AKMNQRVWXYZ12347/", ".") do SLANTED[ch] = true end
	local function slanted(a, b) local x, y = abs(b[1] - a[1]), abs(b[2] - a[2]); return min(x, y) > 0.2 * max(x, y) and x + y > 2.6 end
	local function cut(poly, x, y, nx, ny) -- what lies behind the line through x, y (nx, ny points away from it) is cut off
		local t = {}
		for i, p in poly do
			local q = poly[i % #poly + 1]
			local a, b = (p[1] - x) * nx + (p[2] - y) * ny, (q[1] - x) * nx + (q[2] - y) * ny
			if a <= 0 then table.insert(t, p) end
			if a < 0 and b > 0 or a > 0 and b < 0 then local k = a / (a - b); table.insert(t, { p[1] + (q[1] - p[1]) * k, p[2] + (q[2] - p[2]) * k }) end
		end
		return t
	end
	local function slant(a, b, before, after, w) -- one slanted stroke from a to b. before, after = the next points of the line or nil
		local function unit(p, q) return (Vector2.new(q[1], q[2]) - Vector2.new(p[1], p[2])).Unit end
		local u = unit(a, b)
		local e, s = u * 2 * w, Vector2.new(-u.Y, u.X) * w / 2
		local poly = { { a[1] - e.X - s.X, a[2] - e.Y - s.Y }, { b[1] + e.X - s.X, b[2] + e.Y - s.Y }, { b[1] + e.X + s.X, b[2] + e.Y + s.Y }, { a[1] - e.X + s.X, a[2] - e.Y + s.Y } }
		for i, q in { { a, b, before }, { b, a, after } } do
			local c, own, nextone = q[1], unit(q[1], q[2]), q[3]
			poly = cut(poly, c[1], c[2] - math.sign(own.Y) * w / 2, 0, -math.sign(own.Y)) -- flat at the top and at the bottom
			if nextone and slanted(c, nextone) then -- two slanted strokes meet in the middle
				local m = own + unit(c, nextone)
				local side = m.Magnitude > 0.01 and own - m.Unit * own:Dot(m.Unit) or own
				poly = cut(poly, c[1], c[2], -side.X, -side.Y)
			elseif nextone or (c[2] ~= 0 and c[2] ~= 6) or abs(own.X) > 0.45 * abs(own.Y) then -- not wider than the stroke beside it
				poly = cut(poly, c[1] - math.sign(own.X) * w / 2, c[2], -math.sign(own.X), 0)
			end
		end
		return poly
	end
	-- raised letters as one mesh, middle at 0, 0. h = height, o = { bold = 1.2 stroke, gap = 1 between letters, depth = 0.1, left = true: begins at 0 }
	local function letters(str, h, o)
		o = o or {}
		local bold, gap = o.bold or 1.2, o.gap or 1
		local k = h / (6 + bold)
		local total = -gap
		for i = 1, #str do total += (WIDE[string.sub(str, i, i)] or 4) + bold + gap end
		local x, list = o.left and bold / 2 or -total / 2 + bold / 2, {}
		for i = 1, #str do
			local ch = string.sub(str, i, i)
			local j = 0
			local function add(pts, flat)
				j += 1
				local at, d = {}, (o.depth or 0.1) - 0.004 * j
				for q, p in pts do at[q] = { (x + p[1]) * k, (p[2] - 3) * k } end
				local m = flat and plate(at, d) or band(at, bold * k, d)
				for q, p in m.v do m.v[q] = V(p.X, clamp(p.Y, -h / 2, h / 2), p.Z) end -- all end on the line
				table.insert(list, m)
			end
			for _, line in ch == " " and {} or STROKES[ch] or error("no letter " .. ch) do
				local run = { line[1] }
				for q = 1, #line - 1 do
					if SLANTED[ch] and slanted(line[q], line[q + 1]) then
						if #run > 1 then add(run) end
						add(slant(line[q], line[q + 1], line[q - 1], line[q + 2], bold), true)
						run = { line[q + 1] }
					else table.insert(run, line[q + 1]) end
				end
				if #run > 1 then add(run) end
			end
			x += (WIDE[ch] or 4) + bold + gap
		end
		return join(list), total * k
	end
	local function star(r, h, x, y, turn, points, inner) return G.move(plate(G.star(points or 5, r, r * (inner or 0.45), 90 + (turn or 0)), h or 0.1), CF(x or 0, y or 0, 0)) end
	local function gemstar(r, h, x, y, turn, points, inner) -- a star with a ridge: every tip has two sides
		local line = G.star(points or 5, r, r * (inner or 0.45), 90 + (turn or 0))
		local m = { v = { V(0, 0, h) }, f = {} }
		for _, p in line do table.insert(m.v, V(p[1], p[2], 0)) end
		for k = 1, #line do table.insert(m.f, { 1, 1 + k, 1 + k % #line + 1 }) end
		return G.move(m, CF(x or 0, y or 0, 0))
	end
	local function twotone(a, b) return function(i) return i % 2 == 0 and a or b end end -- for gemstar: the left and the right side of every tip
	local function coin(r, h, x, y, n) return G.move(plate(G.circle(r, few(n or 20, 10)), h, min(h * 0.4, 0.05)), CF(x or 0, y or 0, 0)) end
	local function line(x0, x1, y, w, h) return tile(x0, y - w / 2, x1, y + w / 2, h or 0.06) end
	local function curve(pts, n) -- soft open line through points { x, y }
		local t, N = {}, #pts
		n = few(n or 6, 3)
		for i = 1, N - 1 do
			local a, b, q, d = pts[max(i - 1, 1)], pts[i], pts[i + 1], pts[min(i + 2, N)]
			for k = 0, n - 1 do
				local u = k / n
				local u2, u3 = u * u, u * u * u
				local function f(j) return 0.5 * (2 * b[j] + (q[j] - a[j]) * u + (2 * a[j] - 5 * b[j] + 4 * q[j] - d[j]) * u2 + (3 * b[j] - a[j] - 3 * q[j] + d[j]) * u3) end
				table.insert(t, { f(1), f(2) })
			end
		end
		table.insert(t, { pts[N][1], pts[N][2] })
		return t
	end
	local function some(i, k) return (sin(i * 12.9898 + (k or 0) * 78.233) * 43758.5453) % 1 end -- looks random, but is the same every time
	local function shifted(pts, x, y, k, turn) -- outline moved, k = bigger or smaller, turn in degrees
		local t, a = {}, rad(turn or 0)
		k = k or 1
		for i, p in pts do t[i] = { x + (p[1] * cos(a) - p[2] * sin(a)) * k, y + (p[1] * sin(a) + p[2] * cos(a)) * k } end
		return t
	end
	local function blob(x, y, w, h, seed) -- a soft spot that is never quite round. w, h = about half its size
		local t = {}
		for j = 1, 7 do local a = 2 * pi * j / 7; local d = 0.72 + 0.42 * some(j, seed); t[j] = { x + cos(a) * w * d, y + sin(a) * h * d } end
		return smooth(t, 2)
	end
	local function dropline(r, x, y) -- water drop, tip up
		local t, n = {}, few(8, 5)
		for i = 0, n do local a = rad(-90 + 128 * i / n); table.insert(t, { i == 0 and 0 or cos(a) * 0.8, sin(a) * 0.8 - 0.22 }) end
		table.insert(t, { 0, 1.12 })
		return shifted(mirror(t), x or 0, y or 0, r)
	end
	local function flameline(r, x, y) return shifted(mirror({ { 0, -1 }, { 0.6, -0.86 }, { 0.95, -0.35 }, { 0.84, 0.52 }, { 0.46, 0.02 }, { 0, 1.12 } }), x or 0, y or 0, r) end -- our camp fire: three tongues
	local function raised(m, z) return G.move(m, CF(0, 0, z)) end
	local function lit(col) -- a metal edge: bright where it looks up, darker where it looks down
		return function(_, _, _, n)
			local k = n.Z > 0.9 and 0.94 or clamp(0.84 + 0.26 * (n.Y * 0.9 - n.X * 0.35), 0.55, 1.1)
			return Color3.new(min(col.R * k, 1), min(col.G * k, 1), min(col.B * k, 1))
		end
	end
	local function face(name, weight, style) return Font.new("rbxasset://fonts/families/" .. name .. ".json", weight or Enum.FontWeight.Bold, style or Enum.FontStyle.Normal) end
	local BOOK, SLANT, SERIF = face("Nunito", Enum.FontWeight.ExtraBold), face("Nunito", Enum.FontWeight.ExtraBold, Enum.FontStyle.Italic), face("Merriweather")
	-- small print: painted, because raised letters under half a unit fall apart. From x0 to x1 around the height y, h = height of all lines together.
	-- The shelf copy gets plain lines instead. id must be unique. o = { color, z, font, align = "Left" }
	local function small(k, id, x0, x1, y, h, str, o)
		local rows = string.split(str, "\n")
		if plain then
			k:mesh("card.wordlines." .. id, function()
				local t, n = {}, #rows
				for i = 1, n do table.insert(t, line(x0, x0 + (x1 - x0) * (i == n and n > 1 and 0.6 or 0.95), y + h * (0.5 - (i - 0.5) / n), min(h / n * 0.45, 0.24), 0.05)) end
				return join(t)
			end, o.color, "Smooth", { at = CF(0, 0, o.z or 0.1) })
		else
			k:text(CF((x0 + x1) / 2, y, (o.z or 0.1) + 0.04), x1 - x0, h, str, { color = o.color, stroke = false, pad = 0, rich = true, font = o.font or BOOK, align = Enum.TextXAlignment[o.align or "Left"] })
		end
	end

	---------------------------------------------------------------- the clear case with its stand. Gives back the builder of the card front and of the card back
	local W, H = 13, 18.1 -- the card
	local CW, CH = 16.4, 27.2 -- the case
	local function bezel(w, h, b, d, tones) -- four bars with slanted corners around a field w x h. b = how wide, d = how high, tones = { top, left, bottom, right }
		local o, i, t = { { w / 2 + b, h / 2 + b }, { -w / 2 - b, h / 2 + b }, { -w / 2 - b, -h / 2 - b }, { w / 2 + b, -h / 2 - b } }, { { w / 2, h / 2 }, { -w / 2, h / 2 }, { -w / 2, -h / 2 }, { w / 2, -h / 2 } }, {}
		for q = 1, 4 do local n = q % 4 + 1; t[q] = { plate({ o[q], o[n], i[n], i[q] }, d, min(b, d) * 0.3), tones[q], 20 } end
		return t
	end
	-- o = { border, wide and high = how much of it shows beside and above the paper, radius, off = the paper sits so far aside, id, label, grade, note = small print, icon = function() -> list for tint, plate = color of the label plate, frame = its edge, ink, box, dim }
	local function encase(s, o)
		s:mesh("card.foot", function() return G.move(G.extrude(outline(13.4, 7.2, 1.2), 1.0, { bevel = 0.14 }), CF(0, 0.5, 0.3) * rx(-90)) end, NIGHT, "Stud", { crease = 40 })
		for _, z in { 2.75, -1.95 } do s:box(0, 0.9, z, 11.4, 1.1, 0.8, NIGHT, "Stud") end
		local b = s:turn(CF(0, 0.92, 0.1) * rx(-6))
		-- clear plastic: thick rim, thin sheet around card and label, white edge lines
		b:mesh("card.rim", function() return chain(G.frame(outline(CW, CH, 1.5), outline(CW - 2.3, CH - 2.3, 0.5), 3.5, { bevel = 0.24 }), CW / 2 - 0.91, CH / 2 - 0.91) end, c(196, 216, 236), "Paint", { at = CF(0, CH / 2, 0.45), t = 0.42 })
		b:mesh("card.sheet", function() -- only where one can look through it: around the card, around the label and between them
			local xs, ys, m = { -7.4, -6.4, 6.4, 7.4 }, { 0.8, 1.7, 19.6, 20.75, 25.55, 26.4 }, { v = {}, f = {} }
			for i = 1, 3 do for j = 1, 5 do
				for _, z in i == 2 and j % 2 == 0 and {} or { 0.15, -0.15 } do
					local k = #m.v
					for _, q in { { i, j }, { i + 1, j }, { i + 1, j + 1 }, { i, j + 1 } } do table.insert(m.v, V(xs[q[1]], ys[q[2]], z)) end
					for _, t in z > 0 and { { 1, 2, 3 }, { 1, 3, 4 } } or { { 1, 3, 2 }, { 1, 4, 3 } } do table.insert(m.f, { k + t[1], k + t[2], k + t[3] }) end
				end
			end end
			return m
		end, c(206, 222, 238), "Flat", { at = CF(0, 0, -0.4), t = 0.66 })
		b:mesh("card.edges", function()
			local t = {}
			for _, z in { 2.17, -1.27 } do
				table.insert(t, G.move(G.frame(outline(CW - 0.5, CH - 0.5, 1.25), outline(CW - 0.72, CH - 0.72, 1.14), 0.1), CF(0, 0, z)))
				table.insert(t, G.move(G.frame(outline(CW - 2.0, CH - 2.0, 0.65), outline(CW - 2.22, CH - 2.22, 0.54), 0.1), CF(0, 0, z)))
			end
			for _, y in { 6.8, 6.35 } do table.insert(t, G.move(G.cube(11.4, 0.1, 0.12), CF(0, y, -0.2))) end -- the step between label and card
			return join(t)
		end, c(240, 245, 250), "Smooth", { at = CF(0, CH / 2, 0) })
		-- a light that rests at the edge and glides across now and then
		b:limb("Shine", CF(-7.1, CH / 2, 2.24), "slide x 13.7 15 hold"):mesh("card.shine", function() return join({ G.extrude({ { -0.9, -12.2 }, { -0.1, -12.2 }, { 0.9, 12.2 }, { 0.1, 12.2 } }, 0.05), G.extrude({ { 0.15, -12.2 }, { 0.4, -12.2 }, { 1.4, 12.2 }, { 1.15, 12.2 } }, 0.05) }) end, c(255, 255, 255), "Flat", { t = 0.8 })

		-- label plate: sign, name, small print, grade. It sits as deep in the case as the card
		local L = b:turn(CF(0, 23.15, -0.3))
		L:mesh("card.plate", function() return G.frame(outline(13.1, 5.0, 0.4), outline(12.4, 4.3, 0.15), 1.1, { bevel = 0.1 }) end, o.frame or NAVY, "Gloss")
		L:part(CF(), 12.6, 4.5, 0.9, o.plate or CREAM, "Stud")
		local rows = string.split(o.label, " ")
		L:mesh("card.name." .. string.gsub(o.label, " ", "_"), function()
			local t, room = {}, 7.2
			for i, word in rows do
				local m, wide = letters(word, #rows > 1 and 1.3 or #word > 6 and 1.45 or 1.7, { bold = 1.75, gap = 1.25, depth = 0.14, left = true })
				local k = min(room / wide, 1)
				table.insert(t, G.move(G.scale(m, k, max(k, 0.74), 1), CF(-3.6 + (room - wide * k) / 2, #rows > 1 and 1.24 - (i - 1) * 1.56 or 0.62, 0)))
			end
			return join(t)
		end, o.ink or NAVY, "Smooth", { at = CF(0, 0, 0.45) })
		if o.note then small(L, "label" .. #rows, -3.6, 3.6, #rows > 1 and -1.6 or -1.12, #rows > 1 and 0.5 or 1.1, o.note, { color = o.dim or c(84, 86, 108), z = 0.45, align = "Center" }) end
		L:mesh("card.sign." .. o.id, o.icon, ALL, "Gloss", { at = CF(-4.95, 0, 0.45) })
		L:mesh("card.gradenumber." .. o.id, function() -- a small box with the grade and three stars
			local t = { { plate(outline(1.9, 3.4, 0.3), 0.1), o.box or NAVY }, { G.move(letters(o.grade, #o.grade > 1 and 1.25 or 1.7, { bold = 1.6, depth = 0.1 }), CF(0, 0.4, 0.1)), c(240, 236, 224) } }
			for x = -1, 1 do table.insert(t, { raised(star(0.27, 0.06, x * 0.56, -1.1), 0.1), o.stars or GOLD_L }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(5.05, 0, 0.45) })
		-- the back of the label: a shiny sticker with the star of the series, a strip with bars and number, a square code
		L:mesh("card.backnumber", function()
			local PAPER, t = c(238, 234, 222), {}
			local function add(m, x, y, z, col, crease) table.insert(t, { G.move(m, CF(x, y, z)), col, crease }) end
			add(plate(outline(3.3, 3.3, 0.3), 0.05), -4.25, 0, 0, c(196, 204, 226))
			add(plate(outline(4.7, 2.9, 0.15), 0.05), 0.35, 0, 0, PAPER)
			add(plate(outline(2.6, 2.6, 0.12), 0.05), 4.55, 0, 0, PAPER)
			local n = few(6, 2)
			local w = 2.9 / n
			for i = 1, n do for j = 1, n do -- shimmers in all colors
				add(tile(0.03, 0.03, w - 0.03, w - 0.03, 0.03), -5.7 + (i - 1) * w, -1.45 + (j - 1) * w, 0.05, Color3.fromHSV(((i + j * 0.7) / 7) % 1, 0.4, 0.86))
			end end
			add(gemstar(1.2, 0.2), -4.25, 0, 0.08, twotone(c(236, 176, 48), c(196, 130, 26)), 10)
			local x = -1.65
			for i = 1, few(24, 10) do
				local wide = 0.06 + 0.055 * ((i * 7) % 3)
				if x + wide < 2.4 then add(tile(0, 0, wide, 1.5, 0.04), x, -0.35, 0.05, INK) end
				x += wide + 0.07 + 0.035 * ((i * 5) % 3)
			end
			add(letters("0714 2035", 0.5, { bold = 1.3, gap = 1.5, depth = 0.04 }), 0.35, -0.95, 0.05, INK)
			if plain then add(tile(-1.1, -1.1, 1.1, 1.1, 0.04), 4.55, 0, 0.05, c(70, 70, 76)) else
				for i = 0, 8 do for j = 0, 8 do
					if not (j > 4 or i < 4 and j < 4) or i == 4 then if some(i * 9 + j, 21) > 0.42 then add(tile(0, 0, 0.25, 0.25, 0.04), 3.425 + i * 0.25, -1.125 + j * 0.25, 0.05, INK) end end
				end end
				for _, q in { { 0, 0 }, { 0, 6 }, { 6, 6 } } do
					add(tile(0, 0, 0.75, 0.75, 0.04), 3.425 + q[1] * 0.25, -1.125 + q[2] * 0.25, 0.05, INK)
					add(tile(0.25, 0.25, 0.5, 0.5, 0.04), 3.425 + q[1] * 0.25, -1.125 + q[2] * 0.25, 0.07, PAPER)
				end
			end
			return tint(t)
		end, ALL, "Gloss", { at = CF(0, 0, -0.45) * ry(180) })
		-- the card: border color goes through, paper sheet in front
		local at = CF(0, 10.65, 0)
		local r = o.radius or 0.55
		b:mesh("card.card" .. floor(r * 100) .. (o.off and "aside" or ""), function() return chain(G.extrude(outline(W, H, r, 7), 0.8, { bevel = 0.03 }), W / 2 - (o.wide or 0.575), H / 2 - (o.high or 0.575), nil, nil, true, o.off) end, o.border, o.bordermat or "Gloss", { at = at * CF(0, 0, -0.4) })
		return b:turn(at), b:turn(at * CF(0, 0, -0.8) * ry(180))
	end
	Items.card = { smooth = smooth, puff = puff, patch = patch, cap = cap, band = band, letters = letters, tint = tint, plate = plate, outline = outline }

	---------------------------------------------------------------- the paper of a monster card: picture frame, gold bar, two rows, small signs
	local ART = { x = 0, y = 3.3, w = 9.8, h = 6.8 } -- the field inside the picture frame
	-- o = { id, body, cloud = lighter spots, text, line, bar, kind = small print on the bar, about = small print in the box }
	local function paper(k, o)
		k:mesh("card.paper", function() return G.frame(box(W - 1.15, H - 1.15), box(ART.w + 0.6, ART.h + 0.6, ART.x, ART.y), 0.12) end, o.body, "Flat", { at = CF(0, 0, 0.02) }) -- full of words, from the top to the bottom. Open behind the picture
		k:mesh(o.id .. ".cloud", function() -- the paper is colored like with water colors: soft spots
			local t = {}
			for i = 1, few(20, 7) do
				local x, y = -5.2 + 10.4 * some(i, 31), -8.0 + 7.2 * (i - 0.5) / few(20, 7)
				table.insert(t, { plate(inside(blob(x, y, 0.9 + 0.9 * some(i, 32), 0.3 + 0.35 * some(i, 33), i), 5.85, -8.4, -0.4), 0.02 + 0.002 * (i % 10)), o.cloud })
			end
			for i, x in { -4.4, -2.2, 0.3, 2.6, 4.9 } do table.insert(t, { plate(inside(blob(x, 7.75, 1.0, 0.4, 40 + i), 5.85, 7.2, 8.4), 0.02 + 0.002 * i), o.cloud }) end
			return tint(t)
		end, ALL, "Flat", { at = CF(0, 0, 0.08) })
		k:mesh("card.artframe", function() return tint(bezel(ART.w, ART.h, 0.4, 0.6, { c(170, 112, 22), c(186, 126, 28), c(212, 154, 40), c(196, 138, 32) })) end, ALL, "Gloss", { at = CF(ART.x, ART.y, 0) })
		k:mesh("card.bar", function() return tint({ { plate(outline(9.4, 0.54, 0.08), 0.1, 0.03), ALL }, { G.move(plate(outline(0.46, 0.54, 0.08), 0.17, 0.05), CF(-4.55, 0, 0)), c(160, 156, 150) }, { G.move(plate(outline(0.46, 0.54, 0.08), 0.17, 0.05), CF(4.55, 0, 0)), c(160, 156, 150) } }) end, o.bar, "Gloss", { at = CF(0, -1.03, 0.08) })
		small(k, "kind", -4.2, 4.2, -1.03, 0.4, o.kind, { color = c(52, 36, 14), z = 0.18, font = SLANT, align = "Center" })
		k:mesh(o.id .. ".rules", function() -- two lines, the box around the last words, small print at the bottom: too small to be read, so only lines
			local t = { { join({ line(-5.6, 5.6, -3.84, 0.11, 0.05), line(-5.6, 5.6, -5.95, 0.11, 0.05) }), o.line or INK } }
			for _, q in bezel(10.7, 0.96, 0.12, 0.1, { GOLD_D, GOLD, GOLD_L, GOLD }) do table.insert(t, { G.move(q[1], CF(0, -7.61, 0)), q[2], q[3] }) end
			local fine = { line(-5.6, -3.2, -8.34, 0.1, 0.04), line(-2.6, 2.6, -8.34, 0.08, 0.04), line(3.6, 4.9, -8.34, 0.1, 0.04), star(0.14, 0.05, 5.4, -8.33) }
			table.insert(t, { join(fine), o.text })
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.08) })
		small(k, "words", -5.4, 5.4, -6.23, 0.48, "hates                                  likes                                  rests", { color = o.text, align = "Center" })
		k:part(CF(0, -7.61, 0.12), 10.5, 0.8, 0.04, o.cloud:Lerp(o.body, 0.5), "Flat") -- under the smallest words
		small(k, "about", -5.25, 5.25, -7.61, 0.94, o.about, { color = o.text, font = SLANT, z = 0.13 })
	end

	---------------------------------------------------------------- the back of the series: blue, a gold star with an eye, the name of the series on both ends
	local function seriesback(back)
		local YOLK, BLUE = c(248, 200, 50), c(28, 58, 150)
		back:mesh("winklo.backedge", function() return G.frame(box(W - 1.15, H - 1.15), box(10.2, 15.2), 0.12) end, BLUE, "Flat", { at = CF(0, 0, 0.01) }) -- the narrow line outside of the gold frame
		back:mesh("winklo.rays", function() -- thin rays from the disc to the gold line
			local list = {}
			for i = 0, 15 do list[i + 1] = 22.5 * i + 11.25 end
			return tint(rays(5.18, 7.68, list, 2.6, BLUE, c(44, 84, 196), 0, 4.4))
		end, ALL, "Gloss", { at = CF(0, 0, 0.11) })
		back:mesh("winklo.disc", function()
			return tint({ { G.frame(outline(10.6, 15.6, 0.5), outline(10.24, 15.24, 0.34), 0.12), YOLK }, { coin(4.6, 0.1, 0, 0, 40), YOLK }, { raised(coin(4.36, 0.04, 0, 0, 40), 0.09), c(48, 98, 206) },
				{ raised(gemstar(4.0, 0.16), 0.13), twotone(c(250, 206, 62), c(222, 160, 34)), 5 } })
		end, ALL, "Gloss", { at = CF(0, 0, 0.09) })
		back:mesh("winklo.backeye", function() -- the eye in the middle, flat: nothing on a back may stand out further than 0.48
			local t = {}
			for i, q in { { 1.3, 0.12, 0.13, INK }, { 1.18, 0.035, 0.25, c(244, 244, 238) }, { 0.74, 0.035, 0.285, c(30, 150, 176) }, { 0.42, 0.035, 0.32, INK }, { 0.15, 0.035, 0.355, c(255, 255, 255), 0.2, 0.24 } } do t[i] = { raised(coin(q[1], q[2], q[5], q[6], 28), q[3]), q[4] } end
			return tint(t)
		end, ALL, "Glossy", { at = CF(0, 0, 0.09) })
		for _, turn in { 0, 180 } do back:mesh("winklo.backname", function() return (letters("WINKLO", 1.0, { bold = 1.9, gap = 1.2, depth = 0.14 })) end, YOLK, "Gloss", { at = rz(turn) * CF(0, 6.3, 0.09) }) end
		for _, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do back:mesh("winklo.backsign", function() return tint({ { gemstar(0.8, 0.16), twotone(YOLK, c(214, 152, 30)), 5 } }) end, ALL, "Gloss", { at = CF(4.15 * q[1], 6.6 * q[2], 0.1) }) end
	end

	---------------------------------------------------------------- WINKLO: our one-eyed pink monster. Stands on y = 0, about 6.6 high, looks towards +Z
	local PINK, ROSE, SUN = c(246, 84, 128), c(196, 44, 92), c(248, 196, 44)
	local PLUM = c(84, 14, 46) -- dark lines on the pink
	local BODY = mirror({ { 0, 0.1 }, { 1.9, 0.25 }, { 3.0, 1.35 }, { 3.2, 2.9 }, { 2.7, 4.4 }, { 1.5, 5.4 }, { 0, 5.65 } })
	local function ear(q) return smooth({ { q * 0.95, 4.7 }, { q * 1.25, 6.0 }, { q * 1.95, 6.75 }, { q * 2.7, 6.3 }, { q * 2.85, 5.1 }, { q * 2.4, 4.0 } }, 3) end
	local function foot(q) return smooth({ { q * 0.5, 0 }, { q * 0.45, 0.55 }, { q * 1.3, 0.95 }, { q * 2.3, 0.7 }, { q * 2.55, 0.05 }, { q * 1.5, -0.12 } }, 3) end
	-- o = { k = how big, noarms, hat = no hair, id = name of this eye, look = degrees to the side, up = degrees down, wink = its time }
	local function winklo(b, o)
		o = o or {}
		b = scaled(b, o.k or 1)
		local function put(q, name, draw, col, mat, at) q:mesh(name, draw, col, mat, { crease = 60, at = at }) end
		local FAT = 1.25
		local function wearing() local _, z = puff(smooth(BODY, 3), FAT, { mid = { 0, 2.8 } }); return z end
		put(b, "winklo.ears" .. (o.hat and "hat" or ""), function() -- and a tuft of hair
			local t = {}
			for _, q in { 1, -1 } do
				local m, z = puff(ear(q), 0.9)
				table.insert(t, { m, PINK, 60 })
				table.insert(t, { patch(smooth({ { q * 1.45, 5.0 }, { q * 1.6, 5.8 }, { q * 2.0, 6.25 }, { q * 2.4, 5.95 }, { q * 2.4, 5.1 } }, 3), z, 0.05, 0.02), ROSE, 60 })
			end
			for i, q in o.hat and {} or { { -0.26, 24, 0.85 }, { 0.3, -22, 0.8 }, { 0, 2, 1.05 } } do table.insert(t, { G.move((puff(smooth({ { -0.24, -0.35 }, { 0.24, -0.35 }, { 0.2, 0.4 * q[3] }, { 0.02, q[3] }, { -0.2, 0.4 * q[3] } }, 2), 0.42)), CF(q[1], 5.6, 0.1 + 0.05 * i) * rz(q[2])), i == 3 and ROSE or c(218, 58, 106), 60 }) end
			return tint(t)
		end, ALL, "Stud")
		put(b, "winklo.body", function() return (puff(smooth(BODY, 3), FAT, { mid = { 0, 2.8 }, rows = 7 })) end, PINK, "Stud")
		put(b, "winklo.belly", function() -- belly and a few darker spots
			local z = wearing()
			local t = { { patch(smooth(mirror({ { 0, 0.12 }, { 1.25, 0.3 }, { 1.75, 0.95 }, { 1.1, 1.45 }, { 0, 1.5 } }), 3), z, 0.07, 0.05), SUN, 60 } }
			for _, q in { { -2.35, 2.75, 0.42 }, { -2.62, 2.15, 0.28 }, { -2.05, 2.1, 0.24 }, { 2.3, 1.75, 0.36 }, { 2.6, 2.3, 0.22 }, { 1.95, 4.35, 0.3 }, { 1.62, 4.75, 0.2 } } do table.insert(t, { patch(oval(q[1], q[2], q[3], q[3] * 1.15, 12), z, 0.04), c(222, 60, 108), 60 }) end
			return tint(t)
		end, ALL, "Stud")
		put(b, "winklo.feet", function()
			local t = {}
			for _, q in { 1, -1 } do
				local m, z = puff(foot(q), 1.6, { p = 3 })
				table.insert(t, { m, SUN, 60 })
				for _, x in { 1.12, 1.78 } do table.insert(t, { stripe({ { q * x, 0.02 }, { q * x, 0.2 }, { q * x, 0.4 } }, 0.09, z, 0.03), c(178, 116, 16), 30 }) end -- toes
			end
			return tint(t)
		end, ALL, "Stud")
		put(b, "winklo.mouth", function() -- with two small fangs
			local z = wearing()
			return tint({
				{ patch(smooth({ { -1.35, 2.45 }, { 0, 2.12 }, { 1.35, 2.45 }, { 0.95, 1.85 }, { 0, 1.6 }, { -0.95, 1.85 } }, 3), z, 0.05), c(74, 12, 34), 60 },
				{ patch(smooth({ { -0.5, 1.82 }, { 0, 1.98 }, { 0.5, 1.82 }, { 0, 1.66 } }, 3), z, 0.1), c(238, 96, 110), 60 },
				{ patch({ { -0.95, 2.3 }, { -0.42, 2.18 }, { -0.62, 1.8 } }, z, 0.12), c(246, 244, 236), 30 }, { patch({ { 0.42, 2.18 }, { 0.95, 2.3 }, { 0.62, 1.8 } }, z, 0.12), c(246, 244, 236), 30 },
			})
		end, ALL, "Smooth")
		-- the big eye: a real ball with a lid that closes when it winks
		local eye = CF(0, 3.88, wearing()(0, 3.88) - 0.74)
		put(b, "winklo.eye" .. (o.id or ""), function()
			local look = ry(o.look or 0) * rx(o.up or 4)
			local t = { { cap(1.32, 100, 24, 7), c(246, 246, 240), 60 }, { G.move(cap(1.43, 90, 22, 5), rx(133)), PINK, 60 } } -- and the lower lid, it stays
			for i, q in { { 40, c(14, 84, 112) }, { 35, c(30, 150, 176) }, { 25.5, c(84, 200, 206) }, { 21, INK } } do table.insert(t, { G.move(cap(1.32 + 0.018 * i + (i == 4 and few(0, 0.03) or 0), q[1], 22, 3), look), q[2], 60 }) end
			table.insert(t, { G.move(cap(few(1.412, 1.445), 7.5, 12, 1), look * ry(14) * rx(-15)), c(255, 255, 255), 60 }); table.insert(t, { G.move(cap(few(1.412, 1.445), 3.4, 8, 1), look * ry(-13) * rx(13)), c(214, 240, 244), 60 })
			return tint(t)
		end, ALL, "Gloss", eye)
		put(b:limb("Lid", eye, "turn x 80 " .. (o.wink or "4.5 pulse 0.2")), "winklo.lid", function() -- with a dark edge and lashes: so a closed eye does not look like a nose
			local n, open, t = few(22, 12), rx(-128), { { G.move(cap(1.46, 90, 22, 5), rx(-128)), PINK, 60 } }
			local function around(a, w, r) return V(cos(w) * sin(a) * r, sin(w) * sin(a) * r, cos(a) * r) end
			local edge = { v = {}, f = {} }
			for _, a in { 81, 92 } do for i = 0, n - 1 do table.insert(edge.v, around(rad(a), 2 * pi * i / n, 1.5)) end end
			for i = 1, n do local j = i % n + 1; table.insert(edge.f, { i, n + i, n + j }); table.insert(edge.f, { i, n + j, j }) end
			table.insert(t, { G.move(edge, open), PLUM, 60 })
			for _, w in { -128, -103, -77, -52 } do
				local pts = {}
				for i = 0, 3 do pts[i + 1] = around(rad(86 + 7 * i), rad(w + (w + 90) * 0.06 * i), 1.5 + 0.035 * i) end
				table.insert(t, { G.move(G.tube(pts, { 0.075, 0.07, 0.05, 0.012 }, { n = 6 }), open), PLUM, 60 })
			end
			return tint(t)
		end, ALL, "Stud")
		-- arms with three fingers
		local function arm(name, q, joint, line, fingers, idle)
			put(b:limb(name, joint, idle), "winklo." .. string.lower(name), function()
				local t = { (puff(smooth(flip(line, q), 3), 1.0, { p = 2.6 })) }
				for _, f in fingers do table.insert(t, G.move((puff(oval(0, 0, 0.5, 0.78, 12), 0.62, { p = 2.6 })), CF(f[1] * q, f[2], 0.16) * rz(f[3] * q))) end
				return join(t)
			end, PINK, "Stud")
		end
		if not o.noarms then
			arm("Wave", 1, CF(2.7, 2.5, 0.42), { { -0.3, -0.35 }, { 0.5, 0.1 }, { 1.05, 1.15 }, { 1.6, 1.4 }, { 1.75, 0.8 }, { 1.25, -0.1 }, { 0.4, -0.75 } }, { { 1.0, 1.52, 24 }, { 1.45, 1.72, -4 }, { 1.86, 1.42, -40 } }, "turn z 13 2.6")
			arm("Rest", -1, CF(-2.7, 2.5, 0.42), { { -0.3, 0.45 }, { 0.6, 0.1 }, { 1.15, -0.75 }, { 0.98, -1.4 }, { 0.5, -1.3 }, { 0.2, -0.7 }, { -0.4, -0.4 } }, { { 1.12, -1.5, 22 }, { 0.78, -1.66, 2 }, { 0.42, -1.46, -20 } }, "turn z 5 5.2 sine 0.3")
		end
	end

	Items.add("winklo", { name = "Winklo", family = "Cards", level = "Common", yaw = -14, row = 22 }, function(s)
		plain = s.rec ~= nil
		local stars = s:check("count", 3, 2)
		local POWER = s:check("color", c(214, 28, 36), c(30, 30, 36))
		local label = s:check("label", "WINKLO", "WINKL%")
		local blurry = s:check("seams", false, true)
		local TEXT = c(48, 46, 78)
		local k, back = encase(s, { border = c(240, 194, 34), label = label, id = "winklo", grade = "9", note = "FIRST SERIES  -  CARD 07 / 60\nTESTED AND SEALED", icon = function() return tint({ { coin(1.0, 0.08, 0, 0, 24), PINK }, { raised(gemstar(0.78, 0.2), 0.08), twotone(c(252, 214, 70), c(232, 172, 40)), 5 } }) end })
		paper(k, { id = "winklo", body = c(240, 212, 104), cloud = c(248, 230, 154), text = TEXT, bar = c(206, 150, 40), kind = "One-eyed monster.  Height: 40 cm,  weight: 4 kg.", about = "It has only one eye, but it never misses a thing.\nWinks at everybody it likes.   Size 4   No. 07" })
		k:mesh("winklo.name" .. label, function() return (letters(label, 0.84, { bold = 1.6, left = true, depth = 0.12 })) end, NAVY, "Smooth", { at = CF(-5.3, 7.72, 0.08) })
		k:mesh("winklo.power", function() local m, wide = letters("40", 0.84, { bold = 1.6, depth = 0.12 }); return G.move(m, CF(-wide / 2, 0, 0)) end, POWER, "Smooth", { at = CF(4.4, 7.72, 0.08) })
		k:mesh("winklo.coins", function() -- the sign of its kind: a gold coin with a star
			local t = {}
			for _, q in { { 5.03, 7.72, 0.45 }, { -4.95, -4.88, 0.56 }, { -3.7, -4.88, 0.56 }, { 4.35, -6.69, 0.26 } } do table.insert(t, { coin(q[3], 0.12, q[1], q[2], 20), c(250, 196, 40) }); table.insert(t, { raised(star(q[3] * 0.72, 0.05, q[1], q[2]), 0.12), c(126, 74, 12) }) end
			table.insert(t, { coin(0.26, 0.1, -4.25, -6.69, 16), c(70, 150, 210) }); table.insert(t, { coin(0.26, 0.1, 0.05, -6.69, 16), c(226, 92, 120) })
			return tint(t)
		end, ALL, "Glossy", { at = CF(0, 0, 0.08) })
		-- upper row: three gold stars that turn one after the other
		for i = 1, stars do
			k:limb("Star" .. i, CF(-5.0 + (i - 1) * 1.45, -2.58, 0.1), "turn z 14 4.5 pulse " .. (1 - i * 0.07)):mesh("winklo.goldstar", function() return tint({ { gemstar(0.74, 0.3), twotone(c(246, 186, 48), c(208, 138, 18)), 5 } }) end, ALL, "Gloss")
		end
		small(k, "winklo1", -0.85, 3.7, -3.02, 0.56, "Everybody winks back.", { color = TEXT })
		small(k, "winklo2", -2.85, 3.5, -5.28, 0.56, "Flip a coin. On heads, both smile.", { color = TEXT })
		k:mesh("winklo.hits", function() -- names and numbers of the two attacks
			return join({ G.move(letters("BIG WINK", 0.66, { bold = 1.65, left = true }), CF(-0.85, -2.32, 0)), G.move(letters("EYE CONTACT", 0.66, { bold = 1.65, left = true }), CF(-2.85, -4.6, 0)),
				G.move(letters("10", 1.05, { bold = 1.35 }), CF(4.75, -2.58, 0)), G.move(letters("30", 1.05, { bold = 1.35 }), CF(4.65, -4.88, 0)) })
		end, TEXT, "Smooth", { at = CF(0, 0, 0.08) })

		-- the picture: sky with light, clouds, hills, and Winklo waves
		local a = k:turn(CF(ART.x, ART.y, 0.08))
		a:mesh("winklo.sky", function() return tint(rays(ART.w / 2, ART.h / 2, { 0, 30, 60, 90, 120, 150, 180 }, 5, c(70, 164, 220), c(112, 194, 234), -0.6, 0)) end, ALL, "Smooth", { at = CF(0, 0, 0.06) })
		a:mesh("winklo.puffs", function() -- white clouds
			local t = {}
			local CLOUD = smooth({ { -1.25, -0.32 }, { -1.3, 0.02 }, { -0.85, 0.22 }, { -0.55, 0.62 }, { 0, 0.7 }, { 0.38, 0.38 }, { 0.85, 0.36 }, { 1.25, 0.02 }, { 1.15, -0.32 }, { 0, -0.36 } }, 3)
			for _, q in { { -3.45, 2.35, 0.95 }, { 3.75, 2.55, 0.78 } } do table.insert(t, { G.move((puff(shifted(CLOUD, 0, 0, q[3]), 0.24, { p = 3.2 })), CF(q[1], q[2], 0.02)), c(238, 243, 246), 60 }) end
			return tint(t)
		end, ALL, "Flat", { at = CF(0, 0, 0.06) })
		a:mesh("winklo.farhill", function() return (puff(inside(smooth({ { -4.9, -3.4 }, { -4.9, -0.7 }, { -3.7, -0.25 }, { -2.2, -0.75 }, { 0, -0.5 }, { 2.4, -0.2 }, { 4.0, -0.65 }, { 4.9, -0.4 }, { 4.9, -3.4 } }, 4), 4.9, -3.4), 0.22, { p = 5, mid = { 0, -2.4 } })) end, c(126, 190, 84), "Stud", { at = CF(0, 0, 0.06), crease = 60 })
		a:mesh("winklo.hill", function() return (puff(inside(smooth({ { -4.9, -3.4 }, { -4.9, -1.55 }, { -2.6, -1.05 }, { 0, -1.3 }, { 2.5, -0.8 }, { 4.9, -1.45 }, { 4.9, -3.4 }, { 0, -3.4 } }, 4), 4.9, -3.4), 0.5, { p = 4, mid = { 0, -2.6 } })) end, c(66, 150, 56), "Stud", { at = CF(0, 0, 0.05), crease = 60 })
		a:mesh("winklo.flowers", function() -- and tufts of grass
			local t = {}
			for i, p in { { -4.3, -1.75 }, { -3.75, -2.85 }, { 4.15, -2.35 }, { 3.55, -3.0 }, { -4.45, -2.7 } } do
				for j = 0, 4 do local q = rad(72 * j + 90); table.insert(t, { coin(0.15, 0.08, p[1] + cos(q) * 0.2, p[2] + sin(q) * 0.2, 8), i % 2 == 0 and c(250, 246, 240) or c(250, 216, 80) }) end
				table.insert(t, { coin(0.12, 0.12, p[1], p[2], 8), i % 2 == 0 and c(240, 180, 40) or c(226, 90, 60) })
			end
			for _, p in { { -3.6, -1.95 }, { 3.6, -1.75 }, { 4.5, -3.05 }, { -3.0, -3.1 }, { 4.55, -1.75 } } do for j = -1, 1 do table.insert(t, { G.move(plate({ { -0.07, 0 }, { 0.07, 0 }, { 0, 0.5 } }, 0.1, 0.02), CF(p[1] + j * 0.13, p[2], 0) * rz(-20 * j)), j == 0 and c(118, 196, 70) or c(44, 116, 44) }) end end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.5) })
		local who = a:limb("Winklo", CF(0.05, -3.12, 0.2), "slide y 0.13 3")
		local K = 0.9
		if blurry then -- a bad print: the colors do not lie on top of each other
			for i, q in { { -0.62, 0.2, c(40, 190, 214) }, { 0.62, -0.16, c(214, 30, 190) } } do
				who:mesh("winklo.misprint", function() return G.scale(join({ plate(smooth(BODY, 3), 0.1), plate(ear(1), 0.08), plate(ear(-1), 0.08) }), K, K, 1) end, q[3], "Flat", { at = CF(q[1], q[2], 0.2 - i * 0.16) }) -- one in front of the far hill, one behind it
			end
		end
		winklo(who, { k = K })
		seriesback(back)
	end)

	---------------------------------------------------------------- the two shiny cards of the same series share: name row, badge, text rows
	-- o = { id, name, ink, power, red, sign = function(r) -> list for tint, badge = function() -> list for tint (field 1.3 x 1.3), attack = its name, hit = "40", rows = color of the text, first, second = small print, from = where the second row begins, hates, likes = colors }
	local function monster(k, o)
		k:mesh(o.id .. ".name." .. o.name, function()
			local m, wide = letters(o.name, 0.84, { bold = 1.6, left = true, depth = 0.12 })
			return G.scale(m, min(1, 5.2 / wide), 1, 1)
		end, o.ink, "Smooth", { at = CF(-3.35, 7.72, 0.08) })
		k:mesh("card.power" .. o.power, function() local m, wide = letters(o.power, 0.84, { bold = 1.6, depth = 0.12 }); return G.move(m, CF(-wide / 2, 0, 0)) end, o.red, "Smooth", { at = CF(4.42, 7.72, 0.08) })
		k:mesh(o.id .. ".symbol", function() return tint(o.sign(0.45)) end, ALL, "Glossy", { at = CF(5.05, 7.72, 0.08) })
		k:mesh(o.id .. ".badge", function() -- a gold seal with a small silver picture
			local t = { { plate(G.star(few(14, 9), 1.36, 1.14, 90), 0.36, 0.1), c(224, 168, 46) }, { raised(plate(G.star(few(14, 9), 1.2, 1.02, 90), 0.05, 0.03), 0.36), c(246, 204, 84) } }
			for _, q in bezel(1.36, 1.36, 0.09, 0.1, { c(120, 124, 136), c(134, 138, 150), c(222, 226, 234), c(206, 210, 220) }) do table.insert(t, { raised(q[1], 0.4), q[2], q[3] }) end
			table.insert(t, { raised(tile(-0.68, -0.68, 0.68, 0.68, 0.05), 0.4), c(158, 163, 175) })
			for _, q in o.badge() do table.insert(t, { raised(q[1], 0.45), q[2], q[3] }) end
			return tint(t)
		end, ALL, "Glossy", { at = CF(-4.76, 7.2, 0.4) })
		small(k, o.id .. "1", -5.35, 5.35, -2.55, 2.2, o.first, { color = o.rows })
		local to = #o.hit > 2 and 2.85 or 3.4
		small(k, o.id .. "2", o.from, to, -5.25, 1.1, o.second, { color = o.rows })
		k:mesh(o.id .. ".hit", function() -- name and number of the attack
			local m, wide = letters(o.attack, 0.62, { bold = 1.65, left = true })
			return join({ G.move(G.scale(m, min(1, (to - o.from) / wide), 1, 1), CF(o.from, -4.34, 0)), G.move(letters(o.hit, 1.2, { bold = 1.45, depth = 0.1 }), CF(#o.hit > 2 and 4.3 or 4.65, -4.9, 0)) })
		end, o.rows, "Smooth", { at = CF(0, 0, 0.08) })
		k:mesh(o.id .. ".costs", function()
			local t = { { coin(0.26, 0.1, -4.25, -6.69, 16), o.hates }, { coin(0.26, 0.1, 0.05, -6.69, 16), o.likes } }
			for i = -1, 1 do table.insert(t, { coin(0.26, 0.1, 4.35 + 0.7 * i, -6.69, 16), c(206, 210, 216) }); table.insert(t, { raised(star(0.17, 0.03, 4.35 + 0.7 * i, -6.69), 0.1), c(60, 60, 70) }) end
			return tint(t)
		end, ALL, "Glossy", { at = CF(0, 0, 0.08) })
	end
	-- small eyes in the light copy: the thinning chews up thin layers, so there they are whole balls, each one sticks out of the one before. list = { distance from the middle, diameter, color }
	local function eyeballs(s, at, list) for _, q in list do s:turn(at):ball(0, 0, q[1], q[2], q[3], "Glossy") end end
	-- small stars of the shiny foil. They sink into it and come out again, one after the other. list = { x, y, radius, points, color }
	local function sparkle(a, name, list, time)
		for i, q in list do
			local arms = plain and q[3] < 0.6 and 4 or q[4] -- thin arms do not survive the thinning of the light copy, so few and wide ones there
			a:limb("Foil" .. i, CF(q[1], q[2], 0.12), "slide z -0.19 " .. time .. " up " .. floor(100 * i / #list) / 100):mesh(name .. q[4] .. "." .. floor(q[3] * 100), function() return gemstar(q[3], 0.12, 0, 0, 0, arms, arms == 4 and few(0.2, 0.42) or 0.2) end, q[5], "Glossy", { crease = 10 })
		end
	end

	---------------------------------------------------------------- SPLASHTLE: water snail with a fountain on its shell
	Items.add("splashtle", { name = "Splashtle", family = "Cards", level = "Rare", yaw = -14, row = 22 }, function(s)
		plain = s.rec ~= nil
		local drops = s:check("count", 5, 4)
		local BORDER = s:check("color", c(240, 194, 40), c(236, 234, 226))
		local label = s:check("label", "SPLASHTLE", "SPLASHTEL")
		local off = s:check("seams", 0, -0.37)
		local WATER, FOAM, TURQ, SAND, CORAL = c(36, 122, 210), c(214, 240, 250), c(24, 164, 168), c(236, 196, 132), c(226, 92, 66)
		local MINT, DARK, INKBLUE = c(140, 224, 206), c(10, 48, 66), c(18, 30, 84)
		local function sign(r) return { { coin(r, 0.1, 0, 0, 22), c(214, 234, 244) }, { raised(coin(r * 0.84, 0.05, 0, 0, 22), 0.1), c(30, 96, 196) }, { raised(plate(dropline(r * 0.6, 0, -0.02), 0.06), 0.15), c(10, 24, 80) } } end
		local function spiral(R, turns, w0, z) -- flat snail line for the badge
			local t, n = {}, few(26, 12)
			for i = 0, n do local q = i / n; local w = 2 * pi * turns * q; local d = R * (1 - q) + 0.02; table.insert(t, { cos(w + 3.6) * d, sin(w + 3.6) * d }) end
			return raised(band(t, w0, 0.1), z or 0)
		end
		local k, back = encase(s, { border = BORDER, off = off ~= 0 and off or nil, label = label, id = "splash", grade = "8", note = "FIRST SERIES  -  CARD 31 / 60\nTESTED AND SEALED", icon = function() return tint({ { coin(1.0, 0.08, 0, 0, 24), c(44, 128, 220) }, { raised(puff(dropline(0.72), 0.24), 0.08), c(226, 244, 252), 60 } }) end })
		k = k:turn(CF(off, 0, 0)) -- a bad print does not sit in the middle
		paper(k, { id = "splash", body = c(80, 162, 220), cloud = c(134, 200, 238), text = c(14, 24, 70), line = NAVY, bar = c(206, 160, 50), kind = "Fountain snail.  Length: 90 cm,  weight: 31 kg.",
			about = "Carries a fountain on its shell and always smells fresh.\nIts slime is good for flowers.   Size 52   No. 31" })
		monster(k, { id = "splash", name = label, ink = c(16, 22, 60), power = "100", red = c(206, 20, 32), attack = "SPLASH SPIN", hit = "40", rows = INKBLUE, sign = sign, badge = function() return { { spiral(0.56, 2.2, 0.16), CORAL } } end, from = -2.2, hates = c(226, 84, 50), likes = c(80, 180, 84),
			first = '<font weight="heavy" color="#A80C1C">Power: Morning Shower</font>  Once a turn Splashtle\nmay wash one of your cards. A clean card counts\ntwice.  (Please do not try this with a real card,\nit is made of paper.)',
			second = "Turn around once. Everybody\nnext to you gets wet." })
		-- the price of the second attack: drops, three above and two below
		k:mesh("splash.drops" .. drops, function()
			local t = {}
			for i, p in { { -5.03, -4.42 }, { -4.02, -4.42 }, { -3.01, -4.42 }, { -4.52, -5.36 }, { -3.51, -5.36 } } do if i <= drops then for _, q in sign(0.45) do table.insert(t, { G.move(q[1], CF(p[1], p[2], 0)), q[2] }) end end end
			return tint(t)
		end, ALL, "Glossy", { at = CF(0, 0, 0.1) })

		local a = k:turn(CF(ART.x, ART.y, 0.08))
		local w, h = ART.w / 2, ART.h / 2
		a:part(CF(0, 0, 0.02), ART.w, ART.h, 0.08, c(24, 34, 104), "Smooth")
		a:mesh("splash.foil", function() -- shiny spots of the foil
			local t, layer = {}, layers()
			for i = 1, few(110, 34) do
				local x, y, d = -4.8 + 9.3 * some(i, 1), -1.9 + 5.0 * some(i, 2), 0.08 + 0.24 * some(i, 3) ^ 2
				table.insert(t, { tile(x, y, x + d * 1.5, y + d, 0.03 + 0.02 * layer(x, y, x + d * 1.5, y + d)), i % 4 == 0 and c(40, 150, 150) or i % 4 == 1 and c(60, 96, 190) or i % 4 == 2 and c(38, 62, 150) or c(24, 108, 96) })
			end
			return tint(t)
		end, ALL, "Flat", { at = CF(0, 0, 0.06) })
		sparkle(a, "splash.star", { { -0.75, 2.75, 0.42, 4, c(150, 220, 250) }, { 4.15, 2.65, 0.62, 4, c(244, 250, 255) }, { 4.35, 0.75, 0.42, 4, c(150, 220, 250) }, { -4.35, 0.2, 0.62, 4, c(244, 250, 255) }, { 3.35, 1.75, 0.42, 8, c(150, 220, 250) }, { -0.95, 1.2, 0.42, 4, c(244, 250, 255) } }, 4)
		local function crest(y, high, phase, wide) -- the top line of the water with small pointed waves
			local t, n = {}, few(40, 20)
			for i = 0, n do local x = -wide + 2 * wide * i / n; t[i + 1] = { x, y + high * (1 - abs(sin(x * 1.05 + phase)) ^ 0.8) } end
			return t
		end
		local function pool(y, high, phase, wide) local t = crest(y, high, phase, wide); local r = {}; for i = #t, 1, -1 do table.insert(r, t[i]) end; table.insert(r, { -wide, -h }); table.insert(r, { 0, -h }); table.insert(r, { wide, -h }); return r end
		a:limb("Sea", nil, "slide x 0.16 5"):mesh("splash.sea", function()
			local m = puff(pool(-2.0, 0.4, 0.4, w - 0.16), 0.4, { p = 6, mid = { 0, -2.8 } })
			return tint({ { m, c(24, 84, 172), 50 }, { raised(band(crest(-2.02, 0.4, 0.4, w - 0.3), 0.12, 0.1), 0.34), c(110, 190, 240) } })
		end, ALL, "Stud", { at = CF(0, 0, 0.05) })
		a:limb("Surf", nil, "slide y 0.09 4 sine 0.3"):mesh("splash.surf", function() -- in front of the snail
			local m = puff(pool(-2.92, 0.5, 1.3, w - 0.12), 1.02, { p = 7, mid = { 0, -3.15 } })
			return tint({ { m, WATER, 50 }, { raised(band(crest(-2.95, 0.5, 1.3, w - 0.26), 0.15, 0.12), 0.92), FOAM, 50 }, { raised(band(crest(-3.24, 0.24, 0.3, w - 0.5), 0.07, 0.06), 0.98), c(96, 176, 236), 50 } })
		end, ALL, "Smooth", { at = CF(0, 0, 0.3) })

		-- the snail, drawn a little bigger than it is
		local who = scaled(a:limb("Snail", CF(0, -3.05, 0.2), "slide x 0.14 5.2"), 0.86)
		local soft = { crease = 60 }
		who:mesh("splash.body", function()
			local foot = smooth({ { -4.1, 0.1 }, { -2.6, -0.1 }, { 0, -0.12 }, { 2.8, -0.05 }, { 5.0, 0.3 }, { 3.6, 1.05 }, { 1.6, 1.6 }, { -1.0, 1.8 }, { -2.9, 1.6 }, { -4.1, 0.95 } }, 3)
			local m, z = puff(shifted(foot, 0, 0.12), 1.0, { mid = { -0.2, 0.75 } })
			local t = { { puff(shifted(foot, 0, -0.1, 1.03), 0.8, { mid = { -0.4, 0.55 } }), MINT, 60 }, { raised(m, 0.08), TURQ, 60 } }
			for _, q in { { 3.3, 0.66, 0.42 }, { 3.95, 0.5, 0.26 }, { 2.75, 1.02, 0.26 } } do table.insert(t, { raised(patch(oval(q[1], q[2], q[3], q[3] * 0.8, 12), z, 0.04), 0.08), c(84, 206, 196), 60 }) end
			-- the soft rim where the shell sits on the body
			table.insert(t, { raised(puff(smooth({ { -1.9, 1.0 }, { -0.9, 0.62 }, { 0.6, 0.55 }, { 2.4, 0.75 }, { 3.15, 1.2 }, { 2.5, 1.62 }, { 0.6, 1.95 }, { -1.1, 2.0 }, { -1.85, 1.6 } }, 3), 1.5, { p = 3 }), 0.06), c(34, 178, 178), 60 })
			return tint(t)
		end, ALL, "Stud", soft)
		local NECK = { { -1.35, 0.7 }, { -1.65, 1.8 }, { -1.62, 2.7 }, { -1.8, 3.5 }, { -2.4, 4.05 }, { -3.2, 4.12 }, { -4.05, 3.75 }, { -4.4, 3.0 }, { -4.05, 2.25 }, { -3.7, 1.55 }, { -3.8, 0.85 }, { -3.95, 0.35 }, { -2.7, 0.25 } }
		local head = who:limb("Head", CF(-2.6, 1.0, 0.25), "turn z 3 5 sine 0.2"):turn(CF(2.6, -1.0, 0))
		head:mesh("splash.head", function()
			return (puff(smooth(NECK, 3), 1.45, { mid = { -2.95, 2.6 }, rows = 6 }))
		end, TURQ, "Stud", soft)
		head:mesh("splash.face", function()
			local _, z = puff(smooth(NECK, 3), 1.45, { mid = { -2.95, 2.6 }, rows = 6 })
			local t = { { patch(smooth({ { -3.35, 1.9 }, { -2.75, 1.95 }, { -2.3, 1.6 }, { -2.35, 0.95 }, { -2.85, 0.7 }, { -3.35, 0.9 }, { -3.5, 1.4 } }, 3), z, 0.08, 0.05), MINT, 60 } } -- a light spot on the chest
			for _, y in plain and {} or { 1.02, 1.32, 1.62 } do table.insert(t, { stripe({ { -3.3, y + 0.04 }, { -2.9, y - 0.03 }, { -2.42, y + 0.04 } }, 0.05, z, 0.12), c(92, 188, 176) }) end
			-- an open smile with a tongue
			table.insert(t, { patch(smooth({ { -4.0, 3.02 }, { -3.55, 2.86 }, { -3.0, 2.8 }, { -2.3, 2.98 }, { -2.5, 2.5 }, { -3.0, 2.26 }, { -3.6, 2.4 } }, 3), z, 0.07), DARK, 60 })
			table.insert(t, { patch(smooth({ { -3.55, 2.5 }, { -3.1, 2.64 }, { -2.7, 2.56 }, { -2.95, 2.36 }, { -3.3, 2.34 } }, 3), z, 0.12), c(240, 112, 104), 60 })
			for _, q in { { -2.05, 3.05, 0.5, 0.32 }, { -4.2, 3.15, 0.22, 0.26 } } do table.insert(t, { patch(oval(q[1], q[2], q[3], q[4], 12), z, 0.05), c(96, 214, 200), 60 }) end -- cheeks
			for _, q in { { V(-4.25, 2.75, 0.35), V(-4.7, 2.7, 0.5), V(-5.05, 2.95, 0.6) }, { V(-4.05, 2.4, 0.45), V(-4.45, 2.2, 0.6), V(-4.85, 2.3, 0.7) } } do table.insert(t, { G.tube(q, { 0.16, 0.12, 0.1 }, { n = few(8, 5) }), TURQ, 60 }); table.insert(t, { G.move(G.scale(G.super(2, 2, { n = few(8, 5) }), 0.34, 0.34, 0.34), CF(q[3])), CORAL, 60 }) end -- feelers
			return tint(t)
		end, ALL, "Flat", soft)
		for i, q in { { -3.4, 3.8, -0.42, 1.65 }, { -2.45, 3.9, 0.14, 1.9 } } do
			local eye, top = head:limb("Eye" .. i, CF(q[1], q[2], 0.75), "turn z 6 5 sine " .. i * 0.18), V(q[3], q[4], 0.1)
			local look = CF(top) * ry(-12) * rx(6)
			if plain then eyeballs(eye, look, { { 0, 1.24, c(246, 248, 244) }, { 0.2, 1.0, c(24, 70, 150) }, { 0.36, 0.8, c(14, 16, 28) } }) end
			eye:mesh("splash.eye" .. i, function()
				local ball = plain and {} or { { G.move(cap(0.62, 180, 18, 8), CF(top)), c(246, 248, 244), 60 }, { G.move(cap(0.638, 44, 16, 3), look), c(24, 70, 150), 60 }, { G.move(cap(0.654, 33, 16, 2), look), c(14, 16, 28), 60 } }
				return tint({ { G.tube({ V(0, -0.35, 0), V(q[3] * 0.35, q[4] * 0.45, 0.05), top }, { 0.34, 0.21, 0.24 }, { n = few(10, 6) }), TURQ, 60 },
					{ G.move(cap(few(0.69, 0.78), 90, 18, 4), CF(top) * rx(-120)), c(20, 142, 148), 60 }, { G.move(cap(few(0.69, 0.78), 90, 18, 4), CF(top) * rx(140)), c(20, 142, 148), 60 }, -- lids
					{ G.move(cap(few(0.67, 0.76), 12, 8, 1), look * ry(16) * rx(-18)), c(255, 255, 255), 60 }, unpack(ball) })
			end, ALL, "Gloss")
		end
		-- the shell: one striped tube that winds inwards. Its mouth is hidden in the soft rim of the body
		who:mesh("splash.shell", function()
			local pts, fat = {}, {}
			local n, turns, A, q, sides = few(66, 30), 2.7, 3.2, 0.5, few(14, 7)
			for i = 0, n do
				local t = turns * i / n
				local R, ang = A * q ^ t, rad(248) - 2 * pi * t
				table.insert(pts, V(cos(ang) * R * (1 + q) / 2, sin(ang) * R * (1 + q) / 2, 0.75 * (1 - R / A)))
				table.insert(fat, R * (1 - q) / 2 * 1.1 * min(1, 0.55 + 3.4 * t)) -- the mouth is thinner, so that it stays inside the rim
			end
			return tint({ { G.tube(pts, fat, { n = sides }), function(i) local seg = floor((i - 1) / (2 * sides)); return seg % 6 < 2 and CORAL or seg % 6 == 2 and c(246, 150, 96) or SAND end, 60 },
				{ G.move(G.scale(G.super(2, 2, { n = few(10, 5) }), 1.0, 1.0, 0.7), CF(0, 0, 0.68)), CORAL, 60 } })
		end, ALL, "Stud", { crease = 60, at = CF(1.35, 3.3, 0.45) })
		-- fountain on top
		local top = who:turn(CF(1.35, 5.62, 0.68))
		top:mesh("splash.spout", function() return G.lathe({ { 0.3, 0.42 }, { 0.62, 0.42 }, { 0.66, 0.24 }, { 0.5, 0.1 }, { 0.72, -0.35 }, { 0.3, -0.5 } }, { n = few(18, 9), closed = true }) end, CORAL, "Gloss", { crease = 40 })
		top:limb("Water", CF(0, 0.35, 0), "slide y 0.16 2.5 up"):mesh("splash.water", function()
			local t, n = { { G.tube({ V(0, -0.5, 0), V(0, 0.45, 0), V(0, 1.05, 0) }, { 0.22, 0.2, 0.06 }, { n = few(8, 5) }), FOAM, 60 } }, few(8, 5)
			for _, q in { { 1, 1 }, { -1, 1 }, { 0.6, 1.2 }, { -0.6, 1.2 } } do
				local p = {}
				for i = 0, n do local x = i / n; p[i + 1] = V(q[1] * (0.05 + 1.35 * x), -0.4 + q[2] * (3.4 * x - 3.4 * x * x), q[2] == 1 and 0.2 or -0.1) end
				table.insert(t, { G.tube(p, plain and 0.13 or { 0.17, 0.17, 0.16, 0.15, 0.14, 0.13, 0.12, 0.1, 0.05 }, { n = few(8, 5) }), q[2] == 1 and c(120, 206, 246) or FOAM, 60 })
			end
			for _, p in { { 1.7, 0.1 }, { -1.68, 0.05 }, { 0.42, 1.12 }, { -0.4, 1.2 } } do table.insert(t, { G.move(puff(dropline(0.2), 0.16), CF(p[1], p[2], 0.05)), FOAM, 60 }) end
			return tint(t)
		end, ALL, "Gloss")
		seriesback(back)
	end)

	---------------------------------------------------------------- BLAZARD: hopping frilled lizard, its collar looks like a camp fire
	Items.add("blazard", { name = "Blazard", family = "Cards", level = "Epic", yaw = -14, row = 22 }, function(s)
		plain = s.rec ~= nil
		local flames = s:check("count", 4, 3)
		local BAR = s:check("color", c(214, 158, 40), c(166, 172, 184))
		local label = s:check("label", "BLAZARD", "BLAZZARD")
		local upright = s:check("seams", false, true)
		local HOT, CORE, DARK, SKIN, BAND, CREAMY, BONE = c(224, 74, 26), c(250, 196, 70), c(44, 14, 22), c(132, 38, 42), c(92, 22, 32), c(236, 200, 150), c(244, 226, 190)
		local function sign(r) return { { coin(r, 0.12, 0, 0, 22), c(196, 40, 34) }, { raised(plate(flameline(r * 0.74, 0, -0.02), 0.05), 0.12), CORE } } end
		local k, back = encase(s, { border = c(238, 188, 44), label = label, id = "blaze", grade = "10", note = "FIRST SERIES  -  CARD 06 / 60\nTESTED AND SEALED", icon = function() return tint({ { coin(1.0, 0.08, 0, 0, 24), c(196, 40, 34) }, { raised(plate(flameline(0.76), 0.1, 0.04), 0.08), c(246, 140, 40) }, { raised(plate(flameline(0.44, 0, -0.2), 0.06), 0.18), c(252, 222, 110) } }) end })
		paper(k, { id = "blaze", body = c(228, 124, 92), cloud = c(242, 164, 128), text = c(62, 16, 20), line = c(60, 18, 22), bar = BAR, kind = "Fire lizard.  Height: 1.70 m,  weight: 90 kg.",
			about = "Its collar lights up when it is happy. Known to set off\nfire alarms just by dancing.   Size 76   No. 06" })
		monster(k, { id = "blaze", name = label, ink = c(40, 14, 18), power = "120", red = c(190, 14, 26), attack = "HOT HOP", hit = "100", rows = c(62, 16, 20), sign = sign, badge = function() return { { plate(flameline(0.58), 0.08), HOT }, { raised(plate(flameline(0.33, 0, -0.16), 0.04), 0.08), CORE } } end, from = -3.15, hates = c(60, 140, 214), likes = c(120, 84, 60),
			first = '<font weight="heavy" color="#7A1FA0">Power: Warm Welcome</font>  Once a turn Blazard may\nlight the fireplace. Every card next to it gets warm\nand happy.  (This does not work in the rain, and\nnever close to the curtains.)',
			second = "Eat two marshmallows, then\nhop over the other player." })
		for i = 1, flames do -- the price of the second attack: flames in a square, every one flickers at its own time
			local x, y = i % 2 == 1 and -5.03 or -3.95, i <= 2 and -4.4 or -5.42
			k:limb("Flame" .. i, CF(x, y, 0.1), "glow 0.75 " .. (1.6 + 0.37 * i) .. " up " .. 0.21 * i):mesh("blaze.flame", function() return tint(sign(0.49)) end, ALL, "Glossy")
		end

		local a = k:turn(CF(ART.x, ART.y, 0.08))
		local w, h = ART.w / 2, ART.h / 2
		a:part(CF(0, 0, 0.02), ART.w, ART.h, 0.08, c(80, 16, 24), "Smooth")
		a:mesh("blaze.foil" .. (upright and "up" or ""), function() -- short streaks of light: they always lie, only a bad print has them upright
			local t, thick, n, layer = {}, few(0.15, 0.26), few(84, 40), layers()
			for i = 1, n do
				local long, x, y = 0.5 + 1.1 * some(i, 1), upright and ((i * 13) % n + 0.5) / n or some(i, 2), some(i, 3) -- upright: each one has a column of its own, so no two edges lie in one plane
				local tone = i % 5 == 0 and c(190, 156, 54) or i % 5 == 1 and c(232, 104, 50) or i % 5 == 2 and c(204, 60, 48) or c(150, 34, 52)
				local X, Y = upright and thick or long, upright and long or thick
				local px, py = -w + 0.05 + (2 * w - 0.1 - X) * x, -h + 0.05 + (2 * h - 0.1 - Y) * y
				table.insert(t, { tile(px, py, px + X, py + Y, 0.03 + 0.02 * layer(px, py, px + X, py + Y)), tone })
			end
			return tint(t)
		end, ALL, "Flat", { at = CF(0, 0, 0.06) })
		sparkle(a, "blaze.star", { { -4.05, 2.35, 0.62, 4, c(255, 236, 200) }, { -4.35, -0.55, 0.46, 8, c(255, 150, 90) }, { 3.95, 2.5, 0.62, 8, c(255, 236, 200) }, { 4.35, 0.9, 0.46, 4, c(255, 150, 90) }, { 2.75, 1.2, 0.46, 4, c(255, 236, 200) }, { -4.4, 1.0, 0.46, 4, c(255, 190, 120) } }, 3.6)
		a:limb("Glint", CF(0, 0, 0.17), "slide x 3.5 5.5"):mesh("blaze.glint", function() return join({ G.extrude({ { -1.2, -h }, { -0.4, -h }, { 0.9, h }, { 0.1, h } }, 0.04), G.extrude({ { 0.0, -h }, { 0.2, -h }, { 1.5, h }, { 1.3, h } }, 0.04) }) end, c(255, 190, 120), "Flat", { t = 0.6 })
		-- ground with glowing coals, and the shadow under the hopping lizard
		a:mesh("blaze.ground", function()
			local m, z = puff(inside(smooth({ { -w, -h }, { -w, -2.75 }, { -2.5, -2.4 }, { 0, -2.6 }, { 2.6, -2.35 }, { w, -2.8 }, { w, -h }, { 0, -h } }, 3), w, -h), 0.6, { p = 4, mid = { 0, -2.95 } })
			local t = { { m, c(52, 20, 26), 60 }, { patch(oval(0.25, -3.02, 5.2, 0.46, 24), z, 0.05), c(26, 8, 12), 60 } }
			for i = 1, 9 do
				local x, y = -4.45 + 1.1 * (i - 1) + 0.25 * some(i, 6), -3.12 + 0.36 * some(i, 7)
				table.insert(t, { G.move(plate(G.poly(5, 0.17 + 0.1 * some(i, 5), 70 * i), 0.15, 0.03), CF(x, y, z(x, y) - 0.03)), i % 2 == 0 and HOT or c(246, 150, 50) })
			end
			return tint(t)
		end, ALL, "Stud", { at = CF(0, 0, 0.05) })

		-- the lizard hops and leans to the left
		local who = scaled(a:limb("Blazard", CF(0.35, -2.92, 0.2), "slide y 0.22 2 up"), 0.82)
		local soft = { crease = 60 }
		who:limb("Tail", CF(1.0, 1.1, 0), "turn z 5 2.7 sine 0.2"):mesh("blaze.tail", function()
			local m, z = puff(smooth({ { -0.6, -0.6 }, { 0.9, -0.85 }, { 2.4, -0.6 }, { 3.45, 0.4 }, { 3.7, 1.7 }, { 3.3, 2.75 }, { 2.75, 2.95 }, { 3.0, 2.3 }, { 2.95, 1.5 }, { 2.35, 0.65 }, { 1.0, 0.45 }, { -0.4, 0.8 } }, 3), 0.75, { mid = { 1.6, -0.15 } })
			local t = { { m, SKIN, 60 } }
			for _, q in { { { 1.5, -0.78 }, { 1.72, -0.2 }, { 1.62, 0.5 } }, { { 2.3, -0.6 }, { 2.36, 0.05 }, { 2.1, 0.55 } }, { { 3.0, -0.12 }, { 2.86, 0.45 }, { 2.5, 0.8 } }, { { 3.52, 0.65 }, { 3.2, 1.0 }, { 2.8, 1.22 } }, { { 3.68, 1.55 }, { 3.35, 1.62 }, { 2.98, 1.7 } } } do table.insert(t, { stripe(curve(q, 6), 0.17, z, 0.08), BAND, 60 }) end
			return tint(t)
		end, ALL, "Stud", soft)
		-- the collar: ember plates like a fan, yellow in the middle and dark red at the tips
		local neck = CF(-0.55, 4.7, 0.2)
		who:limb("Collar", neck, "turn z 3.5 3.4"):mesh("blaze.collar", function()
			local t = {}
			for i = 0, 12 do
				local q, long = rz(-129 + 258 * i / 12 + 4), i % 2 == 0 and 2.85 or 2.45
				local z = i % 2 == 0 and 0.21 or 0
				table.insert(t, { G.move(plate({ { -0.3, 0.4 }, { 0.3, 0.4 }, { 0.72, 1.85 }, { 0.36, 2.2 }, { 0, long }, { -0.36, 2.2 }, { -0.72, 1.85 } }, 0.24, 0.07), q * CF(0, 0, z)), i % 2 == 0 and c(170, 30, 26) or c(140, 22, 26) })
				table.insert(t, { G.move(plate({ { -0.24, 0.4 }, { 0.24, 0.4 }, { 0.5, 1.7 }, { 0, long - 0.42 }, { -0.5, 1.7 } }, 0.08, 0.03), q * CF(0, 0, z + 0.24)), HOT })
				table.insert(t, { G.move(plate({ { -0.18, 0.4 }, { 0.18, 0.4 }, { 0.3, 1.45 }, { 0, long - 0.95 }, { -0.3, 1.45 } }, 0.07, 0.03), q * CF(0, 0, z + 0.32)), c(248, 164, 50) })
			end
			return tint(t)
		end, ALL, "Glossy")
		local BELLY = smooth({ { -0.95, 4.0 }, { -1.22, 3.2 }, { -1.32, 2.2 }, { -1.1, 1.3 }, { -0.4, 0.85 }, { 0.35, 1.05 }, { 0.66, 1.9 }, { 0.5, 3.0 }, { 0.05, 4.0 } }, 3)
		local function trunk() return puff(smooth({ { -0.95, 4.35 }, { -1.5, 3.3 }, { -1.65, 2.2 }, { -1.4, 1.1 }, { -0.4, 0.55 }, { 0.9, 0.6 }, { 1.6, 1.4 }, { 1.5, 2.6 }, { 0.85, 3.7 }, { 0.2, 4.45 } }, 3), 1.1, { mid = { -0.1, 2.3 }, rows = 6 }) end
		who:mesh("blaze.body", function()
			local m, z = trunk()
			return tint({ { m, SKIN, 60 }, { patch(BELLY, z, 0.05, 0.03), CREAMY, 60 } })
		end, ALL, "Stud", { crease = 60, at = CF(0.05, 0, 0.3) })
		who:mesh("blaze.lines", function() -- folds of the belly
			local _, z = trunk()
			local t = {}
			for _, q in { { 1.2, -1.02, 0.42 }, { 1.68, -1.22, 0.58 }, { 2.18, -1.3, 0.62 }, { 2.68, -1.26, 0.55 }, { 3.18, -1.18, 0.44 }, { 3.62, -1.06, 0.27 } } do table.insert(t, stripe(curve({ { q[2], q[1] + 0.07 }, { q[2] * 0.6 + q[3] * 0.4, q[1] - 0.05 }, { q[2] * 0.3 + q[3] * 0.7, q[1] - 0.06 }, { q[3], q[1] + 0.05 } }, 5), 0.08, z, 0.12)) end
			return join(t)
		end, c(196, 142, 98), "Smooth", { crease = 60, at = CF(0.05, 0, 0.3) })
		-- long legs like a kangaroo: the left foot goes up, the right one pushes off
		for _, q in { 1, -1 } do
			who:mesh("blaze.leg" .. (q > 0 and "R" or "L"), function()
				local thigh, z = puff(flip(smooth({ { 0.55, 0.75 }, { 0.75, 2.0 }, { 1.5, 2.75 }, { 2.4, 2.35 }, { 2.6, 1.2 }, { 1.9, 0.35 } }, 3), q), 0.95)
				local t = { { thigh, SKIN, 60 } }
				for _, p in { { { 1.35, 2.62 }, { 1.75, 2.3 }, { 2.1, 2.48 } }, { { 1.85, 2.1 }, { 2.15, 1.85 }, { 2.52, 1.98 } }, { { 2.0, 1.55 }, { 2.28, 1.38 }, { 2.6, 1.5 } } } do table.insert(t, { stripe(curve(flip(p, q), 6), 0.15, z, 0.09), BAND, 60 }) end
				local at = CF(q * 0.95, 0.35, 0.45) * rz(q > 0 and -7 or -13) * CF(q * -0.95, -0.35, 0)
				table.insert(t, { G.move((puff(flip(smooth({ { 0.7, -0.05 }, { 0.75, 0.5 }, { 1.7, 0.8 }, { 3.05, 0.55 }, { 3.2, 0.05 }, { 2.0, -0.16 } }, 3), q), 0.95, { p = 3 })), at), SKIN, 60 })
				for i = 0, 2 do table.insert(t, { G.move((puff(smooth({ { 0.19, -0.16 }, { 0.18, 0.2 }, { 0, 0.32 }, { -0.18, 0.2 }, { -0.19, -0.16 } }, 2), 0.5, { p = 1.8 })), at * CF(q * (1.25 + i * 0.72), 0.06, 0.56)), BONE, 50 }) end
				return tint(t)
			end, ALL, "Stud", { crease = 60, at = CF(q > 0 and 0.1 or -0.05, q > 0 and 0 or 0.12, 0.25) })
			who:limb(q > 0 and "ArmR" or "ArmL", CF(q > 0 and 0.75 or -1.2, q > 0 and 3.2 or 3.45, 0.7), "turn z " .. 9 * q .. " 2 up 0.1"):turn(rz(q > 0 and -26 or -20)):mesh("blaze.arm" .. (q > 0 and "R" or "L"), function()
				local t = { { puff(flip(smooth({ { -0.35, 0.3 }, { 0.5, 0.35 }, { 1.15, 0.05 }, { 1.6, 0.55 }, { 1.95, 0.25 }, { 1.65, -0.45 }, { 0.95, -0.6 }, { 0.2, -0.4 }, { -0.35, -0.3 } }, 3), q), 0.62, { mid = { q * 0.8, -0.1 } }), SKIN, 60 } }
				for i = 0, 2 do table.insert(t, { G.move(G.lathe({ { 0.13, 0 }, { 0.1, 0.24 }, { 0, 0.52 } }, { n = few(8, 5) }), CF(q * (1.62 + 0.13 * i), 0.5 - 0.32 * i, 0.22) * rz(q * (-22 - 32 * i))), BONE, 60 }) end
				return tint(t)
			end, ALL, "Stud", soft)
		end
		-- head: wide jaws, open mouth, turned to the left
		local head = who:limb("Head", neck * CF(-0.05, 0.1, 0.4), "turn z 4 3.1 sine 0.4"):turn(ry(-13) * rz(5))
		head:limb("Jaw", CF(0, -0.1, 0), "turn x 8 3.1 up"):mesh("blaze.jaw", function()
			local m, z = puff(smooth(mirror({ { 0, -1.75 }, { 0.75, -1.55 }, { 1.2, -0.9 }, { 1.15, 0.0 }, { 0, 0.3 } }), 3), 0.75, { mid = { 0, -0.7 }, p = 3 })
			local t = { { m, SKIN, 60 }, { patch(smooth(mirror({ { 0, -1.42 }, { 0.6, -1.26 }, { 0.92, -0.75 }, { 0.85, 0.05 }, { 0, 0.1 } }), 3), z, 0.05), c(30, 6, 12), 60 },
				{ patch(smooth(mirror({ { 0, -1.3 }, { 0.36, -1.2 }, { 0.44, -0.85 }, { 0.3, -0.3 }, { 0, -0.2 } }), 3), z, 0.1, 0.03), c(214, 72, 80), 60 }, { stripe({ { 0, -1.12 }, { 0, -0.7 }, { 0, -0.3 } }, 0.05, z, 0.14), c(150, 34, 50) } }
			for _, x in { -0.62, 0.62 } do table.insert(t, { G.move(G.lathe({ { 0.15, 0 }, { 0.12, 0.2 }, { 0, 0.44 } }, { n = few(8, 5) }), CF(x, -1.26, 0.74)), BONE, 60 }) end
			return tint(t)
		end, ALL, "Stud", soft)
		local function skull() return puff(smooth(mirror({ { 0, -0.42 }, { 0.8, -0.5 }, { 1.4, -0.2 }, { 1.55, 0.45 }, { 1.15, 1.1 }, { 0.5, 1.42 }, { 0, 1.45 } }), 3), 1.0, { mid = { 0, 0.25 }, p = 2.8, rows = 6 }) end
		local function muzzle() return puff(smooth(mirror({ { 0, -0.46 }, { 0.72, -0.5 }, { 1.0, -0.22 }, { 0.72, 0.14 }, { 0, 0.26 } }), 3), 1.28, { mid = { 0, -0.12 }, p = 3 }) end
		head:mesh("blaze.head", function() return join({ (skull()), (muzzle()) }) end, SKIN, "Stud", soft)
		local function eyeat(q, z) return CF(q * 0.78, 0.5, z(q * 0.78, 0.5) - 0.16) * ry(q * 12) end
		if plain then -- balls and a slit
			local _, z = skull()
			for _, q in { 1, -1 } do
				eyeballs(head, eyeat(q, z), { { -0.07, 1.0, c(60, 14, 20) }, { 0, 0.95, c(252, 196, 44) } })
				head:part(eyeat(q, z) * ry(q * -18) * CF(0, 0, 0.45), 0.2, 0.56, 0.1, INK, "Flat")
			end
		end
		head:mesh("blaze.face", function()
			local _, z = skull()
			local _, nose = muzzle()
			local t = {}
			for i, x in { -1.02, -0.56, 0, 0.56, 1.02 } do table.insert(t, { G.move(G.lathe({ { 0, i % 2 == 1 and -0.46 or -0.3 }, { 0.1, -0.16 }, { 0.15, 0.1 } }, { n = few(8, 5) }), CF(x, -0.42 + 0.06 * abs(x), 0.98 - 0.36 * abs(x))), BONE, 60 }) end -- teeth
			for _, q in { 1, -1 } do
				table.insert(t, { patch(oval(q * 0.27, 0.0, 0.2, 0.13, 10, q * 20), nose, 0.03), DARK, 60 })
				table.insert(t, { patch(smooth({ { q * 0.26, 0.72 }, { q * 0.72, 1.06 }, { q * 1.32, 1.04 }, { q * 1.36, 0.82 }, { q * 0.82, 0.8 } }, 3), z, 0.26), c(64, 12, 16), 40 }) -- brow
				local eye = eyeat(q, z)
				table.insert(t, { G.move(cap(few(0.515, 0.55), few(9, 12), 8, 1), eye * ry(q * -18 + 13) * rx(-19)), c(255, 255, 255), 60 })
				if plain then continue end -- the balls are already there
				table.insert(t, { G.move(cap(0.46, 82, 18, 4), eye), c(60, 14, 20), 60 }) -- dark rim
				table.insert(t, { G.move(cap(0.475, 62, 18, 4), eye), c(252, 196, 44), 60 })
				table.insert(t, { G.move(cap(0.482, 34, 16, 2), eye * ry(q * -18)), c(246, 146, 30), 60 })
				table.insert(t, { G.move(G.scale(cap(0.492, 33, 12, 3), 0.42, 1.04, 1.02), eye * ry(q * -18)), INK, 60 })
			end
			for i, y in { 0.62, 0.98 } do table.insert(t, { patch({ { -0.2, y - 0.1 }, { 0, y - 0.22 }, { 0.2, y - 0.1 }, { 0, y + 0.24 } }, z, 0.08), i == 1 and HOT or c(248, 164, 50), 20 }) end
			return tint(t)
		end, ALL, "Gloss")
		seriesback(back)
	end)

	---------------------------------------------------------------- MIDNIGHT LOTUS: night-blue flower on a dark pond in front of the full moon, card in a stone frame
	Items.add("midnightlotus", { name = "Midnight Lotus", family = "Cards", level = "Legendary", yaw = -14, row = 22 }, function(s)
		plain = s.rec ~= nil
		local petals = s:check("count", 7, 6)
		local BORDER = s:check("color", c(20, 20, 22), c(234, 230, 220))
		local label = s:check("label", "MIDNIGHT LOTUS", "MIDNIGHT LOTIS")
		local round = s:check("seams", 1.0, 0.12)
		local STONE, SPOT, PALE, PAPER, WRITING = c(116, 82, 66), c(82, 58, 52), c(146, 110, 90), c(210, 198, 164), c(206, 210, 214)
		local PETAL, EDGE, MOON = c(38, 40, 104), c(96, 142, 206), c(226, 216, 172)
		local function moon(r, z) -- full moon with craters
			local spots = {}
			for i, q in { { -0.35, 0.35, 0.26 }, { 0.3, 0.48, 0.17 }, { 0.42, -0.05, 0.24 }, { -0.1, -0.35, 0.3 }, { -0.55, -0.12, 0.14 }, { 0.1, 0.1, 0.1 }, { 0.45, -0.5, 0.13 } } do
				spots[i] = { oval(q[1] * r, q[2] * r, q[3] * r * 1.7, q[3] * r * 1.55, 14), c(182, 168, 124) }
			end
			return field(oval(0, 0, r * 2, r * 2, 32), z, MOON, spots)
		end
		local k, back = encase(s, { border = BORDER, wide = 0.675, high = 0.8, bordermat = "Smooth", radius = round, label = label, id = "lotus", grade = "9", note = "FIRST PRINTING  -  CARD 01 / 01", frame = c(26, 26, 36), plate = c(222, 216, 200), box = c(40, 42, 104), ink = c(30, 32, 78), icon = function()
			local t = { { coin(1.0, 0.08, 0, 0, 26), c(28, 32, 88) } }
			for _, q in moon(0.72, 0.14) do table.insert(t, { raised(q[1], 0.08), q[2], q[3] }) end
			return tint(t)
		end })
		-- the stone frame: left, right, above the picture, under it, at the bottom. A polished stone with single small chips, all in one plane, so the studs run through them.
		-- Few enough that the studs stay the stronger pattern
		k:mesh("lotus.stone", function()
			local t = {}
			for i, q in { { -5.825, -8.25, -5.05, 8.25, 0 }, { 5.05, -8.25, 5.825, 8.25, 0 }, { -5.06, 7.3, 5.06, 8.25, 0.004 }, { -5.06, -1.75, 5.06, -0.82, 0.004 }, { -5.06, -8.25, 5.06, -7.08, 0.004 } } do
				local size, spots = few(0.39, 0.6), {}
				local n, m = max(1, floor((q[3] - q[1]) / size + 0.5)), max(1, floor((q[4] - q[2]) / size + 0.5))
				local w, h = (q[3] - q[1]) / n, (q[4] - q[2]) / m
				for x = 0, n - 1 do for y = 0, m - 1 do -- every chip stays in a square of its own, so they never touch
					local j = x * 53 + y
					if some(j, i) < 0.34 then
						local r = few(0.06, 0.11) + 0.1 * some(j, i + 5) ^ 2
						local u, v = (w / 2 - r - few(0.02, 0.07)) * (2 * some(j, i + 9) - 1), (h / 2 - r - few(0.02, 0.07)) * (2 * some(j, i + 14) - 1)
						table.insert(spots, { shifted(G.poly(5 + j % 2, 1, 40 * j), q[1] + w * (x + 0.5) + u, q[2] + h * (y + 0.5) + v, r), j % 3 == 0 and PALE or j % 3 == 1 and SPOT or c(98, 66, 56) })
					end
				end end
				for _, p in field({ { q[1], q[2] }, { q[3], q[2] }, { q[3], q[4] }, { q[1], q[4] } }, 0.12 - q[5], STONE, spots) do table.insert(t, p) end
			end
			return tint(t)
		end, ALL, "Stud")
		-- picture and text box are pressed into the stone: light edges top and left, dark ones bottom and right
		local PW, PH = 9.7, 7.7
		k:mesh("lotus.edges", function()
			local t = {}
			for _, q in { { 3.24, PW, PH }, { -4.42, 9.6, 4.9 } } do for _, b in bezel(q[2], q[3], 0.26, 0.34, { c(172, 134, 108), c(156, 120, 98), c(62, 44, 40), c(74, 52, 46) }) do table.insert(t, { G.move(b[1], CF(0, q[1], 0)), b[2], b[3] }) end end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.06) })
		k:mesh("lotus.title" .. string.gsub(label, " ", "_"), function() return (letters(label, 0.7, { bold = 1.7, left = true, depth = 0.1 })) end, WRITING, "Smooth", { at = CF(-5.1, 7.83, 0.1) })
		k:mesh("lotus.costsign", function() return tint(moon(0.42, 0.16)) end, ALL, "Smooth", { at = CF(4.95, 7.83, 0.1) })
		k:mesh("lotus.kindname", function() return (letters("NIGHT BLOOM", 0.58, { bold = 1.7, left = true, depth = 0.1 })) end, WRITING, "Smooth", { at = CF(-5.05, -1.32, 0.1) })
		small(k, "lotus3", -5.05, 3.0, -7.6, 0.5, "Painted by moonlight, W. Moon", { color = WRITING, font = SERIF })
		k:part(CF(0, -4.42, 0.1), 9.6, 4.9, 0.1, PAPER, "Flat") -- the last words stand on it
		k:mesh("lotus.parchment", function() -- old paper: lighter and darker patches, a small moon at the end
			local t = {}
			local nx, ny = few(11, 5), few(6, 3)
			for i = 0, nx * ny - 1 do
				local tone = some(i, 10)
				local x, y, p = -4.7 + 9.4 * (i % nx + 0.5) / nx, -2.35 + 4.7 * (floor(i / nx) + 0.5) / ny, {}
				for j = 0, 5 do local a, d = 2 * pi * j / 6, 0.42 + 0.3 * some(i * 6 + j, 8); p[j + 1] = { x + cos(a) * 9.4 / nx * d, y + sin(a) * 4.7 / ny * d } end
				if tone < 0.34 or tone > 0.6 then table.insert(t, { cover(inside(p, 4.75, -2.4, 2.4), 0.02 + 0.013 * (i % nx % 2 + floor(i / nx) % 2 * 2)), tone < 0.34 and c(224, 214, 184) or c(196, 183, 148) }) end -- without an edge, or dark lines would run around them
			end
			for x = -1, 1, 2 do table.insert(t, { line(x * 1.9 - 1.1, x * 1.9 + 1.1, -1.76, few(0.07, 0.16), 0.07), c(120, 92, 80) }) end
			for _, q in moon(0.42, 0.14) do table.insert(t, { G.move(q[1], CF(0, -1.76, 0)), q[2], q[3] }) end
			return tint(t)
		end, ALL, "Flat", { at = CF(0, -4.42, 0.15) })
		small(k, "lotus1", -4.3, 4.4, -3.9, 2.3, "Opens only when the moon is full.\nWhoever finds it may make a wish.\nThe wish comes true at midnight\nand is gone when the sun comes up.", { color = c(34, 28, 34), z = 0.19, font = SERIF })

		-- the picture: night sky, soft light around the moon, black pond
		local a = k:turn(CF(0, 3.24, 0.08))
		a:mesh("lotus.night", function() -- the sky is one field in three tones, so the studs run through the soft light
			local x, low, high, mid, marks = PW / 2, -1.7, PH / 2, 0.7, {} -- marks = directions from the moon, and the four corners
			for i = 1, few(40, 20) do marks[i] = 2 * pi * i / few(40, 20) end
			for _, q in { { x, high }, { -x, high }, { -x, low }, { x, low } } do table.insert(marks, math.atan2(q[2] - mid, q[1]) % (2 * pi)) end
			table.sort(marks)
			local function at(w, r) local u, v = cos(w), sin(w); r = min(r, x / max(abs(u), 1e-6), (v > 0 and high - mid or mid - low) / max(abs(v), 1e-6)); return V(u * r, v * r + mid, 0.06) end
			local t = { { tile(-x, -PH / 2, x, low, 0.06), c(14, 26, 62) } }
			for k, q in { { 0, 3.45, c(52, 74, 150) }, { 3.45, 4.1, c(34, 50, 120) }, { 4.1, 99, c(24, 34, 92) } } do
				local m = { v = {}, f = {} }
				for i, w in marks do
					local e, s = marks[i % #marks + 1], #m.v
					for j, p in { at(w, q[1]), at(w, q[2]), at(e, q[2]), at(e, q[1]) } do m.v[s + j] = p end
					table.insert(m.f, { s + 1, s + 2, s + 3 }); table.insert(m.f, { s + 1, s + 3, s + 4 })
				end
				t[k + 1] = { m, q[3] }
			end
			return tint(t)
		end, ALL, "Stud")
		a:mesh("lotus.water", function() -- the moon and small waves on the water
			local t = {}
			for _, q in { { 1.9, -2.0 }, { 2.4, -2.45 }, { 1.7, -2.9 }, { 2.2, -3.35 } } do table.insert(t, { line(-q[1], q[1] * 0.8, q[2], 0.16, 0.11), c(120, 134, 170) }) end
			local n = few(22, 8)
			for i = 1, n do local x, y = -4.65 + 8.5 * some(i, 11), -3.7 + 1.85 * ((i * 15) % n) / n; table.insert(t, { tile(x, y, x + 0.4 + 0.4 * some(i, 13), y + 0.07, 0.085), c(46, 70, 134) }) end
			return tint(t)
		end, ALL, "Smooth")
		a:limb("Moon", nil, "glow 0.86 8 up"):mesh("lotus.moon", function() return tint(moon(2.75, 0.3)) end, ALL, "Stud", { at = CF(0, 0.75, 0.08) })
		a:limb("Mist", nil, "slide x 0.35 9"):mesh("lotus.mist", function() local t = {}; for _, q in { { -3.1, 2.3, 1.5 }, { 3.0, 1.2, 1.3 }, { -3.2, -0.5, 1.2 }, { 2.9, 2.75, 0.9 } } do table.insert(t, plate(shifted(outline(2, few(0.26, 0.3), 0.125, 4), q[1], q[2], 1), 0.05)); table.insert(t, plate(shifted(outline(1.2 * q[3], few(0.2, 0.28), 0.095, 4), q[1] + 0.5, q[2] - few(0.28, 0.36), 1), 0.05)) end; return join(t) end, c(92, 112, 176), "Smooth", { at = CF(0, 0, 0.36) })
		a:mesh("lotus.reeds", function() -- grass and cattails left and right
			local t = {}
			for i, q in { { -4.45, 3.3, 5 }, { -4.1, 2.4, -4 }, { -3.75, 1.5, -10 }, { 4.45, 2.9, -5 }, { 4.1, 3.6, 3 }, { 3.7, 1.7, 10 }, { -4.6, 1.9, -8 }, { 4.62, 1.8, 8 } } do
				local at = CF(q[1], -2.3, 0) * rz(q[3])
				table.insert(t, { G.move(plate({ { -0.1, 0 }, { 0.1, 0 }, { 0, q[2] } }, 0.14, 0.03), at), i % 2 == 0 and c(20, 62, 62) or c(28, 84, 74) })
				if i < 7 and i % 3 ~= 0 then table.insert(t, { G.move(puff(outline(0.32, 0.95, 0.15, 4), 0.26), at * CF(0, q[2] - 0.2, 0)), c(110, 66, 50), 60 }) end
			end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.1) })
		local PADS = { { 0, -2.75, 6.4, 1.5 }, { -3.45, -3.3, 1.8, 0.56 }, { 3.5, -3.25, 1.9, 0.6 } }
		a:mesh("lotus.pads", function() -- lily pads with a light rim
			local t = {}
			for _, q in PADS do
				table.insert(t, { puff(oval(q[1], q[2], q[3], q[4], 28), 0.5, { p = 5 }), c(58, 136, 104), 60 })
				table.insert(t, { puff(oval(q[1], q[2] + 0.04, q[3] - 0.22, q[4] - 0.18, 28), 0.56, { p = 5 }), c(30, 96, 78), 60 })
			end
			return tint(t)
		end, ALL, "Stud", { at = CF(0, 0, 0.1) })
		a:mesh("lotus.veins", function()
			local t = {}
			for i = 2, 3 do
				local q = PADS[i]
				for _, w in { 12, 50, 90, 130, 168 } do local x, y = cos(rad(w)), sin(rad(w)); table.insert(t, band({ { q[1], q[2] - 0.12 }, { q[1] + x * q[3] * 0.36, q[2] - 0.02 + y * q[4] * 0.3 } }, 0.05, 0.05)) end
			end
			return join(t)
		end, c(64, 146, 110), "Smooth", { at = CF(0, 0, 0.64) })
		-- the flower: petals like a fan, they breathe
		local function petal(k) -- soft at the bottom, sharp tip
			local t = mirror({ { 0, 0 }, { 0.3, 0.42 }, { 0.54, 1.05 }, { 0.61, 1.65 }, { 0.52, 2.3 }, { 0.3, 2.9 }, { 0, 3.45 } })
			for i, p in t do t[i] = { p[1] * k, 0.09 * (k < 1 and 1 or 0) + p[2] * (k < 1 and k + 0.12 or 1) } end
			return t
		end
		local base = CF(0, -2.45, 0.62)
		for i = 1, petals do
			local q = i - (petals + 1) / 2 -- -3 .. 3
			local step = petals == 7 and 26 or 30
			local side = q == 0 and 0 or q / abs(q)
			a:limb("Petal" .. i, base * CF(q * 0.12, 0.06 * abs(q), (3 - abs(q)) * 0.17) * rz(-step * q), "turn z " .. -side * (2 + abs(q) * 1.6) .. " 6 up; turn x " .. (4 - abs(q)) .. " 6 up"):mesh("lotus.petal", function()
				local m, z = puff(petal(1), 0.42, { mid = { 0, 1.5 }, p = 1.7 })
				local t = { { m, EDGE, 30 }, { patch(petal(0.76), z, 0.05, 0.03), PETAL, 40 } }
				if plain then return tint(t) end -- the veins are too thin for the light copy
				table.insert(t, { stripe({ { 0, 0.4 }, { 0, 1.1 }, { 0, 1.8 }, { 0, 2.4 }, { 0, 2.95 } }, { 0.09, 0.08, 0.07, 0.05, 0.02 }, z, 0.1), c(92, 104, 190) })
				for _, x in { -1, 1 } do table.insert(t, { stripe({ { x * 0.12, 0.5 }, { x * 0.26, 1.1 }, { x * 0.3, 1.7 }, { x * 0.2, 2.3 } }, { 0.05, 0.05, 0.04, 0.015 }, z, 0.085), c(64, 72, 150) }) end
				return tint(t)
			end, ALL, "Smooth")
		end
		a:mesh("lotus.heart", function() -- green leaves in front, golden threads, seed head with dots
			local t = {}
			for _, q in { -1, 1, 0 } do table.insert(t, { G.move((puff(mirror({ { 0, -0.3 }, { 0.4, -0.05 }, { 0.42, 0.35 }, { 0, 0.95 } }), 0.35, { p = 1.8 })), CF(q * 0.62, -0.15, 0.1 - abs(q) * 0.08) * rz(-34 * q)), q == 0 and c(40, 116, 88) or c(30, 92, 72), 40 }) end
			for i = -5, 5 do local q = CF(0, 0.5, 0.1) * rz(-15 * i); table.insert(t, { G.move(G.tube({ V(0, 0.3, 0), V(0, 0.95, 0.12) }, { 0.04, 0.03 }, { n = 5 }), q), c(214, 156, 60), 60 }); table.insert(t, { G.move(G.scale(G.super(2, 2, { n = 5 }), 0.15, 0.2, 0.15), q * CF(0, 1.0, 0.13)), c(255, 214, 110), 60 }) end
			local m, z = puff(oval(0, 0.52, 1.5, 0.86, 22), 0.5, { p = 5 })
			table.insert(t, { raised(m, 0.12), c(88, 28, 66), 60 })
			for _, p in { { 0, 0.55 }, { 0.36, 0.62 }, { -0.36, 0.62 }, { 0.2, 0.36 }, { -0.2, 0.36 }, { 0.18, 0.76 }, { -0.18, 0.76 }, { 0.52, 0.45 }, { -0.52, 0.45 } } do table.insert(t, { raised(coin(0.085, 0.07, p[1], p[2], 8), 0.6), c(250, 206, 110) }) end
			return tint(t)
		end, ALL, "Gloss", { at = base * CF(0, 0, 0.62) })
		for i, q in { { 0.55, 5, 0 }, { -0.25, 6.3, 0.45 } } do -- glowing pollen rises
			a:limb("Pollen" .. i, base * CF(q[1], 0.6 + 0.5 * i, 1.27), "slide y 2.1 " .. q[2] .. " up " .. q[3] .. "; slide x 0.25 " .. q[2] * 0.6):mesh("lotus.pollen", function() return gemstar(0.19, 0.12, 0, 0, 0, 4, 0.36) end, c(255, 206, 84), "Neon", { crease = 10 })
		end

		-- back: brown with one full moon
		back:part(CF(0, 0, 0.03), W - 1.35, H - 1.6, 0.12, c(98, 66, 48), "Stud")
		back:mesh("lotus.back", function()
			local t = { { plate(oval(0, 0, 9.4, 13.4, 44), 0.1, 0.04), c(66, 42, 36) }, { raised(plate(oval(0, 0, 8.6, 12.6, 44), 0.05), 0.09), c(120, 82, 58) }, { raised(coin(3.15, 0.07, 0, 0, 36), 0.13), c(30, 36, 92) } }
			for _, q in moon(2.6, 0.12) do table.insert(t, { raised(q[1], 0.2), q[2], q[3] }) end
			for _, y in { 1, -1 } do -- a small lotus above and below, marks around the moon
				for i = -2, 2 do table.insert(t, { G.move(gemstar(1.0, 0.1, 0, 0.55, 0, 2, 0.22), CF(0, y * 4.35, 0.13) * rz(y > 0 and 0 or 180) * rz(-30 * i)), i % 2 == 0 and c(70, 84, 170) or c(48, 56, 134), 10 }) end
			end
			for i = 0, 11 do local w = rad(30 * i); table.insert(t, { raised(coin(0.13, 0.05, cos(w) * 3.62, sin(w) * 3.62, 8), 0.13), MOON }) end
			for _, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do table.insert(t, { gemstar(0.75, 0.12, q[1] * 4.75, q[2] * 7.05, 0, 4, 0.3), twotone(c(176, 134, 96), c(136, 96, 68)), 5 }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.08) })
	end)

	---------------------------------------------------------------- WINKLO PAINTER: silver prize card, Winklo with a big brush and a pencil
	Items.add("winklopainter", { name = "Winklo Painter", family = "Cards", level = "Mythic", yaw = -14, row = 22 }, function(s)
		plain = s.rec ~= nil
		local screws = s:check("count", 4, 3)
		local gold = s:check("color", true, false)
		local sign = s:check("label", "Wim", "Vim")
		local low = s:check("seams", 0, -0.8)
		local BRUSHED, WHITE = c(128, 131, 138), c(250, 250, 246)
		local PW, PH, PY = 10.5, 5.9, 1.85
		local function brushsign(z) -- small brush for the label plate
			return { { G.move(plate(outline(0.2, 1.05, 0.08), 0.1, 0.03), CF(-0.18, -0.24, z) * rz(-38)), c(36, 120, 66) }, { G.move(plate(outline(0.3, 0.2, 0.03), 0.12, 0.03), CF(0.22, 0.27, z) * rz(-38)), c(232, 190, 80) }, { G.move(plate(mirror({ { 0, -0.05 }, { 0.2, 0.05 }, { 0.17, 0.3 }, { 0, 0.52 } }), 0.12, 0.04), CF(0.26, 0.32, z) * rz(-38)), PINK } }
		end
		local k, back = encase(s, { border = c(226, 172, 50), label = "WINKLO PAINTER", id = "painter", grade = "10", note = "PRIZE CARD  -  NO. 001", frame = c(214, 158, 40), plate = c(30, 32, 44), ink = c(246, 214, 120), dim = c(214, 206, 180), box = c(196, 140, 34), stars = c(36, 38, 46), icon = function() local t = { { coin(1.0, 0.08, 0, 0, 26), c(238, 232, 214) } }; for _, q in brushsign(0.08) do table.insert(t, q) end; return tint(t) end })
		-- brushed silver: fine lines across the whole card
		k:mesh("painter.silver", function() return G.frame(box(W - 1.15, H - 1.15), box(PW + 0.3, PH + 0.3, 0, PY), 0.12) end, BRUSHED, "Glossy", { at = CF(0, 0, 0.02) }) -- words and narrow strips only. Open behind the picture
		k:mesh("painter.brushed", function() -- and the line of the artist with two small stars
			local t = { { join({ line(-5.3, -2.4, -8.32, 0.12), star(0.18, 0.06, 4.7, -8.32), star(0.18, 0.06, 5.2, -8.32) }), c(30, 30, 38) } }
			for i = 1, few(46, 12) do
				local y = -8.5 + 17 * (i - some(i, 1)) / few(46, 12)
				if abs(y - 5.52) > 0.45 and abs(y + 8.32) > 0.2 then table.insert(t, { line(-5.9, 5.9, y, 0.05 + 0.04 * some(i, 2), 0.02 + 0.002 * (i % 3)), i % 2 == 0 and c(142, 145, 152) or c(114, 117, 124) }) end
			end
			return tint(t)
		end, ALL, "Flat", { at = CF(0, 0, 0.08) })
		-- title plate. A light band comes out of it, runs over the letters and sinks in again
		local plateat = CF(0, 7.05, 0.08)
		k:mesh("painter.title" .. (gold and "" or "flat"), function()
			local w, h, b = 11.0, 1.95, 0.18
			if not gold then return tint({ { plate(outline(w, h, 0.06, 2), 0.2, 0.03), c(250, 230, 60) } }) end -- the counterfeit: only flat yellow
			local t = bezel(w - 2 * b, h - 2 * b, b, 0.46, { c(252, 220, 120), c(236, 190, 84), c(150, 98, 24), c(170, 114, 30) })
			table.insert(t, { plate(outline(w - 2 * b, h - 2 * b, 0.04, 2), 0.36), c(224, 168, 52) })
			local n = few(9, 5)
			for j = 0, few(6, 3) do for i = 1, n do -- fine lines like brushed gold, brightest in the middle
				local x0 = -w / 2 + b + (w - 2 * b) * (i - 1) / n
				table.insert(t, { raised(line(x0, x0 + (w - 2 * b) / n, -0.69 + 1.38 * j / few(6, 3), 0.12, 0.02 + 0.002 * (j % 2)), 0.36), c(j % 2 == 0 and 198 or 184, j % 2 == 0 and 134 or 122, 36):Lerp(c(255, 218, 116), 1 - (abs(i - (n + 1) / 2) / (n / 2)) ^ 1.5) })
			end end
			return tint(t, 20)
		end, ALL, "Gloss", { at = plateat })
		k:mesh("painter.words", function() local m, wide = letters("WINKLO PAINTER", 0.95, { bold = 1.8, gap = 0.95, depth = 0.16 }); return G.scale(m, min(1, 9.9 / wide), 1, 1) end, c(22, 20, 24), "Gloss", { at = plateat * CF(0, 0, gold and 0.38 or 0.2) })
		if gold then k:limb("Gleam", plateat * CF(-4.72, 0, 0.3), "slide x 9.44 7 hold; slide z 0.32 7 pulse"):mesh("painter.gleam", function() return G.extrude({ { -0.6, -0.92 }, { 0.1, -0.92 }, { 0.6, 0.92 }, { -0.1, 0.92 } }, 0.03) end, c(255, 250, 220), "Flat", { t = 0.55 }) end
		k:mesh("painter.subwords", function() return (letters("NO. 001", 0.64, { bold = 1.7, left = true, depth = 0.1 })) end, c(30, 30, 38), "Smooth", { at = CF(-5.25, 5.52, 0.1) })
		small(k, "painter2", -1.3, 5.25, 5.52, 0.52, "First prize, big drawing contest", { color = c(34, 34, 42), align = "Right" })

		-- picture: dark foil with colored dots, drawings of our own items
		k:mesh("painter.artframe", function() return tint(bezel(PW, PH, 0.26, 0.5, { c(104, 108, 118), c(120, 124, 134), c(232, 235, 240), c(214, 218, 226) })) end, ALL, "Gloss", { at = CF(0, PY, 0) })
		local a = k:turn(CF(0, PY, 0.08))
		a:part(CF(0, 0, 0.02), PW, PH, 0.08, c(50, 52, 20), "Smooth")
		local DOTS = { c(190, 222, 70), c(244, 130, 50), c(120, 206, 236), c(246, 210, 80) }
		a:mesh("painter.dots", function()
			local t = {}
			for i = 1, few(80, 24) do table.insert(t, { coin(0.05 + 0.11 * some(i, 1) ^ 2, 0.04 + 0.002 * (i % 4), -5.0 + 10 * some(i, 2), -2.75 + 5.5 * some(i, 3), 8), DOTS[1 + i % 4] }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.06) })
		for i, q in { { -4.75, 2.55, 0.24 }, { -2.0, 2.45, 0.2 }, { 1.9, 2.4, 0.2 }, { 4.85, 1.0, 0.24 }, { 3.1, 2.55, 0.2 }, { -5.0, -0.25, 0.2 } } do
			a:limb("Dot" .. i, CF(q[1], q[2], 0.1), "glow 0.3 4 up " .. floor(100 * i / 6) / 100):mesh("painter.dot" .. floor(q[3] * 100), function() return coin(q[3], 0.06, 0, 0, 14) end, DOTS[1 + i % 4], "Gloss")
		end
		local function sheet(i, x, y, turn, tone, draw)
			a:limb("Sheet" .. i, CF(x, y, 0.14 + 0.05 * i) * rz(turn), "turn z 3 " .. 4.4 + i * 0.7 .. " sine " .. 0.3 * i):mesh("painter.sheet" .. i, function()
				local t = { { plate(outline(2.25, 2.55, 0.1), 0.1), c(252, 250, 244) }, { raised(plate(outline(1.97, 2.27, 0.05, 2), 0.03), 0.1), tone } }
				for _, q in draw() do table.insert(t, { raised(G.scale(q[1], 0.86, 0.86, 1), 0.13), q[2], q[3] }) end
				return tint(t)
			end, ALL, "Flat")
		end
		sheet(1, -3.85, 1.32, 13, c(196, 226, 236), function() -- a rubber duck
			return { { puff(smooth({ { -0.85, 0.0 }, { -0.75, -0.65 }, { 0, -0.85 }, { 0.75, -0.6 }, { 0.98, 0.15 }, { 0.6, -0.02 }, { 0.1, 0.05 } }, 3), 0.2, { p = 4 }), c(250, 200, 40), 60 }, { G.move(puff(G.circle(0.5, 16), 0.26, { p = 3 }), CF(-0.4, 0.42, 0)), c(252, 206, 52), 60 }, { plate({ { -1.15, 0.38 }, { -0.8, 0.2 }, { -0.8, 0.52 } }, 0.12), c(236, 110, 40) }, { coin(0.09, 0.28, -0.5, 0.55, 10), INK }, { stripe(curve({ { 0.05, -0.25 }, { 0.35, -0.42 }, { 0.68, -0.22 } }, 4), 0.07, function() return 0.18 end, 0.04), c(220, 150, 20) }, { line(-1.0, 1.0, -0.95, 0.12, 0.08), c(90, 160, 200) } }
		end)
		sheet(2, -3.95, -1.42, -9, c(250, 214, 170), function() -- a star with a face
			return { { star(0.98, 0.1, 0, 0), c(226, 70, 60) }, { star(0.6, 0.14, 0, 0), c(250, 200, 60) }, { coin(0.06, 0.18, -0.12, 0.06, 8), INK }, { coin(0.06, 0.18, 0.12, 0.06, 8), INK } }
		end)
		sheet(3, 3.9, -1.38, -12, c(214, 224, 190), function() -- a tin robot
			return { { plate(outline(1.0, 0.85, 0.08, 2), 0.1), c(196, 44, 40) }, { G.move(plate(outline(0.8, 0.62, 0.08, 2), 0.12), CF(0, 0.82, 0)), c(60, 120, 190) }, { coin(0.13, 0.16, -0.18, 0.88, 8), c(250, 220, 90) }, { coin(0.13, 0.16, 0.18, 0.88, 8), c(250, 220, 90) }, { tile(-0.4, -0.85, -0.1, -0.4, 0.1), c(60, 120, 190) }, { tile(0.1, -0.85, 0.4, -0.4, 0.1), c(60, 120, 190) }, { tile(-0.78, -0.3, -0.55, 0.35, 0.1), c(60, 120, 190) }, { tile(0.55, -0.3, 0.78, 0.35, 0.1), c(60, 120, 190) }, { tile(-0.03, 1.1, 0.03, 1.35, 0.1), INK }, { coin(0.09, 0.14, 0, 1.38, 8), c(226, 70, 60) }, { line(-0.28, 0.28, -0.05, 0.1, 0.13), c(250, 220, 90) } }
		end)
		-- Winklo. Everything that belongs to it has a white line around, like a sticker
		local K = 0.72
		local FEET = -2.68
		local who = a:limb("Winklo", CF(-0.05, FEET + low, 0.3), "slide y 0.1 3 up")
		who:mesh("painter.halo", function()
			local t = {}
			for i, q in { smooth(BODY, 3), ear(1), ear(-1), foot(1), foot(-1) } do t[i] = plate(wider(q, 0.18), 0.08 - 0.004 * i) end
			return G.scale(join(t), K, K, 1)
		end, WHITE, "Flat", { at = CF(0, 0, -0.04) })
		winklo(who, { k = K, noarms = true, hat = true, id = "look", look = 16, up = -8, wink = "5.2 pulse 0.4" })
		who:mesh("painter.beret", function()
			local m, z = puff(smooth({ { -1.45, 0.05 }, { -1.1, -0.28 }, { 0, -0.4 }, { 1.15, -0.2 }, { 1.7, 0.25 }, { 1.45, 0.75 }, { 0.4, 0.95 }, { -0.9, 0.62 } }, 3), 0.85, { p = 2.8 })
			return tint({ { m, c(36, 44, 116), 60 }, { patch(smooth({ { -1.1, -0.05 }, { 0, -0.2 }, { 1.15, 0.0 }, { 1.1, -0.1 }, { 0, -0.32 }, { -1.05, -0.18 } }, 3), z, 0.05), c(20, 24, 70), 40 }, { G.move(plate(outline(0.16, 0.42, 0.06), 0.3, 0.05), CF(0.5, 0.98, 0.1) * rz(-12)), c(20, 24, 70) } })
		end, ALL, "Stud", { at = CF(0.12, 3.98, 0.42) * rz(6) })
		local function fingers(t, at) for i = -1, 1 do table.insert(t, { G.move((puff(oval(0, 0, 0.62, 0.3, 12), 0.34, { p = 2.6 })), at * CF(0, 0.29 * i, 0)), PINK, 60 }) end end -- three of them around the stick
		-- the arm with the brush paints small strokes along the top edge of the picture
		local arm = who:limb("Paint", CF(1.75, 1.75, 0.42), "slide x 0.2 3")
		local handR = V(0.92, 1.0, 0.45)
		local tip = V(2.85, PH / 2 - FEET - 1.75 + 0.04, 0.45) -- of the brush, in the field of the arm: it touches the frame
		local far = Vector2.new(tip.X - handR.X, tip.Y - handR.Y)
		local L, stick = far.Magnitude, CF(handR) * rz(-math.deg(math.atan2(far.X, far.Y)))
		local armR = smooth({ { -0.4, 0.3 }, { 0.3, 0.55 }, { 0.75, 1.2 }, { 1.25, 1.25 }, { 1.35, 0.75 }, { 0.85, 0.05 }, { 0.1, -0.35 }, { -0.4, -0.3 } }, 3)
		arm:mesh("painter.armR", function()
			local t = { { puff(armR, 0.8, { p = 2.6, mid = { 0.45, 0.4 } }), PINK, 60 } }
			fingers(t, stick * CF(0, 0, 0.14))
			return tint(t)
		end, ALL, "Stud", { crease = 60 })
		arm:mesh("painter.haloR", function()
			local line = mirror({ { 0, -2.12 }, { 0.24, -2.05 }, { 0.38, L - 2.15 }, { 0.5, L - 1.62 }, { 0.68, L - 1.27 }, { 0.68, L - 0.85 }, { 0.5, L - 0.42 }, { 0.16, L + 0.02 } })
			return join({ raised(plate(wider(armR, 0.13), 0.06), -0.05), G.move(plate(line, 0.05), stick * CF(0, 0, -0.42)) })
		end, WHITE, "Flat")
		arm:mesh("painter.brush", function()
			local function part(pts, col, cr) return { G.move(G.lathe(pts, { n = few(12, 7) }), stick), col, cr or 40 } end
			local hair = {}
			for i, q in { { 0.36, 0 }, { 0.54, 0.35 }, { 0.55, 0.75 }, { 0.36, 1.2 }, { 0.0, 1.62 } } do hair[i] = { q[1], L - 1.62 + q[2] } end
			return tint({ part({ { 0, -2.0 }, { 0.12, -1.95 }, { 0.2, -1.2 }, { 0.26, 0.2 }, { 0.22, L - 2.1 } }, c(34, 116, 62)), part({ { 0.22, L - 2.15 }, { 0.27, L - 2.1 }, { 0.27, L - 1.95 }, { 0.3, L - 1.9 }, { 0.38, L - 1.56 } }, c(234, 188, 76)), part(hair, function(i, n) return i > n * 0.5 and c(40, 160, 226) or c(246, 236, 212) end, 60) })
		end, ALL, "Gloss")
		-- the other hand holds a pencil that is longer than Winklo
		local rest = who:limb("Pencil", CF(-1.7, 1.75, 0.45), "turn z 4 3.7 sine 0.35")
		local pen = CF(-0.6, 0.65, 0.62) * rz(-36)
		local armL = smooth({ { 0.4, 0.35 }, { -0.4, 0.4 }, { -1.05, 0.15 }, { -1.45, -0.2 }, { -1.15, -0.6 }, { -0.4, -0.5 }, { 0.4, -0.35 } }, 3)
		rest:mesh("painter.armL", function()
			local t = { { puff(armL, 0.8, { p = 2.6 }), PINK, 60 } }
			fingers(t, pen * CF(0, -1.12, 0.14))
			return tint(t)
		end, ALL, "Stud", { crease = 60 })
		rest:mesh("painter.haloL", function()
			local line = mirror({ { 0, -3.18 }, { 0.28, -2.62 }, { 0.51, -1.95 }, { 0.51, 3.0 }, { 0.34, 3.24 }, { 0, 3.26 } })
			return join({ raised(plate(wider(armL, 0.13), 0.06), -0.05), G.move(G.scale(plate(line, 0.05), 0.86, 0.86, 0.86), pen * CF(0, 0, -0.36)) })
		end, WHITE, "Flat")
		rest:mesh("painter.pencil", function()
			local function part(pts, col, cr) return { raised(G.lathe(pts, { n = 6 }), 0.42), col, cr or 20 } end
			return tint({ part({ { 0.34, -1.9 }, { 0.34, 2.3 } }, function(i) return floor((i - 1) / 2) % 2 == 0 and c(246, 178, 40) or c(222, 144, 26) end), part({ { 0.36, 2.3 }, { 0.36, 2.62 } }, SILVER), part({ { 0.33, 2.62 }, { 0.33, 2.95 }, { 0.2, 3.08 }, { 0, 3.1 } }, c(238, 120, 130)), part({ { 0.12, -2.6 }, { 0.34, -1.9 } }, c(240, 212, 164)), part({ { 0, -2.95 }, { 0.12, -2.6 } }, INK) })
		end, ALL, "Gloss", { at = pen * CF(0, 0, -0.36), size = V(0.86, 0.86, 0.86) })

		-- gray panel, screwed on
		local panel = k:turn(CF(0, -4.82, 0.08))
		panel:mesh("painter.panel", function()
			local w, h, b = 10.8, 6.4, 0.18
			local t = bezel(w - 2 * b, h - 2 * b, b, 0.3, { c(236, 238, 242), c(222, 224, 230), c(104, 108, 116), c(124, 128, 138) })
			table.insert(t, { plate(outline(w - 2 * b, h - 2 * b, 0.05, 2), 0.25), c(204, 206, 212) })
			return tint(t, 20)
		end, ALL, "Stud")
		panel:mesh("painter.screws" .. screws, function() -- round heads with a slot in a small hollow
			local t = {}
			for i, q in { { -4.68, 2.5, 20 }, { 4.68, 2.5, -35 }, { -4.68, -2.5, 60 }, { 4.68, -2.5, 5 } } do
				if i <= screws then
					local at = CF(q[1], q[2], 0)
					table.insert(t, { G.move(coin(0.56, 0.07, 0, 0, 20), at), c(120, 124, 132) })
					table.insert(t, { G.move(G.lathe({ { 0.48, 0 }, { 0.47, 0.06 }, { 0.41, 0.16 }, { 0.26, 0.26 }, { 0, 0.31 } }, { n = few(20, 9) }), at * rx(90)), c(142, 146, 154), 60 })
					table.insert(t, { G.move(G.cube(0.66, 0.13, 0.1), at * CF(0, 0, 0.29) * rz(q[3])), c(30, 31, 38) })
				end
			end
			return tint(t)
		end, ALL, "Gloss", { at = CF(0, 0, 0.25) })
		small(panel, "painter1", -3.85, 3.85, 1.98, 1.72, "To the best painter of them all. This\ncard is a prize: nobody can buy it,\nyou have to earn it with a brush.", { color = c(30, 30, 38), z = 0.25 })
		panel:mesh("painter.sign" .. sign, function() -- written by hand. Under it a line and a small pen
			local first = sign == "Wim" and { { -0.25, 1.5 }, { 0.1, 1.7 }, { 0.45, 0.2 }, { 0.62, 0.0 }, { 1.05, 1.15 }, { 1.2, 1.2 }, { 1.45, 0.15 }, { 1.65, 0.02 }, { 2.35, 1.8 }, { 2.7, 1.75 } } or { { 0.35, 1.5 }, { 0.75, 1.7 }, { 1.25, 0.2 }, { 1.45, 0.0 }, { 2.3, 1.8 }, { 2.7, 1.75 } }
			local t = {}
			for _, q in { first, { { 2.45, 0.85 }, { 2.75, 0.95 }, { 2.72, 0.2 }, { 2.95, 0.02 }, { 3.3, 0.4 }, { 3.5, 0.95 }, { 3.55, 0.05 }, { 3.6, 0.6 }, { 3.95, 0.98 }, { 4.12, 0.7 }, { 4.12, 0.05 }, { 4.2, 0.6 }, { 4.55, 0.98 }, { 4.75, 0.7 }, { 4.72, 0.2 }, { 4.95, 0.02 }, { 5.4, 0.35 } } } do table.insert(t, band(curve(q, 5), 0.2, 0.1)) end
			table.insert(t, coin(0.15, 0.1, 2.88, 1.4, 10))
			table.insert(t, band(curve({ { -0.5, -0.45 }, { 1.6, -0.28 }, { 4.2, -0.36 }, { 5.9, -0.18 }, { 4.6, -0.55 } }, 5), 0.13, 0.09))
			return tint({ { G.move(G.scale(join(t), 1.05, 1.05, 1), CF(-2.75, -1.12, 0)), c(24, 28, 84) }, { line(-3.85, 3.85, -2.2, 0.15, 0.1), INK },
				{ G.move(join({ plate(outline(0.62, 0.2, 0.04, 2), 0.06), G.move(plate({ { 0, -0.1 }, { 0.36, 0 }, { 0, 0.1 } }, 0.06), CF(0.36, 0, 0)), G.move(plate(outline(0.1, 0.24, 0.04, 2), 0.06), CF(-0.42, 0, 0)) }), CF(3.3, -2.66, 0) * rz(215)), INK } })
		end, ALL, "Gloss", { at = CF(0, 0, 0.25) })
		seriesback(back)
	end)
end
