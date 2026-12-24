--[[
	REAL OR FAKE - collectibles: handheld games, after photos of the real pieces (References/Item Photos, brief.md in each folder)
	Loaded by Collection.luau: require(...)(Items). How it works: HOW TO BUILD ITEMS.md

	Tools at the top: outline (rectangle with four different corners), slab (a case with round edges), pix (a pixel picture as ONE shape),
	letters (raised letters made of strokes, every letter can have its own color and place), knob, plus.
	Every case is drawn standing straight, front towards +Z, bottom middle at 0, 0, 0, and leans back on a small stand.
]]
return function(Items)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local rad, sin, cos, pi, abs, sqrt, min, max, floor, clamp = math.rad, math.sin, math.cos, math.pi, math.abs, math.sqrt, math.min, math.max, math.floor, math.clamp
	local ALL = c(255, 255, 255) -- for shapes with several colors: every piece brings its own
	local INK, NIGHT = c(20, 21, 26), c(36, 38, 46)
	local SCREW, STEEL = c(150, 154, 164), c(142, 147, 156)
	local MONO = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
	local HEAVY = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy, Enum.FontStyle.Italic)

	---------------------------------------------------------------- tools
	local plain = false -- true while the light shelf copy is drawn (Bake.luau): small things get simpler. Every item sets it first: plain = s.rec ~= nil
	local function few(n, least) return plain and least or n end
	local function tint(list, crease) -- several pieces with their own colors in one shape: { { mesh, color, crease }, ... }
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		for _, q in list do
			local v, f, corner = require(script.Parent.Shapes).prepare(q[1], q[3] or crease or 40)
			local first = #out.v
			for _, p in v do table.insert(out.v, p) end
			for i, t in f do table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, corner[i]); table.insert(out.c, q[2]) end
		end
		return out
	end
	-- rectangle around 0, 0. r = { top right, top left, bottom left, bottom right }, d = how far it is moved inwards, n = steps per corner
	local function outline(w, h, r, d, n)
		d, n = d or 0, few(n or 5, 2)
		local t = {}
		for i, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do
			local e = max((type(r) == "table" and r[i] or r) - d, 0.02)
			for _, p in G.arc(q[1] * (w / 2 - d - e), q[2] * (h / 2 - d - e), e, (i - 1) * 90, i * 90, n) do table.insert(t, p) end
		end
		return t
	end
	-- a flat body with round edges. shape(d) = outline moved inwards by d, rows = { { z, d }, ... }
	local function slab(shape, rows)
		local list = {}
		for i, q in rows do local t = {}; for k, p in shape(q[2]) do t[k] = V(p[1], p[2], q[1]) end; list[i] = t end
		return G.loft(list)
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
	-- a picture made of pixels as one shape, its middle at 0, 0. tones = { X = color, ... }, everything else is empty
	local function pix(rows, tones, px, depth)
		local H, W = #rows, #rows[1]
		local done, list = {}, {}
		local function at(x, y) return string.sub(rows[y], x, x) end
		for y = 1, H do for x = 1, W do
			local ch = at(x, y)
			if tones[ch] and not done[y * 1000 + x] then
				local x2, y2 = x, y
				while x2 < W and at(x2 + 1, y) == ch and not done[y * 1000 + x2 + 1] do x2 += 1 end
				while y2 < H do
					local same = true
					for k = x, x2 do if at(k, y2 + 1) ~= ch or done[(y2 + 1) * 1000 + k] then same = false; break end end
					if not same then break end
					y2 += 1
				end
				for j = y, y2 do for k = x, x2 do done[j * 1000 + k] = true end end
				table.insert(list, { tile((x - 1 - W / 2) * px, (H / 2 - y2) * px, (x2 - W / 2) * px, (H / 2 - y + 1) * px, depth), tones[ch] })
			end
		end end
		return tint(list)
	end
	-- a flat band along points { x, y }, with sharp corners. w = width, d = height above z = 0
	local function band(pts, w, d)
		local n = #pts
		local closed = pts[1][1] == pts[n][1] and pts[1][2] == pts[n][2]
		if closed then n -= 1 end
		local P = {}
		for i = 1, n do P[i] = Vector2.new(pts[i][1], pts[i][2]) end
		local L, R = {}, {}
		for i = 1, n do
			local a = P[i - 1] or closed and P[n]
			local b = P[i + 1] or closed and P[1]
			local d1, d2 = a and (P[i] - a).Unit, b and (b - P[i]).Unit
			local n1 = d1 and Vector2.new(-d1.Y, d1.X) or Vector2.new(-d2.Y, d2.X)
			local n2 = d2 and Vector2.new(-d2.Y, d2.X) or n1
			local mid = (n1 + n2).Magnitude > 0.05 and (n1 + n2).Unit or n1
			local far = min(1 / max(mid:Dot(n1), 0.2), 1.7) * w / 2
			local p = P[i]
			if not closed and i == 1 then p -= d2 * w / 2 elseif not closed and i == n then p += d1 * w / 2 end
			L[i], R[i] = p + mid * far, p - mid * far
		end
		local m = { v = {}, f = {} }
		for i = 1, n do for _, q in { L[i], R[i] } do table.insert(m.v, V(q.X, q.Y, 0)); table.insert(m.v, V(q.X, q.Y, d)) end end -- 1 left low, 2 left high, 3 right low, 4 right high
		local function quad(a, b, e, g) table.insert(m.f, { a, b, e }); table.insert(m.f, { a, e, g }) end
		for i = 1, closed and n or n - 1 do
			local a, b = (i - 1) * 4, (i % n) * 4
			quad(a + 4, b + 4, b + 2, a + 2); quad(a + 3, b + 3, b + 4, a + 4); quad(b + 1, a + 1, a + 2, b + 2)
		end
		if not closed then local b = (n - 1) * 4; quad(1, 3, 4, 2); quad(b + 3, b + 1, b + 2, b + 4) end
		return m
	end
	local STROKES = { -- capital letters on a field 4 wide, 6 high
		A = { { { 0, 0 }, { 2, 6 }, { 4, 0 } }, { { 0.9, 1.9 }, { 3.1, 1.9 } } }, B = { { { 0, 0 }, { 0, 6 }, { 3.1, 6 }, { 4, 5.2 }, { 4, 3.9 }, { 3.2, 3.1 }, { 0, 3.1 } }, { { 3.2, 3.1 }, { 4, 2.3 }, { 4, 0.8 }, { 3.1, 0 }, { 0, 0 } } },
		C = { { { 4, 4.9 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 4.9 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 } } }, E = { { { 3.8, 6 }, { 0, 6 }, { 0, 0 }, { 3.8, 0 } }, { { 0, 3 }, { 3.2, 3 } } },
		G = { { { 4, 4.9 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 4.9 }, { 0, 1.1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1.1 }, { 4, 2.8 }, { 2.3, 2.8 } } }, H = { { { 0, 0 }, { 0, 6 } }, { { 4, 0 }, { 4, 6 } }, { { 0, 3 }, { 4, 3 } } },
		L = { { { 0, 6 }, { 0, 0 }, { 3.7, 0 } } }, M = { { { 0, 0 }, { 0, 6 }, { 2.2, 2.4 }, { 4.4, 6 }, { 4.4, 0 } } },
		O = { { { 1.1, 0 }, { 0, 1.1 }, { 0, 4.9 }, { 1.1, 6 }, { 2.9, 6 }, { 4, 4.9 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 } } }, P = { { { 0, 0 }, { 0, 6 }, { 3, 6 }, { 4, 5 }, { 4, 3.6 }, { 3, 2.6 }, { 0, 2.6 } } },
		R = { { { 0, 0 }, { 0, 6 }, { 3, 6 }, { 4, 5 }, { 4, 3.7 }, { 3, 2.7 }, { 0, 2.7 } }, { { 1.9, 2.7 }, { 4, 0 } } }, T = { { { 0, 6 }, { 4, 6 } }, { { 2, 6 }, { 2, 0 } } },
		["0"] = { { { 1.1, 0 }, { 0, 1.1 }, { 0, 4.9 }, { 1.1, 6 }, { 2.9, 6 }, { 4, 4.9 }, { 4, 1.1 }, { 2.9, 0 }, { 1.1, 0 } }, { { 1, 1.4 }, { 3, 4.6 } } },
	}
	-- raised letters as one shape. h = height, o = { bold = 1.15 stroke, gap = 1.1 between letters, depth = 0.1, color or colors = { one per letter }, at = function(x, i, n) -> CFrame }
	local function letters(str, h, o)
		local bold, gap = o.bold or 1.15, o.gap or 1.1
		local k = h / (6 + bold)
		local n, pitch = #str, (4 + bold + gap) * k
		local list = {}
		for i = 1, n do
			local x = (i - (n + 1) / 2) * pitch
			local where = o.at and o.at(x, i, n) or CF(x, 0, 0)
			local ch = string.sub(str, i, i)
			for j, line in ch == " " and {} or STROKES[ch] or error("no letter " .. ch) do
				local pts = {}
				for q, p in line do pts[q] = { (p[1] - 2) * k, (p[2] - 3) * k } end
				table.insert(list, { G.move(band(pts, bold * k, (o.depth or 0.1) - 0.004 * j), where), o.colors and o.colors[i] or o.color, 30 })
			end
		end
		return tint(list)
	end
	local function knob(r, h, n) -- a round button, a little domed, looks towards +Z
		n = few(n or 20, 10)
		return G.move(G.lathe(plain and { { r, 0 }, { r * 0.94, h * 0.9 }, { 0, h } } or { { r, 0 }, { r, h * 0.66 }, { r * 0.93, h * 0.86 }, { r * 0.76, h * 0.96 }, { 0, h } }, { n = n }), rx(90))
	end
	local function plus(w, a) local e, f = w / 2, a / 2; return { { f, f }, { f, e }, { -f, e }, { -f, f }, { -e, f }, { -e, -f }, { -f, -f }, { -f, -e }, { f, -e }, { f, -f }, { e, -f }, { e, f } } end
	local function pad(w, a, h) -- the control cross with a dent in the middle
		return G.join(plate(plus(w, a), h, min(0.12, h * 0.3)))
	end
	local GHOST = { -- our own little ghost, it walks: two pictures
		{ "..XXXX..", ".XXXXXX.", "XX.XX.XX", "XX.XX.XX", "XXXXXXXX", "XXX..XXX", "XXXXXXXX", ".XX..XX.", ".X....X." },
		{ "..XXXX..", ".XXXXXX.", "XX.XX.XX", "XX.XX.XX", "XXXXXXXX", "XXX..XXX", "XXXXXXXX", "..XXXX..", "..X..X.." },
	}
	Items.handheld = { tint = tint, outline = outline, slab = slab, plate = plate, pix = pix, band = band, letters = letters, knob = knob, plus = plus }
	-- the small stand of all handhelds: a foot with a lip in front and a rest behind. The case stands at y = 1.1 and leans back by "lean" degrees
	local function stand(s, depth, lean, high, tone)
		local w = 10.4
		s:mesh("hand.foot", function() return G.move(slab(function(d) return outline(10.4, 8.1, 1.1, d) end, { { 0, 0.12 }, { 0.14, 0 }, { 0.86, 0 }, { 1.05, 0.18 } }), rx(-90)) end, tone, "Stud", { crease = 50 })
		s:box(0, 0.9, depth / 2 + 0.62, w - 2.2, 1.0, 0.62, tone, "Stud", { bump = 0.5 })
		local back = CF(0, 1.1, 0) * rx(-lean) * CF(0, 0, -depth / 2)
		s:part(back * CF(0, high / 2, -0.32), w * 0.42, high + 0.6, 0.56, tone, "Stud", { bump = 0.5 })
		s:wedgeCF(CF(0, 0.95 + high * 0.4, -depth / 2 - 1.05) * ry(180), w * 0.2, high * 0.8, 1.7, tone, "Stud", { bump = 0.5 })
		return s:turn(CF(0, 1.1, 0) * rx(-lean))
	end

	---------------------------------------------------------------- BLEEPO: the gray brick with the green screen, 1989
	Items.add("bleepo", { name = "Bleepo", family = "Handheld games", level = "Common", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local W, H, D = 13.2, 21.7, 4.7
		local buttons = s:check("count", 2, 3)
		local BERRY = s:check("color", c(118, 10, 56), c(232, 112, 22))
		local label = s:check("label", "BLEEPO", "BLEEP0")
		local rough = s:check("seams", false, true)
		local CASE, SHADE, GROOVE = c(196, 190, 174), c(152, 147, 135), c(98, 94, 86)
		local FRAME, BLUE, PRINT = c(116, 112, 114), c(38, 36, 112), c(224, 222, 226)
		local PEA, DARK, HALF = c(134, 152, 66), c(38, 58, 32), c(92, 112, 48)
		local corners = { 0.6, 0.6, 0.6, 2.5 }
		local b = stand(s, D, 9, 6, NIGHT)
		local F = D / 2 -- the front

		-- case: front half, narrow strip above the groove, round back half, all around a dark core that shows in the gaps
		b:mesh("bleepo.core", function() return slab(function(d) return outline(W - 0.36, H - 0.36, corners, d) end, { { -1.24, 0 }, { F - 0.24, 0 } }) end, GROOVE, "Smooth", { at = CF(0, H / 2, 0) })
		local low = H - 1.36
		b:mesh("bleepo.front", function() return slab(function(d) return outline(W, low, { 0.08, 0.08, 0.6, 2.5 }, d) end, { { 0.09, 0 }, { F - 0.34, 0 }, { F - 0.1, 0.1 }, { F, 0.34 } }) end, CASE, "Stud", { at = CF(0, low / 2, 0) })
		b:mesh("bleepo.strip", function() return slab(function(d) return outline(W, 1.24, { 0.6, 0.6, 0.08, 0.08 }, d) end, { { 0.09, 0 }, { F - 0.34, 0 }, { F - 0.1, 0.1 }, { F, 0.26 } }) end, CASE, "Stud", { at = CF(0, H - 0.62, 0) })
		b:mesh("bleepo.back", function() return slab(function(d) return outline(W, 17, { 0.1, 0.1, 0.6, 2.5 }, d) end, { { -0.09, 0 }, { -1.3, 0 }, { -1.9, 0.3 }, { -F, 1.0 } }) end, CASE, "Stud", { at = CF(0, 8.5, 0) })
		for _, q in { 1, -1 } do
			b:mesh(q == 1 and "bleepo.railright" or "bleepo.railleft", function() return slab(function(d) return outline(2, H - 17.02, { q == 1 and 0.6 or 0.05, q == 1 and 0.05 or 0.6, 0.05, 0.05 }, d) end, { { -0.09, 0 }, { -1.3, 0 }, { -1.9, 0.2 }, { -F, 0.6 } }) end, CASE, "Stud", { at = CF(q * (W / 2 - 1), (H + 17.02) / 2, 0) })
			b:box(q * 5.5, H - 1.24, F - 0.05, 0.1, 1.2, 0.12, GROOVE, "Smooth")
		end
		b:box(0, 17, -0.72, W - 3.96, H - 17.1, 1.2, CASE, "Stud")
		-- a game in the slot at the back
		b:box(0, 17.1, -1.72, 9.1, H - 17.0, 0.86, c(112, 112, 120), "Stud", { bump = 0.5 })
		b:box(0, 17.4, -2.2, 6.6, 3.1, 0.14, c(232, 176, 40), "Smooth")
		b:mesh("bleepo.sticker", function() return pix(GHOST[1], { X = c(120, 26, 78) }, 0.3, 0.1) end, ALL, "Smooth", { at = CF(0, 18.95, -2.27) * ry(180) })
		b:mesh("bleepo.gamelines", function() local t = {}; for i = 0, 3 do table.insert(t, G.move(G.cube(8.1, 0.12, 0.1), CF(0, 20.75 + i * 0.26, -2.17))) end; return G.join(table.unpack(t)) end, c(76, 76, 84), "Smooth")
		-- battery door with its fine ribs, screws, grips on both sides
		b:mesh("bleepo.door", function() return G.move(plate(outline(9.8, 9.2, 0.3), 0.16, 0.05), ry(180)) end, c(180, 176, 166), "Smooth", { at = CF(0, 6.3, -F + 0.02) })
		b:mesh("bleepo.ribs", function() local t = {}; for i = 0, few(13, 6) do table.insert(t, G.move(G.cube(9.0, 0.16, 0.1), CF(0, 2.3 + i * 8.0 / few(13, 6), -F - 0.17))) end; return G.join(table.unpack(t)) end, SHADE, "Smooth")
		b:box(0, 10.3, -F - 0.12, 1.9, 0.5, 0.2, GROOVE, "Smooth")
		b:box(0, 13.2, -F - 0.03, 6.2, 1.5, 0.1, c(214, 210, 200), "Smooth")
		b:mesh("bleepo.screwholes", function() local t = {}; for _, p in { { 4.9, 15.4 }, { -4.9, 15.4 }, { 5.0, 11.7 }, { -5.0, 11.7 } } do table.insert(t, { G.move(knob(0.46, 0.1, 14), CF(p[1], p[2], -F + 0.03) * ry(180)), GROOVE }); table.insert(t, { G.move(knob(0.26, 0.15, 8), CF(p[1], p[2], -F + 0.03) * ry(180)), SCREW }) end; return tint(t) end, ALL, "Smooth")
		b:mesh("bleepo.grips", function()
			local t = {}
			local n = few(12, 6)
			for i = 0, n do for q = -1, 1, 2 do
				local y = 3.4 + i * 7.2 / n
				table.insert(t, G.tube({ V(q * (W / 2 + 0.01), y, -0.35), V(q * (W / 2 + 0.01), y, -1.35), V(q * (W / 2 - 0.42), y, -2.0) }, 0.1, { n = 4 }))
			end end
			return G.join(table.unpack(t))
		end, GROOVE, "Smooth")
		-- right side: volume wheel and round-cornered socket, left side: contrast wheel. Slider on top
		b:sh("knurl", W / 2 - 1.12, 13.2, -0.35, 2.7, 1.1, 2.7, INK, "Smooth", { turn = rx(90) })
		b:box(W / 2 - 0.06, 16.9, -1.0, 0.2, 1.9, 1.2, INK, "Smooth")
		b:box(W / 2 + 0.02, 17.35, -1.0, 0.12, 1.0, 0.4, SCREW, "Smooth")
		b:sh("knurl", -W / 2 + 1.12, 15.4, -0.35, 2.7, 1.1, 2.7, INK, "Smooth", { turn = rx(90) })
		b:box(-3.9, H - 0.06, 0.95, 2.5, 0.12, 1.2, GROOVE, "Smooth")
		b:mesh("bleepo.slider", function() local t = { G.move(G.cube(1.3, 0.3, 0.9), CF(0, 0.15, 0)) }; for i = -1, 1 do table.insert(t, G.move(G.cube(0.14, 0.12, 0.9), CF(i * 0.36, 0.34, 0))) end; return G.join(table.unpack(t)) end, SHADE, "Smooth", { at = CF(-4.3, H, 0.95) })

		-- window frame with the two colored lines
		local fx, fy = 0, H - 6.36 -- middle of the frame
		b:mesh("bleepo.frame", function() return plate(outline(10.7, 8.86, { 0.45, 0.45, 0.45, 2.0 }, 0, 7), 0.16, 0.05) end, FRAME, "Smooth", { at = CF(fx, fy, F - 0.02) })
		b:mesh("bleepo.lines", function()
			local t = {}
			for _, q in { { -3.72, 2.5 }, { 4.02, 1.9 } } do table.insert(t, { G.move(G.cube(q[2], 0.13, 0.06), CF(q[1], 0.12, 0)), c(150, 24, 84) }); table.insert(t, { G.move(G.cube(q[2], 0.13, 0.06), CF(q[1], -0.12, 0)), BLUE }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(fx, fy + 3.86, F + 0.16) })
		b:text(CF(fx + 0.28, fy + 3.86, F + 0.2), 5.2, 0.6, "BEEP MACHINE", { color = PRINT, stroke = false, pad = 0, font = MONO })
		-- screen: a sunken green window
		local sx, sy = -0.42, fy - 0.34
		b:mesh("bleepo.rim", function() return G.frame(outline(7.3, 6.94, 0.18, 0, 2), outline(6.76, 6.4, 0.06, 0, 2), 0.2) end, c(72, 72, 82), "Smooth", { at = CF(sx, sy, F + 0.2) })
		b:box(sx, sy - 3.2, F + 0.1, 6.76, 6.4, 0.12, PEA, "Gloss")
		b:mesh("bleepo.level", function()
			return pix({
				"X.X.X..........XXX.X.X", "XXX.X..........X.X.XXX", "X.X.X..........XXX...X", "......................", ".....h................", "....hhh.........h.....", "...hhhhh.......hhh....", "......................",
				"......................", "...X..................", "..XXX.................", "...X..................", "......................", "......................", "......................", "......................",
				"......................", "......................", "XXXXXXXXXXXXXXXXXXXXXX", "XhhXhhXhhXhhXhhXhhXhhX", "XXXXXXXXXXXXXXXXXXXXXX",
			}, { X = DARK, h = HALF }, 0.3, 0.05)
		end, ALL, "Smooth", { at = CF(sx, sy, F + 0.16) })
		local walk = b:limb("Walk", CF(sx, sy - 0.8, F + 0.17), "slide x 1.9 9; slide y 0.95 4.5 pulse 0.4")
		for i = 1, 2 do walk:limb("Step" .. i, nil, "frame " .. i .. " 2 0.8"):mesh("bleepo.ghost" .. i, function() return pix(GHOST[i], { X = DARK }, 0.3, 0.08) end, ALL, "Smooth") end
		-- battery light
		b:mesh("bleepo.lampring", function() return knob(0.34, 0.1, 14) end, c(72, 72, 82), "Smooth", { at = CF(-4.72, sy + 1.3, F + 0.1) })
		b:limb("Lamp", nil, "glow 0.35 2.4 up"):mesh("bleepo.lamp", function() return knob(0.2, 0.14, 10) end, c(214, 24, 30), "Neon", { at = CF(-4.72, sy + 1.3, F + 0.12) })

		-- name, control cross, round buttons, two pills, speaker
		b:mesh("bleepo.name" .. label, function() return letters(label, 1.16, { color = BLUE, bold = 1.5, gap = 1.2, depth = 0.1, at = function(x) return CF(x, 0, 0) end }) end, ALL, "Smooth", { at = CF(-2.2, H - 11.86, F) })
		b:mesh("bleepo.padgap", function() return plate(plus(3.56, 1.46), 0.05) end, GROOVE, "Smooth", { at = CF(-4.0, 6.9, F) })
		local cross = b:limb("Pad", CF(-4.0, 6.9, F), "turn y 4 6 shake 0.3")
		cross:mesh("bleepo.pad", function() return pad(3.2, 1.12, 0.62) end, c(38, 40, 46), "Smooth")
		cross:mesh("bleepo.paddent", function() return G.join(plate(G.circle(0.38, few(16, 8)), 0.66), G.move(plate(G.poly(3, 0.3, 90), 0.05), CF(0, 1.12, 0.61)), G.move(plate(G.poly(3, 0.3, -90), 0.05), CF(0, -1.12, 0.61)), G.move(plate(G.poly(3, 0.3, 0), 0.05), CF(1.12, 0, 0.61)), G.move(plate(G.poly(3, 0.3, 180), 0.05), CF(-1.12, 0, 0.61))) end, c(66, 68, 76), "Smooth")
		local spots = buttons == 2 and { { 1.96, 6.1 }, { 4.14, 7.1 } } or { { 0.36, 5.4 }, { 2.36, 6.3 }, { 4.36, 7.2 } }
		for i, p in spots do
			b:mesh("bleepo.buttongap", function() return plate(G.circle(0.96, few(24, 12)), 0.05) end, GROOVE, "Smooth", { at = CF(p[1], p[2], F) })
			b:limb("Button" .. i, CF(p[1], p[2], F), i == #spots and "slide z -0.2 4.5 pulse 0.33" or "slide z -0.2 9 pulse 0.8"):mesh("bleepo.button", function() return knob(0.83, 0.62, 24) end, BERRY, "Gloss")
			if buttons == 2 then b:text(CF(p[1] + 0.36, p[2] - 1.36, F + 0.04) * rz(25), 0.8, 0.74, i == 1 and "B" or "A", { color = BLUE, stroke = false, pad = 0, font = MONO }) end
		end
		local slant = rz(25)
		b:mesh("bleepo.pillgap", function() local t = {}; for _, x in { -2.5, -0.1 } do table.insert(t, G.move(plate(outline(1.9, 0.86, 0.42), 0.08, 0.03), CF(x, 3.7, 0) * slant)) end; return G.join(table.unpack(t)) end, SHADE, "Smooth", { at = CF(0, 0, F) })
		b:mesh("bleepo.pills", function() local t = {}; for _, x in { -2.5, -0.1 } do table.insert(t, G.move(plate(outline(1.5, 0.5, 0.24), 0.26, 0.08), CF(x, 3.7, 0) * slant)) end; return G.join(table.unpack(t)) end, c(108, 106, 114), "Smooth", { at = CF(0, 0, F) })
		b:text(CF(-2.16, 2.86, F + 0.04) * slant, 1.9, 0.52, "SELECT", { color = BLUE, stroke = false, pad = 0, font = MONO })
		b:text(CF(0.24, 2.86, F + 0.04) * slant, 1.9, 0.52, "START", { color = BLUE, stroke = false, pad = 0, font = MONO })
		b:mesh(rough and "bleepo.speakerfake" or "bleepo.speaker", function()
			local t = {}
			local x, long, off = { -1.8, -1.08, -0.36, 0.36, 1.08, 1.8 }, { 2.3, 2.3, 2.3, 2.3, 2.3, 2.3 }, { 0, 0, 0, 0, 0, 0 }
			if rough then x, long, off = { -1.9, -1.3, -0.3, 0.2, 1.24, 1.8 }, { 2.4, 1.5, 2.3, 1.3, 2.5, 1.7 }, { 0, 0.4, 0, -0.45, 0, 0.3 } end
			for i = 1, 6 do table.insert(t, G.move(plate(outline(0.34, long[i], 0.16, 0, 3), 0.05), CF(x[i], off[i], 0))) end
			return G.join(table.unpack(t))
		end, c(58, 56, 56), "Smooth", { at = CF(3.5, 2.5, F) * slant })
	end)

	---------------------------------------------------------------- TAMAGOTCHA: the pet in the egg, 1997
	Items.add("tamagotcha", { name = "Tamagotcha", family = "Handheld games", level = "Common", yaw = -8 }, function(s)
		plain = s.rec ~= nil
		local W, H, D = 13.2, 15.6, 6.4
		local buttons = s:check("count", 3, 2)
		local WHITE = s:check("color", c(236, 230, 214), c(236, 190, 20))
		local label = s:check("label", "TAMAGOTCHA", "TAMAGOCHA")
		local wide = s:check("seams", 0, 1)
		local RED, SEAM, GOLD = c(178, 18, 40), c(96, 6, 20), c(212, 160, 44)
		local LCD, PIXEL, PALE = c(140, 164, 134), c(34, 42, 40), c(112, 136, 110)

		-- the egg, middle at 0, 0, 0: half width at a height, how far out a point lies (1 = the edge), height of the surface there
		local function half(y) local q = clamp(y / (H / 2), -1, 1); return W / 2 * sqrt(max(1 - q * q, 0)) * (1 - 0.1 * q) end
		local function edge(a) -- distance of the edge in direction a (degrees, 0 = right, 90 = up)
			local x, y = cos(rad(a)), sin(rad(a))
			local lo, hi = 0, 9
			for _ = 1, 26 do local r = (lo + hi) / 2; if abs(y * r) < H / 2 and abs(x * r) < half(y * r) then lo = r else hi = r end end
			return lo
		end
		local P = 2.5
		local function height(k) return D / 2 * max(1 - max(k, 0) ^ P, 0) ^ (1 / P) end
		local function skin(x, y) -- point on the front, and a frame on it: x along, y up the egg, z out
			local function z(px, py) local r = sqrt(px * px + py * py); return height(r < 1e-3 and 0 or r / edge(math.deg(math.atan2(py, px)))) end
			local e = 0.05
			local n = V(-(z(x + e, y) - z(x - e, y)) / (2 * e), -(z(x, y + e) - z(x, y - e)) / (2 * e), 1).Unit
			return V(x, y, z(x, y)), n
		end
		local N = few(44, 20)
		local function shell(from, to, rows, grow)
			local list = {}
			for i = 0, rows do
				local q = rad(from + (to - from) * i / rows)
				local z, k = D / 2 * math.sign(sin(q)) * abs(sin(q)) ^ (2 / P), max(cos(q), 0) ^ (2 / P)
				local row = {}
				for j = 1, N do local a = 360 * (j - 1) / N; local r = (edge(a) + (grow or 0)) * max(k, 0.02); row[j] = V(cos(rad(a)) * r, sin(rad(a)) * r, z) end
				list[i + 1] = row
			end
			return G.loft(list)
		end

		-- foot with a dish. The egg rocks a little, like before hatching
		s:mesh("tama.foot", function() return G.lathe({ { 4.5, 0 }, { 4.7, 0.16 }, { 4.7, 0.8 }, { 4.4, 1.05 }, { 3.0, 1.2 }, { 2.7, 1.9 }, { 2.95, 2.3 }, { 2.7, 2.34 }, { 0, 1.7 } }, { n = few(36, 16) }) end, NIGHT, "Stud", { at = CFrame.identity, crease = 50 })
		local b = s:limb("Egg", CF(0, 1.72, 0), "turn z 2.4 5 shake"):turn(CF(0, H / 2 - 0.05, 0) * rx(-5))
		b:mesh("tama.front", function() return shell(2, 90, few(9, 5)) end, RED, "Paint", { crease = 60 })
		b:mesh("tama.back", function() return shell(-90, -2, few(9, 5)) end, RED, "Paint", { crease = 60 })
		b:mesh("tama.seam", function()
			local ring = {}
			for j = 1, N do local a = 360 * (j - 1) / N; ring[j] = V(cos(rad(a)) * (edge(a) - 0.04), sin(rad(a)) * (edge(a) - 0.04), 0) end
			local t = { G.tube(ring, 0.15, { n = few(5, 4), closed = true }) }
			if not plain then for q = -1, 1, 2 do
				local line = {}
				for i = 0, 5 do local p, n = skin(q * (4.2 + 2.2 * i / 5), -0.35); line[i + 1] = p + n * 0.01 end
				table.insert(t, G.tube(line, 0.08, { n = 4 }))
			end end
			return G.join(table.unpack(t))
		end, SEAM, "Smooth")

		-- golden frame with eight tips, like a cracked shell, and the screen in it
		local my = 0.35
		b:mesh(wide == 1 and "tama.framefake" or "tama.frame", function()
			local out, inn = {}, {}
			for _, q in { { 4.9, 0, 3.43, 0 }, { 3.72, 1.75, 3.43, 1.6 }, { 3.86, 3.66, 3.43, 3.2 }, { 1.9, 3.4, 1.7, 3.2 }, { 0, 4.35, 0, 3.2 }, { -1.9, 3.4, -1.7, 3.2 }, { -3.86, 3.66, -3.43, 3.2 }, { -3.72, 1.75, -3.43, 1.6 },
				{ -4.9, 0, -3.43, 0 }, { -3.72, -1.75, -3.43, -1.6 }, { -4.1, -4.05, -3.43, -3.2 }, { -1.9, -3.5, -1.7, -3.2 }, { 0, -4.6, 0, -3.2 }, { 1.9, -3.5, 1.7, -3.2 }, { 4.1, -4.05, 3.43, -3.2 }, { 3.72, -1.75, 3.43, -1.6 } } do
				local x = q[1]
				if wide == 1 and x > 2 then x += 0.95 end
				table.insert(out, { x, q[2] }); table.insert(inn, { q[3], q[4] })
			end
			return G.frame(out, inn, 1.5, { bevel = 0.12 })
		end, GOLD, "Gloss", { at = CF(0, my, D / 2 - 0.42) })
		b:mesh("tama.rim", function() return G.frame(outline(6.94, 6.48, 0.3, 0, 2), outline(6.5, 6.04, 0.2, 0, 2), 0.3) end, c(84, 74, 40), "Smooth", { at = CF(0, my, D / 2 + 0.02) })
		b:part(CF(0, my, D / 2 - 0.12), 6.8, 6.34, 0.3, LCD, "Gloss")
		b:mesh("tama.icons", function()
			local rows = {}
			local tops = { { "X.X.X", "X.X.X", ".XXX.", "..X..", "..X.." }, { "..X..", ".XXX.", "XXXXX", ".XXX.", "..X.." }, { "XX.XX", "XXXXX", "XXXXX", ".XXX.", "..X.." }, { "..X..", "..X..", "XXXXX", "..X..", "..X.." } }
			local lows = { { ".XXX.", "X.X.X", "X.XXX", "X...X", ".XXX." }, { "XXXXX", "X...X", "X.X.X", "X...X", "XXXXX" }, { "...XX", "..XX.", "XXXXX", ".XX..", "XX..." }, { ".XXX.", "XX.XX", "X...X", "XX.XX", ".XXX." } }
			for y = 1, 5 do rows[y] = tops[1][y] .. ".." .. tops[2][y] .. ".." .. tops[3][y] .. ".." .. tops[4][y] end
			for y = 6, 20 do rows[y] = string.rep(".", 26) end
			for y = 1, 5 do rows[20 + y] = lows[1][y] .. ".." .. lows[2][y] .. ".." .. lows[3][y] .. ".." .. lows[4][y] end
			return pix(rows, { X = PALE }, 0.225, 0.05)
		end, ALL, "Smooth", { at = CF(0, my, D / 2 + 0.03) })
		local pet = b:limb("Pet", CF(0, my - 0.1, D / 2 + 0.03), "slide x 1.15 5; slide y 0.3 1.25 up")

		pet:mesh("tama.pet", function()
			return pix({ "...XXXXX...", ".XX.....XX.", ".X.......X.", "X.........X", "X.........X", "X.........X", "X..X.XXX..X", "X...XXX...X", ".X.......X.", ".XX.....XX.", "..XXXXXXX..", "..X.....X.." }, { X = PIXEL }, 0.27, 0.08)
		end, ALL, "Smooth")
		pet:mesh("tama.eyes", function() return pix({ "X...X", "X...X" }, { X = PIXEL }, 0.27, 0.08) end, ALL, "Smooth", { at = CF(0, 0.54, 0) })
		pet:limb("Blink", nil, "frame 9 9 3.6"):mesh("tama.blink", function() return pix({ "ooooooo", "oXoooXo", "ooooooo" }, { X = PIXEL, o = LCD }, 0.27, 0.05) end, ALL, "Smooth", { at = CF(0, 0.54, 0.06) })

		-- the name in raised gold letters around the top, three buttons in a soft smile
		b:mesh("tama.name" .. label, function()
			return letters(label, 1.24, { color = c(226, 176, 60), bold = 1.35, gap = 0.6, depth = 0.12, at = function(x, i, n)
				local a = 90 - x / 6.35 * 57.3
				local k = edge(a) * 0.865
				local p, out = skin(cos(rad(a)) * k, sin(rad(a)) * k)
				local right = V(sin(rad(a)), -cos(rad(a)), 0)
				right = (right - out * right:Dot(out)).Unit
				return CFrame.fromMatrix(p - out * 0.02, right, out:Cross(right), out)
			end })
		end, ALL, "Gloss")
		for i = 1, buttons do
			local x = (i - (buttons + 1) / 2) * (buttons == 3 and 2.2 or 2.6)
			local y = -5.95 + 0.13 * x * x
			local p, n = skin(x, y)
			local at = CFrame.lookAt(p, p - (n + V(0, 0, 1)).Unit)
			b:mesh("tama.buttonrim", function() return G.move(G.lathe({ { 0.66, 0 }, { 0.98, 0 }, { 0.94, 0.14 }, { 0.72, 0.16 } }, { n = few(20, 10), closed = true }), rx(90)) end, SEAM, "Smooth", { at = at * CF(0, 0, -0.04) })
			b:limb("Button" .. i, at, "slide z -0.16 6 pulse " .. (0.2 + i * 0.27)):mesh("tama.button", function() return G.move(knob(0.68, 0.74, 20), CF(0, 0, -0.24)) end, WHITE, "Gloss")
		end
		b:mesh("tama.stars", function()
			local t = {}
			for _, q in { { -4.35, -4.35, 0.62, 10 }, { 4.35, -4.35, 0.62, -10 }, { -5.55, 2.6, 0.5, 20 }, { 5.55, 2.6, 0.5, -20 }, { -5.75, -2.2, 0.42, 0 }, { 5.75, -2.2, 0.42, 30 } } do
				local p, n = skin(q[1], q[2])
				table.insert(t, G.move(plate(G.star(5, q[3], q[3] * 0.46, 90 + q[4]), 0.1), CFrame.lookAt(p - n * 0.03, p - n)))
			end
			return G.join(table.unpack(t))
		end, GOLD, "Gloss")

		-- back: battery lid with one screw
		b:mesh("tama.lid", function() return G.move(G.lathe({ { 2.7, 0 }, { 2.7, 0.5 }, { 2.5, 0.66 }, { 0, 0.7 } }, { n = few(32, 14) }), rx(-90)) end, c(150, 12, 32), "Paint", { at = CF(0, 0, -D / 2 + 0.36), crease = 50 })
		b:mesh("tama.lidgap", function() return G.move(G.lathe({ { 2.66, 0 }, { 2.92, 0 }, { 2.92, 0.12 }, { 2.66, 0.12 } }, { n = few(32, 14), closed = true }), rx(-90)) end, SEAM, "Smooth", { at = CF(0, 0, -D / 2 + 0.08) })
		b:mesh("tama.screw", function() return tint({ { G.move(knob(0.5, 0.12, 16), CF(0, 1.7, 0) * ry(180)), SCREW }, { G.move(G.cube(0.7, 0.13, 0.06), CF(0, 1.7, -0.14)), INK }, { G.move(G.cube(0.13, 0.7, 0.06), CF(0, 1.7, -0.14)), INK } }) end, ALL, "Smooth", { at = CF(0, 0, -D / 2 - 0.33) })
		b:mesh("tama.arrow", function() return G.join(G.move(band(G.arc(0, 0, 1.1, 200, 330, few(10, 4)), 0.22, 0.06), ry(180)), G.move(plate(G.poly(3, 0.36, 60), 0.06), CF(-0.95, -0.5, 0) * ry(180))) end, SEAM, "Smooth", { at = CF(0, 0, -D / 2 - 0.33) })

		-- eye, ring and ball chain
		b:mesh("tama.eye", function() return G.move(G.lathe({ { 0.36, -0.26 }, { 0.8, -0.3 }, { 0.92, 0 }, { 0.8, 0.3 }, { 0.36, 0.26 } }, { n = few(18, 10), closed = true }), rx(90)) end, RED, "Gloss", { at = CF(0, H / 2 + 0.5, 0) })
		local ring = CF(0, H / 2 + 0.95, 0)
		local chain = b:limb("Chain", ring, "turn z 2.6 5 up")
		chain:mesh("tama.ring", function() return G.move(G.tube(G.circle(0.72, few(18, 10)) and (function() local t = {}; for i, p in G.circle(0.72, few(18, 10)) do t[i] = V(0, p[2], p[1]) end; return t end)(), 0.15, { n = 5, closed = true }), CF(0, 0.12, 0) * ry(24)) end, c(144, 148, 158), "Chrome")
		chain:mesh("tama.chain", function()
			-- two strands over the right shoulder, down the side, joined at the bottom
			local pts = {}
			local function strand(z, off)
				local t = {}
				for a = 82, 2, -4 do local r = edge(a) + off; table.insert(t, V(cos(rad(a)) * r, sin(rad(a)) * r - H / 2 - 0.95, z * min(1, (92 - a) / 40))) end
				for y = 1, 5 do table.insert(t, V(edge(0) + off + 0.02 * y, -y * 0.95 - H / 2 - 0.95, z)) end
				return t
			end
			local one, two = strand(0.85, 0.5), strand(-0.85, 0.62)
			table.insert(pts, V(0, 0.75, 0))
			for _, p in one do table.insert(pts, p) end
			local e, g = one[#one], two[#two]
			for i = 1, 5 do local a = rad(180 * i / 6); table.insert(pts, V((e.X + g.X) / 2, e.Y - sin(a) * 1.0, e.Z + (g.Z - e.Z) * (1 - cos(a)) / 2)) end
			for i = #two, 1, -1 do table.insert(pts, two[i]) end
			table.insert(pts, V(0, 0.75, 0))
			local L = { 0 }
			for i = 2, #pts do L[i] = L[i - 1] + (pts[i] - pts[i - 1]).Magnitude end
			local function along(d) local i = 1; while i < #L - 1 and L[i + 1] < d do i += 1 end; return pts[i]:Lerp(pts[i + 1], clamp((d - L[i]) / max(L[i + 1] - L[i], 1e-6), 0, 1)) end
			local n = floor(L[#L] / (plain and 1.7 or 0.92))
			local ball = G.super(2, 2, { n = plain and 7 or 7 })
			local t = {}
			local size = plain and 0.95 or 0.68
			for i = 1, n - 1 do table.insert(t, G.move(G.scale(ball, size, size, size), CF(along(L[#L] * i / n)))) end
			local thread = {}
			for i = 0, few(44, 16) do thread[i + 1] = along(L[#L] * i / few(44, 16)) end
			table.insert(t, G.tube(thread, 0.12, { n = 4 }))
			-- the clasp
			local p, q = along(L[#L] * 0.66), along(L[#L] * 0.66 + 1.9)
			table.insert(t, G.tube({ p, p:Lerp(q, 0.15), p:Lerp(q, 0.85), q }, { 0.26, 0.46, 0.46, 0.26 }, { n = few(8, 5) }))
			return G.join(table.unpack(t))
		end, c(138, 142, 152), "Chrome", { crease = 80 })
	end)

	---------------------------------------------------------------- BLEEPO GRAPE: the see-through purple one with colors, 1998
	Items.add("bleepogrape", { name = "Bleepo Grape", family = "Handheld games", level = "Rare", yaw = 12 }, function(s)
		plain = s.rec ~= nil
		local W, H, D = 12.9, 22, 4.6
		local chips = s:check("count", 4, 3)
		local BOARD = s:check("color", c(18, 128, 58), c(26, 84, 196))
		local label = s:check("label", "BLEEPO GRAPE", "BLEEPO GARPE")
		local flat = s:check("seams", false, true)
		local SHELL, EDGE, POST = c(158, 116, 200), c(94, 64, 130), c(122, 86, 162)
		local BASE, BLACK, KEY, COPPER = c(182, 188, 194), c(38, 39, 44), c(30, 31, 38), c(214, 116, 58)
		local b = stand(s, D, 9, 6, NIGHT)
		local F = D / 2
		-- outline with a soft arc at the bottom, moved inwards by d. bottom middle = 0, 0
		local function case(d)
			local w, t = W / 2 - d, {}
			local function low(x) return d + 1.0 * (x / (W / 2)) ^ 2 end
			local r = max(0.7 - d, 0.05)
			for _, q in { 1, -1 } do for _, p in G.arc(q * (w - r), H - d - r, r, q == 1 and 0 or 90, q == 1 and 90 or 180, few(4, 2)) do table.insert(t, p) end end
			local n = few(4, 2)
			local function bend(q, i) -- soft corner between side and arc
				local A, K, B = { q * w, low(w) + 1.3 }, { q * w, low(w) }, { q * (w - 1.3), low(w - 1.3) }
				local k = i / n
				return { A[1] * (1 - k) ^ 2 + 2 * K[1] * k * (1 - k) + B[1] * k * k, A[2] * (1 - k) ^ 2 + 2 * K[2] * k * (1 - k) + B[2] * k * k }
			end
			for i = 0, n do table.insert(t, bend(-1, i)) end
			local m = few(7, 3)
			for i = 1, m - 1 do local x = (w - 1.3) * (2 * i / m - 1); table.insert(t, { x, low(x) }) end
			for i = n, 0, -1 do table.insert(t, bend(1, i)) end
			return t
		end
		-- inside: light base plate, dark purple rim that shows through the edge of the shell
		b:mesh("grape.base", function() return slab(case, { { -1.0, 0.7 }, { 1.2, 0.7 } }) end, BASE, "Smooth")
		b:mesh("grape.edge", function() return G.frame(case(0.1), case(0.62), 3.5) end, EDGE, "Smooth", { at = CF(0, 0, 0.05) })
		b:mesh("grape.shell", function() return slab(case, { { -F, 0.9 }, { -F + 0.35, 0.34 }, { -F + 1.0, 0 }, { F - 0.6, 0 }, { F - 0.18, 0.12 }, { F, 0.42 } }) end, SHELL, "Paint", { t = 0.62 })
		b:mesh("grape.seam", function() return G.frame(case(-0.03), case(0.3), 0.12) end, EDGE, "Smooth", { at = CF(0, 0, -0.35) })
		-- green board with its chips and copper lines, behind the shell on the left
		local bx, by = -3.55, 3.35
		b:box(bx, by - 2.05, 1.2, 4.5, 4.1, 0.5, BOARD, "Smooth")
		local spots = { { -1.12, 1.0 }, { 1.12, 1.0 }, { 1.12, -1.0 }, { -1.12, -1.0 } }
		b:mesh(flat and "grape.linesfake" or "grape.lines", function()
			local t = {}
			local function run(...) table.insert(t, band({ ... }, 0.15, flat and 0.02 or 0.12)) end
			run({ -0.5, 1.0 }, { 0.5, 1.0 }); run({ 1.12, 0.45 }, { 1.12, -0.45 }); run({ 0.5, -1.0 }, { -0.5, -1.0 }); run({ -1.12, -0.45 }, { -1.12, 0.45 })
			run({ -0.5, 1.25 }, { 0.1, 1.25 }, { 0.1, 1.9 }); run({ 0.5, 0.7 }, { 0, 0.3 }, { 0, -0.7 }, { -0.5, -0.7 }); run({ 1.7, 0.8 }, { 2.05, 0.4 }, { 2.05, -1.8 }); run({ -1.7, 0.8 }, { -2.05, 0.4 }, { -2.05, -1.8 }); run({ 0.5, -1.3 }, { 0.1, -1.6 }, { -0.9, -1.6 }, { -0.9, -1.9 }); run({ 1.2, 1.4 }, { 1.2, 1.9 })
			return G.join(table.unpack(t))
		end, flat and c(120, 150, 110) or COPPER, "Smooth", { at = CF(bx, by, 1.45) })
		b:mesh("grape.chips" .. chips, function()
			local t = {}
			for i = 1, chips do
				local p = spots[i]
				table.insert(t, { G.move(plate(outline(1.16, 1.0, 0.06, 0, 2), 0.42, 0.06), CF(p[1], p[2], 0)), c(16, 16, 20) })
				for q = -1, 1, 2 do for k = -1, 1 do table.insert(t, { tile(p[1] + k * 0.36 - 0.09, p[2] + q * 0.6 - 0.12, p[1] + k * 0.36 + 0.09, p[2] + q * 0.6 + 0.12, 0.16), c(230, 226, 214) }) end end
			end
			return tint(t)
		end, ALL, "Smooth", { at = CF(bx, by, 1.45) })
		for i, p in { { 0, 1.0 }, { 1.12, 0 }, { 0, -1.0 }, { -1.12, 0 } } do -- a light runs from chip to chip
			b:limb("Light" .. i, nil, "glow 0.12 4 pulse " .. (1 - (i - 1) / 4) % 1):mesh("grape.light", function() return knob(0.19, 0.2, 8) end, c(255, 206, 84), "Neon", { at = CF(bx + p[1], by + p[2], 1.52) })
		end
		-- speaker behind the shell and its holes
		local px, py = 3.62, 3.2
		b:mesh("grape.speaker", function()
			return tint({ { G.move(G.lathe({ { 2.05, 0 }, { 2.05, 0.5 }, { 1.86, 0.62 }, { 1.7, 0.4 }, { 1.0, 0.2 }, { 0, 0.16 } }, { n = few(28, 12) }), rx(90)), c(44, 38, 56) }, { G.move(knob(0.92, 0.5, 18), CF(0, 0, 0.1)), c(236, 196, 60) } }, 50)
		end, ALL, "Smooth", { at = CF(px, py, 1.2) })
		b:mesh("grape.holes", function()
			local t = {}
			for r = 0, few(2, 1) do for i = 1, max(r * few(7, 6), 1) do local a = 2 * pi * i / max(r * few(7, 6), 1) + r * 0.3; table.insert(t, G.move(plate(G.circle(0.15, 10), 0.04), CF(cos(a) * r * 0.76, sin(a) * r * 0.76, 0))) end end
			return G.join(table.unpack(t))
		end, c(34, 26, 48), "Smooth", { at = CF(px, py, F) })
		-- screw posts, ribs, copper ribbon and white plug at the top
		b:mesh("grape.posts", function()
			local t = {}
			for _, p in { { -5.2, 9.9 }, { -0.75, 5.95 }, { -5.45, 5.55 }, { 0.75, 9.0 }, { 5.35, 5.55 }, { 1.05, 5.2 }, { 5.4, 10.2 }, { 3.75, 9.4 } } do table.insert(t, { G.move(knob(0.44, 0.75, 14), CF(p[1], p[2], 0)), POST }); table.insert(t, { G.move(knob(0.2, 0.8, 8), CF(p[1], p[2], 0)), EDGE }) end
			for _, x in { -0.75, 0.95 } do table.insert(t, { G.move(G.cube(0.14, 1.5, 0.6), CF(x, 1.35, 0.3)), POST }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 1.2) })
		b:box(1.2, 20.4, 0, 4.6, 1.02, 3.2, COPPER, "Smooth")
		b:box(-3.6, 20.5, 0.4, 2.2, 0.86, 2.2, c(58, 62, 74), "Smooth")

		-- window: black glass with an arc below
		local function window(d)
			local w, t = 5.62 - d, {}
			local function low(x) return 11.05 + d + 1.0 * (x / 5.62) ^ 2 end
			local r = 0.5 - min(d, 0.4)
			for _, q in { 1, -1 } do for _, p in G.arc(q * (w - r), 21.15 - d - r, r, q == 1 and 0 or 90, q == 1 and 90 or 180, few(4, 2)) do table.insert(t, p) end end
			local n = few(3, 2)
			local function bend(q, i) local k = i / n; local a, y0, y1 = q * w, low(w) + 0.8, low(w - 0.8); return { a * (1 - k) ^ 2 + 2 * a * k * (1 - k) + q * (w - 0.8) * k * k, y0 * (1 - k) ^ 2 + 2 * low(w) * k * (1 - k) + y1 * k * k } end
			for i = 0, n do table.insert(t, bend(-1, i)) end
			for i = 1, few(6, 3) do local x = (w - 0.8) * (2 * i / (few(6, 3) + 1) - 1); table.insert(t, { x, low(x) }) end
			for i = n, 0, -1 do table.insert(t, bend(1, i)) end
			return t
		end
		b:mesh("grape.windowrim", function() return slab(window, { { F - 0.1, -0.16 }, { F + 0.06, -0.16 } }) end, EDGE, "Smooth")
		b:mesh("grape.window", function() return slab(window, { { F - 0.1, 0 }, { F + 0.14, 0 }, { F + 0.2, 0.06 } }) end, BLACK, "Gloss")
		local sx, sy = 0.1, 16.75
		b:mesh("grape.rim", function() return G.frame(outline(7.7, 6.94, 0.12, 0, 2), outline(7.24, 6.48, 0.04, 0, 2), 0.12) end, c(74, 76, 82), "Smooth", { at = CF(sx, sy, F + 0.24) })
		b:mesh("grape.picture", function()
			local rows = {}
			for y = 1, 22 do
				local t = {}
				for x = 1, 24 do
					local far, near = 14 - 2.6 * sin(x * 0.42 + 0.6), 17 - 1.8 * sin(x * 0.3 + 3.4)
					local ch = "s"
					if (x - 20) ^ 2 + (y - 5) ^ 2 < 7.5 then ch = "y" end
					if (y == 4 and x >= 4 and x <= 9) or (y == 3 and x >= 5 and x <= 7) or (y == 8 and x >= 11 and x <= 15) or (y == 7 and x >= 12 and x <= 14) then ch = "w" end
					if y >= far then ch = "d" end
					if y >= near then ch = "g" end
					if y >= 20 then ch = (x + (y == 21 and 2 or 0)) % 4 == 0 and "o" or "b" end
					t[x] = ch
				end
				rows[y] = table.concat(t)
			end
			return pix(rows, { s = c(118, 178, 214), y = c(240, 200, 70), w = c(226, 234, 238), d = c(60, 134, 120), g = c(104, 172, 62), b = c(176, 104, 54), o = c(130, 70, 36) }, 0.3, 0.06)
		end, ALL, "Smooth", { at = CF(sx, sy, F + 0.19) })
		local walk = b:limb("Walk", CF(sx, sy - 1.5, F + 0.26), "slide x 2.1 10; slide y 0.9 5 pulse 0.45")
		for i, tone in { c(134, 62, 190), c(214, 48, 120), c(238, 130, 30) } do
			walk:limb("Look" .. i, nil, "frame " .. i .. " 3 6"):mesh("grape.ghost" .. i, function() return pix({ "..XXXX..", ".XXXXXX.", "XwwXwwXX", "XwKXwKXX", "XXXXXXXX", "XXXKKXXX", "XXXXXXXX", ".XX..XX.", ".X....X." }, { X = tone, w = c(240, 240, 240), K = c(24, 20, 30) }, 0.3, 0.06) end, ALL, "Smooth")
		end
		-- light with three little arcs, name in rainbow letters
		b:limb("Lamp", nil, "glow 0.3 2.6 up"):mesh("grape.lamp", function() return knob(0.2, 0.1, 10) end, c(226, 22, 30), "Neon", { at = CF(-5.1, 18.3, F + 0.18) })
		b:mesh("grape.arcs", function() local t = {}; for i = 1, 3 do table.insert(t, band(G.arc(-0.55, 0, 0.55 + i * 0.24, -20, 20, 3), 0.08, 0.03)) end; return G.join(table.unpack(t)) end, c(176, 192, 204), "Smooth", { at = CF(-4.85, 18.3, F + 0.19) })
		b:mesh("grape.name" .. (label == "BLEEPO GRAPE" and "" or "fake"), function()
			local L = c(176, 200, 210)
			return letters(label, 0.98, { bold = 1.35, gap = 0.75, depth = 0.08, colors = { L, L, L, L, L, L, L, c(214, 50, 124), c(142, 74, 196), c(172, 204, 44), c(240, 204, 44), c(66, 160, 224) }, at = function(x) return CF(x, (x / 5.62) ^ 2 * 0.8, 0) * rz(x * 1.4) end })
		end, ALL, "Smooth", { at = CF(0, 12.1, F + 0.18) })

		-- raised oval with our ghost, control cross in its round dish, black buttons and two ovals
		b:mesh("grape.oval", function() return G.frame(outline(2.9, 1.0, 0.5, 0, 6), outline(2.66, 0.76, 0.38, 0, 6), 0.1) end, POST, "Smooth", { at = CF(0.2, 10.15, F + 0.02) })
		b:mesh("grape.ovalghost", function() local t = {}; for i = -1, 1 do table.insert(t, G.move(pix({ ".XX.", "XXXX", "X..X", "XXXX", "X..X" }, { X = POST }, 0.115, 0.05), CF(i * 0.75, 0, 0))) end; return G.join(table.unpack(t)) end, POST, "Smooth", { at = CF(0.2, 10.15, F) })
		b:mesh("grape.dish", function() return G.move(G.lathe({ { 2.34, 0 }, { 2.34, 0.2 }, { 2.18, 0.26 }, { 2.02, 0.12 }, { 0, 0.1 } }, { n = few(32, 14) }), rx(90)) end, c(80, 58, 112), "Gloss", { at = CF(-3.2, 7.75, F - 0.05) })
		local cross = b:limb("Pad", CF(-3.2, 7.75, F), "turn x 4 7 shake 0.2")
		cross:mesh("grape.pad", function() return pad(3.24, 1.12, 0.66) end, KEY, "Gloss")
		cross:mesh("grape.paddent", function() local t = { plate(G.circle(0.36, few(16, 8)), 0.7) }; for i = 0, 3 do table.insert(t, G.move(plate(G.poly(3, 0.27, 90), 0.05), rz(90 * i) * CF(0, 1.14, 0.65))) end; return G.join(table.unpack(t)) end, c(62, 64, 76), "Smooth")
		for i, p in { { 2.55, 7.0 }, { 4.9, 7.95 } } do
			b:mesh("grape.buttonrim", function() return G.move(G.lathe({ { 0.8, 0 }, { 1.14, 0 }, { 1.08, 0.16 }, { 0.86, 0.2 } }, { n = few(24, 12), closed = true }), rx(90)) end, c(80, 58, 112), "Gloss", { at = CF(p[1], p[2], F - 0.03) })
			local key = b:limb("Button" .. i, CF(p[1], p[2], F), "slide z -0.2 5 pulse " .. (i == 1 and 0.75 or 0.3))
			key:mesh("grape.button", function() return knob(0.8, 0.62, 22) end, KEY, "Gloss")
			key:mesh("grape.letter" .. i, function() return letters(i == 1 and "B" or "A", 0.7, { bold = 0.9, color = c(120, 124, 138), depth = 0.05 }) end, ALL, "Smooth", { at = CF(0, 0, 0.6) })
		end
		b:mesh("grape.pocket", function() local t = {}; for _, x in { -0.42, 1.5 } do table.insert(t, G.frame(outline(1.78, 1.0, 0.5, 0, 5), outline(1.4, 0.62, 0.31, 0, 5), 0.24)); t[#t] = G.move(t[#t], CF(x, 0, 0)) end; return G.join(table.unpack(t)) end, c(80, 58, 112), "Gloss", { at = CF(0, 3.95, F + 0.04) })
		b:mesh("grape.ovals", function() local t = {}; for _, x in { -0.42, 1.5 } do table.insert(t, G.move(plate(outline(1.34, 0.56, 0.27, 0, 5), 0.34, 0.1), CF(x, 0, 0))) end; return G.join(table.unpack(t)) end, KEY, "Gloss", { at = CF(0, 3.95, F - 0.02) })

		-- back, seen through the shell: board and ribbon, metal shield, two batteries in their room. Gold screws outside
		b:box(0, 18.9, -1.5, 10.6, 1.9, 0.5, BOARD, "Smooth")
		b:box(0.6, 19.0, -1.85, 5.0, 1.8, 0.4, COPPER, "Smooth")
		b:box(0.6, 18.5, -1.9, 5.8, 0.62, 0.36, c(226, 228, 226), "Smooth")
		b:box(0, 12.6, -1.45, 10.0, 5.6, 0.6, c(168, 174, 182), "Chrome")
		b:box(0, 10.4, -1.45, 10.0, 2.1, 0.7, c(64, 74, 84), "Smooth")
		for i, y in { 7.5, 5.1 } do
			b:cylX(0.3 * (i == 1 and -1 or 1), y, -1.25, 1.7, 6.9, c(28, 28, 34), "Smooth")
			b:cylX((i == 1 and -1 or 1) * 2.7, y, -1.25, 1.76, 2.1, c(222, 158, 40), "Smooth")
			b:cylX((i == 1 and -1 or 1) * 3.95, y, -1.25, 0.6, 0.6, SCREW, "Chrome")
		end
		b:mesh("grape.door", function() return G.frame(outline(9.4, 6.7, { 0.6, 0.6, 1.5, 1.5 }, 0, 6), outline(8.7, 6.0, { 0.3, 0.3, 1.2, 1.2 }, 0, 6), 0.3) end, POST, "Smooth", { at = CF(0, 6.2, -F - 0.06) })
		b:box(0, 2.35, -F - 0.12, 2.0, 0.8, 0.3, POST, "Smooth")
		b:mesh("grape.screws", function() local t = {}; for _, p in { { 5.0, 19.7 }, { -5.0, 19.7 }, { 5.2, 10.9 }, { -5.2, 10.9 } } do table.insert(t, { G.move(knob(0.52, 0.14, 14), CF(p[1], p[2], 0) * ry(180)), EDGE }); table.insert(t, { G.move(knob(0.3, 0.22, 10), CF(p[1], p[2], 0) * ry(180)), c(222, 158, 52) }) end; return tint(t) end, ALL, "Gloss", { at = CF(0, 0, -F + 0.02) })
		b:mesh("grape.backrails", function() local t = {}; for _, q in { 1, -1 } do table.insert(t, G.move(G.cube(0.3, 5.4, 0.24), CF(q * 4.75, 14.9, 0))); for k = 0, 2 do table.insert(t, G.move(G.cube(0.7, 0.16, 0.2), CF(q * 5.1, 12.9 + k * 1.5, 0))) end end; return G.join(table.unpack(t)) end, POST, "Smooth", { at = CF(0, 0, -F - 0.02) })
		-- sides: volume wheel, socket, switch
		b:sh("knurl", W / 2 - 1.08, 12.0, -0.5, 2.6, 1.0, 2.6, INK, "Smooth", { turn = rx(90) })
		b:box(-W / 2 + 0.02, 13.6, -0.4, 0.2, 1.9, 1.1, INK, "Smooth")
		b:box(W / 2 + 0.02, 16.6, -0.5, 0.3, 1.5, 0.9, KEY, "Smooth")
	end)

	---------------------------------------------------------------- GAME & CLOCK: opens like a powder box, two screens, 1982
	Items.add("gameandclock", { name = "Game & Clock", family = "Handheld games", level = "Epic", yaw = -16 }, function(s)
		plain = s.rec ~= nil
		local W, L, T = 20, 12.6, 2.1 -- width, length of one half, thickness of one half
		local hinges = s:check("count", 2, 1)
		local CASE = s:check("color", c(216, 88, 30), c(232, 172, 20))
		local label = s:check("label", "GAME & CLOCK", "GAME & CLOK")
		local off = s:check("seams", 0, 1.25)
		local real = CASE == c(216, 88, 30)
		local tag = real and "" or "yellow" -- shapes that carry the case color inside
		local SHADE, LINE = real and c(176, 72, 32) or c(186, 132, 10), real and c(240, 126, 62) or c(246, 200, 80)
		local PLATE, SILVER, KEY = c(150, 124, 106), c(170, 168, 164), c(34, 35, 42)
		local LCD, PALE, INKY, RUST, ROSE = c(152, 158, 142), c(136, 142, 128), c(40, 42, 58), c(158, 56, 44), c(176, 116, 100)
		local down = 60 -- how far the lower half is tilted out of the upright
		local hinge = CF(0, 8.55, -4.6)
		local a = s:turn(hinge * rx(-down)) -- lower half: x right, y up to the hinge (y = 0), the front looks towards +Z. It goes down to y = -L
		-- wedge that carries it
		s:mesh("clock.stand", function()
			local under = hinge * rx(-down)
			local f, k = under * V(0, -L + 1.2, -T + 0.12), under * V(0, 0.2, -T + 0.12)
			return G.move(G.extrude({ { f.Z, 0 }, { f.Z, f.Y }, { k.Z, k.Y }, { k.Z - 0.9, 0 } }, 14, { bevel = 0.14 }), ry(-90))
		end, NIGHT, "Stud", { crease = 30 })

		-- one half of the case, bottom edge at y0, top edge at y0 + L
		local function half(q, y0, name)
			q:mesh("clock.half", function() return slab(function(d) return outline(W, L, 0.55, d, 4) end, { { -T, 0.45 }, { -T + 0.42, 0 }, { -0.12, 0 }, { 0, 0.12 } }) end, CASE, "Stud", { at = CF(0, y0 + L / 2, 0) })
			q:mesh("clock.lines", function() -- the raised lines along the edge and between the three fields
				local t = { G.frame(outline(W - 0.5, L - 0.5, 0.4, 0, 3), outline(W - 0.76, L - 0.76, 0.3, 0, 3), 0.16) }
				for _, x in { -5.55, 5.55 } do table.insert(t, G.move(G.cube(0.14, L - 0.7, 0.16), CF(x, 0, 0))) end
				return G.join(table.unpack(t))
			end, LINE, "Smooth", { at = CF(0, y0 + L / 2, 0.03) })
		end
		local function screen(q, x, y) -- raised frame, black edge, gray glass. Gives back the place of the picture
			q:mesh("clock.screenframe", function() return G.frame(outline(10.3, 7.1, 0.5, 0, 4), outline(9.5, 6.3, 0.2, 0, 4), 0.42, { bevel = 0.1 }) end, CASE, "Smooth", { at = CF(x, y, 0.16) })
			q:mesh("clock.screenedge", function() return G.frame(outline(9.56, 6.36, 0.2, 0, 3), outline(9.12, 5.92, 0.1, 0, 3), 0.24) end, KEY, "Smooth", { at = CF(x, y, 0.12) })
			q:part(CF(x, y, 0.02), 9.2, 6.0, 0.2, LCD, "Gloss")
			return CF(x, y, 0.13)
		end
		local function pill(q, y, w, h) -- black name plate with a silver edge
			q:mesh("clock.pill" .. w, function() return tint({ { G.move(plate(outline(w, h, h / 2 - 0.02, 0, 6), 0.1, 0.04), CF(0, 0, 0)), SILVER }, { G.move(plate(outline(w - 0.26, h - 0.26, h / 2 - 0.15, 0, 6), 0.16, 0.03), CF(0, 0, 0)), KEY } }) end, ALL, "Gloss", { at = CF(0, y, 0) })
		end
		local FACE = c(228, 226, 220)
		-- small people of the game: our ghost, with and without a star over its head
		local CARRY = { "....X....", "...XXX...", "....X....", "...X.X...", ".X.XXX.X.", ".XXXXXXX.", "..X.X.X..", "..XXXXX..", "..XXXXX..", "..XXXXX..", "..X...X.." }

		---- lower half
		half(a, -L)
		local low = screen(a, 0, -5.65)
		pill(a, -10.72, 5.9, 1.16)
		a:text(CF(0, -10.72, 0.2), 5.1, 0.72, label, { color = FACE, stroke = false, pad = 0, font = MONO })
		a:mesh("clock.plates", function() return G.join(G.move(plate(outline(3.95, 6.3, 0.14, 0, 2), 0.1, 0.03), CF(-7.72, -8.95, 0)), G.move(plate(outline(3.95, 6.3, 0.14, 0, 2), 0.1, 0.03), CF(7.72, -8.95, 0))) end, PLATE, "Gloss")
		a:mesh("clock.platelines", function() local t = {}; for _, x in { -7.72, 7.72 } do table.insert(t, G.move(G.frame(outline(3.55, 5.9, 0.1, 0, 2), outline(3.41, 5.76, 0.08, 0, 2), 0.04), CF(x, -8.95, 0.11))) end; return G.join(table.unpack(t)) end, c(120, 84, 70), "Smooth")
		a:mesh("clock.padgap", function() return plate(plus(3.3, 1.36), 0.15) end, SHADE, "Smooth", { at = CF(-7.72, -8.5, 0) })
		local cross = a:limb("Pad", CF(-7.72, -8.5, 0.1), "turn y 5 6 shake 0.55")
		cross:mesh("clock.pad", function() return pad(2.96, 1.06, 0.62) end, KEY, "Gloss")
		cross:mesh("clock.paddent", function() local t = { plate(G.circle(0.34, few(14, 8)), 0.66) }; for i = 0, 3 do table.insert(t, G.move(plate(G.poly(3, 0.24, 90), 0.05), rz(90 * i) * CF(0, 1.04, 0.61))) end; return G.join(table.unpack(t)) end, c(74, 76, 88), "Smooth")
		a:text(CF(-7.72, -11.35, 0.14), 2.6, 0.52, "MOVE", { color = KEY, stroke = false, pad = 0, font = MONO })
		a:mesh("clock.jumprim", function() return G.move(G.lathe({ { 0.86, 0 }, { 1.2, 0 }, { 1.12, 0.2 }, { 0.92, 0.22 } }, { n = few(24, 12), closed = true }), rx(90)) end, CASE, "Smooth", { at = CF(7.72, -8.6, 0.05) })
		a:limb("Jump", CF(7.72, -8.6, 0.06), "slide z -0.22 4 pulse 0.2"):mesh("clock.jump", function() return knob(0.88, 0.62, 22) end, KEY, "Gloss")
		a:text(CF(7.72, -11.35, 0.14), 2.6, 0.52, "JUMP", { color = KEY, stroke = false, pad = 0, font = MONO })
		a:mesh("clock.keys" .. tag, function()
			local t = {}
			for i = 0, 2 do table.insert(t, { G.move(plate(outline(1.44, 0.86, 0.4, 0, 5), 0.1), CF(7.3, -1.75 - i * 1.32, 0)), SHADE }); table.insert(t, { G.move(plate(outline(1.14, 0.56, 0.27, 0, 5), 0.36, 0.1), CF(7.3, -1.75 - i * 1.32, 0)), KEY }) end
			for i = 0, 1 do table.insert(t, { G.move(knob(0.2, 0.14, 10), CF(8.75, -2.4 - i * 1.32, 0)), c(190, 192, 198) }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 0) })
		-- badge: a clock face with ghost eyes
		local function badge(q, at, size)
			q:mesh("clock.badge", function()
				return tint({ { plate(outline(2.3, 2.3, 0.3, 0, 3), 0.1, 0.03), SILVER }, { G.move(G.extrude(G.circle(0.86, few(24, 12)), 0.06), CF(0, 0, 0.12)), KEY }, { G.move(G.extrude(G.circle(0.72, few(24, 12)), 0.06), CF(0, 0, 0.15)), FACE },
					{ G.move(tile(-0.4, 0.02, -0.14, 0.42, 0.04), CF(0, 0, 0.18)), KEY }, { G.move(tile(0.14, 0.02, 0.4, 0.42, 0.04), CF(0, 0, 0.18)), KEY }, { G.move(band({ { 0, -0.1 }, { 0, -0.42 }, { 0.3, -0.42 } }, 0.12, 0.04), CF(0, 0, 0.18)), KEY } })
			end, ALL, "Smooth", { at = at, size = size })
		end
		badge(a, CF(-7.72, -2.75, 0))
		-- closing tab in front, feet of the screws
		a:box(0, -L - 0.26, -0.75, 1.9, 0.4, 0.9, SHADE, "Smooth")

		---- hinge: two rolls and a striped ribbon between them
		s:part(hinge * CF(0, 0, -0.55), 11.2, 0.86, 0.6, KEY, "Smooth")
		s:mesh("clock.ribbon", function()
			local t = {}
			for i = 0, few(31, 15) do table.insert(t, { G.move(G.cube(10.4 / few(32, 16) * 1.0, 0.7, 0.3), CF(-5.2 + 10.4 * (i + 0.5) / few(32, 16), 0, 0)), i % 2 == 0 and c(224, 222, 214) or c(48, 50, 58) }) end
			return tint(t)
		end, ALL, "Smooth", { at = hinge * CF(0, 0.05, -0.2) * rx(-34) })
		for i = 1, hinges do
			local q = i == 1 and -1 or 1
			s:mesh("clock.roll", function() return G.join(G.move(G.lathe({ { 0.66, -2.2 }, { 0.74, -2.1 }, { 0.74, -0.75 }, { 0.68, -0.7 }, { 0.68, -0.62 }, { 0.74, -0.57 }, { 0.74, 0.7 }, { 0.68, 0.75 }, { 0.68, 0.83 }, { 0.74, 0.88 }, { 0.74, 2.1 }, { 0.66, 2.2 } }, { n = few(18, 10) }), rz(90))) end, CASE, "Smooth", { at = hinge * CF(q * 7.72, 0.02, -0.3) })
		end
		if hinges == 1 then s:part(hinge * CF(7.72, 0, -0.75), 4.3, 0.5, 0.4, SHADE, "Smooth") end

		---- upper half: closes a little and opens again
		local u = s:limb("Lid", hinge * rx(-9), "turn x 9 7 up")
		half(u, 0)
		local top = screen(u, off, 6.05)
		pill(u, 11.05, 5.2, 1.06)
		u:text(CF(0, 11.05, 0.2), 4.5, 0.64, label, { color = FACE, stroke = false, pad = 0, font = MONO })
		for _, q in { 1, -1 } do -- fields left and right with a sunken upper part
			u:mesh("clock.field" .. tag, function() return tint({ { G.move(G.frame(outline(3.7, 5.7, 0.14, 0, 2), outline(3.2, 5.2, 0.08, 0, 2), 0.34, { bevel = 0.08 }), CF(0, 3.0, 0.12)), CASE }, { G.move(plate(outline(3.3, 5.3, 0.06, 0, 2), 0.06), CF(0, 3.0, 0)), SHADE } }) end, ALL, "Smooth", { at = CF(q * 7.72, 6.2, 0) })
		end
		u:mesh("clock.screws" .. tag, function()
			local t = {}
			for _, p in { { -4.3, 11.0 }, { 4.3, 11.0 }, { -7.72, 2.2 }, { 7.72, 2.2 } } do table.insert(t, { G.move(knob(0.46, 0.08, 14), CF(p[1], p[2], 0)), SHADE }); table.insert(t, { G.move(knob(0.34, 0.16, 12), CF(p[1], p[2], 0)), SCREW }); table.insert(t, { G.move(G.cube(0.5, 0.1, 0.05), CF(p[1], p[2], 0.16) * rz(35)), KEY }); table.insert(t, { G.move(G.cube(0.1, 0.5, 0.05), CF(p[1], p[2], 0.16) * rz(35)), KEY }) end
			return tint(t)
		end, ALL, "Smooth")
		u:box(0, L - 0.1, -0.55, 1.9, 0.6, 0.7, CASE, "Smooth")
		-- outside: brushed silver lid with soft bands, black name plate, thin line
		u:mesh("clock.lid", function()
			local t = {}
			local n = plain and 9 or 27
			for i = 0, n - 1 do
				local k = (i + 0.5) / n
				local g = 0.80 + 0.13 * sin(k * 2 * pi * 4.2) + 0.05 * sin(k * 2 * pi * 9 + 1)
				table.insert(t, { G.move(G.cube(18.3, 10.5 / n, 0.24), CF(0, -5.25 + 10.5 * k, 0)), Color3.new(0.80 * g, 0.78 * g, 0.75 * g) })
			end
			return tint(t)
		end, ALL, "Gloss", { at = CF(0, L / 2, -T - 0.02) })
		local back = u:turn(CF(0, L / 2, -T - 0.14) * ry(180))
		pill(back, 0.1, 9.4, 1.5)
		back:text(CF(0, 0.1, 0.2), 8.2, 0.94, label, { color = FACE, stroke = false, pad = 0, font = MONO })
		badge(back, CF(-7.4, 3.5, 0))
		back:mesh("clock.lidline", function() return G.join(G.move(G.cube(11.6, 0.12, 0.05), CF(-3.2, -3.9, 0.02)), G.move(G.cube(1.1, 0.12, 0.05), CF(8.45, -3.9, 0.02)), G.move(G.frame(outline(5.0, 1.0, 0.49, 0, 6), outline(4.76, 0.76, 0.37, 0, 6), 0.05), CF(5.25, -3.9, 0.02))) end, KEY, "Smooth")
		back:text(CF(5.25, -3.9, 0.06), 4.1, 0.56, "TWO SCREENS", { color = KEY, stroke = false, pad = 0, font = HEAVY })

		---- the game: a ghost carries a star up the ladder, in four jumps without a smooth way, like the real one
		local px = 0.24 -- pictures are 36 x 23 dots
		local function field(fn) local rows = {}; for y = 1, 23 do local t = {}; for x = 1, 36 do t[x] = fn(x, y) end; rows[y] = table.concat(t) end; return rows end
		a:mesh("clock.level1", function()
			return pix(field(function(x, y)
				if y >= 22 then return (x + y) % 3 == 0 and "o" or "r" end
				if x >= 6 and x <= 11 and (x == 6 or x == 11 or y % 3 == 0) then return "r" end
				if y >= 10 and y <= 11 and x >= 14 then return (x + y) % 3 == 0 and "o" or "r" end
				if y == 9 and x >= 29 and x <= 33 or y == 8 and x >= 30 and x <= 32 or y == 7 and x == 31 then return "o" end
				return "."
			end), { r = RUST, o = ROSE }, px, 0.03)
		end, ALL, "Smooth", { at = low })
		u:mesh("clock.level2", function()
			return pix(field(function(x, y)
				if y >= 22 and x >= 13 then return (x + y) % 3 == 0 and "o" or "r" end
				if x >= 6 and x <= 11 and y >= 10 and (x == 6 or x == 11 or y % 3 == 0) then return "r" end
				if y >= 10 and y <= 11 and x >= 13 and x <= 29 then return (x + y) % 3 == 0 and "o" or "r" end
				if (x - 31.5) ^ 2 + (y - 15) ^ 2 < 14 and (x - 33.4) ^ 2 + (y - 14) ^ 2 > 11 then return "o" end
				return "."
			end), { r = RUST, o = ROSE }, px, 0.03)
		end, ALL, "Smooth", { at = top })
		local places = { { a, low, 24, 16.5 }, { a, low, 8.5, 11.5 }, { u, top, 8.5, 17.5 }, { u, top, 20, 4.5 } }
		for i, q in places do
			local at = q[2] * CF((q[3] - 18.5) * px, (12 - q[4]) * px, 0)
			q[1]:mesh("clock.shade", function() return pix(CARRY, { X = PALE }, px, 0.045) end, ALL, "Smooth", { at = at })
			q[1]:limb("Ghost" .. i, nil, "frame " .. i .. " 4 3.6"):mesh("clock.ghost", function() return pix(CARRY, { X = INKY }, px, 0.08) end, ALL, "Smooth", { at = at })
		end
		-- the time, its dots blink every second
		local DIGIT = { ["1"] = { "..X", "..X", "..X", "..X", "..X" }, ["2"] = { "XXX", "..X", "XXX", "X..", "XXX" }, ["4"] = { "X.X", "X.X", "XXX", "..X", "..X" }, ["5"] = { "XXX", "X..", "XXX", "..X", "XXX" } }
		u:mesh("clock.time", function()
			local rows = {}
			for y = 1, 5 do rows[y] = DIGIT["1"][y] .. "." .. DIGIT["2"][y] .. "..." .. DIGIT["4"][y] .. "." .. DIGIT["5"][y] end
			return pix(rows, { X = INKY }, px, 0.05)
		end, ALL, "Smooth", { at = top * CF(2.0, 2.0, 0) })
		u:limb("Dots", nil, "frame 1 2 1"):mesh("clock.dots", function() return pix({ "X", ".", "X" }, { X = INKY }, px, 0.05) end, ALL, "Smooth", { at = top * CF(2.0, 2.0, 0) })
	end)
end
