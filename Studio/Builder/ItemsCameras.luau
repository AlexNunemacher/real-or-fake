--[[ REAL OR FAKE - the cameras. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	All of them stand on their own base at y = 0. Snappo, Nikonaut and Rolliflip look at the viewer (+Z), Hasselblast lies along X with the lens at -X.
	Leather, rubber and painted metal carry studs, bare metal, lens rings, letters and small parts are smooth.
	Words are real raised letters (word), not painted text: they never vanish, not even on the shelf. ]]
return function(Items)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad, pi = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.pi
	local STEEL, STEEL_L, STEEL_D = c(142, 147, 156), c(172, 177, 185), c(104, 109, 120)
	local LEATHER, DEEP, INK = c(50, 51, 60), c(17, 18, 23), c(30, 31, 38)

	------------------------------------------------------------------------------------------------ camera tools
	local function lerp(a, b, k) return a + (b - a) * k end
	local function join(list) return G.join(table.unpack(list)) end
	local function ringZ(profile, n) return G.move(G.lathe(profile, { n = n or 56, closed = true }), rx(90)) end -- a ring that faces the viewer: profile = { { radius, z }, ... }
	local function plateZ(profile, n) return G.move(G.lathe(profile, { n = n or 56 }), rx(90)) end -- the same without a hole
	local function speck(x, y, z) return G.move(G.cube(0.02, 0.02, 0.02), CF(x, y, z)) end -- hidden inside a neighbour. The studs of an own shape start at its middle: a speck moves this middle, so no stud is cut
	local function slab(w, h, d, r, b) return G.extrude(G.roundRect(w, h, r or 0.2, 3), d, { bevel = b or 0.06 }) end -- plate with soft corners, faces the viewer

	-- rounds the corners of an outline. Two outlines with the same corners keep the same number of points (for G.frame)
	local function soften(pts, r, n)
		local out, N = {}, #pts
		for i, p in pts do
			local a, b = pts[(i - 2) % N + 1], pts[i % N + 1]
			local k = type(r) == "table" and r[i] or r
			local u, v = V(a[1] - p[1], a[2] - p[2], 0), V(b[1] - p[1], b[2] - p[2], 0)
			local d = min(k, u.Magnitude * 0.49, v.Magnitude * 0.49)
			u, v = u.Unit * d, v.Unit * d
			for j = 0, n or 4 do
				local t = j / (n or 4)
				local q = u * (1 - t) ^ 2 + v * t ^ 2
				table.insert(out, { p[1] + q.X, p[2] + q.Y })
			end
		end
		return out
	end
	-- a flat line with thickness, for curved letters and marks: w = width, d = depth, z = 0 is its middle plane
	local function line(pts, w, d, closed)
		local n, A, B = #pts, {}, {}
		local function dir(u, v) local x, y = v[1] - u[1], v[2] - u[2]; local l = sqrt(x * x + y * y); return x / l, y / l end
		for i, p in ipairs(pts) do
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

	-- raised letters. Every letter is drawn with: bar = straight box, slant = leaning stroke with flat ends, curve = bent stroke (0..1 inside the letter)
	local BOWL = { { 0, 1 }, { 0.62, 1 }, { 0.9, 0.93 }, { 1, 0.75 }, { 0.9, 0.56 }, { 0.62, 0.48 }, { 0, 0.48 } }
	local ROUND = { { 0.32, 0 }, { 0.68, 0 }, { 0.92, 0.09 }, { 1, 0.3 }, { 1, 0.7 }, { 0.92, 0.91 }, { 0.68, 1 }, { 0.32, 1 }, { 0.08, 0.91 }, { 0, 0.7 }, { 0, 0.3 }, { 0.08, 0.09 } }
	local WIDE = { I = 0, M = 1.24, N = 1.04, A = 1.12, L = 0.86, E = 0.9, F = 0.88, T = 0.98, ["1"] = 0.62, Y = 1.08, ["-"] = 0.6, S = 0.96, P = 0.96 }
	local GLYPH = {
		A = function(W, H, t, q, bar, slant) slant(0, W / 2 - q / 2, 0, H); slant(W - q, W / 2 - q / 2, 0, H); bar(W * 0.2, H * 0.2, W * 0.8, H * 0.2 + t * 0.85) end,
		B = function(W, H, t, q, bar, slant, curve) bar(0, 0, t, H); curve({ { 0, 1 }, { 0.58, 1 }, { 0.84, 0.94 }, { 0.93, 0.78 }, { 0.84, 0.6 }, { 0.58, 0.53 }, { 0, 0.53 } }); curve({ { 0, 0.53 }, { 0.64, 0.53 }, { 0.91, 0.45 }, { 1, 0.27 }, { 0.91, 0.08 }, { 0.64, 0 }, { 0, 0 } }) end,
		C = function(W, H, t, q, bar, slant, curve) curve({ { 1, 0.76 }, { 0.92, 0.92 }, { 0.68, 1 }, { 0.32, 1 }, { 0.08, 0.91 }, { 0, 0.7 }, { 0, 0.3 }, { 0.08, 0.09 }, { 0.32, 0 }, { 0.68, 0 }, { 0.92, 0.08 }, { 1, 0.24 } }) end,
		E = function(W, H, t, q, bar) bar(0, 0, t, H); bar(0, 0, W, t); bar(0, H - t, W, H); bar(0, (H - t) / 2, W * 0.86, (H + t) / 2) end,
		F = function(W, H, t, q, bar) bar(0, 0, t, H); bar(0, H - t, W, H); bar(0, H * 0.4, W * 0.84, H * 0.4 + t) end,
		H = function(W, H, t, q, bar) bar(0, 0, t, H); bar(W - t, 0, W, H); bar(0, (H - t) / 2, W, (H + t) / 2) end,
		I = function(W, H, t, q, bar) bar(0, 0, t, H) end,
		K = function(W, H, t, q, bar, slant) bar(0, 0, t, H); slant(t * 0.7, W - q, H * 0.34, H); slant(W - q, W * 0.3, 0, H * 0.62) end,
		L = function(W, H, t, q, bar) bar(0, 0, t, H); bar(0, 0, W, t) end,
		M = function(W, H, t, q, bar, slant) bar(0, 0, t, H); bar(W - t, 0, W, H); slant(W / 2 - q / 2, 0, H * 0.22, H); slant(W / 2 - q / 2, W - q, H * 0.22, H) end,
		N = function(W, H, t, q, bar, slant) bar(0, 0, t, H); bar(W - t, 0, W, H); slant(W - q, 0, 0, H) end,
		O = function(W, H, t, q, bar, slant, curve) curve(ROUND, true) end,
		P = function(W, H, t, q, bar, slant, curve) bar(0, 0, t, H); curve(BOWL) end,
		R = function(W, H, t, q, bar, slant, curve) bar(0, 0, t, H); curve(BOWL); slant(W - q, W * 0.36, 0, H * 0.52) end,
		S = function(W, H, t, q, bar, slant, curve) curve({ { 1, 0.79 }, { 0.92, 0.93 }, { 0.7, 1 }, { 0.3, 1 }, { 0.08, 0.92 }, { 0, 0.76 }, { 0.08, 0.61 }, { 0.3, 0.54 }, { 0.7, 0.46 }, { 0.92, 0.39 }, { 1, 0.24 }, { 0.92, 0.08 }, { 0.7, 0 }, { 0.3, 0 }, { 0.08, 0.07 }, { 0, 0.21 } }) end,
		T = function(W, H, t, q, bar) bar(0, H - t, W, H); bar((W - t) / 2, 0, (W + t) / 2, H) end,
		U = function(W, H, t, q, bar, slant, curve) curve({ { 0, 1.1 }, { 0, 0.3 }, { 0.08, 0.09 }, { 0.32, 0 }, { 0.68, 0 }, { 0.92, 0.09 }, { 1, 0.3 }, { 1, 1.1 } }) end,
		Y = function(W, H, t, q, bar, slant) slant(W / 2 - q / 2, 0, H * 0.42, H); slant(W / 2 - q / 2, W - q, H * 0.42, H); bar((W - t) / 2, 0, (W + t) / 2, H * 0.5) end,
		["-"] = function(W, H, t, q, bar) bar(0, (H - t) / 2, W, (H + t) / 2) end,
		["0"] = function(W, H, t, q, bar, slant, curve) curve(ROUND, true) end,
		["1"] = function(W, H, t, q, bar, slant) bar(W - t, 0, W, H); slant(0, W - q, H * 0.66, H) end,
		["2"] = function(W, H, t, q, bar, slant, curve) curve({ { 0, 0.74 }, { 0.08, 0.92 }, { 0.3, 1 }, { 0.7, 1 }, { 0.92, 0.91 }, { 1, 0.73 }, { 0.9, 0.52 }, { 0, 0 } }); bar(0, 0, W, t) end,
		["3"] = function(W, H, t, q, bar, slant, curve) curve({ { 0, 0.86 }, { 0.26, 1 }, { 0.7, 1 }, { 0.94, 0.9 }, { 0.97, 0.7 }, { 0.76, 0.55 }, { 0.36, 0.53 } }); curve({ { 0.36, 0.53 }, { 0.78, 0.51 }, { 1, 0.35 }, { 0.97, 0.12 }, { 0.72, 0 }, { 0.26, 0 }, { 0, 0.14 } }) end,
		["4"] = function(W, H, t, q, bar, slant) bar(W * 0.62, 0, W * 0.62 + t, H); slant(0, W * 0.62 + t - q, H * 0.26, H); bar(0, H * 0.26, W, H * 0.26 + t * 0.9) end,
		["5"] = function(W, H, t, q, bar, slant, curve) bar(0, H - t, W * 0.94, H); curve({ { 0.05, 1 }, { 0.03, 0.55 }, { 0.3, 0.63 }, { 0.72, 0.62 }, { 0.98, 0.45 }, { 1, 0.2 }, { 0.74, 0 }, { 0.26, 0 }, { 0, 0.13 } }) end,
		["6"] = function(W, H, t, q, bar, slant, curve) curve({ { 0.32, 0 }, { 0.68, 0 }, { 0.92, 0.09 }, { 1, 0.3 }, { 0.92, 0.51 }, { 0.68, 0.6 }, { 0.32, 0.6 }, { 0.08, 0.51 }, { 0, 0.3 }, { 0.08, 0.09 } }, true); curve({ { 0, 0.3 }, { 0, 0.68 }, { 0.1, 0.9 }, { 0.34, 1 }, { 0.7, 1 }, { 0.95, 0.87 } }) end,
		["8"] = function(W, H, t, q, bar, slant, curve) curve({ { 0.28, 0.54 }, { 0.72, 0.54 }, { 0.94, 0.66 }, { 0.94, 0.88 }, { 0.72, 1 }, { 0.28, 1 }, { 0.06, 0.88 }, { 0.06, 0.66 } }, true); curve({ { 0.28, 0.54 }, { 0, 0.4 }, { 0, 0.14 }, { 0.28, 0 }, { 0.72, 0 }, { 1, 0.14 }, { 1, 0.4 }, { 0.72, 0.54 } }, true) end,
	}
	-- h = height. o: w = width of a letter, t = width of a line, gap = space between letters (all as a share of h), d = depth, fit = squeeze to this total width. Middle = 0, 0
	local function word(str, h, o)
		o = o or {}
		local w0, t, gap, d, list, x = (o.w or 0.7) * h, (o.t or 0.2) * h, (o.gap or 0.2) * h, o.d or 0.14, {}, 0
		local q = t * 1.18
		for ch in string.gmatch(str, ".") do
			if ch == " " then x += w0 * 0.55 else
				local W = max(t, w0 * (WIDE[ch] or 1))
				local function add(m) table.insert(list, G.move(m, CF(x, 0, 0))) end
				GLYPH[ch](W, h, t, q, function(x0, y0, x1, y1) add(G.extrude({ { x0, y0 }, { x1, y0 }, { x1, y1 }, { x0, y1 } }, d)) end,
					function(xb, xt, y0, y1) add(G.extrude({ { xb, y0 }, { xb + q, y0 }, { xt + q, y1 }, { xt, y1 } }, d)) end,
					function(pts, closed) local p = {}; for i, k in pts do p[i] = { t / 2 + k[1] * (W - t), min(t / 2 + k[2] * (h - t), h) } end; add(line(p, t, d, closed)) end)
				x += W + gap
			end
		end
		x -= gap
		local k = o.fit and o.fit / x or 1
		return G.scale(G.move(join(list), CF(-x / 2, -h / 2, 0)), k, 1, 1)
	end

	-- a turned body with ribs that faces the viewer (knobs, focus rings): rows = { { radius, z }, ... }, n = ribs, k = depth of the grooves in units
	local function ribbed(rows, n, k)
		local t = {}
		for i, q in rows do
			t[i] = {}
			for j = 0, n - 1 do for h, d in { 0, 0, 1, 1 } do
				local a, r = 2 * pi * (j + ({ 0, 0.46, 0.58, 0.88 })[h]) / n, q[1] - k * d * (q[3] or 1)
				table.insert(t[i], V(cos(a) * r, sin(a) * r, q[2]))
			end end
		end
		return G.loft(t)
	end
	-- screws: places = CFrames, z looks out of the metal. Two shapes: the heads and their dark slots. cross = with a cross instead of a slot
	local function heads(places, r) local list = {}; for _, cf in places do table.insert(list, G.move(G.extrude(G.circle(r, 14), 0.14, { bevel = 0.04 }), cf * CF(0, 0, 0.04))) end; return join(list) end
	local function slots(places, r, cross) local list = {}; for i, cf in places do for _, a in cross and { 20, 110 } or { 20 + i * 47 } do table.insert(list, G.move(G.cube(r * 1.5, r * 0.34, 0.04), cf * CF(0, 0, 0.115) * rz(a))) end end; return join(list) end

	------------------------------------------------------------------------------------------------
	-- SNAPPO: the family camera of the sixties. Wide flat box, light front with a chrome frame, the flash tower rises out of the top
	Items.add("snappo", { name = "Snappo", family = "Cameras", level = "Common", yaw = 24 }, function(s)
		local PANEL, CREAM, RED = c(212, 210, 204), c(206, 196, 176), s:check("color", c(190, 14, 34), c(240, 124, 14))
		local CHROME, PLATE, RIM = c(134, 130, 123), c(168, 164, 156), c(154, 150, 143)
		-- our sign: an eye. w = width
		local function eye(w, d)
			local top, pts = {}, {}
			for i = 0, 12 do local x = -1 + i / 6; top[i + 1] = { x * w / 2, (1 - x * x) * w * 0.27 } end
			for i = 1, #top do pts[i] = top[i] end
			for i = #top - 1, 2, -1 do table.insert(pts, { top[i][1], -top[i][2] }) end
			return G.join(line(pts, w * 0.1, d, true), G.extrude(G.circle(w * 0.135, 20), d))
		end
		-- body: black leather, the upper part is a hair wider
		s:mesh("snappo.body", function() return G.join(G.move(G.extrude(G.roundRect(21.7, 10, 0.3, 3), 9, { bevel = 0.12 }), CF(0, 5, 0.5)), speck(0, 5, -4.98)) end, LEATHER, "Stud")
		local NOTCH = { { -11, 10.1 }, { 11, 10.1 }, { 11, 13 }, { -3.1, 13 }, { -3.1, 11.9 }, { -7.45, 11.9 }, { -7.45, 13 }, { -11, 13 } } -- in the front edge, for the flash button
		s:mesh("snappo.cap", function()
			return G.join(G.move(G.extrude(G.roundRect(22, 2.9, 0.3, 3), 7.8, { bevel = 0.05 }), CF(0, 11.55, -0.1)), G.move(G.extrude(soften(NOTCH, { 0.3, 0.3, 0.3, 0, 0, 0, 0, 0.3 }, 3), 1.3, { bevel = 0.05 }), CF(0, 0, 4.35)), speck(0, 9.01, -4.98), speck(0, 9.01, 4.98))
		end, LEATHER, "Stud")
		s:box(0, 9.8, 0.4, 21.5, 0.5, 8.9, DEEP, "Smooth")
		-- front: cream frame with a step for the flash button, black strip, chrome frame, light panel
		s:mesh("snappo.frame", function()
			local o = { { -10.7, 0.24 }, { 10.7, 0.24 }, { 10.7, 12.74 }, { -3, 12.74 }, { -3, 11.98 }, { -7.55, 11.98 }, { -7.55, 12.74 }, { -10.7, 12.74 } }
			local i = { { -10.26, 0.66 }, { 10.26, 0.66 }, { 10.26, 12.32 }, { -2.58, 12.32 }, { -2.58, 11.56 }, { -7.97, 11.56 }, { -7.97, 12.32 }, { -10.26, 12.32 } }
			return G.frame(soften(o, { 0.4, 0.4, 0.4, 0.12, 0.12, 0.12, 0.12, 0.4 }, 3), soften(i, 0.1, 3), 0.7, { bevel = 0.07 })
		end, CREAM, "Smooth", { at = CF(0, 0, 5.2) })
		s:box(0, 0.4, 4.9, 20.8, 12.1, 0.4, DEEP, "Smooth")
		s:mesh("snappo.chrome", function()
			local function r(x, y0, y1) return { { -x, y0 }, { x, y0 }, { x, y1 }, { -x, y1 } } end
			local a, b, c2 = soften(r(10.24, 0.68, 9.12), 0.3, 3), soften(r(10.12, 0.86, 8.76), 0.2, 3), soften(r(10.05, 1.19, 8.31), 0.12, 3)
			local rows = {}
			for _, q in { { a, 5 }, { a, 5.34 }, { b, 5.52 }, { c2, 5.36 }, { c2, 5 } } do local t = {}; for k, p in q[1] do t[k] = V(p[1], p[2], q[2]) end; table.insert(rows, t) end
			return G.loft(rows, { closed = true })
		end, CHROME, "Chrome", { crease = 20, reflect = 0.05 })
		s:box(0, 1.25, 5.05, 20, 7, 0.4, PANEL, "Paint")
		-- left window with even small squares, crooked in the fake
		s:mesh("snappo.winframe", function() return G.frame(G.roundRect(8.1, 2.34, 0.12, 2), G.roundRect(7.5, 1.74, 0.05, 2), 0.36, { bevel = 0.06 }) end, PLATE, "Chrome", { at = CF(-5.98, 10.7, 5.2) })
		local crooked = s:check("seams", false, true)
		s:mesh(crooked and "snappo.squares.fake" or "snappo.squares", function()
			local list, nx, ny, w, h = {}, 8, 3, 7.5, 1.74
			local function node(i, j) -- a crossing of the lines
				local x, y = -w / 2 + w * i / nx, -h / 2 + h * j / ny
				if crooked and i > 0 and i < nx then x += 0.3 * sin(i * 2.2 + j * 2.6) end
				if crooked and j > 0 and j < ny then y += 0.15 * sin(i * 1.9 + j * 4) end
				return V(x, y, 0)
			end
			for i = 0, nx - 1 do for j = 0, ny - 1 do
				local a, b, c2, d = node(i, j), node(i + 1, j), node(i + 1, j + 1), node(i, j + 1)
				local m = (a + b + c2 + d) / 4
				local t = {}
				for k, p in { a, b, c2, d } do local q = p - m; t[k] = { m.X + q.X - math.sign(q.X) * 0.07, m.Y + q.Y - math.sign(q.Y) * 0.06 } end
				table.insert(list, G.extrude(t, 0.16, { bevel = 0.04 }))
			end end
			return join(list)
		end, c(60, 61, 71), "Smooth", { at = CF(-5.98, 10.7, 5.16) })
		-- viewfinder: clear block with a round lens in it
		s:mesh("snappo.finder", function() return slab(3, 2.95, 0.4, 0.2) end, c(118, 117, 116), "Gloss", { at = CF(0.03, 10.72, 5.2) })
		s:mesh("snappo.finderlens", function() local t = { { -1.24, -1.02 }, { 1.24, -1.02 } }; for _, p in G.arc(0, 0, 1.24, 0, 180, 18) do table.insert(t, p) end; return G.extrude(t, 0.3, { bevel = 0.1 }) end, c(66, 66, 70), "Gloss", { at = CF(0.03, 10.76, 5.36) })
		s:shCF("dome", CF(0.03, 10.76, 5.48) * rx(90), 1.8, 0.34, 1.8, c(27, 30, 44), "Gloss")
		s:shCF("egg", CF(-0.28, 11.08, 5.74) * rz(35), 0.6, 0.34, 0.16, c(206, 216, 230), "Smooth")
		s:shCF("egg", CF(0.34, 10.42, 5.73), 0.24, 0.2, 0.14, c(206, 216, 230), "Smooth")
		-- name plate
		s:mesh("snappo.plate", function() return slab(8.2, 2.42, 0.36, 0.12) end, PLATE, "Chrome", { at = CF(5.9, 10.68, 5.2) })
		s:box(4.94, 10.38, 5.24, 5.86, 1.24, 0.36, DEEP, "Smooth")
		s:box(4.94, 9.66, 5.24, 5.86, 0.6, 0.36, DEEP, "Smooth")
		local label = s:check("label", "SNAPPO", "SNAPO")
		s:mesh(label == "SNAPPO" and "snappo.name" or "snappo.name.fake", function() return word(label, 0.88, { w = 0.86, t = 0.23, gap = 0.17, d = 0.12 }) end, c(226, 226, 224), "Smooth", { at = CF(4.94, 11, 5.46) })
		s:mesh("snappo.word", function() return word("CAMERA", 0.34, { w = 1, t = 0.22, gap = 1.05, d = 0.08 }) end, c(226, 226, 224), "Smooth", { at = CF(4.94, 9.96, 5.44) })
		s:mesh("snappo.number", function() return word("63", 1.66, { w = 0.44, t = 0.12, gap = 0.12, d = 0.08 }) end, c(190, 14, 34), "Smooth", { at = CF(8.94, 10.68, 5.4) })
		-- flash button in the step of the frame
		s:mesh("snappo.button", function() return G.move(G.extrude({ { 3.6, 11.8 }, { 3.6, 12.72 }, { 5.16, 12.72 }, { 5.32, 12.56 }, { 5.32, 11.8 } }, 3.4, { bevel = 0.05 }), ry(-90)) end, c(164, 158, 146), "Chrome", { at = CF(-5.27, 0, 0), crease = 25 })
		for i = 0, 2 do s:box(-5.27, 12.66, 4.05 + i * 0.4, 3, 0.1, 0.13, STEEL_D, "Smooth") end
		-- lens: silver ribs on a black barrel, chrome rim, five steps down to the glass
		local lens = s:turn(CF(0, 4.75, 0))
		lens:mesh("snappo.flange", function() return ringZ({ { 2.9, 5.2 }, { 3.6, 5.2 }, { 3.6, 5.34 }, { 3.52, 5.42 }, { 2.9, 5.42 } }) end, PLATE, "Chrome")
		lens:mesh("snappo.groove", function() return ringZ({ { 2.9, 5.3 }, { 3.4, 5.3 }, { 3.4, 5.48 }, { 2.9, 5.48 } }) end, DEEP, "Smooth")
		lens:mesh("snappo.barrel", function() return ringZ({ { 2.5, 5.2 }, { 3.06, 5.2 }, { 3.06, 6.6 }, { 3.27, 6.64 }, { 3.27, 6.84 }, { 2.5, 6.88 } }) end, DEEP, "Smooth")
		lens:mesh("snappo.ribs", function() return G.spin(nil, 48, "z", function() return G.move(G.cube(0.25, 0.4, 1.5), CF(0, 3.13, 6.18)) end) end, RIM, "Chrome")
		lens:mesh("snappo.rim", function() return ringZ({ { 2.72, 6.5 }, { 3.02, 6.5 }, { 3.06, 6.94 }, { 3, 7.12 }, { 2.88, 7.2 }, { 2.76, 7.16 }, { 2.7, 7.02 } }, 64) end, RIM, "Chrome", { reflect = 0.08 })
		local steps = s:check("count", 5, 4)
		local R0, R1, Z0, Z1 = 2.74, 1, 6.96, 5.9 -- outer edge and glass
		lens:mesh(steps == 5 and "snappo.cone" or "snappo.cone.fake", function()
			local t = { { 2.9, 5.3 }, { 2.9, Z0 } }
			for i = 0, steps - 1 do -- a flat ledge, then a slope down to the next one
				local r, r2, z, z2 = lerp(R0, R1, i / steps), lerp(R0, R1, (i + 1) / steps), lerp(Z0, Z1, i / steps), lerp(Z0, Z1, (i + 1) / steps)
				table.insert(t, { r, z }); table.insert(t, { lerp(r, r2, 0.55), z }); table.insert(t, { r2, z2 })
			end
			table.insert(t, { 0.8, Z1 - 0.1 }); table.insert(t, { 0.8, 5.3 })
			return ringZ(t, 48)
		end, c(34, 34, 40), "Smooth", { crease = 20 })
		for i = 0, steps - 1 do -- the rings to count, darker towards the glass
			local r, z, v = lerp(R0, R1, (i + 0.36) / steps), lerp(Z0, Z1, i / steps), 168 - 62 * i / (steps - 1)
			lens:mesh("snappo.step" .. i .. (steps == 5 and "" or ".fake"), function() return ringZ({ { r - 0.06, z - 0.1 }, { r + 0.06, z - 0.1 }, { r + 0.06, z + 0.05 }, { r - 0.06, z + 0.05 } }, 48) end, c(v, v - 2, v - 4), "Smooth")
		end
		lens:shCF("dome", CF(0, 0, 5.72) * rx(90), 2.1, 0.62, 2.1, c(88, 94, 112), "Gloss")
		local glint = lens:limb("Glint", nil, "glow 1.9 10 pulse 0.9")
		glint:shCF("egg", CF(-0.32, 0.34, 6.2) * rz(40), 0.5, 0.32, 0.2, c(118, 122, 130), "Smooth")
		-- red badge with the eye
		s:mesh("snappo.badge", function() return slab(3.7, 1.74, 0.24, 0.1, 0.05) end, PLATE, "Chrome", { at = CF(-6.4, 5.95, 5.32) })
		s:mesh("snappo.badgered", function() return slab(3.24, 1.28, 0.2, 0.05, 0.04) end, RED, "Gloss", { at = CF(-6.4, 5.95, 5.4) })
		s:mesh("snappo.eye", function() return G.join(eye(1.72, 0.1), G.move(G.cube(0.42, 0.12, 0.1), CF(-1.22, 0, 0)), G.move(G.cube(0.42, 0.12, 0.1), CF(1.22, 0, 0))) end, c(226, 226, 224), "Smooth", { at = CF(-6.4, 5.95, 5.53) })
		-- shutter lever: goes down when the flash is up
		s:mesh("snappo.leverframe", function() return G.frame(G.roundRect(3.1, 1.7, 0.12, 2), G.roundRect(2.4, 1.02, 0.05, 2), 0.3, { bevel = 0.05 }) end, PLATE, "Chrome", { at = CF(6.1, 3.35, 5.34) })
		s:box(6.1, 2.8, 5.2, 2.5, 1.1, 0.2, DEEP, "Smooth")
		local lever = s:limb("Lever", CF(6.1, 3.42, 5.42), "slide y -0.16 10 pulse 0.8")
		lever:cylX(0, 0, 0, 0.62, 1.5, RIM, "Chrome")
		for _, x in { -0.93, 0.93 } do lever:box(x, -0.4, 0, 0.38, 0.8, 0.5, CREAM, "Smooth") end
		-- flash tower: a mirror between black walls, the bulb gives one soft light
		local flash = s:limb("Flash", CF(6.1, 13, 0.5), "slide y 7.2 10 hold")
		flash:mesh("snappo.lid", function() return G.join(G.extrude(G.roundRect(8.36, 6.36, 0.3, 3), 0.5, { up = true, bevel = 0.14 })) end, INK, "Smooth", { at = CF(0, 0.02, 0) })
		flash:mesh("snappo.lidtop", function() return G.join(G.move(G.cube(7.4, 0.14, 0.34), CF(0, 0.54, 2.3)), G.move(G.cube(7.4, 0.14, 0.34), CF(0, 0.54, -2.3))) end, c(74, 76, 88), "Smooth")
		flash:mesh("snappo.bolt", function() return G.extrude({ { -1.7, -0.1 }, { 0.25, 0.62 }, { 0.1, 0.12 }, { 1.7, 0.1 }, { -0.25, -0.62 }, { -0.1, -0.12 } }, 0.14, { up = true }) end, PLATE, "Chrome", { at = CF(0, 0.48, 0) })
		flash:mesh("snappo.walls", function()
			local list = { G.move(G.cube(8, 8, 0.6), CF(0, -4, -2.7)), G.move(G.cube(7.6, 0.5, 5.6), CF(0, -0.25, 0)), G.move(G.cube(7.6, 2, 5.6), CF(0, -6.9, 0)) }
			for _, x in { -3.75, 3.75 } do table.insert(list, G.move(G.cube(0.5, 8, 6), CF(x, -4, 0))) end
			return join(list)
		end, c(40, 41, 49), "Stud")
		local function mirror(from, to) -- strips of a bent mirror
			local list = {}
			for _, i in from do
				local t = {}
				for k, a in { i, i + 1 } do local q = rad(-62 + 124 * (a - 1) / to); t[k] = V(sin(q) * 4.05, 0, 1.75 - cos(q) * 4.1) end
				local b = V(0, 0, -0.2)
				table.insert(list, G.loft({ { t[1] + V(0, -5.9, 0), t[2] + V(0, -5.9, 0), t[2] + V(0, -5.9, 0) + b, t[1] + V(0, -5.9, 0) + b }, { t[1] + V(0, -0.45, 0), t[2] + V(0, -0.45, 0), t[2] + V(0, -0.45, 0) + b, t[1] + V(0, -0.45, 0) + b } }))
			end
			return join(list)
		end
		flash:mesh("snappo.mirror1", function() return mirror({ 3, 6, 8, 11 }, 12) end, c(196, 198, 202), "Gloss")
		flash:mesh("snappo.mirror2", function() return mirror({ 2, 5, 9, 10 }, 12) end, c(110, 114, 124), "Gloss")
		flash:mesh("snappo.mirror3", function() return mirror({ 1, 7, 12 }, 12) end, c(50, 52, 62), "Gloss")
		flash:mesh("snappo.mirror4", function() return mirror({ 4 }, 12) end, c(196, 132, 58), "Gloss")
		flash:cylCF(CF(0, -5.5, 0.4) * rz(90), 0.9, 0.9, RIM, "Chrome")
		local bulb = flash:limb("Bulb", nil, "glow 1.75 10 pulse 0.8")
		bulb:shCF("egg", CF(0, -4, 0.4), 1.3, 2.4, 1.3, c(102, 95, 84), "Neon")
		-- left side: slot with the film lever, thumb lever at the back. Right side: eye, wire and cord of the strap
		s:mesh("snappo.slot", function() return G.move(G.frame(G.roundRect(1.5, 2.9, 0.2, 3), G.roundRect(0.9, 2.3, 0.1, 3), 0.24, { bevel = 0.05 }), ry(-90)) end, CHROME, "Chrome", { at = CF(-10.92, 6.4, 0.5) })
		s:box(-10.8, 5.2, 0.5, 0.2, 2.4, 1, DEEP, "Smooth")
		s:box(-11.05, 5.5, 0.5, 0.5, 0.8, 0.7, CREAM, "Smooth")
		s:mesh("snappo.thumb", function() return G.extrude(soften({ { -3.75, -3.5 }, { -3.75, -5 }, { 0.6, -5 }, { 0.6, -3.5 } }, 0.7, 4), 0.42, { up = true, bevel = 0.12 }) end, CHROME, "Chrome", { at = CF(-7.95, 9.75, 0) })
		s:mesh("snappo.lug", function() return G.move(G.frame(G.roundRect(1.5, 2.2, 0.3, 3), G.roundRect(0.6, 1, 0.2, 3), 0.4, { bevel = 0.08 }), ry(90)) end, CHROME, "Chrome", { at = CF(11.05, 7, 2.6) })
		s:cylX(11.4, 7.05, 2.6, 0.5, 1, CHROME, "Chrome")
		local strap = s:limb("Strap", CF(12, 7.05, 2.6) * ry(-35), "turn x 5 6")
		strap:mesh("snappo.wire", function() return G.tube({ V(-0.3, 0.12, 0), V(0, 0.26, 0), V(0.34, 0.1, 0), V(0.5, -0.4, 0), V(0.52, -1.2, 0), V(0.34, -1.95, 0), V(0, -2.15, 0), V(-0.34, -1.95, 0), V(-0.52, -1.2, 0), V(-0.46, -0.4, 0) }, 0.13, { n = 8, closed = true }) end, RIM, "Chrome")
		strap:mesh("snappo.cord", function()
			local function braid(x, y0, y1) local t, r = {}, {}; for i = 0, 10 do t[i + 1] = V(x + 0.03 * sin(i * 1.3), lerp(y0, y1, i / 10), 0.03 * sin(i)); r[i + 1] = 0.27 + 0.05 * (i % 2) end; return G.tube(t, r, { n = 8 }) end
			local loop, r = {}, {}
			for i = 0, 10 do local a = rad(180 + 18 * i); loop[i + 1] = V(cos(a) * 0.3, -5.95 + sin(a) * 0.62, 0); r[i + 1] = 0.27 + 0.05 * (i % 2) end
			return G.join(braid(-0.3, -1.9, -3.4), braid(0.3, -1.9, -3.4), braid(-0.3, -5, -5.95), braid(0.3, -5, -5.95), G.tube(loop, r, { n = 8 }))
		end, c(40, 41, 49), "Smooth", { crease = 60 })
		strap:mesh("snappo.tube", function() return G.move(slab(1.36, 1.8, 0.78, 0.2, 0.12), CF(0, -4.2, 0)) end, RIM, "Chrome")
		-- back: silver shell with slanted edges, small window above, leather door with the long window
		local function shell(y0, y1, cut) -- seen from behind
			local rows = {}
			for _, q in { { 0, -3.9 }, { 0, -4.5 }, { 1, -5.5 } } do
				local t = {}
				for k, p in soften({ { -11.04 + q[1] * 1.5, y0 + q[1] * cut[1] }, { 11.04 - q[1] * 1.5, y0 + q[1] * cut[1] }, { 11.04 - q[1] * 1.5, y1 - q[1] * cut[2] }, { -11.04 + q[1] * 1.5, y1 - q[1] * cut[2] } }, 0.3, 3) do t[k] = V(p[1], p[2], q[2]) end
				table.insert(rows, t)
			end
			return G.loft(rows)
		end
		s:mesh("snappo.back1", function() return shell(10.12, 13.02, { 0.15, 0.6 }) end, RIM, "Chrome", { crease = 20, reflect = 0.05 })
		s:mesh("snappo.back2", function() return shell(0.02, 9.8, { 0.4, 0.15 }) end, RIM, "Chrome", { crease = 20, reflect = 0.05 })
		s:box(0, 0.9, -5.4, 18, 8, 0.36, LEATHER, "Stud")
		for _, x in { -5.6, 5.6 } do s:box(x, 10.25, -5.4, 7, 2, 0.3, RIM, "Paint") end
		s:mesh("snappo.eyepiece", function() return G.frame(G.roundRect(3.4, 2.3, 0.15, 2), G.roundRect(1.8, 0.9, 0.05, 2), 0.7, { bevel = 0.1 }) end, INK, "Smooth", { at = CF(0, 11.3, -5.45) })
		s:box(0, 10.7, -5.5, 2, 1.1, 0.24, c(44, 58, 92), "Gloss")
		s:mesh("snappo.doorframe", function() return G.frame(G.roundRect(7.4, 2.7, 0.2, 3), G.roundRect(6.4, 1.7, 0.1, 3), 0.4, { bevel = 0.08 }) end, PLATE, "Chrome", { at = CF(0, 4.9, -5.66) })
		s:box(0, 4, -5.56, 6.5, 1.8, 0.2, c(236, 164, 22), "Smooth")
		s:mesh("snappo.film", function() return G.join(G.move(eye(1.9, 0.08), CF(-1.9, 0, 0)), G.move(word("FILM", 0.62, { w = 0.8, t = 0.24, gap = 0.24, d = 0.08 }), CF(1.05, 0.22, 0)), G.move(G.cube(3, 0.14, 0.08), CF(1.05, -0.42, 0))) end, INK, "Smooth", { at = CF(0, 4.9, -5.68) * ry(180) })
		s:mesh("snappo.latch", function() return G.move(G.join(slab(0.8, 2.2, 0.4, 0.2, 0.08), G.move(G.cube(0.5, 0.16, 0.1), CF(0, 0.5, 0.24)), G.move(G.cube(0.5, 0.16, 0.1), CF(0, 0, 0.24)), G.move(G.cube(0.5, 0.16, 0.1), CF(0, -0.5, 0.24))), ry(90)) end, STEEL_D, "Smooth", { at = CF(10.98, 2.6, -2.4) })
	end)

	------------------------------------------------------------------------------------------------ more tools
	-- cast housing with round edges on all sides, faces the viewer. r = corners, e = edges at the front and back
	local function housing(w, h, d, r, e, n)
		local rows = {}
		for side = -1, 1, 2 do for i = 0, 4 do
			local a = rad(22.5 * (side < 0 and i or 4 - i))
			local inn, z = e * (1 - sin(a)), side * (d / 2 - e * (1 - cos(a)))
			local t = {}
			for k, p in G.roundRect(w - 2 * inn, h - 2 * inn, max(r - inn, 0.03), n or 5) do t[k] = V(p[1], p[2], z) end
			table.insert(rows, t)
		end end
		return G.loft(rows)
	end
	local function turned(profile, x, z, n) return G.move(G.lathe(profile, { n = n or 26 }), CF(x, 0, z)) end -- stands on Y
	local function pillar(outline, x, y0, z, h) return G.move(G.extrude(outline, h, { up = true }), CF(x, y0, z)) end
	local function arcwords(list, size, r, z, o) for _, q in list do o[#o + 1] = G.move(word(q[1], size, { w = 0.62, t = 0.17, gap = 0.2, d = 0.08 }), rz(q[2]) * CF(r, 0, z) * rz(q[3] or -90)) end end -- words along a circle: { text, angle, own turn }

	------------------------------------------------------------------------------------------------
	-- NIKONAUT: the diver's camera of the eighties. Rugged block, two ribbed orange panels, huge lens with a knob on both sides, tall finder
	Items.add("nikonaut", { name = "Nikonaut", family = "Cameras", level = "Rare", yaw = 22 }, function(s)
		local ORANGE, wavy = s:check("color", c(222, 82, 30), c(150, 16, 30)), s:check("seams", false, true)
		local BLACK, COAL, HOLE = c(57, 54, 54), c(45, 41, 39), c(20, 19, 21) -- neutral: the sky already adds a little blue
		local RIM, PLATE, WHITE = c(122, 119, 113), c(154, 150, 143), c(222, 222, 218)
		-- body, block in the middle, finder tower
		s:mesh("nikonaut.body", function() return G.join(G.move(housing(23, 12.2, 8, 1.6, 0.45, 6), CF(0, 6.1, -3)), speck(12.49, 5, -3.2)) end, BLACK, "Stud")
		s:mesh("nikonaut.block", function() return G.join(G.move(housing(11, 12, 2.4, 0.4, 0.2, 3), CF(1.5, 6, 1)), speck(7.99, 6, 1.2)) end, BLACK, "Stud")
		local TX = 1.8 -- middle of the tower
		local function half(y) return lerp(3.9, 2.35, (y - 11.6) / 4.5) end
		s:mesh("nikonaut.tower", function()
			local rows = {}
			for _, q in { { 0.18, 2.1, 1.1 }, { 0, 1.92, 0.92 }, { 0, -6.6, -6.6 }, { 0.18, -6.8, -6.8 } } do
				local t = {}
				local b, h, y1 = half(11.6) - q[1], half(16.1) - q[1], 16.1 - q[1]
				for k, p in soften({ { TX - b, 11.6 }, { TX + b, 11.6 }, { TX + h, y1 }, { TX - h, y1 } }, { 0.05, 0.05, 0.4, 0.4 }, 4) do t[k] = V(p[1], p[2], lerp(q[2], q[3], (p[2] - 11.6) / 4.5)) end
				table.insert(rows, t)
			end
			return G.join(G.loft(rows), speck(TX + 3.9, 12, -6.99))
		end, BLACK, "Stud")
		-- orange rubber with ribs: left and right in front, one large panel at the back. The grooves of a fake are crooked
		s:mesh(wavy and "nikonaut.panels.fake" or "nikonaut.panels", function()
			local list = {}
			local function ribs(L, R, z)
				local steps = wavy and 9 or 1
				for i = 0, 9 do
					local t, a, b = {}, 1.6 + i, 2.4 + i
					local function w(k, j) return wavy and j > 0 and j < 10 and 0.2 * sin(k * (R(6) - L(6)) * 1.75 + j * 1.5) * min(1, 9 * k * (1 - k)) or 0 end
					for k = 0, steps do t[#t + 1] = { lerp(L(a), R(a), k / steps), a + w(k / steps, i) } end
					for k = 1, 4 do local y = lerp(a, b, k / 5); t[#t + 1] = { R(y), y } end
					for k = steps, 0, -1 do t[#t + 1] = { lerp(L(b), R(b), k / steps), b + w(k / steps, i + 1) } end
					for k = 4, 1, -1 do local y = lerp(a, b, k / 5); t[#t + 1] = { L(y), y } end
					table.insert(list, G.move(G.extrude(t, 0.9, { bevel = 0.09 }), CF(0, 0, z)))
				end
			end
			local function round(x, low, high) -- right edge at x with round corners
				return function(y)
					local r = y < 6.5 and low or high
					local d = max(0, r - (y < 6.5 and y - 1.5 or 11.5 - y))
					return x - r + sqrt(max(0, r * r - d * d))
				end
			end
			ribs(function(y) return y > 10.4 and -8.2 or -9 end, function() return -3.4 end, 1.3)
			ribs(function() return 6.6 end, round(11, 1.5, 1.2), 1.3)
			ribs(function(y) return lerp(-4.4, -2.4, (y - 1.5) / 10) end, round(11, 1.2, 1.2), -7.3)
			return join(list)
		end, ORANGE, "Stud")
		-- hand grip at the left, with the head for the shutter button
		s:mesh("nikonaut.grip", function()
			local bar = soften({ { -11.3, 0.1 }, { -7.66, 0.1 }, { -7.66, 2.6 }, { -8.05, 3.2 }, { -8.05, 8.4 }, { -11.3, 8.4 } }, 0.22, 3)
			local head = soften({ { -11.3, 8.02 }, { -8.3, 8.02 }, { -7.6, 8.7 }, { -5.8, 8.7 }, { -5.3, 9.2 }, { -5.3, 10.9 }, { -10.7, 10.9 }, { -11.3, 10.4 } }, 0.15, 3)
			return G.join(G.move(G.extrude(bar, 2.4, { bevel = 0.3 }), CF(0, 0, 1.7)), G.move(G.extrude(head, 2.8, { bevel = 0.15 }), CF(0, 0, 1.9)), G.move(housing(3.1, 1.6, 1.5, 0.3, 0.12, 3), CF(-6.86, 11.16, 1.2)), speck(-4.71, 6, 1.3))
		end, BLACK, "Stud")
		for _, q in { { -6, 4.4 }, { 8.6, 3.6 } } do s:box(q[1], 2, 1, q[2], 9, 0.3, c(74, 26, 14), "Smooth") end -- dark bottom of the grooves
		s:box(4, 2, -7, 12.4, 9, 0.3, c(74, 26, 14), "Smooth")

		-- all black smooth parts in one shape: dials, wind lever, frames, hinges
		s:mesh("nikonaut.trim", function()
			local list = {}
			local function add(m) table.insert(list, m) end
			-- left dial with a second step, right dial with the handle
			add(turned({ { 2.05, 12 }, { 2.05, 12.7 } }, -6.27, -2.9)); add(pillar(G.gear(26, 2.34, 2.12), -6.27, 12.62, -2.9, 1.3)); add(turned({ { 2.02, 13.8 }, { 2.02, 14 }, { 1.3, 14.06 } }, -6.27, -2.9)); add(turned({ { 1.2, 13.9 }, { 1.27, 14.05 }, { 1.27, 14.95 }, { 1.14, 15.16 }, { 0.9, 15.2 } }, -6.27, -2.9))
			add(turned({ { 2.1, 12 }, { 2.1, 12.8 } }, 8.25, -2.9)); add(pillar(G.gear(34, 2.46, 2.28), 8.25, 12.72, -2.9, 1.25)); add(turned({ { 2.2, 13.8 }, { 2.2, 14.05 }, { 1.7, 14.1 } }, 8.25, -2.9)); add(turned({ { 1.55, 14 }, { 1.62, 14.15 }, { 1.62, 14.75 }, { 1.45, 14.92 }, { 1.2, 14.95 } }, 8.25, -2.9))
			for i = 0, 3 do add(G.move(G.cube(0.95, 0.14, 0.16), CF(9.62, 15.12, -2.9) * rz(-52) * CF(0, 0.12, -0.36 + i * 0.24))) end
			add(G.move(G.cube(1, 0.22, 1.05), CF(9.62, 15.02, -2.9) * rz(-52)))
			-- wind lever behind the left dial, small box next to it
			add(G.move(housing(3.5, 1.7, 1.5, 0.35, 0.2, 3), CF(-3.75, 14.5, -5.7))); add(G.move(G.cube(1.6, 0.7, 1.2), CF(-5.4, 14.4, -4.9) * ry(38)))
			for i = 0, 3 do add(G.move(G.cube(0.16, 1.5, 0.3), CF(-3.6 + i * 0.4, 14.5, -4.92))) end
			add(G.move(slab(2.1, 1.3, 1.8, 0.12, 0.08), CF(-2.9, 12.65, -2.6)))
			add(turned({ { 0.6, 12.1 }, { 0.95, 12.1 }, { 0.95, 12.36 }, { 0.8, 12.42 }, { 0.6, 12.3 } }, -9.7, -3.6)) -- picture counter
			-- finder: fine grooves around the window, dark frame
			local face = CF(TX, 11.6, 2.12) * rx(-12.53)
			for i = 0, 13 do
				local y = 0.56 + i * 0.26
				local w = lerp(3.2, 2.02, i / 13)
				if y > 0.8 and y < 3.62 then for _, q in { -1, 1 } do add(G.move(G.cube(w - 2.02, 0.16, 0.16), face * CF(q * (w + 2.02) / 2, y, 0))) end else add(G.move(G.cube(2 * w, 0.16, 0.16), face * CF(0, y, 0))) end
			end
			add(G.move(G.frame(G.roundRect(4.3, 3, 0.25, 3), G.roundRect(3.9, 2.6, 0.2, 3), 0.34, { bevel = 0.05 }), face * CF(0, 2.2, 0.04)))
			add(G.move(G.frame(G.roundRect(4.5, 3.6, 0.5, 4), G.roundRect(3.1, 2.3, 0.35, 4), 0.7, { bevel = 0.12 }), CF(TX, 13.95, -6.85))) -- eyepiece at the back
			for x = -1, 1, 2 do for y = -1, 1, 2 do add(G.move(G.join(G.move(G.cube(0.3, 0.07, 0.05), CF(-x * 0.12, 0, 0)), G.move(G.cube(0.07, 0.24, 0.05), CF(0, -y * 0.09, 0))), face * CF(-0.16 + x * 0.68, 2.56 + y * 0.42, 0.16))) end end
			-- name plate, lever and button at the grip
			add(G.move(slab(8.3, 1.24, 0.3, 0.12, 0.05), CF(TX, 11.17, 2.2)))
			add(G.move(slab(1.3, 0.85, 0.5, 0.1, 0.06), CF(-9.45, 9.35, 3.35))); add(G.move(slab(1.2, 0.3, 0.3, 0.05, 0.04), CF(-9.45, 9, 3.62)))
			add(G.move(housing(2.1, 1.2, 1.3, 0.25, 0.16, 3), CF(-6.95, 11.45, 2.5)))
			-- left side: hinge plate. Right side: plate with the latch. Back: door latch with its axle
			add(G.move(slab(3.2, 7.2, 0.7, 0.2, 0.1), CF(-11.6, 6.8, -3.4) * ry(90))); add(G.move(slab(5.4, 7.4, 0.8, 1.9, 0.14), CF(11.65, 5.6, -3.2) * ry(90)))
			add(G.move(G.extrude(soften({ { -4, 9 }, { -5.3, 1.3 }, { -11, 1.3 }, { -11, 9 } }, 0.5, 4), 0.7, { bevel = 0.12 }), CF(0, 0, -7.25)))
			add(turned({ { 0.45, 1.2 }, { 0.68, 1.35 }, { 0.68, 1.95 }, { 0.5, 2.05 }, { 0.5, 8.35 }, { 0.68, 8.45 }, { 0.68, 9.05 }, { 0.45, 9.2 } }, -11.25, -6.95, 18))
			for _, q in { { -11.65, 9.7 }, { 11.65, 10.6 } } do add(G.move(slab(1.5, 1.5, 0.7, 0.3, 0.1), CF(q[1], q[2], -1.6) * ry(90))) end -- under the strap lugs
			return join(list)
		end, COAL, "Smooth", { crease = 30 })

		-- lens: huge black barrel, knurled ring, worn silver edge, flat face with the two white arrows
		local lens = s:turn(CF(2, 5.05, 0))
		lens:mesh("nikonaut.barrel", function() return ringZ({ { 2.3, 2 }, { 4.8, 2 }, { 4.8, 2.5 }, { 4.6, 2.6 }, { 4.6, 4.7 }, { 4.75, 4.85 }, { 4.75, 5.6 }, { 4.82, 5.8 }, { 4.82, 7.2 }, { 4.7, 7.42 }, { 4.5, 7.44 }, { 4.36, 7.3 }, { 4.32, 6.7 }, { 2.3, 6.7 } }, 52) end, COAL, "Smooth")
		lens:mesh("nikonaut.knurl", function() return G.join(G.spin(nil, 46, "z", function() return G.move(G.cube(0.37, 0.42, 1.9), CF(0, 4.75, 3.72)) end), ringZ({ { 2.45, 6.4 }, { 4.3, 6.4 }, { 4.3, 6.8 }, { 2.45, 6.8 } }, 48)) end, c(52, 50, 50), "Smooth")
		lens:mesh("nikonaut.rings", function() return G.join(ringZ({ { 4.5, 2.58 }, { 4.84, 2.58 }, { 4.84, 2.72 }, { 4.5, 2.72 } }, 40), ringZ({ { 4.72, 7.34 }, { 4.79, 7.28 }, { 4.73, 7.44 }, { 4.66, 7.46 } }, 56)) end, RIM, "Chrome")
		local function segment(r0, r1, a0, a1, d) local t = G.arc(0, 0, r1, a0, a1, 20); for _, p in G.arc(0, 0, r0, a1, a0, 20) do table.insert(t, p) end; return G.extrude(t, d) end
		lens:mesh("nikonaut.scale", function() return G.move(segment(3.1, 3.98, 30, 150, 0.08), CF(0, 0, 6.82)) end, c(166, 170, 160), "Smooth")
		lens:mesh("nikonaut.inside", function() -- dark steps down to the glass, a dark field for the white numbers, black numbers of the scale
			local list = { ringZ({ { 2.4, 5 }, { 2.4, 6.84 }, { 2.3, 6.88 }, { 2.2, 6.7 }, { 2.16, 6.2 }, { 1.7, 6.1 }, { 1.62, 5.7 }, { 1.5, 5.6 }, { 1.5, 5 } }, 40), G.move(segment(3.12, 4.05, 212, 322, 0.06), CF(0, 0, 6.8)) }
			arcwords({ { "2", 142 }, { "3", 126 }, { "5", 111 }, { "10", 97 }, { "8", 82, 0 } }, 0.42, 3.34, 6.88, list)
			return join(list)
		end, HOLE, "Smooth")
		lens:mesh("nikonaut.red", function() local list = {}; arcwords({ { "6", 137 }, { "10", 119 }, { "15", 104 }, { "30", 89 }, { "FT", 58 } }, 0.32, 3.75, 6.88, list); table.insert(list, G.move(word("R", 0.5, { d = 0.1 }), CF(-6.27, 14, -2.9) * CF(-2, -5.05, 0) * rx(-90) * CF(0, -1.66, 0.04) * rz(180))); return join(list) end, c(196, 34, 28), "Smooth")
		local function arrow(a0, a1) -- white line: starts at the rim, steps in, runs along the hole and ends in a tip
			local t = {}
			for _, p in { { 4.28, 0 }, { 3.5, 0 }, { 3.24, 0.05 }, { 3.06, 0.2 }, { 2.94, 0.46 } } do t[#t + 1] = p end
			for _, p in G.arc(0, 0, 2.86, a0, a1, 14) do t[#t + 1] = p end
			local tip = G.extrude({ { 0.34, 0 }, { -0.2, 0.27 }, { -0.2, -0.27 } }, 0.1)
			return G.join(line(t, 0.15, 0.1), G.move(tip, rz(a1) * CF(2.88, 0.22, 0) * rz(90)))
		end
		local hand = lens:limb("Arrow", CF(0, 0, 6.87), "turn z 22 6 hold")
		hand:mesh("nikonaut.arrow", function() return arrow(16, 82) end, WHITE, "Smooth")
		lens:shCF("dome", CF(0, 0, 5.72) * rx(90), 3.2, 0.6, 3.2, c(24, 25, 36), "Gloss", { reflect = 0.02 })
		lens:shCF("dome", CF(0.04, -0.06, 5.97) * rx(90), 1.9, 0.2, 1.9, c(36, 36, 66), "Gloss")
		lens:shCF("dome", CF(0.1, 0.02, 6.06) * rx(90), 1.05, 0.14, 1.05, c(46, 62, 104), "Gloss")
		lens:shCF("egg", CF(0.62, -0.72, 5.98) * rz(40), 0.42, 0.16, 0.12, c(98, 78, 150), "Smooth")
		local glint = lens:limb("Glint", CF(0, 0, 6.08), "turn z -65 6 hold; glow 1.4 6 pulse")
		glint:shCF("egg", CF(-0.6, 0.58, 0) * rz(45), 0.6, 0.3, 0.2, c(148, 156, 176), "Smooth")

		-- everything white: the second arrow, numbers, marks on the dials and at the grip
		s:mesh("nikonaut.print", function()
			local at, list, o = CF(2, 5.05, 0), {}, {}
			o[1] = G.move(arrow(16, 66), CF(0, 0, 6.87) * rz(180))
			arcwords({ { "2", 226, 90 }, { "4", 239, 90 }, { "5", 251, 90 }, { "8", 264, 90 }, { "11", 281, 90 }, { "16", 301, 90 } }, 0.52, 3.6, 6.87, o)
			for i = 0, 35 do if i % 9 < 7 then o[#o + 1] = G.move(G.cube(0.07, i % 3 == 0 and 0.2 or 0.13, 0.05), rz(i * 10) * CF(0, 1.94, 6.17)) end end
			for _, m in o do table.insert(list, G.move(m, at)) end
			for _, q in { { -6.27, 14, 1.67, 0.46, { "A", "1", "60", "30", "15", "8", "M", "B" } }, { 8.25, 14.07, 1.92, 0.38, { "25", "-", "50", "-", "100", "-", "200", "-", "400", "-" } } } do
				local flat, n = {}, #q[5]
				for i, w in q[5] do flat[i] = { w, 90 + 360 * (i - 0.5) / n } end
				local m = {}
				arcwords(flat, q[4], q[3], 0.03, m)
				for _, l in m do table.insert(list, G.move(l, CF(q[1], q[2], -2.9) * rx(-90))) end
			end
			table.insert(list, G.move(G.cube(1.7, 0.08, 0.34), CF(-2.9, 13.32, -2.2)))
			table.insert(list, G.move(G.extrude({ { -0.3, 0.16 }, { 0.08, 0.16 }, { 0.3, 0 }, { 0.08, -0.16 }, { -0.3, -0.16 } }, 0.08), CF(-9.6, 10.25, 3.33))); table.insert(list, G.move(word("L", 0.42, { d = 0.08 }), CF(-8.85, 10.25, 3.33)))
			table.insert(list, G.move(G.extrude(G.circle(0.2, 14), 0.1), CF(-9.6, 0.62, 2.92)))
			for x = -1, 1, 2 do for y = -1, 1, 2 do table.insert(list, G.move(G.join(G.move(G.cube(0.4, 0.09, 0.06), CF(-x * 0.16, 0, 0)), G.move(G.cube(0.09, 0.34, 0.06), CF(0, -y * 0.13, 0))), CF(TX + x * 0.9, 13.95 + y * 0.6, -6.9))) end end
			return join(list)
		end, WHITE, "Smooth")

		-- name plate
		local label = s:check("label", "NIKONAUT", "NIKONUAT")
		s:mesh(label == "NIKONAUT" and "nikonaut.name" or "nikonaut.name.fake", function() return word(label, 0.8, { w = 0.96, t = 0.24, gap = 0.2, d = 0.12 }) end, c(184, 183, 180), "Smooth", { at = CF(TX, 11.17, 2.4) })

		-- finder window with the picture in it
		local view = s:turn(CF(TX, 11.6, 2.12) * rx(-12.53) * CF(0, 2.2, 0))
		view:box(0, -1.35, -0.02, 4, 2.7, 0.16, c(33, 33, 44), "Smooth")
		view:mesh("nikonaut.view", function() return slab(2.1, 1.5, 0.1, 0.16, 0.03) end, c(170, 166, 152), "Smooth", { at = CF(-0.16, 0.36, 0.1) })
		view:mesh("nikonaut.viewshade", function() return G.extrude({ { -1.7, -1.05 }, { 1.7, -1.05 }, { 1.15, -0.5 }, { -1.35, -0.5 } }, 0.08) end, c(50, 54, 88), "Smooth", { at = CF(0, 0, 0.1) })
		s:box(TX, 12.7, -6.72, 3.2, 2.4, 0.3, c(34, 36, 48), "Gloss")

		-- silver: flash shoe with four screws, handle of the right dial, latch, knobs
		s:mesh("nikonaut.silver", function()
			local list = { G.move(housing(4.8, 0.7, 1.1, 0.12, 0.1, 2), CF(TX, 16.42, 0.42)) }
			for _, q in { -1, 1 } do table.insert(list, G.move(housing(1.45, 0.5, 4.7, 0.1, 0.1, 2), CF(TX + q * 1.675, 16.76, -1.4))) end
			table.insert(list, G.move(pillar(G.roundRect(2.5, 0.85, 0.3, 4), 0, 0, 0, 0.3), CF(8.05, 14.9, -2.9) * ry(-24)))
			for _, y in { 4, 5.8, 7.6 } do table.insert(list, G.move(G.extrude(G.circle(0.3, 12), 0.1, { bevel = 0.03 }), CF(-11.98, y, -4.4) * ry(90))) end
			table.insert(list, G.move(G.extrude(G.circle(1.75, 28), 0.3, { bevel = 0.08 }), CF(12.1, 5, -3.2) * ry(90))); table.insert(list, G.move(slab(1.1, 3.1, 0.3, 0.3, 0.08), CF(12.36, 5, -3.2) * ry(90)))
			for _, q in { { -12.2, 9.7 }, { 12.2, 10.6 } } do table.insert(list, G.move(G.lathe({ { 0.3, -0.5 }, { 0.3, 0.1 }, { 0.5, 0.2 }, { 0.5, 0.38 }, { 0.34, 0.5 } }, { n = 16 }), CF(q[1], q[2], -1.6) * rz(q[1] < 0 and 90 or -90))) end
			return join(list)
		end, PLATE, "Chrome", { reflect = 0.06 })
		s:box(TX, 16, -1.7, 4.4, 0.55, 3.8, HOLE, "Smooth")
		local places = { CF(TX - 1.68, 17.01, 0.25) * rx(-90), CF(TX - 1.68, 17.01, -2.95) * rx(-90), CF(TX + 1.68, 17.01, -2.95) * rx(-90), CF(TX + 1.68, 17.01, 0.25) * rx(-90) }
		if s:check("count", 4, 3) == 3 then table.remove(places) end
		s:mesh(#places == 4 and "nikonaut.screws" or "nikonaut.screws.fake", function() return heads(places, 0.44) end, c(60, 58, 58), "Smooth")
		s:mesh(#places == 4 and "nikonaut.slots" or "nikonaut.slots.fake", function() return slots(places, 0.44, true) end, c(176, 173, 167), "Smooth")
		local function knob() return G.move(G.join(ribbed({ { 1.1, 0, 0 }, { 1.3, 0.08, 1 }, { 1.36, 0.2, 1 }, { 1.36, 2.3, 1 }, { 1.28, 2.48, 1 }, { 1.08, 2.55, 0 } }, 18, 0.17), G.move(G.extrude(G.circle(0.5, 18), 1), CF(0, 0, -0.4)), G.move(G.extrude(G.circle(0.8, 24), 0.1, { bevel = 0.03 }), CF(0, 0, 2.56))), ry(90)) end
		lens:mesh("nikonaut.knob", knob, COAL, "Gloss", { at = CF(-5.2, 0, 4.2) * ry(180), crease = 25, reflect = 0.02 })
		local dial = lens:limb("Knob", CF(5.2, 0, 4.2), "turn x 40 6 hold")
		dial:mesh("nikonaut.knob", knob, c(158, 154, 146), "Chrome", { crease = 25, reflect = 0.06 })

		-- small things: grey plate at the grip, orange button, glass of the counter, strap rings
		s:mesh("nikonaut.greyplate", function() return slab(2.6, 1.3, 0.2, 0.08, 0.05) end, c(92, 90, 90), "Smooth", { at = CF(-6.95, 9.95, 3.32) })
		s:box(11.9, 7.9, -1.9, 0.6, 0.8, 0.9, ORANGE, "Smooth")
		s:sh("dome", -9.7, 12.1, -3.6, 1.3, 0.22, 1.3, c(40, 44, 62), "Gloss")
		for i, q in { { -12.32, 9.7 }, { 12.32, 10.6 } } do
			local ring = s:limb("Ring" .. i, CF(q[1], q[2], -1.6) * rz(q[1] < 0 and -12 or 12), "turn x 8 6 sine " .. (i - 1) * 0.3)
			ring:mesh("nikonaut.ring", function() local t = {}; for _, p in soften({ { 0, 0.42 }, { 1.05, -1.45 }, { -1.05, -1.45 } }, { 0.5, 0.7, 0.7 }, 5) do t[#t + 1] = V(0, p[2], p[1]) end; return G.tube(t, 0.12, { n = 8, closed = true }) end, RIM, "Chrome")
		end
		-- back: rubber field on the latch, our sign: a fish with a diving mask
		s:mesh("nikonaut.rubber", function() return G.join(G.extrude(soften({ { -4.6, 8.3 }, { -5.65, 2 }, { -8.6, 2 }, { -8.6, 8.3 } }, 0.3, 3), 0.3, { bevel = 0.05 }), speck(-4.4, 7.7, 0.1), speck(-7, 1.7, 0.1)) end, BLACK, "Stud", { at = CF(0, 0, -7.6), bump = 0.5 })
		local sign = s:turn(CF(3.7, 6.5, -7.78) * ry(180))
		sign:mesh("nikonaut.fish", function()
			local t = {}
			for i = 0, 18 do local k = i / 18; t[#t + 1] = { 2.5 - 4.6 * k, 1.35 * sin(pi * k ^ 0.72) ^ 0.75 + 0.12 * k } end
			for i = 17, 1, -1 do local k = i / 18; t[#t + 1] = { 2.5 - 4.6 * k, -1.2 * sin(pi * k ^ 0.72) ^ 0.75 } end
			return G.join(G.extrude(t, 0.24, { bevel = 0.05 }), G.extrude({ { -1.4, 0.05 }, { -3.4, 1.35 }, { -2.8, 0 }, { -3.4, -1.3 } }, 0.24), G.extrude({ { 0.7, 1.1 }, { -0.9, 2 }, { -1.1, 0.8 } }, 0.24), G.extrude({ { -0.1, -1 }, { -1.1, -1.65 }, { -1, -0.7 } }, 0.24))
		end, COAL, "Smooth")
		sign:mesh("nikonaut.mask", function() -- mask with a strap, snorkel, mouth
			return G.join(G.move(G.frame(G.roundRect(1.6, 1.2, 0.4, 4), G.roundRect(1.14, 0.74, 0.22, 4), 0.2), CF(1.12, 0.32, 0.14)), G.move(G.extrude(G.circle(0.21, 14), 0.16), CF(1.3, 0.3, 0.14)), G.move(G.cube(1.5, 0.22, 0.14), CF(-0.42, 0.36, 0.12)), G.move(line({ { -0.1, 0.4 }, { -0.1, 1.95 }, { 0.12, 2.25 }, { 0.5, 2.3 } }, 0.26, 0.2), CF(0, 0, 0.14)), G.move(line({ { 2.05, -0.42 }, { 1.7, -0.56 }, { 1.35, -0.5 } }, 0.13, 0.12), CF(0, 0, 0.12)))
		end, WHITE, "Smooth")

	end)
end
