--!native
--!optimize 2
--[[
	REAL OR FAKE - takes away the triangles that nobody can see, for the light copies (Bake.luau).
	Every edge gets a price: how far would the surface move if the two ends became one point? The cheapest edges go first,
	until the next one would be further off than allowed. Flat places lose nearly everything, round ones keep what they need, corners stay.
	With enough = { price = p, most = n, dear = d } it goes on until the next step would cost more than p. When more than n faces are left then it goes on, but never further than d.
	So a simple thing gets lighter than a complicated one. Big faces and long lines between two colors count more than little ones then: the tiny things lose their form first.

	local v, f, from = Thin.mesh(points, faces, function(size, thick) return distance end, tones, close, enough)
		points = list of Vector3 without doubles, faces = { {a, b, c}, ... }
		the function gets the greatest and the smallest length of one loose piece (a rivet, a letter, the body) and says how far off it may be
		tones = a Color3 for every face, may be left out. The line between two clearly different colors stays where it is. close = two colors nearer than this count as one (0.22)
		from[i] = the number of the old face that face i comes from
]]
local Thin = {}
local abs, min, max = math.abs, math.min, math.max
local STEP = 2 ^ 21

local function add(q, n, d, w)
	local x, y, z = n.X, n.Y, n.Z
	q[1] += w * x * x; q[2] += w * x * y; q[3] += w * x * z; q[4] += w * x * d
	q[5] += w * y * y; q[6] += w * y * z; q[7] += w * y * d
	q[8] += w * z * z; q[9] += w * z * d; q[10] += w * d * d
end

function Thin.mesh(v, f, allowed, tones, close, enough)
	close = close or 0.22
	local function far(a, b) return max(abs(a.R - b.R), abs(a.G - b.G), abs(a.B - b.B)) > close end
	local nv, nf = #v, #f
	-- loose pieces and what each of them may lose
	local up = table.create(nv, 0)
	for i = 1, nv do up[i] = i end
	local function find(i) while up[i] ~= i do up[i] = up[up[i]]; i = up[i] end return i end
	for _, t in f do local a = find(t[1]); up[find(t[2])] = a; up[find(t[3])] = a end
	local lo, hi, price = {}, {}, {}
	for i = 1, enough and 0 or nv do
		local r, p = find(i), v[i]
		lo[r] = lo[r] and lo[r]:Min(p) or p
		hi[r] = hi[r] and hi[r]:Max(p) or p
	end
	for r in lo do local s = hi[r] - lo[r]; local t = allowed(max(s.X, s.Y, s.Z), min(s.X, s.Y, s.Z)); price[r] = 1 / (t * t) end
	local scale = table.create(nv, 1)
	if not enough then for i = 1, nv do scale[i] = price[find(i)] end end

	local P, F, alive, vf, Q, ver = table.clone(v), table.create(nf), table.create(nf, true), table.create(nv), table.create(nv), table.create(nv, 0)
	for i = 1, nv do vf[i] = {}; Q[i] = table.create(10, 0) end
	local uses, first = {}, {}
	for i, t in f do
		local a, b, c = t[1], t[2], t[3]
		F[i] = { a, b, c }
		table.insert(vf[a], i); table.insert(vf[b], i); table.insert(vf[c], i)
		for k = 1, 3 do
			local p, q = t[k], t[k % 3 + 1]
			local key = min(p, q) * STEP + max(p, q)
			uses[key] = (uses[key] or 0) + 1
			if tones then
				if first[key] == nil then first[key] = i elseif first[key] and far(tones[first[key]], tones[i]) then first[key] = false end -- false = a line between two colors
			end
		end
	end
	for i, t in F do
		local a, b, c = P[t[1]], P[t[2]], P[t[3]]
		local n = (b - a):Cross(c - a)
		if n.Magnitude > 1e-12 then
			local w = enough and n.Magnitude / 2 or 1
			n = n.Unit
			local d = -n:Dot(a)
			add(Q[t[1]], n, d, w); add(Q[t[2]], n, d, w); add(Q[t[3]], n, d, w)
			for k = 1, 3 do -- an open edge keeps its outline
				local p, q = t[k], t[k % 3 + 1]
				local key = min(p, q) * STEP + max(p, q)
				if uses[key] == 1 or first[key] == false then
					local m = (P[q] - P[p]):Cross(n)
					if m.Magnitude > 1e-9 then
						local w = enough and 2 * m.Magnitude ^ 2 or 4
						m = m.Unit
						local e = -m:Dot(P[p])
						add(Q[p], m, e, w); add(Q[q], m, e, w)
					end
				end
			end
		end
	end

	-- the heap of edges, cheapest first
	local heap, size = {}, 0
	local function push(e)
		size += 1
		local i, c = size, e[1]
		while i > 1 do
			local p = i // 2
			local h = heap[p]
			if h[1] <= c then break end
			heap[i] = h
			i = p
		end
		heap[i] = e
	end
	local function pop()
		local top = heap[1]
		local last = heap[size]
		heap[size] = nil
		size -= 1
		if size > 0 then
			local i, c = 1, last[1]
			while true do
				local k = i * 2
				if k > size then break end
				if k < size and heap[k + 1][1] < heap[k][1] then k += 1 end
				if heap[k][1] >= c then break end
				heap[i] = heap[k]
				i = k
			end
			heap[i] = last
		end
		return top
	end
	local function offer(a, b)
		local p, q = Q[a], Q[b]
		local a1, a2, a3, a4, a5, a6, a7, a8, a9, a10 = p[1] + q[1], p[2] + q[2], p[3] + q[3], p[4] + q[4], p[5] + q[5], p[6] + q[6], p[7] + q[7], p[8] + q[8], p[9] + q[9], p[10] + q[10]
		local function err(t)
			local x, y, z = t.X, t.Y, t.Z
			return a1 * x * x + a5 * y * y + a8 * z * z + 2 * (a2 * x * y + a3 * x * z + a6 * y * z + a4 * x + a7 * y + a9 * z) + a10
		end
		local pa, pb = P[a], P[b]
		local best, at = err(pa), pa
		local e = err(pb)
		if e < best then best, at = e, pb end
		local m = (pa + pb) / 2
		e = err(m)
		if e < best - 1e-9 then best, at = e, m end
		-- the best point of all, if there is a clear one near the edge
		local det = a1 * (a5 * a8 - a6 * a6) - a2 * (a2 * a8 - a6 * a3) + a3 * (a2 * a6 - a5 * a3)
		if abs(det) > 1e-4 then
			local x = -(a4 * (a5 * a8 - a6 * a6) - a2 * (a7 * a8 - a6 * a9) + a3 * (a7 * a6 - a5 * a9)) / det
			local y = -(a1 * (a7 * a8 - a9 * a6) - a4 * (a2 * a8 - a6 * a3) + a3 * (a2 * a9 - a7 * a3)) / det
			local z = -(a1 * (a5 * a9 - a6 * a7) - a2 * (a2 * a9 - a7 * a3) + a4 * (a2 * a6 - a5 * a3)) / det
			local t = Vector3.new(x, y, z)
			if (t - m).Magnitude < (pa - pb).Magnitude * 0.75 then
				e = err(t)
				if e < best - 1e-9 then best, at = e, t end
			end
		end
		local cost = max(best, 0) * scale[a]
		if cost <= 1 or enough then push({ cost + (pa - pb).Magnitude * 1e-7, a, b, at, ver[a], ver[b] }) end -- equal price: the short edge first
	end
	for key in uses do local a = key // STEP; offer(a, key - a * STEP) end

	local left = nf
	while size > 0 and not (enough and heap[1][1] > (left <= enough.most and enough.price or enough.dear)) do
		local e = pop()
		local a, b, at = e[2], e[3], e[4]
		if ver[a] ~= e[5] or ver[b] ~= e[6] then continue end
		-- may these two points become one? No face may turn over, no two faces may end up back to back
		local ok, near, rim, shared, common = true, {}, {}, 0, 0
		for _, i in vf[a] do
			if alive[i] then
				local t = F[i]
				local x, y = t[1], t[2]
				if x == a then x, y = t[2], t[3] elseif y == a then x, y = t[3], t[1] end -- a, x, y in the right order
				if x == b or y == b then shared += 1 else
					rim[min(x, y) * STEP + max(x, y)] = true
					local n0, n1 = (P[x] - P[a]):Cross(P[y] - P[a]), (P[x] - at):Cross(P[y] - at)
					local m0, m1 = n0.Magnitude, n1.Magnitude
					if m1 < 1e-7 or (m0 > 1e-7 and n0:Dot(n1) < 0.25 * m0 * m1) then ok = false break end
				end
				near[x], near[y] = true, true
			end
		end
		if not ok then continue end
		for _, i in vf[b] do
			if alive[i] then
				local t = F[i]
				local x, y = t[1], t[2]
				if x == b then x, y = t[2], t[3] elseif y == b then x, y = t[3], t[1] end
				if x ~= a and y ~= a then
					if rim[min(x, y) * STEP + max(x, y)] then ok = false break end
					local n0, n1 = (P[x] - P[b]):Cross(P[y] - P[b]), (P[x] - at):Cross(P[y] - at)
					local m0, m1 = n0.Magnitude, n1.Magnitude
					if m1 < 1e-7 or (m0 > 1e-7 and n0:Dot(n1) < 0.25 * m0 * m1) then ok = false break end
				end
				if near[x] == true then near[x] = 1; common += 1 end
				if near[y] == true then near[y] = 1; common += 1 end
			end
		end
		if not ok or shared == 0 or common > shared + (near[a] and 1 or 0) then continue end
		-- yes
		local list = {}
		for _, i in vf[a] do
			if alive[i] then
				local t = F[i]
				if t[1] == b or t[2] == b or t[3] == b then alive[i] = false; left -= 1 else table.insert(list, i) end
			end
		end
		for _, i in vf[b] do
			if alive[i] then
				local t = F[i]
				if t[1] == b then t[1] = a elseif t[2] == b then t[2] = a else t[3] = a end
				table.insert(list, i)
			end
		end
		vf[a], vf[b], P[a] = list, {}, at
		local q, r = Q[a], Q[b]
		for k = 1, 10 do q[k] += r[k] end
		ver[a] += 1
		ver[b] = -1
		local seen = {}
		for _, i in list do for _, k in F[i] do if k ~= a and not seen[k] then seen[k] = true; offer(a, k) end end end
	end

	local id, out, faces, from = {}, {}, {}, {}
	for i, t in F do
		if alive[i] then
			local r = {}
			for k = 1, 3 do
				local p = t[k]
				if not id[p] then table.insert(out, P[p]); id[p] = #out end
				r[k] = id[p]
			end
			table.insert(faces, r)
			table.insert(from, i)
		end
	end
	return out, faces, from
end

return Thin
