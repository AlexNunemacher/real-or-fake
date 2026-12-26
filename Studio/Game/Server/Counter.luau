--[[
	REAL OR FAKE - the people who come to everybody's own counter to sell something: one at the counter, two in line behind him.
	Here they only come, wait, speak and go. The rules of a talk are in Deal, coins and things change hands in Desk.

	Counter.start()   Counter.step(now)
	Counter.bring(player, item, { look =, ask =, low =, hearts =, book =, only =, patient = true, short = true, soft = true, hide =, tip = })
	                                  this customer is the next one who comes, as soon as there is room (Tutorial). What all that means: see Deal
	Counter.pause(player, true)       nobody comes by himself any more
	Counter.clear(player)             everybody goes away, the talk at the counter ends without anything happening
	Wish       serve: talk to the one who stands at my counter
	Bus        serve: he talks to this customer for the first time. Not again when the talk was put aside
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Lines, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines), require(Game.Net)
local S = script.Parent
local Bus, Live, Forge, Deal, Clock = require(S.Bus), require(S.Live), require(S.Forge), require(S.Deal), require(S.Clock)
local Profiles, Progress, Models, Shops, Desk, Extras = require(S.Profiles), require(S.Progress), require(S.Models), require(S.Shops), require(S.Desk), require(S.Extras)
local Counter = { rng = Random.new() }

local PLACES = { "counter", "line1", "line2" }
local LOOKS = 20 -- so many things we look at before we take one whose shapes are not loaded yet (first seconds of a server)
local HUM = { 12, 30 } -- seconds between two sentences of somebody who waits
local QUIET = 2 -- seconds: nobody can read faster than that

local lines = {} -- [player] = { people = { customer, ... }, asked = { { item, o }, ... }, wait = seconds until the next one, last = id }
local paused = {} -- [player] = true
local clock = nil -- the time of the last step

-- a customer = { item, o, figure, place = 1..3, at = when he arrives there, waited = seconds at the counter without service,
--               deal = nil until he is served, served = they have talked, open = they are talking right now, model = his thing on the mat, said, saidAt, hum,
--               hello = he has arrived at the counter and said hello }
local function say(c, text, mood)
	c.said, c.saidAt = text, clock
	c.figure:say(text, mood)
end
local function chat(c, line) -- something while he waits. Never what he or somebody else in the line has said last
	local words
	for _ = 1, 5 do
		words = Lines.say(Counter.rng, "wait", nil, c.o.short)
		local twice = false
		for _, other in line.people do twice = twice or other.said == words end
		if not twice then break end
	end
	say(c, words, "normal")
end
local function go(c, place)
	if c.place == place then return end
	c.place, c.at = place, clock + Config.CUSTOMERS.walk
	c.figure:go(PLACES[place])
end
local function away(line, c, mood, carries) -- he walks off, the others move up
	table.remove(line.people, table.find(line.people, c))
	if c.model then c.model:Destroy() end
	c.figure:item(carries and c.item.id or nil)
	c.figure:leave(mood)
	for i, other in line.people do go(other, i) end
end
local function come(player, line, item, o)
	local c = { item = item, o = o, waited = 0, hum = clock + Rules.between(Counter.rng, HUM) }
	c.figure = Live.figure(Shops.plot(player), { role = "seller", look = o.look, item = item.id })
	table.insert(line.people, c)
	go(c, #line.people)
	line.last = item.id
end
local function fresh(player, line) -- what a normal customer brings
	local data, item = Profiles.get(player), nil
	for _ = 1, LOOKS do
		item = Forge.customer(Counter.rng, { level = data.shop, tools = data.tools, rich = Progress.rich(player), rank = Progress.rank(player), last = line.last })
		if Models.ready(item.id) then break end
	end
	return item
end
local function lay(player, c) -- his thing onto the mat
	local plot, room = Shops.plot(player), Config.ROOM.mat
	local cf = plot and Shops.spot(plot, "InspectSpot")
	if not cf then return end
	c.model = Models.light(c.item, Models.world("Counters", plot), cf, room[1], room[2], room[3])
	c.figure:item(nil)
end

---------------------------------------------------------------- the one at the counter
local function atCounter(player, line, c, here, dt)
	if not c.model then lay(player, c) end
	if not c.hello then c.hello = true; say(c, Lines.say(Counter.rng, "hello", { name = Catalog.items[c.item.id].name }, c.o.short), "normal") end
	if not c.deal then
		if here and not c.o.patient then c.waited += dt end -- while the owner is away he waits without end
		if c.waited > Config.CUSTOMERS.wait then
			say(c, Lines.say(Counter.rng, "time", nil, c.o.short), "normal")
			away(line, c, "normal", true)
		end
		return
	end
	local open = Desk.deal(player) == c.deal
	if open and c.deal.say ~= c.said and clock - c.saidAt >= QUIET then say(c, c.deal.say, c.deal.mood) end
	if c.open and not open then say(c, Lines.say(Counter.rng, "later", nil, c.o.short), "normal") end -- the talk was put aside
	c.open = open
end

function Counter.step(now)
	local dt = clock and now - clock or 0
	clock = now
	for player, line in lines do
		local here = Shops.near(player)
		local first = line.people[1]
		if first and now >= first.at then atCounter(player, line, first, here, dt) end
		for i, c in line.people do
			if i > 1 and now >= c.hum then
				c.hum = now + Rules.between(Counter.rng, HUM)
				chat(c, line)
			end
		end
		-- who comes next. The time runs on while the line is full, so a free place is taken at once
		line.wait -= dt * Progress.pull(player) * (Clock.phase == "Auction" and Config.CUSTOMERS.night or 1)
		if line.asked[1] then
			if #line.people < #PLACES then local q = table.remove(line.asked, 1); come(player, line, q[1], q[2]) end
		elseif not paused[player] and line.wait <= 0 and #line.people < (here and Config.CUSTOMERS.line or Config.CUSTOMERS.away) then
			line.wait = Rules.between(Counter.rng, Config.CUSTOMERS.every)
			come(player, line, fresh(player, line), {})
		end
	end
end

---------------------------------------------------------------- for the Tutorial
function Counter.bring(player, item, o)
	if lines[player] then table.insert(lines[player].asked, { item, o or {} }) end
end
function Counter.pause(player, is)
	paused[player] = is or nil
	if lines[player] and not is then lines[player].wait = Config.CUSTOMERS.first end
end
function Counter.clear(player)
	local line = lines[player]
	if not line then return end
	table.clear(line.asked)
	local deal = Desk.deal(player)
	for i = #line.people, 1, -1 do -- from the end, so nobody moves up first
		local c = line.people[i]
		if deal and c.deal == deal then Desk.close(player) end
		away(line, c, "normal", true)
	end
end

function Counter.start(now)
	clock = now
	Bus.on("ready", function(player)
		if Shops.plot(player) then lines[player] = { people = {}, asked = {}, wait = Config.CUSTOMERS.first } end
	end)
	Bus.on("leaving", function(player)
		local line = lines[player]
		lines[player], paused[player] = nil, nil
		for _, c in line and line.people or {} do
			c.figure:remove()
			if c.model then c.model:Destroy() end
		end
	end)
	Bus.on("level", function(player) -- a new building: the next step lays his thing onto the new counter
		local c = lines[player] and lines[player].people[1]
		if c and c.model then c.model:Destroy(); c.model = nil end
	end)

	Net.handle("serve", {}, function(player)
		local line = lines[player]
		if not line then return false, "loading" end
		local c = line.people[1]
		if not c then return false, "nobody" end
		if Desk.deal(player) then return false, "busy" end
		if not Shops.near(player) then return false, "Go back to your shop first!" end
		if clock < c.at or not c.hello then return false, "wait" end
		if not c.deal then
			local o = c.o
			c.deal = Deal.new({
				kind = "counter", item = c.item, tools = Profiles.get(player).tools, now = clock, rng = Counter.rng,
				hearts = (o.hearts or Config.HAGGLE.hearts) + (Extras.has(player, "cup") and 1 or 0),
				ask = o.ask, low = o.low, book = o.book, only = o.only, patient = o.patient, short = o.short, soft = o.soft, hide = o.hide, tip = o.tip,
			})
			c.deal.say = c.said -- he has just said hello
		end
		local ok, reason = Desk.open(player, c.deal, { over = function(_, deal)
			say(c, deal.say, deal.mood)
			away(line, c, deal.mood, deal.over.uid == nil)
		end })
		if ok and not c.served then c.served = true; Bus.fire("serve", player, c.item) end
		return ok, reason
	end)
end

return Counter
