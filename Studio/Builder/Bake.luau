--[[
	REAL OR FAKE - the light copy of an item, for shelves and stalls.
	A full item has 40 to 140 parts. That is fine for the one in your hand, but not for a street full of shops.
	This file draws the item once, melts everything that does not move into one shape per material (each triangle keeps its color)
	and does the same for every moving piece. The movements stay. 4 to 20 parts are left, with about a third of the triangles.
	Triangles that nobody can ever see, because another part of the same piece covers them, are left out (Hidden.luau).

	Items.build(id, parent, cframe, unit, { low = true })       that is all you need. With fake = { color = true } the mistakes are melted in too
	The shapes are called "low.<item>.<piece>.<material>" and are uploaded like the others (Publish.luau). Pieces that look the same
	(two wheels, everything a fake has right) share one shape.

	Bake.far(id, fake) is the whole item in ONE shape, for looking at it from far away: no studs, no movement, about 1500 triangles ("far.<item>").
	Items.build(..., { far = true }) puts it in as the invisible part "Far", and the client script ItemIdle swaps it with the rest.

	Melting one item takes up to a second and a half. While building that is fine, but a running game would stand still for that long. So a full build
	writes down what every finished light copy is made of (Bake.write, one text per copy in ServerStorage.Collectibles.Recipes), and the running game
	only reads that: one thousandth of a second. Bake.versions says which copies there are: the real one, the one with the wrong color, and the
	fakes that stand on the map (Layout.LOW_FAKES). Any other fake looks like the real one on a shelf, and only a wrong color can be seen.
	For the other mistakes a player has to look at the full item.
]]
local Kit = require(script.Parent.Kit)
local Shapes = require(script.Parent.Shapes)
local Items = require(script.Parent.ItemKit)
local Thin = require(script.Parent.Thin)
local Hidden = require(script.Parent.Hidden)
local Layout = require(script.Parent.Layout)
local HttpService = game:GetService("HttpService")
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
		n = n.Unit
		if n:Dot((a + b + c) / 3) < -1e-4 then b, c, n = c, b, -n end -- a slope runs right through the middle: there the order of the points in the list below decides
		local k = #v
		table.insert(v, a); table.insert(v, b); table.insert(v, c)
		table.insert(f, { k + 1, k + 2, k + 3, n, n, n })
	end
	return v, f
end
local function wedge(s) -- low in front (-Z), tall at the back (+Z)
	local x, y, z = s.X / 2, s.Y / 2, s.Z / 2
	return flat({ V(-x, -y, -z), V(x, -y, -z), V(x, -y, z), V(-x, -y, z), V(-x, y, z), V(x, y, z) }, { { 1, 2, 3 }, { 1, 3, 4 }, { 4, 3, 6 }, { 4, 6, 5 }, { 1, 6, 2 }, { 1, 5, 6 }, { 1, 4, 5 }, { 2, 3, 6 } })
end
local function corner(s) -- the tall edge stands at +X -Z
	local x, y, z = s.X / 2, s.Y / 2, s.Z / 2
	return flat({ V(-x, -y, -z), V(x, -y, -z), V(x, -y, z), V(-x, -y, z), V(x, y, -z) }, { { 1, 2, 3 }, { 1, 3, 4 }, { 1, 2, 5 }, { 2, 3, 5 }, { 3, 5, 4 }, { 1, 4, 5 } })
end

local function allowed(size) return Bake.OFF.small + (Bake.OFF.big - Bake.OFF.small) * math.clamp((size - 2) / 4, 0, 1) end
-- thins a surface and gives it new normals. Shapes that carry their own colors keep them: each face is found again by the sum of its three points
local function lean(points, faces, tones, may, crease)
	local v, f, from = Thin.mesh(points, faces, may, tones)
	local n, c
	local tone = {}
	local function key(p, t) local q = (p[t[1]] + p[t[2]] + p[t[3]]) * 200; return math.round(q.X) .. " " .. math.round(q.Y) .. " " .. math.round(q.Z) end
	if tones then for i, t in f do tone[key(v, t)] = tones[from[i]] end end
	v, f, n = Shapes.prepare({ v = v, f = f }, crease)
	if tones then c = {}; for i, t in f do c[i] = tone[key(v, t)] or WHITE end end
	return v, f, n, c
end
local WORDS = { "name", "title", "word", "letter", "number", "oneof", "hundred", "sign", "plates", "hit", "power" } -- shapes with raised letters have one of these in their name
local function fine() return 0.05 end -- letters are as thin as the thinning is coarse: with the normal value FARNEL turns into HARNEL
local function lettered(name) for _, w in WORDS do if string.find(string.lower(name), w, 1, true) then return true end end return false end
local thinned = {}
local function thin(d, name) -- the same shape with as few triangles as possible
	if not thinned[d] then
		local v, f, n, c = lean(d.v, d.f, d.c, lettered(name) and fine or allowed, 55)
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

-- takes out the triangles that nobody can ever see. list = pieces that always move together
local function strip(list)
	local v, f = {}, {}
	for _, b in list do
		local k = #v
		table.move(b.v, 1, #b.v, k + 1, v)
		for _, t in b.f do table.insert(f, { t[1] + k, t[2] + k, t[3] + k }) end
	end
	local seen, at = Hidden.faces(v, f), 0
	for _, b in list do
		local new, P, F, N, C = {}, {}, {}, {}, b.c and {}
		local function keep(i) if not new[i] then table.insert(P, b.v[i]); new[i] = #P end return new[i] end
		for i, t in b.f do
			if seen[at + i] then
				table.insert(F, { keep(t[1]), keep(t[2]), keep(t[3]) })
				table.insert(N, b.n[i])
				if C then table.insert(C, b.c[i]) end
			end
		end
		at += #b.f
		b.v, b.f, b.n, b.c = P, F, N, C
	end
end

local MARKS = { { "count", "nu" }, { "color", "co" }, { "label", "la" }, { "seams", "se" } } -- count and color both start with "co", so count is "nu" like number. Two mistakes with one mark would show each other's copy
local function letters(fake) -- "" = the real one, otherwise the marks of its mistakes
	local s = ""
	for _, k in MARKS do if fake and fake[k[1]] then s ..= k[2] end end
	return s
end
local function fullName(id, mark) return mark == "" and id or id .. "-" .. mark end

---------------------------------------------------------------- the finished copies, written down for the running game (see above)
function Bake.versions(id)
	local list, seen = { {}, { color = true } }, { [""] = true, co = true }
	for _, q in Layout.LOW_FAKES do
		local mark = letters(q[2])
		if q[1] == id and not seen[mark] then seen[mark] = true; table.insert(list, q[2]) end
	end
	return list
end
local function pack(v) -- JSON only knows numbers, words and lists. Everything else gets the mark "="
	local kind = typeof(v)
	if kind == "CFrame" then
		local t = { v:GetComponents() }
		for i, n in t do t[i] = math.round(n * 1e5) / 1e5 end
		return { ["="] = "CFrame", v = t }
	elseif kind == "Color3" then return { ["="] = "Color3", v = v:ToHex() }
	elseif kind == "EnumItem" then return { ["="] = "Enum", v = { tostring(v.EnumType), v.Name } }
	elseif kind == "Font" then return { ["="] = "Font", v = { v.Family, v.Weight.Name, v.Style.Name } }
	elseif kind == "table" then
		local t = {}
		for i, q in v do t[i] = pack(q) end
		return t
	end
	return v
end
local function open(v)
	if type(v) ~= "table" then return v end
	local kind, q = v["="], v.v
	if kind == "CFrame" then return CF(unpack(q))
	elseif kind == "Color3" then return Color3.fromHex(q)
	elseif kind == "Enum" then return (Enum :: any)[q[1]][q[2]]
	elseif kind == "Font" then return Font.new(q[1], (Enum.FontWeight :: any)[q[2]], (Enum.FontStyle :: any)[q[3]]) end
	for i, w in v do v[i] = open(w) end
	return v
end
function Bake.write(folder) -- one text per light copy. Gives back how many
	local n = 0
	for _, id in Items.names do
		for _, fake in Bake.versions(id) do
			local r = Bake.recipe(id, fake, true)
			local limbs, pieces, texts = {}, {}, {}
			for i, l in r.limbs do limbs[i] = { name = l.name, up = l.up, rel = l.rel, idle = l.idle } end
			for i, b in r.pieces do pieces[i] = { name = b.name, limb = b.limb, mat = b.mat, color = b.color, t = b.t } end
			for i, t in r.texts do texts[i] = { limb = t.limb, at = t.at, w = t.w, h = t.h, str = t.str, o = t.o } end
			local v = Instance.new("StringValue")
			v.Name = fullName(id, letters(fake))
			v.Value = HttpService:JSONEncode(pack({ fake = fake, limbs = limbs, pieces = pieces, texts = texts }))
			v.Parent = folder
			n += 1
		end
		task.wait()
	end
	return n
end
local finished = {}
local function read(id, fake)
	local full = fullName(id, letters(fake))
	if finished[full] == nil then
		local store = game:GetService("ServerStorage"):FindFirstChild("Collectibles")
		store = store and store:FindFirstChild("Recipes")
		local v = store and (store:FindFirstChild(full) or fake and fake.color and store:FindFirstChild(fullName(id, "co")) or store:FindFirstChild(id))
		finished[full] = v and open(HttpService:JSONDecode(v.Value)) or false
	end
	return finished[full]
end

local recipes = {}
function Bake.recipe(id, fake, draw) -- draw = true: really melts it, also in the running game
	local written = Shapes.quick and not draw and read(id, fake)
	if written then return written end
	local mark = letters(fake)
	local full = fullName(id, mark)
	if recipes[full] then return recipes[full] end
	local real = mark ~= "" and Bake.recipe(id, nil, true) or nil
	local f, rec, names = Instance.new("Folder"), Items.recorder(), {}
	rec.light = true -- the items may draw small things simpler now (s.rec)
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
	local solid = {} -- see-through pieces cover nothing
	for _, b in order do if not b.t then solid[b.limb] = solid[b.limb] or {}; table.insert(solid[b.limb], b) end end
	for _, l in solid do strip(l) end
	for i = #order, 1, -1 do if #order[i].f == 0 then table.remove(order, i) end end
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

-- the whole item in ONE part, for looking at it from far away: only outline and colors, no studs, no movement. ItemIdle swaps it in.
-- A fake looks like the real one from there, only a wrong color can be seen
Bake.FAR = { most = 1500, steps = { { 0.2, 0.6 }, { 0.3, 0.8 }, { 0.45, 0.9 }, { 0.6, 1 }, { 0.8, 1.3 } } } -- triangles, and what may be tried: { how far off the surface may be, loose pieces under this size are left out }
function Bake.farName(id, fake) return "far." .. id .. (fake and fake.color and "-co" or "") end
function Bake.far(id, fake)
	local r = Bake.recipe(id, fake and fake.color and { color = true } or nil, true)
	if r.far then return r.far end
	local at, hidden = { [0] = CF() }, {}
	for i, l in r.limbs do
		local nr = string.match(l.idle or "", "frame%s+(%d+)")
		at[i], hidden[i] = at[l.up] * l.rel, hidden[l.up] or nr ~= nil and nr ~= "1"
	end
	local v, f, c = {}, {}, {}
	for _, b in r.pieces do
		if b.t or hidden[b.limb] then continue end
		local cf, ids, new = at[b.limb], {}, {}
		for i, p in b.v do -- the same place = the same point, otherwise nothing hangs together
			local q = cf * p
			local k = string.format("%d,%d,%d", math.round(q.X * 500), math.round(q.Y * 500), math.round(q.Z * 500))
			if not ids[k] then table.insert(v, q); ids[k] = #v end
			new[i] = ids[k]
		end
		for i, t in b.f do
			local x, y, z = new[t[1]], new[t[2]], new[t[3]]
			if x ~= y and y ~= z and x ~= z then table.insert(f, { x, y, z }); table.insert(c, b.c and b.c[i] or b.color) end
		end
	end
	-- loose little pieces (rivets, letters) are only dots from there
	local up, lo, hi = table.create(#v, 0), {}, {}
	for i = 1, #v do up[i] = i end
	local function find(i) while up[i] ~= i do up[i] = up[up[i]]; i = up[i] end return i end
	for _, t in f do local a = find(t[1]); up[find(t[2])] = a; up[find(t[3])] = a end
	for i, p in v do local a = find(i); lo[a], hi[a] = lo[a] and lo[a]:Min(p) or p, hi[a] and hi[a]:Max(p) or p end
	local size, area, total = table.create(#f, 0), table.create(#f, 0), 0
	for i, t in f do
		local a = find(t[1])
		local s = hi[a] - lo[a]
		size[i], area[i] = math.max(s.X, s.Y, s.Z), (v[t[2]] - v[t[1]]):Cross(v[t[3]] - v[t[1]]).Magnitude
		total += area[i]
	end
	local best
	local function try(step, all)
		local f2, c2, lost = {}, {}, 0
		for i, t in f do if all or size[i] >= step[2] then table.insert(f2, t); table.insert(c2, c[i]) else lost += area[i] end end
		best = { name = Bake.farName(id, fake), raw = true, step = step, lost = lost / total }
		best.v, best.f, best.n, best.c = lean(v, f2, c2, function(size) return math.min(step[1], size * 0.17) end, 50) -- small pieces (ears, wheels) keep their form
		strip({ best })
		return #best.f <= Bake.FAR.most
	end
	for _, step in Bake.FAR.steps do if try(step) then break end end
	if best.lost > 0.08 then -- many little ones that make up the look together (the mirror tiles of the disco duck): keep them, unless that gets too heavy
		local first = best
		try(Bake.FAR.steps[#Bake.FAR.steps], true)
		if #best.f > Bake.FAR.most * 2 then best = first end
	end
	r.far = best
	return best
end

-- called by Items.build
function Bake.draw(id, s)
	local r = Bake.recipe(id, s.fake)
	local at = { [0] = s }
	for i, l in r.limbs do at[i] = at[l.up]:limb(l.name, l.rel, l.idle) end
	local function drawing(b) -- a copy that was only read has no points. They are needed when its shape is not uploaded yet
		if b.v then return b end
		for _, q in Bake.recipe(id, r.fake, true).pieces do if q.name == b.name then return q end end
		error("the light copy of " .. id .. " is older than its drawing: run a full Build.run() again", 0)
	end
	for _, b in r.pieces do at[b.limb]:mesh(b.name, function() return drawing(b) end, b.color or WHITE, b.mat, { t = b.t }) end
	for _, t in r.texts do
		if t.h * s.u >= 0.09 then -- smaller words are only dots on a shelf
			local o = {}
			for k, v in t.o do o[k] = v end
			at[t.limb]:text(t.at, t.w, t.h, t.str, o)
		end
	end
end

return Bake
