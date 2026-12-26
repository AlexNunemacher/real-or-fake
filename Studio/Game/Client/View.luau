--[[
	REAL OR FAKE - turns the camera after a jump. The server carries a player home, to the stage or to a stall, but the camera of Roblox keeps its old direction,
	and then he looks into a wall. At home he now looks along his counter: the shelf, himself and the people. Everywhere else from behind his back.

	View.start()
	View.again()      turn it once more, as soon as nobody else needs the camera: after the auction it still looks from the stage's own camera
	View.show(point or nil)      look there! Turns softly until this point of the world stands beside his head. From then on the camera is his again, and it stops at once when he walks or turns it himself
	View.at(head, front, side, down, far) -> CFrame      where the camera stands. front = where the body looks, side = degrees to its left, down = degrees from above, far = studs
	View.beside(head, look, point, far) -> direction     where it has to look so that his own head does not hide the point. The shorter way from look, and nothing changes when it is good already
	View.soft(part, cam, walks)      one picture of the soft turn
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
local SOFT = 0.6 -- seconds for a soft turn
local LEAST, MOST = math.rad(35), math.rad(45) -- so far the point stands beside his head: less and he hides it, more and it is out of the picture
local HAND = math.cos(math.rad(2)) -- the camera looks somewhere else than we have left it: he turns it himself
local jumped = true -- the camera has to be turned. True from the start: he may be at home already
local point, turning -- View.show, and the turn that is on its way

function View.again() jumped = true end
function View.show(at) point, turning = at, nil end
function View.at(head, front, side, down, far)
	local flat = Vector3.new(front.X, 0, front.Z)
	if flat.Magnitude < 0.1 then flat = -Vector3.zAxis end -- he lies on his back
	local cf = CFrame.lookAt(Vector3.zero, flat) * CFrame.Angles(0, math.rad(side), 0) * CFrame.Angles(-math.rad(down), 0, 0)
	return cf + head - cf.LookVector * far
end

local function yaw(v) return math.atan2(-v.X, -v.Z) end
local function between(a, b) return (b - a + math.pi) % (2 * math.pi) - math.pi end -- the shorter way round
function View.beside(head, look, at, far)
	local want = yaw(at - head)
	local off = between(want, yaw(look))
	if far >= EYES then want += (off < 0 and -1 or 1) * math.clamp(math.abs(off), LEAST, MOST) end
	return CFrame.Angles(0, want, 0).LookVector
end
function View.soft(part, cam, walks)
	local look, head = cam.CFrame.LookVector, part.Position + HEAD
	if not point or walks or turning and look:Dot(turning.look) < HAND then point, turning = nil, nil return end
	if not turning then
		local far = (cam.CFrame.Position - cam.Focus.Position).Magnitude
		turning = { since = os.clock(), far = far, from = yaw(look), down = math.asin(-look.Y), low = math.rad((far < EYES and OWN or BACK)[2]) }
		turning.by = between(turning.from, yaw(View.beside(head, look, point, far)))
	end
	local q, k = turning, math.min((os.clock() - turning.since) / SOFT, 1)
	k = k * k * (3 - 2 * k) -- begins and ends softly
	cam.CFrame = View.at(head, CFrame.Angles(0, q.from + q.by * k, 0).LookVector, 0, math.deg(q.down + (q.low - q.down) * k), q.far) -- the camera of Roblox goes on from there
	q.look = cam.CFrame.LookVector
	if k == 1 then point, turning = nil, nil end
end

local function turn(part)
	local cam, plot = workspace.CurrentCamera, Players.LocalPlayer:GetAttribute("Plot")
	local home = plot and Hud.home(plot)
	local far = (cam.CFrame.Position - cam.Focus.Position).Magnitude
	local q = far < EYES and OWN or home and (part.Position - home).Magnitude < COUNTER and HOME or BACK
	cam.CFrame = View.at(part.Position + HEAD, part.CFrame.LookVector, q[1], q[2], far)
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
		local cam = workspace.CurrentCamera
		if cam.CameraType ~= Enum.CameraType.Custom or Screens.busy() then turning = nil return end -- the counter and the stage have their own camera, so it waits for them
		if jumped then
			jumped = false
			turn(part)
		else
			local man = body:FindFirstChildOfClass("Humanoid")
			View.soft(part, cam, man ~= nil and man.MoveDirection.Magnitude > 0)
		end
	end)
end

return View
