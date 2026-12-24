--[[ REAL OR FAKE - the Bugnotti Charon. The other cars are in ItemsCars.luau and ItemsCarsRare.luau. Built from five photos, see References/Item Photos (only on the owner's PC) and Item List.md. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local max, min, abs, sqrt, sin, cos, rad, clamp = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.clamp
	local BLACK, GLASS, RUBBER, SILVER, CHROME = c(18, 19, 24), c(16, 22, 34), c(26, 27, 31), c(128, 133, 142), c(136, 141, 150)
	local shell = G.shell
	local function lerp(a, b, k) return a + (b - a) * k end

	------------------------------------------------------------------------------------------------
	-- BUGNOTTI CHARON: two-tone blue hypercar, big silver C on both sides, horseshoe nose, four square lamps on each side, one red light over the whole back.
	-- Measured on five photos: front axle at 24 % of the length, rear axle at 84 %, windshield 18 to 43 %, highest roof 51 %, C furthest back at 71 %
	Items.add("bugnotticharon", { name = "Bugnotti Charon", family = "Cars", level = "Legendary", yaw = 35 }, function(s)
		local SKY, NAVY, LINE = c(12, 142, 206), c(14, 22, 66), s:check("color", CHROME, c(206, 146, 44))
		local WHITE, EDGE = c(255, 255, 255), c(196, 202, 212)
		local FX, RX, FR, RR = -7.3, 9.4, 2.16, 2.24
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
		local function bars() return { v = {}, f = {}, n = {}, raw = true } end -- flat little bars, seen from one side only: nets and silver edges cost next to nothing
		local function bar(r, a, b, w, up)
			local side, k = (b - a):Cross(up).Unit * (w / 2), #r.v
			for _, p in { a - side, a + side, b + side, b - side } do table.insert(r.v, p) end
			local n = side:Cross(b - a).Unit
			for _, t in { { k + 1, k + 2, k + 3 }, { k + 1, k + 3, k + 4 } } do table.insert(r.f, t); table.insert(r.n, { n, n, n }) end
		end
		local function net(r, place, x0, x1, y0, y1, slope, pitch, w, ok) -- crossed bars wherever ok(x, y). place(x, y) -> point, direction it faces
			local h, N = slope * (x1 - x0), 26
			for _, d in { 1, -1 } do for i = 0, math.ceil((y1 - y0 + h) / pitch) do
				local c0, first, last = y0 - (d > 0 and h or 0) + i * pitch, nil, nil
				for k = 0, N + 1 do
					local x = lerp(x0, x1, k / N)
					local y = c0 + d * slope * (x - x0)
					if k <= N and ok(x, y) then first = first or { x, y }; last = { x, y } elseif first then
						local n = math.ceil((last[1] - first[1]) / 1.1)
						for j = 1, n do
							local a, up = place(lerp(first[1], last[1], (j - 1) / n), lerp(first[2], last[2], (j - 1) / n))
							bar(r, a, (place(lerp(first[1], last[1], j / n), lerp(first[2], last[2], j / n))), w, up)
						end
						first = nil
					end
				end
			end end
		end
		local body = shell({
			from = -14, to = 13.5, low = { { -14, 1.05 }, { -11, 1.15 }, { -9, 0.95 }, { 11, 0.95 }, { 12, 1.7 }, { 13.5, 2.2 } },
			round = { { -14, 0.55 }, { -12.6, 0.8 }, { -11, 1.2 }, { -8, 1.5 }, { -4, 1.1 }, { 1, 0.9 }, { 4.5, 1.4 }, { 7, 2.1 }, { 10, 2.2 }, { 12, 1.9 }, { 13.5, 1.15 } },
			mid = { { -14, 3.62 }, { -13.3, 3.92 }, { -12, 4.36 }, { -10, 4.86 }, { -8, 5.2 }, { -6, 5.3 }, { 0, 5.2 }, { 5, 5.2 }, { 9, 5.5 }, { 13.5, 5.2 } },
			edge = { { -14, 3.45 }, { -13.4, 3.78 }, { -12.6, 4.2 }, { -11.6, 4.66 }, { -10.4, 5.05 }, { -9, 5.25 }, { -7.3, 5.24 }, { -5.6, 5.18 }, { -4, 5.15 }, { -1, 5.24 }, { 2, 5.32 }, { 4.5, 5.6 }, { 7, 5.92 }, { 9.4, 5.98 }, { 11.5, 5.8 }, { 13.5, 5.42 } },
			wide = { { -14, 1.3 }, { -13.3, 2.5 }, { -12.5, 3.65 }, { -11.85, 4.6 }, { -11.2, 5.35 }, { -10.5, 5.82 }, { -9.6, 6.07 }, { -8.4, 6.2 }, { -7.3, 6.22 }, { -5.4, 6.12 }, { -3.6, 5.88 }, { -1, 5.72 }, { 2, 5.74 }, { 5, 6 }, { 7.4, 6.28 }, { 9.4, 6.36 }, { 11.4, 6.3 }, { 13.5, 6.05 } },
			foot = { { -14, 1.7 }, { -13.3, 3.6 }, { -12, 5.25 }, { -11, 5.75 }, { -9.6, 6.05 }, { -5, 5.95 }, { -3.4, 5.6 }, { 2, 5.45 }, { 5, 5.8 }, { 7, 6.18 }, { 11.8, 6.2 }, { 13.5, 5.9 } },
			arches = { { FX, FR, FR + 0.2 }, { RX, RR, RR + 0.2 } },
		})
		local cabin = shell({
			from = -9.4, to = 13.5, low = 4.4, bulge = 1.25, round = { { -9.4, 0.4 }, { -3, 0.45 }, { 5, 0.45 }, { 8, 1.2 }, { 13.5, 0.9 } },
			mid = { { -9.4, 5.08 }, { -8.4, 5.23 }, { -7.55, 5.43 }, { -6.5, 5.82 }, { -5.4, 6.22 }, { -4.25, 6.66 }, { -3, 7.04 }, { -0.8, 7.36 }, { 0.4, 7.44 }, { 2, 7.44 }, { 4, 7.27 }, { 6, 6.98 }, { 8, 6.62 }, { 10, 6.22 }, { 12, 5.7 }, { 13.5, 5.24 } },
			edge = { { -9.4, 4.9 }, { -7.3, 5.1 }, { -5.6, 5.34 }, { -4.3, 5.56 }, { -3.2, 5.98 }, { -2.2, 6.38 }, { -1, 6.73 }, { 0.4, 6.95 }, { 2.4, 6.99 }, { 4, 6.82 }, { 6, 6.5 }, { 8, 6.18 }, { 10, 5.86 }, { 12, 5.45 }, { 13.5, 5.1 } },
			wide = { { -9.4, 2.2 }, { -7.3, 3.6 }, { -5.2, 4.9 }, { -2.2, 4.75 }, { 0.4, 4.7 }, { 3, 4.7 }, { 6, 4.75 }, { 8, 4.4 }, { 10, 3.9 }, { 12, 3.2 }, { 13.5, 2.7 } },
			foot = { { -9.4, 2.4 }, { -7.3, 3.8 }, { -5.2, 5 }, { -2, 5.2 }, { 5, 5.2 }, { 8, 5 }, { 10, 4.6 }, { 13.5, 3.6 } },
		})
		local L, K = body.line, cabin.line
		local function rr(x) return max(0.05, min(K.round(x), K.wide(x) * 0.7, (K.edge(x) - 4.4) * 0.8)) end -- how round the edge of the roof is
		local function flat(x) return K.wide(x) - rr(x) end -- half width of the roof up to that edge
		local function mid(p) return V(clamp(p.X, -4.5, 9), 4.6, p.Z * 0.35) end -- a point inside the cabin
		-- the tail is bowed: 1.2 units further forward at the corners than in the middle. Drawings of the body with x above 11.9 follow it
		local function bow(z) return 1.2 * (abs(z) / 6) ^ 2.5 end
		local function warp(m) local v = {}; for i, p in m.v do v[i] = p.X > 11.9 and p - V(bow(p.Z) * (p.X - 11.9) / 1.6, 0, 0) or p end; return { v = v, f = m.f } end

		------------------------------ the silver C: along the roof, round behind the window, down and forward on the sill
		local CX = { { -4.35, 5.3 }, { -3.5, 5.74 }, { -2.75, 6.09 }, { -1.6, 6.5 }, { -0.4, 6.83 }, { 0.75, 6.95 }, { 1.8, 6.97 }, { 3.05, 6.88 }, { 4.25, 6.64 }, { 5.2, 6.25 }, { 5.67, 5.73 }, { 5.79, 5.25 }, { 5.7, 4.5 }, { 5.32, 3.83 }, { 4.54, 3.16 }, { 3, 2.34 }, { 1.85, 2.03 }, { 0.7, 1.85 }, { -0.45, 1.76 }, { -2.7, 1.63 }, { -4.75, 1.56 } }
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
			table.insert(cee, 1, V(-4.8, 4.92, cee[1].Z - 0.1)) -- the front end disappears in the hood
		end
		s:mesh("charon.cline", function() return G.both(G.tube(cee, 0.14, { n = 7 })) end, LINE, "Chrome")
		local function backOfC(y) -- where the lower, rear half of the C is at this height
			local best = 4
			for i = 2, #cee do local a, b = cee[i - 1], cee[i]; if (a.Y - y) * (b.Y - y) <= 0 and max(a.X, b.X) > 2.5 and a.Y < 6.3 and abs(a.Y - b.Y) > 1e-4 then best = lerp(a.X, b.X, (y - a.Y) / (b.Y - a.Y)) end end
			return best
		end
		local function overC(x) -- how high the upper half of the C is there
			for i = 2, #cee do local a, b = cee[i - 1], cee[i]; if (a.X - x) * (b.X - x) <= 0 and a.Y > 4.6 and abs(a.X - b.X) > 1e-4 then return lerp(a.Y, b.Y, (x - a.X) / (b.X - a.X)) end end
			return 4.7
		end
		local fence = {} -- the C and a line round the front of the car. Everything inside is light blue
		for _, p in cee do if p.X > -3.4 or p.Y < 4 then table.insert(fence, { p.X, p.Y }) end end
		for _, q in { { -4.75, 0 }, { -15, 0 }, { -15, 9 }, { fence[1][1], 9 } } do table.insert(fence, q) end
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

		------------------------------ paint. Three pieces: nose, doors, back. The door gap and the C hide the joints, so every piece starts its studs where they end in full rows
		local nose = CF(-14.05, 2.4, 0) * ry(-90) * rx(-8) -- place of the horseshoe
		local shoeW = G.curve({ { -1.09, 0.8 }, { -0.84, 0.91 }, { -0.47, 1.02 }, { 0.11, 1.08 } })
		local function shoeIn(p, more) -- how far inside the horseshoe
			local q = nose:PointToObjectSpace(p)
			local x, y = abs(q.X), q.Y
			if y > 0.11 then return 1.08 + more - sqrt(x * x + (y - 0.11) ^ 2) end
			return min(shoeW(y) + more - x, y + 1.09 + more)
		end
		local function low2(z) local k = clamp((z - 1.9) / 3.2, 0, 1); return lerp(1.68, 1.84, k), lerp(2.2, 2.46, k) end -- lower and upper edge of the openings in the bumper, z from 1.9 to 5.1
		local function chinY(z) return lerp(1.48, 1.62, clamp((z - 1.3) / 4.6, 0, 1)) end -- line of the silver blade, all below it is black
		local scoop = G.curve({ { 2.3, 0 }, { 3.2, 0.44 }, { 4.3, 0.92 }, { 5.2, 0.82 }, { 5.9, 0.45 }, { 6.4, 0.2 } }) -- how wide the dark air scoop in front of the C is
		local cuts
		local function body3()
			if cuts then return cuts end
			local front, back = G.split(warp(body.mesh(-14, 13.5, 0.62)), inside)
			local tip, door = G.split(front, function(p) return -4.25 - p.X end)
			local rear, band = G.split(back, function(p) return 12.9 - bow(p.Z) * 0.625 - p.X end)
			cuts = { tip = tip, door = door, rear = rear, band = band }
			return cuts
		end
		local function speck(p, d) return { v = { p, p + V(d, 0, 0), p + V(0, d, 0) }, f = { { 1, 2, 3 } } } end -- holds the box of a piece open, too small to see
		local function piece(name, lo, hi, draw)
			s:studded(name, function()
				local list = draw()
				table.insert(list, { speck(lo, 0.004), NAVY }); table.insert(list, { speck(hi, -0.004), NAVY })
				return G.tint(list)
			end, WHITE, "Paint", { room = { lo, hi }, bump = 0.75 })
		end
		piece("charon.nose", V(-14, 0.31, -6.375), V(-4.25, 7.06, 6.375), function()
			local tip, hood = G.split(body3().tip, function(p) return -9.4 - p.X end)
			local chin, face = G.split(tip, function(p) return chinY(abs(p.Z)) - p.Y end)
			local inn, middle = G.split(face, function(p) return abs(p.Z) - 1.9 end)
			local list = { { hood, SKY } }
			for _, q in { { middle, SKY }, { chin, BLACK } } do -- the hole of the horseshoe, left and right half on their own: the big triangles in the middle have to be cut first
				for _, half in { G.split(q[1], function(p) return p.Z end) } do table.insert(list, { select(2, G.split(half, function(p) return shoeIn(p, 0.05) end)), q[2] }) end
			end
			for _, fn in { function(p) return 5.1 - abs(p.Z) end, function(p) return p.Y - (low2(abs(p.Z))) end, function(p) return select(2, low2(abs(p.Z))) - p.Y end } do -- the openings in the bumper
				local out
				inn, out = G.split(inn, fn)
				table.insert(list, { out, SKY })
			end
			return list
		end)
		-- the fake: dark blue runs over the line onto the door
		local spilled = s:check("seams", false, true)
		piece(spilled and "charon.doors.fake" or "charon.doors", V(-4.25, 0.55, -6.375), V(6.25, 7.3, 6.375), function()
			local door = G.split(body3().door, function(p) return backOfC(p.Y) - scoop(p.Y) - p.X end)
			if not spilled then return { { door, SKY } } end
			local clean, over = G.split(door, function(p) return p.X < 1 and 1 or backOfC(p.Y) - 2.7 - 0.5 * sin(p.Y * 3.1) - 0.45 * sin(p.Y * 2.2) - p.X end)
			return { { clean, SKY }, { over, NAVY } }
		end)
		piece("charon.rear", V(-5.1, 0.08, -6.375), V(12.9, 6.83, 6.375), function() return { { body3().rear, NAVY } } end)
		s:mesh("charon.scoop", function() -- the door curves inwards, then comes the dark opening in front of the C
			local depth = { 0.02, 0.2, 0.42, 0.6, 0.66, -0.04 }
			local function at(p, t)
				local y = lerp(2.4, 5.62, t)
				local x1, k = backOfC(y), p * 5
				local i = min(math.floor(k), 4)
				local x = x1 - scoop(y) * (1 - ({ 0, 0.25, 0.5, 0.75, 0.97, 1 })[i + 1] - (({ 0, 0.25, 0.5, 0.75, 0.97, 1 })[i + 2] - ({ 0, 0.25, 0.5, 0.75, 0.97, 1 })[i + 1]) * (k - i))
				return body.side(x, y) - V(0, 0, lerp(depth[i + 1], depth[i + 2], k - i))
			end
			local skin = G.both(G.skin(at, { nu = 5, nv = 12, out = 0, deep = 0.05, mid = V(3, 3.6, 0) }))
			return G.tint({ { skin, function(p) local k = (backOfC(p.Y) - p.X) / max(scoop(p.Y), 0.05); return k > 0.72 and Items.shade(SKY, 0.72) or k > 0.5 and Items.shade(SKY, 0.4) or BLACK end } })
		end, WHITE, "Smooth")
		s:box(0.4, 0.5, 0, 24.6, 2.4, 7.6, BLACK, "Smooth") -- floor
		s:mesh("charon.wells", function() -- dark discs behind the wheels, so nobody can look through the car
			local function well(x, r, z) return G.move(G.extrude(G.arc(0, 0, r + 0.2, -35, 215, 20), 1), CF(x, r, z - 0.6)) end
			return G.both(G.join(well(FX, FR, 4.31), well(RX, RR, 4.05)))
		end, BLACK, "Smooth")
		s:mesh("charon.lips", function() -- rolled edge of the wheel arches in the color of the car
			local function lip(cx, cy, r) local pts = {}; for i = 0, 18 do local a = rad(lerp(-14, 194, i / 18)); local x, y = cx + cos(a) * r, cy + sin(a) * r; table.insert(pts, V(x, y, body.side(x, y).Z - 0.03)) end; return G.both(G.tube(pts, 0.1, { n = 5 })) end
			return G.tint({ { lip(FX, FR, FR + 0.2), SKY }, { lip(RX, RR, RR + 0.2), NAVY } }, 60)
		end, WHITE, "Gloss")
		s:mesh(spilled and "charon.lines.fake" or "charon.lines", function() -- door gaps, handle, hood lines, crease on the hood, bright edge of the door at the scoop
			local function line(fn, y0, y1, w, n) return body.panel(function(p, t) local y = lerp(y0, y1, p); return body.side(fn(y) + (t - 0.5) * w, y) end, { nu = n, nv = 1, out = 0.06 }) end
			local backGap = G.curve({ { 1.7, 1.95 }, { 2.6, 2.5 }, { 3.9, 3.2 }, { 5.3, 3.6 } })
			local hood = body.panel(function(p, t) return body.top(lerp(-13.45, -5.55, p), lerp(1.02, 4.45, p ^ 0.85) + t * 0.06) end, { nu = 22, nv = 1, out = 0.05 })
			local function oval(kx, ky, out) return body.panel(function(p, t) local a = p * 2 * math.pi; return body.side(2.05 + cos(a) * kx * t, 4.15 + sin(a) * ky * t) end, { nu = 16, nv = 1, out = out, deep = 0.02 }) end
			local dark = G.both(G.join(line(function() return -4.25 end, 5.05, 1.7, 0.09, 12), line(backGap, 5.2, 1.95, 0.09, 12), hood, oval(0.62, 0.27, 0.05)))
			local grip = G.both(G.tube({ body.side(1.52, 4.17) + V(0, 0, 0.05), body.side(1.85, 4.19) + V(0, 0, 0.15), body.side(2.3, 4.19) + V(0, 0, 0.15), body.side(2.6, 4.17) + V(0, 0, 0.05) }, 0.085, { n = 5 }))
			local crease = G.skin(function(p, t) return body.top(lerp(-13.5, -9.4, p), 0) + V(0, 0, (t - 0.5) * 0.08) end, { nu = 10, nv = 1, out = 0.05, mid = V(-9, 1, 0) })
			local pts = {}
			for i = 0, 10 do local y = lerp(2.45, 5.45, i / 10); local x = backOfC(y) - scoop(y); table.insert(pts, V(x, y, body.side(x, y).Z + 0.01)) end
			return G.tint({ { dark, Items.shade(SKY, 0.3) }, { grip, SKY }, { crease, Items.shade(SKY, 0.8) }, { G.both(G.tube(pts, 0.06, { n = 5 })), spilled and NAVY or Items.shade(SKY, 1.12) } })
		end, WHITE, "Smooth")

		------------------------------ roof: a thin skin, cut along the C and open over the engine
		local function over(x, t, y0) -- t = -1 .. 1 from one lower edge (y0) over the roof to the other
			local w, e, r, y = K.wide(x), K.edge(x), rr(x), y0 or L.edge(x) - 0.3
			local f, ang, side = w - r, y >= e and 0 or y > e - r and math.acos((y - e + r) / r) or math.pi / 2, max(0, e - r - y)
			local l, p = abs(t) * (f + ang * r + side), nil
			if l <= f then p = cabin.top(x, l) elseif l <= f + r * math.pi / 2 then local a = (l - f) / r; p = V(x, e - r + r * cos(a), f + r * sin(a)) else p = cabin.side(x, e - r - (l - f - r * math.pi / 2)) end
			return V(p.X, p.Y, t < 0 and -p.Z or p.Z)
		end
		local function hatch(x, z) return min(x - 5.5, 9.9 - x, abs(z) - 0.5, lerp(2.6, 1.7, (x - 5.5) / 4.4) - abs(z)) end -- the two openings over the engine
		piece("charon.roof", V(-2.1, 0.2, -5.625), V(12.9, 7.7, 5.625), function()
			local skin = warp(G.skin(function(p, t)
				local q = 2 * t - 1
				return over(lerp(-1.95, 12.88, p) + 0.42 * q * q * max(0, 1 - p * 8), q)
			end, { nu = 26, nv = 18, out = 0, deep = 0.16, mid = mid }))
			local _, rest = G.split(skin, function(p) return hatch(p.X, p.Z) end, 80)
			local _, roof = G.split(rest, inside)
			return { { roof, NAVY } }
		end)
		s:mesh("charon.spine", function() return G.skin(function(p, t) return cabin.top(lerp(-1.8, 12.5, p), lerp(-0.3, 0.3, t)) + V(0, 0.2 * min(1, p * 5, (1 - p) * 4) * (1 - (2 * t - 1) ^ 2 * 0.55), 0) end, { nu = 18, nv = 4, out = 0.02, mid = cabin.mid }) end, NAVY, "Smooth")
		s:mesh("charon.engine", function() -- a dark well, in it the silver intake pipes and blue covers
			local list = { { G.both(G.skin(function(p, t) return cabin.top(lerp(5.2, 10.1, p), lerp(0.1, 2.9, t)) - V(0, 0.92, 0) end, { nu = 5, nv = 3, out = 0, deep = 0.1, mid = V(7, 0, 1) })), BLACK } }
			local main = {}
			for i, x in { 5.7, 5.95, 7, 8.2, 9.3, 9.6 } do main[i] = V(x, cabin.top(x, 1).Y - ((i == 1 or i == 6) and 0.8 or 0.56), lerp(1.35, 1.05, (x - 5.7) / 3.9)) end
			table.insert(list, { G.both(G.tube(main, { 0.18, 0.36, 0.4, 0.38, 0.32, 0.16 }, { n = 9, flat = 0.8 })), SILVER }) -- the big intake pipe on each side
			for _, x in { 6.35, 7.1, 7.85, 8.6 } do
				local y, z, z1 = cabin.top(x, 1).Y - 0.56, lerp(1.35, 1.05, (x - 5.7) / 3.9), lerp(2.45, 1.65, (x - 5.5) / 4.4)
				table.insert(list, { G.both(G.move(G.lathe({ { 0.43, -0.07 }, { 0.43, 0.07 } }, { n = 12 }), CF(x, y, z) * rz(90))), Items.shade(SKY, 0.85) }) -- blue clamps round it
				table.insert(list, { G.both(G.tube({ V(x, y - 0.05, z + 0.3), V(x, y - 0.14, lerp(z, z1, 0.7)), V(x, y - 0.4, z1 + 0.2) }, 0.13, { n = 6 })), c(74, 78, 90) })
			end
			return G.tint(list, 60)
		end, WHITE, "Gloss")
		s:mesh("charon.hatches", function() -- dark frame round both openings
			local pts = {}
			local q = { { 5.5, 0.5 }, { 9.9, 0.5 }, { 9.9, 1.7 }, { 5.5, 2.6 } }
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
			local function raw(h) local e, x = onC(lerp(-4.6, -1.4, h)), lerp(-8.9, -1.8, h); return V(lerp(x, e.X, k ^ 2.1), lerp(K.mid(x), e.Y, k ^ 2.6), q * e.Z) end
			local a, b, m = raw(0), raw(1), raw(p)
			local z, r = abs(b.Z), rr(b.X)
			local roof = z <= flat(b.X) and cabin.top(b.X, z).Y or K.edge(b.X) - r + sqrt(max(0, r * r - (z - flat(b.X)) ^ 2))
			return m + V(0, (body.top(a.X, min(abs(a.Z), 4.8)).Y - a.Y) * (1 - p) ^ 2 + (roof - b.Y) * p * p * (1 - k ^ 6), 0) -- meets the hood and the roof exactly
		end
		local function ledge(p, t) -- black strip in front of it on the hood, p = 0 .. 1 forward
			local q = 2 * t - 1
			local a, d = visor(0, q), visor(0, q + 0.02) - visor(0, q - 0.02)
			local at = a + V(-d.Z, 0, d.X).Unit * lerp(0, lerp(0.4, 0.2, q ^ 4), p)
			return V(at.X, body.top(at.X, clamp(at.Z, -4.85, 4.85)).Y, at.Z)
		end
		s:mesh("charon.windshield", function() return G.skin(function(p, t) return visor(lerp(0.05, 1, p), 2 * t - 1) end, { nu = 8, nv = 18, out = -0.04, deep = 0.05, mid = mid }) end, GLASS, "Gloss", { t = 0.5 })
		s:mesh("charon.windows", function() return G.both(G.skin(function(p, t) local x = lerp(-3.95, 3.35, p); return cabin.side(x, lerp(5.12, max(5.2, overC(x) - 0.02), t)) end, { nu = 12, nv = 4, out = -0.05, deep = 0.05, mid = mid })) end, GLASS, "Gloss", { t = 0.5 })
		s:mesh("charon.blackglass", function() -- the rear windows, the edge of the windshield and the wipers are black
			local rear = G.both(G.skin(function(p, t) local x = lerp(3.3, 5.66, p); return cabin.side(x, lerp(5.1, max(5.2, overC(x) - 0.02), t)) end, { nu = 8, nv = 4, out = 0, deep = 0.12, mid = mid }))
			local cowl = G.skin(function(p, t) if p < 0.5 then return ledge(1 - 2 * p, t) end return visor((p - 0.5) * 0.24, 2 * t - 1) end, { nu = 4, nv = 24, out = 0.05, deep = 0.12, mid = mid })
			local top = G.skin(function(p, t) return visor(lerp(0.94, 1.03, p), 2 * t - 1) end, { nu = 1, nv = 16, out = 0.02, deep = 0.08, mid = mid })
			local pillar = G.both(G.skin(function(p, t) local y = lerp(5.1, 6.86, t); return cabin.side(lerp(3.2, 3.55, p) - (y - 5.1) * 0.12, y) end, { nu = 1, nv = 4, out = 0.05, deep = 0.15, mid = mid }))
			local arms = {}
			for _, w in { { 0.46, 0.17 }, { 0.6, 0.88 } } do
				local pts = {}
				for i = 0, 6 do pts[i + 1] = visor(lerp(0.05, 0.17, (i / 6) ^ 1.3), 2 * lerp(w[1], w[2], i / 6) - 1) + V(0, 0.12, 0) end
				table.insert(arms, G.tube(pts, 0.06, { n = 5 }))
			end
			return G.tint({ { rear, GLASS }, { cowl, BLACK }, { top, BLACK }, { pillar, BLACK }, { G.join(arms[1], arms[2]), c(40, 42, 50) } })
		end, WHITE, "Gloss")
		s:mesh("charon.seal", function() -- black rubber under the C, round the windows and along the doors
			local up, belt = {}, {}
			for _, p in cee do if p.Y > 5.3 and p.X < 5.8 then table.insert(up, p + V(0, -0.05, -0.12)) end end
			for i = 0, 9 do local x = lerp(-4, 5.4, i / 9); table.insert(belt, V(x, max(5.2, L.edge(x) - 0.02), cabin.side(x, 5.3).Z + 0.02)) end
			return G.both(G.join(G.tube(up, 0.18, { n = 5 }), G.tube(belt, 0.09, { n = 5 })))
		end, BLACK, "Smooth")

		------------------------------ cockpit: two blue quilted seats, dashboard, steering wheel, the arc between the seats
		s:mesh("charon.cockpit", function()
			local list = {}
			local function put(m, col) table.insert(list, { m, col }) end
			local function half(x) return x < -4.6 and 4.5 * clamp((x + 8.95) / 4.35, 0, 1) ^ (1 / 2.1) or cabin.side(x, 5.35).Z - 0.12 end
			put(G.skin(function(p, t) local x = lerp(-8.8, 3.6, p); return V(x, body.top(x, (2 * t - 1) * 3.6).Y + 0.03, (2 * t - 1) * half(x)) end, { nu = 16, nv = 8, out = 0, deep = 0.05, mid = V(-1, 0, 0) }), c(24, 26, 33)) -- floor
			local wall, z0 = {}, cabin.side(3.4, 5.2).Z - 0.12
			for _, q in { -1, -0.9, -0.7, -0.4, 0, 0.4, 0.7, 0.9, 1 } do local p = over(3.4, q, K.edge(3.4) - 0.04); table.insert(wall, { p.Z, p.Y - 0.18 }) end
			table.insert(wall, { z0, 5.1 }); table.insert(wall, 1, { -z0, 5.1 })
			put(G.move(G.extrude(wall, 0.1), CF(3.5, 0, 0) * ry(-90)), c(26, 28, 36)) -- wall behind the seats
			put(G.move(G.extrude(G.roundRect(1.7, 0.95, 0.4, 5), 7.6, { bevel = 0.2 }), CF(-3.5, 5.36, 0)), c(30, 32, 40)) -- dashboard
			put(G.move(G.extrude(G.roundRect(0.9, 0.6, 0.28, 4), 1.8, { bevel = 0.1 }), CF(-3.15, 5.9, 2)), c(42, 44, 54)) -- instruments
			local quilt = bars()
			for _, z in { -2, 2 } do
				local at = CF(1.35, 4.8, z) * rz(-20) * ry(-90)
				local shape = { { -0.95, 0 }, { 0.95, 0 }, { 1.12, 0.7 }, { 1.08, 1.4 }, { 0.72, 2.0 }, { 0.42, 2.25 }, { -0.42, 2.25 }, { -0.72, 2.0 }, { -1.08, 1.4 }, { -1.12, 0.7 } }
				local small = {}
				for i, q in shape do small[i] = { q[1] * 0.78, 0.1 + q[2] * 0.87 } end
				put(G.move(G.extrude(shape, 0.5, { bevel = 0.14 }), at), c(32, 34, 42))
				put(G.move(G.extrude(small, 0.14, { bevel = 0.05 }), at * CF(0, 0, 0.29)), Items.shade(SKY, 0.95))
				net(quilt, function(x, y) return at * V(x, y, 0.37), at.LookVector * -1 end, -0.8, 0.8, 0.2, 1.95, 1, 0.42, 0.045, function(x, y) return y > 0.2 and y < 1.45 and abs(x) < 0.76 end)
				for _, k in { -1, 1 } do put(G.move(G.extrude(G.roundRect(0.17, 0.52, 0.08, 4), 0.06), at * CF(k * 0.6, 1.66, 0.37) * rz(k * 30)), BLACK) end -- the two slots beside the head
			end
			put(quilt, Items.shade(SKY, 0.6))
			put(G.move(G.lathe(G.circle(0.07, 6, 0.62, 0), { n = 22, closed = true }), CF(-2.35, 5.95, 2) * rz(68)), c(48, 50, 60)) -- steering wheel
			put(G.move(G.join(G.cube(0.1, 0.1, 1.2), G.cube(0.62, 0.1, 0.12), G.lathe({ { 0.2, -0.06 }, { 0.2, 0.08 }, { 0, 0.1 } }, { n = 10 })), CF(-2.35, 5.95, 2) * rz(68)), c(60, 63, 74))
			put(G.tube({ V(-3.1, 5.7, 0), V(-1.6, 5.75, 0), V(0.2, 5.95, 0), V(1.6, 6.4, 0), V(2.5, 7.1, 0) }, 0.09, { n = 6 }), EDGE) -- the arc
			return G.tint(list)
		end, WHITE, "Smooth")

		------------------------------ nose: horseshoe with net and our own sign (a ferryman in his boat), lamps, openings, silver blades, black splitter
		local function shoe(k)
			local t = {}
			for _, q in G.arc(0, 0.11, 1.08 + k, 0, 180, 18) do table.insert(t, { q[1], q[2] }) end
			for _, q in { { -1.02 - k * 0.98, -0.47 }, { -0.91 - k * 0.9, -0.84 - k * 0.35 }, { -0.8 - k * 0.55, -1.09 - k }, { 0.8 + k * 0.55, -1.09 - k }, { 0.91 + k * 0.9, -0.84 - k * 0.35 }, { 1.02 + k * 0.98, -0.47 } } do table.insert(t, q) end
			return t
		end
		s:mesh("charon.shoe", function() return G.join(G.move(G.frame(shoe(0.12), shoe(0), 0.44, { bevel = 0.05 }), CF(0, 0, -0.07)), G.move(G.extrude({ { -0.32, -1.12 }, { 0.32, -1.12 }, { 0, -0.91 } }, 0.2), CF(0, 0, 0.02))) end, CHROME, "Chrome", { at = nose })
		s:mesh("charon.net", function() -- fine net on a black plate, set back into the horseshoe
			local r = bars()
			net(r, function(x, y) return V(x, y, -0.12), V(0, 0, 1) end, -1.12, 1.12, -1.12, 1.21, 0.62, 0.25, 0.046, function(x, y) return y > 0.11 and x * x + (y - 0.11) ^ 2 < 1.12 ^ 2 or y <= 0.11 and y > -1.12 and abs(x) < shoeW(y) + 0.03 end)
			return G.tint({ { G.move(G.extrude(shoe(0.06), 0.06), CF(0, 0, -0.24)), BLACK }, { r, c(70, 73, 86) } })
		end, WHITE, "Smooth", { at = nose })
		local function boat() -- the ferryman in his boat
			local hull = { { -0.86, 0.06 }, { -0.72, -0.02 }, { -0.4, -0.08 }, { 0.4, -0.08 }, { 0.72, -0.02 }, { 0.86, 0.06 }, { 0.72, -0.2 }, { 0.42, -0.36 }, { 0, -0.42 }, { -0.42, -0.36 }, { -0.72, -0.2 } }
			return G.join(G.extrude(hull, 0.14), G.extrude({ { 0.06, -0.1 }, { 0.44, -0.1 }, { 0.36, 0.4 }, { 0.14, 0.4 } }, 0.12), G.move(G.extrude(G.circle(0.135, 12), 0.12), CFrame.new(0.25, 0.56, 0)),
				G.move(G.cube(0.075, 1.5, 0.1), CFrame.new(-0.12, 0.12, 0.05) * CFrame.Angles(0, 0, rad(-20))), G.move(G.cube(0.42, 0.075, 0.1), CFrame.new(0.05, 0.27, 0.03) * CFrame.Angles(0, 0, rad(-12))))
		end
		s:mesh("charon.boat", boat, c(206, 212, 220), "Gloss", { at = nose * CF(0, 0.4, -0.02), size = V(0.74, 0.74, 1) })
		local function face(z, y) -- a point on the bow and the direction it looks
			local a, b = body.front(z + 0.04, y) - body.front(z - 0.04, y), body.front(z, y + 0.04) - body.front(z, y - 0.04)
			local n = a:Cross(b).Unit
			return body.front(z, y), n.X > 0 and -n or n
		end
		s:mesh("charon.openings", function() -- the openings in the bumper: a black hollow with a net in it
			local hollow = body.pair(function(p, t) local z = lerp(1.65, 5.3, p); local a, b = low2(z); return body.front(z, lerp(a - 0.3, b + 0.3, t)) end, { nu = 10, nv = 3, out = -0.32, deep = 0.4 })
			local r = bars()
			for _, q in { 1, -1 } do
				net(r, function(z, y) local p, n = face(z, y); p -= n * 0.14; return V(p.X, p.Y, p.Z * q), V(n.X, n.Y, n.Z * q) end, 1.9, 5.1, 1.68, 2.46, 0.5, 0.2, 0.042, function(z, y) local a, b = low2(z); return y > a - 0.03 and y < b + 0.03 end)
			end
			local rim = {}
			for i = 0, 12 do local z = lerp(1.9, 5.1, i / 12); local a, b = low2(z); rim[i + 1] = body.front(z, b); rim[26 - i] = body.front(z, a) end
			local wall = { v = {}, f = {}, n = {}, raw = true } -- the sides of the hollow, seen from both sides
			for i, p in rim do
				local p2 = rim[i % #rim + 1]
				local _, n = face(p.Z, p.Y)
				for _, q in { 1, -1 } do
					local k = #wall.v
					for _, w in { p, p2, p2 - n * 0.42, p - n * 0.42 } do table.insert(wall.v, V(w.X, w.Y, w.Z * q)) end
					for _, t in { { 1, 2, 3 }, { 1, 3, 4 }, { 1, 3, 2 }, { 1, 4, 3 } } do table.insert(wall.f, { k + t[1], k + t[2], k + t[3] }); table.insert(wall.n, { V(0, 1, 0), V(0, 1, 0), V(0, 1, 0) }) end
				end
			end
			return G.tint({ { hollow, BLACK }, { wall, c(12, 13, 17) }, { r, c(66, 69, 82) }, { G.both(G.tube(rim, 0.05, { n = 4, closed = true })), c(26, 28, 34) } })
		end, WHITE, "Smooth")
		local function lampY(k, t) local h = k > 0.86 and sqrt(max(0.02, 1 - ((k - 0.86) / 0.14) ^ 2)) or 1; return lerp(3.53, 3.86, k) + (t - 0.5) * lerp(0.6, 0.44, k) * h end -- k = 0 .. 1 outwards, t = 0 .. 1 up
		s:mesh("charon.lamps", function() -- dark lamp housings, a pointed shadow runs from them towards the nose
			return G.tint({ { body.pair(function(p, t) return body.front(lerp(2.95, 5.28, p), lampY(p, t)) end, { nu = 14, nv = 3, out = 0.05 }), c(34, 38, 48) },
				{ body.pair(function(p, t) local z = lerp(1.8, 2.96, p); return body.front(z, lerp(3.8, 3.83, p) - (1 - t) * 0.6 * p ^ 1.2) end, { nu = 6, nv = 2, out = 0.04 }), c(12, 14, 20) } })
		end, WHITE, "Gloss")
		local eyes = s:check("count", 4, 3)
		local light = s:limb("Lamps", CF(), "glow 0.4 5 up")
		light:mesh(eyes == 4 and "charon.leds" or "charon.leds.fake", function()
			local list = {}
			for i = 1, eyes do
				local a, w = 0.06 + (i - 1) / eyes * 0.88, 0.88 / eyes * 0.62
				table.insert(list, G.skin(function(p, t) local k = a + p * w; return body.front(lerp(2.95, 5.28, k), lampY(min(k, 0.9), lerp(0.34, 0.84, t))) end, { nu = 2, nv = 1, out = 0.1, mid = body.mid }))
			end
			return G.both(G.join(table.unpack(list)))
		end, c(150, 172, 202), "Neon")
		s:mesh("charon.blade", function() return body.pair(function(p, t) local z = lerp(1.2, 5.97, p); return body.front(z, chinY(z) + lerp(-0.04, 0.12, t)) end, { nu = 16, nv = 1, out = 0.13 }) end, CHROME, "Chrome")
		s:mesh("charon.splitter", function() -- black splitter: follows the nose, seen from above. And the skirts between the wheels
			local function plate(y, h, more)
				local t, o = {}, {}
				for i = 0, 12 do local x = lerp(-14 - more, -9.75, (i / 12) ^ 1.7); table.insert(t, { x, L.foot(x + more) + more * 0.6 }) end
				for _, p in t do table.insert(o, { p[1], p[2] }) end
				for i = #t, 1, -1 do table.insert(o, { t[i][1], -t[i][2] }) end
				return G.move(G.extrude(o, h, { up = true, bevel = 0.05 }), CF(0, y, 0))
			end
			return G.join(plate(0.62, 0.22, 0.3), plate(0.93, 0.56, 0.05), body.pair(function(p, t) local y = lerp(0.62, 1.34, t); return body.side(lerp(FX + sqrt((FR + 0.22) ^ 2 - (y - FR) ^ 2), RX - sqrt((RR + 0.22) ^ 2 - (y - RR) ^ 2), p), y) + V(0, 0, 0.22 - 0.16 * t) end, { nu = 10, nv = 3, out = 0.02 }))
		end, BLACK, "Smooth")
		s:mesh("charon.mirrors", function() -- shells: dark on top, a silver line, light blue below, glass at the back
			local rows = {}
			for _, q in { { -0.66, 0.1 }, { -0.58, 0.42 }, { -0.38, 0.72 }, { -0.1, 0.93 }, { 0.2, 1 }, { 0.44, 0.96 } } do
				local row = {}
				for k = 0, 17 do local a = 2 * math.pi * k / 18; local u, w = cos(a), sin(a); u, w = math.sign(u) * abs(u) ^ 0.78, math.sign(w) * abs(w) ^ 0.78; row[k + 1] = V(q[1] - 0.12 * u, (w * (w < 0 and 0.3 or 0.5) - 0.06 * u) * q[2], u * (u > 0 and 0.72 or 0.62) * q[2]) end
				table.insert(rows, row)
			end
			local at = CF(-2.9, 5.78, 6.2) * ry(-10)
			local up, rest = G.split(G.move(G.loft(rows), CF()), function(p) return p.Y + 0.02 end, 50)
			local line, down = G.split(rest, function(p) return p.Y + 0.1 end)
			local function set(m) m.v = G.move({ v = m.v, f = m.f }, at).v; local n = {}; for i, q in m.n do n[i] = { at:VectorToWorldSpace(q[1]), at:VectorToWorldSpace(q[2]), at:VectorToWorldSpace(q[3]) } end; m.n = n; return m end
			local pane = {}
			for k = 0, 15 do local a = 2 * math.pi * k / 16; local u, w = cos(a), sin(a); u, w = math.sign(u) * abs(u) ^ 0.78, math.sign(w) * abs(w) ^ 0.78; pane[k + 1] = { -u * (u > 0 and 0.62 or 0.54), w * (w < 0 and 0.2 or 0.4) - 0.05 * u } end
			local list = { { set(up), NAVY }, { set(line), EDGE }, { set(down), SKY }, { G.move(G.extrude(pane, 0.04), at * CF(0.45, 0, 0) * ry(90)), c(122, 146, 176) }, { G.tube({ V(-3.15, 4.9, 5.3), V(-3.05, 5.2, 5.6), V(-2.95, 5.55, 5.95) }, { 0.27, 0.2, 0.19 }, { n = 7, flat = 0.7 }), SKY } }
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

		------------------------------ back: a bowed dark panel with round corners, framed by the body. Seen from behind: x across, y up, z out. The light runs over the whole width
		local W, TOP, LOW = L.wide(13.5), L.edge(13.5), L.low(13.5) -- half width, upper and lower edge of the panel
		local function capY(x) x = abs(x); return TOP - 1.15 + sqrt(max(0, 1.15 ^ 2 - max(0, x - W + 1.15) ^ 2)), LOW + 1 - sqrt(max(0, 1 - max(0, x - W + 1) ^ 2)) end -- upper and lower edge at this place
		local tail = CF(13.5, 0, 0) * ry(90)
		local function across(x0, x1, y, h, z0, z1, round) -- a bar over the tail from x0 to x1, h high, from depth z0 to z1, it follows the bow
			local rows, r = {}, round and h / 2 or 0.001
			local function row(x, k) table.insert(rows, { V(x, y - h / 2 * k, z0 - bow(x)), V(x, y + h / 2 * k, z0 - bow(x)), V(x, y + h / 2 * k, z1 - bow(x)), V(x, y - h / 2 * k, z1 - bow(x)) }) end
			if round then for _, a in { 85, 55, 25 } do row(x0 + r - r * sin(rad(a)), cos(rad(a))) end end
			local n = math.ceil((x1 - x0) / 0.95)
			for i = 0, n do row(lerp(x0 + r, x1 - r, i / n), 1) end
			if round then for _, a in { 25, 55, 85 } do row(x1 - r + r * sin(rad(a)), cos(rad(a))) end end
			return G.loft(rows)
		end
		local function twice(m) return G.join(m, G.scale(m, -1, 1, 1)) end
		s:mesh("charon.rim", function() -- smooth band where the body ends, a thin rolled edge round the panel
			local pts = {}
			local function put(x, y) table.insert(pts, V(x, y, 0.03 - bow(x))) end
			for i = 0, 8 do local a = rad(90 * i / 8); put(W - 1.15 + 1.15 * cos(a), TOP - 1.15 + 1.15 * sin(a)) end
			for i = 1, 7 do put(lerp(W - 1.15, -W + 1.15, i / 8), TOP) end
			for i = 0, 8 do local a = rad(90 + 90 * i / 8); put(-W + 1.15 + 1.15 * cos(a), TOP - 1.15 + 1.15 * sin(a)) end
			for i = 0, 6 do local a = rad(180 + 90 * i / 6); put(-W + 1 + cos(a), LOW + 1 + sin(a)) end
			for i = 1, 7 do put(lerp(-W + 1, W - 1, i / 8), LOW) end
			for i = 0, 6 do local a = rad(270 + 90 * i / 6); put(W - 1 + cos(a), LOW + 1 + sin(a)) end
			local ring = G.move(G.tube(pts, 0.13, { n = 6, closed = true }), tail)
			local lid = warp(G.skin(function(p, t) return over(lerp(12.86, 13.42, p), 2 * t - 1) end, { nu = 1, nv = 12, out = 0, deep = 0.12, mid = mid }))
			return G.tint({ { body3().band, NAVY }, { ring, NAVY }, { lid, NAVY } })
		end, WHITE, "Gloss")
		s:mesh("charon.tail", function() -- dark panel with nets, place for the name, black bumper with fins and a fine silver line
			local panel = G.skin(function(p, t) local x = (W - 0.02) * sin((p - 0.5) * math.pi); local a, b = capY(x); return V(x, lerp(b, a, t), 0.02 - bow(x)) end, { nu = 18, nv = 3, out = 0, deep = 0.1, mid = V(0, 3.8, -6) })
			local r = bars()
			local function inner(y) return lerp(2.85, 2.35, (y - 2.6) / 2.4) end -- the nets reach further in at the top
			for _, q in { 1, -1 } do
				net(r, function(x, y) return V(x * q, y, 0.09 - bow(x)), V(q * 0.25, 0, 1) end, 2.3, 5.75, 2.4, 5.3, 0.5, 0.27, 0.05, function(x, y) local a, b = capY(x); return y < a - 0.16 and y > b + 0.16 and x > inner(y) and x < W - 0.2 and abs(y - 4.24) > 0.24 end)
				for _, y in { { 2.45, 3.98 }, { 4.5, 5.2 } } do bar(r, V(inner(y[1]) * q, y[1], 0.1), V(inner(y[2]) * q, y[2], 0.1), 0.06, V(0, 0, 1)) end
			end
			local rows = {} -- the black bumper below, bowed as well
			for i = 0, 14 do local x = 5.98 * sin((i / 14 - 0.5) * math.pi); local a = abs(x); local low = a < 4.4 and 0.85 or lerp(0.85, 1.75, ((a - 4.4) / 1.58) ^ 2); rows[i + 1] = { V(x, low, -1.65 - bow(x) * 0.6), V(x, 2.35, -1.65 - bow(x) * 0.6), V(x, 2.35, -0.02 - bow(x)), V(x, 2.05, 0.2 - bow(x)), V(x, low, 0.02 - bow(x)) } end
			local fins, trim = {}, {}
			for _, z in { 2.55, 3.35, 4.15 } do table.insert(fins, G.move(G.extrude({ { -0.4, 0.92 }, { 0.1, 0.96 }, { 0.26, 1.9 }, { -0.4, 1.9 } }, 0.06), CF(z, 0, 0.06 - bow(z)) * ry(-90))) end
			for i = 0, 8 do local x = lerp(2, 5.7, i / 8); trim[i + 1] = V(x, 1.98 + 0.2 * sin((i / 8) * math.pi / 2), 0.22 - bow(x)) end
			return G.tint({ { panel, BLACK }, { r, c(66, 70, 82) }, { G.move(G.extrude(G.roundRect(4.7, 1.1, 0.2, 5), 0.2, { bevel = 0.04 }), CF(0, 3.2, 0.06)), c(34, 36, 44) },
				{ G.loft(rows), BLACK }, { twice(G.join(table.unpack(fins))), c(72, 76, 87) }, { twice(G.tube(trim, 0.045, { n = 4 })), c(176, 182, 192) } })
		end, WHITE, "Smooth", { at = tail })
		s:text(tail * CF(0, 3.2, 0.18), 4.4, 0.78, s:check("label", "BUGNOTTI", "BUGNOTI"), { color = c(196, 202, 212), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		s:mesh("charon.boat", boat, c(206, 212, 220), "Gloss", { at = tail * CF(0, 4.72, 0.08), size = V(0.46, 0.46, 0.6) })
		s:mesh("charon.lightframe", function() return G.tint({ { twice(across(3.1, 5.72, 4.24, 0.46, 0, 0.12, true)), c(120, 14, 22) }, { across(-5.66, 5.66, 4.24, 0.27, 0, 0.2, true), c(206, 212, 220) } }) end, WHITE, "Gloss", { at = tail })
		local red = s:limb("RedLine", CF(), "glow 0.5 4 up")
		red:mesh("charon.redline", function() return across(-5.56, 5.56, 4.24, 0.1, 0.16, 0.24, true) end, c(255, 30, 38), "Neon", { at = tail })
		local function hexa(w, h, k) return { { -w, 0 }, { -w + k, h }, { w - k, h }, { w, 0 }, { w - k, -h }, { -w + k, -h } } end
		s:mesh("charon.exhaust", function() return G.extrude(hexa(1.86, 0.5, 0.52), 0.5, { bevel = 0.07 }) end, CHROME, "Chrome", { at = CF(13.72, 1.46, 0) * ry(90) })
		s:mesh("charon.pipes", function() local m = G.extrude(hexa(0.72, 0.34, 0.27), 0.12); local bar1 = G.cube(0.07, 0.62, 0.14); return G.tint({ { twice(G.move(m, CF(0.86, 0, 0))), c(12, 12, 15) }, { twice(G.move(bar1, CF(0.86, 0, 0.02))), CHROME } }) end, WHITE, "Smooth", { at = CF(13.93, 1.46, 0) * ry(90) })
		-- wing on two silver posts, rises and lowers
		local wing = s:limb("Wing", CF(12.1, 5.72, 0), "slide y 0.8 9 hold")
		wing:mesh("charon.wing", function() -- the front edge runs back at the tips
			local rows = {}
			for i = 0, 18 do
				local k = sin(lerp(-math.pi / 2, math.pi / 2, i / 18))
				local p, q = V(-1.75 + 2.05 * k ^ 4, 0.12 - 0.16 * k * k, k * 4.95), V(1.75 - 0.65 * k * k, 0.34 - 0.2 * k * k, k * 4.95)
				local h, m = 0.14 * (1 - 0.65 * k ^ 4), p:Lerp(q, 0.4)
				rows[i + 1] = { p, V(m.X, m.Y + h, m.Z), q + V(0, 0.05, 0), q - V(0, 0.08, 0), V(m.X, m.Y - h, m.Z) }
			end
			return G.loft(rows)
		end, NAVY, "Gloss")
		for _, z in { -2.55, 2.55 } do wing:cyl(0.1, -1.25, z, 0.36, 1.3, CHROME, "Chrome") end

		------------------------------ wheels: thin tire, five Y spokes, dark with polished edges, light blue brakes. The front wheels steer a little
		local function wheel(name, x, z, r, w, idle)
			local k = s:limb(name, CF(x, r, z) * (z < 0 and ry(180) or CF()), idle)
			k:mesh("charon.tire", function() return G.lathe({ { 0.78, 0.1 }, { 0.84, 0 }, { 0.95, 0.02 }, { 1, 0.2 }, { 1, 0.8 }, { 0.95, 0.98 }, { 0.84, 1 }, { 0.78, 0.9 } }, { n = 32, closed = true }) end, RUBBER, "Smooth", { at = CF(0, 0, -w / 2) * rx(90), size = V(r, w, r) })
			k:mesh("charon.brake", function() -- drawn for a radius of 1: dark inside of the rim, brake disc, blue caliper
				local out, inn = G.arc(0, 0, 0.66, 118, 196, 8), G.arc(0, 0, 0.44, 196, 118, 8)
				for _, q in inn do table.insert(out, q) end
				return G.tint({ { G.move(G.lathe({ { 0.8, -0.5 }, { 0.8, 0 }, { 0.78, 0 }, { 0.76, -0.4 }, { 0, -0.4 } }, { n = 24 }), rx(90)), c(22, 23, 28) }, { G.extrude(G.circle(0.58, 22), 0.06), c(74, 77, 87) }, { G.extrude(G.circle(0.24, 14), 0.12), c(40, 42, 50) }, { G.move(G.extrude(out, 0.16, { bevel = 0.03 }), CF(0, 0, 0.04)), SKY } })
			end, WHITE, "Smooth", { size = V(r, r, w * 0.9), at = CF(0, 0, w * 0.1) })
			k:mesh("charon.arms", function()
				-- one arm of a pair: a common stem from the hub, at the half the two part and run to the rim. face = how far out, off = how far beside the middle, wide = half width
				local face, off, wide = G.curve({ { 0.06, 0.05 }, { 0.34, 0.07 }, { 0.6, 0.12 }, { 0.78, 0.17 } }), G.curve({ { 0.06, 0.02 }, { 0.38, 0.03 }, { 0.52, 0.1 }, { 0.76, 0.24 } }), G.curve({ { 0.06, 0.06 }, { 0.38, 0.052 }, { 0.76, 0.042 } })
				local function arm(a)
					local rows = {}
					for i, y in { 0.06, 0.38, 0.5, 0.63, 0.76 } do local x, h, z = a * off(y), wide(y), face(y); rows[i] = { V(x - h - 0.02, y, z - 0.16), V(x + h + 0.02, y, z - 0.16), V(x + h, y, z), V(x - h, y, z) } end
					for k, p in rows[#rows] do local r = sqrt(p.X ^ 2 + p.Y ^ 2); if r > 0.785 then rows[#rows][k] = V(p.X * 0.785 / r, p.Y * 0.785 / r, p.Z) end end -- the corners stay inside the silver ring
					return G.loft(rows)
				end
				local star, edge = G.spin(G.join(arm(1), arm(-1)), 5, "z"), bars()
				for i = 0, 4 do for _, a in { 1, -1 } do for _, q in { 1, -1 } do -- polished edges on both sides of every arm
					local turn, last = CFrame.Angles(0, 0, -2 * math.pi * i / 5), nil
					for _, y in (q == 1 and { 0.17, 0.38, 0.45, 0.52, 0.63, 0.755 } or { 0.455, 0.52, 0.63, 0.755 }) do
						local p = V(a * (off(y) + q * (wide(y) - 0.014)), y, face(y) + 0.008)
						if last then bar(edge, turn * last, turn * p, 0.034, turn * V(0, 0, 1)) end
						last = p
					end
				end end end
				local ring = G.move(G.lathe({ { 0.735, 0.03 }, { 0.785, 0.03 }, { 0.785, 0.17 }, { 0.75, 0.17 } }, { n = 32, closed = true }), rx(90))
				local shine = G.move(G.lathe({ { 0.778, 0.03 }, { 0.8, 0.03 }, { 0.8, 0.2 }, { 0.778, 0.2 } }, { n = 32, closed = true }), rx(90))
				local nuts = {}
				for i = 0, 4 do local a = rad(54 + 72 * i); table.insert(nuts, G.move(G.extrude(G.circle(0.022, 6), 0.03), CF(cos(a) * 0.105, sin(a) * 0.105, 0.09))) end
				return G.tint({ { star, function(p) return p.Z > face(sqrt(p.X ^ 2 + p.Y ^ 2)) - 0.012 and c(50, 53, 62) or c(22, 23, 29) end }, { edge, c(204, 209, 218) }, { ring, c(50, 53, 62) }, { shine, c(176, 182, 192) }, { G.move(G.extrude(G.circle(0.155, 16), 0.1), CF(0, 0, 0.035)), c(46, 49, 58) }, { G.move(G.extrude(G.circle(0.06, 10), 0.03), CF(0, 0, 0.095)), c(176, 182, 192) }, { G.join(table.unpack(nuts)), c(150, 155, 166) } })
			end, WHITE, "Gloss", { size = V(r, r, r), at = CF(0, 0, w * 0.32) })
		end
		wheel("FrontLeft", FX, 5.16, FR, 1.7, "turn y 10 7")
		wheel("FrontRight", FX, -5.16, FR, 1.7, "turn y 10 7")
		wheel("RearLeft", RX, 5.1, RR, 2.1)
		wheel("RearRight", RX, -5.1, RR, 2.1)
	end)
end
