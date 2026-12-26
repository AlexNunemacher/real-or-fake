-- Stand-ins: Models,Shops
--[[
	The first visit with all the real modules around it: the lesson, the two arranged customers, the shop time.
	1  Every step by itself: what comes, what his device gets, and what happens when there is no place, when he has no coins or when he does nothing.
	2  Whole first visits. At EVERY moment, that is after every step of the server and after everything he has pressed, he leaves and comes back, or presses SKIP.
	   The books are kept from the Bus: nobody may get anything twice, and nobody may lose anything. And the Door may begin the visit anew whenever it wants.
	3  The shop time: when it stands still, when it goes on, and when the first auction is near.
	A child here can only send wishes, as a device does.
]]
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Rules, Lines, Net, Fake = require(Game.Config), require(Game.Rules), require(Game.Lines), require(Game.Net), require(script.Parent.Fake)
	local Bus, Live, Store, Clock, Profiles, Stock = require(Server.Bus), require(Server.Live), require(Server.Store), require(Server.Clock), require(Server.Profiles), require(Server.Stock)
	local Stats, Progress, Models, Shops, Desk, Extras, Offers = require(Server.Stats), require(Server.Progress), require(Server.Models), require(Server.Shops), require(Server.Desk), require(Server.Extras), require(Server.Offers)
	local Forge, Counter, Shoppers, Auction, Tutorial = require(Server.Forge), require(Server.Counter), require(Server.Shoppers), require(Server.Auction), require(Server.Tutorial)
	local DAY, LOT, LEARNED, GIFT, COINS = Config.DAY, Config.LOT, Config.LEARNED, Config.START.gift, Config.START.coins
	local PARTS = { Live, Stock, Stats, Progress, Shops, Desk, Extras, Offers, Counter, Shoppers, Auction, Tutorial, Clock, Profiles } -- in the order of Main

	local now = 1000
	Store.memory()
	Profiles.time = function() return math.floor(now) end
	Offers.policy = function(p) return { IsPaidItemTradingAllowed = p.Name ~= "Jon" } end -- what Roblox says: Jon may not trade with others
	Offers.wait = function() coroutine.yield() end
	local funnel, others = {}, {} -- [UserId] = the steps of the first visit that the creator page hears of, and the other events: "Skip buy"
	Stats.send = function(kind, p, a, b, c)
		local list = kind == "LogOnboardingFunnelStepEvent" and funnel or kind == "LogCustomEvent" and others
		if not list then return end
		list[p.UserId] = list[p.UserId] or {}
		table.insert(list[p.UserId], list == funnel and b or a .. " " .. tostring(c.CustomField01 or b))
	end

	---------------------------------------------------------------- what a device knows, and the books
	local box = {} -- [player] = { me = { ... }, [message] = the last one, false = nothing any more }
	local leaks = {} -- somebody has heard a secret
	local function wire(v) -- a device gets a copy. It does not see what changes on the server later
		if type(v) ~= "table" then return v end
		local out = {}
		for k, x in v do out[k] = wire(x) end
		return out
	end
	local function hear(p, name, data)
		local b, secret = box[p], Fake.secret(data)
		if secret then table.insert(leaks, name .. secret) end
		if not b then return end
		if name == "me" then for k, v in data do b.me[k] = wire(v) end else b[name] = wire(data) end
	end
	Net.send = hear
	Net.all = function(name, data) for p in box do hear(p, name, data) end end
	local books = {} -- [UserId] = { [why] = { coins, coins, ... } }: every coin that came or went
	Bus.on("coins", function(p, by, why)
		books[p.UserId] = books[p.UserId] or {}
		books[p.UserId][why] = books[p.UserId][why] or {}
		table.insert(books[p.UserId][why], by)
	end)
	local heard = {} -- "open", "guest 1": what the others hear on the Bus
	Bus.on("open", function() table.insert(heard, "open") end)
	Bus.on("guest", function(_, n) table.insert(heard, "guest " .. n) end)

	for _, part in PARTS do part.start(now) end

	local function step(seconds)
		now += seconds or 0.2
		for _, part in PARTS do if part.step then part.step(now) end end
	end
	local function go(seconds) for _ = 1, math.round(seconds * 5) do step() end t.breathe() end
	local function till(what, fn, seconds) -- until this has happened
		for _ = 1, (seconds or 30) * 5 do if fn() then return end; step() end
		error(what .. " never happens", 2)
	end
	local function come(name, saved, id) -- he joins with this saved game. saved = function(data), nil: he has none, or it is there from his last visit (id)
		local p = Fake.player(name, id)
		if saved then local data = Profiles.new(); saved(data); Store.open("Players_v1"):update("User_" .. p.UserId, function() return data end) end
		box[p] = { me = {} }
		Profiles.enter(p)
		return p
	end
	local function hello(p) -- his device is ready -> the answer
		local all = wire(Bus.helloFor(p))
		box[p] = { me = all.me, tut = all.tut or false, open = all.open or false, lot = all.lot or false, lotMe = all.lotMe or false, deal = all.deal or false }
		return all
	end
	local function new(name, saved) local p = come(name, saved); hello(p) return p end
	local function leave(p) Fake.leave(p); Profiles.leave(p); box[p] = nil end
	local function back(p) leave(p); go(0.4); local q = come(p.Name, nil, p.UserId); t.equal(hello(q).news, {}, "nothing was lost, so there is nothing to tell") return q end
	local function fresh(seed) -- everybody goes home, and a new day begins. The same seed: the same story
		for p in table.clone(Profiles.all()) do leave(p) end
		for i, part in PARTS do if part.rng then part.rng = Random.new((seed or 1) * 100 + i) end end
		for _, list in { Models.given, Shops.wents, heard } do table.clear(list) end
		now += 1
		Clock.day += 1
		Clock.start(now)
	end
	local function scene(name, fn)
		t.test(name, function()
			fresh(); fn()
			t.equal({ leaks, Bus.errors }, { {}, 0 })
		end)
	end

	---------------------------------------------------------------- what a child does
	local function wish(p, name, more) return Net.call(name, p, more or {}) end
	local function tut(p, act) return wish(p, "tut", { act = act }) end
	local function deal(p, act, more) local q = more or {}; q.act = act; return Net.call("deal", p, q) end
	local function talk(p) -- with the one who stands at his counter -> what his device gets. nil: nobody comes
		for _ = 1, 40 do
			if wish(p, "serve") then return box[p].deal end
			step()
		end
		return nil
	end
	local function flaw(item) -- what is wrong with it
		for _, what in Config.SEEN do if item.fake and item.fake[what] then return what end end
		return item.wear and "worn" or nil
	end
	local function act(p) -- one thing, always what the hand shows him -> did he do something?
		local b, talks = box[p], Desk.deal(p)
		if talks then
			local v, item = talks:view(), talks.item
			local bad = flaw(item)
			if v.stamped then return deal(p, v.hide and table.find(v.hide, "send") and "cheap" or "send") end
			if bad and not v.found[bad] then return deal(p, "wrong", { what = bad }) end
			return deal(p, item.fake and "stamp" or "buy")
		end
		local lot, mine = b.lot, b.lotMe
		if lot and mine and lot.run == "practice" then
			local seen = { n = lot.n, stage = lot.stage }
			if lot.stage == "inspect" then
				if mine.mine then return not lot.line and wish(p, "line", { n = 1 }) end
				return mine.call and wish(p, "skip", seen) or wish(p, "call", { fake = false })
			elseif lot.stage == "bid" then return not mine.mine and (mine.lead and wish(p, "skip", seen) or wish(p, "bid", { price = lot.small })) end
			return lot.truth ~= nil and wish(p, "skip", seen)
		end
		if b.tut then
			if b.tut.step == "auction" and tut(p, "next") then return true end
			for uid, item in Stock.items(p) do if item.id == "winklo" and item.at == "back" then return wish(p, "shelve", { uid = uid }) end end
		elseif b.open then
			b.open = false
			return tut(p, "open")
		end
		return wish(p, "serve")
	end
	local function play(p, over, seconds) -- until over() is true
		for _ = 1, (seconds or 240) * 5 do
			if over() then return end
			act(p); step()
		end
		error(string.format("he is stuck: tut %d, thing %d, guest %d", Profiles.get(p).tut, Profiles.get(p).first.lot, Profiles.get(p).first.guests), 2)
	end
	local function learned(p) return function() return Profiles.get(p).tut == LEARNED end end
	local function things(p) -- "winklo shelf", "bleepo back": what he has
		local out = {}
		for _, item in Stock.items(p) do table.insert(out, item.id .. (item.price and " shelf" or " back")) end
		table.sort(out)
		return out
	end
	local made = Random.new(77)
	local function add(data, at, id) -- one more thing in his saved game
		local item = Forge.make(made, { id = id or "boltbot", fake = false, wear = false })
		item.at, item.price, item.from, item.paid = at, type(at) == "number" and 100 or nil, "customer", 50
		data.items[item.uid] = item
	end
	local function full(data) for i = 1, Config.SHOP[1].slots do add(data, i) end end -- no place on his shelf

	---------------------------------------------------------------- 1  the beginning
	scene("nothing happens before his device is ready, but at last it begins anyway", function()
		local p = come("Slow")
		t.equal({ p:GetAttribute("Learning"), wish(p, "serve") }, { true, false, "nobody" })
		go(30); t.equal({ wish(p, "serve") }, { false, "nobody" })
		go(14); t.equal({ wish(p, "serve") }, { false, "nobody" }); go(5); t.equal(talk(p).id, "boltbot", "some devices never say that they are ready")
		t.equal(Bus.helloFor(p).tut, { step = "robot", n = 1, of = 3 }, "this one says so later than ever")
		p = come("Never"); go(46); talk(p); deal(p, "wrong", { what = "count" }); deal(p, "stamp"); t.ok((deal(p, "send"))); go(1); t.equal(talk(p).id, "winklo", "the next step does not wait again")
	end)
	scene("the robot with three eyes", function()
		local p = come("Ann")
		t.equal(hello(p).tut, { step = "robot", n = 1, of = 3 }); step(); t.equal(box[p].tut, { step = "robot", n = 1, of = 3 })
		local v = talk(p)
		t.equal({ v.id, v.only, v.book, v.ends, v.hide, v.tip, v.say }, { "boltbot", { "count", "fake", "send" }, { count = "2 eyes" }, nil, nil, nil, Lines.short.hello })
		for _, no in { { "buy" }, { "refuse" }, { "aside" }, { "wrong", "color" }, { "offer" } } do t.equal({ deal(p, no[1], { what = no[2], price = 60 }) }, { false, "only" }, no[1]) end
		go(400); t.ok(Desk.deal(p), "he has all the time of the world")
		t.ok((deal(p, "wrong", { what = "count" }))); t.equal(box[p].deal.found, { count = "There are 3 eyes" }); t.ok((deal(p, "stamp"))); t.ok((deal(p, "send")))
		t.equal({ Stock.coins(p), Profiles.get(p).tut, box[p].me.tut, box[p].tut.step }, { COINS + 10, 1, 1, "robot" }, "the next step does not begin in the middle of this")
		step(); t.equal(box[p].tut, { step = "buy", n = 2, of = 3 })
	end)

	---------------------------------------------------------------- 1  the card
	local function two(more) return function(data) data.tut = 1; if more then more(data) end end end -- he comes for step 2
	local function card(p) for uid, item in Stock.items(p) do if item.id == "winklo" then return item, uid end end return nil end
	local function buys(p) t.ok(talk(p), "nobody brings a card"); t.ok((deal(p, "buy"))); return card(p) end
	local function sold(p) till("somebody takes it", function() return not card(p) end) end
	scene("the real card: he buys it, puts it on the shelf, and somebody takes it at once", function()
		local p = new("Ann", two())
		local v = talk(p)
		t.equal({ v.id, v.ask, v.only, v.ends, v.say }, { "winklo", 70, { "buy" }, nil, Lines.short.hello })
		t.ok((deal(p, "buy"))); local item, uid = card(p)
		t.equal({ item.fake, item.odd, item.wear, item.at, Stock.coins(p) }, { nil, nil, nil, "back", COINS - 70 })
		go(5); t.equal(Profiles.get(p).tut, 1)
		t.ok((wish(p, "shelve", { uid = uid, slot = 2, price = 125 }))) -- he may decide everything himself
		t.equal(funnel[p.UserId][#funnel[p.UserId]], "shelf")
		local began = now; sold(p); t.ok(now - began < 10, "he does not wait long")
		t.equal({ Stock.coins(p), Profiles.get(p).tut }, { COINS - 70 + 125, 2 }); step(); t.equal(box[p].tut, { step = "auction", n = 3, of = 3 })
	end)
	scene("he does nothing with his card: after 20 seconds it goes onto the shelf by itself, also when he takes it down again", function()
		local p = new("Ann", two())
		local item, uid = buys(p)
		go(19); t.equal(item.at, "back"); go(1.6); t.equal({ item.at, item.price }, { 1, Rules.worth(item) })
		go(2); t.ok((wish(p, "unshelve", { uid = uid }))); go(19); t.equal(item.at, "back", "20 seconds again"); go(1.6); t.equal(item.at, 1)
		sold(p); go(20); t.equal({ Stock.coins(p), #books[p.UserId].shopper }, { COINS - 70 + 100, 1 }, "two people have come for it, one has paid")
	end)
	scene("he throws his card away: somebody brings another one", function()
		local p = new("Ann", two())
		local _, uid = buys(p)
		t.ok((wish(p, "scrap", { uid = uid }))); local coins = Stock.coins(p)
		t.equal(talk(p).ask, 70); deal(p, "buy"); t.ok(card(p)); t.equal(Stock.coins(p), coins - 70)
	end)
	scene("back again with the card: in the back room, or on the shelf. Nobody brings a second one, and somebody comes at once", function()
		for _, shelf in { false, true } do
			local p = new("Bob", two()); local _, uid = buys(p)
			if shelf then t.ok((wish(p, "shelve", { uid = uid, slot = 3, price = 90 }))) end
			p = back(p)
			t.equal(box[p].tut, { step = "buy", n = 2, of = 3, again = true })
			step(); t.equal({ things(p), wish(p, "serve") }, { { "winklo shelf" }, false, "nobody" })
			sold(p); step(); t.equal({ Stock.coins(p), box[p].tut.step, box[p].tut.again }, { COINS - 70 + (shelf and 90 or 100), "auction" })
		end
	end)
	scene("no place on the shelf: he has learned how to buy, that is enough", function()
		local comes = Shoppers.step; Shoppers.step = nil -- today nobody buys anything
		local p = new("Ann", two(full))
		buys(p); go(19); t.equal(Profiles.get(p).tut, 1); go(1.6); t.equal({ Profiles.get(p).tut, card(p).at }, { 2, "back" }, "the card is still his")
		p = new("Bob", two(function(data) full(data); add(data, "back", "winklo") end)) -- he comes back with it
		step(); t.equal({ Profiles.get(p).tut, card(p).at }, { 2, "back" })
		Shoppers.step = comes
	end)
	scene("no place in the back room: nobody brings a card, and the lesson goes on. In the small auction nothing gets lost", function()
		local p = new("Ann", two(function(data) for _ = 1, Config.SHOP[1].back do add(data, "back") end; for _, item in data.items do item.state = "real" end end))
		go(1); t.equal({ Profiles.get(p).tut, wish(p, "serve") }, { 2, false, "nobody" })
		play(p, learned(p))
		local other, bleepo = 0, 0; for _, name in things(p) do if name == "boltbot back" then other += 1 elseif name == "bleepo shelf" then bleepo += 1 end end
		t.equal({ other, bleepo }, { Config.SHOP[1].back, 1 }, "only what he has won goes onto the shelf by itself")
	end)
	scene("few coins: the card never costs more than he has", function()
		for _, q in { { 5, 5 }, { 63, 60 }, { 69, 65 }, { 70, 70 }, { 4000, 70 }, { 1, 1 } } do
			local p = new("Poor", two(function(data) data.coins, data.saved = q[1], 99 end)) -- saved: the market does not help him any more
			t.equal(talk(p).ask, q[2], "with $" .. q[1]); t.ok((deal(p, "buy"))); t.equal(Stock.coins(p), q[1] - q[2])
			play(p, learned(p))
		end
		local p = new("Zero", two(function(data) data.coins = 0 end))
		t.equal(talk(p).ask, 1); play(p, learned(p)); t.equal({ books[p.UserId].gift, #books[p.UserId].customer }, { { Config.RESCUE.gift }, 1 }, "the market helps him")
	end)

	---------------------------------------------------------------- 1  the small auction
	local function three(lot, more) return function(data) data.tut, data.first.lot = 2, lot or 0; if more then more(data) end end end -- he comes for step 3
	local function begins(p) t.ok((tut(p, "next"))); till("the small auction", function() return box[p].lot and box[p].lotMe end, 3) end
	local function stage(p, name, n) play(p, function() local lot = box[p].lot; return lot and lot.stage == name and lot.n == (n or lot.n) end) end
	local function stamp(p, n) play(p, function() local lot = box[p].lot; return lot and lot.truth and lot.n == n end) end
	scene("the small auction waits for him. First a real thing that nobody believes in, then his duck, and all of them believe it", function()
		local p = new("Ann", three())
		go(100); t.equal({ box[p].lot, #Shops.wents }, { false, 0 }, "he reads the card")
		t.equal({ tut(p, "next") }, { true }); t.equal(Shops.wents, { { p, "shop" } }); t.equal({ tut(p, "next") }, { false, "unknown" }, "twice")
		go(1); t.equal(box[p].lot, false, "he has to get home first"); go(0.6); t.ok(box[p].lotMe); t.equal({ tut(p, "next") }, { false, "unknown" })
		local lot = box[p].lot
		t.equal({ lot.run, lot.n, lot.of, lot.id, lot.stage, lot.seller, #lot.people }, { "practice", 1, 2, "bleepo", "inspect", nil, 4 })
		stamp(p, 1); lot = box[p].lot
		t.equal({ lot.truth, lot.caught, lot.fooled, lot.callers, lot.winnerId, box[p].lotMe.right }, { "real", 0, 0, 4, p.UserId, true })
		local no = 0; for _, word in lot.said do no += word == "fake" and 1 or 0 end; t.equal(no, 3, "all the others were wrong")
		local paid = lot.price
		t.equal({ things(p), Stock.coins(p), Profiles.get(p).first.lot, box[p].me.first.lot }, { { "bleepo back" }, COINS + 10 - paid, 1, 1 }, "all of it in the same moment")
		stage(p, "inspect", 2); lot = box[p].lot
		t.equal({ lot.id, lot.sellerId, box[p].lotMe.mine, #box[p].lotMe.lines }, { "rubaduck", p.UserId, true, 3 })
		stamp(p, 2); lot = box[p].lot
		t.equal({ lot.truth, lot.fooled, lot.busted, box[p].lotMe.easy }, { "fake", 3, false })
		t.equal({ things(p), Stock.coins(p), Profiles.get(p).first.lot, Profiles.get(p).tut }, { { "bleepo back" }, COINS + 30 - paid + lot.price, 2, 2 }, "the duck is gone, he does not need it as a trophy")
		-- the end
		go(30); t.equal(Profiles.get(p).tut, 2, "he still reads"); wish(p, "skip"); step()
		local item = select(2, next(Stock.items(p)))
		t.equal({ item.id, item.at, item.price }, { "bleepo", 1, Rules.worth(item) }, "what he has won sells itself")
		t.equal({ box[p].lot, box[p].lotMe, box[p].tut, box[p].open }, { false, false, false, { gift = GIFT, party = true } })
		t.equal({ Stock.coins(p), box[p].me.tut, box[p].me.first.gift, p:GetAttribute("Learning"), next(Models.given) }, { COINS + 30 - paid + lot.price + GIFT, LEARNED, true })
	end)
	scene("he calls it a fake, or he does nothing at all: the lesson goes on, and he has not lost anything", function()
		local p = new("Ann", three())
		begins(p); wish(p, "call", { fake = true }); wish(p, "skip"); step(); wish(p, "skip")
		till("the stamp", function() return box[p].lot.truth end); t.equal({ box[p].lotMe.right, box[p].lot.price, things(p), Stock.coins(p) }, { false, nil, {}, COINS })
		play(p, learned(p)); t.equal({ things(p), #books[p.UserId].auction }, { {}, 1 })
		p = new("Asleep", three()); begins(p)
		till("the end", learned(p), 6 * LOT.PRACTICE); t.equal({ things(p), Profiles.get(p).first.lot }, { {}, 2 })
	end)
	scene("he comes back and there is less to do: one thing, or nothing", function()
		local p = new("Ann", three(1)); begins(p); t.equal({ box[p].lot.of, box[p].lot.id }, { 1, "rubaduck" }); play(p, learned(p)); t.equal({ things(p), box[p].open }, { {}, { gift = GIFT, party = true } })
		p = come("Bob", three(2)); t.equal(hello(p).tut, nil, "no card for a moment"); step()
		t.equal({ Profiles.get(p).tut, box[p].tut, box[p].open, Stock.coins(p), #Shops.wents }, { LEARNED, false, { gift = GIFT, party = true }, COINS + GIFT, 1 })
		p = come("Cat", three(2, function(data) data.first.gift = true end)); hello(p); step(); t.equal({ box[p].open, Stock.coins(p) }, { { party = true }, COINS }, "the gift comes once")
		p = come("Old", function(data) data.tut = 4 end); t.equal(hello(p).tut.step, "auction", "he has stopped in the middle of the old lesson")
	end)
	scene("a full shelf: what he has won stays in the back room", function()
		local comes = Shoppers.step; Shoppers.step = nil
		local p = new("Ann", three(0, full))
		play(p, learned(p)); t.ok(table.find(things(p), "bleepo back")); t.equal(#things(p), Config.SHOP[1].slots + 1)
		Shoppers.step = comes
	end)

	---------------------------------------------------------------- 1  the end of the lesson
	scene("SKIP: he knows it already. The gift, but no party", function()
		for n, name in { "robot", "buy", "auction" } do
			local p = new("Cat", function(data) data.tut = n - 1 end); step(); if n < 3 then talk(p) end
			t.equal({ tut(p, "skip") }, { true })
			t.equal({ Desk.deal(p), box[p].tut, box[p].open, Profiles.get(p).tut, p:GetAttribute("Learning"), Stock.coins(p) }, { nil, false, { gift = GIFT, party = false }, LEARNED, nil, COINS + GIFT })
			t.equal(others[p.UserId], { "Skip " .. name }); t.equal({ tut(p, "skip") }, { false, "unknown" }, "twice"); t.equal(Stock.coins(p), COINS + GIFT)
		end
	end)
	scene("the window at the end: it comes again until he has closed it", function()
		local p = new("Ann"); t.equal({ tut(p, "open") }, { false, "unknown" }, "he still learns"); tut(p, "skip")
		p = back(p); t.equal(box[p].open, {}, "without a gift: he has it"); t.equal(Stock.coins(p), COINS + GIFT)
		t.equal({ tut(p, "open") }, { true }); t.equal({ heard, box[p].me.first.open }, { { "open" }, true }); t.equal({ tut(p, "open") }, { true }); t.equal(heard, { "open" }, "only once")
		t.equal(hello(p).open, nil); p = back(p); t.equal(box[p].open, false)
	end)
	scene("words that make no sense", function()
		local p = new("Ann"); step()
		for _, word in { "nonsense", "next", "robot", "" } do t.no(tut(p, word), word) end
		for _, bad in { {}, { act = 5 }, { act = {} } } do t.equal({ Net.call("tut", p, bad) }, { false, "bad data" }) end
		local nobody = Fake.player("Nobody"); for _, word in { "skip", "next", "open" } do t.equal({ tut(nobody, word) }, { false, "loading" }) end
		t.equal({ wish(nobody, "hint", { id = "bell" }) }, { false, "loading" })
		local old = new("Old", Profiles.learned); for _, word in { "skip", "next" } do t.equal({ tut(old, word) }, { false, "unknown" }) end
		t.equal({ old:GetAttribute("Learning"), box[old].tut, box[old].open, Stock.coins(old) }, { nil, false, false, COINS }, "who knows it already is left alone")
	end)
	scene("hints: he does not need this one any more. Without an id he wants to see all of them again", function()
		local p = new("Ann")
		t.equal(box[p].me.hints, {}); t.equal({ wish(p, "hint", { id = "bell" }) }, { true }); t.equal({ wish(p, "hint", { id = "tool" }) }, { true }); t.equal({ wish(p, "hint", { id = "bell" }) }, { true })
		t.equal({ box[p].me.hints, others[p.UserId] }, { { bell = true, tool = true }, { "Hint bell", "Hint tool" } })
		t.equal({ wish(p, "hint", { id = "fly" }) }, { false, "unknown" }); t.equal(Net.call("hint", p, { id = 7 }), false)
		p = back(p); t.equal(box[p].me.hints, { bell = true, tool = true }); t.equal({ wish(p, "hint") }, { true }); t.equal({ box[p].me.hints, Profiles.get(p).hints }, { {}, {} })
	end)

	---------------------------------------------------------------- 1  the two guests
	local function pupil(more) return function(data) Profiles.learned(data); data.first.guests, data.first.believed = 0, false; if more then more(data) end end end -- he has just learned everything
	scene("a shoe with scratches, then a clear fake. They wait as long as he wants, a wrong tap costs nothing, and nobody else comes", function()
		local p = new("Ann", pupil())
		local v = talk(p)
		t.equal({ v.id, v.ask, v.hide, v.tip, v.only, v.ends, v.say }, { "skyhoopster1", 80, { "offer", "tools", "fake", "hearts" }, "worn", nil, nil, Lines.short.hello })
		for _, what in { "count", "color", "label", "seams" } do t.ok((deal(p, "wrong", { what = what }))) end
		v = box[p].deal; t.equal({ v.ask, v.hearts, v.say }, { 80, Config.HAGGLE.hearts, Lines.short.fine })
		go(200); t.ok((deal(p, "wrong", { what = "worn" }))); t.equal(box[p].deal.ask, 65); t.ok((deal(p, "buy")))
		t.equal({ heard, box[p].me.first.guests, Profiles.get(p).first.guests }, { { "guest 1" }, 1, 1 })
		t.equal(select(2, next(Stock.items(p))).state, "real", "the help has said so. In the window of the shoe it must not say that nobody knows yet")
		v = talk(p)
		t.equal({ v.ask, v.hide, v.tip, v.ends }, { 80, { "offer", "tools", "hearts", "buy", "no", "send" }, "fake" })
		t.ok((deal(p, "wrong", { what = flaw(Desk.deal(p).item) }))); t.ok((deal(p, "stamp"))); t.ok((deal(p, "cheap")))
		t.equal({ heard, box[p].me.first.guests, #things(p) }, { { "guest 1", "guest 2" }, 2, 2 })
		t.equal({ wish(p, "serve") }, { false, "nobody" }); go(8); t.ok(talk(p), "now everybody may come"); t.equal({ box[p].deal.tip, box[p].deal.hide }, {})
	end)
	scene("what the second one brings: one mistake that everybody can see, and every time somebody else", function()
		local seen = {}
		for seed = 1, 40 do
			fresh(seed)
			local p = new("Ann", pupil(function(data) data.first.guests = 1 end)); talk(p)
			local item, n = Desk.deal(p).item, 0
			for _, what in Config.SEEN do n += item.fake[what] and 1 or 0 end
			t.equal({ n, item.fake.tier, item.wear }, { 1, "Good" })
			local what = item.id .. " " .. flaw(item)
			seen[what] = (seen[what] or 0) + 1
		end
		for _, what in { "captainduckworth count", "captainduckworth color", "bleepo count", "winklo count", "tamagotcha count", "skyhoopster1 color", "winklo color", "bleepo color" } do
			t.ok(math.abs((seen[what] or 0) - 5) <= 1, what .. " came " .. tostring(seen[what]) .. " times. All of them have to come equally often"); seen[what] = nil
		end
		t.equal(seen, {}, "nothing else")
	end)
	scene("Roblox does not let him trade: he sends the fake away, he could not do anything with it", function()
		local p = new("Jon", pupil(function(data) data.first.guests = 1 end)); talk(p)
		t.equal(box[p].deal.hide, { "offer", "tools", "hearts", "buy", "no", "cheap" })
		play(p, function() return Profiles.get(p).first.guests == 2 end); t.equal({ books[p.UserId], things(p) }, { { bounty = { Stock.coins(p) - COINS } }, {} })
	end)
	scene("however a talk with them ends, it counts. Who leaves in the middle sees the same one again", function()
		local p = new("Ann", pupil()); talk(p); t.ok((deal(p, "refuse"))); t.equal(Profiles.get(p).first.guests, 1)
		talk(p); p = back(p); t.equal(Profiles.get(p).first.guests, 1); t.equal(talk(p).tip, "fake")
		t.ok((deal(p, "aside"))); go(1); t.ok((wish(p, "serve"))); t.equal(box[p].deal.tip, "fake", "put aside: he waits")
		t.ok((deal(p, "buy"))); t.equal({ Profiles.get(p).first.guests, heard }, { 2, { "guest 1", "guest 2" } }, "he may buy it, only the button is hidden")
		p = back(p); go(4); t.ok(talk(p)); t.equal(box[p].deal.tip, nil, "they do not come again")
	end)
	scene("somebody else says that he knows everything (Door): his guest goes, and the others come", function()
		local p = new("Ann"); tut(p, "skip"); go(4); t.ok(talk(p)); t.equal(box[p].deal.tip, "worn")
		Profiles.learned(Profiles.get(p)); step()
		t.equal({ Desk.deal(p), box[p].deal }, { nil, false }); go(4); t.ok(talk(p)); t.equal({ box[p].deal.tip, heard }, { nil, {} })
	end)

	---------------------------------------------------------------- 2  whole first visits
	local function entries(p, why, sign) local n = 0; for _, by in books[p.UserId] and books[p.UserId][why] or {} do n += by * sign > 0 and 1 or 0 end return n end
	local function audit(p, all) -- all = he has done everything. Otherwise he has skipped something, then it can only be less
		local data, sum = Profiles.get(p), COINS
		for _, list in books[p.UserId] or {} do for _, by in list do sum += by end end
		t.equal(data.coins, sum, "coins from nowhere"); t.equal(Stock.coins(p), sum, "something is still held")
		local got = { robot = entries(p, "bounty", 1), gift = entries(p, "start", 1), row = entries(p, "row", 1), duck = entries(p, "auction", 1), bleepo = entries(p, "auction", -1), bought = entries(p, "customer", -1) }
		local want = { robot = 1, gift = 1, row = 2, duck = 1, bleepo = 1, bought = 3 } -- bought: the card, the shoe, the fake
		if all then t.equal(got, want, "what he got and paid") else for k, n in got do t.ok(n <= want[k], k .. " " .. n .. " times") end; t.equal(got.gift, 1) end
		t.equal(#things(p) + entries(p, "shopper", 1), got.bought + got.bleepo, "things: what he has and what he has sold")
		for _, item in Stock.items(p) do t.ok(item.id ~= "rubaduck", "the duck is still here"); t.ok(item.at ~= "auction") end
		t.equal({ data.tut, data.first }, { LEARNED, { lot = 2, gift = true, open = true, guests = 2, believed = false } })
		t.equal({ box[p].lot, box[p].lotMe, box[p].tut, p:GetAttribute("Learning"), next(Models.given), heard }, { false, false, false, nil, nil, { "open", "guest 1", "guest 2" } })
	end
	local function visit(seed, cut, how) -- how(p) -> he, or how he comes back. It happens at moment number cut -> p, so many moments the visit had
		fresh(seed)
		local p, n, dice = new("Kid"), 0, Random.new(seed)
		while true do
			local first = Profiles.get(p).first
			if first.guests == 2 and first.open and not Desk.deal(p) then return p, n end
			n += 1
			if n % 2 == 0 then act(p) else step(dice:NextNumber() < 0.02 and 20 or 0.2 + 0.6 * dice:NextNumber()) end -- one moment after a step, one after his finger. Sometimes the server sleeps
			if n == cut then p = how(p) or p end
			if n > 3000 then error("he is stuck, tut " .. Profiles.get(p).tut, 0) end
		end
	end
	local LINE = { "ready", "serve", "pointed", "robot", "shelf", "buy", "lot", "auction", "open", "guest1", "guest2" }
	scene("a whole first visit, without a break", function()
		local seconds = 0
		for seed = 1, 20 do
			local from = now
			local p = visit(seed)
			seconds += now - from
			audit(p, true); t.equal(funnel[p.UserId], LINE, "what the creator page hears, each once and in this order")
		end
		t.log(string.format("somebody who presses at once needs %.0f seconds for lesson and guests", seconds / 20))
	end)
	local function every(name, all, how) -- the same story again and again, and every time it happens one moment later
		scene(name, function()
			local seed, cut = #name, 0
			local n = select(2, visit(seed))
			while cut < n do
				cut += 1
				local ok, why = pcall(function()
					local p = visit(seed, cut, how)
					audit(p, all)
					t.equal({ leaks, Bus.errors }, { {}, 0 })
				end)
				if not ok then error("moment " .. cut .. " of " .. n .. ": " .. tostring(why), 0) end
				t.breathe()
			end
			t.log(name .. ": " .. n .. " moments")
		end)
	end
	every("at every moment he leaves and comes back", true, back)
	every("at every moment he leaves, his game does not even load to the end, and then he comes back", true, function(p) leave(p); p = come(p.Name, nil, p.UserId); step(); return back(p) end)
	every("at every moment he presses SKIP twice, and NEXT and THANKS", false, function(p)
		local coins, was = Stock.all(p), Profiles.get(p).tut
		local ok = tut(p, "skip")
		t.equal(ok, was < LEARNED); t.no(tut(p, "skip")); t.no(tut(p, "next")); t.equal({ tut(p, "open") }, { true })
		t.ok(Profiles.get(p).coins >= coins + (ok and GIFT or 0) - 1e-6 or not ok, "skipping costs nothing")
		if box[p] then box[p].open = false end
	end)
	every("at every moment he skips and leaves at once", false, function(p) tut(p, "skip"); return back(p) end)

	scene("two of them at the same time, one faster than the other", function()
		local a, b, n = new("Ann"), new("Ben"), 0
		local function done(p) local first = Profiles.get(p).first; return first.guests == 2 and first.open and not Desk.deal(p) end
		while not (done(a) and done(b)) do
			n += 1
			if not done(a) then act(a) end
			if n % 7 == 0 and not done(b) then act(b) end
			step(); t.ok(n < 4000, "stuck")
		end
		table.clear(heard); for _, x in { "open", "guest 1", "guest 2" } do table.insert(heard, x) end
		audit(a, true); audit(b, true)
	end)
	scene("the big auction runs while he learns: he hears nothing of it, and afterwards he sees it", function()
		local old, p = new("Old", Profiles.learned), new("Ann")
		till("the bell", function() return Clock.phase == "Bell" end, 200); t.ok((wish(old, "stand"))); till("the show", function() return box[old].lot and box[old].lotMe end, 30)
		local seen = false
		play(p, function() local lot = box[p].lot; seen = seen or lot and lot.run ~= "practice"; return Profiles.get(p).tut == LEARNED end)
		t.no(seen, "the stage"); step(); t.equal({ box[p].lot and box[p].lot.run, box[p].lotMe }, { "big", false })
	end)

	---------------------------------------------------------------- 2  Door: the first visit begins anew
	scene("again: from every step, whatever he is doing right now", function()
		local MOMENTS = {
			["in the middle of the lesson"] = function() local p = new("Ann"); step(); talk(p) return p end,
			["in the small auction"] = function() local p = new("Ann", three()); stage(p, "bid", 1); act(p); t.ok(Stock.held(p, "auction")) return p end,
			["his duck lies on the table"] = function() local p = new("Ann", three()); stage(p, "bid", 2) return p end,
			["with a guest"] = function() local p = new("Ann", pupil()); talk(p) return p end,
			["one guest goes and the other one comes"] = function() local p = new("Ann", pupil()); talk(p); deal(p, "refuse"); box[p].deal = nil return p end, -- the goodbye goes away by itself
			["after everything"] = function() local p = new("Ann", Profiles.learned); go(5) return p end,
			["at the big auction"] = function() local p = new("Ann", Profiles.learned); till("the bell", function() return Clock.phase == "Bell" end, 200); wish(p, "stand"); till("the show", function() return box[p].lotMe end, 30) return p end,
		}
		for name, moment in MOMENTS do
			for n = 1, 3 do
				fresh(n)
				local p = moment()
				local coins, count = Stock.all(p), #things(p)
				table.clear(heard)
				Tutorial.again(p, n)
				t.equal({ Stock.coins(p), #things(p), Desk.deal(p), box[p].deal or false }, { coins, count, nil, false }, name .. ": nothing is held, lost or left over")
				t.equal({ Profiles.get(p).tut, box[p].me.first, p:GetAttribute("Learning") }, { n - 1, Profiles.new().first, true }, name)
				step(); t.equal({ box[p].tut, box[p].lotMe }, { { step = ({ "robot", "buy", "auction" })[n], n = n, of = 3 }, false }, name)
				play(p, function() return Profiles.get(p).first.guests == 2 end); t.equal(Stock.coins(p), Stock.all(p))
				t.equal({ Profiles.get(p).tut, heard }, { LEARNED, { "open", "guest 1", "guest 2" } }, name .. ": all of it, in the right order")
			end
		end
		Tutorial.again(Fake.player("Nobody"), 1)
		-- a card from his collection is not the card of the lesson when it is a fake
		local p = new("Ann", function(data) Profiles.learned(data); add(data, "back", "winklo"); local _, item = next(data.items); item.fake, item.state = { tier = "Good", count = true }, "fake" end)
		Tutorial.again(p, 2); t.equal(talk(p).id, "winklo")
	end)

	---------------------------------------------------------------- 3  the shop time
	local function left() return Clock.ends - now end
	local function stands(seconds) local before = left(); go(seconds or 20); t.near(left(), before, 1.1, "the time runs") end
	local function runs(seconds) local before = left(); go(seconds or 5); t.near(left(), before - (seconds or 5), 1.1, "the time stands still") end
	local soons, soon = 0, Clock.soon
	Clock.soon = function(...) soons += 1; soon(...) end
	scene("alone: the time stands still until he is done with both guests, then the first auction is near", function()
		soons = 0
		local p = new("Ann"); step(); stands(); t.near(left(), DAY.SHOP, 2)
		play(p, learned(p)); stands(5); t.equal(soons, 0)
		play(p, function() return Profiles.get(p).first.guests == 2 end); step()
		t.near(left(), DAY.SOON, 0.3); t.equal(soons, 1); runs(10); t.equal({ soons, workspace:GetAttribute("NextAuction") }, { 1, Clock.ends + DAY.BELL })
	end)
	scene("an older player joins: the time goes on, and he does not lose anything of it", function()
		soons = 0
		local p = new("Ann"); go(5); local old = new("Old", Profiles.learned); runs(20); t.ok(left() > DAY.SOON + 40)
		leave(old); stands(); new("Old2", Profiles.learned); play(p, function() return Profiles.get(p).first.guests == 2 end); runs(); t.equal(soons, 0)
	end)
	scene("two learners: when one is done the time goes on, and nothing is cut", function()
		soons = 0
		local a, b = new("Ann"), new("Ben"); go(5); stands()
		play(a, learned(a)); stands(3); play(a, function() return Profiles.get(a).first.guests == 2 end); step(); runs()
		play(b, function() return Profiles.get(b).first.guests == 2 end); runs(); t.equal(soons, 0)
	end)
	scene("he does not serve his guests: after a while the time goes on without him", function()
		soons = 0
		local p = new("Ann", three(2)); step(); stands(DAY.GUESTS - 10); go(12)
		t.equal(soons, 1); t.ok(left() < DAY.SOON); t.ok(talk(p)); t.equal(box[p].deal.tip, "worn", "they still wait for him")
		runs(); play(p, function() return Profiles.get(p).first.guests == 2 end); t.equal(soons, 1)
		-- the time belongs to both of them together
		fresh(); soons = 0
		p = new("Ben", pupil()); go(DAY.GUESTS - 10); talk(p); t.ok((deal(p, "refuse"))); go(5); t.equal(soons, 0); go(7); t.equal(soons, 1); t.ok(talk(p))
	end)
	scene("everybody leaves: the time goes on, nothing is cut. The next beginner stops it again", function()
		soons = 0
		local p = new("Ann"); go(5); leave(p); runs(20); t.equal(soons, 0)
		p = new("Ben"); step(); stands()
	end)
	scene("he becomes the last one because the others leave", function()
		soons = 0
		local a, b = new("Ann"), new("Ben", Profiles.learned); go(10); play(a, function() return Profiles.get(a).first.guests == 2 end); go(2); t.equal(soons, 0); leave(b); go(2); t.equal(soons, 0, "the time was running anyway")
	end)
end
