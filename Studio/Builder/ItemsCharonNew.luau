--[[ REAL OR FAKE - trial file: the third version of the Bugnotti Charon. Moves into ItemsCars.luau when it is better than the old one. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local max, min, abs, sqrt, sin, cos, rad, clamp = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.clamp
	local BLACK, GLASS, RUBBER, SILVER, CHROME = c(18, 19, 24), c(16, 22, 34), c(26, 27, 31), c(128, 133, 142), c(136, 141, 150)
	local shell = G.shell
	local function lerp(a, b, k) return a + (b - a) * k end

	------------------------------------------------------------------------------------------------
	-- BUGNOTTI CHARON: two-tone blue hypercar, big silver C on both sides, horseshoe nose, four square lamps on each side, one red light over the whole back.
	-- Measured on five photos: front axle at 24 % of the length, rear axle at 84 %, windshield 25 to 42 %, highest roof 51 %, C furthest back at 74 %
	Items.add("bugnotticharon", { name = "Bugnotti Charon", family = "Cars", level = "Legendary", yaw = 35 }, function(s)
		local SKY, NAVY, LINE = c(12, 122, 206), c(14, 22, 66), s:check("color", CHROME, c(206, 146, 44))
		local WHITE, EDGE = c(255, 255, 255), c(196, 202, 212)
		local FX, RX, FR, RR = -7.3, 9.4, 2.16, 2.24
		local ROOM = { V(-14.3, 0.1, -6.6), V(13.9, 7.7, 6.6) }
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
		local body = shell({
			from = -14, to = 13.5, low = { { -14, 1.05 }, { -11, 1.15 }, { -9, 0.95 }, { 11, 0.95 }, { 12, 1.7 }, { 13.5, 2.2 } },
			round = { { -14, 0.55 }, { -12.6, 0.8 }, { -11, 1.2 }, { -8, 1.5 }, { -4, 1.1 }, { 1, 0.9 }, { 4.5, 1.4 }, { 7, 2 }, { 10, 2 }, { 12, 1.5 }, { 13.5, 1.15 } },
			mid = { { -14, 3.62 }, { -13.3, 3.92 }, { -12, 4.36 }, { -10, 4.86 }, { -8, 5.2 }, { -6, 5.3 }, { 0, 5.2 }, { 5, 5.2 }, { 9, 5.5 }, { 13.5, 5.2 } },
			edge = { { -14, 3.45 }, { -13.4, 3.78 }, { -12.6, 4.22 }, { -11.6, 4.72 }, { -10.4, 5.18 }, { -9, 5.52 }, { -7.3, 5.68 }, { -5.6, 5.58 }, { -4, 5.38 }, { -1, 5.24 }, { 2, 5.32 }, { 4.5, 5.6 }, { 7, 5.92 }, { 9.4, 5.98 }, { 11.5, 5.8 }, { 13.5, 5.42 } },
			wide = { { -14, 1.8 }, { -13.75, 2.75 }, { -13.3, 3.85 }, { -12.7, 4.8 }, { -12, 5.45 }, { -11.1, 5.9 }, { -10, 6.12 }, { -7.3, 6.22 }, { -5.4, 6.12 }, { -3.6, 5.88 }, { -1, 5.72 }, { 2, 5.74 }, { 5, 6 }, { 7.4, 6.28 }, { 9.4, 6.36 }, { 11.4, 6.3 }, { 13.5, 6.05 } },
			foot = { { -14, 1.7 }, { -13.3, 3.6 }, { -12, 5.25 }, { -11, 5.75 }, { -9.6, 6.05 }, { -5, 5.95 }, { -3.4, 5.6 }, { 2, 5.45 }, { 5, 5.8 }, { 7, 6.18 }, { 11.8, 6.2 }, { 13.5, 5.9 } },
			arches = { { FX, FR, FR + 0.2 }, { RX, RR, RR + 0.2 } },
		})
		local cabin = shell({
			from = -7.3, to = 13.3, low = 4.4, bulge = 1.25, round = { { -7.3, 0.4 }, { -4, 0.6 }, { 0, 0.8 }, { 4, 0.9 }, { 8, 1.2 }, { 13.3, 0.9 } },
			mid = { { -7.3, 5.22 }, { -6, 5.74 }, { -4, 6.44 }, { -2.2, 6.99 }, { -0.8, 7.31 }, { 0.4, 7.44 }, { 2, 7.44 }, { 4, 7.27 }, { 6, 6.98 }, { 8, 6.62 }, { 10, 6.22 }, { 12, 5.76 }, { 13.3, 5.4 } },
			edge = { { -7.3, 5.1 }, { -5.6, 5.34 }, { -4.3, 5.56 }, { -3.2, 5.98 }, { -2.2, 6.38 }, { -1, 6.73 }, { 0.4, 6.95 }, { 2.4, 6.99 }, { 4, 6.82 }, { 6, 6.5 }, { 8, 6.18 }, { 10, 5.86 }, { 12, 5.5 }, { 13.3, 5.2 } },
			wide = { { -7.3, 2.5 }, { -6.6, 3.35 }, { -5.6, 3.95 }, { -4.3, 4.3 }, { -2.2, 3.95 }, { 0.4, 3.55 }, { 3, 3.42 }, { 6, 3.5 }, { 8, 3.5 }, { 10, 3.3 }, { 12, 2.9 }, { 13.3, 2.5 } },
			foot = { { -7.3, 2.8 }, { -5.6, 4.35 }, { -4.3, 4.9 }, { -2, 5.02 }, { 2, 5.02 }, { 5, 5.1 }, { 8, 5 }, { 10, 4.6 }, { 13.3, 3.6 } },
		})
		local L, K = body.line, cabin.line
		local function rr(x) return max(0.05, min(K.round(x), K.wide(x) * 0.7, (K.edge(x) - 4.4) * 0.8)) end -- how round the edge of the roof is
		local function flat(x) return K.wide(x) - rr(x) end -- half width of the roof up to that edge
		local function mid(p) return V(clamp(p.X, -4.5, 9), 4.6, p.Z * 0.35) end -- a point inside the cabin

		------------------------------ the silver C: along the roof, round behind the window, down and forward on the sill
		local CX = { { -4.35, 5.42 }, { -3.3, 5.93 }, { -2.2, 6.36 }, { -0.9, 6.74 }, { 0.6, 6.95 }, { 2.4, 6.97 }, { 3.9, 6.78 }, { 5.2, 6.32 }, { 6.2, 5.6 }, { 6.72, 4.7 }, { 6.6, 3.8 }, { 5.95, 3.05 }, { 4.8, 2.44 }, { 3, 1.98 }, { 0.6, 1.7 }, { -2, 1.55 }, { -4.75, 1.5 } }
		local function onCar(x, y) return y > L.edge(x) and max(cabin.side(x, y).Z, y < L.edge(x) + 0.5 and lerp(L.wide(x) - L.round(x), cabin.side(x, y).Z, clamp((y - L.edge(x)) * 2, 0, 1)) or 0) or max(body.side(x, y).Z, cabin.side(x, y).Z) end
		local cee = {}
		do
			local pts = {}
			for _, q in CX do table.insert(pts, V(q[1], q[2], 0)) end
			pts = smooth(pts, 3)
			local z = {}
			for i, p in pts do z[i] = onCar(p.X, p.Y) end
			for _ = 1, 2 do local n = {}; for i in z do n[i] = max(z[i], ((z[i - 1] or z[i]) + z[i] + (z[i + 1] or z[i])) / 3) end; z = n end
			for i, p in pts do cee[i] = V(p.X, p.Y, z[i] + 0.03) end
			table.insert(cee, 1, V(-4.8, 5.02, cee[1].Z - 0.1)) -- the front end disappears in the hood
		end
		s:mesh("charon.cline", function() return G.both(G.tube(cee, 0.16, { n = 7 })) end, LINE, "Chrome")
		local function backOfC(y) -- where the lower, rear half of the C is at this height
			local best = 4
			for i = 2, #cee do local a, b = cee[i - 1], cee[i]; if (a.Y - y) * (b.Y - y) <= 0 and max(a.X, b.X) > 2.5 and a.Y < 6 and abs(a.Y - b.Y) > 1e-4 then best = lerp(a.X, b.X, (y - a.Y) / (b.Y - a.Y)) end end
			return best
		end
		local function overC(x) -- how high the upper half of the C is there
			for i = 2, #cee do local a, b = cee[i - 1], cee[i]; if (a.X - x) * (b.X - x) <= 0 and a.Y > 4.6 and abs(a.X - b.X) > 1e-4 then return lerp(a.Y, b.Y, (x - a.X) / (b.X - a.X)) end end
			return 4.7
		end
		local fence = {} -- the C and a line round the front of the car. Everything inside is light blue
		for _, p in cee do table.insert(fence, { p.X, p.Y }) end
		for _, q in { { -4.75, 0 }, { -15, 0 }, { -15, 9 }, { -4.8, 9 } } do table.insert(fence, q) end
		local function inside(p) -- how far inside
			local x, y, best, odd = p.X, p.Y, 1e9, false
			for i, a in fence do
				local b = fence[i % #fence + 1]
				local dx, dy = b[1] - a[1], b[2] - a[2]
				local k = clamp(((x - a[1]) * dx + (y - a[2]) * dy) / max(dx * dx + dy * dy, 1e-9), 0, 1)
				best = min(best, (x - a[1] - dx * k) ^ 2 + (y - a[2] - dy * k) ^ 2)
				if (a[2] > y) ~= (b[2] > y) and x < dx * (y - a[2]) / dy + a[1] then odd = not odd end
			end
			return (odd and 1 or -1) * sqrt(best)
		end
		------------------------------ paint: one skin over the whole car, cut exactly along the C. The fake: dark blue runs over the line onto the door
		local scoop = G.curve({ { 1, 0 }, { 2.4, 0 }, { 3, 0.32 }, { 3.8, 0.66 }, { 4.7, 0.92 }, { 5.4, 1.06 }, { 6.2, 1.1 } }) -- how wide the dark air scoop in front of the C is
		local spilled = s:check("seams", false, true)
		s:studded(spilled and "charon.spilled" or "charon.body", function()
			local front, rear = G.split(body.mesh(-14, 13.5, 0.62), inside)
			local door, duct = G.split(front, function(p) return backOfC(p.Y) - scoop(p.Y) - p.X end)
			local list = { { door, SKY }, { duct, BLACK }, { rear, NAVY } }
			if spilled then
				local clean, over = G.split(door, function(p) return p.X < 1 and 1 or backOfC(p.Y) - 2.7 - 0.5 * sin(p.Y * 3.1) - 0.24 * sin(p.Y * 7.7) - p.X end)
				list[1][1] = clean
				table.insert(list, { over, NAVY })
			end
			return G.tint(list)
		end, WHITE, "Paint", { room = ROOM, bump = 0.75 })
		s:box(0.4, 0.5, 0, 24.6, 2.4, 7.6, BLACK, "Smooth") -- floor
		s:mesh("charon.wells", function() -- dark discs behind the wheels, so nobody can look through the car
			local function well(x, r, z) return G.move(G.extrude(G.arc(0, 0, r + 0.2, -35, 215, 20), 1), CF(x, r, z - 0.6)) end
			return G.both(G.join(well(FX, FR, 4.31), well(RX, RR, 4.05)))
		end, BLACK, "Smooth")
		s:mesh("charon.lips", function() -- rolled edge of the wheel arches in the color of the car
			local function lip(cx, cy, r) local pts = {}; for i = 0, 18 do local a = rad(lerp(-14, 194, i / 18)); local x, y = cx + cos(a) * r, cy + sin(a) * r; table.insert(pts, V(x, y, body.side(x, y).Z - 0.03)) end; return G.both(G.tube(pts, 0.1, { n = 5 })) end
			return G.tint({ { lip(FX, FR, FR + 0.2), SKY }, { lip(RX, RR, RR + 0.2), NAVY } }, 60)
		end, WHITE, "Gloss")
		s:mesh("charon.lines", function() -- door gaps, handle, hood lines, bright edge of the door at the scoop
			local function line(x0, y0, x1, y1, w) return body.panel(function(p, t) local y = lerp(y0, y1, p); return body.side(lerp(x0, x1, p) + (t - 0.5) * w, y) end, { nu = 7, nv = 1, out = 0.035 }) end
			local dark = G.both(G.join(line(-4.25, 5.2, -4.1, 1.6, 0.09), line(3.5, 5.3, 1.9, 1.85, 0.09), body.panel(function(p, t) local x = lerp(-13.55, -6.2, p); local z = lerp(1.15, 3.95, p ^ 0.75); return body.top(x, z + t * 0.09) end, { nu = 16, nv = 1, out = 0.03 }),
				body.panel(function(p, t) return body.side(lerp(1.62, 2.86, p), lerp(3.98, 4.34, t)) end, { nu = 2, nv = 1, out = 0.03 })))
			local grip = G.both(body.panel(function(p, t) return body.side(lerp(1.72, 2.76, p), lerp(4.1, 4.28, t)) end, { nu = 2, nv = 1, out = 0.13 }))
			local pts = {}
			for i = 0, 10 do local y = lerp(2.75, 5.3, i / 10); local x = backOfC(y) - scoop(y); table.insert(pts, V(x, y, body.side(x, y).Z + 0.01)) end
			return G.tint({ { dark, Items.shade(SKY, 0.32) }, { grip, SKY }, { G.both(G.tube(pts, 0.07, { n = 5 })), Items.shade(SKY, 1.12) } })
		end, WHITE, "Smooth")

		------------------------------ roof: a thin skin, open over the engine
		local function low(x) return x < 3.4 and K.edge(x) - 0.04 or x < 6.7 and overC(x) or 4.7 end
		local function over(x, t, d) -- t = -1 .. 1 from one lower edge over the roof to the other
			local w, e, r, y = K.wide(x), K.edge(x), rr(x), low(x)
			local f, ang, side = w - r, y >= e and 0 or y > e - r and math.acos((y - e + r) / r) or math.pi / 2, max(0, e - r - y)
			local l, p = abs(t) * (f + ang * r + side), nil
			if l <= f then p = cabin.top(x, l) elseif l <= f + r * math.pi / 2 then local a = (l - f) / r; p = V(x, e - r + r * cos(a), f + r * sin(a)) else p = cabin.side(x, e - r - (l - f - r * math.pi / 2)) end
			return V(p.X, p.Y, t < 0 and -p.Z or p.Z)
		end
		local function hatch(x, z) return min(x - 5.5, 9.9 - x, abs(z) - 0.5, lerp(2.5, 1.65, (x - 5.5) / 4.4) - abs(z)) end -- the two openings over the engine
		s:studded("charon.roof", function()
			local skin = G.skin(function(p, t)
				local q = 2 * t - 1
				return over(lerp(-1.95, 13.3, p) + 0.42 * q * q * max(0, 1 - p * 8), q)
			end, { nu = 28, nv = 18, out = 0, deep = 0.16, mid = mid })
			local _, rest = G.split(skin, function(p) return hatch(p.X, p.Z) end)
			return rest
		end, NAVY, "Paint", { room = ROOM, bump = 0.75 })
		s:mesh("charon.spine", function() return G.skin(function(p, t) return cabin.top(lerp(-1.8, 12.2, p), lerp(-0.3, 0.3, t)) + V(0, 0.2 * min(1, p * 5, (1 - p) * 4) * (1 - (2 * t - 1) ^ 2 * 0.55), 0) end, { nu = 18, nv = 4, out = 0.02, mid = cabin.mid }) end, NAVY, "Smooth")
		s:mesh("charon.engine", function() -- a dark well, in it the silver intake pipes and blue covers
			local list = { { G.both(G.skin(function(p, t) return cabin.top(lerp(5.2, 10.1, p), lerp(0.1, 2.8, t)) - V(0, 0.62, 0) end, { nu = 5, nv = 3, out = 0, deep = 0.1, mid = V(7, 0, 1) })), BLACK } }
			local back, main = Items.rx(0), {}
			for i, x in { 5.7, 5.95, 7, 8.2, 9.3, 9.6 } do main[i] = cabin.top(x, 1).X * 0 == 0 and V(x, cabin.top(x, 1).Y - ((i == 1 or i == 6) and 0.62 or 0.36), lerp(1.3, 1.02, (x - 5.7) / 3.9)) end
			table.insert(list, { G.both(G.tube(main, { 0.18, 0.36, 0.4, 0.38, 0.32, 0.16 }, { n = 9, flat = 0.8 })), SILVER }) -- the big intake pipe on each side
			for _, x in { 6.35, 7.1, 7.85, 8.6 } do
				local y, z, z1 = cabin.top(x, 1).Y - 0.36, lerp(1.3, 1.02, (x - 5.7) / 3.9), lerp(2.35, 1.6, (x - 5.5) / 4.4)
				table.insert(list, { G.both(G.move(G.lathe({ { 0.43, -0.07 }, { 0.43, 0.07 } }, { n = 12 }), CF(x, y, z) * rz(90) * Items.CF())), Items.shade(SKY, 0.85) }) -- blue clamps round it
				table.insert(list, { G.both(G.tube({ V(x, y - 0.05, z + 0.3), V(x, y - 0.14, lerp(z, z1, 0.7)), V(x, y - 0.4, z1 + 0.2) }, 0.13, { n = 6 })), c(74, 78, 90) })
			end
			return G.tint(list, 60)
		end, WHITE, "Gloss")
		s:mesh("charon.hatches", function() -- dark frame round both openings
			local pts = {}
			local q = { { 5.5, 0.5 }, { 9.9, 0.5 }, { 9.9, 1.65 }, { 5.5, 2.5 } }
			for i, a in q do local b = q[i % 4 + 1]; for k = 0, 5 do local x, z = lerp(a[1], b[1], k / 6), lerp(a[2], b[2], k / 6); table.insert(pts, cabin.top(x, z) + V(0, -0.02, 0)) end end
			return G.both(G.tube(pts, 0.1, { n = 5, closed = true }))
		end, BLACK, "Smooth")

		------------------------------ glass: one curved visor between the hood, the roof and the C on both sides, side windows, dark rear windows
		local function onC(x) -- a point just under the upper half of the C, the visor ends there
			for i = 2, #cee do local a, b = cee[i - 1], cee[i]; if (a.X - x) * (b.X - x) <= 0 and a.Y > 4.6 and abs(a.X - b.X) > 1e-4 then return a:Lerp(b, (x - a.X) / (b.X - a.X)) - V(0, 0.06, 0.1) end end
			return cee[1]
		end
		local function visor(p, q) -- p = 0 .. 1 from the hood up to the roof, q = -1 .. 1 across
			local k = abs(q)
			local function raw(h) local e, x = onC(lerp(-4.6, -1.4, h)), lerp(-6.95, -1.8, h); return V(lerp(x, e.X, k ^ 2.1), lerp(K.mid(x), e.Y, k ^ 2.6), q * e.Z) end
			local a, b, m = raw(0), raw(1), raw(p)
			local z, r = abs(b.Z), rr(b.X)
			local roof = z <= flat(b.X) and cabin.top(b.X, z).Y or K.edge(b.X) - r + sqrt(max(0, r * r - (z - flat(b.X)) ^ 2))
			return m + V(0, (body.top(a.X, min(abs(a.Z), 4.7)).Y - a.Y) * (1 - p) ^ 2 + (roof - b.Y) * p * p * (1 - k ^ 6), 0) -- meets the hood and the roof exactly
		end
		local function ledge(p, t) -- black strip in front of it on the hood, p = 0 .. 1 forward
			local q = 2 * t - 1
			local a, d = visor(0, q), visor(0, q + 0.02) - visor(0, q - 0.02)
			local at = a + V(-d.Z, 0, d.X).Unit * lerp(-0.06, lerp(0.36, 0.1, q ^ 4), p)
			return V(at.X, body.top(at.X, clamp(at.Z, -4.75, 4.75)).Y, at.Z)
		end
		s:mesh("charon.windshield", function() return G.skin(function(p, t) return visor(lerp(0.03, 1, p), 2 * t - 1) end, { nu = 6, nv = 16, out = -0.04, deep = 0.05, mid = mid }) end, GLASS, "Gloss", { t = 0.5 })
		s:mesh("charon.windows", function() return G.both(G.skin(function(p, t) local x = lerp(-3.95, 3.35, p); return cabin.side(x, lerp(5.15, K.edge(x) - 0.03, t)) end, { nu = 10, nv = 4, out = -0.05, deep = 0.05, mid = mid })) end, GLASS, "Gloss", { t = 0.5 })
		s:mesh("charon.blackglass", function() -- the rear windows, the edge of the windshield and the wipers are black
			local rear = G.both(G.skin(function(p, t) local x = lerp(3.3, 6.3, p); return cabin.side(x, lerp(5.1, x < 3.5 and K.edge(x) - 0.03 or overC(x) - 0.03, t)) end, { nu = 8, nv = 4, out = 0, deep = 0.12, mid = mid }))
			local cowl = G.join(G.skin(ledge, { nu = 1, nv = 20, out = 0.05, deep = 0.1, mid = mid }), G.skin(function(p, t) return visor(p * 0.09, 2 * t - 1) end, { nu = 1, nv = 20, out = 0.03, deep = 0.08, mid = mid }))
			local top = G.skin(function(p, t) return visor(lerp(0.94, 1.03, p), 2 * t - 1) end, { nu = 1, nv = 14, out = 0.02, deep = 0.08, mid = mid })
			local pillar = G.both(G.skin(function(p, t) local y = lerp(5.1, 6.93, t); return cabin.side(lerp(3.15, 3.5, p) - (y - 5.1) * 0.12, y) end, { nu = 1, nv = 4, out = 0.05, deep = 0.15, mid = mid }))
			local arms = {}
			for _, w in { { 0.47, 0.2 }, { 0.62, 0.86 } } do
				local pts = {}
				for i = 0, 5 do pts[i + 1] = visor(lerp(0.02, 0.16, (i / 5) ^ 1.3), 2 * lerp(w[1], w[2], i / 5) - 1) + V(0, 0.11, 0) end
				table.insert(arms, G.tube(pts, 0.06, { n = 5 }))
			end
			return G.tint({ { rear, GLASS }, { cowl, BLACK }, { top, BLACK }, { pillar, BLACK }, { G.join(arms[1], arms[2]), c(34, 36, 43) } })
		end, WHITE, "Gloss")
		s:mesh("charon.seal", function() -- black rubber under the C, round the windows and along the doors
			local up, belt = {}, {}
			for _, p in cee do if p.Y > 5.35 and p.X < 6.4 then table.insert(up, p + V(0, -0.05, -0.12)) end end
			for i = 0, 9 do local x = lerp(-4, 6.1, i / 9); table.insert(belt, V(x, max(5.28, L.edge(x) - 0.02), cabin.side(x, 5.3).Z + 0.02)) end
			return G.both(G.join(G.tube(up, 0.2, { n = 5 }), G.tube(belt, 0.09, { n = 5 })))
		end, BLACK, "Smooth")

		------------------------------ cockpit: two blue quilted seats, dashboard, steering wheel, the arc between the seats
		s:mesh("charon.cockpit", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			put(G.skin(function(p, t) local x = lerp(-6.6, 3.6, p); return V(x, body.top(x, (2 * t - 1) * 3.6).Y + 0.03, (2 * t - 1) * (cabin.side(x, 5.35).Z - 0.12)) end, { nu = 12, nv = 8, out = 0, deep = 0.05, mid = V(-1, 0, 0) }), c(24, 26, 33)) -- floor
			local wall = {}
			for _, q in { -1, -0.9, -0.7, -0.4, 0, 0.4, 0.7, 0.9, 1 } do local p = over(3.4, q); table.insert(wall, { p.Z, p.Y - 0.18 }) end
			table.insert(wall, { cabin.side(3.4, 5.2).Z - 0.12, 5.1 }); table.insert(wall, 1, { 0.12 - cabin.side(3.4, 5.2).Z, 5.1 })
			put(G.move(G.extrude(wall, 0.1), CF(3.5, 0, 0) * ry(-90)), c(26, 28, 36)) -- wall behind the seats
			put(G.move(G.extrude(G.roundRect(1.5, 0.95, 0.4, 5), 6, { bevel = 0.2 }), CF(-3.4, 5.36, 0)), c(30, 32, 40)) -- dashboard
			put(G.move(G.extrude(G.roundRect(0.9, 0.6, 0.28, 4), 1.7, { bevel = 0.1 }), CF(-3.05, 5.9, 1.7)), c(40, 42, 52)) -- instruments
			for _, z in { -1.72, 1.72 } do
				local at = CF(1.35, 4.8, z) * rz(-20) * ry(-90)
				local shape = { { -0.95, 0 }, { 0.95, 0 }, { 1.12, 0.7 }, { 1.08, 1.4 }, { 0.72, 2.0 }, { 0.42, 2.25 }, { -0.42, 2.25 }, { -0.72, 2.0 }, { -1.08, 1.4 }, { -1.12, 0.7 } }
				local small = {}
				for i, q in shape do small[i] = { q[1] * 0.76, 0.1 + q[2] * 0.86 } end
				put(G.move(G.extrude(shape, 0.5, { bevel = 0.14 }), at), c(32, 34, 42))
				put(G.move(G.extrude(small, 0.14, { bevel = 0.05 }), at * CF(0, 0, 0.29)), c(22, 128, 206))
				for _, k in { -1, 1 } do put(G.move(G.extrude(G.circle(0.17, 10), 0.06), at * CF(k * 0.46, 1.56, 0.36)), BLACK) end -- the two holes beside the head
			end
			put(G.move(G.lathe(G.circle(0.07, 6, 0.62, 0), { n = 22, closed = true }), CF(-2.35, 5.95, 1.7) * rz(68)), c(48, 50, 60)) -- steering wheel
			put(G.move(G.join(G.cube(0.1, 0.1, 1.2), G.cube(0.62, 0.1, 0.12), G.lathe({ { 0.2, -0.06 }, { 0.2, 0.08 }, { 0, 0.1 } }, { n = 10 })), CF(-2.35, 5.95, 1.7) * rz(68)), c(60, 63, 74))
			put(G.tube({ V(-2.9, 5.7, 0), V(-1.6, 5.75, 0), V(0.2, 5.95, 0), V(1.6, 6.4, 0), V(2.5, 7.1, 0) }, 0.09, { n = 6 }), EDGE) -- the arc
			return G.tint(list)
		end, WHITE, "Smooth")

		------------------------------ nose: horseshoe with net and our own sign (a ferryman in his boat), lamps, openings, silver blades, black splitter
		local function shoe(k)
			local t = {}
			for _, q in G.arc(0, 0.1, 1.4 + k, 0, 180, 18) do table.insert(t, { q[1], q[2] * 0.96 }) end
			for _, q in { { -1.3 - k * 0.95, -0.7 }, { -1.08 - k * 0.9, -1.2 - k * 0.7 }, { -0.92 - k * 0.5, -1.32 - k }, { 0.92 + k * 0.5, -1.32 - k }, { 1.08 + k * 0.9, -1.2 - k * 0.7 }, { 1.3 + k * 0.95, -0.7 } } do table.insert(t, q) end
			return t
		end
		local nose = CF(-14.06, 2.32, 0) * ry(-90) * rx(-8)
		s:mesh("charon.shoe", function() return G.frame(shoe(0.17), shoe(0), 0.62, { bevel = 0.06 }) end, CHROME, "Chrome", { at = nose })
		s:mesh("charon.net", function() -- crossed bars, only inside the horseshoe, on a black plate
			local list = {}
			for _, d in { 1, -1 } do for i = -9, 9 do
				local a, b
				for k = 0, 60 do
					local y = lerp(-1.3, 1.4, k / 60)
					local x = i * 0.42 + d * y * 1.6
					local half = y > 0.1 and sqrt(max(0, 1.4 ^ 2 - ((y / 0.96) - 0.1) ^ 2)) or lerp(1.0, 1.4, clamp((y + 1.3) / 1.4, 0, 1))
					if abs(x) < half - 0.03 then a = a or V(x, y, 0); b = V(x, y, 0) end
				end
				if a and b and (b - a).Magnitude > 0.25 then
					local m, l = (a + b) / 2, (b - a).Magnitude
					table.insert(list, G.move(G.cube(l, 0.07, 0.08), CFrame.new(m + V(0, 0, 0.14 + 0.01 * d)) * CFrame.Angles(0, 0, math.atan2(b.Y - a.Y, b.X - a.X))))
				end
			end end
			return G.tint({ { G.move(G.extrude(shoe(0.04), 0.4), CF(0, 0, -0.12)), BLACK }, { G.join(table.unpack(list)), c(60, 63, 75) } })
		end, WHITE, "Smooth", { at = nose })
		s:mesh("charon.boat", function() -- the ferryman in his boat
			local out, inn = G.arc(0, 0.62, 0.78, 222, 318, 12), G.arc(0, 0.9, 0.86, 311, 229, 12)
			for _, q in inn do table.insert(out, q) end
			local oar = CFrame.new(0.3, 0.02, 0.03) * CFrame.Angles(0, 0, rad(38))
			return G.join(G.extrude(out, 0.14), G.extrude({ { -0.24, -0.1 }, { 0.06, -0.1 }, { 0.02, 0.24 }, { -0.16, 0.24 } }, 0.12), G.move(G.extrude(G.circle(0.115, 12), 0.12), CFrame.new(-0.07, 0.37, 0)),
				G.move(G.cube(0.07, 1.0, 0.1), oar), G.move(G.extrude(G.circle(0.13, 12), 0.1), oar * CFrame.new(0, -0.52, 0)))
		end, c(206, 212, 220), "Gloss", { at = nose * CF(0, 0.72, 0.26) })
		local bow = {}
		do
			local at, sum = {}, 0
			for i = 0, 80 do local x = lerp(-13.86, -10.9, i / 80); local z = L.wide(x); if i > 0 then sum += sqrt((x - at[i].x) ^ 2 + (z - at[i].z) ^ 2) end; at[i + 1] = { x = x, z = z, l = sum } end
			for i, q in at do bow[i] = { q.l / sum, q.x } end
		end
		local onBow = G.curve(bow) -- 0 = beside the horseshoe, 1 = round the corner, before the wheel
		local function lampY(p, t) return lerp(lerp(3.0, 3.62, p), lerp(3.3, 4.2, p ^ 0.8), t) end
		local function lampX(p) return onBow(lerp(0.2, 0.86, p)) end
		local function low2(p, t) return body.side(onBow(lerp(0.12, 0.92, p)), t) end
		s:mesh("charon.lamps", function() -- dark lamp housings and the net openings below them
			local list = {}
			for _, d in { 0, 1 } do for i = 0, 7 do
				table.insert(list, body.panel(function(p, t) local q = (i + (d == 0 and p or 1 - p)) / 8; return low2(clamp(q + (t - 0.5) * 0.018, 0, 1), lerp(lerp(1.62, 2.12, q), lerp(2.24, 2.68, q), p)) end, { nu = 2, nv = 1, out = 0.09, deep = 0.02 }))
			end end
			return G.tint({ { body.pair(function(p, t) return body.side(lampX(p), lampY(p, t)) end, { nu = 9, nv = 3, out = 0.05 }), c(20, 23, 31) },
				{ body.pair(function(p, t) return low2(p, lerp(lerp(1.62, 2.12, p), lerp(2.24, 2.68, p), t)) end, { nu = 8, nv = 2, out = 0.04 }), BLACK }, { G.both(G.join(table.unpack(list))), c(66, 69, 82) } })
		end, WHITE, "Gloss")
		local eyes = s:check("count", 4, 3)
		local light = s:limb("Lamps", CF(), "glow 0.45 5 up")
		light:mesh(eyes == 4 and "charon.leds" or "charon.leds.fake", function()
			local list = {}
			for i = 1, eyes do
				local a = lerp(0.3, 0.96, (i - 1) / eyes)
				table.insert(list, G.skin(function(p, t) local q = a + p * 0.67 / eyes * 0.72; return body.side(lampX(q), lerp(lampY(q, 0.42), lampY(q, 0.88), t)) end, { nu = 2, nv = 1, out = 0.13, mid = body.mid }))
			end
			return G.both(G.join(table.unpack(list)))
		end, c(232, 242, 255), "Neon")
		s:mesh("charon.blade", function() return body.pair(function(p, t) return low2(p, lerp(lerp(1.24, 1.66, p), lerp(1.4, 1.84, p), t)) end, { nu = 8, nv = 1, out = 0.16 }) end, CHROME, "Chrome")
		s:mesh("charon.splitter", function() -- black splitter: follows the nose, seen from above. And the skirts between the wheels
			local function plate(y, h, more)
				local t, o = {}, {}
				for i = 0, 12 do local x = lerp(-14 - more, -9.75, (i / 12) ^ 1.7); table.insert(t, { x, L.foot(x + more) + more * 0.6 }) end
				for _, p in t do table.insert(o, { p[1], p[2] }) end
				for i = #t, 1, -1 do table.insert(o, { t[i][1], -t[i][2] }) end
				return G.move(G.extrude(o, h, { up = true, bevel = 0.05 }), CF(0, y, 0))
			end
			return G.join(plate(0.42, 0.28, 0.32), plate(0.68, 0.55, 0.06), body.pair(function(p, t) local y = lerp(0.62, 1.34, t); return body.side(lerp(FX + sqrt((FR + 0.22) ^ 2 - (y - FR) ^ 2), RX - sqrt((RR + 0.22) ^ 2 - (y - RR) ^ 2), p), y) + V(0, 0, 0.22 - 0.16 * t) end, { nu = 10, nv = 3, out = 0.02 }))
		end, BLACK, "Smooth")
		s:mesh("charon.mirrors", function() -- shells: dark on top, a silver line, light blue below, glass at the back
			local rows = {}
			for _, q in { { -0.66, 0.1 }, { -0.58, 0.42 }, { -0.38, 0.72 }, { -0.1, 0.93 }, { 0.2, 1 }, { 0.44, 0.96 } } do
				local row = {}
				for k = 0, 17 do local a = 2 * math.pi * k / 18; local u, w = cos(a), sin(a); u, w = math.sign(u) * abs(u) ^ 0.78, math.sign(w) * abs(w) ^ 0.78; row[k + 1] = V(q[1] - 0.12 * u, (w * (w < 0 and 0.3 or 0.5) - 0.06 * u) * q[2], u * (u > 0 and 0.72 or 0.62) * q[2]) end
				table.insert(rows, row)
			end
			local at = CF(-2.75, 6.02, 5.82) * ry(-10)
			local up, rest = G.split(G.move(G.loft(rows), CF()), function(p) return p.Y + 0.02 end, 50)
			local line, down = G.split(rest, function(p) return p.Y + 0.1 end)
			local function set(m) m.v = G.move({ v = m.v, f = m.f }, at).v; local n = {}; for i, q in m.n do n[i] = { at:VectorToWorldSpace(q[1]), at:VectorToWorldSpace(q[2]), at:VectorToWorldSpace(q[3]) } end; m.n = n; return m end
			local pane = {}
			for k = 0, 15 do local a = 2 * math.pi * k / 16; local u, w = cos(a), sin(a); u, w = math.sign(u) * abs(u) ^ 0.78, math.sign(w) * abs(w) ^ 0.78; pane[k + 1] = { -u * (u > 0 and 0.62 or 0.54), w * (w < 0 and 0.2 or 0.4) - 0.05 * u } end
			local list = { { set(up), NAVY }, { set(line), EDGE }, { set(down), SKY }, { G.move(G.extrude(pane, 0.04), at * CF(0.45, 0, 0) * ry(90)), c(122, 146, 176) }, { G.tube({ V(-3.0, 5.15, 4.95), V(-2.9, 5.42, 5.2), V(-2.85, 5.75, 5.5) }, { 0.27, 0.2, 0.19 }, { n = 7, flat = 0.7 }), SKY } }
			for i = 1, 5 do -- the other side
				local m, k = list[i][1], {}
				if not m.raw then k = G.mirrorZ(m) else
					k = { v = {}, f = {}, n = {}, raw = true }
					for j, p in m.v do k.v[j] = V(p.X, p.Y, -p.Z) end
					for j, t in m.f do k.f[j] = { t[1], t[3], t[2] } end
					for j, n in m.n do local function z(q) return V(q.X, q.Y, -q.Z) end; k.n[j] = { z(n[1]), z(n[3]), z(n[2]) } end
				end
				table.insert(list, { k, list[i][2] })
			end
			return G.tint(list, 50)
		end, WHITE, "Gloss")

		------------------------------ back: one big dark panel with round corners, framed by the body. The light runs over the whole width
		local function rim(inset) -- cross section of the tail, seen from behind
			local x, t = 13.5, {}
			local w, e, b, r = L.wide(x), L.edge(x), L.low(x), L.round(x)
			w -= inset; e -= inset; b += inset * 0.6
			for _, q in G.arc(w - r, e - r, r, 0, 90, 8) do table.insert(t, q) end
			for i = #t, 1, -1 do table.insert(t, { -t[i][1], t[i][2] }) end
			table.insert(t, { -w + 0.1, b + 0.5 }); table.insert(t, { -w + 0.6, b }); table.insert(t, { w - 0.6, b }); table.insert(t, { w - 0.1, b + 0.5 })
			return t
		end
		local tail = CF(13.5, 0, 0) * ry(90)
		s:mesh("charon.rim", function() return G.frame(rim(0), rim(0.3), 0.62, { bevel = 0.08 }) end, NAVY, "Smooth", { at = tail * CF(0, 0, 0.3) })
		s:mesh("charon.tail", function() -- dark plate with nets, place for the name, bumper and fins
			local list, x0, x1, y0, y1 = {}, 2.85, 5.35, 2.68, 4.95
			for _, d in { 1, -1 } do for i = -5, 13 do
				local a, b
				for k = 0, 40 do local y = lerp(y0, y1, k / 40); local x = x0 + i * 0.36 + d * (y - 3.8) * 0.7; if x > x0 and x < x1 then a = a or V(x, y, 0); b = V(x, y, 0) end end
				if a and b and (b - a).Magnitude > 0.3 then table.insert(list, G.move(G.cube(0.065, (b - a).Magnitude, 0.06), CFrame.new((a + b) / 2 + V(0, 0, 0.2 + 0.01 * d)) * CFrame.Angles(0, 0, -math.atan2(b.X - a.X, b.Y - a.Y)))) end
			end end
			local half = G.join(table.unpack(list))
			local fins = {}
			for _, z in { -1, 1 } do for _, q in { 3.1, 4.2 } do table.insert(fins, G.move(G.extrude({ { -0.45, -0.25 }, { 0.5, -0.3 }, { 0.62, 0.3 }, { -0.45, 0.3 } }, 0.12), CF(z * q, 0.92, 0.05) * rz(z * 10) * ry(-90))) end end
			return G.tint({ { G.move(G.extrude(rim(0.24), 0.2), CF(0, 0, 0.06)), BLACK }, { G.join(half, G.scale(half, -1, 1, 1)), c(66, 70, 82) }, { G.move(G.extrude(G.roundRect(5, 1.15, 0.2, 5), 0.3, { bevel = 0.04 }), CF(0, 3.2, 0.2)), c(34, 36, 44) },
				{ G.move(G.extrude({ { -5.98, 2.5 }, { -5.94, 1.75 }, { -5.5, 1.15 }, { -4.4, 0.85 }, { 4.4, 0.85 }, { 5.5, 1.15 }, { 5.94, 1.75 }, { 5.98, 2.5 } }, 2, { bevel = 0.08 }), CF(0, 0, -0.65)), BLACK }, { G.join(table.unpack(fins)), c(58, 61, 70) } })
		end, WHITE, "Smooth", { at = tail })
		s:text(tail * CF(0, 3.2, 0.37), 4.6, 0.8, s:check("label", "BUGNOTTI", "BUGNOTI"), { color = c(196, 202, 212), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		s:mesh("charon.lightframe", function()
			local function bar(w, h, d, r) return G.extrude(G.roundRect(w, h, r, 5), d, { bevel = 0.04 }) end
			local red = G.move(bar(2.5, 0.72, 0.3, 0.14), CF(4.2, 0, -0.08))
			return G.tint({ { G.join(red, G.scale(red, -1, 1, 1)), c(120, 14, 22) }, { bar(11, 0.42, 0.34, 0.2), c(206, 212, 220) } })
		end, WHITE, "Gloss", { at = tail * CF(0, 4.24, 0.3) })
		local red = s:limb("RedLine", CF(), "glow 0.5 4 up")
		red:mesh("charon.redline", function() return G.extrude(G.roundRect(10.7, 0.2, 0.09, 5), 0.2, { bevel = 0.04 }) end, c(255, 30, 38), "Neon", { at = tail * CF(0, 4.24, 0.42) })
		local function hexa(w, h, k) return { { -w, 0 }, { -w + k, h }, { w - k, h }, { w, 0 }, { w - k, -h }, { -w + k, -h } } end
		s:mesh("charon.exhaust", function() return G.extrude(hexa(2.15, 0.56, 0.6), 0.5, { bevel = 0.07 }) end, CHROME, "Chrome", { at = CF(13.86, 1.46, 0) * ry(90) })
		s:mesh("charon.pipes", function() local m = G.extrude(hexa(0.8, 0.36, 0.28), 0.12); return G.join(G.move(m, CF(-0.98, 0, 0)), G.move(m, CF(0.98, 0, 0))) end, c(12, 12, 15), "Smooth", { at = CF(14.08, 1.46, 0) * ry(90) })
		-- wing on two silver posts, rises and lowers
		local wing = s:limb("Wing", CF(12.1, 5.72, 0), "slide y 0.8 9 hold")
		wing:mesh("charon.wing", function()
			local a, b = {}, {}
			for i = 0, 14 do
				local k = lerp(-1, 1, i / 14)
				table.insert(a, V(-1.75 + 0.9 * k * k + (abs(k) > 0.98 and 0.35 or 0), 0.12 - 0.16 * k * k, k * 5.95)); table.insert(b, V(1.75 - 0.15 * k * k, 0.34 - 0.2 * k * k, k * 5.95))
			end
			local rows = {}
			for i = 1, 15 do local p, q = a[i], b[i]; local h = 0.13 * (1 - 0.6 * abs(lerp(-1, 1, (i - 1) / 14)) ^ 4); local m = p:Lerp(q, 0.4); rows[i] = { p, V(m.X, m.Y + h, m.Z), q + V(0, 0.05, 0), q - V(0, 0.08, 0), V(m.X, m.Y - h, m.Z) } end
			return G.loft(rows)
		end, NAVY, "Paint", { bump = 0.75 })
		for _, z in { -2.7, 2.7 } do wing:cyl(0.1, -1.25, z, 0.4, 1.3, CHROME, "Chrome") end

		------------------------------ wheels: thin tire, five double arms with dark sides, light blue brakes. The front wheels steer a little
		local function wheel(name, x, z, r, w, idle)
			local k = s:limb(name, CF(x, r, z) * (z < 0 and ry(180) or CF()), idle)
			k:mesh("charon.tire", function() return G.lathe({ { 0.78, 0.1 }, { 0.84, 0 }, { 0.95, 0.02 }, { 1, 0.2 }, { 1, 0.8 }, { 0.95, 0.98 }, { 0.84, 1 }, { 0.78, 0.9 } }, { n = 32, closed = true }) end, RUBBER, "Smooth", { at = CF(0, 0, -w / 2) * rx(90), size = V(r, w, r) })
			k:mesh("charon.brake", function() -- drawn for a radius of 1: dark inside of the rim, brake disc, blue caliper
				local out, inn = G.arc(0, 0, 0.66, 118, 196, 8), G.arc(0, 0, 0.44, 196, 118, 8)
				for _, q in inn do table.insert(out, q) end
				return G.tint({ { G.move(G.lathe({ { 0.8, -0.5 }, { 0.8, 0 }, { 0.78, 0 }, { 0.76, -0.4 }, { 0, -0.4 } }, { n = 24 }), rx(90)), c(22, 23, 28) }, { G.extrude(G.circle(0.58, 22), 0.06), c(74, 77, 87) }, { G.extrude(G.circle(0.24, 14), 0.12), c(40, 42, 50) }, { G.move(G.extrude(out, 0.16, { bevel = 0.03 }), CF(0, 0, 0.04)), SKY } })
			end, WHITE, "Smooth", { size = V(r, r, w * 0.9), at = CF(0, 0, w * 0.1) })
			k:mesh("charon.arms", function()
				-- one arm of a pair: starts at the hub, bends at the half, ends wide at the rim. Silver face, dark flanks
				local face = G.curve({ { 0.06, 0.02 }, { 0.34, 0.05 }, { 0.6, 0.11 }, { 0.78, 0.17 } })
				local function arm(a)
					local function row(y, x, h) local z = face(y); return { V(x - h - 0.022, y, z - 0.15), V(x + h + 0.022, y, z - 0.15), V(x + h, y, z), V(x - h, y, z) } end
					return G.loft({ row(0.06, a * 0.12, 0.05), row(0.34, a * 0.36, 0.045), row(0.6, a * 0.86, 0.042), row(0.78, a, 0.055) })
				end
				local star = G.spin(G.join(arm(0.2), arm(-0.2)), 5, "z")
				local ring = G.move(G.lathe({ { 0.72, 0.04 }, { 0.795, 0.04 }, { 0.795, 0.2 }, { 0.76, 0.2 }, { 0.735, 0.13 } }, { n = 32, closed = true }), rx(90))
				return G.tint({ { star, function(p) return p.Z > face(sqrt(p.X ^ 2 + p.Y ^ 2)) - 0.012 and c(92, 96, 107) or c(22, 23, 29) end }, { ring, SILVER }, { G.move(G.extrude(G.circle(0.13, 14), 0.1), CF(0, 0, 0.02)), c(104, 109, 120) }, { G.move(G.extrude(G.circle(0.07, 10), 0.06), CF(0, 0, 0.09)), BLACK } })
			end, WHITE, "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.32) })
		end
		wheel("FrontLeft", FX, 5.16, FR, 1.7, "turn y 10 7")
		wheel("FrontRight", FX, -5.16, FR, 1.7, "turn y 10 7")
		wheel("RearLeft", RX, 5.1, RR, 2.1)
		wheel("RearRight", RX, -5.1, RR, 2.1)
	end)
end
