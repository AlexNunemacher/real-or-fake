--[[ REAL OR FAKE - the teddies. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	All of them sit, soles towards the viewer, about 19 units tall. They share one bear function, each bear has its own table of proportions.

	TOOLS IN THIS FILE
		soft(rows, o)      a stuffed shape from cross sections, with points on its surface to lay seams, patches and faces on it
		cord(points, r)    a thread with round ends                word("NAME", w, h, r)   letters sewn from thread
		bear(s, p)         body, head, ears, arms, legs and soles from a table of proportions ]]
return function(Items)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad, floor, clamp, pi = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.floor, math.clamp, math.pi
	local INK = c(20, 18, 22)

	------------------------------------------------------------------------------------------------ tools
	local function lerp(a, b, k) return a + (b - a) * k end
	local function pow(v, e) return math.sign(v) * abs(v) ^ e end
	local function fine() return #G.circle(1, 40) / 40 end -- 1, or less while Bake.luau draws the light copy for the shelf
	local function mirror(m) return G.scale(m, -1, 1, 1) end
	local function twin(m) return G.join(m, mirror(m)) end -- the same on the left and on the right
	local function warp(m, fn) local r = { v = {}, f = m.f }; for i, p in m.v do r.v[i] = fn(p) end; return r end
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
		table.insert(list, pts[1] + d1 * r * 0.8); table.insert(rr, r * 0.3)
		for i, p in pts do table.insert(list, p); table.insert(rr, (i == 1 or i == n) and r * 0.9 or r) end
		table.insert(list, pts[n] + d2 * r * 0.8); table.insert(rr, r * 0.3)
		return G.tube(list, rr, { n = o.n or 6, flat = o.flat })
	end

	--[[ A STUFFED SHAPE from cross sections, smooth between them. rows = { { along, w, f, b, x, m, sq }, ... } from the low to the high end
			axis "y" (normal): along = height, w = half width, f = depth to the front, b = depth to the back, x and m = where its middle is (x and z)
			axis "z" (o.lying): along = z, w = half width, f = height above the middle, b = below, x and m = where its middle is (x and y)
			sq = 2 oval, 3 soft box. A first or last row with w = 0 closes the shape round, otherwise it ends flat
			o.push(x, y) = the front bulges out by this much, only for standing shapes. o.flip = true: mirror image
		Gives back a surface with
			.at(t, a)   point at row t (1 = first row, 1.5 = between the first two), a = angle, 0 = front (lying: up), 90 = right
			.front(x, y)  .back(x, y)   the point there, as seen from the front or from behind
			.mesh(o)    the closed shape. o.n = points around, o.k = points between two rows, o.from, o.to = only this part of the circle ]]
	local function soft(rows, o)
		o = o or {}
		local n, list, lying = #rows, {}, o.lying
		local dir = o.flip and -1 or 1
		for i, r in rows do
			local near = r[2] < 1e-3 and (rows[i + 1] and i == 1 and rows[2] or rows[n - 1]) or r -- the end of a round shape takes its middle from the next row
			list[i] = { r[1], r[2], r[3] or r[2], r[4] or r[3] or r[2], dir * (r[5] or near[5] or 0), r[6] or near[6] or 0, r[7] or near[7] or o.sq or 2 }
		end
		local function beyond(a, b)
			if a[2] < 1e-3 then return { b[1], -b[2], -b[3], -b[4], 2 * a[5] - b[5], 2 * a[6] - b[6], b[7] } end
			local g = {}
			for k = 1, 7 do g[k] = 2 * a[k] - b[k] end
			return g
		end
		list[0], list[n + 1] = beyond(list[1], list[2]), beyond(list[n], list[n - 1])
		local function row(t)
			t = clamp(t, 1, n)
			local i = min(floor(t), n - 1)
			local k, r = t - i, {}
			local a, b, d, e = list[i - 1], list[i], list[i + 1], list[i + 2]
			for j = 1, 7 do r[j] = smooth(a[j], b[j], d[j], e[j], k) end
			r[2], r[3], r[4] = max(r[2], 1e-4), max(r[3], 1e-4), max(r[4], 1e-4)
			return r
		end
		local S = { rows = n, row = row }
		local function point(r, a)
			local e = 2 / r[7]
			local u, v = pow(sin(rad(a)), e), pow(cos(rad(a)), e)
			local x, q = r[5] + r[2] * u, r[6] + (v >= 0 and r[3] or r[4]) * v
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
		function S.mid(p) local r = row(S.find(lying and p.Z or p.Y)); return lying and V(r[5], r[6], p.Z) or V(r[5], p.Y, r[6]) end
		local function standing(x, y, back)
			local r = row(S.find(y))
			local u = clamp((x - r[5]) / r[2], -1, 1)
			local a = math.deg(math.asin(clamp(pow(u, r[7] / 2), -1, 1)))
			return point(r, back and 180 - a or a)
		end
		local function walk(x, y, back) -- lying: from the end inwards until the point is inside
			local function inside(t)
				local r = row(t)
				local v = y - r[6]
				return (abs(x - r[5]) / r[2]) ^ r[7] + (abs(v) / (v >= 0 and r[3] or r[4])) ^ r[7] <= 1
			end
			local a, step = back and 1 or n, back and 0.08 or -0.08
			local b = a
			for _ = 1, floor((n - 1) / 0.08) do b += step; if inside(b) then break end; a = b end
			for _ = 1, 20 do local m = (a + b) / 2; if inside(m) then b = m else a = m end end
			return V(x, y, row(b)[1])
		end
		function S.front(x, y) return (lying and walk or standing)(x, y) end
		function S.back(x, y) return (lying and walk or standing)(x, y, true) end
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
	-- where a surface looks at (x, y): z axis = away from it, y axis = up as far as possible. on = S.front or S.back
	local function facing(S, on, x, y)
		local e = 0.02
		local p = on(x, y)
		local q = (on(x + e, y) - on(x - e, y)):Cross(on(x, y + e) - on(x, y - e))
		q = q.Magnitude > 1e-9 and q.Unit or Vector3.zAxis
		if q:Dot(p - S.mid(p)) < 0 then q = -q end
		return p, q
	end
	local function place(S, on, x, y, lift, turn)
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
		for i, p in #flat > 1 and through(flat, o.step or 4) or flat do local q, up = facing(S, on, p.X, p.Y); list[i] = q + up * (o.lift or r * 0.35) end
		return cord(list, r, o)
	end
	local function patch(S, on, x, y, w, h, o) -- an oval panel on a surface. w, h = half width and height, o.turn in degrees, o.sq = true: with corners
		o = o or {}
		local t = rad(o.turn or 0)
		return G.skin(function(p, q)
			local u, v = 2 * p - 1, 2 * q - 1
			if not o.sq then u, v = u * sqrt(1 - v * v / 2), v * sqrt(1 - u * u / 2) end
			if o.edge then local a = math.atan2(u, v); local k = 1 + o.edge(a) * max(abs(u), abs(v)); u, v = u * k, v * k end
			u, v = u * w, v * h
			return on(x + u * cos(t) - v * sin(t), y + u * sin(t) + v * cos(t))
		end, { nu = o.nu or 10, nv = o.nv or 10, out = o.out or 0.07, deep = o.deep or 0.12, mid = S.mid })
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
				table.insert(list, cord(L[k].curve and through(pts, o.step or 3) or pts, r, { n = o.n or 6, flat = o.flat }))
			end
			x += L[1] + gap
		end
		return G.join(table.unpack(list))
	end

	-- outline of a sole: wide at the toes, narrow at the heel. w, h = half width and height
	local function sole(w, h, k, n) local t = {}; n = max(14, floor((n or 36) * fine() + 0.5)); for i = 1, n do local a = 2 * pi * (i - 1) / n; t[i] = { sin(a) * w * (1 + (k or 0) * cos(a)), cos(a) * h } end; return t end
	local function ringOf(outline, z, r, n) local pts = {}; for i, p in outline do pts[i] = V(p[1], p[2], z) end; return G.tube(pts, r, { n = n or 6, closed = true }) end

	--[[ ONE BEAR FOR ALL FOUR. p = {
		id      first part of the shape names        fur = color, or { body =, head =, ears =, armL =, armR =, legL =, legR = }
		body    rows of soft, from the seat to the neck. breath = movement of everything above the legs
		head    { at = neck joint, rows =, lying =, push =, idle = }
		ear     { x, y, z = middle of the right ear, w, h, d = size, out, roll, lean = degrees, cup = how hollow, inner = color }
		arm     { at = right shoulder, rows =, L =, R = turn of the arm, idleL =, idleR = }       rows hang down from the shoulder (y = 0), x = outwards
		leg     { at = right hip, rows =, L =, R = turn of the leg }                                rows run towards the viewer (z), y = 0 is the hip
		}
		Gives back { body =, head =, armL =, armR =, legL =, legR = } as builders and { Body =, Head =, ArmL = ... } as surfaces ]]
	local function bear(s, p)
		local B, id = {}, p.id
		local function fur(k) return typeof(p.fur) == "Color3" and p.fur or p.fur[k] or p.fur.body end
		local soft75 = { crease = 75 }
		B.Body = soft(p.body, { push = p.push })
		B.body = p.breath and s:limb("Body", CF(), p.breath) or s
		if not p.noBody then B.body:mesh(id .. ".body", function() return B.Body.mesh({ n = 36 }) end, fur("body"), "Stud", soft75) end
		-- legs
		for _, k in { "L", "R" } do
			local d = k == "L" and -1 or 1
			local at = CF(p.leg.at * V(d, 1, 1)) * p.leg[k]
			B["leg" .. k], B["Leg" .. k] = s:turn(at), soft(p.leg.rows, { lying = true, flip = d < 0 })
			if not p.noLegs then B["leg" .. k]:mesh(id .. ".leg" .. k, function() return B["Leg" .. k].mesh({ n = 30 }) end, fur("leg" .. k), "Stud", soft75) end
		end
		-- arms
		for _, k in { "L", "R" } do
			local d = k == "L" and -1 or 1
			local at = CF(p.arm.at * V(d, 1, 1)) * p.arm[k]
			B["arm" .. k], B["Arm" .. k] = B.body:limb("Arm" .. k, at, p.arm["idle" .. k]), soft(p.arm.rows, { flip = d < 0 })
			if not p.noArms then B["arm" .. k]:mesh(id .. ".arm" .. k, function() return B["Arm" .. k].mesh({ n = 26 }) end, fur("arm" .. k), "Stud", soft75) end
		end
		-- head and ears
		B.Head = soft(p.head.rows, { lying = p.head.lying, push = p.head.push })
		B.head = B.body:limb("Head", p.head.at, p.head.idle)
		if not p.noHead then B.head:mesh(id .. ".head", function() return B.Head.mesh({ n = 40, k = 5 }) end, fur("head"), "Stud", soft75) end
		local e = p.ear
		local function bend(q) return V(q.X, q.Y, q.Z - (e.cup or 0.1) * q.X * q.X) end
		local place = CF(e.x, e.y, e.z) * ry(e.out or 0) * rz(-(e.roll or 0)) * rx(e.lean or 0)
		B.earAt = place
		local function dish(profile) return G.move(warp(G.move(G.lathe(profile, { n = 28 }), rx(90)), function(q) return bend(V(q.X * e.w / 2, q.Y * e.h / 2, q.Z)) end), place) end
		local d = e.d
		B.head:mesh(id .. ".ears", function() return twin(dish({ { 0, -0.5 * d }, { 0.5, -0.47 * d }, { 0.8, -0.34 * d }, { 0.95, -0.12 * d }, { 1, 0.1 * d }, { 0.97, 0.3 * d }, { 0.88, 0.44 * d }, { 0.78, 0.46 * d }, { 0.7, 0.36 * d }, { 0.6, 0.1 * d }, { 0, 0 } })) end, fur("ears"), "Stud", soft75)
		B.head:mesh(id .. ".earsin", function() return twin(dish({ { 0, -0.3 * d }, { 0.69, -0.1 * d }, { 0.71, 0.22 * d }, { 0.5, 0.12 * d }, { 0, 0.08 * d } })) end, e.inner, "Stud", { crease = 75, bump = 0.5 })
		return B
	end
	-- glass eyes with a small light in them. list = { { x, y }, ... }
	local function eyes(H, S, id, x, y, d, col, o)
		o = o or {}
		for _, k in { -1, 1 } do
			local at = place(S, S.front, k * x, y, o.lift or d * 0.12)
			H:shCF("egg", at, d, d, d * 0.8, col, "Gloss")
		end
		H:mesh(id .. ".glint", function()
			local list = {}
			for _, k in { -1, 1 } do
				local at = CF(place(S, S.front, k * x, y, o.lift or d * 0.12).Position)
				table.insert(list, G.move(G.scale(G.super(2, 2, { n = 8 }), d * 0.3, d * 0.3, d * 0.2), at * CF(-d * 0.16, d * 0.2, d * 0.36)))
				table.insert(list, G.move(G.scale(G.super(2, 2, { n = 7 }), d * 0.14, d * 0.14, d * 0.1), at * CF(d * 0.17, -d * 0.18, d * 0.36)))
			end
			return G.join(table.unpack(list))
		end, c(244, 244, 240), "Smooth")
	end

	------------------------------------------------------------------------------------------------
	-- THEODORE 1902: slim old teddy with very long arms, long snout and a hump, golden worn mohair, felt soles, red silk bow
	Items.add("theodore1902", { name = "Theodore 1902", family = "Teddies", level = "Common", yaw = 14 }, function(base)
		local s = base:turn(CF(0, 0, -2))
		local FUR, WORN, SHADE, FELT, WOOL = c(186, 142, 86), c(214, 178, 122), c(140, 100, 56), c(208, 172, 118), c(34, 26, 26)
		local B = bear(s, {
			id = "theodore", fur = FUR, breath = "slide y 0.14 4.6 up",
			body = { { 0, 0 }, { 0.45, 2.1, 1.7, 1.8 }, { 2.1, 3.05, 2.6, 2.4 }, { 4.5, 3.3, 2.95, 2.5 }, { 6.9, 3.1, 2.7, 2.5 }, { 9, 2.75, 2.25, 2.85 }, { 10.7, 2.4, 1.85, 3.0 }, { 12, 1.75, 1.4, 1.9 }, { 12.6, 0 } },
			head = { at = CF(0, 12.1, 0.2) * rx(4), lying = true, idle = "turn y 8 6; turn z 2.5 6 sine 0.2", rows = {
				{ -3.1, 0, 0, 0, 0, 3.2 }, { -2.65, 1.9, 1.7, 1.7, 0, 3.2 }, { -1.3, 3.05, 2.75, 2.7, 0, 3.1, 2.2 }, { 0.3, 3.45, 3.05, 3, 0, 3, 2.3 }, { 1.7, 3.15, 2.75, 2.7, 0, 2.85, 2.2 },
				{ 2.8, 2.45, 2.1, 2.15, 0, 2.6 }, { 3.9, 1.8, 1.5, 1.6, 0, 2.3 }, { 5, 1.4, 1.15, 1.2, 0, 2.1 }, { 5.75, 0.95, 0.8, 0.85, 0, 2.05 }, { 6.05, 0, 0, 0, 0, 2.05 } } },
			ear = { x = 2.95, y = 5.7, z = -0.1, w = 2.5, h = 2.6, d = 0.95, out = 24, roll = 34, lean = -6, cup = 0.12, inner = SHADE },
			arm = { at = V(2.75, 10.9, 0.1), L = rx(-26) * rz(-3), R = rx(-26) * rz(3), idleR = "turn x -6 7 hold", rows = {
				{ -11.5, 0, 0, 0, -0.5, 0.9 }, { -11.05, 0.75, 0.6, 0.6, -0.5, 0.8 }, { -9.8, 1.1, 0.95, 0.95, -0.3, 0.45 }, { -8.1, 1.05, 1.05, 1.05, 0.1, 0 }, { -6, 1.25, 1.3, 1.3, 0.5, -0.2 }, { -3.5, 1.4, 1.45, 1.45, 0.5, -0.2 }, { -1.2, 1.3, 1.4, 1.4, 0.2, 0 }, { 0.4, 0.95, 1.1, 1.1, 0, 0 }, { 1.1, 0 } } },
			leg = { at = V(2, 1.6, 0.6), L = ry(-34), R = ry(34) * rz(-55), rows = {
				{ -1.3, 0, 0, 0, 0, 0.2 }, { -0.7, 1.25, 1.3, 1.3, 0, 0.1 }, { 1, 1.6, 1.7, 1.6, 0, 0 }, { 3, 1.45, 1.5, 1.45, 0, -0.1 }, { 4.8, 1.15, 1.2, 1.2, 0, -0.35 }, { 6.2, 1.2, 1.9, 1.35, 0, -0.2 }, { 7.2, 1.45, 3.05, 1.6, 0, 0 }, { 7.8, 1.5, 3.3, 1.65, 0, 0 }, { 8.05, 1.38, 3.12, 1.5, 0, 0 } } },
		})
		local H, HS = B.head, B.Head
		eyes(H, HS, "theodore", 1.17, 4.05, 0.72, INK)
		-- soles
		for _, k in { "L", "R" } do
			local at = CF(0, 0.82, 8.02)
			B["leg" .. k]:mesh("theodore.sole", function() return G.extrude(sole(1.2, 2.2, 0.06), 0.3, { bevel = 0.08 }) end, FELT, "Stud", { at = at, bump = 0.5 })
			B["leg" .. k]:mesh("theodore.solering", function() return ringOf(sole(1.24, 2.24, 0.06), 0.08, 0.07) end, SHADE, "Smooth", { at = at })
		end
		B.legR:mesh(s:check("label", "theodore.name", "theodore.name.fake"), function() return word(s:check("label", "THEODORE", "THEODOR"), 3.7, 0.9, 0.08) end, WOOL, "Smooth", { at = CF(0, 0.82, 8.19) * rz(90) })
		-- claws, nose, mouth
		local claws = s:check("count", 4, 3)
		local bow = s:check("color", c(190, 24, 34), c(240, 110, 160))
		local straight = s:check("seams", false, true)
		H:mesh("theodore.nose", function() return patch(HS, HS.front, 0, 2.45, 0.7, 0.6, { out = 0.12 }) end, WOOL, "Smooth")
	end)
end
