--[[
	REAL OR FAKE - glowing floor arrows that lead everyone to the auction when the bell rings
	Arrows.build(parent)
	Each path is one Beam (tag "BellArrow", off by default). MarketLife switches them on and off.
	Attribute Wide = width while it shows. The picture is Art/Bell Arrow.png, its top points along the path.
]]
local Kit = require(script.Parent.Kit)
local Layout = require(script.Parent.Layout)
local CollectionService = game:GetService("CollectionService")
local Arrows = {}
local PICTURE = "rbxassetid://114807149252453"
local WIDE, STEP, Y = 5, 5, 0.75 -- studs: width of a path, one arrow every STEP, height above the ground

-- from and to = { x, z, heading in degrees }, heading 0 = north, 90 = east.  bend = how far the curve handles reach
local X = Layout.LANE
local PATHS = {
	{ { 0, 107, 0 }, { 0, 52, 0 } },
	{ { 0, -8, 0 }, { 0, -53, 0 } },
	{ { -X, 98, 0 }, { -X, -62, 0 } },
	{ { X, 98, 0 }, { X, -62, 0 } },
	{ { -X, -62, 0 }, { -40, -93, 50 }, bend = 14 },
	{ { X, -62, 0 }, { 40, -93, -50 }, bend = 14 },
}

function Arrows.build(parent)
	local b = Kit.new("Bell arrows", parent)
	local function stake(q)
		local a = math.rad(q[3])
		local ahead = Vector3.new(math.sin(a), 0, -math.cos(a))
		local p = b:box(q[1], Y - 0.1, q[2], 0.2, 0.2, 0.2, Kit.C.white, "Smooth", { solid = false, shadow = false, t = 1, name = "Stake" })
		local at = Instance.new("Attachment")
		at.Parent = p
		at.WorldCFrame = CFrame.fromMatrix(p.Position, -ahead, ahead:Cross(Vector3.yAxis), Vector3.yAxis) -- X runs back along the path, Z points up: the beam lies flat
		return at
	end
	for i, q in PATHS do
		local beam = Instance.new("Beam")
		beam.Name = "Path " .. i
		beam.Attachment1, beam.Attachment0 = stake(q[1]), stake(q[2]) -- the top of the picture lies at Attachment0, so that is the end of the path
		beam.CurveSize0, beam.CurveSize1 = q.bend or 0, q.bend or 0
		beam.Segments = q.bend and 14 or 1
		beam.Texture = PICTURE
		beam.TextureMode = Enum.TextureMode.Static
		beam.TextureLength = STEP
		beam.TextureSpeed = -1.1 -- minus = towards the end of the path
		beam.Width0, beam.Width1 = WIDE, WIDE
		beam.FaceCamera = false
		beam.LightEmission, beam.LightInfluence = 0.1, 0
		beam.Transparency = NumberSequence.new(0)
		beam.Enabled = false
		beam:SetAttribute("Wide", WIDE)
		CollectionService:AddTag(beam, "BellArrow")
		beam.Parent = b.model
	end
	return b
end

return Arrows
