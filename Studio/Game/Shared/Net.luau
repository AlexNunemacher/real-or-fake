--[[
	REAL OR FAKE - every message between server and players goes through here. All names and their contents: HOW THE GAME CODE WORKS.md, section 5.

	SERVER   Net.handle("deal", { act = "word", price = "int?" }, function(player, data) return true, answer end)
	             shape: which fields may come, and of which kind: int (whole number, 0 to 1e12), word (letters, digits, _ and -, at most 40), bool. A ? makes it optional.
	             Everything else in the message is thrown away, a wrong kind is refused before your function runs.
	             Your function returns  true, answer  or  false, "short reason for the player"
	         Net.send(player, "toast", data)      to one player
	         Net.all("folk", data)                to everybody
	         Net.start()                          once, from Main: from now on messages really travel
	CLIENT   local ok, answer = Net.ask("deal", { act = "buy" })     waits for the answer. ok = false: answer is the reason (or nil)
	         Net.tell("settings", data)                              does not wait
	         local stop = Net.on("toast", function(data) ... end)    messages that came before the first listener are kept for it
	TESTS    Net.call("deal", player, data)       does the same as a player who asks
	         Net.log                              list of { player or "all", name, data } while Net.start() has not been called
	         What would arrive in another way than it was sent is an error there: Roblox makes a text out of a number that is a key ([player.UserId] = ...), and a list with holes loses its end
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Net = { log = {} }
local PLACE = "GameNet" -- folder in ReplicatedStorage with the two remotes
local RATE, BURST = 12, 24 -- requests per second and player

---------------------------------------------------------------- server
local handlers, started = {}, nil
local budget = {} -- [player] = { requests he has left, when }. A weak table would forget a player in between, and with him that he has used up his requests

function Net.handle(name, shape, fn)
	assert(not handlers[name], "two handlers for " .. name)
	handlers[name] = { shape = shape, fn = fn }
end

local function clean(shape, data)
	if type(data) ~= "table" then data = {} end
	local out = {}
	for key, kind in shape do
		local want, optional = string.gsub(kind, "%?$", "")
		local v = data[key]
		if v == nil then
			if optional == 0 then return nil end
		elseif want == "int" then
			if type(v) ~= "number" or v ~= v or v < 0 or v > 1e12 or v % 1 ~= 0 then return nil end
			out[key] = v
		elseif want == "word" then
			if type(v) ~= "string" or #v > 40 or string.find(v, "[^%w_%-]") then return nil end -- broken letters would make every later save of this player fail
			out[key] = v
		elseif want == "bool" then
			if type(v) ~= "boolean" then return nil end
			out[key] = v
		else error("unknown kind " .. kind) end
	end
	return out
end

local function travels(v, where) -- only while testing
	if type(v) == "function" then error(where .. " is a function, it cannot travel", 0) end
	if type(v) ~= "table" then return end
	local n = 0
	for _ in v do n += 1 end
	for k, x in v do
		if type(k) ~= "string" and n ~= #v then error(where .. " has the key " .. tostring(k) .. ", that is no text and no place in a list. It will not arrive like this", 0) end
		travels(x, where .. "." .. tostring(k))
	end
end

function Net.call(name, player, data)
	local h = type(name) == "string" and handlers[name]
	if not h then return false, "unknown" end
	local input = clean(h.shape, data)
	if not input then return false, "bad data" end
	local ok, a, b = xpcall(h.fn, function(e) return debug.traceback(tostring(e), 2) end, player, input)
	if not ok then warn("Net " .. name .. ": " .. tostring(a)); return false, "error" end
	if not started then travels(b, "The answer to " .. name) end
	return a == true, b
end

local function allowed(player)
	local now, b = os.clock(), budget[player]
	if not b then
		if not player.Parent then return false end -- he has just left
		b = { BURST, now }
		budget[player] = b
	end
	b[1] = math.min(BURST, b[1] + (now - b[2]) * RATE)
	b[2] = now
	if b[1] < 1 then return false end
	b[1] -= 1
	return true
end

function Net.start()
	if started then return end
	local f = Instance.new("Folder")
	f.Name = PLACE
	local event = Instance.new("RemoteEvent")
	event.Name, event.Parent = "Event", f
	local ask = Instance.new("RemoteFunction")
	ask.Name, ask.Parent = "Ask", f
	ask.OnServerInvoke = function(player, name, data)
		if not allowed(player) then return false, "too fast" end
		return Net.call(name, player, data)
	end
	event.OnServerEvent:Connect(function(player, name, data)
		if allowed(player) then Net.call(name, player, data) end
	end)
	game:GetService("Players").PlayerRemoving:Connect(function(player) task.delay(10, function() budget[player] = nil end) end) -- a last message may still come
	started = event
	f.Parent = ReplicatedStorage
end

local function keep(who, name, data)
	travels(data, "The message " .. name)
	table.insert(Net.log, { who, name, data })
	if #Net.log > 500 then table.remove(Net.log, 1) end
end
function Net.send(player, name, data)
	if started then
		if player.Parent then started:FireClient(player, name, data) end
	else keep(player, name, data) end
end
function Net.all(name, data)
	if started then started:FireAllClients(name, data) else keep("all", name, data) end
end

---------------------------------------------------------------- client
local listeners, waiting, connected = {}, {}, false
local function remotes()
	local f = ReplicatedStorage:WaitForChild(PLACE)
	return f:WaitForChild("Event"), f:WaitForChild("Ask")
end
local function connect()
	if connected or not RunService:IsClient() or not RunService:IsRunning() then return end
	connected = true
	task.spawn(function()
		local event = remotes()
		event.OnClientEvent:Connect(function(name, data)
			local list = listeners[name]
			if list then
				for fn in table.clone(list) do task.spawn(fn, data) end
			else
				waiting[name] = waiting[name] or {}
				table.insert(waiting[name], data)
				if #waiting[name] > 60 then table.remove(waiting[name], 1) end
			end
		end)
	end)
end
function Net.on(name, fn)
	connect()
	local first = listeners[name] == nil
	listeners[name] = listeners[name] or {}
	listeners[name][fn] = true
	if first and waiting[name] then
		local old = waiting[name]
		waiting[name] = nil
		for _, data in old do task.spawn(fn, data) end
	end
	return function() if listeners[name] then listeners[name][fn] = nil end end
end
function Net.ask(name, data)
	local _, ask = remotes()
	local ok, a, b = pcall(ask.InvokeServer, ask, name, data)
	if not ok then return false, "offline" end
	return a, b
end
function Net.tell(name, data)
	local event = remotes()
	event:FireServer(name, data)
end

return Net
