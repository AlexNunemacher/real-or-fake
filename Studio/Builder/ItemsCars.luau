--[[ REAL OR FAKE - the cars, first half (the others are in ItemsCarsRare.luau). Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	A car lies along X: nose at -X, tail at +X, the viewer (+Z) sees its left side. About 28 units long, wheels stand on y = 0. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad
	local BLACK, GLASS, RUBBER, SILVER, CHROME = c(18, 19, 24), c(16, 22, 34), c(26, 27, 31), c(128, 133, 142), c(136, 141, 150)

	------------------------------------------------------------------------------------------------ car tools
	local shell = G.shell
	local function pair(S, fn, o) return S.pair(fn, o) end -- a panel on the left AND the right side. fn(s, t) = point on the surface
	local function one(S, fn, o) return S.panel(fn, o) end
	local function lerp(a, b, k) return a + (b - a) * k end

	-- a wheel at x, z (middle of the tire). left = looks at the viewer. rim(sub, r) draws the rim, it faces +Z. idle = movement
	local function wheel(s, name, x, z, r, w, rim, idle, o)
		o = o or {}
		local out = z > 0 and 1 or -1
		local k = s:limb(name, CF(x, r, z) * (out < 0 and ry(180) or CF()), idle)
		k:shCF("tire", CF() * rx(90), r * 2, w, r * 2, RUBBER, "Smooth")
		k:cylZ(0, 0, -w * 0.12, r * 1.5, w * 0.5, o.back or c(34, 36, 42), "Smooth") -- dark inside
		if o.disc ~= false then k:cylZ(0, 0, w * 0.16, r * 1.1, 0.12, c(96, 100, 108), "Chrome") end
		rim(k, r, w)
		return k
	end
	Items.car = { shell = shell, pair = pair, one = one, lerp = lerp, wheel = wheel, BLACK = BLACK, GLASS = GLASS, RUBBER = RUBBER, SILVER = SILVER, CHROME = CHROME } -- also for ItemsCarsRare.luau, which is loaded after this file

	------------------------------------------------------------------------------------------------
	-- BUGNOTTI CHARON: two-tone blue hypercar, silver C on both sides, horseshoe nose, four square lamps on each side
	Items.add("bugnotticharon", { name = "Bugnotti Charon", family = "Cars", level = "Legendary", yaw = 35 }, function(s)
		local SKY, NAVY = c(18, 108, 214), s:check("color", c(12, 24, 82), c(70, 14, 74))
		local FX, RX, FR, RR = -8.1, 8.6, 2.2, 2.35
		local body = shell({
			from = -14, to = 14, low = { { -14, 1.05 }, { -12, 0.95 }, { 11, 1 }, { 14, 1.9 } }, round = { { -14, 0.7 }, { -11, 1.4 }, { 0, 1.1 }, { 8, 1.6 }, { 14, 0.8 } },
			mid = { { -14, 2.95 }, { -13.5, 3.35 }, { -12.6, 3.7 }, { -11, 4.1 }, { -9, 4.45 }, { -7, 4.72 }, { -5, 4.95 }, { -3, 5.05 }, { 6, 5.2 }, { 9, 5.35 }, { 11, 5.2 }, { 13, 4.9 }, { 14, 4.7 } },
			edge = { { -14, 2.8 }, { -13.4, 3.1 }, { -12.5, 3.55 }, { -11, 4.2 }, { -9.5, 4.8 }, { -8, 5.05 }, { -6.5, 4.95 }, { -4, 4.7 }, { -1, 4.6 }, { 2, 4.75 }, { 5, 5.35 }, { 7.5, 5.9 }, { 9.5, 5.8 }, { 11.5, 5.35 }, { 13, 4.95 }, { 14, 4.65 } },
			wide = { { -14, 2.7 }, { -13.8, 3.7 }, { -13.4, 4.5 }, { -12.8, 5.15 }, { -12, 5.6 }, { -11, 5.9 }, { -9.5, 6.12 }, { -8, 6.18 }, { -6, 6 }, { -4, 5.7 }, { -1, 5.55 }, { 2, 5.7 }, { 5, 6.05 }, { 8, 6.32 }, { 10.5, 6.22 }, { 12.5, 5.8 }, { 13.5, 5.4 }, { 14, 5 } },
			arches = { { FX, FR, 2.55 }, { RX, RR, 2.7 } },
		})
		local cabin = shell({
			from = -4.7, to = 12.6, low = 4.3, round = 0.75, bulge = 1.4,
			mid = { { -4.7, 4.9 }, { -3, 5.8 }, { -1.2, 6.72 }, { 0.5, 7.35 }, { 2, 7.55 }, { 4, 7.4 }, { 6.5, 6.85 }, { 9, 6.15 }, { 11, 5.6 }, { 12.6, 5.15 } },
			edge = { { -4.7, 4.75 }, { -3, 5.55 }, { -1.2, 6.4 }, { 0.5, 7 }, { 2, 7.18 }, { 4, 7 }, { 6.5, 6.4 }, { 9, 5.8 }, { 12.6, 5 } },
			wide = { { -4.7, 4.3 }, { -3, 4.15 }, { 0.5, 3.75 }, { 3, 3.55 }, { 6, 3.2 }, { 9, 2.6 }, { 12.6, 1.6 } },
			foot = { { -4.7, 4.6 }, { -2, 4.95 }, { 2, 5.05 }, { 5, 4.9 }, { 8, 4.2 }, { 12.6, 2.6 } },
		})
		local SPLIT = -3.1
		s:mesh("charon.front", function() return body.mesh(-14, SPLIT) end, SKY, "Paint")
		s:mesh("charon.rear", function() return body.mesh(SPLIT, 14) end, NAVY, "Paint")
		s:mesh("charon.cabin", function() return cabin.mesh(-4.7, 12.6) end, NAVY, "Paint")
		s:box(0, 0.55, 0, 25, 2.2, 8, BLACK, "Smooth") -- floor and wheel wells
		-- the silver C: over the window, down behind the door, along the sill to the front wheel
		local CX = { { -4.5, 4.95 }, { -3.1, 5.62 }, { -1.2, 6.5 }, { 0.5, 7.08 }, { 2, 7.24 }, { 3.6, 6.98 }, { 4.9, 6.25 }, { 5.55, 5.3 }, { 5.7, 4.2 }, { 5.35, 3.2 }, { 4.45, 2.35 }, { 2.9, 1.8 }, { 0.5, 1.5 }, { -2.4, 1.36 }, { -5.3, 1.3 } }
		s:mesh("charon.cline", function()
			local pts = {}
			local function at(i) local q = CX[math.clamp(i, 1, #CX)]; return q[1], q[2] end
			for i = 1, #CX - 1 do for j = 0, 3 do
				local t = j / 4
				local x0, y0 = at(i - 1); local x1, y1 = at(i); local x2, y2 = at(i + 1); local x3, y3 = at(i + 2)
				local function cr(a, b, d, e) return 0.5 * (2 * b + (d - a) * t + (2 * a - 5 * b + 4 * d - e) * t * t + (3 * b - a - 3 * d + e) * t * t * t) end
				local x, y = cr(x0, x1, x2, x3), cr(y0, y1, y2, y3)
				local z = y > body.line.edge(x) - 0.3 and cabin.side(x, y).Z or body.side(x, y).Z
				if y > 4.3 and y < body.line.edge(x) then z = max(z, body.side(x, y).Z) end
				table.insert(pts, V(x, y, z + 0.04))
			end end
			table.insert(pts, V(-5.3, 1.3, body.side(-5.3, 1.3).Z + 0.04))
			return G.both(G.tube(pts, 0.2, { n = 8 }))
		end, CHROME, "Chrome")
		-- door in the light blue, behind it the big dark air scoop
		local doorEnd = G.curve({ { 1.3, 1.2 }, { 1.7, 2.1 }, { 2.4, 3.05 }, { 3.4, 3.65 }, { 4.7, 3.5 } })
		local scoopEnd = G.curve({ { 1.3, 1.6 }, { 1.75, 2.8 }, { 2.4, 4.5 }, { 3.2, 5.3 }, { 4.2, 5.65 }, { 4.9, 5.55 } })
		s:mesh("charon.door", function() return pair(body, function(p, t) local y = lerp(1.42, body.line.edge(0) - 0.12, t); return body.side(lerp(SPLIT - 0.05, doorEnd(y), p), y) end, { nu = 10, nv = 8, out = 0.1 }) end, SKY, "Paint")
		s:mesh("charon.scoop", function() return pair(body, function(p, t) local y = lerp(1.7, 4.75, t); return body.side(lerp(doorEnd(y) - 0.1, scoopEnd(y), p), y) end, { nu = 5, nv = 8, out = 0.05 }) end, BLACK, "Stud", { bump = 0.4 })
		s:mesh("charon.handle", function() return pair(body, function(p, t) return body.side(lerp(1.7, 2.7, p), lerp(3.72, 3.95, t)) end, { nu = 2, nv = 1, out = 0.2 }) end, Items.shade(SKY, 0.55), "Smooth")
		-- glass
		s:mesh("charon.windshield", function() return one(cabin, function(p, t) local x = lerp(-4.55, -0.35, p); return cabin.top(x, lerp(-1, 1, t) * (cabin.line.wide(x) - 0.35)) end, { nu = 8, nv = 10, out = 0.05 }) end, GLASS, "Gloss")
		s:mesh("charon.windows", function() return pair(cabin, function(p, t) local x = lerp(-3.7, 4.55, p); return cabin.side(x, lerp(4.72, cabin.line.edge(x) - 0.42, t)) end, { nu = 10, nv = 4, out = 0.05 }) end, GLASS, "Gloss")
		for _, z in { -1, 1 } do s:part(CF(-4.0, 5.33, z * 1.5) * ry(z * 8) * rz(24), 0.16, 0.12, 2.6, BLACK, "Smooth") end -- wipers
		-- nose: horseshoe, badge, lamps, air intakes, silver line, splitter
		local function shoe(k) -- outline seen from the front
			local t = {}
			for _, q in G.arc(0, 0.62, 1.16 + k, 0, 180, 16) do table.insert(t, q) end
			table.insert(t, { -1.02 - k, -0.7 }); table.insert(t, { -0.78 - k * 0.8, -1.36 - k }); table.insert(t, { 0.78 + k * 0.8, -1.36 - k }); table.insert(t, { 1.02 + k, -0.7 })
			return t
		end
		local nose = CF(-14, 2.22, 0) * ry(-90) * rx(-13)
		s:mesh("charon.shoe", function() return G.frame(shoe(0.24), shoe(0), 0.75, { bevel = 0.09 }) end, CHROME, "Chrome", { at = nose })
		s:mesh("charon.grille", function() return G.extrude(shoe(0.05), 0.5) end, BLACK, "Stud", { at = nose * CF(0, 0, -0.02), bump = 0.35 })
		s:shCF("oval", nose * CF(0, 1.05, 0.3) * rx(90), 0.9, 0.12, 0.5, c(196, 24, 34), "Gloss")
		s:mesh("charon.lamps", function() return pair(body, function(p, t) local z = lerp(2.35, 5.15, p); return body.front(z, lerp(2.82 + 0.13 * (z - 2.35), 3.3 + 0.2 * (z - 2.35), t)) end, { nu = 7, nv = 2, out = 0.06 }) end, c(24, 27, 36), "Gloss")
		local eyes = s:check("count", 4, 3)
		local light = s:limb("Lamps", CF(), "glow 0.45 5 up")
		light:mesh(eyes == 4 and "charon.leds" or "charon.leds.fake", function()
			local list = {}
			for i = 1, eyes do
				local z = 2.62 + (i - 1) * 2.35 / eyes
				table.insert(list, G.skin(function(p, t) local q = z + p * 0.44; return body.front(q, lerp(2.93 + 0.13 * (q - 2.35), 3.2 + 0.2 * (q - 2.35), t)) end, { nu = 1, nv = 1, out = 0.13, mid = body.mid }))
			end
			return G.both(G.join(table.unpack(list)))
		end, c(236, 244, 255), "Neon")
		s:mesh("charon.intakes", function() return pair(body, function(p, t) local z = lerp(1.75, 5.1, p); return body.front(z, lerp(1.42, 2.28 - 0.08 * (z - 1.75), t)) end, { nu = 7, nv = 2, out = 0.05 }) end, BLACK, "Stud", { bump = 0.35 })
		s:mesh("charon.lip", function() return pair(body, function(p, t) local z = lerp(1.5, 5.5, p); return body.front(z, lerp(1.2, 1.38, t)) end, { nu = 7, nv = 1, out = 0.16 }) end, CHROME, "Chrome")
		s:mesh("charon.splitter", function()
			local t = {}
			for i = 0, 10 do local x = lerp(-14.25, -10.9, (i / 10) ^ 1.6); table.insert(t, { x, body.line.wide(x + 0.25) - 0.1 }) end
			local o = {}
			for _, p in t do table.insert(o, { p[1], p[2] }) end
			for i = #t, 1, -1 do table.insert(o, { t[i][1], -t[i][2] }) end
			return G.extrude(o, 0.35, { up = true })
		end, NAVY, "Smooth", { at = CF(0, 0.62, 0) })
		-- sill, mirrors, line over the roof
		s:mesh("charon.skirt", function() return pair(body, function(p, t) return body.side(lerp(-5.4, 5.8, p), lerp(0.75, 1.15, t)) end, { nu = 8, nv = 1, out = 0.18 }) end, BLACK, "Smooth")
		for _, z in { -1, 1 } do
			s:shCF("egg", CF(-2.55, 5.45, z * 6.15) * ry(z * -12), 1, 0.72, 1.5, NAVY, "Paint", { bump = 0.5 })
			s:beam(V(-2.5, 5.0, z * 5), V(-2.5, 5.35, z * 5.8), 0.3, 0.2, BLACK, "Smooth")
		end
		s:mesh("charon.spine", function() return one(cabin, function(p, t) return cabin.top(lerp(-0.2, 7.2, p), lerp(-0.13, 0.13, t)) end, { nu = 12, nv = 1, out = 0.16 }) end, CHROME, "Chrome")
		s:mesh("charon.hoodline", function() return pair(body, function(p, t) local x = lerp(-12.9, -4.9, p); local z = lerp(1.35, 3.9, p ^ 0.7); return body.top(x, z + t * 0.09) end, { nu = 14, nv = 1, out = 0.03 }) end, Items.shade(SKY, 0.4), "Smooth")
		-- engine under the back window: dark bay with two silver pipes
		s:mesh("charon.bay", function() return one(cabin, function(p, t) local x = lerp(5.4, 11.6, p); return cabin.top(x, lerp(-1, 1, t) * lerp(1.9, 1, p)) end, { nu = 6, nv = 4, out = 0.05 }) end, BLACK, "Stud", { bump = 0.5 })
		for _, z in { -0.55, 0.55 } do s:mesh("charon.pipe" .. (z < 0 and "R" or "L"), function() local pts = {}; for i = 0, 8 do local x = lerp(6, 10.8, i / 8); table.insert(pts, V(x, cabin.top(x, 0).Y + 0.2, z * lerp(1.5, 0.8, i / 8))) end; return G.tube(pts, 0.26, { n = 10 }) end, CHROME, "Chrome") end
		-- tail: dark panel, one thin red light over the whole width, name, exhaust, diffuser, wing that rises and lowers
		s:mesh("charon.tail", function() return one(body, function(p, t) return body.back(lerp(-4.9, 4.9, p), lerp(2.2, 4.25, t)) end, { nu = 12, nv = 3, out = 0.05 }) end, BLACK, "Stud", { bump = 0.4 })
		s:mesh("charon.redline", function() return one(body, function(p, t) return body.back(lerp(-4.92, 4.92, p), lerp(3.55, 3.74, t)) end, { nu = 12, nv = 1, out = 0.14 }) end, c(255, 34, 40), "Neon")
		s:text(CF(14.12, 3.05, 0) * ry(90), 5, 0.62, s:check("label", "BUGNOTTI", "BUGNOTI"), { color = CHROME, stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		for _, z in { -0.75, 0.75 } do s:shCF("soft", CF(13.95, 1.75, z), 0.9, 0.75, 1.3, CHROME, "Chrome"); s:shCF("soft", CF(14.12, 1.75, z), 0.7, 0.5, 1.02, BLACK, "Smooth") end
		s:box(13, 0.95, 0, 1.6, 0.3, 8.6, BLACK, "Smooth")
		for i = -3, 3 do s:box(13.35, 0.7, i * 1.25, 1.3, 0.75, 0.14, BLACK, "Smooth") end
		local wing = s:limb("Wing", CF(12.7, 5.2, 0), "slide y 0.75 9 hold")
		wing:mesh("charon.wing", function() local t = {}; for i = 0, 10 do local z = lerp(-4.9, 4.9, i / 10); table.insert(t, { z, 0.75 - 0.35 * (z / 4.9) ^ 2 }) end; for i = 10, 0, -1 do local z = lerp(-4.9, 4.9, i / 10); table.insert(t, { z, -0.75 - 0.5 * (z / 4.9) ^ 2 }) end; return G.move(G.extrude(t, 0.26, { up = true, bevel = 0.06 }), ry(-90)) end, NAVY, "Paint", { at = CF(0.05, 0.05, 0) })
		for _, z in { -2.2, 2.2 } do wing:box(-0.2, -0.95, z, 0.9, 1.1, 0.22, BLACK, "Smooth") end
		-- wheels: ten thin arms in pairs, blue brakes. The front wheels steer a little
		local arms = s:check("seams", 5, 4)
		local function rim(k, r, w)
			k:box(-r * 0.42, r * 0.1, w * 0.24, 0.55, r * 0.5, 0.2, SKY, "Smooth") -- brake
			k:mesh("charon.rim", function() return G.move(G.lathe({ { 0.66, 0 }, { 0.71, 0 }, { 0.71, 0.1 }, { 0.66, 0.06 } }, { n = 40, closed = true }), rx(90)) end, CHROME, "Chrome", { size = V(r, r, r * 1.2), at = CF(0, 0, w * 0.36) })
			k:mesh(arms == 5 and "charon.arms" or "charon.arms.fake", function()
				local function arm(a) return G.extrude({ { -0.045, 0.1 }, { 0.045, 0.1 }, { 0.035 + a, 0.68 }, { -0.035 + a, 0.68 } }, 0.06, { bevel = 0.012 }) end
				return G.join(G.spin(G.join(arm(0.12), arm(-0.12)), arms, "z"), G.move(G.extrude(G.circle(0.15, 20), 0.09), CF(0, 0, 0.01)))
			end, SILVER, "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.4) })
			k:cylZ(0, 0, w * 0.44, r * 0.2, 0.1, BLACK, "Smooth")
		end
		wheel(s, "FrontLeft", FX, 5.2, FR, 1.8, rim, "turn y 13 7")
		wheel(s, "FrontRight", FX, -5.2, FR, 1.8, rim, "turn y 13 7")
		wheel(s, "RearLeft", RX, 5.2, RR, 2.1, rim)
		wheel(s, "RearRight", RX, -5.2, RR, 2.1, rim)
	end)

	------------------------------------------------------------------------------------------------ more car tools
	local floor = math.floor
	-- a body from own cross sections, for cars that are not round everywhere (G.shell is round everywhere). Read the lines off the photos.
	-- rows = half a cross section, from the lower edge outside, up, and in to the middle: { height, half width, steps, bow }.
	-- height and half width are numbers, lines { {x, value}, ... } or functions of x. steps = how fine up to the next row, bow = how far the surface bulges out in between
	-- from, to = nose and tail, arches = wheel cut-outs { { x, y, radius }, ... }, at = more places x that need a cross section
	-- Gives back .mesh(x0, x1), .side(x, y), .top(x, z), .at(x, s) with s = 1 .. number of rows, .panel and .pair like G.shell
	local function line(v) return type(v) == "table" and G.curve(v) or type(v) == "function" and v or function() return v or 0 end end
	local function ribs(o)
		local R, S, lastX, last = {}, {}, nil, nil
		for i, q in o.rows do R[i] = { line(q[1]), line(q[2]), q[3] or 1, line(q[4]) } end
		local function between(x, i, q)
			local a, b = R[i], R[min(i + 1, #R)]
			local y0, z0, y1, z1 = a[1](x), a[2](x), b[1](x), b[2](x)
			local l, e = max(sqrt((y1 - y0) ^ 2 + (z1 - z0) ^ 2), 1e-6), a[4](x) * 4 * q * (1 - q)
			return y0 + (y1 - y0) * q - (z1 - z0) / l * e, z0 + (z1 - z0) * q + (y1 - y0) / l * e
		end
		local function rib(x)
			if x == lastX then return last end
			local t = {}
			for i = 1, #R - 1 do for k = 0, R[i][3] - 1 do local y, z = between(x, i, k / R[i][3]); table.insert(t, { y, z }) end end
			table.insert(t, { R[#R][1](x), R[#R][2](x) })
			lastX, last = x, t
			return t
		end
		function S.at(x, s, side) local i = math.clamp(math.floor(s), 1, #R - 1); local y, z = between(x, i, s - i); return V(x, y, side == -1 and -z or z) end
		function S.side(x, y)
			local t = rib(x)
			if y <= t[1][1] then return V(x, y, t[1][2]) end
			local best = t[1][2]
			for i = 1, #t - 1 do
				local a, b = t[i], t[i + 1]
				if y >= a[1] and y <= b[1] then return V(x, y, lerp(a[2], b[2], (y - a[1]) / max(b[1] - a[1], 1e-6))) end
				if b[1] > a[1] then best = b[2] end
			end
			return V(x, y, best)
		end
		function S.top(x, z)
			local t, q = rib(x), abs(z)
			for i = #t, 2, -1 do local a, b = t[i], t[i - 1]; if q >= a[2] and q <= b[2] then return V(x, lerp(a[1], b[1], (q - a[2]) / max(b[2] - a[2], 1e-6)), z) end end
			return V(x, t[1][1], z)
		end
		local function cut(x) local y = -1e9; for _, a in o.arches or {} do local d = abs(x - a[1]); if d < a[3] then y = max(y, a[2] + sqrt(a[3] ^ 2 - d * d)) end end; return y end
		function S.mid(p) local x = math.clamp(p.X, o.from + 0.5, o.to - 0.5); local t = rib(x); return V(x, (t[1][1] + t[#t][1]) / 2, 0) end
		function S.mesh(x0, x1, step)
			local xs = { x0, x1 }
			local function put(x) if x > x0 + 0.02 and x < x1 - 0.02 then table.insert(xs, x) end end
			step = step or 0.7
			for i = 1, math.floor((x1 - x0) / step) do put(x0 + i * step) end
			for _, x in o.at or {} do put(x) end
			for _, a in o.arches or {} do for i = 0, 12 do put(a[1] - cos(rad(180 / 12 * i)) * a[3] * 0.9999) end; put(a[1] - a[3] - 0.03); put(a[1] + a[3] + 0.03) end
			table.sort(xs)
			local rows = {}
			for i, x in xs do if i == 1 or x - xs[i - 1] > 0.025 then
				local L, half, row = cut(x), {}, {}
				for k, p in rib(x) do half[k] = p[1] < L and V(x, L, S.side(x, L).Z) or V(x, p[1], p[2]) end
				for _, p in half do table.insert(row, p) end
				for k = #half - 1, 1, -1 do table.insert(row, V(half[k].X, half[k].Y, -half[k].Z)) end
				table.insert(rows, row)
			end end
			return G.loft(rows)
		end
		function S.panel(fn, p) p = p or {}; p.mid = p.mid or S.mid; return G.skin(fn, p) end
		function S.pair(fn, p) return G.both(S.panel(fn, p)) end
		S.from, S.to = o.from, o.to
		return S
	end
	-- a smooth line through these points (any number of values each), n steps between two of them
	local function path(q, n, closed)
		local out, N = {}, #q
		local function at(i) return q[closed and (i - 1) % N + 1 or math.clamp(i, 1, N)] end
		for i = 1, closed and N or N - 1 do for j = 0, n - 1 do
			local t, p, a, b, d, e = j / n, {}, at(i - 1), at(i), at(i + 1), at(i + 2)
			for k = 1, #b do p[k] = 0.5 * (2 * b[k] + (d[k] - a[k]) * t + (2 * a[k] - 5 * b[k] + 4 * d[k] - e[k]) * t * t + (3 * b[k] - a[k] - 3 * d[k] + e[k]) * t * t * t) end
			table.insert(out, p)
		end end
		if not closed then table.insert(out, q[N]) end
		return out
	end
	-- a closed outline with round corners. q = { {a, b, radius}, ... }, step = distance of the points on the straight parts
	local function rounded(q, r, step)
		local out, n = {}, #q
		local function to(b, e, k) local x, y = e[1] - b[1], e[2] - b[2]; local l = sqrt(x * x + y * y); k = min(k, l * 0.48) / l; return { b[1] + x * k, b[2] + y * k } end
		for i, b in q do
			local a, d = q[(i - 2) % n + 1], q[i % n + 1]
			local R = b[3] or r
			local p, e = to(b, a, R), to(b, d, R)
			if R <= 0 then table.insert(out, { b[1], b[2] }) else for k = 0, 4 do local t = k / 4; local u = 1 - t; table.insert(out, { u * u * p[1] + 2 * u * t * b[1] + t * t * e[1], u * u * p[2] + 2 * u * t * b[2] + t * t * e[2] }) end end
			local f = to(d, b, d[3] or r)
			local l = sqrt((f[1] - e[1]) ^ 2 + (f[2] - e[2]) ^ 2)
			local m = math.floor(l / (step or 0.6))
			for k = 1, m - 1 do table.insert(out, { lerp(e[1], f[1], k / m), lerp(e[2], f[2], k / m) }) end
		end
		return out
	end
	-- a plate with a hole that lies on any surface. out, hole = outlines around the same middle (corners that have to stay sharp: corner = true, or o.exact for all points).
	-- on(a, b, d) = point of the surface, d = how far above it
	local function holed(out, hole, on, o)
		o = o or {}
		local mx, my = 0, 0
		for _, p in hole do mx += p[1] / #hole; my += p[2] / #hole end
		if o.mid then mx, my = o.mid[1], o.mid[2] end
		local as = {}
		if not o.exact then for i = 0, (o.n or 40) - 1 do table.insert(as, 2 * math.pi * i / (o.n or 40) + 0.013) end end
		for _, q in { out, hole } do for _, p in q do if #q <= 12 or p.corner or o.exact then table.insert(as, math.atan2(p[2] - my, p[1] - mx) % (2 * math.pi)) end end end
		table.sort(as)
		local function cast(q, a) -- how far is the outline from the middle in this direction
			local x, y, best = cos(a), sin(a), 0
			for i, p in q do
				local e = q[i % #q + 1]
				local ax, ay, bx, by = p[1] - mx, p[2] - my, e[1] - p[1], e[2] - p[2]
				local d = x * by - y * bx
				if abs(d) > 1e-9 then local t, u = (ax * by - ay * bx) / d, (ax * y - ay * x) / d; if t > 0 and u >= -1e-4 and u <= 1.0001 then best = max(best, t) end end
			end
			return best
		end
		local m, A, B, K, N, front, deep = { v = {}, f = {} }, {}, {}, o.rings or 2, 0, o.out or 0, o.deep or 0.2
		local function vert(p) table.insert(m.v, p) return #m.v end
		for i = 0, K do A[i], B[i] = {}, {} end
		for i, a in as do if i == 1 or a - as[i - 1] > (o.exact and 0.008 or 1e-3) then
			N += 1
			local r0, r1 = cast(hole, a), cast(out, a)
			for k = 0, K do local r = lerp(r0, r1, k / K); local x, y = mx + cos(a) * r, my + sin(a) * r; A[k][N], B[k][N] = vert(on(x, y, front)), vert(on(x, y, front - deep)) end
		end end
		local function quad(a, b, d, e) table.insert(m.f, { a, b, d }); table.insert(m.f, { a, d, e }) end
		for i = 1, N do
			local j = i % N + 1
			for k = 0, K - 1 do quad(A[k][i], A[k + 1][i], A[k + 1][j], A[k][j]); quad(B[k][i], B[k][j], B[k + 1][j], B[k + 1][i]) end
			quad(A[K][i], B[K][i], B[K][j], A[K][j]); quad(A[0][i], A[0][j], B[0][j], B[0][i])
		end
		return m
	end
	-- the same without a hole
	local function plate(out, on, o)
		o = o or {}
		local mx, my, m, front, deep, K = 0, 0, { v = {}, f = {} }, o.out or 0, o.deep or 0.2, o.rings or 3
		for _, p in out do mx += p[1] / #out; my += p[2] / #out end
		if o.mid then mx, my = o.mid[1], o.mid[2] end
		local function vert(p) table.insert(m.v, p) return #m.v end
		local a0, b0, A, B = vert(on(mx, my, front)), vert(on(mx, my, front - deep)), {}, {}
		for k = 1, K do A[k], B[k] = {}, {}; for i, p in out do local x, y = lerp(mx, p[1], k / K), lerp(my, p[2], k / K); A[k][i], B[k][i] = vert(on(x, y, front)), vert(on(x, y, front - deep)) end end
		local function tri(a, b, d) table.insert(m.f, { a, b, d }) end
		for i = 1, #out do
			local j = i % #out + 1
			tri(a0, A[1][i], A[1][j]); tri(b0, B[1][j], B[1][i])
			for k = 1, K - 1 do tri(A[k][i], A[k + 1][i], A[k + 1][j]); tri(A[k][i], A[k + 1][j], A[k][j]); tri(B[k][i], B[k][j], B[k + 1][j]); tri(B[k][i], B[k + 1][j], B[k + 1][i]) end
			tri(A[K][i], B[K][i], B[K][j]); tri(A[K][i], B[K][j], A[K][j])
		end
		return m
	end
	-- a wire along flat points, on(a, b) puts them on the surface. step = a point at least that often, so that it does not sink into curved places
	local function wire(q, on, r, closed, o)
		o = o or {}
		local t = {}
		for i, p in q do
			local e = q[i + 1] or closed and q[1]
			table.insert(t, on(p[1], p[2]))
			if e then local m = math.ceil(sqrt((e[1] - p[1]) ^ 2 + (e[2] - p[2]) ^ 2) / (o.step or 99)); for k = 1, m - 1 do table.insert(t, on(lerp(p[1], e[1], k / m), lerp(p[2], e[2], k / m))) end end
		end
		return G.tube(t, r, { n = o.n or 6, closed = closed, flat = o.flat })
	end
	-- a thin curved sheet through points read off the photos, for wavy bodies. q[i][j] = { x, y, z }: i = along, j = across, the same number of points in every line
	-- sharp = { [j] = true }: the sheet has an edge along these lines. Gives back .at(i, j) = the point there (i, j may lie between two lines)
	-- and .mesh({ along =, across = steps between two lines, across may be a list, from =, to = first and last i, first =, last = first and last j, deep = thickness, mid = like G.skin })
	local function net(q, sharp)
		local N, M, S = #q, #q[1], {}
		sharp = sharp or {}
		local function P(i, j) local p = q[i][j]; return V(p[1], p[2], p[3]) end
		local function slope(a, b, d) local g, h = max((b - a).Magnitude, 1e-4), max((d - b).Magnitude, 1e-4); return ((d - b) / h * g + (b - a) / g * h) / (g + h) end
		local function smooth(a, b, d, e, t) -- from b to d, a and e = the neighbours (nil at an end)
			local l = max((d - b).Magnitude, 1e-4)
			local k, u, v = (d - b) / l, a and slope(a, b, d), e and slope(b, d, e)
			local m, n = u or (v and 1.5 * k - 0.5 * v) or k, v or (u and 1.5 * k - 0.5 * u) or k
			local t2, t3 = t * t, t * t * t
			return b * (2 * t3 - 3 * t2 + 1) + m * l * (t3 - 2 * t2 + t) + d * (3 * t2 - 2 * t3) + n * l * (t3 - t2)
		end
		function S.at(i, j)
			local a, b = math.clamp(math.floor(i), 1, N - 1), math.clamp(math.floor(j), 1, M - 1)
			local function along(n) return smooth(a > 1 and P(a - 1, n) or nil, P(a, n), P(a + 1, n), a + 2 <= N and P(a + 2, n) or nil, i - a) end
			return smooth(b > 1 and not sharp[b] and along(b - 1) or nil, along(b), along(b + 1), b + 2 <= M and not sharp[b + 1] and along(b + 2) or nil, j - b)
		end
		function S.mesh(o)
			local js, i0, i1, last = {}, o.from or 1, o.to or N, o.last or M
			for j = o.first or 1, last - 1 do local n = type(o.across) == "table" and o.across[j] or o.across or 2; for k = 0, n - 1 do table.insert(js, j + k / n) end end
			table.insert(js, last)
			return G.skin(function(p, t) local g = t * (#js - 1); local k = min(math.floor(g + 1e-6), #js - 2); return S.at(lerp(i0, i1, p), lerp(js[k + 1], js[k + 2], g - k)) end, { nu = math.floor((i1 - i0) * (o.along or 2) + 0.5), nv = #js - 1, out = o.out or 0, deep = o.deep or 0.2, mid = o.mid })
		end
		return S
	end
	-- finds a place on a net from two of its coordinates. ka, kb = "X", "Y" or "Z", range = { first i, last i, first j, last j } where to look, mid = a point inside (or a function)
	-- gives back on(a, b, d) = the point of the surface with these two coordinates, lifted by d. Fits holed, plate and wire
	local function finder(S, ka, kb, range, mid)
		local i0, i1, j0, j1, nodes = range[1], range[2], range[3], range[4], nil
		return function(a, b, d)
			if not nodes then nodes = {}; for i = i0, i1, 0.5 do for j = j0, j1, 0.5 do local p = S.at(i, j); table.insert(nodes, { i, j, p[ka], p[kb] }) end end end
			local i, j, best = i0, j0, 1e9
			for _, q in nodes do local e = (q[3] - a) ^ 2 + (q[4] - b) ^ 2; if e < best then i, j, best = q[1], q[2], e end end
			local p, u, v
			for k = 1, 7 do
				p = S.at(i, j)
				u, v = (S.at(min(i + 0.02, i1), j) - S.at(max(i - 0.02, i0), j)) / (min(i + 0.02, i1) - max(i - 0.02, i0)), (S.at(i, min(j + 0.02, j1)) - S.at(i, max(j - 0.02, j0))) / (min(j + 0.02, j1) - max(j - 0.02, j0))
				local ea, eb, q = a - p[ka], b - p[kb], u[ka] * v[kb] - u[kb] * v[ka]
				if abs(ea) + abs(eb) < 1e-3 or abs(q) < 1e-6 or k == 7 then break end
				i = math.clamp(i + math.clamp((ea * v[kb] - eb * v[ka]) / q, -0.6, 0.6), i0, i1)
				j = math.clamp(j + math.clamp((eb * u[ka] - ea * u[kb]) / q, -0.6, 0.6), j0, j1)
			end
			if not d or d == 0 then return p end
			local n = u:Cross(v).Unit
			if n:Dot(p - (type(mid) == "function" and mid(p) or mid)) < 0 then n = -n end
			return p + n * d
		end
	end
	-- takes the hidden back side away from panels made by skin, net, holed or plate: half the triangles. Only for outer panels with something dark or lined behind them
	local function hollow(m)
		local r, id = { v = {}, f = {} }, {}
		for _, t in m.f do if t[1] % 2 == 1 or t[2] % 2 == 1 or t[3] % 2 == 1 then
			local n = {}
			for k, i in t do if not id[i] then table.insert(r.v, m.v[i]); id[i] = #r.v end; n[k] = id[i] end
			table.insert(r.f, n)
		end end
		return r
	end
	-- keeps the studs of flat shapes in form. The game decides in the box around a shape from which side it lays the studs on, in a low wide box they get smeared over slopes.
	-- spots = hidden places (inside a tire, under the roof): tiny triangles there make the box higher
	local function steady(m, ...)
		for _, p in { ... } do local k = #m.v; for _, d in { V(0, 0, 0), V(0.03, 0, 0), V(0, 0, 0.03) } do table.insert(m.v, p + d) end; table.insert(m.f, { k + 1, k + 2, k + 3 }) end
		return m
	end
	-- a bar with its own cross section along flat points, for bumpers. q = { { x, y, z, size }, ... }, h = height, w = how far it bulges out, away from the point mid
	-- zone: nil = the whole bar, "top", "line", "low" = its three stripes. Sky above, a dark horizon and the ground below make it look like polished chrome
	local ZONES = {
		all = { { -0.94, -0.1 }, { -1, 0.15 }, { -0.86, 0.6 }, { -0.5, 0.92 }, { 0, 1 }, { 0.5, 0.92 }, { 0.86, 0.6 }, { 1, 0.15 }, { 0.94, -0.1 } },
		top = { { 0.16, 0 }, { 0.16, 0.985 }, { 0.5, 0.92 }, { 0.86, 0.6 }, { 1, 0.15 }, { 0.94, -0.1 } },
		line = { { -0.16, 0.6 }, { -0.16, 0.985 }, { 0.16, 0.985 }, { 0.16, 0.6 } },
		low = { { -0.94, -0.1 }, { -1, 0.15 }, { -0.86, 0.6 }, { -0.5, 0.92 }, { -0.16, 0.985 }, { -0.16, 0 } },
	}
	local function bumper(q, h, w, mid, zone)
		local rows = {}
		for i, p in q do
			local a, b = q[max(i - 1, 1)], q[min(i + 1, #q)]
			local t = V(b[1] - a[1], 0, b[3] - a[3]).Unit
			local n = V(t.Z, 0, -t.X)
			if n:Dot(V(p[1], 0, p[3]) - mid) < 0 then n = -n end
			local o, k, row = V(p[1], p[2], p[3]), p[4] or 1, {}
			for _, e in ZONES[zone or "all"] do table.insert(row, o + V(0, e[1] * h / 2 * k, 0) + n * (e[2] * w * k)) end
			rows[i] = row
		end
		return G.loft(rows)
	end
	-- half cross sections, the middle (z = 0) first -> whole ones from the left edge to the right edge
	local function whole(q)
		local out = {}
		for i, h in q do
			local r = {}
			for j = #h, 1, -1 do table.insert(r, h[j]) end
			for j = 2, #h do table.insert(r, { h[j][1], h[j][2], -h[j][3] }) end
			out[i] = r
		end
		return out
	end

	------------------------------------------------------------------------------------------------
	-- MUSTANK: red muscle car with two white stripes, straight fastback, wide dark grille, three upright red bars in every tail light
	Items.add("mustank", { name = "Mustank", family = "Cars", level = "Epic", yaw = 35 }, function(all)
		local RED, WHITE = c(172, 17, 29), all:check("color", c(236, 233, 226), c(238, 212, 150))
		local LACK = c(160, 8, 16) -- the same red for smooth parts, which come out lighter
		local DARK, NIGHT, SEAT = Items.shade(RED, 0.3), c(26, 27, 32), c(46, 47, 55)
		local TRIM, BRIGHT, SHADE, LOW = c(150, 156, 168), c(162, 169, 182), c(62, 66, 78), c(120, 124, 133) -- chrome: normal, the sky in it, the dark horizon, the ground
		local FX, RX, R = -9.1, 7.55, 1.97
		local label, bars, over = all:check("label", "MUSTANK", "MUSTANC"), all:check("count", 3, 2), all:check("seams", true, false)
		local s = all:limb("Body", CF(), "turn x 0.8 2; slide y 0.03 1") -- the engine runs: everything but the wheels rocks a little
		local function block(w, h, d, r, b) return G.extrude(G.roundRect(w, h, r, 3), d, { bevel = b }) end -- box with round corners, faces +Z
		------------------------------ body, lines read off the photos
		local body = ribs({
			from = -14.1, to = 13.9, arches = { { FX, 1.95, 2.24 }, { RX, 1.95, 2.24 } }, at = { -4.7, -4.4, -4.1, -3.95, -3.8, -3.6, -3.4, 3.7, 3.9, 4.1, 8.2, 8.4, 8.6, 9, 9.25, 9.5, 13.4, 13.7 },
			rows = {
				{ { { -12.5, 1.9 }, { -11.3, 1.72 }, { -6.6, 1.5 }, { 5.2, 1.5 }, { 9.9, 1.85 }, { 11.6, 2.1 }, { 12.8, 2.4 }, { 13.45, 2.75 }, { 13.9, 3.2 } }, { { -12.5, 4.75 }, { -11.4, 4.98 }, { -6.5, 4.88 }, { 5, 4.88 }, { 9.8, 4.95 }, { 12.2, 4.85 }, { 13.9, 4.5 } }, 2, 0.06 },
				{ { { -12.5, 2.75 }, { -9, 2.7 }, { -4, 2.62 }, { 3, 2.66 }, { 6, 2.85 }, { 11, 3 }, { 13.9, 3.6 } }, { { -12.5, 5 }, { -11.6, 5.14 }, { -9, 5.24 }, { -5.5, 5.2 }, { 0, 5.18 }, { 3.6, 5.22 }, { 7.6, 5.28 }, { 11, 5.18 }, { 13, 4.98 }, { 13.9, 4.82 } } },
				{ { { -12.5, 2.95 }, { -4, 2.82 }, { 3, 2.86 }, { 11, 3.2 }, { 13.9, 3.8 } }, { { -12.5, 5.03 }, { -11.6, 5.15 }, { -9, 5.25 }, { -6.6, 5.1 }, { -4.2, 4.98 }, { 2.6, 4.98 }, { 4.4, 5.2 }, { 7.6, 5.3 }, { 11, 5.2 }, { 13, 5 }, { 13.9, 4.86 } }, 2, 0.02 },
				{ { { -12.5, 4.45 }, { -9, 4.6 }, { -4, 4.42 }, { 0, 4.3 }, { 3.4, 4.25 }, { 5.4, 4.35 }, { 8, 4.55 }, { 11, 4.6 }, { 13.9, 4.5 } }, { { -12.5, 5.12 }, { -11.6, 5.22 }, { -9, 5.3 }, { -4, 5.25 }, { 0, 5.22 }, { 3.4, 5.24 }, { 7.6, 5.34 }, { 11, 5.24 }, { 13, 5.06 }, { 13.9, 4.95 } }, 5, 0.13 },
				{ { { -12.5, 4.9 }, { -11, 5 }, { -8, 5.16 }, { -5, 5.26 }, { 0, 5.25 }, { 3, 5.27 }, { 5, 5.4 }, { 8, 5.54 }, { 10.8, 5.52 }, { 13, 5.42 }, { 13.9, 5.34 } }, { { -12.5, 4.8 }, { -11, 4.86 }, { -8, 4.88 }, { -5, 4.82 }, { 0, 4.76 }, { 3.4, 4.78 }, { 7.6, 4.86 }, { 11, 4.8 }, { 13.9, 4.62 } }, 2 },
				{ { { -14.1, 4.74 }, { -12.5, 4.86 }, { -11, 4.94 }, { -8, 5.1 }, { -5, 5.27 }, { -4, 5.3 }, { 4, 5.33 }, { 7, 5.52 }, { 10.6, 5.56 }, { 13, 5.47 }, { 13.9, 5.38 } }, { { -12.9, 3.78 }, { -9, 3.9 }, { -5, 4.15 }, { -4, 4.42 }, { 4, 4.42 }, { 7, 4 }, { 9.3, 3.5 }, { 10.7, 3.85 }, { 13.9, 4.1 } }, 2 },
				{ { { -14.1, 4.77 }, { -12.9, 4.88 }, { -10, 5.07 }, { -7, 5.28 }, { -4.8, 5.45 }, { -4.4, 5.39 }, { -3.7, 5.4 }, { -3.4, 3.4 }, { 3.7, 3.4 }, { 4.1, 5 }, { 8.2, 5 }, { 8.6, 5.6 }, { 9.5, 5.68 }, { 10.8, 5.61 }, { 13, 5.49 }, { 13.9, 5.4 } }, { { -12.9, 2.1 }, { -5.4, 2.1 }, { -4.4, 4.05 }, { -3.7, 4.2 }, { 4, 4.2 }, { 8.2, 3.6 }, { 8.6, 3.4 }, { 9.6, 2.5 }, { 13.9, 2.4 } }, 2 },
				{ { { -14.1, 4.8 }, { -12.9, 4.94 }, { -10, 5.16 }, { -7, 5.38 }, { -4.7, 5.55 }, { -4.1, 5.56 }, { -3.8, 3.4 }, { 3.7, 3.4 }, { 4.1, 5 }, { 9, 5 }, { 9.5, 5.84 }, { 10.8, 5.64 }, { 13, 5.51 }, { 13.9, 5.42 } }, 0 },
			},
		})
		local NOSE, INSIDE, ROOF = -12.5, V(0, 1.9, 0), V(1.5, 7.86, 0) -- hidden places in the floor and in the roof, for steady
		s:mesh("mustank.body", function() return steady(body.mesh(NOSE, 13.9), ROOF) end, RED, "Paint", { crease = 24 })
		s:mesh("mustank.floor", function() -- dark floor and round wheel wells
			local t = {}
			local ring = G.arc(0, 0, 2.32, 14, 166, 14)
			for _, p in G.arc(0, 0, 2.15, 166, 14, 14) do table.insert(ring, p) end
			for _, x in { FX, RX } do
				table.insert(t, G.move(G.extrude(G.arc(0, 0, 2.3, -4, 184, 16), 7.2), CF(x, 1.95, 0)))
				for _, z in { -4.35, 4.35 } do table.insert(t, G.move(G.extrude(ring, 1.6), CF(x, 1.95, z))) end
			end
			return G.join(G.move(G.cube(22, 0.95, 8.4), CF(-0.4, 2.22, 0)), table.unpack(t))
		end, BLACK, "Smooth")
		s:mesh("mustank.lips", function() -- raised edges around the wheels
			local t = {}
			for i, x in { FX, RX } do table.insert(t, body.pair(function(p, q) local a, r = rad(lerp(i == 1 and -9 or 0, i == 1 and 181 or 189, p)), lerp(2.2, 2.46, q); return body.side(x + cos(a) * r, 1.95 + sin(a) * r) end, { nu = 18, nv = 1, out = 0.08, deep = 0.14 })) end
			return G.join(t[1], t[2])
		end, LACK, "Smooth")
		------------------------------ nose: the hood hangs over the grille, every lamp sits in its own box
		local tip, brow = G.curve({ { 0, -14.1 }, { 1.7, -14.04 }, { 3, -13.76 }, { 3.78, -13.5 } }), G.curve({ { 3.7, -13.42 }, { 4.4, -13.18 }, { 4.9, -12.95 }, { 5.2, -12.7 } })
		s:mesh("mustank.hood", function() return steady(one(body, function(p, t) local z = lerp(-3.78, 3.78, t); return body.top(lerp(tip(abs(z)), NOSE, p), z) end, { nu = 4, nv = 16, out = 0, deep = 0.2 }), INSIDE, ROOF) end, RED, "Paint")
		local function face(z, y, d) return V(tip(abs(z)) + 0.16 + (4.6 - y) * 0.2 - (d or 0), y, z) end -- d = towards the viewer
		local function box(z, y, d) return d < -0.5 and V(NOSE + 0.1, y, z) or V(brow(abs(z)) + (4.6 - y) * 0.22, y, z) end
		local function mouth(w, y0, y1, r) return rounded({ { -w, y1, 0.05 }, { w, y1, 0.05 }, { w - 0.12, y0 + 0.14, r }, { 0, y0, 0.2 }, { 0.12 - w, y0 + 0.14, r } }, r, 0.9) end
		local MOUTH, AROUND = mouth(3.28, 3.56, 4.68, 0.4), mouth(3.44, 3.42, 4.72, 0.5)
		s:mesh("mustank.face", function() return holed({ { -3.74, 3.3 }, { 3.74, 3.3 }, { 3.74, 4.74 }, { -3.74, 4.74 } }, AROUND, function(z, y, d) return d < -0.5 and V(NOSE + 0.1, y, z) or face(z, y) end, { mid = { 0, 4.1 }, deep = 1, rings = 1, exact = true }) end, LACK, "Smooth")
		s:mesh("mustank.lampboxes", function()
			local t = { { 3.7, 3.28 }, { 4.75, 3.28 }, { 5, 3.38 } }
			for i = 0, 9 do local p = body.at(NOSE, lerp(3.45, 6, i / 9)); table.insert(t, { p.Z, p.Y }) end
			t[#t] = { 3.7, t[#t][2] }
			return G.both(holed(t, G.circle(0.6, 24, 4.43, 4.17), box, { mid = { 4.43, 4.17 }, deep = 1, rings = 1, n = 24 }))
		end, LACK, "Smooth")
		s:mesh("mustank.net", function() -- dark funnel behind the frame
			return G.join(plate(MOUTH, face, { out = -0.5, deep = 0.1, mid = { 0, 4.1 }, rings = 1 }), holed(AROUND, MOUTH, face, { mid = { 0, 4.1 }, out = -0.06, deep = 0.5, rings = 1, exact = true }))
		end, NIGHT, "Smooth")
		s:mesh("mustank.grille", function() -- chrome lines and the bright frame around them
			local t = { holed(AROUND, mouth(3.33, 3.52, 4.7, 0.42), face, { mid = { 0, 4.1 }, out = 0.05, deep = 0.11, rings = 1, exact = true }) }
			for i, w in { 2.2, 3.05, 3.14, 3.18, 3.2, 3.22, 3.24, 3.26 } do local y, q = 3.56 + i * 0.13, {}; for k = 0, 8 do q[k + 1] = face(lerp(-w, w, k / 8), y, -0.2) end; table.insert(t, G.tube(q, 0.024, { n = 4 })) end
			return G.join(table.unpack(t))
		end, TRIM, "Chrome")
		local function shoe() local t = G.arc(0, 0, 1, 124, 416, 14); for _, p in G.arc(0, 0.08, 0.55, 416, 124, 14) do table.insert(t, p) end; return G.extrude(t, 0.4, { bevel = 0.1 }) end -- our own sign: a lucky horseshoe
		s:mesh("mustank.shoe", shoe, c(168, 173, 181), "Chrome", { at = CF(face(1.95, 4.15, -0.06)) * ry(-90), size = V(0.4, 0.42, 0.3) })
		local LENS = CF(-12.9, 4.17, 4.43) * rz(90) -- looks forward, Y = out of the glass
		local function lens(r) return 0.2 - 0.5 * r * r end -- how far the lamp glass bulges out
		s:mesh("mustank.lamprings", function() return G.both(G.move(G.lathe({ { 0.51, 0 }, { 0.61, 0 }, { 0.6, 0.14 }, { 0.56, 0.19 }, { 0.51, 0.13 } }, { n = 24, closed = true }), LENS)) end, BRIGHT, "Chrome")
		s:mesh("mustank.lampseals", function() return G.both(G.move(G.lathe({ { 0.44, 0.04 }, { 0.455, 0.12 }, { 0.52, 0.15 }, { 0.52, 0.04 } }, { n = 24, closed = true }), LENS)) end, SHADE, "Smooth") -- dark ring between glass and chrome
		local light = s:limb("Lamps", CF(), "glow 0.72 4 up")
		light:mesh("mustank.lamps", function() return G.both(G.move(G.lathe({ { 0.47, 0 }, { 0.46, lens(0.46) }, { 0.36, lens(0.36) }, { 0.24, lens(0.24) }, { 0.12, lens(0.12) }, { 0, lens(0) } }, { n = 22 }), LENS)) end, c(190, 196, 196), "Gloss")
		light:mesh("mustank.lampribs", function() -- fine lines in the glass and the cap of the bulb
			local t = { G.lathe({ { 0.11, 0.19 }, { 0.1, 0.23 }, { 0, 0.24 } }, { n = 12 }) }
			for i = -3, 3 do local z = i * 0.118; local h, q = sqrt(0.44 ^ 2 - z * z), {}; for k = -3, 3, 2 do local x = k / 3 * h; q[(k + 5) / 2] = V(x, lens(sqrt(x * x + z * z)) + 0.012, z) end; table.insert(t, G.tube(q, 0.017, { n = 3 })) end
			return G.both(G.move(G.join(table.unpack(t)), LENS))
		end, c(128, 135, 142), "Smooth")
		-- lower front with the round orange lamps, bumper
		local pan, rear = G.curve({ { 0, -13.4 }, { 3, -13.32 }, { 4.2, -13.1 }, { 4.8, -12.8 }, { 5.08, -12.4 } }), G.curve({ { 0, 13.72 }, { 3, 13.66 }, { 4.2, 13.5 }, { 4.85, 13.1 } })
		s:mesh("mustank.apron", function()
			local t = {}
			for i = 0, 20 do local z = lerp(-5.08, 5.08, i / 20); table.insert(t, { pan(abs(z)), z }) end
			table.insert(t, { -11.9, 5 }); table.insert(t, { -11.9, -5 })
			return steady(G.move(G.extrude(t, 1.45, { up = true, bevel = 0.06 }), CF(0, 1.78, 0)), V(-3.5, 4.5, 0))
		end, RED, "Paint")
		local BLINK = CF(-12.96, 2.36, 4.4) * ry(18) * rz(90)
		local function bumpers(zone) -- bright like the sky above, a dark line, darker below
			local f = path({ { -14.03, 0 }, { -13.97, 1.6 }, { -13.79, 3.06 }, { -13.5, 4.22 }, { -13.1, 4.88 }, { -12.55, 5.24 }, { -11.75, 5.3 } }, 2)
			local b = path({ { 14.11, 0 }, { 14.09, 2 }, { 13.99, 3.54 }, { 13.82, 4.5 }, { 13.5, 4.98 }, { 13.05, 5.14 }, { 12.6, 5.18 } }, 2)
			local t = {}
			for i, q in { f, b } do
				local p, y = {}, i == 1 and 3.04 or 3.66
				for k = #q, 2, -1 do table.insert(p, { q[k][1], y, -q[k][2], k == #q and 0.9 or 1 }) end
				for k, e in q do table.insert(p, { e[1], y, e[2], k == #q and 0.9 or 1 }) end
				t[i] = bumper(p, 0.48, 0.28, V(i == 1 and -8 or 8, 0, 0), zone)
			end
			return G.join(t[1], t[2])
		end
		s:mesh("mustank.bumpertop", function() -- with the rings of the orange lamps
			return G.join(bumpers("top"), G.both(G.move(G.lathe({ { 0.26, 0 }, { 0.36, 0 }, { 0.35, 0.09 }, { 0.29, 0.11 } }, { n = 16, closed = true }), BLINK)))
		end, BRIGHT, "Chrome", { crease = 50 })
		s:mesh("mustank.bumperline", function() return bumpers("line") end, SHADE, "Smooth", { crease = 50 })
		s:mesh("mustank.bumperlow", function() -- with the two irons below
			return G.join(bumpers("low"), G.both(G.move(block(0.2, 1.25, 0.34, 0.08, 0.05), CF(-13.62, 2.3, 2.9) * rz(-14) * ry(90))))
		end, LOW, "Chrome", { crease = 50 })
		local function dome(r, h) return G.lathe({ { r, 0 }, { r * 0.86, h * 0.55 }, { r * 0.5, h * 0.9 }, { 0, h } }, { n = 14 }) end
		s:mesh("mustank.orange", function() return G.both(G.move(dome(0.28, 0.17), BLINK)) end, c(238, 128, 34), "Gloss")
		------------------------------ cabin: a thin roof with real windows
		local roofY, roofZ = G.curve({ { -4.6, 5.42 }, { -3.85, 5.6 }, { -2.6, 6.55 }, { -1.25, 7.34 }, { -0.4, 7.5 }, { 1, 7.55 }, { 2.6, 7.46 }, { 4.4, 7.14 }, { 6.5, 6.66 }, { 9.3, 5.98 }, { 10.4, 5.66 }, { 11.4, 5.3 } }), G.curve({ { -4.6, 4.2 }, { -3.85, 4.28 }, { -2.6, 3.96 }, { -1.25, 3.66 }, { 1, 3.6 }, { 4.4, 3.5 }, { 6.5, 3.46 }, { 9.3, 3.36 }, { 10.4, 3.2 }, { 11.4, 3 } })
		local spine = G.curve({ { -4.6, 5.5 }, { -4.4, 5.62 }, { -3, 6.66 }, { -1.6, 7.62 }, { -0.9, 7.8 }, { 0, 7.9 }, { 1.6, 7.97 }, { 2.6, 7.93 }, { 4.3, 7.62 }, { 6.5, 6.97 }, { 9.9, 5.88 }, { 10.6, 5.62 }, { 11.4, 5.3 } })
		local cab = ribs({ from = -4.6, to = 11.4, rows = {
			{ { { -4.6, 5.1 }, { 3, 5.1 }, { 8, 5.3 }, { 11.4, 5.29 } }, { { -4.6, 4.3 }, { -3.9, 4.5 }, { 0, 4.56 }, { 4, 4.55 }, { 7, 4.4 }, { 9.5, 4.1 }, { 11.4, 3.7 } }, 4, 0.05 },
			{ roofY, roofZ, 8, function(x) return (spine(x) - roofY(x)) / 4 end },
			{ spine, 0 },
		} })
		local function mid(p) return V(math.clamp(p.X, -2, 8), 5, 0) end
		local function out(p, a, b, d) local n = (a - p):Cross(b - p).Unit; if n:Dot(p - mid(p)) < 0 then n = -n end; return p + n * d end
		local function side(x, y, d) local p = cab.side(x, y); return out(p, cab.side(x + 0.02, y), cab.side(x, y + 0.02), d or 0) end
		local function top(x, q, d) local z = q * roofZ(x); local p = cab.top(x, z); return out(p, cab.top(x + 0.02, z), cab.top(x, z + (z > 0 and -0.02 or 0.02)), d or 0) end -- q = -1 .. 1 across the roof
		local function edge(x0, x1, y0) -- outline of a side part: along the roof line and back along the belt line
			local t = {}
			for i = 0, 24 do local x = lerp(x0, x1, i / 24); table.insert(t, { x, roofY(x) - 0.002, corner = i == 0 or i == 24 }) end
			table.insert(t, { x1, y0, corner = true }); table.insert(t, { x0, y0, corner = true })
			return t
		end
		local DOOR = rounded({ { -3.35, 5.42, 0.12 }, { -1.02, 7.12, 0.3 }, { 0.4, 7.3, 0.6 }, { 1.9, 7.26, 0.6 }, { 3.5, 6.96, 0.35 }, { 3.35, 5.42, 0.2 } }, 0.2, 0.7)
		local QUART = rounded({ { 4.95, 6.72, 0.15 }, { 7.5, 6.1, 0.12 }, { 7.72, 5.78, 0.1 }, { 4.95, 5.74, 0.15 } }, 0.12, 0.7)
		s:mesh("mustank.roof", function()
			return steady(G.skin(function(p, t) local q = lerp(-1, 1, t); return top(lerp(lerp(-1.6, -1.25, q * q), lerp(4.25, 4.55, q * q), p), q) end, { nu = 9, nv = 16, out = 0, deep = 0.22, mid = mid }), INSIDE)
		end, RED, "Paint")
		s:mesh("mustank.sides", function() return steady(G.both(G.join(holed(edge(-3.85, 4.2, 5.12), DOOR, side, { mid = { 0.6, 6.2 }, rings = 2, deep = 0.22, n = 26 }), holed(edge(4.2, 10.7, 5.2), QUART, side, { mid = { 6, 6.02 }, rings = 3, deep = 0.22, n = 26 }))), INSIDE) end, RED, "Paint")
		local FRONT, REAR = {}, {}
		for i = 0, 10 do local q = lerp(-0.96, 0.96, i / 10); table.insert(FRONT, { lerp(-4.42, -3.82, q * q), q }); table.insert(REAR, { lerp(4.35, 4.62, q * q), q }) end
		for i = 10, 0, -1 do local q = lerp(-0.96, 0.96, i / 10); table.insert(FRONT, { lerp(-1.62, -1.3, q * q), q }); table.insert(REAR, { lerp(9.9, 9.15, q ^ 4), q }) end
		s:mesh("mustank.windshield", function() return G.skin(function(p, t) local q = lerp(-0.98, 0.98, t); return top(lerp(lerp(-4.46, -3.86, q * q), lerp(-1.55, -1.2, q * q), p), q) end, { nu = 5, nv = 12, out = -0.07, deep = 0.1, mid = mid }) end, GLASS, "Gloss", { t = 0.45 })
		s:mesh("mustank.backglass", function() return G.skin(function(p, t) local q = lerp(-0.98, 0.98, t); return top(lerp(lerp(4.2, 4.5, q * q), lerp(9.95, 9.2, q ^ 4), p), q) end, { nu = 6, nv = 12, out = -0.07, deep = 0.1, mid = mid }) end, GLASS, "Gloss", { t = 0.45 })
		s:mesh("mustank.sideglass", function() return G.both(G.join(plate(DOOR, side, { out = -0.1, deep = 0.03, mid = { 0.6, 6.2 }, rings = 2 }), plate(QUART, side, { out = -0.1, deep = 0.03, mid = { 6, 6.02 }, rings = 1 }))) end, GLASS, "Gloss", { t = 0.45 })
		s:mesh("mustank.frames", function()
			local function up(x, q) return top(x, q, 0.03) end
			local function flank(x, y) return side(x, y, 0.03) end
			return G.join(wire(FRONT, up, 0.085, true, { n = 5 }), wire(REAR, up, 0.085, true, { n = 5 }), G.both(G.join(wire(DOOR, flank, 0.085, true, { n = 4 }), wire(QUART, flank, 0.075, true, { n = 4 }), wire({ { -1.75, 5.42 }, { -1.7, 6 }, { -1.6, 6.72 } }, flank, 0.06, false, { n = 5 }))))
		end, BRIGHT, "Chrome", { crease = 75 })
		s:mesh("mustank.rubber", function() -- black line on both sides of the chrome
			local function up(x, q) return top(x, q, 0) end
			local function flank(x, y) return side(x, y, 0) end
			return G.join(wire(FRONT, up, 0.13, true, { n = 4 }), wire(REAR, up, 0.13, true, { n = 4 }), G.both(G.join(wire(DOOR, flank, 0.12, true, { n = 3 }), wire(QUART, flank, 0.11, true, { n = 3 }))))
		end, NIGHT, "Smooth")
		s:mesh("mustank.wipers", function() -- on the glass
			local t = {}
			for _, z in { 0.35, -2.5 } do local a, b, e = top(-4.45, z / 4.2, 0.12), top(-3.95, (z + 1) / 4, 0.12), top(-3.75, (z + 2.5) / 4, 0.12); table.insert(t, G.tube({ a, b }, 0.05, { n = 5 })); table.insert(t, G.tube({ top(-4.05, (z - 0.1) / 4, 0.1), b, e }, 0.06, { n = 5 })) end
			return G.join(table.unpack(t))
		end, NIGHT, "Smooth")
		------------------------------ inside
		s:mesh("mustank.inside", function() return G.skin(function(p, t) local e = abs(2 * t - 1); return body.at(lerp(lerp(-4.35, -3.78, e * e), lerp(9.7, 8.95, e ^ 4), p), lerp(6, 8, 1 - e), t < 0.5 and 1 or -1) end, { nu = 28, nv = 8, out = 0.03, deep = 0.05, mid = function(p) return V(p.X, 1, 0) end }) end, NIGHT, "Smooth")
		s:mesh("mustank.seats", function() -- two seats with upright folds and the dashboard
			local t = {}
			table.insert(t, G.move(block(2.2, 2.7, 0.6, 0.35, 0.16), CF(1.5, 5.05, 2.05) * rz(-12) * ry(-90)))
			for i = -2, 2 do table.insert(t, G.move(G.extrude({ { -0.16, -0.8 }, { 0.16, -0.8 }, { 0.16, 0.9 }, { -0.16, 0.9 } }, 0.2, { bevel = 0.07 }), CF(1.5, 5.05, 2.05) * rz(-12) * ry(-90) * CF(i * 0.36, 0.2, 0.28))) end
			table.insert(t, G.move(block(2.2, 2.3, 0.7, 0.35, 0.16), CF(0.2, 4, 2.05) * rz(6) * rx(-90)))
			return G.both(G.join(table.unpack(t)))
		end, SEAT, "Smooth")
		s:mesh("mustank.dash", function() return G.move(block(1.5, 1.1, 8.2, 0.4, 0.05), CF(-3.35, 4.98, 0)) end, NIGHT, "Smooth")
		local wheelAt = CF(-1.95, 5.5, 2.05) * rz(64)
		s:mesh("mustank.steering", function() return G.lathe(G.circle(0.075, 6, 0.8, 0), { n = 24, closed = true }) end, c(150, 88, 44), "Gloss", { at = wheelAt })
		s:mesh("mustank.spokes", function() return G.join(G.spin(G.move(G.cube(0.05, 0.16, 0.78), CF(0, 0, 0.39)), 3, "y"), G.move(G.lathe({ { 0.2, -0.05 }, { 0.2, 0.1 }, { 0, 0.14 } }, { n = 14 }), CF()), G.move(G.lathe({ { 0.09, -1.6 }, { 0.09, 0 } }, { n = 6 }), CF())) end, TRIM, "Chrome", { at = wheelAt })
		------------------------------ stripes over the whole car, scoop on the hood
		local function stripes(name, fn, nu, o) s:mesh(name, function() return steady(G.both(G.skin(function(p, t) return fn(p, lerp(0.16, 1.84, t)) end, { nu = nu, nv = 3, out = 0.05, deep = 0.06, mid = o or body.mid })), INSIDE, ROOF) end, WHITE, "Paint") end
		stripes("mustank.stripes.hood", function(p, z) return body.top(lerp(tip(z) - 0.02, -4.36 + 0.035 * z * z, p), z) end, 14)
		stripes("mustank.stripes.trunk", function(p, z) return body.top(lerp(9.6, 13.94, p), z) end, 6)
		if over then stripes("mustank.stripes.roof", function(p, z) local q = z / 3.6; return top(lerp(-1.5 + 0.3 * q * q, 4.24 + 0.3 * q * q, p), q) end, 9, mid) end
		s:mesh("mustank.stripes.ends", function() -- on the lip under the grille, on the lower front and on the tail
			local function up(f, y0, y1, o) return G.both(G.skin(function(p, t) return f(lerp(y0, y1, p), lerp(0.16, 1.84, t)) end, { nu = 1, nv = 3, out = 0.05, deep = 0.06, mid = o })) end
			return G.join(up(function(y, z) return face(z, y) end, 3.33, 3.45, V(0, 4, 0)), up(function(y, z) return V(pan(z), y, z) end, 1.8, 3.2, V(0, 2.4, 0)), up(function(y, z) return V(13.9, y, z) end, 3.24, 5.42, V(0, 4, 0)), up(function(y, z) return V(rear(z), y, z) end, 2.6, 3.46, V(0, 3, 0)))
		end, WHITE, "Smooth")
		local function hump(p, t) local x, q = lerp(-9.6, -5.2, p), lerp(-1, 1, t); return body.top(x, q * 1.3) + V(0, 0.36 * (1 - p) ^ 0.7 * (1 - abs(q) ^ 5) + 0.03, 0) end
		s:mesh("mustank.scoop", function() return steady(G.skin(hump, { nu = 8, nv = 14, out = 0.02, deep = 0.07, mid = body.mid }), INSIDE, ROOF) end, WHITE, "Paint")
		s:mesh("mustank.scoopline", function() return G.skin(function(p, t) return hump(p, lerp(0.439, 0.561, t)) end, { nu = 8, nv = 1, out = 0.05, deep = 0.05, mid = body.mid }) end, LACK, "Smooth")
		s:mesh("mustank.scoopslot", function() return G.move(block(1.9, 0.2, 0.3, 0.09), CF(-9.36, body.top(-9.4, 0).Y + 0.17, 0) * ry(-90)) end, BLACK, "Smooth")
		------------------------------ sides: band with the name, scoop in front of the rear wheel, thin gaps, handles, mirrors
		s:mesh("mustank.band", function()
			local function strip(x0, x1, y0, y1, cut) return body.pair(function(p, t) local y = lerp(y0, y1, t); return body.side(lerp(x0 + cut * (1 - t), x1 - 0.1 * t, p), y) end, { nu = 6, nv = 1, out = 0.06, deep = 0.06 }) end
			return G.join(strip(-6.75, 5.3, 2.4, 2.47, 0), strip(-6.75, 5.3, 1.62, 1.69, 0), strip(-3.05, 5.3, 1.79, 2.3, 0.25), strip(-6.75, -6.5, 1.69, 2.4, 0))
		end, WHITE, "Smooth")
		for _, k in { 1, -1 } do
			local p, a = body.side(-4.85, 2.045), math.deg(math.atan2(body.side(-4.85, 2.35).Z - body.side(-4.85, 1.75).Z, 0.6))
			s:text(CF(-4.85, 2.045, (p.Z + 0.05) * k) * ry(k > 0 and 0 or 180) * rx(a), 3.2, 0.64, label, { color = c(240, 238, 232), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic) })
		end
		local function ear(p, t) local y = lerp(2.62, 4.32, t); local x = lerp(3.45 + 0.42 * t, 5.35, p); return body.side(x, y) + V(0, 0, 0.42 * (1 - p) ^ 0.8 * min(1, 4 * t + 0.35)) end
		s:mesh("mustank.sidescoop", function() return body.pair(ear, { nu = 5, nv = 6, out = 0.03, deep = 0.1 }) end, LACK, "Smooth")
		s:mesh("mustank.sideslot", function() return body.pair(function(p, t) local y = lerp(2.7, 4.22, t); return body.side(lerp(2.95 + 0.42 * t + 0.35 * t ^ 4, 3.75 + 0.42 * t, p), y) end, { nu = 2, nv = 8, out = 0.07, deep = 0.05 }) end, BLACK, "Smooth")
		s:mesh("mustank.gaps", function()
			local function flank(x, y) return body.side(x, y) + V(0, 0, 0.012) end
			local function deck(x, z) return body.top(x, z) + V(0, 0.02, 0) end
			local thin, long = { n = 4, step = 0.4 }, { n = 4, step = 1.5 }
			return G.join(G.both(G.join(
				wire({ { -4.02, 5.22 }, { -3.72, 4.72 }, { -3.68, 3.9 }, { -3.8, 2.8 }, { -3.88, 2.54 } }, flank, 0.042, false, thin), wire({ { -3.88, 2.54 }, { 2.98, 2.54 } }, flank, 0.042, false, long), wire({ { 3.24, 4.36 }, { 3.3, 4.8 }, { 3.55, 5.24 } }, flank, 0.042, false, thin),
				wire({ { -13.42, 3.78 }, { -11, 3.83 }, { -8, 3.95 }, { -6, 4.08 }, { -4.6, 4.24 } }, deck, 0.045, false, long), wire({ { 10.8, 1.8 }, { 10.8, 3.75 }, { 11, 3.96 }, { 12.5, 4.02 }, { 13.9, 4.1 } }, deck, 0.042, false, long))),
				wire({ { 10.8, -1.9 }, { 10.8, 1.9 } }, function(x, z) return deck(x, z) + V(0, 0.05, 0) end, 0.042, false, long),
				G.tube({ V(13.9, 4.84, -4.1), V(13.9, 4.84, 4.1) }, 0.04, { n = 4 }))
		end, DARK, "Smooth")
		s:mesh("mustank.chrome", function() -- handles, mirrors, hood pins, exhaust
			local t = {}
			table.insert(t, G.move(block(0.95, 0.15, 0.14, 0.07, 0.03), CF(body.side(3.05, 4.92) + V(-0.45, 0, 0.1))))
			table.insert(t, G.move(G.scale(G.lathe({ { 0, 0 }, { 0.22, 0.05 }, { 0.36, 0.22 }, { 0.4, 0.42 }, { 0.36, 0.46 }, { 0, 0.42 } }, { n = 14 }), 0.8, 1, 0.98), CF(-3.62, 5.86, 5.06) * rz(-80)))
			table.insert(t, G.tube({ V(-3.75, 5.28, 4.84), V(-3.68, 5.46, 4.96), V(-3.45, 5.75, 5.05) }, 0.075, { n = 5 }))
			table.insert(t, G.move(G.lathe({ { 0.25, 0 }, { 0.25, 0.04 }, { 0.08, 0.08 }, { 0.08, 0.14 }, { 0, 0.17 } }, { n = 12 }), CF(body.top(-12.8, 2.75))))
			table.insert(t, G.move(G.lathe({ { 0.24, 0 }, { 0.24, 1.9 }, { 0.17, 1.9 }, { 0.17, 1.4 }, { 0, 1.4 } }, { n = 12 }), CF(12, 2.22, 2.7) * rz(-88)))
			table.insert(t, G.move(G.lathe({ { 0.2, 0 }, { 0.34, 0.05 }, { 0.36, 0.3 }, { 0.3, 0.3 }, { 0.28, 0.2 } }, { n = 14, closed = true }), CF(13.5, 2.98, 3.7) * rz(-90)))
			return G.both(G.join(table.unpack(t)))
		end, TRIM, "Chrome")
		------------------------------ tail: lower panel, lights, round cap, name, number plate
		s:mesh("mustank.valance", function()
			local t = { { 12.4, -4.8 }, { 12.4, 4.8 } }
			for i = 0, 12 do local z = lerp(4.85, -4.85, i / 12); table.insert(t, { rear(abs(z)), z }) end
			return steady(G.move(G.extrude(t, 0.95, { up = true, bevel = 0.06 }), CF(0, 2.56, 0)), V(4, 4.5, 0))
		end, RED, "Paint")
		s:mesh("mustank.reverse", function() return G.both(G.move(dome(0.29, 0.14), CF(13.66, 2.98, 3.7) * rz(-90))) end, c(196, 201, 208), "Gloss")
		local LAMP, HOLE = G.roundRect(1.62, 1.3, 0.16, 3), G.roundRect(1.4, 1.08, 0.1, 3)
		s:mesh(bars == 3 and "mustank.tailframes" or "mustank.tailframes.fake", function()
			local t = { G.frame(LAMP, HOLE, 0.3, { bevel = 0.05 }) }
			for i = 1, bars - 1 do table.insert(t, G.move(G.cube(0.09, 1.1, 0.26), CF(-0.7 + 1.4 * i / bars, 0, 0))) end
			return G.join(G.both(G.move(G.join(table.unpack(t)), CF(14, 4.28, 3.86) * ry(90))), G.move(G.frame(G.roundRect(2.14, 0.94, 0.1, 2), G.roundRect(1.96, 0.76, 0.05, 2), 0.14), CF(14, 2.84, 0) * ry(90)), G.move(G.frame(G.roundRect(2.14, 0.94, 0.1, 2), G.roundRect(1.96, 0.76, 0.05, 2), 0.14), CF(-13.6, 2.28, 0) * ry(-90)))
		end, TRIM, "Chrome")
		s:mesh("mustank.tailback", function() return G.both(G.move(G.cube(1.42, 1.1, 0.1), CF(13.92, 4.28, 3.86) * ry(90))) end, BLACK, "Smooth")
		s:mesh(bars == 3 and "mustank.taillights" or "mustank.taillights.fake", function()
			local t, w = {}, 1.4 / bars
			for i = 1, bars do table.insert(t, G.move(G.extrude({ { 0.07 - w / 2, -0.51 }, { w / 2 - 0.07, -0.51 }, { w / 2 - 0.07, 0.51 }, { 0.07 - w / 2, 0.51 } }, 0.24, { bevel = 0.07 }), CF(-0.7 + w * (i - 0.5), 0, 0))) end
			return G.both(G.move(G.join(table.unpack(t)), CF(14, 4.28, 3.86) * ry(90)))
		end, c(206, 16, 30), "Gloss")
		s:mesh("mustank.cap", function() return G.move(G.lathe({ { 0.54, -0.05 }, { 0.54, 0.16 }, { 0.48, 0.24 }, { 0.4, 0.24 }, { 0.38, 0.14 }, { 0, 0.14 } }, { n = 22 }), CF(13.95, 4.3, 0) * rz(-90)) end, TRIM, "Chrome")
		s:cylX(14.06, 4.3, 0, 0.74, 0.1, c(140, 12, 22), "Smooth")
		s:mesh("mustank.shoe", shoe, c(168, 173, 181), "Chrome", { at = CF(14.12, 4.3, 0) * ry(90), size = V(0.24, 0.25, 0.25) })
		s:part(CF(13.93, 4.36, -2.42) * ry(90), 1.02, 0.36, 0.1, c(34, 35, 42), "Smooth")
		s:text(CF(14.0, 4.36, -2.42) * ry(90), 1, 0.32, label, { color = c(226, 228, 232), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		for _, at in { CF(13.98, 2.84, 0) * ry(90), CF(-13.58, 2.28, 0) * ry(-90) } do
			s:part(at, 2, 0.8, 0.1, c(28, 40, 74), "Smooth")
			s:text(at * CF(0, -0.01, 0.06), 1.84, 0.66, "LUCKY 7", { color = c(236, 214, 150), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		end
		------------------------------ wheels: deep chrome rims with five wedge spokes
		local function rim(k, r, w)
			k:mesh("mustank.barrel", function() -- normal size: tire radius 1. The darker inside of the rim
				return G.move(G.lathe({ { 0.55, -0.24 }, { 0.57, -0.1 }, { 0.625, -0.02 }, { 0.65, -0.02 }, { 0.65, -0.24 } }, { n = 24, closed = true }), rx(90))
			end, c(88, 93, 105), "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.42) })
			k:mesh("mustank.rim", function()
				local lip = G.move(G.lathe({ { 0.62, -0.04 }, { 0.635, 0.02 }, { 0.67, 0.05 }, { 0.71, 0.05 }, { 0.72, 0.01 }, { 0.69, -0.04 } }, { n = 28, closed = true }), rx(90))
				local step = G.move(G.lathe({ { 0.555, -0.14 }, { 0.565, -0.09 }, { 0.59, -0.075 }, { 0.6, -0.12 } }, { n = 24, closed = true }), rx(90))
				local t = { lip, step, G.move(G.lathe({ { 0.13, -0.12 }, { 0.13, 0.04 }, { 0.105, 0.08 }, { 0, 0.09 } }, { n = 14 }), rx(90)) }
				table.insert(t, G.spin(G.loft({ { V(0.05, 0.12, -0.04), V(-0.05, 0.12, -0.04), V(-0.05, 0.12, -0.12), V(0.05, 0.12, -0.12) }, { V(0.18, 0.575, -0.12), V(-0.18, 0.575, -0.12), V(-0.18, 0.575, -0.2), V(0.18, 0.575, -0.2) } }), 5, "z")) -- five wedges with raised edges
				for _, k in { -1, 1 } do table.insert(t, G.spin(G.tube({ V(k * 0.056, 0.12, -0.02), V(k * 0.18, 0.575, -0.1) }, 0.022, { n = 4 }), 5, "z")) end
				return G.join(table.unpack(t))
			end, c(156, 163, 176), "Chrome", { size = V(r, r, r), at = CF(0, 0, w * 0.42), crease = 30 })
		end
		for _, q in { { "FrontLeft", FX, 4.42 }, { "FrontRight", FX, -4.42 }, { "RearLeft", RX, 4.42 }, { "RearRight", RX, -4.42 } } do wheel(all, q[1], q[2], q[3], R, 1.3, rim, nil, { disc = false, back = c(24, 25, 30) }) end
	end)

	------------------------------------------------------------------------------------------------
	-- MANXTER: orange beach buggy. Fenders like waves, no doors, fat tires outside the body, white soft roof, bare engine with a silver exhaust
	Items.add("manxter", { name = "Manxter", family = "Cars", level = "Epic", yaw = 35 }, function(all)
		local GOLD = c(228, 144, 30)
		local LACK, DARK = c(202, 120, 22), c(96, 54, 10) -- LACK = the same colour for smooth parts, which come out lighter
		local TRIM, NIGHT, BOX, SEAT, LINE = c(130, 132, 138), c(24, 25, 30), c(38, 39, 46), c(36, 38, 45), c(56, 58, 66)
		local spokes, top, label, deep = all:check("count", 5, 6), all:check("color", c(240, 132, 30), c(196, 18, 28)), all:check("label", "MANXTER", "MANXTOR"), all:check("seams", true, false)
		local FX, RX = -9, 6.63
		local s = all:limb("Body", CF(), "slide y 0.06 2.4; turn z 0.35 2.4 sine 0.25") -- soft springs: up and down, front and rear a little out of step
		local function block(w, h, d, r, b) return G.extrude(G.roundRect(w, h, r, 3), d, { bevel = b }) end -- box with round corners, faces +Z
		local function drum(r, h, n) return G.lathe({ { r - 0.05, 0 }, { r, 0.05 }, { r, h - 0.05 }, { r - 0.05, h } }, { n = n or 18 }) end -- stands on Y
		------------------------------ body: the hood and one long wavy side, points read off four photos
		local hood = net(whole({ -- middle, half way, shoulder, crease beside the fender
			{ { -11.55, 2.98, 0 }, { -11.5, 2.98, 1.2 }, { -11.38, 3, 2.05 }, { -11.3, 3.02, 2.46 } },
			{ { -11.95, 3.32, 0 }, { -11.9, 3.32, 1.25 }, { -11.75, 3.3, 2.1 }, { -11.6, 3.28, 2.52 } },
			{ { -12.06, 3.75, 0 }, { -12, 3.72, 1.28 }, { -11.86, 3.63, 2.15 }, { -11.7, 3.5, 2.55 } },
			{ { -11.9, 4.2, 0 }, { -11.84, 4.15, 1.3 }, { -11.7, 4, 2.18 }, { -11.55, 3.78, 2.58 } },
			{ { -11.6, 4.62, 0 }, { -11.52, 4.56, 1.3 }, { -11.36, 4.36, 2.2 }, { -11.2, 4.06, 2.65 } },
			{ { -11.1, 4.96, 0 }, { -11, 4.9, 1.32 }, { -10.82, 4.7, 2.24 }, { -10.65, 4.32, 2.78 } },
			{ { -10.2, 5.4, 0 }, { -10.15, 5.34, 1.38 }, { -10.05, 5.1, 2.34 }, { -10, 4.57, 2.93 } },
			{ { -9.2, 5.68, 0 }, { -9.2, 5.63, 1.45 }, { -9.2, 5.42, 2.44 }, { -9.2, 4.81, 3.12 } },
			{ { -8.1, 5.87, 0 }, { -8.1, 5.84, 1.55 }, { -8.1, 5.68, 2.6 }, { -8.1, 5.04, 3.37 } },
			{ { -6.9, 6.05, 0 }, { -6.9, 6.04, 1.75 }, { -6.9, 5.93, 2.85 }, { -6.9, 5.21, 3.65 } },
			{ { -5.8, 6.22, 0 }, { -5.8, 6.22, 1.95 }, { -5.8, 6.14, 3.12 }, { -5.8, 5.31, 3.89 } },
			{ { -4.7, 6.37, 0 }, { -4.7, 6.37, 2.1 }, { -4.74, 6.33, 3.4 }, { -4.9, 5.3, 4.12 } },
		}))
		local side = net({ -- upper edge (front: crease beside the hood), half way, ridge, folded lip
			{ { -11.7, 3.5, 2.55 }, { -11.13, 4.36, 3.75 }, { -10.64, 5.22, 4.9 }, { -10.42, 5.1, 5.3 } },
			{ { -11.2, 4.06, 2.65 }, { -10.6, 4.84, 3.85 }, { -10.18, 5.6, 5.02 }, { -10, 5.24, 5.42 } },
			{ { -10.5, 4.38, 2.82 }, { -9.95, 5.02, 3.9 }, { -9.6, 5.62, 5.12 }, { -9.5, 5.16, 5.47 } },
			{ { -9.6, 4.7, 3.03 }, { -9.1, 5.14, 4 }, { -8.8, 5.54, 5.16 }, { -8.75, 5.07, 5.5 } },
			{ { -8.5, 4.96, 3.28 }, { -8.15, 5.22, 4.1 }, { -7.95, 5.46, 5.18 }, { -7.9, 5.01, 5.5 } },
			{ { -7.4, 5.15, 3.54 }, { -7.2, 5.29, 4.22 }, { -7.1, 5.4, 5.17 }, { -7.1, 4.95, 5.48 } },
			{ { -6.4, 5.26, 3.76 }, { -6.4, 5.32, 4.34 }, { -6.45, 5.34, 5.12 }, { -6.5, 4.83, 5.43 } },
			{ { -5.6, 5.32, 3.94 }, { -5.75, 5.28, 4.44 }, { -5.9, 5.17, 5.03 }, { -6, 4.57, 5.34 } },
			{ { -5, 5.27, 4.13 }, { -5.2, 5.1, 4.5 }, { -5.42, 4.84, 4.93 }, { -5.5, 4.22, 5.2 } },
			{ { -4.4, 5.06, 4.3 }, { -4.65, 4.88, 4.56 }, { -4.8, 4.58, 4.83 }, { -4.9, 4, 5.06 } },
			{ { -3.6, 5, 4.37 }, { -3.7, 4.82, 4.57 }, { -3.8, 4.5, 4.77 }, { -3.9, 3.97, 4.98 } },
			{ { -2.2, 5.03, 4.4 }, { -2.3, 4.84, 4.57 }, { -2.4, 4.52, 4.74 }, { -2.4, 4.08, 4.93 } },
			{ { -0.7, 5.14, 4.4 }, { -0.8, 4.95, 4.58 }, { -0.8, 4.66, 4.75 }, { -0.8, 4.27, 4.93 } },
			{ { 0.8, 5.36, 4.4 }, { 0.8, 5.17, 4.6 }, { 0.9, 4.95, 4.79 }, { 1, 4.6, 4.98 } },
			{ { 2, 5.62, 4.4 }, { 2.1, 5.48, 4.64 }, { 2.2, 5.32, 4.9 }, { 2.4, 5, 5.12 } },
			{ { 2.8, 6.02, 4.4 }, { 2.95, 5.88, 4.7 }, { 3.05, 5.8, 5.02 }, { 3.25, 5.42, 5.28 } },
			{ { 3.4, 6.6, 4.38 }, { 3.6, 6.42, 4.76 }, { 3.75, 6.28, 5.12 }, { 4, 5.72, 5.4 } },
			{ { 4.2, 6.9, 4.34 }, { 4.4, 6.72, 4.78 }, { 4.6, 6.5, 5.17 }, { 4.9, 5.94, 5.46 } },
			{ { 5.4, 7, 4.3 }, { 5.6, 6.8, 4.77 }, { 5.8, 6.58, 5.18 }, { 6, 6.05, 5.49 } },
			{ { 6.7, 7.08, 4.24 }, { 6.9, 6.87, 4.74 }, { 7.1, 6.63, 5.17 }, { 7.25, 6.1, 5.49 } },
			{ { 7.7, 7.15, 4.15 }, { 7.95, 6.92, 4.66 }, { 8.15, 6.62, 5.08 }, { 8.4, 6.04, 5.44 } },
			{ { 8.25, 7.2, 3.95 }, { 8.6, 6.95, 4.42 }, { 8.88, 6.5, 4.78 }, { 9.1, 5.82, 5.05 } },
			{ { 8.4, 7.24, 3.4 }, { 8.95, 7, 3.85 }, { 9.32, 6.42, 4.15 }, { 9.42, 5.56, 4.3 } },
			{ { 8.45, 7.28, 2.7 }, { 9.15, 7.06, 3 }, { 9.6, 6.46, 3.2 }, { 9.7, 5.48, 3.35 } },
			{ { 8.5, 7.3, 2 }, { 9.25, 7.12, 2.2 }, { 9.78, 6.56, 2.35 }, { 9.92, 5.56, 2.45 } },
			{ { 8.5, 7.32, 1.5 }, { 9.3, 7.16, 1.55 }, { 9.82, 6.68, 1.6 }, { 10, 5.76, 1.66 } },
			{ { 8.5, 7.33, 1.1 }, { 9.3, 7.2, 1.1 }, { 9.7, 6.98, 1.1 }, { 9.86, 6.74, 1.12 } },
			{ { 8.5, 7.33, 0 }, { 9.3, 7.22, 0 }, { 9.72, 7.02, 0 }, { 9.88, 6.8, 0 } },
		})
		local function mid(p) return V(math.clamp(p.X, -9.5, 7.3), 3.9, p.Z * 0.3) end
		local function under(p) -- a point below the side: which way is outside changes from the front fender to the corner at the back
			return p - V(-1.5, 3, 0.5):Lerp(V(0, 1.5, 3), math.clamp((p.X + 6) / 3, 0, 1)):Lerp(V(3, 2, 1), math.clamp(p.X - 7.5, 0, 1))
		end
		local ROOF, FLOOR, BAR, TIRE1, TIRE2 = V(0.6, 9.92, 0), V(-1.7, 2.3, 0), V(-3.68, 8.94, 0), V(FX, 0.15, 5), V(RX, 0.15, 5) -- hidden places for steady
		s:mesh("manxter.hood", function() return steady(hood.mesh({ along = 2, across = { 2, 2, 2, 2, 2, 2 }, mid = mid }), BAR) end, GOLD, "Paint")
		s:mesh("manxter.front", function() return steady(G.both(side.mesh({ from = 1, to = 11, along = 2, across = { 2, 2, 3 }, mid = under })), BAR, TIRE1) end, GOLD, "Paint")
		s:mesh("manxter.side", function() return steady(G.both(side.mesh({ from = 11, to = 28, along = 2, across = { 2, 2, 3 }, mid = under })), ROOF, TIRE2) end, GOLD, "Paint")
		s:mesh("manxter.liner", function() return G.both(side.mesh({ along = 1, across = 1, out = -0.29, deep = 0.33, mid = under })) end, NIGHT, "Smooth") -- the fenders are dark from below
		s:mesh("manxter.creases", function() -- dark lines between hood and fenders
			local t = {}
			for i = 2, 24 do local p = hood.at(i / 2 + 0.5, 7); t[#t + 1] = V(p.X, p.Y + 0.02, -p.Z + 0.02) end
			return G.both(G.tube(t, 0.045, { n = 5 }))
		end, DARK, "Smooth")
		s:mesh("manxter.tub", function() -- inner walls of the open tub
			local q = {}
			for i = 9, 22 do
				local p = side.at(i, 1)
				local low, z = i < 15 and 2.4 or i == 15 and 2.6 or i == 16 and 3.4 or 4, i < 15 and 4.02 or i == 15 and 3.8 or 3.5
				q[#q + 1] = { { p.X, p.Y - 0.03, p.Z - 0.04 }, { p.X, lerp(p.Y, low, i < 15 and 0.3 or 0.25), z + 0.04 }, { p.X, low, z } }
			end
			return G.both(net(q).mesh({ along = 1, across = 2, deep = 0.12, mid = function(p) return V(p.X, p.Y, p.Z + 5) end }))
		end, LACK, "Smooth")
		s:mesh("manxter.deck", function() -- edge behind the back seat
			return G.move(block(0.9, 0.14, 7.8, 0.06), CF(8.1, 7.2, 0))
		end, LACK, "Smooth")
		------------------------------ black parts under the body
		s:mesh("manxter.box", function()
			local a = { { -6.95, 4.75 }, { -6.8, 3.1 }, { -6.45, 2.5 }, { -5.2, 2.28 }, { 2.7, 2 }, { 3, 2.6 }, { 3.35, 4.2 }, { 4.2, 5.7 }, { 3, 5.6 }, { 2, 5.15 }, { -0.8, 4.65 }, { -4.6, 4.5 } }
			return G.both(G.move(G.extrude(a, 0.34, { bevel = 0.08 }), CF(0, 0, 4.34)))
		end, BOX, "Stud")
		s:mesh("manxter.under", function() -- dark inside under the hood, floor, wheel wells of the rear
			local front = G.extrude({ { -11.1, 3.15 }, { -10.6, 2.75 }, { -6.9, 2.3 }, { -4.9, 2.3 }, { -4.9, 5.2 }, { -7.2, 4.75 }, { -9.6, 4.35 }, { -11.1, 3.8 } }, 5)
			local rear = G.extrude({ { 2.7, 2.5 }, { 7.6, 3.1 }, { 8.6, 4.2 }, { 8.8, 5.6 }, { 8.5, 6.15 }, { 4.3, 6.05 }, { 3.6, 5.8 }, { 3, 4.6 } }, 0.16)
			return G.join(front, G.move(G.cube(3.2, 2.6, 7.8), CF(-6.4, 3.65, 0)), G.move(G.cube(9.5, 0.4, 8.2), CF(-1.7, 2.3, 0)), G.both(G.move(rear, CF(0, 0, 3.72))), G.both(G.move(G.cube(0.3, 2.4, 0.9), CF(2.9, 3.7, 3.95))), G.move(G.cube(5.6, 0.4, 7.5), CF(5.7, 3.9, 0)), G.move(G.cube(0.3, 3, 7.3), CF(8.3, 5.2, 0)), G.both(G.move(G.cube(0.14, 0.6, 0.16), CF(-11.28, 2.88, 0.8))))
		end, NIGHT, "Smooth")
		s:mesh("manxter.sill", function() return G.both(G.move(G.extrude({ { -5.05, 2.3 }, { -5, 1.92 }, { 2.8, 1.66 }, { 2.8, 2.04 } }, 0.4, { bevel = 0.05 }), CF(0, 0, 4.34))) end, c(112, 116, 126), "Chrome")
		s:mesh("manxter.axles", function() -- front axle with its two tubes, rear axle, gearbox
			local t = {}
			for _, y in { 1.72, 2.4 } do table.insert(t, G.tube({ V(-10, y, -3.9), V(-10, y, 3.9) }, 0.2, { n = 8 })) end
			for _, z in { -3.3, 3.3 } do table.insert(t, G.move(block(0.34, 1.9, 0.4, 0.1, 0.05), CF(-10, 2.35, z))) end
			for _, z in { -3.95, 3.95 } do table.insert(t, G.tube({ V(-10, 1.75, z), V(-9, 2.35, z) }, 0.18, { n = 6 })); table.insert(t, G.tube({ V(-10, 2.4, z), V(-9, 2.55, z) }, 0.16, { n = 6 })) end
			table.insert(t, G.tube({ V(RX, 2.55, -4.2), V(RX, 2.55, 4.2) }, 0.3, { n = 8 }))
			table.insert(t, G.move(block(3.4, 1.5, 1.7, 0.4, 0.15), CF(6.2, 2.6, 0)))
			return G.join(table.unpack(t))
		end, NIGHT, "Smooth")
		------------------------------ nose: lamps on short stalks, fuel cap, shield with our own sun, plate
		local LAMP = CF(-11.12, 5.8, 3.34) * rz(86) -- looks forward, Y = out of the glass
		s:mesh("manxter.lamps", function()
			local bowl = G.lathe({ { 0, -1 }, { 0.2, -0.96 }, { 0.36, -0.8 }, { 0.47, -0.52 }, { 0.52, -0.2 }, { 0.53, -0.05 }, { 0.585, -0.02 }, { 0.58, 0.06 }, { 0.51, 0.1 }, { 0.49, 0 } }, { n = 20 })
			return G.both(G.join(G.move(bowl, LAMP), G.tube({ V(-10.5, 4.75, 3.45), V(-10.55, 5.35, 3.36) }, { 0.22, 0.13 }, { n = 8 })))
		end, c(140, 147, 160), "Chrome")
		local light = s:limb("Lamps", CF(), "glow 0.75 4.8 up")
		light:mesh("manxter.glass", function() return G.both(G.move(G.disc(0.44, function(x, z) return 0.14 * (1 - (x * x + z * z) / 0.194) + 0.03 * cos(z * 26) end, { n = 18, rings = 4, thick = 0.08 }), LAMP * CF(0, 0.04, 0))) end, c(98, 110, 118), "Gloss")
		light:mesh("manxter.bulbs", function() return G.both(G.move(G.disc(0.15, function(x, z) return 0.05 * (1 - (x * x + z * z) / 0.0225) end, { n = 12, rings = 2, thick = 0.05 }), LAMP * CF(0, 0.2, 0))) end, c(244, 190, 44), "Gloss")
		s:mesh("manxter.cap", function()
			local p = hood.at(8.75, 4)
			return G.join(G.move(G.lathe({ { 0.36, -0.05 }, { 0.36, 0.07 }, { 0.3, 0.12 }, { 0.28, 0.2 }, { 0, 0.24 } }, { n = 20 }), CF(p) * rz(8)), G.move(G.extrude({ { -0.42, -0.1 }, { -0.2, -0.17 }, { 0.2, -0.17 }, { 0.42, -0.1 }, { 0.42, 0.1 }, { 0.2, 0.17 }, { -0.2, 0.17 }, { -0.42, 0.1 } }, 0.2, { up = true, bevel = 0.05 }), CF(p) * rz(8) * ry(90) * CF(0, 0.2, 0)),
				G.move(G.lathe({ { 0.08, -0.05 }, { 0.08, 0.06 }, { 0, 0.12 } }, { n = 10 }), CF(hood.at(10.7, 4))),
				G.move(G.lathe({ { 0.31, 0 }, { 0.38, 0 }, { 0.36, 0.08 } }, { n = 20, closed = true }), CF(-3.72, 6, 2.05) * rz(-90)), G.move(G.lathe({ { 0.18, 0 }, { 0.24, 0 }, { 0.23, 0.07 } }, { n = 16, closed = true }), CF(-3.72, 5.95, 0.95) * rz(-90)), G.move(G.lathe({ { 0.18, 0 }, { 0.24, 0 }, { 0.23, 0.07 } }, { n = 16, closed = true }), CF(-3.72, 5.95, 0.3) * rz(-90))) -- rings of the gauges
		end, TRIM, "Chrome")
		local SIGN = CF(-12.06, 4.13, 0) * ry(-90) * rx(-24) -- on the nose, faces the front
		local function shield(k) k *= 0.86; return G.scale(G.extrude({ { -0.5, 0.62 }, { -0.4, 0.68 }, { 0, 0.62 }, { 0.4, 0.68 }, { 0.5, 0.62 }, { 0.5, 0.05 }, { 0.44, -0.3 }, { 0.28, -0.55 }, { 0, -0.72 }, { -0.28, -0.55 }, { -0.44, -0.3 }, { -0.5, 0.05 } }, 0.16, { bevel = 0.04 }), k, k, 1) end
		s:mesh("manxter.shieldrim", function() return shield(0.98) end, TRIM, "Chrome", { at = SIGN })
		s:mesh("manxter.shield", function() return shield(0.86) end, NIGHT, "Smooth", { at = SIGN * CF(0, 0, 0.03) })
		s:mesh("manxter.sun", function() -- a sun with 8 rays
			return G.join(G.extrude(G.circle(0.17, 18), 0.1, { bevel = 0.03 }), G.spin(G.extrude({ { -0.065, 0.21 }, { 0.065, 0.21 }, { 0, 0.4 } }, 0.08), 8, "z"))
		end, c(240, 176, 48), "Gloss", { at = SIGN * CF(0, 0.02, 0.12), size = V(0.88, 0.88, 1) })
		local PLATE = CF(-11.4, 2.54, 0) * ry(-90) * rx(-14)
		s:part(PLATE, 2.3, 0.62, 0.1, c(24, 25, 30), "Smooth")
		s:text(PLATE * CF(0, -0.01, 0.06), 2.16, 0.52, label, { color = c(222, 224, 228), stroke = false, pad = 0, font = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy) })
		------------------------------ windshield: flat glass in a chrome frame, leans back 26 degrees
		local function W(z, h, d) d = d or 0; return V(-4.82 + 0.4384 * h - 0.8988 * d, 6.6 + 0.8988 * h + 0.4384 * d, z) end -- h = up along the glass, d = towards the front
		s:mesh("manxter.frame", function()
			local t = { V(-5.3, 5.2, 4.04), V(-5.12, 5.9, 4), W(3.95, 0), W(3.94, 1.2), W(3.92, 2.15), W(3.82, 2.45), W(3.52, 2.58), W(2, 2.6) }
			for i = #t, 1, -1 do local p = t[i]; table.insert(t, V(p.X, p.Y, -p.Z)) end
			return G.join(G.tube(t, 0.115, { n = 8, flat = 1.25 }), G.move(block(7.8, 0.17, 0.16, 0.05, 0.03), CF(W(0, 0.02, 0.02)) * ry(-90) * rx(-26)))
		end, TRIM, "Chrome", { crease = 50 })
		s:mesh("manxter.windshield", function() return G.move(G.cube(7.8, 2.5, 0.05), CF(W(0, 1.3)) * ry(-90) * rx(-26)) end, c(120, 140, 156), "Gloss", { t = 0.74 })
		s:mesh("manxter.rubber", function() -- black strip under the glass and the two wipers
			local t = { G.move(block(7.9, 0.2, 0.14, 0.04), CF(W(0, -0.17, 0.02)) * ry(-90) * rx(-26)) }
			for _, q in { { { -5.62, 6.27, -1.21 }, { -2.7, 0.98 }, { -3.57, 2 }, { -1.87, 0.02 } }, { { -5.72, 6.25, 1.75 }, { 0, 0.27 }, { -1.37, 0.5 }, { 0.75, 0.2 } } } do
				local a, m = V(q[1][1], q[1][2], q[1][3]), W(q[2][1], q[2][2], 0.16)
				table.insert(t, G.tube({ a + V(0, 0.08, 0), m }, { 0.085, 0.05 }, { n = 6 }))
				table.insert(t, G.tube({ W(q[3][1], q[3][2], 0.1), W(q[4][1], q[4][2], 0.1) }, 0.06, { n = 5 }))
				table.insert(t, G.move(drum(0.17, 0.2, 12), CF(a - V(0, 0.05, 0))))
			end
			table.insert(t, G.both(G.move(G.lathe({ { 0.43, 0 }, { 0.52, 0 }, { 0.49, 0.085 }, { 0.43, 0.085 } }, { n = 20, closed = true }), LAMP))) -- dark ring around the lamp glass
			return G.join(table.unpack(t))
		end, NIGHT, "Smooth")
		s:mesh("manxter.dials", function() local t = {}; for _, q in { { 6, 2.05, 0.32 }, { 5.95, 0.95, 0.19 }, { 5.95, 0.3, 0.19 } } do table.insert(t, G.move(G.lathe({ { q[3], 0 }, { q[3], 0.03 } }, { n = 16 }), CF(-3.73, q[1], q[2]) * rz(-90))) end; return G.join(table.unpack(t)) end, c(206, 208, 206), "Smooth")
		------------------------------ roll bar and white soft roof
		s:mesh("manxter.bar", function()
			local t = path({ { 3.78, 5.9, 4 }, { 3.88, 6.8, 3.97 }, { 4, 8, 3.92 }, { 4.08, 8.72, 3.8 }, { 4.12, 9.08, 3.45 }, { 4.14, 9.16, 2.7 }, { 4.14, 9.2, 0 } }, 3)
			local a = {}
			for _, p in t do table.insert(a, V(p[1], p[2], p[3])) end
			for i = #t - 1, 1, -1 do table.insert(a, V(t[i][1], t[i][2], -t[i][3])) end
			return G.join(G.tube(a, 0.19, { n = 10 }), G.both(G.tube({ V(4.1, 8.75, 3.76), V(5.6, 8, 3.86), V(7.5, 7.05, 3.96) }, 0.13, { n = 7 })))
		end, TRIM, "Chrome", { crease = 60 })
		local roof = net(whole({ -- middle, half way, shoulder, upper and lower edge of the hem
			{ { -4.03, 8.9, 0 }, { -4.03, 8.9, 1.6 }, { -4.02, 8.9, 3 }, { -3.98, 8.88, 3.98 }, { -3.92, 8.86, 4.08 } },
			{ { -4, 9.18, 0 }, { -4, 9.18, 1.6 }, { -3.98, 9.16, 3 }, { -3.95, 9.1, 4.02 }, { -3.88, 8.88, 4.14 } },
			{ { -2.85, 9.57, 0 }, { -2.85, 9.54, 1.6 }, { -2.9, 9.42, 2.95 }, { -2.95, 9.16, 4.06 }, { -2.9, 8.92, 4.17 } },
			{ { -1.4, 9.86, 0 }, { -1.4, 9.8, 1.7 }, { -1.4, 9.62, 3.15 }, { -1.4, 9.25, 4.07 }, { -1.4, 8.98, 4.18 } },
			{ { 0.6, 9.98, 0 }, { 0.6, 9.92, 1.7 }, { 0.6, 9.74, 3.2 }, { 0.6, 9.32, 4.07 }, { 0.6, 9.03, 4.18 } },
			{ { 2.6, 9.97, 0 }, { 2.6, 9.92, 1.7 }, { 2.6, 9.76, 3.2 }, { 2.6, 9.35, 4.07 }, { 2.6, 9.05, 4.18 } },
			{ { 4.2, 9.84, 0 }, { 4.2, 9.8, 1.7 }, { 4.2, 9.68, 3.15 }, { 4.2, 9.35, 4.05 }, { 4.2, 9.06, 4.16 } },
			{ { 4.88, 9.58, 0 }, { 4.88, 9.56, 1.65 }, { 4.85, 9.5, 3.05 }, { 4.8, 9.3, 3.98 }, { 4.76, 9.06, 4.1 } },
			{ { 4.95, 9.18, 0 }, { 4.95, 9.17, 1.6 }, { 4.92, 9.14, 3 }, { 4.88, 9.1, 3.88 }, { 4.8, 9.04, 4.02 } },
		}))
		s:mesh("manxter.roof", function() return steady(roof.mesh({ from = 2, to = 8, first = 2, last = 8, along = 2, across = 2, deep = 0.12, mid = V(0.5, 8, 0) }), FLOOR) end, c(228, 228, 222), "Stud")
		s:mesh("manxter.hem", function() -- the smooth edge that hangs down all around
			local function strip(i0, i1, j0, j1, n, m) return roof.mesh({ from = i0, to = i1, first = j0, last = j1, along = n, across = m, out = 0.015, deep = 0.12, mid = V(0.5, 8, 0) }) end
			return G.join(strip(1, 9, 1, 2, 2, 1), strip(1, 9, 8, 9, 2, 1), strip(1, 2, 2, 8, 1, 2), strip(8, 9, 2, 8, 1, 2))
		end, c(214, 214, 208), "Smooth")
		------------------------------ inside
		local function quilt(w, h, a, b, r) -- stitched diamonds, a wide and b high
			local t = {}
			for _, k in { 1, -1 } do
				for i = -9, 9 do -- the line x = i * a + k * a / b * y, only inside of the field
					local x0, l0, l1 = i * a, -h / 2, h / 2
					local g = k * a / b
					local y0, y1 = (-w / 2 - x0) / g, (w / 2 - x0) / g
					l0, l1 = max(l0, min(y0, y1)), min(l1, max(y0, y1))
					if l1 - l0 > 0.12 then table.insert(t, G.tube({ V(x0 + g * l0, l0, 0), V(x0 + g * l1, l1, 0) }, r or 0.026, { n = 4 })) end
				end
			end
			return G.join(table.unpack(t))
		end
		local BACK, SIT = CF(1.5, 4.95, 2.3) * rz(-15) * ry(-90), CF(-0.35, 3.55, 2.3) * rz(7) * rx(-90) -- the front seats
		local BENCH = CF(7.3, 5.75, 0) * rz(-12) * ry(-90)
		s:mesh("manxter.seats", function()
			local t = { G.both(G.join(G.move(block(2.5, 3.5, 0.6, 0.55, 0.2), BACK), G.move(block(2.9, 2.5, 0.75, 0.4, 0.2), SIT))), G.move(block(7.5, 2.7, 0.5, 0.2, 0.12), BENCH), G.move(block(2, 7.4, 0.7, 0.3, 0.15), CF(6.1, 4.55, 0) * rx(-90)) }
			table.insert(t, G.move(block(0.9, 1.15, 7.9, 0.3, 0.08), CF(-4.15, 5.92, 0))) -- dashboard
			return G.join(table.unpack(t))
		end, SEAT, "Smooth")
		s:mesh("manxter.stitches", function()
			local t = { G.both(G.join(G.move(quilt(2, 2.2, 0.56, 0.88), BACK * CF(0, -0.25, 0.3)), G.move(quilt(2.3, 2, 0.9, 0.56), SIT * CF(0, 0, 0.38)))) }
			for _, x in { -1.75, 1.75 } do table.insert(t, G.move(quilt(2.9, 1.5, 0.58, 0.88), BENCH * CF(x, 0.1, 0.25))) end
			return G.join(table.unpack(t))
		end, LINE, "Smooth")
		s:mesh("manxter.piping", function() -- light edge of the seats
			local t, q = {}, { { -1.24, -0.6 }, { -1.24, 0.6 }, { -1.18, 1.3 }, { -0.95, 1.62 }, { -0.5, 1.75 }, { 0.5, 1.75 }, { 0.95, 1.62 }, { 1.18, 1.3 }, { 1.24, 0.6 }, { 1.24, -0.6 } }
			for i, p in q do t[i] = BACK * V(p[1], p[2], 0.22) end
			return G.join(G.both(G.tube(t, 0.045, { n = 5 })), G.tube({ BENCH * V(-3.7, 1.33, 0.2), BENCH * V(3.7, 1.33, 0.2) }, 0.07, { n = 6 }))
		end, c(118, 121, 128), "Smooth")
		local HELM = CF(-2.8, 6.45, 2.05) * rz(-65)
		s:mesh("manxter.helm", function() return G.lathe(G.circle(0.11, 7, 1.2, 0), { n = 28, closed = true }) end, c(150, 88, 42), "Gloss", { at = HELM })
		s:mesh("manxter.helmspokes", function()
			return G.join(G.spin(G.move(G.extrude({ { -0.17, 0.1 }, { 0.17, 0.1 }, { 0.11, 1.12 }, { -0.11, 1.12 } }, 0.05, { up = true }), CF(0, -0.02, 0)), 3, "y"), G.lathe({ { 0.26, -0.06 }, { 0.26, 0.1 }, { 0.18, 0.16 }, { 0, 0.18 } }, { n = 16 }), G.lathe({ { 0.1, -1.7 }, { 0.1, 0 } }, { n = 8 }), G.move(G.join(G.tube({ V(-1.7, 2.6, 0), V(-1.6, 3.6, 0), V(-1.25, 4.7, 0) }, 0.07, { n = 6 })), HELM:Inverse()))
		end, TRIM, "Chrome", { at = HELM })
		s:mesh("manxter.holes", function() local t = {}; for _, r in { 0.42, 0.65, 0.86 } do table.insert(t, G.spin(G.move(G.lathe({ { 0.075, -0.03 }, { 0.075, 0.06 } }, { n = 10 }), CF(0, 0, r)), 3, "y")) end; table.insert(t, G.move(G.scale(G.super(2, 2, { n = 7 }), 0.34, 0.34, 0.34), HELM:Inverse() * CF(-1.23, 4.78, 0))); return G.join(table.unpack(t)) end, NIGHT, "Smooth", { at = HELM })
		------------------------------ back: egg shaped lamps in round pods, name, plate
		local TAIL = CF(9.62, 6.5, 3.76) * ry(76) * rx(-12) -- faces the back
		s:mesh("manxter.pods", function() -- grow out of the fender like a drop
			local t = {}
			for _, q in { { -1.9, 0.1, 1.02 }, { -1.55, 0.5, 0.86 }, { -1.1, 0.86, 0.6 }, { -0.6, 1.12, 0.32 }, { -0.15, 1.24, 0.08 }, { 0.02, 1.2, 0 }, { 0.06, 1.1, 0 } } do
				local ring = {}
				for i = 1, 18 do local a = 2 * math.pi * i / 18; ring[i] = TAIL * V(cos(a) * 0.44 * q[2], sin(a) * 0.72 * q[2] + q[3], q[1]) end
				table.insert(t, ring)
			end
			return G.both(G.loft(t))
		end, LACK, "Smooth")
		local function lens(y0, y1) -- part of an egg shaped glass
			return G.skin(function(p, t) local y, a = lerp(y0, y1, p), rad(lerp(-90, 90, t)); local w = sqrt(max(1 - (y / 0.68) ^ 2, 0.0001)); return V(sin(a) * 0.41 * w, y, cos(a) * 0.3 * w ^ 0.7) end, { nu = 5, nv = 8, out = 0, deep = 0.06, mid = V(0, 0, -0.5) })
		end
		s:mesh("manxter.lens.top", function() return G.both(G.move(lens(0.02, 0.67), TAIL * CF(0, 0, 0.06))) end, top, "Gloss")
		s:mesh("manxter.lens.low", function() return G.both(G.move(lens(-0.67, 0), TAIL * CF(0, 0, 0.06))) end, c(196, 18, 28), "Gloss")
		s:mesh("manxter.lensrims", function() local t = {}; for i = 1, 22 do local a = 2 * math.pi * i / 22; t[i] = V(cos(a) * 0.45, sin(a) * 0.725, 0.07) end; return G.both(G.move(G.tube(t, 0.05, { n = 5, closed = true }), TAIL)) end, c(150, 155, 164), "Chrome")
		local bold = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)
		do -- chrome letters beside the left lamp
			local p, a, b = side.at(24.9, 3.4), side.at(24.3, 3.4), side.at(24.9, 3)
			local x, y = (side.at(25.5, 3.4) - a).Unit, (b - p).Unit
			local z = x:Cross(y).Unit
			s:text(CFrame.fromMatrix(p + z * 0.05, x, z:Cross(x)), 1.62, 0.42, label, { color = c(236, 238, 242), stroke = false, pad = 0, font = bold })
		end
		local TAG = CF(10.02, 6.16, 0) * ry(90) * rx(-14)
		s:mesh("manxter.tag", function() return G.frame(G.roundRect(2.6, 1.08, 0.12, 2), G.roundRect(2.4, 0.88, 0.06, 2), 0.16) end, TRIM, "Chrome", { at = TAG })
		s:part(TAG, 2.44, 0.92, 0.1, c(232, 232, 226), "Smooth")
		s:text(TAG * CF(0, -0.01, 0.06), 2.3, 0.72, label, { color = c(24, 52, 122), stroke = false, pad = 0, font = bold })
		s:mesh("manxter.snaps", function() -- small buttons along the rear fenders
			local t = {}
			for i = 18, 21.2, 0.8 do local p = side.at(i, 1.35); table.insert(t, G.move(G.lathe({ { 0.1, -0.03 }, { 0.08, 0.05 }, { 0, 0.07 } }, { n = 10 }), CF(p) * rx(20))) end
			return G.both(G.join(table.unpack(t)))
		end, c(150, 155, 164), "Chrome")
		------------------------------ the bare engine trembles a little
		local e = s:limb("Engine", CF(), "slide y 0.02 0.3; slide z 0.015 0.43")
		e:mesh("manxter.engine", function() -- case, shroud, cylinder heads with cooling fins, stand of the alternator
			local t = { G.move(block(2.5, 1.7, 2.5, 0.3, 0.15), CF(8.7, 2.7, 0)), G.move(block(1.2, 1.7, 2.9, 0.3, 0.15), CF(8.7, 4.4, 0)), G.move(block(0.8, 1.3, 0.7, 0.15, 0.05), CF(9.5, 3.7, -0.72)) }
			for i = 0, 5 do table.insert(t, G.both(G.move(G.cube(1.9, 1.24, 0.13), CF(8.95, 2.95, 1.42 + i * 0.28)))) end
			table.insert(t, G.both(G.move(block(1.7, 1, 1.9, 0.15), CF(8.95, 2.95, 2.1))))
			return G.join(table.unpack(t))
		end, c(82, 86, 95), "Smooth")
		e:mesh("manxter.hoses", function() -- intake pipes, air filter, belt, wires, inside of the exhaust end
			local t = { G.both(G.tube({ V(9.4, 4.75, 0.3), V(9.5, 4.72, 1), V(9.45, 4.45, 1.7), V(9.3, 3.95, 2.35), V(9.25, 3.4, 2.6) }, 0.25, { n = 8 })), G.move(drum(0.78, 0.36, 18), CF(9.4, 5.42, 0.1)) }
			local belt = {}
			for i = 0, 7 do local a = rad(-20 + 220 * i / 7); table.insert(belt, V(10.3, 4.35 + sin(a) * 0.4, -0.72 - cos(a) * 0.4)) end
			for i = 0, 7 do local a = rad(200 + 140 * i / 7); table.insert(belt, V(10.3, 2.95 + sin(a) * 0.52, -0.45 - cos(a) * 0.52)) end
			table.insert(t, G.tube(belt, 0.07, { n = 5, closed = true }))
			for i = 0, 3 do local a = rad(i * 90 + 45); local x, z = 9.98 + cos(a) * 0.17, 0.85 + sin(a) * 0.17; table.insert(t, G.tube({ V(x, 4.34, z), V(x, 4.62, z + 0.05), V(x - 0.1, 4.8, z + 0.3), V(9.7, 4.7 - i * 0.1, z + 0.8), V(9.6, 4.2 - i * 0.12, 2 + i * 0.12) }, 0.05, { n = 5 })) end
			table.insert(t, G.move(G.lathe({ { 0.215, 2.4 }, { 0.215, 2.5 } }, { n = 12 }), CF(11.42, 3.72, -1.45) * ry(-18) * rx(-93)))
			return G.join(table.unpack(t))
		end, NIGHT, "Smooth")
		e:mesh("manxter.metal", function() -- valve covers with ribs, alternator, pulleys, filter lid
			local t = {}
			local cover = { G.move(block(2.2, 0.95, 0.4, 0.2, 0.1), CF()) }
			for i = -2, 2 do table.insert(cover, G.move(G.cube(1.8, 0.07, 0.12), CF(0, i * 0.15, 0.22))) end
			table.insert(t, G.both(G.move(G.join(table.unpack(cover)), CF(8.95, 2.72, 3.3) * rx(18))))
			local ALT = CF(9.05, 4.35, -0.72) * rz(-90)
			table.insert(t, G.move(G.lathe({ { 0.5, 0 }, { 0.62, 0.1 }, { 0.62, 0.85 }, { 0.5, 1 }, { 0.2, 1.02 } }, { n = 18 }), ALT))
			for i = 0, 11 do table.insert(t, G.move(G.cube(0.09, 0.8, 0.09), ALT * ry(i * 30) * CF(0.64, 0.48, 0))) end
			table.insert(t, G.move(G.lathe({ { 0.12, 1 }, { 0.12, 1.12 }, { 0.42, 1.14 }, { 0.36, 1.23 }, { 0.42, 1.32 }, { 0.14, 1.34 }, { 0, 1.42 } }, { n = 16 }), ALT))
			table.insert(t, G.move(G.lathe({ { 0.55, 0 }, { 0.48, 0.08 }, { 0.55, 0.17 }, { 0.2, 0.19 }, { 0, 0.25 } }, { n = 16 }), CF(10.18, 2.95, -0.45) * rz(-90)))
			table.insert(t, G.move(G.lathe({ { 0.8, 0 }, { 0.82, 0.05 }, { 0.6, 0.12 }, { 0.12, 0.14 }, { 0.1, 0.24 }, { 0, 0.26 } }, { n = 18 }), CF(9.4, 5.78, 0.1)))
			return G.join(table.unpack(t))
		end, c(130, 135, 145), "Chrome")
		e:mesh("manxter.orange", function() -- distributor cap with four horns, hose rings
			local t = { G.move(G.lathe({ { 0.3, 0 }, { 0.32, 0.22 }, { 0.24, 0.36 }, { 0, 0.4 } }, { n = 14 }), CF(9.98, 3.9, 0.85)) }
			for i = 0, 3 do table.insert(t, G.move(G.lathe({ { 0.08, 0 }, { 0.07, 0.2 } }, { n = 8 }), CF(9.98, 4.18, 0.85) * ry(i * 90 + 45) * CF(0.17, 0, 0))) end
			table.insert(t, G.both(G.move(G.lathe({ { 0.3, -0.08 }, { 0.3, 0.08 } }, { n = 12 }), CF(9.48, 4.58, 1.38) * rx(62))))
			return G.join(table.unpack(t))
		end, c(206, 78, 30), "Smooth")
		e:mesh("manxter.brass", function() return G.move(G.lathe({ { 0.12, 0 }, { 0.12, 0.3 }, { 0.26, 0.32 }, { 0.26, 0.52 }, { 0.18, 0.58 }, { 0, 0.58 } }, { n = 14 }), CF(10, 3.75, 0.1)) end, c(150, 112, 44), "Chrome")
		local function exhaust() -- four pipes run into one fat silver end
			local function pipe(q, r) local t = {}; for _, p in path(q, 2) do table.insert(t, V(p[1], p[2], p[3])) end; return G.tube(t, r or 0.23, { n = 7 }) end
			return G.join(
				pipe({ { 8, 3.35, 3.35 }, { 9.8, 3.25, 3.4 }, { 10.65, 3.15, 3.25 }, { 11.15, 3.12, 2.65 }, { 11.3, 3.25, 1.6 }, { 11.36, 3.5, 0.1 }, { 11.42, 3.72, -1.6 } }),
				pipe({ { 9.6, 2.1, 2.6 }, { 10.5, 2, 2.4 }, { 11.05, 2.1, 1.85 }, { 11.36, 2.45, 1.2 }, { 11.46, 2.95, 0.4 }, { 11.5, 3.35, -0.8 }, { 11.5, 3.5, -1.6 } }),
				pipe({ { 9.6, 2.1, -2.6 }, { 10.6, 1.95, -2.5 }, { 11.2, 1.95, -1.9 }, { 11.4, 2, -0.6 }, { 11.4, 2.15, 0.6 }, { 11.42, 2.5, 1 }, { 11.44, 2.85, 0.5 }, { 11.55, 3.2, -0.9 }, { 11.6, 3.4, -1.6 } }),
				pipe({ { 8, 3.1, -3.3 }, { 9.8, 2.9, -3.4 }, { 10.7, 2.62, -3.2 }, { 11.2, 2.45, -2.5 }, { 11.5, 2.5, -1.4 }, { 11.65, 2.85, -0.8 }, { 11.68, 3.3, -1 }, { 11.62, 3.6, -1.6 } }, 0.21),
				G.move(G.lathe({ { 0.5, 0 }, { 0.54, 0.1 }, { 0.5, 0.35 }, { 0.42, 0.5 }, { 0.46, 0.62 }, { 0.46, 1.85 }, { 0.3, 2.1 }, { 0.27, 2.95 }, { 0.22, 2.95 }, { 0.22, 2.4 } }, { n = 16 }), CF(11.42, 3.72, -1.45) * ry(-18) * rx(-93)))
		end
		e:mesh("manxter.exhaust", exhaust, c(148, 154, 166), "Chrome", { crease = 60 })
		e:mesh("manxter.exhaust.low", function() return G.move(exhaust(), CF(0.02, -0.075, 0)) end, c(72, 76, 88), "Chrome", { crease = 60 }) -- the same a little lower: the dark ground mirrored in the chrome
		s:mesh("manxter.bumper", function() -- low bent tube behind the engine
			local t = path({ { 8, 1.75, 2.9 }, { 10.4, 1.55, 3 }, { 11.4, 1.5, 2.95 }, { 11.9, 1.5, 2.5 }, { 12, 1.5, 0 } }, 2)
			local a = {}
			for _, p in t do table.insert(a, V(p[1], p[2], p[3])) end
			for i = #t - 1, 1, -1 do table.insert(a, V(t[i][1], t[i][2], -t[i][3])) end
			return G.tube(a, 0.13, { n = 7 })
		end, TRIM, "Chrome", { crease = 60 })
		------------------------------ fat tires with real blocks, white ring, deep rims with five spokes
		local function brick(a0, a1, y0, y1, skew, r0, r1, low) -- one block of the tread between two angles
			local function P(a, y, r) a = rad(a + skew * (y - y0)); return V(sin(a) * r, y, cos(a) * r) end
			local da, dy = (a1 - a0) * 0.09, (y1 - y0) * 0.1
			local v = { P(a0, y0, r0), P(a1, y0, r0), P(a1, y1, r0), P(a0, y1, r0), P(a0 + da, y0 + dy, r1), P(a1 - da, y0 + dy, r1), P(a1 - da, y1 - dy, r1 - (low or 0)), P(a0 + da, y1 - dy, r1 - (low or 0)) }
			return { v = v, f = { { 5, 6, 7 }, { 5, 7, 8 }, { 1, 2, 6 }, { 1, 6, 5 }, { 2, 3, 7 }, { 2, 7, 6 }, { 3, 4, 8 }, { 3, 8, 7 }, { 4, 1, 5 }, { 4, 5, 8 } } }
		end
		local function tread(r0, r1) -- drawn for the front tire: radius 2.4, 1.7 wide
			local t, N = {}, 20
			for i = 0, N - 1 do
				local a, b = i * 360 / N, 360 / N
				table.insert(t, brick(a, a + b * 0.74, 0.04, 0.42, 9, r0, r1))
				table.insert(t, brick(a + b * 0.5, a + b * 1.14, 0.5, 0.86, 4, r0 - 0.06, r1, 0.09))
			end
			local half = G.join(table.unpack(t))
			return G.move(G.join(half, G.move(half, rz(180) * ry(360 / N * 0.25))), rx(90))
		end
		local function tire(r) return G.move(G.lathe({ { 1.56, -0.6 }, { 1.62, -0.72 }, { 1.95, -0.86 }, { r - 0.1, -0.82 }, { r, -0.62 }, { r, 0.62 }, { r - 0.1, 0.82 }, { 1.95, 0.86 }, { 1.62, 0.72 }, { 1.56, 0.6 } }, { n = 32, closed = true }), rx(90)) end
		for _, q in { { "FrontLeft", FX, 5.04, 2.38, 1.7 }, { "FrontRight", FX, -5.04, 2.38, 1.7 }, { "RearLeft", RX, 5.12, 2.55, 2.4 }, { "RearRight", RX, -5.12, 2.55, 2.4 } } do
			local out, r, w = q[3] > 0 and 1 or -1, q[4], q[5]
			local k = all:limb(q[1], CF(q[2], r, q[3]) * (out < 0 and ry(180) or CF()), "spin z " .. out * 8)
			local size = V(r / 2.4, r / 2.4, w / 1.7)
			k:mesh(deep and "manxter.tire" or "manxter.tire.fake", function() return tire(deep and 2.22 or 2.385) end, c(30, 31, 36), "Smooth", { size = size })
			k:mesh(deep and "manxter.tread" or "manxter.tread.fake", function() return tread(deep and 2.14 or 2.3, deep and 2.4 or 2.395) end, c(54, 56, 62), "Smooth", { size = size })
			k:mesh("manxter.whitering", function() return G.move(G.lathe({ { 1.76, 0.75 }, { 1.92, 0.83 }, { 1.84, 0.86 } }, { n = 30, closed = true }), rx(90)) end, c(228, 228, 222), "Smooth", { size = size })
			k:cylZ(0, 0, -0.1 * w, r * 1.24, w * 0.3, c(24, 25, 30), "Smooth")
			k:mesh("manxter.barrel", function() return G.move(G.lathe({ { 1.3, -0.1 }, { 1.34, 0.3 }, { 1.44, 0.42 }, { 1.46, 0.6 }, { 1.58, 0.66 }, { 1.6, -0.1 } }, { n = 24, closed = true }), rx(90)) end, c(48, 50, 57), "Gloss", { size = size })
			k:mesh(spokes == 5 and "manxter.rim" or "manxter.rim.fake", function()
				local t = { G.move(G.lathe({ { 1.5, 0.62 }, { 1.52, 0.74 }, { 1.6, 0.8 }, { 1.69, 0.79 }, { 1.71, 0.72 }, { 1.62, 0.6 } }, { n = 26, closed = true }), rx(90)), G.move(G.lathe({ { 1.32, 0.3 }, { 1.36, 0.42 }, { 1.43, 0.46 }, { 1.46, 0.38 } }, { n = 24, closed = true }), rx(90)), G.move(G.lathe({ { 0.42, 0 }, { 0.42, 0.44 }, { 0.36, 0.52 }, { 0.3, 0.52 }, { 0.27, 0.62 }, { 0, 0.68 } }, { n = 16 }), rx(90)) }
				table.insert(t, G.spin(G.loft({ { V(0.17, 0.3, 0.42), V(-0.17, 0.3, 0.42), V(-0.2, 0.3, 0.1), V(0.2, 0.3, 0.1) }, { V(0.24, 1.38, 0.34), V(-0.24, 1.38, 0.34), V(-0.3, 1.38, 0.05), V(0.3, 1.38, 0.05) } }), spokes, "z"))
				for _, d in { -1, 1 } do table.insert(t, G.spin(G.tube({ V(d * 0.17, 0.36, 0.43), V(d * 0.25, 1.38, 0.36) }, 0.05, { n = 4 }), spokes, "z")) end
				return G.join(table.unpack(t))
			end, c(150, 156, 168), "Chrome", { size = size, crease = 30 })
		end
	end)

	------------------------------------------------------------------------------------------------ SEAGULL 300: silver coupe from the fifties, its doors open upwards like wings
	-- All lines are measured on five photos. In these numbers the front wheels stand at x = -7.84 and the middle of the car at 1, that is why everything is moved by -1 at the start
	Items.add("seagull300", { name = "Seagull 300", family = "Cars", level = "Legendary", yaw = 35 }, function(all)
		local s = all:turn(CF(-1, 0, 0))
		local SILVER, SATIN, DARK, NIGHT, TRIM, BRIGHT, SHADE = c(167, 167, 168), c(158, 158, 160), c(50, 52, 60), c(24, 25, 30), c(152, 159, 172), c(162, 169, 182), c(66, 71, 83)
		local bars, label, glued = s:check("count", 2, 3), s:check("label", "SEAGULL 300", "SEAGUL 300"), s:check("seams", false, true)
		local LEATHER = s:check("color", { c(148, 29, 34), c(106, 20, 25) }, { c(226, 104, 24), c(178, 78, 16) })
		local FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Normal)
		local FX, RX, R = -7.84, 7.03, 2.1
		------------------------------ the lines of the body
		local prof, plan = G.curve({ { 1.45, -11.9 }, { 2.1, -12.3 }, { 2.85, -12.42 }, { 3.54, -12.3 }, { 4, -12.08 }, { 4.16, -11.86 } }), G.curve({ { 0, 0 }, { 1.1, 0.08 }, { 1.7, 0.17 }, { 2.2, 0.34 }, { 2.6, 0.62 }, { 2.9, 0.95 } })
		local function nose(z, y, d) return V(prof(y) + plan(abs(z)) - (d or 0), y, z) end -- the front between the lamps
		local function ws(a, b, d) -- windshield: a = -1 .. 1 across, b = 0 .. 1 up
			local q = a * a
			return V(-1.62 + 0.68 * q + b * (1.82 - 0.5 * q), 5.69 - 0.19 * q + b * (1.88 - 0.12 * q), a * (3.76 - 0.55 * b - 0.2 * b * b)) + V(-0.7, 0.68, 0.25 * a).Unit * ((d or 0) + 0.24 * b * (1 - b))
		end
		local function bg(a, b, d) -- back window
			local q = a * a
			return V(8.72 - 0.46 * q - b * (2.44 - 0.62 * q), 5.5 + 0.02 * q + b * (1.65 - 0.4 * q), a * (2.92 + 0.1 * b - 0.36 * b * b)) + V(0.55, 0.8, 0.3 * a).Unit * ((d or 0) + 0.5 * b * (1 - b))
		end
		local function L(p) return { p.X, p.Y, p.Z } end
		-- side of the body, once around the car from the grille to the middle of the tail. Points of a line: lower edge, chrome strip, middle, brow, shoulder, shoulder, highest place, inside, hood or trunk line
		local side = net({
			{ L(nose(2.75, 1.5)), L(nose(2.75, 2.2)), L(nose(2.75, 2.9)), L(nose(2.75, 3.45)), L(nose(2.75, 3.72)), L(nose(2.75, 3.9)), L(nose(2.73, 4.02)), L(nose(2.65, 4.12)), L(nose(2.5, 4.16)) }, -- beside the grille
			{ { -11.1, 1.47, 3.4 }, { -11.47, 2.2, 3.42 }, { -11.52, 2.95, 3.4 }, { -11.47, 3.6, 3.36 }, { -11.33, 4.05, 3.3 }, { -11.15, 4.33, 3.2 }, { -11.02, 4.45, 3.05 }, { -10.92, 4.42, 2.85 }, { -10.82, 4.27, 2.62 } },
			{ { -10.9, 1.47, 4 }, { -11.28, 2.25, 4.15 }, { -11.36, 3.1, 4.15 }, { -11.36, 3.95, 4.08 }, { -11.25, 4.6, 3.97 }, { -10.98, 4.82, 3.8 }, { -10.7, 4.9, 3.5 }, { -10.45, 4.76, 3.08 }, { -10.2, 4.5, 2.71 } }, -- lamp
			{ { -10.6, 1.45, 4.4 }, { -10.9, 2.25, 4.78 }, { -10.97, 3.1, 4.9 }, { -10.95, 3.85, 4.86 }, { -10.72, 4.55, 4.62 }, { -10.4, 4.92, 4.27 }, { -10.1, 5.06, 3.86 }, { -9.85, 4.97, 3.3 }, { -9.6, 4.64, 2.78 } },
			{ { -10.3, 1.45, 4.6 }, { -10.34, 2.3, 5.02 }, { -10.15, 3, 5.14 }, { -9.65, 3.98, 5.18 }, { -9.65, 4.56, 5.02 }, { -9.45, 4.99, 4.62 }, { -9.2, 5.19, 4 }, { -9, 5.1, 3.4 }, { -8.64, 4.79, 2.85 } }, -- front edge of the wheel opening
			{ { -7.84, 1.3, 4.8 }, { -7.84, 2.3, 5.2 }, { -7.84, 3.1, 5.3 }, { -7.84, 4.13, 5.28 }, { -7.8, 4.64, 5.15 }, { -7.75, 5.07, 4.75 }, { -7.7, 5.32, 4.05 }, { -7.62, 5.24, 3.45 }, { -7.55, 4.95, 2.94 } },
			{ { -5.83, 1.22, 4.85 }, { -5.78, 2.25, 5.2 }, { -5.95, 3.08, 5.3 }, { -6.55, 4.12, 5.28 }, { -6.4, 4.66, 5.17 }, { -6.3, 5.1, 4.78 }, { -6.25, 5.36, 4.05 }, { -6.25, 5.3, 3.5 }, { -6.2, 5.08, 3.04 } }, -- back edge
			{ { -4, 1.18, 4.87 }, { -4, 2.22, 5.2 }, { -4, 3.1, 5.28 }, { -4, 4.15, 5.22 }, { -4, 4.68, 5.1 }, { -4, 5.12, 4.76 }, { -4, 5.4, 4.1 }, { -4, 5.37, 3.7 }, { -4, 5.25, 3.3 } },
			{ { -2.3, 1.16, 4.87 }, { -2.3, 2.2, 5.18 }, { -2.3, 3.1, 5.23 }, { -2.3, 4.12, 5.16 }, { -2.3, 4.7, 5.05 }, { -2.25, 5.14, 4.74 }, { -2.2, 5.42, 4.12 }, { -2.2, 5.47, 3.8 }, { -2.2, 5.46, 3.5 } },
			{ { -0.6, 1.15, 4.87 }, { -0.6, 2.2, 5.17 }, { -0.45, 3.46, 5.15 }, { -1.08, 4.05, 5.11 }, { -1.13, 4.68, 5.03 }, { -1.05, 5.08, 4.82 }, { -0.95, 5.32, 4.35 }, { -0.88, 5.45, 3.97 }, L(ws(1, 0)) }, -- 10: front edge of the door
			{ { 0.6, 1.15, 4.87 }, { 0.6, 2.2, 5.17 }, { 0.6, 3.45, 5.13 }, { 0.6, 4.05, 5.08 }, { 0.6, 4.65, 4.93 }, { 0.6, 5.03, 4.65 }, { 0.6, 5.28, 4.22 }, { 0.6, 5.42, 3.93 }, { 0.6, 5.47, 3.8 } },
			{ { 2.2, 1.15, 4.86 }, { 2.2, 2.2, 5.16 }, { 2.2, 3.45, 5.12 }, { 2.2, 4.05, 5.05 }, { 2.2, 4.6, 4.86 }, { 2.2, 4.98, 4.52 }, { 2.2, 5.23, 4.1 }, { 2.2, 5.37, 3.9 }, { 2.2, 5.42, 3.82 } },
			{ { 3.2, 1.15, 4.85 }, { 3.2, 2.2, 5.16 }, { 2.75, 3.47, 5.12 }, { 3.4, 4.04, 5.04 }, { 3.6, 4.55, 4.84 }, { 3.7, 4.93, 4.48 }, { 3.72, 5.2, 4.06 }, { 3.7, 5.35, 3.88 }, { 3.7, 5.4, 3.82 } },
			{ { 4.2, 1.15, 4.84 }, { 4.2, 2.2, 5.15 }, { 3.5, 3.52, 5.12 }, { 4.45, 4.03, 5.03 }, { 4.78, 4.5, 4.84 }, { 4.9, 4.88, 4.48 }, { 4.96, 5.17, 4.02 }, { 4.97, 5.33, 3.87 }, { 4.98, 5.41, 3.81 } }, -- 14: back edge of the door
			{ { 4.73, 1.18, 4.8 }, { 4.88, 2.2, 5.12 }, { 5.08, 3.15, 5.15 }, { 5.7, 4.02, 5.1 }, { 5.8, 4.52, 4.95 }, { 5.9, 4.92, 4.53 }, { 6, 5.22, 3.95 }, { 6.1, 5.38, 3.7 }, { 6.2, 5.45, 3.6 } }, -- 15: front edge of the back wheel opening
			{ { 7.03, 1.3, 4.7 }, { 7.03, 2.2, 5.05 }, { 7.03, 3.1, 5.12 }, { 7.1, 4, 5.07 }, { 7.15, 4.5, 4.92 }, { 7.2, 4.9, 4.5 }, { 7.3, 5.22, 3.87 }, { 7.4, 5.4, 3.5 }, { 7.53, 5.48, 3.33 } },
			{ { 8.9, 1.35, 4.55 }, { 9.07, 2.2, 4.92 }, { 8.9, 3.1, 5 }, { 8.35, 3.93, 5 }, { 8.4, 4.42, 4.85 }, { 8.4, 4.82, 4.45 }, { 8.4, 5.12, 3.85 }, { 8.36, 5.33, 3.4 }, L(bg(1, 0)) }, -- 17: its back edge
			{ { 10.3, 1.28, 4.2 }, { 10.45, 2.2, 4.72 }, { 10.4, 3, 4.78 }, { 10.2, 3.72, 4.75 }, { 10.1, 4.22, 4.55 }, { 10, 4.6, 4.15 }, { 9.9, 4.88, 3.7 }, { 9.8, 4.92, 3.45 }, { 9.7, 4.83, 3.29 } },
			{ { 11.5, 1.35, 3.65 }, { 11.7, 2.2, 4.25 }, { 11.65, 2.95, 4.3 }, { 11.45, 3.55, 4.25 }, { 11.3, 3.98, 4.05 }, { 11.25, 4.28, 3.75 }, { 11.2, 4.5, 3.4 }, { 11.2, 4.55, 3.2 }, { 11.2, 4.5, 3.05 } },
			{ { 12.45, 1.5, 2.9 }, { 12.95, 2.2, 3.35 }, { 13, 2.8, 3.35 }, { 12.9, 3.2, 3.3 }, { 12.75, 3.55, 3.2 }, { 12.65, 3.78, 3.08 }, { 12.6, 3.92, 2.98 }, { 12.6, 3.98, 2.9 }, { 12.62, 3.98, 2.82 } }, -- 20: tail lamp
			{ { 12.95, 1.65, 2.2 }, { 13.6, 2.2, 2.6 }, { 13.68, 2.6, 2.58 }, { 13.67, 2.82, 2.54 }, { 13.65, 2.92, 2.5 }, { 13.63, 2.98, 2.47 }, { 13.62, 3.01, 2.44 }, { 13.6, 3.02, 2.42 }, { 13.59, 3.03, 2.4 } },
			{ { 13.35, 1.7, 1.2 }, { 14, 2.2, 1.3 }, { 14.07, 2.5, 1.3 }, { 14.07, 2.7, 1.3 }, { 14.06, 2.79, 1.3 }, { 14.05, 2.84, 1.3 }, { 14.04, 2.88, 1.3 }, { 14.03, 2.91, 1.3 }, { 14.02, 2.93, 1.3 } },
			{ { 13.5, 1.7, 0 }, { 14.15, 2.2, 0 }, { 14.22, 2.45, 0 }, { 14.22, 2.62, 0 }, { 14.21, 2.72, 0 }, { 14.2, 2.78, 0 }, { 14.19, 2.82, 0 }, { 14.18, 2.85, 0 }, { 14.16, 2.88, 0 } },
		})
		local function inner(p) return V(math.clamp(p.X, -9.8, 11.5), 2.9, p.Z * 0.55) end
		local onSide, onTail = finder(side, "X", "Y", { 4, 18, 1, 7 }, inner), finder(side, "Z", "Y", { 18, 23, 1, 6 }, inner)
		-- hood and trunk lid hang between the two sides. Each line: x and y in the middle of the car, place on the side line
		local function arch(x, y, e, f, bend) return { lerp(x, e.X, f * f), y + (e.Y - y) * f ^ bend, e.Z * f } end
		local function rim(x, a, b) for _ = 1, 24 do local m = (a + b) / 2; if side.at(m, 9).X < x then a = m else b = m end end; return side.at(a, 9) end -- where the hood line passes x
		local hood, lid = {}, {}
		do
			local A, B = { 0, 0.34, 0.66, 0.86, 1 }, { 0, 0.34, 0.68, 1 }
			local first, last = {}, {}
			for i, f in A do first[i], last[i] = L(nose(2.5 * f, 4.16)), L(ws(f, 0)) end
			table.insert(hood, first)
			for _, q in { { -11.3, 4.36, -10.92 }, { -10.5, 4.64, -10.35 }, { -9.4, 4.9, -9.5 }, { -8.2, 5.11, -8.2 }, { -6.8, 5.29, -6.8 }, { -5.2, 5.43, -5.2 }, { -3.8, 5.53, -3.8 }, { -2.5, 5.62, -2.35 } } do
				local e, t = rim(q[3], 1, 10), {}
				for i, f in A do t[i] = arch(q[1], q[2], e, f, 2.4) end
				table.insert(hood, t)
			end
			table.insert(hood, last)
			local t, u = {}, {}
			for i, f in B do t[i], u[i] = L(bg(f, 0)), L(side.at(23 - 2 * f, 9)) end
			table.insert(lid, t)
			for _, q in { { 9, 5.47, 17.5 }, { 9.8, 5.35, 18 }, { 10.6, 5.2, 18.55 }, { 11.4, 5.01, 19.05 }, { 12.1, 4.82, 19.5 }, { 12.77, 4.6, 19.95 }, { 13.25, 4.13, 20.3 }, { 13.69, 3.63, 20.62 }, { 14, 3.18, 20.87 } } do
				local e, w = side.at(q[3], 9), {}
				for i, f in B do w[i] = arch(q[1], q[2], e, f, 2.3) end
				table.insert(lid, w)
			end
			table.insert(lid, u)
			hood, lid = net(whole(hood)), net(whole(lid))
		end
		local function below(p) return V(p.X, 0, p.Z * 0.5) end
		local function infront(p) return V(math.min(p.X, 9), 0, p.Z * 0.5) end
		local onHood, onLid = finder(hood, "X", "Z", { 1, 10, 1, 9 }, below), finder(lid, "X", "Z", { 1, 11, 1, 7 }, infront)
		-- the cabin: windshield, front edge of the door, middle, back edge of the door, side window, back window. Ten points each from the lower edge up to the middle of the roof
		local cab = {}
		for i, q in { { { 1, 0 }, { 1, 0.25 }, { 1, 0.5 }, { 0.995, 0.74 }, { 0.95, 0.91 }, { 0.84, 0.985 }, { 0.66, 1 }, { 0.45, 1 }, { 0.15, 1 }, { 0, 1 } }, { { 1, 0 }, { 1, 0.27 }, { 1, 0.56 }, { 0.985, 0.8 }, { 0.92, 0.93 }, { 0.8, 0.99 }, { 0.63, 1 }, { 0.45, 1 }, { 0.15, 1 }, { 0, 1 } } } do
			local t = {}
			for j, p in q do t[j] = L((i == 1 and ws or bg)(p[1], p[2])) end
			cab[i == 1 and 1 or 6] = t
		end
		cab[2] = { { -0.45, 5.48, 3.78 }, { -0.1, 5.95, 3.6 }, { 0.22, 6.4, 3.42 }, { 0.55, 6.86, 3.2 }, { 0.9, 7.25, 2.93 }, { 1, 7.52, 2.5 }, { 1.02, 7.67, 2 }, { 1, 7.79, 1.35 }, { 0.98, 7.86, 0.45 }, { 0.98, 7.87, 0 } }
		cab[3] = { { 2.6, 5.41, 3.82 }, { 2.6, 5.95, 3.6 }, { 2.6, 6.45, 3.4 }, { 2.6, 6.9, 3.18 }, { 2.6, 7.27, 2.92 }, { 2.6, 7.58, 2.5 }, { 2.6, 7.77, 2 }, { 2.6, 7.92, 1.35 }, { 2.6, 8.02, 0.45 }, { 2.6, 8.03, 0 } }
		cab[4] = { { 4.98, 5.41, 3.81 }, { 4.98, 5.95, 3.57 }, { 4.98, 6.4, 3.37 }, { 5, 6.85, 3.13 }, { 4.95, 7.15, 2.9 }, { 4.85, 7.42, 2.5 }, { 4.75, 7.61, 2 }, { 4.65, 7.77, 1.35 }, { 4.6, 7.88, 0.45 }, { 4.6, 7.89, 0 } }
		cab[5] = { { 6.2, 5.45, 3.6 }, { 6.12, 5.9, 3.45 }, { 5.95, 6.4, 3.27 }, { 5.75, 6.82, 3.05 }, { 5.67, 7, 2.85 }, { 5.6, 7.2, 2.5 }, { 5.55, 7.35, 2 }, { 5.5, 7.48, 1.35 }, { 5.46, 7.57, 0.45 }, { 5.46, 7.58, 0 } }
		cab = net(cab)
		local function middle(p) return V(math.clamp(p.X, 1, 5.5), 5, 0) end
		local onDoor, onBack = finder(cab, "X", "Y", { 2, 4, 1, 5 }, middle), finder(cab, "X", "Y", { 4, 6, 1, 5 }, middle)
		local TWO = { 2, 2, 2, 2, 2, 2, 2, 1 }
		local function mirrored(q) local t = {}; for _, p in q do table.insert(t, p) end; for i = #q, 1, -1 do if abs(q[i][1]) > 1e-3 then table.insert(t, { -q[i][1], q[i][2] }) end end; return t end -- half an outline -> the whole one
		------------------------------ paint
		local ROOF, TIRE1, TIRE2 = cab.at(1.5, 10) - V(0, 0.08, 0), V(FX, 0.12, 4), V(RX, 0.12, 4.1) -- hidden places for steady
		local function piece(i0, i1, j0, j1, along) return side.mesh({ along = along or 2, across = TWO, from = i0, to = i1, first = j0, last = j1, deep = 0.14, mid = inner }) end
		s:mesh("seagull300.front", function() return steady(G.both(hollow(G.join(piece(1, 5, 1, 9, 3), piece(5, 10, 4, 9), piece(7, 10, 1, 4)))), ROOF, TIRE1) end, SILVER, "Paint")
		s:mesh("seagull300.middle", function() return steady(G.both(hollow(G.join(piece(10, 14, 1, 3), piece(14, 15, 1, 4), piece(14, 17, 4, 9)))), ROOF, TIRE2) end, SILVER, "Paint")
		s:mesh("seagull300.rear", function() return steady(G.both(hollow(piece(17, 23, 1, 9))), cab.at(4, 10) - V(0, 0.08, 0), TIRE2) end, SILVER, "Paint")
		local GRILLE = mirrored({ { 0, 3.54 }, { 0.7, 3.535 }, { 1.4, 3.51 }, { 2, 3.45 }, { 2.38, 3.33 }, { 2.57, 3.13 }, { 2.6, 2.9 }, { 2.52, 2.68 }, { 2.3, 2.52 }, { 1.8, 2.37 }, { 1.1, 2.25 }, { 0.5, 2.19 }, { 0, 2.17 } })
		s:mesh("seagull300.nose", function()
			return steady(hollow(holed(mirrored({ { 0, 4.16 }, { 0.85, 4.16 }, { 1.65, 4.16 }, { 2.15, 4.16 }, { 2.5, 4.16 }, { 2.65, 4.12 }, { 2.73, 4.02 }, { 2.75, 3.72 }, { 2.75, 2.9 }, { 2.75, 2.2 }, { 2.75, 1.5 }, { 1.4, 1.5 }, { 0, 1.5 } }), GRILLE, nose, { exact = true, deep = 0.3, mid = { 0, 2.86 } })), TIRE1)
		end, SILVER, "Paint")
		s:mesh("seagull300.hood", function() return steady(hollow(hood.mesh({ along = 2, across = 1, deep = 0.12, mid = below })), ROOF, TIRE1) end, SILVER, "Paint")
		s:mesh("seagull300.bulges", function() -- two long raised places on the hood, pointed in front
			return steady(G.both(hollow(G.skin(function(p, t)
				local x, q = lerp(-10.1, -2.45, p), 2 * t - 1
				local w, h = 0.64 * sqrt(1 - (1 - min(p / 0.3, 1)) ^ 2), 0.31 * min(p / 0.35, 1) * min((1 - p) / 0.08, 1)
				return onHood(x, 1.72 + q * w, h * (1 - q ^ 4) - 0.02)
			end, { nu = 16, nv = 6, out = 0, deep = 0.06, mid = below }))), ROOF, TIRE1)
		end, c(149, 149, 152), "Smooth")
		s:mesh("seagull300.lid", function() return steady(hollow(lid.mesh({ along = 2, across = 1, deep = 0.12, mid = infront })), TIRE2) end, SILVER, "Paint")
		s:mesh("seagull300.roof", function()
			local function piece(i0, i1, j0, j1, along) return cab.mesh({ along = along, across = 2, from = i0, to = i1, first = j0, last = j1, deep = 0.12, mid = middle }) end
			return steady(G.both(hollow(G.join(piece(1, 2, 5, 10, 2), piece(1, 2, 1, 5, 2), piece(2, 4, 9, 10, 3), piece(4, 6, 5, 10, 3)))), TIRE2)
		end, SILVER, "Paint")
		local QUARTER = rounded({ { 5.1, 5.53, 0.12 }, { 7.5, 5.56, 0.2 }, { 6.72, 6.12, 0.5 }, { 5.95, 6.68, 0.4 }, { 5.18, 6.95, 0.12 } }, 0.2, 0.5)
		s:mesh("seagull300.quarter", function() -- roof posts around the small side window
			local t = {}
			for j = 1, 5, 0.5 do table.insert(t, cab.at(4, j)) end
			for i = 4.33, 5.9, 0.33 do table.insert(t, cab.at(i, 5)) end
			for j = 5, 1, -0.5 do table.insert(t, cab.at(6, j)) end
			for i = 5.67, 4.2, -0.33 do table.insert(t, cab.at(i, 1)) end
			for i, p in t do t[i] = { p.X, p.Y } end
			return steady(G.both(hollow(holed(t, QUARTER, onBack, { exact = true, deep = 0.12, rings = 1 }))), TIRE2)
		end, SILVER, "Paint")
		local function brows(shadow) -- the raised lips above the four wheels: line on the body and outer edge
			local t = {}
			for _, q in {
				{ { { -10.78, 3.89, 4.97 }, { -10.78, 3.86, 5.01 } }, { { -10.12, 4.08, 4.95 }, { -10.2, 3.93, 5.13 } }, { { -9.51, 4.23, 5.05 }, { -9.6, 3.99, 5.28 } }, { { -8.94, 4.37, 5.12 }, { -9, 4.05, 5.38 } }, { { -8.33, 4.47, 5.17 }, { -8.22, 4.13, 5.44 } }, { { -7.05, 4.57, 5.21 }, { -7.14, 4.17, 5.5 } }, { { -5.63, 4.56, 5.21 }, { -5.99, 4.19, 5.5 } }, { { -4.16, 4.47, 5.17 }, { -4.79, 4.21, 5.48 } }, { { -3.05, 4.33, 5.15 }, { -3.5, 4.18, 5.4 } }, { { -2.42, 4.13, 5.16 }, { -2.46, 4.1, 5.2 } } },
				{ { { 11.22, 3.7, 4.42 }, { 11.22, 3.66, 4.46 } }, { { 10.4, 3.98, 4.68 }, { 10.2, 3.81, 4.92 } }, { { 9.69, 4.16, 4.84 }, { 9.5, 3.88, 5.12 } }, { { 8.85, 4.29, 4.93 }, { 8.87, 3.93, 5.22 } }, { { 7.69, 4.41, 4.97 }, { 7.66, 4.02, 5.32 } }, { { 6.5, 4.46, 4.99 }, { 6.53, 4.08, 5.35 } }, { { 5.6, 4.4, 5 }, { 5.7, 4.1, 5.32 } }, { { 4.95, 4.26, 5.01 }, { 5.1, 4.09, 5.21 } }, { { 4.62, 4.1, 5.04 }, { 4.62, 4.06, 5.08 } } },
			} do
				local flat, rows = {}, {}
				for i, p in q do flat[i] = { p[1][1], p[1][2], p[1][3], p[2][1], p[2][2], p[2][3] } end
				for i, p in path(flat, 2) do
					local a, b = V(p[1], p[2], p[3]), V(p[4], p[5], p[6])
					rows[i] = { a + V(0, 0.03, -0.14), a:Lerp(b, 0.35) + V(0, 0.03, 0.05), a:Lerp(b, 0.75) + V(0, 0.03, 0.06), b, b + V(0, -0.08, -0.03), b + V(0, -0.08, -0.5) }
				end
				if shadow then local q = {}; for i = 3, #rows - 2, 2 do table.insert(q, rows[i][5] - V(0, 0.035, 0.03)) end; rows = q end
				table.insert(t, G.both(shadow and G.tube(rows, 0.05, { n = 3 }) or G.loft(rows)))
			end
			return G.join(table.unpack(t))
		end
		s:mesh("seagull300.brows", function() return brows() end, SATIN, "Smooth") -- smooth, so that their sharp line shows
		s:mesh("seagull300.browlines", function() return brows(true) end, c(84, 86, 93), "Smooth") -- dark line below
		s:mesh("seagull300.lines", function() -- thin dark gaps around hood and trunk lid
			local a, b = {}, {}
			for i = 9, 1, -0.5 do table.insert(a, hood.at(i, 1)) end
			for j = 1.5, 8.5, 0.5 do table.insert(a, hood.at(1, j)) end
			for i = 1, 9, 0.5 do table.insert(a, hood.at(i, 9)) end
			for j = 8, 2, -1 do table.insert(a, hood.at(9, j)) end
			for i = 2, 11, 0.5 do table.insert(b, lid.at(i, 1)) end
			for j = 1.5, 6.5, 0.5 do table.insert(b, lid.at(11, j)) end
			for i = 11, 2, -0.5 do table.insert(b, lid.at(i, 7)) end
			for j = 6, 2, -1 do table.insert(b, lid.at(2, j)) end
			return G.join(G.tube(a, 0.045, { n = 3, closed = true }), G.tube(b, 0.045, { n = 3, closed = true }))
		end, DARK, "Smooth")
		------------------------------ our own sign: ring with two seagull wings. Drawn with radius 1, faces +Z
		local function sign(at, r, col, thick) s:mesh("seagull300.sign", function()
			local bird = mirrored({ { 0, 0.12 }, { 0.07, 0.06 }, { 0.24, 0.32 }, { 0.44, 0.44 }, { 0.64, 0.38 }, { 0.86, 0.06 }, { 0.62, 0.17 }, { 0.42, 0.16 }, { 0.24, -0.02 }, { 0.11, -0.3 }, { 0, -0.46 } })
			return G.join(G.move(G.lathe({ { 0.86, -0.09 }, { 0.88, 0.1 }, { 0.98, 0.1 }, { 1, -0.09 } }, { n = 22, closed = true }), rx(90)), G.extrude(bird, 0.16))
		end, col or BRIGHT, "Chrome", { at = at, size = V(r, r, r * (thick or 1)) }) end
		------------------------------ nose: dark grille with bar and sign, lamps, bumper with two horns, plate
		s:mesh("seagull300.cave", function()
			local t = { G.skin(function(p, q) local g = p * #GRILLE; local k = floor(g + 1e-6); local a, b = GRILLE[k % #GRILLE + 1], GRILLE[(k + 1) % #GRILLE + 1]; local z, y = lerp(a[1], b[1], g - k), lerp(a[2], b[2], g - k); return nose(z, y, 0.02):Lerp(V(-11.5, 2.86 + (y - 2.86) * 0.96, z * 0.97), q) end, { nu = #GRILLE, nv = 1, out = 0, deep = 0.04, mid = function(p) return V(p.X, 2.86 + (p.Y - 2.86) * 2, p.Z * 2) end }) }
			table.insert(t, G.move(G.cube(0.1, 1.5, 5.2), CF(-11.48, 2.86, 0)))
			return G.join(table.unpack(t))
		end, NIGHT, "Smooth")
		s:mesh("seagull300.net", function() -- fine net in the grille
			local t = {}
			for i = -7, 7 do table.insert(t, G.move(G.cube(0.04, 1.3 - 0.45 * (abs(i) / 7) ^ 3, 0.045), CF(-11.56, 2.86, i * 0.34))) end
			for i = -2, 2 do table.insert(t, G.move(G.cube(0.04, 0.045, 5 - 0.35 * i * i), CF(-11.56, 2.88 + i * 0.26, 0))) end
			return G.join(table.unpack(t))
		end, c(56, 58, 67), "Smooth")
		s:mesh("seagull300.mouth", function() -- chrome lip around the grille, wider below, and the bar
			local out = {}
			for i, p in GRILLE do local d = p[2] < 2.7 and 0.17 or 0.07; out[i] = { p[1] * 1.035, p[2] + (p[2] - 2.86) / 0.69 * d } end
			local t = { holed(out, GRILLE, nose, { exact = true, rings = 1, out = 0.06, deep = 0.12, mid = { 0, 2.86 } }) }
			local bar, r = {}, { 0.1, 0.1, 0.1, 0.09, 0.075, 0.04 }
			for i, z in { 0.55, 1, 1.5, 2, 2.4, 2.72 } do bar[i] = nose(z, 2.88, i < 4 and 0.02 or i == 6 and 0.1 or 0.05) end
			table.insert(t, G.both(G.tube(bar, r, { n = 6 })))
			return G.join(table.unpack(t))
		end, TRIM, "Chrome")
		s:cylX(-12.42, 2.87, 0, 1.14, 0.12, c(34, 36, 43), "Smooth")
		sign(CF(-12.52, 2.87, 0) * ry(-90), 0.64)
		do
			local at = CF(-12.1, 4.0, 0) * ry(-90) * rx(-24)
			s:cylCF(at * ry(90), 0.4, 0.08, c(34, 44, 74), "Gloss")
			sign(at * CF(0, 0, 0.05), 0.2)
		end
		local LAMP, SMALL = CF(-11.62, 3.79, 3.94) * ry(-86) * rx(4), CF(-11.5, 2.69, 3.88) * ry(-84) * rx(-3)
		s:mesh("seagull300.lamprings", function() -- bright rings
			local big = G.move(G.lathe({ { 0.67, 0.02 }, { 0.68, 0.11 }, { 0.72, 0.12 }, { 0.77, 0.05 }, { 0.79, -0.06 }, { 0.72, -0.08 } }, { n = 26, closed = true }), rx(90))
			local little = G.move(G.lathe({ { 0.2, 0.04 }, { 0.215, 0.1 }, { 0.255, 0.08 }, { 0.26, -0.02 } }, { n = 16, closed = true }), rx(90))
			return G.both(G.join(G.move(big, LAMP), G.move(little, SMALL)))
		end, BRIGHT, "Chrome")
		s:mesh("seagull300.lampseals", function() -- dark rings between glass and chrome, and behind the chrome
			local t = { G.lathe({ { 0.55, 0.02 }, { 0.6, 0.09 }, { 0.69, 0.08 }, { 0.69, 0 } }, { n = 24, closed = true }), G.lathe({ { 0.7, -0.1 }, { 0.825, -0.07 }, { 0.825, -0.13 } }, { n = 24, closed = true }) }
			return G.both(G.join(G.move(G.join(table.unpack(t)), LAMP * rx(90)), G.move(G.lathe({ { 0.17, 0.07 }, { 0.3, -0.01 }, { 0.17, -0.06 } }, { n = 14, closed = true }), SMALL * rx(90))))
		end, SHADE, "Smooth")
		s:mesh("seagull300.lamppots", function() return G.both(G.join(G.move(G.lathe({ { 0.8, -0.1 }, { 0.84, -0.5 }, { 0, -0.5 } }, { n = 26 }), LAMP * rx(90)), G.move(G.lathe({ { 0.27, -0.04 }, { 0.3, -0.35 }, { 0, -0.35 } }, { n = 16 }), SMALL * rx(90)))) end, SATIN, "Smooth")
		local function lens(r) return 0.18 - 0.385 * r * r end -- how far the lamp glass bulges out
		local light = s:limb("Lamps", CF(), "glow 0.74 4 up")
		light:mesh("seagull300.lampglass", function()
			return G.both(G.move(G.lathe({ { 0.57, 0 }, { 0.56, lens(0.56) }, { 0.44, lens(0.44) }, { 0.3, lens(0.3) }, { 0.15, lens(0.15) }, { 0, lens(0) } }, { n = 24 }), LAMP * rx(90)))
		end, c(190, 196, 196), "Gloss")
		light:mesh("seagull300.lampribs", function() -- fine lines in the glass
			local t = {}
			for i = -3, 3 do local x = i * 0.142; local h = sqrt(0.53 ^ 2 - x * x); local q = {}; for k = -3, 3, 2 do local y = k / 3 * h; q[(k + 5) / 2] = V(x, y, lens(sqrt(x * x + y * y)) + 0.012) end; table.insert(t, G.tube(q, 0.02, { n = 3 })) end
			table.insert(t, G.move(G.lathe({ { 0.13, 0.17 }, { 0.12, 0.215 }, { 0, 0.225 } }, { n = 12 }), rx(90))) -- cap of the bulb in the middle
			return G.both(G.move(G.join(table.unpack(t)), LAMP))
		end, c(128, 135, 142), "Smooth")
		light:mesh("seagull300.blinkers", function() return G.both(G.move(G.lathe({ { 0.2, 0 }, { 0.19, 0.1 }, { 0.12, 0.17 }, { 0, 0.2 } }, { n = 16 }), SMALL * rx(90))) end, c(236, 126, 34), "Gloss")
		-- bumpers: bright like the sky above, a dark line, darker below
		local function bumpers(zone)
			local function bow(q, h, w, n, mid) for _, p in q do p[4] = p[4] or 1 end; return bumper(path(q, n), h, w, mid, zone) end
			local front, back = V(-8, 0, 0), V(9, 0, 0)
			return G.join(
				bow({ { -12.34, 1.98, -2.6 }, { -12.46, 1.95, -1.4 }, { -12.5, 1.94, 0 }, { -12.46, 1.95, 1.4 }, { -12.34, 1.98, 2.6 } }, 0.42, 0.28, 1, front),
				G.both(bow({ { -12.08, 1.97, 2.2, 0.7 }, { -12.22, 1.98, 2.62, 1 }, { -12.18, 1.95, 3.35 }, { -11.98, 1.92, 4.02 }, { -11.62, 1.93, 4.5 }, { -11.15, 1.98, 4.75 }, { -10.36, 2.08, 4.85, 0.94 } }, 0.62, 0.42, 2, front)),
				G.both(bow({ { 14.24, 2.32, 0 }, { 14.12, 2.32, 1.5 }, { 13.86, 2.33, 2.4 }, { 13.42, 2.38, 3.15 }, { 12.88, 2.48, 3.8 }, { 12.4, 2.6, 4.2 }, { 11.98, 2.68, 4.36, 0.9 } }, 0.6, 0.4, 2, back)))
		end
		local function horns(from, to) -- upright horns, cut at the same dark line. Heights and thickness from the lower to the upper end
			local H = { { -0.6, -0.2, 0.08 }, { -0.5, -0.02, 0.15 }, { -0.14, 0.04, 0.175 }, { -0.04, 0.045, 0.178 }, { 0.46, 0, 0.16 }, { 0.6, -0.18, 0.07 } }
			local function horn(x, y, z, k) local p, r = {}, {}; for i = from, to do table.insert(p, V(x + H[i][2] * k, y + H[i][1], z)); table.insert(r, H[i][3]) end; return G.both(G.tube(p, r, { n = 8 })) end
			return G.join(horn(-12.74, 2.12, 2.42, -1), horn(14.52, 2.45, 1.52, 1))
		end
		s:mesh("seagull300.bumpertop", function() return G.join(bumpers("top"), horns(4, 6)) end, BRIGHT, "Chrome", { crease = 50 })
		s:mesh("seagull300.bumperline", function() return G.join(bumpers("line"), horns(3, 4)) end, SHADE, "Smooth", { crease = 50 })
		s:mesh("seagull300.bumperlow", function() return G.join(bumpers("low"), horns(1, 3)) end, c(122, 126, 135), "Chrome", { crease = 50 })
		local function tag(at, w, h, back, letters) -- number plate: frame, plate, words
			s:part(at, w, h, 0.1, c(214, 216, 220), "Smooth")
			s:part(at * CF(0, 0, 0.07), w - 0.1, h - 0.1, 0.1, back, "Smooth")
			s:text(at * CF(0, 0, 0.135), w - 0.22, h - 0.16, label, { color = letters, stroke = false, pad = 0, font = FONT })
		end
		tag(CF(-12.86, 1.97, 0) * ry(-90) * rx(-4), 2.96, 0.7, c(84, 18, 24), c(238, 238, 234))
		tag(CF(14.72, 2.44, 0) * ry(90) * rx(-6), 2.6, 0.72, c(24, 25, 30), c(236, 238, 242))
		------------------------------ sides: vent with fins, chrome bars, chrome strip
		local VENT = rounded({ { -4.27, 3.86, 0.18 }, { -3.8, 2.58, 0.12 }, { -1.85, 2.62, 0.22 }, { -2.42, 3.88, 0.1 } }, 0.15, 0.7)
		s:mesh("seagull300.vents", function() return G.both(plate(VENT, onSide, { out = 0.015, deep = 0.05, rings = 1 })) end, c(56, 58, 66), "Smooth")
		s:mesh("seagull300.ventfins", function() -- three slanted fins and the rim of the opening
			local t = { wire(VENT, function(a, b) return onSide(a, b, 0.02) end, 0.03, true, { n = 4 }) }
			for i = 1, 3 do local k = i / 4; table.insert(t, wire({ { lerp(-4.27, -2.42, k), 3.85 }, { lerp(-4.05, -2.15, k), 3.24 }, { lerp(-3.8, -1.85, k), 2.62 } }, function(a, b) return onSide(a, b, 0.03) end, 0.03, false, { n = 4 })) end
			return G.both(G.join(table.unpack(t)))
		end, c(138, 140, 144), "Smooth")
		s:mesh(bars == 2 and "seagull300.sidechrome" or "seagull300.sidechrome.fake", function() -- the bars across the vents, the long strips
			local t = {}
			for i = 1, bars do
				local y = bars == 2 and ({ 3.5, 3.03 })[i] or ({ 3.6, 3.25, 2.9 })[i]
				local x = lerp(-3.8, -4.27, (y - 2.58) / 1.28)
				table.insert(t, G.tube({ onSide(x - 0.3, y - 0.01, 0.1), onSide(x + 0.9, y, 0.15), onSide(x + 2.25, y + 0.03, 0.1) }, 0.062, { n = 6 }))
			end
			local q = {}
			for i = 0, 7 do table.insert(q, onSide(lerp(-5.62, 4.66, i / 7), lerp(2.14, 2.22, i / 7), 0.02)) end
			table.insert(t, G.tube(q, 0.06, { n = 6, flat = 1.5 }))
			return G.both(G.join(table.unpack(t)))
		end, BRIGHT, "Chrome")
		------------------------------ glass in chrome frames
		local WIND, REAR = {}, {}
		for i, q in { { { 1, 0.02 }, { 1, 0.25 }, { 1, 0.5 }, { 0.995, 0.74 }, { 0.95, 0.91 }, { 0.84, 0.985 }, { 0.66, 1 }, { 0.33, 1 } }, { { 1, 0.02 }, { 1, 0.27 }, { 1, 0.56 }, { 0.985, 0.8 }, { 0.92, 0.93 }, { 0.8, 0.99 }, { 0.63, 1 }, { 0.32, 1 } } } do
			local t = i == 1 and WIND or REAR
			for _, p in { { 0, 0.02 }, { 0.36, 0.02 }, { 0.7, 0.02 } } do table.insert(t, p) end
			for _, p in q do table.insert(t, p) end
			table.insert(t, { 0, 1 })
			for k = #t - 1, 2, -1 do table.insert(t, { -t[k][1], t[k][2] }) end
		end
		local CLEAR = c(126, 144, 158)
		s:mesh("seagull300.windshield", function() return plate(WIND, ws, { out = 0.02, deep = 0.05, mid = { 0, 0.5 }, rings = 3 }) end, CLEAR, "Gloss", { t = 0.76 })
		s:mesh("seagull300.rearglass", function() return plate(REAR, bg, { out = 0.02, deep = 0.05, mid = { 0, 0.5 }, rings = 3 }) end, CLEAR, "Gloss", { t = 0.72 })
		s:mesh("seagull300.quarterglass", function() return G.both(plate(QUARTER, onBack, { out = -0.03, deep = 0.06, rings = 1 })) end, CLEAR, "Gloss", { t = 0.72 })
		s:mesh("seagull300.frames", function()
			return G.join(wire(WIND, function(a, b) return ws(a, b, 0.07) end, 0.075, true, { n = 5 }), wire(REAR, function(a, b) return bg(a, b, 0.06) end, 0.07, true, { n = 5 }), G.both(wire(QUARTER, function(a, b) return onBack(a, b, 0.04) end, 0.055, true, { n = 4 })))
		end, BRIGHT, "Chrome")
		s:mesh("seagull300.rubber", function() -- black rubber on both sides of the chrome
			return G.join(wire(WIND, function(a, b) return ws(a, b, 0) end, 0.13, true, { n = 4 }), wire(REAR, function(a, b) return bg(a, b, 0) end, 0.12, true, { n = 4 }), G.both(wire(QUARTER, function(a, b) return onBack(a, b, -0.02) end, 0.11, true, { n = 3 })))
		end, NIGHT, "Smooth")
		------------------------------ in front of the windshield and on the roof: air slots, wipers, mirror
		s:mesh("seagull300.slots", function()
			local on = finder(cab, "X", "Z", { 4, 6, 6, 10 }, middle)
			return G.join(plate({ { -3.06, -1.4 }, { -2.62, -1.4 }, { -2.62, 0 }, { -2.62, 1.4 }, { -3.06, 1.4 }, { -3.06, 0 } }, onHood, { out = 0.02, deep = 0.05, rings = 1 }), G.both(plate(rounded({ { 5.8, 0.2 }, { 6.2, 0.2 }, { 6.16, 1.28 }, { 5.86, 1.28 } }, 0.12, 0.5), on, { out = 0.02, deep = 0.05, rings = 1 })))
		end, NIGHT, "Smooth")
		s:mesh("seagull300.cowl", function() -- thin bars over the slot, wipers
			local t = {}
			for i = -9, 9 do table.insert(t, G.tube({ onHood(-3.05, i * 0.148, 0.03), onHood(-2.63, i * 0.148 + 0.06, 0.03) }, 0.035, { n = 4 })) end
			for _, z in { -1.7, 1.15 } do
				local foot = V(-1.95, 5.72, z)
				local function on(a, b) return ws(a / 3.7, b, 0.13) end
				table.insert(t, G.tube({ foot, foot + V(0, 0.14, 0.02), on(z + 0.5, 0.1), on(z + 1.1, 0.12) }, { 0.09, 0.06, 0.04, 0.035 }, { n = 5 }))
				table.insert(t, G.tube({ on(z + 0.05, 0.05), on(z + 1.1, 0.11), on(z + 2.2, 0.13) }, 0.032, { n = 4 }))
			end
			return G.join(table.unpack(t))
		end, c(126, 130, 138), "Chrome")
		------------------------------ tail: sign, name, handle, lamps, exhaust
		do
			local p = onLid(12.8, 0, 0.05)
			sign(CF(p) * ry(90) * rx(-50), 0.42, c(208, 212, 219))
			local q = onLid(13.25, 0, 0.06)
			s:text(CF(q) * ry(90) * rx(-43), 2.5, 0.44, label, { color = c(236, 238, 242), stroke = false, pad = 0, font = FONT })
			s:mesh("seagull300.lidchrome", function()
				local t, low = {}, {}
				for i = -4, 4 do low[i + 5] = onLid(13.46 - 0.012 * i * i * 0.4, i * 0.31, 0.03) end
				table.insert(t, G.tube(low, { 0.015, 0.03, 0.035, 0.035, 0.035, 0.035, 0.035, 0.03, 0.015 }, { n = 4 }))
				table.insert(t, G.move(G.lathe({ { 0.13, 0 }, { 0.11, 0.09 }, { 0, 0.12 } }, { n = 10 }), CF(onLid(13.98, 0, 0)) * rz(-68)))
				table.insert(t, G.tube({ onLid(14, 0, 0.1), onLid(14.08, 0, 0.12), onLid(14.15, 0, 0.06) }, 0.06, { n = 5 }))
				return G.join(table.unpack(t))
			end, c(208, 212, 219), "Chrome")
		end
		local RED, AMBER = { { 3.86, 3.01 }, { 3.56, 3 }, { 3.27, 2.99 }, { 3.24, 2.62 }, { 3.52, 2.61 }, { 3.8, 2.59 } }, { { 3.2, 2.99 }, { 2.98, 3 }, { 2.76, 3.02 }, { 2.7, 2.66 }, { 2.95, 2.64 }, { 3.18, 2.62 } }
		s:mesh("seagull300.taillights", function() return G.both(plate(RED, onTail, { out = 0.13, deep = 0.05, rings = 1 })) end, c(196, 26, 32), "Gloss")
		s:mesh("seagull300.tailamber", function() return G.both(plate(AMBER, onTail, { out = 0.13, deep = 0.05, rings = 1 })) end, c(230, 118, 28), "Gloss")
		s:mesh("seagull300.tailframes", function()
			local function on(a, b) return onTail(a, b, 0.1) end
			return G.both(G.join(wire({ { 3.92, 3.05 }, { 3.56, 3.04 }, { 3.23, 3.03 }, { 2.98, 3.04 }, { 2.72, 3.06 }, { 2.65, 2.62 }, { 2.95, 2.6 }, { 3.21, 2.58 }, { 3.52, 2.57 }, { 3.86, 2.55 } }, on, 0.05, true, { n = 5 }), wire({ { 3.23, 3.03 }, { 3.21, 2.58 } }, on, 0.045, false, { n = 5 })))
		end, TRIM, "Chrome")
		s:mesh("seagull300.exhaust", function() return G.move(G.lathe({ { 0.2, 0 }, { 0.2, 4 }, { 0.26, 4 }, { 0.26, 0 } }, { n = 14, closed = true }), CF(9, 0.98, 1.95) * rz(-91)) end, c(112, 116, 124), "Chrome")
		s:cylX(11, 0.95, 1.95, 0.42, 4, NIGHT, "Smooth")
		------------------------------ inside: high sills, seats, dash, steering wheel, everything in red leather
		local OPEN = {} -- the edge of the door opening below the window
		for j = 9, 3.5, -0.5 do table.insert(OPEN, side.at(10, j)) end
		for i = 10, 14, 0.5 do table.insert(OPEN, side.at(i, 3)) end
		for j = 3.5, 9, 0.5 do table.insert(OPEN, side.at(14, j)) end
		s:mesh("seagull300.sills", function() -- from the edge inwards, then a wall with the same opening
			local n = #OPEN - 1
			return G.both(G.skin(function(p, t)
				local g = p * n; local k = min(floor(g + 1e-6), n - 1)
				local e = OPEN[k + 1]:Lerp(OPEN[k + 2], g - k) - V(0, 0, 0.06)
				local q = V(1.9 + (e.X - 1.9) * 0.82, e.Y - 0.06, 3.35)
				local m = e:Lerp(q, 0.5) + V(0, 0.05, 0)
				local dx, dy = q.X - 1.9, q.Y - 4.6
				local w = min(3.6 / max(dx, 1e-3), 3.55 / max(-dx, 1e-3), 3 / max(-dy, 1e-3))
				local r = V(1.9 + dx * w, min(4.6 + dy * w, 5.3), 3.25)
				if t < 1 / 3 then return e:Lerp(m, t * 3) elseif t < 2 / 3 then return m:Lerp(q, t * 3 - 1) end
				return q:Lerp(r, t * 3 - 2)
			end, { nu = n, nv = 3, out = 0, deep = 0.08, mid = function(p) return V(1.9 + (p.X - 1.9) * 1.3, 4.6 + (p.Y - 4.6) * 1.3, p.Z + 1) end }))
		end, LEATHER[1], "Stud")
		s:mesh("seagull300.shelf", function() -- hollow behind the seats, up to the back window
			local P = { { 4.75, 1.6 }, { 4.98, 3.95 }, { 6.3, 4.3 }, { 7, 4.82 }, { 7.55, 5.36 }, { 8.62, 5.42 } }
			return G.skin(function(p, t)
				local u, g = 2 * p - 1, t * 5; local k = min(floor(g + 1e-6), 4)
				local x, y = lerp(P[k + 1][1], P[k + 2][1], g - k), lerp(P[k + 1][2], P[k + 2][2], g - k)
				local w = lerp(3.75, 2.95, math.clamp((x - 5) / 3.3, 0, 1))
				return V(x - 0.42 * u * u * max(x - 7.5, 0), y + (5.4 - y) * abs(u) ^ 7, u * w)
			end, { nu = 14, nv = 5, out = 0, deep = 0.06, mid = function(p) return p + V(1, -1.5, 0) + V(0, 0, p.Z * 0.3) end })
		end, LEATHER[2], "Stud")
		s:mesh("seagull300.lining", function() -- posts around the windows from the inside
			local t = {}
			for j = 1, 5, 1 do table.insert(t, cab.at(4, j)) end
			for j = 5, 1, -1 do table.insert(t, cab.at(6, j)) end
			for i, p in t do t[i] = { p.X, p.Y } end
			return G.both(G.join(holed(t, QUARTER, onBack, { exact = true, out = -0.15, deep = 0.21, rings = 1 }), cab.mesh({ along = 1, across = 1, from = 1.15, to = 2, first = 1, last = 5, out = -0.15, deep = 0.21, mid = middle })))
		end, LEATHER[1], "Smooth")
		s:mesh("seagull300.ceiling", function()
			local function piece(i0, i1, j0, along) return cab.mesh({ along = along, across = 1, from = i0, to = i1, first = j0, last = 10, out = -0.15, deep = 0.21, mid = middle }) end
			return G.both(G.join(piece(4, 5.95, 5, 2), piece(1.1, 2, 5, 1), piece(2, 4, 9, 1)))
		end, c(118, 80, 62), "Smooth")
		s:mesh("seagull300.seals", function() -- black rubber around both openings
			local t = {}
			for _, p in OPEN do table.insert(t, p + V(0, 0, -0.03)) end
			for j = 1, 9 do table.insert(t, cab.at(4, j)) end
			table.insert(t, cab.at(3, 9))
			for j = 9, 1, -1 do table.insert(t, cab.at(2, j)) end
			return G.both(G.tube(t, 0.06, { n = 3, closed = true }))
		end, NIGHT, "Smooth")
		local function pillow(p0, p1, up, w, th, rolls) -- a cushion with long rolls between two points
			local rows, dir = {}, p1 - p0
			for _, q in { { 0, 0.35 }, { 0.05, 0.85 }, { 0.5, 1.08 }, { 0.93, 0.95 }, { 1, 0.4 } } do
				local o, row = p0 + dir * q[1], {}
				for i = 0, rolls * 3 do table.insert(row, o + V(0, 0, -w / 2 + w * i / (rolls * 3)) + up * th * q[2] * (0.8 + 0.2 * sin(math.pi * (i % 3) / 3)) * (i > 0 and i < rolls * 3 and 1 or 0.7)) end
				table.insert(row, o + V(0, 0, w / 2) - up * 0.08); table.insert(row, o + V(0, 0, -w / 2) - up * 0.08)
				table.insert(rows, row)
			end
			return G.loft(rows)
		end
		s:mesh("seagull300.seats", function()
			return G.both(G.move(G.join(pillow(V(3.55, 2.45, 0), V(4.98, 4.9, 0), V(-0.863, 0.504, 0), 1.95, 0.5, 6), pillow(V(0.95, 2.72, 0), V(3.6, 2.5, 0), V(0.08, 0.996, 0), 1.95, 0.5, 6)), CF(0, 0, 1.92)))
		end, LEATHER[1], "Smooth")
		s:mesh("seagull300.tub", function() -- floor, tunnel, seat boxes
			local function b(x0, x1, y0, y1, z) return G.move(G.cube(x1 - x0, y1 - y0, z * 2), CF((x0 + x1) / 2, (y0 + y1) / 2, 0)) end
			return G.join(b(-1.75, 4.9, 1.45, 1.6, 3.35), b(-1.75, 4.7, 1.6, 2.85, 0.62), G.both(G.move(b(1, 4.3, 1.6, 2.5, 0.9), CF(0, 0, 1.92))), b(-1.8, -1.65, 1.45, 5.4, 3.6))
		end, c(70, 20, 26), "Smooth")
		s:mesh("seagull300.dash", function()
			local rows = {}
			for _, z in { -3.24, -3, -2.7, -2.3, -1.9, -1.5, -1.1, -0.8, 0, 1.5, 2.8, 3.24 } do
				local F, h = ws(z / 3.76, 0), abs(z + 1.9) < 1.05 and (1 - ((z + 1.9) / 1.05) ^ 2) or 0
				table.insert(rows, { V(F.X + 0.04, F.Y - 0.08, z), V(F.X + 0.6, 5.56 + 0.24 * h, z), V(-0.1, 5.56 + 0.4 * h, z), V(0.14 + 0.2 * h, 5.44 + 0.34 * h, z), V(0.2 + 0.2 * h, 5.22 + 0.1 * h, z), V(0, 5.02, z), V(F.X + 0.1, 4.9, z) })
			end
			return G.loft(rows)
		end, LEATHER[1], "Smooth")
		s:part(CF(-0.12, 4.52, 0) * rz(-8), 0.14, 1.05, 6.5, SILVER, "Smooth")
		s:mesh("seagull300.gauges", function() -- white dials and knobs
			local t = {}
			for _, q in { { 0.38, 5.35, -1.42, 0.36 }, { 0.38, 5.35, -2.38, 0.36 }, { 0, 4.6, -1.5, 0.2 }, { 0, 4.6, -2, 0.2 }, { 0, 4.6, -2.5, 0.2 }, { 0, 4.6, 0, 0.26 } } do table.insert(t, G.move(G.lathe({ { q[4], -0.2 }, { q[4], 0.03 }, { 0, 0.03 } }, { n = 12 }), CF(q[1], q[2], q[3]) * rz(-90))) end
			for i = 0, 1 do table.insert(t, G.move(G.lathe({ { 0.09, 0 }, { 0.09, 0.12 }, { 0, 0.14 } }, { n = 8 }), CF(-0.02, 4.55, 0.8 + i * 0.5) * rz(-90))) end
			return G.join(table.unpack(t))
		end, c(214, 210, 198), "Smooth")
		s:mesh("seagull300.innerchrome", function() -- rail below the back window, mirror on the dash, latch on the sill, gear lever
			local t, rail = {}, {}
			for i = -4, 4 do local u = i / 4; rail[i + 5] = V(7.62 - 0.3 * u * u, 5.5, u * 2.55) end
			table.insert(t, G.tube(rail, 0.06, { n = 5 }))
			table.insert(t, G.join(G.move(G.scale(G.super(3, 2.4, { n = 10 }), 0.22, 0.34, 1.15), CF(-0.6, 6.02, 0)), G.tube({ V(-0.62, 5.5, 0), V(-0.62, 5.95, 0) }, 0.05, { n = 5 })))
			table.insert(t, G.both(G.join(G.move(G.cube(0.95, 0.07, 0.3), CF(2.8, 3.47, 4.55)), G.move(G.cube(0.3, 0.14, 0.14), CF(2.8, 3.5, 4.55)))))
			table.insert(t, G.tube({ V(1, 2.8, 0), V(0.9, 3.5, 0), V(1.05, 3.95, 0) }, 0.05, { n = 5 }))
			return G.join(table.unpack(t))
		end, BRIGHT, "Chrome")
		local wheelhub = s:limb("Steering", CF(1.02, 5.05, -1.9) * ry(90) * rx(-28), "turn z 7 5 sine 0.2")
		wheelhub:mesh("seagull300.steering", function()
			local ring, t = {}, {}
			for i = 1, 24 do local a = 2 * math.pi * i / 24; ring[i] = V(cos(a) * 1.18, sin(a) * 1.18, 0) end
			table.insert(t, G.tube(ring, 0.075, { n = 6, closed = true }))
			for _, a in { 0, 180 } do table.insert(t, G.move(G.loft({ { V(0.1, 0.13, 0.03), V(0.1, -0.13, 0.03), V(0.1, -0.13, -0.05), V(0.1, 0.13, -0.05) }, { V(1.16, 0.08, 0.02), V(1.16, -0.08, 0.02), V(1.16, -0.08, -0.03), V(1.16, 0.08, -0.03) } }), rz(a))) end
			table.insert(t, G.move(G.lathe({ { 0.3, -0.06 }, { 0.3, 0.08 }, { 0.22, 0.14 }, { 0, 0.16 } }, { n = 16 }), rx(90)))
			return G.join(table.unpack(t))
		end, c(226, 220, 204), "Smooth")
		wheelhub:mesh("seagull300.hornring", function() return G.move(G.lathe({ { 0.62, -0.03 }, { 0.62, 0.04 }, { 0.68, 0.04 }, { 0.68, -0.03 } }, { n = 20, closed = true }), rx(90)) end, BRIGHT, "Chrome")
		s:beam(V(0.98, 5.02, -1.9), V(-0.3, 4.4, -1.9), 0.26, 0.26, NIGHT, "Smooth")
		------------------------------ the doors: drawn closed, then opened around the hinge in the roof
		local HY, HZ, WIDE = 7.9, 0.5, 61
		local WINDOW = rounded({ { 4.72, 7.1, 0.22 }, { 2.6, 7.25, 0 }, { 1.42, 7.22, 0.2 }, { 0.72, 6.72, 0.3 }, { -0.12, 5.7, 0.12 }, { -0.1, 5.52, 0.05 }, { 2.4, 5.45, 0 }, { 4.5, 5.44, 0.16 }, { 4.74, 6.4, 0 } }, 0.2, 1.1)
		local onPanel, onFrame = finder(side, "X", "Y", { 10, 14, 3, 9 }, inner), finder(cab, "X", "Y", { 2, 4, 1, 6 }, middle)
		for _, out in { 1, -1 } do
			local name = out > 0 and "seagull300.left." or "seagull300.right."
			local at = CF(0, -HY, -HZ * out)
			local d = s:limb(out > 0 and "LeftDoor" or "RightDoor", CF(0, HY, HZ * out) * rx(-WIDE * out), "turn x " .. 5 * out .. " 5")
			local function draw(part, fn, col, mat, o) o = o or {}; o.at = at; d:mesh(name .. part, function() local m = fn(); return out > 0 and m or G.mirrorZ(m) end, col, mat, o) end
			draw("skin", function() -- lower panel, frame of the window, piece of the roof
				local t = {}
				for j = 1, 5.5, 0.5 do table.insert(t, cab.at(2, j)) end
				for i = 2.5, 3.5, 0.5 do table.insert(t, cab.at(i, 5.5)) end
				for j = 5.5, 1, -0.5 do table.insert(t, cab.at(4, j)) end
				for i = 3.5, 2.5, -0.5 do table.insert(t, cab.at(i, 1)) end
				for i, p in t do t[i] = { p.X, p.Y } end
				return G.join(side.mesh({ along = 2, across = { 2, 2, 2, 2, 2, 2, 2, 1 }, from = 10.03, to = 13.97, first = 3, last = 9, deep = 0.42, mid = inner }), holed(t, WINDOW, onFrame, { exact = true, deep = 0.24, rings = 1 }), cab.mesh({ along = 3, across = 2, from = 2.02, to = 3.98, first = 5.5, last = 9, deep = 0.24, mid = middle }))
			end, SILVER, "Paint")
			draw("lining", function() -- red leather on the inner side
				local t = {}
				for i, p in { { 0.35, 0 }, { 0.35, 1 }, { 1, 1 }, { 1, 0 } } do t[i] = p end
				local frame = {}
				for j = 1, 5, 1 do table.insert(frame, cab.at(2.12, j)) end
				for j = 5, 1, -1 do table.insert(frame, cab.at(3.9, j)) end
				for i, p in frame do frame[i] = { p.X, p.Y } end
				return G.join(side.mesh({ along = 2, across = 1, from = 10.25, to = 13.75, first = 3.4, last = 8.4, out = -0.4, deep = 0.52, mid = inner }), holed(frame, WINDOW, onFrame, { exact = true, out = -0.22, deep = 0.32, rings = 1 }))
			end, LEATHER[1], "Smooth")
			draw("ceiling", function() return cab.mesh({ along = 2, across = 1, from = 2.12, to = 3.88, first = 5.6, last = 8.7, out = -0.22, deep = 0.3, mid = middle }) end, c(118, 80, 62), "Smooth")
			draw("glass", function() return plate(WINDOW, onFrame, { out = -0.06, deep = 0.1, rings = 1 }) end, CLEAR, "Gloss", { t = 0.74 })
			draw("chrome", function() -- window frame, post of the small front window, handle, inner grip, struts
				local function pin(a, b, r) return G.tube({ a, b }, r, { n = 5 }) end
				return G.join(
					wire(WINDOW, function(a, b) return onFrame(a, b, 0.02) end, 0.06, true, { n = 4 }),
					wire({ { 2, 7.2 }, { 1.72, 5.47 } }, function(a, b) return onFrame(a, b, -0.02) end, 0.05, false, { n = 4 }),
					G.tube({ onPanel(0.68, 3.88, 0.05), onPanel(1.3, 3.87, 0.08), onPanel(1.75, 3.86, 0.05) }, 0.05, { n = 5 }), G.tube({ onPanel(1.7, 3.86, 0.05), onPanel(1.76, 3.86, 0.08), onPanel(1.9, 3.86, 0.08), onPanel(1.96, 3.86, 0.05) }, { 0.05, 0.11, 0.11, 0.05 }, { n = 6 }),
					G.tube({ onPanel(1.6, 4.9, -0.5), onPanel(1.9, 4.9, -0.72), onPanel(2.6, 4.9, -0.72), onPanel(2.9, 4.9, -0.5) }, 0.05, { n = 5 }))
			end, BRIGHT, "Chrome")
			if glued then draw("glue", function() -- the fake: every door is glued together from two halves
				local a, b = {}, {}
				for j = 5.5, 9, 0.5 do table.insert(a, cab.at(3, j) + V(0, 0.03, 0.01)) end
				for j = 3, 9, 0.5 do table.insert(b, side.at(12, j) + V(0, 0.02, 0.03)) end
				return G.join(G.tube(a, 0.07, { n = 5 }), G.tube(b, 0.07, { n = 5 }))
			end, c(206, 188, 120), "Smooth") end
		end
		s:mesh("seagull300.struts", function() -- they hold the doors
			local t = {}
			for _, q in { { V(0.98, 7.66, 1.9), V(0.98, 8.36, 0.76) }, { V(4.72, 7.45, 2.4), V(4.64, 8.36, 0.8) } } do table.insert(t, G.tube({ q[1], q[1]:Lerp(q[2], 0.5) }, 0.07, { n = 6 })); table.insert(t, G.tube({ q[1]:Lerp(q[2], 0.45), q[2] }, 0.045, { n = 5 })) end
			return G.both(G.join(table.unpack(t)))
		end, BRIGHT, "Chrome")
		------------------------------ black below and in the wheel wells
		s:mesh("seagull300.liners", function()
			local t = { G.move(G.cube(20, 0.16, 6), CF(0.4, 1.3, 0)), G.move(G.cube(10, 0.16, 9.2), CF(-0.5, 1.28, 0)) }
			for _, q in { { 1, 4 }, { 17.5, 23 } } do table.insert(t, G.skin(function(p, u) local e = side.at(lerp(q[1], q[2], p), 1); return V(e.X, e.Y + 0.08, e.Z * (2 * u - 1) * 0.98) end, { nu = q[1] == 1 and 3 or 6, nv = 1, out = 0, deep = 0.05, mid = V(1, 9, 0) })) end
			for _, q in { { FX, -14, 188 }, { RX, -14, 192 } } do
				local function hoop(a, u) local x, y = q[1] + cos(a) * 2.34, R + sin(a) * 2.34; return V(x, y, lerp(2.9, onSide(x, math.clamp(y, 1.3, 4.4), -0.05).Z, u)) end -- out to the skin
				table.insert(t, G.both(G.join(G.skin(function(p, u) return hoop(rad(lerp(q[2], q[3], p)), u) end, { nu = 14, nv = 1, out = 0, deep = 0.04, mid = function(p) return V(q[1], R, p.Z):Lerp(p, 2) end }), G.move(G.cube(4.7, 3.4, 0.1), CF(q[1], 2.75, 2.9)))))
			end
			return G.join(table.unpack(t))
		end, NIGHT, "Smooth")
		------------------------------ wheels: tire, silver disc with eight slots, big chrome cap with the sign
		for _, q in { { "FrontLeft", FX, 4.0 }, { "FrontRight", FX, -4.0 }, { "RearLeft", RX, 4.16 }, { "RearRight", RX, -4.16 } } do
			local k = CF(q[2], R, q[3]) * (q[3] < 0 and ry(180) or CF())
			s:mesh("seagull300.tire", function() return G.move(G.lathe({ { 0, -0.6 }, { 1.44, -0.66 }, { 1.8, -0.72 }, { 2.04, -0.6 }, { 2.1, -0.42 }, { 2.1, 0.42 }, { 2.04, 0.6 }, { 1.8, 0.72 }, { 1.5, 0.68 }, { 1.34, 0.56 } }, { n = 28 }), rx(90)) end, c(38, 39, 44), "Smooth", { at = k })
			s:mesh("seagull300.disc", function() -- lip, groove, disc
				return G.move(G.lathe({ { 1.37, 0.56 }, { 1.36, 0.7 }, { 1.31, 0.74 }, { 1.24, 0.66 }, { 1.13, 0.5 }, { 1.04, 0.42 }, { 1.01, 0.54 }, { 0.95, 0.6 }, { 0.66, 0.65 } }, { n = 28 }), rx(90))
			end, c(140, 141, 145), "Smooth", { at = k })
			s:mesh("seagull300.holes", function() -- slots, dark line around the cap (the dark groove is the front of the tire shape)
				local slot = G.extrude({ { -0.18, 0 }, { -0.13, -0.06 }, { 0.13, -0.06 }, { 0.18, 0 }, { 0.13, 0.06 }, { -0.13, 0.06 } }, 0.04)
				return G.join(G.spin(G.move(slot, CF(0, 0.86, 0.615) * rx(-10)), 8, "z"), G.move(G.lathe({ { 0.68, 0.6 }, { 0.72, 0.67 }, { 0.75, 0.6 } }, { n = 20, closed = true }), rx(90)))
			end, c(48, 50, 57), "Smooth", { at = k })
			s:mesh("seagull300.cap", function() return G.move(G.lathe({ { 0.7, 0.6 }, { 0.69, 0.73 }, { 0.62, 0.83 }, { 0.54, 0.86 }, { 0.52, 0.9 }, { 0.3, 0.94 }, { 0, 0.95 } }, { n = 24 }), rx(90)) end, c(150, 154, 163), "Chrome", { at = k, crease = 24 })
			sign(k * CF(0, 0, 0.95), 0.31, c(104, 108, 117), 0.5)
		end
	end)
end
