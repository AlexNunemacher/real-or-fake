--[[
	REAL OR FAKE - building kit
	Every map piece is made with this module, so all of it shares one stud, one grid and one set of colours.

	LOCAL SPACE OF A BUILDER:  x = right, y = up, z = towards the viewer. The FRONT of anything faces +Z.
	GRID: 1 stud = 1 bump. Whole-number sizes always show whole studs. Use 0.5 only for thin trims.

	local b = Kit.new("Name", parentInstance, originCFrame)
	b:box(cx, y0, cz,  sx, sy, sz,  color, mat, opts)      centre x/z, BOTTOM y
	b:span(x0,y0,z0, x1,y1,z1, color, mat, opts)           from corner to corner
	b:part(localCFrame, size, color, mat, opts)            any rotation, cframe = centre
	mats: Plain Plaza Tile Snow Brick Plank Roof Stone Leaf  PlainBig BrickBig StoneBig LeafBig  Fit Flat Neon Glass
		EVERYTHING carries studs. Fit (its old name Smooth works too) = the studs shrink until only whole ones are on this part: for trims, small things and odd sizes.
		Flat = really smooth. Only for things that are no material: the shadow behind a word, a glint on a window
	opts: { solid=bool, shadow=bool, name=string, tag=string, turn=bool (pattern 90 deg), t=transparency, keep=bool (keep rotation), bump=size of one stud with Fit }
]]
local Kit = {}

local MaterialService = game:GetService("MaterialService")
local CollectionService = game:GetService("CollectionService")

---------------------------------------------------------------- materials
local ID = "rbxassetid://"
local MAPS = {
	StudPlain = { 93860627068868, 86996428152745, 71473797053623, 8 },
	StudPlaza = { 112167046852005, 86760212625302, 84102830674634, 8 },
	StudTile = { 115940887012021, 86760212625302, 84102830674634, 8 },
	StudSnow = { 95488196530742, 86760212625302, 84102830674634, 8 },
	StudBrick = { 114714946880412, 94425763340997, 126849011875885, 8 },
	StudPlank = { 106274899158096, 110296861545250, 132460297957508, 8 },
	StudRoof = { 128811044295805, 120213746040832, 118673338769329, 8 },
	StudStone = { 95877799327775, 125980231864508, 107761739711408, 8 },
	StudLeaf = { 92400401246911, 86996428152745, 71473797053623, 8 },
	-- same pictures at double size: for big or far-away things, so they stay calm at a distance
	StudPlainBig = { 93860627068868, 86996428152745, 71473797053623, 16 },
	-- one and a half times size: one bump on every block of letters with px = 1.5
	StudPlainMid = { 93860627068868, 86996428152745, 71473797053623, 12 },
	StudTileBig = { 115940887012021, 86760212625302, 84102830674634, 16 },
	StudBrickBig = { 114714946880412, 94425763340997, 126849011875885, 16 },
	StudStoneBig = { 95877799327775, 125980231864508, 107761739711408, 16 },
	StudRoofBig = { 128811044295805, 120213746040832, 118673338769329, 16 },
	StudLeafBig = { 92400401246911, 86996428152745, 71473797053623, 16 },
}
-- the same studs in other sizes, for parts that are not as long as a row of whole studs. The numbers are the size of one stud
local BUMPS = { 1.25, 1, 0.9, 0.8, 0.75, 0.7, 0.6, 0.5, 0.45, 0.4, 0.35, 0.3, 0.25, 0.2 }
local function bumpName(b) return b == 1 and "StudPlain" or string.format("StudItem%03d", b * 1000 + 0.5) end
for _, b in BUMPS do if b ~= 1 then local q = table.clone(MAPS.StudPlain); q[4] = 8 * b; MAPS[bumpName(b)] = q end end
function Kit.installMaterials()
	for name, m in MAPS do
		local v = MaterialService:FindFirstChild(name) or Instance.new("MaterialVariant")
		v.Name = name
		v.BaseMaterial = Enum.Material.Plastic
		v.MaterialPattern = Enum.MaterialPattern.Regular
		v.ColorMap = ID .. m[1]
		v.NormalMap = ID .. m[2]
		v.RoughnessMap = ID .. m[3]
		v.StudsPerTile = m[4]
		v.Parent = MaterialService
	end
end

---------------------------------------------------------------- colours
local function c(r, g, b) return Color3.fromRGB(r, g, b) end
Kit.c = c
local C = {
	-- ground
	plaza = c(244, 214, 166), stone = c(196, 198, 222), stoneDark = c(140, 144, 178), grass = c(112, 200, 84), grassDark = c(78, 170, 72), dirt = c(168, 112, 72),
	-- building
	cream = c(255, 243, 220), white = c(255, 252, 246), brick = c(226, 112, 66), brickDark = c(178, 78, 50), sand = c(246, 206, 142),
	woodLight = c(226, 160, 92), wood = c(182, 114, 64), woodDark = c(116, 70, 46),
	navy = c(46, 48, 86), navyLight = c(74, 80, 134), ink = c(30, 28, 48), gold = c(244, 166, 42), goldDark = c(200, 116, 28), -- the sun makes these brighter and more yellow on screen
	-- game
	real = c(66, 208, 92), realDark = c(34, 146, 70), fake = c(242, 60, 70), fakeDark = c(176, 30, 56),
	-- auction
	royal = c(112, 66, 204), royalDark = c(72, 40, 142), curtain = c(222, 44, 72), curtainDark = c(168, 24, 60),
	-- light
	lamp = c(255, 210, 116), lampGlow = c(172, 118, 82), lampLight = c(255, 190, 110), sky = c(140, 216, 255), glass = c(170, 228, 255), water = c(72, 190, 246),
	-- eight shops
	red = c(238, 66, 72), orange = c(255, 138, 44), yellow = c(255, 196, 46), green = c(72, 198, 92),
	teal = c(32, 196, 188), blue = c(58, 132, 255), purple = c(146, 90, 242), pink = c(255, 112, 182),
}
Kit.C = C
Kit.SHOPS = { "red", "orange", "yellow", "green", "teal", "blue", "purple", "pink" }
function Kit.shade(col, k) -- k below 1 = darker and a little richer, above 1 = lighter
	local h, s, v = col:ToHSV()
	if k <= 1 then return Color3.fromHSV(h, math.clamp(s * (1 + (1 - k) * 0.35), 0, 1), v * k) end
	return col:Lerp(Color3.new(1, 1, 1), math.clamp(k - 1, 0, 1))
end
local shade = Kit.shade

---------------------------------------------------------------- one part
local MAT = { Flat = { Enum.Material.SmoothPlastic, "" }, Neon = { Enum.Material.Neon, "" }, Glass = { Enum.Material.Glass, "" } }
for name in MAPS do MAT[string.sub(name, 5)] = { Enum.Material.Plastic, name } end

-- Which studs fit? Their pattern starts at one corner of a face, and at the other end it may be cut through a stud. A stud covers the middle 57 % of its square,
-- so an end is clean when up to 22 % of a square are left over or missing. Every stud size is tried, and the one with the least cut studs wins. Of two equal ones, the one closer to the normal size
local function cut(d, b) local r = d / b % 1; if r <= 0.22 or r >= 0.78 then return 0 end return 1 - math.abs(r - 0.5) / 0.28 * 0.8 end
local function faces(class, s, shape)
	if shape == Enum.PartType.Cylinder then return { { s.Y, s.Z, 0.785 }, { s.X, math.pi * s.Y, 0.5 } } end
	if shape == Enum.PartType.Ball then return { { s.X, s.X, 1 } } end
	if class == "WedgePart" then return { { s.X, s.Y, 1 }, { s.X, s.Z, 1 }, { s.X, math.sqrt(s.Y ^ 2 + s.Z ^ 2), 1 }, { s.Y, s.Z, 0.5 } } end
	return { { s.X, s.Y, 1 }, { s.X, s.Z, 1 }, { s.Y, s.Z, 1 } }
end
local function share(size, class, shape, b) -- how much of the part shows cut studs or none at all, 0 to 1
	local bad, all = 0, 0
	for _, f in faces(class, size, shape) do
		local w, h = f[1], f[2]
		local thin = math.min(w, h)
		local a = w * h * f[3] * math.clamp(thin / 0.5, 0.15, 1) -- narrow edges are hardly seen
		all += a
		bad += a * (thin < b * 0.78 and 1 or math.min(cut(w, b) * math.min(1, b / w) + cut(h, b) * math.min(1, b / h), 1))
	end
	return bad / all
end
-- A box may also grow or shrink a hair, so that its row of studs ends clean. Nobody sees less than a tenth of a stud, but everybody sees half a stud
local HAIR = 0.09
local function hair(d, b)
	local r = d / b % 1
	if r <= 0.22 or r >= 0.78 or d < b then return 0 end
	local less, more = (r - 0.2) * b, (0.8 - r) * b
	local by = less < more and -less or more
	return math.abs(by) <= math.min(HAIR, d * 0.12) and by or 0
end
local fits = {}
function Kit.fit(size, class, shape) -- size of one stud for this part, and by how much the part changes (nil = not at all). nil = the part is too small for any
	local key = string.format("%.2f %.2f %.2f %s", size.X, size.Y, size.Z, shape and shape.Name or class or "Part")
	if fits[key] == nil then
		local best, least, change = nil, 0.5, nil
		for _, b in BUMPS do
			local by = (class or "Part") == "Part" and not shape and Vector3.new(hair(size.X, b), hair(size.Y, b), hair(size.Z, b)) or Vector3.zero
			local bad = share(size + by, class, shape, b)
			local s = bad + (bad > 0 and 0.04 or 0) + 0.08 * math.abs(math.log(b, 2)) + (by ~= Vector3.zero and 0.01 or 0) -- a bit smaller but whole is better than one cut row
			if s < least then best, least, change = b, s, by ~= Vector3.zero and by or nil end
		end
		fits[key] = best and { best, change } or false
	end
	local f = fits[key]
	if f then return f[1], f[2] end
	return nil
end
-- "Plain" has studs of the normal size. Only a box that would show half studs gets the next size that fits. Big floors and walls stay, there one row does not count
local function plainFit(size)
	if share(size, "Part", nil, 1) <= 0.05 then return 1 end
	local b, by = Kit.fit(size, "Part", nil)
	if not b or b < 0.5 then return 1 end
	return b, by
end
function Kit.exact(b) -- the name of a stud picture in exactly this size, for words and pictures made of blocks. While building it is made when it is missing
	for _, q in BUMPS do if math.abs(q / b - 1) < 0.004 then return bumpName(q) end end
	local name = string.format("StudExact%04d", b * 10000 + 0.5)
	if MaterialService:FindFirstChild(name) then return name end
	local base = MaterialService:FindFirstChild("StudPlain")
	if base and not game:GetService("RunService"):IsRunning() then
		local v = base:Clone()
		v.Name, v.StudsPerTile = name, 8 * b
		v.Parent = MaterialService
		return name
	end
	local near = BUMPS[1]
	for _, q in BUMPS do if math.abs(math.log(q / b)) < math.abs(math.log(near / b)) then near = q end end
	return bumpName(near)
end
-- at the end of a full build, and when the map was copied into another place (the pictures do not come along):
-- stud pictures of exact sizes that are missing are made, and those that no part uses any more are thrown away
function Kit.tidyMaterials()
	local used, n = {}, 0
	for _, where in { workspace, game:GetService("ServerStorage"), game:GetService("ReplicatedStorage") } do
		for _, p in where:GetDescendants() do if p:IsA("BasePart") then used[p.MaterialVariant] = true end end
	end
	for name in used do
		local size = tonumber(string.match(name, "^StudExact(%d+)$"))
		if size then Kit.exact(size / 10000) end
	end
	for _, v in MaterialService:GetChildren() do
		if used[v.Name] then n += 1 elseif not MAPS[v.Name] and string.find(v.Name, "^%a+%d+$") then v:Destroy() end
	end
	return n
end

Kit.made = 0
local function raw(class, parent, cf, size, col, mat, o, shape)
	local p = Instance.new(class)
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Size = size
	p.CFrame = cf
	p.Color = mat == "Neon" and col == C.lamp and C.lampGlow or col -- Neon shines about twice as bright as its colour
	if shape then p.Shape = shape end
	if mat == "Smooth" or mat == "Fit" then
		local b, by = o and o.bump, nil
		if not b then b, by = Kit.fit(size, class, shape) end
		p.Material = b and Enum.Material.Plastic or Enum.Material.SmoothPlastic
		if b then p.MaterialVariant = Kit.exact(b) end
		if by then p.Size = size + by end
	elseif (mat or "Plain") == "Plain" and class == "Part" and not shape and not (o and (o.bump or o.t == 1)) then
		local b, by = plainFit(size)
		p.Material = Enum.Material.Plastic
		p.MaterialVariant = Kit.exact(b)
		if by then p.Size = size + by end
	else
		local m = MAT[mat or "Plain"]
		if not m then error("unknown material " .. tostring(mat)) end
		p.Material = m[1]
		if m[2] ~= "" then p.MaterialVariant = m[2] end
	end
	local vol, big = size.X * size.Y * size.Z, math.max(size.X, size.Y, size.Z)
	local solid = vol >= 6
	if o and o.solid ~= nil then solid = o.solid end
	p.CanCollide = solid
	p.CanQuery = solid
	p.CanTouch = false
	local shadow = big >= 2 and mat ~= "Neon" and mat ~= "Glass"
	if o and o.shadow ~= nil then shadow = o.shadow end
	p.CastShadow = shadow
	if o then
		if o.t then p.Transparency = o.t end
		if o.reflect then p.Reflectance = o.reflect end
		if o.tag then CollectionService:AddTag(p, o.tag) end
		if o.attr then for k, v in o.attr do p:SetAttribute(k, v) end end
	end
	p.Name = o and o.name or mat or "Plain"
	p.Parent = parent
	Kit.made += 1
	return p
end

-- Upright boxes are turned so the painted stud shadow always falls the same way on every floor and roof top in the world.
local YAW = { CFrame.Angles(0, math.pi, 0), CFrame.Angles(0, math.pi / 2, 0) }
local function tidy(cf, size, turn)
	if cf.UpVector.Y < 0.9999 then return cf, size end
	local r = cf.RightVector
	local alongX
	if math.abs(r.X) > 0.9999 then alongX = true elseif math.abs(r.Z) > 0.9999 then alongX = false else return cf, size end
	local wx, wz = alongX and size.X or size.Z, alongX and size.Z or size.X -- size along world axes
	if turn then return CFrame.new(cf.Position) * YAW[2], Vector3.new(wz, size.Y, wx) end
	return CFrame.new(cf.Position) * YAW[1], Vector3.new(wx, size.Y, wz)
end

---------------------------------------------------------------- builder
local B = {}
B.__index = B
function Kit.new(name, parent, origin)
	local model = Instance.new("Model")
	model.Name = name
	model.Parent = parent
	return setmetatable({ model = model, origin = origin or CFrame.new() }, B)
end
function B:sub(name, cf) -- a child piece with its own local space
	return Kit.new(name, self.model, self.origin * (cf or CFrame.new()))
end
function B:at(x, y, z, yawDeg) return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yawDeg or 0), 0) end
function B:part(cf, size, col, mat, o)
	local w = self.origin * cf
	if not (o and o.keep) then w, size = tidy(w, size, o and o.turn) end
	return raw("Part", self.model, w, size, col, mat, o)
end
function B:box(cx, y0, cz, sx, sy, sz, col, mat, o)
	return self:part(CFrame.new(cx, y0 + sy / 2, cz), Vector3.new(sx, sy, sz), col, mat, o)
end
function B:span(x0, y0, z0, x1, y1, z1, col, mat, o)
	return self:part(CFrame.new((x0 + x1) / 2, (y0 + y1) / 2, (z0 + z1) / 2), Vector3.new(math.abs(x1 - x0), math.abs(y1 - y0), math.abs(z1 - z0)), col, mat, o)
end
-- wedge: yaw 0 = the slope faces the viewer (low edge at +Z, tall edge at -Z)
function B:wedge(cx, y0, cz, sx, sy, sz, yawDeg, col, mat, o)
	local cf = self.origin * CFrame.new(cx, y0 + sy / 2, cz) * CFrame.Angles(0, math.rad((yawDeg or 0) + 180), 0)
	return raw("WedgePart", self.model, cf, Vector3.new(sx, sy, sz), col, mat, o)
end
function B:wedgeCF(cf, size, col, mat, o) return raw("WedgePart", self.model, self.origin * cf, size, col, mat, o) end
-- corner wedge: yaw 0 = tall corner at -X -Z
function B:corner(cx, y0, cz, sx, sy, sz, yawDeg, col, mat, o)
	local cf = self.origin * CFrame.new(cx, y0 + sy / 2, cz) * CFrame.Angles(0, math.rad((yawDeg or 0) + 90), 0)
	return raw("CornerWedgePart", self.model, cf, Vector3.new(sx, sy, sz), col, mat, o)
end
local function cyl(self, cf, d, len, col, mat, o)
	return raw("Part", self.model, self.origin * cf, Vector3.new(len, d, d), col, mat, o, Enum.PartType.Cylinder)
end
-- upright. A round thing may turn freely, so its studs always lie like those of the boxes: their painted shadow falls the same way (turned the other way they look pressed in)
local UPRIGHT = CFrame.Angles(0, math.rad(270), 0) * CFrame.Angles(0, 0, math.pi / 2)
function B:cyl(cx, y0, cz, d, h, col, mat, o)
	local p = cyl(self, CFrame.new(cx, y0 + h / 2, cz) * CFrame.Angles(0, 0, math.pi / 2), d, h, col, mat, o)
	if self.origin.UpVector.Y > 0.9999 and not (o and o.keep) then p.CFrame = CFrame.new(p.Position) * UPRIGHT end
	return p
end
function B:cylZ(cx, cy, cz, d, len, col, mat, o) return cyl(self, CFrame.new(cx, cy, cz) * CFrame.Angles(0, math.pi / 2, 0), d, len, col, mat, o) end -- faces the viewer
function B:cylX(cx, cy, cz, d, len, col, mat, o) return cyl(self, CFrame.new(cx, cy, cz), d, len, col, mat, o) end
function B:cylCF(cf, d, len, col, mat, o) return cyl(self, cf, d, len, col, mat, o) end -- long axis = local X
function B:ball(cx, cy, cz, d, col, mat, o)
	return raw("Part", self.model, self.origin * CFrame.new(cx, cy, cz), Vector3.new(d, d, d), col, mat, o, Enum.PartType.Ball)
end
-- a sloped slab from its top edge to its bottom edge, studs and roof tiles run down the slope. yaw 0 = slopes down towards the viewer
function B:slope(cx, yTop, zTop, w, run, drop, thick, yawDeg, col, mat, o)
	local len = math.sqrt(run * run + drop * drop)
	local cf = CFrame.new(cx, yTop, zTop) * CFrame.Angles(0, math.rad(yawDeg or 0), 0)
	cf = cf * CFrame.Angles(math.atan2(drop, run), 0, 0) * CFrame.new(0, -thick / 2, len / 2) * CFrame.Angles(0, math.pi, 0)
	o = o or {}
	o.keep = true
	return raw("Part", self.model, self.origin * cf, Vector3.new(w, thick, len), col, mat, o), len
end
-- a straight beam between two local points
function B:beam(p0, p1, w, h, col, mat, o)
	local d = (p1 - p0)
	local cf = CFrame.lookAt((p0 + p1) / 2, p1, math.abs(d.Unit.Y) > 0.99 and Vector3.xAxis or Vector3.yAxis)
	return raw("Part", self.model, self.origin * cf, Vector3.new(w, h, d.Magnitude), col, mat, o)
end
Kit.LIGHT = 0.53 -- phones and weak PCs use simple light that adds lamps up strongly. Tested at graphics levels 1, 4, 8, 10 and 21
function B:light(part, range, bright, col)
	local l = Instance.new("PointLight")
	l.Range = range or 16
	l.Brightness = (bright or 1) * Kit.LIGHT
	l.Color = col or C.lampLight
	l.Shadows = false
	l.Parent = part
	return l
end
-- invisible marker for game code: spawn points, counters, customer spots, shelf slots
function B:marker(name, x, y, z, yawDeg, attrs, size)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Size = size or Vector3.new(1, 1, 1)
	-- a marker LOOKS (Roblox front, -Z) towards the builder's +Z when yaw is 0
	p.CFrame = self.origin * CFrame.new(x, y, z) * CFrame.Angles(0, math.rad((yawDeg or 0) + 180), 0)
	if attrs then for k, v in attrs do p:SetAttribute(k, v) end end
	CollectionService:AddTag(p, "Marker")
	p.Parent = self.model
	return p
end
-- a camera place: the game sets Camera.CFrame to the CFrame of this marker. from, to: Vector3 in the space of this piece
function B:camera(name, from, to)
	local p = self:marker(name, from.X, from.Y, from.Z, 0, { Role = "Camera" })
	p.CFrame = CFrame.lookAt((self.origin * CFrame.new(from)).Position, (self.origin * CFrame.new(to)).Position)
	return p
end

---------------------------------------------------------------- text
Kit.SIGN_FONT = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
Kit.UI_FONT = Font.new("rbxasset://fonts/families/Montserrat.json", Enum.FontWeight.Heavy)
-- flat painted text on an invisible plate. cf = centre of the text, faces +Z
function B:text(cf, w, h, str, o)
	o = o or {}
	local p = Instance.new("Part")
	p.Name = o.name or "Text"
	p.Anchored = true
	p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = false, false, false, false
	p.Transparency = 1
	p.Size = Vector3.new(w, h, 0.05)
	p.CFrame = self.origin * cf * CFrame.Angles(0, math.pi, 0)
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	-- Roblox stops scaling text at 100 pixels: big lines need fewer pixels per stud, or their letters stay 2 studs high
	local pps = o.pps or math.clamp(94 * (o.lines or 1) / h, 18, 50)
	g.PixelsPerStud = pps
	g.LightInfluence = o.lit and 1 or 0
	g.Brightness = o.bright or 1
	g.MaxDistance = o.dist or 260
	g.AutoLocalize = not o.raw -- raw: Roblox never translates it
	g.Parent = p
	local t = Instance.new("TextLabel")
	t.Name = "Label"
	t.BackgroundTransparency = 1
	t.Size = UDim2.fromScale(1, 1)
	t.FontFace = o.font or Kit.SIGN_FONT
	t.Text = str
	t.TextColor3 = o.color or C.white
	t.TextScaled = true
	t.RichText = o.rich or false
	t.TextXAlignment = o.align or Enum.TextXAlignment.Center
	t.Parent = g
	if o.stroke ~= false then
		local s = Instance.new("UIStroke")
		s.Color = o.stroke or C.ink
		s.Thickness = (o.strokeW or 0.09) * h * pps / math.max(o.lines or 1, 1)
		s.LineJoinMode = Enum.LineJoinMode.Round
		s.Parent = t
	end
	if o.grad then
		local u = Instance.new("UIGradient")
		u.Rotation = 90
		u.Color = ColorSequence.new(o.grad[1], o.grad[2])
		u.Parent = t
	end
	local pad = Instance.new("UIPadding")
	local k = UDim.new(o.pad or 0.06, 0)
	pad.PaddingTop, pad.PaddingBottom, pad.PaddingLeft, pad.PaddingRight = k, k, k, k
	pad.Parent = t
	p.Parent = self.model
	return p, t, g
end

-- a yellow tag with the price. Game code changes the text: tag.Price.Gui.Label.Text. Only drawn from near by, because there are about 100
function Kit.priceTag(b, x, y0, z, w, h, size)
	local tag = b:box(x, y0, z, w, h, 0.15, C.yellow, "Smooth", { solid = false, shadow = false, name = "PriceTag", tag = "PriceTag" })
	local p, _, g = b:text(CFrame.new(x, y0 + h / 2, z + 0.11), w * 0.94, size, "$?", { name = "Price", color = C.ink, stroke = false, pad = 0, dist = 45, pps = 60 })
	g.Name = "Gui"
	p.Parent = tag
	return tag
end

-- the yellow sign SOON! for a thing that gets its job with an update. cf = its middle, k = how big (1 = 2.2 wide)
-- name = only where the game writes something else into it (the price at THROW STUFF!)
function Kit.soon(b, cf, k, name)
	local s = b:sub("Soon", cf)
	s:box(0, -0.5 * k, 0, 2.2 * k, k, 0.2, C.yellow, "Smooth", { solid = false, shadow = false })
	return s:text(CFrame.new(0, 0, 0.14), 2.1 * k, 0.9 * k, "SOON!", { color = C.ink, stroke = false, pad = 0.02, name = name or "SoonText" })
end

-- 3D block letters, five studs high at px = 1
local FONT = {
	A = ".##./#..#/####/#..#/#..#", B = "###./#..#/###./#..#/###.", C = ".###/#.../#.../#.../.###", D = "###./#..#/#..#/#..#/###.",
	E = "####/#.../###./#.../####", F = "####/#.../###./#.../#...", G = ".###/#.../#.##/#..#/.###", H = "#..#/#..#/####/#..#/#..#",
	I = "###/.#./.#./.#./###", J = "..##/...#/...#/#..#/.##.", K = "#..#/#.#./##../#.#./#..#", L = "#.../#.../#.../#.../####",
	M = "#...#/##.##/#.#.#/#...#/#...#", N = "#...#/##..#/#.#.#/#..##/#...#", O = ".##./#..#/#..#/#..#/.##.", P = "###./#..#/###./#.../#...",
	Q = ".##./#..#/#..#/#.##/.###", R = "###./#..#/###./#.#./#..#", S = ".###/#.../.##./...#/###.", T = "###/.#./.#./.#./.#.",
	U = "#..#/#..#/#..#/#..#/.##.", V = "#..#/#..#/#..#/.##./.##.", W = "#...#/#...#/#.#.#/##.##/#...#", X = "#..#/#..#/.##./#..#/#..#",
	Y = "#..#/#..#/.###/...#/.##.", Z = "####/..##/.##./##../####",
	["0"] = ".##./#..#/#..#/#..#/.##.", ["1"] = ".#./##./.#./.#./###", ["2"] = "###./...#/.##./#.../####", ["3"] = "###./...#/.##./...#/###.",
	["4"] = "#..#/#..#/####/...#/...#", ["5"] = "####/#.../###./...#/###.", ["6"] = ".##./#.../###./#..#/.##.", ["7"] = "####/...#/..#./.#../.#..",
	["8"] = ".##./#..#/.##./#..#/.##.", ["9"] = ".##./#..#/.###/...#/.##.",
	["?"] = "###./...#/.##./..../.#..", ["!"] = "#/#/#/./#", ["."] = "./././#", ["-"] = ".../.../###/.../...", ["'"] = "#/#/././.", ["&"] = ".#../#.#./.#../#.##/.##.",
	["$"] = ".###/#.#./.##./.#.#/###.", ["+"] = ".../.#./###/.#./...", [":"] = "./#/./#/.", ["/"] = "...#/..#./..#./.#../#...",
}
-- split a grid of characters into the fewest boxes. returns {x0,y0,x1,y1,char}, y counted from the top
local function boxes(rows)
	local H, W = #rows, 0
	for _, r in rows do W = math.max(W, #r) end
	local used, out = {}, {}
	local function at(x, y) return (x >= 1 and x <= W and y >= 1 and y <= H) and string.sub(rows[y], x, x) or "." end
	local function free(x, y, ch) return at(x, y) == ch and not used[y * 1000 + x] end
	while true do
		local best, bx0, by0, bx1, by1, bch = 0, 0, 0, 0, 0, ""
		for y = 1, H do for x = 1, W do
			local ch = at(x, y)
			if ch ~= "." and ch ~= " " and ch ~= "" and not used[y * 1000 + x] then
				local maxX = W
				for y2 = y, H do
					local x2 = x
					while x2 <= maxX and free(x2, y2, ch) do x2 += 1 end
					maxX = x2 - 1
					if maxX < x then break end
					local area = (maxX - x + 1) * (y2 - y + 1)
					if area > best then best, bx0, by0, bx1, by1, bch = area, x, y, maxX, y2, ch end
				end
			end
		end end
		if best == 0 then break end
		for y = by0, by1 do for x = bx0, bx1 do used[y * 1000 + x] = true end end
		table.insert(out, { bx0, by0, bx1, by1, bch })
	end
	return out, W, H
end
-- the same for flat letters: the longest strokes, across and down, and they may cross each other.
-- Roblox stops drawing very small parts when they are far away. Long strokes stay visible, so the word stays readable.
local function strokes(rows)
	local H, W = #rows, #rows[1]
	local function on(x, y) return x >= 1 and x <= W and y >= 1 and y <= H and string.sub(rows[y], x, x) == "#" end
	local out = {}
	for y = 1, H do for x = 1, W do
		if on(x, y) then
			local r, d = on(x - 1, y) or on(x + 1, y), on(x, y - 1) or on(x, y + 1)
			if r and not on(x - 1, y) then
				local e = x
				while on(e + 1, y) do e += 1 end
				table.insert(out, { x, y, e, y })
			end
			if d and not on(x, y - 1) then
				local e = y
				while on(x, e + 1) do e += 1 end
				table.insert(out, { x, y, x, e })
			end
			if not r and not d then table.insert(out, { x, y, x, y }) end
		end
	end end
	return out, W, H
end
Kit.boxes = boxes
function Kit.textWidth(str, px, gap) -- width in studs of block letters
	local w = 0
	str = string.upper(str)
	for i = 1, #str do
		local ch = string.sub(str, i, i)
		if ch == " " then w += 2 + (gap or 1) else w += #string.split(FONT[ch] or FONT["?"], "/")[1] + (gap or 1) end
	end
	return (w - (gap or 1)) * px
end
--[[ b:letters("AUCTION", centreCF, 1, 1, color, mat, { back = color, edge = 0.4, gap = 1, colors = {..}, wave = 0 })
	px = studs per block. centreCF = centre of the whole word, front faces +Z ]]
function B:letters(str, cf, px, depth, col, mat, o)
	o = o or {}
	local gap, e = o.gap or 1, (o.edge or 0.4) * px
	str = string.upper(str)
	local total = Kit.textWidth(str, px, gap)
	local x, n = -total / 2, 0
	local s = self:sub(o.name or ("Word " .. str), cf)
	local fit = mat == "Smooth" or mat == "Fit" -- one stud on every block of the letters
	if fit then s.model:SetAttribute("Word", true) end -- its strokes cross each other, but their studs lie exactly on each other: that does not flicker
	for i = 1, #str do
		local ch = string.sub(str, i, i)
		if ch == " " then x += (2 + gap) * px else
			n += 1
			local rows = string.split(FONT[ch] or FONT["?"], "/")
			local list, W, H = ((fit or mat == "Flat") and strokes or boxes)(rows)
			local colr = o.colors and o.colors[(n - 1) % #o.colors + 1] or col
			local lift = (o.wave or 0) * (n % 2 == 0 and 1 or -1) * px
			for _, r in list do
				local x0, x1 = x + (r[1] - 1) * px, x + r[3] * px
				local y1, y0 = (H / 2 - (r[2] - 1)) * px + lift, (H / 2 - r[4]) * px + lift
				s:span(x0, y0, 0, x1, y1, depth, colr, mat or "Plain", { solid = false, shadow = o.shadow, bump = fit and px or nil })
				if o.back then s:span(x0 - e, y0 - e, -depth * 0.6, x1 + e, y1 + e, depth * 0.35, o.back, "Flat", { solid = false, shadow = false }) end
			end
			x += (W + gap) * px
		end
	end
	return s, total
end
--[[ flat pixel picture made of blocks. rows = {"..RR..", ...}, colours = {R = Color3, ...}. cf = centre, faces +Z ]]
function B:pixels(rows, colours, cf, px, depth, mat, o)
	o = o or {}
	local list, W, H = boxes(rows)
	local s = self:sub(o.name or "Pixels", cf)
	for _, r in list do
		local x0, x1 = (r[1] - 1 - W / 2) * px, (r[3] - W / 2) * px
		local y1, y0 = (H / 2 - (r[2] - 1)) * px, (H / 2 - r[4]) * px
		local d = depth * ((o.depths and o.depths[r[5]]) or 1)
		s:span(x0, y0, 0, x1, y1, d, colours[r[5]] or C.white, mat or "Plain", { solid = false, shadow = o.shadow, bump = (mat == "Smooth" or mat == "Fit") and px or nil })
		if o.back then local e = (o.edge or 0.35) * px; s:span(x0 - e, y0 - e, -depth * 0.5, x1 + e, y1 + e, depth * 0.3, o.back, "Flat", { solid = false, shadow = false }) end
	end
	return s
end

---------------------------------------------------------------- building pieces
-- square column with stepped foot and head
function B:column(cx, y0, cz, w, h, col, trim, o)
	o = o or {}
	self:box(cx, y0, cz, w + 1, 1, w + 1, trim, o.trimMat or "Plain")
	self:box(cx, y0 + 1, cz, w, h - 2, w, col, o.mat or "Plain")
	self:box(cx, y0 + h - 1, cz, w + 1, 1, w + 1, trim, o.trimMat or "Plain")
end
-- striped cloth roof. (cx, y, cz) = middle of the BACK top edge, hangs out towards +Z
function B:awning(cx, y, cz, w, out, drop, colA, colB, o)
	o = o or {}
	local sw = o.stripe or 2
	local n = math.max(1, math.floor(w / sw + 0.5))
	if n % 2 == 0 and not o.even then n += 1 end
	sw = w / n
	local s = self:sub(o.name or "Awning", CFrame.new(cx, y, cz))
	for i = 1, n do
		local x = -w / 2 + (i - 0.5) * sw
		local col = i % 2 == 1 and colA or colB
		s:slope(x, 0, 0, sw, out, drop, 0.5, 0, col, "Plain", { solid = false, tag = o.tag })
		-- hanging edge with round tips
		local edge = { solid = false, shadow = false }
		if o.edge == "square" then -- long and short tabs
			local long = i % 2 == 1 and 2.5 or 1.5
			s:box(x, -drop - 0.25 - long, out - 0.1, sw, long, 0.4, col, "Smooth", edge)
		elseif o.edge == "point" then -- pennants
			s:box(x, -drop - 1.25, out - 0.1, sw, 1, 0.4, col, "Smooth", edge)
			for _, q in { -1, 1 } do s:wedgeCF(CFrame.new(x + q * sw / 4, -drop - 2, out - 0.1) * CFrame.Angles(0, 0, math.pi) * CFrame.Angles(0, q * math.pi / 2, 0), Vector3.new(0.4, 1.5, sw / 2), col, "Smooth", edge) end
		else
			-- tips = round tips per stripe, flap = length of the straight part above them.
			-- More and smaller tips hang less far down: that keeps faces behind a counter visible
			local tips, flap = o.tips or 1, o.flap or 1
			s:box(x, -drop - 0.25 - flap, out - 0.1, sw, flap, 0.4, col, "Smooth", edge)
			for t = 1, tips do s:cylZ(x + ((t - 0.5) / tips - 0.5) * sw, -drop - 0.25 - flap, out - 0.1, sw / tips, 0.4, col, "Smooth", edge) end
		end
	end
	s:box(0, -0.75, -0.25, w + 1, 1, 0.5, o.rail or shade(colA, 0.7), "Plain", { solid = false })
	return s
end
-- gable roof, ridge along X. y0 = wall top. w along X, d along Z
function B:gable(cx, y0, cz, w, d, h, col, trim, o)
	o = o or {}
	local over, side = o.over or 1.5, o.side or 1
	local s = self:sub(o.name or "Roof", CFrame.new(cx, y0, cz))
	local run = d / 2 + over
	local drop = h * run / (d / 2)
	for _, yaw in { 0, 180 } do
		s:slope(0, h + 1, 0, w + side * 2, run, drop, 1, yaw, col, o.mat or "Roof")
		-- light rim on both gable ends
		for _, x in { -1, 1 } do s:slope(x * (w / 2 + side + 0.25), h + 1.25, 0, 0.5 + 0.5, run + 0.35, drop + 0.35 * drop / run, 1.5, yaw, trim, "Plain", { solid = false }) end
	end
	s:box(0, h + 0.75, 0, w + side * 2 + 1.5, 1, 2, trim, "Plain", { solid = false })
	if o.wall then for _, x in { -1, 1 } do for _, yaw in { 0, 180 } do
		s:wedge(x * (w / 2 - 0.5), 0, yaw == 0 and d / 4 or -d / 4, 1, h, d / 2, yaw, o.wall, o.wallMat or "Plain")
	end end end
	return s
end
-- window that sticks out of a wall facing +Z. (cx, y0, cz) = middle of the bottom, cz = wall face
function B:window(cx, y0, cz, w, h, frame, o)
	o = o or {}
	local s = self:sub("Window", CFrame.new(cx, y0, cz))
	local f = { solid = false, shadow = false }
	s:box(0, 0, 0.1, w, h, 0.3, o.glass or C.glass, o.glow and "Neon" or "Smooth", f)
	-- cartoon shine
	s:part(CFrame.new(-w * 0.12, h * 0.55, 0.28) * CFrame.Angles(0, 0, math.rad(-28)), Vector3.new(w * 0.14, h * 0.62, 0.06), C.white, "Smooth", f)
	for _, x in { -1, 1 } do s:box(x * (w / 2 + 0.25), -0.5, 0.25, 0.75, h + 1, 0.75, frame, "Smooth", f) end
	s:box(0, h, 0.25, w + 1, 0.75, 0.75, frame, "Smooth", f)
	s:box(0, -0.75, 0.5, w + 2, 0.75, 1.25, frame, "Smooth", f)
	if o.cross ~= false then s:box(0, 0, 0.3, 0.4, h, 0.4, frame, "Smooth", f); s:box(0, h / 2 - 0.2, 0.3, w, 0.4, 0.4, frame, "Smooth", f) end
	if o.shutter then for _, x in { -1, 1 } do s:box(x * (w / 2 + 1.5), -0.25, 0.2, 1.5, h + 0.5, 0.5, o.shutter, "Plain", f) end end
	if o.flowers then
		s:box(0, -1.9, 1, w + 1, 1.25, 1.25, C.wood, "Plain", f)
		local cols = o.flowers
		for i = 1, math.floor(w) do s:box(-w / 2 + i - 0.5, -0.75, 1 + (i % 2) * 0.3, 0.9, 0.9, 0.9, i % 2 == 0 and C.grassDark or cols[(i // 2) % #cols + 1], "Smooth", f) end
	end
	return s
end
-- arch of blocks in the XY plane. a0/a1 in degrees, 0 = right, 90 = top
function B:arc(cx, cy, cz, r, a0, a1, n, bw, bd, colours, mat, o)
	local step = (a1 - a0) / n
	local len = 2 * (r + bw / 2) * math.tan(math.rad(math.abs(step)) / 2)
	for i = 1, n do
		local a = math.rad(a0 + (i - 0.5) * step)
		self:part(CFrame.new(cx + math.cos(a) * r, cy + math.sin(a) * r, cz) * CFrame.Angles(0, 0, a), Vector3.new(bw, len, bd + i % 2 * 0.06), colours[(i - 1) % #colours + 1], mat or "Plain", o)
	end
end
-- hanging curtain with round folds between x0 and x1
function B:curtain(x0, x1, y0, y1, z, colA, colB, fold)
	fold = fold or 2
	local n = math.max(1, math.floor((x1 - x0) / fold + 0.5))
	local w = (x1 - x0) / n
	for i = 1, n do self:cyl(x0 + (i - 0.5) * w, y0, z + (i % 2 == 0 and -0.35 or 0), w * 1.25, y1 - y0, i % 2 == 0 and colB or colA, "Smooth", { solid = false, shadow = false }) end
end
function B:stairs(cx, y0, cz, w, stepH, stepD, n, col, mat, o) -- climbs towards -Z
	for i = 1, n do self:box(cx, y0, cz - (i - 0.5) * stepD, w, stepH * i, stepD, i % 2 == 0 and shade(col, 0.94) or col, mat or "Plain", o) end
end
-- round pad with a pale ring, like a floor marker
function B:pad(cx, y0, cz, d, col, ring, o)
	self:cyl(cx, y0, cz, d + 2, 0.25, ring or C.white, "Smooth", { solid = false, shadow = false })
	return self:cyl(cx, y0, cz, d, 0.5, col, "Plain", { solid = false, shadow = false, tag = o and o.tag, name = "Pad" })
end

---------------------------------------------------------------- street furniture
function B:fence(x0, z0, x1, z1, o)
	o = o or {}
	local post, rail = o.post or C.wood, o.rail or C.gold
	local s = self:sub("Fence")
	local a, z = Vector3.new(x0, 0, z0), Vector3.new(x1, 0, z1)
	local len = (z - a).Magnitude
	local n = math.max(1, math.floor(len / (o.gap or 8) + 0.5))
	local dir = (z - a).Unit
	local y = o.y or 0
	local alongX = math.abs(dir.X) > 0.5
	local high = o.low and 2 or 4
	for i = 0, n do
		if not ((i == 0 and o.skipFirst) or (i == n and o.skipLast)) then
			local p = a + dir * (len * i / n)
			s:box(p.X, y, p.Z, 2, high, 2, post, "Plain")
			s:box(p.X, y + high, p.Z, 2.5, 0.5, 2.5, o.cap or shade(post, 1.25), "Smooth", { solid = false, shadow = false })
			s:box(p.X, y, p.Z, 2.5, 0.75, 2.5, shade(post, 0.8), "Smooth", { solid = false, shadow = false })
		end
	end
	for i = 1, n do
		local m = a + dir * (len * (i - 0.5) / n)
		local l = len / n - 2
		for _, ry in o.low and { 0.75 } or { 0.9, 2.4 } do s:box(m.X, y + ry, m.Z, alongX and l or 1, 1, alongX and 1 or l, rail, "Plain", { solid = false }) end
	end
	-- one invisible wall instead of many colliders
	local mid = (a + z) / 2
	local w = s:box(mid.X, y, mid.Z, alongX and len or 1, 5, alongX and 1 or len, C.white, "Smooth", { solid = true, t = 1, shadow = false, name = "Block" })
	w.CanQuery = false
	return s
end
function B:lamp(cx, y0, cz, o)
	o = o or {}
	local h, col, trim = o.h or 9, o.color or C.navy, o.trim or C.gold
	local s = self:sub("Lamp", CFrame.new(cx, y0, cz))
	s:box(0, 0, 0, 3, 1, 3, col, "Plain")
	s:box(0, 1, 0, 2, 1, 2, trim, "Plain", { solid = false })
	s:box(0, 2, 0, 1, h - 2, 1, col, "Plain", { solid = true })
	s:box(0, h, 0, 2, 0.5, 2, trim, "Smooth", { solid = false })
	local glow = s:box(0, h + 0.5, 0, 2, 2, 2, C.lamp, "Neon", { solid = false, name = "Glow", tag = "LampGlow" })
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do s:box(x, h + 0.5, z, 0.4, 2, 0.4, col, "Smooth", { solid = false, shadow = false }) end end
	s:box(0, h + 2.5, 0, 3, 0.5, 3, col, "Plain", { solid = false })
	s:box(0, h + 3, 0, 2, 0.5, 2, trim, "Smooth", { solid = false, shadow = false })
	s:box(0, h + 3.5, 0, 1, 0.5, 1, col, "Smooth", { solid = false, shadow = false })
	if o.light ~= false then CollectionService:AddTag(self:light(glow, o.range or 22, 0.9), "LampLight") end
	return s
end
function B:pine(cx, y0, cz, k, colA, colB, o) -- stepped tree, k = number of tiers (3-5)
	o = o or {}
	colA = colA or C.grassDark; colB = colB or shade(colA, 1.16)
	local s = self:sub("Pine", CFrame.new(cx, y0, cz))
	s:box(0, 0, 0, 2, 3, 2, C.woodDark, "Plain", { solid = true })
	local y, w = 2, k * 2 + 1
	for i = 1, k do
		s:box(0, y, 0, w, 1, w, colA, "Leaf", { solid = false })
		if i < k then s:box(0, y + 1, 0, w - 2, 2, w - 2, colB, "Leaf", { solid = false }) end
		if o.snow then s:box(0, y + 1, 0, w - 0.6, 0.4, w - 0.6, C.white, "Smooth", { solid = false, shadow = false }) end
		y += i < k and 3 or 1
		w -= 2
	end
	s:box(0, y, 0, 1, 2, 1, o.top or colB, "Plain", { solid = false })
	return s
end
function B:tree(cx, y0, cz, k, colA, colB, seed) -- round tree made of leaf blocks, k = size 1..1.6
	colA = colA or C.grass; colB = colB or shade(colA, 1.2)
	k = k or 1
	local r = Random.new(seed or math.floor(cx * 31 + cz * 17))
	local s = self:sub("Tree", CFrame.new(cx, y0, cz))
	local function q(v) return math.max(1, math.floor(v * k + 0.5)) end
	local th = q(6)
	s:box(0, 0, 0, 2, th, 2, C.wood, "Plain", { solid = true })
	s:box(0, 0, 0, 3, 1, 3, C.woodDark, "Plain", { solid = false })
	s:box(0, th - 1, 0, q(8), q(5), q(8), colA, "Leaf", { solid = false })
	s:box(0, th, 0, q(10), q(3), q(6), shade(colA, 0.93), "Leaf", { solid = false })
	s:box(0, th, 0, q(6), q(3), q(10), shade(colA, 0.93), "Leaf", { solid = false })
	s:box(r:NextInteger(-1, 1), th - 1 + q(5), r:NextInteger(-1, 1), q(5), q(2), q(5), colB, "Leaf", { solid = false })
	s:box(q(3), th + 1 + q(2), -q(2), q(3), q(3), q(3), colB, "Leaf", { solid = false })
	s:box(-q(3) - 0.5, th - 1, q(3) + 0.5, q(4), q(3), q(4), colB, "Leaf", { solid = false })
	return s
end
function B:bush(cx, y0, cz, w, col, flower)
	col = col or C.grassDark
	w = w or 3
	self:box(cx, y0, cz, w, 2, w, col, "Leaf", { solid = false })
	self:box(cx, y0 + 2, cz, math.max(1, w - 1), 1, math.max(1, w - 1), shade(col, 1.18), "Leaf", { solid = false })
	if flower then -- one blossom on every side and one on top
		for i = 0, 3 do self:bloom(CFrame.new(cx, y0 + 0.9 + i % 2 * 0.5, cz) * CFrame.Angles(0, i * math.pi / 2, 0) * CFrame.new((i % 3 - 1) * w * 0.22, 0, w / 2) * CFrame.Angles(math.pi / 2, 0, 0), flower) end
		self:bloom(CFrame.new(cx + w * 0.12, y0 + 3, cz - w * 0.1) * CFrame.Angles(0, 0.5, 0), flower)
	end
end
function B:bloom(cf, col, k) -- a blossom without a stem, for hedges, bushes and flower boxes. It looks along the +Y of cf, k = size
	k = k or 1
	local o = { solid = false, shadow = false }
	self:part(cf * CFrame.new(0, 0.13 * k, 0), Vector3.new(1.3 * k, 0.26 * k, 0.5 * k), col, "Smooth", o)
	self:part(cf * CFrame.new(0, 0.12 * k, 0), Vector3.new(0.5 * k, 0.24 * k, 1.3 * k), col, "Smooth", o)
	self:part(cf * CFrame.new(0, 0.2 * k, 0), Vector3.new(0.55 * k, 0.4 * k, 0.55 * k), col == C.yellow and C.orange or C.yellow, "Smooth", o)
end
function B:flower(x, y0, z, h, col) -- a stem, a head shaped like a plus and a middle
	local o = { solid = false, shadow = false }
	self:box(x, y0, z, 0.3, h, 0.3, C.grass, "Smooth", o)
	self:box(x, y0 + h, z, 1.3, 0.4, 0.5, col, "Smooth", o)
	self:box(x, y0 + h - 0.02, z, 0.5, 0.44, 1.3, col, "Smooth", o)
	self:box(x, y0 + h + 0.1, z, 0.55, 0.45, 0.55, col == C.yellow and C.orange or C.yellow, "Smooth", o)
end
function B:planter(cx, y0, cz, w, d, col, flowers)
	local s = self:sub("Planter", CFrame.new(cx, y0, cz))
	s:box(0, 0, 0, w, 2, d, col or C.woodLight, "Plain")
	s:box(0, 2, 0, w + 0.5, 0.5, d + 0.5, shade(col or C.woodLight, 0.78), "Smooth", { solid = false })
	s:box(0, 2.3, 0, w - 1, 0.5, d - 1, C.grassDark, "Leaf", { solid = false, shadow = false })
	local nx, nz = math.max(1, math.floor((w - 0.6) / 1.35)), math.max(1, math.floor((d - 0.6) / 1.35))
	flowers = flowers or { C.pink, C.yellow, C.white }
	for i = 1, nx do for j = 1, nz do
		local x, z = ((i - 0.5) / nx - 0.5) * (w - 1), ((j - 0.5) / nz - 0.5) * (d - 1)
		self.flower(s, x, 2.7, z, 0.5 + ((i * 7 + j * 3) % 3) * 0.5, flowers[(i + j) % #flowers + 1])
	end end
	return s
end
function B:bench(cx, y0, cz, yaw, col)
	local s = self:sub("Bench", self:at(cx, y0, cz, yaw))
	col = col or C.woodLight
	for _, x in { -2.5, 2.5 } do s:box(x, 0, 0, 1, 1.5, 2, C.navy, "Smooth", { solid = false }); s:box(x, 1.5, -1, 0.75, 2, 0.4, C.navy, "Smooth", { solid = false }) end
	s:box(0, 1.5, 0.1, 7, 0.5, 2, col, "Plain", { solid = true })
	s:box(0, 2.6, -1, 7, 1, 0.5, col, "Plain", { solid = false })
	return s
end
function B:seat(cx, y0, cz, yaw, w) -- invisible, on top of a bench: whoever jumps on it sits down and looks towards the +Z of yaw. Only at quiet places
	local p = Instance.new("Seat")
	p.Name, p.Anchored, p.Transparency = "Seat", true, 1
	p.CanCollide, p.CanQuery, p.CastShadow, p.CanTouch = false, false, false, true
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Size = Vector3.new(w or 2, 0.2, 1.2)
	p.CFrame = self.origin * self:at(cx, y0 + 0.1, cz, yaw) * CFrame.Angles(0, math.pi, 0)
	p.Parent = self.model
	return p
end
function B:crate(cx, y0, cz, k, yaw, col)
	local s = self:sub("Crate", self:at(cx, y0, cz, yaw))
	k, col = k or 3, col or C.woodLight
	local d = shade(col, 0.72)
	s:box(0, 0.5, 0, k - 1, k - 1, k - 0.4, col, "Plain", { solid = true })
	s:box(0, 0.5, 0, k - 0.4, k - 1, k - 1, col, "Plain", { solid = false, shadow = false })
	s:box(0, 0.2, 0, k - 1, k - 0.4, k - 1, col, "Plain", { solid = false, shadow = false })
	for _, y in { 0, k - 0.5 } do for _, q in { -1, 1 } do
		s:box(0, y, q * (k / 2 - 0.25), k, 0.5, 0.5, d, "Smooth", { solid = false, shadow = false })
		s:box(q * (k / 2 - 0.25), y, 0, 0.5, 0.5, k, d, "Smooth", { solid = false, shadow = false })
	end end
	for _, x in { -1, 1 } do for _, z in { -1, 1 } do s:box(x * (k / 2 - 0.25), 0, z * (k / 2 - 0.25), 0.5, k, 0.5, d, "Smooth", { solid = false, shadow = false }) end end
	return s
end
function B:barrel(cx, y0, cz, d, h, col, band)
	d, h, col, band = d or 3, h or 4, col or C.wood, band or C.navy
	local s = self:sub("Barrel", CFrame.new(cx, y0, cz))
	s:cyl(0, 0, 0, d, h, col, "Plain", { solid = true })
	s:cyl(0, h * 0.2, 0, d + 0.4, h * 0.6, shade(col, 1.08), "Plain", { solid = false })
	for _, y in { h * 0.17, h * 0.72 } do s:cyl(0, y, 0, d + 0.6, 0.45, band, "Smooth", { solid = false, shadow = false }) end
	s:cyl(0, h, 0, d - 0.6, 0.15, shade(col, 0.65), "Smooth", { solid = false, shadow = false })
	return s
end
local function sagPoints(p0, p1, n, sag)
	local t = {}
	for i = 0, n do local k = i / n; t[i] = p0:Lerp(p1, k) - Vector3.new(0, 4 * sag * k * (1 - k), 0) end
	return t
end
function B:bunting(p0, p1, sag, colours, o) -- rope with little triangle flags
	o = o or {}
	local len = (p1 - p0).Magnitude
	local n = o.n or math.max(3, math.floor(len / 2.4))
	local s = self:sub("Bunting")
	local pts = sagPoints(p0, p1, n, sag or len * 0.08)
	local fw, fh = o.w or 1.5, o.h or 1.8
	for i = 0, n - 1 do
		local a, z = pts[i], pts[i + 1]
		s:beam(a, z, 0.15, 0.15, o.rope or C.white, "Smooth", { solid = false, shadow = false })
		local m = (a + z) / 2
		local flat = Vector3.new(z.X - a.X, 0, z.Z - a.Z).Unit
		local face = CFrame.lookAt(m, m + flat:Cross(Vector3.yAxis)) -- looks sideways, so its X runs along the rope
		local col = colours[i % #colours + 1]
		for _, q in { -1, 1 } do
			s:wedgeCF(face * CFrame.new(q * fw / 4, -fh / 2, 0) * CFrame.Angles(0, 0, math.pi) * CFrame.Angles(0, q * math.pi / 2, 0), Vector3.new(0.15, fh, fw / 2), col, "Smooth", { solid = false, shadow = false })
		end
	end
	return s
end
function B:bulbs(p0, p1, sag, o) -- rope with glowing bulbs
	o = o or {}
	local len = (p1 - p0).Magnitude
	local n = o.n or math.max(3, math.floor(len / 3))
	local s = self:sub("String lights")
	local pts = sagPoints(p0, p1, n, sag or len * 0.08)
	for i = 0, n - 1 do
		s:beam(pts[i], pts[i + 1], 0.18, 0.18, C.navy, "Smooth", { solid = false, shadow = false })
		if i > 0 then local q = pts[i]; s:box(q.X, q.Y - 0.65, q.Z, 0.55, 0.6, 0.55, o.colors and o.colors[i % #o.colors + 1] or C.lamp, "Neon", { solid = false, shadow = false, tag = "LampGlow" }) end
	end
	return s
end

return Kit
