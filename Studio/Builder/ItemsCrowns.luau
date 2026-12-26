--[[
	REAL OR FAKE - collectibles: crowns, after photos of the real pieces (References/Item Photos, brief.md in each folder)
	Loaded by Collection.luau: require(...)(Items). How it works: HOW TO BUILD ITEMS.md

	A crown is a ring full of small things. The easy way: draw every piece FLAT, x = along the ring, y = up, z = out of the wall, give it its tones and
	let tint() bend it onto the ring (ringAt) or onto the round cap (capAt). Angles: 0 = front, 90 = right, seen from the front.
	Gold is not one color: gold(0) is the dark in a groove, gold(1) the brightest edge, and mirror(n) knows how much light a surface catches.
]]
return function(Items: any)
	local V, CF, rx, ry, rz, c, G = Items.V, Items.CF, Items.rx, Items.ry, Items.rz, Items.c, Items.G
	local rad, deg, sin, cos, atan2, pi, abs, sqrt, min, max, floor, clamp = math.rad, math.deg, math.sin, math.cos, math.atan2, math.pi, math.abs, math.sqrt, math.min, math.max, math.floor, math.clamp
	local ALL = c(255, 255, 255) -- for parts whose shape brings its own colors
	local GOLD, DEEP, SHADE = c(204, 144, 34), c(136, 88, 16), c(70, 42, 8) -- gold in one tone: normal, dark, shadow
	local PEARL, NIGHT = c(232, 224, 208), c(20, 21, 26)
	local SERIF = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold) -- the letters on all name plates

	---------------------------------------------------------------- tools
	local plain = false -- true while the light shelf copy is drawn (Bake.luau): then small things get simpler. Every item sets it first: plain = s.rec ~= nil
	local function few(n, least) return plain and least or n end
	local function at(r, a, y) return ry(a) * CF(0, y or 0, r) end
	local function on(r, a, y) local q = rad(a); return V(sin(q) * r, y or 0, cos(q) * r) end

	-- places for tint: they bend a flat drawing. ringAt = around a ring, lean(y) = how much further out it stands at this height
	local function ringAt(r, lean) return function(p) return CFrame.Angles(0, p.X / r, 0) * CF(0, p.Y, r + p.Z + (lean and lean(p.Y) or 0)) end end
	-- capAt = onto a round cap, y = the way up along the cap. line, L from path()
	local function capAt(line, L)
		return function(p)
			local t = clamp(p.Y / L, 0, 1)
			local r, y = line(t)
			local r1, y1 = line(max(t - 0.01, 0))
			local r2, y2 = line(min(t + 0.01, 1))
			local k = 1 / sqrt((r2 - r1) ^ 2 + (y2 - y1) ^ 2)
			local dr, dy = (r2 - r1) * k, (y2 - y1) * k
			return CFrame.Angles(0, p.X / max(r, 1), 0) * CFrame.fromMatrix(V(0, y - dr * p.Z, r + dy * p.Z), Vector3.xAxis, V(0, dy, dr), V(0, -dr, dy))
		end
	end
	local function carry(m, cf) -- G.move that also takes the tones along
		local r = G.move(m, cf)
		if m.raw then
			r.raw, r.c, r.n = true, m.c, {}
			for i, q in m.n do r.n[i] = { cf:VectorToWorldSpace(q[1]), cf:VectorToWorldSpace(q[2]), cf:VectorToWorldSpace(q[3]) } end
		end
		return r
	end
	local function bent(m, place) local v = {}; for i, p in m.v do v[i] = place(p).Position end; return { v = v, f = m.f } end -- bends a drawing without tones
	local function wrap(m, r, lean) return bent(m, ringAt(r, lean)) end
	-- a smooth line through points { r, y }: gives back a function(t) from 0 to 1 -> r, y. Even steps along the line
	local function path(pts)
		local P = {}
		for i = 1, #pts - 1 do
			local a, b, q, d = pts[max(i - 1, 1)], pts[i], pts[i + 1], pts[min(i + 2, #pts)]
			for k = 0, 9 do
				local t = k / 10
				local t2, t3 = t * t, t * t * t
				local function f(j) return 0.5 * (2 * b[j] + (q[j] - a[j]) * t + (2 * a[j] - 5 * b[j] + 4 * q[j] - d[j]) * t2 + (3 * b[j] - a[j] - 3 * q[j] + d[j]) * t3) end
				table.insert(P, { f(1), f(2) })
			end
		end
		table.insert(P, pts[#pts])
		local L = { 0 }
		for i = 2, #P do L[i] = L[i - 1] + sqrt((P[i][1] - P[i - 1][1]) ^ 2 + (P[i][2] - P[i - 1][2]) ^ 2) end
		return function(t)
			local want = clamp(t, 0, 1) * L[#L]
			local i = 1
			while i < #L - 1 and L[i + 1] < want do i += 1 end
			local k = (want - L[i]) / max(L[i + 1] - L[i], 1e-6)
			return P[i][1] + (P[i + 1][1] - P[i][1]) * k, P[i][2] + (P[i + 1][2] - P[i][2]) * k
		end, L[#L]
	end
	-- a round body from such a line
	local function turned(fn, n, rows, change)
		local list = {}
		for i = 0, rows do
			local r, y = fn(i / rows)
			local row = {}
			for k = 1, n do local a = 360 * (k - 1) / n; local q = change and change(a, i / rows) or 1; row[k] = on(max(r, 0.01) * q, a, y) end
			list[i + 1] = row
		end
		return G.loft(list)
	end

	-- PAINTED SHAPES. ramp = a row of colors, k from 0 to 1
	local function ramp(stops)
		return function(k)
			k = floor(clamp(k, 0, 1) * 24 + 0.5) / 24 -- few different tones are enough
			local i = 2
			while i < #stops and stops[i][1] < k do i += 1 end
			local a, b = stops[i - 1], stops[i]
			return a[2]:Lerp(b[2], clamp((k - a[1]) / (b[1] - a[1]), 0, 1))
		end
	end
	local gold = ramp({ { 0, c(52, 28, 0) }, { 0.3, c(114, 71, 2) }, { 0.62, c(174, 113, 9) }, { 0.86, c(214, 155, 34) }, { 1, c(244, 200, 98) } })
	-- how much light polished metal mirrors, 0 to 1: bright above, dark below. n = where the surface looks, x along the ring, y up, z out of the wall
	local function mirror(n) return clamp(0.52 + 0.56 * n.Y + 0.1 * n.X, 0.03, 1) end
	local function gilt(k, more, rough) return function(i, _, n) return gold(mirror(n) * (k or 1) + (more or 0) + (rough or 0) * sin(i * 7.3)) end end -- gold paint for tint. k = how bright, rough = beaten metal, every triangle a bit different
	local function facing(p, n) local q = atan2(p.X, p.Z); return V(n.X * cos(q) - n.Z * sin(q), n.Y, n.X * sin(q) + n.Z * cos(q)) end -- the same direction for things that were not drawn flat: seen from the middle of the crown
	local function giltRing(k, more) return function(_, p, n) return gold(mirror(facing(p, n)) * (k or 1) + (more or 0)) end end
	-- a polished stone: dark where one looks into it, lighter at the lower edge where the light comes out again
	local function jewel(dark, light) return function(_, _, n) local k = clamp(0.36 - 0.72 * n.Y + 0.3 * (1 - n.Z), 0, 1); return typeof(dark) == "Color3" and dark:Lerp(light, k * k) or dark + (light - dark) * k * k end end
	--[=[ several drawings as ONE shape with colors. list = { { mesh, tone, crease, place }, ... }
		tone = 0..1, a Color3, or function(number of the triangle, its middle, its direction) -> one of these. The color of the part is multiplied with it
		place = CFrame or one of the bending functions above. The tones are found BEFORE the drawing is bent. A mesh may also be such a painted shape already.
		Flat drawings without a back look towards +Z: with a bending function that is always understood, without one write mesh.open = true ]=]
	local function tint(list, crease)
		local out = { v = {}, f = {}, n = {}, c = {}, raw = true }
		for _, q in list do
			local m, tone, place, v, f, corner = q[1], q[2] or 1, q[4], nil, nil, nil
			if m.raw then v, f, corner = m.v, m.f, m.n else
				local far = (m.open or type(place) == "function") and V(0, 0, 80) or V(0, 0, 0) -- the kit finds out what is outside by the volume. Far in front that works for open drawings too
				v, f, corner = require(script.Parent.Shapes).prepare(G.move(m, CF(far)), q[3] or crease or 40)
				for i, p in v do v[i] = p - far end
			end
			local first, turn = #out.v, {}
			for i, p in v do
				if place then
					turn[i] = type(place) == "function" and place(p) or place
					p = type(place) == "function" and turn[i].Position or place * p
				end
				table.insert(out.v, p)
			end
			for i, t in f do
				local a, b, d = v[t[1]], v[t[2]], v[t[3]]
				local k = m.raw and m.c[i] or tone
				if type(k) == "function" then k = k(i, (a + b + d) / 3, (b - a):Cross(d - a).Unit) end
				local n = corner[i]
				if place then n = { turn[t[1]]:VectorToWorldSpace(n[1]), turn[t[2]]:VectorToWorldSpace(n[2]), turn[t[3]]:VectorToWorldSpace(n[3]) } end
				table.insert(out.f, { t[1] + first, t[2] + first, t[3] + first }); table.insert(out.n, n)
				table.insert(out.c, typeof(k) == "Color3" and k or Color3.new(k, k, k))
			end
		end
		return out
	end

	-- PIECES, all drawn flat: they lie on z = 0 and look towards +Z, their backs are open
	-- rows = { { size, height, rag }, ... } from the outside to the inside. rag = every second point is this much lower. w, h = width and height. top = height of the point in the middle, nothing = a hole
	local function heap(w, h, rows, n, top, wobble)
		local m = { v = {}, f = {} }
		for _, q in rows do for k = 1, n do
			local a = 2 * pi * (k - 0.5) / n
			local e = q[1] * (wobble and 1 + wobble * (sin(3 * a + 1) + 0.8 * sin(5 * a)) or 1)
			table.insert(m.v, V(cos(a) * w / 2 * e, sin(a) * h / 2 * e, q[2] * (1 - (q[3] and k % 2 * q[3] or 0))))
		end end
		for i = 0, #rows - 2 do for k = 1, n do
			local j = k % n + 1
			table.insert(m.f, { i * n + k, i * n + j, (i + 1) * n + j }); table.insert(m.f, { i * n + k, (i + 1) * n + j, (i + 1) * n + k })
		end end
		if top then
			table.insert(m.v, V(0, 0, top))
			local last = (#rows - 1) * n
			for k = 1, n do table.insert(m.f, { last + k, last + k % n + 1, #m.v }) end
		end
		return m
	end
	local function pearl(d, h, n) n = few(n or 7, 5); return heap(d, d, plain and { { 1, 0 }, { 0.72, h * 0.72 } } or { { 0.76, 0 }, { 1, h * 0.38 }, { 0.78, h * 0.78 } }, n, h) end -- a big round pearl: a ball that touches the ground, crease 180
	local function lustre(dim, lit) return function(_, _, n) return dim:Lerp(lit, clamp(0.46 + 0.56 * n.Y + 0.12 * n.Z, 0, 1)) end end -- its light: bright above, below the gold shines back
	local function drop(d, h, n) return heap(d, d, { { 1, 0 }, { 0.76, h * 0.7 } }, n or 6, h) end -- the same with fewer triangles, for tiny balls
	local function pea(d, h, n) return heap(d, d, { { 1, 0 } }, few(n or 8, 5), h) end -- a round pearl out of only n triangles, needs crease 180: then the light makes it round
	local function cabochon(w, h, d, n) return heap(w, h, plain and { { 1, 0 }, { 0.7, d * 0.7 } } or { { 1, 0 }, { 0.93, d * 0.42 }, { 0.66, d * 0.8 } }, few(n or 12, 7), d) end -- a smooth oval stone
	-- the gold setting of a stone: a broad bowl beaten out of sheet, in the middle a collar that holds the stone. hole = share of the width that is left for the stone
	local function setting(w, h, d, hole, n)
		hole = hole or 0.6
		local rows = plain and { { 1, 0 }, { 0.92, d }, { hole, d * 0.55 } }
			or { { 1, 0 }, { 0.98, d * 0.6 }, { 0.89, d * 0.94 }, { hole + 0.08, d * 0.46 }, { hole + 0.05, d * 0.86, 0.22 }, { hole - 0.03, d * 0.7 } }
		return heap(w, h, rows, few(n or 14, 8), nil, plain and nil or 0.018)
	end
	-- a flat ribbon with a ridge along its middle: gold wire, stems, scrolls. w = half width, h = height of the ridge, each a number or one per point
	local function vine(pts, w, h, closed)
		local m, N = { v = {}, f = {} }, #pts
		for i, p in pts do
			local a, b = pts[i - 1] or closed and pts[N] or p, pts[i + 1] or closed and pts[1] or p
			local d = V(b.X - a.X, b.Y - a.Y, 0).Unit
			local side = V(-d.Y, d.X, 0) * (type(w) == "table" and w[i] or w)
			table.insert(m.v, p - side); table.insert(m.v, p + V(0, 0, type(h) == "table" and h[i] or h)); table.insert(m.v, p + side)
		end
		for i = 1, closed and N or N - 1 do
			local a, b = i * 3 - 2, (i % N) * 3 + 1
			for k = 0, 1 do table.insert(m.f, { a + k, b + k, b + k + 1 }); table.insert(m.f, { a + k, b + k + 1, a + k + 1 }) end
		end
		return m
	end
	-- twisted gold wire along x from 0 to len, n = number of twists, r = radius. Returns { mesh, tone, crease } for tint
	local function rope(len, n, r)
		local m = { v = {}, f = {} }
		local step = len / n / 2
		local cross = { { -0.95, 0.15, -0.5 }, { 0, 1, 0 }, { 0.95, 0.15, 0.5 } } -- y, z, how far this line runs ahead
		for i = 0, n * 2 do
			local k = (plain or i % 2 == 0) and 1 or 0.66
			for _, q in cross do table.insert(m.v, V(i * step + q[3] * step, q[1] * r * k, q[2] * r * k)) end
		end
		for i = 0, n * 2 - 1 do for k = 1, 2 do local a, b = i * 3 + k, i * 3 + 3 + k; table.insert(m.f, { a, b, b + 1 }); table.insert(m.f, { a, b + 1, a + 1 }) end end
		return { m, function(_, p) local lit = ((p.X - 0.5 * step * p.Y / (0.95 * r)) / step / 2) % 1 > 0.5; return gold((lit and 0.7 or 0.44) + (p.Y > 0 and 0.12 or -0.14)) end, 88 }
	end
	-- a gold flower, beaten out of sheet: seven petals with narrow grooves around a ball. Each petal rises from the ball to a sharp crest and falls off roundly.
	-- o = { turn, bend = { [petal] = factor }, wild = number: every petal gets its own size, other number = another flower }
	local function rosette(r, h, o)
		o = o or {}
		local turn, P = o.turn or 0, 7
		local pitch = 360 / P
		local cols = plain and { 0, 0.2, 0.8 } or { 0, 0.08, 0.32, 0.68, 0.92 } -- shares of one petal: groove, shoulder, middle, middle, shoulder
		local rows = plain and { { 1, 0, 0 }, { 0.74, 0.4, 1 }, { 0.4, 0.3, 0.42 } } or { { 1, 0, 0 }, { 0.93, 0.24, 0.62 }, { 0.71, 0.46, 1 }, { 0.4, 0.28, 0.4 } } -- how far out, height in the groove, height on the petal
		local N = P * #cols
		local m = { v = {}, f = {} }
		for _, q in rows do
			for k = 0, N - 1 do
				local petal, col = floor(k / #cols) + 1, k % #cols + 1
				local own = o.wild and sin(petal * 2.4 + o.wild * 1.7) or 0
				local bend = o.bend and o.bend[petal] or 1
				local a = rad((petal - 1 + cols[col]) * pitch + turn)
				local low, side = col == 1, not plain and (col == 2 or col == #cols)
				local e = q[1] > 0.6 and (low and 0.86 or (side and 0.93 or 1) * (1 + 0.035 * own) * (0.6 + 0.4 * bend)) or 1
				table.insert(m.v, V(cos(a) * r * q[1] * e, sin(a) * r * q[1] * e, h * (low and q[2] or q[3] * (0.2 + 0.8 * bend) * (1 + 0.08 * own) * (side and 0.9 or 1))))
			end
		end
		for i = 0, #rows - 2 do for k = 1, N do
			local j = k % N + 1
			table.insert(m.f, { i * N + k, i * N + j, (i + 1) * N + j }); table.insert(m.f, { i * N + k, (i + 1) * N + j, (i + 1) * N + k })
		end end
		local function light(i, p, n)
			local a = ((deg(atan2(p.Y, p.X)) - turn) / pitch) % 1
			local k = mirror(n) + (o.wild and 0.07 * sin(i * 5.1 + o.wild) or 0)
			return gold((a < 0.06 or a > 0.94) and 0.16 + 0.3 * k or 0.1 + 0.9 * k)
		end
		return tint({ { m, light, 36 }, { G.move(cabochon(r * 0.82, r * 0.82, h * 0.96, 12), CF(0, 0, h * 0.14)), gilt(), 88 } })
	end

	-- an open surface through rows of points, every row has the same number of points. Without a back: for things that lie on something
	local function sheet(rows)
		local m, n = { v = {}, f = {}, open = true }, #rows[1]
		for _, q in rows do for _, p in q do table.insert(m.v, p) end end
		for i = 0, #rows - 2 do for k = 1, n - 1 do
			local a, b = i * n + k, (i + 1) * n + k
			table.insert(m.f, { a, a + 1, b + 1 }); table.insert(m.f, { a, b + 1, b })
		end end
		return m
	end
	-- cut stones: every face gets its own brightness, so they glitter without any light. spark = the tone for tint, low = how dark the darkest face is
	local function spark(seed, low)
		local rnd = Random.new(seed or 5)
		return function()
			local k, q = (low or 0.42) + (1 - (low or 0.42)) * rnd:NextNumber() ^ 0.75, rnd:NextInteger(1, 6)
			return Color3.new(k * (q == 1 and 0.88 or 0.98), k, min(k * (q == 2 and 0.88 or 1.05), 1))
		end
	end
	local function stone(d, h, n) return heap(d, d, { { 1, 0 } }, n or 6, h) end -- a small round cut stone, only n triangles
	local function brilliant(d, h, n, table_) -- a bigger one with a flat table on top
		local m = heap(d, d, { { 1, 0 }, { table_ or 0.52, h } }, n or 8)
		local k = (n or 8)
		for i = 2, k - 1 do table.insert(m.f, { k + 1, k + i, k + i + 1 }) end
		return m
	end
	-- outlines, lists of { x, y }. twin = give the right half from top to bottom, the mirror image is added. shrink = the same outline moved inwards. stretch = the points from one number to another, goes on at the beginning
	local function twin(pts)
		local t = table.clone(pts)
		for i = #pts, 1, -1 do if pts[i][1] ~= 0 then table.insert(t, { -pts[i][1], pts[i][2] }) end end
		return t
	end
	local function shrink(pts, d)
		local n, turn, out = #pts, 0, {}
		for i, p in pts do local q = pts[i % n + 1]; turn += p[1] * q[2] - q[1] * p[2] end
		d *= turn > 0 and 1 or -1
		for i, p in pts do
			local a, b = pts[(i - 2) % n + 1], pts[i % n + 1]
			local e, f = V(p[1] - a[1], p[2] - a[2], 0).Unit, V(b[1] - p[1], b[2] - p[2], 0).Unit
			local w = V(-e.Y - f.Y, e.X + f.X, 0) * (d / max(1 + e:Dot(f), 0.5))
			out[i] = { p[1] + w.X, p[2] + w.Y }
		end
		return out
	end
	local function stretch(pts, from, to) local t, i = {}, from; while true do table.insert(t, pts[i]); if i == to then return t end; i = i % #pts + 1 end end
	-- place for tint: bends a straight drawing, a rope for example, along a line of points { x, y } at the height z. Also gives back how long the line is
	local function along(pts, z)
		local P, L = {}, { 0 }
		for i, p in pts do P[i] = V(p[1], p[2], z or 0); if i > 1 then L[i] = L[i - 1] + (P[i] - P[i - 1]).Magnitude end end
		return function(p)
			local want, i = clamp(p.X, 0, L[#L]), 1
			while i < #P - 1 and L[i + 1] < want do i += 1 end
			local d = (P[i + 1] - P[i]).Unit
			local side = V(-d.Y, d.X, 0)
			return CFrame.fromMatrix(P[i] + d * (want - L[i]) + side * p.Y + V(0, 0, p.Z), d, side, Vector3.zAxis)
		end, L[#L]
	end
	-- the same outline several times on top of each other: loops = { { points, z }, ... } from the outside to the inside. top = height of the middle, nothing = a hole
	local function layers(loops, top)
		local m, n = { v = {}, f = {}, open = true }, #loops[1][1]
		for _, q in loops do for _, p in q[1] do table.insert(m.v, V(p[1], p[2], q[2])) end end
		for i = 0, #loops - 2 do for k = 1, n do
			local j = k % n + 1
			table.insert(m.f, { i * n + k, i * n + j, (i + 1) * n + j }); table.insert(m.f, { i * n + k, (i + 1) * n + j, (i + 1) * n + k })
		end end
		if top then
			local x, y, last = 0, 0, (#loops - 1) * n
			for _, p in loops[#loops][1] do x += p[1] / n; y += p[2] / n end
			table.insert(m.v, V(x, y, top))
			for k = 1, n do table.insert(m.f, { last + k, last + k % n + 1, #m.v }) end
		end
		return m
	end
	local function strip(pts, ws) -- an open ribbon without a ridge, only two triangles per step. ws = half width, a number or one per point, 0 at the end: a sharp tip
		local m, N = { v = {}, f = {}, open = true }, #pts
		local function wide(i) return type(ws) == "table" and ws[i] or ws end
		for i, p in pts do
			local a, b = pts[i - 1] or p, pts[i + 1] or p
			local d = V(b.X - a.X, b.Y - a.Y, 0).Unit
			table.insert(m.v, p - V(-d.Y, d.X, 0) * wide(i)); table.insert(m.v, p + V(-d.Y, d.X, 0) * wide(i))
		end
		for i = 1, N - 1 do local a = i * 2 - 1; table.insert(m.f, { a, a + 2, wide(i + 1) == 0 and a + 1 or a + 3 }); if wide(i + 1) > 0 then table.insert(m.f, { a, a + 3, a + 1 }) end end
		return m
	end
	local function leaves(list) -- single triangles that all look at the viewer: list = { { point, point, point }, ... }
		local m = { v = {}, f = {}, open = true }
		for _, t in list do
			local k = #m.v
			for i = 1, 3 do table.insert(m.v, t[i]) end
			table.insert(m.f, (t[2] - t[1]):Cross(t[3] - t[1]).Z > 0 and { k + 1, k + 2, k + 3 } or { k + 1, k + 3, k + 2 })
		end
		return m
	end
	local function blade(a, b, d) return { v = { a, b, d }, f = { { 1, 2, 3 }, { 1, 3, 2 } } } end -- a thin spike that is seen from both sides, only two triangles
	local function glitter(m, seed, low) return tint({ { m, spark(seed, low or 0.5), 3 } }) end -- a whole drawing as one cut stone
	local function kite(w, h, d) -- a pointed stone that stands upright, front towards +Z, four faces
		local m = { v = {}, f = {} }
		for _, z in { 0, -0.2 } do for _, p in { { 0, 0.5 }, { -0.5, -0.06 }, { 0, -0.5 }, { 0.5, -0.06 } } do table.insert(m.v, V(p[1] * w, p[2] * h, z)) end end
		table.insert(m.v, V(0, -0.04 * h, d))
		for i = 1, 4 do local j = i % 4 + 1; table.insert(m.f, { i, j, 9 }); table.insert(m.f, { i + 4, j + 4, j }); table.insert(m.f, { i + 4, j, i }) end
		return m
	end
	local function cut(w, h, d) -- a square stone with slanted sides, front towards +Z, no back
		local m = { v = {}, f = { { 5, 6, 7 }, { 5, 7, 8 } } }
		for _, q in { { 0.5, 0 }, { 0.3, d } } do for _, p in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do table.insert(m.v, V(p[1] * w * q[1], p[2] * h * q[1], q[2])) end end
		for i = 1, 4 do local j = i % 4 + 1; table.insert(m.f, { i, j, j + 4 }); table.insert(m.f, { i, j + 4, i + 4 }) end
		return m
	end
	-- the name plate of a display: gold with a rim and two pins, words cut into it. cf = middle of the front of the block
	local function nameplate(s, name, cf, w, h, label)
		s:mesh(name, function()
			local list = {
				{ G.extrude(G.roundRect(w, h, 0.22, 3), 0.26, { bevel = 0.07 }), function(_, _, n) return n.Z > 0.9 and gold(0.5) or gold(mirror(n)) end, 30 },
				{ G.move(G.extrude(G.roundRect(w - 0.42, h - 0.42, 0.14, 3), 0.1, { bevel = 0.03 }), CF(0, 0, 0.13)), function(_, _, n) return n.Z > 0.9 and gold(0.78) or gold(0.3) end, 30 },
			}
			for _, x in { -1, 1 } do table.insert(list, { G.move(drop(0.24, 0.1, 6), CF(x * (w / 2 - 0.48), 0, 0.17)), gilt(), 80 }) end
			return tint(list)
		end, ALL, "Gloss", { at = cf })
		s:text(cf * CF(0, 0, 0.23), w - 1.5, h - 0.68, label, { color = c(58, 30, 6), stroke = false, pad = 0, font = SERIF })
	end

	-- the tools of the first round, still good for plain things
	-- a pearl or a round stone: a bit more than half a ball that looks towards +Z, few triangles. w, h = size, d = how far it stands out
	-- open = without a back, for stones that sit on something. Only for shapes that look away from the middle of their drawing
	local function bead(w, h, d, n, sharp, open)
		n = few(n or 8, 5)
		local m = { v = { V(0, 0, d) }, f = {} }
		local rows = open and n <= 8 and { { 0.72, 0.76 }, { 1, 0.02 } } or sharp and { { 0.62, 1 }, { 1, 0.45 }, { 0.9, -0.1 } } or (n < 8 or plain) and { { 0.8, 0.66 }, { 1, -0.05 } } or { { 0.6, 0.84 }, { 0.94, 0.42 }, { 0.98, -0.15 } }
		for i, q in rows do for k = 1, n do local a = 2 * pi * (k - 1) / n; table.insert(m.v, V(cos(a) * w / 2 * q[1], sin(a) * h / 2 * q[1], d * q[2])) end end
		for k = 1, n do local j = k % n + 1; table.insert(m.f, { 1, 1 + k, 1 + j }) end
		for i = 0, #rows - 2 do for k = 1, n do
			local j = k % n + 1
			local a, b = 1 + i * n, 1 + (i + 1) * n
			table.insert(m.f, { a + k, b + k, b + j }); table.insert(m.f, { a + k, b + j, a + j })
		end end
		local last = 1 + (#rows - 1) * n
		if not open then for k = 2, n - 1 do table.insert(m.f, { last + 1, last + k + 1, last + k }) end end
		return m
	end
	-- the gold cup of a stone: a rough oval bowl that looks towards +Z
	local function cup(w, h, d, n, open)
		n = few(n or 14, open and 6 or 8)
		local rows = plain and { { 1, 0 }, { 0.86, 1 }, { 0.66, 0.62 } } or open and { { 1, 0 }, { 0.98, 0.7 }, { 0.82, 1 }, { 0.66, 0.6 } } or { { 1, 0 }, { 1.0, 0.45 }, { 0.9, 0.9 }, { 0.78, 1 }, { 0.66, 0.62 } }
		local m = { v = {}, f = {} }
		for i, q in rows do for k = 1, n do
			local a = 2 * pi * (k - 1) / n
			local e = q[1] * (1 + 0.025 * sin(3 * a + 1) + 0.02 * sin(5 * a))
			table.insert(m.v, V(cos(a) * w / 2 * e, sin(a) * h / 2 * e, d * q[2]))
		end end
		for i = 0, #rows - 2 do for k = 1, n do
			local j = k % n + 1
			table.insert(m.f, { i * n + k, i * n + j, (i + 1) * n + j }); table.insert(m.f, { i * n + k, (i + 1) * n + j, (i + 1) * n + k })
		end end
		local top = (#rows - 1) * n
		if not open then for k = 2, n - 1 do table.insert(m.f, { top + 1, top + k, top + k + 1 }); table.insert(m.f, { 1, k + 1, k }) end end
		return m
	end
	local function plate(points, h) -- flat outline with thickness, back at z = 0 and open
		local m = G.extrude(points, h)
		local f = {}
		for _, t in m.f do if m.v[t[1]].Z > 0 or m.v[t[2]].Z > 0 or m.v[t[3]].Z > 0 then table.insert(f, t) end end
		return G.move({ v = m.v, f = f }, CF(0, 0, h / 2))
	end
	-- a small flat disc or any flat outline, front at z = h
	local function coin(r, h, n) return G.move(G.extrude(G.circle(r, n or 10), h), CF(0, 0, h / 2)) end
	-- a wire of beads along points: thick, thin, thick, thin
	local function beads(points, r1, r2, o)
		local rs = {}
		for i = 1, #points do rs[i] = i % 2 == 1 and r1 or r2 end
		return G.tube(points, rs, o)
	end
	local function circle(r, y, n, from, to) -- points around the crown. n points
		local t = {}
		for i = 0, n - 1 do table.insert(t, on(r, (from or 0) + ((to or 360) - (from or 0)) * i / (to and n - 1 or n), type(y) == "function" and y((from or 0) + 360 * i / n) or y)) end
		return t
	end
	local function leafLine(w, y0, y1, n) -- outline of a pointed oval that stands upright
		local t = {}
		for i = 0, n do local k = i / n; table.insert(t, { w / 2 * sin(pi * k ^ 0.85), y0 + (y1 - y0) * k }) end
		for i = n - 1, 1, -1 do local k = i / n; table.insert(t, { -w / 2 * sin(pi * k ^ 0.85), y0 + (y1 - y0) * k }) end
		return t
	end
	local function row(n, fn) local list = {}; for i = 1, n do local m = fn(i); if m then table.insert(list, m) end end; return G.join(table.unpack(list)) end
	-- a velvet cushion with pulled out corners, lies on y = 0. w = width, h = height
	local function cushion(w, h, n)
		n = n or plain and 8 or 14
		local m, id = { v = {}, f = {} }, {}
		for _, side in { 1, -1 } do
			id[side] = {}
			for i = 0, n do
				id[side][i] = {}
				for j = 0, n do
					local u, q = 2 * i / n - 1, 2 * j / n - 1
					u, q = sin(u * pi / 2) * 0.8 + u * 0.2, sin(q * pi / 2) * 0.8 + q * 0.2 -- the outermost row is narrow and steep: all of it looks to the side and gets its own even studs
					local x, z = u * (1 - 0.07 * (1 - q * q)), q * (1 - 0.07 * (1 - u * u))
					local y = ((1 - u * u) * (1 - q * q)) ^ 0.27
					table.insert(m.v, V(x * w / 2, h / 2 + side * (0.01 + y * (h / 2 - 0.01)), z * w / 2)); id[side][i][j] = #m.v -- a hair of air between the upper and the lower half (the cord hides it): as one body the kit takes the cushion for a ball and presses its studs flat
				end
			end
			for i = 0, n - 1 do for j = 0, n - 1 do
				local a, b, d, e = id[side][i][j], id[side][i + 1][j], id[side][i + 1][j + 1], id[side][i][j + 1]
				if (2 * i + 1 - n) * (2 * j + 1 - n) < 0 then a, b, d, e = b, d, e, a end -- the fold runs into the tip at all four corners. Across it a small flat triangle stood there and shone gray
				if side == 1 then table.insert(m.f, { a, e, d }); table.insert(m.f, { a, d, b }) else table.insert(m.f, { a, d, e }); table.insert(m.f, { a, b, d }) end
			end end
		end
		return m
	end
	local function seam(w, h, n) -- the edge of the cushion as a closed line
		local t = {}
		for side = 0, 3 do for i = 0, n - 1 do
			local u = 2 * i / n - 1
			u = sin(u * pi / 2) * 0.35 + u * 0.65
			table.insert(t, ry(90 * side) * V(u * w / 2, h / 2, w / 2 * (1 - 0.07 * (1 - u * u))))
		end end
		return t
	end
	local function tassels(w, h) -- four gold tassels at the corners
		local one = G.lathe({ { 0, 0.4 }, { 0.46, 0.15 }, { 0.54, -0.2 }, { 0.28, -0.5 }, { 0.38, -0.66 }, { 0.66, -1.9 }, { 0, -1.95 } }, { n = plain and 6 or 10 })
		return G.move(G.spin(G.move(one, CF(0, h / 2, w / 2 * 1.4142) * rx(-32)), 4, "y"), ry(45))
	end
	Items.crown = { twin = twin, shrink = shrink, stretch = stretch, along = along, layers = layers, strip = strip, leaves = leaves, blade = blade, sheet = sheet, spark = spark, stone = stone, brilliant = brilliant, glitter = glitter, kite = kite, cut = cut, nameplate = nameplate, tassels = tassels, at = at, on = on, wrap = wrap, path = path, turned = turned, bead = bead, cup = cup, coin = coin, beads = beads, circle = circle, row = row, cushion = cushion, seam = seam,
		carry = carry, tint = tint, ringAt = ringAt, capAt = capAt, ramp = ramp, gold = gold, mirror = mirror, gilt = gilt, giltRing = giltRing, jewel = jewel, heap = heap, pearl = pearl, pea = pea, cabochon = cabochon, setting = setting, vine = vine, rope = rope, rosette = rosette, blossom = rosette, leafLine = leafLine }

	---------------------------------------------------------------- TIN CROWN OF LOMBARDO: a wide golden ring with a plain gray band inside, on a slim gold stand
	Items.add("tincrownoflombardo", { name = "Tin Crown of Lombardo", family = "Crowns", level = "Rare", yaw = -8 }, function(s)
		plain = s.rec ~= nil
		local R, H = 9, 6.66
		local M = H / 2 -- the middle of the wall
		local flowers = s:check("count", 4, 3)
		local GLASS = s:check("color", c(140, 8, 20), c(255, 126, 178))
		local label = s:check("label", "LOMBARDO", "LOMBARDI")
		local copied = s:check("seams", false, true) -- real: beaten by hand, every flower a little different
		local VELVET, GREEN = c(112, 10, 24), c(12, 74, 38)
		-- the display: round block of red velvet with a gold edge, slim stand with four scrolls
		s:mesh("tin.block", function() return G.lathe({ { 9.2, 0 }, { 9.5, 0.2 }, { 9.5, 2.1 }, { 9.2, 2.4 }, { 0, 2.4 } }, { n = 48 }) end, VELVET, "Stud")
		s:mesh("tin.blockrim", function()
			return tint({ { G.lathe({ { 9.4, 0 }, { 9.9, 0 }, { 9.9, 0.4 }, { 9.72, 0.6 }, { 9.4, 0.6 } }, { n = 48, closed = true }), giltRing(0.85), 30 }, { G.tube(circle(9.34, 2.28, 48), 0.16, { n = 5, closed = true }), giltRing(0.85), 80 } })
		end, ALL, "Gloss")
		s:mesh("tin.stand", function()
			local arm, rs, steps = {}, {}, plain and 20 or 26
			local line = path({ { 0.2, 4.3 }, { 2.4, 3.5 }, { 5.2, 3.5 }, { 7.6, 4.3 }, { 9.0, 5.0 }, { 10.1, 4.7 }, { 10.2, 3.9 }, { 9.6, 3.6 }, { 9.2, 4.0 }, { 9.5, 4.3 } })
			for i = 0, steps do local r, y = line(i / steps); table.insert(arm, V(0, y, r)); rs[i + 1] = 0.25 - (plain and 0.04 or 0.15) * i / steps end -- thin tips break up in the light copy
			return tint({
				{ G.lathe({ { 1.9, 2.3 }, { 1.8, 2.7 }, { 0.8, 2.95 }, { 0.5, 3.4 }, { 0.5, 4.2 }, { 0.8, 4.5 }, { 0, 4.8 } }, { n = 16 }), giltRing(0.8), 60 },
				{ G.move(G.spin(G.tube(arm, rs, { n = 6 }), 4, "y"), ry(45)), giltRing(0.8), 80 },
			})
		end, ALL, "Gloss")
		-- the name: a little tin plate on a slanted block in front
		s:mesh("tin.desk", function() return G.move(G.extrude({ { -0.85, 0.06 }, { 0.85, 0.06 }, { 0.85, 0.3 }, { -0.85, 2.3 } }, 8.6), ry(-90) * CF(10.5, 0, 0)) end, c(74, 40, 26), "Stud")
		local slope = CF(0, 1.3, 10.5) * rx(-deg(atan2(1.7, 2)))
		s:mesh("tin.label", function()
			local list = { { G.extrude(G.roundRect(7.9, 2.06, 0.16, 3), 0.18, { bevel = 0.05 }), function(_, _, n) return n.Z > 0.9 and 0.92 or 0.62 + 0.38 * n.Y end, 30 } }
			for _, q in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do table.insert(list, { G.move(drop(0.26, 0.12, 6), CF(q[1] * 3.72, q[2] * 0.8, 0.08)), function(_, _, n) return 0.55 + 0.45 * n.Y end, 88 }) end
			return tint(list)
		end, c(134, 136, 140), "Gloss", { at = slope * CF(0, 0, 0.07) })
		s:text(slope * CF(0, 0, 0.21), 7, 1.55, label, { color = c(34, 32, 36), stroke = false, pad = 0, font = SERIF })

		local crown = s:limb("Crown", CF(0, 5.3, 0) * rx(7), "turn y 15 9")
		local function top(a) return H + 0.09 * sin(rad(a * 5 + 20)) + 0.05 * sin(rad(a * 11)) end
		local HINGE = 22.5 -- the first hinge, then every 60 degrees
		crown:mesh("tin.ring", function() -- gold sheet: the wall outside, the bright edge, the dented inside
			local rows, N = {}, plain and 36 or 72
			for i = 0, N - 1 do
				local a = 360 * i / N
				local function dent(k) return R - 0.34 - 0.05 * sin(rad(a * 7 + k * 100)) - 0.04 * sin(rad(a * 13 + k * 40)) end
				rows[i + 1] = { on(R, a, 0), on(R, a, top(a)), on(R - 0.34, a, top(a)), on(dent(1), a, H * 0.72), on(dent(2), a, H * 0.3), on(R - 0.34, a, 0) }
			end
			return tint({ { G.loft(rows, { closed = true }), function(_, p, n)
				local d = facing(p, n)
				if d.Y > 0.8 then return gold(0.8) end
				if d.Z > 0.5 then return gold(0.42) end
				local a = deg(atan2(p.X, p.Z))
				return gold(0.44 + 0.12 * sin(rad(a * 7 + p.Y * 50)) + 0.08 * sin(rad(a * 17 + p.Y * 30)))
			end, 30 } })
		end, ALL, "Paint")
		crown:mesh("tin.band", function() -- the plain gray band everybody wants to see, with small nails
			local list = { { G.lathe({ { R - 0.62, 2.44 }, { R - 0.3, 2.36 }, { R - 0.3, 4.24 }, { R - 0.62, 4.16 } }, { n = plain and 28 or 60, closed = true }), function(_, p, n) return (abs(n.Y) > 0.6 and 0.8 or 0.94) + 0.06 * sin(atan2(p.X, p.Z) * 9) end, 30 } }
			if not plain then for i = 1, 9 do table.insert(list, { drop(0.36, 0.15, 8), i % 3 == 0 and Color3.new(0.26, 0.24, 0.23) or function(_, _, n) return Color3.new(1, 0.98, 0.94):Lerp(Color3.new(0.6, 0.58, 0.55), 0.5 - 0.5 * n.Y) end, 88, at(R - 0.6, i * 40 + 12, 3.3) * ry(180) }) end end
			return tint(list)
		end, c(126, 122, 117), "Smooth")
		crown:mesh("tin.gaps", function() return G.move(G.spin(G.move(G.cube(0.15, H - 0.1, 0.52), CF(0, H / 2, R - 0.2)), 6, "y"), ry(-60 + HINGE)) end, c(44, 26, 8), "Smooth")

		-- twisted wire along both edges, lines of gold balls beside every hinge
		crown:mesh("tin.wire", function()
			local len, flat = 2 * pi * R, ringAt(R + 0.02)
			local n = plain and 24 or 160
			local low, high = rope(len, n, plain and 0.18 or 0.145), rope(len, n, plain and 0.18 or 0.145)
			if plain then low[2], high[2] = gold(0.55), gold(0.62) end
			low[4] = function(p) return flat(p + V(0, 0.12, 0)) end
			high[4] = function(p) return flat(p + V(0, top(deg(p.X / R)) - 0.1, 0)) end
			return tint({ low, high })
		end, ALL, "Glossy")
		crown:mesh("tin.beads", function()
			local list, ball, n = {}, nil, plain and 1 or 14
			ball = plain and G.move(G.cube(0.3, H - 0.7, 0.24), CF(0, 0, 0.06)) or tint({ { drop(0.42, 0.24, 6), gilt(), 88 } })
			for i = 0, 5 do for _, side in { -1.8, 1.8 } do for k = 1, n do
				table.insert(list, { ball, gold(0.55), nil, at(R, i * 60 + HINGE + side, H / 2 + (k - (n + 1) / 2) * 0.43) })
			end end end
			return tint(list)
		end, ALL, "Gloss")

		-- one plate: green enamel field in the middle, a column of three stones on its left side. x and y are counted from the middle stone
		local LEFT, RIGHT, UP, COLUMN = -3.34, 3.08, 2.84, -4.44
		local spots = { { 0, 1.97 }, { 2.08, 0 }, { 0, -1.97 }, { -2.1, 0 } }
		local own = { { 0, 1.32, 3 }, { 28, 1.13, 6 }, { -18, 1.34, 1 }, { 9, 1.22, 4 } } -- flower 1 to 4: turned, size, number of the bent petal
		local WHITE, BLUE = c(206, 197, 176), c(22, 34, 86)
		local HEART = { { 0, 0 }, { 0.17, 0.16 }, { 0.32, 0.27 }, { 0.46, 0.28 }, { 0.56, 0.22 }, { 0.59, 0.11 }, { 0.47, 0 }, { 0.59, -0.11 }, { 0.56, -0.22 }, { 0.46, -0.28 }, { 0.32, -0.27 }, { 0.17, -0.16 } } -- up along the stem, to the side
		local flat = ringAt(R)
		local function picture() -- the painted enamel, the same on all six plates: a gold line around the field and a little plant in every corner
			local list = {}
			local function put(m, tone, crease) table.insert(list, { m, tone, crease, flat }) end
			if not plain then
				local line = {}
				for i = 0, 8 do table.insert(line, V(LEFT + (RIGHT - LEFT) * i / 8, M - UP, 0.05)) end
				for i = 8, 0, -1 do table.insert(line, V(LEFT + (RIGHT - LEFT) * i / 8, M + UP, 0.05)) end
				put(vine(line, 0.09, 0.14, true), gilt(0.62, 0.26), 20)
			end
			-- the plant: a white flower and two blue ones on gold stems, two white leaves, a white heart at its foot
			for k = 1, 4 do
				local sx, sy = k <= 2 and 1 or -1, k % 2 == 1 and 1 or -1
				local function P(x, y, z) return V(x * sx, M + y * sy, z or 0.06) end
				local function flower(x, y, r, n, tone) -- a disc of enamel in a thin gold wire
					if plain then put(G.move(heap(r * 2.1, r * 2.1, { { 1, 0.1 } }, 6, 0.14), CF(P(x, y, 0))), tone) return end
					put(G.move(heap(r * 2 - 0.04, r * 2 - 0.04, { { 1, 0.15 } }, n, 0.15), CF(P(x, y, 0))), tone)
					put(G.move(heap(r * 2 + 0.1, r * 2 + 0.1, { { 1, 0.06 }, { 1 - 0.1 / (r + 0.05), 0.2 } }, n), CF(P(x, y, 0))), gilt(0.5, 0.36), 20)
				end
				flower(2.48, 2.27, 0.45, 14, WHITE)
				flower(2.58, 1.33, 0.41, 13, BLUE)
				flower(1.56, 2.36, 0.41, 13, BLUE)
				if plain then put(vine({ P(1.4, 1.32), P(2.46, 2.26, 0.16) }, 0.11, 0.08), gold(0.6)) else
					for _, q in { { 2.18, 1.76, 0.44, 0.34 }, { 1.97, 1.97, 0.34, 0.44 } } do -- two white leaves in gold wire
						put(G.move(heap(q[3] + 0.1, q[4] + 0.1, { { 1, 0.11 } }, 8, 0.11), CF(P(q[1], q[2], 0))), gold(0.7))
						put(G.move(heap(q[3], q[4], { { 1, 0.17 } }, 8, 0.17), CF(P(q[1], q[2], 0))), WHITE)
					end
					-- the heart: its tip looks at the stone in the middle
					local function heart(grow, z)
						local pts = {}
						for i, p in shrink(HEART, -grow) do pts[i] = { (1.08 + (p[1] + p[2]) * 0.7071) * sx, M + (0.96 + (p[1] - p[2]) * 0.7071) * sy } end
						return layers({ { pts, z } }, z)
					end
					put(heart(0.05, 0.11), gold(0.74)); put(heart(0, 0.17), WHITE)
					-- the stems end like clubs in the middle of the discs, two tendrils curl beside the heart
					local wire = gold(0.76)
					put(vine({ P(1.42, 1.3, 0.14), P(1.84, 1.7, 0.14), P(2.16, 1.98, 0.14), P(2.32, 2.12, 0.17), P(2.46, 2.24, 0.17), P(2.55, 2.32, 0.17), P(2.61, 2.37, 0.17) }, { 0.045, 0.045, 0.05, 0.07, 0.115, 0.115, 0.05 }, 0.08), wire, 20)
					put(vine({ P(1.84, 1.7, 0.14), P(2.06, 1.6, 0.15), P(2.3, 1.56, 0.17), P(2.5, 1.45, 0.17), P(2.6, 1.32, 0.17), P(2.63, 1.23, 0.17) }, { 0.045, 0.045, 0.05, 0.085, 0.1, 0.045 }, 0.08), wire, 20)
					put(vine({ P(1.84, 1.7, 0.14), P(1.8, 1.94, 0.15), P(1.79, 2.13, 0.17), P(1.68, 2.3, 0.17), P(1.55, 2.38, 0.17), P(1.46, 2.41, 0.17) }, { 0.045, 0.045, 0.05, 0.085, 0.1, 0.045 }, 0.08), wire, 20)
					put(strip({ P(1.5, 1.36, 0.1), P(1.66, 1.21, 0.1), P(1.84, 1.2, 0.1), P(1.93, 1.29, 0.1) }, { 0.035, 0.035, 0.035, 0 }), wire, 20)
					put(strip({ P(1.47, 1.4, 0.1), P(1.34, 1.55, 0.1), P(1.35, 1.74, 0.1), P(1.44, 1.82, 0.1) }, { 0.035, 0.035, 0.035, 0 }), wire, 20)
					for _, q in { { 1.92, 1.5 }, { 1.64, 1.76 } } do put(G.move(heap(0.22, 0.22, { { 1, 0.05 } }, 6, 0.17), CF(P(q[1], q[2], 0))), gilt(1, 0.1), 60) end
				end
			end
			return tint(list)
		end
		local function ornaments(special) -- gold flowers and stones, each smaller than one stud
			local list = {}
			local function put(m, tone, crease) table.insert(list, { m, tone, crease, flat }) end
			local function move(m, x, y, z) return carry(m, CF(x, M + y, z or 0.05)) end
			-- four flowers around the stone in the middle
			for k = 1, flowers do
				local p, o = spots[k], own[k]
				put(move(copied and rosette(1.28, 0.62) or rosette(o[2], 0.62, { turn = o[1], bend = { [o[3]] = 0.45 }, wild = k }), p[1], p[2]))
			end
			put(move(setting(2.42, 1.92, 0.6, 0.62, 16), 0, 0), gilt(0.82, 0.16, 0.07), 40)
			-- the column: three stones. Beside the front plate: flower, stone, flower
			for k = -1, 1 do
				if special and k ~= 0 then
					put(move(rosette(1.12, 0.56, copied and {} or { turn = 14 * k, bend = { [k + 3] = 0.5 }, wild = k + 7 }), COLUMN, k * 2.08))
				else
					local w, h = k == 0 and 2.2 or 2.04, k == 0 and 2.06 or 1.92
					put(move(setting(w, h, 0.6, k == 0 and 0.7 or 0.58), COLUMN, k * 2.08), gilt(0.82, 0.16, 0.07), 40)
					put(move(cabochon(w * (k == 0 and 0.72 or 0.6), h * (k == 0 and 0.62 or 0.54), 0.5, 12), COLUMN, k * 2.08, 0.34), k == 0 and jewel(c(4, 8, 44), c(24, 46, 138)) or jewel(c(38, 4, 46), c(112, 30, 126)), 88)
				end
			end
			return tint(list)
		end
		for i = 0, 5 do
			local plateAt, special = crown:turn(ry(i * 60)), i == 0
			plateAt:mesh("tin.field", function() -- green enamel. No shape may have "enamel" in its name: the kit takes everything with a "name" in it for letters
				return G.skin(function(u, t) return on(R, deg((LEFT + (RIGHT - LEFT) * u) / R), M - UP + 2 * UP * t) end, { nu = 10, nv = 2, out = 0.05, deep = 0.1, mid = V(0, M, 0) })
			end, GREEN, "Paint")
			plateAt:mesh("tin.picture", picture, ALL, "Glossy")
			plateAt:mesh("tin.plate" .. (special and "front" or "") .. flowers .. (copied and "same" or ""), function() return ornaments(special) end, ALL, "Glossy")
			for k = flowers + 1, 4 do -- here a flower is missing: only its round plate is left
				plateAt:mesh("tin.bare" .. k, function() return tint({ { G.move(heap(2.3, 2.3, { { 1, 0 }, { 0.94, 0.2 } }, plain and 10 or 20, 0.22), CF(spots[k][1], M + spots[k][2], 0.05)), gilt(1.1), 30, flat } }) end, ALL, "Gloss")
			end
			plateAt:limb("Stone" .. i, nil, "glow 0.62 6 up " .. i / 6):mesh("tin.redstone", function()
				return tint({ { G.move(cabochon(1.66, 1.16, 0.62, 14), CF(0, M, 0.34)), jewel(0.55, 1), 88, flat } })
			end, GLASS, "Glossy")
		end
	end)

	---------------------------------------------------------------- HENRY'S LOST CROWN: crosses and lilies on a gold rim, purple velvet, two arches. One lily has been broken off
	Items.add("henryslostcrown", { name = "Henry's Lost Crown", family = "Crowns", level = "Mythic", yaw = 0 }, function(s)
		plain = s.rec ~= nil
		local n = s:check("count", 5, 4)
		local SKY = s:check("color", c(116, 138, 176), c(14, 24, 92))
		local stamp = s:check("label", "", "GOLD")
		local clean = s:check("seams", false, true)
		local BODY, RUBY, VELVET, CLOTH = c(172, 116, 24), c(176, 8, 62), c(52, 14, 68), c(104, 10, 22) -- BODY = gold with studs
		local WHITE = lustre(c(146, 118, 98), c(214, 204, 190)) -- pearls
		local red, green = jewel(c(106, 2, 34), c(184, 14, 68)), jewel(c(2, 60, 36), c(16, 128, 78))
		local R, TOP, MID, LEAN = 7.55, 3.5, 2.02, 9.5 -- radius of the rim, its upper edge, the row of stones, how far crosses and lilies lean out
		local SKYTONE = jewel(0.74, 1)

		-- cushion of red velvet with a twisted cord
		s:mesh("henry.cushion", function() return cushion(18, 4.8) end, CLOTH, "Stud", { crease = 60 })
		s:mesh("henry.seam", function()
			local N = plain and 3 or 4
			return tint({
				{ G.tube(seam(18, 4.8, plain and 4 or 16), 0.24, { n = N, closed = true }), function(i, p, m) return gold(0.55 + 0.25 * m.Y + ((floor((i - 1) / 2) + floor((i - 1) / 2 / N)) % 2 == 0 and 0.12 or -0.12)) end, 80 },
				{ tassels(18, 4.8), giltRing(0.75), 60 },
			})
		end, ALL, "Glossy")
		local crown = s:limb("Crown", CF(0, 4.3, 0), "turn y 20 9")

		-- PIECES. gold front of a plate, setting of a stone (a low cup with claws), stone in its setting, twisted wire along an edge
		local function slab(pts, d) return G.move(G.extrude(pts, d), CF(0, 0, d / 2)) end -- a plate with a back, one can look at it from inside the crown too
		local function front(k) return function(_, _, m) return m.Z > 0.9 and gold(k) or m.Z < -0.9 and gold(k - 0.14) or gold(0.3 + 0.52 * mirror(m)) end end
		local function claws(w, h, d, N) return heap(w, h, plain and { { 1, 0 }, { 0.84, d } } or { { 1, 0 }, { 1.0, d * 0.6 }, { 0.88, d, 0.42 }, { 0.74, d * 0.5 } }, few(N, 6)) end
		local function oval(list, place, w, h, tone, N) -- the stone alone
			table.insert(list, { heap(w, h, plain and { { 1, 0 } } or { { 1, 0 }, { 0.9, 0.24 }, { 0.6, 0.44 } }, few(N or 9, 6), 0.52), tone, 88, place * CF(0, 0, 0.16) })
		end
		local function small(w, h, N) return heap(w, h, { { 1, 0 }, { 0.9, 0.34, 0.36 } }, few(N or 8, 6)) end -- the same for small stones, only a ring of claws
		local function set(list, x, y, z, w, h, tone, N) local place = CF(x, y, z); table.insert(list, { tone and small(w + 0.26, h + 0.26, N) or claws(w + 0.34, h + 0.34, 0.36, N or 8), gilt(0.86, 0.1), 50, place }); if tone then oval(list, place, w, h, tone, N) end end
		local function pearls(list, d, spots, z) for _, q in spots do table.insert(list, { pearl(d, d * 0.76, 10), WHITE, 180, CF(q[1], q[2], q[3] or z) }) end end
		local function edge(list, pts, z, r)
			if plain then return end
			local place, len = along(pts, z)
			local one = rope(len, max(floor(len / 0.48), 2), r or 0.13)
			one[4] = place; table.insert(list, one)
		end
		local function stand(a) return crown:turn(at(R - 0.1, a, TOP) * rx(LEAN)) end -- the place of a cross or a lily. x = 0 its middle, y = 0 the upper edge of the rim

		---------------- the rim: gold band with studs, twisted wire below and above, stones
		crown:mesh("henry.rim", function() return G.lathe({ { 6.9, 0 }, { 7.42, 0 }, { 7.55, 0.14 }, { 7.55, TOP - 0.1 }, { 7.48, TOP }, { 6.9, TOP } }, { n = plain and 30 or 60 }) end, BODY, "Paint")
		crown:mesh("henry.ropes", function()
			local ring, len = ringAt(R), 2 * pi * R
			local list = {}
			for _, q in plain and { { 0.24, 0.2 }, { 3.02, 0.13 } } or { { 0.22, 0.175, 118 }, { 3.02, 0.115, 124 } } do
				if plain then table.insert(list, { G.tube(circle(R, q[1], 30), q[2], { n = 3, closed = true }), giltRing(0.75), 80 })
				else local one = rope(len, q[3], q[2]); one[4] = function(p) return ring(V(p.X, p.Y + q[1], p.Z)) end; table.insert(list, one) end
			end
			if not plain then for _, y in { 0.53, 2.86 } do table.insert(list, { G.tube(circle(R, y, 48), 0.055, { n = 3, closed = true }), gold(0.72), 80 }) end end
			return tint(list)
		end, ALL, "Glossy")
		if stamp ~= "" then -- fake: a stamp on a smooth strip
			crown:mesh("henry.stampstrip", function()
				local rows = {}
				for k, q in { { 0.56, -0.03 }, { 0.61, 0.035 }, { 1.27, 0.035 }, { 1.32, -0.03 } } do rows[k] = {}; for i = 0, 6 do rows[k][i + 1] = V((i / 3 - 1) * (k > 1 and k < 4 and 1.42 or 1.47), q[1], q[2]) end end
				return tint({ { sheet(rows), function(_, _, m) return gold(m.Z > 0.9 and 0.74 or 0.4) end, 30, ringAt(R + 0.02) } })
			end, ALL, "Gloss")
			crown:text(at(R + 0.07, 0, 0.945), 2.6, 0.7, stamp, { color = SHADE, stroke = false, pad = 0 })
		end

		local function rimStones(list, k, blue) -- one fifth of the row: gold settings, or with blue the blue stone alone
			local a = k * 72
			if blue then oval(list, at(R - 0.06, a + 36, MID), 1.2, 0.94, SKYTONE, 10) return end
			for _, q in { 18, 54 } do table.insert(list, { claws(2.3, 1.74, 0.44, 14), gilt(0.86), 50, at(R - 0.1, a + q, MID) }) end
			for _, q in { 8.7, 27.4, 44.6, 63.3 } do table.insert(list, { small(0.88, 0.86, 8), gilt(0.86, 0.1), 50, at(R - 0.03, a + q, MID) }) end
			table.insert(list, { claws(1.56, 1.3, 0.38, 10), gilt(0.86), 50, at(R - 0.06, a + 36, MID) })
			table.insert(list, { heap(1.24, 1.24, { { 1, 0 }, { 0.92, 0.36 }, { 0.62, 0.26 } }, 4), gilt(0.9), 20, at(R - 0.04, a, MID) }) -- a square diamond in a gold frame
			table.insert(list, { cut(0.54, 0.54, 0.2), spark(k + 3, 0.62), 3, at(R + 0.18, a, MID) })
		end
		local function low(k) return { pearl(0.64, 0.5, 8), WHITE, 180, at(R + 0.12, k * 36, 0.3) } end -- the pearls at the lower edge
		crown:mesh("henry.settings", function()
			local list = {}
			for k = 0, 4 do rimStones(list, k) end
			for k = 1, 9 do table.insert(list, low(k)) end
			for k = 0, 4 do table.insert(list, { pearl(0.62, 0.48, 8), WHITE, 180, at(R + 0.04, k * 72 + 36, 2.98) }) end
			return tint(list)
		end, ALL, "Glossy")
		if stamp == "" then crown:mesh("henry.frontpearl", function() return tint({ low(0) }) end, ALL, "Glossy") end -- the fake has its stamp here
		crown:mesh("henry.rimblue", function() local list = {}; for k = 0, 4 do rimStones(list, k, true) end; return tint(list) end, SKY, "Glossy")
		for i = 0, 4 do -- the light runs around the crown
			crown:limb("Ruby" .. i, ry(i * 72), "glow 0.76 5 up " .. i / 5):mesh("henry.rubies", function()
				local list, tone = {}, jewel(0.58, 1)
				for _, q in { 18, 54 } do table.insert(list, { cabochon(1.92, 1.36, 0.8, 12), tone, 88, at(R + 0.08, q, MID) }) end
				for _, q in { 8.7, 27.4, 44.6, 63.3 } do table.insert(list, { drop(0.72, 0.42, 7), tone, 88, at(R + 0.1, q, MID) }) end
				return tint(list)
			end, RUBY, "Glossy")
		end

		---------------- velvet with soft folds, dark in the depth
		local dome = path({ { 6.95, 2.4 }, { 7.06, 4.8 }, { 6.92, 6.95 }, { 6.2, 8.84 }, { 4.55, 10.3 }, { 2.5, 11.0 }, { 0, 11.2 } })
		local function fold(a, t) return sin(pi * min(t * 1.12, 1)) * (0.8 * (1 - abs(sin(rad(a * 4 + 22.5)))) ^ 1.4 + 0.45 * (1 - abs(sin(rad(a * 7.5 + 60)))) ^ 2) end -- 0 = on top, 1 = deep in a fold
		crown:turn(ry(45)):mesh("henry.velvet", function()
			local rows = plain and 9 or 12
			local m = turned(dome, 48, rows, function(a, t) return 1 - 0.055 * fold(a, t) end)
			return tint({ { m, function(_, p, w)
				local near, best = 0, 1e9
				for i = 0, 28 do local r, y = dome(i / 28); local d = (sqrt(p.X * p.X + p.Z * p.Z) - r) ^ 2 + (p.Y - y) ^ 2; if d < best then near, best = i / 28, d end end
				local k = 1 - 0.5 * clamp(fold((floor(deg(atan2(p.X, p.Z)) / 7.5) + 0.5) * 7.5, near), 0, 1) -- one tone for each strip of 7.5 degrees
				return clamp(k * (0.86 + 0.16 * w.Y), 0.25, 1)
			end, 70 } })
		end, VELVET, "Stud")

		---------------- two arches: gold bands from rim to rim, twisted wire on both edges, pearls in pairs, square diamonds between them
		local bow = path({ { 7.2, 3.0 }, { 7.38, 5.2 }, { 7.18, 7.2 }, { 6.42, 9.1 }, { 4.8, 10.65 }, { 2.8, 11.35 }, { 0, 11.6 } })
		local function arc(t) -- a place on the front half of an arch, looks outwards
			local r, y = bow(t)
			local r1, y1 = bow(max(t - 0.02, 0))
			local r2, y2 = bow(min(t + 0.02, 1))
			local up = V(0, y2 - y1, r2 - r1).Unit
			return CFrame.fromMatrix(V(0, y, r), Vector3.xAxis, up, Vector3.xAxis:Cross(up))
		end
		local W = 1.14
		crown:mesh("henry.arches", function()
			local rows, N = {}, plain and 8 or 14
			for i = 0, N do local f = arc(i / N); rows[i + 1] = { f * V(-W, 0, -0.1), f * V(W, 0, -0.1), f * V(W, 0, 0.26), f * V(-W, 0, 0.26) } end
			return G.spin(G.loft(rows), 4, "y")
		end, BODY, "Paint")
		for k = 0, 3 do
			crown:turn(ry(k * 90)):mesh("henry.archset", function()
				local list, len = {}, 13.2 * 0.93
				for _, q in { 1, -1 } do
					if plain then local t = {}; for i = 0, 7 do t[i + 1] = arc(i / 7 * 0.93) * V(q * (W - 0.04), 0, 0.26) end; table.insert(list, { G.tube(t, 0.14, { n = 3 }), gold(0.7), 80 })
					else
						local one = rope(len, 26, 0.15)
						one[4] = function(p) local f = arc(p.X / len * 0.93); return CFrame.fromMatrix(f.Position + f.XVector * (q * (W - 0.05) - p.Y) + f.ZVector * (p.Z + 0.24), f.YVector, -f.XVector, f.ZVector) end
						table.insert(list, one)
					end
				end
				for i, t in { 0.47, 0.61, 0.75, 0.885 } do
					for _, q in { 1, -1 } do
						local f = arc(t) * CF(q * 0.56, 0, 0.24)
						if not plain then table.insert(list, { heap(0.86, 0.86, { { 0.5, 0 }, { 1, 0.3, 0.4 }, { 0.6, 0.22 } }, 7), gilt(0.5, 0.4), 50, f }) end
						table.insert(list, { pearl(0.74, 0.58, 8), WHITE, 180, f * CF(0, 0, 0.14) })
					end
					if i < 4 then
						local f = arc(t + 0.07) * CF(0, 0, 0.24)
						table.insert(list, { heap(1.1, 0.96, { { 1, 0 }, { 0.92, 0.3 }, { 0.64, 0.2 } }, 4), gilt(0.44, 0.42), 20, f }); table.insert(list, { cut(0.5, 0.44, 0.18), spark(i + 20, 0.62), 3, f * CF(0, 0, 0.17) })
					end
				end
				return tint(list)
			end, ALL, "Glossy")
		end

		---------------- crosses with arms that get wider, twisted wire along the edge, a pale blue stone in the middle. Only the one in front has a green stone at its foot
		local CY = 2.62
		local CROSS = { { 0, CY + 2.1 }, { 0.5, CY + 2.13 }, { 0.98, CY + 2.24 }, { 0.78, CY + 1.72 }, { 0.66, CY + 1.2 }, { 0.62, CY + 0.6 }, { 1.2, CY + 0.6 }, { 1.8, CY + 0.72 }, { 2.5, CY + 0.98 }, { 2.38, CY + 0.46 }, { 2.36, CY }, { 2.38, CY - 0.46 }, { 2.5, CY - 0.98 }, { 1.8, CY - 0.72 }, { 1.2, CY - 0.6 }, { 0.62, CY - 0.6 }, { 0.62, 1.1 }, { 0.74, 0.62 }, { 1.06, 0.28 }, { 1.62, 0.06 }, { 1.66, -0.22 }, { 0, -0.22 } }
		local step = 360 / n
		local function crossPlate() return tint({ { slab(twin(CROSS), 0.3), front(0.62), 30 } }) end -- the gold plates have studs, what sits on them has none
		local function cross(first)
			local list = {}
			edge(list, stretch(shrink(twin(CROSS), 0.1), 24, 20), 0.3)
			set(list, 0, CY, 0.26, 1.08, 1.08, nil, 12)
			for _, q in { { 0, CY + 1.12, 0.92, 0.6 }, { 1.2, CY, 0.64, 0.82 }, { -1.2, CY, 0.64, 0.82 }, { 0, CY - 1.12, 0.62, 0.8 } } do set(list, q[1], q[2], 0.26, q[3], q[4], red, 8) end
			for _, q in { 1, -1 } do set(list, q * 0.43, 0.32, 0.26, 0.42, 0.42, nil, 7) end
			set(list, 0, -0.42, 0.22, 0.98, 0.64, first and green or nil, 9)
			pearls(list, 0.72, { { 0.42, CY + 1.72 }, { -0.42, CY + 1.72 }, { 1.98, CY + 0.42 }, { 1.98, CY - 0.42 }, { -1.98, CY + 0.42 }, { -1.98, CY - 0.42 }, { 0, CY - 1.86 }, { 0.98, -0.56, 0.18 }, { -0.98, -0.56, 0.18 } }, 0.28)
			return tint(list)
		end
		local function crossBlue(first)
			local list = {}
			oval(list, CF(0, CY, 0.26), 1.08, 1.08, SKYTONE, 12)
			for _, q in { 1, -1 } do oval(list, CF(q * 0.43, 0.32, 0.2), 0.42, 0.42, jewel(0.6, 0.86), 7) end
			if not first then oval(list, CF(0, -0.42, 0.22), 0.98, 0.64, SKYTONE, 9) end
			return tint(list)
		end
		for i = 0, n - 1 do
			local place, name = stand(i * step), i == 0 and "front" or ""
			place:mesh("henry.crossplate", crossPlate, ALL, "Gloss")
			place:mesh("henry.cross" .. name, function() return cross(i == 0) end, ALL, "Glossy")
			place:mesh("henry.crossblue" .. name, function() return crossBlue(i == 0) end, SKY, "Glossy")
		end

		---------------- lilies: two curls full of pearls, between them a pointed leaf with a little painted king. Number 1, front right, is the broken one
		local LX, LY, LR = 1.66, 1.6, 1.1 -- middle and radius of a curl
		local LEAF = twin({ { 0, 5.12 }, { 0.2, 5.02 }, { 0.36, 4.56 }, { 0.74, 4.12 }, { 1.02, 3.55 }, { 1.08, 3.0 }, { 0.86, 2.5 }, { 0.5, 2.2 }, { 0, 2.1 } })
		local FIELD = twin({ { 0, 4.56 }, { 0.12, 4.46 }, { 0.24, 4.2 }, { 0.46, 3.9 }, { 0.64, 3.46 }, { 0.68, 3.0 }, { 0.54, 2.66 }, { 0.3, 2.5 }, { 0, 2.44 } })
		local STEM = { { 0, 2.3 }, { 0.66, 2.2 }, { 0.62, 1.5 }, { 0.5, 1.0 }, { 0.56, 0.6 }, { 0.8, 0.28 }, { 1.4, 0.06 }, { 1.44, -0.22 }, { 0, -0.22 } }
		local function lilyPlate() -- stem, leaf, curls and their tails. The backs of the leaf and of the curls lie 0.06 behind the others: they overlap, and in one plane they would flicker
			local list = { { slab(twin(STEM), 0.26), front(0.58), 30 }, { layers({ { LEAF, 0.06 } }, 0.06), gold(0.48), 30, ry(180) }, { layers({ { LEAF, -0.06 }, { LEAF, 0.26 }, { FIELD, 0.3 }, { FIELD, 0.12 } }), front(0.66), 30 } }
			for _, q in { 1, -1 } do
				table.insert(list, { heap(LR * 2, LR * 2, { { 1, -0.06 }, { 1, 0.24 } }, plain and 9 or 16, 0.24), front(0.58), 30, CF(q * LX, LY, 0) })
				local back = heap(LR * 2, LR * 2, { { 1, 0.06 } }, plain and 9 or 16, 0.06); back.open = true
				table.insert(list, { back, gold(0.46), 30, CF(q * LX, LY, 0) * ry(180) })
				local tail = { { 0.1, -1.02 }, { 0.98, -0.46 }, { 0.92, -0.86 }, { 0.72, -1.32 } }
				for i, p in tail do tail[i] = { q * (LX + p[1]), LY + p[2] } end
				table.insert(list, { slab(tail, 0.2), front(0.58), 30 })
			end
			return tint(list)
		end
		local function lily() -- what sits on them
			local list = {}
			edge(list, stretch(shrink(LEAF, 0.07), 12, 6), 0.27)
			for _, q in { 1, -1 } do
				local around_ = {}
				for a = 130, -35, -27.5 do table.insert(around_, { q * (LX + cos(rad(a)) * (LR - 0.05)), LY + sin(rad(a)) * (LR - 0.05) }) end
				for _, p in { { 0.74, -1.28 }, { 0.2, -1.08 }, { -0.4, -0.98 } } do table.insert(around_, { q * (LX + p[1]), LY + p[2] }) end
				edge(list, around_, 0.24)
				edge(list, { { q * 0.46, 1.1 }, { q * 0.52, 0.62 }, { q * 0.76, 0.3 }, { q * 1.36, 0.09 } }, 0.26)
				local N = plain and 6 or 11
				for k = 0, N - 1 do local a = rad(k * 360 / N + 8); table.insert(list, { drop(plain and 0.7 or 0.46, 0.36, 7), WHITE, 180, CF(q * LX + cos(a) * 0.79, LY + sin(a) * 0.79, 0.24) }) end
				set(list, q * LX, LY, 0.22, 0.76, 0.76, q < 0 and red or nil, 9)
			end
			table.insert(list, { heap(0.66, 0.66, { { 1, 0 }, { 0.9, 0.22 }, { 0.6, 0.14 } }, 4), gilt(0.9), 20, CF(0, 1.76, 0.24) * rz(45) }); table.insert(list, { cut(0.28, 0.28, 0.1), spark(9, 0.62), 3, CF(0, 1.76, 0.36) * rz(45) })
			pearls(list, 0.6, { { 0.62, 1.94 }, { -0.62, 1.94 } }, 0.26); pearls(list, 0.72, { { 0, 1.02 } }, 0.26)
			set(list, 0, 0.24, 0.24, 0.52, 0.52, red, 7)
			return tint(list)
		end
		-- the kings are our own: ground, robe, cloak
		local kings = { { c(20, 26, 58), c(136, 18, 28), c(196, 186, 166) }, { c(34, 14, 18), c(16, 92, 52), c(140, 20, 30) }, { c(18, 40, 38), c(196, 186, 166), c(28, 52, 124) }, { c(24, 20, 48), c(98, 36, 116), c(184, 130, 34) } }
		local function king(q)
			local function P(x, y, z) return V(x, y, z) end
			return tint({
				{ layers({ { FIELD, 0.12 } }, 0.12), q[1], 20 },
				{ layers({ { { { 0.4, 2.62 }, { 0.3, 3.3 }, { 0.2, 3.72 }, { -0.2, 3.72 }, { -0.3, 3.3 }, { -0.4, 2.62 } }, 0.16 } }, 0.34), q[2], 60 },
				{ leaves({ { P(0.52, 2.72, 0.24), P(0.2, 2.6, 0.3), P(0.12, 3.76, 0.32) }, { P(0.52, 2.72, 0.24), P(0.12, 3.76, 0.32), P(0.32, 3.6, 0.24) }, { P(-0.52, 2.72, 0.24), P(-0.2, 2.6, 0.3), P(-0.12, 3.76, 0.32) }, { P(-0.52, 2.72, 0.24), P(-0.12, 3.76, 0.32), P(-0.32, 3.6, 0.24) } }), q[3], 60 },
				{ heap(0.56, 0.56, { { 1, 0.02 } }, 8, 0.06), gold(0.8), 60, CF(0, 3.98, 0.14) }, { heap(0.32, 0.38, { { 1, 0 }, { 0.7, 0.1 } }, 7, 0.14), c(206, 150, 112), 88, CF(0, 3.94, 0.22) },
				{ leaves({ { P(-0.17, 4.06, 0.36), P(-0.05, 4.06, 0.38), P(-0.17, 4.26, 0.34) }, { P(-0.06, 4.06, 0.38), P(0.06, 4.06, 0.38), P(0, 4.3, 0.36) }, { P(0.05, 4.06, 0.38), P(0.17, 4.06, 0.36), P(0.17, 4.26, 0.34) }, { P(0.3, 2.9, 0.36), P(0.36, 2.9, 0.36), P(0.33, 3.86, 0.36) } }), gold(0.9), 60 },
			})
		end
		for i = 2, n do
			local place = stand((i - 0.5) * step)
			place:mesh("henry.lilyplate", lilyPlate, ALL, "Gloss")
			place:mesh("henry.lily", lily, ALL, "Glossy")
			place:mesh("henry.king" .. (i - 1), function() return king(kings[i - 1]) end, ALL, "Glossy") -- a little painting, studs would cover the king
			place:mesh("henry.lilyblue", function() local list = {}; oval(list, CF(LX, LY, 0.22), 0.76, 0.76, SKYTONE, 9); return tint(list) end, SKY, "Glossy")
		end

		---------------- the broken lily: a rough stump, empty places where pearls sat, a bent wire and one pearl that still hangs on
		local stump = stand(step / 2)
		stump:mesh(clean and "henry.cut" or "henry.stump", function()
			local low = { { 1.44, -0.22 }, { 1.4, 0.06 }, { 0.8, 0.28 }, { 0.56, 0.6 }, { 0.7, 0.92 }, { 1.28, 0.57 }, { 1.85, 0.52 }, { 2.37, 0.76 }, { 2.69, 1.22 } }
			local torn = clean and { { 2.74, 1.5 }, { 1.4, 1.5 }, { 0, 1.5 }, { -1.4, 1.5 }, { -2.74, 1.5 } }
				or { { 2.78, 1.78 }, { 2.6, 1.42 }, { 2.4, 1.5 }, { 2.3, 2.08 }, { 2.1, 2.0 }, { 2.0, 1.5 }, { 1.64, 1.34 }, { 1.5, 1.66 }, { 1.2, 1.42 }, { 1.12, 1.96 }, { 0.84, 2.34 }, { 0.74, 1.7 }, { 0.58, 1.8 }, { 0.5, 2.5 }, { 0.2, 3.02 }, { 0.12, 2.1 }, { -0.08, 1.94 }, { -0.24, 2.34 }, { -0.42, 1.66 }, { -0.82, 1.5 }, { -1.04, 1.86 }, { -1.2, 1.28 }, { -1.6, 1.08 }, { -1.84, 1.56 }, { -2.1, 1.34 }, { -2.22, 0.98 }, { -2.5, 1.2 }, { -2.7, 1.56 } }
			local pts, line_ = table.clone(low), {}
			for i, p in torn do table.insert(pts, p); line_[i] = V(p[1], p[2] - 0.045, 0.275) end
			for i = #low, 1, -1 do table.insert(pts, { -low[i][1], low[i][2] }) end
			local function warp(p) return CF(p.X, p.Y, p.Z + (clean and 0 or 0.42 * max(p.Y - 1.1, 0) * sin(p.X * 2.6 + 0.6))) end -- the torn tips are bent to the front and to the back
			local list = { { slab(pts, 0.26), function(_, p, m) if abs(m.Z) > 0.9 then return gold((m.Z > 0 and 0.62 or 0.46) + 0.05 * sin(p.X * 5)) end return p.Y > 0.95 and m.Y > -0.4 and abs(p.X) < 2.72 and c(112, 66, 20) or gold(0.3 + 0.52 * mirror(m)) end, 30, warp } }
			table.insert(list, { strip(line_, clean and 0.05 or 0.06), c(66, 38, 14), 60, warp }) -- the break is darker, there the gold was never polished
			for _, q in { 1, -1 } do
				edge(list, { { q * 0.46, 1.1 }, { q * 0.52, 0.62 }, { q * 0.76, 0.3 }, { q * 1.36, 0.09 } }, 0.26)
				edge(list, { { q * 2.6, 1.3 }, { q * 2.34, 0.82 }, { q * 1.85, 0.58 }, { q * 1.3, 0.63 } }, 0.24)
			end
			for _, q in { { -LX, -150 }, { -LX, -112 }, { -LX, -74 }, { LX, -62 } } do local a = rad(q[2]); table.insert(list, { drop(0.46, 0.36, 7), WHITE, 180, CF(q[1] + cos(a) * 0.79, LY + sin(a) * 0.79, 0.24) }) end
			for _, a in { -28, -96, -130 } do table.insert(list, { heap(0.34, 0.34, { { 1, 0.02 }, { 0.8, 0.06 } }, 7, 0.01), function(_, _, m) return m.Z > 0.95 and c(40, 24, 10) or gold(0.3) end, 20, CF(LX + cos(rad(a)) * 0.79, LY + sin(rad(a)) * 0.79, 0.25) }) end
			pearls(list, 0.72, { { 0, 1.02 } }, 0.26)
			set(list, 0, 0.24, 0.24, 0.52, 0.52, red, 7)
			return tint(list)
		end, ALL, "Glossy")
		local ending = V(1.86, 2.95, 1.2)
		stump:mesh("henry.wire", function()
			return tint({ { G.tube({ V(0.7, 1.4, 0.24), V(0.8, 2.3, 0.5), V(1.05, 3.0, 0.75), V(1.5, 3.3, 1.02), ending }, { 0.13, 0.12, 0.11, 0.1, 0.07 }, { n = plain and 3 or 5 }), function(i, _, m) return gold(0.6 + 0.25 * m.Y + (i % 4 < 2 and 0.12 or -0.12)) end, 60 } })
		end, ALL, "Glossy")
		local hook = at(R - 0.1, step / 2, TOP) * rx(LEAN) * ending
		local loose = crown:limb("Loose pearl", CF(hook) * ry(step / 2), "turn z 9 2.6; turn x 5 3.4")
		loose:mesh("henry.string", function() return G.tube({ V(0, 0.05, 0), V(0, -0.62, 0) }, 0.05, { n = 4 }) end, SHADE, "Glossy")
		loose:ball(0, -0.92, 0, 0.74, c(204, 194, 180), "Glossy")

		---------------- polished ball and cross on top
		crown:ball(0, 12.86, 0, 2.4, c(182, 118, 14), "Gloss")
		crown:mesh("henry.foot", function()
			local foot = { { 1.5, 11.5 }, { 1.5, 11.76 }, { 1.2, 11.9 }, { 0.7, 12.0 } }
			return tint({ { G.lathe(foot, { n = plain and 10 or 20 }), giltRing(0.8), 40 } })
		end, ALL, "Gloss")
		crown:mesh("henry.top", function()
			local t = twin({ { 0, 3.62 }, { 0.52, 3.7 }, { 0.4, 3.24 }, { 0.36, 2.66 }, { 0.9, 2.7 }, { 1.34, 2.84 }, { 1.27, 2.3 }, { 1.34, 1.76 }, { 0.9, 1.9 }, { 0.36, 1.94 }, { 0.36, 0.9 }, { 0.44, 0.4 }, { 0.72, 0 }, { 0, 0 } })
			return tint({ { G.move(G.extrude(t, 0.44, { bevel = 0.08 }), CF(0, 13.92, 0)), function(_, _, m) return abs(m.Z) > 0.9 and gold(0.56) or gold(0.62 + 0.34 * m.Y) end, 20 } })
		end, ALL, "Glossy") -- its arms are half a stud wide: only cut off studs would fit on it
	end)

	---------------------------------------------------------------- EMPRESS EUGENIA: a wide golden pumpkin. Eight birds lift their wings up to the ball, palm leaves of diamonds stand between them
	Items.add("empresseugenia", { name = "Empress Eugenia", family = "Crowns", level = "Epic", yaw = -10 }, function(s)
		plain = s.rec ~= nil
		local n = s:check("count", 8, 6)
		local STONE = s:check("color", c(8, 118, 62), c(24, 62, 190))
		local label = s:check("label", "EUGENIA", "EUGENA")
		local same = s:check("seams", false, true)
		local step = 360 / n
		local DIAMOND, VELVET, BLOCK = c(228, 231, 232), c(108, 16, 24), c(18, 28, 76)
		local R, BAND = 6.4, 2.6
		-- the block: blue velvet with gold edges and a name plate
		s:mesh("eug.block", function() return G.extrude(G.roundRect(15.6, 15.6, 1.6, plain and 2 or 4), 3.2, { bevel = 0.35, up = true }) end, BLOCK, "Stud")
		s:mesh("eug.blockline", function()
			local a, b = {}, {}
			for _, p in G.roundRect(15.5, 15.5, 1.6, plain and 2 or 4) do local x, y = p[1] or p.X, p[2] or p.Y; table.insert(a, V(x, 0.32, y)); table.insert(b, V(x * 0.966, 3.1, y * 0.966)) end
			return tint({ { G.tube(a, 0.3, { n = 6, closed = true }), giltRing(0.85), 80 }, { G.tube(b, 0.16, { n = 5, closed = true }), giltRing(0.85), 80 } })
		end, ALL, "Glossy")
		nameplate(s, "eug.plate", CF(0, 1.68, 7.86), 9, 2, label)

		-- everything on the cap is drawn flat: x along the ring, y = the way up along the cap from the band (0) to the ball (L)
		local crown = s:turn(CF(0, 3.2, 0))
		local line, L = path({ { 6.15, BAND - 0.1 }, { 7.12, 4.2 }, { 7.66, 6.05 }, { 7.62, 7.7 }, { 6.72, 8.98 }, { 4.6, 9.6 }, { 1.5, 9.7 } })
		local over = capAt(line, L)
		crown:mesh("eug.velvet", function() return turned(function(t) local r, y = line(t); return r - 0.12, y - 0.1 end, plain and 24 or 36, plain and 8 or 10) end, VELVET, "Stud", { crease = 70 })
		crown:mesh("eug.band", function() -- two channels for the stones, fine ribs between them
			local p = { { R - 0.5, 0 }, { R + 0.18, 0 }, { R + 0.18, 0.1 }, { R + 0.04, 0.14 }, { R + 0.04, 0.68 }, { R + 0.14, 0.72 }, { R + 0.14, 0.8 } }
			for i = 0, plain and 1 or 3 do local y, h = 0.82 + i * (plain and 0.54 or 0.27), plain and 0.54 or 0.27; table.insert(p, { R - 0.04, y + h * 0.1 }); table.insert(p, { R + 0.08, y + h * 0.6 }) end
			for _, q in { { R + 0.14, 1.92 }, { R + 0.14, 1.98 }, { R + 0.04, 2.02 }, { R + 0.04, 2.5 }, { R + 0.18, 2.52 }, { R + 0.18, BAND }, { R - 0.5, BAND } } do table.insert(p, q) end
			return tint({ { G.lathe(p, { n = plain and 24 or 40, closed = true }), function(_, q, m)
				local d = facing(q, m)
				if d.Z > 0.9 and (q.Y > 0.14 and q.Y < 0.68 or q.Y > 2.02 and q.Y < 2.5) then return gold(0.12) end
				return gold(q.Y > 0.8 and q.Y < 1.9 and 0.05 + 0.85 * mirror(d) or mirror(d) + 0.12)
			end, 24 } })
		end, ALL, "Glossy")
		crown:mesh("eug.lines", function()
			local count, cuts, list = plain and 22 or 58, {}, {}
			for k = 1, 4 do cuts[k] = tint({ { plain and stone(1.5, 0.24, 6) or brilliant(0.67, 0.2, 7), spark(k, 0.5), 3 } }) end
			for k = 0, count - 1 do for q, y in { 0.41, 2.26 } do table.insert(list, { cuts[(k * 3 + q) % 4 + 1], nil, nil, at(R + 0.03, (k + q / 2) * 360 / count, y) }) end end
			return tint(list)
		end, DIAMOND, "Glossy")

		-- one bird: chest full of feathers, long neck, head to the side, crest, strong legs, toes over the edge. kind = { side it looks to, size of the crest, head up or down }
		local function bird(kind)
			local dir, crest, lift = kind[1], kind[2], kind[3]
			local W = G.curve({ { 3.8, 0.46 }, { 4.2, 0.72 }, { 4.9, 0.92 }, { 5.6, 1.05 }, { 6.0, 1.03 }, { 6.35, 0.8 }, { 6.75, 0.55 } })
			local Z = G.curve({ { 3.8, 7.5 }, { 4.6, 7.76 }, { 5.5, 7.96 }, { 6.2, 8.02 }, { 6.75, 8.08 } })
			local N, K, rows = plain and 3 or 8, plain and 4 or 9, {}
			for j = 0, N - 1 do for b = 0, 1 do
				local y, row = 3.85 + 2.85 * (j + b * 1.06) / N, {}
				local r = W(y) * (b == 0 and 1.05 or 0.96) + (b == 0 and 0.05 or 0)
				for k = 0, K do local a = rad(-112 + 224 * k / K); row[k + 1] = V(sin(a) * r, y - (b == 0 and not plain and (k + j) % 2 == 0 and 0.15 or 0), Z(y) + cos(a) * r * 0.84) end
				table.insert(rows, row)
			end end
			local function ring(y, w, z) local t, m = {}, plain and 6 or 10; for k = 1, m do local a = 2 * pi * (k - 0.5) / m; t[k] = V(sin(a) * w + (y > 7 and 0.08 * dir * (y - 7) or 0), y, z + cos(a) * w * 1.04) end; return t end
			local d, e, up = V(0.93 * dir, 0, 0.37), V(-0.37 * dir, 0, 0.93), V(0, 1, 0) -- where it looks, the side of the head towards the front
			local mid = V(0.06 * dir, 7.68 + lift, 8.24)
			local list = {
				{ sheet(rows), function(i, _, m) return gold(floor((i - 1) / (2 * K)) % 2 == 1 and 0.12 or 0.8 * mirror(m) + (i % 2 == 1 and 0.08 or -0.1) + 0.03 * sin(i * 5.3)) end, 40 }, -- the tip of every feather is brighter
				{ G.loft({ ring(6.5, 0.64, 8.07), ring(6.86, 0.5, 8.13), ring(7.22, 0.46, 8.18), ring(7.52 + lift, 0.55, 8.22), ring(7.78 + lift, 0.55, 8.22), ring(7.98 + lift, 0.4, 8.2) }), function(i, _, m) return gold(0.8 * mirror(m) + 0.09 + 0.06 * sin(i * 4.1)) end, 50 },
				{ G.tube({ mid + d * 0.36 + up * 0.02, mid + d * 0.72 + up * 0.04, mid + d * 0.98 - up * 0.1, mid + d * 1.02 - up * 0.38 }, { 0.27, 0.2, 0.12, 0.02 }, { n = 5 }), gilt(0.8, 0.02), 50 },
			}
			if not plain then
				for q = -1, 1, 2 do table.insert(list, { G.move(heap(0.25, 0.27, { { 1, 0 }, { 0.7, 0.06 } }, 6, 0.09), CFrame.fromMatrix(mid + d * 0.22 + e * (0.49 * q) + up * 0.1, up:Cross(e * q), up, e * q)), c(24, 12, 4), 80 }) end
				for k = 0, 2 do
					local q = rad(-34 + k * 34)
					local w, o = up * sin(q) - d * cos(q), mid - d * 0.3 + up * (0.06 * k - 0.02)
					table.insert(list, { G.tube({ o, o + w * (0.26 + 0.16 * crest), o + w * (0.4 + 0.4 * crest) + up * 0.08 }, { 0.2, 0.15, 0.02 }, { n = 4 }), gilt(0.9, k % 2 * -0.12), 40 })
				end
			end
			for _, q in { 1, -1 } do
				table.insert(list, { G.tube({ V(q * 0.46, 4.34, 7.66), V(q * 0.5, 3.92, 7.66), V(q * 0.53, 3.42, 7.46), V(q * 0.53, 3.0, 7.16), V(q * 0.53, 2.72, 7.0) }, { 0.28, 0.44, 0.43, 0.27, 0.12 }, { n = plain and 5 or 7 }), gilt(0.8, 0, 0.09), 60 })
				if not plain then for k = -1, 1 do table.insert(list, { G.tube({ V(q * 0.53 + k * 0.06, 2.8, 6.98), V(q * 0.53 + k * 0.23, 2.5, 7.0), V(q * 0.53 + k * 0.3, 2.08, 6.84) }, { 0.11, 0.11, 0.02 }, { n = 3 }), gilt(0.9), 50 }) end end
			end
			-- the gold frame of the green stone below it
			table.insert(list, { G.move(G.lathe({ { 0.86, 0 }, { 0.86, 0.2 }, { 0.76, 0.32 }, { 0.64, 0.28 }, { 0.64, 0 } }, { n = 4, closed = true }), at(R + 0.02, 0, 1.34) * rx(90)), gilt(), 20 })
			local m = tint(list)
			for i, p in m.v do if p.Y > BAND then m.v[i] = V(p.X, BAND + (p.Y - BAND) * 0.92, p.Z + 0.13 * min((p.Y - BAND) / 2, 1)) end end -- drawn a little too tall: seven parts of the wall, the photo says two thirds
			return m
		end
		-- a pair of wings, laid along the cap. Feathers hang from a smooth arm to the outside, each one lies on the next. count = 0: smooth
		local inside = G.curve({ { 1.5, 0.6 }, { 3.6, 0.86 }, { 4.6, 0.84 }, { 5.4, 0.68 }, { 6.2, 0.47 }, { 7.4, 0.33 }, { 9, 0.23 }, { 12.4, 0.13 } })
		local wide = G.curve({ { 1.5, 0.8 }, { 2.2, 1.14 }, { 3.0, 1.46 }, { 4.0, 1.72 }, { 5.0, 1.76 }, { 6.4, 1.56 }, { 8, 1.2 }, { 9.6, 0.86 }, { 11.2, 0.56 }, { 12.4, 0.34 } })
		local JOINT = CF(0, 4.42, 7.52)
		local function wings(count, long, seed)
			local list, back = {}, JOINT:Inverse()
			local function lay(p) return back * over(p) end
			local LIFT = { 0.34, 0.46, 0.26 } -- height of a wing at the arm, in the middle and near the edge
			for _, side in { 1, -1 } do
				if count == 0 then -- six plates, each one starts a hair below the last: so all of them get whole studs. In one piece the grid would cut them off, because a wing is bent and gets narrow
					for k = 0, 5 do
						local rows = {}
						for h = 0, 2 do
							local y, low = 1.7 + (long - 1.7) * (k + h / 2) / 6, k > 0 and h == 0 and 0.02 or 0
							local a, b = inside(y), wide(y)
							rows[h + 1] = { V(side * a, y - low, 0.34 - low), V(side * (a + (b - a) * 0.4), y - low, 0.46 - low), V(side * (a + (b - a) * 0.78), y - low, 0.36 - low), V(side * b, y - low, 0.04 - low) }
						end
						table.insert(list, { sheet(rows), gilt(), 60, lay })
					end
				else
					local m = { v = {}, f = {} }
					local function edge(i) -- the line between feather i - 1 and feather i
						local t = i / count
						local y = 2.25 + (long - 2.25) * (t + 0.24 * t * (1 - t))
						local low = y - 0.22 - 0.5 * (1 - t)
						return inside(y), y, wide(low), low
					end
					for i = 0, count - 1 do
						local a, y, b, l = edge(i)
						local a2, y2, b2, l2 = edge(i + 1)
						local own = seed and 0.05 * sin(i * 2.7 + seed * 2 + side) or 0
						local first = #m.v
						local function put(x, h, z) table.insert(m.v, V(side * x, h, z)) end
						for k, u in { 0, 0.45, 0.92 } do put(a + (b - a) * u, y + (l - y) * u, LIFT[k] + 0.1) end -- 1 to 3: the lower edge lies on top
						put(b + 0.1 + own, l + (l2 - l) * 0.22, 0.2); put(b + 0.09 + own, l + (l2 - l) * 0.64, 0.14) -- 4, 5: the round tip
						for k, u in { 0.92, 0.45, 0 } do put(a2 + (b2 - a2) * u, y2 + (l2 - y2) * u, LIFT[4 - k] - 0.04) end -- 6 to 8: the upper edge goes under the next feather
						for k, u in { 0, 0.45, 0.92 } do put(a + (b - a) * u, y + (l - y) * u, LIFT[k] - 0.06) end -- 9 to 11: the step down to the feather below
						put(b + 0.1 + own, l + (l2 - l) * 0.22, 0)
						for _, t in { { 1, 2, 7 }, { 1, 7, 8 }, { 2, 3, 6 }, { 2, 6, 7 }, { 3, 4, 5 }, { 3, 5, 6 }, { 9, 10, 2 }, { 9, 2, 1 }, { 10, 11, 3 }, { 10, 3, 2 }, { 11, 12, 4 }, { 11, 4, 3 } } do table.insert(m.f, { t[1] + first, t[2] + first, t[3] + first }) end
					end
					table.insert(list, { m, function(i, mid_, k)
						local q, feather = (i - 1) % 12, floor((i - 1) / 12)
						return gold(q > 5 and 0.1 or 0.92 * mirror(k) - 0.08 + 0.22 * math.exp(-((mid_.Y - 6) / 2.4) ^ 2) + 0.05 * sin(feather * 2.6 + (seed or 0)) + (q > 3 and 0.1 or q % 2 == 0 and 0.07 or -0.11))
					end, 16, lay })
				end
				local arm = {}
				for k = 0, plain and 5 or 8 do local y = 3.4 + (L - 3.45) * k / (plain and 5 or 8); table.insert(arm, V(side * inside(y), y, 0.26)) end
				table.insert(list, { vine(arm, 0.12, 0.36), gilt(1, 0.12), 60, lay })
			end
			return tint(list)
		end
		local kinds = same and { { 1, 0.8, 0 } } or { { 1, 0.9, 0 }, { -1, 0.6, 0.05 }, { 1, 0.65, -0.06 }, { -1, 1, 0.02 } }
		for i = 0, n - 1 do
			local place, k = crown:turn(ry(i * step)), i % #kinds + 1
			place:mesh("eug.bird" .. (same and "same" or k), function() return bird(kinds[k]) end, ALL, "Glossy") -- feathers are narrower than half a stud
			local wing = plain and place:turn(JOINT) or place:limb("Wings" .. i, JOINT, "turn x 2.6 5 up " .. i / n)
			local count, long = plain and 5 or k % 2 == 1 and 18 or 16, k % 2 == 1 and L - 0.35 or L - 0.6
			if same then count = 0 end
			wing:mesh("eug.wings" .. (same and "smooth" or k % 2 == 1 and "a" or "b"), function() return wings(count, long, 1 + k % 2) end, ALL, same and "Gloss" or "Glossy")
			place:mesh("eug.square", function() return glitter(G.move(G.lathe({ { 0.64, 0 }, { 0.64, 0.2 }, { 0.36, 0.42 } }, { n = 4 }), at(R + 0.02, 0, 1.34) * rx(90)), 8, 0.62) end, STONE, "Glossy")
		end

		-- palm leaves between the birds: rows of round stones on a gold leaf, below them a fan of six curls around a big stone
		local broad = G.curve({ { 3.4, 0.4 }, { 4.2, 0.76 }, { 5.4, 0.93 }, { 6.6, 0.9 }, { 8.2, 0.72 }, { 10, 0.5 }, { 12.3, 0.24 } })
		local curls = {
			{ { 0.24, 2.16 }, { 0.46, 2.54 }, { 0.76, 3.0 }, { 0.87, 3.46 }, { 0.72, 3.78 }, { 0.5, 3.72 } },
			{ { 0.54, 1.88 }, { 0.8, 2.02 }, { 1.06, 2.24 }, { 1.24, 2.6 }, { 1.1, 2.88 }, { 0.9, 2.8 } },
			{ { 0.6, 1.4 }, { 0.84, 1.34 }, { 1.1, 1.42 }, { 1.27, 1.7 }, { 1.14, 1.95 }, { 0.95, 1.88 } },
		}
		local GILDED = c(196, 150, 66)
		local function palm() -- all that glitters
			local list = {}
			local function put(x, y, d, seed, z, k) table.insert(list, { G.move(k and brilliant(d, k, 9) or stone(d, d * 0.36, plain and 4 or 6), CF(x, y, z or 0.16)), spark(seed, 0.45), 3, over }) end
			local y, k = 4.1, 0
			while y < L - 0.9 do
				local w, pitch = broad(y), (0.62 - 0.022 * (y - 4.1)) * (plain and 1.9 or 1)
				for _, q in { 1, -1 } do
					local far = w + 0.02
					if not plain and w > 0.3 then -- the gold leaflet under the row of stones
						local m, a, b = { v = { V(q * w * 0.5, y + w * 0.25, 0.17) }, f = {} }, V(q * 0.05, y + 0.02, 0), V(q * (w - 0.1), y + (w - 0.1) * 0.5, 0)
						local e = V(-0.447 * q, 0.894, 0) * (pitch * 0.47)
						for _, p in { a - e, b - e, b - e * 0.6 + V(q * 0.12, 0.06, 0), b + e * 0.6 + V(q * 0.12, 0.06, 0), b + e, a + e } do table.insert(m.v, p + V(0, 0, 0.13)) end
						for h = 1, 6 do table.insert(m.f, { 1, 1 + h, 2 + h % 6 }) end
						table.insert(list, { m, GILDED, 80, over })
					end
					for j = 0, plain and 0 or w > 0.7 and 2 or w > 0.42 and 1 or 0 do
						local d = plain and w or pitch * (j == 1 and 0.86 or j == 0 and 0.8 or 0.68)
						put(q * max(far - d / 2, d * 0.34), y + (far - d / 2) * 0.5, d, k * 7 + j * 3 + q, 0.19)
						far -= d * 0.8
					end
				end
				y += pitch
				k += 1
			end
			put(0, L - 0.55, 0.42, 91)
			for j, q in { { 2.56, 0.32 }, { 2.94, 0.46 }, { 3.46, 0.58 }, { 3.96, 0.42 } } do if not plain or j == 3 then put(0, q[1], q[2] * (plain and 2 or 1), 40 + j, 0.24) end end
			put(0, 1.5, 0.96, 50, 0.22, 0.28)
			if not plain then
				put(0, 0.74, 0.3, 51); put(0, 0.4, 0.34, 52)
				for _, q in { 1, -1 } do for j, line_ in curls do
					local pts = {}
					for h, p in line_ do pts[h] = V(p[1] * q, p[2], 0.14) end
					table.insert(list, { vine(pts, { 0.1, 0.16, 0.21, 0.22, 0.18, 0.1 }, 0.1), GILDED, 60, over })
					for h, p in pts do pts[h] = p + V(0, 0, 0.07) end
					table.insert(list, { vine(pts, { 0.05, 0.1, 0.15, 0.16, 0.12, 0.05 }, 0.17), spark(60 + j + q, 0.45), 3, over })
					put(pts[6].X, pts[6].Y, 0.4, 70 + j + q, 0.2)
				end end
			else for _, q in { 1, -1 } do put(q * 0.8, 2.9, 0.9, 60, 0.1); put(q * 0.95, 1.8, 0.8, 61, 0.1) end end
			-- the round flower on the band
			for j = 1, plain and 0 or 9 do table.insert(list, { stone(0.44, 0.17, 6), spark(80 + j, 0.45), 3, function(p) return at(R, 0, 1.34) * rz(j * 40) * CF(0, 0.56, 0.2) * CF(p) end }) end
			table.insert(list, { brilliant(plain and 1.4 or 0.72, 0.34, 9), spark(90, 0.5), 3, function(p) return at(R, 0, 1.34) * CF(0, 0, 0.24) * CF(p) end })
			return tint(list)
		end
		local function frame() -- all the gold around it
			local list, leaf, ws = {}, {}, {}
			for k = 0, plain and 5 or 11 do local y = 3.3 + (L - 3.6) * k / (plain and 5 or 11); table.insert(leaf, V(0, y, 0.02)); ws[k + 1] = max(broad(y) - 0.02, 0.1) end
			table.insert(list, { vine(leaf, ws, 0.1), gold(0.16), 60, over })
			local rib = {}
			for k = 0, plain and 3 or 9 do table.insert(rib, V(0, 4 + (L - 4.6) * k / (plain and 3 or 9), 0.12)) end
			table.insert(list, { vine(rib, 0.075, 0.24), gilt(1, 0.1), 60, over })
			table.insert(list, { G.move(kite(0.76, 2.1, 0.16), CF(0, 3.3, 0.1)), gilt(0.9), 20, over })
			table.insert(list, { G.move(heap(1.34, 1.34, { { 1, 0 }, { 0.98, 0.24 }, { 0.84, 0.34 }, { 0.7, 0.2 } }, plain and 6 or 10), CF(0, 1.5, 0)), gilt(), 40, over })
			for _, q in { 1, -1 } do
				table.insert(list, { G.move(heap(1.0, 1.0, { { 1, 0 }, { 0.98, 0.14 }, { 0.86, 0.22 }, { 0.76, 0.14 } }, plain and 6 or 9), CF(q * 1.18, 0.6, 0)), gilt(), 40, over })
				if not plain then table.insert(list, { vine({ V(q * 0.16, 1.1, 0.1), V(q * 0.2, 0.66, 0.1), V(q * 0.34, 0.32, 0.12), V(q * 0.62, 0.12, 0.14) }, 0.1, 0.16), gilt(), 60, over }) end
			end
			table.insert(list, { G.move(G.extrude(G.circle(0.84, plain and 8 or 14), 0.3, { bevel = 0.08 }), at(R + 0.04, 0, 1.34)), gilt(0.9), 30 })
			return tint(list)
		end
		for i = 0, n - 1 do
			local place = crown:turn(ry((i + 0.5) * step))
			place:mesh("eug.palmgold", frame, ALL, "Glossy")
			place:mesh("eug.palmgreen", function()
				local list = {}
				for _, q in { 1, -1 } do table.insert(list, { G.move(brilliant(0.8, 0.2, plain and 5 or 8, 0.6), CF(q * 1.18, 0.6, 0.12)), spark(5 + q, 0.6), 3, over }) end
				return tint(list)
			end, STONE, "Glossy")
			place:mesh("eug.palm", palm, DIAMOND, "Glossy")
			if not plain then -- a sparkle jumps from leaf to leaf
				local where = over(V(0.3, 6.4, 0.95)).Position
				place:limb("Sparkle" .. i, nil, "frame " .. (i + 1) .. " " .. n .. " " .. n * 0.45):mesh("eug.sparkle", function()
					local star_ = G.extrude(G.star(4, 0.72, 0.12), 0.1)
					return G.move(G.join(star_, G.move(star_, ry(90))), CF(where) * rx(-20))
				end, c(255, 255, 255), "Neon")
			end
		end

		-- ball of diamonds with a green belt, a star on top
		local top = crown:turn(CF(0, -0.65, 0))
		top:mesh("eug.collar", function()
			local list = { { G.lathe({ { 1.3, 10.2 }, { 1.78, 10.3 }, { 1.7, 10.52 }, { 1.1, 10.8 }, { 1.0, 11 } }, { n = 16 }), giltRing(0.8), 40 } }
			if not plain then for k = 0, 15 do table.insert(list, { stone(0.46, 0.2, 6), spark(k + 1, 0.5), 3, function(p) return at(1.6, k * 22.5, 10.46) * rx(-24) * CF(p) end }) end end
			return tint(list)
		end, ALL, "Glossy")
		local ball, B = top:limb("Ball", CF(0, 12.1, 0), "spin y 9"), 1.64
		ball:mesh("eug.ball", function()
			local p = {}
			for i = 0, 6 do local q = rad(-90 + 30 * i); p[i + 1] = { max(cos(q) * (B - (plain and 0 or 0.12)), 0), sin(q) * (B - (plain and 0 or 0.12)) } end
			if plain then return glitter(G.lathe(p, { n = 10 }), 11, 0.6) end
			local list, seed = { { G.lathe(p, { n = 14 }), gold(0.14), 80 } }, 0
			for _, row_ in { { 17, 20 }, { 34, 17 }, { 51, 13 }, { 67, 8 }, { -17, 20 }, { -34, 17 }, { -51, 13 } } do for k = 1, row_[2] do
				seed += 1
				table.insert(list, { stone(0.5, 0.17, 6), spark(seed, 0.45), 3, function(p) return ry((k + (abs(row_[1]) == 34 and 0.5 or 0)) * 360 / row_[2]) * rx(-row_[1]) * CF(0, 0, B - 0.14) * CF(p) end })
			end end
			return tint(list)
		end, DIAMOND, "Glossy")
		ball:mesh("eug.belt", function()
			local list, one = {}, cut(0.52, 0.5, 0.26)
			for k = 0, plain and 9 or 19 do table.insert(list, { one, spark(k + 3, 0.6), 3, function(p) return ry(k * (plain and 36 or 18)) * CF(0, 0, B - 0.06) * CF(plain and p * V(2, 1, 1) or p) end }) end
			for k = 1, 8 do table.insert(list, { one, spark(k + 40, 0.6), 3, function(p) return rz(-90 + k * 20) * CF(0, B - 0.06, 0) * rx(-90) * CF(p) end }) end
			return tint(list)
		end, STONE, "Glossy")
		ball:mesh("eug.stem", function() return tint({ { G.lathe({ { 0.5, 1.46 }, { 0.5, 1.7 }, { 0.2, 1.84 }, { 0.16, 2.5 }, { 0, 2.5 } }, { n = 8 }), giltRing(0.9), 40 } }) end, ALL, "Glossy")
		-- a dark wall behind the ribs of the band. The kit takes a few triangles out of the ribs, there one looked right through the crown. It turns with the ball (nobody sees that), as a part of the crown itself it would be taken out too
		ball:mesh("eug.lining", function()
			local r, rows = R - 0.12, { {}, {} }
			for k = 0, 30 do for i, y in { -10.78, -9.48 } do rows[i][k + 1] = V(2 * pi * r * k / 30, y, 0) end end
			return tint({ { sheet(rows), gold(0.14), 60, ringAt(r) } })
		end, ALL, "Glossy")
		ball:mesh("eug.star", function() -- points to all six sides, so it is a star from everywhere
			local m, q = { v = {}, f = {} }, 0.32
			for _, w in { { V(0, 1, 0), 1.4 }, { V(0, -1, 0), 1.1 }, { V(1, 0, 0), 1.16 }, { V(-1, 0, 0), 1.16 }, { V(0, 0, 1), 1.16 }, { V(0, 0, -1), 1.16 } } do
				local a = w[1]
				local b = abs(a.Y) > 0.5 and V(1, 0, 0) or V(0, 1, 0)
				local e = a:Cross(b)
				local first = #m.v
				for _, k in { { 1, 1 }, { -1, 1 }, { -1, -1 }, { 1, -1 } } do table.insert(m.v, V(0, 3.1, 0) + a * q + b * (k[1] * q) + e * (k[2] * q)) end
				table.insert(m.v, V(0, 3.1, 0) + a * w[2])
				for k = 1, 4 do table.insert(m.f, { first + k, first + k % 4 + 1, first + 5 }) end
			end
			local rays = { v = {}, f = {} } -- short golden rays between them
			for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
				local a = V(x, y, z).Unit
				local b = a:Cross(V(0, 1, 0)).Unit
				local e, first = a:Cross(b), #rays.v
				for k = 0, 2 do local h = rad(k * 120); table.insert(rays.v, V(0, 3.1, 0) + a * 0.3 + (b * cos(h) + e * sin(h)) * 0.24) end
				table.insert(rays.v, V(0, 3.1, 0) + a * 0.94)
				for k = 1, 3 do table.insert(rays.f, { first + k, first + k % 3 + 1, first + 4 }) end
			end end end
			return tint({ { m, spark(9, 0.4), 3 }, { rays, c(222, 160, 40), 3 } })
		end, DIAMOND, "Glossy")
	end)

	---------------------------------------------------------------- NINE DRAGON CROWN: green cap full of pearls and blue feathers, nine golden dragons on top, long flaps with pearls behind
	Items.add("ninedragoncrown", { name = "Nine Dragon Crown", family = "Crowns", level = "Legendary", yaw = -14 }, function(s)
		plain = s.rec ~= nil
		local dragons = s:check("count", 9, 8)
		local CLOTH = s:check("color", c(24, 78, 54), c(32, 60, 158))
		local number = s:check("label", "9", "6")
		local painted = s:check("seams", false, true)
		local BLUE, LIGHT, NAVY, PALE, INK = c(14, 56, 110), c(28, 84, 142), c(32, 30, 78), c(84, 128, 164), c(16, 26, 52) -- kingfisher feathers: dark, light, the violet ones, their edges. INK = the cloth of the flaps
		local OLD = c(143, 134, 113) -- pearls that lay in a tomb for 340 years
		local function grain(i) local k = 0.84 + 0.28 * (i * 0.618 % 1); return Color3.new(OLD.R * k, OLD.G * k, OLD.B * k) end -- no two are the same
		local red, blue = jewel(c(78, 2, 14), c(172, 24, 46)), jewel(c(12, 18, 56), c(50, 70, 142)) -- the two kinds of stones
		local HIGH = 11.4 -- the cap stands so high, the flaps need room
		-- everything on the cap is drawn flat: x along the ring, y = the way up along the cap from the band (0) to the top (L)
		local line, L = path({ { 6.0, 1.7 }, { 6.35, 3.9 }, { 6.46, 6.1 }, { 6.2, 8.1 }, { 5.3, 9.9 }, { 3.6, 11.3 }, { 1.6, 11.95 }, { 0.05, 12.05 } })
		local over = capAt(line, L)
		local function lay(x, y, z, turn, a) local r = rz(turn or 0); return function(p) return ry(a or 0) * over(CF(x, y, z) * r * p) * r end end
		-- stand: round block of dark red lacquer, clear tube
		s:mesh("nine.base", function() return G.lathe({ { 5.7, 0.08 }, { 5.9, 0.2 }, { 5.9, 1.35 }, { 5.6, 1.6 }, { 0, 1.6 } }, { n = 40 }) end, c(86, 12, 20), "Stud")
		s:mesh("nine.baserings", function()
			return tint({
				{ G.lathe({ { 5.5, 0 }, { 6.2, 0 }, { 6.2, 0.32 }, { 5.8, 0.42 }, { 5.5, 0.42 } }, { n = 32, closed = true }), giltRing(0.7), 30 }, { G.tube(circle(5.72, 1.52, 32), 0.13, { n = 3, closed = true }), giltRing(0.7), 80 },
				{ G.lathe({ { 1.7, 1.5 }, { 2.3, 1.5 }, { 2.3, 1.8 }, { 1.95, 2.05 }, { 1.7, 2.05 } }, { n = 16, closed = true }), giltRing(0.7), 30 },
			})
		end, ALL, "Glossy")
		s:cyl(0, 1.6, 0, 3.3, HIGH - 1.4, c(206, 232, 244), "Gloss", { t = 0.62 }) -- not Glass: in the running game it bends the view and the flaps behind it are gone

		local cap = s:turn(CF(0, HIGH, 0))
		cap:mesh("nine.cap", function() return turned(line, plain and 24 or 32, plain and 8 or 10) end, CLOTH, "Stud", { crease = 70 })
		cap:mesh("nine.under", function() return G.lathe({ { 0, 0.12 }, { 6.0, 0.12 }, { 6.0, 0.3 }, { 0, 0.3 } }, { n = 16 }) end, c(30, 20, 24), "Smooth")
		cap:mesh("nine.band", function() return G.lathe({ { 5.6, 0 }, { 6.06, 0 }, { 6.06, 1.74 } }, { n = plain and 28 or 36 }) end, c(126, 14, 20), "Stud")
		cap:mesh("nine.edges", function()
			local list = { { G.tube(circle(6.08, 0.1, plain and 28 or 36), 0.2, { n = 4, closed = true }), giltRing(0.7), 80 }, { G.tube(circle(6.08, 1.74, plain and 28 or 36), 0.11, { n = 3, closed = true }), giltRing(0.7), 80 } }
			if plain then table.insert(list, { G.tube(circle(6.2, 2.02, 28), 0.17, { n = 3, closed = true }), OLD, 80 }) end
			return tint(list)
		end, ALL, "Glossy")

		-- red band: gold plate with the number in front, stones in gold and little flowers of pearls
		cap:mesh("nine.plate", function()
			local list = { { G.lathe({ { 1.2, 0 }, { 1.2, 0.22 }, { 1.08, 0.34 }, { 0.94, 0.26 }, { 0, 0.26 } }, { n = 20 }), function(_, p, n) return n.Y > 0.9 and gold(0.68) or gold(0.46 - 0.42 * n.Z) end, 30, at(6.06, 0, 0.9) * rx(90) } } -- far enough out, or the gold ring at the foot of the band looks through it
			if not plain then for k = 0, 11 do table.insert(list, { heap(0.3, 0.3, { { 1, 0 } }, 5, 0.17), gold(0.75), 88, at(6.38, 0, 0.9) * rz(k * 30) * CF(0, 1.08, 0) }) end end
			return tint(list)
		end, ALL, "Glossy")
		cap:text(at(6.37, 0, 1.02), 1.5, 1.3, number, { color = c(112, 8, 18), stroke = false, pad = 0 })
		cap:part(at(6.33, 0, 0.32), 0.7, 0.12, 0.1, c(112, 8, 18), "Smooth")
		local function bezel(w, h, d, n) return heap(w, h, plain and { { 1, 0 }, { 0.8, d } } or { { 1, 0 }, { 0.94, d }, { 0.72, d * 0.8 } }, n or (plain and 6 or 9)) end -- gold ring that holds a stone
		local function gem(w, h, d) return heap(w, h, { { 1, 0 }, { 0.76, d * 0.7 } }, plain and 6 or 9, d) end
		cap:mesh("nine.bandstones", function()
			local list = {}
			for k = 1, 9 do
				local p = at(6.04, k * 36, 0.9)
				table.insert(list, { bezel(1.6, 1.26, 0.4), gilt(0.74), 40, p })
				table.insert(list, { gem(1.32, 1.0, 0.44), k % 2 == 1 and blue or red, 88, p * CF(0, 0, 0.24) })
			end
			if not plain then for k = 0, 9 do for i = 0, 5 do
				local a = rad(i * 72 + 90)
				table.insert(list, { pea(0.4, 0.2, 6), grain(k * 6 + i), 180, at(6.06, k * 36 + 18, 0.9) * (i == 5 and CF(0, 0, 0.04) or CF(cos(a) * 0.35, sin(a) * 0.35, 0)) })
			end end end
			return tint(list)
		end, ALL, "Glossy")
		if not plain then cap:mesh("nine.pearlline", function()
			local list = {}
			for k = 0, 70 do table.insert(list, { pea(0.53, 0.26, 7), grain(k), 180, at(6.06, k * 360 / 71, 2.0) }) end
			return tint(list)
		end, ALL, "Glossy") end

		-- two rows of gem flowers: a stone in gold with a ring of pearls. Between them blue feather eyes with a gold wire around them
		local function flowers(first, second, pearls)
			local list = {}
			local rear_ = pearls == 9
			for r, tone in { first, second } do
				local y = r == 1 and 3.75 or 1.55
				table.insert(list, { bezel(1.5, 1.3, 0.34), gilt(0.74), 40, lay(0, y, 0) })
				table.insert(list, { gem(1.24, 1.06, 0.44), tone, 88, lay(0, y, 0.2) })
				for i = 0, pearls - 1 do
					local a = rad((i + 0.5) * 360 / pearls)
					local d = plain and 0.8 or (rear_ and 0.62 or 0.47) + 0.05 * sin(i * 4.3 + r)
					table.insert(list, { pea(d, d * 0.5, 7), grain(i + r * 5), 180, lay(cos(a) * 1.03, y + sin(a) * 0.95, 0.02) })
				end
			end
			if not plain and not rear_ then -- a small one above them, between the birds
				table.insert(list, { bezel(0.86, 0.8, 0.3, 8), gilt(0.74), 40, lay(0, 5.62, 0) })
				table.insert(list, { heap(0.72, 0.66, { { 1, 0 } }, 8, 0.26), second, 180, lay(0, 5.62, 0.22) })
				for i = 0, 8 do local a = rad(i * 40); table.insert(list, { pea(0.42, 0.21, 7), grain(i), 180, lay(cos(a) * 0.66, 5.62 + sin(a) * 0.63, 0.02) }) end
			end
			return tint(list)
		end
		for i = 0, 9 do
			local odd, rear = i % 2 == 1, i > 3 and i < 7
			cap:turn(ry(i * 36)):mesh("nine.flowers" .. (odd and "b" or "a") .. (rear and "rear" or ""), function() return flowers(odd and blue or red, odd and red or blue, plain and 5 or rear and 9 or 13) end, ALL, "Glossy")
		end
		cap:mesh("nine.top", function() -- one more on the very top
			local up = CF(0, 12.0, 0) * rx(-90)
			local list = { { bezel(1.7, 1.7, 0.4), gilt(0.74), 40, up }, { gem(1.42, 1.42, 0.5), red, 88, up * CF(0, 0, 0.24) } }
			for i = 0, plain and 5 or 11 do local a = rad(i * (plain and 60 or 30)); table.insert(list, { pea(plain and 0.9 or 0.56, 0.28, 7), grain(i), 180, up * CF(cos(a) * 1.12, sin(a) * 1.12, 0) }) end
			return tint(list)
		end, ALL, "Glossy")
		local WIRE = c(190, 136, 52) -- the thin gold edges
		-- feather work: a flat piece, open behind, with a gold wire around it, the field in strokes of slightly different color. Its middle (0, 0) has to see every point of the outline
		local function feather(pts, h, wire, color, vary)
			local m, n, inner = { v = {}, f = {} }, #pts, shrink(pts, wire)
			for _, p in pts do table.insert(m.v, V(p[1], p[2], -0.04)) end
			for _, p in inner do table.insert(m.v, V(p[1], p[2], h)) end
			table.insert(m.v, V(0, 0, h + 0.05))
			for k = 1, n do local j = k % n + 1; table.insert(m.f, { k, j, n + j }); table.insert(m.f, { k, n + j, n + k }) end
			for k = 1, n do table.insert(m.f, { n + k, n + k % n + 1, 2 * n + 1 }) end
			return { m, function(i, _, w)
				if i <= 2 * n then return WIRE:Lerp(c(240, 200, 120), 0.4 * w.Y + 0.1) end
				local k = 1 + (vary or 0.12) * sin(i * 2.4)
				return Color3.new(min(color.R * k, 1), min(color.G * k, 1), min(color.B * k, 1))
			end, 20 }
		end
		local flame = { { 0, -0.95 }, { 0.42, -0.74 }, { 0.6, -0.28 }, { 0.72, 0.4 }, { 0.42, 0.3 }, { 0.38, 0.82 }, { 0.17, 0.62 }, { 0, 1.2 }, { -0.17, 0.62 }, { -0.38, 0.82 }, { -0.42, 0.3 }, { -0.72, 0.4 }, { -0.6, -0.28 }, { -0.42, -0.74 } }
		for i = 0, 9 do
			cap:turn(ry(i * 36 + 18)):mesh("nine.eyes", function()
				local list = {}
				local eye = tint({ feather(flame, 0.16, 0.08, BLUE) })
				for _, y in { 1.3, 3.95 } do
					table.insert(list, { eye, nil, nil, lay(0, y, 0.04) })
					if not plain then table.insert(list, { heap(0.56, 0.84, { { 1, 0.19 } }, 8, 0.25), LIGHT, 20, lay(0, y - 0.24, 0.04) }); table.insert(list, { heap(0.2, 0.44, { { 1, 0.26 } }, 6, 0.3), gold(0.6), 20, lay(0, y - 0.24, 0.04) }) end
				end
				if not plain then -- a small blue flower between the two
					local star_ = {}
					for k = 0, 7 do local a = rad(k * 45); star_[k + 1] = { cos(a) * (k % 2 == 0 and 0.5 or 0.24), sin(a) * (k % 2 == 0 and 0.5 or 0.24) } end
					local one = feather(star_, 0.14, 0.06, LIGHT); one[4] = lay(0, 2.66, 0.04); table.insert(list, one)
					table.insert(list, { pea(0.3, 0.17, 6), OLD, 180, lay(0, 2.66, 0.18) })
				end
				return tint(list)
			end, ALL, "Glossy")
		end

		-- feather clouds in three layers: a wavy top, two gold scrolls, a small foot. Fake: flat, only painted on the cap
		cap:mesh(painted and "nine.cloudspainted" or "nine.clouds", function()
			local puff = twin(plain and { { 0, 1.0 }, { 0.68, 0.76 }, { 1.04, 0.1 }, { 0.36, -0.3 }, { 0.5, -0.8 } } or { { 0.17, 1.0 }, { 0.27, 0.82 }, { 0.5, 0.92 }, { 0.7, 0.74 }, { 0.66, 0.57 }, { 0.92, 0.56 }, { 1.05, 0.3 }, { 1.0, 0 }, { 0.78, -0.24 }, { 0.36, -0.3 }, { 0.56, -0.72 }, { 0.3, -0.86 }, { 0, -0.74 } })
			local list, kinds = {}, {}
			for k, color in { c(20, 70, 128), LIGHT, c(38, 96, 152) } do
				local one = { feather(puff, 0.15, 0.075, color, 0.05) }
				if not plain then for _, q in { 1, -1 } do
					table.insert(one, { strip({ V(q * 0.36, -0.3, 0.17), V(q * 0.36, 0.04, 0.21), V(q * 0.52, 0.32, 0.2), V(q * 0.8, 0.3, 0.19), V(q * 0.84, 0.06, 0.19), V(q * 0.62, 0.02, 0.2) }, { 0.03, 0.04, 0.045, 0.045, 0.04, 0.03 }), WIRE, 80, function(p) return CF(p) end })
				end end
				if not painted then table.insert(one, { layers({ { twin({ { 0.44, 0.84 }, { 0.98, 0.28 }, { 0.5, -0.62 }, { 0, -0.7 } }), 0 } }, 0), color:Lerp(NAVY, 0.4), 60, ry(180) * CF(0, 0, 0.01) }) end -- a back, one can look at them from above
				kinds[k] = tint(one)
			end
			for r, q in { { 9.9, 12, 0.96, 5.6, 10.25, 16 }, { 11.3, 10, 0.92, 4.7, 11.35, 30 }, { 12.8, 5, 0.98, 2.5, 12.2, 68 } } do -- way up, how many, size. Real ones: distance from the middle, height, how far they lean back
				if not (painted and r == 2) then for k = 0, q[2] - 1 do
					local a, size, turn = (k + (r % 2 == 0 and 0.5 or 0)) * 360 / q[2], q[3], (k % 3 - 1) * 8
					if painted then
						local m = { v = {}, f = {} }
						for _, p in puff do table.insert(m.v, V(p[1], p[2], 0.05)) end
						table.insert(m.v, V(0, 0, 0.06))
						for h = 1, #puff do table.insert(m.f, { h, h % #puff + 1, #m.v }) end
						table.insert(list, { m, LIGHT:Lerp(PALE, 0.6), 80, lay(0, q[1], 0, turn, a) })
					else
						local put = ry(a) * CF(0, q[5], q[4]) * rx(-q[6]) * rz(turn)
						table.insert(list, { kinds[(k + r) % 3 + 1], nil, nil, function(p) return put * CF(p.X * size, p.Y * size, p.Z - 0.09 * p.X * p.X) end })
					end
				end end
			end
			return tint(list)
		end, ALL, "Glossy") -- hardly wider than one stud and full of thin gold scrolls: studs would hide them

		-- ten blue birds that fly down: wings like open hands with gold lines, two long dark feathers, two like antlers, the head turned aside with a big crest
		local Y = 6.4
		local WING = plain and { { 0.6, -0.95 }, { 1.1, -1.46 }, { 1.54, -0.85 }, { 2.0, 1.0 }, { 1.3, 0.4 }, { 0.92, 0.62 } }
			or { { 0.6, -0.95 }, { 0.78, -1.34 }, { 1.1, -1.46 }, { 1.42, -1.28 }, { 1.54, -0.85 }, { 1.7, -0.1 }, { 2.02, 1.02 }, { 1.58, 0.34 }, { 1.58, 0.86 }, { 1.3, 0.3 }, { 1.26, 0.76 }, { 1.03, 0.26 }, { 0.92, 0.62 }, { 0.72, 0.05 } }
		local function bird(d) -- d = 1: the head looks to the right, -1: to the left
			local list = { { heap(1.0, 1.5, plain and { { 1, 0 }, { 0.7, 0.7 } } or { { 1, 0 }, { 0.9, 0.5 }, { 0.55, 0.86 } }, plain and 6 or 9, 0.95), function(_, p, n) return BLUE:Lerp(LIGHT, clamp(0.5 + 0.45 * n.Y + 0.3 * n.Z + 0.14 * sin(p.X * 9) * sin(p.Y * 7), 0, 1)) end, 88, lay(0, Y, 0.16) } }
			local function P(x, y, z) return V(x, Y + y, z) end
			for _, q in { 1, -1 } do
				local pts = {}
				for i, p in WING do pts[i] = { (p[1] - 1.14) * q, p[2] + 0.42 } end
				local function put(p) return over(V(q * 1.14 + p.X, Y - 0.42 + p.Y, 0.26 + 0.1 * p.Y + 0.12 * p.X * q + p.Z)) end
				local one = feather(pts, 0.14, 0.06, LIGHT, 0.09); one[4] = put; table.insert(list, one)
				if not plain then
					for _, l in { { 1.58, 0.36, 1.36, -0.55, 1.25, -1.06 }, { 1.3, 0.32, 1.15, -0.55, 1.08, -1.08 }, { 1.03, 0.28, 0.93, -0.55, 0.9, -1.04 }, { 0.68, -0.62, 1.1, -0.74, 1.52, -0.56 } } do
						local line_ = {}
						for i = 1, 5, 2 do table.insert(line_, V((l[i] - 1.14) * q, l[i + 1] + 0.42, 0.2)) end
						table.insert(list, { strip(line_, 0.024), WIRE, 80, put })
					end
					table.insert(list, { G.move(heap(0.66, 0.3, { { 1, 0.17 } }, 6, 0.22), CF(-0.06 * q, -0.82, 0) * rz(10 * q)), NAVY, 80, put })
				end
				-- a long dark feather: stem with side feathers that point up
				local function F(t) return P(q * (0.2 + 0.12 * t + 0.38 * t * t), 0.6 + 2.35 * t, 0.34 + 0.4 * t) end
				if plain then table.insert(list, { strip({ F(0), F(0.5), F(1) }, { 0.2, 0.34, 0.1 }), NAVY, 80, over })
				else
					local side = { {}, {} }
					for i = 0, 7 do for _, u in { 1, -1 } do
						local t, l = (i + 0.2) / 8, 0.74 - 0.05 * i
						table.insert(side[(i + (u > 0 and 0 or 1)) % 2 + 1], { F(t), F(t + 0.11), F(t) + V(u * l * 0.78, l * 0.8, 0.05) })
					end end
					table.insert(list, { leaves(side[1]), BLUE:Lerp(LIGHT, 0.6), 80, over }); table.insert(list, { leaves(side[2]), LIGHT:Lerp(PALE, 0.7), 80, over })
					table.insert(list, { vine({ F(0), F(0.35), F(0.7), F(1.03) }, { 0.07, 0.065, 0.05, 0.02 }, 0.09), NAVY, 80, over })
					-- the light one next to it, with hooks like an antler
					local function A(t) return P(q * (0.62 + 0.3 * t + 0.2 * sin(pi * t)), 0.42 + 1.95 * t, 0.36 + 0.3 * t) end
					local hooks = {}
					for _, h in { { 0.16, 1 }, { 0.36, -1 }, { 0.52, 1 }, { 0.72, -1 }, { 0.82, 1 } } do
						local a, b, u, l = A(h[1]), A(h[1] + 0.14), h[2] * q, 1.25 - 0.6 * h[1]
						local out, tip, inside = a + V(u * 0.36 * l, 0.12 * l, 0.04), a + V(u * 0.6 * l, 0.5 * l, 0.06), a + V(u * 0.3 * l, 0.32 * l, 0.04)
						table.insert(hooks, { a, out, inside }); table.insert(hooks, { a, inside, b }); table.insert(hooks, { out, tip, inside })
					end
					table.insert(list, { leaves(hooks), LIGHT, 80, over }); table.insert(list, { vine({ A(0), A(0.35), A(0.7), A(1.05) }, { 0.09, 0.09, 0.075, 0.01 }, 0.07), LIGHT, 80, over })
				end
			end
			if not plain then -- a collar of small light feathers behind the body
				local small = {}
				for k = -3, 3 do
					local a, b = rad(90 + k * 21), rad(9)
					table.insert(small, { P(cos(a - b) * 0.44, sin(a - b) * 0.66, 0.5), P(cos(a + b) * 0.44, sin(a + b) * 0.66, 0.5), P(cos(a) * 0.68, sin(a) * 0.98, 0.52) })
				end
				table.insert(list, { leaves(small), PALE, 80, over })
			end
			-- neck, head and beak in one piece. The neck is striped, the head looks to the side and down
			local N = plain and 4 or 6
			local T = plain and { { 0, -0.45, 0.5, 0.3 }, { 0.62, -0.96, 1.36, 0.2 }, { 0.95, -1.02, 1.46, 0.32 }, { 1.3, -1.6, 1.42, 0.03 } }
				or { { 0, -0.42, 0.5, 0.3 }, { 0.12, -0.84, 0.92, 0.24 }, { 0.36, -1.04, 1.22, 0.18 }, { 0.62, -0.96, 1.4, 0.18 }, { 0.84, -0.86, 1.46, 0.29 }, { 1.04, -1.02, 1.46, 0.27 }, { 1.16, -1.22, 1.46, 0.14 }, { 1.3, -1.42, 1.45, 0.1 }, { 1.31, -1.74, 1.43, 0.012 } }
			local pts, r = {}, {}
			for i, p in T do pts[i] = P(d * p[1], p[2], p[3]); r[i] = p[4] end
			table.insert(list, { G.tube(pts, r, { n = N }), function(i, _, n)
				local seg, k = floor((i - 1) / (2 * N)), floor((i - 1) / 2) % 2
				if i > (#T - 1) * 2 * N then return BLUE elseif seg >= (plain and 2 or 6) then return gold(0.45 + 0.4 * n.Y + 0.1 * n.Z) end
				return seg < (plain and 1 or 3) and (k == 0 and NAVY or LIGHT) or BLUE:Lerp(LIGHT, clamp(0.7 + 0.5 * n.Y, 0, 1))
			end, 60, over })
			for _, z in plain and { 1 } or { 1, -1 } do
				local eye = over(P(d * 0.92, -0.92, 1.46 + 0.24 * z)) * ry(z > 0 and 0 or 180)
				if not plain and z > 0 then table.insert(list, { pea(0.36, 0.07, 8), PALE, 180, eye }) end
				table.insert(list, { pea(plain and 0.3 or 0.2, 0.15, 6), c(200, 70, 14), 180, eye })
			end
			local H = over(P(d * 0.82, -0.8, 1.44))
			for k = 0, plain and 2 or 5 do -- the crest: long feathers like a fan
				local a = rad(plain and 140 - k * 50 or 152 - k * 25)
				local e, w = (plain and 1.1 or 1.12) - 0.05 * abs(k - 2.5), V(-sin(a), cos(a), 0) * (plain and 0.16 or 0.1)
				local u = V(cos(a), sin(a), 0)
				for _, z in plain and { 1 } or { 1, -1 } do
					local function X(p) return V(p.X * d * z, p.Y, k % 2 * 0.04) end -- every second one a bit higher, at the root they overlap
					table.insert(list, { leaves({ { X(u * 0.12 - w * 0.5), X(u * 0.74 - w), X(u * 0.74 + w) }, { X(u * 0.12 - w * 0.5), X(u * 0.74 + w), X(u * 0.12 + w * 0.5) }, { X(u * 0.74 - w), X(u * e), X(u * 0.74 + w) } }), k % 2 == 0 and LIGHT or PALE, 80, H * ry(z > 0 and 0 or 180) })
				end
			end
			return tint(list)
		end
		-- a string: pearl, blue stone, pearl, red drop. It hangs from 0, 0, 0
		local function cord()
			local function round(y, w, h, n, tone) return { G.move(G.lathe({ { 0, h / 2 }, { w * 0.46, h * 0.2 }, { w * 0.46, -h * 0.2 }, { 0, -h / 2 } }, { n = n }), CF(0, y, 0)), tone, 88 } end
			if plain then return tint({ round(-0.4, 0.66, 0.8, 5, c(26, 38, 108)), round(-1.5, 0.64, 1.4, 5, c(140, 10, 32)) }) end
			return tint({
				{ G.tube({ V(0, 0.1, 0), V(0, -1.6, 0) }, 0.04, { n = 3 }), gold(0.6) }, round(-0.24, 0.38, 0.38, 5, c(196, 184, 158)), round(-0.74, 0.7, 0.62, 7, blue), round(-1.2, 0.36, 0.36, 5, c(196, 184, 158)),
				{ G.move(G.lathe({ { 0, 0 }, { 0.2, -0.14 }, { 0.33, -0.74 }, { 0, -1.16 } }, { n = 7 }), CF(0, -1.37, 0)), red, 88 },
			})
		end
		local count = 0
		local function hang(where, a) -- where = place on the cap, seen from its middle
			count += 1
			local place = CF(where) * ry(a)
			local b = plain and count > 6 and cap:turn(place) or cap:limb("Drop" .. count, place, -- on the shelf only the six at the birds swing
				"turn z 5 3 sine " .. (count * 0.13) % 1 .. "; turn x 3 4.4 sine " .. (count * 0.29) % 1)
			b:mesh("nine.drop", cord, ALL, "Glossy")
		end
		local beak = over(V(1.31, Y - 1.72, 1.43)).Position
		for _, a in { 18, -18, 54, -54, 90, -90, 126, -126, 162, -162 } do
			local d = a > 0 and 1 or -1
			cap:turn(ry(a)):mesh("nine.bird" .. (d > 0 and "right" or "left"), function() return bird(d) end, ALL, "Glossy")
			if abs(a) < 100 then hang(ry(a) * V(beak.X * d, beak.Y, beak.Z), a) end
		end

		-- the dragons, made of gold wire: a long thin body like a wave, scales, horns and whiskers that flow back, four legs with claws, the tail stands up
		local function dragon()
			local P = { { 3.0, -1.02, 0.12, 0.04 }, { 2.86, -1.44, 0.02, 0.11 }, { 2.4, -1.62, -0.1, 0.16 }, { 1.86, -1.36, -0.06, 0.19 }, { 1.42, -1.34, 0.1, 0.22 }, { 0.96, -1.12, 0.16, 0.26 }, { 0.72, -0.6, 0, 0.3 }, { 0.84, -0.05, -0.14, 0.33 }, { 1.04, 0.45, -0.1, 0.33 }, { 0.92, 0.95, 0.06, 0.3 }, { 1.02, 1.36, 0.08, 0.27 }, { 1.34, 1.62, 0, 0.25 }, { 1.68, 1.86, 0, 0.28 } } -- tail to neck: y, z, x, radius
			local back, r, n = {}, {}, plain and 4 or 6
			for i, q in P do if not plain or i % 2 == 1 then table.insert(back, V(q[3], q[1], q[2])); table.insert(r, q[4] * (plain and 1.2 or 1)) end end
			local function shine(k) return function(_, _, m) return gold((k or 0.6) + 0.32 * m.Y + 0.05 * m.X) end end
			local list = {
				{ G.tube(back, r, { n = n }), function(i, _, m) local ring, k = floor((i - 1) / (2 * n)), floor((i - 1) % (2 * n) / 2); return gold(0.54 + 0.32 * m.Y + ((ring + k) % 2 == 0 and 0.13 or -0.13)) end, 88 },
				{ G.tube({ V(0, 1.7, 1.84), V(0, 1.88, 2.14), V(0, 1.8, 2.44), V(0, 1.67, 2.8), V(0, 1.72, 3.04), V(0, 1.62, 3.2) }, { 0.29, 0.38, 0.28, 0.2, 0.24, 0.07 }, { n = plain and 4 or 7, flat = 0.82 }), shine(0.58), 88 },
				{ G.tube({ V(0, 1.44, 2.1), V(0, 1.3, 2.46), V(0, 1.2, 2.86), V(0, 1.26, 3.04) }, { 0.2, 0.19, 0.12, 0.03 }, { n = plain and 3 or 4 }), shine(0.44), 88 },
			}
			for _, q in { 1, -1 } do
				table.insert(list, { G.tube(plain and { V(q * 0.2, 2.1, 2.0), V(q * 0.4, 2.8, 1.1) } or { V(q * 0.19, 2.12, 2.02), V(q * 0.32, 2.44, 1.7), V(q * 0.36, 2.56, 1.26), V(q * 0.3, 2.84, 0.94) }, plain and { 0.16, 0.05 } or { 0.11, 0.09, 0.07, 0.01 }, { n = plain and 3 or 4 }), shine(0.62), 88 }) -- horn
				for _, leg in { { V(q * 0.24, 0.92, 0.82), V(q * 0.6, 0.6, 0.98), V(q * 0.64, 0.14, 1.36) }, { V(q * 0.22, 0.8, -0.85), V(q * 0.56, 0.48, -1.16), V(q * 0.6, 0.04, -0.84) } } do
					if plain then leg = { leg[1], leg[3] } end
					table.insert(list, { G.tube(leg, plain and 0.18 or { 0.22, 0.15, 0.1 }, { n = plain and 3 or 4 }), shine(0.52), 88 })
					if not plain then for k = -1, 1 do local o = leg[3]; table.insert(list, { blade(o + V(k * 0.07 - 0.05, 0.03, -0.04), o + V(k * 0.07 + 0.05, 0.03, -0.04), o + V(k * 0.26, -0.1, 0.4)), gold(0.85), 20 }) end end
				end
				if not plain then
					table.insert(list, { blade(V(q * 0.3, 2.42, 1.74), V(q * 0.34, 2.48, 1.54), V(q * 0.56, 2.86, 1.62)), gold(0.8), 20 }) -- the second end of the horn
					table.insert(list, { G.tube({ V(q * 0.18, 1.68, 3.04), V(q * 0.46, 1.5, 2.96), V(q * 0.62, 1.62, 2.46), V(q * 0.64, 1.98, 1.74), V(q * 0.6, 2.18, 1.0), V(q * 0.66, 1.94, 0.36), V(q * 0.86, 2.02, -0.08) }, { 0.065, 0.065, 0.06, 0.055, 0.05, 0.045, 0.01 }, { n = 3 }), gold(0.76), 88 }) -- whisker
					for k = 0, 3 do table.insert(list, { blade(V(q * 0.24, 1.3 + k * 0.22, 2.06), V(q * 0.28, 1.56 + k * 0.22, 2.0), V(q * (0.62 - k * 0.1), 1.0 + k * 0.42, 1.14)), gold(0.4 + k * 0.14), 20 }) end -- mane
					table.insert(list, { blade(V(q * 0.36, 1.98, 2.2), V(q * 0.2, 2.02, 2.54), V(q * 0.4, 2.22, 2.16)), gold(0.86), 20 }) -- brow
					table.insert(list, { G.move(heap(0.2, 0.2, { { 1, 0 } }, 6, 0.12), CF(q * 0.31, 1.92, 2.34) * ry(58 * q)), c(74, 6, 6), 180 })
				end
			end
			if not plain then
				for i = 2, #back - 1 do -- a row of points along the back
					local along = (back[i + 1] - back[i - 1]).Unit
					local up = V(0, along.Z, -along.Y).Unit
					local p = back[i] + up * r[i] * 0.85
					table.insert(list, { blade(p - along * 0.17, p + along * 0.17, p + up * 0.36 - along * 0.24), gold(0.76), 20 })
				end
				for k = -1, 1 do local o = back[1]; table.insert(list, { blade(o + V(0, -0.1, -0.06), o + V(0, 0.06, 0.08), o + V(k * 0.24, 0.4 - abs(k) * 0.16, 0.42 - abs(k) * 0.3)), gold(0.8), 20 }) end
			end
			return tint(list)
		end
		local spots = { { 0, 3.5, 11.2, 30 }, { 36, 3.5, 11.15, 34 }, { -36, 3.5, 11.15, 34 }, { 72, 3.5, 11.15, 34 }, { -72, 3.5, 11.15, 34 }, { -108, 4.6, 10.2, 40 }, { 150, 3.5, 11.15, 34 }, { -150, 3.5, 11.15, 34 }, { 108, 4.6, 10.2, 40 } }
		for i = 1, dragons do
			local q = spots[i]
			local place = ry(q[1]) * CF(0, q[3], q[2]) * rx(q[4])
			local b = i == 1 and not plain and cap:limb("Dragon", place, "turn x -6 6 up") or cap:turn(place)
			b:mesh("nine.dragon", dragon, ALL, "Glossy")
			if i > 1 then hang(place * V(0, 1.34, 2.96), q[1]) end
		end
		hang(CF(0, 11.2, 3.5) * rx(30) * V(0, 1.34, 2.96), 0)

		-- long flaps behind: dark blue cloth in a border of pearls, stones, gold scrolls, a curtain of pearl strings. Drawn from the side: x = to the back, y = up
		local rim = { { 0.34, 0 }, { 0.8, -1.7 }, { 1.1, -3.5 }, { 1.3, -5.2 }, { 1.56, -6.7 }, { 2.2, -8.1 }, { 3.2, -8.95 }, { 4.05, -9.45 }, { 4.3, -10.1 }, { 3.9, -10.75 }, { 2.9, -11.1 }, { 1.5, -11.2 }, { 0.2, -10.7 }, { -0.66, -9.5 }, { -1.08, -7.9 }, { -1.0, -6.1 }, { -0.62, -4.6 }, { -0.2, -3.2 }, { -0.12, -1.6 }, { -0.1, 0 } }
		local function around(pts, step) -- points along a closed line, always the same distance
			local t, rest = {}, 0
			for i, p in pts do
				local q = pts[i % #pts + 1]
				local a, b = V(p[1], p[2], 0), V(q[1], q[2], 0)
				local len = (b - a).Magnitude
				while rest < len do table.insert(t, a:Lerp(b, rest / len)); rest += step end
				rest -= len
			end
			return t
		end
		-- a little gold dragon that climbs up, seen from above
		local function climber()
			local S = { { 0.34, -0.98 }, { 0.06, -1.0 }, { -0.16, -0.82 }, { -0.12, -0.56 }, { 0.1, -0.36 }, { 0.2, -0.1 }, { 0.06, 0.14 }, { -0.12, 0.34 }, { -0.06, 0.6 }, { 0.12, 0.74 }, { 0.3, 0.92 } }
			local pts, one = {}, {}
			for i, p in S do pts[i] = V(p[1], p[2], 0.02) end
			local function spike(a, b, d) table.insert(one, { V(a[1], a[2], 0.05), V(b[1], b[2], 0.05), V(d[1], d[2], 0.04) }) end
			for _, l in { { 0.18, -0.02, 0.46, 0.06 }, { 0.0, 0.24, -0.34, 0.12 }, { 0.02, -0.48, 0.38, -0.56 }, { -0.12, -0.62, -0.44, -0.46 } } do -- legs with claws
				local x, y = (l[3] - l[1]) * 0.24, (l[4] - l[2]) * 0.24
				spike({ l[1] - y - 0.02, l[2] + x + 0.05 }, { l[1] + y + 0.02, l[2] - x - 0.05 }, { l[3], l[4] })
				spike({ l[3] - x, l[4] - 0.05 }, { l[3] - x * 0.6, l[4] + 0.05 }, { l[3] + x * 0.6, l[4] + 0.2 })
			end
			spike({ 0.06, 0.62 }, { 0.16, 0.8 }, { -0.3, 0.92 }); spike({ 0.1, 0.72 }, { 0.22, 0.86 }, { -0.02, 1.14 }); spike({ 0.14, 0.66 }, { 0.26, 0.8 }, { 0.46, 0.66 })
			return tint({ { vine(pts, { 0.015, 0.045, 0.06, 0.075, 0.095, 0.105, 0.1, 0.085, 0.085, 0.13, 0.05 }, 0.12), function(i, _, m) return gold(0.7 + 0.3 * m.Y + (floor((i - 1) / 4) % 2) * 0.08) end, 60, function(p) return CF(p) end }, { leaves(one), gold(0.74), 80, function(p) return CF(p) end } })
		end
		local SILVER = c(148, 140, 128)
		local cloth = shrink(rim, 0.36)
		local function flapCloth() return carry(tint({ { G.extrude(rim, 0.2), c(74, 44, 66), 30 }, { G.extrude(cloth, 0.28), INK, 30 } }), ry(-90)) end -- the cloth has studs, what sits on it has none
		local function flap(rich, side_) -- all that sits on it. side_ = which face looks at a visitor who stands beside the crown
			local list = {}
			if plain then -- the pearls as one line along the edge
				local line_ = {}
				for i, p in shrink(rim, 0.06) do line_[i] = V(p[1], p[2], 0) end
				table.insert(list, { G.tube(line_, 0.2, { n = 4, closed = true }), OLD, 80 })
			else
				local ball = G.lathe({ { 0, 0.23 }, { 0.24, 0 }, { 0, -0.23 } }, { n = 6 })
				for i, p in around(shrink(rim, 0.05), rich and 0.69 or 0.96) do table.insert(list, { ball, grain(i), 180, CF(p) * rx(90) }) end
				local line_, little = {}, climber()
				for i, p in cloth do line_[i] = V(p[1], p[2], 0) end
				for _, z in { 1, -1 } do
					local face = CF(0, 0, 0.13 * z) * ry(z == 1 and 0 or 180)
					local turned_ = {}
					for i, p in line_ do turned_[i] = V(p.X * z, p.Y, 0) end
					table.insert(list, { vine(turned_, 0.085, 0.08, true), SILVER, 80, function(p) return face * CF(p) end }) -- a silver cord between cloth and border
					local full = rich or z * side_ < 0
					for k, p in full and { { 0.42, -2.9 }, { 0.3, -6.3 }, { 2.7, -9.95 } } or { { 2.7, -9.95 } } do
						local where = CF(p[1], p[2], z * 0.14) * ry(z == 1 and 0 or 180)
						table.insert(list, { bezel(1.0, 1.06, 0.24, 8), gilt(0.74), 40, where }); table.insert(list, { heap(0.82, 0.88, { { 1, 0 }, { 0.76, 0.2 } }, 7, 0.3), k == 2 and red or blue, 88, where * CF(0, 0, 0.14) })
						if rich and z * side_ > 0 then for i = 0, 9 do local a = rad(i * 36); table.insert(list, { pea(0.38, 0.19, 6), grain(i), 180, where * CF(cos(a) * 0.63, sin(a) * 0.67, 0.02) }) end end
					end
					if full then for _, w in { { 0.36, -4.56, 0 }, { 1.12, -8.42, 34 } } do table.insert(list, { little, nil, nil, CF(w[1], w[2], z * 0.15) * ry(z == 1 and 0 or 180) * rz(w[3] * z) }) end end
				end
			end
			if rich and not plain then
				for k = 0, 4 do -- the curtain hangs in front of the flap
					local t, x, y = {}, -0.5 - k * 0.42, -3.3 - k * 0.1
					for i = 0, 17 - k * 2 do table.insert(t, V(k == 0 and x - i * 0.045 or x, y - i * 0.31, (k % 2 - 0.5) * 0.3)) end
					table.insert(list, { beads(t, 0.19, 0.06, { n = 3 }), grain(k * 3), 80 })
				end
				for k, p in { { 0.1, -10.75 }, { 0.9, -11.05 }, { 1.8, -11.2 }, { 2.7, -11.15 }, { 3.6, -10.95 } } do
					local t = {}
					for i = 0, 3 + k % 2 * 2 do table.insert(t, V(p[1], p[2] - 0.12 - i * 0.26, 0)) end
					table.insert(list, { beads(t, 0.17, 0.06, { n = 3 }), grain(k * 2), 80 })
				end
			end
			return carry(tint(list), ry(-90))
		end
		for _, q in { 1, -1 } do
			for k = 0, 1 do
				local place = ry(q * (166 - k * 20)) * CF(0, 3.2, 6.5)
				local b = cap:limb("Flap" .. q .. k, place, "turn x -2 5 up " .. (k * 0.15 + (q > 0 and 0 or 0.1)))
				b:mesh("nine.flapcloth", flapCloth, ALL, "Gloss")
				b:mesh((k == 1 and "nine.flap" or "nine.flapinside") .. (q > 0 and "right" or "left"), function() return flap(k == 1, q) end, ALL, "Glossy")
			end
		end
		cap:mesh("nine.clasps", function() -- golden knots the flaps hang from
			local list = {}
			for i = 1, 4 do for k = -1, 1 do table.insert(list, { heap(k == 0 and 1.1 or 0.8, k == 0 and 1.0 or 0.74, { { 1, 0 }, { 0.8, 0.42 } }, plain and 5 or 7, 0.56), gilt(0.8, 0, 0.06), 60, at(6.25, 180 + (i - 2.5) * 20 + (i > 2 and 4 or -4), 3.5 + (k == 0 and 0.1 or -0.25)) * CF(k * 0.5, 0, k == 0 and 0.12 or 0) }) end end
			return tint(list)
		end, ALL, "Glossy")
	end)
end
