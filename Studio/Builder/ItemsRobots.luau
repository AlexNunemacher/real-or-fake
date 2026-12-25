--[[ REAL OR FAKE - the robots: tin wind-up toys and toy robots. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	All of them stand on y = 0 and look at the viewer (+Z). Painted tin = Paint with studs, folded edges, rivets, eyes and gauges = smooth. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local rad, deg, sin, cos, tan, asin, abs, min, max, sqrt, pi = math.rad, math.deg, math.sin, math.cos, math.tan, math.asin, math.abs, math.min, math.max, math.sqrt, math.pi
	local V2, unpack = Vector2.new, table.unpack
	local STEEL, STEEL_L, STEEL_D = c(140, 136, 130), c(168, 164, 157), c(104, 109, 120) -- smooth metal mirrors the blue sky: written warmer than it looks
	local INK, PAPER = c(20, 24, 42), c(226, 214, 178) -- the print on tin toys: dark lines and cream dials
	local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)

	------------------------------------------------------------------------------------------------ tools of this family
	local function lerp(a, b, k) return a + (b - a) * k end
	-- outline with round corners. pts = { { x, y, r }, ... }, r = how far from the corner the rounding starts (0 = sharp)
	local function soft(pts, r0, n)
		local out = {}
		n = n or 4
		for i, p in pts do
			local a, b = pts[(i - 2) % #pts + 1], pts[i % #pts + 1]
			local P, A, B = V2(p[1], p[2]), V2(a[1], a[2]), V2(b[1], b[2])
			local r = p[3] or r0
			if r <= 0 then table.insert(out, { p[1], p[2] }) else
				local q1, q2 = P + (A - P).Unit * min(r, (A - P).Magnitude * 0.49), P + (B - P).Unit * min(r, (B - P).Magnitude * 0.49)
				for k = 0, n do local t = k / n; local q = q1 * (1 - t) ^ 2 + P * (2 * t * (1 - t)) + q2 * t ^ 2; table.insert(out, { q.X, q.Y }) end
			end
		end
		return out
	end
	local function rect(w, h, r, n) return soft({ { -w / 2, -h / 2 }, { w / 2, -h / 2 }, { w / 2, h / 2 }, { -w / 2, h / 2 } }, r, n) end
	-- outline made bigger (d above 0) or smaller. The points have to run counter-clockwise
	local function offset(pts, d)
		local out, n = {}, #pts
		for i, p in pts do
			local a, b = pts[(i - 2) % n + 1], pts[i % n + 1]
			local e1, e2 = V2(p[1] - a[1], p[2] - a[2]).Unit, V2(b[1] - p[1], b[2] - p[2]).Unit
			local n1, n2 = V2(e1.Y, -e1.X), V2(e2.Y, -e2.X)
			local k = d / max(0.3, 1 + n1:Dot(n2))
			out[i] = { p[1] + (n1.X + n2.X) * k, p[2] + (n1.Y + n2.Y) * k, p[3] }
		end
		return out
	end
	-- rows of an upright prism with rounded edges: a flat outline { {x, z}, ... } from y0 to y1, top edge rounded by r1, bottom edge by r0. more = heights that need their own row
	local function pressRows(pts, y0, y1, r1, r0, more)
		local rows = {}
		local function row(d, y) local t = {}; for i, p in (d == 0 and pts or offset(pts, d)) do t[i] = V(p[1], y, p[2]) end; table.insert(rows, t) end
		if (r0 or 0) > 0 then for k = 0, 2 do local a = rad(30 * k); row(-r0 * (1 - sin(a)), y0 + r0 * (1 - cos(a))) end end
		row(0, y0 + (r0 or 0))
		for _, y in more or {} do row(0, y) end
		row(0, y1 - (r1 or 0))
		if (r1 or 0) > 0 then for k = 1, 3 do local a = rad(30 * k); row(-r1 * (1 - cos(a)), y1 - r1 * (1 - sin(a))) end end
		return rows
	end
	local function press(...) return G.loft(pressRows(...)) end
	-- a mesh from single flat faces. m.face(way, p1, p2, p3, ...) = one convex face, way = a direction that points out of the body
	local function faces()
		local m = { v = {}, f = {} }
		function m.face(way, ...)
			local p, n, k = { ... }, Vector3.zero, #m.v
			for i, q in p do n += q:Cross(p[i % #p + 1]); table.insert(m.v, q) end
			for i = 2, #p - 1 do table.insert(m.f, n:Dot(way) < 0 and { k + 1, k + i + 1, k + i } or { k + 1, k + i, k + i + 1 }) end
		end
		return m
	end
	-- upright body from rows of points, with a real opening in the front (+Z): hole = { half width, y0, y1, z of the back wall }. Every row needs points at x = -w and x = w, two of the rows lie at y0 and y1
	local function holed(rows, hole)
		local w, h0, h1, zb = hole[1], hole[2], hole[3], hole[4]
		local m, n, tiny = faces(), #rows[1], 1e-3
		for i = 1, #rows - 1 do
			for k = 1, n do
				local a, b, d, e = rows[i][k], rows[i][k % n + 1], rows[i + 1][k % n + 1], rows[i + 1][k]
				if a.Y > h0 - tiny and e.Y < h1 + tiny and a.Z > zb and b.Z > zb and abs(a.X) < w + tiny and abs(b.X) < w + tiny then
					if a.Y < h0 + tiny then -- floor and back wall
						m.face(V(0, 1, 0), a, b, V(b.X, h0, zb), V(a.X, h0, zb))
						m.face(V(0, 0, 1), V(a.X, h0, zb), V(b.X, h0, zb), V(b.X, h1, zb), V(a.X, h1, zb))
					end
					if e.Y > h1 - tiny then m.face(V(0, -1, 0), e, d, V(d.X, h1, zb), V(e.X, h1, zb)) end -- ceiling
					for _, p in { { a, e }, { b, d } } do if abs(p[1].X) > w - tiny then m.face(V(-p[1].X, 0, 0), p[1], p[2], V(p[2].X, p[2].Y, zb), V(p[1].X, p[1].Y, zb)) end end
				else
					local mid, way = (a + b + d + e) / 4, (b - a):Cross(e - a)
					m.face(way:Dot(V(mid.X, 0, mid.Z)) < 0 and -way or way, a, b, d, e)
				end
			end
		end
		for q, row in { [-1] = rows[1], [1] = rows[#rows] } do for k = 1, n do m.face(V(0, q, 0), V(0, row[1].Y, 0), row[k], row[k % n + 1]) end end
		return m
	end
	-- the studs lie on a grid that starts in the middle of a shape. A tiny hidden tooth at p moves this middle, so whole studs show at the edges
	local function pin(m, ...) local t = { m }; for _, p in { ... } do table.insert(t, G.move(G.cube(0.02, 0.02, 0.02), CF(p))) end; return G.join(unpack(t)) end
	local function twin(m) return G.join(m, G.scale(m, -1, 1, 1)) end -- the same on the left and on the right
	local function side(m) return G.move(m, ry(-90)) end -- outline drawn as { forward, up } -> stands along the side of the robot
	local function out(m) return G.move(m, rx(90)) end -- turned things (lathe) that look at the viewer
	local function on(p, n) return CFrame.lookAt(p, p - n, abs(n.Unit.Y) > 0.9 and Vector3.zAxis or Vector3.yAxis) end -- a place on a surface, +Z looks out
	local function dome(r, h, n) return out(G.lathe({ { r, -0.1 }, { r, 0 }, { r * 0.86, h * 0.55 }, { r * 0.48, h * 0.9 }, { 0, h } }, { n = n or 10 })) end -- head of a rivet
	local function coin(r, h, n) return out(G.lathe({ { r, -0.1 }, { r, h } }, { n = n or 12 })) end -- flat disc that looks at the viewer
	local function bar(w, h, d, cf) return G.move(G.cube(w, h, d), cf) end
	local function copies(mesh, places) local t = {}; for i, cf in places do t[i] = G.move(mesh, cf) end; return G.join(unpack(t)) end -- the same thing on many places as one mesh
	local WINGS = soft({ { 0, -0.42, 0.2 }, { 0.4, -1.2 }, { 0.5, -2.35 }, { 2.3, -2.35 }, { 2.5, -0.9 }, { 1.95, 0, 0.3 }, { 2.5, 0.9 }, { 2.3, 2.35 }, { 0.5, 2.35 }, { 0.4, 1.2 }, { 0, 0.42, 0.2 } }, 0.85, 5)
	local function wings() return G.extrude(WINGS, 0.4, { bevel = 0.14 }) end -- handle of a wind-up key, "boltbot.key"
	local function keyface() return G.extrude(offset(WINGS, -0.3), 0.5, { bevel = 0.04 }) end -- its two flat faces, a little darker: "boltbot.keyface"
	local function zig(w, h, t) return G.extrude({ { 0.14 * w, 0.5 * h }, { -0.5 * w, -0.1 * h }, { -0.02 * w, -0.1 * h }, { -0.16 * w, -0.5 * h }, { 0.5 * w, 0.12 * h }, { 0.04 * w, 0.12 * h } }, t) end -- our lightning bolt

	-- printed gauges, all of them look at the viewer. ink = dark lines, paper = cream faces
	local function fan(r0, r1, a) local t = G.arc(0, 0, r1, 90 - a, 90 + a, 8); for _, p in G.arc(0, 0, r0, 90 + a, 90 - a, 4) do table.insert(t, p) end; return t end
	local function half(r, low) local t = G.arc(0, 0, r, 0, 180, 14); table.insert(t, { -r, -low }); table.insert(t, { r, -low }); return t end
	local Gauge = {
		clock = { ink = function(r) return G.join(coin(r, 0.14, 32), G.move(G.spin(nil, 12, "z", function(i) local big = i % 3 == 1; return bar(big and 0.16 or 0.08, big and 0.32 or 0.22, 0.06, CF(0, r - 0.42, 0)) end), CF(0, 0, 0.2))) end, paper = function(r) return coin(r - 0.17, 0.19, 32) end },
		fan = {
			ink = function() local t = { G.extrude(fan(0.75, 2.42, 20), 0.28) }; for i = -2, 2 do table.insert(t, rz(i * 7) * CF(0, 2.12, 0.2)) end; for i = 2, 6 do t[i] = bar(0.06, 0.24, 0.06, t[i]) end; return G.join(unpack(t)) end,
			paper = function() return G.extrude(fan(0.95, 2.31, 17.5), 0.38) end,
		},
		half = {
			ink = function() local t = { G.extrude(half(0.76, 0.1), 0.28) }; for i = -2, 2 do table.insert(t, bar(0.06, 0.16, 0.06, CF(0, 0, 0.2) * rz(i * 32) * CF(0, 0.52, 0))) end; return G.join(unpack(t)) end,
			paper = function() return G.extrude(half(0.64, 0), 0.38) end,
		},
	}

	------------------------------------------------------------------------------------------------
	-- hand of the tin walker: a ring with a gap at the bottom, { forward, up }, middle of the ring at 0, 0
	local function wrench()
		local R, r, t = 1.24, 0.5, {}
		for _, p in G.arc(0, 0, R, -78, 50, 12) do table.insert(t, p) end
		table.insert(t, { 0.86, 1.45 }); table.insert(t, { -0.86, 1.45 })
		for _, p in G.arc(0, 0, R, 130, 258, 12) do table.insert(t, p) end
		for _, p in G.arc(0, 0, r, 242, -62, 16) do table.insert(t, p) end
		return t
	end
	-- chest of the tin walker: a box with two front plates that fall back by TILT degrees from the fold in the middle
	local TILT, W, Y0, Y1, ZB, ZS = 17.7, 3.7, 8.5, 17.3, -3.6, 2.4 -- half width, bottom, top, back, front corners
	local FALL = tan(rad(TILT))
	local ZR = ZS + W * FALL -- the fold
	local CHEST = { { -W, ZB }, { W, ZB }, { W, ZS }, { 0, ZR, 0.12 }, { -W, ZS } }
	local LEFT, RIGHT = CF(0, 0, ZR) * ry(-TILT), CF(0, 0, ZR) * ry(TILT) -- drawing on the front plates: x from the fold, y = height, z = 0 is the surface
	local function plate(x, y) return CF(0, y, ZR) * ry(x < 0 and -TILT or TILT) * CF(x / cos(rad(TILT)), 0, 0) end
	local function chev(w, high) local z = high / cos(rad(TILT)); return { { -w, ZR + z - w * FALL }, { -w, ZR - 0.1 - w * FALL }, { 0, ZR - 0.1 }, { w, ZR - 0.1 - w * FALL }, { w, ZR + z - w * FALL }, { 0, ZR + z } } end -- strip that is folded around the chest
	local ROOF = offset(CHEST, 0.06)
	local function roof(i, u, v) -- a point on one of the five slopes of the shoulders: i = side, u = along, v = 0 at the edge, 1 up at the neck
		local a, b = ROOF[i], ROOF[i % 5 + 1]
		local p = V2(a[1], a[2]):Lerp(V2(b[1], b[2]), u) * lerp(1, 0.5, v)
		return V(p.X, lerp(Y1 + 0.28, Y1 + 1.12, v), p.Y)
	end
	local FOOT = soft({ { -0.75, 3.7 }, { -2.2, 0.75 }, { -2.2, -0.75 }, { -0.75, -3.7 }, { 0.75, -3.7 }, { 2.2, -0.75 }, { 2.2, 0.75 }, { 0.75, 3.7 } }, 0.6, 3)

	-- the tin walker: Boltbot and Golden Boltbot are brothers. o = colors and extras. Gives back the head
	local function walker(s, o)
		-- feet: long six-sided pads. Legs: folded plates, from the front only as thick as a finger
		s:mesh("walker.feet", function() return pin(twin(G.move(press(FOOT, 0, 1.85, 0.36), CF(2.85, 0, 0))), V(2.8, 2.5, 0)) end, o.feet, "Paint")
		s:mesh("walker.legs", function() return twin(G.move(G.extrude(soft({ { 0, -2.45, 0 }, { 0.95, -2.45 }, { 1.45, -1.95 }, { 1.45, 1.95 }, { 0.95, 2.45 }, { 0, 2.45, 0 } }, 0.2, 2), 6.95, { up = true }), CF(2.05, 1.75, 0))) end, o.dark, "Paint")
		s:mesh("walker.inside", function() -- the inner side of the legs with a pressed panel
			return twin(G.join(bar(0.4, 6.9, 4.7, CF(1.95, 5.2, 0.1)), bar(0.3, 6.9, 0.5, CF(2.15, 5.2, 2.3)), G.move(G.frame(rect(3.3, 5.5, 0.4, 3), rect(2.94, 5.14, 0.26, 3), 0.18, { bevel = 0.05 }), CF(1.75, 5.05, 0.05) * ry(-90))))
		end, o.deep, "Smooth")
		s:mesh("walker.tabs", function() -- folded tabs on the legs and lips under the chest
			local t = { bar(2.3, 0.5, 0.7, RIGHT * CF(1.55, 8.35, -0.35)) }
			for _, y in { 2.7, 7.3 } do for _, z in { -2.42, 2.56 } do table.insert(t, bar(0.62, 0.62, 0.12, CF(2, y, z))) end end
			return twin(G.join(unpack(t)))
		end, o.dark, "Smooth")
		-- chest, shoulder roof, neck
		if o.chest then o.chest() else s:mesh("walker.chest", function() return pin(press(soft(CHEST, 0.28, 3), Y0, Y1, 0.14, 0.14), V(0, 18.5, 0)) end, o.main, "Paint") end
		s:mesh("walker.roof", function()
			local rows = {}
			for _, q in { { 1, 0.1 }, { 1, 0.28 }, { 0.5, 1.12 } } do local t = {}; for i, p in ROOF do t[i] = V(p[1] * q[1], Y1 + q[2], p[2] * q[1]) end; table.insert(rows, t) end
			return pin(G.loft(rows), V(0, Y1 - 6, 0)) -- the hidden tooth makes the box around it as high as wide: only then the studs lie flat on the slopes
		end, o.dark, "Paint", { crease = 12 })
		s:cyl(0, Y1 + 0.8, 0, 2.3, 1.2, o.neck, o.smooth or "Smooth")
		-- rivets: a bright head on a dark printed ring. The top row of the chest is bigger, that is the one to count
		local n = o.rivets
		local function rivets()
			local big, small = {}, {}
			for i = 1, n do table.insert(big, plate(i * 2 == n + 1 and 0.45 or -3.1 + 6.2 * (i - 1) / (n - 1), 16.62)) end -- never one on the fold
			if o.plain then return big, small end
			for _, x in { -3.32, -1.99, -0.66, 0.66, 1.99, 3.32 } do table.insert(small, plate(x, 9.02)) end
			for _, x in { -3.32, 3.32 } do for _, y in { 10.5, 12, 13.5, 15 } do table.insert(small, plate(x, y)) end end
			for _, q in { -1, 1 } do
				for _, z in { ZB + 0.45, ZS - 0.4 } do for _, y in { 9.02, 10.5, 12, 13.5, 15, 16.66 } do table.insert(small, CF(q * W, y, z) * ry(q * 90)) end end
				for _, z in { -1.7, 0.2 } do table.insert(small, CF(q * W, 9.02, z) * ry(q * 90)) end
				table.insert(small, CF(q * W, 16.66, 1) * ry(q * 90))
				for _, z in { -2.24, 2.24 } do for i = 0, 4 do table.insert(small, CF(q * 3.27, 2.3 + i * 1.42, z) * ry(q * (z > 0 and 45 or 135))) end end -- legs
				for _, z in { -0.75, 0.75 } do for _, y in { 2.3, 7.98 } do table.insert(small, CF(q * 3.5, y, z) * ry(q * 90)) end end
				for _, y in { 10.6, 12.2, 13.8, 15.4 } do table.insert(small, CF(q * 3.2, y, ZB) * ry(180)) end -- back
			end
			for i = -2, 2 do for _, y in { 9.02, 16.75 } do table.insert(small, CF(i * 1.6, y, ZB) * ry(180)) end end
			for i, k in { 5, 4, 3, 3, 4 } do for j = 1, k do
				local u = (j - 0.5) / k
				local p = roof(i, u, 0.24)
				table.insert(small, on(p, (roof(i, u, 0.3) - p):Cross(roof(i, u + 0.01, 0.24) - p)))
			end end
			return big, small
		end
		local kind = n .. (o.plain and "g" or "")
		s:mesh("walker.rivets" .. kind, function() local b, k = rivets(); return #k > 0 and G.join(copies(dome(0.26, 0.19, 12), b), copies(dome(0.14, 0.1, 8), k)) or copies(dome(0.26, 0.19, 12), b) end, o.metal, "Chrome")
		s:mesh("walker.rings" .. kind, function() local b, k = rivets(); local gap = G.move(G.extrude(offset(CHEST, -0.12), 0.3, { up = true }), CF(0, Y1 - 0.1, 0)); return #k > 0 and G.join(gap, copies(coin(0.35, 0.05, 14), b), copies(coin(0.215, 0.045, 10), k)) or G.join(gap, copies(coin(0.35, 0.05, 14), b)) end, INK, "Smooth")

		-- head: a round can with a tin hat, it turns a little on the neck
		local head = s:limb("Head", CF(0, 18.6, 0), o.headIdle)
		local HR = 2.1
		head:mesh("walker.head", function() return G.lathe({ { 1.5, 0.38 }, { 1.78, 0.4 }, { 1.95, 0.5 }, { 2.05, 0.66 }, { HR, 0.92 }, { HR, 3.8 } }, { n = 40 }) end, o.main, "Paint")
		head:mesh("walker.hat", function() -- pressed from one piece of tin, smooth: on something this small and round studs get smeared
			return G.lathe({ { 1.8, 3.74 }, { 2.5, 3.66 }, { 2.61, 3.69 }, { 2.64, 3.79 }, { 2.59, 3.9 }, { 2.45, 4 }, { 2.27, 4.12 }, { 2.12, 4.28 }, { 2.03, 4.48 }, { 1.98, 4.7 }, { 1.92, 4.87 }, { 1.8, 4.99 }, { 1.62, 5.05 }, { 1.4, 5.07 }, { 1.02, 5.07 }, { 0.94, 5.1 }, { 0.84, 5.2 }, { 0.68, 5.34 }, { 0.48, 5.45 }, { 0.25, 5.52 }, { 0, 5.54 } }, { n = 48 })
		end, o.hat, "Smooth")
		local function eye(q) return CF(0, 2.62, 0) * ry(q * 35) * CF(0, 0, HR - 0.03) end
		local function ear(q) return CF(q * 1.9, 2.55, 0) * rz(q * 6) end
		head:mesh("walker.rims", function() local r = out(G.lathe({ { 0.5, -0.25 }, { 0.74, -0.25 }, { 0.74, 0.02 }, { 0.69, 0.1 }, { 0.57, 0.12 }, { 0.5, 0.06 } }, { n = 28, closed = true })); return copies(r, { eye(-1), eye(1) }) end, o.rim, o.rimMat or "Chrome")
		local function glass(at, col)
			head:shCF("dome", at * CF(0, 0, 0.13) * rx(90), 1.06, 0.4, 1.06, col, "Glossy")
			head:shCF("egg", at * CF(-0.17, 0.19, 0.25) * rz(35), 0.28, 0.18, 0.12, c(255, 236, 226), "Flat")
		end
		if s.fake.eyes then -- the first robot of the tutorial has a third one in the middle of his face. A little in front of the two others, there is no room between them
			local at = CF(0, 0.28, 0.35) * eye(0)
			head:cylCF(at * CF(0, 0, -0.09) * ry(90), 1.48, 0.34, o.rim, o.rimMat or "Chrome")
			glass(at, o.eyeLeft)
		end
		if o.spark then for _, i in { 3, 5 } do -- two quick flashes, then a long rest
			head:limb("Spark" .. i, nil, "frame " .. i .. " 20 4"):mesh("walker.sparks", function() return copies(G.extrude(G.star(4, 0.3, 0.09), 0.05), { eye(-1) * CF(0, 0, 0.335) * rz(12), eye(1) * CF(0, 0, 0.335) * rz(12) }) end, o.spark, "Neon")
		end end
		for _, q in { -1, 1 } do
			glass(eye(q), q < 0 and o.eyeLeft or o.eyeRight)
			head:cylCF(ear(q) * CF(q * 0.75, 0, 0), 0.72, 1.7, o.ear, o.smooth or "Smooth")
		end
		head:mesh("walker.earDiscs", function() local t = {}; for _, q in { -1, 1 } do table.insert(t, G.move(G.lathe({ { 0.5, -0.04 }, { 0.72, 0 }, { 0.74, 0.07 }, { 0.64, 0.17 }, { 0.4, 0.23 }, { 0, 0.24 } }, { n = 24 }), ear(q) * CF(q * 1.42, 0, 0) * rz(-90 * q))) end; return G.join(unpack(t)) end, o.disc, o.discMat or "Chrome")
		head:mesh("walker.nose", function() return G.loft({ { V(-0.03, 3.2, 2), V(0.03, 3.2, 2), V(0, 3.2, 2.14) }, { V(-0.34, 1.62, 2), V(0.34, 1.62, 2), V(0, 1.62, 2.72) }, { V(-0.3, 1.55, 2), V(0.3, 1.55, 2), V(0, 1.55, 2.6) } }) end, o.nose, o.smooth or "Smooth")
		head:mesh("walker.mouth", function() return G.skin(function(p, t) local a = lerp(-0.82, 0.82, p) / HR; return V(sin(a) * HR, lerp(0.74, 1.38, t), cos(a) * HR) end, { nu = 10, nv = 1, out = 0.13, deep = 0.1 }) end, o.lip or STEEL_L, o.handMat or "Chrome")
		head:mesh("walker.print", function() -- teeth, holes in the ear discs
			local t, k = {}, {}
			for i = 0, 10 do local a = lerp(-0.64, 0.64, i / 10) / HR; table.insert(t, V(sin(a) * (HR + 0.14), 1.06 + (i % 2 == 0 and 0.13 or -0.13), cos(a) * (HR + 0.14))) end
			for _, q in { -1, 1 } do for i = 0, 4 do table.insert(k, ear(q) * CF(q * 1.42, 0, 0) * rz(-90 * q) * ry(90 * i) * CF(i == 0 and 0 or 0.4, i == 0 and 0.2 or 0.17, 0) * rz(i == 0 and 0 or -20)) end end
			return G.join(G.tube(t, 0.045, { n = 6 }), copies(G.lathe({ { 0.1, 0 }, { 0.1, 0.06 } }, { n = 8 }), k))
		end, INK, "Smooth")

		-- arms: straight or bent forward at the elbow, hands like a wrench
		local function arm(q, bent, idle)
			local a = s:limb(q < 0 and "ArmLeft" or "ArmRight", CF(q * W, 16.5, -0.6), idle)
			local mid = CF(q * 0.92, 0, 0)
			local function sleeve(pts) return function() return pin(side(G.extrude(soft(pts, 0.35, 3), 1.36, { bevel = 0.16 })), V(-q * 1.68, 0, 0)) end end
			local function hand() return side(G.extrude(wrench(), 0.95, { bevel = 0.12 })) end
			a:cylX(q * 0.12, 0, 0, 1.5, 0.5, INK, "Smooth")
			if bent then
				a:mesh("walker.bent" .. (q < 0 and "L" or "R"), sleeve({ { 1.12, 1 }, { 1.05, -1.2 }, { 0.85, -2.05 }, { 2.05, -3.55 }, { 0.75, -4.75 }, { 0.15, -4.65 }, { -1.3, -2.5 }, { -1.05, 1.2 } }), o.arm, "Paint", { at = mid })
				a:mesh("walker.hand", hand, o.hand, o.handMat or "Chrome", { at = mid * CF(0, -5.35, 2.15) * rx(-42) })
			else
				a:mesh("walker.arm" .. (q < 0 and "L" or "R"), sleeve({ { 1.12, 1.15 }, { 1.02, -5.3 }, { -1, -5.3 }, { -1.05, 1.15 } }), o.arm, "Paint", { at = mid * rx(2) })
				a:mesh("walker.hand", hand, o.hand, o.handMat or "Chrome", { at = mid * rx(2) * CF(0, -6.55, 0) })
			end
			a:mesh("walker.bolt", function() return G.lathe({ { 0.98, 0 }, { 1, 0.05 }, { 0.8, 0.18 }, { 0.56, 0.2 }, { 0.5, 0.12 }, { 0.5, 0.28 }, { 0.4, 0.4 }, { 0.2, 0.47 }, { 0, 0.49 } }, { n = 28 }) end, o.bolt or o.metal, o.handMat or "Chrome", { at = CF(q * 1.58, 0, 0) * rz(-90 * q) })
		end
		arm(-1, o.bothBent, o.armIdle[1])
		arm(1, true, o.armIdle[2])
		return head
	end

	------------------------------------------------------------------------------------------------
	-- BOLTBOT: the mascot. Teal tin walker with a red pan hat, red glass eyes, a clock and gauges on the folded chest, a key in the side
	Items.add("boltbot", { name = "Boltbot", family = "Robots", level = "Common", yaw = 18, eyes = true }, function(s) -- eyes = one more mistake, only for the tutorial
		local TEAL, DARK, DEEP, RED = c(22, 154, 148), c(10, 98, 100), c(8, 62, 68), c(168, 22, 2)
		local GLASS = c(186, 8, 12)
		walker(s, {
			main = TEAL, arm = c(12, 106, 106), dark = DARK, deep = DEEP, feet = c(210, 62, 26), neck = RED, hat = RED, ear = RED, nose = RED, metal = STEEL_L, rim = STEEL_L, disc = STEEL_L, hand = STEEL,
			rivets = s:check("count", 6, 5), eyeLeft = s:check("color", GLASS, c(226, 112, 6)), eyeRight = GLASS,
			headIdle = "turn y 7 7", armIdle = { "turn x 4 5", "turn x 4 5 sine 0.5" },
		})
		local L, R = s:turn(LEFT), s:turn(RIGHT)
		-- the fold in the middle of the chest: straight, on a fake it wanders
		local crooked = s:check("seams", false, true)
		s:mesh(crooked and "boltbot.seam.fake" or "boltbot.seam", function()
			local t = {}
			for i = 0, 8 do
				local x = crooked and lerp(-0.42, 0.42, i / 8) + (i == 4 and 0.3 or i == 5 and -0.25 or 0) or 0
				table.insert(t, V(x, lerp(8.7, 17.15, i / 8), ZR - abs(x) * FALL + 0.02))
			end
			return G.tube(t, 0.09, { n = 8 })
		end, DEEP, "Smooth")
		-- everything printed: clock and knob on the left, three gauges, slot of the lever, frame of the name plate, key hole, emblem on the back
		local BACK, KEY = CF(0, 13.1, ZB) * ry(180), CF(W, 12, -1.3) * ry(90)
		local at = { clock = LEFT * CF(-1.72, 14.7, 0), fan = RIGHT * CF(1.72, 13.9, 0), h1 = RIGHT * CF(0.98, 13, 0), h2 = RIGHT * CF(2.46, 13, 0) }
		s:mesh("boltbot.ink", function()
			local slot = G.arc(5.4, 11.9, 4, 166, 194, 8)
			for _, p in G.arc(5.4, 11.9, 3.78, 194, 166, 8) do table.insert(slot, p) end
			return G.join(G.move(Gauge.clock.ink(1.36), at.clock), G.move(Gauge.fan.ink(), at.fan), G.move(Gauge.half.ink(), at.h1), G.move(Gauge.half.ink(), at.h2), G.move(G.extrude(slot, 0.12), RIGHT),
				G.move(G.extrude(chev(2.72, 0.12), 1.5, { up = true, bevel = 0.03 }), CF(0, 9.42, 0)), G.move(coin(0.65, 0.15, 20), KEY), G.move(coin(1.25, 0.25, 28), BACK))
		end, INK, "Smooth")
		s:mesh("boltbot.paper", function()
			local arrow = G.arc(0, 0, 1.22, 100, 330, 18) -- around the key hole: turn it this way
			for _, p in G.arc(0, 0, 0.98, 330, 100, 18) do table.insert(arrow, p) end
			return G.join(G.move(Gauge.clock.paper(1.36), at.clock), G.move(Gauge.fan.paper(), at.fan), G.move(Gauge.half.paper(), at.h1), G.move(Gauge.half.paper(), at.h2),
				G.move(G.extrude(chev(2.6, 0.17), 1.26, { up = true, bevel = 0.02 }), CF(0, 9.54, 0)), G.move(coin(1.1, 0.31, 28), BACK), G.move(G.join(G.extrude(arrow, 0.1), G.extrude({ { -0.24, 1.44 }, { -0.24, 0.76 }, { 0.36, 1.06 } }, 0.1)), KEY))
		end, PAPER, "Smooth")
		s:mesh("boltbot.redprint", function() -- needles and lightning bolts
			return G.join(bar(0.09, 1.2, 0.06, at.fan * CF(0, 0, 0.22) * rz(-6) * CF(0, 1.5, 0)), bar(0.08, 0.5, 0.06, at.h1 * CF(0, 0, 0.22) * rz(48) * CF(0, 0.26, 0)), bar(0.08, 0.5, 0.06, at.h2 * CF(0, 0, 0.22) * rz(-38) * CF(0, 0.26, 0)),
				G.move(zig(0.5, 0.6, 0.08), at.clock * CF(0, 0.5, 0.2)), G.move(zig(0.4, 0.7, 0.1), RIGHT * CF(2.27, 10.17, 0.19)), G.move(zig(1.2, 1.85, 0.12), BACK * CF(0, 0, 0.31)))
		end, RED, "Smooth")
		-- clock: the long hand jumps from mark to mark
		L:part(CF(-1.72, 14.7, 0.24) * rz(-52) * CF(0, 0.3, 0), 0.13, 0.7, 0.06, INK, "Smooth")
		local tick = L:limb("ClockHand", CF(-1.72, 14.7, 0.3), "tick z 60 -60")
		tick:part(rz(-135) * CF(0, 0.38, 0), 0.08, 1.05, 0.05, INK, "Smooth")
		tick:cylZ(0, 0, 0, 0.24, 0.1, INK, "Smooth")
		-- lever in its slot, STOP above, GO below
		R:cylZ(2.02, 12.55, 0.06, 0.34, 0.14, RED, "Smooth")
		R:cylZ(2.02, 11.2, 0.06, 0.34, 0.14, c(92, 170, 214), "Gloss")
		R:text(CF(2.74, 12.56, 0.1), 1.05, 0.46, "STOP", { color = INK, stroke = false, pad = 0, font = HEAVY })
		R:text(CF(2.55, 11.2, 0.1), 0.66, 0.46, "GO", { color = INK, stroke = false, pad = 0, font = HEAVY })
		local lever = R:limb("Lever", CF(1.45, 11.9, 0.1), "turn z 5 4 shake")
		lever:box(0.35, -0.2, 0.08, 0.9, 0.4, 0.16, STEEL_D, "Smooth")
		local function hatch() return G.extrude(rect(4, 4, 0.5), 0.36, { bevel = 0.08 }) end -- plate with round corners
		lever:mesh("boltbot.hatch", hatch, c(196, 34, 8), "Smooth", { at = CF(1.02, 0, 0.18), size = V(0.31, 0.16, 0.75) })
		-- knob on the lower left
		L:cylZ(-2.45, 12.1, 0.04, 1.35, 0.2, c(176, 118, 40), "Smooth")
		-- name plate, folded around the chest: BOLT | BOT
		L:text(CF(-1.23, 10.17, 0.24), 2.6, 0.92, "BOLT", { color = c(14, 26, 74), stroke = false, pad = 0, font = HEAVY, align = Enum.TextXAlignment.Right })
		R:text(CF(1.23, 10.17, 0.24), 2.6, 0.92, s:check("label", "BOT", "B0T"), { color = c(14, 26, 74), stroke = false, pad = 0, font = HEAVY, align = Enum.TextXAlignment.Left })
		-- back: a hatch with four screws
		local back = s:turn(BACK)
		back:mesh("boltbot.hatch", hatch, DARK, "Smooth", { size = V(1.12, 1.12, 0.7) })
		back:mesh("boltbot.hatch", hatch, TEAL, "Paint", { at = CF(0, 0, 0.05) })
		s:mesh("boltbot.steel", function() -- screws of the hatch, knob on the chest, collar of the key
			local t = {}
			for _, x in { -1.6, 1.6 } do for _, y in { -1.6, 1.6 } do table.insert(t, G.move(dome(0.2, 0.13, 10), BACK * CF(x, y, 0.23))) end end
			return G.join(G.move(dome(0.43, 0.36, 18), LEFT * CF(-2.45, 12.1, 0.14)), G.move(coin(0.5, 0.2, 20), KEY), unpack(t))
		end, STEEL_L, "Chrome")
		back:mesh("boltbot.sign", function() return G.extrude(rect(3.9, 0.9, 0.2), 0.16, { bevel = 0.04 }) end, PAPER, "Smooth", { at = CF(0, -3.35, 0.02) })
		back:text(CF(0, -3.35, 0.15), 3.5, 0.6, "TIN TOY No. 1", { color = INK, stroke = false, pad = 0, font = HEAVY })
		-- the key turns back, click by click
		local key = s:limb("Key", CF(W, 12, -1.3), "tick x 24 12")
		key:cylX(1.05, 0, 0, 0.62, 2.1, STEEL_L, "Chrome")
		key:mesh("boltbot.key", wings, STEEL_L, "Chrome", { at = CF(1.75, 0, 0) })
		key:mesh("boltbot.keyface", keyface, STEEL, "Chrome", { at = CF(1.75, 0, 0) })
	end)

	------------------------------------------------------------------------------------------------
	-- GOLDEN BOLTBOT: the same tin walker in gold on a navy stand. Wire antenna in a small crown, glowing eyes in blue rings, a window with turning gears in the chest, heart key
	Items.add("goldenboltbot", { name = "Golden Boltbot", family = "Robots", level = "Legendary", yaw = 18 }, function(base)
		local GOLD, DEEP, LIGHT, NIGHT = c(222, 154, 46), c(188, 118, 20), c(236, 172, 50), c(16, 24, 70)
		local SHINE, BUFF, EDGE = c(184, 120, 8), c(188, 124, 24), c(218, 146, 26) -- polished gold: SHINE = Smooth, BUFF and EDGE (folded edges) = Gloss. LIGHT is only for rivets, on bigger parts it looks like vanilla ice cream
		local RED, SKY, EYE = c(170, 14, 14), c(20, 128, 196), c(186, 8, 12)
		local s = base:turn(CF(0, 2, 0)) -- the robot stands on the stand
		local WX, H0, H1, ZW = 2.45, 9.45, 13.45, 1.7 -- window in the chest: half width, bottom, top, back wall
		local n = s:check("count", 8, 6)
		local head = walker(s, {
			main = GOLD, arm = c(196, 128, 24), dark = DEEP, deep = c(150, 92, 16), feet = DEEP, neck = SHINE, hat = c(186, 122, 10), ear = SHINE, nose = DEEP, metal = LIGHT, bolt = SHINE, lip = SHINE, disc = RED, discMat = "Smooth", rim = SKY, rimMat = "Gloss", hand = SHINE, handMat = "Smooth",
			rivets = n, plain = true, bothBent = true, eyeLeft = s:check("color", EYE, c(226, 112, 6)), eyeRight = EYE, spark = c(200, 160, 80),
			headIdle = "turn y 7 7", armIdle = { "turn x 4 5", "turn x 4 5 sine 0.5" },
			chest = function()
				local zw = ZR - WX * FALL
				s:mesh("golden.chest", function() return pin(holed(pressRows(soft({ { -W, ZB }, { W, ZB }, { W, ZS }, { WX, zw, 0 }, { 0, ZR, 0.12 }, { -WX, zw, 0 }, { -W, ZS } }, 0.28, 3), Y0, Y1, 0.14, 0.14, { H0, H1 }), { WX, H0, H1, ZW }), V(0, 18.5, 0)) end, GOLD, "Paint")
			end,
		})
		-- polished edges: frame of the window, folds of the chest, rim of the roof, soles, trim of the stand
		s:mesh("golden.edges", function()
			local w, r = WX + 0.32, 0.085
			local t = { G.move(G.extrude(chev(w, 0.2), 0.36, { up = true, bevel = 0.05 }), CF(0, H1, 0)), G.move(G.extrude(chev(w, 0.2), 0.36, { up = true, bevel = 0.05 }), CF(0, H0 - 0.36, 0)) }
			local k = 1 / cos(rad(TILT))
			for q, at in { [-1] = LEFT, [1] = RIGHT } do
				table.insert(t, G.move(G.extrude(rect(0.36, H1 - H0 + 0.1, 0), 0.5, { bevel = 0.05 }), at * CF(q * (WX + 0.15) * k, (H0 + H1) / 2, -0.05)))
				for _, z in { ZB + 0.06, ZS } do table.insert(t, G.tube({ V(q * (W - 0.04), Y0 + 0.1, z), V(q * (W - 0.04), Y1 - 0.08, z) }, r, { n = 8 })) end
			end
			for _, y in { { Y0 + 0.1, H0 - 0.3 }, { H1 + 0.3, Y1 - 0.08 } } do table.insert(t, G.tube({ V(0, y[1], ZR), V(0, y[2], ZR) }, r, { n = 8 })) end
			local rim = {}
			for i, p in offset(CHEST, 0.08) do rim[i] = V(p[1], Y1 + 0.2, p[2]) end
			table.insert(t, G.tube(rim, 0.11, { n = 8, closed = true }))
			table.insert(t, twin(G.move(press(offset(FOOT, 0.09), 0.02, 0.34, 0.08), CF(2.85, 0, 0))))
			table.insert(t, G.move(G.frame(rect(11.96, 9.96, 1, 5), rect(11, 9, 0.6, 5), 0.22, { up = true, bevel = 0.05 }), CF(0, -0.17, 0)))
			return G.join(unpack(t))
		end, EDGE, "Gloss", { crease = 30 })
		-- behind the window: a pipe and two wheels that turn against each other
		s:box(0, H0, ZW + 0.02, WX * 2, H1 - H0, 0.1, NIGHT, "Smooth")
		s:mesh("golden.pipe", function() return G.move(G.lathe({ { 0.86, 0 }, { 0.86, 0.35 }, { 0.62, 0.45 }, { 0.62, 1.25 }, { 0.74, 1.3 }, { 0.74, 1.55 }, { 0.62, 1.6 }, { 0.62, 2.5 }, { 0.74, 2.55 }, { 0.74, 2.8 }, { 0.62, 2.85 }, { 0.62, 4 } }, { n = 20 }), CF(-1.42, H0, ZW + 0.55)) end, PAPER, "Smooth")

		local function cog(teeth, k) return function() local p = 0.09 * teeth; return G.join(G.extrude(G.gear(teeth, p + 0.13, p - 0.15), 0.34, { bevel = 0.03 }), G.move(coin(p - 0.24, 0.05, 24), CF(0, 0, 0.17))) end end
		for i, q in { { 0.98, 10.74, 12, -12, PAPER, SKY, 65 - 0.34 * 30 }, { 1.45, 12.48, 8, 8, SKY, PAPER, 0 } } do
			local g = s:limb("Gear" .. i, CF(q[1], q[2], ZW + 0.55), "spin z " .. q[4])
			g:mesh("golden.cog" .. q[3], cog(q[3]), q[5], "Smooth", { at = rz(q[7]) })
			g:cylZ(0, 0, 0.2, 0.09 * q[3] * 1.1, 0.1, q[6], "Smooth")
			g:cylZ(0, 0, 0.24, 0.42, 0.24, LIGHT, "Chrome")
		end
		-- clock with a lightning bolt and a fan gauge, like the brother has
		local clock, dial, BOX = LEFT * CF(-2, 14.94, 0), RIGHT * CF(2.08, 13.66, 0), CF(0, 13, ZB - 0.55) * ry(180) -- BOX = the control box on the back
		s:mesh("golden.ink", function() return G.join(G.move(Gauge.clock.ink(0.95), clock), G.move(Gauge.fan.ink(), dial * CF(0, 0, -0.04)),
			G.move(G.extrude(soft({ { -1.55, 0.2 }, { 1.55, 0.2 }, { 1.55, 1.2 }, { 1.05, 2.1 }, { -1.05, 2.1 }, { -1.55, 1.2 } }, 0.25, 3), 0.2), BOX)) end, NIGHT, "Smooth")
		s:mesh("golden.paper", function()
			local t = {}
			for i = -4, 4 do table.insert(t, bar(i % 4 == 0 and 0.16 or 0.09, i % 4 == 0 and 0.4 or 0.26, 0.1, BOX * CF(0, 0.45, 0.1) * rz(i * 17) * CF(0, 1.2, 0))) end
			for i = -1, 1 do table.insert(t, G.move(coin(0.3, 0.2, 14), BOX * CF(i * 0.92, -0.5, 0))) end
			return G.join(G.move(Gauge.clock.paper(0.95), clock), G.move(Gauge.fan.paper(), dial * CF(0, 0, -0.04)), unpack(t))
		end, PAPER, "Smooth")
		s:mesh("golden.redprint", function() return G.join(G.move(zig(0.4, 0.46, 0.08), clock * CF(0, 0.34, 0.2)), bar(0.09, 1.2, 0.06, dial * CF(0, 0, 0.18) * rz(8) * CF(0, 1.5, 0)), bar(0.12, 1.1, 0.1, BOX * CF(0, 0.45, 0.13) * rz(-34) * CF(0, 0.5, 0))) end, RED, "Smooth")
		s:mesh("golden.skyprint", function() local t = { G.move(G.extrude(rect(3.1, 2, 0.3), 0.2), BOX * CF(0, -1.05, 0)) }; for i = 0, 2 do table.insert(t, G.move(G.lathe({ { 0.65, 0 }, { 0.65, 0.44 } }, { n = 20 }), CF(-1.42, H0 + 0.62 + i * 1.25, ZW + 0.55))) end; return G.join(unpack(t)) end, SKY, "Smooth")
		s:part(clock * CF(0, 0, 0.24) * rz(-52) * CF(0, 0.21, 0), 0.11, 0.5, 0.06, NIGHT, "Smooth")
		local tick = s:limb("ClockHand", clock * CF(0, 0, 0.3), "tick z 60 -60")
		tick:part(rz(-135) * CF(0, 0.25, 0), 0.08, 0.72, 0.05, NIGHT, "Smooth")
		tick:cylZ(0, 0, 0, 0.22, 0.1, NIGHT, "Smooth")
		-- hat: polished brim, a small crown around the dome, wire antenna on a coil
		head:mesh("golden.crown", function()
			local rows = {}
			for i = 0, 59 do
				local a, k = 2 * pi * i / 60, abs((i % 10) - 5) / 5
				local h, q = 5.02 + 0.42 + 0.62 * k, V(sin(a), 0, cos(a))
				rows[i + 1] = { q * 1.02 + V(0, 5.02, 0), q * 1.12 + V(0, h, 0), q * 1.0 + V(0, h, 0), q * 0.9 + V(0, 5.02, 0) }
			end
			local t = { G.loft(rows, { closed = true }), G.lathe({ { 2.5, 3.67 }, { 2.62, 3.66 }, { 2.7, 3.74 }, { 2.7, 3.86 }, { 2.62, 3.93 }, { 2.5, 3.9 } }, { n = 44, closed = true }) }
			table.insert(t, G.tube({ V(0, 0.8, -2.08), V(0, 3.68, -2.08) }, 0.09, { n = 8 })) -- folded seam on the back of the head
			return G.join(unpack(t))
		end, EDGE, "Gloss", { crease = 30 })
		head:mesh("golden.vents", function() -- two grilles beside it
			local t = {}
			for _, q in { -1, 1 } do for i = 0, 3 do table.insert(t, G.skin(function(p, k) local a = rad(180 + q * lerp(12, 38, p)); return V(sin(a) * 2.1, lerp(1.32, 1.62, k) + i * 0.52, cos(a) * 2.1) end, { nu = 5, nv = 1, out = 0.05, deep = 0.1 })) end end
			return G.join(unpack(t))
		end, NIGHT, "Smooth")
		head:mesh("golden.gems", function() local t = {}; for i = 0, 5 do table.insert(t, ry(60 * i + 30) * CF(0, 5.26, 1.03)) end; return copies(dome(0.15, 0.12, 8), t) end, RED, "Gloss")
		local wire = head:limb("Antenna", CF(0, 5.4, 0), "turn z 4 2.6")
		wire:mesh("golden.antenna", function()
			local coil, loop, r = {}, { V(0, 1.2, 0), V(0, 1.5, 0), V(0, 1.72, 0) }, 0.075
			for i = 0, 112 do local a, k = 2 * pi * i / 16, i / 112; local w = lerp(0.72, 0.24, k); table.insert(coil, V(cos(a) * w, lerp(0.05, 1.3, k), sin(a) * w)) end
			for i = 0, 32 do local a = rad(-90 + 356 * i / 32); table.insert(loop, V(cos(a) * 1.08, 3.05 + sin(a) * 1.3, i / 32 * 0.12)) end
			return G.join(G.tube(coil, r, { n = 6 }), G.tube(loop, 0.12, { n = 8 }))
		end, BUFF, "Gloss")
		-- back: control box with a dial and three switches
		s:mesh("golden.box", function() return G.extrude(soft({ { -2, -2.5 }, { 2, -2.5 }, { 2, 1.4 }, { 1.4, 2.5 }, { -1.4, 2.5 }, { -2, 1.4 } }, 0.35, 3), 1.1, { bevel = 0.16 }) end, DEEP, "Paint", { at = BOX * CF(0, 0, -0.5) })
		for i = -1, 1 do s:part(BOX * CF(i * 0.92, -1.4, 0.2) * rx(-14), 0.42, 0.95, 0.3, LIGHT, "Chrome") end
		-- key
		s:cylX(W, 12, -1.3, 1.3, 0.3, NIGHT, "Smooth")
		s:cylX(W + 0.15, 12, -1.3, 0.95, 0.24, BUFF, "Gloss")
		local key = s:limb("Key", CF(W, 12, -1.3), "tick x 24 12")
		key:cylX(1, 0, 0, 0.6, 2, BUFF, "Gloss")
		key:shCF("heart", CF(2.75, 0, 0) * rz(-90), 3.3, 3, 0.42, BUFF, "Gloss")
		key:shCF("heart", CF(2.78, 0, 0) * rz(-90), 2.5, 2.26, 0.54, SHINE, "Smooth")
		-- stand with the name
		base:mesh("golden.stand", function() return press(rect(12, 10, 1, 5), 0, 2, 0.12, 0.12) end, NIGHT, "Paint")
		base:box(0, 0.24, 4.95, 7.56, 1.56, 0.22, EDGE, "Gloss")
		base:box(0, 0.42, 5.05, 7.2, 1.2, 0.14, PAPER, "Smooth")
		base:text(CF(0, 1.02, 5.15), 6.9, 1, s:check("label", "BOLTBOT GOLD", "BOLTBOT G0LD"), { color = NIGHT, stroke = false, pad = 0, font = HEAVY })
		-- a fake is only painted: dull brush marks, the teal tin shines through
		if s:check("seams", false, true) then
			local WORN = { { LEFT, -3.36, 11.7, 81, 2.6 }, { LEFT, -0.64, 15.05, 84, 1.5 }, { RIGHT, 0.64, 14.95, 97, 1.6 }, { RIGHT, 3.36, 11.5, 98, 2.8 } } -- plate, x, y, turned by, length
			s:mesh("golden.worn", function()
				local t = {}
				for i, q in WORN do
					local l, m = q[5] / 2 + 0.2, i % 2 == 0 and -1 or 1
					t[i] = G.move(G.extrude(soft({ { -l, -0.05 }, { -l * 0.7, -0.32 }, { -l * 0.2, -0.24 }, { l * 0.3, -0.42 }, { l * 0.8, -0.22 }, { l, 0.12 }, { l * 0.55, 0.34 }, { l * 0.1, 0.24 }, { -l * 0.4, 0.42 }, { -l * 0.85, 0.18 } }, 0.16, 2), 0.08), q[1] * CF(q[2], q[3], 0) * rz(q[4] + (m < 0 and 180 or 0)))
				end
				return G.join(unpack(t))
			end, c(146, 98, 34), "Smooth")
			s:mesh("golden.streaks", function() -- each scratch is pointed at both ends
				local t = {}
				for i, q in WORN do for k, b in { { -0.24, 0.42, 0.22, 0.05 }, { -0.1, 0.95, -0.03, 0.055 }, { 0.05, 0.62, 0.14, 0.06 }, { 0.17, 0.7, -0.14, 0.05 }, { 0.28, 0.3, -0.3, 0.04 } } do
					local l, w = q[5] * b[2] / 2, b[4]
					table.insert(t, G.move(G.extrude({ { -l, 0 }, { -l * 0.5, -w }, { l * 0.6, -w * 0.8 }, { l, 0.03 }, { l * 0.3, w }, { -l * 0.7, w * 0.8 } }, 0.16), q[1] * CF(q[2], q[3], 0) * rz(q[4] + (i % 2 == 0 and 180 or 0) + (k - 3) * 2.5) * CF(b[3] * q[5], b[1], 0)))
				end end
				return G.join(unpack(t))
			end, c(30, 104, 100), "Smooth")
		end
	end)

	------------------------------------------------------------------------------------------------
	-- a body along Z from lines read off photos: { y0 = lower edge, y1 = upper edge, w = width, sq = 2 oval .. 8 box, top / low = width of roof / floor, mid = height of the widest place }
	-- every line is { { z, value }, ... } or a number. at(z, a) = point on the skin, a = degrees around it: 0 right, 90 top, 180 left, 270 bottom
	local function trunk(l)
		local f = {}
		for k, v in l do f[k] = type(v) == "number" and function() return v end or G.curve(v) end
		local B, sign = {}, math.sign
		function B.at(z, a, grow)
			local e, g = 2 / f.sq(z), grow or 0
			local u, v = cos(rad(a)), sin(rad(a))
			u, v = sign(u) * abs(u) ^ e, sign(v) * abs(v) ^ e
			local y0, y1 = f.y0(z) - g, f.y1(z) + g
			local m = lerp(y0, y1, f.mid and f.mid(z) or 0.5)
			if v > 0 and f.top then u *= lerp(1, f.top(z), v) elseif v < 0 and f.low then u *= lerp(1, f.low(z), -v) end
			return V(u * (f.w(z) / 2 + g), v >= 0 and lerp(m, y1, v) or lerp(m, y0, -v), z)
		end
		function B.mid(p) return V(0, lerp(f.y0(p.Z), f.y1(p.Z), f.mid and f.mid(p.Z) or 0.5), p.Z) end
		function B.mesh(zs, n, grow) local rows = {}; for i, z in zs do rows[i] = {}; for k = 1, n do rows[i][k] = B.at(z, 360 * (k - 1) / n, grow) end end; return G.loft(rows) end
		function B.angle(z, y) -- the angle on the right side where the skin reaches the height y
			local y0, y1 = f.y0(z), f.y1(z)
			local m = lerp(y0, y1, f.mid and f.mid(z) or 0.5)
			local v = y > m and (y - m) / (y1 - m) or (m - y) / (m - y0)
			return (y > m and 1 or -1) * deg(asin(min(1, v) ^ (f.sq(z) / 2)))
		end
		-- a thin panel on it. fn(p, t) gives back z, a
		function B.panel(fn, o) o.mid = B.mid; return G.skin(function(p, t) return B.at(fn(p, t)) end, o) end
		return B
	end

	-- AIBARK: robot puppy of 1999. Round helmet head with a dark visor, floppy ears with grooves, dome shoulders, tube legs with disc knees, antenna tail
	Items.add("aibark", { name = "Aibark", family = "Robots", level = "Rare", yaw = 36 }, function(s)
		local SILVER, CAST, LIGHT, DARK, JOINT, GLASS = c(170, 158, 137), c(130, 121, 105), c(166, 156, 138), c(54, 52, 54), c(88, 85, 82), c(20, 22, 32) -- one warm silver: SILVER with studs, CAST = the same metal smooth (Gloss), because smooth metal looks brighter and bluer
		local NAVY, RUBBER, POLISH = c(22, 26, 48), c(68, 65, 64), c(146, 137, 120) -- POLISH = knee discs and tail (Gloss)
		-- body: chest, shoulder ring, slim waist, big hip shell. Every shell is a little bigger than the one it sits on
		local waist = trunk({ y0 = 5.3, y1 = 12.15, w = { { -3.2, 6.4 }, { 0, 5.9 }, { 3, 6.4 } }, sq = 3.2, mid = 0.5, top = 0.86, low = 0.8 })
		local hips = trunk({ y0 = { { -8, 6 }, { -7.6, 5.4 }, { -6.6, 4.95 }, { -4, 4.8 }, { -2.9, 5 }, { -2.7, 5.15 } }, y1 = { { -8, 11.6 }, { -7.6, 12.2 }, { -6.6, 12.65 }, { -4, 12.8 }, { -2.9, 12.6 }, { -2.7, 12.45 } },
			w = { { -8, 5.6 }, { -7.6, 6.5 }, { -6.6, 7.1 }, { -4, 7.2 }, { -2.9, 7 }, { -2.7, 6.7 } }, sq = 3.6, mid = 0.48, top = 0.84, low = 0.82 })
		local ring = trunk({ y0 = { { 2.3, 5 }, { 2.6, 4.75 }, { 4.4, 4.7 }, { 4.8, 4.95 } }, y1 = { { 2.3, 12.45 }, { 2.6, 12.65 }, { 4.4, 12.5 }, { 4.8, 12.2 } }, w = { { 2.3, 6.8 }, { 2.6, 7.2 }, { 4.4, 7.2 }, { 4.8, 6.8 } }, sq = 3.4, mid = 0.48, top = 0.84, low = 0.82 })
		local chest = trunk({ y0 = { { 4.6, 5.1 }, { 5.8, 5.2 }, { 6.6, 5.45 }, { 7, 5.9 } }, y1 = { { 4.6, 12 }, { 5.8, 11.6 }, { 6.6, 11.1 }, { 7, 10.6 } }, w = { { 4.6, 6.8 }, { 5.8, 6.7 }, { 6.6, 6.3 }, { 7, 5.7 } }, sq = 4.4, mid = 0.46, top = 0.86, low = 0.82 })
		s:mesh("aibark.waist", function() return waist.mesh({ -3.2, -2, -1, 0, 1, 2, 3 }, 32) end, SILVER, "Paint")
		s:mesh("aibark.hips", function() return hips.mesh({ -8, -7.85, -7.6, -7.2, -6.6, -5.4, -4, -2.9, -2.7 }, 28) end, SILVER, "Paint")
		s:mesh("aibark.ring", function() return ring.mesh({ 2.3, 2.6, 3.5, 4.4, 4.8 }, 28) end, SILVER, "Paint")
		s:mesh("aibark.chest", function() return chest.mesh({ 4.6, 5.2, 5.8, 6.2, 6.6, 6.82, 7 }, 32) end, SILVER, "Paint")
		s:mesh("aibark.gaps", function() -- dark gaps between the shells, slots in the rear wall, grille on the back
			local t = { waist.mesh({ -2.72, -2.52 }, 32, 0.05), waist.mesh({ 2.12, 2.32 }, 32, 0.05), chest.mesh({ 4.78, 4.96 }, 32, 0.05) }
			for _, q in { -1, 1 } do for i = 0, 4 do table.insert(t, bar(1.7, 0.24, 0.2, CF(q * 1.35, 7.5 + i * 0.56, -7.96) * rz(q * 12))) end end
			for _, q in { -1, 1 } do table.insert(t, chest.panel(function(p, k) return lerp(5.02, 6.9, p), (q > 0 and 0 or 180) + q * lerp(-31, -28.5, k) end, { nu = 8, nv = 1, out = 0.03, deep = 0.1 })) end
			return G.join(unpack(t))
		end, DARK, "Smooth")
		-- the legs sit in raised shells: a round plate on each hip, on each shoulder a wide band that runs from the belly around the leg and up to the spine
		s:mesh("aibark.hipplates", function()
			local p = G.extrude(soft({ { -7.75, 6.2 }, { -6.9, 5.1 }, { -3.3, 5.1 }, { -2.45, 6.4 }, { -2.45, 10.3 }, { -3.5, 11.9 }, { -6.3, 12 }, { -7.75, 10.6 } }, 0.9, 4), 1.4, { bevel = 0.16 })
			return G.join(G.move(side(p), CF(3.2, 0, 0)), G.move(side(p), CF(-3.2, 0, 0)))
		end, SILVER, "Paint")
		s:mesh("aibark.bands", function()
			local shoulder = trunk({ y0 = 4.65, y1 = { { -1, 12.7 }, { 4, 12.7 }, { 7.4, 11.8 } }, w = { { -1, 7 }, { 2, 7.4 }, { 5, 7.4 }, { 7.4, 6.9 } }, sq = 3.4, mid = 0.48, top = 0.86, low = 0.82 })
			local function line(pts) local z, a = {}, {}; for i, p in pts do z[i], a[i] = { i, p[1] }, { i, p[2] } end; return G.curve(z), G.curve(a) end
			local z0, a0 = line({ { 4.2, -62 }, { 5, -40 }, { 5.7, -14 }, { 5.95, 3 }, { 5.55, 14 }, { 4.7, 23 }, { 3.4, 27 }, { 1.9, 33 }, { 0.2, 42 } }) -- edge around the leg: z, degrees
			local z1, a1 = line({ { 5.4, -62 }, { 6.3, -40 }, { 6.95, -14 }, { 7.15, 3 }, { 6.95, 18 }, { 6.1, 34 }, { 4.7, 48 }, { 2.5, 56 }, { 0, 58 } }) -- outer edge
			local function at(p, k) local i = 1 + p * 8; return lerp(z0(i), z1(i), k), lerp(a0(i), a1(i), k) end
			return twin(G.join(
				shoulder.panel(at, { nu = 22, nv = 3, out = 0.08, deep = 0.9 }),
				shoulder.panel(function(p, k) return at(lerp(0.012, 0.988, p), lerp(0.09, 0.91, k)) end, { nu = 22, nv = 3, out = 0.18, deep = 0.05 }),
				waist.panel(function(p, k) return lerp(-2.5, 1.6, p), lerp(37, 63, k) end, { nu = 3, nv = 4, out = 0.07, deep = 0.1 }), -- smooth shoulders of the back
				hips.panel(function(p, k) return lerp(-7.2, -2.8, p), lerp(40, 63, k) end, { nu = 5, nv = 4, out = 0.06, deep = 0.1 }),
				hips.panel(function(p, k) return lerp(-7.98, -7, k), lerp(-90, 90, p) end, { nu = 14, nv = 3, out = 0.05, deep = 0.1 }), -- round edges of the rear wall and of the chest
				chest.panel(function(p, k) return lerp(5.9, 6.98, k), lerp(-90, 90, p) end, { nu = 14, nv = 3, out = 0.05, deep = 0.1 })
			))
		end, CAST, "Gloss")
		s:mesh("aibark.sockets", function()
			local t = {}
			for _, q in { -1, 1 } do for _, p in { { 3.8, 8.85, 3.6 }, { -5.1, 8.5, 3.85 } } do table.insert(t, G.move(G.lathe({ { 1.85, -0.6 }, { 1.85, 0 }, { 1.72, 0.12 }, { 0, 0.12 } }, { n = 22 }), CF(q * p[3], p[2], p[1]) * rz(-90 * q))) end end
			return G.join(unpack(t))
		end, JOINT, "Smooth")
		-- gold plate with the round button and a bone on it
		s:mesh("aibark.plate", function() return G.extrude(soft({ { -1.15, -0.9 }, { -0.75, -1.65 }, { 0.75, -1.65 }, { 1.15, -0.9 }, { 1.15, 0.9 }, { 0.75, 1.65 }, { -0.75, 1.65 }, { -1.15, 0.9 } }, 0.42, 4), 0.34, { bevel = 0.08 }) end, s:check("color", c(204, 146, 56), c(114, 107, 97)), "Chrome", { at = CF(0, 7.55, 7.08) })
		s:mesh("aibark.button", function() return G.join(G.move(out(G.lathe({ { 0.6, 0 }, { 0.86, 0 }, { 0.86, 0.14 }, { 0.78, 0.22 }, { 0.66, 0.22 }, { 0.6, 0.12 } }, { n = 24, closed = true })), CF(0, 7.85, 7.22)), G.move(coin(0.17, 0.08, 12), CF(0, 6.42, 7.24))) end, DARK, "Smooth")
		s:mesh("aibark.push", function() return G.move(out(G.lathe({ { 0.62, 0 }, { 0.62, 0.12 }, { 0.5, 0.2 }, { 0, 0.24 } }, { n = 28 })), CF(0, 7.85, 7.22)) end, LIGHT, "Gloss")
		s:mesh("aibark.bone", function()
			local t = { bar(0.62, 0.17, 0.06, CF(0, 0, 0)) }
			for _, x in { -0.3, 0.3 } do for _, y in { -0.1, 0.1 } do table.insert(t, G.move(G.extrude(G.circle(0.125, 12), 0.06), CF(x, y, 0))) end end
			return G.move(G.join(unpack(t)), CF(0, 7.85, 7.46) * rz(28))
		end, NAVY, "Smooth")
		-- spine: grille behind the neck, wedge that carries the tail
		s:mesh("aibark.spine", function() return G.extrude(soft({ { -1.95, 2.6 }, { -1.95, -7 }, { 1.95, -7 }, { 1.95, 2.6 } }, 0.5, 4), 1.1, { up = true, bevel = 0.16 }) end, c(142, 134, 119), "Smooth", { at = CF(0, 11.95, 0) })
		s:mesh("aibark.grille", function() local t = {}; for i = 0, 6 do for _, x in { -1.06, 0, 1.06 } do table.insert(t, bar(0.86, 0.1, 0.26, CF(x, 13.03, 2 - i * 0.58))) end end; return G.join(unpack(t)) end, DARK, "Smooth")
		s:mesh("aibark.wedge", function()
			local function row(w, z0, z1, y) return { V(-w, y, z1), V(w, y, z1), V(w, y, z0), V(-w, y, z0) } end
			return G.loft({ row(1.75, -7.3, -2.3, 12.6), row(1.7, -7.25, -2.4, 13.05), row(1.1, -7, -4.1, 14.35), row(1, -6.9, -4.3, 14.42) })
		end, CAST, "Gloss")
		s:mesh("aibark.inset", function() return G.move(G.extrude(rect(1.3, 1.7, 0.2), 0.12, { bevel = 0.03 }), CFrame.lookAt(V(0, 13.74, -3.24), V(0, 13.74, -3.24) - V(0, 1.7, 1.3), Vector3.yAxis)) end, LIGHT, "Chrome")
		-- the name on both flanks
		local word = s:check("label", "AIBARK", "AIBRAK")
		for _, q in { -1, 1 } do
			local at = CF(q * 3, 8.6, -0.36) * ry(q * 90)
			s:mesh("aibark.nameplate", function() return G.extrude(rect(3.95, 1.4, 0.4), 0.3, { bevel = 0.06 }) end, c(190, 184, 170), "Smooth", { at = at })
			s:text(at * CF(0, 0, 0.2), 3.6, 1.15, word, { color = NAVY, stroke = false, pad = 0, font = HEAVY })
		end
		-- legs: dome cap, tube, disc knee, lower leg with paw and three rubber toes
		local toes = s:check("count", 3, 2)
		local KY = 4.35
		for _, l in { { -1, 3.9, 14 }, { 1, 3.9, 14 }, { -1, -5, 22 }, { 1, -5, 22 } } do
			local q, z = l[1], l[2]
			local hip = CF(q * 4.3, KY + 4.7 * cos(rad(l[3])), z) * rx(l[3])
			local knee = CF(q * 4.3, KY, z - 4.7 * sin(rad(l[3])))
			s:mesh("aibark.cap", function() -- a shell that is open at the back: the dark joint shows
				return G.lathe({ { 1.68, -0.75 }, { 1.68, 0 }, { 1.6, 0.48 }, { 1.38, 0.94 }, { 1.04, 1.3 }, { 0.62, 1.53 }, { 0.03, 1.64 }, { 0.03, 1.44 }, { 0.92, 1.12 }, { 1.4, 0.42 }, { 1.48, 0 }, { 1.48, -0.75 } }, { n = 22, arc = 258, from = -129, closed = true })
			end, CAST, "Gloss", { at = hip * CF(0, 0.02, 0) * rx(10) * ry(q * -50) })
			s:mesh("aibark.joint", function() -- drum with three ribs, pin down into the leg
				local t = { G.move(G.lathe({ { 1.12, -1.08 }, { 1.12, 1.08 } }, { n = 14 }), rz(90)), G.lathe({ { 1.3, -1.35 }, { 1.3, -0.2 } }, { n = 14 }) }
				for i = -1, 1 do table.insert(t, G.move(G.lathe({ { 1.29, -0.19 }, { 1.29, 0.19 } }, { n = 16 }), CF(i * 0.72, 0, 0) * rz(90))) end -- no corner further out than 1.6, or it shows through the cap
				return G.join(unpack(t))
			end, RUBBER, "Smooth", { at = hip })
			s:mesh("aibark.tube", function() -- rounded square: the studs stay whole on its four sides
				local rows = {}
				for i, r in { { -3.86, 1.2 }, { -3.8, 1.42 }, { -3.66, 1.5 }, { -3.3, 1.5 }, { -3.2, 1.4 }, { -1.15, 1.4 }, { -1.05, 1.28 } } do
					rows[i] = {}
					for k = 1, 24 do local a = 2 * pi * (k - 1) / 24; local u, v = cos(a), sin(a); rows[i][k] = V(math.sign(u) * abs(u) ^ 0.7 * r[2], r[1], math.sign(v) * abs(v) ^ 0.7 * r[2]) end
				end
				return G.loft(rows)
			end, SILVER, "Paint", { at = hip })
			s:mesh("aibark.lower", function()
				local rows = {}
				for i, r in { { 0.1, 0, 1.9, 1.8 }, { -0.8, 0.12, 2.5, 2.4 }, { -2, 0.42, 2.6, 2.5 }, { -3.1, 0.8, 2.56, 2.4 }, { -3.5, 1, 2.3, 2 } } do -- height, forward, width, depth
					rows[i] = {}
					for k = 1, 20 do local a = 2 * pi * (k - 1) / 20; local u, v = cos(a), sin(a); rows[i][k] = V(math.sign(u) * abs(u) ^ 0.55 * r[3] / 2, r[1], r[2] + math.sign(v) * abs(v) ^ 0.7 * r[4] / 2) end
				end
				local paw = trunk({ y0 = -4.2, y1 = { { -0.6, -3 }, { 0.6, -2.72 }, { 1.7, -2.85 }, { 2.4, -3.2 }, { 2.6, -3.5 } }, w = { { -0.6, 2.2 }, { 0, 2.65 }, { 2.2, 2.7 }, { 2.6, 2.5 } }, sq = 4, mid = 0.35, top = 0.86, low = 0.95 })
				return G.join(G.loft(rows), paw.mesh({ -0.6, -0.3, 0.6, 1.6, 2.2, 2.6 }, 22))
			end, SILVER, "Paint", { at = knee })
			local n = q == 1 and z > 0 and toes or 3
			s:mesh("aibark.toes" .. n, function() -- toes, sole, gear in the knee
				local t = { G.move(G.extrude(rect(2.5, 3, 0.6), 0.3, { up = true }), CF(0, -KY, 0.95)), G.move(G.extrude(G.gear(16, 0.92, 0.8), 1.1), ry(90)) }
				local rows = {}
				for i, r in { { -0.85, 0.5, 0.55 }, { -0.4, 0.95, 0.95 }, { 0.2, 1, 1 }, { 0.6, 0.86, 0.8 }, { 0.85, 0.45, 0.4 } } do rows[i] = {}; for k = 1, 10 do local a = 2 * pi * (k - 1) / 10; local u, v = cos(a), sin(a); rows[i][k] = V(math.sign(u) * abs(u) ^ 0.7 * 0.4 * r[2], math.sign(v) * abs(v) ^ 0.7 * 0.68 * r[3], r[1]) end end
				local toe = G.loft(rows)
				for i = 1, n do table.insert(t, G.move(toe, CF(n == 3 and (i - 2) * 0.9 or (i - 1.5) * 1.15, -KY + 0.68, 2.55))) end
				return G.join(unpack(t))
			end, RUBBER, "Smooth", { at = knee })
			s:mesh("aibark.knee", function() local t = {}; for _, x in { -0.95, 0.95 } do table.insert(t, G.move(G.lathe({ { 0.9, -0.4 }, { 1.02, -0.3 }, { 1.02, 0.3 }, { 0.9, 0.4 }, { 0.72, 0.4 }, { 0.7, 0.32 }, { 0, 0.32 } }, { n = 18 }), CF(x, 0, 0) * rz(x > 0 and -90 or 90))) end; return G.join(unpack(t)) end, POLISH, "Gloss", { at = knee })
			s:mesh("aibark.slot", function() return G.join(bar(0.12, 0.2, 0.95, CF(1.29, 0, 0)), bar(0.12, 0.2, 0.95, CF(-1.29, 0, 0))) end, DARK, "Smooth", { at = knee })
		end
		-- neck and head. The head is drawn level and then looks down a little
		s:cylCF(CF(0, 12.3, 4) * rx(20) * rz(90), 2.9, 1.8, JOINT, "Smooth")
		s:cylCF(CF(0, 12.1, 3.92) * rx(20) * rz(90), 3.5, 0.5, POLISH, "Gloss")
		local limb = s:limb("Head", CF(0, 12.8, 4.2), "turn z 5 6")
		local head = limb:turn(rx(13))
		local skull = trunk({
			y0 = { { -3.3, 1.1 }, { -2.9, 0.6 }, { -2, 0.2 }, { 0, 0 }, { 5, 0 }, { 7.4, 0.1 }, { 8.6, 0.3 } },
			y1 = { { -3.3, 6 }, { -3, 6.8 }, { -2.3, 7.75 }, { -1.2, 8.5 }, { 0.3, 8.9 }, { 1.8, 8.8 }, { 3.4, 8.05 }, { 5, 6.95 }, { 6.6, 5.85 }, { 7.9, 4.85 }, { 8.6, 4.35 } },
			w = { { -3.3, 6.4 }, { -3, 7.2 }, { -2, 8.1 }, { -0.5, 8.7 }, { 1.5, 8.8 }, { 3.5, 8.4 }, { 5.5, 7.4 }, { 7.4, 6.1 }, { 8.4, 5.5 }, { 8.6, 5.4 } },
			sq = { { -3.3, 3.4 }, { 0, 3.8 }, { 5, 4.4 }, { 8.6, 5 } }, mid = { { -3.3, 0.46 }, { 2, 0.42 }, { 6, 0.32 }, { 8.6, 0.24 } },
			top = { { -3.3, 0.88 }, { 2, 0.9 }, { 8.6, 0.8 } }, low = { { -3.3, 0.84 }, { 4, 0.9 }, { 8.6, 0.98 } },
		})
		head:mesh("aibark.head", function() return skull.mesh({ -3.3, -3.18, -3, -2.6, -2, -1.2, 0, 1, 2, 3, 4, 5, 6, 7, 7.8, 8.4, 8.6 }, 36) end, SILVER, "Paint")
		head:mesh("aibark.helmet", function() -- smooth cap with a rolled edge, smooth strips along the lower edges of the head, flat nose plate
			local function cap(p, t) local q = 2 * p - 1; local z = lerp(-2.35, 2.2 - 0.5 * q * q, t); local a = skull.angle(z, 6.9); return z, lerp(a, 180 - a, p) end
			local rim = {}
			local function edge(p, t) local z, a = cap(p, t); table.insert(rim, skull.at(z, a, 0.1)) end
			for i = 0, 19 do edge(i / 20, 1) end
			for i = 0, 5 do edge(1, 1 - i / 6) end
			for i = 0, 19 do edge(1 - i / 20, 0) end
			for i = 0, 5 do edge(0, i / 6) end
			return G.join(skull.panel(cap, { nu = 20, nv = 7, out = 0.16, deep = 0.3 }), G.tube(rim, 0.11, { n = 5, closed = true }),
				twin(skull.panel(function(p, t) return lerp(-3.27, 8.45, p ^ 1.25), lerp(-68, -37, t) end, { nu = 16, nv = 3, out = 0.07, deep = 0.1 })),
				skull.panel(function(p, t) return lerp(7.74, 8.6, t), lerp(-38, 218, p) end, { nu = 24, nv = 2, out = 0.07, deep = 0.1 }), -- the band that ends in the nose
				G.move(G.extrude(soft({ { -2.68, 0.22, 0.12 }, { 2.68, 0.22, 0.12 }, { 2.66, 1.6, 0.6 }, { 2.2, 4.46, 0.8 }, { -2.2, 4.46, 0.8 }, { -2.66, 1.6, 0.6 } }, 0.3, 4), 0.34, { bevel = 0.1 }), CF(0, 0, 8.6)))
		end, CAST, "Gloss")
		head:mesh("aibark.visor", function() -- with a round edge
			local function glass(p, t)
				local q, k = 2 * p - 1, max(0, (t - 0.72) / 0.28)
				local z = lerp(2.55 - 0.5 * q * q, 7.78, t)
				return z, 90 - q * (90 - skull.angle(z, lerp(5.35, 3.6, t))) * (1 - 0.48 * (1 - sqrt(max(0, 1 - k * k))))
			end
			local rim = {}
			local function edge(p, t) local z, a = glass(p, t); table.insert(rim, skull.at(z, a, 0.05)) end
			for i = 0, 11 do edge(0, i / 12) end
			for i = 0, 9 do edge(i / 10, 1) end
			for i = 0, 11 do edge(1, 1 - i / 12) end
			for i = 0, 15 do edge(1 - i / 16, 0) end
			return G.join(skull.panel(glass, { nu = 20, nv = 14, out = 0.08, deep = 0.3 }), G.tube(rim, 0.09, { n = 5, closed = true }))
		end, GLASS, "Gloss", { reflect = 0 })
		head:mesh("aibark.dark", function() -- slit above the visor, vents in the back of the head, plate around the camera
			local t = { skull.panel(function(p, k) local q = 2 * p - 1; local z = lerp(2.2, 2.62, k) - 0.5 * q * q; return z, 90 - q * (90 - skull.angle(z, 5.5)) end, { nu = 24, nv = 1, out = 0.03, deep = 0.1 }), G.move(G.extrude(rect(2.7, 1.9, 0.45), 0.2, { bevel = 0.05 }), CF(0, 2.25, 8.74)) }
			for _, q in { -1, 1 } do for i = 0, 3 do table.insert(t, bar(1.9, 0.26, 0.2, CF(q * 1.45, 2.6 + i * 0.62, -3.27))) end end
			for _, y in { { 0.34, 1.32 }, { 3.18, 4.34 } } do table.insert(t, bar(0.07, y[2] - y[1], 0.1, CF(0, (y[1] + y[2]) / 2, 8.73))) end -- the nose is pressed from two halves
			return G.join(unpack(t))
		end, DARK, "Smooth")
		head:mesh("aibark.frame", function() return G.move(G.frame(rect(2.1, 1.35, 0.3), rect(1.7, 0.95, 0.18), 0.16, { bevel = 0.04 }), CF(0, 2.25, 8.86)) end, LIGHT, "Chrome")
		local function lamp() return dome(1, 0.18, 20) end
		head:mesh("aibark.lamp", lamp, c(30, 62, 128), "Gloss", { at = CF(0, 2.25, 8.82), size = V(0.4, 0.4, 1.2) })
		head:mesh("aibark.jaw", function() return trunk({ y0 = { { 1.6, -0.3 }, { 4, -0.72 }, { 7, -0.55 }, { 7.8, -0.1 } }, y1 = { { 1.6, 0.4 }, { 7, 0.4 }, { 7.8, 0.7 } }, w = { { 1.6, 5.4 }, { 7, 4.5 }, { 7.8, 3.6 } }, sq = 4, mid = 0.6, top = 1, low = 0.8 }).mesh({ 1.6, 2.6, 4, 6, 7, 7.5, 7.8 }, 24) end, JOINT, "Smooth")
		-- two soft lights behind the visor. To blink, two lids in the color of the glass come up through it: happy closed eyes
		local look, way = {}, Vector3.zero
		for _, q in { -1, 1 } do
			local a = 90 - q * 18
			local n = (skull.at(5.7, a) - skull.at(5.5, a)):Cross(skull.at(5.6, a - 1) - skull.at(5.6, a + 1))
			n = n.Unit * math.sign(n.Y)
			look[q], way = on(skull.at(5.6, a, 0.05), n), way + n
		end
		way = way.Unit
		local eyes = limb:limb("Eyes", nil, "glow 0.88 4"):turn(rx(13))
		local lids = limb:limb("Lids", rx(13), string.format("slide 0,%.3f,%.3f 0.55 4 pulse 0.5", way.Y, way.Z))
		for _, q in { -1, 1 } do
			eyes:mesh("aibark.lamp", lamp, c(62, 92, 148), "Neon", { at = look[q], size = V(0.74, 0.84, 0.6) })
			head:mesh("aibark.lamp", lamp, c(236, 240, 244), "Smooth", { at = look[q] * CF(-0.28, 0.34, 0.06), size = V(0.2, 0.22, 0.3) })
			lids:mesh("aibark.lamp", lamp, GLASS, "Gloss", { at = look[q] * CF(0, 0, -0.48), size = V(0.86, 0.96, 1), reflect = 0 })
			lids:mesh("aibark.smile", function() local t = {}; for i = 0, 10 do local a = rad(18 + 144 * i / 10); t[i + 1] = V(cos(a) * 0.56, sin(a) * 0.5 - 0.22, 0) end; return G.tube(t, 0.075, { n = 6 }) end, c(62, 92, 148), "Neon", { at = look[q] * CF(0, 0, -0.32) })
		end
		-- floppy ears on a round joint: three grooves, screw, dark rubber on the inside
		local crooked = s:check("seams", false, true)
		local half = G.curve({ { -6.9, 0.3 }, { -6.7, 0.95 }, { -6.1, 1.6 }, { -5, 1.95 }, { -3.6, 1.86 }, { -1.6, 1.52 }, { 0, 1.3 }, { 0.6, 1.14 }, { 1.05, 0.75 }, { 1.28, 0.25 } })
		local function flap(d) local t, ys = {}, { 1.28, 1.05, 0.6, 0, -0.8, -1.6, -2.6, -3.6, -4.4, -5, -5.6, -6.1, -6.45, -6.7, -6.9 }; for _, y in ys do table.insert(t, { half(y) - d, y - (y < -6 and -d or y > 0.9 and d or 0) }) end; for i = #ys, 1, -1 do local y = ys[i]; table.insert(t, { -half(y) + d, y - (y < -6 and -d or y > 0.9 and d or 0) }) end; return t end
		for _, q in { -1, 1 } do
			head:cylX(q * 4.35, 6.5, -1, 1.7, 1.4, JOINT, "Smooth")
			local ear = limb:limb(q < 0 and "EarLeft" or "EarRight", rx(13) * CF(q * 4.95, 6.5, -1), "turn x 5 6 sine " .. (q < 0 and 0.85 or 0.8))
			ear:mesh("aibark.ear", function() return side(G.extrude(flap(0), 0.52, { bevel = 0.16 })) end, SILVER, "Paint")
			ear:mesh("aibark.earIn", function() return side(G.extrude(flap(0.24), 0.2, { bevel = 0.05 })) end, JOINT, "Smooth", { at = CF(q * -0.22, 0, 0) })
			ear:mesh(crooked and "aibark.grooves.fake" or "aibark.grooves", function()
				local t = { G.move(G.lathe({ { 0.62, 0 }, { 0.98, 0 }, { 0.98, 0.1 }, { 0.62, 0.1 } }, { n = 28, closed = true }), CF(0.24, 0, 0) * rz(-90)), bar(0.14, 0.2, 1, CF(0.34, 0, 0) * rx(38)) }
				for i, y in { -1.7, -2.75, -3.8 } do -- each groove runs once around the ear
					local pts = {}
					for k = 0, 8 do local u = lerp(-1, 1, k / 8); table.insert(pts, V(0.26 - 0.16 * u ^ 8, y + 0.18 * u * u + (crooked and i == 2 and (0.5 * u + (k % 2 == 0 and 0.2 or -0.2)) or 0), u * half(y))) end
					for k = 9, 1, -1 do local p = pts[k]; table.insert(pts, V(-p.X, p.Y, p.Z)) end
					table.insert(t, G.tube(pts, 0.1, { n = 5, closed = true }))
				end
				return G.join(unpack(t))
			end, DARK, "Smooth", { at = q < 0 and rz(180) * rx(180) or CF() })
			ear:mesh("aibark.screw", function() return G.move(G.lathe({ { 0.62, 0 }, { 0.62, 0.08 }, { 0, 0.1 } }, { n = 24 }), CF(0.24, 0, 0) * rz(-90)) end, LIGHT, "Chrome", { at = q < 0 and rz(180) * rx(180) or CF() })
		end
		-- antenna tail with three rings and a rubber tip, it wags
		local tail = s:limb("Tail", CF(0, 13.7, -6.7), "turn y 14 4 shake"):turn(rx(-45))
		s:mesh("aibark.socket", function() return G.super(2.6, 2.6, { n = 7 }) end, JOINT, "Smooth", { at = CF(0, 13.7, -6.8), size = V(1.5, 1.5, 1.5) })
		tail:mesh("aibark.tail", function()
			return G.lathe({ { 0.5, 0 }, { 0.5, 0.9 }, { 0.42, 1.2 }, { 0.42, 2.2 }, { 0.6, 2.25 }, { 0.6, 2.5 }, { 0.36, 2.58 }, { 0.36, 4 }, { 0.54, 4.05 }, { 0.54, 4.3 }, { 0.31, 4.38 }, { 0.31, 5.7 }, { 0.48, 5.75 }, { 0.48, 6 }, { 0.27, 6.08 }, { 0.27, 7.4 } }, { n = 14 })
		end, POLISH, "Gloss")
		tail:mesh("aibark.tip", function() return G.lathe({ { 0.36, 6.9 }, { 0.46, 7 }, { 0.5, 7.4 }, { 0.46, 8.1 }, { 0.36, 8.4 }, { 0.18, 8.55 }, { 0, 8.6 } }, { n = 16 }) end, DARK, "Smooth")
	end)

	------------------------------------------------------------------------------------------------
	-- a body of flat plates with cut corners along Z. cut = corners { u, v, r } of the right half from the belly to the back: u = 1 at the widest place, v = 0 belly .. 1 back, r = how round
	-- st = stations { z at the belly, z at the back, y0, y1, half width }
	local function plates(cut, st)
		local B = {}
		local function row(s, g)
			local pts, line = {}, {}
			local function put(q, way) table.insert(pts, { way * q[1] * (s[5] + g), lerp(s[3] - g, s[4] + g, q[2]), q[3] }) end
			for _, q in cut do put(q, 1) end
			for k = #cut, 1, -1 do put(cut[k], -1) end
			for k, p in soft(pts, 0.35, 2) do line[k] = V(p[1], p[2], lerp(s[1], s[2], (p[2] - s[3]) / (s[4] - s[3]))) end
			return line
		end
		local function at(z) -- a station between two others
			local i, t = 1, {}
			while i < #st - 1 and z > st[i + 1][1] do i += 1 end
			local k = math.clamp((z - st[i][1]) / (st[i + 1][1] - st[i][1]), 0, 1)
			for j = 1, 5 do t[j] = lerp(st[i][j], st[i + 1][j], k) end
			return t
		end
		function B.mesh(g) local rows = {}; for i, s in st do rows[i] = row(s, g or 0) end; return G.loft(rows) end
		function B.band(i, j, g) local rows = {}; for k = i, j do table.insert(rows, row(st[k], g)) end; return G.loft(rows) end -- only some of the stations
		function B.ring(z0, z1, g) return G.loft({ row(at(z0), g), row(at(z1), g) }) end -- a band around it
		-- a point on it. z = at the belly, f = way around: 0 middle of the belly, 0.5 middle of the back, below 0 = on the left
		function B.at(z, f)
			local s = at(z)
			local r, path, long = row(s, 0), { V(0, s[3], s[1]) }, 0
			for k = 1, #r / 2 do table.insert(path, r[k]) end
			table.insert(path, V(0, s[4], s[2]))
			for k = 2, #path do long += (path[k] - path[k - 1]).Magnitude end
			local d = abs(f) * 2 * long
			for k = 2, #path do
				local l = (path[k] - path[k - 1]).Magnitude
				if d <= l or k == #path then
					local p = path[k - 1]:Lerp(path[k], min(1, d / max(l, 1e-6)))
					return f < 0 and V(-p.X, p.Y, p.Z) or p
				end
				d -= l
			end
		end
		function B.mid(p) local s = at(p.Z); return V(0, (s[3] + s[4]) / 2, p.Z) end
		function B.panel(fn, o) o.mid = B.mid; return G.skin(function(p, t) return B.at(fn(p, t)) end, o) end -- fn gives back z, f
		function B.on(z, f, d) -- a place on it, +Z looks out
			local p = B.at(z, f)
			local n = (B.at(z, f + 0.004) - B.at(z, f - 0.004)):Cross(B.at(z + 0.05, f) - B.at(z - 0.05, f)).Unit
			if n:Dot(p - B.mid(p)) < 0 then n = -n end
			return CFrame.lookAt(p + n * d, p + n * d - n, abs(n.Y) > 0.6 and Vector3.zAxis or Vector3.yAxis)
		end
		return B
	end

	-- GRIMJAW: robot T-rex of 1985. Leaning body of grey plates, big lower jaw with square teeth, red slanted eyes, silver tail and arms, gold toes, five plates on the back
	Items.add("grimjaw", { name = "Grimjaw", family = "Robots", level = "Epic", yaw = 34 }, function(s)
		local GUN, SHELL, BLACK = c(124, 120, 114), c(98, 95, 91), c(34, 35, 42)
		local SILVER, GOLD, RED, CREAM, BONE = c(142, 137, 129), c(188, 128, 30), c(180, 20, 30), c(228, 220, 196), c(206, 202, 190)
		local MOUTH = c(84, 18, 28)
		local LEAN = CF(0, 10.5, 0) * rx(-42) -- the body leans back: +Z runs up to the neck, +Y is the back
		local b = s:turn(LEAN)
		local chest = plates({ { 0.3, 0, 1 }, { 0.78, 0.12, 1 }, { 1, 0.45, 0.9 }, { 1, 0.82 }, { 0.62, 1 } }, { { 2.85, 4.1, -3.6, 4.5, 3.4 }, { 3.05, 4.3, -3.85, 4.8, 3.7 }, { 6.3, 6.3, -3, 4.35, 3.72 }, { 8.8, 7.7, -2, 3.55, 3.45 }, { 9.1, 7.95, -1.7, 3.2, 3.15 } })
		local waist = plates({ { 0.5, 0 }, { 1, 0.22 }, { 1, 0.8 }, { 0.6, 1 } }, { { -2.6, -2.6, -3, 4.4, 2.85 }, { 0.6, 0.6, -4.1, 4.9, 3 }, { 3.4, 4.4, -3.6, 4.6, 3.05 } })
		local rump = plates({ { 0.5, 0 }, { 1, 0.34 }, { 1, 0.8 }, { 0.55, 1 } }, { { -9, -9, -0.75, 1.75, 1.7 }, { -8.7, -8.7, -1.1, 2.3, 2 }, { -5.4, -5.4, -2.2, 3.4, 2.95 }, { -2.3, -2.3, -3.2, 4.8, 3.72 } })
		b:mesh("grimjaw.chest", function() return chest.mesh() end, GUN, "Paint")
		b:mesh("grimjaw.waist", function() return waist.mesh() end, SHELL, "Paint")
		b:mesh("grimjaw.rump", function() return rump.mesh() end, GUN, "Paint")

		-- head: skull with cheeks, muzzle, below them the big jaw. The middle of the joint is 0, 0, 0
		local HEAD = CF(0, 19.5, 8.2)
		local h = s:turn(HEAD)
		local skull = plates({ { 0.75, 0 }, { 1, 0.28 }, { 1, 0.52 }, { 0.52, 1 } }, { { -1.9, -2.2, -0.9, 1.2, 2.1 }, { -1.6, -1.9, -1.5, 1.7, 2.6 }, { -0.6, -0.9, -2.05, 2.25, 2.95 }, { 1.2, 0.9, -1.95, 2.4, 2.5 }, { 1.6, 1.3, -1.6, 2.25, 2.36 } }) -- narrower in front, so the eyes look forward
		local muzzle = plates({ { 0.86, 0, 0.05 }, { 1, 0.3, 0.05 }, { 0.93, 0.56, 0.05 }, { 0.5, 1, 0.05 } }, { { 1, 1, -1, 1.85, 2.32 }, { 3.2, 3.2, -0.9, 1.55, 1.98 }, { 4.25, 4.05, -0.8, 1.25, 1.74 }, { 5.1, 4.86, -0.74, 0.84, 1.52 }, { 5.2, 4.98, -0.66, 0.66, 1.42 } })
		h:mesh("grimjaw.skull", function() return skull.mesh() end, GUN, "Paint")
		h:mesh("grimjaw.muzzle", function() return muzzle.mesh() end, GUN, "Paint")
		h:mesh("grimjaw.forehead", function() return G.move(G.scale(G.super(2.6, 2.6, { n = 14 }), 3.3, 1.7, 3.1), CF(0, 2.1, -0.2) * rx(3)) end, c(154, 150, 145), "Paint") -- round tin forehead
		h:mesh("grimjaw.nose", function() -- smooth plates from the eyes to the nose
			return twin(muzzle.panel(function(p, k) return lerp(1.75, 4.05, p), lerp(lerp(0.3, 0.33, p), lerp(0.42, 0.4, p), k) end, { nu = 6, nv = 3, out = 0.1, deep = 0.12 }))
		end, c(122, 116, 107), "Gloss")
		local function tooth(w, d, high) return G.loft({ { V(-w / 2, 0, d / 2), V(w / 2, 0, d / 2), V(w / 2, 0, -d / 2), V(-w / 2, 0, -d / 2) }, { V(-w * 0.2, high, d * 0.24), V(w * 0.2, high, d * 0.24), V(w * 0.2, high, -d * 0.24), V(-w * 0.2, high, -d * 0.24) } }) end
		h:mesh("grimjaw.teeth", function()
			local t = {}
			for _, q in { -1, 1 } do
				for i = 0, 5 do table.insert(t, G.move(tooth(0.46, 0.34, i == 5 and 0.74 or 0.5), CF(q * lerp(1.88, 1.34, i / 5), lerp(-0.88, -0.66, i / 5), lerp(1.95, 4.6, i / 5)) * ry(q * 78) * rz(180))) end
				table.insert(t, G.move(tooth(0.42, 0.32, 0.42), CF(q * 0.42, -0.52, 4.92) * rz(180)))
			end
			return G.join(unpack(t))
		end, BONE, "Gloss")
		h:mesh("grimjaw.mouth", function() return G.join(G.move(G.extrude({ { -1.8, 1 }, { 1.8, 1 }, { 1.15, 4.6 }, { -1.15, 4.6 } }, 0.2, { up = true }), CF(0, -1.06, 0)), bar(3.6, 1.2, 0.3, CF(0, -1.35, 1.6))) end, MOUTH, "Smooth")
		-- the jaw snaps shut twice and rests open
		local jaw = s:limb("Jaw", HEAD, "turn x -11 5 pulse; turn x -11 5 pulse 0.7"):turn(rx(21))
		jaw:mesh("grimjaw.jaw", function()
			local plan = soft({ { -2.2, -0.3 }, { 2.2, -0.3 }, { 2.15, 2 }, { 1.85, 5 }, { 1.45, 5.5 }, { -1.45, 5.5 }, { -1.85, 5 }, { -2.15, 2 } }, 0.3, 2)
			local rows = {}
			for i, r in { { -0.35, -1.9 }, { -0.1, -1.7 }, { 0, -1.5 }, { 0, -1.05 }, { -0.42, -1.05 }, { -0.5, -1.7 } } do
				rows[i] = {}
				for k, p in offset(plan, r[1]) do rows[i][k] = V(p[1], r[2] - (i <= 3 and 0.1 * p[2] or i == 6 and 0.04 * p[2] or 0), p[2]) end
			end
			return G.loft(rows)
		end, SHELL, "Paint")
		jaw:mesh("grimjaw.fangs", function() -- half a tooth further forward than the upper ones, so they fit between them
			local t = {}
			for _, q in { -1, 1 } do for i = 0, 5 do table.insert(t, G.move(tooth(0.5, 0.38, i == 5 and 0.9 or 0.62), CF(q * lerp(1.92, 1.54, i / 5), -1.12, lerp(2.27, 5.17, i / 5)) * ry(q * 84))) end end
			for _, x in { -0.72, 0, 0.72 } do table.insert(t, G.move(tooth(0.5, 0.36, 0.55), CF(x, -1.12, 5.28))) end
			return G.join(unpack(t))
		end, BONE, "Gloss")
		jaw:mesh("grimjaw.tongue", function() return G.extrude(soft({ { -1.55, 0.6 }, { 1.55, 0.6 }, { 1.25, 4.6 }, { -1.25, 4.6 } }, 0.5, 3), 0.3, { up = true }) end, MOUTH, "Smooth", { at = CF(0, -1.75, 0) })
		-- slanted red eyes in dark sockets, brighter while the jaw is open
		local EYES = {}
		for _, q in { -1, 1 } do EYES[q] = skull.on(0.55, q * 0.345, 0.1) * ry(q * -11) * rz(q * 17) end
		local eyes = s:limb("Eyes", HEAD, "glow 0.5 5 pulse")
		local function lens() return G.move(G.lathe({ { 1, 0 }, { 0.9, 0.45 }, { 0.6, 0.8 }, { 0, 1 } }, { n = 24 }), rx(90)) end
		for _, q in { -1, 1 } do
			eyes:mesh("grimjaw.eye", lens, c(98, 8, 18), "Neon", { at = EYES[q] * CF(0, 0, 0.1), size = V(0.98, 0.46, 0.45) })
			h:mesh("grimjaw.eye", lens, c(255, 226, 220), "Smooth", { at = EYES[q] * CF(q * 0.3, 0.15, 0.45), size = V(0.17, 0.09, 0.08) })
		end

		-- neck: smoked plastic, gold gears inside
		s:mesh("grimjaw.neck", function()
			local rows = {}
			for i, r in { { 3.95, 17.7, 7.75, 15.25, 2.95 }, { 4.2, 18.4, 8, 15.95, 2.9 }, { 4.9, 19.4, 8.45, 17, 2.6 }, { 5.9, 20.2, 8.9, 17.8, 2.3 } } do -- back, front (z, y), half width
				local front, way = V(0, r[4], r[3]), V(0, r[2] - r[4], r[1] - r[3])
				rows[i] = {}
				for k, p in soft({ { -r[5], 0 }, { r[5], 0 }, { r[5], way.Magnitude }, { -r[5], way.Magnitude } }, 1.1, 4) do rows[i][k] = front + way.Unit * p[2] + V(p[1], 0, 0) end
			end
			return G.loft(rows)
		end, c(52, 46, 32), "Smooth", { t = 0.35 })

		-- tail: silver, it sways
		local TAIL = V(0, 4.75, -6.9)
		local tail = s:limb("Tail", CF(TAIL), "turn y 5 4")
		local function snake(list, cut, g) -- a tail of plates along { z, y, width, height }
			local rows = {}
			for i, p in list do
				local a, z = list[max(1, i - 1)], list[min(#list, i + 1)]
				local d = V(0, z[2] - a[2], z[1] - a[1]).Unit
				local up = V(0, -d.Z, d.Y) * -math.sign(d.Z)
				rows[i] = {}
				for k, q in cut do rows[i][k] = V(q[1] * (p[3] / 2 + g), p[2], p[1]) + up * (q[2] * (p[4] / 2 + g)) - TAIL end
			end
			return G.loft(rows)
		end
		local TCUT = soft({ { 0.5, -1 }, { 1, -0.4 }, { 1, 0.3 }, { 0.45, 1 }, { -0.45, 1 }, { -1, 0.3 }, { -1, -0.4 }, { -0.5, -1 } }, 0.16, 2)
		local TY, TW, TH = G.curve({ { -13.2, 3.14 }, { -12.3, 2.92 }, { -11.2, 2.85 }, { -9.8, 3.05 }, { -8.4, 3.55 }, { -7.3, 4.25 }, { -6.3, 5 } }), G.curve({ { -13.2, 0.3 }, { -12.95, 0.62 }, { -12.3, 1.05 }, { -11.2, 1.65 }, { -9.8, 2.35 }, { -8.4, 3.05 }, { -7.3, 3.5 }, { -6.3, 3.2 } }), G.curve({ { -13.2, 0.25 }, { -12.95, 0.52 }, { -12.3, 0.9 }, { -11.2, 1.35 }, { -9.8, 1.95 }, { -8.4, 2.6 }, { -7.3, 3.05 }, { -6.3, 2.9 } })
		local function path(list) local t = {}; for i, z in list do t[i] = { z, TY(z), TW(z), TH(z) } end; return t end
		local DOWN = rx(-33) -- the studs follow the tail
		tail:mesh("grimjaw.tail", function() return G.move(snake(path({ -6.3, -7, -7.7, -8.4, -9.1, -9.3 }), TCUT, 0.1), DOWN:Inverse()) end, c(198, 191, 178), "Paint", { at = DOWN }) -- studs swallow light: lighter than the smooth end, so both look like one silver tail
		tail:mesh("grimjaw.tailend", function() return snake(path({ -9, -9.8, -10.5, -11.2, -11.8, -12.3, -12.7, -12.95, -13.1, -13.2 }), TCUT, 0) end, SILVER, "Chrome")
		tail:mesh("grimjaw.grooves", function() return G.join(snake(path({ -9.32, -9.5 }), TCUT, 0.05), snake(path({ -10.5, -10.64 }), TCUT, 0.03), snake(path({ -11.5, -11.62 }), TCUT, 0.03)) end, BLACK, "Smooth")

		-- legs: thigh plates with round hip discs, fork, foot
		local HIP = V(4.25, 9.6, 1.2)
		for _, q in { -1, 1 } do
			s:mesh("grimjaw.thigh", function() return side(G.extrude(soft({ { -2.1, 2.3 }, { -2.3, -1.2 }, { -1.3, -2.3 }, { -1.25, -4 }, { 1.25, -4 }, { 1.3, -2.2 }, { 2.4, -0.6 }, { 2.4, 1 }, { 1.4, 2.95 }, { -0.6, 3.05 } }, 0.35, 2), 2.5, { bevel = 0.26 })) end, GUN, "Paint", { at = CF(q * HIP.X, HIP.Y, HIP.Z) })
			s:mesh("grimjaw.foot", function()
				local rows = {}
				for i, r in { { 0, -2.35, 2.45, 1.55 }, { 1.4, -2.25, 2.35, 1.52 }, { 3.9, -1.5, 2, 1.3 } } do
					rows[i] = {}
					for k, p in soft({ { -r[4], r[3] }, { r[4], r[3] }, { r[4], r[2] }, { -r[4], r[2] } }, 0.4, 2) do rows[i][k] = V(p[1], r[1], p[2]) end
				end
				local fork = side(G.extrude(soft({ { -1, 3.6 }, { 1.3, 3.6 }, { 1.2, 5.4 }, { 0.6, 6 }, { -0.4, 6 }, { -1, 5.4 } }, 0.3, 2), 0.34, { bevel = 0.06 }))
				return G.join(G.loft(rows), G.move(fork, CF(1.05, 0, 0.3)), G.move(fork, CF(-1.05, 0, 0.3)))
			end, SHELL, "Paint", { at = CF(q * HIP.X, 0, 0) })
		end
		-- gold toes: two in front, one behind on each foot
		s:mesh("grimjaw.toes", function()
			local function claw(w, high, long)
				local rows = {}
				for i, r in { { 0, 1, 1 }, { 0.3, 1, 0.98 }, { 0.96, 0.72, 0.32 }, { 1, 0.62, 0.2 } } do local a, y = w / 2 * r[2], high * r[3]; rows[i] = { V(-a, 0, r[1] * long), V(a, 0, r[1] * long), V(a, y * 0.55, r[1] * long), V(a * 0.5, y, r[1] * long), V(-a * 0.5, y, r[1] * long), V(-a, y * 0.55, r[1] * long) } end
				return G.loft(rows)
			end
			local t = {}
			for _, q in { -1, 1 } do
				for _, x in { -0.72, 0.72 } do table.insert(t, G.move(claw(1.2, 1.5, 2.2), CF(q * HIP.X + x, 0, 2.1) * ry(x * 6))) end
				table.insert(t, G.move(claw(1.4, 1.3, 1.9), CF(q * HIP.X, 0, -2) * ry(180)))
			end
			return G.join(unpack(t))
		end, s:check("color", GOLD, c(132, 130, 128)), "Gloss", { crease = 15 })

		-- five plates in a row along the back
		local spine = G.curve({ { -8.7, 2.3 }, { -5.4, 3.4 }, { -2.5, 4.7 }, { 0.6, 4.9 }, { 4.3, 4.75 }, { 6.3, 4.35 }, { 7.7, 3.55 } })
		local n = s:check("count", 5, 4)
		b:mesh("grimjaw.fins" .. n, function()
			local t = {}
			for i = 1, n do
				local z = lerp(-6.4, 5.2, (i - 1) / (n - 1))
				local high = 1.55 + 1 * sin(pi * lerp(0.12, 0.88, (i - 1) / (n - 1)))
				local fin = side(G.extrude(soft({ { -1.05, -0.5 }, { 1.05, -0.5 }, { 0.95, 0.5 }, { -0.35, high }, { -0.95, high * 0.92 }, { -1.3, high * 0.45 } }, 0.2, 2), 0.7, { bevel = 0.2 }))
				table.insert(t, G.move(fin, CF(0, spine(z), z) * rx(-deg(math.atan2(spine(z + 0.1) - spine(z - 0.1), 0.2)))))
			end
			return G.join(unpack(t))
		end, SILVER, "Chrome")

		-- small tubular arms with two claws
		for _, q in { -1, 1 } do
			local arm = s:limb(q < 0 and "ArmLeft" or "ArmRight", CF(q * 3.55, 15.6, 4.4) * ry(q * 40) * rx(8), "turn x 6 4 sine " .. (q < 0 and 0 or 0.5))
			arm:mesh("grimjaw.arm", function()
				local hook = side(G.extrude(soft({ { 3.1, 0.5 }, { 4, 0.55 }, { 4.5, 0.15 }, { 4.5, -0.8 }, { 4.1, -1.7 }, { 3.95, -0.9 }, { 3.7, -0.45 }, { 3.1, -0.5 } }, 0.2, 2), 0.46, { bevel = 0.1 }))
				return G.join(out(G.lathe({ { 0.95, -0.2 }, { 0.95, 0.3 }, { 0.84, 0.42 }, { 0.62, 0.45 }, { 0.6, 2.75 }, { 0.74, 2.8 }, { 0.74, 3.3 }, { 0.62, 3.4 } }, { n = 24 })), G.move(hook, CF(0.32, 0, 0)), G.move(hook, CF(-0.32, 0, 0)))
			end, SILVER, "Chrome")
		end

		-- key in the hip
		local key = s:limb("Key", CF(5.5, HIP.Y, HIP.Z), "tick x 24 12")
		key:cylX(1, 0, 0, 0.62, 2, GOLD, "Gloss")
		key:mesh("boltbot.key", wings, GOLD, "Gloss", { at = CF(1.7, 0, 0), size = V(0.78, 0.74, 1) })

		-- everything small in one color is one mesh
		local PLATE = {} -- name plates on the sides of the tail
		for _, q in { -1, 1 } do PLATE[q] = LEAN * rump.on(-5.2, q * 0.262, 0.06) end
		local DIAL = LEAN * chest.on(7.1, 0, 0)
		local LABEL = CF(0, 6.55, HIP.Z + 1.25)
		local BUCKLE = LEAN * waist.on(1.3, 0, 0.14)
		local function slashes(k) -- our sign: three scratches of a claw
			local t = {}
			for i = -1, 1 do local x = i * 0.42; table.insert(t, G.move(G.extrude({ { x - 0.02, -0.62 }, { x + 0.16, -0.1 }, { x + 0.2, 0.62 }, { x - 0.1, 0.1 } }, 0.1), CF(0, i == 0 and 0.1 or 0, 0))) end
			return G.scale(G.join(unpack(t)), k, k, 1)
		end
		s:mesh("grimjaw.dark", function() -- gaps, grille, vents, knees, sockets
			local t = { G.move(waist.ring(-2.3, -1.9, 0.06), LEAN), G.move(waist.ring(2.5, 2.9, 0.06), LEAN) }
			local function lay(m) table.insert(t, G.move(m, LEAN)) end
			lay(chest.panel(function(p, k) return lerp(3.1, 8.95, p), lerp(-0.0045, 0.0045, k) end, { nu = 10, nv = 1, out = 0.03, deep = 0.1 })) -- the body is made of two halves
			for _, q in { -1, 1 } do
				lay(chest.panel(function(p, k) return lerp(5, 6.05, p), q * lerp(0.15, 0.335, k) end, { nu = 2, nv = 8, out = 0.05, deep = 0.1 }))
				for i = 0, 3 do lay(chest.panel(function(p, k) return 3.55 + i * 0.32 + 0.12 * p, q * lerp(0.045, 0.1, k) end, { nu = 1, nv = 3, out = 0.03, deep = 0.1 })) end
				lay(rump.panel(function(p, k) return lerp(-3, -6.4, p), q * lerp(0.375, 0.448, k) end, { nu = 6, nv = 2, out = 0.05, deep = 0.1 }))
				table.insert(t, bar(0.12, q < 0 and 0.8 or 0.16, q < 0 and 0.16 or 0.8, CF(-6.13, HIP.Y, HIP.Z) * rx(40))) -- cross of the big screw
				table.insert(t, bar(1.8, 2.7, 1.6, CF(q * HIP.X, 4.9, 0.55)))
				table.insert(t, G.move(G.scale(out(G.lathe({ { 1, -0.6 }, { 1, 0.1 } }, { n = 24 })), 1.14, 0.62, 1), HEAD * EYES[q]))
				for i = 0, 2 do table.insert(t, G.move(bar(1.5, 0.16, 0.12, CF(0, (i - 1) * 0.42, 0)), CF(q * HIP.X, HIP.Y + 2.08, HIP.Z + 2.04) * rx(-26.8))) end -- vent on the thigh
				table.insert(t, bar(0.34, 0.34, 0.2, HEAD * muzzle.on(4.62, q * 0.445, 0))) -- nostrils
				local foot = CF(q * (HIP.X + 1.45), 2, 0.2) * ry(q * 90) * rx(-5.5)
				for _, k in { -1, 1 } do table.insert(t, bar(0.2, 1.5, 0.12, foot * CF(k * 0.42, 0, 0) * rz(k * -31))) end
				table.insert(t, G.move(coin(0.24, 0.06, 14), foot * CF(0, 1.35, 0)))
			end
			table.insert(t, G.move(G.lathe({ { 0.55, -1.92 }, { 0.55, 1.92 } }, { n = 20 }), CF(0, 19.25, 4.2) * rz(90))) -- hinge behind the neck

			table.insert(t, G.move(G.spin(nil, 8, "z", function(i) return bar(i % 2 == 1 and 0.16 or 0.1, i % 2 == 1 and 0.34 or 0.24, 0.06, CF(0, 0.88, 0)) end), DIAL * CF(0, 0, 0.13)))
			table.insert(t, G.move(coin(0.5, 0.05, 22), DIAL * CF(0, 0, 0.12)))
			table.insert(t, G.move(G.extrude(soft({ { -0.95, 0 }, { -0.6, -0.75 }, { 0.6, -0.75 }, { 0.95, 0 }, { 0.6, 0.75 }, { -0.6, 0.75 } }, 0.15, 2), 0.1), BUCKLE * CF(0, 0, 0.14)))
			for _, q in { -1, 1 } do table.insert(t, G.move(G.extrude({ { -0.3, 0 }, { 0.3, 0 }, { 0, -0.3 } }, 0.05), CF(q * HIP.X, 0.86, 0) * LABEL * CF(0, 0, 0.1))) end
			local rail = {}
			for i = 0, 10 do local z = lerp(-7.6, 6.6, i / 10); local y = spine(z); rail[i + 1] = { V(-0.6, y - 0.3, z), V(0.6, y - 0.3, z), V(0.6, y + 0.22, z), V(-0.6, y + 0.22, z) } end
			lay(G.loft(rail))
			return G.join(unpack(t))
		end, BLACK, "Smooth")
		s:mesh("grimjaw.core", function() -- what is inside the neck
			local core = {}
			for i, r in { { 4.4, 17.4, 7.3, 15.7, 1.9 }, { 5.2, 19.2, 8.2, 17.2, 1.8 }, { 6.2, 20.2, 8.8, 18, 1.6 } } do core[i] = { V(-r[5], r[4], r[3]), V(r[5], r[4], r[3]), V(r[5], r[2], r[1]), V(-r[5], r[2], r[1]) } end
			return G.loft(core)
		end, c(66, 56, 32), "Smooth")
		s:mesh("grimjaw.fittings", function() -- ribbed pipes along the chest, hip discs, clamps of the tail, brows, cheeks, plates on the front of the thighs
			local p = { { 0.2, -3.35 }, { 0.46, -3.25 }, { 0.6, -3 } }
			for _, y in { -2.8, -2.35, -1.9, 0.6, 1.05, 1.5, 1.95, 2.4 } do table.insert(p, { 0.58, y }); table.insert(p, { 0.7, y + 0.14 }); table.insert(p, { 0.7, y + 0.28 }) end
			for _, q in { { 0.6, 3 }, { 0.46, 3.25 }, { 0.2, 3.35 } } do table.insert(p, q) end
			local pipe, t = G.lathe(p, { n = 14 }), {}
			for _, q in { -1, 1 } do
				table.insert(t, G.move(pipe, LEAN * CF(q * 3.72, 0.1, 4.1)))
				table.insert(t, G.move(G.lathe({ { 1.98, -0.1 }, { 1.98, 0.22 }, { 1.86, 0.34 }, { 1.5, 0.34 }, { 1.44, 0.2 }, { 0, 0.2 } }, { n = 36 }), CF(q * 5.48, HIP.Y, HIP.Z) * rz(-90 * q)))
				table.insert(t, G.move(G.lathe({ { 0.95, -0.6 }, { 0.95, 0.35 }, { 0.8, 0.5 }, { 0, 0.5 } }, { n = 22 }), CF(q * 1.85, 4.85, -6.6) * rz(-90 * q)))
				table.insert(t, G.move(G.extrude(soft({ { -1.2, -0.16 }, { 1.2, -0.16 }, { 1.3, 0.3 }, { -1.3, 0.3 } }, 0.12, 2), 0.5, { bevel = 0.08 }), HEAD * skull.on(0.55, q * 0.345, 0) * rz(q * 17) * CF(0, 0.66, 0.04)))
				table.insert(t, G.move(side(G.extrude({ { 1.36, -2.3 }, { 2.54, -0.64 }, { 2.54, 1.03 }, { 1.49, 3.09 }, { -0.3, 3.17 }, { -0.3, 2.8 }, { 1.2, 2.7 }, { 2.2, 0.9 }, { 2.2, -0.5 }, { 1.08, -2.1 } }, 1.96, { bevel = 0.06 })), CF(q * HIP.X, HIP.Y, HIP.Z)))
				table.insert(t, G.move(side(G.extrude(soft({ { -1.1, -0.9 }, { 0.9, -0.9 }, { 1.3, -0.2 }, { 1.1, 0.5 }, { -0.9, 0.5 }, { -1.3, -0.1 } }, 0.2, 2), 0.3, { bevel = 0.07 })), HEAD * CF(q * 2.72, 0, 0)))
			end
			table.insert(t, G.move(chest.band(4, 5, 0.09), LEAN)) -- collar of the neck
			return G.join(unpack(t))
		end, c(92, 87, 80), "Gloss")
		s:mesh("grimjaw.steel", function() -- screws, pins, brow stripes, ring of the dial
			local t = { G.move(G.lathe({ { 0.62, -0.05 }, { 0.62, 0.42 }, { 0.5, 0.52 }, { 0, 0.55 } }, { n = 20 }), CF(-5.62, HIP.Y, HIP.Z) * rz(90)), G.move(out(G.lathe({ { 1.1, 0 }, { 1.36, 0 }, { 1.36, 0.16 }, { 1.28, 0.26 }, { 1.16, 0.26 }, { 1.1, 0.18 } }, { n = 32, closed = true })), DIAL) }
			for _, q in { -1, 1 } do
				table.insert(t, G.move(G.lathe({ { 0.36, 0 }, { 0.36, 0.12 }, { 0.2, 0.2 }, { 0, 0.2 } }, { n = 14 }), CF(q * 1.9, 19.25, 4.2) * rz(-90 * q)))
				table.insert(t, G.move(G.lathe({ { 0.36, 0 }, { 0.36, 0.1 }, { 0.2, 0.18 }, { 0, 0.2 } }, { n = 14 }), HEAD * CF(q * 2.72, 0, 0) * rz(-90 * q)))
				table.insert(t, G.move(G.lathe({ { 0.34, 0 }, { 0.34, 2.7 } }, { n = 14 }), CF(q * HIP.X + 1.35, 5.1, 0.7) * rz(90)))
				table.insert(t, G.move(dome(0.26, 0.18, 12), HEAD * CF(q * 0.75, 2.86, 0.3) * rx(-78)))
			end
			return G.join(unpack(t))
		end, SILVER, "Chrome")
		s:mesh("grimjaw.gold", function() -- belt under the chest with its buckle, gears in the neck
			local gear = G.extrude(G.gear(12, 1.15, 0.88), 0.3)
			return G.join(
				G.move(waist.panel(function(p, k) local q = 2 * p - 1; return lerp(lerp(0.75, 1.45, abs(q)), lerp(2.2, 2.85, abs(q)), k), 0.31 * q end, { nu = 32, nv = 2, out = 0.16, deep = 0.1 }), LEAN),
				G.move(waist.panel(function(p, k) return lerp(-1.9, -0.7, p), lerp(0.2, 0.3, k) end, { nu = 2, nv = 3, out = 0.16, deep = 0.1 }), LEAN), G.move(waist.panel(function(p, k) return lerp(-1.9, -0.7, p), -lerp(0.2, 0.3, k) end, { nu = 2, nv = 3, out = 0.16, deep = 0.1 }), LEAN),
				G.move(G.extrude(soft({ { -1.35, 0 }, { -0.85, -1.05 }, { 0.85, -1.05 }, { 1.35, 0 }, { 0.85, 1.05 }, { -0.85, 1.05 } }, 0.2, 2), 0.3, { bevel = 0.08 }), BUCKLE), G.move(slashes(0.85), BUCKLE * CF(0, 0, 0.18)),
				G.move(gear, CF(2.25, 17.6, 6.3) * ry(90)), G.move(gear, CF(-2.25, 17.6, 6.3) * ry(90)), G.move(G.lathe({ { 0.4, -2.45 }, { 0.4, 2.45 } }, { n = 12 }), CF(0, 17.6, 6.3) * rz(90)),
				G.move(G.join(G.move(G.extrude(G.gear(12, 0.96, 0.74), 0.2), CF(-0.72, 0, 0)), G.move(G.extrude(G.gear(8, 0.7, 0.48), 0.2), CF(0.84, 0.1, 0) * rz(8))), CF(0, 16.36, 7.96) * rx(31))) -- two wheels that look out through the front of the neck
		end, GOLD, "Gloss")
		s:mesh("grimjaw.cream", function() -- name plates, dial, leg labels
			return G.join(G.move(G.extrude(rect(4.5, 1.4, 0.2), 0.16, { bevel = 0.04 }), PLATE[-1]), G.move(G.extrude(rect(4.5, 1.4, 0.2), 0.16, { bevel = 0.04 }), PLATE[1]), G.move(coin(1.14, 0.12, 28), DIAL),
				G.move(G.extrude(rect(1.9, 1.7, 0.12), 0.14), CF(-HIP.X, 0, 0) * LABEL), G.move(G.extrude(rect(1.9, 1.7, 0.12), 0.14), CF(HIP.X, 0, 0) * LABEL))
		end, CREAM, "Smooth")
		-- small colored lamps behind the arms, the middle of the dial
		local function lamps(list, more) -- { z, f, 1 = on the chest, 2 = on the tail }
			return function()
				local t = { more }
				for _, q in { -1, 1 } do for _, p in list do table.insert(t, G.move(G.extrude(p[3] and rect(0.62, 0.34, 0.1, 2) or rect(0.34, 0.5, 0.1, 2), 0.2, { bevel = 0.05 }), LEAN * (p[3] and rump or chest).on(p[1], q * p[2], 0.1))) end end
				return G.join(unpack(t))
			end
		end
		s:mesh("grimjaw.lampsR", lamps({ { 5.28, 0.172 }, { 5.78, 0.212 }, { 5.28, 0.292 }, { -3.4, 0.411, 1 }, { -5.4, 0.411, 1 } }, G.move(dome(0.4, 0.34, 18), DIAL * CF(0, 0, 0.16))), RED, "Gloss")
		s:mesh("grimjaw.lampsY", lamps({ { 5.78, 0.172 }, { 5.28, 0.252 }, { 5.78, 0.292 }, { -4.05, 0.411, 1 }, { -6, 0.411, 1 } }), c(222, 158, 40), "Gloss")
		s:mesh("grimjaw.lampsB", lamps({ { 5.28, 0.212 }, { 5.78, 0.252 }, { -4.7, 0.411, 1 } }), c(40, 110, 200), "Gloss")
		local smeared = s:check("seams", false, true)
		s:mesh(smeared and "grimjaw.bars.fake" or "grimjaw.bars", function() -- two red bars on each leg label
			local t = {}
			for _, q in { -1, 1 } do for i, y in { 0.32, -0.36 } do
				local at = CF(q * HIP.X, y, 0) * LABEL * CF(0, 0, 0.1)
				if smeared then table.insert(t, G.move(G.extrude({ { -0.92, -0.38 }, { -0.4, -0.2 }, { -0.28, -0.42 }, { -0.12, -0.16 }, { 0.42, 0.02 }, { 0.55, -0.16 }, { 0.92, 0.16 }, { 0.92, 0.42 }, { 0.2, 0.3 }, { -0.3, 0.06 }, { -0.92, -0.08 } }, 0.06), at)) else table.insert(t, bar(1.76, 0.36, 0.06, at)) end
			end end
			return G.join(unpack(t))
		end, RED, "Smooth")
		local word = s:check("label", "GRIMJAW", "GRIMJAV")
		for _, q in { -1, 1 } do s:text(PLATE[q] * CF(0, 0, 0.13), 4.25, 1.15, word, { color = INK, stroke = false, pad = 0, font = HEAVY }) end
	end)
	------------------------------------------------------------------------------------------------
	-- MACHINO MAN: the biggest tin robot of the 1960s. A red tin coat without legs, a real window in the chest with wheels that turn each other, six-sided head, ribbed amber lamps as ears, bent arms with stripes and hooks
	Items.add("machinoman", { name = "Machino Man", family = "Robots", level = "Mythic", yaw = 26 }, function(s)
		local RED, LACQUER, BLUE, SKY, NAVY = c(210, 68, 44), c(177, 55, 38), c(28, 76, 150), c(84, 156, 190), c(16, 24, 46) -- LACQUER = the same red without studs
		local YELLOW, SILVER, METAL, WHITE, BLACK = c(226, 158, 28), c(130, 125, 116), c(134, 126, 114), c(232, 230, 222), c(20, 21, 26)
		local AMBER, GLASS, MATT = c(236, 122, 8), c(20, 88, 24), { reflect = 0 }

		-- the coat. Every outline = { half width, half width of the front plate, z of the front, z where the side starts, z of the back, half width of the back plate, z where the side ends }
		local WAIST, YOKE = { 4.72, 3.35, 3.2, 1.85, -4.3, 3.35, -2.95 }, { 5.27, 3.05, 3.2, 1.4, -4.35, 3.05, -2.5 }
		local HEM, HIP = { 5.3, 4.35, 5.4, 4.55, -5.4, 4.35, -4.55 }, { 5.25, 4.15, 4.05, 2.95, -4.75, 4.15, -3.65 }
		local WX, W0, W1, WZ = 2.75, 12.75, 16.95, 1.45 -- the window: half width, bottom, top, back wall
		local function cut(a, b, k, d) -- an outline between two others, d = bigger or smaller
			local p = {}
			for i, v in a do p[i] = lerp(v, b[i], k) end
			return soft(offset({ { -p[6], p[5] }, { p[6], p[5] }, { p[1], p[7] }, { p[1], p[4] }, { p[2], p[3] }, { WX, p[3], 0 }, { -WX, p[3], 0 }, { -p[2], p[3] }, { -p[1], p[4] }, { -p[1], p[7] } }, d or 0), 0.28, 3)
		end
		local function rows(list) local t = {}; for i, q in list do t[i] = {}; for k, p in cut(q[2], q[3], q[4], q[5]) do t[i][k] = V(p[1], q[1], p[2]) end end; return t end
		local function mirrored(h) local t = table.clone(h); for i = #h, 1, -1 do table.insert(t, { -h[i][1], h[i][2] }) end; return t end
		local ROOF = mirrored({ { 2.8, -3.56 }, { 3, -3.39 }, { 3, -2.57 }, { 3.98, -2.57 }, { 3.98, 1.42 }, { 3, 1.42 }, { 3, 2.25 }, { 2.8, 2.4 } }) -- the field of studs on the shoulders (x, z). Its edge runs along the gaps, so every stud is whole
		s:mesh("machino.chest", function()
			return G.join(holed(rows({ { 11, WAIST, YOKE, 0 }, { W0, WAIST, YOKE, 0 }, { 16, WAIST, YOKE, 0 }, { 16.35, WAIST, YOKE, 0.16 }, { 16.7, WAIST, YOKE, 0.5 }, { W1, WAIST, YOKE, 0.74 }, { 17.15, WAIST, YOKE, 0.9 }, { 17.45, WAIST, YOKE, 1 }, { 19.5, WAIST, YOKE, 1 } }), { WX, W0, W1, WZ }),
				G.move(G.extrude(offset(ROOF, 0.05), 0.4, { up = true }), CF(0, 19.61, 0)))
		end, RED, "Paint")
		s:mesh("machino.skirt", function() return pin(G.loft(rows({ { 0.35, HEM, HIP, 0 }, { 11.35, HEM, HIP, 1 } })), V(0, 12.35, 0)) end, RED, "Paint")


		-- drawing on the coat: x, y = height, z = 0 is the surface. F = front of the skirt, B = its back, R = its right side (x runs to the back), P = the cut corner of the right shoulder
		local F, B = CF(0, 0.35, 5.4) * rx(-7) * CF(0, -0.35, 0), CF(0, 0.35, -5.4) * ry(180) * rx(-3.4) * CF(0, -0.35, 0)
		local R, P = CF(5.28, 0, 0) * ry(90), CF(4.16, 18.38, 2.3) * ry(39)
		local function plate(pts, d, r, t, cf) return G.move(G.extrude(soft(offset(pts, d), r, 2), t), cf) end -- flat plate, d = how much smaller (below 0) than the outline
		local function rim(pts, d0, d1, r, t, cf, n) return G.move(G.frame(soft(offset(pts, d0), r, n or 2), soft(offset(pts, d1), max(0.05, r + d1 - d0), n or 2), t), cf) end
		local function dot(r, h, n) -- painted dot or rivet, open at the bottom where nobody looks
			local m = { v = {}, f = {} }
			n = n or 6
			for k = 1, n do
				local a, j = 2 * pi * (k - 1) / n, k % n + 1
				m.v[k], m.v[n + k] = V(cos(a) * r, sin(a) * r, 0), V(cos(a) * r * 0.72, sin(a) * r * 0.72, h)
				table.insert(m.f, { k, j, n + j }); table.insert(m.f, { k, n + j, n + k })
				if k > 1 and k < n then table.insert(m.f, { n + 1, n + k, n + k + 1 }) end
			end
			return m
		end
		local function beads(pts, d, step, cf) -- places along an outline, one in every corner
			local t, p = {}, offset(pts, d)
			for i, a in p do
				local b = p[i % #p + 1]
				local n = max(1, math.round((V2(b[1], b[2]) - V2(a[1], a[2])).Magnitude / step))
				for k = 0, n - 1 do table.insert(t, cf * CF(lerp(a[1], b[1], k / n), lerp(a[2], b[2], k / n), 0)) end
			end
			return t
		end
		local function box4(x0, y0, x1, y1) return { { x0, y0 }, { x1, y0 }, { x1, y1 }, { x0, y1 } } end
		local WINDOW, PATCH = box4(-3.22, 12.33, 3.22, 17.37), { { -1.28, -0.2 }, { -0.25, -1.08 }, { 1.28, -1 }, { 1.28, 1.06 }, { -1.2, 1.06 } }
		local SLANT, GRILLE = { { 0.74, 5.62 }, { 3.5, 5.62 }, { 3.5, 8.8 }, { 2.5, 8.8 } }, box4(1.1, 0.7, 3.95, 4.9)
		local PIPES, VENTS = { { -3.95, 1 }, { -0.75, 1 }, { -0.35, 10.6 }, { -2.35, 10.6 } }, { { 0.6, 1 }, { 3.75, 1 }, { 2.95, 10.6 }, { 0.6, 10.6 } }
		local HIGH, LOW = { { -2.32, 8 }, { -0.98, 8 }, { -0.9, 9.95 }, { -1.98, 9.95 } }, { { -3.3, 1.7 }, { -1.5, 2.2 }, { -1.08, 7.4 }, { -2.42, 7.4 } }
		local HIGH2, LOW2 = { { 1.2, 8 }, { 2.62, 8 }, { 2.4, 9.95 }, { 1.2, 9.95 } }, { { 1.2, 1.9 }, { 3.15, 1.9 }, { 2.7, 7.4 }, { 1.2, 7.4 } }
		local front, neck, BAND = CF(0, 0, 3.2), CF(0, 0, -0.85), CF(0, 9.98, 0) -- BAND = middle of the circle on which the name is bent

		s:mesh("machino.plates", function() -- everything red and smooth: the pressed folds of the coat, plates, ribs
			local t = { G.move(G.frame(mirrored({ { 2.79, -3.63 }, { 3.06, -3.41 }, { 3.67, -2.9 }, { 4.55, -2.16 }, { 4.55, 1.06 }, { 3.67, 1.77 }, { 3.06, 2.27 }, { 2.79, 2.48 } }), ROOF, 0.2, { up = true }), CF(0, 19.83, 0)), G.loft(rows({ { 19.5, WAIST, YOKE, 1 }, { 19.7, WAIST, YOKE, 1, -0.05 }, { 19.86, WAIST, YOKE, 1, -0.17 }, { 19.97, WAIST, YOKE, 1, -0.36 }, { 20.02, WAIST, YOKE, 1, -0.6 }, { 20.02, WAIST, YOKE, 1, -0.76 }, { 19.8, WAIST, YOKE, 1, -0.78 } })), G.loft(rows({ { 11.35, HEM, HIP, 1 }, { 11.62, HIP, WAIST, 0.07 }, { 11.85, HIP, WAIST, 0.25 }, { 12.05, HIP, WAIST, 0.5 }, { 12.2, HIP, WAIST, 0.76 }, { 12.34, HIP, WAIST, 1, 0.03 } })), G.move(G.extrude(rect(7.9, 6.1, 0.6, 3), 0.36, { bevel = 0.08 }), F * CF(0, 8.25, 0)), G.move(G.lathe({ { 2.15, 19.95 }, { 2.15, 20.15 }, { 2.05, 20.24 }, { 1.62, 20.28 }, { 1.55, 20.36 }, { 1.55, 20.95 } }, { n = 32 }), neck) }
			-- back: a plate with four ribs, a vent, the lid of the battery box
			for _, x in { -1.95, -1.2, 1.2, 1.95 } do table.insert(t, G.tube({ V(x, 13, -4.5), V(x, 13.25, -4.5), V(x, 16.55, -4.5), V(x, 16.8, -4.5) }, { 0.04, 0.2, 0.2, 0.04 }, { n = 8 })) end
			table.insert(t, G.move(G.extrude(rect(5.7, 4.9, 0.5, 3), 0.4, { bevel = 0.07 }), CF(0, 14.9, -4.3)))
			for i = 0, 3 do table.insert(t, G.move(G.tube({ V(-2.5, 0, 0), V(-2.35, 0, 0), V(2.35, 0, 0), V(2.5, 0, 0) }, { 0.04, 0.16, 0.16, 0.04 }, { n = 8 }), B * CF(0, 9.2 + i * 0.47, 0.13))) end
			table.insert(t, G.move(G.extrude(rect(5.7, 4.6, 0.4, 3), 0.36, { bevel = 0.07 }), B * CF(0, 4.6, 0)))
			table.insert(t, G.move(G.frame(rect(4.7, 3.6, 0.3, 2), rect(4.4, 3.3, 0.2, 2), 0.48), B * CF(0, 4.6, 0)))
			local both = { rim(PATCH, -0.13, -0.41, 0.12, 0.58, P), plate(PIPES, -0.18, 0.1, 0.12, R), plate(VENTS, -0.18, 0.1, 0.12, R) }
			for i = -1, 1 do table.insert(both, G.move(G.extrude(rect(0.38, 2.9, 0.19, 4), 0.5, { bevel = 0.1 }), F * CF(2.525 + i * 0.61, 2.8, 0))) end
			for _, k in { { HEM, HIP, 0.45, 11.3, 0.9 }, { WAIST, WAIST, 12.4, 16.32, 1.3 } } do -- the cut corners of the coat are smooth, they catch the light. On the chest up to the frame of the window
				table.insert(both, G.skin(function(p, y)
					local a, b, q = k[1], k[2], lerp(0.1, k[5], p)
					local side0, front0 = V(lerp(a[1], b[1], y), 0, lerp(a[4], b[4], y)), V(lerp(a[2], b[2], y), 0, lerp(a[3], b[3], y))
					return side0:Lerp(front0, min(q, 1)) + V(-0.6 * max(0, q - 1), lerp(k[3], k[4], y), 0)
				end, { nu = 4, nv = 5, out = 0.06, deep = 0.12, mid = V(0, 8, 0) }))
			end
			table.insert(t, twin(G.join(unpack(both))))
			return G.join(unpack(t))
		end, LACQUER, "Gloss", MATT)
		s:mesh("machino.blue", function()
			return G.join(G.move(coin(1.3, 0.06, 32), F * CF(0, 9.1, 0.18)), twin(G.join(rim(PATCH, 0, -0.42, 0.16, 0.5, P), rim(PIPES, 0, -0.2, 0.12, 0.24, R), rim(VENTS, 0, -0.2, 0.12, 0.24, R), rim(SLANT, 0, -0.38, 0.15, 0.32, F * CF(0, 0, 0.18)), rim(GRILLE, 0, -0.42, 0.5, 0.44, F, 4))),
				G.tube({ V(-2.3, W0, 1.75), V(-2.3, 15.3, 1.75), V(-1.7, 16, 1.75), V(-0.6, 16.1, 1.75) }, 0.24, { n = 10 }), G.tube({ V(2.35, W1, 1.75), V(2.35, 15.6, 1.75), V(1.75, 15.05, 1.75), V(1.75, W0, 1.75) }, 0.24, { n = 10 }), G.tube({ V(-0.25, W0, 1.7), V(-0.25, W1, 1.7) }, 0.3, { n = 10 })) -- pipes behind the wheels
		end, BLUE, "Gloss")
		s:mesh("machino.white", function()
			local t = copies(dot(0.1, 0.05), beads(WINDOW, -0.25, 0.7, front * CF(0, 0, 0.24)))
			local p = beads(SLANT, -0.19, 0.55, F * CF(0, 0, 0.34))
			for _, q in beads(GRILLE, -0.21, 0.6, F * CF(0, 0, 0.22)) do table.insert(p, q) end
			return G.join(t, twin(copies(dot(0.085, 0.05), p)))
		end, WHITE, "Smooth")
		s:mesh("machino.navy", function()
			local mid = CF(0, (W0 + W1) / 2, WZ + 0.02)
			local t = { bar(WX * 2, W1 - W0, 0.1, mid), G.move(G.frame(rect(WX * 2 + 0.04, W1 - W0 + 0.04, 0), rect(WX * 2 - 0.12, W1 - W0 - 0.12, 0), 1.7), mid * CF(0, 0, 0.87)) }
			table.insert(t, twin(G.join(plate(PATCH, -0.4, 0.1, 0.1, P), plate(GRILLE, -0.4, 0.2, 0.1, F), plate(HIGH, 0, 0.12, 0.2, R), plate(LOW, 0, 0.12, 0.2, R), plate(HIGH2, 0, 0.12, 0.2, R), plate(LOW2, 0, 0.12, 0.2, R))))
			return G.join(unpack(t))
		end, NAVY, "Smooth")
		s:mesh("machino.silver", function()
			local t = { rim(WINDOW, 0, -0.5, 0.8, 0.48, front, 5), G.move(out(G.lathe({ { 1.24, 0 }, { 1.7, 0 }, { 1.7, 0.2 }, { 1.6, 0.3 }, { 1.36, 0.3 }, { 1.24, 0.2 } }, { n = 40, closed = true })), F * CF(0, 9.1, 0.18)) }
			local both = { rim(PATCH, -0.39, -0.47, 0.1, 0.62, P), G.move(coin(0.54, 0.08, 24), F * CF(2.66, 10, 0.18)) }
			-- pipes on the front plate of the side, slats on the back plate
			table.insert(both, G.move(G.tube({ V(-1.6, 7.3, 0.1), V(-1.95, 3.2, 0.1), V(-2.3, 2.4, 0.1), V(-2.9, 2.15, 0.1) }, 0.17, { n = 8 }), R))
			table.insert(both, G.move(G.tube({ V(-1.35, 9.85, 0.1), V(-1.45, 8.1, 0.1) }, 0.2, { n = 8 }), R))
			for i = 0, 5 do table.insert(both, bar(1.3 + 0.05 * (5 - i), 0.34, 0.16, R * CF(2 + 0.02 * (5 - i), 2.6 + i * 0.86, 0.12) * rx(20))) end
			for _, y in { 12.95, 16.85 } do table.insert(both, G.move(coin(0.19, 0.08, 10), CF(2.38, y, -4.5) * ry(180))) end -- screws
			table.insert(both, G.move(coin(0.27, 0.1, 12), B * CF(1.85, 4.6, 0.18)))
			table.insert(t, twin(G.join(unpack(both))))
			return G.join(unpack(t))
		end, SILVER, "Gloss")
		s:mesh("machino.sky", function()
			local t = { rim(SLANT, -0.36, -0.44, 0.1, 0.1, F * CF(0, 0, 0.18)), plate(SLANT, -0.4, 0.08, 0.08, F * CF(0, 0, 0.18)), G.move(G.tube({ V(-1.98, 7.3, 0.1), V(-2.42, 3.6, 0.1), V(-2.75, 2.9, 0.1) }, 0.13, { n = 8 }), R), G.move(G.tube({ V(-1.78, 9.85, 0.1), V(-1.95, 8.1, 0.1) }, 0.13, { n = 8 }), R), bar(1.05, 0.22, 0.2, R * CF(1.85, 9.4, 0.08)), bar(1.05, 0.22, 0.2, R * CF(1.85, 8.95, 0.08)), bar(1.05, 0.22, 0.2, R * CF(1.85, 8.5, 0.08)) }
			return twin(G.join(unpack(t)))
		end, SKY, "Gloss")
		s:mesh("machino.yellow", function()
			local p = {}
			for _, q in beads(PATCH, -0.265, 0.46, P * CF(0, 0, 0.29)) do table.insert(p, q) end
			for _, q in beads(PIPES, -0.4, 1.15, R * CF(0, 0, 0.06)) do table.insert(p, q) end
			for _, q in beads(VENTS, -0.4, 1.2, R * CF(0, 0, 0.06)) do table.insert(p, q) end
			local both = { copies(dot(0.09, 0.05), p), rim(HIGH, 0.09, 0, 0.12, 0.18, R), rim(LOW, 0.09, 0, 0.12, 0.18, R), rim(HIGH2, 0.09, 0, 0.12, 0.18, R), rim(LOW2, 0.09, 0, 0.12, 0.18, R) }
			for i = -1, 1 do table.insert(both, G.move(G.extrude(rect(0.52, 3.04, 0.26, 4), 0.24), F * CF(2.525 + i * 0.61, 2.8, 0))) end
			local rod = { { 0.12, -0.62 } } -- ribbed rods in the shoulders
			for i = 0, 5 do table.insert(rod, { 0.17, -0.58 + i * 0.2 }); table.insert(rod, { 0.17, -0.46 + i * 0.2 }); table.insert(rod, { 0.12, -0.42 + i * 0.2 }) end
			table.insert(both, G.move(G.lathe(rod, { n = 8 }), P * CF(-0.55, 0.02, 0.1)))
			local face = G.arc(0, 0, 1.25, 160, 380, 22) -- the yellow hill in the dial
			for _, q in G.arc(0, -1.35, 2.13, 56.7, 123.3, 8) do table.insert(face, q) end
			return G.join(twin(G.join(unpack(both))), G.move(G.extrude(face, 0.2), F * CF(0, 9.1, 0.18)), G.move(G.extrude(fan(5.86, 6.77, 21.5), 0.1), BAND * CF(0, 0, 3.08)), G.move(G.extrude(fan(5.12, 5.9, 10.6), 0.1), BAND * CF(0, 0, 3)))
		end, YELLOW, "Smooth")
		s:mesh("machino.ink", function() -- base, the gap between the two halves of the coat, on / off marks
			local t = { press(cut(HEM, HEM, 0, 0.06), 0, 0.4), twin(G.tube({ V(5.31, 0.4, 0), V(5.26, 11.35, 0), V(5.19, 11.7, 0), V(4.99, 12.05, 0.2), V(4.75, 12.34, 0.42), V(4.73, 16, 0.42), V(5.01, 16.7, 0.42), V(5.28, 17.45, 0.42), V(5.28, 19.5, 0.42), V(5.23, 19.7, 0.42), V(5.11, 19.86, 0.42), V(4.92, 19.97, 0.42), V(4.6, 20.03, 0.42), V(1.7, 20.03, 0.42) }, 0.055, { n = 6 })) }
			for _, q in { { G.frame(G.circle(0.16, 14), G.circle(0.09, 14), 0.06), -0.5, 0 }, { G.cube(0.09, 0.32, 0.06), 0.5, 0 }, { G.cube(0.17, 0.17, 0.06), 0, 45 } } do table.insert(t, G.move(q[1], F * CF(q[2], 10.98, 0.18) * rz(q[3]))) end
			table.insert(t, twin(G.move(coin(0.62, 0.05, 20), F * CF(2.66, 10, 0.18))))
			-- shadow lines around the smooth plates, slots of the vent
			table.insert(t, G.move(G.extrude(rect(8.04, 6.24, 0.62, 3), 0.1), F * CF(0, 8.25, 0)))
			table.insert(t, G.move(G.extrude(rect(5.84, 5.04, 0.52, 3), 0.1), CF(0, 14.9, -4.3)))
			for _, x in { -1.95, -1.2, 1.2, 1.95 } do table.insert(t, bar(0.5, 3.5, 0.06, CF(x, 14.9, -4.5))) end
			table.insert(t, G.move(G.extrude(rect(5.84, 4.74, 0.42, 3), 0.1), B * CF(0, 4.6, 0)))
			table.insert(t, G.move(G.extrude(rect(5.5, 2.06, 0.3, 3), 0.2), B * CF(0, 9.9, 0)))
			table.insert(t, G.move(G.extrude(half(0.5, 0), 0.08), B * CF(0, 6.42, 0.18) * rz(180)))
			table.insert(t, twin(bar(0.36, 0.07, 0.04, B * CF(1.85, 4.6, 0.29) * rz(35))))

			return G.join(unpack(t))
		end, c(30, 14, 18), "Smooth")
		s:mesh("machino.print", function() -- our own signs: an atom of three rings in the dial, lightning bolts in the small discs. The red edge of the name band
			local function oval(a, b) local t = G.circle(1, 18); for i, p in t do t[i] = { p[1] * a, p[2] * b } end; return t end
			local t = { G.move(G.extrude(fan(5.76, 6.77, 21.9), 0.1), BAND * CF(0, 0, 3.02)), G.move(G.extrude(fan(5.02, 5.9, 11.1), 0.1), BAND * CF(0, 0, 2.94)), twin(bar(0.2, 0.2, 1.5, CF(1.9, 15.95, 2.25))), twin(G.move(zig(0.5, 0.78, 0.08), F * CF(2.66, 10, 0.26))), G.move(coin(0.15, 0.07, 10), F * CF(0, 8.98, 0.28)) }
			for i = 0, 2 do table.insert(t, G.move(G.frame(oval(0.84, 0.34), oval(0.74, 0.24), 0.06), F * CF(0, 8.98, 0.29) * rz(i * 60 + 90))) end
			return G.join(unpack(t))
		end, c(196, 26, 22), "Smooth")

		-- behind the window: five wheels. Every tooth lies in a gap of the next wheel, big ones turn slower, neighbours turn against each other
		local n, geared = s:check("count", 7, 6), s:check("seams", true, false)
		local M, Z = 0.062, 2.5
		local wheel = { { x = -1.86, y = 14.3, n = 12, a = 0 } }
		for i, q in { { -45, 8 }, { 41, 14 }, { -45, 8 }, { 47, 12 } } do -- direction to the next wheel, its teeth
			local p = wheel[i]
			local d, u = M * (p.n + q[2]), (p.a + 360 * 0.34 / p.n - q[1]) * p.n / 360 -- u = how many teeth the last wheel stands beside the line
			wheel[i + 1] = { x = p.x + cos(rad(q[1])) * d, y = p.y + sin(rad(q[1])) * d, n = q[2], a = q[1] + 180 + (0.16 - u) * 360 / q[2] }
		end
		local function cog(k, t) return function() return G.extrude(G.gear(k, M * k + 0.1, M * k - 0.115), t or 0.36, { bevel = 0.03 }) end end
		local function holes(k) return function() local r = M * k; return G.join(coin(0.27, 0.22, 12), G.spin(nil, k > 10 and 5 or 4, "z", function() return G.move(coin(r * 0.2, 0.2, 8), CF(0, r * 0.57, 0)) end)) end end
		local COGS = { SKY, SILVER, SKY, SILVER, SKY }
		for i, w in wheel do
			if i <= n - 2 then
				if i == 2 and not geared then
					s:mesh("machino.printed", cog(w.n, 0.06), c(110, 120, 142), "Smooth", { at = CF(w.x, w.y, WZ + 0.12) * rz(w.a) }) -- the fake: only painted on the back wall, holes and all
					s:mesh("machino.printholes", function() return G.join(coin(0.17, 0.02, 12), G.spin(nil, 4, "z", function() return G.move(coin(M * w.n * 0.2, 0.02, 8), CF(0, M * w.n * 0.57, 0)) end)) end, NAVY, "Smooth", { at = CF(w.x, w.y, WZ + 0.16) * rz(w.a) })
				else
					local g = s:limb("Wheel" .. i, CF(w.x, w.y, Z), "spin z " .. (i % 2 == 1 and -1 or 1) * w.n / 2)
					g:mesh("machino.cog" .. w.n, cog(w.n), COGS[i], "Gloss", { at = rz(w.a) })
					g:mesh("machino.holes" .. w.n, holes(w.n), NAVY, "Smooth", { at = rz(w.a) })
				end
			end
		end
		s:mesh(geared and "machino.axles" or "machino.axles.fake", function()
			local t = {}
			for i, w in wheel do if geared or i ~= 2 then table.insert(t, G.move(G.lathe({ { 0.15, WZ }, { 0.15, Z + 0.24 }, { 0.09, Z + 0.32 } }, { n = 12 }), CF(w.x, w.y, 0) * rx(90))) end end
			-- switch under the window
			local sw = on(V(0, 11.93, 3.72), V(0, 0.72, 0.7))
			table.insert(t, G.move(G.lathe({ { 0.4, -0.2 }, { 0.4, 0.14 }, { 0.32, 0.22 }, { 0.2, 0.24 }, { 0.18, 0.36 } }, { n = 6 }), sw * rx(90)))
			table.insert(t, G.move(G.lathe({ { 0.09, 0 }, { 0.12, 0.62 }, { 0.08, 0.72 } }, { n = 10 }), sw * CF(0, 0, 0.1) * rx(62)))
			return G.join(unpack(t))
		end, METAL, "Chrome", { crease = 30 })
		for q, name in { [-1] = "Left", [1] = "Right" } do -- one small wheel in each shoulder
			local at = q > 0 and P * CF(0.28, -0.18, 0.15) or CF(-P.X, P.Y, P.Z) * ry(-39) * CF(-0.28, -0.18, 0.15)
			local g = s:limb("Shoulder" .. name, at, "spin z " .. q * 6)
			g:mesh("machino.shoulderwheel", function() return G.extrude(G.gear(10, 0.66, 0.49), 0.14, { bevel = 0.02 }) end, SKY, "Gloss")
			g:mesh("machino.shoulderholes", function() return G.join(coin(0.13, 0.1, 10), G.spin(nil, 5, "z", function() return G.move(coin(0.09, 0.08, 8), CF(0, 0.32, 0)) end)) end, NAVY, "Smooth")
		end

		-- the name on the bent yellow band
		for _, q in { { "MA", 12.8 }, { "CHI", -0.3 }, { "NO", -13.2 } } do s:text(BAND * rz(q[2]) * CF(0, 6.3, 3.16), 2.2, 0.95, q[1], { color = BLACK, stroke = false, pad = 0, font = HEAVY }) end
		s:text(BAND * CF(0, 5.47, 3.08), 2, 0.78, s:check("label", "MAN", "MEN"), { color = BLACK, stroke = false, pad = 0, font = HEAVY })

		-- head: six sides, the edge in the middle looks at the viewer
		local h = s:limb("Head", CF(0, 20.6, -0.85), "turn y 5 8")
		local HEX = { { 0, -2.35 }, { 2.06, -1.2 }, { 2.06, 0.85 }, { 0, 2.35 }, { -2.06, 0.85 }, { -2.06, -1.2 } }
		local A = deg(math.atan2(1.5, 2.06))
		local cheek = CF(0, 0, 2.35) * ry(A) -- drawing on the right half of the face, x away from the middle edge
		local function hexagon(d, y) local t = {}; for i, p in offset(HEX, d) do t[i] = V(p[1], y, p[2]) end; return t end
		h:mesh("machino.head", function()
			local top = {}
			for i in HEX do top[i] = V(0, 5.42, 0) end
			return G.join(press(soft(HEX, 0.1, 2), 0.1, 4.6), G.loft({ hexagon(-0.1, 4.9), hexagon(-0.1, 4.99), top }))
		end, RED, "Paint", { crease = 20 })
		h:mesh("machino.face", function() return twin(G.move(G.extrude({ { 0, 0.12 }, { 2.5, 0.12 }, { 2.5, 4.5 }, { 0, 4.5 } }, 0.1), cheek)) end, LACQUER, "Gloss", MATT)
		h:mesh("machino.metal", function() -- edge of the roof, mouth, rings of the eyes, frames of the ears
			local teeth = { rim(box4(0.02, 0.42, 1.84, 1.95), 0, -0.2, 0.24, 0.26, cheek) }
			for i = 1, 3 do table.insert(teeth, bar(1.5, 0.15, 0.16, cheek * CF(0.93, 0.62 + 1.13 * i / 4, 0.03))) end
			table.insert(teeth, G.move(out(G.lathe({ { 0.5, -0.1 }, { 0.68, -0.1 }, { 0.68, 0.16 }, { 0.62, 0.24 }, { 0.54, 0.24 }, { 0.5, 0.16 } }, { n = 28, closed = true })), cheek * CF(1.38, 3.02, 0)))
			table.insert(teeth, G.move(G.extrude(rect(2.05, 2.15, 0.2, 2), 0.3, { bevel = 0.05 }), CF(2.06, 2.75, -0.17) * ry(90)))
			return G.join(press(offset(HEX, 0.1), 4.5, 4.98, 0.05, 0.05), twin(G.join(unpack(teeth))))
		end, METAL, "Chrome", { crease = 30 })
		h:mesh("machino.lines", function() return G.join(press(offset(HEX, 0.08), 4.34, 4.52), press(offset(HEX, 0.07), 0.45, 0.52), twin(bar(1.6, 1.3, 0.08, cheek * CF(0.92, 1.18, 0.04)))) end, NAVY, "Smooth")
		h:mesh("machino.eyes", function() return twin(G.move(out(G.lathe({ { 0.52, 0 }, { 0.5, 0.1 }, { 0.41, 0.13 }, { 0.4, 0.18 }, { 0.31, 0.2 }, { 0.3, 0.25 }, { 0.2, 0.27 }, { 0.19, 0.31 }, { 0.09, 0.32 }, { 0, 0.35 } }, { n = 20 })), cheek * CF(1.38, 3.02, 0))) end, GLASS, "Smooth", { crease = 50 })
		h:mesh("machino.glint", function() return twin(G.move(G.scale(G.super(2, 2, { n = 9 }), 0.4, 0.25, 0.16), cheek * CF(1.21, 3.2, 0.25) * rz(35))) end, c(232, 244, 232), "Smooth")
		h:mesh("machino.dots", function()
			local p = {}
			for i = 0, 4 do table.insert(p, cheek * CF(0.28 + i * 0.5, 0.26, 0.05)); table.insert(p, CF(0, 0, -2.35) * ry(90 + 60.8) * CF(-0.28 - i * 0.44, 0.26, 0)) end
			for i = 0, 3 do table.insert(p, CF(2.06, 0.26, 0.6 - i * 0.52) * ry(90)) end
			for _, y in { 0.75, 1.2, 4.05 } do for _, z in { 0.62, -0.97 } do table.insert(p, CF(2.06, y, z) * ry(90)) end end
			return twin(copies(dot(0.09, 0.05), p))
		end, YELLOW, "Smooth")
		local white = s:check("color", AMBER, c(226, 224, 216))
		for q, name in { [-1] = "Left", [1] = "Right" } do
			local lamp = q > 0 and white or AMBER
			local at = CF(q * 2.12, 1.91, -0.17) * ry(q > 0 and 0 or 180)
			h:mesh("machino.ear", function()
				local t = { { 0, 0 } }
				for i = 0, 7 do for _, p in { { 0.92, 0 }, { 1, 0.05 }, { 1, 0.16 } } do table.insert(t, { p[1], i * 0.21 + p[2] }) end end
				table.insert(t, { 0.92, 1.68 }); table.insert(t, { 0, 1.68 })
				return G.scale(G.lathe(t, { n = 14, arc = 180 }), 1.15, 1, 0.82)
			end, lamp, "Gloss", { at = at, t = 0.25, name = "Ear" .. name })
			h:limb("Lamp" .. name, nil, "glow 0.3 5 up " .. (q > 0 and 0.5 or 0)):mesh("machino.lamp", function() return G.scale(G.lathe({ { 0, 0.03 }, { 0.89, 0.03 }, { 0.89, 1.65 }, { 0, 1.65 } }, { n = 14, arc = 180 }), 1.15, 1, 0.82) end, q > 0 and s.fake.color and c(190, 188, 180) or c(214, 96, 6), "Neon", { at = at })
		end

		-- arms: flat bent tin with a fold in the middle, painted stripes, yellow rivets, hooks
		local ARM = { { 0.58, -9.78 }, { 2.47, -8.48 }, { 1.17, -5.28 }, { 1.78, 0.15 }, { 1.12, 1.5 }, { -0.73, 1.62 }, { -1.84, 0.15 }, { -2.08, -4.15 }, { -1.96, -6.15 } } -- { forward, up } from the shoulder
		local function strip(pts, f, u, turn, high) -- the piece of the arm that lies under a painted stripe
			local w = V2(-sin(rad(turn)), cos(rad(turn)))
			for _, q in { 1, -1 } do
				local t = {}
				local function far(p) return q * ((p[1] - f) * w.X + (p[2] - u) * w.Y) - high / 2 end
				for i, a in pts do
					local b = pts[i % #pts + 1]
					local da, db = far(a), far(b)
					if da <= 0 then table.insert(t, a) end
					if da * db < 0 then local k = da / (da - db); table.insert(t, { lerp(a[1], b[1], k), lerp(a[2], b[2], k) }) end
				end
				pts = t
			end
			return pts
		end
		local STRIPES = { { -0.1, -0.95, -7, 0.24 }, { -0.1, -1.62, -7, 0.24 }, { -0.1, -2.32, -7, 0.24 }, { -0.45, -4.3, -6, 0.24 }, { -0.5, -5.75, 28, 0.24 }, { 0.67, -7.45, 29, 0.24 }, { 0.98, -8.02, 29, 0.24 }, { 1.4, -8.9, 34, 0.2 } }
		local function stripes(list, up, high)
			local t = {}
			for _, q in list do
				local a = rad(q[3])
				for _, k in { { offset(ARM, 0.025), 1.49 }, { offset(ARM, 0.12), 0.15 } } do table.insert(t, G.extrude(strip(k[1], q[1] + sin(a) * up, q[2] - cos(a) * up, q[3], high or q[4]), k[2])) end
			end
			return side(G.join(unpack(t)))
		end
		local function rivets(q) -- along the edges of the outer side, not at the wrist
			local t, p = {}, offset(ARM, -0.33)
			local path, long, step = { p[2], p[3], p[4], p[5], p[6], p[7], p[8], p[9], p[1] }, 0, 0
			for i = 2, #path do long += (V2(path[i][1], path[i][2]) - V2(path[i - 1][1], path[i - 1][2])).Magnitude end
			local n = 29
			local want, gone = long / n * 0.5, 0
			for i = 2, #path do
				local a, b = V2(path[i - 1][1], path[i - 1][2]), V2(path[i][1], path[i][2])
				local l = (b - a).Magnitude
				while want <= gone + l and #t < n do local k = a:Lerp(b, (want - gone) / l); table.insert(t, CF(q * 0.67, k.Y, k.X) * ry(q * 90)); want += long / n end
				gone += l
			end
			return t
		end
		for q, name in { [-1] = "Left", [1] = "Right" } do
			local a = s:limb("Arm" .. name, CF(q * 5.3, 18.65, -0.6), "turn x 3 4" .. (q > 0 and " sine 0.5" or ""))
			local mid = CF(q * 1.36, 0, 0)
			a:mesh("machino.sleeve", function() return side(G.join(G.extrude(soft(ARM, 0.16, 2), 1.36, { bevel = 0.1 }), G.extrude(offset(ARM, 0.1), 0.12))) end, LACQUER, "Gloss", { at = mid, reflect = 0 })
			a:mesh("machino.armstuds", function() return side(G.extrude(soft(offset(ARM, -0.6), 0.2, 2), 1.45)) end, RED, "Paint", { at = mid })
			a:mesh("machino.black" .. name, function() return G.join(G.move(G.lathe({ { 0.38, 0 }, { 0.38, 1.1 } }, { n = 14 }), CF(-q * 1.5, 0, 0) * rz(-90 * q)), stripes(STRIPES, 0), copies(dot(0.22, 0.05, 8), rivets(q)), G.move(coin(0.46, 0.11, 18), CF(q * 0.67, -4.95, 0.42) * ry(q * 90))) end, BLACK, "Smooth", { at = mid })
			a:mesh("machino.stripes" .. name, function() local two = { STRIPES[1], STRIPES[2], STRIPES[4], STRIPES[5], STRIPES[6], STRIPES[7] }; return G.join(stripes(two, 0.18, 0.13), copies(dot(0.155, 0.12, 8), rivets(q)), G.move(coin(0.3, 0.16, 16), CF(q * 0.67, -4.95, 0.42) * ry(q * 90))) end, YELLOW, "Smooth", { at = mid })
			a:mesh("machino.hand" .. name, function()
				local hook = {}
				for i, p in G.arc(2.62, -10.4, 1.08, 150, 356, 11) do hook[i] = V(0, p[2], p[1]) end
				local thick = { 0.42 }
				for i = 2, #hook - 1 do thick[i] = 0.42 end
				table.insert(thick, 0.28)
				local cuff = soft({ { 0.5, -9.86 }, { 2.52, -8.42 }, { 3.6, -9.3 }, { 3.68, -9.85 }, { 3.2, -10.05 }, { 2.4, -9.8 }, { 1.2, -9.95 }, { 0.75, -9.98 } }, 0.25, 3)
				return G.join(G.tube(hook, thick, { n = 12 }), side(G.extrude(cuff, 1.12, { bevel = 0.14 })), G.move(G.lathe({ { 0.74, -0.1 }, { 0.74, 0.02 }, { 0.68, 0.2 }, { 0.52, 0.38 }, { 0.28, 0.5 }, { 0, 0.54 } }, { n = 24 }), CF(q * 0.7, 0.05, 0) * rz(-90 * q)))
			end, METAL, "Chrome", { at = mid })
		end
	end)
end
