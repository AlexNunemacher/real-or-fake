--[[
	REAL OR FAKE - shows a new player where to go and what to press. Only on this device.

	Arrow.world(marker or nil, up)       a big arrow hops over this marker, and small arrows on the ground lead to the place in front of it, round the corners. up = how high over the marker
	Arrow.ui(guiObject or nil, side, ring)      a hand points at this button and a yellow frame breathes round it. side = "below", "above", "left", "right", or nothing: where the most room is
	                                     side = "over": no button but a place. The hand slides over it from left to right, again and again, without a frame: turn this thing!
	                                     ring = the frame goes round this one instead, and the hand stands beside it: a row with several buttons
	Only Coach calls this.
]]
local PathfindingService = game:GetService("PathfindingService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Ui = require(script.Parent.Ui)
local Arrow = {}
local PICTURE = "rbxassetid://114807149252453" -- the same arrows as on the way to the auction, our own picture
local WIDE, STEP, NEAR = 3, 3, 14 -- studs: width of the path, one arrow every STEP, so close nobody needs a path any more
local MOST = 16 -- pieces of path
local FRONT = 4 -- studs: he stands so far in front of a table or a shelf. To the thing on top of it there is no way

---------------------------------------------------------------- in the world
local place, goal, run = nil, nil, 0

local function big(folder) -- the hopping arrow, made of studded blocks
	local m = Ui.make("Model", folder, { Name = "Arrow" })
	local color, dark = Ui.color("yellow"), Ui.C.ink
	for _, q in { { 0, 2.1, 1.3, 1.9 }, { 0, 0.55, 3, 0.8 }, { 0, -0.25, 2.1, 0.8 }, { 0, -1.05, 1.2, 0.8 } } do -- x, y of the middle, width, height
		for i, c in { color, dark } do
			local grow = i == 2 and 0.24 or 0
			Ui.make("Part", m, { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = i == 1, Color = c,
				Material = i == 1 and Enum.Material.Plastic or Enum.Material.SmoothPlastic, MaterialVariant = i == 1 and "StudPlain" or "",
				Size = Vector3.new(q[3] + grow, q[4] + (i == 2 and 0.16 or 0), i == 1 and 1 or 0.7), CFrame = CFrame.new(q[1], q[2], 0) })
		end
	end
	m.WorldPivot = CFrame.new(0, -1.5, 0)
	return m
end

local function root()
	local c = Players.LocalPlayer and Players.LocalPlayer.Character
	return c and c.PrimaryPart
end
local function corners(from, to) -- the way there without the points that lie on a straight line
	local path = PathfindingService:CreatePath({ AgentRadius = 2, AgentHeight = 5, AgentCanJump = true })
	local ok = pcall(path.ComputeAsync, path, from, to)
	local points = ok and path.Status == Enum.PathStatus.Success and path:GetWaypoints() or {}
	local out = { from }
	for i = 2, #points - 1 do
		local a, b, c = out[#out], points[i].Position, points[i + 1].Position
		local u, v = (b - a) * Vector3.new(1, 0, 1), (c - b) * Vector3.new(1, 0, 1)
		if u.Magnitude > 1 and v.Magnitude > 0.1 and u.Unit:Dot(v.Unit) < 0.996 or math.abs(b.Y - a.Y) > 0.8 then table.insert(out, b) end
	end
	table.insert(out, to)
	return out
end

local function ground(p) -- the height of the floor under this point
	local f = RaycastParams.new()
	f.FilterDescendantsInstances = { workspace:FindFirstChild("Map") }
	f.FilterType = Enum.RaycastFilterType.Include
	f.RespectCanCollide = true
	local hit = workspace:Raycast(p + Vector3.new(0, 3, 0), Vector3.new(0, -14, 0), f)
	return hit and hit.Position or p - Vector3.new(0, 2.8, 0)
end
local function draw(me, points) -- one beam from corner to corner
	for i = 1, MOST do
		local a, b, beam = me.stakes[i], me.stakes[i + 1], me.beams[i]
		local p, q = points[i], points[i + 1]
		if p and q and (q - p).Magnitude > 0.5 then
			local way = (q - p).Unit
			local flat = way:Cross(Vector3.yAxis).Unit
			-- the picture stands on its side: X runs back along the way and Z looks up, then the beam lies flat on the ground
			a.WorldCFrame = CFrame.fromMatrix(p, -way, flat, -way:Cross(flat))
			b.WorldCFrame = CFrame.fromMatrix(q, -way, flat, -way:Cross(flat))
			beam.Attachment1, beam.Attachment0 = a, b
			beam.Enabled = true
		else beam.Enabled = false end
	end
end

function Arrow.world(marker, up)
	if marker == nil and not place then return end
	local position = marker and marker.Position
	if place and goal and position and (goal - position).Magnitude < 0.5 then return end
	run += 1
	if place then place:Destroy(); place = nil end
	goal = position
	if not position then return end
	local mine = run
	local stand = ground(position + marker.CFrame.LookVector * FRONT)
	local folder = Ui.make("Folder", workspace, { Name = "GameArrow" })
	place = folder
	local arrow = big(folder)
	local base = Ui.make("Part", folder, { Name = "Path", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = CFrame.new(position) })
	local me = { beams = {}, stakes = {} }
	for i = 1, MOST + 1 do me.stakes[i] = Ui.make("Attachment", base) end
	for i = 1, MOST do
		me.beams[i] = Ui.make("Beam", base, { Texture = PICTURE, TextureMode = Enum.TextureMode.Static, TextureLength = STEP, TextureSpeed = -1.1, Width0 = WIDE, Width1 = WIDE, FaceCamera = false, Segments = 1,
			LightEmission = 0.1, LightInfluence = 0, Transparency = NumberSequence.new(0.1), Enabled = false })
	end
	up = up or 4
	local t0 = os.clock()
	local con
	con = RunService.Heartbeat:Connect(function()
		if run ~= mine then con:Disconnect() return end
		local t = os.clock() - t0
		local hop = math.abs(math.sin(t * 3.2)) * 1.3
		arrow:PivotTo(CFrame.new(position + Vector3.new(0, up + hop, 0)) * CFrame.Angles(0, t * 1.4, 0))
	end)
	task.spawn(function()
		local last
		while run == mine do
			local at = root()
			if at then
				local d = (at.Position - position) * Vector3.new(1, 0, 1)
				if d.Magnitude < NEAR then draw(me, {}); last = nil
				elseif not last or (at.Position - last).Magnitude > 5 then
					last = at.Position
					local points = corners(at.Position, stand)
					if run ~= mine then return end
					for i, p in points do points[i] = ground(p) + Vector3.new(0, 0.35, 0) end
					draw(me, points)
				end
			end
			task.wait(0.4)
		end
	end)
end

---------------------------------------------------------------- on the screen
local screen, hand, frame, target, wish, round = nil, nil, nil, nil, nil, nil
local SLIDE, REST = 1.6, 0.6 -- seconds: once over the thing, and a little break
local since = 0 -- when the hand came to this place
local SIDES = { below = { 0, 1, 0 }, above = { 0, -1, 180 }, left = { -1, 0, 90 }, right = { 1, 0, -90 } } -- where the hand is, and how it is turned to point back
local function build()
	screen = Ui.layer("Arrow", 70, "none")
	screen.Interactable = false
	frame = Ui.make("Frame", screen, { Name = "Ring", BackgroundTransparency = 1, Visible = false })
	Ui.round(frame, 18)
	Ui.ink(frame, 6, "yellow")
	hand = Ui.icon(screen, "hand", { box = { 78, 78 }, pin = { 0.5, 0.5 }, hide = true, name = "Hand", z = 2 })
	RunService.PreRender:Connect(function()
		local x = target
		local on = x ~= nil and x.Parent ~= nil and Ui.seen(x) and x.AbsoluteSize.X > 4
		hand.Visible, frame.Visible = on, on and wish ~= "over"
		if not on then return end
		local s, t = Ui.scale, os.clock()
		local base = screen.AbsolutePosition
		if wish == "over" then
			local k = (t - since) % (SLIDE + REST) / SLIDE
			hand.Visible = k < 1
			k = k * k * (3 - 2 * k) -- begins and ends softly
			local at = (x.AbsolutePosition - base + x.AbsoluteSize * Vector2.new(0.22 + 0.56 * k, 0.5)) / s
			hand.Position, hand.Rotation = UDim2.fromOffset(at.X, at.Y), 0
			return
		end
		x = round or x
		local at, size = (x.AbsolutePosition - base) / s, x.AbsoluteSize / s
		local mid, all = at + size / 2, Ui.size
		local side = wish
		if not side then -- where is the most room for the hand?
			local room = { below = all.Y - at.Y - size.Y, above = at.Y, left = at.X, right = all.X - at.X - size.X }
			side = room.below > 86 and "below" or room.above > 86 and "above" or room.left > room.right and "left" or "right"
		end
		local q = SIDES[side]
		local breathe = 5 + math.sin(t * 6) * 3
		frame.Position, frame.Size = UDim2.fromOffset(at.X - breathe, at.Y - breathe), UDim2.fromOffset(size.X + breathe * 2, size.Y + breathe * 2)
		local far = 44 + math.abs(math.sin(t * 4.5)) * 16
		hand.Position = UDim2.fromOffset(mid.X + q[1] * (size.X / 2 + far), mid.Y + q[2] * (size.Y / 2 + far))
		hand.Rotation = q[3]
	end)
end
function Arrow.ui(gui, side, ring)
	if gui ~= target or side ~= wish then since = os.clock() end
	target, wish, round = gui, side, ring
	if gui and not screen then build() end
end

return Arrow
