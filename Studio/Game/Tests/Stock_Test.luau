-- Stock: no coin and no thing is ever lost or comes out of nowhere, nobody touches what is not his, nothing stands where it may not stand, and no message tells a secret
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
	local Bus, Forge, Profiles, Stock, Fake = require(Server.Bus), require(Server.Forge), require(Server.Profiles), require(Server.Stock), require(script.Parent.Fake)
	local WAITS, POOR, BUSY = "It waits for the auction.", "Not enough coins!", "Some of your coins are busy. Try again in a moment!"
	local NAN, WRONG = 0 / 0, { -1, 0.5, 0 / 0, 1 / 0, -1 / 0, 1e12 + 1, "5", true, {} } -- never coins
	local dice = Random.new(1)

	-- "leaving" runs backwards: whoever starts before Stock hears it after Stock
	local leaving = {}
	Bus.on("leaving", function(player) if leaving.afterStock then leaving.afterStock(player) end end)
	Stock.start()
	Profiles.start()
	Bus.on("leaving", function(player) if leaving.beforeStock then leaving.beforeStock(player) end end)

	local events, money = {}, {} -- what the Bus said about things and about coins
	for _, name in { "stock", "price", "claimed" } do
		Bus.on(name, function(player, item, a, b) table.insert(events, { name = name, player = player.Name, uid = item.uid, a = a, b = b }) end)
	end
	Bus.on("coins", function(player, by, why) table.insert(money, { player.Name, by, why }) end)
	local function quiet() table.clear(events); table.clear(money); table.clear(Net.log) end

	---------------------------------------------------------------- people and things
	local function comes(name, shop)
		local player = Fake.player(name)
		Profiles.enter(player)
		Profiles.get(player).shop = shop or 1
		return player
	end
	local function again(player) -- he leaves and comes back
		local data = Profiles.get(player)
		Profiles.leave(player)
		Profiles.enter(player, data) -- the real Profiles looks into its store, the stand-in takes this
	end
	local function make(o, more) -- a real Boltbot without a scratch, and what else you want
		local q = { id = "boltbot", fake = false, wear = false }
		for k, v in o or {} do q[k] = v end
		local item = Forge.make(dice, q)
		for k, v in more or {} do item[k] = v end
		return item
	end
	local function give(player, o, more) return Stock.add(player, make(o, more)) end
	local function fill(player, places) -- something on all of these places
		for i = 1, places do Stock.move(player, give(player).uid, i) end
	end
	local function count(player) local n = 0; for _ in Stock.items(player) do n += 1 end return n end
	local function copy(v)
		if type(v) ~= "table" then return v end
		local out = {}
		for k, x in v do out[k] = copy(x) end
		return out
	end

	---------------------------------------------------------------- wishes
	local WISHES = { shelve = {}, unshelve = {}, price = { price = 100 }, sticker = { mark = "FAKE" }, scrap = {}, claim = { what = "count" } }
	local function ask(name, player, uid, more)
		local data = table.clone(WISHES[name])
		data.uid = uid
		for k, v in more or {} do data[k] = v end
		return Net.call(name, player, data)
	end
	local function yes(name, player, item, more, answer) t.equal({ ask(name, player, item.uid, more) }, { true, answer }, name) end
	local function no(reason, name, player, uid, more) -- a "no" changes nothing at all, for nobody
		local before = {}
		for p, data in Profiles.all() do before[p.Name] = copy(data) end
		quiet()
		t.equal({ ask(name, player, uid, more) }, { false, reason }, name)
		for p, data in Profiles.all() do t.equal(data, before[p.Name], name .. " said no and changed something") end
		t.equal({ #events, #money, #Net.log }, { 0, 0, 0 }, name .. " said no and told it somebody")
	end

	---------------------------------------------------------------- coins
	t.test("a new player", function()
		local ann = comes("Ann")
		t.equal({ Stock.all(ann), Stock.coins(ann), Stock.free(ann), Stock.slot(ann), count(ann) }, { 300, 300, 8, 1, 0 })
		local hello = Bus.helloFor(ann)
		t.equal(hello.me.coins, 300); t.equal(hello.items, {})
	end)
	t.test("coins: a wrong number is an error, and nothing has happened", function()
		local p = comes("Wrong")
		t.ok(Stock.hold(p, "bid", 100))
		quiet()
		for _, n in WRONG do
			for _, name in { "earn", "pay", "fine" } do t.throws(function() Stock[name](p, n, "gift") end, name .. " " .. tostring(n)) end
			t.throws(function() Stock.hold(p, "bid", n) end, "hold " .. tostring(n))
		end
		for _, name in { "earn", "pay", "fine" } do t.throws(function() Stock[name](p) end, name .. " without a number") end
		t.throws(function() Stock.hold(p, nil, 5) end); t.throws(function() Stock.hold(p, 7, 5) end); t.throws(function() Stock.hold(p, nil, nil) end)
		t.equal({ Stock.all(p), Stock.coins(p), Stock.held(p, "bid"), #Net.log, #money }, { 300, 200, 100, 0, 0 })
	end)
	t.test("coins: earn, pay and fine", function()
		local p = comes("Coins")
		quiet()
		t.no(Stock.pay(p, 301, "tool")); t.equal(Stock.all(p), 300)
		t.equal(Stock.pay(p, 300, "tool"), true); t.equal(Stock.all(p), 0)
		t.no(Stock.pay(p, 1)); t.equal(Stock.pay(p, 0), true); t.equal(Stock.fine(p, 50), 0)
		Stock.earn(p, 80, "shopper"); t.equal(Stock.fine(p, 30, "refund"), 30); t.equal(Stock.fine(p, 1e12, "refund"), 50); t.equal(Stock.all(p), 0)
		Stock.earn(p, 0); Stock.earn(p, 1e12); t.ok(Stock.pay(p, 1e12)); t.equal(Stock.all(p), 0)
		local seen = {}
		for i, me in Fake.sent(Net, p, "me") do seen[i] = me.coins end
		t.equal(seen, { 0, 80, 50, 0, 1e12, 0 }, "his screens hear every change and nothing else")
		t.equal(money, { { "Coins", -300, "tool" }, { "Coins", 80, "shopper" }, { "Coins", -30, "refund" }, { "Coins", -50, "refund" }, { "Coins", 1e12 }, { "Coins", -1e12 } }, "and so does the Bus")
	end)
	t.test("coins: what is held is his, but he cannot spend it", function()
		local p = comes("Hold")
		quiet()
		t.equal(Stock.hold(p, "auction", 200), true); t.equal({ Stock.all(p), Stock.coins(p), Stock.held(p, "auction"), Stock.held(p, "back x") }, { 300, 100, 200, nil })
		t.equal(Bus.helloFor(p).me.coins, 300, "he sees all of them")
		t.no(Stock.pay(p, 101)); t.equal(Stock.fine(p, 300), 100); t.equal({ Stock.all(p), Stock.coins(p) }, { 200, 0 })
		t.no(Stock.hold(p, "back x", 1)); t.ok(Stock.hold(p, "back x", 0)); t.no(Stock.hold(p, "auction", 201)); t.equal(Stock.held(p, "auction"), 200, "a no keeps the old amount")
		t.ok(Stock.hold(p, "auction", 200)); t.ok(Stock.hold(p, "auction", 150)); t.ok(Stock.hold(p, "back x", 50)); t.no(Stock.hold(p, "auction", 151)); t.equal(Stock.coins(p), 0)
		t.ok(Stock.hold(p, "auction", nil)); t.ok(Stock.hold(p, "auction", nil)); t.ok(Stock.hold(p, "never", nil)); t.equal({ Stock.coins(p), Stock.held(p, "auction") }, { 150, nil })
		t.equal({ #Fake.sent(Net, p, "me"), #money }, { 1, 1 }, "holding changes nothing on his screens, only the fine did")
	end)
	t.test("coins: why he cannot pay", function()
		local p = comes("Why")
		t.equal(Stock.why(p, 301), POOR)
		Stock.hold(p, "auction", 200)
		t.equal(Stock.why(p, 300), BUSY); t.equal(Stock.why(p, 101), BUSY); t.equal(Stock.why(p, 301), POOR)
	end)
	t.test("coins: some thousand random steps against a simple model", function()
		local rng, people, KEYS = Random.new(2026), {}, { "auction", "back x1", "sale" }
		for i = 1, 3 do people[i] = { player = comes("Model" .. i), coins = 300, held = {} } end
		local tried, worked = 0, 0
		for i = 1, 6000 do
			t.breathe()
			quiet()
			local q, key, what = people[rng:NextInteger(1, 3)], KEYS[rng:NextInteger(1, 3)], rng:NextInteger(1, 100)
			local p, free, before = q.player, q.coins, q.coins
			for _, n in q.held do free -= n end
			local n = Rules.one(rng, { 0, 1, free, free + 1, q.coins, q.coins + 1, rng:NextInteger(0, 400), 1e12 })
			local good, got = true, true
			if what <= 25 then n = math.min(n, 5000); Stock.earn(p, n, "shopper"); q.coins += n
			elseif what <= 45 then
				good, got = n <= free, Stock.pay(p, n, "customer")
				if good then q.coins -= n end
			elseif what <= 60 then good, got = math.min(n, free), Stock.fine(p, n, "refund"); q.coins -= good
			elseif what <= 85 then
				good, got = n <= free + (q.held[key] or 0), Stock.hold(p, key, n)
				if good then q.held[key] = n end
			elseif what <= 98 then q.held[key] = nil; got = Stock.hold(p, key, nil)
			else q.held = {}; again(p) end
			t.equal(got, good, "step " .. i)
			tried += 1; worked += got ~= false and 1 or 0
			free = q.coins
			for _, k in KEYS do t.equal(Stock.held(p, k), q.held[k], "step " .. i); free -= q.held[k] or 0 end
			t.equal({ Stock.all(p), Stock.coins(p) }, { q.coins, free }, "step " .. i); t.ok(free >= 0)
			if what <= 98 then
				t.equal(Fake.sent(Net, p), q.coins ~= before and { { "me", { coins = q.coins } } } or {}, "step " .. i)
				t.equal(money, q.coins ~= before and { { p.Name, q.coins - before, what <= 25 and "shopper" or what <= 45 and "customer" or "refund" } } or {}, "step " .. i)
			end
		end
		t.ok(worked > tried * 0.5 and worked < tried * 0.95, "the steps are no good test")
	end)

	---------------------------------------------------------------- things
	t.test("add: always finds a place, tells it, and nobody ever has the same thing twice", function()
		local p, other = comes("Add"), comes("Other")
		quiet()
		local item = make({}, { at = 3, price = 80, paid = 60, from = "customer" })
		t.equal(Stock.add(p, item), item); t.equal({ item.at, item.price, Stock.get(p, item.uid) == item }, { "back", nil, true })
		t.equal(events, { { name = "stock", player = "Add", uid = item.uid, b = "back" } })
		t.equal(Fake.sent(Net, p), { { "item", Stock.view(item) } }); t.equal(Fake.sent(Net, other), {})
		quiet()
		local twin = copy(item)
		t.throws(function() Stock.add(p, item) end, "the same"); t.throws(function() Stock.add(p, twin) end, "a copy"); t.throws(function() Stock.add(other, twin) end, "somebody else has it")
		t.throws(function() Stock.add(p, make({}, { uid = "" })) end); t.throws(function() Stock.add(p, make({}, { uid = 5 })) end)
		local nameless = make(); nameless.uid = nil
		t.throws(function() Stock.add(p, nameless) end)
		t.throws(function() Stock.add(p, make({}, { id = "nonsense" })) end)
		t.equal({ count(p), count(other), #events, #Net.log }, { 1, 0, 0, 0 })
		for _ = 1, 10 do give(p) end
		t.equal({ count(p), Stock.free(p) }, { 11, 0 })
		t.equal(Stock.remove(p, item.uid), item); Stock.add(other, item); t.equal(Stock.get(other, item.uid), item) -- sold to somebody else
	end)
	t.test("remove", function()
		local p = comes("Remove")
		local item = give(p)
		t.ok(Stock.move(p, item.uid, 2, 100))
		quiet()
		t.equal(Stock.remove(p, item.uid), item); t.equal({ item.at, item.price, Stock.get(p, item.uid) }, { 2, 100, nil })
		t.equal(events, { { name = "stock", player = "Remove", uid = item.uid, a = 2 } }); t.equal(Fake.sent(Net, p), { { "gone", { uid = item.uid } } })
		t.equal(Stock.remove(p, item.uid), nil); t.equal(Stock.remove(p, "nonsense"), nil); t.equal(Stock.remove(p, nil), nil); t.equal(#events, 1)
	end)
	t.test("touch: only his own things", function()
		local p, other = comes("Touch"), comes("Stranger")
		local item = give(p)
		quiet()
		item.fooled = 3; Stock.touch(p, item); t.equal(Fake.sent(Net, p, "item")[1].fooled, 3)
		t.throws(function() Stock.touch(other, item) end); t.throws(function() Stock.touch(p, copy(item)) end); t.throws(function() Stock.touch(p, make()) end)
		t.equal(#Net.log, 1)
	end)
	t.test("move: what may stand where", function()
		local small, big = comes("Small"), comes("Big", 2)
		local item = give(small)
		for _, to in { 0, 5, 8, 100, 101, 102, -1, 1.5, 1e12, NAN, 1 / 0, -1 / 0 } do t.equal({ Stock.move(small, item.uid, to) }, { false, "unknown" }, tostring(to)) end
		for _, to in { "front", "", "1", true, {} } do t.throws(function() Stock.move(small, item.uid, to) end, tostring(to)) end
		t.throws(function() Stock.move(small, item.uid) end); t.throws(function() Stock.move(small, "nonsense", "front") end)
		for _, n in WRONG do t.throws(function() Stock.move(small, item.uid, 1, n) end, "price " .. tostring(n)) end
		t.equal({ item.at, item.price }, { "back", nil })
		t.equal({ Stock.move(small, "nonsense", 1) }, { false, "gone" }); t.equal({ Stock.move(big, item.uid, 1) }, { false, "gone" })
		item = give(big)
		for _, to in { 1, 8, 101, 102, "back", "auction", "back" } do t.equal({ Stock.move(big, item.uid, to) }, { true }); t.equal(item.at, to) end
		for _, to in { 0, 9, 100, 103, 201 } do t.equal({ Stock.move(big, item.uid, to) }, { false, "unknown" }) end
		local trophy, fake = give(big, { fake = true }, { trophy = true, state = "fake" }), give(big, { fake = true }, { state = "fake" })
		t.no(Stock.move(big, trophy.uid, 1)); t.no(Stock.move(big, trophy.uid, "auction")); t.ok(Stock.move(big, trophy.uid, 101)); t.equal(trophy.price, nil)
		t.no(Stock.move(big, fake.uid, 1)); t.ok(Stock.move(big, fake.uid, "auction")); t.equal({ Stock.move(big, fake.uid, 102) }, { false, WAITS })
		t.ok(Stock.move(big, fake.uid, "back")); t.ok(Stock.move(big, fake.uid, 102))
		t.equal({ Stock.move(big, item.uid, 102) }, { false, "There is something already!" }); t.equal({ item.at, fake.at }, { "back", 102 })
		local odd = give(big, { odd = "count" }, { state = "odd" })
		t.equal({ Stock.move(big, odd.uid, "auction") }, { false, "Too precious for the auction. Put it on your shelf!" }); t.ok(Stock.move(big, odd.uid, 1)); t.equal(odd.price, 2000)
	end)
	t.test("move: the price, and what the others hear", function()
		local p = comes("Mover", 2)
		local item = give(p, { wear = "scratched" })
		local worth = Rules.worth(item)
		quiet()
		t.ok(Stock.move(p, item.uid, 3)); t.equal(item.price, worth, "the normal price")
		t.ok(Stock.move(p, item.uid, 3)); t.ok(Stock.move(p, item.uid, 3, worth)); t.equal(#events, 1, "it stands there already")
		t.ok(Stock.move(p, item.uid, 3, worth + 5)); t.ok(Stock.move(p, item.uid, 4)); t.equal(item.price, worth + 5, "it keeps its price on the shelf")
		t.ok(Stock.move(p, item.uid, 101, 100)); t.equal(item.price, nil, "nothing on a stand is for sale")
		t.ok(Stock.move(p, item.uid, 1, worth - 5)); t.equal(item.price, worth - 5); t.ok(Stock.move(p, item.uid, "auction", 90)); t.equal(item.price, nil)
		local told = {}
		for i, e in events do told[i] = e.name == "price" and "price" or { e.a, e.b } end
		t.equal(told, { { "back", 3 }, "price", { 3, 4 }, { 4, 101 }, { 101, 1 }, { 1, "auction" } })
		t.equal(#Fake.sent(Net, p, "item"), 6)
	end)
	t.test("free places: what waits for the auction still needs its place", function()
		local p = comes("Places")
		local list = {}
		for i = 1, 8 do list[i] = give(p) end
		t.equal(Stock.free(p), 0)
		Stock.move(p, list[1].uid, "auction"); t.equal(Stock.free(p), 0)
		Stock.move(p, list[2].uid, 1); t.equal(Stock.free(p), 1)
		Stock.move(p, list[1].uid, "back"); t.equal(Stock.free(p), 1); give(p); give(p); t.equal(Stock.free(p), 0)
		Profiles.get(p).shop = 2; t.equal({ Stock.free(p), Stock.slot(p) }, { 7, 2 })
	end)

	---------------------------------------------------------------- the wishes
	t.test("wishes: only for his own things, and only when he is here", function()
		local p, other, nobody = comes("Mine"), comes("Yours"), Fake.player("Nobody")
		local own, foreign = give(p), give(other)
		Stock.move(p, own.uid, 1); Stock.move(other, foreign.uid, 1)
		for name in WISHES do
			no("gone", name, p, foreign.uid); no("gone", name, p, "nonsense"); no("gone", name, p, "")
			no("loading", name, nobody, own.uid)
			no("bad data", name, p, nil)
		end
		no("unknown", "sticker", p, own.uid, { mark = "nonsense" }) -- and his own thing is still there
	end)
	t.test("wishes: what waits for the auction is locked", function()
		local p = comes("Locked", 2)
		local item = give(p)
		t.ok(Stock.move(p, item.uid, "auction"))
		for name in WISHES do if name ~= "sticker" then no(WAITS, name, p, item.uid) end end
		no(WAITS, "shelve", p, item.uid, { slot = 101 }); no(WAITS, "claim", p, item.uid, { what = "nonsense" })
		yes("sticker", p, item); t.equal({ item.at, item.sticker }, { "auction", "FAKE" })
	end)
	t.test("shelve", function()
		local p = comes("Shelf")
		local a, b, c = give(p), give(p), give(p)
		yes("shelve", p, a); t.equal({ a.at, a.price }, { 1, 100 }); yes("shelve", p, b, { price = 125 }); t.equal({ b.at, b.price }, { 2, 125 })
		for price, real in { [0] = 50, [1] = 50, [1e12] = 140 } do yes("shelve", p, c, { price = price }); t.equal(c.price, real); yes("unshelve", p, c) end
		yes("shelve", p, b); t.equal({ b.at, b.price }, { 2, 125 }, "pressed twice"); yes("shelve", p, b, { price = 80 }); t.equal({ b.at, b.price }, { 2, 80 })
		no("There is something already!", "shelve", p, c.uid, { slot = 2 }); no("There is something already!", "shelve", p, a.uid, { slot = 2 })
		for _, slot in { 0, 5, 100, 101, 1e12 } do no("unknown", "shelve", p, c.uid, { slot = slot }) end
		yes("shelve", p, a, { slot = 4 }); yes("shelve", p, c); t.equal({ a.at, c.at }, { 4, 1 }, "the first empty place")
		yes("shelve", p, give(p)); local late = give(p); no("Your shelf is full!", "shelve", p, late.uid); no("There is something already!", "shelve", p, late.uid, { slot = 3 })
		yes("shelve", p, c); t.equal(c.at, 1, "a full shelf does not matter to what stands there")
	end)
	t.test("shelve: the stands of the bigger shop", function()
		local p = comes("Stands", 2)
		local a, trophy, fake = give(p), give(p, { fake = true }, { trophy = true, state = "fake", fooled = 4 }), give(p, { fake = true }, { state = "fake" })
		no("A trophy can only go on a show stand!", "shelve", p, trophy.uid); no("A trophy can only go on a show stand!", "shelve", p, trophy.uid, { slot = 3 })
		no("A proven fake cannot go on the shelf!", "shelve", p, fake.uid); no("A proven fake cannot go on the shelf!", "shelve", p, fake.uid, { slot = 8, price = 5 })
		yes("shelve", p, trophy, { slot = 101, price = 50 }); t.equal({ trophy.at, trophy.price }, { 101, nil })
		no("There is something already!", "shelve", p, fake.uid, { slot = 101 }); no("There is something already!", "shelve", p, a.uid, { slot = 101 })
		yes("shelve", p, fake, { slot = 102 }); yes("shelve", p, a); yes("unshelve", p, fake)
		for _, item in { trophy, fake } do yes("sticker", p, item, { mark = "FAKE" }); no("It is not on your shelf!", "price", p, item.uid); no("again", "claim", p, item.uid) end
		yes("unshelve", p, trophy); yes("unshelve", p, trophy); t.equal(trophy.at, "back"); yes("shelve", p, trophy, { slot = 101 })
		yes("shelve", p, a, { slot = 102 }); t.equal({ a.at, a.price }, { 102, nil }); yes("shelve", p, a); t.equal({ a.at, a.price }, { 1, 100 }, "from the stand to the shelf")
		no("unknown", "shelve", p, a.uid, { slot = 103 }); no("unknown", "shelve", p, a.uid, { slot = 9 })
	end)
	t.test("unshelve", function()
		local p = comes("Back", 2)
		local a, b = give(p), give(p)
		yes("shelve", p, a); yes("shelve", p, b, { slot = 101 }); quiet()
		yes("unshelve", p, a); yes("unshelve", p, a); t.equal({ a.at, a.price, #events }, { "back", nil, 1 }, "twice is no mistake")
		yes("shelve", p, a)
		for _ = 1, 16 do give(p) end
		no("Your back room is full!", "unshelve", p, a.uid); no("Your back room is full!", "unshelve", p, b.uid)
		local waits = give(p); yes("unshelve", p, waits) -- it is there already
		t.ok(Stock.move(p, a.uid, "back")); t.equal(Stock.free(p), 0) -- what somebody brings back always finds a place
	end)
	t.test("price: only on the shelf, and only what the window can show", function()
		local p = comes("Price")
		local item = give(p)
		no("It is not on your shelf!", "price", p, item.uid)
		yes("shelve", p, item); quiet()
		yes("price", p, item, { price = 0 }); t.equal(item.price, 50); yes("price", p, item, { price = 1 }); t.equal(item.price, 50); yes("price", p, item, { price = 1e12 }); t.equal(item.price, 140)
		yes("price", p, item, { price = 101 }); t.equal(item.price, 100); yes("price", p, item, { price = 100 })
		t.equal(#events, 3); t.equal(events[3], { name = "price", player = "Price", uid = item.uid }); t.equal(#Fake.sent(Net, p, "item"), 3)
		for _, price in { -1, 0.5, NAN, "80", 1e13 } do no("bad data", "price", p, item.uid, { price = price }) end
		Profiles.get(p).shop = 2; yes("shelve", p, item, { slot = 101 }); no("It is not on your shelf!", "price", p, item.uid)
	end)
	t.test("price: the same limits as in the item window, and every step of its + and - is taken as it is", function()
		local p = comes("Limits")
		local item = give(p)
		Stock.move(p, item.uid, 1)
		local steps, normal = 0, table.clone(Config.PRICE)
		for _, limit in { { normal.least, normal.most }, { 0.61, 1.33 } } do -- also when somebody changes the numbers in Config
			Config.PRICE.least, Config.PRICE.most = limit[1], limit[2]
			for _, id in { "boltbot", "aibark", "grimjaw", "goldenboltbot", "machinoman" } do
				for _, state in { "nobody knows", "odd" } do
					for k = 0.72, 1, 0.01 do
						item.id, item.state, item.wear = id, state == "odd" and "odd" or nil, { kind = "scratched", k = k }
						local least, most = Rules.worth(item) * limit[1], Rules.worth(item) * limit[2]
						local low, high = Rules.round(least), Rules.round(most) -- as ItemScreen counts it
						if low < least then low += Rules.step(low) end
						if high > most then high -= Rules.step(high) end
						yes("price", p, item, { price = 0 }); t.equal(item.price, low); yes("price", p, item, { price = 1e12 }); t.equal(item.price, high)
						t.ok(low >= least and high <= most and low < high)
						for _, choice in Config.PRICE.choices do local price = Rules.round(Rules.worth(item) * choice); yes("price", p, item, { price = price }); t.equal(item.price, price, "FAST, NORMAL, SLOW") end
						if k * 100 % 7 < 1 then
							local price = low
							while price < high do price = math.min(Rules.round(price + Rules.step(price)), high); yes("price", p, item, { price = price }); t.equal(item.price, price); steps += 1 end
						end
					end
					t.breathe()
				end
			end
		end
		Config.PRICE.least, Config.PRICE.most = normal.least, normal.most
		t.ok(steps > 500)
	end)
	t.test("sticker: only three words", function()
		local p = comes("Sticker")
		local item = give(p)
		for _, mark in { "REAL", "FAKE", "FAKE", "" } do yes("sticker", p, item, { mark = mark }); t.equal(Stock.view(item).sticker, mark ~= "" and mark or nil) end
		yes("sticker", p, item, { mark = "REAL" })
		for _, mark in { "real", "fake", "ODD", "nonsense" } do no("unknown", "sticker", p, item.uid, { mark = mark }) end
		t.equal(item.sticker, "REAL")
	end)
	t.test("scrap: 5% for everything, and only once", function()
		local p = comes("Scrap", 2)
		for id, coins in { boltbot = 5, aibark = 20, grimjaw = 75, goldenboltbot = 300, machinoman = 1000 } do
			for _, o in { {}, { fake = true, tier = "Good" }, { odd = "count" }, { wear = "dirty" } } do
				o.id = id
				local item, before = give(p, o), Stock.all(p)
				yes("scrap", p, item); t.equal(Stock.all(p) - before, coins); no("gone", "scrap", p, item.uid)
			end
		end
		local item, trophy = give(p), give(p, { fake = true }, { trophy = true, state = "fake" })
		yes("shelve", p, item); yes("shelve", p, trophy, { slot = 102 }); quiet()
		yes("scrap", p, item); yes("scrap", p, trophy)
		t.equal(events, { { name = "stock", player = "Scrap", uid = item.uid, a = 1 }, { name = "stock", player = "Scrap", uid = trophy.uid, a = 102 } }); t.equal(count(p), 0)
		t.equal(Fake.sent(Net, p, "gone"), { { uid = item.uid }, { uid = trophy.uid } }); t.equal(money, { { "Scrap", 5, "scrap" }, { "Scrap", 5, "scrap" } })
	end)

	---------------------------------------------------------------- "This is a Factory Error!"
	t.test("claim: right", function()
		local p = comes("Odd")
		local item = give(p, { odd = "label" })
		yes("shelve", p, item, { price = 80 }); quiet()
		yes("claim", p, item, { what = "label" }, "odd")
		t.equal({ item.state, item.claimed, item.at, item.price }, { "odd", true, 1, 2000 }, "nobody gets the treasure for the old price")
		t.equal(events, { { name = "price", player = "Odd", uid = item.uid }, { name = "claimed", player = "Odd", uid = item.uid, a = "odd" } })
		t.equal({ Stock.all(p), #money }, { 300, 0 }, "who is right pays nothing")
		local view = Stock.view(item)
		t.equal({ view.state, view.worth, view.claimed, view.flaws }, { "odd", 2000, true, { label = Catalog.items.boltbot.label[2] } })
		no("again", "claim", p, item.uid, { what = "label" })
	end)
	t.test("claim: it is a fake", function()
		local p = comes("Trick")
		local item = give(p, { fake = true, tier = "Decent", seen = { "count", "color" } })
		yes("shelve", p, item)
		for _ = 1, 9 do give(p) end -- the back room is full
		quiet()
		yes("claim", p, item, { what = "color" }, "fake")
		t.equal({ item.state, item.claimed, item.at, item.price }, { "fake", true, "back", nil }, "a proven fake is not for sale any more")
		t.equal(events, { { name = "stock", player = "Trick", uid = item.uid, a = 1, b = "back" }, { name = "claimed", player = "Trick", uid = item.uid, a = "fake" } })
		t.equal(money, { { "Trick", -10, "expert" } })
		t.equal(Stock.view(item).flaws, Forge.flaws(item)); t.ok(next(Stock.view(item).flaws))
		no("again", "claim", p, item.uid, { what = "count" })
		Profiles.get(p).shop = 2
		local shown = give(p, { fake = true, tier = "Good", seen = { "count" } })
		yes("shelve", p, shown, { slot = 101 }); yes("claim", p, shown, {}, "fake"); t.equal({ shown.state, shown.at }, { "fake", 101 }, "it is not for sale there, so it may stay")
	end)
	t.test("claim: nothing is wrong there, and the one try is over", function()
		local p = comes("Fine", 2)
		for _, o in { {}, { odd = "label" }, { fake = true, tier = "Good", seen = { "seams" } } } do
			local item = give(p, o)
			yes("shelve", p, item, { slot = 101 }); quiet()
			yes("claim", p, item, { what = "count" }, "fine")
			t.equal({ item.state, item.claimed, item.at }, { nil, true, 101 }); t.equal(money, { { "Fine", -10, "expert" } })
			t.equal(events, { { name = "claimed", player = "Fine", uid = item.uid, a = "fine" } })
			t.equal(Stock.view(item).flaws, nil)
			for _, what in Config.SEEN do no("again", "claim", p, item.uid, { what = what }) end
			yes("scrap", p, item)
		end
	end)
	t.test("claim: the expert takes 10% of V, or what there is", function()
		local p = comes("Expert")
		Stock.earn(p, 5000)
		for id, fee in { boltbot = 10, aibark = 40, grimjaw = 150, goldenboltbot = 600, machinoman = 2000 } do
			for _, o in { { wear = "dirty" }, { fake = true, tier = "Lazy", seen = { "count", "color", "label" } } } do
				o.id = id
				local item, before = give(p, o), Stock.all(p)
				t.ok(ask("claim", p, item.uid)); t.equal(before - Stock.all(p), fee, id)
			end
			Stock.earn(p, fee * 2)
		end
		Stock.pay(p, Stock.all(p)); Stock.earn(p, 25); Stock.hold(p, "auction", 21)
		yes("claim", p, give(p), {}, "fine"); t.equal({ Stock.all(p), Stock.coins(p) }, { 21, 0 }, "never what is held")
		yes("claim", p, give(p), {}, "fine"); t.equal(Stock.all(p), 21)
		yes("claim", p, give(p, { odd = "count" }), {}, "odd"); t.equal(Stock.all(p), 21, "nobody is too poor to be right")
	end)
	t.test("claim: a strange word does not use up the try", function()
		local p = comes("Words")
		local item = give(p, { fake = true, tier = "Lazy", eyes = true })
		for _, what in { "tier", "eyes", "weight", "uv", "serial", "worn", "Count", "odd", "" } do no("unknown", "claim", p, item.uid, { what = what }) end
		yes("claim", p, item, { what = "count" }, "fake")
		local known = give(p, {}, { state = "real" })
		yes("claim", p, known, {}, "fine"); t.equal(known.state, "real", "what is proven stays")
		for _, state in { "fake", "odd" } do no("again", "claim", p, give(p, {}, { state = state }).uid) end
	end)

	---------------------------------------------------------------- secrets
	local FIELDS = {}
	for _, key in { "uid", "id", "at", "price", "paid", "from", "sticker", "state", "worth", "wear", "tests", "flaws", "trophy", "fooled", "claimed", "ran" } do FIELDS[key] = true end
	t.test("view: real, fake and Factory Error look the same until something is proven", function()
		for _, id in Catalog.launch do
			t.breathe()
			local view = Stock.view(make({ id = id }, { uid = "x", paid = 60, from = "stall", tested = {} }))
			for _, o in { { fake = true, tier = "Lazy" }, { fake = true, tier = "Decent" }, { fake = true, tier = "Good" }, { fake = true, tier = "Perfect" }, { odd = "seams" } } do
				o.id = id
				t.equal(Stock.view(make(o, { uid = "x", paid = 60, from = "stall", tested = {}, bonus = true, ran = "server" })), view, id)
			end
		end
	end)
	t.test("view: only what he may know, and only what he has measured", function()
		local rng = Random.new(5)
		for i = 1, 1500 do
			t.breathe()
			local item = Forge.make(rng, { wear = Rules.one(rng, { "scratched", "dirty", false }) })
			if not item.fake and rng:NextNumber() < 0.3 then item.odd = Rules.one(rng, Config.SEEN) end
			if rng:NextNumber() < 0.5 then item.state = item.fake and "fake" or item.odd and "odd" or "real" end
			item.tested = {}
			for _, what in Config.HIDDEN do if rng:NextNumber() < 0.4 then item.tested[what] = true end end
			item.ran, item.bonus, item.trophy, item.fooled, item.claimed = "server", true, item.state == "fake" or nil, i, i % 2 == 0 or nil
			local view = Stock.view(item)
			t.equal(Fake.secret(view), nil)
			for key in view do t.ok(FIELDS[key], key) end
			t.equal(view.wear, item.wear and { kind = item.wear.kind }); t.equal(view.worth, Rules.worth(item))
			for _, what in Config.HIDDEN do t.equal(view.tests[what], item.tested[what] and (Forge.read(item, what)) or nil, what) end
			t.equal(view.flaws, (item.state == "fake" or item.state == "odd") and Forge.flaws(item) or nil)
		end
		local old = make(); old.tested = nil
		t.equal(Stock.view(old).tests, {})
	end)
	t.test("view: was it on the stage of this server already?", function()
		for ran, is in { [game.JobId] = true, ["another server"] = false } do t.equal(Stock.view(make({}, { ran = ran })).ran or false, is, ran) end
		t.equal(Stock.view(make()).ran, nil)
	end)

	---------------------------------------------------------------- everything at once
	t.test("things: some thousand random steps against a simple model", function()
		local rng, people, owner = Random.new(77), { comes("Rob"), comes("Sue", 2) }, {} -- owner[uid] = player
		local coins = { [people[1]] = 300, [people[2]] = 300 }
		local screens, shelves = { [people[1]] = {}, [people[2]] = {} }, { [people[1]] = {}, [people[2]] = {} } -- what the messages and what the Bus tell about the things
		local PLACES = { "back", "back", "auction", 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 100, 101, 102, 103, 1.5 }
		local PRICES = { 0, 1, 60, 100, 390, 1e12 }
		local names, done, claims = { "shelve", "shelve", "unshelve", "price", "sticker", "scrap", "claim" }, {}, {}
		local function some(player) -- one of his things, or of the other one, or nonsense
			local list = { "nonsense" }
			for uid, who in owner do if who == player or rng:NextNumber() < 0.1 then table.insert(list, uid) end end
			table.sort(list) -- the same dice, the same test
			return Rules.one(rng, list)
		end
		for i = 1, 5000 do
			t.breathe()
			quiet()
			local p = people[rng:NextInteger(1, 2)]
			local uid, what = some(p), rng:NextNumber()
			local item = Stock.get(p, uid)
			local ok = true
			if what < 0.15 and count(p) < 24 then
				local new = Forge.make(rng, {})
				if not new.fake and rng:NextNumber() < 0.3 then new.odd = Rules.one(rng, Config.SEEN) end
				if new.fake and rng:NextNumber() < 0.2 then new.state, new.trophy = "fake", rng:NextNumber() < 0.5 or nil end
				Stock.add(p, new); owner[new.uid] = p
			elseif what < 0.18 then
				t.equal(Stock.remove(p, uid) ~= nil, item ~= nil)
				if item then owner[uid] = nil end
			elseif what < 0.45 then ok = Stock.move(p, uid, Rules.one(rng, PLACES), rng:NextNumber() < 0.5 and Rules.one(rng, PRICES) or nil)
			elseif what < 0.55 then -- the auction shows the truth: the thing goes away and comes back proven
				if item and item.at == "auction" then
					Stock.remove(p, uid)
					item.state, item.trophy = item.fake and "fake" or item.odd and "odd" or "real", item.fake and true or nil
					Stock.add(p, item)
				end
			else
				local name = Rules.one(rng, names)
				local data = {
					slot = rng:NextNumber() < 0.5 and Rules.one(rng, { 0, 1, 2, 3, 4, 5, 8, 9, 100, 101, 102, 103 }) or nil,
					price = (name == "price" or rng:NextNumber() < 0.5) and Rules.one(rng, PRICES) or nil,
					mark = Rules.one(rng, { "REAL", "FAKE", "", "nonsense" }), what = Rules.one(rng, { "count", "color", "label", "seams", "tier" }),
				}
				local answer
				ok, answer = ask(name, p, uid, data)
				if ok then done[name] = (done[name] or 0) + 1 end
				if ok and name == "claim" then
					claims[answer] = (claims[answer] or 0) + 1
					if answer ~= "odd" then coins[p] -= math.min(Rules.price(item.id) * 0.1, coins[p]) end
				elseif ok and name == "scrap" then coins[p] += Rules.price(item.id) * 0.05; owner[uid] = nil end
			end
			if not ok then t.equal({ #events, #money, #Net.log }, { 0, 0, 0 }, "a no tells nobody anything, step " .. i) end

			-- what the screens and the shelves know now
			for _, m in Net.log do
				local who, name, data = m[1], m[2], m[3]
				t.equal(Fake.secret(data), nil)
				if name == "item" then screens[who][data.uid] = data elseif name == "gone" then screens[who][data.uid] = nil end
			end
			for _, e in events do
				if e.name == "stock" then
					local mine = shelves[e.player == "Rob" and people[1] or people[2]]
					t.equal(mine[e.uid], e.a, "it was somewhere else, step " .. i); mine[e.uid] = e.b
				end
			end
			-- what must always be true
			local all = 0
			for _, who in people do
				local places, waiting, shop = {}, 0, Config.SHOP[Profiles.get(who).shop]
				for id, x in Stock.items(who) do
					all += 1
					t.equal({ x.uid, owner[id] == who }, { id, true }); t.equal(shelves[who][id], x.at)
					if who == p then t.equal(screens[who][id], Stock.view(x), "his screens show something else, step " .. i) end
					if type(x.at) == "number" then
						t.no(places[x.at], "two things on one place, step " .. i); places[x.at] = true
						if x.at < Config.STAND then
							t.ok(x.at >= 1 and x.at <= shop.slots and not x.trophy and x.state ~= "fake", "it may not stand there, step " .. i)
							t.ok(x.price == Rules.round(x.price) and x.price >= Rules.worth(x) * 0.5 and x.price <= Rules.worth(x) * 1.4, "a strange price, step " .. i)
						else t.ok(x.at <= Config.STAND + shop.stands) end
					else t.ok(x.at == "back" or x.at == "auction" and not x.trophy and x.state ~= "odd"); waiting += 1 end
					if type(x.at) ~= "number" or x.at > Config.STAND then t.equal(x.price, nil) end
				end
				t.equal(Stock.free(who), math.max(shop.back - waiting, 0))
				local slot = Stock.slot(who)
				for k = 1, slot and slot - 1 or shop.slots do t.ok(places[k], "there was an empty place before") end
				if slot then t.no(places[slot]) end
				t.equal(Stock.all(who), coins[who])
			end
			for _ in owner do all -= 1 end
			t.equal(all, 0, "a thing is lost or came out of nowhere, step " .. i)
		end
		for _, who in people do -- a new device sees the same as the one that has listened all the time
			t.equal(Bus.helloFor(who).items, screens[who])
		end
		for _, name in names do t.ok((done[name] or 0) > 20, "too few good " .. name) end
		for _, answer in { "odd", "fake", "fine" } do t.ok((claims[answer] or 0) > 5, "too few " .. answer) end
	end)

	---------------------------------------------------------------- who is not here
	t.test("somebody leaves: whoever is called first, nothing breaks and nothing is lost", function()
		local p = comes("Leaver")
		local a, b, seen = give(p), give(p), {}
		t.ok(Stock.move(p, a.uid, "auction")); t.ok(Stock.move(p, b.uid, 1)); t.ok(Stock.hold(p, "auction", 200)); t.ok(Stock.hold(p, "back x", 100)); t.equal(Stock.coins(p), 0)
		leaving.beforeStock = function() -- Shoppers and Auction clean up
			Stock.hold(p, "back x", nil); seen[1] = Stock.fine(p, 100, "refund")
			Stock.hold(p, "auction", nil); Stock.move(p, a.uid, "back"); Stock.earn(p, 7, "auction"); seen[2] = Stock.add(p, make())
		end
		leaving.afterStock = function() -- and somebody asks once more
			seen[3] = Stock.hold(p, "auction", nil); seen[4] = Stock.coins(p); seen[5] = Stock.pay(p, 7); seen[6] = Stock.move(p, a.uid, "back"); seen[7] = Stock.held(p, "auction") == nil
		end
		again(p)
		leaving.beforeStock, leaving.afterStock = nil, nil
		t.equal(seen, { 100, seen[2], true, 207, true, true, true })
		t.equal({ Stock.all(p), Stock.coins(p), count(p) }, { 200, 200, 3 }); t.equal({ Stock.get(p, a.uid).at, Stock.get(p, b.uid).at, Stock.get(p, b.uid).price }, { "back", 1, 100 })
	end)
	t.test("nothing is held any more when he comes back, even when nobody has cleaned up", function()
		local p = comes("Again")
		t.ok(Stock.hold(p, "auction", 300)); again(p); t.equal({ Stock.all(p), Stock.coins(p), Stock.held(p, "auction") }, { 300, 300, nil })
		t.ok(Stock.hold(p, "auction", 300)); Profiles.crash()
		p = comes("New"); t.ok(Stock.hold(p, "auction", 10))
	end)
	t.test("somebody who is not here has nothing, cannot pay and gets nothing", function()
		local nobody, gone = Fake.player("Never"), comes("Gone")
		local item = give(gone)
		Stock.hold(gone, "auction", 100)
		Profiles.leave(gone)
		quiet()
		for _, p in { nobody, gone } do
			t.equal({ Stock.all(p), Stock.coins(p), Stock.held(p, "auction"), Stock.free(p) }, { 0, 0, nil, 0 }); t.equal(Stock.slot(p), nil); t.equal(Stock.items(p), {}); t.equal(Stock.get(p, item.uid), nil)
			t.equal({ Stock.pay(p, 0), Stock.pay(p, 5), Stock.fine(p, 5), Stock.hold(p, "auction", nil), Stock.hold(p, "auction", 0), Stock.hold(p, "auction", 5) }, { false, false, 0, true, false, false })
			t.equal(Stock.remove(p, item.uid), nil); t.equal({ Stock.move(p, item.uid, "back") }, { false, "gone" }); t.equal(Stock.why(p, 5), POOR)
			t.throws(function() Stock.earn(p, 5, "refund") end, "these coins would be lost"); t.throws(function() Stock.add(p, make()) end, "this thing would be lost")
			t.throws(function() Stock.touch(p, item) end)
			t.equal(Stock.held(p, "auction"), nil)
		end
		t.equal({ #events, #Net.log }, { 0, 0 })
	end)
	t.equal(Bus.errors, 0)
end
