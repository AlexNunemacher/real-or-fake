--[[ REAL OR FAKE - the cars, second half: the rarest ones. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	A car lies along X: nose at -X, tail at +X, the viewer (+Z) sees its left side. About 28 units long, wheels stand on y = 0. ]]
return function(Items: any)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local max, min, abs, sqrt, sin, cos, rad, clamp, floor = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.clamp, math.floor
	local BLACK, RUBBER = c(18, 19, 24), c(26, 27, 31)

	------------------------------------------------------------------------------------------------ car tools
	local shell = G.shell
	local function pair(S, fn, o) return S.pair(fn, o) end -- a panel on the left AND the right side. fn(s, t) = point on the surface
	local function one(S, fn, o) return S.panel(fn, o) end
	local function lerp(a, b, k) return a + (b - a) * k end
	local function smooth(points, steps) -- soft line through Vector3 points
		local out, n = {}, #points
		for i = 1, n - 1 do for j = 0, steps - 1 do
			local t = j / steps
			local a, b, d, e = points[max(i - 1, 1)], points[i], points[i + 1], points[min(i + 2, n)]
			table.insert(out, 0.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t * t * t))
		end end
		table.insert(out, points[n])
		return out
	end
	local function ribbon(pts, w, d, o) -- a flat line { {x, y}, ... } with width w and depth d, for frames and symbols
		local n, A, B = #pts, {}, {}
		for i, p in pts do
			local a, b = pts[i - 1], pts[i + 1]
			local x1, y1, x2, y2
			if a then local l = sqrt((p[1] - a[1]) ^ 2 + (p[2] - a[2]) ^ 2); x1, y1 = (p[1] - a[1]) / l, (p[2] - a[2]) / l end
			if b then local l = sqrt((b[1] - p[1]) ^ 2 + (b[2] - p[2]) ^ 2); x2, y2 = (b[1] - p[1]) / l, (b[2] - p[2]) / l end
			x1, y1, x2, y2 = x1 or x2, y1 or y2, x2 or x1, y2 or y1
			local nx, ny = -y1 - y2, x1 + x2
			local l = max(sqrt(nx * nx + ny * ny), 1e-6)
			nx, ny = nx / l, ny / l
			local k = (type(w) == "table" and w[i] or w) / 2 / max(0.45, ny * x1 - nx * y1)
			A[i], B[i] = { p[1] + nx * k, p[2] + ny * k }, { p[1] - nx * k, p[2] - ny * k }
		end
		for i = n, 1, -1 do table.insert(A, B[i]) end
		return G.extrude(A, d, o)
	end
	local function onSide(S, x, y) -- place on the left side of a body: z = straight out, y = up along the surface
		local e, p = 0.02, S.side(x, y)
		local r, u = (S.side(x + e, y) - S.side(x - e, y)).Unit, (S.side(x, y + e) - S.side(x, y - e)).Unit
		local n = r:Cross(u).Unit
		return CFrame.fromMatrix(p, r, n:Cross(r), n)
	end
	local function onCar(body, cabin, x, y) -- how far out the car is at this place, body or cabin
		local e = body.line.edge(x)
		if y <= e then return max(body.side(x, y).Z, cabin.side(x, y).Z) end
		local z = cabin.side(x, y).Z
		return y < e + 0.5 and max(z, lerp(body.line.wide(x) - body.line.round(x), z, clamp((y - e) * 2, 0, 1))) or z
	end
	local function wells(list, body) -- dark discs behind the wheels, so nobody can look through the car. list = { { x, y, radius, inner side of the tire }, ... }. body = with a dark wall round the wheel, else the inside of the body shows above the tire
		local t = {}
		for _, q in list do
			table.insert(t, G.move(G.extrude(G.arc(0, 0, q[3], -35, 215, 20), 1), CF(q[1], q[2], q[4] - 0.6)))
			if body then
				local z = 1e9
				for a = 0, 180, 10 do z = min(z, body.side(q[1] + cos(rad(a)) * q[3], q[2] + sin(rad(a)) * q[3]).Z - 0.12) end
				local ring = G.arc(0, 0, q[3], -12, 192, 18)
				for _, p in G.arc(0, 0, q[3] - 0.04, 192, -12, 18) do table.insert(ring, p) end
				table.insert(t, G.move(G.extrude(ring, z - q[4] + 0.15), CF(q[1], q[2], (z + q[4] - 0.15) / 2)))
			end
		end
		return G.both(G.join(table.unpack(t)))
	end
	local function lips(body, arches, thick) -- rolled edge round the wheel openings
		local list = {}
		for _, q in arches do
			local pts = {}
			for i = 0, 18 do local a = rad(lerp(-14, 194, i / 18)); local x, y = q[1] + cos(a) * q[3], q[2] + sin(a) * q[3]; table.insert(pts, V(x, y, body.side(x, y).Z - 0.02)) end
			table.insert(list, G.tube(pts, thick or 0.1, { n = 6 }))
		end
		return G.both(G.join(table.unpack(list)))
	end
	local function nosePlate(body, from, to, more) -- flat plate that follows the nose, seen from above
		local t, o = {}, {}
		for i = 0, 12 do local x = lerp(from - more, to, (i / 12) ^ 1.7); table.insert(t, { x, body.line.foot(x + more) + more * 0.6 }) end
		for _, p in t do table.insert(o, p) end
		for i = #t, 1, -1 do table.insert(o, { t[i][1], -t[i][2] }) end
		return o
	end
	local function bowLine(body, x0, x1) -- even steps along the nose, seen from above: 0 = in front, 1 = round the corner. Gives back x
		local at, sum, out = {}, 0, {}
		for i = 0, 80 do local x = lerp(x0, x1, i / 80); local z = body.line.wide(x); if i > 0 then sum += sqrt((x - at[i].x) ^ 2 + (z - at[i].z) ^ 2) end; at[i + 1] = { x = x, z = z, l = sum } end
		for i, q in at do out[i] = { q.l / sum, q.x } end
		return G.curve(out)
	end
	local function border(S, fn, r) -- chrome line around a panel
		local pts, n = {}, 10
		for i = 0, n - 1 do table.insert(pts, fn(lerp(0.02, 0.98, i / n), 0)) end
		for i = 0, n - 1 do table.insert(pts, fn(1, lerp(0.02, 0.98, i / n))) end
		for i = 0, n - 1 do table.insert(pts, fn(lerp(0.98, 0.02, i / n), 1)) end
		for i = 0, n - 1 do table.insert(pts, fn(0, lerp(0.98, 0.02, i / n))) end
		return G.tube(pts, r, { n = 6, closed = true })
	end
	-- little flat drawings that are laid onto the round body: cf = plane with z = outwards, gives back fn(u, v) = the place on the body below
	local function onto(S, cf)
		local d = -cf.ZVector
		return function(u, v)
			local a, lo, hi = cf * V(u, v, 2), 0, 4
			for _ = 1, 22 do
				local m = (lo + hi) / 2
				local p = a + d * m
				if p.X > S.from and p.X < S.to and abs(p.Z) <= S.side(p.X, p.Y).Z and p.Y <= S.top(p.X, p.Z).Y then hi = m else lo = m end
			end
			return a + d * hi
		end
	end
	local function plane(p, n, up) n = n.Unit; local y = (up - n * up:Dot(n)).Unit; return CFrame.fromMatrix(p, y:Cross(n), y, n) end
	local function spot(S, cf, ru, rv, out, n) -- round spot
		local f = onto(S, cf)
		return G.skin(function(p, t) local a = 2 * math.pi * p; return f(cos(a) * ru * t, sin(a) * (rv or ru) * t) end, { nu = n or 24, nv = ru > 1 and 4 or 2, out = out, mid = S.mid })
	end
	local function outline(S, cf, fn, r, n, up) -- round line on the body, up = how far above it
		local f, pts = onto(S, cf), {}
		for i = 1, n do local u, v = fn(2 * math.pi * i / n); pts[i] = f(u, v) + cf.ZVector * (up or 0) end
		return G.tube(pts, r, { n = 6, closed = true })
	end
	local function oval(w, h, n) local t = {}; for i = 1, n do local a = 2 * math.pi * i / n; t[i] = { cos(a) * w, sin(a) * h } end; return t end
	local TIRE = { { 0.8, 0.08 }, { 0.86, 0 }, { 0.94, 0.01 }, { 0.98, 0.08 }, { 1, 0.22 }, { 1, 0.78 }, { 0.98, 0.92 }, { 0.94, 0.99 }, { 0.86, 1 }, { 0.8, 0.92 } }
	------------------------------------------------------------------------------------------------ skins with real openings
	local ALL = c(255, 255, 255) -- the part of a shape that brings its own colors (G.tint)
	local function sum(...) -- puts drawings together as they are, G.join would turn open ones inside out
		local r = { v = {}, f = {} }
		for _, m in { ... } do local k = #r.v; for _, p in m.v do table.insert(r.v, p) end; for _, t in m.f do table.insert(r.f, { t[1] + k, t[2] + k, t[3] + k }) end end
		return r
	end
	local function twice(m) -- an open drawing and its mirror image on the other side of the car
		local r = { v = {}, f = {} }
		for i, p in m.v do r.v[i] = V(p.X, p.Y, -p.Z) end
		for i, t in m.f do r.f[i] = { t[1], t[3], t[2] } end
		return sum(m, r)
	end
	local function across(ring) local t = {}; for i, p in ring do t[i] = V(p.X, p.Y, -p.Z) end return t end -- the same outline on the other side
	local function shaded(m, crease) -- gives an open drawing its normals, soft up to this angle. The kit turns open ones inside out when most of it looks to the middle
		local key, ids, v, f, fn, at = {}, {}, {}, {}, {}, {}
		for i, p in m.v do
			local k = V(floor(p.X * 5000 + 0.5), floor(p.Y * 5000 + 0.5), floor(p.Z * 5000 + 0.5))
			if not key[k] then table.insert(v, p); key[k] = #v end
			ids[i] = key[k]
		end
		for _, t in m.f do
			local a, b, d = ids[t[1]], ids[t[2]], ids[t[3]]
			local n = (v[b] - v[a]):Cross(v[d] - v[a])
			if n.Magnitude > 1e-9 then
				table.insert(f, { a, b, d }); fn[#f] = n
				for _, k in f[#f] do at[k] = at[k] or {}; table.insert(at[k], #f) end
			end
		end
		local lim, r = cos(rad(crease or 38)), { v = v, f = f, n = {}, raw = true }
		for i, t in f do
			local u = fn[i].Unit
			r.n[i] = {}
			for k, id in t do
				local s = Vector3.zero
				for _, j in at[id] do if fn[j].Unit:Dot(u) > lim then s += fn[j] end end
				r.n[i][k] = s.Magnitude > 1e-9 and s.Unit or u
			end
		end
		return r
	end
	local function bare(m) -- takes the hidden back side away from panels made by skin: half the triangles
		m = G.join(m) -- turns it the right way round first
		local r, id = { v = {}, f = {} }, {}
		for _, t in m.f do if t[1] % 2 == 1 or t[2] % 2 == 1 or t[3] % 2 == 1 then
			local n = {}
			for k, i in t do if not id[i] then table.insert(r.v, m.v[i]); id[i] = #r.v end; n[k] = id[i] end
			table.insert(r.f, n)
		end end
		return r
	end
	local function around(S, x, y0, a) -- the place on a body in this direction, looking from the point x, y0 in its middle. a = 0 straight up, 90 degrees = to the left side
		local lo, hi, sa, ca = 0, 12, sin(a), cos(a)
		for _ = 1, 24 do
			local r = (lo + hi) / 2
			local y, z = y0 + ca * r, abs(sa * r)
			if z <= S.side(x, y).Z and y <= S.top(x, z).Y then lo = r else hi = r end
		end
		return V(x, y0 + ca * lo, sa * lo)
	end
	local function rim(fn, ru, rv, nu, nv) -- the edge of a panel fn(s, t) as a list of points, with round corners. ru, rv = how much of s and t a corner takes
		local t = {}
		local function side(a, b, d, e, n) for i = 0, n do table.insert(t, fn(lerp(a, d, i / n), lerp(b, e, i / n))) end end
		local function corner(x, y, a) for i = 1, 4 do local k = rad(a + 18 * i); table.insert(t, fn(x + cos(k) * ru, y + sin(k) * rv)) end end
		side(ru, 0, 1 - ru, 0, nu); corner(1 - ru, rv, -90); side(1, rv, 1, 1 - rv, nv); corner(1 - ru, 1 - rv, 0)
		side(1 - ru, 1, ru, 1, nu); corner(ru, 1 - rv, 90); side(0, 1 - rv, 0, rv, nv); corner(ru, rv, 180)
		return t
	end
	-- goes on from the edge of a body with more rings { inwards, deep } and closes the last one. ids = the edge, counter-clockwise seen from outside
	-- bent = function(p): the edge counts as flat (x = 0) and every new point is moved by it, for an end that is round seen from above
	-- upright = closes it with strips from the lower to the upper edge instead of a star of triangles: follows an end that is round seen from above, and the studs on it stay in one piece
	local function dent(m, ids, steps, bent, upright)
		local n, mid, axis, flat = #ids, Vector3.zero, Vector3.zero, {}
		for k, i in ids do flat[k] = bent and V(0, m.v[i].Y, m.v[i].Z) or m.v[i]; mid += flat[k] / n end
		for k, p in flat do axis += (p - mid):Cross(flat[k % n + 1] - mid) end
		axis = axis.Unit
		local last = ids
		for _, q in steps do
			local now = {}
			for k, p in flat do
				local a, b = (p - flat[(k - 2) % n + 1]).Unit, (flat[k % n + 1] - p).Unit
				local t = (a + b).Unit
				local new = p + axis:Cross(t) * (q[1] / max(0.6, t:Dot(b))) - axis * q[2]
				table.insert(m.v, bent and bent(new) or new)
				now[k] = #m.v
			end
			for k = 1, n do local j = k % n + 1; table.insert(m.f, { last[k], last[j], now[j] }); table.insert(m.f, { last[k], now[j], now[k] }) end
			last = now
		end
		if upright then
			local function z(k) return m.v[last[k]].Z end
			local from, to = 1, 1
			for k = 2, n do if z(k) < z(from) then from = k end; if z(k) > z(to) then to = k end end
			local a, b = from % n + 1, from -- a walks forward along the edge, b backward
			for _ = 3, n do
				local c, d = a % n + 1, (b - 2) % n + 1
				if b == to or a ~= to and z(c) <= z(d) then table.insert(m.f, { last[a], last[c], last[b] }); a = c else table.insert(m.f, { last[d], last[b], last[a] }); b = d end
			end
			return m
		end
		mid -= axis * steps[#steps][2]
		table.insert(m.v, bent and bent(mid) or mid)
		for k = 1, n do table.insert(m.f, { #m.v, last[k], last[k % n + 1] }) end
		return m
	end
	local function pit(rings, n, open) -- a hollow from several outlines with the same number of points, the outermost first. n = the way out. open = without a floor
		local m, N, mid, turn = { v = {}, f = {} }, #rings[1], Vector3.zero, Vector3.zero
		for _, p in rings[1] do mid += p / N end
		for i, p in rings[1] do turn += (p - mid):Cross(rings[1][i % N + 1] - mid) end
		local back = turn:Dot(n) < 0
		for j, ring in rings do
			for i = 1, N do table.insert(m.v, ring[back and N + 1 - i or i]) end
			if j > 1 then for i = 1, N do local a, b = (j - 2) * N + i, (j - 2) * N + i % N + 1; table.insert(m.f, { a, b, b + N }); table.insert(m.f, { a, b + N, a + N }) end end
		end
		if open then return m end
		local k, low = (#rings - 1) * N, Vector3.zero
		for i = 1, N do low += m.v[k + i] / N end
		table.insert(m.v, low)
		for i = 1, N do table.insert(m.f, { #m.v, k + i, k + i % N + 1 }) end
		return m
	end
	local function sunk(ring, n, list) -- outlines below an opening for pit: { { size, deep }, ... }
		local mid, out = Vector3.zero, {}
		for _, p in ring do mid += p / #ring end
		for j, q in list do out[j] = {}; for i, p in ring do out[j][i] = mid + (p - mid) * q[1] - n * q[2] end end
		return out
	end
	--[[ hide(S, arches, bend): the skin of a G.shell laid out flat, so that windows, lamps and air holes can be real openings. x runs along the car,
		q = 0 is the middle of the roof, 6 the start of the round shoulder, 11 its end, 16 the lower edge, below 0 the right side. bend = function(p), moves every point at the end
		.at(x, q)  the point there
		.mesh(o)   the skin. from, to, step = lines along the car, at = more of them, fine = up to this x twice as many lines across, k = how long one step of q is,
		           holes = { outline (points on the car), ... }, deep = thickness. Gives back the outside, the inside with the edges of the openings, the first and the last edge, the bottom, a collar inside every opening ]]
	local function hide(S, arches, bend)
		local L, H = S.line, {}
		local function dims(x) local w, e, b = L.wide(x), L.edge(x), L.low(x); return w, e, b, max(0.05, min(L.round(x), w * 0.7, (e - b) * 0.8)) end
		function H.at(x, q)
			local w, e, b, r = dims(x)
			local a, y, z = abs(q), 0, 0
			if a <= 6 then z = (w - r) * a / 6; y = S.top(x, z).Y
			elseif a <= 11 then local k = rad(18 * (a - 6)); y, z = e - r + r * cos(k), w - r + r * sin(k)
			else y = lerp(e - r, b, (a - 11) / 5); z = S.side(x, y).Z end
			for _, o in arches or {} do local d = abs(x - o[1]); if d < o[3] then local u = o[2] + sqrt(o[3] ^ 2 - d * d); if y < u then y, z = u, S.side(x, u).Z end end end
			local p = V(x, y, q < 0 and -z or z)
			return bend and bend(p) or p
		end
		local function flat(p) -- the other way round, for a point on the car
			local w, e, b, r = dims(p.X)
			local y, z = p.Y, abs(p.Z)
			local q = z <= w - r and y > e - r and 6 * z / (w - r) or y > e - r and 6 + math.acos(clamp((y - e + r) / r, -1, 1)) / rad(18) or 11 + 5 * (e - r - y) / max(e - r - b, 0.01)
			return p.X, p.Z < 0 and -q or q
		end
		function H.mesh(o)
			local xs, K, holes = { o.from, o.to }, o.k or 0.5, {}
			local function put(x, room) if x > o.from + room and x < o.to - room then for _, u in xs do if abs(u - x) < room then return end end; table.insert(xs, x) end end
			for _, a in arches or {} do for i = 0, 12 do put(a[1] - cos(rad(15 * i)) * a[3] * 0.9999, 0.02) end; put(a[1] - a[3] - 0.03, 0.02); put(a[1] + a[3] + 0.03, 0.02) end
			for _, x in o.at or {} do put(x, 0.05) end
			for i = 1, floor((o.to - o.from) / o.step) do put(o.from + i * o.step, o.step * 0.4) end
			table.sort(xs)
			for i, ring in o.holes or {} do
				local t, a, b = {}, V(1e9, 1e9, 0), V(-1e9, -1e9, 0)
				for k, p in ring do local x, q = flat(p); t[k] = V(x, q * K, 0); a, b = a:Min(t[k]), b:Max(t[k]) end
				holes[i] = { t, a - V(1, 1, 0), b + V(1, 1, 0) }
			end
			local function near(x, q) -- how far inside an opening (below 0 = outside) and the closest place on its edge
				local best, bx, bq, inside, y = 1e9, x, q, false, q * K
				for _, h in holes do if x > h[2].X and x < h[3].X and y > h[2].Y and y < h[3].Y then
					local t, odd = h[1], false
					for i, a in t do
						local b = t[i % #t + 1]
						local dx, dy = b.X - a.X, b.Y - a.Y
						local k = clamp(((x - a.X) * dx + (y - a.Y) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
						local ex, ey = a.X + dx * k, a.Y + dy * k
						local d = (x - ex) ^ 2 + (y - ey) ^ 2
						if d < best then best, bx, bq = d, ex, ey / K end
						if (a.Y > y) ~= (b.Y > y) and x < dx * (y - a.Y) / dy + a.X then odd = not odd end
					end
					inside = inside or odd
				end end
				return (inside and 1 or -1) * sqrt(best), bx, bq
			end
			local X, Q, D, F, rows, cuts = {}, {}, {}, {}, {}, {}
			local function vert(x, q, d) table.insert(X, x); table.insert(Q, q); table.insert(D, d) return #X end
			for i, x in xs do
				local n = x <= (o.fine or -1e9) and 2 or 1
				local room = 0.32 * min(K / n, (xs[i + 1] or 1e9) - x, x - (xs[i - 1] or -1e9))
				rows[i] = { n = n }
				for j = 0, 32 * n do
					local q = j / n - 16
					local d, nx, nq = near(x, q)
					if abs(d) < room and i > 1 and i < #xs and j > 0 and j < 32 * n then rows[i][j + 1] = vert(nx, nq, 0) else rows[i][j + 1] = vert(x, q, d) end -- close to an opening a point moves onto its edge
				end
			end
			local function crossing(a, b) -- where the edge of an opening meets the line between two points
				local key = min(a, b) * 65536 + max(a, b)
				if not cuts[key] then
					if D[a] > 0 then a, b = b, a end
					local k0, k1 = 0, 1
					for _ = 1, 10 do local k = (k0 + k1) / 2; if near(lerp(X[a], X[b], k), lerp(Q[a], Q[b], k)) > 0 then k1 = k else k0 = k end end
					cuts[key] = vert(lerp(X[a], X[b], k0), lerp(Q[a], Q[b], k0), 0)
				end
				return cuts[key]
			end
			local tri
			function tri(...)
				local t, out, inn, poly = { ... }, true, true, {}
				for _, i in t do out = out and D[i] <= 0; inn = inn and D[i] >= 0 end
				if inn and not out then -- all corners lie in openings, but the middle can be the bar between two of them
					local x, q = (X[t[1]] + X[t[2]] + X[t[3]]) / 3, (Q[t[1]] + Q[t[2]] + Q[t[3]]) / 3
					local d = near(x, q)
					if d < -0.01 then local m = vert(x, q, d); for k = 1, 3 do tri(t[k], t[k % 3 + 1], m) end end
					return
				end
				if out then
					if not inn or near((X[t[1]] + X[t[2]] + X[t[3]]) / 3, (Q[t[1]] + Q[t[2]] + Q[t[3]]) / 3) <= 0 then table.insert(F, t) end
					return
				end
				for k = 1, 3 do
					local a, b = t[k], t[k % 3 + 1]
					if D[a] <= 0 then table.insert(poly, a) end
					if D[a] * D[b] < 0 then table.insert(poly, crossing(a, b)) end
				end
				for k = 2, #poly - 1 do table.insert(F, { poly[1], poly[k], poly[k + 1] }) end
			end
			for i = 1, #xs - 1 do
				local A, B = rows[i], rows[i + 1]
				for j = 1, 32 do
					if A.n == B.n then
						for k = 1, A.n do
							local u = (j - 1) * A.n + k
							local a, b, e, d = A[u], A[u + 1], B[u + 1], B[u]
							local one, two = D[a] == 0 and D[e] == 0, D[b] == 0 and D[d] == 0
							if two and not one or one == two and j > 16 then tri(a, b, d); tri(b, e, d) else tri(a, b, e); tri(a, e, d) end
						end
					else local a, b, d = A[2 * j - 1], A[2 * j], A[2 * j + 1]; tri(a, b, B[j]); tri(b, B[j + 1], B[j]); tri(b, d, B[j + 1]) end
				end
			end
			local m, inner, under, N = { v = {}, f = {} }, { v = {}, f = {} }, { v = {}, f = {} }, #X
			for i = 1, N do m.v[i] = H.at(X[i], Q[i]) end
			for _, t in F do local a, b, d = m.v[t[1]], m.v[t[2]], m.v[t[3]]; if (b - a):Cross(d - a).Magnitude > 1e-4 then table.insert(m.f, t) end end
			for i, r in rows do
				table.insert(under.v, m.v[r[1]]); table.insert(under.v, m.v[r[#r]])
				if i > 1 then local k = 2 * i; table.insert(under.f, { k - 3, k - 1, k }); table.insert(under.f, { k - 3, k, k - 2 }) end
			end
			if o.deep then
				local e, once = 0.02, {}
				for i, p in m.v do
					local x, q = clamp(X[i], o.from + e, o.to - e), clamp(Q[i], e - 16, 16 - e)
					inner.v[i] = p - (H.at(x, q + e) - H.at(x, q - e)):Cross(H.at(x + e, q) - H.at(x - e, q)).Unit * o.deep
				end
				for i = 1, N do inner.v[N + i] = m.v[i]:Lerp(inner.v[i], 0.1) end
				for _, t in m.f do
					table.insert(inner.f, { t[1], t[3], t[2] })
					for k = 1, 3 do local a, b = t[k], t[k % 3 + 1]; if D[a] == 0 and D[b] == 0 then local key = min(a, b) * 65536 + max(a, b); if once[key] == nil then once[key] = { a, b } else once[key] = false end end end
				end
				for _, q in once do if q then local a, b = q[1], q[2]; table.insert(inner.f, { N + b, N + a, a }); table.insert(inner.f, { N + b, a, b }) end end
			end
			-- the collar: from the exact edge of every opening a little way inwards, so nobody can look in under the skin
			local collar, once, order, low, e = { v = {}, f = {} }, {}, {}, {}, 0.02
			for _, t in m.f do
				for k = 1, 3 do
					local a, b = t[k], t[k % 3 + 1]
					if D[a] == 0 and D[b] == 0 then
						local key = min(a, b) * 65536 + max(a, b)
						if once[key] == nil then once[key] = { a, b }; table.insert(order, key) else once[key] = false end
					end
				end
			end
			local function below(i)
				if not low[i] then
					local x, q = clamp(X[i], o.from + e, o.to - e), clamp(Q[i], e - 16, 16 - e)
					table.insert(collar.v, m.v[i])
					table.insert(collar.v, m.v[i] - (H.at(x, q + e) - H.at(x, q - e)):Cross(H.at(x + e, q) - H.at(x - e, q)).Unit * 0.13)
					low[i] = #collar.v
				end
				return low[i]
			end
			for _, key in order do
				local q = once[key]
				if q then local a, b = below(q[1]), below(q[2]); table.insert(collar.f, { b - 1, a - 1, a }); table.insert(collar.f, { b - 1, a, b }) end
			end
			local function list(r) return table.move(r, 1, #r, 1, {}) end
			return m, inner, list(rows[1]), list(rows[#rows]), under, collar
		end
		return H
	end
	local function flipped(ids) local t = {}; for i = #ids, 1, -1 do table.insert(t, ids[i]) end return t end
	local function lifted(fn, a, b, d, mid) -- a point d above a panel fn(s, t)
		local p, e = fn(a, b), 0.01
		local n = (fn(a + e, b) - fn(a - e, b)):Cross(fn(a, b + e) - fn(a, b - e)).Unit
		return p + (n:Dot(p - mid) < 0 and -n or n) * d
	end
	local function dense(pts, step) -- more points on a line { {u, y}, ... }, so that it can follow a round wall
		local out = {}
		for i = 1, #pts - 1 do
			local a, b = pts[i], pts[i + 1]
			local n = math.ceil(sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2) / step)
			for k = 0, n - 1 do table.insert(out, { lerp(a[1], b[1], k / n), lerp(a[2], b[2], k / n) }) end
		end
		table.insert(out, pts[#pts])
		return out
	end
	local function strip(pts, w, d0, d1, at, b, i0, i1) -- a bar along { {u, y}, ... } on a round wall. at(u, y, d) = the place d above the wall, d0 and d1 = where it starts and ends, b = round edge. i0, i1 = build only this part, the other points show the way for a joint without a gap
		local rows, n = {}, #pts
		b = b or 0.02
		for i, p in pts do
			local a, e = pts[i - 1], pts[i + 1]
			local x1, y1, x2, y2
			if a then local l = sqrt((p[1] - a[1]) ^ 2 + (p[2] - a[2]) ^ 2); x1, y1 = (p[1] - a[1]) / l, (p[2] - a[2]) / l end
			if e then local l = sqrt((e[1] - p[1]) ^ 2 + (e[2] - p[2]) ^ 2); x2, y2 = (e[1] - p[1]) / l, (e[2] - p[2]) / l end
			x1, y1, x2, y2 = x1 or x2, y1 or y2, x2 or x1, y2 or y1
			local nx, ny = -y1 - y2, x1 + x2
			local l = max(sqrt(nx * nx + ny * ny), 1e-6)
			nx, ny = nx / l, ny / l
			local k = (type(w) == "table" and w[i] or w) / 2 / max(0.5, ny * x1 - nx * y1)
			local row = {}
			for j, q in { { -k, d0 }, { -k, d1 - b }, { b - k, d1 }, { k - b, d1 }, { k, d1 - b }, { k, d0 } } do row[j] = at(p[1] + nx * q[1], p[2] + ny * q[1], q[2]) end
			rows[i] = row
		end
		return G.loft(i0 and table.move(rows, i0, i1, 1, {}) or rows)
	end

	------------------------------------------------------------------------------------------------
	-- BUGNOTTI NOIR: long black one-off. One red light band over the whole round back, six pipes, glowing letters, thin silver spine, dark visor from door to door, swirled wheels.
	-- Measured on six photos: front axle 21 % of the length, rear axle 80 %, windshield 29 to 47 %, highest roof 58 %, side window ends at 64 %
	Items.add("bugnottinoir", { name = "Bugnotti Noir", family = "Cars", level = "Legendary", yaw = -38, row = 22 }, function(s)
		local PAINT, LINE, STEEL, SHINE = c(46, 43, 43), c(92, 90, 91), c(140, 141, 145), c(184, 185, 190)
		local HOLE, NET, SATIN = c(13, 13, 16), c(40, 40, 44), c(28, 28, 32)
		local FX, RX, FR, RR, TAIL = -8.1, 8.4, 1.98, 2.06, 13.6
		local arches = { { FX, FR, FR + 0.25 }, { RX, RR, RR + 0.26 } }
		local body = shell({ -- the first section is the grille: narrow, high and round on top
			from = -14, to = TAIL, low = { { -14, 0.76 }, { -13.75, 0.76 }, { -13.2, 0.78 }, { -11, 0.82 }, { -9, 0.9 }, { 10.6, 0.9 }, { 12, 1.08 }, { TAIL, 1.25 } },
			round = { { -14, 1.13 }, { -13.9, 0.8 }, { -13.7, 0.58 }, { -13.2, 0.62 }, { -12.6, 0.85 }, { -11, 1.25 }, { -8, 1.4 }, { -4, 1.1 }, { 1, 1 }, { 4.5, 1.5 }, { 8, 1.9 }, { 11, 1.6 }, { TAIL, 1.1 } },
			mid = { { -14, 2.92 }, { -13.2, 3.08 }, { -12, 3.42 }, { -10, 3.92 }, { -8, 4.36 }, { -6, 4.77 }, { -4.5, 4.95 }, { 0, 5 }, { 8.5, 5.4 }, { TAIL, 5.05 } },
			edge = { { -14, 2.92 }, { -13.9, 2.68 }, { -13.7, 2.62 }, { -13.3, 2.76 }, { -12.6, 3.12 }, { -11.4, 3.72 }, { -10, 4.3 }, { -8.2, 4.7 }, { -6.5, 4.8 }, { -4.5, 4.78 }, { -2, 4.85 }, { 1, 5 }, { 3.5, 5.28 }, { 6, 5.6 }, { 8.3, 5.76 }, { 10.5, 5.6 }, { 12.4, 5.25 }, { TAIL, 4.95 } },
			wide = { { -14, 1.62 }, { -13.9, 2.4 }, { -13.7, 3.15 }, { -13.2, 4.1 }, { -12.5, 4.9 }, { -11.6, 5.4 }, { -10.4, 5.7 }, { -8.2, 5.82 }, { -6, 5.72 }, { -4, 5.5 }, { -1, 5.35 }, { 2, 5.4 }, { 5, 5.65 }, { 8.3, 5.92 }, { 10.5, 5.88 }, { 12.3, 5.74 }, { TAIL, 5.5 } },
			foot = { { -14, 1.36 }, { -13.9, 2.2 }, { -13.7, 2.95 }, { -13.2, 3.95 }, { -12.2, 4.9 }, { -11, 5.35 }, { -9.8, 5.6 }, { -5.5, 5.4 }, { -3.5, 5 }, { 2, 4.95 }, { 5, 5.3 }, { 6.6, 5.65 }, { 10.8, 5.75 }, { 12.3, 5.6 }, { TAIL, 5.35 } },
			arches = arches,
		})
		local cabin = shell({
			from = -6.2, to = 13.2, low = 4.1, bulge = 1.25, round = { { -6.2, 0.4 }, { -3, 0.9 }, { 0, 1.2 }, { 4, 1.4 }, { 8, 1.4 }, { 13.2, 0.8 } },
			mid = { { -6.2, 4.85 }, { -5, 5.3 }, { -3.5, 5.85 }, { -2, 6.3 }, { -0.6, 6.58 }, { 0.8, 6.74 }, { 2.4, 6.78 }, { 4.5, 6.66 }, { 6.8, 6.38 }, { 9, 6.02 }, { 11, 5.62 }, { 13.2, 5.15 } },
			edge = { { -6.2, 4.75 }, { -5, 5.12 }, { -3.8, 5.58 }, { -2.4, 6.02 }, { -1, 6.36 }, { 0.6, 6.56 }, { 2.4, 6.6 }, { 4.5, 6.46 }, { 6.8, 6.16 }, { 9, 5.8 }, { 11, 5.44 }, { 13.2, 5 } },
			wide = { { -6.2, 2.9 }, { -5, 3.75 }, { -3.8, 4.1 }, { -2, 3.75 }, { 0.6, 3.4 }, { 3, 3.3 }, { 6, 3.3 }, { 9, 3.1 }, { 11, 2.8 }, { 13.2, 2.4 } },
			foot = { { -6.2, 3.2 }, { -5, 4.2 }, { -3.8, 4.65 }, { -1, 4.75 }, { 2, 4.75 }, { 5, 4.8 }, { 8, 4.6 }, { 10, 4.2 }, { 13.2, 3.4 } },
		})
		local function bow(z) return 2.4 * (abs(z) / 5.5) ^ 5 end -- seen from above the back is round: flat in the middle, far round the corners
		local function bend(p) return p.X > 10.9 and V(p.X - bow(p.Z) * ((p.X - 10.9) / 2.7) ^ 1.3, p.Y, p.Z) or p end
		local function onBack(u, y, d) -- a place on the back. u = to the right for somebody behind the car, d = how far out
			local n = V(1, 0, -12 / 5.5 * (u / 5.5) ^ 4 * math.sign(u)).Unit
			return V(TAIL - bow(u), y, -u) + n * d, n
		end
		local function back(u, y, d) local p, n = onBack(u, y, d); return CFrame.fromMatrix(p, V(n.Z, 0, -n.X), V(0, 1, 0), n) end
		local function straight(u, y, d) return V(TAIL - bow(u) * (1 - 0.3 * clamp(d / 0.6, 0, 1)) + d, y, -u) end -- for things that stand straight out of the back

		------------------------------ outlines of the openings: lamps on the fenders, nets left and right of the grille, scoops behind the front wheels, windows
		local LAMP = V(-0.42, 0.8, 0.42).Unit
		local function lamp(p, t, d) -- on the edge of the fender: p = 0 the slanting front end, 1 the end over the wheel. t = 0 inside, 1 outside, d = how deep
			local x = lerp(-12.4 + 0.8 * t * t, -8.35 - 0.8 * t, p)
			local w, far = body.line.wide(x), abs(x - FX)
			local z0, z1 = w - lerp(1.24, 1.5, p), w - 0.15 * body.line.round(x)
			local y = far < FR + 0.25 and FR + sqrt((FR + 0.25) ^ 2 - far * far) + 0.3 or 0 -- a strip of paint stays between the lamp and the wheel
			if body.top(x, z1).Y < y then
				local a, b = z0, z1
				for _ = 1, 14 do local m = (a + b) / 2; if body.top(x, m).Y < y then b = m else a = m end end
				z1 = a
			end
			return body.top(x, lerp(z0, z1, t)) - LAMP * (d or 0)
		end
		local function intake(p, t) return body.front(lerp(2, 5, p), lerp(lerp(1.12, 1.5, p), lerp(2.26, 2.6, p), t)) end
		local function scoop(p, t) local y = lerp(1.15, 3.75, t); return body.side(lerp(FX + sqrt((FR + 0.8) ^ 2 - (y - FR) ^ 2), lerp(-4.55, -5.35, clamp(t * 2.2 - 1.2, 0, 1) ^ 2), p), y) end
		local function lens(p, t) local k = sin(math.pi * clamp(p, 0.003, 0.997)) ^ 0.7; return body.side(lerp(-3.7, 5.6, p), 1.78 + lerp(-0.4, 0.55, t) * k), 0.85 * t * (1 - t) * clamp(k * 2.2 - 1.2, 0, 1) end -- the long bowl above the sill and how deep it is there. Steeper and its edges would have no studs
		local function shield(p, t) local k = 2 * t - 1; local x = lerp(-5.95 + 0.7 * k * k, -1.35 + 0.5 * abs(k) ^ 1.5, p); return cabin.top(x, k * (cabin.line.wide(x) - 0.42)) end
		local function window(p, t)
			local x = lerp(-4.2, 4.05, p)
			local top = min(cabin.line.edge(x) - 0.42, 6.16)
			if x > 1.8 then top -= 0.62 * ((x - 1.8) / 2.25) ^ 2.2 end
			return cabin.side(x, lerp(5.02, max(top, 5.1), t))
		end
		local eye, mouth, gill = rim(lamp, 0.05, 0.14, 9, 5), rim(intake, 0.04, 0.14, 9, 2), rim(scoop, 0.38, 0.13, 1, 9)
		local bowl = {}
		for i = 0, 15 do bowl[i + 1] = (lens(i / 16, 0)); bowl[i + 17] = (lens(1 - i / 16, 1)) end
		local panes = { rim(shield, 0.06, 0.04, 8, 14), rim(window, 0.05, 0.35, 14, 2) }

		------------------------------ paint: one skin over the body, one over the cabin
		local car, roof = hide(body, arches, bend), hide(cabin, nil, bend)
		local skin, top2
		local function draw()
			if not skin then
				local holes = {}
				for _, r in { eye, mouth, gill, bowl } do table.insert(holes, r); table.insert(holes, across(r)) end
				skin = table.pack(car.mesh({ from = -14, to = TAIL, step = 0.8, fine = -8.2, k = 0.45, holes = holes, at = { -13.97, -13.93, -13.87, -13.79, -13.68, -13.54, -13.38, -13.18, -12.96, -12.72, -12.46, -12.2, -11.9, -11.6, -11.2, -10.8, -5.9, -5.6, -5.3, -5, -4.7, -4.45, 11.6, 12.3, 12.9, 13.3 } }))
			end
			return skin
		end
		local function drawRoof() if not top2 then top2 = table.pack(roof.mesh({ from = -6.2, to = 13.2, step = 0.62, k = 0.42, deep = 0.12, holes = { panes[1], panes[2], across(panes[2]) } })) end return top2 end
		local FAR = CF(0, 12, 0) -- the kit turns a drawing round when most of it looks to its middle. So what looks down is drawn far below and lifted to its place
		s:mesh("noir2.body", function()
			local m = draw()
			local whole = dent({ v = table.clone(m[1].v), f = table.clone(m[1].f) }, m[4], { { 0.05, -0.05 }, { 0.17, -0.05 }, { 0.22, 0.22 } }, function(p) return V(TAIL - bow(p.Z) + p.X, p.Y, p.Z) end)
			return shaded(whole)
		end, PAINT, "Paint")
		local lid = s:limb("Roof", CF()) -- a limb of its own, or the kit takes its lower side and parts of the seats for hidden and cuts holes into them
		lid:mesh("noir2.roof", function() return shaded(drawRoof()[1]) end, PAINT, "Paint")
		lid:mesh("noir2.lining", function() return G.move(drawRoof()[2], FAR:Inverse()) end, SATIN, "Paint", { at = FAR })
		s:mesh("noir2.under", function() return G.move(sum(draw()[5], wells({ { FX, FR, FR + 0.23, 3.99 }, { RX, RR, RR + 0.24, 3.74 } })), FAR:Inverse()) end, BLACK, "Smooth", { at = FAR })
		s:box(0.2, 0.86, 0, 24.4, 1.9, 7.2, BLACK, "Smooth") -- floor

		------------------------------ glass and the inside: two brown seats, dashboard, steering wheel
		s:mesh("noir2.glass", function() return bare(G.join(one(cabin, shield, { nu = 9, nv = 16, out = -0.04, deep = 0.02 }), pair(cabin, window, { nu = 14, nv = 4, out = -0.04, deep = 0.02 }))) end, c(20, 19, 20), "Glossy", { t = 0.36 })
		s:mesh("noir2.cockpit", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			put(bare(G.skin(function(p, t) local x = lerp(-5.6, 5, p); local w = cabin.side(x, 5).Z; for _ = 1, 5 do w = cabin.side(x, body.top(x, w).Y + 0.1).Z end; local z = (2 * t - 1) * (w - 0.08); return V(x, body.top(x, z).Y, z) end, { nu = 12, nv = 8, out = 0.12, mid = V(0, -20, 0) })), c(22, 22, 26))
			local seat = CF(1.5, 5.15, 1.55) * rz(-20) * ry(-90)
			put(G.both(G.join(G.move(G.extrude(G.roundRect(1.7, 1.3, 0.4, 4), 0.4, { bevel = 0.12 }), seat), G.move(G.extrude(G.roundRect(0.8, 0.5, 0.2, 4), 0.34, { bevel = 0.1 }), seat * CF(0, 0.86, 0.04)))), c(112, 70, 44))
			put(G.both(G.move(G.extrude(G.roundRect(1.05, 1.1, 0.3, 3), 0.1), seat * CF(0, -0.05, 0.2))), c(140, 92, 60))
			put(G.move(G.extrude({ { -4.9, 4.9 }, { -2.6, 4.9 }, { -2.6, 5.2 }, { -2.9, 5.34 }, { -4.3, 5.3 } }, 6.4), CF()), c(32, 32, 37))
			local wheel = CF(-1.9, 5.34, 1.55) * rz(-66)
			put(G.move(G.lathe(G.circle(0.07, 5, 0.55, 0), { n = 18, closed = true }), wheel), c(56, 56, 62))
			put(G.move(G.join(G.spin(G.move(G.cube(0.09, 0.05, 0.52), CF(0, 0, 0.27)), 3, "y"), G.lathe({ { 0.16, -0.04 }, { 0.16, 0.06 }, { 0, 0.08 } }, { n = 10 })), wheel), SHINE)
			return G.tint(list)
		end, ALL, "Smooth")

		------------------------------ nose and sides: everything smooth in one piece
		local nose = CF(-14, 1.9, 0) * ry(-90)
		local cap = onSide(cabin, 5.35, 5.74)
		local function owl(k) return G.extrude({ { -0.5 * k, 0.46 * k }, { -0.26 * k, 0.3 * k }, { 0.26 * k, 0.3 * k }, { 0.5 * k, 0.46 * k }, { 0.52 * k, -0.06 * k }, { 0.3 * k, -0.42 * k }, { 0, -0.54 * k }, { -0.3 * k, -0.42 * k }, { -0.52 * k, -0.06 * k } }, 0.1, { bevel = 0.02 }) end -- our own sign: a small owl face
		s:mesh("noir2.trim", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			put(draw()[6], HOLE) -- the edges of the openings, so nobody can look in under the paint
			-- grille: the front edge of the body is its frame
			local edge = {}
			for i, k in flipped(draw()[3]) do edge[i] = draw()[1].v[k] end
			put(shaded(pit(sunk(edge, V(-1, 0, 0), { { 1, 0.01 }, { 0.97, 0.1 }, { 0.95, 0.3 } }), V(-1, 0, 0))), HOLE)
			put(G.tube(edge, 0.065, { n = 5, closed = true }), c(74, 72, 74))
			put(G.move(G.cube(0.07, 1.4, 0.08), CF(-13.9, 1.46, 0) * ry(-90)), SHINE)
			-- nets beside it with a bright edge on top, scoops
			local brow = {}
			for i = 0, 10 do brow[i + 1] = intake(lerp(0, 1, i / 10), 1.04) + V(-0.03, 0.02, 0.02) end
			put(G.both(G.tube(brow, { 0.03, 0.05, 0.055, 0.055, 0.055, 0.055, 0.055, 0.055, 0.05, 0.04, 0.02 }, { n = 5 })), LINE)
			put(shaded(twice(pit(sunk(gill, V(0, 0, 1), { { 1, 0.02 }, { 0.94, 0.15 }, { 0.86, 0.6 } }), V(0, 0, 1)))), HOLE)
			-- lamps: a deep dark bowl, a silver plate at its end
			local below = {}
			for i, p in eye do below[i] = p - LAMP * 0.26 end
			put(shaded(twice(pit({ eye, below }, LAMP, true))), SATIN)
			put(bare(G.both(G.skin(function(p, t) return lamp(p, t, 0.26) end, { nu = 10, nv = 6, out = 0, deep = 0.02, mid = body.mid }))), c(24, 24, 29))
			put(bare(G.both(G.skin(function(p, t) return lamp(lerp(0.85, 0.97, p), lerp(0.05, 0.95, t), 0.08) end, { nu = 2, nv = 6, out = 0, deep = 0.1, mid = body.mid }))), c(126, 126, 130))
			put(bare(G.both(G.skin(function(p, t) return lamp(lerp(0.045, 0.1, p), lerp(0.42, 0.78, t), 0.12) end, { nu = 2, nv = 3, out = 0, deep = 0.08, mid = body.mid }))), c(112, 114, 120)) -- small marker lens in the dark front end
			-- black posts between windshield and side window, seals of the glass
			put(bare(G.both(G.skin(function(p, t) return roof.at(lerp(-5.9, -0.75, p), lerp(7.55, 9.3, t)) end, { nu = 13, nv = 3, out = 0.035, deep = 0.02, mid = cabin.mid }))), c(20, 20, 24))
			put(G.join(G.tube(panes[1], 0.06, { n = 4, closed = true }), G.both(G.tube(panes[2], 0.06, { n = 4, closed = true }))), c(20, 20, 24))
			-- the line over the window that curls round its end and runs down as the edge of the door
			local pts = {}
			for _, q in { { -4.75, 5.02 }, { -4.1, 5.24 }, { -3, 5.62 }, { -1.8, 5.96 }, { -0.4, 6.24 }, { 1.2, 6.32 }, { 2.7, 6.18 }, { 3.85, 5.82 }, { 4.4, 5.32 }, { 4.3, 4.84 }, { 3.75, 4.44 }, { 3, 4.1 }, { 2.3, 3.5 }, { 1.7, 2.5 }, { 1.2, 1.3 } } do table.insert(pts, V(q[1], q[2], 0)) end
			pts = smooth(pts, 3)
			local thick = {}
			for i, p in pts do pts[i] = V(p.X, p.Y, onCar(body, cabin, p.X, p.Y) + 0.02); thick[i] = lerp(0.07, 0.032, clamp((i / #pts - 0.58) * 6, 0, 1)) * clamp(i / 5, 0.3, 1) end
			put(G.both(G.tube(pts, thick, { n = 5 })), LINE)
			local function along(a, b, n, r, fn) local t, w = {}, {}; for i = 0, n do local k = i / n; t[i + 1] = fn(lerp(a, b, k), k); w[i + 1] = r * clamp(min(k, 1 - k) * 8, 0.25, 1) end return G.both(G.tube(t, w, { n = 4 })) end
			put(along(4.3, 1.25, 8, 0.045, function(y) return body.side(lerp(-4.22, -3.92, (4.7 - y) / 3.45), y) + V(0, 0, 0.02) end), HOLE) -- front edge of the door
			put(along(-12.3, -10.32, 8, 0.045, function(x) return body.side(x, 2.35) + V(0, 0, 0.01) end), HOLE) -- seam from the net to the wheel
			put(along(-13.2, -5.5, 14, 0.05, function(x, k) return body.top(x, lerp(1.2, 3.3, k ^ 0.85)) + V(0, 0.015, 0) end), LINE) -- creases of the hood
			put(bare(body.pair(function(p, t) local at, deep = lens(p, t); return at + V(0, 0, 0.035 - deep) end, { nu = 22, nv = 5, out = 0, deep = 0.02 })), c(54, 51, 52)) -- the long bowl above the sill
			put(along(0, 1, 18, 0.045, function(p) return (lens(p, 1)) + V(0, 0, 0.02) end), c(108, 106, 107))
			put(along(0, 1, 18, 0.04, function(p) return (lens(p, 0)) + V(0, 0, 0.02) end), SATIN)
			put(lips(body, arches, 0.06), SATIN)
			-- blade below the doors: it grows out of the body behind the front wheel and ends in front of the rear one
			local rows = {}
			for i = 0, 16 do
				local k = i / 16
				local x, w = lerp(-5.75, 6, k), 0.03 + 0.24 * clamp(min(k, 1 - k) * 7, 0, 1) ^ 0.6
				local z = body.side(x, 1.05).Z
				local y = 1.02 - 0.4 * clamp(min(k * 9, (1 - k) * 5), 0, 1) ^ 0.7
				rows[i + 1] = { V(x, 1.12, z - 0.1), V(x, 1.08, z + w * 0.8), V(x, 1, z + w), V(x, y + 0.02, z + w * 0.7), V(x, y, z - 0.3) }
			end
			put(G.both(G.loft(rows)), SATIN)
			-- splitter: a thin plate round the nose, it gets narrow towards the wheels. Dark chin above it
			local t, o = {}, {}
			for i = 0, 14 do local k = i / 14; local x = lerp(-14.25, -10.1, k ^ 1.7); local more = 0.24 * clamp((1 - k) * 4, 0, 1); table.insert(t, { x, max(1.5, body.line.foot(min(x + more, -10.05))) + more * 0.6 - (k == 1 and 0.4 or 0) }) end
			for _, p in t do table.insert(o, p) end
			for i = #t, 1, -1 do table.insert(o, { t[i][1], -t[i][2] }) end
			put(G.move(G.extrude(o, 0.09, { up = true, bevel = 0.02 }), CF(0, 0.53, 0)), c(34, 33, 35))
			put(G.move(G.extrude(nosePlate(body, -13.85, -10.15, -0.12), 0.4, { up = true }), CF(0, 0.6, 0)), HOLE)
			-- mirrors: black shell, thin silver blade and arm
			local shape = G.scale(G.super(2.2, 2, { n = 7 }), 1.05, 0.56, 1.3)
			for _, z in { -1, 1 } do
				local at = CF(-3.35, 5.36, z * 5.82) * ry(z * -10)
				put(G.move(shape, at), PAINT)
				put(G.move(G.scale(G.super(2.2, 2, { n = 6 }), 1.12, 0.18, 1.36), at * CF(0.03, -0.14, 0)), SHINE)
				put(G.tube({ V(-3.1, 4.72, z * 4.95), V(-3.15, 4.98, z * 5.35), V(-3.25, 5.26, z * 5.62) }, { 0.13, 0.09, 0.09 }, { n = 6, flat = 0.6 }), SHINE)
			end
			-- round caps behind the windows
			put(G.both(G.move(G.extrude(G.circle(0.43, 18), 0.14), cap)), HOLE)
			return G.tint(list)
		end, ALL, "Smooth")
		s:mesh("noir2.netsx", function() -- nets: behind the grille and beside it, on the hood and behind the roof
			local list = {}
			local face = {}
			for i, k in flipped(draw()[3]) do local p = draw()[1].v[k]; face[i] = { p.Z * 0.98, 1.86 + (p.Y - 1.86) * 0.98 } end
			table.insert(list, { G.move(G.extrude(face, 0.05), CF(-13.8, 0, 0) * ry(-90)), NET })
			table.insert(list, { bare(G.both(G.skin(function(p, t) return lifted(intake, lerp(-0.015, 1.015, p), lerp(-0.04, 1.04, t), -0.11, V(-9, 2, 0)) end, { nu = 12, nv = 2, out = 0, deep = 0.04, mid = V(-9, 2, 0) }))), NET }) -- a little wider than the opening, it closes it
			table.insert(list, { bare(pair(body, function(p, t) local x = lerp(-9.5 + 0.9 * (2 * t - 1) ^ 2, -6.4 + 0.3 * t, p); return body.top(x, lerp(0.42, lerp(1.7, 2.7, p), t)) end, { nu = 7, nv = 5, out = 0.08 })), c(34, 33, 35) })
			table.insert(list, { bare(pair(cabin, function(p, t) local x = lerp(4, 10.8, p); return cabin.top(x, lerp(0.42, lerp(2.05, 1.45, p), t)) end, { nu = 10, nv = 4, out = 0.08 })), c(34, 33, 35) })
			return G.tint(list)
		end, ALL, "Stud")
		s:mesh("noir2.shine", function() -- silver: spine over hood, glass, roof and tail, owls, rings of the caps
			local list = {}
			for _, q in { { body, -12.9, -6.1, 10 }, { cabin, -6.15, 11.6, 24 } } do
				local S, t, w = q[1], {}, {}
				for i = 0, q[4] do local x = lerp(q[2], q[3], i / q[4]); t[i + 1] = S.top(x, 0) + V(0, 0.03, 0); w[i + 1] = 0.105 end
				if S == body then w[1], w[2] = 0.02, 0.07 else w[#w] = 0.02 end
				table.insert(list, G.tube(t, w, { n = 6 }))
			end
			table.insert(list, G.move(owl(0.7), nose * CF(0, 0.52, 0.06)))
			table.insert(list, G.both(G.move(owl(0.5), cap * CF(0, 0, 0.08))))
			table.insert(list, G.both(G.move(G.lathe({ { 0.4, -0.1 }, { 0.5, -0.1 }, { 0.5, 0.08 }, { 0.46, 0.12 }, { 0.4, 0.08 } }, { n = 22, closed = true }), cap * rx(90))))
			return G.join(table.unpack(list))
		end, c(176, 177, 182), "Chrome")
		s:mesh("noir2.owleye", function()
			local ring = G.join(G.move(G.lathe({ { 0.09, 0 }, { 0.19, 0 }, { 0.19, 0.05 }, { 0.09, 0.05 } }, { n = 14, closed = true }), rx(90)), G.extrude(G.circle(0.05, 10), 0.09))
			return G.move(G.scale(G.join(G.move(ring, CF(-0.215, 0.04, 0)), G.move(ring, CF(0.215, 0.04, 0)), G.extrude({ { -0.08, -0.11 }, { 0.08, -0.11 }, { 0, -0.3 } }, 0.09)), 0.76, 0.76, 1), nose * CF(0, 0.52, 0.11))
		end, c(24, 26, 34), "Smooth")

		------------------------------ headlights: seven rows of light blades along the car under clear glass, they come on one after another
		for group = 1, 3 do
			local light = s:limb("Lamps" .. group, nil, "glow 0.7 4 up " .. (3 - group) * 0.09)
			light:mesh("noir2.leds" .. group, function()
				local list = {}
				for row = group * 2 - 1, group == 3 and 7 or group * 2 do
					local z = 4.265 + 0.155 * row
					local x0, x1 = lerp(-11.85, -10.75, (z - 4.1) / 1.25), -9.1 - 0.46 * (z - 4.31)
					local n = floor((x1 - x0) / 0.78 + 0.5)
					for i = 1, n do
						local a, b = lerp(x0, x1, (i - 1) / n), lerp(x0, x1, i / n) - 0.07
						table.insert(list, G.skin(function(p, t) return body.top(lerp(a, b, p) + (0.5 - t) * 0.13, z + (t - 0.5) * 0.1) - LAMP * 0.1 end, { nu = 2, nv = 1, out = 0.03, deep = 0.02, mid = body.mid }))
					end
				end
				return G.both(G.join(table.unpack(list)))
			end, c(150, 160, 186), "Neon")
		end
		s:mesh("noir2.covers", function() return bare(G.both(G.skin(lamp, { nu = 12, nv = 6, out = 0.01, deep = 0.02, mid = body.mid }))) end, c(170, 184, 206), "Glossy", { t = 0.86 })

		------------------------------ back: black net of six-sided plates, one red band over the whole width, glowing letters
		local BAND, WIDE = {}, {}
		do
			local half = {}
			for i, q in { { 0, 4.56 }, { 1.4, 4.58 }, { 2.7, 4.64 }, { 3.7, 4.66 }, { 4.42, 4.55 }, { 4.92, 4.24 }, { 5.16, 3.78 }, { 5.24, 3.2 } } do half[i] = V(q[1], q[2], 0) end
			for i, p in smooth(half, 4) do BAND[i] = { p.X, p.Y } end -- right half, from the middle to the end
		end
		local function bandY(x) x = abs(x); for i = 2, #BAND do if BAND[i][1] >= x then local a, b = BAND[i - 1], BAND[i]; return lerp(a[2], b[2], (x - a[1]) / max(b[1] - a[1], 1e-4)) end end return 3.2 end
		local function frameY(x) x = abs(x); return x < 2.6 and 3.45 or lerp(3.45, 1.9, (x - 2.6) / 2.65) end
		local function innerY(x) x = abs(x); return x < 2.95 and 2.27 or lerp(2.27, 1.35, x - 2.95) end
		local whole = s:check("seams", true, false) -- a fake has a dark gap in the middle of the band
		local function bandPart(k0, k1, w0, w1, d0, d1) -- piece of the band from k0 to k1 (0 = middle, 1 = end), on both sides. It gets wider towards the ends
			local n, a, b, w, r = #BAND, {}, {}, {}, {}
			local N = k1 > 0.999 and 8 or 9
			for i = 1, N do -- 2 to 8 are the piece itself, one point more on both sides shows its ends the way of the next piece
				local q = lerp(k0, k1, (i - 2) / 6)
				local h = 1 + abs(q) * (n - 1)
				local j = floor(min(h, n - 1)); local e, f = BAND[j], BAND[j + 1]
				local u, y = lerp(e[1], f[1], h - j) * (q < 0 and -1 or 1), lerp(e[2], f[2], h - j)
				a[i], b[N + 1 - i], w[i] = { u, y }, { -u, y }, lerp(w0, w1, clamp(q * 2 - 1, 0, 1))
				r[N + 1 - i] = w[i]
			end
			return G.join(strip(a, w, d0, d1, onBack, nil, 2, 8), strip(b, r, d0, d1, onBack, nil, N - 7, N - 1))
		end
		s:mesh(whole and "noir2.bandglassbx" or "noir2.bandglassfakebx", function()
			local k, list = whole and 0 or 0.085, {}
			for i = 1, 4 do list[i] = bandPart(lerp(k, 1, (i - 1) / 4), lerp(k, 1, i / 4), 0.5, 0.58, -0.12, 0.12) end
			return G.join(table.unpack(list))
		end, c(116, 12, 20), "Gloss")
		for i = 1, 5 do -- the light runs from the middle to both ends
			local light = s:limb("Band" .. i, nil, "glow 0.5 5 sine " .. (0.95 - i * 0.07))
			local k, name = i == 1 and not whole and 0.1 or (i - 1) / 5, i == 1 and not whole and "1fake" or tostring(i)
			light:mesh("noir2.bandc" .. name, function() return bandPart(k, i / 5, 0.24, 0.32, 0.1, 0.18) end, c(255, 40, 50), "Neon")
			light:mesh("noir2.coreb" .. name, function() return bandPart(k, i / 5, 0.08, 0.1, 0.13, 0.23) end, c(255, 206, 200), "Neon")
		end
		s:mesh("noir2.backbx", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			put(bare(G.skin(function(p, t) local z = lerp(-5.42, 5.42, p); return V(TAIL - bow(z) - 0.1, lerp(1.3, body.top(TAIL, z).Y - 0.1, t), z) end, { nu = 24, nv = 3, out = 0, deep = 0.02, mid = V(0, 3, 0) })), HOLE)
			local tiles, r = { {}, {}, {}, {}, {} }, 0.28
			local six, tile = G.poly(6, 1, 90), { v = {}, f = {} }
			for _, q in { { r - 0.035, 0 }, { r - 0.06, 0.1 }, { 0, 0.1 } } do for _, p in six do table.insert(tile.v, V(p[1] * q[1], p[2] * q[1], q[2])) end end
			for i = 1, 6 do local j = i % 6 + 1; for _, t in { { i, j, 6 + j }, { i, 6 + j, 6 + i }, { 6 + i, 6 + j, 13 } } do table.insert(tile.f, t) end end
			for row = 0, 8 do for i = -11, 11 do -- plates everywhere on the back, those near the band shine red
				local x, y = (i + (row % 2) * 0.5) * r * 1.732, 1.46 + row * r * 1.5
				local far = 9
				for _, q in BAND do far = min(far, sqrt((abs(x) - q[1]) ^ 2 + (y - q[2]) ^ 2)) end
				local hidden = abs(x) < 1.6 and abs(y - 2.88) < 0.4 or abs(x) < 3.8 and y < innerY(x) - 0.12 or abs(y - frameY(x)) < 0.12
				if abs(x) < 5.25 and y < bandY(x) and far > 0.3 and not hidden then table.insert(tiles[floor(clamp(5.4 - (far - 0.3) * 3.4, 1, 5))], G.move(tile, back(x, y, -0.1))) end
			end end
			for k, list in tiles do if #list > 0 then put(shaded(sum(table.unpack(list)), 20), c(44, 43, 48):Lerp(c(158, 20, 28), (k - 1) / 4)) end end
			-- two frames like a wide roof with a fine line, black slab behind the pipes, two fins
			local OUTER = dense({ { -5.27, 1.12 }, { -5.27, 1.9 }, { -2.65, 3.45 }, { 2.65, 3.45 }, { 5.27, 1.9 }, { 5.27, 1.12 } }, 0.5)
			local INNER = dense({ { -3.95, 0.7 }, { -3.95, 1.35 }, { -2.95, 2.27 }, { 2.95, 2.27 }, { 3.95, 1.35 }, { 3.95, 0.7 } }, 0.55)
			put(strip(OUTER, 0.3, -0.12, 0.34, onBack, 0.05), c(40, 38, 39))
			put(strip(OUTER, 0.06, 0.32, 0.37, onBack), c(112, 110, 110))
			put(strip(INNER, 0.26, -0.3, 0.46, straight, 0.05), c(40, 38, 39))
			put(strip(INNER, 0.06, 0.44, 0.49, straight), c(112, 110, 110))
			local slab = {}
			for i, u in { -3.93, -3.6, -3.27, -2.95, -2.2, -1.4, -0.6, 0.6, 1.4, 2.2, 2.95, 3.27, 3.6, 3.93 } do local y = innerY(u) - 0.02; slab[i] = { straight(u, 0.72, -0.3), straight(u, 0.72, 0.16), straight(u, y, 0.16), straight(u, y, -0.3) } end
			put(G.loft(slab), HOLE)
			return G.tint(list)
		end, ALL, "Smooth")
		s:part(back(0, 2.88, 0.1), 3.62, 0.74, 0.26, c(116, 114, 114), "Smooth")
		s:part(back(0, 2.88, 0.24), 3.44, 0.56, 0.08, c(17, 17, 20), "Smooth")
		s:text(back(0, 2.88, 0.31), 3, 0.48, "NOIR", { color = c(206, 208, 214), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold) })
		s:text(back(0, 4.03, 0.04), 4.7, 0.58, s:check("label", "B U G N O T T I", "B U G N O T I"), { color = c(236, 240, 255), stroke = false, pad = 0, lit = false, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		local pipes = s:check("count", 6, 5)
		s:mesh(pipes == 6 and "noir2.pipesb" or "noir2.pipesfake", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			for i = 1, pipes do
				local u = (i - (pipes + 1) / 2) * 1.06
				local at = CF(straight(u, 1.5, -0.52)) * rz(-90)
				put(G.move(G.lathe({ { 0.31, 0.5 }, { 0.37, 0.5 }, { 0.37, 0.86 }, { 0.31, 0.86 } }, { n = 16, closed = true }), at), c(66, 66, 71))
				put(G.move(G.lathe({ { 0.29, 0.8 }, { 0.4, 0.82 }, { 0.41, 0.92 }, { 0.37, 0.95 }, { 0.29, 0.93 } }, { n = 16, closed = true }), at), c(158, 158, 162))
				put(G.move(G.lathe({ { 0.33, 0.5 }, { 0.33, 0.6 }, { 0, 0.6 } }, { n = 12 }), at), HOLE)
			end
			for _, u in { -1, 1 } do put(G.move(G.cube(0.8, 0.72, 0.09), CF(straight(u * (pipes == 6 and 2.12 or 1.59), 0.7, 0.16))), c(46, 46, 51)) end -- below the pipes, so that all of them can be counted from every side
			return G.tint(list)
		end, ALL, "Smooth")
		-- the edge of the tail tips up like a wing, dark red light under it
		local function top(x, z) return max(cabin.top(x, z).Y, body.top(x, z).Y) end
		s:mesh("noir2.underflap", function() return bare(G.skin(function(p, t) local x, z = lerp(12.9, 13.5, p), lerp(-2.4, 2.4, t); return bend(V(x, top(x, z), z)) end, { nu = 2, nv = 8, out = 0.04, deep = 0.02, mid = V(8, 2, 0) })) end, c(96, 12, 20), "Gloss")
		local hinge = V(11.5, top(11.5, 0) + 0.02, 0)
		local flap = s:limb("Flap", CF(hinge), "turn z 8 9 hold")
		flap:mesh("noir2.flap", function()
			local rows = {}
			for i = 0, 14 do
				local z = lerp(-3, 3, i / 14)
				local thin = clamp((1 - abs(i / 7 - 1)) * 3.5, 0.06, 1) -- it grows out of the tail at both ends
				local function p(x, h) return bend(V(x, top(min(x, 13.4), z) + (h > 0 and h * thin or h) - 0.05 * (1 - thin), z)) - V(12, 5.3, 0) end
				rows[i + 1] = { p(11.5, 0.05), p(12.6, 0.16), p(13.75, 0.3), p(13.75, 0.02), p(12.6, 0), p(11.5, -0.02) }
			end
			return G.loft(rows)
		end, PAINT, "Paint", { at = CF(V(12, 5.3, 0) - hinge) })

		------------------------------ wheels: thin tires, big gray rims with five swirled double arms, behind them a dark disc and a round brake. The front wheels steer a little
		local BRAKE = s:check("color", c(14, 68, 120), c(150, 20, 26))
		local function rimmed(m) -- k = 1 for the left side of the car, -1 for its mirror image on the right side
			return function()
				local list = {}
				local function put(d, col) table.insert(list, { d, col }) end
				local function pt(r, a) local q = rad(90 - m * a); return { cos(q) * r, sin(q) * r } end
				local arm = G.join(ribbon({ pt(0.15, 96), pt(0.24, 54), pt(0.4, 31), pt(0.53, 24.5), pt(0.84, 23) }, { 0.1, 0.115, 0.125, 0.14, 0.14 }, 0.16, { bevel = 0.03 }), G.move(ribbon({ pt(0.5, 23), pt(0.635, 1), pt(0.84, -16) }, { 0.12, 0.11, 0.13 }, 0.15, { bevel = 0.03 }), CF(0, 0, -0.012)))
				put(G.move(G.spin(arm, 5, "z"), CF(0, 0, -0.1)), function(p) return p.Z > -0.05 and ALL or c(176, 176, 180) end)
				put(G.move(G.lathe({ { 0.8, -0.1 }, { 0.8, 0.02 }, { 0.83, 0.04 }, { 0.87, 0.03 }, { 0.885, -0.02 }, { 0.885, -0.12 } }, { n = 32, closed = true }), rx(90)), ALL)
				put(G.move(G.lathe({ { 0.81, -0.55 }, { 0.8, -0.1 }, { 0.87, -0.1 }, { 0.87, -0.55 } }, { n = 26, closed = true }), rx(90)), c(82, 82, 86))
				put(G.move(G.lathe({ { 0.6, -0.42 }, { 0.6, -0.36 }, { 0.3, -0.36 }, { 0.27, -0.24 }, { 0, -0.24 } }, { n = 20 }), rx(90)), c(76, 76, 80)) -- brake disc
				put(G.move(G.extrude(G.circle(0.83, 26), 0.05), CF(0, 0, -0.54)), c(26, 26, 30))
				put(G.move(G.lathe({ { 0.18, -0.12 }, { 0.18, 0 }, { 0.15, 0.03 }, { 0.12, 0.03 }, { 0.115, -0.01 }, { 0.06, -0.01 }, { 0.05, 0.015 }, { 0, 0.015 } }, { n = 14 }), rx(90)), function(p) local r = p.X * p.X + p.Y * p.Y; return r < 0.0125 and r > 0.003 and c(26, 26, 30) or ALL end)
				for i = 0, 4 do -- silver pieces that run on over the tire
					local a, b = {}, {}
					for k = 0, 4 do table.insert(a, pt(0.945, i * 72 - 14 + k * 9.4)); table.insert(b, 1, pt(0.9, i * 72 - 14 + k * 9.4)) end
					for _, p in b do table.insert(a, p) end
					put(G.move(G.extrude(a, 0.03), CF(0, 0, 0.022)), c(210, 210, 214))
				end
				return G.tint(list)
			end
		end
		local function wheel(name, x, z, r, w, idle)
			local out = z > 0
			local k = s:limb(name, CF(x, r, z) * (out and CF() or ry(180)), idle)
			k:mesh("noir2.tireb", function() return G.lathe({ { 0.86, 0.06 }, { 0.9, 0 }, { 0.955, 0.012 }, { 0.988, 0.08 }, { 1, 0.2 }, { 1, 0.8 }, { 0.988, 0.92 }, { 0.955, 0.988 }, { 0.9, 1 }, { 0.86, 0.94 } }, { n = 28, closed = true }) end, RUBBER, "Smooth", { at = CF(0, 0, -w / 2) * rx(90), size = V(r, w, r) })
			k:mesh(out and "noir2.wheelb" or "noir2.wheelrightb", rimmed(out and 1 or -1), STEEL, "Smooth", { at = CF(0, 0, w / 2 - 0.05), size = V(r, r, r) })
			k:mesh("noir2.brake", function() local t = G.arc(0, 0, 0.7, -40, 40, 10); for _, p in G.arc(0, 0, 0.44, 36, -36, 8) do table.insert(t, p) end return G.extrude(t, 0.16, { bevel = 0.03 }) end, BRAKE, "Smooth", { size = V(r, r, r), at = CF(0, 0, w / 2 - 0.05 - r * 0.33) * (out and CF() or rz(180)) })
		end
		wheel("FrontLeft", FX, 4.82, FR, 1.65, "turn y 9 7")
		wheel("FrontRight", FX, -4.82, FR, 1.65, "turn y 9 7")
		wheel("RearLeft", RX, 4.74, RR, 2)
		wheel("RearRight", RX, -4.74, RR, 2)
	end)

	------------------------------------------------------------------------------------------------
	-- VELOCARI 250: red race car of 1962. Long low nose with three half-moon openings, lamps under clear drop-shaped covers, slanted side slots, duck tail, wire wheels.
	-- Measured on six photos, one exactly from the side and one from above: front axle 21.5 % of the length, rear axle 77 %, windshield 43 to 55 %, highest roof 60 %
	Items.add("velocari250", { name = "Velocari 250", family = "Cars", level = "Legendary", yaw = 34, row = 22 }, function(all)
		local RED, DARK, SHADE, HOLE = c(176, 20, 26), c(150, 14, 20), c(104, 10, 14), c(18, 18, 23)
		local SILVER, BRIGHT, CREAM, GLASS = c(126, 123, 118), c(186, 188, 192), c(236, 232, 222), c(22, 26, 34)
		local FX, RX, R = -7.95, 7.6, 2.2
		local s = all:limb("Body", CF(), "turn x 0.7 4") -- rocks a little on its springs, the wheels stay on the ground
		local arches = { { FX, R, R + 0.28 }, { RX, R, R + 0.3 } }
		local body = shell({
			from = -14, to = 14, low = { { -14, 1.76 }, { -13.5, 1.5 }, { -12.4, 1.28 }, { -10.6, 1.15 }, { -5, 1.2 }, { 10, 1.2 }, { 11.4, 1.32 }, { 12.8, 1.62 }, { 14, 1.95 } },
			round = { { -14, 0.5 }, { -13.5, 0.8 }, { -12.6, 1.25 }, { -11, 1.6 }, { -8, 1.75 }, { -5, 1.5 }, { -1, 1.2 }, { 3, 1.15 }, { 5, 1.4 }, { 7.6, 1.9 }, { 10, 1.9 }, { 12.4, 1.3 }, { 14, 0.5 } },
			mid = { { -14, 2.84 }, { -13.6, 3.06 }, { -13, 3.36 }, { -12, 3.77 }, { -10.4, 4.3 }, { -8.6, 4.75 }, { -7, 5 }, { -5, 5.2 }, { -2.6, 5.4 }, { 0, 5.4 }, { 8, 5.5 }, { 11, 5.35 }, { 12.5, 5.25 }, { 13.3, 5.36 }, { 14, 5.6 } },
			edge = { { -14, 2.72 }, { -13.7, 3.14 }, { -13.2, 3.72 }, { -12.5, 4.25 }, { -11.6, 4.7 }, { -10.4, 5.1 }, { -9, 5.36 }, { -7.8, 5.42 }, { -6.3, 5.35 }, { -4.5, 5.2 }, { -2, 5.1 }, { 0.5, 5.02 }, { 3, 5.05 }, { 4.6, 5.25 }, { 6, 5.55 }, { 7.6, 5.76 }, { 9, 5.7 }, { 10.5, 5.42 }, { 12, 5.08 }, { 13.2, 5.04 }, { 14, 5.22 } },
			wide = { { -14, 1.86 }, { -13.85, 2.6 }, { -13.5, 3.34 }, { -13.2, 3.8 }, { -12.6, 4.45 }, { -11.9, 4.8 }, { -10.6, 5.06 }, { -8.8, 5.14 }, { -6.6, 5.08 }, { -4.4, 4.98 }, { -1.8, 4.85 }, { 0.85, 4.65 }, { 3, 4.55 }, { 4.4, 4.76 }, { 6.1, 5.18 }, { 7.9, 5.28 }, { 9.7, 5.1 }, { 11.4, 4.72 }, { 12.7, 4.35 }, { 14, 4.1 } },
			foot = { { -14, 1.22 }, { -13.7, 2.15 }, { -13.4, 2.8 }, { -12.4, 3.8 }, { -10.8, 4.6 }, { -5, 4.6 }, { -3, 4.3 }, { 3, 4.15 }, { 5, 4.5 }, { 9.8, 4.75 }, { 11.4, 4.4 }, { 12.8, 3.95 }, { 14, 3.5 } },
			arches = arches,
		})
		local wavy = body.top
		function body.top(x, z) -- the hood is flat in the middle, the fenders rise beside it
			local flat = 1.5 * clamp((x + 13.7) / 0.9, 0, 1) * clamp((-5 - x) / 4, 0, 1)
			local r = body.line.wide(x) - body.line.round(x)
			return V(x, wavy(x, abs(z) < r and max(0, abs(z) - flat) * r / (r - flat) or z).Y, z)
		end
		local cabin = shell({
			low = { { -2.35, 4.2 }, { 5.9, 4.2 }, { 6.5, 4.5 }, { 7, 4.68 }, { 7.6, 4.75 }, { 8.2, 4.68 }, { 8.7, 4.5 }, { 9.3, 4.2 }, { 11, 4.2 }, { 12, 4.55 }, { 13, 4.9 } }, -- goes round the rear wheel, or red paint shows above the tire
			from = -2.35, to = 13, bulge = 1.2, round = { { -2.35, 0.5 }, { -1, 1.3 }, { 0.5, 1.5 }, { 3, 1.4 }, { 7, 1.6 }, { 10, 1.4 }, { 13, 0.7 } },
			mid = { { -2.35, 5.34 }, { -1.95, 5.62 }, { -1, 6.24 }, { 0, 6.9 }, { 0.8, 7.4 }, { 1.2, 7.61 }, { 1.8, 7.78 }, { 3, 7.86 }, { 4.3, 7.8 }, { 5.65, 7.64 }, { 7, 7.38 }, { 8.3, 7.04 }, { 9.65, 6.64 }, { 11, 6.14 }, { 12.2, 5.64 }, { 13, 5.3 } },
			edge = { { -2.35, 5.1 }, { -1.95, 5.32 }, { -1, 5.94 }, { 0, 6.62 }, { 0.8, 7.16 }, { 1.2, 7.38 }, { 1.8, 7.56 }, { 3, 7.66 }, { 4.5, 7.58 }, { 6, 7.36 }, { 7.5, 7.02 }, { 9, 6.6 }, { 10.5, 6.1 }, { 12, 5.5 }, { 13, 5.1 } },
			wide = { { -2.35, 1.6 }, { -2.1, 2.6 }, { -1.6, 3.5 }, { -1, 4 }, { -0.35, 4.25 }, { 0.5, 4.2 }, { 1.5, 3.95 }, { 2.5, 3.8 }, { 4, 3.66 }, { 6, 3.5 }, { 8, 3.45 }, { 10, 3.3 }, { 12, 2.9 }, { 13, 2.6 } },
			foot = { { -2.35, 1.8 }, { -1.9, 3 }, { -1.2, 3.9 }, { -0.35, 4.35 }, { 1, 4.5 }, { 3, 4.45 }, { 5, 4.5 }, { 8, 4.6 }, { 10, 4.3 }, { 11, 3.95 }, { 12, 3.41 }, { 13, 2.71 } },
		})
		local LEAN = 0.25 -- the tail is cut off slanted: the lip stands out at the top. Its lower edge and corners get round towards the end
		local function bow(z) return 0.95 * (abs(z) / 4.1) ^ 2.2 end -- seen from above the back edge is an arc
		local function lean(p)
			local x, y, z = p.X, p.Y, p.Z
			if x < -13.3 then -- the mouth is a flat oval
				local k = lerp(1, 1 / max(0.05, sqrt((z / 1.86) ^ 2 + ((y - 2.3) / 0.56) ^ 2)), min(1, (-13.3 - x) / 0.65))
				y, z = 2.3 + (y - 2.3) * k, z * k
			elseif x > -9.5 and x < -5.5 then -- hump over the engine
				local p = (x + 9.5) / 4
				local k = z / (1.2 * sin(math.pi * clamp(p, 0.02, 0.98)) ^ 0.5 * lerp(1.1, 0.75, p))
				y += 0.32 * max(0, 1 - k * k) * sin(math.pi * p ^ 0.8)
			end
			local q = 1.05 * clamp((x - 10.4) / 2.6, 0, 1)
			local cy = body.line.low(x) + q
			if q > 0.05 and y < cy then
				local cz = body.side(x, cy).Z - q
				local a, b = abs(z) - cz, y - cy
				local d = sqrt(a * a + b * b)
				if a > 0 and d > q then y, z = cy + b / d * q, math.sign(z) * (cz + a / d * q) end
			end
			if x > 10.4 then x -= ((x - 10.4) / 3.6) ^ 1.5 * bow(z) end
			if x > 11 and y < 5.22 then x -= (x - 11) / 3 * ((5.22 - y) * LEAN + 0.32 * max(0, 2.9 - y) ^ 2) end
			return V(x, y, z)
		end

		------------------------------ outlines of the openings: three half-moons in the hood, two drop-shaped lamps, all windows
		local moons = s:check("count", 3, 2)
		local top = plane(body.top(-12.95, 0), V(-0.62, 1, 0), V(1, 0.5, 0))
		local function moon(i, w, back, h, deep) -- straight edge at the back, round in front
			local on, t = onto(body, top * CF((i - (moons + 1) / 2) * 1.54, 0, 0)), {}
			local function f(u, v) local p = on(u, v); return (deep > 0 and lean(p) or p) - top.ZVector * deep end -- the skin is bent after it is cut, what lies below follows it
			for k = 0, 14 do local a = math.pi * (1 + k / 14); t[k + 1] = f(math.sign(cos(a)) * abs(cos(a)) ^ 0.83 * w, back - h * abs(sin(a))) end
			for k = 1, 5 do table.insert(t, f(lerp(w, -w, k / 6), back)) end
			return t
		end
		local HOOD = plane(body.top(-11.1, 0), V(-0.3, 1, 0), V(1, 0, 0)) -- place of the big number
		local lamp = plane(body.side(-12.55, 3.78), onSide(body, -12.55, 3.78).ZVector, V(0.5, 1, 0.6))
		local onLamp = onto(body, lamp)
		local function drop(a) return cos(a) * 0.86 * (1 + 0.16 * sin(a)), sin(a) * (sin(a) > 0 and 0.98 or 1.3) end
		local bowl = {}
		for i = 1, 30 do bowl[i] = onLamp(drop(2 * math.pi * i / 30)) end
		local function shield(p, t) -- windshield: reaches round the corners, p = 0 .. 1 from the hood to the roof
			local k = 2 * t - 1
			local x, y, q = lerp(-0.35, 1.45, p), lerp(5.22, 7.2, p), abs(k)
			local a = math.atan2(cabin.side(x, y).Z, y - 4.2) * lerp(q, sin(q * math.pi / 2), 0.6)
			return around(cabin, lerp(lerp(-1.95, 1, p), x, q ^ 2.2), 4.2, k < 0 and -a or a)
		end
		local function window(p, t) return cabin.side(lerp(lerp(0.6, 1.9, t), lerp(4.8, 5.28, t), p), lerp(5.14, 7.02, t)) end
		local function rear(p, t) local k = 2 * t - 1; return cabin.top(lerp(6.7 + 0.25 * k * k, 10.5 - 0.3 * k * k, p), k * lerp(3.1, 2.8, p)) end
		local panes = { rim(shield, 0.1, 0.04, 6, 18), rim(rear, 0.13, 0.08, 7, 11), rim(window, 0.07, 0.16, 8, 4) }

		------------------------------ paint: one skin over the body, one over the cabin, cut open for lamps, moons and windows
		local car, roof = hide(body, arches, lean), hide(cabin)
		local skin, top2
		local function draw()
			if not skin then
				local holes = { bowl, across(bowl) }
				for i = 1, moons do table.insert(holes, moon(i, 0.61, 0.38, 0.84, 0)) end
				skin = table.pack(car.mesh({ from = -14, to = 14, step = 0.8, fine = -5.4, k = 0.45, holes = holes, at = { -13.93, -13.82, -13.66, -13.46, -13.24, -13.02, -12.8, -12.58, -12.36, -12.12, -11.88, -11.6, -11.3, 12.6, 13.2, 13.65 } }))
			end
			return skin
		end
		local function drawRoof() if not top2 then top2 = table.pack(roof.mesh({ from = -2.35, to = 13, step = 0.55, k = 0.42, deep = 0.14, holes = { panes[1], panes[2], panes[3], across(panes[3]) } })) end return top2 end
		s:mesh(moons == 3 and "velo.body" or "velo.bodyfake", function()
			local m = draw()
			return shaded(dent({ v = table.clone(m[1].v), f = table.clone(m[1].f) }, m[4], { { 0.07, -0.05 }, { 0.22, -0.06 }, { 0.33, 0.03 }, { 0.4, 0.36 } }, nil, true)) -- the tail is hollow behind its lip
		end, RED, "Paint")
		local FAR = CF(0, 12, 0) -- the kit turns a drawing round when most of it looks to its middle. So what looks down is drawn far below and lifted to its place
		local lid = s:limb("Roof", CF()) -- a limb of its own, or the kit takes its lower side and parts of the seats for hidden and cuts holes into them
		lid:mesh("velo.roof", function() return shaded(drawRoof()[1]) end, RED, "Paint")
		lid:mesh("velo.lining", function() return G.move(drawRoof()[2], FAR:Inverse()) end, c(38, 34, 38), "Paint", { at = FAR })
		s:mesh("velo.under", function() -- everything dark below: the bottom, discs behind the wheels
			return G.move(sum(draw()[5], wells({ { FX, R, R + 0.26, 3.37 }, { RX, R, R + 0.28, 3.31 } }, body)), FAR:Inverse())
		end, BLACK, "Smooth", { at = FAR })
		s:box(-0.15, 1, 0, 20.3, 1.65, 6.2, BLACK, "Smooth") -- floor

		------------------------------ glass and the inside: two blue seats, dashboard with three dials, wooden steering wheel, roll bar
		s:mesh("velo.glass", function() return bare(G.join(one(cabin, shield, { nu = 8, nv = 22, out = -0.05, deep = 0.02 }), one(cabin, rear, { nu = 7, nv = 12, out = -0.05, deep = 0.02 }), pair(cabin, window, { nu = 7, nv = 5, out = -0.05, deep = 0.02 }))) end, GLASS, "Glossy", { t = 0.5 })
		s:mesh("velo.cockpit", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			put(bare(G.skin(function(p, t) local x = lerp(-1.7, 11, p); local w = cabin.side(x, 5.15).Z; for _ = 1, 5 do w = cabin.side(x, body.top(x, w).Y + 0.1).Z end; local q = 2 * t - 1; local z = math.sign(q) * abs(q) ^ 0.6 * (w - 0.13); return V(x, body.top(x, z).Y, z) end, { nu = 18, nv = 8, out = 0.1, mid = V(3, -20, 0) })), c(34, 32, 38))
			local seat = CF(3.15, 6, 1.6) * rz(-16) * ry(-90)
			put(G.both(G.move(G.extrude(G.roundRect(1.9, 2, 0.5, 4), 0.5, { bevel = 0.14 }), seat)), c(42, 52, 90))
			local folds = {}
			for i = -2, 2 do table.insert(folds, G.move(G.extrude(G.roundRect(0.24, 1.42, 0.08, 2), 0.2), seat * CF(i * 0.3, 0, 0.22))) end
			put(G.both(G.join(table.unpack(folds))), c(54, 66, 108))
			put(G.both(G.move(G.extrude(G.roundRect(1.9, 1.7, 0.4, 3), 0.5, { bevel = 0.12 }), CF(2, 5.3, 1.6) * rx(-90))), c(42, 52, 90))
			put(G.move(G.extrude(G.roundRect(0.95, 0.9, 0.28, 3), 6.8, { bevel = 0.05 }), CF(0.05, 5.4, 0)), c(30, 30, 35))
			local dials = {}
			for i, z in { 1.05, 1.6, 2.15 } do dials[i] = G.move(G.lathe({ { 0.24, 0 }, { 0.24, 0.06 }, { 0.17, 0.06 }, { 0.17, 0 } }, { n = 12, closed = true }), CF(0.5, 5.6, z) * rz(-90)) end
			put(G.join(table.unpack(dials)), SILVER)
			local wheel = CF(1.3, 6, 1.6) * rz(-62)
			put(G.move(G.lathe(G.circle(0.07, 6, 0.66, 0), { n = 22, closed = true }), wheel), c(150, 88, 44))
			put(G.move(G.join(G.spin(G.move(G.cube(0.05, 0.14, 0.64), CF(0, 0, 0.32)), 3, "y"), G.lathe({ { 0.15, -0.05 }, { 0.15, 0.08 }, { 0, 0.1 } }, { n = 10 }), G.lathe({ { 0.07, -1 }, { 0.07, 0 } }, { n = 6 })), wheel), BRIGHT)
			put(G.join(G.tube({ V(1.1, 5.2, 0), V(1.15, 5.9, 0) }, 0.05, { n = 5 }), G.move(G.lathe({ { 0, -0.13 }, { 0.13, 0 }, { 0, 0.13 } }, { n = 8 }), CF(1.15, 5.95, 0))), BRIGHT) -- gear lever
			local bar = {}
			for i = 0, 10 do local a = rad(lerp(-100, 100, i / 10)); local p = around(cabin, 4.7, 5.2, a); bar[i + 1] = p + (V(4.7, 5.2, 0) - p).Unit * 0.38 end
			put(G.tube(bar, 0.09, { n = 6 }), c(66, 66, 74))
			return G.tint(list)
		end, ALL, "Smooth")

		------------------------------ mouth, lamps, plates
		local nose = CF(-14, 2.28, 0) * ry(-90)
		local fog = plane(body.front(2.75, 2.15), V(-1, 0.05, 0.42), V(0, 1, 0))
		local small = plane(body.side(-11.1, 2.75), V(-0.35, 0.05, 1), V(0, 1, 0)) -- little round lamp before the wheel
		local LEAD = lamp.ZVector
		local function lens(r, base, rise, n) return G.both(G.skin(function(p, t) local a = 2 * math.pi * p; return onLamp(0.02 + cos(a) * r * t, 0.2 + sin(a) * r * t) + LEAD * (base + rise * (1 - t * t)) end, { nu = n, nv = 3, out = 0, deep = 0.05, mid = body.mid })) end
		s:mesh("velo.covers", function() return bare(G.both(G.skin(function(p, t) local u, v = drop(2 * math.pi * p); return onLamp(u * t, v * t) end, { nu = 28, nv = 4, out = 0.03, deep = 0.02, mid = body.mid }))) end, c(206, 216, 226), "Glossy", { t = 0.87 })
		local glow = s:limb("Lamps", nil, "glow 0.72 5 up")
		glow:mesh("velo.light", function() -- the fluted glass is lit from behind: seven thin bright lines
			local list = {}
			local a, b = lamp.XVector.Y, lamp.YVector.Y -- upright, however the lamp is turned
			a, b = a / sqrt(a * a + b * b), b / sqrt(a * a + b * b)
			for i = -3, 3 do
				local h, u = sqrt(0.46 ^ 2 - (i * 0.135) ^ 2), i * 0.135
				local t = {}
				for k = -1, 1 do t[k + 2] = onLamp(0.02 + b * u + a * k * h, 0.2 - a * u + b * k * h) + LEAD * (-0.24 + 0.16 * (1 - u ^ 2 / 0.27 - (k * h) ^ 2 / 0.27) + 0.01) end
				list[i + 4] = G.tube(t, 0.022, { n = 4 })
			end
			return G.both(G.join(table.unpack(list)))
		end, c(206, 200, 178), "Neon")
		s:mesh("velo.lenses", function() -- everything of glass in color
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			put(bare(lens(0.54, -0.24, 0.16, 20)), c(150, 156, 168))
			put(G.both(G.move(G.extrude(G.roundRect(0.96, 0.46, 0.1, 3), 0.1), fog * CF(0, 0, 0.08))), c(136, 144, 160))
			put(G.both(G.move(G.lathe({ { 0.21, 0 }, { 0.17, 0.1 }, { 0, 0.14 } }, { n = 14 }), small * rx(90))), c(150, 156, 168))
			put(bare(G.both(spot(body, plane(body.side(-11.05, 3.72), V(-0.2, 0.1, 1), V(0, 1, 0)), 0.38, 0.14, 0.1, 14))), c(226, 120, 28))
			return G.tint(list)
		end, ALL, "Glossy")
		local tight = s:check("seams", true, false) -- a fake has a wide gap around the door
		s:mesh("velo.trim", function() -- all the small painted and black things
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			local edge = {}
			for i, k in flipped(draw()[3]) do edge[i] = draw()[1].v[k] end
			put(shaded(pit(sunk(edge, V(-1, 0, 0), { { 1, 0.01 }, { 0.97, 0.12 }, { 0.93, 0.5 } }), V(-1, 0, 0))), HOLE) -- mouth with a thin grid
			local grid = {}
			for i = -4, 4 do table.insert(grid, G.move(G.cube(0.05, 0.92 * sqrt(1 - (i * 0.38 / 1.95) ^ 2), 0.05), nose * CF(i * 0.38, 0.02, -0.42))) end
			for _, y in { -0.14, 0.18 } do table.insert(grid, G.move(G.cube(3.5, 0.05, 0.05), nose * CF(0, y, -0.4))) end
			put(G.join(table.unpack(grid)), c(62, 62, 68))
			local comet = { G.move(G.extrude(G.star(5, 0.25, 0.11), 0.1), CF(-0.38, 0, 0)) }
			for i, q in { { 0.11, 0.46 }, { 0, 0.7 }, { -0.11, 0.46 } } do comet[i + 1] = G.extrude({ { -0.1, q[1] - 0.03 }, { q[2], q[1] * 1.25 - 0.012 }, { q[2], q[1] * 1.25 + 0.012 }, { -0.1, q[1] + 0.03 } }, 0.07) end
			put(G.move(G.join(table.unpack(comet)), nose * CF(-0.1, 0.03, -0.26)), BRIGHT)
			put(shaded(twice(pit(sunk(bowl, LEAD, { { 1.03, 0.02 }, { 0.99, 0.08 }, { 0.92, 0.3 }, { 0.78, 0.44 } }), LEAD))), c(150, 150, 153)) -- lamp bowls, a dark gap round the lamp
			put(G.both(G.skin(function(p, t) local a = 2 * math.pi * p; return onLamp(0.02 + cos(a) * 0.74 * t, 0.2 + sin(a) * 0.74 * t) - LEAD * 0.42 end, { nu = 20, nv = 1, out = 0.02, deep = 0.02, mid = body.mid })), c(38, 38, 44))
			put(G.both(outline(body, lamp * CF(0, 0, 0), function(a) return 0.02 + cos(a) * 0.59, 0.2 + sin(a) * 0.59 end, 0.075, 22, -0.2)), BRIGHT)
			local ribs = {}
			for i = -2, 2 do ribs[i + 3] = G.move(G.cube(0.03, 0.4, 0.04), CF(i * 0.17, 0, 0)) end
			put(G.both(G.move(G.join(table.unpack(ribs)), fog * CF(0, 0, 0.14))), c(200, 206, 214))
			put(bare(G.both(spot(body, plane(body.front(3.74, 2.2), V(-1, 0, 0.9), V(0, 1, 0)), 0.42, 0.38, 0.035, 18))), HOLE)
			put(G.both(outline(body, plane(body.front(3.74, 2.2), V(-1, 0, 0.9), V(0, 1, 0)), function(a) return cos(a) * 0.43, sin(a) * 0.39 end, 0.055, 16)), SHADE)
			-- lines of the hood, the trunk and round the wheels
			local function along(q, n, y) local t = {}; for i, p in q do t[i] = V(p[1], 0, p[2]) end; t = smooth(t, 3); for i, p in t do t[i] = y(p) end; return G.both(G.tube(t, 0.05, { n = 4 })) end
			put(along({ { -3.2, 0 }, { -3.3, 1.6 }, { -3.6, 2.75 }, { -4.6, 2.95 }, { -6.5, 2.85 }, { -8.4, 2.7 }, { -9.3, 2.3 }, { -9.62, 1.2 }, { -9.7, 0 } }, 3, function(p) return body.top(p.X, p.Z) end), SHADE)
			put(along({ { 11, 0 }, { 11.05, 1.6 }, { 11.2, 2.5 }, { 11.7, 2.85 }, { 12.8, 2.9 }, { 13.35, 2.7 }, { 13.5, 1.5 }, { 13.5, 0 } }, 3, function(p) return V(p.X, max(body.top(p.X, p.Z).Y, p.X < 13 and cabin.top(p.X, p.Z).Y or 0), p.Z) end), SHADE)
			put(lips(body, arches, 0.08), SHADE)
			-- white circles, three slots, scoop behind the wheel, slot behind the window, cream shield with V
			put(bare(spot(body, HOOD, 1.46, 1.46, 0.09)), CREAM)
			put(bare(G.both(spot(body, plane(body.side(2.2, 3.46), V(0, 0.05, 1), V(0, 1, 0)), 1.25, 1.25, 0.09))), CREAM)
			for i = 0, 2 do put(bare(body.pair(function(p, t) local q = sin(math.pi * clamp(t, 0.03, 0.97)) ^ 0.25; return body.side(-3.45 + i * 0.76 + (1 - t) * 0.42 + (p - 0.5) * 0.44 * q, lerp(2.45, 4.25, t)) end, { nu = 2, nv = 8, out = s.rec and 0.12 or 0.035 })), HOLE) end -- the small copy for the shelf is coarser, there they lie higher
			put(bare(body.pair(function(p, t) -- runs along the wheel arch, wide at the top, a point at the bottom
				local y = lerp(1.95, 4.0, t)
				local x = RX + sqrt((R + 0.72) ^ 2 - (y - R) ^ 2) + 0.05
				return body.side(x + p * (0.1 + 0.95 * t ^ 0.8) * (t > 0.86 and sqrt(max(0, 1 - ((t - 0.86) / 0.145) ^ 2)) or 1), y)
			end, { nu = 4, nv = 14, out = 0.035 })), HOLE)
			put(bare(cabin.pair(function(p, t) return cabin.side(5.95 + p * 0.34 + t * 0.12, lerp(5.95, 6.75, t)) end, { nu = 1, nv = 3, out = 0.03 })), HOLE)
			put(G.both(G.move(G.extrude({ { 0, 0.38 }, { 0.36, 0.42 }, { 0.37, 0.08 }, { 0.31, -0.14 }, { 0.18, -0.34 }, { 0, -0.48 }, { -0.18, -0.34 }, { -0.31, -0.14 }, { -0.37, 0.08 }, { -0.36, 0.42 } }, 0.16), onSide(body, -1.6, 4.5))), c(236, 226, 190))
			put(G.both(G.move(ribbon({ { -0.17, 0.24 }, { 0, -0.2 }, { 0.17, 0.24 } }, 0.1, 0.08), onSide(body, -1.6, 4.5) * CF(0, 0.02, 0.1))), DARK)
			for _, z in { -1, 1 } do for _, q in { 1.95, 2.5 } do -- holes of the pipes
				local a, b = V(10.4, 1.2, z * (q - 0.2)), V(13.75, 1.3, z * (q + 0.08))
				local l = (b - a).Magnitude
				put(G.move(G.lathe({ { 0.19, l - 0.02 }, { 0.19, l + 0.05 }, { 0, l + 0.05 } }, { n = 12 }), CFrame.lookAt(a, b) * rx(-90)), HOLE)
			end end
			-- two raised vents in front of the windshield, open to the front, wipers
			local function hump(k) return G.skin(function(p, t)
				local q = 2 * t - 1
				local x, z = -2.75 - 0.95 * p, 1.85 + q * 0.46 * sqrt(max(0, 1 - max(0, 0.45 - p) ^ 2 / 0.205))
				return body.top(x, z) + V(0, k * (1 - q * q) ^ 0.7 * sin(math.pi / 2 * min(1, p * 1.3)), 0)
			end, { nu = 6, nv = 6, out = 0.02, deep = 0.05, mid = body.mid }) end
			put(bare(G.both(hump(0.26))), DARK)
			put(bare(G.both(G.skin(function(p, t) local q = 2 * t - 1; return body.top(-3.71, 1.85 + q * 0.4) + V(0, 0.02 + p * 0.21 * (1 - q * q) ^ 0.7, 0) end, { nu = 2, nv = 6, out = 0.02, deep = 0.01, mid = V(4, 5, 1.85) }))), HOLE)
			for _, w in { { 0.46, 0.13, 0.36 }, { 0.75, 0.52, 0.8 } } do
				local blade = {}
				for i = 0, 5 do blade[i + 1] = lifted(shield, lerp(0.17, 0.07, i / 5), lerp(w[2], w[3], i / 5), 0.07, V(1, 5, 0)) end
				put(G.tube(blade, 0.045, { n = 4 }), c(30, 30, 35))
				put(G.tube({ lifted(shield, -0.05, w[1], 0.05, V(1, 5, 0)), lifted(shield, 0.05, (w[1] + (w[2] + w[3]) / 2) / 2, 0.12, V(1, 5, 0)), lifted(shield, 0.12, (w[2] + w[3]) / 2, 0.1, V(1, 5, 0)) }, { 0.06, 0.045, 0.035 }, { n = 5 }), c(150, 152, 156))
			end
			return G.tint(list)
		end, ALL, "Smooth")
		s:mesh(moons == 3 and "velo.moons" or "velo.moonsfake", function() -- half-moon openings: a red slope, then black
			local a, b, n = {}, {}, top.ZVector
			for i = 1, moons do
				a[i] = pit({ moon(i, 0.74, 0.5, 0.99, 0.1), moon(i, 0.55, 0.34, 0.66, 0.13) }, n, true) -- the outer ring reaches far under the skin, whose openings have fewer corners
				b[i] = pit({ moon(i, 0.6, 0.39, 0.74, 0.17), moon(i, 0.54, 0.33, 0.64, 0.2), moon(i, 0.5, 0.28, 0.56, 0.55) }, n) -- the black begins under the slope
			end
			table.insert(a, draw()[6])
			return G.tint({ { shaded(sum(table.unpack(a))), DARK }, { shaded(sum(table.unpack(b))), HOLE } })
		end, ALL, "Smooth")
		s:mesh(tight and "velo.door" or "velo.doorfake", function()
			local pts = {}
			for _, q in { { -0.42, 5.0 }, { -0.62, 4.4 }, { -0.7, 3.4 }, { -0.66, 2.55 }, { -0.38, 2.26 }, { 1, 2.2 }, { 3, 2.2 }, { 4.1, 2.32 }, { 4.6, 2.9 }, { 4.82, 3.8 }, { 4.88, 4.7 }, { 4.84, 5.12 } } do table.insert(pts, V(q[1], q[2], 0)) end
			pts = smooth(pts, 3)
			if tight then
				for i, p in pts do pts[i] = V(p.X, p.Y, onCar(body, cabin, p.X, p.Y) - 0.02) end
				return G.both(G.tube(pts, 0.055, { n = 5 }))
			end
			local function at(p) local q = clamp(p, 0, 1) * (#pts - 1) + 1; local i = min(floor(q), #pts - 1); return pts[i]:Lerp(pts[i + 1], q - i) end
			return bare(G.both(G.skin(function(p, t) -- flat dark band
				local a, b, m = at(p - 0.012), at(p + 0.012), at(p)
				local d = V(b.X - a.X, b.Y - a.Y, 0).Unit
				local x, y = m.X - d.Y * (t - 0.5) * 0.3, m.Y + d.X * (t - 0.5) * 0.3
				return V(x, y, onCar(body, cabin, x, y))
			end, { nu = 44, nv = 2, out = 0.04, deep = 0.04, mid = body.mid })))
		end, tight and SHADE or c(24, 10, 12), "Smooth")

		------------------------------ chrome
		local slope = 1 / sqrt(1 + LEAN * LEAN)
		local tail = CFrame.fromMatrix(V(14, 5.22, 0), V(0, 0, -1), V(LEAN, 1, 0) * slope, V(1, -LEAN, 0) * slope) * CF(0, 0, -0.36) -- the hollow back panel, y runs down along it
		local function onTail(y) return (y - 5.22) / slope end
		local function tailAt(x, y) return tail * CF(x, onTail(y), -bow(x)) * ry(math.sign(x) * math.deg(math.atan(0.51 * (abs(x) / 4.1) ^ 1.2))) end
		s:mesh("velo.chrome", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col or SILVER }) end
			local edge = {}
			for i, k in draw()[3] do if i % 2 == 1 then table.insert(edge, draw()[1].v[k] - V(0.02, 0, 0)) end end
			put(G.tube(edge, 0.085, { n = 6, closed = true })) -- round the mouth
			put(G.both(outline(body, lamp, drop, 0.085, 28)))
			local screws = {}
			for i, a in { 65, 135, 190, 262, 340 } do local u, v = drop(rad(a)); screws[i] = G.move(G.lathe({ { 0.07, -0.04 }, { 0.06, 0.03 }, { 0, 0.05 } }, { n = 6 }), (lamp - lamp.Position + onLamp(u * 0.92, v * 0.92)) * rx(90)) end
			for i, m in screws do screws[i] = G.move(m, CF(LEAD * 0.03)) end
			put(G.both(G.join(table.unpack(screws))))
			put(G.join(G.tube(panes[1], 0.085, { n = 5, closed = true }), G.tube(panes[2], 0.085, { n = 5, closed = true }), G.both(G.tube(panes[3], 0.075, { n = 5, closed = true }))))
			put(G.both(G.move(G.frame(G.roundRect(1.16, 0.64, 0.16, 4), G.roundRect(0.94, 0.44, 0.1, 4), 0.34, { bevel = 0.04 }), fog * CF(0, 0, -0.03))))
			put(G.both(G.move(G.lathe({ { 0.28, -0.1 }, { 0.28, 0.05 }, { 0.22, 0.1 }, { 0.2, 0 } }, { n = 16, closed = true }), small * rx(90))))
			put(G.both(G.join(G.move(G.extrude(G.roundRect(0.62, 0.17, 0.08, 3), 0.2, { bevel = 0.03 }), onSide(body, 4.3, 4.5) * CF(0, 0, 0.08)), G.move(G.extrude(G.circle(0.12, 10), 0.24), onSide(body, 4.3, 4.5) * CF(0.2, 0, 0.12)))))
			-- mirror on the driver's side
			put(G.tube({ V(0.1, 5, 4.42), V(0.08, 5.35, 4.62), V(0.05, 5.62, 4.78) }, 0.06, { n = 5 }))
			put(G.move(G.lathe({ { 0, -0.2 }, { 0.17, -0.16 }, { 0.28, -0.02 }, { 0.31, 0.14 }, { 0.31, 0.2 }, { 0.26, 0.2 }, { 0.25, 0.14 }, { 0, 0.14 } }, { n = 18 }), CF(0.05, 5.7, 4.84) * ry(14) * rz(-90)))
			-- fuel cap with hinge and grip, hood pins, handle of the trunk, two catches over the back panel
			local cap = V(10.95, 0, 3.5); cap = V(cap.X, max(body.top(cap.X, cap.Z).Y, cabin.top(cap.X, cap.Z).Y), cap.Z)
			put(G.move(G.join(G.lathe({ { 0.5, -0.2 }, { 0.5, 0.08 }, { 0.46, 0.13 }, { 0.4, 0.13 }, { 0.38, 0.18 }, { 0.22, 0.25 }, { 0, 0.27 } }, { n = 22 }), G.move(G.cube(0.62, 0.07, 0.13), CF(0.16, 0.26, 0)), G.move(G.cube(0.2, 0.2, 0.3), CF(-0.5, 0.08, 0))), plane(cap, V(0.3, 1, 0.35), V(1, 0, 0)) * rx(90)))
			for _, q in { { -3.62, 3.05 } } do put(G.both(G.move(G.join(G.lathe({ { 0.15, -0.05 }, { 0.15, 0.05 }, { 0.06, 0.07 }, { 0.05, 0.2 }, { 0, 0.22 } }, { n = 10 }), G.move(G.lathe(G.circle(0.03, 4, 0.12, 0), { n = 10, closed = true }), CF(0, 0.2, 0) * rx(90))), CF(body.top(q[1], q[2]))))) end
			put(G.move(G.join(G.lathe({ { 0.1, -0.05 }, { 0.08, 0.14 }, { 0, 0.16 } }, { n = 8 }), G.move(G.cube(0.12, 0.07, 0.42), CF(0, 0.16, 0))), CF(12.7, max(body.top(12.7, 0).Y, cabin.top(12.7, 0).Y), 0)))
			for _, z in { -1.05, 1.05 } do put(G.move(G.join(G.cube(0.3, 0.12, 0.16), G.move(G.lathe({ { 0.13, 0 }, { 0.13, 0.14 }, { 0.07, 0.22 }, { 0, 0.23 } }, { n = 10 }), CF(0, -0.02, 0.04) * rx(90))), tailAt(z, 4.86) * CF(0, 0, 0.06))) end
			-- frames of the tail lamps
			local ring = G.move(G.lathe({ { 0.28, 0 }, { 0.37, 0 }, { 0.37, 0.12 }, { 0.28, 0.17 } }, { n = 18, closed = true }), rx(90))
			for _, x in { -2.95, 2.95 } do
				for _, y in { 4.2, 3.47 } do put(G.move(ring, tailAt(x, y))) end
				put(G.move(G.frame(G.roundRect(0.7, 0.36, 0.06, 2), G.roundRect(0.58, 0.24, 0.04, 2), 0.16), tailAt(x, 2.93) * CF(0, 0, 0.06)))
			end
			-- four pipes that open like a trumpet, a pipe under each door, towing ring
			for _, z in { -1, 1 } do for _, q in { 1.95, 2.5 } do
				local a, b = V(10.4, 1.2, z * (q - 0.2)), V(13.75, 1.3, z * (q + 0.08))
				put(G.move(G.lathe({ { 0.17, 0 }, { 0.17, 1.4 }, { 0.25, 1.8 }, { 0.25, (b - a).Magnitude }, { 0.19, (b - a).Magnitude } }, { n = 14 }), CFrame.lookAt(a, b) * rx(-90)), c(116, 113, 108))
			end end
			put(G.both(G.tube({ V(-5.5, 1.25, 3.3), V(-4.7, 1.02, 3.85), V(-3.4, 0.98, 4), V(3, 0.98, 3.95), V(4.4, 1.02, 3.85), V(5.2, 1.25, 3.3) }, 0.2, { n = 8 })))
			put(G.move(G.lathe(G.circle(0.07, 6, 0.3, 0), { n = 14, closed = true }), CF(13.1, 1.72, 0.9) * ry(90) * rx(90) * rx(20)), c(204, 146, 22))
			return G.tint(list)
		end, ALL, "Chrome")

		------------------------------ tail: round lamps, reflectors, plate. And the plate under the mouth
		s:mesh("velo.taillights", function()
			local list = {}
			for _, x in { -2.95, 2.95 } do
				for _, q in { { 4.2, c(222, 116, 24) }, { 3.47, c(140, 12, 20) } } do table.insert(list, { G.move(G.lathe({ { 0.29, 0 }, { 0.29, 0.14 }, { 0.22, 0.26 }, { 0.1, 0.35 }, { 0, 0.37 } }, { n = 18 }), tailAt(x, q[1]) * rx(90)), q[2] }) end
				table.insert(list, { G.move(G.cube(0.6, 0.26, 0.14), tailAt(x, 2.93) * CF(0, 0, 0.05)), c(196, 66, 26) })
			end
			return G.tint(list)
		end, ALL, "Glossy")
		local number = { color = c(26, 26, 32), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold) }
		local year = s:check("label", "250", "205")
		s:part(tail * CF(0, onTail(3.7), 0.04), 4.2, 0.98, 0.14, c(26, 26, 32), "Smooth")
		s:part(tail * CF(0, onTail(3.7), 0.14), 3.86, 0.66, 0.1, CREAM, "Smooth")
		s:text(tail * CF(0, onTail(3.7), 0.23), 3.7, 0.6, "VELOCARI " .. year, number)
		s:part(CF(-13.86, 1.4, 0) * ry(-90) * rx(-6), 2, 0.6, 0.14, c(28, 28, 34), "Smooth")
		s:text(CF(-13.95, 1.41, 0) * ry(-90) * rx(-6), 1.7, 0.46, "V " .. year, { color = CREAM, stroke = false, pad = 0, font = number.font })
		s:text(HOOD * CF(0, 0, 0.16), 2.2, 1.7, "62", number)
		local side = onSide(body, 2.2, 3.46)
		local r, u, n = side.RightVector, side.UpVector, -side.LookVector
		local other = CFrame.fromMatrix(V(side.X, side.Y, -side.Z), V(-r.X, -r.Y, r.Z), V(u.X, u.Y, -u.Z), V(n.X, n.Y, -n.Z)) -- the same place on the right side, as in a mirror
		for _, at in { side, other } do s:text(at * CF(0, 0, 0.16), 1.95, 1.5, "62", number) end

		------------------------------ wire wheels: fat tire, wide polished rim, crossed spokes, nut with three wings. They turn slowly, as if the car was driving
		local METAL = s:check("color", c(158, 156, 152), c(206, 134, 32))
		local function wheel(name, x, z, w)
			local out = z > 0 and 1 or -1
			local k = all:limb(name, CF(x, R, z) * (out < 0 and ry(180) or CF()), "spin z " .. out * 7)
			k:mesh("velo.tire", function() return G.lathe({ { 0.66, 0.1 }, { 0.72, 0.02 }, { 0.8, -0.02 }, { 0.82, -0.04 }, { 0.86, -0.02 }, { 0.95, 0.04 }, { 1, 0.16 }, { 1, 0.84 }, { 0.95, 0.96 }, { 0.84, 1.02 }, { 0.66, 0.9 } }, { n = 30, closed = true }) end, RUBBER, "Smooth", { at = CF(0, 0, w / 2) * rx(-90), size = V(R, w, R) })
			k:cylZ(0, 0, -w * 0.2, R * 1.36, w * 0.4, c(30, 30, 35), "Smooth")
			k:mesh("velo.wheel", function()
				local list = {}
				for i = 0, 43 do
					local a, d = 2 * math.pi * i / 44, (i % 2 == 0 and 1 or -1) * rad(32)
					local z0, z1 = i % 4 < 2 and 0.26 or 0.1, 0.08
					local p, q = V(cos(a) * 0.13, sin(a) * 0.13, z0), V(cos(a + d) * 0.61, sin(a + d) * 0.61, z1)
					list[i + 1] = G.move(G.cube(0.018, 0.018, (q - p).Magnitude), CFrame.lookAt((p + q) / 2, q))
				end
				local felly = G.move(G.lathe({ { 0.57, 0 }, { 0.63, 0.02 }, { 0.63, 0.32 }, { 0.68, 0.36 }, { 0.68, 0.43 }, { 0.63, 0.43 }, { 0.58, 0.34 } }, { n = 32, closed = true }), rx(90))
				local nut = G.join(G.move(G.lathe({ { 0.15, 0 }, { 0.15, 0.24 }, { 0.09, 0.32 }, { 0, 0.33 } }, { n = 16 }), rx(90)), G.spin(G.move(G.extrude({ { -0.05, 0 }, { 0.05, 0 }, { 0.03, 0.2 }, { -0.03, 0.2 } }, 0.05), CF(0, 0, 0.3)), 3, "z"))
				return G.tint({ { felly, function(p) return p.Z < 0.33 and c(132, 132, 136) or c(236, 236, 236) end }, { G.join(table.unpack(list)), c(206, 206, 206) }, { nut, ALL } })
			end, METAL, "Smooth", { size = V(R, R, R), at = CF(0, 0, w * 0.06) })
		end
		wheel("FrontLeft", FX, 4.12, 1.5)
		wheel("FrontRight", FX, -4.12, 1.5)
		wheel("RearLeft", RX, 4.16, 1.7)
		wheel("RearRight", RX, -4.16, 1.7)
	end)

	------------------------------------------------------------------------------------------------
	-- ROLLS-CHOICE ZERO: an open car that exists only once. Long smooth sides, upright grille with 12 bars, dark middle of the hood, wooden deck like on a boat.
	-- The deck opens like two wings, below it lies the silver for a picnic. The paint is mother of pearl: rose at the nose, violet in the middle, light blue at the tail
	Items.add("rollschoicezero", { name = "Rolls-Choice Zero", family = "Cars", level = "Mythic", yaw = 32, row = 22 }, function(s)
		local shimmer = s:check("seams", true, false) -- a fake is plain white
		local real = s:check("color", true, false) -- a fake has blue seats
		local tag, dye = shimmer and "" or ".white", real and "" or ".blue"
		local SHADE, LIP = shimmer and c(138, 124, 168) or c(150, 150, 152), shimmer and c(196, 184, 216) or c(196, 196, 198)
		local NIGHT, SILVER, INK, LINE = c(37, 29, 39), c(122, 118, 118), c(28, 24, 30), c(214, 203, 186)
		local VIOLET, PLUM = real and c(126, 86, 198) or c(40, 112, 208), real and c(64, 48, 104) or c(24, 54, 108)
		local function wood(k) return c(100, 86, 76):Lerp(k < 0 and c(62, 53, 48) or c(134, 118, 104), abs(k)) end -- k = -1 dark grain, 1 light grain
		local FX, RX, R = -9.8, 6.45, 2.1
		local arches = { { FX, R, R + 0.3 }, { RX, R, R + 0.3 } }
		local body = shell({ -- the first section is the dark block of the grille, the painted face beside it bends back a little
			from = -14, to = 14, bulge = 1.6, low = { { -14, 0.62 }, { -13, 0.6 }, { -11.5, 0.62 }, { -7, 0.7 }, { 4, 0.7 }, { 9, 0.8 }, { 11, 1.05 }, { 12.6, 1.5 }, { 14, 2.05 } },
			round = { { -14, 0.1 }, { -13.8, 0.3 }, { -13.5, 0.55 }, { -13, 0.85 }, { -12, 1 }, { -8, 1 }, { -4, 0.75 }, { 0, 0.62 }, { 4, 0.75 }, { 8, 0.95 }, { 12, 0.8 }, { 14, 0.5 } },
			mid = { { -14, 4.05 }, { -13.85, 4.18 }, { -13.6, 4.36 }, { -13.2, 4.6 }, { -12.5, 4.82 }, { -11.5, 5.01 }, { -10, 5.18 }, { -7, 5.44 }, { -4, 5.62 }, { 0, 5.74 }, { 4.2, 5.78 }, { 6, 5.68 }, { 8, 5.46 }, { 10, 5.16 }, { 12, 4.8 }, { 13.2, 4.56 }, { 14, 4.38 } },
			edge = { { -14, 4 }, { -13.85, 4.06 }, { -13.6, 4.2 }, { -13.2, 4.45 }, { -12.5, 4.7 }, { -11.5, 4.91 }, { -10, 5.09 }, { -7, 5.36 }, { -4, 5.56 }, { -1, 5.68 }, { 2, 5.68 }, { 4.5, 5.6 }, { 7, 5.38 }, { 9, 5.1 }, { 11, 4.78 }, { 13, 4.42 }, { 14, 4.22 } },
			wide = { { -14, 2.45 }, { -13.9, 3 }, { -13.75, 3.52 }, { -13.56, 4.04 }, { -13.37, 4.5 }, { -13.2, 4.75 }, { -13, 4.86 }, { -12.6, 4.9 }, { -11, 4.92 }, { 0, 4.9 }, { 5, 4.86 }, { 7, 4.76 }, { 9, 4.54 }, { 11, 4.16 }, { 12.4, 3.8 }, { 13.4, 3.45 }, { 13.8, 3.2 }, { 14, 2.95 } },
			foot = { { -14, 2.45 }, { -13.9, 2.97 }, { -13.75, 3.44 }, { -13.56, 3.9 }, { -13.37, 4.28 }, { -13.2, 4.47 }, { -13, 4.55 }, { -12.6, 4.58 }, { -10, 4.62 }, { 4, 4.6 }, { 8, 4.4 }, { 11, 3.75 }, { 13, 3.05 }, { 14, 2.6 } },
			arches = arches,
		})
		local C0, C1, HALF, FLOOR = -2.6, 4.15, 3.86, 2.4 -- the open cabin
		local D0, D1, DEEP = 4.75, 13.8, 1.15 -- the trunk under the wooden deck
		local function deckHalf(x) return body.line.wide(x) - lerp(0.98, 0.72, clamp((x - 4.75) / 9, 0, 1)) end
		local function top(x) return body.top(x, 0).Y end
		local function base(z) return -5.15 + 1.05 * (abs(z) / 3.8) ^ 2.2 end -- foot of the windshield

		-- the kit turns a drawing round when most of it looks to its middle. So what looks down is drawn far below and lifted to its place, and the hollows (cabin, trunk) are drawn far above
		local FAR = CF(0, 12, 0)
		local UP = V(0, 1, 0)

		------------------------------ outlines of all openings: hood middle, cabin, trunk, light strips, round lamps, low air intake
		local FRONT = V(-1, 0, 0.34).Unit
		local function strip2(p, t) return body.front(lerp(2.475 + 0.62 * (1 - t) ^ 1.3, 4.6 - 0.14 * (1 - t), p), lerp(3.5, 3.92, t)) end
		local function low(p, t) return body.front(lerp(2.3, 4.36, p), lerp(lerp(0.56, 0.68, p), lerp(1.3, 1.1, p), t)) end
		local function cab(p, t) local z = lerp(-HALF, HALF, t); return body.top(lerp(base(z) + 0.07, C1, p), z) end
		local function box(p, t) local x = lerp(D0 + 0.12, D1 - 0.28, p); return body.top(x, (2 * t - 1) * (deckHalf(x) - 0.14)) end
		local slit, vent, room, trunk, hood, lamp = rim(strip2, 0.05, 0.24, 12, 1), rim(low, 0.05, 0.12, 9, 1), rim(cab, 0.07, 0.07, 14, 10), rim(box, 0.05, 0.08, 14, 8), {}, {}
		local eye = plane(body.front(3.54, 2.84), FRONT, V(0, 1, 0))
		do
			local f = onto(body, eye)
			for i = 1, 24 do local a = rad(15 * i); lamp[i] = f(cos(a) * 0.42, sin(a) * 0.42) end
			local function side(k, z) local e = k * k; return body.top(lerp(-14, base(3.2) - 0.06, e), z * lerp(2.42, 3.2, e)) end
			for i = 0, 14 do hood[i + 1] = side(i / 14, 1) end
			for i = 1, 11 do local z = lerp(3.2, -3.2, i / 12); table.insert(hood, body.top(base(z) - 0.06, z)) end
			for i = 14, 0, -1 do table.insert(hood, side(i / 14, -1)) end
		end

		------------------------------ stern: the bumper stands out like the edge of a boat
		local stern = {}
		for _, q in { { 8.88, 4.46 }, { 10.8, 4.1 }, { 12.2, 3.72 }, { 13.3, 3.2 }, { 13.95, 2.4 }, { 14.2, 1.3 }, { 14.25, 0 }, { 14.2, -1.3 }, { 13.95, -2.4 }, { 13.3, -3.2 }, { 12.2, -3.72 }, { 10.8, -4.1 }, { 8.88, -4.46 } } do table.insert(stern, V(q[1], 0, q[2])) end
		stern = smooth(stern, 3)
		local function rail(p, out, y) -- a point on the line of the stern, pushed outwards
			local n = #stern - 1
			local i = clamp(floor(p * n), 0, n - 1)
			local a = stern[i + 1]:Lerp(stern[i + 2], p * n - i)
			local d = stern[min(i + 3, n + 1)] - stern[max(i, 1)]
			local o = V(-d.Z, 0, d.X).Unit
			if o:Dot(a - V(5, 0, 0)) < 0 then o = -o end
			return V(a.X, y, a.Z) + o * out * clamp(1 - abs(2 * p - 1) * 1.02, 0, 1) ^ 0.55 -- it grows out of the side
		end

		------------------------------ paint of mother of pearl: rose, violet, light blue, whiter on top
		local ROSE, LILA, ICE, PURE = Color3.new(1, 0.895, 0.935), Color3.new(0.94, 0.89, 1), Color3.new(0.85, 0.955, 1), Color3.new(1, 1, 1)
		local function pearl(p)
			if not shimmer then return c(226, 225, 222) end
			local k = clamp((p.X + 13 + (p.Y - 3) * 1.6) / 26, 0, 1)
			local a = k < 0.5 and ROSE:Lerp(LILA, k * 2) or LILA:Lerp(ICE, k * 2 - 1)
			a = a:Lerp(PURE, 0.18 + 0.42 * clamp((p.Y - body.line.edge(p.X)) / 0.7 + 1, 0, 1))
			return Color3.new(a.R * 0.935, a.G * 0.91, a.B * 0.955)
		end
		local skin
		local function draw()
			if not skin then
				local holes = { hood, room, trunk }
				for _, r in { slit, lamp, vent } do table.insert(holes, r); table.insert(holes, across(r)) end
				skin = table.pack(hide(body, arches).mesh({ from = -14, to = 14, step = 0.8, fine = -13, k = 0.45, holes = holes,
					at = { -13.92, -13.84, -13.76, -13.68, -13.6, -13.52, -13.44, -13.36, -13.28, -13.2, -13.12, -13.03, -12.92, -12.76, -12.55, -12.3, -5.2, -4.9, -4.5, 4.05, 4.5, 4.95, 13.3, 13.6, 13.85 } }))
			end
			return skin
		end
		local paint = s:limb("Paint", nil, "glow 0.95 6 up") -- the shine of the pearl comes and goes
		paint:studded("rolls2.body" .. tag, function()
			local m = draw()
			m = dent({ v = table.clone(m[1].v), f = table.clone(m[1].f) }, m[4], { { 0.5, 0 } }) -- closed at the back
			return shaded(sum(m, G.join(G.skin(function(p, t) local a = t * 96 - 6; return rail(p, 0.55 * cos(rad(a)) - 0.05, 2.12 - 1.05 * sin(rad(a))) end, { nu = 26, nv = 5, out = 0.03, deep = 0.3, mid = V(8, 1.8, 0) }))))
		end, ALL, "Paint", { paint = pearl })
		s:mesh("rolls2.under", function() return G.move(sum(draw()[5], wells({ { FX, R, R + 0.28, 3.41 }, { RX, R, R + 0.28, 3.29 } })), FAR:Inverse()) end, BLACK, "Smooth", { at = FAR })
		s:box(-1.7, 0.85, 0, 21.5, 1.27, 6.2, BLACK, "Smooth") -- floor

		------------------------------ nose
		local nose = CF(-14, 0, 0) * ry(-90) -- x = to the car's left, z = forwards
		local bars = s:check("count", 12, 10)
		local tail = CF(14, 0, 0) * ry(90)
		local function band(y, z0, z1, r, out, n, soft) -- a line round the nose at one height, both ends run out thin
			local pts, thick = {}, {}
			for i = 0, n do
				local z = lerp(z0, z1, i / n)
				local p = body.front(abs(z), y)
				pts[i + 1], thick[i + 1] = V(p.X - out - 0.14 * clamp(((soft or 0.14) / 2 + 2.55 - abs(z)) / (soft or 0.14), 0, 1), y, z + (z < 0 and -out or out) * 0.4), r * clamp(min(i, n - i) / 4, 0.2, 1)
			end
			return G.tube(pts, thick, { n = 6 })
		end
		s:mesh("rolls2.night", function() -- glossy dark: middle of the hood, block of the grille, panel at the back
			return G.join(
				bare(one(body, function(p, t) local k = 2 * t - 1; local e = p ^ 1.8; local h = lerp(2.48, 3.28, e); return body.top(lerp(-14, base(k * h) - 0.02, e), k * h) end, { nu = 18, nv = 10, out = 0.06, deep = 0.05 })),
				G.move(G.cube(4.94, 2.72, 0.44), nose * CF(0, 2.68, -0.11)),
				G.move(G.cube(4.94, 0.71, 0.3), nose * CF(0, 1.005, -0.18)),
				bare(one(body, function(p, t) return body.back((2 * p - 1) * lerp(2.35, 2.95, t), lerp(2.45, 4.2, t)) end, { nu = 14, nv = 4, out = 0.05 })))
		end, NIGHT, "Smooth")
		s:mesh(bars == 12 and "rolls2.bars" or "rolls2.barsfake", function()
			local list = {}
			for i = 1, bars do list[i] = G.move(G.extrude(G.roundRect(0.19, 1.9, 0.07, 2), 0.1), CF((i - (bars + 1) / 2) * 4.3 / bars, 2.92, 0.22)) end
			return G.join(table.unpack(list))
		end, c(136, 131, 130), "Gloss", { at = nose })
		local name = { color = c(214, 217, 224), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold) }
		local label = s:check("label", "ROLLS-CHOICE 0/1", "ROLLS-CHOICE 1/1")
		s:text(nose * CF(0, 1.62, 0.13), 4.3, 0.46, label, name)
		s:text(tail * CF(0, 2.98, 0.08), 4.4, 0.5, label, name)
		local light = s:limb("Lights", nil, "glow 0.6 6 up 0.5")
		light:mesh("rolls2.strips", function() -- a line of light along the lower edge of the strip and up its outer end
			local pts = {}
			for _, q in { { 0.15, 0.84 }, { 0.09, 0.45 }, { 0.1, 0.2 }, { 0.3, 0.16 }, { 0.65, 0.16 }, { 0.89, 0.18 }, { 0.955, 0.38 }, { 0.975, 0.84 } } do table.insert(pts, strip2(q[1], q[2]) - FRONT * 0.06) end
			return G.both(G.tube(smooth(pts, 3), 0.064, { n = 6 }))
		end, c(232, 226, 240), "Neon")
		s:mesh("rolls2.covers", function() -- clear glass over the lights
			return G.both(G.join(bare(G.skin(strip2, { nu = 9, nv = 2, out = -0.02, deep = 0.02, mid = V(-9, 3, 2) })), G.move(G.lathe({ { 0.37, 0.03 }, { 0.29, 0.09 }, { 0.16, 0.13 }, { 0, 0.14 } }, { n = 20 }), eye * rx(90))))
		end, c(206, 206, 226), "Glossy", { t = 0.84 })

		------------------------------ windshield: leans far back, dark frame, small corner windows, silver posts. A drop of glass on the hood
		local function glass(p, t)
			local k = 2 * t - 1
			local z = k * 3.8
			local a, b = V(base(z), body.top(base(z), abs(z)).Y - 0.03, z), V(-2.15 + 0.5 * k * k, 7.5 - 0.22 * k * k, k * 2.95)
			return a:Lerp(b, p) + V(-0.16, 0.12, 0) * sin(math.pi * p)
		end
		local inner = V(1.5, 4.5, 0)
		local PA, PB, PC = glass(0.02, 1), V(-2.55, 5.66, 4.12), glass(0.97, 1)
		s:mesh("rolls2.glass", function()
			return G.join(G.skin(glass, { nu = 6, nv = 14, out = 0.02, deep = 0.02, mid = inner }), G.both(G.skin(function(p, t) return PA:Lerp(PB, p):Lerp(PC, t) end, { nu = 3, nv = 4, out = 0.02, deep = 0.02, mid = inner })))
		end, c(178, 166, 212), "Glossy", { t = 0.62 })
		local stand = body.top(-12.75, 0)
		s:mesh("rolls2.drop", function() return G.lathe({ { 0, 0 }, { 0.17, 0.05 }, { 0.26, 0.18 }, { 0.27, 0.32 }, { 0.2, 0.52 }, { 0.09, 0.78 }, { 0, 1.1 } }, { n = 14 }) end, c(206, 184, 240), "Glossy", { at = CF(-12.75, stand.Y + 0.12, 0), t = 0.35 })

		------------------------------ cabin: dashboard, four seats, steering wheel, wood
		s:mesh("rolls2.cabin" .. dye, function()
			local list = {}
			local function put(m, col) table.insert(list, { G.move(m, FAR), col }) end
			local floorRing = {}
			for i, p in room do floorRing[i] = V(p.X, FLOOR, p.Z) end
			table.insert(list, { shaded(G.move(pit({ room, floorRing }, UP, true), FAR)), PLUM }) -- the walls look inwards
			put(pit({ floorRing }, UP), PLUM:Lerp(BLACK, 0.45)) -- carpet
			local rows = {}
			for i = 0, 16 do -- dashboard: soft top from the windshield to a round edge, then down to the floor
				local z = lerp(-3.84, 3.84, i / 16)
				local b = base(z) + 0.08
				local h = body.top(C0, abs(z)).Y
				rows[i + 1] = { V(b, body.top(b, abs(z)).Y - 0.02, z), V(lerp(b, C0, 0.55), h + 0.08, z), V(C0 + 0.2, h + 0.12, z), V(C0 + 0.46, h + 0.04, z), V(C0 + 0.56, h - 0.14, z), V(C0 + 0.5, h - 0.34, z), V(C0 + 0.42, 4.65, z), V(C0 + 0.16, 4.15, z), V(C0 - 0.3, 3.6, z), V(C0 - 0.5, 2.5, z), V(b + 0.2, 2.5, z) }
			end
			put(G.loft(rows), PLUM)
			local face = CF(C0 + (s.rec and 0.55 or 0.47), 4.95, 0) * rz(-7) -- wooden band with three dials. The dashboard of the small copy for the shelf is coarser and would swallow it
			put(G.move(G.cube(0.08, 0.52, 7.2), face), wood(-0.1))
			put(G.move(G.join(G.move(G.cube(0.18, 0.035, 7.2), CF(0, 0.26, 0)), G.move(G.cube(0.18, 0.035, 7.2), CF(0, -0.26, 0))), face), c(168, 171, 180))
			for _, q in { { 1.5, 0.24, 40 }, { 2.4, 0.24, -30 }, { 0, 0.2, 80 } } do
				local at = face * CF(0.05, 0, q[1]) * rz(-90)
				put(G.move(G.lathe({ { q[2] - 0.05, 0 }, { q[2], 0 }, { q[2], 0.07 }, { q[2] - 0.05, 0.07 } }, { n = 16, closed = true }), at), c(166, 162, 162))
				put(G.move(G.lathe({ { q[2] - 0.05, 0.03 }, { 0, 0.03 } }, { n = 16 }), at), c(232, 228, 240))
				put(G.move(G.cube(0.03, 0.02, q[2] * 0.75), at * ry(q[3]) * CF(0, 0.05, q[2] * 0.3)), c(60, 40, 110))
			end
			local steer = CF(C0 + 1.3, 5.08, 1.95) * rz(-62) * ry(90)
			put(G.move(G.lathe(G.circle(0.075, 6, 0.78, 0), { n = 24, closed = true }), steer), c(52, 44, 66))
			put(G.move(G.join(G.cube(1.5, 0.05, 0.16), G.move(G.cube(0.16, 0.05, 0.75), CF(0, 0, 0.38)), G.move(G.lathe({ { 0.1, -0.85 }, { 0.12, -0.06 }, { 0.22, -0.05 }, { 0.22, 0.08 }, { 0, 0.1 } }, { n = 12 }), CF())), steer), c(144, 140, 142))
			-- seats: cushion, leaning back with a light seam round it, head rest
			local function pad(sx, sy, sz, n, cf) return G.move(G.scale(G.super(4, 4, { n = n }), sx, sy, sz), cf) end
			local seam = {}
			for i = 1, 24 do local a = rad(15 * i); local x, y = cos(a), sin(a); seam[i] = V(0, 1.44 * math.sign(y) * abs(y) ^ 0.5, 1.05 * math.sign(x) * abs(x) ^ 0.5) end
			for _, q in { { -0.35, 2.62, PLUM:Lerp(PURE, 0.07) }, { 2.05, 2.78, VIOLET } } do for _, z in { -1.95, 1.95 } do
				local at = CF(q[1], q[2], z)
				local back = at * CF(1.18, 1.75, 0) * rz(-13)
				put(G.join(pad(2.15, 0.85, 2.1, 7, at * CF(0, 0.42, 0)), pad(0.8, 2.9, 2.1, 8, back), pad(0.5, 0.86, 1.36, 7, at * CF(1.62, 3.5, 0) * rz(-10))), q[3])
				put(G.move(G.tube(seam, 0.05, { n = 4, closed = true }), back), c(196, 182, 222))
				for _, k in { -0.42, 0.42 } do put(G.move(G.cube(0.05, 2.1, 0.05), back * CF(-0.395, -0.05, k)), c(196, 182, 222)) end
			end end
			-- wood between the seats and on the doors, arm rests
			put(G.move(G.extrude(G.roundRect(4.6, 0.9, 0.2, 3), 1.32, { up = true, bevel = 0.06 }), CF(0.4, FLOOR, 0)), wood(-0.15))
			for _, x in { -0.9, -0.2 } do put(G.move(G.lathe({ { 0.2, 0 }, { 0.27, 0 }, { 0.27, 0.05 }, { 0.2, 0.05 } }, { n = 14, closed = true }), CF(x, FLOOR + 1.31, 0)), c(166, 162, 162)) end
			put(G.both(G.move(G.cube(5, 0.34, 0.08), CF(0.75, 5.05, HALF - 0.03))), wood(-0.1))
			put(G.both(G.move(G.extrude(G.roundRect(2.4, 0.3, 0.12, 3), 0.36, { bevel = 0.06 }), CF(0.3, 4.3, HALF - 0.12))), VIOLET)
			put(G.both(G.move(G.cube(0.7, 0.08, 0.1), CF(-0.7, 4.72, HALF - 0.05))), c(166, 162, 162))
			put(G.move(G.scale(G.super(5, 4, { n = 10 }), 0.72, 0.6, 7.7), CF(C1 + 0.12, 5.72, 0)), VIOLET) -- soft edge behind the seats
			return G.tint(list)
		end, ALL, "Smooth", { at = FAR:Inverse() })

		------------------------------ trunk: dark tub, trays with the silver, two wooden panels
		local tray = CF(6.9, top(6.9) - DEEP + 0.24, 0) * rz(-5)
		local function low2(x, z) return CF(x, top(x) - DEEP + 0.14, z) * rz(-9.5) end
		s:mesh("rolls2.trunk", function()
			local list = {}
			local function put(m, col) table.insert(list, { G.move(m, FAR), col }) end
			local ground = {}
			for i, p in trunk do ground[i] = V(p.X, top(p.X) - DEEP + 0.06, p.Z * 0.985) end
			table.insert(list, { shaded(G.move(pit({ trunk, ground }, UP, true), FAR)), INK })
			put(bare(G.skin(function(p, t) local x = lerp(D0 + 0.12, D1 - 0.28, p); return V(x, top(x) - DEEP + 0.06, (2 * t - 1) * (deckHalf(x) - 0.14)) end, { nu = 8, nv = 2, out = 0, deep = 0.05, mid = V(9, -20, 0) })), INK)
			for _, z in { -1.62, 1.62 } do put(G.move(G.cube(3.6, 0.08, 2.5), low2(10.9, z)), wood(z > 0 and 0.2 or -0.1)) end -- two wooden panels
			put(G.move(G.lathe({ { 0.45, 0 }, { 0.62, 0.03 }, { 0.95, 0.16 }, { 0.98, 0.2 }, { 0.6, 0.1 }, { 0, 0.08 } }, { n = 26 }), tray * CF(0.62, 0.02, 1.9)), c(232, 230, 236)) -- plate
			for _, z in { -1.9, 1.9 } do put(G.move(G.extrude(G.roundRect(3.24, 2.64, 0.2, 3), 0.06, { up = true }), tray * CF(0, -0.03, z)), z > 0 and c(52, 40, 80) or c(44, 34, 68)) end
			put(G.move(G.lathe({ { 0.3, -1.1 }, { 0.32, -1 }, { 0.32, 0.1 }, { 0.14, 0.6 }, { 0.12, 1 }, { 0.16, 1.05 }, { 0.16, 1.2 }, { 0, 1.2 } }, { n = 14 }), tray * CF(0.2, 0.36, -2.6) * rz(90)), c(70, 46, 112)) -- bottle
			put(G.move(G.lathe({ { 0.31, -0.78 }, { 0.36, -0.78 }, { 0.36, -0.2 }, { 0.31, -0.2 } }, { n = 14, closed = true }), tray * CF(0.2, 0.36, -2.6) * rz(90)), c(222, 212, 194))
			return G.tint(list)
		end, ALL, "Smooth", { at = FAR:Inverse() })

		------------------------------ everything of polished metal in one piece
		s:mesh("rolls2.metal", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col or SILVER }) end
			put(G.move(G.frame(G.roundRect(4.62, 2.14, 0.1, 2), G.roundRect(4.36, 1.9, 0.05, 2), 0.18, { bevel = 0.04 }), nose * CF(0, 2.92, 0.2)))
			put(band(4, -4.62, 4.62, 0.06, 0.02, 34))
			do -- silver lip: along the front, softly round the block, on along the side to the wheel
				local half = {}
				for i = 0, 15 do local z = lerp(0, 4.34, i / 15); half[i + 1] = V(body.front(z, 0.64).X - 0.08 - 0.14 * clamp(3.05 - z, 0, 1), 0.64, z + 0.03) end
				for _, q in { { -13.12, 0.06 }, { -12.95, 0.06 }, { -12.7, 0.05 }, { -12.4, 0.02 }, { -12.1, -0.1 } } do local p = body.side(q[1], 0.64); table.insert(half, V(q[1], 0.64, p.Z + q[2])) end -- the end dives under the body
				local floor2 = {} -- a flat bottom between lip and body, or one could look through there from above
				for i = 0, 15 do local z, p = lerp(0, 4.34, i / 15), half[i + 1]; local x = body.front(z, 0.64).X + 0.2; floor2[i + 1] = { p + V(0, 0.07, 0), p - V(0, 0.1, 0), V(x, 0.54, z * 0.97), V(x, 0.71, z * 0.97) } end
				put(G.both(G.loft(floor2)), c(132, 128, 128))
				local pts, r, n = {}, {}, #half
				for i = n, 2, -1 do table.insert(pts, V(half[i].X, half[i].Y, -half[i].Z)) end
				for i = 1, n do table.insert(pts, half[i]) end
				for i = 1, #pts do r[i] = lerp(0.03, 0.13, clamp(min(i - 1, #pts - i) / 8, 0, 1)) end
				put(G.tube(pts, r, { n = 6 }), c(132, 128, 128))
			end
			for i = 1, 3 do put(band(0.74 + i * 0.13, -4.24, 4.24, 0.028, -0.07, 26), c(96, 94, 108)) end -- low air intake
			put(G.both(G.tube(slit, 0.035, { n = 5, closed = true })), c(40, 35, 44))
			put(G.both(G.move(G.lathe({ { 0.36, -0.12 }, { 0.48, -0.1 }, { 0.48, 0.04 }, { 0.43, 0.1 }, { 0.37, 0.05 } }, { n = 24, closed = true }), eye * rx(90))))
			put(G.both(G.move(G.lathe({ { 0.21, -0.14 }, { 0.255, -0.14 }, { 0.255, -0.05 }, { 0.21, -0.05 } }, { n = 18, closed = true }), eye * rx(90))))
			-- ring with a zero on the hood, foot of the drop
			local sign = plane(body.top(-13.72, 0), V(-1, 0.85, 0), V(0.85, 1, 0)) * CF(0, 0, 0.06)
			put(G.move(G.join(G.frame(G.circle(0.3, 20), G.circle(0.23, 20), 0.1), G.frame(oval(0.1, 0.16, 14), oval(0.05, 0.11, 14), 0.1)), sign), c(166, 162, 162))
			put(G.move(G.lathe({ { 0.34, -0.05 }, { 0.34, 0.06 }, { 0.2, 0.14 }, { 0, 0.14 } }, { n = 18 }), CF(stand)))
			-- posts beside the windshield
			local d = (PC - PB).Unit
			local function ring(p, w, h) local a = (V(1, 0, 0) - d * d.X).Unit; local e = d:Cross(a); return { p + a * w + e * h, p + a * w - e * h, p - a * w - e * h, p - a * w + e * h } end
			put(G.both(G.loft({ ring(PB - d * 0.2, 0.26, 0.12), ring(PB:Lerp(PC, 0.5), 0.19, 0.11), ring(PC, 0.12, 0.1) })), c(156, 152, 152))
			-- line round the cabin, line between the halves of the deck, edge of the tail
			local line = {}
			for _, p in room do if p.X > C0 + 0.45 then table.insert(line, p + V(0, 0.03, 0)) end end
			put(G.tube(line, 0.07, { n = 6 }))
			local spine = {}
			for i = 0, 8 do local x = lerp(D0 - 0.05, D1 + 0.1, i / 8); spine[i + 1] = V(x, top(x) + 0.05, 0) end
			put(G.tube(spine, 0.09, { n = 6 }))
			local lip, thick = {}, {}
			for i = -16, 16 do local k = i / 16; local z = 3.62 * sin(k * math.pi / 2); local p = body.back(abs(z), 4.2 + 0.03 * k * k); lip[i + 17] = V(p.X + 0.08, p.Y + 0.06 + 0.07 * max(0, 1 - abs(k) * 9), z * 1.015); thick[i + 17] = 0.14 * clamp((16 - abs(i)) / 5, 0.2, 1) end
			put(G.tube(lip, thick, { n = 7, flat = 0.75 }), c(134, 130, 130))
			local edge = {}
			for i = 0, 30 do edge[i + 1] = rail(i / 30, 0.54, 2.28) end
			put(G.tube(edge, 0.075, { n = 6 }))
			-- handles, badges with the zero, glass of the mirrors
			put(G.both(G.move(G.extrude(G.roundRect(2.4, 0.2, 0.09, 3), 0.2, { bevel = 0.04 }), onSide(body, -1.75, 4.72) * CF(0, 0, 0.06))), c(156, 152, 152))
			put(G.both(G.move(G.join(G.extrude(G.roundRect(0.36, 0.86, 0.06, 2), 0.14), G.move(G.frame(oval(0.12, 0.17, 12), oval(0.07, 0.12, 12), 0.1), CF(0, -0.12, 0.08))), onSide(body, -5.1, 3.3) * CF(0, 0, 0.03))), c(144, 140, 140))
			put(G.both(G.move(G.extrude(G.roundRect(1.02, 0.52, 0.2, 4), 0.06), CF(-1.9, 6.2, 5.06) * ry(90))), c(120, 130, 150))
			-- trunk: frames of the trays and panels, forks and knives, two cups
			for _, z in { -1.9, 1.9 } do put(G.move(G.frame(G.roundRect(3.5, 2.9, 0.3, 3), G.roundRect(3.2, 2.6, 0.2, 3), 0.2), tray * CF(0, 0, z) * rx(-90)), c(152, 148, 148)) end
			for _, z in { -1.62, 1.62 } do put(G.move(G.frame(G.roundRect(3.76, 2.66, 0.2, 3), G.roundRect(3.54, 2.44, 0.12, 3), 0.24), low2(10.9, z) * CF(0, 0.01, 0) * rx(-90)), c(152, 148, 148)) end
			for i = 0, 4 do put(G.move(G.join(G.cube(0.08, 0.06, 1.5), G.move(G.cube(0.17, 0.06, 0.44), CF(0, 0, 0.74))), tray * CF(-1.4 + i * 0.225, 0.06, 1.85)), c(160, 156, 156)) end
			for i = 0, 1 do put(G.move(G.lathe({ { 0.26, 0 }, { 0.26, 0.05 }, { 0.05, 0.1 }, { 0.05, 0.28 }, { 0.28, 0.36 }, { 0.33, 0.64 }, { 0.27, 0.62 }, { 0, 0.42 } }, { n = 14 }), tray * CF(-0.9 + i * 1.0, 0, -1.2)), c(166, 162, 162)) end
			return G.tint(list)
		end, ALL, "Gloss")

		------------------------------ everything smooth in one piece
		s:mesh("rolls2.trim" .. tag, function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			put(G.move(G.cube(4.4, 1.94, 0.1), nose * CF(0, 2.92, 0.16)), c(12, 11, 16)) -- behind the bars
			put(G.move(G.cube(4.7, 0.6, 0.1), nose * CF(0, 0.98, 0.02)), c(12, 11, 16))
			put(shaded(twice(pit(sunk(slit, FRONT, { { 1, 0 }, { 0.97, 0.22 } }), FRONT))), c(26, 23, 36))
			put(shaded(twice(pit(sunk(vent, FRONT, { { 1, 0 }, { 0.95, 0.4 } }), FRONT))), c(14, 13, 18))
			local bowl = {}
			for j, q in { { 0.4, 0.02 }, { 0.37, -0.03 }, { 0.31, -0.14 }, { 0.24, -0.18 } } do bowl[j] = {}; for i = 1, 20 do local a = rad(18 * i); bowl[j][i] = eye * V(cos(a) * q[1], sin(a) * q[1], q[2]) end end
			put(shaded(twice(pit(bowl, FRONT))), c(46, 44, 60))
			put(G.both(G.move(G.lathe({ { 0.21, -0.18 }, { 0.21, -0.1 }, { 0.16, -0.01 }, { 0.08, 0.04 }, { 0, 0.05 } }, { n = 16 }), eye * rx(90))), c(196, 198, 212)) -- lens
			for _, k in { 0.32, 0.6 } do put(bare(G.both(G.skin(function(p, t) return strip2(k + p * 0.17, 0.42 + t * 0.4) - FRONT * 0.12 end, { nu = 2, nv = 2, out = 0, deep = 0.1, mid = V(-9, 3, 0) }))), c(92, 88, 116)) end
			put(lips(body, arches, 0.07), LIP)
			local pts, r = {}, {} -- frame of the windshield
			for i = 0, 6 do table.insert(pts, glass(i / 6, 0)); table.insert(r, 0.13) end
			for i = 1, 13 do table.insert(pts, glass(1, i / 14)); table.insert(r, 0.15) end
			for i = 0, 6 do table.insert(pts, glass(1 - i / 6, 1)); table.insert(r, 0.13) end
			put(G.tube(pts, r, { n = 7 }), BLACK)
			local foot = {}
			for i = 0, 14 do local z = lerp(-3.8, 3.8, i / 14); foot[i + 1] = body.top(base(z), z) + V(0, 0.02, 0) end
			put(G.tube(foot, 0.12, { n = 6 }), BLACK)
			-- dark band above the ground, edges of the doors, mirrors
			put(pair(body, function(p, t) return body.side(lerp(-7.25, 4.0, p), lerp(0.74, 1.42, t)) end, { nu = 10, nv = 3, out = 0.09 }), c(92, 80, 86))
			local a, b = {}, {}
			for _, q in { { -2.42, 5.5 }, { -2.55, 4.4 }, { -2.9, 3 }, { -3.2, 1.9 }, { -3.25, 1.5 } } do table.insert(a, V(q[1], q[2], 0)) end
			for _, q in { { 3.42, 5.5 }, { 3.46, 4.2 }, { 3.34, 2.8 }, { 3.2, 1.5 } } do table.insert(b, V(q[1], q[2], 0)) end
			for _, t in { smooth(a, 3), smooth(b, 3) } do for i, p in t do t[i] = body.side(p.X, p.Y) end; put(G.both(G.tube(t, 0.045, { n = 5 })), SHADE) end
			put(G.both(G.join(G.move(G.scale(G.super(4, 3, { n = 9 }), 1, 0.74, 1.3), CF(-2.4, 6.2, 5.06)), G.tube({ V(-2.25, 5.4, 4.5), V(-2.3, 5.75, 4.72), V(-2.4, 6.05, 5) }, { 0.26, 0.2, 0.2 }, { n = 7 }))), shimmer and c(206, 196, 226) or c(214, 213, 211))
			-- wooden step on the bumper, tail lamps, two red strips below
			put(bare(G.skin(function(p, t) return rail(p, lerp(-0.35, 0.5, t), lerp(2.44, 2.24, t)) end, { nu = 30, nv = 3, out = 0.05, deep = 0.12, mid = V(9, 0, 0) })), wood(-0.15))
			put(pair(body, function(p, t) return body.back(lerp(1.26 + 0.06 * (1 - t), 3.4 - 0.1 * (1 - t), p), lerp(3.6, 4.14, t)) end, { nu = 12, nv = 3, out = 0.1 }), c(70, 12, 20))
			for _, q in { { 0.34, 0.43 }, { 0.57, 0.66 } } do local t = {}; for i = 0, 6 do t[i + 1] = rail(lerp(q[1], q[2], i / 6), 0.52, 1.5) end; put(G.tube(t, 0.075, { n = 6 }), c(170, 24, 30)) end
			return G.tint(list)
		end, ALL, "Smooth")
		light:mesh("rolls2.taillines", function() -- a red line round each tail lamp
			local pts = {}
			for _, q in { { 1.4, 4.0 }, { 1.44, 3.75 }, { 1.7, 3.7 }, { 2.3, 3.69 }, { 2.85, 3.71 }, { 3.18, 3.78 }, { 3.32, 4.0 } } do local p = body.back(q[1], q[2]); table.insert(pts, V(p.X + 0.12, p.Y, p.Z + 0.02)) end
			return G.both(G.tube(smooth(pts, 3), 0.055, { n = 5 }))
		end, c(255, 66, 44), "Neon")
		light:mesh("rolls2.trunklight", function() return G.cube(0.1, 0.1, 6.2) end, c(176, 120, 255), "Neon", { at = CF(D0 + 0.2, top(D0) - 0.42, 0) })

		------------------------------ deck: two halves of dark wood with light lines. They open like wings, hinged in the middle
		local h0, h1 = V(D0, top(D0) + 0.02, 0), V(D1, top(D1) + 0.02, 0)
		local ax = (h1 - h0).Unit
		local hinge = CFrame.fromMatrix(h0, ax, V(0, 0, 1):Cross(ax), V(0, 0, 1))
		local home = hinge:Inverse()
		local EDGE, INLAY, ROWS = s.rec and 0.05 or 0.034, s.rec and 0.056 or 0.026, s.rec and 6 or 10 -- the small copy for the shelf gets wider lines
		local PLANK = (1 - 2 * EDGE - 4 * INLAY) / 5
		local cuts = { 0, EDGE }
		for i = 1, 4 do local t = EDGE + i * PLANK + (i - 1) * INLAY; table.insert(cuts, t); table.insert(cuts, t + INLAY) end
		table.insert(cuts, 1 - EDGE); table.insert(cuts, 1)
		local TONES = { -0.2, 0.25, -0.4, 0.1, -0.3 } -- every plank has its own brown
		local function deckWide(x) -- straight from one row of points to the next, like the sheet itself
			local q = clamp((x - D0) / (D1 - D0), 0, 1) * ROWS
			local i = min(floor(q), ROWS - 1)
			return lerp(deckHalf(lerp(D0, D1, i / ROWS)), deckHalf(lerp(D0, D1, (i + 1) / ROWS)), q - i) - 0.13
		end
		for _, z in { 1, -1 } do
			local k = z > 0 and "L" or "R"
			local lid = s:limb("Deck" .. k, hinge, "turn x " .. -34 * z .. " 8 hold")
			local function at(p, t) local x = lerp(D0, D1, p); return body.top(x, z * lerp(0.1, deckHalf(x) - 0.03, t)) end
			lid:mesh("rolls2.deck" .. k, function() -- one sheet: five planks with light inlays between them, they come together at the tail
				return G.tint({ { G.move(G.skin(function(p, t) local q = min(floor(t * 11 + 1e-6), 10); return at(p, lerp(cuts[q + 1], cuts[q + 2], t * 11 - q)) end, { nu = ROWS, nv = 11, out = s.rec and 0.12 or 0.07, deep = s.rec and 0.17 or 0.12, mid = body.mid }), home), function(p)
					local m = hinge * p
					local t = (abs(m.Z) - 0.1) / deckWide(m.X)
					for i = 1, 5 do if t > cuts[2 * i] and t < cuts[2 * i + 1] then return wood(TONES[i]) end end
					return LINE
				end, 30 } })
			end, ALL, "Smooth")
			lid:mesh("rolls2.inside" .. k, function() -- black and glossy inside, with a silver line
				local frame = rim(function(p, t) return at(lerp(0.09, 0.91, p), lerp(0.12, 0.86, t)) + V(0, s.rec and -0.3 or -0.2, 0) end, 0.08, 0.14, 8, 3)
				return G.tint({ { G.move(G.skin(function(p, t) return at(lerp(0.03, 0.97, p), lerp(0.04, 0.95, t)) + V(0, s.rec and -0.25 or -0.15, 0) end, { nu = 7, nv = 3, out = 0.02, deep = 0.03, mid = V(9, 20, 0) }), home), INK }, { G.move(G.tube(frame, 0.035, { n = 4, closed = true }), home), c(144, 140, 140) } })
			end, ALL, "Gloss")
		end

		------------------------------ wheels: big, with a white ring and a dark disc with 14 slots. The caps with the zero always stay upright
		local caps = {}
		local function wheel(id, x, z, w)
			local out = z > 0 and 1 or -1
			local at = CF(x, R, z) * (out < 0 and ry(180) or CF())
			local k = s:limb(id, at, "spin z " .. out * 9)
			k:mesh("rolls2.tire", function() return G.lathe(TIRE, { n = 32, closed = true }) end, RUBBER, "Smooth", { at = CF(0, 0, -w / 2) * rx(90), size = V(R, w, R) })
			k:mesh(s.rec and "rolls2.wheelsign" or "rolls2.wheel", function()
				local function lies(m, y) return G.move(m, CF(0, 0, y) * rx(90)) end
				if s.rec then -- small on the shelf: fewer and bigger pieces. "sign" in the name = Bake.luau keeps the outline
					return G.tint({
						{ lies(G.lathe({ { 0.8, -0.1 }, { 0.8, 0 }, { 0, 0 } }, { n = 20 }), 0), NIGHT }, { lies(G.lathe({ { 0.78, -0.05 }, { 0.875, -0.05 }, { 0.875, 0.07 }, { 0.78, 0.07 } }, { n = 20, closed = true }), 0), c(232, 228, 222) },
						{ G.spin(G.extrude({ { -0.03, 0.29 }, { 0.03, 0.29 }, { 0.095, 0.72 }, { -0.095, 0.72 } }, 0.06), 14, "z"), c(132, 124, 172) }, { G.spin(G.extrude({ { -0.01, 0.36 }, { 0.01, 0.36 }, { 0.055, 0.65 }, { -0.055, 0.65 } }, 0.11), 14, "z"), c(10, 9, 13) },
					})
				end
				local slots = G.frame({ { -0.022, 0.275 }, { 0.022, 0.275 }, { 0.05, 0.34 }, { 0.094, 0.68 }, { 0.078, 0.735 }, { -0.078, 0.735 }, { -0.094, 0.68 }, { -0.05, 0.34 } }, { { -0.01, 0.31 }, { 0.01, 0.31 }, { 0.029, 0.355 }, { 0.066, 0.63 }, { 0.054, 0.665 }, { -0.054, 0.665 }, { -0.066, 0.63 }, { -0.029, 0.355 } }, 0.07)
				local holes = G.extrude({ { -0.015, 0.3 }, { 0.015, 0.3 }, { 0.035, 0.35 }, { 0.073, 0.64 }, { 0.06, 0.68 }, { -0.06, 0.68 }, { -0.073, 0.64 }, { -0.035, 0.35 } }, 0.03)
				return G.tint({
					{ lies(G.lathe({ { 0.8, -0.1 }, { 0.8, -0.02 }, { 0.77, 0 }, { 0, 0 } }, { n = 30 }), 0), NIGHT },
					{ lies(G.lathe({ { 0.77, -0.04 }, { 0.87, -0.04 }, { 0.87, 0.03 }, { 0.852, 0.054 }, { 0.8, 0.054 }, { 0.79, 0.04 } }, { n = 32, closed = true }), 0), c(232, 228, 222) },
					{ G.spin(slots, 14, "z"), c(132, 124, 172) }, { G.spin(holes, 14, "z"), c(10, 9, 13) },
				})
			end, ALL, "Gloss", { size = V(R, R, R), at = CF(0, 0, w / 2 - 0.09) })
			table.insert(caps, { at * CF(0, 0, w / 2 - 0.05), out })
		end
		wheel("FrontLeft", FX, 4.12, 1.42)
		wheel("FrontRight", FX, -4.12, 1.42)
		wheel("RearLeft", RX, 4.02, 1.46)
		wheel("RearRight", RX, -4.02, 1.46)
		s:mesh(s.rec and "rolls2.capsigns" or "rolls2.caps", function() -- "sign" for the small copy as with the wheels
			local list = {}
			for _, q in caps do
				table.insert(list, { G.move(G.lathe({ { 0.5, -0.1 }, { 0.5, 0.02 }, { 0.44, 0.08 }, { 0.36, 0.1 }, { 0, 0.12 } }, { n = 24 }), q[1] * rx(90)), c(44, 38, 56) })
				table.insert(list, { G.move(G.lathe({ { 0.36, 0.05 }, { 0.44, 0.05 }, { 0.44, 0.1 }, { 0.41, 0.14 }, { 0.36, 0.12 } }, { n = 24, closed = true }), q[1] * rx(90)), c(150, 146, 148) })
				table.insert(list, { G.move(G.frame(oval(0.21, 0.27, 16), oval(0.12, 0.18, 16), 0.08), q[1] * CF(0, 0, 0.14)), c(236, 236, 244) })
			end
			return G.tint(list)
		end, ALL, "Glossy")
	end)
end
