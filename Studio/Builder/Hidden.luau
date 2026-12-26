--!native
--!optimize 2
--[[
	REAL OR FAKE - finds the triangles of a shape that nobody can ever see because other parts of the same shape cover them.
	Used by Bake.luau for the light copies and the far copies.

	Hidden.faces(points, faces)   -> list of booleans, true = can be seen from somewhere

	How: the shape is drawn into a small depth picture from 34 sides. A triangle counts as seen when it owns a pixel in one of them,
	or when one of its seven test points lies in front of (or in) the surface that owns the pixel there. When in doubt a triangle stays.
]]
local floor, min, max, sqrt = math.floor, math.min, math.max, math.sqrt
local Hidden = {}
local R = 112 -- pixels of the depth picture, both ways
local EPS = 0.02 -- a layer has to lie this far (design units) in front to cover something
local DIRS = {}
for x = -1, 1 do for y = -1, 1 do for z = -1, 1 do if x ~= 0 or y ~= 0 or z ~= 0 then table.insert(DIRS, Vector3.new(x, y, z).Unit) end end end end
for i = 0, 7 do local a = (i + 0.5) * math.pi / 4; table.insert(DIRS, Vector3.new(math.cos(a), 0.27, math.sin(a)).Unit) end -- from here people look at a shelf
local SAMPLES = { { 1 / 3, 1 / 3 }, { 0.86, 0.07 }, { 0.07, 0.86 }, { 0.07, 0.07 }, { 0.47, 0.47 }, { 0.06, 0.47 }, { 0.47, 0.06 } } -- shares of corner 1 and 2

function Hidden.faces(P, F)
	local nv, nf = #P, #F
	local seen = table.create(nf, false)
	local A, B, C = table.create(nf, 0), table.create(nf, 0), table.create(nf, 0)
	local lo, hi = Vector3.new(1e9, 1e9, 1e9), Vector3.new(-1e9, -1e9, -1e9)
	for _, p in P do lo = lo:Min(p); hi = hi:Max(p) end
	for i, t in F do A[i], B[i], C[i] = t[1], t[2], t[3] end
	local mid, reach = (lo + hi) / 2, (hi - lo).Magnitude / 2 + 0.01
	local k = (R - 2) / (2 * reach) -- pixels for one unit
	local X, Y, Z = table.create(nv, 0), table.create(nv, 0), table.create(nv, 0)
	local gx, gy, g0 = table.create(nf, 0), table.create(nf, 0), table.create(nf, 0) -- depth of a triangle = gx * x + gy * y + g0
	local left = nf
	for _, d in DIRS do
		local right = math.abs(d.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis:Cross(d).Unit
		local up = d:Cross(right)
		for i, p in P do
			local q = p - mid
			X[i], Y[i], Z[i] = q:Dot(right) * k + R / 2, q:Dot(up) * k + R / 2, q:Dot(d)
		end
		local depth, owner = table.create(R * R, -1e9), table.create(R * R, 0)
		local front = {}
		for i = 1, nf do
			local a, b, c = A[i], B[i], C[i]
			local x1, y1, x2, y2, x3, y3 = X[a], Y[a], X[b], Y[b], X[c], Y[c]
			local det = (x2 - x1) * (y3 - y1) - (x3 - x1) * (y2 - y1)
			if det > 1e-6 then -- looks this way. Backs are never drawn, so they cover nothing
				local z1, z2, z3 = Z[a], Z[b], Z[c]
				local sx = ((z2 - z1) * (y3 - y1) - (z3 - z1) * (y2 - y1)) / det
				local sy = ((x2 - x1) * (z3 - z1) - (x3 - x1) * (z2 - z1)) / det
				local s0 = z1 - sx * x1 - sy * y1
				gx[i], gy[i], g0[i] = sx, sy, s0
				table.insert(front, i)
				local ya, yb = max(0, floor(min(y1, y2, y3) + 0.5)), min(R - 1, floor(max(y1, y2, y3) - 0.5))
				for py = ya, yb do
					local y = py + 0.5
					-- the piece of this pixel row inside the triangle
					local from, to = -1e9, 1e9
					local e1, e2, e3 = y2 - y1, y3 - y2, y1 - y3
					if e1 > 0 then to = min(to, x1 + (y - y1) * (x2 - x1) / e1) elseif e1 < 0 then from = max(from, x1 + (y - y1) * (x2 - x1) / e1) end
					if e2 > 0 then to = min(to, x2 + (y - y2) * (x3 - x2) / e2) elseif e2 < 0 then from = max(from, x2 + (y - y2) * (x3 - x2) / e2) end
					if e3 > 0 then to = min(to, x3 + (y - y3) * (x1 - x3) / e3) elseif e3 < 0 then from = max(from, x3 + (y - y3) * (x1 - x3) / e3) end
					local xa, xb = max(0, floor(from + 0.5)), min(R - 1, floor(to - 0.5))
					if xa <= xb then
						local at = py * R + xa + 1
						local z = sx * (xa + 0.5) + sy * y + s0
						for _ = xa, xb do
							if z > depth[at] then depth[at] = z; owner[at] = i end
							at += 1
							z += sx
						end
					end
				end
			end
		end
		for at = 1, R * R do
			local i = owner[at]
			if i > 0 and not seen[i] then seen[i] = true; left -= 1 end
		end
		for _, i in front do
			if not seen[i] then
				local a, b, c = A[i], B[i], C[i]
				local x1, y1, x2, y2, x3, y3 = X[a], Y[a], X[b], Y[b], X[c], Y[c]
				local sx, sy, s0 = gx[i], gy[i], g0[i]
				if sx * sx + sy * sy < (6 / k) ^ 2 then -- not from the side only
					for _, s in SAMPLES do
						local r, t = s[1], s[2]
						local u = 1 - r - t
						local x, y = x1 * r + x2 * t + x3 * u, y1 * r + y2 * t + y3 * u
						local w = owner[floor(y) * R + floor(x) + 1]
						if w == 0 or w == i or gx[w] * x + gy[w] * y + g0[w] <= sx * x + sy * y + s0 + EPS then
							seen[i] = true
							left -= 1
							break
						end
					end
				end
			end
		end
	end
	return seen, left
end

-- The quick look above misses slivers beside an edge and the bottom of deep hollows. So everything it wants to throw away is looked at once more, with a fine picture and from more sides.
-- mine = list of booleans: only these triangles are in question, all others just cover them
local FINE = 0.05 -- one square of the fine picture (design units)
local LOOK = {}
for _, q in { { 0, 12, 24 }, { 7, 40, 12 }, { 15, 66, 6 }, { 0, 89, 1 }, { 0, -20, 12 }, { 0, -55, 6 } } do -- first turn, height in degrees, how many around
	for i = 0, q[3] - 1 do local a, b = math.rad(q[1] + 360 * i / q[3]), math.rad(q[2]); table.insert(LOOK, Vector3.new(math.sin(a) * math.cos(b), math.sin(b), math.cos(a) * math.cos(b))) end
end
local canvas = buffer.create(4)
function Hidden.again(P, F, seen, mine)
	local nv, nf = #P, #F
	local rest = {}
	for i = 1, nf do if not seen[i] and (not mine or mine[i]) then table.insert(rest, i) end end
	if #rest == 0 then return end
	local A, B, C = table.create(nf, 0), table.create(nf, 0), table.create(nf, 0)
	for i, t in F do A[i], B[i], C[i] = t[1], t[2], t[3] end
	local X, Y, Z = table.create(nv, 0), table.create(nv, 0), table.create(nv, 0)
	local w, h = 0, 0
	local function draw(i, test) -- test = true: does it lie in front of everything somewhere?
		local a, b, c = A[i], B[i], C[i]
		local ax, ay, bx, by, cx, cy = X[a], Y[a], X[b], Y[b], X[c], Y[c]
		local area = (bx - ax) * (cy - ay) - (cx - ax) * (by - ay)
		if area < 1e-3 then return false end
		if max(ax, bx, cx) < 0 or max(ay, by, cy) < 0 or min(ax, bx, cx) > w or min(ay, by, cy) > h then return false end
		local za, zb, zc = Z[a], Z[b], Z[c]
		local dx, dy = ((zb - za) * (cy - ay) - (zc - za) * (by - ay)) / area, ((zc - za) * (bx - ax) - (zb - za) * (cx - ax)) / area
		local z0 = za - dx * ax - dy * ay + (test and -0.005 or 0)
		if ay > by then ax, ay, bx, by = bx, by, ax, ay end
		if by > cy then bx, by, cx, cy = cx, cy, bx, by end
		if ay > by then ax, ay, bx, by = bx, by, ax, ay end
		for y = max(0, math.ceil(ay - 0.5)), min(h - 1, floor(cy - 0.5)) do
			local m = y + 0.5
			local x1 = cy > ay and ax + (cx - ax) * (m - ay) / (cy - ay) or ax
			local x2 = m < by and (by > ay and ax + (bx - ax) * (m - ay) / (by - ay) or bx) or (cy > by and bx + (cx - bx) * (m - by) / (cy - by) or bx)
			if x1 > x2 then x1, x2 = x2, x1 end
			local from, to = max(0, math.ceil(x1 - 0.5)), min(w - 1, floor(x2 - 0.5))
			local at, z = (y * w + from) * 4, z0 + dy * m + dx * (from + 0.5)
			for _ = from, to do
				if z > buffer.readf32(canvas, at) then if test then return true end; buffer.writef32(canvas, at, z) end
				at += 4
				z += dx
			end
		end
		return false
	end
	for _, d in LOOK do
		local right = Vector3.yAxis:Cross(d).Unit
		local up = d:Cross(right)
		for i, p in P do X[i], Y[i], Z[i] = p:Dot(right) / FINE, p:Dot(up) / FINE, p:Dot(d) + 1000 end
		-- only the rectangle around the triangles in question gets drawn
		local x0, x1, y0, y1, front = 1e9, -1e9, 1e9, -1e9, {}
		for _, i in rest do
			local a, b, c = A[i], B[i], C[i]
			local ax, ay, bx, by, cx, cy = X[a], Y[a], X[b], Y[b], X[c], Y[c]
			if (bx - ax) * (cy - ay) - (cx - ax) * (by - ay) > 1e-3 then table.insert(front, i); x0, x1, y0, y1 = min(x0, ax, bx, cx), max(x1, ax, bx, cx), min(y0, ay, by, cy), max(y1, ay, by, cy) end
		end
		if #front == 0 then continue end
		x0, y0 = floor(x0), floor(y0)
		w, h = math.ceil(x1) - x0 + 1, math.ceil(y1) - y0 + 1
		if buffer.len(canvas) < w * h * 4 then canvas = buffer.create(w * h * 4) end
		buffer.fill(canvas, 0, 0, w * h * 4)
		for i = 1, nv do X[i] -= x0; Y[i] -= y0 end
		for i = 1, nf do if seen[i] or mine and not mine[i] then draw(i, false) end end
		local some = false
		for _, i in front do if draw(i, true) then seen[i] = true; some = true end end
		if some then local new = {}; for _, i in rest do if not seen[i] then table.insert(new, i) end end; rest = new end
		if #rest == 0 then break end
	end
end

return Hidden
