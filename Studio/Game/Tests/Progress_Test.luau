-- Progress: what every event gives, ranks and their gifts, the numbers, the goal in every stage of a game from the first two customers on, and the gift for somebody who has nothing left
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Catalog, Rules, Net = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Net)
	local Bus, Forge, Clock, Profiles, Stock, Progress, Fake = require(Server.Bus), require(Server.Forge), require(Server.Clock), require(Server.Profiles), require(Server.Stock), require(Server.Progress), require(script.Parent.Fake)
	local Icons = require(game:GetService("StarterPlayer").StarterPlayerScripts.Game.Icons)
	local TODAY = 20812 -- the UTC day
	local time = TODAY * 86400 + 40000
	Profiles.time = function() return time end
	Stock.start(); Progress.start(); Profiles.start()

	local events = {} -- what Progress and Stock have told the Bus
	Bus.on("rank", function(player, n) table.insert(events, { "rank", player.Name, n }) end)
	Bus.on("coins", function(player, by, why) table.insert(events, { "coins", player.Name, by, why }) end)
	local function quiet() -- forgets everything that was said until now, but first nothing in it may be a secret
		for _, q in Net.log do t.equal(Fake.secret(q[3]), nil, q[2]) end
		table.clear(events); table.clear(Net.log)
	end

	---------------------------------------------------------------- people, things and time
	local dice, clock = Random.new(3), Fake.clock(1000)
	local function go(seconds) clock:run(seconds or 1, Progress.step, t.breathe) end
	local function comes(name, change) -- somebody who has finished his lesson and his first two customers. change = { coins = 5 }: what is different in his saved game
		local player = Fake.player(name)
		Profiles.enter(player)
		local data = Profiles.learned(Profiles.get(player))
		for k, v in change or {} do data[k] = v end
		return player, data
	end
	local function leaves(player) local data = Profiles.get(player); Profiles.leave(player); return data end
	local function make(o, more) -- a real Boltbot without a scratch, and what else you want
		local q = { id = "boltbot", fake = false, wear = false }
		for k, v in o or {} do q[k] = v end
		local item = Forge.make(dice, q)
		for k, v in more or {} do item[k] = v end
		return item
	end
	local function give(player, o, more) return Stock.add(player, make(o, more)) end
	local function copy(v)
		if type(v) ~= "table" then return v end
		local out = {}
		for k, x in v do out[k] = copy(x) end
		return out
	end
	-- everything that is different after fn: { eye = 5, sold = 1, found = "boltbot" }
	local function difference(player, fn)
		local before = copy(Profiles.get(player))
		fn()
		local data, out = Profiles.get(player), {}
		for _, k in { "eye", "rep", "coins" } do if data[k] ~= before[k] then out[k] = data[k] - before[k] end end
		for k, n in data.stats do if n ~= before.stats[k] then out[k] = n - before.stats[k] end end
		for id in data.found do if not before.found[id] then out.found = (out.found or "") .. id end end
		return out
	end
	local ALL = { scale = true, book = true, lamp = true }
	local function says(player) -- the small messages on his screen
		local out = {}
		for i, toast in Fake.sent(Net, player, "toast") do out[i] = toast.text end
		return out
	end

	---------------------------------------------------------------- Eye Points, ranks, reputation
	t.test("a new player", function()
		local ann, data = comes("Ann")
		t.equal({ Progress.rank(ann), ann:GetAttribute("Rank"), data.stats.days }, { 1, 1, 1 })
		t.near(Progress.pull(ann), 0.98); t.near(Progress.rich(ann), 1.02); t.equal(Progress.fair(ann, "boltbot"), 1)
		local _, late = comes("Late", { eye = 900 }); t.equal(late.eye, 900)
	end)
	t.test("Eye Points only grow, and only by whole numbers", function()
		local p, data = comes("Eyes")
		quiet()
		local just = Config.RANKS[2].at - 1
		Progress.eye(p, 5); Progress.eye(p, 0); Progress.eye(p, just - 5)
		t.equal(data.eye, just); t.equal(Fake.sent(Net, p), { { "me", { eye = 5 } }, { "me", { eye = just } } }); t.equal(events, {})
		quiet()
		for _, n in { -1, 0.5, 0 / 0, 1 / 0, "5", {} } do t.throws(function() Progress.eye(p, n) end, tostring(n)) end
		t.throws(function() Progress.eye(p) end); t.equal({ data.eye, #Net.log }, { just, 0 })
	end)
	t.test("a new rank: number, gift, message and event, each one only once", function()
		local p, data = comes("Rank", { eye = Config.RANKS[2].at - 1 })
		quiet()
		Progress.eye(p, 1)
		t.equal({ Progress.rank(p), p:GetAttribute("Rank"), data.coins }, { 2, 2, 400 })
		t.equal(Fake.sent(Net, p, "rank"), { { n = 2, gift = 100 } }); t.equal(events, { { "coins", "Rank", 100, "rank" }, { "rank", "Rank", 2 } })
		Progress.eye(p, 1); Progress.eye(p, Config.RANKS[3].at - Config.RANKS[2].at - 2); t.equal(#Fake.sent(Net, p, "rank"), 1); t.equal(data.coins, 400)
	end)
	t.test("a new rank: from every rank to every other one, whoever jumps gets all gifts in one message", function()
		for from, a in Config.RANKS do
			for to = from + 1, #Config.RANKS do
				local p, data = comes("Jump", { eye = a.at })
				quiet()
				Progress.eye(p, Config.RANKS[to].at - a.at)
				local gifts = 0
				for i = from + 1, to do gifts += Config.RANKS[i].gift end
				t.equal({ data.coins, p:GetAttribute("Rank") }, { 300 + gifts, to }); t.equal(Fake.sent(Net, p, "rank"), { { n = to, gift = gifts } }); t.equal(#events, 2)
			end
		end
		local p, data = comes("Top", { eye = 5000 })
		Progress.eye(p, 1e6); t.equal({ Progress.rank(p), data.coins }, { 5, 300 }, "there is nothing above the last one")
	end)
	t.test("reputation stays between 0 and 100, and makes people come", function()
		local p, data = comes("Rep")
		quiet()
		Progress.rep(p, -30); Progress.rep(p, -30); Progress.rep(p, -1); Progress.rep(p, 0); t.equal(data.rep, 0)
		t.equal(Fake.sent(Net, p), { { "me", { rep = 10 } }, { "me", { rep = 0 } } }, "only when it has changed")
		t.near(Progress.pull(p), 0.8); t.near(Progress.rich(p), 0.7)
		Progress.rep(p, 50); t.near(Progress.pull(p), 1.025); t.near(Progress.rich(p), 1.1)
		Progress.rep(p, 1e9); t.equal(data.rep, 100); t.near(Progress.pull(p), 1.25); t.near(Progress.rich(p), 1.5)
		quiet(); Progress.rep(p, 1); t.equal(#Net.log, 0)
		for _, n in { 0 / 0, "5", {} } do t.throws(function() Progress.rep(p, n) end) end
		t.throws(function() Progress.rep(p) end); t.equal(data.rep, 100)
	end)

	---------------------------------------------------------------- the Guidebook
	t.test("a complete family, without its Mythic, is worth 5%", function()
		local p, data = comes("Book")
		for family, ids in Catalog.families do
			local left = {}
			for _, id in ids do if Catalog.items[id].launch and Catalog.items[id].level ~= "Mythic" then table.insert(left, id) end end
			for i, id in left do
				t.equal(Progress.fair(p, id), 1, family)
				quiet()
				Progress.found(p, id); Progress.found(p, id)
				t.ok(data.found[id]); t.equal(#Fake.sent(Net, p, "me"), 1, "twice is told only once")
				t.equal(says(p), { i == #left and "All " .. family .. " found! They sell for 5% more!" or "New in your Guidebook: " .. Catalog.items[id].name .. "!" })
				t.near(Progress.fair(p, id), i == #left and 1.05 or 1, 1e-9, family)
			end
			for _, id in ids do
				if Catalog.items[id].launch then t.near(Progress.fair(p, id), 1.05, 1e-9, id) end
				if not data.found[id] then quiet(); Progress.found(p, id); t.equal(says(p), { "New in your Guidebook: " .. Catalog.items[id].name .. "!" }, "the family was complete before") end
			end
		end
		t.throws(function() Progress.found(p, "nonsense") end); t.throws(function() Progress.found(p) end)
	end)
	t.test("new in the Guidebook: no message about what was sold while he was away, and none on the first day", function()
		local p, data = comes("News")
		quiet()
		Progress.found(p, "winklo")
		t.equal(Fake.sent(Net, p, "toast"), { { text = "New in your Guidebook: Winklo!", kind = "good", icon = "guide", later = true } })
		quiet()
		data.left = 5; Progress.found(p, "boltbot"); data.left = nil
		p:SetAttribute("Learning", true); Progress.found(p, "bleepo"); p:SetAttribute("Learning", nil)
		t.equal({ data.found, #Fake.sent(Net, p, "me"), says(p) }, { { winklo = true, boltbot = true, bleepo = true }, 2, {} }, "but they are in it")
	end)

	---------------------------------------------------------------- what every event gives
	t.test("events: a talk", function()
		local p = comes("Talk")
		local function over(o) return difference(p, function() Bus.fire("over", p, { over = o }) end) end
		t.equal(over({ how = "sent", eye = 5, rep = 2 }), { eye = 5, rep = 2 }); t.equal(over({ how = "left", eye = 0, rep = -1 }), { rep = -1 })
		t.equal(over({ how = "refused", eye = 0, rep = 0 }), {}); t.equal(over({ how = "time" }), {})
		t.equal(difference(p, function() Bus.fire("caught", p, make({ fake = true }), "customer") end), { caught = 1 })
		t.equal(difference(p, function() Bus.fire("bought", p, make(), 60, "customer"); Bus.fire("price", p, make()) end), {})
	end)
	t.test("events: something is sold", function()
		local p = comes("Sold")
		local function sold(item, price, by) return difference(p, function() Bus.fire("sold", p, item, price, by) end) end
		t.equal(sold(make(), 100, "shopper"), { rep = 1, sold = 1, best = 100, found = "boltbot" }); t.equal(sold(make({ wear = "dirty" }), 90, "shopper"), { rep = 1, sold = 1 })
		t.equal(sold(make({ id = "winklo", odd = "count" }), 101, "shopper"), { rep = 1, sold = 1, best = 1, found = "winklo" })
		t.equal(sold(make({ id = "bleepo", fake = true }), 5000, "shopper"), {}, "a fake comes back, that was no sale")
		t.equal(sold(make({ id = "aibark", fake = true }), 300, "auction"), { sold = 1, best = 199 }, "at the auction nobody brings it back")
		t.equal(sold(make({ id = "aibark" }), 200, "auction"), { sold = 1, found = "aibark" }, "everybody has seen that it is real")
		t.equal(difference(p, function() Bus.fire("returned", p, make({ fake = true }), 100) end), { rep = -6 })
		t.equal(difference(p, function() Bus.fire("laughed", p, make({ fake = true })) end), { rep = -1 })
		for _, what in { "returned", "laughed" } do t.equal(difference(p, function() Bus.fire(what, p, make({ fake = true }), 100, true) end), {}, what .. " while he was away: that costs no stars") end
	end)
	t.test("events: something is bought. Only what he wins at the auction is found: anywhere else that would tell him whether it is real", function()
		local p = comes("Buyer")
		local function bought(o, from) return difference(p, function() Bus.fire("bought", p, make(o), 60, from) end) end
		quiet()
		for _, from in { "customer", "stall" } do
			for _, o in { {}, { odd = "count" }, { fake = true }, { id = "grimjaw" } } do t.equal(bought(o, from), {}, from) end
		end
		t.equal(bought({ fake = true }, "auction"), {}); t.equal(#Net.log, 0, "his screen hears nothing either")
		t.equal(bought({}, "auction"), { found = "boltbot" }); t.equal(bought({}, "auction"), {})
		t.equal(bought({ id = "winklo", odd = "count" }, "auction"), { found = "winklo" }, "a Factory Error is real too")
		for id, q in Catalog.items do if q.level == "Mythic" then t.equal(bought({ id = id }, "auction"), { found = id }, id) end end
	end)
	t.test("events: REAL or FAKE?", function()
		local p = comes("Call", { eye = Config.RANKS[2].at }) -- no new rank on the way
		for what, eye in { lot = 5, special = 10, daily = 15 } do
			t.equal(difference(p, function() Bus.fire("called", p, true, make(), what) end), { calls = 1, right = 1, eye = eye }, what)
			t.equal(difference(p, function() Bus.fire("called", p, false, make(), what) end), { calls = 1 }, what)
		end
		t.equal(difference(p, function() Bus.fire("fooled", p, make({ fake = true }), 12) end), { fooled = 12 })
		for answer, more in { odd = { eye = 25 }, fake = {}, fine = {} } do t.equal(difference(p, function() Bus.fire("claimed", p, make(), answer) end), more, answer) end
	end)
	t.test("events: a Factory Error from the wish to the new rank", function()
		local p, data = comes("Lucky", { eye = Config.RANKS[2].at - 5 })
		local item = give(p, { odd = "seams" })
		quiet()
		t.equal({ Net.call("claim", p, { uid = item.uid, what = "seams" }) }, { true, "odd" })
		t.equal({ data.eye, data.coins, p:GetAttribute("Rank") }, { Config.RANKS[2].at + 20, 400, 2 }); t.equal(events, { { "coins", "Lucky", 100, "rank" }, { "rank", "Lucky", 2 } })
	end)
	t.test("events: some thousand of them against a simple model", function()
		local rng, p, data = Random.new(9), comes("Many")
		local m = { eye = 0, rep = 40, coins = 300, days = 1, sold = 0, caught = 0, fooled = 0, calls = 0, right = 0, best = 0 }
		for i = 1, 3000 do
			t.breathe()
			table.clear(Net.log)
			local what, n = rng:NextInteger(1, 8), rng:NextInteger(0, 9)
			local function rep(by) m.rep = math.clamp(m.rep + by, 0, 100) end
			if what == 1 then Bus.fire("over", p, { over = { eye = n, rep = n - 4 } }); m.eye += n; rep(n - 4)
			elseif what == 2 then
				local item, by = Forge.make(rng, {}), n < 5 and "shopper" or "auction"
				Bus.fire("sold", p, item, n * 50, by)
				if by == "auction" or not item.fake then m.sold += 1; m.best = math.max(m.best, n * 50) end
				if by == "shopper" and not item.fake then rep(1) end
			elseif what == 3 then Bus.fire("returned", p, make({ fake = true }), 50, n < 3 or nil); rep(n < 3 and 0 or -6) -- n < 3: he was away
			elseif what == 4 then Bus.fire("laughed", p, make({ fake = true }), 50, n < 3 or nil); rep(n < 3 and 0 or -1)
			elseif what == 5 then
				Bus.fire("called", p, n < 5, make(), "lot"); m.calls += 1
				if n < 5 then m.right += 1; m.eye += 5 end
			elseif what == 6 then Bus.fire("caught", p, make({ fake = true }), "stall"); m.caught += 1
			elseif what == 7 then Bus.fire("fooled", p, make({ fake = true }), n); m.fooled += n
			else Bus.fire("claimed", p, make(), n == 0 and "odd" or "fine"); if n == 0 then m.eye += 25 end end
			local rank = Rules.rank(m.eye)
			local coins = 300
			for k = 1, rank do coins += Config.RANKS[k].gift end
			t.equal({ data.eye, data.rep, data.coins, p:GetAttribute("Rank") }, { m.eye, m.rep, coins, rank }, "step " .. i)
			for k, x in data.stats do t.equal(x, m[k], k .. ", step " .. i) end
			for _, q in Net.log do t.equal(Fake.secret(q[3]), nil) end
		end
		t.equal(Progress.rank(p), 5)
	end)

	---------------------------------------------------------------- numbers
	t.test("stat: only the known numbers", function()
		local p, data = comes("Stat")
		quiet()
		Progress.stat(p, "caught"); Progress.stat(p, "caught", 3); t.equal(data.stats.caught, 4); t.equal(Fake.sent(Net, p, "me")[2].stats.caught, 4)
		t.throws(function() Progress.stat(p, "nonsense") end); t.throws(function() Progress.stat(p) end); t.equal(data.stats.nonsense, nil)
	end)
	t.test("market days: everybody once a day, also when he goes and comes back", function()
		local p, data = comes("Day")
		local function days() return Profiles.get(p).stats.days end
		t.equal(days(), 1)
		for _, phase in { "Shop", "Bell", "Auction", "Results" } do Bus.fire("phase", phase, 2000, 1) end
		t.equal(days(), 1)
		Bus.fire("phase", "Shop", 3000, 2); t.equal(days(), 2)
		Bus.fire("phase", "Bell", 3000, 2); t.equal(days(), 2)
		leaves(p); Profiles.enter(p, data); t.equal(days(), 2, "the same day")
		data = leaves(p); Bus.fire("phase", "Shop", 4000, 3); Bus.fire("phase", "Shop", 5000, 4)
		Profiles.enter(p, data); t.equal(days(), 3, "a day without him does not count")
		local _, new = comes("New today"); t.equal(new.stats.days, 1)
	end)
	t.test("settings: 0 to 10", function()
		local p, data = comes("Loud")
		quiet()
		t.ok(Net.call("settings", p, { music = 0, sound = 10 })); t.equal(data.settings, { music = 0, sound = 10, voice = 8, buzz = true }, "what he does not say stays"); t.equal(#Fake.sent(Net, p, "me"), 1)
		t.ok(Net.call("settings", p, { music = 3, sound = 4, voice = 0, buzz = false })); t.equal(data.settings, { music = 3, sound = 4, voice = 0, buzz = false })
		t.ok(Net.call("settings", p, { music = 11, sound = 1e12, voice = 99, other = 5 })); t.equal(data.settings, { music = 10, sound = 10, voice = 10, buzz = false })
		for _, wish in { {}, { music = 5 }, { sound = 5 }, { music = -1, sound = 5 }, { music = 0.5, sound = 5 }, { music = "5", sound = 5 }, { music = 0 / 0, sound = 5 }, { music = 5, sound = 5, voice = 0.5 }, { music = 5, sound = 5, buzz = 1 } } do
			t.equal({ Net.call("settings", p, wish) }, { false, "bad data" })
		end
		t.equal({ Net.call("settings", Fake.player("Nobody"), { music = 5, sound = 5 }) }, { false, "loading" })
		t.equal(data.settings, { music = 10, sound = 10, voice = 10, buzz = false })
	end)

	---------------------------------------------------------------- the goal
	local function goal(player) -- also looks whether the screen can show it
		local g = Progress.goal(player)
		if g then
			t.ok(#g.text <= 35, g.text); t.ok(Icons[g.icon], "no picture " .. tostring(g.icon))
			t.ok(table.find({ "shop", "stock", "daily", "tools", "upgrade", "tonight", "book" }, g.go), "nothing opens")
			t.equal(g.have == nil, g.need == nil, "a bar needs both"); if g.need then t.ok(g.have >= 0 and g.have <= g.need and g.need > 0) end
		end
		return g and g.text
	end
	t.test("goal: after the lesson first his two customers, whatever else there is to do", function()
		local p, data = comes("Opening", { first = { lot = 2, gift = true, open = false, guests = 0, believed = false } })
		give(p); give(p, { fake = true }, { state = "fake" })
		for n = 0, 1 do
			data.first.guests = n
			t.equal(Progress.goal(p), { text = "Serve your customers!", icon = "hand", go = "shop" }); t.ok(goal(p))
		end
		data.first.guests = 2; t.equal(goal(p), "Send your fake to the auction!", "now everything else begins")
	end)
	t.test("goal: his first own fake for the auction", function()
		local p, data = comes("Bluffer")
		t.equal(goal(p), "New Fake of the Day!", "he has none")
		local fake = give(p, { fake = true }); t.equal(goal(p), "Put your Boltbot on the shelf!", "that it is one is still a secret")
		fake.state = "fake"
		local SEND = "Send your fake to the auction!"
		t.equal(Progress.goal(p), { text = SEND, icon = "hammer", go = "tonight" })
		for day = 1, 3 do data.stats.days = day; t.equal(goal(p), SEND, "day " .. day) end
		local other, safe = give(p), Profiles.safe
		local function never(why, change, undo) -- with this he does not hear it. As soon as it is over he does
			change(); t.equal(goal(p), "Put your Boltbot on the shelf!", why)
			undo(); t.equal(goal(p), SEND, "not any more: " .. why)
		end
		never("he is not new any more", function() data.stats.days = 4 end, function() data.stats.days = 3 end)
		never("he has seen an evening", function() data.extra.nights = 1 end, function() data.extra.nights = 0 end)
		for _, phase in { "Bell", "Auction", "Results" } do never(phase, function() Clock.phase = phase end, function() Clock.phase = "Shop" end) end
		never("his game is not saved", function() Profiles.safe = function() return false end end, function() Profiles.safe = safe end)
		never("he may not trade", function() Progress.trades = function(who) return who ~= p end end, function() Progress.trades = function() return nil end end) -- nil: Roblox has not answered yet
		Progress.trades = nil
		never("a trophy", function() fake.trophy = true end, function() fake.trophy = nil end)
		never("everybody on this server has seen it", function() fake.ran = game.JobId end, function() fake.ran = "another server" end)
		data.shop = 2; never("it stands on a show stand", function() t.ok(Stock.move(p, fake.uid, 101)) end, function() t.ok(Stock.move(p, fake.uid, "back")) end)
		never("something is on its way already", function() t.ok(Stock.move(p, give(p, {}, { uid = "sent" }).uid, "auction")) end, function() Stock.remove(p, "sent") end)
		t.ok(Stock.move(p, fake.uid, "auction")); t.equal(goal(p), "Put your Boltbot on the shelf!", "sent"); t.ok(other)
	end)
	t.test("goal: from the first minute to the very end", function()
		workspace:SetAttribute("Special", nil)
		local p, data = comes("Goal")
		data.stats.days = 4
		t.equal(Progress.goal(p), { text = "New Fake of the Day!", icon = "glass", go = "daily" })
		local item = give(p)
		t.equal(Progress.goal(p), { text = "Put your Boltbot on the shelf!", icon = "tag", go = "stock" })
		t.ok(Stock.move(p, item.uid, 1)); t.equal(goal(p), "New Fake of the Day!")
		data.daily = { day = TODAY, fake = true, right = false }
		t.equal(Progress.goal(p), { text = "Buy the Scale!", icon = "scale", have = 150, need = 150, go = "tools" })
		Stock.pay(p, 250); t.equal(Progress.goal(p).have, 50)
		data.tools.scale = true; t.equal(Progress.goal(p), { text = "Buy the Serial Book!", icon = "book", have = 50, need = 400, go = "tools" })
		data.tools.scale, data.tools.lamp = nil, true; t.equal(goal(p), "Buy the Scale!", "the first one that is missing"); data.tools.scale, data.tools.lamp = true, nil
		data.tools.book = true; t.equal(Progress.goal(p), { text = "Buy the UV Lamp!", icon = "lamp", have = 50, need = 1200, go = "tools" })
		workspace:SetAttribute("Special", "Mythic"); t.equal(goal(p), "Buy the UV Lamp!", "tonight is only for those who have everything")
		data.tools.lamp = true; t.equal(Progress.goal(p), { text = "Build the Corner Shop!", icon = "shop", have = 50, need = Config.SHOP[2].price, go = "upgrade" })
		for level = 2, #Config.SHOP do -- shop after shop, each one a goal of its own
			data.shop = level - 1; local new = Config.SHOP[level]
			t.equal(Progress.goal(p), { text = "Build the " .. new.name .. "!", icon = "shop", have = 50, need = new.price, go = "upgrade" })
			t.ok(#Progress.goal(p).text <= 34, "it has to fit on the screen")
		end
		data.shop = #Config.SHOP
		t.equal(Progress.goal(p), { text = "Tonight: a Mythic! Bring $40,000", icon = "hammer", have = 50, need = 40000, go = "tonight" })
		workspace:SetAttribute("Special", nil); t.equal(Progress.goal(p), { text = "Next Eye Rank: Spotter", icon = "eye", have = 0, need = Config.RANKS[2].at, go = "book" })
		Progress.eye(p, 61); t.equal(Progress.goal(p), { text = "Next Eye Rank: Appraiser", icon = "eye", have = 61, need = 250, go = "book" })
		Progress.eye(p, 189); t.equal(goal(p), "Next Eye Rank: Expert"); Progress.eye(p, 550); t.equal(goal(p), "Next Eye Rank: Master")
		for id, q in Catalog.items do data.found[id] = not q.launch or nil end -- what is not in the game now does not count
		Progress.eye(p, 1200); t.equal(Progress.goal(p), { text = "Find all collectibles!", icon = "guide", have = 0, need = #Catalog.launch, go = "book" })
		for i, id in Catalog.launch do t.equal({ goal(p), Progress.goal(p).have }, { "Find all collectibles!", i - 1 }); data.found[id] = true end
		t.equal(goal(p), nil, "he has reached everything")
		time += 86400; t.equal(goal(p), "New Fake of the Day!", "tomorrow there is a new one")
		time -= 2 * 86400; t.equal(goal(p), nil, "the clock of another server was a little faster: Daily would say no")
		time += 86400
	end)
	t.test("goal: the special thing of tonight, until he has the coins for it", function()
		local p, mine = comes("Tonight", { daily = { day = TODAY }, tools = ALL, shop = #Config.SHOP, coins = 799 })
		workspace:SetAttribute("Special", "Mythic")
		for day = 1, 3 do mine.stats.days = day; t.equal(goal(p), "Next Eye Rank: Spotter", "not in his first days") end
		mine.stats.days = 4
		for level, text in { Rare = "a Rare! Bring $800", Epic = "an Epic! Bring $3,000", Legendary = "a Legendary! Bring $12,000", Mythic = "a Mythic! Bring $40,000" } do
			workspace:SetAttribute("Special", level)
			t.equal(goal(p), "Tonight: " .. text); t.equal({ Progress.goal(p).have, Progress.goal(p).need }, { 799, Config.LEVELS[level].price * 2 })
		end
		workspace:SetAttribute("Special", "Rare"); Stock.hold(p, "auction", 700); t.equal(Progress.goal(p).have, 799, "with the held coins")
		Stock.earn(p, 1); t.equal(goal(p), "Next Eye Rank: Spotter")
		workspace:SetAttribute("Special", "nonsense"); t.equal(goal(p), "Next Eye Rank: Spotter")
		workspace:SetAttribute("Special", nil)
		-- as long as there is a bigger shop: only when he has half of it already. In the small stall never
		local q, data = comes("Saver", { daily = { day = TODAY }, tools = ALL, shop = 2, coins = 1499 }); data.stats.days = 4
		workspace:SetAttribute("Special", "Epic"); t.equal(goal(q), "Build the Boutique!"); Stock.earn(q, 1); t.equal(goal(q), "Tonight: an Epic! Bring $3,000")
		data.shop = 1; t.equal(goal(q), "Build the Corner Shop!"); data.shop = 2
		Stock.earn(q, 1499); t.equal(goal(q), "Tonight: an Epic! Bring $3,000"); Stock.earn(q, 1); t.equal(goal(q), "Build the Boutique!", "he has enough for tonight")
		workspace:SetAttribute("Special", nil)
	end)
	t.test("goal: which thing he should sell", function()
		local p, mine = comes("Seller", { daily = { day = TODAY }, tools = ALL }); mine.stats.days = 4 -- in his first days he would hear about the auction
		local function sell() local g = goal(p); return g ~= "Build the Corner Shop!" and g or nil end
		t.equal(sell(), nil)
		give(p, { fake = true }, { state = "fake" }); give(p, { fake = true }, { trophy = true }); t.equal(sell(), nil, "nobody may sell these")
		local doubt = give(p, { id = "grimjaw" }, { sticker = "FAKE" }); t.equal(sell(), nil, "he thinks it is a fake")
		local a = give(p, { id = "winklo" }, { uid = "b" }); t.equal(sell(), "Put your Winklo on the shelf!")
		give(p, { id = "bleepo" }, { uid = "a" }); t.equal(sell(), "Put your Bleepo on the shelf!", "the same price")
		give(p, {}, { uid = "c" }); t.equal(sell(), "Put your Bleepo on the shelf!", "still the same price")
		local fake = give(p, { id = "aibark", fake = true }); t.equal(sell(), "Put your Aibark on the shelf!", "the dearest. That it is a fake is a secret")
		doubt.sticker = "REAL"; t.equal(sell(), "Put your Grimjaw on the shelf!")
		t.ok(Stock.move(p, doubt.uid, "auction")); t.equal(sell(), "Put your Aibark on the shelf!")
		a.state, a.odd = "odd", "count"; t.equal(sell(), "Put your Winklo on the shelf!", "a Factory Error is worth more")
		t.ok(Stock.move(p, a.uid, 1)); t.ok(Stock.move(p, fake.uid, 2)); for i = 3, 4 do t.ok(Stock.move(p, give(p).uid, i)) end
		t.equal(sell(), nil, "the shelf is full"); Stock.move(p, a.uid, "back"); t.equal(sell(), "Put your Winklo on the shelf!")
	end)
	t.test("goal: of two things with the same price it is always the same one", function()
		local p = comes("Twins")
		for _ = 1, 60 do
			local list = { give(p), give(p, { id = "winklo" }), give(p, { id = "bleepo" }) }
			table.sort(list, function(a, b) return a.uid < b.uid end)
			t.equal(goal(p), "Put your " .. Catalog.items[list[1].id].name .. " on the shelf!")
			for _, item in list do Stock.remove(p, item.uid) end
		end
	end)
	t.test("goal: every name fits", function()
		local p, data = comes("Names")
		for id, q in Catalog.items do
			local item = give(p, { id = id })
			local text = Progress.goal(p).text
			t.ok(#text <= 34 and string.find(text, q.name, 1, true), text); goal(p); Stock.remove(p, item.uid)
		end
		data.daily, data.tools = { day = TODAY }, {}
		for _, tool in Config.TOOLS do t.ok(#goal(p) <= 34); data.tools[tool.id] = true end
	end)
	t.test("goal: his screen hears it when it changes, at most once a second, and not again after hello", function()
		local p, data = comes("Screen")
		Stock.move(p, give(p).uid, 1) -- something on his shelf, or he would get the gift in the middle of this
		quiet()
		go(); t.equal(Fake.sent(Net, p, "me"), { { goal = { text = "New Fake of the Day!", icon = "glass", go = "daily" } } })
		go(10); t.equal(#Fake.sent(Net, p, "me"), 1)
		data.daily = { day = TODAY }; quiet()
		go(3); t.equal(#Fake.sent(Net, p, "me"), 1); t.equal(Fake.sent(Net, p, "me")[1].goal.text, "Buy the Scale!")

		Stock.pay(p, 160); go(); quiet()
		for i = 1, 25 do Stock.pay(p, 1); Stock.pay(p, 3); go(0.2) end -- 25 changes in 5 seconds
		local bars = {}
		for _, me in Fake.sent(Net, p, "me") do if me.goal then table.insert(bars, me.goal.have) end end
		t.ok(#bars >= 4 and #bars <= 6, #bars .. " messages in 5 seconds"); t.ok(bars[1] > bars[#bars], "the bar moves")
		go(2); quiet(); go(5); t.equal(#Net.log, 0); t.equal(Progress.goal(p).have, 40)

		data.tools.scale = true
		local hello = Bus.helloFor(p).me.goal
		t.equal(hello, Progress.goal(p)); t.equal(hello.text, "Buy the Serial Book!"); go(3); t.equal(#Net.log, 0, "hello has told it already")
		data.tools, data.shop, data.eye = ALL, #Config.SHOP, 5000
		for _, id in Catalog.launch do data.found[id] = true end
		go(4); t.equal(Fake.sent(Net, p, "me"), { { goal = false } }, "nothing left, told once"); t.equal(Bus.helloFor(p).me.goal, nil)
	end)

	---------------------------------------------------------------- the gift
	local function gifts(player) -- how many he has got
		local n = 0
		for _, toast in Fake.sent(Net, player, "toast") do if toast.icon == "gift" then n += 1 end end
		return n
	end
	local function empty() -- everybody goes home: the players of the other tests would only be in the way
		for p in table.clone(Profiles.all()) do Profiles.leave(p) end
		quiet()
	end
	t.test("gift: who has nothing left gets it after 5 seconds", function()
		empty()
		local p, data = comes("Poor", { coins = 84 })
		quiet()
		go(5); t.equal(gifts(p), 0); go(2)
		t.equal(Fake.sent(Net, p, "toast"), { { text = "A gift from the market: $100. Look twice!", kind = "good", icon = "gift", coins = 100 } })
		t.equal(data.coins, 184); t.equal(events, { { "coins", "Poor", 100, "gift" } }); t.equal(data.gift, game.JobId .. "/4")
		Stock.pay(p, 184); go(30); t.equal({ data.coins, gifts(p) }, { 0, 1 }, "only once on a market day")
		leaves(p); Profiles.enter(p, data); data = Profiles.get(p)
		go(30); t.equal({ data.coins, gifts(p) }, { 0, 1 }, "also when he comes back")
		Bus.fire("phase", "Shop", 9000, 5)
		go(2); t.equal({ data.coins, gifts(p), data.gift }, { 100, 2, game.JobId .. "/5" }, "a new day, a new chance")
	end)
	t.test("gift: not for who can still help himself", function()
		empty()
		local function nothing(name, more) -- somebody without coins and things
			local data = { coins = 0, shop = 2 }
			for k, v in more or {} do data[k] = v end
			return comes(name, data)
		end
		local held = nothing("the coins are only held", { coins = 100 })
		nothing("85 coins", { coins = 85 }); t.ok(Stock.hold(held, "back x", 100))
		for name, at in { ["a thing in the back room"] = "back", ["on the shelf"] = 1, ["on a stand"] = 101, ["waits for the auction"] = "auction" } do
			local p = nothing(name)
			t.ok(Stock.move(p, give(p).uid, at))
		end
		give(nothing("a fake that nobody has proven"), { fake = true }); give(nothing("he thinks it is a fake"), {}, { sticker = "FAKE" })
		give(nothing("a Factory Error"), { odd = "count" }, { state = "odd" })
		nothing("on the stage", { auction = { item = make() } }); nothing("sold, but not paid yet", { auction = { item = make(), sale = "x" } })
		quiet(); go(20)
		for p in Profiles.all() do t.equal(gifts(p), 0, p.Name) end
		t.equal(#events, 0)
	end)
	t.test("gift: proven fakes and trophies are no help", function()
		empty()
		local a, b, c = comes("Fakes", { coins = 5 }), comes("Trophies", { coins = 5 }), comes("Stage", { coins = 5 })
		for _ = 1, 3 do give(a, { fake = true }, { state = "fake" }); give(b, { fake = true }, { trophy = true }) end
		t.ok(Stock.move(a, next(Stock.items(a)), "auction")); Profiles.get(c).auction = { item = make({ fake = true }, { state = "fake" }) }
		quiet(); go(7); t.equal({ gifts(a), gifts(b), gifts(c) }, { 1, 1, 1 })
	end)
	t.test("gift: the 5 seconds start again when he had something in between", function()
		empty()
		local p, data = comes("Between", { coins = 10 })
		quiet()
		go(4); Stock.earn(p, 90); go(1); Stock.pay(p, 90); go(4); t.equal(gifts(p), 0, "coins")
		local item = give(p); go(1); Stock.remove(p, item.uid); go(4); t.equal(gifts(p), 0, "a thing")
		leaves(p); Profiles.enter(p, data); go(4); t.equal(gifts(p), 0, "a new visit")
		go(3); t.equal(gifts(p), 1)
	end)

	---------------------------------------------------------------- the player list, and people who are not here
	t.test("the player list of Roblox", function()
		empty()
		local real = Instance.new("Folder") -- a real player cannot be made here. Any other Instance does the same
		real.Name, real.Parent = "Real", workspace.GameTest
		local data = Profiles.new()
		data.eye = 70
		Profiles.all()[real] = data
		Bus.fire("ready", real, data)
		local list = real:FindFirstChild("leaderstats")
		t.equal({ list["Coins"].Value, list["Eye Points"].Value, list["Coins"].ClassName, #list:GetChildren(), real:GetAttribute("Rank") }, { 300, 70, "IntValue", 2, 2 })
		Stock.earn(real, 1e6); Progress.eye(real, 5); go(); t.equal({ list["Coins"].Value, list["Eye Points"].Value }, { 1000300, 75 })
		Bus.fire("leaving", real, data); Profiles.all()[real] = nil; go()
	end)
	t.test("somebody who is not here gets nothing, and nothing breaks", function()
		empty()
		local gone, data = comes("Gone")
		leaves(gone)
		local before = copy(data)
		quiet()
		for _, p in { gone, Fake.player("Never") } do
			Progress.eye(p, 5); Progress.rep(p, 5); Progress.found(p, "boltbot"); Progress.stat(p, "sold")
			t.equal({ Progress.rank(p), Progress.fair(p, "boltbot"), Progress.goal(p) == nil }, { 1, 1, true }); t.near(Progress.pull(p), 0.98); t.near(Progress.rich(p), 1.02)
			local real, fake = make(), make({ fake = true })
			Bus.fire("over", p, { over = { eye = 5, rep = 5 } }); Bus.fire("sold", p, real, 50, "shopper"); Bus.fire("sold", p, real, 50, "auction"); Bus.fire("bought", p, real, 50, "auction")
			Bus.fire("returned", p, fake, 50); Bus.fire("laughed", p, fake); Bus.fire("returned", p, fake, 50, true); Bus.fire("caught", p, fake, "stall"); Bus.fire("fooled", p, fake, 3)
			Bus.fire("called", p, true, real, "lot"); Bus.fire("claimed", p, real, "odd")
		end
		go(3); t.equal(data, before); t.equal({ #Net.log, #events }, { 0, 0 })
	end)
	t.equal(Bus.errors, 0)
end
