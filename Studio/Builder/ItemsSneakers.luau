--[[ REAL OR FAKE - the sneakers. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	Always one single shoe, about 27 units long: toe at -X, heel at +X, the outer side looks at the viewer (+Z). It stands on its own sole.

	HOW A SHOE IS MADE
	The whole upper is ONE smooth surface, read off the side photo: shoe{ rows } below. Two numbers name every point on it:
		u  the way around:  0 = tip of the toe, 1 = middle of the heel, 1..2 = back to the toe along the inner side
		v  the way up:      0 = at the sole, 1 = upper edge (middle of the toe, edge of the lace opening, collar)
	Every leather panel, seam, stitch, hole and letter is drawn in pixels of the side photo and laid onto that surface, so it follows the shoe. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad, pi, floor, clamp = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.pi, math.floor, math.clamp
	local yAxis = Vector3.yAxis

	------------------------------------------------------------------------------------------------ small tools
	local function lerp(a, b, k) return a + (b - a) * k end
	local function many(n, least) local k = #G.circle(1, 100) / 100; return k == 1 and n or max(least or 2, floor(n * k + 0.5)) end -- fewer points for the light shelf copy, see Bake.luau
	local function pow(a, e) return math.sign(a) * abs(a) ^ e end
	local function num(q, a) if type(q) == "function" then return q(a) end return q end
	local function glue(list) -- many meshes into one, as they are
		local r = { v = {}, f = {} }
		for _, m in list do local k = #r.v; for _, p in m.v do table.insert(r.v, p) end; for _, t in m.f do table.insert(r.f, { t[1] + k, t[2] + k, t[3] + k }) end end
		return r
	end
	-- a band through points. N = which way its flat side looks. w = width, t = thickness, crown = how far the edges hang down: a number or a list with one per point. sq = 2 oval .. 8 box
	local function band(P, N, w, t, o)
		o = o or {}
		local n, e = many(o.n or 10, min(o.n or 10, 6)), 2 / (o.sq or 2.6)
		local function at(q, i) if type(q) == "table" then return q[i] end return q or 0 end
		local rows = {}
		for i, p in P do
			local T = ((P[i + 1] or o.closed and P[1] or p) - (P[i - 1] or o.closed and P[#P] or p)).Unit
			local side = T:Cross(N[i]).Unit
			local up = side:Cross(T).Unit
			local row = {}
			for k = 1, n do
				local a = 2 * pi * (k - 0.5) / n
				local x, y = pow(cos(a), e), pow(sin(a), e)
				row[k] = p + side * (x * at(w, i) / 2) + up * (y * at(t, i) / 2 - at(o.crown, i) * x * x)
			end
			rows[i] = row
		end
		return G.loft(rows, { closed = o.closed })
	end
	-- a row of stitches along points: raised dashes, all in one mesh. wob(i, n) = how far dash i jumps out of the row
	local function dashes(P, N, o)
		local len, gap, w, h = o.len or 0.34, o.gap or 0.2, (o.w or 0.12) / 2, o.h or 0.07
		if many(100) < 100 then len, gap = len * 2, gap * 2 end
		local at, m = { 0 }, { v = {}, f = {} }
		for i = 2, #P do at[i] = at[i - 1] + (P[i] - P[i - 1]).Magnitude end
		local n = max(1, floor(at[#P] / (len + gap) + 0.5))
		local step, k = at[#P] / n, 1
		local function where(s) while k < #P - 1 and at[k + 1] < s do k += 1 end local q = clamp((s - at[k]) / max(at[k + 1] - at[k], 1e-6), 0, 1); return P[k]:Lerp(P[k + 1], q), N[k]:Lerp(N[k + 1], q).Unit end
		for i = 1, n do
			local a, na = where((i - 0.5) * step - len / 2)
			local b, nb = where((i - 0.5) * step + len / 2)
			if (b - a).Magnitude > 1e-3 then
				local side = (b - a):Cross(na + nb).Unit
				local off = side * (o.wob and o.wob(i, n) or 0)
				local j = #m.v
				for _, q in { { a, na }, { b, nb } } do
					local p, u = q[1] + off, q[2]
					table.insert(m.v, p - side * w - u * 0.05); table.insert(m.v, p + side * w - u * 0.05); table.insert(m.v, p + side * w * 0.8 + u * h); table.insert(m.v, p - side * w * 0.8 + u * h)
				end
				for _, t in { { 1, 5, 6 }, { 1, 6, 2 }, { 2, 6, 7 }, { 2, 7, 3 }, { 3, 7, 8 }, { 3, 8, 4 }, { 4, 8, 5 }, { 4, 5, 1 }, { 1, 2, 3 }, { 1, 3, 4 }, { 5, 8, 7 }, { 5, 7, 6 } } do table.insert(m.f, { t[1] + j, t[2] + j, t[3] + j }) end
			end
		end
		return m
	end
	-- a soft line through all points (ropes), n points between two of them
	local function soft(p, n, closed)
		local t, k = {}, #p
		n = many(n or 4, 2)
		local function at(i) if closed then return p[(i - 1) % k + 1] end return p[clamp(i, 1, k)] end
		for i = 1, closed and k or k - 1 do
			local a, b, d, e = at(i - 1), at(i), at(i + 1), at(i + 2)
			for j = 0, n - 1 do local q = j / n; table.insert(t, (b * 2 + (d - a) * q + (a * 2 - b * 5 + d * 4 - e) * q * q + (b * 3 - a - d * 3 + e) * q * q * q) / 2) end
		end
		if not closed then table.insert(t, p[k]) end
		return t
	end
	-- a thin cord wound around a rope: P = middle line of the rope, r = its radius, pitch = way for one turn, w = radius of the cord
	local function twine(P, r, pitch, w, turn)
		local at, n = { 0 }, turn or 5
		for i = 2, #P do at[i] = at[i - 1] + (P[i] - P[i - 1]).Magnitude end
		if many(100) < 100 then pitch *= 2 end
		local m, Q, k, up = floor(at[#P] / pitch * n), {}, 1, nil
		for i = 0, m do
			local s = at[#P] * i / m
			while k < #P - 1 and at[k + 1] < s do k += 1 end
			local t = (P[k + 1] - P[k]).Unit
			if not up then up = abs(t.Y) > 0.9 and Vector3.xAxis or yAxis end
			local side = t:Cross(up).Unit
			up = side:Cross(t).Unit
			local a = 2 * pi * i / n
			Q[i + 1] = P[k]:Lerp(P[k + 1], clamp((s - at[k]) / max(at[k + 1] - at[k], 1e-6), 0, 1)) + (side * cos(a) + up * sin(a)) * r
		end
		return G.tube(Q, w, { n = turn and 5 or 4 })
	end
	-- a splash of paint on a surface: a flat uneven blot, big ones with two small drops beside them. No tails. p = place, n = looks away from the surface, r = size, i = its number, so every one looks different
	local function splash(p, n, r, i)
		local x = (abs(n.Y) > 0.98 and Vector3.xAxis or yAxis:Cross(n)).Unit
		local y = n:Cross(x).Unit
		local m = { v = {}, f = {} }
		local function blot(q, size, k, skirt)
			local b = #m.v
			m.v[b + 1] = q + n * 0.045
			for j = 1, k do
				local a, d = 2 * pi * (j + i * 0.37) / k, size * lerp(0.72, 1.28, (sin(j * 12.9 + i * 4.7) * 43.7) % 1)
				local w = x * (cos(a) * d) + y * (sin(a) * d)
				m.v[b + 1 + j] = q + w + n * 0.03
				if skirt then m.v[b + 1 + k + j] = q + w - n * 0.06 end
			end
			for j = 1, k do
				local o = b + 1
				local e = j % k + 1
				table.insert(m.f, { o, o + j, o + e })
				if skirt then table.insert(m.f, { o + j, o + k + j, o + k + e }); table.insert(m.f, { o + j, o + k + e, o + e }) end
			end
		end
		local full = many(100) == 100
		blot(p, r, r > 0.11 and full and 9 or r > 0.07 and 7 or 5, r > 0.13 and full)
		if full and r > 0.11 then for q = 1, 2 do local a = i * 2.4 + q * 2.1; blot(p + (x * cos(a) + y * sin(a)) * r * (1.75 + 0.3 * q), r * 0.32, 4) end end
		return m
	end
	-- a fine curved thread of paint, l long. It never touches a blot, otherwise it looks like a tail
	local function thread(p, n, l, i)
		local x = (abs(n.Y) > 0.98 and Vector3.xAxis or yAxis:Cross(n)).Unit
		local y = n:Cross(x).Unit
		local a = i * 2.39996
		local d, e = x * cos(a) + y * sin(a), y * cos(a) - x * sin(a)
		local m, bend = { v = {}, f = {} }, l * lerp(-0.3, 0.3, (i * 0.618) % 1)
		for k = 0, 3 do
			local s = k / 3
			local q = p + d * ((s - 0.5) * l) + e * (bend * sin(pi * s) + l * 0.05 * sin(7 * s + i)) + n * 0.03
			local w = e * lerp(0.032, 0.012, s)
			table.insert(m.v, q + w); table.insert(m.v, q - w)
			if k > 0 then local o = k * 2; table.insert(m.f, { o, o + 2, o - 1 }); table.insert(m.f, { o - 1, o + 2, o + 1 }) end
		end
		return m
	end
	-- letters made of bars, drawn in X/Y, middle at 0, 0, one unit high, thickness in Z from 0 up
	local function bow(cx, cy, rx1, ry1, a0, a1, n) local t = {}; for i = 0, n or 6 do local a = rad(lerp(a0, a1, i / (n or 6))); table.insert(t, { cx + cos(a) * rx1, cy + sin(a) * ry1 }) end; return t end
	local function chain(...) local t = {}; for _, l in { ... } do for _, p in l do table.insert(t, p) end end; return t end
	local ABC = {
		A = { 0.72, { { 0.02, 0 }, { 0.36, 1 }, { 0.7, 0 } }, { { 0.15, 0.3 }, { 0.57, 0.3 } } },
		B = { 0.62, { { 0, 0 }, { 0, 1 } }, chain({ { 0, 1 } }, bow(0.34, 0.76, 0.24, 0.24, 90, -90), { { 0, 0.52 } }), chain(bow(0.34, 0.26, 0.28, 0.26, 90, -90), { { 0, 0 } }) },
		D = { 0.66, { { 0, 0 }, { 0, 1 } }, chain({ { 0, 1 } }, bow(0.28, 0.5, 0.38, 0.5, 90, -90, 8), { { 0, 0 } }) },
		E = { 0.52, { { 0.52, 1 }, { 0, 1 }, { 0, 0 }, { 0.52, 0 } }, { { 0, 0.5 }, { 0.44, 0.5 } } },
		F = { 0.52, { { 0.52, 1 }, { 0, 1 }, { 0, 0 } }, { { 0, 0.5 }, { 0.44, 0.5 } } },
		G = { 0.7, chain(bow(0.36, 0.5, 0.36, 0.5, 42, 318, 11), { { 0.68, 0.46 }, { 0.4, 0.46 } }) },
		H = { 0.66, { { 0, 0 }, { 0, 1 } }, { { 0.66, 0 }, { 0.66, 1 } }, { { 0, 0.5 }, { 0.66, 0.5 } } },
		I = { 0, { { 0, 0 }, { 0, 1 } } },
		K = { 0.62, { { 0, 0 }, { 0, 1 } }, { { 0.6, 1 }, { 0.04, 0.42 } }, { { 0.24, 0.6 }, { 0.62, 0 } } },
		L = { 0.5, { { 0, 1 }, { 0, 0 }, { 0.5, 0 } } },
		M = { 0.82, { { 0, 0 }, { 0.02, 1 }, { 0.41, 0.3 }, { 0.8, 1 }, { 0.82, 0 } } },
		N = { 0.66, { { 0, 0 }, { 0, 1 }, { 0.66, 0 }, { 0.66, 1 } } },
		O = { 0.74, bow(0.37, 0.5, 0.37, 0.5, 90, -270, 14), closed = true },
		P = { 0.6, { { 0, 0 }, { 0, 1 } }, chain({ { 0, 1 } }, bow(0.32, 0.72, 0.28, 0.28, 90, -90), { { 0, 0.44 } }) },
		R = { 0.62, { { 0, 0 }, { 0, 1 } }, chain({ { 0, 1 } }, bow(0.32, 0.73, 0.28, 0.27, 90, -90), { { 0, 0.46 } }), { { 0.28, 0.46 }, { 0.62, 0 } } },
		S = { 0.58, chain(bow(0.29, 0.74, 0.28, 0.26, 35, 200, 7), { { 0.12, 0.56 }, { 0.46, 0.44 } }, bow(0.29, 0.26, 0.29, 0.26, 20, -145, 7)) },
		T = { 0.62, { { 0, 1 }, { 0.62, 1 } }, { { 0.31, 1 }, { 0.31, 0 } } },
		W = { 0.98, { { 0, 1 }, { 0.23, 0 }, { 0.49, 0.9 }, { 0.75, 0 }, { 0.98, 1 } } },
		Y = { 0.68, { { 0, 1 }, { 0.34, 0.46 }, { 0.68, 1 } }, { { 0.34, 0.5 }, { 0.34, 0 } } },
		Z = { 0.6, { { 0, 1 }, { 0.6, 1 }, { 0, 0 }, { 0.6, 0 } } },
		["0"] = { 0.58, bow(0.29, 0.5, 0.29, 0.5, 90, -270, 14), closed = true },
		["1"] = { 0.24, { { 0, 0.78 }, { 0.24, 1 }, { 0.24, 0 } } },
		["3"] = { 0.56, chain(bow(0.27, 0.76, 0.26, 0.24, 140, -80, 7), { { 0.22, 0.52 } }), chain({ { 0.22, 0.52 } }, bow(0.27, 0.26, 0.29, 0.26, 80, -145, 7)) },
		["5"] = { 0.56, chain({ { 0.52, 1 }, { 0.06, 1 }, { 0.02, 0.56 } }, bow(0.26, 0.31, 0.3, 0.31, 120, -140, 9)) },
		["#"] = { 0.46, bow(0.23, 0.5, 0.23, 0.5, 90, -270, 14), { { 0.05, 0.2 }, { 0.41, 0.8 } }, closed = true, slim = 0.6 }, -- a narrow zero with a slash. slim = its other lines are thinner
	}
	local function bar(pts, w, z0, z1, closed) -- one line with thickness: width w, from z0 to z1
		local n, L, R = #pts, {}, {}
		if closed and (V(pts[1][1], pts[1][2], 0) - V(pts[n][1], pts[n][2], 0)).Magnitude < 1e-3 then n -= 1 end
		for i = 1, n do
			local p = V(pts[i][1], pts[i][2], 0)
			local a = pts[i - 1] or closed and pts[n] or nil
			local b = i < n and pts[i + 1] or closed and pts[1] or nil
			local d1, d2 = a and (p - V(a[1], a[2], 0)).Unit, b and (V(b[1], b[2], 0) - p).Unit
			d1, d2 = d1 or d2, d2 or d1
			local n1, n2 = V(-d1.Y, d1.X, 0), V(-d2.Y, d2.X, 0)
			local k = (n1 + n2) / max(0.35, 1 + n1:Dot(n2)) * (w / 2)
			local e = (not closed and i == 1) and -d2 * w * 0.5 or (not closed and i == n) and d1 * w * 0.5 or Vector3.zero
			L[i], R[i] = p + k + e, p - k + e
		end
		local rows = {}
		for i = 1, n do rows[i] = { L[i] + V(0, 0, z0), R[i] + V(0, 0, z0), R[i] + V(0, 0, z1), L[i] + V(0, 0, z1) } end
		return G.loft(rows, { closed = closed })
	end
	-- a word as one mesh. h = height, w = width of the bars (share of the height), gap = space between letters (share of the height), depth = thickness
	local function word(str, h, w, gap, depth, stretch)
		local list, x, z = {}, 0, 0
		w, stretch = w or 0.2, stretch or 1
		for i = 1, #str do
			local ch = string.sub(str, i, i)
			if ch == " " then x += 0.42 else
				local g = ABC[ch] or error("no letter " .. ch)
				for k = 2, #g do
					z = (z + 1) % 3
					local pts = {}
					for j, p in g[k] do pts[j] = { x + w / 2 + p[1] * stretch, lerp(w / 2, 1 - w / 2, p[2]) } end
					table.insert(list, bar(pts, w * (k > 2 and g.slim or 1), 0, depth / h * (1 + z * 0.02), g.closed and k == 2))
				end
				x += g[1] * stretch + w + gap
			end
		end
		x -= gap
		return G.move(G.scale(glue(list), h, h, h), CF(-x * h / 2, -h / 2, 0)), x * h
	end
	-- flat stitches: like dashes, but only a small painted field each. For double rows on smooth hems
	local function marks(P, N, o)
		local len, gap, w = o.len or 0.3, o.gap or 0.16, (o.w or 0.07) / 2
		if many(100) < 100 then len, gap = len * 2, gap * 2 end
		local at, m, k = { 0 }, { v = {}, f = {} }, 1
		for i = 2, #P do at[i] = at[i - 1] + (P[i] - P[i - 1]).Magnitude end
		local n = max(1, floor(at[#P] / (len + gap) + 0.5))
		local step = at[#P] / n
		local function where(s) while k < #P - 1 and at[k + 1] < s do k += 1 end local q = clamp((s - at[k]) / max(at[k + 1] - at[k], 1e-6), 0, 1); return P[k]:Lerp(P[k + 1], q), N[k]:Lerp(N[k + 1], q).Unit end
		for i = 1, n do
			local a, na = where((i - 0.5) * step - len / 2)
			local b, nb = where((i - 0.5) * step + len / 2)
			if (b - a).Magnitude > 1e-3 then
				local side, j = (b - a):Cross(na + nb).Unit * w, #m.v
				for _, p in { a - side, a + side, b + side, b - side } do table.insert(m.v, p) end
				table.insert(m.f, { j + 1, j + 2, j + 3 }); table.insert(m.f, { j + 1, j + 3, j + 4 })
			end
		end
		return m
	end
	---- finished shapes: several colors in one shape, and studs that stay in form on round bodies
	local prepare = require(script.Parent.Shapes).prepare
	local ALL = c(255, 255, 255) -- the part color of shapes that bring their own colors
	local function pick(m, want) -- only the triangles that want(number) says yes to
		local r, new = { v = {}, f = {} }, {}
		for i, t in m.f do
			if want(i) then
				local q = {}
				for k, id in t do if not new[id] then table.insert(r.v, m.v[id]); new[id] = #r.v end; q[k] = new[id] end
				table.insert(r.f, q)
			end
		end
		return r
	end
	-- several pieces with their own colors in one shape: { { mesh, color or function(point, s, t) -> color, crease }, ... }. s, t = the place on a panel made by S.patch, so its colors run in clean stripes
	local function tint(list, crease)
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		local function key(p) return floor(p.X * 400 + 0.5) .. "," .. floor(p.Y * 400 + 0.5) .. "," .. floor(p.Z * 400 + 0.5) end
		for _, q in list do
			local v, f, corner = prepare(q[1], q[3] or crease or 38)
			local first, st, last = #out.v, {}, { 0.5, 0.5 }
			for i, r in q[1].st or {} do local t = q[1].f[i]; st[key((q[1].v[t[1]] + q[1].v[t[2]] + q[1].v[t[3]]) / 3)] = r end
			for _, p in v do table.insert(out.v, p) end
			for i, t in f do
				table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, corner[i])
				local p = (v[t[1]] + v[t[2]] + v[t[3]]) / 3
				last = q[1].st and st[key(p)] or last
				table.insert(out.c, type(q[2]) == "function" and q[2](p, last[1], last[2]) or q[2])
			end
		end
		return out
	end
	-- the place where a line from outside hits a finished drawing: p = a point near it, d = the way outwards. For small things that lie on something domed
	local function onto(m, p, d)
		local best, at = -1e9, p
		for _, t in m.f do
			local a, e1, e2 = m.v[t[1]], m.v[t[2]] - m.v[t[1]], m.v[t[3]] - m.v[t[1]]
			local h = d:Cross(e2)
			local det = e1:Dot(h)
			if abs(det) > 1e-9 then
				local r = p - a
				local u = r:Dot(h) / det
				local q = r:Cross(e1)
				local v = d:Dot(q) / det
				if u >= 0 and v >= 0 and u + v <= 1 then local k = e2:Dot(q) / det; if k > best then best, at = k, p + d * k end end
			end
		end
		return at
	end
	--[[ STUDS ON ROUND BODIES. The game looks at the BOX around a shape to decide from which side it lays the studs on. In the long flat box of a shoe every round place gets smeared studs.
		So a studded body is cut into cells that all have the same box, nearly a cube, and sit a whole number of studs apart. Every slope now gets its studs from the right side,
		and the pattern runs on from cell to cell, so nobody sees the cuts (the normals are made before the cut). Two tiny specks (0.004) in the corners hold each box open.
		m = mesh, bump = size of the studs, room = { lowest, highest corner }: no box goes beyond that. most = biggest cell, thin plates may stay in one ]]
	local function cells(m, bump, room, crease, most)
		local v, f, corner, tone = m.v, m.f, m.n, m.c -- a drawing made by tint keeps its colors
		if not m.raw then v, f, corner = prepare(m, crease or 38) end
		local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
		for _, p in v do lo = lo:Min(p); hi = hi:Max(p) end
		local AXES, n, step, c0, half, big = { "X", "Y", "Z" }, {}, {}, {}, {}, 0
		for _, a in AXES do
			local l = hi[a] - lo[a]
			n[a] = max(1, math.ceil(l / (most or 11.5)))
			step[a] = n[a] > 1 and floor(l / n[a] / bump + 1e-6) * bump or 0
			half[a] = (l - (n[a] - 1) * step[a]) / 2
			c0[a] = lo[a] + half[a]
			big = max(big, half[a])
		end
		for _, a in AXES do -- every box as big as the biggest side, if there is room
			local r0, r1 = room[1][a], room[2][a]
			if n[a] == 1 then
				if r1 - r0 > 2 * big then c0[a] = clamp(c0[a], r0 + big, r1 - big) else c0[a] = (r0 + r1) / 2 end
				c0[a] = clamp(c0[a], hi[a] - big, lo[a] + big)
			end
			local last = c0[a] + (n[a] - 1) * step[a]
			half[a] = max(c0[a] - lo[a], hi[a] - last, min(big, c0[a] - r0, r1 - last))
		end
		local list, at = {}, {}
		local function cell(i, j, k)
			local id = i * 100 + j * 10 + k
			if not at[id] then at[id] = { mid = V(c0.X + i * step.X, c0.Y + j * step.Y, c0.Z + k * step.Z), key = {}, v = {}, f = {}, n = {}, c = tone and {} or nil, raw = true }; table.insert(list, at[id]) end
			return at[id]
		end
		local function cut(poly, a, x, side) -- keeps the part of a polygon with side * p[a] <= side * x
			local out = {}
			for i, p in poly do
				local q = poly[i % #poly + 1]
				local dp, dq = side * (p[1][a] - x), side * (q[1][a] - x)
				if dp <= 0 then table.insert(out, p) end
				if (dp < 0 and dq > 0) or (dp > 0 and dq < 0) then local t = dp / (dp - dq); table.insert(out, { p[1]:Lerp(q[1], t), p[2]:Lerp(q[2], t) }) end
			end
			return out
		end
		for i, t in f do
			local tri, a0, a1 = {}, V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
			for k = 1, 3 do tri[k] = { v[t[k]], corner[i][k] }; a0, a1 = a0:Min(v[t[k]]), a1:Max(v[t[k]]) end
			local function range(a) if n[a] == 1 then return 0, 0 end return clamp(floor((a0[a] - c0[a]) / step[a] + 0.5), 0, n[a] - 1), clamp(floor((a1[a] - c0[a]) / step[a] + 0.5), 0, n[a] - 1) end
			local x0, x1 = range("X"); local y0, y1 = range("Y"); local z0, z1 = range("Z")
			for x = x0, x1 do for y = y0, y1 do for z = z0, z1 do
				local poly = tri
				for _, q in { { "X", x, x0, x1 }, { "Y", y, y0, y1 }, { "Z", z, z0, z1 } } do
					local a = q[1]
					if q[2] > q[3] then poly = cut(poly, a, c0[a] + (q[2] - 0.5) * step[a], -1) end
					if q[2] < q[4] then poly = cut(poly, a, c0[a] + (q[2] + 0.5) * step[a], 1) end
				end
				if #poly >= 3 then
					local p, ids = cell(x, y, z), {}
					for k, q in poly do
						local w = q[1]
						local key = floor(w.X * 5000 + 0.5) .. "," .. floor(w.Y * 5000 + 0.5) .. "," .. floor(w.Z * 5000 + 0.5)
						if not p.key[key] then table.insert(p.v, w); p.key[key] = #p.v end
						ids[k] = p.key[key]
					end
					for k = 2, #poly - 1 do
						local d, e, g = ids[1], ids[k], ids[k + 1]
						if d ~= e and e ~= g and d ~= g and (p.v[e] - p.v[d]):Cross(p.v[g] - p.v[d]).Magnitude > 1e-7 then table.insert(p.f, { d, e, g }); table.insert(p.n, { poly[1][2].Unit, poly[k][2].Unit, poly[k + 1][2].Unit }); if tone then table.insert(p.c, tone[i]) end end
					end
				end
			end end end
		end
		for _, p in list do
			for _, q in { -1, 1 } do
				local w, k = p.mid + V(half.X, half.Y, half.Z) * q, #p.v
				for _, d in { V(0, 0, 0), V(0.004, 0, 0), V(0, 0.004, 0) } do table.insert(p.v, w - d * q) end
				table.insert(p.f, { k + 1, k + 2, k + 3 }); table.insert(p.n, { V(0, 0, 1), V(0, 0, 1), V(0, 0, 1) })
				if tone then table.insert(p.c, ALL) end
			end
			p.key, p.mid = nil, nil
		end
		return list
	end
	local drawn = Items.memory() -- the cells of every body, by name
	-- a studded body: like s:mesh, but cut into cells. o.room is needed. o.paint = function(point) -> color paints it (then col = ALL)
	local function studded(s, name, draw, col, mat, o)
		if many(100) < 100 then return s:mesh(name, o.paint and function() return tint({ { draw(), o.paint } }, o.crease) end or draw, col, mat, o) end -- the shelf copy melts everything into one piece anyway
		local function all()
			if not drawn[name] then
				drawn[name] = cells(draw(), o.bump or 1, o.room, o.crease, o.most)
				if o.paint then for _, m in drawn[name] do m.c = {}; for i, t in m.f do m.c[i] = o.paint((m.v[t[1]] + m.v[t[2]] + m.v[t[3]]) / 3) end end end
			end
			return drawn[name]
		end
		for i = 1, require(script.Parent.Shapes).pieces(name) or #all() do s:mesh(name .. i, function() return all()[i] end, col, mat, o) end
	end
	------------------------------------------------------------------------------------------------ the shoe
	--[[ px     function(px, py) -> x, y   pixels of the side photo to design units, toe at -X
		pc     units for one percent of the length
		rows   { u, xb, zb, xt, yt, zt, n, k, bow, bulge }: a line from the sole (xb) up to the upper edge (xt, yt) in photo pixels. zb, zt = half width there in percent
		       n = how boxy (2 round, 3 boxy), k = 0 a dome like a toe, 1 a straight wall like a shaft, bow = share of the heel line, bulge = how much the side swells in percent
		base   line where the upper sits on the sole, heel = line of the back, both in photo pixels
		bend   { { x, shift }, ... } in percent: the middle line of a real shoe is bent. sink = how deep the upper sits in the sole ]]
	local function shoe(o)
		local S, pc = {}, o.pc
		local X = function(p) return (o.px(p, 0)) end
		local Y = function(p) local _, y = o.px(0, p); return y end
		S.X, S.Y = X, Y
		function S.over(list, dy) -- a height line from photo pixels: function(x)
			local t = {}
			for _, q in list do table.insert(t, { X(q[1]), Y(q[2]) + (dy or 0) }) end
			table.sort(t, function(a, b) return a[1] < b[1] end)
			return G.curve(t)
		end
		local x0, x1 = X(o.rows[1][2]), X(o.rows[#o.rows][2])
		local base = S.over(o.base, -(o.sink or 0.25))
		S.base = S.over(o.base)
		-- the lines over u, continued a little on the other side, so toe and heel become round
		local cols = {}
		for q = 2, 10 do
			local t, flip = {}, (q == 3 or q == 6 or q == 10) and -1 or 1
			local function val(r) local w = r[q] or 0; if q == 2 or q == 4 then return X(w) elseif q == 5 then return Y(w) elseif q == 3 or q == 6 or q == 10 then return w * pc end return w end
			local R = o.rows
			for i = 3, 2, -1 do table.insert(t, { -R[i][1], val(R[i]) * flip }) end
			for _, r in R do table.insert(t, { r[1], val(r) }) end
			for i = #R - 1, #R - 2, -1 do table.insert(t, { 2 - R[i][1], val(R[i]) * flip }) end
			cols[q] = G.curve(t)
		end
		local memo = {}
		local function row(u)
			local r = memo[u]
			if not r then r = {}; for q = 2, 10 do r[q] = cols[q](u) end; r.yb = base(r[2]); memo[u] = r end
			return r
		end
		local heel
		if o.heel then
			local t = {}
			for _, q in o.heel do table.insert(t, { Y(q[2]), X(q[1]) }) end
			table.sort(t, function(a, b) return a[1] < b[1] end)
			local line, r = G.curve(t), row(1)
			heel = function(h) return line(lerp(r.yb, r[5], h)) - lerp(r[2], r[4], h) end
		else heel = function() return 0 end end
		local function raw(u, v)
			local s = 1
			u %= 2
			if u > 1 then u, s = 2 - u, -1 end
			local r = row(u)
			local a, e = v * pi / 2, 2 / r[7]
			local w, h = max(cos(a), 0) ^ e, max(sin(a), 0) ^ e
			w, h = lerp(w, 1 - v, r[8]), lerp(h, v, r[8])
			return V(r[4] + (r[2] - r[4]) * w + (r[9] > 0 and r[9] * heel(h) or 0), r.yb + (r[5] - r.yb) * h, s * (r[6] + (r[3] - r[6]) * w + r[10] * sin(pi * h)))
		end
		local function normal(u, v)
			local e = 2e-3
			local function at(q, t) return (raw(q + e, t) - raw(q - e, t)):Cross(raw(q, min(t + e, 1)) - raw(q, max(t - e, 0))) end
			local n = at(u, v)
			if n.Magnitude < 1e-7 then n = at(u + 0.012, clamp(v, 0.03, 0.97)); if u % 1 == 0 then n = V(n.X, n.Y, 0) end end
			return n.Magnitude > 1e-12 and n.Unit or yAxis
		end
		S.raw, S.normal = raw, normal
		function S.at(u, v, out) return raw(u, v) + normal(u, v) * (out or 0) end
		-- the bend of the middle line. Everything that is finished goes through it
		local shift = {}
		for i, q in o.bend or { { 0, 0 }, { 100, 0 } } do shift[i] = { lerp(x0, x1, q[1] / 100), q[2] * pc } end
		shift = G.curve(shift)
		local function bent(p) return V(p.X, p.Y, p.Z + shift(p.X)) end
		local function W(m) for i, p in m.v do m.v[i] = bent(p) end return m end
		S.bent, S.W = bent, W
		-- a place on the finished shoe: z looks away from it, y goes up
		function S.place(u, v, out)
			local e = 4e-3
			local p, a, b = bent(S.at(u, v, out)), bent(raw(u + e, v)) - bent(raw(u - e, v)), bent(raw(u, min(v + e, 1))) - bent(raw(u, max(v - e, 0)))
			local z = a:Cross(b).Unit
			local x = (abs(z.Y) > 0.98 and a or yAxis:Cross(z)).Unit
			return CFrame.fromMatrix(p, x, z:Cross(x).Unit, z)
		end

		---- where is this photo pixel on the surface?
		local net
		local function solve(pick, a, b, hint)
			local u, v
			if hint then u, v = hint[1], hint[2] else
				if not net then net = {}; for i = 0, 60 do for j = 0, 20 do table.insert(net, { i / 60, j / 20, raw(i / 60, j / 20) }) end end end
				local bd = 1e9
				for _, q in net do local x, y = pick(q[3]); local d = (x - a) ^ 2 + (y - b) ^ 2; if d < bd then u, v, bd = q[1], q[2], d end end
			end
			local ex, ey = 1, 1
			for _ = 1, 14 do
				local x, y = pick(raw(u, v))
				ex, ey = a - x, b - y
				if abs(ex) + abs(ey) < 2e-4 then break end
				local du, dv = u < 0.5 and 1e-3 or -1e-3, v < 0.5 and 1e-3 or -1e-3
				local xu, yu = pick(raw(u + du, v))
				local xv, yv = pick(raw(u, v + dv))
				xu, yu, xv, yv = (xu - x) / du, (yu - y) / du, (xv - x) / dv, (yv - y) / dv
				local det = xu * yv - xv * yu
				if abs(det) < 1e-5 then break end
				u = clamp(u + clamp((ex * yv - xv * ey) / det, -0.1, 0.1), 0, 1)
				v = clamp(v + clamp((xu * ey - ex * yu) / det, -0.15, 0.15), 0, 1)
			end
			return u, v, abs(ex) + abs(ey)
		end
		local function sideView(p) return p.X, p.Y end
		local function topView(p) return p.X, p.Z end
		function S.uvAt(x, y, hint) -- design units, seen from the side
			local u, v, miss = solve(sideView, x, y, hint)
			if hint and miss > 0.01 then u, v, miss = solve(sideView, x, y) end
			return u, v, miss
		end
		function S.uv(px, py) return S.uvAt(o.px(px, py)) end
		function S.uvTop(px, z) return solve(topView, X(px), z * pc) end -- photo pixel along the shoe, z in percent from the middle
		local function along(fix, px, py) -- the nearest place on an edge: fix(k) gives u, v
			local x, y = o.px(px, py)
			local best, bd = 0, 1e9
			for i = 0, 200 do local p = raw(fix(i / 200)); local d = (p.X - x) ^ 2 + (p.Y - y) ^ 2; if d < bd then best, bd = i / 200, d end end
			local lo, hi = max(best - 0.005, 0), min(best + 0.005, 1)
			for _ = 1, 18 do
				local a, b = lerp(lo, hi, 0.382), lerp(lo, hi, 0.618)
				local p, q = raw(fix(a)), raw(fix(b))
				if (p.X - x) ^ 2 + (p.Y - y) ^ 2 < (q.X - x) ^ 2 + (q.Y - y) ^ 2 then hi = b else lo = a end
			end
			return fix((lo + hi) / 2)
		end
		local EDGE = { heel = function(k) return 1, k end, toe = function(k) return 0, k end, rim = function(k) return k, 1 end, foot = function(k) return k, 0 end }
		--[[ a line on the surface through photo pixels: { { px, py }, { px, py, "heel" }, ... }. "heel", "toe", "rim" (upper edge), "foot" (at the sole) nail a point to that edge. A number instead is the place u, only the height is read from the photo then.
			o.straight = straight pieces with sharp corners. Gives back a function(s) -> u, v with s from 0 to 1 ]]
		function S.line(pts, opt)
			local U, T, len, last = {}, {}, 0, nil
			local list = pts
			if opt and opt.straight then
				list = {}
				for i = 1, #pts - 1 do local a, b = pts[i], pts[i + 1]; local n = max(1, floor(sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) / (opt.step or 18))); for k = 0, n - 1 do table.insert(list, k == 0 and a or { lerp(a[1], b[1], k / n), lerp(a[2], b[2], k / n) }) end end
				table.insert(list, pts[#pts])
			end
			for i, q in list do
				local u, v
				if type(q[3]) == "number" then u, v = q[3], S.vAt(q[3], Y(q[2])) elseif q[3] then u, v = along(EDGE[q[3]], q[1], q[2]) else u, v = S.uv(q[1], q[2]) end
				local p = V(q[1], q[2], 0)
				if last then len += max((p - last).Magnitude, 1e-3) end
				last = p
				U[i], T[i] = { len, u }, { len, v }
			end
			if opt and opt.straight then
				return function(s)
					local l = s * len
					local i = 1
					while i < #U - 1 and U[i + 1][1] < l do i += 1 end
					local k = clamp((l - U[i][1]) / (U[i + 1][1] - U[i][1]), 0, 1)
					return lerp(U[i][2], U[i + 1][2], k), lerp(T[i][2], T[i + 1][2], k)
				end
			end
			local fu, ft = G.curve(U), G.curve(T)
			return function(s) return fu(s * len), ft(s * len) end
		end
		function S.edge(name, a, b) -- a piece of an edge between two places given in photo pixels or as numbers u
			local u0 = type(a) == "table" and (along(EDGE[name], a[1], a[2])) or a
			local u1 = type(b) == "table" and (along(EDGE[name], b[1], b[2])) or b
			local v = name == "rim" and 1 or 0
			return function(s) return lerp(u0, u1, s), v end, u0, u1
		end

		--[[ a panel between two lines A and B (both run the same way). o.out = how high it lies, a number or a function(s, t), o.deep = how far its edge goes into the shoe
			o.around = "heel" or "toe": the lines end there, the panel goes on around it to the other side. o.both = the same on the inner side, o.over = how far it stands over the upper edge ]]
		function S.patch(A, B, q)
			q = q or {}
			local nu, nv, deep = many(q.nu or 12, 2), many(q.nv or 4, q.least or 1), q.deep or 0.25
			if q.around and nu % 2 == 1 then nu += 1 end
			local L = { { 0, A } } -- q.mid = { { t, line }, ... }: more lines between A and B
			for _, k in q.mid or {} do table.insert(L, k) end
			table.insert(L, { 1, B })
			local function where(s, t)
				local other = false
				if q.around then s = q.around == "toe" and 2 * s - 1 or 1 - 2 * s; if s < 0 then s, other = -s, true end; if q.around == "heel" then s = 1 - s end end
				local i = 1
				while i < #L - 1 and L[i + 1][1] < t do i += 1 end
				local u0, v0 = L[i][2](s); local u1, v1 = L[i + 1][2](s)
				local k = (t - L[i][1]) / (L[i + 1][1] - L[i][1])
				local u, v = lerp(u0, u1, k), lerp(v0, v1, k)
				if other then return q.around == "heel" and 2 - u or -u, v end
				return u, v
			end
			local m, top, low, here = { v = {}, f = {}, st = {} }, {}, {}, nil
			local function put(p) table.insert(m.v, p) return #m.v end
			for i = 0, nu do
				top[i], low[i] = {}, {}
				for j = 0, nv do
					local s, t = i / nu, j / nv
					local u, v = where(s, t)
					local p, n = raw(u, v), normal(u, v)
					if v > 0.9995 and q.over then local up = p - raw(u, 0.96); if up.Magnitude > 1e-4 then p += up.Unit * q.over end end
					top[i][j] = put(p + n * (type(q.out) == "function" and q.out(s, t) or q.out or 0.15))
					if q.closed or i == 0 or i == nu or j == 0 or j == nv then low[i][j] = put(p - n * deep) end
				end
			end
			local function tri(a, b, d) table.insert(m.f, { a, b, d }); table.insert(m.st, here) end
			local function quad(a, b, d, e) tri(a, b, d); tri(a, d, e) end
			for i = 0, nu - 1 do for j = 0, nv - 1 do here = { (i + 0.5) / nu, (j + 0.5) / nv }; quad(top[i][j], top[i + 1][j], top[i + 1][j + 1], top[i][j + 1]); if q.closed then quad(low[i][j], low[i][j + 1], low[i + 1][j + 1], low[i + 1][j]) end end end
			for i = 0, nu - 1 do here = { (i + 0.5) / nu, 0 }; quad(low[i][0], low[i + 1][0], top[i + 1][0], top[i][0]); here = { here[1], 1 }; quad(top[i][nv], top[i + 1][nv], low[i + 1][nv], low[i][nv]) end
			for j = 0, nv - 1 do here = { 0, (j + 0.5) / nv }; quad(top[0][j], top[0][j + 1], low[0][j + 1], low[0][j]); here = { 1, here[2] }; quad(low[nu][j], low[nu][j + 1], top[nu][j + 1], top[nu][j]) end
			local vol = 0
			for _, t in m.f do vol += m.v[t[1]]:Dot(m.v[t[2]]:Cross(m.v[t[3]])) end
			-- does it look outwards? (the lines may run either way)
			local u, v = where(0.31, 0.5)
			local e = 1e-3
			local a, b = raw(where(0.31 + e, 0.5)) - raw(where(0.31 - e, 0.5)), raw(where(0.31, 0.5 + e)) - raw(where(0.31, 0.5 - e))
			if a:Cross(b):Dot(normal(u, v)) < 0 then for _, t in m.f do t[2], t[3] = t[3], t[2] end; vol = -vol end
			if q.both then local st = table.clone(m.st); table.move(m.st, 1, #m.st, #st + 1, st); m = glue({ m, G.mirrorZ(m) }); m.st = st end
			return m
		end
		-- points and normals along a line, n pieces. both = goes on around the heel (or the toe) to the other side
		function S.run(line, out, n, around)
			local P, N = {}, {}
			n = n or 40
			local function put(u, v, s) local q = normal(u, v); table.insert(P, raw(u, v) + q * num(out, s)); table.insert(N, q) end
			if around == "toe" then for i = n, 1, -1 do local u, v = line(i / n); put(-u, v, i / n) end end
			for i = 0, n do local u, v = line(i / n); put(u, v, i / n) end
			if around == "heel" then for i = n - 1, 0, -1 do local u, v = line(i / n); put(2 - u, v, i / n) end end
			return P, N
		end
		-- a flat drawing (X/Y, from G.extrude or word) laid onto the side. px, py = its middle, out = how high, turn = degrees
		function S.decal(m, px, py, out, turn)
			local x, y = o.px(px, py)
			local r, hint = { v = {}, f = m.f }, nil
			local a = rad(turn or 0)
			for i, p in m.v do
				local u, v = S.uvAt(x + p.X * cos(a) - p.Y * sin(a), y + p.X * sin(a) + p.Y * cos(a), hint)
				hint = { u, v }
				r.v[i] = S.at(u, v, out + p.Z)
			end
			return r
		end

		--[[ a flat island on the surface: outline in photo pixels, its corners get cut once so it looks soft. out = height of its top. Follows the curve of the shoe also when it is big.
			o.rings = { { share of the size, height }, ... } from the outline to the middle, for a dome. o.place = function(px, py) -> u, v for things that lie on something thick ]]
		function S.blob(pts, out, o_)
			local list, cx, cy = {}, 0, 0
			for i, p in pts do local a, b = pts[(i - 2) % #pts + 1], pts[i % #pts + 1]; local k = o_ and o_.cut or 0.25; table.insert(list, { lerp(p[1], a[1], k), lerp(p[2], a[2], k) }); if k > 0 then table.insert(list, { lerp(p[1], b[1], k), lerp(p[2], b[2], k) }) end; cx += p[1] / #pts; cy += p[2] / #pts end
			if many(100) < 100 then local t = {}; for i = 1, #list, 2 do local a, b = list[i], list[i % #list + 1]; table.insert(t, { (a[1] + b[1]) / 2, (a[2] + b[2]) / 2 }) end; list = t end
			local where = o_ and o_.place
			local mu, mv
			if where then mu, mv = where(cx, cy) else mu, mv = S.uv(cx, cy) end
			local uv, n = {}, #list
			for i, p in list do
				local u, v
				if where then u, v = where(p[1], p[2]) else local x, y = o.px(p[1], p[2]); u, v = S.uvAt(x, y, { mu, mv }) end
				uv[i] = { u, v }
			end
			local function lift(u, v) if type(out) == "function" then return out(u, v) end return out end
			local m = { v = {}, f = {} }
			local function put(k, h) local r = {}; for i, q in uv do local u, v = lerp(mu, q[1], k), lerp(mv, q[2], k); table.insert(m.v, S.at(u, v, lift(u, v) + h)); r[i] = #m.v end return r end
			local prof, rings = o_ and o_.rings or { { 1, -0.2 }, { 1, -0.03 }, { 0.9, 0 }, { 0.45, 0 } }, {}
			for r, q in prof do rings[r] = put(q[1], q[2]) end
			table.insert(m.v, S.at(mu, mv, lift(mu, mv) + prof[#prof][2]))
			local mid = #m.v
			for r = 1, #rings - 1 do for i = 1, n do local j = i % n + 1; local a, b = rings[r], rings[r + 1]; table.insert(m.f, { a[i], a[j], b[j] }); table.insert(m.f, { a[i], b[j], b[i] }) end end
			for i = 1, n do table.insert(m.f, { mid, rings[#rings][i], rings[#rings][i % n + 1] }) end
			local last = rings[#rings]
			local a, b, d = m.v[last[1]], m.v[last[floor(n / 3) + 1]], m.v[last[floor(2 * n / 3) + 1]]
			if (b - a):Cross(d - a):Dot(S.normal(mu, mv)) < 0 then for _, t in m.f do t[2], t[3] = t[3], t[2] end end
			return m
		end
		--[[ a cord over the shoe: from a hole on the outer side { px, py } over the middle line (cx = photo pixel there) to a hole on the inner side. r = radius, lift = how high it runs over the middle ]]
		function S.cord(h1, h2, cx, cy, r, lift, n)
			local u1, v1 = S.uv(h1[1], h1[2])
			local u2, v2 = S.uv(h2[1], h2[2])
			local uc = along(EDGE.rim, cx, cy)
			local P = {}
			n = many(n or 18, 9)
			for i = 0, n do
				local s = i / n
				local k = s < 0.5 and s * 2 or (1 - s) * 2
				local e = k * k * (3 - 2 * k)
				local u, v = lerp(s < 0.5 and u1 or u2, uc, lerp(k, e, 0.5)), lerp(s < 0.5 and v1 or v2, 1, k)
				local h = (i == 0 or i == n) and -0.15 or r * 0.92 + lift * sin(pi * s)
				if s > 0.5 then u = 2 - u end
				P[i + 1] = S.at(u, v, h)
			end
			return G.tube(P, r, { n = 8 })
		end

		---- the sole: the outline of the upper, moved outwards by d
		local arc
		local function table_() if not arc then arc = { { 0, 0 } }; local l, p = 0, raw(0, 0); for i = 1, 400 do local q = raw(i / 200, 0); l += (V(q.X, 0, q.Z) - V(p.X, 0, p.Z)).Magnitude; arc[i + 1] = { l, i / 200 }; p = q end end return arc end
		S.round = function() return table_()[401][1] end -- way around the whole sole
		function S.uAt(l) local t = table_(); local a, b = 1, 401; l %= t[401][1]; while b - a > 1 do local q = (a + b) // 2; if t[q][1] <= l then a = q else b = q end end return lerp(t[a][2], t[b][2], (l - t[a][1]) / max(t[b][1] - t[a][1], 1e-6)) end
		function S.lenAt(u) local t = table_(); u = (u % 2) * 200; local i = floor(u); return lerp(t[i + 1][1], (t[i + 2] or t[i + 1])[1], u - i) end
		function S.rim(u, d) -- point of the outline and the way outwards
			local e = 2e-3
			local p, t = raw(u, 0), raw(u + e, 0) - raw(u - e, 0)
			local n = V(-t.Z, 0, t.X).Unit
			return V(p.X, 0, p.Z) + n * d, n
		end
		function S.us(n) local t, l = {}, S.round(); for i = 1, n do t[i] = S.uAt(l * (i - 1) / n) end; return t end
		-- layers of the sole. rows from the bottom up: { how far out, height }, each a number or a function(x, u). exact = take n as it is (ribs). n may also be the list of places u
		function S.slab(rows, n, exact)
			local us, list = type(n) == "table" and n or S.us(exact and n or many(n or 76, 28)), {}
			for j, r in rows do
				list[j] = {}
				for i, u in us do
					local x = raw(u, 0).X
					local d = type(r[1]) == "function" and r[1](x, u) or r[1]
					local p = S.rim(u, d)
					list[j][i] = V(p.X, type(r[2]) == "function" and r[2](p.X, u) or r[2], p.Z)
				end
			end
			return G.loft(list)
		end
		-- function(x) = half the width of the sole there, d inside of its outline (-1 = outside), then its first and last x. Before the bend, so the middle is z = 0
		function S.within(d)
			local P = {}
			for i = 0, 90 do local p = S.rim(i / 90, -d); local q = P[#P]; if p.Z >= -1e-4 and (not q or p.X > q.X + 1e-3) then table.insert(P, p) end end
			return function(x)
				if x < P[1].X or x > P[#P].X then return -1 end
				local a, b = 1, #P
				while b - a > 1 do local m = (a + b) // 2; if P[m].X <= x then a = m else b = m end end
				return lerp(P[a].Z, P[b].Z, (x - P[a].X) / (P[b].X - P[a].X))
			end, P[1].X, P[#P].X
		end
		-- a flat bottom in strips from side to side, so that it follows the lifted toe. high = function(x), t = thickness, upwards
		function S.plate(d, high, t, n)
			local half, a, b = S.within(d)
			local rows = {}
			for i = 0, n do
				local x = (a + b) / 2 - cos(lerp(0.1, pi - 0.1, i / n)) * (b - a) / 2
				local z, y = half(x), high(x)
				rows[i + 1] = { V(x, y, z), V(x, y, -z), V(x, y + t, -z), V(x, y + t, z) }
			end
			return G.join(G.loft(rows))
		end
		-- a flat drawing (word) laid on the side of the sole. l0 = its middle, way along the outline, y = height of its middle, d = how far out
		function S.onSole(m, l0, y, d)
			local r = { v = {}, f = m.f }
			for i, p in m.v do local u = S.uAt(l0 + p.X); local q = S.rim(u, num(d, u) + p.Z); r.v[i] = V(q.X, y + p.Y, q.Z) end
			return r
		end
		function S.vAt(u, y) -- how far up a line u is the height y
			local a, b = 0, 1
			for _ = 1, 16 do local m = (a + b) / 2; if raw(u, m).Y < y then a = m else b = m end end
			return (a + b) / 2
		end
		-- a tooth of the sole between l0 and l1 (way along the outline). out, deep = how far out and in, top, low = heights: function(x), slim = how much narrower it gets towards the ground
		function S.tooth(l0, l1, out, deep, top, low, slim)
			local rows = {}
			for i, h in { top, low } do
				local a, b, row = l0 + (i - 1) * slim, l1 - (i - 1) * slim, {}
				for k = 0, 2 do local u = S.uAt(lerp(a, b, k / 2)); local p = S.rim(u, num(out, u) - (i - 1) * slim * 0.5); table.insert(row, V(p.X, h(p.X), p.Z)) end
				for k = 2, 0, -1 do local u = S.uAt(lerp(a, b, k / 2)); local p = S.rim(u, -deep + (i - 1) * slim * 0.5); table.insert(row, V(p.X, h(p.X), p.Z)) end
				rows[i] = row
			end
			return G.join(G.loft(rows))
		end
		-- a piece of the sole edge from u0 to u1. prof = closed outline { { how far out, height }, ... }, counter-clockwise seen from the end
		function S.piece(u0, u1, prof, n)
			local l0, l1 = S.lenAt(u0), S.lenAt(u1)
			if l1 < l0 then l1 += S.round() end
			n = many(n or max(1, floor((l1 - l0) / 0.8)), 1)
			local rows = {}
			for i = 0, n do
				local u, row_ = S.uAt(lerp(l0, l1, i / n)), {}
				local x = raw(u, 0).X
				for k, r in prof do local p = S.rim(u, type(r[1]) == "function" and r[1](x, u) or r[1]); row_[k] = V(p.X, type(r[2]) == "function" and r[2](p.X, u) or r[2], p.Z) end
				table.insert(rows, row_)
			end
			return G.loft(rows)
		end

		---- the body itself and its dark inside
		local function inward(u) -- from the upper edge towards the inside, lying flat
			local e = 4e-3
			local t = raw(u + e, 1) - raw(u - e, 1)
			t = V(t.Z, 0, -t.X)
			return t.Magnitude > 1e-6 and t.Unit or -Vector3.xAxis
		end
		S.inward = inward
		-- points along the side of the sole: d = how far out, high = function(x)
		function S.belt(d, high, n, u0, u1)
			local P, N, l0 = {}, {}, S.lenAt(u0 or 0)
			local l1 = u1 and S.lenAt(u1) or l0 + S.round()
			if l1 < l0 then l1 += S.round() end
			for i = 0, n do local u = S.uAt(lerp(l0, l1, i / n)); local p, q = S.rim(u, num(d, raw(u, 0).X)); P[i + 1], N[i + 1] = V(p.X, num(high, p.X), p.Z), q end
			return P, N
		end
		--[[ a flap along the middle line (tongue): list = { { px, py, half width, how far its edges hang back }, ... } from the bottom up, t = thickness ]]
		function S.flap(list, t, n)
			local P, rows = {}, {}
			for i, q in list do local x, y = o.px(q[1], q[2]); P[i] = V(x, y, 0) end
			n = many(n or 10, 4)
			for i, p in P do
				local d = ((P[i + 1] or p) - (P[i - 1] or p)).Unit
				local up, row = V(-d.Y, d.X, 0), {}
				local w, sag = list[i][3], list[i][4]
				for k = 0, n do local a = 2 * k / n - 1; table.insert(row, p + up * (-sag * a * a) + V(0, 0, w * a)) end
				for k = n, 0, -1 do local a = 2 * k / n - 1; table.insert(row, p + up * (-sag * a * a - t) + V(0, 0, w * a * 0.97)) end
				rows[i] = row
			end
			return G.join(G.loft(rows))
		end
		-- small round plates on the surface: list = { { u, v }, ... }. n = corners, hole = share of the middle that is open
		function S.dots(list, r, out, high, n)
			local t = {}
			for i, q in list do
				local p, z = S.at(q[1], q[2], out), normal(q[1], q[2])
				local x = (abs(z.Y) > 0.98 and Vector3.xAxis or yAxis:Cross(z)).Unit
				t[i] = G.move(G.extrude(G.poly(n or 6, r), high), CFrame.fromMatrix(p, x, z:Cross(x).Unit, z))
			end
			return glue(t)
		end
		function S.rings(list, r, hole, out, high, n) -- eyelets
			local t = {}
			local ring = G.move(G.lathe({ { hole, 0 }, { r, 0 }, { r * 0.92, high }, { hole + (r - hole) * 0.3, high } }, { n = n or 14, closed = true }), rx(90))
			for i, q in list do
				local p, z = S.at(q[1], q[2], out), normal(q[1], q[2])
				local x = (abs(z.Y) > 0.98 and Vector3.xAxis or yAxis:Cross(z)).Unit
				t[i] = G.move(ring, CFrame.fromMatrix(p, x, z:Cross(x).Unit, z))
			end
			return glue(t)
		end
		function S.both(list) local t = {}; for _, q in list do table.insert(t, { q[1], q[2] }); table.insert(t, { -q[1], q[2] }) end return t end -- the same places on the inner side too
		--[[ one lace: from the hole over the leather to the edge, across the tongue and down on the other side. hole, rim = photo pixels. arch = how high it bends over the tongue
			cross = how far (photo pixels) the other end sits further up or down the shoe ]]
		function S.lace(hole, edge_, q)
			local P, N = {}, {}
			local u0, v0 = S.uv(hole[1], hole[2])
			local u1 = along(EDGE.rim, edge_[1], edge_[2])
			local function put(p, n) table.insert(P, p); table.insert(N, n) end
			local function side(z) for i = 0, 3 do local k = z > 0 and i / 3 or 1 - i / 3; local u, v = lerp(u0, u1, k), lerp(v0, 1, k); local h = k == 0 and (q.dive or -0.1) or q.out; local p, n = S.at(u, v, h), normal(u, v); put(V(p.X, p.Y, p.Z * z), V(n.X, n.Y, n.Z * z)) end end
			side(1)
			local p, n = P[#P], N[#N]
			local up = q.up and q.up.Unit or V(n.X, n.Y, 0).Unit
			for i = 1, 5 do local k = 1 - i / 3; put(V(p.X, p.Y, p.Z * k) + up * (q.arch * (1 - k * k)), (up + V(0, 0, n.Z * k)).Unit) end
			side(-1)
			local m = band(P, N, q.w, q.t, { n = 8, sq = q.sq or 3.5 })
			if q.points then return m, P, N end -- also gives back its middle line
			return m
		end
		--[[ one rope of crossed laces: comes out from under the edge on the inner side at from = { px, py }, crosses the tongue, runs over the edge of the outer side and into the hole at to = { px, py }.
			from = nil: it starts in the same hole on the inner side (a straight bar). arch = how high it bends over the tongue. Gives back its points; mirror them for the other rope ]]
		function S.tie(from, to, arch, lift)
			local P, N = {}, {}
			local function put(q) table.insert(P, q[1]); table.insert(N, q[2]) end
			local u0, v0 = S.uv(to[1], to[2])
			local u1 = along(EDGE.rim, to[1], to[2])
			local up = V(normal(u1, 1).X, normal(u1, 1).Y, 0).Unit
			local function over(z) -- hole, over the leather, edge
				local t = {}
				for i, q in { { 0, -0.1 }, { 0.12, lift * 0.9 }, { 0.55, lift }, { 0.95, lift * 1.05 } } do
					local u, v = lerp(u0, u1, q[1]), lerp(v0, 1, q[1])
					local p, n = S.at(u, v, q[2]), normal(u, v)
					t[i] = { V(p.X, p.Y, p.Z * z), V(n.X, n.Y, n.Z * z) }
				end
				return t
			end
			local b = over(1)
			local e, a = b[4], nil
			if from then
				local uf = along(EDGE.rim, from[1], from[2])
				local p = raw(uf, 1)
				local d = V(normal(uf, 1).X, normal(uf, 1).Y, 0).Unit
				put({ V(p.X, p.Y, -p.Z - 0.5) - d * 0.3, d })
				a = { V(p.X, p.Y, -p.Z + 0.12) - d * 0.12, d }
			else
				local t = over(-1)
				for i = 1, 3 do put(t[i]) end
				a = t[4]
			end
			for i = 0, 6 do local k = i / 6; put({ a[1]:Lerp(e[1], k) + up * (arch * sin(pi * k)), (a[2]:Lerp(e[2], k) + up * sin(pi * k)).Unit }) end
			for i = 3, 1, -1 do put(b[i]) end
			return P, N
		end
		function S.body(q) -- thick = thickness of the upper edge, deep = height of the floor inside
			q = q or {}
			local us, rings = S.us(many(q.n or 80, 34)), {}
			for _, v in many(2) == 2 and { 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.79, 0.87, 0.93, 0.97, 1 } or { 0, 0.2, 0.4, 0.6, 0.78, 0.91, 1 } do
				local ring = {}
				for i, u in us do ring[i] = raw(u, v) end
				table.insert(rings, ring)
			end
			local a, b = {}, {}
			for i, u in us do
				local p = raw(u, 1)
				a[i] = p + inward(u) * min(q.thick or 0.5, abs(p.Z) * 0.8 + (abs((u % 2) - 1) < 0.2 and 1 or 0))
				b[i] = V(a[i].X, min(a[i].Y - 0.3, q.deep or 4), a[i].Z)
			end
			table.insert(rings, a); table.insert(rings, b)
			return G.loft(rings)
		end
		function S.lining(u0, q) -- the hole for the foot. u0 = front corner of the collar, front = x of its front wall, inset = distance to the edge, floor = height of the bottom, dip = how far the front edge hangs down
			local m, out, top, bot, low = many(q.n or 34, 16), {}, {}, {}, {}
			local n, pts = 8, {}
			for i = 0, m do local u = lerp(u0, 2 - u0, i / m); local p = raw(u, 1) + inward(u) * (q.inset or 0.4); table.insert(pts, p + V(0, q.lift or -0.1, 0)) end
			local a, z = pts[#pts], pts[1]
			for i = 1, n - 1 do local k = i / n; table.insert(pts, V(lerp(a.X, q.front or a.X, 1 - (2 * k - 1) ^ 4), lerp(a.Y, z.Y, k) - (q.dip or 0.5) * (1 - (2 * k - 1) ^ 4), lerp(a.Z, z.Z, k))) end
			local mid = Vector3.zero
			for _, p in pts do mid += p / #pts end
			for i, p in pts do
				local to = V(mid.X - p.X, 0, mid.Z - p.Z)
				out[i] = V(p.X, q.floor - 0.3, p.Z)
				top[i] = p
				bot[i] = p + to.Unit * 0.25
				low[i] = V(lerp(p.X, mid.X, 0.16), q.floor, lerp(p.Z, mid.Z, 0.16))
			end
			return G.loft({ out, top, bot, low })
		end
		return S
	end

	-- a moving piece whose parts are drawn in the space of the whole shoe
	local function moving(s, name, joint, idle)
		local l, back = s:limb(name, joint, idle), joint:Inverse()
		return function(shape, draw, col, mat, o) o = o or {}; o.at = back * (o.at or CF()); return l:mesh(shape, draw, col, mat, o) end, l, back
	end
	local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

	------------------------------------------------------------------------------------------------
	-- SKY HOOPSTER 1: the red, white and black basketball high-top of 1985
	Items.add("skyhoopster1", { name = "Sky Hoopster 1", family = "Sneakers", level = "Common", yaw = 28 }, function(s)
		local INK, DARKRED, THREAD = c(26, 27, 33), c(84, 14, 21), c(84, 14, 23)
		-- shade, plain color, light. mix(list, 0..1) goes from one to the next
		local RED, WHITE, CREAM = { c(108, 22, 30), c(147, 36, 44), c(172, 54, 60) }, { c(196, 186, 156), c(230, 221, 192), c(238, 232, 210) }, { c(164, 147, 110), c(198, 184, 150), c(212, 200, 170) }
		local GOLD = { c(96, 58, 14), c(188, 128, 34), c(250, 214, 112) }
		local function mix(t, k) k = floor(clamp(k, 0, 1) * 16 + 0.5) / 16; return k < 0.5 and t[1]:Lerp(t[2], k * 2) or t[2]:Lerp(t[3], k * 2 - 1) end
		local K = 27 / 1188
		local S = shoe({
			px = function(x, y) return (x - 596) * K, (725 - y) * K end, pc = 0.27,
			base = { { 5, 596 }, { 25, 602 }, { 50, 610 }, { 100, 622 }, { 150, 631 }, { 200, 636 }, { 300, 642 }, { 400, 641 }, { 475, 636 }, { 545, 629 }, { 600, 621 }, { 700, 614 }, { 850, 617 }, { 950, 618 }, { 1050, 608 }, { 1100, 600 }, { 1150, 588 }, { 1185, 578 } },
			heel = { { 1176, 590 }, { 1176, 550 }, { 1175, 490 }, { 1170, 430 }, { 1160, 350 }, { 1151, 300 }, { 1145, 240 }, { 1139, 200 }, { 1134, 170 }, { 1128, 146 } },
			bend = { { 0, -2.2 }, { 10, -1.2 }, { 25, -0.3 }, { 45, 0.8 }, { 60, 1 }, { 80, 0.3 }, { 100, 0 } },
			rows = {
				{ 0, 14, 0, 112, 517, 0, 2.1, 0 }, { 0.03, 24, 3.4, 125, 516, 0, 2.1, 0 }, { 0.06, 48, 7, 145, 514, 0, 2.1, 0 }, { 0.1, 87, 10.3, 172, 509, 0, 2.15, 0 }, { 0.15, 145, 13, 205, 505, 0, 2.2, 0 },
				{ 0.2, 210, 14.8, 240, 503, 0, 2.25, 0 }, { 0.26, 293, 16, 285, 495, 0, 2.3, 0 }, { 0.32, 370, 16.3, 325, 478, 0, 2.35, 0 }, { 0.345, 405, 16.1, 338, 471, 1.6, 2.4, 0 }, { 0.38, 448, 15.8, 365, 448, 3.6, 2.4, 0 },
				{ 0.44, 525, 14.7, 430, 413, 4.4, 2.5, 0, 0, 0.3 }, { 0.5, 602, 13.6, 505, 378, 4.8, 2.55, 0.05, 0, 0.6 }, { 0.56, 679, 12.6, 580, 336, 5.1, 2.6, 0.12, 0, 1 }, { 0.6, 730, 12.2, 632, 290, 5.4, 2.6, 0.2, 0, 1.5 },
				{ 0.64, 780, 11.9, 690, 287, 6.1, 2.6, 0.4, 0, 2.2 }, { 0.67, 819, 11.75, 716, 268, 6.9, 2.6, 0.55, 0, 2.8 }, { 0.7, 858, 11.7, 709, 215, 7.8, 2.6, 0.75, 0, 3.3 }, { 0.73, 896, 11.7, 715, 163, 8.6, 2.6, 0.9, 0, 3.6 },
				{ 0.76, 935, 11.7, 731, 104, 9.4, 2.6, 1, 0, 3.7 }, { 0.79, 973, 11.6, 768, 63, 10.3, 2.6, 1, 0, 3.6 }, { 0.82, 1010, 11.3, 820, 66, 11.4, 2.6, 1, 0, 3.4 }, { 0.85, 1047, 10.8, 880, 93, 12.9, 2.6, 1, 0.1, 3.1 },
				{ 0.88, 1083, 9.8, 945, 110, 13.5, 2.6, 1, 0.25, 2.8 }, { 0.91, 1116, 8.2, 1010, 127, 12.8, 2.6, 1, 0.5, 2.4 }, { 0.94, 1146, 5.9, 1064, 138, 10.5, 2.6, 1, 0.75, 1.9 }, { 0.965, 1164, 3.6, 1100, 143, 7.2, 2.6, 1, 0.9, 1.2 },
				{ 0.985, 1173, 1.6, 1121, 145, 3.4, 2.6, 1, 0.98, 0.5 }, { 1, 1176, 0, 1128, 146, 0, 2.6, 1, 1, 0 },
			},
		})
		local W, X, Y = S.W, S.X, S.Y
		local ROOM = { V(-13.2, 0, -4.8), V(13.2, 16, 4.8) }

		-- sole: cream slab with a stitched line, below it red rubber, cut into blocks from the ball to the heel
		local top, line = S.base, S.over({ { 0, 640 }, { 25, 655 }, { 50, 667 }, { 100, 680 }, { 150, 689 }, { 200, 696 }, { 250, 701 }, { 310, 704 }, { 600, 703 }, { 800, 706 }, { 900, 708 }, { 1000, 706 }, { 1050, 702 }, { 1100, 694 }, { 1150, 682 }, { 1190, 672 } })
		local ground = S.over({ { 0, 650 }, { 10, 662 }, { 25, 674 }, { 50, 685 }, { 100, 698 }, { 150, 706 }, { 200, 713 }, { 250, 719 }, { 300, 723 }, { 340, 725 }, { 1030, 725 }, { 1080, 719 }, { 1120, 711 }, { 1150, 704 }, { 1190, 690 } })
		local groove = S.over({ { 0, 616 }, { 50, 635 }, { 100, 647 }, { 175, 657 }, { 250, 663 }, { 325, 667 }, { 400, 667 }, { 475, 662 }, { 550, 653 }, { 600, 645 }, { 650, 642 }, { 750, 638 }, { 850, 641 }, { 900, 644 }, { 975, 642 }, { 1050, 635 }, { 1100, 625 }, { 1150, 615 }, { 1190, 603 } })
		local function over(f, d) return function(x) return f(x) + d end end
		studded(s, "hoop.cream", function() -- the slab, a little yellow and worn at its lower edge
			return W(S.slab({ { 0.1, line }, { 0.42, line }, { 0.5, over(line, 0.12) }, { 0.52, function(x) return lerp(line(x), groove(x), 0.5) end }, { 0.5, over(groove, -0.08) }, { 0.2, over(groove, -0.08) } }))
		end, ALL, "Stud", { bump = 0.75, room = ROOM, paint = function(p) return mix(CREAM, 0.24 + 0.4 * clamp((p.Y - line(p.X)) / 0.6, 0, 1) + 0.06 * sin(p.X * 0.9)) end })
		s:mesh("hoop.lip", function() -- the smooth upper lip and the stitched groove below it
			local m = W(S.slab({ { 0.2, over(groove, -0.09) }, { 0.38, over(groove, -0.09) }, { 0.38, over(groove, 0.06) }, { 0.54, over(groove, 0.08) }, { 0.56, function(x) return lerp(groove(x), top(x), 0.6) end }, { 0.5, over(top, -0.06) }, { 0.38, over(top, 0.02) }, { -0.5, over(top, 0.02) } }))
			local P, N = S.belt(0.415, groove, 90)
			return tint({
				{ m, function(p) return p.Y < groove(p.X) + 0.065 and c(118, 102, 72) or mix(CREAM, 0.4) end },
				{ W(marks(P, N, { len = 0.8, gap = 0.2, w = 0.1 })), c(178, 160, 120) },
			}, 50)
		end, ALL, "Smooth")
		s:mesh("hoop.under", function()
			local function deep(x) return ground(x) + 0.34 end
			return W(glue({ S.plate(0.5, function(x) return ground(x) + 0.24 end, 0.2, 30), S.slab({ { -0.6, deep }, { -0.35, function(x) return ground(x) + 0.12 end }, { 0.12, function(x) return ground(x) + 0.12 end }, { 0.12, function(x) return line(x) + 0.05 end }, { -0.6, function(x) return line(x) + 0.05 end } }) }))
		end, DARKRED, "Smooth")
		local function tread() -- under the shoe: rings around a turning point for the ball of the foot, bricks for the heel, our bolt between them
			local half, a, b = S.within(0.95)
			local px, stop, list = a + 7.3, 1.1, {}
			local function put(x, z, y) return V(x, ground(x) + (y or 0), z) end
			local function ok(t, r) local x = px + cos(t) * r; return x < stop and abs(sin(t) * r) < half(x) end
			local function row(t, r) local p, q = V(cos(t), 0, sin(t)) * (r - 0.18), V(cos(t), 0, sin(t)) * (r + 0.18); return { put(px + p.X, p.Z), put(px + q.X, q.Z), put(px + q.X, q.Z, 0.3), put(px + p.X, p.Z, 0.3) } end
			for i = 1, 11 do
				local r = 1.02 + i * 0.6
				local n = floor(2 * pi * r / 0.7)
				local rows, closed = {}, true
				for k = 0, n do if not ok(pi / 2 + 2 * pi * k / n, r) then closed = false end end
				if closed then
					for k = 0, n - 1 do table.insert(rows, row(pi / 2 + 2 * pi * k / n, r)) end
					table.insert(list, G.loft(rows, { closed = true }))
				else
					local function edge(t, q) for _ = 1, 10 do local m = (t + q) / 2; if ok(m, r) then t = m else q = m end end return t end -- t inside, q outside
					for k = 1, n + 1 do
						local t, q = pi / 2 + 2 * pi * (k - 1) / n, pi / 2 + 2 * pi * k / n
						local on, next_ = ok(t, r), k <= n and ok(q, r)
						if on then table.insert(rows, row(t, r)) end
						if on and not next_ then
							table.insert(rows, row(edge(t, q), r))
							if #rows > 2 and (rows[1][1] - rows[#rows][1]).Magnitude > 1.2 then table.insert(list, G.loft(rows)) end -- no crumbs
							rows = {}
						elseif next_ and not on then table.insert(rows, row(edge(q, t), r)) end
					end
				end
			end
			table.insert(list, G.move(G.extrude(G.circle(1.05, 24), 0.3, { up = true }), CF(px, ground(px), 0)))
			table.insert(list, G.move(G.extrude({ { 0.62, -1.5 }, { -0.55, 0.22 }, { 0.02, 0.22 }, { -0.42, 1.5 }, { 0.75, -0.24 }, { 0.18, -0.24 } }, 0.3, { up = true }), CF(2.35, 0, 0)))
			for i = 0, 6 do for k = -1.5, 1.5 do
				local x, z = 4.35 + i * 1.12, k * 1.04
				if abs(z) + 0.42 < min(half(x - 0.45), half(x + 0.45)) then table.insert(list, G.move(G.cube(0.9, 0.3, 0.84), CF(x, ground(x) + 0.15, z))) end
			end end
			return G.join(table.unpack(list))
		end
		s:mesh("hoop.rubber", function()
			local u0 = S.edge("foot", { 318, 640 }, 1)(0)
			local prof = { { -0.7, ground }, { 0.36, ground }, { 0.46, function(x) return line(x) + 0.03 end }, { -0.7, function(x) return line(x) + 0.03 end } }
			local list = { S.piece(2 - u0, u0, prof, 16) }
			local a, l = S.lenAt(u0), S.round() - 2 * S.lenAt(u0)
			local n = many(42)
			for i = 1, n do table.insert(list, S.piece(S.uAt(a + l * (i - 0.86) / n), S.uAt(a + l * (i - 0.04) / n), prof, 1)) end
			table.insert(list, tread())
			return W(G.join(table.unpack(list)))
		end, c(120, 30, 34), "Smooth")

		--[[ the leather: white body, red pieces, black cloth on the ankle. One drawing with several colors, so the studs run on over all of them
			toe frame, front piece, lace frame with its wavy edge, heel, strap around the ankle ]]
		local eyes = S.edge("rim", { 490, 386 }, { 832, 74 })
		local FRAME = { { 80, 520, "toe" }, { 100, 528 }, { 125, 535 }, { 150, 540 }, { 175, 543 }, { 225, 545 }, { 275, 547 }, { 303, 549 }, { 315, 556 }, { 326, 568 }, { 340, 575 }, { 353, 572 }, { 361, 561 }, { 362, 546 }, { 357, 530 }, { 345, 512 } }
		local STRAP = { { 711, 218, "rim" }, { 725, 231 }, { 750, 245 }, { 800, 270 }, { 850, 296 }, { 875, 310 }, { 900, 327 }, { 915, 341 }, { 927, 356 }, { 937, 371 }, { 952, 372 }, { 975, 371 }, { 1000, 367 }, { 1050, 355 }, { 1100, 340 }, { 1135, 324 }, { 1152, 313, "heel" } }
		local function foot(p) return 0.24 * clamp(1 - (p.Y - S.base(p.X)) / 1.3, 0, 1) end -- shade above the sole
		studded(s, "hoop.leather", function()
			local toe = S.patch(S.edge("foot", 0, { 432, 638 }), S.line(FRAME), { around = "toe", nu = 52, nv = 5, out = 0.24 })
			local heel = S.patch(S.line({ { 873, 618, "foot" }, { 880, 592 }, { 890, 565 }, { 900, 540 }, { 910, 515 }, { 920, 492 }, { 930, 478 }, { 945, 468 }, { 960, 462 }, { 1000, 450 }, { 1050, 428 }, { 1100, 402 }, { 1145, 378 }, { 1162, 368, "heel" } }), S.edge("foot", { 874, 618 }, 1), { around = "heel", nu = 48, nv = 5, out = 0.26 })
			local front = S.patch(S.line({ { 322, 480, "rim" }, { 321, 494 }, { 328, 507 }, { 345, 518 }, { 358, 527 }, { 375, 540 }, { 388, 555 }, { 400, 572 }, { 412, 595 }, { 422, 617 }, { 432, 638, "foot" } }), S.line({ { 490, 386, "rim" }, { 497, 400 }, { 496, 415 }, { 493, 432 }, { 490, 455 }, { 489, 480 }, { 491, 505 }, { 496, 530 }, { 504, 555 }, { 516, 580 }, { 530, 603 }, { 545, 627, "foot" } }), { both = true, nu = 20, nv = 7, out = 0.4, deep = 0.45, over = 0.22 })
			local eyestay = S.patch(eyes, S.line({ { 488, 450 }, { 510, 444 }, { 530, 437 }, { 555, 427 }, { 575, 413 }, { 600, 396 }, { 625, 378 }, { 650, 364 }, { 675, 354 }, { 700, 351 }, { 720, 349 }, { 740, 344 }, { 757, 333 }, { 768, 318 }, { 772, 300 }, { 772, 270 }, { 773, 250 }, { 777, 215 }, { 784, 180 }, { 793, 150 }, { 803, 125 }, { 815, 102 }, { 832, 74, "rim" } }), { both = true, nu = 36, nv = 4, out = 0.3, deep = 0.45, over = 0.16 })
			local cloth = S.patch(S.line({ { 762, 318 }, { 800, 336 }, { 850, 356 }, { 900, 372 }, { 950, 382 } }), S.line({ { 762, 225 }, { 800, 245 }, { 850, 270 }, { 900, 300 }, { 955, 345 } }), { both = true, nu = 10, nv = 5, out = 0.07 })
			local strap = S.patch(S.line(STRAP), S.line({ { 745, 86, "rim" }, { 775, 95 }, { 800, 107 }, { 825, 119 }, { 850, 130 }, { 900, 150 }, { 950, 170 }, { 1000, 188 }, { 1050, 203 }, { 1100, 212 }, { 1141, 217, "heel" } }), { around = "heel", nu = 60, nv = 6, out = 0.42, deep = 0.5, over = 0.14 })
			return tint({
				{ W(S.body({ thick = 0.34, deep = 4.4 })), function(p) return mix(WHITE, 0.52 - foot(p) + 0.05 * sin(p.X * 0.7 + p.Y * 0.5)) end },
				{ W(toe), function(p, _, t) return mix(RED, 0.34 + 0.36 * sin(pi * clamp(t * 1.1, 0, 1)) - 0.6 * foot(p)) end },
				{ W(heel), function(p, _, t) return mix(RED, 0.56 - 0.12 * t - foot(p)) end },
				{ W(front), function(p) return mix(RED, 0.5 - foot(p)) end },
				{ W(eyestay), function(p) return mix(RED, 0.46 + 0.05 * sin(p.X)) end },
				{ W(cloth), INK },
				{ W(strap), function(_, _, t) return mix(RED, 0.4 + 0.24 * sin(pi * t)) end },
			})
		end, ALL, "Stud", { bump = 0.75, room = ROOM })
		s:mesh("hoop.toebox", function() -- the smooth white top of the toe with its air holes
			local list, m = {}, S.patch(S.line(FRAME), S.edge("rim", 0, { 334, 473 }), { both = true, nu = 26, nv = 5, out = 0.07, deep = 0.1 })
			for _, q in { { 113, 519 }, { 146, 525 }, { 182, 527 }, { 219, 526 }, { 260, 525 }, { 302, 526 }, { 134, 516 }, { 168, 516 }, { 200, 516 }, { 231, 513 }, { 262, 512 }, { 296, 514 }, { 164, 511.5 }, { 193, 508 }, { 218, 506.5 }, { 249, 504 }, { 285, 501 } } do local u, v = S.uv(q[1], q[2]); table.insert(list, { u, v }) end
			return tint({ { W(m), function(_, _, t) return mix(WHITE, 0.3 + 0.22 * t) end }, { W(S.dots(S.both(list), 0.13, 0.08, 0.06, 6)), c(76, 70, 62) } })
		end, ALL, "Smooth")
		local wild = s:check("seams", 0, 1)
		s:mesh(wild == 0 and "hoop.band" or "hoop.band.fake", function() -- the white band with two rows of stitches
			local a = S.line({ { 762, 350 }, { 800, 365 }, { 850, 386 }, { 900, 398 }, { 950, 402 }, { 1000, 397 }, { 1050, 385 }, { 1100, 368 }, { 1156, 346, "heel" } })
			local b = S.line({ { 764, 310 }, { 800, 325 }, { 825, 338 }, { 850, 349 }, { 875, 357 }, { 900, 362 }, { 940, 364 }, { 1000, 358 }, { 1050, 346 }, { 1100, 331 }, { 1152, 304, "heel" } })
			local list = { { W(S.patch(a, b, { around = "heel", nu = 40, nv = 2, out = 0.16 })), mix(WHITE, 0.42) } }
			for _, q in { { { 774, 325 }, { 800, 336 }, { 830, 350 }, { 868, 363 }, { 900, 371 }, { 950, 377 }, { 985, 375 }, { 1010, 371 }, { 1040, 364 }, { 1075, 355 }, { 1110, 343 }, { 1154, 323, "heel" } }, { { 774, 339 }, { 800, 350 }, { 835, 364 }, { 868, 377 }, { 900, 386 }, { 950, 391 }, { 985, 389 }, { 1025, 380 }, { 1070, 369 }, { 1110, 356 }, { 1155, 336, "heel" } } } do
				local P, N = S.run(S.line(q), 0.16, 60, "heel")
				-- crooked: every stitch jumps up or down, both rows the same way, so they stay on the band
				table.insert(list, { W(dashes(P, N, { len = 0.26, gap = 0.22, w = 0.1, h = 0.05, wob = wild == 1 and function(k) return (k % 2 * 2 - 1) * (0.1 + (k * 7 % 5) * 0.012) end or nil })), c(136, 122, 102) })
			end
			return tint(list)
		end, ALL, "Smooth")
		-- padded black collar
		studded(s, s:check("color", true, false) and "hoop.collar" or "hoop.collar.fake", function()
			local a = S.line({ { 806, 106 }, { 850, 137 }, { 900, 157 }, { 950, 177 }, { 1000, 195 }, { 1050, 210 }, { 1100, 219 }, { 1140, 224, "heel" } })
			return W(S.patch(a, S.edge("rim", { 832, 74 }, 1), { around = "heel", nu = 40, nv = 6, out = function(_, t) return 0.1 + 0.36 * sqrt(max(0, 1 - (1.7 * t - 0.75) ^ 2)) end, deep = 0.3 }))
		end, s:check("color", INK, c(30, 66, 176)), "Stud", { bump = 0.75, room = ROOM })
		s:mesh("hoop.roll", function()
			local u0 = S.edge("rim", { 775, 62 }, 1)(0)
			local P, R, n = {}, {}, many(40)
			for i = 0, n do local u = lerp(u0, 2 - u0, i / n); P[i + 1] = S.raw(u, 1) + S.inward(u) * 0.36 + V(0, lerp(-0.1, 0.14, min(1, 20 * min(i, n - i) / n)), 0); R[i + 1] = 0.52 * min(1, 0.8 + 5 * min(i, n - i) / n) end
			return W(G.tube(P, R, { n = 10 }))
		end, c(18, 18, 23), "Smooth")
		s:mesh("hoop.lining", function() return W(S.lining(S.edge("rim", { 800, 57 }, 1)(0), { floor = 5.4, front = X(792), inset = 0.42 })) end, c(20, 20, 25), "Smooth")

		-- side mark: a flat black bolt with its own stitches, its tail runs on around the heel. A soft shine runs over it from the front to the heel
		local st = { straight = true }
		local a1, b1 = S.line({ { 594, 522 }, { 763, 478 }, { 842, 442 } }, st), S.line({ { 564, 436 }, { 838, 394 } }, st)
		local a2, b2 = S.line({ { 760, 530 }, { 1052, 408 } }, st), S.line({ { 763, 478 }, { 842, 442 }, { 1052, 402 } }, st)
		local function piece(line, from, to) return function(q) return line(lerp(from, to, q)) end end
		for i = 1, 6 do
			local l = s:limb("Shine" .. i, nil, "glow 2.1 6 pulse " .. (1 - (i - 1) * 0.07) % 1)
			l:mesh("hoop.bolt" .. i, function()
				local list = {}
				if i <= 4 then table.insert(list, S.patch(piece(a1, (i - 1) / 4, i / 4), piece(b1, (i - 1) / 4, i / 4), { both = true, nu = 4, nv = 4, out = 0.24 })) end
				if i >= 4 then table.insert(list, S.patch(piece(a2, (i - 4) / 3, (i - 3) / 3), piece(b2, (i - 4) / 3, (i - 3) / 3), { both = true, nu = 6, nv = 3, out = 0.24 })) end
				return W(glue(list))
			end, INK, "Smooth")
		end
		s:mesh("hoop.boltline", function()
			local tail = S.patch(S.line({ { 902, 471 }, { 940, 470 }, { 960, 468 }, { 1000, 456 }, { 1050, 434 }, { 1100, 408 }, { 1162, 376, "heel" } }), S.line({ { 902, 431 }, { 950, 414 }, { 1000, 398 }, { 1050, 384 }, { 1100, 367 }, { 1156, 344, "heel" } }), { around = "heel", nu = 34, nv = 2, out = 0.12 })
			local function row(pts, n, w, h) -- a line around the bolt: its cut edge, or stitches when h is missing
				local P, N = S.run(S.line(pts, { straight = true, step = 14 }), h and function(q) return 0.12 + 0.09 * clamp(min(q - 0.03, 0.915 - q) * 60, 0, 1) end or 0.255, n)
				local m = h and band(P, N, w, h, { n = 4, sq = 6 }) or marks(P, N, { len = 0.26, gap = 0.16, w = w })
				return W(glue({ m, G.mirrorZ(m) }))
			end
			return tint({
				{ W(tail), INK },
				{ row({ { 938, 470 }, { 902, 471 }, { 760, 530 }, { 763, 478 }, { 594, 522 }, { 564, 436 }, { 838, 394 }, { 842, 442 }, { 902, 431 }, { 950, 414 }, { 1000, 398 } }, 60, 0.09, 0.09), c(86, 84, 84) },
				{ row({ { 958, 438 }, { 772, 515 }, { 775, 464 }, { 602, 509 }, { 577, 445 }, { 828, 406 }, { 832, 454 }, { 958, 429 } }, 60, 0.06), c(84, 86, 96) },
			})
		end, ALL, "Smooth")
		-- round badge on the ankle: dark disc, gold ring, gold bolt
		s:mesh("hoop.badge", function()
			local function on(m) return W(S.decal(m, 928, 244, 0.44)) end
			return tint({
				{ on(G.move(G.lathe({ { 0, 0 }, { 0.6, 0 }, { 1.2, 0 }, { 1.2, 0.1 }, { 0.6, 0.1 }, { 0, 0.1 } }, { n = 24 }), rx(90))), c(24, 24, 30) },
				{ on(G.move(G.lathe({ { 1.14, 0 }, { 1.45, 0 }, { 1.45, 0.17 }, { 1.36, 0.23 }, { 1.23, 0.23 }, { 1.14, 0.17 } }, { n = 26, closed = true }), rx(90))), function(p) return mix(GOLD, 0.5 + 0.34 * cos(2 * (math.atan2(p.Y - Y(244), p.X - X(928)) - 1.9))) end },
				{ on(G.move(G.extrude({ { 0.14, 0.92 }, { -0.56, -0.12 }, { -0.1, -0.12 }, { -0.26, -0.92 }, { 0.56, 0.2 }, { 0.1, 0.2 }, { 0.4, 0.92 } }, 0.14), CF(0, 0, 0.12))), function(p) return mix(GOLD, 0.5 + 0.28 * (p.Y - Y(244))) end },
			}, 30)
		end, ALL, "Gloss")

		-- small things: red tab at the back with two white seams, lace holes, smooth hems with double red stitches
		s:mesh("hoop.tab", function()
			local function at(py) local _, v = S.line({ { 1100, py }, { 1165, py, "heel" } })(1); return function(q) return lerp(0.9905, 1, q), v end end
			local list = {}
			for k, py in { 318, 330 } do local P, N = S.run(at(py), 0.53, 4, "heel"); list[k] = dashes(P, N, { len = 0.2, gap = 0.12, w = 0.09, h = 0.04 }) end
			return tint({ { W(S.patch(at(364), at(306), { around = "heel", nu = 6, nv = 3, out = 0.52, deep = 0.4 })), mix(RED, 0.36) }, { W(glue(list)), c(222, 216, 200) } })
		end, ALL, "Smooth")
		local holes = { { 763, 136, 0.42 }, { 744, 189, 0.42 }, { 655, 327, 0.3 }, { 572, 378, 0.3 }, { 487, 420, 0.4 }, { 402, 455, 0.4 } } -- the last number: how high the leather lies there
		s:mesh("hoop.eyelets", function()
			local rings, dark = {}, {}
			local ring, hole = G.move(G.lathe({ { 0.2, -0.1 }, { 0.41, -0.1 }, { 0.3, 0.12 } }, { n = 12, closed = true }), rx(90)), { v = { V(0, 0, 0.03) }, f = {} }
			for k = 1, 8 do hole.v[k + 1] = V(cos(pi * k / 4) * 0.24, sin(pi * k / 4) * 0.24, 0.03); hole.f[k] = { 1, k + 1, k % 8 + 2 } end
			for _, q in holes do
				local u, v = S.uv(q[1], q[2])
				local p, z = S.at(u, v, q[3]), S.normal(u, v)
				local x = yAxis:Cross(z).Unit
				local at = CFrame.fromMatrix(p, x, z:Cross(x).Unit, z)
				local m, d = G.move(ring, at), G.move(hole, at)
				table.insert(rings, m); table.insert(rings, G.mirrorZ(m)); table.insert(dark, d); table.insert(dark, G.mirrorZ(d))
			end
			local m, DARK, down = nil, c(20, 16, 18), V(0, -1, 0)
			m = tint({ { W(glue(rings)), c(112, 100, 90) }, { W(glue(dark)), DARK } })
			for i, col in m.c do if col == DARK then m.n[i] = { down, down, down } end end -- no light falls into a hole
			return m
		end, ALL, "Smooth")
		s:mesh("hoop.hems", function()
			local hems, seams = {}, {}
			local function brim(a, b, d) -- a line d units below the upper edge
				local edge = S.edge("rim", a, b)
				return function(q) local u = edge(q); return u, 1 - 0.1 * d / (S.raw(u, 1) - S.raw(u, 0.9)).Magnitude end
			end
			local function slim(line, out, n) -- a narrow hem with one row
				local P, N = S.run(line, out, n)
				local M = {}
				for i, p in P do M[i] = p + N[i] * 0.075 end
				local m, t = band(P, N, 0.38, 0.14, { n = 4, sq = 6 }), marks(M, N, { len = 0.24, gap = 0.17, w = 0.075 })
				table.insert(hems, m); table.insert(hems, G.mirrorZ(m)); table.insert(seams, t); table.insert(seams, G.mirrorZ(t))
			end
			slim(brim({ 491, 385 }, { 826, 69 }, 0.06), 0.3, 32) -- along the opening for the laces
			slim(brim({ 712, 226 }, { 742, 90 }, 0.07), 0.42, 8) -- front edge of the strap
			slim(S.line({ { 797, 124 }, { 786, 155 }, { 774, 190 }, { 763, 228 } }), 0.42, 6) -- behind its two holes
			local function row(pts, out, around, n)
				local P, N = S.run(S.line(pts), out, n, around)
				local m, A, B, M = band(P, N, 0.66, 0.15, { n = 4, sq = 6 }), {}, {}, {}
				for i, p in P do
					local side = ((P[i + 1] or p) - (P[i - 1] or p)):Cross(N[i]).Unit
					A[i], B[i], M[i] = p + side * 0.14 + N[i] * 0.08, p - side * 0.14 + N[i] * 0.08, N[i]
				end
				local o = { len = 0.26, gap = 0.17, w = 0.075 }
				local t = glue({ marks(A, M, o), marks(B, M, o) })
				table.insert(hems, m); table.insert(seams, t)
				if not around then table.insert(hems, G.mirrorZ(m)); table.insert(seams, G.mirrorZ(t)) end
			end
			row({ { 74, 527, "toe" }, { 100, 537 }, { 125, 544 }, { 150, 549 }, { 175, 552 }, { 225, 554 }, { 275, 556 }, { 300, 558 }, { 312, 566 }, { 325, 578 }, { 340, 585 }, { 357, 581 }, { 370, 565 }, { 370, 547 }, { 365, 531 }, { 354, 515 } }, 0.24, "toe", 42)
			row({ { 886, 607 }, { 892, 592 }, { 902, 565 }, { 912, 540 }, { 922, 516 }, { 933, 497 }, { 943, 485 }, { 965, 475 }, { 1005, 462 }, { 1050, 441 }, { 1100, 415 }, { 1163, 381, "heel" } }, 0.26, "heel", 26)
			row({ { 336, 500 }, { 352, 510 }, { 380, 529 }, { 396, 550 }, { 408, 570 }, { 420, 594 }, { 431, 618 } }, 0.4, nil, 14)
			row({ { 483, 441 }, { 481, 455 }, { 480, 482 }, { 482, 506 }, { 488, 532 }, { 496, 557 }, { 508, 582 }, { 524, 607 } }, 0.4, nil, 12)
			row({ { 500, 437 }, { 530, 427 }, { 555, 417 }, { 575, 402 }, { 600, 385 }, { 625, 367 }, { 650, 353 }, { 675, 343 }, { 720, 338 }, { 745, 329 }, { 760, 308 }, { 763, 270 } }, 0.3, nil, 26)
			row({ { 733, 226 }, { 760, 239 }, { 805, 262 }, { 855, 287 }, { 880, 301 }, { 907, 319 }, { 923, 334 }, { 940, 358 }, { 975, 359 }, { 1000, 355 }, { 1050, 343 }, { 1100, 328 }, { 1151, 300, "heel" } }, 0.42, "heel", 34)
			row({ { 760, 99 }, { 800, 118 }, { 850, 141 }, { 900, 161 }, { 950, 181 }, { 1000, 199 }, { 1050, 214 }, { 1100, 223 }, { 1142, 228, "heel" } }, 0.42, "heel", 24)
			return tint({ { W(glue(hems)), function(p) return mix(RED, 0.34 - 0.5 * foot(p)) end }, { W(glue(seams)), THREAD } })
		end, ALL, "Smooth")

		-- tongue with the red name tag. It nods a little
		local joint = CF(X(640), Y(330), 0)
		local tongue, tl, back = moving(s, "Tongue", joint, "turn z 2.4 5")
		local TP = {}
		for i, q in { { 336, 482 }, { 380, 453 }, { 435, 421 }, { 505, 372 }, { 578, 316 }, { 630, 264 }, { 662, 212 }, { 686, 162 }, { 711, 118 }, { 740, 80 }, { 773, 46 }, { 806, 22 }, { 838, 13 }, { 862, 24 } } do TP[i] = V(X(q[1]), Y(q[2]), 0) end
		local TN = {}
		for i, p in TP do local t = ((TP[i + 1] or p) - (TP[i - 1] or p)).Unit; TN[i] = V(-t.Y, t.X, 0) end
		local TW, TT, TC = { 1.8, 2.1, 2.3, 2.5, 2.75, 2.95, 3.3, 3.8, 4.3, 4.7, 5, 4.9, 4.4, 3.4 }, { 0.4, 0.55, 0.65, 0.8, 0.9, 0.95, 0.95, 0.95, 0.95, 1, 1.05, 1.1, 1, 0.5 }, { 0.2, 0.3, 0.5, 0.75, 0.9, 1, 1, 0.8, 0.4, 0.08, 0.04, 0.06, 0.15, 0.2 } -- width, thickness, bend
		tongue("hoop.tongue", function() return W(band(TP, TN, TW, TT, { n = 16, sq = 2.7, crown = TC })) end, c(228, 226, 220), "Stud", { bump = 0.75 })
		local a, b = TP[10] + TN[10] * 0.5, TP[12] + TN[12] * 0.55
		local mid, dir = a:Lerp(b, 0.5) + TN[11] * 0.05, (b - a).Unit
		local tag = CFrame.fromMatrix(mid + V(0, 0, S.bent(mid).Z), Vector3.zAxis, dir)
		tl:mesh("hoop.tag", function()
			local lines = {}
			for i = 1, 5 do lines[i] = marks({ V(1.45, 1.2 - i * 0.4, -1.31), V(-1.45 + (i * 7 % 3) * 0.3, 1.2 - i * 0.4, -1.31) }, { V(0, 0, -1), V(0, 0, -1) }, { len = 0.36, gap = 0.12, w = 0.11 }) end
			return tint({ { G.extrude(G.roundRect(4.3, 2.3, 0.22, 3), 0.3, { bevel = 0.06 }), mix(RED, 0.42) }, { G.move(G.cube(3.5, 2.5, 0.34), CF(0, 0, -1.13)), mix(RED, 0.4) }, { glue(lines), c(222, 208, 200) } }) -- the back carries the small print
		end, ALL, "Smooth", { at = back * tag })
		tongue("hoop.seam", function() -- the quilted seam across the tongue
			local function at(i, x, h) -- place on the front of the tongue: i along it, x across it
				local a, k = floor(i), i % 1
				local function val(t) return lerp(t[a], t[a + 1], k) end
				local n = TN[a]:Lerp(TN[a + 1], k).Unit
				return TP[a]:Lerp(TP[a + 1], k) + V(0, 0, x * val(TW) / 2) + n * ((1 - abs(x) ^ 2.7) ^ (1 / 2.7) * val(TT) / 2 - val(TC) * x * x + h), n
			end
			local function across(i, h) local P, N = {}, {}; for k = -5, 5 do P[k + 6], N[k + 6] = at(i, k / 5 * 0.93, h) end; return P, N end
			local P, N = across(8.55, -0.01)
			local list = { { W(band(P, N, 0.52, 0.16, { n = 4, sq = 6 })), c(216, 214, 206) } }
			for _, d in { -0.055, 0.055 } do local A, M = across(8.55 + d, 0.085); table.insert(list, { W(marks(A, M, { len = 0.24, gap = 0.15, w = 0.07 })), c(150, 148, 146) }) end
			return tint(list)
		end, ALL, "Smooth")
		tl:text(back * tag * CF(0, 0.52, 0.2), 3, 0.82, "SKY", { color = C.white, stroke = false, pad = 0, font = HEAVY })
		tl:text(back * tag * CF(0, -0.42, 0.2), 3.6, 0.84, s:check("label", "HOOPSTER", "HOOPSTERR"), { color = C.white, stroke = false, pad = 0, font = HEAVY })

		-- laces: four black bars, two loose ends that swing
		local LACES = { { { 402, 455 }, { 392, 427 }, 0.4 }, { { 487, 420 }, { 474, 392 }, 0.6 }, { { 572, 378 }, { 556, 350 }, 0.75 }, { { 655, 327 }, { 640, 291 }, 0.9 } }
		local bars = s:check("count", 4, 3)
		local LACE, RIB = c(22, 22, 27), c(46, 46, 54)
		local function weave(P, N, w, t) -- fine ribs across a lace
			local m, l, next_ = { v = {}, f = {} }, 0, 0.1
			for i = 1, #P - 1 do
				local d = P[i + 1] - P[i]
				while next_ < l + d.Magnitude do
					local k = (next_ - l) / d.Magnitude
					local n = N[i]:Lerp(N[i + 1], k).Unit
					local e, a = d.Unit * 0.035, d:Cross(n).Unit * num(w, i) / 2
					local p, j = P[i]:Lerp(P[i + 1], k) + n * (num(t, i) / 2 + 0.012), #m.v
					for _, q in { p - a - e, p + a - e, p + a + e, p - a + e } do table.insert(m.v, q) end
					table.insert(m.f, { j + 1, j + 2, j + 3 }); table.insert(m.f, { j + 1, j + 3, j + 4 })
					next_ += many(100) < 100 and 0.5 or 0.17
				end
				l += d.Magnitude
			end
			return m
		end
		s:mesh(bars == 4 and "hoop.laces" or "hoop.laces.fake", function()
			local list, ribs = {}, {}
			for i = 1, bars do
				local m, P, N = S.lace(LACES[i][1], LACES[i][2], { out = 0.47, arch = LACES[i][3], w = 0.95, t = 0.28, sq = 6, points = true, up = i == 4 and V(-0.62, 0.78, 0) or nil })
				list[i], ribs[i] = m, weave(P, N, 0.68, 0.27)
			end
			return tint({ { W(glue(list)), LACE }, { W(glue(ribs)), RIB } })
		end, ALL, "Smooth")
		for i, z in { 1, -1 } do
			local u, v = S.uv(655, 327)
			local p = S.bent(S.at(z > 0 and u or -u, v, 0.55))
			local fn = moving(s, "LaceEnd" .. i, CF(p), "turn z -5 " .. (z > 0 and "3 up 0" or "3.4 up 0.3"))
			fn("hoop.end" .. i, function()
				local P, N = {}, {}
				for k, q in { { 655, 327, 0.5 }, { 645, 340, 0.8 }, { 625, 357, 0.72 }, { 597, 378, 0.58 }, { 572, 404, 0.42 }, { 557, 437, 0.36 }, { 552, 466, 0.4 }, { 553, 492, 0.45 } } do local u1, v1 = S.uv(q[1], q[2]); u1 = z > 0 and u1 or -u1; P[k] = S.bent(S.at(u1, v1, q[3])); N[k] = S.normal(u1, v1); N[k] = V(N[k].X, N[k].Y, N[k].Z) end
				local tip = G.tube({ P[7]:Lerp(P[8], 0.55), P[8], P[8] + (P[8] - P[7]).Unit * 0.42 }, { 0.2, 0.22, 0.16 }, { n = 8 })
				local w = { 0.5, 0.56, 0.56, 0.54, 0.5, 0.46, 0.42, 0.34 }
				return tint({ { band(P, N, w, { 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.26, 0.3 }, { n = 8, sq = 5 }), LACE }, { weave(P, N, function(k) return w[k] * 0.68 end, 0.235), RIB }, { tip, c(172, 174, 182) } })
			end, ALL, "Smooth")
		end
	end)

	------------------------------------------------------------------------------------------------
	-- YETI 350: ice-blue sock shoe with see-through windows on a thick milky ribbed sole
	Items.add("yeti350", { name = "Yeti 350", family = "Sneakers", level = "Rare", yaw = 28 }, function(s)
		local ICE, BAND, WINDOW, KNIT, CREAM = c(168, 198, 219), c(118, 158, 190), c(100, 120, 142), c(132, 156, 178), c(228, 222, 204)
		local K = 27 / 1198
		local S = shoe({
			px = function(x, y) return (601 - x) * K, (610 - y) * K end, pc = 0.27,
			base = { { 1186, 480 }, { 1172, 482 }, { 1150, 487 }, { 1050, 500 }, { 950, 508 }, { 800, 511 }, { 650, 506 }, { 550, 497 }, { 450, 481 }, { 350, 462 }, { 250, 438 }, { 150, 420 }, { 59, 408 } },
			heel = { { 59, 412 }, { 60, 395 }, { 64, 370 }, { 72, 345 }, { 90, 300 }, { 112, 258 }, { 130, 222 }, { 139, 185 }, { 138, 150 }, { 135, 120 }, { 133, 97 } },
			bend = { { 0, -1.5 }, { 10, -1 }, { 18, 0.2 }, { 27, 1.1 }, { 35, 1.9 }, { 43, 2.3 }, { 50, 2.2 }, { 58, 1.4 }, { 67, 0.2 }, { 80, -1 }, { 100, -1 } },
			rows = {
				{ 0, 1182, 0, 1085, 381, 0, 2.2, 0 }, { 0.03, 1172, 3.6, 1074, 377, 0, 2.2, 0 }, { 0.06, 1148, 7, 1055, 369, 0, 2.2, 0 }, { 0.1, 1110, 10.3, 1020, 359, 0, 2.2, 0 }, { 0.15, 1054, 13.4, 975, 346, 0, 2.2, 0 },
				{ 0.2, 991, 15.4, 925, 332, 0, 2.2, 0 }, { 0.26, 911, 16.5, 860, 308, 0, 2.2, 0 }, { 0.32, 837, 16.4, 800, 281, 0, 2.2, 0 }, { 0.38, 761, 15.2, 742, 247, 0, 2.2, 0 }, { 0.44, 687, 13.8, 688, 201, 0, 2.2, 0 },
				{ 0.5, 613, 12.7, 635, 142, 0, 2.2, 0, 0, 0.3 }, { 0.55, 550, 12.2, 590, 82, 0, 2.2, 0.05, 0, 0.5 }, { 0.58, 513, 12, 562, 36, 0, 2.2, 0.1, 0, 0.6 }, { 0.6, 489, 12, 547, 6, 0, 2.2, 0.15, 0, 0.7 },
				{ 0.612, 474, 12, 543, 5, 2.2, 2.2, 0.18, 0, 0.7 }, { 0.625, 459, 12.05, 535, 11, 4, 2.2, 0.2, 0, 0.8 }, { 0.64, 441, 12.1, 520, 29, 5.8, 2.2, 0.25, 0, 0.8 }, { 0.66, 416, 12.2, 492, 68, 7.8, 2.3, 0.35, 0, 0.9 },
				{ 0.68, 391, 12.35, 464, 109, 9.2, 2.3, 0.45, 0, 0.9 }, { 0.7, 366, 12.5, 437, 152, 10.2, 2.4, 0.55, 0, 0.9 }, { 0.72, 341, 12.6, 412, 189, 10.9, 2.4, 0.65, 0, 0.9 }, { 0.74, 316, 12.6, 384, 211, 11.3, 2.5, 0.75, 0, 0.9 },
				{ 0.76, 291, 12.6, 355, 221, 11.5, 2.5, 0.82, 0, 0.9 }, { 0.79, 255, 12.5, 310, 226, 11.4, 2.5, 0.9, 0, 0.9 }, { 0.82, 219, 12.2, 268, 216, 10.7, 2.5, 0.95, 0, 0.8 }, { 0.85, 183, 11.5, 232, 193, 9.6, 2.5, 1, 0.1, 0.7 },
				{ 0.88, 149, 10.3, 203, 154, 8.3, 2.5, 1, 0.25, 0.6 }, { 0.905, 122, 8.8, 184, 118, 7.3, 2.5, 1, 0.45, 0.5 }, { 0.925, 102, 7.3, 168, 99, 6.7, 2.5, 1, 0.6, 0.4 }, { 0.945, 84, 5.5, 152, 93, 6.1, 2.5, 1, 0.75, 0.2 },
				{ 0.965, 70.5, 3.7, 141, 94, 4.8, 2.5, 1, 0.88, 0.1 }, { 0.985, 62, 1.7, 135, 96, 2.4, 2.5, 1, 0.97, 0 }, { 1, 59, 0, 133, 97, 0, 2.5, 1, 1, 0 },
			},
		})
		local W, X, Y = S.W, S.X, S.Y
		local TIP = 0.6
		local ROOM = { V(-13.4, 0, -5.6), V(13.4, 13.7, 5.6) }

		-- the sole: a fat ribbed cushion that swells out at the heel, with a lip that climbs up the toe
		local ground = S.over({ { 2, 590 }, { 50, 592 }, { 100, 600 }, { 200, 608 }, { 300, 610 }, { 800, 610 }, { 900, 602 }, { 1000, 590 }, { 1100, 572 }, { 1150, 556 }, { 1198, 538 } })
		local swell = G.curve({ { 0, 0.4 }, { 0.03, 0.5 }, { 0.06, 0.62 }, { 0.1, 0.75 }, { 0.2, 0.85 }, { 0.3, 0.85 }, { 0.4, 0.72 }, { 0.5, 0.62 }, { 0.6, 0.62 }, { 0.7, 0.72 }, { 0.8, 0.85 }, { 0.9, 1 }, { 0.95, 1.13 }, { 1, 1.26 } })
		local shape = G.curve({ { 0, 0.1 }, { 0.07, 0.6 }, { 0.16, 0.86 }, { 0.26, 0.97 }, { 0.4, 1 }, { 0.5, 0.95 }, { 0.72, 0.77 }, { 0.86, 0.51 }, { 1, 0.2 } })
		local function toe(u) return abs((u + 1) % 2 - 1) end
		local function top(u) local k = clamp((0.1 - toe(u)) / 0.05, 0, 1); return lerp(S.base(S.raw(u, 0).X), Y(441), k * k * (3 - 2 * k)) end
		local function ribs(u) return clamp((toe(u) - 0.13) / 0.05, 0, 1) end -- the cap at the toe is smooth
		local RIBS = many(64)
		local fresh = s:check("color", true, false)
		s:mesh(fresh and "yeti.sole" or "yeti.sole.fake", function() -- milky rubber: a cold tone where it meets the cloth, warm at the ground, a thin shadow between the ribs
			local A, B, D = fresh and c(206, 217, 206) or c(200, 180, 130), fresh and c(226, 218, 186) or c(208, 174, 108), fresh and c(184, 183, 163) or c(150, 122, 72)
			local around, us, l = {}, {}, S.round()
			for i = 0, RIBS - 1 do for _, k in { 0, 0.075, 0.34, 0.66, 0.925 } do table.insert(us, S.uAt(l * (i + k) / RIBS)); table.insert(around, 0.16 * (abs(sin(pi * k)) ^ 0.5 - 0.72)) end end
			local wave = {}
			for i, u in us do wave[u] = ribs(u) * around[i] end
			local rows = { { -1.7, function(x) return ground(x) + 0.36 end }, { -0.8, function(x) return ground(x) + 0.36 end }, { -0.5, ground } }
			for _, t in { 0, 0.07, 0.17, 0.3, 0.45, 0.62, 0.78, 0.91, 1 } do
				local k = min(1, (1 - t) * 5 + 0.15)
				table.insert(rows, { function(_, u) return swell(toe(u)) * shape(t) + k * wave[u] end, function(x, u) return lerp(ground(x), top(u), t) end })
			end
			table.insert(rows, { -0.6, function(_, u) return top(u) - 0.02 end })
			local m, n = W(S.slab(rows, us)), #us
			local function groove(i) local row, k = (i - 1) // (2 * n), (i - 1) % (2 * n) // 2; return row >= 2 and row <= 10 and k % 5 % 4 == 0 and ribs(us[k + 1]) > 0.5 end
			local plate = W(S.plate(0.55, function(x) return ground(x) + 0.08 end, 0.2, 40))
			return tint({
				{ pick(m, function(i) return not groove(i) end), function(p) local g, e = ground(p.X), S.base(p.X); return B:Lerp(A, clamp((p.Y - g) / (e - g) * 1.5 - 0.5, 0, 1)) end },
				{ pick(m, groove), D }, { plate, B },
			}, 50)
		end, ALL, "Smooth")
		s:mesh("yeti.under", function() -- the windows in the bottom
			local list = { G.move(G.extrude({ { 8.4, 1.2 }, { 1.9, 1.05 }, { 1.7, 0 }, { 7.9, -1.9 }, { 8.4, -1.4 } }, 0.3, { up = true }), CF(0, 0, 0)) }
			for i = 0, 8 do for j = -2, 2 do if not ((i == 0 or i == 8) and abs(j) == 2) then
				local x = lerp(-1.6, -10.4, i / 8)
				table.insert(list, G.move(G.cube(0.5, 0.4, 0.86), CF(x, ground(x) + 0.2, j * 1.24 + (i % 2) * 0.12)))
			end end end
			return W(glue(list))
		end, c(150, 184, 204), "Smooth")

		-- everything above the sole breathes a little
		local up = s:limb("Upper", CF(0, 0, 0), "slide y 0.1 4")
		studded(up, "yeti.body", function() return W(S.body({ thick = 0.34, deep = 3.4, n = 112 })) end, ICE, "Stud", { bump = 0.75, room = ROOM })
		up:mesh("yeti.edge", function() -- soft line where the cloth meets the sole
			local P, r = {}, {}
			local n = many(90)
			for i = 1, n do local u = S.uAt(S.round() * (i - 1) / n); local p = S.rim(u, 0.1); P[i], r[i] = V(p.X, top(u) + 0.02, p.Z), lerp(0.13, 0.3, clamp((0.14 - toe(u)) / 0.05, 0, 1)) end
			local Q, N = {}, {}
			for i = 0, 12 do Q[i + 1], N[i + 1] = S.at(1, 0.06 + 0.88 * i / 12, 0.02), S.normal(1, 0.06 + 0.88 * i / 12) end
			return W(glue({ G.tube(P, r, { n = 6, closed = true }), band(Q, N, 0.22, 0.14, { n = 6 }) }))
		end, c(178, 204, 204), "Smooth")
		up:mesh("yeti.piping", function() -- the soft cream edge. It starts at the heel, so its joint is hidden there
			local US = many(2) == 2 and { 0.612, 0.618, 0.625, 0.632, 0.64, 0.65, 0.66, 0.67, 0.68, 0.69, 0.7, 0.71, 0.72, 0.73, 0.74, 0.75, 0.76, 0.775, 0.79, 0.805, 0.82, 0.835, 0.85, 0.865, 0.88, 0.892, 0.905, 0.915, 0.925, 0.935, 0.945, 0.955, 0.965, 0.975, 0.985 } or { 0.612, 0.625, 0.64, 0.66, 0.68, 0.7, 0.72, 0.74, 0.76, 0.79, 0.82, 0.85, 0.88, 0.905, 0.925, 0.945, 0.965, 0.985 }
			local function at(u) return S.raw(u, 1) + S.inward(u) * 0.12 + V(0, 0.05, 0) end
			local P = { at(1) }
			for i = #US, 1, -1 do table.insert(P, at(US[i])) end
			for i = 1, #US do local p = at(US[i]); table.insert(P, V(p.X, p.Y, -p.Z)) end
			return W(G.tube(P, 0.33, { n = 9, closed = true }))
		end, CREAM, "Smooth")
		up:mesh("yeti.lining", function() return W(S.lining(TIP + 0.004, { floor = 3.6, inset = 0.36, n = 44, lift = -0.05, dip = 0 })) end, c(204, 200, 184), "Smooth")
		up:mesh("yeti.pads", function() -- soft upright rolls inside the heel
			local list = {}
			for i = -2, 2 do
				local u = 1 + i * 0.024
				local p, w = S.raw(u, 1), S.inward(u)
				local P, N = {}, {}
				for k, q in { { 0.4, -0.05 }, { 0.56, -0.35 }, { 0.64, -0.9 }, { 0.7, -2.4 }, { 0.78, -4.6 } } do P[k] = p + w * q[1] + V(0, q[2], 0); N[k] = w end
				list[i + 3] = band(P, N, { 0.5, 0.74, 0.8, 0.8, 0.8 }, { 0.12, 0.36, 0.46, 0.5, 0.5 }, { n = 8, sq = 2.4 })
			end
			return W(glue(list))
		end, c(216, 212, 194), "Smooth")
		up:mesh("yeti.insole", function() return W(G.move(G.scale(G.extrude(G.circle(1, 28), 0.2, { up = true }), 4.7, 1, 2.7), CF(5.9, 4.7, 0))) end, c(156, 172, 184), "Smooth")

		-- the wide band on the outer side with our name and the snowflake
		up:mesh("yeti.band", function()
			local a = S.line({ { 150, 360 }, { 640, 360 } }, { straight = true, step = 30 })
			local b = S.line({ { 190, 277 }, { 628, 277 } }, { straight = true, step = 30 })
			return W(S.patch(a, b, { nu = 44, nv = 5, out = 0.1, deep = 0.2 }))
		end, BAND, "Smooth")
		local label = s:check("label", "YETI 350", "YETI 530")
		up:mesh(label == "YETI 350" and "yeti.name" or "yeti.name.fake", function() return W(S.decal(word(label, 1.08, 0.2, 0.12, 0.14, 0.94), 465, 319, 0.1)) end, c(40, 54, 84), "Smooth")
		local arms = s:check("count", 6, 5)
		up:mesh(arms == 6 and "yeti.flake" or "yeti.flake.fake", function()
			local list = {}
			for i = 1, arms do
				local a = rad(90 + 360 * (i - 1) / arms)
				local function at(r, d) return { cos(a) * r - sin(a) * d, sin(a) * r + cos(a) * d } end
				table.insert(list, bar({ { 0, 0 }, at(1.3, 0) }, 0.27, 0, 0.16 + i * 0.002))
				table.insert(list, bar({ at(1.12, 0.42), at(0.7, 0), at(1.12, -0.42) }, 0.19, 0, 0.14))
			end
			return W(S.decal(glue(list), 246, 318, 0.1))
		end, c(238, 242, 244), "Smooth")

		-- see-through windows, they shimmer from the toe to the heel. Outer side: around the band, inner side: all of them
		local WIN = {
			{ -- toe
				{ { 962, 392 }, { 985, 398 }, { 1010, 414 }, { 1034, 432 }, { 1024, 447 }, { 1000, 446 }, { 978, 430 } }, { { 1052, 430 }, { 1064, 432 }, { 1072, 444 }, { 1062, 449 }, { 1052, 440 } }, { { 1085, 430 }, { 1102, 436 }, { 1117, 447 }, { 1106, 453 }, { 1092, 443 } },
				{ { 1125, 431 }, { 1142, 438 }, { 1154, 447 }, { 1142, 450 }, { 1130, 441 } }, { { 996, 372 }, { 1018, 377 }, { 1040, 393 }, { 1052, 410 }, { 1040, 417 }, { 1018, 405 }, { 1002, 390 } }, { { 1056, 394 }, { 1082, 401 }, { 1112, 414 }, { 1108, 421 }, { 1078, 413 } },
				{ { 1128, 412 }, { 1146, 416 }, { 1160, 425 }, { 1146, 427 } }, { { 936, 395 }, { 946, 404 }, { 950, 428 }, { 958, 450 }, { 940, 456 }, { 918, 453 }, { 917, 436 }, { 925, 410 } }, { { 938, 350 }, { 953, 355 }, { 964, 371 }, { 954, 377 }, { 943, 366 } },
			}, {
				{ { 862, 388 }, { 884, 386 }, { 899, 393 }, { 899, 425 }, { 894, 452 }, { 884, 464 }, { 872, 450 }, { 862, 420 } }, { { 830, 403 }, { 846, 416 }, { 849, 440 }, { 840, 464 }, { 820, 474 }, { 803, 465 }, { 800, 443 }, { 810, 414 } },
				{ { 868, 340 }, { 882, 343 }, { 902, 358 }, { 900, 367 }, { 884, 358 } }, { { 780, 397 }, { 789, 410 }, { 783, 436 }, { 770, 460 }, { 750, 474 }, { 740, 466 }, { 746, 440 }, { 762, 412 } }, { { 818, 364 }, { 816, 346 }, { 825, 334 }, { 834, 342 }, { 832, 360 } },
			}, {
				{ { 728, 364 }, { 727, 392 }, { 716, 420 }, { 700, 446 }, { 690, 440 }, { 692, 414 }, { 706, 382 } }, { { 672, 432 }, { 676, 447 }, { 668, 463 }, { 657, 466 }, { 654, 452 } }, { { 678, 342 }, { 678, 372 }, { 664, 406 }, { 640, 444 }, { 616, 467 }, { 605, 452 }, { 607, 412 }, { 630, 368 } },
				{ { 722, 299 }, { 728, 308 }, { 723, 330 }, { 711, 347 }, { 702, 340 }, { 708, 316 } }, { { 738, 352 }, { 736, 336 }, { 746, 320 }, { 755, 325 }, { 752, 344 } }, { { 632, 254 }, { 631, 276 }, { 620, 299 }, { 608, 303 }, { 604, 288 }, { 616, 264 } },
				{ { 660, 270 }, { 659, 296 }, { 646, 317 }, { 635, 312 }, { 638, 288 } }, { { 682, 192 }, { 679, 212 }, { 664, 226 }, { 644, 222 }, { 638, 208 }, { 656, 194 } },
			}, {
				{ { 326, 371 }, { 390, 371 }, { 460, 371 }, { 450, 386 }, { 428, 407 }, { 402, 428 }, { 370, 443 }, { 331, 449 }, { 325, 420 } }, { { 507, 371 }, { 502, 398 }, { 484, 422 }, { 462, 444 }, { 437, 448 }, { 430, 434 }, { 448, 408 }, { 482, 380 } },
				{ { 602, 371 }, { 592, 396 }, { 574, 424 }, { 552, 449 }, { 531, 452 }, { 525, 432 }, { 530, 398 }, { 548, 372 } }, { { 500, 427 }, { 508, 441 }, { 500, 461 }, { 489, 467 }, { 486, 450 } }, { { 582, 446 }, { 589, 457 }, { 578, 469 }, { 565, 465 }, { 567, 452 } },
				{ { 446, 232 }, { 444, 251 }, { 430, 266 }, { 415, 268 }, { 414, 254 }, { 428, 238 } }, { { 540, 206 }, { 541, 228 }, { 524, 252 }, { 500, 267 }, { 482, 266 }, { 484, 250 }, { 510, 226 } }, { { 574, 213 }, { 573, 234 }, { 560, 250 }, { 549, 246 }, { 554, 226 } }, { { 507, 168 }, { 502, 186 }, { 488, 195 }, { 481, 187 }, { 492, 172 } },
			},
		}
		local function knit(q) -- fine threads across a window: thin cloth with a dark inside
			local m, x0, x1 = { v = {}, f = {} }, 1e9, -1e9
			if many(2) < 2 then return m end
			for _, p in q do x0, x1 = min(x0, p[1]), max(x1, p[1]) end
			local n = floor((x1 - x0 - 10) / 13)
			for k = 1, n do
				local x, lo, hi = lerp(x0, x1, k / (n + 1)), 1e9, -1e9
				for i, a in q do
					local b = q[i % #q + 1]
					if (a[1] - x) * (b[1] - x) <= 0 and a[1] ~= b[1] then local y = lerp(a[2], b[2], (x - a[1]) / (b[1] - a[1])); lo, hi = min(lo, y), max(hi, y) end
				end
				if hi - lo > 20 then
					local first = #m.v
					for i = 0, 3 do
						local u, v = S.uv(x + (i % 2) * 3 - 1.5, lerp(lo + 4, hi - 4, i / 3))
						local a, b = S.uv(x + 3, lerp(lo + 4, hi - 4, i / 3))
						local d = (S.at(a, b, 0) - S.at(u, v, 0)).Unit * 0.045
						table.insert(m.v, S.at(u, v, 0.08) - d); table.insert(m.v, S.at(u, v, 0.08) + d)
						if i > 0 then local g = first + i * 2; table.insert(m.f, { g - 1, g, g + 2 }); table.insert(m.f, { g - 1, g + 2, g + 1 }) end
					end
				end
			end
			for _, t in m.f do local a, b, d = m.v[t[1]], m.v[t[2]], m.v[t[3]]; if (b - a):Cross(d - a).Z < 0 then t[2], t[3] = t[3], t[2] end end
			return m
		end
		for i, list in WIN do
			local l = up:limb("Shine" .. i, nil, "glow 0.82 4 sine " .. (i - 1) * 0.12)
			l:mesh("yeti.window" .. i, function()
				local t, k = {}, {}
				local function hole(q, inner) local m, l = S.blob(q, 0.045), knit(q); if not inner then table.insert(t, m); table.insert(k, l) end; table.insert(t, G.mirrorZ(m)); table.insert(k, G.mirrorZ(l)) end
				for _, q in list do hole(q) end
				if i == 4 then for _, q in { { { 536, 268 }, { 528, 296 }, { 504, 322 }, { 476, 332 }, { 466, 318 }, { 484, 290 }, { 512, 268 } }, { { 466, 272 }, { 452, 292 }, { 426, 302 }, { 410, 296 }, { 424, 278 }, { 448, 268 } }, { { 578, 300 }, { 574, 320 }, { 552, 336 }, { 530, 332 }, { 526, 314 }, { 548, 300 } }, { { 356, 340 }, { 400, 340 }, { 466, 344 }, { 464, 361 }, { 400, 361 }, { 334, 361 } } } do hole(q, true) end end
				return tint({ { W(glue(t)), WINDOW }, { W(glue(k)), KNIT } })
			end, ALL, "Smooth")
		end

		-- two seam lines down the middle of the toe
		local lines = s:check("seams", { 1.4, -1.4 }, { 0 })
		up:mesh(#lines == 2 and "yeti.seams" or "yeti.seams.fake", function()
			local list = {}
			for _, z in lines do
				local P, N = {}, {}
				for i, x in { 1168, 1150, 1125, 1100, 1060, 1020, 970, 920, 870, 830, 790, 750, 715, 680, 655, 630, 610, 590, 572, 556 } do
					local u, v = S.uvTop(x, abs(z))
					if z < 0 then u = -u end
					P[i], N[i] = S.at(u, v, 0.04), S.normal(u, v)
				end
				table.insert(list, band(P, N, 0.2, 0.16, { n = 6, sq = 2.4 }))
			end
			return W(glue(list))
		end, c(104, 132, 166), "Smooth")

		-- lace holes and round cream laces
		local HOLES = { { 810, 305 }, { 775, 358 }, { 700, 262 }, { 672, 322 }, { 615, 208 }, { 580, 275 }, { 545, 168 }, { 490, 222 } }
		up:mesh("yeti.holes", function()
			local list = {}
			for i, q in HOLES do local u, v = S.uv(q[1], q[2]); list[i] = { u, v } end
			return W(S.rings(S.both(list), 0.5, 0.17, 0.02, 0.1, 14))
		end, c(184, 212, 208), "Smooth")
		up:mesh("yeti.laces", function()
			local list, r = {}, 0.26
			table.insert(list, S.cord(HOLES[1], HOLES[1], 800, 281, r, 0.16))
			for _, q in { { 2, 3, 742, 247 }, { 4, 5, 684, 197 }, { 6, 7, 634, 141 } } do
				table.insert(list, S.cord(HOLES[q[1]], HOLES[q[2]], q[3], q[4], r, 0.08))
				table.insert(list, S.cord(HOLES[q[2]], HOLES[q[1]], q[3], q[4], r, 0.58))
			end
			for _, z in { 1, -1 } do -- the ends are tucked into the shoe
				local P = {}
				for i, q in { { 490, 222, -0.15 }, { 480, 222, 0.2 }, { 460, 216, 0.32 }, { 436, 206, 0.36 }, { 414, 195, 0.46 } } do local u, v = S.uv(q[1], q[2]); P[i] = S.at(u, v, q[3]) end
				local u = S.edge("rim", { 398, 200 }, 1)(0)
				local p, w = S.raw(u, 1), S.inward(u)
				table.insert(P, p + V(0, 0.62, 0) + w * 0.1); table.insert(P, p + V(0.15, 0.5, 0) + w * 0.6); table.insert(P, p + V(0.25, -0.2, 0) + w * 0.78); table.insert(P, p + V(0.3, -1.2, 0) + w * 0.72)
				local m = G.tube(P, r, { n = 8 })
				table.insert(list, z == 1 and m or G.mirrorZ(m))
			end
			return W(glue(list))
		end, c(232, 228, 214), "Smooth")

		-- pull loop at the heel with its two stitched patches
		up:mesh("yeti.patch", function() local m = S.decal(G.extrude({ { 0.07, 1.08 }, { -0.95, 0.63 }, { -0.05, -1.17 }, { 0.9, -0.5 } }, 0.12), 155, 283, 0.12); return W(glue({ m, G.mirrorZ(m) })) end, c(128, 133, 144), "Smooth")
		up:mesh("yeti.patchline", function()
			local P, N = S.run(S.line({ { 153, 246 }, { 187, 260 }, { 156, 323 }, { 124, 303 }, { 153, 246 } }, { straight = true }), 0.17, 40)
			local m = dashes(P, N, { len = 0.24, gap = 0.14, w = 0.09, h = 0.05 })
			return W(glue({ m, G.mirrorZ(m) }))
		end, c(226, 228, 232), "Smooth")
		local joint = CF(X(132), Y(272), 0)
		local loop = moving(up, "Loop", joint, "turn z 8 2.6")
		local LP, LN = {}, {}
		do
			local u, v = S.uv(140, 276)
			local zs = S.raw(u, v).Z
			local pts = { { 146, 280, zs + 0.1 }, { 128, 269, zs + 0.16 }, { 102, 253, zs * 0.98 }, { 76, 237, zs * 0.88 }, { 53, 223, zs * 0.62 }, { 40, 215, zs * 0.31 }, { 36, 213, 0 } }
			for i, q in pts do LP[i] = V(X(q[1]), Y(q[2]), q[3]) end
			for i = 6, 1, -1 do table.insert(LP, V(LP[i].X, LP[i].Y, -LP[i].Z)) end
			for i, p in LP do local t = ((LP[i + 1] or p) - (LP[i - 1] or p)).Unit; LN[i] = t:Cross(V(-0.515, 0.857, 0)).Unit end
		end
		loop("yeti.loop", function() return W(band(LP, LN, 2.05, 0.16, { n = 8, sq = 6 })) end, c(166, 170, 180), "Smooth")
		loop("yeti.loopline", function()
			local list = {}
			for _, d in { 0.76, -0.76 } do
				local P, N = {}, {}
				for i = 3, #LP - 2 do table.insert(P, LP[i] + LN[i] * 0.08 + V(-0.515, 0.857, 0) * d); table.insert(N, LN[i]) end
				table.insert(list, dashes(P, N, { len = 0.26, gap = 0.16, w = 0.09, h = 0.04 }))
			end
			return W(glue(list))
		end, c(222, 224, 230), "Smooth")
	end)
	------------------------------------------------------------------------------------------------
	-- TIMBERLOG: wheat work boot with a thick dark collar, six-sided brass lace rings, two-colored rope laces and a chunky lug sole
	Items.add("timberlog", { name = "Timberlog", family = "Sneakers", level = "Epic", yaw = 28 }, function(s)
		local TONGUE, EDGE, THREAD = c(162, 101, 52), c(102, 58, 31), c(214, 188, 160)
		-- shade, plain color, light. mix(list, 0..1) goes from one to the next
		local WHEAT = { c(132, 79, 37), c(180, 114, 58), c(208, 149, 88) } -- nubuck, a little cloudy like on the photo
		local COLLAR = { c(38, 29, 25), c(52, 40, 34), c(86, 70, 60) }
		local BRASS = { c(84, 56, 14), c(180, 134, 46), c(252, 222, 126) }
		local YELLOW, BROWN = c(214, 152, 34), c(112, 38, 36)
		local function mix(t, k) k = floor(clamp(k, 0, 1) * 16 + 0.5) / 16; return k < 0.5 and t[1]:Lerp(t[2], k * 2) or t[2]:Lerp(t[3], k * 2 - 1) end
		local function hump(x, w) return math.exp(-(x / w) ^ 2) end
		local K = 26 / 1193
		local S = shoe({
			px = function(x, y) return (598.5 - x) * K, (908 - y) * K end, pc = 0.26,
			base = { { 28, 727 }, { 135, 742 }, { 300, 752 }, { 450, 763 }, { 600, 791 }, { 750, 806 }, { 900, 793 }, { 1000, 774 }, { 1100, 741 }, { 1160, 710 } },
			heel = { { 28, 727 }, { 25, 700 }, { 25, 640 }, { 30, 580 }, { 36, 520 }, { 40, 450 }, { 43, 380 }, { 46, 300 }, { 49, 220 }, { 48, 180 }, { 45, 140 } },
			bend = { { 0, -1.2 }, { 10, -0.8 }, { 20, 0.3 }, { 30, 1 }, { 40, 1.4 }, { 50, 1.3 }, { 60, 0.7 }, { 70, 0 }, { 85, -0.5 }, { 100, -0.5 } },
			rows = {
				{ 0, 1160, 0, 1075, 600, 0, 2.15, 0 }, { 0.015, 1158, 2.4, 1072, 600, 0, 2.15, 0 }, { 0.03, 1151, 4.6, 1064, 600, 0, 2.2, 0 }, { 0.06, 1126, 8.4, 1042, 600, 0, 2.25, 0 }, { 0.1, 1083, 12, 1008, 600, 0, 2.3, 0 },
				{ 0.15, 1024, 14.9, 962, 600.5, 0, 2.35, 0 }, { 0.2, 962, 16.4, 910, 598, 0, 2.35, 0 }, { 0.26, 888, 17.1, 850, 589, 0, 2.3, 0 }, { 0.31, 826, 17, 800, 576, 0, 2.25, 0 }, { 0.35, 777, 16.5, 765, 568, 0, 2.2, 0 },
				{ 0.365, 758, 16.2, 752, 568, 1.8, 2.2, 0 }, { 0.38, 739, 15.9, 742, 573, 3.4, 2.2, 0.02 }, { 0.395, 720, 15.5, 737, 560, 4, 2.2, 0.05 }, { 0.41, 701, 15.2, 734, 540, 4.1, 2.2, 0.08 }, { 0.43, 676, 14.7, 724, 506, 4.1, 2.2, 0.14 },
				{ 0.46, 637, 13.9, 698, 463, 4.2, 2.2, 0.22 }, { 0.5, 586, 13.1, 655, 429, 4.4, 2.2, 0.32 }, { 0.54, 535, 12.5, 600, 385, 4.7, 2.3, 0.42 }, { 0.58, 484, 12.2, 541, 331, 5, 2.3, 0.54, 0, 0.2 }, { 0.61, 446, 12.2, 503, 278, 5.2, 2.4, 0.64, 0, 0.3 },
				{ 0.64, 408, 12.3, 486, 222, 5.4, 2.5, 0.74, 0, 0.3 }, { 0.66, 382, 12.4, 479, 178, 5.6, 2.5, 0.82, 0, 0.3 }, { 0.68, 357, 12.5, 471, 126, 5.9, 2.5, 0.9, 0, 0.3 }, { 0.695, 338, 12.6, 464, 84, 6.2, 2.5, 0.95, 0, 0.3 }, { 0.71, 318, 12.7, 444, 60, 6.9, 2.5, 0.98, 0, 0.3 },
				{ 0.725, 299, 12.9, 412, 54, 7.9, 2.5, 1, 0, 0.3 }, { 0.74, 280, 13, 378, 53, 8.8, 2.5, 1, 0, 0.3 }, { 0.752, 265, 13.1, 351, 71, 9.4, 2.5, 1, 0, 0.3 }, { 0.78, 229, 13.2, 298, 80, 10.4, 2.5, 1, 0, 0.3 }, { 0.8, 204, 13.2, 262, 86, 10.9, 2.5, 1, 0, 0.3 },
				{ 0.82, 178, 13.15, 226, 92, 11.1, 2.5, 1, 0, 0.3 }, { 0.84, 152, 12.9, 191, 98, 11, 2.5, 1, 0.03, 0.3 }, { 0.86, 126, 12.2, 158, 104, 10.6, 2.5, 1, 0.1, 0.3 }, { 0.88, 103, 11.2, 130, 110, 9.9, 2.5, 1, 0.24, 0.3 }, { 0.9, 81, 9.9, 104, 117, 8.8, 2.5, 1, 0.42, 0.25 },
				{ 0.92, 63, 8.3, 82, 124, 7.3, 2.5, 1, 0.6, 0.2 }, { 0.94, 47.7, 6.4, 65, 131, 5.6, 2.5, 1, 0.76, 0.1 }, { 0.96, 37, 4.4, 54, 136, 3.8, 2.5, 1, 0.89, 0.05 }, { 0.98, 30.2, 2.2, 47, 139, 1.9, 2.5, 1, 0.97, 0 }, { 1, 28, 0, 45, 140, 0, 2.5, 1, 1, 0 },
			},
		})
		local W, X, Y = S.W, S.X, S.Y
		local function toe(u) return abs((u + 1) % 2 - 1) end
		local ROOM = { V(-12.8, 0, -4.9), V(12.8, 20, 4.9) }
		local function photo(p) return 598.5 - p.X / K, 908 - p.Y / K end -- back to the pixel of the photo

		---- the sole: red-brown rubber with square teeth, a light strip, a notched line and a dark roll beside the leather
		local wide = G.curve({ { 0, 0.74 }, { 0.04, 0.7 }, { 0.1, 0.56 }, { 0.3, 0.5 }, { 0.7, 0.48 }, { 0.88, 0.5 }, { 1, 0.57 } })
		local gum = S.over({ { 2, 768 }, { 200, 784 }, { 400, 798 }, { 600, 830 }, { 775, 847 }, { 925, 832 }, { 1050, 800 }, { 1150, 762 }, { 1190, 738 } })
		local roof = S.over({ { 2, 818 }, { 388, 822 }, { 500, 840 }, { 600, 862 }, { 700, 873 }, { 800, 874 }, { 882, 867 }, { 935, 857 }, { 992, 844 }, { 1043, 830 }, { 1095, 813 }, { 1147, 794 }, { 1194, 772 } }) -- where the teeth begin
		local ground = S.over({ { 2, 899 }, { 40, 905 }, { 100, 908 }, { 388, 908 }, { 600, 901 }, { 700, 905 }, { 775, 908 }, { 900, 893 }, { 1000, 872 }, { 1100, 841 }, { 1194, 790 } })
		local function out(d) return function(_, u) return wide(toe(u)) + d end end
		local function edge(q) return function(x) return lerp(gum(x), S.base(x), q) end end -- a height inside the strip: 0 = its lower, 1 = its upper line
		local fresh = s:check("color", true, false)
		local GUM = fresh and c(116, 68, 52) or c(34, 32, 34)
		s:mesh(fresh and "timber.welt" or "timber.welt.fake", function()
			local ROLL, STRIP, LOW = c(100, 66, 28), c(150, 106, 60), fresh and c(134, 86, 56) or c(106, 80, 52)
			local m = W(S.slab({ { -1.2, edge(-0.05) }, { out(0.02), edge(0) }, { out(0.07), edge(0.12) }, { out(0.07), edge(0.36) }, { out(0.01), edge(0.58) }, { 0.38, edge(0.67) }, { 0.32, edge(0.68) }, { 0.32, edge(0.88) }, { 0.22, edge(1.04) }, { -0.35, edge(1.14) } }, 78))
			-- the notched line: small light and dark pieces in turn
			local n, notch, us = many(230, 90), { v = {}, f = {}, st = {} }, nil
			us = S.us(n)
			for i, u in us do for _, q in { { 0.46, 0.63 }, { 0.32, 0.72 } } do local p = S.rim(u, q[1]); table.insert(notch.v, V(p.X, edge(q[2])(p.X) + 0.02, p.Z)) end end
			for i = 1, n do local a, b = i * 2 - 1, (i % n) * 2 + 1; for _, t in { { a, b, b + 1 }, { a, b + 1, a + 1 } } do table.insert(notch.f, t); table.insert(notch.st, { i % 2, 0 }) end end
			return tint({
				{ m, function(p) local q = (p.Y - gum(p.X)) / (S.base(p.X) - gum(p.X)); return q > 0.67 and ROLL or q < 0.1 and LOW or q < 0.32 and STRIP:Lerp(LOW, 0.5) or STRIP end },
				{ W(notch), function(_, k) return k == 0 and c(182, 138, 84) or c(120, 82, 42) end },
			}, 50)
		end, ALL, "Smooth")
		local u388 = S.uv(388, 700)
		s:mesh("timber.sole", function()
			return W(S.slab({ { -2.8, function(x) return roof(x) + 0.25 end }, { -1.5, roof }, { out(0), roof }, { out(0.03), function(x) return lerp(roof(x), gum(x), 0.5) end }, { out(0), gum }, { -0.8, function(x) return gum(x) + 0.03 end } }, 84))
		end, GUM, "Smooth", { crease = 50 })
		studded(s, "timber.block", function() -- the heel block
			local rows, n = {}, many(40, 18)
			for i = 1, 2 do
				local row = {}
				for k = 0, n do local u = lerp(u388, 2 - u388, k / n); local p = S.rim(u, wide(toe(u)) + 0.05); row[k + 1] = V((k == 0 or k == n) and X(388) or p.X, i == 1 and gum(p.X) - 0.03 or Y(877), p.Z) end
				rows[i] = row
			end
			return W(G.join(G.loft(rows)))
		end, fresh and c(124, 74, 58) or GUM, "Stud", { crease = 50, bump = 0.75, room = ROOM, most = 16 })
		s:mesh("timber.teeth", function()
			local list, GAP = {}, 0.16
			local function row(a, b, n, deep, top) -- n teeth from a to b
				for i = 1, n do table.insert(list, S.tooth(lerp(a, b, (i - 1) / n) + GAP / 2, lerp(a, b, i / n) - GAP / 2, function(u) return wide(toe(u)) - 0.02 end, deep, top, ground, 0.1)) end
			end
			local u640 = S.uv(640, 720)
			local r = S.round()
			row(r - S.lenAt(u640), r + S.lenAt(u640), 23, 2.6, function(x) return roof(x) + 0.1 end) -- front, around the toe
			row(S.lenAt(u388), S.lenAt(2 - u388), 13, 2.5, function() return Y(877) + 0.1 end) -- heel
			for _, q in { { 1010, 2.6 }, { 1010, -2.6 }, { 935, 5.4 }, { 935, 0 }, { 935, -5.4 }, { 860, 3 }, { 860, -3 }, { 785, 5.6 }, { 785, 0 }, { 785, -5.6 }, { 710, 2.8 }, { 710, -2.8 }, { 270, 0 }, { 200, 0 } } do -- six-sided studs in the middle
				local x = X(q[1])
				local h = q[1] < 400 and Y(877) or roof(x) + 0.2
				table.insert(list, G.move(G.extrude(G.poly(6, 0.62), 0.7, { up = true }), CF(x, max(h - 0.6, ground(x) + 0.1), q[2] * 0.26)))
			end
			table.insert(list, G.move(G.frame(G.poly(6, 1.5), G.poly(6, 1.15), 0.3), CF(X(500), roof(X(500)) + 0.02, 0) * rx(90)))
			return W(G.join(table.unpack(list)))
		end, fresh and c(108, 64, 49) or c(28, 26, 28), "Smooth", { crease = 40 })

		---- the leather
		local HEEL = { { 283, 81 }, { 390, 70 }, { 490, 61 }, { 560, 66 }, { 636, 84 }, { 690, 105 }, { 742, 133 } } -- front edge of the piece around the heel: { y, x } in the photo
		local heelAt = G.curve(HEEL)
		local function leather(p) -- clouds of nubuck, light on the toe, shade above the sole and below the collar
			local x, y = photo(p)
			local k = 0.5 + 0.17 * sin(p.X * 0.62 + 1.1 * sin(p.Y * 0.55 + p.Z * 0.35)) * cos(p.Y * 0.66 - p.X * 0.21 + p.Z * 0.4)
			local h = p.Y - S.base(p.X)
			k += 0.28 * clamp((x - 700) / 200, 0, 1) * clamp((h - 1.2) / 2.2, 0, 1) - 0.26 * clamp(1 - h / 1.4, 0, 1)
			if x < 385 then k -= 0.16 * clamp(1 - (y - 262) / 55, 0, 1) end
			if x < heelAt(y) and y > 280 then k -= 0.16 end
			return mix(WHEAT, k)
		end
		studded(s, "timber.body", function()
			local st = { straight = true, step = 30 }
			local function line(a, k) return S.line({ { a[1], a[2] }, { k[1], k[2], "heel" } }, st) end
			local heel = S.patch(S.line({ { 133, 742, "foot" }, { 28, 727, "heel" } }), line({ 81, 283 }, { 45, 290 }), { nu = 20, nv = 12, out = 0.12, deep = 0.2, around = "heel", mid = { { 0.2, line({ 105, 690 }, { 26, 680 }) }, { 0.35, line({ 84, 636 }, { 26, 628 }) }, { 0.55, line({ 66, 560 }, { 32, 560 }) }, { 0.7, line({ 61, 490 }, { 37, 490 }) }, { 0.85, line({ 70, 390 }, { 43, 390 }) } } })
			return W(G.join(S.body({ thick = 0.42, deep = 6, n = 120 }), heel))
		end, ALL, "Stud", { bump = 0.75, room = ROOM, paint = leather })
		s:mesh("timber.vamp", function() -- the lower piece lies on the upper one and is sewn on. The upper one ends in front with a free corner
			local function line(t) -- straight along the side, round at the corner
				local r = {}
				for i = 1, #t - 1 do local n = max(1, floor((t[i + 1][1] - t[i][1]) / 40)); for k = 0, n - 1 do table.insert(r, { lerp(t[i][1], t[i + 1][1], k / n), lerp(t[i][2], t[i + 1][2], k / n) }) end end
				table.insert(r, t[#t])
				return S.line(r)
			end
			local a = line({ { 60, 475 }, { 250, 500 }, { 450, 532 }, { 620, 563 }, { 700, 580 }, { 732, 587 }, { 746, 582 }, { 752, 573 } })
			local b = line({ { 60, 528 }, { 250, 552 }, { 450, 584 }, { 620, 616 }, { 700, 631 }, { 744, 637 }, { 774, 630 }, { 792, 612 }, { 795, 594 }, { 786, 577 } })
			return W(S.patch(a, b, { nu = 44, nv = 4, deep = 0.15, both = true, out = function(_, t) return t > 0.99 and 0.05 or 0.14 end }))
		end, c(163, 100, 50), "Smooth")
		s:mesh("timber.edge", function() -- cut edge of the leather along the lace opening
			local P, N = {}, {}
			for i = 0, many(32, 18) do
				local u = lerp(0.366, 0.75, i / many(32, 18))
				P[i + 1], N[i + 1] = S.raw(u, 1) + S.inward(u) * 0.2 + S.normal(u, 1) * 0.01, S.normal(u, 1)
			end
			local Q, M = S.run(S.line({ { 672, 574 }, { 700, 580 }, { 732, 587 }, { 746, 582 }, { 752, 572 } }), 0.13, many(12, 7))
			return W(G.both(G.join(band(P, N, 0.5, 0.14, { n = 6, sq = 5 }), band(Q, M, 0.17, 0.14, { n = 6, sq = 3 }))))
		end, EDGE, "Smooth")


		-- padded collar, only around the back half: flat sides, soft upper edge, a few folds at the heel
		local low
		do
			local t = {}
			for _, q in { { 379, 205 }, { 375, 224 }, { 340, 243 }, { 270, 249 }, { 200, 256 }, { 150, 265 }, { 100, 274 }, { 72, 281 }, { 55, 286 } } do local u, v = S.uv(q[1], q[2]); table.insert(t, { u, v }) end
			table.sort(t, function(a, b) return a[1] < b[1] end)
			local last = t[#t]; if last[1] > 0.99 then table.remove(t) end
			table.insert(t, { 1, (Y(288) - S.raw(1, 0).Y) / (S.raw(1, 1).Y - S.raw(1, 0).Y) })
			low = G.curve(t)
		end
		local function pad(u, t, e) -- a point on the outer side of the collar: t = 0 at its lower line, 1 at the upper edge
			local h = u > 1 and 2 - u or u
			local near = clamp((h - 0.84) / 0.12, 0, 1)
			local fold = 0
			for k, q in { 0.3, 0.52, 0.74 } do fold += hump(t - q - 0.05 * sin(k * 2.1 + u * 9), 0.05) end
			return S.at(u, lerp(low(h), 1, t), lerp(0.03, 0.06 + 0.4 * sin(pi * (0.04 + 0.86 * t)) ^ 0.6 - 0.07 * fold * near, e))
		end
		s:mesh("timber.collar", function()
			local rows, n, a, m = {}, many(48, 26), 0.742, many(12, 6)
			for i = 0, n do
				local u = lerp(a, 2 - a, i / n)
				local h = u > 1 and 2 - u or u
				local e = sqrt(clamp(min(i, n - i) / n * 14, 0.02, 1))
				local row, p, w = {}, S.raw(u, 1), S.inward(u)
				for j = 0, m do table.insert(row, pad(u, j / m, e)) end
				for _, q in { { 0.08, 0.24 }, { 0.3, 0.32 }, { 0.52, 0.22 }, { 0.66, -0.1 }, { 0.7, -1.2 }, { 0.66, -2.4 }, { 0.2, -2.4 } } do table.insert(row, p + w * (q[1] * (h > 0.99 and 0.95 or 1)) + V(0, q[2] * (q[2] > 0 and e or 1), 0)) end
				rows[i + 1] = row
			end
			local seam = {}
			for i = 0, many(44, 20) do local u = lerp(a + 0.012, 2 - a - 0.012, i / many(44, 20)); seam[i + 1] = pad(u, 0.9, 1) + S.normal(u, 0.98) * 0.005 end
			return tint({
				{ W(G.join(G.loft(rows))), function(p) local x, y = photo(p); local d = y - 65 - (355 - x) * 0.168; return mix(COLLAR, 0.42 + 0.42 * clamp(1 - d / 50, 0, 1) - 0.25 * hump(d - 100, 45)) end, 60 },
				{ W(G.tube(seam, 0.045, { n = 4 })), c(28, 21, 18) },
			})
		end, ALL, "Smooth")
		s:mesh("timber.lining", function() return W(S.lining(0.745, { floor = 6.2, inset = 0.62, front = X(405), n = 40, lift = -1.2 })) end, c(92, 62, 40), "Smooth")

		-- tongue: the lower piece lies still, the flap on top nods
		s:mesh("timber.tongue", function()
			return W(S.flap({ { 790, 577, 0.9, 0.5 }, { 772, 571, 1.15, 0.45 }, { 754, 561, 1.35, 0.45 }, { 742, 543, 1.5, 0.5 }, { 731, 514, 1.55, 0.6 }, { 714, 486, 1.6, 0.7 }, { 688, 457, 1.65, 0.8 }, { 643, 423, 1.7, 0.9 }, { 590, 381, 1.8, 0.95 }, { 532, 328, 1.85, 1 }, { 493, 276, 1.9, 1 }, { 476, 221, 1.95, 1.05 }, { 468, 177, 2, 1.1 }, { 456, 130, 2, 1.1 } }, 0.35))
		end, TONGUE, "Stud", { bump = 0.75 })
		local flap = moving(s, "Flap", CF(X(458), Y(138), 0), "turn z 4 5")
		local FLAP = { { 466, 178, 1.9, 1.12 }, { 460, 140, 2.02, 1.12 }, { 444, 104, 2.1, 1.15 }, { 420, 74, 2.12, 1.2 }, { 393, 44, 2.1, 1.2 }, { 368, 16, 1.95, 1.15 }, { 348, -6, 1.6, 0.9 }, { 335, -21, 1.1, 0.5 }, { 326, -31, 0.45, 0.15 } }
		flap("timber.flap", function() return W(S.flap(FLAP, 0.38)) end, TONGUE, "Stud", { bump = 0.75 })
		flap("timber.flapedge", function() -- its smooth cut edge and a row of stitches beside it
			local P, N, Q, M = {}, {}, {}, {}
			local function put(i, z)
				local q = FLAP[i]
				local a, b = FLAP[i - 1] or q, FLAP[i + 1] or q
				local d = V(X(b[1]) - X(a[1]), Y(b[2]) - Y(a[2]), 0).Unit
				local up = V(-d.Y, d.X, 0)
				local p = V(X(q[1]), Y(q[2]), 0)
				table.insert(P, p + up * (-q[4] - 0.18) + V(0, 0, q[3] * z)); table.insert(N, up)
				local k = i >= #FLAP - 1 and 0.55 or 0.8
				if i < #FLAP then table.insert(Q, p + up * (-q[4] * k * k + 0.02) + V(0, 0, q[3] * z * k)); table.insert(M, up) end
			end
			for i = 3, #FLAP do put(i, 1) end
			for i = #FLAP, 3, -1 do put(i, -1) end
			return tint({ { W(band(P, N, 0.3, 0.5, { n = 6, sq = 4 })), c(116, 68, 38) }, { W(dashes(Q, M, { len = 0.34, gap = 0.18, w = 0.08, h = 0.05 })), THREAD } })
		end, ALL, "Smooth")

		---- stitches
		s:mesh("timber.stitch", function()
			local list = {}
			local ROW = { len = 0.42, gap = 0.22, w = 0.085, h = 0.05 }
			local function sew(pts, h, n, straight) local P, N = S.run(S.line(pts, straight and { straight = true, step = 14 }), h, n or 40); table.insert(list, dashes(P, N, ROW)) end
			local function fall() return 0.15 end
			sew({ { 67, 485 }, { 250, 509 }, { 450, 541 }, { 620, 572 }, { 700, 588 }, { 730, 594 }, { 748, 592 }, { 754, 584 }, { 748, 577 } }, fall, 60, true)
			sew({ { 67, 495 }, { 250, 519 }, { 450, 551 }, { 620, 582 }, { 700, 597 }, { 735, 604 }, { 757, 600 }, { 764, 588 }, { 754, 576 } }, fall, 60, true)
			sew({ { 67, 505 }, { 250, 529 }, { 450, 561 }, { 620, 592 }, { 700, 607 }, { 738, 614 }, { 765, 608 }, { 774, 593 }, { 762, 577 } }, fall, 60, true)
			sew({ { 67, 515 }, { 250, 539 }, { 450, 571 }, { 620, 602 }, { 700, 617 }, { 742, 624 }, { 773, 616 }, { 784, 598 }, { 770, 578 } }, fall, 60, true)
			sew({ { 86, 294 }, { 100, 287 }, { 200, 268 }, { 340, 254 }, { 373, 244 }, { 387, 224 }, { 386, 180 }, { 377, 120 }, { 372, 68 } }, 0.02, 50)
			sew({ { 86, 305 }, { 100, 298 }, { 200, 279 }, { 340, 265 }, { 382, 253 }, { 398, 228 }, { 396, 180 }, { 388, 120 }, { 383, 68 } }, 0.02, 50)
			sew({ { 729, 582 }, { 723, 546 }, { 711, 511 }, { 687, 475 }, { 640, 438 }, { 585, 394 }, { 527, 341 }, { 489, 286 }, { 472, 229 }, { 465, 181 }, { 457, 131 }, { 449, 92 }, { 432, 71 }, { 400, 65 } }, 0.02, 60)
			sew({ { 401, 214 }, { 414, 224 }, { 440, 229 }, { 466, 229 } }, 0.02, 12)
			local line = S.line({ { 80, 294 }, { 71, 390 }, { 62, 490 }, { 67, 562 }, { 84, 636 }, { 104, 690 }, { 126, 734 } })
			for i = 1, 3 do -- beside the edge of the heel piece
				local P, N = S.run(function(q) local u, v = line(q); return u + 0.0115 * i - 0.001, v end, 0.13, 40)
				table.insert(list, dashes(P, N, ROW))
			end
			local m = glue(list)
			return W(glue({ m, G.mirrorZ(m) }))
		end, THREAD, "Smooth")

		---- lace rings: 7 on every side, six-sided like a nut. A glint runs from the bottom to the top
		local number, sides = s:check("count", 7, 6), s:check("seams", 6, 24)
		local RINGS = {}
		do
			local pts, len = { { 688, 478 }, { 623, 432 }, { 557, 382 }, { 497, 325 }, { 450, 265 }, { 433, 197 }, { 425, 115 } }, { 0 }
			for i = 2, 7 do len[i] = len[i - 1] + sqrt((pts[i][1] - pts[i - 1][1]) ^ 2 + (pts[i][2] - pts[i - 1][2]) ^ 2) end
			for i = 1, number do
				if number == 7 then RINGS[i] = pts[i] else
					local l, k = len[7] * (i - 1) / (number - 1), 1
					while k < 6 and len[k + 1] < l do k += 1 end
					local q = (l - len[k]) / (len[k + 1] - len[k])
					RINGS[i] = { lerp(pts[k][1], pts[k + 1][1], q), lerp(pts[k][2], pts[k + 1][2], q) }
				end
			end
		end
		local function ring() -- a flat plate with a slanted edge. The light on every facet is painted, so it looks like metal from all sides
			local rows, n = {}, sides == 6 and 12 or 24
			for i = 0, n - 1 do
				local a = 360 * i / n
				local e = sides == 6 and cos(rad(30)) / cos(rad((a % 60) - 30)) or 0.94
				local row = {}
				for k, q in { { 0.25, -0.1 }, { 0.67 * e, -0.1 }, { 0.67 * e, 0.1 }, { 0.52 * e, 0.24 }, { 0.36, 0.24 }, { 0.25, 0.12 } } do row[k] = V(cos(rad(a)) * q[1], sin(rad(a)) * q[1], q[2]) end
				rows[i + 1] = row
			end
			local LIGHT = { 0.5, 1, 0.72, 0.16, 0.8, 0.3 } -- the six slanted edges, from the right side on, against the clock
			return tint({ { G.join(G.loft(rows, { closed = true })), function(p)
				local r, a = sqrt(p.X ^ 2 + p.Y ^ 2), math.deg(math.atan2(p.Y, p.X)) % 360
				local side = sides == 6 and LIGHT[floor(a / 60) + 1] or 0.56 + 0.4 * cos(rad(a - 105) * 2)
				if r < 0.34 then return mix(BRASS, 0.12) elseif p.Z > 0.23 then return mix(BRASS, 0.5 + 0.16 * p.Y) elseif p.Z > 0.11 then return mix(BRASS, side) end
				return mix(BRASS, 0.2 + 0.3 * side)
			end } }, 24)
		end
		s:mesh(number == 7 and "timber.holes" or "timber.holes.fake", function()
			local list = {}
			for _, q in RINGS do local u, v = S.uv(q[1], q[2]); table.insert(list, { u, v }); table.insert(list, { 2 - u, v }) end
			return W(S.dots(list, 0.36, -0.05, 0.11, 10))
		end, c(40, 24, 16), "Smooth")
		for i, q in RINGS do
			local l = s:limb("Ring" .. i, nil, "glow 0.72 5 hold " .. -(i - 1) * 0.05)
			local u, v = S.uv(q[1], q[2])
			for _, w in { u, 2 - u } do l:mesh(sides == 6 and "timber.ring" or "timber.ring.fake", ring, ALL, "Gloss", { at = S.place(w, v, 0.02) }) end
		end

		---- rope laces: one half yellow, one half brown, the border between them is a saw line. Crossed, a bow on top
		local r = 0.19
		local function rope(P)
			local at, n, step = { 0 }, many(6, 5), many(100) == 100 and 0.19 or 0.5
			for i = 2, #P do at[i] = at[i - 1] + (P[i] - P[i - 1]).Magnitude end
			local function where(l) l = clamp(l, 0, at[#P]); local k = 1; while k < #P - 1 and at[k + 1] < l do k += 1 end return P[k]:Lerp(P[k + 1], (l - at[k]) / max(at[k + 1] - at[k], 1e-6)) end
			local N, m, up = max(2, floor(at[#P] / step + 0.5)), { v = {}, f = {}, st = {} }, nil
			for i = 0, N do
				local l = at[#P] * i / N
				local t = (where(l + 0.12) - where(l - 0.12)).Unit
				if not up then up = abs(t.Y) > 0.9 and Vector3.zAxis or yAxis end
				local side = t:Cross(up).Unit
				up = side:Cross(t).Unit
				for k = 0, n - 1 do local a = 2 * pi * k / n + l * 0.7; table.insert(m.v, where(l) + (side * cos(a) + up * sin(a)) * r) end
			end
			local function tri(a, b, d, i, k) table.insert(m.f, { a, b, d }); table.insert(m.st, { i, k }) end
			for i = 0, N - 1 do for k = 0, n - 1 do local a, b = i * n + k + 1, i * n + (k + 1) % n + 1; tri(a, b, b + n, k, 0); tri(a, b + n, a + n, k, 1) end end
			for k = 2, n - 1 do tri(1, k + 1, k, 0, 0); tri(N * n + 1, N * n + k, N * n + k + 1, 0, 0) end
			return m
		end
		local function ropes(list) -- several ropes in one mesh
			local m, st = glue(list), {}
			for _, q in list do table.move(q.st, 1, #q.st, #st + 1, st) end
			m.st = st
			return m
		end
		local function woven(_, k, half) return (k < 2 or k == 2 and half == 1 or k == 5 and half == 0) and YELLOW or BROWN end -- the two halves of a border face have different colors
		local KNOT = V(X(489), Y(133), 0)
		local ROPES = {}
		do
			table.insert(ROPES, (S.tie(nil, RINGS[1], 0.18, 0.26)))
			for i = 2, number - 1 do
				local a, b = RINGS[i - 1], RINGS[i]
				local from = { lerp(a[1], b[1], 0.3), lerp(a[2], b[2], 0.3) }
				for k = 1, 2 do
					local P = S.tie(from, b, k == 1 and 0.12 or 0.5, 0.26)
					if k == 2 then for j, p in P do P[j] = V(p.X, p.Y, -p.Z) end end
					table.insert(ROPES, P)
				end
			end
			for _, z in { 1, -1 } do -- top ring to the bow
				local P = {}
				local top = S.tie(nil, RINGS[number], 0, 0.26)
				for j = #top, #top - 3, -1 do table.insert(P, V(top[j].X, top[j].Y, top[j].Z * z)) end
				table.insert(P, V(lerp(P[4].X, KNOT.X, 0.6), lerp(P[4].Y, KNOT.Y, 0.6) + 0.1, P[4].Z * 0.5))
				table.insert(P, KNOT)
				table.insert(ROPES, P)
			end
		end
		s:mesh(number == 7 and "timber.laces" or "timber.laces.fake", function()
			local list, t = {}, {}
			for _, P in ROPES do table.insert(list, rope(soft(P, 3))) end
			for i = 0, 12 do local a = 2 * pi * i / 12; t[i + 1] = KNOT + V(cos(a) * 0.36, sin(a) * 0.4, 0) end
			table.insert(list, rope(t))
			return tint({ { W(ropes(list)), woven }, { W(G.move(G.scale(G.super(2.2, 2.2, { n = 8 }), 0.8, 0.76, 0.74), CF(KNOT))), YELLOW } }, 50)
		end, ALL, "Smooth")
		local LOOP = soft({ V(0, 0, 0.1), V(0, 0.5, 1), V(0, 1.1, 2.1), V(0, 1.3, 3), V(0, 0.95, 3.6), V(0, 0.25, 3.5), V(0, -0.2, 2.6), V(0, -0.2, 1.4), V(0, 0, 0.1) }, 3)
		local END = soft({ V(0, 0, 0.1), V(0, -0.15, 0.7), V(0, -0.9, 1.3), V(0, -2.2, 1.75), V(0, -3.6, 1.95), V(0, -4.5, 1.9) }, 3)
		local joint = CF(S.bent(KNOT))
		for i, q in { { "LoopA", LOOP, -10, "turn x 6 3" }, { "LoopB", LOOP, 190, "turn x 6 3 sine 0.45" }, { "EndA", END, -28, "turn x 4 3 sine 0.2" }, { "EndB", END, 208, "turn x 4 3.4 sine 0.6" } } do
			local l = s:limb(q[1], joint * ry(q[3]) * rx(i > 2 and -8.5 or 0), q[4]) -- the ends hang a little off the boot, so they do not swing into it
			l:mesh(i <= 2 and "timber.loop" or "timber.end", function()
				local list = { { rope(q[2]), woven } }
				if i > 2 then table.insert(list, { G.tube({ V(0, -4.4, 1.9), V(0, -4.65, 1.88), V(0, -5.05, 1.83) }, { 0.2, 0.2, 0.13 }, { n = 7 }), c(84, 44, 24) }) end
				return tint(list, 50)
			end, ALL, "Smooth")
		end

		---- burned mark and our name on the outer side, each on a smooth pressed field
		local label = s:check("label", "TIMBERLOG", "TIMBERLOGG")
		local good = label == "TIMBERLOG"
		s:mesh(good and "timber.field" or "timber.field.fake", function()
			local function half(cx, cy, w, h, e, z) -- upper or lower half of a rounded field, from its left to its right end
				local t = {}
				for i = 0, 5 do local a = pi - i / 5 * pi / 2; t[i + 1] = { cx - w / 2 + e + e * cos(a), cy - z * h / 2 * sin(a) } end
				for i = 0, 5 do local a = pi / 2 - i / 5 * pi / 2; t[i + 7] = { cx + w / 2 - e + e * cos(a), cy - z * h / 2 * sin(a) } end
				return S.line(t, { straight = true, step = 12 })
			end
			local function field(cx, cy, w, h, e, nu, nv) return S.patch(half(cx, cy, w, h, e, 1), half(cx, cy, w, h, e, -1), { nu = nu, nv = nv, deep = 0.12, out = 0.03 }) end
			return W(glue({ field(246, 607, 126, 126, 63, 18, 6), field(good and 285 or 303, 709, good and 324 or 360, 52, 22, 30, 2) }))
		end, c(154, 93, 46), "Smooth")
		s:mesh("timber.mark", function()
			local list = { bar(G.circle(1.2, 30), 0.17, 0, 0.05, true), bar(G.poly(6, 0.94), 0.15, 0, 0.052, true), bar(G.circle(0.45, 18), 0.12, 0, 0.05, true), G.extrude(G.circle(0.16, 10), 0.05) }
			for i = 1, 6 do local a = rad(60 * i + 30); table.insert(list, bar({ { cos(a) * 0.95, sin(a) * 0.95 }, { cos(a) * 1.18, sin(a) * 1.18 } }, 0.12, 0, 0.048)) end
			return W(S.decal(glue(list), 246, 607, 0.05))
		end, c(84, 44, 20), "Smooth")
		s:mesh(good and "timber.name" or "timber.name.fake", function() return W(S.decal(word(label, 0.92, 0.19, 0.13, 0.06, 0.82), good and 285 or 303, 709, 0.05)) end, c(84, 44, 20), "Smooth")
	end)
	------------------------------------------------------------------------------------------------
	-- DASHER WINGS: mirror-gold high-top on a flat ink-black sole, a big wing with five long feathers on both sides of the heel
	Items.add("dasherwings", { name = "Dasher Wings", family = "Sneakers", level = "Legendary", yaw = 28 }, function(s)
		local INK, SOLE, LINE, THREAD = c(30, 28, 36), c(36, 34, 42), c(66, 44, 28), c(116, 76, 28)
		-- metal leather: a deep shade, the plain color, a bright reflection. metal(list, 0..1) mixes them
		local GOLD = { c(114, 70, 20), c(202, 148, 54), c(250, 213, 124) }
		local PLAIN = { c(92, 58, 16), c(174, 126, 38), c(242, 202, 104) } -- the same gold for places without studs, they look brighter in the light
		local real = s:check("color", true, false)
		local WING = real and { c(142, 92, 26), c(234, 186, 84), c(254, 222, 130) } or { c(126, 132, 148), c(178, 184, 196), c(212, 217, 226) }
		local SCALE = real and { c(84, 50, 10), c(168, 116, 26), c(240, 196, 76) } or { c(66, 72, 88), c(140, 146, 160), c(208, 214, 224) }
		local function metal(t, k) k = floor(clamp(k, 0, 1) * 14 + 0.5) / 14; return k < 0.5 and t[1]:Lerp(t[2], k * 2) or t[2]:Lerp(t[3], k * 2 - 1) end
		local function hump(x, w) return math.exp(-(x / w) ^ 2) end
		local K = 22 / 495
		local S = shoe({
			px = function(x, y) return (336.5 - x) * K, (347 - y) * K end, pc = 0.22, sink = 0.2,
			base = { { 176, 281 }, { 300, 285 }, { 380, 293 }, { 440, 299 }, { 520, 300 }, { 600, 292 }, { 660, 280 } },
			heel = { { 183, 281 }, { 180, 255 }, { 179, 225 }, { 181, 180 }, { 185, 140 }, { 190, 100 }, { 195, 67 } },
			bend = { { 0, -1.4 }, { 10, -0.9 }, { 20, 0.3 }, { 30, 1.1 }, { 40, 1.6 }, { 50, 1.5 }, { 60, 0.8 }, { 70, 0 }, { 85, -0.5 }, { 100, -0.5 } },
			rows = {
				{ 0, 656, 0, 637, 257, 0, 2.5, 0 }, { 0.015, 655, 2, 634, 256, 0, 2.5, 0 }, { 0.03, 652, 4, 630, 255, 0, 2.5, 0 }, { 0.06, 642, 7.6, 621, 252.5, 0, 2.5, 0 }, { 0.1, 622, 11.1, 607, 249, 0, 2.5, 0 },
				{ 0.15, 594, 13.8, 589, 245, 0, 2.45, 0 }, { 0.2, 564, 15.4, 571, 241, 0, 2.4, 0 }, { 0.24, 540, 16, 558, 238, 0, 2.3, 0 }, { 0.27, 521, 16.2, 549, 235, 0, 2.25, 0 }, { 0.285, 513, 16.2, 546, 230, 2.2, 2.2, 0 },
				{ 0.3, 506, 16.2, 540, 218, 3.3, 2.2, 0.02 }, { 0.315, 498, 16.2, 528, 208, 3.7, 2.2, 0.04 }, { 0.35, 481, 15.9, 500, 202, 3.9, 2.2, 0.1 }, { 0.38, 466, 15.5, 476, 192, 4, 2.2, 0.17 }, { 0.42, 446, 14.9, 444, 176, 4.2, 2.2, 0.28 },
				{ 0.46, 427, 14.2, 412, 158, 4.4, 2.3, 0.4 }, { 0.48, 417, 13.9, 401, 147, 4.6, 2.3, 0.46 }, { 0.5, 407, 13.5, 394, 132, 4.7, 2.3, 0.54 }, { 0.54, 387, 12.9, 382, 106, 5, 2.4, 0.68 }, { 0.57, 372, 12.6, 371, 81, 5.3, 2.5, 0.78 },
				{ 0.595, 360, 12.4, 360, 62, 5.9, 2.5, 0.86 }, { 0.615, 350, 12.3, 346, 52, 6.8, 2.5, 0.92 }, { 0.635, 340, 12.3, 330, 49, 7.8, 2.5, 0.96 }, { 0.66, 327, 12.2, 308, 49.5, 8.8, 2.5, 1 }, { 0.7, 307, 12.2, 280, 52, 9.5, 2.5, 1, 0, 0.2 },
				{ 0.74, 287, 12.3, 257, 55, 9.8, 2.5, 1, 0, 0.2 }, { 0.78, 267, 12.4, 238, 59, 9.6, 2.5, 1, 0, 0.2 }, { 0.82, 247.5, 12.5, 221, 62, 8.8, 2.5, 1, 0.02, 0.2 }, { 0.84, 237, 12.4, 214, 63, 8, 2.5, 1, 0.06, 0.2 }, { 0.86, 226, 11.9, 208.5, 64, 7.1, 2.5, 1, 0.14, 0.2 },
				{ 0.88, 215.6, 11, 204.5, 65, 6.1, 2.5, 1, 0.28, 0.2 }, { 0.9, 206, 9.8, 201, 65.5, 5, 2.5, 1, 0.45, 0.15 }, { 0.92, 198, 8.2, 198.5, 66, 3.9, 2.5, 1, 0.62, 0.1 }, { 0.94, 191.8, 6.4, 196.8, 66.5, 2.9, 2.5, 1, 0.78, 0.05 }, { 0.96, 187, 4.4, 195.8, 67, 1.9, 2.5, 1, 0.9, 0 },
				{ 0.98, 184, 2.2, 195.2, 67, 0.95, 2.5, 1, 0.97, 0 }, { 1, 183, 0, 195, 67, 0, 2.5, 1, 1, 0 },
			},
		})
		local W, X, Y = S.W, S.X, S.Y
		local function toe(u) return abs((u + 1) % 2 - 1) end
		local ROOM = { V(-14.3, 0, -5.3), V(14.6, 15, 5.3) }
		local function photo(p) return 336.5 - p.X / K, 347 - p.Y / K end -- back to the pixel of the photo

		---- the sole: a thick flat slab with a lip, a higher block around the heel with our name
		local ground = S.over({ { 173, 346 }, { 560, 346 }, { 600, 342 }, { 640, 334 }, { 668, 325 } })
		local function top(d) return function(x) return S.base(x) + d end end
		studded(s, "dasher.sole", function()
			local function deep(x) return ground(x) + 0.42 end
			return W(glue({ S.plate(0.8, function(x) return ground(x) + 0.3 end, 0.2, 30), S.slab({ { -1.1, deep }, { -0.95, deep }, { -0.85, ground }, { 0.24, ground }, { 0.36, function(x) return ground(x) + 0.14 end }, { 0.36, top(-0.62) }, { 0.26, top(-0.56) }, { 0.26, top(-0.48) }, { 0.38, top(-0.42) }, { 0.38, top(-0.06) }, { 0.28, top(0.04) }, { -0.4, top(0.06) } }, 80) }))
		end, SOLE, "Stud", { crease = 45, bump = 0.75, room = ROOM })
		local uh = (S.uv(458, 290))
		s:mesh("dasher.block", function()
			local lo, hi = function() return Y(341) end, function() return Y(301) end
			return W(G.join(S.piece(uh, 2 - uh, { { -0.4, lo }, { 0.5, lo }, { 0.6, function() return Y(338.5) end }, { 0.6, function() return Y(303.5) end }, { 0.5, hi }, { -0.4, hi } }, 40)))
		end, INK, "Smooth", { crease = 40 })
		local label = s:check("label", "DASHER WINGS", "DASHER WINGZ")
		s:mesh(label == "DASHER WINGS" and "dasher.name" or "dasher.name.fake", function() return W(S.onSole(word(label, 0.95, 0.2, 0.16, 0.1, 0.92), S.lenAt((S.uv(331, 270))), Y(321), 0.58)) end, c(226, 170, 62), "Smooth")
		s:mesh("dasher.tread", function() -- under the shoe
			-- arrows that point to the toe, five lines that follow the outline
			local list, half, a, b = {}, S.within(1.15)
			for i = 1, 9 do
				local x = lerp(a + 0.8, b - 0.6, (i - 1) / 8)
				local z = min(half(x - 0.4), half(x + 0.4))
				local w = min(0.52, z / 5 * 0.8)
				for k = -2, 2 do table.insert(list, G.move(G.extrude({ { 0.62, -w }, { 0.2, 0 }, { 0.62, w }, { 0, w }, { -0.42, 0 }, { 0, -w } }, 0.34, { up = true }), CF(x, ground(x) + 0.02, k * z * 0.4))) end
			end
			return W(G.join(table.unpack(list)))
		end, c(58, 54, 66), "Smooth")

		---- the leather
		studded(s, "dasher.body", function() return W(S.body({ thick = 0.4, deep = 5, n = 96 })) end, ALL, "Paint", { bump = 0.75, room = ROOM, paint = function(p) -- shade above the sole and in front of the wing, two reflections across the side
			local x, y = photo(p)
			local d = x + 0.8 * (y - 246)
			return metal(GOLD, 0.52 - 0.34 * clamp((y - 262) / 30, 0, 1) - 0.4 * hump(x - 318, 20) + 0.46 * hump(d - 440, 22) - 0.4 * hump(d - 386, 20) + 0.4 * hump(d - 540, 16) - 0.24 * hump(d - 492, 18))
		end })
		local st = { straight = true, step = 14 }
		s:mesh("dasher.panels", function()
			local cap = S.patch(S.line({ { 552, 298, "foot" }, { 610, 291, "foot" }, { 656, 283, "toe" } }), S.line({ { 590, 245, "rim" }, { 610, 250, "rim" }, { 637, 257, "toe" } }), { nu = 24, nv = 8, out = 0.1, around = "toe" })
			local heel = S.patch(S.line({ { 292, 285, "foot" }, { 183, 281, "heel" } }), S.line({ { 300, 214 }, { 250, 206 }, { 181, 196, "heel" } }), { nu = 20, nv = 8, out = 0.1, around = "heel" })
			local eye = S.patch(S.line({ { 552, 243 }, { 534, 235 }, { 510, 225 }, { 480, 213 }, { 440, 197 }, { 400, 182 }, { 370, 177 }, { 345, 180 }, { 328, 171 } }), S.line({ { 556, 238, "rim" }, { 534, 212, "rim" }, { 512, 204, "rim" }, { 480, 194, "rim" }, { 440, 174, "rim" }, { 402, 149 }, { 372, 141 }, { 345, 135 }, { 326, 146 } }), { nu = 30, nv = 4, out = 0.11, over = 0.15, both = true })
			local flap = S.patch(S.line({ { 336, 140 }, { 330, 112 }, { 322, 84 }, { 314, 54 } }), S.line({ { 394, 134, "rim" }, { 382, 106, "rim" }, { 368, 76, "rim" }, { 344, 51, "rim" } }), { nu = 14, nv = 4, out = 0.09, both = true })
			local BANDS = { 0.12, 0.3, 0.46, 0.36, 0.5, 0.62, 0.7, 0.76 } -- from the sole up: shade, a dark reflection, light
			local function rise(_, _, t) return metal(PLAIN, BANDS[clamp(floor(t * 8) + 1, 1, 8)]) end
			return tint({
				{ W(cap), rise }, { W(heel), function(_, _, t) return metal(PLAIN, 0.3 + 0.4 * t) end },
				{ W(eye), function(_, s_, t) return metal(PLAIN, 0.5 + 0.22 * cos(s_ * 9) + 0.1 * t) end },
				{ W(flap), function(_, s_, t) return metal(PLAIN, 0.36 + 0.36 * hump(s_ - 0.5, 0.25) + 0.1 * t) end },
			})
		end, ALL, "Gloss")
		s:mesh("dasher.fold", function() -- the folded edge of the vamp in front of the laces
			local P, N, Q, M = {}, {}, {}, {}
			for i = -5, 5 do
				local z = i * 1.35
				local function on(px, out) local u, v = S.uvTop(px - 0.2 * z * z, abs(z)); if z < 0 then u = -u end; return S.at(u, v, out), S.normal(u, v) end
				P[i + 6], N[i + 6] = on(557, 0.12)
				Q[i + 6], M[i + 6] = on(562, 0.3)
			end
			local edge = W(band(P, N, 0.95, 0.42, { n = 10, sq = 2.6, crown = 0.05 }))
			return tint({ { edge, function(p) return metal(PLAIN, 0.62 - 0.12 * abs(p.Z)) end }, { W(dashes(Q, M, { len = 0.36, gap = 0.18, w = 0.1, h = 0.05 })), THREAD } })
		end, ALL, "Gloss")
		s:mesh("dasher.stitch", function()
			local list = {}
			local function sew(pts, h, n, around) local P, N = S.run(S.line(pts), h, n or 30, around); table.insert(list, dashes(P, N, { len = 0.42, gap = 0.2, w = 0.11, h = 0.05 })) end
			sew({ { 547, 299, "foot" }, { 562, 274 }, { 584, 244, "rim" } }, 0.03, 20)
			sew({ { 541, 299, "foot" }, { 556, 272 }, { 578, 243, "rim" } }, 0.03, 20)
			sew({ { 296, 285, "foot" }, { 304, 250 }, { 306, 212 }, { 250, 201 }, { 181, 190, "heel" } }, 0.03, 40)
			sew({ { 288, 285, "foot" }, { 294, 252 }, { 294, 222 }, { 250, 213 }, { 181, 204, "heel" } }, 0.13, 40)
			sew({ { 548, 238 }, { 534, 231 }, { 510, 221 }, { 480, 209 }, { 440, 193 }, { 400, 178 }, { 370, 173 }, { 345, 176 }, { 331, 169 }, { 326, 158 }, { 332, 145 }, { 345, 140 }, { 372, 146 }, { 398, 153 } }, 0.14, 50)
			sew({ { 341, 134 }, { 335, 112 }, { 327, 84 }, { 320, 56 } }, 0.12, 20)
			sew({ { 320, 62 }, { 290, 66 }, { 250, 74 }, { 220, 84 }, { 200, 92 }, { 190, 96, "heel" } }, 0.03, 30)
			sew({ { 470, 299, "foot" }, { 494, 262 }, { 520, 236 } }, 0.03, 20)
			local m = glue(list)
			return W(glue({ m, G.mirrorZ(m) }))
		end, THREAD, "Smooth")
		s:mesh("dasher.star", function() -- our star: on both sides and on the heel
			local a = S.decal(G.extrude(G.star(5, 1.12, 0.5), 0.1, { bevel = 0.04 }), 432, 246, 0.02)
			local h = G.move(G.extrude(G.star(5, 1, 0.45), 0.12, { bevel = 0.04 }), S.place(1, 0.6, 0.1))
			local r = W(glue({ a, G.mirrorZ(a) }))
			return glue({ r, h })
		end, INK, "Gloss")
		s:mesh("dasher.starline", function() -- its stitches
			local pts = {}
			for i, q in G.star(5, 1.42, 0.72) do pts[i] = V(q[1], q[2], 0) end
			table.insert(pts, pts[1])
			local P, N = {}, {}
			for i = 1, #pts - 1 do for k = 0, 3 do table.insert(P, pts[i]:Lerp(pts[i + 1], k / 4)); table.insert(N, V(0, 0, 1)) end end
			local a = S.decal(dashes(P, N, { len = 0.2, gap = 0.13, w = 0.09, h = 0.05 }), 432, 246, 0.02)
			return W(glue({ a, G.mirrorZ(a) }))
		end, THREAD, "Smooth")
		s:mesh("dasher.holes", function() -- air holes of the toe cap, eyelet holes
			local list = {}
			for _, q in { { 602, 1.9 }, { 602, 5.6 }, { 612, 3.6 }, { 612, 7.2 }, { 621, 1.8 }, { 621, 5.2 }, { 630, 3.3 } } do local u, v = S.uvTop(q[1], q[2]); table.insert(list, { u, v }); table.insert(list, { -u, v }) end
			return W(S.dots(list, 0.17, 0.1, 0.03, 8))
		end, LINE, "Smooth")

		---- dark lining, padded roll, tongue
		s:mesh("dasher.roll", function()
			local P, n = {}, many(38, 20)
			for i = 0, n do local u = lerp(0.622, 1.378, i / n); P[i + 1] = S.raw(u, 1) + S.inward(u) * 0.2 + V(0, (i == 0 or i == n) and -0.35 or 0.04, 0) end
			local E, N, k = {}, {}, many(30, 16) -- dark edge along the lace opening
			for i = 0, k do local u = lerp(0.262, 0.615, i / k); E[i + 1], N[i + 1] = S.raw(u, 1) + S.inward(u) * 0.24 + S.normal(u, 1) * 0.02, S.normal(u, 1) end
			return W(G.join(G.tube(P, 0.42, { n = 8 }), G.both(band(E, N, 0.42, 0.16, { n = 6, sq = 4 }))))
		end, INK, "Smooth")
		s:mesh("dasher.lining", function() return W(S.lining(0.63, { floor = 5.2, inset = 0.4, front = X(352), n = 38, lift = -0.05 })) end, c(24, 22, 28), "Smooth")
		s:mesh("dasher.tongue", function()
			return W(S.flap({ { 562, 240, 0.5, 0.2 }, { 550, 233, 0.8, 0.25 }, { 536, 219, 1, 0.35 }, { 516, 208, 1.1, 0.45 }, { 488, 200, 1.15, 0.5 }, { 454, 184, 1.2, 0.55 }, { 420, 166, 1.25, 0.6 }, { 402, 150, 1.3, 0.65 }, { 391, 128, 1.4, 0.7 }, { 380, 102, 1.5, 0.75 }, { 369, 76, 1.55, 0.8 }, { 358, 50, 1.6, 0.85 }, { 347, 28, 1.6, 0.9 }, { 340, 17, 1.35, 0.75 }, { 335, 10, 0.8, 0.35 } }, 0.42, 12))
		end, INK, "Stud")
		do
			local a, b = V(X(366), Y(69), 0), V(X(347), Y(28), 0)
			local up = (b - a).Unit
			local z = V(-up.Y, up.X, 0)
			s:mesh("dasher.tonguestar", function() return G.extrude(G.star(5, 0.85, 0.38), 0.12, { bevel = 0.04 }) end, c(226, 170, 62), "Gloss", { at = CFrame.fromMatrix(S.bent(a:Lerp(b, 0.75)) + z * 0.05, up:Cross(z), up, z) })
		end

		---- eyelets and wide flat laces
		local EYES = { { 530, 217 }, { 485, 199 }, { 437, 180 }, { 392, 158 }, { 353, 103 }, { 337, 67 } }
		s:mesh("dasher.eyelets", function()
			local list = {}
			for i, q in EYES do local u, v = S.uv(q[1], q[2]); list[i] = { u, v } end
			local u, v = S.uv(343, 158); table.insert(list, { u, v })
			return W(S.rings(S.both(list), 0.42, 0.17, 0.07, 0.1, 10))
		end, c(24, 22, 28), "Smooth")
		s:mesh("dasher.laces", function()
			local list = {}
			local function lace(from, to, arch)
				local P, N = S.tie(from, to, arch, 0.24)
				if from then P[1] += V(0, -0.15, 0.35) else P[1] += N[1] * 0.2 end -- the ends lie on the metal eyes, else corners of these poke through
				P[#P] += N[#N] * 0.2
				return band(P, N, 0.76, 0.16, { n = 6, sq = 3.5 })
			end
			table.insert(list, lace(nil, EYES[1], 0.12))
			for i = 2, 6 do
				local a, b = EYES[i - 1], EYES[i]
				local from = { lerp(a[1], b[1], 0.25), lerp(a[2], b[2], 0.25) }
				table.insert(list, lace(from, b, 0.06))
				table.insert(list, G.mirrorZ(lace(from, b, 0.3)))
			end
			return W(G.join(table.unpack(list)))
		end, INK, "Smooth")
		s:mesh("dasher.charm", function() -- small gold ornament on the lowest lace
			local list = {}
			local P = S.tie(nil, EYES[1], 0.12, 0.24)
			local mid = P[7] + V(-0.14, 0.14, 0)
						local up = V(-0.52, 0.854, 0)
			for i = -2, 2 do
				local y = (V(0, 0, 1):Cross(up) * 0.8 + V(0, 0, 1) * 0.6).Unit
				table.insert(list, G.move(G.scale(G.super(2, 2, { n = 7 }), 0.3, 0.62, 0.24), CFrame.fromMatrix(mid + V(0, 0, i * 0.26) + up * (0.03 + i % 2 * 0.03), y:Cross(up), y, up)))
			end
			return W(G.join(table.unpack(list)))
		end, c(206, 152, 58), "Gloss")
		for _, z in { 1, -1 } do -- loose ends, they sway
			local u, v = S.uv(337, 67)
			local p = S.at(u, v, 0.2)
			local joint = CF(S.bent(V(p.X, p.Y, p.Z * z)))
			local l = s:limb(z == 1 and "EndA" or "EndB", joint, z == 1 and "turn z 4 3" or "turn z 4 3.4 sine 0.5")
			local pts = soft({ V(0, 0, 0), V(-0.3, 0.26, 0.24), V(-0.85, 0.2, 0.36), V(-1.35, -0.4, 0.3), V(-1.72, -1.25, 0.3), V(-2, -2.1, 0.46), V(-2.12, -2.6, 0.62) }, 3)
			l:mesh(z == 1 and "dasher.enda" or "dasher.endb", function()
				local N = {}
				for i, q in pts do local t = ((pts[i + 1] or q) - (pts[i - 1] or q)).Unit; N[i] = (V(0, 0, 1) - t * t.Z).Unit end
				local m = band(pts, N, 0.6, 0.16, { n = 8, sq = 3.5 })
				return z == 1 and m or G.mirrorZ(m)
			end, INK, "Smooth")
			local a, b = pts[#pts - 1], pts[#pts] -- its metal tip
			local y = (V(b.X, b.Y, b.Z * z) - V(a.X, a.Y, a.Z * z)).Unit
			local x = y:Cross(V(0, 0, 1)).Unit
			l:mesh("dasher.tip", function() return G.lathe({ { 0, -0.1 }, { 0.2, -0.1 }, { 0.2, 0.62 }, { 0.12, 0.72 }, { 0, 0.72 } }, { n = 8 }) end, c(226, 170, 62), "Gloss", { at = CFrame.fromMatrix(V(b.X, b.Y, b.Z * z), x, y, x:Cross(y)) })
		end

		------------------------------------------------ the wings
		local feathers = s:check("count", 5, 4)
		local whole = s:check("seams", true, false) -- a dark line around every feather, a fake has gaps in it
		-- how far the wing stands away from the middle at a photo pixel: flat on the ankle, then it leaves the heel and swings outwards
		local BASE, memo = {}, {}
		for _, py in { 58, 80, 110, 140, 170, 200, 230, 260, 282 } do local u, v = S.uv(272, py); table.insert(BASE, { py, S.raw(u, v).Z }) end
		BASE = G.curve(BASE)
		local function wz(px, py)
			local h = clamp(py, 58, 282)
			local z
			if px > 272 then
				local a, b = floor(min(px, 326) * 2), floor(h * 2) -- in steps of half a pixel, so it is the same no matter who asks first
				z = memo[a * 1000 + b]
				if not z then local u, v = S.uv(a / 2, b / 2); z = max(S.raw(u, v).Z, 1.2); memo[a * 1000 + b] = z end
			else z = BASE(h) end
			local d = max((272 - px) / 265, 0)
			return z + 0.1 + d * 1 + d * d * 1.5 + 0.5 * d * (150 - py) / 150
		end
		local function at(px, py, lift) return V(X(px), Y(py), wz(px, py) + lift) end
		local function path(p) -- a line in photo pixels: function(0..1)
			local a, b, n = {}, {}, #p
			for i, q in p do a[i], b[i] = { (i - 1) / (n - 1), q[1] }, { (i - 1) / (n - 1), q[2] } end
			a, b = G.curve(a), G.curve(b)
			return function(t) return a(t), b(t) end
		end
		-- borders between the long feathers, from the root to the notch between two tips; TIP = the tips themselves
		local B = {
			path({ { 212, 52 }, { 176, 47 }, { 140, 43 }, { 105, 40 }, { 62, 26 }, { 22, 3 } }),
			path({ { 212, 84 }, { 175, 87 }, { 135, 86 }, { 95, 79 }, { 55, 66 }, { 18, 42 } }),
			path({ { 224, 113 }, { 185, 121 }, { 145, 125 }, { 105, 124 }, { 66, 116 }, { 33, 100 } }),
			path({ { 236, 142 }, { 200, 156 }, { 165, 164 }, { 130, 167 }, { 95, 165 }, { 64, 157 } }),
			path({ { 247, 163 }, { 215, 179 }, { 185, 190 }, { 155, 196 }, { 130, 200 }, { 107, 203 } }),
			path({ { 252, 206 }, { 225, 217 }, { 198, 224 }, { 172, 227 }, { 148, 227 }, { 126, 225 } }),
		}
		local TIP = { { 7, 19 }, { 1, 58 }, { 24, 117 }, { 63, 170 }, { 108, 215 } }
		local function border(q) local i = clamp(floor(q), 0, 4); local a, b, k = B[i + 1], B[i + 2], q - i; return function(t) local x0, y0 = a(t); local x1, y1 = b(t); return lerp(x0, x1, k), lerp(y0, y1, k) end end
		local function feather(i) -- function(s, t): s 0..1 along the blade, 1..2 the round tip, t = from the upper to the lower edge. Gives px, py and the place function of the rounded line
			local q0, q1 = (i - 1) * 5 / feathers, i * 5 / feathers
			local a, b, up = border(q0), border(q1), border(max(q0 - 0.2, 0))
			local x0, y0 = a(1); local x1, y1 = b(1)
			local m = clamp((q0 + q1) / 2 + 0.5, 1, 5)
			local k = min(floor(m), 4)
			local tx, ty = lerp(TIP[k][1], TIP[k + 1][1], m - k), lerp(TIP[k][2], TIP[k + 1][2], m - k)
			local mx, my = (x0 + x1) / 2, (y0 + y1) / 2
			return function(s_, t)
				if s_ <= 1 then
					local ax, ay = a(s_); local ux, uy = up(s_); local h = clamp((1 - s_) * 6, 0, 1); ax, ay = lerp(ax, ux, h), lerp(ay, uy, h)
					local bx, by = b(s_)
					return lerp(ax, bx, t), lerp(ay, by, t)
				end
				local g = (s_ - 1) * pi / 2
				return mx + (tx - mx) * sin(g) + (lerp(x0, x1, t) - mx) * cos(g), my + (ty - my) * sin(g) + (lerp(y0, y1, t) - my) * cos(g)
			end, function(f, k_) -- a ring inside the tip, f 0..180 degrees from the lower to the upper edge
				local g = rad(f)
				return mx + k_ * ((x1 - mx) * cos(g) + (tx - mx) * sin(g)), my + k_ * ((y1 - my) * cos(g) + (ty - my) * sin(g))
			end
		end
		local function level(i) return 0.14 - (i - 1) * 0.1 end
		local function hill(t) return 0.16 * sin(pi * clamp(t, 0, 1)) ^ 0.7 end
		local THICK = 0.3
		local function blades()
			local list = {}
			for i = 1, feathers do
				local f, rows = feather(i), {}
				for _, a in { 0, 0.18, 0.36, 0.54, 0.72, 0.87, 1, 1.28, 1.58, 1.84, 2 } do
					local row, T = {}, { 0, 0.1, 0.32, 0.68, 0.9, 1 }
					local soften = a > 1 and cos((a - 1) * pi / 2) ^ 0.4 or 1
					for _, t in T do local x, y = f(a, t); table.insert(row, at(x, y, level(i) + hill(t) * soften)) end
					for k = 6, 1, -1 do local x, y = f(a, T[k]); table.insert(row, at(x, y, level(i) - THICK - hill(T[k]) * 0.6 * soften)) end
					table.insert(rows, row)
				end
				table.insert(list, G.loft(rows))
			end
			table.insert(list, (function() -- the piece below the last feather, down to the sole
				local rows = {}
				for _, q in { { 160, 229, 246, 206 }, { 184, 238, 247, 218 }, { 206, 246, 247, 235 }, { 225, 260, 250, 252 }, { 236, 272, 256, 266 }, { 246, 283, 264, 282 } } do
					local row = {}
					for _, t in { 0, 0.15, 1 } do table.insert(row, at(lerp(q[1], q[3], t), lerp(q[2], q[4], t), -0.36 + (t == 0 and 0 or 0.1))) end
					for _, t in { 1, 0.15, 0 } do table.insert(row, at(lerp(q[1], q[3], t), lerp(q[2], q[4], t), -0.6)) end
					table.insert(rows, row)
				end
				return G.loft(rows)
			end)())
			return G.join(table.unpack(list))
		end
		local function lines()
			local list = {}
			local function draw(P, N, w, h) table.insert(list, band(P, N, w or 0.2, h or 0.13, { n = 4, sq = 8 })) end
			for i = 1, feathers do
				local f, ring = feather(i)
				for _, side in { 1, -1 } do
					local P, N = {}, {}
					local function put(x, y, h) table.insert(P, at(x, y, side == 1 and level(i) + h or level(i) - THICK - h * 0.6)); table.insert(N, V(0, 0, side)) end
					for k = 0, 7 do local x, y = f(k / 7, 0.9); put(x, y, hill(0.9) + (side == -1 and i < feathers and 0.22 * min(1, (7 - k) / 1.5) or 0)) end -- on the inner side the next feather lies over this edge
					for a = 25, 155, 26 do local x, y = ring(a, 0.8); put(x, y, 0.1) end
					if i == 1 then for k = 7, 0, -1 do local x, y = f(k / 7, 0.1); put(x, y, hill(0.1)) end else for _, k in { 1, 0.94, 0.86 } do local x, y = f(k, 0.1); put(x, y, hill(0.1)) end end
					if whole or i % 2 == 1 then draw(P, N) else
						for _, q in { { 1, 3 }, { 5, 7 }, { 9, 11 }, { 13, 15 }, { 17, #P } } do local p, n = {}, {}; for k = q[1], min(q[2], #P) do table.insert(p, P[k]); table.insert(n, N[k]) end; if #p > 1 then draw(p, n) end end
					end
					P, N = {}, {}
					if side == 1 then for k = 1, 8 do local x, y = f(0.06 + k * 0.115, 0.5); put(x, y, hill(0.5)) end; draw(P, N, 0.08, 0.08) end
				end
			end
			local P, N = {}, {}
			for _, q in { { 150, 229.5 }, { 165, 233 }, { 186, 240 }, { 207, 249 }, { 225, 263 }, { 237, 276 }, { 241, 282 } } do table.insert(P, at(q[1] + 4, q[2] - 2, -0.27)); table.insert(N, V(0, 0, 1)) end
			draw(P, N)
			return G.join(table.unpack(list))
		end
		-- the second row of short feathers, in one calm piece, with round scales at its foot that lie over each other
		local ROOT = { { 147, 36, 150, 34 }, { 149, 46, 170, 40 }, { 156, 58, 190, 47 }, { 168, 73, 222, 49 }, { 184, 85, 256, 49 }, { 187, 96, 286, 52 }, { 195, 109, 306, 61 }, { 205, 120, 317, 78 }, { 210, 132, 325, 98 }, { 223, 147, 327, 116 }, { 236, 158, 321, 132 }, { 241, 170, 314, 148 }, { 250, 180, 314, 166 }, { 251, 192, 314, 178 }, { 241, 204, 303, 194 }, { 242, 220, 297, 212 }, { 243, 240, 292, 236 }, { 249, 262, 291, 260 }, { 263, 283, 291, 284 } }
		local TOP = 0.3
		local function root()
			local rows = {}
			for _, q in ROOT do
				local row = {}
				local T = { 0, 0.06, 0.2, 0.4, 0.6, 0.8, 0.94, 1 }
				for _, t in T do table.insert(row, at(lerp(q[1], q[3], t), lerp(q[2], q[4], t), TOP + ((t == 0 or t == 1) and -0.06 or 0.02))) end
				for k = 8, 1, -1 do table.insert(row, at(lerp(q[1], q[3], T[k]), lerp(q[2], q[4], T[k]), -0.3)) end
				table.insert(rows, row)
			end
			return G.loft(rows)
		end
		local SCALES = { { 260, 201 }, { 280, 214 }, { 256, 230 }, { 280, 243 }, { 257, 259 }, { 280, 270 } }
		local function scale(q) return G.move(G.lathe({ { 0.67, -0.1 }, { 0.66, 0.1 }, { 0.6, 0.14 }, { 0.48, 0.13 }, { 0, 0.14 } }, { n = 14 }), CF(at(q[1], q[2], TOP - 0.1)) * rx(69)) end
		local function rootlines()
			local list = {}
			local function draw(pts, w, n, closed)
				local P, N = {}, {}
				for i, q in pts do P[i] = V(q[1], q[2], 0) end
				P = soft(P, n or 2, closed)
				for i, p in P do P[i] = at(p.X, p.Y, TOP + 0.05); N[i] = V(0, 0, 1) end
				table.insert(list, band(P, N, w or 0.19, 0.13, { n = 4, sq = 8, closed = closed }))
			end
			draw({ { 262, 101 }, { 240, 100 }, { 210, 95 }, { 186, 85 }, { 165, 69 }, { 153, 53 }, { 150, 40 }, { 170, 43 }, { 200, 53 }, { 240, 54 }, { 270, 53 }, { 292, 58 }, { 308, 68 }, { 317, 88 }, { 321, 112 }, { 314, 131 }, { 308, 148 }, { 309, 165 }, { 312, 177 }, { 298, 196 }, { 289, 222 }, { 287, 250 }, { 287, 280 } })
			draw({ { 184, 90 }, { 191, 106 }, { 206, 120 }, { 230, 130 }, { 255, 133 }, { 275, 133 } })
			draw({ { 205, 124 }, { 213, 138 }, { 227, 148 }, { 250, 156 }, { 270, 158 }, { 289, 157 } })
			draw({ { 236, 160 }, { 241, 170 }, { 252, 178 }, { 270, 184 }, { 285, 185 }, { 297, 184 } })
			for _, q in SCALES do -- the lower edge of every scale
				local P, N = {}, {}
				for a = 190, 350, 20 do local e = rad(a); table.insert(P, at(q[1] - cos(e) * 15.4, q[2] - sin(e) * 15.4, TOP - 0.03 - sin(e) * 0.25)); table.insert(N, V(0, 0, 1)) end
				table.insert(list, band(P, N, 0.14, 0.12, { n = 4, sq = 8 }))
			end
			draw({ { 243, 246 }, { 248, 258 }, { 258, 271 }, { 266, 281 } }, 0.2)
			return G.join(table.unpack(list))
		end
				local suffix = (feathers == 5 and "" or "4") .. (real and "" or "silver")
		-- how the light lies on the metal: dark at the root, bright at the tips
		local function bladeLight(p) local x, y = photo(p); return metal(WING, 0.28 + 0.6 * clamp((240 - x) / 190, 0, 1) - 0.2 * clamp((y - 225) / 30, 0, 1)) end
		local function rootLight(p) local x, y = photo(p); return metal(WING, 0.82 - 0.56 * hump(x - 276 + (y - 60) * 0.12, 30) - 0.2 * clamp((y - 180) / 40, 0, 1)) end
		local WINGROOM = { V(-1, 0, -5.3), V(14.8, 15, 5.3) }
		for _, z in { 1, -1 } do
			local side = z == 1 and "A" or "B"
			local function both(draw) return function() local m = draw(); return W(z == 1 and m or G.mirrorZ(m)) end end
			local j1 = CF(S.bent(V(X(302), Y(150), z * 2.4)))
			local wing = s:limb("Wing" .. side, j1, "turn y " .. -8 * z .. " 2.5 up; glow 0.84 5 up")
			local o = { at = j1:Inverse() }
			studded(wing, "dasher.root" .. (real and "" or "silver") .. side, both(root), ALL, "Paint", { at = o.at, crease = 45, bump = 0.75, room = WINGROOM, most = 16, paint = rootLight })
			wing:mesh("dasher.scales" .. (real and "" or "silver") .. side, function()
				local list = {}
				for i, q in SCALES do list[i] = { both(function() return scale(q) end)(), function(p) -- a bright raised rim, dark mirror inside
					local x, y = photo(p)
					return metal(SCALE, y > q[2] and sqrt((x - q[1]) ^ 2 + (y - q[2]) ^ 2) * K > 0.45 and 0.88 or 0.08 + 0.42 * clamp((y - q[2] + 4) / 14, 0, 1))
				end } end
				return tint(list)
			end, ALL, "Gloss", { at = o.at })
			wing:mesh("dasher.rootlines" .. side, both(rootlines), LINE, "Smooth", { at = o.at })
			local j2 = CF(S.bent(V(X(232), Y(130), z * 2.7)))
			local long = wing:limb("Long" .. side, j1:Inverse() * j2, "turn y " .. 3 * z .. " 2.5 up 0.86; glow 0.84 5 up 0.86") -- the long feathers trail behind. When they ran ahead, they went through the short ones
			studded(long, "dasher.blades" .. suffix .. side, both(blades), ALL, "Paint", { at = j2:Inverse(), crease = 45, bump = 0.75, room = WINGROOM, most = 16, paint = bladeLight })
			long:mesh("dasher.lines" .. (feathers == 5 and "" or "4") .. (whole and "" or "gaps") .. side, both(lines), LINE, "Smooth", { at = j2:Inverse() })
		end
	end)
	------------------------------------------------------------------------------------------------
	-- NITE MAG: the glowing shoe of the future. Gray sock with a tall white padded shaft, strap with a light sign (moon and stars), speckled sole with aqua windows, three lights at the heel
	Items.add("nitemag", { name = "Nite Mag", family = "Sneakers", level = "Mythic", yaw = 28 }, function(s)
		local FABRIC, WHITE, FOAM, TEAL, MIST, CLEAR, BLOCK, DARK = c(158, 153, 145), c(222, 222, 226), c(168, 170, 170), c(20, 88, 104), c(92, 134, 142), c(98, 120, 128), c(120, 142, 150), c(16, 40, 48)
		local aqua = s:check("color", true, false)
		local GLOW, HALO, GRID = aqua and c(88, 170, 170) or c(136, 104, 190), aqua and c(58, 112, 118) or c(84, 66, 122), aqua and c(60, 178, 184) or c(122, 92, 190)
		local ROOM = { V(-13, 0, -4.6), V(13, 20.6, 4.6) } -- no box may be bigger than the shoe
		local K = 26 / 1196
		local S = shoe({
			px = function(x, y) return (x - 600) * K, (943 - y) * K end, pc = 0.26, sink = 0.2,
			base = { { 30, 790 }, { 150, 832 }, { 300, 856 }, { 450, 862 }, { 1000, 862 }, { 1138, 852 } },
			heel = { { 1138, 852 }, { 1138, 700 }, { 1135, 547 }, { 1127, 500 }, { 1124, 450 }, { 1124, 380 }, { 1130, 300 }, { 1137, 245 }, { 1140, 210 }, { 1137, 156 } },
			bend = { { 0, -1.4 }, { 10, -0.9 }, { 20, 0.3 }, { 30, 1.1 }, { 40, 1.5 }, { 50, 1.4 }, { 60, 0.7 }, { 70, 0 }, { 85, -0.4 }, { 100, -0.4 } },
			rows = {
				{ 0, 30, 0, 100, 724, 0, 2.2, 0 }, { 0.015, 31.5, 2.4, 103, 723, 0, 2.2, 0 }, { 0.03, 37, 4.7, 110, 721.5, 0, 2.2, 0 }, { 0.06, 58, 8.5, 128, 718, 0, 2.2, 0 }, { 0.1, 98, 11.7, 160, 712.5, 0, 2.2, 0 },
				{ 0.15, 160, 13.9, 208, 704, 0, 2.2, 0 }, { 0.2, 224, 15, 260, 692, 0, 2.2, 0 }, { 0.26, 299, 15.5, 325, 670, 0, 2.2, 0 }, { 0.3, 350, 15.4, 372, 652, 0, 2.2, 0 }, { 0.325, 381, 15.2, 396, 643, 0, 2.2, 0 },
				{ 0.335, 394, 15.1, 405, 641, 2.4, 2.2, 0 }, { 0.35, 412, 14.9, 420, 637, 4, 2.2, 0.02 }, { 0.38, 450, 14.5, 458, 622, 4.9, 2.2, 0.05 }, { 0.42, 500, 14, 515, 596, 5.2, 2.2, 0.1 }, { 0.46, 550, 13.4, 572, 562, 5.4, 2.2, 0.16 },
				{ 0.5, 600, 12.9, 624, 519, 5.7, 2.2, 0.24 }, { 0.54, 650, 12.5, 672, 476, 6.1, 2.2, 0.33 }, { 0.565, 682, 12.3, 706, 452, 6.6, 2.3, 0.4 }, { 0.585, 707, 12.2, 726, 425, 7.1, 2.3, 0.47 }, { 0.6, 726, 12.2, 730, 385, 7.5, 2.3, 0.53 },
				{ 0.62, 751, 12.2, 730, 310, 7.8, 2.4, 0.62 }, { 0.64, 776, 12.2, 730, 222, 8.1, 2.4, 0.7 }, { 0.655, 795, 12.2, 731, 155, 8.4, 2.4, 0.76 }, { 0.67, 814, 12.2, 735, 95, 8.7, 2.5, 0.8 }, { 0.685, 832, 12.2, 739, 48, 9, 2.5, 0.85 },
				{ 0.7, 851, 12.2, 749, 15, 9.4, 2.5, 0.9 }, { 0.715, 870, 12.2, 775, 4, 9.8, 2.5, 0.94 }, { 0.73, 889, 12.2, 815, 2, 10.3, 2.5, 0.97 }, { 0.75, 914, 12.2, 866, 8, 10.8, 2.5, 1 }, { 0.77, 939, 12.2, 915, 21, 11.1, 2.5, 1 },
				{ 0.79, 964, 12.2, 962, 48, 11.2, 2.5, 1 }, { 0.815, 995, 12, 1010, 80, 11.2, 2.5, 1 }, { 0.84, 1025, 11.7, 1050, 104, 10.8, 2.5, 1, 0.05 }, { 0.86, 1049, 11.1, 1078, 120, 10.1, 2.5, 1, 0.13 }, { 0.88, 1070, 10.2, 1098, 131, 9.1, 2.5, 1, 0.26 },
				{ 0.9, 1090, 9, 1113, 140, 7.8, 2.5, 1, 0.44 }, { 0.92, 1106, 7.6, 1122, 146, 6.3, 2.5, 1, 0.62 }, { 0.94, 1120, 5.8, 1129, 150, 4.7, 2.5, 1, 0.77 }, { 0.96, 1130, 4, 1133, 153, 3.1, 2.5, 1, 0.9 }, { 0.98, 1136, 2.2, 1136, 155, 1.5, 2.5, 1, 0.97 },
				{ 1, 1138, 0, 1137, 156, 0, 2.5, 1, 1 },
			},
		})
		local W, X, Y = S.W, S.X, S.Y
		local function toe(u) return abs((u + 1) % 2 - 1) end
		local function lx(px) return S.lenAt((S.uv(px, 856))) end -- way along the outline at a photo pixel (outer side)
		local function soft01(k) k = clamp(k, 0, 1); return k * k * (3 - 2 * k) end

		---- the sole: speckled foam that arches up over a clear part with two light windows
		local foot = S.over({ { 2, 846 }, { 15, 872 }, { 40, 890 }, { 100, 904 }, { 200, 919 }, { 300, 928 }, { 370, 933 }, { 400, 927 }, { 450, 895 }, { 500, 851 }, { 540, 834 }, { 580, 828 }, { 620, 834 }, { 655, 847 }, { 690, 852 }, { 725, 845 }, { 760, 826 }, { 800, 808 }, { 850, 801 }, { 900, 808 }, { 950, 825 }, { 1000, 849 }, { 1050, 875 }, { 1100, 903 }, { 1120, 904 }, { 1145, 890 } })
		local roof = S.over({ { 2, 774 }, { 30, 780 }, { 80, 800 }, { 150, 818 }, { 225, 832 }, { 300, 840 }, { 340, 832 }, { 400, 805 }, { 430, 788 }, { 460, 777 }, { 500, 782 }, { 540, 777 }, { 575, 765 }, { 620, 752 }, { 690, 745 }, { 750, 749 }, { 800, 762 }, { 880, 780 }, { 950, 805 }, { 1010, 825 }, { 1050, 838 }, { 1100, 848 }, { 1145, 850 } })
		local wide = G.curve({ { 0, 0.62 }, { 0.05, 0.58 }, { 0.12, 0.47 }, { 0.3, 0.42 }, { 0.55, 0.42 }, { 0.72, 0.62 }, { 0.85, 0.85 }, { 0.94, 0.62 }, { 1, 0.24 } }) -- broad at the heel
		local function side(u, y, o) -- a point beside the shoe at height y, o in front of the upper
			if y > S.raw(u, 0).Y + 0.02 then local p = S.at(u, S.vAt(u, y), o); return V(p.X, y, p.Z), S.normal(u, S.vAt(u, y)) end
			local p, n = S.rim(u, o)
			return V(p.X, y, p.Z), n
		end
		studded(s, "mag.foam", function()
			local rows = {}
			local us = S.us(many(100, 40))
			for j, q in { { 0, -1.2 }, { 0, -0.3 }, { 0, -0.2, true }, { 0.12, -0.05, true }, { 0.35, 0, true }, { 0.62, 0, true }, { 0.84, -0.06, true }, { 0.96, -0.17, true }, { 1, 0.05 }, { 0.985, -0.3 } } do
				rows[j] = {}
				for i, u in us do
					local d = wide(toe(u))
					local x = S.rim(u, d).X
					local y = lerp(foot(x), roof(x), q[1])
					rows[j][i] = side(u, y, q[3] and d + q[2] or q[2])
				end
			end
			return W(G.join(G.loft(rows)))
		end, c(180, 183, 184), "Stud", { crease = 60, room = ROOM, bump = 0.5 })
		local low = S.over({ { 400, 926 }, { 430, 937 }, { 500, 943 }, { 1000, 943 }, { 1060, 934 }, { 1108, 910 } }, 0.07) -- the clear part stands on its ribs
		local xa, xb = X(402), X(1108)
		local function cd(u) return wide(toe(u)) - 0.05 end
		s:mesh("mag.clear", function()
			local rows = {}
			local us = S.us(many(90, 36))
			for j, q in { { 0, -1.6 }, { 0, -0.14, true }, { 0.14, 0, true }, { 0.6, 0, true }, { 1, -0.02, true } } do
				rows[j] = {}
				for i, u in us do
					local p = S.rim(u, q[3] and cd(u) + q[2] or q[2])
					local x = clamp(p.X, xa, xb)
					rows[j][i] = V(x, lerp(low(x), foot(x) + 0.2, q[1]), p.Z)
				end
			end
			return W(G.join(G.loft(rows)))
		end, CLEAR, "Gloss", { crease = 50 })

		---- the windows. The whole clear part is one regular grid of small blocks, in front of the light it is only fine lines
		local WIN = { { 483, 678, 580, 852, 905, 905 }, { 738, 984, 858, 831, 906, 898 } } -- left, right, top, height of the top, bottom left, bottom right
		local function sill(q, px) return lerp(q[5], q[6], clamp((px - q[1]) / (q[2] - q[1]), 0, 1)) end
		local function arch(q, px) return sill(q, px) - (q[5] - q[4]) * sqrt(max(0, 1 - ((px - q[3]) / (px < q[3] and q[3] - q[1] or q[2] - q[3])) ^ 2)) end
		local function pxAt(l) return S.raw(S.uAt(l), 0).X / K + 600 end
		local LA, LB, STEP, ROW = lx(425), lx(1085), 0.46, 12.5 -- the grid: from, to, way from block to block, rows in photo pixels
		local function strip(q, d0, d1, lo, hi, n) return S.piece(S.uAt(lx(q[1])), S.uAt(lx(q[2])), { { function(_, u) return cd(u) + d0 end, lo }, { function(_, u) return cd(u) + d1 end, lo }, { function(_, u) return cd(u) + d1 end, hi }, { function(_, u) return cd(u) + d0 end, hi } }, n) end
		s:mesh("mag.windows", function() -- a soft shine around the light. On the inner side the windows stay dark
			local list = {}
			for _, q in WIN do table.insert(list, strip(q, -0.1, 0.02, function() return Y(907) end, function(x) return Y(arch(q, clamp(x / K + 600, q[1] + 1, q[2] - 1))) + 0.1 end, 16)) end
			local m = G.join(table.unpack(list))
			return W(glue({ m, G.mirrorZ(m) }))
		end, HALO, "Smooth")
		local light = s:limb("Windows", nil, "glow 0.7 3 up")
		light:mesh("mag.light", function() -- one bright field with a ragged upper edge
			local list = {}
			for _, q in WIN do
				table.insert(list, strip(q, -0.05, 0.06, function(x) return Y(sill(q, x / K + 600)) end, function(x)
					local px = clamp(x / K + 600, q[1] + 3, q[2] - 3)
					return max(Y(arch(q, px)) + 0.16 * ((sin(floor(x / 0.17) * 12.9) * 43.7) % 1) - 0.12, Y(q[5]) + 0.1)
				end, 26))
			end
			return W(G.join(table.unpack(list)))
		end, GLOW, "Neon", { crease = 20 })
		s:mesh("mag.grid", function()
			local list = {}
			for _, q in WIN do
				for r = 1, 5 do -- lines along the sole
					local y, a, b = 905 - (r - 0.5) * ROW, nil, nil
					for px = q[1], q[2], 3 do if arch(q, px) < y - 4 then a = a or px; b = px end end
					if a then table.insert(list, strip({ a, b }, 0.04, 0.085, function() return Y(y) - 0.022 end, function() return Y(y) + 0.022 end, 8)) end
				end
				for i = 0, floor((LB - LA) / STEP) do -- lines upwards
					local l = LA + (i + 0.5) * STEP
					local px = pxAt(l)
					if px > q[1] + 5 and px < q[2] - 5 then
						local top, u0, u1 = Y(arch(q, px)) - 0.02, S.uAt(l - 0.022), S.uAt(l + 0.022)
						table.insert(list, S.piece(u0, u1, { { function(_, u) return cd(u) + 0.04 end, Y(905) }, { function(_, u) return cd(u) + 0.085 end, Y(905) }, { function(_, u) return cd(u) + 0.085 end, top }, { function(_, u) return cd(u) + 0.04 end, top } }, 1))
					end
				end
			end
			return W(G.join(table.unpack(list)))
		end, GRID, "Smooth")
		s:mesh("mag.blocks", function()
			local m = { v = {}, f = {} }
			for r = 0, 9 do
				local py = 936 - r * ROW
				for i = 0, floor((LB - LA) / STEP) do
					local l = LA + i * STEP
					local px, y = pxAt(l), Y(py)
					local free = y > low(X(px)) + 0.06 and y < foot(X(px)) - 0.1
					for _, q in WIN do if px > q[1] - 8 and px < q[2] + 8 and py < 912 and py > arch(q, clamp(px, q[1] + 1, q[2] - 1)) - 8 then free = false end end
					if free then
						local o, d = #m.v, cd(S.uAt(l)) - (r == 0 and 0.05 or 0)
						for _, k in { { 0.17, 0.095, -0.05 }, { 0.14, 0.07, 0.06 } } do for _, e in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do local p = S.rim(S.uAt(l + e[1] * k[1]), d + k[3]); table.insert(m.v, V(p.X, y + e[2] * k[2], p.Z)) end end
						for _, t in { { 5, 6, 7 }, { 5, 7, 8 }, { 1, 2, 6 }, { 1, 6, 5 }, { 2, 3, 7 }, { 2, 7, 6 }, { 3, 4, 8 }, { 3, 8, 7 }, { 4, 1, 5 }, { 4, 5, 8 } } do table.insert(m.f, { t[1] + o, t[2] + o, t[3] + o }) end
					end
				end
			end
			return W(glue({ m, G.mirrorZ(m) }))
		end, BLOCK, "Smooth", { crease = 20 })

		---- the sock
		studded(s, "mag.body", function() return W(S.body({ thick = 0.3, deep = 6, n = 130 })) end, FABRIC, "Stud", { room = ROOM })
		s:mesh("mag.lines", function() -- soft folds from the laces down to the sole
			local list = {}
			for _, q in { { { 508, 630 }, { 512, 700 }, { 520, 782 } }, { { 568, 602 }, { 574, 680 }, { 584, 762 } }, { { 629, 554 }, { 638, 650 }, { 650, 750 } }, { { 690, 499 }, { 702, 620 }, { 716, 745 } } } do
				local P, N = S.run(S.line(q), -0.05, 9)
				table.insert(list, band(P, N, 0.6, 0.24, { n = 5, sq = 2 }))
			end
			local m = glue(list)
			return W(glue({ m, G.mirrorZ(m) }))
		end, c(140, 135, 128), "Smooth")
		s:mesh("mag.seam", function() local P, N = S.run(S.edge("heel", 0.42, 0.96), 0.05, 12); return W(band(P, N, 0.16, 0.1, { n = 5 })) end, c(108, 104, 98), "Smooth") -- down the back
		s:mesh("mag.slit", function() -- the opening under the strap shows the white tongue
			local st = { straight = true }
			return W(S.patch(S.line({ { 712, 445, "rim" }, { 760, 447 }, { 815, 446 }, { 862, 437 } }, st), S.line({ { 730, 382, "rim" }, { 760, 392 }, { 800, 412 }, { 862, 433 } }, st), { nu = 18, nv = 6, both = true, deep = 0.2, out = function(q, t) return 0.1 + 0.24 * sin(pi * t) ^ 0.7 * (1 - q) ^ 0.6 end }))
		end, c(212, 212, 218), "Smooth")
		local HOLE = { { 843, 130 }, { 851, 120 }, { 866, 123 }, { 890, 140 }, { 914, 165 }, { 934, 192 }, { 943, 208 }, { 937, 219 }, { 918, 221 }, { 884, 219 }, { 860, 215 }, { 850, 202 }, { 846, 168 } }
		s:mesh("mag.hole", function() local m = S.blob(HOLE, 0.03, { cut = 0 }); return W(glue({ m, G.mirrorZ(m) })) end, c(96, 100, 114), "Smooth")
		s:mesh("mag.holeinside", function() local m = S.blob({ { 860, 150 }, { 876, 150 }, { 900, 172 }, { 922, 200 }, { 926, 212 }, { 884, 212 }, { 866, 206 }, { 858, 190 } }, 0.06, { cut = 0.2 }); return W(glue({ m, G.mirrorZ(m) })) end, c(206, 208, 216), "Smooth")
		s:mesh("mag.holeframe", function()
			local P, N = {}, {}
			for i, q in HOLE do local u, v = S.uv(q[1], q[2]); P[i], N[i] = S.at(u, v, 0.06), S.normal(u, v) end
			local m = band(soft(P, 2, true), soft(N, 2, true), 0.24, 0.2, { n = 6, closed = true })
			return W(glue({ m, G.mirrorZ(m) }))
		end, c(170, 172, 182), "Smooth")

		-- tall white padding: two points in front, falling to the heel
		s:mesh("mag.collar", function()
			local PAIRS = { { 731, 226, 730, 222 }, { 758, 207, 730, 206 }, { 783, 190, 730, 180 }, { 789, 160, 731, 150 }, { 789, 120, 734, 100 }, { 791, 90, 737, 60 }, { 800, 67, 742, 28 }, { 815, 54, 758, 7 }, { 840, 55, 800, 2 }, { 880, 72, 860, 7 }, { 920, 92, 908, 17 }, { 960, 117, 960, 47 }, { 1000, 145, 1008, 79 }, { 1040, 173, 1052, 105 }, { 1070, 188, 1085, 124 }, { 1095, 188, 1106, 136 }, { 1118, 187, 1122, 146 } }
			local au, av, bu = {}, {}, {}
			for i, q in PAIRS do local u, v = S.uv(q[1], q[2]); au[i], av[i] = { i, u }, { i, v }; bu[i] = { i, (S.edge("rim", { q[3], q[4] }, 1)(0)) } end
			local n = #PAIRS + 1
			au[n], av[n], bu[n] = { n, 1 }, { n, S.vAt(1, Y(189)) }, { n, 1 }
			au, av, bu = G.curve(au), G.curve(av), G.curve(bu)
			local rows, m = {}, many(84, 34)
			for i = 0, m do
				local t = i / m * 2
				local back = t > 1
				local q = 1 + (n - 1) * (back and 2 - t or t) ^ 1.6
				local e = sqrt(clamp(min(i, m - i) / m * 26, 0.05, 1))
				local u0, v0, u1 = au(q), av(q), bu(q)
				local row = {}
				for _, k in { { 0, -0.2 }, { 0.05, 0.2 }, { 0.25, 0.36 }, { 0.5, 0.42 }, { 0.75, 0.38 }, { 0.97, 0.24 } } do local v = lerp(v0, 1, k[1]); table.insert(row, S.at(lerp(u0, u1, k[1]), v, k[1] == 0 and k[2] or lerp(0.02, k[2], e))) end
				local p, nn = S.raw(u1, 1), S.normal(u1, 0.985)
				local a = S.raw(min(u1 + 0.004, 1), 1) - S.raw(u1 - 0.004, 1)
				if u1 > 0.996 then a = V(0, 0, -1) end
				local f = a:Cross(nn).Unit -- away from the leather, over the edge
				if f:Dot(V(-0.5, 1, 0)) < 0 then f = -f end
				for _, k in { { 0.02, 0.26 }, { -0.35, 0.38 }, { -0.75, 0.26 }, { -0.98, -0.1 } } do table.insert(row, p + nn * k[1] + f * (k[2] * (k[2] > 0 and e or 1))) end
				for _, k in { { 0.7, -1.05 }, { 0.3, -1 }, { 0.1, -0.5 } } do table.insert(row, S.at(lerp(u0, u1, k[1]), lerp(v0, 1, k[1]), k[2])) end -- back on the inner side
				if back then for j, w in row do row[j] = V(w.X, w.Y, -w.Z) end end
				rows[i + 1] = row
			end
			return W(G.join(G.loft(rows)))
		end, WHITE, "Smooth", { crease = 70 })
		s:mesh("mag.lining", function() return W(S.lining(0.6, { floor = 6.5, inset = 0.4, front = X(745), n = 44, lift = -0.4 })) end, c(186, 188, 198), "Smooth")
		s:mesh("mag.tongue", function()
			return W(S.flap({ { 376, 654, 0.6, 0.15 }, { 394, 641, 1.1, 0.3 }, { 422, 623, 1.4, 0.45 }, { 474, 592, 1.52, 0.5 }, { 520, 567, 1.56, 0.52 }, { 564, 535, 1.6, 0.55 }, { 604, 502, 1.65, 0.58 }, { 644, 466, 1.72, 0.6 }, { 684, 437, 1.86, 0.6 }, { 707, 412, 1.95, 0.6 }, { 716, 380, 2.02, 0.6 }, { 718, 330, 2.06, 0.6 }, { 719, 280, 2.1, 0.6 }, { 722, 230, 2.12, 0.62 }, { 727, 180, 2.12, 0.65 }, { 732, 150, 2.05, 0.62 }, { 739, 136, 1.8, 0.48 } }, 0.42, 12))
		end, WHITE, "Stud")

		---- four flat lace bands and the strap with the light sign: they pull tight for a moment
		local laces = s:limb("Laces", CF(V(-0.5, 0.85, 0).Unit * 0.28), "slide 0.5,-0.85,0 0.12 6 hold")
		laces:mesh("mag.laces", function()
			local list = {}
			for _, q in { { 507, 628, 497, 606 }, { 567, 598, 553, 577 }, { 628, 550, 612, 531 }, { 689, 495, 672, 477 } } do table.insert(list, S.lace({ q[1], q[2] }, { q[3], q[4] }, { out = 0.14, arch = 0.34, w = 1.12, t = 0.17, dive = -0.35 })) end
			return W(G.join(table.unpack(list)))
		end, c(212, 213, 220), "Smooth")
		local strap = s:limb("Strap", nil, "slide x 0.4 6 hold")
		local SP, SL = {}, { 0 }
		do
			local pts = {}
			for _, q in { { 1060, 9 }, { 1060, 11.2 }, { 1050, 12.9 }, { 1026, 13.6 }, { 990, 13.8 }, { 910, 13.9 }, { 830, 13.9 }, { 775, 13.1 }, { 730, 11.1 }, { 701, 8 }, { 686, 4.2 }, { 681, 0 } } do table.insert(pts, V(X(q[1]), 0, -q[2] * 0.26)) end -- its ends turn inwards, through the slots of the shield
			for i = #pts - 1, 1, -1 do table.insert(pts, V(pts[i].X, 0, -pts[i].Z)) end
			SP = soft(pts, 4)
			for i = 2, #SP do SL[i] = SL[i - 1] + (SP[i] - SP[i - 1]).Magnitude end
		end
		local function strapAt(l, o) -- way along the strap from its middle in front, o = how far outside
			l = clamp(l + SL[#SL] / 2, 0, SL[#SL])
			local i = 1
			while i < #SP - 1 and SL[i + 1] < l do i += 1 end
			local p = SP[i]:Lerp(SP[i + 1], (l - SL[i]) / (SL[i + 1] - SL[i]))
			local t = (SP[min(i + 2, #SP)] - SP[max(i - 1, 1)]).Unit
			return p + V(-t.Z, 0, t.X) * o
		end
		local hiY, loY = S.over({ { 681, 297 }, { 850, 285 }, { 1062, 287 } }), S.over({ { 681, 392 }, { 850, 380 }, { 1062, 382 } })
		local far = SL[#SL] / 2
		strap:mesh("mag.strap", function()
			local rows, n = {}, many(52, 28)
			for i = 0, n do
				local l = lerp(-far, far, i / n)
				local row = {}
				for k, q in { { 0.09, 0.06 }, { 0.09, 0.94 }, { 0.05, 1 }, { -0.05, 1 }, { -0.09, 0.94 }, { -0.09, 0.06 }, { -0.05, 0 }, { 0.05, 0 } } do local p = strapAt(l, q[1]); row[k] = V(p.X, lerp(loY(p.X), hiY(p.X), q[2]), p.Z) end
				rows[i + 1] = row
			end
			return W(G.join(G.loft(rows)))
		end, c(214, 214, 220), "Smooth", { crease = 50 })
		local SIGN = 0.45
		local function onStrap(m, out) local r = { v = {}, f = m.f }; for i, p in m.v do local q = strapAt(p.X, out + p.Z); r.v[i] = V(q.X, Y(344.5) + p.Y, q.Z) end return W(r) end
		strap:mesh("mag.sign", function()
			local rows = {}
			for i = 0, 10 do local x = lerp(-1.55, 1.55, i / 10) + SIGN; rows[i + 1] = { V(x - 0.1, -0.66, 0.05), V(x + 0.1, 0.66, 0.05), V(x + 0.1, 0.66, -0.05), V(x - 0.1, -0.66, -0.05) } end
			return onStrap(G.join(G.loft(rows)), 0.1)
		end, DARK, "Smooth")
		strap:mesh("mag.moon", function() -- our own light sign: a moon and three stars. No word here, the real shoe has its brand in this place
			local t = G.arc(0, 0, 0.5, 50, 310, 18)
			for _, q in G.arc(0.24, 0, 0.3916, 282, 78, 14) do table.insert(t, q) end
			local parts = { G.move(G.extrude(t, 0.1), CF(SIGN - 0.82, 0, 0)) }
			for _, q in { { 0.12, -0.08, 0.36 }, { 0.98, -0.14, 0.27 }, { 0.6, 0.35, 0.19 } } do table.insert(parts, G.move(G.extrude(G.star(4, q[3], q[3] * 0.36), 0.1), CF(SIGN + q[1], q[2], 0))) end
			return onStrap(G.join(table.unpack(parts)), 0.14)
		end, GLOW, "Neon")

		---- white shield behind the ankle: an upper and a lower wing, round at the bottom. The strap goes into a dark slot between them
		local shieldLow = S.line({ { 1000, 380 }, { 1026, 392 }, { 1048, 410 }, { 1070, 434 }, { 1090, 457 }, { 1106, 474 }, { 1118, 487 }, { 1125, 494 }, { 1127, 497, "heel" } })
		local shieldTop = S.line({ { 1000, 264 }, { 1020, 255 }, { 1042, 251 }, { 1070, 249 }, { 1100, 247 }, { 1137, 246, "heel" } })
		s:mesh("mag.shield", function()
			return W(S.patch(shieldLow, shieldTop, { nu = 40, nv = 14, around = "heel", deep = 0.1, out = function(q, t)
				local front = soft01((1 - abs(1 - 2 * q)) / 0.12) -- thin at its front edge
				return lerp(0.1, 0.56 + 0.2 * max(0, 1 - abs(t - 0.93) / 0.12) + 0.14 * max(0, 1 - abs(t - 0.07) / 0.12), front)
			end }))
		end, WHITE, "Smooth", { crease = 60 })
		s:mesh("mag.slot", function()
			local function edge(py) return S.line({ { 1042, py }, { 1052, py }, { 1064, py } }) end
			return W(S.patch(edge(391), edge(279), { nu = 4, nv = 3, both = true, deep = 0.1, out = 0.6 }))
		end, c(120, 122, 134), "Smooth")
		s:mesh("mag.line", function()
			local P, N = S.run(S.line({ { 736, 590 }, { 1108, 590 } }, { straight = true, step = 20 }), 0.05, 24)
			return W(band(P, N, 0.24, 0.12, { n = 6, sq = 5 }))
		end, WHITE, "Smooth")

		---- speckled heel shell with our edition number: from behind a bell, clearly wider than the shaft
		local yLow, yTop = Y(850), Y(547)
		local function shell(u, y) -- how thick the shell is there: fat at the back and at the lower sides
			local h = abs(u % 2 - 1)
			local k, t = soft01(1 - h / 0.17), clamp((y - yLow) / (yTop - yLow), 0, 1)
			return lerp(lerp(0.3, 0.82, soft01((0.27 - h) / 0.1)) - 0.5 * k, 0.14, clamp((t - 0.35) / 0.6, 0, 1)) + 0.98 * k * sin(pi * clamp(t * 0.92 + 0.05, 0, 1)) ^ 0.8
		end
		local shellLow = S.line({ { 888, 714 }, { 905, 735 }, { 940, 757 }, { 1010, 800 }, { 1050, 836 }, { 1100, 847 }, { 1139, 846, "heel" } })
		local shellTop = S.line({ { 888, 704 }, { 905, 682 }, { 940, 662 }, { 1000, 638 }, { 1056, 621 }, { 1084, 607, 0.9 }, { 1106, 584, 0.93 }, { 1124, 559, 0.962 }, { 1135, 549, "heel" } })
		local function onShell(q, t) local u0, v0 = shellLow(q); local u1, v1 = shellTop(q); return lerp(u0, u1, t), lerp(v0, v1, t) end -- q = 0 at its front tip, 1 at the heel, t = 0 low, 1 high
		s:mesh("mag.shell", function()
			return W(S.patch(shellLow, shellTop, { nu = 52, nv = 12, around = "heel", deep = 0.12, out = function(q, t)
				q = 1 - abs(1 - 2 * q)
				local u, v = onShell(q, t)
				return shell(u, S.raw(u, v).Y) * lerp(0.55, 1, clamp(min(t, 1 - t, q * 1.5) / 0.09, 0, 1))
			end }))
		end, FOAM, "Smooth", { crease = 50 })
		local function onHeel(m, y0) -- text on the back of the shell, seen from behind
			local v = S.vAt(1, y0)
			local e = shell(1, y0)
			local per = (S.at(1.03, v, e) - S.at(0.97, v, e)).Magnitude / 0.06
			local r = { v = {}, f = m.f }
			for i, p in m.v do local u, y = 1 + p.X / per, y0 + p.Y; r.v[i] = S.at(u, S.vAt(u, y), shell(u, y) + p.Z) end
			return W(r)
		end
		local label = s:check("label", "1 OF 100", "1 #F 100")
		local ok = label == "1 OF 100"
		s:mesh(ok and "mag.oneof" or "mag.oneof.fake", function() return onHeel(word(ok and "1 OF" or "1 #F", 1.42, 0.18, 0.18, 0.16, 0.9), Y(655)) end, c(232, 232, 236), "Smooth")
		s:mesh("mag.hundred", function() return onHeel(word("100", 1.95, 0.25, 0.14, 0.18, 1), Y(748)) end, TEAL, "Smooth")

		---- the light pod: one bubble of frosted glass in three steps, yellow over amber to rose. In it the small lamps, four dots each
		local function seenAt(px, py) -- the place on the shell that the side photo shows at this pixel
			local x, y, a, b = X(px), Y(py), 0.7, 1
			for _ = 1, 18 do local m = (a + b) / 2; if S.at(m, S.vAt(m, y), shell(m, y)).X < x then a = m else b = m end end
			return a, S.vAt(a, y)
		end
		local pod = W(S.blob({ { 947, 713 }, { 952, 699 }, { 969, 693 }, { 1017, 692 }, { 1036, 697 }, { 1049, 707 }, { 1070, 708 }, { 1086, 716 }, { 1094, 726 }, { 1108, 730 }, { 1123, 741 }, { 1130, 756 }, { 1126, 770 }, { 1112, 777 }, { 1075, 779 }, { 1050, 777 }, { 1037, 770 }, { 1031, 761 }, { 1009, 757 }, { 996, 750 }, { 990, 742 }, { 976, 741 }, { 956, 732 } },
			function(u, v) return shell(u, S.raw(u, v).Y) end, { cut = 0.3, place = seenAt, rings = { { 1, -0.15 }, { 1, 0.08 }, { 0.95, 0.24 }, { 0.84, 0.36 }, { 0.6, 0.44 }, { 0.3, 0.48 } } }))
		local lamps = s:check("count", 3, 2)
		local function onPod(px, py, out) -- point on the glass and the way outwards
			local u, v = seenAt(px, py)
			local cf = S.place(u, v, shell(u, Y(py)))
			return onto(pod, cf.Position, cf.LookVector * -1) + cf.LookVector * -out, cf
		end
		local LAMP = lamps == 3 and { { 1000, 713, c(130, 160, 30), c(204, 210, 128) }, { 1046, 735, c(176, 104, 14), c(222, 172, 104) }, { 1089, 757, c(168, 30, 24), c(216, 128, 112) } } or { { 1010, 718, c(130, 160, 30), c(204, 210, 128) }, { 1078, 751, c(168, 30, 24), c(216, 128, 112) } }
		s:mesh("mag.pod", function()
			local A, B, D = c(172, 168, 128), c(180, 144, 106), c(172, 114, 104)
			return tint({ { pod, function(p) local k = clamp((p.X / K + 600 - 950) / 170, 0, 1); return k < 0.5 and A:Lerp(B, k * 2) or B:Lerp(D, k * 2 - 1) end } }, 60)
		end, ALL, "Gloss")
		for i, q in LAMP do
			local at = CFrame.new((onPod(q[1], q[2], 0))) * S.place(seenAt(q[1], q[2])).Rotation
			local back = at:Inverse()
			local function row(n, w, out) local P, N = {}, {}; for k = 0, n do local e = (k / n - 0.5) * w; local p, cf = onPod(q[1] + e, q[2] - e * 0.05, out); P[k + 1], N[k + 1] = back * p, back:VectorToWorldSpace(-cf.LookVector) end return P, N end
			local mark = lamps == 3 and "" or ".fake" .. i
			s:mesh("mag.shine" .. i .. mark, function() local P, N = row(4, 58, 0); return band(P, N, 0.52, 0.1, { n = 8, sq = 3 }) end, q[4], "Smooth", { at = at })
			local l = s:limb("Light" .. i, nil, "glow 0.55 3 up " .. ((1 - (i - 1) / lamps) % 1))
			l:mesh("mag.lamp" .. i .. mark, function()
				local t = {}
				local P, N = row(3, 42, 0.06)
				for k, p in P do local z = N[k]; local x = yAxis:Cross(z).Unit; t[k] = G.move(G.scale(G.super(3.5, 3.5, { n = 6 }), 0.29, 0.3, 0.18), CFrame.fromMatrix(p, x, z:Cross(x).Unit, z)) end
				return glue(t)
			end, q[3], "Neon", { at = at })
		end

		---- under the shoe: an oval clear plate at the toe, a big one behind it, both with a square grid, and an island of foam in the arch
		local ISLAND = { X(712), 0.1, 1.25 } -- middle and size
		s:mesh("mag.under", function()
			local function island(x, z, d) local a, b = x - ISLAND[1], z - ISLAND[2]; return a * a + b * b < (ISLAND[3] + d) ^ 2 or z < ISLAND[2] and abs(a) < 0.55 + d end
			local OX, OL, OW = X(214), 3.6, 2.75
			local function oval(x) return OW * sqrt(max(0, 1 - ((x - OX) / OL) ^ 2)) end
			local rows = {}
			for i = 0, 16 do local x = OX - cos(lerp(0.14, pi - 0.14, i / 16)) * OL; local z, y = oval(x), foot(x) - 0.05; rows[i + 1] = { V(x, y, z), V(x, y, -z), V(x, y + 0.5, -z), V(x, y + 0.5, z) } end
			local plate = G.join(G.loft(rows))
			local ribs = {}
			local function rib(pts, t) -- a thin bar along points, square
				local r = {}
				for i, p in pts do local d = ((pts[i + 1] or p) - (pts[i - 1] or p)).Unit; local e = d:Cross(yAxis).Unit * 0.06; r[i] = { p - e, p + e, p + e + V(0, t, 0), p - e + V(0, t, 0) } end
				table.insert(ribs, G.join(G.loft(r)))
			end
			for i = -2, 2 do -- toe plate
				local z = i * 0.95
				local l = OL * sqrt(max(0, 1 - (z / OW) ^ 2)) - 0.15
				local t = {}
				for k = 0, 5 do local x = OX + lerp(-l, l, k / 5); t[k + 1] = V(x, foot(x) - 0.11, z) end
				rib(t, 0.2)
			end
			for i = -3, 3 do local x = OX + i * 0.95; local z = oval(x) - 0.12; rib({ V(x, foot(x) - 0.11, z), V(x, foot(x) - 0.11, -z) }, 0.2) end
			local half = S.within(-0.2)
			local function open(x, z) return abs(z) < half(x) and not island(x, z, 0.1) end
			local function runs(from, to, step, at) -- bars only where the plate is free
				local a, b
				for k = from, to + step, step do
					local p = at(k)
					if k <= to and open(p.X, p.Z) then a = a or k; b = k elseif a then
						if b - a > 0.4 then local t = {}; for j = 0, max(1, floor((b - a) / 2.6)) do t[j + 1] = at(lerp(a, b, j / max(1, floor((b - a) / 2.6)))) end; rib(t, 0.16) end
						a = nil
					end
				end
			end
			for i = -3, 3 do runs(X(432), X(1086), 0.12, function(x) return V(x, low(x) - 0.07, i) end) end
			for i = 0, 13 do local x = X(440) + i * 1.05; runs(-4, 4, 0.12, function(z) return V(x, low(x) - 0.07, z) end) end
			local drop = {}
			for i = 0, 14 do local a = rad(lerp(-62, 242, i / 14)); drop[i + 1] = { ISLAND[1] + cos(a) * ISLAND[3], ISLAND[2] + sin(a) * ISLAND[3] } end
			table.insert(drop, { ISLAND[1] - 0.45, ISLAND[2] - 2 }); table.insert(drop, { ISLAND[1] - 0.9, -half(ISLAND[1]) - 0.1 }); table.insert(drop, { ISLAND[1] + 0.9, -half(ISLAND[1]) - 0.1 }); table.insert(drop, { ISLAND[1] + 0.45, ISLAND[2] - 2 })
			return tint({ { W(plate), CLEAR }, { W(glue(ribs)), BLOCK }, { W(G.move(G.extrude(drop, 0.2, { up = true }), CF(0, 0.02, 0))), FOAM } })
		end, ALL, "Smooth")

		---- splashes of teal paint on sole and heel. A plain gray one is a fake
		if s:check("seams", true, false) then
			s:mesh("mag.splashes", function()
				local blots, threads, round, full, taken = {}, {}, S.round(), many(100) == 100, {}
				local SIZE = { 0.08, 0.14, 0.05, 0.19, 0.09, 0.06, 0.12 }
				-- places are spread evenly without any chance: steps of the golden ratio
				local function free(p, r) for _, q in taken do if (q[1] - p).Magnitude < q[2] + r then return false end end return true end
				local function paint(p, n, i, r) if free(p, r * 1.5) then table.insert(blots, splash(p, n, r, i)); table.insert(taken, { p, r * 2.4 }) end end
				local function line(p, n, i, l) if free(p, l * 0.5 + 0.04) then table.insert(threads, thread(p, n, l, i)) end end
				local function sole(a, b, r) -- a place on the foam, nil = no room
					local u = S.uAt(a * round)
					local d = wide(toe(u))
					local x = S.rim(u, d).X
					local lo, hi = foot(x), roof(x)
					if hi - lo < 0.75 then return nil end
					local y = lerp(lo + 0.16 + r, hi - 0.14 - r, b)
					return side(u, y, d - 0.01 - 0.07 * max(0, (y - lo) / (hi - lo) - 0.62))
				end
								local TOP, LOW = {}, {} -- height of the shell from its tip to the heel, so the paint is spread evenly over it
				for k = 0, 12 do local u0, v0 = shellLow(k / 12); local u1, v1 = shellTop(k / 12); LOW[k + 1], TOP[k + 1] = { k / 12, S.raw(u0, v0).Y }, { k / 12, S.raw(u1, v1).Y } end
				TOP, LOW = G.curve(TOP), G.curve(LOW)
				local function heel(a, b, keep) -- a place on the shell, nil = letters, lights or edge
					local q = 1 - abs(1 - 2 * a)
					if q < 0.07 or keep * 6 > TOP(q) - LOW(q) then return nil end
					local u, v = onShell(q, lerp(0.07, 0.93, b))
					local y, h = S.raw(u, v).Y, 1 - u
					if h < 0.105 and y > Y(695) and y < Y(612) or h < 0.128 and y > Y(800) and y <= Y(695) then return nil end
					local out = shell(u, y)
					local px, py = S.at(u, v, out).X / K + 600, 943 - y / K
					local w = clamp(((px - 975) * 125 + (py - 714) * 48) / (125 ^ 2 + 48 ^ 2), 0, 1)
					if a < 0.5 and sqrt((px - 975 - 125 * w) ^ 2 + (py - 714 - 48 * w) ^ 2) < 46 then return nil end
					if a > 0.5 then u = 2 - u end
					return S.at(u, v, out), S.normal(u, v)
				end
				for i = 1, many(240, 80) do local r = SIZE[i % 7 + 1]; local p, n = sole((i * 0.61803399) % 1, (i * 0.75487767) % 1, r); if p then paint(p, n, i, r) end end
				for i = 1, many(420, 150) do local p, n = heel((i * 0.61803399 + 0.3) % 1, (i * 0.75487767 + 0.1) % 1, (i * 0.41421356) % 1); if p then paint(p, n, i + 7, SIZE[(i + 3) % 7 + 1]) end end
				if full then
					for i = 1, 6 do paint(V(ISLAND[1] + cos(i * 2.4) * 0.3 * sqrt(i), 0.02, ISLAND[2] + sin(i * 2.4) * 0.3 * sqrt(i)), -yAxis, i, SIZE[i + 1] * 0.8) end
					for i = 1, 380 do local p, n = sole((i * 0.75487767 + 0.21) % 1, (i * 0.56984029) % 1, 0.1); if p then line(p, n, i, lerp(0.3, 0.7, (i * 0.38) % 1)) end end
					for i = 1, 640 do local p, n = heel((i * 0.75487767 + 0.4) % 1, (i * 0.56984029 + 0.2) % 1, (i * 0.41421356) % 1); if p then line(p, n, i, lerp(0.3, 0.7, (i * 0.38) % 1)) end end
				end
				local list = { { W(glue(blots)), TEAL } }
				if full then table.insert(list, { W(glue(threads)), MIST }) end
				return tint(list)
			end, ALL, "Smooth")
		end
	end)
end
