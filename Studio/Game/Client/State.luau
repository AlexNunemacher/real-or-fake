--[[
	REAL OR FAKE - what this device knows. The server's messages fill it, every screen reads it and listens for changes.

	State.me        coins, rep, eye, shop, plot, tools, found, stats, settings, tut, first, hints, send, snacks, safe, goal, extra      (HOW THE GAME CODE WORKS.md, section 7)
	State.items     [uid] = view of one of my items
	State.deal      the running talk (deal:view()) or nil       State.lot, State.lotMe    the auction      State.results    after the auction
	State.daily     Fake of the Day
	State.phase, State.ends, State.day                          the market day, State.left() = seconds until the phase ends, State.now() = server time
	State.stage()                                               -> bool: may I go to the auction now? From the bell on until the last item comes
	State.due                                                   true: WELCOME BACK is about to open. Until then no hand points at the auction
	State.learning()                                            -> bool: is my first lesson running? (the attribute Learning of my player, the server writes it)

	local stop = State.on("me", fn)         fn(value) runs at once when there is something already, and after every change.
	                                        Keys: me, items, deal, lot, lotMe, results, daily, phase, and every field of me ("coins", "rep", "tools" ...)
	                                        Things that happen once: toast, sold, back, rank, tut, open (the lesson is over), away (what was sold while you were offline)
	State.ask("deal", { act = "buy" })      -> ok, answer. Waits. A sentence as reason of a "no" appears as a small message by itself
	State.start()                           waits for the first answer of the server
	State.set(key, value)                   for tests and previews without a server
]]
local Players, ReplicatedStorage = game:GetService("Players"), game:GetService("ReplicatedStorage")
local Net = require(ReplicatedStorage:WaitForChild("Game"):WaitForChild("Net"))
local Rules = require(ReplicatedStorage.Game:WaitForChild("Rules"))
local State = { me = {}, items = {}, ready = false }
local listeners = {}

local function fire(key, value)
	for fn in table.clone(listeners[key] or {}) do task.spawn(fn, value) end
end
function State.on(key, fn)
	listeners[key] = listeners[key] or {}
	listeners[key][fn] = true
	local v = State[key]
	if v == nil then v = State.me[key] end
	if v ~= nil and (State.ready or v ~= State.items and v ~= State.me) then task.spawn(fn, v) end
	return function() listeners[key][fn] = nil end
end
function State.set(key, value)
	if value == false and key ~= "deal" then value = nil end
	State[key] = value
	if key == "me" then for k, v in State.me do fire(k, v) end end
	fire(key, value)
end

function State.now() return workspace:GetServerTimeNow() end
function State.left() return math.max((State.ends or 0) - State.now(), 0) end
function State.learning()
	local player = Players.LocalPlayer -- nobody in a test, Tests/Device puts its own answer here
	return player ~= nil and player:GetAttribute("Learning") == true
end
function State.stage()
	local lot = State.lot
	if State.learning() then return false end
	return State.phase == "Bell" or State.phase == "Auction" and lot ~= nil and (lot.stage == "wait" or lot.stage ~= "over" and lot.n < lot.of)
end

function State.say(text, kind, icon, long, stays) fire("toast", { text = text, kind = kind or "info", icon = icon, long = long, stays = stays, now = true }) end -- a small message made on this device: the answer to a tap, so it never waits. long = true: it stays longer. stays = fn: it goes at once when this is no longer true
function State.ask(name, data)
	local ok, answer = Net.ask(name, data)
	if not ok and type(answer) == "string" then
		if string.find(answer, " ") then State.say(answer, "bad") elseif answer == "offline" then State.say("No answer. Try again!", "bad") end
	end
	return ok, answer
end
State.tell = Net.tell

local function change(part) -- news about me: false = gone
	local fields = {}
	for k, v in part do
		if v == false and k ~= "safe" then v = nil end
		State.me[k] = v
		fields[k] = v
	end
	for k in part do fire(k, State.me[k]) end
	fire("me", State.me)
end

local function drops() -- the server has opened the families of this day (Server/Drops)
	local day = workspace:GetAttribute("Drops")
	if day then Rules.drops(day) end
end
function State.start()
	workspace:GetAttributeChangedSignal("Drops"):Connect(drops)
	drops()
	Net.on("me", change)
	Net.on("item", function(v) State.items[v.uid] = v; fire("items", State.items) end)
	Net.on("gone", function(v) State.items[v.uid] = nil; fire("items", State.items) end)
	Net.on("deal", function(v) State.deal = v; fire("deal", v) end)
	Net.on("lot", function(v) State.lot = v or nil; fire("lot", State.lot) end) -- false: the show is over
	Net.on("lotMe", function(v) State.lotMe = v or nil; fire("lotMe", State.lotMe) end) -- false: I do not take part any more
	Net.on("results", function(v) State.results = v; fire("results", v) end)
	Net.on("daily", function(v)
		State.daily = State.daily or {}
		for k, x in v do State.daily[k] = x end
		fire("daily", State.daily)
	end)
	for _, name in { "toast", "sold", "back", "rank", "tut", "open", "away" } do Net.on(name, function(v) fire(name, v) end) end -- these happen once, nobody has to remember them
	local function phase()
		State.phase, State.ends, State.day = workspace:GetAttribute("Phase"), workspace:GetAttribute("PhaseEnds"), workspace:GetAttribute("Day")
		if State.phase then fire("phase", State.phase) end
	end
	workspace:GetAttributeChangedSignal("PhaseEnds"):Connect(function() task.defer(phase) end)
	workspace:GetAttributeChangedSignal("Phase"):Connect(function() task.defer(phase) end)
	phase()
	local ok, all
	local tries = 0
	repeat -- the saved game can take some seconds
		ok, all = Net.ask("hello", nil, 600) -- hardly ever given up: what happened while he was away the server tells only once
		if not ok then
			tries += 1
			if tries % 8 == 4 then State.say("Your shop is on its way. Nothing is lost!", "info", "shop", true) end -- seen only when it takes longer than the first picture, for example after a server has crashed
			task.wait(1)
		end
	until ok
	State.me, State.items, State.deal, State.lot, State.lotMe, State.daily = all.me, all.items, all.deal, all.lot or nil, all.lotMe or nil, all.daily
	State.due = all.away ~= nil or nil -- the window comes as soon as the first picture is gone (BackScreen)
	State.ready = true
	for k, v in State.me do fire(k, v) end
	for _, k in { "me", "items", "deal", "lot", "lotMe", "daily" } do if State[k] ~= nil then fire(k, State[k]) end end
	if all.tut then fire("tut", all.tut) end
	task.spawn(function() -- what he has to know from the time when he was away. Behind the first picture (Scripts/Loading) nobody could read it. One after the other: Line takes care of that
		local player = Players.LocalPlayer -- nobody in a test
		local gui, till = player and player:FindFirstChildOfClass("PlayerGui"), os.clock() + 45
		while gui and gui:FindFirstChild("Loading") and os.clock() < till do task.wait(0.2) end
		if all.open then fire("open", all.open) end
		if all.away then fire("away", all.away) end
		for _, n in all.news or {} do
			n.long = true
			fire("toast", n)
		end
	end)
	return all
end

return State
