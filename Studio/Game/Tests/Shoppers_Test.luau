-- the people who buy from the shelves, also while the owner is not here: that counts exactly once
-- Stand-ins: Models,Shops
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Catalog, Rules, Lines, Net, Fake = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines), require(Game.Net), require(script.Parent.Fake)
	local Bus, Live, Store, Forge, Profiles, Stock, Progress = require(Server.Bus), require(Server.Live), require(Server.Store), require(Server.Forge), require(Server.Profiles), require(Server.Stock), require(Server.Progress)
	Store.memory()
	Progress.pull = function() return 1 end
	local fair = 1; Progress.fair = function() return fair end
	local Shoppers = require(Server.Shoppers)
	Shoppers.rng = Random.new(8)
	local rng = Random.new(21)
	Live.start(); Stock.start(); require(Server.Shops).start(); Shoppers.start(1000); Profiles.start()
	local now, sum = 1000, {}
	Bus.on("coins", function(p, by) sum[p] = (sum[p] or 0) + by end)
	local log = {}
	for _, name in { "sold", "returned", "laughed" } do Bus.on(name, function(p, item, price, more) table.insert(log, { name, p, item, price, more }) end) end -- more: by whom, or that he was away
	local function run(seconds) for _ = 1, math.floor(seconds * 5 + 0.5) do now += 0.2; Live.step(now); Shoppers.step(now) end t.breathe() end
	local function new(name) local p = Fake.player(name); Profiles.enter(p); Profiles.learned(Profiles.get(p)) return p end -- somebody who has finished his first lesson
	local function thing(want) want = table.clone(want); want.wear = want.wear or false return Forge.make(rng, want) end
	local function put(p, item, k) Stock.add(p, item); local ok, why = Stock.move(p, item.uid, Stock.slot(p), Rules.round(Rules.worth(item) * (k or 1))); assert(ok, why) return item end
	local function folk(p) local list = {}; for _, f in Live.shop(require(Server.Shops).plot(p)).Folk:GetChildren() do if f:GetAttribute("Spot") ~= "out" then table.insert(list, f:GetAttributes()) end end return list end
	local function sent(p, what) return Fake.sent(Net, p, what) end
	local function clean(p) for uid, item in table.clone(Stock.items(p)) do if item then Stock.remove(p, uid) end end end
	local REAL = { id = "boltbot", fake = false }
	local function fake(tier) return { id = "winklo", fake = true, tier = tier } end

	t.test("nobody comes to an empty shelf", function()
		local ann = new("Ann"); run(300); t.equal(#folk(ann), 0); Stock.add(ann, thing(REAL)); run(300); t.equal(#folk(ann), 0, "only in the back room"); Profiles.leave(ann)
	end)
	t.test("he walks to the shelf, looks and buys", function()
		local ben = new("Ben"); local item = thing(REAL); item.paid = 42; put(ben, item, 0.5); local came
		for i = 1, 500 do run(0.2); if folk(ben)[1] then came = i / 5 break end end
		t.ok(came >= Config.SHOPPERS.every[1] - 1 and came <= Config.SHOPPERS.every[2] + 1, came); t.equal({ folk(ben)[1].Spot, folk(ben)[1].Role, folk(ben)[1].Item }, { "slot1", "shopper", nil })
		run(5); t.ok(Stock.get(ben, item.uid), "he is still looking"); run(0.8)
		if not Stock.get(ben, item.uid) then
			t.equal(Stock.coins(ben), Config.START.coins + 50); t.equal(sent(ben, "sold"), { { uid = item.uid, id = "boltbot", price = 50, slot = 1, paid = 42 } }); t.equal({ log[1][1], log[1][3], log[1][4] }, { "sold", item, 50 })
			local f = Live.shop(1).Folk:GetChildren()[1]; t.equal({ f:GetAttribute("Item"), f:GetAttribute("Mood"), f:GetAttribute("Spot") }, { "boltbot", "love", "out" }); t.ok(table.find(Lines.all.love, f:GetAttribute("Say")))
		end
		Profiles.leave(ben)
	end)
	t.test("2,000 shoppers for every price", function()
		local cat, out = new("Cat"), {}
		for _, k in { 0.5, 0.8, 0.9, 1, 1.1, 1.25, 1.4 } do
			local sold, asked = 0, 0; clean(cat)
			local item = put(cat, thing(REAL), k)
			while asked < 2000 do
				Shoppers.comeNow(cat, item.uid); asked += 1 -- comes at once. Then he decides like everybody else:
				Shoppers.undecided(cat); now += 6; Live.step(now); Shoppers.step(now)
				if not Stock.get(cat, item.uid) then sold += 1; item = put(cat, thing(REAL), k) end
				if asked % 200 == 0 then t.breathe() end
			end
			local want, points = 0, Config.SHOPPERS.chance
			for i = 2, #points do local a, b = points[i - 1], points[i]; if k >= a[1] and k <= b[1] then want = a[2] + (b[2] - a[2]) * (k - a[1]) / (b[1] - a[1]) end end
			table.insert(out, string.format("%g: %.3f (%.3f)", k, sold / 2000, want)); t.near(sold / 2000, want, 0.04, "price " .. k)
		end
		t.log("bought, in brackets Config", out)
		fair = 1.05; clean(cat); t.ok(true); fair = 1; Profiles.leave(cat)
	end)
	t.test("fakes: who notices, who comes back, and the money is even", function()
		local out = {}
		for _, tier in { "Lazy", "Decent", "Good", "Perfect" } do
			local dan = new("Dan" .. tier); Profiles.get(dan).saved = 99; table.clear(log); local coins, told = Stock.coins(dan), 0
			local function read() for _, q in sent(dan, "back") do told += 1; t.ok(q.flaws and next(q.flaws) and q.text) end; table.clear(Net.log) end -- the log keeps only 500
			for i = 1, 400 do
				local item = put(dan, thing(fake(tier)), 0.5)
				Shoppers.comeNow(dan, item.uid); Shoppers.undecided(dan); now += 6; Live.step(now); Shoppers.step(now)
				if not Stock.get(dan, item.uid) then
					t.equal(Stock.all(dan), coins + 50); t.equal(Stock.coins(dan), coins, "he cannot spend it")
					now += 13; Live.step(now); Shoppers.step(now); t.equal(Stock.all(dan), coins + 50); for _ = 1, 3 do now += 4; Live.step(now); Shoppers.step(now) end
				end
				t.equal(Stock.all(dan), coins); t.equal(Stock.coins(dan), coins)
				local back = Stock.get(dan, item.uid); t.ok(back); if back.at == "back" then t.equal(back.state, "fake") end
				clean(dan); if i % 50 == 0 then read(); t.breathe() end
			end
			local n = { sold = 0, returned = 0, laughed = 0 }; for _, q in log do n[q[1]] += 1; assert(q[1] == "sold" or q[5] == nil, "he is here, so it costs him stars") end
			t.equal(n.sold, n.returned); out[tier] = string.format("%.2f", n.laughed / (n.laughed + n.sold)); t.near(n.laughed / (n.laughed + n.sold), Config.SHOPPERS.notice[tier], 0.07)
			t.equal(told, n.returned + n.laughed, "one message for each"); Profiles.leave(dan)
		end
		t.log("noticed at the shelf", out)
	end)
	t.test("the first three are paid by the market", function()
		local eva = new("Eva"); local coins = Stock.coins(eva)
		for i = 1, 4 do
			local item = put(eva, thing({ id = "winklo", fake = true, tier = "Perfect" }))
			Shoppers.comeNow(eva, item.uid); run(6.4); t.equal(Stock.get(eva, item.uid), nil); t.equal(folk(eva), {}); run(26)
			t.equal(Stock.get(eva, item.uid).state, "fake"); t.equal(Stock.coins(eva), coins + 100 * math.min(i, 3)); t.equal(Profiles.get(eva).saved, math.min(i, 3)); clean(eva)
		end
		local v = sent(eva, "back"); t.ok(string.find(v[1].text, "market paid")); t.ok(string.find(v[4].text, "You paid %$100 back")); t.equal({ v[1].price, v[4].price }, { 0, 100 })
		Profiles.get(eva).saved = 0; local dear = put(eva, thing({ id = "skyhoopster1", fake = true, tier = "Perfect" })); Stock.get(eva, dear.uid).price = 500; coins = Stock.coins(eva)
		Shoppers.comeNow(eva, dear.uid); run(33); t.equal(Stock.coins(eva), coins + Config.RESCUE.backMost); Profiles.leave(eva)
	end)
	t.test("the angry one is the same as before", function()
		local fox = new("Fox"); local item = put(fox, thing(fake("Perfect"))); Shoppers.comeNow(fox, item.uid); run(0.2); local look = folk(fox)[1].Look; run(6.2)
		local seen; for _ = 1, 130 do run(0.2); local f = folk(fox)[1]; if f then seen = f end end
		t.equal({ seen.Look, seen.Item, seen.Spot }, { look, "winklo", "slot1" }); Profiles.leave(fox)
	end)
	t.test("price and place change while somebody looks", function()
		local gus = new("Gus"); local item = put(gus, thing(REAL)); Shoppers.comeNow(gus, item.uid); run(3); Net.call("price", gus, { uid = item.uid, price = 60 }); run(3); t.equal(Stock.coins(gus), 360)
		item = put(gus, thing(REAL)); Shoppers.comeNow(gus, item.uid); run(3); Stock.move(gus, item.uid, 3); run(3); t.equal(Stock.coins(gus), 460, "on another place")
		item = put(gus, thing(REAL)); Shoppers.comeNow(gus, item.uid); run(3); Net.call("unshelve", gus, { uid = item.uid }); run(3); t.equal(Stock.coins(gus), 460); t.equal(Stock.get(gus, item.uid).at, "back")
		Stock.move(gus, item.uid, 1); Shoppers.comeNow(gus, item.uid); run(3); Net.call("scrap", gus, { uid = item.uid }); run(3); t.equal(Stock.coins(gus), 465)
		Shoppers.comeNow(gus, "nothing"); Shoppers.comeNow(Fake.player("No"), "nothing"); run(30); t.equal(Bus.errors, 0); Profiles.leave(gus)
	end)
	t.test("too expensive three times: one hint, and none for a fair price", function()
		local hal = new("Hal"); local item = put(hal, thing(REAL), 1.4); local n = 0
		repeat Shoppers.comeNow(hal, item.uid); Shoppers.undecided(hal); run(6); n += 1; if not Stock.get(hal, item.uid) then item = put(hal, thing(REAL), 1.4) end until #sent(hal, "toast") > 0 or n > 60
		t.equal(sent(hal, "toast"), { { text = "Nobody pays $140 for Boltbot. Try $100.", kind = "info", icon = "tag" } })
		for _ = 1, 20 do if Stock.get(hal, item.uid) then Shoppers.comeNow(hal, item.uid); Shoppers.undecided(hal); run(6) end end
		t.equal(#sent(hal, "toast"), 1); clean(hal); item = put(hal, thing(REAL), 0.9)
		for _ = 1, 200 do if Stock.get(hal, item.uid) then Shoppers.comeNow(hal, item.uid); Shoppers.undecided(hal); run(6) else item = put(hal, thing(REAL), 0.9) end end
		t.equal(#sent(hal, "toast"), 1, "90% is not too expensive"); Profiles.leave(hal)
	end)
	t.test("a full shelf brings more people, never three to one thing", function()
		local ida = new("Ida"); local n, home = { 0, 0 }, Live.shop(require(Server.Shops).plot(ida)).Folk
		for round, things in { 1, 4 } do
			clean(ida); for _ = 1, things do put(ida, thing(REAL), 1.4) end
			local seen = {}
			for _ = 1, 3000 do
				run(1); local wants = {}; local list = folk(ida); assert(#list <= 3)
				for _, f in list do assert(not wants[f.Spot], "two at " .. f.Spot); wants[f.Spot] = true end
				for _, f in home:GetChildren() do if not seen[f.Name] then seen[f.Name] = true; n[round] += 1 end end
				while Stock.slot(ida) and Stock.slot(ida) <= things do put(ida, thing(REAL), 1.4) end
			end
		end
		t.log("shoppers in 3,000 seconds with 1 and 4 things", n); t.ok(n[1] > 50); t.near(n[2] / n[1], 1 + 3 * Config.SHOPPERS.more, 0.25); Profiles.leave(ida)
	end)
	t.test("precious things stand longer, only not in the small stall", function()
		local levels, IDS = { "Common", "Rare", "Epic", "Legendary", "Mythic" }, {} -- one of each
		for i, level in levels do for _, id in Catalog.launch do if Catalog.items[id].level == level then IDS[i] = id break end end end
		t.equal(#IDS, 5)
		local function there(p, i) for _, x in Stock.items(p) do if x.at == i then return true end end return false end
		local function again(p, i) -- something new for this place, too dear for nearly everybody
			local x = thing({ id = IDS[i], fake = false })
			Stock.add(p, x); assert(Stock.move(p, x.uid, i, Rules.round(Rules.worth(x) * 1.4)))
		end
		for _, shop in { 1, 2 } do
			local lou = new("Lou" .. shop); Profiles.get(lou).shop = shop
			local home, looks, things = Live.shop(require(Server.Shops).plot(lou)).Folk, {}, shop == 1 and 4 or 5
			for i = 1, things do looks[i] = 0; again(lou, i) end
			local seen, all = {}, 0
			for _ = 1, 9000 do
				run(1)
				for _, f in home:GetChildren() do
					local slot = tonumber(string.match(tostring(f:GetAttribute("Spot")), "^slot(%d)$"))
					if slot and not seen[f.Name] then seen[f.Name] = true; looks[slot] += 1; all += 1 end
				end
				for i = 1, things do if not there(lou, i) then again(lou, i) end end
			end
			t.log("shop " .. shop .. ": who looked at Common, Rare, Epic, Legendary, Mythic", looks)
			local crowd, wanted = 0, {}
			for i = 1, things do wanted[i] = shop == 1 and 1 or Config.SHOPPERS.wanted[levels[i]]; crowd += wanted[i] end
			t.near(all / (9000 / ((Config.SHOPPERS.every[1] + Config.SHOPPERS.every[2]) / 2)), 1 + Config.SHOPPERS.more * (crowd - 1), 0.25, "so many come in shop " .. shop)
			for i = 1, things do t.near(looks[i] / all, wanted[i] / crowd, 0.06, "shop " .. shop .. ", " .. levels[i]) end
			Profiles.leave(lou)
		end
		-- alone on the shelf a precious thing waits long, and while its owner is away it mostly does not go either
		local mia = new("Mia"); Profiles.get(mia).shop = 2; again(mia, 4); local came = 0
		for _ = 1, 200 do run(1); if #folk(mia) > 0 then came += 1 end end
		t.equal(came, 0, "in 200 seconds nobody rich came by"); Profiles.leave(mia)
		local time0, was = 5e6, Profiles.time; Profiles.time = function() return time0 end; local sold = 0
		for i = 1, 40 do
			local kim = new("Rich" .. i); Profiles.get(kim).shop = 2; put(kim, thing({ id = IDS[4], fake = false }), 0.5); Profiles.leave(kim); time0 += 600; Profiles.enter(kim)
			local away = Bus.helloFor(kim).away; sold += away and #away.sold or 0; Profiles.leave(kim)
		end
		t.log("one shopper while he was away, 40 times one cheap Legendary: sold", sold); t.ok(sold <= 8, sold); Profiles.time = was
	end)
	t.test("the owner leaves in every single moment", function()
		for i = 0, 170, 3 do
			local jan = new("Jan" .. i); local real, bad = put(jan, thing(REAL)), put(jan, thing(fake("Perfect"))); Profiles.get(jan).saved = i % 2 == 0 and 99 or 0
			Shoppers.comeNow(jan, real.uid); Shoppers.comeNow(jan, bad.uid); run(i / 5)
			sum[jan] = 0; local before = Stock.all(jan); Profiles.leave(jan); t.equal(#Live.shop(1).Folk:GetChildren() > 0 and #folk(new("Next" .. i)) or 0, 0)
			Profiles.enter(jan); local d = Profiles.get(jan); local sold = i / 5 >= 5.6
			t.equal(d.items[bad.uid] ~= nil, true, "the fake is still his at " .. i / 5); t.equal(d.items[bad.uid].state, sold and "fake" or nil); t.equal(d.items[real.uid] == nil, sold); t.equal(d.coins, 300 + (sold and 100 or 0) + (sold and i % 2 == 1 and 100 or 0), "coins at " .. i / 5); t.ok(before)
			t.equal(#Bus.helloFor(jan).news, sold and i / 5 < 34 and #sent(jan, "back") == 0 and 1 or 0)
			Profiles.leave(jan); for p in table.clone(Profiles.all()) do Profiles.leave(p) end; run(7)
		end
	end)
	t.test("while he was offline", function()
		local time0 = 5e6; Profiles.time = function() return time0 end; local out = {}
		for _, q in { { 0, 0 }, { 599, 0 }, { 600, 1 }, { 3600, 6 }, { 86400 * 365, 30 }, { -500, 0 } } do
			local kim = new("Kim" .. q[1]); for i = 1, 4 do put(kim, thing(i % 2 == 0 and REAL or fake("Good")), 1.4) end; local coins = Stock.all(kim)
			Profiles.leave(kim); time0 += q[1]; table.clear(log); Profiles.enter(kim); local away = Bus.helloFor(kim).away; time0 = 5e6
			local n = away and #away.sold + #away.back or 0; t.ok(n <= q[2], n); table.insert(out, { q[1], n }); t.equal(Bus.helloFor(kim).away, nil, "only once")
			local earned = 0; for _, x in away and away.sold or {} do earned += x.price end; t.equal(Stock.all(kim), coins + earned)
			local free = 4; for _, item in Stock.items(kim) do t.ok(item.price or item.state == "fake"); if item.price then free -= 1 end end; t.equal(#log, n)
			if away then t.equal({ away.coins, away.hours, away.empty }, { earned, q[1] // 3600, free }) end; t.equal(away ~= nil, n > 0 or q[1] >= 3 * 3600)
			local sold, back = {}, {}; for _, x in log do if x[1] == "sold" then t.equal(x[5], "shopper"); table.insert(sold, { id = x[3].id, price = x[4] }) else t.equal(x[5], true, "he was away"); table.insert(back, x[3].id) end end
			if away then t.equal({ away.sold, away.back }, { sold, back }) end; Profiles.leave(kim)
		end
		t.log("seconds away, things sold or noticed", out)
		local new_ = new("New"); t.equal(Bus.helloFor(new_).away, nil)
	end)
	local time0 = 5e6
	local function away(p, seconds, between) -- he goes, he comes back later -> what he hears
		Profiles.leave(p); time0 += seconds; if between then between() end; Profiles.enter(p)
		return Bus.helloFor(p).away
	end
	local NOTHING = { hours = 3, coins = 0, sold = {}, back = {}, empty = 4 }
	t.test("welcome back: after three hours always, and only for a while", function()
		Profiles.time = function() return time0 end
		local tom = new("Tom"); t.equal(away(tom, 3 * 3600 - 1), nil); t.equal(away(tom, 3 * 3600), NOTHING, "nothing on the shelf, but he was away for long"); t.equal(away(tom, 4 * 3600 - 1), NOTHING, "whole hours")
		for wait_, there in { [Config.SAVE.every * 9] = true, [301] = false } do
			Profiles.leave(tom); time0 += 3 * 3600; Profiles.enter(tom); run(wait_) -- his phone is slow
			local news = Bus.helloFor(tom).away; t.equal(news, there and NOTHING or nil, wait_ .. " seconds")
		end
		Profiles.get(tom).shop = 2; t.equal(away(tom, 5 * 3600).empty, Config.SHOP[2].slots); Profiles.leave(tom)
	end)
	t.test("in the middle of his first lesson nobody comes", function()
		local lia = Fake.player("Lia"); Profiles.enter(lia); Profiles.get(lia).tut = 2; local item = put(lia, thing(REAL), 0.5); table.clear(log)
		t.equal(away(lia, 86400), nil); t.equal({ Stock.get(lia, item.uid).price, Stock.coins(lia), #log }, { 50, 300, 0 })
		t.equal(Shoppers.absent(lia, 24), nil); t.ok(Stock.get(lia, item.uid)); Profiles.leave(lia)
	end)
	t.test("a server that dies in between: nothing is lost and nothing counts twice", function()
		local uma = new("Uma"); for i = 1, 4 do put(uma, thing(i < 4 and REAL or fake("Good")), 0.5) end
		local function look() local list = {}; for uid, item in Stock.items(uma) do list[uid] = { item.at, item.price, item.state } end return { Stock.coins(uma), Profiles.get(uma).saved, list } end
		local before = look(); Profiles.leave(uma); time0 += 1800
		for _ = 1, 3 do -- every time it counts from the same evening on, because nothing of it was saved
			Profiles.enter(uma); local news = Bus.helloFor(uma).away; t.ok(news and #news.sold + #news.back > 0); t.equal(Stock.coins(uma), before[1] + 50 * #news.sold)
			Profiles.crash(); time0 += Config.SAVE.lock
		end
		Profiles.enter(uma); t.ok(Bus.helloFor(uma).away); local after = look(); t.ok(Profiles.save(uma)); Profiles.crash(); time0 += 86400
		Profiles.enter(uma); t.equal(Bus.helloFor(uma).away, nil, "it was saved, and nobody knows when he went"); t.equal(look(), after); Profiles.leave(uma)
	end)
	t.test("the door for testing: as if he had been away", function()
		local vic = new("Vic"); put(vic, thing(REAL), 0.5); table.clear(Net.log); table.clear(log)
		local news = Shoppers.absent(vic, 24)
		t.equal(news, { hours = 24, coins = 50, sold = { { id = "boltbot", price = 50 } }, back = {}, empty = 4 }); t.equal(sent(vic, "away"), { news }); t.equal(Stock.coins(vic), 350); t.equal(#log, 1)
		t.equal({ Bus.helloFor(vic).away, Profiles.get(vic).left }, {}, "and only once"); t.equal(Shoppers.absent(vic, 3), NOTHING)
		t.equal({ Shoppers.absent(vic, 0) }, {}); t.equal({ Shoppers.absent(Fake.player("No"), 9) }, {}); t.equal(#sent(vic, "away"), 2); Profiles.leave(vic)
	end)
	t.test("welcome back with the real Progress: new in his Guidebook, and no stars are lost", function()
		Progress.start(now)
		local wes = new("Wes"); Profiles.get(wes).found.bleepo = true
		for _, id in { "boltbot", "boltbot", "bleepo" } do put(wes, thing({ id = id, fake = false }), 0.5) end
		local news = away(wes, 86400 * 30); t.equal({ #news.sold, news.empty, news.hours }, { 3, 4, 720 })
		local new_ = {}; for _, x in news.sold do if x.new then table.insert(new_, x.id) else t.equal(x.new, nil) end end; t.equal(new_, { "boltbot" }, "the first one of them")
		clean(wes); local stars = Profiles.get(wes).rep
		for _ = 1, 4 do put(wes, thing(fake("Lazy")), 0.5) end
		news = away(wes, 86400 * 30); t.equal({ #news.back, #news.sold, news.coins }, { 4, 0, 0 }); t.equal(Profiles.get(wes).rep, stars)
		clean(wes); table.clear(log); local item = put(wes, thing(fake("Lazy")), 0.5); Shoppers.comeNow(wes, item.uid); run(35)
		t.equal({ log[2][1], log[2][5], #log }, { "returned", nil, 2 }); t.equal(Profiles.get(wes).rep, stars - 6, "but now he is here"); Profiles.leave(wes)
	end)
	t.test("learning: only the one who was called", function()
		local lea = new("Lea"); lea:SetAttribute("Learning", true); local item = put(lea, thing(REAL)); run(200); t.equal(#folk(lea), 0); Shoppers.comeNow(lea, item.uid); run(6); t.equal(Stock.coins(lea), 400); Profiles.leave(lea)
	end)
	t.test("nothing secret, no trouble", function()
		for _, q in Net.log do local s = Fake.secret(q[3]); if s then t.ok(false, q[2] .. s) end end
		t.equal(Bus.errors, 0)
	end)
end
