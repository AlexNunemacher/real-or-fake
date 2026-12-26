--[[
	REAL OR FAKE - brings the market's people to life. Runs on each player's own device and changes nothing for others.

	Shopkeepers (tag "Folk")   look at you (or at another player who is closer than you can be), turn to the open side of the stall,
	                           wave, say a short line - only to you, every player sees his own words.
	                           The rooster crows when the bell rings and swings the gavel during the auction. When a player hosts
	                           (Workspace attribute Host) he takes a break.
	                           The chameleon of the paint shop slowly changes colour.
	Visitors (tag "Visitor")   stroll along the ways in MarketLayout.WALK, stop at stalls and shops. When the bell rings four of them run
	                           to the auction and watch from behind the benches (more would fill the yard), the others keep strolling.
	Cardboard guests (tag "Cutout")  wobble and turn their paddles during the auction.

	A figure is a Model whose child Models ("Head", "ArmL", "LegR" ...) have their pivot in the joint. The pivot looks to the front.
	L and R are as seen by somebody who stands in front of the figure.
]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Tools = require(ReplicatedStorage:WaitForChild("MarketTools"))
local Layout = require(ReplicatedStorage:WaitForChild("MarketLayout"))
local WALK = Layout.WALK
local each, here, rig, closest = Tools.each, Tools.here, Tools.rig, Tools.closest
local moves = Tools.mover()
local rnd = Random.new()
local A = CFrame.Angles
local rad, sin, cos, abs, clamp = math.rad, math.sin, math.cos, math.abs, math.clamp
local function look() return not Players.LocalPlayer:GetAttribute("Learning") and workspace:GetAttribute("Look") or "Day" end -- in his first lesson it stays day for him, whatever the others do
local function ease(from, to, k) return from + (to - from) * k end
local function turnTo(from, to, k) -- the short way round
	local d = (to - from + math.pi) % (2 * math.pi) - math.pi
	return from + d * k, d
end

---------------------------------------------------------------- figures
local function figure(m)
	local f = { model = m, kind = m:GetAttribute("Kind") or "", home = m:GetPivot(), limbs = {}, base = m:GetPivot() }
	for _, c in m:GetChildren() do
		if c:IsA("Model") then
			local r = rig(c)
			r.joint = f.home:ToObjectSpace(r.home)
			f.limbs[c.Name] = r
		end
	end
	return f
end
-- turn one limb around its joint. Skips the work when nothing changed.
local function pose(f, name, x, y, z)
	local r = f.limbs[name]
	if not r then return end
	x, y, z = x or 0, y or 0, z or 0
	if r.base == f.base and r.x and abs(r.x - x) + abs(r.y - y) + abs(r.z - z) < 0.004 then return end
	r.base, r.x, r.y, r.z = f.base, x, y, z
	moves.place(r, f.base * r.joint * A(0, y, 0) * A(x, 0, z))
end
local function arms(f, xl, zl, xr, zr) -- x = swing to the front, z = lift to the side
	pose(f, "ArmL", xl, 0, zl)
	pose(f, "ArmR", xr, 0, -zr)
end

---------------------------------------------------------------- what they say
local LINES = {
	rabbit = { "Hop right in!", "100% real plastic!", "Careful, the duck bites.", "New toys! Mostly new." },
	mole = { "Look twice. Then look again.", "Good tools find good fakes.", "Count the rivets!", "Who turned on the sun?" },
	raccoon = { "I found it all. Honest!", "Lost a hat? I have three.", "Finders keepers!", "No questions, please." },
	owl = { "Very old. Like, last Tuesday.", "Hoo made this? Hmm.", "Dust is a good sign.", "Ask me anything but the price." },
	penguin = { "The popcorn is real. Mostly.", "Nice moustache? Totally real.", "Ice cream! Still frozen!", "Snacks help you think." },
	fox = { "It beeps. That's all I know.", "It glows, so it must be good.", "Batteries not included. Ever.", "Press the button. I dare you." },
	rooster = { "Going once! Going twice!", "The moon is $5. Interested?", "Inspect first. Then decide!", "Trust your eyes, not my smile." },
	chameleon = { "The paint is still wet. Come back soon!", "I was red a minute ago.", "Soon I paint your shop!", "Green today. Purple tomorrow." },
}
local CROW = "DOODLE-DOO! AUCTION TIME!"
local function bubble(f)
	local head = f.limbs.Head
	if not head then return nil end
	local g = Instance.new("BillboardGui")
	g.Name = "Speech"
	g.Adornee = head.parts[1]
	g.Size = UDim2.new(9, 60, 2.5, 26) -- studs and pixels together: on a phone the words stay readable from the other side of the way
	g.SizeOffset = Vector2.new(0, 0.5) -- it grows upwards only, so it never hangs into the hat
	g.StudsOffsetWorldSpace = Vector3.new(0, (f.model:GetAttribute("Height") or 8) - (head.parts[1].Position.Y - f.home.Position.Y) + 0.45, 0)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.MaxDistance = f.kind == "rooster" and 110 or 60 -- the rooster speaks to the whole yard
	g.DistanceLowerLimit = 16 -- studs: closer it does not grow any more, or it would fill the whole screen
	g.Enabled = false
	g.ResetOnSpawn = false
	local box = Instance.new("Frame")
	box.AnchorPoint = Vector2.new(0.5, 1)
	box.Position = UDim2.fromScale(0.5, 0.94)
	box.Size = UDim2.fromScale(0.94, 0.84)
	box.BackgroundColor3 = Color3.fromRGB(255, 252, 246)
	box.Parent = g
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.3, 0)
	round.Parent = box
	local line = Instance.new("UIStroke")
	line.Color = Color3.fromRGB(30, 28, 48)
	line.StrokeSizingMode = Enum.StrokeSizingMode.ScaledSize
	line.Thickness = 0.06
	line.Parent = box
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromScale(0.5, 0.5)
	t.Size = UDim2.fromScale(0.9, 0.78)
	t.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json", Enum.FontWeight.Bold)
	t.TextColor3 = Color3.fromRGB(30, 28, 48)
	t.TextScaled = true
	t.TextWrapped = true
	t.Parent = box
	local size = Instance.new("UIScale")
	size.Parent = box
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	return { gui = g, text = t, size = size }
end
local function say(f, words, seconds)
	f.speech = f.speech or bubble(f)
	local s = f.speech
	if not s then return end
	s.text.Text = words
	s.size.Scale = 0.2
	s.gui.Enabled = true
	TweenService:Create(s.size, TweenInfo.new(0.32, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
	s.turn = (s.turn or 0) + 1
	local mine = s.turn
	task.delay(seconds, function()
		if s.turn ~= mine then return end
		TweenService:Create(s.size, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0 }):Play()
		task.wait(0.2)
		if s.turn == mine then s.gui.Enabled = false end
	end)
end

---------------------------------------------------------------- shopkeepers
local keepers = {}
each("Folk", function(m)
	if not here(m) then return end
	local f = figure(m)
	f.eye = f.limbs.Head and f.limbs.Head.home.Position or f.home.Position
	f.turns = m:GetAttribute("Turns") == true
	f.side, f.sideTo, f.hop = 0, 0, 1
	f.yaw, f.pitch, f.yawTo, f.pitchTo, f.nextLook = 0, 0, 0, 0, 0
	f.waveAt, f.nextWave, f.nextLine, f.line, f.crow, f.hit, f.nextHit = -9, 0, 0, rnd:NextInteger(1, 4), -99, -9, 0
	f.seed = rnd:NextNumber(0, 20)
	f.skin = {}
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Skin") then f.skin[d] = d:GetAttribute("Skin") end
	end
	keepers[m] = f
end, function(m)
	local f = keepers[m]
	if f and f.speech then f.speech.gui:Destroy() end
	keepers[m] = nil
end)

local function myPlace() -- where your own figure stands
	local body = Players.LocalPlayer.Character
	local root = body and body:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end
local function rest(f, yes) -- a player hosts the auction: the rooster takes a break
	if (f.resting or false) == yes then return end
	f.resting = yes
	for _, r in f.limbs do
		for _, p in r.parts do p.LocalTransparencyModifier = yes and 1 or 0 end
	end
	local core = f.model:FindFirstChild("Core") -- the solid block stands in the figure itself, not in a limb
	if core then core.CanCollide = not yes end
	if yes and f.speech then f.speech.gui.Enabled = false end
end

local function keep(f, t)
	-- who is there? You come first. Another player only counts while you are away
	local range = f.kind == "rooster" and 52 or 24 -- from the farthest bid stand to the rooster it is 46
	local pos = myPlace()
	local you = pos and (pos - f.home.Position).Magnitude or 1e9
	local d = you
	if you >= range then pos, d = closest(f.home.Position) end
	if you > range + 12 then f.nextLine = math.min(f.nextLine, t + 1) end -- when you come back you get a new line
	if pos and d < range then
		if f.turns then
			local ahead = f.home:PointToObjectSpace(pos).Z
			local to = (ahead < -1.5 and 0) or (ahead > 1.5 and math.pi) or f.sideTo
			if to ~= f.sideTo and f.hop >= 1 and t - (f.hopAt or -9) > 1.5 then f.sideFrom, f.sideTo, f.hop, f.hopAt = f.side, to, 0, t end
		end
		local q = (f.base * f.limbs.Head.joint):PointToObjectSpace(pos + Vector3.new(0, 1.6, 0))
		f.yawTo = clamp(math.atan2(-q.X, -q.Z), -0.85, 0.85)
		f.pitchTo = clamp(math.atan2(q.Y, math.sqrt(q.X * q.X + q.Z * q.Z)), -0.3, 0.25)
		if d < range - 6 and t > f.nextWave then f.waveAt, f.nextWave = t, t + 16 end
		if you < range - 7 and t > f.nextLine and look() ~= "Bell" then
			local list = LINES[f.kind]
			if list then f.line = f.line % #list + 1; say(f, list[f.line], 3.6) end
			f.nextLine = t + 15
		end
	else
		if t > f.nextLook then
			f.nextLook = t + rnd:NextNumber(1.6, 4.5)
			f.yawTo, f.pitchTo = rnd:NextNumber(-0.7, 0.7), rnd:NextNumber(-0.18, 0.08)
		end
	end
end

local function moveKeeper(f, t)
	-- a little hop while turning to the other side of the stall
	if f.hop < 1 then
		f.hop = math.min((t - f.hopAt) / 0.42, 1)
		f.side = ease(f.sideFrom, f.sideTo, f.hop)
		f.base = f.home * CFrame.new(0, 0.9 * sin(f.hop * math.pi), 0) * A(0, f.side, 0)
		pose(f, "Body")
	end
	local crow = t - f.crow
	f.yaw, f.pitch = ease(f.yaw, f.yawTo, 0.16), ease(f.pitch, f.pitchTo, 0.16)
	local breath = sin(t * 1.7 + f.seed)
	if crow < 3.4 then -- the rooster crows: head up, wings beating
		local k = math.min(crow / 0.25, (3.4 - crow) / 0.4, 1)
		pose(f, "Head", 0.42 * k + sin(t * 38) * 0.03 * k, 0, 0)
		local beat = 0.9 + 0.7 * sin(t * 17)
		arms(f, 0, beat * k, 0, beat * k)
		pose(f, "Tail", 0.25 * k + sin(t * 20) * 0.08, 0, 0)
		return
	end
	pose(f, "Head", f.pitch + breath * 0.02, f.yaw, breath * 0.025)
	local w = t - f.waveAt
	local lift, swing = 0.08 + breath * 0.05, 0.06 * breath
	if w < 1.9 then -- wave with the free hand
		local k = math.min(w / 0.25, (1.9 - w) / 0.3, 1)
		lift = ease(lift, 2.15 + sin(w * 13) * 0.28, k)
	end
	local hit = 0
	local h = t - f.hit
	if h < 0.75 then hit = h < 0.4 and 1.5 * sin(h / 0.4 * math.pi / 2) or ease(1.5, -0.1, math.min((h - 0.4) / 0.1, 1)) * (h < 0.6 and 1 or (0.75 - h) / 0.15) end
	arms(f, swing, lift, -swing + hit, 0.08 + breath * 0.05)
	pose(f, "Tail", 0, sin(t * 1.3 + f.seed) * 0.2, 0)
	local spin, head = f.limbs.Spin, f.limbs.Head
	if spin and head then -- the propeller sits on the cap, so it turns with the head
		local turned = f.base * head.joint * A(0, f.yaw, 0) * A(f.pitch + breath * 0.02, 0, breath * 0.025)
		moves.place(spin, turned * head.joint:ToObjectSpace(spin.joint) * A(0, t * 7, 0))
	end
end

---------------------------------------------------------------- the ways through the market
local nodes, ways, stops = {}, {}, {}
for n, q in WALK.nodes do nodes[n] = Vector3.new(q[1], 0.12, q[2]); ways[n] = {} end
for _, e in WALK.edges do
	local a, b = string.match(e, "(%w+) (%w+)")
	table.insert(ways[a], b)
	table.insert(ways[b], a)
end
for n, q in WALK.stops do
	nodes[n] = Vector3.new(q[1], 0.12, q[2])
	stops[n] = Vector3.new(q[3][1], q[3][2], q[3][3])
	ways[n] = {}
	for a in string.gmatch(q[4], "%w+") do table.insert(ways[n], a); table.insert(ways[a], n) end
end
local function route(from, to) -- shortest way: list of node names
	local came, queue, i = { [from] = from }, { from }, 1
	while queue[i] and not came[to] do
		for _, n in ways[queue[i]] do if not came[n] then came[n] = queue[i]; table.insert(queue, n) end end
		i += 1
	end
	local path, n = {}, to
	while n ~= from and came[n] do table.insert(path, 1, n); n = came[n] end
	return path
end
local function nearestNode(pos)
	local best, dist
	for n in WALK.nodes do
		local d = (nodes[n] - pos).Magnitude
		if not dist or d < dist then best, dist = n, d end
	end
	return best
end

---------------------------------------------------------------- visitors
local walkers, order = {}, 0
local STAGE = Layout.STAGE.Position + Vector3.new(0, 14, 0)
local function seat(f) return WALK.watch[f.n] end -- only the first four visitors have one
local function called(f) -- the bell rings: run to the auction
	if not seat(f) then return end
	f.mode, f.path = "walk", route(f.goal, seat(f)[3])
	f.toSeat = true
end
each("Visitor", function(m)
	if not here(m) then return end
	local f = figure(m)
	order += 1
	f.n = m:GetAttribute("Seat") or order -- every visitor has his own place behind the benches
	f.pos = f.home.Position * Vector3.new(1, 0, 1) + Vector3.new(0, 0.12, 0)
	f.lane = Vector3.new(rnd:NextNumber(-2.5, 2.5), 0, rnd:NextNumber(-1.8, 1.8)) -- so two visitors never walk in exactly the same place
	f.at = nearestNode(f.pos)
	f.goal, f.path, f.mode = f.at, {}, "walk"
	f.head, f.headTo, f.step, f.speed, f.yaw = 0, 0, rnd:NextNumber(0, 6), 0, 0
	f.pace = rnd:NextNumber(5.8, 7.4)
	f.cheer, f.nextCheer, f.wait, f.untilT, f.drawn = -9, 0, 0, 0, 0
	walkers[m] = f
	if look() ~= "Day" then called(f) end -- he loaded late: the bell has already rung
end, function(m) walkers[m] = nil end)

local function nextGoal(f)
	if #f.path > 0 then f.last = f.at; return table.remove(f.path, 1) end
	local list = {}
	for _, n in ways[f.at] do if n ~= f.last then table.insert(list, n); if stops[n] then table.insert(list, n) end end end
	f.last = f.at
	return #list > 0 and list[rnd:NextInteger(1, #list)] or ways[f.at][1]
end
local function think(f, t, dt)
	if f.mode == "watch" then
		if not f.toSeat then f.mode, f.goal, f.path = "walk", seat(f)[3], {} end
		if t > f.nextCheer then f.cheer, f.nextCheer = t, t + rnd:NextNumber(4, 11) end
		f.speed = 0
		return
	elseif f.mode == "stop" then
		f.speed = 0
		if t > f.untilT or f.toSeat then f.mode = "walk"; f.goal = nextGoal(f) end
		return
	end
	local q = f.toSeat and #f.path == 0 and f.at == f.goal and seat(f) or nil
	local target = q and Vector3.new(q[1], 0.12, q[2]) or nodes[f.goal] + (stops[f.goal] and Vector3.zero or f.lane)
	local way = (target - f.pos) * Vector3.new(1, 0, 1)
	local left = way.Magnitude
	-- polite: stand still for a moment when a player is right in front
	local pos = f.near
	if pos and t > f.wait then
		local d = (pos - f.pos) * Vector3.new(1, 0, 1)
		if d.Magnitude < 3.6 and left > 0.1 and d:Dot(way) > 0 then f.wait = t + 3; f.pause = t + 1.2 end
	end
	local want = (f.pause and t < f.pause) and 0 or (f.toSeat and 15 or f.pace)
	f.speed = ease(f.speed, want, math.min(dt * 6, 1))
	local go = f.speed * dt
	if left <= math.max(go, 0.15) then
		f.pos = target
		if q then f.mode, f.look = "watch", STAGE; f.nextCheer = t + rnd:NextNumber(0.2, 3); return end
		f.at = f.goal
		if stops[f.goal] and not f.toSeat then
			f.mode, f.look, f.untilT = "stop", stops[f.goal], t + rnd:NextNumber(3.5, 8)
			if rnd:NextNumber() < 0.3 then f.cheer = t + 0.8 end
		elseif not (f.toSeat and #f.path == 0) then
			f.goal = nextGoal(f)
		end
	else
		f.pos += way.Unit * go
		f.look = f.pos + way
		f.step += go
	end
end
local function draw(f, t, dt, near)
	local d = f.look and (f.look - f.pos) * Vector3.new(1, 0, 1) or Vector3.zAxis
	if d.Magnitude > 0.05 then f.head = turnTo(f.head, math.atan2(-d.X, -d.Z), math.min(dt * 7, 1)) end
	local walk = clamp(f.speed / 5, 0, 1.25)
	local s = sin(f.step * 1.15)
	local cheer = t - f.cheer
	local up = cheer > 0 and cheer < 1.5 and math.min(cheer / 0.2, (1.5 - cheer) / 0.25, 1) or 0
	local hop = abs(cos(f.step * 1.15)) * 0.22 * walk + (up > 0 and abs(sin(cheer * 8.4)) * 0.7 * up or 0)
	f.base = CFrame.new(f.pos + Vector3.new(0, hop, 0)) * A(0, f.head, 0) * A(0, 0, s * 0.05 * walk)
	pose(f, "Body")
	-- standing visitors look around
	local idle = 1 - math.min(walk, 1)
	pose(f, "Head", (f.mode == "watch" and 0.16 or 0.04 * sin(t * 1.3 + f.n)) * idle, sin(t * 0.8 + f.n * 2) * 0.35 * idle, 0)
	local swing = s * 0.62 * walk
	pose(f, "LegL", swing)
	pose(f, "LegR", -swing)
	arms(f, -swing * 0.8, 0.07 + up * (2.5 + 0.2 * sin(t * 16)), swing * 0.8, 0.07 + up * (2.5 - 0.2 * sin(t * 16)))
end

---------------------------------------------------------------- cardboard guests
local cutouts = {}
each("Cutout", function(m)
	if not here(m) then return end
	local f = { all = rig(m), paddle = nil, nextTurn = 0, turn = 0, turnGoal = 0, wobble = -9, nextWobble = 0 }
	local p = m:FindFirstChild("Paddle")
	if p then
		f.paddle = rig(p)
		f.joint = f.all.home:ToObjectSpace(f.paddle.home)
		-- the paddle moves on its own: take its parts out of the big group
		local own = {}
		for _, q in f.paddle.parts do own[q] = true end
		for i = #f.all.parts, 1, -1 do if own[f.all.parts[i]] then table.remove(f.all.parts, i); table.remove(f.all.rel, i) end end
	end
	cutouts[m] = f
end, function(m) cutouts[m] = nil end)
local function moveCutout(f, t, show)
	if show then
		if t > f.nextWobble then f.wobble, f.nextWobble = t, t + rnd:NextNumber(3, 9) end
		if t > f.nextTurn then f.turnGoal += math.pi; f.nextTurn = t + rnd:NextNumber(3, 8) end
	end
	local k = t - f.wobble
	local tilt = k < 1.6 and sin(k * 11) * 0.09 * (1 - k / 1.6) or 0
	if tilt == 0 and f.still and abs(f.turnGoal - f.turn) < 0.01 then return end
	f.still = tilt == 0
	f.turn = ease(f.turn, f.turnGoal, 0.22)
	local base = f.all.home * A(0, 0, tilt)
	moves.place(f.all, base)
	if f.paddle then moves.place(f.paddle, base * f.joint * A(0, f.turn, 0)) end
end

---------------------------------------------------------------- the bell
local seen = look()
local function onLook()
	local now, t = look(), os.clock()
	if now == seen then return end
	seen = now
	for _, f in keepers do
		if f.kind == "rooster" and now == "Bell" and not f.resting then f.crow = t; say(f, CROW, 5) end
		if now == "Night" then f.nextHit = t + 4 end
	end
	for _, f in walkers do
		if now == "Day" then f.toSeat = false elseif not f.toSeat then called(f) end
	end
end
workspace:GetAttributeChangedSignal("Look"):Connect(onLook)
Players.LocalPlayer:GetAttributeChangedSignal("Learning"):Connect(onLook)

---------------------------------------------------------------- one loop for everything
local slow, last, skinAt, hue = 0, os.clock(), 0, 0
local EIGHT = { 170, 45, 330, 265, 95, 210, 20, 120 } -- colour circle of the chameleon, in degrees
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	if t - last < 1 / 32 then return end -- 30 times a second is enough
	local dt = math.min(t - last, 0.1)
	last = t
	local eye = workspace.CurrentCamera.CFrame.Position
	local check = t > slow
	if check then slow = t + 0.2 end
	for _, f in keepers do
		local d = (f.eye - eye).Magnitude
		if check and f.kind == "rooster" then rest(f, (workspace:GetAttribute("Host") or "") ~= "") end
		if d < (f.kind == "rooster" and 130 or 75) and not f.resting then
			if check then
				keep(f, t)
				if f.kind == "rooster" and look() == "Night" and t > f.nextHit then f.hit, f.nextHit = t, t + rnd:NextNumber(5, 10) end
			end
			moveKeeper(f, t)
		end
	end
	if t > skinAt then
		skinAt = t + 0.15
		hue += 0.15 / 7 -- a new colour every seven seconds
		local a, b = EIGHT[math.floor(hue) % 8 + 1], EIGHT[math.floor(hue + 1) % 8 + 1]
		local k = clamp((hue % 1 - 0.55) / 0.45, 0, 1)
		local ca, cb = Color3.fromHSV(a / 360, 0.72, 0.86), Color3.fromHSV(b / 360, 0.72, 0.86)
		if k > 0 then
			local c = ca:Lerp(cb, k)
			for _, f in keepers do
				if next(f.skin) and (f.eye - eye).Magnitude < 70 then
					for p, s in f.skin do p.Color = s <= 1 and Color3.new(c.R * s, c.G * s, c.B * s) or c:Lerp(Color3.new(1, 1, 1), s - 1) end
				end
			end
		end
	end
	for _, f in walkers do
		if check then f.near = closest(f.pos) end
		think(f, t, dt)
		local d = (f.pos - eye).Magnitude
		if d < 80 or (d < 240 and t - f.drawn > 0.066) then
			draw(f, t, t - f.drawn < 0.5 and t - f.drawn or dt, d < 80)
			f.drawn = t
		end
	end
	local open = look() == "Night"
	for _, f in cutouts do
		if (f.all.home.Position - eye).Magnitude < 90 then moveCutout(f, t, open) end
	end
	moves.flush()
end)
