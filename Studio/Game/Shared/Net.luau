--[[
	REAL OR FAKE - every message between server and players goes through here. All names and their contents: HOW THE GAME CODE WORKS.md, section 5.

	SERVER   Net.handle("deal", { act = "word", price = "int?" }, function(player, data) return true, answer end)
	             shape: which fields may come, and of which kind: int (whole number, 0 to 1e12), word (letters, digits, _ and -, at most 40), bool. A ? makes it optional.
	             Everything else in the message is thrown away, a wrong kind is refused before your function runs.
	             Your function returns  true, answer  or  false, "short reason for the player"
	         Net.send(player, "toast", data)      to one player
	         Net.all("folk", data)                to everybody
	         Net.start()                          once, from Main: from now on messages really travel
	CLIENT   local ok, answer = Net.ask("deal", { act = "buy" })     waits for the answer. ok = false: answer is the reason (or nil). "offline" = none came in Net.patience seconds
	         Net.tell("settings", data)                              does not wait
	         local stop = Net.on("toast", function(data) ... end)    messages that came before the first listener are kept for it
	ORDER    Everything goes through one RemoteEvent, the answers too. So what the server has sent before an answer is there before the answer, and two wishes arrive in the order in which they were made.
	         Many windows count on that. With a RemoteFunction it would only be luck: Roblox promises no order between it and the events.
	TESTS    Net.call("deal", player, data)       does the same as a player who asks
	         Net.log                              list of { player or "all", name, data } while Net.start() has not been called
	         What would arrive in another way than it was sent is an error there: Roblox makes a text out of a number that is a key ([player.UserId] = ...), and a list with holes loses its end
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Net = { log = {}, patience = 30 } -- patience: seconds until a question without an answer is given up. Otherwise its button would be blocked for ever
local PLACE = "GameNet" -- folder in ReplicatedStorage with the RemoteEvent
local ANSWER = "answer" -- the name under which answers travel. No other message has it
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
	event.OnServerEvent:Connect(function(player, name, data, id) -- id = the number of his question. nil: he waits for no answer
		local ok, answer = false, "Not so fast!"
		if allowed(player) then ok, answer = Net.call(name, player, data) end
		if type(id) == "number" and player.Parent then event:FireClient(player, ANSWER, id, ok, answer) end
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
local asks = {} -- [number of the question] = the thread that waits for its answer
local last = Random.new():NextInteger(1, 2 ^ 40) -- the last number. Every copy of this module begins somewhere else, so a tool that runs beside the game takes no answer away from it
local function remote() return ReplicatedStorage:WaitForChild(PLACE):WaitForChild("Event") end
local function answered(id, ok, answer)
	local who = asks[id]
	if not who then return end -- it was given up already
	asks[id] = nil
	if coroutine.status(who) == "suspended" then task.spawn(who, ok, answer) end
end
local function connect()
	if connected or not RunService:IsClient() or not RunService:IsRunning() then return end
	connected = true
	task.spawn(function()
		remote().OnClientEvent:Connect(function(name, data, ok, answer)
			if name == ANSWER then answered(data, ok, answer) return end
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
function Net.ask(name, data, patience) -- patience: other than Net.patience
	connect()
	local event = remote()
	last += 1
	local id = last
	event:FireServer(name, data, id)
	asks[id] = coroutine.running()
	task.delay(patience or Net.patience, answered, id, false, "offline")
	return coroutine.yield()
end
function Net.tell(name, data) remote():FireServer(name, data) end

return Net
