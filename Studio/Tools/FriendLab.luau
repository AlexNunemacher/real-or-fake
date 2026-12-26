--[[
	REAL OR FAKE - several real players at once, all on this PC. A tool, nothing of it is in the game.

	Roblox's StudioTestService starts a server with 1 to 8 devices inside one Studio. Each device runs the real game. This module sits on every device and does what the server says:
	press a key, walk, read the screen, play a whole auction alone, go home in the middle of it.

	In Edit:                           return Ready.play({ friends = 2 })       (Studio/Tools/Ready.luau) puts everything in and starts the server with 2 players.
	                                   Never more at once on this PC: the server and each player are a whole Studio of about 2.6 GB. Save and reopen the place first
	On the server (datamodel Server):  local F = require(game:GetService("ReplicatedStorage").FriendLab)
	    return F.who()                            who is here, which shop, how many coins
	    return F.ask("Player2", "see", "Hud")     one of them does something and tells what came out
	    return F.all("state")                     all of them at the same moment
	    return F.logs()                           errors and warnings of the server and of every device
	    return F.door("learned", "Player2: item bleepo Good")      orders of Server/Door, one after the other
	    return F.cost(5)                          how much work the server has, measured for 5 seconds
	    F.more(1)                                 one more player comes, only after somebody has left
	    F.stop()                                  the end. Afterwards Ready.save() as always

	What they can do
	    keys, "X", 1, "T", 0.5, "E"     presses keys, a number waits so many seconds. The way of a real key press (a scriptable InputBinding on the key's action)
	    see, layer    buttons, layer    help    state    near, studs         the same as in PlayLab
	    walk, x, y, z, seconds          walks there. put, x, y, z            stands there at once
	    prompt, name                    presses a button that floats in the market (names: near)
	    ask, "send", { uid = "..." }    a wish to the server, as section 5 of the contract says
	    me                              coins, shop, items ...               signs, x, y, z, studs      what stands on signs around this place, as this device shows it
	    rec, from                       everything the server has told him since number from (lot, lotMe, toast, results ...)
	    auto, { call = "real" or "fake" or "odd" (every second one), bids = 2, every = 1.5, from = 1, out = true, ready = true, throw = "rose" }     plays every auction alone from now on. auto alone: stops it
	    leave                           goes home, like somebody who closes the app
]]
local HttpService, LogService, Players, RunService = game:GetService("HttpService"), game:GetService("LogService"), game:GetService("Players"), game:GetService("RunService")
local RS = game:GetService("ReplicatedStorage")
local WIRE = "LabWire" -- RemoteEvent. Ready.play puts it in
local F = { patience = 25 }

local function json(v) local ok, s = pcall(HttpService.JSONEncode, HttpService, v); return ok and s or tostring(v) end
local function bad() -- errors and warnings of this side
	local out, last, n = {}, nil, 0
	for _, q in LogService:GetLogHistory() do
		if q.messageType == Enum.MessageType.MessageError or q.messageType == Enum.MessageType.MessageWarning then
			if q.message == last then n += 1; continue end
			if n > 0 then out[#out] ..= "   x" .. n + 1 end
			last, n = q.message, 0
			table.insert(out, (q.messageType == Enum.MessageType.MessageError and "ERROR " or "warning ") .. string.sub(q.message, 1, 600))
		end
	end
	if n > 0 then out[#out] ..= "   x" .. n + 1 end
	return #out > 0 and table.concat(out, "\n") or "nothing"
end

---------------------------------------------------------------- server
function F.ask(who, what, ...)
	local player = typeof(who) == "Instance" and who or Players:FindFirstChild(tostring(who))
	if not player then return "nobody has the name " .. tostring(who) end
	local id, done, answer = HttpService:GenerateGUID(false), false, nil
	local c = RS[WIRE].OnServerEvent:Connect(function(p, i, text) if p == player and i == id then done, answer = true, text end end)
	RS[WIRE]:FireClient(player, id, what, ...)
	local t = os.clock()
	while not done and player.Parent and os.clock() - t < F.patience do task.wait(0.03) end
	c:Disconnect()
	return done and answer or player.Parent and "no answer" or "gone"
end
function F.all(what, ...)
	local out, left, more = {}, 0, table.pack(...)
	for _, p in Players:GetPlayers() do
		left += 1
		task.spawn(function() out[p.Name] = F.ask(p, what, table.unpack(more, 1, more.n)); left -= 1 end)
	end
	while left > 0 do task.wait(0.03) end
	local list = {}
	for name, text in out do table.insert(list, "== " .. name .. "\n" .. text) end
	table.sort(list)
	return table.concat(list, "\n")
end
function F.who()
	local out = { string.format("day %s, %s, %.0f seconds left, clock waits: %s", tostring(workspace:GetAttribute("Day")), tostring(workspace:GetAttribute("Phase")), (workspace:GetAttribute("PhaseEnds") or 0) - workspace:GetServerTimeNow(), tostring(workspace:GetAttribute("Waits"))) }
	for _, p in Players:GetPlayers() do
		local list = {}
		for k, v in p:GetAttributes() do table.insert(list, k .. " = " .. tostring(v)) end
		table.sort(list)
		local stats, at = p:FindFirstChild("leaderstats"), p.Character and p.Character:GetPivot().Position
		table.insert(out, string.format("%s (%d): %s | %s coins | at %s", p.Name, p.UserId, table.concat(list, ", "), stats and stats:FindFirstChild("Coins") and tostring(stats.Coins.Value) or "?", at and string.format("%d, %d, %d", at.X, at.Y, at.Z) or "nowhere"))
	end
	return table.concat(out, "\n")
end
function F.logs() return "== server\n" .. bad() .. "\n" .. F.all("log") end
function F.door(...)
	local out = {}
	for _, text in { ... } do
		workspace:SetAttribute("Done", nil)
		workspace:SetAttribute("Do", text)
		local t = os.clock()
		while workspace:GetAttribute("Done") == nil and os.clock() - t < 5 do task.wait() end
		table.insert(out, text .. "  ->  " .. tostring(workspace:GetAttribute("Done")))
	end
	return table.concat(out, "\n")
end
function F.cost(seconds)
	local Stats, n, sum, worst, late, t = game:GetService("Stats"), 0, 0, 0, 0, os.clock()
	while os.clock() - t < (seconds or 5) do
		late = math.max(late, RunService.Heartbeat:Wait())
		n += 1; sum += Stats.HeartbeatTime; worst = math.max(worst, Stats.HeartbeatTime)
	end
	return string.format("%d players: %.0f steps a second, one takes %.1f ms, the slowest %.1f ms, the longest pause %.0f ms, %d MB", #Players:GetPlayers(), n / (os.clock() - t), sum / n * 1000, worst * 1000, late * 1000, Stats:GetTotalMemoryUsageMb())
end
function F.more(n)
	if #Players:GetPlayers() + (n or 1) > 2 then return "somebody has to leave first: more than 2 are too much for this PC" end
	(game:GetService("StudioTestService") :: any):AddPlayers(n or 1)
	return "they are coming"
end
function F.stop() (game:GetService("StudioTestService") :: any):EndTest("stopped") return "the end" end

---------------------------------------------------------------- device
local OPS, rec, now, auto = {}, {}, {}, nil
local me = Players.LocalPlayer
local function lab() return require(RS:WaitForChild("PlayLab")) :: any end
local function mod(name) return require(me.PlayerScripts:WaitForChild("Game"):WaitForChild(name)) :: any end -- the copy the running game has
local function press(name)
	local keys = RS:FindFirstChild("ScreenButtons")
	local a = keys and keys:FindFirstChild(name)
	if not a then return false end
	local finger = a:FindFirstChild("Friend") :: InputBinding?
	if not finger then
		local b = Instance.new("InputBinding")
		b.Name, b.Type, b.Parent = "Friend", Enum.InputBindingType.Scriptable, a
		finger = b
		task.wait() -- in the moment when it is made it does not work yet
	end
	local f = finger :: any
	f:Fire(true); task.wait(0.05); f:Fire(false)
	return true
end
function OPS.keys(...)
	local out = {}
	for _, k in { ... } do
		if type(k) == "number" then task.wait(k) else table.insert(out, k .. (press(k) and "" or " (no button has it now)")) end
	end
	return table.concat(out, " ")
end
function OPS.see(layer) return lab().see(layer) end
function OPS.buttons(layer) return lab().buttons(layer) end
function OPS.help(s) return lab().help(s) end
function OPS.state() return lab().state() end
function OPS.near(far) return lab().near(far) end
function OPS.log() return bad() end
local function body() return me.Character and me.Character:FindFirstChildOfClass("Humanoid"), me.Character and me.Character:FindFirstChild("HumanoidRootPart") end
local function where() local _, r = body(); return r and string.format("at %.1f, %.1f, %.1f", r.Position.X, r.Position.Y, r.Position.Z) or "nowhere" end
function OPS.walk(x, y, z, seconds)
	local t, to = os.clock(), Vector3.new(x, y, z)
	while os.clock() - t < (seconds or 12) do
		local h, r = body()
		if not h or not r then return "no figure" end
		if ((r.Position - to) * Vector3.new(1, 0, 1)).Magnitude < 2.5 then break end
		h:MoveTo(to); task.wait(0.15)
	end
	return where()
end
function OPS.put(x, y, z)
	if me.Character then me.Character:PivotTo(CFrame.new(x, y, z)) end
	task.wait(0.3)
	return where()
end
function OPS.prompt(name)
	local home = workspace:FindFirstChild("GamePrompts")
	local x = home and home:FindFirstChild(name)
	local q = x and x:FindFirstChildWhichIsA("ProximityPrompt", true)
	if not q then return "there is no button " .. tostring(name) end
	q:InputHoldBegin(); task.wait(q.HoldDuration + 0.1); q:InputHoldEnd()
	return "pressed" .. (q.Enabled and "" or " (it is switched off)")
end
function OPS.ask(name, data)
	local ok, answer = (require(RS.Game.Net) :: any).ask(name, data)
	return tostring(ok) .. " " .. json(answer)
end
function OPS.me()
	local State = mod("State")
	local m, items = State.me, {}
	for uid, v in State.items do table.insert(items, string.format("%s %s at %s, price %s, state %s, paid %s%s", uid, tostring(v.id), tostring(v.at), tostring(v.price), tostring(v.state), tostring(v.paid), v.trophy and ", TROPHY" or "")) end
	table.sort(items)
	return json({ coins = m.coins, eye = m.eye, shop = m.shop, plot = m.plot, send = m.send, extra = m.extra, stats = m.stats }) .. "\n" .. table.concat(items, "\n")
end
function OPS.signs(x, y, z, far)
	local at, out = Vector3.new(x, y, z), {}
	for _, g in workspace:GetDescendants() do
		if g:IsA("SurfaceGui") or g:IsA("BillboardGui") then
			local p = g.Adornee or g.Parent
			local pos = p and p:IsA("BasePart") and p.Position or p and p:IsA("Attachment") and p.WorldPosition
			if pos and (pos - at).Magnitude < (far or 25) and g.Enabled then
				local words = {}
				for _, t in g:GetDescendants() do if t:IsA("TextLabel") and t.Visible and t.Text ~= "" and t.TextTransparency < 0.9 then table.insert(words, (string.gsub(t.Text, "\n", " / "))) end end
				if #words > 0 then table.insert(out, string.format("%d, %d, %d  %s", pos.X, pos.Y, pos.Z, table.concat(words, " | "))) end
			end
		end
	end
	table.sort(out)
	return table.concat(out, "\n")
end
function OPS.rec(from)
	local out = {}
	for i = math.max(from or 1, 1), #rec do table.insert(out, i .. "  " .. rec[i]) end
	return table.concat(out, "\n")
end
function OPS.leave()
	local S = game:GetService("StudioTestService") :: any
	if not S:CanLeaveTest() then return "he may not leave" end
	task.delay(0.2, function() S:LeaveTest() end)
	return "bye"
end

local SHORT = { -- true: everything
	lot = { "n", "of", "stage", "id", "seller", "line", "calls", "callers", "top", "topName", "special", "truth", "busted", "ran", "price", "winner", "fooled", "caught" },
	lotMe = { "n", "call", "skip", "lead", "purse", "row", "mine", "left", "right", "coins", "refund", "won", "easy" },
	results = true, toast = true, sold = true, back = true, rank = true, throw = true, open = true, away = true, tut = true,
}
local function note(name, data)
	local what = SHORT[name]
	if not what then return end
	local text = data
	if type(what) == "table" and type(data) == "table" then text = {}; for _, k in what do text[k] = data[k] end end
	table.insert(rec, string.format("%.2f %s %s", workspace:GetServerTimeNow() % 10000, name, string.sub(json(text), 1, 400)))
end

function OPS.auto(o)
	auto = o
	if not o then return "he plays himself again" end
	task.spawn(function()
		local key, since, did = "", 0, {}
		while auto == o do
			task.wait(0.1)
			local lot, mine = now.lot, now.lotMe
			local phase = workspace:GetAttribute("Phase")
			local k = tostring(phase) .. (lot and lot.stage and lot.n and string.format(" %s %d", lot.stage, lot.n) or "")
			if k ~= key then key, since, did = k, os.clock(), {} end
			local t = os.clock() - since
			local function once(what, at, fn) if not did[what] and t >= at then did[what] = true; fn() end end
			if phase == "Bell" then
				once("go", o.go or 2, function() press("X"); task.wait(0.6); press("E") end)
				once("stand", (o.go or 2) + 6, function() if not now.lotMe then (require(RS.Game.Net) :: any).ask("stand") end end)
			elseif phase == "Auction" and lot and mine then
				if lot.stage == "inspect" then
					if mine.mine then once("say", 2, function() press("One") end)
					else
						local fake = o.call == "fake" or o.call == "odd" and lot.n % 2 == 1
						if o.call then once("call", o.think or 3, function() press(fake and "F" or "R") end) end
						if o.ready then once("ready", (o.think or 3) + 1.2, function() press("X") end) end
					end
				elseif lot.stage == "bid" and not mine.mine then
					for i = 1, o.bids or 0 do once("bid" .. i, (o.from or 1) + (i - 1) * (o.every or 1.5), function() if not (now.lotMe and now.lotMe.lead) then press("E") end end) end
					if o.out then once("out", (o.from or 1) + (o.bids or 0) * (o.every or 1.5) + 1, function() press("X") end) end
				elseif lot.stage == "reveal" then
					if o.throw then once("throw", 5, function() (require(RS.Game.Net) :: any).ask("throw", { what = o.throw }) end) end
					once("next", o.next or 6, function() press("E") end)
				end
			elseif phase == "Results" then once("nice", 4, function() press("E") end) end
		end
	end)
	return "he plays every auction alone now"
end

function F.listen() -- FriendStart (StarterPlayerScripts) calls this on every device
	local wire = RS:WaitForChild(WIRE)
	wire.OnClientEvent:Connect(function(id, what, ...)
		local fn = OPS[what]
		local ok, answer = pcall(fn or function() return "he cannot do that: " .. tostring(what) end, ...)
		wire:FireServer(id, (ok and "" or "ERROR ") .. tostring(answer))
	end)
	while not me:GetAttribute("Ready") do task.wait(0.1) end -- not earlier: what came before the first listener would be told to me and not to the game
	local State = mod("State")
	now.lot, now.lotMe = State.lot, State.lotMe
	RS:WaitForChild("GameNet"):WaitForChild("Event").OnClientEvent:Connect(function(name, data)
		if name == "lot" or name == "lotMe" then now[name] = data or nil end
		note(name, data)
	end)
	table.insert(rec, string.format("%.2f ready", workspace:GetServerTimeNow() % 10000))
end

return F
