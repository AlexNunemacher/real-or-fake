--[[
	REAL OR FAKE - even the moon is a fake: a studded disc on two ropes, with a price tag.
	Moon.build(parent)   at its night place in the north-east sky, seen from the spawn, the square and the auction yard
	It only shows at night. In Studio Light.apply("Night") shows it, in the game MarketLife lowers it on its ropes when the auction opens.
	Tag: FakeMoon (the whole model). Attribute T on every part = its transparency while it shows.
]]
local CollectionService = game:GetService("CollectionService")
local Kit = require(script.Parent.Kit)
local C, shade = Kit.C, Kit.shade
local Moon = {}
local V, CF = Vector3.new, CFrame.new
local DECO = { solid = false, shadow = false }
local FACE, EDGE, HOLE, HOLE2 = Color3.fromRGB(255, 246, 214), Color3.fromRGB(206, 166, 128), Color3.fromRGB(198, 164, 118), Color3.fromRGB(164, 130, 96)
local ROPE = Color3.fromRGB(240, 204, 150)
local U = 4 -- studs per pixel
Moon.AT = V(186, 152, -236)

function Moon.build(parent)
	local at = Moon.AT
	local b = Kit.new("Fake moon", parent, CFrame.lookAt(at, V(0, at.Y, 10)) * CFrame.Angles(0, math.pi, 0)) -- the front looks at the square
	-- soft glow behind it
	b:cylZ(0, 0, -4, 71, 0.5, FACE, "Neon", { solid = false, shadow = false, t = 0.88 })
	b:cylZ(0, 0, -5, 82, 0.5, FACE, "Neon", { solid = false, shadow = false, t = 0.94 })
	-- a glowing veil in front: the moon shines on every phone and the studs still show through
	b:cylZ(0, 0, 4.7, 59, 0.3, Color3.fromRGB(206, 170, 88), "Neon", { solid = false, shadow = false, t = 0.8 })
	-- the disc, one box per row, with a darker edge on the lower right
	for i = -7, 7 do
		local half = math.floor(math.sqrt(7.5 * 7.5 - i * i) + 0.3)
		local dark = i > 4 and 1 or i > -2 and 2 or 3
		if i < -5 then dark = 2 * half - 1 end
		local x0, x1, xm = -(half + 0.5) * U, (half + 0.5) * U, (half + 0.5 - dark) * U
		local y0 = i * U - U / 2
		b:span(x0, y0, -3, xm, y0 + U, 3, FACE, "PlainBig", DECO)
		b:span(xm, y0, -3, x1, y0 + U, 2.6, EDGE, "PlainBig", DECO)
	end
	-- craters: { middle x, middle y, size } in pixels
	for _, q in { { -3, 2, 3 }, { 2, 4, 2 }, { 1.5, -1, 2 }, { -2, -4, 2 } } do
		local x, y, s = q[1] * U, q[2] * U, q[3] * U
		b:box(x, y - s / 2, 3, s, s, 1, HOLE, "PlainBig", DECO)
		if q[3] > 2 then b:box(x, y - s / 2 + U, 3, s + 2 * U, U, 0.8, HOLE, "PlainBig", DECO) end
		b:box(x, y + s / 2 - 1.5, 3, s, 1.5, 1.4, HOLE2, "Smooth", DECO) -- shadow under the upper rim
	end
	-- two ropes that go up and up
	for _, s in { -1, 1 } do
		b:box(s * 14, 22, 1, 1.6, 330, 1.6, ROPE, "Smooth", DECO)
		b:box(s * 14, 19.7, 2.2, 5, 5, 4, C.gold, "Plain", DECO)
		b:box(s * 14, 24.7, 1.2, 3, 4, 3, shade(ROPE, 0.8), "Smooth", DECO)
	end
	-- the price tag
	local t = b:sub("Tag", CF(20, -20, 5.8) * CFrame.Angles(0, 0, math.rad(-12)))
	t:box(0, -10, 0, 0.8, 12, 0.6, ROPE, "Smooth", DECO)
	t:box(0, -24, 0, 24, 15, 1, C.yellow, "Smooth", DECO)
	t:box(0, -24.8, -0.3, 25.6, 16.6, 0.8, C.ink, "Smooth", DECO)
	t:cylZ(0, -10.8, 0.4, 2, 0.6, C.ink, "Smooth", DECO)
	t:text(CF(0, -16.8, 0.6), 22, 12, "$5", { color = C.ink, stroke = false, dist = 900, pps = 8 })
	for _, d in b.model:GetDescendants() do if d:IsA("BasePart") then d:SetAttribute("T", d.Transparency) end end
	CollectionService:AddTag(b.model, "FakeMoon")
	return b
end

return Moon
