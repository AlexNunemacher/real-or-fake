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
		glint:shCF("egg", CF(-0.32, 0.34, 6.2) * rz(40), 0.5, 0.32, 0.2, c(130, 136, 148), "Smooth")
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
		flash:mesh("snappo.lid", function() return G.join(G.extrude(G.roundRect(8.2, 5.8, 0.3, 3), 0.5, { up = true, bevel = 0.14 })) end, INK, "Smooth", { at = CF(0, 0.02, 0) })
		flash:mesh("snappo.lidtop", function() return G.join(G.move(G.cube(7.2, 0.14, 0.34), CF(0, 0.54, 2.1)), G.move(G.cube(7.2, 0.14, 0.34), CF(0, 0.54, -2.1))) end, c(74, 76, 88), "Smooth")
		flash:mesh("snappo.bolt", function() return G.extrude({ { -1.7, -0.1 }, { 0.25, 0.62 }, { 0.1, 0.12 }, { 1.7, 0.1 }, { -0.25, -0.62 }, { -0.1, -0.12 } }, 0.14, { up = true }) end, PLATE, "Chrome", { at = CF(0, 0.48, 0) })
		flash:mesh("snappo.walls", function()
			local list = { G.move(G.cube(7.6, 7.3, 0.4), CF(0, -3.65, -2.3)), G.move(G.cube(7.2, 0.5, 4.4), CF(0, -0.25, 0)), G.move(G.cube(7.2, 1.5, 4.3), CF(0, -6.55, -0.1)) }
			for _, x in { -3.62, 3.62 } do table.insert(list, G.move(G.cube(0.36, 7.3, 4.8), CF(x, -3.65, 0))) end
			return join(list)
		end, INK, "Smooth")
		local function mirror(from, to) -- strips of a bent mirror
			local list = {}
			for _, i in from do
				local t = {}
				for k, a in { i, i + 1 } do local q = rad(-62 + 124 * (a - 1) / to); t[k] = V(sin(q) * 3.92, 0, 1.75 - cos(q) * 3.8) end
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
		local bulb = flash:limb("Bulb", nil, "glow 1.9 10 pulse 0.8")
		bulb:shCF("egg", CF(0, -4, 0.4), 1.3, 2.4, 1.3, c(128, 104, 66), "Neon")
		-- left side: slot with the film lever, thumb lever at the back. Right side: eye, wire and cord of the strap
		s:mesh("snappo.slot", function() return G.move(G.frame(G.roundRect(1.5, 2.9, 0.2, 3), G.roundRect(0.9, 2.3, 0.1, 3), 0.24, { bevel = 0.05 }), ry(-90)) end, CHROME, "Chrome", { at = CF(-10.92, 6.4, 0.5) })
		s:box(-10.8, 5.2, 0.5, 0.2, 2.4, 1, DEEP, "Smooth")
		s:box(-11.05, 5.5, 0.5, 0.5, 0.8, 0.7, CREAM, "Smooth")
		s:mesh("snappo.thumb", function() return G.extrude(soften({ { -3.8, -3.9 }, { -3.8, -5.1 }, { 0.6, -5.1 }, { 0.6, -3.9 } }, 0.55, 4), 0.34, { up = true, bevel = 0.08 }) end, PLATE, "Chrome", { at = CF(-7.95, 9.8, 0) })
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
end
