--[[
	REAL OR FAKE - gets the LOCAL place ready for a playtest or for saving, each in one step. In Edit, with the file server:

	local Ready = loadstring(game:GetService("HttpService"):GetAsync("http://localhost:8766/Studio/Tools/Ready.luau", true))()
	return Ready.play({ device = "iphone_17_pro" })     before Play: stops the test bench, puts the newest files in, brings PlayLab, and nothing makes a sound.
	                                                    device = nothing: the normal screen. from = "Export/trial/": plays a copy with files that are not in the real folder yet
	return Ready.play({ friends = 2 })                  the same, and then Studio starts a server with 2 real players at once. How to steer them: Studio/Tools/FriendLab.luau.
	                                                    Never more on this PC: each one is a whole Studio of about 2.6 GB. Save and reopen the place first (section 3 of the contract)
	return Ready.save({ refar = false })                before save_place: takes everything of tests and playtests out, puts the newest files in, compares every script
	                                                    with the disk and looks if the place is clean. Read the answer, then call save_place by itself.
	                                                    refar = true: makes the far copies of all collectibles new (after new shapes were uploaded, see HOW TO BUILD.md, "Shapes")
	return Ready.weak("on")                             a weak phone (simulated): little memory, low quality, and it forgets everything further than 130 studs away. Before Play
	return Ready.slow("3g")                             a bad mobile network, or "4g". Works during Play too, but then the file server is not reached:
	                                                    return loadstring(shared.ready)().slow("3g")   (Ready.play keeps the text there)
	weak and slow change settings that STAY in Studio, for every game and also after a restart. Afterwards always:  weak("off"), slow("off"), and look with "read"
]]
local H, SS, RS = game:GetService("HttpService"), game:GetService("ServerStorage"), game:GetService("ReplicatedStorage")
local S = game:GetService("StudioDeviceSimulatorService")
local BASE = "http://localhost:8766/Studio/"
local STREAM = { StreamingTargetRadius = 1024, StreamOutBehavior = Enum.StreamOutBehavior.Default } -- what the place needs
local PHONE = "samsung_galaxy_a06"
local NET = { "InboundNetworkMinDelayMs", "InboundNetworkJitterMs", "InboundNetworkLossPercent", "OutboundNetworkMinDelayMs", "OutboundNetworkJitterMs", "OutboundNetworkLossPercent" }
local NETS = { off = { 0, 0, 0, 0, 0, 0 }, ["4g"] = { 45, 20, 0.4, 55, 30, 0.5 }, ["3g"] = { 150, 70, 0.5, 180, 90, 0.5 } } -- the numbers of Roblox's own presets
local Ready = {}

local function module(path, base) -- never into the game: Studio checks every new script there and loses memory for it
	local m = Instance.new("ModuleScript")
	m.Name, m.Source = string.match(path, "(%w+)%.luau$"), H:GetAsync((base or BASE) .. path, true)
	return m
end
local function quiet() -- the test bench stops and cleans up. false = it still works
	local lab = shared.lab
	if lab and lab.busy then return false end
	shared.lab = nil
	return tostring(require(module("Tools/GameLab.luau")).clean())
end
local function out() -- the things of a playtest
	for _, name in { "PlayLab", "FriendLab", "LabWire" } do if RS:FindFirstChild(name) then RS[name]:Destroy() end end
	local start = game:GetService("StarterPlayer").StarterPlayerScripts:FindFirstChild("FriendStart")
	if start then start:Destroy() end
	for _, k in { "Quiet", "Do", "Done" } do workspace:SetAttribute(k, nil) end
end

function Ready.play(o)
	o = o or {}
	if (o.friends or 0) > 2 then return "not more than 2 at once: a full memory has crashed this PC before" end
	local said = quiet()
	if not said then return "the test bench is still busy" end
	out()
	local base = BASE .. (o.from or "")
	local list = { said, tostring(require(module("Builder/Reload.luau", base))({})) }
	table.insert(list, tostring(require(SS.MapBuilder.Install).scripts()))
	table.insert(list, tostring(require(SS.MapBuilder.GameCode).scripts()))
	module("Tools/PlayLab.luau", base).Parent = RS
	workspace:SetAttribute("Quiet", true)
	shared.ready = H:GetAsync(BASE .. "Tools/Ready.luau", true)
	if o.device then S:SetDeviceAsync(o.device) else pcall(function() S:StopSimulationAsync() end) end
	task.wait(1)
	local v = workspace.CurrentCamera.ViewportSize
	table.insert(list, string.format("ready to play, silent. The screen has %d x %d", v.X, v.Y))
	if o.friends then
		module("Tools/FriendLab.luau", base).Parent = RS
		local wire = Instance.new("RemoteEvent")
		wire.Name, wire.Parent = "LabWire", RS
		local start = Instance.new("LocalScript")
		start.Name, start.Source = "FriendStart", 'require(game:GetService("ReplicatedStorage"):WaitForChild("FriendLab")).listen()'
		start.Parent = game:GetService("StarterPlayer").StarterPlayerScripts
		shared.friends = "running"
		task.delay(0.5, function() -- it comes back only when the test is over
			local ok, answer = pcall(function() return (game:GetService("StudioTestService") :: any):ExecuteMultiplayerTestAsync(o.friends, "friends") end)
			shared.friends = (ok and "ended: " or "FAILED: ") .. tostring(answer)
		end)
		table.insert(list, "a server with " .. o.friends .. " players starts now. shared.friends tells how it ended")
	end
	return table.concat(list, "\n")
end

function Ready.save(o)
	o = o or {}
	local said = quiet()
	if not said then return "the test bench is still busy" end
	out()
	pcall(function() S:StopSimulationAsync() end)
	local list, bad = { said, tostring(require(module("Builder/Reload.luau"))({})) }, {}
	local B = SS.MapBuilder
	if o.refar then
		local Items = require(B.Collection)
		for _, root in { workspace.Map, SS.ShopLevels, SS.Collectibles, RS.GameAssets } do table.insert(list, root.Name .. ": " .. tostring(Items.refar(root))); task.wait() end
	end
	table.insert(list, tostring(require(B.Install).scripts()))
	table.insert(list, tostring(require(B.GameCode).scripts()))
	-- is it clean?
	local function want(what, is, should) if is ~= should then table.insert(bad, what .. " is " .. tostring(is) .. ", should be " .. tostring(should)) end end
	for name, v in workspace:GetAttributes() do table.insert(bad, "workspace has the attribute " .. name .. " = " .. tostring(v)) end
	for k, v in STREAM do want(k, (workspace :: any)[k], v) end
	want("StreamingEnabled", workspace.StreamingEnabled, true)
	want("FieldOfView", math.round(workspace.CurrentCamera.FieldOfView), 70)
	for _, x in workspace:GetChildren() do if not (x:IsA("Terrain") or x:IsA("Camera") or x.Name == "Map") then table.insert(bad, "workspace." .. x.Name .. " is too much") end end
	local HOME = {
		[RS] = { "Skies", "MarketLight", "MarketLayout", "MarketTools", "ItemMotion", "GameAssets", "Game" }, [SS] = { "MapBuilder", "ShopLevels", "Collectibles" },
		[game:GetService("ServerScriptService")] = { "Game" }, [game:GetService("ReplicatedFirst")] = { "Loading" }, [game:GetService("StarterGui")] = {}, [game:GetService("SoundService")] = {},
		[game:GetService("StarterPlayer").StarterPlayerScripts] = { "MarketLife", "MarketFolk", "ShopCamera", "ItemIdle", "Game" },
	}
	for home, names in HOME do
		for _, x in home:GetChildren() do if not table.find(names, x.Name) then table.insert(bad, home.Name .. "." .. x.Name .. " is too much") end end
		for _, n in names do if not home:FindFirstChild(n) then table.insert(bad, home.Name .. "." .. n .. " is missing") end end
	end
	for _, k in NET do want(k, (settings() :: any).Network[k], 0) end
	-- the same texts as on the disk?
	local same, homes = 0, require(B.GameCode).HOMES
	for path in string.gmatch(H:GetAsync(BASE .. "Game/files.txt", true), "[^\r\n]+") do
		local kind, name = string.match(path, "Game/(%w+)/([%w_]+)[%.%w]*%.luau$")
		local home = kind and homes[kind]
		if home then
			local x = home.Game:FindFirstChild(name)
			if x and x.Source == H:GetAsync(BASE .. path, true) then same += 1 else table.insert(bad, path .. (x and " has another text" or " is missing")) end
		end
	end
	table.insert(list, same .. " scripts of the game are the same as on the disk")
	table.insert(list, #bad == 0 and "CLEAN, ready for save_place" or "NOT READY:\n  " .. table.concat(bad, "\n  "))
	return table.concat(list, "\n")
end

local function read() -- what the simulated device can do
	local ok, s = pcall(function() return S:GetSimulatorStateAsync("Performance") end)
	return ok and s or nil, ok and "" or tostring(s)
end
local function words(s)
	local list = { "label " .. tostring(s.Label) }
	for k, v in s.Values do table.insert(list, k .. " = " .. tostring(v)) end
	table.sort(list)
	return table.concat(list, "\n") .. string.format("\nStreamingTargetRadius = %s, StreamOutBehavior = %s", tostring((workspace :: any).StreamingTargetRadius), tostring((workspace :: any).StreamOutBehavior))
end
local function set(list, id, value)
	local ok, err = pcall(function() S:SetSimulatorControlAsync("Performance", id, value) end)
	table.insert(list, id .. " = " .. tostring(value) .. (ok and "" or "  FAILED: " .. tostring(err)))
	task.wait(0.3)
end
function Ready.weak(what)
	local s, why = read()
	if not s then return "no simulator of the speed: " .. why end
	if what == "read" then return words(s) end
	local list = {}
	if what == "on" then
		pcall(function() (workspace :: any).StreamingTargetRadius, (workspace :: any).StreamOutBehavior = 130, Enum.StreamOutBehavior.Opportunistic end)
		if not shared.weak then -- what counts as normal is this PC without any simulated device
			pcall(function() S:StopSimulationAsync() end); task.wait(1)
			s = read() or s
			shared.weak = table.clone(s.Values)
		end
		pcall(function() S:SetDeviceAsync(PHONE) end); task.wait(1.5)
		s = read()
		set(list, "graphics-play-quality", "3")
		set(list, "memory-mode", "Manual")
		set(list, "memory-tier", s and s.Options and s.Options["memory-tier"] and s.Options["memory-tier"][1] or "2 GB")
		set(list, "memory-load", "High")
		s = read()
		return table.concat(list, "\n") .. "\nnow:\n" .. (s and words(s) or "?")
	end
	for k, v in STREAM do pcall(function() (workspace :: any)[k] = v end) end
	local was = shared.weak
	if not was then return "nothing to put back" end
	-- a phone does not know 16 GB, an Xbox does. First the memory (while it is on manual), then its mode, then the quality of the picture
	pcall(function() S:SetDeviceAsync("xbox") end); task.wait(1.5)
	set(list, "memory-mode", "Manual")
	for _, id in { "memory-tier", "memory-load", "memory-mode", "graphics-quality", "graphics-play-quality", "graphics-mode" } do if was[id] ~= nil then set(list, id, was[id]) end end
	pcall(function() S:StopSimulationAsync() end); task.wait(1)
	s = read()
	local other = {}
	for id, v in was do if s and s.Values[id] ~= v then table.insert(other, id .. " is " .. tostring(s.Values[id]) .. ", was " .. tostring(v)) end end
	if #other == 0 then shared.weak = nil end
	return table.concat(list, "\n") .. "\n" .. (#other == 0 and "everything is as before" or "NOT the same: " .. table.concat(other, "; ")) .. "\n" .. (s and words(s) or "?")
end

function Ready.slow(what)
	local net, list = (settings() :: any).Network, {}
	for i, v in NETS[what] or {} do net[NET[i]] = v end
	for _, k in NET do table.insert(list, string.format("%s = %.2f", k, net[k])) end
	return table.concat(list, "\n")
end

return Ready
