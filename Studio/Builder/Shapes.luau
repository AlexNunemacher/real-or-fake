--[[
	REAL OR FAKE - round and curved shapes for the items
	Roblox only has boxes, wedges, balls and cylinders. This file makes everything else from code, and studs work on it.
	All shapes are our own. Finished ones are uploaded once (Publish.luau), their numbers are in ShapeIds.

	READY SHAPES (Shapes.LIB): each fills a box of 1 x 1 x 1 and is stretched to any size.
		ItemKit:  s:sh("egg", cx, y0, cz, sx, sy, sz, color, mat, opts)
	OWN SHAPES: made from real design units, they stay where they are drawn.
		ItemKit:  s:mesh("car.body", function(G) return G.hull({ ... }) end, color, mat, opts)

	GENERATORS (G). Every one returns a mesh { v = points, f = triangles }. Edges sharper than `crease` degrees stay sharp.
		G.hull(stations, { n = 28, round = { r0, r1 } })   a body along X from rounded cross sections, for cars, shoes, animals
			station = { x =, y0 =, y1 =, w =, sq = 2..8 (2 oval, 4 soft box, 8 box), top = 0..1 (roof width / body width), mid = 0..1 (height of the widest place), z = 0 }
			round = the ends close with a round cap of this length
		G.lathe(profile, { n = 32, arc = 360, closed = false })   turned around Y. profile = { {r, y}, ... } from bottom to top. closed = ring
		G.extrude(points, depth, { bevel = 0, up = false })       flat outline { {x, y}, ... } with thickness in Z. up = true: outline in X/Z, thickness in Y (starts at 0)
		G.frame(outer, inner, depth, { bevel = 0, up = false })   outline with a hole, both with the same number of points
		G.tube(points, radius, { n = 10, closed = false, flat = 1 })   pipe along Vector3 points. radius = number or one per point. flat = height / width
		G.super(ex, ey, { n = 20 })                               soft cube to ball: 2 = ball, 3 = pillow, 5 = soft cube
		G.loft(sections)                                          own cross sections: lists of Vector3 with the same number of points
		G.circle(r, n, cx, cy)  G.arc(cx, cy, r, a0, a1, n)  G.poly(n, r, turn)  G.star(n, r1, r2, turn)  G.gear(teeth, r1, r2)  G.roundRect(w, h, r, n)   outlines
		G.cube(sx, sy, sz)                                        a box around 0, 0, 0
		G.disc(r, fn, { n = 40, rings = 12, thick = 0.4 })         round plate that lies flat, fn(x, z) = height of its surface: waves, quilting, dents
		G.skin(fn, { nu = 8, nv = 6, out = 0.08, deep = 0.15, mid = Vector3 })   a thin panel that follows a curved surface: fn(s, t) = point on the surface, s and t run
			from 0 to 1. It lies `out` above the surface. mid = a point inside the body (or a function(p)), so the panel knows where outside is
		G.shell({ mid =, edge =, wide =, foot =, round =, low =, arches =, from =, to = })   a long body (car, shoe, animal) from lines read off a photo, with panels
			that follow its surface. Explained at the function, example: ItemsCharon.luau
		G.curve({ {x, value}, ... })                              smooth line through these points, gives back a function(x). Never swings over the given values
		G.move(mesh, cframe)  G.scale(mesh, sx, sy, sz)  G.join(a, b, ...)  G.mirrorZ(mesh)   G.both(mesh) = the mesh and its mirror image on the other side (z)
		G.spin(mesh, n, axis, fn)                                  n copies in a circle around "z" (or "x", "y") as ONE mesh: watch marks, spokes, beads, teeth.
			fn(i) may give back another mesh for copy i, or false to leave it out
		G.tint({ { mesh, color or function(point) }, ... })        several colors in ONE shape, so many small things need one part only. Give the part the color white
		G.split(mesh, fn)                                          cuts a drawing along a line: fn(point) above 0 = inside. Gives back both parts: two-tone paint, holes in thin panels
		G.cells(mesh, bump, room)                                  studs that stay in form on round bodies, used by s:studded in ItemKit
]]
local Shapes = {}
local AssetService = game:GetService("AssetService")
local V3, V2 = Vector3.new, Vector2.new
local rad, sin, cos, abs, sign, min, max, floor, sqrt, pi = math.rad, math.sin, math.cos, math.abs, math.sign, math.min, math.max, math.floor, math.sqrt, math.pi

---------------------------------------------------------------- generators
local G = {}
Shapes.G = G
local Q = 1 -- how many points round things get. Below 1 = rougher, only for the light shelf copies (Bake.luau)
function Shapes.quality(k) Q = k end
local function count(n, least) if Q == 1 or n <= least then return n end return max(least, floor(n * Q + 0.5)) end
local function new() return { v = {}, f = {} } end
local function vert(m, p) table.insert(m.v, p) return #m.v end
local function tri(m, a, b, c) if a ~= b and b ~= c and a ~= c then table.insert(m.f, { a, b, c }) end end
local function xy(p) if type(p) == "table" then return p[1], p[2] end return p.X, p.Y end
local function area(pts) -- above 0 = counter-clockwise
	local s = 0
	for i, p in pts do local q = pts[i % #pts + 1]; s += p.X * q.Y - q.X * p.Y end
	return s / 2
end
local function clean(points) -- list of Vector2, counter-clockwise, no doubles
	local out = {}
	for _, p in points do
		local x, y = xy(p)
		local q = V2(x, y)
		if #out == 0 or (out[#out] - q).Magnitude > 1e-4 then table.insert(out, q) end
	end
	if #out > 1 and (out[1] - out[#out]).Magnitude < 1e-4 then table.remove(out) end
	if area(out) < 0 then local r = {}; for i = #out, 1, -1 do table.insert(r, out[i]) end; out = r end
	return out
end
local function ears(pts) -- triangles of a flat outline, by cutting ears
	local idx, out = {}, {}
	for i = 1, #pts do idx[i] = i end
	local function cross(a, b, c) return (b.X - a.X) * (c.Y - a.Y) - (b.Y - a.Y) * (c.X - a.X) end
	local guard = 0
	while #idx > 3 and guard < 5000 do
		guard += 1
		local cut = false
		local bestI, bestQ = nil, -1
		for i = 1, #idx do
			local ia, ib, ic = idx[(i - 2) % #idx + 1], idx[i], idx[i % #idx + 1]
			local a, b, c = pts[ia], pts[ib], pts[ic]
			if cross(a, b, c) > 1e-9 then
				local ok = true
				for _, k in idx do
					if k ~= ia and k ~= ib and k ~= ic then
						local p = pts[k]
						if cross(a, b, p) >= -1e-9 and cross(b, c, p) >= -1e-9 and cross(c, a, p) >= -1e-9 then ok = false; break end
					end
				end
				if ok then -- take the fattest ear, so no long needles
					local l = max((a - b).Magnitude, (b - c).Magnitude, (c - a).Magnitude)
					local q = cross(a, b, c) / (l * l)
					if q > bestQ then bestI, bestQ = i, q end
				end
			end
		end
		if bestI then
			table.insert(out, { idx[(bestI - 2) % #idx + 1], idx[bestI], idx[bestI % #idx + 1] })
			table.remove(idx, bestI)
			cut = true
		end
		if not cut then table.remove(idx, 1) end
	end
	if #idx == 3 then table.insert(out, { idx[1], idx[2], idx[3] }) end
	return out
end
local function inset(pts, d) -- outline moved inwards by d
	local out, n = {}, #pts
	for i, p in pts do
		local a, b = pts[(i - 2) % n + 1], pts[i % n + 1]
		local e1, e2 = (p - a).Unit, (b - p).Unit
		local n1, n2 = V2(-e1.Y, e1.X), V2(-e2.Y, e2.X) -- point inwards, because the outline is counter-clockwise
		local k = max(0.3, 1 + n1:Dot(n2))
		out[i] = p + (n1 + n2) / k * d
	end
	return out
end
local function ring(m, pts, z) local ids = {}; for i, p in pts do ids[i] = vert(m, V3(p.X, p.Y, z)) end; return ids end
local function wall(m, a, b) -- a = back ring, b = front ring
	for i = 1, #a do local j = i % #a + 1; tri(m, a[i], a[j], b[j]); tri(m, a[i], b[j], b[i]) end
end
local function standUp(m, depth) -- drawn in X/Y with depth Z -> lies flat, drawn in X/Z, from y = 0 up
	for i, p in m.v do m.v[i] = V3(p.X, p.Z + depth / 2, -p.Y) end
	-- a turn around X keeps the winding, but the outline was given as (x, z): mirror it back
	for i, p in m.v do m.v[i] = V3(p.X, p.Y, -p.Z) end
	for _, t in m.f do t[2], t[3] = t[3], t[2] end
	return m
end
function G.extrude(points, depth, o)
	o = o or {}
	local pts, m, b = clean(points), new(), o.bevel or 0
	local front = b > 0 and inset(pts, b) or pts
	local rings = {}
	if b > 0 then
		rings = { ring(m, front, -depth / 2), ring(m, pts, -depth / 2 + b), ring(m, pts, depth / 2 - b), ring(m, front, depth / 2) }
	else
		rings = { ring(m, pts, -depth / 2), ring(m, pts, depth / 2) }
	end
	for i = 1, #rings - 1 do wall(m, rings[i], rings[i + 1]) end
	for _, t in ears(front) do
		local a, z = rings[1], rings[#rings]
		tri(m, z[t[1]], z[t[2]], z[t[3]])
		tri(m, a[t[1]], a[t[3]], a[t[2]])
	end
	return o.up and standUp(m, depth) or m
end
function G.frame(outer, inner, depth, o)
	o = o or {}
	local m, b = new(), o.bevel or 0
	local function list(p) local r = {}; for i, q in p do local x, y = xy(q); r[i] = V2(x, y) end; if area(r) < 0 then local t = {}; for i = #r, 1, -1 do table.insert(t, r[i]) end; r = t end; return r end
	local A, I = list(outer), list(inner)
	assert(#A == #I, "G.frame: both outlines need the same number of points")
	local A2, I2 = b > 0 and inset(A, b) or A, b > 0 and inset(I, -b) or I
	local h = depth / 2
	local loop = b > 0 and { { A2, -h }, { A, -h + b }, { A, h - b }, { A2, h }, { I2, h }, { I, h - b }, { I, -h + b }, { I2, -h } } or { { A, -h }, { A, h }, { I, h }, { I, -h } }
	local ids = {}
	for i, q in loop do ids[i] = ring(m, q[1], q[2]) end
	for i = 1, #ids do wall(m, ids[i], ids[i % #ids + 1]) end
	return o.up and standUp(m, depth) or m
end
function G.lathe(profile, o)
	o = o or {}
	local n, m = count(o.n or 32, 10), new()
	local arc = rad(o.arc or 360)
	local full = (o.arc or 360) >= 359.9
	local cols = full and n or n + 1
	local rows = {}
	for i, p in profile do
		local r, y = xy(p)
		if r < 1e-5 then
			local id = vert(m, V3(0, y, 0)); rows[i] = {}
			for k = 1, cols do rows[i][k] = id end
		else
			rows[i] = {}
			for k = 1, cols do local a = arc * (k - 1) / n + rad(o.from or 0); rows[i][k] = vert(m, V3(sin(a) * r, y, cos(a) * r)) end
		end
	end
	local last = o.closed and #rows or #rows - 1
	for i = 1, last do
		local A, B = rows[i], rows[i % #rows + 1]
		for k = 1, full and cols or cols - 1 do
			local j = k % cols + 1
			tri(m, A[k], A[j], B[j]); tri(m, A[k], B[j], B[k])
		end
	end
	if full and not o.closed then -- flat caps
		for _, e in { 1, #rows } do
			local r, y = xy(profile[e])
			if r > 1e-5 then
				local mid = vert(m, V3(0, y, 0))
				for k = 1, cols do local j = k % cols + 1; if e == 1 then tri(m, mid, rows[e][j], rows[e][k]) else tri(m, mid, rows[e][k], rows[e][j]) end end
			end
		end
	elseif not full then -- close both cut sides with the profile itself
		local pts = {}
		for _, p in profile do local r, y = xy(p); table.insert(pts, V2(r, y)) end
		if not o.closed then table.insert(pts, V2(0, pts[#pts].Y)); table.insert(pts, V2(0, pts[1].Y)) end
		local c = clean(pts)
		for _, side in { 1, cols } do
			local a = arc * (side - 1) / n + rad(o.from or 0)
			local ids = {}
			for i, p in c do ids[i] = vert(m, V3(sin(a) * p.X, p.Y, cos(a) * p.X)) end
			for _, t in ears(c) do if side == 1 then tri(m, ids[t[1]], ids[t[3]], ids[t[2]]) else tri(m, ids[t[1]], ids[t[2]], ids[t[3]]) end end
		end
	end
	return m
end
function G.loft(sections, o)
	o = o or {}
	local m, ids = new(), {}
	for i, s in sections do ids[i] = {}; for k, p in s do ids[i][k] = vert(m, p) end end
	for i = 1, #ids - 1 do wall(m, ids[i], ids[i + 1]) end
	if o.closed then wall(m, ids[#ids], ids[1]) else
		for _, e in { 1, #ids } do
			local mid = Vector3.zero
			for _, p in sections[e] do mid += p end
			local c = vert(m, mid / #sections[e])
			for k = 1, #ids[e] do local j = k % #ids[e] + 1; if e == 1 then tri(m, c, ids[e][j], ids[e][k]) else tri(m, c, ids[e][k], ids[e][j]) end end
		end
	end
	return m
end
local function pow(v, e) return sign(v) * abs(v) ^ e end
function G.hull(stations, o)
	o = o or {}
	local n = count(o.n or 28, 12)
	local st = {}
	local function lerp(a, b, k) return a + (b - a) * k end
	local first, last = stations[1], stations[#stations]
	local function cap(s, r, dir) -- a round end: smaller and smaller copies of the last section
		local out = {}
		for i = 1, 5 do
			local a = rad(90 * i / 5)
			local k = max(cos(a), 0.04)
			local mid = lerp(s.y0, s.y1, s.mid or 0.5)
			table.insert(out, { x = s.x + dir * r * sin(a), y0 = lerp(mid, s.y0, k), y1 = lerp(mid, s.y1, k), w = s.w * k, sq = s.sq, top = s.top, mid = s.mid, z = s.z })
		end
		return out
	end
	if o.round and (o.round[1] or 0) > 0 then local c = cap(first, o.round[1], stations[1].x < last.x and -1 or 1); for i = #c, 1, -1 do table.insert(st, c[i]) end end
	for _, s in stations do table.insert(st, s) end
	if o.round and (o.round[2] or 0) > 0 then for _, s in cap(last, o.round[2], stations[1].x < last.x and 1 or -1) do table.insert(st, s) end end
	local sections = {}
	for i, s in st do
		local e, mid = 2 / (s.sq or 3), lerp(s.y0, s.y1, s.mid or 0.5)
		local row = {}
		for k = 1, n do
			local a = 2 * pi * (k - 1) / n
			local zz, yy = pow(cos(a), e) * s.w / 2, pow(sin(a), e)
			local y = yy >= 0 and lerp(mid, s.y1, yy) or lerp(mid, s.y0, -yy)
			if yy > 0 and s.top then zz *= lerp(1, s.top, yy) end
			if yy < 0 and s.low then zz *= lerp(1, s.low, -yy) end
			row[k] = V3(s.x, y, (s.z or 0) + zz)
		end
		sections[i] = row
	end
	return G.loft(sections)
end
function G.tube(points, radius, o)
	o = o or {}
	local n, flat = count(o.n or 10, 5), o.flat or 1
	local N = #points
	local function r(i) return type(radius) == "table" and radius[i] or radius end
	local sections = {}
	local up
	for i, p in points do
		local a = points[i - 1] or (o.closed and points[N]) or p
		local b = points[i + 1] or (o.closed and points[1]) or p
		local t = (b - a).Unit
		if not up then up = abs(t.Y) > 0.9 and Vector3.zAxis or Vector3.yAxis end
		local side = t:Cross(up).Unit
		up = side:Cross(t).Unit -- carried along, so the pipe never twists
		local row = {}
		for k = 1, n do local q = 2 * pi * (k - 1) / n; row[k] = p + side * cos(q) * r(i) + up * sin(q) * r(i) * flat end
		sections[i] = row
	end
	return G.loft(sections, { closed = o.closed })
end
function G.super(ex, ey, o)
	o = o or {}
	local n = count(o.n or 20, 7)
	local e1, e2 = 2 / (ey or ex), 2 / ex
	local rows = {}
	for i = 0, n do
		local a = pi * i / n - pi / 2
		local r, y = pow(cos(a), e1), pow(sin(a), e1)
		local row = {}
		for k = 1, n * 2 do local q = 2 * pi * (k - 1) / (n * 2); row[k] = V3(pow(sin(q), e2) * r, y, pow(cos(q), e2) * r) / 2 end
		rows[i + 1] = row
	end
	return G.loft(rows)
end
-- outlines
function G.circle(r, n, cx, cy) local t = {}; n = count(n or 32, 10); for i = 1, n do local a = 2 * pi * (i - 1) / n; t[i] = { (cx or 0) + cos(a) * r, (cy or 0) + sin(a) * r } end; return t end
function G.arc(cx, cy, r, a0, a1, n) local t = {}; n = count(n or 12, 4); for i = 0, n do local a = rad(a0 + (a1 - a0) * i / n); table.insert(t, { cx + cos(a) * r, cy + sin(a) * r }) end; return t end
function G.poly(n, r, turn) local t = {}; for i = 1, n do local a = 2 * pi * (i - 1) / n + rad(turn or 90); t[i] = { cos(a) * r, sin(a) * r } end; return t end
function G.star(n, r1, r2, turn) local t = {}; for i = 1, n * 2 do local a = pi * (i - 1) / n + rad(turn or 90); local r = i % 2 == 1 and r1 or r2; t[i] = { cos(a) * r, sin(a) * r } end; return t end
function G.gear(teeth, r1, r2) local t = {}; for i = 0, teeth - 1 do for k, q in { r2, r1, r1, r2 } do local a = 2 * pi * (i + ({ 0, 0.18, 0.5, 0.68 })[k]) / teeth; table.insert(t, { cos(a) * q, sin(a) * q }) end end; return t end
function G.roundRect(w, h, r, n)
	local t = {}
	for i, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do for _, p in G.arc(q[1] * (w / 2 - r), q[2] * (h / 2 - r), r, (i - 1) * 90, i * 90, n or 5) do table.insert(t, p) end end
	return t
end
function G.cube(sx, sy, sz) return G.extrude({ { -sx / 2, -sy / 2 }, { sx / 2, -sy / 2 }, { sx / 2, sy / 2 }, { -sx / 2, sy / 2 } }, sz) end
function G.disc(r, fn, o)
	o = o or {}
	local n, rings, thick, m = count(o.n or 40, 14), count(o.rings or 12, 4), o.thick or 0.4, new()
	local rows = {}
	for i = 1, rings do
		rows[i] = {}
		for k = 1, n do local a = 2 * pi * (k - 1) / n; local x, z = sin(a) * r * i / rings, cos(a) * r * i / rings; rows[i][k] = vert(m, V3(x, fn(x, z), z)) end
	end
	local mid, under, low = vert(m, V3(0, fn(0, 0), 0)), {}, vert(m, V3(0, -thick, 0))
	for k = 1, n do local p = m.v[rows[rings][k]]; under[k] = vert(m, V3(p.X, -thick, p.Z)) end
	for k = 1, n do
		local j = k % n + 1
		tri(m, mid, rows[1][k], rows[1][j])
		for i = 1, rings - 1 do tri(m, rows[i][k], rows[i + 1][k], rows[i + 1][j]); tri(m, rows[i][k], rows[i + 1][j], rows[i][j]) end
		tri(m, rows[rings][k], under[k], under[j]); tri(m, rows[rings][k], under[j], rows[rings][j])
		tri(m, low, under[j], under[k])
	end
	return m
end
function G.curve(pts)
	local n, d, m = #pts, {}, {}
	for i = 1, n - 1 do d[i] = (pts[i + 1][2] - pts[i][2]) / (pts[i + 1][1] - pts[i][1]) end
	m[1], m[n] = d[1], d[n - 1]
	for i = 2, n - 1 do m[i] = d[i - 1] * d[i] <= 0 and 0 or 2 * d[i - 1] * d[i] / (d[i - 1] + d[i]) end
	return function(x)
		if x <= pts[1][1] then return pts[1][2] end
		if x >= pts[n][1] then return pts[n][2] end
		local i = 1
		while pts[i + 1][1] < x do i += 1 end
		local a, b = pts[i], pts[i + 1]
		local h = b[1] - a[1]
		local t = (x - a[1]) / h
		local t2, t3 = t * t, t * t * t
		return (2 * t3 - 3 * t2 + 1) * a[2] + (t3 - 2 * t2 + t) * h * m[i] + (3 * t2 - 2 * t3) * b[2] + (t3 - t2) * h * m[i + 1]
	end
end
function G.skin(fn, o)
	o = o or {}
	local nu, nv, out, deep, m, e = count(o.nu or 8, 3), count(o.nv or 6, 3), o.out or 0.08, o.deep or 0.15, new(), 2e-3
	local A, B = {}, {}
	for i = 0, nu do
		A[i], B[i] = {}, {}
		for j = 0, nv do
			local s, t = i / nu, j / nv
			local p = fn(s, t)
			local n = (fn(min(s + e, 1), t) - fn(max(s - e, 0), t)):Cross(fn(s, min(t + e, 1)) - fn(s, max(t - e, 0)))
			if n.Magnitude < 1e-12 then local s2, t2 = 0.5 + (s - 0.5) * 0.98, 0.5 + (t - 0.5) * 0.98; n = (fn(s2 + e, t2) - fn(s2 - e, t2)):Cross(fn(s2, t2 + e) - fn(s2, t2 - e)) end
			n = n.Magnitude > 1e-12 and n.Unit or Vector3.yAxis
			local mid = type(o.mid) == "function" and o.mid(p) or o.mid or Vector3.zero
			if n:Dot(p - mid) < 0 then n = -n end
			A[i][j], B[i][j] = vert(m, p + n * out), vert(m, p - n * deep)
		end
	end
	local function quad(a, b, c, d) tri(m, a, b, c); tri(m, a, c, d) end
	for i = 0, nu - 1 do for j = 0, nv - 1 do
		quad(A[i][j], A[i + 1][j], A[i + 1][j + 1], A[i][j + 1])
		quad(B[i][j], B[i][j + 1], B[i + 1][j + 1], B[i + 1][j])
	end end
	for i = 0, nu - 1 do quad(B[i][0], B[i + 1][0], A[i + 1][0], A[i][0]); quad(A[i][nv], A[i + 1][nv], B[i + 1][nv], B[i][nv]) end
	for j = 0, nv - 1 do quad(A[0][j], A[0][j + 1], B[0][j + 1], B[0][j]); quad(B[nu][j], B[nu][j + 1], A[nu][j + 1], A[nu][j]) end
	return m
end
-- changes
function G.move(m, cf) local r = { v = {}, f = m.f }; for i, p in m.v do r.v[i] = cf * p end; return r end
function G.scale(m, sx, sy, sz)
	local r = { v = {}, f = {} }
	for i, p in m.v do r.v[i] = V3(p.X * sx, p.Y * sy, p.Z * sz) end
	for i, t in m.f do r.f[i] = sx * sy * sz < 0 and { t[1], t[3], t[2] } or t end
	return r
end
local function volume(m) local s = 0; for _, t in m.f do s += m.v[t[1]]:Dot(m.v[t[2]]:Cross(m.v[t[3]])) end return s end
local function outwards(m) -- all triangles look out
	if volume(m) >= 0 then return m end
	local r = { v = m.v, f = {} }
	for i, t in m.f do r.f[i] = { t[1], t[3], t[2] } end
	return r
end
function G.mirrorZ(m) return G.scale(m, 1, 1, -1) end
function G.join(...)
	local r = new()
	for _, m in { ... } do m = outwards(m); local k = #r.v; for _, p in m.v do table.insert(r.v, p) end; for _, t in m.f do table.insert(r.f, { t[1] + k, t[2] + k, t[3] + k }) end end
	return r
end

function G.spin(mesh, n, axis, fn)
	local list = {}
	for i = 1, n do
		local a = -2 * pi * (i - 1) / n -- clockwise for the viewer, copy 1 is at 12 o'clock
		local m = mesh
		if fn then m = fn(i) if m == nil or m == true then m = mesh end end
		if m then table.insert(list, G.move(m, axis == "x" and CFrame.Angles(a, 0, 0) or axis == "y" and CFrame.Angles(0, a, 0) or CFrame.Angles(0, 0, a))) end
	end
	return G.join(table.unpack(list))
end

function G.both(m) return G.join(m, G.mirrorZ(m)) end

---------------------------------------------------------------- finished drawings (raw: the normals are made already): several colors in one shape, cuts, clean studs
local WHITE = Color3.new(1, 1, 1)
local function ready(m, crease) if m.raw then return m.v, m.f, m.n, m.c end return Shapes.prepare(m, crease) end
-- several pieces with their own colors in one shape: { { mesh, color or function(point) -> color, crease }, ... }
function G.tint(list, crease)
	local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
	for _, q in list do
		local v, f, corner = ready(q[1], q[3] or crease)
		local first, col = #out.v, q[2]
		for _, p in v do table.insert(out.v, p) end
		for i, t in f do
			table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, corner[i])
			table.insert(out.c, type(col) == "function" and col((v[t[1]] + v[t[2]] + v[t[3]]) / 3) or col)
		end
	end
	return out
end
-- cuts a drawing along a line. fn(point) = how far inside (above 0) or outside (below 0) a point is. Gives back the inner and the outer part. The shading runs on over the cut
function G.split(m, fn, crease)
	local v, f, corner, tone = ready(m, crease)
	local A, B, d, cuts = {}, {}, {}, {}
	for _, r in { A, B } do r.v, r.f, r.n, r.c, r.key, r.raw = {}, {}, {}, tone and {} or nil, {}, true end
	for i, p in v do d[i] = fn(p) end
	local function put(r, poly, i)
		local ids = {}
		for k, q in poly do
			local p = q[1]
			local key = floor(p.X * 5000 + 0.5) .. "," .. floor(p.Y * 5000 + 0.5) .. "," .. floor(p.Z * 5000 + 0.5)
			if not r.key[key] then table.insert(r.v, p); r.key[key] = #r.v end
			ids[k] = r.key[key]
		end
		for k = 2, #poly - 1 do
			local a, b, e = ids[1], ids[k], ids[k + 1]
			if a ~= b and b ~= e and a ~= e then table.insert(r.f, { a, b, e }); table.insert(r.n, { poly[1][2], poly[k][2], poly[k + 1][2] }); if tone then table.insert(r.c, tone[i]) end end
		end
	end
	local function crossing(a, b) -- where the line meets the edge between points a and b, the same for both triangles there
		if a > b then a, b = b, a end
		local key = a * 100000 + b
		if not cuts[key] then
			local k0, k1, d0 = 0, 1, d[a]
			local k = d[a] / (d[a] - d[b])
			for _ = 1, 5 do
				local e = fn(v[a]:Lerp(v[b], k))
				if (e > 0) == (d0 > 0) then k0 = k else k1 = k end
				k = (k0 + k1) / 2
			end
			cuts[key] = k
		end
		return a, b, cuts[key]
	end
	for i, t in f do
		local x, y, z = d[t[1]], d[t[2]], d[t[3]]
		local tri = { { v[t[1]], corner[i][1] }, { v[t[2]], corner[i][2] }, { v[t[3]], corner[i][3] } }
		if x >= 0 and y >= 0 and z >= 0 then put(A, tri, i) elseif x <= 0 and y <= 0 and z <= 0 then put(B, tri, i) else
			local inner, outer = {}, {}
			for k = 1, 3 do
				local j = k % 3 + 1
				local a, b = d[t[k]], d[t[j]]
				if a >= 0 then table.insert(inner, tri[k]) end
				if a <= 0 then table.insert(outer, tri[k]) end
				if (a < 0 and b > 0) or (a > 0 and b < 0) then
					local p, q, w = crossing(t[k], t[j])
					local e = { v[p]:Lerp(v[q], w), (p == t[k] and tri[k][2]:Lerp(tri[j][2], w) or tri[j][2]:Lerp(tri[k][2], w)).Unit }
					table.insert(inner, e); table.insert(outer, e)
				end
			end
			if #inner >= 3 then put(A, inner, i) end
			if #outer >= 3 then put(B, outer, i) end
		end
	end
	return A, B
end
--[[ STUDS ON ROUND BODIES. The game looks at the BOX around a shape to decide from which side it lays the studs on. In the long flat box of a car or a shoe every round place gets smeared studs.
	So a studded body is cut into cells that all have the same box, nearly a cube, and sit a whole number of studs apart. Every slope now gets its studs from the right side,
	and the pattern runs on from cell to cell, so nobody sees the cuts (the normals are made before the cut). Two tiny specks (0.004) in the corners hold each box open.
	bump = size of the studs, room = { lowest, highest corner }: no box goes beyond that. most = biggest cell, thin plates may stay in one. Gives back a list of drawings ]]
function G.cells(m, bump, room, crease, most)
	local v, f, corner, tone = ready(m, crease)
	local lo, hi = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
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
			if r1 - r0 > 2 * big then c0[a] = math.clamp(c0[a], r0 + big, r1 - big) else c0[a] = (r0 + r1) / 2 end
			c0[a] = max(min(c0[a], lo[a] + big), hi[a] - big)
		end
		local last = c0[a] + (n[a] - 1) * step[a]
		half[a] = max(c0[a] - lo[a], hi[a] - last, min(big, c0[a] - r0, r1 - last))
	end
	local list, at = {}, {}
	local function cell(i, j, k)
		local id = i * 10000 + j * 100 + k
		if not at[id] then at[id] = { mid = V3(c0.X + i * step.X, c0.Y + j * step.Y, c0.Z + k * step.Z), key = {}, v = {}, f = {}, n = {}, c = tone and {} or nil, raw = true }; table.insert(list, at[id]) end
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
		local tri, a0, a1 = {}, V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
		for k = 1, 3 do tri[k] = { v[t[k]], corner[i][k] }; a0, a1 = a0:Min(v[t[k]]), a1:Max(v[t[k]]) end
		local function range(a) if n[a] == 1 then return 0, 0 end return math.clamp(floor((a0[a] - c0[a]) / step[a] + 0.5), 0, n[a] - 1), math.clamp(floor((a1[a] - c0[a]) / step[a] + 0.5), 0, n[a] - 1) end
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
			local w, k = p.mid + V3(half.X, half.Y, half.Z) * q, #p.v
			for _, d in { V3(0, 0, 0), V3(0.004, 0, 0), V3(0, 0.004, 0) } do table.insert(p.v, w - d * q) end
			table.insert(p.f, { k + 1, k + 2, k + 3 }); table.insert(p.n, { V3(0, 0, 1), V3(0, 0, 1), V3(0, 0, 1) })
			if tone then table.insert(p.c, WHITE) end
		end
		p.key, p.mid = nil, nil
	end
	return list
end
--[[ a long body (car, cabin, shoe, animal) along X from lines read off a photo. Every line is a list { {x, value}, ... } or one number:
	mid    height of the middle line (hood, roof, boot)       edge   height of the shoulder, where the side turns into the top
	wide   half width at the shoulder                          foot   half width at the bottom (default: wide - 0.4)
	round  radius of the shoulder                              low    height of the lower edge
	arches = { { x, y, radius }, ... }  wheel cut-outs         from, to = first and last x        bulge = 2 bulging sides, 1 flat sides
	Gives back a surface with
	  .mesh(x0, x1)     the closed body between two x
	  .side(x, y)  .top(x, z)  .front(z, y)  .back(z, y)   points on the surface (z above 0), to lay panels on it
	  .panel(fn, opts)  a panel on it, like G.skin.  .pair(fn, opts)  the same on both sides (z and -z) as one mesh
	  .line.mid(x)  .line.edge(x) ...  the lines you gave ]]
function G.shell(o)
	local f = {}
	for _, k in { "mid", "edge", "wide", "foot", "round", "low" } do
		local v = o[k]
		if v ~= nil then f[k] = type(v) == "number" and function() return v end or G.curve(v) end
	end
	f.foot = f.foot or function(x) return f.wide(x) - 0.4 end
	f.round = f.round or function() return 1.2 end
	local S = { from = o.from, to = o.to, line = f }
	local function low(x)
		local y = f.low(x)
		for _, a in o.arches or {} do local d = abs(x - a[1]); if d < a[3] then y = max(y, a[2] + sqrt(a[3] ^ 2 - d * d)) end end
		return y
	end
	local function dims(x)
		local w, e, b = f.wide(x), f.edge(x), f.low(x)
		return w, e, b, max(0.05, min(f.round(x), w * 0.7, (e - b) * 0.8))
	end
	local function sideZ(x, y)
		local w, e, b, r = dims(x)
		local y1 = e - r
		if y >= e then return w - r end
		if y > y1 then return w - r + sqrt(max(0, r * r - (y - y1) ^ 2)) end
		local k = math.clamp((y - b) / max(y1 - b, 0.01), 0, 1)
		return f.foot(x) + (w - f.foot(x)) * (1 - (1 - k) ^ (o.bulge or 2))
	end
	local function topY(x, z)
		local w, e, _, r = dims(x)
		z = abs(z)
		if z >= w then return e - r end
		if z > w - r then return e - r + sqrt(max(0, r * r - (z - w + r) ^ 2)) end
		local k = 1 - z / max(w - r, 0.01)
		return e + (f.mid(x) - e) * k * k * (3 - 2 * k)
	end
	function S.side(x, y) return V3(x, y, sideZ(x, y)) end
	function S.top(x, z) return V3(x, topY(x, z), z) end
	local function find(z, y, x0, x1) -- walks from outside (x0) to inside (x1)
		for _ = 1, 26 do local x = (x0 + x1) / 2; if abs(z) <= sideZ(x, y) and y <= topY(x, z) then x1 = x else x0 = x end end
		return V3(x1, y, z)
	end
	function S.front(z, y) return find(z, y, o.from, o.from + (o.to - o.from) * 0.35) end
	function S.back(z, y) return find(z, y, o.to, o.to - (o.to - o.from) * 0.35) end
	function S.mid(p) local q = (o.to - o.from) * 0.15; local x = math.clamp(p.X, o.from + q, o.to - q); return V3(x, (f.low(x) + f.edge(x)) / 2, 0) end -- a point inside
	function S.mesh(x0, x1, step)
		local xs = { x0, x1 }
		local function put(x) if x > x0 + 0.02 and x < x1 - 0.02 then table.insert(xs, x) end end
		step = (step or 0.8) / Q
		local h5, h6 = count(5, 3), count(6, 3)
		for i = 1, math.floor((x1 - x0) / step) do put(x0 + i * step) end
		for _, q in { 0.12, 0.3, 0.55, 0.9 } do put(o.from + q); put(o.to - q) end
		for _, a in o.arches or {} do for i = 0, 12 do put(a[1] - cos(rad(15 * i)) * a[3] * 0.9999) end; put(a[1] - a[3] - 0.03); put(a[1] + a[3] + 0.03) end
		table.sort(xs)
		local rows = {}
		for i, x in xs do
			if i == 1 or x - xs[i - 1] > 0.015 then
				local w, e, b, r = dims(x)
				local L, half = low(x), {}
				for k = 0, h5 do local y = b + (e - r - b) * k / h5; table.insert(half, V3(x, max(y, L), sideZ(x, max(y, L)))) end
				for k = 1, h5 do local a = rad(90 / h5 * k); local y = e - r + r * sin(a); table.insert(half, V3(x, max(y, L), max(y, L) == y and w - r + r * cos(a) or sideZ(x, L))) end
				for k = 1, h6 do local z = (w - r) * (1 - k / h6); table.insert(half, V3(x, max(topY(x, z), L), z)) end
				local row = {}
				for _, p in half do table.insert(row, p) end
				for k = #half - 1, 1, -1 do local p = half[k]; table.insert(row, V3(p.X, p.Y, -p.Z)) end
				table.insert(rows, row)
			end
		end
		return G.loft(rows)
	end
	function S.panel(fn, p) p = p or {}; p.mid = p.mid or S.mid; return G.skin(fn, p) end
	function S.pair(fn, p) return G.both(S.panel(fn, p)) end
	return S
end

---------------------------------------------------------------- ready shapes, each in a box of 1 x 1 x 1
local function unit(m) -- stretch to exactly 1 x 1 x 1 around the middle
	local a, b = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
	for _, p in m.v do a = a:Min(p); b = b:Max(p) end
	local s, c = b - a, (a + b) / 2
	for i, p in m.v do m.v[i] = (p - c) / s end
	return m
end
local function quarter(n, r) local t = { { -0.5, -0.5 } }; for _, p in G.arc(-0.5, -0.5, r or 1, 0, 90, n or 14) do table.insert(t, p) end; return t end
local function alongX(m) return G.move(m, CFrame.Angles(0, pi / 2, 0)) end -- outline drawn in X/Y -> its x runs towards the viewer... see LIB
local LIB = {}
Shapes.LIB = LIB
-- a slope that bulges out: tall at the back (-Z), round down to the front, like a wedge with yaw 0
LIB.quarter = function() return unit(G.move(G.extrude(quarter(16), 1), CFrame.Angles(0, -pi / 2, 0))) end
-- the same, but hollow like a skate ramp
LIB.cove = function() local t = { { -0.5, -0.5 }, { 0.5, -0.5 } }; for _, p in G.arc(0.5, 0.5, 0.94, 270, 180, 14) do table.insert(t, p) end; table.insert(t, { -0.5, 0.5 }); return unit(G.move(G.extrude(t, 1), CFrame.Angles(0, -pi / 2, 0))) end
-- half a barrel lying along X, flat bottom
LIB.hump = function() return unit(G.move(G.extrude(G.arc(0, 0, 1, 0, 180, 24), 1), CFrame.Angles(0, pi / 2, 0))) end
LIB.oval = function() return unit(G.lathe({ { 1, 0 }, { 1, 1 } }, { n = 40 })) end -- a pipe that may be wider than deep, stands on Y
LIB.ovalsoft = function() return unit(G.lathe({ { 0.86, 0 }, { 0.96, 0.04 }, { 1, 0.14 }, { 1, 0.86 }, { 0.96, 0.96 }, { 0.86, 1 } }, { n = 40 })) end -- the same with soft edges
LIB.egg = function() return unit(G.super(2, 2, { n = 16 })) end -- ball that can be stretched
LIB.pillow = function() return unit(G.super(3, 3, { n = 18 })) end
LIB.soft = function() return unit(G.super(6, 6, { n = 20 })) end -- box with soft edges and corners
LIB.dome = function() local p = {}; for i = 0, 12 do local a = rad(90 * i / 12); table.insert(p, { cos(a), sin(a) }) end; p[#p][1] = 0; return unit(G.lathe(p, { n = 32 })) end -- half a ball, flat bottom
LIB.nose = function() local p = {}; for i = 0, 12 do local a = rad(90 * i / 12); table.insert(p, { cos(a), sin(a) }) end; p[#p][1] = 0; return unit(G.lathe(p, { n = 24, arc = 180, from = -90 })) end -- quarter ball: flat bottom and flat back, round to the front and the sides
LIB.knob = function() local p = {}; for i = 0, 12 do local a = rad(90 * i / 12); table.insert(p, { cos(a), sin(a) }) end; p[#p][1] = 0; return unit(G.lathe(p, { n = 14, arc = 90 })) end -- eighth of a ball: rounds the corner at +X +Y +Z
for k, r in { taper80 = 0.8, taper60 = 0.6, taper40 = 0.4 } do LIB[k] = function() return unit(G.lathe({ { 1, 0 }, { r, 1 } }, { n = 32 })) end end -- cone without tip, the number is the top in percent
LIB.cone = function() return unit(G.lathe({ { 1, 0 }, { 0, 1 } }, { n = 32 })) end
local function hip(k) return function() return unit(G.loft({ { V3(-1, 0, 1), V3(1, 0, 1), V3(1, 0, -1), V3(-1, 0, -1) }, { V3(-k, 1, k), V3(k, 1, k), V3(k, 1, -k), V3(-k, 1, -k) } })) end end
LIB.hip80, LIB.hip60 = hip(0.8), hip(0.6) -- box that gets narrower to the top on all four sides
for k, r in { ring90 = 0.9, ring80 = 0.8, ring60 = 0.6 } do LIB[k] = function() return unit(G.lathe({ { r, 0 }, { 0.985, 0 }, { 1, 0.06 }, { 1, 0.94 }, { 0.985, 1 }, { r, 1 } }, { n = 40, closed = true })) end end -- flat ring, stands on Y, the number is the hole in percent
for k, r in { torus = 0.12, torusfat = 0.2 } do LIB[k] = function() return unit(G.lathe(G.circle(r, 12, 1 - r, 0), { n = 36, closed = true })) end end -- round ring
LIB.arch = function() local a, i = G.arc(0, 0, 1, 0, 180, 24), G.arc(0, 0, 0.8, 180, 0, 24); for _, p in i do table.insert(a, p) end; return unit(G.extrude(a, 1)) end -- half ring that faces the viewer, make it twice as wide as high
LIB.bow = function() local a, i = G.arc(0, 0, 1, 0, 90, 14), G.arc(0, 0, 0.8, 90, 0, 14); for _, p in i do table.insert(a, p) end; return unit(G.extrude(a, 1)) end -- quarter ring that faces the viewer: middle at -X -Y
LIB.fender = function() local t = { { -0.5, 0 }, { -0.5, 0.5 }, { 0.5, 0.5 }, { 0.5, 0 } }; for _, p in G.arc(0, 0, 0.43, 0, 180, 24) do table.insert(t, p) end; return unit(G.extrude(t, 1)) end -- plate with a half-round wheel cut-out (86 % of the width), make it twice as wide as high
LIB.hex = function() return unit(G.extrude(G.poly(6, 1, 0), 1, { up = true })) end -- stands on Y. Regular when sx = 1.155 * sz
LIB.oct = function() return unit(G.extrude(G.poly(8, 1, 22.5), 1, { up = true })) end
LIB.gem = function() return unit(G.lathe({ { 0, 0 }, { 1, 0.6 }, { 1, 0.66 }, { 0.62, 1 } }, { n = 8 })) end -- cut stone, flat table on top
LIB.gemtop = function() return unit(G.lathe({ { 1, 0 }, { 1, 0.25 }, { 0.62, 1 } }, { n = 8 })) end -- only the upper half, to lie on a surface
LIB.drop = function() local p = {}; for i = 0, 16 do local a = rad(180 * i / 16 - 90); local y = sin(a); table.insert(p, { cos(a) * (1 - 0.42 * (y + 1) / 2 - (y > 0 and 0.35 * y or 0)), y + (y > 0 and y * y * 0.7 or 0) }) end; p[1][1] = 0; p[#p][1] = 0; return unit(G.lathe(p, { n = 24 })) end -- tip up
LIB.star = function() return unit(G.extrude(G.star(5, 1, 0.45), 0.5, { bevel = 0.08 })) end -- faces the viewer
LIB.heart = function() local t = {}; for i = 0, 35 do local a = 2 * pi * i / 36; table.insert(t, { 16 * sin(a) ^ 3, 13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a) }) end; return unit(G.extrude(t, 8, { bevel = 1.6 })) end -- faces the viewer
LIB.knurl = function() return unit(G.extrude(G.gear(28, 1, 0.93), 1, { up = true })) end -- round with fine ridges: knobs, lens rings, watch crowns. Stands on Y
LIB.cog = function() return unit(G.extrude(G.gear(12, 1, 0.78), 1, { up = true })) end -- toothed wheel, stands on Y
local function leaf(widest) return function()
	local rows, n = {}, 14
	for i = 0, n do
		local k = i / n
		local w = max(0.02, (k < widest and sin(pi / 2 * k / widest) or cos(pi / 2 * (k - widest) / (1 - widest)) ^ 0.8))
		local t = 0.25 + 0.75 * w
		rows[i + 1] = { V3(w, k * 2, 0), V3(w * 0.45, k * 2, 0.5 * t), V3(0, k * 2, 0.62 * t), V3(-w * 0.45, k * 2, 0.5 * t), V3(-w, k * 2, 0), V3(-w * 0.45, k * 2, -0.5 * t), V3(0, k * 2, -0.62 * t), V3(w * 0.45, k * 2, -0.5 * t) }
	end
	return unit(G.loft(rows))
end end
LIB.leaf = leaf(0.42) -- pointed at both ends, tip up, faces the viewer: leaves, feathers, flames
LIB.petal = leaf(0.72) -- narrow foot, round top: petals, feathers, ears
LIB.horn = function() local pts, r = {}, {}; for i = 0, 14 do local k = i / 14; local a = rad(75 * k); table.insert(pts, V3(0, sin(a) * 1.9, (1 - cos(a)) * 1.9)); table.insert(r, 0.55 * (1 - k) + 0.02) end; return unit(G.tube(pts, r, { n = 14 })) end -- bent spike, the tip leans to the front
LIB.elbow = function() local pts = {}; for i = 0, 14 do local a = rad(90 * i / 14); table.insert(pts, V3(cos(a), sin(a), 0)) end; return unit(G.tube(pts, 0.14, { n = 12 })) end -- quarter of a round ring, seen from the front: middle at -X -Y
LIB.tire = function() return unit(G.lathe({ { 0.66, 0.08 }, { 0.74, 0 }, { 0.9, 0 }, { 0.97, 0.07 }, { 1, 0.2 }, { 1, 0.8 }, { 0.97, 0.93 }, { 0.9, 1 }, { 0.74, 1 }, { 0.66, 0.92 } }, { n = 40, closed = true })) end -- car tire, stands on Y, hole 66 %

---------------------------------------------------------------- from points to a Roblox mesh
local function prepare(m, crease) -- weld, turn outwards, normals for every corner
	local key, ids, v = {}, {}, {}
	for i, p in m.v do
		local k = string.format("%d,%d,%d", floor(p.X * 5000 + 0.5), floor(p.Y * 5000 + 0.5), floor(p.Z * 5000 + 0.5))
		if not key[k] then table.insert(v, p); key[k] = #v end
		ids[i] = key[k]
	end
	local f, vol = {}, 0
	for _, t in m.f do
		local a, b, c = ids[t[1]], ids[t[2]], ids[t[3]]
		if a ~= b and b ~= c and a ~= c and (v[b] - v[a]):Cross(v[c] - v[a]).Magnitude > 1e-9 then
			table.insert(f, { a, b, c })
			vol += v[a]:Dot(v[b]:Cross(v[c]))
		end
	end
	if vol < 0 then for _, t in f do t[2], t[3] = t[3], t[2] end end
	local fn, at = {}, {}
	for i, t in f do
		local n = (v[t[2]] - v[t[1]]):Cross(v[t[3]] - v[t[1]])
		fn[i] = n
		for _, k in t do at[k] = at[k] or {}; table.insert(at[k], i) end
	end
	local lim, corner = cos(rad(crease or 38)), {}
	for i, t in f do
		local u = fn[i].Unit
		corner[i] = {}
		for k, id in t do
			local s = Vector3.zero
			for _, j in at[id] do if fn[j].Unit:Dot(u) > lim then s += fn[j] end end
			corner[i][k] = s.Magnitude > 1e-9 and s.Unit or u
		end
	end
	return v, f, corner
end
Shapes.prepare = prepare
local TURN = CFrame.Angles(0, pi, 0) -- like the boxes of the Kit: turned half round, so the painted shadow of the studs falls down and not up

-- returns the raw parts of a shape: points in a 1 x 1 x 1 box, plus its true size and middle
-- One point that is no number (0 / 0, root of a negative number, Unit of a zero vector) or endlessly far away makes Studio hang for good, so such a drawing stops here
local function data(mesh, crease, name)
	local a, b = V3(1e9, 1e9, 1e9), V3(-1e9, -1e9, -1e9)
	for i, p in mesh.v do
		if p ~= p or p.Magnitude > 1e4 then error(string.format("shape %s: point %d of %d is at %s, that would freeze Studio. Look for 0 / 0, a root or power of a negative number, or .Unit of a zero vector", tostring(name or "?"), i, #mesh.v, tostring(p)), 0) end
		a = a:Min(p); b = b:Max(p)
	end
	if #mesh.f == 0 then error("shape " .. tostring(name or "?") .. " has no triangles", 0) end
	local size, mid = b - a, (a + b) / 2
	if mesh.raw then return { v = mesh.v, f = mesh.f, n = mesh.n, c = mesh.c, size = size, mid = mid } end -- finished already, with own normals and a color per triangle (Bake.luau)
	local v, f, corner = prepare(mesh, crease)
	return { v = v, f = f, n = corner, size = size, mid = mid }
end
function Shapes.data(name, make, crease) -- only the points, nothing is made in Studio
	return data(make and make(G) or (LIB[name] or error("unknown shape " .. tostring(name)))(), crease, name)
end
local function hash(d) -- a short number that changes when the shape changes
	local h = #d.v * 31 + #d.f
	for i, p in d.v do h = (h * 33 + floor((p.X + p.Y * 3 + p.Z * 7) * 500 + 0.5) + i) % 2147483647 end
	for i, t in d.f do -- the triangles and how they are shaded count too: the same points can be a hard or a soft edge
		local n = d.n[i]
		h = (h * 33 + t[1] + t[2] * 3 + t[3] * 7 + floor((n[1].X + n[2].Y * 3 + n[3].Z * 7) * 50 + 0.5)) % 2147483647
	end
	for _, c in d.c or {} do h = (h * 33 + floor(c.R * 255 + 0.5) * 7 + floor(c.G * 255 + 0.5) * 3 + floor(c.B * 255 + 0.5)) % 2147483647 end
	return h
end
Shapes.hash = hash
local function editable(d)
	local em = AssetService:CreateEditableMesh()
	local vid, nid, cid = {}, {}, {}
	for i, p in d.v do
		local q = TURN * ((p - d.mid) / d.size) -- unit box: the part's Size gives the true size
		vid[i] = em:AddVertex(q)
	end
	local flip = d.size
	for i, t in d.f do
		local face = em:AddTriangle(vid[t[1]], vid[t[2]], vid[t[3]])
		local ns = {}
		for k = 1, 3 do
			local n = d.n[i][k]
			n = (TURN * V3(n.X * flip.X, n.Y * flip.Y, n.Z * flip.Z)).Unit -- normals of the squeezed unit box. Roblox stretches them back
			local key = string.format("%d,%d,%d", floor(n.X * 400 + 0.5), floor(n.Y * 400 + 0.5), floor(n.Z * 400 + 0.5))
			nid[key] = nid[key] or em:AddNormal(n)
			ns[k] = nid[key]
		end
		em:SetFaceNormals(face, ns)
		local c = d.c and d.c[i]
		if c then
			local key = c:ToHex()
			cid[key] = cid[key] or em:AddColor(c, 1)
			em:SetFaceColors(face, { cid[key], cid[key], cid[key] })
		end
	end
	return em
end
Shapes.editable = editable

local cache = {} -- name -> { part, size, mid, uploaded }
Shapes.live = {} -- the meshes that only exist in this Studio session. The lab destroys them on its next run, they take a lot of memory
Shapes.small = false -- Film.luau turns this on in the running game
Shapes.used = {} -- name -> { data, hash, uploaded }: every shape that was built
-- the list of all uploaded shapes: name -> { asset number, check number of the drawing, size =, mid = }, size and middle in design units
function Shapes.readList(text) -- as Publish.luau writes it, with the digits 0 to z
	local function num(s) return (string.sub(s, 1, 1) == "-" and -tonumber(string.sub(s, 2), 36) or tonumber(s, 36)) / 10000 end
	local t = {}
	for name, id, sum, a, b, c, x, y, z in string.gmatch(text, "(%S+) (%w+) (%w+) (%w+),(%w+),(%w+),(%-?%w+),(%-?%w+),(%-?%w+)\n") do
		t[name] = { tonumber(id, 36), tonumber(sum, 36), size = V3(num(a), num(b), num(c)), mid = V3(num(x), num(y), num(z)) }
	end
	return t
end
local IDS = script.Parent:FindFirstChild("ShapeIds") and Shapes.readList(require(script.Parent.ShapeIds)) or {}
Shapes.IDS = IDS
-- While building, every shape is drawn and compared with the list, so a changed drawing is noticed. The running game does not draw: it takes number, size and middle from the list.
-- That is 60 times faster, and a color that lies exactly on a rounding border cannot give it another check number
Shapes.quick = game:GetService("RunService"):IsRunning() -- Film.luau turns it off to show shapes that are not uploaded yet
function Shapes.known(name) return Shapes.quick and IDS[name] or nil end -- the line of the list, when it may be used without drawing
function Shapes.pieces(name) -- how many pieces name1, name2 ... of a studded body are in the list. nil = they have to be drawn
	local n = 0
	while Shapes.known(name .. (n + 1)) do n += 1 end
	return n > 0 and n or nil
end
local function template(content)
	local p = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Automatic })
	p.Anchored = true
	return p
end
-- an uploaded shape. A short hiccup of the network must not end in a plain block, so it is tried again
Shapes.failed = {} -- name -> what went wrong. These shapes are missing in the running game until they are built again
local ready = {} -- asset number -> part, loaded in advance
local function fetch(id, name)
	if ready[id] then return ready[id] end
	local ok, p
	for try = 1, 4 do
		ok, p = pcall(template, Content.fromUri("rbxassetid://" .. id))
		if ok then ready[id] = p; Shapes.failed[name] = nil; return p end
		task.wait(try)
	end
	Shapes.failed[name] = tostring(p)
	return nil
end
-- loads all uploaded shapes at once, 24 at a time. One after the other a full build would wait for each of them. Gives back a line for the report
function Shapes.warm()
	local todo, seen, nextOne, running, t0 = {}, {}, 1, 0, os.clock()
	for name, id in IDS do if not ready[id[1]] and not seen[id[1]] then seen[id[1]] = true; table.insert(todo, { id[1], name }) end end
	for _ = 1, 24 do
		running += 1
		task.spawn(function()
			while nextOne <= #todo do
				local q = todo[nextOne]
				nextOne += 1
				fetch(q[1], q[2])
			end
			running -= 1
		end)
	end
	while running > 0 do task.wait() end
	local bad = 0
	for _ in Shapes.failed do bad += 1 end
	return string.format("%d uploaded shapes loaded in %.0f s, %d could not be loaded", #todo, os.clock() - t0, bad)
end
local function block(name, why) -- stands where a shape is missing in the running game, so the rest of the item still appears
	warn("Real or Fake: the shape " .. name .. " is missing, a plain block stands there. " .. tostring(why))
	local p = Instance.new("Part")
	p.Anchored = true
	return p
end
-- make = nil: a ready shape from LIB. Otherwise a function(G) that draws it
Shapes.strict = false -- the lab turns this on: it draws every shape again and notices when one name stands for two different drawings
Shapes.clash = {}
function Shapes.get(name, make, crease)
	local hit = cache[name]
	if hit then
		if Shapes.strict and make and not Shapes.clash[name] and hash(data(make(G), crease, name)) ~= Shapes.used[name].hash then Shapes.clash[name] = true end
		return hit
	end
	local known = Shapes.known(name)
	if known then
		local p = fetch(known[1], name)
		Shapes.used[name] = { uploaded = p ~= nil }
		if not p then return { size = known.size, mid = known.mid, part = block(name, Shapes.failed[name]) } end -- not remembered: the next item tries again
		cache[name] = { size = known.size, mid = known.mid, part = p, uploaded = true }
		return cache[name]
	end
	local lib = LIB[name]
	if not make and not lib then error("unknown shape " .. tostring(name)) end
	local d = data(make and make(G) or lib(), crease, name)
	local h = hash(d)
	local id = IDS[name]
	local e = { size = d.size, mid = d.mid, tris = #d.f }
	if id and id[2] == h then
		local p = fetch(id[1], name)
		if p then e.part, e.uploaded = p, true end
	end
	if not e.part then
		local ok, err = pcall(function()
			local em = editable(d)
			if Shapes.small then -- on a player's device only 8 open drawings fit into the memory. A closed one only needs what is in it, so about 140 thousand triangles fit
				local open = em
				em = AssetService:CreateEditableMeshAsync(Content.fromObject(open), { FixedSize = true })
				open:Destroy()
			end
			table.insert(Shapes.live, em)
			e.part = template(Content.fromObject(em))
		end)
		if not ok then
			if not Shapes.quick then error(err, 0) end
			e.part = block(name, err) -- a game on Roblox may not draw
		end
	end
	Shapes.used[name] = { data = d, hash = h, uploaded = e.uploaded }
	cache[name] = e
	return e
end
-- names of the shapes that were built but are not uploaded: in the running game they would be plain blocks
function Shapes.open()
	local list = {}
	for name, u in Shapes.used do if not u.uploaded then table.insert(list, name) end end
	table.sort(list)
	return list
end
-- a new part of this shape. size = Vector3 in studs, cf = middle
function Shapes.part(name, cf, size, make, crease)
	local e = Shapes.get(name, make, crease)
	local p = e.part:Clone()
	p.Size = size
	p.CFrame = cf * TURN
	return p, e
end
return Shapes
