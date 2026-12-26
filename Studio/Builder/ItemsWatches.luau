--[[ REAL OR FAKE - the watches. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	All of them stand upright on a small wooden foot, the strap is closed around a cushion, like in a shop window. ]]
return function(Items: any)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
	local STEEL, STEEL_L, STEEL_D = c(142, 147, 156), c(172, 177, 185), c(104, 109, 120)
	local WALNUT, CREAM = c(116, 72, 46), c(238, 226, 206)

	-- the way a closed strap goes: from the upper lugs over the back to the lower lugs. a = half height, b = half depth, zc = middle, y0 = where the lugs end
	-- fn(place, i, n) with place = CFrame: x = across, y = along the strap, z = outwards
	local function strap(a, b, zc, y0, n, fn)
		local pts, e = {}, 2 / 2.5
		local function pow(v) return math.sign(v) * math.abs(v) ^ e end
		for i = 0, 720 do local q = 2 * pi * i / 720; table.insert(pts, V(0, pow(sin(q)) * a, zc + pow(cos(q)) * b)) end
		local list, len = {}, 0
		for i = 1, #pts do
			local p = pts[i]
			if not (p.Z > zc and math.abs(p.Y) < y0) then
				if #list > 0 then len += (p - list[#list][1]).Magnitude end
				table.insert(list, { p, len })
			end
		end
		local k = 1
		for i = 1, n do
			local at = len * (i - 0.5) / n
			while k < #list - 1 and list[k + 1][2] < at do k += 1 end
			local p, q = list[k], list[k + 1]
			local pos = p[1]:Lerp(q[1], (at - p[2]) / math.max(q[2] - p[2], 1e-6))
			local t = (list[math.min(k + 3, #list)][1] - list[math.max(k - 2, 1)][1]).Unit
			fn(CFrame.fromMatrix(pos, Vector3.xAxis, t, Vector3.xAxis:Cross(t)), i, n)
		end
		return len
	end
	local function foot(s, w, d) s:sh("soft", 0, 0, 0, w, 1.6, d, WALNUT, "Stud") end -- the wooden stand

	------------------------------------------------------------------------------------------------ more tools
	local max, min, abs, sqrt = math.max, math.min, math.abs, math.sqrt
	local function lerp(a, b, k) return a + (b - a) * k end
	local function face(name, weight) return Font.new("rbxasset://fonts/families/" .. name .. ".json", weight or Enum.FontWeight.Bold) end

	-- a flat line with thickness, for letters and marks: w = width, d = depth, z = 0 is its middle plane
	local function line(pts, w, d, closed)
		local n, A, B = #pts, {}, {}
		local function dir(u, v) local x, y = v[1] - u[1], v[2] - u[2]; local l = sqrt(x * x + y * y); return x / l, y / l end
		for i, p in pts do
			local a, b = pts[i - 1] or closed and pts[n], pts[i + 1] or closed and pts[1]
			local x1, y1, x2, y2
			if a then x1, y1 = dir(a, p) end
			if b then x2, y2 = dir(p, b) end
			x1, y1, x2, y2 = x1 or x2, y1 or y2, x2 or x1, y2 or y1
			local nx, ny = -y1 - y2, x1 + x2
			local l = sqrt(nx * nx + ny * ny)
			nx, ny = nx / l, ny / l
			local k = w / 2 / max(0.45, ny * x1 - nx * y1)
			A[i], B[i] = { p[1] + nx * k, p[2] + ny * k }, { p[1] - nx * k, p[2] - ny * k }
		end
		if closed then return G.frame(A, B, d) end
		for i = n, 1, -1 do table.insert(A, B[i]) end
		return G.extrude(A, d)
	end
	-- raised numbers: every digit is one or more lines in a box of 1 x 1
	local DIGITS = {
		["0"] = { { closed = true, { 0.5, 0 }, { 0.84, 0.05 }, { 1, 0.25 }, { 1, 0.75 }, { 0.84, 0.95 }, { 0.5, 1 }, { 0.16, 0.95 }, { 0, 0.75 }, { 0, 0.25 }, { 0.16, 0.05 } } },
		["1"] = { { { 0.62, -0.08 }, { 0.62, 1.08 } }, { { 0.12, 0.8 }, { 0.62, 1 } } }, ["|"] = { { { 1.1, -0.08 }, { 1.1, 1.08 } } },
		["2"] = { { { 0, 0.72 }, { 0.06, 0.9 }, { 0.3, 1 }, { 0.72, 1 }, { 0.95, 0.9 }, { 1, 0.72 }, { 0.9, 0.52 }, { 0, 0 }, { 1, 0 } } },
		["3"] = { { { 0, 0.88 }, { 0.26, 1 }, { 0.74, 1 }, { 0.97, 0.87 }, { 0.97, 0.66 }, { 0.72, 0.53 }, { 0.36, 0.53 } }, { { 0.72, 0.53 }, { 1, 0.38 }, { 1, 0.15 }, { 0.74, 0 }, { 0.24, 0 }, { 0, 0.13 } } },
		["4"] = { { { 0.74, 0 }, { 0.74, 1 }, { 0, 0.28 }, { 1, 0.28 } } },
		["5"] = { { { 0.94, 1 }, { 0.14, 1 }, { 0.06, 0.56 }, { 0.3, 0.64 }, { 0.72, 0.62 }, { 1, 0.45 }, { 1, 0.18 }, { 0.74, 0 }, { 0.26, 0 }, { 0, 0.13 } } },
		["6"] = { { { 0.92, 0.9 }, { 0.68, 1 }, { 0.34, 1 }, { 0.08, 0.84 }, { 0, 0.55 }, { 0, 0.2 }, { 0.26, 0 }, { 0.74, 0 }, { 1, 0.18 }, { 1, 0.42 }, { 0.76, 0.6 }, { 0.3, 0.6 }, { 0.02, 0.44 } } },
		["7"] = { { { 0, 1 }, { 1, 1 }, { 0.36, 0 } } },
		["8"] = { { closed = true, { 0.26, 0.53 }, { 0.74, 0.53 }, { 0.95, 0.68 }, { 0.95, 0.86 }, { 0.74, 1 }, { 0.26, 1 }, { 0.05, 0.86 }, { 0.05, 0.68 } }, { closed = true, { 0.26, 0.53 }, { 0, 0.38 }, { 0, 0.15 }, { 0.26, 0 }, { 0.74, 0 }, { 1, 0.15 }, { 1, 0.38 }, { 0.74, 0.53 } } },
		["9"] = { { { 0.08, 0.1 }, { 0.32, 0 }, { 0.66, 0 }, { 0.92, 0.16 }, { 1, 0.45 }, { 1, 0.8 }, { 0.74, 1 }, { 0.26, 1 }, { 0, 0.82 }, { 0, 0.58 }, { 0.24, 0.4 }, { 0.7, 0.4 }, { 0.98, 0.56 } } },
	}
	local function digits(str, h, w, d, wide, gap) -- h = height, w = width of the lines, d = depth, wide = width of a digit / h. Middle = 0, 0
		local W, n, list = h * (wide or 0.55), #str, {}
		gap = gap or h * 0.2
		local x0 = -(n * W + (n - 1) * gap) / 2
		for i = 1, n do
			for _, st in DIGITS[string.sub(str, i, i)] do
				local pts = {}
				for k, p in ipairs(st) do pts[k] = { x0 + (i - 1) * (W + gap) + w / 2 + p[1] * (W - w), -h / 2 + w / 2 + p[2] * (h - w) } end
				table.insert(list, line(pts, w, d, st.closed))
			end
		end
		return G.join(table.unpack(list))
	end
	local function ringZ(profile, n) return G.move(G.lathe(profile, { n = n or 56, closed = true }), rx(90)) end -- a ring that faces the viewer: profile = { { radius, z }, ... }
	local function plateZ(profile, n) return G.move(G.lathe(profile, { n = n or 56 }), rx(90)) end -- the same without a hole
	local function tri3(w, h) return { { -w / 2, h / 2 }, { w / 2, h / 2 }, { 0, -h / 2 } } end -- triangle, tip down

	-- a link that lies across the strap from x0 to x1: l = along the strap, h = thick, r = soft upper edges
	local function link(x0, x1, l, h, r)
		local t = { { -l / 2, -h / 2 }, { l / 2, -h / 2 } }
		for _, p in G.arc(l / 2 - r, h / 2 - r, r, 0, 90, 3) do table.insert(t, p) end
		for _, p in G.arc(-l / 2 + r, h / 2 - r, r, 90, 180, 3) do table.insert(t, p) end
		return G.move(G.extrude(t, x1 - x0, { bevel = 0.09 }), CFrame.fromMatrix(V((x0 + x1) / 2, 0, 0), V(0, 1, 0), V(0, 0, 1), V(1, 0, 0)))
	end
	-- the inside of a closed strap: one dark band, so nobody looks through between the links. w = width (or a function of the way, 0 = at the case, 0.5 = at the back), d = thickness, out = how far outside the middle line
	local function band(a, b, zc, y0, w, d, out)
		local rows = {}
		strap(a, b, zc, y0, 48, function(at, i, n) local h = (type(w) == "function" and w(min(i, n + 1 - i) / n) or w) / 2; table.insert(rows, { at * V(-h, 0, out - d / 2), at * V(h, 0, out - d / 2), at * V(h, 0, out + d / 2), at * V(-h, 0, out + d / 2) }) end)
		return G.loft(rows)
	end
	-- one stretch of a case: rows from bottom to top { y, left, right, front, back }, corners cut by b
	local function stretch(rows, b)
		local t = {}
		for i, q in rows do local y, l, r, f, k = q[1], q[2], q[3], q[4], q[5]; t[i] = { V(l, y, k), V(r, y, k), V(r, y, f - b), V(r - b, y, f), V(l + b, y, f), V(l, y, f - b) } end
		return G.loft(t)
	end
	-- the polished line on a cut corner of such a stretch: side = 1 right edge, -1 left edge
	local function shineEdge(rows, b, side)
		local t, e = {}, 0.05
		for i, q in rows do
			local y, x, f = q[1], side > 0 and q[3] or q[2], q[4]
			t[i] = { V(x + side * e, y, f - b - 0.06), V(x + side * e, y, f - b + e), V(x - side * (b - e), y, f + e), V(x - side * (b + 0.06), y, f + e), V(x - side * (b + 0.06), y, f - 0.12), V(x - side * 0.12, y, f - b - 0.06) }
		end
		return G.loft(t)
	end
	-- one piece of a surface in its own frame, so its studs lie straight on it and none is cut. at(u, v) = point of the surface seen from outside: u to the right, v up, both 0 to 1. us, vs = the steps { 0, 0.5, 1 }
	-- d = how deep it reaches in, better more than 0.22: the light copies are thinned by so much, a thin piece shrinks there and leaves gaps. low, left = where its back starts below and at the sides, under 0 = it reaches under its neighbours
	-- local F, piece = patch(...); s:mesh(name, piece, color, material, { at = F })
	local function patch(at, us, vs, d, low, left)
		local x, y = (at(1, 0.5) - at(0, 0.5)).Unit, at(0.5, 1) - at(0.5, 0)
		local z = x:Cross(y).Unit
		local F = CFrame.fromMatrix((at(0, 0) + at(1, 0) + at(0, 1) + at(1, 1)) / 4, x, z:Cross(x), z)
		low, left = low or 0.08, left or 0.08
		return F, function()
			local rows, home = {}, F:Inverse()
			for i, u in us do
				local t = {}
				for k, v in vs do t[k] = home * at(u, v) end
				for _, v in { 0.92, low } do table.insert(t, home * at(left + (1 - 2 * left) * u, v) - V(0, 0, d)) end
				rows[i] = t
			end
			return G.loft(rows)
		end
	end
	-- a ring of n such pieces on a round plate that faces the viewer, every piece carries one whole stud. r0, r1 = from and to this radius, z(r) = height of the plate there, color = one color or a function(x, y), at = where the plate is
	local function studRing(s, name, n, r0, r1, z, color, material, at)
		local F, piece = patch(function(u, v) local a, r = 2 * pi * (u - 0.5) / n, lerp(r0, r1, v); return V(sin(a) * r, cos(a) * r, z(r)) end, { 0, 0.25, 0.5, 0.75, 1 }, { 0, 0.5, 1 }, 0.27, -0.04, s.rec and -0.04) -- its back reaches a little under the others, so nobody looks through between them
		for i = 1, n do
			local a, r = 2 * pi * i / n, (r0 + r1) / 2
			s:mesh(name, piece, type(color) == "function" and color(sin(a) * r, cos(a) * r) or color, material, { at = (at or CF()) * rz(-360 * i / n) * F })
		end
	end
	-- hand of a watch: half widths { { y, w }, ... } from the tail to the tip. The left half is bright, the right half dark, like a folded blade
	local function blade(sub, name, prof, thick, light, dark, z)
		for side, col in { [-1] = light, [1] = dark } do
			sub:mesh(name .. (side < 0 and ".l" or ".r"), function()
				local t = { { 0, prof[1][1] } }
				for _, q in prof do if q[2] > 0 then table.insert(t, { side * q[2], q[1] }) end end
				table.insert(t, { 0, prof[#prof][1] })
				return G.extrude(t, thick)
			end, col, "Chrome", { at = CF(0, 0, z or 0) })
		end
	end

	--[=[ paints a finished shape: fn(point, normal) = brightness or a Color3, the color of the part is multiplied with it. Every triangle gets its own tone.
		Polished metal lives from light and dark fields, a single color looks like plastic. The light shelf copy keeps the paint ]=]
	local function paint(m, fn, crease)
		local v, f, corner = require(script.Parent.Shapes).prepare(m, crease or 38)
		local color = {}
		local function step(x) return math.clamp(math.floor(x * 40 + 0.5) / 40, 0, 1) end -- few different tones are enough
		local i = 1
		while i <= #f do
			local t, u = f[i], f[i + 1]
			local a, b, d = v[t[1]], v[t[2]], v[t[3]]
			local mid, same = (a + b + d) / 3, 0
			if u then for _, k in u do if k == t[1] or k == t[2] or k == t[3] then same += 1 end end end
			if same == 2 then mid = (mid + (v[u[1]] + v[u[2]] + v[u[3]]) / 3) / 2 end -- two triangles that make one field get one tone
			local k = fn(mid, (b - a):Cross(d - a).Unit)
			color[i] = typeof(k) == "Color3" and Color3.new(step(k.R), step(k.G), step(k.B)) or Color3.new(step(k), step(k), step(k))
			if same == 2 then color[i + 1] = color[i]; i += 1 end
			i += 1
		end
		return { v = v, f = f, n = corner, c = color, raw = true }
	end
	-- the sheen of a turned plate or ring: two bright and two dark fields that lie opposite each other. a = where a bright one is (degrees, 90 = 12 o'clock), n = number of sectors, k = 1 soft, 3 = small bright fields
	local function sheen(p, a, n, k)
		local q = (math.floor(math.deg(math.atan2(p.Y, p.X)) / 360 * n) + 0.5) * 360 / n
		return (0.5 + 0.5 * cos(2 * rad(q - a))) ^ (k or 1)
	end
	local FULL, DIM = Color3.new(1, 1, 1), Color3.new(0.58, 0.54, 0.47) -- the dark fields of silver are a little brown, like in the photos
	local function turned(m, a, dark, crease) return paint(m, function(p) return (dark or DIM):Lerp(FULL, sheen(p, a, 64)) end, crease) end -- a polished ring that faces the viewer
	-- flat pieces that lie on top of each other (wheels, bridges, bars): the front is lit, its cut edges are bright above and dark below, the walls between the pieces lie in the shade
	local function relief(m, front, crease) -- front = tone of the front, a number or function(point)
		return paint(m, function(p, n)
			if n.Z > 0.93 then return type(front) == "function" and front(p) or front or 0.88 end
			local up = (n.Y * 0.86 + n.X * 0.5) / max(sqrt(n.X * n.X + n.Y * n.Y), 1e-6)
			return n.Z > 0.25 and 0.8 + 0.28 * up or 0.46 + 0.14 * up
		end, crease)
	end
	-- what polished metal mirrors in the direction n: 1 = the light above, 0 = the dark where a surface turns away, a little brighter again below. The light comes a little from the right, that is the side the shop shows
	local function shine(n)
		local k = 0.3 * n.X + 0.74 * n.Y + 0.6 * abs(n.Z)
		return k > 0.85 and 1 or k > 0 and 0.12 + 0.88 * (k / 0.85) ^ 1.6 or k > -0.35 and 0.12 + 0.34 * k or 0.5 * (-k - 0.35) / 0.65
	end
	local function polish(m, dark, crease) return paint(m, function(_, n) return (dark or DIM):Lerp(FULL, shine(n)) end, crease) end -- round bars, balls, everything engraved

	------------------------------------------------------------------------------------------------
	local function pair(m) return G.join(m, G.scale(m, -1, 1, 1)) end -- the same piece on the left and on the right
	-- several pieces with their own tones in one shape: { { mesh, brightness or Color3 or function(point, normal), crease }, ... }
	local function mix(list)
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		for _, q in list do
			local m = type(q[2]) == "function" and paint(q[1], q[2], q[3]) or paint(q[1], function() return q[2] end, q[3])
			local first = #out.v
			for _, p in m.v do table.insert(out.v, p) end
			for i, t in m.f do table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, m.n[i]); table.insert(out.c, m.c[i]) end
		end
		return out
	end

	Items.watch = { line = line, digits = digits, ringZ = ringZ, plateZ = plateZ, link = link, strap = strap, blade = blade, paint = paint, sheen = sheen, turned = turned, relief = relief, shine = shine, polish = polish, mix = mix, pair = pair } -- for other families: metal that looks like metal

	------------------------------------------------------------------------------------------------
	-- GRAND SEKAI: steel watch, dial like the waves of a lake at night, golden second hand that glides without ticking
	Items.add("grandsekai", { name = "Grand Sekai", family = "Watches", level = "Epic", yaw = -28 }, function(base)
		local lean = CF(0, 12, 0) * rx(-9) * CF(0, 0, 3.4) -- middle of the dial, leaning back
		local s = base:turn(lean)
		local STEEL, STEEL_L, STEEL_D = c(156, 146, 130), c(206, 197, 182), c(112, 104, 92) -- warm like titanium, the sky makes it cooler
		local LINK, LINK_M, FRAME = c(168, 153, 128), c(174, 159, 133), c(184, 171, 149) -- bracelet: the side links, the middle links, the polished parts around them
		local GOLD, INK, SHADE = c(204, 142, 48), c(20, 20, 26), c(84, 78, 68)
		local SATIN, DARK = Color3.new(0.74, 0.72, 0.68), Color3.new(0.42, 0.39, 0.35) -- the dark fields of brushed and of polished steel
		local blue = s:check("color", true, false)
		local LAKE = blue and c(107, 117, 145) or c(40, 172, 158) -- the crests of the waves, all other tones are darker steps of it
		local NIGHT, SHORE = blue and c(12, 28, 58) or c(6, 62, 68), blue and c(50, 64, 94) or c(14, 100, 100) -- the depth, the ring with the minutes
		base:mesh("sekai.foot", function() return G.move(G.scale(G.super(6, 6, { n = 20 }), 9, 1.6, 13), CF(0, 0.8, 0)) end, WALNUT, "Stud") -- the wooden stand

		-- case, measured in the photo: slim round middle, long lugs that bend down to the wrist and end in a cut corner, a polished edge along the whole side
		local wide = G.curve({ { 0, 6.94 }, { 1.5, 6.9 }, { 2.8, 6.62 }, { 4.2, 6.1 }, { 5.6, 5.52 }, { 7, 4.96 }, { 7.8, 4.62 }, { 8.2, 4.12 } })
		local front = G.curve({ { 0, 2.42 }, { 3.5, 2.38 }, { 5, 2.22 }, { 6.6, 1.86 }, { 8.2, 1.2 } })
		local under = G.curve({ { 0, -0.5 }, { 5, -0.68 }, { 8.2, -1.35 } })
		local BZ, IN = 0.86, 3.92 -- height of the polished edge, inner side of the lugs
		local function bx(y) return 0.46 - 0.2 * math.clamp((abs(y) - 5) / 2.6, 0, 1) - (abs(y) > 8 and 0.14 or 0) end -- width of the polished edge, slimmer towards the tip
		local function fx(y) return IN + 0.05 + 0.21 * (8.16 - y) end -- where the polished facet on the inner side of a lug ends
		local function row(y, l, r) -- cross section at the height y. l above 0 = a lug, it is slanted on the inner side too
			local f, k = front(abs(y)), under(abs(y))
			local e = abs(y) > 7 and 0.07 or 0.03 -- the steel stays a little back, so nothing pokes through the polished edge
			local x, z = l > 0 and fx(y) or l + bx(y) + e, l > 0 and 0.45 * (fx(y) - IN) + 0.02 or BZ
			return { V(l, y, k), V(r, y, k), V(r - e, y, f - BZ), V(r - bx(y) - e, y, f), V(x, y, f), V(l > 0 and l or l + e, y, f - z) }
		end
		s:mesh("sekai.case", function()
			local body, lug = {}, {}
			for _, y in { -5.8, -5, -4.2, -3.4, -2.6, -1.8, -0.9, 0, 0.9, 1.8, 2.6, 3.4, 4.2, 5, 5.8 } do -- with a round hollow, so the dial lies deep and the ring stays flat
				local w, f = wide(abs(y)), front(abs(y))
				local q, v, g = row(y, -w, w), min(sqrt(max(6.4 * 6.4 - y * y, 0)), w - 0.56), 1.7
				if abs(y) > 5.7 then v, g = 0.02, f - 0.01 end
				table.insert(body, { q[1], q[2], q[3], q[4], V(v, y, f), V(v, y, g), V(-v, y, g), V(-v, y, f), q[5], q[6] })
			end
			for _, y in { 5.5, 6, 6.6, 7.3, 7.8, 8.2 } do table.insert(lug, row(y, IN, wide(y))) end
			local two = pair(G.loft(lug))
			return G.join(G.loft(body), two, G.move(two, rz(180)))
		end, STEEL, "Paint", { crease = 25 })
		for i = 1, 7 do -- the brushed flanks: a row of studs from lug to lug
			local y0, y1 = lerp(-6.06, 6.06, (i - 1) / 7), lerp(-6.06, 6.06, i / 7)
			local F, piece = patch(function(u, v) local y = lerp(y0, y1, v); return V(wide(abs(y)) + 0.05, y, lerp(front(abs(y)) - BZ, under(abs(y)), u)) end, { 0, 1 }, { 0, 0.5, 1 }, 0.3)
			for _, q in { CF(), rz(180) } do s:mesh("sekai.flank" .. i, piece, STEEL, "Paint", { at = q * F }) end
		end
		s:mesh("sekai.edge", function() -- the polished edge: bright on the side the light comes from, dark where it looks away
			local t, e, Y = {}, 0.04, { 0, 0.9, 1.8, 2.6, 3.4, 4.2, 5, 5.8, 6.6, 7.3, 7.8, 8.23 }
			for i = 1 - #Y, #Y - 1 do
				local y = Y[abs(i) + 1] * (i < 0 and -1 or 1)
				local x, f, b = wide(abs(y)), front(abs(y)), bx(y)
				table.insert(t, { V(x + e, y, f - BZ - 0.03), V(x - b + 0.01, y, f + e), V(x - b - 0.06, y, f + e), V(x - b - 0.06, y, f - 0.2), V(x - 0.12, y, f - BZ - 0.03) })
			end
			return paint(pair(G.loft(t)), function(p)
				local k = 0.5 + 0.5 * math.clamp((p.Y + 0.8 * p.X) / 9, -1, 1)
				return DARK:Lerp(FULL, 0.15 + 0.85 * k * k * (3 - 2 * k))
			end, 30)
		end, c(198, 186, 164), "Glossy")
		s:mesh("sekai.lugs", function() -- the lugs: brushed tops, a polished facet inside, a smooth end with the drilled hole on every flank
			local top, facet, flank = {}, {}, {}
			for i, y in { 4.3, 4.8, 5.4, 6, 6.6, 7.3, 7.8, 8.16 } do
				local b, f = wide(y) - bx(y) - 0.08, front(y)
				local a = min(max(y < 6.9 and sqrt(49 - y * y) - 0.06 or 0, IN + 0.03), b - 0.02)
				local m = min(max(a, fx(y)), b - 0.01)
				top[i] = { V(m, y, f - 0.3), V(b, y, f - 0.3), V(b, y, f + 0.05), V(m, y, f + 0.05) }
				if i > 1 then facet[i - 1] = { V(a, y, f - 0.4), V(m, y, f - 0.4), V(m, y, f + 0.05), V(a, y, f + 0.05 - 0.45 * (m - a)) } end -- further up it has no width yet
			end
			for i, y in { 6.05, 6.6, 7.3, 7.8, 8.18 } do local x, k, f = wide(y), under(y) + 0.08, front(y) - BZ - 0.035; flank[i] = { V(x - 0.2, y, k), V(x + 0.04, y, k), V(x + 0.04, y, f), V(x - 0.2, y, f) } end
			local hole = G.move(plateZ({ { 0.2, -0.04 }, { 0.2, 0.04 }, { 0, 0.04 } }, 14), CF(wide(7.1) + 0.03, 7.1, -0.12) * ry(90) * rx(-22))
			local function four(m) local two = pair(m); return G.join(two, G.move(two, rz(180))) end
			return mix({
				{ four(G.loft(top)), function(p) return SATIN:Lerp(FULL, (p.Y > 0 and 0.1 or 0.7) + 0.3 * (0.5 + 0.5 * cos((abs(p.Y) - 5.6) * 0.8))) end, 25 },
				{ four(G.loft(facet)), FULL, 25 }, { four(G.loft(flank)), function(p) return SATIN:Lerp(FULL, p.Y > 0 and 0.5 or 0.2) end, 25 }, { four(hole), 0.14 },
			})
		end, c(172, 163, 149), "Glossy")

		-- ring, glass edge, dial and hands lie in the hollow. Seen from the front: broad ring with a row of studs, dark line, bright glass edge, dark line, blue slope with the minutes
		local d = s:turn(CF(0, 0, -0.45))
		d:mesh("sekai.slope", function() return ringZ({ { 6.1, 2.2 }, { 6.74, 2.2 }, { 7.04, 2.84 }, { 7.04, 3 }, { 6.6, 3.3 }, { 6.1, 3.3 } }, 72) end, c(80, 74, 64), "Glossy") -- its outer side
		local F, piece = patch(function(u, v) -- ten degrees of the ring: its flat front and its slope belong together
			local a, r, z = rad(10 * u - 5), v < 0.42 and lerp(5.97, 6.54, v / 0.42) or lerp(6.54, 7.04, (v - 0.42) / 0.58), v < 0.42 and lerp(3.74, 3.66, v / 0.42) or lerp(3.66, 3, (v - 0.42) / 0.58)
			return V(sin(a) * r, cos(a) * r, z)
		end, { 0, 0.5, 1 }, { 0, 0.42, 1 }, 0.3)
		for i = 1, 36 do
			local k = 0.8 + 0.2 * (0.5 + 0.5 * cos(2 * rad(90 - 10 * i - 104)))
			d:mesh("sekai.ring", piece, Color3.new(0.78 * k, 0.73 * k, 0.65 * k), "Chrome", { at = rz(-10 * i) * F })
		end
		d:limb("Ring", CF(), "turn z 14 9"):mesh("sekai.rim", function() -- edge of the glass: a slim bright ring between two fine dark lines. Nobody sees that it sways, only its bright fields wander
			return paint(ringZ({ { 5.5, 3 }, { 5.97, 3 }, { 5.97, 3.62 }, { 5.93, 3.68 }, { 5.91, 3.78 }, { 5.78, 3.86 }, { 5.64, 3.88 }, { 5.57, 3.64 }, { 5.53, 3.42 } }, 80), function(p, n)
				local r = sqrt(p.X * p.X + p.Y * p.Y)
				return (r > 5.94 or r < 5.57) and 0.34 or r > 5.78 and DARK:Lerp(FULL, 0.4 + 0.5 * sheen(p, 60, 80, 1)) or FULL
			end, 24)
		end, STEEL_L, "Glossy")

		-- dial: low ripples like on a lake. Each has a narrow front that looks up into the light, and a long back that looks down and gets darker towards the next one:
		-- so the dial stays deep blue from every side. The ripples run out and start again. In the fake they stand upright
		local LOW, RAD = 2.76, 5.46
		d:cylZ(0, 0, LOW - 0.3, 11.2, 0.3, NIGHT, "Flat")
		local upright = s:check("seams", false, true)
		local ROWS, GROUPS = s.rec and 12 or 18, s.rec and 3 or 6
		local MID, FOOT, TIP = Color3.new(0.36, 0.52, 0.62), Color3.new(0.26, 0.4, 0.49), Color3.new(0.6, 0.7, 0.74)
		local step = 2 * RAD / ROWS
		local function crest(j, x) return RAD + step * (0.23 * sin(0.9 * x + j * 2.4) + 0.12 * sin(2.3 * x + j * 4.1) + 0.03 * sin(4.7 * x + j * 1.7) + 0.16 * sin(j * 2.1) - j) end -- upper line of ripple j
		local function force(j, x) return 0.5 + 0.32 * sin(0.8 * x + j * 3.7) + 0.18 * sin(2.1 * x + j * 1.3) end -- 0 = the ripple runs out, 1 = full height
		local function waves(group)
			local list, each = {}, ROWS / GROUPS
			local back = s.rec and { 0, 0.5, 1 } or { 0, 0.22, 0.5, 0.78, 1 }
			for j = (group - 1) * each, group * each - 1 do
				local near = min(abs(RAD - (j - 0.4) * step), abs(RAD - (j + 1.4) * step))
				local half = sqrt(max(RAD * RAD - near * near, 1))
				if abs(RAD - (j + 0.5) * step) < step then half = RAD end
				local cols = math.ceil(half / (s.rec and 0.5 or 0.2))
				local function at(k, x)
					local a, b, h = crest(j, x), crest(j + 1, x), 0.05 + 0.1 * force(j, x)
					local y, z = a, 0
					if k > 0 then local e, t = min(0.05 + 0.06 * force(j, x), 0.3 * (a - b)), back[k]; y, z = a - e + (b - a + e) * t, h * (1 - t) end
					local r = sqrt(max(RAD * RAD - x * x, 0))
					return V(x, math.clamp(y, -r, r), LOW + z)
				end
				for k = 1, #back do
					local m = { v = {}, f = {} }
					for i = 0, cols do
						local x = half * (2 * i / cols - 1)
						table.insert(m.v, at(k, x)); table.insert(m.v, at(k - 1, x))
						local q = i * 2
						if i > 0 and max(abs(m.v[q + 1].Y - m.v[q + 2].Y), abs(m.v[q - 1].Y - m.v[q].Y)) > 1e-3 then table.insert(m.f, { q - 1, q + 1, q + 2 }); table.insert(m.f, { q - 1, q + 2, q }) end -- nothing where a strip only follows the edge of the dial
					end
					local t = k == 1 and -0.1 or (back[k - 1] + back[k]) / 2
					table.insert(list, { m, function(p) return t < 0.55 and MID:Lerp(TIP, (1 - t / 0.55) * (0.1 + 0.9 * force(j, p.X))) or MID:Lerp(FOOT, (t - 0.55) / 0.45 * (0.1 + 1.1 * force(j + 1, p.X))) end, 70 })
				end
			end
			return mix(list)
		end
		for i = 1, GROUPS do -- a soft light runs over the lake from the lower to the upper waves
			d:limb("Waves", CF(), "glow 0.7 6 up " .. (i - 1) / GROUPS):mesh("sekai.waves" .. i, function() return waves(i) end, LAKE, "Flat", { at = upright and rz(90) or nil })
		end
		d:mesh("sekai.track", function() return ringZ({ { 5.2, 2.7 }, { 5.6, 2.7 }, { 5.6, 3.46 }, { 5.55, 3.46 }, { 5.2, 3.04 } }, 64) end, SHORE, "Flat")
		d:mesh("sekai.minutes", function() return G.spin(nil, 60, "z", function(i) local five = i % 5 == 1; return G.move(G.cube(five and 0.2 or 0.07, five and 0.25 or 0.22, 0.06), CF(0, 5.37, 3.262) * rx(50)) end) end, C.white, "Flat")

		-- hour marks: polished bars with a black groove, white slopes outside, a slanted foot. They light up one after the other when the golden hand passes. The date takes the place of the 3
		local TURN, START = 24, 200 -- seconds for one round of the golden hand, where it starts
		local marks = s:check("count", 11, 10)
		local function rail(rows, cut) -- one bar: rows = { y, inner x, outer x, how much lower it is there }
			local t = {}
			for i, q in rows do local y, a, b, z = q[1], q[2], q[3], 0.25 - (q[4] or 0); t[i] = { V(a, y, -0.25), V(b, y, -0.25), V(b, y, z - 0.13), V(b - cut, y, z), V(a, y, z) } end
			return G.loft(t)
		end
		local function heel(w1, w2) -- the slanted foot that closes the grooves
			local t = {}
			for i, q in { { -0.52, w1, 0.27 }, { -0.6, w1 * 0.99, 0.27 }, { -0.8, w2, 0.05 } } do t[i] = { V(-q[2], q[1], -0.2), V(q[2], q[1], -0.2), V(q[2], q[1], q[3]), V(-q[2], q[1], q[3]) } end
			return G.loft(t)
		end
		local function jewel(_, n) return n.Z > 0.93 and 0.8 or n.Z > 0.3 and 1 or 0.42 end
		local function lit(_, n) return n.Z > 0.93 and 0.86 or abs(n.X) > 0.8 and 0.5 or 1 end
		for h = 1, 12 do
			if h ~= 3 and (h ~= 8 or marks == 11) then
				local bar = s.rec and d or d:limb("Bar", CF(), string.format("glow 1.24 %d pulse %.3f", TURN, (0.15 - (30 * h - START) / 360) % 1))
				bar:mesh(h == 12 and "sekai.bar12" or "sekai.bar", function()
					if h == 12 then
						return mix({
							{ pair(rail({ { 0.8, 0.3, 0.62, 0.08 }, { 0.68, 0.29, 0.78 }, { -0.56, 0.2, 0.55 } }, 0.16)), jewel, 25 }, { rail({ { 0.8, -0.15, 0.15, 0.08 }, { 0.68, -0.15, 0.15 }, { -0.56, -0.11, 0.11 } }, 0), jewel, 25 },
							{ heel(0.55, 0.51), lit, 25 }, { G.move(G.extrude({ { -0.5, 0.76 }, { 0.5, 0.76 }, { 0.4, -0.6 }, { -0.4, -0.6 } }, 0.24), CF(0, 0, -0.1)), 0.08 },
						})
					end
					return mix({
						{ pair(rail({ { 0.8, 0.085, 0.32, 0.08 }, { 0.7, 0.085, 0.335 }, { -0.56, 0.075, 0.262 } }, 0.1)), jewel, 25 },
						{ heel(0.262, 0.245), lit, 25 }, { G.move(G.extrude({ { -0.2, 0.76 }, { 0.2, 0.76 }, { 0.2, -0.6 }, { -0.2, -0.6 } }, 0.24), CF(0, 0, -0.1)), 0.08 },
					})
				end, c(222, 217, 207), "Glossy", { at = rz(-30 * h) * CF(0, 4.36, 3.01) })
			end
		end

		-- date: white window in a polished frame
		d:mesh("sekai.dateframe", function() return relief(G.frame({ { -0.8, -0.63 }, { 0.8, -0.63 }, { 0.8, 0.63 }, { -0.8, 0.63 } }, { { -0.62, -0.46 }, { 0.62, -0.46 }, { 0.62, 0.46 }, { -0.62, 0.46 } }, 0.5, { bevel = 0.08 }), 0.86, 25) end, STEEL_L, "Chrome", { at = CF(4.17, 0, 3) })
		d:box(4.17, -0.5, 2.93, 1.34, 1, 0.4, C.white, "Flat")
		d:mesh("sekai.datenumber", function() return digits("24", 0.68, 0.13, 0.07, 0.6) end, INK, "Flat", { at = CF(4.17, 0, 3.15) })

		-- our sign: the moon over two waves
		local function sign(depth)
			local t = {}
			for _, p in G.arc(0, 0, 0.3, 58, 302, 16) do table.insert(t, p) end
			for _, p in G.arc(0.13, 0, 0.225, 290, 70, 12) do table.insert(t, p) end
			local list = { G.move(G.extrude(t, depth), CF(0.03, 0.36, 0) * rz(18)) }
			for i, y in { -0.12, -0.36 } do
				local w, n, pts = i == 1 and 0.75 or 0.45, s.rec and 16 or 40, {}
				for k = 0, n do local x = -w + 2 * w * k / n; table.insert(pts, { x, y + 0.075 * cos(x * 2 * pi / 0.6) }) end
				table.insert(list, line(pts, 0.11, depth))
			end
			return G.join(table.unpack(list))
		end
		d:mesh("sekai.sign", function() return sign(0.1) end, GOLD, "Gloss", { at = CF(0, 2.86, 3.02), size = V(0.82, 0.82, 1) })
		d:text(CF(0, 1.96, 2.92), 4.4, 1.22, s:check("label", "Grand Sekai", "Grand Sekia"), { color = c(244, 184, 74), stroke = NIGHT, pad = 0, font = face("GrenzeGotisch") })
		d:text(CF(0, -2.34, 2.92), 3, 0.56, "GLIDE DRIVE", { color = C.white, stroke = NIGHT, pad = 0, font = face("Montserrat", Enum.FontWeight.SemiBold) })
		d:text(CF(0, -2.88, 2.92), 1.8, 0.5, "5 DAYS", { color = C.white, stroke = NIGHT, pad = 0, font = face("Montserrat", Enum.FontWeight.SemiBold) })

		-- hands: ten past ten, broad brushed blades with polished edges and a fold in the middle. The golden one glides, that is what the real one is famous for
		local function hand(prof, thick) -- prof = { { y, half width }, ... } from the tail to the tip
			local list, z = {}, thick / 2
			for _, q in { { -1, 0.86 }, { 1, 0.7 } } do
				local side, t = q[1], {}
				for i, p in prof do
					local y, w = p[1], p[2]
					local b, g = min(0.075, w * 0.4), min(0.05, w * 0.25)
					t[i] = { V(0, y, -z), V(side * w, y, -z), V(side * w, y, z - 0.06), V(side * (w - b), y, z), V(side * g, y, z), V(0, y, z - 0.05) }
				end
				table.insert(list, { G.loft(t), function(_, n) return n.Z > 0.93 and q[2] or n.Z < 0.25 and 0.5 or n.X * side > 0 and 1 or 0.5 end, 25 })
			end
			return mix(list)
		end
		d:limb("HourHand", CF(0, 0, 3.43) * rz(-303), "spin z -2880"):mesh("sekai.hour", function() return hand({ { -1, 0.15 }, { -0.66, 0.39 }, { 0.3, 0.46 }, { 3.12, 0.2 }, { 3.24, 0.15 } }, 0.16) end, c(218, 213, 204), "Glossy")
		d:limb("MinuteHand", CF(0, 0, 3.61) * rz(-56), "spin z -240"):mesh("sekai.minute", function() return hand({ { -0.96, 0.12 }, { -0.62, 0.34 }, { 0.3, 0.41 }, { 4.6, 0.1 }, { 5.2, 0.012 } }, 0.14) end, c(218, 213, 204), "Glossy")
		d:limb("SecondHand", CF(0, 0, 3.78) * rz(-START), "spin z -" .. TURN):mesh("sekai.second", function() -- thin needle, broad tail, flat cap. One side bright, one side dark, like a folded strip
			local function strip(side) return G.extrude({ { 0, -1.32 }, { side * 0.105, -1.32 }, { side * 0.105, -0.12 }, { side * 0.065, 0.1 }, { side * 0.024, 5.2 }, { 0, 5.2 } }, 0.1) end
			return mix({ { strip(-1), 1 }, { strip(1), 0.8 }, { plateZ({ { 0.26, -0.12 }, { 0.26, 0.08 }, { 0.2, 0.13 }, { 0, 0.13 } }, 24), function(p, n) return n.Z > 0.9 and 0.9 or 0.72 + 0.28 * sheen(p, 110, 24, 1) end } })
		end, GOLD, "Gloss")

		-- crown: broad polished ribs, our sign on its end. It turns a little now and then
		s:cylX(6.9, 0, 0.72, 1.7, 0.6, STEEL_D, "Smooth")
		local crown = s.rec and s:turn(CF(7.63, 0, 0.72)) or s:limb("Crown", CF(7.63, 0, 0.72), "turn x 12 7 pulse")
		crown:mesh("sekai.crown", function()
			local o, n = {}, 22
			for k = 0, n - 1 do for _, q in { { -0.29, 1.22 }, { 0.29, 1.22 }, { 0.37, 1.08 }, { 0.63, 1.08 } } do local a = 2 * pi * (k + q[1]) / n; table.insert(o, { cos(a) * q[2], sin(a) * q[2] }) end end
			return paint(G.move(G.extrude(o, 1.24, { bevel = 0.12 }), ry(90)), function(p, n) return abs(n.X) < 0.4 and p.Y * p.Y + p.Z * p.Z < 1.36 and 0.32 or DARK:Lerp(FULL, abs(n.X) > 0.9 and 0.55 or shine(n)) end, 25)
		end, c(200, 187, 166), "Chrome")
		crown:mesh("sekai.crownsign", function() -- its end: a raised rim, a brushed plate, the sign on it
			return mix({
				{ G.move(G.lathe({ { 1.02, -0.1 }, { 1.02, 0.06 }, { 0.95, 0.13 }, { 0.84, 0.13 }, { 0.8, 0.06 }, { 0, 0.06 } }, { n = 28 }), CF(0.62, 0, 0) * rz(-90)), function(p, n) return p.Y * p.Y + p.Z * p.Z < 0.6 and 0.8 or DARK:Lerp(FULL, 0.4 + 0.6 * shine(n)) end, 25 },
				{ G.move(G.scale(sign(0.12), 0.92, 0.92, 1), CF(0.7, -0.03, 0) * ry(90)), 0.42 },
			})
		end, STEEL_L, "Chrome")

		-- bracelet: steel links with brushed plates. Middle links with a polished rail on both sides, side links a third of a link further. It gets narrower from 55 to 48 % of the ring
		local A, B, ZC = 10.3, 6.4, -4.1 -- its way
		local track = {}
		strap(A, B, ZC, 5, 900, function(at) table.insert(track, at) end)
		local function way(y) for _, at in track do if at.Position.Y >= y then return at end end end -- the place on it above the upper lugs, at the height y
		local mids, sides = {}, {} -- { place, number counted from the case, 1 = its y leads away from the case }
		strap(A, B, ZC, 8.35, 17, function(at, i) local k = min(i, 18 - i); if k <= 7 then table.insert(mids, { at, k, i < 9 and 1 or -1 }) end end)
		strap(A, B, ZC, 7.65, 18, function(at, i) local k = min(i, 19 - i); if k <= 7 then table.insert(sides, { at, k, i < 10 and 1 or -1 }) end end)
		local function outer(q) return 3.88 - 0.075 * q end -- half width of the bracelet, q = how many links away from the case
		local function inner(q) return 2.1 - 0.035 * q end -- half width of the middle links with their rails
		local clasp
		strap(A, B, ZC, 6, 1, function(at) clasp = at * rz(180) end) -- in the middle of the back the way leads down: turned, so our sign stands upright
		base:mesh("sekai.links", function() -- drawn upright, so the box around it is not bigger than the watch
			local list = {}
			local function put(m, k) table.insert(list, { G.move(m, lean), function(_, n) return SATIN:Lerp(FULL, shine(n) * k) end, 25 }) end
			local function brick(at, l, x0, x1, h, cut) -- body of a link with rounded ends. x0, x1 = functions of y: inner and outer side, h = height of its front, cut = slanted outer edge
				local rows = {}
				for i, q in { { -0.5, 0.2 }, { -0.47, 0.07 }, { -0.41, 0 }, { 0.41, 0 }, { 0.47, 0.07 }, { 0.5, 0.2 } } do
					local y, z = q[1] * l, h - q[2]
					local a, b = x0(y), x1(y)
					rows[i] = { at * V(a, y, -0.6), at * V(b, y, -0.6), at * V(b, y, z - cut), at * V(b - cut, y, z), at * V(a, y, z) }
				end
				return G.loft(rows)
			end
			for _, q in mids do
				local at, k, out = q[1], q[2], q[3]
				local function edge(y) return inner(k - 0.2 + out * y / 2.22) end
				put(brick(at, 2.05, function() return -1.55 end, function() return 1.55 end, 0.62, 0), 0.7)
				put(pair(brick(at, 2.05, function() return 1.6 end, edge, 0.67, 0)), 1)
			end
			for _, q in sides do
				local at, k, out = q[1], q[2], q[3]
				local function at2(y) return k - 0.5 + out * y / 2.19 end
				put(pair(brick(at, 2.02, function(y) return inner(at2(y)) + 0.06 end, function(y) return outer(at2(y)) end, 0.55, 0.14)), 0.85)
				local hole = { v = { V(0, 0, 0) }, f = {} }
				for i = 0, 7 do table.insert(hole.v, V(cos(pi * i / 4) * 0.13, sin(pi * i / 4) * 0.13, 0)); table.insert(hole.f, { 1, i + 2, (i + 1) % 8 + 2 }) end
				table.insert(list, { G.move(pair(G.move(hole, at * CF(outer(at2(out * 0.6)) + 0.012, out * 0.6, -0.08) * ry(90))), lean), 0.16 })
			end
			-- the first link is fixed between the lugs, from under the ring to their tips
			local function fixed(x0, x1, y1, h)
				local rows, e = {}, way(y1)
				for i, y in { 5.7, 6.3, 6.9, y1 - 0.5 } do rows[i] = { way(y), h } end
				for _, q in { { -0.3, 0 }, { -0.14, 0.07 }, { -0.08, 0.2 } } do table.insert(rows, { e * CF(0, q[1], 0), h - q[2] }) end
				for i, q in rows do rows[i] = { q[1] * V(x0, 0, -0.5), q[1] * V(x1, 0, -0.5), q[1] * V(x1, 0, q[2]), q[1] * V(x0, 0, q[2]) } end
				return G.loft(rows)
			end
			for _, m in { fixed(-1.55, 1.55, 8.35, 0.62), pair(fixed(1.6, 2.1, 8.35, 0.67)), pair(fixed(2.16, 3.88, 7.65, 0.55)) } do put(m, 0.8); put(G.scale(m, 1, -1, 1), 0.8) end
			-- body of the folding clasp: a cover, the blade under it, a button on both sides
			put(G.move(G.extrude(G.roundRect(7, 8.6, 0.45, 4), 1.05, { bevel = 0.16 }), clasp * CF(0, 0, 0.35)), 0.9)
			put(G.move(G.extrude(G.roundRect(6.3, 8.2, 0.3, 3), 0.42), clasp * CF(0, 0, -0.46)), 0.5)
			put(G.move(pair(G.move(G.extrude(G.roundRect(1.5, 0.5, 0.2, 4), 0.3, { bevel = 0.06 }), CF(3.56, 0, 0.35) * ry(90) * rz(90))), clasp), 1)
			return mix(list)
		end, FRAME, "Chrome")
		s:mesh("sekai.band", function() return band(A, B, ZC, 6.7, function(k) return 7.2 - 1.1 * min(1, k / 0.38) end, 0.7, -0.08) end, SHADE, "Smooth")
		for _, q in mids do s:mesh("sekai.mid", function() return G.extrude({ { -1.5, -0.8 }, { 1.5, -0.8 }, { 1.5, 0.8 }, { -1.5, 0.8 } }, 0.3, { bevel = 0.04 }) end, LINK_M, "Paint", { at = q[1] * CF(0, 0, 0.53) }) end
		for _, q in sides do
			local a, b = inner(q[2] - 0.5) + 0.13, outer(q[2] - 0.5) - 0.15
			for _, x in { -1, 1 } do s:mesh("sekai.side", function() return G.extrude({ { -0.75, -0.79 }, { 0.75, -0.79 }, { 0.75, 0.79 }, { -0.75, 0.79 } }, 0.3, { bevel = 0.04 }) end, LINK, "Paint", { at = q[1] * CF(x * (a + b) / 2, 0, 0.44), size = V((b - a) / 1.5, 1, 1) }) end
		end
		-- the plates of the fixed link, drawn as seen from its middle
		for i, up in { 1, -1 } do
			local E = way(7.1)
			s:mesh(i == 1 and "sekai.end" or "sekai.endlow", function()
				local list, y1 = {}, (E:Inverse() * way(8.35) * V(0, -0.32, 0.68)).Y
				for _, q in { { -1.5, 1.5, y1, 0.74, -1.2 }, { 2.25, 3.75, y1 - 0.75, 0.64, -1.75 }, { -3.75, -2.25, y1 - 0.75, 0.64, -1.75 } } do -- { from x, to x, upper end, height, lower end under the ring }
					local rows = {}
					for _, at in track do
						local p = E:Inverse() * at
						local y = (p * V(0, 0, q[4])).Y
						if y > q[5] and #rows < 5 and y >= q[5] + (q[3] - q[5]) * #rows / 4 - 0.03 then table.insert(rows, { p * V(q[1], 0, 0.3), p * V(q[2], 0, 0.3), p * V(q[2], 0, q[4]), p * V(q[1], 0, q[4]) }) end
					end
					table.insert(list, G.loft(rows))
				end
				return G.scale(G.join(table.unpack(list)), 1, up, 1)
			end, c(166, 151, 126), "Paint", { at = up == 1 and E or CF(0, -E.Position.Y, E.Position.Z) * rx(math.deg(math.asin(-E.UpVector.Z))) })
		end
		-- the clasp at the back: brushed cover, polished plate with an engraved frame and our sign
		s:mesh("sekai.clasp", function() return G.extrude({ { -3, -3.75 }, { 3, -3.75 }, { 3, 3.75 }, { -3, 3.75 } }, 0.3, { bevel = 0.05 }) end, c(172, 156, 130), "Paint", { at = clasp * CF(0, 0, 0.78) })
		s:mesh("sekai.locksign", function()
			local function rect(w, h) return { { -w, -h }, { w, -h }, { w, h }, { -w, h } } end
			return mix({
				{ G.extrude(G.roundRect(3, 4.5, 0.3, 4), 0.5, { bevel = 0.14 }), function(_, n) return n.Z > 0.9 and SATIN:Lerp(FULL, 0.7) or DARK:Lerp(FULL, 0.4 + 0.6 * shine(n)) end },
				{ G.move(G.frame(rect(1.27, 2.02), rect(1.2, 1.95), 0.06), CF(0, 0, 0.25)), 0.5 }, { G.move(G.scale(sign(0.1), 1.35, 1.35, 1), CF(0, -0.08, 0.27)), 0.4 },
			})
		end, c(178, 164, 140), "Chrome", { at = clasp * CF(0, 0, 0.98) })
		s:mesh("sekai.cushion", function() return G.move(G.scale(G.super(3, 3, { n = 18 }), 8.6, 17.6, 9.6), CF(0, 0, -4.4)) end, CREAM, "Stud") -- cushion inside the strap
	end)

	------------------------------------------------------------------------------------------------
	-- ROLLO SUBMARINO: steel diving watch, thick black ring that clicks round, glowing dots, magnifier over the date
	Items.add("rollosubmarino", { name = "Rollo Submarino", family = "Watches", level = "Epic", yaw = -28 }, function(base)
		foot(base, 9, 13)
		local s = base:turn(CF(0, 12, 0) * rx(-9) * CF(0, 0, 3.4)) -- middle of the dial, leaning back
		local STEEL, STEEL_L, STEEL_D, STEEL_P = c(152, 143, 128), c(202, 194, 180), c(110, 102, 90), c(142, 133, 119) -- warmer than the steel of the Grand Sekai, the sky makes it blue again. P = the same steel where it has no studs
		local LINK, LINK_M = c(164, 155, 140), c(188, 180, 166)
		local A, B, ZC, Y0, N = 10.3, 6.4, -4.1, 6.3, 20 -- the way of the bracelet
		local function slim(j) return 1 - 0.03 * min(j - 1, 4) end -- it gets narrower over the first five links, from 49 to 43 % of the ring
		local INK, RING = c(18, 16, 14), s:check("color", c(26, 21, 15), c(34, 62, 120))
		local MARK, LUME, SHADE, FRAME = c(214, 208, 196), c(124, 150, 184), c(56, 52, 46), c(124, 117, 106)
		local DARK = Color3.new(0.5, 0.47, 0.42) -- the dark fields of polished steel
		-- our sign: a sea shell, h = height, stands on y = 0
		local function shell(h, d)
			local list = {}
			for i = -3, 3 do
				local l = h * (1 - 0.02 * i * i)
				table.insert(list, G.move(G.extrude({ { -0.02 * h, 0 }, { 0.02 * h, 0 }, { 0.135 * h, l * 0.84 }, { 0.12 * h, l * 0.92 }, { 0.07 * h, l * 0.98 }, { 0, l }, { -0.07 * h, l * 0.98 }, { -0.12 * h, l * 0.92 }, { -0.135 * h, l * 0.84 } }, d), CF(0, 0.04 * h, 0) * rz(-i * 19)))
			end
			table.insert(list, G.extrude({ { -0.3 * h, -0.06 * h }, { 0.3 * h, -0.06 * h }, { 0.22 * h, 0.1 * h }, { -0.22 * h, 0.1 * h } }, d))
			return G.join(table.unpack(list))
		end
		-- case: round middle, four thick lugs, shoulders beside the crown
		local front = G.curve({ { 0, 2.4 }, { 4, 2.35 }, { 6.2, 2.1 }, { 7.4, 1.7 }, { 8.4, 1.1 } })
		local under = G.curve({ { 0, -0.4 }, { 6.2, -0.6 }, { 8.4, -1.25 } })
		local wide = G.curve({ { 0, 6.95 }, { 2, 6.87 }, { 3.2, 6.65 }, { 4.6, 6.28 }, { 6.9, 5.42 }, { 8.4, 4.98 } })
		local function row(y, l, r) return { y, l or -wide(y), r or wide(y), front(y), under(y) } end
		local BEV = 0.24
		s:mesh("rollo.case", function() -- every shape of the case bends at the same heights, so they lie evenly on each other
			local body, list = {}, {}
			for i = -10, 10 do -- hollow under the dial
				local y = 0.6 * abs(i)
				local w, f, k, v, g = wide(y), front(y), under(y), sqrt(max(38 - y * y, 0)), 1.7
				if y > 5.9 then v, g = 0.02, f - 0.01 end
				local q = { { -w, k }, { w, k }, { w, f - BEV }, { w - BEV, f }, { v, f }, { v, g }, { -v, g }, { -v, f }, { BEV - w, f }, { -w, f - BEV } }
				for n, p in q do q[n] = V(p[1], 0.6 * i, p[2]) end
				body[i + 11] = q
			end
			for _, x in { -1, 1 } do
				local lug = {}
				for i = 10, 14 do local y = 0.6 * i; table.insert(lug, x < 0 and row(y, -wide(y), -3.52) or row(y, 3.52, wide(y))) end
				local m = stretch(lug, BEV)
				table.insert(list, m); table.insert(list, G.move(m, rz(180)))
			end
			return G.join(G.loft(body), table.unpack(list))
		end, STEEL, "Paint", { crease = 25 })
		s:mesh("rollo.shine", function()
			local half = {}
			for i = 0, 14 do half[i + 1] = row(i < 14 and 0.6 * i or 8.43) end
			local one = G.join(shineEdge(half, BEV, 1), shineEdge(half, BEV, -1))
			return G.join(one, G.move(one, rz(180)))
		end, STEEL_L, "Glossy", { crease = 25 })
		for i = 1, 7 do -- the flanks: a row of studs from lug to lug. Beside the crown they are plain, there the shoulders cover them
			local y0, y1 = 2.4 * i - 10.8, 2.4 * i - 8.4
			local F, piece = patch(function(u, v) local y = lerp(y0, y1, v); return V(wide(abs(y)) + 0.09, y, lerp(front(abs(y)) - BEV, under(abs(y)), u)) end, { 0, 1 }, { 0, 0.25, 0.5, 0.75, 1 }, 0.3)
			local free = i == 1 or i == 7
			s:mesh("rollo.flank" .. i, piece, free and STEEL or STEEL_P, free and "Paint" or "Glossy", { at = F })
			s:mesh("rollo.flank" .. i, piece, STEEL, "Paint", { at = rz(180) * F })
		end
		for i = 1, 2 do for _, x in { -1, 1 } do -- the fronts of the four lugs
			local F, piece = patch(function(u, v) local y = 3 + 1.8 * (i + v); return V(x * lerp(3.64, wide(y) - 0.32, x > 0 and u or 1 - u), y, front(y) + 0.08) end, { 0, 1 }, { 0, 1 / 3, 2 / 3, 1 }, 0.3)
			for _, t in { CF(), rz(180) } do s:mesh("rollo.lug" .. i .. (x > 0 and "r" or "l"), piece, STEEL, "Paint", { at = t * F }) end
		end end
		local SHOULDER = { { 1.34, 7.88, 1.15 }, { 2.36, 7.88, 1.15 }, { 2.8, 7.62, 1.15 }, { 3.5, 7, 1.12 }, { 4.2, 6.6, 1 }, { 4.8, 6.32, 0.78 }, { 5.3, 6.1, 0.5 }, { 5.6, 5.9, 0.27 } } -- the shoulders beside the crown grow out of the flank: slim and flat at the lug, thick at the crown
		local over = CF(0, 0, 0.98) * rx(180) * CF(0, 0, -0.98)
		for _, t in { CF(), over } do
			s:mesh("rollo.shoulder", function()
				local g = {}
				for i, q in SHOULDER do local y, x, h = q[1], q[2], q[3]; g[i] = { V(5.4, y, 0.98 - h), V(x - 0.25, y, 0.98 - h), V(x, y, 1.23 - h), V(x, y, 0.73 + h), V(x - 0.25, y, 0.98 + h), V(5.4, y, 0.98 + h) } end
				return G.loft(g)
			end, STEEL_P, "Glossy", { at = t })
			for i, q in { { 1.36, 3.05, { 0, 0.592, 0.852, 1 } }, { 3.05, 4.5, { 0, 0.31, 0.793, 1 } } } do -- { from y, to y, where the shoulder bends }
				local F, piece = patch(function(u, v)
					local y, k = lerp(q[1], q[2], v), 1
					while SHOULDER[k + 1][1] < y do k += 1 end
					local a, b = SHOULDER[k], SHOULDER[k + 1]
					local e = (y - a[1]) / (b[1] - a[1])
					local h = lerp(a[3], b[3], e) - 0.25
					return V(lerp(a[2], b[2], e) + 0.08, y, 0.98 + lerp(h, -h, u))
				end, { 0, 1 }, q[3], 0.3)
				s:mesh("rollo.shoulder" .. i, piece, STEEL, "Paint", { at = t * F })
			end
		end
		-- crown with the shell on it
		s:cylX(7.2, 0, 0.98, 1.6, 1.1, STEEL_D, "Smooth")
		s:mesh("rollo.crown", function() -- polished ribs, dark grooves
			local o, n = {}, 26
			for k = 0, n - 1 do for _, q in { { -0.27, 1.25 }, { 0.27, 1.25 }, { 0.36, 1.13 }, { 0.64, 1.13 } } do local a = 2 * pi * (k + q[1]) / n; table.insert(o, { cos(a) * q[2], sin(a) * q[2] }) end end
			return paint(G.move(G.extrude(o, 1.2, { bevel = 0.1 }), ry(90)), function(p, n)
				return abs(n.X) < 0.4 and p.Y * p.Y + p.Z * p.Z < 1.4 and DARK or DARK:Lerp(FULL, abs(n.X) > 0.9 and 0.6 or shine(n))
			end, 25)
		end, STEEL_L, "Chrome", { at = CF(8.16, 0, 0.98) })
		s:cylX(8.8, 0, 0.98, 1.94, 0.16, STEEL_L, "Chrome")
		s:mesh("rollo.crownsign", function() return shell(1.15, 0.1) end, STEEL_D, "Smooth", { at = CF(8.9, -0.52, 0.98) * ry(90) })
		local PULSE = "glow 0.8 5 up" -- all light marks turn softly blue together
		-- the ring: turns one click to the left every four seconds
		local ring = s:limb("Ring", CF(0, 0, 0), "tick z 60 240")
		ring:mesh("rollo.teeth", function()
			local o, i, n = {}, {}, 48
			for k = 0, n - 1 do for _, q in { { -0.22, 0 }, { 0.22, 0 }, { 0.35, 0.2 }, { 0.5, 0.29 }, { 0.65, 0.2 } } do
				local a = 2 * pi * (k + q[1]) / n
				table.insert(o, { cos(a) * (7.2 - q[2]), sin(a) * (7.2 - q[2]) }); table.insert(i, { cos(a) * 6, sin(a) * 6 })
			end end
			return polish(G.frame(o, i, 0.95, { bevel = 0.09 }), DARK, 30)
		end, STEEL_L, "Glossy", { at = CF(0, 0, 2.86) })
		ring:mesh("rollo.teethback", function() return ringZ({ { 6.3, 2.3 }, { 7.27, 2.3 }, { 7.27, 2.64 }, { 6.3, 2.64 } }, 64) end, c(52, 48, 42), "Flat")
		ring:mesh("rollo.insert", function() return ringZ({ { 5.22, 2.6 }, { 6.84, 2.6 }, { 6.84, 3.4 }, { 5.22, 3.79 } }, 64) end, RING, "Glossy")
		local function onRing(minute, r) return rz(-6 * minute) * CF(0, r, 3.4 + (6.84 - r) * 0.2405) * rx(-13.5) end
		local F, piece = patch(function(u, v) local a, r = rad(15 * u - 7.5), lerp(5.29, 6.8, v); return V(sin(a) * r, cos(a) * r, 3.45 + (6.84 - r) * 0.2405) end, { 0, 0.5, 1 }, { 0, 1 }, 0.3)
		for minute = 17.5, 57.5, 5 do ring:mesh("rollo.stud", piece, Color3.new(RING.R * 1.07, RING.G * 1.07, RING.B * 1.07), "Gloss", { at = rz(-6 * minute) * F }) end -- a stud between two marks, a little brighter, so around it it looks like the ring. In the first quarter the fine minutes are there
		local marks = s:check("count", 6, 5)
		ring:mesh(marks == 6 and "rollo.numbers" or "rollo.numbers.fake", function()
			local list = {}
			for i, n in { "10", "20", "30", "40", "50" } do
				if marks == 6 or n ~= "40" then table.insert(list, G.move(digits(n == "10" and "|0" or n, 1.1, 0.155, 0.16, 0.55, n == "10" and 0.15 or nil), onRing(i * 10, 6.02) * CF(n == "10" and -0.24 or 0, 0, 0))) end
			end
			for i = 0, 5 do table.insert(list, G.move(G.cube(0.3, 1.16, 0.16), onRing(i * 10 + 5, 6.02))) end
			for m = 2, 14 do if m % 5 ~= 0 and m ~= 9 and m ~= 11 then table.insert(list, G.move(G.cube(0.12, 0.5, 0.14), onRing(m, 6.02))) end end -- none beside the triangle and beside the 10, they would touch
			table.insert(list, G.move(G.extrude(tri3(1.8, 1.2), 0.16), onRing(0, 6.05)))
			return G.join(table.unpack(list))
		end, MARK, "Smooth")
		ring:shCF("ovalsoft", onRing(0, 6.3) * CF(0, 0, 0.1) * rx(90), 0.86, 0.22, 0.86, STEEL_D, "Chrome")
		ring:limb("Glow", CF(), PULSE):shCF("dome", onRing(0, 6.3) * CF(0, 0, 0.28) * rx(90), 0.62, 0.26, 0.62, LUME, "Neon")
		-- glass edge, slanted inner ring, dial
		s:mesh("rollo.rim", function() return turned(ringZ({ { 4.96, 2.7 }, { 5.26, 2.7 }, { 5.26, 3.86 }, { 5.16, 3.98 }, { 5.02, 3.9 } }, 64), 112, DARK) end, STEEL_L, "Glossy")
		s:mesh("rollo.wall", function() return ringZ({ { 4.84, 2.9 }, { 5.05, 2.9 }, { 5.05, 3.86 } }, 64) end, SHADE, "Flat")
		s:cylZ(0, 0, 2.85, 9.9, 0.3, INK, "Flat")
		s:mesh("rollo.minutes", function() return G.spin(nil, 60, "z", function(i) return G.move(G.cube(i % 5 == 1 and 0.12 or 0.06, 0.28, 0.05), CF(0, 4.62, 3.01)) end) end, MARK, "Flat")
		-- glowing marks in steel frames: triangle, eight dots, two bars. In the fake the dot at 4 sits crooked
		local crooked = s:check("seams", false, true)
		local function spot(h) return rz(-(h == 4 and crooked and 129 or h * 30)) * CF(0, h == 4 and crooked and 3.5 or 3.98, 0) end
		local HOURS = { 1, 2, 4, 5, 7, 8, 10, 11 }
		s:mesh(crooked and "rollo.frames.fake" or "rollo.frames", function()
			local list = {}
			for _, h in HOURS do table.insert(list, G.move(ringZ({ { 0.36, 2.95 }, { 0.51, 2.95 }, { 0.51, 3.16 }, { 0.46, 3.2 }, { 0.36, 3.2 } }, 20), spot(h))) end
			for _, h in { 6, 9 } do table.insert(list, G.move(G.frame({ { -0.33, -0.78 }, { 0.33, -0.78 }, { 0.33, 0.78 }, { -0.33, 0.78 } }, { { -0.2, -0.65 }, { 0.2, -0.65 }, { 0.2, 0.65 }, { -0.2, 0.65 } }, 0.25), rz(-30 * h) * CF(0, 3.7, 3.075))) end
			table.insert(list, G.move(G.frame(tri3(1.1, 1.6), tri3(0.72, 1.06), 0.25), CF(0, 3.6, 3.075)))
			return G.join(table.unpack(list))
		end, FRAME, "Chrome")
		local glow = s:limb("Glow", CF(), PULSE)
		glow:mesh(crooked and "rollo.lume.fake" or "rollo.lume", function()
			local list = {}
			for _, h in HOURS do table.insert(list, G.move(plateZ({ { 0.4, 2.95 }, { 0.4, 3.13 }, { 0.2, 3.17 }, { 0, 3.18 } }, 20), spot(h))) end
			for _, h in { 6, 9 } do table.insert(list, G.move(G.cube(0.42, 1.32, 0.2), rz(-30 * h) * CF(0, 3.7, 3.06))) end
			table.insert(list, G.move(G.extrude(tri3(0.8, 1.18), 0.2), CF(0, 3.62, 3.06)))
			return G.join(table.unpack(list))
		end, LUME, "Neon")
		-- date with the round magnifier
		s:box(3.42, -0.68, 2.945, 1.72, 1.36, 0.29, STEEL_L, "Glossy")
		s:box(3.42, -0.59, 3.02, 1.54, 1.18, 0.2, C.white, "Flat")
		s:mesh("rollo.date", function() return digits("26", 0.84, 0.165, 0.08, 0.57, 0.15) end, INK, "Flat", { at = CF(3.42, 0, 3.14) })
		s:shCF("dome", CF(3.42, 0, 4.04) * rx(90), 2.7, 0.36, 2.7, c(214, 226, 238), "Glossy", { t = 0.84 })
		s:mesh("rollo.lens", function() return ringZ({ { 1.24, 3.86 }, { 1.36, 3.86 }, { 1.3, 3.94 } }, 32) end, c(226, 234, 242), "Glossy", { t = 0.35, at = CF(3.42, 0, 0.06) })
		-- words
		s:mesh("rollo.dialsign", function() return shell(0.78, 0.08) end, STEEL_L, "Chrome", { at = CF(0, 1.82, 3.03) })
		s:text(CF(0, 1.38, 3.06), 2.6, 0.72, "ROLLO", { color = C.white, stroke = false, pad = 0, font = face("Merriweather") })
		s:text(CF(0, -1.5, 3.06), 4.7, 0.7, s:check("label", "SUBMARINO", "SUBMARINA"), { color = C.white, stroke = false, pad = 0, font = face("Montserrat") })
		s:text(CF(0, -2.08, 3.06), 3.2, 0.46, "1000 ft = 300 m", { color = C.white, stroke = false, pad = 0, font = face("Montserrat", Enum.FontWeight.SemiBold) })
		s:text(CF(0, -2.56, 3.06), 2.8, 0.42, "DEEP SEA DIVER", { color = C.white, stroke = false, pad = 0, font = face("Montserrat", Enum.FontWeight.SemiBold) })
		-- hands: ten past ten. The hour hand carries a round disc. Their heights are tight: disc, minute hand, second hand and magnifier have to pass over each other
		local hour = s:limb("HourHand", CF(0, 0, 3.29) * rz(-304), "spin z -1440")
		blade(hour, "rollo.hour", { { -0.75, 0.13 }, { 1.36, 0.17 }, { 1.42, 0.36 }, { 1.58, 0.52 }, { 1.85, 0.6 }, { 2.12, 0.52 }, { 2.28, 0.36 }, { 2.34, 0.24 }, { 2.95, 0 } }, 0.14, STEEL, STEEL_D)
		hour:limb("Glow", CF(), PULSE):cylZ(0, 1.85, 0.06, 0.86, 0.16, LUME, "Neon")
		hour:mesh("rollo.star", function() local t = {}; for i = 0, 2 do t[i + 1] = G.move(G.cube(0.08, 0.46, 0.05), rz(120 * i) * CF(0, 0.22, 0)) end; return G.join(table.unpack(t)) end, STEEL_L, "Chrome", { at = CF(0, 1.85, 0.155) })
		local minute = s:limb("MinuteHand", CF(0, 0, 3.55) * rz(-56), "spin z -240")
		blade(minute, "rollo.minute", { { -0.85, 0.13 }, { 0.9, 0.18 }, { 3.35, 0.3 }, { 4.15, 0 } }, 0.14, STEEL, STEEL_D)
		minute:limb("Glow", CF(), PULSE):mesh("rollo.minutelume", function() return G.extrude({ { -0.09, 1.05 }, { 0.09, 1.05 }, { 0.18, 3.3 }, { 0, 3.65 }, { -0.18, 3.3 } }, 0.16) end, LUME, "Neon", { at = CF(0, 0, 0.04) })
		local second = s:limb("SecondHand", CF(0, 0, 3.73) * rz(-257), "spin z -40")
		second:mesh("rollo.second", function() return G.extrude({ { -0.1, -1.4 }, { 0.1, -1.4 }, { 0.03, 4.45 }, { -0.03, 4.45 } }, 0.1) end, STEEL_L, "Chrome")
		second:cylZ(0, 2.7, 0.02, 0.62, 0.12, STEEL_L, "Chrome")
		second:limb("Glow", CF(), PULSE):cylZ(0, 2.7, 0.05, 0.42, 0.12, LUME, "Neon")
		second:cylZ(0, 0, 0.04, 0.72, 0.28, STEEL, "Chrome")
		-- bracelet: three flat links in every row, the middle ones half a link further. Folding clasp at the back
		s:mesh("rollo.band", function() return band(A, B, ZC, Y0 + 0.4, function(k) return 6.7 - 0.9 * min(1, k / 0.22) end, 0.7, -0.08) end, SHADE, "Smooth")

		strap(A, B, ZC, Y0, N, function(at, i)
			if i < 9 or i > 12 then s:mesh("rollo.mid", function() return link(-1.5, 1.5, 2, 1.3, 0.3) end, LINK_M, "Paint", { at = at, size = V(slim(min(i, N + 1 - i)), 1, 1) }) end
		end)
		strap(A, B, ZC, 5.28, N + 1, function(at, i)
			local k = slim(min(i, N + 2 - i))
			if i < 10 or i > 12 then for _, x in { -1, 1 } do s:mesh("rollo.sidelink", function() return link(-0.98, 0.98, 2, 1.2, 0.3) end, LINK, "Paint", { at = at * CF(x * (0.04 + 2.48 * k), 0, -0.04), size = V(k, 1, 1) }) end end
		end)
		strap(A, B, ZC, Y0, 1, function(at)
			s:mesh("rollo.clasp", function() return G.extrude(G.roundRect(6.6, 8.8, 0.6, 3), 1.5, { bevel = 0.3 }) end, STEEL, "Paint", { at = at * CF(0, 0, 0.12) })
			s:mesh("rollo.lock", function() return G.extrude(G.roundRect(4, 5, 0.5, 3), 0.5, { bevel = 0.16 }) end, STEEL_L, "Chrome", { at = at * CF(0, -0.8, 0.98) })
			s:mesh("rollo.claspsign", function() return shell(2, 0.16) end, STEEL_D, "Smooth", { at = at * CF(0, 0.2, 1.26) * rz(180) })
			s:part(at * CF(0, 2.35, 0.9), 4.8, 0.36, 0.5, STEEL_D, "Smooth")
			for _, x in { -3.36, 3.36 } do s:cylCF(at * CF(x, 0, 0.1), 0.8, 0.3, STEEL_L, "Chrome") end
		end)
		-- cushion inside the strap
		s:shCF("pillow", CF(0, 0, -4.4), 8.6, 17.6, 9.6, CREAM, "Stud")
	end)

	------------------------------------------------------------------------------------------------
	-- a turned body with ribs that faces the viewer (crowns, coin edges): rows = { { radius, z }, ... }, n = ribs, k = depth of the grooves as a share of the radius
	local function ribbed(rows, n, k)
		local t = {}
		for i, q in rows do
			t[i] = {}
			for j = 0, n - 1 do for h, d in { 0, 0.25, 1, 0.25 } do
				local a, r = 2 * pi * (j + (h - 1) / 4) / n, q[1] * (1 - k * d)
				table.insert(t[i], V(cos(a) * r, sin(a) * r, q[2]))
			end end
		end
		return G.loft(t)
	end
	-- roman numbers with thick and thin lines and fine feet: h = height, t = width of a thick line, d = depth. Middle = 0, 0
	local ROMAN = { "I", "II", "III", "IIII", "V", "VI", "VII", "VIII", "IX", "X", "XI", "XII" }
	local function roman(str, h, t, d, tight)
		local wide, thin, list, total = { I = 0.2 * h * (tight or 1), V = 0.42 * h * (tight and 1.12 or 1), X = 0.44 * h * (tight and 1.12 or 1) }, t * (tight and 0.6 or 0.36), {}, 0
		for i = 1, #str do total += wide[string.sub(str, i, i)] end
		local x, y = -total / 2, h / 2
		local function bar(low, high, w) table.insert(list, G.extrude({ { low - w / 2, -y }, { low + w / 2, -y }, { high + w / 2, y }, { high - w / 2, y } }, d)) end
		local function serif(a, b, at) table.insert(list, G.extrude({ { a, at - thin / 2 }, { b, at - thin / 2 }, { b, at + thin / 2 }, { a, at + thin / 2 } }, d)) end
		for i = 1, #str do
			local ch = string.sub(str, i, i)
			local w = wide[ch]
			local a, b, m, up, down = x + t * 0.7, x + w - t * 0.5, x + w / 2, y - thin / 2, -y + thin / 2
			if ch == "I" then bar(m, m, t); serif(x + 0.01, x + w - 0.01, up); serif(x + 0.01, x + w - 0.01, down)
			elseif ch == "V" then bar(m, a, t * 1.1); bar(m, b, thin); serif(x, x + w * 0.62, up); serif(b - t * 0.5, x + w, up)
			else bar(b, a, t * 1.1); bar(a, b, thin); serif(x, x + w * 0.6, up); serif(b - t * 0.5, x + w, up); serif(x, a + t * 0.5, down); serif(x + w * 0.4, x + w, down) end
			x += w
		end
		return G.join(table.unpack(list))
	end

	------------------------------------------------------------------------------------------------
	-- WALTHUM: silver pocket watch, the lid stands open on the left. White enamel dial, blue hands, crown and ring on the right
	Items.add("walthum", { name = "Walthum", family = "Watches", level = "Rare", yaw = -22 }, function(base)
		local SILVER, SILVER_L, SILVER_D, GROOVE, ROSE = c(207, 198, 179), c(178, 171, 158), c(136, 130, 120), c(74, 70, 65), c(188, 135, 68)
		local ENAMEL, PRINT = c(222, 217, 203), c(26, 27, 36)
		local BROWN = Color3.new(0.62, 0.52, 0.42) -- the dark fields of the golden rings
		local blue = base:check("color", true, false)
		local HAND_L, HAND_D = blue and c(20, 56, 148) or c(38, 38, 41), blue and c(10, 29, 90) or c(17, 17, 20)
		-- stand: a foot and a round cradle, the watch sits in its slot and leans back
		local s = base:turn(CF(-0.9, 9.6, -5) * rx(-14)) -- middle of the watch
		base:mesh("walthum.foot", function() return G.scale(G.lathe({ { 0.86, 0 }, { 0.96, 0.04 }, { 1, 0.14 }, { 1, 0.86 }, { 0.96, 0.96 }, { 0.86, 1 } }, { n = 40 }), 5, 1.4, 4.2) end, WALNUT, "Stud", { at = CF(-0.9, 0, -3.1) })
		s:mesh("walthum.cradle", function()
			local list = {}
			for _, q in { { 6.5, -2.8, -2.15 }, { 7.18, -2.15, 1 }, { 6.72, 1, 1.6 } } do
				local t = { { -2.7, -9.1 }, { 2.7, -9.1 }, { 3, -8.2 }, { 4, -6.7 }, { 4.2, -6.2 }, { 4.15, -5.85 }, { 3.95, -5.7 } }
				for _, p in G.arc(0, 0, q[1], 302, 238, 20) do table.insert(t, p) end
				for _, p in { { -3.95, -5.7 }, { -4.15, -5.85 }, { -4.2, -6.2 }, { -4, -6.7 }, { -3, -8.2 } } do table.insert(t, p) end
				table.insert(list, G.move(G.extrude(t, q[3] - q[2]), CF(0, 0, (q[2] + q[3]) / 2)))
			end
			return G.join(table.unpack(list))
		end, WALNUT, "Stud")
		-- case: edge with ribs like a coin, polished rings, domed back with three rings of studs
		s:mesh("walthum.edge", function()
			local out, inn = {}, {}
			for j = 0, 239 do local a = 2 * pi * j / 240; local r = 7.24 - (j % 2) * 0.17; out[j + 1], inn[j + 1] = { cos(a) * r, sin(a) * r }, { cos(a) * 6.5, sin(a) * 6.5 } end
			return G.move(G.frame(out, inn, 1.92), CF(0, 0, -0.52))
		end, SILVER_D, "Glossy", { crease = 24 })
		s:mesh("walthum.groove", function() return ringZ({ { 6.6, -1.44 }, { 7.125, -1.44 }, { 7.125, 0.4 }, { 6.6, 0.4 } }, 120) end, GROOVE, "Flat")
		s:mesh("walthum.bezel", function() return turned(ringZ({ { 6.36, 0.2 }, { 6.88, 0.2 }, { 6.94, 0.54 }, { 6.84, 0.8 }, { 6.62, 0.95 }, { 6.36, 0.92 } }, 64), 118) end, SILVER_L, "Chrome")
		s:mesh("walthum.gold", function() return turned(ringZ({ { 6.02, 0.24 }, { 6.4, 0.2 }, { 6.4, 0.9 }, { 6.32, 0.9 } }, 64), 40, BROWN) end, ROSE, "Chrome")
		s:mesh("walthum.backring", function() return turned(ringZ({ { 6.1, -1.9 }, { 7.06, -1.4 }, { 7.06, -1.62 }, { 6.9, -1.9 }, { 6.62, -2.12 }, { 6.36, -2.27 }, { 6.24, -2.2 } }, 64), 118) end, SILVER_L, "Glossy")
		s:mesh("walthum.back", function() return plateZ({ { 0, -2.72 }, { 2.8, -2.58 }, { 5, -2.34 }, { 6.3, -2.06 }, { 6.3, 0 }, { 0, 0 } }, 48) end, SILVER, "Glossy")
		local dome = G.curve({ { 0, 2.8 }, { 2.8, 2.66 }, { 5, 2.42 }, { 6.3, 2.14 } })
		for i, q in { { 10, 1.66, 3.2 }, { 14, 3.2, 4.7 }, { 18, 4.7, 6.24 } } do studRing(s, "walthum.back" .. i, q[1], q[2], q[3], dome, SILVER, "Stud", ry(180)) end
		-- dial: white enamel, the small dial for the seconds lies deeper. Its studs lie between the numbers, the name and the small dial, so everything reads well
		s:mesh("walthum.dial", function() return G.frame(G.circle(6.1, 64), G.circle(1.98, 64, 0, -3.46), 0.4) end, ENAMEL, "Glossy", { at = CF(0, 0, 0.1) })
		s:mesh("walthum.enamel", function()
			local t = {}
			for _, q in { { 0, 3.96, -23.8, 30.3 }, { 0, 3.96, 149.7, 203.8 }, { -3.46, 2.08, 116.6, 63.4 } } do for _, p in G.arc(0, q[1], q[2], q[3], q[4], 8) do table.insert(t, p) end end
			return G.extrude(t, 0.1)
		end, c(237, 232, 217), "Gloss", { at = CF(0, 0, 0.29) }) -- a little brighter, between its studs it looks like the dial then
		s:cylZ(0, -3.46, 0, 4.1, 0.34, c(212, 207, 193), "Glossy")
		local numbers = s:check("count", 11, 10) -- the small dial takes the place of the VI. In the fake the IX is missing
		s:mesh(numbers == 11 and "walthum.print" or "walthum.print.fake", function()
			local list = {}
			local function track(r, w) table.insert(list, ringZ({ { r, 0.28 }, { r + w, 0.28 }, { r + w, 0.35 }, { r, 0.35 } }, 64)) end
			track(5.84, 0.055); track(5.58, 0.055)
			for m = 0, 59 do table.insert(list, G.move(G.cube(m % 5 == 0 and 0.15 or 0.045, 0.24, 0.07), rz(-6 * m) * CF(0, 5.73, 0.315))) end
			for h = 1, 12 do if h ~= 6 and (numbers == 11 or h ~= 9) then table.insert(list, G.move(roman(ROMAN[h], 1.44, 0.17, 0.07), rz(-30 * h) * CF(0, 4.78, 0.315))) end end
			return G.join(table.unpack(list))
		end, PRINT, "Flat")
		s:mesh("walthum.smallprint", function()
			local list = { ringZ({ { 1.94, 0.3 }, { 2.02, 0.3 }, { 2.02, 0.35 }, { 1.94, 0.35 } }, 48), ringZ({ { 1.76, 0.16 }, { 1.8, 0.16 }, { 1.8, 0.22 }, { 1.76, 0.22 } }, 48), ringZ({ { 1.56, 0.16 }, { 1.6, 0.16 }, { 1.6, 0.22 }, { 1.56, 0.22 } }, 48) }
			for m = 0, 59 do table.insert(list, G.move(G.cube(m % 5 == 0 and 0.07 or 0.03, 0.18, 0.05), rz(-6 * m) * CF(0, 1.68, 0.195))) end
			for i, n in { "10", "20", "30", "40", "50", "60" } do table.insert(list, G.move(digits(n, 0.42, 0.07, 0.05, 0.52, 0.1), rz(-60 * i) * CF(0, 1.26, 0.195))) end
			return G.join(table.unpack(list))
		end, PRINT, "Flat", { at = CF(0, -3.46, 0) })
		s:text(CF(0, 2.5, 0.37), 5, 0.98, s:check("label", "WALTHUM", "WALTHUN"), { color = PRINT, stroke = false, pad = 0, font = face("Merriweather") })
		-- hands: thin with a leaf, ten past ten. The small hand ticks
		local hour = s:limb("HourHand", CF(0, 0, 0.54) * rz(-304), "spin z -1440")
		blade(hour, "walthum.hour", { { -0.3, 0.13 }, { 0.5, 0.12 }, { 1.9, 0.09 }, { 2.25, 0.2 }, { 2.6, 0.33 }, { 2.95, 0.29 }, { 3.3, 0.12 }, { 4.1, 0 } }, 0.1, HAND_L, HAND_D)
		local minute = s:limb("MinuteHand", CF(0, 0, 0.72) * rz(-58), "spin z -240")
		blade(minute, "walthum.minute", { { -0.3, 0.13 }, { 0.5, 0.12 }, { 3.2, 0.09 }, { 3.65, 0.18 }, { 4, 0.28 }, { 4.35, 0.23 }, { 4.7, 0.1 }, { 5.45, 0 } }, 0.1, HAND_L, HAND_D)
		s:cylZ(0, 0, 0.6, 0.9, 0.62, HAND_D, "Smooth")
		s:cylZ(0, 0, 0.92, 0.42, 0.08, SILVER_L, "Chrome")
		local second = s:limb("SecondHand", CF(0, -3.46, 0.36) * rz(-205), "tick z 60 -60")
		second:mesh("walthum.second", function() return G.join(G.extrude({ { -0.06, -0.75 }, { 0.06, -0.75 }, { 0.02, 1.62 }, { -0.02, 1.62 } }, 0.08), G.extrude(G.circle(0.24, 16), 0.12), G.extrude(G.circle(0.13, 12, 0, -0.75), 0.08)) end, HAND_D, "Smooth")
		-- neck, ribbed crown and the ring for the chain, on the right
		local r = s:turn(CF(0, 0, -0.55))
		r:mesh("walthum.neck", function() return polish(G.move(G.lathe({ { 0.95, 6.8 }, { 0.95, 7.62 }, { 0.72, 7.76 }, { 0.62, 7.96 }, { 0.64, 8.28 }, { 1.12, 8.38 }, { 1.16, 8.58 }, { 1.02, 8.72 }, { 1.02, 9.95 }, { 0.7, 10.05 } }, { n = 28 }), rz(-90))) end, SILVER_L, "Chrome")
		r:mesh("walthum.crown", function() return polish(G.move(ribbed({ { 0.6, 0 }, { 1.12, 0.08 }, { 1.42, 0.42 }, { 1.52, 0.98 }, { 1.44, 1.52 }, { 1.16, 1.98 }, { 0.76, 2.24 }, { 0.3, 2.34 } }, 22, 0.11), ry(90)), nil, 30) end, SILVER, "Glossy", { at = CF(9.86, 0, 0) })
		r:mesh("walthum.crowncore", function() return G.move(G.lathe({ { 0.5, 0.06 }, { 1.06, 0.12 }, { 1.35, 0.44 }, { 1.445, 0.98 }, { 1.37, 1.5 }, { 1.1, 1.94 }, { 0.72, 2.18 }, { 0.3, 2.28 } }, { n = 44 }), rz(-90)) end, c(96, 92, 86), "Flat", { at = CF(9.86, 0, 0) })
		for _, y in { -1.06, 1.06 } do r:ball(9.3, y, 0, 0.66, SILVER_L, "Chrome") end
		local bow = r:limb("Bow", CF(9.3, 0, 0) * ry(-16), "turn y 4 5")
		bow:mesh("walthum.bow", function() local t = {}; for i = 0, 34 do local a = rad(-151 + 302 * i / 34); table.insert(t, V(1.9 + cos(a) * 2.26, sin(a) * 2.26, 0)) end; return polish(G.tube(t, 0.3, { n = 12 })) end, SILVER_L, "Chrome")
		-- hinge in three parts on the left, catch for the lid on the right
		s:box(-7.1, -1.5, 0.5, 0.5, 3, 0.8, SILVER_D, "Chrome")
		for _, y in { -1.48, 0.5 } do s:cyl(-7.42, y, 0.98, 0.62, 0.98, SILVER_L, "Chrome") end
		s:box(6.78, -0.85, 0.86, 0.34, 1.7, 0.36, SILVER_D, "Chrome")
		-- lid: two rings of studs outside and inside, polished edge, round badge with our gear on both sides (oval in the fake)
		local hinge = s:limb("Lid", CF(-7.42, 0, 0.98) * ry(-105), "turn y -7 5 up")
		hinge:cyl(0, -0.46, 0, 0.62, 0.92, SILVER, "Chrome")
		hinge:box(0.38, -0.46, 0.2, 0.6, 0.92, 0.4, SILVER, "Chrome")
		local lid = hinge:turn(CF(7.4, 0, 0))
		lid:mesh("walthum.lidrim", function() return turned(ringZ({ { 6.72, -0.06 }, { 7.02, -0.06 }, { 7.1, 0.16 }, { 7.06, 0.45 }, { 6.92, 0.7 }, { 6.66, 0.9 }, { 6.44, 0.96 }, { 6.34, 0.88 }, { 6.34, 0.6 }, { 6.72, 0.4 } }, 64), 52) end, SILVER_L, "Chrome")
		lid:mesh("walthum.lid", function() return plateZ({ { 0, 0.84 }, { 3, 0.8 }, { 4.7, 0.76 }, { 6.3, 0.56 }, { 6.3, 0.76 }, { 4.7, 0.84 }, { 3, 0.9 }, { 2.95, 0.968 }, { 0, 1.06 } }, 48) end, SILVER, "Glossy") -- behind the studs. One sees this and the next one only beside the oval badge
		lid:mesh("walthum.lidmid", function() return plateZ({ { 0, 0.74 }, { 2.95, 0.68 }, { 3, 0.71 }, { 3, 0.86 }, { 0, 0.86 } }, 48) end, c(250, 242, 218), "Glossy")
		local cover = function(r) return 1.06 - r / 32 end
		local dish = G.curve({ { 0, -0.74 }, { 2.6, -0.7 }, { 3.4, -0.65 }, { 4.1, -0.59 }, { 4.7, -0.52 }, { 5.1, -0.46 }, { 5.5, -0.38 }, { 5.85, -0.28 }, { 6.2, -0.14 } })
		local function mirror(x, y) -- pale silver with a soft sheen. Towards the hinge it mirrors the golden ring of the case
			local k = math.clamp((sqrt((x + 1.7) ^ 2 + (y - 0.5) ^ 2) / 6.2 - 0.78) / 0.26, 0, 1)
			return c(209, 198, 161):Lerp(c(255, 247, 224), sheen(V(-x, y, 0), 48, 72, 1.3)):Lerp(c(168, 124, 67), k * k * (3 - 2 * k))
		end
		for i, q in { { 13, 2.96, 4.66 }, { 18, 4.66, 6.36 } } do studRing(lid, "walthum.lid" .. i, q[1], q[2], q[3], cover, SILVER, "Stud") end
		for i, q in { { 13, 2.96, 4.6 }, { 18, 4.6, 6.2 } } do studRing(lid, "walthum.lidin" .. i, q[1], q[2], q[3], dish, mirror, "Chrome", ry(180)) end
		lid:mesh("walthum.lidgold", function() return turned(ringZ({ { 6.42, 0.1 }, { 6.76, 0 }, { 6.76, 0.42 }, { 6.42, 0.5 } }, 64), 130, BROWN) end, ROSE, "Chrome")
		lid:mesh("walthum.lidstep", function() return ringZ({ { 6.16, 0.24 }, { 6.46, 0.16 }, { 6.46, 0.5 }, { 6.16, 0.56 } }, 64) end, c(112, 105, 95), "Flat")
		local round = V(s:check("seams", 1, 0.62), 1, 1) -- narrow, not flat: the lid is seen at an angle, there a flat oval would look round again
		for _, at in { CF(0, 0, 0.98), CF(0, 0, 0.56) * ry(180) } do
			lid:mesh("walthum.badge", function() return turned(plateZ({ { 0, 0.24 }, { 1.98, 0.22 }, { 1.98, 0.14 }, { 2.2, 0.14 }, { 2.2, 0.36 }, { 2.82, 0.32 }, { 3, 0.14 }, { 3, -0.2 }, { 0, -0.2 } }, 64), 60, Color3.new(0.78, 0.74, 0.65)) end, c(214, 208, 194), "Glossy", { at = at, size = round })
			lid:mesh("walthum.sign", function()
				local leaf = G.extrude({ { -0.3, 0 }, { -0.12, -0.12 }, { 0.2, -0.1 }, { 0.42, 0.1 }, { 0.12, 0.08 }, { -0.1, 0.16 } }, 0.1)
				return G.join(G.move(G.frame(G.gear(10, 1.05, 0.8), G.circle(0.42, 40), 0.16), CF(0, 0, 0.28)), G.move(G.spin(leaf, 10, "z", function() return G.move(leaf, CF(0, 1.5, 0)) end), CF(0, 0, 0.25)), ringZ({ { 1.99, 0.1 }, { 2.19, 0.1 }, { 2.19, 0.2 }, { 1.99, 0.2 } }, 48), G.move(G.spin(nil, 8, "z", function() return G.move(G.extrude(G.circle(0.1, 10), 0.1), CF(0, 2.5, 0)) end), CF(0, 0, 0.34)))
			end, c(116, 111, 102), "Flat", { at = at, size = round })
		end
		-- back: a small plate with the gear
		s:cylZ(0, 0, -2.84, 3.4, 0.24, SILVER_L, "Glossy")
		s:mesh("walthum.backsign", function() return G.frame(G.gear(10, 1.05, 0.8), G.circle(0.42, 40), 0.12) end, c(116, 111, 102), "Flat", { at = CF(0, 0, -2.99) })
	end)

	------------------------------------------------------------------------------------------------
	-- raised letters, drawn like the numbers above
	local LETTERS = {
		A = { { { 0, 0 }, { 0.5, 1 }, { 1, 0 } }, { { 0.2, 0.34 }, { 0.8, 0.34 } } },
		C = { { { 1, 0.8 }, { 0.8, 0.96 }, { 0.5, 1 }, { 0.2, 0.93 }, { 0, 0.7 }, { 0, 0.3 }, { 0.2, 0.07 }, { 0.5, 0 }, { 0.8, 0.04 }, { 1, 0.2 } } },
		I = { { { 0.5, 0 }, { 0.5, 1 } } },
		K = { { { 0, 0 }, { 0, 1 } }, { { 1, 1 }, { 0.04, 0.4 } }, { { 0.34, 0.6 }, { 1, 0 } } },
		L = { { { 0, 1 }, { 0, 0 }, { 1, 0 } } },
		N = { { { 0, 0 }, { 0, 1 }, { 1, 0 }, { 1, 1 } } },
		O = { DIGITS["0"][1] },
		P = { { { 0, 0 }, { 0, 1 }, { 0.7, 1 }, { 1, 0.87 }, { 1, 0.6 }, { 0.7, 0.46 }, { 0.04, 0.46 } } },
		R = { { { 0, 0 }, { 0, 1 }, { 0.7, 1 }, { 1, 0.87 }, { 1, 0.62 }, { 0.7, 0.48 }, { 0.04, 0.48 } }, { { 0.5, 0.48 }, { 1, 0 } } },
		T = { { { 0.5, 0 }, { 0.5, 1 } }, { { 0, 1 }, { 1, 1 } } },
		Y = { { { 0, 1 }, { 0.5, 0.48 }, { 1, 1 } }, { { 0.5, 0.5 }, { 0.5, 0 } } },
	}
	local function letter(ch, w, h, t, d) -- w, h = size, t = width of the lines, d = depth. Middle = 0, 0
		local list = {}
		for _, st in LETTERS[ch] do
			local pts = {}
			for k, p in ipairs(st) do pts[k] = { -w / 2 + t / 2 + p[1] * (w - t), -h / 2 + t / 2 + p[2] * (h - t) } end
			table.insert(list, line(pts, t, d, st.closed))
		end
		return G.join(table.unpack(list))
	end
	-- a word on a circle around 0, 0, the middle at the top: r = radius, gap = between the letters, space = width of an empty place
	local function roundWord(str, r, w, h, t, d, gap, space)
		local list, total = {}, -gap
		local function wide(ch) return ch == " " and space or ch == "I" and t or w end
		for i = 1, #str do total += wide(string.sub(str, i, i)) + gap end
		local x = -total / 2
		for i = 1, #str do
			local ch = string.sub(str, i, i)
			local k = wide(ch)
			if ch ~= " " then table.insert(list, G.move(letter(ch, w, h, t, d), rz(-math.deg((x + k / 2) / r)) * CF(0, r, 0))) end
			x += k + gap
		end
		return G.join(table.unpack(list))
	end
	-- points of a smooth bow from p to q that goes through m in the middle
	local function through(p, m, q, n)
		local t, cx, cy = {}, 2 * m[1] - (p[1] + q[1]) / 2, 2 * m[2] - (p[2] + q[2]) / 2
		for i = 0, n do local k = i / n; t[i + 1] = { (1 - k) ^ 2 * p[1] + 2 * k * (1 - k) * cx + k * k * q[1], (1 - k) ^ 2 * p[2] + 2 * k * (1 - k) * cy + k * k * q[2] } end
		return t
	end
	-- a flat band along such points, w0, w1, w2 = its width at the start, in the middle and at the end
	local function ribbon(pts, w0, w1, w2, d, bevel)
		local n, L, R = #pts, {}, {}
		for i, p in pts do
			local a, b, k = pts[max(i - 1, 1)], pts[min(i + 1, n)], (i - 1) / (n - 1)
			local dx, dy = b[1] - a[1], b[2] - a[2]
			local l = sqrt(dx * dx + dy * dy)
			local w = (2 * (k - 0.5) * (k - 1) * w0 + 4 * k * (1 - k) * w1 + 2 * k * (k - 0.5) * w2) / 2
			L[i], R[i] = { p[1] - dy / l * w, p[2] + dx / l * w }, { p[1] + dy / l * w, p[2] - dx / l * w }
		end
		for i = n, 1, -1 do table.insert(L, R[i]) end
		return G.extrude(L, d, { bevel = bevel })
	end
	-- a gear that faces the viewer: n square teeth, r = the circle where it meets its neighbour, m = spokes, rim = width of the ring, hub = radius of the middle, d = thick. One tooth points to +x
	local function wheel(n, r, m, rim, hub, d)
		local o, i, list = {}, {}, {}
		for k = 0, n - 1 do for _, q in { { -0.26, -0.11 }, { -0.19, 0.1 }, { 0.19, 0.1 }, { 0.26, -0.11 } } do
			local a = 2 * pi * (k + q[1]) / n
			table.insert(o, { cos(a) * (r + q[2]), sin(a) * (r + q[2]) }); table.insert(i, { cos(a) * (r - rim), sin(a) * (r - rim) })
		end end
		list = { G.frame(o, i, d), G.extrude(G.circle(hub, 20), d + 0.08) }
		for k = 1, m do table.insert(list, G.move(G.cube(r - rim - hub + 0.12, 0.13 * r + 0.06, d * 0.8), rz(360 * k / m) * CF((r - rim + hub) / 2, 0, 0))) end
		return G.join(table.unpack(list))
	end
	-- how far a wheel has to be turned, so that its teeth fall into the gaps of its neighbour: a = turn of the neighbour, n1, n2 = teeth, dir = direction from the neighbour to this wheel
	local function meshing(a, n1, n2, dir) return dir + 180 - (0.5 - ((dir - a) * n1 / 360) % 1) * 360 / n2 end
	local function polar(r, deg, from) return { (from and from[1] or 0) + cos(rad(deg)) * r, (from and from[2] or 0) + sin(rad(deg)) * r } end
	-- an eight-sided line around 0, 0 with n points on every side, h = half width. Flat sides left, right, top and bottom
	local function eight(h, n, i) local a = -22.5 + 45 * (i - 1) / n; return h / cos(rad((a + 22.5) % 45 - 22.5)), a end

	------------------------------------------------------------------------------------------------
	-- ROYAL ACORN: eight-sided steel ring with 8 golden screws, no dial: one looks into the turning golden wheels
	Items.add("royalacorn", { name = "Royal Acorn", family = "Watches", level = "Legendary", yaw = -28 }, function(base)
		foot(base, 9, 13)
		local s = base:turn(CF(0, 12.5, 0) * rx(-10) * CF(0, 0, 3.4)) -- middle of the opening, leaning back
		local GOLD_L, GOLD, GOLD_D, DEEP = c(188, 128, 78), c(164, 103, 58), c(106, 66, 40), c(24, 19, 23)
		local RUBY, INK, DARK = s:check("color", c(136, 6, 48), c(14, 52, 168)), c(24, 24, 30), c(44, 40, 35)
		local METAL, METAL_P, SHINY, SHADE = c(152, 143, 128), c(142, 133, 119), c(202, 194, 180), c(84, 78, 70) -- a warm steel, the sky makes it blue again. P = the same steel where it has no studs
		-- case: stands out behind the slanted sides of the ring, polished line on its edge
		local E, X, M, Y = 5, 7.42, 3.3, 7.8 -- half width at the top, in the middle, height where it starts to get narrower, half height
		local function case(fn) -- fn(x, y, k, xi) = points of the case at the point x, y of its outline, k = so far in is the hole, xi = x where the front starts
			local t, eck = {}, { { X, -M }, { X, M }, { E, Y }, { -E, Y }, { -X, M }, { -X, -M }, { -E, -Y }, { E, -Y } }
			for i, p in eck do local q = eck[i % 8 + 1]; for n = 0, 7 do
				local x, y = lerp(p[1], q[1], n / 8), lerp(p[2], q[2], n / 8)
				table.insert(t, fn(x, y, 5.75 / sqrt(x * x + y * y), abs(y) > Y - 0.01 and x * (E - 0.3) / E or x - math.sign(x) * 0.3))
			end end
			return G.loft(t, { closed = true })
		end
		s:mesh("acorn.case", function() return case(function(x, y, k, xi) return { V(x * k, y * k, -1.35), V(x, y, -1.35), V(x, y, 0.75), V(xi, y, 1.05), V(x * k, y * k, 1.05) } end) end, METAL, "Paint", { crease = 25 })
		s:mesh("acorn.front", function() return case(function(x, y, k, xi) k *= 1.03; return { V(x * k, y * k, 0.95), V(xi, y * 1.005, 0.95), V(xi, y * 1.005, 1.08), V(x * k, y * k, 1.08) } end) end, METAL_P, "Glossy", { crease = 25 }) -- only its four corners show beside the ring, too small for studs
		-- the eight-sided ring: dark seal, flat face, polished slanted edge. The straight sides shine, the slanted ones mirror the dark, as in the photo (dark steel: pure black looked like a missing piece)
		local function rim(h, k, w) -- a point of the eight-sided line: k = side (0 right, 2 top), w = 0 to 1 along it, h = half width. The sides are not quite straight, they bulge a little. Gives radius and angle
			local d, q = h + (k % 4 == 2 and 0.2 or 0.1) * 4 * w * (1 - w), h * math.tan(rad(22.5)) * (2 * w - 1)
			return sqrt(d * d + q * q), rad(45 * k) + math.atan2(q, d)
		end
		local function at8(h, k, w, z) local r, a = rim(h, k, w); return V(cos(a) * r, sin(a) * r, z) end
		s:mesh("acorn.seal", function() local t = {}; for i = 0, 31 do local k, w = i // 4, i % 4 / 4; t[i + 1] = { at8(6.2, k, w, 0.9), at8(7.36, k, w, 0.9), at8(7.36, k, w, 1.3), at8(6.2, k, w, 1.3) } end; return G.loft(t, { closed = true }) end, DARK, "Flat", { crease = 20 })
		s:mesh("acorn.face", function()
			local t = {}
			for i = 0, 63 do
				local r, a = rim(6.9, i // 8, i % 8 / 8)
				t[i + 1] = {}
				for k, q in { { 5.95, 1.28 }, { r, 1.28 }, { r, 2.1 }, { 5.95, 2.1 } } do t[i + 1][k] = V(cos(a) * q[1], sin(a) * q[1], q[2]) end
			end
			return G.loft(t, { closed = true })
		end, c(130, 122, 109), "Glossy")
		-- the front of an eight-sided ring: three studs on every side, the corners with the screws are plain. l = length of one piece, r = radius of the hole, h = half width of the ring, bulge(k) = how far side k is bent out, dark = tone of the dark fields, back = true: it looks to the back
		local function eightRing(name, l, r, h, bulge, z, color, dark, back)
			local X, turn = h * math.tan(rad(22.5)), back and ry(180) or CF()
			local function line8(k, x) return h + bulge(k) * (1 - (x / X) ^ 2) end
			local function tone(p) return dark:Lerp(FULL, sheen(p, 125, 64)) end
			local function shade(q, m) return Color3.new(color.R * q.R * m, color.G * q.G * m, color.B * q.B * m) end
			for k = 0, 7 do for i = -1, 1 do
				local F, piece = patch(function(u, v) local x = l * (i + u - 0.5); return V(x, lerp(sqrt(r * r - x * x), line8(k, x), v), z) end, { 0, 0.5, 1 }, { 0, 1 }, 0.3)
				s:mesh(name .. i + 2 .. (bulge(k) > 0.1 and "b" or "a"), piece, shade(tone(rz(45 * k) * V(l * i, h, 0)), 1), "Chrome", { at = turn * rz(45 * k) * F })
			end end
			s:mesh(name .. "corners", function()
				local list, x0 = {}, 1.5 * l
				local a0 = math.deg(math.asin(x0 / r))
				for k = 0, 7 do
					local t = {}
					for n, e in { 0, 0.5, 1, 0.5, 0 } do
						local to = n > 3
						local x, a, side = lerp(x0, X, e), lerp(a0, 22.5, e), rz(45 * (to and k + 1 or k))
						local p, q = side * rz(to and -a or a) * V(0, r, z), side * V(to and x or -x, line8(to and k + 1 or k, x), z)
						t[n] = { p, q, q - V(0, 0, 0.3), p - V(0, 0, 0.3) }
					end
					table.insert(list, G.loft(t))
				end
				return paint(G.join(table.unpack(list)), tone, 20)
			end, shade(FULL, 0.95), "Glossy", { at = turn })
		end
		eightRing("acorn.face", 1.42, 5.97, 6.985, function(k) return k % 4 == 0 and 0.2 or 0.1 end, 2.3, c(142, 134, 121), Color3.new(0.86, 0.85, 0.83))
		local function side(k) -- one side of the slanted edge, the slanted ones in fine steps
			local t, n = {}, k % 2 == 0 and 4 or 20
			for i = 0, n do local w = i / n; t[i + 1] = { at8(6.8, k, w, 1.2), at8(7.64, k, w, 1.2), at8(7.64, k, w, 1.62), at8(6.985, k, w, 2.3), at8(6.8, k, w, 2.2) } end
			return G.loft(t)
		end
		local LIGHT, SHADOW = Color3.new(0.74, 0.72, 0.68), Color3.new(SHADE.R / SHINY.R, SHADE.G / SHINY.G, SHADE.B / SHINY.B)
		s:mesh("acorn.edge", function()
			local rows, list = {}, {}
			for k = 0, 7 do list[k + 1] = side(k) end
			for i, y in { -Y - 0.04, -M, M, Y + 0.04 } do local w = abs(y) == M and X or E; rows[i] = { y, -w, w, 1.05, -1.35 } end
			table.insert(list, shineEdge(rows, 0.3, 1)); table.insert(list, shineEdge(rows, 0.3, -1))
			return paint(G.join(table.unpack(list)), function(p) -- on the slanted sides the light runs out softly to the right and to the left
				local bright, a = LIGHT:Lerp(FULL, sheen(p, 104, 64)), math.deg(math.atan2(p.Y, p.X)) % 360
				local k = math.floor(a / 45 + 0.5)
				if k % 2 == 0 or p.Z < 1.15 then return bright end
				local w = 0.5 + 0.5 * math.tan(rad(a - 45 * k)) / math.tan(rad(22.5))
				if k == 3 or k == 5 then w = 1 - w end
				w = math.clamp((w - 0.22) / 0.56, 0, 1)
				return SHADOW:Lerp(bright, w * w * (3 - 2 * w))
			end, 20)
		end, SHINY, "Glossy")
		-- 8 golden screws, six-sided with a slot that follows the circle. In the fake one corner is empty
		local screws = s:check("count", 8, 7)
		local function corners(fn) local t = {}; for i = 0, 7 do if screws == 8 or i ~= 7 then table.insert(t, G.move(fn(), rz(22.5 + 45 * i) * CF(6.8, 0, 0))) end end; return G.join(table.unpack(t)) end
		s:mesh(screws == 8 and "acorn.screws" or "acorn.screws.fake", function() return corners(function() return G.move(G.extrude(G.poly(6, 0.42, 0), 0.3, { bevel = 0.05 }), CF(0, 0, 2.24)) end) end, GOLD_L, "Chrome")
		s:mesh(screws == 8 and "acorn.slots" or "acorn.slots.fake", function() return corners(function() return G.join(G.move(G.extrude(G.poly(6, 0.47, 0), 0.3), CF(0, 0, 2.2)), G.move(G.cube(0.13, 0.7, 0.1), CF(0, 0, 2.355))) end) end, INK, "Smooth")
		-- opening: golden wall, golden ring with minute lines, steel bars, name
		s:mesh("acorn.wall", function() return turned(ringZ({ { 5.72, 1.2 }, { 6, 1.2 }, { 6, 2.14 }, { 5.93, 2.14 } }, 72), 128, Color3.new(0.5, 0.42, 0.36)) end, c(206, 126, 68), "Chrome")
		local name = s:check("label", "ROYAL ACORN", "ROYAL ACRON")
		s:mesh(name == "ROYAL ACORN" and "acorn.name" or "acorn.name.fake", function() return roundWord(name, 5.27, 0.37, 0.64, s.rec and 0.15 or 0.105, 0.07, 0.1, 0.17) end, INK, "Smooth", { at = CF(0, 0, 1.365) })

		-- THE WORKS, from the bottom up: dark ground, plate with wheels that stand still, lower wheels, upper wheels, bridges with stones, steel levers
		s:cylZ(0, 0, -0.9, 11.4, 0.2, DEEP, "Flat")
		s:mesh("acorn.plate", function() -- no studs in here, one could not tell the wheels from each other any more
			local list = { ringZ({ { 4.3, -0.74 }, { 5.72, -0.74 }, { 5.72, 1.04 }, { 5.45, 1.04 }, { 5.45, -0.5 }, { 4.3, -0.5 } }, 48), G.move(G.extrude(G.circle(1.3, 24), 0.24), CF(0, 0, -0.62)) }
			for i = 0, 6 do local e = polar(4.5, 25 + i * 360 / 7); local m = polar(2.7, 25 + 14 + i * 360 / 7); table.insert(list, G.move(ribbon(through({ 0, 0 }, m, e, 6), 0.7, 0.6, 1.2, 0.24, 0), CF(0, 0, i % 2 == 0 and -0.67 or -0.7))) end
			table.insert(list, G.move(wheel(20, 1.8, 5, 0.3, 0.3, 0.2), CF(3.05, -1.75, -0.4)))
			table.insert(list, G.move(wheel(18, 1.6, 5, 0.26, 0.3, 0.2), CF(-2.95, 1.75, -0.4)))
			return G.join(table.unpack(list))
		end, c(100, 62, 38), "Flat")
		-- nine wheels in one chain. All teeth have the same size and all rims the same speed, so they really work together
		local loose = s:check("seams", false, true) -- in the fake the big wheel at 5 o'clock hangs free and stands still
		local BEAT, UP, LOW = 0.6, 0.6, 0.06 -- seconds for one tooth, height of the upper and the lower wheels
		local pB, pD, pF = polar(43 / 15, 53), polar(39 / 15, -58), polar(33 / 15, 150)
		local pE, pH, pI, pJ = polar(36 / 15, 215, pD), polar(30 / 15, 80, pF), polar(30 / 15, 205, pF), polar(40 / 15, -55, pB)
		local pK = polar(24 / 15, -62, pJ)
		local aB, aD, aF = meshing(0, 15, 28, 53), meshing(0, 15, 24, -58), meshing(0, 15, 18, 150)
		local aE, aH, aI, aJ = meshing(aD, 24, 12, 215), meshing(aF, 18, 12, 80), meshing(aF, 18, 12, 205), meshing(aB, 28, 12, -55)
		local aK = meshing(aJ, 12, 12, -62)
		local function turning(id, p, a, z, n, way) return s:limb(id, CF(p[1], p[2], z) * rz(a), way and string.format("spin z %g", way * n * BEAT)) end
		local function small(id, p, a, z, way, col) turning(id, p, a, z, 12, way):mesh("acorn.wheel12", function() return relief(wheel(12, 0.8, 3, 0.24, 0.24, 0.28), 1) end, col, "Chrome") end
		local wC = turning("WheelC", { 0, 0 }, 0, UP, 15, -1)
		for _, z in { 0, LOW - UP } do wC:mesh("acorn.wheel15", function() return relief(wheel(15, 1, 4, 0.26, 0.4, 0.28), 1) end, GOLD, "Chrome", { at = CF(0, 0, z) }) end
		local drum = turning("Barrel", pB, aB, LOW, 28, 1)
		drum:mesh("acorn.wheel28", function() return G.join(wheel(28, 28 / 15, 0, 0.5, 0.3, 0.28), G.move(plateZ({ { 0, -0.1 }, { 1.58, -0.1 }, { 1.58, 0.42 }, { 1.48, 0.5 }, { 0, 0.5 } }, 36), CF())) end, c(38, 36, 38), "Flat")
		drum:mesh("acorn.coils", function()
			local list = {}
			for k = 0, 2 do for i, r in { 0.72, 0.94, 1.16, 1.38 } do table.insert(list, line(G.arc(0, 0, r, k * 120 + i * 9, k * 120 + i * 9 + 78, 8), 0.1, 0.08)) end end
			return G.join(table.unpack(list))
		end, c(132, 129, 128), "Chrome", { at = CF(0, 0, 0.51) })
		local far = polar(1.15, -11.5, pD)
		local wD = loose and s:limb("WheelD", CF(far[1], far[2], UP) * CFrame.fromAxisAngle(V(0.2, 0.98, 0).Unit, rad(15)) * rz(aD)) or turning("WheelD", pD, aD, UP, 24, 1)
		wD:mesh("acorn.wheel24", function() return relief(G.join(wheel(24, 1.6, 5, 0.3, 0.44, 0.28), ringZ({ { 0.3, 0 }, { 0.5, 0 }, { 0.5, 0.3 }, { 0.42, 0.36 }, { 0.3, 0.3 } }, 18)), 1) end, GOLD_L, "Chrome")
		wD:ball(0, 0, 0.16, 0.64, RUBY, "Gloss")
		turning("WheelF", pF, aF, UP, 18, 1):mesh("acorn.wheel18", function() return relief(wheel(18, 1.2, 4, 0.26, 0.36, 0.28), 1) end, GOLD, "Chrome")
		small("WheelE", pE, aE, UP, -1, GOLD); small("WheelH", pH, aH, UP, -1, GOLD_L); small("WheelI", pI, aI, UP, -1, GOLD)
		small("WheelJ", pJ, aJ, LOW, -1, GOLD); small("WheelK", pK, aK, LOW, 1, GOLD_L)
		-- balance wheel at 8 o'clock: swings to and fro, with a fine spring below
		local pW = { -2.4, -1.9 }
		local swing = s:limb("Balance", CF(pW[1], pW[2], 0.5), "turn z 60 2")
		swing:mesh("acorn.balance", function()
			local list = { ringZ({ { 1.26, -0.1 }, { 1.52, -0.1 }, { 1.52, 0.16 }, { 1.26, 0.16 } }, 36), ringZ({ { 1.32, -0.42 }, { 1.5, -0.42 }, { 1.5, -0.3 }, { 1.32, -0.3 } }, 36), G.extrude(G.circle(0.3, 14), 0.3) }
			for i = 0, 2 do table.insert(list, G.move(G.cube(1.3, 0.24, 0.16), rz(90 + 120 * i) * CF(0.68, 0, 0.02))) end
			for i = 0, 5 do table.insert(list, G.move(G.extrude(G.circle(0.16, 10), 0.34), rz(30 + 60 * i) * CF(1.4, 0, 0.04))) end
			return G.join(table.unpack(list))
		end, c(208, 150, 100), "Chrome")
		swing:mesh("acorn.spring", function() local t = {}; for i = 0, 48 do local a = 2 * pi * i / 16; local r = 0.4 + 0.62 * i / 48; t[i + 1] = V(cos(a) * r, sin(a) * r, 0) end; return G.tube(t, 0.035, { n = 4 }) end, c(150, 150, 156), "Smooth", { at = CF(0, 0, -0.2) })
		-- bridges: bright gold, they carry the stones. One piece with the minute ring and small cups for steel pins
		local pX, R = { -3.08, 2.62 }, 4.94
		local stones = { pB, pF, pH, pX, pI, pW, pE, pJ }
		local pins = { { 3.98, -2.44 }, { 3.42, -3.18 }, { 2.7, -3.82 }, { -4.24, 1.72 } }
		s:mesh("acorn.bridges", function()
			local list = { ringZ({ { 4.78, 1.02 }, { 5.8, 1.02 }, { 5.8, 1.35 }, { 4.84, 1.35 }, { 4.78, 1.29 } }, 72) }
			local function arm(p, m, q, w0, w1, w2) table.insert(list, G.move(ribbon(through(p, m, q, 7), w0, w1, w2, 0.26, 0.05), CF(0, 0, 1.06))) end
			for _, p in stones do table.insert(list, G.move(ringZ({ { 0.33, 0.92 }, { 0.6, 0.92 }, { 0.6, 1.23 }, { 0.53, 1.3 }, { 0.4, 1.3 }, { 0.33, 1.23 } }, 16), CF(p[1], p[2], 0))) end
			for _, p in pins do table.insert(list, G.move(ringZ({ { 0.2, 0.9 }, { 0.4, 0.9 }, { 0.4, 1.24 }, { 0.2, 1.24 } }, 12), CF(p[1], p[2], 0))) end
			arm(polar(R, 95), { 0.92, 3.72 }, pB, 1.05, 0.5, 0.62); arm(pB, { 2.84, 1.2 }, polar(R, 13), 0.62, 0.5, 1.05) -- S over the barrel
			arm(polar(R, 187), pW, polar(R, 249), 1.2, 0.62, 1.2) -- over the balance wheel
			arm(polar(R, 110), { -1.72, 3.8 }, pH, 0.8, 0.44, 0.5); arm(pH, { -2.05, 2.05 }, pF, 0.5, 0.42, 0.5); arm(pF, { -2.7, 1.9 }, pX, 0.5, 0.42, 0.5); arm(pX, { -3.4, 3.02 }, polar(R, 137), 0.5, 0.46, 0.8)
			arm(polar(R, 175), { -4.3, 0.36 }, pI, 0.8, 0.5, 0.5)
			arm(polar(R, 262), { -0.85, -4.15 }, pE, 0.8, 0.46, 0.5); arm(pE, { 0.2, -4.1 }, polar(R, 281), 0.5, 0.46, 0.8)
			arm(polar(R, -9), { 4.05, -0.42 }, pJ, 0.8, 0.46, 0.5)
			return relief(G.join(table.unpack(list)), function(p) return p.Z > 1.34 and 0.8 + 0.16 * sheen(p, 128, 72) or 0.9 end)
		end, c(209, 143, 87), "Glossy")
		s:mesh("acorn.stones", function() local t = {}; for i, p in stones do t[i] = G.move(plateZ({ { 0.37, 0.95 }, { 0.37, 1.21 }, { 0.22, 1.33 }, { 0, 1.38 } }, 16), CF(p[1], p[2], 0)) end; return G.join(table.unpack(t)) end, RUBY, "Glossy")
		-- steel: hour bars, two big screws on the balance bridge, small ones, two bent levers on the right
		local bolts = { { -3.78, -1.02, 0.38, 20 }, { -2.02, -3.4, 0.38, 75 }, { -0.24, 4.3, 0.2, 40 }, { 4.0, 0.98, 0.19, 100, 0.1 }, { 3.92, -0.86, 0.19, 10, 0.1 }, { 0.78, -4.36, 0.2, 60 }, { -1.56, 4.24, 0.18, 0 }, { 2.62, -3.02, 0.2, 130, 0.02 } }
		s:mesh("acorn.steel", function()
			local list = {
				G.move(ribbon(through({ 4.62, -1.2 }, { 3.2, -1.72 }, { 2.66, -2.9 }, 12), 0.42, 0.36, 0.6, 0.2, 0.04), CF(0, 0, 1.13)), G.move(G.extrude(G.circle(0.42, 18), 0.2, { bevel = 0.04 }), CF(2.62, -3.02, 1.13)),
				G.move(ribbon(through({ 3.94, 1.06 }, { 4.66, 0.1 }, { 3.86, -0.94 }, 12), 0.46, 0.34, 0.5, 0.18, 0.04), CF(0, 0, 1.24)),
				G.spin(nil, 12, "z", function(i) return i > 1 and G.move(G.extrude(G.roundRect(0.3, 0.68, 0.1, 2), 0.3, { bevel = 0.09 }), CF(0, 5.3, 1.4)) end),
			}
			for _, q in bolts do table.insert(list, G.move(plateZ({ { q[3], 1.13 }, { q[3], 1.28 }, { q[3] - 0.05, 1.32 }, { 0, 1.32 } }, 14), CF(q[1], q[2], q[5] or 0))) end
			for _, p in pins do table.insert(list, G.move(plateZ({ { 0.21, 0.9 }, { 0.21, 1.14 }, { 0, 1.14 } }, 12), CF(p[1], p[2], 0))) end
			return relief(G.join(table.unpack(list)), 0.92)
		end, c(200, 192, 178), "Chrome")
		s:mesh("acorn.ink", function() -- minute lines and the slots of these screws
			local t = {}
			for m = 5, 55 do if m % 5 ~= 0 then table.insert(t, G.move(G.cube(0.075, 0.46, 0.06), rz(-6 * m) * CF(0, 5.48, 1.36))) end end
			for _, q in bolts do table.insert(t, G.move(G.cube(q[3] * 1.7, 0.09, 0.05), CF(q[1], q[2], 1.315 + (q[5] or 0)) * rz(q[4]))) end
			return G.join(table.unpack(t))
		end, INK, "Smooth")

		-- hands: steel bars, narrow at the middle, with a light stripe
		local PALE, HAND_L, HAND_D = c(214, 207, 195), c(178, 170, 157), c(96, 90, 82)
		local hour = s:limb("HourHand", CF(0, 0, 1.7) * rz(-304), "spin z -1440")
		blade(hour, "acorn.hour", { { 0, 0.12 }, { 0.7, 0.13 }, { 1.5, 0.25 }, { 3, 0.27 }, { 3.24, 0.2 }, { 3.36, 0 } }, 0.16, HAND_L, HAND_D)
		hour:part(CF(0, 2.2, 0.06), 0.2, 1.5, 0.1, PALE, "Smooth")
		local minute = s:limb("MinuteHand", CF(0, 0, 1.9) * rz(-47), "spin z -240")
		blade(minute, "acorn.minute", { { 0, 0.11 }, { 0.8, 0.12 }, { 1.8, 0.22 }, { 4.7, 0.22 }, { 4.98, 0.16 }, { 5.1, 0 } }, 0.16, HAND_L, HAND_D)
		minute:part(CF(0, 3.3, 0.06), 0.16, 2.6, 0.1, PALE, "Smooth")
		local second = s:limb("SecondHand", CF(0, 0, 2.06) * rz(-212), "spin z -40")
		second:mesh("acorn.second", function() return G.join(G.extrude({ { -0.07, 0 }, { 0.07, 0 }, { 0.035, 5.3 }, { -0.035, 5.3 } }, 0.08), G.extrude(G.circle(0.3, 20), 0.2)) end, PALE, "Chrome")
		s:cylZ(0, 0, 1.42, 0.74, 1.24, METAL, "Chrome")
		-- crown with six sides
		s:cylX(7.7, 0, 0, 1.7, 0.9, DARK, "Smooth")
		s:mesh("acorn.crown", function() return polish(G.move(G.extrude(G.poly(6, 1.26, 30), 1.3, { bevel = 0.16 }), ry(90)), nil, 20) end, c(186, 176, 159), "Chrome", { at = CF(8.25, 0, 0) })
		s:cylX(8.89, 0, 0, 1.4, 0.12, SHINY, "Chrome")
		-- back: eight-sided plate with steel screws, a golden weight swings behind the window
		s:mesh("acorn.back", function()
			local t = {}
			for i = 1, 64 do
				t[i] = {}
				local r, a = eight(6.75, 8, i)
				for k, q in { { 5.1, -1.3 }, { r, -1.3 }, { r, -1.42 }, { r - 0.4, -1.7 }, { r - 0.45, -1.56 }, { 5.1, -1.56 } } do t[i][k] = V(cos(rad(a)) * q[1], sin(rad(a)) * q[1], q[2]) end
			end
			local list = { G.loft(t, { closed = true }) }
			for i = 0, 7 do table.insert(list, G.move(plateZ({ { 0.42, -1.6 }, { 0.42, -1.78 }, { 0.36, -1.82 }, { 0, -1.82 } }, 16), rz(22.5 + 45 * i) * CF(5.95, 0, 0))) end
			return G.join(table.unpack(list))
		end, c(190, 182, 168), "Glossy", { crease = 20 })
		eightRing("acorn.back", 1.14, 5.14, 6.35, function() return 0 end, 1.7, SHINY, FULL, true)
		s:mesh("acorn.backslots", function() local t = {}; for i = 0, 7 do t[i + 1] = G.move(G.join(G.move(G.cube(0.12, 0.7, 0.05), CF(0, 0, -1.82)), G.move(G.extrude(G.circle(0.52, 14), 0.1), CF(0, 0, -1.68))), rz(22.5 + 45 * i) * CF(5.95, 0, 0) * rz(35)) end; return G.join(table.unpack(t)) end, c(104, 98, 88), "Flat") -- gray, black ones show as loose dots from the side
		for _, x in { -3.95, 3.95 } do s:mesh("acorn.wheel18", function() return relief(wheel(18, 1.2, 4, 0.26, 0.36, 0.28), 1) end, GOLD_L, "Chrome", { at = CF(x, 1.7, -1.12) * ry(180) }) end
		local rotor = s:limb("Rotor", CF(0, 0, -1.62), "turn z 45 7")
		local R1, plate = patch(function(u, v) local a, r = rad(19.6 * (u - 0.5)), lerp(3.7, 5, v); return V(sin(a) * r, cos(a) * r, 0.1) end, { 0, 0.5, 1 }, { 0, 1 }, 0.24)
		for i = 1, 10 do rotor:mesh("acorn.rotor", plate, GOLD, "Chrome", { at = ry(180) * rz(180 + 19.6 * (i - 5.5)) * R1 }) end

		-- bracelet: grows out of the case and gets narrower, two small blocks join the links. Polished slanted edges
		local A, B, ZC, Y0, N = 10.5, 6, -4.7, 7.72, 18
		local at = {}
		strap(A, B, ZC, Y0, N, function(cf, i) at[i] = cf end)
		local half = { 4.98, 4.62, 4.28, 3.96, 3.66, 3.4, 3.3 }
		local function wide(k) return half[min(k, 7)] end -- half width at the k-th gap, counted from the case
		local function skip(i) return i > 7 and i < 12 end -- the clasp takes this place
		local function ends(i) -- half width of its flat front, of its lower end and of its upper end. +y runs from the upper to the lower end of the strap
			local k = min(i, N + 1 - i)
			return wide(k + 1) - 0.45, i <= N / 2 and wide(k) or wide(k + 1), i <= N / 2 and wide(k + 1) or wide(k), k
		end
		s:mesh("acorn.band", function() return band(A, B, ZC, Y0, 5.5, 0.7, -0.12) end, DARK, "Smooth")
		for i = 1, N do if not skip(i) then
			local f, low, up, k = ends(i)
			s:part(at[i], 2 * f, 1.9, 1.3, METAL, "Paint")
			for _, x in { -1, 1 } do
				s:mesh("acorn.side" .. (i <= N / 2 and "a" or "b") .. k .. (x > 0 and "r" or "l"), function()
					local t = {}
					for h, q in { { -0.95, low }, { 0.95, up } } do t[h] = { V(x * f, q[1], -0.62), V(x * q[2], q[1], -0.62), V(x * q[2], q[1], 0.2), V(x * f, q[1], 0.2) } end
					return G.loft(t)
				end, c(196, 188, 175), "Paint", { at = at[i] })
			end
		end end
		s:mesh("acorn.linkedges", function()
			local list = {}
			for i = 1, N do if not skip(i) then
				local f, low, up = ends(i)
				for _, x in { -1, 1 } do
					local t = {}
					for h, q in { { -0.95, low }, { 0.95, up } } do t[h] = { at[i] * V(x * f, q[1], 0.2), at[i] * V(x * q[2], q[1], 0.2), at[i] * V(x * (f + 0.1), q[1], 0.65), at[i] * V(x * f, q[1], 0.65) } end
					table.insert(list, G.loft(t))
				end
			end end
			-- two small blocks over every gap, also between the case and its first link. They bend like a roof, so they stand out by the same height everywhere
			local place = table.clone(at)
			place[0], place[N + 1] = CF(0, Y - 0.95, 0.4), CF(0, 0.95 - Y, 0.4)
			for i = 0, N do if not (skip(i) and skip(i + 1)) then
				local a, b, w = place[i], place[i + 1], wide(min(i, N - i) + 1)
				local n1, n2, t1, t2, p1, p2 = a.ZVector, b.ZVector, a.YVector, b.YVector, a * V(0, 0, 0.65), b * V(0, 0, 0.65)
				local cross = t1.Y * t2.Z - t1.Z * t2.Y
				local d = p2 - p1
				local top = abs(cross) < 0.03 and (p1 + p2) / 2 or p1 + t1 * ((d.Y * t2.Z - d.Z * t2.Y) / cross) -- where the two faces meet
				local up = (n1 + n2).Unit
				for _, x in { -1, 1 } do
					local t = {}
					for k = 0, 4 do
						local u = -1 + k / 2
						local l = 0.58 + 0.3 * sqrt(max(0, 1 - u * u * 0.9))
						local p = top + V(x * w * 0.37 + u * 0.64, 0, 0)
						local q, r = p - t1 * l, p + t2 * l
						t[k + 1] = { q - n1 * 0.5, p - up * 0.6, r - n2 * 0.5, r + n2 * 0.04, r - t2 * 0.09 + n2 * 0.13, p + up * 0.13, q + t1 * 0.09 + n1 * 0.13, q + n1 * 0.04 }
					end
					table.insert(list, G.loft(t))
				end
			end end
			return paint(G.join(table.unpack(list)), function(p) return abs(p.X) < 2.75 and Color3.new(0.75, 0.73, 0.69) or 0.97 end, 20) -- the small blocks are brushed, only the slanted sides are polished
		end, SHINY, "Glossy")
		-- clasp at the back with our sign: an acorn
		strap(A, B, ZC, Y0, 1, function(cf)
			s:mesh("acorn.clasp", function() return G.extrude(G.roundRect(7.6, 8.8, 0.5, 3), 1.5, { bevel = 0.3 }) end, METAL, "Paint", { at = cf * CF(0, 0, 0.1) })
			s:mesh("acorn.medal", function() return plateZ({ { 0, 0.3 }, { 1.86, 0.3 }, { 1.92, 0.42 }, { 2.1, 0.42 }, { 2.2, 0.3 }, { 2.2, -0.2 }, { 0, -0.2 } }, 44) end, c(190, 182, 168), "Glossy", { at = cf * CF(0, 0, 0.9) })
			s:mesh("acorn.nut", function()
				local t = { { -0.9, 0.22 } }
				for _, p in { { -0.92, -0.1 }, { -0.8, -0.55 }, { -0.5, -0.98 }, { -0.16, -1.2 }, { 0, -1.42 }, { 0.16, -1.2 }, { 0.5, -0.98 }, { 0.8, -0.55 }, { 0.92, -0.1 }, { 0.9, 0.22 } } do table.insert(t, p) end
				return G.extrude(t, 0.3, { bevel = 0.08 })
			end, GOLD_L, "Glossy", { at = cf * CF(0, 0, 1.28) * rz(180) })
			s:mesh("acorn.cap", function()
				local t = {}
				for _, p in G.arc(0, 0.2, 1.1, 0, 180, 14) do table.insert(t, { p[1], 0.2 + (p[2] - 0.2) * 0.82 }) end
				return G.join(G.extrude(t, 0.4, { bevel = 0.08 }), G.move(G.cube(0.2, 0.5, 0.26), CF(0.05, 1.25, 0) * rz(-12)))
			end, GOLD, "Glossy", { at = cf * CF(0, 0, 1.28) * rz(180) })
		end)
		-- cushion inside the strap
		s:shCF("pillow", CF(0, 0, -6.7), 7.4, 17.8, 6.6, CREAM, "Stud")
	end)

	------------------------------------------------------------------------------------------------
	-- leaves away the triangles nobody can see: fn(n, p) = true, n = where the triangle looks, p = its first corner
	local function drop(m, fn)
		local r, at = { v = {}, f = {} }, {}
		for _, t in m.f do
			local a, b, d = m.v[t[1]], m.v[t[2]], m.v[t[3]]
			local n = (b - a):Cross(d - a)
			if n.Magnitude > 1e-9 and not fn(n.Unit, a) then
				local q = {}
				for k, i in t do if not at[i] then table.insert(r.v, m.v[i]); at[i] = #r.v end; q[k] = at[i] end
				table.insert(r.f, q)
			end
		end
		return r
	end
	-- only what looks at the viewer: limit = -0.5 only the underside goes, 0.3 only flat print stays. Draw things in front of z = 0, for one mesh after G.join
	local function facing(m, limit) return drop(m, function(n) return n.Z <= limit end) end
	-- a laurel leaf with a ridge: starts at 0, 0 and points up. l = length, w = half width, h = height of the ridge
	local function leafZ(l, w, h)
		local t = {}
		for i, q in { { 0, 0.15, 0.25 }, { 0.25, 0.85, 0.8 }, { 0.48, 1, 1 }, { 0.76, 0.62, 0.85 }, { 1, 0.05, 0.35 } } do t[i] = { V(-w * q[2], l * q[1], 0), V(w * q[2], l * q[1], 0), V(0, l * q[1], h * q[3]) } end
		return G.loft(t)
	end
	local function sprig(l, w, h, spread) return G.join(G.move(leafZ(l, w, h), rz(spread)), G.move(leafZ(l, w, h), rz(-spread))) end -- two leaves, they point up
	local function lineZ(r, w, z, n) return ringZ({ { r - w / 2, z - 0.03 }, { r + w / 2, z - 0.03 }, { r + w / 2, z }, { r - w / 2, z } }, n) end -- a thin printed circle
	-- numbers in a circle, the lower ones are turned round, so nobody has to read upside down
	local function numberRing(list, r, h, w, z)
		local t = {}
		for i, str in list do
			local a = (i - 1) * 360 / #list
			table.insert(t, G.move(digits(str, h, w, 0.04, 0.5, h * 0.16), rz(-a) * CF(0, r, z - 0.02) * rz(a > 100 and a < 260 and 180 or 0)))
		end
		return G.join(table.unpack(t))
	end
	local function ticks(n, r1, r2, w, z) return G.spin(G.move(G.cube(w, r2 - r1, 0.04), CF(0, (r1 + r2) / 2, z - 0.02)), n, "z") end
	local function word(str, x, w, h, t, d, gap) -- letters in a row, x = where the first one starts
		local list = {}
		for i = 1, #str do
			local ch = string.sub(str, i, i)
			local k = ch == "I" and t or w
			table.insert(list, G.move(letter(ch, w, h, t, d), CF(x + k / 2, 0, 0)))
			x += k + gap
		end
		return G.join(table.unpack(list))
	end
	local HOURS24, DAYS = {}, {}
	for i = 0, 11 do HOURS24[i + 1] = tostring(i == 0 and 24 or i * 2) end
	for i = 0, 15 do DAYS[i + 1] = tostring(i * 2 + 1) end

	------------------------------------------------------------------------------------------------
	-- PATRICK GRANDMASTER: rose gold, laurel wreath, two faces. The thick round case rocks between its four striped lugs
	Items.add("patrickgrandmaster", { name = "Patrick Grandmaster", family = "Watches", level = "Mythic", yaw = -26 }, function(base)
		local GOLD_L, GOLD, DEEP, GOLD_P = c(238, 187, 122), c(230, 176, 111), c(80, 49, 31), c(176, 122, 68)
		local BRONZE = Color3.new(0.61, 0.49, 0.36) -- the dark fields of the gold
		local STUDS_L, STUDS = c(208, 150, 96), c(192, 134, 82) -- the even gold around the thick edge
		local ENAMEL, PLATE, PRINT = c(214, 208, 196), c(217, 211, 199), c(26, 27, 38)
		local HAND_L, HAND_D = c(78, 73, 70), c(38, 35, 34)
		local brown = base:check("color", true, false)
		local LEATHER, SEAM, LINING = brown and c(88, 53, 39) or c(45, 39, 36), brown and c(52, 31, 23) or c(24, 20, 18), brown and c(138, 92, 62) or c(94, 84, 76)
		foot(base, 10, 13)
		base:sh("soft", 0, 1.3, 0.4, 8.4, 1.7, 9, CREAM, "Stud") -- cushion on the foot
		local s = base:turn(CF(0, 13.8, 0) * rx(-10) * CF(0, 0, 4)) -- middle of the case, leaning back

		-- THE FRAME that stays still: four fat rolls with slanted stripes, a curved bar between them. Drawn above the case, below it is the same turned by half
		local function both(list) local m = G.join(table.unpack(list)); return G.join(m, G.move(m, rz(180))) end
		local sn, cs = sin(rad(28)), cos(rad(28))
		local function roll(x, a, k) local p, q = cos(a) * 1.62 * k, sin(a) * 1.05 * k; return V(x, 7.55 + p * cs + q * sn, -0.35 - p * sn + q * cs) end -- a = angle, k = share of the size
		local function fat(k) return 1 - 0.1 * (2 * k - 1) ^ 2 end
		local function low(x) return sqrt(49 - 0.85 * x * x) end -- lower and upper line of the bar
		local function high(x) return 8.22 - 0.045 * x * x end
		s:mesh("patrick.rolls", function()
			local list = {}
			for _, x in { -1, 1 } do for j = 0, 14 do
				local t = {}
				for h = 0, 3 do
					t[h + 1] = {}
					for i, q in { { -0.17, 0.94 }, { -0.1, 1.05 }, { 0.1, 1.05 }, { 0.17, 0.94 } } do t[h + 1][i] = roll(x * (3.22 + 1.22 * h / 3), 2 * pi * j / 15 + h / 3 * 0.8 + q[1], q[2] * fat(h / 3)) end
				end
				table.insert(list, G.loft(t))
			end end
			return polish(both(list), BRONZE)
		end, GOLD, "Glossy")
		s:mesh("patrick.ground", function()
			local list = {}
			for _, x in { -1, 1 } do
				local t = {}
				for h = 0, 3 do t[h + 1] = {}; for i = 0, 19 do t[h + 1][i + 1] = roll(x * (3.16 + 1.44 * h / 3), 2 * pi * i / 20, 0.96 * fat(min(1, h / 3))) end end
				table.insert(list, G.loft(t))
			end
			local t = {}
			for i = 0, 8 do local x = -3.16 + 0.79 * i; local a, b = low(x), high(x); t[i + 1] = { V(x, a + 0.03, 0.3), V(x, a + 0.03, 0.5), V(x, a + 0.14, 0.72), V(x, b - 0.12, 0.66), V(x, b - 0.03, 0.3) } end
			table.insert(list, G.loft(t))
			return both(list)
		end, DEEP, "Flat")
		s:mesh("patrick.bars", function()
			local t = {}
			for i = 0, 8 do local x = -3.2 + 0.8 * i; local a, b = low(x), high(x); t[i + 1] = { V(x, a, -1.5), V(x, a, 0.45), V(x, b, 0.45), V(x, b, -1.5) } end
			return both({ G.loft(t) })
		end, STUDS, "Paint")
		s:mesh("patrick.trims", function() -- polished: ends of the rolls, edges of the bar, a row of fine ribs, a frame in the middle, leaves
			local list, t = {}, {}
			for _, x in { -1, 1 } do
				local r = {}
				for i = 0, 23 do local a = 2 * pi * i / 24; r[i + 1] = { roll(x * 4.4, a, 0.98), roll(x * 4.68, a, 0.94), roll(x * 4.76, a, 0.88), roll(x * 4.76, a, 0.74), roll(x * 4.4, a, 0.72) } end
				table.insert(list, G.loft(r, { closed = true }))
			end
			for i = 0, 8 do local x = -3.2 + 0.8 * i; local b = high(x); t[i + 1] = { V(x, b - 0.2, 0.5), V(x, b - 0.2, 0.8), V(x, b - 0.02, 0.76), V(x, b + 0.06, 0.6), V(x, b + 0.06, 0.4) } end
			table.insert(list, G.loft(t))
			for i = -12, 12 do local x = i * 0.25; table.insert(list, G.move(G.cube(0.15, 0.26, 0.3), CF(x, low(x) + 0.16, 0.7))) end
			table.insert(list, G.move(G.frame({ { -0.7, -0.6 }, { 0.7, -0.6 }, { 0.7, 0.6 }, { -0.7, 0.6 } }, { { -0.54, -0.44 }, { 0.54, -0.44 }, { 0.54, 0.44 }, { -0.54, 0.44 } }, 0.34), CF(0, 7.66, 0.78)))
			-- raised leaves on the bar and on the ends of the rolls
			for _, x in { -1, 1 } do
				for i = 0, 2 do local p = 0.86 + 0.76 * i; table.insert(list, G.move(sprig(0.92, 0.2, 0.22, 27), CF(x * p, (low(p) + high(p)) / 2 + 0.08, 0.68) * rz(x * -90 - x * (3 + 4 * i)))) end
				local turn = CFrame.fromMatrix(V(x * 4.58, 7.55, -0.35), V(0, cs, -sn):Cross(V(x, 0, 0)), V(0, cs, -sn), V(x, 0, 0))
				for i = 0, 1 do table.insert(list, G.move(sprig(0.8, 0.2, 0.2, 30), turn * CF(0, -0.95 + 0.72 * i, 0))) end
				table.insert(list, G.move(leafZ(0.8, 0.2, 0.2), turn * CF(0, 0.3, 0)))
			end
			for _, a in { 0, 48, -48 } do table.insert(list, G.move(leafZ(0.72, 0.17, 0.2), CF(0, 7.34, 0.7) * rz(a))) end
			return polish(both(list), BRONZE)
		end, GOLD_L, "Glossy")
		for _, y in { 6.55, -7.35 } do s:cyl(0, y, 0, 1.1, 0.8, GOLD, "Chrome") end -- the pins the case turns on

		-- THE CASE: all of it rocks from left to right. A row of studs around the thick edge. One mesh for each color, with front and back in it
		local case = s:limb("Case", CF(), "turn y 18 8")
		local function back(m) return G.move(m, ry(180)) end -- the second face looks to the back
		local function radial(n, p) return (n.X * p.X + n.Y * p.Y) / 6.5 end -- 1 = looks away from the middle, -1 = looks to the middle
		case:cylZ(0, 0, 0, 12.96, 3.4, DEEP, "Flat")
		case:cylZ(0, 0, 0, 13, 2, STUDS, "Glossy")
		case:mesh("patrick.hoops", function() local m = ringZ({ { 6.3, 1.01 }, { 6.63, 1.01 }, { 6.63, 1.51 }, { 6.3, 1.51 } }, 60); return G.join(m, back(m)) end, STUDS_L, "Glossy")
		case:cylZ(0, 0, 0.9, 10.96, 1.76, ENAMEL, "Glossy")
		-- the second face looks into the shade, so its enamel is lighter and warmer. Four studs lie flush in it between the small dials
		local ENAMEL_B, ENAMEL_S = c(234, 225, 204), c(250, 240, 218)
		case:cylZ(0, 0, -0.85, 10.96, 1.66, ENAMEL_B, "Glossy")
		case:mesh("patrick.enamel", function()
			local t, q = {}, G.arc(0, 0, 5.48, -43.73, 43.73, 14)
			for _, p in { { 3.96, 2.06 }, { 2.06, 2.06 }, { 2.06, 3.96 } } do table.insert(q, p) end
			for _ = 1, 4 do for i, p in q do table.insert(t, p); q[i] = { -p[2], p[1] } end end
			return G.extrude(t, 0.3)
		end, ENAMEL_B, "Glossy", { at = ry(180) * CF(0, 0, 1.63) })
		for i = 0, 3 do case:part(ry(180) * rz(90 * i) * CF(3.01, 3.01, 1.58) * rz(-90 * i), 1.9, 1.9, 0.4, ENAMEL_S, "Gloss") end
		case:mesh("patrick.rims", function() -- polished rings, pearls of the wreath, cap of the crown
			local outer = drop(ringZ({ { 6.44, 1.5 }, { 6.68, 1.5 }, { 6.68, 2.1 }, { 6.62, 2.16 }, { 6.48, 2.1 } }, 60), function(n) return n.Z < -0.9 end)
			local inner = facing(G.join(ringZ({ { 5.36, 1.6 }, { 5.66, 1.6 }, { 5.66, 2 }, { 5.54, 2.12 }, { 5.4, 2.04 } }, 60), G.spin(G.move(plateZ({ { 0.12, 1.66 }, { 0.11, 1.96 }, { 0, 2.03 } }, 6), CF(0, 6.05, 0)), 40, "z")), -0.6)
			return polish(G.join(outer, inner, back(outer), back(inner), G.move(G.extrude(G.circle(0.9, 28), 0.46, { bevel = 0.06 }), CF(8.13, 0, 0) * ry(90))), BRONZE)
		end, GOLD_L, "Glossy")
		local wrong = s:check("seams", false, true) -- in the fake seven pairs of leaves from 2 to 4 o'clock point the wrong way, on the side the shop shows
		case:mesh(wrong and "patrick.wreath.fake" or "patrick.wreath", function()
			local function wreath(bad)
				return facing(G.spin(nil, 40, "z", function(i)
					local pair = sprig(1.04, 0.215, 0.28, 20)
					if bad and i >= 8 and i <= 14 then return G.move(pair, rz(-360 / 40 * 1.02) * CF(0, 6.05, 1.69) * rz(90)) end
					return G.move(pair, CF(0, 6.05, 1.69) * rz(-90))
				end), 0.02)
			end
			return polish(G.join(wreath(wrong), back(wreath(false))), BRONZE)
		end, GOLD, "Glossy")
		-- crown with ribs and 4 slide buttons at 2, 4, 8 and 10 o'clock. In the fake the one at 4 is missing, on the side the shop shows
		local buttons = s:check("count", 4, 3)
		local function each(fn) local t = {}; for i, a in { 28, 143, 217, -28 } do if buttons == 4 or i < 4 then table.insert(t, G.move(fn(), rz(a - 90))) end end; return G.join(table.unpack(t)) end
		case:mesh(buttons == 4 and "patrick.buttons" or "patrick.buttons.fake", function()
			return polish(G.join(G.move(ribbed({ { 1.12, -0.6 }, { 1.32, -0.42 }, { 1.32, 0.42 }, { 1.12, 0.6 } }, 24, 0.11), CF(7.4, 0, 0) * ry(90)), each(function()
				return G.move(G.extrude({ { -0.96, 0 }, { 0.96, 0 }, { 0.95, 0.66 }, { 0.86, 0.86 }, { 0.62, 0.97 }, { 0, 1 }, { -0.62, 0.97 }, { -0.86, 0.86 }, { -0.95, 0.66 } }, 1.1, { bevel = 0.16 }), CF(0, 6.55, 0))
			end)), BRONZE)
		end, GOLD, "Glossy")
		local F, stud = patch(function(u, v) local a = rad(19 * (u - 0.5)); return V(sin(a) * 6.6, cos(a) * 6.6, 1 - 2 * v) end, { 0, 0.5, 1 }, { 0, 1 }, 0.3)
		for i, a in { 47.5, 66.5, 85.5, 104.5, 123.5, 161, 180, 199, 236.5, 255.5, 274.5, 293.5, 312.5, 332 } do -- whole studs between the buttons, the last one where the button of the fake is missing
			if i < 14 or buttons == 3 then case:mesh("patrick.stud", stud, STUDS, "Paint", { at = rz(a - 90) * F }) end
		end
		local function arrow() return G.extrude({ { -0.5, 0 }, { 0, 0.44 }, { 0, 0.17 }, { 0.5, 0.17 }, { 0.5, -0.17 }, { 0, -0.17 }, { 0, -0.44 } }, 0.14) end
		case:mesh(buttons == 4 and "patrick.seats" or "patrick.seats.fake", function() -- dark plates under the buttons, neck of the crown, arrow to the left on its cap
			return G.join(each(function() return G.move(G.cube(2.24, 0.6, 1.4), CF(0, 6.62, 0)) end), G.move(G.extrude(G.circle(0.8, 20), 0.7), CF(6.9, 0, 0) * ry(90)), G.move(arrow(), CF(8.36, 0, 0) * ry(90)))
		end, DEEP, "Flat")

		-- THE TWO FACES. First one: two small dials, the name and two gauges. Second one: four small dials like a clover, sun, moon, bell and star instead of words
		local UP, DN = 2.36, -2.36
		local four = { { 0, 2.86, 1.9 }, { -3, 0.08, 1.62 }, { 3, 0.08, 1.62 }, { 0, -2.8, 1.9 } }
		case:mesh("patrick.beds", function() -- the round floors of the small dials, the name and the gauges
			local list, second = { G.move(G.cube(5.36, 0.76, 0.2), CF(0, 0, 1.78)) }, { G.move(G.cube(1.6, 0.7, 0.24), CF(0, 0.08, 1.78)) }
			for _, y in { UP, DN } do table.insert(list, G.move(plateZ({ { 1.98, 1.74 }, { 1.98, 1.86 }, { 1.92, 1.91 }, { 0, 1.91 } }, 48), CF(0, y, 0))) end
			for _, x in { -1, 1 } do
				table.insert(list, G.move(G.extrude(G.arc(0, 0, 1.3, x < 0 and -90 or 90, x < 0 and 90 or 270, 18), 0.2), CF(x * 3.9, 0, 1.75)))
				table.insert(list, G.move(G.extrude(G.arc(0, 0, 0.42, 0, 180, 12), 0.1), CF(x * 0.73, DN, 1.98))) -- the moon goes down behind these two
			end
			for _, q in four do table.insert(second, G.move(plateZ({ { q[3], 1.74 }, { q[3], 1.85 }, { q[3] - 0.06, 1.9 }, { 0, 1.9 } }, 44), CF(q[1], q[2], 0))) end
			return G.join(facing(G.join(table.unpack(list)), 0.3), back(facing(G.join(table.unpack(second)), 0.3)))
		end, PLATE, "Flat")
		case:mesh("patrick.waves", function() -- fine waves in the middle of the first dial, thin lines around the plates
			local list = { lineZ(3.86, 0.05, 1.82, 72), lineZ(5.24, 0.03, 1.82, 72) }
			for _, y in { UP, DN } do table.insert(list, G.move(lineZ(2.02, 0.05, 1.84, 48), CF(0, y, 0))) end
			for i = 0, 11 do for _, side in { -1, 1 } do
				local y = 0.52 + 0.24 * i
				local w = sqrt(3.8 ^ 2 - y * y)
				local n, t = 24, {}
				for k = 0, n do local x = -w + 2 * w * k / n; t[k + 1] = { x, side * (y + 0.09 * sin(4.2 * x + i * 0.9)) } end
				table.insert(list, G.move(line(t, 0.055, 0.04), CF(0, 0, 1.8)))
			end end
			return facing(G.join(table.unpack(list)), 0.3)
		end, c(186, 172, 152), "Flat")
		case:mesh("patrick.gold", function()
			local edge = drop(ringZ({ { 6.5, 1.47 }, { 6.74, 1.47 }, { 6.84, 1.6 }, { 6.84, 1.86 }, { 6.6, 2.06 } }, 60), function(n, p) return radial(n, p) < -0.9 end) -- the outermost ring is darker, like polished metal
			local bell = { { -0.56, -0.42 }, { 0.56, -0.42 }, { 0.44, -0.2 }, { 0.38, 0.2 }, { 0.22, 0.48 }, { 0, 0.58 }, { -0.22, 0.48 }, { -0.38, 0.2 }, { -0.44, -0.2 } }
			-- first face: raised roman numbers, pearls at the edge, scales of the gauges, bell, rings around the stone and the golden pearl, small golden hands
			local list = {}
			for h = 1, 12 do table.insert(list, G.move(roman(ROMAN[h], 0.86, 0.14, 0.12, 1.55), rz(-30 * h) * CF(0, 4.74, 1.84))) end
			for i = 0, 59 do if i % 5 ~= 0 then table.insert(list, G.move(G.extrude(G.poly(4, 0.075, 0), 0.08), rz(-6 * i) * CF(0, 5.08, 1.82))) end end
			local function hand(l) return G.join(G.extrude({ { -0.05, -0.2 }, { 0.05, -0.2 }, { 0.02, l }, { -0.02, l } }, 0.06), G.extrude(G.circle(0.15, 14), 0.12)) end
			for _, x in { -1, 1 } do
				table.insert(list, G.move(line(G.arc(0, 0, 1.08, x < 0 and -82 or 98, x < 0 and 82 or 262, 16), 0.26, 0.06), CF(x * 3.9, 0, 1.92)))
				table.insert(list, G.move(hand(0.94), CF(x * 3.9, 0, 2.02) * rz(x * 172)))
			end
			table.insert(list, G.move(hand(1.1), CF(0, UP, 2) * rz(72)))
			table.insert(list, G.move(line(G.arc(0, 0, 1.17, 0, 180, 20), 0.06, 0.08), CF(0, DN, 1.97)))
			for _, q in { { 2.92, 2.86, 0.36, 0.26 }, { 2.2, 0.86, 0.34, 0.24 } } do table.insert(list, G.move(ringZ({ { q[4], 1.76 }, { q[3], 1.76 }, { q[3], 1.86 }, { q[4], 1.9 } }, 18), CF(q[1], q[2], 0))) end
			table.insert(list, G.move(plateZ({ { 0.25, 1.76 }, { 0.22, 1.88 }, { 0.13, 1.96 }, { 0, 1.99 } }, 14), CF(2.2, 0.86, 0)))
			local small = {}
			for i, p in bell do small[i] = { p[1] * 0.53, p[2] * 0.53 } end
			table.insert(list, G.move(G.extrude(small, 0.06), CF(0.66, UP, 1.93)))
			-- second face: four signs, rings, frame of the year
			local other = { G.move(G.frame({ { -0.96, -0.5 }, { 0.96, -0.5 }, { 0.96, 0.5 }, { -0.96, 0.5 } }, { { -0.78, -0.33 }, { 0.78, -0.33 }, { 0.78, 0.33 }, { -0.78, 0.33 } }, 0.3), CF(0, 0.08, 1.84)) }
			local moon = G.arc(0, 0, 0.62, 54.4, 305.6, 16)
			for _, p in G.arc(0.29, 0, 0.51, 278.3, 81.7, 12) do table.insert(moon, p) end
			for i, q in four do
				local sign = i == 1 and G.extrude(G.star(12, 0.7, 0.46), 0.1) or i == 2 and G.extrude(moon, 0.1) or i == 3 and G.extrude(G.star(5, 0.72, 0.31), 0.1) or G.join(G.extrude(bell, 0.1), G.extrude(G.circle(0.12, 10, 0, -0.5), 0.1))
				table.insert(other, G.move(sign, CF(q[1], q[2], 1.93)))
				table.insert(other, G.move(lineZ(q[3] + 0.05, 0.07, 1.86, 44), CF(q[1], q[2], 0)))
			end
			return paint(G.join(edge, back(edge), facing(G.join(table.unpack(list)), -0.5), back(facing(G.join(table.unpack(other)), -0.5))), function(p, n)
				if p.X * p.X + p.Y * p.Y > 40 then return BRONZE:Lerp(FULL, shine(n)) end
				return abs(n.Z) > 0.9 and FULL or BRONZE -- numbers and signs: bright in front, dark walls
			end)
		end, GOLD_P, "Glossy")
		case:mesh("patrick.print", function() -- everything black and flat: 24 hours, 31 days, lines on the gauges and on the small dials, the year
			local list = { G.move(numberRing(HOURS24, 1.7, 0.33, 0.065, 1.96), CF(0, UP, 0)), G.move(numberRing(DAYS, 1.6, 0.36, 0.075, 1.96), CF(0, DN, 0)) }
			for _, m in { lineZ(1.14, 0.045, 1.96, 40), lineZ(1.42, 0.045, 1.96, 40), ticks(48, 1.14, 1.42, 0.04, 1.96) } do table.insert(list, G.move(m, CF(0, UP, 0))) end
			for i = 0, 15 do table.insert(list, G.move(G.extrude(G.poly(6, 0.05), 0.04), CF(0, DN, 1.94) * rz(-11.25 - 22.5 * i) * CF(0, 1.6, 0))) end
			for _, x in { -1, 1 } do for i = -3, 3 do table.insert(list, G.move(G.cube(0.045, 0.26, 0.04), CF(x * 3.9, 0, 1.96) * rz((x < 0 and -90 or 90) + 23.4 * i) * CF(0, 1.08, 0))) end end
			local other = { G.move(digits("2026", 0.42, 0.075, 0.04, 0.55), CF(0, 0.08, 1.95)) }
			for i, q in four do
				local t
				if i == 1 then t = { numberRing(HOURS24, 1.36, 0.33, 0.065, 1.95), lineZ(1.6, 0.045, 1.95, 40), lineZ(1.82, 0.045, 1.95, 40), ticks(48, 1.6, 1.82, 0.04, 1.95), lineZ(1.1, 0.045, 1.95, 36) }
				elseif i == 4 then t = { numberRing(DAYS, 1.52, 0.35, 0.072, 1.95), lineZ(1.16, 0.045, 1.95, 36) }
				else t = { ticks(i == 2 and 7 or 12, 1.1, 1.46, 0.13, 1.95), lineZ(0.98, 0.045, 1.95, 36), lineZ(1.54, 0.03, 1.95, 40) } end
				for _, m in t do table.insert(other, G.move(m, CF(q[1], q[2], 0))) end
			end
			return G.join(facing(G.join(table.unpack(list)), 0.3), back(facing(G.join(table.unpack(other)), 0.3)))
		end, PRINT, "Flat")
		local name = s:check("label", "PATRICK", "PATRIK") -- the hands sit in the middle of the name
		if s.rec then -- the light copy for the shelf: thin raised letters would melt away there, printed ones stay readable
			for _, q in { { "PAT", -1.52 }, { string.sub(name, 4), name == "PATRICK" and 1.55 or 1.26 } } do case:text(CF(q[2], 0, 1.94), 2, 1, q[1], { color = c(126, 70, 36), stroke = false, pad = 0, font = face("Montserrat", Enum.FontWeight.ExtraBold) }) end
		else case:mesh(name == "PATRICK" and "patrick.name" or "patrick.name.fake", function() return facing(G.join(word("PAT", -2.33, 0.47, 0.6, 0.11, 0.1, 0.11), word(string.sub(name, 4), 0.62, 0.47, 0.6, 0.11, 0.1, 0.11)), -0.5) end, c(138, 82, 46), "Chrome", { at = CF(0, 0, 1.92) }) end
		case:ball(2.92, 2.86, 1.78, 0.56, c(150, 10, 34), "Glossy")
		-- moon window: night sky, twinkling stars, the moon glides through
		case:mesh("patrick.sky", function() return G.extrude(G.arc(0, 0, 1.16, 0, 180, 24), 0.08) end, c(14, 20, 66), "Glossy", { at = CF(0, DN + 0.02, 1.9) })
		case:limb("Stars", CF(0, DN, 1.96), "glow 0.4 4 up"):mesh("patrick.stars", function()
			local list = {}
			for _, q in { { -0.74, 0.62, 0.15 }, { -0.42, 0.9, 0.11 }, { -0.36, 0.5, 0.11 }, { 0.36, 0.86, 0.12 }, { 0.72, 0.64, 0.13 }, { 0.02, 0.4, 0.09 } } do table.insert(list, G.move(G.extrude(G.star(5, q[3], q[3] * 0.42), 0.04), CF(q[1], q[2], 0))) end
			return G.join(table.unpack(list))
		end, c(244, 196, 120), "Flat")
		case:limb("Moon", CF(0, DN, 1.985), "turn z 42 8"):cylZ(0, 0.66, 0, 0.8, 0.05, c(204, 146, 96), "Flat")
		-- dark hands that stand still: day of the month, middle of the big hands, five on the second face
		case:mesh("patrick.small", function()
			local function hand(x, y, z, a, k) return G.move(G.scale(G.join(G.extrude({ { -0.06, -0.28 }, { 0.06, -0.28 }, { 0.055, 0.4 }, { 0.16, 0.74 }, { 0, 1.25 }, { -0.16, 0.74 }, { -0.055, 0.4 } }, 0.07), G.extrude(G.circle(0.17, 14), 0.12)), k or 1, k or 1, 1), CF(x, y, z) * rz(a)) end
			local list = { hand(0, 2.86, 2.1, 28, 0.76) } -- the time of a second city
			for i, q in four do table.insert(list, hand(q[1], q[2], 2.04, ({ -52, 4, 88, -158 })[i])) end
			return G.join(hand(0, DN, 2.06, -157), G.move(G.extrude(G.circle(0.37, 24), 0.62, { bevel = 0.05 }), CF(0, 0, 2.08)), back(G.join(table.unpack(list))))
		end, HAND_D, "Flat")
		-- the big hands: dark leaves. The golden second hand has a ring near its tip
		local hour = case:limb("HourHand", CF(0, 0, 2.12) * rz(-304), "spin z -1440")
		blade(hour, "patrick.hour", { { 0, 0.1 }, { 1.42, 0.08 }, { 1.52, 0.2 }, { 1.66, 0.36 }, { 1.86, 0.47 }, { 2.08, 0.49 }, { 2.28, 0.43 }, { 2.48, 0.3 }, { 2.72, 0.17 }, { 3, 0.08 }, { 3.45, 0 } }, 0.12, HAND_L, HAND_D)
		local minute = case:limb("MinuteHand", CF(0, 0, 2.26) * rz(-57), "spin z -240")
		blade(minute, "patrick.minute", { { 0, 0.09 }, { 0.7, 0.11 }, { 2, 0.16 }, { 3, 0.165 }, { 4, 0.11 }, { 4.7, 0.05 }, { 5.05, 0 } }, 0.12, HAND_L, HAND_D)
		local second = case:limb("SecondHand", CF(0, 0, 2.38) * rz(-238), "spin z -40")
		second:mesh("patrick.second", function()
			return G.join(G.extrude({ { -0.06, -1.1 }, { 0.06, -1.1 }, { 0.05, 2 }, { -0.05, 2 } }, 0.08), G.frame(G.circle(0.24, 20, 0, 2.2), G.circle(0.15, 20, 0, 2.2), 0.08), G.extrude({ { -0.04, 2.4 }, { 0.04, 2.4 }, { 0.015, 3.9 }, { -0.015, 3.9 } }, 0.08), G.extrude(G.circle(0.2, 16), 0.14))
		end, GOLD_P, "Chrome")

		-- STRAP: crocodile leather with big scales, one broad scale and two narrow ones in turn. At the back a big golden buckle, one looks through it at the second face
		local fine = {}
		local len = strap(10.8, 5.6, -5.4, 7.6, 400, function(cf, i) fine[i] = cf end)
		local function along(p) local k = min(max(p / len * 400 + 0.5, 1), 399.99); local i = math.floor(k); return fine[i]:Lerp(fine[i + 1], k - i) end -- p = way along the strap, it starts at the upper bar
		local UPPER, LOWER, ROW = 13.3, 22.7, 2.066 -- where the leather ends at the buckle, length of a scale
		s:mesh("patrick.band", function()
			local function piece(from, to, n)
				local t = {}
				for i = 0, n do
					local cf = along(from + (to - from) * i / n)
					t[i + 1] = { cf * V(-3.1, 0, -0.3), cf * V(3.1, 0, -0.3), cf * V(3.2, 0, 0.02), cf * V(3.05, 0, 0.16), cf * V(-3.05, 0, 0.16), cf * V(-3.2, 0, 0.02) }
				end
				return G.loft(t)
			end
			return G.join(piece(0, UPPER + 0.3, 24), piece(LOWER - 0.3, len, 28))
		end, SEAM, "Flat")
		local function narrow(p, k) -- the two scales at the edges
			s:mesh("patrick.scales", function() local m = facing(G.extrude(G.roundRect(1.02, 1.94, 0.22, 1), 0.44, { bevel = 0.12 }), -0.3); return G.join(G.move(m, CF(-2.6, 0, 0)), G.move(m, CF(2.6, 0, 0))) end, LEATHER, "Stud", { at = along(p) * CF(0, 0, 0.12), size = V(1, k or 1, 1) })
		end
		for i = 1, 14 do
			local p = i <= 6 and UPPER - ROW * (i - 0.5) or LOWER + ROW * (i - 6.5)
			s:part(along(p) * CF(0, 0, -0.34), 6, 1.98, 0.2, LINING, "Stud")
			local last = i == 6 and 1.68 or i == 14 and len - 1.68 -- the scales at the bars are longer, they come out from under the gold
			s:mesh("patrick.scale", function() return facing(G.extrude(G.roundRect(3.96, 1.94, 0.3, 2), 0.5, { bevel = 0.13 }), -0.3) end, LEATHER, "Stud", { at = along(last or p) * CF(0, 0, 0.16), size = V(1, last and 1.3 or 1, 1) })
			if not last then narrow(p + (i <= 6 and -0.5 or 0.5) * ROW) end
		end
		for i, p in { UPPER - 0.52, LOWER + 0.52, 1.18, len - 1.18 } do narrow(p, i < 3 and 0.47 or 0.74) end -- shorter ones at the ends
		local buckle = along(17.98) * CF(0, 0, -0.36) * rx(1)
		s:mesh("patrick.buckle", function() return polish(G.frame(G.roundRect(8.6, 9.8, 1.7, 6), G.roundRect(7.4, 8.5, 1.2, 6), 0.7, { bevel = 0.12 }), BRONZE) end, GOLD_L, "Glossy", { at = buckle })
		s:mesh("patrick.arrow", arrow, DEEP, "Flat", { at = buckle * CF(0, 4.58, 0.36) * rz(180), size = V(1.2, 0.56, 1) })
	end)
end
