--[[
	REAL OR FAKE - inside a shop the camera comes closer. Runs on each player's own device.

	With the normal distance the camera ends up at the back wall, and shelves and price tags cover the picture.
	So inside the rooms of MarketLayout.ROOMS it is at most NEAR studs away. Outside you get your old distance back.
	While game code uses its own camera (CameraType Scriptable, for example the markers CounterCam and AuctionCam) this script waits.
	It also starts the game with the camera START studs away. Roblox starts at 12.5, and then the streets look narrower than they are.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local StarterPlayer = game:GetService("StarterPlayer")

local ROOMS = require(ReplicatedStorage:WaitForChild("MarketLayout")).ROOMS
local NEAR, SECONDS, START = 8, 0.35, 16
local me = Players.LocalPlayer
local FAR, LEAST = StarterPlayer.CameraMaxZoomDistance, StarterPlayer.CameraMinZoomDistance

local function distance() -- how far the camera is away now
	local c = workspace.CurrentCamera
	return (c.CFrame.Position - c.Focus.Position).Magnitude
end
local function room() -- the room you stand in, or nil
	local root = me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	if not root then return nil end
	for i, r in ROOMS do
		-- the level 1 stall is an open stand without a room
		local small = r.shop and (workspace:GetAttribute("Shop" .. r.shop) or 2) < 2
		if not small then
			local p = r.cf:PointToObjectSpace(root.Position)
			if math.abs(p.X) < r.x and p.Z > r.z0 and p.Z < r.z1 and p.Y > 0 and p.Y < 15 then return i end
		end
	end
	return nil
end

local turn, inside, before = 0, false, nil
local wide = 0 -- how far away the camera normally is. A wall behind you pushes it closer for a moment, that must not count
local function enter()
	turn += 1
	local mine, from = turn, distance()
	before = before or math.max(from, wide)
	if from <= NEAR then me.CameraMaxZoomDistance = NEAR; return end
	local t0 = os.clock()
	repeat -- glide closer
		local k = math.min((os.clock() - t0) / SECONDS, 1)
		me.CameraMaxZoomDistance = from + (NEAR - from) * (1 - (1 - k) ^ 2)
		RunService.RenderStepped:Wait()
	until k >= 1 or turn ~= mine
end
local function push(d) -- move the camera back to this distance. After that the player can zoom freely again
	me.CameraMinZoomDistance = d
	task.wait(0.15)
	me.CameraMinZoomDistance = LEAST
end
local function leave()
	turn += 1
	local mine, now = turn, distance()
	me.CameraMaxZoomDistance = FAR
	-- go back to the old distance, but not when the player has moved the camera closer himself
	if before and before > NEAR and now > NEAR * 0.55 then push(before) end
	if turn == mine then before = nil end
end

local started = false
while true do
	task.wait(0.15)
	local camera = workspace.CurrentCamera
	if camera and camera.CameraType ~= Enum.CameraType.Scriptable then
		if not started and me.Character and me.Character:FindFirstChild("HumanoidRootPart") then
			started = true
			push(START) -- always: right after joining the camera can still be somewhere else, then a measured distance means nothing
		end
		local now = room() ~= nil
		if not now then
			local d = distance()
			wide = math.max(d, wide + (d - wide) * 0.1) -- up at once, down slowly
		end
		if now ~= inside then
			inside = now
			if now then enter() else leave() end
		end
	end
end
