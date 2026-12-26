--[[
	REAL OR FAKE - draws the customers and shoppers. The server only says who is where (ReplicatedStorage.Live, folders with attributes),
	every device lets them walk by itself. Nothing here decides anything.

	Folk.start()
	Folk.at(plot) -> figure folder or nil           who stands at this counter, or is on his way to it
	Folk.waiting(plot) -> figure folder or nil      somebody stands at this counter and has arrived: he can be served
	A figure: Look (which body), Role, Spot (where he should be), At (server time when he started walking), Item, Mood, Say, SayAt
	All places are in the space of the shop: x right, z to the street (the same as in Builder/Shop.luau).
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Game = ReplicatedStorage:WaitForChild("Game")
local Tools = require(ReplicatedStorage:WaitForChild("MarketTools"))
local Config = require(Game:WaitForChild("Config"))
local Ui, State, Screens = require(script.Parent.Ui), require(script.Parent.State), require(script.Parent.Screens)
local Folk = {}

local FAR, NEAR, MOST = 135, 75, 16 -- studs: further away nobody is drawn, up to here he moves smoothly. And never more than 16 people
local WALK = Config.CUSTOMERS.walk
local SAY = 4.2 -- seconds a bubble stays
local CLOSE = 16 -- studs: nearer than this a bubble does not grow any more, or it would fill the whole screen
local GROUND, FLOOR = 0.2, 1.2 -- street and shop
local DOOR = 13.5 -- z: here he goes over the front step
local MOODS = { happy = "happy", angry = "angry", panic = "sweat", love = "heart" } -- icon over the head
local A = CFrame.Angles
local sin, cos, abs, clamp, rad = math.sin, math.cos, math.abs, math.clamp, math.rad

local moves = Tools.mover()
local figures = {} -- [folder] = figure
local home
local rnd = Random.new()

---------------------------------------------------------------- places
local function shop(plot)
	local map = workspace:FindFirstChild("Map")
	return map and map:FindFirstChild("Shops") and map.Shops:FindFirstChild("Shop " .. plot)
end
local function frame(plot) -- the space of this shop
	local s = shop(plot)
	local o = s and s:FindFirstChild("OwnerSpot", true)
	return o and o.CFrame * A(0, math.pi, 0) * CFrame.new(-4, -FLOOR, -0.5)
end
local function height(z) return z > 14 and GROUND or z < 11 and FLOOR or GROUND + (FLOOR - GROUND) * (14 - z) / 3 end -- the front step
local function point(x, z) return Vector3.new(x, height(z), z) end
local function goal(f) -- where he should stand, and where he looks (degrees around y: 0 = into the shop)
	local spot = f.spot
	if spot == "counter" then
		if f.aside then return point(1.5, 10.1), -14 end -- during the talk his face is beside the item
		return point(4, 8.5), 0
	elseif spot == "line1" then return point(4, 15.5), 0
	elseif spot == "line2" then return point(4, 18.5), 0
	elseif spot == "out" then return point(f.exit, 27), f.exit > 4 and 90 or -90 end
	local n = tonumber(string.match(spot, "^slot(%d+)$"))
	local s = n and shop(f.plot)
	local slot = s and s:FindFirstChild("ShelfSlot_" .. n, true)
	if slot then
		local at = f.frame:PointToObjectSpace(slot.Position)
		return Vector3.new(clamp(at.X, -9, 8.5), FLOOR, at.Z + 3.4), 0
	end
	return point(4, 15.5), 0
end
local function inside(p) return p.Z < 5 end
local function way(f, to) -- the corners on the way
	local from, list = f.pos, {}
	if inside(from) and not inside(to) then
		for _, q in { { -6.5, -1 }, { -6.5, 10 }, { -4, 17 } } do table.insert(list, point(q[1], q[2])) end
	elseif inside(to) and not inside(from) then
		for _, q in { { -4, 17 }, { -6.5, 10 }, { -6.5, -1 } } do table.insert(list, point(q[1], q[2])) end
	elseif f.spot == "out" and not inside(from) then -- around the line
		if abs(from.X - 4) < 3 and from.Z < 20 then table.insert(list, point(f.exit > 4 and 8.5 or -0.5, math.max(from.Z, 12))) end
	end
	table.insert(list, to)
	return list
end
local function send(f) -- let him walk to where he should be
	local to, yaw = goal(f)
	f.path, f.yaw = way(f, to), yaw
	local length, from = 0, f.pos
	for _, q in f.path do length += (q - from).Magnitude; from = q end
	f.pace = clamp(length / (WALK * 0.92), 6.5, 13) -- so he arrives when the server thinks he does
end

---------------------------------------------------------------- the speech bubble and the feeling over the head
local function bubble(f)
	local g = Ui.make("BillboardGui", nil, {
		Name = "Talk", Adornee = f.head, Size = UDim2.new(8, 90, 2.4, 34), SizeOffset = Vector2.new(0, 0.5), StudsOffsetWorldSpace = Vector3.new(0, 2.1, 0),
		AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 48, DistanceLowerLimit = CLOSE, Enabled = false, ResetOnSpawn = false,
	})
	local box = Ui.make("Frame", g, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.92), Size = UDim2.fromScale(0.94, 0.82), BackgroundColor3 = Ui.C.white })
	Ui.make("UICorner", box, { CornerRadius = UDim.new(0.28, 0) })
	Ui.make("UIStroke", box, { Color = Ui.C.ink, StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize, Thickness = 0.06 })
	local t = Ui.make("TextLabel", box, {
		BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.9, 0.8),
		FontFace = Ui.FONT.ui, TextColor3 = Ui.C.ink, TextScaled = true, TextWrapped = true, Text = "",
	})
	g.Parent = home
	return { gui = g, box = box, text = t }
end
local function feeling(f, icon)
	local g = Ui.make("BillboardGui", nil, { Name = "Feeling", Adornee = f.head, Size = UDim2.new(1.6, 26, 1.6, 26), StudsOffsetWorldSpace = Vector3.new(0, 2.4, 0), AlwaysOnTop = true, LightInfluence = 0, MaxDistance = 70, DistanceLowerLimit = CLOSE, ResetOnSpawn = false })
	local i = Ui.icon(g, icon, { box = UDim2.fromScale(1, 1) })
	g.Parent = home
	f.icon = g
	Ui.pop(i, 0.2)
	Ui.tween(g, 1.5, { StudsOffsetWorldSpace = Vector3.new(0, 4.4, 0) }, "Quad")
	task.delay(1.5, function() if f.icon == g then f.icon = nil end; g:Destroy() end)
end

---------------------------------------------------------------- one figure
local function carry(f) -- the item in his hands. Every part costs a phone something, so far away it is one single piece
	if f.holds then f.holds.model:Destroy(); f.holds = nil end
	local id = f.detail > 0 and f.folder:GetAttribute("Item")
	local assets = id and ReplicatedStorage:FindFirstChild("GameAssets")
	local pattern = assets and assets.Items:FindFirstChild(id)
	if not pattern then return end
	local m = pattern:Clone()
	local far = m:FindFirstChild("Far")
	if far and f.detail == 1 then
		for _, x in m:GetChildren() do if x ~= far and x.Name ~= "Root" then x:Destroy() end end
		far.Transparency = 0
	elseif far then far:Destroy() end
	local _, size = m:GetBoundingBox()
	m:ScaleTo(m:GetScale() * math.min(1.9 / size.X, 2.3 / size.Y, 1.9 / size.Z))
	local at, now = m:GetBoundingBox()
	local low = m:GetPivot():ToObjectSpace(CFrame.new(at.Position - Vector3.new(0, now.Y / 2, 0))).Position
	m.Parent = f.model
	local r = Tools.rig(m)
	r.low = low
	f.holds = r
end

local function detail(far, was) return far < (was == 2 and 32 or 26) and 2 or far < (was == 0 and 72 or 78) and 1 or 0 end -- a little apart, so it does not jump to and fro

local function add(folder, plot, fr, far)
	local assets = ReplicatedStorage:FindFirstChild("GameAssets")
	local pattern = assets and assets.Figures:FindFirstChild(folder:GetAttribute("Look") or "")
	if not pattern then return end
	local m = pattern:Clone()
	local f = { folder = folder, plot = plot, frame = fr, model = m, limbs = {}, detail = detail(far), role = folder:GetAttribute("Role"), mood = folder:GetAttribute("Mood"), seed = rnd:NextNumber(0, 20), step = rnd:NextNumber(0, 6), speed = 0, turn = 0, moodAt = -9 }
	f.exit = rnd:NextNumber() < 0.5 and rnd:NextNumber(9, 13) or rnd:NextNumber(-7, -3)
	local base = m:GetPivot()
	for _, c in m:GetChildren() do
		if c:IsA("Model") then
			local r = Tools.rig(c)
			r.joint = base:ToObjectSpace(r.home)
			f.limbs[c.Name] = r
		end
	end
	f.head = f.limbs.Head.parts[1]
	f.pos = point(f.exit, 27)
	f.spot = folder:GetAttribute("Spot") or "out"
	local late = State.now() - (folder:GetAttribute("At") or 0)
	if f.spot == "out" and late > 0.5 then m:Destroy() return end -- he was already leaving
	send(f)
	if late > WALK then f.pos, f.path, f.turn, f.rung = f.path[#f.path], {}, f.yaw, true -- he came long ago
	else
		local d = (f.path[1] - f.pos) * Vector3.new(1, 0, 1)
		f.turn = math.deg(math.atan2(-d.X, -d.Z))
	end

	m.Parent = home and workspace:FindFirstChild("GameFolk")
	figures[folder] = f
	carry(f)
	f.stop = {
		folder:GetAttributeChangedSignal("Spot"):Connect(function() f.changed = true end),
		folder:GetAttributeChangedSignal("Item"):Connect(function() carry(f) end),
		folder:GetAttributeChangedSignal("SayAt"):Connect(function() f.say = nil end),
		folder:GetAttributeChangedSignal("Mood"):Connect(function()
			f.mood = folder:GetAttribute("Mood")
			f.moodAt = os.clock()
			if MOODS[f.mood] then if f.icon then f.icon:Destroy() end; feeling(f, MOODS[f.mood]) end
		end),
	}
end
local function remove(f)
	for _, c in f.stop or {} do c:Disconnect() end
	if f.talk then f.talk.gui:Destroy() end
	if f.icon then f.icon:Destroy(); f.icon = nil end
	f.model:Destroy()
	figures[f.folder] = nil
end

local function pose(f, name, x, y, z)
	local r = f.limbs[name]
	if r then moves.place(r, f.base * r.joint * A(0, y or 0, 0) * A(x or 0, 0, z or 0)) end
end

local function move(f, t, dt)
	-- did the server send him somewhere else? Or steps the talk aside?
	local aside = f.spot == "counter" and Screens.now == "Counter" and State.deal ~= nil and State.deal.kind == "counter" and State.me.plot == f.plot
	if f.changed or aside ~= (f.aside or false) then
		f.spot, f.aside, f.changed = f.folder:GetAttribute("Spot") or "out", aside, nil
		if f.spot ~= "counter" then f.aside = false end
		send(f)
	end
	local q = f.path[1]
	local turnTo = f.yaw
	if q then
		local d = (q - f.pos) * Vector3.new(1, 0, 1)
		local left = d.Magnitude
		f.speed += (f.pace - f.speed) * math.min(dt * 8, 1)
		local go = f.speed * dt
		if left <= go + 0.05 then
			f.pos = q
			table.remove(f.path, 1)
			if not f.path[1] and f.spot == "out" then f.done = true end
		else
			local p = f.pos + d.Unit * go
			f.pos = point(p.X, p.Z)
			if inside(p) then f.pos = Vector3.new(p.X, FLOOR, p.Z) end
			turnTo = math.deg(math.atan2(-d.X, -d.Z))
			f.step += go
		end
	else f.speed += (0 - f.speed) * math.min(dt * 10, 1) end
	if not f.rung and f.pos.Z < DOOR then -- the bell on the door, when he comes in. Only in my shop, and quieter while I talk to somebody
		f.rung = true
		if f.role == "seller" and f.plot == State.me.plot then Ui.sound("door", { at = f.frame * Vector3.new(4, 4, 10), volume = Screens.now == "Counter" and 0.4 or 1 }) end
	end
	local dy = (turnTo - f.turn + 180) % 360 - 180
	f.turn += dy * math.min(dt * 9, 1)

	-- the body
	local walk = clamp(f.speed / 6, 0, 1.25)
	local s = sin(f.step * 1.15)
	local m = t - f.moodAt
	local hop = abs(cos(f.step * 1.15)) * 0.2 * walk
	local lean, shiver, up = 0, 0, 0
	if m < 1.8 then
		if f.mood == "happy" or f.mood == "love" then up = math.min(m / 0.2, (1.8 - m) / 0.3, 1); hop += abs(sin(m * 8)) * 0.7 * up
		elseif f.mood == "angry" then hop += abs(sin(m * 14)) * 0.18; lean = -0.1 end
	end
	if f.mood == "panic" then shiver = sin(t * 46) * 0.05 end
	f.base = f.frame * CFrame.new(f.pos + Vector3.new(shiver, hop, 0)) * A(0, rad(f.turn), 0) * A(lean, 0, s * 0.045 * walk)
	pose(f, "Body")
	local idle = 1 - math.min(walk, 1)
	local shake = f.mood == "angry" and m < 1.4 and sin(m * 20) * 0.4 or 0
	pose(f, "Head", 0.04 * sin(t * 1.3 + f.seed) * idle, sin(t * 0.8 + f.seed) * 0.28 * idle + shake, 0)
	local swing = s * 0.6 * walk
	pose(f, "LegL", swing)
	pose(f, "LegR", -swing)
	local h = f.holds
	if h then -- both hands hold it
		pose(f, "ArmL", 1.15 + sin(t * 2 + f.seed) * 0.04, 0, -0.12)
		pose(f, "ArmR", 1.15 + sin(t * 2 + f.seed) * 0.04, 0, 0.12)
		moves.place(h, f.base * CFrame.new(0, 2.05, -2) * CFrame.new(-h.low))
	elseif f.mood == "panic" then
		pose(f, "ArmL", 0.3, 0, 2.5 + sin(t * 24) * 0.2)
		pose(f, "ArmR", 0.3, 0, -2.5 + sin(t * 24 + 1) * 0.2)
	else
		pose(f, "ArmL", -swing * 0.8, 0, 0.07 + up * (2.5 + 0.2 * sin(t * 16)))
		pose(f, "ArmR", swing * 0.8, 0, -0.07 - up * (2.5 - 0.2 * sin(t * 16)))
	end
end

local function words(f, now) -- the bubble
	local text, at = f.folder:GetAttribute("Say"), f.folder:GetAttribute("SayAt") or 0
	local on = text ~= nil and text ~= "" and now - at < SAY and not Screens.busy() -- a window over the whole screen: there a bubble would only shine through
	if on and f.say ~= at then
		f.say = at
		f.talk = f.talk or bubble(f)
		f.talk.text.Text = text
		f.talk.gui.Enabled = true
		Ui.pop(f.talk.box, 0.3)
	elseif not on and f.talk and f.talk.gui.Enabled then f.talk.gui.Enabled = false end
end

---------------------------------------------------------------- everybody
function Folk.at(plot)
	local live = ReplicatedStorage:FindFirstChild("Live")
	local s = plot and live and live.Shops:FindFirstChild(tostring(plot))
	for _, x in s and s.Folk:GetChildren() or {} do if x:GetAttribute("Spot") == "counter" and x:GetAttribute("Role") == "seller" then return x end end
	return nil
end
function Folk.waiting(plot)
	local x = Folk.at(plot)
	return x and State.now() - (x:GetAttribute("At") or 0) > WALK + 0.3 and x or nil -- a little later than the server thinks, or it still says no
end

local function choose() -- who is close enough to be drawn
	local live = ReplicatedStorage:FindFirstChild("Live")
	if not live then return end
	local eye = workspace.CurrentCamera.CFrame.Position
	local list = {}
	for _, s in live.Shops:GetChildren() do
		local plot = tonumber(s.Name)
		local folk = s.Folk:GetChildren()
		local fr = #folk > 0 and frame(plot)
		if fr then
			local d = (fr * Vector3.new(4, 1, 10) - eye).Magnitude
			if d < FAR then for i, x in folk do table.insert(list, { x, plot, d + i * 0.01, fr }) end end
		end
	end
	table.sort(list, function(a, b) return a[3] < b[3] end)
	local keep = {}
	for i, q in list do
		if i > MOST then break end
		keep[q[1]] = true
		local f = figures[q[1]]
		if not f then add(q[1], q[2], q[4], q[3])
		else
			f.near, f.frame = q[3] < NEAR, q[4]
			local want = detail(q[3], f.detail)
			if want ~= f.detail then f.detail = want; carry(f) end
		end
	end
	for folder, f in figures do if not keep[folder] or not folder.Parent then remove(f) end end
end

function Folk.start()
	home = Ui.home or game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui")
	local place = workspace:FindFirstChild("GameFolk") or Ui.make("Folder", workspace, { Name = "GameFolk" })
	place:ClearAllChildren()
	local last, slow, tick = os.clock(), 0, 0
	return RunService.Heartbeat:Connect(function()
		local t = os.clock()
		if t - last < 1 / 32 then return end
		local dt = math.min(t - last, 0.1)
		last = t
		tick += 1
		if t > slow then
			slow = t + 0.4
			choose()
		end
		local now = State.now()
		for _, f in figures do
			if f.done then remove(f)
			elseif f.near ~= false then move(f, t, dt); words(f, now)
			elseif tick % 4 == 0 then move(f, t, dt * 4); words(f, now) end
		end
		moves.flush()
	end)
end

return Folk
