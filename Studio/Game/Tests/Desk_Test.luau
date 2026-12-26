-- one talk per player: a "no" costs nothing, a trade is always whole
-- Stand-ins: Models,Shops
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Rules, Net, Fake = require(Game.Config), require(Game.Rules), require(Game.Net), require(script.Parent.Fake)
	local Bus, Store, Forge, Deal, Profiles, Stock, Models, Shops = require(Server.Bus), require(Server.Store), require(Server.Forge), require(Server.Deal), require(Server.Profiles), require(Server.Stock), require(Server.Models), require(Server.Shops)
	Store.memory()
	Models.off = true
	local out, n = {}, 0 -- models that are out right now
	Models.give = function(player, item) n += 1; out["k" .. n] = { player, item } return "k" .. n end
	Models.drop = function(_, key) assert(out[key], "dropped twice: " .. tostring(key)); out[key] = nil end
	local Desk = require(Server.Desk)
	local rng = Random.new(9)
	local events = {}
	for _, name in { "bought", "caught", "over" } do Bus.on(name, function(player, x) table.insert(events, name); assert(x) end) end
	Stock.start(); Shops.start(); Desk.start(); Profiles.start()
	local now = 1000
	local function run(seconds) for _ = 1, math.floor(seconds * 5 + 0.5) do now += 0.2; Desk.step(now) end end
	run(0.2)
	local function new(name, coins)
		local p = Fake.player(name); Profiles.enter(p); Profiles.get(p).coins = coins or 300
		return p
	end
	local function thing(want) want.wear = want.wear or false return Forge.make(rng, want) end
	local function talk(player, item, o, desk)
		local deal = Deal.new({ kind = o and o.kind or "counter", item = item, tools = Profiles.get(player).tools, now = now, rng = rng, ask = 80, low = 60, hearts = o and o.hearts, only = o and o.only })
		return deal, Desk.open(player, deal, desk)
	end
	local function wish(player, act, more) local q = more or {}; q.act = act; return Net.call("deal", player, q) end
	local function views(player) return Fake.sent(Net, player, "deal") end
	local function last(player) local v = views(player) return v[#v] end
	local function count() local k = 0; for _ in out do k += 1 end return k end
	local REAL, FAKE = { id = "boltbot", fake = false }, { id = "boltbot", fake = true, tier = "Decent", seen = { "count", "label" } }

	t.test("opening", function()
		t.equal({ Desk.open(Fake.player("Nobody"), {}) }, { false, "loading" })
		local ann = new("Ann")
		t.equal({ wish(ann, "buy") }, { false, "late" }, "no talk")
		local deal, ok = talk(ann, thing(REAL))
		t.ok(ok); t.equal(Desk.deal(ann), deal)
		t.equal({ last(ann).key, last(ann).ask, last(ann).id, last(ann).over }, { "k1", 80, "boltbot", nil })
		t.equal(out.k1, { ann, deal.item })
		t.equal({ Desk.open(ann, deal) }, { false, "busy" })
		t.equal(Bus.helloFor(ann).deal, deal:view())
		Profiles.leave(ann)
		t.equal(Desk.deal(ann), nil); t.equal(count(), 0, "his model is gone too")
	end)
	t.test("buying", function()
		local ann = new("Ann2", 81); local done
		local deal = talk(ann, thing(REAL), nil, { over = function(p, d) done = { p, d, Stock.get(ann, d.item.uid) } end })
		table.clear(events); local bought = 0
		local stop = Bus.on("bought", function(_, _, price, from) bought = { price, from } end)
		t.ok((wish(ann, "buy"))); stop()
		t.equal(Stock.coins(ann), 1); t.equal(bought, { 80, "customer" })
		local item = deal.item
		t.equal({ item.at, item.paid, item.from, item.state }, { "back", 80, "customer", nil })
		t.equal(done, { ann, deal, item }, "the thing is his before over is called"); t.equal(events, { "bought", "over" })
		local v = last(ann)
		t.equal({ v.over.how, v.over.uid, v.over.slot, v.over.price, v.over.truth, v.key }, { "bought", item.uid, 1, 80, nil, "k2" }, "same key, or the screen would start again")
		t.equal(count(), 0)
		t.equal({ wish(ann, "buy") }, { false, "late" }, "twice"); t.equal(Stock.coins(ann), 1)
	end)
	t.test("every no comes before the step", function()
		local bob = new("Bob", 79)
		local deal = talk(bob, thing(FAKE))
		local before, sent = deal:view(), #views(bob)
		t.equal({ wish(bob, "buy") }, { false, "Not enough coins!" })
		for _, price in { 60, 70, 79 } do t.ok(deal:cost("offer", price) > 0) end
		Stock.hold(bob, "auction", 30)
		t.equal({ wish(bob, "offer", { price = 60 }) }, { false, "Some of your coins are busy. Try again in a moment!" }) -- 49 are free
		t.equal({ wish(bob, "offer", { price = 50 }) }, { false, "Some of your coins are busy. Try again in a moment!" }, "he would have refused 50, but nobody may hear that for free")
		Stock.hold(bob, "auction", nil)
		for i = 1, Config.SHOP[1].back do Stock.add(bob, thing(REAL)) end
		t.equal(last(bob).full, true, "the back room became full while he talks")
		for _, price in { 10, 40, 59, 60, 79 } do t.equal({ wish(bob, "offer", { price = price }) }, { false, "Your back room is full!" }) end
		Stock.earn(bob, 100, "gift")
		t.equal({ wish(bob, "buy") }, { false, "Your back room is full!" })
		Stock.remove(bob, (next(Stock.items(bob))))
		t.equal(last(bob).full, nil)
		local after = deal:view()
		t.equal({ after.hearts, after.ask, after.over, after.tried }, { before.hearts, before.ask, nil, {} })
		t.equal(#views(bob), sent + 2, "only the two news about the back room")
		t.equal({ wish(bob, "send") }, { false, "proof" }); t.equal({ wish(bob, "fly") }, { false, "unknown" }); t.equal({ wish(bob, "offer") }, { false, "unknown" })
		t.equal({ wish(bob, "wrong", { what = "tier" }) }, { false, "unknown" })
		t.no((Net.call("deal", bob, { act = 5 }))); t.no((Net.call("deal", bob, { act = "offer", price = 1.5 }))); t.no((Net.call("deal", bob, { act = "offer", price = -5 })))
	end)
	t.test("may", function()
		local cat = new("Cat"); local sold = false
		local deal = talk(cat, thing(REAL), { kind = "stall" }, { may = function(p, d) assert(p == cat and d); if sold then return false, "Sold!" end return true end })
		sold = true
		t.equal({ wish(cat, "buy") }, { false, "Sold!" }); t.equal(Stock.coins(cat), 300); t.equal(deal.over, nil)
		sold = false
		t.ok((wish(cat, "buy"))); t.equal(Stock.coins(cat), 300 - deal.ask); t.equal(deal.item.from, "stall")
	end)
	t.test("a fake is caught", function()
		local dan = new("Dan"); table.clear(events)
		local deal = talk(dan, thing(FAKE))
		t.equal({ wish(dan, "stamp") }, { false, "proof" })
		t.ok((wish(dan, "wrong", { what = "count" }))); t.ok((wish(dan, "stamp")))
		t.equal(events, {}); t.equal(last(dan).stamped, true); t.equal(last(dan).over, nil)
		t.ok((wish(dan, "send")))
		t.equal(Stock.coins(dan), 300 + math.max(Rules.round(10), Config.HAGGLE.bountyLeast)); t.equal(events, { "caught", "over" }); t.equal(Stock.items(dan), {})
		t.equal({ last(dan).over.how, last(dan).over.truth, last(dan).over.uid }, { "sent", "fake", nil })
		table.clear(events)
		local second = talk(dan, thing(FAKE)); local coins = Stock.coins(dan)
		wish(dan, "wrong", { what = "label" }); wish(dan, "stamp")
		t.ok((wish(dan, "cheap")))
		t.equal(Stock.coins(dan), coins - 5); t.equal(events, { "bought", "caught", "over" }); t.equal(second.item.state, "fake"); t.equal(second.item.at, "back"); t.equal(second.item.paid, 5)
	end)
	t.test("cheap with no coins", function()
		local eva = new("Eva", 4)
		talk(eva, thing(FAKE)); wish(eva, "wrong", { what = "label" }); wish(eva, "stamp")
		t.equal({ wish(eva, "cheap") }, { false, "Not enough coins!" }); t.ok((wish(eva, "send"))); t.equal(Stock.coins(eva), 14)
	end)
	t.test("no hearts, no time, no thanks", function()
		local fox = new("Fox")
		talk(fox, thing(REAL))
		for _, what in { "count", "color", "label" } do t.ok((wish(fox, "wrong", { what = what }))) end
		t.equal({ last(fox).over.how, last(fox).over.truth }, { "left", "real" }); t.equal(Desk.deal(fox), nil)
		talk(fox, thing(REAL)); t.ok((wish(fox, "refuse"))); t.equal(last(fox).over.how, "refused")
		talk(fox, thing(REAL)); run(Config.CUSTOMERS.talk - 0.5); t.no(last(fox).over); run(1)
		t.equal(last(fox).over.how, "time"); t.equal(Desk.deal(fox), nil); t.equal(count(), 0); t.equal(Stock.coins(fox), 300)
	end)
	t.test("put aside and go on", function()
		local gus = new("Gus")
		local deal = talk(gus, thing(FAKE)); run(30)
		wish(gus, "wrong", { what = "color" }) -- one heart less
		local key = deal.key
		Desk.close(gus)
		t.equal(last(gus), false); t.equal(count(), 0); t.equal(Desk.deal(gus), nil); t.equal({ wish(gus, "buy") }, { false, "late" })
		run(500)
		Desk.close(gus) -- twice does nothing
		t.ok((Desk.open(gus, deal)))
		t.equal(last(gus).hearts, 2); t.near(last(gus).ends - now, 60, 0.5); t.ok(last(gus).key ~= key); t.equal(last(gus).tried, { color = true })
		run(61); t.equal(last(gus).over.how, "time")
	end)
	t.test("pointed: whoever finds a mistake or a scratch, at the counter or at a stall. Once for each", function()
		local lea, heard = new("Lea"), {}
		local stop = Bus.on("pointed", function(player, what) table.insert(heard, { player, what, Desk.deal(player).found[what] ~= nil }) end)
		local shoe = Forge.make(rng, { id = "skyhoopster1", fake = true, tier = "Good", seen = { "count" }, wear = "scratched" })
		talk(lea, shoe)
		wish(lea, "wrong", { what = "color" }); t.equal(heard, {}, "nothing is wrong there")
		wish(lea, "wrong", { what = "weight" }); wish(lea, "wrong", { what = "nonsense" }); wish(lea, "wrong"); wish(lea, "test", { what = "count" }); t.equal(heard, {}, "no real tap")
		wish(lea, "wrong", { what = "worn" }); wish(lea, "wrong", { what = "worn" }); wish(lea, "offer", { what = "worn", price = 1 }); t.equal(heard, { { lea, "worn", true } })
		wish(lea, "wrong", { what = "count" }); wish(lea, "wrong", { what = "count" }); t.equal(#heard, 2); t.equal(heard[2], { lea, "count", true })
		wish(lea, "refuse"); t.equal(#heard, 2)
		talk(lea, thing(FAKE), { kind = "stall" }); wish(lea, "wrong", { what = "count" }); t.equal(#heard, 3)
		wish(lea, "refuse"); talk(lea, thing(REAL)); t.ok((wish(lea, "buy"))); t.equal(#heard, 3)
		stop(); Profiles.leave(lea)
	end)
	t.test("the cross in the window: put aside by himself, but not in the lesson", function()
		local kim = new("Kim")
		local deal = talk(kim, thing(FAKE)); wish(kim, "wrong", { what = "color" }); run(10)
		t.ok((wish(kim, "aside"))); t.equal(last(kim), false); t.equal(Desk.deal(kim), nil); t.equal(deal.over, nil); t.equal(count(), 0)
		t.equal({ wish(kim, "aside") }, { false, "late" })
		run(300); t.ok((Desk.open(kim, deal))); t.equal(last(kim).hearts, 2); t.near(last(kim).ends - now, Config.CUSTOMERS.talk - 10, 0.5)
		t.ok((wish(kim, "refuse"))); t.equal(last(kim).over.how, "refused") -- it goes on as if nothing had happened
		talk(kim, thing(REAL), { only = { "buy" } }); t.equal({ wish(kim, "aside") }, { false, "only" }); t.ok(Desk.deal(kim)); Desk.close(kim)
	end)
	t.test("who leaves his shop puts the talk aside, at a stall he does not", function()
		local hal = new("Hal")
		local deal = talk(hal, thing(REAL))
		Shops.nearInTests = false; run(0.2)
		t.equal(Desk.deal(hal), nil); t.equal(deal.over, nil); t.equal(last(hal), false)
		talk(hal, thing(REAL), { kind = "stall" }); run(5); t.ok(Desk.deal(hal))
		Shops.nearInTests = true; Desk.close(hal)
	end)
	t.test("a broken listener does not stop a trade", function()
		local ian = new("Ian")
		local stop = Bus.on("bought", function() error("oops, wanted by the test") end)
		local errors = Bus.errors
		talk(ian, thing(REAL)); t.ok((wish(ian, "buy"))); stop()
		t.equal(Bus.errors, errors + 1); t.equal(last(ian).over.how, "bought"); t.equal(Stock.coins(ian), 220); Bus.errors = errors
	end)
	t.test("nothing secret, and nothing left behind", function()
		for _, q in Net.log do local s = Fake.secret(q[3]); if s then t.ok(false, q[2] .. s) end end
		t.equal(count(), 0); t.equal(Bus.errors, 0)
	end)
end
