--[[ REAL OR FAKE - trial file: the second version of the Bugnotti Charon. Moves into ItemsCars.luau when it is better than the first one. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local max, min, abs, sqrt, sin, cos, rad, clamp = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.clamp
	local BLACK, GLASS, RUBBER, SILVER, CHROME = c(18, 19, 24), c(16, 22, 34), c(26, 27, 31), c(128, 133, 142), c(136, 141, 150)
	local shell = G.shell
	local function pair(S, fn, o) return S.pair(fn, o) end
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

	------------------------------------------------------------------------------------------------
	-- BUGNOTTI CHARON: two-tone blue hypercar, big silver C on both sides, horseshoe nose, four square lamps on each side, one red light over the whole back.
	-- Measured on five photos: front axle at 24 % of the length, rear axle at 84 %, windshield 25 to 42 %, highest roof 51 %, C furthest back at 74 %
	Items.add("bugnotticharon", { name = "Bugnotti Charon", family = "Cars", level = "Legendary", yaw = 35 }, function(s)
		local SKY, NAVY, LINE = c(12, 122, 206), c(14, 22, 66), s:check("color", CHROME, c(206, 146, 44))
		local FX, RX, FR, RR = -7.3, 9.4, 2.1, 2.16
		local body = shell({
			from = -14, to = 13.5, low = { { -14, 1.05 }, { -11, 1.15 }, { -9, 0.95 }, { 11, 0.95 }, { 12, 1.7 }, { 13.5, 2.2 } },
			round = { { -14, 0.55 }, { -12.6, 0.8 }, { -11, 1.2 }, { -8, 1.5 }, { -4, 1.1 }, { 1, 0.9 }, { 4.5, 1.4 }, { 7, 2 }, { 10, 2 }, { 12, 1.5 }, { 13.5, 1.15 } },
			mid = { { -14, 3.62 }, { -13.3, 3.92 }, { -12, 4.36 }, { -10, 4.86 }, { -8, 5.2 }, { -6, 5.36 }, { 0, 5.3 }, { 9, 5.5 }, { 13.5, 5.2 } },
			edge = { { -14, 3.45 }, { -13.4, 3.78 }, { -12.6, 4.22 }, { -11.6, 4.72 }, { -10.4, 5.18 }, { -9, 5.52 }, { -7.3, 5.68 }, { -5.6, 5.58 }, { -4, 5.38 }, { -1, 5.24 }, { 2, 5.32 }, { 4.5, 5.6 }, { 7, 5.92 }, { 9.4, 5.98 }, { 11.5, 5.8 }, { 13.5, 5.42 } },
			wide = { { -14, 1.8 }, { -13.75, 2.75 }, { -13.3, 3.85 }, { -12.7, 4.8 }, { -12, 5.45 }, { -11.1, 5.9 }, { -10, 6.12 }, { -7.3, 6.22 }, { -5.4, 6.12 }, { -3.6, 5.88 }, { -1, 5.72 }, { 2, 5.74 }, { 5, 6 }, { 7.4, 6.28 }, { 9.4, 6.36 }, { 11.4, 6.3 }, { 13.5, 6.05 } },
			foot = { { -14, 1.7 }, { -13.3, 3.6 }, { -12, 5.25 }, { -11, 5.75 }, { -9.6, 6.05 }, { -5, 5.95 }, { -3.4, 5.6 }, { 2, 5.45 }, { 5, 5.8 }, { 7, 6.18 }, { 11.8, 6.2 }, { 13.5, 5.9 } },
			arches = { { FX, FR, FR + 0.27 }, { RX, RR, RR + 0.28 } },
		})
		local cabin = shell({
			from = -7.3, to = 13.3, low = 4.4, bulge = 1.25, round = { { -7.3, 0.4 }, { -4, 0.6 }, { 0, 0.8 }, { 4, 0.9 }, { 8, 1.2 }, { 13.3, 0.9 } },
			mid = { { -7.3, 5.22 }, { -6, 5.74 }, { -4, 6.44 }, { -2.2, 6.99 }, { -0.8, 7.31 }, { 0.4, 7.44 }, { 2, 7.44 }, { 4, 7.27 }, { 6, 6.98 }, { 8, 6.62 }, { 10, 6.22 }, { 12, 5.76 }, { 13.3, 5.4 } },
			edge = { { -7.3, 5.1 }, { -5.6, 5.34 }, { -4.3, 5.56 }, { -3.2, 5.98 }, { -2.2, 6.38 }, { -1, 6.73 }, { 0.4, 6.95 }, { 2.4, 6.99 }, { 4, 6.82 }, { 6, 6.5 }, { 8, 6.18 }, { 10, 5.86 }, { 12, 5.5 }, { 13.3, 5.2 } },
			wide = { { -7.3, 2.5 }, { -6.6, 3.35 }, { -5.6, 3.95 }, { -4.3, 4.3 }, { -2.2, 3.95 }, { 0.4, 3.55 }, { 3, 3.42 }, { 6, 3.5 }, { 8, 3.5 }, { 10, 3.3 }, { 12, 2.9 }, { 13.3, 2.5 } },
			foot = { { -7.3, 2.8 }, { -5.6, 4.35 }, { -4.3, 4.9 }, { -2, 5.02 }, { 2, 5.02 }, { 5, 5.1 }, { 8, 5 }, { 10, 4.6 }, { 13.3, 3.6 } },
		})
		local SPLIT = 5.4
		s:mesh("charon.front", function() return body.mesh(-14, SPLIT) end, SKY, "Paint")
		s:mesh("charon.rear", function() return body.mesh(SPLIT, 13.5) end, NAVY, "Paint")
		s:mesh("charon.cabin", function() return cabin.mesh(-7.3, 13.3) end, NAVY, "Paint")
		s:box(0.4, 0.5, 0, 24.6, 2.4, 7.6, BLACK, "Smooth") -- floor
		s:mesh("charon.wells", function() -- dark discs behind the wheels, so nobody can look through the car
			local function well(x, r, z) return G.move(G.extrude(G.arc(0, 0, r + 0.25, -35, 215, 20), 1), CF(x, r, z - 0.6)) end
			return G.both(G.join(well(FX, FR, 4.31), well(RX, RR, 4.05)))
		end, BLACK, "Smooth")

		-- the silver C: along the roof, round behind the window, down and forward on the sill
		local CX = { { -4.35, 5.42 }, { -3.3, 5.93 }, { -2.2, 6.36 }, { -0.9, 6.74 }, { 0.6, 6.95 }, { 2.4, 6.97 }, { 3.9, 6.78 }, { 5.2, 6.32 }, { 6.2, 5.6 }, { 6.72, 4.7 }, { 6.6, 3.8 }, { 5.95, 3.05 }, { 4.8, 2.44 }, { 3, 1.98 }, { 0.6, 1.7 }, { -2, 1.55 }, { -4.75, 1.5 } }
		local function onCar(x, y) return y > body.line.edge(x) and max(cabin.side(x, y).Z, y < body.line.edge(x) + 0.5 and lerp(body.line.wide(x) - body.line.round(x), cabin.side(x, y).Z, clamp((y - body.line.edge(x)) * 2, 0, 1)) or 0) or max(body.side(x, y).Z, cabin.side(x, y).Z) end
		local cee = {}
		do
			local pts = {}
			for _, q in CX do table.insert(pts, V(q[1], q[2], 0)) end
			pts = smooth(pts, 4)
			local z = {}
			for i, p in pts do z[i] = onCar(p.X, p.Y) end
			for _ = 1, 2 do local n = {}; for i in z do n[i] = max(z[i], ((z[i - 1] or z[i]) + z[i] + (z[i + 1] or z[i])) / 3) end; z = n end
			for i, p in pts do cee[i] = V(p.X, p.Y, z[i] + 0.03) end
		end
		s:mesh("charon.cline", function() return G.both(G.tube(cee, 0.17, { n = 8 })) end, LINE, "Chrome")
		local function backOfC(y) -- where the lower, rear half of the C is at this height
			local best = 4
			for i = 2, #cee do local a, b = cee[i - 1], cee[i]; if (a.Y - y) * (b.Y - y) <= 0 and max(a.X, b.X) > 2.5 and a.Y < 6 and abs(a.Y - b.Y) > 1e-4 then best = lerp(a.X, b.X, (y - a.Y) / (b.Y - a.Y)) end end
			return best
		end
		local function underC(x) for i = #cee, 2, -1 do local a, b = cee[i], cee[i - 1]; if (a.X - x) * (b.X - x) <= 0 and a.Y < 2.8 and abs(a.X - b.X) > 1e-4 then return lerp(a.Y, b.Y, (x - a.X) / (b.X - a.X)) end end return 1.5 end
		-- dark air scoop in front of the C, dark blue below it
		local scoop = G.curve({ { 2.1, 0 }, { 2.7, 0.25 }, { 3.2, 0.8 }, { 3.8, 1.18 }, { 4.7, 1.36 }, { 5.6, 1.1 } })
		s:mesh("charon.scoop", function() return pair(body, function(p, t) local y = lerp(2.5, 5.68, t); return body.side(lerp(backOfC(y) - scoop(y), backOfC(y), p), y) end, { nu = 4, nv = 10, out = 0.07 }) end, BLACK, "Stud", { bump = 0.4 })
		s:mesh("charon.wedge", function() return pair(body, function(p, t) local x = lerp(-1.4, 5.45, p); return body.side(x, lerp(1.3, underC(x), t)) end, { nu = 10, nv = 2, out = 0.05 }) end, NAVY, "Smooth")
		if s:check("seams", false, true) then -- the fake: dark blue runs over the line onto the door
			s:mesh("charon.spill", function() return pair(body, function(p, t) local y = lerp(1.75, 4.6, t); return body.side(lerp(backOfC(y) - 2.6 - 0.5 * sin(t * 9) - 0.25 * sin(t * 23), max(backOfC(y) - 0.1, 3), p), y) end, { nu = 6, nv = 14, out = 0.12 }) end, NAVY, "Paint")
		end
		-- door lines and handle
		s:mesh("charon.gaps", function()
			local function line(x0, y0, x1, y1, w) return body.panel(function(p, t) local y = lerp(y0, y1, p); return body.side(lerp(x0, x1, p) + (t - 0.5) * w, y) end, { nu = 7, nv = 1, out = 0.035 }) end
			return G.both(G.join(line(-4.25, 5.2, -4.1, 1.6, 0.09), line(3.55, 5.3, 1.9, 1.85, 0.09)))
		end, Items.shade(SKY, 0.35), "Smooth")
		s:mesh("charon.handle", function() return pair(body, function(p, t) return body.side(lerp(1.35, 2.45, p), lerp(3.86, 4.14, t)) end, { nu = 2, nv = 1, out = 0.14 }) end, Items.shade(SKY, 0.6), "Smooth")

		-- glass: long windshield like a visor, seats behind it, side windows, two windows over the engine
		s:mesh("charon.windshield", function() return one(cabin, function(p, t) local x = lerp(-7.2, -1.9, p); return cabin.top(x, lerp(-1, 1, t) * (cabin.line.wide(x) - 0.28)) end, { nu = 9, nv = 12, out = 0.05 }) end, GLASS, "Gloss")
		s:mesh("charon.seats", function()
			local function seat(z0) return cabin.panel(function(p, t) local a = lerp(-1, 1, t); local x = lerp(-5, -3.2, p); return cabin.top(x, z0 + a * 0.62 * sqrt(max(0.05, 1 - (2 * p - 1.1) ^ 4 * 0.6))) end, { nu = 6, nv = 5, out = 0.09 }) end
			return G.both(seat(1.5))
		end, c(12, 62, 108), "Smooth")
		s:mesh("charon.windows", function() return pair(cabin, function(p, t) local x = lerp(-3.75, 5.0, p); local top = cabin.line.edge(x) - 0.34; if x > 3.6 then top = min(top, 6.82 - (x - 3.6) * 0.62 - (x - 3.6) ^ 2 * 0.16) end; return cabin.side(x, lerp(5.2, max(top, 5.3), t)) end, { nu = 12, nv = 4, out = 0.05 }) end, GLASS, "Gloss")
		for _, z in { -1, 1 } do s:beam(V(-6.75, cabin.top(-6.75, 0.7).Y + 0.1, z * 0.5), V(-6.1, cabin.top(-6.1, 2.9).Y + 0.12, z * 2.9), 0.13, 0.12, c(44, 46, 54), "Smooth") end
		s:mesh("charon.enginewindow", function() return pair(cabin, function(p, t) local x = lerp(5.3, 9.6, p); return cabin.top(x, lerp(0.42, lerp(2.5, 1.7, p), t)) end, { nu = 6, nv = 3, out = 0.05 }) end, GLASS, "Gloss")
		s:mesh("charon.engine", function() return pair(cabin, function(p, t) local x = lerp(6.1, 8.7, p); return cabin.top(x, lerp(0.75, 1.55, t)) end, { nu = 5, nv = 2, out = 0.12 }) end, SILVER, "Stud", { bump = 0.4 })
		s:mesh("charon.spine", function() return one(cabin, function(p, t) return cabin.top(lerp(-1.8, 12.2, p), lerp(-0.3, 0.3, t)) + V(0, 0.2 * min(1, p * 5, (1 - p) * 4) * (1 - (2 * t - 1) ^ 2 * 0.55), 0) end, { nu = 18, nv = 4, out = 0.02 }) end, NAVY, "Smooth")

		-- nose: horseshoe with net and our own sign (a ferryman in his boat), lamps, openings, silver blades, black splitter
		local function shoe(k)
			local t = {}
			for _, q in G.arc(0, 0.1, 1.4 + k, 0, 180, 18) do table.insert(t, { q[1], q[2] * 0.96 }) end
			for _, q in { { -1.3 - k * 0.95, -0.7 }, { -1.08 - k * 0.9, -1.2 - k * 0.7 }, { -0.92 - k * 0.5, -1.32 - k }, { 0.92 + k * 0.5, -1.32 - k }, { 1.08 + k * 0.9, -1.2 - k * 0.7 }, { 1.3 + k * 0.95, -0.7 } } do table.insert(t, q) end
			return t
		end
		local nose = CF(-14.06, 2.32, 0) * ry(-90) * rx(-8)
		s:mesh("charon.shoe", function() return G.frame(shoe(0.17), shoe(0), 0.62, { bevel = 0.06 }) end, CHROME, "Chrome", { at = nose })
		s:mesh("charon.grille", function() return G.extrude(shoe(0.04), 0.4) end, BLACK, "Smooth", { at = nose * CF(0, 0, -0.08) })
		local function net(w, h, step, thick) -- crossed bars, only inside the horseshoe
			local list = {}
			for _, d in { 1, -1 } do for i = -9, 9 do
				local a, b
				for k = 0, 60 do
					local y = lerp(-1.3, 1.4, k / 60)
					local x = i * step + d * y * 1.6
					local half = y > 0.1 and sqrt(max(0, 1.4 ^ 2 - ((y / 0.96) - 0.1) ^ 2)) or lerp(1.0, 1.4, clamp((y + 1.3) / 1.4, 0, 1))
					if abs(x) < half - 0.03 then a = a or V(x, y, 0); b = V(x, y, 0) end
				end
				if a and b and (b - a).Magnitude > 0.25 then
					local m, l = (a + b) / 2, (b - a).Magnitude
					table.insert(list, G.move(G.cube(l, thick, 0.08), CFrame.new(m) * CFrame.Angles(0, 0, math.atan2(b.Y - a.Y, b.X - a.X))))
				end
			end end
			return G.join(table.unpack(list))
		end
		s:mesh("charon.net", function() return net(2.8, 2.8, 0.42, 0.07) end, c(56, 59, 70), "Smooth", { at = nose * CF(0, 0, 0.14) })
		s:mesh("charon.boat", function() -- the ferryman in his boat
			local out, inn = G.arc(0, 0.62, 0.78, 222, 318, 12), G.arc(0, 0.9, 0.86, 311, 229, 12)
			for _, q in inn do table.insert(out, q) end
			local oar = CFrame.new(0.3, 0.02, 0.03) * CFrame.Angles(0, 0, rad(38))
			return G.join(G.extrude(out, 0.14), G.extrude({ { -0.24, -0.1 }, { 0.06, -0.1 }, { 0.02, 0.24 }, { -0.16, 0.24 } }, 0.12), G.move(G.extrude(G.circle(0.115, 12), 0.12), CFrame.new(-0.07, 0.37, 0)),
				G.move(G.cube(0.07, 1.0, 0.1), oar), G.move(G.extrude(G.circle(0.13, 12), 0.1), oar * CFrame.new(0, -0.52, 0) * CFrame.Angles(0, 0, 0)))
		end, c(206, 212, 220), "Gloss", { at = nose * CF(0, 0.72, 0.26) })
		local bow = {}
		do
			local at, sum = {}, 0
			for i = 0, 80 do local x = lerp(-13.86, -10.9, i / 80); local z = body.line.wide(x); if i > 0 then sum += sqrt((x - at[i].x) ^ 2 + (z - at[i].z) ^ 2) end; at[i + 1] = { x = x, z = z, l = sum } end
			for i, q in at do bow[i] = { q.l / sum, q.x } end
		end
		local onBow = G.curve(bow) -- 0 = beside the horseshoe, 1 = round the corner, before the wheel
		local function lampY(p, t) return lerp(lerp(3.0, 3.62, p), lerp(3.3, 4.2, p ^ 0.8), t) end
		local function lampX(p) return onBow(lerp(0.2, 0.86, p)) end
		s:mesh("charon.lamps", function() return pair(body, function(p, t) return body.side(lampX(p), lampY(p, t)) end, { nu = 9, nv = 3, out = 0.05 }) end, c(20, 23, 31), "Gloss")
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
		local function low(p, t) return body.side(onBow(lerp(0.12, 0.92, p)), t) end
		s:mesh("charon.intakes", function() return pair(body, function(p, t) return low(p, lerp(lerp(1.62, 2.12, p), lerp(2.24, 2.68, p), t)) end, { nu = 8, nv = 2, out = 0.04 }) end, BLACK, "Smooth")
		s:mesh("charon.intakenet", function()
			local list = {}
			for _, d in { 0, 1 } do for i = 0, 7 do
				table.insert(list, body.panel(function(p, t) local q = (i + (d == 0 and p or 1 - p)) / 8; return low(clamp(q + (t - 0.5) * 0.018, 0, 1), lerp(lerp(1.62, 2.12, q), lerp(2.24, 2.68, q), p)) end, { nu = 2, nv = 1, out = 0.09, deep = 0.02 }))
			end end
			return G.both(G.join(table.unpack(list)))
		end, c(74, 78, 90), "Smooth")
		s:mesh("charon.blade", function() return pair(body, function(p, t) return low(p, lerp(lerp(1.24, 1.66, p), lerp(1.4, 1.84, p), t)) end, { nu = 8, nv = 1, out = 0.16 }) end, CHROME, "Chrome")
		local function plate(name, y, h, more, col) -- black splitter: follows the nose, seen from above
			s:mesh(name, function()
				local t, o = {}, {}
				for i = 0, 12 do local x = lerp(-14 - more, -9.75, (i / 12) ^ 1.7); table.insert(t, { x, body.line.foot(x + more) + more * 0.6 }) end
				for _, p in t do table.insert(o, { p[1], p[2] }) end
				for i = #t, 1, -1 do table.insert(o, { t[i][1], -t[i][2] }) end
				return G.extrude(o, h, { up = true, bevel = 0.05 })
			end, col, "Smooth", { at = CF(0, y, 0) })
		end
		plate("charon.splitter", 0.42, 0.28, 0.32, BLACK)
		plate("charon.chin", 0.68, 0.55, 0.06, BLACK)
		s:mesh("charon.hoodline", function() return pair(body, function(p, t) local x = lerp(-13.55, -6.2, p); local z = lerp(1.15, 3.95, p ^ 0.75); return body.top(x, z + t * 0.09) end, { nu = 16, nv = 1, out = 0.03 }) end, Items.shade(SKY, 0.35), "Smooth")
		-- arches with a rolled edge, sill, mirrors
		s:mesh("charon.lips", function()
			local function lip(cx, cy, r, x0) local pts = {}; for i = 0, 18 do local a = rad(lerp(-14, 194, i / 18)); local x, y = cx + cos(a) * r, cy + sin(a) * r; table.insert(pts, V(x, y, body.side(x, y).Z - 0.02)) end; return G.tube(pts, 0.1, { n = 6 }) end
			return G.both(G.join(lip(FX, FR, FR + 0.27), lip(RX, RR, RR + 0.28)))
		end, BLACK, "Smooth")
		s:mesh("charon.skirt", function() return pair(body, function(p, t) return body.side(lerp(-4.95, 6.95, p), lerp(0.6, 1.36, t)) end, { nu = 9, nv = 2, out = 0.2 }) end, BLACK, "Smooth")
		for _, z in { -1, 1 } do
			s:shCF("egg", CF(-2.75, 5.86, z * 6.28) * ry(z * -10), 1.05, 0.72, 1.4, NAVY, "Smooth")
			s:shCF("egg", CF(-2.6, 5.7, z * 6.28) * ry(z * -10), 1.02, 0.6, 1.42, SKY, "Smooth")
			s:beam(V(-2.65, 5.2, z * 5.3), V(-2.65, 5.6, z * 5.95), 0.34, 0.2, SKY, "Smooth")
		end

		-- back: one big dark panel with round corners, framed by the body. The light runs over the whole width
		local function rim(inset) -- cross section of the tail, seen from behind
			local x, t = 13.5, {}
			local w, e, b, r = body.line.wide(x), body.line.edge(x), body.line.low(x), body.line.round(x)
			w -= inset; e -= inset; b += inset * 0.6
			for _, q in G.arc(w - r, e - r, r, 0, 90, 8) do table.insert(t, q) end
			for i = #t, 1, -1 do table.insert(t, { -t[i][1], t[i][2] }) end
			table.insert(t, { -w + 0.1, b + 0.5 }); table.insert(t, { -w + 0.6, b }); table.insert(t, { w - 0.6, b }); table.insert(t, { w - 0.1, b + 0.5 })
			return t
		end
		local tail = CF(13.5, 0, 0) * ry(90)
		s:mesh("charon.rim", function() return G.frame(rim(0), rim(0.3), 0.62, { bevel = 0.08 }) end, NAVY, "Smooth", { at = tail * CF(0, 0, 0.3) })
		s:mesh("charon.tail", function() return G.extrude(rim(0.24), 0.2) end, BLACK, "Smooth", { at = tail * CF(0, 0, 0.06) })
		s:mesh("charon.backnet", function()
			local list, x0, x1, y0, y1 = {}, 2.85, 5.35, 2.68, 4.95
			for _, d in { 1, -1 } do for i = -5, 13 do
				local a, b
				for k = 0, 40 do local y = lerp(y0, y1, k / 40); local x = x0 + i * 0.36 + d * (y - 3.8) * 0.7; if x > x0 and x < x1 then a = a or V(x, y, 0); b = V(x, y, 0) end end
				if a and b and (b - a).Magnitude > 0.3 then table.insert(list, G.move(G.cube(0.065, (b - a).Magnitude, 0.06), CFrame.new((a + b) / 2) * CFrame.Angles(0, 0, -math.atan2(b.X - a.X, b.Y - a.Y)))) end
			end end
			local half = G.join(table.unpack(list))
			return G.join(half, G.scale(half, -1, 1, 1))
		end, c(66, 70, 82), "Smooth", { at = tail * CF(0, 0, 0.2) })
		local function bar(name, w, h, d, r) return function() return G.extrude(G.roundRect(w, h, r, 5), d, { bevel = 0.04 }) end end
		s:mesh("charon.plate", bar("plate", 5, 1.15, 0.3, 0.2), c(34, 36, 44), "Smooth", { at = tail * CF(0, 3.2, 0.2) }) -- place for the name
		s:text(tail * CF(0, 3.2, 0.37), 4.6, 0.8, s:check("label", "BUGNOTTI", "BUGNOTI"), { color = c(196, 202, 212), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		for _, z in { -1, 1 } do s:mesh("charon.redglass", bar("glass", 2.5, 0.72, 0.3, 0.14), c(120, 14, 22), "Gloss", { at = tail * CF(z * 4.2, 4.24, 0.22) }) end
		s:mesh("charon.lightframe", bar("frame", 11, 0.42, 0.34, 0.2), c(206, 212, 220), "Gloss", { at = tail * CF(0, 4.24, 0.3) })
		local red = s:limb("RedLine", CF(), "glow 0.5 4 up")
		red:mesh("charon.redline", bar("line", 10.7, 0.2, 0.2, 0.09), c(255, 30, 38), "Neon", { at = tail * CF(0, 4.24, 0.42) })
		-- exhaust with a silver frame, fins below
		s:mesh("charon.bumper", function() return G.extrude({ { -5.98, 2.5 }, { -5.94, 1.75 }, { -5.5, 1.15 }, { -4.4, 0.85 }, { 4.4, 0.85 }, { 5.5, 1.15 }, { 5.94, 1.75 }, { 5.98, 2.5 } }, 2, { bevel = 0.08 }) end, BLACK, "Smooth", { at = CF(12.85, 0, 0) * ry(90) })
		local function hexa(w, h, k) return { { -w, 0 }, { -w + k, h }, { w - k, h }, { w, 0 }, { w - k, -h }, { -w + k, -h } } end
		s:mesh("charon.exhaust", function() return G.extrude(hexa(2.15, 0.56, 0.6), 0.5, { bevel = 0.07 }) end, CHROME, "Chrome", { at = CF(13.86, 1.46, 0) * ry(90) })
		for _, z in { -0.98, 0.98 } do s:mesh("charon.pipe", function() return G.extrude(hexa(0.8, 0.36, 0.28), 0.12) end, c(12, 12, 15), "Smooth", { at = CF(14.08, 1.46, z) * ry(90) }) end
		for _, z in { -1, 1 } do for _, q in { 2.75, 3.65, 4.55 } do s:part(CF(13.55, 0.98, z * q) * rx(z * -10), 1.0, 0.8, 0.11, c(58, 61, 70), "Smooth") end end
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
		end, NAVY, "Paint")
		for _, z in { -2.7, 2.7 } do wing:cyl(0.1, -1.25, z, 0.4, 1.3, CHROME, "Chrome") end

		-- wheels: thin tire, five double arms with depth, light blue brakes. The front wheels steer a little
		local function wheel(name, x, z, r, w, idle)
			local k = s:limb(name, CF(x, r, z) * (z < 0 and ry(180) or CF()), idle)
			local fit = { at = CF(0, 0, -w / 2) * rx(90), size = V(r, w, r) }
			k:mesh("charon.tire", function() return G.lathe({ { 0.78, 0.08 }, { 0.84, 0 }, { 0.93, 0.01 }, { 0.98, 0.08 }, { 1, 0.22 }, { 1, 0.78 }, { 0.98, 0.92 }, { 0.93, 0.99 }, { 0.84, 1 }, { 0.78, 0.92 } }, { n = 44, closed = true }) end, RUBBER, "Smooth", fit)
			k:cylZ(0, 0, -w * 0.2, r * 1.6, w * 0.5, c(24, 25, 30), "Smooth")
			k:cylZ(0, 0, w * 0.08, r * 1.14, 0.12, c(66, 69, 78), "Smooth")
			k:box(-r * 0.44, -r * 0.08, w * 0.2, r * 0.26, r * 0.62, 0.22, SKY, "Smooth")
			k:mesh("charon.felly", function() return G.move(G.lathe({ { 0.72, 0 }, { 0.79, 0 }, { 0.79, 0.14 }, { 0.75, 0.14 }, { 0.72, 0.04 } }, { n = 44, closed = true }), rx(90)) end, CHROME, "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.4) })
			k:mesh("charon.arms", function()
				local function arm(a) return G.loft({
					{ V(-0.05, 0.08, -0.02), V(0.05, 0.08, -0.02), V(0.04, 0.08, 0.03), V(-0.04, 0.08, 0.03) },
					{ V(-0.045 + a * 0.35, 0.34, 0.02), V(0.045 + a * 0.35, 0.34, 0.02), V(0.03 + a * 0.35, 0.34, 0.09), V(-0.03 + a * 0.35, 0.34, 0.09) },
					{ V(-0.05 + a, 0.75, 0.08), V(0.05 + a, 0.75, 0.08), V(0.035 + a, 0.75, 0.15), V(-0.035 + a, 0.75, 0.15) } }) end
				return G.join(G.spin(G.join(arm(0.17), arm(-0.17)), 5, "z"), G.move(G.extrude(G.circle(0.15, 20), 0.1), CF(0, 0, 0)))
			end, SILVER, "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.34) })
			k:cylZ(0, 0, w * 0.4, r * 0.16, 0.12, BLACK, "Smooth")
		end
		wheel("FrontLeft", FX, 5.16, FR, 1.7, "turn y 10 7")
		wheel("FrontRight", FX, -5.16, FR, 1.7, "turn y 10 7")
		wheel("RearLeft", RX, 5.1, RR, 2.1)
		wheel("RearRight", RX, -5.1, RR, 2.1)
	end)
end
