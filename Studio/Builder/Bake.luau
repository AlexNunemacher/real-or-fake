--[[
	REAL OR FAKE - makes the finished copies of an item.
	A drawing has 40 to 140 parts, and round things made of so many parts can not carry whole studs. So nothing is shown as it is drawn: this file draws the item once,
	lays the studs on it face by face (Studs.luau) and melts everything that moves together into one shape per material (each triangle keeps its color).
	The movements stay. Triangles that nobody can ever see, because another part of the same piece covers them, are left out (Hidden.luau).
	There are three copies:

	Items.build(id, parent, cframe, unit, {})                   the big one, about 20 parts and 20 thousand triangles: table, stage, hand, roofs, Fake of the Day
	Items.build(id, parent, cframe, unit, { low = true })       the light one, 4 to 20 parts and a third of the triangles: shelves, stalls and counters
	Items.build(id, parent, cframe, unit, { far = true })       puts one more, invisible part "Far" in: the whole item in ONE shape for looking at it from far away, no movement,
	                                                            about 1500 triangles. The client script ItemIdle swaps it with the rest

	FAKES   The big copy can show any mixture of mistakes, see "the big copy" below. A light one shows a wrong color and nothing else, for the other mistakes a player has to
	look at the big one. Only the fakes that stand on the map (Layout.LOW_FAKES) have a light copy with all their mistakes. Bake.versions says which light copies there are.
	NAMES   "big.<item>.<limb>.<material>", "low.<item> ..." and "far.<item>". They are uploaded by Publish.luau. Pieces that look the same (two wheels) share one shape.
	RECIPES Melting one item takes one to three seconds. While building that is fine, but a running game would stand still for that long. So a full build writes down what every
	copy is made of (Bake.write, texts in ServerStorage.Collectibles.Recipes), and the running game only reads that: one or two thousandths of a second.
]]
local Kit = require(script.Parent.Kit)
local Shapes = require(script.Parent.Shapes)
local Items = require(script.Parent.ItemKit)
local Thin = require(script.Parent.Thin)
local Hidden = require(script.Parent.Hidden)
local Studs = require(script.Parent.Studs)
local Layout = require(script.Parent.Layout)
local HttpService = game:GetService("HttpService")
local V, CF, rad, sin, cos, pi = Vector3.new, CFrame.new, math.rad, math.sin, math.cos, math.pi
local Bake = {}
local WHITE = Color3.new(1, 1, 1)
Bake.OFF = { small = 0.22, big = 0.09 } -- how far the thinned surface may be off (design units, see Thin.luau): pieces under 2 units, pieces over 6 units
local LIMIT = 18000 -- triangles in one shape, Roblox refuses more than 20000
local TINY = 0.45 -- parts smaller than this (design units) are left out
Bake.trace = false -- true: every face remembers the part it comes from (piece.s), for Tools/ItemAudit.luau
Bake.ROW = 13 -- so many studs lie along the longest side of an item. More for things with many small panels, fewer for big plain ones: row = in the head of the item (Items.add)
function Bake.bump(id) local s = Items.size(id); return math.max(s.X, s.Y, s.Z) / (Items.info[id].row or Bake.ROW) end -- size of one stud in design units
-- ready shapes that are round about their y axis: the studs run around them
local ROUND = {}
for _, n in { "taper80", "taper60", "taper40", "cone", "knurl", "cog", "oval", "ovalsoft" } do ROUND[n] = 2 end
local PLAIN = { Flat = true, Glossy = true } -- materials without studs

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
local function cylinder(s, big) -- long axis X, like Roblox
	local h, r = s.X / 2, math.min(s.Y, s.Z) / 2
	local n, v, f = r < 0.6 and 8 or r < 2 and 12 or 18, {}, {}
	if big then n = r < 0.25 and 10 or r < 0.8 and 16 or r < 3 and 24 or 36 end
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
local function ball(s, big)
	local r = math.min(s.X, s.Y, s.Z) / 2
	local n, m, v, f = r < 0.6 and 8 or r < 2 and 12 or 18, r < 0.6 and 5 or r < 2 and 8 or 12, {}, {}
	if big then n, m = r < 0.25 and 10 or r < 0.8 and 16 or r < 3 and 24 or 32, r < 0.25 and 6 or r < 0.8 and 10 or r < 3 and 14 or 20 end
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

local function allowed(size, thick) -- never more than half of what a thin layer is thick, or eyes and stars look chewed. A layer as thin as paper must not melt into the one below it: then both lie in one plane and flicker
	return math.min(Bake.OFF.small + (Bake.OFF.big - Bake.OFF.small) * math.clamp((size - 2) / 4, 0, 1), math.max(thick * 0.5, thick > 0.005 and math.min(0.03, thick * 0.8) or 0.03))
end
-- thins a surface and gives it new normals. Shapes that carry their own colors keep them: every face remembers which one it was before
local function lean(points, faces, tones, may, crease, close)
	local v, f, from = Thin.mesh(points, faces, may, tones, close)
	local was, n, c = {}, nil, nil
	v, f, n = Shapes.prepare({ v = v, f = f }, crease, was)
	if tones then c = {}; for i in f do c[i] = tones[from[was[i]]] end end
	return v, f, n, c
end
local WORDS = { "name", "title", "word", "letter", "number", "oneof", "hundred", "sign", "hit", "power" } -- shapes with raised letters have one of these in their name
local function fine() return 0.05 end -- letters are as thin as the thinning is coarse: with the normal value FARNEL turns into HARNEL
local function finest() return 0.012 end -- for the big copy: only triangles that change nothing go away
local function lettered(name)
	name = string.gsub(string.gsub(string.lower(name), "enamel", ""), "white", "") -- these two only look as if they had a name or a hit in them
	for _, w in WORDS do if string.find(name, w, 1, true) then return true end end
	return false
end
local thinned, polished = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
local function thin(d, name, big) -- the same shape with as few triangles as possible
	local done = big and polished or thinned
	if not done[d] then
		local v, f, n, c = lean(d.v, d.f, d.c, big and finest or lettered(name) and fine or allowed, big and 40 or 55, big and 0.05 or nil)
		done[d] = { v = v, f = f, n = n, c = c, mid = d.mid, size = d.size }
	end
	return done[d]
end
-- the triangles of one part. q = { class, shape, size, cf, data, name }. Gives: where its middle is, points, faces with three normals, own colors, is it round
local function surface(q, big)
	if q.data then
		local d = thin(q.data, q.name, big)
		local v, tri = {}, {}
		local k = q.size / d.size
		local back = d.size / q.size -- normals stretch the other way round
		for i, p in d.v do v[i] = (p - d.mid) * k end
		for i, t in d.f do
			local n = d.n[i]
			tri[i] = { t[1], t[2], t[3], (n[1] * back).Unit, (n[2] * back).Unit, (n[3] * back).Unit }
		end
		return q.cf, v, tri, d.c, ROUND[q.name]
	end
	local v, tri
	if q.class == "WedgePart" then v, tri = wedge(q.size) elseif q.class == "CornerWedgePart" then v, tri = corner(q.size)
	elseif q.shape == Enum.PartType.Cylinder then v, tri = cylinder(q.size, big); return q.cf, v, tri, nil, 1
	elseif q.shape == Enum.PartType.Ball then v, tri = ball(q.size, big); return q.cf, v, tri, nil, "ball"
	else v, tri = box(q.size) end
	return q.cf, v, tri, nil, false
end
local function plate(q) -- where raised letters stand and how big they are. The studs behind them are left out
	local s, cf = q.size, q.cf
	if s.Y < s.X and s.Y < s.Z then return cf * CFrame.Angles(pi / 2, 0, 0), s.X, s.Z elseif s.X < s.Z then return cf * CFrame.Angles(0, pi / 2, 0), s.Z, s.Y end
	return cf, s.X, s.Y
end
local function wordList(texts, parts) -- texts = { { cf, w, h } }, parts = { q }, everything in the world of the drawing
	local words = {}
	for _, w in texts do table.insert(words, { at = w.cf, w = w.w, h = w.h }) end
	for _, q in parts do
		if q.data and lettered(q.name) then
			local cf, w, h = plate(q)
			table.insert(words, { at = cf, w = w, h = h })
			table.insert(words, { at = cf * CFrame.Angles(0, pi, 0), w = w, h = h })
		end
	end
	return words
end
-- melts one part into the piece b. rel = where the middle of the part is in the piece
local function pour(b, q, big, bump, home, words, rel)
	local cf, v, tri, own, round = surface(q, big)
	local laid
	if b.u then
		local near = {}
		for i, w in words do near[i] = { at = cf:ToObjectSpace(w.at), w = w.w, h = w.h } end
		v, tri, own, laid = Studs.lay(v, tri, own, { bump = bump, turn = home:ToObjectSpace(cf), round = round, plain = PLAIN[q.mat] or q.data and lettered(q.name), words = near, clear = q.t > 0.02 })
	end
	local k, col = #b.v, q.color
	for _, p in v do table.insert(b.v, rel * p) end
	for i, t in tri do
		table.insert(b.f, { t[1] + k, t[2] + k, t[3] + k })
		table.insert(b.n, { rel:VectorToWorldSpace(t[4]), rel:VectorToWorldSpace(t[5]), rel:VectorToWorldSpace(t[6]) })
		local tone = own and own[i]
		table.insert(b.c, tone and Color3.new(col.R * tone.R, col.G * tone.G, col.B * tone.B) or col)
		if laid then table.insert(b.u, laid[i]) end
		if b.s then table.insert(b.s, q) end
	end
end

---------------------------------------------------------------- which shape a part melts into
local function class(q)
	local mat, t = q.mat, q.t
	if t > 0.02 then -- clear plastic has studs like everything else, only window glass (Flat, Glossy) stays plain
		local n = math.floor(t * 100 + 0.5)
		if PLAIN[mat] then return "Glass" .. n .. q.color:ToHex(), mat, q.color, t end
		return "Clear" .. n, "LaidShine", nil, t
	end
	if mat == "Neon" then return "Neon" .. q.color:ToHex(), "Neon", q.color end
	if mat == "Paint" or mat == "Gloss" or mat == "Chrome" or mat == "Glossy" then return "Shine", "LaidShine" end
	return "Dull", "Laid"
end

-- what the recorder wrote down about one part
local function note(r, rec, names)
	local p, s = r.part, rec.at[r.part]
	return { class = p.ClassName, shape = p:IsA("Part") and p.Shape or nil, size = s and s.size or p.Size, cf = s and s.cf or p.CFrame, data = s and s.data, name = s and names[s.data], color = p.Color, t = p.Transparency, mat = r.mat, limb = r.limb }
end

-- takes out the triangles that nobody can ever see. list = pieces that always move together. only = set of the pieces to cut, the others only cover them. quick = no second look
local function strip(list, only, quick)
	local v, f, mine = {}, {}, only and {}
	for _, b in list do
		local k, cut = #v, only == nil or only[b] == true
		table.move(b.v, 1, #b.v, k + 1, v)
		for _, t in b.f do table.insert(f, { t[1] + k, t[2] + k, t[3] + k }); if mine then table.insert(mine, cut) end end
	end
	local seen, at = Hidden.faces(v, f), 0
	if not quick then Hidden.again(v, f, seen, mine) end
	for _, b in list do
		if only and not only[b] then at += #b.f; continue end
		local new, P, F, N, C, U, S = {}, {}, {}, {}, b.c and {}, b.u and {}, b.s and {}
		local function keep(i) if not new[i] then table.insert(P, b.v[i]); new[i] = #P end return new[i] end
		for i, t in b.f do
			if seen[at + i] then
				table.insert(F, { keep(t[1]), keep(t[2]), keep(t[3]) })
				table.insert(N, b.n[i])
				if C then table.insert(C, b.c[i]) end
				if U then table.insert(U, b.u[i]) end
				if S then table.insert(S, b.s[i]) end
			end
		end
		at += #b.f
		if #F > 0 then
			local lo, hi = P[1], P[1]
			for _, p in P do lo, hi = lo:Min(p), hi:Max(p) end
			local s = hi - lo
			if math.min(s.X, s.Y, s.Z) < 0.01 then -- only one flat face is left. Roblox makes nothing out of a shape without any thickness, so a crumb that nobody can see lies behind it
				local t, k = F[1], #P
				local a = P[t[1]]
				local behind = a - (P[t[2]] - a):Cross(P[t[3]] - a).Unit * 0.02
				for i = 1, 3 do P[k + i] = behind + (P[t[i]] - a) * 0.01 end
				table.insert(F, { k + 1, k + 2, k + 3 })
				for _, list in { N, C or {}, U or {}, S or {} } do list[#F] = list[1] end
			end
		end
		b.v, b.f, b.n, b.c, b.u, b.s = P, F, N, C, U, S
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
	elseif kind == "Vector3" then return { ["="] = "Vector3", v = { v.X, v.Y, v.Z } }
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
	elseif kind == "Vector3" then return V(q[1], q[2], q[3])
	elseif kind == "Enum" then return (Enum :: any)[q[1]][q[2]]
	elseif kind == "Font" then return Font.new(q[1], (Enum.FontWeight :: any)[q[2]], (Enum.FontStyle :: any)[q[3]]) end
	for i, w in v do v[i] = open(w) end
	return v
end
function Bake.write(id, folder) -- one text per copy of this item. Gives back how many
	local n = 0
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
	local r = Bake.big(id, true)
	local limbs, pieces, texts = {}, {}, {}
	for i, l in r.limbs do limbs[i] = { name = l.name, up = l.up, rel = l.rel, idle = l.idle, T = l.T } end
	for i, b in r.pieces do pieces[i] = { name = b.name, limb = b.limb, mat = b.mat, color = b.color, t = b.t, T = b.T } end
	for i, t in r.texts do texts[i] = { limb = t.limb, at = t.at, w = t.w, h = t.h, str = t.str, o = t.o, T = t.T } end
	local v = Instance.new("StringValue")
	v.Name = id .. "=big"
	v.Value = HttpService:JSONEncode(pack({ limbs = limbs, pieces = pieces, texts = texts, kinds = r.kinds, triangles = r.triangles, size = r.size, low = r.low, mid = r.mid }))
	v.Parent = folder
	task.wait()
	return n + 1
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
	if recipes[full] and not (draw and recipes[full].bare) then return recipes[full] end
	local real = mark ~= "" and Bake.recipe(id, nil, true) or nil
	local f, rec, names = Instance.new("Folder"), Items.recorder(), {}
	rec.light = true -- the items may draw small things simpler now (s.rec)
	local inner = rec.shape
	function rec.shape(name, make, crease) local d = inner(name, make, crease); names[d] = name; return d end

	local base = Kit.new("Bake", f, CF())
	Items.build(id, base, CF(), 1, { still = true, record = rec, fake = fake })
	local joint = { [0] = base.origin } -- not CF(): the test copy of the market (Lab.luau) shifts everything
	for i, l in rec.limbs do joint[i] = l.joint; l.rel = joint[l.up]:ToObjectSpace(l.joint) end
	local parts = {}
	for i, r in rec.parts do parts[i] = note(r, rec, names) end
	local words, bump = wordList(rec.texts, parts), Bake.bump(id)
	local buckets, order = {}, {}
	for _, q in parts do
		if q.t < 0.98 and (math.max(q.size.X, q.size.Y, q.size.Z) >= TINY or q.mat == "Neon") then
			local key, mat, color, t = class(q)
			local place = q.limb .. "." .. key
			local b = buckets[place]
			if b and #b.f > LIMIT * 0.6 then b = nil end
			if not b then
				b = { limb = q.limb, key = key, mat = mat, color = color, t = t, v = {}, f = {}, n = {}, c = {}, u = Items.MATS[mat][3] and {} or nil, s = Bake.trace and {} or nil, raw = true }
				buckets[place] = b
				table.insert(order, b)
			end
			pour(b, q, false, bump, base.origin, words, joint[q.limb]:ToObjectSpace(q.cf))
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
	recipes[full] = { limbs = rec.limbs, pieces = order, texts = rec.texts, triangles = tris, fake = fake }
	return recipes[full]
end

---------------------------------------------------------------- the big copy: every detail, for the table, the stage, the hand and the roofs
--[[
	The same melting, but fine: nothing is left out and the round things stay round. A fake can have any mixture of mistakes, so the big copy is made of layers:
	what is the same in every version lies in one layer, what only the real one has in the next, what only comes with a wrong label in another one, and so on.
	Every piece and every limb knows in which versions it can be seen: T = a number with one bit for every mixture. Any fake is put together from that without melting again.
]]
Bake.KINDS = { "count", "color", "label", "seams", "eyes" } -- "eyes" is only for the first robot of the tutorial (info.eyes)
local function mixture(kinds, fake) -- which bit
	local n = 0
	for i, kind in kinds do if fake and fake[kind] then n += 2 ^ (i - 1) end end
	return 2 ^ n
end
local bigs, writtenBig = {}, {}
local function readBig(id)
	if writtenBig[id] == nil then
		local store = game:GetService("ServerStorage"):FindFirstChild("Collectibles")
		store = store and store:FindFirstChild("Recipes")
		local v = store and store:FindFirstChild(id .. "=big")
		writtenBig[id] = v and open(HttpService:JSONDecode(v.Value)) or false
	end
	return writtenBig[id]
end
Bake.written = readBig -- also has the size of the item, so the running game does not have to draw it for that
function Bake.big(id, draw)
	local written = Shapes.quick and not draw and readBig(id)
	if written then return written end
	if bigs[id] and not (draw and bigs[id].bare) then return bigs[id] end
	local info = Items.info[id]
	local f, base = Instance.new("Folder"), nil
	local drawn, names = {}, {} -- one drawing for all versions
	local limbs, limbAt, parts, partAt, texts, textAt = {}, {}, {}, {}, {}, {}
	local function n(x) return math.floor(x * 1000 + 0.5) end
	local function place(cf) local x, y, z, a, b, c, d, e, g, h, i, j = cf:GetComponents(); return table.concat({ n(x), n(y), n(z), n(a), n(b), n(c), n(d), n(e), n(g), n(h), n(i), n(j) }, ",") end
	local kinds = {}
	local function look(mask)
		local fake = {}
		for i, kind in kinds do fake[kind] = bit32.btest(mask, 2 ^ (i - 1)) end
		local T = 2 ^ mask
		local rec = Items.recorder(false, drawn)
		local inner = rec.shape
		function rec.shape(name, make, crease) local d = inner(name, make, crease); names[d] = name; return d end
		base = Kit.new("Big", f, CF())
		local _, s = Items.build(id, base, CF(), 1, { still = true, record = rec, fake = fake })
		local seen = {}
		local function add(list, at, sign, make) -- the same thing in the same place as in another version? Then it is the same thing
			seen[sign] = (seen[sign] or 0) + 1
			sign ..= "#" .. seen[sign]
			if not at[sign] then table.insert(list, make()); at[sign] = #list end
			list[at[sign]].T = bit32.bor(list[at[sign]].T or 0, T)
			return at[sign]
		end
		local mine, joint = { [0] = 0 }, { [0] = base.origin } -- limbs of this version -> limbs of all versions
		for i, l in rec.limbs do
			joint[i] = l.joint
			local rel = joint[l.up]:ToObjectSpace(l.joint)
			mine[i] = add(limbs, limbAt, "limb" .. mine[l.up] .. "/" .. l.name .. "/" .. place(rel) .. "/" .. (l.idle or ""), function() return { name = l.name, up = mine[l.up], rel = rel, idle = l.idle, joint = l.joint } end)
		end
		for _, r in rec.parts do
			local q = note(r, rec, names)
			q.limb = mine[q.limb]
			add(parts, partAt, table.concat({ "part", q.limb, q.name or q.class .. tostring(q.shape), place(q.cf), n(q.size.X), n(q.size.Y), n(q.size.Z), q.color:ToHex(), n(q.t), q.mat }, "/"), function() return q end)
		end
		for _, t in rec.texts do
			local o = {}
			for k, v in t.o do table.insert(o, k .. "=" .. tostring(v)) end
			table.sort(o)
			add(texts, textAt, table.concat({ "text", mine[t.limb], place(t.cf), n(t.w), n(t.h), t.str, table.concat(o, ";") }, "/"), function() return { limb = mine[t.limb], at = joint[t.limb]:ToObjectSpace(t.cf), cf = t.cf, w = t.w, h = t.h, str = t.str, o = t.o } end)
		end
		f:ClearAllChildren()
		return s.checks
	end
	local checks = look(0)
	for _, kind in Bake.KINDS do if checks[kind] or kind == "eyes" and info.eyes then table.insert(kinds, kind) end end
	for mask = 1, 2 ^ #kinds - 1 do look(mask) end
	local ALL = 2 ^ (2 ^ #kinds) - 1

	local words, bump = wordList(texts, parts), Bake.bump(id)
	local buckets, order = {}, {}
	for _, q in parts do
		if q.t < 0.98 then
			local key, mat, color, t = class(q)
			local spot = q.limb .. "." .. key .. "." .. q.T
			local b = buckets[spot]
			if b and #b.f > LIMIT * 0.6 then b = nil end
			if not b then
				b = { limb = q.limb, key = key, mat = mat, color = color, t = t, T = q.T, v = {}, f = {}, n = {}, c = {}, u = Items.MATS[mat][3] and {} or nil, s = Bake.trace and {} or nil, raw = true }
				buckets[spot] = b
				table.insert(order, b)
			end
			pour(b, q, true, bump, base.origin, words, (q.limb == 0 and base.origin or limbs[q.limb].joint):ToObjectSpace(q.cf))
			task.wait()
		end
	end
	local cut = {}
	for _, b in order do
		if not b.t and not cut[b] then -- all pieces that are there in the same versions are cut together
			local list, same = {}, {}
			for _, a in order do if not a.t and a.limb == b.limb and bit32.band(a.T, b.T) == b.T then table.insert(list, a); if a.T == b.T then same[a], cut[a] = true, true end end end -- only what is there whenever b is there can cover it
			strip(list, same)
			task.wait()
		end
	end
	for i = #order, 1, -1 do if #order[i].f == 0 then table.remove(order, i) end end
	local used, tris, twins = {}, 0, {}
	for _, b in order do
		if b.color then b.c = nil end
		b.sum = b.mat .. (b.t or 0) .. ":" .. #b.v .. ":" .. #b.f .. ":" .. Shapes.hash(b)
		local name = string.format("big.%s.%d.%s%s", id, b.limb, b.key, b.T == ALL and "" or string.format(".t%x", b.T))
		used[name] = (used[name] or 0) + 1
		b.name = twins[b.sum] or used[name] > 1 and name .. "." .. used[name] or name
		twins[b.sum] = b.name
		if bit32.btest(b.T, 1) then tris += #b.f end
	end
	f:Destroy()
	local size, more = Items.size(id)
	bigs[id] = { limbs = limbs, pieces = order, texts = texts, kinds = kinds, triangles = tris, size = size, low = more.low, mid = more.mid }
	return bigs[id]
end
-- The points of all finished copies together fill more than a gigabyte. A full build throws them away as soon as an item is done. What a copy is made of stays, and if anybody asks for a drawing again, the item is melted again
function Bake.release(id)
	local function bare(r)
		r.bare, r.far = true, nil
		for _, b in r.pieces do
			b.v, b.f, b.n, b.c, b.u, b.s = nil, nil, nil, nil, nil, nil
			local u = Shapes.used[b.name]
			if u and u.uploaded then u.data = nil end
		end
	end
	if bigs[id] then bare(bigs[id]) end
	for full, r in recipes do if full == id or string.sub(full, 1, #id + 1) == id .. "-" then bare(r) end end
end
function Bake.names(id) -- the shapes that any version of this item can need
	local list = {}
	for _, b in Bake.big(id).pieces do list[b.name] = true end
	for _, fake in Bake.versions(id) do for _, b in Bake.recipe(id, fake).pieces do list[b.name] = true end end
	for _, fake in { {}, { color = true } } do list[Bake.farName(id, fake)] = true end
	return list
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
		strip({ best }, nil, true)
		return #best.f <= Bake.FAR.most
	end
	for _, step in Bake.FAR.steps do if try(step) then break end end
	if best.lost > 0.08 then -- many little ones that make up the look together (the mirror tiles of the disco duck): keep them, unless that gets too heavy
		local first = best
		try(Bake.FAR.steps[#Bake.FAR.steps], true)
		if #best.f > Bake.FAR.most * 2 then best = first end
	end
	local faces = {}
	for i, t in best.f do faces[i] = { t[1], t[2], t[3], best.n[i][1], best.n[i][2], best.n[i][3] } end
	best.v, faces, best.c, best.u = Studs.lay(best.v, faces, best.c, { bump = Bake.bump(id), turn = CF() })
	best.f, best.n = {}, {}
	for i, t in faces do best.f[i], best.n[i] = { t[1], t[2], t[3] }, { t[4], t[5], t[6] } end
	r.far = best
	return best
end

-- called by Items.build
function Bake.drawBig(id, s)
	local r = Bake.big(id)
	local T, at = mixture(r.kinds, s.fake), { [0] = s }
	local function drawing(b)
		if b.v then return b end
		for _, q in Bake.big(id, true).pieces do if q.name == b.name then return q end end
		error("the big copy of " .. id .. " is older than its drawing: run a full Build.run() again", 0)
	end
	for i, l in r.limbs do if bit32.btest(l.T, T) then at[i] = at[l.up]:limb(l.name, l.rel, l.idle) end end
	for _, b in r.pieces do if bit32.btest(b.T, T) then at[b.limb]:mesh(b.name, function() return drawing(b) end, b.color or WHITE, b.mat, { t = b.t }) end end
	for _, t in r.texts do
		if bit32.btest(t.T, T) then
			local o = {}
			for k, v in t.o do o[k] = v end
			at[t.limb]:text(t.at, t.w, t.h, t.str, o)
		end
	end
	for _, kind in r.kinds do if kind ~= "eyes" then s.checks[kind] = true end end
end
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
