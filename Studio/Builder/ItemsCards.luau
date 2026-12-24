--[[
	REAL OR FAKE - collectibles: trading cards in clear cases, after photos of real cards (References/Item Photos, brief.md in each folder)
	Loaded by Collection.luau: require(...)(Items). How it works: HOW TO BUILD ITEMS.md

	Only the way such a card is laid out comes from the photos. All creatures, names, signs and pictures are our own.
	A card is drawn on a flat field: middle at 0, 0, x right, y up, the paper is at z = 0, everything stands out towards +Z.
	Tools at the top: smooth (soft closed line), puff (a cushion with that outline), patch (a colored field that lies on a puff), ball (eye),
	letters (raised letters and numbers), encase (stand, clear case, label plate, card back).
]]
return function(Items)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local rad, sin, cos, pi, abs, sqrt, min, max, floor, clamp = math.rad, math.sin, math.cos, math.pi, math.abs, math.sqrt, math.min, math.max, math.floor, math.clamp
	local ALL = c(255, 255, 255) -- for shapes with several colors: every piece brings its own
	local INK, NIGHT, NAVY, CREAM = c(20, 21, 26), c(36, 38, 46), c(30, 34, 74), c(234, 226, 204)
	local GOLD, DEEP, SHADE = c(216, 160, 40), c(170, 116, 22), c(104, 68, 20)
	local STEEL, SILVER = c(142, 147, 156), c(172, 177, 185)

	---------------------------------------------------------------- tools
	local plain = false -- true while the light shelf copy is drawn (Bake.luau). Every item sets it first: plain = s.rec ~= nil
	local function few(n, least) return plain and least or n end
	local function tint(list, crease) -- several pieces with their own colors in one shape: { { mesh, color or function(i), crease }, ... }
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		for _, q in list do
			local v, f, corner = require(script.Parent.Shapes).prepare(q[1], q[3] or crease or 40)
			local first = #out.v
			for _, p in v do table.insert(out.v, p) end
			for i, t in f do
				table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, corner[i])
				table.insert(out.c, type(q[2]) == "function" and q[2](i, #f) or q[2])
			end
		end
		return out
	end
	local function join(list) return G.join(table.unpack(list)) end
	local function outline(w, h, r, n) -- rectangle with round corners around 0, 0
		n = few(n or 5, 2)
		local t = {}
		for i, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do for _, p in G.arc(q[1] * (w / 2 - r), q[2] * (h / 2 - r), r, (i - 1) * 90, i * 90, n) do table.insert(t, p) end end
		return t
	end
	local function plate(points, h, b) -- flat outline with thickness: back at z = 0 (open), front at z = h, b = slanted edge
		local m = G.extrude(points, h * 2, { bevel = b })
		local f = {}
		for _, t in m.f do if m.v[t[1]].Z > 0 or m.v[t[2]].Z > 0 or m.v[t[3]].Z > 0 then table.insert(f, t) end end
		local v = {}
		for i, p in m.v do v[i] = V(p.X, p.Y, max(p.Z, 0)) end
		return { v = v, f = f }
	end
	local function tile(x0, y0, x1, y1, d) -- a little block without a back
		return { v = { V(x0, y0, 0), V(x1, y0, 0), V(x1, y1, 0), V(x0, y1, 0), V(x0, y0, d), V(x1, y0, d), V(x1, y1, d), V(x0, y1, d) },
			f = { { 5, 6, 7 }, { 5, 7, 8 }, { 1, 2, 6 }, { 1, 6, 5 }, { 2, 3, 7 }, { 2, 7, 6 }, { 3, 4, 8 }, { 3, 8, 7 }, { 4, 1, 5 }, { 4, 5, 8 } } }
	end
	local function smooth(pts, n) -- soft closed line through points { x, y }, n steps between two points
		local t, N = {}, #pts
		n = few(n or 3, 2)
		for i = 1, N do
			local a, b, q, d = pts[(i - 2) % N + 1], pts[i], pts[i % N + 1], pts[(i + 1) % N + 1]
			for k = 0, n - 1 do
				local u = k / n
				local u2, u3 = u * u, u * u * u
				local function f(j) return 0.5 * (2 * b[j] + (q[j] - a[j]) * u + (2 * a[j] - 5 * b[j] + 4 * q[j] - d[j]) * u2 + (3 * b[j] - a[j] - 3 * q[j] + d[j]) * u3) end
				table.insert(t, { f(1), f(2) })
			end
		end
		return t
	end
	local function mirror(pts) -- right half from bottom to top -> the whole line
		local t = {}
		for _, p in pts do table.insert(t, p) end
		for i = #pts, 1, -1 do if abs(pts[i][1]) > 1e-3 then table.insert(t, { -pts[i][1], pts[i][2] }) end end
		return t
	end
	local function oval(x, y, w, h, n, turn) local t = {}; n = few(n or 20, 10); for i = 0, n - 1 do local a = 2 * pi * i / n; local p, q = cos(a) * w / 2, sin(a) * h / 2; local k = rad(turn or 0); t[i + 1] = { x + p * cos(k) - q * sin(k), y + p * sin(k) + q * cos(k) } end; return t end
	local function middle(line) local x, y = 0, 0; for _, p in line do x += p[1]; y += p[2] end; return x / #line, y / #line end
	-- a cushion with this outline: back at z = 0 (open), highest point h in the middle. o = { p = 2.4 steeper edge, mid = { x, y }, rows }
	-- gives back the mesh and z(x, y), the height of the cushion at a place
	local function puff(line, h, o)
		o = o or {}
		local rows, p, n = few(o.rows or 5, 3), o.p or 2.4, #line
		local mx, my = middle(line)
		if o.mid then mx, my = o.mid[1], o.mid[2] end
		local m = { v = {}, f = {} }
		for i = 0, rows - 1 do
			local q = rad(90 * i / rows)
			local k, z = cos(q) ^ (2 / p), sin(q) ^ (2 / p) * h
			for _, a in line do table.insert(m.v, V(mx + (a[1] - mx) * k, my + (a[2] - my) * k, z)) end
		end
		table.insert(m.v, V(mx, my, h))
		for i = 0, rows - 2 do for k = 1, n do
			local j = k % n + 1
			table.insert(m.f, { i * n + k, i * n + j, (i + 1) * n + j }); table.insert(m.f, { i * n + k, (i + 1) * n + j, (i + 1) * n + k })
		end end
		for k = 1, n do table.insert(m.f, { (rows - 1) * n + k, (rows - 1) * n + k % n + 1, rows * n + 1 }) end
		local function height(x, y)
			local dx, dy = x - mx, y - my
			if dx * dx + dy * dy < 1e-6 then return h end
			local best = 1e9 -- how far the edge is in this direction, in lengths of (dx, dy)
			for k = 1, n do
				local a, b = line[k], line[k % n + 1]
				local ex, ey, ax, ay = b[1] - a[1], b[2] - a[2], a[1] - mx, a[2] - my
				local det = dx * -ey + dy * ex
				if abs(det) > 1e-9 then
					local t, u = (ax * -ey + ay * ex) / det, (dx * ay - dy * ax) / det
					if t > 0 and u >= -1e-6 and u <= 1.000001 and t < best then best = t end
				end
			end
			local k = 1 / best
			return k >= 1 and 0 or h * (1 - k ^ p) ^ (1 / p)
		end
		return m, height
	end
	-- a colored field that lies on a puff: line = its outline, z = height function, lift = how much it stands out, dome = extra in the middle
	local function patch(line, z, lift, dome, rows)
		local n = #line
		rows = few(rows or 3, 2)
		local mx, my = middle(line)
		local m = { v = {}, f = {} }
		for i = 0, rows do
			local k = i == 0 and 1 or 1 - (i - 1) / rows
			for _, a in line do
				local x, y = mx + (a[1] - mx) * k, my + (a[2] - my) * k
				table.insert(m.v, V(x, y, z(x, y) + (i == 0 and -0.12 or lift + (dome or 0) * (1 - k * k))))
			end
		end
		table.insert(m.v, V(mx, my, z(mx, my) + lift + (dome or 0)))
		for i = 0, rows - 1 do for k = 1, n do
			local j = k % n + 1
			table.insert(m.f, { i * n + k, i * n + j, (i + 1) * n + j }); table.insert(m.f, { i * n + k, (i + 1) * n + j, (i + 1) * n + k })
		end end
		for k = 1, n do table.insert(m.f, { rows * n + k, rows * n + k % n + 1, (rows + 1) * n + 1 }) end
		return m
	end
	-- a piece of a ball around 0, 0, 0 that looks towards +Z: R = radius of the ball, a = how far down it goes in degrees (90 = half a ball)
	local function cap(R, a, n, rows)
		n, rows = few(n or 18, 10), few(rows or 4, 2)
		local m = { v = { V(0, 0, R) }, f = {} }
		for i = 1, rows do local q = rad(a * i / rows); for k = 0, n - 1 do local w = 2 * pi * k / n; table.insert(m.v, V(cos(w) * sin(q) * R, sin(w) * sin(q) * R, cos(q) * R)) end end
		for k = 1, n do table.insert(m.f, { 1, 1 + k, 1 + k % n + 1 }) end
		for i = 0, rows - 2 do for k = 1, n do local j = k % n + 1; table.insert(m.f, { 1 + i * n + k, 1 + (i + 1) * n + k, 1 + (i + 1) * n + j }); table.insert(m.f, { 1 + i * n + k, 1 + (i + 1) * n + j, 1 + i * n + j }) end end
		return m
	end
	-- a flat band along points { x, y }, with sharp corners. w = width, d = height above z = 0
	local function band(pts, w, d)
		local n = #pts
		local closed = pts[1][1] == pts[n][1] and pts[1][2] == pts[n][2]
		if closed then n -= 1 end
		local P = {}
		for i = 1, n do P[i] = Vector2.new(pts[i][1], pts[i][2]) end
		local m = { v = {}, f = {} }
		for i = 1, n do
			local a, b = P[i - 1] or closed and P[n], P[i + 1] or closed and P[1]
			local d1, d2 = a and (P[i] - a).Unit, b and (b - P[i]).Unit
			local n1 = d1 and Vector2.new(-d1.Y, d1.X) or Vector2.new(-d2.Y, d2.X)
			local n2 = d2 and Vector2.new(-d2.Y, d2.X) or n1
			local mid = (n1 + n2).Magnitude > 0.05 and (n1 + n2).Unit or n1
			local far = min(1 / max(mid:Dot(n1), 0.2), 1.7) * w / 2
			local p = P[i]
			if not closed and i == 1 then p -= d2 * w / 2 elseif not closed and i == n then p += d1 * w / 2 end
			for _, q in { p + mid * far, p - mid * far } do table.insert(m.v, V(q.X, q.Y, 0)); table.insert(m.v, V(q.X, q.Y, d)) end
		end
		local function quad(a, b, e, g) table.insert(m.f, { a, b, e }); table.insert(m.f, { a, e, g }) end
		for i = 1, closed and n or n - 1 do
			local a, b = (i - 1) * 4, (i % n) * 4
			quad(a + 4, b + 4, b + 2, a + 2); quad(a + 3, b + 3, b + 4, a + 4); quad(b + 1, a + 1, a + 2, b + 2)
		end
		if not closed then local b = (n - 1) * 4; quad(1, 3, 4, 2); quad(b + 3, b + 1, b + 2, b + 4) end
		return m
	end
	local RING = { { 1.1, 0 }, { 0, 1.1 }, { 0, 4.9 }, { 1.1, 6 }, { 2.9, 6 }, { 4, 4.9 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 } }
	local STROKES = { -- capital letters and numbers on a field 4 wide, 6 high
		A = { { { 0, 0 }, { 2, 6 }, { 4, 0 } }, { { 0.9, 1.9 }, { 3.1, 1.9 } } }, B = { { { 0, 0 }, { 0, 6 }, { 3.1, 6 }, { 4, 5.2 }, { 4, 3.9 }, { 3.2, 3.1 }, { 0, 3.1 } }, { { 3.2, 3.1 }, { 4, 2.3 }, { 4, 0.8 }, { 3.1, 0 }, { 0, 0 } } },
		C = { { { 4, 4.9 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 4.9 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 } } }, D = { { { 0, 0 }, { 0, 6 }, { 2.6, 6 }, { 4, 4.6 }, { 4, 1.4 }, { 2.6, 0 }, { 0, 0 } } },
		E = { { { 3.7, 6 }, { 0, 6 }, { 0, 0 }, { 3.7, 0 } }, { { 0, 3 }, { 3.1, 3 } } }, F = { { { 3.7, 6 }, { 0, 6 }, { 0, 0 } }, { { 0, 3 }, { 3.1, 3 } } }, G = { { { 4, 4.9 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 4.9 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 2.8 }, { 2.3, 2.8 } } },
		H = { { { 0, 0 }, { 0, 6 } }, { { 4, 0 }, { 4, 6 } }, { { 0, 3 }, { 4, 3 } } }, I = { { { 0, 0 }, { 0, 6 } } }, K = { { { 0, 0 }, { 0, 6 } }, { { 3.9, 6 }, { 0.3, 2.6 } }, { { 1.5, 3.7 }, { 4, 0 } } },
		L = { { { 0, 6 }, { 0, 0 }, { 3.6, 0 } } }, M = { { { 0, 0 }, { 0, 6 }, { 2.4, 2.2 }, { 4.8, 6 }, { 4.8, 0 } } }, N = { { { 0, 0 }, { 0, 6 }, { 4, 0 }, { 4, 6 } } }, O = { RING },
		P = { { { 0, 0 }, { 0, 6 }, { 3, 6 }, { 4, 5 }, { 4, 3.6 }, { 3, 2.6 }, { 0, 2.6 } } }, R = { { { 0, 0 }, { 0, 6 }, { 3, 6 }, { 4, 5 }, { 4, 3.7 }, { 3, 2.7 }, { 0, 2.7 } }, { { 1.9, 2.7 }, { 4, 0 } } },
		S = { { { 4, 5 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 5 }, { 0, 4 }, { 1.1, 3.2 }, { 2.9, 2.8 }, { 4, 2 }, { 4, 1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 1 } } }, T = { { { 0, 6 }, { 4, 6 } }, { { 2, 6 }, { 2, 0 } } },
		U = { { { 0, 6 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 6 } } }, W = { { { 0, 6 }, { 1.1, 0 }, { 2.6, 4 }, { 4.1, 0 }, { 5.2, 6 } } }, Z = { { { 0, 6 }, { 4, 6 }, { 0, 0 }, { 4, 0 } } },
		["0"] = { RING }, ["1"] = { { { 0, 4.7 }, { 1.5, 6 }, { 1.5, 0 } } }, ["2"] = { { { 0, 4.9 }, { 1.1, 6 }, { 2.9, 6 }, { 4, 4.9 }, { 4, 3.8 }, { 0, 0 }, { 4, 0 } } }, ["3"] = { { { 0.2, 6 }, { 3.9, 6 }, { 2.1, 3.7 }, { 3, 3.6 }, { 4, 2.6 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 1 } } },
		["4"] = { { { 3, 0 }, { 3, 6 }, { 0, 1.9 }, { 4.2, 1.9 } } }, ["5"] = { { { 3.8, 6 }, { 0.4, 6 }, { 0.2, 3.4 }, { 2.8, 3.6 }, { 4, 2.5 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 0.9 } } }, ["6"] = { { { 3.4, 6 }, { 1.2, 4.8 }, { 0, 2.8 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 2.4 }, { 2.9, 3.5 }, { 1.1, 3.5 }, { 0.1, 2.6 } } },
		["8"] = { { { 1.1, 3.2 }, { 0.2, 4.1 }, { 0.2, 5.1 }, { 1.1, 6 }, { 2.9, 6 }, { 3.8, 5.1 }, { 3.8, 4.1 }, { 2.9, 3.2 }, { 1.1, 3.2 } }, { { 1.1, 3.2 }, { 0, 2.1 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 2.1 }, { 2.9, 3.2 }, { 1.1, 3.2 } } },
		["9"] = { { { 0.6, 0 }, { 2.8, 1.2 }, { 4, 3.2 }, { 4, 4.9 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 4.9 }, { 0, 3.6 }, { 1.1, 2.5 }, { 2.9, 2.5 }, { 3.9, 3.4 } } }, ["%"] = { RING, { { 1.05, 1.5 }, { 2.95, 4.5 } } }, -- % = a zero with a slash
		["."] = { { { 0, 0 }, { 0, 0.1 } } },
	}
	local WIDE = { I = 0, M = 4.8, W = 5.2, ["1"] = 1.5, ["."] = 0, [" "] = 1.6, L = 3.6, E = 3.7, F = 3.7 }
	-- raised letters as one mesh, middle at 0, 0. h = height, o = { bold = 1.2 stroke, gap = 1 between letters, depth = 0.1, left = true: begins at 0, color }
	local function letters(str, h, o)
		o = o or {}
		local bold, gap = o.bold or 1.2, o.gap or 1
		local k = h / (6 + bold)
		local total = -gap
		for i = 1, #str do total += (WIDE[string.sub(str, i, i)] or 4) + bold + gap end
		local x, list = o.left and bold / 2 or -total / 2 + bold / 2, {}
		for i = 1, #str do
			local ch = string.sub(str, i, i)
			for j, line in ch == " " and {} or STROKES[ch] or error("no letter " .. ch) do
				local pts = {}
				for q, p in line do pts[q] = { (x + p[1]) * k, (p[2] - 3) * k } end
				table.insert(list, band(pts, bold * k, (o.depth or 0.1) - 0.004 * j))
			end
			x += (WIDE[ch] or 4) + bold + gap
		end
		return join(list), total * k
	end
	local function star(r, h, x, y, turn, points, inner) return G.move(plate(G.star(points or 5, r, r * (inner or 0.45), 90 + (turn or 0)), h or 0.1), CF(x or 0, y or 0, 0)) end
	local function gemstar(r, h, x, y, turn, points, inner) -- a star with a ridge: every tip has two sides
		local line = G.star(points or 5, r, r * (inner or 0.45), 90 + (turn or 0))
		local m = { v = { V(0, 0, h) }, f = {} }
		for _, p in line do table.insert(m.v, V(p[1], p[2], 0)) end
		for k = 1, #line do table.insert(m.f, { 1, 1 + k, 1 + k % #line + 1 }) end
		return G.move(m, CF(x or 0, y or 0, 0))
	end
	local function coin(r, h, x, y, n) return G.move(plate(G.circle(r, few(n or 20, 10)), h, min(h * 0.4, 0.05)), CF(x or 0, y or 0, 0)) end
	local function line(x0, x1, y, w, h) return tile(x0, y - w / 2, x1, y + w / 2, h or 0.06) end
	local function curve(pts, n) -- soft open line through points { x, y }
		local t, N = {}, #pts
		n = few(n or 6, 3)
		for i = 1, N - 1 do
			local a, b, q, d = pts[max(i - 1, 1)], pts[i], pts[i + 1], pts[min(i + 2, N)]
			for k = 0, n - 1 do
				local u = k / n
				local u2, u3 = u * u, u * u * u
				local function f(j) return 0.5 * (2 * b[j] + (q[j] - a[j]) * u + (2 * a[j] - 5 * b[j] + 4 * q[j] - d[j]) * u2 + (3 * b[j] - a[j] - 3 * q[j] + d[j]) * u3) end
				table.insert(t, { f(1), f(2) })
			end
		end
		table.insert(t, { pts[N][1], pts[N][2] })
		return t
	end
	local function some(i, k) return (sin(i * 12.9898 + (k or 0) * 78.233) * 43758.5453) % 1 end -- looks random, but is the same every time
	local function shifted(pts, x, y, k, turn) -- outline moved, k = bigger or smaller, turn in degrees
		local t, a = {}, rad(turn or 0)
		k = k or 1
		for i, p in pts do t[i] = { x + (p[1] * cos(a) - p[2] * sin(a)) * k, y + (p[1] * sin(a) + p[2] * cos(a)) * k } end
		return t
	end
	local function dropline(r, x, y) -- water drop, tip up
		local t, n = {}, few(8, 5)
		for i = 0, n do local a = rad(-90 + 128 * i / n); table.insert(t, { i == 0 and 0 or cos(a) * 0.8, sin(a) * 0.8 - 0.22 }) end
		table.insert(t, { 0, 1.12 })
		return shifted(mirror(t), x or 0, y or 0, r)
	end
	local function flameline(r, x, y) return shifted(mirror({ { 0, -1 }, { 0.6, -0.86 }, { 0.95, -0.35 }, { 0.84, 0.52 }, { 0.46, 0.02 }, { 0, 1.12 } }), x or 0, y or 0, r) end -- our camp fire: three tongues
	local function raised(m, z) return G.move(m, CF(0, 0, z)) end

	---------------------------------------------------------------- the clear case with its stand. Gives back the builder of the card front and of the card back
	local W, H = 13, 18.1 -- the card
	local CW, CH = 16.4, 27.2 -- the case
	-- o = { border, radius, label, icon = function() -> list for tint, grade, plate = color of the label plate, frame = its edge, back = color, sign = function(back) }
	local function encase(s, o)
		s:mesh("card.foot", function() return G.move(G.join(G.extrude(outline(13.4, 7.2, 1.2), 1.0, { bevel = 0.14 })), CF(0, 0.5, 0.3) * rx(-90)) end, NIGHT, "Stud", { crease = 40 })
		for _, z in { 2.75, -1.95 } do s:box(0, 0.9, z, 11.4, 1.1, 0.8, NIGHT, "Stud", { bump = 0.5 }) end
		local b = s:turn(CF(0, 0.92, 0.1) * rx(-6))
		-- clear plastic: thick rim, thin sheet around card and label, white edge lines
		b:mesh("card.rim", function() return G.frame(outline(CW, CH, 1.5), outline(CW - 2.3, CH - 2.3, 0.5), 3.5, { bevel = 0.24 }) end, c(196, 216, 236), "Paint", { at = CF(0, CH / 2, 0.45), t = 0.42 })
		b:part(CF(0, CH / 2, -0.4), CW - 1.6, CH - 1.6, 0.3, c(206, 222, 238), "Smooth", { t = 0.66 })
		b:mesh("card.edges", function()
			local t = {}
			for _, z in { 2.17, -1.27 } do
				table.insert(t, G.move(G.frame(outline(CW - 0.5, CH - 0.5, 1.25), outline(CW - 0.72, CH - 0.72, 1.14), 0.1), CF(0, 0, z)))
				table.insert(t, G.move(G.frame(outline(CW - 2.0, CH - 2.0, 0.65), outline(CW - 2.22, CH - 2.22, 0.54), 0.1), CF(0, 0, z)))
			end
			for _, y in { 6.98, 6.2 } do table.insert(t, G.move(G.cube(11.4, 0.1, 0.12), CF(0, y, -0.2))) end
			return join(t)
		end, c(240, 245, 250), "Smooth", { at = CF(0, CH / 2, 0) })
		b:limb("Shine", CF(0, CH / 2, 2.24), "slide x 5.6 9"):mesh("card.shine", function() return join({ G.extrude({ { -1.6, -12.2 }, { -0.4, -12.2 }, { 1.6, 12.2 }, { 0.4, 12.2 } }, 0.05), G.extrude({ { -0.1, -12.2 }, { 0.2, -12.2 }, { 2.2, 12.2 }, { 1.9, 12.2 } }, 0.05) }) end, c(255, 255, 255), "Smooth", { t = 0.8 })
		-- label plate: sign, name, grade
		local L = b:turn(CF(0, 23.15, 0.75))
		L:mesh("card.plate", function() return tint({ { G.extrude(outline(13.1, 5.0, 0.35), 1.1, { bevel = 0.08 }), ALL } }) end, o.frame or NAVY, "Gloss")
		L:part(CF(0, 0, 0.56), 12.5, 4.4, 0.16, o.plate or CREAM, "Stud", { bump = 0.5 })
		L:part(CF(0, 0, -0.62), 12.5, 4.4, 0.16, o.plate or CREAM, "Stud", { bump = 0.5 })

		L:mesh("card.name." .. o.label, function()
			local rows, t, room = string.split(o.label, " "), {}, 7.2
			for i, word in rows do
				local m, wide = letters(word, #rows > 1 and 1.35 or #word > 6 and 1.45 or 1.7, { bold = 1.75, gap = 1.25, depth = 0.14, left = true })
				local k = min(room / wide, 1)
				table.insert(t, G.move(G.scale(m, k, max(k, 0.74), 1), CF(-3.6 + (room - wide * k) / 2, #rows > 1 and 1.05 - (i - 1) * 1.62 or 0.55, 0)))
			end
			return join(t)
		end, o.ink or NAVY, "Smooth", { at = CF(0, 0, 0.64) })
		if not string.find(o.label, " ") then L:mesh("card.lines", function() return join({ line(-3.3, 1.9, -0.95, 0.24), line(-3.3, 0.7, -1.5, 0.24) }) end, o.dim or c(132, 134, 150), "Smooth", { at = CF(0, 0, 0.64) }) end
		L:mesh("card.sign." .. (o.id or o.label), o.icon, ALL, "Gloss", { at = CF(-4.95, 0, 0.64) })
		L:mesh("card.gradebox", function() return plate(outline(1.9, 3.4, 0.3), 0.1) end, o.box or NAVY, "Smooth", { at = CF(5.1, 0, 0.64) })
		L:mesh("card.grade." .. o.grade, function() return (letters(o.grade, #o.grade > 1 and 1.15 or 1.7, { bold = 1.6, depth = 0.1 })) end, c(240, 236, 224), "Smooth", { at = CF(5.1, 0.35, 0.74) })
		L:mesh("card.gradestar", function() return join({ star(0.26, 0.06, -0.55, 0), star(0.26, 0.06, 0, 0), star(0.26, 0.06, 0.55, 0) }) end, GOLD, "Gloss", { at = CF(5.1, -1.15, 0.74) })
		L:mesh("card.barcode", function() -- bars on the back
			local t = {}
			local x = -2.6
			for i = 1, few(22, 9) do local w = 0.08 + 0.07 * ((i * 7) % 3); table.insert(t, tile(x, -0.7, x + w, 0.7, 0.05)); x += w + 0.08 + 0.05 * ((i * 5) % 3) end
			return join(t)
		end, o.ink or INK, "Smooth", { at = CF(2.0, 0.2, -0.7) * ry(180) })
		-- the card: border color goes through, paper sheet in front
		local at = CF(0, 10.65, 0)
		local r = o.radius or 0.55
		b:mesh("card.card" .. floor(r * 100), function() return G.extrude(outline(W, H, r, 7), 0.8, { bevel = 0.1 }) end, o.border, "Gloss", { at = at * CF(0, 0, -0.4) })
		local back = b:turn(at * CF(0, 0, -0.8) * ry(180))
		return b:turn(at), back, b
	end
	Items.card = { smooth = smooth, puff = puff, patch = patch, cap = cap, band = band, letters = letters, tint = tint, plate = plate, outline = outline }

	---------------------------------------------------------------- the paper of a monster card: picture frame, gold bar, two rows, small signs. o = { body, text, line, bar, art = { x, y, w, h } }
	local ART = { x = 0, y = 3.2, w = 10.5, h = 7.6 }
	local function paper(k, o)
		k:part(CF(0, 0, 0.02), W - 1.15, H - 1.15, 0.12, o.body, "Stud", { bump = 0.5 })
		k:mesh("card.artframe", function()
			local a, i = outline(ART.w + 0.8, ART.h + 0.8, 0.12, 2), outline(ART.w, ART.h, 0.04, 2)
			return G.frame(a, i, 0.6, { bevel = 0.14 })
		end, o.frame or GOLD, "Gloss", { at = CF(ART.x, ART.y, 0.3) })
		if o.bar then
			k:mesh("card.bar", function() return tint({ { plate(outline(9.5, 0.62, 0.1), 0.16, 0.05), ALL }, { G.move(plate(outline(0.5, 0.62, 0.1), 0.2, 0.05), CF(-4.6, 0, 0)), c(150, 150, 150) }, { G.move(plate(outline(0.5, 0.62, 0.1), 0.2, 0.05), CF(4.6, 0, 0)), c(150, 150, 150) }, { line(-3.4, 3.4, 0.0, 0.14, 0.2), c(110, 90, 60) } }) end, o.bar, "Gloss", { at = CF(0, -1.12, 0.06) })
		end
		k:mesh("card.rules", function() return join({ line(-5.6, 5.6, -3.86, 0.12, 0.05), line(-5.6, 5.6, -6.02, 0.12, 0.05) }) end, o.line or INK, "Smooth", { at = CF(0, 0, 0.08) })
		k:mesh("card.box", function() return G.frame(outline(11.2, 1.06, 0.1, 2), outline(10.96, 0.82, 0.04, 2), 0.1) end, o.frame or GOLD, "Gloss", { at = CF(0, -7.74, 0.12) })
		k:mesh("card.small", function()
			local t = {}
			for _, q in { { -5.1, 4.6, -7.55 }, { -5.1, 2.2, -7.92 }, { -5.3, -3.6, -6.32 }, { 3.3, 5.3, -6.32 } } do table.insert(t, line(q[1], q[2], q[3], 0.13, 0.05)) end
			return join(t)
		end, o.text, "Smooth", { at = CF(0, 0, 0.08) })
	end

	---------------------------------------------------------------- WINKLO: our one-eyed pink monster. Stands on y = 0, about 6.6 high, looks towards +Z
	local PINK, ROSE, SUN = c(246, 84, 128), c(196, 44, 92), c(248, 196, 44)
	local BODY = mirror({ { 0, 0.1 }, { 1.9, 0.25 }, { 3.0, 1.35 }, { 3.2, 2.9 }, { 2.7, 4.4 }, { 1.5, 5.4 }, { 0, 5.65 } })
	local function winklo(b, o)
		o = o or {}
		local small = o.k or 1
		local size = V(small, small, small)
		local function big(cf) return CF(cf.Position * small) * cf.Rotation end
		local function put(q, name, draw, col, mat, at) q:mesh(name, draw, col, mat, { crease = 60, size = size, at = big(at or CF()) }) end
		local FAT = 1.4
		local function wearing() local _, z = puff(smooth(BODY, 3), FAT, { mid = { 0, 2.8 } }); return z end
		put(b, "winklo.ears", function()
			local t = {}
			for _, q in { 1, -1 } do
				local ear = smooth({ { q * 0.95, 4.7 }, { q * 1.25, 6.0 }, { q * 1.95, 6.75 }, { q * 2.7, 6.3 }, { q * 2.85, 5.1 }, { q * 2.4, 4.0 } }, 3)
				local inner = smooth({ { q * 1.45, 5.0 }, { q * 1.6, 5.8 }, { q * 2.0, 6.25 }, { q * 2.4, 5.95 }, { q * 2.4, 5.1 } }, 3)
				local m, z = puff(ear, 0.95)
				table.insert(t, { m, PINK, 60 }); table.insert(t, { patch(inner, z, 0.05, 0.02), ROSE, 60 })
			end
			return tint(t)
		end, ALL, "Stud")
		put(b, "winklo.body", function() return (puff(smooth(BODY, 3), FAT, { mid = { 0, 2.8 }, rows = 7 })) end, PINK, "Stud")
		put(b, "winklo.belly", function() return patch(smooth(mirror({ { 0, 0.12 }, { 1.25, 0.3 }, { 1.75, 0.95 }, { 1.1, 1.45 }, { 0, 1.5 } }), 3), wearing(), 0.07, 0.05) end, SUN, "Stud")
		put(b, "winklo.feet", function()
			local t = {}
			for _, q in { 1, -1 } do table.insert(t, (puff(smooth({ { q * 0.5, 0 }, { q * 0.45, 0.55 }, { q * 1.3, 0.95 }, { q * 2.3, 0.7 }, { q * 2.55, 0.05 }, { q * 1.5, -0.12 } }, 3), 1.75, { p = 3 }))) end
			return join(t)
		end, SUN, "Stud")
		-- mouth with two small fangs
		put(b, "winklo.mouth", function()
			local z = wearing()
			return tint({
				{ patch(smooth({ { -1.35, 2.45 }, { 0, 2.12 }, { 1.35, 2.45 }, { 0.95, 1.85 }, { 0, 1.6 }, { -0.95, 1.85 } }, 3), z, 0.05), c(74, 12, 34), 60 },
				{ patch(smooth({ { -0.5, 1.82 }, { 0, 1.98 }, { 0.5, 1.82 }, { 0, 1.66 } }, 3), z, 0.1), c(238, 96, 110), 60 },
				{ patch({ { -0.95, 2.3 }, { -0.42, 2.18 }, { -0.62, 1.8 } }, z, 0.12), c(246, 244, 236), 30 }, { patch({ { 0.42, 2.18 }, { 0.95, 2.3 }, { 0.62, 1.8 } }, z, 0.12), c(246, 244, 236), 30 },
			})
		end, ALL, "Smooth")
		-- the big eye: a real ball with a lid that closes when it winks
		local eye = CF(0, 3.88, wearing()(0, 3.88) - 0.68)
		put(b, "winklo.eye" .. (o.id or ""), function()
			local look = ry(o.look or 0) * rx(o.up or 4)
			return tint({ { cap(1.32, 100, 24, 7), c(246, 246, 240), 60 }, { G.move(cap(1.345, 38, 22, 3), look), c(30, 150, 176), 60 }, { G.move(cap(1.365, 22, 18, 2), look), INK, 60 }, { G.move(cap(1.385, 7.5, 10, 1), look * ry(14) * rx(-15)), c(255, 255, 255), 60 },
				{ G.move(cap(1.43, 90, 22, 5), rx(133)), ROSE, 60 } }) -- lower lid, it stays
		end, ALL, "Gloss", eye)
		put(b:limb("Lid", big(eye), "turn x 80 " .. (o.wink or "4.5 pulse 0.2")), "winklo.lid", function() -- with a dark line at the edge, so a closed eye does not look like a nose
			local n, edge = few(22, 12), { v = {}, f = {} }
			for _, a in { 82, 92 } do for i = 0, n - 1 do local q, w = rad(a), 2 * pi * i / n; table.insert(edge.v, V(cos(w) * sin(q) * 1.5, sin(w) * sin(q) * 1.5, cos(q) * 1.5)) end end
			for i = 1, n do local j = i % n + 1; table.insert(edge.f, { i, n + i, n + j }); table.insert(edge.f, { i, n + j, j }) end
			return tint({ { G.move(cap(1.46, 90, 22, 5), rx(-128)), ROSE, 60 }, { G.move(edge, rx(-128)), c(74, 12, 40), 60 } })
		end, ALL, "Smooth")
		-- arms
		local function arm(name, q, joint, line, idle)
			put(b:limb(name, big(joint), idle), "winklo." .. string.lower(name), function()
				local t = {}
				for i, p in line do t[i] = { p[1] * q, p[2] } end
				return (puff(smooth(t, 3), 1.0, { p = 2.6 }))
			end, PINK, "Stud")
		end
		if not o.noarms then
			arm("Wave", 1, CF(2.75, 2.5, 0.5), { { -0.3, -0.35 }, { 0.5, 0.1 }, { 1.15, 1.2 }, { 1.75, 1.5 }, { 1.85, 0.9 }, { 1.3, -0.1 }, { 0.4, -0.75 } }, "turn z 13 2.6")
			arm("Rest", -1, CF(-2.75, 2.5, 0.5), { { -0.3, 0.45 }, { 0.6, 0.1 }, { 1.2, -0.85 }, { 1.0, -1.55 }, { 0.5, -1.4 }, { 0.2, -0.7 }, { -0.4, -0.4 } }, "turn z 5 5.2 sine 0.3")
		end
	end

	local function seriesback(back)
		back:part(CF(0, 0, 0.03), W - 1.15, H - 1.15, 0.12, c(28, 58, 150), "Stud", { bump = 0.5 })
		back:mesh("winklo.backstar", function()
			return tint({ { G.move(G.lathe({ { 4.6, 0 }, { 4.6, 0.2 }, { 4.2, 0.24 }, { 0, 0.24 } }, { n = few(36, 16) }), rx(90)), c(48, 96, 200) }, { G.move(gemstar(3.9, 0.7), CF(0, 0, 0.24)), c(248, 200, 50), 20 }, { G.move(G.frame(outline(10.6, 15.6, 0.5), outline(10.2, 15.2, 0.3), 0.12), CF(0, 0, 0.05)), c(248, 200, 50) } })
		end, ALL, "Gloss", { at = CF(0, 0, 0.08) })
	end

	Items.add("winklo", { name = "Winklo", family = "Cards", level = "Common", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local stars = s:check("count", 3, 2)
		local POWER = s:check("color", c(214, 28, 36), c(30, 30, 36))
		local label = s:check("label", "WINKLO", "WINKL%")
		local blurry = s:check("seams", false, true)
		local TEXT = c(52, 52, 84)
		local k, back = encase(s, { border = c(244, 200, 30), label = label, id = "winklo", grade = "9", icon = function() return tint({ { coin(1.0, 0.08, 0, 0, 24), PINK }, { G.move(gemstar(0.78, 0.2, 0, 0), CF(0, 0, 0.08)), c(252, 214, 70) } }) end })
		paper(k, { body = c(244, 222, 128), text = TEXT, bar = c(206, 150, 40) })
		k:mesh("winklo.name" .. label, function() return (letters(label, 0.84, { bold = 1.5, left = true, depth = 0.12 })) end, NAVY, "Smooth", { at = CF(-5.6, 7.95, 0.08) })
		k:mesh("winklo.power", function() return (letters("40", 0.84, { bold = 1.5, left = true, depth = 0.12 })) end, POWER, "Smooth", { at = CF(2.95, 7.95, 0.08) })
		local function sign(x, y, r) return { coin(r, 0.12, x, y, 20), c(250, 196, 40) }, { G.move(star(r * 0.72, 0.05, x, y), CF(0, 0, 0.12)), c(126, 74, 12) } end
		k:mesh("winklo.signs", function() local a, b = sign(5.1, 7.95, 0.46); local d, e = sign(-4.95, -4.95, 0.62); local f, g = sign(-3.5, -4.95, 0.62); return tint({ a, b, d, e, f, g }) end, ALL, "Gloss", { at = CF(0, 0, 0.08) })
		-- upper row: three gold stars that pop one after the other
		for i = 1, stars do
			k:limb("Star" .. i, CF(-5.0 + (i - 1) * 1.45, -2.5, 0.1), "turn z 14 4.5 pulse " .. (1 - i * 0.07)):mesh("winklo.goldstar", function() return gemstar(0.76, 0.3) end, c(232, 164, 26), "Gloss", { crease = 20 })
		end
		k:mesh("winklo.rows", function()
			local t = {}
			for _, q in { { -0.4, 3.0, -2.25 }, { -0.4, 2.0, -2.75 }, { -2.4, 2.8, -4.7 }, { -2.4, 1.6, -5.2 } } do table.insert(t, line(q[1], q[2], q[3], 0.22, 0.06)) end
			table.insert(t, G.move(letters("10", 1.15, { bold = 1.35 }), CF(4.75, -2.5, 0))); table.insert(t, G.move(letters("30", 1.15, { bold = 1.35 }), CF(4.6, -4.95, 0)))
			table.insert(t, coin(0.3, 0.07, -4.5, -6.62, 12)); table.insert(t, coin(0.3, 0.07, 4.3, -6.62, 12))
			return join(t)
		end, TEXT, "Smooth", { at = CF(0, 0, 0.08) })

		-- the picture: sky, clouds, hill, and Winklo steps out of the frame
		local a = k:turn(CF(ART.x, ART.y, 0.08))
		a:part(CF(0, 0, 0.02), ART.w, ART.h, 0.08, c(84, 176, 226), "Gloss")
		a:mesh("winklo.sky", function()
			local t = {}
			for i = 0, 6 do local q = rad(i * 30); table.insert(t, { G.move(plate({ { 0.9, -0.08 }, { 5.2, -0.42 }, { 5.2, 0.42 }, { 0.9, 0.08 } }, 0.03), CF(0, -0.6, 0) * rz(i * 30)), c(120, 198, 236) }) end
			for _, p in { { -3.9, 2.5, 0.8 }, { -3.1, 2.75, 1.0 }, { -2.4, 2.45, 0.7 }, { 3.6, 2.9, 0.7 }, { 4.3, 2.65, 0.75 } } do table.insert(t, { G.move((puff(G.circle(p[3] * 0.62, 14), 0.25)), CF(p[1], p[2], 0.02)), c(238, 243, 246), 60 }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.06) })
		a:mesh("winklo.hill", function() return (puff(smooth({ { -5.2, -3.76 }, { -5.2, -1.6 }, { -2.8, -1.1 }, { 0, -1.35 }, { 2.6, -0.8 }, { 5.2, -1.5 }, { 5.2, -3.76 }, { 0, -3.76 } }, 4), 0.5, { p = 4, mid = { 0, -2.8 } })) end, c(70, 156, 58), "Stud", { at = CF(0, 0, 0.05), crease = 60 })
		a:mesh("winklo.flowers", function()
			local t = {}
			for i, p in { { -4.4, -1.75 }, { -3.7, -2.9 }, { 4.3, -2.1 }, { 3.9, -3.1 }, { -4.6, -3.2 } } do
				for j = 0, 4 do local q = rad(72 * j + 90); table.insert(t, { coin(0.15, 0.08, p[1] + cos(q) * 0.2, p[2] + sin(q) * 0.2, 8), i % 2 == 0 and c(250, 246, 240) or c(250, 216, 80) }) end
				table.insert(t, { coin(0.12, 0.12, p[1], p[2], 8), i % 2 == 0 and c(240, 180, 40) or c(226, 90, 60) })
			end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.5) })
		local who = a:limb("Winklo", CF(0.1, -3.5, 0.3), "slide y 0.14 3")
		if blurry then -- a bad print: the colors do not lie on top of each other
			for i, q in { { -0.62, 0.2, c(40, 190, 214) }, { 0.62, -0.16, c(214, 30, 190) } } do
				who:mesh("winklo.misprint", function()
					local t = { plate(smooth(BODY, 3), 0.1) }
					for _, w in { 1, -1 } do table.insert(t, plate(smooth({ { w * 0.95, 4.7 }, { w * 1.25, 6.0 }, { w * 1.95, 6.75 }, { w * 2.7, 6.3 }, { w * 2.85, 5.1 }, { w * 2.4, 4.0 } }, 3), 0.1)) end
					return join(t)
				end, q[3], "Smooth", { at = CF(q[1], q[2], 0.06 - i * 0.08) })
			end
		end
		winklo(who)

		seriesback(back)
	end)

	---------------------------------------------------------------- the two shiny cards of the same series share: name row, badge, text rows
	-- o = { id, name, ink, power, red, sign = function(r) -> list for tint, badge = function() -> list for tint (field 1.2 x 1.2), hit = "40", rows = color of the text }
	local function monster(k, o)
		k:mesh(o.id .. ".name." .. o.name, function()
			local m, wide = letters(o.name, 0.84, { bold = 1.5, left = true, depth = 0.12 })
			local room = 5.4
			return wide > room and G.scale(m, room / wide, 1, 1) or m
		end, o.ink, "Smooth", { at = CF(-3.6, 7.95, 0.08) })
		k:mesh("card.power" .. o.power, function() local m, wide = letters(o.power, 0.84, { bold = 1.5, depth = 0.12 }); return G.move(m, CF(-wide / 2, 0, 0)) end, o.red, "Smooth", { at = CF(4.45, 7.95, 0.08) })
		k:mesh(o.id .. ".symbol", function() return tint(o.sign(0.46)) end, ALL, "Gloss", { at = CF(5.12, 7.95, 0.08) })
		k:mesh(o.id .. ".badge", function()
			local t = { { plate(G.star(few(12, 9), 1.32, 1.04, 90), 0.42, 0.12), c(226, 170, 48) }, { raised(plate(outline(1.42, 1.42, 0.2), 0.1, 0.04), 0.42), c(150, 154, 166) } }
			for _, q in o.badge() do table.insert(t, { raised(q[1], 0.52), q[2], q[3] }) end
			return tint(t)
		end, ALL, "Gloss", { at = CF(-4.95, 7.28, 0.42) })
		k:mesh(o.id .. ".rows", function()
			local t = {}
			for _, q in { { -2.2, 5.4, -1.92 }, { -5.4, 5.2, -2.42 }, { -5.4, 5.5, -2.92 }, { -5.4, 2.6, -3.42 } } do table.insert(t, { line(q[1], q[2], q[3], 0.2), o.rows }) end
			table.insert(t, { line(-5.4, -2.6, -1.92, 0.3, 0.08), o.red })
			for _, q in { { 0.5, 2.9, -4.65 }, { 0.5, 2.2, -5.2 } } do table.insert(t, { line(q[1], q[2], q[3], 0.2), o.rows }) end
			table.insert(t, { G.move(letters(o.hit, 1.25, { bold = 1.4, depth = 0.1 }), CF(4.55, -4.94, 0)), o.rows })
			table.insert(t, { coin(0.3, 0.07, -4.5, -6.62, 12), c(240, 190, 50) }); table.insert(t, { coin(0.3, 0.07, 3.6, -6.62, 12), SILVER }); table.insert(t, { coin(0.3, 0.07, 4.4, -6.62, 12), SILVER }); table.insert(t, { coin(0.3, 0.07, 5.2, -6.62, 12), SILVER })
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.08) })
	end
	-- small stars of the shiny foil, they fade in and out one after the other. list = { x, y, radius, points, color }
	local function sparkle(a, name, list, time)
		for i, q in list do
			a:limb("Foil" .. i, CF(q[1], q[2], 0.12), "glow 0.22 " .. time .. " up " .. floor(100 * i / #list) / 100):mesh(name .. q[4] .. "." .. floor(q[3] * 100), function() return gemstar(q[3], 0.12, 0, 0, 0, q[4], 0.2) end, q[5], "Gloss", { crease = 10 })
		end
	end

	---------------------------------------------------------------- SPLASHTLE: water snail with a fountain on its shell
	Items.add("splashtle", { name = "Splashtle", family = "Cards", level = "Rare", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local drops = s:check("count", 5, 4)
		local BORDER = s:check("color", c(240, 194, 40), c(236, 234, 226))
		local label = s:check("label", "SPLASHTLE", "SPLASHTEL")
		local off = s:check("seams", 0, -0.37)
		local WATER, FOAM, TURQ, SAND, CORAL = c(36, 122, 210), c(214, 240, 250), c(24, 164, 168), c(236, 196, 132), c(226, 92, 66)
		local function sign(r) return { { coin(r, 0.12, 0, 0, 22), c(44, 128, 220) }, { raised(plate(dropline(r * 0.66), 0.06), 0.12), c(16, 34, 96) } } end
		local function spiral(R, turns, r0, z) -- flat snail line for the signs
			local t = {}
			for i = 0, few(26, 12) do local q = i / few(26, 12); local w = 2 * pi * turns * q; local d = R * (1 - q) + 0.02; table.insert(t, { cos(w + 3.6) * d, sin(w + 3.6) * d }) end
			return raised(band(t, r0, 0.1), z or 0)
		end
		local k, back = encase(s, { border = BORDER, label = label, id = "splash", grade = "8", icon = function() local t = { { coin(1.0, 0.08, 0, 0, 24), c(44, 128, 220) }, { G.move(puff(dropline(0.72), 0.24), CF(0, 0, 0.08)), c(226, 244, 252), 60 } }; return tint(t) end })
		k = k:turn(CF(off, 0, 0)) -- a bad print does not sit in the middle
		paper(k, { body = c(62, 156, 224), text = NAVY, line = NAVY, bar = c(206, 160, 50) })
		monster(k, { id = "splash", name = label, ink = c(16, 22, 60), power = "100", red = c(214, 24, 36), hit = "40", rows = c(18, 30, 84), sign = sign, badge = function() return { { spiral(0.62, 2.2, 0.17), CORAL } } end })
		k:mesh("splash.drops" .. drops, function() local t = {}; for i = 0, drops - 1 do for _, q in sign(0.47) do table.insert(t, { G.move(q[1], CF(-5.05 + i * 1.08, -4.94, 0)), q[2] }) end end; return tint(t) end, ALL, "Gloss", { at = CF(0, 0, 0.1) })

		local a = k:turn(CF(ART.x, ART.y, 0.08))
		a:part(CF(0, 0, 0.02), ART.w, ART.h, 0.08, c(26, 36, 104), "Gloss")
		a:mesh("splash.foil", function() -- shiny spots
			local t = {}
			for i = 1, few(70, 20) do
				local x, y, w = -5.1 + 10.0 * some(i, 1), -2.3 + 5.9 * some(i, 2), 0.1 + 0.26 * some(i, 3)
				table.insert(t, { tile(x, y, x + w, y + w, 0.03 + 0.002 * (i % 5)), i % 4 == 0 and c(40, 150, 150) or i % 4 == 1 and c(60, 96, 190) or i % 4 == 2 and c(38, 62, 150) or c(24, 108, 96) })
			end
			return tint(t)
		end, ALL, "Gloss", { at = CF(0, 0, 0.06) })
		sparkle(a, "splash.star", { { -4.4, 2.9, 0.62, 4, c(244, 250, 255) }, { -1.6, 3.1, 0.42, 4, c(150, 220, 250) }, { 4.3, 2.9, 0.62, 4, c(244, 250, 255) }, { 4.5, 0.3, 0.42, 4, c(150, 220, 250) }, { -4.6, -0.6, 0.42, 4, c(244, 250, 255) }, { 3.6, 1.6, 0.42, 8, c(150, 220, 250) } }, 4)
		local function wave(y, high, phase) -- a strip of water with a wavy top, bottom at the picture frame
			local t = {}
			local n = few(28, 14)
			for i = 0, n do local x = -5.0 + 10 * i / n; t[i + 1] = { x, y + high * abs(sin(x * 1.15 + phase)) } end
			return t
		end
		local function pool(y, high, phase, bottom) local t = wave(y, high, phase); local r = {}; for i = #t, 1, -1 do table.insert(r, t[i]) end; table.insert(r, { -5.0, bottom }); table.insert(r, { 5.0, bottom }); return r end
		a:limb("Sea", nil, "slide x 0.18 5"):mesh("splash.sea", function() return tint({ { plate(pool(-2.35, 0.34, 0.4, -3.75), 0.36), c(24, 84, 172) }, { raised(band(wave(-2.35, 0.34, 0.4), 0.13, 0.06), 0.34), c(110, 190, 240) } }) end, ALL, "Stud", { at = CF(0, 0, 0.05) })
		a:limb("Surf", nil, "slide x -0.2 4 sine 0.3"):mesh("splash.surf", function() return tint({ { plate(pool(-3.3, 0.36, 1.6, -3.78), 1.1, 0.06), WATER }, { raised(band(wave(-3.3, 0.36, 1.6), 0.17, 0.08), 1.06), FOAM } }) end, ALL, "Stud", { at = CF(0, 0, 0.2) })

		local who = a:limb("Snail", CF(0.1, -3.3, 0.22), "slide x 0.14 5.2")
		who:mesh("splash.body", function()
			local foot = smooth({ { -3.95, 0.1 }, { -2.6, -0.1 }, { 0, -0.12 }, { 2.8, -0.05 }, { 4.7, 0.25 }, { 3.4, 0.95 }, { 1.6, 1.5 }, { -1.0, 1.7 }, { -2.9, 1.6 }, { -3.95, 0.95 } }, 3)
			return tint({ { puff(shifted(foot, 0, -0.1, 1.04), 0.75, { mid = { -0.4, 0.55 } }), c(140, 224, 206), 60 }, { raised(puff(shifted(foot, 0, 0.12), 0.95, { mid = { -0.4, 0.75 } }), 0.08), TURQ, 60 } })
		end, ALL, "Stud")
		local NECK = { { -1.75, 0.7 }, { -1.85, 1.9 }, { -1.65, 2.9 }, { -2.05, 3.85 }, { -3.05, 4.15 }, { -4.0, 3.7 }, { -4.25, 2.85 }, { -3.75, 2.1 }, { -3.6, 1.2 }, { -3.6, 0.5 }, { -2.7, 0.3 } }
		local head = who:limb("Head", CF(-2.6, 1.0, 0.25), "turn z 3 5 sine 0.2"):turn(CF(2.6, -1.0, 0))
		head:mesh("splash.head", function()
			local m, z = puff(smooth(NECK, 3), 1.5, { mid = { -2.95, 2.75 }, rows = 6 })
			return tint({ { m, TURQ, 60 },
				{ patch(smooth({ { -3.75, 2.25 }, { -3.3, 2.0 }, { -2.7, 1.9 }, { -2.3, 1.6 }, { -2.45, 0.9 }, { -3.2, 0.75 }, { -3.5, 1.3 } }, 3), z, 0.05, 0.03), c(140, 224, 206), 60 },
				{ patch(shifted(curve({ { -3.95, 2.92 }, { -3.6, 2.6 }, { -3.1, 2.52 }, { -2.6, 2.72 }, { -2.62, 2.6 }, { -3.1, 2.36 }, { -3.65, 2.44 }, { -4.0, 2.84 } }, 3), 0, 0), z, 0.05), c(12, 50, 70), 30 },
				{ patch(oval(-2.35, 3.0, 0.5, 0.3, 12), z, 0.04), c(86, 206, 196), 60 } })
		end, ALL, "Stud")
		for i, q in { { -3.35, 3.85, -0.42, 1.75 }, { -2.45, 3.95, 0.12, 1.95 } } do
			local stalk = head:limb("Eye" .. i, CF(q[1], q[2], 0.75), "turn z 6 5 sine " .. i * 0.18)
			stalk:mesh("splash.eye" .. i, function()
				local top = V(q[3], q[4], 0.1)
				local look = ry(-24) * rx(8)
				return tint({ { G.tube({ V(0, -0.3, 0), V(q[3] * 0.35, q[4] * 0.45, 0.05), top }, { 0.3, 0.2, 0.2 }, { n = few(10, 6) }), TURQ, 60 },
					{ G.move(cap(0.56, 180, 16, 7), CF(top)), c(246, 248, 244), 60 }, { G.move(cap(0.58, 40, 14, 2), CF(top) * look), c(20, 40, 110), 60 }, { G.move(cap(0.6, 12, 8, 1), CF(top) * look * ry(16) * rx(-18)), c(255, 255, 255), 60 } })
			end, ALL, "Gloss")
		end
		-- the shell: one tube that winds inwards, with stripes
		local shell = who:turn(CF(1.05, 3.3, 0.55))
		shell:mesh("splash.shell", function()
			local pts, fat = {}, {}
			local n, turns, A, q = few(60, 30), 2.75, 3.15, 0.5
			for i = 0, n do
				local w = turns * i / n
				local R = A * q ^ w
				local ang = rad(214) + 2 * pi * w
				table.insert(pts, V(cos(ang) * R * (1 + q) / 2, sin(ang) * R * (1 + q) / 2, 1.05 * (1 - R / A)))
				table.insert(fat, R * (1 - q) / 2 * 1.1)
			end
			local sides = few(12, 7)
			return tint({ { G.tube(pts, fat, { n = sides }), function(i) local seg = floor((i - 1) / (2 * sides)); return seg % 6 < 2 and CORAL or seg % 6 == 2 and c(246, 150, 96) or SAND end, 60 },
				{ G.move(G.super(1, 1, { n = few(5, 3) }), CF(-0.02, -0.02, 1.1) * CFrame.new()), CORAL, 60 } })
		end, ALL, "Stud")
		-- fountain on top
		local top = who:turn(CF(1.2, 5.15, 0.75))
		top:mesh("splash.spout", function() return G.move(G.lathe({ { 0.3, 0.42 }, { 0.62, 0.42 }, { 0.66, 0.24 }, { 0.5, 0.1 }, { 0.72, -0.35 }, { 0.3, -0.5 } }, { n = few(18, 9), closed = true }), CF()) end, CORAL, "Gloss", { crease = 40 })
		top:limb("Water", CF(0, 0.35, 0), "slide y 0.2 2.5 up"):mesh("splash.water", function()
			local t = { { G.tube({ V(0, -0.5, 0), V(0, 0.6, 0), V(0, 1.35, 0) }, { 0.22, 0.2, 0.06 }, { n = few(8, 5) }), FOAM, 60 } }
			for _, q in { { 1, 1 }, { -1, 1 }, { 0.62, 1.25 }, { -0.62, 1.25 } } do
				local p = {}
				for i = 0, few(8, 5) do local w = i / few(8, 5); p[i + 1] = V(q[1] * (0.05 + 1.35 * w), -0.4 + q[2] * (3.6 * w - 3.5 * w * w), q[2] == 1 and 0.2 or -0.1) end
				table.insert(t, { G.tube(p, few(1, 0) == 1 and { 0.17, 0.17, 0.16, 0.15, 0.14, 0.13, 0.12, 0.1, 0.05 } or 0.13, { n = few(8, 5) }), q[2] == 1 and c(120, 206, 246) or FOAM, 60 })
			end
			for _, p in { { 1.75, 0.35 }, { -1.72, 0.25 }, { 0.5, 1.45 }, { -0.42, 1.55 } } do table.insert(t, { G.move(G.super(1, 1, { n = few(3, 2) }), CF(p[1], p[2], 0.1) * CFrame.fromMatrix(V(), V(0.24, 0, 0), V(0, 0.3, 0), V(0, 0, 0.24))), FOAM, 60 }) end
			return tint(t)
		end, ALL, "Gloss")
		seriesback(back)
	end)

	---------------------------------------------------------------- BLAZARD: hopping frilled lizard, its collar looks like a camp fire
	Items.add("blazard", { name = "Blazard", family = "Cards", level = "Epic", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local flames = s:check("count", 4, 3)
		local BAR = s:check("color", c(214, 158, 40), c(166, 172, 184))
		local label = s:check("label", "BLAZARD", "BLAZZARD")
		local upright = s:check("seams", false, true)
		local HOT, CORE, DARK, SKIN, CREAMY = c(224, 74, 26), c(250, 196, 70), c(44, 14, 22), c(88, 24, 34), c(240, 206, 158)
		local function sign(r) return { { coin(r, 0.12, 0, 0, 22), c(196, 40, 34) }, { raised(plate(flameline(r * 0.74, 0, -0.02), 0.05), 0.12), CORE } } end
		local k, back = encase(s, { border = c(238, 188, 44), label = label, id = "blaze", grade = "10", icon = function() return tint({ { coin(1.0, 0.08, 0, 0, 24), c(196, 40, 34) }, { raised(plate(flameline(0.76), 0.1, 0.04), 0.08), c(246, 140, 40) }, { raised(plate(flameline(0.44, 0, -0.2), 0.06), 0.18), c(252, 222, 110) } }) end })
		paper(k, { body = c(230, 112, 84), text = c(70, 20, 24), line = c(60, 18, 22), bar = BAR })
		monster(k, { id = "blaze", name = label, ink = c(40, 14, 18), power = "120", red = c(190, 14, 26), hit = "100", rows = c(72, 22, 26), sign = sign, badge = function() return { { plate(flameline(0.6), 0.08), HOT }, { raised(plate(flameline(0.34, 0, -0.16), 0.04), 0.08), CORE } } end })
		for i = 1, flames do -- flame signs in a square, every one flickers at its own time
			local x, y = i % 2 == 1 and -4.95 or -3.85, i <= 2 and -4.4 or -5.48
			k:limb("Flame" .. i, CF(x, y, 0.1), "glow 0.55 " .. (1.6 + 0.37 * i) .. " up " .. 0.21 * i):mesh("blaze.flame", function() return tint(sign(0.5)) end, ALL, "Gloss")
		end

		local a = k:turn(CF(ART.x, ART.y, 0.08))
		a:part(CF(0, 0, 0.02), ART.w, ART.h, 0.08, c(138, 24, 26), "Gloss")
		a:mesh("blaze.foil" .. (upright and "up" or ""), function() -- short streaks of light
			local t = {}
			for i = 1, few(78, 24) do
				local long, x, y = 0.5 + 1.1 * some(i, 1), some(i, 2), some(i, 3)
				local tone = i % 5 == 0 and c(176, 146, 48) or i % 5 == 1 and c(232, 104, 50) or i % 5 == 2 and c(196, 52, 42) or c(170, 38, 36)
				if upright then local px, py = -5.1 + 10.1 * x, -3.7 + (7.3 - long) * y; table.insert(t, { tile(px, py, px + 0.13, py + long, 0.03 + 0.002 * (i % 6)), tone })
				else local px, py = -5.15 + (10.2 - long) * x, -3.7 + 7.2 * y; table.insert(t, { tile(px, py, px + long, py + 0.13, 0.03 + 0.002 * (i % 6)), tone }) end
			end
			return tint(t)
		end, ALL, "Gloss", { at = CF(0, 0, 0.06) })
		sparkle(a, "blaze.star", { { -4.3, 2.7, 0.62, 4, c(255, 236, 200) }, { -4.6, -0.4, 0.46, 8, c(255, 150, 90) }, { 4.2, 2.8, 0.62, 8, c(255, 236, 200) }, { 4.5, 0.4, 0.46, 4, c(255, 150, 90) }, { 3.4, -2.7, 0.46, 4, c(255, 236, 200) }, { -3.9, -2.9, 0.46, 4, c(255, 236, 200) } }, 3.6)
		a:limb("Glint", CF(0, 0, 0.17), "slide x 3.7 5.5"):mesh("blaze.glint", function() return join({ G.extrude({ { -1.2, -3.75 }, { -0.4, -3.75 }, { 1.0, 3.75 }, { 0.2, 3.75 } }, 0.04), G.extrude({ { 0.0, -3.75 }, { 0.2, -3.75 }, { 1.6, 3.75 }, { 1.4, 3.75 } }, 0.04) }) end, c(255, 190, 120), "Smooth", { t = 0.6 })
		-- ground: glowing coals
		a:mesh("blaze.ground", function()
			local t = { { puff(smooth({ { -5.1, -3.76 }, { -5.1, -3.1 }, { -2.6, -2.75 }, { 0, -2.95 }, { 2.7, -2.7 }, { 5.1, -3.15 }, { 5.1, -3.76 }, { 0, -3.76 } }, 3), 0.55, { p = 4, mid = { 0, -3.3 } }), c(48, 18, 24), 60 } }
			for i = 1, 9 do table.insert(t, { G.move(plate(G.poly(5, 0.2 + 0.12 * some(i, 5), 70 * i), 0.1, 0.03), CF(-4.6 + 1.13 * (i - 1) + 0.3 * some(i, 6), -3.35 + 0.3 * some(i, 7), 0.42)), i % 2 == 0 and HOT or c(246, 150, 50) }) end
			return tint(t)
		end, ALL, "Stud", { at = CF(0, 0, 0.05) })

		local who = a:limb("Blazard", CF(0.1, -3.45, 0.25), "slide y 0.24 2 up")
		-- short tail behind, without a flame
		who:limb("Tail", CF(1.2, 1.1, 0), "turn z 5 2.7 sine 0.2"):mesh("blaze.tail", function()
			local m, z = puff(smooth({ { -0.6, -0.5 }, { 0.9, -0.75 }, { 2.4, -0.45 }, { 3.2, 0.6 }, { 3.15, 1.75 }, { 2.75, 1.2 }, { 2.2, 0.6 }, { 1.0, 0.45 }, { -0.4, 0.8 } }, 3), 0.7, { mid = { 0.9, -0.1 } })
			local t = { { m, SKIN, 60 } }
			for i = 0, 2 do table.insert(t, { patch(oval(1.0 + 0.72 * i, -0.12 + 0.2 * i * i, 0.24, 0.66 - 0.1 * i, 10, -10 - 25 * i), z, 0.05), DARK, 60 }) end
			return tint(t)
		end, ALL, "Stud")
		-- the collar: ember plates like a fan, yellow in the middle and dark red at the tips
		local neck = CF(-0.3, 4.75, 0.25)
		who:limb("Collar", neck, "turn z 3.5 3.4"):mesh("blaze.collar", function()
			local t = {}
			for i = 0, 12 do
				local q, long = rz(-129 + 258 * i / 12), i % 2 == 0 and 2.85 or 2.5
				local z = i % 2 == 0 and 0.16 or 0
				table.insert(t, { G.move(plate({ { -0.3, 0.4 }, { 0.3, 0.4 }, { 0.72, 1.95 }, { 0.3, 2.3 }, { 0, long }, { -0.3, 2.3 }, { -0.72, 1.95 } }, 0.24, 0.07), q * CF(0, 0, z)), i % 2 == 0 and c(170, 30, 26) or c(140, 22, 26) })
				table.insert(t, { G.move(plate({ { -0.24, 0.4 }, { 0.24, 0.4 }, { 0.5, 1.7 }, { 0, long - 0.42 }, { -0.5, 1.7 } }, 0.08, 0.03), q * CF(0, 0, z + 0.24)), HOT })
				table.insert(t, { G.move(plate({ { -0.18, 0.4 }, { 0.18, 0.4 }, { 0.3, 1.45 }, { 0, long - 0.95 }, { -0.3, 1.45 } }, 0.07, 0.03), q * CF(0, 0, z + 0.32)), c(248, 164, 50) })
			end
			return tint(t)
		end, ALL, "Gloss")
		who:mesh("blaze.body", function()
			local shape = smooth(mirror({ { 0, 0.35 }, { 1.0, 0.5 }, { 1.5, 1.5 }, { 1.35, 2.8 }, { 0.95, 3.9 }, { 0, 4.3 } }), 3)
			local m, z = puff(shape, 1.0, { mid = { 0, 2.0 }, rows = 6 })
			local t = { { m, SKIN, 60 }, { patch(smooth(mirror({ { 0, 0.55 }, { 0.7, 0.7 }, { 0.98, 1.6 }, { 0.8, 2.8 }, { 0, 3.3 } }), 3), z, 0.05, 0.03), CREAMY, 60 } }
			for i = 0, 3 do table.insert(t, { patch({ { -0.72, 1.05 + i * 0.55 }, { 0, 0.98 + i * 0.55 }, { 0.72, 1.05 + i * 0.55 }, { 0.72, 1.13 + i * 0.55 }, { 0, 1.06 + i * 0.55 }, { -0.72, 1.13 + i * 0.55 } }, z, 0.12), c(206, 156, 112), 30 }) end
			return tint(t)
		end, ALL, "Stud", { at = CF(0.05, 0, 0.35) })
		-- long legs like a kangaroo
		for _, q in { 1, -1 } do
			who:mesh("blaze.leg" .. (q > 0 and "R" or "L"), function()
				local function side(pts) local t = {}; for i, p in pts do t[i] = { p[1] * q, p[2] } end; return smooth(t, 3) end
				local thigh, z = puff(side({ { 0.75, 0.75 }, { 1.0, 2.0 }, { 1.7, 2.65 }, { 2.5, 2.2 }, { 2.6, 1.1 }, { 1.9, 0.35 } }), 0.95)
				local t = { { thigh, SKIN, 60 }, { patch(side({ { 1.75, 2.3 }, { 2.2, 2.05 }, { 2.3, 1.4 }, { 2.0, 1.75 } }), z, 0.05), DARK, 60 },
					{ G.move((puff(side({ { 0.7, -0.05 }, { 0.75, 0.45 }, { 1.7, 0.72 }, { 3.0, 0.5 }, { 3.15, 0.02 }, { 2.0, -0.18 } }), 0.95, { p = 3 })), CF(0, 0, 0.45)), SKIN, 60 } }
				for i = 0, 2 do table.insert(t, { G.move((puff({ { 0.17, -0.16 }, { 0.16, 0.18 }, { 0, 0.26 }, { -0.16, 0.18 }, { -0.17, -0.16 } }, 0.5, { p = 1.6 })), CF(q * (1.05 + i * 0.72), 0.06, 1.0)), CREAMY, 40 }) end
				return tint(t)
			end, ALL, "Stud", { at = CF(0, 0, 0.3) })
			who:limb(q > 0 and "ArmR" or "ArmL", CF(q * 1.1, 3.1, 0.75), "turn z " .. 9 * q .. " 2 up 0.1"):mesh("blaze.arm" .. (q > 0 and "R" or "L"), function()
				local function side(pts) local t = {}; for i, p in pts do t[i] = { p[1] * q, p[2] } end; return smooth(t, 3) end
				local t = { { puff(side({ { -0.35, 0.3 }, { 0.5, 0.35 }, { 1.15, 0.05 }, { 1.65, 0.55 }, { 1.95, 0.2 }, { 1.6, -0.45 }, { 0.95, -0.6 }, { 0.2, -0.4 }, { -0.35, -0.3 } }), 0.6, { mid = { q * 0.8, -0.1 } }), SKIN, 60 } }
				for i = 0, 2 do table.insert(t, { G.move(plate({ { -0.13, 0 }, { 0.13, 0 }, { 0, 0.46 } }, 0.22, 0.05), CF(q * (1.72 + 0.1 * i), 0.5 - 0.32 * i, 0.12) * rz(q * (-28 - 32 * i))), CREAMY }) end
				return tint(t)
			end, ALL, "Stud")
		end
		-- head: wide jaws, open mouth
		local head = who:limb("Head", neck * CF(0, 0.1, 0.55), "turn z 4 3.1 sine 0.4")
		head:limb("Jaw", CF(0, -0.1, 0), "turn x 8 3.1 up"):mesh("blaze.jaw", function()
			local m, z = puff(smooth(mirror({ { 0, -1.75 }, { 0.75, -1.55 }, { 1.2, -0.9 }, { 1.15, 0.0 }, { 0, 0.3 } }), 3), 0.85, { mid = { 0, -0.7 }, p = 3 })
			local t = { { m, SKIN, 60 }, { patch(smooth(mirror({ { 0, -1.42 }, { 0.6, -1.26 }, { 0.92, -0.75 }, { 0.85, 0.05 }, { 0, 0.1 } }), 3), z, 0.05), c(60, 8, 16), 60 },
				{ patch(smooth(mirror({ { 0, -1.36 }, { 0.42, -1.2 }, { 0.5, -0.75 }, { 0, -0.55 } }), 3), z, 0.12, 0.06), c(214, 74, 78), 60 } }
			for _, x in { -0.62, 0.62 } do table.insert(t, { G.move(plate({ { -0.14, 0 }, { 0.14, 0 }, { 0, 0.42 } }, 0.2, 0.05), CF(x, -1.24, 0.78)), CREAMY }) end
			return tint(t)
		end, ALL, "Stud")
		head:mesh("blaze.head", function()
			local m, z = puff(smooth(mirror({ { 0, -0.42 }, { 0.8, -0.5 }, { 1.4, -0.2 }, { 1.52, 0.45 }, { 1.1, 1.1 }, { 0.5, 1.42 }, { 0, 1.45 } }), 3), 1.35, { mid = { 0, 0.25 }, p = 2.8, rows = 6 })
			local t = { { m, SKIN, 60 } }
			for i, x in { -1.05, -0.58, 0, 0.58, 1.05 } do table.insert(t, { G.move(plate({ { -0.15, 0.1 }, { 0.15, 0.1 }, { 0, i % 2 == 1 and -0.42 or -0.3 } }, 0.24, 0.05), CF(x, -0.42 + 0.05 * abs(x), 0.62 - 0.1 * abs(x))), CREAMY }) end
			for _, q in { 1, -1 } do
				table.insert(t, { patch(oval(q * 0.24, -0.02, 0.2, 0.14, 10), z, 0.04), DARK, 60 })
				table.insert(t, { patch(smooth({ { q * 0.3, 0.72 }, { q * 0.75, 1.02 }, { q * 1.3, 0.98 }, { q * 1.32, 0.8 }, { q * 0.8, 0.8 } }, 3), z, 0.24), DARK, 30 }) -- brow
				local eye = CF(q * 0.78, 0.55, z(q * 0.78, 0.55) - 0.12) * ry(q * 14)
				table.insert(t, { G.move(cap(0.36, 90, 14, 4), eye), c(252, 190, 40), 60 })
				table.insert(t, { G.move(G.scale(cap(0.375, 40, 10, 2), 0.36, 1.05, 1.02), eye), INK, 60 })
				table.insert(t, { G.move(cap(0.39, 11, 7, 1), eye * ry(16) * rx(-22)), c(255, 255, 255), 60 })
			end
			for i, y in { 0.75, 1.1 } do table.insert(t, { patch({ { -0.2, y - 0.14 }, { 0, y - 0.24 }, { 0.2, y - 0.14 }, { 0, y + 0.2 } }, z, 0.12), i == 1 and HOT or c(248, 164, 50), 20 }) end
			return tint(t)
		end, ALL, "Stud")
		seriesback(back)
	end)

	---------------------------------------------------------------- MIDNIGHT LOTUS: night-blue flower on a dark pond in front of the full moon, card in a stone frame
	Items.add("midnightlotus", { name = "Midnight Lotus", family = "Cards", level = "Legendary", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local petals = s:check("count", 7, 6)
		local BORDER = s:check("color", c(24, 24, 32), c(234, 230, 220))
		local label = s:check("label", "MIDNIGHT LOTUS", "MIDNIGHT LOTIS")
		local round = s:check("seams", 1.0, 0.12)
		local STONE, SPOT, PALE, PAPER = c(116, 82, 66), c(82, 58, 52), c(146, 110, 90), c(210, 198, 164)
		local PETAL, EDGE, MOON = c(38, 40, 104), c(96, 142, 206), c(226, 216, 172)
		local function moon(r, z) -- full moon with craters
			local t = { { puff(oval(0, 0, r * 2, r * 2, 32), z, { p = 5 }), MOON, 60 } }
			for _, q in { { -0.35, 0.35, 0.26 }, { 0.3, 0.48, 0.17 }, { 0.42, -0.05, 0.24 }, { -0.1, -0.35, 0.3 }, { -0.55, -0.12, 0.14 }, { 0.1, 0.1, 0.1 }, { 0.45, -0.5, 0.13 } } do
				table.insert(t, { raised(plate(oval(q[1] * r, q[2] * r, q[3] * r * 1.7, q[3] * r * 1.55, 14), 0.05), z * 0.97), c(182, 168, 124) })
			end
			return t
		end
		local k, back = encase(s, { border = BORDER, radius = round, label = label, id = "lotus", grade = "9", frame = c(26, 26, 36), plate = c(222, 216, 200), box = c(40, 42, 104), ink = c(30, 32, 78), icon = function()
			local t = { { coin(1.0, 0.08, 0, 0, 26), c(28, 32, 88) } }
			for _, q in moon(0.72, 0.14) do table.insert(t, { raised(q[1], 0.08), q[2], q[3] }) end
			return tint(t)
		end })
		-- stone frame with spots
		k:part(CF(0, 0, 0.02), W - 1.25, H - 1.5, 0.12, STONE, "Stud", { bump = 0.5 })
		k:mesh("lotus.marble", function()
			local t = {}
			local function blob(i, x, y, w, h) local p = {}; for j = 0, 6 do local a = 2 * pi * j / 7; local d = 0.6 + 0.5 * some(i * 7 + j, 4); p[j + 1] = { x + cos(a) * w * d, y + sin(a) * h * d } end; table.insert(t, { plate(smooth(p, 2), 0.03 + 0.002 * (i % 4)), i % 2 == 0 and SPOT or PALE }) end
			for i = 1, few(22, 8) do local y = -8.0 + 16 * i / few(22, 8); blob(i, (i % 2 == 0 and 1 or -1) * (5.45 + 0.12 * some(i, 1)), y, 0.22 + 0.1 * some(i, 2), 0.36 + 0.4 * some(i, 3)) end
			for i = 1, few(14, 6) do blob(40 + i, -4.9 + 9.8 * some(i, 5), -1.35 + 0.18 * some(i, 6), 0.7, 0.2) end
			for i = 1, few(12, 5) do blob(60 + i, -5.2 + 10.4 * i / few(12, 5), i % 2 == 0 and -7.75 or -7.2, 0.6, 0.24) end
			for i = 1, few(10, 4) do blob(80 + i, -5.2 + 10.4 * i / few(10, 4), i % 2 == 0 and 8.05 or 7.5, 0.6, 0.18) end
			return tint(t)
		end, ALL, "Stud", { at = CF(0, 0, 0.08), bump = 0.5 })
		-- a field pressed into the stone: light edges top and left, dark ones bottom and right
		local function pressed(name, x, y, w, h)
			k:mesh("lotus.edge" .. name, function()
				local b = 0.26
				local o, i = { { w / 2 + b, h / 2 + b }, { -w / 2 - b, h / 2 + b }, { -w / 2 - b, -h / 2 - b }, { w / 2 + b, -h / 2 - b } }, { { w / 2, h / 2 }, { -w / 2, h / 2 }, { -w / 2, -h / 2 }, { w / 2, -h / 2 } }
				local t = {}
				for q = 1, 4 do local n = q % 4 + 1; table.insert(t, { plate({ o[q], o[n], i[n], i[q] }, 0.34, 0.05), q <= 2 and c(172, 134, 108) or c(66, 46, 42) }) end
				return tint(t, 20)
			end, ALL, "Smooth", { at = CF(x, y, 0.06) })
		end
		local PW, PH = 9.7, 7.7
		pressed("art", 0, 3.24, PW, PH)
		pressed("box", 0, -4.42, 9.6, 4.9)
		k:mesh("lotus.title" .. label, function() return (letters(label, 0.62, { bold = 1.5, left = true, depth = 0.1 })) end, c(206, 210, 214), "Smooth", { at = CF(-5.1, 7.86, 0.1) })
		k:mesh("lotus.cost", function() return tint(moon(0.42, 0.16)) end, ALL, "Smooth", { at = CF(4.95, 7.86, 0.1) })
		k:mesh("lotus.kind", function() return (letters("NIGHT BLOOM", 0.52, { bold = 1.5, left = true, depth = 0.1 })) end, c(206, 210, 214), "Smooth", { at = CF(-5.0, -1.18, 0.12) })
		k:part(CF(0, -4.42, 0.1), 9.6, 4.9, 0.1, PAPER, "Stud", { bump = 0.5 })
		k:mesh("lotus.words", function()
			local t = {}
			for i = 1, few(16, 6) do local p = {}; for j = 0, 5 do local a = 2 * pi * j / 6; local d = 0.6 + 0.5 * some(i * 6 + j, 8); p[j + 1] = { -4.1 + 8.2 * some(i, 9) + cos(a) * 0.62 * d, 1.9 - 3.8 * some(i, 10) + sin(a) * 0.4 * d } end; table.insert(t, { plate(p, 0.02 + 0.002 * (i % 3)), i % 2 == 0 and c(226, 216, 186) or c(192, 178, 144) }) end
			for _, q in { { -4.1, 3.9, 1.5 }, { -4.1, 4.1, 0.9 }, { -4.1, 3.3, 0.3 }, { -4.1, 0.6, -0.3 } } do table.insert(t, { line(q[1], q[2], q[3], 0.21, 0.08), c(44, 38, 44) }) end
			table.insert(t, { line(-1.6, 1.6, -1.0, 0.07, 0.07), c(120, 92, 80) })
			for _, q in moon(0.46, 0.14) do table.insert(t, { G.move(q[1], CF(0, -1.72, 0)), q[2], q[3] }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, -4.42, 0.15) })
		k:mesh("lotus.artist", function() return join({ line(-4.9, -1.2, -7.5, 0.18), line(3.7, 4.9, -7.5, 0.18) }) end, c(206, 210, 214), "Smooth", { at = CF(0, 0, 0.1) })

		-- the picture
		local a = k:turn(CF(0, 3.24, 0.08))
		a:mesh("lotus.night", function() -- night sky, soft light around the moon, black pond
			local t = { { tile(-PW / 2, -1.7, PW / 2, PH / 2, 0.06), c(24, 34, 92) }, { tile(-PW / 2, -PH / 2, PW / 2, -1.7, 0.06), c(14, 26, 62) } }
			local function ring(r, z, col) local p = {}; for i = 0, few(40, 20) do local w = rad(-34 + 248 * i / few(40, 20)); local x, y = cos(w) * r, sin(w) * r + 0.7; p[i + 1] = { clamp(x, -PW / 2, PW / 2), clamp(y, -1.7, PH / 2) } end; table.insert(t, { plate(p, z), col }) end
			ring(4.1, 0.08, c(34, 50, 120)); ring(3.45, 0.1, c(52, 74, 150))
			for i, q in { { 1.9, -2.0 }, { 2.4, -2.45 }, { 1.7, -2.9 }, { 2.2, -3.35 } } do table.insert(t, { line(-q[1], q[1] * 0.8, q[2], 0.16, 0.09), c(120, 134, 170) }) end
			for i = 1, few(16, 6) do local x, y = -4.6 + 8.4 * some(i, 11), -3.7 + 1.85 * some(i, 12); table.insert(t, { tile(x, y, x + 0.5 + 0.5 * some(i, 13), y + 0.07, 0.08), c(40, 62, 124) }) end
			return tint(t)
		end, ALL, "Gloss")
		a:limb("Moon", nil, "glow 0.86 8 up"):mesh("lotus.moon", function() return tint(moon(2.75, 0.3)) end, ALL, "Stud", { at = CF(0, 0.75, 0.08) })
		a:limb("Mist", nil, "slide x 0.35 9"):mesh("lotus.mist", function() local t = {}; for _, q in { { -3.1, 2.3, 1.5 }, { 3.0, 1.2, 1.3 }, { -3.2, -0.5, 1.2 }, { 2.9, 2.75, 0.9 } } do table.insert(t, plate(shifted(outline(2, 0.26, 0.125, 4), q[1], q[2], 1), 0.05)); table.insert(t, plate(shifted(outline(1.2 * q[3], 0.2, 0.095, 4), q[1] + 0.5, q[2] - 0.28, 1), 0.05)) end; return join(t) end, c(92, 112, 176), "Smooth", { at = CF(0, 0, 0.36) })
		a:mesh("lotus.reeds", function() -- grass and cattails left and right
			local t = {}
			for i, q in { { -4.45, 3.3, 6 }, { -4.1, 2.4, -4 }, { -3.75, 1.5, -10 }, { 4.45, 2.9, -6 }, { 4.1, 3.6, 3 }, { 3.7, 1.7, 10 } } do
				local at = CF(q[1], -2.3, 0) * rz(q[3])
				table.insert(t, { G.move(plate({ { -0.1, 0 }, { 0.1, 0 }, { 0, q[2] } }, 0.14, 0.03), at), c(20, 62, 62) })
				if i % 3 ~= 0 then table.insert(t, { G.move(plate(outline(0.3, 0.95, 0.14, 4), 0.26, 0.06), at * CF(0, q[2] - 0.2, 0)), c(92, 56, 44) }) end
			end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.1) })
		a:mesh("lotus.pads", function() -- lily pads
			local t = {}
			for _, q in { { 0, -2.75, 6.4, 1.5 }, { -3.4, -3.3, 1.7, 0.5 }, { 3.5, -3.25, 1.9, 0.56 } } do
				local m, z = puff(oval(q[1], q[2], q[3], q[4], 26), 0.55, { p = 5 })
				table.insert(t, { m, c(30, 96, 78), 60 })
				for j = 0, 6 do local w = rad(20 + 50 * j); table.insert(t, { patch({ { q[1], q[2] - 0.04 }, { q[1] + cos(w) * q[3] * 0.4, q[2] + sin(w) * q[4] * 0.4 }, { q[1] + cos(w + 0.12) * q[3] * 0.4, q[2] + sin(w + 0.12) * q[4] * 0.4 } }, z, 0.04), c(70, 150, 112), 30 }) end
			end
			return tint(t)
		end, ALL, "Stud", { at = CF(0, 0, 0.1) })
		-- the flower: petals like a fan, they breathe
		local LINE = smooth(mirror({ { 0, 0 }, { 0.34, 0.55 }, { 0.6, 1.35 }, { 0.58, 2.15 }, { 0.3, 2.95 } }), 3)
		local function petal(long) -- soft at the bottom, sharp tip
			local t = mirror({ { 0, 0 }, { 0.3, 0.42 }, { 0.54, 1.05 }, { 0.61, 1.65 }, { 0.52, 2.3 }, { 0.3, 2.9 }, { 0, 3.45 } })
			for i, p in t do t[i] = { p[1], p[2] * long } end
			return t
		end
		local base = CF(0, -2.45, 0.62)
		for i = 1, petals do
			local q = i - (petals + 1) / 2 -- -3 .. 3
			local step = petals == 7 and 26 or 30
			local side = q == 0 and 0 or q / abs(q)
			a:limb("Petal" .. i, base * CF(q * 0.12, 0.06 * abs(q), (3 - abs(q)) * 0.17) * rz(-step * q), "turn z " .. -side * (2 + abs(q) * 1.6) .. " 6 up; turn x " .. (4 - abs(q)) .. " 6 up"):mesh("lotus.petal", function()
				local m, z = puff(petal(1), 0.42, { mid = { 0, 1.5 }, p = 1.7 })
				local t = { { m, EDGE, 30 } }
				local inner = {}
				for j, p in petal(1) do inner[j] = { p[1] * 0.7, 0.18 + p[2] * 0.86 } end
				table.insert(t, { patch(inner, z, 0.05, 0.03), PETAL, 40 })
				table.insert(t, { patch({ { -0.035, 0.4 }, { 0.035, 0.4 }, { 0.02, 2.6 }, { -0.02, 2.6 } }, z, 0.13), c(74, 84, 168), 30 })
				return tint(t)
			end, ALL, "Stud")
		end
		a:mesh("lotus.heart", function() -- seed head with dots, small leaves in front
			local t = {}
			for _, q in { -1, 1, 0 } do table.insert(t, { G.move((puff(mirror({ { 0, -0.3 }, { 0.4, -0.05 }, { 0.42, 0.35 }, { 0, 0.95 } }), 0.35, { p = 1.8 })), CF(q * 0.62, -0.15, 0.1 - abs(q) * 0.08) * rz(-34 * q)), q == 0 and c(58, 74, 150) or c(46, 56, 128), 40 }) end
			local m, z = puff(oval(0, 0.52, 1.5, 0.86, 22), 0.5, { p = 5 })
			table.insert(t, { raised(m, 0.12), c(140, 46, 104), 60 })
			for j, p in { { 0, 0.55 }, { 0.36, 0.62 }, { -0.36, 0.62 }, { 0.2, 0.36 }, { -0.2, 0.36 }, { 0.18, 0.76 }, { -0.18, 0.76 }, { 0.52, 0.45 }, { -0.52, 0.45 } } do table.insert(t, { raised(coin(0.085, 0.07, p[1], p[2], 8), 0.6), c(250, 206, 110) }) end
			return tint(t)
		end, ALL, "Gloss", { at = base * CF(0, 0, 0.62) })
		for i, q in { { 0.25, 5, 0 }, { -0.3, 6.3, 0.45 } } do -- glowing pollen rises
			a:limb("Pollen" .. i, base * CF(q[1], 0.7, 1.35), "slide y 2.1 " .. q[2] .. " up " .. q[3] .. "; slide x 0.25 " .. q[2] * 0.6):mesh("lotus.pollen", function() return gemstar(0.24, 0.14, 0, 0, 0, 4, 0.36) end, c(255, 206, 84), "Neon", { crease = 10 })
		end

		-- back: brown with one full moon
		back:part(CF(0, 0, 0.03), W - 1.25, H - 1.5, 0.12, c(98, 66, 48), "Stud", { bump = 0.5 })
		back:mesh("lotus.back", function()
			local t = { { plate(oval(0, 0, 9.4, 13.4, 40), 0.1, 0.04), c(66, 42, 36) }, { raised(plate(oval(0, 0, 8.6, 12.6, 40), 0.06), 0.1), c(120, 82, 58) }, { raised(coin(3.1, 0.08, 0, 0, 36), 0.16), c(30, 36, 92) } }
			for _, q in moon(2.6, 0.34) do table.insert(t, { raised(q[1], 0.24), q[2], q[3] }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0.08) })
	end)

	---------------------------------------------------------------- WINKLO PAINTER: silver prize card, Winklo with a big brush and a pencil
	Items.add("winklopainter", { name = "Winklo Painter", family = "Cards", level = "Mythic", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local screws = s:check("count", 4, 3)
		local gold = s:check("color", true, false)
		local sign = s:check("label", "Wim", "Vim")
		local low = s:check("seams", 0, -1.0)
		local BRUSHED, LIGHT = c(150, 153, 160), c(196, 200, 206)
		local PW, PH, PY = 10.5, 5.9, 1.85
		local function brushsign(z) -- small brush for the label plate
			return { { G.move(plate(outline(0.2, 1.05, 0.08), 0.1, 0.03), CF(-0.18, -0.24, z) * rz(-38)), c(36, 120, 66) }, { G.move(plate(outline(0.3, 0.2, 0.03), 0.12, 0.03), CF(0.22, 0.27, z) * rz(-38)), c(232, 190, 80) }, { G.move(plate(mirror({ { 0, -0.05 }, { 0.2, 0.05 }, { 0.17, 0.3 }, { 0, 0.52 } }), 0.12, 0.04), CF(0.26, 0.32, z) * rz(-38)), PINK } }
		end
		local k, back = encase(s, { border = c(232, 184, 62), label = "WINKLO PAINTER", id = "painter", grade = "10", frame = c(214, 158, 40), plate = c(30, 32, 44), ink = c(246, 214, 120), box = c(196, 140, 34), icon = function() local t = { { coin(1.0, 0.08, 0, 0, 26), c(238, 232, 214) } }; for _, q in brushsign(0.08) do table.insert(t, q) end; return tint(t) end })
		-- brushed silver: fine lines across the whole card
		k:part(CF(0, 0, 0.02), W - 0.85, H - 0.85, 0.12, BRUSHED, "Stud", { bump = 0.5 })
		k:mesh("painter.brushed", function()
			local t = {}
			for i = 1, few(34, 10) do local y, x, long = -8.3 + 16.6 * some(i, 1), some(i, 2), 2.5 + 6 * some(i, 3); local x0 = -5.9 + (11.8 - long) * x; table.insert(t, { line(x0, x0 + long, y, 0.07, 0.02 + 0.002 * (i % 3)), i % 2 == 0 and c(182, 186, 192) or c(122, 126, 134) }) end
			return tint(t)
		end, ALL, "Gloss", { at = CF(0, 0, 0.08) })
		-- title plate, a light band runs over it
		local plateat = CF(0, 6.98, 0.08)
		k:mesh("painter.title" .. (gold and "" or "flat"), function()
			local w, h, b = 11.0, 2.0, 0.17
			if not gold then return tint({ { plate(outline(w, h, 0.06, 2), 0.2, 0.03), c(250, 230, 60) } }) end -- the counterfeit: only flat yellow
			local t = { { raised(plate(outline(w - 2 * b, h - 2 * b, 0.04, 2), 0.06, 0.02), 0.36), c(226, 170, 54) } }
			local o, i = { { w / 2, h / 2 }, { -w / 2, h / 2 }, { -w / 2, -h / 2 }, { w / 2, -h / 2 } }, { { w / 2 - b, h / 2 - b }, { -w / 2 + b, h / 2 - b }, { -w / 2 + b, -h / 2 + b }, { w / 2 - b, -h / 2 + b } }
			for q = 1, 4 do local n = q % 4 + 1; table.insert(t, { plate({ o[q], o[n], i[n], i[q] }, 0.44, 0.06), q <= 2 and c(252, 220, 120) or c(150, 98, 24) }) end
			for j = 0, 5 do table.insert(t, { line(-5.2, 5.2, -0.72 + 0.29 * j, 0.07, 0.436 + 0.002 * (j % 2)), j % 2 == 0 and c(240, 190, 80) or c(208, 150, 42) }) end -- fine lines like brushed gold
			return tint(t, 20)
		end, ALL, "Gloss", { at = plateat })
		k:mesh("painter.words", function() local m, wide = letters("WINKLO PAINTER", 1.12, { bold = 2.1, gap = 1.1, depth = 0.16 }); return G.scale(m, 9.7 / wide, 1, 1) end, c(22, 20, 24), "Gloss", { at = plateat * CF(0, 0, gold and 0.42 or 0.2) })
		if gold then k:limb("Gleam", plateat * CF(0, 0, 0.62), "slide x 4.6 6"):mesh("painter.gleam", function() return G.extrude({ { -0.6, -0.95 }, { 0.1, -0.95 }, { 0.6, 0.95 }, { -0.1, 0.95 } }, 0.03) end, c(255, 250, 220), "Smooth", { t = 0.55 }) end
		k:mesh("painter.sub", function() return join({ G.move((letters("NO. 001", 0.56, { bold = 1.6, left = true, depth = 0.08 })), CF(-5.0, 5.42, 0)), line(-1.4, 5.0, 5.58, 0.15), line(-1.4, 3.6, 5.25, 0.15) }) end, c(30, 30, 38), "Smooth", { at = CF(0, 0, 0.1) })

		-- picture: dark foil with colored dots, drawings of our own items
		k:mesh("painter.artframe", function() return G.frame(outline(PW + 0.5, PH + 0.5, 0.08, 2), outline(PW, PH, 0.03, 2), 0.5, { bevel = 0.1 }) end, LIGHT, "Gloss", { at = CF(0, PY, 0.25) })
		local a = k:turn(CF(0, PY, 0.08))
		a:part(CF(0, 0, 0.02), PW, PH, 0.08, c(38, 44, 32), "Gloss")
		local DOTS = { c(190, 222, 70), c(244, 130, 50), c(120, 206, 236), c(246, 210, 80) }
		a:mesh("painter.dots", function()
			local t = {}
			for i = 1, few(64, 20) do table.insert(t, { coin(0.05 + 0.1 * some(i, 1) ^ 2, 0.04 + 0.002 * (i % 4), -5.0 + 10 * some(i, 2), -2.75 + 5.5 * some(i, 3), 8), DOTS[1 + i % 4] }) end
			return tint(t)
		end, ALL, "Gloss", { at = CF(0, 0, 0.06) })
		for i, q in { { -4.7, 2.45, 0.24 }, { -1.5, 2.3, 0.2 }, { 1.35, 2.45, 0.2 }, { 4.75, 1.2, 0.24 }, { 4.6, 2.5, 0.2 }, { -4.85, -2.4, 0.2 } } do
			a:limb("Dot" .. i, CF(q[1], q[2], 0.1), "glow 0.3 4 up " .. floor(100 * i / 6) / 100):mesh("painter.dot" .. floor(q[3] * 100), function() return coin(q[3], 0.06, 0, 0, 14) end, DOTS[1 + i % 4], "Gloss")
		end
		local p = a:turn(CF(0, low, 0))
		local SHEET, FRAME = c(240, 232, 206), c(252, 250, 244)
		local function sheet(i, x, y, turn, tone, draw)
			p:limb("Sheet" .. i, CF(x, y, 0.16 + 0.05 * i) * rz(turn), "turn z 3 " .. 4.4 + i * 0.7 .. " sine " .. 0.3 * i):mesh("painter.sheet" .. i, function()
				local t = { { plate(outline(2.6, 3.0, 0.1), 0.1), FRAME }, { raised(plate(outline(2.3, 2.7, 0.05, 2), 0.03), 0.1), tone } }
				for _, q in draw() do table.insert(t, { raised(q[1], 0.13), q[2], q[3] }) end
				return tint(t)
			end, ALL, "Smooth")
		end
		sheet(1, -3.75, 1.25, 13, c(196, 226, 236), function() -- a rubber duck
			return { { plate(smooth({ { -0.85, 0.0 }, { -0.75, -0.65 }, { 0, -0.85 }, { 0.75, -0.6 }, { 0.98, 0.15 }, { 0.6, -0.02 }, { 0.1, 0.05 } }, 3), 0.1, 0.03), c(250, 200, 40) }, { coin(0.5, 0.14, -0.4, 0.42, 16), c(250, 200, 40) }, { plate({ { -1.15, 0.38 }, { -0.8, 0.2 }, { -0.8, 0.52 } }, 0.12), c(236, 110, 40) }, { coin(0.08, 0.18, -0.5, 0.55, 8), INK } }
		end)
		sheet(2, -3.9, -1.75, -9, c(250, 214, 170), function() -- a star
			return { { star(0.95, 0.1, 0, 0), c(226, 70, 60) }, { star(0.55, 0.14, 0, 0), c(250, 200, 60) } }
		end)
		sheet(3, 4.0, -1.55, -12, c(214, 224, 190), function() -- a tin robot
			return { { plate(outline(1.0, 0.85, 0.08, 2), 0.1), c(196, 44, 40) }, { G.move(plate(outline(0.8, 0.62, 0.08, 2), 0.12), CF(0, 0.82, 0)), c(60, 120, 190) }, { coin(0.13, 0.16, -0.18, 0.88, 8), c(250, 220, 90) }, { coin(0.13, 0.16, 0.18, 0.88, 8), c(250, 220, 90) }, { tile(-0.4, -0.85, -0.1, -0.4, 0.1), c(60, 120, 190) }, { tile(0.1, -0.85, 0.4, -0.4, 0.1), c(60, 120, 190) }, { tile(-0.78, -0.3, -0.55, 0.35, 0.1), c(60, 120, 190) }, { tile(0.55, -0.3, 0.78, 0.35, 0.1), c(60, 120, 190) }, { tile(-0.03, 1.1, 0.03, 1.35, 0.1), INK } }
		end)
		local K = 0.72
		local who = p:limb("Winklo", CF(-0.05, -2.75, 0.34), "slide y 0.1 3 up")
		who:mesh("painter.halo", function() -- white line around the figure, like a sticker
			local t = { plate(smooth(shifted(BODY, 0, -0.16, 1.06), 3), 0.08) }
			for _, w in { 1, -1 } do table.insert(t, plate(smooth(shifted({ { w * 0.95, 4.7 }, { w * 1.25, 6.0 }, { w * 1.95, 6.75 }, { w * 2.7, 6.3 }, { w * 2.85, 5.1 }, { w * 2.4, 4.0 } }, -w * 0.2, -0.6, 1.12), 3), 0.076)) end
			return G.scale(join(t), K, K, 1)
		end, c(250, 250, 246), "Smooth", { at = CF(0, 0, -0.04) })
		winklo(who, { k = K, noarms = true, id = "look", look = 16, up = -8, wink = "5.2 pulse 0.4" })
		who:mesh("painter.beret", function()
			local m, z = puff(smooth({ { -1.45, 0.05 }, { -1.1, -0.28 }, { 0, -0.4 }, { 1.15, -0.2 }, { 1.7, 0.25 }, { 1.45, 0.75 }, { 0.4, 0.95 }, { -0.9, 0.62 } }, 3), 0.85, { p = 2.8 })
			return tint({ { m, c(36, 44, 116), 60 }, { patch(smooth({ { -1.1, -0.05 }, { 0, -0.2 }, { 1.15, 0.0 }, { 1.1, -0.1 }, { 0, -0.32 }, { -1.05, -0.18 } }, 3), z, 0.05), c(20, 24, 70), 40 }, { G.move(plate(outline(0.16, 0.42, 0.06), 0.3, 0.05), CF(0.5, 0.98, 0.1) * rz(-12)), c(20, 24, 70) } })
		end, ALL, "Stud", { at = CF(0.12, 3.98, 0.42) * rz(6) })
		-- the arm with the brush paints small strokes
		local arm = who:limb("Paint", CF(1.75, 1.75, 0.45), "turn z 6 3")
		arm:mesh("painter.armR", function() return (puff(smooth({ { -0.4, 0.3 }, { 0.3, 0.55 }, { 0.75, 1.2 }, { 1.25, 1.25 }, { 1.35, 0.75 }, { 0.85, 0.05 }, { 0.1, -0.35 }, { -0.4, -0.3 } }, 3), 0.85, { p = 2.6, mid = { 0.45, 0.4 } })) end, PINK, "Stud", { crease = 60 })
		local handR = V(0.92, 1.0, 0.5)
		-- the tip of the brush touches the top edge of the picture: from the hand to the tip in this direction
		local tip = V(2.85, PH / 2 + 2.75 - 1.75 + 0.05, 0.5) -- in the field of the arm
		local far = Vector2.new(tip.X - handR.X, tip.Y - handR.Y)
		local brush = arm:turn(CF(handR) * rz(-math.deg(math.atan2(far.X, far.Y))))
		brush:mesh("painter.brush", function()
			local L = far.Magnitude
			local function stick(pts, col, cr) return { G.lathe(pts, { n = few(12, 7) }), col, cr or 40 } end
			local hair = {}
			for i, q in { { 0.36, 0 }, { 0.54, 0.35 }, { 0.55, 0.75 }, { 0.36, 1.2 }, { 0.0, 1.62 } } do hair[i] = { q[1], L - 1.62 + q[2] } end
			return tint({ stick({ { 0, -2.0 }, { 0.12, -1.95 }, { 0.2, -1.2 }, { 0.26, 0.2 }, { 0.22, L - 2.1 } }, c(34, 116, 62)), stick({ { 0.22, L - 2.15 }, { 0.27, L - 2.1 }, { 0.27, L - 1.95 }, { 0.3, L - 1.9 }, { 0.38, L - 1.56 } }, c(234, 188, 76)), stick(hair, function(i, n) return i > n * 0.5 and c(40, 160, 226) or c(246, 236, 212) end, 60) })
		end, ALL, "Gloss")
		-- the other hand holds a pencil that is longer than Winklo
		local rest = who:limb("Pencil", CF(-1.7, 1.75, 0.55), "turn z 4 3.7 sine 0.35")
		rest:mesh("painter.armL", function() return (puff(smooth({ { 0.4, 0.35 }, { -0.4, 0.4 }, { -1.05, 0.1 }, { -1.3, -0.35 }, { -0.95, -0.7 }, { -0.3, -0.5 }, { 0.4, -0.35 } }, 3), 0.85, { p = 2.6 })) end, PINK, "Stud", { crease = 60 })
		rest:mesh("painter.pencil", function()
			local function part(pts, col, cr) return { G.lathe(pts, { n = 6 }), col, cr or 20 } end
			local t = { part({ { 0.34, -1.9 }, { 0.34, 2.3 } }, function(i) return floor((i - 1) / 2) % 2 == 0 and c(246, 178, 40) or c(222, 144, 26) end), part({ { 0.36, 2.3 }, { 0.36, 2.62 } }, SILVER), part({ { 0.33, 2.62 }, { 0.33, 2.95 }, { 0.2, 3.08 }, { 0, 3.1 } }, c(238, 120, 130)), part({ { 0.12, -2.6 }, { 0.34, -1.9 } }, c(240, 212, 164)), part({ { 0, -2.95 }, { 0.12, -2.6 } }, INK) }
			return tint(t)
		end, ALL, "Gloss", { at = CF(-0.95, -0.25, 0.75) * rz(-40) })

		-- gray panel, screwed on
		local panel = k:turn(CF(0, -5.0, 0.08))
		panel:mesh("painter.panel", function()
			local w, h, b = 10.8, 6.5, 0.18
			local t = { { raised(plate(outline(w - 2 * b, h - 2 * b, 0.05, 2), 0.05), 0.2), c(204, 206, 212) } }
			local o, i = { { w / 2, h / 2 }, { -w / 2, h / 2 }, { -w / 2, -h / 2 }, { w / 2, -h / 2 } }, { { w / 2 - b, h / 2 - b }, { -w / 2 + b, h / 2 - b }, { -w / 2 + b, -h / 2 + b }, { w / 2 - b, -h / 2 + b } }
			for q = 1, 4 do local n = q % 4 + 1; table.insert(t, { plate({ o[q], o[n], i[n], i[q] }, 0.3, 0.04), q <= 2 and c(236, 238, 242) or c(110, 114, 122) }) end
			return tint(t, 20)
		end, ALL, "Stud")
		panel:mesh("painter.screws" .. screws, function()
			local t = {}
			for i, q in { { -4.62, 2.47, 20 }, { 4.62, 2.47, -35 }, { -4.62, -2.47, 60 }, { 4.62, -2.47, 5 } } do
				if i <= screws then
					table.insert(t, { G.move(G.lathe({ { 0.62, 0 }, { 0.6, 0.05 }, { 0.48, 0.07 }, { 0.47, 0.16 }, { 0.32, 0.28 }, { 0, 0.33 } }, { n = few(18, 9) }), CF(q[1], q[2], 0) * rx(90)), c(98, 102, 112), 40 })
					table.insert(t, { G.move(G.cube(0.74, 0.14, 0.1), CF(q[1], q[2], 0.3) * rz(q[3])), c(30, 31, 38) })
				end
			end
			return tint(t)
		end, ALL, "Gloss", { at = CF(0, 0, 0.25) })
		panel:mesh("painter.lines", function() return join({ line(-3.6, 3.6, 2.35, 0.2), line(-3.6, 3.8, 1.8, 0.2), line(-3.6, 1.9, 1.25, 0.2), line(-3.8, 3.8, -2.15, 0.15), G.move(plate({ { -0.42, -0.07 }, { 0.25, -0.07 }, { 0.5, 0 }, { 0.25, 0.07 }, { -0.42, 0.07 } }, 0.06), CF(3.3, -2.62, 0) * rz(35)) }) end, c(30, 30, 38), "Smooth", { at = CF(0, 0, 0.25) })
		panel:mesh("painter.sign" .. sign, function() -- written by hand
			local first = sign == "Wim" and { { -0.25, 1.5 }, { 0.1, 1.7 }, { 0.45, 0.2 }, { 0.62, 0.0 }, { 1.05, 1.15 }, { 1.2, 1.2 }, { 1.45, 0.15 }, { 1.65, 0.02 }, { 2.35, 1.8 }, { 2.7, 1.75 } } or { { 0.35, 1.5 }, { 0.75, 1.7 }, { 1.25, 0.2 }, { 1.45, 0.0 }, { 2.3, 1.8 }, { 2.7, 1.75 } }
			local t = {}
			for _, q in { first, { { 2.45, 0.85 }, { 2.75, 0.95 }, { 2.72, 0.2 }, { 2.95, 0.02 }, { 3.3, 0.4 }, { 3.5, 0.95 }, { 3.55, 0.05 }, { 3.6, 0.6 }, { 3.95, 0.98 }, { 4.12, 0.7 }, { 4.12, 0.05 }, { 4.2, 0.6 }, { 4.55, 0.98 }, { 4.75, 0.7 }, { 4.72, 0.2 }, { 4.95, 0.02 }, { 5.4, 0.35 } } } do table.insert(t, band(curve(q, 5), 0.2, 0.1)) end
			table.insert(t, coin(0.15, 0.1, 2.88, 1.4, 10))
			table.insert(t, band(curve({ { -0.5, -0.45 }, { 1.6, -0.28 }, { 4.2, -0.36 }, { 5.9, -0.18 }, { 4.6, -0.55 } }, 5), 0.13, 0.09))
			return G.move(G.scale(join(t), 1.05, 1.05, 1), CF(-2.75, -0.95, 0))
		end, c(24, 28, 84), "Gloss", { at = CF(0, 0, 0.26) })
		k:mesh("painter.foot", function() return join({ line(-5.3, -2.4, -8.38, 0.12), star(0.13, 0.05, 4.9, -8.38), star(0.13, 0.05, 5.25, -8.38) }) end, c(30, 30, 38), "Smooth", { at = CF(0, 0, 0.1) })
		seriesback(back)
	end)
end
