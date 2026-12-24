--[[
	REAL OR FAKE - collectibles: crowns, after photos of the real pieces (References/Item Photos, brief.md in each folder)
	Loaded by Collection.luau: require(...)(Items). How it works: HOW TO BUILD ITEMS.md

	A crown is a ring full of small things. The easy way: draw one piece FLAT, x = along the ring, y = up, z = out of the wall, and bend it around
	the ring with wrap(mesh, radius). Angles: 0 = front, 90 = right, seen from the front. at(r, angle, y) = a place on the ring that looks outwards.
]]
return function(Items)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local rad, sin, cos, pi, abs, sqrt, min, max, floor, clamp = math.rad, math.sin, math.cos, math.pi, math.abs, math.sqrt, math.min, math.max, math.floor, math.clamp
	local GOLD, DEEP, SHADE = c(216, 146, 36), c(178, 112, 22), c(104, 62, 14) -- GOLD for Gloss and Paint, DEEP for Chrome and shadows
	local PEARL, NIGHT = c(232, 224, 208), c(20, 21, 26)

	---------------------------------------------------------------- tools
	local plain = false -- true while the light shelf copy is drawn (Bake.luau): then small things get simpler. Every item sets it first: plain = s.rec ~= nil
	local function few(n, least) return plain and least or n end
	local function at(r, a, y) return ry(a) * CF(0, y or 0, r) end
	local function on(r, a, y) local q = rad(a); return V(sin(q) * r, y or 0, cos(q) * r) end
	-- bends a flat drawing around a ring. lean(y) = how much further out it stands at this height
	local function wrap(m, r, lean)
		local v = {}
		for i, p in m.v do local q, d = p.X / r, r + p.Z + (lean and lean(p.Y) or 0); v[i] = V(sin(q) * d, p.Y, cos(q) * d) end
		return { v = v, f = m.f }
	end
	-- a smooth line through points { r, y }: gives back a function(t) from 0 to 1 -> r, y. Even steps along the line
	local function path(pts)
		local P = {}
		for i = 1, #pts - 1 do
			local a, b, q, d = pts[max(i - 1, 1)], pts[i], pts[i + 1], pts[min(i + 2, #pts)]
			for k = 0, 9 do
				local t = k / 10
				local t2, t3 = t * t, t * t * t
				local function f(j) return 0.5 * (2 * b[j] + (q[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * q[j] - d[j]) * t2 + (3 * b[j] - a[j] - 3 * q[j] + d[j]) * t3) end
				table.insert(P, { f(1), f(2) })
			end
		end
		table.insert(P, pts[#pts])
		local L = { 0 }
		for i = 2, #P do L[i] = L[i - 1] + sqrt((P[i][1] - P[i - 1][1]) ^ 2 + (P[i][2] - P[i - 1][2]) ^ 2) end
		return function(t)
			local want = clamp(t, 0, 1) * L[#L]
			local i = 1
			while i < #L - 1 and L[i + 1] < want do i += 1 end
			local k = (want - L[i]) / max(L[i + 1] - L[i], 1e-6)
			return P[i][1] + (P[i + 1][1] - P[i][1]) * k, P[i][2] + (P[i + 1][2] - P[i][2]) * k
		end, L[#L]
	end
	-- lays a flat drawing (x = along the ring, y = up along the cap, z = out) onto a round cap. line, L from path()
	local function drape(line, L)
		return function(m)
			local v = {}
			for i, p in m.v do
				local t = clamp(p.Y / L, 0, 1)
				local r, y = line(t)
				local r1, y1 = line(max(t - 0.01, 0))
				local r2, y2 = line(min(t + 0.01, 1))
				local k = 1 / sqrt((r2 - r1) ^ 2 + (y2 - y1) ^ 2)
				local d, q = r + (y2 - y1) * k * p.Z, p.X / max(r, 1)
				v[i] = V(sin(q) * d, y - (r2 - r1) * k * p.Z, cos(q) * d)
			end
			return { v = v, f = m.f }
		end
	end
	-- a round body from such a line
	local function turned(fn, n, rows, change)
		local list = {}
		for i = 0, rows do
			local r, y = fn(i / rows)
			local row = {}
			for k = 1, n do local a = 360 * (k - 1) / n; local q = change and change(a, i / rows) or 1; row[k] = on(max(r, 0.01) * q, a, y) end
			list[i + 1] = row
		end
		return G.loft(list)
	end
	-- a pearl or a round stone: a bit more than half a ball that looks towards +Z, few triangles. w, h = size, d = how far it stands out
	-- open = without a back, for stones that sit on something. Only for shapes that look away from the middle of their drawing
	local function bead(w, h, d, n, sharp, open)
		n = few(n or 8, 5)
		local m = { v = { V(0, 0, d) }, f = {} }
		local rows = open and n <= 8 and { { 0.72, 0.76 }, { 1, 0.02 } } or sharp and { { 0.62, 1 }, { 1, 0.45 }, { 0.9, -0.1 } } or (n < 8 or plain) and { { 0.8, 0.66 }, { 1, -0.05 } } or { { 0.6, 0.84 }, { 0.94, 0.42 }, { 0.98, -0.15 } }
		for i, q in rows do for k = 1, n do local a = 2 * pi * (k - 1) / n; table.insert(m.v, V(cos(a) * w / 2 * q[1], sin(a) * h / 2 * q[1], d * q[2])) end end
		for k = 1, n do local j = k % n + 1; table.insert(m.f, { 1, 1 + k, 1 + j }) end
		for i = 0, #rows - 2 do for k = 1, n do
			local j = k % n + 1
			local a, b = 1 + i * n, 1 + (i + 1) * n
			table.insert(m.f, { a + k, b + k, b + j }); table.insert(m.f, { a + k, b + j, a + j })
		end end
		local last = 1 + (#rows - 1) * n
		if not open then for k = 2, n - 1 do table.insert(m.f, { last + 1, last + k + 1, last + k }) end end
		return m
	end
	-- the gold cup of a stone: a rough oval bowl that looks towards +Z
	local function cup(w, h, d, n, open)
		n = few(n or 14, open and 6 or 8)
		local rows = plain and { { 1, 0 }, { 0.86, 1 }, { 0.66, 0.62 } } or open and { { 1, 0 }, { 0.98, 0.7 }, { 0.82, 1 }, { 0.66, 0.6 } } or { { 1, 0 }, { 1.0, 0.45 }, { 0.9, 0.9 }, { 0.78, 1 }, { 0.66, 0.62 } }
		local m = { v = {}, f = {} }
		for i, q in rows do for k = 1, n do
			local a = 2 * pi * (k - 1) / n
			local e = q[1] * (1 + 0.025 * sin(3 * a + 1) + 0.02 * sin(5 * a))
			table.insert(m.v, V(cos(a) * w / 2 * e, sin(a) * h / 2 * e, d * q[2]))
		end end
		for i = 0, #rows - 2 do for k = 1, n do
			local j = k % n + 1
			table.insert(m.f, { i * n + k, i * n + j, (i + 1) * n + j }); table.insert(m.f, { i * n + k, (i + 1) * n + j, (i + 1) * n + k })
		end end
		local top = (#rows - 1) * n
		if not open then for k = 2, n - 1 do table.insert(m.f, { top + 1, top + k, top + k + 1 }); table.insert(m.f, { 1, k + 1, k }) end end
		return m
	end
	local function plate(points, h) -- flat outline with thickness, back at z = 0 and open
		local m = G.extrude(points, h)
		local f = {}
		for _, t in m.f do if m.v[t[1]].Z > 0 or m.v[t[2]].Z > 0 or m.v[t[3]].Z > 0 then table.insert(f, t) end end
		return G.move({ v = m.v, f = f }, CF(0, 0, h / 2))
	end
	-- a small flat disc or any flat outline, front at z = h
	local function coin(r, h, n) return G.move(G.extrude(G.circle(r, n or 10), h), CF(0, 0, h / 2)) end
	-- a gold flower, beaten out of sheet: six bulging petals around a ball. o = { turn, bend = { [petal] = factor } }
	local function blossom(r, h, o)
		o = o or {}
		local N = plain and 12 or 24
		local m = { v = { V(0, 0, h * 0.3) }, f = {} }
		local rows = plain and { { 0.7, 0.4, 0.6 }, { 1, 0, 0 } } or { { 0.34, 0.22, 0.14 }, { 0.66, 0.3, 0.7 }, { 0.9, 0.1, 0.66 }, { 1, 0, 0 } } -- how far out, height in the groove, how much more in the middle of a petal
		for _, q in rows do for k = 1, N do
			local a = 360 * (k - 1) / N
			local u = cos(rad((a % 60 - 30) * 3)) -- 1 in the middle of a petal, 0 in the groove
			local f = o.bend and o.bend[floor(a / 60) + 1] or 1
			local e = r * q[1] * (q[1] > 0.5 and 0.84 + 0.16 * sqrt(max(u, 0)) or 1) * (q[1] > 0.5 and 0.5 + f / 2 or 1)
			local w = rad(a + (o.turn or 0))
			table.insert(m.v, V(cos(w) * e, sin(w) * e, h * (q[2] + q[3] * max(u, 0) * f)))
		end end
		for k = 1, N do local j = k % N + 1; table.insert(m.f, { 1, 1 + k, 1 + j }) end
		for i = 0, #rows - 2 do for k = 1, N do
			local j = k % N + 1
			local a, b = 1 + i * N, 1 + (i + 1) * N
			table.insert(m.f, { a + k, b + k, b + j }); table.insert(m.f, { a + k, b + j, a + j })
		end end
		local last = 1 + (#rows - 1) * N
		for k = 2, N - 1 do table.insert(m.f, { last + 1, last + k + 1, last + k }) end
		return G.join(m, G.move(bead(r * 0.56, r * 0.56, h * 0.62, 8), CF(0, 0, h * 0.32)))
	end
	-- a wire of beads along points: thick, thin, thick, thin
	local function beads(points, r1, r2, o)
		local rs, ps = {}, {}
		if plain then for i = 1, #points, 4 do table.insert(ps, points[i]) end; return G.tube(ps, (r1 + r2) / 2, o) end
		for i = 1, #points do rs[i] = i % 2 == 1 and r1 or r2 end
		return G.tube(points, rs, o)
	end
	local function circle(r, y, n, from, to) -- points around the crown. n points
		local t = {}
		for i = 0, n - 1 do table.insert(t, on(r, (from or 0) + ((to or 360) - (from or 0)) * i / (to and n - 1 or n), type(y) == "function" and y((from or 0) + 360 * i / n) or y)) end
		return t
	end
	local function row(n, fn) local list = {}; for i = 1, n do local m = fn(i); if m then table.insert(list, m) end end; return G.join(table.unpack(list)) end
	-- a velvet cushion with pulled out corners, lies on y = 0. w = width, h = height
	local function cushion(w, h, n)
		n = n or plain and 8 or 14
		local m, id = { v = {}, f = {} }, {}
		for _, side in { 1, -1 } do
			id[side] = {}
			for i = 0, n do
				id[side][i] = {}
				for j = 0, n do
					local u, q = 2 * i / n - 1, 2 * j / n - 1
					u, q = sin(u * pi / 2) * 0.35 + u * 0.65, sin(q * pi / 2) * 0.35 + q * 0.65
					local x, z = u * (1 - 0.07 * (1 - q * q)), q * (1 - 0.07 * (1 - u * u))
					local y = ((1 - u * u) * (1 - q * q)) ^ 0.27
					table.insert(m.v, V(x * w / 2, h / 2 + side * y * h / 2, z * w / 2)); id[side][i][j] = #m.v
				end
			end
			for i = 0, n - 1 do for j = 0, n - 1 do
				local a, b, d, e = id[side][i][j], id[side][i + 1][j], id[side][i + 1][j + 1], id[side][i][j + 1]
				if side == 1 then table.insert(m.f, { a, e, d }); table.insert(m.f, { a, d, b }) else table.insert(m.f, { a, d, e }); table.insert(m.f, { a, b, d }) end
			end end
		end
		return m
	end
	local function seam(w, h, n) -- the edge of the cushion as a closed line
		local t = {}
		for side = 0, 3 do for i = 0, n - 1 do
			local u = 2 * i / n - 1
			u = sin(u * pi / 2) * 0.35 + u * 0.65
			table.insert(t, ry(90 * side) * V(u * w / 2, h / 2, w / 2 * (1 - 0.07 * (1 - u * u))))
		end end
		return t
	end
	local function tassels(w, h) -- four gold tassels at the corners
		local one = G.lathe({ { 0, 0.4 }, { 0.46, 0.15 }, { 0.54, -0.2 }, { 0.28, -0.5 }, { 0.38, -0.66 }, { 0.66, -1.9 }, { 0, -1.95 } }, { n = plain and 6 or 10 })
		return G.move(G.spin(G.move(one, CF(0, h / 2, w / 2 * 1.4142) * rx(-32)), 4, "y"), ry(45))
	end
	Items.crown = { tassels = tassels, at = at, on = on, wrap = wrap, path = path, turned = turned, bead = bead, cup = cup, coin = coin, blossom = blossom, beads = beads, circle = circle, row = row, cushion = cushion, seam = seam }

	---------------------------------------------------------------- TIN CROWN OF LOMBARDO: a wide golden ring with a plain gray band inside, on a slim gold stand
	Items.add("tincrownoflombardo", { name = "Tin Crown of Lombardo", family = "Crowns", level = "Rare", yaw = -8 }, function(s)
		plain = s.rec ~= nil
		local R, H = 9, 6.66
		local flowers = s:check("count", 4, 3)
		local GLASS = s:check("color", c(176, 18, 34), c(255, 126, 178))
		local label = s:check("label", "LOMBARDO", "LOMBARDI")
		local copied = s:check("seams", false, true) -- real: beaten by hand, every flower a little different
		local VELVET, GREEN = c(140, 20, 32), c(18, 88, 44)
		-- the display: round block of red velvet with a gold edge, slim stand with four scrolls
		s:mesh("tin.block", function() return G.lathe({ { 9.2, 0 }, { 9.5, 0.2 }, { 9.5, 2.1 }, { 9.2, 2.4 }, { 0, 2.4 } }, { n = 48 }) end, VELVET, "Stud")
		s:mesh("tin.blockrim", function() return G.join(G.lathe({ { 9.4, 0 }, { 9.9, 0 }, { 9.9, 0.45 }, { 9.4, 0.6 } }, { n = 48, closed = true }), G.tube(circle(9.34, 2.28, 48), 0.18, { n = 6, closed = true })) end, DEEP, "Gloss")
		s:mesh("tin.stand", function()
			local arm = {}
			local steps = plain and 12 or 34
			local line = path({ { 0.2, 4.3 }, { 2.4, 3.5 }, { 5.2, 3.5 }, { 7.6, 4.3 }, { 9.0, 5.0 }, { 10.1, 4.7 }, { 10.2, 3.9 }, { 9.6, 3.6 }, { 9.2, 4.0 }, { 9.5, 4.3 } })
			local rs = {}
			for i = 0, steps do local r, y = line(i / steps); table.insert(arm, V(0, y, r)); rs[i + 1] = 0.34 - 0.16 * i / steps end
			return G.join(G.lathe({ { 1.9, 2.3 }, { 1.8, 2.7 }, { 0.8, 2.95 }, { 0.55, 3.4 }, { 0.55, 4.2 }, { 0.8, 4.5 }, { 0, 4.8 } }, { n = 16 }), G.move(G.spin(G.tube(arm, rs, { n = 6 }), 4, "y"), ry(45)))
		end, DEEP, "Gloss", { crease = 60 })
		-- the name: a little tin plate on a slanted block in front
		s:wedge(0, 0, 9.9, 8.6, 2.2, 1.7, 0, c(74, 40, 26), "Stud", { bump = 0.5 })
		local slope = CF(0, 1.1, 9.9) * rx(-math.deg(math.atan2(1.7, 2.2)))
		s:part(slope * CF(0, 0, 0.05), 7.8, 2.1, 0.16, c(128, 132, 140), "Chrome")
		s:text(slope * CF(0, 0, 0.17), 7.4, 1.5, label, { color = c(30, 32, 40), stroke = false, pad = 0 })

		local crown = s:limb("Crown", CF(0, 5.3, 0) * rx(7), "turn y 15 9")
		local function top(a) return H + 0.09 * sin(rad(a * 5 + 20)) + 0.05 * sin(rad(a * 11)) end
		crown:mesh("tin.ring", function()
			local rows = {}
			for i = 0, 71 do local a = 5 * i; rows[i + 1] = { on(R, a, 0), on(R, a, top(a)), on(R - 0.5, a, top(a)), on(R - 0.5, a, 0) } end
			return G.loft(rows, { closed = true })
		end, GOLD, "Gloss")
		crown:mesh("tin.inside", function() return G.lathe({ { R - 0.62, 0.1 }, { R - 0.45, 0.1 }, { R - 0.45, H - 0.25 }, { R - 0.62, H - 0.25 } }, { n = 72, closed = true }) end, c(172, 114, 40), "Paint")
		crown:mesh("tin.band", function() return G.lathe({ { R - 0.95, 2.4 }, { R - 0.6, 2.4 }, { R - 0.6, 4.2 }, { R - 0.95, 4.2 } }, { n = 72, closed = true }) end, c(112, 112, 116), "Smooth")
		if not plain then crown:mesh("tin.bandnails", function() return row(9, function(i) return G.move(bead(0.34, 0.34, 0.16, 8), at(R - 0.93, i * 40 + 12, 3.3) * ry(180)) end) end, c(188, 190, 198), "Chrome") end
		crown:mesh("tin.gaps", function() return G.move(G.spin(G.move(G.cube(0.16, H - 0.1, 0.86), CF(0, H / 2, R - 0.27)), 6, "y"), ry(-37.5)) end, SHADE, "Smooth")
		-- twisted wire along both edges, lines of gold balls beside every hinge
		crown:mesh("tin.wire", function()
			return G.join(beads(circle(R + 0.08, 0.16, 96), 0.2, 0.13, { n = 5, closed = true }), beads(circle(R + 0.08, function(a) return top(a) - 0.1 end, 96), 0.2, 0.13, { n = 5, closed = true }))
		end, GOLD, "Gloss", { crease = 80 })
		crown:mesh("tin.beads", function()
			local up = {}
			for i = 0, 24 do table.insert(up, V(0, 0.4 + (H - 0.8) * i / 24, 0)) end
			local line = beads(up, 0.24, 0.11, { n = 6 })
			return row(6, function(i) return G.join(G.move(line, at(R + 0.08, i * 60 - 37.5 - 1.9)), G.move(line, at(R + 0.08, i * 60 - 37.5 + 1.9))) end)
		end, GOLD, "Gloss", { crease = 80 })
		-- one plate: green enamel field in the middle, a column of three stones on its left side
		local X, Y, M = 2.16, 2.02, H / 2
		local spots = { { 0, Y }, { X, 0 }, { 0, -Y }, { -X, 0 } }
		local columnAt = -28.6 * pi / 180 * R
		for i = 0, 5 do
			local plate = crown:turn(ry(i * 60))
			plate:mesh("tin.enamel", function()
				return G.skin(function(u, t) return on(R, -21.6 + 43.2 * u, 0.42 + (H - 0.95) * t) end, { nu = 10, nv = 2, out = 0.07, deep = 0.1, mid = V(0, M, 0) })
			end, GREEN, "Gloss")
			plate:mesh("tin.flowers" .. flowers .. (copied and "same" or ""), function()
				local own = { { turn = 6, bend = { 1, 0.82, 1.08, 1, 0.94, 1.12 } }, { turn = -9, bend = { 1.1, 1, 0.8, 1.06, 1, 0.9 } }, { turn = 15, bend = { 0.92, 1.1, 1, 0.78, 1.1, 1 } }, { turn = -3, bend = { 1, 0.96, 1.12, 0.9, 0.8, 1.06 } } }
				local size = { 1.3, 1.22, 1.34, 1.25 }
				return wrap(row(4, function(k)
					local p = spots[k]
					if k > flowers then return G.move(coin(1.12, 0.16, 16), CF(p[1], M + p[2], 0.05)) end
					return G.move(copied and blossom(1.28, 0.55) or blossom(size[k], 0.55, own[k]), CF(p[1], M + p[2], 0.05))
				end), R)
			end, GOLD, "Gloss")
			plate:mesh("tin.stems", function()
				return wrap(row(4, function(k)
					local sx, sy = k <= 2 and 1 or -1, k % 2 == 1 and 1 or -1
					local function P(x, y) return V(x * sx, M + y * sy, 0.13) end
					if plain then return G.tube({ P(2.62, 2.42), P(1.52, 1.42) }, 0.1, { n = 4 }) end
					return G.join(G.tube({ P(2.62, 2.42), P(2.1, 2.0), P(1.52, 1.42) }, { 0.07, 0.1, 0.07 }, { n = 4 }), G.move(coin(0.46, 0.12, 10), CF(P(2.86, 1.7)) * CF(0, 0, -0.1)), G.move(coin(0.46, 0.12, 10), CF(P(1.76, 2.64)) * CF(0, 0, -0.1)))
				end), R)
			end, GOLD, "Smooth")
			for _, q in { { "white", c(226, 220, 204) }, { "blue", c(34, 60, 140) } } do
				plate:mesh("tin." .. q[1], function()
					return wrap(row(4, function(k)
						local sx, sy = k <= 2 and 1 or -1, k % 2 == 1 and 1 or -1
						local first = (k == 1 or k == 4) == (q[1] == "white")
						local disc = G.move(coin(0.35, 0.16, 10), CF((first and 2.86 or 1.76) * sx, M + (first and 1.7 or 2.64) * sy, 0.09))
						return q[1] == "white" and not plain and G.join(disc, G.move(coin(0.24, 0.16, 6), CF(1.46 * sx, M + 1.36 * sy, 0.09))) or disc
					end), R)
				end, q[2], "Gloss")
			end
			-- gold cups and stones. The column beside the front plate: flower, stone, flower
			local special = i == 0
			plate:mesh(special and "tin.cupsfront" or "tin.cups", function()
				return wrap(row(4, function(k)
					if k == 1 then return G.move(cup(2.4, 1.9, 0.55), CF(0, M, 0.05)) end
					local p = CF(columnAt, M + (k - 3) * 2.08, 0.05)
					if special and k ~= 3 then return G.move(blossom(1.12, 0.5, { turn = 10 * k, bend = { 1, 0.86, 1.1, 1, 0.9, 1 } }), p) end
					return G.move(cup(k == 3 and 2.2 or 2.0, k == 3 and 2.08 or 1.9, 0.55), p)
				end), R)
			end, GOLD, "Gloss")
			plate:mesh(special and "tin.bluestone" or "tin.sidestones", function()
				return wrap(row(3, function(k) if special and k ~= 2 then return nil end return G.move(bead(k == 2 and 1.4 or 1.15, k == 2 and 1.2 or 0.95, 0.62, 10), CF(columnAt, M + (k - 2) * 2.08, 0.2)) end), R)
			end, i % 2 == 0 and c(48, 40, 132) or c(98, 44, 140), "Gloss")
			plate:limb("Stone" .. i, nil, "glow 0.62 6 up " .. i / 6):mesh("tin.redstone", function() return wrap(G.move(bead(1.62, 1.14, 0.72, 12), CF(0, M, 0.18)), R) end, GLASS, "Gloss", { crease = 88 })
		end
	end)

	---------------------------------------------------------------- HENRY'S LOST CROWN: crosses and lilies on a high rim, purple velvet, two arches. One lily has been broken off
	-- cross with arms that get wider. L = up, W = to each side, D = down, waist and flare = half widths, dip = how hollow the ends are
	local function pattee(L, W, D, waist, flare, dip)
		local t = {}
		for i, len in { W, L, W, D } do
			local q = rad((i - 1) * 90)
			for _, p in { { waist, -waist }, { len * 0.55, -waist * 1.02 }, { len * 0.82, -flare * 0.66 }, { len, -flare }, { len - dip, 0 }, { len, flare }, { len * 0.82, flare * 0.66 }, { len * 0.55, waist * 1.02 } } do
				table.insert(t, { p[1] * cos(q) - p[2] * sin(q), p[1] * sin(q) + p[2] * cos(q) })
			end
		end
		return t
	end
	local function leafLine(w, y0, y1, n) -- pointed oval, standing
		local t = {}
		for i = 0, n do local k = i / n; table.insert(t, { w / 2 * sin(pi * k ^ 0.85), y0 + (y1 - y0) * k }) end
		for i = n - 1, 1, -1 do local k = i / n; table.insert(t, { -w / 2 * sin(pi * k ^ 0.85), y0 + (y1 - y0) * k }) end
		return t
	end
	Items.add("henryslostcrown", { name = "Henry's Lost Crown", family = "Crowns", level = "Mythic", yaw = 0 }, function(s)
		plain = s.rec ~= nil
		local n = s:check("count", 5, 4)
		local SKY = s:check("color", c(96, 158, 224), c(16, 28, 100))
		local stamp = s:check("label", "", "GOLD")
		local clean = s:check("seams", false, true)
		local RUBY, VELVET, CLOTH = c(150, 6, 62), c(76, 22, 104), c(136, 16, 30)
		local tag = n == 5 and "" or "4"
		s:mesh("henry.cushion", function() return cushion(18, 4.8) end, CLOTH, "Stud", { crease = 60 })
		s:mesh("henry.seam", function() return G.join(G.tube(seam(18, 4.8, 10), 0.24, { n = 6, closed = true }), tassels(18, 4.8)) end, GOLD, "Gloss", { crease = 60 })

		local crown = s:limb("Crown", CF(0, 4.3, 0), "turn y 20 9")
		local R, TOP = 7.55, 3.5 -- the rim
		local function lean(y) return max(y - TOP, 0) * 0.1 end
		local function bend(x, y, z) local q, d = x / R, R + z + lean(y); return V(sin(q) * d, y, cos(q) * d) end
		crown:mesh("henry.rim", function() return G.lathe({ { 6.9, 0 }, { 7.42, 0 }, { 7.52, 0.12 }, { 7.55, 1.1 }, { 7.55, TOP - 0.15 }, { 7.5, TOP }, { 7.1, TOP }, { 6.9, TOP - 0.3 } }, { n = 60, closed = true }) end, GOLD, "Paint")
		crown:mesh("henry.ropes", function()
			local list = {}
			for _, y in { 1.12, TOP - 0.22 } do table.insert(list, beads(circle(R + 0.08, y, 100), 0.22, 0.13, { n = 5, closed = true })) end
			table.insert(list, beads(circle(R - 0.05, 0.12, 60), 0.16, 0.16, { n = 5, closed = true }))
			return G.join(table.unpack(list))
		end, DEEP, "Gloss", { crease = 80 })
		if stamp ~= "" then crown:text(at(R + 0.03, 0, 0.62), 3.2, 0.86, stamp, { color = SHADE, stroke = false, pad = 0 }) end
		-- stones on the rim: big rubies, sky-blue ones between them, pearls above and below
		local MID = 2.22
		crown:mesh("henry.rimcups", function()
			return G.spin(wrap(G.join(G.move(cup(2.56, 1.92, 0.42), CF(18 * pi / 180 * R, MID, 0)), G.move(cup(1.36, 1.24, 0.36, 12), CF(0, MID, 0))), R), 10, "y")
		end, GOLD, "Gloss")
		for i = 0, 4 do -- the light runs around the crown
			crown:limb("Ruby" .. i, nil, "glow 0.55 5 up " .. i / 5):mesh("henry.rubies" .. i, function()
				local one = wrap(G.join(G.move(bead(2.04, 1.42, 0.74, 14), CF(18 * pi / 180 * R, MID, 0.12)), G.move(bead(0.5, 0.5, 0.36, 8), CF(7.7 * pi / 180 * R, MID, 0)), G.move(bead(0.5, 0.5, 0.36, 8), CF(28.3 * pi / 180 * R, MID, 0))), R)
				return G.join(G.move(one, ry(i * 36)), G.move(one, ry(i * 36 + 180)))
			end, RUBY, "Gloss", { crease = 88 })
		end
		crown:mesh("henry.rimblue", function() return G.spin(wrap(G.move(bead(0.98, 0.86, 0.5, 10), CF(0, MID, 0.1)), R), 10, "y") end, SKY, "Gloss", { crease = 88 })
		crown:mesh(stamp ~= "" and "henry.rimpearlsfake" or "henry.rimpearls", function()
			return G.join(G.spin(wrap(G.move(bead(0.56, 0.56, 0.4, 8), CF(0, TOP - 0.05, 0.12)), R), 10, "y"), G.spin(wrap(G.move(bead(0.5, 0.5, 0.36, 8), CF(0, 1.1, 0.16)), R), 10, "y", function(i) if stamp ~= "" and i == 1 then return false end end))
		end, PEARL, "Gloss", { crease = 88 })

		-- velvet with soft folds
		local cap = path({ { 6.95, 2.4 }, { 7.1, 4.8 }, { 6.95, 7.4 }, { 6.0, 9.7 }, { 3.8, 11.35 }, { 0, 11.9 } })
		crown:mesh("henry.velvet", function()
			return turned(cap, plain and 24 or 60, 16, function(a, t) return 1 - sin(pi * min(t * 1.15, 1)) * (0.034 * (1 - abs(sin(rad(a * 4 + 24 + 20 * t)))) ^ 1.6 + 0.02 * (1 - abs(sin(rad(a * 7 + 80))))) end)
		end, VELVET, "Stud", { crease = 70 })

		-- two arches: gold bands from rim to rim
		local bow = path({ { 7.3, 3.1 }, { 7.62, 5.4 }, { 7.4, 7.8 }, { 6.2, 10.3 }, { 3.6, 12.1 }, { 0, 12.6 } })
		local function arc(t) -- a place on the front half of an arch, looks outwards
			local r, y = bow(t)
			local r1, y1 = bow(max(t - 0.02, 0))
			local r2, y2 = bow(min(t + 0.02, 1))
			local up = V(0, y2 - y1, r2 - r1).Unit
			return CFrame.fromMatrix(V(0, y, r), Vector3.xAxis, up, Vector3.xAxis:Cross(up))
		end
		local W = 1.16
		crown:mesh("henry.arches", function()
			local rows = {}
			for i = 0, 14 do local f = arc(i / 14); rows[i + 1] = { f * V(-W, 0, -0.1), f * V(W, 0, -0.1), f * V(W, 0, 0.26), f * V(-W, 0, 0.26) } end
			return G.spin(G.loft(rows), 4, "y")
		end, GOLD, "Paint")
		crown:mesh("henry.archropes", function()
			local a, b = {}, {}
			for i = 0, 36 do local f = arc(i / 36 * 0.93); table.insert(a, f * V(-W + 0.06, 0, 0.26)); table.insert(b, f * V(W - 0.06, 0, 0.26)) end
			return G.spin(G.join(beads(a, 0.19, 0.11, { n = 5 }), beads(b, 0.19, 0.11, { n = 5 })), 4, "y")
		end, DEEP, "Gloss", { crease = 80 })
		crown:mesh("henry.archpearls", function()
			return G.spin(row(10, function(i) if plain and i % 4 > 1 then return nil end local k = floor((i + 1) / 2); return G.move(bead(0.7, 0.7, 0.52, 8), arc(0.3 + k * 0.125) * CF(i % 2 == 0 and 0.62 or -0.62, 0, 0.24)) end), 4, "y")
		end, PEARL, "Gloss", { crease = 88 })
		crown:mesh("henry.archstones", function()
			return G.spin(row(4, function(i) return G.move(G.move(G.lathe({ { 0.5, 0 }, { 0.5, 0.18 }, { 0.26, 0.4 } }, { n = 4 }), rx(90) * ry(45)), arc(0.36 + i * 0.125) * CF(0, 0, 0.22)) end), 4, "y")
		end, c(196, 206, 220), "Gloss", { crease = 20 })

		-- crosses
		local CY = TOP + 3.0 -- their middle
		local function each(count, fn) return row(count, function(i) return fn(i) end) end
		local step = 360 / n
		local shape = pattee(2.35, 2.45, 3.1, 0.56, 1.14, 0.3)
		crown:mesh("henry.crosses" .. tag, function()
			local edge = {}
			for i, p in shape do edge[i] = V(p[1], p[2], 0.42) end
			local one = wrap(G.move(G.join(G.extrude(shape, 0.44), G.move(cup(1.5, 1.6, 0.36, 12), CF(0, 0, 0.18)), plain and G.cube(0.1, 0.1, 0.1) or G.tube(edge, 0.13, { n = 4, closed = true })), CF(0, CY, 0.2)), R, lean)
			return each(n, function(i) return G.move(one, ry((i - 1) * step)) end)
		end, GOLD, "Gloss")
		crown:mesh("henry.crossblue" .. tag, function()
			local one = wrap(G.move(bead(1.12, 1.22, 0.56, 12), CF(0, CY, 0.48)), R, lean)
			return each(n, function(i) return G.move(one, ry((i - 1) * step)) end)
		end, SKY, "Gloss", { crease = 88 })
		crown:mesh("henry.crossred" .. tag, function()
			local list = {}
			for _, p in { { 1.14, 0, 0.62, 0.72 }, { -1.14, 0, 0.62, 0.72 }, { 0, 1.18, 0.72, 0.62 }, { 0, -1.2, 0.72, 0.62 } } do table.insert(list, G.move(bead(p[3], p[4], 0.42, 9), CF(p[1], CY + p[2], 0.4))) end
			local one = wrap(G.join(table.unpack(list)), R, lean)
			return each(n, function(i) return G.move(one, ry((i - 1) * step)) end)
		end, RUBY, "Gloss", { crease = 88 })
		crown:mesh("henry.crosspearls" .. tag, function()
			local list = {}
			for _, p in { { 1.96, 0.46 }, { 1.96, -0.46 }, { -1.96, 0.46 }, { -1.96, -0.46 }, { 0.46, 1.88 }, { -0.46, 1.88 }, { 0.62, -2.62 }, { -0.62, -2.62 } } do table.insert(list, G.move(bead(0.78, 0.78, 0.56, 9), CF(p[1], CY + p[2], 0.36))) end
			local one = wrap(G.join(table.unpack(list)), R, lean)
			return each(n, function(i) return G.move(one, ry((i - 1) * step)) end)
		end, PEARL, "Gloss", { crease = 88 })
		crown:mesh("henry.green", function() return wrap(G.move(bead(0.84, 0.66, 0.46, 9), CF(0, CY - 2.0, 0.4)), R, lean) end, c(10, 112, 70), "Gloss")

		-- lilies: two curls with a ring of pearls and a pointed leaf in the middle. Number 1, front right, is the broken one
		local function lilies(fn) return row(n - 1, function(i) return G.move(fn(i), ry((i + 0.5) * step)) end) end
		crown:mesh("henry.lilies" .. tag, function()
			local parts = {}
			for _, q in { 1, -1 } do
				table.insert(parts, G.move(coin(1.2, 0.42, 18), CF(q * 1.24, TOP + 1.95, 0)))
				if not plain then table.insert(parts, G.move(cup(1.06, 1.06, 0.26, 10), CF(q * 1.24, TOP + 1.95, 0.4))) end
				table.insert(parts, G.tube({ V(q * 1.9, TOP + 1.25, 0.2), V(q * 2.24, TOP + 0.75, 0.25), V(q * 2.2, TOP + 0.35, 0.32), V(q * 1.86, TOP + 0.22, 0.36) }, { 0.36, 0.28, 0.2, 0.1 }, { n = 6 }))
			end
			table.insert(parts, G.move(G.frame(leafLine(2.0, TOP + 2.2, TOP + 5.7, 9), leafLine(1.36, TOP + 2.62, TOP + 5.12, 9), 0.52), CF(0, 0, 0.26)))
			table.insert(parts, G.move(G.extrude({ { -0.85, TOP - 0.2 }, { 0.85, TOP - 0.2 }, { 0.5, TOP + 0.9 }, { 0.62, TOP + 2.5 }, { -0.62, TOP + 2.5 }, { -0.5, TOP + 0.9 } }, 0.5), CF(0, 0, 0.25)))
			local one = wrap(G.join(table.unpack(parts)), R, lean)
			return lilies(function() return one end)
		end, GOLD, "Gloss")
		crown:mesh("henry.lilypearls" .. tag, function()
			local list = { G.move(bead(0.74, 0.74, 0.52, 9), CF(0, TOP + 0.62, 0.42)) }
			local count = plain and 6 or 9
			for _, q in { 1, -1 } do for k = 0, count - 1 do local a = rad(k * 360 / count + 20); table.insert(list, G.move(bead(0.56, 0.56, 0.4, 7), CF(q * 1.24 + cos(a) * 0.87, TOP + 1.95 + sin(a) * 0.87, 0.36))) end end
			local one = wrap(G.join(table.unpack(list)), R, lean)
			return lilies(function() return one end)
		end, PEARL, "Gloss", { crease = 88 })
		crown:mesh("henry.lilyred" .. tag, function()
			local one = wrap(G.join(G.move(bead(0.72, 0.72, 0.4, 9), CF(-1.24, TOP + 1.95, 0.5)), G.move(bead(0.46, 0.46, 0.34, 7), CF(0, TOP + 1.3, 0.46))), R, lean)
			return lilies(function() return one end)
		end, RUBY, "Gloss", { crease = 88 })
		crown:mesh("henry.lilyblue" .. tag, function() local one = wrap(G.move(bead(0.72, 0.72, 0.4, 9), CF(1.24, TOP + 1.95, 0.5)), R, lean); return lilies(function() return one end) end, SKY, "Gloss", { crease = 88 })
		crown:mesh("henry.leaves" .. tag, function() local one = wrap(G.move(G.extrude(leafLine(1.5, TOP + 2.55, TOP + 5.2, 9), 0.2), CF(0, 0, 0.2)), R, lean); return lilies(function() return one end) end, c(18, 40, 96), "Gloss")
		crown:mesh("henry.signs" .. tag, function() -- our own little pictures: sun, moon, star, sun
			local moon = {}
			for _, p in G.arc(0, 0, 0.44, 50, 310, 10) do table.insert(moon, p) end
			for _, p in G.arc(0.2, 0, 0.36, 290, 70, 8) do table.insert(moon, p) end
			local pics = { G.extrude(G.star(8, 0.48, 0.26), 0.16), G.extrude(moon, 0.16), G.extrude(G.star(5, 0.5, 0.22), 0.16), G.extrude(G.star(8, 0.48, 0.26), 0.16) }
			return lilies(function(i) return wrap(G.move(pics[i], CF(0, TOP + 3.75, 0.34)), R, lean) end)
		end, c(240, 186, 70), "Gloss")

		-- the broken lily: a rough stump, a bent wire and one pearl that still hangs on
		local stump = crown:turn(ry(step / 2))
		stump:mesh(clean and "henry.cut" or "henry.stump", function()
			local line = clean and { { -0.85, -0.2 }, { 0.85, -0.2 }, { 0.55, 0.8 }, { 1.2, 0.72 }, { 1.95, 1.05 }, { 2.2, 1.7 }, { -2.2, 1.7 }, { -1.95, 1.05 }, { -1.2, 0.72 }, { -0.55, 0.8 } }
				or { { -0.85, -0.2 }, { 0.85, -0.2 }, { 0.55, 0.8 }, { 1.2, 0.72 }, { 1.95, 1.05 }, { 2.3, 1.75 }, { 1.86, 1.62 }, { 1.62, 2.3 }, { 1.26, 1.62 }, { 0.92, 2.15 }, { 0.62, 1.72 }, { 0.28, 2.75 }, { -0.02, 2.0 }, { -0.3, 2.42 }, { -0.62, 1.62 }, { -1.0, 1.86 }, { -1.32, 1.36 }, { -1.72, 2.0 }, { -1.9, 1.5 }, { -2.3, 1.6 }, { -1.95, 1.05 }, { -1.2, 0.72 }, { -0.55, 0.8 } }
			local parts = { G.move(G.extrude(line, 0.44), CF(0, TOP, 0.22)) }
			for _, q in { 1, -1 } do table.insert(parts, G.tube({ V(q * 1.9, TOP + 1.25, 0.2), V(q * 2.24, TOP + 0.75, 0.25), V(q * 2.2, TOP + 0.35, 0.32), V(q * 1.86, TOP + 0.22, 0.36) }, { 0.36, 0.28, 0.2, 0.1 }, { n = 6 })) end
			return wrap(G.join(table.unpack(parts)), R, lean)
		end, GOLD, "Gloss")
		stump:mesh(clean and "henry.cutedge" or "henry.stumpedge", function() -- the fresh break is darker inside
			local line = clean and { V(2.16, 1.7, 0), V(1, 1.7, 0), V(0, 1.7, 0), V(-1, 1.7, 0), V(-2.16, 1.7, 0) } or { V(2.2, 1.72, 0), V(1.86, 1.62, 0), V(1.62, 2.26, 0), V(1.26, 1.62, 0), V(0.92, 2.1, 0), V(0.62, 1.72, 0), V(0.28, 2.68, 0), V(-0.02, 2.0, 0), V(-0.3, 2.36, 0), V(-0.62, 1.62, 0), V(-1.0, 1.82, 0), V(-1.32, 1.36, 0), V(-1.72, 1.94, 0), V(-1.9, 1.5, 0), V(-2.24, 1.58, 0) }
			local list = {}
			for i, p in line do list[i] = V(p.X, TOP + p.Y, 0.3) end
			return wrap(G.tube(list, 0.12, { n = 4 }), R, lean)
		end, SHADE, "Smooth")
		stump:mesh("henry.stumppearls", function()
			local list = { G.move(bead(0.74, 0.74, 0.52, 9), CF(0, TOP + 0.62, 0.42)) }
			for _, p in { { -1.62, 1.12 }, { -1.05, 1.05 }, { 1.3, 1.1 } } do table.insert(list, G.move(bead(0.56, 0.56, 0.4, 7), CF(p[1], TOP + p[2], 0.36))) end
			return wrap(G.join(table.unpack(list)), R, lean)
		end, PEARL, "Gloss", { crease = 88 })
		local ending = bend(1.62, TOP + 2.75, 0.95)
		stump:mesh("henry.wire", function() return G.tube({ bend(0.75, TOP + 1.2, 0.4), bend(0.8, TOP + 2.0, 0.5), bend(0.96, TOP + 2.75, 0.7), bend(1.3, TOP + 3.05, 0.9), ending }, 0.1, { n = 5 }) end, DEEP, "Gloss")
		local loose = stump:limb("Loose pearl", CF(ending) * ry(math.deg(1.62 / R)), "turn z 9 2.6; turn x 5 3.4")
		loose:mesh("henry.string", function() return G.tube({ V(0, 0.05, 0), V(0, -0.62, 0) }, 0.05, { n = 4 }) end, SHADE, "Smooth")
		loose:ball(0, -0.92, 0, 0.7, PEARL, "Gloss")

		-- ball and cross on top
		crown:mesh("henry.collar", function() return G.lathe({ { 1.5, 12.55 }, { 1.5, 12.85 }, { 0.9, 13.1 }, { 0, 13.2 } }, { n = 20 }) end, DEEP, "Gloss")
		crown:ball(0, 14.1, 0, 2.6, GOLD, "Gloss")
		crown:mesh("henry.top", function() return G.move(G.extrude(pattee(1.6, 1.42, 2.5, 0.32, 0.66, 0.14), 0.44, { bevel = 0.08 }), CF(0, 17.65, 0)) end, GOLD, "Gloss")
	end)

	---------------------------------------------------------------- EMPRESS EUGENIA: a wide golden pumpkin. Eight birds lift their wings up to the ball, palm leaves of diamonds stand between them
	-- cut stones: every face gets its own brightness, so it glitters without any light
	local function glitter(m, seed, low)
		local v, f, corner = require(script.Parent.Shapes).prepare(m, 3)
		local rnd, colors = Random.new(seed or 5), {}
		for i = 1, #f do local k = rnd:NextNumber(low or 0.66, 1); colors[i] = Color3.new(k * 0.95, k * 0.98, min(k * 1.04, 1)) end
		return { v = v, f = f, n = corner, c = colors, raw = true }
	end
	local function kite(w, h, d) -- a pointed stone that stands upright, front towards +Z, four faces
		local m = { v = {}, f = {} }
		for _, z in { 0, -0.2 } do for _, p in { { 0, 0.5 }, { -0.5, -0.06 }, { 0, -0.5 }, { 0.5, -0.06 } } do table.insert(m.v, V(p[1] * w, p[2] * h, z)) end end
		table.insert(m.v, V(0, -0.04 * h, d))
		for i = 1, 4 do local j = i % 4 + 1; table.insert(m.f, { i, j, 9 }); table.insert(m.f, { i + 4, j + 4, j }); table.insert(m.f, { i + 4, j, i }) end
		return m
	end
	-- several drawings as one shape, each with its own tone. list = { { mesh, tone or function(number of the triangle), crease }, ... }, tone = 0..1 or a Color3. The color of the part is multiplied with it
	local function tint(list, crease)
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		for _, q in list do
			local v, f, corner = require(script.Parent.Shapes).prepare(q[1], q[3] or crease or 40)
			local first = #out.v
			for _, p in v do table.insert(out.v, p) end
			for i, t in f do
				local k = q[2] or 1
				if type(k) == "function" then k = k(i) end
				table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, corner[i])
				table.insert(out.c, typeof(k) == "Color3" and k or Color3.new(k, k, k))
			end
		end
		return out
	end
	local function cut(w, h, d) -- a square stone with slanted sides, front towards +Z, no back
		local m = { v = {}, f = { { 5, 6, 7 }, { 5, 7, 8 } } }
		for _, q in { { 0.5, 0 }, { 0.3, d } } do for _, p in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do table.insert(m.v, V(p[1] * w * q[1], p[2] * h * q[1], q[2])) end end
		for i = 1, 4 do local j = i % 4 + 1; table.insert(m.f, { i, j, j + 4 }); table.insert(m.f, { i, j + 4, i + 4 }) end
		return m
	end
	Items.crown.glitter, Items.crown.kite, Items.crown.tint, Items.crown.cut = glitter, kite, tint, cut
	Items.add("empresseugenia", { name = "Empress Eugenia", family = "Crowns", level = "Epic", yaw = -10 }, function(s)
		plain = s.rec ~= nil
		local n = s:check("count", 8, 6)
		local STONE = s:check("color", c(12, 122, 66), c(28, 70, 196))
		local label = s:check("label", "EUGENIA", "EUGENA")
		local same = s:check("seams", false, true)
		local step = 360 / n
		local DIAMOND, VELVET, BLOCK = c(236, 242, 248), c(120, 18, 32), c(20, 36, 92)
		local R, BAND = 6.4, 2.6
		-- the block: blue velvet with gold edges and a name plate
		s:mesh("eug.block", function() return G.move(G.extrude(G.roundRect(15.6, 15.6, 1.6, plain and 2 or 4), 3.2, { bevel = 0.35, up = true }), CF()) end, BLOCK, "Stud")
		s:mesh("eug.blockline", function()
			local a, b = {}, {}
			for _, p in G.roundRect(15.5, 15.5, 1.6, plain and 2 or 4) do local x, y = p[1] or p.X, p[2] or p.Y; table.insert(a, V(x, 0.32, y)); table.insert(b, V(x * 0.966, 3.1, y * 0.966)) end
			return G.join(G.tube(a, 0.3, { n = 6, closed = true }), G.tube(b, 0.16, { n = 5, closed = true }))
		end, GOLD, "Gloss")
		s:part(CF(0, 1.72, 7.86), 8.6, 1.9, 0.24, DEEP, "Gloss")
		s:part(CF(0, 1.72, 7.99), 8.2, 1.5, 0.13, GOLD, "Gloss")
		s:text(CF(0, 1.72, 8.08), 7.6, 1.16, label, { color = c(70, 34, 8), stroke = false, pad = 0 })

		local crown = s:turn(CF(0, 3.2, 0))
		local line, L = path({ { 6.15, BAND - 0.1 }, { 7.1, 4.3 }, { 7.6, 6.3 }, { 7.2, 8.2 }, { 5.7, 9.6 }, { 3.5, 10.15 }, { 1.5, 10.0 } })
		local over = drape(line, L)
		crown:mesh("eug.velvet", function() return turned(function(t) local r, y = line(t); return r - 0.12, y - 0.1 end, plain and 24 or 48, plain and 8 or 14) end, VELVET, "Stud", { crease = 70 })
		crown:mesh("eug.band", function()
			local p = { { R - 0.5, 0 }, { R + 0.1, 0 }, { R + 0.1, 0.62 } }
			for i = 0, 5 do table.insert(p, { R - 0.1, 0.68 + i * 0.22 }); table.insert(p, { R + 0.04, 0.79 + i * 0.22 }) end
			for _, q in { { R - 0.1, 2.0 }, { R + 0.1, 2.06 }, { R + 0.1, BAND }, { R - 0.5, BAND } } do table.insert(p, q) end
			return G.lathe(p, { n = plain and 24 or 44, closed = true })
		end, GOLD, "Gloss", { crease = 20 })
		crown:mesh("eug.lines", function() 
			local one = cut(0.8, 0.54, 0.32)
			return glitter(G.join(G.spin(G.move(one, CF(0, 0.32, R + 0.06)), 46, "y"), G.spin(G.move(one, CF(0, 2.33, R + 0.06)), 46, "y")), 3)
		end, DIAMOND, "Gloss")

		-- one bird: body, head to the side, crest, legs, toes over the edge. Below it the gold frame of a green stone
		local function bird(dir, crest)
			local mid = V(0.12 * dir, 7.42, 8.3)
			local d, e, up = V(dir * 0.9, 0, 0.436), V(-0.436 * dir, 0, 0.9), V(0, 1, 0) -- where it looks, the side of the head towards the front
			-- chest: rows of feathers, their tips hang over the row below
			local Z = G.curve({ { 3.2, 7.12 }, { 4, 7.7 }, { 4.9, 8.06 }, { 5.7, 8.2 }, { 6.5, 8.16 } })
			local W = G.curve({ { 3.2, 0.44 }, { 3.8, 0.78 }, { 4.7, 0.97 }, { 5.4, 0.9 }, { 6, 0.64 }, { 6.5, 0.46 } })
			local rows, N, K = {}, plain and 3 or 7, plain and 6 or 12
			for j = 0, N - 1 do for b = 0, 1 do
				local y = 3.2 + 3.1 * (j + b) / N
				local r, ring = b == 0 and W(y) * 1.06 + 0.07 or W(y) * 0.97, {}
				for k = 0, K - 1 do local a = 2 * pi * k / K; ring[k + 1] = V(sin(a) * r, y + (b == 0 and not plain and k % 2 == 0 and -0.24 or 0.02), Z(y) + cos(a) * r) end
				table.insert(rows, ring)
			end end
			local list = {
				{ G.loft(rows), function(i) local ring = floor((i - 1) / (2 * K)); return ring % 2 == 1 and 0.5 or (i % 4 < 2 and 0.92 or 1) end, 24 },
				{ G.tube({ V(0, 6.1, 8.14), V(0.03 * dir, 6.6, 8.16), V(0.08 * dir, 6.98, 8.2), V(0.12 * dir, 7.38, 8.28), V(0.1 * dir, 7.8, 8.26), V(0.06 * dir, 8.03, 8.2) }, { 0.54, 0.44, 0.52, 0.68, 0.5, 0.1 }, { n = plain and 6 or 12 }), 1, 60 },
				{ G.tube({ mid + d * 0.46 + up * 0.03, mid + d * 0.92 + up * 0.01, mid + d * 1.26 - up * 0.26 }, { 0.32, 0.2, 0.04 }, { n = 6 }), Color3.new(0.84, 0.6, 0.42), 60 },
				{ G.move(G.lathe({ { 0.96, 0 }, { 0.96, 0.22 }, { 0.84, 0.34 }, { 0.68, 0.28 }, { 0.68, 0 } }, { n = 4, closed = true }), at(R - 0.06, 0, 1.36) * rx(90)), 1, 20 },
			}
			if not plain then
				for q = -1, 1, 2 do table.insert(list, { G.move(bead(0.32, 0.34, 0.2, 9), CFrame.fromMatrix(mid + d * 0.3 + e * (0.5 * q) + up * 0.12, up:Cross(e * q), up, e * q)), Color3.new(0.12, 0.1, 0.24), 80 }) end
				for k = 0, 2 do -- crest
					local q = 0.5 + k * 0.42
					local w = up * cos(q) - d * sin(q)
					table.insert(list, { G.tube({ mid + w * 0.5, mid + w * (0.6 + 0.42 * crest) - d * 0.06, mid + w * (0.7 + 0.66 * crest) + up * 0.12 }, { 0.15, 0.17, 0.04 }, { n = 5 }), 0.9, 50 })
				end
			end
			for _, q in { 1, -1 } do
				table.insert(list, { G.tube({ V(q * 0.42, 2.8, 6.9), V(q * 0.45, 3.1, 7.1), V(q * 0.47, 3.55, 7.3), V(q * 0.45, 4.05, 7.5) }, { 0.16, 0.34, 0.47, 0.2 }, { n = plain and 5 or 8 }), 0.9, 60 })
				if not plain then for k = -1, 1 do table.insert(list, { G.tube({ V(q * 0.44 + k * 0.1, 2.96, 6.86), V(q * 0.44 + k * 0.22, 2.74, 7.02), V(q * 0.44 + k * 0.26, 2.44, 6.96) }, { 0.11, 0.12, 0.05 }, { n = 4 }), 0.78, 50 }) end end
			end
			return tint(list)
		end
		-- a pair of wings, laid flat along the cap: rows of feathers, the tips lie on the next row. count = 0: smooth
		local wide = G.curve({ { 0, 0.8 }, { 0.15, 1.5 }, { 0.4, 1.8 }, { 0.66, 1.36 }, { 0.86, 0.78 }, { 1, 0.44 } })
		local inside = G.curve({ { 0, 0.1 }, { 0.12, 0.34 }, { 0.36, 0.56 }, { 0.6, 0.3 }, { 0.85, 0.14 }, { 1, 0.1 } })
		local JOINT = CF(0, 4.6, 7.4)
		local HIGH, TIP = { 1, 1.12, 0.92, 0.9, 0.5 }, { -0.04, 0.3, 0.02, 0.28, -0.14 }
		local function wings(count, long)
			local list = {}
			for _, side in { 1, -1 } do
				local function cut(t, z, extra, more) -- one cross section: five points on top, two below
					local a, b, l = inside(clamp(t, 0, 1)), wide(clamp(t, 0, 1)) + more, 2.2 + (long - 2.2) * t
					local one = { V(side * a, l, -0.32), V(side * b, l, -0.32) }
					for k = 5, 1, -1 do table.insert(one, V(side * (a + (b - a) * (k - 1) / 4), l + TIP[k] * extra * (1.1 - 0.6 * t), z(HIGH[k]))) end
					if side < 0 then local back = {}; for k = 7, 1, -1 do table.insert(back, one[k]) end; one = back end
					return one
				end
				if count == 0 then
					local rows = {}
					for k = 0, 10 do rows[k + 1] = cut(k / 10, function(h) return 0.12 + 0.24 * h end, 0, 0) end
					table.insert(list, { over(G.loft(rows)), 1, 50 })
				else
					for k = 0, count - 1 do
						local low = cut(max(k / count - 0.03, 0), function(h) return 0.04 + 0.1 * h end, 0, -0.06)
						local high = cut((k + 1) / count, function(h) return 0.14 + 0.36 * h end, 1, 0.1)
						table.insert(list, { over(G.loft({ low, high })), function(i) return i > 21 and 0.45 or k % 2 == 0 and 1 or 0.84 end, 30 })
					end
				end
			end
			local m = tint(list)
			local back = JOINT:Inverse()
			for i, p in m.v do m.v[i] = back * p end
			return m
		end
		for i = 0, n - 1 do
			local place = crown:turn(ry(i * step))
			local left = not same and i % 2 == 1
			place:mesh(left and "eug.birdleft" or "eug.birdright", function() return bird(left and -1 or 1, left and 0.7 or 1) end, GOLD, "Gloss")
			local wing = plain and place or place:limb("Wings" .. i, JOINT, "turn x 3.4 5 up " .. i / n)
			local name, count, long = "eug.wingsa", 11, L - 0.5
			if same then name, count = "eug.wingssmooth", 0 elseif left then name, count, long = "eug.wingsb", 9, L - 0.75 end
			if plain then name, count = name .. "low", same and 0 or 5 end
			if plain then wing = place:turn(JOINT) end
			wing:mesh(name, function() return wings(count, long) end, GOLD, "Gloss")
			place:mesh("eug.square", function() return glitter(G.move(G.lathe({ { 0.72, 0 }, { 0.72, 0.2 }, { 0.4, 0.42 } }, { n = 4 }), at(R - 0.04, 0, 1.36) * rx(90)), 8, 0.8) end, STONE, "Gloss")
		end
		-- palm leaves between the birds
		local PAIRS = plain and 5 or 8
		for i = 0, n - 1 do
			local place = crown:turn(ry((i + 0.5) * step))
			place:mesh("eug.palmgold", function()
				local rib = {}
				for k = 0, 9 do table.insert(rib, V(0, 0.2 + (L - 0.7) * k / 9, 0.1)) end
				return G.join(over(G.join(G.tube(rib, 0.11, { n = 4 }), G.move(cup(0.86, 0.86, 0.3, 9), CF(-0.98, 0.52, 0)), G.move(cup(0.86, 0.86, 0.3, 9), CF(0.98, 0.52, 0)))), G.move(coin(0.92, 0.18, 14), at(R - 0.04, 0, 1.36)))
			end, GOLD, "Gloss")
			place:mesh("eug.palmgreen", function() return over(G.join(G.move(bead(0.62, 0.62, 0.42, 9), CF(-0.98, 0.52, 0.06)), G.move(bead(0.62, 0.62, 0.42, 9), CF(0.98, 0.52, 0.06)))) end, STONE, "Gloss", { crease = 88 })
			local function palm()
				local list = {}
				for k = 0, PAIRS - 1 do
					local t = k / (PAIRS - 1)
					local len, w = (1.36 - 0.72 * t) * (plain and 1.3 or 1), (0.56 - 0.22 * t) * (plain and 1.5 or 1)
					for _, q in { 1, -1 } do table.insert(list, G.move(kite(w, len, 0.22), CF(q * (0.13 + len * 0.3), 3.5 + (L - 5.2) * t + len * 0.3, 0.12) * rz(-38 * q))) end
				end
				table.insert(list, G.move(kite(0.44, 0.9, 0.24), CF(0, L - 0.9, 0.14)))
				-- the fan: a big stone with curls around it
				table.insert(list, G.move(bead(1.04, 1.04, 0.52, 8, true), CF(0, 1.34, 0.12)))
				if not plain then for _, a in { -82, -42, 42, 82 } do
					local q, side = rad(a), a > 0 and 1 or -1
					local d, e = V(sin(q), cos(q), 0), V(cos(q), -sin(q), 0) * side
					local o, len = V(0, 1.34, 0.14), abs(a) > 60 and 1.34 or 1.72
					table.insert(list, G.tube({ o + d * 0.4, o + d * len * 0.62, o + d * len * 0.94 + e * 0.06, o + d * len * 1.02 + e * 0.32, o + d * len * 0.8 + e * 0.46 }, { 0.12, 0.19, 0.21, 0.2, 0.15 }, { n = 4 }))
				end end
				for k = -1, 1 do table.insert(list, G.move(kite(0.42, 1.0, 0.24), CF(0, 2.5, 0.14) * rz(-24 * k) * CF(0, 0.16, 0))) end
				local flower = { G.move(bead(0.78, 0.78, 0.36, 8, true), CF(0, 0, 0.16)) }
				for k = 0, 7 do table.insert(flower, G.move(kite(0.46, 0.5, 0.26), rz(k * 45) * CF(0, 0.6, 0.16))) end
				return glitter(G.join(over(G.join(table.unpack(list))), G.move(G.join(table.unpack(flower)), at(R - 0.04, 0, 1.36))), 7)
			end
			place:mesh("eug.palm", palm, DIAMOND, "Gloss")
			if not plain then -- a sparkle jumps from leaf to leaf
				local where = over({ v = { V(0.3, 6.4, 0.75) }, f = {} }).v[1]
				place:limb("Sparkle" .. i, nil, "frame " .. (i + 1) .. " " .. n .. " " .. n * 0.45):mesh("eug.sparkle", function() return G.move(G.extrude(G.star(4, 0.85, 0.15), 0.12), CF(where) * rx(-20)) end, c(255, 255, 255), "Neon")
			end
		end

		-- ball of diamonds with a green belt, a star with four points on top
		crown:mesh("eug.collar", function() return glitter(beads(circle(1.5, 10.12, 24), 0.34, 0.2, { n = 5, closed = true }), 4) end, DIAMOND, "Gloss")
		local ball = crown:limb("Ball", CF(0, 11.5, 0), "spin y 9")
		ball:mesh("eug.ball", function()
			local p = {}
			for i = 0, 9 do local q = rad(-90 + 20 * i); p[i + 1] = { max(cos(q) * 1.62, 0), sin(q) * 1.62 } end
			return glitter(G.lathe(p, { n = plain and 10 or 18 }), 11, 0.6)
		end, DIAMOND, "Gloss")
		ball:mesh("eug.belt", function()
			local list = {}
			local cube = G.cube(0.5, 0.46, 0.4)
			for k = 0, 17 do table.insert(list, G.move(cube, ry(k * 20) * CF(0, 0, 1.58))) end
			for k = 1, 8 do table.insert(list, G.move(cube, rz(-90 + k * 20) * CF(0, 1.58, 0) * rx(90))) end
			return glitter(G.join(table.unpack(list)), 6, 0.76)
		end, STONE, "Gloss")
		ball:mesh("eug.stem", function() return G.lathe({ { 0.4, 1.5 }, { 0.42, 1.72 }, { 0.14, 1.86 }, { 0.14, 2.3 }, { 0, 2.3 } }, { n = 8 }) end, GOLD, "Gloss")
		ball:mesh("eug.star", function()
			local m = { v = { V(0, 3.5, 0.52), V(0, 3.5, -0.52) }, f = {} }
			for k = 0, 7 do local a = rad(k * 45); local r = k % 2 == 1 and 0.42 or k % 4 == 0 and 1.55 or 1.12; table.insert(m.v, V(sin(a) * r, 3.5 + cos(a) * r, 0)) end
			for k = 0, 7 do local a, b = 3 + k, 3 + (k + 1) % 8; table.insert(m.f, { 1, b, a }); table.insert(m.f, { 2, a, b }) end
			return glitter(m, 9, 0.7)
		end, DIAMOND, "Gloss")
	end)

	---------------------------------------------------------------- NINE DRAGON CROWN: green cap full of pearls and blue feathers, nine golden dragons on top, long flaps with pearls behind
	Items.add("ninedragoncrown", { name = "Nine Dragon Crown", family = "Crowns", level = "Legendary", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local dragons = s:check("count", 9, 8)
		local CLOTH = s:check("color", c(26, 96, 66), c(36, 68, 164))
		local number = s:check("label", "9", "6")
		local painted = s:check("seams", false, true)
		local ALL = c(255, 255, 255) -- shapes with several colors: every piece brings its own
		local BLUE, LIGHT, RED, STONE, DARK = c(16, 92, 190), c(72, 158, 236), c(178, 14, 42), c(34, 44, 128), c(28, 38, 82)
		local HIGH = 8.7 -- the cap stands so high, the flaps need room
		local line, L = path({ { 6.0, 1.7 }, { 6.35, 3.9 }, { 6.46, 6.1 }, { 6.2, 8.1 }, { 5.3, 9.9 }, { 3.6, 11.3 }, { 1.6, 11.95 }, { 0.05, 12.05 } })
		local over = drape(line, L)
		local function laid(list) for _, q in list do q[1] = over(q[1]) end return tint(list) end -- flat pieces onto the cap
		-- stand: round block of dark red lacquer, clear tube
		s:mesh("nine.base", function() return G.lathe({ { 5.7, 0 }, { 5.9, 0.15 }, { 5.9, 1.35 }, { 5.6, 1.6 }, { 0, 1.6 } }, { n = 40 }) end, c(92, 16, 24), "Stud")
		s:mesh("nine.baserings", function() return G.join(G.lathe({ { 5.8, 0 }, { 6.2, 0 }, { 6.2, 0.32 }, { 5.8, 0.42 } }, { n = 40, closed = true }), G.tube(circle(5.72, 1.52, 40), 0.13, { n = 4, closed = true }), G.lathe({ { 1.7, 1.5 }, { 2.3, 1.5 }, { 2.3, 1.8 }, { 1.95, 2.05 }, { 1.7, 2.05 } }, { n = 20, closed = true })) end, GOLD, "Gloss")
		s:cyl(0, 1.6, 0, 3.3, HIGH - 1.4, c(206, 232, 244), "Glass", { t = 0.62 })

		local cap = s:turn(CF(0, HIGH, 0))
		cap:mesh("nine.cap", function() return turned(line, plain and 24 or 48, plain and 8 or 14) end, CLOTH, "Stud", { crease = 70 })
		cap:mesh("nine.under", function() return G.lathe({ { 0, 0.12 }, { 6.0, 0.12 }, { 6.0, 0.3 }, { 0, 0.3 } }, { n = 32 }) end, c(30, 20, 24), "Smooth")
		cap:mesh("nine.band", function() return G.lathe({ { 5.6, 0 }, { 6.06, 0 }, { 6.06, 1.72 }, { 5.6, 1.72 } }, { n = plain and 28 or 56, closed = true }) end, c(150, 20, 26), "Stud")
		cap:mesh("nine.edges", function() return G.join(G.tube(circle(6.1, 0.08, plain and 28 or 48), 0.2, { n = 4, closed = true }), G.tube(circle(6.1, 1.74, plain and 28 or 48), 0.12, { n = 3, closed = true })) end, GOLD, "Gloss")
		cap:mesh("nine.pearlline", function() return beads(circle(6.2, 2.0, 88), 0.22, 0.12, { n = 4, closed = true }) end, PEARL, "Gloss", { crease = 80 })

		-- red band: gold plate with the number in front, stones in gold and little flowers of pearls
		cap:mesh("nine.plate", function() return G.move(G.join(G.lathe({ { 1.2, 0 }, { 1.2, 0.22 }, { 1.08, 0.34 }, { 0.94, 0.26 }, { 0, 0.26 } }, { n = 24 }), G.spin(G.move(bead(0.24, 0.24, 0.16, 6), CF(0, 0.24, 1.07) * rx(-90)), 16, "y")), at(6.0, 0, 0.9) * rx(90)) end, GOLD, "Gloss")
		cap:text(at(6.31, 0, 1.02), 1.5, 1.3, number, { color = c(120, 12, 20), stroke = false, pad = 0 })
		cap:part(at(6.27, 0, 0.32), 0.7, 0.12, 0.1, c(120, 12, 20), "Smooth")
		cap:mesh("nine.bandstones", function()
			local list = {}
			for k = 1, 9 do
				local p = at(6.03, k * 36, 0.88)
				table.insert(list, { G.move(cup(1.6, 1.24, 0.44, 12, true), p), GOLD })
				table.insert(list, { G.move(bead(1.1, 0.82, 0.62, 10, false, true), p * CF(0, 0, 0.12)), k % 2 == 1 and STONE or RED, 88 })
			end
			if not plain then for k = 0, 9 do
				local p = at(6.05, k * 36 + 18, 0.9)
				for i = 0, 5 do local a = rad(i * 72 + 90); table.insert(list, { G.move(bead(0.36, 0.36, 0.25, 7, true, true), p * (i == 5 and CF(0, 0, 0.05) or CF(cos(a) * 0.36, sin(a) * 0.36, 0))), PEARL, 88 }) end
			end end
			return tint(list)
		end, ALL, "Gloss")

		-- two rows of gem flowers: a stone in gold with a ring of pearls. Between them blue feather eyes
		local function flowers(first, second)
			local list = {}
			for r, tone in { first, second } do
				local y = r == 1 and 3.55 or 1.35
				table.insert(list, { G.move(cup(1.5, 1.28, 0.42, 11, true), CF(0, y, 0)), GOLD })
				table.insert(list, { G.move(bead(1.06, 0.88, 0.6, 10, false, true), CF(0, y, 0.1)), tone, 88 })
				local n = plain and 5 or 8
				for i = 0, n - 1 do local a = rad(i * 360 / n + 22.5); table.insert(list, { G.move(bead(0.58, 0.58, 0.4, 8, true, true), CF(cos(a) * 1.08, y + sin(a) * 0.98, 0.04)), PEARL, 88 }) end
			end
			return laid(list)
		end
		for i = 0, 9 do if i ~= 5 then
			local odd = i % 2 == 1
			cap:turn(ry(i * 36)):mesh(odd and "nine.flowersb" or "nine.flowersa", function() return odd and flowers(STONE, RED) or flowers(RED, STONE) end, ALL, "Gloss")
		end end
		local flame = { { 0, -0.92 }, { 0.36, -0.8 }, { 0.56, -0.45 }, { 0.5, -0.08 }, { 0.68, 0.34 }, { 0.43, 0.28 }, { 0.44, 0.7 }, { 0.23, 0.54 }, { 0, 1.12 }, { -0.23, 0.54 }, { -0.44, 0.7 }, { -0.43, 0.28 }, { -0.68, 0.34 }, { -0.5, -0.08 }, { -0.56, -0.45 }, { -0.36, -0.8 } }
		for i = 0, 9 do
			cap:turn(ry(i * 36 + 18)):mesh("nine.eyes", function()
				local list = {}
				for _, y in { 1.35, 3.5 } do
					table.insert(list, { G.move(G.scale(plate(flame, 0.12), 1.14, 1.1, 1), CF(0, y, 0.04)), GOLD })
					table.insert(list, { G.move(plate(flame, 0.12), CF(0, y, 0.15)), BLUE })
					if not plain then table.insert(list, { G.move(plate(leafLine(0.52, -0.42, 0.42, 4), 0.1), CF(0, y - 0.22, 0.24)), LIGHT }) end
				end
				return laid(list)
			end, ALL, "Gloss")
		end

		-- feather clouds in three layers, every piece with a gold edge
		local function lobes(circles, n)
			local t = {}
			for k = 0, n - 1 do
				local a = 2 * pi * k / n
				local x, y, best = cos(a), sin(a), 0.1
				for _, q in circles do
					local b = q[1] * x + q[2] * y
					local d = b * b - (q[1] * q[1] + q[2] * q[2] - q[3] * q[3])
					if d >= 0 then best = max(best, b + sqrt(d)) end
				end
				t[k + 1] = { x * best, y * best }
			end
			return t
		end
		local puff = lobes({ { -0.95, -0.05, 0.55 }, { 0, 0.62, 0.72 }, { 0.95, -0.05, 0.55 }, { 0, -0.1, 0.62 }, { 0.42, -0.62, 0.42 } }, plain and 10 or 18)
		cap:mesh(painted and "nine.cloudspainted" or "nine.clouds", function()
			local list = {}
			for r, q in { { 8.75, 8, 0.12, 1.04 }, { 9.95, 7, 0.4, 0.98 }, { 11.2, 5, 0.68, 0.98 } } do
				if not (painted and r == 2) then for k = 0, q[2] - 1 do
					local turn = ry((k + (r % 2 == 0 and 0.5 or 0)) * 360 / q[2])

					local function add(size, z, d, tone) table.insert(list, { G.move(over(G.move(G.scale(plate(puff, d), size, size, 1), CF(0, q[1], z))), turn), tone }) end
					if painted then add(q[4], 0.02, 0.06, BLUE) else
						add(q[4] * 1.13, q[3], 0.14, GOLD); add(q[4], q[3] + 0.13, 0.14, r == 2 and LIGHT or k % 2 == 0 and BLUE or c(34, 122, 220))
					end
				end end
			end
			return tint(list)
		end, ALL, "Gloss")

		-- six blue birds with fan wings and long tails, they look down
		local function bird()
			local Y = 5.95
			local list = { { G.move(bead(1.2, 1.8, 0.98, 11, false, true), CF(0, Y + 0.2, 0.1)), LIGHT, 88 } }
			local function put(m, tone, z) table.insert(list, { G.move(m, CF(0, Y, z)), tone }) end
			for _, q in { 1, -1 } do
				put(plate({ { 0.3 * q, 0.9 }, { 0.66 * q, 1.1 }, { 2.06 * q, -0.1 }, { 1.86 * q, -0.86 }, { 1.2 * q, -1.32 }, { 0.6 * q, -1.1 } }, 0.12), GOLD, 0.12)
				for k, e in { { 1.86, -0.42 }, { 1.46, -0.94 }, { 0.88, -1.12 } } do
					local a = V(0.5, 0.78, 0)
					local d = V(e[1], e[2], 0) - a
					local w = V(-d.Y, d.X, 0).Unit
					local b = a + d * 0.94
					local p = {}
					for _, x in { a - w * 0.1, b - w * 0.26, a + d + w * 0.0, b + w * 0.26, a + w * 0.1 } do table.insert(p, { x.X * q, x.Y }) end
					put(plate(p, 0.14), k == 2 and LIGHT or BLUE, 0.23)
				end
			end
			for k = -1, 1 do -- tail feathers with teeth
				local p, back = {}, {}
				local len = k == 0 and 3.0 or 2.6
				for i = 0, 6 do
					local t = i / 6
					local w = i == 6 and 0 or (i % 2 == 0 and 0.17 or 0.4) * (1.1 - 0.5 * t)
					table.insert(p, { w, len * t }); if i < 6 then table.insert(back, 1, { -w, len * (t + 0.0) }) end
				end
				for _, q in back do table.insert(p, q) end
				table.insert(list, { G.move(plate(p, 0.12), CF(k * 0.34, Y + 0.85, 0.14 + (k == 0 and 0.1 or 0)) * rz(-24 * k)), k == 0 and BLUE or c(20, 74, 160) })
				if not plain then table.insert(list, { G.tube({ V(k * 0.34, Y + 0.85, 0.36), V(k * (0.34 + 0.41 * len * 0.92), Y + 0.85 + len * 0.86, 0.36) }, 0.06, { n = 4 }), LIGHT }) end
			end
			table.insert(list, { G.tube({ V(0, Y - 0.5, 0.5), V(0, Y - 0.86, 1.0), V(0, Y - 1.04, 1.36), V(0, Y - 1.16, 1.7), V(0, Y - 1.2, 1.86) }, { 0.36, 0.28, 0.4, 0.34, 0.1 }, { n = plain and 5 or 8 }), LIGHT, 70 })
			table.insert(list, { G.tube({ V(0, Y - 1.2, 1.74), V(0, Y - 1.4, 1.92), V(0, Y - 1.66, 1.92) }, { 0.18, 0.14, 0.03 }, { n = 5 }), GOLD, 60 })
			if not plain then
				for k = -1, 1 do table.insert(list, { G.tube({ V(k * 0.12, Y - 0.8, 1.42), V(k * 0.3, Y - 0.42, 1.56), V(k * 0.44, Y - 0.24, 1.8) }, { 0.13, 0.12, 0.03 }, { n = 4 }), BLUE, 50 }) end
				for _, q in { 1, -1 } do table.insert(list, { G.move(bead(0.2, 0.2, 0.12, 6), CF(0.31 * q, Y - 1.04, 1.52) * ry(68 * q)), c(240, 96, 24), 88 }) end
			end
			return laid(list)
		end
		-- a string: pearl, blue stone, pearl, red drop. It hangs from 0, 0, 0
		local function cord()
			local function round(y, w, h, n, tone) return { G.move(G.lathe({ { 0, h / 2 }, { w * 0.36, h * 0.34 }, { w / 2, 0 }, { w * 0.36, -h * 0.34 }, { 0, -h / 2 } }, { n = n }), CF(0, y, 0)), tone, 88 } end
			if plain then return tint({ round(-0.4, 0.62, 0.8, 5, STONE), round(-1.5, 0.6, 1.4, 5, RED) }) end
			return tint({
				{ G.tube({ V(0, 0.1, 0), V(0, -1.6, 0) }, 0.04, { n = 3 }), GOLD }, round(-0.24, 0.36, 0.36, 6, PEARL), round(-0.72, 0.68, 0.58, 7, STONE), round(-1.16, 0.34, 0.34, 6, PEARL),
				{ G.move(G.lathe({ { 0, 0 }, { 0.2, -0.12 }, { 0.32, -0.62 }, { 0.24, -0.98 }, { 0, -1.12 } }, { n = 7 }), CF(0, -1.34, 0)), RED, 88 },
			})
		end
		local count = 0
		local function hang(where, a, tilt) -- where = place on the cap, seen from its middle
			count += 1
			local place = CF(where) * ry(a)
			local b = plain and cap:turn(place) or cap:limb("Drop" .. count, place, "turn z 5 3 sine " .. (count * 0.13) % 1 .. "; turn x 3 4.4 sine " .. (count * 0.29) % 1)
			b:mesh("nine.drop", cord, ALL, "Gloss")
		end
		local beak = over({ v = { V(0, 5.95 - 1.62, 1.92) }, f = {} }).v[1]
		for _, a in { 18, -18, 54, -54, 90, -90 } do
			cap:turn(ry(a)):mesh("nine.bird", bird, ALL, "Gloss")
			hang(ry(a) * beak, a)
		end

		-- the dragons: long body like a wave, two horns, whiskers, four legs, the tail stands up
		local function dragon()
			local back, r = {}, {}
			for i, q in { { -1.7, 3.0, 0.07 }, { -1.95, 2.5, 0.16 }, { -1.5, 1.95, 0.22 }, { -1.72, 1.35, 0.27 }, { -1.2, 0.85, 0.35 }, { -0.4, 0.95, 0.42 }, { 0.35, 1.05, 0.44 }, { 0.95, 0.85, 0.4 }, { 1.4, 1.05, 0.34 }, { 1.72, 1.5, 0.32 }, { 2.0, 1.8, 0.34 } } do back[i] = V(0, q[2], q[1]); r[i] = q[3] end
			local dark = 0.72
			local list = {
				{ G.tube(back, r, { n = plain and 5 or 8 }), function(i) return floor((i - 1) / (plain and 10 or 16)) % 2 == 0 and 1 or 0.8 end, 60 },
				{ G.tube({ V(0, 1.86, 1.75), V(0, 1.94, 2.15), V(0, 1.78, 2.6), V(0, 1.64, 3.0), V(0, 1.66, 3.2) }, { 0.3, 0.46, 0.34, 0.3, 0.12 }, { n = plain and 5 or 8, flat = 0.85 }), 1, 50 },
				{ G.tube({ V(0, 1.5, 2.2), V(0, 1.3, 2.62), V(0, 1.22, 2.96) }, { 0.2, 0.22, 0.1 }, { n = 5 }), 0.86, 50 },
			}
			for _, q in { 1, -1 } do
				table.insert(list, { G.tube({ V(q * 0.2, 2.2, 2.1), V(q * 0.36, 2.72, 1.72), V(q * 0.42, 2.86, 1.2) }, { 0.13, 0.1, 0.03 }, { n = 4 }), dark, 50 }) -- horn
				local legs = { { V(q * 0.3, 0.9, 0.85), V(q * 0.56, 0.42, 1.0), V(q * 0.56, 0.1, 1.45) }, { V(q * 0.28, 0.85, -1.05), V(q * 0.54, 0.4, -1.3), V(q * 0.54, 0.05, -0.95) } }
				for _, leg in legs do if plain then leg = { leg[1], leg[3] } end table.insert(list, { G.tube(leg, plain and 0.2 or { 0.25, 0.18, 0.14 }, { n = plain and 3 or 5 }), 0.94, 50 }) end
				if not plain then
					table.insert(list, { G.tube({ V(q * 0.24, 1.7, 3.0), V(q * 0.7, 1.95, 2.8), V(q * 0.86, 2.5, 2.3), V(q * 0.7, 2.75, 1.7) }, { 0.06, 0.06, 0.05, 0.02 }, { n = 3 }), 1.0, 60 }) -- whisker
					table.insert(list, { G.move(bead(0.26, 0.28, 0.16, 7), CF(q * 0.38, 2.06, 2.3) * ry(66 * q)), Color3.new(0.2, 0.05, 0.05), 88 })

				end
			end
			for i = 2, #back - 1 do -- a row of points along the back
				local along = (back[i + 1] - back[i - 1]).Unit
				local up = V(0, along.Z, -along.Y)
				local p = back[i] + up * r[i] * 0.8
				local m = G.extrude({ { -0.24, 0 }, { 0.24, 0 }, { -0.1, 0.48 } }, 0.1)
				if not plain then table.insert(list, { G.move(m, CFrame.fromMatrix(p, along, up)), dark }) end
			end
			return tint(list)
		end
		local spots = { { 0, 4.5, 11.0, -4 }, { 36, 4.6, 10.9, 6 }, { -36, 4.6, 10.9, 6 }, { 72, 4.9, 10.6, 12 }, { -72, 4.9, 10.6, 12 }, { -108, 5.7, 9.6, 14 }, { 150, 4.6, 10.9, 8 }, { -150, 4.6, 10.9, 8 }, { 108, 5.7, 9.6, 14 } }
		for i = 1, dragons do
			local q = spots[i]
			local place = ry(q[1]) * CF(0, q[3], q[2]) * rx(q[4])
			local b = i == 1 and not plain and cap:limb("Dragon", place, "turn x -6 6 up") or cap:turn(place)
			b:mesh("nine.dragon", dragon, GOLD, "Gloss")
			if i > 1 then hang(place * V(0, 1.28, 3.02), q[1]) end
		end
		hang(ry(0) * CF(0, 11.0, 4.5) * rx(-4) * V(0, 1.28, 3.02), 0)

		-- long flaps behind: blue cloth, a border of pearls, stones, a fringe
		local rim = { { -0.25, 0.3 }, { -0.5, -1.6 }, { -0.55, -3.4 }, { -0.2, -5.0 }, { 0.7, -6.4 }, { 2.0, -7.1 }, { 2.95, -6.85 }, { 3.2, -6.15 }, { 2.5, -5.4 }, { 1.7, -4.5 }, { 1.25, -3.2 }, { 0.95, -1.4 }, { 0.35, 0.3 } }
		local function flap(rich)
			local list = { { G.extrude(rim, 0.24), DARK } }
			local border = {}
			for i, p in rim do local q = rim[i % #rim + 1]; for k = 0, 3 do table.insert(border, V(p[1] + (q[1] - p[1]) * k / 4, p[2] + (q[2] - p[2]) * k / 4, 0)) end end
			table.insert(list, { beads(border, 0.24, 0.14, { n = rich and 4 or 3, closed = true }), PEARL, 60 })
			if rich then for _, z in { 1, -1 } do for k, p in plain and {} or { { 0.24, -1.7 }, { 0.6, -4.0 }, { 2.1, -6.2 } } do
				local where = CF(p[1], p[2], z * 0.11) * ry(z == 1 and 0 or 180)
				table.insert(list, { G.move(cup(0.96, 0.96, 0.22, 9, true), where), GOLD })
				table.insert(list, { G.move(bead(0.66, 0.66, 0.36, 8, false, true), where * CF(0, 0, 0.06)), k % 2 == 1 and RED or LIGHT, 88 })
			end end end
			for k, p in { { -0.55, -2.6 }, { -0.5, -3.7 }, { -0.25, -4.8 }, { 0.3, -5.8 }, { 1.0, -6.6 }, { 1.8, -7.0 }, { 2.6, -7.0 } } do
				local t = {}
				for i = 0, 5 do table.insert(t, V(p[1] - (k < 4 and 0.24 or 0), p[2] - 0.1 - i * 0.24, 0)) end
				if rich and not plain then table.insert(list, { beads(t, 0.06, 0.14, { n = 4 }), PEARL, 60 }) end
			end
			local m = tint(list)
			local side = ry(-90)
			for i, p in m.v do m.v[i] = side * p end
			for i, q in m.n do m.n[i] = { side * q[1], side * q[2], side * q[3] } end
			return m
		end
		for _, q in { 1, -1 } do
			for k = 0, 1 do
				local place = ry(q * (166 - k * 20)) * CF(0, 0.2, 6.05)
				local b = plain and cap:turn(place) or cap:limb("Flap" .. q .. k, place, "turn x -2.4 5 up " .. (k * 0.15 + (q > 0 and 0 or 0.1)))
				b:mesh(k == 1 and "nine.flap" or "nine.flapinside", function() return flap(k == 1) end, ALL, "Gloss")
			end
		end
		cap:mesh("nine.clasps", function() return row(4, function(i) return G.move(bead(0.9, 1.0, 0.5, 8), at(6.05, 180 + (i - 2.5) * 20 + (i > 2 and 4 or -4), 0.5)) end) end, GOLD, "Gloss")
	end)
end
