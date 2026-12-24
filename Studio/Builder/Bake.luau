--[[
	REAL OR FAKE - the light copy of an item, for shelves and stalls.
	A full item has 40 to 140 parts. That is fine for the one in your hand, but not for a street full of shops.
	This file draws the item once, melts everything that does not move into one shape per material (each triangle keeps its color)
	and does the same for every moving piece. The movements stay. 4 to 20 parts are left, with about a third of the triangles.

	Items.build(id, parent, cframe, unit, { low = true })       that is all you need. With fake = { color = true } the mistakes are melted in too
	The shapes are called "low.<item>.<piece>.<material>" and are uploaded like the others (Shapes.publish). Pieces that look the same
	(two wheels, everything a fake has right) share one shape.
]]
local Kit = require(script.Parent.Kit)
local Shapes = require(script.Parent.Shapes)
local Items = require(script.Parent.ItemKit)
local Thin = require(script.Parent.Thin)
local V, CF, rad, sin, cos, pi = Vector3.new, CFrame.new, math.rad, math.sin, math.cos, math.pi
local Bake = {}
local WHITE = Color3.new(1, 1, 1)
Bake.OFF = { small = 0.22, big = 0.09 } -- how far the thinned surface may be off (design units, see Thin.luau): pieces under 2 units, pieces over 6 units
local LIMIT = 18000 -- triangles in one shape, Roblox refuses more than 20000
local TINY = 0.45 -- parts smaller than this (design units) are left out

---------------------------------------------------------------- triangles of the normal parts. Each gives { points, faces = { {a, b, c, normal or three normals} } } around the middle
local function box(s)
	local x, y, z = s.X / 2, s.Y / 2, s.Z / 2
	local v, f = {}, {}
	for _, q in {
		{ V(0, 0, 1), V(-x, -y, z), V(x, -y, z), V(x, y, z), V(-x, y, z) }, { V(0, 0, -1), V(x, -y, -z), V(-x, -y, -z), V(-x, y, -z), V(x, y, -z) },
		{ V(1, 0, 0), V(x, -y, z), V(x, -y, -z), V(x, y, -z), V(x, y, z) }, { V(-1, 0, 0), V(-x, -y, -z), V(-x, -y, z), V(-x, y, z), V(-x, y, -z) },
		{ V(0, 1, 0), V(-x, y, z), V(x, y, z), V(x, y, -z), V(-x, y, -z) }, { V(0, -1, 0), V(-x, -y, -z), V(x, -y, -z), V(x, -y, z), V(-x, -y, z) },
	} do
		local k = #v
		for i = 2, 5 do table.insert(v, q[i]) end
		table.insert(f, { k + 1, k + 2, k + 3, q[1], q[1], q[1] }); table.insert(f, { k + 1, k + 3, k + 4, q[1], q[1], q[1] })
	end
	return v, f
end
local function cylinder(s) -- long axis X, like Roblox
	local h, r = s.X / 2, math.min(s.Y, s.Z) / 2
	local n, v, f = r < 0.6 and 8 or r < 2 and 12 or 18, {}, {}
	for i = 0, n - 1 do local a = 2 * pi * i / n; table.insert(v, V(-h, cos(a) * r, sin(a) * r)); table.insert(v, V(h, cos(a) * r, sin(a) * r)) end
	local a, b = #v + 1, #v + 2
	table.insert(v, V(-h, 0, 0)); table.insert(v, V(h, 0, 0))
	for i = 0, n - 1 do
		local j = (i + 1) % n
		local p, q, p2, q2 = i * 2 + 1, i * 2 + 2, j * 2 + 1, j * 2 + 2
		local n1, n2 = V(0, cos(2 * pi * i / n), sin(2 * pi * i / n)), V(0, cos(2 * pi * j / n), sin(2 * pi * j / n))
		table.insert(f, { p, q2, q, n1, n2, n1 }); table.insert(f, { p, p2, q2, n1, n2, n2 })
		table.insert(f, { a, p2, p, -Vector3.xAxis, -Vector3.xAxis, -Vector3.xAxis }); table.insert(f, { b, q, q2, Vector3.xAxis, Vector3.xAxis, Vector3.xAxis })
	end
	return v, f
end
local function ball(s)
	local r = math.min(s.X, s.Y, s.Z) / 2
	local n, m, v, f = r < 0.6 and 8 or r < 2 and 12 or 18, r < 0.6 and 5 or r < 2 and 8 or 12, {}, {}
	for i = 0, m do for k = 0, n - 1 do local a, b = pi * i / m - pi / 2, 2 * pi * k / n; table.insert(v, V(cos(a) * sin(b), sin(a), cos(a) * cos(b)) * r) end end
	for i = 0, m - 1 do for k = 0, n - 1 do
		local a, b, c, d = i * n + k + 1, i * n + (k + 1) % n + 1, (i + 1) * n + (k + 1) % n + 1, (i + 1) * n + k + 1
		if i > 0 then table.insert(f, { a, b, c, v[a].Unit, v[b].Unit, v[c].Unit }) end
		if i < m - 1 then table.insert(f, { a, c, d, v[a].Unit, v[c].Unit, v[d].Unit }) end
	end end
	return v, f
end
local function flat(points, tris) -- every triangle with its own normal, turned outwards
	local v, f = {}, {}
	for _, t in tris do
		local a, b, c = points[t[1]], points[t[2]], points[t[3]]
		local n = (b - a):Cross(c - a)
		if n:Dot((a + b + c) / 3) < 0 then b, c, n = c, b, -n end
		n = n.Unit
		local k = #v
		table.insert(v, a); table.insert(v, b); table.insert(v, c)
		table.insert(f, { k + 1, k + 2, k + 3, n, n, n })
	end
	return v, f
end
local function wedge(s) -- low in front (-Z), tall at the back (+Z)
	local x, y, z = s.X / 2, s.Y / 2, s.Z / 2
	return flat({ V(-x, -y, -z), V(x, -y, -z), V(x, -y, z), V(-x, -y, z), V(-x, y, z), V(x, y, z) }, { { 1, 2, 3 }, { 1, 3, 4 }, { 4, 3, 6 }, { 4, 6, 5 }, { 1, 2, 6 }, { 1, 6, 5 }, { 1, 4, 5 }, { 2, 3, 6 } })
end
local function corner(s) -- the tall edge stands at +X -Z
	local x, y, z = s.X / 2, s.Y / 2, s.Z / 2
	return flat({ V(-x, -y, -z), V(x, -y, -z), V(x, -y, z), V(-x, -y, z), V(x, y, -z) }, { { 1, 2, 3 }, { 1, 3, 4 }, { 1, 2, 5 }, { 2, 3, 5 }, { 3, 4, 5 }, { 1, 4, 5 } })
end

local function allowed(size) return Bake.OFF.small + (Bake.OFF.big - Bake.OFF.small) * math.clamp((size - 2) / 4, 0, 1) end
local WORDS = { "name", "title", "word", "letter", "number", "oneof", "hundred", "sign", "plates", "hit", "power" } -- shapes with raised letters have one of these in their name
local function fine() return 0.05 end -- letters are as thin as the thinning is coarse: with the normal value FARNEL turns into HARNEL
local function lettered(name) for _, w in WORDS do if string.find(string.lower(name), w, 1, true) then return true end end return false end
local thinned = {}
local function thin(d, name) -- the same shape with as few triangles as possible
	if not thinned[d] then
		local v, f, from = Thin.mesh(d.v, d.f, lettered(name) and fine or allowed, d.c)
		local n, c
		-- shapes that carry their own colors keep them. Each face is found again by the sum of its three points
		local tone = {}
		local function key(p, t) local q = (p[t[1]] + p[t[2]] + p[t[3]]) * 200; return math.round(q.X) .. " " .. math.round(q.Y) .. " " .. math.round(q.Z) end
		if d.c then for i, t in f do tone[key(v, t)] = d.c[from[i]] end end
		v, f, n = Shapes.prepare({ v = v, f = f }, 55)
		if d.c then c = {}; for i, t in f do c[i] = tone[key(v, t)] or WHITE end end
		thinned[d] = { v = v, f = f, n = n, c = c, mid = d.mid, size = d.size }
	end
	return thinned[d]
end

---------------------------------------------------------------- which shape a part melts into
local function class(r)
	local p, mat, o = r.part, r.mat, r.o
	local t = p.Transparency
	if t > 0.02 then return "Clear" .. math.floor(t * 100 + 0.5) .. p.Color:ToHex(), "Smooth", p.Color, t end
	if mat == "Neon" then return "Neon" .. p.Color:ToHex(), "Neon", p.Color end
	local small = o and o.bump and o.bump < 0.7 -- fine studs would only be noise on a shelf
	if (mat == "Stud" or mat == "Paint") and not small then return mat, mat end
	if mat == "Chrome" then return "Chrome", "Chrome" end
	return "Smooth", "Smooth"
end

local recipes = {}
function Bake.recipe(id, fake)
	local mark = "" -- "" = the real one, otherwise the first letters of the mistakes
	for _, k in { "count", "color", "label", "seams" } do if fake and fake[k] then mark ..= string.sub(k, 1, 2) end end
	local full = mark == "" and id or id .. "-" .. mark
	if recipes[full] then return recipes[full] end
	local real = mark ~= "" and Bake.recipe(id) or nil
	local f, rec, names = Instance.new("Folder"), Items.recorder(), {}
	local draw = rec.shape
	function rec.shape(name, make, crease) local d = draw(name, make, crease); names[d] = name; return d end

	local base = Kit.new("Bake", f, CF())
	Items.build(id, base, CF(), 1, { still = true, record = rec, fake = fake })
	local joint = { [0] = base.origin } -- not CF(): the test copy of the market (Lab.luau) shifts everything
	for i, l in rec.limbs do joint[i] = l.joint; l.rel = joint[l.up]:ToObjectSpace(l.joint) end
	local buckets, order = {}, {}
	for _, r in rec.parts do
		local p = r.part
		local s = p.Size
		if p.Transparency < 0.98 and (math.max(s.X, s.Y, s.Z) >= TINY or r.mat == "Neon") then
			local key, mat, color, t = class(r)
			local place = r.limb .. "." .. key
			local b = buckets[place]
			local v, tri, cf, own
			local shape = rec.at[p]
			if shape then
				local d = thin(shape.data, names[shape.data])
				cf, v, tri, own = shape.cf, {}, {}, d.c
				local k = shape.size / d.size
				local back = d.size / shape.size -- normals stretch the other way round
				for i, q in d.v do v[i] = (q - d.mid) * k end
				for i, q in d.f do
					local n = d.n[i]
					tri[i] = { q[1], q[2], q[3], (n[1] * back).Unit, (n[2] * back).Unit, (n[3] * back).Unit }
				end
			else
				cf = p.CFrame
				if p:IsA("WedgePart") then v, tri = wedge(s) elseif p:IsA("CornerWedgePart") then v, tri = corner(s)
				elseif p.Shape == Enum.PartType.Cylinder then v, tri = cylinder(s) elseif p.Shape == Enum.PartType.Ball then v, tri = ball(s) else v, tri = box(s) end
			end
			if b and #b.f + #tri > LIMIT then b = nil end
			if not b then
				b = { limb = r.limb, key = key, mat = mat, color = color, t = t, v = {}, f = {}, n = {}, c = {}, raw = true }
				buckets[place] = b
				table.insert(order, b)
			end
			local rel, k = joint[r.limb]:ToObjectSpace(cf), #b.v
			for _, q in v do table.insert(b.v, rel * q) end
			for i, q in tri do
				table.insert(b.f, { q[1] + k, q[2] + k, q[3] + k })
				table.insert(b.n, { rel:VectorToWorldSpace(q[4]), rel:VectorToWorldSpace(q[5]), rel:VectorToWorldSpace(q[6]) })
				local tone = own and own[i]
				table.insert(b.c, tone and Color3.new(p.Color.R * tone.R, p.Color.G * tone.G, p.Color.B * tone.B) or p.Color)
			end
		end
	end
	local used, tris, twins = {}, 0, {}
	for _, b in real and real.pieces or {} do twins[b.sum] = b.name end
	for _, b in order do
		if b.color then b.c = nil end
		b.sum = b.mat .. (b.t or 0) .. ":" .. #b.v .. ":" .. #b.f .. ":" .. Shapes.hash(b)
		local name = string.format("low.%s.%d.%s", full, b.limb, b.key)
		used[name] = (used[name] or 0) + 1
		b.name = twins[b.sum] or used[name] > 1 and name .. "." .. used[name] or name
		twins[b.sum] = b.name
		tris += #b.f
	end
	f:Destroy()
	for _, t in rec.texts do t.at = joint[t.limb]:ToObjectSpace(t.cf) end
	recipes[full] = { limbs = rec.limbs, pieces = order, texts = rec.texts, triangles = tris }
	return recipes[full]
end

-- called by Items.build
function Bake.draw(id, s)
	local r = Bake.recipe(id, s.fake)
	local at = { [0] = s }
	for i, l in r.limbs do at[i] = at[l.up]:limb(l.name, l.rel, l.idle) end
	for _, b in r.pieces do at[b.limb]:mesh(b.name, function() return b end, b.color or WHITE, b.mat, { t = b.t }) end
	for _, t in r.texts do
		if t.h * s.u >= 0.09 then -- smaller words are only dots on a shelf
			local o = {}
			for k, v in t.o do o[k] = v end
			at[t.limb]:text(t.at, t.w, t.h, t.str, o)
		end
	end
end

return Bake
