--[[ REAL OR FAKE - the teddies. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	All of them sit, soles towards the viewer, about 19 units tall. They share one bear function, each bear has its own table of proportions.

	TOOLS IN THIS FILE
		soft(rows, o)      a stuffed shape from cross sections, with points on its surface to lay seams, patches and faces on it
		sewn, run, patch   a thread or a panel that follows such a surface
		word("NAME", ...)  letters sewn from thread
		bear(s, p)         body, head, ears, arms, legs and soles from a table of proportions ]]
return function(Items)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad, floor, clamp, pi = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.floor, math.clamp, math.pi
	local Shapes = require(script.Parent.Shapes)
	local EYE = c(22, 13, 10) -- glass shows the blue sky, so black needs a little brown

	------------------------------------------------------------------------------------------------ tools
	local function lerp(a, b, k) return a + (b - a) * k end
	local function pow(v, e) return math.sign(v) * abs(v) ^ e end
	local function fine() return #G.circle(1, 40) / 40 end -- 1, or less while Bake.luau draws the light copy for the shelf
	local function mirror(m) return G.scale(m, -1, 1, 1) end
	local function twin(m) return G.join(m, mirror(m)) end -- the same on the left and on the right
	local function all(list) return G.join(table.unpack(list)) end
	local function warp(m, fn) local r = { v = {}, f = m.f }; for i, p in m.v do r.v[i] = fn(p) end; return r end
	--[[ paints a finished shape: fn(point, normal) = brightness 0..1 or a Color3 that the color of the part is multiplied with. 1 = the color as it is.
		Every triangle gets its own tone, so fur looks thick, joints look deep and worn places fade out softly. The light shelf copy leaves the paint away ]]
	local DEEP = Color3.new(0.5, 0.41, 0.38) -- the tone of the darkest shadow
	local function paint(m, fn, crease)
		local v, f, corner = Shapes.prepare(m, crease or 75)
		local sum, tone, color = {}, {}, {}
		for i = 1, #v do sum[i] = Vector3.zero end
		for i, t in f do for k = 1, 3 do sum[t[k]] += corner[i][k] end end
		for i, p in v do
			local q = fn(p, sum[i].Magnitude > 1e-6 and sum[i].Unit or Vector3.yAxis)
			tone[i] = typeof(q) == "Color3" and q or DEEP:Lerp(Color3.new(1, 1, 1), clamp(q, 0, 1))
		end
		local i = 1
		while i <= #f do
			local t, u = f[i], f[i + 1]
			local list = { tone[t[1]], tone[t[2]], tone[t[3]] }
			local pair = 0
			if u then for _, k in u do if k == t[1] or k == t[2] or k == t[3] then pair += 1 end end end
			if pair == 2 then for _, k in u do if k ~= t[1] and k ~= t[2] and k ~= t[3] then table.insert(list, tone[k]) end end end -- the next triangle belongs to the same field
			local r, g, b = 0, 0, 0
			for _, q in list do r += q.R; g += q.G; b += q.B end
			local function step(x) return clamp(floor(x / #list * 48 + 0.5) / 48, 0, 1) end -- few different tones are enough
			color[i] = Color3.new(step(r), step(g), step(b))
			if pair == 2 then color[i + 1] = color[i]; i += 1 end
			i += 1
		end
		return { v = v, f = f, n = corner, c = color, raw = true }
	end
	local function smooth(a, b, d, e, k) return 0.5 * (2 * b + (d - a) * k + (2 * a - 5 * b + 4 * d - e) * k * k + (3 * b - a - 3 * d + e) * k * k * k) end
	local function through(pts, n) -- points (Vector3) on a smooth line through pts, n for each stretch
		local t = {}
		for i = 1, #pts - 1 do
			local b, d = pts[i], pts[i + 1]
			local a, e = pts[i - 1] or b * 2 - d, pts[i + 2] or d * 2 - b
			for k = 0, n - 1 do table.insert(t, smooth(a, b, d, e, k / n)) end
		end
		table.insert(t, pts[#pts])
		return t
	end
	local function cord(pts, r, o) -- a thread with round ends
		o = o or {}
		local n, list, rr = #pts, {}, {}
		local d1, d2 = (pts[1] - pts[2]).Unit, (pts[n] - pts[n - 1]).Unit
		table.insert(list, pts[1] + d1 * r * 0.8); table.insert(rr, r * 0.35)
		for i, p in pts do table.insert(list, p); table.insert(rr, r) end
		table.insert(list, pts[n] + d2 * r * 0.8); table.insert(rr, r * 0.35)
		return G.tube(list, rr, { n = o.n or 6, flat = o.flat })
	end

	--[[ A STUFFED SHAPE from cross sections, smooth between them. rows = { { along, w, f, b, x, m, sq, tip }, ... } from the low to the high end
			standing (normal): along = height, w = half width, f = depth to the front, b = depth to the back, x and m = where its middle is (x and z)
			o.lying: along = z, w = half width, f = height above the middle, b = below, x and m = where its middle is (x and y)
			sq = 2 oval, 3 soft box. tip = 0.2: wider by 20 % in front (lying: at the top) and narrower at the back
			A first or last row with w = 0 closes the shape round, otherwise it ends flat
			o.push(x, y) = the front bulges out by this much, only for standing shapes. o.flip = true: mirror image. o.puff = 0.3: this much thicker all around
		Gives back a surface with
			.at(t, a)   point at row t (1 = first row, 1.5 = between the first two), a = angle, 0 = front (lying: up), 90 = right
			.front(x, y)  .back(x, y)   the point there, as seen from the front or from behind
			.mesh(o)    the closed shape. o.n = points around, o.k = points between two rows, o.from, o.to = only this part of the circle ]]
	local function soft(rows, o)
		o = o or {}
		local n, list, lying, puff = #rows, {}, o.lying, o.puff or 0
		local dir = o.flip and -1 or 1
		for i, r in rows do
			local pole = r[2] < 1e-3
			local near = pole and (i == 1 and rows[2] or rows[n - 1]) or r -- the end of a round shape takes its middle from the next row
			local q = pole and 0 or puff
			list[i] = { r[1] + (i == 1 and -puff or i == n and puff or 0), r[2] + q, (r[3] or r[2]) + q, (r[4] or r[3] or r[2]) + q, dir * (r[5] or near[5] or 0), r[6] or near[6] or 0, r[7] or near[7] or o.sq or 2, r[8] or near[8] or 0 }
		end
		local function beyond(a, b)
			if a[2] < 1e-3 then return { b[1], -b[2], -b[3], -b[4], 2 * a[5] - b[5], 2 * a[6] - b[6], b[7], b[8] } end
			local g = {}
			for k = 1, 8 do g[k] = 2 * a[k] - b[k] end
			return g
		end
		list[0], list[n + 1] = beyond(list[1], list[2]), beyond(list[n], list[n - 1])
		local function row(t)
			t = clamp(t, 1, n)
			local i = min(floor(t), n - 1)
			local k, r = t - i, {}
			local a, b, d, e = list[i - 1], list[i], list[i + 1], list[i + 2]
			for j = 1, 8 do r[j] = smooth(a[j], b[j], d[j], e[j], k) end
			r[2], r[3], r[4] = max(r[2], 1e-4), max(r[3], 1e-4), max(r[4], 1e-4)
			return r
		end
		local S = { n = n, row = row, lying = lying }
		local function point(r, a)
			local e = 2 / r[7]
			local u, v = pow(sin(rad(a)), e), pow(cos(rad(a)), e)
			local x, q = r[5] + r[2] * u * (1 + r[8] * v), r[6] + (v >= 0 and r[3] or r[4]) * v
			if lying then return V(x, q, r[1]) end
			if o.push and v > 0 then q += o.push(x, r[1]) * min(1, v * 2.5) end
			return V(x, r[1], q)
		end
		function S.at(t, a) return point(row(t), a) end
		function S.find(along) -- which row is at this height?
			local lo, hi = 1, n
			for _ = 1, 24 do local m = (lo + hi) / 2; if row(m)[1] < along then lo = m else hi = m end end
			return (lo + hi) / 2
		end
		local s0, s1 = list[1][1], list[n][1]
		local m0, m1 = s0 + (s1 - s0) * 0.2, s1 - (s1 - s0) * 0.2
		function S.mid(p) -- a point deep inside, so a panel knows where outside is
			local s = clamp(lying and p.Z or p.Y, m0, m1)
			local r = row(S.find(s))
			return lying and V(r[5], r[6], s) or V(r[5], s, r[6])
		end
		local function standing(x, y, back)
			local r = row(S.find(y))
			local a
			if r[8] == 0 then
				a = math.deg(math.asin(clamp(pow(clamp((x - r[5]) / r[2], -1, 1), r[7] / 2), -1, 1)))
				a = back and 180 - a or a
			else
				local lo, hi = back and 180 or 0, 90 * (x >= r[5] and 1 or -1)
				if back and hi < 0 then lo = -180 end
				for _ = 1, 24 do local m = (lo + hi) / 2; if abs(point(r, m).X - r[5]) < abs(x - r[5]) then lo = m else hi = m end end
				a = (lo + hi) / 2
			end
			return point(r, a)
		end
		local function walk(x, y, back) -- lying: from the end inwards until the point is inside
			local function inside(t)
				local r = row(t)
				local v = (y - r[6]) / (y >= r[6] and r[3] or r[4])
				return (abs(x - r[5]) / r[2] / (1 + r[8] * clamp(v, -1, 1))) ^ r[7] + abs(v) ^ r[7] <= 1
			end
			local a, step = back and 1 or n, back and 0.12 or -0.12
			local b = a
			for _ = 1, floor((n - 1) / 0.12) do b += step; if inside(b) then break end; a = b end
			for _ = 1, 20 do local m = (a + b) / 2; if inside(m) then b = m else a = m end end
			return V(x, y, row(b)[1])
		end
		function S.front(x, y) return (lying and walk or standing)(x, y) end
		function S.back(x, y) return (lying and walk or standing)(x, y, true) end
		local lut
		function S.near(p) -- about how far is this point outside? below 0 = inside
			if not lut then lut = {}; for i = 0, 60 do lut[i] = S.find(s0 + (s1 - s0) * i / 60) end end
			local s = lying and p.Z or p.Y
			local k = clamp((s - s0) / (s1 - s0), 0, 1) * 60
			local i = min(floor(k), 59)
			local r = row(lerp(lut[i], lut[i + 1], k - i))
			local y = (lying and p.Y or p.Z) - r[6]
			local v = y / (y >= 0 and r[3] or r[4])
			local u = (p.X - r[5]) / r[2] / (1 + r[8] * clamp(v, -1, 1))
			return ((abs(u) ^ r[7] + abs(v) ^ r[7]) ^ (1 / r[7]) - 1) * min(r[2], r[3], r[4]) + max(s0 - s, s - s1, 0)
		end
		function S.mesh(q)
			q = q or {}
			local k = fine()
			local around, steps = max(10, floor((q.n or 32) * k + 0.5)), max(2, floor((q.k or 4) * k + 0.5))
			local cut, list2 = q.from ~= nil, {}
			local first, last = q.r0 or 1, q.r1 or n
			local total = floor((last - first) * steps + 0.5)
			for i = 0, total do
				local r, ring = row(lerp(first, last, i / total)), {}
				if cut then
					for j = 0, around do ring[j + 1] = point(r, lerp(q.from, q.to, j / around)) end
					table.insert(ring, lying and V(r[5], r[6], r[1]) or V(r[5], r[1], r[6]))
				else for j = 1, around do ring[j] = point(r, 360 * (j - 1) / around) end end
				list2[i + 1] = ring
			end
			return G.loft(list2)
		end
		return S
	end
	-- where a surface looks at (x, y). on = S.front or S.back
	local function facing(S, on, x, y)
		local e = 0.02
		local p = on(x, y)
		local q = (on(x + e, y) - on(x - e, y)):Cross(on(x, y + e) - on(x, y - e))
		q = q.Magnitude > 1e-9 and q.Unit or Vector3.zAxis
		if q:Dot(p - S.mid(p)) < 0 then q = -q end
		return p, q
	end
	local function place(S, on, x, y, lift, turn) -- a place on the surface: z axis = away from it, y axis = up as far as possible
		local p, q = facing(S, on, x, y)
		local r = Vector3.yAxis:Cross(q)
		r = r.Magnitude > 1e-4 and r.Unit or Vector3.xAxis
		return CFrame.fromMatrix(p + q * (lift or 0), r, q:Cross(r), q) * rz(turn or 0)
	end
	local function sewn(S, on, pts, r, o) -- a thread that lies on a surface, pts = { { x, y }, ... }. o.step = points for each stretch, o.lift
		o = o or {}
		local flat = {}
		for i, p in pts do flat[i] = V(p[1], p[2], 0) end
		local list = {}
		for i, p in through(flat, o.step or 4) do local q, up = facing(S, on, p.X, p.Y); list[i] = q + up * (o.lift or r * 0.35) end
		return cord(list, r, o)
	end
	local function run(S, t0, t1, a0, a1, r, n, o) -- a seam that runs over the surface from row t0 to t1, at the angle a0 to a1
		local list = {}
		for i = 0, n do
			local t, a = lerp(t0, t1, i / n), lerp(a0, a1, i / n)
			local p = S.at(t, a)
			local q = (S.at(min(t + 0.02, S.n), a) - S.at(max(t - 0.02, 1), a)):Cross(S.at(t, a + 1) - S.at(t, a - 1))
			q = q.Magnitude > 1e-9 and q.Unit or Vector3.zero
			if q:Dot(p - S.mid(p)) < 0 then q = -q end
			list[i + 1] = p + q * (o and o.lift or r * 0.3)
		end
		return cord(list, r, o)
	end
	local function patch(S, on, x, y, w, h, o) -- an oval panel on a surface. w, h = half width and height, o.turn in degrees, o.sq = true: with corners, o.edge(angle) = uneven edge
		o = o or {}
		local t = rad(o.turn or 0)
		return G.skin(function(p, q)
			local u, v = 2 * p - 1, 2 * q - 1
			if not o.sq then u, v = u * sqrt(1 - v * v / 2), v * sqrt(1 - u * u / 2) end
			if o.edge then local k = 1 + o.edge(math.atan2(u, v)) * sqrt(u * u + v * v); u, v = u * k, v * k end
			u, v = u * w, v * h
			return on(x + u * cos(t) - v * sin(t), y + u * sin(t) + v * cos(t))
		end, { nu = o.nu or 10, nv = o.nv or 10, out = o.out or 0.07, deep = o.deep or 0.12, mid = S.mid })
	end
	local function cover(S, t0, t1, a0, a1, o) -- a layer on the surface from row t0 to t1 and angle a0 to a1. t0, t1 may be functions of the angle
		o = o or {}
		return G.skin(function(p, q)
			local a = lerp(a0, a1, p)
			return S.at(lerp(type(t0) == "function" and t0(a) or t0, type(t1) == "function" and t1(a) or t1, q), a)
		end, { nu = o.nu or 24, nv = o.nv or 8, out = o.out or 0.07, deep = o.deep or 0.15, mid = S.mid })
	end

	-- letters sewn from thread. Every letter is drawn in a box 1 high: straight = separate stitches, curve = one bent thread
	local ABC = {
		A = { 0.72, { { 0, 0 }, { 0.36, 1 } }, { { 0.36, 1 }, { 0.72, 0 } }, { { 0.13, 0.34 }, { 0.59, 0.34 } } },
		B = { 0.6, { { 0, 0 }, { 0, 1 } }, { curve = true, { 0, 1 }, { 0.34, 1 }, { 0.54, 0.88 }, { 0.54, 0.66 }, { 0.34, 0.54 }, { 0, 0.54 } }, { curve = true, { 0.3, 0.54 }, { 0.52, 0.47 }, { 0.6, 0.28 }, { 0.52, 0.08 }, { 0.32, 0 }, { 0, 0 } } },
		C = { 0.68, { curve = true, { 0.68, 0.8 }, { 0.52, 0.96 }, { 0.3, 0.98 }, { 0.08, 0.8 }, { 0, 0.5 }, { 0.08, 0.2 }, { 0.3, 0.02 }, { 0.52, 0.04 }, { 0.68, 0.2 } } },
		D = { 0.66, { { 0, 0 }, { 0, 1 } }, { curve = true, { 0, 1 }, { 0.3, 1 }, { 0.56, 0.84 }, { 0.66, 0.5 }, { 0.56, 0.16 }, { 0.3, 0 }, { 0, 0 } } },
		E = { 0.52, { { 0, 0 }, { 0, 1 } }, { { 0, 1 }, { 0.52, 1 } }, { { 0, 0.52 }, { 0.42, 0.52 } }, { { 0, 0 }, { 0.52, 0 } } },
		F = { 0.5, { { 0, 0 }, { 0, 1 } }, { { 0, 1 }, { 0.5, 1 } }, { { 0, 0.52 }, { 0.4, 0.52 } } },
		H = { 0.62, { { 0, 0 }, { 0, 1 } }, { { 0.62, 0 }, { 0.62, 1 } }, { { 0, 0.52 }, { 0.62, 0.52 } } },
		I = { 0.02, { { 0.01, 0 }, { 0.01, 1 } } },
		L = { 0.5, { { 0, 0 }, { 0, 1 } }, { { 0, 0 }, { 0.5, 0 } } },
		M = { 0.82, { { 0, 0 }, { 0, 1 } }, { { 0, 1 }, { 0.41, 0.36 } }, { { 0.41, 0.36 }, { 0.82, 1 } }, { { 0.82, 1 }, { 0.82, 0 } } },
		N = { 0.64, { { 0, 0 }, { 0, 1 } }, { { 0, 1 }, { 0.64, 0 } }, { { 0.64, 0 }, { 0.64, 1 } } },
		O = { 0.76, { curve = true, { 0.38, 1 }, { 0.1, 0.84 }, { 0, 0.5 }, { 0.1, 0.16 }, { 0.38, 0 }, { 0.66, 0.16 }, { 0.76, 0.5 }, { 0.66, 0.84 }, { 0.38, 1 } } },
		P = { 0.58, { { 0, 0 }, { 0, 1 } }, { curve = true, { 0, 1 }, { 0.36, 1 }, { 0.58, 0.87 }, { 0.58, 0.61 }, { 0.36, 0.48 }, { 0, 0.48 } } },
		R = { 0.6, { { 0, 0 }, { 0, 1 } }, { curve = true, { 0, 1 }, { 0.36, 1 }, { 0.57, 0.87 }, { 0.57, 0.62 }, { 0.36, 0.49 }, { 0, 0.49 } }, { { 0.3, 0.49 }, { 0.6, 0 } } },
		S = { 0.58, { curve = true, { 0.56, 0.83 }, { 0.42, 0.98 }, { 0.17, 0.98 }, { 0.02, 0.8 }, { 0.12, 0.6 }, { 0.44, 0.44 }, { 0.58, 0.24 }, { 0.44, 0.02 }, { 0.15, 0.02 }, { 0, 0.18 } } },
		T = { 0.64, { { 0, 1 }, { 0.64, 1 } }, { { 0.32, 1 }, { 0.32, 0 } } },
		U = { 0.64, { curve = true, { 0, 1 }, { 0, 0.6 }, { 0.02, 0.26 }, { 0.14, 0.06 }, { 0.32, 0 }, { 0.5, 0.06 }, { 0.62, 0.26 }, { 0.64, 0.6 }, { 0.64, 1 } } },
		Y = { 0.68, { { 0, 1 }, { 0.34, 0.5 } }, { { 0.68, 1 }, { 0.34, 0.5 } }, { { 0.34, 0.5 }, { 0.34, 0 } } },
		["-"] = { 0.34, { { 0, 0.48 }, { 0.34, 0.48 } } },
		[" "] = { 0.3 },
	}
	local function word(str, w, h, r, o) -- w = width of the whole word, h = height of the letters, r = half thickness of the thread. Middle = 0, 0, 0
		o = o or {}
		local gap, total, list = o.gap or 0.26, 0, {}
		for i = 1, #str do total += ABC[string.sub(str, i, i)][1] + (i > 1 and gap or 0) end
		local x, kx, ky = 0, (w - 2 * r) / total, h - 2 * r
		for i = 1, #str do
			local L = ABC[string.sub(str, i, i)]
			for k = 2, #L do
				local pts = {}
				for j, p in ipairs(L[k]) do pts[j] = V((x + p[1] - total / 2) * kx, (p[2] - 0.5) * ky, 0) end
				table.insert(list, cord(L[k].curve and through(pts, o.step or 3) or pts, r, { n = o.n or 5, flat = o.flat }))
			end
			x += L[1] + gap
		end
		return all(list)
	end

	-- outline of a sole: wide at the toes, narrow at the heel. w, h = half width and height
	local function sole(w, h, k, n) local t = {}; n = max(14, floor((n or 36) * fine() + 0.5)); for i = 1, n do local a = 2 * pi * (i - 1) / n; t[i] = { sin(a) * w * (1 + (k or 0) * cos(a)), cos(a) * h } end; return t end
	local function ringOf(outline, z, r, n) local pts = {}; for i, p in outline do pts[i] = V(p[1], p[2], z) end; return G.tube(pts, r, { n = n or 5, closed = true }) end

	--[[ ONE BEAR FOR ALL FOUR. p = {
		id      first part of the shape names        fur = color, or { body =, head =, ears =, armL =, armR =, legL =, legR = }
		body    rows of soft, from the seat to the neck. breath = movement of everything above the legs
		head    { at = neck joint, rows =, lying =, push =, idle = }
		ear     { x, y, z = middle of the right ear, w, h, d = size, out, roll, lean = degrees, cup = how hollow, inner = color }
		arm     { at = right shoulder, rows =, L =, R = turn of the arm, idleL =, idleR = }       rows hang down from the shoulder (y = 0), x = outwards
		leg     { at = right hip, rows =, L =, R = turn of the leg, up = { L =, R = }, roll = { L =, R = } }      rows run towards the viewer (z), y = 0 is the hip. roll = degrees the foot falls to the side
		}
		Gives back { body =, head =, armL =, armR =, legL =, legR = } as builders, { Body =, Head =, ArmL = ... } as surfaces and
			.shadow(key)   function for paint: dark where another part of the bear or the floor is close. Points in the space of the builder key
			.on(key, m)   a shape that was drawn on the surface of an arm or a leg, moved to the place in the space of its builder ]]
	local SOFT = { crease = 75 }
	local function bear(s, p)
		local B, id, parts = {}, p.id, {}
		local function fur(k) return typeof(p.fur) == "Color3" and p.fur or p.fur[k] or p.fur.body end
		local function add(k, builder, surface, frame, turn) B[k], B[string.upper(string.sub(k, 1, 1)) .. string.sub(k, 2)] = builder, surface; parts[k] = { S = surface, frame = frame, turn = turn or CF(), back = (frame * (turn or CF())):Inverse() } end
		function B.shadow(key, strong)
			local me = parts[key]
			return function(q, n)
				q, n = me.frame * q, me.frame:VectorToWorldSpace(n)
				local dark = 0
				for _, h in { 0.35, 0.9, 1.7 } do
					local w = q + n * h
					local free = w.Y
					for k, o in parts do if k ~= key and not (o.off) then free = min(free, o.S.near(o.back * w)) end end
					dark += clamp((h - free) / h, 0, 1.2) / 3
				end
				return 1 - dark * (strong or 0.75)
			end
		end
		function B.on(key, m) return G.move(m, parts[key].turn) end
		local function show(key, name, n, col, frame) if not (p.hide and p.hide[key]) then B[key]:mesh(id .. name, function() return paint(G.move(parts[key].S.mesh({ n = n }), parts[key].turn), B.shadow(key)) end, col, "Stud") end end

		add("body", p.breath and s:limb("Body", CF(), p.breath) or s, soft(p.body, { push = p.push }), CF())
		for _, k in { "L", "R" } do
			local d = k == "L" and -1 or 1
			local at = CF(p.leg.at * V(d, 1, 1) + V(0, p.leg.up and p.leg.up[k] or 0, 0)) * p.leg[k]
			add("leg" .. k, s:turn(at), soft(p.leg.rows, { lying = true, flip = d < 0 }), at, rz(p.leg.roll and p.leg.roll[k] or 0))
			at = CF(p.arm.at * V(d, 1, 1)) -- the turn goes into the shape, so the studs stay upright
			local idle = p.arm["idle" .. k]
			add("arm" .. k, idle and B.body:limb("Arm" .. k, at, idle) or B.body:turn(at), soft(p.arm.rows, { flip = d < 0 }), at, p.arm[k])
		end
		add("head", B.body:limb("Head", p.head.at, p.head.idle), soft(p.head.rows, { lying = p.head.lying, push = p.head.push }), p.head.at)
		show("body", ".body", 36, fur("body")); show("head", ".head", 36, fur("head"))
		for _, k in { "L", "R" } do show("leg" .. k, ".leg" .. k, 26, fur("leg" .. k)); show("arm" .. k, ".arm" .. k, 24, fur("arm" .. k)) end
		local e = p.ear -- hollow like a small bowl, bent a little around the head
		B.earAt = CF(e.x, e.y, e.z) * ry(e.out or 0) * rz(-(e.roll or 0)) * rx(e.lean or 0)
		function B.dish(profile, n) return G.move(warp(G.move(G.lathe(profile, { n = n or 26 }), rx(90)), function(q) local x, y = q.X * e.w / 2, q.Y * e.h / 2; return V(x, y, q.Z - (e.cup or 0.1) * x * x) end), B.earAt) end
		local d = e.d
		local rim = B.shadow("head")
		B.head:mesh(id .. ".ears", function() return paint(twin(B.dish({ { 0, -0.5 * d }, { 0.5, -0.47 * d }, { 0.8, -0.34 * d }, { 0.95, -0.12 * d }, { 1, 0.1 * d }, { 0.97, 0.3 * d }, { 0.88, 0.44 * d }, { 0.78, 0.46 * d }, { 0.7, 0.36 * d }, { 0.6, 0.1 * d }, { 0, 0 } })), function(q) return clamp(0.72 + B.Head.near(q) * 0.5, 0.6, 1) end) end, fur("ears"), "Stud")
		B.head:mesh(id .. ".earsin", function() return paint(twin(B.dish({ { 0, -0.3 * d }, { 0.69, -0.1 * d }, { 0.71, 0.22 * d }, { 0.5, 0.12 * d }, { 0, 0.08 * d } }, 22)), function(q) return clamp(0.45 + B.Head.near(q) * 0.55, 0.4, 1) end) end, e.inner, e.mat or "Smooth", { bump = 0.5 })
		return B
	end
	-- round glass eyes with a small light in them, left and right of the middle
	local function eyes(H, S, id, x, y, d, col, o)
		o = o or {}
		local lift = o.lift or d * 0.1
		for _, k in { -1, 1 } do local at = place(S, S.front, k * x, y, lift).Position; H:ball(at.X, at.Y, at.Z, d, col, "Gloss", { reflect = 0.02 }) end
		H:mesh(id .. ".glint", function()
			local list = {}
			for _, k in { -1, 1 } do
				local at = CF(place(S, S.front, k * x, y, lift).Position)
				table.insert(list, G.move(G.scale(G.super(2, 2, { n = 8 }), d * 0.32, d * 0.32, d * 0.2), at * CF(-d * 0.17, d * 0.21, d * 0.4)))
				table.insert(list, G.move(G.scale(G.super(2, 2, { n = 7 }), d * 0.14, d * 0.14, d * 0.1), at * CF(d * 0.18, -d * 0.18, d * 0.42)))
			end
			return all(list)
		end, c(244, 244, 240), "Smooth")
	end
	-- a nose stitched from wool: threads side by side. top(x), low(x) = where the thread at x begins and ends
	local function woolnose(H, S, id, w, n, r, top, low, wool, under)
		H:mesh(id .. ".nosebase", function() return G.skin(function(p, q) local x = lerp(-w, w, p) * 0.98; return S.front(x, lerp(low(x), top(x), q)) end, { nu = 10, nv = 6, out = r * 0.7, deep = 0.12, mid = S.mid }) end, under, "Smooth", SOFT)
		H:mesh(id .. ".nose", function()
			local list = {}
			for i = 1, n do
				local x = lerp(-w, w, (i - 1) / (n - 1))
				local pts = {}
				for j = 0, 4 do local p, q = facing(S, S.front, x, lerp(low(x), top(x), j / 4)); pts[j + 1] = p + q * r * 0.9 end
				table.insert(list, cord(pts, r, { n = 5 }))
			end
			return all(list)
		end, wool, "Smooth", SOFT)
	end

	------------------------------------------------------------------------------------------------
	-- THEODORE 1902: slim old teddy with very long arms, long snout and a hump, golden worn mohair, felt soles, red silk bow
	Items.add("theodore1902", { name = "Theodore 1902", family = "Teddies", level = "Common", yaw = 14 }, function(base)
		local s = base:turn(CF(0, 0, -1.8))
		local FUR, WORN, SHADE, FELT, WOOL = c(186, 146, 96), c(214, 182, 134), c(122, 86, 50), c(206, 170, 118), c(40, 31, 31)
		local FADE = Color3.new(FUR.R / WORN.R, FUR.G / WORN.G, FUR.B / WORN.B) -- turns the worn color back into fur
		local WHITE = Color3.new(1, 1, 1)
		local B = bear(s, {
			id = "theodore", fur = FUR, breath = "slide y 0.14 4.6 up",
			body = { { 0, 0 }, { 0.45, 2.4, 1.9, 1.8 }, { 2.1, 3.45, 2.85, 2.5 }, { 4.5, 3.75, 3.2, 2.5 }, { 6.9, 3.55, 2.9, 2.3 }, { 9, 3.15, 2.35, 2.75 }, { 10.7, 2.7, 1.9, 3.3 }, { 12, 1.9, 1.4, 2.2 }, { 12.7, 0 } },
			head = { at = CF(0, 12, 0.2) * rx(2) * rz(-3), lying = true, idle = "turn y 8 6; turn z 2.5 6 sine 0.2", rows = {
				{ -3.1, 0, 0, 0, 0, 3.2 }, { -2.65, 1.9, 1.7, 1.7, 0, 3.2 }, { -1.3, 3.05, 2.75, 2.7, 0, 3.1, 2.3, 0.1 }, { 0.3, 3.55, 3.05, 3, 0, 3, 2.4, 0.17 }, { 1.6, 3.3, 2.8, 2.75, 0, 2.85, 2.3, 0.17 },
				{ 2.7, 2.7, 2.2, 2.3, 0, 2.55, 2.2, 0.1 }, { 3.6, 2.1, 1.65, 1.8, 0, 2.2 }, { 4.4, 1.7, 1.35, 1.45, 0, 2.02 }, { 5.05, 1.25, 1.02, 1.1, 0, 1.97 }, { 5.45, 0, 0, 0, 0, 1.97 } } },
			ear = { x = 3, y = 5.6, z = -0.1, w = 2.6, h = 2.75, d = 0.95, out = 24, roll = 34, lean = -6, cup = 0.12, inner = c(150, 110, 66) },
			arm = { at = V(3.3, 11, 0.1), L = rx(-24) * rz(-1.5), R = rx(-24) * rz(1.5), idleR = "turn x -6 7 hold", rows = {
				{ -11.9, 0, 0, 0, -0.6, 1.1 }, { -11.4, 0.85, 0.65, 0.65, -0.6, 1 }, { -10.1, 1.2, 0.95, 0.95, -0.4, 0.55 }, { -8.3, 1.2, 1.1, 1.1, 0.15, 0 }, { -6, 1.5, 1.4, 1.4, 0.7, -0.25 }, { -3.5, 1.65, 1.55, 1.55, 0.75, -0.25 }, { -1.2, 1.5, 1.5, 1.5, 0.3, 0 }, { 0.5, 1.05, 1.15, 1.15, 0, 0 }, { 1.25, 0 } } },
			leg = { at = V(2.5, 1.66, 0.6), L = ry(-25), R = ry(28), roll = { R = -55 }, up = { R = 0.02 }, rows = {
				{ -1.3, 0, 0, 0, 0, 0.2 }, { -0.7, 1.25, 1.3, 1.3, 0, 0.1 }, { 1, 1.65, 1.75, 1.65, 0, 0 }, { 3, 1.5, 1.55, 1.5, 0, -0.1 }, { 4.8, 1.2, 1.2, 1.2, 0, -0.35 }, { 6.2, 1.3, 1.9, 1.35, 0, -0.2 }, { 7.2, 1.55, 3.05, 1.6, 0, 0 }, { 7.8, 1.6, 3.3, 1.65, 0, 0 }, { 8.05, 1.48, 3.12, 1.5, 0, 0 } } },
		})
		local body, BS, H, HS = B.body, B.Body, B.head, B.Head
		-- short worn mohair on the snout and the belly, it fades into the fur
		H:mesh("theodore.muzzle", function() return paint(cover(HS, 6.5, 9.98, 0, 360, { nu = 30, nv = 10, out = 0.05 }), function(q) return FADE:Lerp(WHITE, clamp((q.Z - 3.15 - 0.25 * cos(q.X * 2.2)) / 0.9, 0, 1)) end) end, WORN, "Smooth")
		local dim = B.shadow("body")
		body:mesh("theodore.worn", function() return paint(patch(BS, BS.front, 0, 6.35, 2.5, 4.6, { nu = 18, nv = 24, out = 0.04 }), function(q, n)
			local r = sqrt((q.X / 2.5) ^ 2 + ((q.Y - 6.35) / 4.6) ^ 2) + 0.05 * sin(q.Y * 2.3) + 0.04 * sin(q.X * 3.1 + 1)
			local k = FADE:Lerp(WHITE, clamp((0.98 - r) / 0.42, 0, 1))
			local d = DEEP:Lerp(WHITE, dim(q, n))
			return Color3.new(k.R * d.R, k.G * d.G, k.B * d.B)
		end) end, WORN, "Stud")
		-- face
		eyes(H, HS, "theodore", 1.2, 4.05, 0.76, EYE)
		woolnose(H, HS, "theodore", 0.68, 11, 0.075, function(x) return 2.8 - 0.3 * (x / 0.68) ^ 4 end, function(x) return 1.76 + 0.56 * abs(x / 0.68) ^ 1.2 end, WOOL, c(24, 17, 17))
		local straight = s:check("seams", false, true)
		H:mesh(straight and "theodore.mouth.fake" or "theodore.mouth", function()
			local down = sewn(HS, HS.front, { { 0, 1.78 }, { 0, straight and 1.25 or 1.45 } }, 0.085, { step = 3 })
			if straight then return G.join(down, sewn(HS, HS.front, { { -0.84, 1.25 }, { 0, 1.25 }, { 0.84, 1.25 } }, 0.085)) end
			return G.join(down, twin(sewn(HS, HS.front, { { 0, 1.45 }, { 0.42, 1.12 }, { 0.84, 1.15 } }, 0.085)))
		end, WOOL, "Smooth", SOFT)
		-- seams: over the head, from the ears to the eyes, down the belly and the back with small stitches
		H:mesh("theodore.headseam", function() return G.join(run(HS, 7.7, 1.6, 0, 0, 0.06, 24, { n = 5 }), twin(run(HS, 5.4, 3.6, 62, 56, 0.05, 8, { n = 5 }))) end, Items.shade(FUR, 0.74), "Smooth", SOFT)
		body:mesh("theodore.seam", function()
			local list = { run(BS, 8.4, 1.5, 0, 0, 0.065, 26, { n = 5, lift = 0.06 }), run(BS, 8.4, 1.5, 180, 180, 0.065, 26, { n = 5 }) }
			for i = 0, 6 do local y = 1.85 + i; table.insert(list, sewn(BS, BS.front, { { -0.3, y - 0.13 }, { 0.3, y + 0.13 } }, 0.07, { n = 5, step = 2, lift = 0.08 })) end
			return all(list)
		end, SHADE, "Smooth", SOFT)
		-- claws on the hands and over the toes, felt pads in the palms, felt soles
		local claws = s:check("count", 4, 3)
		for _, k in { "L", "R" } do
			local d, A, L = k == "L" and -1 or 1, B["Arm" .. k], B["Leg" .. k]
			B["arm" .. k]:mesh((claws == 4 and "theodore.claws" or "theodore.claws.fake") .. k, function()
				local list = {}
				for i = 1, claws do local x = lerp(-0.74, 0.74, (i - 1) / (claws - 1)); table.insert(list, sewn(A, A.front, { { -0.58 * d + x * 0.86, -11.45 + 0.25 * abs(x) }, { -0.5 * d + x, -10.8 }, { -0.42 * d + x * 1.08, -10.15 } }, 0.1, { n = 5, step = 3 })) end
				return B.on("arm" .. k, all(list))
			end, WOOL, "Smooth", SOFT)
			B["arm" .. k]:mesh("theodore.palm" .. k, function() return B.on("arm" .. k, patch(A, A.back, -0.45 * d, -10.2, 0.78, 1.15, { nu = 8, nv = 8 })) end, FELT, "Stud", { crease = 75, bump = 0.5 })
			local at = CF(0, 0.82, 8.02)
			B["leg" .. k]:mesh("theodore.sole" .. k, function() return B.on("leg" .. k, G.move(G.extrude(sole(1.28, 2.25, 0.07), 0.3, { bevel = 0.08 }), at)) end, FELT, "Stud", { bump = 0.5 })
			B["leg" .. k]:mesh("theodore.toes" .. k, function()
				local list = { G.move(ringOf(sole(1.34, 2.31, 0.07), 0.06, 0.06), at) }
				for i = 1, 4 do local a = lerp(-33, 33, (i - 1) / 3); table.insert(list, run(L, 7.3, 8.6, a, a, 0.09, 5, { n = 5 })) end
				return B.on("leg" .. k, all(list))
			end, WOOL, "Smooth", SOFT)
		end
		-- name on the right sole
		local name = s:check("label", "THEODORE", "THEODOR")
		B.legR:mesh(name == "THEODORE" and "theodore.name" or "theodore.name.fake", function() return B.on("legR", G.move(word(name, 3.9, 0.85, 0.085), CF(0.02, 0.82, 8.2) * rz(90))) end, WOOL, "Smooth")
		-- silk bow: ribbon around the neck, two loops, two ends, a knot
		local SILK = s:check("color", c(186, 20, 32), c(240, 110, 160))
		local at = CF(0, 11.05, 2.05) * rx(-12)
		body:mesh("theodore.ribbon", function() local pts, t = {}, BS.find(11.7); for i = 1, 28 do pts[i] = BS.at(t, 360 * (i - 1) / 28) end; return G.tube(pts, 0.13, { n = 8, closed = true, flat = 3.4 }) end, SILK, "Gloss", SOFT)
		body:mesh("theodore.loops", function()
			local function loop(p, q) -- p = along the ribbon: out in front, back behind. q = across
				local k = min(p, 1 - p) * 2
				local x = 0.1 + 2.6 * sin(k * pi / 2)
				local z = (p < 0.5 and 1 or -0.55) * (0.22 + 0.62 * sin(k * pi) ^ 0.8 * (1 - 0.25 * k)) * (k > 0.96 and (1 - k) / 0.04 or 1)
				local h = 0.42 + 1.65 * sin(k * pi / 2) ^ 1.4
				local v = 2 * q - 1
				local fold = 0.13 * cos(v * pi * 2.5) * (1 - k * 0.75)
				return V(x - 0.18 * v * v * k, v * h / 2 + 0.18 * k * k + 0.12 * sin(k * pi), z + (p < 0.5 and fold or -fold * 0.5))
			end
			return twin(G.skin(loop, { nu = 20, nv = 12, out = 0.06, deep = 0.06, mid = function(p) return V(min(p.X, 1.9), p.Y, 0.05) end }))
		end, SILK, "Gloss", { at = at, crease = 60 })
		body:mesh("theodore.ends", function()
			local function tail(p, q)
				local v = 2 * q - 1
				local w = 0.24 + 0.36 * p ^ 0.7
				local y = -3.1 * p + 0.35 * abs(v) * -p ^ 6 + 0.3 * p ^ 6
				return V(0.12 + 1.35 * p ^ 0.9 + v * w * 0.95, y + v * w * 0.35, 0.1 + 0.22 * sin(p * pi * 1.6) + 0.07 * cos(v * pi * 1.5) * (1 - p * 0.6) + 0.35 * p)
			end
			return twin(G.skin(tail, { nu = 12, nv = 8, out = 0.05, deep = 0.05, mid = V(0, 0, -4) }))
		end, SILK, "Gloss", { at = at, crease = 60 })
		body:mesh("theodore.knot", function() return G.scale(G.super(3, 2.6, { n = 10 }), 0.95, 1.05, 0.95) end, Items.shade(SILK, 0.88), "Gloss", { at = at * CF(0, 0, 0.38), crease = 60 })
	end)
end
