--[[
	REAL OR FAKE - lets the collectibles move a little: watch hands glide, heads tilt, lamps pulse.
	Runs on each player's own device and changes nothing for others. What moves and how is written on the item itself (attribute Idle), see ItemMotion.
	Finds every model with the tag Item, also new ones. Only items near the camera move, small ones only close by.
	The game may move or resize an item at any time with PivotTo and ScaleTo: everything follows the invisible part Root.

	It also keeps the street light for phones: an item that is far away is shown as one single part (the part "Far", made by Bake.luau)
	instead of its 4 to 140 parts. How far that is depends on its size: a watch on a shelf changes at about 35 studs, a car on a roof at 100.
	Also this simple copy has about 1,200 triangles, and 160 things can stand in eight big shops. So what would be only a dot on this screen is not drawn at all:
	on a phone the things on a shelf from about 130 studs, on a computer from about 340.
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Motion = require(ReplicatedStorage:WaitForChild("ItemMotion"))
local Tools = require(ReplicatedStorage:WaitForChild("MarketTools"))
local SWAP = 200 -- studs of distance for one stud of design unit (attribute Unit): from there the simple copy is less than 3 pixels off on a full HD screen
local LEAST, MOST = 26, 130
local DOT = 9 -- points on the screen, so high the phone counts them: what is smaller nobody can recognize

local items = {} -- items that are here now: { root, rig or nil, range, offset, far or nil, near, words, swap, big = its size in studs, away, dot }
local known = setmetatable({}, { __mode = "k" }) -- how an item looked at rest. Kept, because an item that comes back may still stand in the middle of a movement

local function show(it, away, dot) -- away: only the simple copy, otherwise the real parts. dot: nothing at all
	it.far.Transparency = away and not dot and 0 or 1
	it.dot = dot
	if it.away == away then return end
	it.away = away
	it.far:SetAttribute("Away", away) -- MarketLife asks for it while a new shop falls into place
	for _, p in it.near do p.LocalTransparencyModifier = away and 1 or 0 end
	for _, g in it.words do g.Enabled = not away end
end

Tools.each("Item", function(model)
	if not model:IsDescendantOf(workspace) or not Tools.here(model) then return end
	local it = known[model]
	if not it or it.root.Parent == nil then
		local rig = Motion.rig(model)
		if not rig then return end
		it = { root = rig.root, rig = #rig.limbs > 0 and rig or nil, near = {}, words = {}, away = false }
		local far = model:FindFirstChild("Far")
		if far and far:IsA("BasePart") then
			it.far = far
			for _, p in model:GetDescendants() do
				if p:IsA("BasePart") then
					if p ~= far and p ~= it.root then table.insert(it.near, p) end
				elseif p:IsA("SurfaceGui") and p.Enabled then table.insert(it.words, p) end
			end
		end
	elseif it.away then -- it was not here for a while. What only this device had changed may be lost, so it begins like a new one
		it.away = nil
		show(it, false)
	end
	if not it.rig and not it.far then return end
	known[model] = it
	if it.rig then it.rig.model = model end
	it.big = model:GetExtentsSize().Magnitude
	it.range = math.clamp(it.big * 14, 45, 180)
	it.offset = (it.root.Position.X * 0.37 + it.root.Position.Z * 0.71) % 20 -- two copies side by side do not move in step
	it.swap = math.clamp((model:GetAttribute("Unit") or 0.2) * model:GetScale() * SWAP, LEAST, MOST)
	items[model] = it
end, function(model)
	local it = items[model]
	if it and it.rig then it.rig.model = nil end -- known is a weak table: it would never let go of a thing that its own rig still holds
	items[model] = nil
end)

local parts, places, frame = {}, {}, 0
RunService.PreRender:Connect(function()
	local camera = workspace.CurrentCamera
	local cam = camera.CFrame
	local now = workspace:GetServerTimeNow()
	local dots = camera.ViewportSize.Y / (2 * math.tan(math.rad(camera.FieldOfView) / 2) * DOT) -- so many studs away one stud is as small as a dot
	frame += 1
	for _, it in items do
		local to = it.root.Position - cam.Position
		local dist = to.Magnitude
		if it.far then
			-- a little room between the two, so nothing flickers when somebody stands right on the line
			if it.away then if dist < it.swap * 0.92 then show(it, false) end elseif dist > it.swap then show(it, true) end
			if it.away then
				local far = it.big * dots
				if it.dot then if dist < far * 0.92 then show(it, true, false) end elseif dist > far then show(it, true, true) end
			end
		end
		if it.rig and not it.away and dist < it.range and (dist < 12 or cam.LookVector:Dot(to) > 0) and (dist < it.range * 0.5 or frame % 2 == 0) then
			Motion.pose(it.rig, now + it.offset, parts, places)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
		table.clear(parts)
		table.clear(places)
	end
end)
