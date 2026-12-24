--[[
	REAL OR FAKE - collectibles: handheld games, after photos of the real pieces (References/Item Photos, brief.md in each folder)
	Loaded by Collection.luau: require(...)(Items). How it works: HOW TO BUILD ITEMS.md

	Tools at the top: outline (rectangle with four different corners), slab (a case with round edges), pix (a pixel picture as ONE shape),
	letters (raised letters made of strokes, every letter can have its own color and place), knob, plus, band (a flat line),
	studs (whole little studs as ONE shape, each lies on the surface where you put it: { place, direction out, one side }), sheet (a skin without ends),
	paint (a color for every point), polish (round metal, bright above and dark below), along (long round field), strap (a bar around a bent side).
	Every case is drawn standing straight, front towards +Z, bottom middle at 0, 0, 0, and leans back on a small stand.
]]
return function(Items)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local rad, sin, cos, pi, abs, sqrt, min, max, floor, clamp = math.rad, math.sin, math.cos, math.pi, math.abs, math.sqrt, math.min, math.max, math.floor, math.clamp
	local ALL = c(255, 255, 255) -- for shapes with several colors: every piece brings its own
	local INK, NIGHT = c(20, 21, 26), c(43, 41, 40) -- warm: the sky makes everything dark a little blue
	local SCREW, STEEL = c(150, 154, 164), c(142, 147, 156)
	local MONO = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Bold)
	local THICK = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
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
	--[=[ paints a finished shape: fn(point, normal) = brightness. Every triangle gets its own tone, the color of the part is multiplied with it.
		Polished metal lives from light and dark fields, a single color looks like plastic. Small copy of Items.watch.paint and polish, that file is loaded after this one ]=]
	local function paint(m, fn, crease)
		local v, f, corner = require(script.Parent.Shapes).prepare(m, crease or 38)
		local color = {}
		local function step(x) return clamp(floor(x * 40 + 0.5) / 40, 0, 1) end -- few different tones are enough
		for i, t in f do
			local a, b, d = v[t[1]], v[t[2]], v[t[3]]
			local k = fn((a + b + d) / 3, (b - a):Cross(d - a).Unit)
			color[i] = Color3.new(step(k.R), step(k.G), step(k.B))
		end
		return { v = v, f = f, n = corner, c = color, raw = true }
	end
	local FULL, DIM = Color3.new(1, 1, 1), Color3.new(0.5, 0.46, 0.4)
	local function polish(m, crease) -- round metal: bright where it looks up, dark where it turns away, a little brighter again below
		return paint(m, function(_, n)
			local k = 0.3 * n.X + 0.74 * n.Y + 0.6 * abs(n.Z)
			return DIM:Lerp(FULL, k > 0.85 and 1 or k > 0 and 0.12 + 0.88 * (k / 0.85) ^ 1.6 or k > -0.35 and 0.12 + 0.34 * k or 0.5 * (-k - 0.35) / 0.65)
		end, crease)
	end
	local function sheet(rows) -- G.loft without its two ends: only the skin
		local m = G.loft(rows)
		for _ = 1, 2 * #rows[1] do table.remove(m.f) end
		return m
	end
	--[=[ real little studs for round bodies, where painted ones would be stretched: flat pyramids that lie on the skin, all in one shape.
		spots = { { point, normal, one edge }, ... }. soft = how much darker the lower edges get, less for light bodies. The light is painted on like on the stud pictures: bright above and left, dark below and right ]=]
	local function studs(spots, size, high, soft)
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		local a, b, slope = size / 2, size / 2 - 0.12, 0.12
		local function face(p, q, r, s, n, k) -- four corners, counter-clockwise
			for _, t in { { p, q, r }, { p, r, s } } do table.insert(out.f, t); table.insert(out.n, { n, n, n }); table.insert(out.c, Color3.new(k, k, k)) end
		end
		for _, q in spots do
			local p, n = q[1], q[2]
			local x = (q[3] - n * q[3]:Dot(n)).Unit
			local y = n:Cross(x)
			local up = V(0, 1, 0) - n * n.Y
			up = up.Magnitude > 0.25 and up.Unit or V(0, 0, p.Z > 0 and -1 or 1)
			local light = up * 0.8 - up:Cross(n) * 0.6
			local k = #out.v
			for _, w in { { a, -0.06 }, { b, high } } do for _, s in { { -1, -1 }, { 1, -1 }, { 1, 1 }, { -1, 1 } } do table.insert(out.v, p + (x * s[1] + y * s[2]) * w[1] + n * w[2]) end end
			face(k + 5, k + 6, k + 7, k + 8, n, 0.93)
			for i, d in { -y, x, y, -x } do
				local j, l = i % 4 + 1, d:Dot(light)
				face(k + i, k + j, k + j + 4, k + i + 4, (d * (high + 0.06) + n * slope).Unit, l > 0 and 0.88 + 0.12 * l or 0.88 + (soft or 0.46) * l)
			end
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
		Y = { { { 0, 6 }, { 2, 3 }, { 4, 6 } }, { { 2, 3 }, { 2, 0 } } }, I = { { { 2, 6 }, { 2, 0 } } }, N = { { { 0, 0 }, { 0, 6 }, { 4, 0 }, { 4, 6 } } }, D = { { { 0, 0 }, { 0, 6 }, { 2.8, 6 }, { 4, 4.8 }, { 4, 1.2 }, { 2.8, 0 }, { 0, 0 } } },
		["1"] = { { { 1, 4.8 }, { 2.3, 6 }, { 2.3, 0 } } }, ["4"] = { { { 3, 0 }, { 3, 6 }, { 0, 1.7 }, { 4, 1.7 } } }, ["5"] = { { { 3.8, 6 }, { 0.4, 6 }, { 0.2, 3.3 }, { 2.9, 3.6 }, { 4, 2.6 }, { 4, 1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 0.8 } } },
		["8"] = { { { 1.1, 3.1 }, { 0.2, 4 }, { 0.2, 5.1 }, { 1.1, 6 }, { 2.9, 6 }, { 3.8, 5.1 }, { 3.8, 4 }, { 2.9, 3.1 }, { 1.1, 3.1 }, { 0, 2.1 }, { 0, 1 }, { 1.1, 0 }, { 2.9, 0 }, { 4, 1 }, { 4, 2.1 }, { 2.9, 3.1 } } },
		["9"] = { { { 4, 3.5 }, { 2.9, 2.6 }, { 1.1, 2.6 }, { 0, 3.6 }, { 0, 5 }, { 1.1, 6 }, { 2.9, 6 }, { 4, 5 }, { 4, 1 }, { 2.9, 0 }, { 1.1, 0 }, { 0.2, 0.7 } } },
		F = { { { 3.8, 6 }, { 0, 6 }, { 0, 0 } }, { { 0, 3 }, { 3.2, 3 } } },
		W = { { { 0, 6 }, { 0.9, 0 }, { 2.2, 3.8 }, { 3.5, 0 }, { 4.4, 6 } } },
		S = { { { 4, 5 }, { 2.9, 6 }, { 1.1, 6 }, { 0, 5 }, { 0, 4 }, { 1.1, 3.2 }, { 2.9, 2.8 }, { 4, 2 }, { 4, 1 }, { 2.9, 0 }, { 1.1, 0 }, { 0, 1 } } },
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
	local function along(x0, y0, x1, y1, r) -- outline of a long round field from one point to another
		local a, t = math.deg(math.atan2(y1 - y0, x1 - x0)), {}
		for _, p in G.arc(x1, y1, r, a - 90, a + 90, few(12, 6)) do table.insert(t, p) end
		for _, p in G.arc(x0, y0, r, a + 90, a + 270, few(12, 6)) do table.insert(t, p) end
		return t
	end
	-- a bar that lies around a bent side. path = { { x, z, normal x, normal z }, ... }, y = its height in the middle, half = half its width, out = how far it stands out
	local function strap(path, y, half, out)
		local rows = {}
		for i, q in path do
			local p, n = V(q[1], y, q[2]), V(q[3], 0, q[4])
			rows[i] = { p + n * out + V(0, half, 0), p + n * out - V(0, half, 0), p - n * 0.1 - V(0, half, 0), p - n * 0.1 + V(0, half, 0) }
		end
		return G.loft(rows)
	end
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
		s:part(back * CF(0, high * 0.35, -0.32), w * 0.2, high * 0.7 + 0.6, 0.56, tone, "Stud", { bump = 0.5 })
		s:wedgeCF(CF(0, 0.95 + high * 0.4, -depth / 2 - 1.05) * ry(180), w * 0.2, high * 0.8, 1.7, tone, "Stud", { bump = 0.5 })
		return s:turn(CF(0, 1.1, 0) * rx(-lean))
	end

	---------------------------------------------------------------- BLEEPO: the gray brick with the green screen, 1989
	-- every place on the front is measured on front.jpg and quarter.jpg: the window is the ruler (11.2 x 8.5 studs), the other things are placed relative to it
	Items.add("bleepo", { name = "Bleepo", family = "Handheld games", level = "Common", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local W, H, D = 13.2, 21.7, 4.7
		local buttons = s:check("count", 2, 3)
		local BERRY = s:check("color", c(118, 10, 56), c(232, 112, 22))
		local label = s:check("label", "BLEEPO", "BLEEP0")
		local rough = s:check("seams", false, true)
		local CASE, SHADE, GROOVE, EMBOSS, STUD = c(166, 160, 149), c(126, 121, 111), c(80, 76, 70), c(143, 137, 126), c(176, 170, 159)
		local FRAME, BLUE, PRINT, BLACK = c(106, 101, 99), c(38, 36, 112), c(214, 208, 200), c(34, 31, 28)
		local PEA, DARK, HALF = c(102, 116, 65), c(34, 44, 26), c(78, 92, 46)
		local b = stand(s, D, 9, 4.4, NIGHT)
		local F = D / 2 -- the front
		local skin = plain and "Stud" or "Smooth" -- smooth case with whole studs on it, the small shelf copy takes the painted ones
		local lift = plain and 0.07 or 0 -- flat prints stand a little higher on the shelf copy, otherwise they flicker
		-- the lowest part of the front leans back in a soft bend, like the real one
		local Y1, Y0, LEAN = 2.75, 1.65, 0.29
		local function front(y) return F - (y >= Y1 and 0 or y > Y0 and LEAN * (Y1 - y) ^ 2 / (2 * (Y1 - Y0)) or LEAN * ((Y1 + Y0) / 2 - y)) end
		local spots = buttons == 2 and { { 2.68, 6.46 }, { 4.82, 7.46 } } or { { 1.16, 5.78 }, { 2.99, 6.62 }, { 4.82, 7.46 } }
		local px, py = -3.85, 6.85 -- control cross
		local fx, fy, FW, FH = 0, 15.64, 11.2, 8.5 -- window
		local sx, sy, LW, LH = 0, 15.64, 7.06, 6.46 -- screen
		local mx, my = 3.82, 2.19 -- speaker
		local pills = { { -1.81, 3.65 }, { 0.42, 3.64 } }
		local slant, steep = rz(26), 28

		-- case: a dark core that shows in the gaps, front half, narrow strip above the groove, round back half
		b:mesh("bleepo.core", function() return slab(function(d) return outline(W - 0.36, H - 0.36, { 0.6, 0.6, 0.6, 2.5 }, d) end, { { -1.24, 0 }, { F - 0.95, 0 } }) end, GROOVE, "Smooth", { at = CF(0, H / 2, 0) })
		local low, slot, CORNER = H - 1.2, 17.68, 2.5 -- groove across the front, lower edge of the slot in the back, the big round corner
		local function part(y0, y1, r, up) -- outline between two heights, its cut side stays straight when it is moved inwards. up = the cut is above
			return function(d) local t = outline(W, y1 - y0 + d, r, d); for _, p in t do p[2] += (y0 + y1) / 2 + (up and d / 2 or -d / 2) end; return t end
		end
		b:mesh("bleepo.front", function()
			local RIM, y2, y3 = { { 0.09, 0 }, { F - 0.34, 0 }, { F - 0.1, 0.1 }, { F, 0.34 } }, 3.3, 1.3
			local upper = slab(part(y2, low, { 0.08, 0.08, 0.02, 0.02 }), { RIM[1], RIM[2], RIM[3], RIM[4], { F, 0.36 }, { F - 0.32, 0.37 } }) -- a tray, the plate in it has a hole for the screen
			local w, y1, hole = W / 2 - 0.36, low - 0.36, outline(LW + 0.14, LH + 0.14, 0.06, 0, 1)
			for _, p in hole do p[1] += sx; p[2] += sy end
			local field = outline(2 * w, y1 - y2, 0.02, 0, 1)
			for _, p in field do p[2] += (y1 + y2) / 2 end
			local function edge(y, d) return y >= CORNER and W / 2 - d or W / 2 - CORNER + sqrt((CORNER - d) ^ 2 - (CORNER - y) ^ 2) end -- right side with the round corner
			local bend = {}
			for i, y in plain and { y3, 2.2, y2 + 0.05 } or { y3, 1.65, 1.95, 2.2, 2.45, 2.75, y2 + 0.05 } do -- the soft bend, it runs a little over the upper piece so no line shows
				local t, back = {}, F - front(y)
				for k = 1, 4 do t[k] = V(-W / 2 + RIM[k][2], y, RIM[k][1] - (k > 1 and back or 0)); t[9 - k] = V(edge(y, RIM[k][2]), y, RIM[k][1] - (k > 1 and back or 0)) end
				bend[i] = t
			end
			local foot = slab(function(d)
				local R = CORNER - d
				local t = { { edge(y3, d), y3 }, { -W / 2 + d, y3 } }
				for _, p in G.arc(-W / 2 + 0.6, 0.6, 0.6 - d, 180, 270, few(5, 2)) do table.insert(t, p) end
				local curve = G.arc(W / 2 - CORNER, CORNER, R, 270, 360 - math.deg(math.asin((CORNER - y3) / R)), few(12, 5))
				for i = 1, #curve - 1 do table.insert(t, curve[i]) end
				return t
			end, RIM)
			for i, p in foot.v do if p.Z > 0.5 then foot.v[i] = V(p.X, p.Y, p.Z - LEAN * ((Y1 + Y0) / 2 - p.Y)) end end
			return G.join(upper, G.move(G.frame(field, hole, 0.34), CF(0, 0, F - 0.17)), G.loft(bend), foot)
		end, CASE, skin, { crease = 30 })
		b:mesh("bleepo.strip", function() return slab(function(d) return outline(W, 1.1, { 0.6, 0.6, 0.08, 0.08 }, d) end, { { 0.09, 0 }, { F - 0.3, 0 }, { F - 0.08, 0.08 }, { F, 0.2 } }) end, CASE, skin, { at = CF(0, H - 0.55, 0) })
		local ROUND = { { -0.09, 0 }, { -1.3, 0 }, { -1.9, 0.3 }, { -F, 1.0 } }
		b:mesh("bleepo.back", function() return slab(part(0, slot, { 0.1, 0.1, 0.6, CORNER }, true), ROUND) end, CASE, skin)
		for _, q in { 1, -1 } do
			b:mesh(q == 1 and "bleepo.railright" or "bleepo.railleft", function() return slab(function(d) local t = outline(2 + d, H - slot - 0.02 + d, { q == 1 and 0.6 or 0.05, q == 1 and 0.05 or 0.6, 0.05, 0.05 }, d); for _, p in t do p[1] -= q * d / 2; p[2] -= d / 2 end; return t end, ROUND) end, CASE, skin, { at = CF(q * (W / 2 - 1), (H + slot + 0.02) / 2, 0) })
			b:box(q * 5.6, H - 1.1, F - 0.05, 0.1, 0.84, 0.12, GROOVE, "Smooth")
		end
		b:box(0, slot, -0.72, W - 3.96, H - slot - 0.1, 1.2, CASE, skin)
		-- raised field on the back: it carries the number, the small print, the latch and the battery door
		local P = -F - 0.2
		b:mesh("bleepo.panel", function() return plate(outline(10.2, slot - 0.68, { 0.05, 0.05, 0.5, 0.5 }), 0.25, 0.1) end, CASE, skin, { at = CF(0, (slot + 0.68) / 2, -F + 0.05) * ry(180) })
		-- a game in the slot at the back
		b:box(0, slot + 0.04, -1.72, 9.07, H - slot - 0.06, 0.86, c(124, 120, 112), "Smooth")
		b:mesh("bleepo.gamelabel", function() return tint({ { plate(outline(6.7, 2.8, 0.24, 0, 3), 0.1, 0.03), c(196, 150, 40) }, { G.move(pix(GHOST[1], { X = c(120, 26, 78) }, 0.26, 0.06), CF(0, 0.08, 0.1)), c(120, 26, 78) }, { G.move(G.cube(6.3, 0.14, 0.06), CF(0, -1.16, 0.1)), c(120, 26, 78) } }) end, ALL, "Smooth", { at = CF(0, 19.24, -2.14) * ry(180) })
		b:mesh("bleepo.gamelines", function() local t = {}; for i = 0, 2 do table.insert(t, G.move(G.cube(8.1, 0.12, 0.1), CF(0, 20.88 + i * 0.26, -2.17))) end; return G.join(table.unpack(t)) end, c(80, 77, 71), "Smooth")

		-- 13 bars run around the back at the same heights: on the sides, 10 of them over the battery door, 3 beside the latch
		local function bar(i) return 4.08 + i * 0.59 end
		b:mesh("bleepo.grips", function()
			local t = {}
			for q = -1, 1, 2 do
				local path = { { q * W / 2, -0.22, q, 0 }, { q * W / 2, -1.3, q, -0.24 }, { q * (W / 2 - 0.3), -1.9, q * 0.8, -0.72 }, { q * (W / 2 - 1.0), -F, q * 0.32, -1 }, { q * 5.22, -F, q * 0.3, -1 }, { q * 5.04, P, q * 0.4, -1 }, { q * 4.92, P, 0, -1 } }
				table.insert(t, { strap(path, 7.62, 3.8, 0.03), SHADE })
				for i = 0, few(12, 6) do table.insert(t, { strap(path, bar(i * (plain and 2 or 1)), plain and 0.3 or 0.18, 0.15), CASE }) end
			end
			return tint(t, 30)
		end, ALL, "Smooth")
		-- battery door with its bars, latch in a notch, short bars beside it
		b:mesh("bleepo.door", function()
			local t = { { G.move(plate(outline(9.76, 8.94, 0.3), 0.05), CF(0, 5.26, 0)), GROOVE }, { G.move(plate(outline(9.56, 8.74, 0.24), 0.12, 0.04), CF(0, 5.26, 0)), CASE }, { G.move(plate(outline(8.94, 5.78, 0.12), 0.135), CF(0, 6.73, 0)), SHADE } }
			for i = 0, few(9, 4) do table.insert(t, { G.move(plate(outline(8.7, plain and 0.6 or 0.36, 0.08, 0, 2), 0.24, 0.05), CF(0, bar(i * (plain and 2 or 1)), 0)), CASE }) end
			for q = -1, 1, 2 do for i = 0, 2 do table.insert(t, { G.move(plate(outline(3.4, 0.34, 0.08, 0, 2), 0.12, 0.04), CF(q * 3.14, bar(10 + i), 0)), EMBOSS }) end end
			table.insert(t, { G.move(plate(outline(2.44, 1.76, { 0.34, 0.34, 0.04, 0.04 }, 0, 4), 0.05), CF(0, 10.6, 0)), GROOVE }); table.insert(t, { G.move(plate(outline(2.24, 0.96, { 0.24, 0.24, 0.04, 0.04 }, 0, 4), 0.09, 0.04), CF(0, 10.9, 0)), EMBOSS })
			table.insert(t, { G.move(plate(outline(2.24, 0.6, 0.04, 0, 2), 0.06), CF(0, 10.06, 0)), BLACK }); table.insert(t, { G.move(G.cube(1.2, 0.42, 0.24), CF(0, 10.1, 0.12)), CASE }); table.insert(t, { G.move(G.cube(0.9, 0.1, 0.06), CF(0, 10.12, 0.26)), SHADE })
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, P + 0.01) * ry(180) })
		if not plain then
			b:mesh("bleepo.prints", function() -- small raised prints in the color of the case, like on the real back
				local t = { { G.move(G.frame(outline(6.6, 2.8, 0.08, 0, 2), outline(6.44, 2.64, 0.05, 0, 2), 0.1), CF(0, 13.25, 0)), EMBOSS } }
				for i, w in { "BLEEPO MODEL 1989", "BATTERY 4 AA", "MADE TO PLAY" } do table.insert(t, { G.move(letters(w, 0.44, { bold = 0.95, gap = 0.9, color = EMBOSS, depth = 0.06 }), CF(0, 13.99 - (i - 1) * 0.74, 0)), EMBOSS }) end
				return tint(t)
			end, ALL, "Smooth", { at = CF(0, 0, P + 0.01) * ry(180) })
		end
		b:mesh("bleepo.number", function() return tint({ { G.frame(outline(4.16, 1.02, 0.1, 0, 2), outline(3.94, 0.8, 0.05, 0, 2), 0.14), EMBOSS }, { plate(outline(3.96, 0.82, 0.05, 0, 2), 0.05), c(224, 219, 208) }, { G.move(letters("BO1989O1", 0.6, { bold = 0.95, gap = 1.3, color = BLUE, depth = 0.04 }), CF(0, 0, 0.05)), BLUE } }) end, ALL, "Smooth", { at = CF(0, 15.62, P + 0.01) * ry(180) })
		b:mesh("bleepo.screwholes", function() -- deep round holes in the bent edge, their rims follow the bend
			local t = {}
			for _, p in { { 5.72, 19.36 }, { -5.72, 19.36 }, { 5.72, 11.95 }, { -5.72, 11.95 } } do
				local at = CF(p[1], p[2], 0)
				for _, q in { { G.move(G.lathe({ { 0.4, -0.12 }, { 0.55, -0.12 }, { 0.52, 0.13 }, { 0.42, 0.13 } }, { n = few(20, 8), closed = true }), at * rx(90)), EMBOSS }, { G.move(plate(G.circle(0.41, few(20, 8)), 0.06), at), c(46, 43, 39) }, { G.move(plate(G.circle(0.2, 10), 0.1, 0.02), at), c(112, 107, 98) } } do
					local m = { v = {}, f = q[1].f }
					for i, v in q[1].v do m.v[i] = V(v.X, v.Y, v.Z - max(0, abs(v.X) - 5.6) * 0.64) end
					table.insert(t, { m, q[2] })
				end
			end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, -F + 0.01) * ry(180) })
		-- right side: volume wheel and socket in dark openings, left side: contrast wheel. Slider on top
		b:mesh("bleepo.openings", function()
			local t = {}
			local function side(q, y, h, w, z, cut) -- cut = slanted corners at the back
				local at = CF(q * W / 2, y, z) * ry(q * 90)
				local function shape(e) return outline(w + e, h + e, q == 1 and { cut, 0.06, 0.06, cut } or { 0.06, cut, cut, 0.06 }, 0, 1) end
				table.insert(t, { G.move(G.frame(shape(0.28), shape(0), 0.16), at), EMBOSS }); table.insert(t, { G.move(plate(shape(0.02), 0.05), at), BLACK })
				return at, shape
			end
			side(1, 14.35, 1.96, 1.0, -0.62, 0.1); side(-1, 15.95, 1.96, 1.0, -0.62, 0.1)
			local at, shape = side(1, 17.55, 2.04, 1.2, -0.72, 0.34)
			table.insert(t, { G.move(G.frame(shape(-0.1), shape(-0.26), 0.14), at), c(112, 108, 101) }); table.insert(t, { G.move(G.cube(0.3, 1.12, 0.16), at * CF(0.04, 0, 0.04)), c(140, 135, 125) })
			return tint(t)
		end, ALL, "Smooth")
		b:sh("knurl", W / 2 - 1.14, 14.0, -0.62, 2.7, 0.7, 2.7, BLACK, "Smooth", { turn = rx(90) })
		b:sh("knurl", -W / 2 + 1.14, 15.6, -0.62, 2.7, 0.7, 2.7, BLACK, "Smooth", { turn = rx(90) })
		b:box(-3.95, H - 0.06, 0.95, 2.5, 0.12, 1.2, GROOVE, "Smooth")
		b:mesh("bleepo.slider", function() local t = { G.move(G.cube(1.1, 0.3, 0.9), CF(0, 0.15, 0)) }; for i = -1, 1 do table.insert(t, G.move(G.cube(0.14, 0.12, 0.9), CF(i * 0.3, 0.34, 0))) end; return G.join(table.unpack(t)) end, SHADE, "Smooth", { at = CF(-4.45, H, 0.95) })

		-- flat window with a thin bright edge, two colored lines and a hole. The green screen lies deep behind it
		b:mesh("bleepo.frame", function()
			local function shape(e) return outline(FW + e, FH + e, { 0.5 + e / 2, 0.5 + e / 2, 0.5 + e / 2, 2.0 + e / 2 }, 0, 7) end
			local hole = {}
			for i, p in outline(LW, LH, 0.06, 0, 7) do hole[i] = { p[1] + sx - fx, p[2] + sy - fy } end
			return tint({ { G.frame(shape(0), hole, 0.2, { bevel = 0.03 }), FRAME }, { G.frame(shape(0.16), shape(-0.02), 0.22), c(158, 153, 145) } })
		end, ALL, "Smooth", { at = CF(fx, fy, F + 0.04) })
		local LINES = { { -3.62, 2.95 }, { 4.5, 1.3 } }
		if plain then for _, q in LINES do b:box(q[1], 19.42, F + 0.14, q[2], 0.2, 0.12, c(140, 24, 78), "Smooth"); b:box(q[1], 19.16, F + 0.14, q[2], 0.2, 0.12, BLUE, "Smooth") end else
			b:mesh("bleepo.lines", function()
				local t = {}
				for _, q in LINES do table.insert(t, { G.move(G.cube(q[2], 0.11, 0.06), CF(q[1], 0.115, 0)), c(140, 24, 78) }); table.insert(t, { G.move(G.cube(q[2], 0.11, 0.06), CF(q[1], -0.115, 0)), BLUE }) end
				return tint(t)
			end, ALL, "Smooth", { at = CF(fx, 19.39, F + 0.14) })
		end
		b:text(CF(0.88, 19.39, F + 0.18), 5.2, 0.6, "BEEP MACHINE", { color = PRINT, stroke = false, pad = 0, font = MONO })
		b:box(sx, sy - LH / 2 - 0.04, F - 0.24, LW + 0.1, LH + 0.08, 0.12, PEA, "Smooth")
		b:mesh("bleepo.level", function()
			return pix({
				".......................", ".X.X.X.........XXX.X.X.", ".XXX.X.........X.X.XXX.", ".X.X.X.........XXX...X.", ".......................", ".....h.................", "....hhh..........h.....", "...hhhhh........hhh....",
				".......................", ".......................", "...X...................", "..XXX..................", "...X...................", ".......................", ".......................", ".......................",
				".......................", ".......................", "XXXXXXXXXXXXXXXXXXXXXXX", "XhhXhhXhhXhhXhhXhhXhhhX", "XXXXXXXXXXXXXXXXXXXXXXX",
			}, { X = DARK, h = HALF }, 0.3, 0.03 + lift)
		end, ALL, "Smooth", { at = CF(sx, sy, F - 0.18) })
		local walk = b:limb("Walk", CF(sx, sy - 0.9, F - 0.17 + lift * 1.5), "slide x 1.9 9; slide y 0.95 4.5 pulse 0.4")
		for i = 1, 2 do
			walk:limb("Step" .. i, nil, "frame " .. i .. " 2 0.8"):mesh("bleepo.ghost" .. i, function()
				local g = {}
				for k, r in GHOST[i] do g[k] = k >= 3 and k <= 6 and string.gsub(r, "%.", "o") or r end -- eyes and mouth are filled, nothing shines through
				return pix(g, { X = DARK, o = PEA }, 0.3, 0.06)
			end, ALL, "Smooth")
		end
		-- battery light with its word
		b:mesh("bleepo.lampring", function()
			local t = { { G.move(G.lathe({ { 0.22, 0 }, { 0.34, 0 }, { 0.32, 0.06 }, { 0.24, 0.06 } }, { n = few(18, 8), closed = true }), rx(90)), c(74, 71, 66) } }
			if not plain then table.insert(t, { G.move(letters("BATTERY", 0.26, { bold = 0.85, gap = 0.7, color = PRINT, depth = 0.03 }), CF(0.18, -0.65, 0)), PRINT }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(-4.74, 16.63, F + 0.13) })
		b:limb("Lamp", nil, "glow 0.35 2.4 up"):mesh("bleepo.lamp", function() return knob(plain and 0.3 or 0.2, 0.1 + lift, 10) end, c(214, 24, 30), "Neon", { at = CF(-4.74, 16.63, F + 0.12) })

		-- name, control cross in its black hole, small arrows beside it
		b:mesh("bleepo.name" .. label, function() return letters(label, 1.2, { color = BLUE, bold = 1.5, gap = 1.4, depth = 0.08 + lift }) end, ALL, "Smooth", { at = CF(-2.4, 10.4, F) })
		b:mesh("bleepo.padhole", function()
			local t = { { G.frame(plus(3.46, 1.4), plus(3.28, 1.22), 0.1), EMBOSS }, { plate(plus(3.3, 1.24), 0.04 + lift), c(22, 20, 18) } }
			for i = 0, 3 do table.insert(t, { G.move(G.frame(G.poly(3, 0.22, 90), G.poly(3, 0.11, 90), 0.08), rz(90 * i) * CF(0, 1.94, 0)), EMBOSS }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(px, py, F) })
		local cross = b:limb("Pad", CF(px, py, F), "turn y 4 6 shake 0.3")
		cross:mesh("bleepo.pad", function() return pad(2.98, 0.98, 0.6) end, c(44, 41, 38), "Gloss", { reflect = 0 })
		cross:mesh("bleepo.paddent", function() -- ring in the middle, three fine ridges on every arm
			local t = { G.move(G.lathe({ { 0.28, 0 }, { 0.4, 0 }, { 0.38, 0.66 }, { 0.3, 0.66 } }, { n = few(18, 8), closed = true }), rx(90)) }
			for i = 0, 3 do for k = 0, 2 do table.insert(t, G.move(G.cube(0.58, 0.08, 0.08), rz(90 * i) * CF(0, 0.88 + k * 0.2, 0.6))) end end
			return G.join(table.unpack(t))
		end, c(66, 62, 57), "Smooth")
		-- round buttons with a flat top in a shallow hollow
		b:mesh(buttons == 2 and "bleepo.hollow" or "bleepo.hollowfake", function()
			local p, q = spots[1], spots[#spots]
			local t = { { plate(along(p[1], p[2], q[1], q[2], 1.24), 0.02 + lift / 2), EMBOSS }, { plate(along(p[1], p[2], q[1], q[2], 1.18), 0.03 + lift), c(157, 151, 140) } }
			for _, k in spots do table.insert(t, { G.move(plate(G.circle(0.9, few(28, 12)), 0.05 + lift * 1.5), CF(k[1], k[2], 0)), BLACK }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, F) })
		for i, p in spots do
			b:limb("Button" .. i, CF(p[1], p[2], F), i == #spots and "slide z -0.2 4.5 pulse 0.33" or "slide z -0.2 9 pulse 0.8"):mesh("bleepo.button", function() return G.move(G.lathe({ { 0.8, 0 }, { 0.8, 0.42 }, { 0.76, 0.52 }, { 0.68, 0.56 }, { 0.6, 0.535 }, { 0, 0.5 } }, { n = few(32, 12) }), rx(90)) end, BERRY, "Gloss")
			if buttons == 2 then b:text(CF(p[1] + 0.6, p[2] - 1.4, F + 0.04) * slant, 0.8, 0.74, i == 1 and "B" or "A", { color = BLUE, stroke = false, pad = 0, font = MONO }) end
		end
		-- two soft pills in their hollows
		b:mesh("bleepo.pillgap", function() local t = {}; for _, p in pills do table.insert(t, { G.move(plate(outline(2.1, 0.92, 0.44), 0.05 + lift, 0.03), CF(p[1], p[2], 0) * slant), EMBOSS }); table.insert(t, { G.move(plate(outline(1.78, 0.66, 0.32), 0.07 + lift * 2), CF(p[1], p[2], 0) * slant), c(58, 54, 50) }) end; return tint(t) end, ALL, "Smooth", { at = CF(0, 0, F) })
		b:mesh("bleepo.pills", function() local t = {}; for _, p in pills do table.insert(t, G.move(plate(outline(1.62, 0.5, 0.24), 0.28, 0.1), CF(p[1], p[2], 0) * slant)) end; return G.join(table.unpack(t)) end, c(106, 101, 96), "Smooth", { at = CF(0, 0, F) })
		for i, w in { "SELECT", "START" } do b:text(CF(pills[i][1] + 0.29, pills[i][2] - 0.77, F + 0.04) * slant, 1.9, 0.52, w, { color = BLUE, stroke = false, pad = 0, font = MONO }) end
		-- speaker: six grooves in the color of the case, black slits in five of them. They bend with the front
		b:mesh(rough and "bleepo.speakerfake" or "bleepo.speaker", function()
			local t = {}
			local x, long, off = { -1.85, -1.11, -0.37, 0.37, 1.11, 1.85 }, { 2.3, 2.3, 2.3, 2.3, 2.3, 2.3 }, { 0, 0, 0, 0, 0, 0 }
			if rough then x, long, off = { -1.95, -1.33, -0.3, 0.2, 1.27, 1.85 }, { 2.3, 1.45, 2.2, 1.25, 2.4, 1.65 }, { 0, 0.4, 0, -0.43, 0, 0.3 } end
			local at = CF(mx, my, 0) * rz(steep)
			local function groove(x0, a, z, w, h) -- a long round field from height a to z
				local list = { { a, 0.35 }, { a + 0.4 * w, 0.8 }, { a + w, 1 } }
				local n = few(8, 2)
				for i = 1, n - 1 do table.insert(list, { a + w + (z - a - 2 * w) * i / n, 1 }) end
				for _, q in { { z - w, 1 }, { z - 0.4 * w, 0.8 }, { z, 0.35 } } do table.insert(list, q) end
				local rows = {}
				for i, q in list do
					local l, r = at * V(x0 - w * q[2], q[1], 0), at * V(x0 + w * q[2], q[1], 0)
					local function on(p, up) return V(p.X, p.Y, front(p.Y) + up) end
					rows[i] = { on(l, -0.04), on(l, h), on(r, h), on(r, -0.04) }
				end
				return G.loft(rows)
			end
			for i = 1, 6 do
				local a, z = off[i] - long[i] / 2, off[i] + long[i] / 2
				table.insert(t, { groove(x[i], a, z, plain and 0.24 or 0.18, 0.03 + lift), SHADE })
				if i > 1 then table.insert(t, { groove(x[i] - 0.03, a + long[i] * 0.25, z - 0.05, plain and 0.16 or 0.1, 0.05 + lift * 2), BLACK }) end
			end
			return tint(t)
		end, ALL, "Smooth")
		-- raised ovals: OFF ON at the top, PHONES at the lower edge
		if not plain then
			b:mesh("bleepo.onoff", function() return G.join(G.frame(outline(2.5, 0.56, 0.26, 0, 5), outline(2.36, 0.42, 0.2, 0, 5), 0.08), G.move(letters("OFF ON", 0.26, { bold = 0.85, gap = 1.0, color = ALL, depth = 0.04 }), CF(0, 0, 0))) end, EMBOSS, "Smooth", { at = CF(-3.87, H - 0.55, F) })
			b:mesh("bleepo.phones", function()
				local t = { G.frame(outline(2.1, 0.54, 0.25, 0, 5), outline(1.96, 0.4, 0.19, 0, 5), 0.08), letters("PHONES", 0.25, { bold = 0.85, gap = 0.9, color = ALL, depth = 0.04 }) }
				for i = -1, 1 do table.insert(t, G.move(G.cube(0.09, 0.26, 0.2), CF(0.42 + i * 0.2, -0.4, -0.05))) end
				return G.join(table.unpack(t))
			end, EMBOSS, "Smooth", { at = CF(-0.75, 0.66, front(0.66)) * rx(math.deg(math.atan(LEAN))) })
		end

		-- whole studs, only where there is room for them
		if not plain then
			b:mesh(buttons == 2 and "bleepo.studs" or "bleepo.studsfake", function()
				local t = {}
				local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
				local a, z = Vector2.new(spots[1][1], spots[1][2]), Vector2.new(spots[#spots][1], spots[#spots][2])
				local function free(x, y)
					local p = Vector2.new(x, y)
					local k = clamp((p - a):Dot(z - a) / (z - a):Dot(z - a), 0, 1)
					local dx, dy = abs(x - px), abs(y - py)
					if (p - a - (z - a) * k).Magnitude < 1.62 or dx < 1.1 and dy < 2.45 or dy < 1.1 and dx < 2.45 then return false end -- buttons, cross
					for _, q in { { -3.25, 1.8, 1.95, 4.9 }, { 2.5, 4.3, 4.05, 5.8 }, { 4.65, 5.3, 6.2, 6.8 }, { -2.2, 0, 1.9, 1.3 }, { -6, 9.4, 1.3, 11.4 } } do -- pills, letters, phones, name
						if x > q[1] and x < q[3] and y > q[2] and y < q[4] then return false end
					end
					local l = (CF(mx, my, 0) * rz(steep)):PointToObjectSpace(V(x, y, 0))
					if abs(l.X) < 2.46 and abs(l.Y) < 1.56 then return false end -- speaker
					return not (x > W / 2 - CORNER and y < CORNER and (p - Vector2.new(W / 2 - CORNER, CORNER)).Magnitude > 1.7)
				end
				for iy = 0, 10 do for ix = -6, 5 do
					local x, y = ix + 0.5, 0.62 + iy
					if free(x, y) then table.insert(t, { V(x, y, front(y)), V(0, front(y - 0.01) * 100 - front(y) * 100, 1).Unit, X }) end
				end end
				for i = 0, 7 do table.insert(t, { V(i - 2.03, H - 0.56, F), Z, X }); table.insert(t, { V(i - 2.03, H, 1.02), Y, X }); table.insert(t, { V(i - 3.5, H - 0.1, -0.72), Y, X }) end -- strip, top
				for iy = 0, 18 do for q = -1, 1, 2 do if q == -1 or iy > 0 then table.insert(t, { V(q * W / 2, 1.3 + iy, 1.02), X * q, Y }) end end end -- sides, front half
				for _, y in { 3.3, 12.3, 15.93, 19.3, 20.3 } do table.insert(t, { V(W / 2, y, -0.7), X, Y }) end
				for _, y in { 1.3, 2.3, 3.3, 12.3, 13.3, 14.3, 18.3, 19.3, 20.3 } do table.insert(t, { V(-W / 2, y, -0.7), -X, Y }) end
				for q = -1, 1, 2 do -- back: rails, around the number and the print, lower end of the battery door
					table.insert(t, { V(q * 5.3, H, -0.7), Y, X })
					for _, y in { 18.22, 20.3 } do table.insert(t, { V(q * 5.1, y, -F), -Z, X }) end
					for iy = 0, 5 do table.insert(t, { V(q * 4.5, 11.85 + iy, P), -Z, X }) end
					for ix = 0, 3 do table.insert(t, { V(q * (ix + 0.5), 16.85, P), -Z, X }); if ix > 1 then table.insert(t, { V(q * (ix + 0.5), 15.85, P), -Z, X }) end end
					for ix = 1, 3 do for iy = 0, 1 do table.insert(t, { V(q * (ix + 0.5), 1.68 + iy, P - 0.11), -Z, X }) end end
				end
				return studs(t, 0.66, 0.1, 0.3)
			end, STUD, "Smooth")
		end
	end)

	---------------------------------------------------------------- TAMAGOTCHA: the pet in the egg, 1997
	Items.add("tamagotcha", { name = "Tamagotcha", family = "Handheld games", level = "Common", yaw = -8 }, function(s)
		plain = s.rec ~= nil
		local W, H, D = 13.2, 15.6, 6.2
		local buttons = s:check("count", 3, 2)
		local WHITE = s:check("color", c(236, 230, 214), c(236, 190, 20))
		local label = s:check("label", "TAMAGOTCHA", "TAMAGOCHA")
		local wide = s:check("seams", 0, 1)
		local tag = wide == 1 and "fake" or ""
		local RED, STUDS, SEAM, GOLD = c(142, 10, 24), c(172, 14, 32), c(70, 5, 13), c(156, 120, 56)
		local LCD, PIXEL, PALE = c(116, 138, 104), c(34, 38, 32), c(92, 112, 84)

		-- the egg, middle at 0, 0, 0: half width at a height, how far out the edge lies in direction a, height of the surface there (k: 0 = middle, 1 = edge)
		local P = 3.2 -- 2 = like a ball, higher = flatter in the middle
		local function half(y) local q = clamp(y / (H / 2), -1, 1); return W / 2 * sqrt(max(1 - q * q, 0)) * (1 - 0.1 * q) end
		local function edge(a) -- a in degrees, 0 = right, 90 = up
			local x, y = cos(rad(a)), sin(rad(a))
			local lo, hi = 0, 9
			for _ = 1, 26 do local r = (lo + hi) / 2; if abs(y * r) < H / 2 and abs(x * r) < half(y * r) then lo = r else hi = r end end
			return lo
		end
		local function out(a, r, z) return V(cos(rad(a)) * r, sin(rad(a)) * r, z) end
		local function angle(x, y) return math.deg(math.atan2(y, x)) end
		local function height(x, y) local r = sqrt(x * x + y * y); return D / 2 * max(1 - (r < 1e-3 and 0 or r / edge(angle(x, y))) ^ P, 0) ^ (1 / P) end
		local function normal(p) -- where the skin looks at this point
			local function F(x, y, z) local r = sqrt(x * x + y * y); return (r < 1e-3 and 0 or r / edge(angle(x, y))) ^ P + (abs(z) / (D / 2)) ^ P end
			local e = 0.02
			return V(F(p.X + e, p.Y, p.Z) - F(p.X - e, p.Y, p.Z), F(p.X, p.Y + e, p.Z) - F(p.X, p.Y - e, p.Z), F(p.X, p.Y, p.Z + e) - F(p.X, p.Y, p.Z - e)).Unit
		end
		local function skin(x, y) local p = V(x, y, height(x, y)); return p, normal(p) end
		local function meridian(a, r1) -- the way over the skin from the seam to r1 from the middle, in direction a. Gives back a function(length) -> distance from the middle, z and the whole length
			local e = edge(a)
			local q1 = math.acos(clamp(r1 / e, 0, 1) ^ (P / 2))
			local pts, L = {}, { 0 }
			for i = 0, 48 do
				local q = q1 * i / 48
				pts[i + 1] = Vector2.new(e * max(cos(q), 0) ^ (2 / P), D / 2 * max(sin(q), 0) ^ (2 / P))
				if i > 0 then L[i + 1] = L[i] + (pts[i + 1] - pts[i]).Magnitude end
			end
			return function(l)
				local i = 1
				while i < #L - 1 and L[i + 1] < l do i += 1 end
				local p = pts[i]:Lerp(pts[i + 1], clamp((l - L[i]) / max(L[i + 1] - L[i], 1e-6), 0, 1))
				return p.X, p.Y
			end, L[#L]
		end

		-- the front shell ends in a zigzag edge, like cracked open. Below it lies the golden plate, still deeper the screen. x, y, and the place at the screen that belongs to it
		local my, LINE = 0.35, -0.9 -- middle of the screen, direction of the thin line from the tips to the seam
		local CRACK, WINDOW = {}, {}
		for i, q in { { 4.5, -0.45, 3.42, -0.45 }, { 3.72, 1.6, 3.42, 1.6 }, { 3.95, 3.6, 3.42, 3.25 }, { 1.9, 3.5, 1.7, 3.25 }, { 0, 4.1, 0, 3.25 }, { -1.9, 3.5, -1.7, 3.25 }, { -3.95, 3.6, -3.42, 3.25 }, { -3.72, 1.6, -3.42, 1.6 },
			{ -4.5, -0.45, -3.42, -0.45 }, { -3.72, -1.95, -3.42, -1.95 }, { -4.0, -3.65, -3.42, -3.25 }, { -1.9, -3.5, -1.7, -3.25 }, { 0, -4.2, 0, -3.25 }, { 1.9, -3.5, 1.7, -3.25 }, { 4.0, -3.65, 3.42, -3.25 }, { 3.72, -1.95, 3.42, -1.95 } } do
			CRACK[i], WINDOW[i] = { q[1] + (q[1] > 2 and wide * 0.7 or 0), q[2] + my }, { q[3], q[4] + my }
		end
		local rays = {} -- { direction, distance of the zigzag edge }
		for i, p in CRACK do
			local q, n = CRACK[i % #CRACK + 1], few(3, 2)
			for k = 0, n - 1 do local x, y = p[1] + (q[1] - p[1]) * k / n, p[2] + (q[2] - p[2]) * k / n; table.insert(rays, { angle(x, y), sqrt(x * x + y * y) }) end
		end
		local function shell(r1, rows, lip) -- r1 = how far from the middle it ends, a number or nil = at the zigzag edge
			local t = {}
			for j, q in rays do
				local a, r = q[1], r1 or q[2]
				local at, L = meridian(a, r)
				for i = 0, rows do
					local x, z = at(0.09 + (L - (lip and 0.17 or 0.09)) * i / rows)
					t[i + 1] = t[i + 1] or {}; t[i + 1][j] = out(a, x, z)
				end
				if lip then
					local x, z = at(L)
					t[rows + 2] = t[rows + 2] or {}; t[rows + 2][j] = out(a, x, z - 0.06)
					t[rows + 3] = t[rows + 3] or {}; t[rows + 3][j] = out(a, x, z - 0.5)
				end
			end
			return sheet(t)
		end

		-- foot with a dish. The egg rocks a little, like before hatching
		s:mesh("tama.foot", function() return G.lathe({ { 4.5, 0 }, { 4.7, 0.16 }, { 4.7, 0.8 }, { 4.4, 1.05 }, { 3.0, 1.2 }, { 2.7, 1.9 }, { 2.95, 2.3 }, { 2.7, 2.34 }, { 0, 1.7 } }, { n = few(36, 16) }) end, NIGHT, "Stud", { at = CFrame.identity, crease = 50 })
		local b = s:limb("Egg", CF(0, 1.72, 0), "turn z 2.4 5 shake"):turn(CF(0, H / 2 - 0.05, 0) * rx(-5))
		local mat = plain and "Paint" or "Gloss" -- on the shelf painted studs are enough
		b:mesh("tama.front" .. tag, function() return shell(nil, few(9, 5), true) end, RED, mat, { crease = 60, reflect = 0.03 })
		b:mesh("tama.back" .. tag, function() return G.scale(shell(3.02, few(9, 5), true), 1, 1, -1) end, RED, mat, { crease = 60, reflect = 0.03 })
		b:mesh("tama.seam" .. tag, function()
			local ring = {}
			for i, z in { -0.4, -0.12, 0.12, 0.4 } do ring[i] = {}; for j, q in rays do ring[i][j] = out(q[1], edge(q[1]) - (abs(z) < 0.2 and 0.07 or 0.01), z) end end
			local t = { sheet(ring) }
			if not plain then for q = -1, 1, 2 do
				local line, from = {}, abs(CRACK[q == 1 and 1 or 9][1]) - 0.05
				local at, L = meridian(LINE, from)
				for i = 0, 9 do local x, z = at(L * i / 9); local p = out(LINE, x, z); line[i + 1] = V(p.X * q, p.Y, p.Z) end
				table.insert(t, G.tube(line, 0.07, { n = 4 }))
			end end
			return G.join(table.unpack(t))
		end, SEAM, "Smooth")

		-- the name in raised gold letters around the top, three buttons in a soft smile, a star in every dent of the frame
		local NAME, press = 0.775, {}
		b:mesh("tama.name" .. label, function()
			return letters(label, 0.98, { color = c(168, 128, 56), bold = 1.4, gap = 0.55, depth = 0.12, at = function(x)
				local a = 90 - x / 5.75 * 57.3
				local p, n = skin(cos(rad(a)) * edge(a) * NAME, sin(rad(a)) * edge(a) * NAME)
				local right = V(sin(rad(a)), -cos(rad(a)), 0)
				right = (right - n * right:Dot(n)).Unit
				return CFrame.fromMatrix(p - n * 0.02, right, n:Cross(right), n)
			end })
		end, ALL, "Gloss")
		for i = 1, buttons do
			local x = (i - (buttons + 1) / 2) * (buttons == 3 and 2.1 or 2.5)
			local y = -5.65 + 0.1 * x * x
			local p, n = skin(x, y)
			press[i] = { x, y }
			local at = CFrame.lookAt(p, p - (n + V(0, 0, 1)).Unit)
			b:mesh("tama.buttonrim", function() return G.move(G.lathe({ { 0.6, 0 }, { 0.84, 0 }, { 0.8, 0.1 }, { 0.64, 0.12 } }, { n = few(24, 16), closed = true }), rx(90)) end, SEAM, "Smooth", { at = at * CF(0, 0, -0.04) })
			b:limb("Button" .. i, at, "slide z -0.16 6 pulse " .. (0.2 + i * 0.27)):mesh("tama.button", function() return G.move(G.lathe({ { 0.64, 0 }, { 0.64, 0.34 }, { 0.59, 0.5 }, { 0.46, 0.64 }, { 0.25, 0.73 }, { 0, 0.76 } }, { n = few(24, 16) }), CF(0, 0, -0.24) * rx(90)) end, WHITE, "Gloss")
		end
		local STARS = { { 4.75 + wide * 0.5, 1.95 }, { -4.75, 1.95 }, { -4.8, -1.75 }, { 4.8 + wide * 0.5, -1.75 } }
		b:mesh("tama.stars" .. tag, function()
			local t = {}
			for i, q in STARS do
				local p, n = skin(q[1], q[2])
				table.insert(t, G.move(plate(G.star(5, 0.56, 0.26, 90 + (q[1] > 0 and -12 or 12)), 0.09), CFrame.lookAt(p - n * 0.03, p - n)))
			end
			return G.join(table.unpack(t))
		end, GOLD, "Gloss")

		-- studs in rings that follow the edge, the first ones beside the seam. Free stay the name, buttons, stars, the frame, the eye and the lid
		if not plain then
			local function free(x, y) -- front
				local r, a = sqrt(x * x + y * y), angle(x, y)
				if abs(a - 90) < 44 and abs(r - edge(a) * NAME) < 0.84 then return false end
				for _, q in press do if (x - q[1]) ^ 2 + (y - q[2]) ^ 2 < 1.2 ^ 2 then return false end end
				for _, q in STARS do if (x - q[1]) ^ 2 + (y - q[2]) ^ 2 < 0.92 ^ 2 then return false end end
				local inside = false
				for i, p in CRACK do
					local q = CRACK[i % #CRACK + 1]
					local dx, dy = q[1] - p[1], q[2] - p[2]
					local k = clamp(((x - p[1]) * dx + (y - p[2]) * dy) / (dx * dx + dy * dy), 0, 1)
					if (x - p[1] - dx * k) ^ 2 + (y - p[2] - dy * k) ^ 2 < 0.42 ^ 2 then return false end
					if (p[2] > y) ~= (q[2] > y) and x < dx * (y - p[2]) / dy + p[1] then inside = not inside end
				end
				return not inside
			end
			local function ways(k, pitch) -- directions, evenly along the outline that is k times as big as the edge. None lies on the thin lines
				local list = {}
				for _, q in { { LINE, 90 }, { -90, LINE } } do
					local L, last = { 0 }, nil
					for i = 0, 80 do local a = q[1] + (q[2] - q[1]) * i / 80; local p = out(a, edge(a) * k, 0); if last then L[i + 1] = L[i] + (p - last).Magnitude end; last = p end
					local n = floor(L[81] / pitch + 0.5)
					for i = 1, n do
						local l, j = (i - 0.5) * L[81] / n, 1
						while L[j + 1] < l do j += 1 end
						local a = q[1] + (q[2] - q[1]) * (j - 1 + (l - L[j]) / (L[j + 1] - L[j])) / 80
						table.insert(list, a); table.insert(list, 180 - a)
					end
				end
				return list
			end
			b:mesh("tama.studs" .. tag, function()
				local spots = {}
				local wayA, wayB, wayC, wayD = ways(1, 1.02), ways(0.74, 1.0), ways(0.62, 1.0), ways(0.5, 1.0)
				for side = 1, -1, -2 do for ring = 1, side == 1 and 3 or 6 do
					for _, a in ring <= 3 and wayA or ring == 4 and wayB or ring == 5 and wayC or wayD do
						local at = meridian(a, 0.5)
						local r, z = at(ring - 0.46)
						local p = out(a, r, z)
						local ok = side == 1 and free(p.X, p.Y) or side == -1 and r > 3.46
						if ring == 1 and abs((a + 360) % 360 - 90) < 9 then ok = false end -- the eye
						if ok then
							local n, e = normal(p), out(a + 1, edge(a + 1), 0) - out(a - 1, edge(a - 1), 0)
							table.insert(spots, { V(p.X, p.Y, p.Z * side), V(n.X, n.Y, n.Z * side), e.Unit })
						end
					end
				end end
				for _, q in { { 1.02, -4.4 }, { 2.06, -4.0 }, { 3.12, -3.96 } } do for k = -1, 1, 2 do -- a row between the frame and the buttons
					local p, n = skin(q[1] * k, q[2])
					table.insert(spots, { p, n, V(1, 0, 0) })
				end end
				return studs(spots, 0.72, 0.09)
			end, STUDS, "Gloss", { reflect = 0.02 })
		end

		-- golden plate, dark slope around the screen, screen
		b:mesh("tama.frame" .. tag, function()
			local t = { {}, {}, {}, {} }
			for i, q in CRACK do
				local w, r = WINDOW[i], sqrt(q[1] * q[1] + q[2] * q[2])
				local x, y = q[1] * (1 + 0.2 / r), q[2] * (1 + 0.2 / r)
				t[1][i] = V(x, y, height(x, y) - 0.2)
				for k = 1, 2 do local px, py = q[1] + (w[1] - q[1]) * k / 2, q[2] + (w[2] - q[2]) * k / 2; t[k + 1][i] = V(px, py, height(px, py) - 0.18) end
				t[4][i] = t[3][i] - V(0, 0, 0.06)
			end
			return sheet(t)
		end, GOLD, "Gloss", { crease = 40 })
		b:mesh("tama.rim", function()
			local t = { {}, {}, {} }
			for i, w in WINDOW do
				local x, y, z = w[1], w[2] - my, D / 2 - 0.74
				t[1][i], t[2][i], t[3][i] = V(x, y + my, height(w[1], w[2]) - 0.2), V(x * 0.965, y * 0.965 + my, z), V(x * 1.03, y * 1.03 + my, z)
			end
			return G.loft(t, { closed = true })
		end, c(54, 43, 24), "Smooth", { crease = 30 })
		local glass = D / 2 - 0.7
		b:part(CF(0, my, glass - 0.15), 6.8, 6.44, 0.3, LCD, "Gloss", { reflect = 0 })
		b:mesh("tama.icons", function()
			local rows = {}
			local tops = { { "X.X.X", "X.X.X", ".XXX.", "..X..", "..X.." }, { "..X..", ".XXX.", "XXXXX", ".XXX.", "..X.." }, { "XX.XX", "XXXXX", "XXXXX", ".XXX.", "..X.." }, { "..X..", "..X..", "XXXXX", "..X..", "..X.." } }
			local lows = { { ".XXX.", "X.X.X", "X.XXX", "X...X", ".XXX." }, { "XXXXX", "X...X", "X.X.X", "X...X", "XXXXX" }, { "...XX", "..XX.", "XXXXX", ".XX..", "XX..." }, { ".XXX.", "XX.XX", "X...X", "XX.XX", ".XXX." } }
			for y = 1, 5 do rows[y] = tops[1][y] .. ".." .. tops[2][y] .. ".." .. tops[3][y] .. ".." .. tops[4][y] end
			for y = 6, 20 do rows[y] = string.rep(".", 26) end
			for y = 1, 5 do rows[20 + y] = lows[1][y] .. ".." .. lows[2][y] .. ".." .. lows[3][y] .. ".." .. lows[4][y] end
			return pix(rows, { X = PALE }, 0.222, 0.04)
		end, ALL, "Smooth", { at = CF(0, my, glass) })
		local pet = b:limb("Pet", CF(0, my - 0.04, glass), "slide x 1.15 5; slide y 0.08 1.25 up")
		pet:mesh("tama.pet", function()
			return pix({ "...XXXXX...", ".XX.....XX.", ".X.......X.", "X.........X", "X.........X", "X.........X", "X..X...X..X", "X...XXX...X", ".X.......X.", ".XX.....XX.", "..XXXXXXX..", "..X.....X.." }, { X = PIXEL }, 0.27, 0.07)
		end, ALL, "Smooth")
		pet:mesh("tama.eyes", function() return pix({ "X...X", "X...X" }, { X = PIXEL }, 0.27, 0.07) end, ALL, "Smooth", { at = CF(0, 0.54, 0) })
		pet:limb("Blink", nil, "frame 9 9 3.6"):mesh("tama.blink", function() return pix({ "ooooooo", "oXoooXo", "ooooooo" }, { X = PIXEL, o = LCD }, 0.27, 0.02) end, ALL, "Smooth", { at = CF(0, 0.54, 0.075) })

		-- back: round battery lid with a coin slot and one screw
		b:mesh("tama.lidgap", function() return G.move(G.lathe({ { 3.12, 0 }, { 3.12, 0.1 } }, { n = few(40, 16) }), rx(-90)) end, SEAM, "Smooth", { at = CF(0, 0, -D / 2 + 0.34) })
		b:mesh("tama.lid", function() return G.move(G.lathe({ { 2.86, 0 }, { 2.86, 0.44 }, { 2.74, 0.54 }, { 0, 0.6 } }, { n = few(40, 16) }), rx(-90)) end, c(150, 12, 28), "Gloss", { at = CF(0, 0, -D / 2 + 0.48), crease = 30, reflect = 0.03 })
		b:mesh("tama.slot", function() return G.move(plate(outline(1.9, 0.42, 0.2, 0, 4), 0.05), ry(180)) end, SEAM, "Smooth", { at = CF(0, 0.3, -D / 2 - 0.09) })
		for i, q in { { "OPEN", 90 + 38 }, { "CLOSE", 90 - 40 } } do -- seen from behind
			b:mesh("tama.lidword" .. i, function() return letters(q[1], 0.46, { color = SEAM, bold = 1.1, gap = 1.1, depth = 0.05, at = function(x) local a = rad(q[2]) - x / 2.15; return CF(cos(a) * 2.15, sin(a) * 2.15, 0) * CFrame.Angles(0, 0, a - pi / 2) end }) end, ALL, "Smooth", { at = CF(0, 0, -D / 2 - 0.09) * ry(180) })
		end
		b:mesh("tama.screw", function()
			local t = { { G.move(knob(0.6, 0.05, 18), ry(180)), SEAM }, { G.move(knob(0.44, 0.12, 16), ry(180)), c(150, 142, 128) } }
			for _, q in { { 0.62, 0.13 }, { 0.13, 0.62 } } do table.insert(t, { G.move(G.cube(q[1], q[2], 0.06), CF(0, 0, -0.12) * rz(30)), c(40, 37, 34) }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, -1.7, -D / 2 - 0.08) })

		-- eye, ring and ball chain
		b:mesh("tama.eye", function() return G.move(G.lathe({ { 0.36, -0.26 }, { 0.8, -0.3 }, { 0.92, 0 }, { 0.8, 0.3 }, { 0.36, 0.26 } }, { n = few(20, 12), closed = true }), rx(90)) end, STUDS, "Gloss", { at = CF(0, H / 2 + 0.12, 0) })
		local top = H / 2 + 0.55
		local chain = b:limb("Chain", CF(0, top, 0), "turn z 2.6 5 up")
		chain:mesh("tama.ring", function() local t = {}; for i, p in G.circle(0.74, few(24, 10)) do t[i] = V(0, p[2], p[1]) end; return polish(G.move(G.tube(t, 0.15, { n = few(8, 5), closed = true }), CF(0, 0.12, 0) * ry(24)), 80) end, c(202, 192, 176), "Chrome", { reflect = 0.05 })
		chain:mesh("tama.chain", function()
			-- two strands over the right shoulder, down the side, joined at the bottom
			local pts = {}
			local function strand(z, off)
				local t = {}
				for a = 82, 2, -4 do local r = edge(a) + off; table.insert(t, V(cos(rad(a)) * r, sin(rad(a)) * r - top, z * min(1, (92 - a) / 40))) end
				for y = 1, 5 do table.insert(t, V(edge(0) + off + 0.02 * y, -y * 0.95 - top, z)) end
				return t
			end
			local one, two = strand(0.85, 0.56), strand(-0.85, 0.66)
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
			local ball = G.super(2, 2, { n = plain and 5 or 6 })
			local t = {}
			local size = plain and 0.95 or 0.68
			for i = 1, n - 1 do table.insert(t, G.move(G.scale(ball, size, size, size), CF(along(L[#L] * i / n)))) end
			local thread = {}
			for i = 0, few(44, 16) do thread[i + 1] = along(L[#L] * i / few(44, 16)) end
			table.insert(t, G.tube(thread, 0.12, { n = 4 }))
			-- the clasp
			local p, q = along(L[#L] * 0.66), along(L[#L] * 0.66 + 1.9)
			table.insert(t, G.tube({ p, p:Lerp(q, 0.15), p:Lerp(q, 0.85), q }, { 0.26, 0.46, 0.46, 0.26 }, { n = few(8, 5) }))
			return polish(G.join(table.unpack(t)), 80)
		end, c(202, 192, 176), "Chrome", { reflect = 0.05 })
	end)

	---------------------------------------------------------------- BLEEPO GRAPE: the see-through purple one with colors, 1998
	Items.add("bleepogrape", { name = "Bleepo Grape", family = "Handheld games", level = "Rare", yaw = 12 }, function(s)
		plain = s.rec ~= nil
		local W, H, D = 12.9, 22, 4.6
		local chips = s:check("count", 4, 3)
		local BOARD = s:check("color", c(30, 96, 34), c(26, 84, 196))
		local label = s:check("label", "BLEEPO GRAPE", "BLEEPO GARPE")
		local flat = s:check("seams", false, true)
		-- clear plastic: hardly any color where you look through it, dark and bright lines where you look along its edges
		local SHELL, EDGE, LIGHT, POST = c(150, 132, 156), c(96, 68, 96), c(224, 216, 220), c(116, 92, 116)
		local BASE, BLACK, KEY, COPPER = c(154, 149, 143), c(42, 38, 34), c(37, 34, 30), c(206, 104, 44)
		local b = stand(s, D, 9, 4.4, NIGHT)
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
		local function loop(rows) -- a thin line around the whole case. rows = its cross section { z, d }, ...
			local t = {}
			for i, q in rows do t[i] = {}; for k, p in case(q[2]) do t[i][k] = V(p[1], p[2], q[1]) end end
			return G.loft(t, { closed = true })
		end
		-- inside: a light chassis, set back from the edge, so there is only clear plastic around it
		b:mesh("grape.base", function() return slab(case, { { -1.0, 0.95 }, { -0.8, 0.75 }, { 1.0, 0.75 }, { 1.2, 0.95 } }) end, BASE, plain and "Stud" or "Smooth")
		b:mesh("grape.shell", function() return slab(case, { { -F, 0.9 }, { -F + 0.35, 0.34 }, { -F + 1.0, 0 }, { F - 0.6, 0 }, { F - 0.18, 0.12 }, { F, 0.42 } }) end, SHELL, "Gloss", { t = 0.74, reflect = 0.03 })
		b:mesh("grape.edges", function() -- the edges of thick clear plastic: dark, bright, dark. Around the front, the back and the seam between both halves
			local t = {
				{ loop({ { F - 0.62, -0.02 }, { F - 0.2, 0.09 }, { F - 0.24, 0.17 }, { F - 0.62, 0.06 } }), EDGE },
				{ loop({ { F - 0.2, 0.09 }, { F - 0.06, 0.27 }, { F - 0.12, 0.3 }, { F - 0.24, 0.17 } }), LIGHT },
				{ loop({ { F - 0.06, 0.27 }, { F + 0.03, 0.42 }, { F - 0.05, 0.44 }, { F - 0.12, 0.3 } }), EDGE },
				{ loop({ { -F + 1.04, -0.02 }, { -F + 0.72, 0.13 }, { -F + 0.74, 0.21 }, { -F + 1.04, 0.06 } }), EDGE },
				{ loop({ { -F + 0.34, 0.31 }, { -F + 0.09, 0.7 }, { -F + 0.15, 0.76 }, { -F + 0.4, 0.37 } }), LIGHT },
				{ loop({ { -F + 0.09, 0.7 }, { -F - 0.03, 0.92 }, { -F + 0.06, 0.96 }, { -F + 0.15, 0.76 } }), EDGE },
				{ loop({ { -0.2, -0.03 }, { -0.2, 0.05 }, { -0.29, 0.05 }, { -0.29, -0.03 } }), EDGE },
				{ loop({ { -0.42, -0.03 }, { -0.42, 0.05 }, { -0.51, 0.05 }, { -0.51, -0.03 } }), EDGE },
			}
			return tint(t, 30)
		end, ALL, "Smooth")

		-- green board with its chips and copper lines, behind the shell on the left
		local bx, by = -3.68, 3.25
		b:box(bx, by - 2.05, 1.3, 4.3, 4.1, 0.4, BOARD, "Smooth")
		local spots = { { -1.12, 1.0 }, { 1.12, 1.0 }, { 1.12, -1.0 }, { -1.12, -1.0 } }
		b:mesh(flat and "grape.linesfake" or "grape.lines", function()
			local t = {}
			local function run(...) table.insert(t, band({ ... }, 0.15, flat and 0.02 or 0.12)) end
			run({ -0.5, 1.0 }, { 0.5, 1.0 }); run({ 1.12, 0.45 }, { 1.12, -0.45 }); run({ 0.5, -1.0 }, { -0.5, -1.0 }); run({ -1.12, -0.45 }, { -1.12, 0.45 })
			run({ -0.5, 1.25 }, { 0.1, 1.25 }, { 0.1, 1.9 }); run({ 0.5, 0.7 }, { 0, 0.3 }, { 0, -0.7 }, { -0.5, -0.7 }); run({ 1.7, 0.8 }, { 2.05, 0.4 }, { 2.05, -1.8 }); run({ -1.7, 0.8 }, { -2.05, 0.4 }, { -2.05, -1.8 }); run({ 0.5, -1.3 }, { 0.1, -1.6 }, { -0.9, -1.6 }, { -0.9, -1.9 }); run({ 1.2, 1.4 }, { 1.2, 1.9 })
			return G.join(table.unpack(t))
		end, flat and c(120, 150, 110) or COPPER, "Smooth", { at = CF(bx, by, 1.5) })
		b:mesh("grape.chips" .. chips, function()
			local t = {}
			for i = 1, chips do
				local p = spots[i]
				table.insert(t, { G.move(plate(outline(1.16, 1.0, 0.06, 0, 2), 0.42, 0.06), CF(p[1], p[2], 0)), c(24, 22, 20) })
				for q = -1, 1, 2 do for k = -1, 1 do table.insert(t, { tile(p[1] + k * 0.36 - 0.09, p[2] + q * 0.6 - 0.12, p[1] + k * 0.36 + 0.09, p[2] + q * 0.6 + 0.12, 0.16), c(214, 208, 192) }) end end
			end
			return tint(t)
		end, ALL, "Smooth", { at = CF(bx, by, 1.5) })
		for i, p in { { 0, 1.0 }, { 1.12, 0 }, { 0, -1.0 }, { -1.12, 0 } } do -- a light runs from chip to chip
			b:limb("Light" .. i, nil, "glow 3 4 pulse " .. (1 - (i - 1) / 4) % 1):mesh("grape.light", function() return knob(0.21, 0.2, 10) end, c(85, 68, 28), "Neon", { at = CF(bx + p[1], by + p[2], 1.57) })
		end
		-- milky rubber mats under the cross and the two buttons, the speaker, screw posts, ribs
		local px, py, cut = 4.25, 2.9, 5.95 -- the speaker is cut straight at the side, like the real one
		local DISH, KEYS = { -3.5, 7.6 }, { { 2.4, 7.2 }, { 4.72, 8.05 } }
		b:mesh("grape.inside", function()
			local MAT, METAL = c(158, 176, 166), c(176, 170, 158)
			local function side(m) for i, p in m.v do m.v[i] = V(min(p.X, cut), p.Y, p.Z) end return m end
			local t = {
				{ G.move(plate(G.circle(2.72, few(36, 14)), 0.16, 0.05), CF(DISH[1], DISH[2], 0)), MAT }, { plate(along(2.4, 7.2, 4.55, 7.99, 1.36), 0.16, 0.05), MAT },
				{ side(G.move(G.lathe({ { 1.95, 0 }, { 1.95, 0.34 }, { 1.72, 0.44 }, { 1.52, 0.26 }, { 0.8, 0.1 }, { 0, 0.1 } }, { n = few(32, 12) }), CF(px, py, 0) * rx(90))), c(50, 44, 46) }, { G.move(knob(0.72, 0.34, few(18, 10)), CF(px, py, 0.02)), c(146, 124, 82) },
				{ side(G.move(G.lathe({ { 1.98, 0 }, { 2.1, 0 }, { 2.1, 0.98 }, { 1.98, 0.98 } }, { n = few(36, 12), closed = true }), CF(px, py, 0) * rx(90))), EDGE },
			}
			for _, p in { { -5.72, 10.0 }, { -0.8, 6.2 }, { -5.75, 5.7 }, { 5.4, 5.65 }, { 1.75, 5.35 }, { 3.35, 5.6 } } do -- posts: seen from the front only a ring with a dark middle
				table.insert(t, { G.move(G.lathe({ { 0.2, 0 }, { 0.42, 0 }, { 0.38, 1.04 }, { 0.26, 1.04 } }, { n = few(16, 8), closed = true }), CF(p[1], p[2], 0) * rx(90)), POST })
				table.insert(t, { G.move(knob(0.27, 0.5, 8), CF(p[1], p[2], 0)), c(44, 34, 52) })
			end
			for _, x in { -0.95, 0.75 } do table.insert(t, { G.move(G.cube(0.13, 1.5, 1.0), CF(x, 1.55, 0.5)), EDGE }) end
			for i, x in { -0.25, 0.42 } do table.insert(t, { G.move(knob(0.24, 0.2, 10), CF(x, 1.75 + i * 0.12, 0)), METAL }) end
			table.insert(t, { G.move(G.cube(1.0, 0.5, 0.3), CF(1.9, 1.75, 0.1)), METAL })
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, 1.18) })
		b:mesh("grape.holes", function()
			local t = {}
			for r = 0, few(3, 2) do for i = 1, max(r * 6, 1) do local a = 2 * pi * i / max(r * 6, 1) + r * 0.2; if px + cos(a) * r * 0.5 < cut - 0.15 then table.insert(t, G.move(plate(G.circle(0.12, 8), 0.03), CF(cos(a) * r * 0.5, sin(a) * r * 0.5, 0))) end end end
			return G.join(table.unpack(t))
		end, c(38, 28, 46), "Smooth", { at = CF(px, py, F) })
		-- behind the upper edge: copper ribbon with its fine lines, black window of the light signal on the left
		b:mesh("grape.ribbon", function()
			local t = { { G.cube(4.6, 1.3, 3.5), COPPER } }
			for i = 0, 8 do local x = -2.0 + i * 0.5; table.insert(t, { G.move(G.cube(0.09, 1.34, 3.54), CF(x, 0, 0)), c(150, 70, 30) }) end
			table.insert(t, { G.move(G.cube(0.5, 1.34, 3.54), CF(2.5, 0, 0)), c(206, 198, 184) })
			return tint(t)
		end, ALL, "Smooth", { at = CF(1.3, 21.05, 0.1) })
		b:box(-3.5, 20.42, 0.1, 2.6, 1.3, 3.4, c(46, 43, 40), "Smooth")

		-- whole clear studs on the shell. Free stay the window, all keys, the board, the speaker and the edges
		if not plain then
			b:mesh("grape.studs", function()
				local t = {}
				local function put(x, y, z, n, e) table.insert(t, { V(x, y, z), n, e }) end
				local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
				local function near(x, y, list) for _, q in list do if (x - q[1]) ^ 2 + (y - q[2]) ^ 2 < q[3] ^ 2 then return true end end return false end
				for iy = 1, 10 do for ix = -6, 5 do
					local x, y = ix + 0.5, iy + 0.5
					if y > 1.4 + (x / 6.45) ^ 2 and y < 10.4 + (x / 5.62) ^ 2 and not near(x, y, { { DISH[1], DISH[2], 2.6 }, { KEYS[1][1], KEYS[1][2], 1.45 }, { KEYS[2][1], KEYS[2][2], 1.45 }, { px, py, 2.5 } }) and not (x < -0.9 and y < 5.8) and not (abs(y - 3.7) < 1.1 and x > -1.9 and x < 2.9) and not (abs(y - 10.15) < 0.85 and abs(x) < 2.2) then put(x, y, F, Z, X) end
				end end
				for iy = 0, 18 do for k, z in { 1.2, 0.22, -0.96 } do for q = -1, 1, 2 do -- sides
					local y = 2.7 + iy
					local key = q == 1 and abs(y - 13.4) < 1.6 or q == -1 and (abs(y - 14.7) < 1.5 or abs(y - 11.7) < 1.6)
					if not key then put(q * W / 2, y, z, X * q, Y) end
				end end end
				for ix = -6, 5 do for _, z in { 1.2, 0.22, -0.96 } do put(ix + 0.5, H, z, Y, X) end end -- top
				for iy = 1, 20 do for ix = -5, 4 do -- back
					local x, y = ix + 0.5, iy + 0.45
					if y > 1.9 and (y > 10.3 or y < 2.4) and not near(x, y, { { 4.9, 19.7, 0.95 }, { -4.9, 19.7, 0.95 }, { 5.0, 10.9, 0.95 }, { -5.0, 10.9, 0.95 } }) and not (abs(x) > 4.2 and y > 11.8 and y < 18.4) then put(x, y, -F, -Z, X) end
				end end
				return studs(t, 0.66, 0.1)
			end, c(188, 166, 206), "Gloss", { t = 0.5, reflect = 0.02 })
		end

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
		b:mesh("grape.windowrim", function() return slab(window, { { F - 0.1, -0.12 }, { F + 0.06, -0.12 } }) end, EDGE, "Smooth")
		b:mesh("grape.window", function() return slab(window, { { F - 0.1, 0 }, { F + 0.14, 0 }, { F + 0.2, 0.06 } }) end, BLACK, "Gloss", { reflect = 0 })
		local sx, sy, front = 0.1, 16.75, plain and 0.1 or 0 -- the light shelf copy needs more room between its layers
		b:mesh("grape.rim", function() return G.frame(outline(7.7, 6.94, 0.12, 0, 2), outline(7.24, 6.48, 0.04, 0, 2), 0.12) end, c(72, 68, 62), "Smooth", { at = CF(sx, sy, F + 0.24) })
		b:box(sx, sy - 3.3, F + 0.17, 7.2, 6.6, 0.11, c(118, 178, 214), "Smooth") -- sky behind the picture, no dark cracks between the pixels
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
			return pix(rows, { s = not plain and c(118, 178, 214) or nil, y = c(240, 200, 70), w = c(226, 234, 238), d = c(60, 134, 120), g = c(104, 172, 62), b = c(176, 104, 54), o = c(130, 70, 36) }, 0.3, 0.06)
		end, ALL, "Smooth", { at = CF(sx, sy, F + 0.19 + front) })
		local walk = b:limb("Walk", CF(sx, sy - 1.5, F + 0.26 + front * 1.2), "slide x 2.1 10; slide y 0.9 5 pulse 0.45")
		for i, tone in { c(134, 62, 190), c(214, 48, 120), c(238, 130, 30) } do
			walk:limb("Look" .. i, nil, "frame " .. i .. " 3 6"):mesh("grape.ghost" .. i, function() return pix({ "..XXXX..", ".XXXXXX.", "XwwXwwXX", "XwKXwKXX", "XXXXXXXX", "XXXKKXXX", "XXXXXXXX", ".XX..XX.", ".X....X." }, { X = tone, w = c(240, 240, 240), K = c(24, 20, 30) }, 0.3, 0.06) end, ALL, "Smooth")
		end
		-- light with three little arcs, name in rainbow letters
		b:limb("Lamp", nil, "glow 0.3 2.6 up"):mesh("grape.lamp", function() return knob(0.2, 0.1, 10) end, c(226, 22, 30), "Neon", { at = CF(-5.1, 18.3, F + 0.18) })
		b:mesh("grape.arcs", function() local t = {}; for i = 1, 3 do table.insert(t, { band(G.arc(-0.55, 0, 0.55 + i * 0.24, -20, 20, 3), 0.08, 0.03), c(170, 178, 178) }) end; if not plain then table.insert(t, { G.move(letters("POWER", 0.24, { bold = 0.8, gap = 0.8, color = c(120, 124, 122), depth = 0.03 }), CF(0.13, -0.66, 0)), c(120, 124, 122) }) end; return tint(t) end, ALL, "Smooth", { at = CF(-4.85, 18.3, F + 0.19) })
		b:mesh("grape.name" .. (label == "BLEEPO GRAPE" and "" or "fake"), function()
			local L = c(176, 194, 196)
			return letters(label, 0.86, { bold = 1.4, gap = 0.55, depth = 0.08, colors = { L, L, L, L, L, L, L, c(214, 50, 124), c(142, 74, 196), c(172, 204, 44), c(240, 204, 44), c(66, 160, 224) }, at = function(x) return CF(x, (x / 5.62) ^ 2 * 0.8, 0) * rz(x * 1.4) end })
		end, ALL, "Smooth", { at = CF(0, 12.15, F + 0.18) })

		-- raised oval with our ghost between two lines, words pressed into the shell
		b:mesh("grape.oval", function()
			local t = { G.frame(outline(3.7, 1.0, 0.49, 0, 6), outline(3.48, 0.78, 0.39, 0, 6), 0.1), pix({ "..XXX..", ".XXXXX.", ".X.X.X.", ".XXXXX.", ".XXXXX.", ".X.X.X." }, { X = ALL }, 0.105, 0.05) }
			for i = -1, 1, 2 do table.insert(t, G.move(G.cube(0.72, 0.1, 0.1), CF(i * 0.98, 0, 0))) end
			return G.join(table.unpack(t))
		end, POST, "Smooth", { at = CF(0, 10.15, F + 0.02) })
		if not plain then
			b:mesh("grape.words", function() local t = {}; for i, q in { { "SELECT", -0.63 }, { "START", 1.22 } } do t[i] = { G.move(letters(q[1], 0.32, { bold = 0.9, gap = 0.75, color = POST, depth = 0.05 }), CF(q[2], 0, 0)), POST } end; return tint(t) end, ALL, "Smooth", { at = CF(0, 3.05, F) })
		end
		-- control cross in its round dish, black buttons, two ovals in their pockets
		b:mesh("grape.dish", function() return tint({ { G.move(G.lathe({ { 2.0, 0 }, { 2.12, 0 }, { 2.12, 0.18 }, { 2.0, 0.2 } }, { n = few(40, 14), closed = true }), rx(90)), EDGE }, { G.move(G.lathe({ { 2.02, 0 }, { 2.02, 0.12 }, { 1.86, 0.06 }, { 0, 0.05 } }, { n = few(40, 14) }), rx(90)), c(72, 63, 68) } }) end, ALL, "Gloss", { at = CF(DISH[1], DISH[2], F - 0.03), reflect = 0 })
		local cross = b:limb("Pad", CF(DISH[1], DISH[2], F), "turn x 4 7 shake 0.2")
		cross:mesh("grape.pad", function() return pad(3.1, 1.1, 0.62) end, KEY, "Gloss", { reflect = 0 })
		cross:mesh("grape.paddent", function() local t = { plate(G.circle(0.36, few(16, 8)), 0.66) }; for i = 0, 3 do table.insert(t, G.move(G.frame(G.poly(3, 0.36, 90), G.poly(3, 0.22, 90), 0.06), rz(90 * i) * CF(0, 1.06, 0.62))) end; return G.join(table.unpack(t)) end, c(66, 62, 57), "Smooth")
		for i, p in KEYS do
			b:mesh("grape.buttonrim", function() return G.move(G.lathe({ { 0.8, 0 }, { 0.98, 0 }, { 0.95, 0.1 }, { 0.83, 0.12 } }, { n = few(28, 12), closed = true }), rx(90)) end, EDGE, "Gloss", { at = CF(p[1], p[2], F - 0.02), reflect = 0 })
			local key = b:limb("Button" .. i, CF(p[1], p[2], F), "slide z -0.2 5 pulse " .. (i == 1 and 0.75 or 0.3))
			key:mesh("grape.button", function() return knob(0.8, 0.6, 24) end, KEY, "Gloss", { reflect = 0 })
			key:mesh("grape.letter" .. i, function() return letters(i == 1 and "B" or "A", 0.7, { bold = 0.9, color = c(116, 112, 104), depth = 0.05 }) end, ALL, "Smooth", { at = CF(0, 0, 0.58) })
		end
		b:mesh("grape.pocket", function() local t = {}; for _, x in { -0.72, 1.18 } do table.insert(t, G.move(G.frame(outline(1.84, 1.04, 0.51, 0, 5), outline(1.62, 0.82, 0.4, 0, 5), 0.16), CF(x, 0, 0))); table.insert(t, G.move(G.frame(outline(1.5, 0.7, 0.34, 0, 5), outline(1.4, 0.6, 0.29, 0, 5), 0.12), CF(x, 0, 0))) end; return G.join(table.unpack(t)) end, EDGE, "Smooth", { at = CF(0, 3.95, F) })
		b:mesh("grape.ovals", function() local t = {}; for _, x in { -0.72, 1.18 } do table.insert(t, G.move(plate(outline(1.32, 0.52, 0.25, 0, 5), 0.32, 0.1), CF(x, 0, 0))) end; return G.join(table.unpack(t)) end, KEY, "Gloss", { at = CF(0, 3.95, F - 0.02), reflect = 0 })

		-- back, seen through the shell: board, ribbon and white plug, brushed metal shield, two batteries in their room. Gold screws outside
		b:mesh(BOARD == c(30, 96, 34) and "grape.behind" or "grape.behindfake", function()
			local t = {
				{ G.move(G.cube(10.4, 1.9, 0.5), CF(0, 19.7, 0.25)), BOARD }, { G.move(G.cube(4.6, 1.5, 0.3), CF(1.3, 19.75, -0.1)), COPPER }, { G.move(G.cube(5.4, 0.55, 0.42), CF(1.3, 18.85, -0.1)), c(206, 200, 188) },
				{ G.move(G.cube(10.3, 3.1, 0.5), CF(0, 11.5, 0.25)), c(66, 63, 58) }, { G.move(G.cube(10.3, 0.36, 0.5), CF(0, 18.4, 0.2)), c(228, 222, 206) },
				{ G.move(G.frame(outline(4.6, 1.0, 0.05, 0, 2), outline(4.44, 0.84, 0.03, 0, 2), 0.1), CF(0, 16.5, 0)), c(112, 106, 96) }, { G.move(G.frame(outline(8.6, 1.1, 0.05, 0, 2), outline(8.44, 0.94, 0.03, 0, 2), 0.1), CF(0, 13.75, 0)), c(112, 106, 96) },
				{ G.move(G.lathe({ { 0.75, 0 }, { 1.5, 0 }, { 1.5, 0.5 }, { 0.75, 0.5 } }, { n = few(28, 10), closed = true }), CF(4.35, 2.35, 0.3) * rx(-90)), c(38, 35, 32) }, { G.move(knob(0.76, 0.2, few(16, 8)), CF(4.35, 2.35, 0.2) * ry(180)), c(186, 138, 62) },
			}
			local n = few(24, 8) -- brushed metal: fine soft stripes
			for i = 0, n - 1 do local g = 0.92 + 0.025 * sin(i * 2.4) + 0.045 * sin(i * 0.42 + 1); table.insert(t, { G.move(G.cube(10.3 / n, 5.2, 0.5), CF(-5.15 + 10.3 * (i + 0.5) / n, 15.64, 0.25)), Color3.new(0.74 * g, 0.7 * g, 0.62 * g) }) end
			for i = 0, 4 do table.insert(t, { G.move(G.cube(0.3, 0.3, 0.2), CF(-4.6 + i * 0.62, 19.9 - (i % 2) * 0.5, -0.05)), i % 2 == 0 and c(30, 28, 26) or c(196, 188, 170) }) end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, -1.45) })
		for i, y in { 7.5, 5.1 } do
			local q = i == 1 and -1 or 1
			b:cylX(0.35 * q, y, -1.25, 1.7, 6.6, c(40, 37, 33), "Smooth")
			b:cylX(2.65 * q, y, -1.25, 1.78, 2.3, c(204, 138, 56), "Smooth")
			b:cylX(3.92 * q, y, -1.25, 0.6, 0.5, c(168, 160, 144), "Smooth")
		end
		b:mesh("grape.springs", function()
			local t = {}
			for i, y in { 7.5, 5.1 } do local pts = {}; for k = 0, 40 do local a = k / 40 * 2 * pi * 3.5; local r = 0.62 - 0.26 * k / 40; pts[k + 1] = V((i == 1 and 1 or -1) * (3.1 + k / 40 * 1.0), y + sin(a) * r, -1.25 + cos(a) * r) end; table.insert(t, G.tube(pts, 0.07, { n = 4 })) end
			return G.join(table.unpack(t))
		end, c(176, 168, 152), "Smooth")
		b:mesh("grape.door", function()
			local t = { { G.frame(outline(9.4, 6.9, { 0.6, 0.6, 1.5, 1.5 }, 0, 6), outline(9.0, 6.5, { 0.45, 0.45, 1.3, 1.3 }, 0, 6), 0.2), EDGE }, { G.frame(outline(9.0, 6.5, { 0.45, 0.45, 1.3, 1.3 }, 0, 6), outline(8.8, 6.3, { 0.4, 0.4, 1.2, 1.2 }, 0, 6), 0.16), LIGHT } }
			table.insert(t, { G.move(G.frame(outline(5.6, 1.35, 0.14, 0, 3), outline(5.38, 1.13, 0.08, 0, 3), 0.12), CF(0, 0.1, 0)), POST })
			table.insert(t, { G.move(letters("BLEEPO", 0.7, { bold = 1.2, gap = 0.8, color = POST, depth = 0.06 }), CF(0, 0.1, -0.02) * ry(180)), POST })
			for i = -1, 1, 2 do table.insert(t, { G.move(G.cube(0.1, 0.7, 0.16), CF(i * 1.2, -3.0, 0)), EDGE }) end
			table.insert(t, { G.move(G.join(G.cube(2.2, 0.7, 0.3), G.move(G.cube(1.5, 0.12, 0.14), CF(0, 0.12, -0.18)), G.move(G.cube(1.5, 0.12, 0.14), CF(0, -0.12, -0.18))), CF(0, -3.45, -0.02)), POST }) -- latch
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 6.2, -F - 0.04) })
		b:mesh("grape.milk", function() return plate(outline(8.84, 6.34, { 0.4, 0.4, 1.2, 1.2 }, 0, 6), 0.06) end, c(196, 188, 200), "Smooth", { t = 0.55, at = CF(0, 6.2, -F) * ry(180) }) -- frosted door of the batteries
		b:mesh("grape.screws", function()
			local t = {}
			for _, p in { { 4.9, 19.7 }, { -4.9, 19.7 }, { 5.0, 10.9 }, { -5.0, 10.9 } } do
				table.insert(t, { G.move(G.lathe({ { 0.36, 0 }, { 0.58, 0 }, { 0.54, 0.14 }, { 0.4, 0.14 } }, { n = few(18, 10), closed = true }), CF(p[1], p[2], 0) * rx(-90)), EDGE })
				table.insert(t, { G.move(knob(0.38, 0.1, 14), CF(p[1], p[2], 0) * ry(180)), c(204, 146, 54) })
				for _, k in { 20, 110 } do table.insert(t, { G.move(G.cube(0.5, 0.11, 0.05), CF(p[1], p[2], -0.11) * rz(k)), c(70, 46, 18) }) end
			end
			for _, q in { 1, -1 } do -- rails beside the slot
				table.insert(t, { G.move(G.cube(0.12, 6.2, 0.2), CF(q * 4.6, 15.1, -0.04)), EDGE })
				for k = 0, 3 do table.insert(t, { G.move(G.cube(0.95, 0.12, 0.18), CF(q * 5.1, 12.4 + k * 1.75, -0.04)), EDGE }) end
			end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, 0, -F + 0.02) })
		-- sides: socket and volume wheel on the left, switch on the right
		b:mesh("grape.socket", function() return tint({ { plate(outline(1.6, 2.4, 0.3, 0, 4), 0.12, 0.05), POST }, { plate(outline(1.1, 1.8, 0.16, 0, 3), 0.17), c(40, 36, 34) }, { G.move(plate(outline(0.36, 1.2, 0.08, 0, 2), 0.05), CF(0, 0, 0.16)), c(150, 144, 130) }, { G.move(G.frame(outline(1.4, 2.5, 0.3, 0, 4), outline(1.1, 2.2, 0.16, 0, 4), 0.12), CF(0, -3.05, 0)), POST } }) end, ALL, "Smooth", { at = CF(-W / 2, 14.7, 0.35) * ry(-90) })
		b:sh("knurl", -W / 2 + 0.86, 11.2, 0.35, 2.0, 0.9, 2.0, c(40, 37, 34), "Smooth", { turn = rx(90) })
		b:mesh("grape.switch", function() local t = { { plate(outline(1.5, 2.7, 0.3, 0, 4), 0.1, 0.04), POST }, { G.move(plate(outline(1.0, 1.4, 0.16, 0, 3), 0.34, 0.06), CF(0, 0.35, 0)), KEY } }; for i = -2, 2 do table.insert(t, { G.move(G.cube(0.9, 0.1, 0.1), CF(0, 0.35 + i * 0.22, 0.36)), c(74, 70, 64) }) end; return tint(t) end, ALL, "Smooth", { at = CF(W / 2, 13.4, 0.35) * ry(90) })
	end)

	---------------------------------------------------------------- GAME & CLOCK: opens like a powder box, two screens, 1982
	Items.add("gameandclock", { name = "Game & Clock", family = "Handheld games", level = "Epic", yaw = -16 }, function(s)
		plain = s.rec ~= nil
		local W, L, T, IN = 20, 12.6, 2.1, 0.46 -- width, length and thickness of one half, width of its rim
		local hinges = s:check("count", 2, 1)
		local CASE = s:check("color", c(200, 86, 40), c(232, 172, 20))
		local label = s:check("label", "GAME & CLOCK", "GAME & CLOK")
		local off = s:check("seams", 0, 1.25)
		local real = CASE == c(200, 86, 40)
		local tag = real and "" or "yellow" -- shapes that carry the case color inside
		local SHADE, LINE = real and c(140, 54, 26) or c(176, 122, 10), real and c(208, 104, 58) or c(240, 190, 62)
		local PANEL, STUD = real and c(204, 92, 56) or c(236, 180, 44), real and c(212, 94, 46) or c(244, 184, 30)
		local PLATE, SILVER, KEY, FACE = c(136, 110, 91), c(160, 150, 138), c(32, 28, 23), c(214, 206, 190)
		local LCD, PALE, INKY, RUST, ROSE, FAR = c(116, 116, 100), c(104, 103, 88), c(34, 32, 30), c(108, 42, 32), c(132, 92, 78), c(98, 108, 100)
		local down = 60 -- how far the lower half is tilted out of the upright
		local hinge = CF(0, 8.78, -4.6)
		-- both halves keep 0.45 distance from the axis, the rolls and the ribbon lie free between them
		local a = s:turn(hinge * rx(-down) * CF(0, -0.45, 0)) -- lower half: x right, y up to the hinge (y = 0), the front looks towards +Z. It goes down to y = -L
		local X0, X1 = 5.4, off > 0 and 6.53 or 5.4 -- lines between the middle and the side fields. The wrong screen pushes the right one away
		-- slim stand: a foot, a ridge under the front edge, a post under the hinge. The underside stays free
		s:mesh("clock.foot", function() return G.move(slab(function(d) return outline(12, 9.2, 1.1, d) end, { { 0, 0.12 }, { 0.14, 0 }, { 0.5, 0 }, { 0.66, 0.16 } }), CF(0, 0, 0.2) * rx(-90)) end, NIGHT, "Stud", { crease = 50 })
		s:box(0, 0.6, 4.2, 9.4, 0.62, 0.5, NIGHT, "Stud", { bump = 0.5 })
		s:mesh("clock.post", function()
			local function under(z) return 8.78 - 0.5 * (z + 5.65) / 0.866 - 1.8 end -- height of the underside
			return G.move(G.extrude({ { -4.1, 0.6 }, { -4.1, under(-4.1) }, { -2.3, under(-2.3) }, { -1.5, 0.6 } }, 4.6, { bevel = 0.1 }), ry(-90))
		end, NIGHT, "Stud", { crease = 30 })

		local function rect(x0, y0, x1, y1, r) local t = outline(x1 - x0, y1 - y0, r or 0.04, 0, 3); for _, p in t do p[1] += (x0 + x1) / 2; p[2] += (y0 + y1) / 2 end; return t end
		local function layer(outer, hole) return hole and G.move(G.frame(outer, hole, 0.36), CF(0, 0, -0.18)) or G.move(plate(outer, 0.34), CF(0, 0, -0.34)) end -- a piece of the front, 0.34 thick
		-- one half of the case, a tray with a slanted edge outside. y0 = lower edge
		local function half(q, y0, x1)
			q:mesh("clock.half", function() return slab(function(d) return outline(W, L, 0.55, d, 4) end, { { -T, 0.85 }, { -T + 0.55, 0 }, { -0.14, 0 }, { 0, 0.14 }, { 0, IN }, { -0.34, IN + 0.01 } }) end, CASE, plain and "Stud" or "Smooth", { at = CF(0, y0 + L / 2, 0), crease = 35 })
			q:mesh(x1 > X0 and "clock.linesfake" or "clock.lines", function() -- the raised lines along the edge and between the three fields
				local t = { G.frame(outline(W - 0.7, L - 0.7, 0.3, 0, 3), outline(W - 1.04, L - 1.04, 0.2, 0, 3), 0.2) }
				for _, x in { -X0, x1 } do table.insert(t, G.move(G.cube(0.15, L - 1.0, 0.2), CF(x, 0, 0))) end
				return G.join(table.unpack(t))
			end, LINE, "Smooth", { at = CF(0, y0 + L / 2, 0.02) })
		end
		local function screen(q, x, y) -- raised rim, black inner edge, the gray glass lies deep. Gives back the place of the picture
			q:mesh("clock.rim", function() return G.frame(outline(10.0, 6.8, 0.42, 0, 4), outline(9.5, 6.3, 0.2, 0, 4), 0.3, { bevel = 0.1 }) end, CASE, "Smooth", { at = CF(x, y, 0.06) })
			q:mesh("clock.screenedge", function() return G.frame(outline(9.54, 6.34, 0.2, 0, 3), outline(9.24, 6.04, 0.1, 0, 3), 0.42) end, KEY, "Smooth", { at = CF(x, y, -0.12) })
			q:part(CF(x, y, -0.3), 9.4, 6.2, 0.12, LCD, "Smooth")
			return CF(x, y, -0.24)
		end
		local function pill(q, y, w, h, edge) -- black name plate
			q:mesh("clock.pill" .. w .. tag, function() return tint({ { plate(outline(w, h, h / 2 - 0.02, 0, 6), 0.1, 0.04), edge }, { plate(outline(w - 0.24, h - 0.24, h / 2 - 0.14, 0, 6), 0.15, 0.03), KEY } }) end, ALL, "Smooth", { at = CF(0, y, 0) })
		end
		local function screw(t, x, y, z) -- silver screw in a round hole
			table.insert(t, { G.move(knob(0.5, 0.05, few(18, 8)), CF(x, y, z)), SHADE }); table.insert(t, { G.move(knob(0.34, 0.1, few(14, 8)), CF(x, y, z)), c(168, 158, 142) })
			for _, r in { 35, 125 } do table.insert(t, { G.move(G.cube(0.5, 0.1, 0.04), CF(x, y, z + 0.1) * rz(r)), KEY }) end
		end
		local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis
		local function edges(t, y0) -- one row of studs around the outer sides. far = the free end
			for i = 0, 11 do for k = -1, 1, 2 do table.insert(t, { V(k * W / 2, y0 + 0.8 + i, -0.85), X * k, Y }) end end
			local far = y0 < 0 and y0 or y0 + L
			for i = 1, 9 do for k = -1, 1, 2 do table.insert(t, { V(k * (i + 0.5), far, -0.85), y0 < 0 and -Y or Y, X }) end end
		end
		-- badge: a clock face with ghost eyes. On the lid only its black outline
		local function badge(q, at, bare)
			q:mesh(bare and "clock.badgelid" or "clock.badge", function()
				local t = { { G.move(G.extrude(G.circle(0.8, few(24, 12)), 0.05), CF(0, 0, 0.09)), KEY }, { G.move(G.extrude(G.circle(0.66, few(24, 12)), 0.05), CF(0, 0, 0.12)), FACE },
					{ G.move(tile(-0.37, 0.04, -0.13, 0.4, 0.03), CF(0, 0, 0.145)), KEY }, { G.move(tile(0.13, 0.04, 0.37, 0.4, 0.03), CF(0, 0, 0.145)), KEY }, { G.move(band({ { 0, -0.1 }, { 0, -0.38 }, { 0.28, -0.38 } }, 0.11, 0.03), CF(0, 0, 0.145)), KEY } }
				if bare then table.insert(t, { G.frame(outline(2.36, 2.0, 0.22, 0, 3), outline(2.24, 1.88, 0.16, 0, 3), 0.08), KEY })
				else table.insert(t, { plate(outline(2.3, 1.94, 0.2, 0, 3), 0.08, 0.03), SILVER }) end
				return tint(t)
			end, ALL, "Smooth", { at = at })
		end

		---- lower half
		half(a, -L, X0)
		a:mesh("clock.frontlow", function()
			local t = { layer(rect(-X0, -L + IN, X0, -IN), rect(-4.75, -8.8, 4.75, -2.5, 0.2)) }
			for _, q in { 1, -1 } do table.insert(t, layer(rect(q == 1 and X0 or -W / 2 + IN, -L + IN, q == 1 and W / 2 - IN or -X0, -IN))) end
			table.insert(t, G.move(G.cube(9.3, 0.13, 0.16), CF(0, -1.78, 0))) -- fine ridge above the screen
			return G.join(table.unpack(t))
		end, CASE, plain and "Stud" or "Smooth")
		local low = screen(a, 0, -5.65)
		local FX = 7.49 -- middle of the side fields
		pill(a, -10.66, 5.9, 1.12, SILVER)
		a:text(CF(0, -10.66, 0.18), 5.1, 0.84, label, { color = FACE, stroke = false, pad = 0, font = THICK })
		a:mesh("clock.labels" .. tag, function() -- one sheet on every side: orange above, brushed metal with a thin red line below
			local t = {}
			for _, x in { -FX, FX } do
				table.insert(t, { plate(rect(x - 1.94, -12.0, x + 1.94, -0.62, 0.12), 0.03), SHADE }); table.insert(t, { plate(rect(x - 1.87, -5.75, x + 1.87, -0.69, 0.08), 0.06), PANEL })
				table.insert(t, { plate(rect(x - 1.87, -11.93, x + 1.87, -5.8, 0.08), 0.06), PLATE })
				table.insert(t, { G.move(G.frame(rect(x - 1.68, -11.72, x + 1.68, -6.0, 0.06), rect(x - 1.6, -11.64, x + 1.6, -6.08, 0.05), 0.04), CF(0, 0, 0.06)), c(150, 66, 44) })
			end
			return tint(t)
		end, ALL, "Smooth")
		a:mesh("clock.padrim" .. tag, function() return tint({ { G.frame(plus(3.3, 1.42), plus(3.04, 1.16), 0.34), CASE }, { plate(plus(3.06, 1.18), 0.08), c(44, 32, 24) } }) end, ALL, "Smooth", { at = CF(-FX, -8.5, 0) })
		local cross = a:limb("Pad", CF(-FX, -8.5, 0.06), "turn y 5 6 shake 0.55")
		cross:mesh("clock.pad", function() return pad(2.86, 1.0, 0.62) end, KEY, "Gloss", { reflect = 0 })
		cross:mesh("clock.paddent", function() local t = { plate(G.circle(0.32, few(14, 8)), 0.65) }; for i = 0, 3 do table.insert(t, G.move(G.frame(G.poly(3, 0.3, 90), G.poly(3, 0.18, 90), 0.05), rz(90 * i) * CF(0, 1.02, 0.62))) end; return G.join(table.unpack(t)) end, c(66, 61, 54), "Smooth")
		a:text(CF(-FX, -11.02, 0.1), 2.6, 0.5, "MOVE", { color = KEY, stroke = false, pad = 0, font = MONO })
		a:mesh("clock.jumprim", function() return G.move(G.lathe({ { 0.8, 0 }, { 1.0, 0 }, { 0.96, 0.15 }, { 0.84, 0.17 } }, { n = few(28, 12), closed = true }), rx(90)) end, CASE, "Smooth", { at = CF(FX, -8.7, 0.04) })
		a:limb("Jump", CF(FX, -8.7, 0.06), "slide z -0.22 4 pulse 0.2"):mesh("clock.jump", function() return knob(0.8, 0.62, 24) end, KEY, "Gloss", { reflect = 0 })
		a:text(CF(FX, -11.02, 0.1), 2.6, 0.5, "JUMP", { color = KEY, stroke = false, pad = 0, font = MONO })
		a:mesh("clock.keys" .. tag, function() -- three black keys in raised ovals, two small silver knobs
			local t = {}
			for i = 0, 2 do
				local y = -1.62 - i * 1.36
				table.insert(t, { G.move(G.frame(outline(1.44, 0.82, 0.4, 0, 5), outline(1.2, 0.58, 0.28, 0, 5), 0.16), CF(7.1, y, 0.05)), CASE }); table.insert(t, { G.move(plate(outline(1.22, 0.6, 0.29, 0, 5), 0.08), CF(7.1, y, 0)), c(44, 32, 24) })
				table.insert(t, { G.move(plate(outline(1.06, 0.46, 0.22, 0, 5), 0.27, 0.08), CF(7.1, y, 0)), KEY })
			end
			for i = 0, 1 do table.insert(t, { G.move(knob(0.24, 0.1, 10), CF(8.72, -2.26 - i * 1.36, 0)), c(66, 40, 28) }); table.insert(t, { G.move(knob(0.16, 0.18, 10), CF(8.72, -2.26 - i * 1.36, 0)), c(176, 168, 154) }) end
			return tint(t)
		end, ALL, "Smooth")
		if not plain then
			a:mesh("clock.words", function() -- small prints
				local INK2, t = c(74, 34, 20), {}
				local function word(str, x, y, h) table.insert(t, { G.move(letters(str, h, { bold = 0.95, gap = 0.8, color = INK2, depth = 0.03 }), CF(x, y, 0.06)), INK2 }) end
				word("GAME A", 7.1, -2.2, 0.26); word("GAME B", 7.1, -3.56, 0.26); word("TIME", 7.1, -4.92, 0.26); word("START", FX, -6.95, 0.34)
				table.insert(t, { G.move(G.frame(outline(1.86, 0.66, 0.06, 0, 2), outline(1.74, 0.54, 0.04, 0, 2), 0.05), CF(FX, -6.95, 0.07)), INK2 })
				return tint(t)
			end, ALL, "Smooth")
		end
		badge(a, CF(-FX, -2.55, 0.05))
		-- closing tab in front
		a:mesh("clock.tab", function() return G.join(G.cube(2.0, 0.46, 0.8), G.move(G.cube(1.5, 0.3, 0.3), CF(0, 0.02, 0.45))) end, CASE, "Smooth", { at = CF(0, -L - 0.12, -0.8) })
		-- underside: screws, number behind a little window, battery door with an arrow
		local below = a:turn(CF(0, -L / 2, -T) * ry(180))
		below:mesh("clock.below" .. tag, function()
			local t = {}
			for _, p in { { -5.6, 4.7 }, { 5.4, 4.7 }, { -5.8, -4.3 }, { 5.8, -4.3 }, { 0, -4.6 } } do screw(t, p[1], p[2], 0) end
			table.insert(t, { G.frame(outline(17.9, 10.5, 0.3, 0, 3), outline(17.66, 10.26, 0.2, 0, 3), 0.12), LINE })
			table.insert(t, { G.move(G.frame(outline(2.7, 5.0, 0.12, 0, 3), outline(2.52, 4.82, 0.08, 0, 3), 0.1), CF(7.35, 2.2, 0)), SHADE }); table.insert(t, { G.move(plate(outline(2.52, 4.82, 0.08, 0, 3), 0.05), CF(7.35, 2.2, 0)), PANEL })
			table.insert(t, { G.move(plate({ { 0.5, 0 }, { 0.1, 0.52 }, { -0.6, 0.52 }, { -0.6, -0.52 }, { 0.1, -0.52 } }, 0.1), CF(6.95, 2.2, 0)), CASE }); for i = 0, 3 do table.insert(t, { G.move(G.cube(0.07, 0.8, 0.1), CF(6.5 + i * 0.18, 2.2, 0.1)), SHADE }) end
			table.insert(t, { G.move(G.frame(outline(4.3, 0.95, 0.08, 0, 2), outline(4.1, 0.75, 0.05, 0, 2), 0.12), CF(2.9, 0.6, 0)), SHADE }); table.insert(t, { G.move(plate(outline(4.1, 0.75, 0.05, 0, 2), 0.03), CF(2.9, 0.6, 0)), c(196, 190, 178) })
			table.insert(t, { G.move(letters("4O5OO11O", 0.5, { bold = 0.8, gap = 1.6, color = c(40, 44, 92), depth = 0.03 }), CF(2.9, 0.6, 0.03)), c(40, 44, 92) })
			table.insert(t, { G.move(G.frame(outline(0.62, 0.62, 0.05, 0, 2), outline(0.48, 0.48, 0.03, 0, 2), 0.1), CF(-4.3, 0.5, 0)), SHADE })
			return tint(t)
		end, ALL, "Smooth")

		---- hinge: two rolls, each made of two pieces, with a pin. Between them a striped ribbon
		local mid = hinge * rx(-34)
		s:part(mid * CF(0, 0, -0.68), 11.0, 1.4, 0.3, SHADE, "Smooth")
		s:mesh("clock.ribbon", function()
			local t, n = { { G.move(G.cube(0.8, 0.8, 0.3), CF(-4.75, 0, 0)), c(196, 188, 174) }, { G.move(G.cube(0.8, 0.8, 0.3), CF(4.75, 0, 0)), c(196, 188, 174) } }, few(33, 15)
			for i = 0, n - 1 do table.insert(t, { G.move(G.cube(8.7 / n, 0.8, 0.3), CF(-4.35 + 8.7 * (i + 0.5) / n, 0, 0)), i % 2 == 0 and c(82, 88, 90) or c(196, 188, 174) }) end
			return tint(t)
		end, ALL, "Smooth", { at = mid * CF(0, 0, -0.36) })
		for i = 1, hinges do
			local q = i == 1 and -1 or 1
			s:mesh("clock.roll", function() return G.move(G.join(G.lathe({ { 0.62, -2.2 }, { 0.72, -2.08 }, { 0.72, -0.06 }, { 0.64, 0 }, { 0.64, 0.03 }, { 0.72, 0.09 }, { 0.72, 2.08 }, { 0.62, 2.2 } }, { n = few(20, 10) }), G.lathe({ { 0.24, -2.75 }, { 0.24, 0 } }, { n = few(10, 6) })), rz(90)) end, CASE, "Smooth", { at = hinge * CF(q * 7.72, 0, -0.16) * ry(q == 1 and 180 or 0) })
		end

		---- upper half: closes a little and opens again
		local u = s:limb("Lid", hinge * rx(-9), "turn x 9 7 up"):turn(CF(0, 0.45, 0))
		half(u, 0, X1)
		local SY, name = 6.05, off > 0 and "fake" or ""
		local sides = { { -W / 2 + IN, -X0, -FX, 1.65 }, { X1, W / 2 - IN, off > 0 and 8.02 or FX, off > 0 and 1.12 or 1.65 } } -- left and right field: edges, middle, half width of the hollow
		u:mesh("clock.frontup" .. name, function()
			local t = { layer(rect(-X0, IN, X1, L - IN), rect(off - 4.75, SY - 3.15, off + 4.75, SY + 3.15, 0.2)) }
			for _, q in sides do
				table.insert(t, layer(rect(q[1], IN, q[2], L - IN), rect(q[3] - q[4], 6.3, q[3] + q[4], 11.7, 0.1)))
			end
			return G.join(table.unpack(t))
		end, CASE, plain and "Stud" or "Smooth")
		u:mesh("clock.hollow" .. name .. tag, function() local t = {}; for _, q in sides do
			local x0, x1 = q[3] - q[4], q[3] + q[4]
			for i, k in real and { c(176, 70, 31), c(158, 61, 27), c(142, 53, 24) } or { c(212, 154, 16), c(194, 138, 14), c(178, 124, 12) } do table.insert(t, { G.move(plate(i == 1 and rect(x0 - 0.05, 6.25, x1 + 0.05, 11.75) or rect(x0 - 0.05, 11.75 - 1.05 / i, x1 + 0.05, 11.76), 0.02 + i * 0.02), CF(0, 0, -0.35)), k }) end -- the wall above throws its shadow
			table.insert(t, { G.move(G.frame(rect(x0 - 0.26, 0.64, x1 + 0.26, 11.96, 0.14), rect(x0 - 0.1, 0.8, x1 + 0.1, 11.8, 0.08), 0.24), CF(0, 0, 0.01)), LINE }) -- double line around the field, like a picture frame
			table.insert(t, { G.move(G.frame(rect(x0 - 0.1, 0.8, x1 + 0.1, 11.8, 0.08), rect(x0 - 0.02, 0.88, x1 + 0.02, 11.72, 0.05), 0.04), CF(0, 0, 0.01)), SHADE }); table.insert(t, { G.move(G.cube(x1 - x0, 0.1, 0.06), CF((x0 + x1) / 2, 6.24, 0.01)), LINE })
		end; return tint(t) end, ALL, "Smooth")
		local top = screen(u, off, SY)
		pill(u, 11.05, 5.2, 1.04, SHADE)
		u:text(CF(0, 11.05, 0.18), 4.6, 0.8, label, { color = FACE, stroke = false, pad = 0, font = THICK })
		u:mesh("clock.screws" .. name .. tag, function() local t = {}; for _, p in { { -4.55, 10.78 }, { 4.55, 10.78 }, { -FX, 2.02 }, { sides[2][3], 2.02 } } do screw(t, p[1], p[2], 0) end; return tint(t) end, ALL, "Smooth")
		u:mesh("clock.hook", function() return G.join(G.cube(2.1, 0.7, 0.5), G.move(G.cube(2.1, 0.3, 0.7), CF(0, 0.22, 0.4)), G.move(G.cube(1.5, 0.22, 0.2), CF(0, 0.05, 0.68))) end, CASE, "Smooth", { at = CF(0, L + 0.24, -0.6) })
		-- outside: brushed silver lid with four soft bands, black name plate, thin line
		u:mesh("clock.lid", function()
			local t, n = {}, plain and 16 or 64
			for i = 0, n - 1 do -- brightness measured on the photo: a sharp bright line, darker below it, then slowly brighter again
				local k = (i + 0.5) / n
				local p = (k * 3.93 + 0.46) % 1
				local g = p < 0.45 and 1 - 0.38 * p / 0.45 or p < 0.85 and 0.62 + 0.14 * (p - 0.45) / 0.4 or 0.76 + 0.24 * (p - 0.85) / 0.15
				table.insert(t, { G.move(G.cube(18.3, 10.9 / n, 0.2), CF(0, 5.45 - 10.9 * k, 0)), Color3.new(0.92 * g, 0.86 * g, 0.76 * g) })
			end
			return tint(t)
		end, ALL, "Smooth", { at = CF(0, L / 2, -T + 0.05) })
		local back = u:turn(CF(0, L / 2, -T - 0.05) * ry(180))
		pill(back, 0.1, 9.4, 1.5, KEY)
		back:text(CF(0, 0.1, 0.18), 8.4, 1.26, label, { color = FACE, stroke = false, pad = 0, font = THICK })
		badge(back, CF(-7.4, 3.6, 0), true)
		back:mesh("clock.lidline", function() return G.join(G.move(G.cube(11.8, 0.11, 0.06), CF(-3.2, -3.9, 0)), G.move(G.cube(1.15, 0.11, 0.06), CF(8.5, -3.9, 0)), G.move(G.frame(outline(5.0, 1.0, 0.49, 0, 6), outline(4.78, 0.78, 0.38, 0, 6), 0.06), CF(5.35, -3.9, 0))) end, KEY, "Smooth")
		back:text(CF(5.35, -3.9, 0.03), 4.1, 0.56, "TWO SCREENS", { color = KEY, stroke = false, pad = 0, font = HEAVY })

		---- whole studs, only where there is room for them
		if not plain then
			a:mesh("clock.studslow", function()
				local t = {}
				edges(t, -L)
				for _, q in { { -0.95, 0 }, { -9.6, 0 }, { -10.66, 3 }, { -11.7, 0 } } do for i = q[2], 4 do for k = -1, 1, 2 do table.insert(t, { V(k * (i + 0.5), q[1], 0), Z, X }) end end end
				for _, y in { -4.2, -5.16 } do for i = -1, 1 do table.insert(t, { V(-FX + i, y, 0.05), Z, X }) end end
				for iy = 0, 9 do for ix = -8, 7 do -- underside, x as seen from the front
					local x, y = ix + 0.5, -1.8 - iy
					local bx, by = -x, y + L / 2 -- as seen from below
					local free = abs(bx) < 8.3 and not (bx > 5.6 and by > -0.7) and not (bx > 0.4 and bx < 5.4 and abs(by - 0.6) < 0.85) and not (abs(bx + 4.3) < 0.7 and abs(by - 0.5) < 0.7)
					for _, p in { { -5.6, 4.7 }, { 5.4, 4.7 }, { -5.8, -4.3 }, { 5.8, -4.3 }, { 0, -4.6 } } do if (bx - p[1]) ^ 2 + (by - p[2]) ^ 2 < 0.95 ^ 2 then free = false end end
					if free then table.insert(t, { V(x, y, -T), -Z, X }) end
				end end
				return studs(t, 0.66, 0.1)
			end, STUD, "Smooth")
			u:mesh("clock.studsup" .. name, function()
				local t = {}
				edges(t, 0)
				for _, q in { { 0.98, 0 }, { 2.02, 0 }, { 10.0, 0 }, { 11.05, 3 } } do for i = q[2], q[2] == 3 and 3 or 4 do for k = -1, 1, 2 do table.insert(t, { V(k * (i + 0.5), q[1], 0), Z, X }) end end end
				for _, q in sides do for i = 0, 4 do for k = -1, 1 do
					if not (k == 0 and i == 1) and not (q[4] < 1.5 and k == 0) then table.insert(t, { V(q[3] + k * (q[4] < 1.5 and 0.72 or 1.06), 1.0 + 1.03 * i, 0), Z, X }) end
				end end end
				return studs(t, 0.66, 0.1)
			end, STUD, "Smooth")
		end

		---- the game: a ghost carries a star up the ladder, in four jumps without a smooth way, like the real one
		local px = 0.24 -- pictures are 36 x 23 dots
		-- small people of the game: our ghost lifts its star with both arms
		local CARRY = { "....X....", "..XXXXX..", "...X.X...", ".........", "X..XXX..X", "X.XXXXX.X", ".XX.X.XX.", "..XXXXX..", "..XXXXX..", "..XXXXX..", "..X.X.X.." }
		local function field(fn) local rows = {}; for y = 1, 23 do local t = {}; for x = 1, 36 do t[x] = fn(x, y) or "." end; rows[y] = table.concat(t) end; return rows end
		local function girder(x, y, top) if y == top or y == top + 2 then return "r" elseif y == top + 1 then return x % 3 == 0 and "r" or "o" end end
		local function ladder(x, y) if x == 6 or x == 10 or x > 6 and x < 10 and y % 3 == 0 then return "r" end end
		a:mesh("clock.level1", function()
			return pix(field(function(x, y)
				if y >= 21 then return girder(x, y, 21) end
				if x >= 6 and x <= 10 then return ladder(x, y) end
				if y >= 6 and y <= 8 and x >= 14 then return girder(x, y, 6) end -- hangs on two ropes
				if y < 6 and (x == 18 or x == 32) then return "o" end
				for _, k in { 23, 27 } do if y == 3 and x == k or y == 4 and abs(x - k) <= 1 or y == 5 and abs(x - k) == 1 then return "r" end end -- two more stars wait up there
			end), { r = RUST, o = ROSE }, px, 0.03)
		end, ALL, "Smooth", { at = low })
		u:mesh("clock.level2", function()
			local MOON = { "..XXX..", ".XXX...", "XXX....", "XXX....", "XXX....", "XXXX...", ".XXXX.X", "..XXXXX", "...XXX." }
			local roofs = { 17, 17, 16, 16, 16, 18, 18, 15, 15, 15, 17, 17, 17, 18 } -- houses far away
			return pix(field(function(x, y)
				if y >= 21 and x >= 13 then return girder(x, y, 21) end
				if y >= 12 and x >= 6 and x <= 10 then return ladder(x, y) end
				if y >= 12 and y <= 14 and x >= 12 and x <= 26 then return girder(x, y, 12) end
				if x >= 29 and x <= 35 and y >= 9 and y <= 17 and string.sub(MOON[y - 8], x - 28, x - 28) == "X" then return "o" end
				local r = roofs[x - 12]
				if r and y >= r and y < 21 then return (x % 3 == 0 and y % 2 == 0) and "." or "f" end
			end), { r = RUST, o = ROSE, f = FAR }, px, 0.03)
		end, ALL, "Smooth", { at = top })
		local places = { { a, low, 24, 15 }, { a, low, 8, 10 }, { u, top, 8, 17 }, { u, top, 14, 6 } }
		for i, q in places do
			local at = q[2] * CF((q[3] - 18.5) * px, (12 - q[4]) * px, 0)
			q[1]:mesh("clock.shade", function() return pix(CARRY, { X = PALE }, px, 0.02) end, ALL, "Smooth", { at = at })
			q[1]:limb("Ghost" .. i, nil, "frame " .. i .. " 4 3.6"):mesh("clock.ghost", function() return pix(CARRY, { X = INKY }, px, 0.07) end, ALL, "Smooth", { at = at })
		end
		-- the time, its dots blink every second
		local DIGIT = { ["1"] = { "..X", "..X", "..X", "..X", "..X" }, ["2"] = { "XXX", "..X", "XXX", "X..", "XXX" }, ["4"] = { "X.X", "X.X", "XXX", "..X", "..X" }, ["5"] = { "XXX", "X..", "XXX", "..X", "XXX" } }
		local clock = top * CF((27 - 18.5) * px, (12 - 4) * px, 0)
		u:mesh("clock.time", function()
			local rows = {}
			for y = 1, 5 do rows[y] = DIGIT["1"][y] .. "." .. DIGIT["2"][y] .. "..." .. DIGIT["4"][y] .. "." .. DIGIT["5"][y] end
			return pix(rows, { X = INKY }, px, 0.05)
		end, ALL, "Smooth", { at = clock })
		u:limb("Dots", nil, "frame 1 2 1"):mesh("clock.dots", function() return pix({ "X", ".", "X" }, { X = INKY }, px, 0.05) end, ALL, "Smooth", { at = clock })
	end)
end
