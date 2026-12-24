--[[
	REAL OR FAKE - lets the collectibles move a little: watch hands glide, heads tilt, lamps pulse.
	Runs on each player's own device and changes nothing for others. What moves and how is written on the item itself (attribute Idle), see ItemMotion.
	Finds every model with the tag Item, also new ones. Only items near the camera move, small ones only close by.
	The game may move or resize an item at any time with PivotTo and ScaleTo: everything follows the invisible part Root.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Motion = require(ReplicatedStorage:WaitForChild("ItemMotion"))
local Tools = require(ReplicatedStorage:WaitForChild("MarketTools"))

local rigs = {} -- items that are here now
local known = setmetatable({}, { __mode = "k" }) -- how an item looked at rest. Kept, because an item that comes back may still stand in the middle of a movement

Tools.each("Item", function(model)
	if not model:IsDescendantOf(workspace) or not Tools.here(model) then return end
	local rig = known[model]
	if not rig or rig.root.Parent == nil then rig = Motion.rig(model) end
	if not rig or #rig.limbs == 0 then return end
	known[model] = rig
	rig.range = math.clamp(model:GetExtentsSize().Magnitude * 14, 45, 180)
	rig.offset = (rig.root.Position.X * 0.37 + rig.root.Position.Z * 0.71) % 20 -- two copies side by side do not move in step
	rigs[model] = rig
end, function(model) rigs[model] = nil end)

local parts, places, frame = {}, {}, 0
RunService.PreRender:Connect(function()
	local cam = workspace.CurrentCamera.CFrame
	local now = workspace:GetServerTimeNow()
	frame += 1
	for _, rig in rigs do
		local to = rig.root.Position - cam.Position
		local far = to.Magnitude
		if far < rig.range and (far < 12 or cam.LookVector:Dot(to) > 0) and (far < rig.range * 0.5 or frame % 2 == 0) then
			Motion.pose(rig, now + rig.offset, parts, places)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(places)
	end
end)
