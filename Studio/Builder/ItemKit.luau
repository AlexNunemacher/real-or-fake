--[[
	REAL OR FAKE - the kit for the collectibles. Every item is one function that builds it from studded parts.
	How to work with it, with examples: HOW TO BUILD ITEMS.md. The shapes: Shapes.luau. The movements: Studio/Scripts/ItemMotion.luau.

	Items.add("mustank", { name = "Mustank", family = "Cars", level = "Epic", yaw = 30 }, function(s) ... end)
	Items.build("mustank", parentBuilder, cframe, unit, opts)   -> Kit builder, .model is the finished item
		cframe  BOTTOM CENTRE, the front faces +Z
		unit    studs per design unit. 1 = big enough to look at every detail, on a shelf about 0.2
		opts    { fake = { count = true, color = true, label = true, seams = true } } builds the mistakes in
		        { low = true } the light copy for shelves: the same item melted into a few pieces (Bake.luau)
		        { far = true } with one more, invisible part "Far" that takes the place of all others when the player is far away (ItemIdle)
	Items.fit("mustank", w, h, d)   -> the unit that makes it fit into this box

	SPACE  x = right, y = up, z = towards the viewer. y = 0 is where it stands. LEFT and RIGHT are what the viewer sees.
	1 design unit = 1 stud bump on the item, so an item about 14 to 28 units long shows its studs nicely.
]]
local Kit = require(script.Parent.Kit)
local Shapes = require(script.Parent.Shapes)
local MaterialService = game:GetService("MaterialService")
local CollectionService = game:GetService("CollectionService")

local Items = { names = {}, info = {}, C = Kit.C, c = Kit.c, shade = Kit.shade, G = Shapes.G, families = {} }
local V, CF, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
Items.V, Items.CF = V, CF
function Items.rx(d) return A(rad(d), 0, 0) end
function Items.ry(d) return A(0, rad(d), 0) end
function Items.rz(d) return A(0, 0, rad(d)) end
Items.LEVELS = {
	Common = { color = Kit.c(150, 156, 172), price = 100 }, Rare = { color = Kit.c(58, 132, 255), price = 400 }, Epic = { color = Kit.c(146, 90, 242), price = 1500 },
	Legendary = { color = Kit.c(244, 166, 42), price = 6000 }, Mythic = { color = Kit.c(255, 112, 182), price = 20000 },
}

-- a table for big drawings that are needed more than once. Always take this one: Publish.luau empties it between two versions of an item, or it would not notice that one name stands for two drawings
local memories = {}
function Items.memory() local t = {}; table.insert(memories, t); return t end
function Items.forget() for _, t in memories do table.clear(t) end end

---------------------------------------------------------------- small studs: the same stud pictures as on the map, scaled down with the item
-- The light copies take the nearest of these sizes. A full model gets a picture of exactly its own size (exact): it is drawn so that every stud is whole, and with a picture that is only 5 % too big the studs at its edges would be cut
local SIZES = { 0.04, 0.05, 0.06, 0.08, 0.1, 0.125, 0.15, 0.2, 0.25, 0.3, 0.4, 0.5, 0.6, 0.75, 1 }
local function variant(bump, shiny, exact) -- bump = size of one bump in studs. shiny = metal and lacquer
	local best = SIZES[1]
	for _, s in SIZES do if math.abs(math.log(s / bump)) < math.abs(math.log(best / bump)) then best = s end end
	local near = best == 1 and not shiny and "StudPlain" or string.format("%s%03d", shiny and "StudShine" or "StudItem", best * 1000 + 0.5)
	if not exact or math.abs(best / bump - 1) < 0.002 then return near end
	local size = math.floor(bump * 10000 + 0.5) / 10000
	local name = string.format("%s%04d", shiny and "ShineExact" or "StudExact", size * 10000 + 0.5)
	if not MaterialService:FindFirstChild(name) then -- a copy of the nearest one: only the size is different, so it takes no more memory
		local v = MaterialService:FindFirstChild(near)
		if not v then return near end
		v = v:Clone()
		v.Name, v.StudsPerTile = name, 8 * size
		v.Parent = MaterialService
	end
	return name
end
-- at the end of a build: exact pictures that no part uses any more are thrown away
function Items.tidyMaterials()
	local used, n = {}, 0
	for _, where in { workspace, game:GetService("ServerStorage"), game:GetService("ReplicatedStorage") } do
		for _, p in where:GetDescendants() do if p:IsA("BasePart") then used[p.MaterialVariant] = true end end
	end
	for _, v in MaterialService:GetChildren() do
		if string.find(v.Name, "Exact%d+$") then if used[v.Name] then n += 1 else v:Destroy() end end
	end
	return n
end
-- a full model is made a hair smaller than its room, to the next round size, so that few different pictures are needed
function Items.step(unit) local n = unit < 0.25 and 200 or 100; return math.max(math.floor(unit * n + 1e-6), 1) / n end
local METAL, POLISHED = "rbxassetid://81667879713868", "rbxassetid://139377792378141" -- plain grey pictures (Art/Stud Textures/Shine_160 and Shine_40): how much metal, how rough
Items.variant = variant
function Items.installMaterials()
	if game:GetService("RunService"):IsRunning() then return end -- they are saved in the place. Game code may not read or change the pictures of a material, only Studio may
	local base = MaterialService:FindFirstChild("StudPlain")
	if not base then Kit.installMaterials(); base = MaterialService.StudPlain end
	for _, s in SIZES do for _, shiny in { false, true } do
		local name = variant(s, shiny)
		if name ~= "StudPlain" then
			local v = MaterialService:FindFirstChild(name) or base:Clone()
			v.Name, v.ColorMap, v.NormalMap, v.BaseMaterial = name, base.ColorMap, base.NormalMap, base.BaseMaterial
			v.RoughnessMap, v.MetalnessMap = shiny and POLISHED or base.RoughnessMap, shiny and METAL or ""
			v.StudsPerTile = 8 * s
			v.Parent = MaterialService
		end
	end end
end
-- material names for items: { real material, studded?, mirror }. The mirror shows the sky: above 0.15 every colour turns light blue. Studded surfaces ignore it
local MATS = {
	Stud = { Enum.Material.Plastic, true, 0 }, -- normal
	Paint = { Enum.Material.Plastic, true, 0, true }, -- studded and shiny: car paint, lacquer, gold, steel
	Smooth = { Enum.Material.SmoothPlastic, false, 0 },
	Gloss = { Enum.Material.SmoothPlastic, false, 0.04 }, -- smooth and glossy: glass eyes, car windows, enamel
	Chrome = { Enum.Material.SmoothPlastic, false, 0.1 }, -- polished metal, take a colour that is darker than you think
	Neon = { Enum.Material.Neon, false, 0 },
	Glass = { Enum.Material.Glass, false, 0 },
}
Items.MATS = MATS

---------------------------------------------------------------- the builder of an item. All numbers are design units
local S = {}
S.__index = S
local function grow(cf, u) return cf.Rotation + cf.Position * u end
function S:finish(p, mat, o)
	local m = MATS[mat or "Stud"] or error("unknown material " .. tostring(mat))
	p.Material = m[1]
	p.MaterialVariant = m[2] and variant(self.u * (o and o.bump or 1), m[4], self.exact) or ""
	p.Reflectance = o and o.reflect or m[3]
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = self.shadow and mat ~= "Neon" and mat ~= "Glass" and not (o and o.t and o.t > 0.3) and math.max(p.Size.X, p.Size.Y, p.Size.Z) >= 1.6
	if o and o.t then p.Transparency = o.t end
	if o and o.name then p.Name = o.name elseif p.Name == "" or p.Name == "Smooth" then p.Name = mat or "Stud" end
	if self.log then table.insert(self.log.parts, { part = p, mat = mat or "Stud", o = o, limb = self.li }) end
	return p
end
-- log = a recorder (Items.recorder) writes down what is drawn. rec = the same, but only while the light copy for the shelves is drawn: then an item may draw small things simpler
local function derive(self, b, li) return setmetatable({ b = b, u = self.u, exact = self.exact, fake = self.fake, shadow = self.shadow, id = self.id, checks = self.checks, home = self.home, log = self.log, rec = self.rec, li = li or self.li }, S) end
local RAW = { solid = false, shadow = false }
local KEEP = { solid = false, shadow = false, keep = true }
function S:turn(cf) -- the same item, turned or moved working space
	return derive(self, setmetatable({ model = self.b.model, origin = self.b.origin * grow(cf, self.u) }, getmetatable(self.b)))
end
-- a box looks the same when it is turned half round, but its painted stud shadows do not: they have to fall down, or towards the viewer. Picks the best of the four ways
function S:upright(cf)
	local r = self.home:ToObjectSpace(cf)
	local y = r.UpVector.Y
	if y < -0.05 or (math.abs(y) <= 0.05 and r.UpVector.Z > 0.05) then cf *= A(0, 0, math.pi) end
	local l = self.home:ToObjectSpace(cf).LookVector
	if l.Y > 0.05 or (math.abs(l.Y) <= 0.05 and l.Z < 0) then cf *= A(0, math.pi, 0) end
	return cf
end
-- a piece that moves. cf = its joint. idle = see ItemMotion, for example "turn z 6 3" or "spin y 8"
function S:limb(name, cf, idle)
	local b = self.b:sub(name, grow(cf or CF(), self.u))
	b.model.WorldPivot = b.origin
	if idle then -- slides are written in design units
		local u = self.u
		idle = string.gsub(idle, "(slide%s+%S+%s+)([%-%d%.]+)", function(a, n) return a .. string.format("%.5g", tonumber(n) :: number * u) end)
		b.model:SetAttribute("Idle", idle)
	end
	if self.log then table.insert(self.log.limbs, { name = name, up = self.li, joint = b.origin, idle = idle }) end
	return derive(self, b, self.log and #self.log.limbs or nil)
end
-- the place where a fake can be wrong. kind = "count", "color", "label" or "seams"
function S:check(kind, real, fake)
	self.checks[kind] = true
	if self.fake[kind] then return fake end
	return real
end
function S:box(cx, y0, cz, sx, sy, sz, col, mat, o) return self:part(CF(cx, y0 + sy / 2, cz), sx, sy, sz, col, mat, o) end
function S:part(cf, sx, sy, sz, col, mat, o)
	local p = self.b:part(grow(cf, self.u), V(sx, sy, sz) * self.u, col, "Smooth", KEEP)
	p.CFrame = self:upright(p.CFrame)
	return self:finish(p, mat, o)
end
function S:wedge(cx, y0, cz, sx, sy, sz, yaw, col, mat, o) local u = self.u; return self:finish(self.b:wedge(cx * u, y0 * u, cz * u, sx * u, sy * u, sz * u, yaw, col, "Smooth", RAW), mat, o) end
function S:wedgeCF(cf, sx, sy, sz, col, mat, o) return self:finish(self.b:wedgeCF(grow(cf, self.u), V(sx, sy, sz) * self.u, col, "Smooth", RAW), mat, o) end
function S:cyl(cx, y0, cz, d, h, col, mat, o) local u = self.u; return self:finish(self.b:cyl(cx * u, y0 * u, cz * u, d * u, h * u, col, "Smooth", RAW), mat, o) end
function S:cylZ(cx, cy, cz, d, len, col, mat, o) local u = self.u; return self:finish(self.b:cylZ(cx * u, cy * u, cz * u, d * u, len * u, col, "Smooth", RAW), mat, o) end
function S:cylX(cx, cy, cz, d, len, col, mat, o) local u = self.u; return self:finish(self.b:cylX(cx * u, cy * u, cz * u, d * u, len * u, col, "Smooth", RAW), mat, o) end
function S:cylCF(cf, d, len, col, mat, o) local u = self.u; return self:finish(self.b:cylCF(grow(cf, u), d * u, len * u, col, "Smooth", RAW), mat, o) end -- long axis = X of cf
function S:ball(cx, cy, cz, d, col, mat, o) local u = self.u; return self:finish(self.b:ball(cx * u, cy * u, cz * u, d * u, col, "Smooth", RAW), mat, o) end
function S:beam(p0, p1, w, h, col, mat, o)
	local u = self.u
	local p = self.b:beam(p0 * u, p1 * u, w * u, h * u, col, "Smooth", RAW)
	p.CFrame = self:upright(p.CFrame)
	return self:finish(p, mat, o)
end -- straight bar between two points
-- a ready shape (list in Shapes.luau). cx, cz = middle, y0 = bottom. o.turn = CFrame rotation around its middle
function S:sh(shape, cx, y0, cz, sx, sy, sz, col, mat, o)
	local cf = CF(cx, y0 + sy / 2, cz)
	if o and o.turn then cf *= o.turn end
	return self:shCF(shape, cf, sx, sy, sz, col, mat, o)
end
local function meshed(self, name, make, cf, size, col, mat, o)
	local p, e
	if self.log then -- Bake.luau, Publish.luau and Items.size only want to know what is where: a plain box takes the place of the shape
		p, e = Instance.new("Part"), self.log.shape(name, make, o and o.crease)
		p.Anchored, p.Size, p.CFrame = true, size * self.u, self.b.origin * grow(cf, self.u)
		self.log.at[p] = { data = e, cf = self.b.origin * grow(cf, self.u), size = size * self.u }
	else
		p, e = Shapes.part(name, self.b.origin * grow(cf, self.u), size * self.u, make, o and o.crease)
	end
	p.Color = col
	p.Name = o and o.name or name
	p.Parent = self.b.model
	Kit.made += 1
	return self:finish(p, mat, o), e
end
function S:shCF(shape, cf, sx, sy, sz, col, mat, o) return meshed(self, shape, nil, cf, V(sx, sy, sz), col, mat, o) end -- cf = middle
-- an own shape, drawn in design units, it lands exactly where it was drawn. name must be unique in the whole game: "mustank.body"
-- the same name with the same drawing can be used again (left and right wheel). o.at = CFrame to move it, o.size = Vector3 to stretch it
function S:mesh(name, draw, col, mat, o)
	local e = self.log and self.log.shape(name, draw, o and o.crease) or Shapes.get(name, draw, o and o.crease)
	local k = o and o.size or V(1, 1, 1)
	return (meshed(self, name, draw, (o and o.at or CF()) * CF(e.mid * k), e.size * k, col, mat, o))
end
-- a studded body: like s:mesh, but cut into cells, so round and sloping places get clean studs (G.cells in Shapes.luau). o.room = { lowest, highest corner } of the item is needed
-- o.paint = function(point) -> color paints it (then col = white, also for drawings made with G.tint). o.bump = size of the studs. The parts are called name1, name2 ...
local celled = Items.memory()
function S:studded(name, draw, col, mat, o)
	local function painted(g) local m = draw(g); return o.paint and g.tint({ { m, o.paint } }, o.crease) or m end
	if self.rec then return self:mesh(name, painted, col, mat, o) end -- the light copy melts everything into one piece anyway
	local function all()
		if not celled[name] then celled[name] = Shapes.G.cells(painted(Shapes.G), o.bump or 1, o.room, o.crease, o.most) end
		return celled[name]
	end
	for i = 1, Shapes.pieces(name) or #all() do self:mesh(name .. i, function() return all()[i] end, col, mat, o) end
end
-- painted words. cf = middle, faces +Z of cf. o: color, stroke (color or false), align, pad, font
function S:text(cf, w, h, str, o)
	local u = self.u
	o = o or {}
	o.pps, o.dist = math.clamp(44 / u, 30, 400), math.clamp(260 * u, 40, 260)
	if o.lit == nil then o.lit = true end -- words take the light of the place, only lamps and screens shine
	if self.log then table.insert(self.log.texts, { cf = self.b.origin * grow(cf, u), w = w, h = h, str = str, o = o, limb = self.li }) end
	return self.b:text(grow(cf, u) * CF(0, 0, -0.019), w * u, h * u, str, o) -- the sheet with the words is 0.05 studs thick, also on a small item. Pushed back, or the letters would hover in front of their plate
end
-- flat picture made of little blocks, rows = { "..RR..", ... }, colours = { R = color }. px = size of one block. depths = { R = 1.5 } makes a color thicker
function S:pixels(rows, colours, cf, px, depth, mat, o)
	local u = self.u
	local before = #self.b.model:GetChildren()
	local s = self.b:pixels(rows, colours, grow(cf, u), px * u, depth * u, "Smooth", { shadow = false, depths = o and o.depths, name = o and o.name })
	for _, p in s.model:GetChildren() do self:finish(p, mat or "Smooth", o and { bump = o.bump, reflect = o.reflect, t = o.t }) end
	return s, before
end
-- things in a circle: fn(sub, i, angle) builds one of n pieces, turned around the axis "x", "y" or "z" of cf
function S:around(cf, axis, n, fn, from, to)
	from, to = from or 0, to or 360
	local full = math.abs(to - from) >= 359.9
	for i = 1, n do
		local a = from + (to - from) * (i - 1) / (full and n or math.max(n - 1, 1))
		fn(self:turn(cf * (axis == "x" and A(rad(a), 0, 0) or axis == "z" and A(0, 0, rad(a)) or A(0, rad(a), 0))), i, a)
	end
end
-- lightning bolt, faces +Z of cf
function S:bolt(cf, w, h, t, col, mat, o)
	for _, q in { 0, 180 } do self:wedgeCF(cf * A(0, 0, rad(q)) * CF(-w * 0.12, h * 0.21, 0) * A(0, rad(90), 0), t, h * 0.58, w * 0.76, col, mat or "Smooth", o) end
end

---------------------------------------------------------------- the list of items
function Items.add(id, info, fn)
	assert(not Items.info[id], "item " .. id .. " exists twice")
	assert(Items.LEVELS[info.level], id .. ": unknown level")
	info.id, info.fn = id, fn
	Items.info[id] = info
	table.insert(Items.names, id)
	if not Items.families[info.family] then Items.families[info.family] = {} end
	table.insert(Items.families[info.family], id)
end

function Items.build(id, parent, cf, unit, o)
	o = o or {}
	local info = Items.info[id] or error("no item " .. tostring(id))
	unit = unit or 1
	local b = parent:sub(info.name, cf)
	local root = Instance.new("Part") -- the middle of all movements, see ItemMotion
	root.Name, root.Anchored, root.CanCollide, root.CanQuery, root.CanTouch, root.CastShadow, root.Transparency = "Root", true, false, false, false, false, 1
	root.Size = V(0.1, 0.1, 0.1)
	root.CFrame = b.origin
	root.Parent = b.model
	b.model.PrimaryPart = root
	root.PivotOffset = A(0, math.pi, 0) -- so PivotTo(marker.CFrame) shows the front to where the marker looks
	local s = setmetatable({ b = b, u = unit, exact = not o.low and not o.record, fake = o.fake or {}, shadow = unit >= 0.45, id = id, checks = {}, home = b.origin, log = o.record, rec = o.record and o.record.light and o.record or nil, li = o.record and 0 }, S)
	if o.low then require(script.Parent.Bake).draw(id, s) else
		info.fn(s)
		info.checks = s.checks
	end
	if not o.record then -- a little film shows its first picture until ItemMotion takes over. The others wait hidden, otherwise all lie on top of each other
		for _, m in b.model:GetDescendants() do
			local nr = m:IsA("Model") and string.match(m:GetAttribute("Idle") or "", "frame%s+(%d+)")
			if nr and nr ~= "1" then
				for _, p in m:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 1 then p:SetAttribute("Seen", p.Transparency); p.Transparency = 1 end end
			end
		end
	end
	if o.far and not o.record then -- one single part for looking at it from far away. It waits invisible until ItemIdle swaps it in
		local Bake = require(script.Parent.Bake)
		local p = s:mesh(Bake.farName(id, s.fake), function() return Bake.far(id, s.fake) end, Color3.new(1, 1, 1), "Smooth", { name = "Far" })
		p.Transparency, p.CastShadow = 1, s.shadow
	end
	b.model:SetAttribute("Unit", unit)
	b.model.ModelStreamingMode = Enum.ModelStreamingMode.Atomic -- arrives in one piece on the player's device
	b.model:SetAttribute("Item", id)
	b.model:SetAttribute("Family", info.family)
	b.model:SetAttribute("Level", info.level)
	b.model:SetAttribute("Yaw", info.yaw or 0)
	if not o.still then CollectionService:AddTag(b.model, "Item") end
	return b, s
end

function Items.recorder(sizes) -- writes down what an item is made of, without making its shapes. sizes = true: only size and middle of the shapes are needed, the running game finds them in its list
	local rec, known = { parts = {}, texts = {}, limbs = {}, at = {} }, {}
	function rec.shape(name, make, crease)
		if not known[name] then known[name] = sizes and Shapes.known(name) or Shapes.data(name, make, crease) end
		return known[name]
	end
	return rec
end
local measured = {}
function Items.size(id) -- width, height, depth in design units
	if not measured[id] then
		local f = Instance.new("Folder")
		local b = Items.build(id, Kit.new("Measure", f, CF()), CF(), 1, { still = true, record = Items.recorder(true) })
		local a, z = V(1e9, 1e9, 1e9), V(-1e9, -1e9, -1e9)
		for _, p in b.model:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 then
				local h, c = p.Size / 2, p.CFrame
				local e = V(math.abs(c.RightVector.X) * h.X + math.abs(c.UpVector.X) * h.Y + math.abs(c.LookVector.X) * h.Z, math.abs(c.RightVector.Y) * h.X + math.abs(c.UpVector.Y) * h.Y + math.abs(c.LookVector.Y) * h.Z, math.abs(c.RightVector.Z) * h.X + math.abs(c.UpVector.Z) * h.Y + math.abs(c.LookVector.Z) * h.Z)
				a, z = a:Min(c.Position - e), z:Max(c.Position + e)
			end
		end
		f:Destroy()
		measured[id] = { size = z - a, low = a.Y, mid = (a + z) / 2 }
	end
	return measured[id].size, measured[id]
end
function Items.fit(id, w, h, d) local s = Items.size(id); return math.min(w / s.X, h / s.Y, d / s.Z) end

return Items
