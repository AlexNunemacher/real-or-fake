-- the first five minutes: every step begins, ends and is saved, and nobody can get stuck in them
-- Stand-ins: Profiles,Counter,Desk,Clock,Shoppers,Stalls,Auction,Models,Shops,Extras
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Net, Fake = require(Game.Config), require(Game.Net), require(script.Parent.Fake)
	local Bus, Live, Profiles, Stock, Desk, Deal = require(Server.Bus), require(Server.Live), require(Server.Profiles), require(Server.Stock), require(Server.Desk), require(Server.Deal)
	local Counter, Shoppers, Auction, Clock, Shops, Progress, Models = require(Server.Counter), require(Server.Shoppers), require(Server.Auction), require(Server.Clock), require(Server.Shops), require(Server.Progress), require(Server.Models)
	local Tutorial = require(Server.Tutorial)
	Models.off = true
	Tutorial.rng = Random.new(7)
	Live.start()
	for _, x in { Stock, Progress, Shops, Desk, Counter, Shoppers, Auction, Tutorial, Clock, Profiles } do x.start(1000) end
	local clock = Fake.clock(1000)
	local function go(seconds) clock:run(seconds or 1, function(now) Desk.step(now); Tutorial.step(now) end) end
	local function comes(name, data) local p = Fake.player(name); Profiles.enter(p, data); Bus.helloFor(p); return p end
	local function last() return Counter.brought[#Counter.brought] end
	local function tut(p) local list = Fake.sent(Net, p, "tut"); return list[#list] end
	local function serve(p) -- what Counter does with a customer
		local q = last()
		local deal = Deal.new({ kind = "counter", item = q.item, tools = {}, now = clock.now, rng = Random.new(1), ask = q.o.ask, low = q.o.low, book = q.o.book, only = q.o.only, patient = q.o.patient })
		assert(Desk.open(p, deal))
		return deal
	end
	local function act(p, what, more) local data = more or {}; data.act = what; local ok, why = Net.call("deal", p, data); assert(ok, tostring(why)) end
	local function robot(p) serve(p); act(p, "wrong", { what = "count" }); act(p, "stamp"); act(p, "send"); go() end
	local function card(p) serve(p); act(p, "buy"); return last().item.uid end

	t.test("nothing happens before the device is ready, but at last it begins anyway", function()
		local p = Fake.player("Slow")
		Profiles.enter(p)
		t.equal(p:GetAttribute("Learning"), true); t.equal(Counter.paused[p], true)
		go(20); t.equal(#Counter.brought, 0)
		go(30); t.equal(#Counter.brought, 1); t.equal(last().player, p)
		Profiles.leave(p)
	end)
	local ann
	t.test("robot", function()
		ann = comes("Ann")
		go()
		local q = last()
		t.equal(q.player, ann); t.equal(q.item.id, "boltbot"); t.ok(q.item.fake.eyes); t.ok(q.o.patient); t.ok(Clock.still())
		t.equal(tut(ann), { step = "robot", n = 1, of = 5 }); t.equal(Bus.helloFor(ann).tut, { step = "robot", n = 1, of = 5 })
		local deal = serve(ann)
		t.no(Net.call("deal", ann, { act = "buy" })); t.no(Net.call("deal", ann, { act = "refuse" })); t.no(Net.call("deal", ann, { act = "wrong", what = "color" })); t.equal(deal.hearts, 3)
		act(ann, "wrong", { what = "count" })
		t.log("what is wrong with it", deal:view().found)
		act(ann, "stamp"); act(ann, "send")
		t.equal(#Counter.brought, 2) -- the next one comes with the next step, not in the middle of this
		go()
		t.equal(#Counter.brought, 3); t.equal(Profiles.get(ann).tut, 1); t.equal(tut(ann).step, "buy")
	end)
	t.test("buy: shelf, somebody comes, sold", function()
		local item = last().item
		t.equal(item.id, "winklo"); t.no(item.fake); t.no(item.wear); t.no(item.odd)
		local uid = card(ann)
		t.equal(#Shoppers.came, 0); go(5); t.equal(Profiles.get(ann).tut, 1)
		t.ok(Stock.move(ann, uid, 1, 100)); t.equal(Shoppers.came[1], { player = ann, uid = uid })
		Bus.fire("sold", ann, Stock.remove(ann, uid), 100, "shopper")
		go()
		t.equal(Profiles.get(ann).tut, 2); t.equal(tut(ann).step, "worn")
	end)
	t.test("worn", function()
		local q = last()
		t.equal(q.item.id, "skyhoopster1"); t.equal(q.item.wear.kind, "scratched"); t.no(q.item.fake)
		local deal = serve(ann)
		local before = deal.ask
		act(ann, "wrong", { what = "worn" }); t.ok(deal.ask < before); act(ann, "buy"); go()
		t.equal(Profiles.get(ann).tut, 3); t.equal(tut(ann).step, "stall")
	end)
	t.test("stall: only looking does not count", function()
		local n = #Counter.brought
		local function look(how, more)
			local deal = Deal.new({ kind = "stall", item = require(Server.Forge).make(Random.new(3), { id = "snappo", fake = true, tier = "Lazy", seen = { "count", "color", "label" }, wear = false }), tools = {}, now = clock.now, rng = Random.new(1), ask = 60, who = "Hopper" })
			assert(Desk.open(ann, deal))
			if more then act(ann, "wrong", { what = "count" }) end
			act(ann, how); go()
		end
		look("refuse"); t.equal(Profiles.get(ann).tut, 3)
		look("stamp", true); t.equal(Profiles.get(ann).tut, 4); t.equal(tut(ann).step, "auction"); t.equal(#Counter.brought, n)
	end)
	t.test("the small auction waits for the player", function()
		go(100); t.equal(#Auction.practices, 0)
		t.ok(Net.call("tut", ann, { act = "next" })); t.no(Net.call("tut", ann, { act = "next" })); go(3)
		t.equal(#Auction.practices, 1); t.no(Net.call("tut", ann, { act = "next" }))
		local q = Auction.practices[1]
		t.equal(#q.lots, 2); t.no(q.lots[1].mine); t.ok(q.lots[1].item.fake); t.ok(q.lots[2].mine); t.ok(q.lots[2].item.fake); t.equal(q.lots[2].item.from, "gift"); t.equal(q.lots[2].bots, "real")
		t.equal(Shops.wents[#Shops.wents], { ann, "shop" })
		q.over(ann)
		t.equal(Profiles.get(ann).tut, Config.LEARNED); t.equal(ann:GetAttribute("Learning"), nil); t.equal(Counter.paused[ann], false); t.equal(tut(ann), false); t.no(Clock.still())
		t.no(Net.call("tut", ann, { act = "skip" })); t.equal(Bus.helloFor(ann).tut, nil)
	end)
	t.test("who knows it already is left alone", function()
		local data = Profiles.new(); data.tut = Config.LEARNED
		local n, p = #Counter.brought, comes("Old", data)
		go(60); t.equal(p:GetAttribute("Learning"), nil); t.equal(#Counter.brought, n); t.equal(Counter.paused[p], nil)
	end)
	t.test("who leaves in the middle goes on with his step", function()
		local p = comes("Bob"); go(); robot(p)
		local uid = card(p)
		local data = Profiles.get(p)
		Profiles.leave(p); go(10)
		local n, came = #Counter.brought, #Shoppers.came
		p = comes("Bob", data); go()
		t.equal(tut(p).step, "buy"); t.equal(#Counter.brought, n, "he has a card already, nobody brings a second one"); t.equal(#Shoppers.came, came)
		Stock.move(p, uid, 1, 90); t.equal(#Shoppers.came, came + 1); t.equal(Shoppers.came[#Shoppers.came], { player = p, uid = uid })
		Profiles.leave(p); go(10); p = comes("Bob", data); go() -- once more, and now the card stands on the shelf
		t.equal(#Counter.brought, n); t.equal(#Shoppers.came, came + 2, "somebody comes for it at once"); t.equal(Shoppers.came[#Shoppers.came], { player = p, uid = uid })
		t.test("who throws the card away gets another customer", function()
			Stock.remove(p, uid); go()
			t.equal(#Counter.brought, n + 1); t.equal(last().item.id, "winklo")
			local other = card(p); Stock.move(p, other, 1, 90); Bus.fire("sold", p, Stock.remove(p, other), 90, "shopper"); go(); t.equal(Profiles.get(p).tut, 2)
		end)
		Profiles.leave(p)
	end)
	t.test("the small auction pays only once, also for somebody who leaves in the middle of it", function()
		local data = Profiles.new(); data.tut = 4
		local p = comes("Dora", data); go()
		Profiles.leave(p); t.equal(data.tut, 4, "it had not begun yet")
		p = comes("Dora", data); go(); t.ok(Net.call("tut", p, { act = "next" })); go(3)
		local q = Auction.practices[#Auction.practices]; t.equal(q.player, p)
		Profiles.leave(p); t.ok(q.stopped); t.equal(data.tut, Config.LEARNED)
		p = comes("Dora", data); go(5); t.equal(p:GetAttribute("Learning"), nil); t.equal(Auction.practices[#Auction.practices], q); Profiles.leave(p)
	end)
	t.test("skip works in every step", function()
		for at = 0, 4 do
			local data = Profiles.new(); data.tut = at
			local p = comes("Cat" .. at, data); go()
			if at == 4 then t.ok(Net.call("tut", p, { act = "next" })); go(2) end
			local n = #Counter.cleared
			t.ok(Net.call("tut", p, { act = "skip" }))
			t.equal(#Counter.cleared, n + 1); t.equal(Profiles.get(p).tut, Config.LEARNED); t.equal(p:GetAttribute("Learning"), nil); t.equal(tut(p), false)
			if at == 4 then t.ok(Auction.practices[#Auction.practices].stopped) end
			t.equal(data.tut, Config.LEARNED); go(5); Profiles.leave(p)
		end
	end)
	t.test("the shop time stands still only while all are learning", function()
		for p in table.clone(Profiles.all()) do Profiles.leave(p) end
		t.no(Clock.still()); local a = comes("A"); t.ok(Clock.still())
		local data = Profiles.new(); data.tut = Config.LEARNED
		local b = comes("B", data); t.no(Clock.still()); Profiles.leave(b); t.ok(Clock.still()); Profiles.leave(a); t.no(Clock.still())
	end)
	t.test("strange words", function()
		local p = comes("X"); go()
		for _, w in { "nonsense", "next", "robot" } do t.no(Net.call("tut", p, { act = w })) end
		t.no(Net.call("tut", p, {})); t.no(Net.call("tut", p, { act = 5 }))
	end)
	t.equal(Bus.errors, 0)
end
