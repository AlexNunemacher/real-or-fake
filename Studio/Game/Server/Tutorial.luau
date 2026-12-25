--[[
	REAL OR FAKE - the first five minutes of a new player, one step after the other. It only says what comes next: the customers, the stalls
	and the small auction are the same as always. What to press the device shows by itself (Client/Tutorial).

	Tutorial.start()     Tutorial.step(now)
	    1 robot     a customer brings a robot with three eyes: WRONG!, FAKE!, SEND AWAY
	    2 buy       a real card: buy it, put it on the shelf, somebody takes it at once
	    3 worn      a real shoe with scratches: point at them and it gets cheaper
	    4 stall     now he is the customer himself: look at one thing on a stall and decide
	    5 auction   a small auction only for him. The second thing is his own, and it is a fake: now he fools the others
	data.tut = how many steps are done, Config.LEARNED = all of them, or skipped. Who leaves in the middle goes on with the step he was in,
	also with the card that he has already. Only the small auction is over when he leaves: it pays coins, so everybody gets it once.
]]

local Game = game:GetService("ReplicatedStorage").Game
local Config, Net = require(Game.Config), require(Game.Net)
local S = script.Parent
local Bus, Forge, Clock, Profiles, Stock = require(S.Bus), require(S.Forge), require(S.Clock), require(S.Profiles), require(S.Stock)
local Shops, Counter, Shoppers, Auction, Stats = require(S.Shops), require(S.Counter), require(S.Shoppers), require(S.Auction), require(S.Stats)
local Tutorial = { rng = Random.new() }

local STEPS = { "robot", "buy", "worn", "stall", "auction" }
local LATEST = 45 -- seconds: some devices never say that they are ready. Then it begins anyway
local HOME = 1.2 -- seconds from the way home to the first thing of the small auction
local BIDDERS = 3
local clock = 0 -- the time of the last step
local students = {} -- [player] = { n = number of the step, on = it has begun, uid = the thing of this step, seen = his device has said hello, came = since when he waits, at = when the small auction begins, stop = ends it }

local function told(player, q) return { step = STEPS[q.n], n = q.n, of = #STEPS } end


---------------------------------------------------------------- what happens in the steps
local function customer(player, q, look, want, o)
	local item = Forge.make(Tutorial.rng, want)
	o.look, o.patient, q.uid = look, true, item.uid
	Counter.bring(player, item, o)
end
local begin = {
	robot = function(player, q)
		customer(player, q, "bear_2", { id = "boltbot", fake = true, tier = "Lazy", seen = { "count" }, wear = false, eyes = true }, { ask = 75, low = 55, book = { count = "2 eyes" }, only = { "count", "fake", "send" } })
	end,
	buy = function(player, q)
		local mine -- he has bought it already, and then he left: it goes on with this one. The device looks for it in the same way
		for _, item in Stock.items(player) do if item.id == "winklo" and item.from == "customer" and (not mine or item.price) then mine = item end end
		if mine then
			q.uid, q.had = mine.uid, true
			if mine.price then Shoppers.comeNow(player, mine.uid) end
			return
		end
		customer(player, q, "cat_1", { id = "winklo", fake = false, wear = false }, { ask = 70, low = 55, only = { "buy" } })
	end,
	worn = function(player, q)
		customer(player, q, "dog_3", { id = "skyhoopster1", fake = false, wear = "scratched" }, { ask = 80, low = 60, only = { "worn", "buy" } })
	end,
}
local function practice(player, q)
	local own = Forge.make(Tutorial.rng, { id = "rubaduck", fake = true, tier = "Good", seen = { "label" }, wear = false })
	own.from = "gift"
	q.stop = Auction.practice(player, {
		{ item = Forge.make(Tutorial.rng, { id = "boltbot", fake = true, tier = "Decent", seen = { "count", "color" }, wear = false }) },
		{ item = own, mine = true, bots = "real" },
	}, BIDDERS, function() Tutorial.finish(player) end)
end

---------------------------------------------------------------- from step to step
local function done(player, q) -- the next one begins in Tutorial.step, never in the middle of what somebody else is doing
	Stats.step1(player, STEPS[q.n])
	Profiles.get(player).tut = q.n
	q.n += 1
	q.on, q.uid = false, nil
end
function Tutorial.finish(player)
	local q, data = students[player], Profiles.get(player)
	if not q or not data then return end
	students[player] = nil
	if q.n == #STEPS and q.stop then Stats.step1(player, STEPS[q.n]) end
	data.tut = Config.LEARNED
	Profiles.tell(player, { tut = data.tut })
	player:SetAttribute("Learning", nil)
	Counter.pause(player, false)
	Net.send(player, "tut", false)
end

local function here(player) return typeof(player) ~= "Instance" or player.Presence ~= Enum.PlayerPresence.Loading end -- everything is loaded and no advert in front of it
function Tutorial.step(now)
	clock = now
	for player, q in table.clone(students) do
		q.came = q.came or now
		if not q.on then
			if q.seen and here(player) or now - q.came > LATEST then
				q.on = true
				local what = begin[STEPS[q.n]]
				if what then what(player, q) end
				Net.send(player, "tut", told(player, q))
			end
		elseif q.at and now >= q.at then
			q.at = nil
			practice(player, q)
		elseif STEPS[q.n] == "buy" and q.had and not Stock.get(player, q.uid) then -- he threw it away instead of selling it
			q.on, q.had = false, nil
		end
	end
end

function Tutorial.start()
	Bus.on("ready", function(player, data)
		if data.tut >= Config.LEARNED then return end
		students[player] = { n = math.clamp(data.tut + 1, 1, #STEPS) }
		player:SetAttribute("Learning", true)
		Counter.pause(player, true)
	end)
	Bus.on("leaving", function(player, data)
		local q = students[player]
		if not q then return end
		students[player] = nil
		if q.stop then q.stop(); data.tut = Config.LEARNED end
	end)
	Bus.on("over", function(player, deal)
		local q = students[player]
		local how, step = deal.over.how, q and q.on and STEPS[q.n]
		if step == "robot" and how == "sent" and deal.item.uid == q.uid or step == "worn" and how == "bought" and deal.item.uid == q.uid then done(player, q)
		elseif step == "buy" and how == "bought" and deal.item.uid == q.uid then q.had = true
		elseif step == "stall" and deal.kind == "stall" and (how == "bought" or how == "sent" or how == "left") then done(player, q) end
	end)
	Bus.on("stock", function(player, item, _, to) -- the card stands on the shelf: somebody wants it at once
		local q = students[player]
		if q and q.had and item.uid == q.uid and type(to) == "number" and to < Config.STAND then Shoppers.comeNow(player, item.uid) end
	end)
	Bus.on("sold", function(player, item)
		local q = students[player]
		if q and q.had and item.uid == q.uid then q.had = nil; done(player, q) end
	end)
	Bus.hello("tut", function(player)
		local q = students[player]
		if not q then return nil end
		q.seen = true
		return told(player, q)
	end)
	Net.handle("tut", { act = "word" }, function(player, data)
		local q = students[player]
		if not q then return false, "unknown" end
		if data.act == "skip" then
			if q.stop then q.stop(); q.stop = nil end
			Counter.clear(player)
			Tutorial.finish(player)
			return true
		elseif data.act == "next" and STEPS[q.n] == "auction" and q.on and not q.at and not q.stop then
			Shops.go(player, "shop")
			q.at = clock + HOME
			return true
		end
		return false, "unknown"
	end)
	Clock.still = function() -- as long as everybody here is learning the shop time stands still
		for player in Profiles.all() do if not students[player] then return false end end
		return next(students) ~= nil
	end
end

return Tutorial
