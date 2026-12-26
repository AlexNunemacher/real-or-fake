--[[ REAL OR FAKE - the cameras. Built from photos, see References/Item Photos (only on the owner's PC) and Item List.md.
	All of them stand on their own base at y = 0. Snappo, Nikonaut and Rolliflip look at the viewer (+Z), Hasselblast lies along X with the lens at -X.
	The kit lays the studs on by itself. Plain are only glass (Glossy), words, dials and small signs (Flat).
	Words are real raised letters (word), not painted text: they never vanish, not even on the shelf. Their shapes have "word" in the name, so the studs behind them are left out. ]]
return function(Items: any)
	local V, CF, rx, ry, rz, c, C, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.C, Items.G
	local max, min, abs, sqrt, sin, cos, rad, pi = math.max, math.min, math.abs, math.sqrt, math.sin, math.cos, math.rad, math.pi
	local STEEL_D = c(110, 106, 100)
	local LEATHER, DEEP, INK = c(57, 54, 54), c(20, 19, 20), c(36, 34, 33) -- neutral: the sky already adds a little blue

	------------------------------------------------------------------------------------------------ camera tools
	local function lerp(a, b, k) return a + (b - a) * k end
	local function join(list) return G.join(table.unpack(list)) end
	local function ringZ(profile, n) return G.move(G.lathe(profile, { n = n or 56, closed = true }), rx(90)) end -- a ring that faces the viewer: profile = { { radius, z }, ... }
	local function plateZ(profile, n) return G.move(G.lathe(profile, { n = n or 56 }), rx(90)) end -- the same without a hole
	-- the flat end of a body becomes a piece of its own (3 thousandths further out), so whole studs fit on it. z = where the end is
	local function flatend(m, z)
		local k = z < 0 and -1 or 1
		local face, rest = G.split(m, function(p) return (p.Z - z) * k end)
		return G.join(rest, G.move(face, CF(0, 0, 0.003 * k)))
	end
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
	local function quad(a, b, c, d) return { v = { V(a[1], a[2], 0), V(b[1], b[2], 0), V(c[1], c[2], 0), V(d[1], d[2], 0) }, f = { { 1, 2, 3 }, { 1, 3, 4 } } } end -- flat print: four corners, only seen from the front. Put it at a z above 0
	-- a flat line with thickness, for curved letters and marks: w = width, d = depth, z = 0 is its middle plane. d = 0: flat print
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
		if d == 0 then local list = {}; for i = 1, closed and n or n - 1 do local j = i % n + 1; list[i] = quad(B[i], B[j], A[j], A[i]) end; return join(list) end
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
	-- h = height. o: w = width of a letter, t = width of a line, gap = space between letters (all as a share of h), d = depth (0 = flat print, a tenth of the triangles), fit = squeeze to this total width. Middle = 0, 0
	local function word(str, h, o)
		o = o or {}
		local w0, t, gap, d, list, x = (o.w or 0.7) * h, (o.t or 0.2) * h, (o.gap or 0.2) * h, o.d or 0.14, {}, 0
		local q = t * 1.18
		for ch in string.gmatch(str, ".") do
			if ch == " " then x += w0 * 0.55 else
				local W = max(t, w0 * (WIDE[ch] or 1))
				local function add(m) table.insert(list, G.move(m, CF(x, 0, 0))) end
				local function four(...) add(d == 0 and quad(...) or G.extrude({ ... }, d)) end
				GLYPH[ch](W, h, t, q, function(x0, y0, x1, y1) four({ x0, y0 }, { x1, y0 }, { x1, y1 }, { x0, y1 }) end,
					function(xb, xt, y0, y1) four({ xb, y0 }, { xb + q, y0 }, { xt + q, y1 }, { xt, y1 }) end,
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
	local function heads(places, r) local list = {}; for _, cf in places do table.insert(list, G.move(G.extrude(G.circle(r, 12), 0.14, { bevel = 0.04 }), cf * CF(0, 0, 0.04))) end; return join(list) end
	local function slots(places, r, cross) local list = {}; for i, cf in places do for _, a in cross and { 20, 110 } or { 20 + i * 47 } do table.insert(list, G.move(G.cube(r * 1.5, r * 0.34, 0.04), cf * CF(0, 0, 0.115) * rz(a))) end end; return join(list) end

	------------------------------------------------------------------------------------------------
	-- SNAPPO: the family camera of the sixties. Wide flat box, light front with a chrome frame, the flash tower rises out of the top
	Items.add("snappo", { name = "Snappo", family = "Cameras", level = "Common", yaw = 24 }, function(s)
		local PANEL, CREAM, RED = c(230, 226, 216), c(206, 196, 176), s:check("color", c(190, 14, 34), c(240, 124, 14))
		local CHROME, PLATE, RIM, WALL = c(132, 130, 125), c(168, 164, 156), c(154, 150, 143), c(46, 43, 42)
		-- our sign: an eye. w = width
		local function eye(w, d)
			local top, pts = {}, {}
			for i = 0, 12 do local x = -1 + i / 6; top[i + 1] = { x * w / 2, (1 - x * x) * w * 0.27 } end
			for i = 1, #top do pts[i] = top[i] end
			for i = #top - 1, 2, -1 do table.insert(pts, { top[i][1], -top[i][2] }) end
			return G.join(line(pts, w * 0.1, d, true), G.extrude(G.circle(w * 0.135, 20), d))
		end
		-- body: black leather, the upper part is a hair wider
		s:mesh("snappo.body", function() return G.move(G.extrude(G.roundRect(21.7, 10, 0.3, 3), 9, { bevel = 0.12 }), CF(0, 5, 0.5)) end, LEATHER, "Stud")
		s:mesh("snappo.cap", function() -- one piece from the back to the front, so one field of studs runs over the whole top. In the front edge a notch for the flash button
			local edge = soften({ { -11, 10.1 }, { 11, 10.1 }, { 11, 13 }, { -3.1, 13 }, { -3.1, 11.9 }, { -7.45, 11.9 }, { -7.45, 13 }, { -11, 13 } }, { 0.3, 0.3, 0.3, 0, 0, 0, 0, 0.3 }, 3)
			local rows = {}
			for i, z in { -4, 3.7, 3.7, 4.95, 5, 5 } do -- closed up to 3.7, then with the notch. The last row only closes the front
				rows[i] = {}
				for k, p in edge do
					local x, y = p[1], p[2]
					if i < 3 and x > -8 and x < 0 then y = 13 end
					if i > 4 then x, y = x * 0.996, min(y, i == 6 and 11.6 or 12.95) end
					rows[i][k] = V(x, y, z)
				end
			end
			return G.loft(rows)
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
			local a, b, c2 = soften(r(10.24, 0.68, 9.12), 0.3, 3), soften(r(10.12, 0.86, 8.76), 0.2, 3), soften(r(9.8, 1.19, 8.31), 0.12, 3)
			local rows = {}
			for _, q in { { a, 5 }, { a, 5.34 }, { b, 5.52 }, { c2, 5.36 }, { c2, 5 } } do local t = {}; for k, p in q[1] do t[k] = V(p[1], p[2], q[2]) end; table.insert(rows, t) end
			return G.loft(rows, { closed = true })
		end, CHROME, "Chrome", { crease = 20 })
		s:box(0, 1.25, 5.05, 20, 7, 0.4, PANEL, "Paint")
		local BX, BY, LX, LY = -6.36, 5.63, 6.36, 3.88 -- badge and lever cover whole studs of the panel
		-- left window with even small squares, crooked in the fake
		s:mesh("snappo.silver", function() -- all bright plates and frames: window, name plate, flash button, badge, lever, ring around the lens, window at the back
			return G.join(G.move(G.frame(G.roundRect(8.1, 2.34, 0.12, 2), G.roundRect(7.5, 1.74, 0.05, 2), 0.36, { bevel = 0.06 }), CF(-5.98, 10.7, 5.2)),
				G.move(slab(8.2, 2.42, 0.36, 0.12), CF(5.9, 10.68, 5.2)),
				G.move(G.extrude({ { 3.6, 11.8 }, { 3.6, 12.72 }, { 5.16, 12.72 }, { 5.32, 12.56 }, { 5.32, 11.8 } }, 3.4, { bevel = 0.05 }), CF(-5.27, 0, 0) * ry(-90)),
				G.move(slab(3.7, 1.74, 0.24, 0.1, 0.05), CF(BX, BY, 5.32)),
				G.move(G.frame(G.roundRect(3.1, 1.7, 0.12, 2), G.roundRect(2.4, 1.02, 0.05, 2), 0.3, { bevel = 0.05 }), CF(LX, LY, 5.34)),
				G.move(ringZ({ { 2.7, 5.2 }, { 3.3, 5.2 }, { 3.3, 5.34 }, { 3.22, 5.42 }, { 2.7, 5.42 } }), CF(0, 4.75, 0)),
				G.move(G.frame(G.roundRect(7.4, 2.7, 0.2, 3), G.roundRect(6.4, 1.7, 0.1, 3), 0.4, { bevel = 0.08 }), CF(0, 4.9, -5.66)),
				G.move(G.lathe({ { 0.42, 0.06 }, { 0.42, -0.02 }, { 0.5, -0.05 }, { 0.82, -0.05 }, { 0.88, -0.02 }, { 0.88, 0.06 } }, { n = 20, closed = true }), CF(0, 0, 0.5))) -- thread for a tripod, below
		end, PLATE, "Chrome")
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
		end, c(54, 50, 44), "Smooth", { at = CF(-5.98, 10.7, 5.16) })
		-- viewfinder: clear block with a round lens in it
		s:mesh("snappo.finder", function() return slab(3, 2.95, 0.4, 0.2) end, c(118, 117, 116), "Glossy", { at = CF(0.03, 10.72, 5.2) })
		s:mesh("snappo.finderlens", function() local t = { { -1.24, -1.02 }, { 1.24, -1.02 } }; for _, p in G.arc(0, 0, 1.24, 0, 180, 18) do table.insert(t, p) end; return G.extrude(t, 0.3, { bevel = 0.1 }) end, c(92, 92, 98), "Glossy", { at = CF(0.03, 10.76, 5.36) })
		s:shCF("dome", CF(0.03, 10.76, 5.48) * rx(90), 1.8, 0.34, 1.8, c(46, 54, 74), "Glossy")
		s:shCF("egg", CF(-0.28, 11.08, 5.74) * rz(35), 0.6, 0.34, 0.16, c(206, 216, 230), "Flat")
		s:shCF("egg", CF(0.34, 10.42, 5.73), 0.24, 0.2, 0.14, c(206, 216, 230), "Flat")
		-- name plate
		s:box(4.94, 10.38, 5.24, 5.86, 1.24, 0.36, DEEP, "Smooth")
		s:box(4.94, 9.66, 5.24, 5.86, 0.6, 0.36, DEEP, "Smooth")
		local label = s:check("label", "SNAPPO", "SNAPO")
		s:mesh(label == "SNAPPO" and "snappo.words" or "snappo.words.fake", function() -- name and second line
			return G.join(G.move(word(label, 0.88, { w = 0.86, t = 0.23, gap = 0.17, d = 0.12 }), CF(4.94, 11, 5.46)), G.move(word("CAMERA", 0.34, { w = 1, t = 0.22, gap = 1.05, d = 0.08 }), CF(4.94, 9.96, 5.44)))
		end, c(226, 226, 224), "Flat")
		s:mesh("snappo.number", function() return word("63", 1.66, { w = 0.44, t = 0.12, gap = 0.12, d = 0.08 }) end, c(190, 14, 34), "Smooth", { at = CF(8.94, 10.68, 5.4) })
		-- flash button in the step of the frame
		for i = 0, 2 do s:box(-5.27, 12.66, 4.05 + i * 0.4, 3, 0.1, 0.13, STEEL_D, "Smooth") end
		-- lens: silver ribs on a black barrel, chrome rim, five steps down to the glass
		local lens = s:turn(CF(0, 4.75, 0))
		lens:mesh("snappo.barrel", function() return G.join(ringZ({ { 2.5, 5.2 }, { 2.8, 5.2 }, { 2.8, 6.6 }, { 3, 6.64 }, { 3, 6.84 }, { 2.5, 6.88 } }), ringZ({ { 2.7, 5.3 }, { 3.12, 5.3 }, { 3.12, 5.48 }, { 2.7, 5.48 } })) end, DEEP, "Smooth")
		lens:mesh("snappo.ribs", function() return G.join(G.spin(nil, 34, "z", function() return G.move(G.cube(0.34, 0.4, 1.5), CF(0, 2.87, 6.18)) end), ringZ({ { 2.5, 6.5 }, { 2.78, 6.5 }, { 2.82, 6.94 }, { 2.76, 7.12 }, { 2.65, 7.2 }, { 2.54, 7.16 }, { 2.48, 7.02 } }, 64)) end, RIM, "Chrome")
		local steps = s:check("count", 5, 4)
		local function step(i) local k = i / (steps - 1); return lerp(2.17, 1.1, k), lerp(6.74, 6, k) end -- radius and height of ring i. A dark band stays free between the first one and the rim
		lens:mesh("snappo.cone", function() return ringZ({ { 2.67, 5.3 }, { 2.67, 6.96 }, { 2.52, 6.96 }, { 0.94, 5.9 }, { 0.8, 5.8 }, { 0.8, 5.3 } }, 48) end, c(34, 33, 34), "Flat", { crease = 20 }) -- the rings lie on this slope. No ledges for them: such narrow faces get lost when the shapes melt
		for i = 0, steps - 1 do -- the rings to count, darker towards the glass
			local r, z = step(i)
			local v, big = 168 - 62 * i / (steps - 1), r > 1.6 -- two shapes in many sizes, so that the inner rings do not get too thin
			local w = big and 0.026 or 0.043
			-- drawn four times as big: small shapes lose their round form on the shelf copy
			lens:mesh(big and "snappo.step.big" or "snappo.step.small", function() return ringZ({ { 4 - 4 * w, -0.1 }, { 4 + 4 * w, -0.1 }, { 4 + 4 * w, 0.2 }, { 4 - 4 * w, 0.2 } }, 48) end, c(v, v - 2, v - 4), "Smooth", { at = CF(0, 0, z), size = V(r / 4, r / 4, 1) })
		end
		for _, q in { { 0, 0, 5.72, 1.94, 0.6, c(44, 50, 66) }, { 0.05, -0.06, 5.93, 1.25, 0.26, c(56, 62, 80) }, { 0.1, -0.1, 6.04, 0.6, 0.12, c(76, 82, 100) } } do lens:shCF("dome", CF(q[1], q[2], q[3]) * rx(90), q[4], q[5], q[4], q[6], "Glossy") end -- glass, lighter deep inside
		local glint = lens:limb("Glint", nil, "glow 1.9 10 pulse 0.9")
		glint:shCF("egg", CF(-0.32, 0.34, 6.2) * rz(40), 0.5, 0.32, 0.2, c(118, 122, 130), "Flat")
		-- red badge with the eye
		s:mesh("snappo.badgered", function() return slab(3.24, 1.28, 0.2, 0.05, 0.04) end, RED, "Glossy", { at = CF(BX, BY, 5.4) })
		s:mesh("snappo.eye", function() return G.join(eye(1.72, 0.1), G.move(G.cube(0.42, 0.12, 0.1), CF(-1.22, 0, 0)), G.move(G.cube(0.42, 0.12, 0.1), CF(1.22, 0, 0))) end, c(226, 226, 224), "Flat", { at = CF(BX, BY, 5.53) })
		-- shutter lever: goes down when the flash is up
		s:box(LX, LY - 0.55, 5.2, 2.5, 1.1, 0.2, DEEP, "Smooth")
		local lever = s:limb("Lever", CF(LX, LY + 0.07, 5.42), "slide y -0.16 10 pulse 0.8")
		lever:cylX(0, 0, 0, 0.62, 1.5, RIM, "Chrome")
		for _, x in { -0.93, 0.93 } do lever:box(x, -0.4, 0, 0.38, 0.8, 0.5, CREAM, "Smooth") end
		-- flash tower: a mirror between black walls, the bulb gives one soft light
		local flash = s:limb("Flash", CF(6.1, 13, 0.5), "slide y 7.2 10 hold")
		flash:mesh("snappo.lid", function() return G.join(G.extrude(G.roundRect(8.36, 6.36, 0.3, 3), 0.5, { up = true, bevel = 0.14 })) end, INK, "Smooth", { at = CF(0, 0.02, 0) })
		for _, z in { -1.02, 1.02 } do flash:part(CF(0, 0.54, z), 7.4, 0.14, 0.26, c(92, 87, 82), "Smooth") end -- between the rows of studs
		flash:mesh("snappo.boltsign", function() return G.extrude({ { -1.7, -0.1 }, { 0.25, 0.62 }, { 0.1, 0.12 }, { 1.7, 0.1 }, { -0.25, -0.62 }, { -0.1, -0.12 } }, 0.14, { up = true }) end, PLATE, "Chrome", { at = CF(0, 0.48, 0) })
		flash:mesh("snappo.walls", function() -- a box that is open in front. Its top reaches into the lid, or the sky shines through between them
			local out, hole = { { -4, -8 }, { 4, -8 }, { 4, 0.12 }, { -4, 0.12 } }, { { -3.5, -5.9 }, { 3.5, -5.9 }, { 3.5, -0.5 }, { -3.5, -0.5 } }
			return G.join(G.move(G.frame(out, hole, 5.46), CF(0, 0, 0.33)), G.move(G.extrude(out, 0.6), CF(0, 0, -2.7)))
		end, WALL, "Stud")
		for i, k in { 3, 3, 5, 5, 4, 2, 3, 1, 1, 3, 2, 3 } do -- bent mirror in twelve strips, it shows a room: black, brown, gold, light
			local q = 124 * (i - 0.5) / 12 - 62
			flash:part(CF(sin(rad(q)) * 4.05, -3.18, 1.75 - cos(rad(q)) * 4.1) * ry(-q) * CF(0, 0, -0.1), 0.735, 5.47, 0.2, ({ c(198, 194, 186), c(118, 111, 102), c(42, 38, 36), c(196, 134, 34), c(106, 66, 46) })[k], "Glossy")
		end
		flash:cylCF(CF(0, -5.5, 0.4) * rz(90), 0.9, 0.9, RIM, "Chrome")
		local bulb = flash:limb("Bulb", nil, "glow 1.75 10 pulse 0.8")
		bulb:mesh("snappo.bulb", function() return G.lathe({ { 0.32, 0 }, { 0.36, 0.3 }, { 0.6, 0.9 }, { 0.66, 1.35 }, { 0.56, 1.8 }, { 0.32, 2.12 }, { 0, 2.24 } }, { n = 20 }) end, c(100, 100, 104), "Neon", { at = CF(0, -5.1, 0.4) })
		-- left side: slot with the film lever, thumb lever at the back. Right side: eye, wire and cord of the strap
		s:mesh("snappo.fittings", function()
			return G.join(G.move(G.frame(G.roundRect(1.5, 2.9, 0.2, 3), G.roundRect(0.9, 2.3, 0.1, 3), 0.24, { bevel = 0.05 }), CF(-10.92, 6.4, 0.5) * ry(-90)),
				G.move(G.extrude(soften({ { -3.75, -3.5 }, { -3.75, -5 }, { 0.6, -5 }, { 0.6, -3.5 } }, 0.7, 4), 0.42, { up = true, bevel = 0.12 }), CF(-7.95, 9.75, 0)),
				G.move(G.frame(G.roundRect(1.5, 2.2, 0.3, 3), G.roundRect(0.5, 1.4, 0.2, 3), 0.4, { bevel = 0.08 }), CF(11.05, 7, 2.6) * ry(90)))
		end, CHROME, "Chrome")
		s:box(-10.8, 5.2, 0.5, 0.2, 2.4, 1, DEEP, "Smooth")
		s:box(-11.05, 5.5, 0.5, 0.5, 0.8, 0.7, CREAM, "Smooth")
		s:cylX(11.4, 7.05, 2.6, 0.5, 1, CHROME, "Chrome")
		local strap = s:limb("Strap", CF(12, 7.05, 2.6) * ry(-35), "turn x 5 6")
		strap:mesh("snappo.wire", function() return G.join(G.move(slab(1.36, 1.8, 0.78, 0.2, 0.12), CF(0, -4.2, 0)), G.tube({ V(-0.3, 0.12, 0), V(0, 0.26, 0), V(0.34, 0.1, 0), V(0.5, -0.4, 0), V(0.52, -1.2, 0), V(0.34, -1.95, 0), V(0, -2.15, 0), V(-0.34, -1.95, 0), V(-0.52, -1.2, 0), V(-0.46, -0.4, 0) }, 0.13, { n = 8, closed = true })) end, RIM, "Chrome")
		strap:mesh("snappo.cord", function()
			local function braid(x, y0, y1) local t, r = {}, {}; for i = 0, 10 do t[i + 1] = V(x + 0.03 * sin(i * 1.3), lerp(y0, y1, i / 10), 0.03 * sin(i)); r[i + 1] = 0.27 + 0.05 * (i % 2) end; return G.tube(t, r, { n = 8 }) end
			local loop, r = {}, {}
			for i = 0, 10 do local a = rad(180 + 18 * i); loop[i + 1] = V(cos(a) * 0.3, -5.95 + sin(a) * 0.62, 0); r[i + 1] = 0.27 + 0.05 * (i % 2) end
			return G.join(braid(-0.3, -1.9, -3.4), braid(0.3, -1.9, -3.4), braid(-0.3, -5, -5.95), braid(0.3, -5, -5.95), G.tube(loop, r, { n = 8 }))
		end, WALL, "Smooth", { crease = 60 })
		-- back: silver shell with slanted edges, small window above, leather door with the long window
		local function shell(y0, y1, cut, door) -- seen from behind. door = { x, y0, y1 }: hole behind the door, so only a narrow plain frame is left around it
			local rows = {}
			for _, q in { { 0, -3.9 }, { 0, -4.5 }, { 1, -5.5 } } do
				local t = {}
				for k, p in soften({ { -11.04 + q[1] * 1.5, y0 + q[1] * cut[1] }, { 11.04 - q[1] * 1.5, y0 + q[1] * cut[1] }, { 11.04 - q[1] * 1.5, y1 - q[1] * cut[2] }, { -11.04 + q[1] * 1.5, y1 - q[1] * cut[2] } }, 0.3, 3) do t[k] = V(p[1], p[2], q[2]) end
				table.insert(rows, t)
			end
			if door then for _, z in { -5.5, -5.3 } do local t = {}; for k, p in soften({ { -door[1], door[2] }, { door[1], door[2] }, { door[1], door[3] }, { -door[1], door[3] } }, 0.05, 3) do t[k] = V(p[1], p[2], z) end; table.insert(rows, t) end end
			return flatend(G.loft(rows), -5.5)
		end
		s:mesh("snappo.back", function() return G.join(shell(10.12, 13.06, { 0.15, 0.6 }), shell(0.02, 9.8, { 0.4, 0.15 }, { 8.95, 1.08, 8.98 })) end, PLATE, "Chrome", { crease = 20 })
		s:box(0, 1.03, -5.4, 18, 8, 0.36, LEATHER, "Stud")
		s:box(0, 10.7, -5.5, 2, 1.1, 0.24, c(26, 28, 38), "Glossy")
		s:shCF("egg", CF(0.46, 11.46, -5.6) * rz(-18), 0.5, 0.2, 0.1, c(186, 194, 214), "Flat")
		s:box(0, 4, -5.56, 6.5, 1.8, 0.2, c(236, 164, 22), "Flat")
		s:mesh("snappo.finderframe", function()
			return G.join(G.move(G.frame(G.roundRect(3.4, 2.3, 0.15, 2), G.roundRect(1.8, 0.9, 0.05, 2), 0.7, { bevel = 0.1 }), CF(0, 11.3, -5.45)), G.move(G.lathe({ { 0.45, -0.02 }, { 0.45, 0.06 } }, { n = 14 }), CF(0, 0, 0.5)))
		end, INK, "Flat")
		s:mesh("snappo.filmword", function()
			return G.join(G.move(eye(1.9, 0.08), CF(-1.9, 0, 0)), G.move(word("FILM", 0.62, { w = 0.8, t = 0.24, gap = 0.24, d = 0.08 }), CF(1.05, 0.22, 0)), G.move(G.cube(3, 0.14, 0.08), CF(1.05, -0.42, 0)))
		end, INK, "Flat", { at = CF(0, 4.9, -5.68) * ry(180) })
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
	local function glassdome() local p = {}; for k = 0, 5 do p[k + 1] = { cos(rad(18 * k)) * 2.5, sin(rad(18 * k)) * 5 } end; p[6][1] = 0; return G.lathe(p, { n = 28 }) end -- dome that stands on Y, 5 wide and 5 high (size = V(...) / 5). Small drawings lose their round form on the shelf copy
	local function pillar(outline, x, y0, z, h) return G.move(G.extrude(outline, h, { up = true }), CF(x, y0, z)) end
	local function arcwords(list, size, r, z, o) for _, q in list do o[#o + 1] = G.move(word(q[1], size, { w = 0.62, t = 0.17, gap = 0.2, d = 0.08 }), rz(q[2]) * CF(r, 0, z) * rz(q[3] or -90)) end end -- words along a circle: { text, angle, own turn }

	------------------------------------------------------------------------------------------------
	-- NIKONAUT: the diver's camera of the eighties. Rugged block, two ribbed orange panels, huge lens with a knob on both sides, tall finder
	Items.add("nikonaut", { name = "Nikonaut", family = "Cameras", level = "Rare", yaw = 22 }, function(s)
		local ORANGE, wavy = s:check("color", c(222, 82, 30), c(150, 16, 30)), s:check("seams", false, true)
		local BLACK, COAL, HOLE = c(57, 54, 54), c(45, 41, 39), c(20, 19, 21) -- neutral: the sky already adds a little blue
		local RIM, PLATE, WHITE = c(122, 119, 113), c(154, 150, 143), c(222, 222, 218)
		-- body, block in the middle, finder tower
		s:mesh("nikonaut.body", function() return G.move(housing(23, 12.2, 8, 1.6, 0.45, 6), CF(0, 6.1, -3)) end, BLACK, "Stud")
		s:mesh("nikonaut.block", function() return G.move(housing(11, 11.9, 2.4, 0.4, 0.2, 3), CF(1.5, 6.05, 1)) end, BLACK, "Stud") -- its underside a little higher than that of the body, or both flicker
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
			return G.loft(rows)
		end, BLACK, "Stud")
		-- orange rubber with ten ribs: left and right in front, one large panel at the back. Every rib is a piece of its own and gets one row of small studs
		local function round(x, low, high) -- right edge at x with round corners
			return function(y)
				local r = y < 6.5 and low or high
				local d = max(0, r - (y < 6.5 and y - 1.5 or 11.5 - y))
				return x - r + sqrt(max(0, r * r - d * d))
			end
		end
		local PANELS = { -- left edge, right edge, z of the outside. In front whole studs show between the grip, the block and the edge
			{ function(y) return y > 10.5 and -8.05 or -9.06 end, function() return -2.99 end, 1.3 },
			{ function() return 6 end, round(11, 1.5, 1.2), 1.3 },
			{ function(y) return lerp(-4.4, -2.4, (y - 1.5) / 10) end, round(11, 1.2, 1.2), -7.3 },
		}
		s:mesh("nikonaut.panels", function()
			local list = {}
			for _, q in PANELS do
				local L, R = q[1], q[2]
				for i = 0, 9 do
					local a, b = 1.52 + i, 2.48 + i
					local t = { { L(b), b }, { L(a), a }, { R(a), a } }
					if R(a) ~= R(b) then for k = 1, 4 do local y = lerp(a, b, k / 5); t[#t + 1] = { R(y), y } end end -- more points only at round corners
					t[#t + 1] = { R(b), b }
					table.insert(list, G.move(G.extrude(t, 0.6), CF(0, 0, q[3] + (q[3] > 0 and -0.3 or 0.3))))
				end
			end
			return join(list)
		end, ORANGE, "Stud")
		s:mesh(wavy and "nikonaut.grooves.fake" or "nikonaut.grooves", function() -- the dark grooves run between the rows of studs. Those of a fake are crooked
			local list = {}
			for _, q in PANELS do for j = 1, 9 do
				local y, out, t = 1.5 + j, q[3] > 0 and 1 or -1, {}
				local l, r, n = q[1](y - 0.01), q[2](y), wavy and 14 or 1
				for i = 0, n do local k = i / n; t[i + 1] = { out * lerp(l, r, k), y + (wavy and 0.22 * sin(k * (r - l) * 1.75 + j * 1.5) * min(1, 9 * k * (1 - k)) or 0) } end
				table.insert(list, G.move(line(t, 0.14, 0), CF(0, 0, q[3] + 0.05 * out) * ry(out > 0 and 0 or 180)))
			end end
			return join(list)
		end, c(74, 26, 14), "Flat")
		-- hand grip at the left, with the head for the shutter button
		s:mesh("nikonaut.grip", function()
			local bar = soften({ { -11.3, 0.1 }, { -7.66, 0.1 }, { -7.66, 2.6 }, { -8.05, 3.2 }, { -8.05, 8.4 }, { -11.3, 8.4 } }, 0.22, 3)
			local head = soften({ { -11.3, 8.02 }, { -8.3, 8.02 }, { -7.6, 8.7 }, { -5.8, 8.7 }, { -5.3, 9.2 }, { -5.3, 10.9 }, { -10.7, 10.9 }, { -11.3, 10.4 } }, 0.15, 3)
			return G.join(G.move(G.extrude(bar, 2.4, { bevel = 0.3 }), CF(0, 0, 1.7)), G.move(G.extrude(head, 2.8, { bevel = 0.15 }), CF(0, 0, 1.9)), G.move(housing(3.1, 1.46, 1.5, 0.3, 0.12, 3), CF(-6.86, 11.09, 1.2)))
		end, BLACK, "Stud")

		-- all small black parts in one shape: dials, wind lever, frames, hinges
		local FACE = CF(TX, 11.6, 2.12) * rx(-12.53) -- front of the finder tower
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
			local face = FACE
			for i = 0, 15 do
				local y = 0.56 + i * 0.26
				local w = lerp(3.2, 2.02, i / 13)
				if y > 0.8 and y < 3.62 then for _, q in { -1, 1 } do add(G.move(G.cube(w - 2.02, 0.15, 0.16), face * CF(q * (w + 2.02) / 2, y, 0.05))) end else add(G.move(G.cube(2 * w, 0.15, 0.16), face * CF(0, y, 0.05))) end
			end
			add(G.move(G.frame(G.roundRect(4.3, 3, 0.25, 3), G.roundRect(3.9, 2.6, 0.2, 3), 0.34, { bevel = 0.05 }), face * CF(0, 2.2, 0.04)))
			add(G.move(G.frame(G.roundRect(4.5, 3.6, 0.5, 4), G.roundRect(3.1, 2.3, 0.35, 4), 0.7, { bevel = 0.12 }), CF(TX, 13.95, -6.85))) -- eyepiece at the back
			for x = -1, 1, 2 do for y = -1, 1, 2 do add(G.move(G.join(G.move(G.cube(0.3, 0.07, 0.05), CF(-x * 0.12, 0, 0)), G.move(G.cube(0.07, 0.24, 0.05), CF(0, -y * 0.09, 0))), face * CF(-0.16 + x * 0.68, 2.56 + y * 0.42, 0.16))) end end
			-- name plate, lever and button at the grip
			add(G.move(slab(8.3, 1.24, 0.3, 0.12, 0.05), CF(TX, 11.17, 2.2)))
			add(G.move(slab(1.3, 0.85, 0.5, 0.1, 0.06), CF(-9.45, 9.35, 3.35))); add(G.move(slab(1.2, 0.3, 0.3, 0.05, 0.04), CF(-9.45, 9, 3.62)))
			add(G.move(housing(2.1, 1.2, 1.3, 0.25, 0.16, 3), CF(-6.95, 11.45, 2.5)))
			-- left side: hinge plate. Right side: plate with the latch. Back: door latch with its axle
			add(G.move(slab(3.2, 7.2, 0.7, 0.2, 0.1), CF(-11.6, 6.8, -3.4) * ry(90))); add(G.move(slab(5.4, 7.4, 0.8, 1.9, 0.14), CF(11.65, 5.6, -3.2) * ry(90))); add(G.move(G.extrude(G.circle(1.36, 20), 0.1), CF(12.25, 5, -3.2) * ry(90)))
			add(G.move(G.extrude(soften({ { -4, 9 }, { -5.3, 1.3 }, { -11, 1.3 }, { -11, 9 } }, 0.5, 4), 0.7, { bevel = 0.12 }), CF(0, 0, -7.25)))
			add(turned({ { 0.45, 1.2 }, { 0.68, 1.35 }, { 0.68, 1.95 }, { 0.5, 2.05 }, { 0.5, 8.35 }, { 0.68, 8.45 }, { 0.68, 9.05 }, { 0.45, 9.2 } }, -11.25, -6.95, 18))
			for _, q in { { -11.65, 9.7 }, { 11.65, 10.6 } } do add(G.move(slab(1.5, 1.5, 0.7, 0.3, 0.1), CF(q[1], q[2], -1.6) * ry(90))) end -- under the strap lugs
			for _, q in { { -9.5, 1.7, 1.1, 24 }, { 5, -3.4, 1.9, -14 } } do add(G.move(G.cube(q[3], 0.1, 0.24), CF(q[1], -0.005, q[2]) * ry(q[4]))) end -- below: slots of the two caps, hole of the thread
			add(turned({ { 0.45, -0.02 }, { 0.45, 0.06 } }, 1.2, -1, 12))
			return join(list)
		end, COAL, "Smooth", { crease = 30 })

		-- lens: huge black barrel, knurled ring, worn edge, flat face with the two white arrows. Everything on the face belongs to "lens" and is 0.6 further back than it is drawn
		local base, SHORT = s:turn(CF(2, 5.05, 0)), 0.6
		local lens = s:turn(CF(2, 5.05, -SHORT))
		base:mesh("nikonaut.barrel", function() return ringZ({ { 2.3, 2 }, { 5, 2 }, { 5, 2.6 }, { 4.6, 2.64 }, { 4.6, 4.7 }, { 4.75, 4.85 }, { 4.75, 5.2 }, { 4.82, 5.4 }, { 4.82, 6.6 }, { 4.7, 6.82 }, { 4.5, 6.84 }, { 4.36, 6.7 }, { 4.32, 6.1 }, { 2.3, 6.1 } }, 52) end, COAL, "Smooth")
		base:mesh("nikonaut.knurl", function() return G.spin(nil, 46, "z", function() return G.move(G.cube(0.37, 0.42, 1.9), CF(0, 4.75, 3.72)) end) end, c(52, 50, 50), "Smooth")
		base:mesh("nikonaut.dial", function() return G.join(ringZ({ { 2.45, 5.8 }, { 4.3, 5.8 }, { 4.3, 6.2 }, { 2.45, 6.2 } }, 48), -- plain, so the numbers and arrows are easy to read
			G.move(G.extrude(soften({ { -3.36, 0.36 }, { 3.36, 0.36 }, { 1.98, 4.5 }, { -1.98, 4.5 } }, { 0.3, 0.3, 0.5, 0.5 }, 4), 0.1), CF(-2, -5.05, 0) * FACE)) end, c(52, 50, 50), "Flat") -- and the plate behind the fine grooves of the finder
		base:mesh("nikonaut.rings", function() return ringZ({ { 4.5, 2.58 }, { 5.02, 2.58 }, { 5.02, 2.72 }, { 4.5, 2.72 } }, 48) end, RIM, "Chrome")
		lens:mesh("nikonaut.rim", function() return ringZ({ { 4.72, 7.34 }, { 4.79, 7.28 }, { 4.73, 7.44 }, { 4.66, 7.46 } }, 56) end, c(92, 90, 88), "Smooth")
		local function segment(r0, r1, a0, a1, d) local t = G.arc(0, 0, r1, a0, a1, 20); for _, p in G.arc(0, 0, r0, a1, a0, 20) do table.insert(t, p) end; return G.extrude(t, d) end
		lens:mesh("nikonaut.scale", function() return G.move(segment(3.1, 3.98, 30, 150, 0.08), CF(0, 0, 6.82)) end, c(140, 144, 136), "Flat")
		lens:mesh("nikonaut.inside", function() -- dark steps down to the glass, a dark field for the white numbers, black numbers of the scale
			local list = { ringZ({ { 2.4, 5 }, { 2.4, 6.84 }, { 2.3, 6.88 }, { 2.2, 6.7 }, { 2.16, 6.2 }, { 1.7, 6.1 }, { 1.62, 5.7 }, { 1.5, 5.6 }, { 1.5, 5 } }, 40), G.move(segment(3.12, 4.05, 212, 322, 0.06), CF(0, 0, 6.8)) }
			arcwords({ { "2", 142 }, { "3", 126 }, { "5", 111 }, { "10", 97 }, { "8", 82, 0 } }, 0.42, 3.39, 6.88, list)
			return join(list)
		end, HOLE, "Flat")
		lens:mesh("nikonaut.red", function() local list = {}; arcwords({ { "6", 137 }, { "10", 119 }, { "15", 104 }, { "30", 89 }, { "FT", 58 } }, 0.32, 3.75, 6.88, list); table.insert(list, G.move(word("R", 0.5, { d = 0.1 }), CF(-2, -5.05, SHORT) * CF(-6.27, 14, -2.9) * rx(-90) * CF(0, -1.66, 0.04) * rz(180))); return join(list) end, c(196, 34, 28), "Flat")
		local function arrow(a0, a1) -- white line: starts at the rim, steps in, runs along the hole and ends in a tip
			local t = {}
			for _, p in { { 4.28, 0 }, { 3.5, 0 }, { 3.24, 0.05 }, { 3.06, 0.2 }, { 2.94, 0.46 } } do t[#t + 1] = p end
			for _, p in G.arc(0, 0, 2.86, a0, a1, 14) do t[#t + 1] = p end
			local tip = G.extrude({ { 0.34, 0 }, { -0.2, 0.27 }, { -0.2, -0.27 } }, 0.1)
			return G.join(line(t, 0.15, 0.1), G.move(tip, rz(a1) * CF(2.88, 0.22, 0) * rz(90)))
		end
		local hand = lens:limb("Arrow", CF(0, 0, 6.87), "turn z 22 8 hold")
		hand:mesh("nikonaut.arrow", function() return arrow(16, 82) end, WHITE, "Flat")
		local function dome(z, x, y, w, h, color) lens:mesh("cameras.dome", glassdome, color, "Glossy", { at = CF(x, y, z) * rx(90), size = V(w, h, w) / 5 }) end
		dome(5.42, 0, 0, 3.2, 0.6, c(34, 38, 54))
		dome(5.87, 0.04, -0.06, 1.9, 0.2, c(42, 48, 76))
		dome(6, 0.1, -0.04, 0.9, 0.12, c(52, 60, 98))
		lens:shCF("egg", CF(0.62, -0.72, 5.98) * rz(40), 0.42, 0.16, 0.12, c(98, 78, 150), "Flat")
		local glint = lens:limb("Glint", CF(0, 0, 6.08), "turn z -65 8 hold; glow 1.4 8 pulse")
		glint:shCF("egg", CF(-0.6, 0.58, 0) * rz(45), 0.6, 0.3, 0.2, c(148, 156, 176), "Flat")

		-- everything white: the second arrow, numbers, marks on the dials and at the grip
		s:mesh("nikonaut.print", function()
			local at, list, o = CF(2, 5.05, -SHORT), {}, {}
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
		end, WHITE, "Flat")

		-- name plate
		local label = s:check("label", "NIKONAUT", "NIKONUAT")
		s:mesh(label == "NIKONAUT" and "nikonaut.name" or "nikonaut.name.fake", function() return word(label, 0.8, { w = 0.96, t = 0.24, gap = 0.2, d = 0.12 }) end, c(184, 183, 180), "Flat", { at = CF(TX, 11.17, 2.4) })

		-- finder window with the picture in it
		local view = s:turn(CF(TX, 11.6, 2.12) * rx(-12.53) * CF(0, 2.2, 0))
		view:box(0, -1.35, 0, 4, 2.7, 0.2, c(23, 23, 28), "Flat")
		view:mesh("nikonaut.view", function() return slab(2.1, 1.5, 0.1, 0.16, 0.03) end, c(170, 166, 152), "Flat", { at = CF(-0.16, 0.36, 0.11) })
		view:mesh("nikonaut.viewshade", function() return G.extrude({ { -1.7, -1.05 }, { 1.7, -1.05 }, { 1.15, -0.5 }, { -1.35, -0.5 } }, 0.08) end, c(31, 33, 49), "Flat", { at = CF(0, 0, 0.12) })
		s:box(TX, 12.7, -6.72, 3.2, 2.4, 0.3, c(34, 36, 48), "Glossy")

		-- silver: flash shoe with four screws, handle of the right dial, latch, knobs
		s:mesh("nikonaut.silver", function()
			local list = { G.move(housing(4.8, 0.7, 1.1, 0.12, 0.1, 2), CF(TX, 16.42, 0.42)) }
			for _, q in { -1, 1 } do table.insert(list, G.move(housing(1.45, 0.5, 4.7, 0.1, 0.1, 2), CF(TX + q * 1.675, 16.76, -1.4))) end
			table.insert(list, G.move(pillar(G.roundRect(2.5, 0.85, 0.3, 4), 0, 0, 0, 0.3), CF(8.05, 14.9, -2.9) * ry(-24)))
			for _, y in { 4, 5.8, 7.6 } do table.insert(list, G.move(G.extrude(G.circle(0.3, 12), 0.1, { bevel = 0.03 }), CF(-11.98, y, -4.4) * ry(90))) end
			table.insert(list, G.move(ringZ({ { 1.25, -0.15 }, { 1.75, -0.15 }, { 1.75, 0.07 }, { 1.67, 0.15 }, { 1.25, 0.15 } }, 28), CF(12.1, 5, -3.2) * ry(90))); table.insert(list, G.move(slab(1.1, 3.1, 0.3, 0.3, 0.08), CF(12.36, 5, -3.2) * ry(90)))
			for _, q in { { -12.2, 9.7 }, { 12.2, 10.6 } } do table.insert(list, G.move(G.lathe({ { 0.3, -0.5 }, { 0.3, 0.1 }, { 0.5, 0.2 }, { 0.5, 0.38 }, { 0.34, 0.5 } }, { n = 16 }), CF(q[1], q[2], -1.6) * rz(q[1] < 0 and 90 or -90))) end
			for _, q in { { -9.5, 0.9, 0.95 }, { 5, -3.4, 1.3 } } do table.insert(list, turned({ { q[3] - 0.05, -0.03 }, { q[3], 0.02 }, { q[3], 0.16 } }, q[1], q[2], 18)) end -- below: two caps, thread for a tripod
			table.insert(list, G.move(G.lathe({ { 0.42, 0.06 }, { 0.42, -0.02 }, { 0.5, -0.05 }, { 0.76, -0.05 }, { 0.82, 0.06 } }, { n = 16, closed = true }), CF(1.2, 0, -1)))
			return join(list)
		end, PLATE, "Chrome")
		s:box(TX, 16, -1.7, 4.4, 0.55, 3.8, HOLE, "Smooth")
		local places = { CF(TX - 1.68, 17.01, 0.25) * rx(-90), CF(TX - 1.68, 17.01, -2.95) * rx(-90), CF(TX + 1.68, 17.01, -2.95) * rx(-90), CF(TX + 1.68, 17.01, 0.25) * rx(-90) }
		if s:check("count", 4, 3) == 3 then table.remove(places) end
		s:mesh(#places == 4 and "nikonaut.screws" or "nikonaut.screws.fake", function() return heads(places, 0.44) end, c(60, 58, 58), "Smooth")
		s:mesh(#places == 4 and "nikonaut.slots" or "nikonaut.slots.fake", function() return slots(places, 0.44, true) end, c(176, 173, 167), "Smooth")
		local function knob() return G.move(G.join(ribbed({ { 1.1, 0, 0 }, { 1.3, 0.08, 1 }, { 1.36, 0.2, 1 }, { 1.36, 2.3, 1 }, { 1.28, 2.48, 1 }, { 1.08, 2.55, 0 } }, 18, 0.17), G.move(G.extrude(G.circle(1.08, 22), 1), CF(0, 0, -0.4)), G.move(G.extrude(G.circle(0.8, 24), 0.1, { bevel = 0.03 }), CF(0, 0, 2.56))), ry(90)) end
		base:mesh("nikonaut.knob", knob, COAL, "Gloss", { at = CF(-5.2, 0, 4.2) * ry(180), crease = 25 })
		local dial = base:limb("Knob", CF(5.2, 0, 4.2), "turn x 40 8 hold")
		dial:mesh("nikonaut.knob", knob, c(158, 154, 146), "Chrome", { crease = 25 })

		-- small things: grey plate at the grip, orange button, glass of the counter, strap rings
		s:mesh("nikonaut.greyplate", function() return slab(2.6, 1.3, 0.2, 0.08, 0.05) end, c(92, 90, 90), "Smooth", { at = CF(-6.95, 9.95, 3.32) })
		s:box(11.9, 7.9, -1.9, 0.6, 0.8, 0.9, ORANGE, "Smooth")
		s:mesh("cameras.dome", glassdome, c(40, 44, 62), "Glossy", { at = CF(-9.7, 12.1, -3.6), size = V(1.3, 0.22, 1.3) / 5 })
		for i, q in { { -12.32, 9.7 }, { 12.32, 10.6 } } do
			local ring = s:limb("Ring" .. i, CF(q[1], q[2], -1.6) * rz(q[1] < 0 and -12 or 12), "turn x 8 6 sine " .. (i - 1) * 0.3)
			ring:mesh("nikonaut.ring", function() local t = {}; for _, p in soften({ { 0, 0.42 }, { 1.05, -1.45 }, { -1.05, -1.45 } }, { 0.5, 0.7, 0.7 }, 5) do t[#t + 1] = V(0, p[2], p[1]) end; return G.tube(t, 0.12, { n = 8, closed = true }) end, RIM, "Chrome")
		end
		-- back: rubber field on the latch, our sign: a fish with a diving mask
		s:mesh("nikonaut.rubber", function() return G.extrude(soften({ { -4.6, 8.3 }, { -5.65, 2 }, { -8.6, 2 }, { -8.6, 8.3 } }, 0.3, 3), 0.3, { bevel = 0.05 }) end, BLACK, "Stud", { at = CF(0, 0, -7.6) })
		local sign = s:turn(CF(3.7, 6.5, -7.36) * ry(180))
		sign:mesh("nikonaut.fish", function()
			local t = {}
			for i = 0, 18 do local k = i / 18; t[#t + 1] = { 2.5 - 4.6 * k, 1.35 * sin(pi * k ^ 0.72) ^ 0.75 + 0.12 * k } end
			for i = 17, 1, -1 do local k = i / 18; t[#t + 1] = { 2.5 - 4.6 * k, -1.2 * sin(pi * k ^ 0.72) ^ 0.75 } end
			local fins = G.join(G.extrude({ { -1.4, 0.05 }, { -3.4, 1.35 }, { -2.8, 0 }, { -3.4, -1.3 } }, 0.2), G.extrude({ { 0.7, 1.1 }, { -0.9, 2 }, { -1.1, 0.8 } }, 0.2), G.extrude({ { -0.1, -1 }, { -1.1, -1.65 }, { -1, -0.7 } }, 0.2))
			return G.join(G.extrude(t, 0.24, { bevel = 0.05 }), G.move(fins, CF(0, 0, -0.02)))
		end, COAL, "Flat")
		sign:mesh("nikonaut.mask", function() -- mask with a strap, snorkel, mouth
			return G.join(G.move(G.frame(G.roundRect(1.6, 1.2, 0.4, 4), G.roundRect(1.14, 0.74, 0.22, 4), 0.2), CF(1.12, 0.32, 0.14)), G.move(G.extrude(G.circle(0.21, 14), 0.16), CF(1.3, 0.3, 0.14)), G.move(G.cube(1.5, 0.22, 0.14), CF(-0.42, 0.36, 0.12)), G.move(line({ { -0.1, 0.4 }, { -0.1, 1.95 }, { 0.12, 2.25 }, { 0.5, 2.3 } }, 0.26, 0.2), CF(0, 0, 0.14)), G.move(line({ { 2.05, -0.42 }, { 1.7, -0.56 }, { 1.35, -0.5 } }, 0.13, 0.12), CF(0, 0, 0.12)))
		end, WHITE, "Flat")

	end)

	------------------------------------------------------------------------------------------------
	-- ROLLIFLIP: the camera with two eyes of the forties. Tall narrow leather box, silver figure of eight around both lenses, folding hood
	Items.add("rolliflip", { name = "Rolliflip", family = "Cameras", level = "Epic", yaw = 24 }, function(s)
		local COAL, HOLE = c(42, 38, 35), c(20, 19, 21)
		local SILVER, BRIGHT, PRINT, STEEL = c(156, 154, 146), c(188, 185, 176), c(214, 212, 204), c(148, 144, 135) -- plates, letters and crank, print, darker turned rings
		local BLUE = { c(32, 37, 58), c(38, 45, 78), c(54, 63, 114), c(96, 104, 146) } -- glass, two colors deep inside, window in it
		local glassB = s:check("color", BLUE, { c(26, 48, 32), c(34, 80, 44), c(56, 126, 66), c(112, 154, 114) })
		local grain = s:check("seams", true, false) -- real leather has a grain: the studs. The leather of a fake is smooth, so it stays plain (and a bit darker, because plain parts look lighter)
		local function leather(b, name, draw, at) b:mesh(name, draw, grain and c(66, 62, 60) or c(58, 55, 53), grain and "Stud" or "Flat", { at = at }) end
		-- outline with round top and bottom edges. hw = half width, bt, bb = how much they bulge, r = corners
		local function barrel(hw, y0, y1, bt, bb, r)
			local t, n = {}, 22
			local function drop(x) local d = max(0, abs(x) - (hw - r)); return r - sqrt(max(0, r * r - d * d)) end
			for i = 0, n do local x = hw * sin(rad(-90 + 180 * i / n)); t[#t + 1] = { x, y0 + bb * (x / hw) ^ 2 + drop(x) } end
			for i = 0, n do local x = hw * sin(rad(90 - 180 * i / n)); t[#t + 1] = { x, y1 - bt * (x / hw) ^ 2 - drop(x) } end
			return t
		end
		local function at(m, x, y, z) return G.move(m, CF(x, y, z or 0)) end
		-- both sides are drawn flat: u = to the right for somebody who looks at this side, w = out of the wall. q = 1 right side, -1 left side
		local W = 6.75
		local function side(m, q) return G.move(m, CF(q * W, 0, 0) * ry(90 * q)) end

		-- body: black lacquer, round at the lower back edge
		local PROFILE = { { -4, 0.4 }, { 8, 0.4 }, { 8, 20.4 }, { -4, 20.4 } } -- seen from the right side: u = -z
		s:mesh("rolliflip.body", function()
			local list = { side(at(G.extrude(soften(PROFILE, { 0.1, 2.2, 0.1, 0.1 }, 8), W * 2 - 0.1, { bevel = 0.1 }), 0, 0, -W), 1) }
			local function add(m) table.insert(list, m) end
			add(at(housing(12.2, 0.8, 10.6, 0.2, 0.15, 2), 0, 20.6, -1.9)); add(at(G.cube(11.2, 1.4, 9.2), 0, 23, -1.8)) -- folded walls, to be seen when the lid is up
			-- base of the name plate, steps for the ridges
			add(at(slab(9.7, 3.2, 0.7, 0.35, 0.08), 0, 22.25, 3.95)); add(at(G.cube(12.6, 3.4, 0.6), 0, 22.1, 3.4))
			return join(list)
		end, COAL, "Smooth", { crease = 30 })
		-- crank disc at the left side, table at the back: plain, they carry rings and print
		s:mesh("rolliflip.darkdiscs", function() return G.join(side(at(plateZ({ { 4.55, 0 }, { 4.55, 0.3 }, { 4.35, 0.46 }, { 0, 0.46 } }, 48), -1.55, 10.6), -1), at(slab(8.9, 7.5, 0.3, 0.15, 0.05), 0, 13.7, -8.1)) end, c(36, 33, 31), "Flat", { crease = 30 })
		leather(s, "rolliflip.leather", function()
			local list = {}
			for _, q in { 1, -1 } do table.insert(list, side(at(G.extrude(soften({ { -3.6 * q, 2.4 }, { 6.4 * q, 2.4 }, { 6.4 * q, 18.4 }, { -3.6 * q, 18.4 } }, 0.2, 2), 0.24, { bevel = 0.05 }), 0, 0, 0), q)) end
			local t = { { 7.9, 19.4 } }
			for _, p in G.arc(5.8, 2.6, 2.1, 0, -90, 7) do t[#t + 1] = p end
			for _, p in G.arc(5.8, 2.6, 2.42, -90, 0, 7) do t[#t + 1] = p end
			t[#t + 1] = { 8.22, 19.4 }
			table.insert(list, side(at(G.extrude(t, 12, { bevel = 0.04 }), 0, 0, -W), 1))
			table.insert(list, at(G.cube(12, 1.5, 10), 0, 21.65, -1.6)) -- under the lid
			return join(list)
		end)

		-- silver parts that do not move
		s:mesh("rolliflip.silver", function()
			local list = { at(housing(12.2, 15.8, 1.5, 0.6, 0.1, 3), 0, 10.8, 4.65) } -- rail of the lens board
			local function add(m) table.insert(list, m) end
			for _, q in { 1, -1 } do
				local function put(m) add(side(m, q)) end
				-- edge of the body, line around the leather, long plate with one row of small studs
				local function shape(d) return soften({ { (-4 + d) * q, 0.4 + d }, { (8 - d) * q, 0.4 + d }, { (8 - d) * q, 20.4 - d }, { (-4 + d) * q, 20.4 - d } }, q > 0 and { 0.1, 2.2 - d, 0.1, 0.1 } or { 0.1, 2.2 - d, 0.1, 0.1 }, 8) end
				put(at(G.frame(shape(-0.03), shape(0.15), 0.16), 0, 0, 0))
				local edge = { { -3.9 * q, 0.42 }, { 5 * q, 0.42 } }
				for _, p in G.arc(5.8, 2.6, 2.3, -84, 0, 7) do edge[#edge + 1] = { p[1] * q, p[2] } end
				edge[#edge + 1] = { 8.1 * q, 20.36 }
				put(at(line(edge, 0.24, 0.6), 0, 0, -0.27))
				put(at(G.frame(soften({ { -3.86 * q, 2.14 }, { 6.66 * q, 2.14 }, { 6.66 * q, 18.9 }, { -3.86 * q, 18.9 } }, 0.3, 3), soften({ { -3.62 * q, 2.38 }, { 6.42 * q, 2.38 }, { 6.42 * q, 18.66 }, { -3.62 * q, 18.66 } }, 0.15, 3), 0.2, { bevel = 0.04 }), 0, 0, 0.06))
				put(at(G.extrude(soften({ { -3.8 * q, 18.65 }, { 7.65 * q, 18.65 }, { 7.65 * q, 20 }, { -3.8 * q, 20 } }, { 0.1, 0.6, 0.6, 0.1 }, 4), 0.2, { bevel = 0.05 }), 0, 0, 0.16))
			end
			add(side(G.extrude(soften({ { -6.5, 2.3 }, { -3.2, 2.3 }, { -3.6, 3.1 }, { -5.2, 5 }, { -6.5, 5 } }, { 0.5, 0.1, 0.6, 0.6, 0.1 }, 3), 0.42), -1)) -- corner at the left side
			-- feet, latch at the bottom, small balls at the hood, screws at the front and back
			for _, x in { -5.2, 5.2 } do for _, z in { -5.6, 2.6 } do add(turned({ { 0.26, 0 }, { 0.3, 0.1 }, { 0.3, 0.5 } }, x, z, 12)) end end
			add(G.move(G.lathe({ { 0.45, 0.42 }, { 0.45, 0.18 }, { 1.4, 0.18 }, { 1.5, 0.26 }, { 1.5, 0.42 } }, { n = 18, closed = true }), CF(0, 0, -1.5))) -- thread for the tripod
			add(at(housing(2.6, 0.5, 0.9, 0.1, 0.06, 2), 0, 0.42, 4)); add(at(G.extrude(G.circle(0.3, 12), 0.2), 0, 0.5, 4.5))
			add(at(slab(W * 2 - 0.1, 0.4, 0.3, 0.05, 0.05), 0, 19.9, -8.08))
			for _, x in { -4, 4 } do add(at(G.extrude(G.circle(0.3, 12), 0.12, { bevel = 0.03 }), x, 1.3, 4.04)); add(at(G.extrude(G.circle(0.34, 14), 0.12, { bevel = 0.03 }), x * 1.25, 8, -8.26)) end
			return join(list)
		end, SILVER, "Chrome")
		s:mesh("rolliflip.buttons", function() -- small round things and plates with print: plain, a stud on them would be cut
			local list = {}
			local function disc(r, w) return plateZ({ { r, 0 }, { r, w - 0.05 }, { r - 0.06, w }, { 0, w } }, 18) end
			for _, q in { 1, -1 } do
				local function put(m) table.insert(list, side(m, q)) end
				-- strap holder with its button. Buttons and screws of the long plate: each of them sits on one stud
				put(at(G.extrude(soften({ { -0.66, 16.85 }, { 0.66, 16.85 }, { 1.44, 20 }, { -1.44, 20 } }, { 0.5, 0.5, 0.05, 0.05 }, 4), 0.24, { bevel = 0.07 }), 0.7 * q, 0, 0.32))
				put(at(G.frame(soften({ { -1.43, 19.96 }, { 1.43, 19.96 }, { 1.72, 21.35 }, { -1.72, 21.35 } }, { 0.05, 0.05, 0.4, 0.4 }, 4), soften({ { -1.2, 20.4 }, { 1.2, 20.4 }, { 1.28, 20.86 }, { -1.28, 20.86 } }, { 0.16, 0.16, 0.16, 0.16 }, 4), 0.24, { bevel = 0.05 }), 0.7 * q, 0, 0.32))
				put(at(disc(0.66, 0.24), 0.7 * q, 17.6, 0.4)); put(at(disc(0.5, 0.2), 4.45 * q, 19.33, 0.26)); put(at(disc(0.48, 0.3), 6.97 * q, 19.33, 0.26)); put(at(disc(0.4, 0.2), -2.9 * q, 1.3, 0))
				for _, u in { -3.12, 5.71 } do put(at(G.extrude(G.circle(0.4, 14), 0.16, { bevel = 0.04 }), u * q, 19.33, 0.3)) end
			end
			-- right side: plate with the scale of the focus knob, two knobs. Left side: rings on the crank disc, counter window
			local function right(m) table.insert(list, side(m, 1)) end
			local function left(m) table.insert(list, side(m, -1)) end
			right(at(plateZ({ { 2.95, 0 }, { 2.95, 0.3 }, { 2.88, 0.36 }, { 0, 0.36 } }, 36), -0.6, 12))
			right(G.extrude(soften({ { -2.7, 13 }, { 1.5, 13 }, { 1.5, 15.85 }, { -2.7, 15.85 } }, { 0.05, 0.05, 0.4, 0.4 }, 4), 0.34))
			for _, p in { { 5.3, 15.6 }, { -0.7, 4 } } do right(at(G.join(plateZ({ { 1.4, 0 }, { 1.4, 0.26 }, { 1.3, 0.34 }, { 0, 0.34 } }, 28), at(G.extrude(G.gear(20, 1, 0.9), 0.8), 0, 0, 0.66)), p[1], p[2])) end
			for _, r in { 3.02, 3.8 } do left(at(ringZ({ { r - 0.17, 0.4 }, { r + 0.17, 0.4 }, { r + 0.17, 0.54 }, { r - 0.17, 0.54 } }, 40), -1.55, 10.6)) end
			left(at(plateZ({ { 1.9, 0.4 }, { 1.9, 0.66 }, { 1.82, 0.74 }, { 0, 0.74 } }, 32), -1.55, 10.6))
			left(at(plateZ({ { 0.72, 0 }, { 0.72, 0.2 }, { 0.56, 0.26 }, { 0.5, 0.14 }, { 0, 0.14 } }, 22), 1.5, 15.5))
			return join(list)
		end, SILVER, "Glossy")

		-- hood: name plate between two little stairs, lid that lifts a bit
		local steps = s:check("count", 4, 3) -- ridges at the right side
		local function ridges(draw) -- draw(height, x, y, z) for all of them, from the plate to the edge every step is lower and further back
			local list = {}
			for _, q in { { -1, 4 }, { 1, steps } } do for i = 1, q[2] do
				local k = (i - 1) / 3
				table.insert(list, draw(3.3 - 0.35 * k, q[1] * (5.02 + (i - 1) * (s.rec and 1.27 or 1.2) / (q[2] - 1)), 22.2 - 0.18 * k, 4.12 - 0.46 * k)) -- in the light copy the last one has to stand out more, or it flickers with the side
			end end
			return join(list)
		end
		s:mesh(steps == 4 and "rolliflip.ridges" or "rolliflip.ridges.fake", function() return ridges(function(h, x, y, z) return at(slab(0.22, h, 0.8, 0.06, 0.05), x, y, z) end) end, c(66, 62, 58), "Smooth")
		s:mesh(steps == 4 and "rolliflip.edges" or "rolliflip.edges.fake", function() return ridges(function(h, x, y, z) return at(G.cube(0.08, h - 0.3, 0.06), x, y, z + 0.41) end) end, c(128, 124, 116), "Smooth") -- worn front edge of each step
		s:mesh(steps == 4 and "rolliflip.grooves" or "rolliflip.grooves.fake", function() -- dark ground between the ridges. Without it the gaps are so deep that their walls vanish and the sky shines through
			local list = {}
			for _, q in { { -1, 4 }, { 1, steps } } do for i = 2, q[2] do
				local k, w = (i - 1) / 3, 1.2 / (q[2] - 1)
				table.insert(list, at(G.cube(w, 3.2 - 0.35 * k, 0.8), q[1] * (5.02 + (i - 1.5) * w), 22.2 - 0.18 * k, (s.rec and 3.98 or 4.1) - 0.46 * k))
			end end
			return join(list)
		end, c(28, 26, 25), "Flat")
		local label = s:check("label", "ROLLIFLIP", "ROLLYFLIP")
		s:mesh(label == "ROLLIFLIP" and "rolliflip.name" or "rolliflip.name.fake", function()
			return G.join(at(word(label, 1.24, { w = 0.78, t = 0.18, gap = 0.21, d = 0.16, fit = 8.2 }), 0, 22.4, 4.34), at(G.frame(soften({ { -4.7, 20.84 }, { 0, 20.72 }, { 4.7, 20.84 }, { 4.7, 23.66 }, { -4.7, 23.66 } }, { 0.3, 1, 0.3, 0.3, 0.3 }, 4), soften({ { -4.56, 20.98 }, { 0, 20.86 }, { 4.56, 20.98 }, { 4.56, 23.52 }, { -4.56, 23.52 } }, { 0.2, 1, 0.2, 0.2, 0.2 }, 4), 0.12), 0, 0, 4.32),
				at(word("12465", 0.36, { d = 0.1 }), 0, 21.36, 4.33), at(G.cube(1, 0.1, 0.1), -3.2, 21.36, 4.33), at(G.cube(1, 0.1, 0.1), 3.2, 21.36, 4.33))
		end, BRIGHT, "Glossy")
		local lid = s:limb("Lid", CF(0, 22.4, -7), "turn x -5 7 up 0.35")
		lid:mesh("rolliflip.lid", function() return G.join(G.move(housing(12.7, 10.8, 1.95, 0.4, 0.3, 4), CF(0, 1.03, 5.2) * rx(-90)), G.move(G.extrude(soften({ { -1.1, -0.9 }, { 1.1, -0.9 }, { 0.55, 1.5 }, { -0.55, 1.5 } }, { 0.15, 0.15, 0.5, 0.5 }, 4), 0.34, { bevel = 0.07 }), CF(0, 0.3, -0.32))) end, COAL, "Smooth")
		leather(lid, "rolliflip.lidleather", function() return G.extrude(G.roundRect(10, 8, 0.15, 2), 0.16, { up = true, bevel = 0.04 }) end, CF(0, 1.93, 5.2))
		lid:mesh("rolliflip.lidsilver", function()
			local list = { at(G.frame(G.roundRect(10.7, 8.7, 0.3, 3), G.roundRect(10.3, 8.3, 0.15, 3), 0.14, { up = true }), 0, 1.92, 5.2) }
			for i, z in { 3.5, 6.9 } do -- our sign: two eyes above each other
				local top = {}
				for k = 0, 10 do local x = -1 + k / 5; top[k + 1] = { x * 1.9, (1 - x * x) * 1.05 } end
				for k = 9, 1, -1 do local x = -1 + k / 5; table.insert(top, { x * 1.9, (x * x - 1) * 1.05 }) end
				table.insert(list, G.move(G.join(line(top, 0.32, 0.16, true), G.extrude(G.circle(0.52, 18), 0.16)), CF(0, 2.16, z) * rx(-90)))
			end
			table.insert(list, G.move(G.extrude(G.circle(0.3, 14), 0.2, { bevel = 0.06 }), CF(0, 1.25, -0.52)))
			table.insert(list, G.move(G.frame(soften({ { -1.18, -0.98 }, { 1.18, -0.98 }, { 0.62, 1.58 }, { -0.62, 1.58 } }, { 0.15, 0.15, 0.55, 0.55 }, 4), soften({ { -1.05, -0.85 }, { 1.05, -0.85 }, { 0.5, 1.45 }, { -0.5, 1.45 } }, { 0.12, 0.12, 0.45, 0.45 }, 4), 0.12), CF(0, 0.3, -0.45)))
			for _, x in { -1, 1 } do table.insert(list, G.move(G.lathe({ { 0.16, 0 }, { 0.2, 0.25 }, { 0.38, 0.4 }, { 0.36, 0.62 }, { 0, 0.7 } }, { n = 14 }), CF(x * 6.3, 0.6, 8.9) * rz(-90 * x))) end
			return join(list)
		end, SILVER, "Glossy")

		-- lens board: slides out and back
		local board = s:limb("Board", CF(), "slide z 0.6 7 hold")
		local T, B = 15.5, 7.9 -- heights of the two lenses
		board:mesh("rolliflip.board", function() return at(G.extrude(barrel(6.5, 1.9, 19.9, 0.95, 0.75, 0.65), 1.5, { bevel = 0.12 }), 0, 0, 5.55) end, COAL, "Smooth")
		board:mesh("rolliflip.mount", function() -- black steps below the figure of eight: only narrow rims of them can be seen
			local list = {}
			local function raised(x, y, r, n) table.insert(list, at(plateZ({ { r, 6.2 }, { r, 6.8 }, { r - 0.12, 6.95 }, { 0, 6.95 } }, n or 44), x, y)) end
			raised(0, T, 3.95, 40); raised(0, B, 4.95, 44); raised(-3.4, 11.65, 1.6, 26); raised(3.4, 11.65, 1.6, 26)
			table.insert(list, at(G.cube(5.6, 3, 0.74), 0, 11.8, 6.5))
			-- threads around the glass, dark ring with the white marks
			table.insert(list, at(ringZ({ { 2.42, 6.6 }, { 2.86, 6.6 }, { 2.86, 7.36 }, { 2.74, 7.44 }, { 2.62, 7.34 }, { 2.56, 7.12 }, { 2.42, 7.1 } }, 36), 0, T))
			table.insert(list, at(ringZ({ { 2, 6.6 }, { 2.7, 6.6 }, { 2.7, 7.48 }, { 2.6, 7.52 }, { 2.12, 7.36 }, { 2, 7.1 } }, 36), 0, B))
			return join(list)
		end, c(36, 33, 31), "Flat")
		leather(board, "rolliflip.front", function() return G.extrude(barrel(6, 2.4, 19.4, 0.86, 0.66, 0.35), 0.16, { bevel = 0.04 }) end, CF(0, 0, 6.32))
		board:mesh("rolliflip.eight", function() -- silver line, figure of eight, wheels with teeth, small levers
			local list = { at(G.frame(barrel(6.29, 2.11, 19.69, 0.92, 0.72, 0.52), barrel(6.04, 2.36, 19.44, 0.88, 0.68, 0.38), 0.16, { bevel = 0.03 }), 0, 0, 6.35) }
			local function add(m, x, y) table.insert(list, at(m, x, y)) end
			add(ringZ({ { 2.9, 6.8 }, { 3.56, 6.8 }, { 3.56, 7.06 }, { 3.49, 7.14 }, { 2.9, 7.14 } }, 44), 0, T)
			add(ringZ({ { 3, 6.8 }, { 4.56, 6.8 }, { 4.56, 7.06 }, { 4.49, 7.14 }, { 3, 7.14 } }, 48), 0, B)
			table.insert(list, at(G.extrude({ { -2.2, 10.6 }, { 2.2, 10.6 }, { 1.9, 11.8 }, { 2.3, 13.1 }, { 1.2, 12.55 }, { 0, 12.35 }, { -1.2, 12.55 }, { -2.3, 13.1 }, { -1.9, 11.8 } }, 0.34), 0, 0, 6.92))
			for _, x in { -3.4, 3.4 } do add(plateZ({ { 0.8, 7.5 }, { 0.8, 7.62 }, { 0.75, 7.66 }, { 0, 7.66 } }, 20), x, 11.65) end
			local function knob(r, h) return plateZ({ { r, 6.3 }, { r, 6.3 + h }, { r * 0.86, 6.42 + h }, { 0, 6.42 + h } }, 18) end
			local tip = s.rec and 0.5 or 0.26 -- half as wide as the tip of the arrow. A small one gets lost in the light copy
			add(knob(0.7, 0.7), 4.75, 17.3); table.insert(list, G.move(G.extrude({ { -0.95, 0.1 }, { 0.4, 0.1 }, { 0.4, tip }, { 0.85, 0 }, { 0.4, -tip }, { 0.4, -0.1 }, { -0.95, -0.1 } }, 0.24), CF(4.4, 18.38, 6.5) * rz(-10)))
			add(at(G.extrude(G.gear(20, 0.8, 0.72), 0.9), 0, 0, 6.8), -4.8, 3.85); add(knob(0.68, 0.9), -4.8, 3.85); add(knob(0.44, 0.6), -3.3, 3.3); table.insert(list, G.move(slab(1.7, 0.4, 0.3, 0.1, 0.05), CF(-4.05, 3.56, 6.52) * rz(-20)))
			add(ringZ({ { 0.4, 6.3 }, { 0.78, 6.3 }, { 0.78, 6.62 }, { 0.66, 6.74 }, { 0.4, 6.7 } }, 20), 4.55, 3.7)
			return join(list)
		end, SILVER, "Glossy") -- plain, the black print stands on it
		board:mesh("rolliflip.rings", function() -- turned steel: ring around the upper glass, ring with three wings around the lower one, rims of the two wheels
			local list = { at(ringZ({ { 2.78, 6.8 }, { 3.02, 6.8 }, { 3.02, 7.2 }, { 2.96, 7.28 }, { 2.84, 7.3 }, { 2.78, 7.24 } }, 44), 0, T), at(ringZ({ { 2.6, 6.8 }, { 3.14, 6.8 }, { 3.14, 7.46 }, { 3.06, 7.56 }, { 2.72, 7.6 }, { 2.6, 7.5 } }, 48), 0, B) }
			for _, a in { 90, 210, 330 } do
				local t = G.arc(0, 0, 3.42, a - 17, a + 17, 6)
				for _, p in G.arc(0, 0, 3.06, a + 25, a - 25, 6) do t[#t + 1] = p end
				table.insert(list, at(G.extrude(t, 0.4, { bevel = 0.05 }), 0, B, 7.28))
			end
			for _, x in { -3.4, 3.4 } do table.insert(list, at(G.extrude(G.gear(32, 1.42, 1.3), 0.6), x, 11.65, 7.2)); table.insert(list, at(ringZ({ { 0.7, 7.4 }, { 1.24, 7.4 }, { 1.16, 7.6 }, { 0.92, 7.62 }, { 0.84, 7.55 }, { 0.7, 7.55 } }, 24), x, 11.65)) end
			return join(list)
		end, STEEL, "Chrome")
		board:mesh("rolliflip.marks", function() -- black print on the silver
			local list = {}
			local function dashes(y, r, from, to, n, skip) for i = 0, n - 1 do if not (skip and i % skip == skip - 1) then table.insert(list, at(G.move(line({ { 0, -0.17 }, { 0, i % 3 == 1 and 0.12 or 0.2 } }, 0.11, 0), rz(lerp(from, to, i / (n - 1)) - 90) * CF(0, r, 7.18)), 0, y)) end end end
			dashes(T, 3.2, 168, 12, 36, 7); dashes(B, 3.86, 226, 314, 26, 6)
			for _, q in { 0, 180 } do for _, r in { 3.5, 3.8, 4.1 } do table.insert(list, at(line(G.arc(0, 0, r, q - 24, q + 24, 10), 0.1, 0), 0, B, 7.18)) end end
			local function groove(x, y, z, r, w, n) table.insert(list, at(ringZ({ { r, z - 0.1 }, { r + w, z - 0.1 }, { r + w, z + 0.02 }, { r, z + 0.02 } }, n), x, y)) end
			groove(4.75, 17.3, 7.12, 0.36, 0.08, 16); groove(-4.8, 3.85, 7.32, 0.4, 0.07, 16)
			for _, x in { -3.4, 3.4 } do groove(x, 11.65, 7.57, 0.79, 0.07, 20); groove(x, 11.65, 7.66, 0.34, 0.07, 14) end
			for i, w in { 0.9, 1.5, 0.6 } do table.insert(list, at(G.cube(w, 0.12, 0.06), ({ -1.1, 0.35, 1.6 })[i] - 0.1, 11.98, 7.16)) end
			table.insert(list, at(G.cube(2.1, 0.1, 0.06), 0, 11.6, 7.16))
			table.insert(list, at(G.extrude(G.circle(0.42, 16), 0.3), 4.55, 3.7, 6.42))
			return join(list)
		end, HOLE, "Flat")
		board:mesh("rolliflip.ticks", function() local list = {}; for i = 0, 43 do if i % 11 < 9 then table.insert(list, at(G.move(line({ { 0, -0.09 }, { 0, i % 3 == 0 and 0.15 or 0.08 } }, 0.07, 0), rz(i * 360 / 44) * CF(0, 2.38, 7.49) * rx(18)), 0, B)) end end; return join(list) end, PRINT, "Flat")
		for i, q in { { T, 2.5, BLUE }, { B, 2.06, glassB } } do -- dark glass, color deep inside, the light of a window in it
			local R, col = q[2], q[3]
			local g = board:turn(CF(0, q[1], 6.7))
			local function z(x, y) return max(0.9 * sqrt(max(0, 1 - (x * x + y * y) / (R * R))), 0.63 + 0.31 * sqrt(max(0, 1 - ((x - 0.05 * R) ^ 2 + (y + 0.06 * R) ^ 2) / (0.68 * R) ^ 2))) end
			local function dome(cf, w, h, d, color) g:mesh("cameras.dome", glassdome, color, "Glossy", { at = cf * rx(90), size = V(w, h, d) / 5 }) end
			dome(CF(), R * 2, 0.9, R * 2, col[1]); dome(CF(0.05 * R, -0.06 * R, 0.63), R * 1.36, 0.31, R * 1.36, col[2]); dome(CF(0.09 * R, -0.09 * R, 0.85), R * 0.5, 0.11, R * 0.5, col[3])
			g:mesh("rolliflip.window" .. i, function()
				local list = {}
				for a = 0, 1 do for b = 0, 1 do table.insert(list, G.skin(function(k, t) local x, y = R * (0.36 + 0.17 * (a + k * 0.86) - 0.05 * (b + t)), R * (-0.34 - 0.15 * (b + t * 0.86) + 0.05 * (a + k)); return V(x, y, z(x, y)) end, { nu = 3, nv = 3, out = 0.03, deep = 0.05 })) end end
				return join(list)
			end, col[4], "Flat")
			dome(CF(-R * 0.5, R * 0.46, 0.9 * sqrt(1 - 0.68 ^ 2)) * rz(43) * rx(-34), R * 0.38, 0.07, R * 0.16, c(186, 194, 214))
		end

		-- focus knob at the right side turns when the board slides. Crank at the left side rocks
		local focus = s:limb("Focus", CF(W + 0.3, 12, 0.6) * ry(90), "turn z 60 7 hold")
		focus:mesh("rolliflip.focus", function() return G.join(at(G.extrude(G.gear(40, 2.2, 2.08), 1.2), 0, 0, 0.65), ringZ({ { 1.7, 0.6 }, { 1.98, 0.6 }, { 1.98, 1.36 }, { 1.92, 1.46 }, { 1.76, 1.46 }, { 1.7, 1.3 } }, 32)) end, SILVER, "Chrome")
		leather(focus, "rolliflip.focuscap", function() return plateZ({ { 1.74, 0.4 }, { 1.74, 1.34 }, { 0, 1.46 } }, 28) end) -- a little higher in the middle: a piece without any depth can not be seen in Roblox
		s:mesh("rolliflip.scale", function()
			local list = {}
			for i = -4, 4 do table.insert(list, side(at(G.move(line({ { 0, i % 2 == 0 and -0.2 or -0.13 }, { 0, i % 2 == 0 and 0.2 or 0.13 } }, 0.1, 0), rz(i * 11) * CF(0, 2.55, 0.39)), -0.6, 12), 1)) end
			for i, w in { "8", "4", "2", "4", "8" } do table.insert(list, side(at(word(w, 0.52, { d = 0 }), -0.6 + (i - 3) * 0.74, 15.36 - abs(i - 3) * 0.09, 0.2), 1)) end
			table.insert(list, side(at(word("0", 0.62, { w = 0.62, d = 0 }), 1.5, 15.5, 0.18), -1))
			table.insert(list, side(at(ringZ({ { 2.24, 0.3 }, { 2.36, 0.3 }, { 2.36, 0.38 }, { 2.24, 0.38 } }, 32), -0.6, 12), 1))
			for _, p in { { 5.3, 15.6 }, { -0.7, 4 } } do table.insert(list, side(at(plateZ({ { 0.76, 1 }, { 0.76, 1.12 }, { 0.66, 1.16 }, { 0, 1.16 } }, 20), p[1], p[2]), 1)) end
			for _, q in { 1, -1 } do -- slots of the screws, rings on the buttons
				table.insert(list, G.move(G.cube(0.5, 0.09, 0.04), CF(q * 5, 8, -8.32) * rz(q * 40))) -- screws on the back
				for i, u in { -3.12, 5.71 } do table.insert(list, side(at(G.move(G.cube(0.66, 0.12, 0.05), rz(q * (35 + i * 30))), u * q, 19.33, 0.38), q)) end
				for _, p in { { 4.45, 19.33, 0.46, 0.24 }, { 0.7, 17.6, 0.64, 0.36 }, { -2.9, 1.3, 0.2, 0.18 } } do table.insert(list, side(at(ringZ({ { p[4], -0.1 }, { p[4] + 0.07, -0.1 }, { p[4] + 0.07, 0.02 }, { p[4], 0.02 } }, 14), p[1] * q, p[2], p[3]), q)) end
			end
			return join(list)
		end, HOLE, "Flat")
		local crank = s:limb("Crank", CF(-W - 0.74, 10.6, -1.55) * ry(-90), "turn z 8 7 sine 0.6")
		crank:mesh("rolliflip.crank", function()
			return G.join(at(G.extrude(soften({ { -1, 0.5 }, { 1, 0.5 }, { 0.62, -2.4 }, { 0.62, -7.6 }, { 0.75, -8.9 }, { -0.75, -8.9 }, { -0.62, -7.6 }, { -0.62, -2.4 } }, { 0.2, 0.2, 1, 0.6, 0.74, 0.74, 0.6, 1 }, 5), 0.3, { bevel = 0.06 }), 0, 0, 0.42), G.move(G.extrude(G.circle(0.3, 14), 2.6), CF(0, 0.5, 0.42) * ry(90)), at(G.extrude(G.circle(0.5, 16), 1), 0, -8.1, 0.1))
		end, BRIGHT, "Chrome", { at = rz(-26) }) -- hangs down, towards the back. Drawn upright, so the studs follow the arm
		crank:mesh("rolliflip.crankdot", function() return G.join(at(G.extrude(G.circle(0.2, 12), 0.1), 0, -8.1, 0.58), G.move(G.extrude(G.circle(0.325, 14), 0.06), CF(-0.62, 0.5, 0.42) * ry(90)), G.move(G.extrude(G.circle(0.325, 14), 0.06), CF(0.62, 0.5, 0.42) * ry(90))) end, HOLE, "Flat", { at = rz(-26) })

		-- back: table for the light, with small signs
		local back = s:turn(CF(0, 13.7, -8.27) * ry(180))
		back:mesh("rolliflip.table", function()
			local list = { G.frame(G.roundRect(8.5, 7.1, 0.12, 2), G.roundRect(8.36, 6.96, 0.08, 2), 0.05) }
			for i = 0, 4 do table.insert(list, at(G.cube(8.3, 0.06, 0.05), 0, 2.35 - i * 1.16)) end
			local function sun(x, y, r) table.insert(list, at(G.extrude(G.circle(r, 14), 0.05), x, y)); table.insert(list, at(G.spin(G.move(G.cube(0.1, 0.18, 0.05), CF(0, r + 0.2, 0)), 8, "z"), x, y)) end
			local function cloud(x, y) table.insert(list, at(G.join(G.extrude(G.circle(0.26, 12), 0.05), G.move(G.extrude(G.circle(0.2, 10), 0.05), CF(0.34, -0.04, 0)), G.move(G.extrude(G.circle(0.18, 10), 0.05), CF(-0.3, -0.06, 0)), G.move(G.cube(0.7, 0.2, 0.05), CF(0.02, -0.15, 0))), x, y)) end
			sun(-3.1, 1.77, 0.22); sun(-3.55, 0.7, 0.2); cloud(-2.75, 0.62); cloud(-3.1, -0.52)
			table.insert(list, at(G.extrude({ { -0.45, -0.28 }, { 0.45, -0.28 }, { 0.45, 0.05 }, { 0, 0.42 }, { -0.45, 0.05 } }, 0.05), -3.1, -1.72)) -- house
			table.insert(list, at(G.extrude({ { -0.05, 0.36 }, { -0.28, 0.2 }, { -0.36, -0.06 }, { -0.24, -0.3 }, { 0, -0.4 }, { 0.26, -0.32 }, { 0.02, -0.18 }, { -0.08, 0.04 } }, 0.05), -3, -2.88)) -- moon
			for i, row in { "3 5 8 11 16", "500 250 100 50 25", "250 100 50 25 10", "100 50 25 10 5", "50 25 10 5 2", "25 10 5 2 1" } do
				for k, n in string.split(row, " ") do table.insert(list, at(word(n, 0.62, { w = 0.45, t = 0.15, gap = 0.14, d = 0 }), 1.08 + (k - 3) * 1.24, 2.93 - (i - 1) * 1.16, 0.03)) end
			end
			return join(list)
		end, PRINT, "Flat")
	end)

	------------------------------------------------------------------------------------------------
	-- HASSELBLAST: the silver motor camera from the Moon. Film box, body and lens in a row (lens at -X), motor below, orange sticker on top.
	-- The viewer (+Z) sees the side with the name, see side.jpg
	Items.add("hasselblast", { name = "Hasselblast", family = "Cameras", level = "Legendary", yaw = 36 }, function(s)
		local SILVER, EDGE, METAL, CONE = c(158, 153, 145), c(156, 152, 146), c(170, 166, 157), c(156, 154, 148) -- painted sheets, the body below them, bare metal, cone of the lens
		local COAL, HOLE, PRINT, CLOTH = c(43, 40, 39), c(20, 19, 21), c(222, 222, 218), c(150, 146, 136)
		local STICKER = s:check("color", c(186, 90, 38), c(212, 170, 24))
		local BAND = STICKER:Lerp(c(90, 40, 16), 0.34)
		local fromV = CFrame.fromMatrix
		local function at(m, x, y, z) return G.move(m, CF(x, y, z or 0)) end
		local LENS = CF(-4.4, 8.6, 0) * ry(-90) -- looks to -X. Inside: x = towards the side with the name, y = up, z = out of the camera
		local function right(m, x, y, z) return G.move(m, CF(x, y, -(z or 4.15)) * ry(180)) end -- on the other side: drawn for somebody who looks at it
		local function behind(m, z, y, x) return G.move(m, CF(x, y, z) * ry(90)) end -- on the back
		local TOP = fromV(V(8.45, 13.27, 0), V(0, 0, -1), V(-1, 0, 0), V(0, 1, 0)) -- the sticker is read from behind the camera

		-- outline of the film box: big round corners at the back. d = how much smaller
		local function filmbox(d) return soften({ { 3.5 + min(d, 0.12), 4.35 + d }, { 12.3 - d, 4.35 + d }, { 12.3 - d, 13.05 - d }, { 3.5 + min(d, 0.12), 13.05 - d } }, { 0.1, 2 - d, 2 - d, 0.1 }, 6) end
		local MOTOR = { { -4.3, 0 }, { 4.3, 0 }, { 6.2, 0.45 }, { 6.95, 1.3 }, { 6.95, 3.3 }, { 6.3, 3.95 }, { 3.2, 4.4 }, { -4.3, 4.4 } }
		s:mesh("hasselblast.core", function()
			local rows = {}
			for _, q in { { 0.38, -3.96 }, { 0.28, -3.87 }, { 0.28, -3.54 }, { 0.1, -3.48 }, { 0, -3.36 }, { 0, 3.36 }, { 0.1, 3.48 }, { 0.28, 3.54 }, { 0.28, 3.87 }, { 0.38, 3.96 } } do
				local t = {}
				for k, p in filmbox(q[1]) do t[k] = V(p[1], p[2], q[2]) end
				table.insert(rows, t)
			end
			local list = { G.loft(rows), G.move(G.extrude(G.roundRect(7.9, 8.7, 0.6, 4), 7.5, { bevel = 0.15 }), CF(-0.55, 8.7, 0) * ry(90)), G.extrude(soften(MOTOR, { 0.25, 0.4, 0.4, 0.4, 0.4, 0.4, 0.4, 0.1 }, 3), 7.9, { bevel = 0.2 }) }
			table.insert(list, at(G.cube(7.3, 0.4, 7.7), -0.6, 4.5)) -- closes the seam between body and motor
			for _, z in { -3.18, 3.18 } do table.insert(list, at(G.frame(filmbox(-0.2), filmbox(0.12), 0.32, { bevel = 0.1 }), 0, 0, z)) end -- beads around the film box
			table.insert(list, at(slab(1.9, 3.7, 0.3, 0.2, 0.07), -3.35, 2.2, 4.05)); table.insert(list, at(slab(6.9, 2.1, 0.24, 0.1, 0.05), -0.5, 10.6, 4.08)); table.insert(list, right(slab(5.2, 2.2, 0.36, 0.3, 0.08), -1, 2.95)) -- plates at the motor
			table.insert(list, G.move(slab(1.7, 3.4, 0.24, 0.15, 0.05), CF(-4.36, 2.2, 2.4) * ry(-90))) -- hinge plate at the front of the motor
			table.insert(list, right(plateZ({ { 2.3, -0.1 }, { 2.3, 0.2 }, { 2.2, 0.28 }, { 2.05, 0.28 }, { 2.0, 0.2 }, { 0, 0.2 } }, 44), -1.5, 10.1)) -- big round lid
			table.insert(list, right(plateZ({ { 1.62, -0.25 }, { 1.62, 0.2 }, { 1.52, 0.28 }, { 1, 0.28 }, { 0.95, 0.1 }, { 0, 0.1 } }, 36), 5, 1.95)) -- socket
			return join(list)
		end, EDGE, "Smooth", { crease = 32 })

		-- the painted sheets on all sides
		s:mesh("hasselblast.paint", function()
			local list = {}
			local function add(m) table.insert(list, m) end
			local function sheet(x0, x1, y0, y1, r) return soften({ { x0, y0 }, { x1, y0 }, { x1, y1 }, { x0, y1 } }, r, 4) end
			local small = { 0.2, 0.2, 0.2, 0.2 }
			-- side with the name. The big sheets reach a bit over the flat side of the body: a very narrow rest of it would vanish and leave a hole
			add(at(G.extrude(sheet(-4, 3.1, 4.6, 12.6, small), 0.24, { bevel = 0.06 }), 0, 0, 4.03)); add(at(G.extrude(sheet(4, 11.95, 4.6, 12.6, { 0.2, 0.9, 0.9, 0.2 }), 0.24, { bevel = 0.06 }), 0, 0, 4.03))
			add(at(G.extrude(sheet(-2, 4, 0.6, 3.6, small), 0.24, { bevel = 0.06 }), 0, 0, 4.03))
			-- other side, with a second plate that has a step
			add(at(G.extrude(sheet(-4, 3.1, 4.6, 12.6, small), 0.24, { bevel = 0.06 }), 0, 0, -4.03)); add(at(G.extrude(sheet(4, 11.95, 4.6, 12.6, { 0.2, 0.9, 0.9, 0.2 }), 0.24, { bevel = 0.06 }), 0, 0, -4.03))
			add(right(G.extrude(soften({ { -2, 4.6 }, { 4, 4.6 }, { 4, 8.6 }, { 3.55, 8.6 }, { 3.3, 7.85 }, { 2.5, 7.6 }, { -1.1, 7.6 }, { -2, 6.7 } }, { 0.2, 0.2, 0.15, 0.15, 0.5, 0.5, 0.6, 0.6 }, 4), 0.24, { bevel = 0.07 }), 0, 0, 4.23))
			add(at(G.extrude(sheet(-4, 3, 0.6, 1.6, small), 0.24, { bevel = 0.06 }), 0, 0, -4.03))
			-- top, front, sheet around the back
			add(at(G.move(G.extrude(sheet(-4, 3, -3, 3, small), 0.24, { bevel = 0.06 }), rx(-90)), 0, 13.08)); add(at(G.move(G.extrude(sheet(4, 5, -3, 3, { 0.1, 0.1, 0.1, 0.1 }), 0.24, { bevel = 0.05 }), rx(-90)), 0, 13.08))
			add(G.move(G.extrude(sheet(-3, 3, 4.6, 12.6, small), 0.24, { bevel = 0.06 }), CF(-4.33, 0, 0) * ry(-90)))
			add(G.extrude(soften({ { 8.2, 4.2 }, { 12.45, 4.2 }, { 12.45, 13.2 }, { 8.2, 13.2 }, { 8.2, 12.95 }, { 12.2, 12.95 }, { 12.2, 4.45 }, { 8.2, 4.45 } }, { 0.05, 2.08, 2.08, 0.05, 0.05, 1.85, 1.85, 0.05 }, 6), 6, { bevel = 0.11 }))
			return join(list)
		end, SILVER, "Stud")

		-- black: gap, knobs, sight and lever on top, release at the motor, handle at the back
		local function knob(r, h) return G.join(plateZ({ { r, 0 }, { r, h - 0.1 }, { r - 0.1, h }, { r * 0.74, h }, { r * 0.7, h - 0.12 }, { r * 0.64, h - 0.12 }, { r * 0.6, h - 0.02 }, { 0, h - 0.02 } }, 36)) end
		s:mesh("hasselblast.black", function()
			local list = { G.move(G.cube(0.5, 8, 7.3), CF(3.35, 8.7, 0)) }
			local function add(m) table.insert(list, m) end
			add(at(knob(1.5, 0.75), 6.5, 8.6, 4.1)); add(at(G.join(G.move(G.extrude(G.gear(32, 1.42, 1.32), 0.8), CF(0, 0, 0.4)), plateZ({ { 1.32, 0.7 }, { 1.32, 0.86 }, { 1.2, 0.94 }, { 0, 0.94 } }, 32)), 5.4, 1.95, 4))
			add(right(knob(1.4, 0.7), 9.5, 11.1, 4.1)) -- other side
			-- top
			add(at(slab(1.9, 1.3, 3, 0.15, 0.1), 2, 13.75)); add(turned({ { 1.05, 14.2 }, { 1.05, 14.75 }, { 0.98, 14.82 }, { 0.8, 14.82 }, { 0.76, 14.72 }, { 0.56, 14.72 }, { 0.52, 14.82 }, { 0.3, 14.82 }, { 0.26, 14.72 }, { 0, 14.72 } }, 2, 0, 30))
			add(G.extrude(soften({ { 2.6, 13.5 }, { 3.3, 13.5 }, { 3.7, 13.85 }, { 5.15, 13.85 }, { 5.15, 14.15 }, { 3.55, 14.15 }, { 3.15, 13.8 }, { 2.6, 13.8 } }, 0.12, 2), 1.3, { bevel = 0.05 }))
			-- release plate at the front of the motor
			add(G.move(slab(3.9, 3.4, 0.4, 0.12, 0.08), CF(-4.4, 2.2, -1.5) * ry(-90))); for i = -3, 3 do add(G.move(G.cube(3.3, 0.22, 0.16), CF(-4.66, 2.2 + i * 0.42, -1.5) * ry(-90))) end
			-- handle at the back
			add(behind(slab(2.3, 1.3, 0.9, 0.12, 0.1), 0, 9.05, 12.8)); for i = -2, 2 do add(behind(G.cube(2.1, 0.13, 0.14), 0, 9.05 + i * 0.25, 13.28)) end
			for _, z in { -1.36, 1.36 } do add(behind(slab(0.42, 1, 0.9, 0.1, 0.06), z, 8.45, 12.85)) end
			-- below: thread for the tripod, four feet
			add(G.lathe({ { 0.42, 0.08 }, { 0.42, -0.04 }, { 1.04, -0.04 }, { 1.1, 0.02 }, { 1.1, 0.08 } }, { n = 14, closed = true }))
			for _, x in { -3.6, 3.6 } do for _, z in { -3.2, 3.2 } do add(turned({ { 0.3, -0.05 }, { 0.36, 0 }, { 0.36, 0.1 } }, x, z, 12)) end end
			return join(list)
		end, COAL, "Smooth", { crease = 30 })
		s:mesh("hasselblast.labels", function() -- black plates and dials with print on them: plain
			return G.join(at(slab(6, 1.94, 0.24, 0.1, 0.05), -0.5, 10.6, 4.2), at(slab(2.24, 6.3, 0.24, 0.1, 0.05), 10, 8.6, 4.2),
				right(slab(3.16, 2.1, 0.24, 0.1, 0.05), 6.5, 6.6, 4.2), right(slab(1.2, 1.2, 0.24, 0.15, 0.05), 5.5, 11.1, 4.2), -- other side, with the small plate at the end of the strip
				right(plateZ({ { 0.78, 0 }, { 0.78, 0.2 }, { 0.72, 0.26 }, { 0, 0.26 } }, 28), 9.5, 8.1), right(plateZ({ { 0.7, 0 }, { 0.7, 0.2 }, { 0.64, 0.26 }, { 0, 0.26 } }, 28), 9.5, 6.1))
		end, COAL, "Flat", { crease = 30 })

		-- bare metal: screws, rod and wire loop, plug with a chain, hinge, frame at the back
		local PLACES = {}
		for _, p in { { -3.5, 12.1 }, { 2.5, 12.1 }, { -3.5, 5.1 }, { -0.5, 5.1 }, { 2.5, 5.1 }, { 4.5, 12.1 }, { 4.5, 5.1 }, { 8.5, 12.1 }, { 8.5, 5.1 }, { -1.5, 3.1 }, { 3.5, 3.1 }, { -1.5, 1.1 } } do table.insert(PLACES, CF(p[1], p[2], 4.13)) end
		for _, p in { { 2.5, 12.1 }, { 2.5, 5.1 }, { -3.5, 5.1, 4.33 }, { 1.5, 5.1, 4.33 }, { 4.5, 12.1 }, { 4.5, 5.1 }, { 8.5, 5.1 }, { 4.5, 8.1 } } do table.insert(PLACES, CF(p[1], p[2], -(p[3] or 4.13)) * ry(180)) end
		for _, p in { { -3.5, 2.5 }, { -3.5, -2.5 }, { 4.5, 2.5 }, { 4.5, -2.5 } } do table.insert(PLACES, CF(p[1], 13.18, p[2]) * rx(-90)) end
		s:mesh("hasselblast.metal", function()
			local list = { heads(PLACES, 0.36) }
			local function add(m) table.insert(list, m) end
			for _, y in { 1, 2.2, 3.4 } do for _, x in { -4, -2.7 } do add(at(G.extrude(G.circle(0.17, 10), 0.12), x, y, 4.24)) end end
			for _, x in { -3.74, 2.74 } do for _, y in { 10, 11.2 } do add(at(G.extrude(G.circle(0.15, 10), 0.1), x, y, 4.22)) end end
			for _, y in { 1, 3.4 } do add(G.move(G.extrude(G.circle(0.22, 12), 0.12, { bevel = 0.03 }), CF(-4.5, y, 2.4) * ry(-90))) end
			for i = 0, 2 do add(turned({ { 0, 0.6 + i * 1.15 }, { 0.24, 0.6 + i * 1.15 }, { 0.24, 1.6 + i * 1.15 }, { 0, 1.6 + i * 1.15 } }, -4.5, 3.6, 10)) end
			-- back: frame, rod, loop
			add(behind(G.frame(G.roundRect(4.1, 3.9, 0.55, 4), G.roundRect(3.6, 3.4, 0.35, 4), 0.26, { bevel = 0.08 }), 0, 7.95, 12.5))
			add(G.move(G.lathe({ { 0, -1.95 }, { 0.26, -1.95 }, { 0.26, -1.7 }, { 0.14, -1.68 }, { 0.14, 1.68 }, { 0.26, 1.7 }, { 0.26, 1.95 }, { 0, 1.95 } }, { n = 12 }), CF(13.1, 8.25, 0) * rx(90)))
			add(G.tube({ V(13.1, 8.25, 1.1), V(13.2, 7.7, 1.18), V(13.3, 7, 1.15), V(13.34, 6.62, 0.86), V(13.35, 6.5, 0), V(13.34, 6.62, -0.86), V(13.3, 7, -1.15), V(13.2, 7.7, -1.18), V(13.1, 8.25, -1.1) }, 0.1, { n = 7 }))
			-- plug and chain at the motor, bolt at the front, round heads of the knobs
			add(right(plateZ({ { 0.78, 0 }, { 0.78, 0.5 }, { 0.7, 0.58 }, { 0.42, 0.58 }, { 0.42, 1 }, { 0.36, 1.08 }, { 0, 1.08 } }, 24), 5, 1.95)); add(right(plateZ({ { 0.5, 0 }, { 0.5, 0.5 }, { 0.42, 0.58 }, { 0, 0.58 } }, 20), 2.2, 2.9, 4.3))
			for i = 1, 8 do local k = i / 9; add(right(G.lathe({ { 0, -0.15 }, { 0.13, -0.08 }, { 0.13, 0.08 }, { 0, 0.15 } }, { n = 6 }), lerp(4.5, 2.2, k), lerp(2.1, 2.9, k) - 1.1 * k * (1 - k) * 2, 4.62)) end
			add(G.move(plateZ({ { 0.62, 0 }, { 0.62, 0.2 }, { 0.5, 0.3 }, { 0.44, 0.2 }, { 0.32, 0.2 }, { 0.26, 0.4 }, { 0, 0.4 } }, 20), LENS * CF(2.95, -3.35, 0)))
			return join(list)
		end, METAL, "Chrome")

		-- white print and raised letters. All sides in one shape, so the studs next to the black plates stay
		local label = s:check("label", "HASSELBLAST", "HASELBLAST")
		s:mesh(label == "HASSELBLAST" and "hasselblast.name" or "hasselblast.name.fake", function()
			local list = { at(word(label, 0.92, { w = 0.62, t = 0.19, gap = 0.2, d = 0.12, fit = 5.4 }), -0.5, 10.96, 4.34), at(word("MOON CAMERA", 0.5, { w = 0.7, t = 0.21, gap = 0.28, d = 0.1, fit = 3.9 }), -0.5, 10.06, 4.34) }
			local function add(m) table.insert(list, m) end
			for _, x in { -1, 1 } do add(at(G.cube(0.5, 0.1, 0.1), -0.5 + x * 2.4, 10.06, 4.34)) end
			-- plate at the film box, written upwards
			local up = CF(10, 8.6, 4.34) * rz(90)
			add(G.move(word("MOON FILM", 0.8, { w = 0.66, t = 0.19, gap = 0.22, d = 0.1, fit = 5.3 }), up * CF(0, 0.2, 0))); add(G.move(word("NO 42 - 160", 0.4, { w = 0.66, t = 0.18, gap = 0.26, d = 0.1, fit = 4 }), up * CF(-0.55, -0.68, 0))); add(G.move(G.cube(5.3, 0.08, 0.1), up * CF(0, 0.86, 0)))
			add(at(word("160", 0.52, { d = 0.1 }), 6.5, 8.6, 4.85))
			-- other side
			add(right(word("160", 0.46, { d = 0.1 }), 9.5, 11.1, 4.8)); add(right(word("160 PHOTOS", 0.6, { w = 0.62, t = 0.2, gap = 0.24, d = 0.1, fit = 2.75 }), 6.5, 7.02, 4.34)); add(right(word("TO THE MOON", 0.44, { w = 0.62, t = 0.2, gap = 0.26, d = 0.1, fit = 2.6 }), 6.5, 6.16, 4.34))
			for i = 1, 9 do add(right(G.move(G.extrude(G.circle(0.07, 8), 0.06), rz(-36 * i) * CF(0, 0.6, 0)), 9.5, 8.1, 4.42)) end
			add(right(word("41", 0.36, { d = 0.06 }), 9.5, 6, 4.42)); add(right(G.extrude({ { -0.14, 0.2 }, { 0.14, 0.2 }, { 0, 0 } }, 0.06), 9.5, 6.4, 4.42))
			add(right(word("M", 0.62, { d = 0.1 }), 5.5, 11.1, 4.34))
			-- band on top
			add(G.move(word("MOON FILM", 0.62, { w = 0.72, t = 0.21, gap = 0.24, d = 0.08, fit = 4.6 }), TOP * CF(0, 2.65, 0.04)))
			return join(list)
		end, PRINT, "Flat")
		s:mesh("hasselblast.motorword", function() return right(word("MOTOR", 0.98, { w = 0.78, t = 0.2, gap = 0.24, d = 0.06, fit = 3.7 }), -1.45, 3.05, 4.33) end, HOLE, "Flat") -- a shape of its own: no studs behind it
		s:mesh("hasselblast.slots", function() -- dark slots of the screws, holes, marks
			local list = { slots(PLACES, 0.36), at(G.move(G.cube(1.5, 0.26, 0.06), rz(28)), 5.4, 1.95, 4.95), G.move(G.extrude(G.circle(0.24, 14), 0.04, { up = true }), CF(4.72, 14.16, 0)) }
			for _, a in { 0, 90 } do table.insert(list, right(G.move(G.cube(0.5, 0.1, 0.05), rz(a + 20)), 5, 1.95, 5.24)) end
			table.insert(list, right(ringZ({ { 2.24, -0.1 }, { 2.38, -0.1 }, { 2.38, 0.05 }, { 2.24, 0.05 } }, 44), -1.5, 10.1)); table.insert(list, right(ringZ({ { 1.96, 0.1 }, { 2.05, 0.1 }, { 2.05, 0.23 }, { 1.96, 0.23 } }, 36), -1.5, 10.1))
			table.insert(list, right(line({ { -2.04, 4.7 }, { -2.04, 6.5 }, { -1.82, 7.05 }, { -1.4, 7.5 }, { -0.95, 7.64 }, { 2.5, 7.64 }, { 3.05, 7.78 }, { 3.35, 8.1 }, { 3.5, 8.6 } }, 0.1, 0.08), 0, 0, 4.15))
			return join(list)
		end, HOLE, "Flat")

		-- worn edges: the paint is off, dark metal below. { where, width, height, turn }
		s:mesh("hasselblast.wear", function()
			local list = {}
			for i, q in { { CF(-2.9, 4.47, 3.96), 1.5, 1, 0 }, { CF(1.5, 4.47, 3.96), 1.1, 0.9, 180 }, { CF(3.08, 11.4, 3.96), 1.7, 0.9, 90 }, { CF(3.08, 6.3, 3.96), 0.9, 0.9, -90 }, { CF(3.82, 12, 3.97), 1.3, 1, 90 }, { CF(3.82, 5.6, 3.97), 0.9, 0.9, -90 }, { CF(-4.13, 9.6, 3.96), 1.2, 0.8, 90 },
				{ CF(-2.2, 12.874, 3.724) * rx(-45), 1.6, 1.3, 0 }, { CF(2.2, 12.874, 3.724) * rx(-45), 1.7, 1.5, 180 }, { CF(0.4, 12.874, -3.724) * rx(-135), 1.5, 1.4, 0 }, { CF(2.4, 12.874, -3.724) * rx(-135), 1.3, 1.6, 180 },
				{ CF(3.08, 11.7, -3.96) * ry(180), 1.6, 1, 90 }, { CF(3.82, 11.2, -3.97) * ry(180), 1.4, 1, -90 }, { CF(3.08, 5.8, -3.96) * ry(180), 1, 0.9, 90 }, { CF(-1.5, 4.47, -3.96) * ry(180), 1.4, 0.9, 0 }, { CF(1, 1.78, -4.33) * ry(180), 1.3, 0.7, 180 },
				{ CF(0.5, 0.32, 3.96), 1.5, 0.9, 0 }, { CF(-0.8, 0.32, -3.96) * ry(180), 1.3, 0.9, 180 } } do
				local chip = i % 2 == 0 and { { -0.5, 0 }, { -0.38, 0.07 }, { -0.1, 0.03 }, { 0.02, 0.1 }, { 0.12, 0.03 }, { 0.5, 0 }, { 0.1, -0.03 }, { -0.3, -0.04 } } or { { -0.5, 0 }, { -0.1, 0.03 }, { 0.16, 0.03 }, { 0.26, 0.11 }, { 0.36, 0.05 }, { 0.5, 0 }, { 0.3, -0.05 }, { -0.2, -0.02 } }
				table.insert(list, G.move(G.scale(G.extrude(chip, 0.05), q[2] * 1.5, q[3], 1), q[1] * rz(q[4])))
			end
			-- long scratches
			for _, q in { { CF(-2.6, 6.2, 4.155), 1.6, 34 }, { CF(1.6, 8.6, 4.155), 1.2, -58 }, { CF(8.6, 6.1, 4.155), 1.5, 24 }, { CF(1, 2.7, 4.155), 1.3, -18 }, { CF(7.3, 9, -4.155), 1.6, 40 }, { CF(0.6, 11.7, -4.155), 1.2, -30 } } do table.insert(list, G.move(G.extrude({ { -0.5 * q[2], 0 }, { 0, 0.035 }, { 0.5 * q[2], 0 }, { 0.1, -0.035 } }, 0.03), q[1] * rz(q[3]))) end
			return join(list)
		end, c(78, 75, 73), "Flat")

		-- cloth: patches at both sides, strip at the knob
		s:mesh("hasselblast.cloth", function()
			return G.join(at(slab(3, 2, 0.2, 0.08, 0.05), -0.5, 7.6, 4.22), right(G.move(G.extrude({ { -1.3, -1 }, { 0.6, -1.3 }, { 1.3, -0.6 }, { 1.3, 1.3 }, { -1.3, 1.3 } }, 0.24, { bevel = 0.05 }), rz(-4)), -1.5, 10.1, 4.45),
				right(G.move(G.extrude({ { -1.25, -0.74 }, { 1.25, -0.74 }, { 1.25, -0.5 }, { -1.25, 0.06 } }, 1, { bevel = 0.03 }), rx(90)), 7.3, 11.1, 4.9)) -- from the top of the knob down to the small plate, solid: no gap to look into
		end, c(174, 167, 148), "Stud")

		-- orange stickers: on top with the sun and the arrows, two small ones at the back. Plain, they are printed pictures
		s:mesh("hasselblast.sticker", function() return G.join(G.move(slab(6, 4.2, 0.14, 0.15, 0.03), TOP * CF(0, -0.1, -0.07)), behind(slab(2.3, 1.3, 0.2, 0.12, 0.04), 1, 10.75, 12.46), behind(slab(3.4, 1, 0.2, 0.12, 0.04), 0, 5.4, 12.46), G.move(G.extrude(G.circle(0.12, 10), 0.06), TOP * CF(2.3, 1.36, 0.05))) end, STICKER, "Glossy")
		s:mesh("hasselblast.band", function() return G.move(slab(6, 1.16, 0.14, 0.1, 0.03), TOP * CF(0, 2.64, -0.06)) end, BAND, "Flat")
		local arrows = s:check("count", 4, 3)
		s:mesh(arrows == 4 and "hasselblast.arrows" or "hasselblast.arrows.fake", function()
			local list = {}
			local function add(m, u, v) table.insert(list, G.move(m, TOP * CF(u, v, 0.03))) end
			for i, q in { { 118, 2.05 }, { 62, 2.05 }, { 189, 2.35 }, { 351, 2.35 } } do if i <= arrows then
				table.insert(list, G.move(G.extrude({ { 0.12, 0.1 }, { 0.12, -0.1 }, { q[2] - 0.55, -0.1 }, { q[2] - 0.55, -0.34 }, { q[2], 0 }, { q[2] - 0.55, 0.34 }, { q[2] - 0.55, 0.1 } }, 0.06), TOP * CF(0, 0, 0.03) * rz(q[1])))
			end end
			add(line(G.arc(0, 0, 0.75, 66, 114, 8), 0.12, 0.06), 0, 0)
			add(G.frame(G.circle(0.4, 18), G.circle(0.26, 18), 0.06), 0, -0.95); add(G.spin(G.move(G.cube(0.11, 0.24, 0.06), CF(0, 0.58, 0)), 8, "z"), 0, -0.95)
			for i, w in { 1.1, 0.7, 1.5, 0.9 } do add(G.cube(w, 0.13, 0.06), ({ -2.15, -1.05, 0.35, 1.85 })[i], -1.8) end
			-- small rocket, moon
			add(G.extrude({ { 0, 0.85 }, { 0.17, 0.6 }, { 0.25, 0.25 }, { 0.23, -0.15 }, { 0.46, -0.42 }, { 0.46, -0.72 }, { 0.16, -0.5 }, { -0.16, -0.5 }, { -0.46, -0.72 }, { -0.46, -0.42 }, { -0.23, -0.15 }, { -0.25, 0.25 }, { -0.17, 0.6 } }, 0.06), 2.3, 1.1)
			add(G.extrude({ { -0.13, -0.6 }, { 0.13, -0.6 }, { 0, -0.98 } }, 0.06), 2.3, 1.1)
			add(G.extrude({ { 0.1, 0.45 }, { -0.22, 0.34 }, { -0.4, 0.05 }, { -0.34, -0.26 }, { -0.08, -0.45 }, { 0.26, -0.4 }, { 0, -0.2 }, { -0.1, 0.05 }, { -0.04, 0.28 } }, 0.06), -2.2, 1.05)
			table.insert(list, behind(word("MOON 1", 0.5, { d = 0.06, fit = 1.8 }), 1, 10.75, 12.58))
			return join(list)
		end, c(54, 26, 16), "Flat")

		-- lens
		local lens = s:turn(LENS)
		lens:mesh("hasselblast.barrel", function() return ringZ({ { 2.4, -0.1 }, { 3.55, -0.1 }, { 3.55, 0.5 }, { 3.42, 0.66 }, { 2.8, 0.66 }, { 2.8, 3 }, { 2.4, 3 } }, 48) end, COAL, "Smooth")
		lens:mesh("hasselblast.funnel", function() return ringZ({ { 2.15, 6 }, { 2.9, 6 }, { 2.9, 7.4 }, { 3.52, 7.4 }, { 3.54, 7.48 }, { 3.54, 7.92 }, { 3.46, 8 }, { 3.24, 8 }, { 3.12, 7.72 }, { 2.32, 6.76 }, { 2.15, 6.6 } }, 48) end, COAL, "Flat") -- around the glass, with the white dashes
		lens:mesh("hasselblast.cone", function() return ringZ({ { 2.5, 2.94 }, { 2.84, 2.94 }, { 2.9, 3.06 }, { 3.02, 4.4 }, { 3.4, 7.2 }, { 3.4, 7.44 }, { 3.08, 7.44 } }, 48) end, CONE, "Chrome")
		lens:mesh("hasselblast.rim", function() return ringZ({ { 3.32, 7.94 }, { 3.5, 7.9 }, { 3.46, 8.04 }, { 3.3, 8.05 } }, 48) end, METAL, "Chrome")
		local ring = lens:limb("Ring", CF(), "turn z 30 8 hold")
		local LEVER = fromV(V(), V(0, 0, 1), V(1, 0, 0), V(0, 1, 0)) -- drawn: x = along the lens, y = away from its middle
		ring:mesh("hasselblast.ring", function()
			local list = { ringZ({ { 2.6, 0.74 }, { 3.2, 0.74 }, { 3.2, 1.3 }, { 3.08, 1.36 }, { 3.08, 2.12 }, { 3.2, 2.18 }, { 3.2, 2.8 }, { 3.1, 2.92 }, { 2.6, 2.92 } }, 48), G.spin(G.move(G.cube(0.3, 0.24, 0.52), CF(0, 3.24, 1.02)), 36, "z") }
			for _, q in { { 74, 2.2 }, { -106, 1.1 } } do table.insert(list, G.move(G.join(G.extrude(soften({ { -0.65, 0 }, { 0.6, 0 }, { 0.72, 0.5 }, { 1.35, 1.2 }, { 0.6, 1.85 }, { 0, 0.85 } }, { 0.05, 0.05, 0.35, 0.05, 0.05, 0.5 }, 3), 0.4, { bevel = 0.07 }), at(G.extrude(G.circle(0.6, 20), 0.46, { bevel = 0.1 }), 1.05, 1.62)), rz(q[1]) * CF(2.9, 0, q[2]) * LEVER)) end
			return join(list)
		end, COAL, "Smooth", { crease = 30 })
		local function around(str, h, a, r, z) return G.move(word(str, h, { w = 0.66, t = 0.2, gap = 0.22, d = 0 }), rz(a) * fromV(V(r + 0.03, 0, z), V(0, 1, 0), V(0, 0, 1), V(1, 0, 0))) end
		ring:mesh("hasselblast.numbers", function()
			local list = {}
			for i, w in { "5", "8", "11", "16", "22", "32", "45" } do table.insert(list, around(w, 0.5, -78 + i * 17, 3.09, 1.74)) end
			for i, w in { "B", "1", "2", "4", "8", "15", "30" } do table.insert(list, around(w, 0.4, -80 + i * 17, 3.21, 2.5)) end
			return join(list)
		end, PRINT, "Flat")
		lens:mesh("hasselblast.red", function() local list = {}; for _, a in { 8, 188 } do local t = G.arc(0, 0, 3.02, a - 20, a + 20, 10); for _, p in G.arc(0, 0, 2.7, a + 20, a - 20, 10) do t[#t + 1] = p end; table.insert(list, at(G.extrude(t, 0.24), 0, 0, 3.09)) end; return join(list) end, c(190, 34, 28), "Flat")
		lens:mesh("hasselblast.marks", function() -- black arrow painted on the silver cone, on both sides: u = around the cone, z = along the lens
			local list = {}
			local function stroke(u0, z0, u1, z1, w, side, n)
				local m, l = { v = {}, f = {} }, sqrt((u1 - u0) ^ 2 + (z1 - z0) ^ 2)
				local nu, nz = -(z1 - z0) / l * w / 2, (u1 - u0) / l * w / 2
				n = n or 5
				for i = 0, n do for _, q in { -1, 1 } do
					local u, z = lerp(u0, u1, i / n) + q * nu, lerp(z0, z1, i / n) + q * nz
					local r, a = (z < 4.4 and lerp(2.9, 3.02, (z - 3.06) / 1.34) or lerp(3.02, 3.4, (z - 4.4) / 2.8)) + 0.025, u / 3.2 + side
					table.insert(m.v, V(cos(a) * r, sin(a) * r, z))
				end end
				for i = 0, n - 1 do local k = i * 2; table.insert(m.f, { k + 1, k + 3, k + 4 }); table.insert(m.f, { k + 1, k + 4, k + 2 }) end
				table.insert(list, m)
			end
			stroke(-3.2 * pi, 6.4, 3.2 * pi, 6.4, 0.05, 0, 48) -- edge of the front part
			for _, side in { 0, pi } do stroke(0, 3.9, 0, 7.05, 0.17, side); stroke(0, 3.95, 0.95, 5.6, 0.17, side); stroke(0, 3.95, -0.95, 5.6, 0.17, side) end
			return join(list)
		end, HOLE, "Flat")
		lens:mesh("hasselblast.dashes", function() local list = {}; for i = 0, 47 do if i % 12 < 8 then table.insert(list, G.move(line({ { 0, i % 4 == 0 and -0.17 or -0.12 }, { 0, i % 4 == 0 and 0.17 or 0.12 } }, 0.09, 0), rz(i * 7.5) * CF(0, 2.86, 7.44) * rx(50))) end end; return join(list) end, PRINT, "Flat")
		-- glass: dark violet blue with five thin crosses on it
		local R = 2.2
		local function z(x, y) return 6.1 + max(0.9 * sqrt(max(0, 1 - (x * x + y * y) / (R * R))), 0.63 + 0.31 * sqrt(max(0, 1 - ((x - 0.05 * R) ^ 2 + (y + 0.06 * R) ^ 2) / (0.68 * R) ^ 2))) end
		local function dome(cf, w, h, d, color) lens:mesh("cameras.dome", glassdome, color, "Glossy", { at = cf * rx(90), size = V(w, h, d) / 5 }) end
		dome(CF(0, 0, 6.1), R * 2, 0.9, R * 2, c(23, 22, 37)); dome(CF(0.05 * R, -0.06 * R, 6.73), R * 1.36, 0.31, R * 1.36, c(33, 30, 60)); dome(CF(0.15 * R, -0.14 * R, 6.95), R * 0.5, 0.11, R * 0.5, c(46, 42, 88))
		if s:check("seams", true, false) then
			lens:mesh("hasselblast.crosses", function()
				local list = {}
				for _, p in { { 0, 0 }, { 0.92, 0.92 }, { -0.92, 0.92 }, { 0.92, -0.92 }, { -0.92, -0.92 } } do
					local x, y, e = p[1], p[2], 0.05
					local X, Y = V(2 * e, 0, z(x + e, y) - z(x - e, y)).Unit, V(0, 2 * e, z(x, y + e) - z(x, y - e)).Unit
					local f = fromV(V(x, y, z(x, y) + (x == 0 and 0.06 or 0.02)), X, Y, X:Cross(Y))
					table.insert(list, G.move(G.join(G.cube(0.74, 0.075, 0.05), G.cube(0.075, 0.74, 0.05)), f))
				end
				return join(list)
			end, c(178, 184, 204), "Flat")
		end
		local glint = lens:limb("Glint", CF(), "glow 1.4 8 pulse 0.83")
		glint:mesh("cameras.dome", glassdome, c(148, 156, 176), "Glossy", { at = CF(-R * 0.36, R * 0.71, 6.1 + 0.9 * sqrt(1 - 0.8 ^ 2)) * rz(27) * rx(-36) * rx(90), size = V(R * 0.44, 0.08, R * 0.17) / 5 })

		-- small movements: cloth strip at the back, counter dial
		local strip = s:limb("Cloth", CF(13.35, 6.5, 0), "turn z 9 4 sine")
		strip:mesh("hasselblast.strip", function() -- folded over the wire loop
			local path, rows = { { -0.24, -1.5 }, { -0.2, -0.4 }, { -0.16, 0.06 }, { 0, 0.18 }, { 0.16, 0.06 }, { 0.2, -0.4 }, { 0.12, -1.2 }, { 0.14, -2.1 }, { 0.24, -3 } }, {}
			for k, p in path do
				local a, b = path[max(k - 1, 1)], path[min(k + 1, #path)]
				local u = V(a[2] - b[2], b[1] - a[1], 0).Unit * 0.06
				rows[k] = { V(p[1] - u.X, p[2] - u.Y, -1), V(p[1] + u.X, p[2] + u.Y, -1), V(p[1] + u.X, p[2] + u.Y, 1), V(p[1] - u.X, p[2] - u.Y, 1) }
			end
			return G.loft(rows)
		end, CLOTH, "Stud", { crease = 60 })
		local dial = s:limb("Dial", CF(9.5, 8.1, -4.42) * ry(180), "tick z 10 40")
		dial:mesh("hasselblast.hand", function() return G.extrude({ { -0.08, -0.2 }, { 0.08, -0.2 }, { 0.08, 0.3 }, { 0, 0.44 }, { -0.08, 0.3 } }, 0.08) end, c(206, 60, 40), "Flat")
	end)
end
