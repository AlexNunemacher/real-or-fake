--[[
	REAL OR FAKE - starts everything on the server. The other files are modules that do nothing until they are started here.
	One broken module does not stop the others: it only says what is wrong with it.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Net = require(game:GetService("ReplicatedStorage"):WaitForChild("Game"):WaitForChild("Net"))
local Folder = script.Parent
-- who stands later may use who stands earlier. Clock and Profiles come last, because everybody has to hear the first "phase" and the first "ready".
-- Boards and Stats stand early: "leaving" runs backwards, so they look at a player when all the others have settled what they owe him
local ORDER = { "Live", "Drops", "Stock", "Boards", "Stats", "Notes", "Progress", "Models", "Shops", "Desk", "Extras", "Offers", "Counter", "Shoppers", "Stalls", "Auction", "Daily", "Tutorial", "Badges", "Door", "Clock", "Profiles" }
local STEP = 0.2 -- seconds between two steps
local QUIET = 30 -- seconds: the same trouble is written only once in this time
local CLOSE = 25 -- seconds: Roblox gives a closing server 30

local function trouble(e) return debug.traceback(tostring(e), 2) end
local said = {}
local function complain(name, err)
	local text = name .. ": " .. tostring(err)
	if said[text] and os.clock() - said[text] < QUIET then return end
	said[text] = os.clock()
	warn("server " .. text)
end

local parts = {} -- { name, module }
for _, name in ORDER do -- first all of them are loaded, then they start without a pause
	local ok, x = xpcall(function() return require(Folder:WaitForChild(name, 5)) end, trouble)
	if ok then table.insert(parts, { name, x }) else complain(name, x) end
end
local Bus, Store, Profiles = require(Folder.Bus), require(Folder.Store), require(Folder.Profiles)

Net.handle("hello", {}, function(player)
	if not Profiles.get(player) then return false, "loading" end
	return true, Bus.helloFor(player)
end)
game:BindToClose(function()
	Bus.fire("closing")
	for _, player in Players:GetPlayers() do task.spawn(Profiles.leave, player) end
	Store.flush(CLOSE)
end)

for _, q in parts do
	if q[2].start then
		local ok, err = xpcall(q[2].start, trouble, workspace:GetServerTimeNow())
		if not ok then complain(q[1] .. ".start", err) end
	end
end
Net.start() -- from now on the devices can ask

local last = 0
RunService.Heartbeat:Connect(function()
	local now = workspace:GetServerTimeNow()
	if now - last < STEP then return end
	last = now
	for _, q in parts do
		if q[2].step then
			local ok, err = xpcall(q[2].step, trouble, now)
			if not ok then complain(q[1] .. ".step", err) end
		end
	end
end)
