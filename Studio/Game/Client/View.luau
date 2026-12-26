--[[
	REAL OR FAKE - turns the camera after a jump. The server carries a player home, to the stage or to a stall, but the camera of Roblox keeps its old direction,
	and then he looks into a wall. At home he now looks along his counter: the shelf, himself and the people. Everywhere else from behind his back.

	View.start()
	View.again()      turn it once more, as soon as nobody else needs the camera: after the auction it still looks from the stage's own camera
	View.at(head, front, side, down, far) -> CFrame      where the camera stands. front = where the body looks, side = degrees to its left, down = degrees from above, far = studs
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Ui, Hud, Screens = require(script.Parent.Ui), require(script.Parent.Hud), require(script.Parent.Screens)
local View = {}
local JUMP, FAST = 14, 60 -- studs from one step to the next, and what somebody may run or fall in a second: a slow moment of the device is no jump
local HOME, BACK, OWN = { 85, 14 }, { 0, 14 }, { 0, 0 } -- side and down. OWN = through his own eyes
local COUNTER = 6 -- studs around the place behind my counter
local EYES = 2 -- studs: so close the camera is in his head
local HEAD = Vector3.new(0, 1.5, 0)
local jumped = true -- the camera has to be turned. True from the start: he may be at home already

function View.again() jumped = true end
function View.at(head, front, side, down, far)
	local flat = Vector3.new(front.X, 0, front.Z)
	if flat.Magnitude < 0.1 then flat = -Vector3.zAxis end -- he lies on his back
	local cf = CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(0, math.rad(side), 0) * CFrame.Angles(-math.rad(down), 0, 0)
	return cf + head - cf.LookVector * far
end

local function turn(part)
	local cam, plot = workspace.CurrentCamera, Players.LocalPlayer:GetAttribute("Plot")
	local home = plot and Hud.home(plot)
	local far = (cam.CFrame.Position - cam.Focus.Position).Magnitude
	local q = far < EYES and OWN or home and (part.Position - home).Magnitude < COUNTER and HOME or BACK
	cam.CFrame = View.at(part.Position + HEAD, part.CFrame.LookVector, q[1], q[2], far) -- the camera of Roblox goes on from there
end
function View.start()
	local last
	RunService.Heartbeat:Connect(function(dt)
		local body = Players.LocalPlayer.Character
		local part = body and body:FindFirstChild("HumanoidRootPart")
		if not part then return end
		if last and (part.Position - last).Magnitude > JUMP + FAST * dt then -- the server has carried him somewhere
			jumped = true
			Ui.sound("whoosh")
		end
		last = part.Position
		if jumped and workspace.CurrentCamera.CameraType == Enum.CameraType.Custom and not Screens.busy() then -- the counter and the stage have their own camera, so it waits for them
			jumped = false
			turn(part)
		end
	end)
end

return View
