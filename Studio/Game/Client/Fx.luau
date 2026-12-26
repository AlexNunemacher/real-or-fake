--[[
	REAL OR FAKE - what happens round an item when it is revealed: bought looks (Config.OFFERS, wear = "fx"). They never show what is real, they come after the stamp.

	Fx.play("stars", position, size)      in the world, for everybody. size = 1 on the stage. Every device plays it by itself
	Fx.screen(root, "stars", at)          a small one on my own screen, when my own stamp comes down. at = UDim2 of its middle
	Fx.names                              { stars = true, thunder = true, fireworks = true }

	Soft for the eyes: no flash is bright, never more than two in one second.
]]
local Lighting, Debris = game:GetService("Lighting"), game:GetService("Debris")
local Ui = require(script.Parent.Ui)
local Fx = { names = {} }
local V = Vector3.new
local rnd = Random.new()
local COLORS = { "yellow", "pink", "blue", "real", "orange" }

local function point(at, long) -- an invisible place in the world, it goes away by itself
	local p = Ui.make("Part", workspace, { Name = "Fx", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Transparency = 1, Size = V(1, 1, 1), CFrame = CFrame.new(at) })
	Debris:AddItem(p, long)
	return p
end
local function rain(p, picture, o) -- one kind of particle
	local e = Ui.make("ParticleEmitter", p, { Enabled = false, Texture = picture, Color = ColorSequence.new(o.color or Color3.new(1, 1, 1)), LightInfluence = 0, LightEmission = o.glow or 0,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, o.size * 0.3), NumberSequenceKeypoint.new(0.12, o.size), NumberSequenceKeypoint.new(1, o.size * (o.last or 0.6)) }),
		Speed = NumberRange.new(o.speed[1], o.speed[2]), SpreadAngle = Vector2.new(o.wide or 180, o.wide or 180), Acceleration = V(0, -(o.fall or 0), 0), Drag = o.drag or 0,
		Lifetime = NumberRange.new(o.life[1], o.life[2]), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-120, 120),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.75, 0), NumberSequenceKeypoint.new(1, 1) }) })
	if o.box then e.Shape, e.EmissionDirection = Enum.ParticleEmitterShape.Box, Enum.NormalId.Bottom end
	return e
end
local function emit(e, n) task.delay(0.03, function() if e.Parent then e:Emit(n) end end) end -- in the moment when it is made it does not listen yet
local function flash(k) -- the whole picture becomes a little lighter for a moment
	local c = Ui.make("ColorCorrectionEffect", Lighting, { Name = "FxFlash", Brightness = 0.1 * k, Contrast = 0.05 })
	Ui.tween(c, 0.4, { Brightness = 0, Contrast = 0 })
	Debris:AddItem(c, 0.5)
end

local play = {}
function play.stars(at, k) -- a shower of stars, and some that jump out of the item
	local high, low = point(at + V(0, 13 * k, 0), 6), point(at, 6)
	high.Size = V(17 * k, 1, 9 * k)
	local e = rain(high, Ui.ICONS.star, { box = true, size = 1.7 * k, last = 0.9, speed = { 9 * k, 14 * k }, wide = 8, fall = 6, life = { 1.5, 2 } })
	emit(rain(low, Ui.ICONS.star, { size = 1.5 * k, speed = { 14 * k, 24 * k }, fall = 26, drag = 1, life = { 1, 1.6 } }), 16)
	for i = 0, 8 do task.delay(i * 0.22, emit, e, 6) end
	Ui.sound("find", { at = at })
	task.delay(0.5, Ui.sound, "sparkle", { at = at })
end
function play.thunder(at, k) -- lightning strikes three times beside the item
	local function bolt(to, from)
		local folder = Ui.make("Folder", workspace, { Name = "Fx" })
		Debris:AddItem(folder, 0.5)
		local a, n = from, 6
		for i = 1, n do
			local b = from:Lerp(to, i / n)
			if i < n then b += V(rnd:NextNumber(-2, 2), rnd:NextNumber(-0.6, 0.6), rnd:NextNumber(-1, 1)) * k end
			for _, q in { { 1, "yellow", 0.6 }, { 0.36, "white", 0 } } do -- a soft yellow light round a white core
				local p = Ui.make("Part", folder, { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = Ui.color(q[2]), Transparency = q[3],
					Size = V(q[1] * k, q[1] * k, (b - a).Magnitude + q[1] * k * 0.5), CFrame = CFrame.lookAt((a + b) / 2, b) })
				Ui.tween(p, 0.42, { Transparency = 1, Size = V(0.05, 0.05, p.Size.Z) }, "Quad", "In")
			end
			a = b
		end
		local p = point(to, 3)
		emit(rain(p, Ui.PICTURES.stud, { color = Ui.color("yellow"), glow = 0.6, size = 0.6 * k, speed = { 16 * k, 30 * k }, fall = 40, life = { 0.4, 0.8 } }), 18)
	end
	for i, x in { -4.6, 4.6, 0 } do
		task.delay((i - 1) * 0.55, function()
			local to = at + V(x, x == 0 and 1.5 or -3, x == 0 and -2.5 or 1) * k
			bolt(to, to + V(rnd:NextNumber(-5, 5), 24, -2) * k)
			flash(k)
			Ui.sound("thunder", { at = to })
		end)
	end
end
function play.fireworks(at, k) -- five rockets go up behind the item
	for i, x in { -9, 9, -4, 5, 0 } do
		task.delay((i - 1) * 0.38, function()
			local color = Ui.color(COLORS[i])
			local from, to = at + V(x * 0.7, -5, -3) * k, at + V(x, 9 + i % 3 * 2.4, -4) * k
			local p = Ui.make("Part", workspace, { Name = "Fx", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon, Color = color, Size = V(0.5, 1.4, 0.5) * k, CFrame = CFrame.new(from) })
			Debris:AddItem(p, 4)
			local tail = rain(p, Ui.PICTURES.stud, { color = Ui.color("yellow"), glow = 0.5, size = 0.45 * k, speed = { 1, 3 }, fall = 10, life = { 0.25, 0.5 } })
			tail.Rate, tail.Enabled = 60, true
			Ui.sound("rocket", { at = from })
			Ui.tween(p, 0.5, { CFrame = CFrame.new(to) }, "Quad").Completed:Wait()
			if not p.Parent then return end
			tail.Enabled, p.Transparency = false, 1
			emit(rain(p, Ui.PICTURES.stud, { color = color, glow = 0.45, size = 1 * k, last = 0.3, speed = { 22 * k, 26 * k }, fall = 14, drag = 2.4, life = { 0.9, 1.3 } }), 38)
			emit(rain(p, Ui.PICTURES.stud, { color = Ui.color("white"), glow = 0.7, size = 0.6 * k, speed = { 6 * k, 12 * k }, fall = 8, drag = 2, life = { 0.5, 0.8 } }), 12)
			Ui.sound("bang", { at = to })
		end)
	end
end
for id in play do Fx.names[id] = true end

function Fx.play(id, at, size) if play[id] then play[id](at, size or 1) end end

local SMALL = { stars = { "star", 12, 230, "sparkle" }, thunder = { "bolt", 7, 260, "thunder" }, fireworks = { "spark", 14, 250, "bang" } } -- icon, how many, how far (units), sound
function Fx.screen(root, id, at)
	local q = SMALL[id]
	if not q then return end
	if Ui.calm() then Ui.sound(q[4]) return end
	for i = 1, q[2] do
		local a = (i + rnd:NextNumber(-0.3, 0.3)) / q[2] * math.pi * 2
		local far = q[3] * rnd:NextNumber(0.65, 1)
		local x = Ui.icon(root, q[1], { at = at, pin = { 0.5, 0.5 }, box = { 26, 26 }, z = 7 })
		x.Rotation = rnd:NextNumber(-40, 40)
		local size = rnd:NextNumber(44, 66)
		Ui.tween(x, 0.55, { Position = at + UDim2.fromOffset(math.cos(a) * far, math.sin(a) * far * 0.62), Size = UDim2.fromOffset(size, size), Rotation = x.Rotation * 2 }, "Quad").Completed:Once(function()
			Ui.tween(x, 0.35, { ImageTransparency = 1, Position = x.Position + UDim2.fromOffset(0, 46) }, "Quad", "In").Completed:Once(function() x:Destroy() end)
		end)
	end
	Ui.sound(q[4])
end

return Fx
