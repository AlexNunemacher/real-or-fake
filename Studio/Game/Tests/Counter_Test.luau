-- the people at the counter: they come, wait, talk and go
-- Stand-ins: Models,Shops
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Net, Lines, Fake = require(Game.Config), require(Game.Net), require(Game.Lines), require(script.Parent.Fake)
	local Bus, Live, Store, Forge, Clock, Profiles, Stock = require(Server.Bus), require(Server.Live), require(Server.Store), require(Server.Forge), require(Server.Clock), require(Server.Profiles), require(Server.Stock)
	local Progress, Models, Shops, Desk, Extras = require(Server.Progress), require(Server.Models), require(Server.Shops), require(Server.Desk), require(Server.Extras)
	Store.memory()
	Models.off = true
	local mats, given = {}, 0 -- [model] = item: what lies on the counters
	Models.light = function(item, parent, cf)
		assert(cf and parent)
		local m = Instance.new("Model"); m.Parent = parent; mats[m] = item
		m.Destroying:Connect(function() mats[m] = nil end)
		return m
	end
	Models.give = function() given += 1 return "k" .. given end
	Models.drop = function() end
	local ready = nil -- only these things are loaded. nil = all
	Models.ready = function(id) return ready == nil or ready[id] == true end
	local near = {} -- [player] = false: not in his shop
	Shops.near = function(p) return near[p] ~= false end
	local cups = {}
	Extras.has = function(p, id) return id == "cup" and cups[p] == true end
	Progress.pull = function() return 1 end
	Progress.rich = function() return 1 end
	Progress.rank = function() return 1 end
	Clock.phase = "Shop"
	local Counter = require(Server.Counter)
	Counter.rng = Random.new(4)
	Live.start(); Stock.start(); Shops.start(); Desk.start(); Counter.start()
	Profiles.start()
	local now = workspace:GetServerTimeNow()
	local each
	local function step() now += 0.2; Live.step(now); Desk.step(now); Counter.step(now); if each then each() end end
	local function run(seconds) for _ = 1, math.floor(seconds * 5 + 0.5) do step() end t.breathe() end
	step()
	local function new(name) local p = Fake.player(name); Profiles.enter(p) return p end
	local function folk(p) -- [Spot] = attributes
		local list, n = {}, 0
		for _, f in Live.shop(Shops.plot(p)).Folk:GetChildren() do
			local spot = f:GetAttribute("Spot")
			if spot ~= "out" then assert(not list[spot], "two at " .. spot); list[spot] = f:GetAttributes(); n += 1 end
		end
		return list, n
	end
	local function wish(p, act, more) local q = more or {}; q.act = act return Net.call("deal", p, q) end
	local function serve(p) return Net.call("serve", p) end
	local function onMats() local n = 0; for _ in mats do n += 1 end return n end

	t.test("they come one after the other, three at most", function()
		local ann = new("Ann")
		t.equal({ serve(ann) }, { false, "nobody" })
		run(2.8); t.equal(select(2, folk(ann)), 0)
		run(0.4); local list, n = folk(ann); t.equal(n, 1); t.ok(list.counter); t.ok(list.counter.Item, "he carries it"); t.equal(list.counter.Role, "seller")
		t.equal({ serve(ann) }, { false, "wait" }, "he is still walking"); t.equal(onMats(), 0)
		run(3.2); list = folk(ann); t.equal(list.counter.Item, nil, "it lies on the mat"); t.equal(onMats(), 1); t.ok(list.counter.Say); t.ok(#list.counter.Say > 0)
		run(15.5); t.equal(select(2, folk(ann)), 2); run(18); t.equal(select(2, folk(ann)), 3); run(9)
		list, n = folk(ann); t.equal(n, 3); t.ok(list.line1 and list.line2); t.equal(onMats(), 1)
		Profiles.leave(ann)
		t.equal(#Live.shop(1).Folk:GetChildren(), 0); t.equal(onMats(), 0)
		t.equal({ serve(ann) }, { false, "loading" })
	end)
	t.test("nobody serves him: he goes after 45 seconds, the others move up", function()
		local ben = new("Ben"); run(3.2)
		run(3 + Config.CUSTOMERS.wait - 1); local first = folk(ben).counter; t.ok(first)
		run(1.6)
		local list = folk(ben); t.ok(list.counter.At ~= first.At, "somebody else"); t.ok(list.counter.Item, "on his way with it in his hands"); t.equal(onMats(), 0)
		local gone; for _, f in Live.shop(1).Folk:GetChildren() do if f:GetAttribute("Spot") == "out" then gone = f:GetAttributes() end end
		t.ok(table.find(Lines.all.time, gone.Say), gone.Say); t.ok(gone.Item, "he takes it along")
		run(3); t.equal(onMats(), 1)
		run(7); for _, f in Live.shop(1).Folk:GetChildren() do t.ok(f:GetAttribute("Spot") ~= "out", "the one who left is forgotten") end
		Profiles.leave(ben)
	end)
	t.test("the owner is away: only one comes and he waits without end", function()
		local cat = new("Cat"); near[cat] = false
		run(600); local list, n = folk(cat); t.equal(n, 1); t.ok(list.counter); t.equal(onMats(), 1)
		t.equal({ serve(cat) }, { false, "Go back to your shop first!" })
		near[cat] = nil; run(30); t.ok(select(2, folk(cat)) >= 2)
		t.ok((serve(cat))); t.equal({ serve(cat) }, { false, "busy" })
		Profiles.leave(cat)
	end)
	t.test("a talk, and the next one comes up", function()
		local dan = new("Dan"); run(45)
		local hello, before = folk(dan).counter.Say, folk(dan)
		t.ok((serve(dan)))
		local deal = Desk.deal(dan); t.equal(deal.say, hello, "he does not say hello twice"); t.equal(deal.hearts, Config.HAGGLE.hearts)
		run(100 - 45); t.ok(folk(dan).counter, "while they talk he does not lose patience")
		t.ok((wish(dan, "wrong", { what = "color" }))); run(0.2)
		if not deal.over then t.equal({ folk(dan).counter.Say, folk(dan).counter.Mood }, { deal.say, deal.mood }, "the bubble says the same") end
		Stock.earn(dan, 50000, "gift")
		t.ok((wish(dan, "buy")))
		t.equal(onMats(), 0, "gone from the mat at once"); t.ok(Stock.get(dan, deal.item.uid))
		local gone; for _, f in Live.shop(1).Folk:GetChildren() do if f:GetAttribute("Spot") == "out" then gone = f:GetAttributes() end end
		t.equal({ gone.Say, gone.Mood, gone.Item }, { deal.say, "happy", nil })
		t.ok(folk(dan).counter); t.equal({ serve(dan) }, { false, "wait" }); run(3.2); t.ok((serve(dan)))
		local next_ = Desk.deal(dan); t.ok(next_ ~= deal); t.ok((wish(dan, "refuse")))
		for _, f in Live.shop(1).Folk:GetChildren() do if f:GetAttribute("Spot") == "out" and f:GetAttribute("Say") == next_.say then t.equal(f:GetAttribute("Item"), next_.item.id, "he takes it along") end end
		t.ok(before.line1)
		Profiles.leave(dan)
	end)
	t.test("put aside: he waits, says so, and the talk goes on", function()
		local eva = new("Eva"); run(7); t.ok((serve(eva)))
		local deal = Desk.deal(eva); run(10); wish(eva, "wrong", { what = "seams" })
		near[eva] = false; run(0.4)
		t.equal(Desk.deal(eva), nil); t.ok(table.find(Lines.all.later, folk(eva).counter.Say), folk(eva).counter.Say)
		run(400); t.ok(folk(eva).counter); t.equal(onMats(), 1); t.equal(select(2, folk(eva)), 1)
		near[eva] = nil; run(100); t.ok(folk(eva).counter, "also when the owner is back"); t.ok((serve(eva))); t.equal(Desk.deal(eva), deal, "the same talk"); t.near(deal.ends - now, 80, 1)
		run(81); t.equal(deal.over.how, "time")
		Profiles.leave(eva)
	end)
	t.test("lemonade: one heart more, but not in the middle", function()
		local fox = new("Fox"); run(7); serve(fox); cups[fox] = true; t.equal(Desk.deal(fox).hearts, 3); wish(fox, "refuse"); run(25); t.ok((serve(fox)))
		t.equal({ Desk.deal(fox).hearts, Desk.deal(fox):view().most }, { 4, 4 }); Profiles.leave(fox)
	end)
	t.test("everybody says hello at the counter, and nobody in the line repeats the others", function()
		local ida, heard, both = new("Ida"), 0, 0
		each = function()
			local list = folk(ida)
			local a, b, c = list.counter, list.line1, list.line2
			if b and c and b.Say and c.Say then both += 1; t.ok(b.Say ~= c.Say, b.Say) end
			if a and now > a.At + Config.CUSTOMERS.walk + 0.3 then heard += 1; t.no(table.find(Lines.all.wait, a.Say), a.Say) end
		end
		run(500); each = nil
		t.log("seen", { heard, both }); t.ok(heard > 500 and both > 100)
		Profiles.leave(ida)
	end)
	t.test("the first seconds of a server: only things that are loaded", function()
		ready = { rubaduck = true, winklo = true }
		local gus = new("Gus"); local good, all = 0, 0; local last
		for _ = 1, 60 do
			run(4); if not folk(gus).counter then run(16) end
			if serve(gus) then all += 1; local id = Desk.deal(gus).item.id; if ready[id] then good += 1 end; t.ok(id ~= last or not ready[id], "never the same twice"); last = id; wish(gus, "refuse") end
			t.breathe()
		end
		t.log("loaded things", { good, all }); t.ok(good / all > 0.8)
		ready = {}; run(20); t.ok(serve(gus), "nothing is loaded: somebody comes all the same")
		ready = nil; Profiles.leave(gus)
	end)
	t.test("night: five times slower", function()
		local hal = new("Hal"); local came, seen = 0, {}
		local function count(seconds)
			came = 0
			for _ = 1, seconds do
				run(1)
				for _, f in Live.shop(1).Folk:GetChildren() do if not seen[f.Name] then seen[f.Name] = true; came += 1 end end
				if serve(hal) then wish(hal, "refuse") end
			end
			return came
		end
		run(5); local day = count(300); Clock.phase = "Auction"; count(60); local night = count(300); Clock.phase = "Shop"
		t.log("customers in five minutes, day and night", { day, night }); t.ok(day >= 17 and day <= 21, day); t.ok(night >= 3 and night <= 5, night)
		Profiles.leave(hal)
	end)
	t.test("bring, pause, clear", function()
		local ida = new("Ida"); Counter.pause(ida, true); run(60); t.equal(select(2, folk(ida)), 0)
		local a = Forge.make(Counter.rng, { id = "boltbot", fake = true, tier = "Lazy", seen = { "count" }, wear = false, eyes = true }); local b = Forge.make(Counter.rng, { id = "winklo", fake = false, wear = false })
		near[ida] = false
		Counter.bring(ida, a, { look = "bear_2", ask = 75, low = 55, only = { "count", "fake", "send" }, book = { count = "2 eyes" }, patient = true }); Counter.bring(ida, b, { look = "cat_1", ask = 70, hearts = 5, patient = true })
		run(0.6); local list, n = folk(ida); t.equal(n, 2); t.equal({ list.counter.Look, list.counter.Item, list.line1.Look }, { "bear_2", "boltbot", "cat_1" })
		near[ida] = nil; run(200); t.ok((serve(ida)), "he is patient"); local v = Desk.deal(ida):view()
		t.equal({ v.ask, v.only, v.book, v.ends, v.hearts }, { 75, { "count", "fake", "send" }, { count = "2 eyes" }, nil, 3 })
		run(300); t.equal({ wish(ida, "buy") }, { false, "only" }); t.ok((wish(ida, "wrong", { what = "count" }))); t.ok((wish(ida, "stamp"))); t.ok((wish(ida, "send")))
		run(3.2); t.ok((serve(ida))); t.equal({ Desk.deal(ida).item, Desk.deal(ida).ask, Desk.deal(ida).hearts }, { b, 70, 5 })
		Counter.bring(ida, a, {}); run(0.4)
		Counter.clear(ida)
		t.equal(Desk.deal(ida), nil); t.equal(select(2, folk(ida)), 0); t.equal(onMats(), 0); t.equal(Stock.items(ida), {})
		run(60); t.equal(select(2, folk(ida)), 0, "still paused"); Counter.pause(ida, false); run(3.4); t.equal(select(2, folk(ida)), 1)
		Counter.clear(ida); Counter.bring(ida, b, {}); Counter.clear(ida); run(1); t.equal(select(2, folk(ida)), 0, "who was only asked does not come any more")
		run(60); for _ = 1, 3 do Counter.bring(ida, Forge.make(Counter.rng, { id = "rubaduck" }), { look = "pig_1" }) end
		t.equal(select(2, folk(ida)), 3); serve(ida); wish(ida, "refuse"); run(0.4); t.equal(folk(ida).line2.Look, "pig_1", "he comes before all normal customers")
		Counter.bring(Fake.player("Nobody"), a, {}); Counter.clear(Fake.player("Nobody2")); Counter.pause(Fake.player("Nobody3"), true)
		Profiles.leave(ida)
	end)
	t.test("short, soft, hide and tip: what the Tutorial wants goes into the talk", function()
		local lea = new("Lea"); Counter.pause(lea, true)
		local function thing(id) return Forge.make(Counter.rng, { id = id, fake = true, tier = "Good", seen = { "count" }, wear = false }) end
		local hide = { "offer", "tools", "hearts" }
		Counter.bring(lea, thing("bleepo"), { look = "dog_3", ask = 80, low = 60, patient = true, short = true, soft = true, hide = hide, tip = "fake" })
		Counter.bring(lea, thing("rubaduck"), { look = "pig_2", patient = true, short = true }); Counter.bring(lea, thing("winklo"), { look = "cat_2", patient = true })
		run(3.6); t.equal(folk(lea).counter.Say, Lines.short.hello)
		run(60); t.equal(folk(lea).line1.Say, Lines.short.wait, "in the line"); t.ok(table.find(Lines.all.wait, folk(lea).line2.Say), "the one behind him talks as always")
		t.ok((serve(lea))); local v = Desk.deal(lea):view()
		t.equal({ v.ask, v.hide, v.tip, v.ends, v.say }, { 80, hide, "fake", nil, Lines.short.hello })
		for _, what in { "color", "label", "seams", "worn" } do t.ok((wish(lea, "wrong", { what = what }))) end
		v = Desk.deal(lea):view(); t.equal({ v.ask, v.hearts, v.say }, { 80, Config.HAGGLE.hearts, Lines.short.fine })
		run(0.2); near[lea] = false; run(0.4); t.equal(folk(lea).counter.Say, Lines.short.later); near[lea] = nil
		t.ok((serve(lea))); wish(lea, "wrong", { what = "count" }); wish(lea, "stamp"); wish(lea, "cheap"); t.equal(Fake.sent(Net, lea, "deal")[#Fake.sent(Net, lea, "deal")].over.how, "cheap")
		run(3.4); t.ok((serve(lea))); v = Desk.deal(lea):view(); t.equal({ v.say, v.hide, v.tip }, { Lines.short.hello }); wish(lea, "wrong", { what = "color" }); t.equal(Desk.deal(lea).hearts, 2, "short alone is not soft")
		wish(lea, "refuse"); run(3.4); t.ok((serve(lea))); v = Desk.deal(lea):view(); t.ok(table.find(Lines.all.hello, (string.gsub(v.say, "Winklo", "{name}"))), v.say)
		wish(lea, "refuse"); run(20); Counter.bring(lea, thing("bleepo"), { short = true }); run(4 + Config.CUSTOMERS.wait) -- this one is not patient
		local said; for _, f in Live.shop(1).Folk:GetChildren() do if f:GetAttribute("Spot") == "out" then said = f:GetAttribute("Say") end end
		t.equal(said, Lines.short.time)
		Profiles.leave(lea)
	end)
	t.test("serve: he talks to somebody for the first time. Not again when the talk was put aside", function()
		local mia, heard = new("Mia"), {}
		local stop = Bus.on("serve", function(player, item) table.insert(heard, { player, item, Desk.deal(player) ~= nil }) end)
		run(3.4); t.equal({ serve(mia) }, { false, "wait" }); t.equal(heard, {}, "he is still walking")
		run(3); near[mia] = false; serve(mia); near[mia] = nil; t.equal(heard, {}, "he is not at his counter")
		t.ok((serve(mia))); local item = Desk.deal(mia).item; t.equal(heard, { { mia, item, true } }); serve(mia); t.equal(#heard, 1, "they talk already")
		wish(mia, "aside"); run(1); t.ok((serve(mia))); t.equal(#heard, 1, "the same talk goes on")
		wish(mia, "refuse"); run(25); t.ok((serve(mia))); t.equal({ #heard, heard[2][2] }, { 2, Desk.deal(mia).item }, "the next customer")
		stop(); Profiles.leave(mia)
	end)
	t.test("the shop grows in the middle of a talk", function()
		local jan = new("Jan"); run(8); serve(jan); local deal = Desk.deal(jan)
		local old = next(mats); Profiles.get(jan).shop = 2; Bus.fire("level", jan, 2)
		t.equal(onMats(), 0); run(0.4); t.equal(onMats(), 1); t.ok(next(mats) ~= old); t.equal(Desk.deal(jan), deal); t.ok((wish(jan, "refuse"))); Profiles.leave(jan)
	end)
	t.test("leaving in the middle of a talk", function()
		local kim = new("Kim"); run(8); serve(kim); local uid = Desk.deal(kim).item.uid
		Profiles.leave(kim); t.equal(Desk.deal(kim), nil); t.equal(onMats(), 0); run(2)
		Profiles.enter(kim); t.equal(Stock.get(kim, uid), nil); run(8); t.ok((serve(kim)), "back again: a new line"); Profiles.leave(kim)
	end)
	t.test("eight shops, a whole day", function()
		local people, rng, coins, talks = {}, Random.new(77), {}, 0
		for i = 1, 8 do local p = new("Day" .. i); table.insert(people, p); if i > 5 then Profiles.get(p).tools = { scale = true, book = true, lamp = true }; Profiles.get(p).shop = 2 end end
		local sum = {}
		local stop = { Bus.on("coins", function(p, by) sum[p] = (sum[p] or 0) + by end), Bus.on("over", function() talks += 1 end) }
		for _, p in people do coins[p] = Stock.all(p) end
		each = function()
			local lying = {}
			for _, item in mats do assert(not lying[item.uid], "twice on the counters"); lying[item.uid] = true end
			for _, p in people do
				local _, n = folk(p); assert(n <= #{ 1, 2, 3 }, "too many people")
				assert(Stock.coins(p) >= 0)
				for uid in Stock.items(p) do assert(not lying[uid], "on the counter and in the back room") end
			end
			local many = 0; for _, f in workspace.GameWorld.Counters:GetChildren() do many = math.max(many, #f:GetChildren()) end
			assert(many <= 1, "two things on one counter")
		end
		for _ = 1, 360 do
			run(1)
			for _, p in people do
				local deal = Desk.deal(p)
				if not deal then serve(p)
				else
					local x = rng:NextNumber()
					if x < 0.25 then wish(p, "wrong", { what = rng:NextNumber() < 0.7 and Config.SEEN[rng:NextInteger(1, 4)] or "worn" })
					elseif x < 0.35 then wish(p, "test", { what = Config.TOOLS[rng:NextInteger(1, 3)].id }); wish(p, "wrong", { what = Config.HIDDEN[rng:NextInteger(1, 3)] })
					elseif x < 0.45 then wish(p, "stamp") elseif x < 0.55 then wish(p, rng:NextNumber() < 0.5 and "send" or "cheap")
					elseif x < 0.65 then wish(p, "offer", { price = math.floor(deal.ask * rng:NextNumber(0.3, 1.1)) }) elseif x < 0.7 then wish(p, "buy") elseif x < 0.75 then wish(p, "refuse")
					elseif x < 0.77 then near[p] = false elseif x < 0.79 then Stock.earn(p, 100, "gift") end
				end
				if rng:NextNumber() < 0.1 then near[p] = nil end
				local uid = next(Stock.items(p)); if uid and rng:NextNumber() < 0.05 then Net.call("scrap", p, { uid = uid }) end
			end
			for _, p in people do assert(Stock.all(p) == coins[p] + (sum[p] or 0), "coins do not fit") end
		end
		each = nil; for _, f in stop do f() end
		t.log("talks in one day with 8 shops", talks); t.ok(talks > 60)
		for _, p in people do Profiles.leave(p) end
		t.equal(onMats(), 0)
		run(7) -- who is just walking off may be seen for 6 seconds
		for i = 1, 8 do t.equal(#Live.shop(i).Folk:GetChildren(), 0) end
	end)
	t.test("nothing secret, no trouble", function()
		for _, q in Net.log do local s = Fake.secret(q[3]); if s then t.ok(false, q[2] .. s) end end
		t.equal(Bus.errors, 0)
	end)
end
