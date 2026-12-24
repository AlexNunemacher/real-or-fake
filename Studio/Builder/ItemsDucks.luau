--[[ REAL OR FAKE - the bath ducks. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	A duck looks at the viewer (+Z), its tail is at -Z, it sits on y = 0.
	Ducks are soft and round, so they are not lofted but modelled as SOFT BODIES: a function f(x, y, z) that says how far a point is from the skin
	(below 0 = inside). Two bodies melt together with melt(), skin() makes the mesh, plate(), ribbon() and letters() lay things on the skin. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad, pi, floor, ceil = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.pi, math.floor, math.ceil
	local function lerp(a, b, k) return a + (b - a) * k end
	local Shapes = require(script.Parent.Shapes)

	local function rough() return #G.circle(1, 20) < 20 end -- true while the light copy for the shelf is drawn (Bake.luau): then fewer triangles do
	local made = Items.memory() -- big drawings are made once per run, the kit asks for them several times
	local function once(key, fn) if rough() then key ..= "~" end if made[key] == nil then made[key] = fn() end return made[key] end

	------------------------------------------------------------------------------------------------ soft bodies
	-- a body from rungs, like a ladder along the outline of a side photo. rung = { bottom y, bottom z, top y, top z, half width, place of the widest point 0..1 }
	-- tip0, tip1 = the ladder ends in a round tip there (the rung is one point). up, low = roundness of the upper and lower half: 2 oval, 3 fuller
	local function ladder(rungs, o)
		o = o or {}
		local N, eu, el, R = o.n or 6, o.up or 2, o.low or 2, #rungs
		local function rung(i)
			if i >= 1 and i <= R then return rungs[i] end
			local tip, a, b = i < 1 and o.tip0 or i > R and o.tip1, i < 1 and rungs[1] or rungs[R], i < 1 and rungs[2] or rungs[R - 1]
			if tip then return { b[3], b[4], b[1], b[2], -b[5], 1 - b[6] } end -- goes on behind the tip, upside down: that makes it round
			local t = {}
			for k = 1, 6 do t[k] = 2 * a[k] - b[k] end
			return t
		end
		local cy, cz, fy, fz, dy, dz, up, dn, wi = {}, {}, {}, {}, {}, {}, {}, {}, {}
		local M = 0
		for i = 1, R - 1 do
			local a, b, d, e = rung(i - 1), rung(i), rung(i + 1), rung(i + 2)
			for j = 0, i == R - 1 and N or N - 1 do
				local t, q = j / N, {}
				if i == 1 and j == 0 and o.tip0 then t = 0.04 end
				if i == R - 1 and j == N and o.tip1 then t = 0.96 end
				for k = 1, 6 do q[k] = 0.5 * (2 * b[k] + (d[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * d[k] - e[k]) * t * t + (3 * b[k] - a[k] - 3 * d[k] + e[k]) * t * t * t) end
				local ey, ez = q[3] - q[1], q[4] - q[2]
				local l = max(sqrt(ey * ey + ez * ez), 1e-4)
				M += 1
				cy[M], cz[M], dy[M], dz[M] = q[1] + ey * q[6], q[2] + ez * q[6], ey / l, ez / l
				up[M], dn[M], wi[M] = max(l * (1 - q[6]), 0.02) ^ 2, max(l * q[6], 0.02) ^ 2, max(q[5], 0.02) ^ 2 -- squares: they run straight into a round tip
			end
		end
		local gu, gd, gw, way = {}, {}, {}, 0 -- how steep the skin runs, to get a true distance. way = in which direction the ladder goes
		for i = 2, M do way += (cz[i] - cz[i - 1]) * dy[i] - (cy[i] - cy[i - 1]) * dz[i] end
		way = way < 0 and -1 or 1
		for i = 1, M do
			local a, b = max(i - 1, 1), min(i + 1, M)
			fy[i], fz[i] = -dz[i] * way, dy[i] * way
			local s = 2 * max((cy[b] - cy[a]) * fy[i] + (cz[b] - cz[a]) * fz[i], 1e-3)
			gu[i], gd[i], gw[i] = (up[b] - up[a]) / s, (dn[b] - dn[a]) / s, (wi[b] - wi[a]) / s
		end
		return function(x, y, z)
			x = abs(x)
			local i, t, axial = 1, 0, 0
			local a = (y - cy[1]) * fy[1] + (z - cz[1]) * fz[1]
			if a <= 0 then axial = -a else
				local b = (y - cy[M]) * fy[M] + (z - cz[M]) * fz[M]
				if b >= 0 then i, t, axial = M - 1, 1, b else
					local lo, hi = 1, M
					while hi - lo > 1 do
						local k = (lo + hi) // 2
						local s = (y - cy[k]) * fy[k] + (z - cz[k]) * fz[k]
						if s >= 0 then lo, a = k, s else hi, b = k, s end
					end
					i, t = lo, a / (a - b)
				end
			end
			local j = i + 1
			local oy, oz = y - (cy[i] + (cy[j] - cy[i]) * t), z - (cz[i] + (cz[j] - cz[i]) * t)
			local n = oy * (dy[i] + (dy[j] - dy[i]) * t) + oz * (dz[i] + (dz[j] - dz[i]) * t)
			local w, r, g, e = wi[i] + (wi[j] - wi[i]) * t, 0, 0, eu
			if n >= 0 then r, g = up[i] + (up[j] - up[i]) * t, gu[i] + (gu[j] - gu[i]) * t else n = -n; e, r, g = el, dn[i] + (dn[j] - dn[i]) * t, gd[i] + (gd[j] - gd[i]) * t end
			local xx, nn = x * x + 1e-9, n * n + 1e-9
			local rr = xx + nn
			local k = e == 2 and xx / w + nn / r or ((xx / w) ^ (e / 2) + (nn / r) ^ (e / 2)) ^ (2 / e)
			local s2, q = rr / k, g + (gw[i] + (gw[j] - gw[i]) * t - g) * xx / rr -- s2 = radius of the body in this direction, squared. q = how fast it grows
			if axial > 0 then
				if t == 0 and o.tip0 then s2 -= 2 * q * axial elseif t == 1 and o.tip1 then s2 += 2 * q * axial else
					local d = max(sqrt(rr) - sqrt(s2), 0)
					return sqrt(d * d + axial * axial)
				end
			end
			return (rr - s2) / sqrt((sqrt(rr) + sqrt(max(s2, 0))) ^ 2 + 4 * q * q)
		end
	end
	local function ellipsoid(px, py, pz, a, b, k) -- middle, half sizes
		return function(x, y, z)
			x, y, z = x - px, y - py, z - pz
			local k0, k1 = sqrt((x / a) ^ 2 + (y / b) ^ 2 + (z / k) ^ 2), sqrt((x / (a * a)) ^ 2 + (y / (b * b)) ^ 2 + (z / (k * k)) ^ 2)
			return k1 < 1e-9 and -min(a, b, k) or k0 * (k0 - 1) / k1
		end
	end
	local function melt(a, b, k) if abs(a - b) >= k then return min(a, b) end local h = (k - abs(a - b)) / k; return min(a, b) - h * h * k / 4 end -- soft union, k = size of the soft crease
	local function cut(a, b, k) return -melt(-a, -b, k or 1e-6) end -- what lies in both, with a soft edge
	local function slope(f, x, y, z) -- direction away from the skin, and its steepness
		local e = 0.02
		local gx, gy, gz = f(x + e, y, z) - f(x - e, y, z), f(x, y + e, z) - f(x, y - e, z), f(x, y, z + e) - f(x, y, z - e)
		local l = sqrt(gx * gx + gy * gy + gz * gz)
		if l < 1e-9 then return 0, 1, 0, 1 end
		return gx / l, gy / l, gz / l, l / (2 * e)
	end
	local function settle(f, x, y, z, n) -- moves a point onto the skin
		for _ = 1, n or 3 do
			local d = f(x, y, z)
			if abs(d) < 1e-4 then break end
			local gx, gy, gz, l = slope(f, x, y, z)
			d = math.clamp(d / max(l, 0.3), -0.5, 0.5)
			x, y, z = x - gx * d, y - gy * d, z - gz * d
		end
		return x, y, z
	end
	-- Studs are laid on from above, from the side or from the front, whatever fits best to the SQUEEZED shape (every mesh is stored as a 1 x 1 x 1 box).
	-- On a flat mesh they come from the wrong side and look torn. Specks that hide inside the item make its box as tall as it is wide: then they sit right
	local function specks(m, list)
		for _, p in list do
			local n = #m.v
			table.insert(m.v, p); table.insert(m.v, p + V(0.02, 0, 0)); table.insert(m.v, p + V(0, 0, 0.02))
			table.insert(m.f, { n + 1, n + 2, n + 3 })
		end
		return m
	end
	-- the mesh of a soft body inside the box lo..hi. cell = size of its squares. o.smooth = how often the points are evened out
	-- o.cuts = { fn, ... }: the body ends where fn(x, y, z) gets above 0, with a crisp edge. o.specks = { points }, see above
	local function skin(body, lo, hi, cell, o)
		o = o or {}
		local cuts = o.cuts or {}
		if rough() then cell *= 1.75 end
		local f = #cuts == 0 and body or function(x, y, z) local d = body(x, y, z); for _, g in cuts do d = max(d, g(x, y, z)) end return d end
		local nx, ny, nz = ceil((hi.X - lo.X) / cell), ceil((hi.Y - lo.Y) / cell), ceil((hi.Z - lo.Z) / cell)
		if lo.X == -hi.X and nx % 2 == 1 then nx += 1 end
		local sx, sy = nx + 1, ny + 1
		local ox, oy, oz = (lo.X + hi.X) / 2 - nx * cell / 2, lo.Y, lo.Z
		local mirror = lo.X == -hi.X
		local val = table.create(sx * sy * (nz + 1), 0)
		for iz = 0, nz do
			local z = oz + iz * cell
			for iy = 0, ny do
				local y, row = oy + iy * cell, iy * sx + iz * sx * sy + 1
				for ix = mirror and nx // 2 or 0, nx do
					local d = f(ox + ix * cell, y, z)
					if d == 0 then d = 1e-6 end
					val[row + ix] = d
					if mirror then val[row + nx - ix] = d end
				end
			end
		end
		local px, py, pz, id = {}, {}, {}, {}
		local step = { 0, 1, sx, sx + 1, sx * sy, sx * sy + 1, sx * sy + sx, sx * sy + sx + 1 }
		local EDGES = { { 1, 2 }, { 3, 4 }, { 5, 6 }, { 7, 8 }, { 1, 3 }, { 2, 4 }, { 5, 7 }, { 6, 8 }, { 1, 5 }, { 2, 6 }, { 3, 7 }, { 4, 8 } }
		local CX, CY, CZ = { 0, 1, 0, 1, 0, 1, 0, 1 }, { 0, 0, 1, 1, 0, 0, 1, 1 }, { 0, 0, 0, 0, 1, 1, 1, 1 }
		for iz = 0, nz - 1 do for iy = 0, ny - 1 do for ix = 0, nx - 1 do
			local base = ix + iy * sx + iz * sx * sy + 1
			local q, inside = {}, 0
			for k = 1, 8 do q[k] = val[base + step[k]]; if q[k] < 0 then inside += 1 end end
			if inside > 0 and inside < 8 then
				local x, y, z, n = 0, 0, 0, 0
				for _, e in EDGES do
					local a, b = q[e[1]], q[e[2]]
					if (a < 0) ~= (b < 0) then
						local t = a / (a - b)
						x += CX[e[1]] + (CX[e[2]] - CX[e[1]]) * t; y += CY[e[1]] + (CY[e[2]] - CY[e[1]]) * t; z += CZ[e[1]] + (CZ[e[2]] - CZ[e[1]]) * t
						n += 1
					end
				end
				table.insert(px, ox + (ix + x / n) * cell); table.insert(py, oy + (iy + y / n) * cell); table.insert(pz, oz + (iz + z / n) * cell)
				id[base] = #px
			end
		end end end
		local quads = {}
		local function quad(a, b, d, e, turn) if a and b and d and e then table.insert(quads, turn and { a, e, d, b } or { a, b, d, e }) end end
		for iz = 0, nz do for iy = 0, ny do for ix = 0, nx do
			local k = ix + iy * sx + iz * sx * sy + 1
			local a = val[k]
			if ix < nx and iy > 0 and iz > 0 and iy < ny and iz < nz then local b = val[k + 1]; if (a < 0) ~= (b < 0) then quad(id[k - sx - sx * sy], id[k - sx * sy], id[k], id[k - sx], a > 0) end end
			if iy < ny and ix > 0 and iz > 0 and ix < nx and iz < nz then local b = val[k + sx]; if (a < 0) ~= (b < 0) then quad(id[k - 1 - sx * sy], id[k - 1], id[k], id[k - sx * sy], a > 0) end end
			if iz < nz and ix > 0 and iy > 0 and ix < nx and iy < ny then local b = val[k + sx * sy]; if (a < 0) ~= (b < 0) then quad(id[k - 1 - sx], id[k - sx], id[k], id[k - 1], a > 0) end end
		end end end
		local on = {} -- points that sit on the edge of a cut: they stay on it
		for i = 1, #px do
			for _, g in cuts do if abs(g(px[i], py[i], pz[i])) < cell * 0.62 and abs(body(px[i], py[i], pz[i])) < cell * 0.62 then on[i] = g end end
		end
		local function back(i, x, y, z)
			local g = on[i]
			if not g then return settle(f, x, y, z, 2) end
			for _ = 1, 4 do x, y, z = settle(body, x, y, z, 1); x, y, z = settle(g, x, y, z, 1) end
			return x, y, z
		end
		for i = 1, #px do px[i], py[i], pz[i] = back(i, px[i], py[i], pz[i]) end
		for _ = 1, o.smooth or 2 do -- every point into the middle of its neighbours, then back onto the skin
			local ax, ay, az, n = table.create(#px, 0), table.create(#px, 0), table.create(#px, 0), table.create(#px, 0)
			for _, q in quads do for k = 1, 4 do
				local a, b = q[k], q[k % 4 + 1]
				if on[a] == nil or on[b] then ax[a] += px[b]; ay[a] += py[b]; az[a] += pz[b]; n[a] += 1 end
				if on[b] == nil or on[a] then ax[b] += px[a]; ay[b] += py[a]; az[b] += pz[a]; n[b] += 1 end
			end end
			for i = 1, #px do if n[i] > 0 then px[i], py[i], pz[i] = back(i, lerp(px[i], ax[i] / n[i], 0.7), lerp(py[i], ay[i] / n[i], 0.7), lerp(pz[i], az[i] / n[i], 0.7)) end end
		end
		-- where the side changes from which the studs are laid on, the points go onto one clean line, so the studs end straight there
		local small, big = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
		for i = 1, #px do local p = V(px[i], py[i], pz[i]); small, big = small:Min(p), big:Max(p) end
		for _, p in o.specks or {} do small, big = small:Min(p), big:Max(p) end
		local box = big - small
		local axis, na = {}, {}
		for i = 1, #px do
			local a, b, d = slope(f, px[i], py[i], pz[i])
			a, b, d = abs(a) * box.X, abs(b) * box.Y, abs(d) * box.Z
			local l = sqrt(a * a + b * b + d * d)
			a, b, d = a / l, b / l, d / l
			na[i], axis[i] = { a, b, d }, a >= b and a >= d and 1 or b >= d and 2 or 3
		end
		local sum = {}
		for _, q in quads do for k = 1, 4 do
			local a, b = q[k], q[k % 4 + 1]
			local u, v = axis[a], axis[b]
			if u ~= v then
				local ga, gb = na[a][u] - na[a][v], na[b][v] - na[b][u]
				local t = ga / max(ga + gb, 1e-6)
				local i = t < 0.5 and a or b
				if not on[i] then
					local s = sum[i] or { 0, 0, 0, 0 }
					s[1] += lerp(px[a], px[b], t); s[2] += lerp(py[a], py[b], t); s[3] += lerp(pz[a], pz[b], t); s[4] += 1
					sum[i] = s
				end
			end
		end end
		for i, s in sum do px[i], py[i], pz[i] = back(i, s[1] / s[4], s[2] / s[4], s[3] / s[4]) end
		local m = { v = {}, f = {} }
		for i = 1, #px do m.v[i] = V(px[i], py[i], pz[i]) end
		for _, q in quads do
			local a, b, d, e = q[1], q[2], q[3], q[4]
			local short = (m.v[a] - m.v[d]).Magnitude <= (m.v[b] - m.v[e]).Magnitude
			if sum[a] and sum[d] and not (sum[b] and sum[e]) then short = true elseif sum[b] and sum[e] and not (sum[a] and sum[d]) then short = false end
			if short then table.insert(m.f, { a, b, d }); table.insert(m.f, { a, d, e }) else table.insert(m.f, { b, d, e }); table.insert(m.f, { b, e, a }) end
		end
		return specks(m, o.specks or {})
	end
	-- a mesh can be the ground for plates and letters too, not only a soft body: pass solid(mesh) as f
	local function solid(m)
		local n = {}
		for i = 1, #m.v do n[i] = Vector3.zero end
		for _, t in m.f do local u = (m.v[t[2]] - m.v[t[1]]):Cross(m.v[t[3]] - m.v[t[1]]); for k = 1, 3 do n[t[k]] += u end end
		return { v = m.v, f = m.f, n = n }
	end
	-- where a ray from p along dir meets the skin
	local function hit(f, p, dir, far)
		if type(f) == "table" then
			local best, q, u = 1e9, p, -dir
			for _, t in f.f do
				local a = f.v[t[1]]
				local e1, e2 = f.v[t[2]] - a, f.v[t[3]] - a
				local h = dir:Cross(e2)
				local det = e1:Dot(h)
				if abs(det) > 1e-9 then
					local s = p - a
					local x = s:Dot(h) / det
					local r = s:Cross(e1)
					local y = dir:Dot(r) / det
					local d = e2:Dot(r) / det
					if x >= -1e-4 and y >= -1e-4 and x + y <= 1.0002 and d > 0 and d < best then best, q, u = d, p + dir * d, (f.n[t[1]] * (1 - x - y) + f.n[t[2]] * x + f.n[t[3]] * y).Unit end
				end
			end
			return q, u:Dot(dir) > 0 and -u or u
		end
		local step, t = 0.2, 0
		local a = f(p.X, p.Y, p.Z)
		if a < 0 then dir = -dir end
		for _ = 1, (far or 12) / step do
			local q = p + dir * (t + step)
			local b = f(q.X, q.Y, q.Z)
			if (a < 0) ~= (b < 0) then
				local l, h = t, t + step
				for _ = 1, 14 do local mid = (l + h) / 2; local r = p + dir * mid; if (f(r.X, r.Y, r.Z) < 0) == (a < 0) then l = mid else h = mid end end
				t = (l + h) / 2
				break
			end
			t += step
		end
		local q = p + dir * t
		local nx, ny, nz = slope(f, q.X, q.Y, q.Z)
		return q, V(nx, ny, nz)
	end
	-- the way flat things get onto the skin: at = CFrame in front of it, its +Z looks away from the body
	local function ray(at) return function(a, b) return at * V(a, b, 0), -at.ZVector end end
	local function drum(r, y) return function(a, b) local q = a / r; return V(sin(q) * (r + 2), y + b, cos(q) * (r + 2)), V(-sin(q), 0, -cos(q)) end end -- for a round stand
	local function mirrorX(m) return G.scale(m, -1, 1, 1) end
	local function pairX(m) return G.join(m, mirrorX(m)) end
	-- a plate with a round edge that follows the skin. outline = points { x, y } around the middle, every point must see the middle
	-- o: out = height, deep = how far it reaches in, edge = width of the round edge, mid = { x, y }, rings
	local function plate(f, way, outline, o)
		o = o or {}
		local out, deep, edge, n, m = o.out or 0.12, o.deep or 0.2, o.edge or 0.12, #outline, { v = {}, f = {} }
		local mx, my = 0, 0
		if o.mid then mx, my = o.mid[1], o.mid[2] else for _, p in outline do mx += p[1] / n; my += p[2] / n end end
		local function point(a, b, h) local q, u = hit(f, way(a, b)); table.insert(m.v, q + u * h); return #m.v end
		local rows = {}
		local function row(fn) local r = {}; for i, p in outline do local x, y, h = fn(p[1] - mx, p[2] - my); r[i] = point(mx + x, my + y, h) end; table.insert(rows, r) end
		row(function(x, y) return x, y, -deep end)
		row(function(x, y) return x, y, out * 0.25 end)
		row(function(x, y) local k = max(1 - edge * 0.3 / max(sqrt(x * x + y * y), 1e-3), 0.3); return x * k, y * k, out * 0.72 end)
		row(function(x, y) local k = max(1 - edge / max(sqrt(x * x + y * y), 1e-3), 0.25); return x * k, y * k, out end)
		local R = o.rings or 2
		for i = 1, R do row(function(x, y) local k = max(1 - edge / max(sqrt(x * x + y * y), 1e-3), 0.25) * (1 - i / (R + 1)); return x * k, y * k, out end) end
		local top = point(mx, my, out)
		local q, u = hit(f, way(mx, my))
		table.insert(m.v, q - u * (deep + 0.05))
		local low = #m.v
		local function tri(a, b, d) table.insert(m.f, { a, b, d }) end
		for i = 1, #rows - 1 do for k = 1, n do local j = k % n + 1; tri(rows[i][k], rows[i][j], rows[i + 1][j]); tri(rows[i][k], rows[i + 1][j], rows[i + 1][k]) end end
		for k = 1, n do local j = k % n + 1; tri(rows[#rows][k], rows[#rows][j], top); tri(rows[1][j], rows[1][k], low) end
		return m
	end
	-- a flat band with round edges that runs over the skin through points { x, y, how much higher }. w = width (number or fn(0..1)), out = height
	-- o.closed = a loop, the last point is the neighbour of the first. o.flat = no round ends
	local function ribbon(f, way, points, w, out, o)
		o = o or {}
		local deep, P, N, loop = o.deep or 0.15, {}, {}, o.closed
		for i, p in points do P[i], N[i] = hit(f, way(p[1], p[2])); P[i] += N[i] * (p[3] or 0) end
		local rows, n = {}, #points
		local function section(p, t, u, r, h)
			local side = t:Cross(u).Unit
			return { p - side * r - u * deep, p - side * r + u * h * 0.35, p - side * r * 0.62 + u * h, p + side * r * 0.62 + u * h, p + side * r + u * h * 0.35, p + side * r - u * deep }
		end
		local len, all = { 0 }, 0
		for i = 2, n do all += (P[i] - P[i - 1]).Magnitude; len[i] = all end
		for i = 1, n do
			local t = ((P[i + 1] or loop and P[1] or P[n]) - (P[i - 1] or loop and P[n] or P[1])).Unit
			local r = (type(w) == "function" and w(len[i] / all) or w) / 2
			if i == 1 and not o.flat then for _, a in { 80, 45 } do table.insert(rows, section(P[1] - t * r * sin(rad(a)), t, N[1], r * cos(rad(a)), out)) end end
			table.insert(rows, section(P[i], t, N[i], r, out))
			if i == n and not o.flat then for _, a in { 45, 80 } do table.insert(rows, section(P[n] + t * r * sin(rad(a)), t, N[n], r * cos(rad(a)), out)) end end
		end
		return G.loft(rows, loop and { closed = true } or nil)
	end
	-- round letters that stand out of the skin: strokes in a field of height 1
	local function line(a, b, d, e) return { { a, b }, { (a + d) / 2, (b + e) / 2 }, { d, e } } end
	local function bow(x, y, r, h, a0, a1, n) local t = {}; n = n or 9; if rough() then n = ceil(n / 2) end for i = 0, n do local a = rad(lerp(a0, a1, i / n)); t[i + 1] = { x + cos(a) * r, y + sin(a) * h } end return t end
	local function path(...) local t = {}; for _, l in { ... } do for _, p in l do if #t == 0 or abs(p[1] - t[#t][1]) + abs(p[2] - t[#t][2]) > 0.02 then table.insert(t, p) end end end return t end
	local ABC = {
		A = { 0.66, line(0, 0, 0.33, 1), line(0.33, 1, 0.66, 0), line(0.14, 0.34, 0.52, 0.34) },
		B = { 0.56, line(0, 0, 0, 1), path({ { 0, 1 } }, bow(0.26, 0.76, 0.25, 0.24, 90, -90), { { 0, 0.52 } }), path({ { 0, 0.52 } }, bow(0.28, 0.26, 0.28, 0.26, 90, -90), { { 0, 0 } }) },
		C = { 0.6, bow(0.36, 0.5, 0.36, 0.5, 48, 312, 14) },
		D = { 0.6, line(0, 0, 0, 1), path({ { 0, 1 } }, bow(0.18, 0.5, 0.42, 0.5, 90, -90, 12), { { 0, 0 } }) },
		F = { 0.5, line(0, 0, 0, 1), line(0, 1, 0.5, 1), line(0, 0.52, 0.42, 0.52) },
		H = { 0.58, line(0, 0, 0, 1), line(0.58, 0, 0.58, 1), line(0, 0.5, 0.58, 0.5) },
		I = { 0.02, line(0.01, 0, 0.01, 1) },
		K = { 0.58, line(0, 0, 0, 1), line(0.54, 1, 0.02, 0.42), line(0.2, 0.6, 0.58, 0) },
		L = { 0.48, line(0, 0, 0, 1), line(0, 0, 0.48, 0) },
		O = { 0.7, bow(0.35, 0.5, 0.35, 0.5, 90, 450, 20) },
		R = { 0.56, line(0, 0, 0, 1), path({ { 0, 1 } }, bow(0.28, 0.75, 0.27, 0.25, 90, -90), { { 0, 0.5 } }), line(0.26, 0.5, 0.56, 0) },
		S = { 0.54, path(bow(0.27, 0.75, 0.25, 0.25, 35, 270, 10), bow(0.27, 0.25, 0.27, 0.25, 90, -145, 10)) },
		T = { 0.6, line(0, 1, 0.6, 1), line(0.3, 1, 0.3, 0) },
		U = { 0.58, path({ { 0, 1 }, { 0, 0.62 } }, bow(0.29, 0.3, 0.29, 0.3, 180, 360, 10), { { 0.58, 0.62 }, { 0.58, 1 } }) },
		W = { 0.92, line(0, 1, 0.23, 0), line(0.23, 0, 0.46, 0.8), line(0.46, 0.8, 0.69, 0), line(0.69, 0, 0.92, 1) },
		Y = { 0.62, line(0, 1, 0.31, 0.46), line(0.62, 1, 0.31, 0.46), line(0.31, 0.46, 0.31, 0) },
		["2"] = { 0.54, path(bow(0.27, 0.73, 0.26, 0.27, 165, -30, 9), { { 0.02, 0 } }), line(0.02, 0, 0.54, 0) },
		["9"] = { 0.54, bow(0.27, 0.71, 0.27, 0.29, 0, 360, 16), path({ { 0.54, 0.71 } }, bow(0.14, 0.62, 0.4, 0.62, 0, -72, 8)) },
	}
	-- h = height of the letters, bold = width of the strokes, out = how far they stand out, gap = room between two letters, slim = below 1: narrow letters
	local function letters(f, way, str, h, bold, out, gap, slim)
		local all, x, list, w = 0, 0, {}, h * (slim or 1)
		for ch in string.gmatch(str, ".") do all += (ch == " " and 0.42 or ABC[ch][1]) * w + bold + gap end
		x = -(all - gap) / 2 + bold / 2
		for ch in string.gmatch(str, ".") do
			if ch == " " then x += 0.42 * w + bold + gap else
				for i = 2, #ABC[ch] do local t = {}; for k, p in ABC[ch][i] do t[k] = { x + p[1] * w, (p[2] - 0.5) * (h - bold) } end; table.insert(list, ribbon(f, way, t, bold, out)) end
				x += ABC[ch][1] * w + bold + gap
			end
		end
		return G.join(table.unpack(list))
	end
	local function oval(a, b, n, turn) local t = {}; n = n or 24; if rough() then n = ceil(n / 2) end for i = 1, n do local q = 2 * pi * (i - 1) / n; local x, y = cos(q) * a, sin(q) * b; local k = rad(turn or 0); t[i] = { x * cos(k) - y * sin(k), x * sin(k) + y * cos(k) } end return t end
	-- a plate with round corners, enough points to follow a curved skin
	local function label(w, h, r)
		local t, n = {}, rough() and 2 or 4
		for i, q in { { 1, -1 }, { 1, 1 }, { -1, 1 }, { -1, -1 } } do
			local x, y = q[1] * (w / 2 - r), q[2] * (h / 2 - r)
			for k = 0, n do local a = rad(90 * (i - 2) + 90 * k / n); table.insert(t, { x + cos(a) * r, y + sin(a) * r }) end
			if i % 2 == 0 then local m = rough() and 4 or 10; for k = 1, m - 1 do table.insert(t, { x + (-2 * x) * k / m, q[2] * h / 2 }) end end
		end
		return t
	end
	-- a simple anchor of height h. turn = degrees it is crooked
	local function anchor(f, way, h, out, turn, fat, small)
		local a, b = cos(rad(turn or 0)), sin(rad(turn or 0))
		local function P(t) local r = {}; for i, p in t do r[i] = { (p[1] * a - p[2] * b) * h, (p[1] * b + p[2] * a) * h } end return r end
		fat = (fat or 1) * h
		local list = {
			ribbon(f, way, P(bow(0, 0.4, 0.085, 0.085, -90, 270, small and 8 or 14)), 0.06 * fat, out), -- ring
			ribbon(f, way, P({ { 0, 0.32 }, { 0, 0.1 }, { 0, -0.15 }, { 0, -0.44 } }), 0.085 * fat, out * 1.1),
			ribbon(f, way, P(small and line(-0.23, 0.2, 0.23, 0.2) or { { -0.23, 0.2 }, { -0.1, 0.2 }, { 0.1, 0.2 }, { 0.23, 0.2 } }), 0.08 * fat, out * 1.2), -- crossbar
			ribbon(f, way, P(bow(0, -0.08, 0.35, 0.37, 192, 348, small and 8 or 16)), function(k) return (0.1 - 0.05 * abs(2 * k - 1)) * fat end, out),
		}
		for _, x in { -1, 1 } do -- the two tips
			local t = {}
			local c = { { 0.43, 0.02 }, { 0.24, -0.15 }, { 0.47, -0.22 } }
			for i = 1, 3 do local p, q = c[i], c[i % 3 + 1]; for k = 0, 2 do table.insert(t, { x * lerp(p[1], q[1], k / 3), lerp(p[2], q[2], k / 3) }) end end
			table.insert(list, plate(f, way, P(t), { out = out * 1.05, edge = 0.03 * h, rings = 1 }))
		end
		return G.join(table.unpack(list))
	end
	-- a round line through points { x, y }, closed or open. A point with a third value stays a sharp corner
	local function round(p, n, open)
		local t, N = {}, #p
		if rough() then n = max(1, n // 2) end
		for i = 1, open and N - 1 or N do
			local b, d = p[i], p[i % N + 1]
			local a, e = p[(i - 2) % N + 1], p[(i + 1) % N + 1]
			if b[3] or (open and i == 1) then a = { 2 * b[1] - d[1], 2 * b[2] - d[2] } end
			if d[3] or (open and i == N - 1) then e = { 2 * d[1] - b[1], 2 * d[2] - b[2] } end
			for j = 0, n - 1 do
				local k, q = j / n, {}
				for m = 1, 2 do q[m] = 0.5 * (2 * b[m] + (d[m] - a[m]) * k + (2 * a[m] - 5 * b[m] + 4 * d[m] - e[m]) * k * k + (3 * b[m] - a[m] - 3 * d[m] + e[m]) * k * k * k) end
				table.insert(t, q)
			end
		end
		if open then table.insert(t, { p[N][1], p[N][2] }) end
		return t
	end

	------------------------------------------------------------------------------------------------ whole studs
	--[[ Roblox lays the studs on triangle by triangle: from the side, from above or from the front, whatever the triangle faces most in its squeezed box.
		Every stud sits in a square of 1 x 1, the squares are counted from the middle of the box. So on round bodies studs are torn to pieces where two ways
		meet, and at every edge. whole(m, crease) looks at every single stud. Where there is room for it, it stays in one piece: the few triangles that would
		take another way are tilted by a hair, which nobody sees, because the light still follows the round skin. The pieces of all other studs are taken out,
		and a smooth skin closes these places. Gives back two meshes for the same place: stud and bare.
		o.off(p, g) = true where something lies on the skin (an eye, a badge): no studs there, or half of them would look out. g = where the skin looks: { x, y, z }
		o.lone = true: other things lie on the left side than on the right. o.tone(p) = color of the skin at this place, when it is not the same everywhere: the part itself is white then ]]
	local ACROSS = { { 3, 2 }, { 1, 3 }, { 1, 2 } } -- the two other axes
	local function clip(poly, k, at, side) -- cuts off everything beyond p[k] = at. Points: x, y, z and how much of the three corners is in them
		local out, n = {}, #poly
		if n == 0 then return out end
		local a = poly[n]
		local da = (a[k] - at) * side
		for i = 1, n do
			local b = poly[i]
			local db = (b[k] - at) * side
			if (da >= 0) ~= (db >= 0) then
				local t, q = da / (da - db), table.create(6)
				for j = 1, 6 do q[j] = a[j] + (b[j] - a[j]) * t end
				table.insert(out, q)
			end
			if db >= 0 then table.insert(out, b) end
			a, da = b, db
		end
		return out
	end
	local function inner(poly, c, rim) -- the part of a polygon that lies on the stud c
		local i, j = ACROSS[c.k][1], ACROSS[c.k][2]
		return clip(clip(clip(clip(poly, i, c.u + rim, 1), i, c.u + 1 - rim, -1), j, c.v + rim, 1), j, c.v + 1 - rim, -1)
	end
	local function spread(poly, k) -- how big it is, seen along the axis k
		if #poly < 3 then return 0 end
		local i, j, s, a = ACROSS[k][1], ACROSS[k][2], 0, poly[#poly]
		for _, b in poly do s += a[i] * b[j] - b[i] * a[j]; a = b end
		return abs(s) / 2
	end
	local function whole(m, crease, o)
		local tiles = o ~= nil and o.mat == "Paint" -- no smooth material looks like the ground between shiny studs. So each of them gets a plate of its own that ends where the stud ends
		local RIM, PLATE, LEAN = 0.13, tiles and 0.12 or 0.08, o and o.lean or 0.6 -- a stud with its shadow fills its square from 0.13 to 0.87. PLATE = the same for moved studs. LEAN = how far a triangle may be tilted
		local v, f, n = Shapes.prepare(m, crease or 50)
		local lo, hi = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
		for _, p in v do lo, hi = lo:Min(p), hi:Max(p) end
		local mid, S = (lo + hi) / 2, { hi.X - lo.X, hi.Y - lo.Y, hi.Z - lo.Z }
		local T, cells, list = {}, {}, {}
		for t, q in f do
			local x = (v[q[2]] - v[q[1]]):Cross(v[q[3]] - v[q[1]])
			if x.Magnitude > 1e-3 then
				x = x.Unit
				local g, poly = { x.X, x.Y, x.Z }, {}
				for i = 1, 3 do local p = v[q[i]] - mid; poly[i] = { p.X, p.Y, p.Z, i == 1 and 1 or 0, i == 2 and 1 or 0, i == 3 and 1 or 0 } end
				local e = { g = g, poly = poly, all = {}, on = {} }
				local s = { abs(g[1]) * S[1], abs(g[2]) * S[2], abs(g[3]) * S[3] }
				local top = max(s[1], s[2], s[3])
				e.own = s[1] == top and 1 or s[2] == top and 2 or 3
				for k = 1, 3 do
					if k ~= e.own and s[k] > top * 0.985 then e.unsure = true end
					if s[k] >= top * LEAN and abs(g[k]) > 0.5 then
						local i, j = ACROSS[k][1], ACROSS[k][2]
						local a, b, d = poly[1], poly[2], poly[3]
						for u = floor(min(a[i], b[i], d[i])), floor(max(a[i], b[i], d[i])) do for w = floor(min(a[j], b[j], d[j])), floor(max(a[j], b[j], d[j])) do
							local key = (((u + 99) * 200 + w + 99) * 3 + k) * 2 + (g[k] > 0 and 1 or 0)
							local c = cells[key] or { k = k, u = u, v = w, key = key, parts = {} }
							local piece = inner(poly, c, RIM)
							local area = spread(piece, k)
							if area > 1e-6 then
								if not cells[key] then cells[key] = c; table.insert(list, c) end
								local deep, off = 0, false
								for _, p in piece do deep += p[k] / #piece; off = off or o ~= nil and o.off ~= nil and o.off(V(p[1], p[2], p[3]) + mid, g) end
								table.insert(c.parts, { t, piece, area, k == e.own, off, deep })
							end
						end end
					elseif k == e.own then e.steep = true end
				end
				T[t] = e
			end
		end
		-- two skins one behind the other, like the outside of one wing and the inside of the other, carry two studs
		local all, by = {}, {}
		for _, c in list do
			table.sort(c.parts, function(a, b) if a[6] ~= b[6] then return a[6] < b[6] end return a[1] < b[1] end)
			local d, last = nil, -1e9
			for _, q in c.parts do
				if q[6] - last > 1.5 then
					d = { k = c.k, u = c.u, v = c.v, key = c.key, id = #all, cover = 0, own = 0, deep = 0, parts = {} }
					by[c.key] = by[c.key] or {}
					table.insert(all, d); table.insert(by[c.key], d)
				end
				last = q[6]
				d.cover += q[3]; d.deep += q[3] * q[6]
				if q[4] then d.own += q[3]; table.insert(T[q[1]].all, d) end
				if q[5] then d.hidden = true end
				table.insert(d.parts, q)
			end
		end
		list = all
		-- a plate that carries one stud: 3 x 3 squares that lie on the skin. Where the skin is too steep, Roblox would take another way: there the plate rises a little above it
		local N, wide = 3, (1 - 2 * PLATE) / 3
		local function sheet(c)
			local k, i, j = c.k, ACROSS[c.k][1], ACROSS[c.k][2]
			local si, sj = 0.93 * S[k] / S[i] * wide, 0.93 * S[k] / S[j] * wide -- the steepest step from point to point
			local side = c.key % 2 == 1 and 1 or -1 -- which way it looks
			local P = {}
			for a = 0, N do for b = 0, N do
				local x, y = c.u + PLATE + a * wide, c.v + PLATE + b * wide
				local best, p = -1e9, nil
				for _, q in c.parts do
					local t, id = T[q[1]].poly, n[q[1]]
					local A, B, D = t[1], t[2], t[3]
					local x1, y1, x2, y2 = B[i] - A[i], B[j] - A[j], D[i] - A[i], D[j] - A[j]
					local area = x1 * y2 - x2 * y1
					local w2, w3 = ((x - A[i]) * y2 - (y - A[j]) * x2) / area, ((y - A[j]) * x1 - (x - A[i]) * y1) / area
					local w1 = 1 - w2 - w3
					local least = min(w1, w2, w3)
					if least > best then
						best = least
						if least < 0 then w1, w2, w3 = max(w1, 0), max(w2, 0), max(w3, 0); local s = w1 + w2 + w3; w1, w2, w3 = w1 / s, w2 / s, w3 / s end -- beside the skin it goes on level
						p = { x = x, y = y, h = (A[k] * w1 + B[k] * w2 + D[k] * w3) * side, dir = id[1] * w1 + id[2] * w2 + id[3] * w3 }
					end
				end
				P[a * (N + 1) + b] = p
			end end
			local lift = 0
			for a = 0, N do for b = 0, N do
				local p = P[a * (N + 1) + b]
				p.up = p.h
				for a2 = 0, N do for b2 = 0, N do p.up = max(p.up, P[a2 * (N + 1) + b2].h - abs(a - a2) * si - abs(b - b2) * sj) end end
				lift = max(lift, p.up - p.h)
			end end
			local bump = 0 -- no corner of the skin may look through the plate
			for _, q in c.parts do for _, p in q[2] do
				local x, y = (p[i] - c.u - PLATE) / wide, (p[j] - c.v - PLATE) / wide
				local a, b = math.clamp(floor(x), 0, N - 1), math.clamp(floor(y), 0, N - 1)
				x -= a; y -= b
				local at = a * (N + 1) + b
				local h, d = P[at].up, P[at + N + 2].up
				h += x >= y and (P[at + N + 1].up - h) * x + (d - P[at + N + 1].up) * y or (P[at + 1].up - h) * y + (d - P[at + 1].up) * x
				bump = max(bump, p[k] * side - h)
			end end
			c.sheet, c.side, c.bump = P, side, bump
			return lift + bump
		end
		-- which studs have room? The ones that lie completely in their own way first. Left and right side get the same, unless o.lone: then only where nothing lies on either
		local full, good = (1 - 2 * RIM) ^ 2, {}
		for _, c in list do
			c.deep /= max(c.cover, 1e-9)
			c.good = c.cover > full * 0.985 and not c.hidden
			if c.good and c.own < c.cover * 0.999 and sheet(c) > 0.2 then c.good = false end
		end
		for _, c in list do
			local flat, sign = c.k == 1, c.key % 2
			for _, d in by[(((flat and c.u or -c.u - 1) + 99) * 200 + c.v + 99) * 6 + c.k * 2 + (flat and 1 - sign or sign)] or {} do
				if abs(d.deep - (flat and -c.deep or c.deep)) < 0.5 and not (o and o.lone and (c.hidden or d.hidden)) then c.twin = d end
			end
		end
		for _, c in list do
			local d = c.twin or c
			if c.good and d.good then c.rank = floor((c.own + d.own) / (c.cover + d.cover) * 40 + 0.5); table.insert(good, c) end
		end
		table.sort(good, function(a, b)
			if a.rank ~= b.rank then return a.rank > b.rank end
			if a.k ~= b.k then return a.k < b.k end
			if a.v ~= b.v then return a.v > b.v end
			if abs(a.u + 0.5) ~= abs(b.u + 0.5) then return abs(a.u + 0.5) < abs(b.u + 0.5) end
			return a.id < b.id
		end)
		local function free(c)
			local clash = 0
			for _, q in c.parts do for _, d in T[q[1]].on do if d.k ~= c.k then clash += spread(inner(q[2], d, RIM - 0.03), c.k) end end end
			return clash < full * 0.01
		end
		for _, c in good do
			local d = c.twin or c
			if not c.done and free(c) and (d == c or free(d)) then
				for _, e in d == c and { c } or { c, d } do
					e.ok = true
					for _, q in e.parts do table.insert(T[q[1]].on, e) end
				end
			end
			c.done, d.done = true, true
		end
		-- triangles that only carry whole studs of their own way stay as they are
		local stud, bare = { v = {}, f = {}, n = {}, raw = true }, { v = {}, f = {}, n = {}, raw = true }
		local known = { {}, {} }
		for t, q in f do
			local e, keep = T[t], not tiles
			if e then
				if e.steep or e.unsure and (#e.all > 0 or #e.on > 0) then keep = false end
				for _, c in e.all do if not c.ok then keep = false end end
				for _, c in e.on do if c.k ~= e.own then keep = false end end
				if not keep then for _, c in e.on do c.up = true end end
			end
			local to, at, r = keep and stud or bare, keep and known[1] or known[2], {}
			for i, id in q do
				if not at[id] then table.insert(to.v, v[id]); at[id] = #to.v end
				r[i] = at[id]
			end
			table.insert(to.f, r); table.insert(to.n, n[t])
		end
		-- the plates
		for _, c in list do
			if c.up then
				if not c.sheet then sheet(c) end
				local k, i, j, ids = c.k, ACROSS[c.k][1], ACROSS[c.k][2], {}
				for a = 0, N do for b = 0, N do
					local at, p = a * (N + 1) + b, {}
					local q = c.sheet[at]
					q.dir = q.dir.Unit
					p[i], p[j], p[k] = q.x, q.y, (q.up + c.bump) * c.side
					table.insert(stud.v, (V(p[1], p[2], p[3]) + mid + q.dir * 0.02):Max(lo):Min(hi))
					ids[at] = #stud.v
				end end
				local function tri(a, b, d) -- turned outwards
					local x, y, z = ids[a], ids[b], ids[d]
					local u = (stud.v[y] - stud.v[x]):Cross(stud.v[z] - stud.v[x])
					local out = (k == 1 and u.X or k == 2 and u.Y or u.Z) * c.side > 0
					local na, nb, nd = c.sheet[a].dir, c.sheet[b].dir, c.sheet[d].dir
					table.insert(stud.f, out and { x, y, z } or { x, z, y }); table.insert(stud.n, out and { na, nb, nd } or { na, nd, nb })
				end
				for a = 0, N - 1 do for b = 0, N - 1 do local at = a * (N + 1) + b; tri(at, at + N + 1, at + N + 2); tri(at, at + N + 2, at + 1) end end
			end
		end
		-- tiny grains keep the box as it was, or all rows would move
		for _, k in { "X", "Y", "Z" } do for _, way in { -1, 1 } do
			local best = v[1]
			for _, p in v do if (p[k] - best[k]) * way > 0 then best = p end end
			local d = mid - best
			local base = #stud.v
			stud.v[base + 1], stud.v[base + 2], stud.v[base + 3] = best, best + V(d.X < 0 and -0.004 or 0.004, 0, 0), best + V(0, d.Y < 0 and -0.004 or 0.004, d.Z < 0 and -0.004 or 0.004)
			table.insert(stud.f, { base + 1, base + 2, base + 3 }); table.insert(stud.n, { Vector3.yAxis, Vector3.yAxis, Vector3.yAxis })
		end end
		if o and o.tone then for _, m in { stud, bare } do m.c = {}; for i, t in m.f do m.c[i] = o.tone((m.v[t[1]] + m.v[t[2]] + m.v[t[3]]) / 3) end end end
		return { stud = stud, bare = bare }
	end
	-- several pieces with their own colors in one shape: { { mesh, color or function(point), crease }, ... }. The part itself is white then
	local function tint(list)
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		for _, q in list do
			local v, f, n = Shapes.prepare(q[1], q[3] or 50)
			local first = #out.v
			for _, p in v do table.insert(out.v, p) end
			for i, t in f do
				table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, n[i])
				table.insert(out.c, type(q[2]) == "function" and q[2]((v[t[1]] + v[t[2]] + v[t[3]]) / 3) or q[2])
			end
		end
		return out
	end
	-- the ground between the studs is a little darker than the color of the part. A smooth place next to them needs this tone
	local function ground(col) return Color3.new(col.R * 0.855, col.G * 0.867, col.B * 0.894) end
	local plain = false -- true while Bake.luau makes the light copy for the shelf: it thins the meshes out, so it gets simple ones. Every item sets it first: plain = light(s)
	local function light(s) local p = s.b.model.Parent; return p ~= nil and p.Name == "Bake" end
	-- a body with whole studs only. make = draws its plain mesh, o as in s:mesh, how as in whole(). how.mat = "Paint" makes it shiny
	local function studded(s, name, make, col, o, how)
		local mat, tone, crease = how and how.mat or "Stud", how and how.tone, o and o.crease
		if plain then s:mesh(name .. ".plain", tone and function() return tint({ { make(), tone, crease } }) end or make, col, mat, o) return end
		local function both() return once(name, function() return whole(make(), crease, how) end) end
		s:mesh(name, function() return both().stud end, col, mat, o)
		local bare = Shapes.known(name .. ".bare") ~= nil -- the running game reads it from the list
		if not Shapes.known(name) then bare = #both().bare.f > 0 end
		if bare then
			local p = s:mesh(name .. ".bare", function() return both().bare end, ground(col), mat == "Paint" and "Gloss" or "Smooth", o)
			if mat ~= "Paint" then p.Material = Enum.Material.Plastic end -- as dull as the ground between the studs
		end
	end

	------------------------------------------------------------------------------------------------ the classic bath duck
	-- drawn in percent of its height, exactly after the side and front photo: s = place from the breast (0) to the tip of the tail (100), y = height. K = design units per percent
	local function classic(K)
		local D = { K = K }
		local function rung(s0, y0, s1, y1, w, m) return { y0 * K, (50 - s0) * K, y1 * K, (50 - s1) * K, w * K, m or 0.5 } end
		D.at = function(s, y) return (50 - s) * K, y * K end -- z, y
		D.body = ladder({
			rung(0, 25, 0, 25, 0), rung(1.4, 16.5, 1.4, 33, 12.5), rung(4.8, 10.2, 4.6, 39.2, 21.5), rung(10.5, 5, 9.6, 45, 29.5), rung(18, 1.9, 15.8, 49.8, 34.8), rung(28, 0, 24.5, 52.6, 38.6), rung(42, -0.6, 40, 53.2, 40.4), rung(56, -0.2, 54, 52.2, 39.8),
			rung(69, 1.6, 65, 49.8, 36.6), rung(80, 5.2, 73, 46.9, 31.5), rung(88.6, 11.2, 79, 46, 26.6), rung(95, 20.6, 83.6, 47.8, 21.6), rung(98.9, 31.5, 87.6, 50.2, 16), rung(100.1, 41.2, 90.2, 52, 10.8), rung(99.3, 47.6, 92.4, 53.1, 7), rung(97.1, 51.9, 97.1, 51.9, 0),
		}, { tip0 = true, tip1 = true, low = 2.35 })
		local function slice(y, s0, s1, w) return rung(s1, y, s0, y, w, 0.44) end -- seen from above the head is an egg, the round end at the back
		D.head = ladder({
			slice(49, 22.4, 51.2, 13.4), slice(52, 21, 52.6, 14.4), slice(55, 19.6, 54.4, 15.8), slice(58, 17.9, 57.6, 18.4), slice(62, 16.4, 60, 21.4), slice(66, 15.7, 61.3, 23), slice(71, 15.5, 61.8, 23.5), slice(76, 15.7, 61.4, 22.8), slice(81, 16.8, 60.1, 21.3),
			slice(86, 18.8, 57.7, 19.3), slice(90.5, 20.8, 54.4, 16.7), slice(94.6, 22.6, 49.8, 12.9), slice(97.8, 24.8, 43.4, 8.2), slice(99.4, 27.6, 37.4, 4.2), slice(100, 31.5, 31.5, 0),
		}, { tip1 = true, up = 1.9, low = 2.2 })
		D.all = function(x, y, z) return melt(D.body(x, y, z), D.head(x, y, z), 4.5 * K) end
		D.neck, D.joint = 54.4 * K, CF(0, 54.4 * K, 13 * K) -- here the head is cut off, so it can turn
		D.low = function(x, y, z) return D.all(x, y, z) + 0.5 * max(y - D.neck + 0.3, 0) end -- the body: at the neck it slips under the skin of the head, so the crease is one clean line
		D.floor = function(_, y) return -y end
		D.above = function(_, y) return D.neck - y end
		D.under = function(_, y) return y - D.neck - 0.3 end -- the body goes on a little inside the head, so no gap opens when the head turns
		-- a place on the face (percent). yaw and pitch = where it looks
		D.spot = function(x, y, yaw, pitch) return CF((hit(D.head, V(x * K, y * K, 60 * K), V(0, 0, -1), 60 * K))) * ry(yaw) * rx(-pitch) * CF(0, 0, 2) end
		D.face = function(...) return ray(D.spot(...)) end
		-- does the beak or an eye cover this place? There are no half studs around them. y, big as in eyes()
		D.covered = function(y, big)
			local eye, B = D.spot(10, y or 79.6, 34, 15), K * (big or 1)
			return function(p)
				if p.Z < 0 then return false end
				local q, a, h = eye:PointToObjectSpace(V(abs(p.X), p.Y, p.Z)), abs(p.X) / (17.6 * K + 0.2), p.Y / K
				if (q.X / (3.5 * B + 0.12)) ^ 2 + (q.Y / (4.6 * B + 0.12)) ^ 2 < 1 then return true end
				return a < 1 and h < 66.8 + 4.9 * sqrt(1 - a ^ 10) + 6.6 * (1 - a ^ 1.3) and h > 64 - 2.2 * sqrt(1 - a ^ 10) - 3.3 * (1 - a ^ 2.4) - 1.8 * (1 - a * a)
			end
		end
		-- a place on the right side of the body, { s, y } in percent
		D.side = function(f) return function(s0, y) return V(60 * K, y * K, (50 - s0) * K), V(-1, 0, 0) end end
		return D
	end
	-- two curved lips. The ridge of the upper one runs from the tip back and down to the corners of the mouth. Gives back upper lip, lower lip, the dark mouth between
	local function beak(D)
		local K, W, YC = D.K, 17.6, 66 -- half width, height of the corners
		local n = rough() and 6 or 14
		local up, low, dark = {}, {}, {}
		local function front(x, y) return 50 - hit(D.head, V(x * K, y * K, 60 * K), V(0, 0, -1), 60 * K).Z / K end -- where the head starts there
		local corner = front(W * 0.97, YC) - 1.2
		for i = -n, n do
			local u = sin(i / n * pi / 2)
			local a = min(abs(u), 0.999)
			local x, q = u * W, cos(a * pi / 2)
			local function P(p) return V(x * K, p[2] * K, (50 - p[1]) * K) end
			local function mix(p, r, k, sag) return { lerp(p[1], r[1], k), lerp(p[2], r[2], k) - (sag or 0) } end
			local e = sqrt(1 - a ^ 10) -- closes both ends with a round corner
			local k = (1 - 0.4 * a ^ 3) * (0.2 + 0.8 * e) -- the lips get thinner at the corners
			-- upper lip
			local R, r = { corner + (2 - corner) * (1 - a ^ 1.75) ^ 0.62, YC + 1.7 * e + 9.9 * q ^ 1.7 }, 1.75 * k
			local ty = YC + 0.3 + 4.9 * e + 6.6 * (1 - a ^ 1.3)
			local T = { front(x, ty) + 0.5, ty }
			local M = { corner + (6.6 - corner) * (1 - a * a) ^ 0.62, YC + 0.9 * q * q - 1.5 * sin(pi * a) ^ 1.3 }
			local back = max(T[1], M[1], corner) + 3.5
			local F = { R[1] - 0.1 * r, R[2] - 1.3 * r }
			local function face(t) return { lerp(F[1], M[1], t) - sin(pi * t) * 0.5 * k, lerp(F[2], M[2], t) } end
			up[i + n + 1] = { P({ back, T[2] - 1.2 * k }), P(T), P(mix(T, R, 0.3, -0.6 * k)), P(mix(T, R, 0.62, -0.5 * k)), P({ R[1] + 1.1 * k, R[2] + r * 0.8 }), P({ R[1] - r * 0.45, R[2] + r * 0.72 }), P({ R[1] - r, R[2] }), P({ R[1] - r * 0.7, R[2] - r * 0.85 }), P(face(0.25)), P(face(0.65)), P(M), P({ back, M[2] }) }
			-- lower lip: a round cushion
			local L, yt = corner + (1 - corner) * (1 - a ^ 2.1) ^ 0.62, M[2] - 1.15 * k
			local yb = yt - 2.2 * e - 3.3 * (1 - a ^ 2.4)
			local h, d, by = (yt - yb) / 2, 2.2 * k, yb - 1.8 * (1 - a * a)
			local B = { front(x, by) + 0.5, by }
			local function lip(g) return P({ L + d - cos(rad(g)) * d, yb + h + sin(rad(g)) * h }) end
			low[i + n + 1] = { P({ back, yt }), P({ M[1] + 1.5 * k, yt }), lip(78), lip(45), lip(12), lip(-22), lip(-58), P(mix({ L + d, yb }, B, 0.5, 0.1 * k)), P(B), P({ back, by + 1.2 * k }) }
			-- the dark mouth
			local x2 = 0.95
			local function Q(p) return V(x * x2 * K, p[2] * K, (50 - p[1]) * K) end
			dark[i + n + 1] = { Q({ back - 0.5, M[2] + 0.8 * k }), Q({ M[1] + 1.2, M[2] + 0.8 * k }), Q({ M[1] + 1.2, yt - 1 * k }), Q({ back - 0.5, yt - 1 * k }) }
		end
		return { up = G.loft(up), low = G.loft(low), dark = G.loft(dark), hinge = CF(0, (YC - 0.5) * K, (50 - corner) * K) }
	end
	-- both eyes: white, black and a shine. right, left = percent higher or lower. y = height, big = size
	local function eyes(D, sub, home, name, right, left, y, big)
		local K, B = D.K, D.K * (big or 1)
		local function both(fn) return G.join(fn(D.face(10, (y or 79.6) + right, 34, 15), 1), fn(D.face(-10, (y or 79.6) + left, -34, 15), -1)) end
		local function o(shine) return { at = home.at, crease = 50, reflect = shine } end
		sub:mesh(name .. ".white", function() return both(function(way, side) return plate(D.head, way, oval(3.5 * B, 4.6 * B, 30, side * -3), { out = 0.1, edge = 0.14 }) end) end, c(238, 236, 230), "Gloss", o(0))
		sub:mesh(name .. ".black", function() return both(function(way, side) return plate(D.head, way, oval(2.2 * B, 3.2 * B, 26, side * -3), { out = 0.17, edge = 0.1, mid = { 0, 0 } }) end) end, c(20, 18, 22), "Gloss", o(0.01))
		sub:mesh(name .. ".shine", function()
			return both(function(way, side) local t = oval(0.85 * B, 1 * B, 14); for _, p in t do p[1] += side * -0.4 * B; p[2] += 1.5 * B end return plate(D.head, way, t, { out = 0.23, edge = 0.07, rings = 1 }) end)
		end, c(248, 248, 250), "Gloss", o(0))
	end

	------------------------------------------------------------------------------------------------
	-- RUBA DUCK: the yellow bath duck everybody knows
	Items.add("rubaduck", { name = "Ruba Duck", family = "Ducks", level = "Common", yaw = -35 }, function(s)
		plain = light(s)
		local YELLOW, WING, FEATHER, GROOVE, LINE = c(255, 194, 38), c(254, 188, 34), c(252, 184, 36), c(184, 112, 6), c(206, 134, 14)
		local ORANGE = s:check("color", c(246, 104, 8), c(200, 30, 36))
		local K = 0.18
		local D = once("classic", function() return classic(K) end)
		local duck = s:limb("Duck", CF(), "turn z 2.4 5; slide y 0.2 2.5 up") -- rocks on the water, always touching it
		studded(duck, "ruba.body", function() return skin(D.low, V(-8.4, -0.6, -9.6), V(8.4, 10.9, 9.6), 0.5, { cuts = { D.floor, D.under }, specks = { V(0, 14.9, 2.2) } }) end, YELLOW, { crease = 50 }, { off = function(p) return p.Y > D.neck - 0.1 or p.Z > 0 and (p.X / 4.1) ^ 2 + ((p.Y - 28.5 * K) / 2.5) ^ 2 < 1 end })
		-- wings: low on the sides, under the back edge three round feathers come out, like steps
		local feathers = s:check("count", 3, 2)
		local wingWay = ray(CF(60 * K, 21 * K, -4 * K) * ry(90)) -- x = towards the tail, y = up, middle at { 54, 21 }
		local function units(t) for _, p in t do p[1], p[2] = (p[1] - 54) * K, (p[2] - 21) * K end return t end
		local function tongues(n, more, out) -- they lie side by side and rise a little to the back
			local list, along, up = {}, V(cos(rad(20)), sin(rad(20)), 0), V(-sin(rad(20)), cos(rad(20)), 0)
			for _, q in n == 3 and { { 73.4, 29.6, 3.9 }, { 74.8, 21, 3.9 }, { 74.2, 12, 3.9 } } or { { 71.6, 27.6, 6.1 }, { 72.6, 14.4, 6.1 } } do -- middle of the round tip, half width
				local mid, r, t = V(q[1], q[2], 0), q[3] + more, {}
				for i = 0, 12 do local a = rad(15 * i - 90); local p = mid + along * cos(a) * r + up * sin(a) * r; t[i + 1] = { p.X, p.Y } end
				for i = 14, 15 do local p = mid - along * 14 + up * (i == 14 and r or -r); t[i] = { p.X, p.Y } end
				table.insert(list, plate(D.body, wingWay, units(t), { out = out, edge = 0.28 }))
			end
			return pairX(G.join(table.unpack(list)))
		end
		studded(duck, "ruba.wings", function()
			local t = round({ { 32.6, 11.4 }, { 29, 16 }, { 28.4, 21.4 }, { 31.2, 26.8 }, { 38, 31 }, { 47, 33.6 }, { 54, 34.4 }, { 61, 34 }, { 65.6, 30.6 }, { 67.4, 24.5 }, { 66.8, 17.6 }, { 63.6, 11 }, { 58.5, 7.4 }, { 52, 6.6 }, { 45, 7 }, { 38.4, 8.4 } }, 4)
			return specks(pairX(plate(D.body, wingWay, units(t), { out = 0.42, edge = 0.7, mid = { -6 * K, 0 }, rings = 5 })), { V(0, 7.45, 0), V(0, 4, -3.99) })
		end, WING, { crease = 50 }, { off = function(p, g) return p.X * g[1] < 0 end }) -- no studs on the inside
		duck:mesh(feathers == 3 and "ruba.feathers" or "ruba.feathers.fake", function() return tongues(feathers, 0, 0.3) end, FEATHER, "Smooth", { crease = 50 })
		duck:mesh(feathers == 3 and "ruba.grooves" or "ruba.grooves.fake", function() return tongues(feathers, 0.7, 0.1) end, LINE, "Smooth", { crease = 50 })
		-- the name on the breast
		local label = s:check("label", "RUBA DUCK", "RUBBA DUCK")
		duck:mesh("ruba.badge", function() return plate(D.all, ray(CF(0, 28.5 * K, 60 * K)), oval(4.2, 2.6, 44), { out = 0.09, edge = 0.16, rings = 4 }) end, c(250, 196, 48), "Smooth", { crease = 50 })
		duck:mesh(label == "RUBA DUCK" and "ruba.name" or "ruba.name.fake", function()
			local w = string.split(label, " ")
			local at = CF(0, 28.5 * K, 60 * K)
			return G.join(letters(D.all, ray(at * CF(0, 0.92, 0)), w[1], 1.4, 0.4, 0.22, 0.16), letters(D.all, ray(at * CF(0, -0.92, 0)), w[2], 1.4, 0.4, 0.22, 0.16))
		end, GROOVE, "Smooth")
		-- head: turns a little, the beak opens for a short squeak
		local head = duck:limb("Head", D.joint, "turn y 6 7; turn x 2 9")
		local home = { at = D.joint:Inverse(), crease = 50 }
		local covered = D.covered()
		studded(head, "ruba.head", function() return skin(D.all, V(-5.2, 9.2, -3.4), V(5.2, 18.6, 7.4), 0.5, { cuts = { D.above }, specks = { V(0, 8.59, 2) } }) end, YELLOW, home, { off = function(p) return p.Y < D.neck + 0.35 or covered(p) end })
		head:cyl(0, -0.8, -0.05, 5, 1.2, YELLOW, "Smooth") -- keeps the neck closed while the head moves
		local lips = once("ruba.beak", function() return beak(D) end)
		head:mesh("ruba.beak", function() return once("ruba.beak", function() return beak(D) end).up end, ORANGE, "Gloss", { at = home.at, crease = 80 })
		head:mesh("ruba.mouth", function() return once("ruba.beak", function() return beak(D) end).dark end, c(170, 60, 10), "Smooth", home)
		local jaw = head:limb("Jaw", D.joint:Inverse() * lips.hinge, "turn x 5 6 pulse 0.5")
		jaw:mesh("ruba.jaw", function() return once("ruba.beak", function() return beak(D) end).low end, ORANGE, "Gloss", { at = lips.hinge:Inverse(), crease = 80 })
		local low = s:check("seams", 0, -5) -- one eye sits lower: 5 percent between them
		eyes(D, head, home, low == 0 and "ruba.eyes" or "ruba.eyes.fake", low * -0.4, low * 0.6)
	end)

	------------------------------------------------------------------------------------------------
	-- CAPTAIN DUCKWORTH: the bath duck in a captain's uniform
	Items.add("captainduckworth", { name = "Captain Duckworth", family = "Ducks", level = "Common", yaw = -35 }, function(s)
		plain = light(s)
		local YELLOW, CLOTH, GOLD, DARK = c(255, 194, 38), c(232, 228, 216), c(230, 164, 34), c(16, 24, 62)
		local BLUE = s:check("color", c(26, 46, 88), c(26, 122, 58))
		local K = 0.168
		local T = K / 0.827 -- one percent of the height with the cap, the body alone is 82.7 of it
		local D = once("captain", function() return classic(K) end)
		local function jacket(x, y, z) return D.all(x, y, z) - 0.3 end
		local function hem(_, y, z) return (50 - 69 - 9 * y / (46 * K)) * K - z end -- behind this the yellow tail comes out
		local front = ray(CF(0, 0, 60 * K)) -- x, y seen from the front
		local duck = s:limb("Duck", CF(), "turn z 3 5")
		-- the studs sit in rows of 1, name and buttons take the places of whole studs
		local strip, wide, high = CF(0, 3.4, 60 * K), 5.8, 1.22 -- the name
		local buttons, bx, dot = { 7.4, 5.4, 3.4, 1.4 }, 3.5, 0.36
		local pos, up = hit(jacket, V(29.5, 45, 0) * K + V(1, 1, 0) * 25 * K + V(0, 0, 10.5 * K), V(-0.7071, -0.7071, 0), 60 * K)
		local along = (V(0.72, -0.69, -0.06) - up * up:Dot(V(0.72, -0.69, -0.06))).Unit
		local shoulder = CFrame.fromMatrix(pos + up * 2, along, up:Cross(along), up) -- x = from the collar down to the sleeve
		local function covered(p) -- by the collar, the name, a button or a shoulder board
			if p.Y > 48.5 * K then -- how high the neckerchief lies, seen from the middle of the collar
				local d = p - V(0, 42 * K, 13 * K)
				local a = 180 - abs(math.deg(math.atan2(d.X, d.Z))) -- 0 = behind
				if math.deg(math.asin(d.Unit.Y)) > 20.5 - 0.11 * max(a - 50, 0) - 3.1 * min(a / 90, 1) then return true end
			end
			if p.Z > 0 then
				if abs(p.X) < wide / 2 and abs(p.Y - strip.Y) < high / 2 then return true end
				for _, y in buttons do if (abs(p.X) - bx) ^ 2 + (p.Y - y) ^ 2 < (dot + 0.04) ^ 2 then return true end end
			end
			local q = shoulder:PointToObjectSpace(V(abs(p.X), p.Y, p.Z))
			return abs(q.X) < 8.5 * K and abs(q.Y) < 4.7 * K
		end
		studded(duck, "capt.jacket", function() return skin(jacket, V(-8, -0.6, -7), V(8, 9.8, 9.4), 0.61, { cuts = { D.floor, function(_, y) return y - D.neck end, hem }, specks = { V(0, 13.84, 2), V(0, 4, -5.06), V(-7.66, 3.8, 0.3), V(7.64, 3.8, 0.3) } }) end, CLOTH, { crease = 50 }, { off = covered })
		studded(duck, "capt.tail", function() return skin(D.all, V(-7, -0.6, -9.4), V(7, 9.6, -1.6), 0.6, { cuts = { D.floor, function(_, y, z) return z - (50 - 67.5 - 9 * y / (46 * K)) * K end }, specks = { V(0, 4, -1.18) } }) end, YELLOW, { crease = 50 })

		-- sleeves: low bumps like the wings, with gold stripes near the end
		local side = ray(CF(60 * K, 21 * K, -4 * K) * ry(90)) -- x = towards the tail, y = up, middle at { 54, 21 }
		local function units(t) for _, p in t do p[1], p[2] = (p[1] - 54) * K, (p[2] - 21) * K end return t end
		local function sleeve() return units(round({ { 33, 10 }, { 29.5, 16 }, { 29, 22 }, { 32, 27.6 }, { 39, 31.8 }, { 48, 34.4 }, { 56, 35 }, { 62.5, 33.6 }, { 67, 29.6 }, { 68.6, 23.6 }, { 67.6, 17 }, { 64, 11.4 }, { 58, 8 }, { 51, 6.8 }, { 44.5, 6.9 }, { 38.2, 7.8 } }, 3)) end
		local stripes = s:check("count", 2, 3)
		local broad = stripes == 2 and 0.28 or 0.25
		local function stripe(i, y) return ((stripes == 2 and 41 + 7 * (i - 1) or 38 + 6.2 * (i - 1)) + 3 * (1 - ((y / K) / 14) ^ 2) - 54) * K end -- its middle at this height
		local function rings() -- the gold stripes, they go around the edges of the sleeve
			local list, o = {}, sleeve()
			for i = 1, stripes do
				local lines, n = {}, stripes == 2 and 9 or 6
				for _, w in { { -1, -0.3 }, { -1, 0.04 }, { -0.62, 0.1 }, { 0.62, 0.1 }, { 1, 0.04 }, { 1, -0.3 } } do -- lines along the stripe: place across, height over the cloth
					local function at(y) return stripe(i, y) + w[1] * broad end
					local lo, hi = 9, -9
					for k, p in o do -- how far the sleeve goes up and down there
						local q = o[k % #o + 1]
						local a, b = p[1] - at(p[2]), q[1] - at(q[2])
						if (a < 0) ~= (b < 0) then local y = lerp(p[2], q[2], a / (a - b)); lo, hi = min(lo, y), max(hi, y) end
					end
					local t = { { lo - 0.06, 0.02 }, { lo + 0.02, 0.18 }, { lo + 0.15, 0.43 }, { lo + 0.5, 0.6 } }
					for k = 1, n do table.insert(t, { lerp(lo + 0.5, hi - 0.5, k / (n + 1)), 0.6 }) end
					for _, q in { { hi - 0.5, 0.6 }, { hi - 0.15, 0.43 }, { hi - 0.02, 0.18 }, { hi + 0.06, 0.02 } } do table.insert(t, q) end
					for k, q in t do local p, u = hit(jacket, side(at(q[1]), q[1])); t[k] = p + u * (q[2] + w[2]) end
					table.insert(lines, t)
				end
				local rows = {}
				for k = 1, #lines[1] do rows[k] = {}; for j, t in lines do rows[k][j] = t[k] end end
				table.insert(list, G.loft(rows))
			end
			return pairX(G.join(table.unpack(list)))
		end
		local function braid(p, g) -- is there a stripe? And no studs on the inside
			local x, y = -4 * K - p.Z, p.Y - 21 * K
			if p.X * g[1] < 0 then return true end
			for i = 1, stripes do if abs(x - stripe(i, y)) < broad + 0.04 then return true end end
			return false
		end
		studded(duck, stripes == 2 and "capt.sleeves" or "capt.sleeves.fake", function() return specks(pairX(plate(jacket, side, sleeve(), { out = 0.6, edge = 0.5, mid = { -5 * K, 0 }, rings = 5 })), { V(0, 6.25, 0), V(0, 3.4, 4.19) }) end, CLOTH, { crease = 50 }, { off = braid })

		-- collar
		duck:mesh("capt.collar", function()
			local n, base, rows = rough() and 18 or 40, {}, {}
			for i = 1, n do
				local a = 2 * pi * (i - 1) / n
				local d = V(sin(a), 0, cos(a))
				local p, u = hit(D.all, V(0, D.neck, 13 * K) + d * 7, -d)
				base[i] = { p, V(u.X, 0, u.Z).Unit }
			end
			for _, q in { { 49, 0.3 }, { 48.5, 4.4 }, { 50.5, 3.2 }, { 53, 2.5 }, { 55.6, 2.3 }, { 56.4, 1.9 }, { 56.5, 1.3 }, { 55.8, 0.8 }, { 53, 0.3 } } do
				local r = {}
				for i, b in base do r[i] = b[1] + b[2] * q[2] * K + V(0, (q[1] - 54.4) * K, 0) end
				table.insert(rows, r)
			end
			return G.loft(rows, { closed = true })
		end, CLOTH, "Smooth", { crease = 60 })

		-- blue neckerchief: around the collar, down to a knot on the breast, two loose ends
		local mid = V(0, 42 * K, 13 * K)
		local around = function(a, b) local d = V(sin(a) * cos(b), sin(b), cos(a) * cos(b)); return mid + d * 60 * K, -d end
		duck:mesh("capt.scarf", function()
			local t, u = {}, {}
			for _, p in round({ { -180, 24 }, { -130, 24 }, { -100, 22.4 }, { -78, 19 }, { -54, 14 }, { -31, 7.4 }, { -14, 0 }, { 0, -7, true }, { 14, 0 }, { 31, 7.4 }, { 54, 14 }, { 78, 19 }, { 100, 22.4 }, { 130, 24 }, { 180, 24 } }, 4, true) do
				if p[1] < 179.9 then table.insert(t, { rad(p[1]), rad(p[2]) }); table.insert(u, { rad(p[1]), rad(p[2] + 2.2), 0.14 }) end
			end
			local function w(k) return (4 + 1.8 * math.clamp(abs(k - 0.5) * 6, 0, 1)) * K end
			local knot = {}
			for _, p in label(7.2 * K, 6.4 * K, 2.6 * K) do table.insert(knot, { p[1], p[2] + 37.4 * K }) end
			return G.join(ribbon(jacket, around, t, w, 0.16, { flat = true, closed = true }), ribbon(jacket, around, u, function(k) return w(k) * 0.4 end, 0.12, { flat = true, closed = true }), plate(jacket, front, knot, { out = 0.6, edge = 0.42 }))
		end, BLUE, "Smooth", { crease = 60 })
		local joint = CF((hit(jacket, V(0, 37 * K, 60 * K), V(0, 0, -1), 60 * K))) -- the ends hang on the knot
		local ends = duck:limb("Scarf", joint, "turn x -7 4 up; turn z 4 6")
		ends:mesh("capt.ends", function()
			local list = {}
			for _, x in { -1, 1 } do
				local t = {}
				for _, p in { { 0.2, 38 }, { 1.8, 38.4 }, { 4, 36.6 }, { 6.2, 34 }, { 8.2, 31 }, { 9.8, 28.6 }, { 7, 27.8 }, { 3.6, 26.8 }, { 2.6, 30 }, { 1.4, 33.4 }, { 0.2, 36 } } do table.insert(t, { p[1] * x * K, p[2] * K, p[2] < 29 and p[1] ~= 7 or nil }) end
				local fold = {}
				for k = 0, 6 do fold[k + 1] = { x * lerp(1.8, 6.2, k / 6) * K, lerp(35.6, 29.4, k / 6) * K, x > 0 and 0.42 or 0.36 } end
				table.insert(list, plate(jacket, front, round(t, 3), { out = x > 0 and 0.42 or 0.36, deep = -0.06, edge = 0.12, mid = { x * 4 * K, 32 * K } }))
				table.insert(list, ribbon(jacket, front, fold, 0.14, 0.07))
			end
			return G.join(table.unpack(list))
		end, BLUE, "Smooth", { at = joint:Inverse(), crease = 50 })

		-- name strip and shoulder boards
		local board = ray(shoulder)
		duck:mesh("capt.dark", function() return G.join(plate(jacket, ray(strip), label(wide, high, 0.26), { out = 0.14, edge = 0.12, rings = 3 }), pairX(plate(jacket, board, label(17 * K, 9.4 * K, 1.8 * K), { out = 0.2, edge = 0.12, rings = 2 }))) end, DARK, "Smooth", { crease = 50 })
		local name = s:check("label", "DUCKWORTH", "DUCKWROTH")
		duck:mesh(name == "DUCKWORTH" and "capt.name" or "capt.name.fake", function() return letters(jacket, ray(strip), name, 0.8, 0.16, 0.24, 0.1, 0.62) end, GOLD, "Gloss")
		duck:mesh(stripes == 2 and "capt.gold" or "capt.gold.fake", function()
			local list = { rings() }
			for _, y in buttons do -- two rows
				local o = oval(dot, dot, 14)
				for _, p in o do p[1] += bx; p[2] += y end
				table.insert(list, pairX(plate(jacket, front, o, { out = 0.32, edge = 0.18, rings = 1 })))
			end
			local function bar(x) return ribbon(jacket, board, { { x * K, -3.4 * K }, { x * K, 0 }, { x * K, 3.4 * K } }, 0.24, 0.3) end
			table.insert(list, pairX(G.join(bar(2.8), bar(5.8), anchor(jacket, function(a, b) return board(-b - 3 * K, a) end, 6.6 * K, 0.28, 0, 1.3, true))))
			return G.join(table.unpack(list))
		end, GOLD, "Gloss", { crease = 50 })

		-- head
		local head = duck:limb("Head", D.joint, "turn y 5 9")
		local home = { at = D.joint:Inverse(), crease = 50 }
		local capAt = CF(0, 84.6 * K, 4 * K) * rx(-40)
		local function hidden(x, y, z) return (V(x, y, z) - capAt.Position):Dot(capAt.YVector) + 0.35 end -- under the cap
		local face = D.covered(82.6, 1.12)
		studded(head, "capt.head", function() return skin(D.all, V(-5, 8.6, -3.2), V(5, 17.4, 7), 0.5, { cuts = { D.above, hidden }, specks = { V(0, 8.74, 2), V(0, 11.1, 6.98) } }) end, YELLOW, home, { off = function(p) return p.Y < 56.8 * K or hidden(p.X, p.Y, p.Z) > 0.3 - 3.4 * T or face(p) end })
		head:mesh("capt.beak", function() local b = once("capt.lips", function() return beak(D) end); return G.join(b.up, b.low) end, c(240, 98, 10), "Gloss", { at = home.at, crease = 80 })
		head:mesh("capt.mouth", function() return once("capt.lips", function() return beak(D) end).dark end, c(120, 34, 10), "Smooth", home)
		eyes(D, head, home, "capt.eyes", 0, 0, 82.6, 1.12)

		-- the cap, drawn upright and level: x, y, z in percent of the whole height, the band is a circle around 0
		local cap = head:limb("Cap", D.joint:Inverse() * capAt, "slide y 0.4 8 pulse; turn x 4 8 pulse")
		local function top(z) return 12 + 5.6 * math.clamp((z - 4) / 21, 0, 1) ^ 2 end -- the front stands up
		local function crown()
			local n, rows = rough() and 20 or 44, {}
			local function ring(fn) local r = {}; for i = 1, n do local a = 2 * pi * (i - 1) / n; r[i] = fn(sin(a), cos(a)) * T end table.insert(rows, r) end
			local function rim(x, z) return V(22.4 * x * (1 - 0.13 * z), 0, 2.4 + 23.2 * z) end
			ring(function(x, z) return V(x * 16.6, -3.4, z * 16.6) end)
			ring(function(x, z) return V(x * 17.7, -3.2, z * 17.7) end)
			for _, y in { -1, 2.2 } do ring(function(x, z) return V(x * 17.8, y, z * 17.8) end) end
			for _, t in { 0.22, 0.46, 0.7, 0.88 } do ring(function(x, z) local p = rim(x, z); local h = top(p.Z) - 1.5; return V(lerp(x * 17.8, p.X, t ^ 1.15), lerp(2.2, h, t), lerp(z * 17.8, p.Z, t ^ 1.15)) end) end
			for _, q in { { 0, -1.5 }, { -0.35, -0.6 }, { -1.1, -0.1 }, { -2.2, 0 } } do ring(function(x, z) local p = rim(x, z); return V(p.X + x * q[1], top(p.Z) + q[2], p.Z + z * q[1]) end) end
			for _, k in { 0.72, 0.48, 0.24 } do ring(function(x, z) local p = rim(x, z); local r = 2.4 + (p.Z - 2.4) * k; return V(p.X * k, top(r) - 1.3 * (1 - k * k), r) end) end
			return G.loft(rows)
		end
		local badge = CF(0, 8.8 * T, 24 * T) * rx(31) -- the anchor
		studded(cap, "capt.crown", function() return specks(crown(), { V(0, -2.69, -5.03) }) end, CLOTH, { crease = 60 }, { off = function(p) local q = badge:PointToObjectSpace(p) / T; return (q.X / 5.4) ^ 2 + (q.Y / 5.8) ^ 2 < 1 and abs(q.Z) < 4 or p.Y < 2.4 * T end })
		cap:mesh("capt.cord", function() -- double gold cord, two buttons at the ends of the visor
			local list = {}
			for _, y in { 0, 1.55 } do
				local t = { { 17.4, y - 0.8 } }
				for k = 0, 5 do local a = rad(-80 + 32 * k); table.insert(t, { 17.9 + cos(a) * 0.85, y + sin(a) * 0.95 }) end
				table.insert(t, { 17.4, y + 0.8 })
				for _, p in t do p[1] *= T; p[2] *= T end
				table.insert(list, G.lathe(t, { n = 44, closed = true }))
			end
			for _, x in { -1, 1 } do table.insert(list, G.move(G.lathe({ { 0, 0 }, { 2.1 * T, 0 }, { 2.1 * T, 0.8 * T }, { 1.5 * T, 1.5 * T }, { 0, 1.7 * T } }, { n = 16 }), CFrame.Angles(0, rad(56 * x), 0) * CF(0, 0.6 * T, 17.8 * T) * rx(90))) end
			return G.join(table.unpack(list))
		end, GOLD, "Gloss", { crease = 60 })
		cap:mesh("capt.visor", function()
			local rows, n = {}, rough() and 10 or 22
			for i = -n, n do
				local k = i / n * 0.995
				local a = rad(54 * k)
				local e, y0 = 9.2 * (1 - abs(k) ^ 2) ^ 0.6 + 0.4, -0.9 - 1.8 * abs(k) ^ 2.2
				local r = {}
				for j, q in { { -1.6, 0.05 }, { 0.3, -0.04 }, { 0.65, -0.16 }, { 0.93, -0.31 }, { 1, -0.37 }, { 0.95, -0.42 }, { 0.65, -0.25 }, { 0.3, -0.11 }, { -1.6, -0.03 } } do
					local out, y = q[1] < 0 and q[1] or q[1] * e, y0 + q[2] * e - (j >= 6 and 0.75 or j == 5 and 0.4 or 0)
					r[j] = V(sin(a) * (17.4 + out), y, cos(a) * (17.4 + out)) * T
				end
				rows[i + n + 1] = r
			end
			return G.loft(rows)
		end, c(30, 27, 26), "Gloss", { crease = 50, reflect = 0.02 })
		local crooked = s:check("seams", 0, 20)
		cap:mesh(crooked == 0 and "capt.anchor" or "capt.anchor.fake", function() return anchor(solid(once("capt.crownskin", crown)), ray(badge * CF(0, 0, 2)), 10.5 * T, 0.16, crooked, 1.15) end, GOLD, "Gloss", { crease = 50 })
	end)

	------------------------------------------------------------------------------------------------
	-- FLOATY '92: the hard plastic duck that fell off a ship and drifted for years. A boat with a sharp rim, a ball head, bleached by the sun
	local function boat(K) -- percent of the height: s = place from the tip of the beak (0) to the stern (124), y = height
		local D = { K = K }
		local function Z(s) return (62 - s) * K end
		D.Z = Z
		local rungs = {}
		for i, r in { { 3, 28.5, 28.5, 0 }, { 4.4, 19.4, 40, 9.5 }, { 8.7, 11.8, 58, 21.5 }, { 16.4, 6, 74, 34 }, { 27.6, 2.2, 83, 42.5 }, { 43, 0.1, 87, 48 }, { 61.5, -0.6, 88.6, 49.6 }, { 80, 0, 86, 47.8 }, { 92, 1.8, 80, 43.4 }, { 101.4, 4.4, 70, 37 }, { 107.6, 7.4, 61.6, 31, 0.48 }, { 113.8, 12.2, 54, 24, 0.48 }, { 118.9, 18, 46, 16.4 }, { 122.4, 23.6, 38.6, 9.4 }, { 124, 31, 31, 0 } } do
			rungs[i] = { r[2] * K, Z(r[1]), r[3] * K, Z(r[1]), r[4] * K, r[5] or 0.5 }
		end
		D.shell = ladder(rungs, { tip0 = true, tip1 = true, up = 1.35, low = 2.5 })
		function D.deck(x, z) -- the top of the boat: a shallow dish inside the rim, it climbs to the head and to the point at the stern
			local s = 62 - z / K
			x = abs(x) / K
			local r = min(sqrt((x / 48.4) ^ 2 + ((s - 58) / 54) ^ 2), 1)
			local k = math.clamp((sqrt(x * x + (s - 48) ^ 2) - 12) / 34, 0, 1)
			return (38 + 23 * max(1 - sqrt(x * x + (s - 109.6) ^ 2) / 37, 0) ^ 1.4 - 3.4 * (1 - r ^ 6) + 15 * (1 - k * k * (3 - 2 * k)) - 2.5 * max((20 - s) / 17, 0) ^ 1.5) * K
		end
		D.top = function(x, y, z) return (y - D.deck(x, z)) * 0.85 end
		D.floor = function(_, y) return -y end
		-- how far it is from the middle of the deck (s = 52) to the rim, all around
		D.n = rough() and 40 or 80
		D.rim = {}
		for i = 1, D.n do
			local a, lo, hi = 2 * pi * (i - 1) / D.n, 18 * K, 80 * K
			for _ = 1, 18 do
				local m = (lo + hi) / 2
				local x, z = sin(a) * m, Z(52) + cos(a) * m
				if D.shell(x, D.deck(x, z), z) < 0 then lo = m else hi = m end
			end
			D.rim[i] = lo
		end
		function D.on(i, r, up) local a = 2 * pi * (i - 1) / D.n; local x, z = sin(a) * r, Z(52) + cos(a) * r; return V(x, D.deck(x, z) + (up or 0), z) end
		local function neck(a) return (1 / sqrt((sin(a) / 17) ^ 2 + (cos(a) / 21) ^ 2) + 4 * cos(a)) * K end -- the head covers it up to here
		function D.dish(n) -- the mesh of the deck, from under the head to the rim
			local m = { v = {}, f = {} }
			for j = 0, n do for i = 1, D.n do table.insert(m.v, D.on(i, lerp(neck(2 * pi * (i - 1) / D.n), D.rim[i], lerp(-0.12, 1, j / n)))) end end
			for j = 0, n - 1 do for i = 1, D.n do
				local k = i % D.n + 1
				local a, b, d, e = j * D.n + i, j * D.n + k, (j + 1) * D.n + k, (j + 1) * D.n + i
				table.insert(m.f, { a, d, b }); table.insert(m.f, { a, e, d })
			end end
			return m
		end
		function D.place(p) -- where a point of the deck lies: 0 = next to the head, 1 = at the rim, and the angle, 0 = front
			local x, z = p.X, p.Z - Z(52)
			local a = math.atan2(x, z)
			local i = a / (2 * pi) * D.n % D.n
			local far = lerp(D.rim[floor(i) % D.n + 1], D.rim[(floor(i) + 1) % D.n + 1], i % 1)
			return (sqrt(x * x + z * z) - neck(a)) / (far - neck(a)), a
		end
		-- the beak: one flat shelf, as wide as the band on the head. Rows from the tip: s, top, bottom, half width at the top and at the bottom
		D.bill = { { 0.1, 60, 58, 13.2, 13.2 }, { 0.8, 61, 56, 14.4, 14.5 }, { 2.4, 61.9, 54, 14.9, 15.4 }, { 4.8, 63, 52.5, 15, 16.1 }, { 8, 64.6, 51.6, 14.9, 16.8 }, { 11.5, 66.6, 51, 14.8, 17.6 }, { 14.6, 68.6, 50.8, 14.7, 18.2 }, { 17.4, 70.8, 50.8, 14.6, 18.6 }, { 21, 72.4, 51, 14.2, 19 }, { 25, 72, 51.8, 13.4, 18.4 }, { 30, 70, 53, 11, 16.4 } }
		function D.side(s, y) -- half width of the beak, or nil when there is no beak at this height
			for i = 2, #D.bill do
				local a, b = D.bill[i - 1], D.bill[i]
				if s <= b[1] then
					local k, q = max((s - a[1]) / (b[1] - a[1]), 0), {}
					for j = 2, 5 do q[j] = lerp(a[j], b[j], k) end
					if y > q[2] or y < q[3] then return nil end
					return lerp(q[5], q[4], (y - q[3]) / (q[2] - q[3]))
				end
			end
			return nil
		end
		-- the head is a ball, cut by the outline of the side photo: that leaves the flat band from the beak over the top
		local ball = ellipsoid(0, 66 * K, Z(45.7), 27.6 * K, 38 * K, 32.3 * K)
		D.crown = { { 19.6, 77.4 }, { 22.3, 83.4 }, { 26, 89 }, { 30.8, 93.6 }, { 36.2, 97 }, { 42, 99.2 }, { 48.4, 100 }, { 55.4, 99.2 }, { 62.2, 96.4 }, { 68.6, 91.6 }, { 73.6, 85 }, { 76.8, 77.4 } }
		local line = { { 13, 38 }, { 13, 52 }, { 14.2, 63 }, { 16.8, 70.2 } }
		for _, p in D.crown do table.insert(line, p) end
		for _, p in { { 78.6, 69.6 }, { 79, 61 }, { 77, 51 }, { 72, 42 }, { 65, 32 }, { 40, 26 } } do table.insert(line, p) end
		line = round(line, 3)
		D.line = line
		local n, A, B = #line, {}, {}
		for i, p in line do A[i], B[i] = Z(p[1]), p[2] * K end
		local function outline(_, y, z) -- distance to this line, below 0 inside
			local best, inside = 1e9, false
			local za, ya = A[n], B[n]
			for i = 1, n do
				local zb, yb = A[i], B[i]
				local ez, ey = zb - za, yb - ya
				local t = math.clamp(((z - za) * ez + (y - ya) * ey) / (ez * ez + ey * ey + 1e-9), 0, 1)
				local dz, dy = z - za - ez * t, y - ya - ey * t
				best = min(best, dz * dz + dy * dy)
				if (ya > y) ~= (yb > y) and z < za + (y - ya) / (yb - ya) * ez then inside = not inside end
				za, ya = zb, yb
			end
			return inside and -sqrt(best) or sqrt(best)
		end
		D.ball, D.outline = ball, outline
		D.head = function(x, y, z) return max(ball(x, y, z), outline(x, y, z)) end
		function D.edge(s, y, down) -- a place on the ball where the band ends, or a little further down the side
			local a, b = s - 45.7, y - 66
			local k = 1 - (down or 0) / sqrt(a * a + b * b)
			a, b = a * k, b * k
			return V(27.6 * K * sqrt(max(1 - (b / 38) ^ 2 - (a / 32.3) ^ 2, 0)), (66 + b) * K, Z(45.7 + a))
		end
		return D
	end
	-- a soft line through points in space
	local function flow(p, n)
		local t, N = {}, #p
		if rough() then n = max(1, n // 2) end
		for i = 1, N - 1 do
			local b, d = p[i], p[i + 1]
			local a, e = p[i - 1] or 2 * b - d, p[i + 2] or 2 * d - b
			for j = 0, n - 1 do local k = j / n; table.insert(t, 0.5 * (2 * b + (d - a) * k + (2 * a - 5 * b + 4 * d - e) * k * k + (3 * b - a - 3 * d + e) * k * k * k)) end
		end
		table.insert(t, p[N])
		return t
	end

	Items.add("floaty92", { name = "Floaty '92", family = "Ducks", level = "Rare", yaw = 55 }, function(s)
		plain = light(s)
		local PALE, WHITE = c(250, 209, 124), c(240, 240, 242)
		local SKIN = s:check("color", PALE, WHITE)
		local salty = s:check("seams", true, false) -- rough and dull from the salt. A fake is smooth and shiny
		local words = s:check("label", "FLOATY 92", "FLOATY 29")
		local cream = SKIN == PALE
		local LIGHT = cream and c(248, 224, 158) or c(244, 244, 247)
		-- the sun bleached it from above. 0 = yellow like on the first day, 1 = nearly white. A fake is white all over
		local AGE = cream and { { 0, c(240, 170, 58) }, { 0.3, c(246, 192, 84) }, { 0.6, PALE }, { 1, c(251, 224, 152) } } or { { 0, c(228, 228, 234) }, { 0.6, WHITE }, { 1, WHITE } }
		local function age(k, p)
			local n = plain and 6 or 24
			k = floor(math.clamp(k + 0.03 * sin(p.X * 1.3 + p.Z * 0.9) + 0.025 * sin(p.Z * 2.1 - p.X * 0.8 + p.Y), 0, 1) * n + 0.5) / n
			for i = 2, #AGE do local a, b = AGE[i - 1], AGE[i]; if k <= b[1] then return a[2]:Lerp(b[2], (k - a[1]) / (b[1] - a[1])) end end
			return AGE[#AGE][2]
		end
		local LINE, RING, ALL = cream and c(118, 92, 54) or c(150, 150, 158), cream and c(150, 118, 70) or c(168, 168, 176), c(255, 255, 255)
		local WEED, STEM, SHELL, WATER = c(96, 92, 34), c(104, 92, 40), c(226, 204, 160), c(150, 206, 236)
		local mat, bald = salty and "Stud" or "Paint", salty and "Smooth" or "Gloss"
		local dye = cream and "" or ".white" -- other colors in the same shape: that is another drawing
		local cut = (salty and "" or ".new") .. dye -- smooth and shiny, without worn places: the studs are laid out differently (see tiles in whole)
		local K = 0.165
		local D = once("boat", function() return boat(K) end)
		local Z = D.Z
		local duck = s:limb("Duck", CF(), "turn z 3 6; turn x 1.6 6 sine 0.3; slide y 0.2 3 up")

		---------------- where things sit on the skin. There it has no studs, or half of them would look out
		-- round cheeks low on the sides, a small eye above them. Nothing is painted, only dirt sits in the lines
		local spot = hit(D.ball, V(60 * K, 62.5 * K, Z(38.4)), V(-1, 0, 0), 60 * K)
		local out = V(0.93, -0.12, 0.35).Unit
		local across = Vector3.yAxis:Cross(out).Unit
		local cheekAt = CFrame.fromMatrix(spot, across, out:Cross(across), out)
		local eyeAt = CF((hit(D.ball, V(60 * K, 75.4 * K, Z(30)), V(-1, 0, 0), 60 * K))) * ry(48) * rx(-10)
		local browAt = CF((hit(D.ball, V(60 * K, 80 * K, Z(39.4)), V(-1, 0, 0), 60 * K))) * ry(62) * rx(-20)
		local nameAt = CF(-60 * K, 4.1, 2.76) * ry(-90) -- on its right side, like on the photo. It takes the place of 8 x 2 studs
		local cheekWay, eyeWay, browWay, nameWay = ray(cheekAt * CF(0, 0, 2)), ray(eyeAt * CF(0, 0, 2)), ray(browAt * CF(0, 0, 2)), ray(nameAt)
		local brow = bow(0, -5 * K, 7 * K, 6 * K, 112, 40, 7)
		local lines = once("floaty.where", function() -- on the right side: the edge of the band from the tip of the beak over the head, the brow, the root of the beak
			local edge, over, root = { V(14 * K, 61.4 * K, Z(1)), V(14.7 * K, 63.1 * K, Z(4.8)), V(14.7 * K, 64.7 * K, Z(8)), V(14.4 * K, 66.8 * K, Z(11.5)) }, {}, {}
			for _, p in D.line do if p[2] > (p[1] > 50 and 85 or 69) and p[1] > 14 then table.insert(edge, D.edge(p[1], p[2], 4.2 * math.clamp((p[1] - 14) / 9, 0.2, 1) * (1 - math.clamp((p[1] - 50) / 26, 0, 0.9)))) end end
			for i, p in brow do over[i] = hit(D.ball, browWay(p[1], p[2])) end
			for i = 0, 7 do
				local y, lo, hi = lerp(65.6, 53.4, i / 7), 10.4, 30
				for _ = 1, 14 do local m = (lo + hi) / 2; if D.head(D.side(m, y) * K, y * K, Z(m)) > 0 then lo = m else hi = m end end
				table.insert(root, V(D.side(lo, y) * K, y * K, Z(lo)))
			end
			return { edge = edge, over = over, root = root }
		end)
		-- a place on the hull, seen from its middle: a = degrees around, 0 = front
		local function round50(a, y) local d = V(sin(rad(a)), 0, cos(rad(a))); return hit(D.shell, V(0, y * K, Z(50)) + d * 80 * K, -d, 80 * K) end
		local BARNACLES, seat = { { 223, 14, 0.74 }, { 215.5, 21, 0.54 }, { 229.5, 22, 0.46 }, { 139, 15, 0.68 }, { 130.5, 22, 0.5 } }, {} -- degrees around, height, size. Low at the back, away from the leaves
		for i, q in BARNACLES do local p, n = round50(q[1], q[2]); local e = n:Cross(Vector3.zAxis).Unit; seat[i] = CFrame.fromMatrix(p, e, n, e:Cross(n)) end
		-- pale spots, worn smooth by salt and sand: body, side, place, half size. Each takes the place of one or two studs
		local right = function(a, b) return V(60 * K, b, -a), V(-1, 0, 0) end -- a = towards the tail
		local left = function(a, b) return V(-60 * K, b, -a), V(1, 0, 0) end
		local front = function(a, b) return V(a, b, 90 * K), V(0, 0, -1) end
		local back = function(a, b) return V(a, b, -70 * K), V(0, 0, 1) end
		local ONE, TWO = 0.55, 1.03
		local WORN = salty and {
			{ D.shell, left, 6.24, 4.6, TWO, ONE }, { D.shell, left, -4.26, 2.6, ONE, ONE }, { D.shell, right, -4.76, 3.6, TWO, ONE }, { D.shell, right, -0.26, 4.6, ONE, ONE }, { D.shell, right, 2.24, 2.6, TWO, ONE }, { D.shell, right, 6.74, 4.6, ONE, ONE },
			{ D.shell, back, 2.5, 4.6, ONE, ONE }, { D.shell, back, -2, 2.6, TWO, ONE },
			{ D.head, left, -0.75, 13.99, TWO, ONE }, { D.head, left, 0.75, 10.99, ONE, ONE }, { D.head, right, 0.25, 12.99, TWO, ONE }, { D.head, right, -0.25, 9.99, ONE, ONE }, { D.head, front, -1.5, 13.99, ONE, ONE }, { D.head, back, 1.5, 11.99, ONE, ONE },
		} or {}
		local function wear(i, a) return (abs(cos(a)) ^ 3 + abs(sin(a)) ^ 3) ^ (-1 / 3) * (1 + 0.05 * sin(a * 2 + i) + 0.04 * sin(a * 5 + i * 1.7)) end
		local function worn(f, p, g)
			for i, q in WORN do
				local w = q[2]
				if q[1] == f and (w == right and p.X > 0 or w == left and p.X < 0 or w == front and g[3] > 0 or w == back and g[3] < 0) then
					local x, y = (((w == right or w == left) and -p.Z or p.X) - q[3]) / q[5], (p.Y - q[4]) / q[6]
					if sqrt(x * x + y * y) < wear(i, math.atan2(y, x)) then return true end
				end
			end
			return false
		end
		local function inside(at, p, a, b) local q = at:PointToObjectSpace(p); return (q.X / a) ^ 2 + (q.Y / b) ^ 2 < 1 and abs(q.Z) < 4 end
		local function near(line, p, r) -- closer than r to a line in space?
			for i = 2, #line do
				local a, d = line[i - 1], line[i] - line[i - 1]
				if (a + d * math.clamp((p - a):Dot(d) / d:Dot(d), 0, 1) - p).Magnitude < r then return true end
			end
			return false
		end

		---------------- the body
		studded(duck, "floaty.hull" .. cut, function()
			local m = skin(D.shell, V(-8.6, -0.6, -10.8), V(8.6, 10.8, 10.4), 0.56, { cuts = { D.floor, D.top } })
			local f = {}
			for _, t in m.f do local q = (m.v[t[1]] + m.v[t[2]] + m.v[t[3]]) / 3; if D.top(q.X, q.Y, q.Z) < -0.05 then table.insert(f, t) end end -- the deck is drawn by itself
			return specks({ v = m.v, f = f }, { V(0, 16.21, Z(48)) })
		end, ALL, { crease = 40 }, { mat = mat, lone = true, tone = function(p) return age(0.36 + 0.36 * p.Y / 6.2, p) end, off = function(p, g)
			local q = nameAt:PointToObjectSpace(p)
			if p.Y > D.deck(p.X, p.Z) - 0.12 or p.X < 0 and abs(q.X) < 4.1 and abs(q.Y) < 1 then return true end -- rim, name
			for i, b in BARNACLES do if (p - seat[i].Position).Magnitude < b[3] * 1.35 then return true end end
			return worn(D.shell, p, g)
		end })
		-- the dish: bleached at the rim, still yellow next to the head and under the beak, where the sun never came
		studded(duck, "floaty.deck" .. cut, function() return specks(D.dish(11), { V(0, 0.8, Z(50)), V(0, 15.4, Z(46)), V(0, 9.5, 9.755) }) end, ALL, { crease = 60 }, {
			mat = mat,
			off = function(p) return D.place(p) > 0.94 or D.head(p.X, p.Y, p.Z) < 0.05 end,
			tone = function(p)
				local k, a = D.place(p)
				return age((k - 0.08 + 0.07 * sin(3 * a + 0.6) + 0.05 * sin(5 * a + 2) + 0.03 * sin(8 * a) - 0.16 * max(cos(a), 0) ^ 3) * 0.86, p)
			end,
		})
		local function high(p) return age(0.4 + 0.6 * math.clamp((p.Y - 7.2) / 8.6, 0, 1), p) end
		studded(duck, "floaty.head" .. cut, function() return skin(D.ball, V(-5.2, 5.6, -3.4), V(5.2, 17, 9), 0.52, { cuts = { D.outline, function(_, y) return 37 * K - y end }, specks = { V(0, 4.485, 2.6), V(0, 10, 8.254) } }) end, ALL, { crease = 24 }, { mat = mat, lone = true, tone = high, off = function(p, g)
			local q, w = V(abs(p.X), p.Y, p.Z), D.side(62 - p.Z / K, p.Y / K)
			return p.Y < D.deck(p.X, p.Z) + 0.05 or w ~= nil and q.X < w * K + 0.05
				or inside(cheekAt, q, 11.9 * K, 11.9 * K) or inside(eyeAt, q, 5.2 * K, 6.1 * K) or near(lines.edge, q, 0.1) or near(lines.over, q, 0.1) or worn(D.head, p, g)
		end })
		local function hidden(p) return D.head(p.X, p.Y, p.Z) < 0.03 end
		local function beakMesh()
			local rows = {}
			for i, q in D.bill do
				local r, h = {}, q[2] - q[3]
				for _, k in { { 1, 1, 0, 1 }, { -1, 1, 90, 1 }, { -1, -1, 180, 3.4 }, { 1, -1, 270, 3.4 } } do -- round corners, the lower ones rounder
					local e = min(k[4], h * 0.45)
					for j = 0, 3 do
						local a = rad(k[3] + 30 * j)
						local y = (k[2] > 0 and q[2] - e or q[3] + e) + sin(a) * e
						local w = lerp(q[5], q[4], math.clamp((y - q[3]) / h, 0, 1))
						table.insert(r, V((k[1] * (w - e) + cos(a) * e) * K, y * K, Z(q[1])))
					end
				end
				rows[i] = r
			end
			return G.loft(rows)
		end
		studded(duck, "floaty.beak" .. cut, function() return specks(beakMesh(), { V(0, 13.136, 5.08) }) end, ALL, { crease = 40 }, { mat = mat, off = hidden, tone = function(p)
			local s = max(62 - p.Z / K, 0)
			return age(0.42 + 0.5 * math.clamp((p.Y / K - 52) / (min(9 + 0.55 * s, 20)), 0, 1), p) -- the top got the sun
		end })
		studded(duck, "floaty.cheeks" .. cut, function()
			local t = {}
			for i, p in { { 11.2, -3.6 }, { 11.2, -1.5 }, { 10.8, 0.4 }, { 9.6, 2.1 }, { 7.6, 3.5 }, { 4.6, 4.5 }, { 0, 5 } } do t[i] = { p[1] * K, p[2] * K } end
			return specks(pairX(G.move(G.lathe(t, { n = 32 }), CFrame.fromMatrix(spot, across, out, across:Cross(out)))), { V(0, 7.507, 3), V(0, 10, 0.957) })
		end, ALL, { crease = 50 }, { mat = mat, off = hidden, tone = high })

		---------------- rim, eyes, name, dirt
		duck:mesh("floaty.light", function() -- the rim, the eyes, the plate for the name
			local t = {}
			for i = 1, D.n do t[i] = D.on(i, D.rim[i] - 0.05, -0.02) end
			return G.join(
				G.tube(t, 0.17, { n = 8, closed = true }),
				pairX(plate(D.ball, eyeWay, oval(3.7 * K, 4.6 * K, 24, -8), { out = 0.32, edge = 0.4, rings = 1 })),
				plate(D.shell, nameWay, label(8.2, 2, 0.6), { out = 0.1, edge = 0.12, rings = 3 })
			)
		end, LIGHT, bald, { crease = 50 })
		duck:mesh("floaty.lines" .. dye, function()
			local pupil = {}
			for i, p in oval(1.9 * K, 2.5 * K, 16, -8) do pupil[i] = { p[1] - 0.7 * K, p[2] - 0.6 * K } end
			local holes = {}
			for i, q in BARNACLES do holes[i] = G.move(G.lathe({ { q[3] * 0.4, q[3] * 0.4 }, { q[3] * 0.38, q[3] * 0.6 }, { 0, q[3] * 0.6 } }, { n = 10 }), seat[i]) end
			return tint({
				{ G.join(table.unpack(holes)), LINE },
				{ pairX(G.join(
					G.tube(lines.edge, 0.075, { n = 5 }),
					G.tube(lines.root, 0.05, { n = 5 }),
					ribbon(D.ball, eyeWay, bow(0, 0, 4.1 * K, 5 * K, 195, 0, 18), function(k) return 0.08 + 0.34 * sin(k * pi) * k end, 0.12),
					plate(D.ball, eyeWay, pupil, { out = 0.37, edge = 0.08, rings = 1 }),
					ribbon(D.ball, browWay, brow, function(k) return 0.06 + 0.1 * sin(k * pi) end, 0.06)
				)), LINE },
				{ pairX(ribbon(D.ball, cheekWay, bow(0, 0, 11.7 * K, 11.7 * K, 0, 350, 35), 0.1, 0.05, { closed = true })), RING },
			})
		end, ALL, "Smooth")
		duck:mesh(words == "FLOATY 92" and "floaty.name" or "floaty.name.fake", function() return letters(D.shell, nameWay, words, 1.02, 0.25, 0.2, 0.14, 0.8) end, LINE, "Smooth")

		-- years at sea: pale worn spots, pits and scratches
		if salty then
			duck:mesh("floaty.salt", function()
				local list = {}
				for i, q in WORN do
					local t, n = {}, 20
					for k = 1, n do -- an uneven spot
						local a = 2 * pi * (k - 1) / n
						local r = wear(i, a)
						t[k] = { q[3] + cos(a) * r * q[5], q[4] + sin(a) * r * q[6] }
					end
					table.insert(list, plate(q[1], q[2], t, { out = 0.03, deep = 0.12, edge = 0.1, rings = 1 }))
				end
				return G.join(table.unpack(list))
			end, LIGHT, "Smooth", { crease = 50 })
			duck:mesh("floaty.pits", function()
				local m = { v = {}, f = {} }
				local function pit(p, n, r) -- a small dark dent
					local u = n:Cross(abs(n.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis).Unit
					local w, b = n:Cross(u), #m.v
					table.insert(m.v, p + n * 0.05); table.insert(m.v, p - n * 0.1)
					for i = 1, 8 do local a = 2 * pi * i / 8; table.insert(m.v, p + (u * cos(a) + w * sin(a) * 0.82) * r + n * 0.03) end
					for i = 1, 8 do local j = i % 8 + 1; table.insert(m.f, { b + 1, b + 2 + i, b + 2 + j }); table.insert(m.f, { b + 2, b + 2 + j, b + 2 + i }) end
				end
				local bill = solid(beakMesh())
				local above = function(a, b) return V(a, 80 * K, Z(0) - b), V(0, -1, 0) end -- b = s
				for i, q in { { D.shell, left, 20, 18, 7, 6 }, { D.shell, left, 52, 36, 5, 5 }, { D.shell, right, -18, 15, 8, 7 }, { D.shell, right, 25, 25, 7, 6 }, { D.shell, right, -38, 30, 4, 4 }, { D.shell, back, -2, 33, 7, 7 }, { D.shell, back, 20, 14, 5, 5 }, { D.head, left, 3, 78, 6, 5 }, { D.head, left, -12, 93, 4, 3 }, { D.head, right, -2, 75, 7, 6 }, { D.head, front, -3, 85, 4, 4 }, { D.head, front, 9, 93, 4, 3 }, { D.head, back, 3, 78, 8, 8 }, { bill, above, -8.4, 6, 5, 4 } } do
					for k = 1, q[5] do
						local a, r = k * 2.4 + i, q[6] * sqrt(k / q[5])
						local p, n = hit(q[1], q[2]((q[3] + cos(a) * r) * K, (q[4] + sin(a) * r * 0.8) * K))
						pit(p, n, 0.09 + 0.13 * ((k * 0.618 + i * 0.37) % 1) ^ 1.5)
					end
				end
				local list = { m }
				for _, q in { { D.shell, left, { { 20, 10 }, { 27, 11 }, { 33, 14 } } }, { D.shell, right, { { -6, 22 }, { 2, 21 }, { 10, 22.6 } } }, { D.head, right, { { 4, 63 }, { 10, 66 }, { 15, 67 } } }, { D.head, left, { { 5, 63 }, { 9, 66 }, { 11, 71 } } } } do
					local t = {}
					for k, p in q[3] do t[k] = { p[1] * K, p[2] * K } end
					table.insert(list, ribbon(q[1], q[2], round(t, 3, true), function(k) return 0.03 + 0.06 * sin(k * pi) end, 0.03, { deep = 0.05 })) -- a scratch
				end
				return G.join(table.unpack(list))
			end, LINE, "Smooth")
		end

		duck:mesh("floaty.barnacles", function()
			local list = {}
			for i, q in BARNACLES do
				local r, rows = q[3], {}
				for i, w in { { 1.3, -0.25 }, { 1.2, 0.04 }, { 0.94, 0.4 }, { 0.68, 0.76 }, { 0.54, 0.88 }, { 0.42, 0.82 }, { 0.34, 0.4 } } do
					local t = {}
					for k = 1, 24 do local a = 2 * pi * k / 24; local g = r * w[1] * (1 - 0.13 * max(cos(a * 6), 0) * (i < 5 and 1 or 0.4)); t[k] = V(cos(a) * g, w[2] * r, sin(a) * g) end
					rows[i] = t
				end
				table.insert(list, G.move(G.loft(rows), seat[i]))
			end
			return G.join(table.unpack(list))
		end, SHELL, "Smooth", { crease = 30 })

		-- a string of seaweed over the front rim, the leaves hang side by side and sway one after the other
		local leaves = s:check("count", 5, 4)
		local function hang(a, low) local i = (a % 360) / 360 * D.n + 1; return D.on(i, D.rim[floor(i - 0.5) % D.n + 1]).Y / K - (low or 3.2) end -- a little below the rim
		duck:mesh("floaty.string", function()
			local t = {}
			local function deck(list) -- degrees around, 1 = at the rim, height
				for _, p in list do local i = (p[1] % 360) / 360 * D.n + 1; table.insert(t, D.on(i, D.rim[floor(i - 0.5) % D.n + 1] * p[2], p[3])) end
			end
			deck({ { -62, 0.8, 0.1 }, { -57, 0.85, 0.11 }, { -52, 0.89, 0.14 }, { -46.5, 0.94, 0.24 }, { -41.5, 0.99, 0.36 } })
			for _, q in { { -36, 0.6, 0.32 }, { -30, 2.6, 0.2 }, { -20, 3.2, 0.17 }, { -10, 3.2, 0.17 }, { 0, 3.2, 0.17 }, { 10, 3.2, 0.17 }, { 20, 3.2, 0.17 }, { 30, 2.6, 0.2 }, { 36, 0.6, 0.32 } } do
				local p, n = round50(q[1], hang(q[1], q[2]))
				table.insert(t, p + V(n.X, 0, n.Z).Unit * q[3])
			end
			deck({ { 41.5, 0.99, 0.36 }, { 46.5, 0.94, 0.24 }, { 52, 0.88, 0.14 }, { 57, 0.85, 0.11 } })
			return G.tube(flow(t, 4), 0.1, { n = 7 })
		end, STEM, "Smooth", { crease = 60 })
		for i = 1, leaves do
			local a = (i - (leaves + 1) / 2) * (leaves == 5 and 15.7 or 20.5)
			local p, n = round50(a, hang(a))
			n = V(n.X, 0, n.Z).Unit
			local leaf = duck:limb("Leaf" .. i, CFrame.lookAlong(p + n * 0.3, -n), string.format("turn z 7 5 sine %.2f; turn x -4 5 up %.2f", i / leaves, i / leaves))
			leaf:mesh("floaty.leaf", function()
				local rows = {}
				for _, q in { { 0.46, 0.04 }, { 0.36, 0.2 }, { 0.12, 0.33 }, { -0.14, 0.33 }, { -0.4, 0.2 }, { -0.54, 0.14 } } do -- the little float
					local r = {}
					for k, e in { -1, -0.55, -0.16, 0, 0.16, 0.55, 1, 0.55, 0, -0.55 } do r[k] = V(e * q[2], q[1], 0.05 + q[2] * sqrt(1 - e * e) * (k > 7 and -1 or 1)) end
					table.insert(rows, r)
				end
				local n = 20
				for i = 1, n do -- the leaf, its edges are wavy
					local u, r = i / n, {}
					local w = max(0.5 * min(1, u / 0.12) ^ 0.6 * min(1, (1 - u) / 0.3) ^ 0.6, 0.04)
					for k, e in { { -1, 0 }, { -0.55, 0.05 }, { -0.16, 0.06 }, { 0, 0.15 }, { 0.16, 0.06 }, { 0.55, 0.05 }, { 1, 0 }, { 0.55, -0.05 }, { 0, -0.07 }, { -0.55, -0.05 } } do
						local side = e[1] < 0 and 0 or 2.3
						r[k] = V(0.16 * sin(u * 4.4) + e[1] * w * (1 + 0.06 * sin(u * 17 + side)), -0.6 - 3.5 * u, 0.05 + 0.25 * u * u + 0.1 * sin(u * 6) + e[2] * min(w * 2, 1) + 0.3 * w * e[1] * e[1] * sin(u * 19 + side))
					end
					table.insert(rows, r)
				end
				return G.loft(rows)
			end, WEED, "Smooth", { crease = 50, size = V(1, ({ 0.86, 1.1, 0.97, 1.12, 0.9 })[i], 1) })
		end

		-- now and then a drop falls from the beak
		for i, idle in { "frame 4 4 8", "slide y -11 8 pulse; frame 1 10 8" } do
			local drop = duck:limb(i == 1 and "Drip" or "Drop", CF(-6.6 * K, 55.2 * K, Z(1.5)), idle)
			drop:mesh("floaty.drop", function() return G.lathe({ { 0, -0.62 }, { 0.13, -0.6 }, { 0.23, -0.5 }, { 0.26, -0.37 }, { 0.21, -0.2 }, { 0.11, -0.02 }, { 0.04, 0.12 }, { 0, 0.18 } }, { n = 14 }) end, WATER, "Gloss", { t = 0.25, crease = 60 })
		end
	end)

	------------------------------------------------------------------------------------------------
	-- DISCO DUCKY: a bath duck covered with little mirrors, like the ball in a dance hall. The mirrors are its studs
	-- The rows are laid like a craftsman does it: one line around the body, then the next line one mirror further, always on the skin.
	-- A line is half a ring: from the middle of the breast (x = 0) along the right side to the middle of the back (x = 0)
	local function flip(p) return V(-p.X, p.Y, p.Z) end
	local function onto(f, p) return V(settle(f, p.X, p.Y, p.Z)) end
	local function away(f, p) return V((slope(f, p.X, p.Y, p.Z))) end
	local function near(line, p) -- distance to the closest point of a line
		local q, best = V(abs(p.X), p.Y, p.Z), 1e9
		for _, r in line do best = min(best, (r - q).Magnitude) end
		return best
	end
	local function measure(line) local l, all = { 0 }, 0; for i = 2, #line do all += (line[i] - line[i - 1]).Magnitude; l[i] = all end return l, all end
	local function even(line, n) -- the same line with n points at equal distances
		local l, all = measure(line)
		local r, k = { line[1] }, 1
		for i = 2, n - 1 do
			local d = all * (i - 1) / (n - 1)
			while k < #line - 1 and l[k + 1] < d do k += 1 end
			r[i] = line[k]:Lerp(line[k + 1], math.clamp((d - l[k]) / max(l[k + 1] - l[k], 1e-6), 0, 1))
		end
		r[n] = line[#line]
		return r
	end
	local function sides(f, line, i) -- away from the body, up to the next row
		local n = V(slope(f, line[i].X, line[i].Y, line[i].Z))
		local d = (line[i + 1] or flip(line[#line - 1])) - (line[i - 1] or flip(line[2]))
		d = (d - n * d:Dot(n)).Unit
		return n, n:Cross(d)
	end
	local function nextRow(f, line, far) -- far(p) = how far it goes there, below 0 = down
		local N = #line
		for _ = 1, 3 do
			local q = {}
			for i, p in line do local _, up = sides(f, line, i); q[i] = onto(f, p + up * (far(p) / 3)) end
			-- where the left and the right half meet, the line ends
			local e = #q
			while e > 2 and q[e - 1].X <= 1e-3 do e -= 1 end
			local b = e - 1
			while b > 1 and q[b].X > 1e-3 do b -= 1 end
			if e - b < 4 then return nil end
			local t = { V(0, q[b].Y, q[b].Z) }
			for i = b + 1, e - 1 do table.insert(t, q[i]) end
			table.insert(t, V(0, q[e].Y, q[e].Z))
			line = even(t, N)
			for _ = 1, 12 do -- soft bends
				local r = {}
				for i, p in line do r[i] = p:Lerp(((line[i - 1] or flip(line[2])) + (line[i + 1] or flip(line[N - 1]))) / 2, 0.5) end
				line = r
			end
			for i, p in line do line[i] = onto(f, i == 1 and V(0, p.Y, p.Z) or i == N and V(0, p.Y, p.Z) or p) end
		end
		return line
	end
	local function dice(a, b) -- looks random, but is the same every time. 0..1
		local h = bit32.bxor((a * 374761393) % 4294967296, (b * 668265263) % 4294967296)
		h = bit32.bxor(h, bit32.rshift(h, 13))
		h = ((h % 1048576) * 1597334) % 4294967296
		return (bit32.bxor(h, bit32.rshift(h, 15)) % 10007) / 10007
	end
	-- one flat mirror with a narrow slanted edge. c = its corners, counterclockwise from outside. tilt = it sits a tiny bit crooked, so each one shines at another moment
	local function mirror(sets, tone, c, tilt)
		local m, n = Vector3.zero, Vector3.zero
		for _, p in c do m += p / #c end
		for i, p in c do n += (p - m):Cross(c[i % #c + 1] - m) end
		n = n.Unit
		local u = tilt and (n + tilt).Unit or n
		local set = sets[tone]
		if not set then set = { v = {}, f = {} }; sets[tone] = set end
		local b, k = #set.v, #c
		if sets.flat then -- for the shelf copy the face is enough
			for i, p in c do set.v[b + i] = p + n * 0.1; if i > 1 and i < k then table.insert(set.f, { b + 1, b + i, b + i + 1 }) end end
			return m, n
		end
		for i, p in c do
			local q = p - n * ((p - m):Dot(u) / n:Dot(u))
			set.v[b + i], set.v[b + k + i], set.v[b + 2 * k + i] = q - n * 0.22, q + n * 0.06, q + (m - q).Unit * 0.06 + n * 0.1
		end
		for i = 1, k do
			local j = i % k + 1
			for _, r in { 0, k } do table.insert(set.f, { b + r + i, b + r + j, b + r + k + j }); table.insert(set.f, { b + r + i, b + r + k + j, b + r + k + i }) end
			if i > 1 and i < k then table.insert(set.f, { b + 2 * k + 1, b + 2 * k + i, b + 2 * k + j }) end
		end
		return m, n
	end
	-- a row of mirrors along a line. n = how many go around, low, high(p, number) = how far a mirror reaches down and up
	-- pick(middle, normal, number) = its color, nil = no mirror there. o.cut(p) = below 0 the mirror is cut off there
	-- o.seen = list that gets the middle of every mirror. o.warp(way along the line from the front) = the way it gets instead, 0 to half the length
	local function tiles(f, line, n, low, high, gap, sets, pick, o)
		local N = #line
		local len, half = measure(line)
		local function at(a)
			a %= 2 * half
			local left = a > half
			if left then a = 2 * half - a end
			if o and o.warp then a = o.warp(a) end
			local i = 1
			while i < N - 1 and len[i + 1] < a do i += 1 end
			local k = math.clamp((a - len[i]) / max(len[i + 1] - len[i], 1e-6), 0, 1)
			local _, u1 = sides(f, line, i)
			local _, u2 = sides(f, line, i + 1)
			local p = onto(f, line[i]:Lerp(line[i + 1], k))
			local u = u1:Lerp(u2, k)
			local e = V(slope(f, p.X, p.Y, p.Z))
			u = (u - e * u:Dot(e)).Unit
			if left then return flip(p), flip(u) end
			return p, u
		end
		local wide = 2 * half / n
		for j = 1, n do
			local a, w = (j - 1) * wide, (wide - gap) / 2
			local mid = at(a)
			local color = pick(mid, V(slope(f, mid.X, mid.Y, mid.Z)), j)
			if color then
				local p, u = at(a - w)
				local q, v = at(a + w)
				local c, size = { onto(f, p - u * (low(p, j) - gap / 2)), onto(f, q - v * (low(q, j) - gap / 2)), onto(f, q + v * (high(q, j) - gap / 2)), onto(f, p + u * (high(p, j) - gap / 2)) }, 1
				if o and o.cut then
					local t, k = {}, {}
					for i = 1, 4 do k[i] = o.cut(c[i]) end
					for i = 1, 4 do
						local e = i % 4 + 1
						if k[i] >= 0 then table.insert(t, c[i]) end
						if (k[i] >= 0) ~= (k[e] >= 0) then table.insert(t, c[i]:Lerp(c[e], k[i] / (k[i] - k[e]))) end
					end
					c, size = t, 0
					for i = 3, #c do size += (c[i - 1] - c[1]):Cross(c[i] - c[1]).Magnitude / 2 end
				end
				if size > 0.03 then
					local m, e = mirror(sets, color, c, V(dice(j, 3) - 0.5, dice(j, 5) - 0.5, dice(j, 7) - 0.5) * 0.09)
					if o and o.seen then table.insert(o.seen, { m, e }) end
				end
			end
		end
	end
	local function heart(w, h, n) -- outline around 0, 0
		local t = {}
		for i = 1, n do local a = 2 * pi * (i - 1) / n; t[i] = { sin(a) ^ 3 * w / 2, (13 * cos(a) - 5 * cos(2 * a) - 2 * cos(3 * a) - cos(4 * a) + 2.5) * h / 29 } end
		return t
	end
	local function mirrored(K) -- percent of the height: s = place from the tail (0) to the tip of the beak (99), y = height
		local D = { K = K }
		local function Z(s) return (s - 52) * K end
		D.Z = Z
		local function rung(s0, y0, s1, y1, w, m) return { y0 * K, Z(s0), y1 * K, Z(s1), w * K, m or 0.47 } end
		local body = ladder({
			rung(96.7, 28, 96.7, 28, 0), rung(95.6, 19.8, 95.4, 35, 12), rung(92, 13, 92.4, 41.3, 20.4), rung(86.5, 7, 88, 47.2, 27.4), rung(79, 2.8, 82, 51.8, 32.6), rung(70, 0.4, 73.5, 54.4, 36), rung(60, -0.4, 63, 55.4, 37.5), rung(50, -0.2, 53, 55, 37.5),
			rung(40, 1.2, 44, 54, 35.6), rung(31, 3.9, 35.5, 52.9, 32.4), rung(22.5, 8.6, 28.6, 53.2, 28.6), rung(14.6, 15.6, 23.4, 54.8, 24.8), rung(7.8, 24.6, 19.4, 57, 21.4), rung(2.9, 34, 16.6, 59, 18.4), rung(0.2, 43.5, 14.8, 60.9, 15.8),
			rung(0.2, 52, 13.6, 62.3, 13.2), rung(2, 58.4, 12.4, 63.6, 10.2), rung(4.6, 62.2, 10.9, 64.6, 6.6), rung(7.8, 64.8, 7.8, 64.8, 0),
		}, { tip0 = true, tip1 = true, up = 2.35, low = 2.25 })
		local function slice(y, s0, s1, w) return rung(s0, y, s1, y, w, 0.5) end
		local head = ladder({
			slice(46, 47, 79.6, 15.6), slice(50, 45.8, 80.2, 16.6), slice(54, 44.8, 81.4, 17.8), slice(58, 42.9, 82.4, 19.4), slice(61.6, 40.6, 83.2, 20.9), slice(65, 39.2, 84.2, 22), slice(69, 38.3, 85.2, 22.8), slice(73, 38, 85.8, 23.1), slice(77, 38.5, 85.6, 22.8), slice(81, 39.6, 84.6, 21.9),
			slice(85, 41.5, 82.8, 20.4), slice(89, 44.1, 80.1, 18.1), slice(92.5, 46.9, 77.1, 15.3), slice(95.5, 50.1, 73.7, 12), slice(97.8, 53.5, 70.3, 8.6), slice(99.4, 57.2, 66.2, 4.7), slice(100.1, 61.4, 61.4, 0),
		}, { tip1 = true })
		local function all(x, y, z) return melt(body(x, y, z), head(x, y, z), 4 * K) end
		D.body, D.head, D.all, D.neck, D.joint = body, head, all, 62.5, CF(0, 56 * K, Z(60))
		-- beak: a broad flat bill, turned up at the tip
		local low = G.curve({ { 76, 61 }, { 84, 61.5 }, { 88, 63.2 }, { 92, 66.6 }, { 95.5, 71.2 }, { 98, 75.4 }, { 99.6, 77.6 } })
		local top = G.curve({ { 76, 81 }, { 84, 80.2 }, { 88, 79.2 }, { 92, 79 }, { 95.5, 79.6 }, { 98, 80.2 }, { 99.6, 79 } })
		local wide = G.curve({ { 76, 13 }, { 88, 13.2 }, { 92, 13.1 }, { 95.5, 12.4 }, { 98, 10.8 }, { 99.6, 8 } })
		function D.bill(s, a, less) -- a = degrees around, 0 = top, 90 = right
			local b, t, x, y = low(s), top(s), sin(rad(a)), cos(rad(a))
			less = less or 0
			return V(math.sign(x) * abs(x) ^ 0.8 * (wide(s) - less) * K, ((b + t) / 2 + math.sign(y) * abs(y) ^ 0.8 * max((t - b) / 2 - less, 0.1)) * K, Z(s))
		end
		function D.bare(p) -- about how far a point lies outside of the beak
			local s = 52 + p.Z / K
			if s < 76 then return 1 end
			local b, t = low(s), top(s)
			return (((abs(p.X) / K / wide(s)) ^ 2.5 + (abs(p.Y / K - (b + t) / 2) / ((t - b) / 2)) ^ 2.5) ^ 0.4 - 1) * 10 * K
		end
		local laid = false
		function D.lay() -- the rows of mirrors, only needed to draw them
			if laid then return end
			laid = true
			-- the first line of the body: level at the breast, at the back it sweeps up over the tip of the tail
			local line, was = {}, nil
			for _, q in round({ { 112, 22 }, { 97, 21.4 }, { 80, 21 }, { 65, 21 }, { 55, 21.6 }, { 44.7, 23.4 }, { 36, 26 }, { 28.5, 29.5 }, { 20.4, 35.5 }, { 14.5, 42 }, { 10.5, 48.5 }, { 8, 55 }, { 6.9, 61 }, { 6.6, 69 } }, 40, true) do
				local y, z = q[2] * K, Z(q[1])
				local inside = all(0, y, z) < 0
				if inside ~= (was ~= nil and was.on) and was then -- the edge of the outline: x = 0
					local a, b = V(0, was.y, was.z), V(0, y, z)
					for _ = 1, 16 do local m = (a + b) / 2; if (all(0, m.Y, m.Z) < 0) == was.on then a = m else b = m end end
					table.insert(line, (a + b) / 2)
				end
				if inside then table.insert(line, (hit(all, V(8, y, z), V(-1, 0, 0), 8))) end
				was = { on = inside, y = y, z = z }
			end
			line = even(line, 90)
			local ring = {} -- here the collar begins
			for i = 0, 60 do local a = pi * i / 60; ring[i + 1] = onto(all, (hit(body, V(sin(a) * 21 * K, 78 * K, Z(D.neck) + cos(a) * 21 * K), V(0, -1, 0), 10))) end
			D.rows, D.ring = { [0] = line }, ring
			for k = 1, 5 do D.rows[k] = nextRow(all, D.rows[k - 1], function(p) local d = near(ring, p); return d * (1 + (d / K) ^ 2 / 15000) / (6.5 - k) end) end
			for k = -1, -3, -1 do D.rows[k] = nextRow(all, D.rows[k + 1], function() return -6.2 * K end) end
			-- under the last of these lines the rows are level again, cut to fit. below = how far a point lies under it
			local last, ups = D.rows[-3], {}
			for i = 1, #last do local _, up = sides(all, last, i); ups[i] = up end
			function D.below(p)
				local q, best, i = V(abs(p.X), p.Y, p.Z), 1e9, 1
				for k, r in last do local d = (r - q).Magnitude; if d < best then best, i = d, k end end
				return (last[i] - q):Dot(ups[i]) >= 0 and best or -best
			end
			function D.flat(y)
				local t = {}
				for i = 0, 90 do local a = pi * i / 90; local d = V(sin(a), 0, cos(a)); t[i + 1] = hit(all, V(0, y, Z(50)) + d * 9, -d, 9) end
				return t
			end
			local back, floors = {}, { 2.2 * K }
			for i = 0, 100 do back[i + 1] = hit(all, V(0, lerp(2.2, 48, i / 100) * K, Z(50) - 9), Vector3.zAxis, 9) end
			local far, all2 = measure(back)
			for d = 3.1 * K, all2, 3.1 * K do local i = 1; while i < 100 and far[i + 1] < d do i += 1 end; table.insert(floors, lerp(back[i].Y, back[i + 1].Y, (d - far[i]) / (far[i + 1] - far[i]))) end
			D.floors = floors -- edges and middles
			-- the head: level rows
			function D.level(y)
				local t = {}
				for i = 0, 60 do local a = pi * i / 60; local d = V(sin(a), 0, cos(a)); t[i + 1] = hit(head, V(0, y, Z(61.4)) + d * 6, -d, 6) end
				return t
			end
			local side, len = {}, { 0 }
			for i = 0, 160 do local y = lerp(59.8, 100, (i / 160) ^ 0.8) * K; side[i + 1] = hit(head, V(6, y, Z(61.4)), V(-1, 0, 0), 6) end
			len = measure(side)
			D.steps = {}
			for k = 0, 14 do -- edges and middles of 7 rows, by the way along the skin
				local d, i = (len[#len] - 2.9 * K) * k / 14, 1
				while len[i + 1] < d do i += 1 end
				D.steps[k] = lerp(side[i].Y, side[i + 1].Y, (d - len[i]) / (len[i + 1] - len[i]))
			end
			D.pole = hit(head, V(6, D.steps[14], Z(61.4)), V(-1, 0, 0), 6).X -- how far the last row is away from the middle of the crown
		end
		return D
	end

	Items.add("discoducky", { name = "Disco Ducky", family = "Ducks", level = "Epic", yaw = 0 }, function(s)
		plain = light(s)
		local PINK, LENS = s:check("color", c(255, 84, 164), c(226, 40, 50)), s:check("color", c(150, 22, 92), c(120, 12, 24))
		local words = s:check("label", "DISCO DUCKY", "DISKO DUCKY")
		local plates = s:check("count", 8, 7)
		local jump = s:check("seams", 0, 0.5) -- two rows jump up by half a mirror, four mirrors long, and down again
		-- color and how much of the sky it shows. The colors are a little warm, because the light in the shade is blue
		local TONES = { { c(226, 222, 214), 0.22 }, { c(172, 164, 148), 0.15 }, { c(124, 110, 92), 0.12 }, { c(58, 43, 31), 0.06 }, { c(172, 190, 202), 0.14 }, { c(228, 178, 194), 0.1 } }
		if plain then for _, q in TONES do q[1] = Color3.new(q[1].R - 0.022, q[1].G, min(q[1].B + 0.032, 0.9)) end end -- the light copies reflect less of the sky, so they get its blue as paint
		local DARK, STAGE, STEEL = c(98, 94, 91), c(46, 48, 86), c(150, 146, 140)
		local K, H = 0.165, 2.2
		local D = once("mirrored", function() return mirrored(K) end)
		local Z, GAP = D.Z, 0.1
		local mark = plain and ".plain" or "" -- the shelf copy gets simple mirrors, under other names
		-- what a mirror shows: the bright floor when it looks down, at eye level a dark room, above it the grey ceiling. That is why the dark ones sit in belts
		local function tone(row, own)
			return function(p, n, j)
				local e, a = math.deg(math.asin(n.Y)), math.atan2(n.X, n.Z)
				local d = dice(row + 40, j)
				if dice(j + 90, row + 21) < 0.05 then return own end
				local v = (e > 50 and 0.56 or e > 20 and 0.6 or e > -9 and 0.34 or e > -45 and 0.86 or 0.62) + (d - 0.5) * 0.62 + 0.12 * sin(a * 3 + row * 1.7)
				return v > 0.68 and 1 or v > 0.42 and 2 or v > 0.2 and 3 or 4
			end
		end
		local function bodyTiles()
			return once("disco.tiles" .. jump .. mark, function()
				D.lay()
				local sets, seen = { flat = plain }, {}
				local function lowest(pick) return function(p, e, j) return p.Y > 2.4 * K and pick(p, e, j) or nil end end
				-- a fake has a field of rows on each side that sits half a mirror too high. It ends at two upright planes, FROM and TO = their angles around the middle of the body
				local FROM, TO = rad(28), rad(92)
				local function turned(p) return math.atan2(abs(p.X), p.Z - Z(62)) end
				local function field(p) return min(turned(p) - FROM, TO - turned(p)) * V(p.X, 0, p.Z - Z(62)).Magnitude end -- how far a point lies inside of it
				local function fit(line, n) -- the mirrors of a row make a little room, so that a gap falls on each plane and no mirror has to be cut there
					local len, half = measure(line)
					local wide, stops = 2 * half / n, { { 0, 0 } }
					for _, a in { FROM, TO } do
						local i = 1
						while turned(line[i + 1]) < a do i += 1 end
						local d = lerp(len[i], len[i + 1], (a - turned(line[i])) / (turned(line[i + 1]) - turned(line[i])))
						table.insert(stops, { (floor(d / wide) + 0.5) * wide, d })
					end
					table.insert(stops, { half, half })
					return G.curve(stops)
				end
				for k = -3, 5 do
					local line, up, down = D.rows[k], D.rows[k + 1], D.rows[k - 1]
					local _, half = measure(line)
					local both = jump > 0 and k >= 0 and k <= 3
					for pass = 0, both and 1 or 0 do -- first the level rows around the field, then the raised ones in it
						local function lift(q) return pass == 1 and q >= 0 and q <= 2 and jump or 0 end -- of the line above row q
						-- seven rows with the same number of mirrors, so the gaps run on from row to row
						tiles(D.all, line, k < 4 and 44 or 4 * floor(half / (2 * 6.2 * K) + 0.5), function(p) return down and near(down, p) * (0.5 - lift(k - 1)) or 3.1 * K end, function(p) return up and near(up, p) * (0.5 + lift(k)) or near(D.ring, p) end, GAP, sets, lowest(tone(k, 5)),
							{ seen = seen, cut = both and function(p) return (pass == 1 and 1 or -1) * field(p) - GAP / 2 end or nil, warp = both and fit(line, 44) or nil })
					end
				end
				for r = 1, (#D.floors - 1) // 2 do
					local low, line, high = D.flat(D.floors[2 * r - 1]), D.flat(D.floors[2 * r]), D.flat(D.floors[2 * r + 1])
					local _, half = measure(line)
					tiles(D.all, line, 2 * floor(half / (6.2 * K) + 0.5), function(p) return near(low, p) end, function(p) return near(high, p) end, GAP, sets, tone(r + 50, 5), { cut = function(p) return D.below(p) - 3.1 * K - GAP / 2 end })
				end
				return { sets, seen }
			end)
		end
		-- the mirror closest to a place (percent): there a star flashes up. The running game lays no mirrors, it takes place and direction from this table: the real duck, the fake one
		local STARS = {
			[3] = { { V(4.9501, 5.5736, 5.1132), V(0.79189, 0.19678, 0.57809) }, { V(4.9525, 6.0803, 4.8808), V(0.7918, 0.31847, 0.52117) } },
			[6] = { { V(1.8865, 9.6696, -7.3542), V(0.72073, 0.61451, -0.32082) }, { V(1.8722, 9.6857, -7.3573), V(0.7155, 0.61963, -0.32268) } },
			[9] = { { V(-6.1855, 4.6465, 0.7657), V(-0.99889, 0.04705, 0.00275) }, { V(-6.1843, 4.6209, 1.0108), V(-0.99887, 0.04349, 0.01938) } },
			[1] = { { V(3.7261, 11.5039, 1.6122), V(0.99336, -0.11503, -0.00038) } }, [11] = { { V(-2.7644, 14.7118, 0.7701), V(-0.78301, 0.56781, -0.25393) } },
		}
		local function glint(laid, nr, x, y, z)
			local at = STARS[nr][jump > 0 and 2 or 1] or STARS[nr][1]
			if not Shapes.known("disco.star") then -- while building: look for it, and tell when the table is not right any more
				local best, found = 1e9, nil
				for _, q in laid()[2] do local d = (q[1] - V(x * K, y * K, Z(z))).Magnitude; if d < best then best, found = d, q end end
				if not plain and (found[1] - at[1]).Magnitude > 0.01 then warn(string.format("Disco Ducky: write a new place for star %d into STARS (fake: %s): V(%.4f, %.4f, %.4f), V(%.5f, %.5f, %.5f)", nr, tostring(jump > 0), found[1].X, found[1].Y, found[1].Z, found[2].X, found[2].Y, found[2].Z)) end
				at = found
			end
			return CFrame.lookAlong(at[1] + at[2] * 0.2, -at[2])
		end
		local function headTiles()
			return once("disco.crown" .. mark, function()
				D.lay()
				local sets, seen = { flat = plain }, {}
				for r = 1, 7 do
					local line, low, high, pick = D.level(D.steps[2 * r - 1]), D.level(D.steps[2 * r - 2]), D.level(D.steps[2 * r]), tone(r + 20, 6)
					local _, half = measure(line)
					tiles(D.head, line, max(4 * floor(half / (2 * 6.2 * K) + 0.5), 8), function(p) return near(low, p) end, function(p) return near(high, p) end, GAP, sets, pick, { seen = seen, cut = function(p) return D.bare(p) - 0.04 end })
				end
				for i = 1, 4 do -- the crown: four mirrors that meet in a point
					local t = {}
					local r = D.pole - GAP / 2
					for k, q in { { GAP / 2, GAP / 2 }, { GAP / 2, r }, { r * 0.73, r * 0.73 }, { r, GAP / 2 } } do
						local p = CF(0, 0, Z(61.4)) * ry(90 * i + 22.5) * V(q[1], 108 * K, q[2])
						p = hit(D.head, p, V(0, -1, 0))
						t[k] = p + V(0, 0.09 * (1 - sqrt(q[1] ^ 2 + q[2] ^ 2) / D.pole), 0)
					end
					mirror(sets, ({ 1, 2, 1, 3 })[i], t)
				end
				-- beak: three rings of 12 and a blunt tip
				local pick = tone(57, 6)
				local function show(t, j) mirror(sets, type(j) == "number" and pick(t[1], (t[3] - t[1]):Cross(t[4] - t[2]).Unit, j) or j[1], t) end
				local rings = { 82, 87.4, 92.6, 97.5 }
				local function bend(a) return 1.2 * (1 - abs(sin(rad(a))) ^ 1.6) end -- the tip is round, seen from above too
				for r = 1, 3 do
					local s0, s1 = rings[r] + 0.3, rings[r + 1] - 0.3
					local mid, deg = {}, {}
					for i = 0, 120 do mid[i + 1] = D.bill((s0 + s1) / 2, i * 3) end
					local len, all = measure(mid)
					local function angle(d)
						d %= all
						local i = 1
						while len[i + 1] < d do i += 1 end
						return (i - 1 + (d - len[i]) / (len[i + 1] - len[i])) * 3
					end
					for j = 1, 12 do
						local a, b = angle((j - 1.5) * all / 12 + GAP / 2), angle((j - 0.5) * all / 12 - GAP / 2)
						local e, g = s1 + (r == 3 and bend(a) or 0), s1 + (r == 3 and bend(b) or 0)
						show({ D.bill(s0, a), D.bill(e, a), D.bill(g, b), D.bill(s0, b) }, j + r * 12)
					end
				end
				for j = 1, 4 do
					local x0, x1 = (j - 3) * 0.47 + 0.03, (j - 2) * 0.47 - 0.03
					local function tip(x, up) local a = math.deg(math.asin(abs(x) ^ 1.25)); return D.bill(97.4 + bend(a), math.sign(x) * (up and a or 180 - a), 0.3) end
					show({ tip(x0), tip(x1), tip(x1, true), tip(x0, true) }, { j % 3 == 1 and 2 or 1 })
				end
				return { sets, seen }
			end)
		end

		-- the stage stands still, the words on it too
		local R = 8.6
		s:cyl(0, 0, 0, 2 * R, H - 0.3, STAGE, "Paint")
		local function drumSkin(x, y, z) return max(sqrt(x * x + z * z) - R, abs(y - 0.95) - 0.95) end
		s:mesh("disco.plate", function() return plate(drumSkin, drum(R, 0.95), label(13.2, 1.5, 0.5), { out = 0.1, edge = 0.12, rings = 5 }) end, c(28, 29, 56), "Gloss", { crease = 50 })
		s:mesh(words == "DISCO DUCKY" and "disco.name" or "disco.name.fake", function() return letters(drumSkin, drum(R, 0.95), words, 1.06, 0.2, 0.26, 0.26, 0.9) end, c(255, 84, 164), "Smooth")
		s:mesh("disco.rim", function() local t = {}; for i = 1, 14 do local a = 2 * pi * i / 14; t[i] = { R - 0.02 + cos(a) * 0.17, H - 0.32 + sin(a) * 0.17 } end return G.lathe(t, { n = 60, closed = true }) end, STEEL, "Chrome", { crease = 60 })
		-- spots of light wander over the stage
		local spots = s:limb("Spots", CF(0, H - 0.3, 0), "spin y 8")
		spots:mesh("disco.spots", function()
			local list = {}
			for i = 1, 14 do
				local a, r, w = 2 * pi * (i + 0.5 * dice(i, 11)) / 14, 5.9 + 1.9 * dice(i, 5), 0.3 + 0.16 * dice(i, 9)
				list[i] = G.move(G.extrude({ { -w, -w * 0.75 }, { w * 0.9, -w }, { w * 1.1, w * 0.8 }, { -w * 0.8, w } }, 0.05, { up = true }), CF(sin(a) * r, 0, cos(a) * r) * ry(math.deg(a) + 30 * dice(i, 2)))
			end
			return G.join(table.unpack(list))
		end, c(190, 184, 160), "Neon")

		local duck = s:limb("Duck", CF(0, H, 0) * ry(-52), "spin y 16")
		duck:cyl(0, -0.3, 0, 8.4, 0.3, c(26, 27, 52), "Gloss")
		duck:mesh("disco.body", function() return once("disco.body", function() return skin(function(x, y, z) return D.all(x, y, z) + 0.1 end, V(-6.8, -0.8, -9.2), V(6.8, 10.4, 8.2), 0.8, { cuts = { function(_, y) return y - 57 * K end } }) end) end, DARK, "Smooth", { crease = 50 })
		for i = 1, 5 do duck:mesh("disco.b" .. i .. (jump > 0 and ".fake" or "") .. mark, function() return bodyTiles()[1][i] end, TONES[i][1], "Chrome", { crease = 25, reflect = TONES[i][2] }) end
		-- a collar of big mirrors where head and body meet
		duck:cyl(0, 51 * K, Z(D.neck), 40.6 * K, 8.6 * K, c(44, 42, 48), "Smooth")
		duck:mesh(plates == 8 and "disco.collar" or "disco.collar.fake", function() return G.spin(G.move(G.extrude(G.roundRect(11.8 * K, 5.4 * K, 0.08, 2), 0.24, { bevel = 0.06 }), CF(0, 56.3 * K, 20.7 * K)), 8, "y", function(i) return plates == 8 or i < 8 end) end, TONES[1][1], "Chrome", { at = CF(0, 0, Z(D.neck)), crease = 25, reflect = 0.2 }) -- on the fake one place stays empty
		local function flash(sub, at, nr) -- a mirror catches the light: a short star
			sub:limb("Flash" .. nr, at, "frame " .. nr .. " 12 2.4"):mesh("disco.star", function() return G.join(G.extrude(G.star(4, 1.2, 0.16), 0.06), G.extrude(G.star(4, 0.55, 0.14, 45), 0.09)) end, c(226, 218, 190), "Neon")
		end
		for i, q in { { 3, 30, 36, 80 }, { 6, 13, 56, 8 }, { 9, -36, 25, 56 } } do flash(duck, glint(bodyTiles, q[1], q[2], q[3], q[4]), q[1]) end

		local head = duck:limb("Head", D.joint, "turn x 2 2.4 up")
		local home = D.joint:Inverse()
		head:mesh("disco.head", function()
			return once("disco.head", function()
				local rows = {}
				for i, q in { 78, 84, 88, 92, 95, 96.4, 97 } do rows[i] = {}; for k = 1, 24 do rows[i][k] = D.bill(q, -15 * k, 0.8) end end
				return G.join(skin(function(x, y, z) return D.all(x, y, z) + 0.1 end, V(-4, 8.6, -2.8), V(4, 16.8, 6), 0.8, { cuts = { function(_, y) return 56 * K - y end } }), G.loft(rows))
			end)
		end, DARK, "Smooth", { at = home, crease = 50 })
		for _, i in { 1, 2, 3, 4, 6 } do head:mesh("disco.h" .. i .. mark, function() return headTiles()[1][i] end, TONES[i][1], "Chrome", { at = home, crease = 25, reflect = TONES[i][2] }) end
		for i, q in { { 1, 22, 72, 64 }, { 11, -14, 90, 56 } } do flash(head, home * glint(headTiles, q[1], q[2], q[3], q[4]), q[1]) end

		-- party glasses: two hearts, bent around the face, the arms lie on the head
		local function wrap(x, y, d) local q, r = x / 36, 36 * K; return V(sin(q) * (r + d), y * K, Z(86.6) - r + cos(q) * (r + d)) end -- d = units in front of it
		head:mesh("disco.glasses", function()
			local rim, arm = {}, {}
			for i, p in heart(21.4, 17, 44) do rim[i] = wrap(16 + p[1], 80.4 + p[2], 0.1) end
			arm = { wrap(26.2, 84.6, 0), wrap(28.4, 84.4, -0.35) }
			for _, q in { { 80, 84 }, { 92, 84 }, { 104, 83.6 }, { 116, 82.8 }, { 127, 81.2 }, { 136, 78.6 }, { 142, 75 } } do
				local d = V(sin(rad(q[1])), 0, cos(rad(q[1])))
				local p, n = hit(D.head, V(0, q[2] * K, Z(61.4)) + d * 6, -d, 6)
				table.insert(arm, p + n * 0.36)
			end
			local shine = {}
			for i, q in { { 9.6, 85.6, 5.4, 0.42 }, { 13, 86.4, 7.4, 0.24 } } do shine[i] = G.tube({ wrap(q[1] + 1.4, q[2], 0.2), wrap(q[1] + 1.4 + q[3] * 0.3, q[2] - q[3] * 0.5, 0.26), wrap(q[1] + 1.4 + q[3] * 0.6, q[2] - q[3], 0.24) }, q[4] * 0.5, { n = 6 }) end
			local half = G.join(G.tube(rim, 0.25, { n = 8, closed = true }), G.tube(flow(arm, 3), 0.17, { n = 7, flat = 1.4 }), table.unpack(shine))
			local bridge = {}
			for i = -3, 3 do bridge[i + 4] = wrap(i * 2.2, 84.6 + 1.2 * (1 - (i / 3) ^ 2), 0.12) end
			return G.join(half, mirrorX(half), G.tube(bridge, 0.24, { n = 8 }))
		end, PINK, "Gloss", { at = home, crease = 60 })
		head:mesh("disco.lens", function()
			local m, rows = { v = { wrap(16, 80.4, 0.22) }, f = {} }, {}
			for r = 1, 4 do rows[r] = {}; for i, p in heart(21.4, 17, 44) do table.insert(m.v, wrap(16 + p[1] * r / 4, 80.4 + p[2] * r / 4, 0.22 - 0.16 * (r / 4) ^ 2)); rows[r][i] = #m.v end end
			for i = 1, 44 do
				local j = i % 44 + 1
				table.insert(m.f, { 1, rows[1][j], rows[1][i] })
				for r = 1, 3 do table.insert(m.f, { rows[r][i], rows[r][j], rows[r + 1][j] }); table.insert(m.f, { rows[r][i], rows[r + 1][j], rows[r + 1][i] }) end
			end
			local back = { v = {}, f = {} } -- the back of the glass
			for i, p in m.v do back.v[i] = p - V(0, 0, 0.12) end
			for i, t in m.f do back.f[i] = { t[1], t[3], t[2] } end
			local one = { v = {}, f = {} }
			for _, q in { m, back } do local k = #one.v; for _, p in q.v do table.insert(one.v, p) end for _, t in q.f do table.insert(one.f, { t[1] + k, t[2] + k, t[3] + k }) end end
			local two = G.scale(one, -1, 1, 1)
			local k = #one.v
			for _, p in two.v do table.insert(one.v, p) end
			for _, t in two.f do table.insert(one.f, { t[1] + k, t[2] + k, t[3] + k }) end
			return one
		end, LENS, "Gloss", { at = home, crease = 60, t = not plain and 0.25 or nil }) -- in the light copies not see-through: one part less, and the far copy (one single part) keeps its lenses
	end)
end
