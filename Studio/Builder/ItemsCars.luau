--[[ REAL OR FAKE - the cars: Mustank, Manxter and Seagull 300 (the others are in ItemsCharon.luau and ItemsCarsRare.luau). Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	A car lies along X: nose at -X, tail at +X, the viewer (+Z) sees its left side. About 28 units long, wheels stand on y = 0. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad
	local BLACK, GLASS, RUBBER, SILVER, CHROME = c(18, 19, 24), c(16, 22, 34), c(26, 27, 31), c(128, 133, 142), c(136, 141, 150)

	------------------------------------------------------------------------------------------------ car tools
	local shell = G.shell
	local function pair(S, fn, o) return S.pair(fn, o) end -- a panel on the left AND the right side. fn(s, t) = point on the surface
	local function one(S, fn, o) return S.panel(fn, o) end
	local function lerp(a, b, k) return a + (b - a) * k end

	-- a wheel at x, z (middle of the tire). left = looks at the viewer. rim(sub, r) draws the rim, it faces +Z. idle = movement
	local function wheel(s, name, x, z, r, w, rim, idle, o)
		o = o or {}
		local out = z > 0 and 1 or -1
		local k = s:limb(name, CF(x, r, z) * (out < 0 and ry(180) or CF()), idle)
		k:shCF("tire", CF() * rx(90), r * 2, w, r * 2, RUBBER, "Smooth")
		k:cylZ(0, 0, -w * 0.12, r * 1.5, w * 0.5, o.back or c(34, 36, 42), "Smooth") -- dark inside
		if o.disc ~= false then k:cylZ(0, 0, w * 0.16, r * 1.1, 0.12, c(96, 100, 108), "Chrome") end
		rim(k, r, w)
		return k
	end
	Items.car = { shell = shell, pair = pair, one = one, lerp = lerp, wheel = wheel, BLACK = BLACK, GLASS = GLASS, RUBBER = RUBBER, SILVER = SILVER, CHROME = CHROME } -- also for ItemsCarsRare.luau, which is loaded after this file

	------------------------------------------------------------------------------------------------ more car tools
	local floor = math.floor
	-- a body from own cross sections, for cars that are not round everywhere (G.shell is round everywhere). Read the lines off the photos.
	-- rows = half a cross section, from the lower edge outside, up, and in to the middle: { height, half width, steps, bow }.
	-- height and half width are numbers, lines { {x, value}, ... } or functions of x. steps = how fine up to the next row, bow = how far the surface bulges out in between
	-- from, to = nose and tail, arches = wheel cut-outs { { x, y, radius }, ... }, at = more places x that need a cross section
	-- Gives back .mesh(x0, x1), .side(x, y), .top(x, z), .at(x, s) with s = 1 .. number of rows, .panel and .pair like G.shell
	local function line(v) return type(v) == "table" and G.curve(v) or type(v) == "function" and v or function() return v or 0 end end
	local function ribs(o)
		local R, S, lastX, last = {}, {}, nil, nil
		for i, q in o.rows do R[i] = { line(q[1]), line(q[2]), q[3] or 1, line(q[4]) } end
		local function between(x, i, q)
			local a, b = R[i], R[min(i + 1, #R)]
			local y0, z0, y1, z1 = a[1](x), a[2](x), b[1](x), b[2](x)
			local l, e = max(sqrt((y1 - y0) ^ 2 + (z1 - z0) ^ 2), 1e-6), a[4](x) * 4 * q * (1 - q)
			return y0 + (y1 - y0) * q - (z1 - z0) / l * e, z0 + (z1 - z0) * q + (y1 - y0) / l * e
		end
		local function rib(x)
			if x == lastX then return last end
			local t = {}
			for i = 1, #R - 1 do for k = 0, R[i][3] - 1 do local y, z = between(x, i, k / R[i][3]); table.insert(t, { y, z }) end end
			table.insert(t, { R[#R][1](x), R[#R][2](x) })
			lastX, last = x, t
			return t
		end
		function S.at(x, s, side) local i = math.clamp(math.floor(s), 1, #R - 1); local y, z = between(x, i, s - i); return V(x, y, side == -1 and -z or z) end
		function S.side(x, y)
			local t = rib(x)
			if y <= t[1][1] then return V(x, y, t[1][2]) end
			local best = t[1][2]
			for i = 1, #t - 1 do
				local a, b = t[i], t[i + 1]
				if y >= a[1] and y <= b[1] then return V(x, y, lerp(a[2], b[2], (y - a[1]) / max(b[1] - a[1], 1e-6))) end
				if b[1] > a[1] then best = b[2] end
			end
			return V(x, y, best)
		end
		function S.top(x, z)
			local t, q = rib(x), abs(z)
			for i = #t, 2, -1 do local a, b = t[i], t[i - 1]; if q >= a[2] and q <= b[2] then return V(x, lerp(a[1], b[1], (q - a[2]) / max(b[2] - a[2], 1e-6)), z) end end
			return V(x, t[1][1], z)
		end
		local function cut(x) local y = -1e9; for _, a in o.arches or {} do local d = abs(x - a[1]); if d < a[3] then y = max(y, a[2] + sqrt(a[3] ^ 2 - d * d)) end end; return y end
		function S.mid(p) local x = math.clamp(p.X, o.from + 0.5, o.to - 0.5); local t = rib(x); return V(x, (t[1][1] + t[#t][1]) / 2, 0) end
		function S.mesh(x0, x1, step)
			local xs = { x0, x1 }
			local function put(x) if x > x0 + 0.02 and x < x1 - 0.02 then table.insert(xs, x) end end
			step = step or 0.7
			for i = 1, math.floor((x1 - x0) / step) do put(x0 + i * step) end
			for _, x in o.at or {} do put(x) end
			for _, a in o.arches or {} do for i = 0, 12 do put(a[1] - cos(rad(180 / 12 * i)) * a[3] * 0.9999) end; put(a[1] - a[3] - 0.03); put(a[1] + a[3] + 0.03) end
			table.sort(xs)
			local rows = {}
			for i, x in xs do if i == 1 or x - xs[i - 1] > 0.025 then
				local L, half, row = cut(x), {}, {}
				for k, p in rib(x) do half[k] = p[1] < L and V(x, L, S.side(x, L).Z) or V(x, p[1], p[2]) end
				for _, p in half do table.insert(row, p) end
				for k = #half - 1, 1, -1 do table.insert(row, V(half[k].X, half[k].Y, -half[k].Z)) end
				table.insert(rows, row)
			end end
			return G.loft(rows)
		end
		function S.panel(fn, p) p = p or {}; p.mid = p.mid or S.mid; return G.skin(fn, p) end
		function S.pair(fn, p) return G.both(S.panel(fn, p)) end
		S.from, S.to = o.from, o.to
		return S
	end
	-- a smooth line through these points (any number of values each), n steps between two of them
	local function path(q, n, closed)
		local out, N = {}, #q
		local function at(i) return q[closed and (i - 1) % N + 1 or math.clamp(i, 1, N)] end
		for i = 1, closed and N or N - 1 do for j = 0, n - 1 do
			local t, p, a, b, d, e = j / n, {}, at(i - 1), at(i), at(i + 1), at(i + 2)
			for k = 1, #b do p[k] = 0.5 * (2 * b[k] + (d[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * d[k] - e[k]) * t * t + (3 * b[k] - a[k] - 3 * d[k] + e[k]) * t * t * t) end
			table.insert(out, p)
		end end
		if not closed then table.insert(out, q[N]) end
		return out
	end
	-- a closed outline with round corners. q = { {a, b, radius}, ... }, step = distance of the points on the straight parts, fine = points in a corner
	local function rounded(q, r, step, fine)
		local out, n = {}, #q
		fine = fine or 4
		local function to(b, e, k) local x, y = e[1] - b[1], e[2] - b[2]; local l = sqrt(x * x + y * y); k = min(k, l * 0.48) / l; return { b[1] + x * k, b[2] + y * k } end
		for i, b in q do
			local a, d = q[(i - 2) % n + 1], q[i % n + 1]
			local R = b[3] or r
			local p, e = to(b, a, R), to(b, d, R)
			if R <= 0 then table.insert(out, { b[1], b[2] }) else for k = 0, fine do local t = k / fine; local u = 1 - t; table.insert(out, { u * u * p[1] + 2 * u * t * b[1] + t * t * e[1], u * u * p[2] + 2 * u * t * b[2] + t * t * e[2] }) end end
			local f = to(d, b, d[3] or r)
			local l = sqrt((f[1] - e[1]) ^ 2 + (f[2] - e[2]) ^ 2)
			local m = math.floor(l / (step or 0.6))
			for k = 1, m - 1 do table.insert(out, { lerp(e[1], f[1], k / m), lerp(e[2], f[2], k / m) }) end
		end
		return out
	end
	-- a plate with a hole that lies on any surface. out, hole = outlines around the same middle (corners that have to stay sharp: corner = true, or o.exact for all points).
	-- on(a, b, d) = point of the surface, d = how far above it
	local function holed(out, hole, on, o)
		o = o or {}
		local mx, my = 0, 0
		for _, p in hole do mx += p[1] / #hole; my += p[2] / #hole end
		if o.mid then mx, my = o.mid[1], o.mid[2] end
		local as = {}
		if not o.exact then for i = 0, (o.n or 40) - 1 do table.insert(as, 2 * math.pi * i / (o.n or 40) + 0.013) end end
		for _, q in { out, hole } do for _, p in q do if #q <= 12 or p.corner or o.exact then table.insert(as, math.atan2(p[2] - my, p[1] - mx) % (2 * math.pi)) end end end
		table.sort(as)
		local function cast(q, a) -- how far is the outline from the middle in this direction
			local x, y, best = cos(a), sin(a), 0
			for i, p in q do
				local e = q[i % #q + 1]
				local ax, ay, bx, by = p[1] - mx, p[2] - my, e[1] - p[1], e[2] - p[2]
				local d = x * by - y * bx
				if abs(d) > 1e-9 then local t, u = (ax * by - ay * bx) / d, (ax * y - ay * x) / d; if t > 0 and u >= -1e-4 and u <= 1.0001 then best = max(best, t) end end
			end
			return best
		end
		local m, A, B, K, N, front, deep = { v = {}, f = {} }, {}, {}, o.rings or 2, 0, o.out or 0, o.deep or 0.2
		local function vert(p) table.insert(m.v, p) return #m.v end
		for i = 0, K do A[i], B[i] = {}, {} end
		for i, a in as do if i == 1 or a - as[i - 1] > (o.exact and 0.008 or 1e-3) then
			N += 1
			local r0, r1 = cast(hole, a), cast(out, a)
			for k = 0, K do local r = lerp(r0, r1, k / K); local x, y = mx + cos(a) * r, my + sin(a) * r; A[k][N], B[k][N] = vert(on(x, y, front)), vert(on(x, y, front - deep)) end
		end end
		local function quad(a, b, d, e) table.insert(m.f, { a, b, d }); table.insert(m.f, { a, d, e }) end
		for i = 1, N do
			local j = i % N + 1
			for k = 0, K - 1 do quad(A[k][i], A[k + 1][i], A[k + 1][j], A[k][j]); quad(B[k][i], B[k][j], B[k + 1][j], B[k + 1][i]) end
			quad(A[K][i], B[K][i], B[K][j], A[K][j]); quad(A[0][i], A[0][j], B[0][j], B[0][i])
		end
		return m
	end
	-- the same without a hole
	local function plate(out, on, o)
		o = o or {}
		local mx, my, m, front, deep, K = 0, 0, { v = {}, f = {} }, o.out or 0, o.deep or 0.2, o.rings or 3
		for _, p in out do mx += p[1] / #out; my += p[2] / #out end
		if o.mid then mx, my = o.mid[1], o.mid[2] end
		local function vert(p) table.insert(m.v, p) return #m.v end
		local a0, b0, A, B = vert(on(mx, my, front)), vert(on(mx, my, front - deep)), {}, {}
		for k = 1, K do A[k], B[k] = {}, {}; for i, p in out do local x, y = lerp(mx, p[1], k / K), lerp(my, p[2], k / K); A[k][i], B[k][i] = vert(on(x, y, front)), vert(on(x, y, front - deep)) end end
		local function tri(a, b, d) table.insert(m.f, { a, b, d }) end
		for i = 1, #out do
			local j = i % #out + 1
			tri(a0, A[1][i], A[1][j]); tri(b0, B[1][j], B[1][i])
			for k = 1, K - 1 do tri(A[k][i], A[k + 1][i], A[k + 1][j]); tri(A[k][i], A[k + 1][j], A[k][j]); tri(B[k][i], B[k][j], B[k + 1][j]); tri(B[k][i], B[k + 1][j], B[k + 1][i]) end
			tri(A[K][i], B[K][i], B[K][j]); tri(A[K][i], B[K][j], A[K][j])
		end
		return m
	end
	-- a wire along flat points, on(a, b) puts them on the surface. step = a point at least that often, so that it does not sink into curved places
	local function wire(q, on, r, closed, o)
		o = o or {}
		local t = {}
		for i, p in q do
			local e = q[i + 1] or closed and q[1]
			table.insert(t, on(p[1], p[2]))
			if e then local m = math.ceil(sqrt((e[1] - p[1]) ^ 2 + (e[2] - p[2]) ^ 2) / (o.step or 99)); for k = 1, m - 1 do table.insert(t, on(lerp(p[1], e[1], k / m), lerp(p[2], e[2], k / m))) end end
		end
		return G.tube(t, r, { n = o.n or 6, closed = closed, flat = o.flat })
	end
	-- a thin curved sheet through points read off the photos, for wavy bodies. q[i][j] = { x, y, z }: i = along, j = across, the same number of points in every line
	-- sharp = { [j] = true }: the sheet has an edge along these lines. Gives back .at(i, j) = the point there (i, j may lie between two lines)
	-- and .mesh({ along =, across = steps between two lines, across may be a list, from =, to = first and last i, first =, last = first and last j, deep = thickness, mid = like G.skin })
	local function net(q, sharp)
		local N, M, S = #q, #q[1], {}
		sharp = sharp or {}
		local function P(i, j) local p = q[i][j]; return V(p[1], p[2], p[3]) end
		local function slope(a, b, d) local g, h = max((b - a).Magnitude, 1e-4), max((d - b).Magnitude, 1e-4); return ((d - b) / h * g + (b - a) / g * h) / (g + h) end
		local function smooth(a, b, d, e, t) -- from b to d, a and e = the neighbours (nil at an end)
			local l = max((d - b).Magnitude, 1e-4)
			local k, u, v = (d - b) / l, a and slope(a, b, d), e and slope(b, d, e)
			local m, n = u or (v and 1.5 * k - 0.5 * v) or k, v or (u and 1.5 * k - 0.5 * u) or k
			local t2, t3 = t * t, t * t * t
			return b * (2 * t3 - 3 * t2 + 1) + m * l * (t3 - 2 * t2 + t) + d * (3 * t2 - 2 * t3) + n * l * (t3 - t2)
		end
		function S.at(i, j)
			local a, b = math.clamp(math.floor(i), 1, N - 1), math.clamp(math.floor(j), 1, M - 1)
			local function along(n) return smooth(a > 1 and P(a - 1, n) or nil, P(a, n), P(a + 1, n), a + 2 <= N and P(a + 2, n) or nil, i - a) end
			return smooth(b > 1 and not sharp[b] and along(b - 1) or nil, along(b), along(b + 1), b + 2 <= M and not sharp[b + 1] and along(b + 2) or nil, j - b)
		end
		function S.mesh(o)
			local i0, i1, first, last = o.from or 1, o.to or N, o.first or 1, o.last or M
			local js = { first }
			for j = math.floor(first), last - 1e-6 do local n = type(o.across) == "table" and o.across[j] or o.across or 2; for k = 0, n - 1 do local q = j + k / n; if q > first + 1e-6 and q < last - 1e-6 then table.insert(js, q) end end end
			table.insert(js, last)
			return G.skin(function(p, t) local g = t * (#js - 1); local k = min(math.floor(g + 1e-6), #js - 2); return S.at(lerp(i0, i1, p), lerp(js[k + 1], js[k + 2], g - k)) end, { nu = math.floor((i1 - i0) * (o.along or 2) + 0.5), nv = #js - 1, out = o.out or 0, deep = o.deep or 0.2, mid = o.mid })
		end
		return S
	end
	-- finds a place on a net from two of its coordinates. ka, kb = "X", "Y" or "Z", range = { first i, last i, first j, last j } where to look, mid = a point inside (or a function)
	-- gives back on(a, b, d) = the point of the surface with these two coordinates, lifted by d. Fits holed, plate and wire
	local function finder(S, ka, kb, range, mid)
		local i0, i1, j0, j1, nodes = range[1], range[2], range[3], range[4], nil
		return function(a, b, d)
			if not nodes then nodes = {}; for i = i0, i1, 0.5 do for j = j0, j1, 0.5 do local p = S.at(i, j); table.insert(nodes, { i, j, p[ka], p[kb] }) end end end
			local i, j, best = i0, j0, 1e9
			for _, q in nodes do local e = (q[3] - a) ^ 2 + (q[4] - b) ^ 2; if e < best then i, j, best = q[1], q[2], e end end
			local p, u, v
			for k = 1, 7 do
				p = S.at(i, j)
				u, v = (S.at(min(i + 0.02, i1), j) - S.at(max(i - 0.02, i0), j)) / (min(i + 0.02, i1) - max(i - 0.02, i0)), (S.at(i, min(j + 0.02, j1)) - S.at(i, max(j - 0.02, j0))) / (min(j + 0.02, j1) - max(j - 0.02, j0))
				local ea, eb, q = a - p[ka], b - p[kb], u[ka] * v[kb] - u[kb] * v[ka]
				if abs(ea) + abs(eb) < 1e-3 or abs(q) < 1e-6 or k == 7 then break end
				i = math.clamp(i + math.clamp((ea * v[kb] - eb * v[ka]) / q, -0.6, 0.6), i0, i1)
				j = math.clamp(j + math.clamp((eb * u[ka] - ea * u[kb]) / q, -0.6, 0.6), j0, j1)
			end
			if not d or d == 0 then return p end
			local n = u:Cross(v).Unit
			if n:Dot(p - (type(mid) == "function" and mid(p) or mid)) < 0 then n = -n end
			return p + n * d
		end
	end
	-- panels made by skin, net, holed or plate are closed sheets. hollow keeps only their outer side, for panels with something dark or lined behind them, lid the outer side and the edge around it,
	-- inner only the back side, for linings that look into the car, behind everything but the outer side. First join and mirror the panels, then halve them (join turns open sheets the wrong way round)
	local function pick(m, keep) -- only the triangles of a closed shape for which keep(its corners, direction it looks to, its middle) is true
		local r, id, vol = { v = {}, f = {}, open = true }, {}, 0
		for _, t in m.f do vol += m.v[t[1]]:Dot(m.v[t[2]]:Cross(m.v[t[3]])) end
		for _, t in m.f do
			local a, b, d = m.v[t[1]], m.v[t[2]], m.v[t[3]]
			local out = (b - a):Cross(d - a) * (vol < 0 and -1 or 1)
			if out.Magnitude > 1e-9 and keep(t, out.Unit, (a + b + d) / 3) then
				local n = {}
				for k, i in t do if not id[i] then table.insert(r.v, m.v[i]); id[i] = #r.v end; n[k] = id[i] end
				if vol < 0 then n[2], n[3] = n[3], n[2] end
				table.insert(r.f, n)
			end
		end
		return r
	end
	local function seen(m, away, lim) return pick(m, function(_, n, p) return n:Dot(away(p).Unit) > (lim or -0.3) end) end -- without the faces that look into the body. away(place) = direction out of the body there
	local function half(m, keep) return pick(m, function(t) return keep[t[1] % 2 + t[2] % 2 + t[3] % 2] end) end -- keep[n]: triangles with n corners on the outer side stay
	local function hollow(m) return half(m, { [3] = true }) end
	local function lid(m) return half(m, { true, true, true }) end
	local function inner(m) return half(m, { [0] = true }) end
	local function behind(m) return half(m, { [0] = true, true, true }) end
	local function flip(m) local r = G.mirrorZ(m); r.open = m.open; return r end -- the same on the other side of the car
	local function quads(list) -- small flat marks: { { a, b, d, e }, ... }, corners counter-clockwise as you see them
		local m = { v = {}, f = {}, open = true }
		for _, q in list do local k = #m.v; for _, p in q do table.insert(m.v, p) end; table.insert(m.f, { k + 1, k + 2, k + 3 }); table.insert(m.f, { k + 1, k + 3, k + 4 }) end
		return m
	end
	-- keeps the studs of flat shapes in form. The game decides in the box around a shape from which side it lays the studs on, in a low wide box they get smeared over slopes.
	-- spots = hidden places (inside a tire, under the roof): tiny triangles there make the box higher
	local function steady(m, ...)
		for _, p in { ... } do local k = #m.v; for _, d in { V(0, 0, 0), V(0.003, 0, 0), V(0, 0, 0.003) } do table.insert(m.v, p + d) end; table.insert(m.f, { k + 1, k + 2, k + 3 }) end
		return m
	end
	-- a bar with its own cross section along flat points, for bumpers. q = { { x, y, z, size }, ... }, h = height, w = how far it bulges out, away from the point mid
	-- zone: nil = the whole bar, "top", "line", "low" = its three stripes. Sky above, a dark horizon and the ground below make it look like polished chrome
	local ZONES = {
		all = { { -0.94, -0.1 }, { -1, 0.15 }, { -0.86, 0.6 }, { -0.5, 0.92 }, { 0, 1 }, { 0.5, 0.92 }, { 0.86, 0.6 }, { 1, 0.15 }, { 0.94, -0.1 } },
		top = { { 0.16, 0 }, { 0.16, 0.985 }, { 0.5, 0.92 }, { 0.86, 0.6 }, { 1, 0.15 }, { 0.94, -0.1 } },
		line = { { -0.16, 0.6 }, { -0.16, 0.985 }, { 0.16, 0.985 }, { 0.16, 0.6 } },
		low = { { -0.94, -0.1 }, { -1, 0.15 }, { -0.86, 0.6 }, { -0.5, 0.92 }, { -0.16, 0.985 }, { -0.16, 0 } },
	}
	local function bumper(q, h, w, mid, zone)
		local rows = {}
		for i, p in q do
			local a, b = q[max(i - 1, 1)], q[min(i + 1, #q)]
			local t = V(b[1] - a[1], 0, b[3] - a[3]).Unit
			local n = V(t.Z, 0, -t.X)
			if n:Dot(V(p[1], 0, p[3]) - mid) < 0 then n = -n end
			local o, k, row = V(p[1], p[2], p[3]), p[4] or 1, {}
			for _, e in ZONES[zone or "all"] do table.insert(row, o + V(0, e[1] * h / 2 * k, 0) + n * (e[2] * w * k)) end
			rows[i] = row
		end
		return G.loft(rows)
	end
	-- half cross sections, the middle (z = 0) first -> whole ones from the left edge to the right edge
	local function whole(q)
		local out = {}
		for i, h in q do
			local r = {}
			for j = #h, 1, -1 do table.insert(r, h[j]) end
			for j = 2, #h do table.insert(r, { h[j][1], h[j][2], -h[j][3] }) end
			out[i] = r
		end
		return out
	end
	-- many pieces in ONE shape, each with its own color: { { mesh, color, crease }, ... }. color may be a function(normal, place) that is asked for every triangle. The part itself has to be white then
	local function tint(list)
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		for _, q in list do
			local v, f, corner = require(script.Parent.Shapes).prepare(q[1], q[3])
			local first, back = #out.v, false
			if q[1].open then local vol, p = 0, q[1].v; for _, t in q[1].f do vol += p[t[1]]:Dot(p[t[2]]:Cross(p[t[3]])) end; back = vol < 0 end -- prepare has turned this sheet round: turn it back
			for _, p in v do table.insert(out.v, p) end
			for i, t in f do
				local a, b, d, n = t[1], t[2], t[3], corner[i]
				if back then b, d, n = d, b, { -n[1], -n[3], -n[2] } end
				table.insert(out.f, { a + first, b + first, d + first }); table.insert(out.n, n)
				table.insert(out.c, type(q[2]) == "function" and q[2]((v[b] - v[a]):Cross(v[d] - v[a]).Unit, (v[a] + v[b] + v[d]) / 3) or q[2])
			end
		end
		return out
	end
	-- collects pieces of one material for tint: p.add(draw, color, crease) for every piece, p.done() at the end makes the shape (p.done(color): this color is mixed with the ones of the pieces)
	local function pile(s, name, mat, o)
		local list, p = {}, {}
		function p.add(draw, col, crease) table.insert(list, { draw, col, crease }) end
		function p.done(col) return s:mesh(name, function() local t = {}; for i, q in list do t[i] = { q[1](), q[2], q[3] } end; return tint(t) end, col or c(255, 255, 255), mat, o) end
		return p
	end
	-- color function for polished metal: a triangle shows what would mirror in it. Bright sky, a dark line at the horizon, the ground below. Upright round pieces get one bright and one dark stripe
	-- spun = true: for wheels that turn. Only how far a face looks out of the wheel (+Z) counts, so the rings do not change while they turn. line = upper end of the dark line (higher: a wider line)
	local function polish(k, spun, line)
		local function tone(r, g, b) return c(min(r * k, 255), min(g * k, 255), min(b * k, 255)) end
		local HIGH, SKY, EDGE, LAND, DEEP = tone(170, 173, 180), tone(206, 208, 212), tone(50, 52, 60), tone(120, 122, 128), tone(78, 80, 87)
		if spun then return function(n) return n.Z > 0.93 and LAND or n.Z > 0.6 and SKY or n.Z > 0.25 and HIGH or n.Z > -0.1 and EDGE or DEEP end end
		return function(n)
			if n.Y > 0.84 then return HIGH elseif n.Y > (line or 0.3) then return SKY elseif n.Y > 0.11 then return EDGE elseif n.Y < -0.4 then return DEEP end
			local a = n.X / max(abs(n.Z), 1e-3)
			return a > 0.3 and a < 1.7 and SKY or a < -0.3 and a > -1.7 and EDGE or LAND
		end
	end

	------------------------------------------------------------------------------------------------
	-- MUSTANK: red muscle car with two white stripes, straight fastback, wide dark grille, three upright red bars in every tail light
	-- The studs of all red and white panels lie in one grid (studs at x = .75, z = .5, on the sides at y = .9), so that lines and gaps run between them: see steady
	Items.add("mustank", { name = "Mustank", family = "Cars", level = "Epic", yaw = 35, row = 22 }, function(all)
		local RED, WHITE = c(172, 17, 29), all:check("color", c(236, 233, 226), c(238, 212, 150))
		local LACK = c(160, 8, 16) -- the same red for smooth parts, which come out lighter
		local DARK, NIGHT, SEAT = Items.shade(RED, 0.3), c(26, 27, 32), c(46, 47, 55)
		local TRIM, METAL = c(186, 189, 195), polish(1) -- thin chrome lines, polished bigger pieces
		local FX, RX, R = -9.1, 7.55, 1.97
		local label, bars, over = all:check("label", "MUSTANK", "MUSTANC"), all:check("count", 3, 2), all:check("seams", true, false)
		local s = all:limb("Body", CF(), "turn x 0.8 2; slide y 0.03 2.6") -- the engine runs: everything but the wheels rocks a little
		local soft, chrome, lenses = pile(s, "mustank.smooth", "Smooth"), pile(s, "mustank.chrome", "Chrome"), pile(s, "mustank.lenses", "Gloss")
		local function block(w, h, d, r, b) return G.extrude(G.roundRect(w, h, r, 3), d, { bevel = b }) end -- box with round corners, faces +Z
		------------------------------ body, lines read off the photos
		local LINE = G.curve({ { -12.5, 4.45 }, { -9.3, 4.6 }, { -7.8, 4.51 }, { -4.2, 4.3 }, { -1.4, 4.22 }, { 1.9, 4.19 }, { 3.4, 4.18 }, { 5.4, 4.35 }, { 8, 4.55 }, { 11, 4.6 }, { 13.9, 4.5 } }) -- the pressed line on the side
		local WIDE = G.curve({ { -12.5, 5.12 }, { -11.6, 5.22 }, { -9, 5.3 }, { -4, 5.25 }, { 0, 5.22 }, { 3.4, 5.24 }, { 7.6, 5.34 }, { 11, 5.24 }, { 13, 5.06 }, { 13.9, 4.95 } })
		local DENT = G.curve({ { -12.5, 0 }, { -11.2, 0 }, { -9, 0.12 }, { 3.1, 0.12 }, { 4, 0 }, { 13.9, 0 } }) -- below the line the side lies back a little
		local SILL = G.curve({ { -12.5, 1.9 }, { -11.3, 1.72 }, { -6.6, 1.5 }, { 5.2, 1.5 }, { 9.9, 1.85 }, { 11.6, 2.1 }, { 12.8, 2.4 }, { 13.45, 2.75 }, { 13.9, 3.2 } })
		local body = ribs({
			from = -14.1, to = 13.9, arches = { { FX, 1.95, 2.24 }, { RX, 1.95, 2.24 } }, at = { -4.7, -4.4, -4.1, -3.95, -3.8, -3.6, -3.4, 3.7, 3.9, 4.1, 8.2, 8.4, 8.6, 9, 9.25, 9.5, 13.4, 13.7 },
			rows = {
				{ SILL, { { -12.5, 4.75 }, { -11.4, 4.98 }, { -6.5, 4.88 }, { 5, 4.88 }, { 9.8, 4.95 }, { 12.2, 4.85 }, { 13.9, 4.5 } }, 2, 0.06 },
				{ { { -12.5, 2.75 }, { -9, 2.7 }, { -4, 2.62 }, { 3, 2.66 }, { 6, 2.85 }, { 11, 3 }, { 13.9, 3.6 } }, { { -12.5, 5 }, { -11.6, 5.14 }, { -9, 5.24 }, { -5.5, 5.2 }, { 0, 5.18 }, { 3.6, 5.22 }, { 7.6, 5.28 }, { 11, 5.18 }, { 13, 4.98 }, { 13.9, 4.82 } }, 1 },
				{ { { -12.5, 2.95 }, { -4, 2.82 }, { 3, 2.86 }, { 11, 3.2 }, { 13.9, 3.8 } }, { { -12.5, 5.03 }, { -11.6, 5.15 }, { -9, 5.2 }, { -6.6, 5.08 }, { -4.2, 4.98 }, { 2.6, 4.98 }, { 4.4, 5.2 }, { 7.6, 5.3 }, { 11, 5.2 }, { 13, 5 }, { 13.9, 4.86 } }, 1 },
				{ function(x) return LINE(x) - 0.12 end, function(x) return WIDE(x) - 0.02 - DENT(x) end },
				{ LINE, WIDE, 5, 0.13 },
				{ { { -12.5, 4.9 }, { -11, 5 }, { -8, 5.16 }, { -5, 5.28 }, { 0, 5.27 }, { 3, 5.28 }, { 5, 5.4 }, { 8, 5.54 }, { 10.8, 5.52 }, { 13, 5.42 }, { 13.9, 5.34 } }, { { -12.5, 4.8 }, { -11, 4.86 }, { -8, 4.88 }, { -5, 4.82 }, { 0, 4.76 }, { 3.4, 4.78 }, { 7.6, 4.86 }, { 11, 4.8 }, { 13.9, 4.62 } }, 1 },
				{ { { -14.1, 4.74 }, { -12.5, 4.86 }, { -11, 4.94 }, { -8, 5.1 }, { -5, 5.29 }, { -4, 5.34 }, { 4, 5.33 }, { 7, 5.52 }, { 10.6, 5.56 }, { 13, 5.47 }, { 13.9, 5.38 } }, { { -12.9, 3.78 }, { -9, 3.9 }, { -5, 4.15 }, { -4, 4.42 }, { 4, 4.42 }, { 7, 4 }, { 9.3, 3.5 }, { 10.7, 3.85 }, { 13.9, 4.1 } }, 1 },
				{ { { -14.1, 4.77 }, { -12.9, 4.88 }, { -10, 5.07 }, { -7, 5.28 }, { -4.8, 5.46 }, { -4.4, 5.46 }, { -3.7, 5.48 }, { -3.4, 3.4 }, { 3.7, 3.4 }, { 4.1, 5 }, { 8.2, 5 }, { 8.6, 5.6 }, { 9.5, 5.68 }, { 10.8, 5.61 }, { 13, 5.49 }, { 13.9, 5.4 } }, { { -12.9, 2.1 }, { -5.4, 2.1 }, { -4.4, 4.05 }, { -3.7, 4.2 }, { 4, 4.2 }, { 8.2, 3.6 }, { 8.6, 3.4 }, { 9.6, 2.5 }, { 13.9, 2.4 } }, 1 },
				{ { { -14.1, 4.8 }, { -12.9, 4.94 }, { -10, 5.16 }, { -7, 5.38 }, { -4.7, 5.55 }, { -4.1, 5.56 }, { -3.8, 3.4 }, { 3.7, 3.4 }, { 4.1, 5 }, { 9, 5 }, { 9.5, 5.84 }, { 10.8, 5.64 }, { 13, 5.51 }, { 13.9, 5.42 } }, 0 },
			},
		})
		local NOSE = -12.5
		------------------------------ cabin: a thin roof with real windows
		local roofY, roofZ = G.curve({ { -4.6, 5.42 }, { -3.85, 5.54 }, { -2.6, 6.53 }, { -1.25, 7.34 }, { -0.4, 7.5 }, { 1, 7.55 }, { 2.6, 7.46 }, { 4.4, 7.14 }, { 6.5, 6.64 }, { 9.3, 5.68 }, { 10.4, 5.4 }, { 11.4, 5.2 } }), G.curve({ { -4.6, 4.2 }, { -3.85, 4.28 }, { -2.6, 3.96 }, { -1.25, 3.66 }, { 1, 3.6 }, { 4.4, 3.5 }, { 6.5, 3.46 }, { 9.3, 3.36 }, { 10.4, 3.2 }, { 11.4, 3 } })
		local spine = G.curve({ { -4.6, 5.5 }, { -4.4, 5.62 }, { -3, 6.66 }, { -1.6, 7.62 }, { -0.9, 7.8 }, { 0, 7.9 }, { 1.6, 7.97 }, { 2.6, 7.93 }, { 4.3, 7.62 }, { 6.5, 6.97 }, { 9.9, 5.88 }, { 10.6, 5.62 }, { 11.4, 5.3 } })
		local cab = ribs({ from = -4.6, to = 11.4, rows = {
			{ { { -4.6, 5.1 }, { 3, 5.1 }, { 8, 5.26 }, { 11.4, 5.12 } }, { { -4.6, 4.3 }, { -3.9, 4.5 }, { 0, 4.56 }, { 4, 4.55 }, { 7, 4.4 }, { 9.5, 4.1 }, { 11.4, 3.7 } }, 4, 0.05 },
			{ roofY, roofZ, 8, function(x) return (spine(x) - roofY(x)) / 4 end },
			{ spine, 0 },
		} })
		local function mid(p) return V(math.clamp(p.X, -2, 8), 5, 0) end
		local function out(p, a, b, d) local n = (a - p):Cross(b - p).Unit; if n:Dot(p - mid(p)) < 0 then n = -n end; return p + n * d end
		local function side(x, y, d) local p = cab.side(x, y); return out(p, cab.side(x + 0.02, y), cab.side(x, y + 0.02), d or 0) end
		local function top(x, q, d) local z = q * roofZ(x); local p = cab.top(x, z); return out(p, cab.top(x + 0.02, z), cab.top(x, z + (z > 0 and -0.02 or 0.02)), d or 0) end -- q = -1 .. 1 across the roof
		local function edge(x0, x1, y0) -- outline of a side part: along the roof line and back along the belt line
			local t = {}
			for i = 0, 24 do local x = lerp(x0, x1, i / 24); table.insert(t, { x, roofY(x) - 0.002, corner = i == 0 or i == 24 }) end
			table.insert(t, { x1, y0, corner = true }); table.insert(t, { x0, y0, corner = true })
			return t
		end
		local function door(k) return rounded({ { -3.35 + k, 5.42 + k, 0.12 }, { -1.02 + k, 7.12 - k, 0.3 }, { 0.4, 7.3 - k, 0.6 }, { 1.9, 7.26 - k, 0.6 }, { 3.5 - k, 6.96 - k, 0.35 }, { 3.35 - k, 5.42 + k, 0.2 } }, 0.2, 0.8, 3) end -- k = smaller by this much
		local function quart(k) return rounded({ { 4.95 + k, 6.68 - 1.5 * k, 0.15 }, { 7.42 - 1.5 * k, 6.04 - k, 0.12 }, { 7.68 - 1.5 * k, 5.76 + k, 0.1 }, { 4.95 + k, 5.72 + k, 0.15 } }, 0.12, 0.9, 2) end
		local DOOR, QUART = door(0), quart(0)
		local function roof(a) return function(p, t) local q = lerp(-1, 1, t); return top(lerp(lerp(-1.6 - a, -1.25 - a, q * q), lerp(4.25 + a, 4.55 + a, q * q), p), q) end end
		local function posts(k, deep) return G.both(G.join(holed(edge(-3.85, 4.2, 5.12), door(k), side, { mid = { 0.6, 6.2 }, rings = 2, deep = deep, n = 26 }), holed(edge(4.2, 10.3, 5.2), quart(k), side, { mid = { 6, 6.02 }, rings = 3, deep = deep, n = 26 }))) end
		s:mesh("mustank.body", function() return steady(G.join(body.mesh(NOSE, 13.9), hollow(G.skin(roof(0), { nu = 9, nv = 16, out = 0, deep = 0.22, mid = mid }))), V(-13.4, 3.36, 0), V(RX, 0.83, 4.4)) end, RED, "Paint", { crease = 24 })
		-- studs only on the post between the two side windows, there are two whole ones above each other. The narrow posts are smooth
		s:mesh("mustank.sides", function() return steady(hollow(G.both(G.skin(function(p, t) local x = lerp(3.75, 4.75, p); return side(x, lerp(5.12, roofY(x) - 0.002, t)) end, { nu = 2, nv = 6, out = 0, deep = 0.22, mid = mid }))), V(-4.8, 1.9, 0), V(10.29, 4, 0), V(1, 7.545, 3.5), V(RX, 0.75, 4.4)) end, RED, "Paint")
		soft.add(function() return hollow(G.both(G.join(holed(edge(-3.85, 3.75, 5.12), DOOR, side, { mid = { 0.6, 6.2 }, rings = 2, deep = 0.22, n = 26 }), holed(edge(4.75, 10.3, 5.2), QUART, side, { mid = { 6, 6.02 }, rings = 3, deep = 0.22, n = 26 })))) end, LACK)
		soft.add(function() return inner(G.join(G.skin(roof(0.06), { nu = 6, nv = 10, out = 0, deep = 0.24, mid = mid }), posts(0.05, 0.24))) end, NIGHT) -- dark lining
		-- the big windows: outlines in x and q. x of both edges in the middle, how far they bend at the sides, radius of the corners
		local function pane(x0, b0, x1, b1, r0, r1)
			local t = {}
			for i = -2, 2 do table.insert(t, { x0 + b0 * (i * 1.1 / 3.28) ^ 2, i * 1.1, 0 }) end
			table.insert(t, { x0 + b0, 3.28, r0 }); table.insert(t, { x1 + b1, 3.28, r1 })
			for i = 2, -2, -1 do table.insert(t, { x1 + b1 * (i * 1.1 / 3.28) ^ 2, i * 1.1, 0 }) end
			table.insert(t, { x1 + b1, -3.28, r1 }); table.insert(t, { x0 + b0, -3.28, r0 })
			local q = rounded(t, 0.2, 0.9, 3)
			for _, p in q do p[2] /= 3.42 end
			return q
		end
		local FRONT, REAR = pane(-4.42, 0.58, -1.62, 0.32, 0.2, 0.28), pane(4.35, 0.27, 9.86, -0.3, 0.28, 0.45)
		local function sill(z, g) -- where the back window ends on the deck, with its round corners. g = how much further out
			local k = 3.28 + g - 0.45
			local x = 9.86 - 0.3 * (min(abs(z), k) / 3.28) ^ 2 + g
			return abs(z) > k and x - 0.45 + sqrt(max(0.2 - (abs(z) - k) ^ 2, 0)) or x
		end
		local function cowl(z) return -4.42 + 0.58 * (min(abs(z), 3.7) / 3.28) ^ 2 end -- and the front window on the hood
		s:mesh("mustank.glass", function()
			return hollow(G.join(
				G.skin(function(p, t) local q = lerp(-0.98, 0.98, t); return top(lerp(lerp(-4.46, -3.86, q * q), lerp(-1.55, -1.2, q * q), p), q) end, { nu = 5, nv = 12, out = -0.07, deep = 0.1, mid = mid }),
				G.skin(function(p, t) local e = 2 * t - 1; local q = 0.975 * (e < 0 and -1 or 1) * abs(e) ^ 0.7; return top(lerp(4.2 + 0.3 * q * q, sill(q * 3.42, 0.06), p), q) end, { nu = 6, nv = 16, out = -0.07, deep = 0.1, mid = mid }),
				G.both(G.join(plate(DOOR, side, { out = -0.1, deep = 0.03, mid = { 0.6, 6.2 }, rings = 2 }), plate(QUART, side, { out = -0.1, deep = 0.03, mid = { 6, 6.02 }, rings = 1 })))))
		end, GLASS, "Gloss", { t = 0.45 })
		local function flankwire(q, r, d, o) return wire(q, function(x, y) return side(x, y, d) end, r, true, o) end
		chrome.add(function() -- thin frames around all windows
			local function up(x, q) return top(x, q, 0.03) end
			return G.join(wire(FRONT, up, 0.08, true, { n = 4 }), wire(REAR, up, 0.08, true, { n = 4 }), G.both(G.join(flankwire(DOOR, 0.08, 0.03, { n = 4 }), flankwire(QUART, 0.07, 0.03, { n = 4 }), wire({ { -1.75, 5.42 }, { -1.7, 6 }, { -1.6, 6.72 } }, function(x, y) return side(x, y, 0.03) end, 0.06, false, { n = 4 }))))
		end, TRIM, 75)
		soft.add(function() -- black rubber under the frames of the big windows
			local function up(x, q) return top(x, q, -0.07) end
			return G.join(wire(FRONT, up, 0.09, true, { n = 3 }), wire(REAR, up, 0.09, true, { n = 3 }))
		end, NIGHT)
		soft.add(function() -- wipers on the glass
			local t = {}
			for _, z in { 0.35, -2.5 } do local a, b, e = top(-4.45, z / 4.2, 0.12), top(-3.95, (z + 1) / 4, 0.12), top(-3.75, (z + 2.5) / 4, 0.12); table.insert(t, G.tube({ a, b }, 0.05, { n = 5 })); table.insert(t, G.tube({ top(-4.05, (z - 0.1) / 4, 0.1), b, e }, 0.06, { n = 5 })) end
			return G.join(table.unpack(t))
		end, NIGHT)
		------------------------------ inside
		soft.add(function() -- black skin over the red body in there. Its cross sections lie where those of the body lie, so no red shows through
			local xs = { -9, -3.75, -3.6, -3.4, 0.2, 3.7, 3.9, 4.1, 6.2, 8.2, 8.4, 8.6, 9, 9.25, 9.5, 99 }
			return hollow(G.skin(function(p, t)
				local e = abs(2 * t - 1) -- 0 = middle of the car, 1 = shoulder
				local r, k, g = 9 - 2 * e, t < 0.5 and 1 or -1, p * (#xs - 1)
				local i = min(floor(g + 1e-6), #xs - 2)
				local a, b = cowl(body.at(-4, r).Z) + 0.04, sill(body.at(9.4, r).Z, -0.02)
				return body.at(lerp(math.clamp(xs[i + 1], a, b), math.clamp(xs[i + 2], a, b), g - i), r, k)
			end, { nu = #xs - 1, nv = 12, out = 0.1, deep = 0.05, mid = function(p) return V(p.X, -90, p.Z > 0 and 40 or -40) end }))
		end, NIGHT)
		soft.add(function() -- two seats with upright folds
			local t = {}
			table.insert(t, G.move(block(2.2, 2.7, 0.6, 0.35, 0.16), CF(1.5, 5.05, 2.05) * rz(-12) * ry(-90)))
			for i = -2, 2 do table.insert(t, G.move(G.extrude({ { -0.16, -0.8 }, { 0.16, -0.8 }, { 0.13, 0.9 }, { -0.13, 0.9 } }, 0.2), CF(1.5, 5.05, 2.05) * rz(-12) * ry(-90) * CF(i * 0.36, 0.2, 0.28))) end
			table.insert(t, G.move(block(2.2, 2.3, 0.7, 0.35, 0.16), CF(0.2, 4, 2.05) * rz(6) * rx(-90)))
			return G.both(G.join(table.unpack(t)))
		end, SEAT)
		soft.add(function() return G.move(block(1.5, 1.1, 8.2, 0.4, 0.05), CF(-3.35, 4.98, 0)) end, NIGHT) -- dashboard
		local wheelAt = CF(-1.95, 5.5, 2.05) * rz(64)
		lenses.add(function() return G.move(G.lathe(G.circle(0.075, 6, 0.8, 0), { n = 24, closed = true }), wheelAt) end, c(150, 88, 44))
		chrome.add(function() return G.move(G.join(G.spin(G.move(G.cube(0.05, 0.16, 0.78), CF(0, 0, 0.39)), 3, "y"), G.lathe({ { 0.2, -0.05 }, { 0.2, 0.1 }, { 0, 0.14 } }, { n = 14 }), G.lathe({ { 0.09, -1.6 }, { 0.09, 0 } }, { n = 6 })), wheelAt) end, METAL)
		------------------------------ below: dark floor, round wheel wells, raised edges around the wheels
		soft.add(function()
			local t = {}
			local ring = G.arc(0, 0, 2.32, 14, 166, 14)
			for _, p in G.arc(0, 0, 2.15, 166, 14, 14) do table.insert(ring, p) end
			for _, x in { FX, RX } do
				table.insert(t, G.move(G.extrude(G.arc(0, 0, 2.3, -4, 184, 16), 7.2), CF(x, 1.95, 0)))
				for _, z in { -4.35, 4.35 } do table.insert(t, G.move(G.extrude(ring, 1.6), CF(x, 1.95, z))) end
				for _, q in { x == FX and { -10, 20 } or { -2, 20 }, x == FX and { 160, 186 } or { 160, 190 } } do -- and down to the lower edge of the body
					table.insert(t, G.both(hollow(G.skin(function(p, k) local a = rad(lerp(q[1], q[2], p)); local e, y = x + cos(a) * 2.22, 1.95 + sin(a) * 2.22; return V(e, y, lerp(3.5, body.side(e, y).Z + 0.03, k)) end, { nu = 3, nv = 1, out = 0.01, deep = 0.05, mid = function(p) return V(x + (p.X - x) * 3, 1.95 + (p.Y - 1.95) * 3, p.Z) end }))))
				end
			end
			return G.join(G.move(G.cube(22, 0.95, 8.4), CF(-0.4, 2.22, 0)), table.unpack(t))
		end, BLACK)
		local UNDER = { -12.3, -11.5, -11.4, -6.8, -6.7, 5.2, 5.3, 9.8, 9.9, 11.6, 12.8, 13.3 }
		soft.add(function() return hollow(G.skin(function(p, t)
			local g = p * (#UNDER - 1); local i = min(floor(g + 1e-6), #UNDER - 2)
			local x = lerp(UNDER[i + 1], UNDER[i + 2], g - i)
			local near = abs(x - FX) < 2.33 or abs(x - RX) < 2.28
			return V(x, min(SILL(x) - 0.03, near and 1.71 or 9), lerp(-1, 1, t) * (near and 3.7 or min(4.7, body.at(x, 1).Z - 0.12)))
		end, { nu = #UNDER - 1, nv = 2, out = 0, deep = 0.05, mid = V(0, 4, 0) })) end, BLACK)
		soft.add(function()
			local t = {}
			for i, x in { FX, RX } do t[i] = body.panel(function(p, q) local a, r = rad(lerp(i == 1 and -9 or 0, i == 1 and 181 or 189, p)), lerp(2.2, 2.48, q); return body.side(x + cos(a) * r, 1.95 + sin(a) * r) end, { nu = 18, nv = 1, out = 0.08, deep = 0.14 }) end
			return hollow(G.both(G.join(t[1], t[2])))
		end, LACK)
		------------------------------ nose: the hood hangs over the grille, every lamp sits in its own box
		local tip, brow = G.curve({ { 0, -14.1 }, { 1.7, -14.04 }, { 3, -13.76 }, { 3.78, -13.5 } }), G.curve({ { 3.7, -13.42 }, { 4.4, -13.18 }, { 4.9, -12.95 }, { 5.2, -12.7 } })
		s:mesh("mustank.hood", function() return steady(one(body, function(p, t) local z = lerp(-3.78, 3.78, t); return body.top(lerp(tip(abs(z)), NOSE, p), z) end, { nu = 4, nv = 16, out = 0, deep = 0.2 }), V(0.57, 1.9, 0), V(0, 7.85, 0)) end, RED, "Paint")
		local function lip(y, z) -- the front edge of the hood: y = 0 below, 1 at the edge, 2 on top
			local x = tip(abs(z)) + (y > 1 and 0.17 * (y - 1) or 0)
			return V(x, body.top(x, z).Y - (y < 1 and 0.22 * (1 - y) or 0), z)
		end
		soft.add(function() return G.skin(function(p, t) return lip(2 * t, lerp(-3.78, 3.78, p)) end, { nu = 16, nv = 2, out = 0.02, deep = 0.05, mid = V(-12, 4, 0) }) end, LACK)
		local function face(z, y, d) return V(tip(abs(z)) + 0.16 + (4.6 - y) * 0.2 - (d or 0), y, z) end -- d = towards the viewer
		local function box(z, y, d) return d < -0.5 and V(NOSE + 0.1, y, z) or V(brow(abs(z)) + (4.6 - y) * 0.22, y, z) end
		local function mouth(w, y0, y1, r) return rounded({ { -w, y1, 0.05 }, { w, y1, 0.05 }, { w - 0.12, y0 + 0.14, r }, { 0, y0, 0.2 }, { 0.12 - w, y0 + 0.14, r } }, r, 0.9) end
		local MOUTH, AROUND = mouth(3.28, 3.56, 4.68, 0.4), mouth(3.44, 3.42, 4.72, 0.5)
		soft.add(function() return holed({ { -3.74, 3.3 }, { 3.74, 3.3 }, { 3.74, 4.74 }, { -3.74, 4.74 } }, AROUND, function(z, y, d) return d < -0.5 and V(NOSE + 0.1, y, z) or face(z, y) end, { mid = { 0, 4.1 }, deep = 1, rings = 1, exact = true }) end, LACK)
		soft.add(function() -- boxes of the lamps
			local t = { { 3.7, 3.2 }, { 4.86, 3.2 }, { 5.02, 3.27 } }
			for i = 0, 9 do local p = body.at(NOSE, lerp(3.49, 7, i / 9)); table.insert(t, { p.Z, p.Y }) end
			t[#t] = { 3.7, t[#t][2] }
			return G.both(holed(t, G.circle(0.6, 24, 4.43, 4.17), box, { mid = { 4.43, 4.17 }, deep = 1, rings = 1, n = 24 }))
		end, LACK)
		soft.add(function() return hollow(plate(MOUTH, face, { out = -0.5, deep = 0.1, mid = { 0, 4.1 }, rings = 1 })) end, NIGHT); soft.add(function() return lid(holed(AROUND, MOUTH, face, { mid = { 0, 4.1 }, out = -0.06, deep = 0.5, rings = 1, exact = true })) end, NIGHT) -- dark funnel behind the frame
		chrome.add(function() -- the lines of the grille and the bright frame around them
			local t = { holed(AROUND, mouth(3.33, 3.52, 4.7, 0.42), face, { mid = { 0, 4.1 }, out = 0.05, deep = 0.11, rings = 1, exact = true }) }
			for i, w in { 2.2, 3.05, 3.14, 3.18, 3.2, 3.22, 3.24, 3.26 } do local y, q = 3.56 + i * 0.13, {}; for k = 0, 6 do q[k + 1] = face(lerp(-w, w, k / 6), y, -0.2) end; table.insert(t, G.tube(q, 0.026, { n = 3 })) end
			return G.join(table.unpack(t))
		end, TRIM)
		-- our own sign: a lucky horseshoe, open at the top, with nail holes
		local function shoe(w, at, col, nails)
			local u = { { 0.2, 1 }, { 0.36, 0.78 }, { 0.5, 0.42 }, { 0.54, 0.04 }, { 0.43, -0.32 }, { 0.2, -0.56 }, { 0, -0.62 } }
			local o = { { 0, -1.08 }, { 0.4, -0.98 }, { 0.72, -0.7 }, { 0.9, -0.24 }, { 0.92, 0.22 }, { 0.8, 0.66 }, { 0.62, 1.02 } }
			local q = {}
			for _, p in o do table.insert(q, p) end
			for _, p in { { 0.5, 1.16 }, { 0.26, 1.16 } } do table.insert(q, p) end
			for _, p in u do table.insert(q, p) end
			for i = #u - 1, 1, -1 do table.insert(q, { -u[i][1], u[i][2] }) end
			for _, p in { { -0.26, 1.16 }, { -0.5, 1.16 } } do table.insert(q, p) end
			for i = #o, 2, -1 do table.insert(q, { -o[i][1], o[i][2] }) end
			chrome.add(function() return G.move(G.scale(G.extrude(q, 0.4, { bevel = w > 0.3 and 0.09 or 0 }), w, w, 0.3), at) end, col)
			if nails then soft.add(function() local t = {}; for _, p in { { 0.63, 0.7 }, { 0.72, 0.2 }, { 0.65, -0.3 }, { 0.32, -0.74 } } do for _, k in { 1, -1 } do table.insert(t, G.move(G.extrude(G.circle(0.085, 6, p[1] * k, p[2]), 0.1), CF(0, 0, 0.2))) end end; return G.move(G.scale(G.join(table.unpack(t)), w, w, 0.3), at) end, NIGHT) end
		end
		shoe(0.4, CF(face(1.95, 4.13, -0.06)) * ry(-90), c(204, 206, 210), true)
		local LENS = CF(-12.9, 4.17, 4.43) * rz(90) -- looks forward, Y = out of the glass
		local function lens(r) return 0.2 - 0.5 * r * r end -- how far the lamp glass bulges out
		chrome.add(function() return G.both(G.move(G.lathe({ { 0.51, 0 }, { 0.61, 0 }, { 0.6, 0.14 }, { 0.56, 0.19 }, { 0.51, 0.13 } }, { n = 24, closed = true }), LENS)) end, METAL)
		soft.add(function() return G.both(G.move(G.lathe({ { 0.44, 0.04 }, { 0.455, 0.12 }, { 0.52, 0.15 } }, { n = 24, closed = true }), LENS)) end, c(62, 66, 78)) -- dark ring between glass and chrome
		soft.add(function() return G.both(G.move(G.lathe({ { 0.64, -0.34 }, { 0, -0.34 } }, { n = 24 }), LENS)) end, LACK) -- floor of the hole around the lamp, it hides the studs of the body
		soft.add(function() -- closes the seam between roof and side windows from inside
			local t = {}
			for i = 0, 18 do local x = lerp(-1.5, 4.5, i / 18); t[i + 1] = V(x, roofY(x) - 0.045, roofZ(x) - 0.05) end
			local post = {} -- and the one between the two side windows
			for i = 0, 6 do local p = side(4.2, lerp(5.2, 7.12, i / 6)); post[i + 1] = p - V(0, 0, 0.06) end
			return G.both(G.join(G.tube(t, 0.05, { n = 4 }), G.tube(post, 0.05, { n = 4 })))
		end, LACK)
		local light = s:limb("Lamps", CF(), "glow 0.72 4 up")
		light:mesh("mustank.lamps", function() -- glass with fine lines and the cap of the bulb
			local t = { G.lathe({ { 0.11, 0.19 }, { 0.1, 0.23 }, { 0, 0.24 } }, { n = 12 }) }
			for i = -3, 3 do local z = i * 0.118; local h, q = sqrt(0.44 ^ 2 - z * z), {}; for k = -3, 3, 2 do local x = k / 3 * h; q[(k + 5) / 2] = V(x, lens(sqrt(x * x + z * z)) + 0.012, z) end; table.insert(t, G.tube(q, 0.017, { n = 3 })) end
			return tint({ { G.both(G.move(G.lathe({ { 0.47, 0 }, { 0.46, lens(0.46) }, { 0.36, lens(0.36) }, { 0.24, lens(0.24) }, { 0.12, lens(0.12) }, { 0, lens(0) } }, { n = 22 }), LENS)), c(190, 196, 196) }, { G.both(G.move(G.join(table.unpack(t)), LENS)), c(128, 135, 142) } })
		end, c(255, 255, 255), "Gloss")
		-- lower front with the round orange lamps, bumper with two irons
		local pan, rear = G.curve({ { 0, -13.4 }, { 3, -13.32 }, { 4.2, -13.1 }, { 4.8, -12.8 }, { 5.08, -12.4 } }), G.curve({ { 0, 13.72 }, { 3, 13.66 }, { 4.2, 13.5 }, { 4.85, 13.1 } })
		local function skirt(p, z) -- below the rear bumper: up the panel and then along the rising floor to the tail
			local x0 = rear(min(z, 4.62))
			if p <= 0.25 then return V(x0, lerp(2.6, SILL(x0), p * 4), min(z, 4.62)) end
			local x = lerp(x0, 13.9, (p - 0.25) / 0.75)
			return V(x, SILL(x), min(z, body.at(x, 1).Z))
		end
		s:mesh("mustank.apron", function()
			local t = {}
			for i = 0, 20 do local z = lerp(-5.08, 5.08, i / 20); table.insert(t, { pan(abs(z)), z }) end
			table.insert(t, { -11.9, 5 }); table.insert(t, { -11.9, -5 })
			return steady(G.move(G.extrude(t, 1.23, { up = true, bevel = 0.06 }), CF(0, 2, 0)), V(-3.5, 3.84, 0))
		end, RED, "Paint")
		local BLINK = CF(-12.96, 2.42, 4.4) * ry(18) * rz(90)
		local function bumpers()
			local f = path({ { -14.03, 0 }, { -13.97, 1.6 }, { -13.79, 3.06 }, { -13.5, 4.22 }, { -13.1, 4.88 }, { -12.55, 5.24 }, { -11.75, 5.3 } }, 2)
			local b = path({ { 14.11, 0 }, { 14.09, 2 }, { 13.99, 3.54 }, { 13.82, 4.5 }, { 13.5, 4.98 }, { 13.05, 5.14 }, { 12.6, 5.18 } }, 2)
			local t = {}
			for i, q in { f, b } do
				local p, y = {}, i == 1 and 3.04 or 3.66
				for k = #q, 2, -1 do table.insert(p, { q[k][1], y, -q[k][2], k == #q and 0.9 or 1 }) end
				for k, e in q do table.insert(p, { e[1], y, e[2], k == #q and 0.9 or 1 }) end
				t[i] = bumper(p, 0.48, 0.28, V(i == 1 and -8 or 8, 0, 0))
			end
			return G.join(t[1], t[2])
		end
		chrome.add(bumpers, METAL, 50)
		chrome.add(function() return G.both(G.move(G.lathe({ { 0.26, 0 }, { 0.36, 0 }, { 0.35, 0.09 }, { 0.29, 0.11 } }, { n = 16, closed = true }), BLINK)) end, METAL)
		chrome.add(function() return G.both(G.move(block(0.13, 1, 0.42, 0.06, 0.03), CF(-13.7, 2.5, 2.9) * rz(24) * rx(10) * ry(90))) end, METAL)
		local function dome(r, h) return G.lathe({ { r, 0 }, { r * 0.86, h * 0.55 }, { r * 0.5, h * 0.9 }, { 0, h } }, { n = 14 }) end
		lenses.add(function() return G.both(G.move(dome(0.28, 0.17), BLINK)) end, c(238, 128, 34))
		------------------------------ stripes over the whole car, scoop on the hood
		local function stripe(name, fn, nu, o, a, b) s:mesh(name, function() return steady(G.both(hollow(G.skin(function(p, t) return fn(p, lerp(0.16, 1.84, t)) end, { nu = nu, nv = 3, out = 0.05, deep = 0.06, mid = o or body.mid }))), a, b) end, WHITE, "Paint") end
		stripe("mustank.stripes.hood", function(p, z) return body.top(lerp(tip(z) + 0.12, -4.9 + 0.035 * z * z, p), z) end, 14, nil, V(0.45, 1.9, 0), V(0, 7.85, 0))
		stripe("mustank.stripes.trunk", function(p, z) return body.top(lerp(10.42, 13.38, p), z) end, 4, nil, V(-0.88, 1.9, 0), V(0, 7.85, 0))
		if over then stripe("mustank.stripes.roof", function(p, z) local q = z / 3.6; return top(lerp(-1.5 + 0.3 * q * q, 4.24 + 0.3 * q * q, p), q) end, 9, mid, V(-1.83, 1.9, 0), V(0, 7.85, 0)) end
		local function hump(p, t) local x, q = lerp(-9.6, -4.98, p), lerp(-1, 1, t); return body.top(x, q * 1.3) + V(0, 0.36 * (1 - p) ^ 0.7 * (1 - abs(q) ^ 5) + 0.03, 0) end
		s:mesh("mustank.white", function() -- the smooth white parts: ends of the stripes, scoop, band with the name
			local function up(f, y0, y1, o, n, d) return G.both(hollow(G.skin(function(p, t) return f(lerp(y0, y1, p), lerp(0.16, 1.84, t)) end, { nu = n or 1, nv = 3, out = d or 0.05, deep = 0.06, mid = o }))) end
			local function strip(x0, x1, y0, y1, cut) return body.pair(function(p, t) local y = lerp(y0, y1, t); return body.side(lerp(x0 + cut * (1 - t), x1 - 0.1 * t, p), y) end, { nu = 6, nv = 1, out = 0.06, deep = 0.06 }) end
			return G.join(
				up(lip, 0, 2, V(-12, 4, 0), 2), up(function(y, z) return face(z, y) end, 3.33, 3.45, V(0, 4, 0)), up(function(y, z) return V(pan(z), y, z) end, 2.02, 3.2, V(0, 2.4, 0)), -- nose
				up(function(p, z) return body.top(lerp(-4.9 + 0.035 * z * z, cowl(z) + 0.02, p), z) end, 0, 1, body.mid), up(function(p, z) return body.top(lerp(sill(z, -0.04), 10.44, p), z) end, 0, 1, body.mid), -- in front of the windows
				up(function(p, z) return body.top(lerp(13.36, 13.94, p), z) end, 0, 1, body.mid), up(function(y, z) return V(13.9, y, z) end, 3.14, 5.42, V(0, 4, 0), 1, 0.07), up(skirt, 0, 1, V(11, 4, 0), 4), -- tail
				hollow(G.skin(hump, { nu = 8, nv = 14, out = 0.02, deep = 0.07, mid = body.mid })),
				strip(-6.75, 5.3, 2.4, 2.47, 0), strip(-6.75, 5.3, 1.62, 1.69, 0), strip(-3.05, 5.3, 1.79, 2.3, 0.25), strip(-6.75, -6.5, 1.69, 2.4, 0))
		end, WHITE, "Smooth")
		soft.add(function() return hollow(G.skin(function(p, t) return hump(p, lerp(0.439, 0.561, t)) end, { nu = 8, nv = 1, out = 0.05, deep = 0.05, mid = body.mid })) end, LACK)
		soft.add(function() return G.move(block(1.9, 0.2, 0.3, 0.09), CF(-9.36, body.top(-9.4, 0).Y + 0.17, 0) * ry(-90)) end, BLACK)
		------------------------------ smooth red places where the studs would be cut: in front of both windows, trunk edge, tail, around scoop, handle and name
		soft.add(function()
			local function top3(f0, f1, z0, z1, nu, nv) return G.both(hollow(body.panel(function(p, t) local z = lerp(z0, z1, t); return body.top(lerp(f0(z), f1(z), p), z) end, { nu = nu, nv = nv, out = 0.03, deep = 0.06 }))) end
			local function flat(x0, x1, y0, y1, nu, nv, lean) return G.both(hollow(body.panel(function(p, t) local y = lerp(y0, y1, t); return body.side(lerp(x0, x1, p) + (lean or 0) * t, y) end, { nu = nu, nv = nv, out = 0.03, deep = 0.06 }))) end
			local function knot(q, t) local i = min(floor(t * (#q - 1) + 1e-6), #q - 2); return q[i + 1] + (q[i + 2] - q[i + 1]) * (t * (#q - 1) - i) end -- along a list of values
			local function open(c, k, y) return c + k * sqrt(max(2.3 ^ 2 - (y - 1.95) ^ 2, 0)) end -- edge of the wheel opening at this height
			local function over(c, x0, x1) -- above a wheel
				return body.panel(function(p, t)
					local x = lerp(x0, x1, p)
					return body.side(x, lerp(max(3.4, 1.95 + sqrt(max(2.3 ^ 2 - (x - c) ^ 2, 0))), DENT(x) > 0.02 and LINE(x) - 0.13 or 4.4, t))
				end, { nu = 8, nv = 2, out = 0.03, deep = 0.06 })
			end
			local tail = {}
			for i = 0, 14 do local p = body.at(13.9, 2 + i / 2); table.insert(tail, { p.Z * 0.99, p.Y - 0.01 }) end
			for i = 13, 0, -1 do local p = tail[i + 1]; table.insert(tail, { -p[1], p[2] }) end
			return G.join(
				top3(function(z) return -4.9 + 0.035 * z * z end, function(z) return cowl(z) + 0.04 end, 1.83, 4.1, 2, 4), top3(function(z) return sill(z, -0.05) end, function() return 10.42 end, 1.83, 3.95, 2, 8), top3(function() return 13.38 end, function() return 13.92 end, 1.83, 4.6, 1, 5),
				hollow(plate(tail, function(z, y, d) return V(13.9 + d, y, z) end, { out = 0.03, deep = 0.06, mid = { 0, 4.4 }, rings = 1 })),
				G.both(hollow(G.join( -- foot of the rear posts and the ledge behind the front bumper
					G.skin(function(p, t) local x = lerp(7.8, 10.34, p); return side(x, lerp(5.2, roofY(x), t)) end, { nu = 9, nv = 4, out = 0.06, deep = 0.06, mid = mid }),
					G.skin(function(p, t) local z = lerp(0.02, 5.02, t); local x = pan(z) - 0.02; return knot({ V(x, 2.93, z), V(x, 3.25, z), V(-12.3, 3.25, z) }, p) end, { nu = 2, nv = 14, out = 0.01, deep = 0.06, mid = V(-12.2, 2.5, 0) })))),
				flat(3.08, 5.42, 2.56, 4.12, 3, 4), flat(2.3, 3.2, 4.48, 5.24, 1, 4),
				G.both(hollow(body.panel(function(p, t) local x = lerp(-6.52, -2.9, p); return knot({ body.side(x, 1.7), body.at(x, 1.5), body.side(x, 2.39) }, t) end, { nu = 5, nv = 2, out = 0.03, deep = 0.06 }))),
				G.both(hollow(G.join( -- up to the next line between two studs: fender behind the headlight, corner below the bumper, around both wheels, folded lower part of the door
					G.skin(function(p, t) return body.at(lerp(-12.52, -11.75, p), knot({ 1, 1.5, 2, 3, 4, 5, 5.2, 5.4, 5.6, 5.8, 6, 7 }, t)) end, { nu = 1, nv = 11, out = 0.03, deep = 0.06, mid = body.mid }),
					G.skin(function(p, t) local q = knot({ 4, 4.3, 4.6, 4.85, 5.08, 5 }, p); return V(lerp(pan(q), -11.9, max(0, p * 5 - 4)), lerp(1.99, 3.22, t), q) end, { nu = 5, nv = 1, out = 0.025, deep = 0.05, mid = V(-11.5, 2.6, 3.5) }),
					over(FX, -10.75, -6.75), over(RX, 5.25, 9.25),
					body.panel(function(p, t) local y = lerp(1.78, 3.4, t); return body.side(lerp(-11.75, min(open(FX, -1, y), -10.75), p), y) end, { nu = 2, nv = 4, out = 0.03, deep = 0.06 }),
					body.panel(function(p, t) local y = lerp(1.87, 3.4, t); local x = lerp(open(RX, 1, y), 10.25, p); return body.side(x, t == 0 and SILL(x) or y) end, { nu = 2, nv = 4, out = 0.03, deep = 0.06 }),
					body.panel(function(p, t) local x = lerp(10.25, 12.2, p); return body.side(x, lerp(SILL(x), 2.4, t)) end, { nu = 3, nv = 1, out = 0.03, deep = 0.06 }),
					body.panel(function(p, t) local x = lerp(open(FX, 1, lerp(2.41, 3.4, t)), 3.25, p); return knot({ body.side(x, 2.41), body.at(x, 2), body.at(x, 3), body.side(x, 3.4) }, t) end, { nu = 14, nv = 3, out = 0.03, deep = 0.06 })))),
				G.both(hollow(G.join( -- rim at the rear end, lower rear corner and the panel below the bumper
					G.skin(function(p, t) return body.at(knot({ 13.26, 13.4, 13.7, 13.93 }, p), knot({ 1, 1.5, 2, 3, 4, 5, 5.2, 5.4, 5.6, 5.8, 6 }, t)) end, { nu = 3, nv = 10, out = 0.035, deep = 0.06, mid = body.mid }),
					body.panel(function(p, t) local x = lerp(12.1, 13.88, p); return body.side(x, lerp(SILL(x) + 0.01, 3.42, t)) end, { nu = 5, nv = 3, out = 0.03, deep = 0.06 }),
					G.skin(function(p, t) return skirt(p, 4.86 - 4.86 * (1 - t) ^ 1.5) end, { nu = 4, nv = 10, out = 0.02, deep = 0.05, mid = V(11, 4, 0) })))))
		end, LACK)
		------------------------------ sides: name, scoop in front of the rear wheel, thin gaps, handles, mirrors
		for _, k in { 1, -1 } do
			local p, a = body.side(-4.85, 2.045), math.deg(math.atan2(body.side(-4.85, 2.35).Z - body.side(-4.85, 1.75).Z, 0.6))
			s:text(CF(-4.85, 2.045, (p.Z + 0.07) * k) * ry(k > 0 and 0 or 180) * rx(a), 3.2, 0.64, label, { color = c(240, 238, 232), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic) })
		end
		local function ear(p, t) local y = lerp(2.62, 4.3, t); local x = lerp(3.45 + 0.42 * t, 5.35, p); return body.side(x, y) + V(0, 0, 0.44 * (1 - p) ^ 0.8 * min(1, 4 * t + 0.35) * (1 - t ^ 7)) end
		soft.add(function() return hollow(body.pair(ear, { nu = 5, nv = 10, out = 0.05, deep = 0.1 })) end, LACK, 40)
		soft.add(function() return hollow(body.pair(function(p, t) local y = lerp(2.7, 4.12, t); return body.side(lerp(3.02 + 0.4 * t + 0.3 * t ^ 4, 3.8 + 0.42 * t, p), y) end, { nu = 2, nv = 8, out = 0.07, deep = 0.05 })) end, BLACK)
		soft.add(function()
			local function flank(x, y) return body.side(x, y) + V(0, 0, y < 3.4 and 0.04 or 0.012) end
			local function deck(x, z) return body.top(x, z) + V(0, 0.03, 0) end
			local thin, long, line = { n = 3, step = 0.4 }, { n = 3, step = 1.5 }, {}
			for i = 0, 10 do local x = lerp(-9.35, 3.25, i / 10); line[i + 1] = { x, LINE(x) - 0.02 } end
			return G.join(G.both(G.join(
				wire({ { -4.02, 5.24 }, { -3.76, 4.72 }, { -3.72, 3.9 }, { -3.78, 2.8 }, { -3.85, 2.54 } }, flank, 0.042, false, thin), wire({ { -3.85, 2.54 }, { 3, 2.54 } }, flank, 0.042, false, long), wire({ { 3.25, 4.24 }, { 3.25, 4.8 }, { 3.42, 5.26 } }, flank, 0.042, false, thin), wire(line, flank, 0.034, false, { n = 3 }),
				wire({ { -13.42, 3.8 }, { -11, 3.92 }, { -8, 4 }, { -6, 4.06 }, { -4.62, 4.14 } }, deck, 0.045, false, long), wire({ { 11.25, 1.8 }, { 11.25, 3.86 }, { 11.45, 4 }, { 12.5, 4.05 }, { 13.9, 4.1 } }, deck, 0.042, false, long))),
				wire({ { 11.25, -1.9 }, { 11.25, 1.9 } }, function(x, z) return deck(x, z) + V(0, 0.04, 0) end, 0.042, false, long),
				wire({ { -4.62, -4.14 }, { -4.8, -1.9 }, { -4.92, 0 }, { -4.8, 1.9 }, { -4.62, 4.14 } }, function(x, z) return deck(x, z) + V(0, 0.03, 0) end, 0.042, false, long),
				G.tube({ V(13.95, 5.4, -4.08), V(13.96, 5.06, -4.02), V(13.96, 5.06, 4.02), V(13.95, 5.4, 4.08) }, 0.04, { n = 4 }))
		end, DARK)
		chrome.add(function() -- handles, mirrors, hood pins, exhaust, rings of the reversing lamps
			local t = {}
			table.insert(t, G.move(block(0.95, 0.15, 0.14, 0.07, 0.03), CF(body.side(3.05, 4.92) + V(-0.45, 0, 0.1))))
			table.insert(t, G.move(G.scale(G.lathe({ { 0, 0 }, { 0.22, 0.05 }, { 0.36, 0.22 }, { 0.4, 0.42 }, { 0.36, 0.46 }, { 0, 0.42 } }, { n = 12 }), 0.8, 1, 0.98), CF(-3.62, 5.86, 5.06) * rz(-80)))
			table.insert(t, G.tube({ V(-3.75, 5.28, 4.84), V(-3.68, 5.46, 4.96), V(-3.45, 5.75, 5.05) }, 0.075, { n = 5 }))
			table.insert(t, G.move(G.lathe({ { 0.25, 0 }, { 0.25, 0.04 }, { 0.08, 0.08 }, { 0.08, 0.14 }, { 0, 0.17 } }, { n = 10 }), CF(body.top(-12.8, 2.75))))
			table.insert(t, G.move(G.lathe({ { 0.24, 0 }, { 0.24, 1.9 }, { 0.17, 1.9 }, { 0.17, 1.4 }, { 0, 1.4 } }, { n = 10 }), CF(12, 2.22, 2.7) * rz(-88)))
			table.insert(t, G.move(G.lathe({ { 0.145, 0 }, { 0.245, 0.04 }, { 0.26, 0.22 }, { 0.215, 0.22 }, { 0.2, 0.14 } }, { n = 12, closed = true }), CF(13.72, 2.95, 3.5) * rz(-90)))
			return G.both(G.join(table.unpack(t)))
		end, METAL)
		------------------------------ tail: lower panel, lights, round cap, name, number plates
		s:mesh("mustank.valance", function()
			local t = { { 12.4, -4.62 }, { 12.4, 4.62 } }
			for i = 0, 12 do local z = lerp(4.62, -4.62, i / 12); table.insert(t, { rear(abs(z)), z }) end
			return steady(G.move(G.extrude(t, 0.95, { up = true, bevel = 0.06 }), CF(0, 2.56, 0)), V(4, 4.42, 0))
		end, RED, "Paint")
		lenses.add(function() return G.both(G.move(dome(0.21, 0.1), CF(13.86, 2.95, 3.5) * rz(-90))) end, c(196, 201, 208))
		local TAIL, w = CF(14, 4.44, 3.86) * ry(90), 1.2 / bars
		s:mesh(bars == 3 and "mustank.tailframes" or "mustank.tailframes.fake", function() -- one chrome frame around all, a thin one around every red bar
			local t = { G.frame(G.roundRect(1.36, 1, 0.16, 3), G.roundRect(1.2, 0.84, 0.1, 3), 0.26, { bevel = 0.04 }) }
			for i = 1, bars do table.insert(t, G.move(G.frame(G.roundRect(w - 0.03, 0.83, 0.06, 1), G.roundRect(w - 0.13, 0.73, 0.03, 1), 0.2), CF(-0.6 + w * (i - 0.5), 0, 0.01))) end
			return tint({ { G.both(G.move(G.join(table.unpack(t)), TAIL)), METAL } })
		end, c(255, 255, 255), "Chrome")
		soft.add(function() return G.both(G.move(G.cube(1.24, 0.9, 0.1), CF(13.92, 4.44, 3.86) * ry(90))) end, BLACK)
		s:mesh(bars == 3 and "mustank.taillights" or "mustank.taillights.fake", function()
			local t = {}
			for i = 1, bars do table.insert(t, G.move(G.extrude(G.roundRect(w - 0.13, 0.73, 0.03, 1), 0.2, { bevel = 0.05 }), CF(-0.6 + w * (i - 0.5), 0, 0.02))) end
			return G.both(G.move(G.join(table.unpack(t)), TAIL))
		end, c(206, 16, 30), "Gloss")
		local CAP = CF(13.95, 4.42, 0) * rz(-90)
		chrome.add(function() return G.join(G.move(G.lathe({ { 0.38, -0.05 }, { 0.38, 0.16 }, { 0.34, 0.23 }, { 0.29, 0.23 }, { 0.27, 0.13 }, { 0, 0.13 } }, { n = 22 }), CAP), G.move(G.lathe({ { 0.13, -0.05 }, { 0.13, 0.05 }, { 0.09, 0.08 }, { 0, 0.05 } }, { n = 12 }), CF(13.95, 5.24, 0) * rz(-90))) end, METAL) -- the cap and the small lock above it
		soft.add(function() return G.move(G.lathe({ { 0.27, 0.08 }, { 0.27, 0.15 }, { 0, 0.15 } }, { n = 20 }), CAP) end, c(140, 12, 22))
		shoe(0.19, CF(14.12, 4.41, 0) * ry(90), c(204, 206, 210))
		soft.add(function() return G.move(G.cube(0.92, 0.3, 0.08), CF(13.95, 4.5, -2.5) * ry(90)) end, c(34, 35, 42))
		s:text(CF(14.02, 4.5, -2.5) * ry(90), 0.86, 0.27, label, { color = c(226, 228, 232), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		for _, at in { CF(13.98, 2.88, 0) * ry(90), CF(-13.58, 2.42, 0) * ry(-90) } do
			chrome.add(function() return G.move(G.frame(G.roundRect(2.14, 0.9, 0.1, 2), G.roundRect(1.96, 0.74, 0.05, 2), 0.14), at * CF(0, 0, 0.02)) end, TRIM)
			soft.add(function() return G.move(G.cube(2, 0.78, 0.1), at) end, c(28, 40, 74))
			s:text(at * CF(0, -0.01, 0.06), 1.68, 0.6, "LUCKY 7", { color = c(236, 214, 150), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		end
		soft.done(); chrome.done(); lenses.done()
		------------------------------ every four seconds a small puff at the exhaust. The first one still sits in the pipe, so nothing sticks to it at rest
		for i, q in { { 13.74, 2.28, 0.28 }, { 14.35, 2.36, 0.4 }, { 14.95, 2.6, 0.6 } } do all:limb("Puff" .. i, nil, "frame " .. i .. " 12 4"):ball(q[1], q[2], 2.72, q[3], c(206, 208, 213), "Smooth") end
		------------------------------ wheels: deep chrome rims with five dark wedges between polished edges
		local function rim(k, r, w)
			k:mesh("mustank.wheel", function() -- normal size: tire radius 1
				local function turned(p, n) return G.move(G.lathe(p, { n = n, closed = true }), rx(90)) end
				local edges = {}
				for _, e in { -1, 1 } do table.insert(edges, G.spin(G.tube({ V(e * 0.056, 0.12, -0.02), V(e * 0.18, 0.575, -0.1) }, 0.022, { n = 3 }), 5, "z")) end
				return tint({
					{ turned({ { 0.55, -0.24 }, { 0.57, -0.1 }, { 0.63, -0.02 }, { 0.65, -0.24 } }, 20), c(46, 49, 57) },
					{ G.spin(G.loft({ { V(0.05, 0.12, -0.04), V(-0.05, 0.12, -0.04), V(-0.05, 0.12, -0.12), V(0.05, 0.12, -0.12) }, { V(0.18, 0.575, -0.12), V(-0.18, 0.575, -0.12), V(-0.18, 0.575, -0.2), V(0.18, 0.575, -0.2) } }), 5, "z"), c(50, 53, 61), 30 },
					{ G.join(table.unpack(edges)), TRIM },
					{ turned({ { 0.62, -0.04 }, { 0.635, 0.02 }, { 0.67, 0.05 }, { 0.71, 0.05 }, { 0.72, -0.01 } }, 24), METAL, 30 },
					{ turned({ { 0.555, -0.14 }, { 0.565, -0.09 }, { 0.59, -0.075 }, { 0.6, -0.12 } }, 20), METAL, 30 },
					{ G.move(G.lathe({ { 0.13, -0.12 }, { 0.13, 0.04 }, { 0.105, 0.08 }, { 0, 0.09 } }, { n = 14 }), rx(90)), METAL, 30 },
				})
			end, c(255, 255, 255), "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.42) })
		end
		for _, q in { { "FrontLeft", FX, 4.42 }, { "FrontRight", FX, -4.42 }, { "RearLeft", RX, 4.42 }, { "RearRight", RX, -4.42 } } do wheel(all, q[1], q[2], q[3], R, 1.3, rim, nil, { disc = false, back = c(24, 25, 30) }) end
	end)

	------------------------------------------------------------------------------------------------
	-- MANXTER: orange beach buggy. Fenders like waves, no doors, fat tires outside the body, white soft roof, bare engine with a silver exhaust
	-- Studs stand in rows between the lines: two fields on the hood, one row along every fender, in the dip beside the seats and on the edge at the back. Everything that bends two ways is smooth
	Items.add("manxter", { name = "Manxter", family = "Cars", level = "Epic", yaw = 35, row = 22 }, function(all)
		local GOLD, LACK, LINE = c(228, 144, 30), c(202, 120, 22), c(150, 84, 12) -- LACK = the same colour for smooth parts, which come out lighter
		local NIGHT, SEAT, TRIM, WHITE, METAL, SPUN = c(24, 25, 30), c(36, 38, 45), c(186, 189, 195), c(255, 255, 255), polish(1, false, 0.36), polish(1, true)
		local spokes, top, label, deep = all:check("count", 5, 6), all:check("color", c(240, 132, 30), c(196, 18, 28)), all:check("label", "MANXTER", "MANXTOR"), all:check("seams", true, false)
		local FX, RX = -9, 6.63
		local s = all:limb("Body", CF(), "slide y 0.06 2.4; turn z 0.35 2.4 sine 0.25") -- soft springs: up and down, front and rear a little out of step
		local soft, chrome, lenses = pile(s, "manxter.smooth", "Smooth"), pile(s, "manxter.chrome", "Chrome"), pile(s, "manxter.lenses", "Gloss")
		local function block(w, h, d, r, b) return G.extrude(G.roundRect(w, h, r, 3), d, { bevel = b }) end -- box with round corners, faces +Z
		local function box(x, y, z, cf) return G.move(G.cube(x, y, z), cf) end
		local function turned(p, n, cf, closed) return G.move(G.lathe(p, { n = n, closed = closed }), cf or CF()) end -- round things, they stand on Y
		local function pipe(q, r, n, across) -- bent pipe through these points. across: q is only one half, the other one is the same on the other side of the car
			local t, a = path(q, across and 3 or 2), {}
			for i, p in t do a[i] = V(p[1], p[2], p[3]) end
			if across then for i = #t - 1, 1, -1 do table.insert(a, V(t[i][1], t[i][2], -t[i][3])) end end
			return G.tube(a, r, { n = n or 7 })
		end
		------------------------------ body: the hood and one long wavy side, points read off four photos
		local hood = net(whole({ -- middle, half way, shoulder, crease beside the fender
			{ { -11.55, 2.98, 0 }, { -11.5, 2.98, 1.2 }, { -11.38, 3, 2.05 }, { -11.3, 3.02, 2.46 } },
			{ { -11.95, 3.32, 0 }, { -11.9, 3.32, 1.25 }, { -11.75, 3.3, 2.1 }, { -11.6, 3.28, 2.52 } },
			{ { -12.06, 3.75, 0 }, { -12, 3.72, 1.28 }, { -11.86, 3.63, 2.15 }, { -11.7, 3.5, 2.55 } },
			{ { -11.9, 4.2, 0 }, { -11.84, 4.15, 1.3 }, { -11.7, 4, 2.18 }, { -11.55, 3.78, 2.58 } },
			{ { -11.6, 4.62, 0 }, { -11.52, 4.56, 1.3 }, { -11.36, 4.36, 2.2 }, { -11.2, 4.06, 2.65 } },
			{ { -11.1, 4.96, 0 }, { -11, 4.9, 1.32 }, { -10.82, 4.7, 2.24 }, { -10.65, 4.32, 2.78 } },
			{ { -10.2, 5.4, 0 }, { -10.15, 5.34, 1.38 }, { -10.05, 5.1, 2.34 }, { -10, 4.57, 2.93 } },
			{ { -9.2, 5.68, 0 }, { -9.2, 5.63, 1.45 }, { -9.2, 5.42, 2.44 }, { -9.2, 4.81, 3.12 } },
			{ { -8.1, 5.87, 0 }, { -8.1, 5.84, 1.55 }, { -8.1, 5.68, 2.6 }, { -8.1, 5.04, 3.37 } },
			{ { -6.9, 6.05, 0 }, { -6.9, 6.04, 1.75 }, { -6.9, 5.93, 2.85 }, { -6.9, 5.21, 3.65 } },
			{ { -5.8, 6.22, 0 }, { -5.8, 6.22, 1.95 }, { -5.8, 6.14, 3.12 }, { -5.8, 5.31, 3.89 } },
			{ { -4.7, 6.37, 0 }, { -4.7, 6.37, 2.1 }, { -4.74, 6.33, 3.4 }, { -4.9, 5.3, 4.12 } },
		}))
		local side = net({ -- upper edge (front: crease beside the hood), half way, ridge, folded lip
			{ { -11.7, 3.5, 2.55 }, { -11.13, 4.36, 3.75 }, { -10.64, 5.22, 4.9 }, { -10.46, 5.21, 5.24 } },
			{ { -11.2, 4.06, 2.65 }, { -10.6, 4.84, 3.85 }, { -10.18, 5.6, 5.02 }, { -10, 5.24, 5.42 } },
			{ { -10.5, 4.38, 2.82 }, { -9.95, 5.02, 3.9 }, { -9.6, 5.62, 5.12 }, { -9.5, 5.16, 5.47 } },
			{ { -9.6, 4.7, 3.03 }, { -9.1, 5.14, 4 }, { -8.8, 5.54, 5.16 }, { -8.75, 5.07, 5.5 } },
			{ { -8.5, 4.96, 3.28 }, { -8.15, 5.22, 4.1 }, { -7.95, 5.46, 5.18 }, { -7.9, 5.01, 5.5 } },
			{ { -7.4, 5.15, 3.54 }, { -7.2, 5.29, 4.22 }, { -7.1, 5.4, 5.17 }, { -7.1, 4.95, 5.48 } },
			{ { -6.4, 5.26, 3.76 }, { -6.4, 5.32, 4.34 }, { -6.45, 5.34, 5.12 }, { -6.5, 4.83, 5.43 } },
			{ { -5.6, 5.32, 3.94 }, { -5.75, 5.28, 4.44 }, { -5.9, 5.17, 5.03 }, { -6, 4.57, 5.34 } },
			{ { -5, 5.27, 4.13 }, { -5.2, 5.1, 4.5 }, { -5.42, 4.84, 4.93 }, { -5.5, 4.22, 5.2 } },
			{ { -4.4, 5.06, 4.3 }, { -4.65, 4.88, 4.56 }, { -4.8, 4.58, 4.83 }, { -4.9, 4, 5.06 } },
			{ { -3.6, 5, 4.37 }, { -3.7, 4.82, 4.57 }, { -3.8, 4.5, 4.77 }, { -3.9, 3.97, 4.98 } },
			{ { -2.2, 5.03, 4.4 }, { -2.3, 4.84, 4.57 }, { -2.4, 4.52, 4.74 }, { -2.4, 4.08, 4.93 } },
			{ { -0.7, 5.14, 4.4 }, { -0.8, 4.95, 4.58 }, { -0.8, 4.66, 4.75 }, { -0.8, 4.27, 4.93 } },
			{ { 0.8, 5.36, 4.4 }, { 0.8, 5.17, 4.6 }, { 0.9, 4.95, 4.79 }, { 1, 4.6, 4.98 } },
			{ { 2, 5.62, 4.4 }, { 2.1, 5.48, 4.64 }, { 2.2, 5.32, 4.9 }, { 2.4, 5, 5.12 } },
			{ { 2.8, 6.02, 4.4 }, { 2.95, 5.88, 4.7 }, { 3.05, 5.8, 5.02 }, { 3.25, 5.42, 5.28 } },
			{ { 3.4, 6.6, 4.38 }, { 3.6, 6.42, 4.76 }, { 3.75, 6.28, 5.12 }, { 4, 5.72, 5.4 } },
			{ { 4.2, 6.9, 4.34 }, { 4.4, 6.72, 4.78 }, { 4.6, 6.5, 5.17 }, { 4.9, 5.94, 5.46 } },
			{ { 5.4, 7, 4.3 }, { 5.6, 6.8, 4.77 }, { 5.8, 6.58, 5.18 }, { 6, 6.05, 5.49 } },
			{ { 6.7, 7.08, 4.24 }, { 6.9, 6.87, 4.74 }, { 7.1, 6.63, 5.17 }, { 7.25, 6.1, 5.49 } },
			{ { 7.7, 7.15, 4.15 }, { 7.95, 6.92, 4.66 }, { 8.15, 6.62, 5.08 }, { 8.4, 6.04, 5.44 } },
			{ { 8.25, 7.2, 3.95 }, { 8.6, 6.95, 4.42 }, { 8.88, 6.5, 4.78 }, { 9.1, 5.82, 5.05 } },
			{ { 8.4, 7.24, 3.4 }, { 8.95, 7, 3.85 }, { 9.32, 6.42, 4.15 }, { 9.42, 5.56, 4.3 } },
			{ { 8.45, 7.28, 2.7 }, { 9.15, 7.06, 3 }, { 9.6, 6.46, 3.2 }, { 9.7, 5.48, 3.35 } },
			{ { 8.5, 7.3, 2 }, { 9.25, 7.12, 2.2 }, { 9.78, 6.56, 2.35 }, { 9.92, 5.56, 2.45 } },
			{ { 8.5, 7.32, 1.5 }, { 9.3, 7.16, 1.55 }, { 9.82, 6.68, 1.6 }, { 10, 5.76, 1.66 } },
			{ { 8.5, 7.33, 1.1 }, { 9.3, 7.2, 1.1 }, { 9.7, 6.98, 1.1 }, { 9.86, 6.74, 1.12 } },
			{ { 8.5, 7.33, 0 }, { 9.3, 7.22, 0 }, { 9.72, 7.02, 0 }, { 9.88, 6.8, 0 } },
		})
		local function mid(p) return V(math.clamp(p.X, -9.5, 7.3), 3.9, p.Z * 0.3) end
		local function under(p) -- a point below the side: which way is outside changes from the front fender to the corner at the back
			return p - V(-1.5, 3, 0.5):Lerp(V(0, 1.5, 3), math.clamp((p.X + 6) / 3, 0, 1)):Lerp(V(3, 2, 1), math.clamp(p.X - 7.5, 0, 1))
		end
		local onHood = finder(hood, "X", "Z", { 4, 12, 1, 7 }, mid)
		local function sheet(i0, i1, j0, j1, out, along) return side.mesh({ from = i0, to = i1, first = j0, last = j1, along = along or 2, across = { 2, 2, 3 }, out = out, deep = 0.12, mid = under }) end
		local function bonnet(i0, i1, j0, j1, out) return hood.mesh({ from = i0, to = i1, first = j0, last = j1, along = 2, across = 2, out = out, deep = 0.12, mid = mid }) end
		------------------------------ paint. Left and right are shapes of their own, so that every row of studs lies in the middle of its place (z = 4.5 in front, 4.75 behind)
		s:mesh("manxter.hood", function() return steady(hollow(bonnet(4.65, 12, 1, 7)), V(-10, 1.6, 0), V(-3.69, 8.92, 0)) end, GOLD, "Paint")
		s:mesh("manxter.nose", function() return steady(hollow(bonnet(1, 4.65, 1, 7)), V(-7, 2.26, 3.55)) end, GOLD, "Paint")
		for _, k in { 1, -1 } do
			local function paint(part, draw, ...)
				local spots = { ... }
				s:mesh("manxter." .. part .. (k > 0 and ".left" or ".right"), function() local m = steady(hollow(draw()), table.unpack(spots)); return k > 0 and m or flip(m) end, GOLD, "Paint")
			end
			paint("front", function() return sheet(1, 15.5, 1, 4) end, V(4, 3.9, -3.5), V(-9, 0.5, 5), V(3.95, 7.59, 3.93))
			paint("rear", function() return sheet(15.5, 24, 1, 4) end, V(2.38, 2.3, 3), V(9.92, 6.45, 3.82))
		end
		s:mesh("manxter.back", function() return steady(hollow(G.both(sheet(24, 28, 1, 4))), V(4.74, 2, 0)) end, GOLD, "Paint")
		-- the pressed field on the hood: a soft bank runs around it, dark line at its foot
		local edge = {}
		for _, p in { { -4.72, 3.22 }, { -5.2, 3.2 }, { -6.2, 3.1 }, { -7.1, 2.9 }, { -7.65, 2.5 }, { -7.92, 1.8 }, { -8, 0.9 }, { -8.02, 0 } } do table.insert(edge, p) end
		for i = 7, 1, -1 do table.insert(edge, { edge[i][1], -edge[i][2] }) end
		edge = path(edge, 2)
		local function bank(k, w, d) -- a place w outside of the edge of the field and d above the hood
			local a, b, p = edge[max(k - 1, 1)], edge[min(k + 1, #edge)], edge[k]
			local x, z = b[2] - a[2], a[1] - b[1]
			local l = sqrt(x * x + z * z) * (x * (p[1] + 5.5) + z * p[2] < 0 and -1 or 1)
			return onHood(p[1] + x / l * w, p[2] + z / l * w, d)
		end
		soft.add(function() -- the smooth parts of the body, a little above the paint: front of the fenders, folded lips, the slopes of the wave, rear corners
			local t = {}
			for i, q in { { 1, 3, 1, 4 }, { 3, 8, 2.8, 4 }, { 5.4, 8, 1, 1.9 }, { 8, 10, 1, 4 }, { 10, 12.9, 1, 1.55 }, { 12.9, 17.9, 1, 4 }, { 17.9, 21.15, 2.7, 4 }, { 21.15, 24, 1, 4 }, { 24, 28, 1.95, 4 } } do t[i] = sheet(q[1], q[2], q[3], q[4], 0.03) end
			table.insert(t, bonnet(4.65, 9.35, 1, 2.4, 0.03)); table.insert(t, bonnet(9.35, 12, 1, 1.7, 0.02))
			return hollow(G.both(G.join(table.unpack(t))))
		end, LACK)
		soft.add(function()
			return hollow(G.skin(function(p, t) local q = ({ { -0.03, -0.03 }, { 0.03, 0.1 }, { 0.33, 0.08 }, { 0.68, -0.03 } })[floor(t * 3 + 1.5)]; local k = floor(p * (#edge - 1) + 1.5); return bank(k, q[1], q[2] * min(1, 0.25 + 0.25 * min(k - 1, #edge - k))) end, { nu = #edge - 1, nv = 3, out = 0, deep = 0.05, mid = V(-6, 0, 0) }))
		end, LACK)
		soft.add(function() -- lines: foot of the bank, crease across the nose
			local a, b = {}, {}
			for k = 1, #edge do a[k] = bank(k, -0.03, 0.01) end
			for j = 1.1, 6.95, 0.45 do table.insert(b, hood.at(4.65, j) + V(-0.01, 0.01, 0)) end
			return G.join(G.tube(a, 0.035, { n = 3 }), G.tube(b, 0.03, { n = 3 }))
		end, LINE)
		soft.add(function() -- dark lines between hood and fenders
			local t = {}
			for i = 5, 23 do local p = hood.at(i / 2 + 0.5, 7); t[#t + 1] = V(p.X, p.Y + 0.02, -p.Z + 0.02) end
			return G.both(G.tube(t, 0.05, { n = 4 }))
		end, c(96, 54, 10))
		soft.add(function() -- the fenders are dark from below, at the rear corners a little thicker (the lamp pods reach in there)
			return behind(G.both(G.join(side.mesh({ first = 1.15, along = 2, across = 1, out = -0.03, deep = 0.08, mid = under }), side.mesh({ from = 20.5, to = 24.5, first = 1.6, last = 3.8, along = 2, across = 1, out = -0.06, deep = 0.2, mid = under }))))
		end, NIGHT)
		local function walls(from, to, first) -- inner walls of the open tub
			local q = {}
			for i = 9, 22 do
				local p = side.at(i, 1)
				local low, z = i < 15 and 2.4 or i == 15 and 2.6 or i == 16 and 3.4 or 4, i < 15 and 4.02 or i == 15 and 3.8 or 3.5
				q[#q + 1] = { { p.X, p.Y + 0.02, p.Z - 0.02 }, { p.X, lerp(p.Y, low, i < 15 and 0.17 or 0.25), z + 0.04 }, { p.X, low, z } }
			end
			return G.both(net(q).mesh({ from = from, to = to, first = first, along = 1, across = 2, deep = 0.12, mid = function(p) return V(p.X, p.Y, p.Z + 5) end }))
		end
		soft.add(function() return lid(walls()) end, function(n) return n.X < -0.7 and NIGHT or LACK end)
		soft.add(function() return inner(G.join(walls(1, 7, 1.1), walls(7, 14))) end, NIGHT) -- dark towards the wheels
		soft.add(function() return G.move(block(0.9, 0.14, 7.8, 0.06), CF(8.1, 7.265, 0)) end, LACK) -- edge behind the back seat
		------------------------------ black parts under the body
		s:mesh("manxter.box", function()
			local a = { { -6.95, 4.75 }, { -6.8, 3.1 }, { -6.45, 2.5 }, { -5.2, 2.28 }, { 2.7, 2 }, { 3, 2.6 }, { 3.35, 4.2 }, { 4.2, 5.7 }, { 3, 5.6 }, { 2, 5.15 }, { -0.8, 4.65 }, { -4.6, 4.5 } }
			return steady(G.both(G.move(G.extrude(a, 0.34, { bevel = 0.08 }), CF(0, 0, 4.34))), V(-7.9, 0.6, 4.34))
		end, c(38, 39, 46), "Stud")
		soft.add(function() -- smooth strip above its two rows of studs
			return G.both(G.move(G.extrude({ { -6.9, 4.75 }, { -6.84, 4.1 }, { 3.33, 4.1 }, { 4.2, 5.7 }, { 3, 5.6 }, { 2, 5.15 }, { -0.8, 4.65 }, { -4.6, 4.5 } }, 0.4), CF(0, 0, 4.34)))
		end, c(32, 33, 39))
		soft.add(function() -- dark inside under the hood, floor, wheel wells of the rear, axles, gearbox
			local front = G.extrude({ { -11.1, 3.15 }, { -10.6, 2.75 }, { -6.9, 2.3 }, { -4.9, 2.3 }, { -4.9, 5.2 }, { -7.2, 4.75 }, { -9.6, 4.35 }, { -11.1, 3.8 } }, 5)
			local rear = G.extrude({ { 2.7, 2.5 }, { 7.6, 3.1 }, { 8.6, 4.2 }, { 8.8, 5.6 }, { 8.5, 6.9 }, { 4.3, 6.75 }, { 3.5, 6.4 }, { 3, 4.6 } }, 0.16)
			local t = { front, box(3.2, 2.6, 7.8, CF(-6.4, 3.65, 0)), G.both(G.move(G.extrude({ { -8, 4.3 }, { -4.9, 4.3 }, { -4.9, 5.08 }, { -8, 5.14 } }, 0.3), CF(0, 0, 4.1))), G.both(box(0.6, 0.35, 0.37, CF(3.85, 6.28, 4.17))), box(9.5, 0.4, 8.2, CF(-1.7, 2.3, 0)), G.both(G.move(rear, CF(0, 0, 3.72))), G.both(box(0.3, 2.4, 0.9, CF(2.9, 3.7, 3.95))), box(0.3, 1.6, 7.9, CF(2.95, 3.1, 0)), box(5.6, 0.4, 7.5, CF(5.7, 3.9, 0)), box(0.3, 3, 7.3, CF(8.3, 5.2, 0)), G.both(box(0.14, 0.6, 0.16, CF(-11.28, 2.88, 0.8))) }
			for _, y in { 1.72, 2.4 } do table.insert(t, G.tube({ V(-10, y, -3.9), V(-10, y, 3.9) }, 0.2, { n = 8 })) end
			table.insert(t, G.both(G.join(G.move(block(0.34, 1.9, 0.4, 0.1, 0.05), CF(-10, 2.35, 3.3)), G.tube({ V(-10, 1.75, 3.95), V(-9, 2.35, 3.95) }, 0.18, { n = 6 }), G.tube({ V(-10, 2.4, 3.95), V(-9, 2.55, 3.95) }, 0.16, { n = 6 }))))
			table.insert(t, G.tube({ V(RX, 2.55, -4.2), V(RX, 2.55, 4.2) }, 0.3, { n = 8 }))
			table.insert(t, G.move(block(3.4, 1.5, 1.7, 0.4, 0.15), CF(6.2, 2.6, 0)))
			return G.join(table.unpack(t))
		end, NIGHT)
		chrome.add(function() return G.both(G.move(G.extrude({ { -5.05, 2.3 }, { -5, 1.92 }, { 2.8, 1.66 }, { 2.8, 2.04 } }, 0.4, { bevel = 0.05 }), CF(0, 0, 4.34))) end, c(118, 122, 132)) -- step
		------------------------------ nose: lamps on short stalks, fuel cap, shield with our own sun, plate
		local LAMP = CF(-11.12, 5.8, 3.34) * ry(-90) * rx(-4) -- looks forward
		local onFender = finder(side, "X", "Z", { 1, 8, 1, 4 }, under)
		soft.add(function() -- the fender rises to a small cone below every lamp
			return hollow(G.both(G.skin(function(p, t) local a, r = 2 * math.pi * p, lerp(0.62, 0.1, t); return onFender(-10.5 + cos(a) * r, 3.45 + sin(a) * r, 0.02) + V(0, 0.42 * (0.5 - 0.5 * cos(math.pi * t)), 0) end, { nu = 16, nv = 5, out = 0, deep = 0.05, mid = V(-10.5, 3, 3.45) })))
		end, LACK)
		chrome.add(function() return G.both(G.tube({ V(-10.5, 5.1, 3.45), V(-10.53, 5.25, 3.41), V(-10.56, 5.45, 3.36) }, 0.1, { n = 8 })) end, METAL)
		chrome.add(function() return G.both(turned({ { 0, -1 }, { 0.2, -0.96 }, { 0.36, -0.8 }, { 0.47, -0.52 }, { 0.52, -0.2 }, { 0.53, -0.05 }, { 0.585, -0.02 }, { 0.58, 0.06 }, { 0.53, 0.1 }, { 0.5, 0.02 } }, 18, LAMP * rx(90))) end, METAL)
		soft.add(function() return G.both(turned({ { 0.48, 0.03 }, { 0.495, 0.085 }, { 0.53, 0.08 }, { 0.53, 0.03 } }, 18, LAMP * rx(90), true)) end, NIGHT) -- dark ring around the glass
		local function dome(r) return 0.16 - 0.4 * r * r end -- how far the glass bulges out
		s:limb("Lamps", CF(), "glow 0.75 4.8 up"):mesh("manxter.lamps", function()
			local t, spots = {}, {}
			for _, k in { 1, -1 } do
				local at = CF(-11.12, 5.8, 3.34 * k) * ry(-90) * rx(-4)
				for i = -3, 3 do -- fine lines in the glass
					local x = i * 0.13; local h = sqrt(0.46 ^ 2 - x * x)
					local function on(q, d) local y = h * q; return at * V(x + d, y, dome(sqrt(x * x + y * y)) + 0.012) end
					for n = 0, 2 do local a, b = -1 + n * 2 / 3, -1 + (n + 1) * 2 / 3; table.insert(t, { on(a, -0.016), on(a, 0.016), on(b, 0.016), on(b, -0.016) }) end
				end
				table.insert(spots, turned({ { 0.1, 0 }, { 0.08, 0.035 }, { 0, 0.05 } }, 10, at * CF(0.08, -0.05, dome(0.1)) * rx(90))) -- the yellow bulb
			end
			return tint({ { G.both(turned({ { 0.5, 0.02 }, { 0.49, dome(0.49) }, { 0.34, dome(0.34) }, { 0.17, dome(0.17) }, { 0, dome(0) } }, 18, LAMP * rx(90))), c(172, 182, 188) }, { quads(t), c(112, 120, 128) }, { G.join(table.unpack(spots)), c(238, 186, 40) } })
		end, WHITE, "Gloss")
		local DIALS = { { 6, 2.05, 0.32, 8, 40 }, { 5.95, 0.95, 0.19, 4, -30 }, { 5.95, 0.3, 0.19, 4, 20 } } -- height, place, radius, marks, needle
		chrome.add(function()
			local p = CF(onHood(-8.5, 0)) * rz(10)
			local t = { turned({ { 0.36, -0.1 }, { 0.36, 0.08 }, { 0.3, 0.13 }, { 0.28, 0.21 }, { 0, 0.25 } }, 20, p), G.move(G.extrude({ { -0.42, -0.1 }, { -0.2, -0.17 }, { 0.2, -0.17 }, { 0.42, -0.1 }, { 0.42, 0.1 }, { 0.2, 0.17 }, { -0.2, 0.17 }, { -0.42, 0.1 } }, 0.2, { up = true, bevel = 0.05 }), p * ry(90) * CF(0, 0.21, 0)), turned({ { 0.08, -0.05 }, { 0.08, 0.06 }, { 0, 0.12 } }, 10, CF(onHood(-6.15, 0))) } -- fuel cap, nozzle
			for _, q in DIALS do table.insert(t, turned({ { q[3] - 0.01, 0 }, { q[3] + 0.06, 0 }, { q[3] + 0.04, 0.08 } }, 18, CF(-3.72, q[1], q[2]) * rz(-90), true)) end
			return G.join(table.unpack(t))
		end, METAL)
		local SIGN = CF(-12.06, 4.13, 0) * ry(-90) * rx(-24) -- on the nose, faces the front
		local function shield(k) k *= 0.86; return G.scale(G.extrude({ { -0.5, 0.62 }, { -0.4, 0.68 }, { 0, 0.62 }, { 0.4, 0.68 }, { 0.5, 0.62 }, { 0.5, 0.05 }, { 0.44, -0.3 }, { 0.28, -0.55 }, { 0, -0.72 }, { -0.28, -0.55 }, { -0.44, -0.3 }, { -0.5, 0.05 } }, 0.16, { bevel = 0.04 }), k, k, 1) end
		chrome.add(function() return G.move(shield(0.98), SIGN) end, TRIM)
		soft.add(function() return G.move(shield(0.86), SIGN * CF(0, 0, 0.03)) end, NIGHT)
		lenses.add(function() return G.move(G.scale(G.join(G.extrude(G.circle(0.17, 18), 0.1, { bevel = 0.03 }), G.spin(G.extrude({ { -0.065, 0.21 }, { 0.065, 0.21 }, { 0, 0.4 } }, 0.08), 8, "z")), 0.88, 0.88, 1), SIGN * CF(0, 0.02, 0.12)) end, c(240, 176, 48)) -- a sun with 8 rays
		local PLATE = CF(-11.4, 2.54, 0) * ry(-90) * rx(-14)
		soft.add(function() return box(2.3, 0.62, 0.1, PLATE) end, NIGHT)
		s:text(PLATE * CF(0, -0.01, 0.06), 2.16, 0.52, label, { color = c(222, 224, 228), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		------------------------------ windshield: flat glass in a chrome frame, leans back 26 degrees
		local function W(z, h, d) d = d or 0; return V(-4.82 + 0.4384 * h - 0.8988 * d, 6.6 + 0.8988 * h + 0.4384 * d, z) end -- h = up along the glass, d = towards the front
		local LEAN = ry(-90) * rx(-26)
		chrome.add(function()
			local t = { V(-5.3, 5.2, 4.04), V(-5.12, 5.9, 4), W(3.95, 0), W(3.94, 1.2), W(3.92, 2.15), W(3.82, 2.45), W(3.52, 2.58), W(2, 2.6) }
			for i = #t, 1, -1 do local p = t[i]; table.insert(t, V(p.X, p.Y, -p.Z)) end
			return G.join(G.tube(t, 0.115, { n = 8, flat = 1.25 }), G.move(block(7.8, 0.17, 0.16, 0.05, 0.03), CF(W(0, 0.02, 0.02)) * LEAN))
		end, METAL, 50)
		s:mesh("manxter.windshield", function() return G.move(G.cube(7.8, 2.5, 0.05), CF(W(0, 1.3)) * LEAN) end, c(120, 140, 156), "Gloss", { t = 0.74 })
		soft.add(function() -- black strip under the glass and the two wipers
			local t = { G.move(block(7.9, 0.2, 0.14, 0.04), CF(W(0, -0.17, 0.02)) * LEAN) }
			for _, q in { { { -5.62, 6.27, -1.21 }, { -2.7, 0.98 }, { -3.57, 2 }, { -1.87, 0.02 } }, { { -5.72, 6.25, 1.75 }, { 0, 0.27 }, { -1.37, 0.5 }, { 0.75, 0.2 } } } do
				local a, m = V(q[1][1], q[1][2], q[1][3]), W(q[2][1], q[2][2], 0.16)
				table.insert(t, G.tube({ a + V(0, 0.08, 0), m }, { 0.085, 0.05 }, { n = 6 }))
				table.insert(t, G.tube({ W(q[3][1], q[3][2], 0.1), W(q[4][1], q[4][2], 0.1) }, 0.06, { n = 5 }))
				table.insert(t, turned({ { 0.17, 0 }, { 0.17, 0.16 }, { 0.12, 0.2 }, { 0, 0.2 } }, 12, CF(a - V(0, 0.05, 0))))
			end
			return G.join(table.unpack(t))
		end, NIGHT)
		------------------------------ roll bar with two black belts, white soft roof
		chrome.add(function() return G.join(pipe({ { 3.85, 6.5, 3.97 }, { 3.9, 7.1, 3.95 }, { 4, 8, 3.92 }, { 4.08, 8.72, 3.8 }, { 4.12, 9.08, 3.45 }, { 4.14, 9.16, 2.7 }, { 4.14, 9.2, 0 } }, 0.19, 8, true), G.both(G.tube({ V(4.1, 8.75, 3.76), V(5.6, 8, 3.86), V(7.5, 7.05, 3.96) }, 0.13, { n = 7 }))) end, METAL, 60)
		soft.add(function() return G.both(G.join(G.tube({ V(4.02, 8.36, 3.86), V(3.84, 8.06, 3.75), V(3.62, 7.2, 3.68), V(3.3, 6.2, 3.6), V(2.6, 5.2, 3.55) }, 0.11, { n = 4, flat = 0.35 }), G.tube({ V(4, 8.2, 3.9), V(4.05, 8.5, 3.85) }, 0.23, { n = 8 }))) end, c(30, 31, 37))
		local roof = net(whole({ -- middle, half way, shoulder, upper and lower edge of the hem. In front it comes down round over the corners of the glass
			{ { -4.05, 8.92, 0 }, { -4.05, 8.92, 1.6 }, { -4.04, 8.88, 3 }, { -3.98, 8.7, 3.98 }, { -3.92, 8.52, 4.08 } },
			{ { -4, 9.18, 0 }, { -4, 9.18, 1.6 }, { -3.98, 9.13, 3 }, { -3.95, 8.96, 4.02 }, { -3.88, 8.54, 4.14 } },
			{ { -2.85, 9.57, 0 }, { -2.85, 9.54, 1.6 }, { -2.9, 9.42, 2.95 }, { -2.95, 9.12, 4.06 }, { -2.9, 8.75, 4.17 } },
			{ { -1.4, 9.86, 0 }, { -1.4, 9.8, 1.7 }, { -1.4, 9.62, 3.15 }, { -1.4, 9.25, 4.07 }, { -1.4, 8.94, 4.18 } },
			{ { 0.6, 9.98, 0 }, { 0.6, 9.92, 1.7 }, { 0.6, 9.74, 3.2 }, { 0.6, 9.32, 4.07 }, { 0.6, 9.03, 4.18 } },
			{ { 2.6, 9.97, 0 }, { 2.6, 9.92, 1.7 }, { 2.6, 9.76, 3.2 }, { 2.6, 9.35, 4.07 }, { 2.6, 9.05, 4.18 } },
			{ { 4.2, 9.84, 0 }, { 4.2, 9.8, 1.7 }, { 4.2, 9.68, 3.15 }, { 4.2, 9.35, 4.05 }, { 4.2, 9.06, 4.16 } },
			{ { 4.88, 9.58, 0 }, { 4.88, 9.56, 1.65 }, { 4.85, 9.5, 3.05 }, { 4.8, 9.3, 3.98 }, { 4.76, 9.06, 4.1 } },
			{ { 4.95, 9.18, 0 }, { 4.95, 9.17, 1.6 }, { 4.92, 9.14, 3 }, { 4.88, 9.1, 3.88 }, { 4.8, 9.04, 4.02 } },
		}))
		local function cloth(i0, i1, j0, j1, n, m, out, deep) return roof.mesh({ from = i0, to = i1, first = j0, last = j1, along = n, across = m, out = out, deep = deep or 0.12, mid = V(0.5, 8, 0) }) end
		s:mesh("manxter.roof", function() return steady(hollow(cloth(1.97, 7.2, 1.97, 8.03, 2, 2)), V(-5, 2.3, 0), V(4.99, 2.3, 0)) end, c(228, 228, 222), "Stud")
		soft.add(function() return hollow(G.join(cloth(1, 9, 1, 2, 2, 1, 0.015), cloth(1, 9, 8, 9, 2, 1, 0.015), cloth(1, 2, 2, 8, 1, 2, 0.015), cloth(7.05, 9, 2, 8, 2, 2, 0.015))) end, c(214, 214, 208)) -- the smooth edge that hangs down all around
		soft.add(function() return behind(cloth(1, 9, 1, 9, 2, 1, 0.01, 0.13)) end, c(168, 168, 164)) -- from below
		------------------------------ inside
		local BACK, SIT = CF(1.5, 4.95, 2.3) * rz(-15) * ry(-90), CF(-0.35, 3.55, 2.3) * rz(7) * rx(-90) -- the front seats
		local BENCH = CF(7.3, 5.75, 0) * rz(-12) * ry(-90)
		local function there(at) return CF(0, 0, -4.6) * at end -- the same seat on the other side
		soft.add(function()
			return G.join(G.both(G.join(G.move(block(2.5, 3.5, 0.6, 0.55, 0.2), BACK), G.move(block(2.9, 2.5, 0.75, 0.4, 0.2), SIT))), G.move(block(7.5, 2.7, 0.5, 0.2, 0.12), BENCH), G.move(block(2, 7.4, 0.7, 0.3, 0.15), CF(6.1, 4.55, 0) * rx(-90)),
				G.move(block(0.9, 1.15, 7.9, 0.3, 0.08), CF(-4.15, 5.92, 0))) -- dashboard
		end, SEAT)
		soft.add(function() -- sewn diamonds on the seats: flat strips
			local t = {}
			local function quilt(cf, w, h, a, b) -- on a field w wide and h high, a diamond is a wide and b high
				for _, k in { 1, -1 } do for i = -9, 9 do
					local x, g = i * a, k * a / b
					local y0, y1 = (-w / 2 - x) / g, (w / 2 - x) / g
					local l0, l1 = max(-h / 2, min(y0, y1)), min(h / 2, max(y0, y1))
					if l1 - l0 > 0.12 then
						local d = V(g, 1, 0).Unit
						local e, p, q = V(d.Y, -d.X, 0) * 0.035, V(x + g * l0, l0, 0), V(x + g * l1, l1, 0)
						table.insert(t, { cf * (p - e), cf * (p + e), cf * (q + e), cf * (q - e) })
					end
				end end
			end
			for _, at in { BACK, there(BACK) } do quilt(at * CF(0, -0.25, 0.32), 2, 2.2, 0.56, 0.88) end
			for _, at in { SIT, there(SIT) } do quilt(at * CF(0, 0, 0.395), 2.3, 2, 0.9, 0.56) end
			for _, x in { -1.75, 1.75 } do quilt(BENCH * CF(x, 0.1, 0.27), 2.9, 1.5, 0.58, 0.88) end
			return quads(t)
		end, c(74, 78, 88))
		soft.add(function() -- light edge of the seats
			local t, q = {}, { { -1.24, -0.6 }, { -1.24, 0.6 }, { -1.18, 1.3 }, { -0.95, 1.62 }, { -0.5, 1.75 }, { 0.5, 1.75 }, { 0.95, 1.62 }, { 1.18, 1.3 }, { 1.24, 0.6 }, { 1.24, -0.6 } }
			for i, p in q do t[i] = BACK * V(p[1], p[2], 0.22) end
			return G.join(G.both(G.tube(t, 0.045, { n = 4 })), G.tube({ BENCH * V(-3.7, 1.33, 0.2), BENCH * V(3.7, 1.33, 0.2) }, 0.07, { n = 6 }))
		end, c(118, 121, 128))
		soft.add(function() local t = {}; for i, q in DIALS do t[i] = turned({ { q[3], 0 }, { q[3], 0.03 } }, 16, CF(-3.73, q[1], q[2]) * rz(-90)) end; return G.join(table.unpack(t)) end, c(206, 208, 206)) -- white gauges
		soft.add(function() -- with dark marks and one needle each
			local list = {}
			for _, q in DIALS do
				local o, r = V(-3.694, q[1], q[2]), q[3]
				local function bar(a, r0, r1, w) local d, e = V(0, cos(rad(a)), sin(rad(a))), V(0, -sin(rad(a)), cos(rad(a))) * w; table.insert(list, { o + d * r0 - e, o + d * r1 - e, o + d * r1 + e, o + d * r0 + e }) end
				for i = 1, q[4] do bar(360 * i / q[4], r * 0.7, r * 0.93, r * 0.05) end
				bar(q[5], -r * 0.15, r * 0.66, r * 0.07)
			end
			return quads(list)
		end, NIGHT)
		local HELM = CF(-2.8, 6.45, 2.05) * rz(-65) -- wooden steering wheel, spokes with three holes, gear lever
		lenses.add(function() return turned(G.circle(0.11, 6, 1.2, 0), 26, HELM, true) end, c(150, 88, 42))
		chrome.add(function() return G.join(G.move(G.spin(G.move(G.extrude({ { -0.17, 0.1 }, { 0.17, 0.1 }, { 0.11, 1.12 }, { -0.11, 1.12 } }, 0.05, { up = true }), CF(0, -0.02, 0)), 3, "y"), HELM), turned({ { 0.26, -0.06 }, { 0.26, 0.1 }, { 0.18, 0.16 }, { 0, 0.18 } }, 16, HELM), turned({ { 0.1, -1.7 }, { 0.1, 0 } }, 8, HELM), G.tube({ V(-1.7, 2.6, 0), V(-1.6, 3.6, 0), V(-1.25, 4.7, 0) }, 0.07, { n = 6 })) end, METAL)
		soft.add(function() local t = {}; for i, r in { 0.42, 0.65, 0.86 } do t[i] = G.spin(G.move(G.lathe({ { 0.075, -0.03 }, { 0.075, 0.06 } }, { n = 6 }), CF(0, 0, r)), 3, "y") end; return G.join(G.move(G.join(table.unpack(t)), HELM), G.move(G.scale(G.super(2, 2, { n = 7 }), 0.34, 0.34, 0.34), CF(-1.23, 4.78, 0))) end, NIGHT)
		------------------------------ back: egg shaped lamps in round pods, name, grip and plate
		local TAIL = CF(9.62, 6.5, 3.76) * ry(76) * rx(-12) -- faces the back
		local onBack = finder(side, "Z", "Y", { 21, 28, 1, 4 }, under)
		soft.add(function() -- pods grow out of the fender like a drop
			local t = {}
			for _, q in { { -1.9, 0.1, 1.02 }, { -1.55, 0.5, 0.86 }, { -1.1, 0.86, 0.6 }, { -0.6, 1.12, 0.32 }, { -0.15, 1.24, 0.08 }, { 0.02, 1.2, 0 }, { 0.06, 1.1, 0 } } do
				local ring = {}
				for i = 1, 18 do local a = 2 * math.pi * i / 18; ring[i] = TAIL * V(cos(a) * 0.44 * q[2], sin(a) * 0.72 * q[2] + q[3], q[1]) end
				table.insert(t, ring)
			end
			return G.both(G.loft(t))
		end, function(n, p) return p.Y < 7.15 and p.X < onBack(abs(p.Z), p.Y).X - (n.Y < -0.15 and 0.06 or 0.16) and NIGHT or LACK end) -- what lies inside the fender is dark
		local function lens(y0, y1) -- part of an egg shaped glass
			return hollow(G.both(G.move(G.skin(function(p, t) local y, a = lerp(y0, y1, p), rad(lerp(-90, 90, t)); local w = sqrt(max(1 - (y / 0.68) ^ 2, 0.0001)); return V(sin(a) * 0.41 * w, y, cos(a) * 0.3 * w ^ 0.7) end, { nu = 5, nv = 8, out = 0, deep = 0.06, mid = V(0, 0, -0.5) }), TAIL * CF(0, 0, 0.06))))
		end
		s:mesh("manxter.lens", function() return tint({ { lens(0, 0.6796), WHITE } }) end, top, "Gloss")
		lenses.add(function() return lens(-0.6796, 0) end, c(196, 18, 28))
		local function egg(w, h, z) local t = {}; for i = 1, 18 do local a = 2 * math.pi * i / 18; t[i] = TAIL * V(cos(a) * w, sin(a) * h, z) end; return t end
		chrome.add(function() return G.both(G.tube(egg(0.45, 0.725, 0.07), 0.05, { n = 5, closed = true })) end, TRIM)
		soft.add(function() return G.both(G.tube(egg(0.52, 0.81, 0.05), 0.04, { n = 4, closed = true })) end, NIGHT) -- rubber around the chrome
		local bold = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
		do -- chrome letters beside the left lamp
			local p, a, b = side.at(24.9, 3.4), side.at(24.3, 3.4), side.at(24.9, 3)
			local x, y = (side.at(25.5, 3.4) - a).Unit, (b - p).Unit
			local z = x:Cross(y).Unit
			s:text(CFrame.fromMatrix(p + z * 0.09, x, z:Cross(x)), 1.62, 0.42, label, { color = c(236, 238, 242), stroke = false, pad = 0, font = bold })
		end
		local TAG = CF(10.02, 6.16, 0) * ry(90) * rx(-14)
		chrome.add(function() return G.join(G.move(G.frame(G.roundRect(2.6, 1.08, 0.12, 2), G.roundRect(2.4, 0.88, 0.06, 2), 0.16), TAG), G.both(box(0.09, 0.34, 0.12, CF(9.84, 6.72, 0.4) * rz(20)))) end, TRIM)
		soft.add(function() return box(2.44, 0.92, 0.1, TAG) end, c(226, 226, 220))
		s:text(TAG * CF(0, -0.01, 0.06), 2.3, 0.72, label, { color = c(24, 52, 122), stroke = false, pad = 0, font = bold })
		soft.add(function() -- grip above the plate
			local t = {}
			for i, q in { { 0, 7.05 }, { 0.4, 7.03 }, { 0.7, 6.95 }, { 0.88, 6.8 }, { 0.92, 6.64 } } do t[i] = onBack(q[1], q[2], 0.04) end
			return G.both(G.tube(t, 0.055, { n = 4 }))
		end, NIGHT)
		chrome.add(function() -- small buttons along the rear fenders and the rear edge
			local t = {}
			for i = 18, 21.2, 0.8 do table.insert(t, turned({ { 0.1, -0.03 }, { 0.08, 0.05 }, { 0, 0.07 } }, 6, CF(side.at(i, 1.08)) * rx(20))) end
			for z = 0.55, 2.8, 1.1 do table.insert(t, turned({ { 0.1, -0.03 }, { 0.08, 0.05 }, { 0, 0.07 } }, 6, CF(8.36, 7.335, z))) end
			return G.both(G.join(table.unpack(t)))
		end, c(150, 155, 164))
		------------------------------ the bare engine trembles a little: dark block, single bright and orange pieces
		local e = s:limb("Engine", CF(), "slide y 0.02 0.3; slide z 0.015 0.43")
		local dull, shiny = pile(e, "manxter.engine", "Smooth"), pile(e, "manxter.metal", "Chrome")
		dull.add(function() return G.join(G.move(block(2.5, 1.7, 2.5, 0.3, 0.15), CF(8.7, 2.7, 0)), G.move(block(1.2, 1.7, 2.9, 0.3, 0.15), CF(8.7, 4.4, 0)), G.move(block(0.8, 1.3, 0.7, 0.15, 0.05), CF(9.5, 3.7, -0.72)), G.both(G.move(block(1.7, 1, 1.9, 0.15), CF(8.95, 2.95, 2.1)))) end, c(42, 44, 51)) -- case, fan housing, cylinder heads
		dull.add(function() local t = {}; for i = 0, 5 do t[i + 1] = box(1.9, 1.24, 0.13, CF(8.95, 2.95, 1.42 + i * 0.28)) end; return G.both(G.join(table.unpack(t))) end, c(110, 114, 122)) -- cooling fins
		dull.add(function() -- intake pipes, air filter, belt, wires, inside of the exhaust end
			local t = { G.both(G.tube({ V(9.4, 4.75, 0.3), V(9.5, 4.72, 1), V(9.45, 4.45, 1.7), V(9.3, 3.95, 2.35), V(9.25, 3.4, 2.6) }, 0.25, { n = 8 })), turned({ { 0.73, 0 }, { 0.78, 0.05 }, { 0.78, 0.31 }, { 0.73, 0.36 } }, 16, CF(9.27, 5.42, 0.1)) }
			local belt = {}
			for i = 0, 7 do local a = rad(-20 + 220 * i / 7); table.insert(belt, V(10.3, 4.35 + sin(a) * 0.4, -0.72 - cos(a) * 0.4)) end
			for i = 0, 7 do local a = rad(200 + 140 * i / 7); table.insert(belt, V(10.3, 2.95 + sin(a) * 0.52, -0.45 - cos(a) * 0.52)) end
			table.insert(t, G.tube(belt, 0.07, { n = 5, closed = true }))
			for i = 0, 3 do local a = rad(i * 90 + 45); local x, z = 9.98 + cos(a) * 0.17, 0.85 + sin(a) * 0.17; table.insert(t, G.tube({ V(x, 4.34, z), V(x, 4.62, z + 0.05), V(x - 0.1, 4.8, z + 0.3), V(9.7, 4.7 - i * 0.1, z + 0.8), V(9.6, 4.2 - i * 0.12, 2 + i * 0.12) }, 0.05, { n = 5 })) end
			table.insert(t, turned({ { 0.215, 2.4 }, { 0.215, 2.5 } }, 12, CF(11.42, 3.72, -1.45) * ry(-18) * rx(-93)))
			return G.join(table.unpack(t))
		end, NIGHT)
		dull.add(function() -- distributor cap with four horns, hose rings
			local t = { turned({ { 0.3, 0 }, { 0.32, 0.22 }, { 0.24, 0.36 }, { 0, 0.4 } }, 14, CF(9.98, 3.9, 0.85)), G.both(turned({ { 0.3, -0.08 }, { 0.3, 0.08 } }, 12, CF(9.48, 4.58, 1.38) * rx(62))) }
			for i = 0, 3 do table.insert(t, turned({ { 0.08, 0 }, { 0.07, 0.2 } }, 8, CF(9.98, 4.18, 0.85) * ry(i * 90 + 45) * CF(0.17, 0, 0))) end
			return G.join(table.unpack(t))
		end, c(206, 78, 30))
		dull.add(function() return turned({ { 0.13, 0 }, { 0.15, 0.06 }, { 0.15, 0.4 }, { 0.1, 0.46 } }, 10, CF(9.9, 4.5, 2.15) * rx(8)) end, c(214, 140, 60)) -- fuel filter
		dull.add(function() return G.join(turned({ { 0.16, 0.44 }, { 0.16, 0.54 }, { 0.05, 0.58 }, { 0.05, 0.72 } }, 10, CF(9.9, 4.5, 2.15) * rx(8)), turned({ { 0.16, -0.06 }, { 0.16, 0.05 } }, 10, CF(9.9, 4.5, 2.15) * rx(8))) end, c(196, 202, 208))
		shiny.add(function() -- valve covers with ribs and two bolts, chrome box on the left, alternator, pulleys, filter lid
			local cover = { G.move(block(2.2, 0.95, 0.4, 0.2, 0.1), CF()) }
			for i = -2, 2 do table.insert(cover, box(1.8, 0.07, 0.12, CF(0, i * 0.15, 0.22))) end
			local ALT = CF(9.05, 4.35, -0.72) * rz(-90)
			local t = { G.both(G.move(G.join(table.unpack(cover)), CF(8.95, 2.72, 3.3) * rx(18))), G.both(G.move(block(0.8, 0.62, 0.9, 0.08, 0.04), CF(9.55, 3.72, 2.35) * ry(12))) }
			table.insert(t, turned({ { 0.5, 0 }, { 0.62, 0.1 }, { 0.62, 0.85 }, { 0.5, 1 }, { 0.2, 1.02 } }, 16, ALT))
			for i = 0, 11 do table.insert(t, box(0.09, 0.8, 0.09, ALT * ry(i * 30) * CF(0.64, 0.48, 0))) end
			table.insert(t, turned({ { 0.12, 1 }, { 0.12, 1.12 }, { 0.42, 1.14 }, { 0.36, 1.23 }, { 0.42, 1.32 }, { 0.14, 1.34 }, { 0, 1.42 } }, 14, ALT))
			table.insert(t, turned({ { 0.55, 0 }, { 0.48, 0.08 }, { 0.55, 0.17 }, { 0.2, 0.19 }, { 0, 0.25 } }, 14, CF(10.18, 2.95, -0.45) * rz(-90)))
			table.insert(t, turned({ { 0.8, 0 }, { 0.82, 0.05 }, { 0.6, 0.12 }, { 0.12, 0.14 }, { 0.1, 0.24 }, { 0, 0.26 } }, 16, CF(9.27, 5.78, 0.1)))
			return G.join(table.unpack(t))
		end, METAL)
		dull.add(function() return G.both(G.move(G.join(turned({ { 0.07, 0 }, { 0.07, 0.1 } }, 6, CF(-0.55, 0, 0.26) * rx(90)), turned({ { 0.07, 0 }, { 0.07, 0.1 } }, 6, CF(0.55, 0, 0.26) * rx(90))), CF(8.95, 2.72, 3.3) * rx(18))) end, c(70, 73, 82))
		shiny.add(function() return turned({ { 0.12, 0 }, { 0.12, 0.3 }, { 0.26, 0.32 }, { 0.26, 0.52 }, { 0.18, 0.58 }, { 0, 0.58 } }, 14, CF(10, 3.75, 0.1)) end, c(168, 126, 50)) -- brass pump
		shiny.add(function() -- four pipes run into one fat silver end
			return G.join(
				pipe({ { 8, 3.35, 3.35 }, { 9.8, 3.25, 3.4 }, { 10.65, 3.15, 3.25 }, { 11.15, 3.12, 2.65 }, { 11.3, 3.25, 1.6 }, { 11.36, 3.5, 0.1 }, { 11.42, 3.72, -1.6 } }, 0.23, 8),
				pipe({ { 9.6, 2.1, 2.6 }, { 10.5, 2, 2.4 }, { 11.05, 2.1, 1.85 }, { 11.36, 2.45, 1.2 }, { 11.46, 2.95, 0.4 }, { 11.5, 3.35, -0.8 }, { 11.5, 3.5, -1.6 } }, 0.23, 8),
				pipe({ { 9.6, 2.1, -2.6 }, { 10.6, 1.95, -2.5 }, { 11.2, 1.95, -1.9 }, { 11.4, 2, -0.6 }, { 11.4, 2.15, 0.6 }, { 11.42, 2.5, 1 }, { 11.44, 2.85, 0.5 }, { 11.55, 3.2, -0.9 }, { 11.6, 3.4, -1.6 } }, 0.23, 8),
				pipe({ { 8, 3.36, -3.35 }, { 9.8, 3.18, -3.42 }, { 10.7, 2.75, -3.2 }, { 11.2, 2.45, -2.5 }, { 11.5, 2.5, -1.4 }, { 11.65, 2.85, -0.8 }, { 11.68, 3.3, -1 }, { 11.62, 3.6, -1.6 } }, 0.21, 8),
				turned({ { 0.5, 0 }, { 0.54, 0.1 }, { 0.5, 0.35 }, { 0.42, 0.5 }, { 0.46, 0.62 }, { 0.46, 1.85 }, { 0.3, 2.1 }, { 0.27, 2.95 }, { 0.22, 2.95 }, { 0.22, 2.4 } }, 16, CF(11.42, 3.72, -1.45) * ry(-18) * rx(-93)))
		end, METAL, 60)
		dull.done(); shiny.done()
		chrome.add(function() return pipe({ { 8, 1.75, 2.9 }, { 10.4, 1.55, 3 }, { 11.4, 1.5, 2.95 }, { 11.9, 1.5, 2.5 }, { 12, 1.5, 0 } }, 0.13, 6, true) end, METAL, 60) -- low bent tube behind the engine
		soft.done(); chrome.done(); lenses.done()
		------------------------------ fat tires with real blocks, white ring, deep polished rims with five folded spokes
		local function brick(a0, a1, y0, y1, skew, r0, r1, low) -- one block of the tread between two angles
			local function P(a, y, r) a = rad(a + skew * (y - y0)); return V(sin(a) * r, y, cos(a) * r) end
			local da, dy = (a1 - a0) * 0.09, (y1 - y0) * 0.1
			local v = { P(a0, y0, r0), P(a1, y0, r0), P(a1, y1, r0), P(a0, y1, r0), P(a0 + da, y0 + dy, r1), P(a1 - da, y0 + dy, r1), P(a1 - da, y1 - dy, r1 - (low or 0)), P(a0 + da, y1 - dy, r1 - (low or 0)) }
			return { v = v, f = { { 5, 6, 7 }, { 5, 7, 8 }, { 1, 2, 6 }, { 1, 6, 5 }, { 2, 3, 7 }, { 2, 7, 6 }, { 3, 4, 8 }, { 3, 8, 7 }, { 4, 1, 5 }, { 4, 5, 8 } } }
		end
		local function tread(r0, r1) -- drawn for the front tire: radius 2.4, 1.7 wide
			local t, N = {}, 18
			for i = 0, N - 1 do
				local a, b = i * 360 / N, 360 / N
				table.insert(t, brick(a, a + b * 0.74, 0.04, 0.42, 9, r0, r1))
				table.insert(t, brick(a + b * 0.5, a + b * 1.14, 0.5, 0.86, 4, 1.94, r1, 0.09)) -- down to the side of the tire, or one could look in under its outer edge
			end
			local one = G.join(table.unpack(t))
			return G.move(G.join(one, G.move(one, rz(180) * ry(360 / N * 0.25))), rx(90))
		end
		for _, q in { { "FrontLeft", FX, 5.04, 2.38, 1.7 }, { "FrontRight", FX, -5.04, 2.38, 1.7 }, { "RearLeft", RX, 5.12, 2.55, 2.4 }, { "RearRight", RX, -5.12, 2.55, 2.4 } } do
			local out, r, w = q[3] > 0 and 1 or -1, q[4], q[5]
			local k = all:limb(q[1], CF(q[2], r, q[3]) * (out < 0 and ry(180) or CF()), "spin z " .. out * 8)
			local size = V(r / 2.4, r / 2.4, w / 1.7)
			k:mesh(deep and "manxter.wheel" or "manxter.wheel.fake", function()
				local R = deep and 2.22 or 2.355
				return tint({
					{ turned({ { 1.56, -0.6 }, { 1.95, -0.86 }, { R - 0.1, -0.82 }, { R, -0.62 }, { R, 0.62 }, { R - 0.1, 0.82 }, { 1.95, 0.86 }, { 1.62, 0.72 }, { 1.56, 0.6 } }, 24, rx(90), true), c(30, 31, 36) },
					{ tread(deep and 2.14 or 2.3, 2.4), c(54, 56, 62) }, -- real blocks, on a fake only a flat pattern
					{ turned({ { 1.76, 0.75 }, { 1.92, 0.83 }, { 1.84, 0.86 } }, 24, rx(90), true), c(222, 222, 216) },
					{ turned({ { 1.46, -0.16 }, { 1.46, -0.06 } }, 14, rx(90)), NIGHT }, -- dark behind the spokes
				})
			end, WHITE, "Smooth", { size = size })
			k:mesh(spokes == 5 and "manxter.rim" or "manxter.rim.fake", function()
				local function facet(d) -- one half of a spoke, it falls from the fold in the middle to the edge. Only the two faces that can be seen
					local t, S = {}, { { 0.3, 0.11, 0.5 }, { 0.8, 0.18, 0.46 }, { 1.42, 0.33, 0.42 } } -- place on the spoke, half width, height of the fold
					for i = 0, spokes - 1 do for k = 1, 2 do
						local a, b, turn = S[k], S[k + 1], rz(-360 / spokes * i)
						local function q(...) local p = { ... }; for n, e in p do p[n] = turn * e end; table.insert(t, d > 0 and p or { p[4], p[3], p[2], p[1] }) end
						q(V(0, a[1], a[3]), V(d * a[2], a[1], a[3] - 0.13), V(d * b[2], b[1], b[3] - 0.13), V(0, b[1], b[3]))
						q(V(d * a[2], a[1], a[3] - 0.13), V(d * a[2], a[1], 0), V(d * b[2], b[1], 0), V(d * b[2], b[1], b[3] - 0.13))
					end end
					return quads(t)
				end
				return tint({
					{ turned({ { 1.34, -0.08 }, { 1.36, 0.3 }, { 1.4, 0.44 }, { 1.47, 0.5 }, { 1.5, 0.64 }, { 1.54, 0.76 }, { 1.62, 0.81 }, { 1.69, 0.79 }, { 1.71, 0.7 } }, 24, rx(90), true), SPUN, 30 },
					{ facet(-1), function(n) return n.Z > 0.5 and c(202, 205, 211) or c(66, 69, 78) end },
					{ facet(1), function(n) return n.Z > 0.5 and c(108, 112, 122) or c(66, 69, 78) end },
					{ turned({ { 0.42, 0 }, { 0.42, 0.48 }, { 0.36, 0.56 }, { 0.3, 0.56 }, { 0.27, 0.66 }, { 0, 0.71 } }, 16, rx(90)), SPUN, 24 },
				})
			end, WHITE, "Chrome", { size = size })
		end
	end)
	------------------------------------------------------------------------------------------------ SEAGULL 300: silver coupe from the fifties, its doors open upwards like wings
	-- All lines are measured on five photos. In these numbers the front wheels stand at x = -7.84 and the middle of the car at 1, that is why everything is moved by -1 at the start.
	-- Studs only where the body bends one way. Nose corners, tail, posts and the edges of the doors bend two ways, there they would be cut: these parts are smooth
	Items.add("seagull300", { name = "Seagull 300", family = "Cars", level = "Legendary", yaw = 35, row = 22 }, function(all)
		local s = all:turn(CF(-1, 0, 0))
		local SILVER, SATIN, DARK, NIGHT = c(176, 176, 175), c(144, 147, 152), c(50, 52, 60), c(24, 25, 30)
		local TRIM, METAL = c(186, 189, 195), polish(1) -- thin chrome lines, polished bigger pieces
		local bars, label, glued = s:check("count", 2, 3), s:check("label", "SEAGULL 300", "SEAGUL 300"), s:check("seams", false, true)
		local LEATHER, LIGHT, SHADE, DEEP = s:check("color", c(134, 24, 29), c(226, 104, 24)), c(255, 255, 255), c(186, 186, 186), c(116, 116, 116) -- the leather and how dark each piece of it is
		local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Normal)
		local FX, RX, R = -7.84, 7.03, 2.1
		local soft, chrome, lenses, leather = pile(s, "seagull300.smooth", "Smooth"), pile(s, "seagull300.chrome", "Chrome"), pile(s, "seagull300.lenses", "Gloss"), pile(s, "seagull300.leather", "Smooth")
		local function box(x, y, z, cf) return G.move(G.cube(x, y, z), cf) end
		local function turned(p, n, cf, closed) return G.move(G.lathe(p, { n = n, closed = closed }), cf) end
		------------------------------ the lines of the body
		local prof, plan = G.curve({ { 1.45, -11.9 }, { 2.1, -12.3 }, { 2.85, -12.42 }, { 3.54, -12.3 }, { 4, -12.08 }, { 4.16, -11.86 } }), G.curve({ { 0, 0 }, { 1.1, 0.08 }, { 1.7, 0.17 }, { 2.2, 0.34 }, { 2.6, 0.62 }, { 2.9, 0.95 } })
		local function nose(z, y, d) return V(prof(y) + plan(abs(z)) - (d or 0), y, z) end -- the front between the lamps
		local function ws(a, b, d) -- windshield: a = -1 .. 1 across, b = 0 .. 1 up
			local q = a * a
			return V(-1.62 + 0.68 * q + b * (1.82 - 0.5 * q), 5.69 - 0.19 * q + b * (1.88 - 0.12 * q), a * (3.76 - 0.55 * b - 0.2 * b * b)) + V(-0.7, 0.68, 0.25 * a).Unit * ((d or 0) + 0.24 * b * (1 - b))
		end
		local function bg(a, b, d) -- back window
			local q = a * a
			return V(8.72 - 0.46 * q - b * (2.44 - 0.62 * q), 5.5 + 0.02 * q + b * (1.65 - 0.4 * q), a * (2.92 + 0.1 * b - 0.36 * b * b)) + V(0.55, 0.8, 0.3 * a).Unit * ((d or 0) + 0.5 * b * (1 - b))
		end
		local function L(p) return { p.X, p.Y, p.Z } end
		-- side of the body, once around the car from the grille to the middle of the tail. Points of a line: lower edge, chrome strip, middle, brow, shoulder, shoulder, highest place, inside, hood or trunk line
		local side = net({
			{ L(nose(2.75, 1.5)), L(nose(2.75, 2.2)), L(nose(2.75, 2.9)), L(nose(2.75, 3.45)), L(nose(2.75, 3.72)), L(nose(2.75, 3.9)), L(nose(2.73, 4.02)), L(nose(2.65, 4.12)), L(nose(2.5, 4.16)) }, -- beside the grille
			{ { -11.1, 1.47, 3.4 }, { -11.47, 2.2, 3.42 }, { -11.52, 2.95, 3.4 }, { -11.47, 3.6, 3.36 }, { -11.33, 4.05, 3.3 }, { -11.15, 4.33, 3.2 }, { -11.02, 4.45, 3.05 }, { -10.92, 4.42, 2.85 }, { -10.82, 4.27, 2.62 } },
			{ { -10.9, 1.47, 4 }, { -11.28, 2.25, 4.15 }, { -11.36, 3.1, 4.15 }, { -11.36, 3.95, 4.08 }, { -11.25, 4.6, 3.97 }, { -10.98, 4.82, 3.8 }, { -10.7, 4.9, 3.5 }, { -10.45, 4.76, 3.08 }, { -10.2, 4.5, 2.71 } }, -- lamp
			{ { -10.6, 1.45, 4.4 }, { -10.9, 2.25, 4.78 }, { -10.97, 3.1, 4.9 }, { -10.95, 3.85, 4.86 }, { -10.72, 4.55, 4.62 }, { -10.4, 4.92, 4.27 }, { -10.1, 5.06, 3.86 }, { -9.85, 4.97, 3.3 }, { -9.6, 4.64, 2.78 } },
			{ { -10.3, 1.45, 4.6 }, { -10.34, 2.3, 5.02 }, { -10.15, 3, 5.14 }, { -9.65, 3.98, 5.18 }, { -9.65, 4.56, 5.02 }, { -9.45, 4.99, 4.62 }, { -9.2, 5.19, 4 }, { -9, 5.1, 3.4 }, { -8.64, 4.79, 2.85 } }, -- front edge of the wheel opening
			{ { -7.84, 1.3, 4.8 }, { -7.84, 2.3, 5.2 }, { -7.84, 3.1, 5.3 }, { -7.84, 4.13, 5.28 }, { -7.8, 4.64, 5.15 }, { -7.75, 5.07, 4.75 }, { -7.7, 5.32, 4.05 }, { -7.62, 5.24, 3.45 }, { -7.55, 4.95, 2.94 } },
			{ { -5.83, 1.22, 4.85 }, { -5.78, 2.25, 5.2 }, { -5.95, 3.08, 5.3 }, { -6.55, 4.12, 5.28 }, { -6.4, 4.66, 5.17 }, { -6.3, 5.1, 4.78 }, { -6.25, 5.36, 4.05 }, { -6.25, 5.3, 3.5 }, { -6.2, 5.08, 3.04 } }, -- back edge
			{ { -4, 1.18, 4.87 }, { -4, 2.22, 5.2 }, { -4, 3.1, 5.28 }, { -4, 4.15, 5.22 }, { -4, 4.68, 5.1 }, { -4, 5.12, 4.76 }, { -4, 5.4, 4.1 }, { -4, 5.37, 3.7 }, { -4, 5.25, 3.3 } },
			{ { -2.3, 1.16, 4.87 }, { -2.3, 2.2, 5.18 }, { -2.3, 3.1, 5.23 }, { -2.3, 4.12, 5.16 }, { -2.3, 4.7, 5.05 }, { -2.25, 5.14, 4.74 }, { -2.2, 5.42, 4.12 }, { -2.2, 5.47, 3.8 }, { -2.2, 5.46, 3.5 } },
			{ { -0.6, 1.15, 4.87 }, { -0.6, 2.2, 5.17 }, { -0.5, 3.46, 5.15 }, { -1, 3.76, 5.13 }, { -1.15, 4.4, 5.07 }, { -1.06, 4.95, 4.9 }, { -0.86, 5.28, 4.43 }, { -0.68, 5.43, 4.03 }, { -0.5, 5.5, 3.78 } }, -- 10: front edge of the door, a soft C with round corners
			{ { 0.6, 1.15, 4.87 }, { 0.6, 2.2, 5.17 }, { 0.6, 3.45, 5.13 }, { 0.6, 3.76, 5.11 }, { 0.6, 4.4, 5 }, { 0.6, 4.9, 4.76 }, { 0.6, 5.24, 4.29 }, { 0.6, 5.4, 3.97 }, { 0.6, 5.47, 3.8 } },
			{ { 2.2, 1.15, 4.86 }, { 2.2, 2.2, 5.16 }, { 2.2, 3.45, 5.12 }, { 2.2, 3.76, 5.09 }, { 2.2, 4.38, 4.95 }, { 2.2, 4.86, 4.65 }, { 2.2, 5.2, 4.16 }, { 2.2, 5.36, 3.92 }, { 2.2, 5.42, 3.82 } },
			{ { 3.2, 1.15, 4.85 }, { 3.2, 2.2, 5.16 }, { 2.75, 3.47, 5.12 }, { 3.3, 3.77, 5.08 }, { 3.5, 4.36, 4.92 }, { 3.66, 4.82, 4.6 }, { 3.72, 5.17, 4.11 }, { 3.7, 5.34, 3.9 }, { 3.7, 5.4, 3.82 } },
			{ { 4.2, 1.15, 4.84 }, { 4.2, 2.2, 5.15 }, { 3.4, 3.5, 5.12 }, { 4.12, 3.78, 5.07 }, { 4.6, 4.33, 4.91 }, { 4.84, 4.8, 4.57 }, { 4.95, 5.14, 4.07 }, { 4.97, 5.32, 3.88 }, { 4.98, 5.41, 3.81 } }, -- 14: back edge of the door
			{ { 4.73, 1.18, 4.8 }, { 4.88, 2.2, 5.12 }, { 5.08, 3.15, 5.15 }, { 5.7, 4.02, 5.1 }, { 5.8, 4.52, 4.95 }, { 5.9, 4.92, 4.53 }, { 6, 5.22, 3.95 }, { 6.1, 5.38, 3.7 }, { 6.2, 5.45, 3.6 } }, -- 15: front edge of the back wheel opening
			{ { 7.03, 1.3, 4.7 }, { 7.03, 2.2, 5.05 }, { 7.03, 3.1, 5.12 }, { 7.1, 4, 5.07 }, { 7.15, 4.5, 4.92 }, { 7.2, 4.9, 4.5 }, { 7.3, 5.22, 3.87 }, { 7.4, 5.4, 3.5 }, { 7.53, 5.48, 3.33 } },
			{ { 8.9, 1.35, 4.55 }, { 9.07, 2.2, 4.92 }, { 8.9, 3.1, 5 }, { 8.35, 3.93, 5 }, { 8.4, 4.42, 4.85 }, { 8.4, 4.82, 4.45 }, { 8.4, 5.12, 3.85 }, { 8.36, 5.33, 3.4 }, L(bg(1, 0)) }, -- 17: its back edge
			{ { 10.3, 1.28, 4.2 }, { 10.45, 2.2, 4.72 }, { 10.4, 3, 4.78 }, { 10.2, 3.72, 4.75 }, { 10.1, 4.22, 4.55 }, { 10, 4.6, 4.15 }, { 9.9, 4.88, 3.7 }, { 9.8, 4.92, 3.45 }, { 9.7, 4.83, 3.29 } },
			{ { 11.5, 1.35, 3.65 }, { 11.7, 2.2, 4.25 }, { 11.65, 2.95, 4.3 }, { 11.45, 3.55, 4.25 }, { 11.3, 3.98, 4.05 }, { 11.25, 4.28, 3.75 }, { 11.2, 4.5, 3.4 }, { 11.2, 4.55, 3.2 }, { 11.2, 4.5, 3.05 } },
			{ { 12.45, 1.5, 2.9 }, { 12.95, 2.2, 3.35 }, { 13, 2.8, 3.35 }, { 12.9, 3.2, 3.3 }, { 12.75, 3.55, 3.2 }, { 12.65, 3.78, 3.08 }, { 12.6, 3.92, 2.98 }, { 12.6, 3.98, 2.9 }, { 12.62, 3.98, 2.82 } }, -- 20: tail lamp
			{ { 12.95, 1.65, 2.2 }, { 13.6, 2.2, 2.6 }, { 13.68, 2.6, 2.58 }, { 13.67, 2.82, 2.54 }, { 13.65, 2.92, 2.5 }, { 13.63, 2.98, 2.47 }, { 13.62, 3.01, 2.44 }, { 13.6, 3.02, 2.42 }, { 13.59, 3.03, 2.4 } },
			{ { 13.35, 1.7, 1.2 }, { 14, 2.2, 1.3 }, { 14.07, 2.5, 1.3 }, { 14.07, 2.7, 1.3 }, { 14.06, 2.79, 1.3 }, { 14.05, 2.84, 1.3 }, { 14.04, 2.88, 1.3 }, { 14.03, 2.91, 1.3 }, { 14.02, 2.93, 1.3 } },
			{ { 13.5, 1.7, 0 }, { 14.15, 2.2, 0 }, { 14.22, 2.45, 0 }, { 14.22, 2.62, 0 }, { 14.21, 2.72, 0 }, { 14.2, 2.78, 0 }, { 14.19, 2.82, 0 }, { 14.18, 2.85, 0 }, { 14.16, 2.88, 0 } },
		})
		local function core(p) return V(math.clamp(p.X, -9.8, 11.5), 2.9, p.Z * 0.55) end
		local onSide, onTail = finder(side, "X", "Y", { 4, 18, 1, 7 }, core), finder(side, "Z", "Y", { 18, 23, 1, 6 }, core)
		-- hood and trunk lid hang between the two sides. Each line: x and y in the middle of the car, place on the side line
		local function arch(x, y, e, f, bend) return { lerp(x, e.X, f * f), y + (e.Y - y) * f ^ bend, e.Z * f } end
		local function rim(x, a, b) for _ = 1, 24 do local m = (a + b) / 2; if side.at(m, 9).X < x then a = m else b = m end end; return side.at(a, 9) end -- where the hood line passes x
		local hood, lid = {}, {}
		do
			local A, B = { 0, 0.34, 0.66, 0.86, 1 }, { 0, 0.34, 0.68, 1 }
			local first, last = {}, {}
			for i, f in A do first[i], last[i] = L(nose(2.5 * f, 4.16)), L(ws(f, 0)) end
			table.insert(hood, first)
			for _, q in { { -11.3, 4.36, -10.92 }, { -10.5, 4.64, -10.35 }, { -9.4, 4.9, -9.5 }, { -8.2, 5.11, -8.2 }, { -6.8, 5.29, -6.8 }, { -5.2, 5.43, -5.2 }, { -3.8, 5.53, -3.8 }, { -2.5, 5.62, -2.35 } } do
				local e, t = rim(q[3], 1, 10), {}
				for i, f in A do t[i] = arch(q[1], q[2], e, f, 2.4) end
				table.insert(hood, t)
			end
			table.insert(hood, last)
			local t, u = {}, {}
			for i, f in B do t[i], u[i] = L(bg(f, 0)), L(side.at(23 - 2 * f, 9)) end
			table.insert(lid, t)
			for _, q in { { 9, 5.47, 17.5 }, { 9.8, 5.35, 18 }, { 10.6, 5.2, 18.55 }, { 11.4, 5.01, 19.05 }, { 12.1, 4.82, 19.5 }, { 12.77, 4.6, 19.95 }, { 13.25, 4.13, 20.3 }, { 13.69, 3.63, 20.62 }, { 14, 3.18, 20.87 } } do
				local e, w = side.at(q[3], 9), {}
				for i, f in B do w[i] = arch(q[1], q[2], e, f, 2.3) end
				table.insert(lid, w)
			end
			table.insert(lid, u)
			hood, lid = net(whole(hood)), net(whole(lid))
		end
		local function below(p) return V(p.X, 0, p.Z * 0.5) end
		local function infront(p) return V(math.min(p.X, 9), 0, p.Z * 0.5) end
		local onHood, onLid = finder(hood, "X", "Z", { 1, 10, 1, 9 }, below), finder(lid, "X", "Z", { 1, 11, 1, 7 }, infront)
		-- the cabin: windshield, front edge of the door, middle, back edge of the door, side window, back window. Ten points each from the lower edge up to the middle of the roof
		local cab = {}
		for i, q in { { { 1, 0 }, { 1, 0.25 }, { 1, 0.5 }, { 0.995, 0.74 }, { 0.95, 0.91 }, { 0.84, 0.985 }, { 0.66, 1 }, { 0.45, 1 }, { 0.15, 1 }, { 0, 1 } }, { { 1, 0 }, { 1, 0.27 }, { 1, 0.56 }, { 0.985, 0.8 }, { 0.92, 0.93 }, { 0.8, 0.99 }, { 0.63, 1 }, { 0.45, 1 }, { 0.15, 1 }, { 0, 1 } } } do
			local t = {}
			for j, p in q do t[j] = L((i == 1 and ws or bg)(p[1], p[2])) end
			cab[i == 1 and 1 or 6] = t
		end
		cab[2] = { { -0.45, 5.48, 3.78 }, { -0.1, 5.95, 3.6 }, { 0.22, 6.4, 3.42 }, { 0.55, 6.86, 3.2 }, { 0.9, 7.25, 2.93 }, { 1, 7.52, 2.5 }, { 1.02, 7.67, 2 }, { 1, 7.79, 1.35 }, { 0.98, 7.86, 0.45 }, { 0.98, 7.87, 0 } }
		cab[3] = { { 2.6, 5.41, 3.82 }, { 2.6, 5.95, 3.6 }, { 2.6, 6.45, 3.4 }, { 2.6, 6.9, 3.18 }, { 2.6, 7.27, 2.92 }, { 2.6, 7.58, 2.5 }, { 2.6, 7.77, 2 }, { 2.6, 7.92, 1.35 }, { 2.6, 8.02, 0.45 }, { 2.6, 8.03, 0 } }
		cab[4] = { { 4.98, 5.41, 3.81 }, { 4.98, 5.95, 3.57 }, { 4.98, 6.4, 3.37 }, { 5, 6.85, 3.13 }, { 4.95, 7.15, 2.9 }, { 4.85, 7.42, 2.5 }, { 4.75, 7.61, 2 }, { 4.65, 7.77, 1.35 }, { 4.6, 7.88, 0.45 }, { 4.6, 7.89, 0 } }
		cab[5] = { { 6.2, 5.45, 3.6 }, { 6.12, 5.9, 3.45 }, { 5.95, 6.4, 3.27 }, { 5.75, 6.82, 3.05 }, { 5.67, 7, 2.85 }, { 5.6, 7.2, 2.5 }, { 5.55, 7.35, 2 }, { 5.5, 7.48, 1.35 }, { 5.46, 7.57, 0.45 }, { 5.46, 7.58, 0 } }
		cab = net(cab)
		local function middle(p) return V(math.clamp(p.X, 1, 5.5), 5, 0) end
		local onDoor, onBack = finder(cab, "X", "Y", { 2, 4, 1, 5 }, middle), finder(cab, "X", "Y", { 4, 6, 1, 5 }, middle)
		local TWO = { 2, 2, 2, 2, 2, 2, 2, 1 }
		local function mirrored(q) local t = {}; for _, p in q do table.insert(t, p) end; for i = #q, 1, -1 do if abs(q[i][1]) > 1e-3 then table.insert(t, { -q[i][1], q[i][2] }) end end; return t end -- half an outline -> the whole one
		------------------------------ paint. The two sides are shapes of their own: that way a row of studs runs along the top of the fenders, others between brow, chrome strip and door
		local function piece(i0, i1, j0, j1, along) return side.mesh({ along = along or 2, across = TWO, from = i0, to = i1, first = j0, last = j1, deep = 0.14, mid = core }) end
		local function top(i0, i1, j0, j1, along, across) return cab.mesh({ along = along, across = across or 2, from = i0, to = i1, first = j0, last = j1, deep = 0.12, mid = middle }) end
		for _, k in { 1, -1 } do
			local name = k > 0 and "left" or "right"
			local function paint(part, draw, ...)
				local spots = { ... }
				s:mesh("seagull300." .. part .. "." .. name, function() local m = steady(hollow(draw()), table.unpack(spots)); return k > 0 and m or flip(m) end, SILVER, "Paint")
			end
			paint("front", function() return G.join(piece(4.5, 5, 5, 6.3, 4), piece(4, 5, 6.3, 8.2, 3), piece(5, 10, 4, 8.2), piece(7, 10, 1, 4)) end, V(-11.01, 2, 0), V(1.41, 2.3, 0), V(FX, 1.1, -4.24), V(0.5, 7.3, 0))
			paint("middle", function() return G.join(piece(10, 14, 1, 3), piece(14, 15, 1, 4), piece(14, 17, 4, 9)) end, V(-0.8, 2.2, 0), V(9.2, 3, 0), V(RX, 1.12, 4.16), V(RX, 2.5, -0.4), V(1, 7.28, 2.5))
			paint("rear", function() return piece(17, 19, 1, 9, 3) end, V(4.6, 2.2, 0), V(11.8, 3, 0), V(RX, 1.25, 4.16), V(RX, 2.5, -2.24), V(4.7, 7.15, 2.8))
		end
		s:mesh("seagull300.hood", function() return steady(hollow(hood.mesh({ along = 2, across = 1, from = 1, to = 8.58, deep = 0.12, mid = below })), V(0.18, 7.3, 0), V(FX, 0.12, 4), V(FX, 0.12, -4)) end, SILVER, "Paint")
		s:mesh("seagull300.lid", function() return steady(hollow(lid.mesh({ along = 2, across = 1, from = 2, to = 5.7, deep = 0.12, mid = infront })), V(7.64, 0.3, 4.1), V(7.64, 0.3, -4.1)) end, SILVER, "Paint")
		s:mesh("seagull300.roof", function() return steady(hollow(G.both(top(4, 6, 6.6, 10, 3))), V(6.7, 1, 0)) end, SILVER, "Paint")
		-- nose with the mouth. One row of studs lies between mouth and hood
		local GRILLE = mirrored({ { 0, 3.54 }, { 0.7, 3.535 }, { 1.4, 3.51 }, { 2, 3.45 }, { 2.38, 3.33 }, { 2.57, 3.13 }, { 2.6, 2.9 }, { 2.52, 2.68 }, { 2.3, 2.52 }, { 1.8, 2.37 }, { 1.1, 2.25 }, { 0.5, 2.19 }, { 0, 2.17 } })
		local upper = G.curve({ { 0, 3.54 }, { 0.7, 3.535 }, { 1.4, 3.51 }, { 2, 3.45 }, { 2.38, 3.33 } })
		s:mesh("seagull300.nose", function() return steady(hollow(G.skin(function(p, t) local z = lerp(-2.42, 2.42, t); return nose(z, lerp(upper(abs(z)) + 0.02, 4.16, p)) end, { nu = 3, nv = 14, out = 0.02, deep = 0.1, mid = V(-8, 3, 0) })), V(-10.4, 2.6, -2.5), V(-10.4, 3, 3.5), V(-4.4, 3, 0)) end, SILVER, "Paint")
		local QUARTER = rounded({ { 5.1, 5.53, 0.12 }, { 7.5, 5.56, 0.2 }, { 6.72, 6.12, 0.5 }, { 5.95, 6.68, 0.4 }, { 5.18, 6.95, 0.12 } }, 0.2, 0.5, 3)
		local function around() -- outline of the roof post with the small side window
			local t = {}
			for j = 1, 5, 0.5 do table.insert(t, cab.at(4, j)) end
			for i = 4.33, 5.9, 0.33 do table.insert(t, cab.at(i, 5)) end
			for j = 5, 1, -0.5 do table.insert(t, cab.at(6, j)) end
			for i = 5.67, 4.2, -0.33 do table.insert(t, cab.at(i, 1)) end
			for i, p in t do t[i] = { p.X, p.Y } end
			return t
		end
		soft.add(function() -- the smooth parts of the body
			-- FOOT: the panel below the mouth hangs on the lower edge of the nose, it has its own regular rows (low)
			local OUT, FOOT, low = { { 0, 4.16 }, { 0.85, 4.16 }, { 1.65, 4.16 }, { 2.15, 4.16 }, { 2.5, 4.16 }, { 2.65, 4.12 }, { 2.73, 4.02 }, { 2.75, 3.72 }, { 2.75, 2.9 }, { 2.75, 2.4 } }, { 2.75, 2.6, 2.4, 2.15, 1.85, 1.5, 1, 0.5, 0 }, {}
			for i, z in FOOT do table.insert(OUT, { z, 2 }); low[i], low[2 * #FOOT - i] = z, -z end
			OUT = mirrored(OUT)
			-- smooth sheets over the last studs, up to the groove between two studs. So no stud is cut
			local function where(at, v, a, b) for _ = 1, 16 do local m = (a + b) / 2; if at(m) < v then a = m else b = m end end; return a end -- the place between a and b where at(place) passes v
			local function ends(x, j0, j1, i0, i1, rows) -- fender, from line i0 to x. rows = the lines of the sheet below, where they are not every half line. The first one sinks into the body, so no step can be seen
				local n = rows and #rows - 1 or math.ceil((j1 - j0) * 2)
				return G.skin(function(p, t)
					local j, k = max(j0, j1 - (1 - t) * n / 2), math.clamp(floor(t * n), 0, n - 1)
					if rows then j = lerp(rows[k + 1], rows[k + 2], t * n - k) end
					local e = side.at(lerp(i0, where(function(i) return side.at(i, j).X end, x, min(i0, i1), max(i0, i1)), p), j)
					return rows and e:Lerp(core(e), 0.013 * max(1 - t * n, 0)) or e
				end, { nu = 3, nv = n, out = 0.02, deep = 0.06, mid = core })
			end
			local beside = G.skin(function(p, t) local i = lerp(3.9, 7, p); return side.at(i, lerp(where(function(j) return -side.at(i, j).Z end, -3.54, 7, 9), 9, t)) end, { nu = 6, nv = 2, out = 0.022, deep = 0.06, mid = core }) -- fender beside the hood
			local corner = G.skin(function(p, t) local i = lerp(1, where(function(k) return hood.at(k, 8).X end, -8.84, 2, 6), p); return hood.at(i, lerp(where(function(j) return -hood.at(i, j).Z end, 2, 5, 9), 9, t)) end, { nu = 7, nv = 3, out = 0.02, deep = 0.06, mid = below }) -- front corner of the hood
			local ROWS = { 14, 14.5, 15, 15.5, 16, 16.5, 17, 17 + 1 / 3, 17 + 2 / 3, 18 } -- the same lines as in the studded shapes
			local shoulder = G.skin(function(p, t) -- rear fender between brow and shoulder, there is no room for whole studs
				local k = math.clamp(floor(p * 8), 0, 7)
				local i = lerp(ROWS[k + 1], ROWS[k + 2], p * 8 - k)
				local e = side.at(i, lerp(where(function(j) return side.at(i, j).Y end, 4.2, 4, 6), where(function(j) return -side.at(i, j).Z end, -4.25, 5.2, 8), t))
				return e:Lerp(core(e), 0.008 * math.clamp(p * 8 - 7, 0, 1)) -- its end sinks below the next sheet
			end, { nu = 8, nv = 5, out = 0.02, deep = 0.06, mid = core })
			local below3 = G.skin(function(p, t) local i = lerp(10, 14, p); return side.at(i, lerp(min(where(function(j) return side.at(i, j).Y end, 3.2, 2, 3), 2.95), 3, t)) end, { nu = 8, nv = 1, out = 0.02, deep = 0.06, mid = core }) -- edge below the door
			local post = {} -- the strip between door and rear wheel
			for j = 3, 4, 0.5 do table.insert(post, side.at(15, j)) end
			for j = 4.75, 3, -0.35 do table.insert(post, side.at(14, j)) end
			for i = 14, 12.5, -0.5 do table.insert(post, side.at(i, 3)) end
			for i, q in post do post[i] = { q.X, q.Y } end
			table.insert(post, { post[#post][1], 3.2 }); table.insert(post, { 4.2, 3.2 })
			local foot = G.skin(function(p, t) -- closes the seam between the rear fender and the cabin or the trunk
				local i, k = ROWS[floor(p * 9 + 1.5)], floor(t * 2 + 0.5)
				if k == 0 then return side.at(i, where(function(j) return -side.at(i, j).Z end, -3.45, 7, 8.8)) elseif k == 1 then return side.at(i, 9) end
				return i > 17 and lid.at(2 * i - 33, 1.15) or cab.at(where(function(n) return cab.at(n, 1).X end, side.at(i, 9).X, 4, 6), 1.06)
			end, { nu = 9, nv = 2, out = 0.025, deep = 0.06, mid = core })
			local function under(j0, j1) return cab.mesh({ along = 3, across = 1, from = 4, to = 6, first = j0, last = j1, out = -0.03, deep = 0.06, mid = middle }) end -- closes the seams of the rear posts
			local slots = G.skin(function(p, t) local j = lerp(6.4, 10, t); return cab.at(lerp(where(function(i) return cab.at(i, j).X end, 5.65, 4, 6), 6, p), j) end, { nu = 2, nv = 8, out = 0.015, deep = 0.06, mid = middle }) -- the last strip of the roof, where the air slots are
			return hollow(G.join(
				G.both(G.join(side.mesh({ along = 2, across = 1, from = 3.9, to = 5.2, first = 4.8, last = 9, out = -0.04, deep = 0.08, mid = core }), beside, corner, ends(-9.8, 4.5, 8.5, 3.9, 5.2, { 4.5, 5, 5.5, 6, 6.3, 6.5, 7, 7.5, 8, 8.2, 8.5 }), ends(11.2, 1, 4.5, 19.2, 17.5), ends(9.2, 4.25, 9, 19.2, 17), ends(9.2, 1, 4.1, 17, 18), ends(-1.795, 3, 9, 10, 8.5), ends(-5.8, 3.11, 4.1, 7, 7.6), G.skin(function(p, t) return onSide(lerp(-4.795, -1.75, p), lerp(2.2, 4.2, t)) end, { nu = 3, nv = 4, out = 0.02, deep = 0.06, mid = core }), ends(6.2, 6, 9, 14, 16), ends(4.205, 1, 3, 15, 13), plate(post, onSide, { out = 0.02, deep = 0.06, rings = 2, mid = { 4.6, 3.7 } }), below3, shoulder, foot, piece(1, 5, 1, 5, 3), piece(1, 4, 5, 9, 3), piece(4, 4.5, 5, 6.3, 4), piece(4, 5, 8.2, 9, 3), piece(5, 10, 8.2, 9), piece(19, 23, 1, 9, 3), top(1, 2, 1, 10, 2), top(2, 4, 9, 10, 3), top(4, 6, 5, 6.6, 3), holed(around(), QUARTER, onBack, { exact = true, deep = 0.12, rings = 2 }), under(4.6, 5.4), under(1, 1.2), slots)),
				holed(OUT, GRILLE, nose, { exact = true, deep = 0.3, mid = { 0, 2.86 } }), G.skin(function(p, t) return nose(low[floor(t * (#low - 1) + 1.5)], lerp(1.5, 2.12, p)) end, { nu = 3, nv = #low - 1, out = -0.015, deep = 0.3, mid = V(-8, 3, 0) }), hood.mesh({ along = 2, across = 1, from = 8.58, to = 10, deep = 0.12, mid = below }), lid.mesh({ along = 2, across = 1, from = 1, to = 2, deep = 0.12, mid = infront }), lid.mesh({ along = 2, across = 1, from = 5.7, to = 11, deep = 0.12, mid = infront })))
		end, SATIN)
		soft.add(function() -- behind the joint of nose and sides
			return G.both(hollow(G.skin(function(p, t)
				local j = 1 + 8 * p
				local e = side.at(1, j)
				return (t < 0.4 and nose(e.Z - 0.12, e.Y) or t < 0.6 and e or side.at(1.2, j)) + V(0.03, 0, 0)
			end, { nu = 10, nv = 2, out = 0, deep = 0.05, mid = V(-8, 3, 0) })))
		end, SATIN)
		soft.add(function() -- the seam between body and roof
			local t = {}
			for i = 14, 17, 0.5 do table.insert(t, side.at(i, 9) + V(0, 0.01, 0.02)) end
			return seen(G.both(G.tube(t, 0.08, { n = 5 })), function(p) return V(0, 3, p.Z) end)
		end, SATIN)
		soft.add(function() -- two long raised places on the hood, pointed in front
			return G.both(hollow(G.skin(function(p, t)
				local x, q = lerp(-10.1, -2.45, p), 2 * t - 1
				local w, h = 0.58 * sqrt(1 - (1 - min(p / 0.3, 1)) ^ 2), 0.31 * min(p / 0.35, 1) * min((1 - p) / 0.08, 1)
				return onHood(x, 1.64 + q * w, h * (1 - q ^ 4) - 0.02)
			end, { nu = 14, nv = 6, out = 0, deep = 0.06, mid = below })))
		end, SATIN)
		local function brows(shadow) -- the raised lips above the four wheels: line on the body and outer edge
			local t = {}
			for _, q in {
				{ { { -10.78, 3.89, 4.84 }, { -10.78, 3.85, 4.87 } }, { { -10.12, 4.08, 4.95 }, { -10.2, 3.93, 5.13 } }, { { -9.51, 4.23, 5.05 }, { -9.6, 3.99, 5.28 } }, { { -8.94, 4.37, 5.12 }, { -9, 4.05, 5.38 } }, { { -8.33, 4.47, 5.17 }, { -8.22, 4.13, 5.44 } }, { { -7.05, 4.57, 5.21 }, { -7.14, 4.17, 5.5 } }, { { -5.63, 4.56, 5.21 }, { -5.99, 4.19, 5.5 } }, { { -4.16, 4.47, 5.17 }, { -4.79, 4.21, 5.48 } }, { { -3.05, 4.33, 5.15 }, { -3.5, 4.18, 5.4 } }, { { -2.42, 4.13, 5.16 }, { -2.46, 4.1, 5.2 } } },
				{ { { 11.22, 3.7, 4.22 }, { 11.22, 3.65, 4.25 } }, { { 10.4, 3.98, 4.68 }, { 10.2, 3.81, 4.92 } }, { { 9.69, 4.16, 4.84 }, { 9.5, 3.88, 5.12 } }, { { 8.85, 4.29, 4.93 }, { 8.87, 3.93, 5.22 } }, { { 7.69, 4.41, 4.97 }, { 7.66, 4.02, 5.32 } }, { { 6.5, 4.46, 4.99 }, { 6.53, 4.08, 5.35 } }, { { 5.6, 4.4, 5 }, { 5.7, 4.1, 5.32 } }, { { 4.95, 4.26, 5.01 }, { 5.1, 4.09, 5.21 } }, { { 4.62, 4.1, 5.04 }, { 4.62, 4.06, 5.08 } } },
			} do
				local flat, rows = {}, {}
				for i, p in q do flat[i] = { p[1][1], p[1][2], p[1][3], p[2][1], p[2][2], p[2][3] } end
				for i, p in path(flat, 2) do
					local a, b = V(p[1], p[2], p[3]), V(p[4], p[5], p[6])
					rows[i] = { a + V(0, 0.03, -0.14), a:Lerp(b, 0.35) + V(0, 0.03, 0.05), a:Lerp(b, 0.75) + V(0, 0.03, 0.06), b, b + V(0, -0.08, -0.03), b + V(0, -0.08, -0.5) }
				end
				if shadow then local q = {}; for i = 5, #rows - 4, 2 do table.insert(q, rows[i][5] - V(0, 0.035, 0.03)) end; rows = q end
				local r = {}
				for i = 1, #rows do r[i] = 0.05 * min(1, (i - 0.8) / 2, (#rows + 0.2 - i) / 2) end -- the line gets thin at both ends
				table.insert(t, G.both(shadow and G.tube(rows, r, { n = 3 }) or G.loft(rows)))
			end
			return G.join(table.unpack(t))
		end
		soft.add(function() return seen(brows(), function(p) return V(0, -0.2, p.Z) end) end, SATIN) -- smooth, so that their sharp line shows
		soft.add(function() return brows(true) end, c(84, 86, 93)) -- dark line below
		soft.add(function() -- thin dark gaps around hood and trunk lid
			local a, b = {}, {}
			for i = 9, 1, -0.5 do table.insert(a, hood.at(i, 1)) end
			for j = 1.5, 8.5, 0.5 do table.insert(a, hood.at(1, j)) end
			for i = 1, 9, 0.5 do table.insert(a, hood.at(i, 9)) end
			for j = 8, 2, -1 do table.insert(a, hood.at(9, j)) end
			for i = 2, 11, 0.5 do table.insert(b, lid.at(i, 1)) end
			for j = 1.5, 6.5, 0.5 do table.insert(b, lid.at(11, j)) end
			for i = 11, 2, -0.5 do table.insert(b, lid.at(i, 7)) end
			for j = 6, 2, -1 do table.insert(b, lid.at(2, j)) end
			for _, q in { a, b } do for i, p in q do q[i] = p + V(0, 0.035, 0) end end
			return seen(G.join(G.tube(a, 0.055, { n = 3, closed = true }), G.tube(b, 0.055, { n = 3, closed = true })), function() return V(0, 1, 0) end, -0.6)
		end, DARK)
		------------------------------ our own sign: ring with two seagull wings. Drawn with radius 1, faces +Z
		local function emblem(open, n) -- open: only the bird. n = how round
			local bird = mirrored({ { 0, 0.12 }, { 0.07, 0.06 }, { 0.24, 0.32 }, { 0.44, 0.44 }, { 0.64, 0.38 }, { 0.86, 0.06 }, { 0.62, 0.17 }, { 0.42, 0.16 }, { 0.24, -0.02 }, { 0.11, -0.3 }, { 0, -0.46 } })
			return open and G.extrude(bird, 0.16) or G.join(G.move(G.lathe({ { 0.86, -0.09 }, { 0.88, 0.1 }, { 0.98, 0.1 }, { 1, -0.09 } }, { n = n or 22, closed = true }), rx(90)), G.extrude(bird, 0.16))
		end
		local function sign(at, r, col) chrome.add(function() return G.move(G.scale(emblem(false, r < 0.3 and 14 or 22), r, r, r), at) end, col) end
		------------------------------ nose: dark grille with bar and sign, lamps, bumper with two horns, plate
		soft.add(function()
			local tunnel = G.skin(function(p, q) local g = p * #GRILLE; local k = floor(g + 1e-6); local a, b = GRILLE[k % #GRILLE + 1], GRILLE[(k + 1) % #GRILLE + 1]; local z, y = lerp(a[1], b[1], g - k), lerp(a[2], b[2], g - k); return nose(z, y, 0.02):Lerp(V(-11.5, 2.86 + (y - 2.86) * 0.96, z * 0.97), q) end, { nu = #GRILLE, nv = 1, out = 0, deep = 0.04, mid = function(p) return V(p.X, 2.86 + (p.Y - 2.86) * 2, p.Z * 2) end })
			return G.join(tunnel, box(0.1, 1.5, 5.2, CF(-11.48, 2.86, 0)))
		end, NIGHT)
		soft.add(function() -- fine net in the grille
			local t = {}
			local function bar(y, z, h, w) table.insert(t, { V(-11.58, y - h, z - w), V(-11.58, y - h, z + w), V(-11.58, y + h, z + w), V(-11.58, y + h, z - w) }) end
			for i = -7, 7 do bar(2.86, i * 0.34, 0.65 - 0.225 * (abs(i) / 7) ^ 3, 0.0225) end
			for i = -2, 2 do bar(2.88 + i * 0.26, 0, 0.0225, 2.5 - 0.175 * i * i) end
			return quads(t)
		end, c(56, 58, 67))
		chrome.add(function() -- chrome lip around the grille, wider below
			local out = {}
			for i, p in GRILLE do local d = p[2] < 2.7 and 0.17 or 0.07; out[i] = { p[1] * 1.035, p[2] + (p[2] - 2.86) / 0.69 * d } end
			return holed(out, GRILLE, nose, { exact = true, rings = 1, out = 0.06, deep = 0.12, mid = { 0, 2.86 } })
		end, TRIM)
		chrome.add(function() -- and the bar
			local bar, r = {}, { 0.1, 0.1, 0.1, 0.09, 0.075, 0.04 }
			for i, z in { 0.55, 1, 1.5, 2, 2.4, 2.72 } do bar[i] = nose(z, 2.88, i < 4 and 0.02 or i == 6 and 0.1 or 0.05) end
			return G.both(G.tube(bar, r, { n = 6 }))
		end, METAL)
		soft.add(function() return turned({ { 0.57, -0.06 }, { 0.57, 0.06 }, { 0, 0.06 } }, 22, CF(-12.42, 2.87, 0) * rz(90)) end, c(34, 36, 43))
		sign(CF(-12.52, 2.87, 0) * ry(-90), 0.64, c(204, 206, 210))
		do
			local at = CF(-12.1, 4.0, 0) * ry(-90) * rx(-24)
			lenses.add(function() return turned({ { 0.2, -0.04 }, { 0.2, 0.04 }, { 0, 0.04 } }, 16, at * rx(90)) end, c(34, 44, 74))
			sign(at * CF(0, 0, 0.05), 0.2, c(204, 206, 210))
		end
		local LAMP, SMALL = CF(-11.62, 3.79, 3.94) * ry(-86) * rx(4), CF(-11.5, 2.69, 3.88) * ry(-84) * rx(-3)
		local function ahead() return V(-1, 0, 0) end
		chrome.add(function() -- bright rings
			return seen(G.both(G.join(turned({ { 0.69, 0.02 }, { 0.7, 0.11 }, { 0.73, 0.12 }, { 0.78, 0.05 }, { 0.8, -0.06 }, { 0.72, -0.08 } }, 24, LAMP * rx(90), true), turned({ { 0.2, 0.04 }, { 0.215, 0.1 }, { 0.255, 0.08 }, { 0.26, -0.02 } }, 12, SMALL * rx(90), true))), ahead, -0.2)
		end, METAL)
		soft.add(function() -- dark rings between glass and chrome, and behind the chrome
			return seen(G.both(G.join(turned({ { 0.62, 0.02 }, { 0.65, 0.07 }, { 0.71, 0.09 } }, 22, LAMP * rx(90), true), turned({ { 0.71, -0.1 }, { 0.835, -0.07 }, { 0.835, -0.13 } }, 24, LAMP * rx(90), true), turned({ { 0.17, 0.07 }, { 0.3, -0.01 }, { 0.17, -0.06 } }, 12, SMALL * rx(90), true))), ahead)
		end, c(66, 71, 83))
		soft.add(function() return pick(G.both(G.join(turned({ { 0.8, -0.1 }, { 0.84, -0.5 }, { 0, -0.5 } }, 20, LAMP * rx(90)), turned({ { 0.27, -0.04 }, { 0.3, -0.35 }, { 0, -0.35 } }, 10, SMALL * rx(90)))), function(_, n) return abs(n.X) < 0.6 end) end, SATIN) -- pots, only their walls
		local function lens(r) return 0.18 - 0.33 * r * r end -- how far the lamp glass bulges out
		s:limb("Lamps", CF(), "glow 0.74 4 up"):mesh("seagull300.lamps", function()
			local t = {}
			for i = -3, 3 do -- fine lines in the glass
				local x = i * 0.162; local h = sqrt(0.6 ^ 2 - x * x)
				local function on(q, d) local y = h * q; return LAMP * V(x + d, y, lens(sqrt(x * x + y * y)) + 0.014) end
				for k = 0, 2 do local a, b = -1 + k * 2 / 3, -1 + (k + 1) * 2 / 3; table.insert(t, { on(a, -0.02), on(a, 0.02), on(b, 0.02), on(b, -0.02) }) end
			end
			for i = 1, 21 do local q = {}; for k, p in t[i] do q[5 - k] = V(p.X, p.Y, -p.Z) end; table.insert(t, q) end
			return tint({
				{ G.both(turned({ { 0.65, 0 }, { 0.64, lens(0.64) }, { 0.45, lens(0.45) }, { 0.22, lens(0.22) }, { 0, lens(0) } }, 22, LAMP * rx(90))), c(190, 196, 196) },
				{ quads(t), c(128, 135, 142) },
				{ G.both(turned({ { 0.13, 0.17 }, { 0.12, 0.215 }, { 0, 0.225 } }, 12, LAMP * rx(90))), c(128, 135, 142) }, -- cap of the bulb in the middle
				{ G.both(turned({ { 0.2, 0 }, { 0.19, 0.1 }, { 0.12, 0.17 }, { 0, 0.2 } }, 12, SMALL * rx(90))), c(236, 126, 34) },
			})
		end, LIGHT, "Gloss")
		chrome.add(function() -- bumpers with upright horns
			local function bow(q, h, w, n, mid) for _, p in q do p[4] = p[4] or 1 end; return bumper(path(q, n), h, w, mid) end
			local front, back = V(-8, 0, 0), V(9, 0, 0)
			local function horn(x, y, z, k) local p, r = {}, {}; for i, q in { { -0.6, -0.2, 0.08 }, { -0.5, -0.02, 0.15 }, { -0.04, 0.045, 0.178 }, { 0.46, 0, 0.16 }, { 0.6, -0.18, 0.07 } } do p[i] = V(x + q[2] * k, y + q[1], z); r[i] = q[3] end; return G.tube(p, r, { n = 8 }) end
			return G.join(
				bow({ { -12.34, 1.98, -2.6 }, { -12.46, 1.95, -1.4 }, { -12.5, 1.94, 0 }, { -12.46, 1.95, 1.4 }, { -12.34, 1.98, 2.6 } }, 0.42, 0.28, 1, front),
				G.both(G.join(
					bow({ { -12.08, 1.97, 2.2, 0.7 }, { -12.22, 1.98, 2.62, 1 }, { -12.18, 1.95, 3.35 }, { -11.98, 1.92, 4.02 }, { -11.62, 1.93, 4.5 }, { -11.15, 1.98, 4.75 }, { -10.36, 2.08, 4.85, 0.94 } }, 0.62, 0.42, 2, front),
					bow({ { 14.24, 2.32, 0 }, { 14.12, 2.32, 1.5 }, { 13.86, 2.33, 2.4 }, { 13.42, 2.38, 3.15 }, { 12.88, 2.48, 3.8 }, { 12.4, 2.6, 4.2 }, { 11.98, 2.68, 4.36, 0.9 } }, 0.6, 0.4, 2, back),
					horn(-12.74, 2.12, 2.42, -1), horn(14.52, 2.45, 1.52, 1))))
		end, METAL, 50)
		local function tag(at, w, h, back, letters) -- number plate: frame, plate, words
			soft.add(function() return box(w, h, 0.1, at) end, c(214, 216, 220))
			soft.add(function() return box(w - 0.1, h - 0.1, 0.1, at * CF(0, 0, 0.07)) end, back)
			s:text(at * CF(0, 0, 0.135), w - 0.22, h - 0.16, label, { color = letters, stroke = false, pad = 0, font = FONT })
		end
		tag(CF(-12.86, 1.97, 0) * ry(-90) * rx(-4), 2.96, 0.7, c(84, 18, 24), c(238, 238, 234))
		tag(CF(14.72, 2.44, 0) * ry(90) * rx(-6), 2.6, 0.72, NIGHT, c(236, 238, 242))
		------------------------------ sides: vent with four slanted scoops, chrome bars, chrome strip
		local VENT = rounded({ { -4.27, 3.86, 0.18 }, { -3.8, 2.58, 0.12 }, { -1.85, 2.62, 0.22 }, { -2.42, 3.88, 0.1 } }, 0.15, 0.7, 3)
		local function invent(u, v, d) return onSide(lerp(lerp(-4.27, -2.42, u), lerp(-3.8, -1.85, u), v), lerp(3.86, 2.6, v), d) end -- u = 0 .. 1 from left to right, v from above down
		soft.add(function() return hollow(G.both(plate(VENT, onSide, { out = 0.04, deep = 0.05, rings = 1 }))) end, c(44, 46, 53))
		soft.add(function()
			return G.both(wire(VENT, function(a, b) return onSide(a, b, 0.035) end, 0.04, true, { n = 3 }))
		end, c(134, 135, 139))
		soft.add(function()
			local t = {}
			for i = 0, 3 do t[i + 1] = G.skin(function(p, q) return invent((i + lerp(0.08, 0.6, p)) / 4, lerp(0.06, 0.94, q), 0.165 - 0.11 * p) end, { nu = 2, nv = 3, out = 0, deep = 0.05, mid = V(-3, 3, 0) }) end
			return half(G.both(G.join(table.unpack(t))), { true, true, true })
		end, c(134, 135, 139))
		s:mesh(bars == 2 and "seagull300.bars" or "seagull300.bars.fake", function() -- the bars across the vents: they are counted
			local t = {}
			for i = 1, bars do
				local y = bars == 2 and ({ 3.5, 3.03 })[i] or ({ 3.6, 3.25, 2.9 })[i]
				local x = lerp(-3.8, -4.27, (y - 2.58) / 1.28)
				table.insert(t, G.tube({ onSide(x - 0.3, y - 0.01, 0.12), onSide(x + 0.9, y, 0.19), onSide(x + 2.25, y + 0.03, 0.12) }, 0.075, { n = 6 }))
			end
			return tint({ { G.both(G.join(table.unpack(t))), METAL, 50 } })
		end, LIGHT, "Chrome")
		chrome.add(function() -- the long strips
			local q = {}
			for i = 0, 7 do table.insert(q, onSide(lerp(-5.62, 4.66, i / 7), lerp(2.14, 2.22, i / 7), 0.02)) end
			return seen(G.both(G.tube(q, 0.06, { n = 6, flat = 1.5 })), function(p) return V(0, 0, p.Z) end)
		end, METAL, 50)
		for _, k in { 1, -1 } do s:limb(k > 0 and "ShineLeft" or "ShineRight", CF(-0.4, 2.18, 5.27 * k), "slide x 4 6"):mesh("seagull300.shine", function() return G.tube({ V(-0.5, 0, 0), V(-0.36, 0, 0), V(0, 0, 0), V(0.36, 0, 0), V(0.5, 0, 0) }, { 0.06, 0.36, 0.5, 0.36, 0.06 }, { n = 6 }) end, c(248, 249, 250), "Gloss", { size = V(1.1, 0.13, 0.07) }) end -- a light that runs along them
		------------------------------ glass in chrome frames
		local WIND, REAR = {}, {}
		for i, q in { { { 1, 0.02 }, { 1, 0.25 }, { 1, 0.5 }, { 0.995, 0.74 }, { 0.95, 0.91 }, { 0.84, 0.985 }, { 0.66, 1 }, { 0.33, 1 } }, { { 1, 0.02 }, { 1, 0.27 }, { 1, 0.56 }, { 0.985, 0.8 }, { 0.92, 0.93 }, { 0.8, 0.99 }, { 0.63, 1 }, { 0.32, 1 } } } do
			local t = i == 1 and WIND or REAR
			for _, p in { { 0, 0.02 }, { 0.36, 0.02 }, { 0.7, 0.02 } } do table.insert(t, p) end
			for _, p in q do table.insert(t, p) end
			table.insert(t, { 0, 1 })
			for k = #t - 1, 2, -1 do table.insert(t, { -t[k][1], t[k][2] }) end
		end
		local CLEAR = c(126, 144, 158)
		s:mesh("seagull300.glass", function()
			return tint({ { hollow(G.join(plate(WIND, ws, { out = 0.02, deep = 0.05, mid = { 0, 0.5 }, rings = 3 }), plate(REAR, bg, { out = 0.02, deep = 0.05, mid = { 0, 0.5 }, rings = 3 }), G.both(plate(QUARTER, onBack, { out = -0.03, deep = 0.06, rings = 1 })))), LIGHT } })
		end, CLEAR, "Gloss", { t = 0.74 })
		chrome.add(function()
			return seen(G.join(wire(WIND, function(a, b) return ws(a, b, 0.07) end, 0.07, true, { n = 4 }), wire(REAR, function(a, b) return bg(a, b, 0.06) end, 0.065, true, { n = 4 })), function(p) return p - V(2.5, 4.5, p.Z * 0.8) end)
		end, TRIM, 75)
		chrome.add(function() return seen(G.both(wire(QUARTER, function(a, b) return onBack(a, b, 0.04) end, 0.055, true, { n = 4 })), function(p) return V(0, 0, p.Z) end) end, TRIM, 75)
		soft.add(function() -- black rubber under the chrome
			return G.join(wire(WIND, function(a, b) return ws(a, b, -0.03) end, 0.115, true, { n = 3 }), wire(REAR, function(a, b) return bg(a, b, -0.03) end, 0.105, true, { n = 3 }), G.both(wire(QUARTER, function(a, b) return onBack(a, b, -0.04) end, 0.09, true, { n = 3 })))
		end, NIGHT)
		------------------------------ in front of the windshield and on the roof: air slots, wipers
		soft.add(function()
			local on = finder(cab, "X", "Z", { 4, 6, 6, 10 }, middle)
			return G.join(plate({ { -3.06, -1.4 }, { -2.62, -1.4 }, { -2.62, 0 }, { -2.62, 1.4 }, { -3.06, 1.4 }, { -3.06, 0 } }, onHood, { out = 0.02, deep = 0.05, rings = 1 }), G.both(plate(rounded({ { 5.8, 0.2 }, { 6.2, 0.2 }, { 6.16, 1.28 }, { 5.86, 1.28 } }, 0.12, 0.5), on, { out = 0.035, deep = 0.05, rings = 1 })))
		end, NIGHT)
		chrome.add(function() -- thin bars over the slot, wipers
			local t = {}
			for i = -9, 9 do table.insert(t, G.tube({ onHood(-3.05, i * 0.148, 0.03), onHood(-2.63, i * 0.148 + 0.06, 0.03) }, 0.035, { n = 3 })) end
			for _, z in { -1.7, 1.15 } do
				local foot = V(-1.95, 5.72, z)
				local function on(a, b) return ws(a / 3.7, b, 0.13) end
				table.insert(t, G.tube({ foot, foot + V(0, 0.14, 0.02), on(z + 0.5, 0.1), on(z + 1.1, 0.12) }, { 0.09, 0.06, 0.04, 0.035 }, { n = 5 }))
				table.insert(t, G.tube({ on(z + 0.05, 0.05), on(z + 1.1, 0.11), on(z + 2.2, 0.13) }, 0.032, { n = 4 }))
			end
			return G.join(table.unpack(t))
		end, c(126, 130, 138))
		------------------------------ tail: sign, name, handle, lamps, exhaust
		do
			local p, q = onLid(12.8, 0, 0.05), onLid(13.25, 0, 0.06)
			sign(CF(p) * ry(90) * rx(-50), 0.42, c(208, 212, 219))
			s:text(CF(q) * ry(90) * rx(-43), 2.6, 0.46, label, { color = c(236, 240, 246), stroke = false, pad = 0, font = FONT })
			local function under(x, r) local low = {}; for i = -4, 4 do low[i + 5] = onLid(x - 0.0048 * i * i, i * 0.31, 0.03) end; return G.tube(low, { 0.015, 0.03, r, r, r, r, r, 0.03, 0.015 }, { n = 4 }) end
			soft.add(function() return under(13.5, 0.04) end, c(70, 72, 80)) -- shadow of the line below the name
			chrome.add(function() return under(13.46, 0.035) end, c(222, 225, 230))
			chrome.add(function() return G.join(G.move(G.lathe({ { 0.13, 0 }, { 0.11, 0.09 }, { 0, 0.12 } }, { n = 10 }), CF(onLid(13.98, 0, 0)) * rz(-68)), G.tube({ onLid(14, 0, 0.1), onLid(14.08, 0, 0.12), onLid(14.15, 0, 0.06) }, 0.06, { n = 5 })) end, METAL)
		end
		lenses.add(function() return hollow(G.both(plate({ { 3.86, 3.01 }, { 3.56, 3 }, { 3.27, 2.99 }, { 3.24, 2.62 }, { 3.52, 2.61 }, { 3.8, 2.59 } }, onTail, { out = 0.13, deep = 0.05, rings = 1 }))) end, c(196, 26, 32))
		lenses.add(function() return hollow(G.both(plate({ { 3.2, 2.99 }, { 2.98, 3 }, { 2.76, 3.02 }, { 2.7, 2.66 }, { 2.95, 2.64 }, { 3.18, 2.62 } }, onTail, { out = 0.13, deep = 0.05, rings = 1 }))) end, c(230, 118, 28))
		chrome.add(function()
			local function on(a, b) return onTail(a, b, 0.1) end
			return G.both(G.join(wire({ { 3.92, 3.05 }, { 3.56, 3.04 }, { 3.23, 3.03 }, { 2.98, 3.04 }, { 2.72, 3.06 }, { 2.65, 2.62 }, { 2.95, 2.6 }, { 3.21, 2.58 }, { 3.52, 2.57 }, { 3.86, 2.55 } }, on, 0.055, true, { n = 5 }), wire({ { 3.23, 3.03 }, { 3.21, 2.58 } }, on, 0.045, false, { n = 5 })))
		end, TRIM)
		chrome.add(function() return turned({ { 0.2, 0 }, { 0.2, 4 }, { 0.26, 4 }, { 0.26, 0 } }, 14, CF(9, 0.98, 1.95) * rz(-91), true) end, METAL)
		soft.add(function() return turned({ { 0.21, 0.4 }, { 0.21, 3.7 }, { 0, 3.7 } }, 12, CF(9, 0.98, 1.95) * rz(-91)) end, NIGHT)
		------------------------------ inside: high sills, seats, dash, steering wheel, everything in leather
		local OPEN = {} -- the edge of the door opening below the window
		for j = 9, 3.5, -0.5 do table.insert(OPEN, side.at(10, j)) end
		for i = 10, 14, 0.5 do table.insert(OPEN, side.at(i, 3)) end
		for j = 3.5, 9, 0.5 do table.insert(OPEN, side.at(14, j)) end
		local function ledge(i, k) -- from the edge of the opening inwards: k = 0 edge, 1 round top, 2 inner edge, 3 down in the cabin
			local n = #OPEN - 1
			local e = OPEN[i] - V(0, 0, 0.06)
			local q = V(1.9 + (e.X - 1.9) * 0.82, e.Y - 0.06, 3.35)
			local dx, dy = q.X - 1.9, q.Y - 4.6
			local w = min(3.6 / max(dx, 1e-3), 3.55 / max(-dx, 1e-3), 3 / max(-dy, 1e-3))
			if k == 0 then return e elseif k == 1 then return e:Lerp(q, 0.5) + V(0, 0.05, 0) elseif k == 2 then return q end
			local y = min(4.6 + dy * w, 5.3)
			return V(min(1.9 + dx * w, 4.95), y, dx > 0 and y > 4.6 and 3.75 * ((y - 3.95) / 1.45) ^ (1 / 7) or 3.25) -- behind the door it meets the hollow behind the seats
		end
		leather.add(function()
			return hollow(G.both(G.skin(function(p, t) return ledge(floor(p * (#OPEN - 1) + 1.5), floor(t * 3 + 0.5)) end, { nu = #OPEN - 1, nv = 3, out = 0, deep = 0.08, mid = function(p) return V(1.9 + (p.X - 1.9) * 1.3, 4.6 + (p.Y - 4.6) * 1.3, p.Z + 1) end })))
		end, LIGHT, 50)
		leather.add(function() -- seams on it
			local a, b = {}, {}
			for i = 3, #OPEN - 2 do table.insert(a, ledge(i, 2):Lerp(ledge(i, 1), 0.12) + V(0, 0.02, 0.02)); table.insert(b, ledge(i, 0):Lerp(ledge(i, 1), 0.3) + V(0, 0.03, 0.02)) end
			return seen(G.both(G.join(G.tube(a, 0.04, { n = 3 }), G.tube(b, 0.03, { n = 3 }))), function(p) return V(1.9, 5, p.Z * 1.3) - p end, 0)
		end, SHADE)
		leather.add(function() -- hollow behind the seats, up to the back window
			local P = { { 4.75, 1.6 }, { 4.98, 3.95 }, { 6.3, 4.3 }, { 7, 4.82 }, { 7.55, 5.36 }, { 8.7, 5.51 } } -- the end lies on the rubber of the window
			return hollow(G.skin(function(p, t)
				local u, g = 2 * p - 1, t * 5; local k = min(floor(g + 1e-6), 4)
				local x, y = lerp(P[k + 1][1], P[k + 2][1], g - k), lerp(P[k + 1][2], P[k + 2][2], g - k)
				local w = lerp(3.75, 2.95, math.clamp((x - 5) / 3.3, 0, 1))
				return V(x - 0.42 * u * u * max(x - 7.5, 0), y + (5.4 - y) * abs(u) ^ 7, u * w)
			end, { nu = 14, nv = 5, out = 0, deep = 0.06, mid = function(p) return p + V(1, -1.5, 0) + V(0, 0, p.Z * 0.3) end }))
		end, SHADE)
		leather.add(function() -- posts around the windows from the inside
			local t = {}
			for j = 1, 5, 1 do table.insert(t, cab.at(4, j)) end
			for j = 5, 1, -1 do table.insert(t, cab.at(6, j)) end
			for i, p in t do t[i] = { p.X, p.Y } end
			return behind(G.both(G.join(holed(t, QUARTER, onBack, { exact = true, out = -0.1, deep = 0.21, rings = 1 }), cab.mesh({ along = 1, across = 1, from = 1.15, to = 2, first = 1, last = 5, out = -0.1, deep = 0.21, mid = middle }))))
		end, LIGHT)
		local TAN = c(118, 80, 62)
		soft.add(function() -- ceiling
			local function piece(i0, i1, j0, along) return cab.mesh({ along = along, across = 1, from = i0, to = i1, first = j0, last = 10, out = -0.1, deep = 0.21, mid = middle }) end
			return behind(G.both(G.join(piece(4, 5.95, 5, 2), piece(1.1, 2, 5, 1), piece(2, 4, 9, 1))))
		end, TAN)
		soft.add(function() -- black rubber around both openings
			local t = {}
			for _, p in OPEN do table.insert(t, p + V(0, 0, -0.03)) end
			for j = 2, 9 do table.insert(t, cab.at(4, j)) end
			table.insert(t, cab.at(3, 9))
			for j = 9, 2, -1 do table.insert(t, cab.at(2, j)) end
			return G.both(G.tube(t, 0.055, { n = 3, closed = true }))
		end, NIGHT)
		local function pillow(p0, p1, up, w, th, rolls) -- a cushion with long rolls between two points
			local rows, dir = {}, p1 - p0
			for _, q in { { 0, 0.35 }, { 0.05, 0.85 }, { 0.5, 1.08 }, { 0.93, 0.95 }, { 1, 0.4 } } do
				local o, row = p0 + dir * q[1], {}
				for i = 0, rolls * 3 do table.insert(row, o + V(0, 0, -w / 2 + w * i / (rolls * 3)) + up * th * q[2] * (0.8 + 0.2 * sin(math.pi * (i % 3) / 3)) * (i > 0 and i < rolls * 3 and 1 or 0.7)) end
				table.insert(row, o + V(0, 0, w / 2) - up * 0.08); table.insert(row, o + V(0, 0, -w / 2) - up * 0.08)
				table.insert(rows, row)
			end
			return G.loft(rows)
		end
		leather.add(function() return G.both(G.move(G.join(pillow(V(3.55, 2.45, 0), V(4.98, 4.9, 0), V(-0.863, 0.504, 0), 1.95, 0.5, 6), pillow(V(0.95, 2.72, 0), V(3.6, 2.5, 0), V(0.08, 0.996, 0), 1.95, 0.5, 6)), CF(0, 0, 1.92))) end, LIGHT)
		leather.add(function() -- floor, tunnel, seat boxes
			local function b(x0, x1, y0, y1, z) return box(x1 - x0, y1 - y0, z * 2, CF((x0 + x1) / 2, (y0 + y1) / 2, 0)) end
			return G.join(b(-1.75, 4.9, 1.45, 1.6, 3.35), b(-1.75, 4.7, 1.6, 2.85, 0.62), G.both(G.move(b(1, 4.3, 1.6, 2.5, 0.9), CF(0, 0, 1.92))), b(-1.8, -1.65, 1.45, 5.4, 3.6))
		end, function(n, p) return p.X < -1.7 and n.X < 0.5 and c(30, 30, 32) or DEEP end) -- black on the side of the engine
		leather.add(function() -- dashboard
			local rows = {}
			for _, z in { -3.24, -3, -2.7, -2.3, -1.9, -1.5, -1.1, -0.8, 0, 1.5, 2.8, 3.24 } do
				local F, h = ws(z / 3.76, 0), abs(z + 1.9) < 1.05 and (1 - ((z + 1.9) / 1.05) ^ 2) or 0
				table.insert(rows, { V(F.X + 0.04, F.Y - 0.08, z), V(F.X + 0.6, 5.56 + 0.24 * h, z), V(-0.1, 5.56 + 0.4 * h, z), V(0.14 + 0.2 * h, 5.44 + 0.34 * h, z), V(0.2 + 0.2 * h, 5.22 + 0.1 * h, z), V(0, 5.02, z), V(F.X + 0.1, 4.9, z) })
			end
			return G.join(G.loft(rows), G.both(box(0.5, 1.1, 0.3, CF(-0.22, 4.52, 3.08) * rz(-8))))
		end, LIGHT)
		soft.add(function() return box(0.14, 1.05, 5.9, CF(-0.12, 4.52, 0) * rz(-8)) end, c(118, 120, 126))
		do -- white dials with dark marks and one needle each: speed, revs, three small ones, clock
			local DIALS = { { 0.38, 5.35, -1.42, 0.36, 8, 40 }, { 0.38, 5.35, -2.38, 0.36, 8, -50 }, { 0.02, 4.6, -1.5, 0.2, 4, 20 }, { 0.02, 4.6, -2, 0.2, 4, -30 }, { 0.02, 4.6, -2.5, 0.2, 4, 60 }, { 0.02, 4.6, 0, 0.27, 8, 130 } }
			soft.add(function() local t = {}; for i, q in DIALS do t[i] = turned({ { q[4], -0.2 }, { q[4], 0.03 }, { 0, 0.03 } }, q[4] > 0.3 and 14 or 12, CF(q[1], q[2], q[3]) * rz(-90)) end; return seen(G.join(table.unpack(t)), function() return V(1, 0, 0) end, -0.5) end, c(214, 210, 198))
			soft.add(function()
				local list = {}
				for _, q in DIALS do
					local o, r = V(q[1] + 0.036, q[2], q[3]), q[4]
					local function bar(a, r0, r1, w) local d, e = V(0, cos(rad(a)), sin(rad(a))), V(0, -sin(rad(a)), cos(rad(a))) * w; table.insert(list, { o + d * r0 - e, o + d * r1 - e, o + d * r1 + e, o + d * r0 + e }) end
					for i = 1, q[5] do bar(360 * i / q[5], r * 0.7, r * 0.93, r * 0.05) end
					bar(q[6], -r * 0.15, r * 0.66, r * 0.07)
				end
				return quads(list)
			end, NIGHT)
		end
		soft.add(function() local t = {}; for i = 0, 1 do t[i + 1] = turned({ { 0.09, 0 }, { 0.09, 0.12 }, { 0, 0.14 } }, 8, CF(-0.02, 4.55, 0.8 + i * 0.5) * rz(-90)) end; return G.join(table.unpack(t)) end, c(214, 210, 198)) -- knobs
		chrome.add(function() -- rail below the back window, mirror on the dash, latch on the sill, gear lever
			local t, rail = {}, {}
			for i = -4, 4 do local u = i / 4; rail[i + 5] = V(7.62 - 0.3 * u * u, 5.5, u * 2.55) end
			table.insert(t, G.tube(rail, 0.06, { n = 5 }))
			table.insert(t, G.join(G.move(G.scale(G.super(3, 2.4, { n = 8 }), 0.22, 0.34, 1.15), CF(-0.6, 6.02, 0)), G.tube({ V(-0.62, 5.5, 0), V(-0.62, 5.95, 0) }, 0.05, { n = 5 })))
			table.insert(t, G.both(G.join(box(0.8, 0.06, 0.26, CF(2.5, 3.5, 4.5)), box(0.26, 0.12, 0.12, CF(2.5, 3.54, 4.5)))))
			table.insert(t, G.tube({ V(1, 2.8, 0), V(0.9, 3.5, 0), V(1.05, 3.95, 0) }, 0.05, { n = 5 }))
			return G.join(table.unpack(t))
		end, METAL)
		s:limb("Steering", CF(1.02, 5.05, -1.9) * ry(90) * rx(-28), "turn z 7 5 sine 0.2"):mesh("seagull300.steering", function()
			local ring, t = {}, {}
			for i = 1, 22 do local a = 2 * math.pi * i / 22; ring[i] = V(cos(a) * 1.18, sin(a) * 1.18, 0) end
			table.insert(t, G.tube(ring, 0.075, { n = 5, closed = true }))
			for _, a in { 0, 180 } do table.insert(t, G.move(G.loft({ { V(0.1, 0.13, 0.03), V(0.1, -0.13, 0.03), V(0.1, -0.13, -0.05), V(0.1, 0.13, -0.05) }, { V(1.16, 0.08, 0.02), V(1.16, -0.08, 0.02), V(1.16, -0.08, -0.03), V(1.16, 0.08, -0.03) } }), rz(a))) end
			table.insert(t, turned({ { 0.3, -0.06 }, { 0.3, 0.08 }, { 0.22, 0.14 }, { 0, 0.16 } }, 16, rx(90)))
			return tint({ { G.join(table.unpack(t)), c(226, 220, 204) }, { turned({ { 0.62, -0.03 }, { 0.62, 0.04 }, { 0.68, 0.04 }, { 0.68, -0.03 } }, 20, rx(90), true), METAL } })
		end, LIGHT, "Smooth")
		soft.add(function() return G.tube({ V(0.98, 5.02, -1.9), V(-0.3, 4.4, -1.9) }, 0.14, { n = 6 }) end, NIGHT)
		------------------------------ the doors: drawn closed, then opened around the hinge in the roof
		local HY, HZ, WIDE = 7.9, 0.5, 61
		local I0, I1, DOOR = 1.03, 4.97, {} -- one sheet over the whole door, in one bend from the lower edge (row 1) over the belt line (6) and the window up to the hinge (14)
		for i = 1, 5 do
			local t = {}
			for j, q in { 3, 4, 5, 6, 7, 9 } do t[j] = L(side.at(9 + i, q)) end
			for j = 2, 9 do t[j + 5] = L(cab.at(1.5 + i / 2, j)) end
			DOOR[i] = t
		end
		DOOR = net(DOOR)
		local function hub(p) return V(math.clamp(p.X, 0.3, 4.3), 4.5, 0) end
		local onPanel, onFrame = finder(DOOR, "X", "Y", { 1, 5, 1, 6 }, hub), finder(DOOR, "X", "Y", { 1, 5, 6, 11 }, hub)
		local WINDOW = rounded({ { 4.72, 7.1, 0.22 }, { 2.6, 7.25, 0 }, { 1.42, 7.22, 0.2 }, { 0.74, 6.72, 0.3 }, { 0, 5.78, 0.12 }, { 0, 5.62, 0.06 }, { 2.4, 5.57, 0 }, { 4.5, 5.56, 0.16 }, { 4.74, 6.4, 0 } }, 0.2, 1.1)
		local function up(i, j) -- direction out of the door
			i, j = math.clamp(i, 1.1, 4.9), math.clamp(j, 1.1, 13.9)
			local n = (DOOR.at(i + 0.05, j) - DOOR.at(i - 0.05, j)):Cross(DOOR.at(i, j + 0.05) - DOOR.at(i, j - 0.05)).Unit
			local p = DOOR.at(i, j)
			return n:Dot(p - hub(p)) < 0 and -n or n
		end
		local function sheet(j0, j1, across, out, deep, less) return DOOR.mesh({ along = 2, across = across, from = I0 + (less or 0), to = I1 - (less or 0), first = j0, last = j1, out = out, deep = deep, mid = hub }) end -- less = ends this much before the edge of the door
		local function frame(out, deep, less) -- the part around the window
			local t = {}
			local I0, I1 = I0 + (less or 0), I1 - (less or 0)
			local function put(i, j) local p = DOOR.at(i, j); table.insert(t, { p.X, p.Y }) end
			for k = 0, 8 do put(lerp(I0, I1, k / 8), 6) end
			for j = 6.5, 10, 0.5 do put(I1, j) end
			for k = 8, 0, -1 do put(lerp(I0, I1, k / 8), 10.5) end
			for j = 10, 6.5, -0.5 do put(I0, j) end
			return holed(t, WINDOW, onFrame, { exact = true, out = out, deep = deep, rings = 1 })
		end
		local function band() -- one silver edge around the whole door, it holds skin and lining together
			local E, rows, C = {}, {}, DOOR.at(3, 8)
			for j = 1, 14, 0.5 do table.insert(E, { I0, j }) end
			for k = 1, 3 do table.insert(E, { lerp(I0, I1, k / 4), 14 }) end
			for j = 14, 1, -0.5 do table.insert(E, { I1, j }) end
			for k = 7, 1, -1 do table.insert(E, { lerp(I0, I1, k / 8), 1 }) end
			local function at(k) local q = E[(k - 1) % #E + 1]; return DOOR.at(q[1], q[2]) end
			for k, q in E do
				local p, n = at(k), up(q[1], q[2])
				local e = (at(k + 1) - at(k - 1)):Cross(n).Unit
				if e:Dot(p - C) < 0 then e = -e end
				rows[k] = { p + n * 0.03 - e * 0.08, p + n * 0.035 + e * 0.015, p - n * 0.25 + e * 0.015, p - n * 0.25 - e * 0.17 }
			end
			return pick(G.loft(rows, { closed = true }), function(t) return max(t[1] % 4, t[2] % 4, t[3] % 4) > 1 end) -- without the side inside the door
		end
		for _, k in { 1, -1 } do
			local name, at = k > 0 and "seagull300.left." or "seagull300.right.", CF(0, -HY, -HZ * k)
			local d = s:limb(k > 0 and "LeftDoor" or "RightDoor", CF(0, HY, HZ * k) * rx(-WIDE * k), "turn x " .. 5 * k .. " 5")
			local function sided(m) return k > 0 and m or flip(m) end
			d:mesh(name .. "skin", function() return sided(steady(hollow(G.join(sheet(1, 6, 2), frame(0, 0.2), sheet(10.5, 14, 2))), V(2, 2.6, 3))) end, SILVER, "Paint", { at = at })
			d:mesh(name .. "lining", function() return tint({ { sided(behind(G.join(sheet(1, 6, 1, -0.03, 0.19, 0.07), frame(-0.03, 0.19, 0.07)))), LIGHT } }) end, LEATHER, "Smooth", { at = at })
			local trim, bright = pile(d, name .. "trim", "Smooth", { at = at }), pile(d, name .. "chrome", "Chrome", { at = at })
			trim.add(function() return sided(band()) end, SATIN)
			trim.add(function() return sided(behind(sheet(10.5, 14, 1, -0.03, 0.19, 0.07))) end, TAN)
			bright.add(function() return sided(G.join(wire(WINDOW, function(a, b) return onFrame(a, b, 0.03) end, 0.06, true, { n = 4 }), wire({ { 2, 7.2 }, { 1.74, 5.6 } }, function(a, b) return onFrame(a, b, -0.02) end, 0.05, false, { n = 4 }))) end, TRIM, 75)
			bright.add(function() -- handle between two rows of studs, grip on the inside
				return sided(G.join(G.tube({ onPanel(0.68, 4.33, 0.05), onPanel(1.3, 4.32, 0.09), onPanel(1.75, 4.31, 0.05) }, 0.055, { n = 5 }), G.tube({ onPanel(1.7, 4.31, 0.05), onPanel(1.76, 4.31, 0.08), onPanel(1.9, 4.31, 0.08), onPanel(1.96, 4.31, 0.05) }, { 0.05, 0.11, 0.11, 0.05 }, { n = 6 }), G.tube({ onPanel(1.6, 4.7, -0.2), onPanel(1.9, 4.7, -0.45), onPanel(2.6, 4.7, -0.45), onPanel(2.9, 4.7, -0.2) }, 0.06, { n = 5 })))
			end, METAL)
			trim.done(); bright.done()
			d:mesh(name .. "glass", function() return sided(plate(WINDOW, onFrame, { out = -0.07, deep = 0.06, rings = 1 })) end, CLEAR, "Gloss", { t = 0.74, at = at })
			if glued then d:mesh(name .. "glue", function() -- the fake: every door is glued together from two halves, the line runs around it
				local a, b, e = {}, {}, {}
				for j = 13.8, 10.5, -0.5 do table.insert(a, DOOR.at(3, j) + up(3, j) * 0.04) end
				for j = 6, 1.2, -0.5 do table.insert(b, DOOR.at(3, j) + up(3, j) * 0.04) end
				table.insert(b, DOOR.at(3, 1) + V(0, -0.07, -0.12))
				for j = 1.2, 6, 0.6 do table.insert(b, DOOR.at(3, j) - up(3, j) * 0.27) end
				for j = 10.5, 13.8, 0.6 do table.insert(e, DOOR.at(3, j) - up(3, j) * 0.27) end
				return sided(G.join(G.tube(a, 0.11, { n = 5 }), G.tube(b, 0.11, { n = 5 }), G.tube(e, 0.1, { n = 5 })))
			end, c(214, 190, 84), "Smooth", { at = at }) end
		end
		chrome.add(function() -- struts, they hold the doors
			local t = {}
			for _, q in { { V(0.98, 7.66, 1.9), V(0.98, 8.36, 0.76) }, { V(4.72, 7.45, 2.4), V(4.64, 8.36, 0.8) } } do table.insert(t, G.tube({ q[1], q[1]:Lerp(q[2], 0.5) }, 0.1, { n = 6 })); table.insert(t, G.tube({ q[1]:Lerp(q[2], 0.45), q[2] }, 0.065, { n = 5 })) end
			return G.both(G.join(table.unpack(t)))
		end, METAL)
		------------------------------ black below and in the wheel wells
		soft.add(function()
			local front = {} -- lower edge of the body from one front wheel to the other
			for i = 0, 11 do local e = side.at(5 - i / 3, 1); table.insert(front, V(e.X, e.Y, -e.Z)) end
			for i = 0, 16 do table.insert(front, nose(lerp(-2.75, 2.75, i / 16), 1.5)) end
			for i = 1, 12 do table.insert(front, side.at(1 + i / 3, 1)) end
			local t = { -- open sheets, nobody sees their backs
				G.skin(function(p, u) local g = u * (#front - 1); local k = min(floor(g + 1e-6), #front - 2); local e = front[k + 1]:Lerp(front[k + 2], g - k); return V(lerp(e.X + 0.035, abs(e.Z) < 2.95 and -9.3 or -10.14, p), e.Y + 0.02, e.Z * 0.997) end, { nu = 1, nv = #front - 1, out = 0, deep = 0.05, mid = V(-10, 9, 0) }), -- below the nose
				G.skin(function(p, u) local e = side.at(lerp(17.1, 23, p), 1); return V(e.X, e.Y + 0.08, e.Z * (2 * u - 1) * 0.98) end, { nu = 6, nv = 1, out = 0, deep = 0.05, mid = V(1, 9, 0) }), -- below the tail
			}
			for _, q in { { FX, -21, 195 }, { RX, -18, 201 } } do
				local function hoop(a, u) local x, y = q[1] + cos(a) * 2.34, R + sin(a) * 2.34; return V(x, y, lerp(2.9, onSide(x, math.clamp(y, 1.3, 4.5), y > 4 and -0.07 or -0.025).Z, u)) end -- out to the skin
				table.insert(t, G.both(G.join(G.skin(function(p, u) return hoop(rad(lerp(q[2], q[3], p)), u) end, { nu = 15, nv = 1, out = 0, deep = 0.04, mid = function(p) return V(q[1], R, p.Z):Lerp(p, 2) end }))))
			end
			return hollow(G.join(table.unpack(t)))
		end, NIGHT)
		soft.add(function() -- floor and the inner walls of the wheel wells
			local t = { box(20, 0.16, 6, CF(0.4, 1.3, 0)), box(10.4, 0.16, 9.2, CF(-0.5, 1.28, 0)), box(0.1, 0.34, 5.9, CF(-9.36, 1.42, 0)) }
			for _, q in { { FX, -21, 195 }, { RX, -18, 201 } } do table.insert(t, G.both(G.move(G.extrude(G.arc(0, 0, 2.36, q[2], q[3], 14), 0.1), CF(q[1], R, 2.9)))) end
			return G.join(table.unpack(t))
		end, NIGHT)
		soft.done(); chrome.done(); lenses.done(); leather.done(LEATHER)
		------------------------------ wheels: tire, silver disc with eight slots, polished lip and big chrome cap with the sign
		for _, q in { { "FrontLeft", FX, 4.0 }, { "FrontRight", FX, -4.0 }, { "RearLeft", RX, 4.16 }, { "RearRight", RX, -4.16 } } do
			local k = CF(q[2], R, q[3]) * (q[3] < 0 and ry(180) or CF())
			local function out() return V(0, 0, 1) end -- out of the wheel
			s:mesh("seagull300.wheel", function()
				local slots = {}
				for i = 0, 7 do
					local function p(x, y) return rz(-45 * i) * CF(0, 0.86, 0.615) * rx(-10) * V(x, y, 0.02) end
					table.insert(slots, { p(-0.18, 0), p(-0.13, -0.06), p(0.13, -0.06), p(0.18, 0) }); table.insert(slots, { p(0.18, 0), p(0.13, 0.06), p(-0.13, 0.06), p(-0.18, 0) })
				end
				return tint({
					{ turned({ { 0, -0.6 }, { 1.8, -0.72 }, { 2.04, -0.6 }, { 2.1, -0.42 }, { 2.1, 0.42 }, { 2.04, 0.6 }, { 1.8, 0.72 }, { 1.5, 0.68 }, { 1.34, 0.56 } }, 24, rx(90)), c(38, 39, 44) },
					{ pick(turned({ { 1.01, 0.54 }, { 0.95, 0.6 }, { 0.66, 0.65 } }, 20, rx(90)), function(_, n, p) return n.Z > -0.3 and p.X ^ 2 + p.Y ^ 2 > 0.3 end), c(146, 146, 148) },
					{ quads(slots), c(48, 50, 57) }, { seen(turned({ { 0.68, 0.6 }, { 0.72, 0.67 }, { 0.75, 0.6 } }, 20, rx(90), true), out), c(48, 50, 57) }, -- slots, dark line around the cap
				})
			end, LIGHT, "Smooth", { at = k })
			s:mesh("seagull300.cap", function()
				return tint({
					{ seen(turned({ { 1.37, 0.56 }, { 1.36, 0.7 }, { 1.31, 0.74 }, { 1.24, 0.66 }, { 1.12, 0.44 } }, 24, rx(90), true), out), METAL, 30 },
					{ seen(turned({ { 0.7, 0.6 }, { 0.69, 0.73 }, { 0.62, 0.83 }, { 0.54, 0.86 }, { 0.52, 0.9 }, { 0.3, 0.94 }, { 0, 0.95 } }, 20, rx(90)), out), METAL, 24 },
					{ seen(G.move(G.scale(emblem(true), 0.36, 0.36, 0.155), CF(0, 0, 0.95)), out), c(92, 96, 105) },
				})
			end, LIGHT, "Chrome", { at = k })
		end
	end)
end
