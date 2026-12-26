--[[
	REAL OR FAKE - a whole server without Roblox: all modules of the game, and players made of numbers. They know only what a real device gets (the messages),
	and what a child sees on a model: a visible mistake is noticed with the chance "see".

	local World = require(script.Parent.World)
	local w = World.new(t, { seed = 1 })            starts everything as Main does
	local ann = w:add("Ann", World.KID)             a player who has finished the lesson and his first two customers. World.GUESS, World.KID, World.SHARP or a table of your own
	w:add("Ben", World.KID, data)                   comes with this saved game
	w:beginner("Cat", World.KID)                    somebody who is here for the first time: she plays the lesson, her first two customers and everything after that
	w:run(360)                                      so many seconds
	w:leave(ann)      ann = w:back(ann)             goes away. Comes back later with his saved game
	w:night(10)                                     everybody goes home and comes back after so many hours. Meanwhile the shelves go on selling. New tables: { [name] = player }
	w:check()                                       what must always be true. Also called after every simulated second
	ann.data, ann.log = { [event] = n }             his saved game, what he did
	w:rich(ann)                                     coins + what his things are worth when sold for the normal price
]]
local ReplicatedStorage, ServerScriptService = game:GetService("ReplicatedStorage"), game:GetService("ServerScriptService")
local Game, Server = ReplicatedStorage.Game, ServerScriptService.Game
local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
local Fake = require(script.Parent.Fake)
local World = {}
World.__index = World
local ORDER = { "Live", "Drops", "Stock", "Boards", "Stats", "Progress", "Models", "Shops", "Desk", "Extras", "Offers", "Counter", "Shoppers", "Stalls", "Auction", "Daily", "Tutorial", "Clock", "Profiles" } -- as in Main, only the notes for the test day are missing: they print

-- see = chance to notice a visible mistake, wrong = chance to believe in a mistake that is not there (per row), look = seconds per row,
-- haggle = tries a lower price first, tools = buys and uses tools, goes = takes part in the auction, rest = seconds between two things he does
World.GUESS = { see = 0.35, wrong = 0.12, look = 1.2, haggle = 0.2, tools = true, goes = 0.6, rest = 5, pay = 0.95 }
World.KID = { see = 0.7, wrong = 0.05, look = 2.2, haggle = 0.5, tools = true, goes = 0.85, rest = 4, pay = 0.95 }
World.SHARP = { see = 0.97, wrong = 0.005, look = 2.5, haggle = 1, tools = true, goes = 1, rest = 2.5, pay = 0.9 }

local function module(name) local m = Server:FindFirstChild(name); return m and require(m) end

function World.new(t, o)
	o = o or {}
	local w = setmetatable({ t = t, rng = Random.new(o.seed or 1), players = {}, now = o.now or 1000, slept = 0, m = {}, day = 0 }, World)
	for _, name in ORDER do w.m[name] = module(name) end
	w.m.Bus, w.m.Forge = module("Bus"), module("Forge")
	local Store = module("Store")
	Store.memory()
	w.store = Store.open("Players_v1")
	w.m.Models.off = true
	local began = os.time() - w.now
	function w.m.Profiles.time() return math.floor(began + w.now + w.slept) end
	function w.m.Offers.policy() return {} end -- nobody asks Roblox about people made of numbers
	function w.m.Auction.passes() return true end
	for i, name in ORDER do if w.m[name] and w.m[name].rng then w.m[name].rng = Random.new((o.seed or 1) * 100 + i) end end
	for _, name in ORDER do if w.m[name] then w.m[name].start(w.now) end end
	-- every coin that comes or goes has a reason. The statistics show where the money comes from
	local Stock = w.m.Stock
	for _, q in { { "earn", 1 }, { "pay", -1 }, { "fine", -1 } } do
		local old = Stock[q[1]]
		Stock[q[1]] = function(player, n, why)
			local r = old(player, n, why)
			local got = q[1] == "earn" and n or q[1] == "pay" and (r and n or 0) or r
			local me = w.players[player]
			if me then me.money[why or "?"] = (me.money[why or "?"] or 0) + q[2] * (tonumber(got) or 0) end
			return r
		end
	end
	return w
end

---------------------------------------------------------------- what a device does with the messages
local function hear(me, name, v)
	if name == "me" then for k, x in v do if x == false and k ~= "safe" then x = nil end; me.me[k] = x end
	elseif name == "item" then me.items[v.uid] = v
	elseif name == "gone" then me.items[v.uid] = nil
	elseif name == "deal" then me.deal = v or nil; if not v or v.key ~= me.dealKey then me.dealKey, me.rows = v and v.key, me.rows end
	elseif name == "lot" then me.lot = v
	elseif name == "lotMe" then me.lotMe = v or nil
	elseif name == "tut" then me.tut = v or nil
	elseif name == "open" then me.open = true
	else me.log[name] = (me.log[name] or 0) + 1 end
end
function World:listen()
	local log = Net.log
	for _, q in log do
		if q[1] == "all" then for _, me in self.players do hear(me, q[2], q[3]) end
		elseif self.players[q[1]] then hear(self.players[q[1]], q[2], q[3]) end
	end
	table.clear(log) -- Net itself keeps only the last 500
end

function World:add(name, how, data, id) -- data = false: what is saved for this id
	local p = Fake.player(name, id)
	local Profiles = self.m.Profiles
	if data == nil then
		data = Profiles.learned(Profiles.new())
		data.coins += Config.START.gift
		data.first.believed = false -- his first own fake is still to come: in his first real auction, if nobody else is there, all computer bidders believe it
	elseif data and data.tut < Config.LEARNED then Profiles.learned(data) end
	local me = { player = p, how = how, me = {}, items = {}, log = {}, money = {}, busy = self.now + 4, done = {}, came = self.now }
	self.players[p] = me
	if data then self.store:update("User_" .. p.UserId, function() return data end, { p.UserId }) end -- his saved game, then he comes in like everybody
	Profiles.enter(p)
	me.data = Profiles.get(p)
	me.began, me.money = me.data.coins, {} -- what the night has brought is in it already
	local all = self.m.Bus.helloFor(p)
	for k, v in all.me or {} do me.me[k] = v end
	for uid, v in all.items or {} do me.items[uid] = v end
	me.lot, me.lotMe, me.away, me.tut, me.open = all.lot or nil, all.lotMe or nil, all.away, all.tut or nil, all.open and true or nil
	return me
end
function World:beginner(name, how) return self:add(name, how, false) end -- nothing is saved for him
function World:leave(me)
	self.m.Profiles.leave(me.player)
	me.player.Parent = nil
	self.players[me.player] = nil
end
function World:back(me) return self:add(me.player.Name, me.how, false, me.player.UserId) end
function World:night(hours)
	local gone, out = {}, {}
	for _, me in table.clone(self.players) do table.insert(gone, me); self:leave(me) end
	self.slept += hours * 3600
	for _, me in gone do out[me.player.Name] = self:back(me) end
	return out
end
function World:rich(me)
	local n = me.data.coins
	for _, item in me.data.items do n += Rules.worth(item) end
	return n
end

---------------------------------------------------------------- how a player plays
local function chance(w, k) return w.rng:NextNumber() < k end
local function ask(w, me, name, data)
	local ok, answer = Net.call(name, me.player, data or {})
	if not ok then me.log["no " .. name .. ": " .. tostring(answer)] = (me.log["no " .. name .. ": " .. tostring(answer)] or 0) + 1 end
	return ok, answer
end
local function visible(item, what) return item.fake ~= nil and (item.fake[what] or what == "count" and item.fake.eyes) or item.odd == what end
local function doubts(w, me, item) -- does he see something that is wrong?
	local bad = false
	for _, what in Config.SEEN do if visible(item, what) and chance(w, me.how.see) then bad = true end end
	return bad
end

local function taught(w, me, now) -- a talk in the lesson or with one of the two arranged customers: a hand shows him what to do
	local v, item = me.deal, w.m.Desk.deal(me.player).item
	local bad = item.wear and "worn"
	for _, what in Config.SEEN do if visible(item, what) then bad = what end end
	me.busy = now + me.how.look
	if v.stamped then ask(w, me, "deal", { act = v.hide and table.find(v.hide, "send") and "cheap" or "send" })
	elseif bad and not v.found[bad] then ask(w, me, "deal", { act = "wrong", what = bad })
	else ask(w, me, "deal", { act = item.fake and "stamp" or "buy" }) end
end
local function lesson(w, me, now) -- and what to do in between
	me.busy = now + me.how.look
	if me.tut.step == "auction" then ask(w, me, "tut", { act = "next" }) return end
	for uid, v in me.items do if v.at == "back" then ask(w, me, "shelve", { uid = uid, price = v.worth }) return end end
	ask(w, me, "serve")
end
local function talk(w, me, now) -- one step in the talk with a customer or at a stall
	local v = me.deal
	local deal = w.m.Desk.deal(me.player)
	if not deal then me.deal = nil return end
	if v.only or v.tip then taught(w, me, now) return end
	if me.talk ~= deal then me.talk, me.rows, me.offers = deal, table.clone(Config.SEEN), 0; table.insert(me.rows, "worn") end
	local item = deal.item
	if v.stamped then
		ask(w, me, "deal", { act = "send" }); me.busy = now + 1.5; me.log.caught = (me.log.caught or 0) + 1
		return
	end
	local what = table.remove(me.rows, 1)
	if what then -- look at one row
		me.busy = now + me.how.look
		local is = what == "worn" and item.wear ~= nil or what ~= "worn" and visible(item, what)
		if chance(w, is and me.how.see or me.how.wrong) and v.hearts > 1 then ask(w, me, "deal", { act = "wrong", what = what }) end
		return
	end
	for tool, finds in Config.FINDS do
		if me.me.tools and me.me.tools[tool] and not (v.tests and v.tests[finds]) then
			ask(w, me, "deal", { act = "test", what = tool }); me.busy = now + 2
			local _, bad = w.m.Forge.read(item, finds) -- comparing two numbers is easy
			if bad and chance(w, 0.95) then ask(w, me, "deal", { act = "wrong", what = finds }) end
			return
		end
	end
	for found in v.found do if found ~= "worn" then ask(w, me, "deal", { act = "stamp" }); me.busy = now + 1.5; return end end
	me.busy = now + 1.5
	local coins, looks = me.me.coins or 0, Rules.price(v.id) * (v.found.worn and 0.8 or 1)
	local room = w.m.Stock.free(me.player) > 0
	if not room or v.ask > coins or v.ask > looks * me.how.pay then ask(w, me, "deal", { act = "refuse" }) return end
	if not v.fixed and me.offers < 2 and v.hearts > 1 and chance(w, me.how.haggle) then
		me.offers += 1
		ask(w, me, "deal", { act = "offer", price = Rules.round(v.ask * 0.88) })
		return
	end
	if not ask(w, me, "deal", { act = "buy" }) then ask(w, me, "deal", { act = "refuse" }) end
end

local function evening(w, me, now) -- one step at the stage
	local lot, mine = me.lot, me.lotMe
	local key = lot.run .. lot.n .. lot.stage
	if lot.run == "practice" and (lot.stage == "reveal" or mine.lead or lot.stage == "bid" and mine.call == "fake" or lot.stage == "inspect" and mine.call) then -- the small auction of the lesson waits for him
		me.busy = now + me.how.look
		ask(w, me, "skip", { n = lot.n, stage = lot.stage })
	elseif lot.stage == "inspect" then
		if mine.mine then if not mine.line then ask(w, me, "line", { n = 1 }) end
		elseif not mine.call and me.done.call ~= key then
			me.done.call = key
			me.busy = now + me.how.look * 2
			local run = w.m.Auction.run
			local item = run and run.lot and run.lot.item
			local bad = item ~= nil and doubts(w, me, item)
			if item and item.odd then bad = chance(w, 0.6) end
			if not bad and item then for i = 1, 2 do local tool = Config.TOOLS[i].id; local _, no = w.m.Forge.read(item, Config.FINDS[tool]); ask(w, me, "lotTest", { tool = tool }); if no and chance(w, 0.9) then bad = true end end end
			if chance(w, me.how.wrong * 2) then bad = not bad end
			ask(w, me, "call", { fake = bad })
		end
	elseif lot.stage == "bid" and mine.call == "real" and not mine.lead and not mine.mine and lot.small then
		me.busy = now + 1.2
		local most = Rules.price(lot.id) * 0.9
		if lot.small <= most and lot.small <= (mine.purse or 0) then ask(w, me, "bid", { price = lot.small }) end
	end
end

local function atHome(w, me, now)
	local stock = w.m.Stock
	me.busy = now + me.how.rest * (0.6 + w.rng:NextNumber() * 0.8)
	-- something from the back room onto the shelf, the rest goes to the auction
	for uid, v in me.items do
		if v.at == "back" and not v.trophy and v.state ~= "fake" and stock.slot(me.player) then ask(w, me, "shelve", { uid = uid, price = Rules.round(v.worth * Rules.one(w.rng, Config.PRICE.choices)) }); me.busy = now + 1.5; return end
	end
	if not me.me.send and (w.phase == "Shop" or w.phase == "Bell") then
		local best
		for uid, v in me.items do if v.at == "back" and not v.trophy and (not best or v.state == "fake" and me.items[best].state ~= "fake") then best = uid end end
		if best then ask(w, me, "send", { uid = best }) end
	end
	for uid, v in me.items do if v.at == "back" and v.state == "fake" and me.me.send ~= uid and stock.free(me.player) < 3 then ask(w, me, "scrap", { uid = uid }) return end end
	-- what he wants to have next
	local coins = stock.coins(me.player)
	if me.how.tools then
		for _, tool in Config.TOOLS do
			if not (me.me.tools and me.me.tools[tool.id]) then
				if coins >= tool.price + 150 and (tool.price < 1000 or (me.me.shop or 1) > 1) then ask(w, me, "tool", { id = tool.id }); me.done[tool.id] = me.done[tool.id] or now - me.came end
				break
			end
		end
	end
	if (me.me.shop or 1) < #Config.SHOP and coins >= Config.SHOP[(me.me.shop or 1) + 1].price + 200 then if ask(w, me, "upgrade") then me.done.shop = now - me.came end end
	if chance(w, 0.1) then ask(w, me, "stall", { stall = Rules.one(w.rng, w.m.Live.stalls), slot = w.rng:NextInteger(1, 6) }); if me.deal then return end end
	if not me.done.daily and chance(w, 0.05) then -- the Fake of the Day
		me.done.daily = true; ask(w, me, "daily")
		ask(w, me, "vote", { fake = doubts(w, me, w.m.Forge.daily(w.m.Profiles.time() // 86400)) ~= chance(w, me.how.wrong * 2) })
	end
	if me.deal == nil then ask(w, me, "serve") end
end

local function think(w, me, now)
	if now < me.busy then return end
	if me.lotMe and me.lot and me.lot.stage ~= "over" then me.busy = now + 0.8; evening(w, me, now) return end
	if me.deal and not me.deal.over then talk(w, me, now) return end
	if me.deal then me.deal = nil; me.busy = now + 1.5 return end
	if me.tut then lesson(w, me, now) return end
	if me.open then me.open = nil; ask(w, me, "tut", { act = "open" }) return end -- he closes the window at the end of the lesson
	if w.phase == "Bell" and me.done.stand ~= w.day then
		me.done.stand = w.day
		if chance(w, me.how.goes) then ask(w, me, "stand"); me.busy = now + 2 return end
	end
	atHome(w, me, now)
end

---------------------------------------------------------------- time, and what must always be true
function World:step()
	self.now += 0.2
	for _, name in ORDER do local x = self.m[name]; if x and x.step then x.step(self.now) end end
	self.phase, self.day = self.m.Clock.phase, self.m.Clock.day
	self:listen()
	for _, me in table.clone(self.players) do think(self, me, self.now) end
	self:listen()
end
function World:check()
	local t, where = self.t, {}
	for _, me in self.players do
		local d, name = me.data, me.player.Name
		if d.coins < 0 or d.coins % 1 ~= 0 then error(name .. " has " .. d.coins .. " coins") end
		if self.m.Stock.coins(me.player) < 0 then error(name .. " has held more than he has") end
		local shelf = {}
		for uid, item in d.items do
			if item.uid ~= uid then error("wrong place for " .. uid) end
			if where[uid] then error(uid .. " belongs to two people") end
			where[uid] = true
			if type(item.at) == "number" then
				if shelf[item.at] then error(name .. ": two things on place " .. item.at) end
				shelf[item.at] = true
				if item.at < Config.STAND and (item.trophy or item.state == "fake") then error(name .. ": a proven fake is for sale") end
			end
			local seen = me.items[uid]
			if not seen or seen.at ~= item.at or seen.price ~= item.price or seen.state ~= item.state then error(name .. ": the device knows something else about " .. uid .. " (" .. tostring(seen and seen.at) .. ", " .. tostring(item.at) .. ")") end
		end
		for uid in me.items do if not d.items[uid] then error(name .. ": the device still shows " .. uid) end end
		if me.me.coins ~= d.coins then error(name .. ": the device shows " .. tostring(me.me.coins) .. " coins, he has " .. d.coins) end
		local sum = me.began
		for _, n in me.money do sum += n end
		if sum ~= d.coins then error(name .. " has " .. d.coins .. " coins, but what came and went makes " .. sum) end
	end
	if self.m.Bus.errors ~= 0 then error("errors in a listener of the Bus") end
end
function World:run(seconds, each)
	local till, n = self.now + seconds, 0
	while self.now < till - 1e-6 do
		self:step()
		n += 1
		if n % 5 == 0 then self:check(); if each then each(self) end end
		if n % 10 == 0 then self.t.breathe() end
	end
end
return World
