--[[ REAL OR FAKE - the cars, second half: the rarest ones. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	A car lies along X: nose at -X, tail at +X, the viewer (+Z) sees its left side. About 28 units long, wheels stand on y = 0. ]]
return function(Items)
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
	local function wells(list) -- dark discs behind the wheels, so nobody can look through the car. list = { { x, y, radius, inner side of the tire }, ... }
		local t = {}
		for i, q in list do t[i] = G.move(G.extrude(G.arc(0, 0, q[3], -35, 215, 20), 1), CF(q[1], q[2], q[4] - 0.6)) end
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
	local function outline(S, cf, fn, r, n) -- round line on the body
		local f, pts = onto(S, cf), {}
		for i = 1, n do local u, v = fn(2 * math.pi * i / n); pts[i] = f(u, v) end
		return G.tube(pts, r, { n = 6, closed = true })
	end
	local function oval(w, h, n) local t = {}; for i = 1, n do local a = 2 * math.pi * i / n; t[i] = { cos(a) * w, sin(a) * h } end; return t end
	local TIRE = { { 0.8, 0.08 }, { 0.86, 0 }, { 0.94, 0.01 }, { 0.98, 0.08 }, { 1, 0.22 }, { 1, 0.78 }, { 0.98, 0.92 }, { 0.94, 0.99 }, { 0.86, 1 }, { 0.8, 0.92 } }

	------------------------------------------------------------------------------------------------
	-- BUGNOTTI NOIR: long black one-off. One red light band over the whole back, six pipes, glowing letters, thin silver spine, swirled wheels.
	-- Measured on six photos: front axle 21 % of the length, rear axle 80 %, windshield 29 to 47 %, highest roof 58 %, side window ends at 64 %
	Items.add("bugnottinoir", { name = "Bugnotti Noir", family = "Cars", level = "Legendary", yaw = -38 }, function(s)
		local PAINT, LINE, STEEL, GLASS = c(24, 25, 33), c(58, 58, 66), c(122, 126, 134), c(25, 29, 39)
		local FX, RX, FR, RR, TAIL = -8.1, 8.4, 1.98, 2.06, 13.6
		local arches = { { FX, FR, FR + 0.25 }, { RX, RR, RR + 0.26 } }
		local body = shell({
			from = -14, to = TAIL, low = { { -14, 0.95 }, { -11, 1 }, { -9, 0.9 }, { 10.5, 0.9 }, { TAIL, 1 } },
			round = { { -14, 0.5 }, { -12.6, 0.9 }, { -11, 1.25 }, { -8, 1.4 }, { -4, 1.1 }, { 1, 1 }, { 4.5, 1.5 }, { 8, 1.9 }, { 11, 1.6 }, { TAIL, 1.1 } },
			mid = { { -14, 2.75 }, { -13.2, 3.12 }, { -12, 3.56 }, { -10, 4.1 }, { -8, 4.5 }, { -6, 4.82 }, { -4.5, 4.95 }, { 0, 5 }, { 8.5, 5.4 }, { TAIL, 5.05 } },
			edge = { { -14, 2.5 }, { -13.4, 2.86 }, { -12.6, 3.34 }, { -11.4, 4.0 }, { -10, 4.55 }, { -8.2, 4.88 }, { -6.5, 4.86 }, { -4.5, 4.78 }, { -2, 4.85 }, { 1, 5 }, { 3.5, 5.28 }, { 6, 5.6 }, { 8.3, 5.76 }, { 10.5, 5.6 }, { 12.4, 5.25 }, { TAIL, 4.95 } },
			wide = { { -14, 2.2 }, { -13.75, 3.1 }, { -13.2, 4.1 }, { -12.5, 4.9 }, { -11.6, 5.4 }, { -10.4, 5.7 }, { -8.2, 5.82 }, { -6, 5.72 }, { -4, 5.5 }, { -1, 5.35 }, { 2, 5.4 }, { 5, 5.65 }, { 8.3, 5.92 }, { 10.5, 5.88 }, { 12.3, 5.74 }, { TAIL, 5.5 } },
			foot = { { -14, 2.3 }, { -13.2, 4 }, { -12.2, 4.9 }, { -11, 5.35 }, { -9.8, 5.6 }, { -5.5, 5.4 }, { -3.5, 5 }, { 2, 4.95 }, { 5, 5.3 }, { 6.6, 5.65 }, { 10.8, 5.75 }, { 12.3, 5.6 }, { TAIL, 5.35 } },
			arches = arches,
		})
		local cabin = shell({
			from = -6.2, to = 13.2, low = 4.1, bulge = 1.25, round = { { -6.2, 0.4 }, { -3, 0.6 }, { 0, 0.75 }, { 4, 0.9 }, { 8, 1.1 }, { 13.2, 0.8 } },
			mid = { { -6.2, 4.85 }, { -5, 5.3 }, { -3.5, 5.85 }, { -2, 6.3 }, { -0.6, 6.58 }, { 0.8, 6.74 }, { 2.4, 6.78 }, { 4.5, 6.66 }, { 6.8, 6.38 }, { 9, 6.02 }, { 11, 5.62 }, { 13.2, 5.15 } },
			edge = { { -6.2, 4.75 }, { -5, 5 }, { -3.8, 5.3 }, { -2.4, 5.78 }, { -1, 6.12 }, { 0.6, 6.34 }, { 2.4, 6.38 }, { 4.5, 6.22 }, { 6.8, 5.95 }, { 9, 5.66 }, { 11, 5.36 }, { 13.2, 5 } },
			wide = { { -6.2, 2.9 }, { -5, 3.75 }, { -3.8, 4.1 }, { -2, 3.75 }, { 0.6, 3.4 }, { 3, 3.3 }, { 6, 3.3 }, { 9, 3.1 }, { 11, 2.8 }, { 13.2, 2.4 } },
			foot = { { -6.2, 3.2 }, { -5, 4.2 }, { -3.8, 4.65 }, { -1, 4.75 }, { 2, 4.75 }, { 5, 4.8 }, { 8, 4.6 }, { 10, 4.2 }, { 13.2, 3.4 } },
		})
		s:mesh("noir.body", function() return body.mesh(-14, TAIL) end, PAINT, "Paint")
		s:mesh("noir.cabin", function() return cabin.mesh(-6.2, 13.2) end, PAINT, "Paint")
		s:box(0.3, 0.5, 0, 24.2, 2.3, 7.2, BLACK, "Smooth") -- floor
		s:mesh("noir.wells", function() return wells({ { FX, FR, FR + 0.23, 3.99 }, { RX, RR, RR + 0.24, 3.74 } }) end, BLACK, "Smooth")

		-- one dark visor from door to door
		s:mesh("noir.windshield", function() return one(cabin, function(p, t) local x = lerp(-6.1, -1, p); return cabin.top(x, lerp(-1, 1, t) * (cabin.line.wide(x) - 0.18)) end, { nu = 9, nv = 12, out = 0.05 }) end, GLASS, "Gloss")
		local function windowTop(x) local top = cabin.line.edge(x) - 0.26; if x > 2 then top = min(top, 6.1 - (x - 2) * 0.26 - (x - 2) ^ 2 * 0.1) end; return max(top, 5.1) end
		s:mesh("noir.windows", function() return pair(cabin, function(p, t) local x = lerp(-4.2, 3.95, p); return cabin.side(x, lerp(5, windowTop(x), t)) end, { nu = 13, nv = 4, out = 0.05 }) end, GLASS, "Gloss")
		-- the line over the window that curls round its end and runs down as the edge of the door
		s:mesh("noir.curl", function()
			local pts = {}
			for _, q in { { -4.9, 4.98 }, { -4.1, 5.32 }, { -3, 5.66 }, { -1.8, 5.98 }, { -0.4, 6.2 }, { 1.2, 6.26 }, { 2.6, 6.08 }, { 3.7, 5.68 }, { 4.35, 5.2 }, { 4.3, 4.78 }, { 3.75, 4.42 }, { 3, 4.1 }, { 2.3, 3.5 }, { 1.7, 2.5 }, { 1.2, 1.45 } } do table.insert(pts, V(q[1], q[2], 0)) end
			pts = smooth(pts, 3)
			for i, p in pts do pts[i] = V(p.X, p.Y, onCar(body, cabin, p.X, p.Y) + 0.01) end
			return G.both(G.tube(pts, 0.075, { n = 6 }))
		end, LINE, "Chrome")
		s:mesh("noir.gaps", function()
			local function line(x0, y0, x1, y1, w) return body.panel(function(p, t) return body.side(lerp(x0, x1, p) + (t - 0.5) * w, lerp(y0, y1, p)) end, { nu = 7, nv = 1, out = 0.035 }) end
			return G.both(line(-4.35, 4.7, -3.95, 1.4, 0.09))
		end, LINE, "Smooth")

		-- silver spine: hood, glass, roof, tail
		s:mesh("noir.spine", function()
			local a = body.panel(function(p, t) return body.top(lerp(-12.7, -6, p), lerp(-0.09, 0.09, t)) end, { nu = 9, nv = 1, out = 0.1 })
			local b = cabin.panel(function(p, t) return cabin.top(lerp(-6.05, 11.3, p), lerp(-0.09, 0.09, t)) end, { nu = 22, nv = 1, out = 0.12 })
			return G.join(a, b)
		end, c(196, 200, 208), "Chrome")
		-- hood: two bright creases from the grille to the glass, nets in front of the glass
		s:mesh("noir.crease", function() return pair(body, function(p, t) local x = lerp(-13.3, -5.4, p); return body.top(x, lerp(1.45, 4.0, p ^ 0.85) + t * 0.1) end, { nu = 14, nv = 1, out = 0.05 }) end, LINE, "Chrome")
		s:mesh("noir.hoodnet", function() return pair(body, function(p, t) local x = lerp(-8.6, -6.3, p); return body.top(x, lerp(0.5, lerp(1.6, 2.5, p), t)) end, { nu = 5, nv = 3, out = 0.05 }) end, c(46, 48, 60), "Stud", { bump = 0.35 })
		s:mesh("noir.enginenet", function() return pair(cabin, function(p, t) local x = lerp(4, 10.8, p); return cabin.top(x, lerp(0.42, lerp(2.05, 1.45, p), t)) end, { nu = 9, nv = 3, out = 0.05 }) end, c(46, 48, 60), "Stud", { bump = 0.35 })

		-- nose: tall grille with round top, net and our owl, wide openings, long splitter
		local function arch(k)
			local t = {}
			for _, q in G.arc(0, 0.15, 1.55 + k, 0, 180, 18) do table.insert(t, { q[1], 0.15 + (q[2] - 0.15) * 0.6 }) end
			for _, q in { { -1.48 - k, -0.5 }, { -1.3 - k, -1.2 - k * 0.4 }, { 1.3 + k, -1.2 - k * 0.4 }, { 1.48 + k, -0.5 } } do table.insert(t, q) end
			return t
		end
		local nose = CF(-13.98, 1.74, 0) * ry(-90) * rx(-13)
		s:mesh("noir.arch", function() return G.frame(arch(0.13), arch(0), 0.5, { bevel = 0.05 }) end, LINE, "Chrome", { at = nose })
		s:mesh("noir.grille", function() return G.extrude(arch(0.04), 0.4) end, BLACK, "Smooth", { at = nose * CF(0, 0, -0.08) })
		s:mesh("noir.net", function()
			local list = {}
			for _, d in { 1, -1 } do for i = -9, 9 do
				local a, b
				for k = 0, 60 do
					local y = lerp(-1.15, 1.08, k / 60)
					local x = i * 0.42 + d * y * 1.7
					local half = y > 0.15 and sqrt(max(0, 1.55 ^ 2 - ((y - 0.15) / 0.6) ^ 2)) or lerp(1.3, 1.52, clamp((y + 1.2) / 1.35, 0, 1))
					if abs(x) < half - 0.03 then a = a or V(x, y, 0); b = V(x, y, 0) end
				end
				if a and b and (b - a).Magnitude > 0.25 then table.insert(list, G.move(G.cube((b - a).Magnitude, 0.06, 0.08), CFrame.new((a + b) / 2) * CFrame.Angles(0, 0, math.atan2(b.Y - a.Y, b.X - a.X)))) end
			end end
			return G.join(table.unpack(list))
		end, c(70, 73, 86), "Smooth", { at = nose * CF(0, 0, 0.14) })
		s:part(nose * CF(0, -0.62, 0.2), 0.09, 1.1, 0.1, STEEL, "Chrome")
		local function owl() -- our own sign: a small owl face
			local head = G.extrude({ { -0.5, 0.46 }, { -0.26, 0.3 }, { 0.26, 0.3 }, { 0.5, 0.46 }, { 0.52, -0.06 }, { 0.3, -0.42 }, { 0, -0.54 }, { -0.3, -0.42 }, { -0.52, -0.06 } }, 0.1, { bevel = 0.02 })
			return head
		end
		local function owlEyes()
			local eye = G.join(G.move(G.lathe({ { 0.1, 0 }, { 0.2, 0 }, { 0.2, 0.06 }, { 0.1, 0.06 } }, { n = 16, closed = true }), rx(90)), G.extrude(G.circle(0.055, 10), 0.1))
			return G.join(G.move(eye, CF(-0.23, 0.04, 0)), G.move(eye, CF(0.23, 0.04, 0)), G.extrude({ { -0.08, -0.12 }, { 0.08, -0.12 }, { 0, -0.32 } }, 0.1))
		end
		s:mesh("noir.owl", owl, c(196, 200, 208), "Chrome", { at = nose * CF(0, 0.42, 0.26) })
		s:mesh("noir.owleyes", owlEyes, c(24, 26, 34), "Smooth", { at = nose * CF(0, 0.42, 0.31) })
		local onBow = bowLine(body, -13.88, -10.6)
		local function low(p, t) return body.side(onBow(lerp(0.13, 0.9, p)), t) end
		s:mesh("noir.intakes", function() return pair(body, function(p, t) return low(p, lerp(lerp(1.15, 1.55, p), lerp(2.12, 2.5, p), t)) end, { nu = 8, nv = 2, out = 0.04 }) end, BLACK, "Smooth")
		s:mesh("noir.intakenet", function()
			local list = {}
			for _, d in { 0, 1 } do for i = 0, 7 do
				table.insert(list, body.panel(function(p, t) local q = (i + (d == 0 and p or 1 - p)) / 8; return low(clamp(q + (t - 0.5) * 0.016, 0, 1), lerp(lerp(1.15, 1.55, q), lerp(2.12, 2.5, q), p)) end, { nu = 2, nv = 1, out = 0.09, deep = 0.02 }))
			end end
			return G.both(G.join(table.unpack(list)))
		end, c(70, 73, 86), "Smooth")
		s:mesh("noir.brow", function() return pair(body, function(p, t) return low(p, lerp(lerp(2.16, 2.54, p), lerp(2.3, 2.66, p), t)) end, { nu = 8, nv = 1, out = 0.14 }) end, LINE, "Chrome")
		s:mesh("noir.splitter", function() return G.extrude(nosePlate(body, -14, -9.9, 0.55), 0.22, { up = true, bevel = 0.05 }) end, c(34, 35, 43), "Gloss", { at = CF(0, 0.4, 0) })
		s:mesh("noir.chin", function() return G.extrude(nosePlate(body, -14, -9.9, 0.12), 0.5, { up = true, bevel = 0.05 }) end, BLACK, "Smooth", { at = CF(0, 0.6, 0) })

		-- headlights climb up the fender: dark glass with three rows of light that come on one after another
		local function lamp(p, t) local x = lerp(-12.75, -8.7, p); local w = body.line.wide(x); local a, b = w - lerp(1.28, 0.62, p ^ 1.3), w - lerp(0.06, 0.4, p ^ 1.4); return body.top(x, lerp(a, b, t)) end
		s:mesh("noir.lamps", function() return pair(body, lamp, { nu = 9, nv = 5, out = 0.05 }) end, c(16, 18, 26), "Gloss")
		for row = 1, 3 do
			local light = s:limb("Lamps" .. row, nil, "glow 0.4 4 up " .. (3 - row) * 0.09)
			light:mesh("noir.leds" .. row, function()
				local list = {}
				for i = 1, 7 do
					local a, b = lerp(0.07, 0.8, (i - 1) / 7), row / 3 - 0.2
					table.insert(list, G.skin(function(p, t) return lamp(a + p * 0.07 + (0.5 - t) * 0.02, b + (t - 0.5) * 0.13) end, { nu = 1, nv = 1, out = 0.1, mid = body.mid }))
				end
				return G.both(G.join(table.unpack(list)))
			end, c(176, 192, 224), "Neon")
		end

		-- sides: dark scoop behind the front wheel, long hollow above the sill, blade below, silver mirrors, round caps with the owl
		s:mesh("noir.scoop", function() return pair(body, function(p, t) local y = lerp(1.1, 4.1, t); local x0 = FX + sqrt(max(0, (FR + 0.36) ^ 2 - (y - FR) ^ 2)); return body.side(lerp(x0, max(x0 + 0.05, lerp(-4.7, -5.6, t ^ 1.5)), p), y) end, { nu = 3, nv = 8, out = 0.05 }) end, BLACK, "Smooth")
		s:mesh("noir.hollow", function() return pair(body, function(p, t) local x = lerp(-3.7, 5.6, p); local h = sin(math.pi * clamp(p, 0.001, 0.999)) ^ 0.7 * 0.42; return body.side(x, lerp(1.66 - h * 0.4, 1.66 + h, t)) end, { nu = 14, nv = 2, out = 0.05 }) end, c(44, 47, 60), "Gloss")
		s:mesh("noir.skirt", function() return pair(body, function(p, t) return body.side(lerp(-5.8, 6.05, p), lerp(0.5, 1.16, t)) end, { nu = 9, nv = 2, out = 0.24 }) end, BLACK, "Smooth")
		s:mesh("noir.sill", function() return pair(body, function(p, t) return body.side(lerp(-5.6, 5.9, p), lerp(1.1, 1.2, t)) end, { nu = 9, nv = 1, out = 0.3 }) end, LINE, "Chrome")
		s:mesh("noir.lips", function() return lips(body, arches, 0.09) end, BLACK, "Smooth")
		for _, z in { -1, 1 } do
			s:mesh("noir.mirror", function() return G.super(2, 2, { n = 10 }) end, PAINT, "Smooth", { at = CF(-3.35, 5.32, z * 5.95) * ry(z * -10), size = V(1.05, 0.6, 1.36) })
			s:mesh("noir.mirror", function() return G.super(2, 2, { n = 10 }) end, c(176, 180, 188), "Chrome", { at = CF(-3.22, 5.17, z * 5.95) * ry(z * -10), size = V(1, 0.42, 1.39) })
			s:beam(V(-3.2, 4.8, z * 5), V(-3.2, 5.1, z * 5.65), 0.32, 0.16, c(196, 200, 208), "Chrome")
		end
		local cap = onSide(cabin, 5.3, 5.42)
		s:mesh("noir.caps", function() return G.both(G.move(G.lathe({ { 0.42, -0.1 }, { 0.5, -0.1 }, { 0.5, 0.1 }, { 0.42, 0.1 } }, { n = 24, closed = true }), cap * rx(90))) end, c(196, 200, 208), "Chrome")
		s:mesh("noir.capdisc", function() return G.both(G.move(G.extrude(G.circle(0.43, 20), 0.16), cap)) end, c(14, 15, 20), "Smooth")
		s:mesh("noir.capowls", function() return G.both(G.move(G.scale(owl(), 0.5, 0.5, 1), cap * CF(0, 0, 0.07))) end, STEEL, "Chrome")

		-- back: black panel with a honeycomb net, one red band over the whole width, glowing letters
		local tail = CF(TAIL, 0, 0) * ry(90)
		local function rim(inset)
			local t = {}
			local w, e, b, r = body.line.wide(TAIL), body.line.edge(TAIL), body.line.low(TAIL), body.line.round(TAIL)
			w -= inset; e -= inset; b += inset * 0.6
			for _, q in G.arc(w - r, e - r, r, 0, 90, 8) do table.insert(t, q) end
			for i = #t, 1, -1 do table.insert(t, { -t[i][1], t[i][2] }) end
			for _, q in { { -w + 0.1, b }, { w - 0.1, b } } do table.insert(t, q) end
			return t
		end
		s:mesh("noir.rim", function() return G.frame(rim(0), rim(0.14), 0.4, { bevel = 0.05 }) end, PAINT, "Smooth", { at = tail * CF(0, 0, 0.18) })
		s:mesh("noir.tail", function() return G.extrude(rim(0.1), 0.2) end, c(13, 14, 19), "Smooth", { at = tail * CF(0, 0, 0.06) })
		local BAND = {}
		do
			local half = { { 0, 4.56 }, { 1.4, 4.58 }, { 2.7, 4.64 }, { 3.7, 4.66 }, { 4.42, 4.55 }, { 4.92, 4.24 }, { 5.16, 3.78 }, { 5.22, 3.3 } }
			local pts = {}
			for _, q in half do table.insert(pts, V(q[1], q[2], 0)) end
			BAND = smooth(pts, 4) -- right half, from the middle to the end
		end
		local function bandY(x) x = abs(x); for i = 2, #BAND do if BAND[i].X >= x then local a, b = BAND[i - 1], BAND[i]; return lerp(a.Y, b.Y, (x - a.X) / max(b.X - a.X, 1e-4)) end end return 3.3 end
		local function frameY(x) x = abs(x); return x < 2.6 and 3.42 or lerp(3.42, 1.9, (x - 2.6) / 2.65) end
		local function innerY(x) x = abs(x); return x < 2.95 and 2.25 or lerp(2.25, 1.35, x - 2.95) end
		local function comb(red) -- little six-sided plates, the ones next to the band shine red
			local list, r = {}, 0.27
			local tile = G.extrude(G.poly(6, r - 0.035, 90), 0.1)
			for row = 0, 8 do for i = -13, 13 do
				local x, y = (i + (row % 2) * 0.5) * r * 1.732, 1.55 + row * r * 1.5
				local above, below = y < bandY(x) - 0.36 and y > frameY(x) + 0.34, y < frameY(x) - 0.36 and y > innerY(x) + 0.34
				local words, plate = abs(x) < 2.75 and y > 3.75, abs(x) < 2.05 and y < 3.4
				if abs(x) < 5.08 and (above and not words or below and not plate) and (bandY(x) - y < 0.95) == red then table.insert(list, G.move(tile, CF(x, y, 0))) end
			end end
			return G.join(table.unpack(list))
		end
		s:mesh("noir.comb", function() return comb(false) end, c(48, 50, 62), "Smooth", { at = tail * CF(0, 0, 0.18) })
		s:mesh("noir.combred", function() return comb(true) end, c(104, 16, 26), "Gloss", { at = tail * CF(0, 0, 0.18) })
		local whole = s:check("seams", true, false) -- a fake has a dark gap in the middle of the band
		local function bandPart(k0, k1, w, d) -- piece of the band from k0 to k1 (0 = middle, 1 = end), on both sides
			local n, pts = #BAND, {}
			for i = 0, 10 do local q = 1 + lerp(k0, k1, i / 10) * (n - 1); local a = math.floor(min(q, n - 1)); local p = BAND[a]:Lerp(BAND[a + 1], q - a); pts[i + 1] = { p.X, p.Y } end
			local m = ribbon(pts, w, d)
			return G.join(m, G.scale(m, -1, 1, 1))
		end
		s:mesh(whole and "noir.bandglass" or "noir.bandglass.fake", function() return bandPart(whole and 0 or 0.085, 1, 0.46, 0.16) end, c(120, 12, 22), "Gloss", { at = tail * CF(0, 0, 0.2) })
		for i = 1, 5 do -- the light runs from the middle to both ends
			local light = s:limb("Band" .. i, nil, "glow 0.5 5 sine " .. (0.95 - i * 0.07))
			light:mesh(i == 1 and not whole and "noir.band1.fake" or "noir.band" .. i, function() return bandPart(i == 1 and not whole and 0.1 or (i - 1) / 5, i / 5, 0.19, 0.14) end, c(255, 44, 54), "Neon", { at = tail * CF(0, 0, 0.32) })
		end
		s:text(tail * CF(0, 4.02, 0.24), 4.9, 0.62, s:check("label", "B U G N O T T I", "B U G N O T I"), { color = c(232, 238, 255), stroke = false, pad = 0, lit = false, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		-- two frames like a wide roof, plate, six pipes, fins
		local OUTER, INNER = { { -5.22, 0.6 }, { -5.22, 1.9 }, { -2.6, 3.42 }, { 2.6, 3.42 }, { 5.22, 1.9 }, { 5.22, 0.6 } }, { { -3.95, 0.4 }, { -3.95, 1.35 }, { -2.95, 2.25 }, { 2.95, 2.25 }, { 3.95, 1.35 }, { 3.95, 0.4 } }
		s:mesh("noir.frame", function() return ribbon(OUTER, 0.3, 0.5, { bevel = 0.05 }) end, PAINT, "Smooth", { at = tail * CF(0, 0, 0.3) })
		s:mesh("noir.frameline", function() return ribbon(OUTER, 0.09, 0.1) end, c(104, 107, 116), "Chrome", { at = tail * CF(0, 0, 0.57) })
		s:mesh("noir.diffuser", function() return ribbon(INNER, 0.26, 1.1, { bevel = 0.05 }) end, PAINT, "Smooth", { at = tail * CF(0, 0, 0.55) })
		s:mesh("noir.diffuserline", function() return ribbon(INNER, 0.09, 0.1) end, c(104, 107, 116), "Chrome", { at = tail * CF(0, 0, 1.12) })
		s:part(tail * CF(0, 2.86, 0.22), 3.7, 0.78, 0.26, c(110, 115, 128), "Chrome")
		s:part(tail * CF(0, 2.86, 0.27), 3.5, 0.6, 0.26, c(20, 21, 28), "Gloss")
		s:text(tail * CF(0, 2.86, 0.42), 3, 0.5, "NOIR", { color = c(206, 210, 218), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold) })
		s:part(tail * CF(0, 1.35, 0.1), 7.7, 1.7, 0.4, c(13, 14, 19), "Smooth")
		local pipes = s:check("count", 6, 5)
		s:mesh(pipes == 6 and "noir.pipes" or "noir.pipes.fake", function()
			local list, tube = {}, G.move(G.lathe({ { 0.3, 0 }, { 0.4, 0 }, { 0.42, 0.06 }, { 0.42, 0.85 }, { 0.38, 0.9 }, { 0.31, 0.9 }, { 0.3, 0.8 } }, { n = 18, closed = true }), rx(90))
			for i = 1, pipes do list[i] = G.move(tube, CF((i - (pipes + 1) / 2) * 1.03, 1.52, 0)) end
			return G.join(table.unpack(list))
		end, c(82, 84, 92), "Chrome", { at = tail * CF(0, 0, 0.2) })
		for _, x in { -1, 1 } do s:part(tail * CF(x * (pipes == 6 and 2.06 or 1.55), 1.12, 0.55), 0.1, 1.75, 1.1, c(48, 50, 58), "Chrome") end
		-- the edge of the tail rises, dark red light under it
		local function top(x, z) return max(cabin.top(x, z).Y, body.top(x, z).Y) end
		s:mesh("noir.underflap", function() return G.skin(function(p, t) local x, z = lerp(12.1, 13.5, p), lerp(-2.7, 2.7, t); return V(x, top(x, z), z) end, { nu = 2, nv = 6, out = 0.05, mid = V(8, 2, 0) }) end, c(96, 12, 20), "Gloss")
		local flap = s:limb("Flap", CF(12, 5.3, 0), "slide y 0.32 9 hold")
		flap:mesh("noir.flap", function()
			local rows = {}
			for i = 0, 12 do
				local z = lerp(-3, 3, i / 12)
				local function p(x, h) return V(x - 12, top(min(x, 13.4), z) + h - 5.3, z) end
				rows[i + 1] = { p(11.5, 0.05), p(12.6, 0.16), p(13.8, 0.3), p(13.8, 0.02), p(12.6, 0.0), p(11.5, -0.02) }
			end
			return G.loft(rows)
		end, PAINT, "Paint")

		-- wheels: big silver rims, five swirled double spokes, blue brakes. The front wheels steer a little
		local BRAKE = s:check("color", c(20, 110, 190), c(196, 24, 30))
		local function wheel(name, x, z, r, w, idle)
			local k = s:limb(name, CF(x, r, z) * (z < 0 and ry(180) or CF()), idle)
			k:mesh("noir.tire", function() return G.lathe(TIRE, { n = 36, closed = true }) end, RUBBER, "Smooth", { at = CF(0, 0, -w / 2) * rx(90), size = V(r, w, r) })
			k:cylZ(0, 0, -w * 0.2, r * 1.64, w * 0.5, c(20, 21, 26), "Smooth")
			k:cylZ(0, 0, w * 0.08, r * 1.12, 0.12, c(66, 69, 78), "Smooth")
			k:box(r * 0.42, -r * 0.3, w * 0.2, r * 0.26, r * 0.62, 0.24, BRAKE, "Smooth")
			k:mesh("noir.felly", function() return G.move(G.lathe({ { 0.74, 0 }, { 0.81, 0 }, { 0.81, 0.14 }, { 0.77, 0.14 }, { 0.74, 0.04 } }, { n = 36, closed = true }), rx(90)) end, STEEL, "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.4) })
			k:mesh("noir.arms", function()
				local function blade(r0, a0, r1, a1, w0, w1) -- curved spoke from radius r0 / angle a0 to r1 / a1
					local pts, wd = {}, {}
					for i = 0, 4 do local q = i / 4; local a, rr = rad(90 - lerp(a0, a1, q ^ 1.25)), lerp(r0, r1, q); pts[i + 1] = { cos(a) * rr, sin(a) * rr }; wd[i + 1] = lerp(w0, w1, q) end
					return ribbon(pts, wd, 0.12, { bevel = 0.02 })
				end
				local arm = G.join(blade(0.12, -6, 0.77, 26, 0.13, 0.15), G.move(blade(0.36, 6, 0.77, 60, 0.09, 0.16), CF(0, 0, 0.01)))
				return G.join(G.spin(arm, 5, "z"), G.extrude(G.circle(0.17, 20), 0.14))
			end, STEEL, "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.4) })
			k:cylZ(0, 0, w * 0.46, r * 0.2, 0.14, c(24, 26, 34), "Smooth")
		end
		wheel("FrontLeft", FX, 4.82, FR, 1.65, "turn y 9 7")
		wheel("FrontRight", FX, -4.82, FR, 1.65, "turn y 9 7")
		wheel("RearLeft", RX, 4.74, RR, 2)
		wheel("RearRight", RX, -4.74, RR, 2)
	end)

	------------------------------------------------------------------------------------------------
	-- VELOCARI 250: red race car of 1962. Long low nose with three half-moon openings, lamps under drop-shaped covers, slanted side slots, duck tail, wire wheels.
	-- Measured on six photos, one exactly from the side and one from above: front axle 21.5 % of the length, rear axle 77 %, windshield 41 to 52 %, highest roof 60 %
	Items.add("velocari250", { name = "Velocari 250", family = "Cars", level = "Legendary", yaw = 34 }, function(s)
		local RED, SHADE, SILVER, GLASS, WHITE = c(176, 20, 26), c(104, 10, 14), c(118, 122, 130), c(40, 48, 62), c(236, 232, 222)
		local FX, RX, R = -7.95, 7.6, 2.2
		local arches = { { FX, R, R + 0.28 }, { RX, R, R + 0.3 } }
		local body = shell({
			from = -14, to = 14, low = { { -14, 1.95 }, { -13.5, 1.6 }, { -12.4, 1.3 }, { -10.6, 1.15 }, { -5, 1.2 }, { 10, 1.2 }, { 11.4, 1.35 }, { 12.8, 1.8 }, { 14, 2.15 } },
			round = { { -14, 0.4 }, { -13.5, 0.8 }, { -12.6, 1.25 }, { -11, 1.6 }, { -8, 1.75 }, { -5, 1.5 }, { -1, 1.2 }, { 3, 1.15 }, { 5, 1.4 }, { 7.6, 1.9 }, { 10, 1.9 }, { 12.4, 1.3 }, { 14, 0.5 } },
			mid = { { -14, 2.6 }, { -13.6, 2.95 }, { -13, 3.3 }, { -12, 3.75 }, { -10.4, 4.3 }, { -8.6, 4.75 }, { -7, 5 }, { -5, 5.2 }, { -2.6, 5.4 }, { 0, 5.4 }, { 8, 5.5 }, { 11, 5.35 }, { 12.5, 5.25 }, { 13.3, 5.36 }, { 14, 5.6 } },
			edge = { { -14, 2.5 }, { -13.7, 3.05 }, { -13.2, 3.7 }, { -12.5, 4.25 }, { -11.6, 4.7 }, { -10.4, 5.1 }, { -9, 5.36 }, { -7.8, 5.42 }, { -6.3, 5.35 }, { -4.5, 5.2 }, { -2, 5.1 }, { 0.5, 5.02 }, { 3, 5.05 }, { 4.6, 5.25 }, { 6, 5.55 }, { 7.6, 5.76 }, { 9, 5.7 }, { 10.5, 5.42 }, { 12, 5.08 }, { 13.2, 5.04 }, { 14, 5.22 } },
			wide = { { -14, 1.6 }, { -13.8, 2.6 }, { -13.5, 3.3 }, { -13.2, 3.8 }, { -12.6, 4.45 }, { -11.9, 4.8 }, { -10.6, 5.06 }, { -8.8, 5.14 }, { -6.6, 5.08 }, { -4.4, 4.98 }, { -1.8, 4.85 }, { 0.85, 4.65 }, { 3, 4.55 }, { 4.4, 4.76 }, { 6.1, 5.18 }, { 7.9, 5.28 }, { 9.7, 5.1 }, { 11.4, 4.72 }, { 12.7, 4.35 }, { 14, 4.1 } },
			foot = { { -14, 1.4 }, { -13.4, 2.8 }, { -12.4, 3.8 }, { -10.8, 4.6 }, { -5, 4.6 }, { -3, 4.3 }, { 3, 4.15 }, { 5, 4.5 }, { 9.8, 4.75 }, { 11.4, 4.4 }, { 12.8, 3.95 }, { 14, 3.5 } },
			arches = arches,
		})
		local cabin = shell({
			from = -2.7, to = 13, low = 4.6, bulge = 1.2, round = { { -2.7, 0.4 }, { 0, 0.55 }, { 3, 0.8 }, { 7, 1.05 }, { 10, 1.2 }, { 13, 0.7 } },
			mid = { { -2.7, 5.38 }, { -1.9, 5.78 }, { -1, 6.4 }, { -0.1, 7.02 }, { 0.7, 7.54 }, { 1.5, 7.8 }, { 3, 7.86 }, { 4.3, 7.8 }, { 5.65, 7.64 }, { 7, 7.38 }, { 8.3, 7.04 }, { 9.65, 6.64 }, { 11, 6.14 }, { 12.2, 5.64 }, { 13, 5.3 } },
			edge = { { -2.7, 5.25 }, { -1.8, 5.5 }, { -1, 5.88 }, { -0.1, 6.42 }, { 0.8, 6.94 }, { 1.6, 7.22 }, { 3, 7.3 }, { 4.5, 7.22 }, { 6, 7 }, { 7.5, 6.66 }, { 9, 6.25 }, { 10.5, 5.84 }, { 12, 5.4 }, { 13, 5.1 } },
			wide = { { -2.7, 2.4 }, { -2.2, 3.3 }, { -1.4, 3.92 }, { -0.6, 4.06 }, { 0.8, 3.92 }, { 2, 3.78 }, { 4, 3.64 }, { 6, 3.5 }, { 8, 3.45 }, { 10, 3.3 }, { 12, 2.9 }, { 13, 2.6 } },
			foot = { { -2.7, 2.6 }, { -2, 3.7 }, { -1, 4.35 }, { 1, 4.5 }, { 3, 4.45 }, { 5, 4.5 }, { 8, 4.6 }, { 10, 4.3 }, { 12, 3.6 }, { 13, 3.1 } },
		})
		local LEAN = 0.5 -- the tail is cut off slanted: the lip stands out at the top. Its lower corners get round towards the end
		local function lean(m)
			local r = { v = {}, f = m.f }
			for i, p in m.v do
				local x, y, z = p.X, p.Y, p.Z
				local q = 0.9 * clamp((x - 10.4) / 2.6, 0, 1)
				local cy = body.line.low(x) + q
				if q > 0.05 and y < cy then
					local cz = body.side(x, cy).Z - q
					local a, b = abs(z) - cz, y - cy
					local d = sqrt(a * a + b * b)
					if a > 0 and d > q then y, z = cy + b / d * q, math.sign(z) * (cz + a / d * q) end
				end
				if x > 11 and y < 5.22 then x -= (x - 11) / 3 * (5.22 - y) * LEAN end
				r.v[i] = V(x, y, z)
			end
			return r
		end
		s:mesh("velocari.body", function() return lean(body.mesh(-14, 14)) end, RED, "Paint")
		s:mesh("velocari.cabin", function() return cabin.mesh(-2.7, 13) end, RED, "Paint")
		s:box(-0.6, 0.75, 0, 22.5, 1.9, 6.4, BLACK, "Smooth") -- floor
		s:mesh("velocari.wells", function() return wells({ { FX, R, R + 0.26, 3.37 }, { RX, R, R + 0.28, 3.31 } }) end, BLACK, "Smooth")

		-- glass with chrome frames: windshield that reaches round the corners, side windows, big rear window
		local function shield(p, t) local k = 2 * t - 1; local x = lerp(-2.55 + 1.5 * abs(k) ^ 2.2, 0.72 + 0.4 * k * k, p); return cabin.top(x, k * (cabin.line.wide(x) - 0.2)) end
		s:mesh("velocari.windshield", function() return one(cabin, shield, { nu = 6, nv = 14, out = 0.04 }) end, GLASS, "Gloss")
		s:mesh("velocari.windshieldframe", function() return border(cabin, shield, 0.085) end, SILVER, "Chrome")
		local function window(p, t) local y = lerp(5.12, 6.96, t); return cabin.side(lerp(lerp(0.35, 1.45, t), lerp(4.35, 5.05, t ^ 0.6) - 0.35 * max(0, t - 0.75) * 4 * 0.6, p), y) end
		s:mesh("velocari.windows", function() return pair(cabin, window, { nu = 8, nv = 5, out = 0.04 }) end, GLASS, "Gloss")
		s:mesh("velocari.windowframe", function() return G.both(border(cabin, window, 0.07)) end, SILVER, "Chrome")
		local function rear(p, t) local k = 2 * t - 1; local x = lerp(6.7 + 0.25 * k * k, 10.6 - 0.3 * k * k, p); return cabin.top(x, k * lerp(3.0, 2.6, p)) end
		s:mesh("velocari.rearwindow", function() return one(cabin, rear, { nu = 7, nv = 10, out = 0.04 }) end, GLASS, "Gloss")
		s:mesh("velocari.rearframe", function() return border(cabin, rear, 0.085) end, SILVER, "Chrome")
		for _, z in { -1, 1 } do local a, b = shield(0.05, 0.5 + z * 0.04), shield(0.34, 0.5 + z * 0.33); s:beam(a + V(-0.05, 0.13, 0), b + V(-0.05, 0.13, 0), 0.09, 0.09, c(60, 62, 70), "Smooth") end

		-- hood: bulge over the engine, thin line of the lid, two small vents, white circle with the number
		s:mesh("velocari.bulge", function() return G.skin(function(p, t)
			local x, k = lerp(-9.4, -5.2, p), 2 * t - 1
			local w = 1.15 * sin(math.pi * clamp(p, 0.02, 0.98)) ^ 0.5 * lerp(1.1, 0.75, p)
			return body.top(x, k * w) + V(0, 0.34 * (1 - k * k) * sin(math.pi * clamp(p, 0, 1) ^ 0.8), 0)
		end, { nu = 12, nv = 8, out = 0.02, mid = body.mid }) end, RED, "Smooth")
		s:mesh("velocari.lid", function()
			local pts = {}
			for _, q in { { -3.4, 0 }, { -3.5, 1.6 }, { -3.8, 2.75 }, { -4.6, 2.95 }, { -6.5, 2.85 }, { -8.6, 2.7 }, { -9.5, 2.3 }, { -9.85, 1.2 }, { -9.95, 0 } } do table.insert(pts, V(q[1], 0, q[2])) end
			pts = smooth(pts, 3)
			for i, p in pts do pts[i] = body.top(p.X, p.Z) + V(0, -0.02, 0) end
			return G.both(G.tube(pts, 0.05, { n = 5 }))
		end, SHADE, "Smooth")
		s:mesh("velocari.vents", function() return G.both(spot(body, plane(body.top(-4.35, 1.75), V(0, 1, 0.1), V(1, 0, 0)), 0.62, 0.17, 0.05, 16)) end, c(20, 20, 26), "Smooth")
		local hood = plane(body.top(-10.75, 0), V(-0.3, 1, 0), V(1, 0, 0))
		s:mesh("velocari.hoodspot", function() return spot(body, hood, 1.36, 1.36, 0.09) end, WHITE, "Smooth")
		local number = { color = c(26, 26, 32), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold) }
		s:text(hood * CF(0, 0, 0.2), 2.05, 1.6, "62", number)

		-- nose: flat oval mouth with chrome rim and a silver comet, three half-moons above it, lamps under drop-shaped covers
		local nose = CF(-13.96, 2.28, 0) * ry(-90) * rx(-8)
		local function oval(k) local t = {}; for i = 1, 28 do local a = 2 * math.pi * i / 28; t[i] = { cos(a) * (1.82 + k), sin(a) * (sin(a) > 0 and 0.56 or 0.44) + (sin(a) > 0 and k or -k) * abs(sin(a)) ^ 0.5 } end; return t end
		s:mesh("velocari.mouthrim", function() return G.frame(oval(0.09), oval(0), 0.4, { bevel = 0.04 }) end, SILVER, "Chrome", { at = nose })
		s:mesh("velocari.mouth", function() return G.extrude(oval(0.03), 0.36) end, c(16, 16, 20), "Smooth", { at = nose * CF(0, 0, -0.04) })
		s:mesh("velocari.comet", function()
			local list = { G.move(G.extrude(G.star(5, 0.33, 0.14), 0.1), CF(-0.5, 0, 0)) }
			for i, q in { { 0.15, 0.62 }, { 0, 0.92 }, { -0.15, 0.62 } } do list[i + 1] = G.extrude({ { -0.12, q[1] - 0.04 }, { q[2], q[1] * 1.25 - 0.012 }, { q[2], q[1] * 1.25 + 0.012 }, { -0.12, q[1] + 0.04 } }, 0.06) end
			return G.join(table.unpack(list))
		end, c(206, 210, 218), "Smooth", { at = nose * CF(-0.1, 0.05, 0.2) })
		s:part(CF(-13.42, 1.42, 0) * ry(-90) * rx(-6), 2, 0.6, 0.16, c(28, 28, 34), "Smooth")
		s:text(CF(-13.52, 1.42, 0) * ry(-90) * rx(-6), 1.7, 0.46, s:check("label", "V 250", "V 205"), { color = WHITE, stroke = false, pad = 0, font = number.font })
		local moons = s:check("count", 3, 2)
		local top = plane(body.top(-12.95, 0), V(-0.62, 1, 0), V(1, 0.5, 0))
		local function moon(k, out) -- straight edge on top, round below
			local list = {}
			for i = 1, moons do
				local f = onto(body, top * CF((i - (moons + 1) / 2) * 1.52, 0, 0))
				list[i] = G.skin(function(p, t) local u = 2 * p - 1; return f(u * (0.6 + k), lerp(0.36 + k * 0.5 - (0.8 + k * 1.4) * max(0, 1 - abs(u) ^ 2.4) ^ 0.5, 0.36 + k * 0.5, t)) end, { nu = 14, nv = 2, out = out, mid = body.mid })
			end
			return G.join(table.unpack(list))
		end
		s:mesh(moons == 3 and "velocari.moonrims" or "velocari.moonrims.fake", function() return moon(0.08, 0.03) end, SHADE, "Smooth")
		s:mesh(moons == 3 and "velocari.moons" or "velocari.moons.fake", function() return moon(0, 0.06) end, c(16, 16, 20), "Smooth")
		local lamp = plane(body.top(-12.72, 3.66), V(-0.95, 0.66, 0.56), V(0.5, 1, 0.66)) -- everything lies flat in the fender, as behind clear covers
		local function drop(a) return cos(a) * 0.86 * (1 + 0.16 * sin(a)), sin(a) * (sin(a) > 0 and 0.98 or 1.3) end
		s:mesh("velocari.bowls", function()
			local f = onto(body, lamp)
			return G.both(G.skin(function(p, t) local u, v = drop(2 * math.pi * p); return f(u * t, v * t) end, { nu = 24, nv = 3, out = 0.03, mid = body.mid }))
		end, c(104, 110, 122), "Gloss")
		s:mesh("velocari.lamprims", function() return G.both(outline(body, lamp, drop, 0.07, 28)) end, SILVER, "Chrome")
		local function lens(r, base, rise, n) -- a flat dome that follows the fender
			local f, z = onto(body, lamp), lamp.ZVector
			return G.both(G.skin(function(p, t) local a = 2 * math.pi * p; return f(0.02 + cos(a) * r * t, 0.22 + sin(a) * r * t) + z * (base + rise * (1 - t * t)) end, { nu = n, nv = 3, out = 0.02, mid = body.mid }))
		end
		s:mesh("velocari.lensrims", function() return G.both(outline(body, lamp, function(a) return 0.02 + cos(a) * 0.62, 0.22 + sin(a) * 0.62 end, 0.075, 22)) end, c(58, 62, 72), "Smooth")
		s:mesh("velocari.ribs", function() -- the thin bars in the glass
			local f, z, list = onto(body, lamp), lamp.ZVector, {}
			for i = -1, 1 do local h = 0.5 - abs(i) * 0.12; list[i + 2] = G.tube({ f(0.02 + i * 0.26, 0.22 - h) + z * 0.13, f(0.02 + i * 0.26, 0.22) + z * 0.2, f(0.02 + i * 0.26, 0.22 + h) + z * 0.13 }, 0.025, { n = 4 }) end
			return G.both(G.join(table.unpack(list)))
		end, c(150, 156, 168), "Smooth")
		local glow = s:limb("Lamps", nil, "glow 0.5 5 up")
		glow:mesh("velocari.eyes", function() return lens(0.58, 0.07, 0.1, 20) end, c(196, 194, 180), "Neon")
		-- fog lamps, round holes, small side lights
		local fog = plane(body.front(2.75, 2.15), V(-1, 0.05, 0.42), V(0, 1, 0))
		s:mesh("velocari.fogrims", function() return G.both(G.move(G.extrude(G.roundRect(1.16, 0.64, 0.16, 4), 0.34, { bevel = 0.05 }), fog * CF(0, 0, -0.08))) end, SILVER, "Chrome")
		s:mesh("velocari.fogs", function() return G.both(G.move(G.extrude(G.roundRect(0.96, 0.46, 0.1, 3), 0.1), fog * CF(0, 0, 0.08))) end, c(186, 192, 202), "Gloss")
		s:mesh("velocari.holes", function() return G.both(spot(body, plane(body.front(3.72, 2.2), V(-1, 0, 0.9), V(0, 1, 0)), 0.36, 0.36, 0.04, 18)) end, c(16, 16, 20), "Smooth")
		s:mesh("velocari.markers", function() return G.both(spot(body, plane(body.side(-10.9, 3.95), V(-0.2, 0.1, 1), V(0, 1, 0)), 0.36, 0.16, 0.12, 14)) end, c(226, 120, 28), "Gloss")

		-- sides: three slanted slots, door line, circle with number, round badge with V, scoop behind the rear wheel
		s:mesh("velocari.slots", function()
			local list = {}
			for i = 0, 2 do list[i + 1] = body.panel(function(p, t) local q = sin(math.pi * clamp(t, 0.03, 0.97)) ^ 0.25; return body.side(-3.35 + i * 0.74 + (1 - t) * 0.42 + (p - 0.5) * 0.42 * q, lerp(2.5, 4.3, t)) end, { nu = 2, nv = 8, out = 0.04 }) end
			return G.both(G.join(table.unpack(list)))
		end, c(20, 20, 26), "Smooth")
		local tight = s:check("seams", true, false) -- a fake has a wide gap around the door
		s:mesh(tight and "velocari.door" or "velocari.door.fake", function()
			local pts = {}
			for _, q in { { -0.2, 5.0 }, { -0.42, 4.4 }, { -0.5, 3.4 }, { -0.48, 2.55 }, { -0.2, 2.26 }, { 1, 2.2 }, { 3, 2.2 }, { 4.1, 2.32 }, { 4.6, 2.9 }, { 4.82, 3.8 }, { 4.86, 4.7 }, { 4.8, 5.15 } } do table.insert(pts, V(q[1], q[2], 0)) end
			pts = smooth(pts, 3)
			for i, p in pts do pts[i] = V(p.X, p.Y, onCar(body, cabin, p.X, p.Y) - (tight and 0.02 or 0.06)) end
			return G.both(G.tube(pts, tight and 0.055 or 0.15, { n = 6 }))
		end, tight and SHADE or c(24, 10, 12), "Smooth")
		s:mesh("velocari.doorspot", function() return G.both(spot(body, plane(body.side(2.2, 3.72), V(0, 0.05, 1), V(0, 1, 0)), 1.38, 1.38, 0.09)) end, WHITE, "Smooth")
		for _, z in { 1, -1 } do s:text((z > 0 and CF() or ry(180)) * onSide(body, z * 2.2, 3.72) * CF(0, 0, 0.2), 2.1, 1.65, "62", number) end
		s:mesh("velocari.handles", function() return G.both(G.move(G.extrude(G.roundRect(0.62, 0.17, 0.08, 3), 0.2), onSide(body, 4.25, 4.55) * CF(0, 0, 0.08))) end, SILVER, "Chrome")
		s:mesh("velocari.shields", function() return G.both(G.move(G.extrude(G.circle(0.4, 22), 0.16), onSide(body, -1.5, 4.42))) end, c(236, 214, 150), "Smooth")
		s:mesh("velocari.vees", function() return G.both(G.move(ribbon({ { -0.17, 0.24 }, { 0, -0.2 }, { 0.17, 0.24 } }, 0.1, 0.08), onSide(body, -1.5, 4.42) * CF(0, 0, 0.1))) end, RED, "Smooth")
		s:mesh("velocari.scoop", function() return pair(body, function(p, t) -- runs along the wheel arch, wide at the top, a point at the bottom
			local y = lerp(1.95, 4.0, t)
			local x = RX + sqrt((R + 0.72) ^ 2 - (y - R) ^ 2) + 0.05
			return body.side(x + p * (0.1 + 0.95 * t ^ 0.8) * (t > 0.86 and sqrt(max(0, 1 - ((t - 0.86) / 0.145) ^ 2)) or 1), y)
		end, { nu = 4, nv = 14, out = 0.04 }) end, c(20, 20, 26), "Smooth")
		s:mesh("velocari.lips", function() return lips(body, arches, 0.08) end, SHADE, "Smooth")
		s:beam(V(-0.35, 5.15, 4.5), V(-0.35, 5.55, 4.72), 0.12, 0.12, SILVER, "Chrome") -- mirror on the driver's side
		s:cylCF(CF(-0.35, 5.68, 4.8) * ry(20), 0.56, 0.2, SILVER, "Chrome")

		-- tail: lid with fuel cap, hollow back panel under the lip, round lamps, four pipes
		s:mesh("velocari.trunk", function()
			local pts = {}
			for _, q in { { 11, 0 }, { 11.05, 1.6 }, { 11.2, 2.5 }, { 11.7, 2.85 }, { 12.8, 2.9 }, { 13.35, 2.7 }, { 13.5, 1.5 }, { 13.5, 0 } } do table.insert(pts, V(q[1], 0, q[2])) end
			pts = smooth(pts, 3)
			for i, p in pts do pts[i] = V(p.X, max(body.top(p.X, p.Z).Y, p.X < 13 and cabin.top(p.X, p.Z).Y or 0) - 0.02, p.Z) end
			return G.both(G.tube(pts, 0.05, { n = 5 }))
		end, SHADE, "Smooth")
		local cap = V(10.95, 0, 3.55); cap = V(cap.X, max(body.top(cap.X, cap.Z).Y, cabin.top(cap.X, cap.Z).Y), cap.Z)
		s:cylCF(plane(cap, V(0.3, 1, 0.35), V(1, 0, 0)) * ry(90), 0.86, 0.36, SILVER, "Chrome")
		local slope = 1 / sqrt(1 + LEAN * LEAN)
		local tail = CFrame.fromMatrix(V(14, 5.22, 0), V(0, 0, -1), V(LEAN, 1, 0) * slope, V(1, -LEAN, 0) * slope) -- y runs down along the panel
		local function onTail(y) return (y - 5.22) / slope end
		local function rim(k) -- cross section of the tail, made smaller by k
			local half = {}
			local cz = body.side(13.999, 3.05).Z - 0.9
			for i = 0, 4 do local a = rad(22.5 * i); table.insert(half, { cz + 0.9 * sin(a), 3.05 - 0.9 * cos(a) }) end
			for i = 1, 5 do local y = lerp(3.05, 4.72, i / 5); table.insert(half, { body.side(13.999, y).Z, y }) end
			for i = 1, 4 do local a = rad(90 * i / 4); table.insert(half, { 3.6 + 0.5 * cos(a), 4.72 + 0.5 * sin(a) }) end
			for i = 1, 3 do local z = 3.6 * (1 - i / 3); table.insert(half, { z, body.top(13.999, z).Y }) end
			local t = {}
			for _, q in half do table.insert(t, q) end
			for i = #half - 1, 1, -1 do table.insert(t, { -half[i][1], half[i][2] }) end
			for i, q in t do t[i] = { q[1] * (1 - k / 4), onTail(3.8 + (q[2] - 3.8) * (1 - k / 1.7)) } end
			return t
		end
		s:mesh("velocari.lip", function() return G.frame(rim(-0.02), rim(0.3), 0.5, { bevel = 0.1 }) end, RED, "Smooth", { at = tail * CF(0, 0, 0.1) })
		s:mesh("velocari.panel", function() return G.extrude(rim(0.26), 0.12) end, c(150, 16, 22), "Smooth", { at = tail * CF(0, 0, 0.04) })
		local function lights(name, y, r, col) s:mesh(name, function() local m = G.move(G.lathe({ { r, 0 }, { r, 0.12 }, { r * 0.7, 0.3 }, { r * 0.3, 0.4 }, { 0, 0.42 } }, { n = 18 }), rx(90)); return G.join(G.move(m, CF(-2.95, 0, 0)), G.move(m, CF(2.95, 0, 0))) end, col, "Gloss", { at = tail * CF(0, onTail(y), 0.12) }) end
		s:mesh("velocari.lightrims", function()
			local m, list = G.move(G.lathe({ { 0.32, 0 }, { 0.41, 0 }, { 0.41, 0.12 }, { 0.32, 0.16 } }, { n = 20, closed = true }), rx(90)), {}
			for _, x in { -2.95, 2.95 } do for _, y in { 4.35, 3.52 } do table.insert(list, G.move(m, CF(x, onTail(y), 0))) end end
			return G.join(table.unpack(list))
		end, SILVER, "Chrome", { at = tail * CF(0, 0, 0.1) })
		lights("velocari.orange", 4.35, 0.34, c(226, 124, 24)); lights("velocari.redlight", 3.52, 0.34, c(128, 10, 18))
		for _, x in { -2.9, 2.9 } do s:part(tail * CF(x, onTail(2.98), 0.14), 0.62, 0.26, 0.14, c(214, 92, 30), "Gloss") end
		s:part(tail * CF(0, onTail(3.75), 0.12), 4.2, 0.98, 0.14, c(26, 26, 32), "Smooth")
		s:part(tail * CF(0, onTail(3.75), 0.2), 3.86, 0.66, 0.14, WHITE, "Smooth")
		s:text(tail * CF(0, onTail(3.75), 0.31), 3.7, 0.6, s:check("label", "VELOCARI 250", "VELOCARI 205"), number)
		for _, z in { -1, 1 } do for i, q in { 1.75, 2.35 } do
			local a, b = V(10.6, 1.45, z * (q - 0.15)), V(13.5, 1.3, z * (q + 0.12))
			s:cylCF(CFrame.lookAt((a + b) / 2, b) * ry(90), 0.52, (b - a).Magnitude, c(120, 124, 132), "Chrome")
			s:cylCF(CFrame.lookAt(b, b + (b - a)) * ry(90), 0.38, 0.04, c(22, 22, 26), "Smooth")
		end end

		-- wire wheels: fat tire, wide polished rim, crossed spokes, nut with three wings. They turn slowly, as if the car was driving
		s:mesh("velocari.towring", function() return G.move(G.lathe(G.circle(0.07, 6, 0.3, 0), { n = 16, closed = true }), rx(90) * rx(20)) end, SILVER, "Chrome", { at = CF(13.55, 1.78, 0) * ry(90) })

		local WIRE = s:check("color", c(116, 119, 126), c(196, 134, 36))
		local function wheel(name, x, z, w)
			local out = z > 0 and 1 or -1
			local k = s:limb(name, CF(x, R, z) * (out < 0 and ry(180) or CF()), "spin z " .. out * 9)
			k:mesh("velocari.tire", function() return G.lathe({ { 0.66, 0.1 }, { 0.72, 0.02 }, { 0.84, -0.02 }, { 0.95, 0.04 }, { 1, 0.18 }, { 1, 0.82 }, { 0.95, 0.96 }, { 0.84, 1.02 }, { 0.72, 0.98 }, { 0.66, 0.9 } }, { n = 30, closed = true }) end, RUBBER, "Smooth", { at = CF(0, 0, -w / 2) * rx(90), size = V(R, w, R) })
			k:cylZ(0, 0, -w * 0.2, R * 1.36, w * 0.4, c(30, 30, 35), "Smooth")
			k:mesh("velocari.felly", function() return G.move(G.lathe({ { 0.57, 0 }, { 0.63, 0.02 }, { 0.63, 0.32 }, { 0.68, 0.36 }, { 0.68, 0.43 }, { 0.63, 0.43 }, { 0.58, 0.34 } }, { n = 30, closed = true }), rx(90)) end, WIRE:Lerp(BLACK, 0.3), "Chrome", { size = V(R, R, R), at = CF(0, 0, w * 0.06) })
			k:mesh("velocari.wires", function()
				local list = {}
				for i = 0, 43 do
					local a, d = 2 * math.pi * i / 44, (i % 2 == 0 and 1 or -1) * rad(32)
					local z0, z1 = i % 4 < 2 and 0.26 or 0.1, 0.08
					local p, q = V(cos(a) * 0.13, sin(a) * 0.13, z0), V(cos(a + d) * 0.61, sin(a + d) * 0.61, z1)
					list[i + 1] = G.move(G.cube(0.018, 0.018, (q - p).Magnitude), CFrame.lookAt((p + q) / 2, q))
				end
				return G.join(table.unpack(list))
			end, WIRE, "Chrome", { size = V(R, R, R), at = CF(0, 0, w * 0.06) })
			k:mesh("velocari.nut", function() return G.join(G.move(G.lathe({ { 0.15, 0 }, { 0.15, 0.24 }, { 0.09, 0.32 }, { 0, 0.33 } }, { n = 18 }), rx(90)), G.spin(G.move(G.extrude({ { -0.05, 0 }, { 0.05, 0 }, { 0.03, 0.2 }, { -0.03, 0.2 } }, 0.05), CF(0, 0, 0.3)), 3, "z")) end, WIRE, "Chrome", { size = V(R, R, R), at = CF(0, 0, w * 0.08) })
		end
		wheel("FrontLeft", FX, 4.12, 1.5)
		wheel("FrontRight", FX, -4.12, 1.5)
		wheel("RearLeft", RX, 4.16, 1.7)
		wheel("RearRight", RX, -4.16, 1.7)
	end)

	------------------------------------------------------------------------------------------------
	-- ROLLS-CHOICE ZERO: an open car that exists only once. Long smooth sides, upright grille with 12 bars, dark middle of the hood, wooden deck like on a boat.
	-- The deck opens like two wings, below it lies the silver for a picnic. The paint is mother of pearl: rose at the nose, violet in the middle, light blue at the tail
	Items.add("rollschoicezero", { name = "Rolls-Choice Zero", family = "Cars", level = "Mythic", yaw = 32 }, function(s)
		local shimmer = s:check("seams", true, false) -- a fake is plain white
		local PEARL, SHADE = shimmer and c(226, 218, 240) or c(226, 225, 222), shimmer and c(138, 124, 168) or c(150, 150, 152)
		local NIGHT, SILVER, WOOD, LINE = c(34, 29, 44), c(126, 129, 138), c(104, 86, 76), c(214, 203, 186)
		local VIOLET, PLUM = s:check("color", c(126, 86, 198), c(40, 112, 208)), s:check("color", c(64, 48, 104), c(24, 54, 108))
		local FX, RX, R = -9.8, 6.45, 2.1
		local arches = { { FX, R, R + 0.3 }, { RX, R, R + 0.3 } }
		local body = shell({
			from = -14, to = 14, bulge = 1.6, low = { { -14, 0.62 }, { -13, 0.58 }, { -11.5, 0.62 }, { -7, 0.7 }, { 4, 0.7 }, { 9, 0.8 }, { 11, 1.05 }, { 12.6, 1.5 }, { 14, 2.05 } },
			round = { { -14, 0.45 }, { -13.4, 0.75 }, { -12, 1 }, { -8, 1 }, { -4, 0.75 }, { 0, 0.62 }, { 4, 0.75 }, { 8, 0.95 }, { 12, 0.8 }, { 14, 0.5 } },
			mid = { { -14, 4.02 }, { -13.7, 4.32 }, { -13.2, 4.56 }, { -12, 4.86 }, { -10, 5.14 }, { -7, 5.42 }, { -4, 5.62 }, { 0, 5.74 }, { 4.2, 5.78 }, { 6, 5.68 }, { 8, 5.46 }, { 10, 5.16 }, { 12, 4.8 }, { 13.2, 4.56 }, { 14, 4.38 } },
			edge = { { -14, 3.96 }, { -13.7, 4.24 }, { -13.2, 4.48 }, { -12, 4.78 }, { -10, 5.06 }, { -7, 5.34 }, { -4, 5.56 }, { -1, 5.68 }, { 2, 5.68 }, { 4.5, 5.6 }, { 7, 5.38 }, { 9, 5.1 }, { 11, 4.78 }, { 13, 4.42 }, { 14, 4.22 } },
			wide = { { -14, 3.55 }, { -13.92, 4 }, { -13.7, 4.35 }, { -13.3, 4.62 }, { -12.6, 4.8 }, { -11, 4.9 }, { 0, 4.9 }, { 5, 4.86 }, { 7, 4.76 }, { 9, 4.54 }, { 11, 4.16 }, { 12.4, 3.8 }, { 13.4, 3.45 }, { 13.8, 3.2 }, { 14, 2.95 } },
			foot = { { -14, 3.4 }, { -13.6, 4.05 }, { -12.6, 4.5 }, { -10, 4.62 }, { 4, 4.6 }, { 8, 4.4 }, { 11, 3.75 }, { 13, 3.05 }, { 14, 2.6 } },
			arches = arches,
		})
		local C0, C1, HALF, FLOOR = -2.6, 4.15, 3.86, 2.4 -- the open cabin
		local D0, D1, DEEP = 4.75, 13.8, 1.15 -- the trunk under the wooden deck
		local function deckHalf(x) return body.line.wide(x) - lerp(0.98, 0.72, clamp((x - 4.75) / 9, 0, 1)) end
		local function top(x) return body.top(x, 0).Y end
		local cuts = {
			{ C0, C1, function() return HALF end, function() return FLOOR end },
			{ D0 + 0.1, D1 - 0.25, function(x) return deckHalf(x) - 0.14 end, function(x) return top(x) - DEEP end },
		}
		local function hollow() -- the painted body with its two hollows, drawn as one skin
			local f, xs = body.line, {}
			local function put(x, cut) table.insert(xs, { x, cut }) end
			local function inside(x) for _, q in cuts do if x > q[1] and x < q[2] then return q end end return nil end
			local list = { -14, 14 }
			local steps = floor(33 * #G.circle(1, 40) / 40 + 0.5)
			for i = 1, steps - 1 do table.insert(list, -14 + 28 * i / steps) end
			for _, q in { 0.08, 0.2, 0.4, 0.7 } do table.insert(list, -14 + q); table.insert(list, 14 - q) end
			for _, a in arches do for i = 0, 12 do table.insert(list, a[1] - cos(rad(15 * i)) * a[3] * 0.9999) end; table.insert(list, a[1] - a[3] - 0.03); table.insert(list, a[1] + a[3] + 0.03) end
			for _, x in list do put(x, inside(x)) end
			for _, q in cuts do put(q[1] - 0.002, nil); put(q[1] + 0.002, q); put(q[2] - 0.002, q); put(q[2] + 0.002, nil) end
			table.sort(xs, function(a, b) return a[1] < b[1] end)
			local rows, last = {}, -99
			for _, e in xs do
				local x, cut = e[1], e[2]
				if x - last > 0.003 then
					last = x
					local L = f.low(x)
					for _, a in arches do local d = abs(x - a[1]); if d < a[3] then L = max(L, a[2] + sqrt(a[3] ^ 2 - d * d)) end end
					local w, h, b = f.wide(x), f.edge(x), f.low(x)
					local r = max(0.05, min(f.round(x), w * 0.7, (h - b) * 0.8))
					local half = {}
					for k = 0, 5 do local y = max(b + (h - r - b) * k / 5, L); table.insert(half, V(x, y, body.side(x, y).Z)) end
					for k = 1, 5 do local a = rad(18 * k); table.insert(half, V(x, h - r + r * sin(a), w - r + r * cos(a))) end
					for k = 1, 6 do
						if cut then
							local z, y = cut[3](x), cut[4](x)
							table.insert(half, k == 1 and V(x, body.top(x, z).Y, z) or V(x, y, z * (1 - (k - 2) / 4)))
						else local z = (w - r) * (1 - k / 6); table.insert(half, V(x, max(body.top(x, z).Y, L), z)) end
					end
					local row = table.clone(half)
					for k = #half - 1, 1, -1 do local p = half[k]; table.insert(row, V(p.X, p.Y, -p.Z)) end
					table.insert(rows, row)
				end
			end
			return G.loft(rows)
		end
		-- mother of pearl: every field of the skin gets its own tone, whiter where it looks to the sky
		local ROSE, LILA, ICE, PURE = Color3.new(1, 0.89, 0.93), Color3.new(0.89, 0.84, 1), Color3.new(0.83, 0.94, 1), Color3.new(1, 1, 1)
		local function pearl(m, crease)
			if not shimmer then return m end
			local v, f, corner = require(script.Parent.Shapes).prepare(m, crease or 38)
			local color, i = {}, 1
			while i <= #f do
				local t, u = f[i], f[i + 1]
				local same = 0
				if u then for _, k in u do if k == t[1] or k == t[2] or k == t[3] then same += 1 end end end
				local mid, n = (v[t[1]] + v[t[2]] + v[t[3]]) / 3, (v[t[2]] - v[t[1]]):Cross(v[t[3]] - v[t[1]]).Unit
				if same == 2 then mid = (mid + (v[u[1]] + v[u[2]] + v[u[3]]) / 3) / 2 end
				local k = clamp((mid.X + 13 + (mid.Y - 3) * 1.6) / 26, 0, 1)
				local a = k < 0.5 and ROSE:Lerp(LILA, k * 2) or LILA:Lerp(ICE, k * 2 - 1)
				a = a:Lerp(PURE, 0.18 + 0.5 * clamp(n.Y, 0, 1))
				color[i] = a
				if same == 2 then color[i + 1] = a; i += 1 end
				i += 1
			end
			return { v = v, f = f, n = corner, c = color, raw = true }
		end
		local tag = shimmer and "" or ".white"
		local paint = s:limb("Paint", nil, "glow 0.9 6 up") -- the shine of the pearl comes and goes
		paint:mesh("rolls.body" .. tag, function() return pearl(hollow()) end, PEARL, "Paint")
		s:box(-1.7, 0.62, 0, 21.5, 1.5, 6.6, BLACK, "Smooth") -- floor
		s:mesh("rolls.wells", function() return wells({ { FX, R, R + 0.28, 3.41 }, { RX, R, R + 0.28, 3.29 } }) end, BLACK, "Smooth")
		s:mesh("rolls.lips", function() return lips(body, arches, 0.07) end, SHADE, "Smooth")

		-- NOSE: dark block with 12 standing bars, slim light strips, round lamps
		local nose = CF(-14, 0, 0) * ry(-90) -- x = to the car's left, z = forwards
		local bars = s:check("count", 12, 10)
		s:part(nose * CF(0, 2.46, 0.05), 5.2, 3.02, 0.36, NIGHT, "Gloss")
		s:mesh(bars == 12 and "rolls.bars" or "rolls.bars.fake", function()
			local list = {}
			for i = 1, bars do list[i] = G.move(G.extrude(G.roundRect(0.15, 2.04, 0.06, 2), 0.1), CF((i - (bars + 1) / 2) * 4.5 / bars, 0, 0)) end
			return G.join(table.unpack(list))
		end, c(136, 139, 148), "Chrome", { at = nose * CF(0, 2.84, 0.285) })
		s:part(nose * CF(0, 2.84, 0.15), 4.66, 2.1, 0.26, c(12, 11, 16), "Smooth")
		s:mesh("rolls.grilleframe", function() return G.frame(G.roundRect(4.86, 2.28, 0.1, 2), G.roundRect(4.62, 2.06, 0.05, 2), 0.3, { bevel = 0.04 }) end, SILVER, "Chrome", { at = nose * CF(0, 2.84, 0.3) })
		local name = { color = c(214, 217, 224), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold) }
		local label = s:check("label", "ROLLS-CHOICE 0/1", "ROLLS-CHOICE 1/1")
		s:text(nose * CF(0, 1.36, 0.26), 4.3, 0.46, label, name)
		local function band(y, z0, z1, r, out, n) -- a line around the nose at one height
			local pts = {}
			for i = 0, n do local z = lerp(z0, z1, i / n); local p = body.front(abs(z), type(y) == "function" and y(abs(z)) or y); pts[i + 1] = V(p.X - out, p.Y, (abs(z) + out * 0.5) * (z < 0 and -1 or 1)) end
			return G.tube(pts, r, { n = 6 })
		end
		s:mesh("rolls.brow", function() return band(3.94, -4.58, 4.58, 0.07, 0.03, 26) end, SILVER, "Chrome")
		s:mesh("rolls.lip", function() return band(0.68, -4.35, 4.35, 0.13, 0.1, 26) end, SILVER, "Chrome")
		s:mesh("rolls.lowgrille", function() return G.join(pair(body, function(p, t) local z = lerp(2.62, 4.3 + 0.12 * t, p); return body.front(z, lerp(0.86, 1.16 + 0.12 * p, t)) end, { nu = 8, nv = 3, out = 0.05 })) end, NIGHT, "Gloss")
		s:mesh("rolls.lamphouse", function() return pair(body, function(p, t) return body.front(lerp(2.7 + 0.42 * (1 - t), 4.6, p), lerp(3.36, 3.84, t)) end, { nu = 9, nv = 3, out = 0.04 }) end, NIGHT, "Gloss")
		local light = s:limb("Lights", nil, "glow 0.6 6 up 0.5")
		light:mesh("rolls.strips", function()
			local pts = {}
			for _, q in { { 2.98, 3.72 }, { 3.2, 3.46 }, { 3.7, 3.45 }, { 4.2, 3.46 }, { 4.48, 3.5 }, { 4.55, 3.7 } } do local p = body.front(q[1], q[2]); table.insert(pts, V(p.X - 0.08, p.Y, p.Z + 0.03)) end
			return G.both(G.tube(smooth(pts, 3), 0.065, { n = 6 }))
		end, c(232, 226, 240), "Neon")
		local eye = plane(body.front(3.6, 2.72), V(-1, 0.04, 0.22), V(0, 1, 0))
		s:mesh("rolls.lamprings", function() return G.both(G.move(G.lathe({ { 0.36, -0.1 }, { 0.5, -0.1 }, { 0.5, 0.1 }, { 0.44, 0.16 }, { 0.36, 0.1 } }, { n = 22, closed = true }), eye * rx(90))) end, SILVER, "Chrome")
		s:mesh("rolls.lamps", function() return G.both(G.move(G.lathe({ { 0.38, -0.08 }, { 0.38, 0.04 }, { 0.2, 0.1 }, { 0, 0.12 } }, { n = 18 }), eye * rx(90))) end, c(178, 180, 194), "Gloss")

		-- HOOD: dark middle that runs from the windshield into the grille, ring with a zero, drop of glass
		local function base(z) return -5.15 + 1.05 * (abs(z) / 3.8) ^ 2.2 end -- foot of the windshield
		s:mesh("rolls.hood", function() return one(body, function(p, t)
			local k = 2 * t - 1
			local h = lerp(2.5, 3.2, p)
			return body.top(lerp(-13.98, base(k * h) - 0.12, p), k * h)
		end, { nu = 11, nv = 8, out = 0.045 }) end, NIGHT, "Gloss")
		s:mesh("rolls.zero", function() return G.join(G.frame(G.circle(0.3, 20), G.circle(0.23, 20), 0.1), G.frame(oval(0.1, 0.16, 14), oval(0.05, 0.11, 14), 0.1)) end, SILVER, "Chrome", { at = plane(body.top(-13.78, 0), V(-1, 0.75, 0), V(0.75, 1, 0)) * CF(0, 0, 0.08) })
		local stand = body.top(-12.75, 0)
		s:cyl(-12.75, stand.Y - 0.02, 0, 0.62, 0.16, SILVER, "Chrome")
		s:mesh("rolls.drop", function() return G.lathe({ { 0, 0 }, { 0.17, 0.05 }, { 0.26, 0.18 }, { 0.27, 0.32 }, { 0.2, 0.52 }, { 0.09, 0.78 }, { 0, 1.1 } }, { n = 14 }) end, c(206, 184, 240), "Gloss", { at = CF(-12.75, stand.Y + 0.12, 0), t = 0.35 })

		-- WINDSHIELD: leans far back, dark frame, small corner windows, silver posts
		local function glass(p, t)
			local k = 2 * t - 1
			local z = k * 3.8
			local a, b = V(base(z), body.top(base(z), abs(z)).Y - 0.03, z), V(-2.15 + 0.5 * k * k, 7.5 - 0.22 * k * k, k * 2.95)
			return a:Lerp(b, p) + V(-0.16, 0.12, 0) * sin(math.pi * p)
		end
		local inner = V(1.5, 4.5, 0)
		s:mesh("rolls.glass", function() return G.skin(glass, { nu = 6, nv = 14, out = 0.02, deep = 0.02, mid = inner }) end, c(178, 166, 212), "Gloss", { t = 0.62 })
		s:mesh("rolls.glassframe", function()
			local pts, r = {}, {}
			for i = 0, 6 do table.insert(pts, glass(i / 6, 0)); table.insert(r, 0.13) end
			for i = 1, 13 do table.insert(pts, glass(1, i / 14)); table.insert(r, 0.15) end
			for i = 0, 6 do table.insert(pts, glass(1 - i / 6, 1)); table.insert(r, 0.13) end
			return G.tube(pts, r, { n = 7 })
		end, BLACK, "Smooth")
		local A, B, C = glass(0.02, 1), V(-2.55, 5.66, 4.12), glass(0.97, 1)
		s:mesh("rolls.corners", function() return G.both(G.skin(function(p, t) return A:Lerp(B, p):Lerp(C, t) end, { nu = 3, nv = 4, out = 0.02, deep = 0.02, mid = inner })) end, c(178, 166, 212), "Gloss", { t = 0.62 })
		s:mesh("rolls.posts", function()
			local d = (C - B).Unit
			local function ring(p, w, h) local a = V(1, 0, 0) - d * d.X; a = a.Unit; local e = d:Cross(a); return { p + a * w + e * h, p + a * w - e * h, p - a * w - e * h, p - a * w + e * h } end
			return G.both(G.loft({ ring(B - d * 0.2, 0.24, 0.12), ring(B:Lerp(C, 0.5), 0.17, 0.11), ring(C, 0.11, 0.1) }))
		end, c(158, 161, 170), "Chrome")

		-- CABIN: four seats, dashboard, steering wheel
		local CARPET = PLUM:Lerp(BLACK, 0.45)
		s:box((C0 + C1) / 2, FLOOR, 0, C1 - C0 - 0.3, 0.08, 2 * HALF - 0.5, CARPET, "Smooth")
		for _, z in { -1, 1 } do s:box((C0 + C1) / 2 - 0.1, FLOOR - 0.1, z * (HALF - 0.05), C1 - C0 - 0.24, 3.2, 0.1, PLUM, "Smooth") end
		s:box(C1 - 0.08, FLOOR + 0.1, 0, 0.12, 2.9, 2 * HALF - 0.3, PLUM, "Smooth")
		s:mesh("rolls.dash", function() return one(body, function(p, t) local z = (2 * t - 1) * 3.72; local q = body.top(lerp(base(z) + 0.12, C0 + 0.45, p), abs(z)); return q + V(0, 0.14 * sin(math.pi * clamp(p, 0, 1)), 0) end, { nu = 5, nv = 8, out = 0.03, deep = 0.3 }) end, PLUM, "Smooth")
		s:box(C0 + 0.32, 4.2, 0, 0.34, 1.32, 7.3, PLUM, "Smooth")
		s:box(C0 + 0.52, 4.72, 0, 0.1, 0.5, 6.7, WOOD, "Smooth")
		s:mesh("rolls.dials", function() local m = G.move(G.lathe({ { 0.2, 0 }, { 0.27, 0 }, { 0.27, 0.08 }, { 0.2, 0.08 } }, { n = 16, closed = true }), rz(-90)); return G.join(G.move(m, CF(0, 0, 1.5)), G.move(m, CF(0, 0, 2.4)), G.move(m, CF(0, 0, 0))) end, SILVER, "Chrome", { at = CF(C0 + 0.57, 4.97, 0) })
		s:mesh("rolls.steering", function() -- ring with two spokes
			return G.join(G.lathe(G.circle(0.075, 7, 0.78, 0), { n = 24, closed = true }), G.move(G.cube(1.5, 0.05, 0.16), CF()), G.move(G.cube(0.16, 0.05, 0.75), CF(0, 0, 0.38)), G.lathe({ { 0.22, -0.06 }, { 0.22, 0.08 }, { 0, 0.1 } }, { n = 14 }))
		end, c(52, 44, 66), "Smooth", { at = CF(C0 + 1.25, 5.05, 1.95) * rz(-62) * ry(90) })
		s:beam(V(C0 + 0.5, 4.6, 1.95), V(C0 + 1.25, 5.0, 1.95), 0.2, 0.2, NIGHT, "Smooth")
		local function seat(m) -- cushion, leaning back, head rest: soft and quilted by one seam
			local function pad(sx, sy, sz, cf) return G.move(G.scale(G.super(4, 4, { n = 8 }), sx, sy, sz), cf) end
			return G.join(pad(2.15, 0.85, 2.1, CF(0, 0.42, 0)), pad(0.8, 2.9, 2.1, CF(1.18, 1.75, 0) * rz(-13)), pad(0.5, 0.86, 1.36, CF(1.62, 3.5, 0) * rz(-10)))
		end
		for _, z in { -1.95, 1.95 } do
			s:mesh("rolls.seat", seat, PLUM, "Smooth", { at = CF(-0.35, 2.62, z) })
			s:mesh("rolls.seat", seat, VIOLET, "Smooth", { at = CF(2.05, 2.78, z) })
		end
		s:mesh("rolls.quilts", function() -- light seams on the seats
			local list = {}
			for _, x in { -0.35, 2.05 } do for _, z in { -1.95, 1.95 } do for _, q in { -0.42, 0.42 } do table.insert(list, G.move(G.cube(0.04, 2.1, 0.05), CF(x + 0.8, (x < 0 and 2.62 or 2.78) + 1.85, z + q) * rz(-13))) end end end
			return G.join(table.unpack(list))
		end, c(200, 186, 226), "Smooth")
		s:box(0.4, FLOOR, 0, 4.6, 1.3, 0.9, WOOD, "Smooth") -- console
		s:mesh("rolls.collar", function() return G.scale(G.super(5, 5, { n = 9 }), 0.72, 0.6, 7.7) end, VIOLET, "Smooth", { at = CF(C1 + 0.12, 5.72, 0) })
		s:mesh("rolls.rim", function() -- chrome line around the cabin
			local pts, h = {}, HALF + 0.05
			for _, q in { { C0 + 0.4, h }, { 0, h }, { 2.4, h }, { C1 - 0.3, h }, { C1 + 0.36, h - 0.42 }, { C1 + 0.5, h - 1.2 }, { C1 + 0.5, 0 } } do table.insert(pts, V(q[1], 0, q[2])) end
			pts = smooth(pts, 3)
			for i, p in pts do pts[i] = V(p.X, body.top(p.X, p.Z).Y + 0.03, p.Z) end
			return G.both(G.tube(pts, 0.065, { n = 6 }))
		end, SILVER, "Chrome")

		-- TRUNK: dark box with the silver for the picnic
		local INK = c(28, 24, 34)
		s:mesh("rolls.trunk", function() -- floor and walls
			local f = G.skin(function(p, t) local x = lerp(D0 + 0.12, D1 - 0.28, p); return V(x, top(x) - DEEP + 0.04, (2 * t - 1) * (deckHalf(x) - 0.16)) end, { nu = 6, nv = 3, out = 0.02, deep = 0.02, mid = V(9, 0, 0) })
			local w = G.skin(function(p, t) local x = lerp(D0 + 0.12, D1 - 0.28, p); return V(x, lerp(top(x) - DEEP, body.top(x, deckHalf(x)).Y - 0.04, t), deckHalf(x) - 0.18) end, { nu = 8, nv = 3, out = 0.02, deep = 0.02, mid = V(9, 4, 0) })
			return G.join(f, G.both(w))
		end, INK, "Smooth")
		local tray = CF(6.9, top(6.9) - DEEP + 0.24, 0) * rz(-5)
		s:mesh("rolls.trays", function() local m = G.move(G.frame(G.roundRect(3.5, 2.9, 0.3, 3), G.roundRect(3.2, 2.6, 0.2, 3), 0.2), rx(-90)); return G.join(G.move(m, CF(0, 0, 1.9)), G.move(m, CF(0, 0, -1.9))) end, SILVER, "Chrome", { at = tray })
		s:mesh("rolls.plates", function() return G.move(G.lathe({ { 0.45, 0 }, { 0.62, 0.03 }, { 0.95, 0.16 }, { 0.98, 0.2 }, { 0.6, 0.1 }, { 0, 0.08 } }, { n = 26 }), CF(0.55, 0.02, 1.9)) end, c(238, 236, 240), "Gloss", { at = tray })
		s:mesh("rolls.cutlery", function()
			local list = {}
			for i = 0, 5 do table.insert(list, G.move(G.join(G.cube(0.09, 0.06, 1.5), G.move(G.cube(0.2, 0.06, 0.42), CF(0, 0, 0.72))), CF(-1.35 + i * 0.27, 0.06, 1.9))) end
			for i = 0, 1 do table.insert(list, G.move(G.lathe({ { 0.26, 0 }, { 0.26, 0.05 }, { 0.05, 0.1 }, { 0.05, 0.42 }, { 0.3, 0.52 }, { 0.36, 0.9 }, { 0.3, 0.88 }, { 0, 0.6 } }, { n = 14 }), CF(-0.9 + i * 1.0, 0, -1.4))) end
			return G.join(table.unpack(list))
		end, c(170, 173, 182), "Chrome", { at = tray })
		s:mesh("rolls.bottle", function() return G.move(G.lathe({ { 0.3, -1.1 }, { 0.32, -1 }, { 0.32, 0.1 }, { 0.14, 0.6 }, { 0.12, 1 }, { 0.16, 1.05 }, { 0.16, 1.2 }, { 0, 1.2 } }, { n = 16 }), CF(0.2, 0.36, -2.5) * rz(90)) end, c(70, 44, 120), "Gloss", { at = tray })
		light:mesh("rolls.trunklight", function() return G.join(G.cube(0.1, 0.12, 6.4)) end, c(176, 120, 255), "Neon", { at = CF(D0 + 0.2, top(D0) - 0.5, 0) })

		-- DECK: two halves of dark wood with light lines. They open like wings, hinged in the middle
		local h0, h1 = V(D0, top(D0) + 0.02, 0), V(D1, top(D1) + 0.02, 0)
		local ax = (h1 - h0).Unit
		local hinge = CFrame.fromMatrix(h0, ax, V(0, 0, 1):Cross(ax), V(0, 0, 1))
		for _, z in { 1, -1 } do
			local k = z > 0 and "L" or "R"
			local lid = s:limb("Deck" .. k, hinge, "turn x " .. -34 * z .. " 8 hold")
			local back = hinge:Inverse()
			local function at(p, t) local x = lerp(D0, D1, p); return body.top(x, z * lerp(0.1, deckHalf(x) - 0.03, t)) end
			lid:mesh("rolls.deck" .. k, function() -- planks in five tones
				local list, colors = {}, {}
				local o = { nu = 9, nv = 5, out = 0.07, deep = 0.12, mid = body.mid }
				local v, f, corner = require(script.Parent.Shapes).prepare(G.move(G.skin(at, o), back), 30)
				for i, t in f do
					local m = hinge * ((v[t[1]] + v[t[2]] + v[t[3]]) / 3)
					local q = clamp(abs(m.Z) / deckHalf(clamp(m.X, D0, D1)), 0, 0.999)
					local tone = ({ 0.86, 1, 0.8, 0.94, 0.84 })[floor(q * 5) + 1]
					colors[i] = Color3.new(tone, tone, tone)
				end
				return { v = v, f = f, n = corner, c = colors, raw = true }
			end, WOOD, "Smooth")
			lid:mesh("rolls.lines" .. k, function() -- light inlays between the planks, they come together at the tail
				local list = {}
				for i = 0, 5 do
					local pts, t = {}, i / 5
					for j = 0, 8 do local p = at(lerp(0.01, 0.99, j / 8), clamp(t, 0.015, 0.985)); pts[j + 1] = p + V(0, 0.07, 0) end
					list[i + 1] = G.tube(pts, (i == 0 or i == 5) and 0.07 or 0.045, { n = 4 })
				end
				return G.move(G.join(table.unpack(list)), back)
			end, LINE, "Smooth")
			lid:mesh("rolls.under" .. k, function() return G.move(G.skin(function(p, t) return at(lerp(0.03, 0.97, p), lerp(0.04, 0.95, t)) + V(0, -0.15, 0) end, { nu = 7, nv = 3, out = 0.02, deep = 0.03, mid = V(9, 20, 0) }), back) end, INK, "Gloss")
		end
		s:mesh("rolls.spine", function() local pts = {}; for i = 0, 8 do local x = lerp(D0 - 0.05, D1 + 0.1, i / 8); pts[i + 1] = V(x, top(x) + 0.05, 0) end; return G.tube(pts, 0.1, { n = 6 }) end, SILVER, "Chrome")

		-- TAIL: chrome edge, thin lights, dark panel with the name, bumper like the stern of a boat
		local tail = CF(14, 0, 0) * ry(90)
		s:mesh("rolls.edge", function()
			local pts = {}
			for i = -14, 14 do local k = i / 14; local z = 3.5 * sin(k * math.pi / 2); local p = body.back(abs(z), 4.2 + 0.03 * k * k); pts[i + 15] = V(p.X + 0.08, p.Y + 0.06, z * 1.015) end
			return G.tube(pts, 0.13, { n = 7, flat = 0.7 })
		end, SILVER, "Chrome")
		s:mesh("rolls.backpanel", function() return one(body, function(p, t) local k = 2 * p - 1; return body.back(k * lerp(2.35, 2.95, t), lerp(2.45, 3.92, t)) * V(1, 1, k < 0 and 1 or 1) end, { nu = 14, nv = 4, out = 0.05 }) end, NIGHT, "Gloss")
		s:mesh("rolls.taillamps", function() return pair(body, function(p, t) return body.back(lerp(1.35, 3.34, p), lerp(3.62, 3.98, t)) end, { nu = 10, nv = 3, out = 0.09 }) end, c(74, 12, 20), "Gloss")
		light:mesh("rolls.taillines", function()
			local pts = {}
			for _, q in { { 1.5, 3.9 }, { 1.55, 3.72 }, { 2.2, 3.7 }, { 2.8, 3.72 }, { 3.15, 3.78 }, { 3.28, 3.9 } } do local p = body.back(q[1], q[2]); table.insert(pts, V(p.X + 0.12, p.Y, p.Z + 0.02)) end
			return G.both(G.tube(smooth(pts, 3), 0.06, { n = 5 }))
		end, c(255, 66, 44), "Neon")
		s:text(tail * CF(0, 2.98, 0.16), 4.4, 0.5, label, name)
		local stern = {}
		for _, q in { { 9.35, 4.36 }, { 10.8, 4.1 }, { 12.2, 3.72 }, { 13.3, 3.2 }, { 13.95, 2.4 }, { 14.2, 1.3 }, { 14.25, 0 }, { 14.2, -1.3 }, { 13.95, -2.4 }, { 13.3, -3.2 }, { 12.2, -3.72 }, { 10.8, -4.1 }, { 9.35, -4.36 } } do table.insert(stern, V(q[1], 0, q[2])) end
		stern = smooth(stern, 3)
		local function around(p, out, y) -- a point on the stern line, pushed outwards
			local n = #stern - 1
			local i = clamp(floor(p * n), 0, n - 1)
			local a = stern[i + 1]:Lerp(stern[i + 2], p * n - i)
			local d = stern[min(i + 3, n + 1)] - stern[max(i, 1)]
			local o = V(-d.Z, 0, d.X).Unit
			if o:Dot(a - V(5, 0, 0)) < 0 then o = -o end
			local q = clamp(1 - abs(2 * p - 1) * 1.02, 0, 1) ^ 0.35 -- the bumper grows out of the side
			return V(a.X, y, a.Z) + o * out * q
		end
		s:mesh("rolls.bumper" .. tag, function() return pearl(G.skin(function(p, t) local a = t * 100 - 10; return around(p, 0.55 * cos(rad(a)) - 0.05, 2.12 - 1.05 * sin(rad(a))) end, { nu = 26, nv = 5, out = 0.03, deep = 0.3, mid = V(8, 1.8, 0) })) end, PEARL:Lerp(SHADE, 0.2), "Smooth")
		s:mesh("rolls.step", function() return G.skin(function(p, t) return around(p, lerp(-0.35, 0.46, t), lerp(2.44, 2.24, t)) end, { nu = 30, nv = 3, out = 0.05, deep = 0.12, mid = V(9, 0, 0) }) end, WOOD, "Smooth")
		s:mesh("rolls.stepline", function() local pts = {}; for i = 0, 30 do pts[i + 1] = around(i / 30, 0.54, 2.24) end; return G.tube(pts, 0.08, { n = 6 }) end, SILVER, "Chrome")

		-- SIDES: dark sill, door lines, long handle, badge, mirrors
		s:mesh("rolls.sill", function() return pair(body, function(p, t) return body.side(lerp(-7.25, 4.0, p), lerp(0.74, 1.42, t)) end, { nu = 10, nv = 3, out = 0.09 }) end, c(98, 88, 98), "Smooth")
		s:mesh("rolls.doors", function()
			local pts = {}
			for _, q in { { -2.42, 5.5 }, { -2.55, 4.4 }, { -2.9, 3 }, { -3.2, 1.9 }, { -3.25, 1.5 } } do table.insert(pts, V(q[1], q[2], 0)) end
			local other = {}
			for _, q in { { 3.42, 5.5 }, { 3.46, 4.2 }, { 3.34, 2.8 }, { 3.2, 1.5 } } do table.insert(other, V(q[1], q[2], 0)) end
			local list = {}
			for k, t in { smooth(pts, 3), smooth(other, 3) } do for i, p in t do t[i] = body.side(p.X, p.Y) + V(0, 0, 0) end; list[k] = G.tube(t, 0.045, { n = 5 }) end
			return G.both(G.join(list[1], list[2]))
		end, SHADE, "Smooth")
		s:mesh("rolls.handles", function() return G.both(G.move(G.extrude(G.roundRect(2.3, 0.2, 0.09, 3), 0.2, { bevel = 0.04 }), onSide(body, -1.75, 4.72) * CF(0, 0, 0.06))) end, SILVER, "Chrome")
		s:mesh("rolls.badges", function() return G.both(G.move(G.join(G.extrude(G.roundRect(0.36, 0.86, 0.06, 2), 0.14), G.move(G.frame(oval(0.12, 0.17, 12), oval(0.07, 0.12, 12), 0.1), CF(0, -0.12, 0.08))), onSide(body, -5.1, 3.3) * CF(0, 0, 0.03))) end, SILVER, "Chrome")
		s:mesh("rolls.mirrors", function() return G.both(G.join(G.move(G.scale(G.super(3, 3, { n = 9 }), 0.8, 0.84, 1.25), CF(-2.35, 6.32, 5.05)), G.tube({ V(-2.35, 5.5, 4.5), V(-2.35, 5.9, 4.72), V(-2.35, 6.2, 4.95) }, 0.17, { n = 6 }))) end, shimmer and c(206, 194, 228) or PEARL, "Smooth")
		s:mesh("rolls.mirrorglass", function() return G.both(G.move(G.extrude(G.roundRect(0.98, 0.6, 0.22, 4), 0.06), CF(-1.95, 6.32, 5.05) * ry(90))) end, c(120, 130, 150), "Chrome")

		-- WHEELS: big, with a white ring and a dark disc with 14 slots. The caps with the zero always stay upright
		local function wheel(id, x, z, w)
			local out = z > 0 and 1 or -1
			local home = CF(x, R, z) * (out < 0 and ry(180) or CF())
			local k = s:limb(id, home, "spin z " .. out * 9)
			k:mesh("rolls.tire", function() return G.lathe(TIRE, { n = 30, closed = true }) end, RUBBER, "Smooth", { at = CF(0, 0, -w / 2) * rx(90), size = V(R, w, R) })
			k:mesh("rolls.whitering", function() return G.move(G.lathe({ { 0.795, 0 }, { 0.865, 0 }, { 0.865, 0.03 }, { 0.795, 0.03 } }, { n = 24, closed = true }), rx(90)) end, c(236, 232, 226), "Smooth", { size = V(R, R, R), at = CF(0, 0, w / 2 - 0.02) })
			k:cylZ(0, 0, w * 0.04, R * 1.62, w * 0.8, NIGHT, "Gloss")
			k:mesh("rolls.slots", function() -- long drops with a bright edge
				local list = {}
				local function drop(m) return { { -0.022 + m, 0.3 + m }, { 0.022 - m, 0.3 + m }, { 0.062 - m, 0.62 }, { 0.05 - m, 0.7 - m }, { 0, 0.725 - m * 1.4 }, { -0.05 + m, 0.7 - m }, { -0.062 + m, 0.62 } } end
				return G.spin(G.frame(drop(0), drop(0.017), 0.05), 14, "z")
			end, c(120, 112, 168), "Chrome", { size = V(R, R, R), at = CF(0, 0, w * 0.44 + 0.04) })
			local cap = s:turn(home)
			cap:cylZ(0, 0, w * 0.44 + 0.08, R * 0.42, 0.2, SILVER, "Chrome")
			cap:mesh("rolls.cap", function() return G.join(G.frame(oval(0.1, 0.13, 14), oval(0.055, 0.085, 14), 0.06)) end, c(214, 217, 224), "Smooth", { size = V(R, R, 1), at = CF(0, 0, w * 0.44 + 0.21) })
		end
		wheel("FrontLeft", FX, 4.12, 1.42)
		wheel("FrontRight", FX, -4.12, 1.42)
		wheel("RearLeft", RX, 4.02, 1.46)
		wheel("RearRight", RX, -4.02, 1.46)
	end)
end
