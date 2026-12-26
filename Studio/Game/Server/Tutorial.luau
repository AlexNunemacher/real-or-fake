--[[
	REAL OR FAKE - the first visit of a player: the lesson, then two arranged customers. It only says what comes next: the customers and the small auction
	are the same as always. What to press the device shows by itself (Client/Tutorial, Client/Hints).

	THE LESSON       data.tut = how many steps are done, Config.LEARNED = all of them, or skipped
	    1 robot      a customer brings a robot with three eyes: WRONG!, FAKE!, SEND AWAY
	    2 buy        a real card: buy it, put it on the shelf, somebody takes it at once. When it only lies in the back room it goes onto the shelf by itself
	    3 auction    a small auction only for him. First a real thing that all the others call a fake, then his own fake duck, and all of them believe it.
	                 data.first.lot = so many of the two things have had their stamp
	    At the end   what he has won goes onto his shelf, he gets a gift once, and his device shows him a window (message open)
	THE TWO GUESTS   data.first.guests = how many are over. They come one after the other, and nobody else comes meanwhile
	    1            a real shoe with scratches: they make it cheaper
	    2            a fake with one clear mistake: he keeps it for a few coins and can send it to the auction
	Who leaves in the middle goes on where he was. A step or a thing counts in the same moment in which coins and things change hands, so nobody gets anything twice.

	Tutorial.start(now)     Tutorial.step(now)
	Tutorial.again(player, 2)      only for testing (Door): the first visit begins anew, with this step
	Wishes     tut     next = into the small auction, skip = I know it already, open = he has closed the window at the end
	           hint    he does not need this hint any more. Without an id: he wants to see all of them again
	The shop time stands still as long as everybody here is a beginner (Clock.still). When the last of them is done his first auction is near (Clock.soon).
]]
local Game = game:GetService("ReplicatedStorage").Game
local Config, Net, Rules = require(Game.Config), require(Game.Net), require(Game.Rules)
local S = script.Parent
local Bus, Forge, Clock, Profiles, Stock = require(S.Bus), require(S.Forge), require(S.Clock), require(S.Profiles), require(S.Stock)
local Shops, Counter, Shoppers, Auction, Stats, Offers = require(S.Shops), require(S.Counter), require(S.Shoppers), require(S.Auction), require(S.Stats), require(S.Offers)
local Tutorial = { rng = Random.new() }

local STEPS = { "robot", "buy", "auction" }
local LOTS, GUESTS = 2, 2 -- so many things are in the small auction, so many customers are arranged
local LATEST = 45 -- seconds: some devices never say that they are ready. Then it begins anyway
local IDLE = 20 -- seconds: so long his card may lie in the back room
local HOME = 1.2 -- seconds from the way home to the first thing of the small auction
local BIDDERS = 3
local CARD = 70 -- what the card costs, when he has so much
local CLEAR = { -- what the second guest can bring, and the mistake in it: everybody can see these. Not the yellow duck, he has just sold a fake one in the lesson
	{ "captainduckworth", "count" }, { "captainduckworth", "color" }, { "bleepo", "count" }, { "winklo", "count" }, { "tamagotcha", "count" }, { "skyhoopster1", "color" }, { "winklo", "color" }, { "bleepo", "color" },
}
local clock = 0 -- the time of the last step
local students = {} -- [player] = { n = number of the step, on = it has begun, again = he has come back in the middle, uid = the thing of this step, had = he has the card, back = since when it lies in the back room,
--                                  seen = his device has said hello, came = since when he waits, at = when the small auction begins, stop = ends it, duck = uid of his own thing in it }
local guests = {} -- [player] = { n = number of the guest, uid = his thing, nil = he is not on his way yet, since = when the first one began }
local stood = false -- did the shop time stand still at the last step?
local given = {} -- [number in CLEAR] = so often somebody on this server got it

local function told(q) return { step = STEPS[q.n], n = q.n, of = #STEPS, again = q.again } end
local function customer(player, look, want, o) -- he waits as long as it takes and says only one or two words -> the thing that he brings
	local item = Forge.make(Tutorial.rng, want)
	o.look, o.patient, o.short = look, true, true
	Counter.bring(player, item, o)
	return item.uid
end

local function clear() -- the one that came least often here. Friends who begin together would all send the same fake to their first auction otherwise, and after the first stamp everybody knows it
	local least, list = math.huge, {}
	for i in CLEAR do
		local n = given[i] or 0
		if n < least then least, list = n, {} end
		if n == least then table.insert(list, i) end
	end
	local i = Rules.one(Tutorial.rng, list)
	given[i] = least + 1
	return CLEAR[i]
end

---------------------------------------------------------------- after the lesson: the two guests
local bring = {
	function(player)
		return customer(player, "dog_3", { id = "skyhoopster1", fake = false, wear = "scratched" }, { ask = 80, low = 60, soft = true, tip = "worn", hide = { "offer", "tools", "fake", "hearts" } })
	end,
	function(player)
		local q = clear()
		return customer(player, "pig_2", { id = q[1], fake = true, tier = "Good", seen = { q[2] }, wear = false },
			{ ask = 80, low = 60, soft = true, tip = "fake", hide = { "offer", "tools", "hearts", "buy", "no", Offers.trades(player) == false and "cheap" or "send" } }) -- whoever may not trade cannot do anything with a fake
	end,
}
local function invite(player, data)
	local open = data.first.guests < GUESTS
	guests[player] = open and { n = data.first.guests + 1, since = clock } or nil
	Counter.pause(player, open)
end

---------------------------------------------------------------- the end of the lesson
local function halt(player, q) -- ends the small auction. His duck was only there for the lesson
	if q.stop then q.stop() end
	if q.duck then Stock.remove(player, q.duck) end
	q.stop, q.duck = nil, nil
end
local function finish(player, skipped)
	local q, data = students[player], Profiles.get(player)
	students[player] = nil
	halt(player, q)
	if skipped then Counter.clear(player); Stats.skip(player, STEPS[q.n]) else Stats.step1(player, STEPS[q.n]) end
	for uid, item in table.clone(Stock.items(player)) do -- what he has won sells itself now
		local slot = item.from == "auction" and item.state == "real" and item.at == "back" and Stock.slot(player)
		if slot then Stock.move(player, uid, slot, Rules.worth(item)) end
	end
	local first = data.first
	local gift = not first.gift and Config.START.gift or nil
	data.tut, first.lot, first.gift = Config.LEARNED, LOTS, true
	if gift then Stock.earn(player, gift, "start") end
	player:SetAttribute("Learning", nil)
	Profiles.tell(player, { tut = data.tut, first = first })
	Net.send(player, "tut", false)
	Net.send(player, "open", { gift = gift, party = not skipped })
	invite(player, data)
end

---------------------------------------------------------------- the steps
local function done(player, q) -- the next one begins in Tutorial.step, never in the middle of what somebody else is doing
	local data = Profiles.get(player)
	data.tut = q.n
	Profiles.tell(player, { tut = data.tut })
	Stats.step1(player, STEPS[q.n])
	students[player] = { n = q.n + 1, seen = q.seen, came = q.came }
end
local function wanted(player, uid) -- his card stands on the shelf: somebody comes at once and takes it
	Stats.step1(player, "shelf")
	Shoppers.comeNow(player, uid)
end
local function sell(player, q) -- the card goes onto the shelf by itself. "stock" tells us when it stands there
	local item, slot = Stock.get(player, q.uid), Stock.slot(player)
	if item.price then wanted(player, q.uid)
	elseif not slot or not Stock.move(player, q.uid, slot, Rules.worth(item)) then done(player, q) end -- no place for it: he has learned how to buy, that is enough
end
local begin = {
	robot = function(player, q)
		q.uid = customer(player, "bear_2", { id = "boltbot", fake = true, tier = "Lazy", seen = { "count" }, wear = false, eyes = true }, { ask = 75, low = 55, book = { count = "2 eyes" }, only = { "count", "fake", "send" } })
	end,
	buy = function(player, q)
		local mine -- he has bought it already, and then he left. It goes on with this one
		for _, item in Stock.items(player) do if item.id == "winklo" and item.from == "customer" and not item.fake then mine = item end end
		if mine then
			q.uid, q.had = mine.uid, true
			sell(player, q)
		elseif Stock.free(player) < 1 then done(player, q) -- he could not buy it
		else
			local ask = math.min(Stock.coins(player), CARD) -- never more than he has, also when it is rounded. Who has nothing pays $1: the market helps him with that
			q.uid = customer(player, "cat_1", { id = "winklo", fake = false, wear = false }, { ask = ask - ask % Rules.step(ask), only = { "buy" } })
		end
	end,
	auction = function(player) if Profiles.get(player).first.lot >= LOTS then finish(player) end end, -- otherwise it waits for the wish "next"
}
local function stamped(player) -- a thing of the small auction has had its stamp
	local q, first = students[player], Profiles.get(player).first
	first.lot += 1
	Profiles.tell(player, { first = first })
	if first.lot < LOTS then Stats.step1(player, "lot") return end
	Stock.remove(player, q.duck) -- nobody needs it as a trophy, the next fake is a better one
	q.duck = nil
end
local function practice(player, q) -- only the things that have had no stamp yet
	local duck = Forge.make(Tutorial.rng, { id = "rubaduck", fake = true, tier = "Good", seen = { "label" }, wear = false })
	duck.from, q.duck = "gift", duck.uid
	local lots = { { item = duck, mine = true, bots = "real" } }
	if Profiles.get(player).first.lot < 1 then table.insert(lots, 1, { item = Forge.make(Tutorial.rng, { id = "bleepo", fake = false, wear = false }), bots = "fake" }) end
	q.stop = Auction.practice(player, lots, BIDDERS, finish, stamped)
end
local function watch(player, q, now) -- what has become of his card?
	local item = Stock.get(player, q.uid)
	if not item then students[player] = { n = q.n, seen = q.seen, came = q.came } return end -- he threw it away instead of selling it: he gets a new one
	q.back = not item.price and (q.back or now) or nil
	if q.back and now - q.back > IDLE then
		q.back = nil
		sell(player, q)
	end
end

---------------------------------------------------------------- the shop time
local function count() -- how many are here, and how many of them are beginners: they learn, or they have a guest and have not taken too long
	local all, new = 0, 0
	for player in Profiles.all() do
		local g = guests[player]
		all += 1
		if students[player] or g and clock - g.since < Config.DAY.GUESTS then new += 1 end
	end
	return all, new
end
local function still()
	local all, new = count()
	return all > 0 and new == all, all > 0 and new == 0
end

---------------------------------------------------------------- five times a second
local function here(player) return typeof(player) ~= "Instance" or player.Presence ~= Enum.PlayerPresence.Loading end -- everything is loaded and no advert in front of it
function Tutorial.step(now)
	clock = now
	for player, q in table.clone(students) do
		q.came = q.came or now
		if not q.on then
			if q.seen and here(player) or now - q.came > LATEST then
				q.on = true
				begin[STEPS[q.n]](player, q)
				if students[player] == q then Net.send(player, "tut", told(q)) end -- it can be over already
			end
		elseif q.at and now >= q.at then
			q.at = nil
			practice(player, q)
		elseif q.had then watch(player, q, now) end
	end
	for player, g in table.clone(guests) do
		if Profiles.get(player).first.guests >= GUESTS then -- somebody else has said that he knows everything (Door)
			guests[player] = nil
			Counter.clear(player)
			Counter.pause(player, false)
		elseif not g.uid then g.uid = bring[g.n](player) end
	end
	local stands, old = still()
	if stood and old then Clock.soon(now) end -- the last beginner is done. When only somebody older has joined, he keeps his time
	stood = stands
end

---------------------------------------------------------------- it listens
local acts = {} -- the wish tut of somebody who is learning
function acts.skip(player)
	finish(player, true)
	return true
end
function acts.next(player, q)
	if STEPS[q.n] ~= "auction" or q.at or q.stop then return false, "unknown" end
	Shops.go(player, "shop")
	q.at = clock + HOME
	return true
end

function Tutorial.start(now)
	clock = now or 0
	Bus.on("ready", function(player, data)
		if data.tut >= Config.LEARNED then
			if data.first.guests < GUESTS then invite(player, data) end
			return
		end
		students[player] = { n = math.clamp(data.tut + 1, 1, #STEPS), again = data.left ~= nil or nil }
		player:SetAttribute("Learning", true)
		Counter.pause(player, true)
	end)
	Bus.on("leaving", function(player)
		local q = students[player]
		students[player], guests[player] = nil, nil
		if q then halt(player, q) end
	end)
	Bus.on("over", function(player, deal)
		local q, g, how = students[player], guests[player], deal.over.how
		if q and q.uid == deal.item.uid then
			if STEPS[q.n] == "robot" and how == "sent" then done(player, q) elseif how == "bought" then q.had = true end
		elseif g and g.uid == deal.item.uid then -- however it ended
			local data = Profiles.get(player)
			if g.n == 1 and how == "bought" then deal.item.state = "real"; Stock.touch(player, deal.item) end -- the scratched shoe: the help has told him that it is real, so his things say the same
			data.first.guests = g.n
			Profiles.tell(player, { first = data.first })
			Bus.fire("guest", player, g.n)
			guests[player] = g.n < GUESTS and { n = g.n + 1, since = g.since } or nil
			if not guests[player] then Counter.pause(player, false) end
		end
	end)
	Bus.on("stock", function(player, item, _, to)
		local q = students[player]
		if q and q.had and item.uid == q.uid and type(to) == "number" then wanted(player, q.uid) end
	end)
	Bus.on("sold", function(player, item)
		local q = students[player]
		if q and q.had and item.uid == q.uid then done(player, q) end
	end)

	Bus.hello("tut", function(player)
		local q = students[player]
		if not q then return nil end
		q.seen = true
		if STEPS[q.n] == "auction" and Profiles.get(player).first.lot >= LOTS then return nil end -- nothing of it is left: the next step ends the lesson
		return told(q)
	end)
	Bus.hello("open", function(player)
		local data = Profiles.get(player)
		return data and data.tut >= Config.LEARNED and not data.first.open and {} or nil
	end)
	Net.handle("tut", { act = "word" }, function(player, wish)
		local data, q = Profiles.get(player), students[player]
		if not data then return false, "loading" end
		if wish.act == "open" and data.tut >= Config.LEARNED then
			if data.first.open then return true end
			data.first.open = true
			Profiles.tell(player, { first = data.first })
			Bus.fire("open", player)
			return true
		end
		if not q or not acts[wish.act] then return false, "unknown" end
		return acts[wish.act](player, q)
	end)
	Net.handle("hint", { id = "word?" }, function(player, wish)
		local data = Profiles.get(player)
		if not data then return false, "loading" end
		if wish.id and not table.find(Config.HINTS, wish.id) then return false, "unknown" end
		if not wish.id then table.clear(data.hints)
		elseif not data.hints[wish.id] then
			data.hints[wish.id] = true
			Stats.hint(player, wish.id)
		end
		Profiles.tell(player, { hints = data.hints })
		return true
	end)
	Clock.still = function() return (still()) end
end

---------------------------------------------------------------- only for testing
function Tutorial.again(player, n)
	local data, q = Profiles.get(player), students[player]
	if not data then return end
	students[player], guests[player] = nil, nil
	if q then halt(player, q) end
	Net.call("leave", player) -- he may stand at the big auction
	Counter.clear(player)
	n = math.clamp(n, 1, #STEPS)
	data.tut, data.first = n - 1, Profiles.new().first
	students[player] = { n = n, seen = true }
	player:SetAttribute("Learning", true)
	Counter.pause(player, true)
	Profiles.tell(player, { tut = data.tut, first = data.first })
end

return Tutorial
