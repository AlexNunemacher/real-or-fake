--[[
	REAL OR FAKE - the collectibles
	Goods.<name>(parentBuilder, cf, unit, opts) -> the item's own Kit builder (its .model is the finished Model)
		cf    = local CFrame of the BOTTOM CENTRE of the item, the front faces +Z
		unit  = studs per design unit.  1 = GIANT for a shop roof (studded)   0.25 = SHELF size (same shapes, smooth)
		opts  = { low = true (cheap version, 10 parts or fewer), statue = true (everything in tones of the main colour, gold if none),
			colors = { main = Color3, dark = Color3, accent = Color3 } }
	Goods.names = every item in order   Goods.roof = the eight roof items   Goods.small = the shelf goods
	Goods.shop[name] = shop colour of a roof item
	Goods.build(parent, originCF, opts) = showroom with everything

	Model:PivotTo(marker.CFrame) puts an item on a Kit marker: the pivot is the bottom centre and looks the same way as the marker.
	Parts that can be wrong on a fake have names: Rivet1-6, EyeLeft, EyeRight, Label, Logo, Star1-3, Button, Patch ...
	LEFT and RIGHT are what the viewer sees from the front.
]]
local Kit = require(script.Parent.Kit)
local C, c, shade = Kit.C, Kit.c, Kit.shade
local Goods = { names = {}, roof = {}, small = {}, shop = {} }

local V, CF = Vector3.new, CFrame.new
local function rx(deg) return CFrame.Angles(math.rad(deg), 0, 0) end
local function ry(deg) return CFrame.Angles(0, math.rad(deg), 0) end
local function rz(deg) return CFrame.Angles(0, 0, math.rad(deg)) end

---------------------------------------------------------------- a builder that works in design units
local S = {}
S.__index = S
local function grow(cf, u) return cf.Rotation + cf.Position * u end
function S:mat(m) -- studs only on the giant, they would be cut off on small parts
	if self.u >= 1 then return m or "Plain" end
	return (m == "Neon" or m == "Glass") and m or "Smooth"
end
function S:opt(o) -- only the core of a giant blocks players
	local r = { solid = false }
	if o then for k, v in o do r[k] = v end end
	if self.u < 1 then r.solid = false end
	return r
end
function S:tones(main, accent, dark)
	local k = self.colors or {}
	return k.main or main, k.dark or (k.main and shade(k.main, 0.72)) or dark or shade(main, 0.72), k.accent or accent
end
function S:turn(cf) -- same model, turned or moved working space
	local b = setmetatable({ model = self.b.model, origin = self.b.origin * grow(cf, self.u) }, getmetatable(self.b))
	return setmetatable({ b = b, u = self.u, colors = self.colors }, S)
end
function S:box(cx, y0, cz, sx, sy, sz, col, mat, o) local u = self.u; return self.b:box(cx * u, y0 * u, cz * u, sx * u, sy * u, sz * u, col, self:mat(mat), self:opt(o)) end
function S:part(cf, sx, sy, sz, col, mat, o) return self.b:part(grow(cf, self.u), V(sx, sy, sz) * self.u, col, self:mat(mat), self:opt(o)) end
function S:wedge(cx, y0, cz, sx, sy, sz, yaw, col, mat, o) local u = self.u; return self.b:wedge(cx * u, y0 * u, cz * u, sx * u, sy * u, sz * u, yaw, col, self:mat(mat), self:opt(o)) end
function S:wedgeCF(cf, sx, sy, sz, col, mat, o) return self.b:wedgeCF(grow(cf, self.u), V(sx, sy, sz) * self.u, col, self:mat(mat), self:opt(o)) end
function S:corner(cf, sx, sy, sz, col, mat, o) -- pyramid quarter, any rotation: the tall corner is at -X -Z
	local p = self.b:corner(0, 0, 0, sx * self.u, sy * self.u, sz * self.u, 0, col, self:mat(mat), self:opt(o))
	p.CFrame = self.b.origin * grow(cf, self.u) * ry(90)
	return p
end
function S:cyl(cx, y0, cz, d, h, col, mat, o) local u = self.u; return self.b:cyl(cx * u, y0 * u, cz * u, d * u, h * u, col, self:mat(mat), self:opt(o)) end
function S:cylZ(cx, cy, cz, d, len, col, mat, o) local u = self.u; return self.b:cylZ(cx * u, cy * u, cz * u, d * u, len * u, col, self:mat(mat), self:opt(o)) end
function S:cylX(cx, cy, cz, d, len, col, mat, o) local u = self.u; return self.b:cylX(cx * u, cy * u, cz * u, d * u, len * u, col, self:mat(mat), self:opt(o)) end
function S:cylCF(cf, d, len, col, mat, o) local u = self.u; return self.b:cylCF(grow(cf, u), d * u, len * u, col, self:mat(mat), self:opt(o)) end
function S:ball(cx, cy, cz, d, col, mat, o) local u = self.u; return self.b:ball(cx * u, cy * u, cz * u, d * u, col, self:mat(mat), self:opt(o)) end
function S:text(cf, w, h, str, o)
	local u = self.u
	o = o or {}
	o.pps, o.dist = math.min(50 / u, 200), 260 * u
	return self.b:text(grow(cf, u), w * u, h * u, str, o)
end
function S:pixels(rows, colours, cf, px, depth, mat, o) local u = self.u; return self.b:pixels(rows, colours, grow(cf, u), px * u, depth * u, self:mat(mat), o) end
-- lightning bolt made of two triangles. (x, y) = centre, it sticks out from z to z + t
function S:bolt(x, y, z, w, h, t, col, o)
	for _, q in { 0, 180 } do
		self:wedgeCF(CF(x, y, z + t / 2) * rz(q) * CF(-w * 0.12, h * 0.21, 0) * ry(90), t, h * 0.58, w * 0.76, col, "Smooth", o)
	end
end
-- eight-pointed star made of two squares
function S:star(x, y, z, d, t, col, o)
	for _, q in { 0, 45 } do self:part(CF(x, y, z + t / 2) * rz(q), d, d, t, col, "Smooth", o) end
end

-- the whole item in light, middle and dark tones of one metal
local function statue(model, col)
	for _, p in model:GetDescendants() do
		if p:IsA("TextLabel") then
			p.TextColor3 = shade(col, 1.4)
		elseif p:IsA("BasePart") and p.Transparency < 1 then
			local q = p.Color
			local l = q.R * 0.3 + q.G * 0.59 + q.B * 0.11
			p.Color = l > 0.86 and shade(col, 1.25) or l > 0.6 and col or l > 0.35 and shade(col, 0.82) or shade(col, 0.6)
		end
	end
end

local function item(name, shop, fn)
	table.insert(Goods.names, name)
	table.insert(shop and Goods.roof or Goods.small, name)
	Goods.shop[name] = shop
	Goods[name] = function(parent, cf, unit, o)
		o = o or {}
		local b = parent:sub(name, cf)
		fn(setmetatable({ b = b, u = unit or 1, colors = o.colors }, S), o.low)
		if o.statue then statue(b.model, o.colors and o.colors.main or C.gold) end
		b.model:SetAttribute("Item", name)
		b.model.WorldPivot = b.origin * CFrame.Angles(0, math.pi, 0)
		return b
	end
end

---------------------------------------------------------------- 1. ROBOT "Boltbot", the mascot
item("robot", "red", function(s, low)
	local M, D, A = s:tones(c(26, 186, 208), C.gold)
	local W, N, red, ice = C.cream, C.navy, C.red, c(204, 238, 255)
	if low then
		s:box(0, 0, 0.5, 7, 2, 5, D)
		s:box(0, 2, 0, 6, 4, 4, M)
		s:box(0, 2.5, 2.25, 4, 3, 0.5, W, "Smooth")
		s:box(0, 6, 0, 8, 5, 6, M)
		s:box(0, 7, 3.25, 6, 3, 0.5, N, "Smooth")
		s:cylZ(-1.6, 8.5, 3.6, 2.2, 0.5, red, "Smooth", { name = "EyeLeft" })
		s:cylZ(1.6, 8.5, 3.6, 2.2, 0.5, ice, "Smooth", { name = "EyeRight" })
		s:box(0, 11, 1.5, 1, 1.5, 1, A, "Smooth")
		s:part(CF(-4.9, 6.9, 0.5) * rz(38), 2, 7, 2, M)
		s:cylZ(4.7, 3.8, -0.5, 3.6, 0.9, A, "Smooth", { name = "Key" })
		return
	end
	-- big feet
	for _, x in { -2, 2 } do
		s:box(x, 0, 0, 3, 2, 4, D)
		s:box(x, 0, 3, 3, 1, 2, A)
	end
	-- body with riveted name plate
	s:box(0, 2, 0, 6, 4, 4, M, "Plain", { solid = true, name = "Body" })
	s:box(0, 2, 2.25, 4, 4, 0.5, W, "Smooth", { name = "ChestPlate" })
	for i = 1, 6 do s:cylZ(((i - 1) % 3 - 1) * 1.4, i <= 3 and 5.35 or 2.6, 2.65, 0.8, 0.5, C.goldDark, "Smooth", { name = "Rivet" .. i }) end
	s:box(0, 3.3, 2.6, 3.7, 1.35, 0.4, N, "Smooth", { name = "Label" })
	s:text(CF(0, 3.975, 2.86), 3.6, 1.25, "BOLTBOT", { name = "LabelText", color = C.gold, stroke = false, pad = 0.04 })
	s:box(0, 5.8, 0, 4, 0.8, 3, N, "Smooth", { name = "Neck" })
	s:box(0, 2.6, -2.1, 4, 2.8, 0.4, D, "Smooth", { name = "Hatch" })
	s:turn(ry(180)):bolt(0, 4, 2.25, 1.8, 2.2, 0.3, A)
	-- head, tilted a little towards the waving hand
	local h = s:turn(CF(0, 6.1, 0) * rz(4))
	h:box(0, 0, 0, 8, 5, 6, M, "Plain", { solid = true, name = "Head" })
	h:box(0, 1, 3.25, 6, 3, 0.5, N, "Smooth", { name = "Face" })
	for _, e in { { -1.65, red, "EyeLeft" }, { 1.65, ice, "EyeRight" } } do
		local x, side = e[1], e[1] < 0 and -1 or 1
		h:cylZ(x, 2.75, 3.6, 2.2, 0.5, e[2], "Smooth", { name = e[3] })
		h:cylZ(x + 0.1, 2.65, 3.8, 1, 0.4, N, "Smooth")
		h:box(x - 0.45, 2.95, 3.98, 0.5, 0.5, 0.25, C.white, "Smooth")
		h:box(side * 0.69, 1.5, 3.55, 0.35, 0.45, 0.3, C.white, "Smooth")
		h:box(side * 2.35, 1.2, 3.55, 0.8, 0.4, 0.2, C.pink, "Smooth")
		h:cylX(side * 4.25, 2.5, 0, 3, 0.5, D, "Smooth")
		h:cylX(side * 4.6, 2.5, 0, 2, 0.6, A, "Smooth")
	end
	h:box(0, 1.25, 3.55, 1.1, 0.4, 0.3, C.white, "Smooth", { name = "Mouth" })
	-- antenna near the front edge, so it shows from the street too
	h:box(0, 5, 1.5, 2, 0.4, 2, D, "Smooth")
	h:box(0, 5.3, 1.5, 0.5, 1, 0.5, N, "Smooth")
	h:ball(0, 6.5, 1.5, 1.4, A, "Smooth", { name = "Antenna" })
	-- one arm swings forward like a marching toy
	s:ball(3.2, 4.9, 0.4, 2, N, "Smooth")
	local r = s:turn(CF(3.9, 4.9, 0.4) * rx(-48))
	r:box(0, -2.6, 0, 2, 2, 2, M)
	r:box(0, -3.1, 0, 2.4, 0.5, 2.4, A, "Smooth")
	for _, x in { -0.7, 0.7 } do r:box(x, -4.3, 0, 0.6, 1.2, 1.5, W, "Smooth") end
	-- the other one waves
	s:box(-4.25, 4.25, 0.5, 2.5, 1.5, 1.5, N, "Smooth")
	local l = s:turn(CF(-5.2, 4.5, 0.5) * rz(14))
	l:box(0, 0, 0, 2, 3, 2, M)
	l:box(0, 3, 0, 2.5, 0.5, 2.5, A, "Smooth")
	l:box(0, 3.5, 0, 2, 0.75, 1.5, W, "Smooth")
	for _, x in { -0.7, 0.7 } do l:box(x, 4.25, 0, 0.6, 1.25, 1.5, W, "Smooth") end
	-- wind-up key in the side
	s:cylX(4.2, 4.5, -1.2, 0.9, 2.6, C.goldDark, "Smooth")
	for _, y in { 3.1, 5.9 } do
		s:cylZ(6.1, y, -1.2, 2.9, 0.8, A, "Smooth", { name = "Key" })
		s:cylZ(6.1, y, -1.2, 1.2, 1.1, N, "Smooth")
	end
end)

---------------------------------------------------------------- 2. SNEAKER, seen from the side, toe to the left
item("sneaker", "blue", function(s, low)
	local M, D, A = s:tones(c(255, 104, 48), C.yellow)
	local W, N = C.white, C.navy
	if low then
		s:box(0, 0, 0, 12, 2, 6, W)
		s:box(0, 2, 0, 10, 2, 5, M)
		s:wedge(-4.5, 4, 0, 5, 1, 1, -90, M)
		s:box(0.5, 4, 0, 9, 1, 5, M)
		s:wedge(-1, 5, 0, 5, 3, 4, -90, W)
		s:box(3, 5, 0, 4, 3, 5, M)
		s:box(3, 8, 0, 5, 2, 6, N)
		s:part(CF(0.2, 8.7, 0) * rz(14), 1, 4, 4, A)
		s:bolt(2.4, 5.4, 2.5, 3.6, 4.6, 0.4, A)
		return
	end
	-- thick sole with stepped round ends: dark tread, white foam with a colour line, raised heel with air blocks
	s:box(0, 0, 0, 10.5, 0.5, 6.5, N, "Smooth")
	s:box(0, 0, 0, 12.5, 0.5, 4.5, N, "Smooth")
	s:box(0, 0.5, 0, 10, 2, 6, W, "Plain", { solid = true, name = "Sole" })
	s:box(0, 0.9, 0, 10.3, 0.4, 6.3, M, "Smooth")
	s:box(0, 0.9, 0, 12.3, 0.4, 4.3, M, "Smooth")
	for _, x in { -5.5, 5.5 } do s:box(x, 0.5, 0, 1, 3, 4, W) end
	s:box(3.6, 2.5, 0, 3, 1, 6, W)
	s:wedge(1, 2.5, 0, 6, 1, 2, -90, W)
	for i = 0, 2 do s:box(2.2 + i * 1.1, 1.9, 0, 0.75, 0.9, 6.25, A, "Smooth") end
	-- upper
	s:box(0, 2.5, 0, 10, 2, 5, M, "Plain", { name = "Upper" })
	s:box(0.5, 4.5, 0, 9, 1, 5, M)
	s:wedge(-4.5, 4.5, 0, 5, 1, 1, -90, M)
	s:wedge(-1, 5.5, 0, 5, 3, 4, -90, D)
	s:box(3, 5.5, 0, 4, 3, 5, M, "Plain", { solid = true })
	s:box(-3.4, 2.5, 0, 3.5, 1.1, 5.4, N, "Smooth")
	for i = 0, 2 do s:box(-3.6 + i * 0.9, 4, 0, 0.45, 0.45, 5.3, N, "Smooth") end
	-- padded collar, higher at the back
	s:box(3, 8.5, 0, 5, 1, 6, N)
	s:box(4, 9.5, 0, 3, 1, 6, N)
	s:box(4, 10.2, 0, 1.8, 0.4, 4, C.ink, "Smooth")
	s:part(CF(0.2, 9.2, 0) * rz(14), 1, 4, 4, A, "Plain", { name = "Tongue" })
	-- laces and a bow
	for i = 0, 3 do
		local t = 0.12 + i * 0.24
		s:part(CF(-3 + 4 * t, 5.5 + 3 * t, 0) * rz(36.87) * CF(0, 0.15, 0), 0.8, 0.7, 5.6, W, "Smooth", { name = "Lace" })
	end
	s:part(CF(-0.35, 8.75, 0) * rz(14), 0.8, 0.8, 0.9, W, "Smooth")
	for _, z in { -1, 1 } do s:part(CF(-0.55, 8.7, z * 1.25) * rx(z * 24), 0.6, 0.9, 1.8, W, "Smooth") end
	-- heel patch and pull tab
	s:box(5.2, 3.5, 0, 0.75, 4, 3, N, "Smooth")
	s:box(5.5, 8.9, 0, 0.75, 2.2, 1.5, A, "Smooth")
	-- own logo on both sides
	for _, yaw in { 0, 180 } do
		local f = s:turn(ry(yaw))
		local x = yaw == 0 and 2.4 or -2.4
		f:bolt(x, 6, 2.5, 4.4, 5, 0.25, N)
		f:bolt(x, 6, 2.7, 3.3, 3.9, 0.35, A, { name = "Logo" })
	end
end)

---------------------------------------------------------------- 3. CROWN on a cushion
item("crown", "purple", function(s, low)
	local M, D, A = s:tones(C.gold, C.curtain, C.goldDark)
	local W, N = C.white, C.navy
	local ruby, sapphire, emerald = C.red, c(64, 160, 255), C.real
	if low then
		s:box(0, 0, 0, 10, 3, 10, A)
		s:cyl(0, 3, 0, 8, 1, W)
		s:cyl(0, 4, 0, 7, 2.5, M)
		for i = 0, 5 do local f = s:turn(ry(i * 60)); f:part(CF(0, 6.7, 2.7) * rz(45), 2.5, 2.5, 0.9, M) end
		s:part(CF(0, 5.2, 3.5) * rz(45), 1.5, 1.5, 0.6, ruby, "Smooth", { name = "Jewel" })
		return
	end
	-- plump cushion with piping and pom-poms
	s:box(0, 0, 0, 8, 1, 8, shade(A, 0.72))
	s:box(0, 1, 0, 10, 1, 10, A, "Plain", { solid = true, name = "Cushion" })
	s:box(0, 2, 0, 8, 1, 8, A)
	s:box(0, 1.35, 0, 10.3, 0.3, 10.3, M, "Smooth")
	for _, x in { -5.1, 5.1 } do for _, z in { -5.1, 5.1 } do s:ball(x, 1.5, z, 1.6, M, "Smooth") end end
	-- fur ring with dark spots, gold band, velvet
	s:cyl(0, 3, 0, 8, 1, W)
	for i = 0, 3 do local f = s:turn(ry(22.5 + i * 45)); f:box(0, 3.3, 0, 0.5, 0.45, 8.2, N, "Smooth") end
	s:cyl(0, 4, 0, 7, 2, M, "Plain", { name = "Band", solid = true })
	s:cyl(0, 3.95, 0, 7.4, 0.35, D, "Smooth")
	s:cyl(0, 5.8, 0, 7.4, 0.4, D, "Smooth")
	s:cyl(0, 6, 0, 5.6, 1.6, A, "Smooth")
	-- jewels go right through the band, so front and back match
	for i = 0, 3 do
		local f = s:turn(ry(i * 45))
		if i % 2 == 0 then f:part(CF(0, 5, 0) * rz(45), 1.3, 1.3, 7.7, i == 0 and ruby or emerald, "Smooth", { name = "Jewel" })
		else f:cylZ(0, 5, 0, 1.1, 7.6, sapphire, "Smooth", { name = "Jewel" }) end
	end
	-- points: tall and short in turn
	for i = 0, 7 do
		local f, tall = s:turn(ry(i * 45)), i % 2 == 0
		local w, h = tall and 2.8 or 2.2, tall and 3.5 or 2
		for _, q in { -1, 1 } do f:wedgeCF(CF(q * w / 4, 6.1 + h / 2, 3) * ry(-90 * q), 0.9, h, w / 2, M, "Smooth") end
		f:ball(0, 6.1 + h + 0.2, 3, tall and 1.4 or 1.1, tall and M or W, "Smooth")
	end
end)

---------------------------------------------------------------- 4. RUBBER DUCK, body from the side, head turned to the viewer
item("duck", "teal", function(s, low)
	local M, D, A = s:tones(C.yellow, c(255, 122, 30), c(240, 170, 30))
	local W, N, T = C.white, C.navy, C.red
	local h = s:turn(CF(1, 5, 0) * ry(40))
	if low then
		s:box(-0.5, 0, 0, 9, 4, 7, M)
		s:box(-5, 3, 0, 2, 3, 3, M)
		s:cyl(1, 4, 0, 6.6, 1.2, T)
		h:box(0, 0, 0, 6, 5, 6, M)
		h:box(0, 1.2, 4.2, 4, 1.4, 3, A)
		for _, x in { -1, 1 } do h:box(x * 1.9, 2.9, 3.1, 1, 1.3, 0.4, N, "Smooth") end
		h:cyl(0, 5, 0, 5.4, 1, W)
		h:cyl(0, 6, 0, 3.6, 1, C.blue)
		s:box(-1.5, 1.6, 3.7, 4, 1.8, 1, D)
		return
	end
	-- low round body, tail up
	s:box(-0.5, 0, 0, 7, 1, 5, D)
	s:box(-0.5, 1, 0, 9, 3, 7, M, "Plain", { solid = true, name = "Body" })
	s:box(4.5, 1, 0, 1, 2, 5, M)
	s:box(-2.5, 4, 0, 5, 1, 5, M)
	s:box(-5.5, 3, 0, 1, 2, 5, M)
	s:box(-5.5, 5, 0, 2, 1, 3, M)
	s:box(-6, 6, 0, 1, 1, 2, M)
	-- wings, tips up
	for _, z in { -4, 4 } do
		s:box(-1, 1.5, z, 5, 2, 1, D)
		s:box(-3, 3.5, z, 2, 1, 1, D)
	end
	-- head with plump cheeks
	h:box(0, 0, 0, 6, 5, 6, M, "Plain", { solid = true, name = "Head" })
	h:box(0, 0.7, 0.1, 7, 2, 6, M)
	for _, x in { -1, 1 } do
		h:box(x * 1.95, 2.8, 3.1, 1.1, 1.5, 0.4, N, "Smooth", { name = x < 0 and "EyeLeft" or "EyeRight" })
		h:box(x * 1.95 - 0.2, 3.6, 3.3, 0.5, 0.5, 0.25, W, "Smooth")
		h:box(x * 2.7, 1.7, 3.2, 0.9, 0.5, 0.3, C.pink, "Smooth")
		h:box(x * 1.85, 2.1, 4.2, 0.5, 0.6, 1.9, A, "Smooth") -- smile
	end
	h:box(0, 1.5, 4.5, 4, 1, 3, A, "Plain", { name = "Beak" })
	h:box(0, 0.6, 4, 3, 1, 2, shade(A, 0.75), "Smooth")
	h:box(0, 2.3, 4.6, 3, 0.5, 2.4, A, "Smooth")
	-- scarf with a knot, the ends hang over the chest
	s:cyl(1, 4, 0, 7.2, 1.25, T, "Smooth", { name = "Scarf" })
	h:box(0, -0.95, 4, 1.3, 1.1, 2, shade(T, 0.75), "Smooth")
	for _, x in { -1, 1 } do h:part(CF(x * 0.65, -1.7, 4.95) * rz(x * 20), 0.95, 1.9, 0.5, T, "Smooth") end
	-- sailor hat
	local q = h:turn(CF(0, 4.9, -0.2) * rz(-7))
	q:cyl(0, 0, 0, 5.6, 1, W)
	q:cyl(0, 0.35, 0, 5.9, 0.35, C.blue, "Smooth")
	q:cyl(0, 1, 0, 4, 1, W)
	q:ball(0, 2.1, 0, 1, C.blue, "Smooth")
end)

---------------------------------------------------------------- 5. TRADING CARD in a stand
local MONSTER = {
	".Y.......Y.",
	".YY.....YY.",
	"..GGGGGGG..",
	".GGGGGGGGG.",
	"GGGGGGGGGGG",
	"GGGGGGGGGGG",
	"GGGGGGGGGGG",
	"GGGGGGGGGGG",
	".GGGGGGGGG.",
	"..GGGGGGG..",
	"..FF...FF..",
}
local MONSTER_FACE = {
	"...WWWWW...",
	"...WWNNW...",
	"...WWNNW...",
	"...WWWWW...",
	"...........",
	"..KKKKKKK..",
	"...KTKTK...",
}
item("card", "orange", function(s, low)
	local M, D, A = s:tones(c(38, 96, 232), C.gold)
	local W, N, body = C.cream, C.navy, c(255, 88, 140)
	local k = s:turn(CF(0, -0.25, 0) * rz(-5))
	if low then
		s:box(0, 0, 0, 10, 1.5, 4, N)
		k:box(0, 1, 0, 9, 11, 1, M)
		k:box(0, 1.5, 0.6, 7, 3, 0.4, W, "Smooth")
		k:box(0, 4.5, 0.6, 7, 6.5, 0.4, C.sky, "Smooth")
		k:box(0, 8.4, 0.9, 5, 1.6, 0.3, C.yellow, "Smooth")
		k:box(0, 5, 1.1, 5.4, 4.4, 0.5, body, "Smooth")
		k:box(0.2, 6.4, 1.4, 2.4, 2, 0.3, C.white, "Smooth")
		k:box(0.6, 6.8, 1.6, 0.9, 1.1, 0.2, N, "Smooth")
		k:part(CF(0, 3.3, 0.9) * rz(45), 1.2, 1.2, 0.4, A, "Smooth")
		k:wedgeCF(CF(3.1, 10.6, 0.75) * rz(180) * ry(-90), 0.7, 3, 3, c(190, 255, 250), "Smooth", { reflect = 0.2 })
		return
	end
	-- stand with a groove
	s:box(0, 0, 0, 10, 1, 4, N, "Plain", { solid = true, name = "Stand" })
	for _, z in { -1.25, 1.25 } do s:box(0, 1, z, 8, 1, 1, N) end
	for _, x in { -3, 3 } do s:box(x, 0.85, 1.4, 1, 1.3, 1, A, "Smooth") end
	-- card with stepped corners and a dark edge, leaning a little. the top right corner is the shiny one
	k:box(0, 1, 0, 9, 10, 1, M, "Plain", { solid = true, name = "Frame" })
	k:box(0.5, 11, 0, 8, 1, 1, M)
	k:box(0, 0.7, -0.2, 9.6, 10.6, 0.9, N, "Smooth")
	k:box(0.5, 6, -0.2, 8.6, 6.3, 0.8, N, "Smooth")
	k:box(0, 1.5, 0.6, 6.9, 10, 0.4, W, "Smooth")
	-- back side with a big star
	k:box(0, 1.8, -0.7, 7.4, 8.6, 0.4, M, "Smooth")
	k:turn(ry(180)):star(0, 6.1, 0.8, 3, 0.4, A)
	-- picture
	k:box(0, 4.6, 0.85, 6.4, 5.9, 0.3, C.sky, "Smooth", { name = "Picture" })
	k:box(0, 4.5, 0.95, 6.6, 1.3, 0.3, C.grass, "Smooth")
	k:pixels(MONSTER, { G = body, Y = C.yellow, F = shade(body, 0.72) }, CF(0, 7.65, 1), 0.5, 0.6, "Smooth", { shadow = false, name = "Monster" })
	k:pixels(MONSTER_FACE, { W = C.white, N = N, K = C.ink, T = C.white }, CF(0, 7.4, 1.5), 0.5, 0.3, "Smooth", { shadow = false, name = "MonsterFace" })
	-- name, stars, text line
	k:text(CF(-0.8, 11, 0.86), 5.2, 1, "WINKLO", { name = "NameText", color = N, stroke = false, align = Enum.TextXAlignment.Left, pad = 0.02 })
	for i = -1, 1 do k:star(i * 1.7, 3.75, 0.8, 0.95, 0.3, A, { name = "Star" .. (i + 2) }) end
	k:box(0, 2.45, 0.85, 5.5, 0.45, 0.2, C.stoneDark, "Smooth")
	-- shiny foil corner
	for i, q in { { 3.4, c(150, 240, 255) }, { 2.3, c(255, 190, 236) }, { 1.2, c(255, 250, 190) } } do
		local e = 0.02 + i * 0.1
		k:wedgeCF(CF(4.5 + e - q[1] / 2, 12 + e - q[1] / 2, 0.72 + i * 0.12) * rz(180) * ry(-90), 0.7, q[1], q[1], q[2], "Smooth", { reflect = 0.15, name = "Foil" })
	end
end)

---------------------------------------------------------------- 6. TEDDY BEAR
item("teddy", "pink", function(s, low)
	local M, D, A = s:tones(c(178, 108, 60), c(48, 150, 255))
	local L, N = c(244, 204, 150), C.navy
	if low then
		s:box(0, 0, 0, 6, 6, 4, M)
		for _, x in { -1, 1 } do s:box(x * 2.5, 0, 3, 3, 3, 3, M) end
		s:box(0, 5.5, 0.6, 8, 5, 5, M)
		for _, x in { -1, 1 } do s:cylZ(x * 3.4, 10.4, 0.25, 3, 2, M) end
		s:box(0, 6, 3.5, 4, 2, 1, L, "Smooth")
		s:box(0, 7.3, 4, 1.6, 0.9, 0.6, N, "Smooth")
		s:cylZ(-2.2, 8.7, 3.1, 1.2, 0.4, N, "Smooth", { name = "EyeLeft" })
		s:cylZ(2.2, 8.7, 3.1, 1.9, 0.4, A, "Smooth", { name = "Button" })
		return
	end
	s:box(0, 0, 0, 6, 6, 4, M, "Plain", { solid = true, name = "Body" })
	s:box(0, 1, 2.1, 4, 4, 0.5, L, "Smooth")
	s:ball(0, 1.6, -2.3, 2, L, "Smooth")
	for _, x in { -1, 1 } do
		-- legs with paw pads
		s:box(x * 2.5, 0, 3, 3, 3, 3, M)
		s:cylZ(x * 2.5, 1.2, 4.55, 1.7, 0.3, L, "Smooth")
		for i = -1, 1 do s:cylZ(x * 2.5 + i * 0.75, i == 0 and 2.5 or 2.25, 4.55, 0.6, 0.3, L, "Smooth") end
		-- arms reach for a hug
		local a = s:turn(CF(x * 3.2, 5, 0.6) * rz(x * 24) * rx(-42))
		a:box(0, -4, 0, 2, 4, 2, M)
		-- ears
		s:cylZ(x * 3.5, 10.5, 0, 3, 2, M)
		s:cylZ(x * 3.5, 10.5, 1, 1.75, 0.4, L, "Smooth")
	end
	-- head in steps
	s:box(0, 6, 0.5, 8, 4, 5, M, "Plain", { solid = true, name = "Head" })
	s:box(0, 10, 0.5, 6, 1, 5, M)
	s:box(0, 5.5, 0.4, 5.6, 0.5, 4.4, D, "Smooth")
	s:box(0, 6.1, 3.4, 4, 2, 1, L, "Smooth")
	s:box(0, 7.4, 3.9, 1.6, 0.9, 0.6, N, "Smooth", { name = "Nose" })
	s:box(0, 6.7, 3.9, 0.3, 0.8, 0.2, N, "Smooth")
	s:box(0, 6.4, 3.9, 1.5, 0.35, 0.2, N, "Smooth", { name = "Mouth" })
	-- one eye is a button
	s:cylZ(-2.3, 8.5, 3, 1.2, 0.4, N, "Smooth", { name = "EyeLeft" })
	s:box(-2.55, 8.6, 3.2, 0.4, 0.4, 0.2, C.white, "Smooth")
	s:cylZ(2.3, 8.5, 3, 2, 0.4, A, "Smooth", { name = "Button" })
	for _, x in { -0.32, 0.32 } do for _, y in { -0.32, 0.32 } do s:box(2.3 + x, 8.5 + y - 0.16, 3.22, 0.32, 0.32, 0.16, N, "Smooth") end end
	-- patch on the forehead
	local p = s:turn(CF(-1.5, 10, 3) * rz(9))
	p:box(0, -0.8, 0, 1.7, 1.6, 0.3, C.yellow, "Smooth", { name = "Patch" })
	for _, q in { 0, 90, 180, 270 } do p:part(rz(q) * CF(0, 0.82, 0.12), 0.25, 0.6, 0.3, C.curtain, "Smooth") end
	-- bow
	s:box(0, 4.55, 3, 1.1, 1.5, 1.1, shade(A, 0.75), "Smooth", { name = "Bow" })
	for _, x in { -1, 1 } do s:part(CF(x * 1.7, 5.3, 2.95) * rz(x * 16), 2.3, 1.8, 0.8, A, "Smooth") end
end)

---------------------------------------------------------------- 7. HANDHELD GAME CONSOLE
local SCENE = {
	".......YY.",
	".WW....YY.",
	"....OO....",
	"....OO....",
	".PP.......",
	".PP....BB.",
	".PP..BBBB.",
	"GGGGGGGGGG",
}
item("handheld", "green", function(s, low)
	local M, D, A = s:tones(c(240, 66, 160), C.yellow)
	local W, N = C.cream, C.navy
	if low then
		s:box(0, 0, 0, 8, 11, 3, M)
		s:box(0, 5, 1.7, 6, 5, 0.5, N, "Smooth")
		s:box(0, 5.5, 1.9, 5, 4, 0.4, C.sky, "Smooth")
		s:box(0, 5.4, 2, 5.2, 0.9, 0.4, C.grass, "Smooth")
		s:box(-1, 6.3, 2, 1.2, 1.5, 0.4, C.red, "Smooth")
		s:box(-2, 2.1, 1.7, 2.4, 0.9, 0.6, N, "Smooth"); s:box(-2, 1.35, 1.7, 0.9, 2.4, 0.5, N, "Smooth")
		for i, x in { 1.4, 2.9 } do s:cylZ(x, i == 1 and 1.9 or 3.1, 1.7, 1.6, 0.6, i == 1 and A or C.sky, "Smooth") end
		s:box(0, 11, 0, 5, 1, 1, A)
		return
	end
	-- chunky body with stepped corners and a dark seam
	s:box(0, 1, 0, 8, 9, 3, M, "Plain", { solid = true, name = "Body" })
	s:box(0, 0, 0, 6, 1, 3, M)
	s:box(0, 10, 0, 6, 1, 3, M)
	s:box(0, 0.75, 0, 8.4, 9.5, 0.8, D, "Smooth")
	s:box(0, 0, 0, 6.4, 11.2, 0.7, D, "Smooth")
	-- screen
	s:box(0, 5, 1.7, 6, 5, 0.5, N, "Smooth", { name = "Bezel" })
	s:box(0, 5.4, 1.9, 5.1, 4.2, 0.3, C.sky, "Smooth", { name = "Screen" })
	s:pixels(SCENE, { Y = C.yellow, W = C.white, O = C.gold, P = C.red, B = C.brick, G = C.grass }, CF(0, 7.5, 2), 0.5, 0.3, "Smooth", { shadow = false, name = "Scene" })
	-- name plate
	s:box(0, 4.1, 1.6, 3.6, 0.7, 0.3, D, "Smooth", { name = "Label" })
	s:text(CF(0, 4.45, 1.8), 3.4, 0.66, "BLEEPO", { name = "LabelText", color = W, stroke = false, pad = 0.03 })
	-- arrow pad, three round buttons
	s:cylZ(-2.1, 2.3, 1.6, 3, 0.4, D, "Smooth")
	s:box(-2.1, 1.85, 1.9, 2.3, 0.9, 0.7, N, "Smooth", { name = "Pad" })
	s:box(-2.1, 1.15, 1.9, 0.9, 2.3, 0.6, N, "Smooth", { name = "Pad" })
	for i, q in { { 1.2, 1.7, A }, { 3, 1.7, C.sky }, { 2.1, 3.1, W } } do s:cylZ(q[1], q[2], 1.75, 1.5, 0.7, q[3], "Smooth", { name = "Button" .. i }) end
	-- speaker, battery cover on the back
	for i = -1, 1 do s:box(i * 0.75, 0.25, 1.5, 0.4, 0.5, 0.2, D, "Smooth") end
	s:box(0, 1.8, -1.55, 5, 3.2, 0.3, D, "Smooth")
	s:box(0, 4.7, -1.65, 1.8, 0.6, 0.4, N, "Smooth")
	-- cartridge, round shoulder buttons, strap with a star
	s:box(0, 11, 0, 4, 1, 1, A, "Plain", { name = "Cartridge" })
	for _, x in { -1, 1 } do s:cylZ(x * 3.7, 10.1, 0, 2.4, 2, A, "Smooth") end
	s:part(CF(4.75, 7.6, 0) * rz(6), 0.5, 3.6, 0.5, C.sky, "Smooth")
	s:star(5.1, 5.4, -0.35, 1.4, 0.7, A)
end)

---------------------------------------------------------------- 8. INSTANT CAMERA
item("camera", "yellow", function(s, low)
	local M, D, A = s:tones(C.cream, C.red, C.teal)
	local N = C.navy
	if low then
		s:box(0, 0, 0, 10, 3, 5, D)
		s:box(0, 3, 0, 10, 4, 5, M)
		s:cylZ(0, 4, 3, 6, 1, N); s:cylZ(0, 4, 3.6, 4.5, 1, C.white, "Smooth"); s:cylZ(0, 4, 4, 3, 1, N, "Smooth")
		s:box(-2.5, 7, 0, 4, 2, 3, M); s:box(-2.5, 7.5, 1.6, 3, 1, 0.4, C.lamp, "Smooth")
		s:part(CF(2.5, 9, 0) * rz(-6), 4.5, 5, 0.4, C.white, "Smooth", { name = "Photo" }); s:part(CF(2.5, 9.4, 0.25) * rz(-6), 3.5, 3.2, 0.2, C.sky, "Smooth")
		s:cylZ(3.9, 5.9, 2.7, 1.6, 0.6, A, "Smooth", { name = "Shutter" })
		return
	end
	s:box(0, 0, 0, 10.4, 0.5, 5.4, N, "Smooth")
	s:box(0, 0.5, 0, 10, 2, 5, D, "Plain", { solid = true, name = "Body" })
	s:box(0, 2.5, 0, 10.4, 0.5, 5.4, N, "Smooth")
	s:box(0, 3, 0, 10, 4, 5, M, "Plain", { solid = true })
	s:box(0, 7, 0, 9.3, 0.5, 4.3, D, "Smooth")
	for _, x in { -1, 1 } do s:cylX(x * 5.2, 5.8, 0, 1.4, 0.7, C.gold, "Smooth") end
	-- lens
	s:cylZ(0, 4, 3, 6, 1, N, "Smooth", { name = "Lens" })
	s:cylZ(0, 4, 3.5, 5, 1, C.white, "Smooth")
	s:cylZ(0, 4, 4, 4, 1, N, "Smooth")
	s:cylZ(0, 4, 4.3, 3, 0.6, c(60, 120, 220), "Smooth")
	s:cylZ(0, 4, 4.45, 1.6, 0.5, C.ink, "Smooth")
	s:box(-0.8, 4.5, 4.7, 0.8, 0.8, 0.25, C.white, "Smooth")
	s:box(0.65, 3.1, 4.7, 0.4, 0.4, 0.2, C.sky, "Smooth")
	-- flash, finder, shutter, name plate
	s:box(-2.5, 7, 0, 4, 2, 3, M, "Plain", { name = "FlashBox" })
	s:box(-2.5, 9, 0, 3, 0.4, 2, D, "Smooth")
	s:box(-3, 7.6, 1.6, 2.5, 1.1, 0.4, C.lamp, "Smooth", { name = "Flash" })
	s:box(-1.1, 7.65, 1.6, 0.8, 1, 0.5, N, "Smooth")
	s:cylZ(3.9, 5.9, 2.5, 1.9, 0.4, N, "Smooth")
	s:box(0, 3.5, -2.5, 6, 3, 0.4, D, "Smooth") -- film door and eyepiece on the back
	s:box(-2.5, 7.5, -1.5, 1.8, 1, 0.5, N, "Smooth")
	s:cylZ(3.9, 5.9, 2.8, 1.3, 0.6, A, "Smooth", { name = "Shutter" })
	s:box(3.7, 1.1, 2.5, 2.2, 0.9, 0.3, N, "Smooth", { name = "Label" })
	s:text(CF(3.7, 1.55, 2.7), 2.1, 0.85, "SNAPPO", { name = "LabelText", color = C.white, stroke = false, pad = 0.03 })
	-- photo with a picture of hills
	s:box(2.5, 7.4, 0, 5, 0.3, 1.2, N, "Smooth")
	local f = s:turn(CF(2.5, 7.5, 0) * rz(-6))
	f:box(0, 0, 0, 4.5, 4.5, 0.4, C.white, "Smooth", { name = "Photo" })
	f:box(0, 0.9, 0.22, 3.7, 3.1, 0.2, C.sky, "Smooth")
	for _, q in { -1, 1 } do f:wedgeCF(CF(-0.6 + q * 0.55, 2.2, 0.32) * ry(-90 * q), 0.2, 1.5, 1.1, C.grassDark, "Smooth") end
	f:box(0, 0.8, 0.42, 3.8, 0.8, 0.2, C.grass, "Smooth")
	f:cylZ(0.95, 3.1, 0.32, 1, 0.2, C.yellow, "Smooth")
end)

---------------------------------------------------------------- SMALL GOODS for shelves and stalls, 12 parts at most (low = 10)
item("vase", nil, function(s, low)
	local M, D, A = s:tones(c(52, 120, 240), C.white)
	s:cyl(0, 0, 0, 5, 1, D)
	s:cyl(0, 1, 0, 7, 1.5, M)
	s:cyl(0, 2.5, 0, 9, 4, M)
	s:cyl(0, 3.75, 0, 9.4, 1.5, A)
	s:cyl(0, 6.5, 0, 7, 1, M)
	s:cyl(0, 7.5, 0, 4, 2.5, A)
	s:cyl(0, 10, 0, 6, 1, D)
	s:cyl(0, 10.8, 0, 4.4, 0.4, C.ink)
	for _, x in { -1, 1 } do
		if low then s:part(CF(x * 3.1, 8, 0) * rz(x * 35), 1, 3.8, 1, D)
		else s:box(x * 4, 6.4, 0, 1, 2.8, 1, D); s:box(x * 3, 8.8, 0, 3, 1, 1, D) end
	end
end)
item("globe", nil, function(s, low)
	local M, D, A = s:tones(c(64, 160, 255), C.gold)
	s:cyl(0, 0, 0, 7, 1, C.woodDark)
	s:cyl(0, 1, 0, 2, 1.5, A)
	s:ball(0, 6.5, 0, 8, M)
	for i, v in { V(-0.55, 0.45, 0.7), V(0.6, -0.1, 0.78), V(0.35, 0.8, 0.1), not low and V(-0.35, -0.6, 0.7) or nil } do
		local p = v.Unit * 2.5
		s:ball(p.X, 6.5 + p.Y, p.Z, ({ 4, 3.6, 3.4, 3.5 })[i], C.grass)
	end
	for i = 0, low and 3 or 4 do
		local a = math.rad(low and -57 + i * 38 or -62 + i * 31)
		s:part(CF(math.cos(a) * 4.6, 6.5 + math.sin(a) * 4.6, 0) * CFrame.Angles(0, 0, a), 0.75, low and 3.4 or 2.8, 1.25, A)
	end
end)
item("snowglobe", nil, function(s, low)
	local M, D, A = s:tones(C.red, C.gold)
	s:cyl(0, 0, 0, 9, 1.25, D)
	s:cyl(0, 1.25, 0, 7.5, 1.25, M)
	s:cyl(0, 2.5, 0, 8, 0.5, A)
	s:cyl(0, 3, 0, 6.6, 0.9, C.white)
	for i = 0, 2 do s:box(1.2, 3.9 + i * 1.2, -0.4, 3 - i * 0.9, 1.2, 3 - i * 0.9, i % 2 == 0 and C.grassDark or C.grass) end
	s:ball(-1.5, 4.6, 0.6, 1.7, C.white)
	s:ball(-1.5, 5.9, 0.6, 1.2, C.white)
	if not low then s:box(-1.5, 6.4, 0.6, 0.8, 0.8, 0.8, C.navy); s:box(-0.2, 8.3, 0.8, 0.5, 0.5, 0.5, C.white) end
	s:ball(0, 6.6, 0, 8.6, C.glass, "Glass", { t = 0.7 })
end)
item("rocket", nil, function(s, low)
	local M, D, A = s:tones(C.red, C.gold)
	s:cyl(0, 0.5, 0, 3, 1, C.navy)
	s:cyl(0, 1.5, 0, 5, 5.5, C.white)
	s:cyl(0, 2.25, 0, 5.4, 0.9, M)
	s:cyl(0, 7, 0, 4.2, 1.5, M)
	s:cyl(0, 8.5, 0, 2.8, 1.5, M)
	s:cyl(0, 10, 0, 1.2, 1.4, A)
	s:cylZ(0, 5, 2.3, 2.6, 0.8, A)
	s:cylZ(0, 5, 2.5, 1.8, 0.8, C.sky)
	for _, yaw in { -90, 90 } do local f = s:turn(ry(yaw)); f:wedge(0, 0, 3.2, 1, 4, 2.6, 0, M) end
	if not low then for _, yaw in { 0, 180 } do local f = s:turn(ry(yaw)); f:wedge(0, 0, 3.2, 1, 3, 2.6, 0, D) end end
end)
item("watch", nil, function(s, low)
	local M, D, A = s:tones(C.gold, C.curtain)
	s:box(0, 0, 0, 7, 1, 4, C.woodDark)
	s:box(0, 1, -0.9, 2, 3, 1, C.wood)
	s:cylZ(0, 5.2, 0, 8, 1.6, M)
	s:cylZ(0, 5.2, 0.6, 6.6, 0.8, C.cream)
	s:part(CF(0, 6.1, 1.1), 0.6, 2.2, 0.3, C.navy)
	s:part(CF(0.65, 4.85, 1.1) * rz(-118), 0.6, 1.6, 0.35, C.navy)
	s:cylZ(0, 5.2, 1.2, 0.9, 0.4, A)
	s:box(0, 9, 0, 1.4, 0.9, 1.2, D)
	s:cylZ(0, 10.8, 0, 2.4, 0.7, M)
	s:cylZ(0, 10.8, 0, 1.2, 0.9, C.navy)
	if not low then for _, x in { -2.7, 2.7 } do s:box(x, 4.95, 1, 0.7, 0.5, 0.3, C.navy) end end
end)
item("radio", nil, function(s, low)
	local M, D, A = s:tones(c(28, 176, 160), C.gold)
	s:box(0, 0, 0, 10, 0.75, 3.5, C.navy)
	s:box(0, 0.75, 0, 12, 7, 4.5, M)
	for _, a in { 0, 180 } do -- the same face on both sides: it stands on a roof and is seen from everywhere
		local f = s:turn(ry(a))
		f:cylZ(-3, 4.25, 2.3, 5.4, 0.5, C.cream)
		f:cylZ(-3, 4.25, 2.5, 4, 0.5, D)
		f:box(3, 4.75, 2.3, 5, 2, 0.5, C.cream)
		f:box(3.8, 4.6, 2.5, 0.4, 2.3, 0.5, C.red)
		for _, x in { 1.6, 4.4 } do f:cylZ(x, 2.6, 2.4, 1.8, 0.8, A) end
	end
	s:part(CF(3.6, 9.4, -1.2) * rz(-22), 0.5, 5, 0.5, C.stoneDark)
	s:box(-1.5, low and 7.6 or 8.5, 0, low and 4 or 6, 0.9, 1.25, D)
	if not low then for _, x in { -4, 1 } do s:box(x, 7.7, 0, 1, 0.9, 1.25, D) end end
end)
item("lamp", nil, function(s, low)
	local M, D, A = s:tones(C.gold, C.teal)
	s:cyl(0, 0, 0, 5, 0.9, D)
	s:cyl(0, 0.9, 0, 2.4, 1.2, M)
	s:cyl(0, 2.1, 0, 7.5, 2.2, M)
	s:cyl(0, 4.3, 0, 5.4, 0.9, D)
	s:cyl(0, 5.2, 0, 3.6, 0.8, M)
	s:ball(0, 6.6, 0, 1.6, A)
	s:part(CF(4.7, 4, 0) * rz(-52), 1.7, 4.4, 1.7, M)
	s:box(-4.6, 2.4, 0, 2.4, 0.8, 1, D)
	if not low then s:box(-5.4, 3.2, 0, 0.8, 2.2, 1, D); s:part(CF(-4, 5, 0) * rz(-20), 2.4, 0.8, 1, D) end
	s:ball(6.4, 7.2, 0, 1.8, C.sky)
	s:ball(5.4, 9.4, 0, 2.8, C.white)
end)
item("trophy", nil, function(s, low)
	local M, D, A = s:tones(C.gold, C.blue)
	s:box(0, 0, 0, 6, 1.5, 5, C.navy)
	if not low then s:cyl(0, 1.5, 0, 3.4, 0.8, D) end
	s:cyl(0, 1.5, 0, 1.7, 2.6, M)
	s:cyl(0, 4, 0, 4.4, 1, D)
	s:cyl(0, 5, 0, 6.4, 4.5, M)
	s:cyl(0, 9.5, 0, 7.4, 1, M)
	-- closed handles: two bars go right through the cup
	for _, y in { 5.4, 8.2 } do s:box(0, y, 0, 10, 0.9, 1, D) end
	for _, x in { -4.5, 4.5 } do s:box(x, 6.3, 0, 1, 1.9, 1, D) end
	if low then s:part(CF(0, 7.2, 3.2) * rz(45), 1.7, 1.7, 0.4, A) else s:star(0, 7.2, 3, 1.9, 0.5, A) end
end)
item("gem", nil, function(s, low)
	local M, D, A = s:tones(c(42, 206, 236), C.gold)
	s:box(0, 0, 0, 6, 1, 6, C.navy)
	s:cyl(0, 1, 0, 3, 2.4, A)
	-- upside-down pyramid of four quarters, then a stepped top
	for i = 0, 3 do s:corner(CF(0, 5.5, 0) * ry(45 + i * 90) * rz(180) * CF(1.8, 0, 1.8), 3.6, 5, 3.6, i % 2 == 0 and M or D) end
	s:part(CF(0, 8.4, 0) * ry(45), 7.2, 0.9, 7.2, M)
	s:part(CF(0, 9.3, 0) * ry(45), 5.8, 1, 5.8, shade(M, 1.25))
	s:part(CF(0, 10.1, 0) * ry(45), 4.2, 0.7, 4.2, shade(M, 1.55))
	if not low then for _, p in { V(-4.4, 10.4, 2), V(4.6, 6, 2) } do s:part(CF(p) * rz(45), 1, 1, 0.4, C.white) end end
end)
item("book", nil, function(s, low)
	local M, D, A = s:tones(c(150, 40, 70), C.gold)
	s:box(0.2, 0.5, 0, 7.2, 10, 3.6, C.cream)
	for _, z in { -2.1, 2.1 } do s:box(0, 0, z, 8, 11, 0.8, M) end
	s:box(-4, 0, 0, 1, 11.2, 5.2, D)
	for _, y in { 1.8, 8.2 } do s:box(-4.2, y, 0, 1.2, 1, 5.5, A) end
	for _, y in { 0, 9.6 } do s:box(3.4, y, 2.4, 1.6, 1.6, 0.6, A) end
	s:part(CF(0, 5.7, 2.6) * rz(45), 2.8, 2.8, 0.5, A)
	s:part(CF(0, 5.7, 2.8) * rz(45), 1.7, 1.7, 0.5, C.sky)
	if not low then s:box(3.9, 4.8, 0, 0.7, 1.6, 5.3, A); s:box(1.6, 0, 1.4, 1, 0.9, 0.5, C.red) end
end)
item("cap", nil, function(s, low)
	local M, D, A = s:tones(c(48, 110, 240), C.yellow)
	local f = s:turn(CF(-1.4, 0, -0.6) * ry(50)) -- the brim points to the front right
	s:cyl(-1.4, 0, -0.6, 6, 1, C.woodDark)
	s:cyl(-1.4, 1, -0.6, 3, 2, C.wood)
	s:cyl(-1.4, 3, -0.6, 8.6, 3, M)
	s:cyl(-1.4, 6, -0.6, 7.6, 2, M)
	s:cyl(-1.4, 8, -0.6, 5.4, 1.2, D)
	s:cyl(-1.4, 9.2, -0.6, 1.4, 0.8, A)
	f:box(0, 2.8, 4.5, 6.6, 0.8, 5, A)
	if not low then f:box(0, 2.7, 7.2, 4.6, 0.8, 1, A) end
	f:box(0, 3.8, 3.4, 5, 3.9, 1.9, C.white)
	f:bolt(0, 5.8, 4.3, 2.5, 3.2, 0.4, M, { name = "Logo" })
end)
item("dino", nil, function(s, low)
	local M, D, A = s:tones(c(96, 200, 92), C.yellow)
	for _, z in { -1.2, 1.2 } do s:box(0.4, 0, z, 2.6, 3, 1.7, D) end
	s:box(0, 2.5, 0, 5, 4, 4, M)
	s:box(-3.6, 3, 0, 3, 2, 2.6, M)
	s:box(-5.6, 3.8, 0, 2, 1.4, 1.6, D)
	s:box(2, 6, 0, 3.6, 5, 3.4, M)
	s:box(4.6, 7, 0, 3, 2.6, 3, M)
	s:box(4.7, 6.6, 0, 2.6, 0.5, 2.6, C.white)
	s:box(2.8, 9, 0, 1, 1.1, 3.8, C.ink)
	if not low then s:box(3, 4.2, 1.7, 2, 0.9, 0.9, D) end
	s:wedge(-0.4, 6.5, 0, 0.9, 1.6, 1.6, -90, A)
	if not low then s:wedge(1.4, 11, 0, 0.9, 1, 1.8, -90, A) end
end)
item("boat", nil, function(s, low)
	local M, D, A = s:tones(C.red, C.gold)
	for _, x in { -3, 2 } do s:box(x, 0, 0, 1.4, 2.6, 6, C.woodDark) end
	s:box(-0.5, 2.2, 0, 8, 1.6, 5, C.water)
	s:box(-0.7, 3.4, 0, 4.6, 1.4, 2, M)
	s:wedge(2.3, 3.4, 0, 2, 1.4, 1.4, 90, M)
	s:box(-0.6, 4.6, 0, 0.4, 4.6, 0.4, C.wood)
	s:box(-0.4, 5.2, 0.4, 3.4, 2.8, 0.3, C.white)
	if not low then s:box(0, 8.6, 0, 1.4, 0.8, 0.3, A) end
	s:cylX(-0.5, 5.9, 0, 8.8, 9, C.glass, "Glass", { t = 0.7 })
	s:cylX(4.9, 5.9, 0, 4, 2, C.glass, "Glass", { t = 0.55 })
	s:cylX(6.4, 5.9, 0, 3.2, 1.6, C.woodLight)
	if not low then s:cylX(-4.8, 5.9, 0, 6, 0.5, C.glass, "Glass", { t = 0.5 }) end
end)
item("mask", nil, function(s, low) -- masquerade mask on a stick
	local M, D, A = s:tones(C.curtain, C.gold)
	s:cyl(0, 0, 0, 6, 1, C.navy)
	s:box(0, 1, -0.3, 1, 5, 1, A)
	for _, x in { -1, 1 } do
		local f = s:turn(CF(x * 2.5, 6, 0) * rz(x * 14))
		if not low then f:box(0, -1.9, -0.15, 5.6, 3.8, 0.9, A) end
		f:box(0, -1.5, 0.1, 5, 3, 1, M)
		f:part(CF(-x * 0.1, 0, 0.6) * rz(x * 8), 2.4, 1.3, 0.3, C.ink)
	end
	s:part(CF(0, 7.3, 0.5) * rz(45), 1.5, 1.5, 0.9, C.sky)
	for i, q in { { 0, C.yellow }, { 28, C.teal }, { -28, C.pink } } do
		s:part(CF(0, 6.4, -0.7) * rz(q[1]) * CF(0, 3 - i * 0.1, i * 0.13), 1.8, 5, 0.5, q[2])
	end
end)

---------------------------------------------------------------- SHOWROOM for review, front faces +Z
-- back row: the giants on roof-high blocks in their shop colour. front: shelves at real shop height next to a player-sized dummy
function Goods.build(parent, origin)
	local b = Kit.new("Showroom", parent, origin)
	b:box(0, -1, 0, 190, 1, 130, C.plaza, "Plaza")
	for i, name in Goods.roof do
		local x = (i - 4.5) * 22
		local M = C[Goods.shop[name]]
		b:box(x, 0, -40, 18, 16, 18, M)
		b:box(x, 16, -40, 20, 1, 20, C.white)
		b:cyl(x, 17, -40, 14, 1, C.gold, "Plain", { solid = false })
		b:cyl(x, 18, -40, 12, 1, C.white, "Plain", { solid = false })
		b:box(x, 11, -31, 14, 3, 0.5, C.ink, "Smooth", { solid = false })
		b:text(CF(x, 12.5, -30.7), 13, 2.6, string.upper(name), { strokeW = 0.05 })
		Goods[name](b, CF(x, 19, -40), 1)
	end
	-- a shelf wall like in the shop: boards 4 apart, slots 3.75 apart
	local function shelf(x, col, rows)
		local w = b:sub("Shelf", CF(x, 0, 20))
		w:box(0, 0, -1.75, 34, 15, 1, col)
		for r, list in rows do
			local y = 13.5 - r * 4
			w:box(0, y, 0, 32, 0.5, 2.5, C.woodLight, "Plain", { solid = false })
			for k, q in list do Goods[q[1]](w, CF((k - (#list + 1) / 2) * 3.75, y + 0.5, 0.05), 0.25, { low = q[2] }) end
		end
	end
	local full, low, small1, small2 = {}, {}, {}, {}
	for _, n in Goods.roof do table.insert(full, { n }); table.insert(low, { n, true }) end
	for i, n in Goods.small do table.insert(i <= 7 and small1 or small2, { n }) end
	shelf(-20, C.cream, { full, low })
	shelf(20, C.cream, { small1, small2 })
	-- dummy, 5 studs tall
	for _, x in { 0, 40 } do
		local d = b:sub("Dummy", CF(x, 0, 21))
		for _, q in { -0.5, 0.5 } do d:box(q, 0, 0, 0.95, 2, 1, C.navy, "Smooth") end
		d:box(0, 2, 0, 2, 2, 1, C.blue, "Smooth")
		for _, q in { -1.5, 1.5 } do d:box(q, 2, 0, 1, 2, 1, C.sand, "Smooth") end
		d:box(0, 4, 0, 1.2, 1, 1.2, C.sand, "Smooth")
	end
	return b
end

return Goods
