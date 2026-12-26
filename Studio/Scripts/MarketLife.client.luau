--[[
	REAL OR FAKE - makes the market move. Runs on each player's own device and changes nothing for others.

	Reads from workspace (the server writes these):
	  Look         "Day", "Bell" or "Night"   the light fades to that look
	  NextAuction  server time when the next auction starts
	  Waits        true: only beginners are here, the shop time stands still. The signs say SOON! instead of a time
	  DayLength    seconds of one market day (the big clock turns once per day)
	  Host         name of the player who hosts the next auction, or nothing
	  HostLights   the colors that he has chosen for the bulbs and the beams of the stage (Config.SHOW.lights), or nothing

	Moves: light and sky, lamps, the fake moon on its ropes, market clock, sign bulbs, floor arrows to the auction, waterfall,
	balloons, pigeons, the cat's tail, the robots of the "not a" fake factory, countdown on the stage screen, and shops that
	build themselves brick by brick when they reach a new level (Server/Shops of the game code).
	Shopkeepers and visitors have their own script: MarketFolk.
	Everything is found by its tag, so new copies work by themselves.
]]
local CollectionService = game:GetService("CollectionService")
local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Tools = require(ReplicatedStorage:WaitForChild("MarketTools"))
local each, here, rig, closest = Tools.each, Tools.here, Tools.rig, Tools.closest
local moves = Tools.mover()
local place = moves.place
local Light = require(ReplicatedStorage:WaitForChild("MarketLight"))
local skies = ReplicatedStorage:WaitForChild("Skies")
local NEAR = 260 -- things farther away than this stand still

local function tween(obj, seconds, props, style, dir)
	local tw = TweenService:Create(obj, TweenInfo.new(seconds, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut), props)
	tw:Play()
	return tw
end

------------------------------------------------------------------ light: Day, Bell, Night
local fading = {} -- light changes that are still running. A new look stops them, otherwise the old one would win
local function fade(...)
	local tw = tween(...)
	fading[tw] = true
	tw.Completed:Once(function() fading[tw] = nil end)
end
local lampsOn = false
for _, tag in Light.NIGHT_TAGS do each(tag, function(l) l.Enabled = lampsOn end) end
local function setLamps(on, inTurn)
	if lampsOn == on then return end
	lampsOn = on
	for _, tag in Light.NIGHT_TAGS do
		for i, l in CollectionService:GetTagged(tag) do
			if inTurn then task.delay(i % 4 * 0.16, function() l.Enabled = lampsOn end) else l.Enabled = on end
		end
	end
end

local change = 0
local moon -- set further down: lowers or lifts the fake moon
local function show(name, seconds)
	local p = Light.PRESETS[name]
	if not p then return end
	change += 1
	local mine = change
	for tw in table.clone(fading) do tw:Cancel() end
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if sky and sky.Name == p.sky then
		fade(Lighting, seconds, p.Lighting)
		for e, class in Light.EFFECTS do fade(Light.effect(e, class), seconds, p[e]) end
		setLamps(p.lamps, seconds > 0)
		return
	end
	-- another sky picture: a short blink hides the swap
	if seconds > 0 then
		fade(Lighting, 0.7, { ExposureCompensation = -4 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.7)
		if change ~= mine then return end
	end
	local new = skies:FindFirstChild(p.sky)
	if new then
		for _, s in Lighting:GetChildren() do if s:IsA("Sky") then s:Destroy() end end
		new:Clone().Parent = Lighting
	end
	for k, v in p.Lighting do if k ~= "ExposureCompensation" then Lighting[k] = v end end
	for e, class in Light.EFFECTS do local x = Light.effect(e, class); for k, v in p[e] do x[k] = v end end
	setLamps(p.lamps, seconds > 0)
	moon(p.sky == "Night", seconds > 0)
	fade(Lighting, seconds > 0 and 1.6 or 0, { ExposureCompensation = p.Lighting.ExposureCompensation }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
end
local BLINK = 2.3 -- seconds: so long that blink takes. The lights go out while the bell counts its last seconds, and with the first item they are on again
local function look()
	if Players.LocalPlayer:GetAttribute("Learning") then return "Day" end -- in his first lesson it stays day for him, whatever the others do
	local now, starts = workspace:GetAttribute("Look") or "Day", workspace:GetAttribute("NextAuction")
	return now == "Bell" and starts and starts - workspace:GetServerTimeNow() < BLINK and "Night" or now
end
task.spawn(function() ContentProvider:PreloadAsync(skies:GetChildren()) end)

------------------------------------------------------------------ the market clock turns once per market day, 12 = the bell
local hands = {}
each("ClockHand", function(h) hands[h] = true end, function(h) hands[h] = nil end)
local countdown = {}
each("AuctionCountdown", function(p) countdown[p] = true end, function(p) countdown[p] = nil end)
local titles = {} -- the word below that countdown
each("AuctionTitle", function(p) titles[p] = true end, function(p) titles[p] = nil end)
local lines = {} -- the long line above the AUCTION sign
each("AuctionLine", function(p) lines[p] = true end, function(p) lines[p] = nil end)
local times = {} -- small signs that show only the time, for example on the signpost at the arrival
each("AuctionTime", function(p) times[p] = true end, function(p) times[p] = nil end)
local words = {} -- the word above that time
each("AuctionWord", function(p) words[p] = true end, function(p) words[p] = nil end)
local function write(places, str) -- writes only when OUR text changes: during the auction the game code can put its own words on the screens
	for p, before in places do
		if before ~= str then
			local label = p:FindFirstChildWhichIsA("TextLabel", true)
			if label then label.Text = str; places[p] = str end
		end
	end
end
local function tickClock()
	local nextAt, len = workspace:GetAttribute("NextAuction"), workspace:GetAttribute("DayLength")
	if not (nextAt and len and len > 0) then return end
	local left = nextAt - workspace:GetServerTimeNow()
	local part = 1 - (left % len) / len
	local day = (workspace:GetAttribute("Day") or 1) + (left < 0 and 1 or 0) -- the day number changes after the auction, the hands pass 12 before it
	for h in hands do
		local centre, arm = h:GetAttribute("Clock"), h:GetAttribute("Arm")
		if centre and arm then
			local turn = h.Name == "HourHand" and (day % 12 + part) * 30 or part * 360
			tween(h, 0.25, { CFrame = centre * CFrame.Angles(0, 0, -math.rad(turn)) * CFrame.new(arm) }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		end
	end
	local open, host = workspace:GetAttribute("Look") == "Night", workspace:GetAttribute("Host") -- the signs tell everybody the truth
	local over = open and workspace:GetAttribute("Phase") == "Results" -- still night, but all items are sold (Server/Clock)
	local waits = not open and workspace:GetAttribute("Waits") -- only beginners are here: the time stands still, and nobody knows for how long
	local clock = waits and "SOON!" or string.format("%d:%02d", math.max(left, 0) // 60, math.max(left, 0) % 60)
	local now = over and "OVER!" or open and "OPEN!" or clock
	write(titles, over and "SEE YOU SOON!" or open and "COME IN!" or waits and "GET READY!" or "TO GO") -- stands below the time. During the auction the game writes here (Client/Stage)
	write(countdown, now)
	write(times, now)
	write(words, open and "AUCTION IS" or waits and "AUCTION" or "AUCTION IN")
	write(lines, over and "THE AUCTION IS OVER!" or host and host ~= "" and "HOST: " .. string.upper(host) or open and "THE AUCTION IS OPEN!" or waits and "THE AUCTION COMES SOON!" or "AUCTION IN " .. clock)
end

------------------------------------------------------------------ the round emblem behind the auction item: quiet until the game says what the item was
-- server: workspace:SetAttribute("Reveal", "REAL" or "FAKE"), and nil before the next item
local emblem = {}
local function emblemColor(p) return p:GetAttribute(p:GetAttribute("Half") == workspace:GetAttribute("Reveal") and "Bright" or "Quiet") or p.Color end
each("Emblem", function(p) emblem[p] = true; p.Color = emblemColor(p) end, function(p) emblem[p] = nil end)
workspace:GetAttributeChangedSignal("Reveal"):Connect(function()
	for p in emblem do tween(p, 0.35, { Color = emblemColor(p) }) end
end)

------------------------------------------------------------------ light bulbs that run round the auction sign
-- the host of an auction may choose the color of these bulbs and of the beams over the stage (HostLights = id in Config.SHOW.lights). The spots on the item always stay white
local bulbs, beams = {}, {}
local function chosen() -- his colors, or nil
	local id, game = workspace:GetAttribute("HostLights"), ReplicatedStorage:FindFirstChild("Game")
	for _, q in id and game and require(game:WaitForChild("Config")).SHOW.lights or {} do
		if q.id == id then
			local out = {}
			for i, c in q.colors do out[i] = Color3.fromRGB(table.unpack(c)) end
			return out
		end
	end
	return nil
end
local function dye(p, b, list)
	b.on = list and list[b.i % #list + 1] or b.home
	b.off = b.on:Lerp(Color3.new(0.1, 0.05, 0.12), 0.72)
	p.Color = b.lit and b.on or b.off
end
local function dyeBeam(b, q, list) b.Color = list and ColorSequence.new(list[q.i % #list + 1]) or q.home end
each("MarqueeBulb", function(p)
	bulbs[p] = { i = p:GetAttribute("I") or 0, home = p.Color, lit = true }
	dye(p, bulbs[p], chosen())
end, function(p) bulbs[p] = nil end)
local beamCount = 0
each("StageBeam", function(b)
	beamCount += 1
	beams[b] = { i = beamCount, home = b.Color }
	dyeBeam(b, beams[b], chosen())
end, function(b) beams[b] = nil end)
workspace:GetAttributeChangedSignal("HostLights"):Connect(function()
	local list = chosen()
	for p, b in bulbs do dye(p, b, list) end
	for b, q in beams do dyeBeam(b, q, list) end
end)
local step = 0
local function runBulbs()
	step += 1
	local day = look() == "Day"
	for p, b in bulbs do
		local lit
		if day then lit = (b.i + step) % 2 == 0 else lit = (b.i + step) % 4 ~= 0 end
		if lit ~= b.lit then b.lit = lit; p.Color = lit and b.on or b.off end
	end
end

------------------------------------------------------------------ the bell rings: arrows on the floor run towards the stage
local arrows, arrowsOn, arrowTurn = {}, false, 0
local function setArrows(on)
	if on == arrowsOn then return end
	arrowsOn = on
	arrowTurn += 1
	local mine = arrowTurn
	for b in arrows do
		local w = on and (b:GetAttribute("Wide") or 5) or 0
		if on then b.Width0, b.Width1, b.Enabled = 0, 0, true end
		tween(b, on and 0.7 or 0.5, { Width0 = w, Width1 = w }, on and Enum.EasingStyle.Back or Enum.EasingStyle.Quad, on and Enum.EasingDirection.Out or Enum.EasingDirection.In)
	end
	if not on then task.delay(0.6, function() if arrowTurn == mine then for b in arrows do b.Enabled = false end end end) end
end
each("BellArrow", function(b) arrows[b] = true; b.Enabled = arrowsOn end, function(b) arrows[b] = nil end)
local YARD, arrowsEnd = require(ReplicatedStorage:WaitForChild("MarketLayout")).STAGE.Position, math.huge -- the middle of the stage front
local function guide() -- on with the bell, also for somebody who joins while the auction is running
	local now = look()
	setArrows(now ~= "Day")
	arrowsEnd = now == "Night" and os.clock() + 60 or math.huge
end
local function watchArrows(t) -- off when you have arrived, or one minute after the auction has opened
	if not arrowsOn or look() ~= "Night" then return end
	local root = Players.LocalPlayer.Character and Players.LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
	if t > arrowsEnd or root and (root.Position - YARD).Magnitude < 60 then setArrows(false) end
end

------------------------------------------------------------------ groups of parts that move as one
local water = {}
local rnd = Random.new(7)
each("WaterFlow", function(p) water[p] = { home = p.CFrame, speed = rnd:NextNumber(3.2, 5), off = rnd:NextNumber() } end, function(p) water[p] = nil end)

local balloons = {}
each("Drift", function(m) if here(m) then local r = rig(m); r.seed = rnd:NextNumber(0, 60); balloons[m] = r end end, function(m) balloons[m] = nil end)

local pigeons = {}
each("Pigeon", function(m)
	if not here(m) then return end
	local r = rig(m)
	r.seed, r.mode, r.turn, r.bird = rnd:NextNumber(0, 20), "idle", 0, m
	pigeons[m] = r
end, function(m) pigeons[m] = nil end)

local tails = {} -- [cat] = { its tail, where it is at home }
each("Cat", function(m) local t = here(m) and m:FindFirstChild("Tail", true); if t then tails[m] = { t, t.CFrame } end end, function(m) tails[m] = nil end)

local function movePigeon(r, t)
	local home = r.home
	if r.mode == "idle" then
		local k = (t + r.seed) % 3.4
		local peck = k < 0.45 and math.sin(k / 0.45 * math.pi) or 0
		local turnTo = math.sin(math.floor((t + r.seed) / 5) * 12.9 + r.seed) * 1.4
		r.turn += (turnTo - r.turn) * 0.12
		if math.abs(r.turn - turnTo) < 0.01 and peck == 0 and r.still then return end
		r.still = peck == 0
		place(r, home * CFrame.Angles(0, r.turn, 0) * CFrame.Angles(math.rad(34) * peck, 0, 0))
	elseif r.mode == "fly" then
		local s = (t - r.t0) / 2.1
		if s >= 1 then r.mode, r.t0 = "away", t; place(r, home * CFrame.new(0, -60, 0)); return end
		local pos = home.Position + r.dir * 34 * s + Vector3.new(0, 26 * s ^ 1.4, 0)
		place(r, CFrame.lookAt(pos, pos - r.dir) * CFrame.Angles(math.rad(-14), 0, math.sin(t * 34) * 0.32))
	elseif r.mode == "back" then
		local s = math.min((t - r.t0) / 1.7, 1)
		local e = 1 - (1 - s) ^ 2
		local from = home.Position - r.dir * 16 + Vector3.new(0, 18, 0)
		local pos = from:Lerp(home.Position, e)
		place(r, CFrame.lookAt(pos, pos - r.dir) * CFrame.Angles(0, 0, math.sin(t * 30) * 0.25 * (1 - s)))
		if s >= 1 then r.mode, r.turn, r.still = "idle", 0, false end
	end
end
local function watchPigeons(t)
	for _, r in pigeons do
		if r.mode == "idle" then
			local pos, d = closest(r.home.Position)
			if d < 9 then
				local away = (r.home.Position - pos) * Vector3.new(1, 0, 1)
				r.dir = away.Magnitude > 0.1 and away.Unit or Vector3.xAxis
				r.dir = (CFrame.Angles(0, rnd:NextNumber(-0.6, 0.6), 0) * r.dir)
				r.mode, r.t0 = "fly", t + rnd:NextNumber(0, 0.18)
				r.bird:SetAttribute("Flying", t) -- only on this device: now it can be heard (World in the game code)
			end
		elseif r.mode == "away" and t - r.t0 > 12 + r.seed * 0.4 then
			local _, d = closest(r.home.Position)
			if d > 16 then r.mode, r.t0 = "back", t end
		end
	end
end

------------------------------------------------------------------ robots of the "NOT A" fake factory: out of the hatch, along the belt, hop into the crate
local belt = {}
each("BeltRobot", function(m)
	if not (m:GetAttribute("P4") and here(m)) then return end
	local r = rig(m)
	for i = 1, 4 do r[i] = m:GetAttribute("P" .. i) end
	r.a, r.b = (r[2].Position - r[1].Position).Magnitude, (r[3].Position - r[2].Position).Magnitude
	r.way = r.a + r.b + 1.3
	r.start = (m:GetAttribute("Slot") or 1) * r.way / 3
	belt[m] = r
end, function(m) belt[m] = nil end)
local function moveRobot(r, t)
	local s = (t * 1.5 + r.start) % r.way -- studs along the way
	if s < r.a then place(r, r[1]:Lerp(r[2], s / r.a))
	elseif s < r.a + r.b then place(r, r[2]:Lerp(r[3], (s - r.a) / r.b))
	else
		local k = (s - r.a - r.b) / 1.3
		place(r, r[3]:Lerp(r[4], k) + Vector3.new(0, math.sin(k * math.pi) * 3.2, 0))
	end
end

------------------------------------------------------------------ the fake moon is lowered when the auction opens and pulled up again afterwards
local moons, moonOn = {}, false
local ROPE, UP = 330, 260 -- how long the ropes are, how far it is pulled up
function moon(on, slowly)
	if on == moonOn then return end
	moonOn = on
	if on then Light.setMoon(true) end
	local t0 = slowly and os.clock() + 0.5 or -1e6
	for _, r in moons do r.t0, r.busy = t0, true end
end
each("FakeMoon", function(m)
	if not here(m) then return end
	local r = rig(m)
	r.t0 = -1e6
	r.busy = moonOn
	moons[m] = r
	Light.setMoon(moonOn)
end, function(m) moons[m] = nil end)
local function moveMoon(r, t)
	local s = math.max(t - r.t0, 0)
	local y
	if moonOn then
		local k = math.min(s / 2.4, 1) - 1
		y = UP * (1 - (1 + 2 * k ^ 3 + k ^ 2)) -- comes down, dips a little too far, settles
	else
		local k = math.min(s / 1.3, 1)
		y = UP * k * k
		if k >= 1 then r.busy = false; Light.setMoon(false) end
	end
	local swing = math.sin(t * 0.55) * (0.8 + 3 * math.exp(-s * 0.35))
	place(r, r.home * CFrame.new(0, ROPE + y, 0) * CFrame.Angles(0, 0, math.rad(swing)) * CFrame.new(0, -ROPE, 0))
end

------------------------------------------------------------------ a shop got a new building: it falls into place from the ground up
local sites = {}
local FALL, HIGH = 0.34, 9 -- seconds one brick needs, studs it falls
each("ShopBuilding", function(m)
	local at = m:GetAttribute("BuiltAt") -- written by Server/Shops. A shop that only loads late has none, or an old one
	if not at or workspace:GetServerTimeNow() - at > 6 then return end
	local signs = {}
	local function hide(d)
		if d:IsA("BasePart") then d.LocalTransparencyModifier = 1
		elseif d:IsA("SurfaceGui") and d.Enabled then d.Enabled = false; table.insert(signs, d) end
	end
	local arriving = m.DescendantAdded:Connect(hide)
	for _, d in m:GetDescendants() do hide(d) end
	local ok = here(m)
	arriving:Disconnect()
	if not ok then return end
	local r = rig(m)
	r.t0, r.left, r.signs, r.when, r.done, r.solid = os.clock(), #r.parts, signs, {}, {}, {}
	r.far = {} -- the thing on the roof: from far away only its simple copy may show up again, see ItemIdle
	for _, x in m:GetDescendants() do
		local far = x:IsA("Model") and x:HasTag("Item") and x:FindFirstChild("Far")
		for _, d in far and x:GetDescendants() or {} do if d:IsA("BasePart") and d ~= far then r.far[d] = far end end
	end
	for i, p in r.parts do
		local up = p.Position.Y - p.Size.Y / 2 -- the floor does not fall, somebody may stand on it
		r.when[i] = up < 1.1 and -1 or math.clamp(up / 32, 0, 1) * 1.5 + rnd:NextNumber(0, 0.22)
		if up >= 1.1 and p.CanCollide then r.solid[i] = true; p.CanCollide = false end -- falling bricks never push a player
	end
	sites[m] = r
	m:SetAttribute("Falling", true) -- only on this device: now it can be heard (World in the game code)
end, function(m) sites[m] = nil end)
local function buildUp(m, r, t)
	for i, p in r.parts do
		if not r.done[i] then
			local k = (t - r.t0 - r.when[i]) / FALL
			local seen = r.far[p] and r.far[p]:GetAttribute("Away") and 1 or 0
			if k >= 1 then
				r.done[i] = true
				r.left -= 1
				p.LocalTransparencyModifier = seen
				if r.solid[i] then p.CanCollide = true end
				moves.part(p, r.home * r.rel[i])
			elseif k > 0 then
				p.LocalTransparencyModifier = seen
				moves.part(p, r.home * r.rel[i] + Vector3.new(0, HIGH * (1 - k * k), 0))
			end
		end
	end
	if r.left <= 0 then
		for _, g in r.signs do g.Enabled = true end
		sites[m] = nil
	end
end

local seen = look()
local function changed()
	if look() == seen then return end
	seen = look()
	guide()
	show(seen, 3)
end
workspace:GetAttributeChangedSignal("Look"):Connect(changed)
Players.LocalPlayer:GetAttributeChangedSignal("Learning"):Connect(changed)
guide()
task.spawn(show, seen, 0)

------------------------------------------------------------------ one loop for everything
local nextSecond, nextBulb, nextWatch, nextSlow = 0, 0, 0, 0
RunService.Heartbeat:Connect(function()
	local t = os.clock()
	local eye = workspace.CurrentCamera.CFrame.Position
	if t >= nextSecond then nextSecond = t + 1; tickClock() end
	if t >= nextBulb then nextBulb = t + (look() == "Day" and 0.9 or 0.22); runBulbs() end
	if t >= nextWatch then
		nextWatch = t + 0.2
		watchPigeons(t); watchArrows(t)
		if look() ~= seen then task.spawn(changed) end -- the night begins a little before the server says so
	end
	for p, w in water do
		if (w.home.Position - eye).Magnitude < NEAR then
			moves.part(p, w.home - Vector3.new(0, (t * w.speed + w.off) % 1, 0)) -- one stud down, then back: looks endless
		end
	end
	if t >= nextSlow then -- 20 times a second is enough for slow things
		nextSlow = t + 0.05
		for _, b in balloons do
			local s = t + b.seed
			place(b, b.home * CFrame.new(math.sin(s * 0.11) * 7, math.sin(s * 0.27) * 2.4, math.cos(s * 0.09) * 5) * CFrame.Angles(0, math.sin(s * 0.07) * 0.25, 0))
		end
		for _, q in tails do
			moves.part(q[1], q[2] * CFrame.new(0, 0, 0.95) * CFrame.Angles(0, -0.45 + math.sin(t * 1.9) * 0.4, 0) * CFrame.new(0, 0, -0.95))
		end
	end
	for _, r in moons do
		if r.busy and (t - r.t0 < 6 or nextSlow == t + 0.05) then moveMoon(r, t) end
	end
	for _, r in pigeons do
		if r.mode ~= "away" and (r.home.Position - eye).Magnitude < 140 then movePigeon(r, t) end
	end
	for _, r in belt do
		if (r.home.Position - eye).Magnitude < 130 then moveRobot(r, t) end
	end
	for m, r in sites do buildUp(m, r, t) end
	moves.flush()
end)
