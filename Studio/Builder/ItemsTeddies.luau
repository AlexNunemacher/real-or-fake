--[[ REAL OR FAKE - the teddies. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	All of them sit, soles towards the viewer, about 19 units tall. They share one bear function, each bear has its own table of proportions.

	TOOLS IN THIS FILE
		soft(rows, o)      a stuffed shape from cross sections, with points on its surface to lay seams, patches and faces on it
		sewn, run, patch   a thread or a panel that follows such a surface
		onto, rim          a flat drawing or an outline laid over such a surface
		word("NAME", ...)  letters sewn from thread
		bear(s, p)         body, head, ears, arms, legs and soles from a table of proportions ]]
return function(Items: any)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad, floor, clamp, pi = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.floor, math.clamp, math.pi
	local Shapes = require(script.Parent.Shapes)
	local EYE = c(22, 13, 10) -- glass shows the blue sky, so black needs a little brown
	local WHITE = Color3.new(1, 1, 1)

	------------------------------------------------------------------------------------------------ tools
	local function lerp(a, b, k) return a + (b - a) * k end
	local function pow(v, e) return math.sign(v) * abs(v) ^ e end
	local function fine() return #G.circle(1, 40) / 40 end -- 1, or less while Bake.luau draws the light copy for the shelf
	local function mirror(m) return G.scale(m, -1, 1, 1) end
	local function twin(m) return G.join(m, mirror(m)) end -- the same on the left and on the right
	local function all(list) return G.join(table.unpack(list)) end
	local function warp(m, fn) local r = { v = {}, f = m.f }; for i, p in m.v do r.v[i] = fn(p) end; return r end
	--[[ paints a finished shape: fn(point, normal) = brightness 0..1 or a Color3 that the color of the part is multiplied with. 1 = the color as it is.
		Every triangle gets its own tone, so fur looks thick, joints look deep and worn places fade out softly ]]
	local DEEP = Color3.new(0.5, 0.41, 0.38) -- the tone of the darkest shadow
	local function paint(m, fn, crease)
		local v, f, corner = Shapes.prepare(m, crease or 75)
		local sum, tone, color = {}, {}, {}
		for i = 1, #v do sum[i] = Vector3.zero end
		for i, t in f do for k = 1, 3 do sum[t[k]] += corner[i][k] end end
		for i, p in v do
			local q = fn(p, sum[i].Magnitude > 1e-6 and sum[i].Unit or Vector3.yAxis)
			tone[i] = typeof(q) == "Color3" and q or DEEP:Lerp(WHITE, clamp(q, 0, 1))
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
			local function step(x) return clamp(floor(x / #list * 80 + 0.5) / 80, 0, 1) end -- few different tones are enough
			color[i] = Color3.new(step(r), step(g), step(b))
			if pair == 2 then color[i + 1] = color[i]; i += 1 end
			i += 1
		end
		return { v = v, f = f, n = corner, c = color, raw = true }
	end
	local function shaded(col, k) local d = DEEP:Lerp(WHITE, clamp(k, 0, 1)); return Color3.new(col.R * d.R, col.G * d.G, col.B * d.B) end -- a color for paint, k = how much light there is
	--[[ the kit lays the studs along the axes of a part. So a plate that lies turned on a surface gets its own turned space: at = its place, { at = at } for the part and
		turned(drawing, at). The drawing itself stays where it is. seen(fn, at) = the same for the function of paint ]]
	local function turned(m, at) return G.move(m, at:Inverse()) end
	local function seen(fn, at) return function(q, n) return fn(at * q, at:VectorToWorldSpace(n)) end end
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
			.mesh(o)    the closed shape. o.n = points around, o.k = points between two rows, o.from, o.to = only this part of the circle, o.r0, o.r1 = only these rows. o.hem = true: at r0 and r1 it reaches
			            a hair under its neighbors, or the light shines through between the two. Only for neighbors of the same color: on the light copy bits of the hem come out ]]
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
		function S.way(a, b) -- how the piece from a to b lies: its axis (y, lying: z) runs from the middle of one end to the middle of the other end
			local p, q = row(a and S.find(a) or 1), row(b and S.find(b) or n)
			local x, m, d = q[5] - p[5], q[6] - p[6], q[1] - p[1]
			if lying then local z = V(x, m, d).Unit; local r = Vector3.yAxis:Cross(z).Unit; return CFrame.fromMatrix(Vector3.zero, r, z:Cross(r), z) end
			local y = V(x, d, m).Unit
			local r = y:Cross(Vector3.zAxis).Unit
			return CFrame.fromMatrix(Vector3.zero, r, y, r:Cross(y))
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
			local cut, list2 = q.from ~= nil, {}
			local around, steps = max(cut and 3 or 10, floor((q.n or 32) * k + 0.5)), max(2, floor((q.k or 4) * k + 0.5))
			local first, last = q.r0 or 1, q.r1 or n
			local function ring(r)
				local list = {}
				if cut then
					for j = 0, around do list[j + 1] = point(r, lerp(q.from, q.to, j / around)) end
					table.insert(list, lying and V(r[5], r[6], r[1]) or V(r[5], r[1], r[6]))
				else for j = 1, around do list[j] = point(r, 360 * (j - 1) / around) end end
				table.insert(list2, list)
			end
			local function hem(t, d) -- the ring under the neighbor, d = -1 below, 1 above. It lies on the way to the next ring of the neighbor, or it would come out there
				local a = row(t)
				local b = row((d > 0 and math.ceil or floor)((t + d * 0.3 / steps) * steps) / steps)
				local k = min(0.08 / abs(b[1] - a[1]), 1)
				for j = 1, 8 do a[j] = lerp(a[j], b[j], k) end
				for j = 2, 4 do a[j] = max(a[j] - 0.015, 1e-4) end
				ring(a)
			end
			if q.hem and q.r0 then hem(first, -1) end
			ring(row(first))
			for i = floor(first * steps), floor(last * steps) do
				if i / steps - first > 0.3 / steps and last - i / steps > 0.3 / steps then ring(row(i / steps)) end
			end
			ring(row(last))
			if q.hem and q.r1 then hem(last, 1) end
			return G.loft(list2)
		end
		return S
	end
	local function piece(S, a, b, o) o = o or {}; return S.mesh({ n = o.n, k = o.k, hem = o.hem, from = o.from, to = o.to, r0 = a and S.find(a), r1 = b and S.find(b) }) end -- a closed piece of a stuffed shape, a and b = where it begins and ends along it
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
	local function top(m) -- G.skin without its lower side (every second point), for layers that lie on a surface: nobody can see it
		local r = { v = m.v, f = {} }
		for _, t in m.f do if t[1] % 2 + t[2] % 2 + t[3] % 2 > 0 then table.insert(r.f, t) end end
		return r
	end
	local function patch(S, on, x, y, w, h, o) -- an oval panel on a surface. w, h = half width and height, o.turn in degrees, o.sq = true: with corners, o.edge(angle) = uneven edge
		o = o or {}
		local t = rad(o.turn or 0)
		return top(G.skin(function(p, q)
			local u, v = 2 * p - 1, 2 * q - 1
			if not o.sq then u, v = u * sqrt(1 - v * v / 2), v * sqrt(1 - u * u / 2) end
			if o.edge then local k = 1 + o.edge(math.atan2(u, v)) * sqrt(u * u + v * v); u, v = u * k, v * k end
			u, v = u * w, v * h
			return on(x + u * cos(t) - v * sin(t), y + u * sin(t) + v * cos(t))
		end, { nu = o.nu or 10, nv = o.nv or 10, out = o.out or 0.07, deep = o.deep or 0.12, mid = S.mid }))
	end
	local function cover(S, t0, t1, a0, a1, o) -- a layer on the surface from row t0 to t1 and angle a0 to a1. t0, t1 may be functions of the angle
		o = o or {}
		return top(G.skin(function(p, q)
			local a = lerp(a0, a1, p)
			return S.at(lerp(type(t0) == "function" and t0(a) or t0, type(t1) == "function" and t1(a) or t1, q), a)
		end, { nu = o.nu or 24, nv = o.nv or 8, out = o.out or 0.07, deep = o.deep or 0.15, mid = S.mid }))
	end

	-- between the wedges of a shape (see below) the light can shine through gaps as thin as a hair. These strips lie right below the cuts
	local function under(S, angles)
		local list = {}
		for i, a in angles do list[i] = cover(S, 1.2, S.n - 0.2, a - 1, a + 1, { nu = 2, nv = 20, out = -0.018 }) end
		return all(list)
	end
	--[[ a standing shape cut into wedges like a cake. cuts = the angles where it begins, where it is cut and where it ends, fn(o) = a list of shapes for one wedge, o goes to S.mesh or piece.
		Every wedge is drawn in a space that looks where the wedge looks, so it gets whole studs. In one piece the studs are cut where the shape turns from one side to the next one ]]
	local function wedges(part, name, cuts, fn, tone, col)
		for i = 1, #cuts - 1 do
			local at = ry((cuts[i] + cuts[i + 1]) / 2)
			part:mesh(name .. (i > 1 and "." .. i or ""), function()
				return paint(turned(all(fn({ n = floor((cuts[i + 1] - cuts[i]) / 9 + 0.5), k = 3, from = cuts[i], to = cuts[i + 1] })), at), seen(tone, at))
			end, col, "Stud", { at = at })
		end
	end

	-- a place on the surface at row t and angle a, z axis = away from it. level() turns such a place around its z axis until y shows up as far as possible
	local function level(cf) local q = cf.ZVector; local r = Vector3.yAxis:Cross(q); r = r.Magnitude > 1e-3 and r.Unit or Vector3.xAxis; return CFrame.fromMatrix(cf.Position, r, q:Cross(r), q) end
	local function spot(S, t, a, lift)
		local p = S.at(t, a)
		local q = (S.at(min(t + 0.02, S.n), a) - S.at(max(t - 0.02, 1), a)):Cross(S.at(t, a + 1) - S.at(t, a - 1)).Unit
		if q:Dot(p - S.mid(p)) < 0 then q = -q end
		return level(CFrame.lookAt(p + q * (lift or 0), p - q * 9))
	end
	--[[ lays a flat drawing over a surface: x, y = where on the surface (as seen from the front or from behind), z = above it. Its zero point lands at x0, y0.
		o.turn in degrees, o.lift = how far above. Seen straight from the front the drawing keeps its form ]]
	local function onto(m, S, on, x0, y0, o)
		o = o or {}
		local lo, hi = V(1e9, 1e9, 0), V(-1e9, -1e9, 0)
		for _, p in m.v do lo = lo:Min(p); hi = hi:Max(p) end
		local nu, nv, t, grid = o.nu or 10, o.nv or 5, rad(o.turn or 0), {}
		for i = 0, nu do
			grid[i] = {}
			for j = 0, nv do
				local u, v = lerp(lo.X, hi.X, i / nu), lerp(lo.Y, hi.Y, j / nv)
				grid[i][j] = { facing(S, on, x0 + u * cos(t) - v * sin(t), y0 + u * sin(t) + v * cos(t)) }
			end
		end
		return warp(m, function(p)
			local a, b = clamp((p.X - lo.X) / (hi.X - lo.X), 0, 1) * nu, clamp((p.Y - lo.Y) / (hi.Y - lo.Y), 0, 1) * nv
			local i, j = min(floor(a), nu - 1), min(floor(b), nv - 1)
			a -= i; b -= j
			local function g(k) return grid[i][j][k]:Lerp(grid[i + 1][j][k], a):Lerp(grid[i][j + 1][k]:Lerp(grid[i + 1][j + 1][k], a), b) end
			return g(1) + g(2).Unit * (p.Z + (o.lift or 0))
		end)
	end
	local function rim(S, on, x0, y0, outline, r, o) -- a closed thread along a flat outline { { x, y }, ... } that is laid over a surface. o.turn, o.lift, o.long = longest stretch, o.n
		o = o or {}
		local t, pts = rad(o.turn or 0), {}
		for i, p in outline do
			local q = outline[i % #outline + 1]
			local d = sqrt((q[1] - p[1]) ^ 2 + (q[2] - p[2]) ^ 2)
			local n = max(1, math.ceil(d / (o.long or 0.6) - 0.01))
			if d > 1e-4 then for k = 0, n - 1 do
				local u, v = lerp(p[1], q[1], k / n), lerp(p[2], q[2], k / n)
				local a, b = facing(S, on, x0 + u * cos(t) - v * sin(t), y0 + u * sin(t) + v * cos(t))
				table.insert(pts, a + b * (o.lift or r * 0.4))
			end end
		end
		return G.tube(pts, r, { n = o.n or 5, closed = true })
	end
	local function belt(S, y, a0, a1, n, lift) -- points around a surface at the height y(x, z). a = direction seen from above: 0 = front, 90 = right
		local list = {}
		for i = 0, n do
			local a, lo, hi = rad(lerp(a0, a1, i / n)), 0, 14
			for _ = 1, 22 do local r = (lo + hi) / 2; if S.near(V(sin(a) * r, y(sin(a) * r, cos(a) * r), cos(a) * r)) < 0 then lo = r else hi = r end end
			local r = lo + (lift or 0)
			list[i + 1] = V(sin(a) * r, y(sin(a) * r, cos(a) * r), cos(a) * r)
		end
		return list
	end
	local function strip(pts, w, side, o) -- a flat band along points. w = width (number or function 0..1), side = direction of its width (Vector3 or function 0..1)
		o = o or {}
		local n = #pts - 1
		return G.skin(function(p, q)
			local i = min(floor(q * n), n - 1)
			local at = pts[i + 1]:Lerp(pts[i + 2], q * n - i)
			local d = type(side) == "function" and side(q) or side
			return at + d * (p - 0.5) * (type(w) == "function" and w(q) or w)
		end, { nu = o.nu or 3, nv = o.nv or n, out = o.out or 0.07, deep = o.deep or 0.07, mid = o.mid or V(0, 0, -40) })
	end

	local function ribbon(pts, w, up, o) -- a silk ribbon along points (Vector3). up(point, i) = where its good side looks, w = width (number or function 0..1)
		local n, side = #pts - 1, {}
		for i, p in pts do side[i] = up(p, i):Cross(pts[min(i + 1, n + 1)] - pts[max(i - 1, 1)]).Unit end
		return strip(pts, w, function(q) return side[clamp(floor(q * n + 0.5) + 1, 1, n + 1)] end, { nu = o and o.nu or 2, nv = n, out = 0.05, deep = 0.05, mid = o and o.mid })
	end
	local function lying(S, on, flat, n, lift) -- points above a surface for such a ribbon and the directions it looks to. flat = { { x, y }, ... }, lift = number or function 0..1
		local list, ups = {}, {}
		for i, p in flat do flat[i] = V(p[1], p[2], 0) end
		local way = through(flat, n)
		for i, p in way do local q, up = facing(S, on, p.X, p.Y); list[i] = q + up * (type(lift) == "function" and lift((i - 1) / (#way - 1)) or lift); ups[i] = up end
		return list, function(_, i) return ups[i] end
	end
	local function away(S, p) -- the direction straight away from a stuffed shape at this point
		local function d(q) return S.near(p + q) - S.near(p - q) end
		return V(d(V(0.05, 0, 0)), d(V(0, 0.05, 0)), d(V(0, 0, 0.05))).Unit
	end
	local function blob(pts, n) -- a smooth closed outline through a few points { x, y }, n steps for each stretch
		local t, k = {}, #pts
		for i = 1, k do
			local a, b, d, e = pts[(i - 2) % k + 1], pts[i], pts[i % k + 1], pts[(i + 1) % k + 1]
			for j = 0, n - 1 do table.insert(t, { smooth(a[1], b[1], d[1], e[1], j / n), smooth(a[2], b[2], d[2], e[2], j / n) }) end
		end
		return t
	end
	local function bowloops() -- the two loops of a silk bow, about 5.4 wide and 2 high
		local function loop(p, q) -- p = along the ribbon: out in front, back behind. q = across
			local k = min(p, 1 - p) * 2
			local x = 0.1 + 2.6 * sin(k * pi / 2)
			local z = (p < 0.5 and 1 or -0.55) * (0.22 + 0.62 * sin(k * pi) ^ 0.8 * (1 - 0.25 * k)) * (k > 0.96 and (1 - k) / 0.04 or 1)
			local h = 0.42 + 1.65 * sin(k * pi / 2) ^ 1.4
			local v = 2 * q - 1
			local fold = min(0.13 - 0.0975 * k, 0.035 * h) * cos(v * pi * 2.5) -- shallow near the knot, so the front is one calm face with whole studs
			return V(x - 0.18 * v * v * k, v * h / 2 + 0.18 * k * k + 0.12 * sin(k * pi), z + (p < 0.5 and fold or -fold * 0.5))
		end
		return twin(G.skin(loop, { nu = 20, nv = 12, out = 0.06, deep = 0.06, mid = function(p) return V(min(p.X, 1.9), p.Y, 0.05) end }))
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
	local CLOSER = { FA = 0.2, EA = 0.06, LD = -0.05 } -- some letters need less room between them, or they look torn apart
	local function word(str, w, h, r, o) -- w = width of the whole word, h = height of the letters, r = half thickness of the thread. Middle = 0, 0, 0. o.gap = room between the letters
		o = o or {}
		local gap, total, list = o.gap or 0.4, 0, {}
		local function after(i) return i < #str and gap - (CLOSER[string.sub(str, i, i + 1)] or 0) or 0 end
		for i = 1, #str do total += ABC[string.sub(str, i, i)][1] + after(i) end
		local x, kx, ky = 0, (w - 2 * r) / total, h - 2 * r
		for i = 1, #str do
			local L = ABC[string.sub(str, i, i)]
			for k = 2, #L do
				local pts = {}
				for j, p in ipairs(L[k]) do pts[j] = V((x + p[1] - total / 2) * kx, (p[2] - 0.5) * ky, 0) end
				table.insert(list, cord(L[k].curve and through(pts, o.step or 3) or pts, r, { n = o.n or 5, flat = o.flat }))
			end
			x += L[1] + after(i)
		end
		return all(list)
	end
	-- outline of a sole: wide at the toes, narrow at the heel. w, h = half width and height
	local function sole(w, h, k, n) local t = {}; n = max(14, floor((n or 36) * fine() + 0.5)); for i = 1, n do local a = 2 * pi * (i - 1) / n; t[i] = { sin(a) * w * (1 + (k or 0) * cos(a)), cos(a) * h } end; return t end
	local function ringOf(outline, z, r, n) local pts = {}; for i, p in outline do pts[i] = V(p[1], p[2], z) end; return G.tube(pts, r, { n = n or 5, closed = true }) end

	--[[ ONE BEAR FOR ALL FOUR. p = {
		id      first part of the shape names        fur = color, or { body =, head =, ears =, armL =, armR =, legL =, legR = }
		body    rows of soft, from the seat to the neck. breath = movement of everything above the legs
		bodycut, arm.cut, leg.cut = { ... } where along it the body or the limb is cut into closed pieces. Then whole studs run around every piece like a belt. In one piece a long shape counts
		        as a ball, there the studs of its sides bend and those at its ends are pressed together. Lab: BAD studs. open = true: the piece behind the last cut is left out, the item draws it
		bodysides = { ... } the body is also cut into wedges at these angles, for one that is much wider than deep
		head    { at = neck joint, rows =, lying =, push =, idle = }
		ear     { x, y, z = middle of the right ear, w, h, d = size, out, roll, lean = degrees, cup = how hollow, inner = color, pad = true: stuffed instead of hollow, sq = 3: a tab with round corners instead of a disc }
		arm     { at = right shoulder, rows =, L =, R = turn of the arm, idleL =, idleR = }       rows hang down from the shoulder (y = 0), x = outwards
		leg     { at = right hip, rows =, L =, R = turn of the leg, up = { L =, R = }, roll = { L =, R = } }      rows run towards the viewer (z), y = 0 is the hip. roll = degrees the foot falls to the side
		arm.along, leg.along = true: the studs follow the arm or the leg, otherwise they stay upright
		k       points between two rows, 4 is normal
		tone    function(k, point, normal, key) = brightness or color of the fur, k = result of .shadow. Points in the space of the builder key
		}
		Gives back { body =, head =, armL =, armR =, legL =, legR = } as builders, { Body =, Head =, ArmL = ... } as surfaces and
			.shadow(key)   function for paint: dark where another part of the bear or the floor is close. Points in the space of the builder key. .tone(key) = the same with p.tone
			.on(key, m)    a shape that was drawn on the surface of an arm or a leg, moved to the place in the space of its builder
			.footL, .footR = builders at the hip that look where the soles look, .fall(k) = how far this foot falls to the side: { at = .fall(k) } for everything on the sole ]]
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
		function B.fall(k) return rz(p.leg.roll and p.leg.roll[k] or 0) end
		function B.tone(key) local f = B.shadow(key); return p.tone and function(q, n) return p.tone(f(q, n), q, n, key) end or f end
		local function show(key, name, n, cut)
			if p.hide and p.hide[key] then return end
			cut = cut or {}
			local S = parts[key].S
			for i = 0, #cut - (cut.open and 1 or 0) do
				local at = #cut > 0 and parts[key].turn * CF():Lerp(S.way(cut[i], cut[i + 1]), 0.5) or CF() -- where an arm bends the belt follows it, but only half: more would cut the studs at the ends of the piece
				B[key]:mesh(id .. name .. (i > 0 and i or ""), function() return paint(turned(B.on(key, piece(S, cut[i], cut[i + 1], { n = n, k = p.k, hem = true })), at), seen(B.tone(key), at)) end, fur(key), "Stud", { at = at })
			end
		end

		add("body", p.breath and s:limb("Body", CF(), p.breath) or s, soft(p.body, { push = p.push }), CF())
		for _, k in { "L", "R" } do
			local d = k == "L" and -1 or 1
			local at, turn = CF(p.leg.at * V(d, 1, 1) + V(0, p.leg.up and p.leg.up[k] or 0, 0)), p.leg[k] -- the turn goes into the shape, so the studs stay upright
			B["foot" .. k] = s:turn(at * turn)
			turn *= B.fall(k)
			if p.leg.along then at *= turn; turn = CF() end
			add("leg" .. k, s:turn(at), soft(p.leg.rows, { lying = true, flip = d < 0 }), at, turn)
			at, turn = CF(p.arm.at * V(d, 1, 1)), p.arm[k]
			if p.arm.along then at *= turn; turn = CF() end
			local idle = p.arm["idle" .. k]
			add("arm" .. k, idle and B.body:limb("Arm" .. k, at, idle) or B.body:turn(at), soft(p.arm.rows, { flip = d < 0 }), at, turn)
		end
		add("head", B.body:limb("Head", p.head.at, p.head.idle), soft(p.head.rows, { lying = p.head.lying, push = p.head.push }), p.head.at)
		if p.bodysides then
			local cut = p.bodycut or {}
			for i = 0, #cut do wedges(B.body, id .. ".body" .. (i > 0 and i or ""), p.bodysides, function(o) o.hem = true; return { piece(B.Body, cut[i], cut[i + 1], o) } end, B.tone("body"), fur("body")) end
			B.body:mesh(id .. ".bodyunder", function() return paint(under(B.Body, p.bodysides), B.tone("body")) end, fur("body"), "Flat")
		else show("body", ".body", 40, p.bodycut) end
		show("head", ".head", 36)
		for _, k in { "L", "R" } do show("leg" .. k, ".leg" .. k, 26, p.leg.cut); show("arm" .. k, ".arm" .. k, 24, p.arm.cut) end
		local e = p.ear -- hollow like a small bowl, bent a little around the head
		local function dish(profile, n)
			return warp(G.move(G.lathe(profile, { n = n or 26 }), rx(90)), function(q)
				local x, y, r = q.X, q.Y, sqrt(q.X * q.X + q.Y * q.Y)
				if e.sq and r > 1e-4 then local f = ((abs(x) / r) ^ e.sq + (abs(y) / r) ^ e.sq) ^ (-1 / e.sq); x *= f; y *= f end
				x *= e.w / 2; y *= e.h / 2
				return V(x, y, q.Z - (e.cup or 0.1) * x * x)
			end)
		end
		local d = e.d
		local bowl = { { 0, -0.5 * d }, { 0.5, -0.47 * d }, { 0.8, -0.34 * d }, { 0.95, -0.12 * d }, { 1, 0.1 * d }, { 0.97, 0.3 * d }, { 0.88, 0.44 * d }, { 0.78, 0.46 * d }, { 0.7, 0.36 * d }, { 0.6, 0.1 * d }, { 0, 0 } }
		local inside = { { 0, -0.3 * d }, { 0.69, -0.1 * d }, { 0.71, 0.22 * d }, { 0.5, 0.12 * d }, { 0, 0.08 * d } }
		if e.pad then -- a stuffed pad, the inner color covers the whole front up to the seam
			bowl = { { 0, -0.5 * d }, { 0.5, -0.47 * d }, { 0.8, -0.36 * d }, { 0.95, -0.17 * d }, { 0.99, -0.02 * d }, { 0.9, 0.02 * d }, { 0, 0.02 * d } }
			inside = { { 0, -0.1 * d }, { 0.96, -0.03 * d }, { 1, 0.04 * d }, { 0.95, 0.2 * d }, { 0.8, 0.37 * d }, { 0.5, 0.47 * d }, { 0, 0.5 * d } }
		end
		for i, k in { "L", "R" } do
			local a = i * 2 - 3
			local at, lean = CF(e.x * a, e.y, e.z) * ry((e.out or 0) * a), rz(-(e.roll or 0) * a) * rx(e.lean or 0)
			if e.sq then at *= lean; lean = CF() end -- the studs of a tab follow its edges, those of a round ear stay upright
			B.head:mesh(id .. ".ear" .. k, function() return paint(G.move(dish(bowl), lean), seen(function(q, n) local g = clamp(0.72 + B.Head.near(q) * 0.5, 0.6, 1); return p.tone and p.tone(g, q, n, "ears") or g end, at)) end, fur("ears"), "Stud", { at = at })
			B.head:mesh(id .. ".earin" .. k, function() return paint(G.move(dish(inside, 22), lean), seen(function(q) return e.pad and clamp(0.85 + B.Head.near(q) * 0.3, 0.8, 1) or clamp(0.45 + B.Head.near(q) * 0.55, 0.4, 1) end, at)) end, e.inner, e.mat or "Smooth", { at = at })
		end
		return B
	end
	--[[ a long band that bends, made of n pieces. Every piece is drawn in its own turned space and gets whole studs, in one piece they would be cut.
		fn(p, q) = a point of the band, p = along it, q = across (0..1). o.out = half thickness, o.mid = a point (or function) inside, so the pieces know where outside is, o.nu, o.nv ]]
	local function chain(part, name, n, fn, col, mat, o)
		for i = 0, n - 1 do
			local function bit(p, q) return fn((i + p) / n, q) end
			local x = (bit(0.6, 0.5) - bit(0.4, 0.5)).Unit
			local z = x:Cross(bit(0.5, 0.4) - bit(0.5, 0.6)).Unit
			local at = CFrame.fromMatrix(bit(0.5, 0.5), x, z:Cross(x), z)
			part:mesh(name .. i, function() return turned(G.skin(bit, { nu = o.nu or 2, nv = o.nv or 2, out = o.out, deep = o.out, mid = o.mid }), at) end, col, mat, { at = at, crease = 75 })
		end
	end
	local function pea(d, n) local t = {}; for i = 0, 4 do local a = rad(-90 + 45 * i); t[i + 1] = { cos(a) * d / 2, sin(a) * d / 2 } end; return G.lathe(t, { n = n or 8 }) end -- a very small ball
	-- round glass eyes with a small light in them, left and right of the middle. o.iris = color of a ring around the black
	local function eyes(H, S, id, x, y, d, col, o)
		o = o or {}
		for _, k in { -1, 1 } do
			local at = place(S, S.front, k * x, y, o.lift or d * 0.1).Position
			H:ball(at.X, at.Y, at.Z, d, col, "Glossy")
		end
		if o.iris then H:mesh(id .. ".iris", function() return twin(G.move(ringOf(G.circle(d * 0.4, 18), d * 0.27, d * 0.09, 6), CF(place(S, S.front, x, y, o.lift or d * 0.1).Position))) end, o.iris, "Glossy") end
		H:mesh(id .. ".glint", function()
			local list = {}
			for _, k in { -1, 1 } do
				local at = CF(place(S, S.front, k * x, y, o.lift or d * 0.1).Position) * CF(0, 0, o.iris and d * 0.03 or 0)
				table.insert(list, G.move(G.scale(pea(1, 10), d * 0.32, d * 0.32, d * 0.2), at * CF(-d * 0.17, d * 0.21, d * 0.4)))
				table.insert(list, G.move(G.scale(pea(1, 8), d * 0.14, d * 0.14, d * 0.1), at * CF(d * 0.18, -d * 0.18, d * 0.42)))
			end
			return all(list)
		end, c(244, 244, 240), "Smooth")
	end
	local function threads(S, x0, w, n, r, top, low, j, lift) -- a field of threads side by side around x0. top(x), low(x) = where the thread at x begins and ends, lift = height of a layer below them
		local list = {}
		for i = 1, n do
			local x, pts = lerp(-w, w, (i - 1) / (n - 1)), {}
			for m = 0, j or 4 do local p, q = facing(S, S.front, x0 + x, lerp(low(x), top(x), m / (j or 4))); pts[m + 1] = p + q * (r * 0.9 + (lift or 0)) end
			table.insert(list, cord(pts, r, { n = 5 }))
		end
		return all(list)
	end
	-- a nose stitched from wool: threads side by side. top(x), low(x) = where the thread at x begins and ends
	local function woolnose(H, S, id, w, n, r, top, low, wool, under, lift)
		H:mesh(id .. ".nosebase", function() return G.skin(function(p, q) local x = lerp(-w, w, p) * 0.98; return S.front(x, lerp(low(x), top(x), q)) end, { nu = 10, nv = 6, out = r * 0.7 + (lift or 0), deep = 0.12, mid = S.mid }) end, under, "Smooth", SOFT)
		H:mesh(id .. ".nose", function() return threads(S, 0, w, n, r, top, low, 4, lift) end, wool, "Smooth", SOFT)
	end

	------------------------------------------------------------------------------------------------
	-- THEODORE 1902: slim old teddy with very long arms, long snout and a hump, golden worn mohair, felt soles, red silk bow
	Items.add("theodore1902", { name = "Theodore 1902", family = "Teddies", level = "Common", yaw = 14 }, function(base)
		local s = base:turn(CF(0, 0, -1.8))
		local FUR, WORN, SHADE, FELT, WOOL = c(186, 146, 96), c(204, 168, 118), c(122, 86, 50), c(206, 170, 118), c(40, 31, 31)
		local FADE = Color3.new(FUR.R / WORN.R, FUR.G / WORN.G, FUR.B / WORN.B) -- turns the worn color back into fur
		local B = bear(s, {
			id = "theodore", fur = WORN, breath = "slide y 0.14 4.6 up", bodycut = { 3.4, 8 },
			tone = function(k, q, n, key) -- short worn mohair on the snout and the belly, it fades into the fur
				local worn = 0
				if key == "head" then worn = (q.Z - 3.75 - 0.15 * cos(q.X * 2.2)) / 1.5
				elseif key == "body" and n.Z > 0 then worn = (0.98 - sqrt((q.X / 2.5) ^ 2 + ((q.Y - 6.35) / 4.6) ^ 2) - 0.05 * sin(q.Y * 2.3) - 0.04 * sin(q.X * 3.1 + 1)) / 0.42 end
				return shaded(FADE:Lerp(WHITE, clamp(worn, 0, 1)), k)
			end,
			body = { { 0, 0 }, { 0.45, 2.4, 1.9, 1.8 }, { 2.1, 3.45, 2.85, 2.5 }, { 4.5, 3.75, 3.2, 2.5 }, { 6.9, 3.55, 2.9, 2.3 }, { 9, 3.15, 2.35, 2.75 }, { 10.7, 2.7, 1.9, 3.3 }, { 12, 1.9, 1.4, 2.2 }, { 12.7, 0 } },
			head = { at = CF(0, 12, 0.2) * rx(7) * rz(-3), lying = true, idle = "turn y 8 6; turn z 2.5 6 sine 0.2", rows = {
				{ -3.1, 0, 0, 0, 0, 3.2 }, { -2.65, 1.9, 1.7, 1.7, 0, 3.2 }, { -1.3, 3.05, 2.75, 2.7, 0, 3.1, 2.3, 0.1 }, { 0.3, 3.55, 3.05, 3, 0, 3, 2.4, 0.17 }, { 1.6, 3.3, 2.8, 2.75, 0, 2.85, 2.3, 0.17 },
				{ 2.7, 2.7, 2.2, 2.3, 0, 2.55, 2.2, 0.1 }, { 3.6, 2.1, 1.65, 1.8, 0, 2.2 }, { 4.4, 1.7, 1.35, 1.45, 0, 2.02 }, { 5.05, 1.25, 1.02, 1.1, 0, 1.97 }, { 5.45, 0, 0, 0, 0, 1.97 } } },
			ear = { x = 3, y = 5.6, z = -0.1, w = 2.6, h = 2.75, d = 0.95, out = 24, roll = 34, lean = -6, cup = 0.12, inner = c(150, 110, 66) },
			arm = { at = V(3.3, 11.07, 0.1), along = true, cut = { -9.2, -5.3, -1 }, L = rx(-24) * rz(1.5), R = rx(-24) * rz(-1.5), idleR = "turn x -6 7 hold", rows = {
				{ -11.4, 0, 0, 0, -0.6, 1.1 }, { -10.9, 0.85, 0.65, 0.65, -0.6, 1 }, { -9.65, 1.2, 0.95, 0.95, -0.4, 0.6 }, { -7.95, 1.18, 1.05, 1.05, 0.15, 0.1 }, { -5.75, 1.38, 1.28, 1.28, 0.7, -0.1 }, { -3.35, 1.48, 1.4, 1.4, 0.75, 0 }, { -1.15, 1.4, 1.4, 1.4, 0.3, 0 }, { 0.5, 1.02, 1.12, 1.12, 0, 0 }, { 1.25, 0 } } },
			leg = { at = V(2.5, 1.66, 0.6), along = true, cut = { 0.8, 4.8 }, L = ry(-25), R = ry(28), roll = { R = -55 }, up = { R = 0.02 }, rows = {
				{ -1.3, 0, 0, 0, 0, 0.2 }, { -0.7, 1.25, 1.3, 1.3, 0, 0.1 }, { 1, 1.65, 1.75, 1.65, 0, 0 }, { 3, 1.5, 1.55, 1.5, 0, -0.1 }, { 4.8, 1.2, 1.2, 1.2, 0, -0.35 }, { 6.2, 1.3, 1.9, 1.35, 0, -0.2 }, { 7.2, 1.55, 3.05, 1.6, 0, 0 }, { 7.8, 1.6, 3.3, 1.65, 0, 0 }, { 8.05, 1.48, 3.12, 1.5, 0, 0 } } },
		})
		local body, BS, H, HS = B.body, B.Body, B.head, B.Head
		-- face
		eyes(H, HS, "theodore", 1.2, 4.05, 0.76, EYE)
		woolnose(H, HS, "theodore", 0.64, 11, 0.07, function(x) return 2.76 - 0.26 * (x / 0.64) ^ 4 end, function(x) return 1.76 + 0.5 * abs(x / 0.64) ^ 1.3 end, WOOL, c(24, 17, 17), 0.05)
		local straight = s:check("seams", false, true)
		H:mesh(straight and "theodore.mouth.fake" or "theodore.mouth", function()
			local down = sewn(HS, HS.front, { { 0, 1.78 }, { 0, straight and 1.25 or 1.45 } }, 0.085, { step = 3 })
			if straight then return G.join(down, sewn(HS, HS.front, { { -0.84, 1.25 }, { 0, 1.25 }, { 0.84, 1.25 } }, 0.085)) end
			return G.join(down, twin(sewn(HS, HS.front, { { 0, 1.45 }, { 0.42, 1.12 }, { 0.84, 1.15 } }, 0.085)))
		end, WOOL, "Smooth", SOFT)
		-- seams: over the head, from the ears to the eyes, down the belly and the back with small stitches
		H:mesh("theodore.headseam", function()
			return G.join(run(HS, 8.75, 1.6, 0, 0, 0.055, 28, { n = 5 }), twin(sewn(HS, HS.front, { { 2.75, 5.2 }, { 2.2, 4.85 }, { 1.55, 4.5 } }, 0.045, { n = 4 })))
		end, Items.shade(FUR, 0.7), "Smooth", SOFT)
		body:mesh("theodore.seam", function()
			local list = { run(BS, 8.4, 1.5, 0, 0, 0.065, 26, { n = 5 }), run(BS, 8.4, 1.5, 180, 180, 0.065, 26, { n = 5 }) }
			for i = 0, 6 do local y = 1.85 + i; table.insert(list, sewn(BS, BS.front, { { -0.3, y - 0.13 }, { 0.3, y + 0.13 } }, 0.07, { n = 5, step = 2, lift = 0.05 })) end
			return all(list)
		end, SHADE, "Smooth", SOFT)
		-- claws on the hands and over the toes, felt pads in the palms, felt soles
		local claws = s:check("count", 4, 3)
		for _, k in { "L", "R" } do
			local d, A, L = k == "L" and -1 or 1, B["Arm" .. k], B["Leg" .. k]
			B["arm" .. k]:mesh((claws == 4 and "theodore.claws" or "theodore.claws.fake") .. k, function()
				local list = {}
				for i = 1, claws do local x = lerp(-0.54, 0.54, (i - 1) / (claws - 1)); table.insert(list, sewn(A, A.front, { { -0.8 * d + x * 0.86, -10.95 + 0.25 * abs(x) }, { -0.72 * d + x, -10.3 }, { -0.64 * d + x * 1.08, -9.65 } }, 0.08, { n = 5, step = 3 })) end
				return B.on("arm" .. k, all(list))
			end, WOOL, "Smooth", SOFT)
			B["arm" .. k]:mesh("theodore.palm" .. k, function() local m = B.on("arm" .. k, patch(A, A.back, -0.45 * d, -9.75, 0.78, 1.15, { nu = 8, nv = 8 })); return m end, FELT, "Stud", SOFT)
			local at = CF(0, 0.82, 8.02)
			local fall = B.fall(k)
			B["foot" .. k]:mesh("theodore.sole" .. k, function() return G.extrude(sole(1.28, 2.25, 0.07), 0.3, { bevel = 0.08 }) end, FELT, "Stud", { at = fall * at })
			B["foot" .. k]:mesh("theodore.solerim" .. k, function() return ringOf(sole(1.33, 2.3, 0.07), 0.05, 0.045) end, SHADE, "Smooth", { at = fall * at, crease = 75 })
			B["foot" .. k]:mesh("theodore.toes" .. k, function()
				local list = {}
				for i = 1, 4 do local a = lerp(-33, 33, (i - 1) / 3); table.insert(list, run(L, 7.3, 8.6, a, a, 0.09, 5, { n = 5 })) end
				return all(list)
			end, WOOL, "Smooth", { at = fall, crease = 75 })
		end
		-- name on the right sole
		local name = s:check("label", "THEODORE", "THEODOR")
		B.footR:mesh(name == "THEODORE" and "theodore.name" or "theodore.name.fake", function() return word(name, name == "THEODORE" and 4 or 3.55, 0.85, 0.07, { gap = 0.5 }) end, WOOL, "Smooth", { at = B.fall("R") * CF(0.02, 0.82, 8.2) * rz(90) })
		-- silk bow: ribbon around the neck, two loops, two ends, a knot
		local SILK = s:check("color", c(178, 16, 26), c(240, 110, 160))
		local at = CF(0, 11.05, 2.05) * rx(-12)
		body:mesh("theodore.ribbon", function() return cover(BS, BS.find(11.25), BS.find(12.05), 0, 360, { nu = 36, nv = 3, out = 0.1, deep = 0.12 }) end, SILK, "Glossy", SOFT)
		body:mesh("theodore.loops", bowloops, SILK, "Gloss", { at = at, crease = 60 })
		for _, d in { -1, 1 } do -- the two ends. Each one is drawn upright and hangs turned, so its studs run down the ribbon
			local lean = rz(23.5 * d)
			body:mesh("theodore.end" .. (d < 0 and "L" or "R"), function()
				local function tail(p, q)
					local v = 2 * q - 1
					local w = 0.24 + 0.36 * p ^ 0.7
					local y = -3.1 * p + 0.35 * abs(v) * -p ^ 6 + 0.3 * p ^ 6
					return V(d * (0.12 + 1.35 * p ^ 0.9 + v * w * 0.95), y + v * w * 0.35, 0.1 + 0.22 * sin(p * pi * 1.6) + 0.07 * cos(v * pi * 1.5) * (1 - p * 0.6) + 0.35 * p)
				end
				return turned(G.skin(tail, { nu = 12, nv = 8, out = 0.05, deep = 0.05, mid = V(0, 0, -4) }), lean)
			end, SILK, "Gloss", { at = at * lean, crease = 60 })
		end
		body:mesh("theodore.knot", function() return G.scale(G.super(3, 2.6, { n = 10 }), 0.8, 1.1, 0.5) end, Items.shade(SILK, 0.88), "Gloss", { at = at * CF(0, 0, 0.44), crease = 60 })
	end)

	------------------------------------------------------------------------------------------------
	-- FARNEL FLYER: thick round pilot bear, leather helmet with open ear flaps, goggles on the forehead, leather jacket with four patches
	Items.add("farnelflyer", { name = "Farnel Flyer", family = "Teddies", level = "Rare", yaw = -12 }, function(base)
		local s = base:turn(CF(0, 0, -2.2))
		local FUR, SHORT, SOLE = c(212, 160, 98), c(226, 182, 126), c(208, 166, 112)
		local JACKET, HELMET, DARK, SUEDE = c(94, 61, 43), c(102, 70, 51), c(56, 37, 29), c(186, 132, 78)
		local BLACK, GOLD, STEEL, SILK, BACK = c(32, 27, 28), c(214, 164, 62), c(126, 120, 118), c(232, 228, 218), c(242, 226, 198) -- the scarf on the back hangs in the shade, there white turns blue
		local FADE = Color3.new(FUR.R / SHORT.R, FUR.G / SHORT.G, FUR.B / SHORT.B) -- turns the short fur of the snout back into the long one
		local B = bear(s, {
			id = "farnel", fur = { body = FUR, head = SHORT }, k = 3, hide = { body = true, armL = true, armR = true },
			tone = function(k, q, _, key) return key == "head" and shaded(FADE:Lerp(WHITE, clamp((q.Z - 4.5 - 0.15 * cos(q.X * 2)) / 1.5, 0, 1)), k) or k end,
			body = { { 0, 0 }, { 0.5, 3.1, 2.7, 2.6 }, { 2, 4.5, 3.9, 3.9 }, { 4.5, 4.9, 4.2, 4.2 }, { 7, 4.6, 3.9, 4 }, { 9.4, 4.3, 3.4, 3.6 }, { 11, 2.9, 2.5, 2.7 }, { 12, 0 } },
			head = { at = CF(0, 10.7, 0.2) * rx(-3), lying = true, idle = "turn y 7 6; turn x 2 6 sine 0.3", rows = {
				{ -4.3, 0, 0, 0, 0, 4.1 }, { -3.7, 2.4, 2.3, 2.2, 0, 4.1 }, { -2.2, 3.85, 3.7, 3.5, 0, 4.1, 2.2 }, { -0.2, 4.4, 4.2, 4, 0, 4.1, 2.3 }, { 1.7, 4.3, 3.95, 3.85, 0, 4, 2.35, -0.05 },
				{ 3, 3.7, 3.2, 3.3, 0, 3.65, 2.3, -0.06 }, { 4, 2.95, 2.3, 2.5, 0, 3.05, 2.2 }, { 5.2, 2.4, 1.75, 1.95, 0, 2.6 }, { 6.2, 1.85, 1.4, 1.5, 0, 2.45 }, { 6.8, 0, 0, 0, 0, 2.45 } } },
			ear = { x = 5.05, y = 5.5, z = -0.4, w = 4.1, h = 4.6, d = 1.35, out = 24, roll = 16, lean = -4, cup = 0.1, inner = Items.shade(FUR, 0.88), mat = "Stud" },
			arm = { at = V(4.75, 9.9, 0), L = ry(-29) * rx(-54), R = ry(35) * rx(-53), rows = {
				{ -6.9, 0 }, { -6.45, 1.25, 1.2, 1.2 }, { -5.4, 1.95, 1.9, 1.9 }, { -4, 2.1, 2.05, 2.05 }, { -2.6, 1.8, 1.75, 1.75 }, { -1, 1.6 }, { 0.6, 1.4 }, { 1.4, 0 } } },
			leg = { at = V(2.35, 2.62, 0.4), along = true, cut = { 5, 8.42, open = true }, L = ry(-3), R = ry(3), roll = { L = 7, R = -9 }, rows = {
				{ -1.4, 0 }, { -0.8, 1.6, 1.6, 1.5 }, { 0.8, 2.3, 2.3, 2.2 }, { 3, 2.4, 2.35, 2.3 }, { 5, 2.35, 2.35, 2.3 }, { 6.3, 2.5, 3, 2.42 }, { 7.3, 2.55, 3.4, 2.48 }, { 8.1, 2.2, 3, 2.15 }, { 8.6, 1.35, 1.95, 1.35 }, { 8.85, 0 } } },
		})
		local body, BS, H, HS = B.body, B.Body, B.head, B.Head
		local dim = B.shadow("body")
		body:mesh("farnel.body", function() return paint(BS.mesh({ n = 30, k = 3, r1 = BS.find(6) }), dim) end, FUR, "Stud")
		body:mesh("farnel.tail", function() return G.scale(G.super(2, 2, { n = 9 }), 2.3, 2.3, 2.3) end, FUR, "Stud", { at = CF(0, 2.35, -4.4) })

		-- jacket: its own slightly bigger hull
		local J = soft({ { 5.1, 5.25, 4.4, 4.45, 0, 0, 2.4 }, { 7.3, 5.2, 4.3, 4.35, 0, 0, 2.6 }, { 9.5, 4.85, 3.85, 4, 0, 0, 2.7 }, { 11.1, 3.7, 3, 3.2, 0, 0, 2.3 }, { 11.9, 2.6, 2.2, 2.4, 0, 0, 2 } })
		body:mesh("farnel.jacket", function() return paint(J.mesh({ n = 40, k = 3 }), dim) end, JACKET, "Stud")
		body:mesh("farnel.waist", function() -- knitted band. A closed disc and no ring, so one row of small studs runs around it like a belt
			local list = {}
			for j = 0, 2 do
				list[j + 1] = {}
				for i = 1, 66 do
					local at = spot(J, lerp(1.02, J.find(5.9), j / 2), 360 * i / 66)
					list[j + 1][i] = at.Position + at.ZVector * (0.26 + 0.04 * cos(2 * pi * i / 3) * sin(pi * j / 2) - 0.06 * j)
				end
			end
			return G.loft(list)
		end, DARK, "Smooth", { crease = 50 })
		local function collar(p, q, lift) -- lies down on the back, stands off a little in front
			local a = lerp(12 + 22 * q, 348 - 22 * q, p)
			local far = abs(a - 180) / 180 -- 0 = back, 1 = front
			local at = spot(J, J.find(lerp(11.85, 10.1 - 0.3 * far ^ 5, q)), a)
			return at.Position + at.ZVector * (0.12 + (0.16 + 0.26 * far ^ 3) * q + (lift or 0))
		end
		chain(body, "farnel.collar", 16, collar, Items.shade(JACKET, 0.86), "Smooth", { out = 0.13, mid = J.mid, nu = 3, nv = 3 })
		body:mesh("farnel.collarseam", function() local pts = {}; for i = 0, 36 do pts[i + 1] = collar(lerp(0.02, 0.98, i / 36), 0.9, 0.14) end; return cord(pts, 0.04, { n = 4 }) end, c(168, 120, 78), "Smooth", SOFT)
		-- white silk scarf in the neck, one end flutters on the back
		body:mesh("farnel.scarf", function()
			return G.skin(function(p, q)
				local x = lerp(-1, 1, p)
				return J.front(x * (1.75 * (1 - q) + 0.12), lerp(11.6, 8.95, q)) + V(0, 0, 0.1 + 0.3 * (1 - x * x) * (1 - q * 0.6) + 0.1 * cos(x * pi * 3.5) * (1 - q))
			end, { nu = 15, nv = 5, out = 0.05, deep = 0.1, mid = J.mid })
		end, SILK, "Gloss", { crease = 60 })
		body:mesh("farnel.neck", function() -- also a closed disc
			local list, t = {}, J.find(11.3)
			for j = 0, 2 do
				list[j + 1] = {}
				for i = 1, 30 do local p = J.at(t, 12 * i); list[j + 1][i] = p + V(p.X, 0, p.Z).Unit * (j == 1 and 0.36 or 0.24) + V(0, 0.42 * j - 0.32, 0) end
			end
			return G.loft(list)
		end, SILK, "Gloss", { crease = 60 })
		local tail = body:limb("Scarf", CF(-1.5, 11, -3.5), "turn x 9 2.2 up; turn z 3 2.2")
		tail:mesh("farnel.scarfend", function()
			return G.skin(function(p, q) local x = 2 * p - 1; return V(x * (0.9 + 0.2 * q) - 0.5 * q, -3.2 * q, -1.75 * sqrt(q) - 0.14 * (1 - cos(q * pi * 2.6)) + 0.16 * cos(x * pi * 2) * min(1, q * 3)) end, { nu = 12, nv = 8, out = 0.06, deep = 0.06, mid = V(0, -2, 40) })
		end, BACK, "Gloss", { crease = 60 })
		tail:mesh("farnel.fringe", function() local list = {}; for i = 0, 6 do local x = -1.42 + i * 0.31; table.insert(list, cord({ V(x, -3.1, -1.85), V(x * 1.04, -3.55, -1.78), V(x * 1.08, -4, -1.84) }, 0.1, { n = 5 })) end; return all(list) end, Items.shade(BACK, 0.9), "Smooth")

		-- zipper, straight down the middle. The fake one runs down beside it, there the left pocket and the round patch make room
		local zx = s:check("seams", 0, -1.55)
		local wrong = zx ~= 0 and ".fake" or ""
		body:mesh("farnel.tape" .. wrong, function() return G.skin(function(p, q) return J.front(zx + lerp(-0.4, 0.4, p), lerp(9.1, 5.85, q)) end, { nu = 3, nv = 10, out = 0.13, deep = 0.1, mid = J.mid }) end, BLACK, "Smooth")
		body:mesh("farnel.teeth" .. wrong, function()
			local list = {}
			for i = 0, 10 do table.insert(list, G.move(G.cube(0.24, 0.1, 0.16), place(J, J.front, zx + (i % 2 == 0 and -0.1 or 0.1), lerp(7.3, 6, i / 10), 0.16))) end
			return all(list)
		end, STEEL, "Smooth")
		body:mesh("farnel.puller", function()
			return G.join(G.move(G.scale(G.super(3.5, 3.5, { n = 7 }), 0.62, 0.72, 0.42), CF(0, 0.1, 0.05)), G.move(G.frame(G.roundRect(0.56, 1.25, 0.2, 3), G.roundRect(0.26, 0.5, 0.1, 3), 0.14, { bevel = 0.03 }), CF(0, -0.75, 0.16) * rx(-6)))
		end, c(112, 110, 116), "Chrome", { at = place(J, J.front, zx, 8.8, 0.22), crease = 40 })
		body:mesh("farnel.edges", function() return twin(sewn(J, J.front, { { 0.12, 9 }, { 0.75, 9.95 }, { 1.8, 11.4 } }, 0.15, { lift = 0.16, n = 6 })) end, BLACK, "Smooth", SOFT)

		-- two chest pockets with flap and gold button
		local function pair(fn) return G.join(fn(2.55), mirror(fn(wrong and wrong ~= "" and 3.3 or 2.55))) end
		for i, k in { "L" .. wrong, "R" } do -- the pocket ends under its flap, so the row of studs on it can be seen
			local x = i == 1 and -(wrong == "" and 2.55 or 3.3) or 2.55
			local low, high = place(J, J.front, x, 6.85), place(J, J.front, x, 7.95)
			body:mesh("farnel.pocket" .. k, function() return turned(patch(J, J.front, x, 6.85, 1.25, 0.75, { sq = true, nu = 6, nv = 4, out = 0.14 }), low) end, Items.shade(JACKET, 1.08), "Smooth", { at = low })
			body:mesh("farnel.flap" .. k, function()
				return turned(G.skin(function(p, q) local u = 2 * p - 1; return J.front(x + u * 1.34, lerp(8.55, 7.5 - 0.32 * (1 - abs(u)), q)) end, { nu = 8, nv = 4, out = 0.27, deep = 0.1, mid = J.mid }), high)
			end, Items.shade(JACKET, 0.9), "Smooth", { at = high })
		end
		body:mesh("farnel.buttons" .. wrong, function() return pair(function(x) return G.move(G.scale(G.super(2.4, 2, { n = 7 }), 0.62, 0.62, 0.34), place(J, J.front, x, 7.62, 0.32)) end) end, GOLD, "Gloss")

		body:mesh("farnel.stitches" .. wrong, function() -- light thread along the pockets, their flaps and over the back
			return G.join(pair(function(m) return sewn(J, J.front, { { m - 1.13, 7.05 }, { m - 1.13, 6.22 }, { m, 6.2 }, { m + 1.11, 6.22 }, { m + 1.13, 7.05 } }, 0.04, { lift = 0.17, n = 4, step = 3 }) end),
				pair(function(m) return sewn(J, J.front, { { m - 1.2, 7.62 }, { m, 7.32 }, { m + 1.21, 7.62 } }, 0.04, { lift = 0.3, n = 4, step = 3 }) end),
				sewn(J, J.back, { { -4.2, 9.5 }, { -2, 9.1 }, { 0, 9 }, { 2, 9.1 }, { 4.2, 9.5 } }, 0.05, { lift = 0.05, n = 4 }), sewn(J, J.back, { { 0, 9 }, { 0, 7.4 }, { 0, 6 } }, 0.05, { lift = 0.05, n = 4 }))
		end, c(168, 120, 78), "Smooth", SOFT)

		-- four patches: name strip, propeller on the other chest side and on both sleeves
		local name = s:check("label", "FARNEL", "FARMEL")
		local nx, ny, turn = 2.31, 9.24, 3 -- between the edge of the zipper and the sleeve
		body:mesh("farnel.strip", function() return patch(J, J.front, nx, ny, 1.64, 0.66, { sq = true, turn = turn, nu = 9, nv = 3, out = 0.17 }) end, BLACK, "Smooth")
		body:mesh(name == "FARNEL" and "farnel.name" or "farnel.name.fake", function()
			return G.join(rim(J, J.front, nx, ny, G.roundRect(3.08, 1.14, 0.1, 1), 0.05, { turn = turn, lift = 0.18, n = 4 }), onto(word(name, 2.72, 0.74, 0.072), J, J.front, nx, ny, { turn = turn, lift = 0.2 }))
		end, GOLD, "Smooth")
		local function badge(b, at)
			b:mesh("farnel.badge", function() return G.move(G.lathe({ { 0, -0.13 }, { 0.94, -0.13 }, { 1, -0.06 }, { 1, 0.06 }, { 0.86, 0.13 }, { 0.45, 0.19 }, { 0, 0.21 } }, { n = 20 }), rx(90)) end, c(34, 42, 62), "Flat", { at = at })
			b:mesh("farnel.propeller", function()
				local list = { ringOf(G.circle(0.94, 20), 0.12, 0.08, 4), G.move(G.scale(pea(1), 0.36, 0.36, 0.36), CF(0, 0, 0.22)) }
				for i = 0, 1 do table.insert(list, G.move(G.extrude({ { -0.07, 0.05 }, { -0.13, 0.22 }, { -0.2, 0.45 }, { -0.16, 0.66 }, { -0.03, 0.78 }, { 0.09, 0.72 }, { 0.14, 0.5 }, { 0.12, 0.25 }, { 0.07, 0.05 } }, 0.09), rz(180 * i + 40) * CF(0, 0, 0.21) * ry(16))) end -- two wide blades: three thin ones in a ring look like the badge of a car maker
				return all(list)
			end, GOLD, "Smooth", { at = at, crease = 40 })
		end
		if s:check("count", 4, 3) == 4 then badge(body, place(J, J.front, wrong == "" and -2.3 or -2.95, 9.6, 0.1)) end

		-- arms: thick fur paws, short puffed sleeves with gathered cuffs
		local U = soft({ { -3.3, 1.8 }, { -2.85, 2.1 }, { -1.8, 2.2 }, { -0.5, 2 }, { 0.7, 1.65 }, { 1.5, 1 }, { 1.9, 0 } })
		for _, k in { "L", "R" } do
			local b, A, d, turnA = B["arm" .. k], B["Arm" .. k], k == "L" and -1 or 1, k == "L" and ry(-29) * rx(-54) or ry(35) * rx(-53)
			local shade = B.shadow("arm" .. k)
			b:mesh("farnel.paw" .. k, function() return paint(B.on("arm" .. k, A.mesh({ n = 24, k = 3, r1 = A.find(-2.5) })), shade) end, FUR, "Stud")
			for i = 1, 2 do b:mesh("farnel.sleeve" .. k .. i, function() return paint(piece(U, i == 2 and 0.6, i == 1 and 0.6, { n = 24, k = 3, hem = true }), seen(shade, turnA)) end, JACKET, "Stud", { at = turnA }) end
			b:mesh("farnel.cuff" .. k, function()
				return B.on("arm" .. k, G.skin(function(p, q)
					local a = 2 * pi * p
					local r = 2 + 0.13 * cos(a * 10) + 0.16 * sin(q * pi)
					return V(sin(a) * r, lerp(-3.6, -2.8, q), cos(a) * r)
				end, { nu = 60, nv = 2, out = 0.05, deep = 0.2, mid = function(p) return V(0, p.Y, 0) end }))
			end, DARK, "Smooth", { crease = 80 })
			local pad = turnA * place(A, A.back, 0, -5.1)
			b:mesh("farnel.pad" .. k, function() return turned(B.on("arm" .. k, patch(A, A.back, 0, -5.1, 0.9, 0.85, { nu = 6, nv = 6, out = 0.05 })), pad) end, SOLE, "Smooth", { at = pad })
			badge(b, level(turnA * spot(U, U.find(-1.75), -24 * d, 0.1)))
		end

		-- feet: soft soles with three claw lines. The sole is the end of the leg itself, a little higher than the fur around it
		for _, k in { "L", "R" } do
			local L, b, d = B["Leg" .. k], B["leg" .. k], k == "L" and -1 or 1
			b:mesh("farnel.sole" .. k, function()
				local t, list = L.find(8.42), {}
				for i = -1, 5 do
					list[i + 2] = {}
					for j = 1, 26 do list[i + 2][j] = L.at(lerp(t, L.n, max(i, 0) / 5), 360 * (j - 1) / 26) + V(0, 0, i < 0 and -0.1 or 0.1) end
				end
				return G.loft(list)
			end, SOLE, "Smooth", SOFT)
			b:mesh("farnel.claws" .. k, function()
				local list = {}
				for i = -1, 1 do table.insert(list, sewn(L, L.front, { { i * 0.95 + 0.12 * d, 2.8 - abs(i) * 0.3 }, { i * 0.92 + 0.08 * d, 2 - abs(i) * 0.2 }, { i * 0.82 + 0.02 * d, 1.1 - abs(i) * 0.1 } }, 0.115, { n = 5, step = 4, lift = 0.14 })) end
				return all(list)
			end, BLACK, "Smooth", SOFT)
		end

		-- face: amber glass eyes, big black nose, a soft smile
		eyes(H, HS, "farnel", 2.3, 4.3, 1.08, EYE, { iris = c(190, 104, 26), lift = 0.2 })
		H:mesh("farnel.nose", function()
			return warp(G.scale(G.super(2.5, 2.3, { n = 10 }), 2.35, 1.95, 1.3), function(q) return V(q.X * (1 + 0.24 * q.Y), q.Y + 0.1 * (q.X / 1.2) ^ 2, q.Z) end)
		end, BLACK, "Flat", { at = CF(0, 2.72, 6.38) * rx(-8) })
		H:mesh("farnel.shine", function() return G.scale(G.super(2, 2, { n = 7 }), 0.7, 0.26, 0.16) end, c(120, 112, 116), "Smooth", { at = CF(-0.34, 3.37, 6.9) * rx(-38) * rz(6) })
		H:mesh("farnel.mouth", function()
			return G.join(sewn(HS, HS.front, { { 0, 1.85 }, { 0, 1.42 } }, 0.1, { step = 3 }), twin(sewn(HS, HS.front, { { 0, 1.42 }, { 0.5, 1.12 }, { 1.05, 1.32 } }, 0.1)))
		end, BLACK, "Smooth", SOFT)

		-- leather helmet: open around the face, a gap of fur at the nape, wide flaps that hang open
		local function edge(a) a = abs(a); return a < 95 and lerp(2.5, 1, (a / 95) ^ 1.5) or lerp(1, -0.3, (a - 95) / 85) end
		local hem = {}
		local function low(a) -- the front or lower border of the leather at this angle. It climbs slowly from under the flaps to the nape, with a jump the leather would get creases there
			local key = floor(a * 10 + 0.5)
			if not hem[key] then
				local t1 = HS.find(edge(a))
				local t = 1.05
				while t < t1 and HS.at(t, a).Y > 1.7 do t += 0.04 end
				local t0 = t - 0.04
				for _ = 1, 8 do local m = (t0 + t) / 2; if HS.at(m, a).Y > 1.7 then t0 = m else t = m end end
				local k = clamp((abs(a) - 104) / 52, 0, 1)
				hem[key] = lerp(t1, min(t, t1), k * k * (3 - 2 * k))
			end
			return hem[key]
		end
		local dark, ear = B.shadow("head"), V(4.3, 5.4, -0.4)
		H:mesh("farnel.helmet", function()
			return paint(cover(HS, 1.02, low, -180, 180, { nu = 38, nv = 10, out = 0.27, deep = 0.05 }), function(q, n) return dark(q, n) * clamp(0.35 + (V(abs(q.X), q.Y, q.Z) - ear).Magnitude * 0.25, 0.6, 1) end)
		end, HELMET, "Stud")
		H:mesh("farnel.piping", function()
			local pts = {}
			for i = 1, 45 do local a = -180 + 8 * i; local at = spot(HS, low(a), a); pts[i] = at.Position + at.ZVector * 0.2 end
			return G.join(G.tube(pts, 0.19, { n = 5, closed = true }), run(HS, low(0), 1.02, 0, 0, 0.1, 12, { lift = 0.29, n = 4 }), run(HS, 1.02, low(180), 180, 180, 0.1, 5, { lift = 0.29, n = 5 }), cord(belt(HS, function() return 2.35 end, 121, 239, 12, 0.3), 0.1, { n = 4 }))
		end, DARK, "Smooth", SOFT)
		local function flap(p, q)
			local r = V(3.95, 3.7, -2.1):Lerp(V(4.4, 5.7, 1.15), p):Lerp(V(3.2, 1.25, -2.4):Lerp(V(6.75, 0.1, 3.9), p), q)
			local k = 0.24 * (p * q) ^ 5
			r = r:Lerp(V(4.9, 2.7, 0.4), k)
			return r + V(0.45, 0, -0.25) * sin(pi * p) * sin(pi * q) + V(0.35, 0.1, 0) * q ^ 3 * p
		end
		local LEATHER = Color3.new(HELMET.R / SUEDE.R, HELMET.G / SUEDE.G, HELMET.B / SUEDE.B)
		H:mesh("farnel.flapsides", function() -- leather outside, suede inside
			return paint(twin(G.skin(flap, { nu = 7, nv = 7, out = 0.12, deep = 0.12, mid = V(0, 3, 0.5) })), function(q, n) return (n:Dot(V(q.X, 0, q.Z - 0.5)) > 0) and LEATHER or WHITE end, 40)
		end, SUEDE, "Smooth")
		H:mesh("farnel.flapedge", function()
			local pts = {}
			for i = 0, 9 do table.insert(pts, flap(1, i / 9)) end
			for i = 1, 8 do table.insert(pts, flap(1 - i / 8, 1)) end
			return twin(cord(pts, 0.19, { n = 6 }))
		end, DARK, "Smooth", SOFT)
		-- straps, the right one with a steel buckle. They end above the paws: the head turns and must not drag them through
		for i, pts in { { V(6.35, 1.15, 2.9), V(7.05, 0.15, 3.75), V(7.45, -0.95, 4.25) }, { V(-6.35, 1.15, 2.9), V(-7.05, -0.25, 3.8), V(-7.55, -1.3, 3.95) } } do
			local way, side = through(pts, 6), V(i == 1 and 0.35 or -0.35, 0.25, -0.9).Unit
			chain(H, "farnel.strap" .. (i == 1 and "R" or "L"), 3, function(p, q)
				local k = clamp(p, 0, 1) * 12
				local j = min(floor(k), 11)
				return way[j + 1]:Lerp(way[j + 2], k - j) + side * (0.72 * (q - 0.5))
			end, DARK, "Smooth", { out = 0.07, mid = V(0, 0, 0) })
		end
		H:mesh("farnel.buckle", function() return G.join(G.frame(G.roundRect(1.15, 0.95, 0.2, 3), G.roundRect(0.78, 0.58, 0.1, 3), 0.17, { bevel = 0.04 }), G.move(G.cube(0.1, 0.8, 0.12), CF(0, 0, 0.1))) end, c(122, 120, 126), "Chrome", { at = CF(7.5, -1.1, 4.27) * ry(46) * rz(-20), crease = 40 })

		-- goggles, pushed up on the forehead, their band runs around the helmet
		local GLASS = s:check("color", c(244, 150, 30), c(44, 116, 220))
		local frames = {}
		for i, d in { -1, 1 } do frames[i] = place(HS, HS.front, 1.9 * d, 6.45, 0.36) * rx(12) * rz(-7 * d) end
		H:mesh("farnel.goggles", function()
			local list = { cord(through({ (frames[1] * CF(1.45, 0.15, 0.1)).Position, place(HS, HS.front, 0, 6.95, 0.42).Position, (frames[2] * CF(-1.45, 0.15, 0.1)).Position }, 4), 0.25, { n = 7 }) }
			for i = 1, 2 do table.insert(list, G.move(G.frame(G.roundRect(3.2, 1.95, 0.75, 4), G.roundRect(2.5, 1.25, 0.48, 4), 0.85, { bevel = 0.14 }), frames[i])) end
			return all(list)
		end, BLACK, "Flat", { crease = 50 })
		chain(H, "farnel.band", 18, function(p, q) local a = lerp(62, 298, p); return belt(HS, function(_, z) return 6.68 - 0.86 * q + z * 0.08 end, a, a, 1, 0.33)[1] end, BLACK, "Smooth", { out = 0.11, mid = HS.mid })
		for i = 1, 2 do
			H:mesh("farnel.lens", function() return G.extrude(G.roundRect(2.6, 1.35, 0.48, 4), 0.3, { bevel = 0.08 }) end, GLASS, "Glossy", { at = frames[i] * CF(0, 0, 0.08) })
			H:mesh("farnel.streak", function() return G.join(G.move(G.extrude({ { -0.12, -0.52 }, { 0.12, -0.52 }, { 0.4, 0.52 }, { 0.12, 0.52 } }, 0.1), CF(-0.5, 0, 0)), G.move(G.extrude({ { -0.05, -0.52 }, { 0.05, -0.52 }, { 0.3, 0.52 }, { 0.2, 0.52 } }, 0.1), CF(-0.12, 0, 0))) end, GLASS:Lerp(WHITE, 0.5), "Smooth", { at = frames[i] * CF(0, 0, 0.24) })
			local flash = H:limb("Flash" .. i, frames[i] * CF(-1.42, 0, 0.31), "slide x 2.84 6 pulse")
			flash:mesh("farnel.flash", function() return G.cube(0.15, 0.8, 0.05) end, c(255, 250, 236), "Neon")
		end
	end)

	------------------------------------------------------------------------------------------------
	-- BUILD-IT BEAR: sewn from scraps, egg-shaped head with a linen forehead, pear belly with nine squares, arms open for a hug, card tag at the ear
	Items.add("builditbear", { name = "Build-It Bear", family = "Teddies", level = "Epic", yaw = 8 }, function(base)
		local s = base:turn(CF(0, 0, -1.8))
		local BLUE, RED, SUN, TEAL, CREAM = c(48, 92, 154), c(188, 52, 50), c(226, 172, 72), c(70, 150, 138), c(222, 208, 180)
		local NAVY, SKY, LINEN, BROWN, CARD = c(38, 40, 74), c(124, 170, 212), c(172, 184, 184), c(62, 38, 30), c(170, 124, 82)
		local INSIDE = s:check("color", c(92, 158, 62), c(48, 104, 224))
		local B = bear(s, {
			id = "buildit", fur = { body = BLUE, ears = LINEN }, k = 3, hide = { body = true, head = true, armL = true, armR = true, legL = true, legR = true },
			body = { { 0, 0 }, { 0.45, 3.3, 2.9, 2.7 }, { 1.7, 4.45, 4, 3.6 }, { 3.8, 4.85, 4.4, 3.8 }, { 6, 4.5, 4, 3.45 }, { 8, 3.65, 3.2, 2.85 }, { 9.7, 2.6, 2.2, 2.2 }, { 10.7, 1.8, 1.5, 1.6 }, { 11.2, 0 } },
			head = { at = CF(0, 10.1, 0) * rz(4), idle = "turn z 5 5; turn y 5 5 sine 0.25", push = function(x, y) return 1.05 * math.exp(-(x / 1.5) ^ 2 - ((y - 1.8) / 1.35) ^ 2) end, rows = {
				{ 0.1, 0 }, { 0.5, 1.5, 2.25, 1.55 }, { 1.5, 2.45, 2.95, 2.3 }, { 2.9, 3.15, 3.25, 2.75 }, { 4.3, 3.42, 3.35, 3.05 }, { 5.6, 3.4, 3.2, 3.05 }, { 6.95, 2.98, 2.65, 2.7 }, { 7.85, 1.85, 1.6, 1.75 }, { 8.25, 0 } } },
			ear = { x = 3.3, y = 6.6, z = -0.1, w = 3.3, h = 3.3, d = 1.6, out = 10, roll = 72, lean = 0, cup = 0.05, inner = INSIDE, mat = "Stud", pad = true, sq = 3 },
			arm = { at = V(1.6, 9.75, 0), along = true, L = ry(14) * rz(-45), R = ry(-14) * rz(49), idleL = "turn z -8 4 up; turn y 9 4 up", idleR = "turn z 8 4 up; turn y -9 4 up", rows = {
				{ -9.4, 0 }, { -8.95, 1.05 }, { -7.8, 1.62 }, { -5.7, 1.78, 1.6, 1.6, 0.35 }, { -3.4, 1.64, 1.48, 1.48, 0.5 }, { -1.3, 1.35, 1.3, 1.3, 0.25 }, { 0.2, 1.05 }, { 0.95, 0 } } },
			leg = { at = V(2.5, 2.1, 0.5), along = true, L = CF(-0.7, 0, 0) * ry(-14), R = ry(25), roll = { L = -48, R = 30 }, rows = {
				{ -1.1, 0 }, { -0.5, 1.3 }, { 1.2, 1.65, 1.65, 1.6 }, { 3.3, 1.65, 1.7, 1.62 }, { 4.8, 1.85, 2.35, 1.72 }, { 6, 2.15, 3.2, 1.88 }, { 6.8, 2.2, 3.45, 1.95 }, { 7.1, 2.1, 3.3, 1.85 } } },
		})
		local body, BS, H, HS = B.body, B.Body, B.head, B.Head
		local function cloth(key, name, col, pieces, cuts) -- fabric for a list of pieces. key = part of the bear, cuts = angles for wedges
			if cuts then wedges(B[key], "buildit." .. name, cuts, pieces, B.shadow(key), col) else B[key]:mesh("buildit." .. name, function() return paint(all(pieces()), B.shadow(key)) end, col, "Stud") end
		end
		local function stripes(S, from, to, first, n, o) -- every second stripe, each 1 wide. first = 0 or 1. o.cut = true: begins exactly at from
			local list = {}
			for i = first, n, 2 do table.insert(list, piece(S, (i > 0 or o.cut) and from + i, i < n and from + i + 1 or to, o)) end
			return list
		end
		local function ring(S, y, r) local pts, t = {}, S.find(y); for i = 1, 16 do pts[i] = S.at(t, 22.5 * i) end; return G.tube(pts, r, { n = 5, closed = true }) end
		local function dot(S, on, x, y, d, lift) return G.move(G.scale(pea(1, 8), d, d, 0.12), place(S, on, x, y, lift)) end

		-- belly and back
		local function whole(o) return { BS.mesh(o) } end
		cloth("body", "bellyL", BLUE, whole, { -100, -45, 0 })
		cloth("body", "bellyR", CREAM, whole, { 0, 45, 100 })
		cloth("body", "backL", SUN, whole, { 180, 225, 260 })
		cloth("body", "backR", RED, whole, { 100, 135, 180 })
		body:mesh("buildit.seams", function()
			return G.join(run(BS, 1.6, BS.find(10.5), 180, 180, 0.08, 18, { n = 5 }), run(BS, BS.find(8.1), BS.find(10), 0, 0, 0.08, 5, { n = 5 }), run(BS, 1.6, BS.find(10.4), 100, 100, 0.07, 14, { n = 4 }), run(BS, 1.6, BS.find(10.4), 260, 260, 0.07, 14, { n = 4 }))
		end, NAVY, "Smooth", SOFT)
		-- two strips on the back, sewn on as an X
		for i, col in { CREAM, TEAL } do
			local turn = i == 1 and 38 or -38
			local at = place(BS, BS.back, 0, 5.6, 0, -turn)
			body:mesh("buildit.strip" .. i, function() return turned(patch(BS, BS.back, 0, 5.6, 2.9, 0.62, { sq = true, turn = turn, nu = 10, nv = 3, out = 0.05 + i * 0.12 }), at) end, col, "Smooth", { at = at })
		end
		body:mesh("buildit.stripseam", function()
			local list = {}
			for i = 1, 2 do table.insert(list, rim(BS, BS.back, 0, 5.6, G.roundRect(5.5, 0.94, 0.06, 1), 0.05, { turn = i == 1 and 38 or -38, lift = 0.07 + i * 0.12, n = 4, long = 0.8 })) end
			return all(list)
		end, NAVY, "Smooth", SOFT)

		-- nine squares on the belly, turned a little, every neighbor another color. The fake one has a long piece in the middle row
		local TURN, GY, SIZE = -6, 5.25, 2.06
		local eight = s:check("count", 9, 8) == 8
		local function grid(u, v) return u * cos(rad(TURN)) - v * sin(rad(TURN)), GY + u * sin(rad(TURN)) + v * cos(rad(TURN)) end
		local function square(col, row, wide)
			local x0, y0 = (col - 2.5) * SIZE + 0.05, (1.5 - row) * SIZE + 0.05
			local w, h = (wide or 1) * SIZE - 0.1, SIZE - 0.1
			return G.skin(function(p, q) local x, y = grid(x0 + p * w, y0 + q * h); return BS.front(x, y) + V(0, 0.02, 0.14) * (max(0, sin(pi * p)) * max(0, sin(pi * q))) ^ 0.6 end, { nu = wide and 9 or 5, nv = 5, out = 0.13, deep = 0.12, mid = BS.mid })
		end
		local fields = { { RED, "red", { { 1, 1 }, { 3, 2 } } }, { SUN, "sun", { { 2, 1 }, { 1, 3 } } }, { TEAL, "teal", { { 3, 1 }, { 1, 2 }, { 3, 3 } } }, { CREAM, "cream", { { 2, 2 } } }, { SKY, "sky", { { 2, 3 } } } }
		for _, f in fields do
			local changed = eight and (f[2] == "red" or f[2] == "cream")
			body:mesh("buildit.square." .. f[2] .. (changed and ".fake" or ""), function()
				local list = {}
				for _, p in f[3] do if not (eight and p[1] == 3 and p[2] == 2) then table.insert(list, square(p[1], p[2], eight and f[2] == "cream" and 2 or nil)) end end
				return turned(all(list), rz(TURN))
			end, f[1], "Smooth", { at = rz(TURN) })
		end
		local function lines(light) -- thread inside the edge of every square
			local list = {}
			for _, f in fields do
				if (f[2] == "red" or f[2] == "teal") == light then for _, p in f[3] do
					local long = eight and f[2] == "cream"
					if not (eight and p[1] == 3 and p[2] == 2) then
						local x, y = grid((p[1] - 2 + (long and 0.5 or 0)) * SIZE, (2 - p[2]) * SIZE)
						table.insert(list, rim(BS, BS.front, x, y, G.roundRect((long and 2 or 1) * SIZE - 0.5, SIZE - 0.5, 0.06, 1), 0.04, { turn = TURN, lift = 0.24, n = 4, long = 0.75 }))
					end
				end end
			end
			return all(list)
		end
		body:mesh("buildit.threadlight" .. (eight and ".fake" or ""), function() return lines(true) end, CREAM, "Smooth", SOFT)
		body:mesh("buildit.threaddark" .. (eight and ".fake" or ""), function() return lines(false) end, RED, "Smooth", SOFT)
		-- prints: dots on red, stripes on teal, a flower on cream, dots on blue
		body:mesh("buildit.printlight" .. (eight and ".fake" or ""), function()
			local list = {}
			for _, p in fields[1][3] do if not (eight and p[1] == 3) then for _, q in { { 0, 0 }, { -0.4, 0.4 }, { 0.4, 0.4 }, { -0.4, -0.4 }, { 0.4, -0.4 } } do local x, y = grid((p[1] - 2) * SIZE + q[1], (2 - p[2]) * SIZE + q[2]); table.insert(list, dot(BS, BS.front, x, y, 0.32, 0.25)) end end end
			for _, p in fields[3][3] do for i = -1, 1 do
				local a, b, d, e = grid((p[1] - 2) * SIZE + i * 0.38, (2 - p[2]) * SIZE - 0.52)
				d, e = grid((p[1] - 2) * SIZE + i * 0.38, (2 - p[2]) * SIZE + 0.52)
				table.insert(list, sewn(BS, BS.front, { { a, b }, { d, e } }, 0.075, { step = 2, lift = 0.22, n = 5 }))
			end end
			return all(list)
		end, CREAM, "Smooth", SOFT)
		body:mesh("buildit.printdark" .. (eight and ".fake" or ""), function()
			local list = {}
			for i = 0, 4 do local x, y = grid((eight and 0.5 or 0) * SIZE + 0.33 * sin(rad(72 * i)), 0.33 * cos(rad(72 * i))); table.insert(list, dot(BS, BS.front, x, y, 0.4, 0.25)) end
			for _, q in { { 0, 0 }, { -0.4, 0.4 }, { 0.4, 0.4 }, { -0.4, -0.4 }, { 0.4, -0.4 } } do local x, y = grid(q[1], -SIZE + q[2]); table.insert(list, dot(BS, BS.front, x, y, 0.3, 0.25)) end
			return all(list)
		end, BLUE, "Smooth", SOFT)
		body:mesh("buildit.flower" .. (eight and ".fake" or ""), function() local x, y = grid(eight and 0.5 * SIZE or 0, 0); return dot(BS, BS.front, x, y, 0.36, 0.3) end, SUN, "Smooth", SOFT)
		-- cross stitches over the seams between the squares. The fake one has straight stitches
		local straight = s:check("seams", false, true)
		body:mesh("buildit.cross" .. (straight and ".straight" or "") .. (eight and ".fake" or ""), function()
			local list = {}
			local function stitch(u, v, across)
				local k = 0.36
				local function one(a, b, d, e) local x0, y0 = grid(u + a, v + b); local x1, y1 = grid(u + d, v + e); table.insert(list, sewn(BS, BS.front, { { x0, y0 }, { x1, y1 } }, 0.085, { step = 2, lift = 0.2, n = 5 })) end
				if not straight then one(-k, -k, k, k); one(-k, k, k, -k)
				elseif across then one(-k, -0.2, k, -0.2); one(-k, 0.2, k, 0.2)
				else one(-0.2, -k, -0.2, k); one(0.2, -k, 0.2, k) end
			end
			for i = -1, 1 do for _, e in { -0.5, 0.5 } do
				if not (eight and i == 0 and e == 0.5) then stitch(e * SIZE, i * SIZE, true) end
				stitch(i * SIZE, e * SIZE, false)
			end end
			return all(list)
		end, NAVY, "Smooth", SOFT)

		-- head: teal and striped cheek, a red patch at the chin, linen forehead that runs down to the nose
		cloth("head", "cheekL", TEAL, function(o) return { HS.mesh(o) } end, { 180, 225, 315, 360 })
		cloth("head", "cheekR1", NAVY, function(o) return stripes(HS, 0.1, 8.25, 0, 7, o) end, { 0, 45, 135, 180 })
		cloth("head", "cheekR2", CREAM, function(o) return stripes(HS, 0.1, 8.25, 1, 7, o) end, { 0, 45, 135, 180 })
		local wide = { 0.46, 0.92, 1.34, 1.62, 1.76, 1.72, 1.25 }
		local function half(q) local t = q * 6; local i = min(floor(t), 5); return smooth(wide[max(i, 1)], wide[i + 1], wide[i + 2], wide[min(i + 3, 7)], t - i) end
		local Y0, Y1 = 1.85, 7.9
		H:mesh("buildit.forehead", function() return top(G.skin(function(p, q) return HS.front((2 * p - 1) * half(q), lerp(Y0, Y1, q)) end, { nu = 10, nv = 16, out = 0.12, deep = 0.12, mid = HS.mid })) end, LINEN, "Stud", { crease = 60 })
		H:mesh("buildit.headseam", function()
			local list = { run(HS, HS.n - 0.05, 1.6, 180, 180, 0.08, 14, { n = 5 }), run(HS, HS.find(1.05), 1.5, 0, 0, 0.07, 4, { n = 5 }) }
			local top = {}
			for i = -4, 4 do top[i + 5] = { i / 4 * half(1), Y1 - 0.02 } end
			table.insert(list, sewn(HS, HS.front, top, 0.06, { step = 1, lift = 0.1, n = 5 }))
			for _, d in { -1, 1 } do
				local pts = {}
				for i = 0, 14 do local q = i / 14; pts[i + 1] = { d * (half(q) + 0.02), lerp(Y0 + 0.03, Y1 - 0.02, q) } end
				table.insert(list, sewn(HS, HS.front, pts, 0.06, { step = 1, lift = 0.1, n = 5 }))
				for i = 0, 4 do local q = 0.14 + i * 0.17; local x, y = half(q), lerp(Y0, Y1, q); table.insert(list, sewn(HS, HS.front, { { d * (x - 0.2), y + 0.05 }, { d * (x + 0.2), y - 0.07 } }, 0.05, { step = 2, lift = 0.14, n = 4 })) end
			end
			return all(list)
		end, NAVY, "Smooth", SOFT)
		-- stitched eyes and nose, a small smile
		local EX, EY = 0.98, 4.6
		local function round(x) return 0.34 * sqrt(max(0, 1 - (x / 0.36) ^ 2)) end
		H:mesh("buildit.eyes", function() return twin(threads(HS, EX, 0.31, 8, 0.058, function(x) return EY + round(x) end, function(x) return EY - round(x) end, 2, 0.12)) end, BROWN, "Smooth", SOFT)
		H:mesh("buildit.eyebase", function() return twin(patch(HS, HS.front, EX, EY, 0.34, 0.34, { nu = 6, nv = 6, out = 0.18 })) end, c(40, 24, 19), "Smooth", SOFT)
		H:mesh("buildit.glint", function() local list = {}; for i, x in { -EX, EX } do list[i] = sewn(HS, HS.front, { { x - 0.15, EY + 0.09 }, { x - 0.06, EY + 0.18 } }, 0.075, { step = 2, lift = 0.3, n = 5 }) end; return all(list) end, c(244, 244, 240), "Smooth", SOFT)
		woolnose(H, HS, "buildit", 0.46, 11, 0.055, function(x) return 2.24 - 0.16 * (x / 0.46) ^ 4 end, function(x) return 1.62 + 0.36 * abs(x / 0.46) ^ 1.4 end, BROWN, c(40, 24, 19), 0.12)
		H:mesh("buildit.mouth", function() return G.join(sewn(HS, HS.front, { { 0, 1.62 }, { 0, 1.28 } }, 0.06, { step = 2 }), twin(sewn(HS, HS.front, { { 0, 1.28 }, { 0.38, 1.02 }, { 0.8, 1.2 } }, 0.06))) end, BROWN, "Smooth", SOFT)

		-- arms: striped one with a red paw, one from three fabrics with dots
		local AL, AR = B.ArmL, B.ArmR
		cloth("armL", "armL1", NAVY, function() return stripes(AL, -7.2, 0.9, 0, 7, { n = 18, k = 3, cut = true }) end)
		cloth("armL", "armL2", CREAM, function() return stripes(AL, -7.2, 0.9, 1, 7, { n = 18, k = 3 }) end)
		cloth("armL", "pawL", RED, function() return { piece(AL, nil, -7.2, { n = 18 }) } end)
		cloth("armR", "armR1", SUN, function() return { piece(AR, -3.2, nil, { n = 18, k = 3 }) } end)
		cloth("armR", "armR2", RED, function() return { piece(AR, -6.2, -3.2, { n = 18, k = 3 }) } end)
		cloth("armR", "pawR", TEAL, function() return { piece(AR, nil, -6.2, { n = 18 }) } end)
		B.armL:mesh("buildit.armseamL", function() return ring(AL, -7.2, 0.08) end, SUN, "Smooth", SOFT)
		B.armR:mesh("buildit.armseamR", function()
			local list = { ring(AR, -3.2, 0.08), ring(AR, -6.2, 0.08) }
			for i = 0, 2 do for _, x in { -0.7, 0, 0.7 } do table.insert(list, dot(AR, AR.front, AR.row(AR.find(-3.7 - i))[5] + x + (i % 2 == 0 and 0 or 0.1), -3.7 - i, 0.34, 0.03)) end end
			return all(list)
		end, CREAM, "Smooth", SOFT)

		-- linen pads on the paws, sewn on like the soles
		for _, k in { "L", "R" } do
			local A, y = B["Arm" .. k], -8.3
			local x = A.row(A.find(y))[5]
			local at = place(A, A.front, x, y)
			B["arm" .. k]:mesh("buildit.palm" .. k, function() return turned(patch(A, A.front, x, y, 1.02, 0.86, { nu = 10, nv = 10, out = 0.09 }), at) end, LINEN, "Smooth", { at = at, crease = 75 })
			B["arm" .. k]:mesh("buildit.palmstitch" .. k, function()
				local list = {}
				for i = 0, 9 do local a = rad(36 * i + 18); local function p(q) return { x + sin(a) * 1.02 * q, y + cos(a) * 0.86 * q } end; table.insert(list, sewn(A, A.front, { p(0.82), p(1.14) }, 0.055, { step = 1, n = 4, lift = 0.1 })) end
				return all(list)
			end, k == "L" and NAVY or RED, "Smooth", SOFT)
		end

		-- legs and linen soles, the name on a strip across the left sole
		cloth("legL", "legL", TEAL, function() return { B.LegL.mesh({ n = 24, k = 3 }) } end)
		cloth("legR", "legR1", RED, function() return stripes(B.LegR, -0.9, 7.1, 0, 7, { n = 24, k = 3 }) end)
		cloth("legR", "legR2", CREAM, function() return stripes(B.LegR, -0.9, 7.1, 1, 7, { n = 24, k = 3 }) end)
		for _, k in { "L", "R" } do
			local at = B.fall(k) * CF(0, 0.74, 7.1)
			B["foot" .. k]:mesh("buildit.sole" .. k, function() return G.extrude(sole(2.02, 2.52, 0.06), 0.34, { bevel = 0.1 }) end, LINEN, "Stud", { at = at })
			B["foot" .. k]:mesh("buildit.solestitch" .. k, function()
				local list = {}
				for i = 0, 15 do
					local a = rad(22.5 * i + 11)
					local w = 1 + 0.06 * cos(a)
					local function p(q, z) return V(sin(a) * 2.02 * w * q, cos(a) * 2.52 * q, z) end
					table.insert(list, cord({ p(0.84, 0.18), p(0.97, 0.17), p(1.05, -0.05) }, 0.065, { n = 4 }))
				end
				return all(list)
			end, k == "L" and NAVY or RED, "Smooth", { at = at, crease = 75 })
		end
		local name = s:check("label", "BUILD-IT", "BIULD-IT")
		local at = B.fall("L") * CF(0, 0.74, 7.27) * rz(90)
		B.footL:mesh("buildit.namestrip", function()
			local out = {} -- a band across the sole, its ends follow the edge of the sole
			for d = 1, -1, -2 do for i = 0, 6 do local y = d * lerp(-0.8, 0.8, i / 6); table.insert(out, { d * 2.6 * sqrt(1 - (y / 2.12) ^ 2), y }) end end
			return G.extrude(out, 0.22, { bevel = 0.05 })
		end, NAVY, "Smooth", { at = at })
		B.footL:mesh(name == "BUILD-IT" and "buildit.name" or "buildit.name.fake", function() return word(name, 4.75, 1.02, 0.085, { gap = 0.42 }) end, CREAM, "Smooth", { at = at * CF(0, 0, 0.13) })

		-- card tag on a string at the left ear, with a needle and thread
		H:mesh("buildit.string", function() return cord(through({ V(-4.3, 5.4, 0.35), V(-4.62, 4.9, 0.62), V(-4.72, 4.3, 0.55), V(-4.58, 4.32, 0.35), V(-4.5, 4.9, 0.45), V(-4.2, 5.45, 0.2) }, 3), 0.075, { n = 5 }) end, c(206, 178, 134), "Smooth", SOFT)
		local tag = H:limb("Tag", CF(-4.8, 4.4, 0.55) * rz(-21) * rx(-5), "turn z 5 3.2; turn x 3 2.6")
		tag:mesh("buildit.tag", function() return G.move(G.extrude({ { -1.5, -4.2 }, { 1.5, -4.2 }, { 1.5, -0.45 }, { 0.85, 0.35 }, { -0.85, 0.35 }, { -1.5, -0.45 } }, 0.2, { bevel = 0.05 }), CF(0, 0, 0)) end, CARD, "Smooth")
		tag:mesh("buildit.tagdisc", function() return G.join(G.move(G.extrude(G.circle(1.12, 22), 0.08), CF(0, -1.95, 0.12)), G.move(G.extrude(G.circle(0.2, 10), 0.06), CF(0, 0, 0.11)), G.move(G.extrude(G.circle(1.12, 22), 0.08), CF(0, -1.95, -0.12))) end, c(58, 60, 64), "Smooth")
		tag:mesh("buildit.needle", function()
			local one = G.join(G.tube({ V(-0.5, -2.78, 0.2), V(-0.1, -2.2, 0.2), V(0.36, -1.52, 0.2) }, { 0.02, 0.08, 0.09 }, { n = 5 }), G.move(G.scale(ringOf(G.circle(0.2, 10), 0, 0.055, 4), 0.62, 1.1, 1), CF(0.47, -1.36, 0.2) * rz(-34)), cord(through({ V(0.47, -1.32, 0.24), V(0.2, -1.02, 0.2), V(-0.3, -1.12, 0.2), V(-0.62, -1.6, 0.2), V(-0.3, -1.95, 0.2), V(-0.72, -2.3, 0.2) }, 3), 0.055, { n = 4 }))
			local dashes = {}
			for i = -2, 2 do table.insert(dashes, G.move(G.cube(0.34, 0.09, 0.05), CF(i * 0.55, -3.55, 0.12))) end
			return G.join(one, all(dashes))
		end, CREAM, "Smooth", SOFT)
	end)

	------------------------------------------------------------------------------------------------
	-- BEANY PRINCESS: slumped purple bean bag bear, arms and legs like flat bags, silk ribbon, white rose on the chest, paper tag with a gold edge at the ear
	Items.add("beanyprincess", { name = "Beany Princess", family = "Teddies", level = "Legendary", yaw = -6 }, function(base)
		local s = base:turn(CF(0, 0, -2.1))
		local FUR = s:check("color", c(108, 50, 128), c(44, 76, 164))
		local SEAM, SATIN, LEAF, VEIN = Items.shade(FUR, 0.55), c(126, 52, 126), c(128, 158, 124), c(84, 112, 84)
		local GOLD, PAPER, INK = c(222, 154, 28), c(238, 236, 230), c(92, 40, 140)
		local COOL = Color3.new(0.6, 0.4, 0.58)
		local HANG = { L = rx(-12) * rz(-22), R = rx(-9) * rz(22) } -- how the arms hang
		local function bell(x) return math.exp(-x * x) end
		local function crease(x) return 5.05 + 0.1 * x end -- the fold across the belly
		local function velvet(k, n) -- darker where it looks at you, lighter at the edges. The back gets less blue, because the light of the sky makes it bluer
			local q, b = COOL:Lerp(WHITE, clamp(k, 0, 1) * (0.78 + 0.22 * (1 - n.Z * n.Z))), clamp(-n.Z, 0, 1)
			return Color3.new(q.R, q.G * (1 - 0.08 * b), q.B * (1 - 0.22 * b))
		end
		-- the snout is a soft bump of its own, its upper edge is the fold below the eyes
		local SN = soft({ { 0.2, 0, 0, 0, 0, 1.75 }, { 0.55, 1.4, 1.5, 1.1, 0, 1.75 }, { 1.35, 2.3, 2.6, 1.3, 0, 1.75 }, { 2.2, 2.5, 2.95, 1.3, 0, 1.75 }, { 2.95, 2.2, 2.55, 1.3, 0, 1.75 }, { 3.42, 1.5, 1.7, 1.1, 0, 1.75 }, { 3.68, 0 } })
		local B = bear(s, {
			id = "beany", fur = FUR, hide = { armL = true, armR = true }, breath = "slide y 0.1 5 up", bodysides = { -50, 50, 125, 235, 310 }, bodycut = { 5.05 }, -- cut at the fold across the belly
			tone = function(k, q, n, key)
				if key == "head" then k *= clamp(0.45 + SN.near(q) * 0.75, 0.4, 1)
				elseif key == "body" and n.Z > 0.2 then k *= 1 - 0.5 * bell((q.Y - crease(q.X)) / 0.45) end
				return velvet(k, n)
			end,
			push = function(x, y) return (1 - (x / 5.5) ^ 2) * (0.35 * bell(y - 6.4) - 0.32 * bell((y - crease(x)) / 0.85) + 0.4 * bell((y - 3.3) / 1.2)) end,
			body = { { 0, 0 }, { 0.4, 3.6, 2.8, 2.5 }, { 1.6, 4.55, 3.6, 3.1 }, { 3.3, 4.65, 3.7, 3.15 }, { 5.2, 4.25, 3.1, 2.8 }, { 7.2, 3.85, 2.65, 2.45 }, { 9.1, 3.4, 2.25, 2.2 }, { 10.5, 2.7, 1.85, 1.9 }, { 11.4, 1.7, 1.4, 1.4 }, { 11.9, 0 } },
			head = { at = CF(0.1, 10.6, 0.3) * rx(-5) * rz(5), idle = "turn z 5 5; turn x 3 5 sine 0.25; slide y 0.12 5 sine 0.5", rows = {
				{ -0.1, 0, 0, 0, 0, 0, 2.2 }, { 0.4, 2.6, 2.1, 2.1, 0, 0, 2.2 }, { 1.5, 3.77, 2.95, 2.8, 0, 0, 2.2 }, { 3.05, 4.25, 3.35, 3.2, 0, 0, 2.2 }, { 4.6, 4.12, 3.35, 3.25, 0, 0, 2.2 }, { 6.05, 3.45, 2.85, 2.9, 0, 0, 2.2 }, { 7.1, 2.25, 1.95, 2.05, 0, 0, 2.1 }, { 7.6, 0 } } },
			ear = { x = 3.4, y = 6.6, z = -0.2, w = 3.9, h = 3.9, d = 0.95, out = 14, roll = 40, lean = -4, cup = 0.1, inner = Items.shade(FUR, 0.9), mat = "Stud" },
			arm = { at = V(3.05, 10.1, 0.1), L = HANG.L, R = HANG.R, idleL = "turn z -4 6 up", idleR = "turn z 4 5.2 up 0.4", rows = {
				{ -10.8, 0, 0, 0, 0.05, 0, 1.8 }, { -10.35, 1.05, 0.55, 0.55, 0.05, 0, 1.8 }, { -8.9, 1.52, 0.85, 0.8, 0.1, 0, 1.8 }, { -6.1, 1.48, 0.95, 0.9, 0.4, 0, 1.8 }, { -3, 1.3, 1, 0.95, 0.35, 0, 1.85 }, { -0.8, 1.15, 1, 0.95, 0.1, 0, 1.9 }, { 0.4, 0.8, 0.8, 0.8, 0, 0, 2 }, { 1, 0 } } },
			leg = { at = V(1.75, 1.46, 0.6), along = true, L = ry(-5), R = ry(4), roll = { L = 66, R = -74 }, rows = {
				{ -1.3, 0, 0, 0, 0, 0, 2 }, { -0.7, 1.25, 1.4, 1.3, 0, 0, 2 }, { 0.9, 1.45, 1.75, 1.6, 0, 0, 2 }, { 2.7, 1.4, 1.6, 1.5, 0, 0.1, 2 }, { 4.1, 1.38, 1.7, 1.6, 0, 0.3, 2 }, { 5.3, 1.38, 2.2, 2.05, 0, 0.75, 2.1 }, { 6.4, 1.3, 2.45, 2.3, 0, 1.02, 2.2 }, { 7.2, 0.95, 2.1, 2, 0, 1.02, 2.2 }, { 7.65, 0, 0, 0, 0, 1.02 } } },
		})
		local body, BS, H, HS = B.body, B.Body, B.head, B.Head

		-- face: snout, a shiny nose, small eyes close to it, a stitched smile
		H:mesh("beany.snout", function() local dim = B.shadow("head"); return paint(SN.mesh({ n = 28 }), function(q, n) return velvet(dim(q, n) * clamp(0.65 + HS.near(q) * 0.6, 0.55, 1), n) end) end, FUR, "Stud")
		eyes(H, HS, "beany", 0.95, 4.16, 0.76, EYE)
		local nose = place(SN, SN.front, 0, 1.88, 0.08)
		H:mesh("beany.nose", function() return G.move(G.scale(G.super(2.3, 2.3, { n = 12 }), 1.44, 1.02, 0.9), nose) end, EYE, "Glossy")
		H:mesh("beany.noseglint", function() return G.move(G.scale(pea(1, 10), 0.42, 0.2, 0.14), nose * CF(-0.26, 0.26, 0.33) * rz(18)) end, c(244, 244, 240), "Smooth")
		H:mesh("beany.headseam", function()
			local fold = {}
			for i = -8, 8 do -- where the snout meets the head
				local x, lo, hi = i / 8 * 2.25, 2, 3.68
				for _ = 1, 20 do local m = (lo + hi) / 2; if SN.front(x, m).Z > HS.front(x, m).Z then lo = m else hi = m end end
				fold[i + 9] = HS.front(x, lo) + V(0, 0.02, 0.05)
			end
			return G.join(cord(fold, 0.075, { n = 5 }), run(HS, HS.n - 0.1, 1.6, 180, 180, 0.07, 16, { n = 5 }),
				sewn(SN, SN.front, { { 0, 1.45 }, { 0, 1.1 } }, 0.07, { step = 3 }), twin(sewn(SN, SN.front, { { 0, 1.1 }, { 0.36, 0.92 }, { 0.76, 1.1 } }, 0.07)))
		end, SEAM, "Smooth", SOFT)

		-- seams: the flat bags are sewn together along their edges
		body:mesh("beany.seam", function() return G.join(run(BS, 1.6, BS.n - 1, 180, 180, 0.07, 22, { n = 5 }), run(BS, 1.6, BS.n - 1.6, 90, 90, 0.06, 18, { n = 4 }), run(BS, 1.6, BS.n - 1.6, 270, 270, 0.06, 18, { n = 4 })) end, SEAM, "Smooth", SOFT)
		for _, k in { "L", "R" } do
			local A, L = B["Arm" .. k], B["Leg" .. k]
			B["arm" .. k]:mesh("beany.arm" .. k, function() return paint(A.mesh({ n = 24 }), seen(B.tone("arm" .. k), HANG[k])) end, FUR, "Stud", { at = HANG[k] }) -- the studs run down the arm
			B["arm" .. k]:mesh("beany.armseam" .. k, function()
				local pts = {}
				for i = 0, 18 do pts[i + 1] = A.at(lerp(A.n - 1, 1.02, i / 18), 90) end
				for i = 0, 18 do table.insert(pts, A.at(lerp(1.02, A.n - 1, i / 18), 270)) end
				return B.on("arm" .. k, cord(pts, 0.065, { n = 5 }))
			end, SEAM, "Smooth", SOFT)
			B["leg" .. k]:mesh("beany.legseam" .. k, function()
				local pts = {}
				for i = 0, 18 do pts[i + 1] = L.at(lerp(2.4, L.n - 0.02, i / 18), 0) end
				for i = 0, 18 do table.insert(pts, L.at(lerp(L.n - 0.02, 2.4, i / 18), 180)) end
				return B.on("leg" .. k, cord(pts, 0.065, { n = 5 }))
			end, SEAM, "Smooth", SOFT)
		end

		-- silk ribbon: around the neck, a small bow a little to the left, two long ends
		body:mesh("beany.ribbon", function()
			local ring = belt(BS, function(_, z) return 10.5 - 0.17 * z end, 180, 540, 32, 0.06)
			local a, up1 = lying(BS, BS.front, { { -1, 10 }, { -1.6, 9.5 }, { -2.15, 8.85 }, { -2.6, 8.1 }, { -2.85, 7.35 } }, 8, function(q) return 0.2 + 0.2 * q + 0.1 * sin(q * 9) end)
			local b, up2 = lying(BS, BS.front, { { -0.9, 10 }, { -0.66, 9.1 }, { -0.62, 8.1 }, { -0.42, 7 }, { -0.36, 5.9 } }, 10, function(q) return 0.18 + 0.1 * sin(q * 9 + 1) end)
			local knot = place(BS, BS.front, -0.95, 10.02, 0.28)
			local function wide(q) return 0.5 + 0.16 * q end
			return G.join(ribbon(ring, 0.55, function(p) return away(BS, p) end, { mid = V(0, 9.8, 0) }), ribbon(a, wide, up1), ribbon(b, wide, up2),
				G.move(G.scale(bowloops(), 0.46, 0.5, 0.55), knot * rz(8)), G.move(G.scale(G.super(3, 2.6, { n = 8 }), 0.62, 0.68, 0.62), knot * CF(0, 0, 0.16)))
		end, SATIN, "Glossy", { crease = 80 })

		-- the rose: a white bud of three stepped plates on a stem with four leaves. A soft shine runs over it
		local TURN, RX, RY = 16, 1.12, 8.45
		local function lay(m, lift) return onto(m, BS, BS.front, RX, RY, { turn = TURN, lift = lift, nu = 6, nv = 8 }) end
		local plates = { -- what lies behind, the rolled middle, the right petal, the left petal in front
			{ c(158, 146, 178), { { 0, -1 }, { 0.55, -0.86 }, { 0.93, -0.4 }, { 1.04, 0.15 }, { 0.98, 0.62 }, { 0.62, 0.74 }, { 0.32, 1.08 }, { -0.18, 1.14 }, { -0.55, 0.86 }, { -0.95, 0.78 }, { -1.05, 0.2 }, { -0.95, -0.4 }, { -0.55, -0.86 } } },
			{ c(222, 217, 230), { { 0, 0 }, { 0.38, 0.2 }, { 0.5, 0.55 }, { 0.26, 0.92 }, { -0.14, 0.98 }, { -0.44, 0.72 }, { -0.4, 0.3 } } },
			{ c(206, 199, 217), { { 0, -0.94 }, { 0.5, -0.76 }, { 0.84, -0.33 }, { 0.92, 0.16 }, { 0.84, 0.54 }, { 0.5, 0.3 }, { 0.12, 0.05 }, { -0.25, -0.35 }, { -0.35, -0.74 } } },
			{ c(246, 245, 242), { { -0.08, -0.9 }, { 0.28, -0.58 }, { 0.34, -0.18 }, { 0.02, 0.12 }, { -0.36, 0.38 }, { -0.82, 0.64 }, { -0.94, 0.14 }, { -0.84, -0.35 }, { -0.5, -0.78 } } },
		}
		for i, p in plates do
			body:limb("Petal" .. i, CF(), "glow 0.76 8 pulse " .. (0.08 * i)):mesh("beany.petal" .. i, function()
				local m = G.move(G.extrude(blob(p[2], 3), 0.18, { bevel = 0.05 }), CF(0, 0, 0.1 + 0.11 * (i - 1)))
				return lay(m, 0.05)
			end, p[1], "Flat")
		end
		body:mesh("beany.swirl", function() return lay(G.move(cord(through({ V(-0.3, 0.36, 0), V(0.16, 0.34, 0), V(0.34, 0.6, 0), V(0.06, 0.82, 0), V(-0.2, 0.66, 0), V(-0.04, 0.52, 0), V(0.1, 0.6, 0) }, 3), 0.045, { n = 5 }), CF(0, 0, 0.32)), 0.05) end, c(158, 146, 178), "Smooth", SOFT)
		local leaves = s:check("count", 4, 3)
		local function leaf(i) -- frame of leaf i: 1, 2 = right and left above, 3, 4 = right and left below
			local d = i % 2 == 1 and 1 or -1
			return CF(d * 0.1, i <= 2 and -1.62 or -2.52, 0) * rz(d * (i <= 2 and -58 or -66)), d
		end
		body:mesh("beany.leaves" .. (leaves == 4 and "" or ".fake"), function()
			local list = { G.move(G.scale(cord(through({ V(0, -0.85, 0), V(0.06, -1.8, 0), V(-0.02, -2.7, 0), V(0.1, -3.45, 0) }, 4), 0.11, { n = 6 }), 1, 1, 0.8), CF(0, 0, 0.08)) }
			for i = 1, leaves do
				table.insert(list, G.move(G.extrude(blob({ { 0, 0 }, { 0.24, 0.42 }, { 0.23, 0.86 }, { 0, 1.4 }, { -0.23, 0.86 }, { -0.24, 0.42 } }, 2), 0.13, { bevel = 0.03 }), leaf(i) * CF(0, 0, 0.09)))
			end
			return lay(all(list), 0.04)
		end, LEAF, "Smooth", { crease = 50 })
		body:mesh("beany.veins" .. (leaves == 4 and "" or ".fake"), function()
			local list = {}
			for i = 1, leaves do table.insert(list, G.move(cord({ V(0, 0.12, 0), V(0, 0.65, 0), V(0, 1.12, 0) }, 0.035, { n = 4 }), leaf(i) * CF(0, 0, 0.16))) end
			return lay(all(list), 0.04)
		end, VEIN, "Smooth", SOFT)

		-- paper tag at the right ear: white oval with a gold edge and a small crown. The fake one has a flat yellow edge
		H:mesh("beany.string", function() return cord(through({ V(4.4, 5.6, 0.3), V(4.6, 5.65, 1.3), V(4.52, 5.2, 2.2), V(4.45, 4.85, 2.4), V(4.36, 4.8, 2), V(4.4, 5.2, 1.2), V(4.35, 5.45, 0.2) }, 3), 0.06, { n = 5 }) end, c(150, 138, 170), "Smooth", SOFT)
		local tag = H:limb("Tag", CF(4.45, 4.85, 2.28) * ry(21) * rz(-7), "turn z 8 3; turn y 3 4.2")
		local mid = CF(1.68, -1.2, 0) -- the hole for the string is the zero point
		local function oval(a, b, n) local t = {}; for i, p in G.circle(1, n or 36) do t[i] = { p[1] * a, p[2] * b } end; return t end
		tag:mesh("beany.tag", function() return G.move(G.extrude(oval(2.74, 2.04), 0.13, { bevel = 0.04 }), mid * CF(0, 0, 0.065)) end, PAPER, "Flat") -- words from edge to edge, so there are no studs in front
		tag:mesh("beany.tagback", function() return G.move(G.extrude(oval(2.74, 2.04), 0.13, { bevel = 0.04 }), mid * CF(0, 0, -0.065)) end, PAPER, "Smooth")
		local plain = s:check("seams", false, true)
		if plain then tag:mesh("beany.tagedge.fake", function() return G.move(G.extrude(oval(3, 2.3), 0.16), mid) end, c(236, 206, 60), "Flat") -- only its rim looks out from behind the paper, studs would be cut off there
		else tag:mesh("beany.tagedge", function() return G.move(G.join(ringOf(oval(2.8, 2.1), 0, 0.19, 8), ringOf(oval(2.42, 1.72), 0.13, 0.035, 4)), mid) end, GOLD, "Gloss", SOFT) end
		tag:mesh("beany.crown", function()
			local list = { G.extrude({ { -0.85, 0 }, { 0.85, 0 }, { 1.08, 1 }, { 0.5, 0.5 }, { 0, 1.18 }, { -0.5, 0.5 }, { -1.08, 1 } }, 0.3, { bevel = 0.05 }), G.move(G.cube(1.8, 0.24, 0.42), CF(0, 0.1, 0)) }
			for _, p in { { -1.08, 1.05 }, { 0, 1.25 }, { 1.08, 1.05 } } do table.insert(list, G.move(pea(0.34, 10), CF(p[1], p[2], 0))) end
			local at = mid * CF(0, 2.12, 0.02)
			table.insert(list, G.move(ringOf(G.circle(0.19, 12), 0.13, 0.05, 10), at:Inverse())) -- the ring around the hole for the string
			return G.move(all(list), at)
		end, GOLD, "Gloss", { crease = 40 })
		local name = s:check("label", "BEANY PRINCESS", "BEANY PRINCES")
		local lines = string.split(name, " ")
		tag:mesh(#name == 14 and "beany.name" or "beany.name.fake", function()
			local hole = G.move(G.extrude(G.circle(0.14, 10), 0.05), mid:Inverse() * CF(0, 0, 0.13)) -- the dark hole for the string goes with the letters, that saves a moving part
			return G.move(G.join(G.move(word(lines[1], 2.8, 0.92, 0.07), CF(0.18, 0.67, 0.17)), G.move(word(lines[2], #lines[2] == 8 and 4.05 or 3.55, 0.92, 0.07), CF(0, -0.46, 0.17)), hole), mid)
		end, INK, "Smooth")

		-- white cloth tag in the seam at the bottom
		local at = BS.at(BS.find(1.45), 62)
		local out = V(at.X, 0, at.Z).Unit
		local cloth = CFrame.fromMatrix(at, out, Vector3.yAxis, out:Cross(Vector3.yAxis))
		s:mesh("beany.cloth", function() return G.move(G.skin(function(p, q) return V(lerp(-0.3, 1.25, p), lerp(-0.62, 0.62, q), 0.12 * sin(p * 4)) end, { nu = 6, nv = 2, out = 0.05, deep = 0.05, mid = V(0, 0, -9) }), cloth) end, PAPER, "Flat")
		s:mesh("beany.clothprint", function()
			local list = {}
			for i = -1, 1 do table.insert(list, cord({ V(0.3, i * 0.3, 0.2), V(0.65, i * 0.3, 0.2), V(1, i * 0.3, 0.13) }, 0.045, { n = 4 })) end
			return G.move(all(list), cloth)
		end, INK, "Smooth", SOFT)
	end)
end
