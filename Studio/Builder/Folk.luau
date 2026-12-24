--[[
	REAL OR FAKE - the shopkeepers: eight animals in clothes
	Folk.<name>(parentBuilder, cf) -> the figure's own Kit builder (its .model is the finished Model)
		cf = middle between the feet on the ground, the front looks to +Z
]]
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent.Kit)
local C, c, shade = Kit.C, Kit.c, Kit.shade
local Folk = { names = { "rabbit", "mole", "raccoon", "owl", "penguin", "fox", "rooster", "chameleon" } }

local V, CF = Vector3.new, CFrame.new
local function rx(deg) return CFrame.Angles(math.rad(deg), 0, 0) end
local function ry(deg) return CFrame.Angles(0, math.rad(deg), 0) end
local function rz(deg) return CFrame.Angles(0, 0, math.rad(deg)) end
local BACK = CFrame.Angles(0, math.pi, 0)
local SIDES = { -1, 1 } -- left and right as the viewer sees them
local INK, WHITE, NAVY = C.ink, C.white, C.navy

---------------------------------------------------------------- limbs
-- A limb is a child model that turns around its joint. Its parts are placed in the space of the whole figure
-- (x, z from the middle between the feet, y from the ground), so a figure reads like a drawing.
local L = {}
L.__index = L
local DECO = { solid = false, shadow = false }
local function opt(o)
	if not o then return DECO end
	local r = { solid = false, shadow = false }
	for k, v in o do r[k] = v end
	return r
end
function L:box(x, y0, z, sx, sy, sz, col, mat, o) return self.k:box(x, y0, z, sx, sy, sz, col, mat or "Smooth", opt(o)) end
function L:part(cf, sx, sy, sz, col, mat, o) return self.k:part(cf, V(sx, sy, sz), col, mat or "Smooth", opt(o)) end
function L:wedge(x, y0, z, sx, sy, sz, yaw, col, mat, o) return self.k:wedge(x, y0, z, sx, sy, sz, yaw, col, mat or "Smooth", opt(o)) end
function L:cyl(x, y0, z, d, h, col, mat, o) return self.k:cyl(x, y0, z, d, h, col, mat or "Smooth", opt(o)) end
function L:cylX(x, y, z, d, len, col, mat, o) return self.k:cylX(x, y, z, d, len, col, mat or "Smooth", opt(o)) end
function L:cylZ(x, y, z, d, len, col, mat, o) return self.k:cylZ(x, y, z, d, len, col, mat or "Smooth", opt(o)) end
function L:ball(x, y, z, d, col, mat, o) return self.k:ball(x, y, z, d, col, mat or "Smooth", opt(o)) end
function L:at(cf) -- the same limb with a moved or turned working space
	return setmetatable({ k = setmetatable({ model = self.k.model, origin = self.k.origin * cf }, getmetatable(self.k)) }, L)
end
function L:eyes(x, y0, z, w, h, dx) -- big upright eyes with one shine at the top left. z = the surface they sit on, dx = look to the side
	for _, q in SIDES do
		local cx = q * x + (dx or 0)
		self:box(cx, y0, z + 0.06, w, h, 0.22, INK, nil, { name = q < 0 and "EyeL" or "EyeR" })
		self:box(cx - w * 0.15, y0 + h * 0.56, z + 0.16, w * 0.44, h * 0.31, 0.12, WHITE)
	end
end
function L:brow(x, y, z, w, tilt, col) -- tilt = how far the OUTER end hangs down: that looks friendly
	return self:part(CF(x, y, z + 0.08) * rz(x > 0 and -tilt or tilt), w, 0.2, 0.22, col)
end

function L:grin(x, y, z, w, sides) -- a mouth line whose corners climb. sides = which corners do
	self:box(x, y, z, w, 0.15, 0.12, INK)
	for _, q in sides do self:part(CF(x + q * (w / 2 + 0.08), y + 0.18, z + 0.02) * rz(q * 50), 0.38, 0.15, 0.2, INK) end
end

local function figure(name, fn)
	Folk[name] = function(parent, cf)
		local s = parent:sub(name, cf)
		local limbs = {}
		local big = name == "rooster"
		s:box(0, 0, 0, big and 4 or 3, big and 7 or 5, big and 3 or 2, WHITE, "Smooth", { solid = true, t = 1, shadow = false, name = "Core" })
		fn(function(part, x, y, z)
			local j = s:sub(part, CF(x, y, z))
			table.insert(limbs, j)
			return setmetatable({ k = setmetatable({ model = j.model, origin = s.origin }, getmetatable(s)) }, L)
		end)
		for _, j in limbs do j.model.WorldPivot = j.origin * BACK end
		s.model.WorldPivot = s.origin * BACK
		local box, size = s.model:GetBoundingBox()
		s.model:SetAttribute("Kind", name)
		s.model:SetAttribute("Height", math.floor((box.Y + size.Y / 2 - s.origin.Y) * 10 + 0.5) / 10)
		CollectionService:AddTag(s.model, "Folk")
		return s
	end
end

---------------------------------------------------------------- 1. RABBIT, toys. Cheerful
figure("rabbit", function(limb)
	local P, D, SOFT = C.pink, shade(C.pink, 0.76), c(255, 222, 236)
	local b = limb("Body", 0, 0, 0)
	for _, q in SIDES do
		b:box(q * 0.8, 0, 0.35, 1.2, 0.7, 2.4, WHITE) -- long feet
		b:box(q * 0.8, 0.6, -0.05, 1.42, 0.5, 1.75, D)
		b:box(q * 0.95, 2.9, 0, 0.5, 1.66, 2.12, D) -- straps over the shoulders
	end
	b:box(0, 1, 0, 3, 2, 2, P, "Plain")
	b:box(0, 2.95, 0, 2.7, 1.64, 1.8, WHITE)
	b:box(0, 2.8, 1, 1.9, 1.35, 0.34, P)
	b:part(CF(-0.5, 3.95, 1.06) * rz(9), 0.42, 0.7, 0.24, C.orange) -- carrot in the bib
	b:part(CF(-0.57, 4.36, 1.06) * rz(9), 0.52, 0.3, 0.18, C.grass)
	local t = limb("Tail", 0, 1.9, -1)
	t:ball(0, 1.9, -1.1, 1, WHITE)
	local h = limb("Head", 0, 4.6, 0)
	h:box(0, 5, -0.4, 4, 2, 2, WHITE, "Plain")
	h:box(0, 4.6, -0.4, 3.4, 0.5, 1.9, WHITE)
	h:box(0, 4.68, 0.72, 3.8, 2.27, 0.36, WHITE)
	h:box(0, 5.16, 1, 1.5, 0.7, 0.46, SOFT)
	h:box(0, 5.62, 1.18, 0.62, 0.4, 0.36, C.pink)
	h:box(0, 4.62, 0.98, 1.16, 0.62, 0.3, c(128, 34, 72)) -- big smile with two teeth
	for _, q in SIDES do
		h:box(q * 0.21, 4.84, 1.08, 0.36, 0.36, 0.24, WHITE)
		h:box(q * 1.5, 5.2, 0.92, 0.68, 0.44, 0.16, C.pink)
	end
	h:eyes(1.14, 5.76, 0.9, 0.74, 1.08)
	-- ears: one up, one folded
	local l = h:at(CF(-1.5, 6.75, -0.45) * rz(7))
	l:box(0, 0, 0, 1.1, 2.5, 0.6, WHITE)
	l:box(0, 0.4, 0.3, 0.6, 1.8, 0.14, C.pink)
	local r = h:at(CF(1.5, 6.75, -0.45) * rz(-7))
	r:box(0, 0, 0, 1.1, 1.7, 0.6, WHITE)
	r:box(0, 0.4, 0.3, 0.6, 1.1, 0.14, C.pink)
	local f = h:at(CF(1.86, 8.2, -0.4) * rz(-28))
	f:box(0, -0.5, 0, 1.36, 1, 0.56, WHITE)
	f:box(0.05, -0.27, 0.32, 1.04, 0.54, 0.14, C.pink)
	-- propeller cap
	h:box(-0.48, 6.98, 0, 0.98, 0.6, 1.9, C.blue)
	h:box(0.48, 6.98, 0, 0.96, 0.58, 1.88, C.yellow)
	h:box(0, 7.5, 0, 1.2, 0.36, 1.2, C.red)
	h:box(0, 6.98, 1.15, 1.7, 0.2, 0.7, C.red)
	local p = limb("Spin", 0, 8.1, 0)
	p:cyl(0, 7.8, 0, 0.34, 0.55, NAVY)
	p:part(CF(-0.56, 8.22, 0) * rx(16), 1, 0.14, 0.5, C.teal)
	p:part(CF(0.56, 8.22, 0) * rx(-16), 1, 0.14, 0.5, C.teal)
	local a = limb("ArmL", -2.05, 4, 0)
	a:box(-2.05, 2.4, 0, 1, 2, 1, WHITE, "Plain")
	a:box(-2.05, 1.75, 0, 1.14, 0.7, 1.14, WHITE)
	a = limb("ArmR", 2.05, 4, 0)
	a:box(2.05, 2.4, 0, 1, 2, 1, WHITE, "Plain")
	a:box(2.05, 2.15, 0.95, 0.94, 0.9, 1.1, WHITE)
	a:box(2.15, 3, 1.1, 0.74, 0.2, 0.44, NAVY) -- toy robot (props stay below the chin, so the head can turn)
	a:box(2.15, 3.2, 1.1, 0.7, 0.5, 0.5, c(26, 186, 208))
	a:box(2.15, 3.7, 1.1, 1, 0.68, 0.64, c(26, 186, 208))
	a:box(2.15, 3.82, 1.42, 0.76, 0.42, 0.1, NAVY)
	a:box(2.15, 3.94, 1.48, 0.5, 0.18, 0.1, C.yellow)
	a:box(2.15, 4.36, 1.1, 0.2, 0.3, 0.2, C.gold)
end)

---------------------------------------------------------------- 2. MOLE, tools. Curious
figure("mole", function(limb)
	local M, D, LT = c(140, 92, 70), c(84, 52, 48), c(226, 178, 140)
	local B, BD = C.blue, shade(C.blue, 0.72)
	local b = limb("Body", 0, 0, 0)
	b:box(0, 0, 0, 3.5, 0.3, 2.9, C.wood) -- the crate he stands on
	b:box(0, 0.15, 0, 3, 1, 2, C.woodLight, "Plain")
	b:box(0, 1, 0, 3.5, 0.3, 2.9, C.wood)
	for _, q in SIDES do
		b:box(q * 0.8, 1.3, 0.3, 1.2, 0.55, 2, C.pink)
		b:box(q * 0.95, 3.2, 0, 0.5, 1.18, 2.12, BD)
	end
	b:box(0, 1.3, -0.05, 3, 2, 2, B, "Plain")
	b:box(0, 3.2, 0, 2.7, 1.1, 1.8, M)
	b:box(0, 3.1, 1, 1.9, 1, 0.34, B)
	b:box(0, 2.75, 0, 3.24, 0.45, 2.36, C.woodDark) -- tool belt
	b:box(-0.85, 2.2, 1.25, 0.85, 0.85, 0.44, C.wood)
	b:box(0.75, 1.9, 1.22, 0.24, 1, 0.24, C.woodLight) -- hammer
	b:box(0.75, 2.8, 1.25, 0.95, 0.42, 0.42, C.stoneDark)
	local h = limb("Head", 0, 4.3, 0)
	h:box(0, 4.3, -0.4, 4, 3, 2, M, "Plain")
	h:box(0, 4.45, 0.72, 3.8, 2.65, 0.36, M)
	h:box(0, 4.55, 1, 2.1, 1.1, 0.46, LT)
	h:box(0, 5.12, 1.28, 1.05, 0.7, 0.56, c(255, 128, 168)) -- nose
	h:box(-0.22, 5.56, 1.54, 0.32, 0.16, 0.1, WHITE)
	h:box(0, 4.3, 1.14, 0.66, 0.5, 0.2, WHITE)
	for _, q in SIDES do
		h:cylZ(q * 1.02, 6.2, 0.98, 1.84, 0.24, NAVY) -- glasses
		h:cylZ(q * 1.02, 6.2, 1.03, 1.46, 0.24, c(214, 241, 255))
		h:brow(q * 1.08, q < 0 and 7.12 or 7.26, 1.04, 0.95, 9, D)
	end
	h:eyes(1, 5.72, 1.13, 0.68, 0.96)
	h:box(0, 6.28, 1, 0.5, 0.2, 0.2, NAVY)
	local k = h:at(CF(0, 7.22, -0.4) * rx(-7)) -- hard hat, pushed back
	k:box(0, 0, 0.2, 4.4, 0.3, 2.7, C.yellow)
	k:box(0, 0.28, 0, 3, 1, 2, C.yellow, "Plain")
	k:box(0, 0.28, 0.14, 0.8, 1.2, 2.2, C.yellow)
	k:box(0, 0.35, 1.2, 1.05, 0.8, 0.4, NAVY)
	k:cylZ(0, 0.75, 1.4, 0.68, 0.2, C.lamp, "Neon")
	local a = limb("ArmL", -2.05, 3.8, 0)
	a:box(-2.05, 2.2, 0, 1, 2, 1, M, "Plain")
	a:box(-2.05, 1.45, 0, 1.2, 0.85, 1.14, C.pink)
	a = limb("ArmR", 2.05, 3.8, 0)
	a:box(2.05, 2.2, 0, 1, 2, 1, M, "Plain")
	a:box(2.05, 1.8, 0.95, 1.1, 0.95, 1.2, C.pink)
	a:box(2.02, 2.5, 1.34, 0.32, 0.85, 0.32, C.wood) -- magnifying glass
	a:cylZ(2.02, 3.84, 1.36, 1.34, 0.26, C.gold)
	a:cylZ(2.02, 3.84, 1.36, 0.98, 0.36, C.glass)
end)

---------------------------------------------------------------- 3. RACCOON, lost and found. Sly
figure("raccoon", function(limb)
	local G, D, LT = c(168, 168, 188), c(76, 70, 102), c(244, 242, 246)
	local O, OD = C.orange, shade(C.orange, 0.76)
	local b = limb("Body", 0, 0, 0)
	for _, q in SIDES do
		b:box(q * 0.8, 0, 0.3, 1.15, 0.55, 2, D)
		b:box(q * 0.8, 0.5, 0.1, 1.1, 0.8, 1.4, G)
	end
	b:box(0, 1.15, 0.15, 3, 3, 2, G, "Plain")
	b:box(0, 1.5, 1.12, 2, 2.4, 0.24, LT)
	b:box(0, 3.95, 0.1, 3.06, 0.95, 2.6, O) -- scarf
	b:part(CF(-0.75, 3.3, 1.43) * rz(-6), 0.85, 1.8, 0.26, O)
	b:part(CF(-0.75, 3.3, 1.43) * rz(-6) * CF(0, -0.5, 0), 0.9, 0.32, 0.34, OD)
	local t = limb("Tail", 0, 1.5, -0.85)
	for i, q in { { 0, 1.2, G }, { 0.15, 1.5, D }, { 0.35, 1.5, G }, { 0.5, 1.1, D } } do t:box(q[1], 0.25 + i * 0.78, -1.2, q[2], 0.8, 0.8, q[3]) end
	local h = limb("Head", 0, 4.8, 0)
	h:box(0, 4.95, -0.4, 4, 2, 2, G, "Plain")
	h:box(0, 4.85, 0.72, 3.8, 2.05, 0.36, G)
	for _, q in SIDES do
		h:part(CF(q * 1, 5.98, 0.94) * rz(q * -9), 2.15, 1.3, 0.22, D) -- the mask
		h:box(q * 1.03, 5.44, 1, 1.2, 1.22, 0.18, WHITE) -- light rims, or dark eyes would drown in the mask
		h:cylZ(q * 1.72, 6.95, -0.4, 1.3, 0.6, G)
		h:cylZ(q * 1.72, 6.95, -0.08, 0.78, 0.16, D)
	end
	h:eyes(1.03, 5.52, 1.06, 0.74, 1.02, 0.08)
	h:brow(-1.06, 6.74, 1.02, 1.24, 0, LT) -- one eyebrow flat, one up
	h:brow(1.14, 6.98, 0.94, 1.1, 15, LT)
	h:box(0, 4.66, 1.1, 1.6, 0.96, 0.66, LT)
	h:box(0, 5.34, 1.32, 0.62, 0.42, 0.46, INK)
	h:grin(0.04, 4.86, 1.45, 0.66, { 1 })
	-- three hats, all found
	local k = h:at(CF(0, 6.95, -0.35) * rz(3))
	k:box(0, 0, 0, 2.7, 0.72, 2.2, C.blue)
	k:box(-0.15, 0.06, 1.4, 1.9, 0.2, 0.9, shade(C.blue, 0.75))
	k = h:at(CF(0.1, 7.62, -0.35) * rz(-6))
	k:box(0, 0, 0, 3.1, 0.2, 2.1, C.woodLight)
	for _, q in SIDES do k:box(q * 1.55, 0.05, 0, 0.3, 0.42, 1.9, C.woodLight) end
	k:box(0, 0.18, 0, 1.6, 0.72, 1.4, C.wood)
	k = h:at(CF(0.15, 8.44, -0.35) * rz(9))
	k:cyl(0, 0, 0, 1.2, 0.5, C.pink)
	k:ball(0, 0.6, 0, 0.5, C.yellow)
	local a = limb("ArmL", -2.05, 3.8, 0.1)
	a:box(-2.05, 2.2, 0.1, 1, 2, 1, G, "Plain")
	a:box(-2.05, 1.55, 0.1, 1.14, 0.7, 1.14, D)
	a = limb("ArmR", 2.05, 3.8, 0.1)
	a:box(2.05, 2.2, 0.1, 1, 2, 1, G, "Plain")
	a:box(2.05, 2, 1, 0.94, 0.9, 1.1, D)
	a:box(2.05, 2.75, 1.15, 0.26, 1.05, 0.26, C.gold) -- a lost key
	a:box(2.32, 2.98, 1.15, 0.4, 0.26, 0.24, C.gold)
	a:cylZ(2.05, 4.05, 1.15, 1, 0.26, C.gold)
	a:cylZ(2.05, 4.05, 1.15, 0.46, 0.36, D)
end)

---------------------------------------------------------------- 4. OWL, antiques. Strict, but kind
figure("owl", function(limb)
	local M, D, LT = c(160, 104, 64), c(104, 64, 48), c(252, 234, 200)
	local T, TD = C.teal, shade(C.teal, 0.72)
	local b = limb("Body", 0, 0, 0)
	for _, q in SIDES do
		b:box(q * 0.75, 0, 0.3, 1.1, 0.4, 1.9, C.orange)
		b:box(q * 0.75, 0.35, 0, 1.2, 0.8, 1.4, D)
		b:part(CF(q * 0.82, 3.2, 1.06) * rz(q * -8), 0.42, 2.4, 0.24, TD) -- lapels
		b:part(CF(q * 0.78, 4.12, 1.24) * rz(q * 10), 1.05, 0.85, 0.36, C.orange) -- bow tie
	end
	b:box(0, 1, 0, 2.8, 0.8, 1.8, M)
	b:box(0, 1.62, 0, 3, 3, 2, T, "Plain")
	b:box(0, 1.6, 0.95, 1.5, 2.88, 0.24, LT)
	for i = 0, 1 do b:box(0, 2 + i * 0.8, 1.08, 0.36, 0.36, 0.2, C.gold) end
	b:box(0, 3.85, 1.3, 0.5, 0.6, 0.42, shade(C.orange, 0.78))
	b:box(0, 0.7, -1.15, 1.6, 1.2, 0.4, D)
	local h = limb("Head", 0, 4.6, 0)
	h:box(0, 4.65, -0.4, 4, 3, 2, M, "Plain")
	h:box(0, 4.9, 0.72, 3.6, 2.45, 0.36, LT)
	for _, q in SIDES do
		h:cylZ(q * 0.98, 6.2, 0.95, 1.92, 0.24, C.gold)
		h:cylZ(q * 0.98, 6.2, 1, 1.54, 0.24, WHITE)
		h:part(CF(q * 1.15, 7.4, 0.98) * rz(q * -9), 1.45, 0.32, 0.44, D) -- eyebrows
		h:wedge(q * 1.5, 7.6, -0.4, 0.9, 1.4, 1, q < 0 and 90 or -90, D)
	end
	h:eyes(0.92, 5.7, 1.1, 0.74, 1.02)
	h:wedge(0, 5.3, 1.25, 0.7, 0.62, 0.7, 0, C.orange) -- beak, a little open
	h:box(0, 5, 1.08, 0.5, 0.26, 0.46, shade(C.orange, 0.78))
	local p = h:at(CF(1.98, 8.5, 0.14) * rz(-12)) -- the price tag is still on his ear
	p:box(0, -0.3, 0, 0.1, 0.6, 0.1, WHITE)
	p:box(0, -1.15, 0.05, 0.66, 0.92, 0.12, C.yellow)
	p:box(0, -0.52, 0.1, 0.2, 0.18, 0.14, INK)
	for _, q in SIDES do
		local a = limb(q < 0 and "ArmL" or "ArmR", q * 2.05, 3.9, 0)
		a:box(q * 2.05, 2.3, 0, 1, 2, 2, M, "Plain")
		a:box(q * 2.05, 1.7, 0, 0.9, 0.65, 1.5, D)
		a:box(q * 2.05, 1.2, 0, 0.8, 0.55, 0.85, shade(D, 0.8))
		if q > 0 then -- old vase
			local B = c(52, 120, 240)
			a:box(2.05, 2.35, 1.2, 0.9, 0.5, 0.7, D)
			a:cyl(2.05, 2.8, 1.02, 0.6, 0.2, B)
			a:cyl(2.05, 2.98, 1.02, 1.1, 0.76, B)
			a:cyl(2.05, 3.2, 1.02, 1.16, 0.28, WHITE)
			a:cyl(2.05, 3.7, 1.02, 0.5, 0.42, WHITE)
			a:cyl(2.05, 4.08, 1.02, 0.8, 0.2, B)
		end
	end
end)

---------------------------------------------------------------- 5. PENGUIN, snacks. Deadpan
figure("penguin", function(limb)
	local M, R, RD = c(48, 54, 100), C.red, C.curtainDark
	local b = limb("Body", 0, 0, 0)
	for _, q in SIDES do b:box(q * 0.8, 0, 0.35, 1.3, 0.62, 2.2, C.orange) end
	b:box(0, 0.56, 0, 3, 4, 2, M, "Plain")
	b:box(0, 0.7, 0.98, 2.4, 3.7, 0.24, WHITE)
	b:box(0, 0.9, 1.15, 2.8, 1.75, 0.26, R) -- apron
	b:box(0, 2.6, 1.15, 1.7, 1.2, 0.24, R)
	b:box(0, 1.35, 1.28, 1.4, 0.7, 0.16, WHITE)
	b:box(0, 2.4, 0, 3.16, 0.35, 2.32, RD)
	b:box(0, 0.6, -1.15, 1.1, 0.7, 0.5, M)
	local h = limb("Head", 0, 4.6, 0)
	h:box(0, 4.6, -0.4, 4, 3, 2, M, "Plain")
	h:box(0, 4.75, 0.72, 3.8, 2.7, 0.36, M)
	h:box(0, 4.85, 0.85, 3.3, 1.5, 0.24, WHITE)
	for _, q in SIDES do
		h:box(q * 0.95, 6.2, 0.84, 1.42, 1, 0.24, WHITE)
		h:brow(q * 1, 7, 0.94, 0.86, 7, M) -- nothing surprises him
		h:box(q * 1.32, 5.05, 0.95, 0.56, 0.36, 0.16, C.pink)
	end
	h:eyes(0.98, 5.66, 0.95, 0.74, 1.04)
	h:box(0, 5.7, 1.25, 1.05, 0.36, 0.7, C.orange)
	h:box(0, 5.48, 1.15, 0.85, 0.26, 0.5, shade(C.orange, 0.78))
	local m = h:at(CF(0, 5.16, 1.24) * rz(-9)) -- the moustache is only stuck on
	for _, q in SIDES do
		m:part(CF(q * 0.5, 0, 0) * rz(q * -15), 1.12, 0.44, 0.34, INK)
		m:part(CF(q * 1.12, 0.06, 0) * rz(q * -28), 0.36, 0.6, 0.24, INK)
	end
	-- paper hat
	local p = h:at(CF(0, 7.5, -0.3) * rz(5))
	p:box(0, 0, 0, 3.4, 0.62, 2, WHITE)
	p:box(0, 0.16, 0, 3.46, 0.26, 2.06, R)
	p:wedge(0, 0.6, 0.45, 3, 0.95, 0.9, 0, R)
	p:wedge(0, 0.6, -0.45, 3, 0.95, 0.9, 180, R)
	p:wedge(0, 0.58, 0.47, 0.9, 1, 0.96, 0, WHITE)
	local a = limb("ArmL", -2, 4, 0)
	local f = a:at(CF(-2, 4, 0) * rz(-8))
	f:box(0, -1.6, 0, 1, 2, 1, M, "Plain")
	f:box(0, -2.4, 0, 0.8, 0.85, 0.84, M)
	a = limb("ArmR", 2, 4, 0)
	a:box(2.05, 2.4, 0, 1, 2, 1, M, "Plain")
	a:box(2.05, 2.1, 0.95, 0.84, 0.84, 1.1, M)
	a:cyl(2.05, 2.85, 1.08, 0.5, 0.32, C.wood) -- ice cream
	a:cyl(2.05, 3.1, 1.08, 0.76, 0.36, C.woodLight)
	a:ball(2.05, 3.72, 1.08, 1, C.pink)
	a:ball(2.05, 4.2, 1.08, 0.74, C.cream)
end)

---------------------------------------------------------------- 6. FOX, gadgets. Cool
figure("fox", function(limb)
	local F, D, Y, YD = c(244, 112, 38), c(96, 52, 48), C.yellow, shade(C.yellow, 0.78)
	local CY = c(40, 206, 236)
	local b = limb("Body", 0, 0, 0)
	for _, q in SIDES do
		b:box(q * 0.8, 0, 0.3, 1.2, 0.6, 2, CY)
		b:box(q * 0.8, 0.55, 0, 1.14, 0.9, 1.54, NAVY)
		b:box(q * 0.5, 3.3, 1.05, 0.18, 0.8, 0.2, WHITE)
	end
	b:box(0, 1.4, 0, 3, 3, 2, Y, "Plain")
	b:box(0, 1.7, 1.05, 2, 0.95, 0.26, YD)
	b:box(0, 4.05, 0, 3.06, 0.55, 2.3, YD)
	local t = limb("Tail", 0, 1.6, -1)
	t:box(0.2, 1.65, -1.1, 2, 2, 1, F, "Plain")
	t:box(0.35, 3.65, -1.14, 1.7, 0.5, 0.86, WHITE)
	t:box(0.5, 4.1, -1.18, 0.9, 0.4, 0.7, WHITE)
	local h = limb("Head", 0, 4.6, 0)
	h:box(0, 5.6, -0.4, 4, 2, 2, F, "Plain")
	h:box(0, 4.65, -0.4, 3, 1, 2, WHITE, "Plain")
	h:box(0, 5.7, 0.72, 3.8, 1.8, 0.36, F)
	h:box(0, 4.75, 0.7, 2.8, 1.1, 0.4, WHITE)
	for _, q in SIDES do
		h:box(q * 1.4, 5.1, 0.76, 1.24, 0.85, 0.42, WHITE)
		h:wedge(q * 1.35, 7.55, -0.4, 0.7, 1.7, 1.3, q < 0 and 90 or -90, F)
		h:wedge(q * 1.45, 7.55, -0.02, 0.2, 1.2, 0.9, q < 0 and 90 or -90, D)
		h:cylX(q * 2.32, 6.2, -0.3, 1.8, 0.6, CY)
		h:cylZ(q * 0.62, 7.86, 0.75, 1.12, 0.4, NAVY) -- goggles
		h:cylZ(q * 0.62, 7.86, 0.9, 0.8, 0.3, C.pink)
	end
	h:brow(-1.08, 7.02, 0.9, 0.95, 0, D) -- one eyebrow flat, one up
	h:brow(1.14, 7.2, 0.9, 0.95, 14, D)
	h:box(0, 7.6, 0.25, 4.4, 0.4, 0.6, CY)
	h:eyes(1.1, 5.72, 0.9, 0.74, 1.06)
	h:box(0, 4.95, 1.15, 1.5, 0.66, 0.7, WHITE)
	h:box(0, 5.52, 1.1, 1.1, 0.4, 0.7, F)
	h:box(0, 5.54, 1.45, 0.62, 0.42, 0.3, INK)
	h:grin(0.06, 5.12, 1.48, 0.6, { 1 })
	h:box(2.45, 7, -0.3, 0.14, 1.4, 0.14, NAVY)
	h:ball(2.45, 8.5, -0.3, 0.42, C.red)
	local a = limb("ArmL", -2.05, 4, 0)
	a:box(-2.05, 2.4, 0, 1, 2, 1, Y, "Plain")
	a:box(-2.05, 1.75, 0, 1.12, 0.7, 1.12, D)
	a = limb("ArmR", 2.05, 4, 0)
	a:box(2.05, 2.4, 0, 1, 2, 1, Y, "Plain")
	a:box(2.05, 2.15, 0.95, 0.94, 0.9, 1.1, D)
	a:box(2.05, 2.85, 1.15, 1.1, 1.5, 0.5, NAVY)
	a:cylZ(2.05, 3.45, 1.42, 0.6, 0.2, CY, "Neon")
	a:box(2.05, 3.92, 1.4, 0.8, 0.26, 0.1, C.yellow)
end)

---------------------------------------------------------------- 7. ROOSTER, host of the auction. Proud
figure("rooster", function(limb)
	local P, PD, G, GD = C.royal, C.royalDark, C.gold, C.goldDark
	local R, Y = c(250, 72, 60), c(255, 184, 36)
	local b = limb("Body", 0, 0, 0)
	for _, q in SIDES do
		for i = -1, 1 do b:part(CF(q * 1, 0.24, 0.1) * ry(i * 20) * CF(0, 0, 0.9), 0.5, 0.46 + i * 0.02, 1.9, Y) end
		b:box(q * 1, 0.3, 0, 0.6, 1.4, 0.6, Y)
		b:box(q * 0.95, 1.5, 0, 1.7, 1.3, 2.16, WHITE)
		b:box(q * 0.95, 1, -1.5, 1.75, 3.2, 0.5, P) -- coat tails
		b:box(q * 0.95, 0.95, -1.5, 1.82, 0.36, 0.58, G)
		b:part(CF(q * 1.18, 4.9, 1.56) * rz(q * -10), 0.7, 2.8, 0.36, PD) -- lapels
		for i = 0, 1 do b:box(q * 1.72, 3.75 + i * 0.95, 1.5, 0.42, 0.42, 0.3, G) end
		b:part(CF(q * 1.25, 5.85, 1.96) * rz(q * 7), 1.65, 1.45, 0.5, G) -- bow tie
		b:part(CF(q * 0.7, 5.85, 2.02), 0.7, 0.95, 0.52, GD)
	end
	b:box(0, 2.6, 0, 3, 1, 2, PD, "Plain")
	b:box(0, 3.5, 0, 4, 3, 3, P, "Plain", { shadow = true })
	b:box(0, 2.9, 1.3, 1.9, 3.5, 0.7, WHITE)
	b:box(0, 3.4, 1.5, 1.5, 2, 0.6, WHITE)
	b:box(0, 5.4, 2.1, 0.62, 0.9, 0.56, G)
	local t = limb("Tail", 0, 4.6, -1.5)
	for i, q in { { -78, C.teal, 3.3 }, { -53, C.blue, 3.7 }, { -29, C.pink, 4.1 }, { 0, C.red, 3.4 }, { 29, C.orange, 4.1 }, { 53, C.yellow, 3.7 }, { 78, C.green, 3.3 } } do
		local f = t:at(CF(0, 4.6, -1.86 - i % 2 * 0.36 - i * 0.06) * rx(-7) * rz(-q[1]))
		f:box(0, 0.5, 0, 1.15, q[3], 0.45, q[2])
		f:at(CF(0, q[3] + 0.3, 0) * rz(q[1] < 0 and 36 or q[1] > 0 and -36 or 0)):box(0, -0.1, 0, 0.94, 2, 0.34, q[2])
	end
	local h = limb("Head", 0, 6.5, 0)
	h:box(0, 6.4, 0, 3.6, 0.5, 3.1, C.cream)
	h:box(0, 6.8, -0.1, 4, 3, 3, WHITE, "Plain", { shadow = true })
	h:box(0, 6.95, 1.5, 3.8, 2.7, 0.36, WHITE)
	h:eyes(1.18, 7.9, 1.68, 0.86, 1.3)
	h:wedge(0, 7.7, 2.35, 1.5, 0.9, 1.5, 0, Y) -- open beak: he loves to talk
	h:box(0, 7.42, 1.95, 1.2, 0.34, 0.7, c(150, 30, 52))
	h:box(0, 7.12, 2.1, 1.15, 0.36, 1.05, shade(Y, 0.8))
	for _, q in SIDES do
		h:box(q * 0.4, 6.4, 1.95, 0.7, 0.9, 0.42, R) -- wattles
		h:box(q * 1.5, 7.25, 1.66, 0.7, 0.5, 0.16, R)
		h:part(CF(q * 0.98, 9.54, 1.78) * rz(q * 12), 0.66, 0.24, 0.24, INK) -- high arched eyebrows
		h:part(CF(q * 1.5, 9.5, 1.78) * rz(q * -30), 0.6, 0.24, 0.34, INK)
	end
	for _, q in { { -1.3, 1.35, 0.6, 16 }, { -0.45, 1.95, 0, 4 }, { 0.4, 1.6, -0.6, -8 } } do h:at(CF(q[1], 9.55, q[3]) * rz(q[4])):box(0, 0, 0, 0.8, q[2], 1.4, R) end
	local k = h:at(CF(1.35, 9.72, 0.3) * rz(-17))
	k:cyl(0, 0, 0, 2.3, 0.24, PD)
	k:cyl(0, 0.24, 0, 1.5, 1.4, P)
	k:cyl(0, 0.3, 0, 1.6, 0.42, G)
	local a = limb("ArmL", -2.7, 5.9, 0)
	a:box(-2.7, 3.35, 0, 1, 3, 2, P, "Plain")
	a:box(-2.7, 2.95, 0, 1.2, 0.5, 2.2, G)
	for i = -1, 1 do a:box(-2.7, 1.9 + math.abs(i) * 0.25, i * 0.66, 0.8, 1.1, 0.6, WHITE) end
	a = limb("ArmR", 2.7, 5.9, 0)
	a:box(2.7, 4.35, 0, 1, 2, 2, P, "Plain")
	a:box(2.7, 3.5, 0.35, 1.1, 1.1, 2.4, P)
	a:box(2.7, 3.42, 1.45, 1.26, 1.26, 0.4, G)
	a:box(2.75, 3.5, 2, 0.95, 1.05, 0.9, WHITE)
	local g = a:at(CF(2.85, 3.4, 2.05) * rz(-12)) -- gavel
	g:box(0, -0.4, 0, 0.4, 3.2, 0.4, C.woodLight)
	g:cylX(0, 3.2, 0, 1.4, 2.3, C.wood)
	for _, q in SIDES do g:cylX(q * 0.8, 3.2, 0, 1.52, 0.3, G) end
end)

---------------------------------------------------------------- 8. CHAMELEON, style shop. Dreamy
-- every skin part carries Skin = its shade, so the game can recolour it
figure("chameleon", function(limb)
	local T, A = {}, {}
	for _, k in { 0.8, 1, 1.2 } do T[k], A[k] = shade(C.teal, k), { attr = { Skin = k } } end
	local b = limb("Body", 0, 0, 0)
	for _, q in SIDES do b:box(q * 0.85, 0, 0.3, 1.25, 0.74, 2.1, T[0.8], nil, A[0.8]) end
	b:box(0, 0.7, 0, 3, 4, 2, T[1], "Plain", A[1])
	b:box(0, 1, 1.05, 2.7, 2.2, 0.26, WHITE) -- apron
	b:box(0, 3.1, 1.05, 1.8, 1.3, 0.24, WHITE)
	for i, q in { { -0.85, 1.35, 0.62 }, { 0.62, 2.2, 0.58 }, { -0.35, 3.35, 0.52 }, { 0.8, 1.25, 0.46 } } do
		b:box(q[1], q[2], 1.16, q[3], q[3] * 1.1, 0.14, ({ C.yellow, C.pink, C.blue, C.orange })[i])
	end
	-- the tail climbs up behind the back and curls next to the crest
	local t = limb("Tail", 0, 1.6, -1.1):at(CF(0, 0, -1.35))
	local pts = { V(0, 1.2), V(-0.4, 3), V(0.02, 5.2), V(0.42, 7.2) }
	for i, r in { 1.08, 1.02, 0.94, 0.84, 0.7, 0.5, 0.26 } do
		local a = math.rad(230 - i * 58)
		table.insert(pts, V(1.62 + math.cos(a) * r, 8.05 + math.sin(a) * r))
	end
	for i = 2, #pts do
		local p, q = pts[i - 1], pts[i]
		local d, w, k = q - p, i < 5 and 1.16 - i * 0.12 or 0.64 - i * 0.025, i % 2 == 0 and 0.8 or 1.2
		t:part(CF((p.X + q.X) / 2, (p.Y + q.Y) / 2, 0) * rz(math.deg(math.atan2(d.Y, d.X))), d.Magnitude + w * 0.5, w, 0.56 - i % 2 * 0.12, T[k], nil, A[k])
	end
	local h = limb("Head", 0, 4.6, 0)
	h:box(0, 4.75, -0.05, 3, 2, 2, T[1], "Plain", A[1])
	h:box(0, 4.68, 0.95, 1.9, 1.1, 1.2, T[1.2], nil, A[1.2]) -- snout
	h:wedge(0, 5.72, 1.1, 1.7, 0.95, 0.9, 0, T[1], nil, A[1])
	h:grin(0, 4.92, 1.55, 0.8, SIDES)
	h:box(0, 6.7, 0, 0.86, 1.9, 1.7, T[1.2], nil, A[1.2]) -- crest
	h:wedge(0, 8.55, 0, 0.8, 0.7, 1.6, 0, T[1.2], nil, A[1.2])
	for _, q in SIDES do
		h:wedge(q * 0.94, 6.72, 0, 1.5, 1.5, 1.08, q < 0 and -90 or 90, T[0.8], nil, A[0.8])
		h:ball(q * 1.62, 6.1, 0.4, 1.9, T[0.8], nil, A[0.8])
		h:cylZ(q * 1.68, 6.12, 1.2, 1.3, 0.3, WHITE)
		h:part(CF(q * 1.7, 6.76, 1.24) * rz(q * -8), 1.4, 0.4, 0.5, T[1.2], nil, A[1.2])
	end
	h:eyes(1.68, 5.6, 1.32, 0.7, 0.98)
	local p = h:at(CF(-1.15, 7.7, 0.1) * rz(30)) -- beret
	p:cyl(0, 0, 0, 2, 0.5, NAVY)
	p:cyl(0, 0.45, 0, 0.3, 0.34, NAVY)
	local a = limb("ArmL", -2.05, 4, 0)
	a:box(-2.05, 2.4, 0, 1, 2, 1, T[1], "Plain", A[1])
	a:box(-2.05, 1.75, 0, 1.1, 0.7, 1.1, T[1.2], nil, A[1.2])
	a = limb("ArmR", 2.05, 4, 0)
	a:box(2.05, 2.4, 0, 1, 2, 1, T[1], "Plain", A[1])
	a:box(2.05, 2.2, 0.95, 0.94, 0.9, 1.1, T[1.2], nil, A[1.2])
	local r = a:at(CF(2.05, 2.66, 1.24) * rz(-8)) -- paintbrush, the tip dipped in pink
	r:box(0, -1.4, 0, 0.3, 2.4, 0.3, NAVY)
	r:box(0, 0.92, 0, 0.5, 0.4, 0.46, C.gold)
	r:box(0, 1.28, 0, 0.72, 0.6, 0.38, C.cream)
	r:part(CF(0, 1.92, 0) * rz(45), 0.52, 0.52, 0.5, C.pink)
end)

---------------------------------------------------------------- showroom: all eight in a row, 8 studs apart
function Folk.build(parent, origin)
	local b = Kit.new("Folk", parent, origin)
	b:box(0, -1, 0, 80, 1, 40, C.plaza, "Plaza")
	for i, name in Folk.names do Folk[name](b, CF((i - 4.5) * 8, 0, 0)) end
	return b
end

return Folk
