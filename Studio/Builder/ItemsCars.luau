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
end
