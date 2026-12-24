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
		local n, e = many(o.n or 10, 6), 2 / (o.sq or 2.6)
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
	-- letters made of bars, drawn in X/Y, middle at 0, 0, one unit high, thickness in Z from 0 up
	local function bow(cx, cy, rx1, ry1, a0, a1, n) local t = {}; for i = 0, n or 6 do local a = rad(lerp(a0, a1, i / (n or 6))); table.insert(t, { cx + cos(a) * rx1, cy + sin(a) * ry1 }) end; return t end
	local function chain(...) local t = {}; for _, l in { ... } do for _, p in l do table.insert(t, p) end end; return t end
	local ABC = {
		A = { 0.72, { { 0.02, 0 }, { 0.36, 1 }, { 0.7, 0 } }, { { 0.15, 0.3 }, { 0.57, 0.3 } } },
		B = { 0.62, { { 0, 0 }, { 0, 1 } }, chain({ { 0, 1 } }, bow(0.34, 0.76, 0.24, 0.24, 90, -90), { { 0, 0.52 } }), chain({ { 0.34, 0.52 } }, bow(0.34, 0.26, 0.28, 0.26, 90, -90), { { 0, 0 } }) },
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
		["#"] = { 0.4, bow(0.2, 0.5, 0.2, 0.5, 90, -270, 14), { { 0.02, 0.2 }, { 0.38, 0.8 } }, closed = true }, -- a narrow zero with a slash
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
					table.insert(list, bar(pts, w, 0, depth / h * (1 + z * 0.02), g.closed and k == 2))
				end
				x += g[1] * stretch + w + gap
			end
		end
		x -= gap
		return G.move(G.scale(glue(list), h, h, h), CF(-x * h / 2, -h / 2, 0)), x * h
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
		--[[ a line on the surface through photo pixels: { { px, py }, { px, py, "heel" }, ... }. "heel", "toe", "rim" (upper edge), "foot" (at the sole) nail a point to that edge.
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
				if q[3] then u, v = along(EDGE[q[3]], q[1], q[2]) else u, v = S.uv(q[1], q[2]) end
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
			local function where(s, t)
				local other = false
				if q.around then s = q.around == "toe" and 2 * s - 1 or 1 - 2 * s; if s < 0 then s, other = -s, true end; if q.around == "heel" then s = 1 - s end end
				local u0, v0 = A(s); local u1, v1 = B(s)
				local u, v = lerp(u0, u1, t), lerp(v0, v1, t)
				if other then return q.around == "heel" and 2 - u or -u, v end
				return u, v
			end
			local m, top, low = { v = {}, f = {} }, {}, {}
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
			local function tri(a, b, d) table.insert(m.f, { a, b, d }) end
			local function quad(a, b, d, e) tri(a, b, d); tri(a, d, e) end
			for i = 0, nu - 1 do for j = 0, nv - 1 do quad(top[i][j], top[i + 1][j], top[i + 1][j + 1], top[i][j + 1]); if q.closed then quad(low[i][j], low[i][j + 1], low[i + 1][j + 1], low[i + 1][j]) end end end
			for i = 0, nu - 1 do quad(low[i][0], low[i + 1][0], top[i + 1][0], top[i][0]); quad(top[i][nv], top[i + 1][nv], low[i + 1][nv], low[i][nv]) end
			for j = 0, nv - 1 do quad(top[0][j], top[0][j + 1], low[0][j + 1], low[0][j]); quad(low[nu][j], low[nu][j + 1], top[nu][j + 1], top[nu][j]) end
			local vol = 0
			for _, t in m.f do vol += m.v[t[1]]:Dot(m.v[t[2]]:Cross(m.v[t[3]])) end
			-- does it look outwards? (the lines may run either way)
			local u, v = where(0.31, 0.5)
			local e = 1e-3
			local a, b = raw(where(0.31 + e, 0.5)) - raw(where(0.31 - e, 0.5)), raw(where(0.31, 0.5 + e)) - raw(where(0.31, 0.5 - e))
			if a:Cross(b):Dot(normal(u, v)) < 0 then for _, t in m.f do t[2], t[3] = t[3], t[2] end; vol = -vol end
			if q.both then m = glue({ m, G.mirrorZ(m) }) end
			return m
		end
		-- points and normals along a line, n pieces. both = goes on around the heel (or the toe) to the other side
		function S.run(line, out, n, around)
			local P, N = {}, {}
			n = n or 40
			local function put(u, v) local q = normal(u, v); table.insert(P, raw(u, v) + q * out); table.insert(N, q) end
			if around == "toe" then for i = n, 1, -1 do local u, v = line(i / n); put(-u, v) end end
			for i = 0, n do local u, v = line(i / n); put(u, v) end
			if around == "heel" then for i = n - 1, 0, -1 do local u, v = line(i / n); put(2 - u, v) end end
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

		--[[ a flat island on the surface: outline in photo pixels, its corners get cut once so it looks soft. out = height of its top. Follows the curve of the shoe also when it is big ]]
		function S.blob(pts, out, o_)
			local list, cx, cy = {}, 0, 0
			for i, p in pts do local a, b = pts[(i - 2) % #pts + 1], pts[i % #pts + 1]; local k = o_ and o_.cut or 0.25; table.insert(list, { lerp(p[1], a[1], k), lerp(p[2], a[2], k) }); if k > 0 then table.insert(list, { lerp(p[1], b[1], k), lerp(p[2], b[2], k) }) end; cx += p[1] / #pts; cy += p[2] / #pts end
			if many(100) < 100 then local t = {}; for i = 1, #list, 2 do local a, b = list[i], list[i % #list + 1]; table.insert(t, { (a[1] + b[1]) / 2, (a[2] + b[2]) / 2 }) end; list = t end
			local mu, mv = S.uv(cx, cy)
			local uv, n = {}, #list
			for i, p in list do local x, y = o.px(p[1], p[2]); local u, v = S.uvAt(x, y, { mu, mv }); uv[i] = { u, v } end
			local m = { v = {}, f = {} }
			local function put(k, h) local r = {}; for i, q in uv do local u, v = lerp(mu, q[1], k), lerp(mv, q[2], k); table.insert(m.v, S.at(u, v, h)); r[i] = #m.v end return r end
			local rings = { put(1, out - 0.2), put(1, out - 0.03), put(0.9, out), put(0.45, out) }
			table.insert(m.v, S.at(mu, mv, out))
			local mid = #m.v
			for r = 1, 3 do for i = 1, n do local j = i % n + 1; local a, b = rings[r], rings[r + 1]; table.insert(m.f, { a[i], a[j], b[j] }); table.insert(m.f, { a[i], b[j], b[i] }) end end
			for i = 1, n do table.insert(m.f, { mid, rings[4][i], rings[4][i % n + 1] }) end
			local a, b, d = m.v[rings[3][1]], m.v[rings[3][floor(n / 3) + 1]], m.v[rings[3][floor(2 * n / 3) + 1]]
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
		-- layers of the sole. rows from the bottom up: { how far out, height }, each a number or a function(x, u). exact = take n as it is (ribs)
		function S.slab(rows, n, exact)
			local us, list = S.us(exact and n or many(n or 76, 28)), {}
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
			return band(P, N, q.w, q.t, { n = 8, sq = 3.5 })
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
		function S.lining(u0, q) -- the hole for the foot. u0 = front corner of the collar, front = x of its front wall, inset = distance to the edge, floor = height of the bottom
			local m, out, top, bot, low = many(q.n or 34, 16), {}, {}, {}, {}
			local n, pts = 8, {}
			for i = 0, m do local u = lerp(u0, 2 - u0, i / m); local p = raw(u, 1) + inward(u) * (q.inset or 0.4); table.insert(pts, p + V(0, q.lift or -0.1, 0)) end
			local a, z = pts[#pts], pts[1]
			for i = 1, n - 1 do local k = i / n; table.insert(pts, V(lerp(a.X, q.front or a.X, 1 - (2 * k - 1) ^ 4), lerp(a.Y, z.Y, k) - 0.5 * (1 - (2 * k - 1) ^ 4), lerp(a.Z, z.Z, k))) end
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
		local RED, WHITE, CREAM, INK = c(156, 34, 43), c(229, 221, 194), c(204, 191, 160), c(26, 27, 33)
		local DARKRED = c(96, 10, 20)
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
		s:mesh("hoop.body", function() return W(S.body({ thick = 0.34, deep = 4.4 })) end, WHITE, "Stud")

		-- sole: cream slab with a stitched line, below it red rubber, cut into blocks from the ball to the heel
		local top, line = S.base, S.over({ { 0, 640 }, { 25, 655 }, { 50, 667 }, { 100, 680 }, { 150, 689 }, { 200, 696 }, { 250, 701 }, { 310, 704 }, { 600, 703 }, { 800, 706 }, { 900, 708 }, { 1000, 706 }, { 1050, 702 }, { 1100, 694 }, { 1150, 682 }, { 1190, 672 } })
		local ground = S.over({ { 0, 650 }, { 10, 662 }, { 25, 674 }, { 50, 685 }, { 100, 698 }, { 150, 706 }, { 200, 713 }, { 250, 719 }, { 300, 723 }, { 340, 725 }, { 1030, 725 }, { 1080, 719 }, { 1120, 711 }, { 1150, 704 }, { 1190, 690 } })
		s:mesh("hoop.cream", function() return W(S.slab({ { 0.1, line }, { 0.42, line }, { 0.5, function(x) return line(x) + 0.12 end }, { 0.5, function(x) return top(x) - 0.14 end }, { 0.36, top }, { -0.6, top } })) end, CREAM, "Stud")
		s:mesh("hoop.groove", function()
			local P, N = S.belt(0.49, S.over({ { 0, 616 }, { 50, 635 }, { 100, 647 }, { 175, 657 }, { 250, 663 }, { 325, 667 }, { 400, 667 }, { 475, 662 }, { 550, 653 }, { 600, 645 }, { 650, 642 }, { 750, 638 }, { 850, 641 }, { 900, 644 }, { 975, 642 }, { 1050, 635 }, { 1100, 625 }, { 1150, 615 }, { 1190, 603 } }), 90)
			return W(dashes(P, N, { len = 0.95, gap = 0.22, w = 0.13, h = 0.05 }))
		end, c(136, 116, 82), "Smooth")
		s:mesh("hoop.under", function() return W(S.slab({ { -0.35, function(x) return ground(x) + 0.12 end }, { 0.12, function(x) return ground(x) + 0.12 end }, { 0.12, function(x) return line(x) + 0.05 end }, { -0.6, function(x) return line(x) + 0.05 end } })) end, DARKRED, "Smooth")
		s:mesh("hoop.rubber", function()
			local u0 = S.edge("foot", { 318, 640 }, 1)(0)
			local prof = { { -0.7, ground }, { 0.36, ground }, { 0.46, function(x) return line(x) + 0.03 end }, { -0.7, function(x) return line(x) + 0.03 end } }
			local list = { S.piece(2 - u0, u0, prof, 16) }
			local a, l = S.lenAt(u0), S.round() - 2 * S.lenAt(u0)
			local n = many(42)
			for i = 1, n do table.insert(list, S.piece(S.uAt(a + l * (i - 0.86) / n), S.uAt(a + l * (i - 0.04) / n), prof, 1)) end
			return W(glue(list))
		end, c(150, 36, 40), "Smooth")

		-- red leather: toe frame, front piece, lace frame with its wavy edge, heel
		local eyes = S.edge("rim", { 490, 386 }, { 832, 74 })
		s:mesh("hoop.toe", function()
			local frame = S.line({ { 80, 520, "toe" }, { 100, 528 }, { 125, 535 }, { 150, 540 }, { 175, 543 }, { 225, 545 }, { 275, 547 }, { 303, 549 }, { 315, 556 }, { 326, 568 }, { 340, 575 }, { 353, 572 }, { 361, 561 }, { 362, 546 }, { 357, 530 }, { 345, 512 } })
			return W(S.patch(S.edge("foot", 0, { 432, 638 }), frame, { around = "toe", nu = 52, nv = 5, out = 0.24 }))
		end, RED, "Stud")
		s:mesh("hoop.heel", function()
			local a = S.line({ { 873, 618, "foot" }, { 880, 592 }, { 890, 565 }, { 900, 540 }, { 910, 515 }, { 920, 492 }, { 930, 478 }, { 945, 468 }, { 960, 462 }, { 1000, 450 }, { 1050, 428 }, { 1100, 402 }, { 1145, 378 }, { 1162, 368, "heel" } })
			return W(S.patch(a, S.edge("foot", { 874, 618 }, 1), { around = "heel", nu = 48, nv = 5, out = 0.26 }))
		end, RED, "Stud")
		s:mesh("hoop.front", function()
			local a = S.line({ { 322, 480, "rim" }, { 321, 494 }, { 328, 507 }, { 345, 518 }, { 358, 527 }, { 375, 540 }, { 388, 555 }, { 400, 572 }, { 412, 595 }, { 422, 617 }, { 432, 638, "foot" } })
			local b = S.line({ { 490, 386, "rim" }, { 497, 400 }, { 496, 415 }, { 493, 432 }, { 490, 455 }, { 489, 480 }, { 491, 505 }, { 496, 530 }, { 504, 555 }, { 516, 580 }, { 530, 603 }, { 545, 627, "foot" } })
			return W(S.patch(a, b, { both = true, nu = 20, nv = 7, out = 0.4, deep = 0.45, over = 0.07 }))
		end, RED, "Stud")
		s:mesh("hoop.eyestay", function()
			local b = S.line({ { 488, 450 }, { 510, 444 }, { 530, 437 }, { 555, 427 }, { 575, 413 }, { 600, 396 }, { 625, 378 }, { 650, 364 }, { 675, 354 }, { 700, 351 }, { 720, 349 }, { 740, 344 }, { 757, 333 }, { 768, 318 }, { 772, 300 }, { 772, 270 }, { 773, 250 }, { 777, 215 }, { 784, 180 }, { 793, 150 }, { 803, 125 }, { 815, 102 }, { 832, 74, "rim" } })
			return W(S.patch(eyes, b, { both = true, nu = 36, nv = 4, out = 0.3, deep = 0.45, over = 0.06 }))
		end, RED, "Stud")
		-- ankle: black cloth, white band with two rows of stitches, red strap around the heel
		s:mesh("hoop.ankle", function() return W(S.patch(S.line({ { 762, 318 }, { 800, 336 }, { 850, 356 }, { 900, 372 }, { 950, 382 } }), S.line({ { 762, 225 }, { 800, 245 }, { 850, 270 }, { 900, 300 }, { 955, 345 } }), { both = true, nu = 10, nv = 5, out = 0.07 })) end, INK, "Stud")
		local STRAP = { { 711, 218, "rim" }, { 725, 231 }, { 750, 245 }, { 800, 270 }, { 850, 296 }, { 875, 310 }, { 900, 327 }, { 915, 341 }, { 927, 356 }, { 937, 371 }, { 952, 372 }, { 975, 371 }, { 1000, 367 }, { 1050, 355 }, { 1100, 340 }, { 1135, 324 }, { 1152, 313, "heel" } }
		s:mesh("hoop.band", function()
			local a = S.line({ { 762, 350 }, { 800, 365 }, { 850, 386 }, { 900, 398 }, { 950, 402 }, { 1000, 397 }, { 1050, 385 }, { 1100, 368 }, { 1156, 346, "heel" } })
			local b = S.line({ { 764, 310 }, { 800, 325 }, { 825, 338 }, { 850, 349 }, { 875, 357 }, { 900, 362 }, { 940, 364 }, { 1000, 358 }, { 1050, 346 }, { 1100, 331 }, { 1152, 304, "heel" } })
			return W(S.patch(a, b, { around = "heel", nu = 40, nv = 2, out = 0.16 }))
		end, WHITE, "Smooth")
		local wild = s:check("seams", 0, 1)
		s:mesh(wild == 0 and "hoop.seams" or "hoop.seams.fake", function()
			local list = {}
			for i, q in { { { 774, 325 }, { 800, 336 }, { 830, 350 }, { 868, 363 }, { 900, 371 }, { 950, 377 }, { 985, 375 }, { 1010, 371 }, { 1040, 364 }, { 1075, 355 }, { 1110, 343 }, { 1154, 323, "heel" } }, { { 774, 339 }, { 800, 350 }, { 835, 364 }, { 868, 377 }, { 900, 386 }, { 950, 391 }, { 985, 389 }, { 1025, 380 }, { 1070, 369 }, { 1110, 356 }, { 1155, 336, "heel" } } } do
				local P, N = S.run(S.line(q), 0.16, 60, "heel")
				table.insert(list, dashes(P, N, { len = 0.3, gap = 0.24, w = 0.15, h = 0.07, wob = wild == 1 and function(k, n) local m = min(k, n + 1 - k); return m > 2 and m < 13 and ((m * 7) % 5 - 2) * 0.13 or 0 end or nil }))
			end
			return W(glue(list))
		end, c(112, 98, 84), "Smooth")
		s:mesh("hoop.strap", function()
			local b = S.line({ { 745, 86, "rim" }, { 775, 95 }, { 800, 107 }, { 825, 119 }, { 850, 130 }, { 900, 150 }, { 950, 170 }, { 1000, 188 }, { 1050, 203 }, { 1100, 212 }, { 1141, 217, "heel" } })
			return W(S.patch(S.line(STRAP), b, { around = "heel", nu = 60, nv = 6, out = 0.42, deep = 0.5, over = 0.1 }))
		end, RED, "Stud")
		-- padded black collar
		s:mesh("hoop.collar", function()
			local a = S.line({ { 806, 106 }, { 850, 137 }, { 900, 157 }, { 950, 177 }, { 1000, 195 }, { 1050, 210 }, { 1100, 219 }, { 1140, 224, "heel" } })
			return W(S.patch(a, S.edge("rim", { 832, 74 }, 1), { around = "heel", nu = 40, nv = 6, out = function(_, t) return 0.1 + 0.36 * sqrt(max(0, 1 - (1.7 * t - 0.75) ^ 2)) end, deep = 0.3 }))
		end, s:check("color", INK, c(30, 66, 176)), "Stud")
		s:mesh("hoop.roll", function()
			local u0 = eyes(1)
			local P, R, n = {}, {}, many(40)
			for i = 0, n do local u = lerp(u0, 2 - u0, i / n); P[i + 1] = S.raw(u, 1) + S.inward(u) * 0.36 + V(0, lerp(-0.5, 0.14, min(1, 7 * min(i, n - i) / n)), 0); R[i + 1] = 0.52 * min(1, 0.5 + 5 * min(i, n - i) / n) end
			return W(G.tube(P, R, { n = 10 }))
		end, c(18, 18, 23), "Smooth")
		s:mesh("hoop.lining", function() return W(S.lining(S.edge("rim", { 800, 57 }, 1)(0), { floor = 5.4, front = X(792), inset = 0.42 })) end, c(20, 20, 25), "Smooth")

		-- side mark: a flat black bolt, its tail runs on around the heel
		s:mesh("hoop.bolt", function()
			local a1, b1 = S.line({ { 594, 522 }, { 763, 478 }, { 842, 442 } }, { straight = true }), S.line({ { 564, 436 }, { 838, 394 } }, { straight = true })
			local a2, b2 = S.line({ { 760, 530 }, { 1052, 408 } }, { straight = true }), S.line({ { 763, 478 }, { 842, 442 }, { 1052, 402 } }, { straight = true })
			local tail = S.patch(S.line({ { 902, 471 }, { 940, 470 }, { 960, 468 }, { 1000, 456 }, { 1050, 434 }, { 1100, 408 }, { 1162, 376, "heel" } }), S.line({ { 902, 431 }, { 950, 414 }, { 1000, 398 }, { 1050, 384 }, { 1100, 367 }, { 1156, 344, "heel" } }), { around = "heel", nu = 34, nv = 2, out = 0.12 })
			return W(glue({ S.patch(a1, b1, { both = true, nu = 16, nv = 4, out = 0.24 }), S.patch(a2, b2, { both = true, nu = 16, nv = 3, out = 0.24 }), tail }))
		end, INK, "Paint", { bump = 0.6 })
		-- round badge on the ankle: dark disc, gold ring, gold bolt
		s:mesh("hoop.disc", function() return W(S.decal(G.move(G.lathe({ { 0, 0 }, { 0.6, 0 }, { 1.2, 0 }, { 1.2, 0.1 }, { 0.6, 0.1 }, { 0, 0.1 } }, { n = 26 }), rx(90)), 928, 244, 0.44)) end, c(24, 24, 30), "Smooth")
		s:mesh("hoop.coin", function() return W(S.decal(glue({ G.move(G.lathe({ { 1.14, 0 }, { 1.45, 0 }, { 1.45, 0.17 }, { 1.36, 0.23 }, { 1.23, 0.23 }, { 1.14, 0.17 } }, { n = 26, closed = true }), rx(90)), G.move(G.extrude({ { 0.14, 0.92 }, { -0.56, -0.12 }, { -0.1, -0.12 }, { -0.26, -0.92 }, { 0.56, 0.2 }, { 0.1, 0.2 }, { 0.4, 0.92 } }, 0.14), CF(0, 0, 0.12)) }), 928, 244, 0.44)) end, c(206, 142, 40), "Chrome")

		-- small things: red tab at the back, air holes, lace holes, red stitches
		s:mesh("hoop.tab", function() local function at(py) return S.line({ { 1100, py }, { 1165, py, "heel" } }) end; local a, b = at(364), at(306); return W(S.patch(function(q) local _, v = a(1); return lerp(0.9905, 1, q), v end, function(q) local _, v = b(1); return lerp(0.9905, 1, q), v end, { around = "heel", nu = 6, nv = 3, out = 0.52, deep = 0.4 })) end, RED, "Smooth")
		s:mesh("hoop.tabline", function()
			local list = {}
			for k, py in { 318, 330 } do local _, v = S.line({ { 1100, py }, { 1165, py, "heel" } })(1); local P, N = S.run(function(q) return lerp(0.9912, 1, q), v end, 0.52, 4, "heel"); list[k] = dashes(P, N, { len = 0.24, gap = 0.12, w = 0.11, h = 0.05 }) end
			return W(glue(list))
		end, c(228, 222, 204), "Smooth")
		s:mesh("hoop.air", function()
			local list = {}
			for _, q in { { 113, 519 }, { 146, 525 }, { 182, 527 }, { 219, 526 }, { 260, 525 }, { 302, 526 }, { 134, 516 }, { 168, 516 }, { 200, 516 }, { 231, 513 }, { 262, 512 }, { 296, 514 }, { 164, 511.5 }, { 193, 508 }, { 218, 506.5 }, { 249, 504 }, { 285, 501 } } do local u, v = S.uv(q[1], q[2]); table.insert(list, { u, v }) end
			return W(S.dots(S.both(list), 0.15, 0.03, 0.06, 7))
		end, c(84, 80, 74), "Smooth")
		local holes = { { 761, 134 }, { 740, 188 }, { 655, 327 }, { 572, 378 }, { 487, 420 }, { 402, 455 } }
		s:mesh("hoop.eyelets", function()
			local list = {}
			for i, q in holes do local u, v = S.uv(q[1], q[2]); list[i] = { u, v } end
			return W(S.rings(S.both(list), 0.42, 0.2, 0.4, 0.1))
		end, c(24, 22, 28), "Smooth")
		s:mesh("hoop.stitches", function()
			local list = {}
			local function row(pts, out, around, n) local P, N = S.run(S.line(pts), out, n or 50, around); local m = dashes(P, N, { len = 0.32, gap = 0.2, w = 0.1, h = 0.05 }); table.insert(list, m); if not around then table.insert(list, G.mirrorZ(m)) end end
			row({ { 74, 527, "toe" }, { 100, 537 }, { 125, 544 }, { 150, 549 }, { 175, 552 }, { 225, 554 }, { 275, 556 }, { 300, 558 }, { 312, 566 }, { 325, 578 }, { 340, 585 }, { 357, 581 }, { 370, 565 }, { 370, 547 } }, 0.24, "toe")
			row({ { 884, 612 }, { 892, 592 }, { 902, 565 }, { 912, 540 }, { 922, 516 }, { 933, 497 }, { 943, 485 }, { 965, 475 }, { 1005, 462 }, { 1050, 441 }, { 1100, 415 }, { 1163, 381, "heel" } }, 0.26, "heel")
			row({ { 336, 500 }, { 352, 510 }, { 380, 529 }, { 396, 550 }, { 408, 570 }, { 420, 594 }, { 432, 620 }, { 438, 634 } }, 0.4)
			row({ { 482, 398 }, { 485, 420 }, { 481, 455 }, { 480, 482 }, { 482, 506 }, { 488, 532 }, { 496, 557 }, { 508, 582 }, { 522, 605 }, { 534, 624 } }, 0.4)
			row({ { 500, 437 }, { 530, 427 }, { 555, 417 }, { 575, 402 }, { 600, 385 }, { 625, 367 }, { 650, 353 }, { 675, 343 }, { 720, 338 }, { 745, 329 }, { 760, 308 }, { 763, 270 } }, 0.3)
			row({ { 733, 226 }, { 760, 239 }, { 805, 262 }, { 855, 287 }, { 880, 301 }, { 907, 319 }, { 923, 334 }, { 940, 358 }, { 975, 359 }, { 1000, 355 }, { 1050, 343 }, { 1100, 328 }, { 1151, 300, "heel" } }, 0.42, "heel", 60)
			row({ { 760, 99 }, { 800, 118 }, { 850, 141 }, { 900, 161 }, { 950, 181 }, { 1000, 199 }, { 1050, 214 }, { 1100, 223 }, { 1142, 228, "heel" } }, 0.42, "heel", 60)
			return W(glue(list))
		end, DARKRED, "Smooth")

		-- tongue with the red name tag. It nods a little
		local joint = CF(X(640), Y(330), 0)
		local tongue, tl, back = moving(s, "Tongue", joint, "turn z 2.4 5")
		local TP = {}
		for i, q in { { 336, 482 }, { 380, 453 }, { 435, 421 }, { 505, 372 }, { 578, 316 }, { 630, 264 }, { 662, 212 }, { 686, 162 }, { 711, 118 }, { 740, 80 }, { 773, 46 }, { 806, 22 }, { 838, 13 }, { 862, 24 } } do TP[i] = V(X(q[1]), Y(q[2]), 0) end
		local TN = {}
		for i, p in TP do local t = ((TP[i + 1] or p) - (TP[i - 1] or p)).Unit; TN[i] = V(-t.Y, t.X, 0) end
		tongue("hoop.tongue", function() return W(band(TP, TN, { 1.8, 2.1, 2.3, 2.5, 2.75, 2.95, 3.3, 3.8, 4.3, 4.7, 5, 4.9, 4.4, 3.4 }, { 0.4, 0.55, 0.65, 0.8, 0.9, 0.95, 0.95, 0.95, 0.95, 1, 1.05, 1.1, 1, 0.5 }, { n = 16, sq = 2.7, crown = { 0.2, 0.3, 0.5, 0.75, 0.9, 1, 1, 0.9, 0.7, 0.45, 0.3, 0.25, 0.2, 0.2 } })) end, c(232, 230, 224), "Stud")
		local a, b = TP[10] + TN[10] * 0.5, TP[12] + TN[12] * 0.55
		local mid, dir = a:Lerp(b, 0.5) + TN[11] * 0.2, (b - a).Unit
		local tag = CFrame.fromMatrix(mid + V(0, 0, S.bent(mid).Z), Vector3.zAxis, dir)
		tl:shCF("soft", back * tag, 4.3, 2.2, 0.3, RED, "Smooth")
		tl:text(back * tag * CF(0, 0.52, 0.2), 3, 0.82, "SKY", { color = C.white, stroke = false, pad = 0, font = HEAVY })
		tl:text(back * tag * CF(0, -0.42, 0.2), 4, 0.86, s:check("label", "HOOPSTER", "HOOPSTERR"), { color = C.white, stroke = false, pad = 0, font = HEAVY })

		-- laces: four black bars, two loose ends that swing
		local LACES = { { { 402, 455 }, { 392, 427 }, 0.55 }, { { 487, 420 }, { 474, 392 }, 0.85 }, { { 572, 378 }, { 556, 350 }, 1.05 }, { { 655, 327 }, { 640, 291 }, 1.35 } }
		local bars = s:check("count", 4, 3)
		s:mesh(bars == 4 and "hoop.laces" or "hoop.laces.fake", function()
			local list = {}
			for i = 1, bars do list[i] = S.lace(LACES[i][1], LACES[i][2], { out = 0.5, arch = LACES[i][3], w = 0.95, t = 0.34, up = i == 4 and V(-0.62, 0.78, 0) or nil }) end
			return W(glue(list))
		end, c(22, 22, 27), "Smooth")
		local ends = {}
		for i, z in { 1, -1 } do
			local u, v = S.uv(655, 327)
			local p = S.bent(S.at(z > 0 and u or -u, v, 0.55))
			local fn = moving(s, "LaceEnd" .. i, CF(p), "turn z 6 " .. (z > 0 and "3 sine 0" or "3.4 sine 0.3"))
			fn("hoop.end" .. i, function()
				local P, N = {}, {}
				for k, q in { { 655, 327, 0.5 }, { 645, 340, 0.8 }, { 625, 357, 0.72 }, { 597, 378, 0.58 }, { 572, 404, 0.42 }, { 557, 437, 0.36 }, { 552, 466, 0.4 }, { 553, 492, 0.45 } } do local u1, v1 = S.uv(q[1], q[2]); u1 = z > 0 and u1 or -u1; P[k] = S.bent(S.at(u1, v1, q[3])); N[k] = S.normal(u1, v1); N[k] = V(N[k].X, N[k].Y, N[k].Z) end
				ends[i] = { P[7], P[8], N[8] }
				return band(P, N, { 0.5, 0.56, 0.56, 0.54, 0.5, 0.46, 0.42, 0.34 }, { 0.24, 0.24, 0.24, 0.24, 0.24, 0.24, 0.26, 0.3 }, { n = 8, sq = 3 })
			end, c(22, 22, 27), "Smooth")
			fn("hoop.tip" .. i, function() local q = ends[i]; return G.tube({ q[1]:Lerp(q[2], 0.55), q[2], q[2] + (q[2] - q[1]).Unit * 0.42 }, { 0.2, 0.22, 0.16 }, { n = 8 }) end, c(196, 198, 204), "Chrome")
		end
	end)

	------------------------------------------------------------------------------------------------
	-- YETI 350: ice-blue sock shoe with see-through windows on a thick milky ribbed sole
	Items.add("yeti350", { name = "Yeti 350", family = "Sneakers", level = "Rare", yaw = 28 }, function(s)
		local ICE, BAND, WINDOW, MILK, CREAM = c(184, 209, 224), c(142, 178, 204), c(110, 124, 156), c(224, 218, 188), c(228, 222, 204)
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

		-- the sole: a fat ribbed cushion that swells out at the heel, with a lip that climbs up the toe
		local ground = S.over({ { 2, 590 }, { 50, 592 }, { 100, 600 }, { 200, 608 }, { 300, 610 }, { 800, 610 }, { 900, 602 }, { 1000, 590 }, { 1100, 572 }, { 1150, 556 }, { 1198, 538 } })
		local swell = G.curve({ { 0, 0.4 }, { 0.03, 0.5 }, { 0.06, 0.62 }, { 0.1, 0.75 }, { 0.2, 0.85 }, { 0.3, 0.85 }, { 0.4, 0.72 }, { 0.5, 0.62 }, { 0.6, 0.62 }, { 0.7, 0.72 }, { 0.8, 0.85 }, { 0.9, 1 }, { 0.95, 1.13 }, { 1, 1.26 } })
		local shape = G.curve({ { 0, 0.1 }, { 0.07, 0.6 }, { 0.16, 0.86 }, { 0.26, 0.97 }, { 0.4, 1 }, { 0.5, 0.95 }, { 0.72, 0.77 }, { 0.86, 0.51 }, { 1, 0.2 } })
		local function toe(u) return abs((u + 1) % 2 - 1) end
		local function top(u) local k = clamp((0.07 - toe(u)) / 0.018, 0, 1); return lerp(S.base(S.raw(u, 0).X), Y(441), k * k * (3 - 2 * k)) end
		local RIBS = many(64)
		local function cushion(n, wave) -- wave(u) = how far the ribs stand out there
			local rows = { { -1.7, ground }, { -0.5, ground } }
			for _, t in { 0, 0.07, 0.17, 0.3, 0.45, 0.62, 0.78, 0.91, 1 } do
				local k = min(1, (1 - t) * 5 + 0.15)
				table.insert(rows, { function(_, u) return swell(toe(u)) * shape(t) + k * wave(u) end, function(x, u) return lerp(ground(x), top(u), t) end })
			end
			table.insert(rows, { -0.6, function(_, u) return top(u) - 0.02 end })
			return W(S.slab(rows, n, true))
		end
		local fresh = s:check("color", true, false)
		s:mesh("yeti.sole", function() return cushion(RIBS * 4, function(u) return 0.18 * (abs(sin(pi * RIBS * S.lenAt(u) / S.round())) ^ 0.5 - 0.6) end) end, fresh and MILK or c(206, 166, 94), "Smooth", { crease = 50 })
		s:mesh("yeti.grooves", function() return cushion(many(132, 52), function() return -0.05 end) end, fresh and c(178, 174, 150) or c(150, 112, 56), "Smooth")
		s:mesh("yeti.under", function() -- the windows in the bottom
			local list = { G.move(G.extrude({ { 8.4, 1.2 }, { 1.9, 1.05 }, { 1.7, 0 }, { 7.9, -1.9 }, { 8.4, -1.4 } }, 0.3, { up = true }), CF(0, 0.03, 0)) }
			for i = 0, 8 do for j = -2, 2 do if not ((i == 0 or i == 8) and abs(j) == 2) then
				local x = lerp(-1.6, -10.4, i / 8)
				table.insert(list, G.move(G.cube(0.5, 0.4, 0.86), CF(x, ground(x) + 0.22, j * 1.24 + (i % 2) * 0.12)))
			end end end
			return W(glue(list))
		end, c(150, 184, 204), "Smooth")

		-- everything above the sole breathes a little
		local up = s:limb("Upper", CF(0, 0, 0), "slide y 0.1 4")
		up:mesh("yeti.body", function() return W(S.body({ thick = 0.34, deep = 3.4, n = 112 })) end, ICE, "Stud")
		up:mesh("yeti.edge", function() -- soft line where the cloth meets the sole
			local P = {}
			local n = many(90)
			for i = 1, n do local u = S.uAt(S.round() * (i - 1) / n); local p = S.rim(u, 0.1); P[i] = V(p.X, top(u) + 0.02, p.Z) end
			local Q, N = {}, {}
			for i = 0, 12 do Q[i + 1], N[i + 1] = S.at(1, 0.06 + 0.88 * i / 12, 0.02), S.normal(1, 0.06 + 0.88 * i / 12) end
			return W(glue({ G.tube(P, 0.13, { n = 6, closed = true }), band(Q, N, 0.22, 0.14, { n = 6 }) }))
		end, c(178, 204, 204), "Smooth")
		up:mesh("yeti.piping", function()
			local P = {}
			for _, u in many(2) == 2 and { 0.6, 0.606, 0.612, 0.618, 0.625, 0.632, 0.64, 0.65, 0.66, 0.67, 0.68, 0.69, 0.7, 0.71, 0.72, 0.73, 0.74, 0.75, 0.76, 0.775, 0.79, 0.805, 0.82, 0.835, 0.85, 0.865, 0.88, 0.892, 0.905, 0.915, 0.925, 0.935, 0.945, 0.955, 0.965, 0.975, 0.985 } or { 0.6, 0.612, 0.625, 0.64, 0.66, 0.68, 0.7, 0.72, 0.74, 0.76, 0.79, 0.82, 0.85, 0.88, 0.905, 0.925, 0.945, 0.965, 0.985 } do table.insert(P, S.raw(u, 1) + S.inward(u) * 0.12 + V(0, 0.05, 0)) end
			local n = #P
			table.insert(P, S.raw(1, 1) + S.inward(1) * 0.12 + V(0, 0.05, 0))
			for i = n, 2, -1 do table.insert(P, V(P[i].X, P[i].Y, -P[i].Z)) end
			return W(G.tube(P, 0.33, { n = 9, closed = true }))
		end, CREAM, "Smooth")
		up:mesh("yeti.lining", function() return W(S.lining(TIP + 0.004, { floor = 3.6, inset = 0.36, n = 44, lift = -0.05 })) end, c(186, 186, 176), "Smooth")

		-- the wide band on the outer side with our name and the snowflake
		up:mesh("yeti.band", function()
			local a = S.line({ { 150, 360 }, { 640, 360 } }, { straight = true, step = 30 })
			local b = S.line({ { 190, 277 }, { 628, 277 } }, { straight = true, step = 30 })
			return W(S.patch(a, b, { nu = 44, nv = 5, out = 0.1, deep = 0.2 }))
		end, BAND, "Stud")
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
		for i, list in WIN do
			local l = up:limb("Shine" .. i, nil, "glow 0.68 4 sine " .. (i - 1) * 0.12)
			l:mesh("yeti.window" .. i, function()
				local t = {}
				for _, q in list do local m = S.blob(q, 0.045); table.insert(t, m); table.insert(t, G.mirrorZ(m)) end
				if i == 4 then for _, q in { { { 536, 268 }, { 528, 296 }, { 504, 322 }, { 476, 332 }, { 466, 318 }, { 484, 290 }, { 512, 268 } }, { { 466, 272 }, { 452, 292 }, { 426, 302 }, { 410, 296 }, { 424, 278 }, { 448, 268 } }, { { 578, 300 }, { 574, 320 }, { 552, 336 }, { 530, 332 }, { 526, 314 }, { 548, 300 } }, { { 356, 340 }, { 400, 340 }, { 466, 344 }, { 464, 361 }, { 400, 361 }, { 334, 361 } } } do table.insert(t, G.mirrorZ(S.blob(q, 0.045))) end end
				return W(glue(t))
			end, WINDOW, "Smooth")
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
		end, c(92, 116, 150), "Smooth")

		-- lace holes and round cream laces
		local HOLES = { { 810, 305 }, { 775, 358 }, { 700, 262 }, { 672, 322 }, { 615, 208 }, { 580, 275 }, { 545, 168 }, { 490, 222 } }
		up:mesh("yeti.holes", function()
			local list = {}
			for i, q in HOLES do local u, v = S.uv(q[1], q[2]); list[i] = { u, v } end
			return W(S.rings(S.both(list), 0.5, 0.17, 0.02, 0.1, 14))
		end, c(150, 196, 200), "Smooth")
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
				table.insert(P, p + V(0, 0.62, 0) + w * 0.1); table.insert(P, p + V(0.15, 0.5, 0) + w * 0.6); table.insert(P, p + V(0.25, -0.2, 0) + w * 0.95); table.insert(P, p + V(0.3, -1.2, 0) + w * 1.05)
				local m = G.tube(P, r, { n = 8 })
				table.insert(list, z == 1 and m or G.mirrorZ(m))
			end
			return W(glue(list))
		end, c(232, 228, 214), "Smooth")

		-- pull loop at the heel with its two stitched patches
		up:mesh("yeti.patch", function() local m = S.decal(G.extrude({ { 0.07, 1.08 }, { -0.95, 0.63 }, { -0.05, -1.17 }, { 0.9, -0.5 } }, 0.12), 155, 283, 0.12); return W(glue({ m, G.mirrorZ(m) })) end, c(116, 122, 148), "Smooth")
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
		loop("yeti.loop", function() return W(band(LP, LN, 2.05, 0.16, { n = 8, sq = 6 })) end, c(154, 158, 182), "Smooth")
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
end
