-- Deal: every step in every state, every "no", tricks, prices, hearts, the clock, the stalls, the limits and the kindness of the lesson, who learns the truth, and what different players earn
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Catalog, Rules, Lines = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines)
	local Deal, Forge, Fake = require(Server.Deal), require(Server.Forge), require(script.Parent.Fake)
	local ALL, NOW = { scale = true, lamp = true, book = true }, 1000
	local H, STALL, TALK = Config.HAGGLE, Config.STALL, Config.CUSTOMERS.talk
	local function part(n, k) return Rules.round(n * k) end -- so much of a price
	local function bounty(id) return math.max(part(Rules.price(id), H.bounty), H.bountyLeast) end
	local MOODS = { normal = true, happy = true, angry = true, panic = true, love = true } -- what the figures can show

	---------------------------------------------------------------- things and talks for the tests
	local function thing(more, id) -- a real one without a scratch, and what else you want
		local item = Forge.make(Random.new(3), { id = id or "boltbot", fake = false, wear = false })
		for k, v in more or {} do item[k] = v end
		return item
	end
	local function fake(list, id, tier) -- with exactly these mistakes
		local f = { tier = tier or "Decent" }
		for _, what in list do f[what] = what == "uv" and 1 or true end
		return thing({ fake = f }, id)
	end
	local function talk(item, o) -- he asks for 75 and would take 55
		local q = { kind = "counter", item = item or thing(), tools = ALL, now = NOW, rng = Random.new(5), hearts = 3, ask = 75, low = 55 }
		for k, v in o or {} do q[k] = v end
		return Deal.new(q)
	end
	local function copy(v) -- without the dice
		if type(v) ~= "table" then return typeof(v) == "Random" and "dice" or v end
		local out = {}
		for k, x in v do out[k] = copy(x) end
		return out
	end
	local function yes(deal, act, data, now) t.equal({ deal:act(act, data, now or NOW) }, { true }, act) end
	local function no(deal, reason, act, data, now) -- a "no" changes nothing at all
		local before = copy(deal)
		t.equal({ deal:act(act, data, now or NOW) }, { false, reason }, act)
		t.equal(copy(deal), before, "something changed after a no: " .. act)
	end
	local function wrong(deal, what) yes(deal, "wrong", { what = what }) end
	local function said(deal, key)
		for _, s in Lines.all[key] do if (string.gsub(s, "{name}", Catalog.items[deal.item.id].name)) == deal.say then return true end end
		return false
	end
	local function clean(deal) -- true at every moment of every talk
		t.ok(deal.ask >= deal.low, "the price is below the lowest price")
		t.ok(deal.ask == Rules.round(deal.ask) and deal.ask % 1 == 0 and deal.low % 1 == 0, "not a price")
		t.ok(deal.hearts >= 0 and deal.hearts <= deal.most, "hearts")
		t.ok(MOODS[deal.mood] and type(deal.say) == "string" and #deal.say > 0, "mood or words")
		local view = deal:view()
		t.equal(Fake.secret(view), nil, "a secret in the view")
		return view
	end

	---------------------------------------------------------------- the beginning
	t.test("first prices: the same for real, fake, worn and Factory Error", function()
		local rng = Random.new(11)
		for _, id in { "boltbot", "aibark", "grimjaw", "goldenboltbot", "machinoman" } do
			local price = Rules.price(id)
			for name, item in { real = thing(nil, id), fake = fake({ "count", "uv", "weight" }, id), odd = thing({ odd = "label" }, id), worn = thing({ wear = { kind = "dirty", k = 0.8, seed = 1 } }, id) } do
				local ask, low, n = 0, 0, 1500
				for _ = 1, n do
					local deal = Deal.new({ kind = "counter", item = item, tools = {}, now = NOW, rng = rng })
					clean(deal)
					t.ok(deal.ask >= part(price, H.ask[1]) and deal.ask <= part(price, H.ask[2]), "ask")
					t.ok(deal.low >= part(price, H.low[1]) and deal.low <= part(price, H.low[2]), "low")
					ask += deal.ask / price; low += deal.low / price
				end
				t.near(ask / n, (H.ask[1] + H.ask[2]) / 2, 0.01, id .. " ask " .. name); t.near(low / n, (H.low[1] + H.low[2]) / 2, 0.01, id .. " low " .. name)
				t.breathe()
			end
		end
	end)
	t.test("the view at the beginning", function()
		local deal = talk(fake({ "count", "uv" }), { book = { count = "2 eyes" }, only = { "count" } })
		local view = clean(deal)
		t.ok(said(deal, "hello"))
		t.equal(view, { kind = "counter", id = "boltbot", ask = 75, hearts = 3, most = math.max(3, H.hearts), ends = NOW + TALK, found = {}, tried = {}, tests = {}, reward = bounty("boltbot"), cheap = part(Rules.price("boltbot"), H.cheap), book = { count = "2 eyes" }, only = { "count" }, say = deal.say, mood = "normal" })
		view.found.count = "changed"
		t.equal(deal:view().found, {}, "the view is a copy")
		deal.key, deal.full = "k7", true -- what Desk adds
		t.equal({ deal:view().key, deal:view().full }, { "k7", true })
	end)
	t.test("hearts: usual, lemonade, what is left at a stall", function()
		for _, q in { { "counter", nil, H.hearts, H.hearts }, { "counter", H.hearts + 1, H.hearts + 1, H.hearts + 1 }, { "stall", nil, STALL.hearts, STALL.hearts }, { "stall", 1, 1, STALL.hearts } } do
			local deal = talk(nil, { kind = q[1], hearts = q[2] or false })
			t.equal({ deal.hearts, deal.most }, { q[3], q[4] })
		end
	end)
	t.test("prices from outside", function()
		local deal = talk(nil, { ask = 60, low = false })
		t.equal(deal.ask, 60); t.ok(deal.low <= 60)
		for seed = 1, 200 do clean(talk(nil, { ask = 40, low = false, rng = Random.new(seed) })); clean(talk(nil, { ask = false, low = 90, rng = Random.new(seed) })) end
		t.equal(talk(nil, { ask = 62.7 }).ask, 65, "only real prices")
	end)

	---------------------------------------------------------------- WRONG!
	t.test("a visible mistake: he gets nervous, only the first one makes it cheaper", function()
		for _, what in Config.SEEN do
			for name, item in { fake = fake({ what, "uv" }), odd = thing({ odd = what }) } do
				local deal = talk(item)
				wrong(deal, what)
				t.equal(deal:view().found, { [what] = Catalog.items.boltbot[what][2] }, name)
				t.equal({ deal.ask, deal.low, deal.hearts, deal.mood }, { part(75, H.flaw), part(55, H.flaw), 3, "panic" }, name)
				t.ok(said(deal, "nervous"))
				no(deal, "again", "wrong", { what = what })
				clean(deal)
			end
		end
		local deal = talk(fake({ "count", "color", "label" }))
		wrong(deal, "color"); wrong(deal, "count"); wrong(deal, "label")
		t.equal({ deal.ask, deal.low, deal.hearts }, { part(75, H.flaw), part(55, H.flaw), 3 })
		t.equal(deal:view().found, { count = "Only 5 big rivets", color = "Left eye is orange", label = "BOLTB0T" })
	end)
	t.test("tapping blindly costs: price after 1, 2, 3 taps", function()
		local deal, ask, low = talk(), 75, 55
		for i, what in { "count", "color", "label" } do
			wrong(deal, what)
			ask, low = part(ask, H.miss), part(low, H.miss)
			t.equal({ deal.ask, deal.low, deal.hearts, deal:view().tried[what] }, { ask, low, 3 - i, true })
			if i < 3 then t.ok(said(deal, "fine")); t.equal(deal.mood, "angry"); no(deal, "again", "wrong", { what = what }) end
			clean(deal)
		end
		t.log("three blind taps: $75 becomes " .. Rules.money(ask))
		t.equal(deal.over, { how = "left", coins = 0, eye = 0, rep = Config.REP.gone, truth = "real", flaws = {} })
		t.ok(said(deal, "gone"))
		deal = talk(nil, { hearts = 4 })
		for _, what in { "count", "color", "label" } do wrong(deal, what) end
		t.equal({ deal.hearts, deal.over }, { 1 }, "lemonade: one more")
		-- first fine, then a find
		deal = talk(fake({ "seams", "uv" }))
		wrong(deal, "count"); wrong(deal, "seams")
		t.equal({ deal.ask, deal.low, deal.hearts }, { part(part(75, H.miss), H.flaw), part(part(55, H.miss), H.flaw), 2 })
	end)
	t.test("worn: cheaper, but no proof", function()
		local deal = talk(thing({ wear = { kind = "scratched", k = 0.8, seed = 1 } }))
		t.equal(deal:view().found, {}, "nobody tells him that it is worn")
		wrong(deal, "worn")
		t.equal(deal:view().found, { worn = "scratched" }); t.equal({ deal.ask, deal.low, deal.hearts }, { part(75, 0.8), part(55, 0.8), 3 }); t.ok(said(deal, "worn"))
		no(deal, "again", "wrong", { what = "worn" }); no(deal, "proof", "stamp")
		deal = talk(fake({ "count", "uv" })); deal.item.wear = { kind = "dirty", k = 0.8, seed = 1 }
		wrong(deal, "worn"); wrong(deal, "count")
		t.equal({ deal.ask, deal.low }, { part(part(75, 0.8), H.flaw), part(part(55, 0.8), H.flaw) }, "a scratch is not the first mistake")
		deal = talk(thing({ wear = { kind = "dirty", k = 0.8, seed = 1 } }))
		yes(deal, "refuse"); t.equal({ deal.over.truth, deal.over.flaws }, { "real", { worn = "dirty" } }, "at the end he learns what the spots were")
		deal = talk()
		wrong(deal, "worn")
		t.equal({ deal:view().tried, deal.hearts, deal.ask }, { { worn = true }, 2, part(75, H.miss) }, "it is like new")
	end)
	t.test("hidden mistakes: first the tool, then WRONG!", function()
		for tool, what in Config.FINDS do
			local good, bad = talk(), talk(fake({ what }, nil, "Perfect"))
			for _, deal in { good, bad } do
				no(deal, "proof", "wrong", { what = what })
				yes(deal, "test", { what = tool })
				t.equal(deal:view().tests, { [what] = (Forge.read(deal.item, what)) })
				t.equal({ deal:view().found, deal:view().tried, deal.ask, deal.hearts }, { {}, {}, 75, 3 }, "he has to compare it himself")
				t.ok(said(deal, "tool"))
				local value = deal:view().tests
				yes(deal, "test", { what = tool }); t.equal(deal:view().tests, value, "as often as he likes")
				wrong(deal, what)
				clean(deal)
			end
			t.equal({ good:view().tried, good.hearts, good.ask }, { { [what] = true }, 2, part(75, H.miss) })
			t.equal({ bad:view().found, bad.hearts, bad.ask }, { { [what] = Forge.flaws(bad.item)[what] }, 3, part(75, H.flaw) })
			yes(bad, "stamp")
		end
		local deal = talk(thing(nil, "henryslostcrown"))
		yes(deal, "test", { what = "book" }); t.equal(deal:view().tests, { serial = "" })
		wrong(deal, "serial"); t.equal(deal:view().tried, { serial = true }, "it has no number, and that is right")
		deal = talk(fake({ "serial" }, "henryslostcrown")); deal.item.serial = "H-48213"
		yes(deal, "test", { what = "book" }); wrong(deal, "serial"); t.equal(deal:view().found, { serial = "A real one has no number" })
	end)
	t.test("only his own tools", function()
		local tools = { scale = true, lamp = false }
		local deal = talk(nil, { tools = tools })
		yes(deal, "test", { what = "scale" })
		no(deal, "You do not have this tool yet!", "test", { what = "lamp" }); no(deal, "You do not have this tool yet!", "test", { what = "book" })
		tools.book = true -- he buys it while the customer waits
		yes(deal, "test", { what = "book" })
	end)

	---------------------------------------------------------------- the stamp
	t.test("FAKE: caught, then send or cheap", function()
		for _, id in { "boltbot", "aibark", "grimjaw", "goldenboltbot", "machinoman" } do
			local reward, cheap = bounty(id), part(Rules.price(id), H.cheap)
			for tier in Config.TIERS do
				for _, act in { "send", "cheap" } do
					local item = fake({ "count", "uv" }, id, tier)
					local deal = talk(item, { ask = false, low = false })
					no(deal, "proof", "stamp"); no(deal, "proof", act)
					wrong(deal, "count"); no(deal, "proof", act); yes(deal, "stamp")
					local view = clean(deal)
					t.equal({ view.stamped, view.reward, view.cheap, view.over, view.mood, item.state }, { true, reward, cheap, nil, "panic", "fake" })
					t.ok(said(deal, "panic"))
					t.equal({ deal:cost("cheap"), deal:cost("send"), deal:cost("buy"), deal:cost("offer", 1e12) }, { cheap, 0, 0, 0 })
					yes(deal, act)
					local over = { truth = "fake", tier = tier, flaws = Forge.flaws(item), eye = Config.EYE[tier] }
					if act == "send" then over.how, over.coins, over.rep = "sent", reward, Config.REP.sent
					else over.how, over.price, over.coins, over.rep = "cheap", cheap, -cheap, 0 end
					t.equal(deal.over, over)
					t.ok(said(deal, act == "send" and "sent" or "cheapdeal"))
				end
			end
		end
	end)
	t.test("he is caught: nobody loses his reward because he is slow", function()
		local deal = talk(fake({ "count", "uv" }))
		wrong(deal, "count"); yes(deal, "stamp", nil, NOW + TALK - 0.1)
		t.equal(deal:view().ends, nil)
		deal:step(NOW + 5000); deal:pause(NOW + 5000); deal:go(NOW + 6000); deal:step(NOW + 9000)
		t.equal(deal.over, nil)
		yes(deal, "send", nil, NOW + 9000)
		t.equal(deal.over.coins, bounty("boltbot"))
	end)
	t.test("a Factory Error with the stamp: he is offended", function()
		local deal = talk(thing({ odd = "label" }))
		no(deal, "proof", "stamp")
		yes(deal, "test", { what = "lamp" })
		t.equal(deal:view().tests.uv, { mark = "star", at = "left foot" }, "the right mark: so he could have known")
		wrong(deal, "label"); yes(deal, "stamp")
		t.equal(deal.over, { how = "offended", coins = 0, eye = 0, rep = Config.REP.wrong, truth = "odd", flaws = { label = "BOLTB0T" } })
		t.equal({ deal.item.state, deal.stamped, deal.mood }, { nil, nil, "angry" }); t.ok(said(deal, "offended"))
	end)

	---------------------------------------------------------------- offers
	t.test("offers that he takes", function()
		for price, paid in { [55] = 55, [56] = 56, [70] = 70, [74] = 74, [75] = 75, [76] = 75, [1e12] = 75 } do
			local deal = talk()
			t.equal(deal:cost("offer", price), paid)
			yes(deal, "offer", { price = price })
			t.equal(deal.over, { how = "bought", price = paid, coins = -paid, eye = 0, rep = Config.REP.deal })
			t.equal({ deal.hearts, deal.mood }, { 3, "happy" }); t.ok(said(deal, "deal"))
		end
	end)
	t.test("offers that he refuses", function()
		for seed = 1, 300 do
			local deal = talk(nil, { ask = 8000, low = 5000, rng = Random.new(seed) })
			t.equal(deal:cost("offer", 4999), 0)
			yes(deal, "offer", { price = 4999 })
			t.ok(deal.ask >= Rules.round(8000 - 3000 * H.step[2]) and deal.ask <= Rules.round(8000 - 3000 * H.step[1]), "so much of the way")
			t.equal({ deal.hearts, deal.low, deal.over }, { 2, 5000 }); t.ok(said(deal, "low"))
			clean(deal)
		end
		local deal = talk(nil, { ask = 8000, low = 5000 })
		yes(deal, "offer", { price = 5000 * H.rude - 1 }); t.equal({ deal.ask, deal.hearts, deal.mood }, { 8000, 2, "angry" }, "far too low: the price stays"); t.ok(said(deal, "rude"))
		yes(deal, "offer", { price = 0 }); t.equal({ deal.ask, deal.hearts }, { 8000, 1 })
		yes(deal, "offer", { price = 5000 * H.rude }); t.ok(deal.ask < 8000)
		t.equal({ deal.over.how, deal.over.rep, deal.over.coins, deal.over.truth }, { "left", Config.REP.gone, 0, "real" }, "the last heart")
		no(talk(), "unknown", "offer", {}); no(talk(), "unknown", "offer")
		deal = talk(nil, { hearts = 60 })
		for _ = 1, 50 do yes(deal, "offer", { price = 54 }); clean(deal) end
		t.ok(deal.ask >= 55 and deal.ask < 75 and deal.low == 55, "never below the lowest price")
	end)
	t.test("offers that climb: nobody finds his lowest price for nothing", function()
		local deal, answers = talk(), 0
		for price = 50, 75 do if deal:act("offer", { price = price }, NOW) then answers += 1 end end
		t.equal({ answers, deal.over.how }, { 3, "left" }, "every answer costs a heart")
	end)
	t.test("buy and no thanks", function()
		local deal = talk(fake({ "count", "uv" }))
		t.equal({ deal:cost("buy"), deal:cost("refuse"), deal:cost("cheap"), deal:cost("wrong"), deal:cost("dance"), deal:cost("offer") }, { 75, 0, 0, 0, 0, 0 })
		yes(deal, "buy")
		t.equal(deal.over, { how = "bought", price = 75, coins = -75, eye = 0, rep = Config.REP.deal }, "who buys learns nothing")
		t.equal(deal.item.state, nil); t.equal(deal:cost("buy"), 0)
		deal.over.uid, deal.over.slot = "k3f9x2ab71", 2 -- what Desk adds
		t.equal({ deal:view().over.uid, deal:view().over.slot }, { "k3f9x2ab71", 2 })
		for truth, item in { fake = fake({ "count", "uv" }), real = thing(), odd = thing({ odd = "seams" }) } do
			deal = talk(item)
			yes(deal, "refuse")
			t.equal(deal.over, { how = "refused", coins = 0, eye = 0, rep = 0, truth = truth, tier = truth == "fake" and "Decent" or nil, flaws = Forge.flaws(item) })
			t.ok(said(deal, "bye"))
		end
	end)
	t.test("what he has measured stays known", function()
		local deal = talk(fake({ "count", "uv" }))
		yes(deal, "test", { what = "lamp" }); yes(deal, "test", { what = "scale" }); t.equal(deal.item.tested, {}, "not his yet")
		yes(deal, "buy"); t.equal(deal.item.tested, { uv = true, weight = true })
		deal = talk(fake({ "count", "uv" }))
		yes(deal, "test", { what = "lamp" }); yes(deal, "refuse"); t.equal(deal.item.tested, {})
	end)

	---------------------------------------------------------------- the clock
	t.test("the time is over", function()
		local deal = talk(fake({ "count", "uv" }))
		deal:step(NOW + TALK - 0.1); t.equal(deal.over, nil)
		no(deal, "late", "buy", nil, NOW + TALK); t.equal(deal.over, nil, "only step ends it")
		deal:step(NOW + TALK)
		t.equal(deal.over, { how = "time", coins = 0, eye = 0, rep = 0, truth = "fake", tier = "Decent", flaws = Forge.flaws(deal.item) }); t.ok(said(deal, "time"))
		local over = copy(deal.over)
		deal:step(NOW + TALK + 500); t.equal(deal.over, over)
		deal = talk()
		yes(deal, "buy", nil, NOW + TALK - 0.1); over = copy(deal.over)
		deal:step(NOW + TALK + 10); t.equal(deal.over, over, "bought in the last moment stays bought")
	end)
	t.test("put aside: the clock stands still", function()
		local deal = talk()
		wrong(deal, "count")
		local before = copy(deal:view())
		deal:pause(NOW + TALK - 30); deal:pause(NOW + TALK - 20)
		deal:step(NOW + 5000); t.equal(deal.over, nil)
		deal:go(NOW + 5000); deal:go(NOW + 5010)
		t.equal(deal:view().ends, NOW + 5030, "the 30 seconds that were left")
		before.ends = NOW + 5030; t.equal(deal:view(), before, "same hearts, price and finds")
		deal:step(NOW + 5029.9); t.equal(deal.over, nil)
		deal:pause(NOW + 5029.9); deal:go(NOW + 9000); deal:step(NOW + 9000); t.equal(deal.over, nil)
		deal:step(NOW + 9000.2); t.equal(deal.over.how, "time")
		deal = talk(); deal:go(NOW + 50); t.equal(deal:view().ends, NOW + TALK, "go without pause")
		deal = talk()
		local now, talked = NOW, 0
		while not deal.over do
			now += 1; talked += 1
			deal:step(now); deal:pause(now)
			now += 500
			deal:go(now)
		end
		t.equal({ deal.over.how, talked }, { "time", TALK }, "putting it aside again and again does not win a second")
	end)
	t.test("patient: no clock at all", function()
		local deal = talk(nil, { patient = true })
		t.equal(deal:view().ends, nil)
		deal:pause(NOW); deal:go(NOW + 1); deal:step(NOW + 1e6)
		t.equal({ deal.over, deal:view().ends }, {})
		yes(deal, "buy", nil, NOW + 1e6)
	end)

	---------------------------------------------------------------- every step in every state
	t.test("every step in every state", function()
		local function start() return talk(fake({ "count", "uv" })) end
		local function found() local d = start(); d:act("wrong", { what = "count" }, NOW); return d end
		local STATES = {
			start, found,
			function() local d = found(); d:act("stamp", nil, NOW); return d end,
			function() local d = found(); d:act("refuse", nil, NOW); return d end,
			function() return found(), NOW + TALK end,
		}
		for _, q in { -- the step, and the answers: at the beginning, after a find, when he is caught, when it is over, when the time is up
			{ "wrong", { what = "count" }, true, "again", "late", "late", "late" },
			{ "wrong", { what = "color" }, true, true, "late", "late", "late" },
			{ "wrong", { what = "worn" }, true, true, "late", "late", "late" },
			{ "wrong", { what = "uv" }, "proof", "proof", "late", "late", "late" },
			{ "wrong", { what = "tier" }, "unknown", "unknown", "unknown", "late", "late" },
			{ "wrong", { what = "eyes" }, "unknown", "unknown", "unknown", "late", "late" },
			{ "wrong", { what = "" }, "unknown", "unknown", "unknown", "late", "late" },
			{ "wrong", nil, "unknown", "unknown", "unknown", "late", "late" },
			{ "test", { what = "lamp" }, true, true, "late", "late", "late" },
			{ "test", { what = "uv" }, "unknown", "unknown", "unknown", "late", "late" },
			{ "test", nil, "unknown", "unknown", "unknown", "late", "late" },
			{ "stamp", nil, "proof", true, "late", "late", "late" },
			{ "send", nil, "proof", "proof", true, "late", "late" },
			{ "cheap", nil, "proof", "proof", true, "late", "late" },
			{ "offer", { price = 60 }, true, true, "late", "late", "late" },
			{ "offer", { price = 0 }, true, true, "late", "late", "late" },
			{ "offer", nil, "unknown", "unknown", "late", "late", "late" },
			{ "buy", nil, true, true, "late", "late", "late" },
			{ "refuse", nil, true, true, "late", "late", "late" },
			{ "dance", nil, "unknown", "unknown", "unknown", "late", "late" },
			{ "__index", nil, "unknown", "unknown", "unknown", "late", "late" },
			{ "finish", nil, "unknown", "unknown", "unknown", "late", "late" },
		} do
			for i, make in STATES do
				local deal, now = make()
				if q[2 + i] == true then
					local before = copy(deal)
					yes(deal, q[1], q[2], now)
					local ok = pcall(t.equal, copy(deal), before)
					t.no(ok, q[1] .. ": yes, but nothing happened")
				else no(deal, q[2 + i], q[1], q[2], now) end
				clean(deal)
			end
		end
		local deal = start()
		t.equal({ deal:act(nil, nil, NOW) }, { false, "unknown" })
		t.equal({ deal:act({}, {}, NOW) }, { false, "unknown" })
	end)
	t.test("twice in the same moment: one trade, one reward", function()
		for _, act in { "buy", "offer", "refuse", "send", "cheap" } do
			local deal = talk(fake({ "count", "uv" }))
			if act == "send" or act == "cheap" then wrong(deal, "count"); yes(deal, "stamp"); no(deal, "late", "stamp") end
			yes(deal, act, { price = 60 }); no(deal, "late", act, { price = 60 })
			t.equal(deal:cost(act, 60), 0)
		end
		local deal = talk(fake({ "count", "uv" }), { kind = "stall" })
		wrong(deal, "count"); yes(deal, "stamp"); no(deal, "late", "stamp")
	end)

	---------------------------------------------------------------- the lesson and the two guests
	t.test("only these buttons", function()
		local names = { "count", "color", "label", "seams", "worn", "weight", "uv", "serial", "tools", "fake", "no", "offer", "buy", "send", "cheap" }
		local function step(name) -- the button -> the step behind it
			if name == "tools" then return "test", { what = "scale" } end
			if name == "fake" then return "stamp" end
			if name == "no" then return "refuse" end
			if name == "offer" then return "offer", { price = 60 } end
			if name == "buy" or name == "send" or name == "cheap" then return name end
			return "wrong", { what = name }
		end
		for _, allowed in names do
			for _, name in names do
				local deal = talk(fake({ "count", "uv" }), { only = { allowed } })
				local act, data = step(name)
				if name ~= allowed then no(deal, "only", act, data); t.equal(deal:cost(act, 60), 0)
				else
					local _, reason = deal:act(act, data, NOW)
					t.ok(reason ~= "only", name .. " is allowed")
				end
			end
		end
	end)
	t.test("the first robot of the lesson", function()
		local item = Forge.make(Random.new(1), { id = "boltbot", fake = true, tier = "Lazy", seen = { "count" }, eyes = true })
		local deal = Deal.new({ kind = "counter", item = item, tools = {}, now = NOW, rng = Random.new(1), hearts = 3, book = { count = "2 eyes" }, only = { "count", "fake", "send" }, patient = true })
		t.equal(clean(deal).book, { count = "2 eyes" })
		no(deal, "only", "buy"); no(deal, "only", "refuse"); no(deal, "only", "wrong", { what = "color" }); no(deal, "proof", "stamp")
		wrong(deal, "count"); t.equal(deal:view().found, { count = "There are 3 eyes" })
		yes(deal, "stamp"); no(deal, "only", "cheap"); yes(deal, "send")
		t.equal({ deal.over.how, deal.over.coins, deal.over.eye }, { "sent", bounty("boltbot"), Config.EYE.Lazy })
	end)
	t.test("short: one or two words for everything that he says", function()
		local function catch(d) wrong(d, "count"); yes(d, "stamp") end
		local ENDS = { -- what happens -> what he says then
			hello = function() end,
			tool = function(d) yes(d, "test", { what = "scale" }) end,
			nervous = function(d) wrong(d, "count") end,
			fine = function(d) wrong(d, "color") end,
			worn = function(d) d.item.wear = { kind = "dirty", k = 0.8, seed = 1 }; wrong(d, "worn") end,
			low = function(d) yes(d, "offer", { price = 50 }) end,
			rude = function(d) yes(d, "offer", { price = 1 }) end,
			panic = catch,
			sent = function(d) catch(d); yes(d, "send") end,
			cheapdeal = function(d) catch(d); yes(d, "cheap") end,
			deal = function(d) yes(d, "buy") end,
			bye = function(d) yes(d, "refuse") end,
			gone = function(d) for _, what in { "color", "label", "seams" } do wrong(d, what) end end,
			time = function(d) d:step(NOW + TALK) end,
			offended = function(d) d.item.fake, d.item.odd = nil, "count"; catch(d) end,
		}
		for key, play in ENDS do
			local short, long = talk(fake({ "count", "uv" }), { short = true }), talk(fake({ "count", "uv" }))
			play(short); play(long)
			t.equal(short.say, Lines.short[key], key); t.ok(said(long, key), key .. ": " .. long.say)
			t.equal({ short.hearts, short.mood }, { long.hearts, long.mood }, "only the words are different")
			if key ~= "low" then t.equal(short.ask, long.ask) end -- after a refused offer chance decides about the next price
			clean(short)
		end
	end)
	t.test("soft: a wrong tap costs no heart and no coins, everything else is as always", function()
		local deal = talk(fake({ "count", "uv" }), { soft = true })
		for _, what in { "color", "label", "seams", "worn" } do
			wrong(deal, what)
			t.equal({ deal.ask, deal.low, deal.hearts, deal.over }, { 75, 55, 3 }, what)
			t.equal(clean(deal).tried[what], true, "he sees that this line is right"); t.ok(said(deal, "fine"))
			no(deal, "again", "wrong", { what = what })
		end
		no(deal, "proof", "stamp")
		wrong(deal, "count"); t.equal({ deal.ask, deal.low, deal.hearts }, { part(75, H.flaw), part(55, H.flaw), 3 })
		yes(deal, "stamp"); yes(deal, "cheap"); t.equal({ deal.over.how, deal.over.price }, { "cheap", part(Rules.price("boltbot"), H.cheap) })
		local shoe = talk(thing({ wear = { kind = "scratched", k = 0.8, seed = 1 } }, "skyhoopster1"), { soft = true })
		wrong(shoe, "count"); wrong(shoe, "worn"); t.equal({ shoe.ask, shoe.low, shoe.hearts }, { part(75, 0.8), part(55, 0.8), 3 }, "a scratch makes it cheaper")
		yes(shoe, "offer", { price = 1 }); t.equal(shoe.hearts, 2, "an offer is no tap")
	end)
	t.test("hide and tip go along in the view, and nothing is refused because of them", function()
		local hide = { "offer", "tools", "no", "hearts" }
		local function new() return talk(fake({ "count", "uv" }), { hide = hide, tip = "fake" }) end
		local view = clean(new())
		t.equal({ view.hide, view.tip }, { hide, "fake" })
		local plain = talk():view(); t.equal({ plain.hide, plain.tip }, {}, "nobody else has them")
		local deal = new(); yes(deal, "test", { what = "scale" }); yes(deal, "offer", { price = 75 }); t.equal(deal.over.how, "bought"); t.equal(deal:view().hide, hide, "also at the end")
		deal = new(); yes(deal, "refuse")
	end)
	t.test("a fixed price at the counter", function()
		local deal = talk(fake({ "count", "uv" }), { fixed = true })
		t.equal(clean(deal).fixed, true)
		no(deal, "The price is fixed!", "offer", { price = 75 }); t.equal(deal:cost("offer", 75), 0)
		wrong(deal, "count"); wrong(deal, "color"); t.equal(deal.ask, 75)
	end)

	---------------------------------------------------------------- the stalls
	t.test("a stall: the price never moves, and nobody tells the truth", function()
		local function stall(item, o)
			o = o or {}
			o.kind, o.who, o.hearts = "stall", "Rusty", 2
			return talk(item, o)
		end
		local deal = stall(fake({ "count", "color", "uv" }))
		local view = clean(deal)
		t.equal({ view.kind, view.who, view.fixed, view.hearts, view.ask, view.ends }, { "stall", "Rusty", true, 2, 75, NOW + TALK }); t.ok(said(deal, "stall"))
		no(deal, "The price is fixed!", "offer", { price = 75 }); t.equal(deal:cost("offer", 75), 0); t.equal(deal:cost("buy"), 75)
		local hello = deal.say
		wrong(deal, "count"); t.equal({ deal.ask, deal.say }, { 75, hello }, "he does not say that it gets cheaper")
		wrong(deal, "label"); t.equal({ deal.ask, deal.hearts }, { 75, 1 }); t.ok(said(deal, "stallfine"))
		no(deal, "proof", "cheap"); no(deal, "proof", "send")
		yes(deal, "stamp")
		t.equal(deal.over, { how = "sent", coins = part(Rules.price("boltbot"), STALL.bounty), eye = Config.EYE.Decent, rep = Config.REP.sent, truth = "fake", tier = "Decent", flaws = Forge.flaws(deal.item) })
		t.equal(deal.item.state, "fake"); t.ok(said(deal, "stallfake"))
		t.equal(stall(thing(nil, "goldenboltbot")).reward, part(Rules.price("goldenboltbot"), STALL.bounty))

		deal = stall(thing({ wear = { kind = "dirty", k = 0.8, seed = 1 } }))
		wrong(deal, "worn"); t.equal(deal.ask, 75); yes(deal, "buy")
		t.equal(deal.over, { how = "bought", price = 75, coins = -75, eye = 0, rep = Config.REP.deal })
		deal = stall(fake({ "count", "uv" })); wrong(deal, "count"); yes(deal, "refuse")
		t.equal(deal.over, { how = "refused", coins = 0, eye = 0, rep = 0 }, "it stays there, so nobody tells")
		deal = stall(fake({ "count", "uv" })); wrong(deal, "color"); wrong(deal, "label")
		t.equal(deal.over, { how = "left", coins = 0, eye = 0, rep = Config.REP.gone }); t.ok(said(deal, "stallgone"))
		deal = stall(fake({ "count", "uv" })); deal:step(NOW + TALK)
		t.equal(deal.over, { how = "time", coins = 0, eye = 0, rep = 0 }); t.ok(said(deal, "bye"), "a keeper has no bus to catch")

		local rng, sum = Random.new(8), 0
		for _ = 1, 1500 do sum += Deal.new({ kind = "stall", item = thing(nil, "aibark"), tools = {}, now = NOW, rng = rng }).ask / Rules.price("aibark") end
		t.near(sum / 1500, (STALL.price[1] + STALL.price[2]) / 2, 0.01, "price of a stall")
	end)
	t.test("two people look at the same thing", function()
		local item = fake({ "count", "uv" })
		local a, b = talk(item, { kind = "stall" }), talk(item, { kind = "stall", rng = Random.new(6) })
		local before = copy(b:view())
		yes(a, "test", { what = "scale" }); wrong(a, "count"); yes(a, "stamp")
		t.equal(b:view(), before, "nobody sees what the other one found")
	end)

	---------------------------------------------------------------- secrets
	t.test("real or fake: whatever he does, he sees the same until the truth is out", function()
		local rng = Random.new(12)
		local function one(list) return list[rng:NextInteger(1, #list)] end
		local STEPS = { "wrong", "wrong", "wrong", "test", "test", "offer", "offer", "stamp", "send", "cheap", "buy", "refuse" }
		for seed = 1, 3000 do
			local odd = seed % 2 == 0 -- a Factory Error and a fake with the same mistake. Otherwise a real one and a fake, and he never points at the mistake
			local rows = { "count", "color", "label", "worn", "weight", "serial", odd and "seams" or nil }
			local kind = one({ "counter", "stall" })
			local function new(item) return Deal.new({ kind = kind, item = item, tools = ALL, now = NOW, rng = Random.new(seed) }) end
			local a, b = new(thing({ odd = odd and "seams" or nil })), new(fake({ "seams", "uv" }))
			t.equal(b:view(), a:view(), "the first view")
			for _ = 1, 12 do
				local act = one(STEPS)
				if act == "stamp" and a.found.seams then break end -- here the truth comes out
				local data = { what = act == "test" and one({ "scale", "book" }) or one(rows), price = rng:NextInteger(30, 90) } -- never the lamp, it shows the difference
				t.equal({ b:cost(act, data.price), b:act(act, data, NOW) }, { a:cost(act, data.price), a:act(act, data, NOW) }, act)
				local x, y = a:view(), b:view()
				if x.over and x.over.truth then -- he did not buy, so now he learns it
					t.equal({ x.over.truth, y.over.truth }, { odd and "odd" or "real", "fake" })
					for _, v in { x, y } do v.over.truth, v.over.tier, v.over.flaws = nil, nil, nil end
				end
				t.equal(y, x, act)
			end
			t.breathe()
		end
	end)
	t.test("wild players: 5,000 talks with random words", function()
		local rng = Random.new(77)
		local function one(list) return list[rng:NextInteger(1, #list)] end
		local ACTS = { "wrong", "wrong", "wrong", "wrong", "wrong", "test", "test", "stamp", "stamp", "send", "cheap", "offer", "offer", "buy", "refuse", "dance", "" }
		local WHATS = { "count", "color", "label", "seams", "worn", "weight", "uv", "serial", "scale", "lamp", "book", "tier", "eyes", "" }
		local PRICES = { 0, 1, 30, 45, 55, 60, 75, 300, 900, 1e12 }
		local ends = {}
		for _ = 1, 5000 do
			local stall, tools = rng:NextNumber() < 0.35, {}
			for _, q in Config.TOOLS do if rng:NextNumber() < 0.6 then tools[q.id] = true end end
			local item = stall and Forge.stall(rng, rng:NextNumber() < 0.3) or Forge.customer(rng, { level = 2, tools = tools, rich = 1, rank = 2 })
			local soft = rng:NextNumber() < 0.3 or nil
			local deal = Deal.new({ kind = stall and "stall" or "counter", item = item, tools = tools, now = NOW, rng = rng, hearts = rng:NextInteger(1, 4), soft = soft, short = rng:NextNumber() < 0.3 or nil })
			local first, now = deal.ask, NOW
			for _ = 1, 80 do
				local act, data = one(ACTS), { what = one(WHATS), price = one(PRICES) }
				local cost, before = deal:cost(act, data.price), copy(deal)
				local ok, reason = deal:act(act, data, now)
				if soft and act == "wrong" then t.ok(deal.hearts == before.hearts and deal.ask <= before.ask and not deal.over, "a wrong tap has cost something") end
				if ok then t.ok((cost > 0) == (deal.over ~= nil and (deal.over.how == "bought" or deal.over.how == "cheap")) and (cost == 0 or deal.over.price == cost and deal.over.coins == -cost), "cost and price do not fit")
				else t.ok(type(reason) == "string"); t.equal(copy(deal), before, "something changed after a no") end
				local view = clean(deal)
				if stall then t.equal(deal.ask, first, "the price of a stall has moved") end
				if deal.over then break end
				for what in view.found do t.ok(what == "worn" and item.wear or Forge.flaws(item)[what], "found something that is not there") end
				t.equal(view.tests, Forge.tests(item, view.tests))
				if rng:NextNumber() < 0.1 then deal:pause(now); now += 500; deal:go(now) end
				now += rng:NextNumber() * 12
				deal:step(now)
				if deal.over then break end
			end
			local o = deal.over
			t.ok(o, "never ended")
			ends[(stall and "stall " or "") .. o.how] = (ends[(stall and "stall " or "") .. o.how] or 0) + 1
			local tells = o.how == "sent" or not stall and o.how ~= "bought"
			t.equal(o.truth, tells and (item.fake and "fake" or item.odd and "odd" or "real") or nil, "truth")
			local all = Forge.flaws(item)
			all.worn = item.wear and item.wear.kind or nil
			t.equal({ o.tier, o.flaws }, { tells and item.fake and item.fake.tier or nil, tells and all or nil }, "tier and flaws")
			t.equal(o.uid or o.slot, nil, "these come from Desk")
			t.equal(item.state, (o.how == "sent" or o.how == "cheap") and "fake" or nil)
			t.breathe()
		end
		for _, how in { "bought", "cheap", "sent", "refused", "left", "time", "stall bought", "stall sent", "stall refused", "stall left", "stall time" } do t.ok(ends[how], how .. " never happened") end
		t.log("how 5,000 wild talks ended:", ends)
	end)

	---------------------------------------------------------------- the money
	local function book(id, what, value) -- does the tool show what the Guidebook says?
		local q = Catalog.items[id]
		if what == "weight" then return value == Rules.weight(q.weight[1]) end
		if what == "uv" then return value.mark == q.uv.mark and value.at == q.uv.at end
		return q.serial[1] == "" and value == "" or q.serial[1] ~= "" and string.sub(value, 1, #q.serial[1] + 1) == q.serial[1] .. "-"
	end
	local function haggle(deal, k) -- offers so much of the price again and again, with his last heart he pays what is asked
		while not deal.over and deal.hearts > 1 do deal:act("offer", { price = part(deal.ask, k) }, NOW) end
		deal:act("buy", nil, NOW)
	end
	local PART = 0.8
	local function sharp(deal, item, tools) -- perfect eyes. -> true when he knows that it is a Factory Error
		local mistakes, mark = 0, false
		for _, what in Config.SEEN do if item.fake and item.fake[what] or item.odd == what then deal:act("wrong", { what = what }, NOW); mistakes += 1 end end
		if item.wear then deal:act("wrong", { what = "worn" }, NOW) end
		local hidden = 0
		for _, q in Config.TOOLS do
			if tools[q.id] then
				deal:act("test", { what = q.id }, NOW)
				if not book(item.id, q.finds, deal.tests[q.finds]) then deal:act("wrong", { what = q.finds }, NOW); hidden += 1 elseif q.finds == "uv" then mark = true end
			end
		end
		local level = Catalog.items[item.id].level
		if mistakes == 1 and mark and (level == "Common" or level == "Rare") then haggle(deal, PART) return true end -- nothing dearer can be a Factory Error
		if mistakes + hidden > 0 then deal:act("stamp", nil, NOW); deal:act("send", nil, NOW) else haggle(deal, PART) end
		return false
	end
	local function blind(deal, item) -- taps row after row until one heart is left. Found something: stamp. Otherwise he buys if it is not dearer than it looks
		for _, what in { "count", "color", "label", "seams", "worn" } do if deal.hearts > 1 then deal:act("wrong", { what = what }, NOW) end end
		if deal:act("stamp", nil, NOW) then deal:act("send", nil, NOW)
		else deal:act(deal.ask <= Rules.price(item.id) * (deal.found.worn and item.wear.k or 1) and "buy" or "refuse", nil, NOW) end
	end
	local PLAYERS = {
		{ "a buys all", function(deal) deal:act("buy", nil, NOW) end },
		{ "b haggles, buys all", function(deal) haggle(deal, PART) end },
		{ "c perfect eyes", sharp },
		{ "d taps blindly", blind },
	}
	t.test("study: what different players earn", function()
		local n = 5000
		t.log("MONEY, average per customer: coins (without Factory Errors) and reputation. " .. n .. " customers each, offers " .. PART * 100 .. "% of the price")
		for _, o in { { "shop 1, no tools", 1, {} }, { "shop 1, scale", 1, { scale = true } }, { "shop 1, all tools", 1, ALL }, { "shop 2, all tools", 2, ALL } } do
			local line = {}
			for _, p in PLAYERS do
				local rng, last, coins, odd, rep, value = Random.new(500), nil, 0, 0, 0, 0
				for _ = 1, n do
					local item = Forge.customer(rng, { level = o[2], tools = o[3], rich = 1, rank = 1, last = last })
					last = item.id
					local price = Rules.price(item.id)
					local deal = Deal.new({ kind = "counter", item = item, tools = o[3], now = NOW, rng = rng })
					local knows = p[2](deal, item, o[3])
					local win = deal.over.coins
					if deal.over.how == "bought" then win += item.fake and price * Config.FAKE_WORTH or price * (item.wear and item.wear.k or 1) end
					if knows and deal.over.how == "bought" then odd += win + price * (Config.ODD.times - (item.wear and item.wear.k or 1)) else coins += win end
					rep += deal.over.rep; value += price
					t.breathe()
				end
				table.insert(line, string.format("%s: %+.1f (%+.1f) = %+.0f%% of V, rep %+.2f", p[1], (coins + odd) / n, coins / n, 100 * coins / value, rep / n))
			end
			t.log(o[1] .. "\n    " .. table.concat(line, "\n    "))
		end
		local line = {}
		for _, k in { 0.65, 0.7, 0.75, 0.8, 0.85, 0.9 } do
			local rng, paid = Random.new(600), 0
			for _ = 1, 3000 do
				local deal = Deal.new({ kind = "counter", item = thing(), tools = {}, now = NOW, rng = rng })
				haggle(deal, k)
				paid += deal.over.price
			end
			table.insert(line, string.format("%d%%: %.1f", k * 100, paid / 3000))
			t.breathe()
		end
		t.log("a real Common thing costs on average, when he offers so much of the price: " .. table.concat(line, "   "))
	end)
end
