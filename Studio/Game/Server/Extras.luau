--[[
	REAL OR FAKE - what the two stalls without collectibles sell: tools for ever (Digby), snacks for one market day (Chilly).

	Extras.start()
	Extras.has(player, "cup") -> bool      he has this snack today. cup: customers have one heart more, popcorn: one more test in the auction, icecream: he runs faster
	Wishes     tool, snack
]]
local StarterPlayer = game:GetService("StarterPlayer")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Net = require(Game.Config), require(Game.Net)
local S = script.Parent
local Bus, Clock, Profiles, Stock = require(S.Bus), require(S.Clock), require(S.Profiles), require(S.Stock)
local Extras = {}

local function today() return game.JobId .. "/" .. Clock.day end -- every server counts its days from 1
local function find(list, id)
	for _, q in list do if q.id == id then return q end end
	return nil
end

function Extras.has(player, id)
	local data = Profiles.get(player)
	local snacks = data and data.snacks
	return snacks ~= nil and snacks.day == today() and snacks[id] == true
end

local function pace(player) -- ice cream makes fast legs
	local body = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if body then body.WalkSpeed = StarterPlayer.CharacterWalkSpeed * (Extras.has(player, "icecream") and Config.RUN or 1) end
end
local function clear(player, data) -- what he ate on another day or another server does not count any more
	if not data.snacks or data.snacks.day == today() then return end
	data.snacks = nil
	Profiles.tell(player, { snacks = false })
	pace(player)
end

function Extras.start()
	Bus.on("ready", function(player, data)
		clear(player, data)
		if typeof(player) ~= "Instance" then return end
		player.CharacterAdded:Connect(function(character)
			if character:WaitForChild("Humanoid", 10) then pace(player) end
		end)
		pace(player)
	end)
	Bus.on("phase", function(phase)
		if phase == "Shop" then for player, data in Profiles.all() do clear(player, data) end end
	end)

	Net.handle("tool", { id = "word" }, function(player, wish)
		local data, q = Profiles.get(player), find(Config.TOOLS, wish.id)
		if not data then return false, "loading" end
		if not q then return false, "unknown" end
		if data.tools[q.id] then return false, "You have it already!" end
		if not Stock.pay(player, q.price, "tool") then return false, Stock.why(player, q.price) end
		data.tools[q.id] = true
		Profiles.tell(player, { tools = data.tools })
		return true
	end)
	Net.handle("snack", { id = "word" }, function(player, wish)
		local data, q = Profiles.get(player), find(Config.SNACKS, wish.id)
		if not data then return false, "loading" end
		if not q then return false, "unknown" end
		if Extras.has(player, q.id) then return false, "You had one today!" end
		if not Stock.pay(player, q.price, "snack") then return false, Stock.why(player, q.price) end
		if not data.snacks or data.snacks.day ~= today() then data.snacks = { day = today() } end
		data.snacks[q.id] = true
		Profiles.tell(player, { snacks = data.snacks })
		pace(player)
		return true
	end)
end

return Extras
