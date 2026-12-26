--[[
	REAL OR FAKE - one saved game per player: loads it, saves it, and finishes the sales that were still open when he left.
	What is in it and everything that can happen to it: HOW THE GAME CODE WORKS.md, section 7.

	Profiles.start()                        from now on everybody who comes is loaded and everybody who goes is saved. Answers hello: "me" and "news"
	Profiles.step(now)                      saves everybody once every Config.SAVE.every seconds
	Profiles.get(player) -> data or nil     the living table, what you change in it will be saved. nil = not loaded yet, or already gone
	Profiles.all() -> { [player] = data }
	Profiles.save(player) -> bool           waits. true = this state or a newer one is in the store. Only for important moments
	Profiles.tell(player, { eye = 5 })      small news for his screens (message "me")
	Profiles.safe(player) -> bool           false = his saved game is not here, or could not be saved for a while. He may not send, stand or bid
	Profiles.new() -> data                  the game of somebody who is here for the first time
	Profiles.learned(data) -> data          from now on he counts as somebody who knows the game: lesson, first guests and all hints are done
	Profiles.steps[1] = function(data) end  makes version 2 out of a saved game of version 1. Every new Config.VERSION needs one

	TESTS    Profiles.enter(player), Profiles.leave(player)      somebody comes, somebody goes. In the game this happens by itself. Both wait
	         He shall come with a game of yours?                 Store.open("Players_v1"):update("User_" .. player.UserId, function() return data end) before he enters
	         Profiles.crash()                                    forgets everybody without saving, like a server that dies
	         Profiles.time = function() return 1000 end          the clock, in seconds
	         Profiles.kick = function(player, text) end          sends somebody away
	         Profiles.wait = function(seconds) task.wait() end   the pauses between two questions. It has to wait at least a moment: the last save never gives up

	THE LOCK   Only one server may have a saved game open, or two would overwrite each other. So the saved table carries
	           lock = { id = this visit, at = time of the last save }. Whoever comes and finds the young lock of another visit waits.
	           A lock older than Config.SAVE.lock belongs to a server that died. Every save looks first whether the lock is still its own.
]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local Game = game:GetService("ReplicatedStorage").Game
local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
local Bus, Store = require(script.Parent.Bus), require(script.Parent.Store)

local Profiles = { steps = {}, rng = Random.new(), time = os.time, wait = task.wait }
function Profiles.kick(player, text) player:Kick(text) end

local ASK, MOST = 5, 120 -- seconds: while another server has the game open we ask again this often, and at most so long. Longer than Config.SAVE.lock, or nobody could come back after a crash
local AGAIN = 15 -- seconds until the last save is tried again
local NEWS = 6 -- so many messages are kept for somebody who was away, the newest ones
local ELSEWHERE = "Your shop is still open on another server. Please join again in a minute."
local UPDATED = "The game was updated. Please join again!"
local NOT_HERE = "Your saved game is not here right now. Please join again later."

local games, sales = Store.open("Players_v1"), Store.open("Sales_v1")
local all = {} -- [player] = data, everybody who plays
local visits = {} -- [player] = me, from the moment he comes until his last save is done
--[[
	me = { player, id = of the lock, key = in the store,
		data = the living table, nil while loading          at = time of the last good save. From then on the others count how old our lock is
		over = nil: the game is ours    true: the last save is written    false: we may not write it. It never got here, or another visit has it now
		last = true: he is gone, the next save is the last one and gives the lock back          dead = true: Profiles.crash()
		loading, leaving, now, next = jobs: enter, leave, the running save, the save that waits for its turn
		due = time of the next regular save          told = what his screens know about "safe" }
]]

-- a job is something that takes a while. Others can wait until it is finished
local function waitFor(job)
	if not job.finished then
		table.insert(job, coroutine.running())
		coroutine.yield()
	end
	return job.answer
end
local function finish(job, answer)
	job.finished, job.answer = true, answer
	for _, thread in ipairs(job) do task.spawn(thread) end
end

local function gone(me) return me.dead or me.leaving ~= nil or me.player.Parent == nil end
local function ours(me, saved) return not me.dead and saved ~= nil and saved.lock ~= nil and saved.lock.id == me.id end
local function forget(me) if visits[me.player] == me then visits[me.player] = nil end end

---------------------------------------------------------------- what is in a saved game
function Profiles.new()
	return {
		v = Config.VERSION, coins = Config.START.coins, rep = Config.REP.start, eye = 0, shop = 1, tools = {}, items = {}, found = {}, refunds = 0, saved = 0, waited = 0,
		stats = { days = 0, sold = 0, caught = 0, fooled = 0, calls = 0, right = 0, best = 0 },
		settings = { music = Config.SETTINGS.music, sound = Config.SETTINGS.sound, voice = Config.SETTINGS.voice, buzz = Config.SETTINGS.buzz },
		tut = 0, first = { lot = 0, gift = false, open = false, guests = 0, believed = false }, hints = {}, -- the first day, one thing after the other (Tutorial)
		card = { marks = {}, full = 0 }, -- Fake of the Day (Daily)
		buys = {}, news = {}, lost = {}, joined = Profiles.time(),
		extra = { throws = 0, hosts = 0, visits = 0, nights = 0, sales = 0, look = {}, seen = {}, paid = {} }, -- what costs Robux, and when he may see it (Offers)
	}
end

function Profiles.learned(data)
	data.tut, data.first, data.hints = Config.LEARNED, { lot = 2, gift = true, open = true, guests = 2, believed = true }, {}
	for _, id in Config.HINTS do data.hints[id] = true end
	return data
end

local function take(data, item) -- into the back room. A thing this server does not know is only kept
	item.at, item.price = "back", nil
	local place = Catalog.items[item.id] and data.items or data.lost
	place[item.uid] = item
end
local function called(item) return Catalog.items[item.id] and Catalog.items[item.id].name or "item" end
local function news(data, kind, icon, text) table.insert(data.news, { text = text, kind = kind, icon = icon }) end

-- makes an older or strange saved game fit for this version of the game. Nothing is thrown away
local function repair(data)
	for v = data.v, Config.VERSION - 1 do
		Profiles.steps[v](data)
		data.v = v + 1
	end
	if not data.first and (data.tut or 0) >= Config.LEARNED then Profiles.learned(data) end -- he knew the game before the lesson had these parts
	local new = Profiles.new()
	local function fill(part, from) for k, x in from do if part[k] == nil then part[k] = x end end end
	fill(data, new)
	for _, part in { "stats", "settings", "extra", "first", "card" } do fill(data[part], new[part]) end
	for uid, item in data.lost do -- an older server did not know this thing, but we do
		if Catalog.items[item.id] then
			data.lost[uid] = nil
			take(data, item)
		end
	end
	local shop, free = Config.SHOP[data.shop], {} -- free = the places of this shop, each for one thing
	for i = 1, shop.slots do free[i] = true end
	for i = 1, shop.stands do free[Config.STAND + i] = true end
	for uid, item in data.items do
		if not Catalog.items[item.id] then data.lost[uid], data.items[uid] = item, nil
		elseif free[item.at] then free[item.at] = nil
		else
			if item.at == "auction" then news(data, "info", "hammer", "Your " .. called(item) .. " waits in your back room. Send it again!") end -- he had sent it in, and then he was gone
			item.at, item.price = "back", nil
		end
	end
end

---------------------------------------------------------------- loading. Every part says how it went:
-- "open" = fine, "gone" = he left or was sent away, "failed" = the store gives no answer
local function open(me)
	for i = 0, MOST / ASK do
		if i > 0 then Profiles.wait(ASK) end
		if gone(me) then return "gone" end
		local ok, saved = games:update(me.key, function(old)
			local now = Profiles.time()
			if old and old.v > Config.VERSION then return nil end
			if old and old.lock and old.lock.id ~= me.id and now - old.lock.at < Config.SAVE.lock then return nil end
			local data = old or Profiles.new()
			data.lock = { id = me.id, at = now }
			return data
		end, { me.player.UserId })
		if gone(me) then return "gone" end
		if not ok then return "failed" end
		if ours(me, saved) then return "open", saved end
		if saved.v > Config.VERSION then
			Profiles.kick(me.player, UPDATED)
			return "gone"
		end
	end
	Profiles.kick(me.player, ELSEWHERE)
	return "gone"
end

local function found(data, item) -- a real one is in his Guidebook now, like Progress.found does it. The news tells him already
	if not item.fake and Catalog.items[item.id] then data.found[item.id] = true end
end

-- finishes what the auction had not finished when he left. Whoever writes the record of a sale first decides:
-- the server that sold the thing, or we, that the sale is off. So both players always end with the same result
local function settle(me, data)
	local function record(sale) return sales:update(sale, function(old) return old or { off = true } end) end
	local auction = data.auction
	if auction then
		local ok, sale = true, { off = true } -- nobody had bought it yet
		if auction.sale then ok, sale = record(auction.sale) end
		if gone(me) then return "gone" end
		if not ok then return "failed" end
		if sale.off then
			take(data, auction.item)
			news(data, "info", "hammer", "Your " .. called(auction.item) .. " is back from the auction.")
		else
			data.coins += sale.gets
			found(data, auction.item)
			news(data, "good", "coin", "Your " .. called(auction.item) .. " was sold for " .. Rules.money(sale.gets) .. "!")
		end
		data.auction = nil
		me.due = -math.huge -- the next step saves it
	end
	for id, how in data.buys do
		local ok, sale = record(id)
		if gone(me) then return "gone" end
		if not ok then return "failed" end
		if sale.off then
			news(data, "info", "hammer", "The sale did not work. You keep your coins!")
			if how == "refund" then data.refunds -= 1 end -- nobody has paid it
		else
			data.coins = math.max(data.coins - sale.pays, 0)
			take(data, sale.item)
			found(data, sale.item)
			news(data, "good", "hammer", "You bought " .. called(sale.item) .. " for " .. Rules.money(sale.pays) .. "! It is in your back room.")
		end
		data.buys[id] = nil
		me.due = -math.huge
	end
	return "open"
end

local function load(me) -- also returns the data
	local how, data = open(me)
	if how ~= "open" then return how end
	me.at, data.lock = data.lock.at, nil
	local fine, why = pcall(function()
		repair(data)
		how = settle(me, data)
	end)
	if fine then return how, data end
	warn("Profiles " .. me.key .. ": " .. tostring(why)) -- something in it is broken. Better he plays without it today than we save a mistake over it
	return "failed"
end

---------------------------------------------------------------- saving
local function write(me)
	if me.over ~= nil then return me.over end
	local still
	local ok, saved = games:update(me.key, function(old)
		still = ours(me, old) -- the last call counts
		if not still then return nil end
		local new = table.clone(me.data)
		new.lock = not me.last and { id = me.id, at = Profiles.time() } or nil
		return new
	end, { me.player.UserId })
	if not ok then return false end
	if still and saved.lock then
		me.at = saved.lock.at
		return true
	end
	me.over = still
	if not still and not gone(me) then Profiles.kick(me.player, ELSEWHERE) end
	return still
end

-- one save after another. Only one waits for its turn, and whoever comes then joins it: it writes the table as it is when it starts
local function save(me)
	if me.next then return waitFor(me.next) end
	local job = {}
	if me.now then
		me.next = job
		waitFor(me.now)
		me.next = nil
	end
	me.now = job
	local fine, good = pcall(write, me)
	me.now = nil
	finish(job, fine and good)
	if not fine then error(good, 0) end -- only in tests: something in the table cannot be saved
	return good
end

local function unlock(me) -- gives the lock back, if it is ours, and changes nothing else
	games:update(me.key, function(old)
		if not ours(me, old) then return nil end
		old.lock = nil
		return old
	end, { me.player.UserId })
end

---------------------------------------------------------------- somebody comes, somebody goes
function Profiles.enter(player)
	if visits[player] then return end
	local me = { player = player, id = HttpService:GenerateGUID(false), key = "User_" .. player.UserId, loading = {} }
	visits[player] = me
	local how, data = load(me)
	if how == "gone" then
		unlock(me)
		forget(me)
	else
		if how == "failed" then -- he may play, but nothing of it is ever saved
			data = Profiles.learned(Profiles.new())
			data.hints = {} -- perhaps it is his first time. Then at least somebody helps him
			news(data, "bad", "lock", NOT_HERE)
			me.over = false
		end
		me.data, all[player] = data, data
		me.told = Profiles.safe(player)
		Bus.fire("ready", player, data)
		data.left = nil -- everything that happened while he was away has been counted now. If this server dies, it does not count again
	end
	finish(me.loading)
end

function Profiles.leave(player)
	local me = visits[player]
	if not me then return end
	if me.leaving then return waitFor(me.leaving) end
	me.leaving = {}
	waitFor(me.loading)
	if me.data then
		Bus.fire("leaving", player, me.data)
		all[player] = nil
		me.data.left = Profiles.time()
		me.last = true
		while me.over == nil do
			save(me)
			if me.over == nil then Profiles.wait(AGAIN) end
		end
		if not me.over then unlock(me) end -- his game never got here, but perhaps our lock did
	end
	forget(me)
	finish(me.leaving)
end

function Profiles.crash()
	for _, me in visits do me.dead = true end
	all, visits = {}, {}
end

---------------------------------------------------------------- for everybody
function Profiles.get(player) return all[player] end
function Profiles.all() return all end
function Profiles.save(player)
	local me = visits[player]
	return me ~= nil and me.data ~= nil and save(me)
end
function Profiles.tell(player, part) Net.send(player, "me", part) end
function Profiles.safe(player)
	local me = visits[player]
	return all[player] ~= nil and me.over == nil and Profiles.time() - me.at < Config.SAVE.lock
end

function Profiles.step(now)
	for player in all do
		local me = visits[player]
		me.due = me.due or now + Profiles.rng:NextNumber() * Config.SAVE.every -- everybody at his own moment, or all would ask the store at once
		if now >= me.due then
			me.due = now + Config.SAVE.every
			task.spawn(save, me)
		end
		local safe = Profiles.safe(player)
		if safe ~= me.told then
			me.told = safe
			Profiles.tell(player, { safe = safe })
		end
	end
end

function Profiles.start()
	Bus.hello("me", function(player) -- coins come from Stock
		local d = all[player]
		return d and { rep = d.rep, eye = d.eye, shop = d.shop, tools = d.tools, found = d.found, stats = d.stats, settings = d.settings, tut = d.tut, first = d.first, hints = d.hints, snacks = d.snacks, safe = Profiles.safe(player) }
	end)
	Bus.hello("news", function(player)
		local d = all[player]
		if not d then return nil end
		local list = d.news
		d.news = {}
		while #list > NEWS do table.remove(list, 1) end
		return list
	end)
	if not RunService:IsRunning() then return end -- in a test nobody comes by himself, and a connection would keep the whole run in Studio's memory
	Players.PlayerAdded:Connect(Profiles.enter)
	Players.PlayerRemoving:Connect(Profiles.leave)
	for _, player in Players:GetPlayers() do task.spawn(Profiles.enter, player) end
end

return Profiles
