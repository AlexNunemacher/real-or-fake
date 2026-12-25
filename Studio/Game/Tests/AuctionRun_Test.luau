--[[
	Tests of Server/AuctionRun (the rules of the show) and Server/Bots (the computer bidders).
	The last part is a study of the money: how high the bids go and what an evening brings. Read it before you change Config.LOT, AUCTION or BOTS.
]]
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game

return function(t)
	local Config, Catalog, Rules, Lines = require(Game.Config), require(Game.Catalog), require(Game.Rules), require(Game.Lines)
	local AuctionRun, Bots, Forge, Live = require(Server.AuctionRun), require(Server.Bots), require(Server.Forge), require(Server.Live)
	local Fake = require(script.Parent.Fake)
	local LOT, AUCTION, BOTS, ROW, EYE = Config.LOT, Config.AUCTION, Config.BOTS, Config.AUCTION.row, Config.EYE
	local NOW, V = 1000, Rules.price("boltbot")
	local ANN, BEN, CAT, DAN = 101, 102, 103, 104
	local NAMES = { [ANN] = "Ann", [BEN] = "Ben", [CAT] = "Cat", [DAN] = "Dan" }
	local OWN, TOP = "This is your own item!", "You are the highest bidder!"

	---------------------------------------------------------------- a show for tests
	local function person(id, purse, tests) return { id = id, name = NAMES[id], spot = id - 100, purse = purse or 1000, tests = tests or AUCTION.tests } end
	local function computer(n) return { id = "bot" .. n, name = "Computer " .. n, bot = true, look = "bear_1", purse = math.huge, tests = 0 } end
	local function some(...) -- some(ANN, "bot1") -> people
		local out = {}
		for i, id in { ... } do out[i] = type(id) == "number" and person(id) or computer(string.sub(id, 4)) end
		return out
	end
	local function thing(o) -- a perfect real Boltbot. o = what is different
		o = o or {}
		o.id, o.fake, o.wear = o.id or "boltbot", o.fake or false, o.wear or false
		return Forge.make(Random.new(7), o)
	end
	local function fake(tier) return thing({ fake = true, tier = tier or "Decent" }) end

	local SECRET = { "truth", "tier", "flaws", "busted", "fooled", "caught", "price", "winner", "winnerId", "said", "ran" }
	local MINE = { "right", "eye", "coins", "won" }
	local function clean(run) -- what people get now holds nothing that they may not know
		local view, over = run:view(), run.lot and run.lot.result
		t.equal(Fake.secret(view), nil)
		if not over then for _, k in SECRET do t.equal(view[k], nil, k .. " before the stamp") end end
		for _, p in run.people do
			local mine = run:mine(p.id)
			t.equal(Fake.secret(mine), nil)
			if mine and not over then for _, k in MINE do t.equal(mine[k], nil, k .. " before the stamp") end end
		end
		return view
	end

	-- lots = { { item = ... }, ... }   o = { id, seed, finish, bots = true (they play too) }
	-- heard = { { what, when }, ... }  results = one of every stamp
	local function show(lots, people, o)
		o = o or {}
		local s = { now = NOW, heard = {}, results = {}, rng = Random.new(o.seed or 1), bots = o.bots }
		s.run = AuctionRun.new({
			id = o.id or "big", of = #lots, people = people, rng = s.rng, now = NOW, finish = o.finish or o.bots and Bots.finish or function() end,
			next = function(n) return lots[n] end,
			on = function(what, data)
				table.insert(s.heard, { what, s.now })
				if what == "stamp" then table.insert(s.results, data) end
				clean(s.run)
			end,
		})
		return s, s.run
	end
	local function step(s, seconds) -- one step, so many seconds after the last one
		s.now += seconds or 0.2
		s.run:step(s.now)
		if s.bots then Bots.step(s.run, s.rng, s.now) end
		clean(s.run)
	end
	local function wait(s, seconds) for _ = 1, math.round(seconds * 5) do step(s) end end
	local function to(s, stage) while s.run.stage ~= stage do step(s, math.max(s.run.ends - s.now, 0) + 0.01) end end -- the shortest way there
	local function stamp(s) -- the stamp of this lot falls -> result
		to(s, "reveal")
		step(s, LOT.STAMP + 0.01)
		return s.results[#s.results]
	end
	local function onward(s) -- to the next lot, or until all is over
		local n = s.run.n
		while s.run.n == n and s.run.stage ~= "over" do step(s, math.max(s.run.ends - s.now, 0) + 0.01) end
	end
	local function begun(lots, people, o) local s, run = show(lots, people, o); step(s); return s, run end -- the first lot stands on the table
	local function bidding(lots, people, o) local s, run = begun(lots, people, o); to(s, "bid"); return s, run end
	local function names(s) local out = {}; for i, q in s.heard do out[i] = q[1] end return table.concat(out, " ") end

	local function yes(wanted, ok, answer) t.equal({ ok, answer }, { true, wanted }) end
	local function no(reason, ok, answer) t.equal({ ok, answer }, { false, reason }) end
	local function quiet(s, fn) -- nothing may happen
		local before, view = #s.heard, s.run:view()
		fn()
		t.equal(#s.heard, before, "nobody has to hear of it"); t.equal(s.run:view(), view)
	end

	---------------------------------------------------------------- the stages
	t.test("16 seconds looking, 12 seconds bids, 8 seconds with the stamp after 3, then the next lot", function()
		local s, run = show({ { item = thing() }, { item = fake() } }, some(ANN))
		t.equal({ run.stage, run.n }, { "wait", 0 }); t.equal(#s.heard, 0, "nothing before the first step")
		local all, want = LOT.INSPECT + LOT.BID + LOT.REVEAL, {}
		for n = 0, 1 do
			for _, q in { { "lot", 0 }, { "change", LOT.INSPECT }, { "change", LOT.INSPECT + LOT.BID }, { "stamp", LOT.INSPECT + LOT.BID + LOT.STAMP } } do table.insert(want, { q[1], n * all + q[2] }) end
		end
		table.insert(want, { "over", 2 * all })
		wait(s, 2 * all + 5)
		t.equal(#s.heard, #want, names(s))
		for i, q in want do
			t.equal(s.heard[i][1], q[1])
			t.near(s.heard[i][2] - NOW, q[2] + 0.1 * i, 0.1 * i + 0.11, i .. ". " .. q[1]) -- every stage can end one step late
		end
		t.equal({ run.stage, run.n, run.lot }, { "over", 2 }); t.equal(run:view().stage, "over"); t.equal(run:mine(ANN), nil)
		quiet(s, function() wait(s, 60) end)
	end)
	t.test("the view says everything about the lot", function()
		local s, run = begun({ { item = thing(), seller = BEN }, { item = thing({ id = "goldenboltbot" }), special = true, line = "The big one!" } }, some(ANN, BEN, "bot1"))
		local small, big = Rules.nextBids("boltbot")
		t.equal(run:view(), {
			run = "big", n = 1, of = 2, stage = "inspect", ends = s.now + LOT.INSPECT, id = "boltbot", level = "Common", seller = "Ben", sellerId = BEN, bids = 0, small = small, big = big, calls = 0, callers = 2,
			people = { { id = ANN, name = "Ann", spot = 1 }, { id = BEN, name = "Ben", spot = 2 }, { id = "bot1", name = "Computer 1", look = "bear_1" } },
		})
		t.equal(run:mine(ANN), { run = "big", n = 1, tests = {}, left = AUCTION.tests, purse = 1000, row = 0, next = ROW[1] })
		local mine = run:mine(BEN)
		t.equal({ mine.mine, #mine.lines, run:mine(ANN).lines }, { true, 3 })
		to(s, "bid"); yes(big, run:bid(ANN, big)); mine = run:mine(ANN)
		local view = run:view()
		small, big = Rules.nextBids("boltbot", view.top)
		t.equal({ view.top, view.topName, view.topId, view.bids, view.small, view.big, view.calls }, { run.lot.top, "Ann", ANN, 1, small, big, 1 })
		t.equal({ mine.lead, mine.call }, { true, "real" })
		onward(s); view = run:view()
		t.equal({ view.id, view.level, view.special, view.line, view.seller, view.sellerId, view.top, view.calls }, { "goldenboltbot", Catalog.items.goldenboltbot.level, true, "The big one!", nil, nil, nil, 0 })
	end)
	t.test("a server that sleeps for 30 seconds skips nothing", function()
		local s, run = begun({ { item = thing() }, { item = thing() } }, some(ANN))
		for _, q in { { "bid", LOT.BID }, { "reveal", LOT.REVEAL } } do
			step(s, 30)
			t.equal(run.stage, q[1]); t.near(run.ends, s.now + q[2])
		end
		step(s, 30); t.equal({ #s.results, run.n, run.stage }, { 1, 1, "reveal" }, "first the stamp")
		wait(s, 1.8); t.equal(run.n, 1, "everybody can see it"); wait(s, 0.4); t.equal({ run.n, run.stage }, { 2, "inspect" }); t.near(run.ends, s.now + LOT.INSPECT, 0.21)
	end)
	t.test("nobody comes: the stage waits 30 seconds, then there is no auction", function()
		for _, people in { {}, some("bot1", "bot2") } do
			local s, run = show({ { item = thing() } }, people)
			local view = run:view()
			t.equal({ view.stage, view.n, view.of, view.ends, #view.people, view.id }, { "wait", 0, 1, NOW + Config.DAY.WAIT, #people })
			wait(s, Config.DAY.WAIT - 0.4); t.equal({ run.stage, #s.heard }, { "wait", 0 })
			wait(s, 0.6); t.equal({ run.stage, names(s), run.n }, { "over", "over", 0 }); t.equal(run:results(), {})
		end
	end)
	t.test("he comes in the last second: the show begins", function()
		local s, run = show({ { item = thing() } }, {})
		wait(s, 10); run:join(person(BEN)); run:leave(BEN); wait(s, 1); t.equal(run.stage, "wait", "he was only here for a moment")
		wait(s, Config.DAY.WAIT - 12); run:join(person(ANN)); step(s)
		t.equal({ run.stage, run.n }, { "inspect", 1 }); t.near(run.ends, s.now + LOT.INSPECT); t.ok(run:mine(ANN))
	end)

	---------------------------------------------------------------- who takes part
	t.test("who comes while they look plays at once, later he plays from the next lot on", function()
		local s, run = begun({ { item = thing() }, { item = fake() } }, some(ANN))
		run:join(person(BEN)); t.equal(run:mine(BEN).left, AUCTION.tests); yes("fake", run:call(BEN, true)); t.equal(run:view().callers, 2)
		to(s, "bid"); run:join(person(CAT))
		t.equal(run:mine(CAT), nil); no("late", run:call(CAT, false)); no("late", run:bid(CAT, 25)); no("late", run:test(CAT, "scale")); no("late", run:skip(CAT))
		t.equal({ run:view().callers, #run:view().people, #run.people }, { 2, 2, 3 }, "he is not in this lot")
		stamp(s); run:join(person(DAN)); t.equal(run:mine(DAN), nil)
		t.equal(s.results[1].right, { [BEN] = false }, "Cat has not missed a call")
		onward(s)
		for _, id in { ANN, BEN, CAT, DAN } do t.equal(run:mine(id).n, 2) end
		t.equal(run:view().callers, 4)
	end)
	t.test("somebody comes in the last lot", function()
		local s, run = begun({ { item = fake() } }, some(ANN))
		run:join(person(BEN)); yes("fake", run:call(BEN, true))
		to(s, "bid"); run:join(person(CAT)); stamp(s); run:join(person(DAN))
		t.equal(s.results[1].coins, { [BEN] = ROW[1] }); t.equal({ run:mine(CAT), run:mine(DAN) }, {})
		onward(s); t.equal(run.stage, "over"); run:join(person(DAN)); t.equal(run:mine(DAN), nil); step(s); t.equal(run.stage, "over")
	end)
	t.test("who goes and comes back has the same purse, tests, call and row", function()
		local s, run = begun({ { item = thing() }, { item = thing() } }, some(ANN, BEN))
		to(s, "bid"); yes(40, run:bid(ANN, 40)); stamp(s); onward(s)
		yes((Forge.read(thing(), "weight")), run:test(ANN, "scale")); yes("real", run:call(ANN, false))
		local before = run:mine(ANN)
		t.equal({ before.purse, before.left, before.call, before.row }, { 960, AUCTION.tests - 1, "real", 1 })
		run:leave(ANN); t.equal(run:mine(ANN), nil)
		run:join({ id = ANN, name = "Ann", spot = 7, purse = 99999, tests = 99 }); t.equal(run:mine(ANN), before)
		local here = 0
		for _, p in run:view().people do if p.id == ANN then here += 1; t.equal(p.spot, 7, "a new stand") end end
		t.equal(here, 1)
		run:gone(ANN); run:join({ id = ANN, name = "Ann", spot = 3, purse = 99999, tests = 99 }); t.equal(run:mine(ANN), before, "also when he was not even on the server")
		t.equal(stamp(s).right[ANN], true)
	end)
	t.test("who goes away: his bid and his call stay", function()
		local s, run = begun({ { item = fake() }, { item = thing() } }, some(ANN, BEN, CAT))
		run:call(BEN, true); run:call(CAT, true); run:leave(CAT)
		t.equal({ run:view().calls, run:view().callers }, { 2, 3 })
		t.equal(run:view().people[3], { id = CAT, name = "Cat" }, "nobody stands at his place")
		to(s, "bid"); run:bid(ANN, 25); run:leave(ANN)
		no("late", run:bid(ANN, 30)); no("late", run:call(ANN, true)); no("late", run:test(ANN, "scale")); no("late", run:skip(ANN)); no("late", run:line(ANN, 1))
		t.equal({ run:view().topId, run:view().topName }, { ANN, "Ann" })
		local r = stamp(s)
		t.equal(r.busted, true, "two against one: Cat counts too"); t.equal(r.coins, { [BEN] = ROW[1], [CAT] = ROW[1] })
		onward(s); t.equal({ #run:view().people, run:view().callers }, { 1, 1 })
	end)
	t.test("he leads, goes to his shop and still gets it", function()
		local s, run = bidding({ { item = thing() }, { item = thing() } }, some(ANN, BEN))
		run:bid(ANN, 30); run:leave(ANN)
		local r = stamp(s)
		t.equal({ r.winner, r.price }, { ANN, 30 })
		run:join(person(ANN)); t.equal({ run:mine(ANN).purse, run:mine(ANN).won }, { 970, true })
	end)
	t.test("coming and going twice changes nothing", function()
		local s, run = begun({ { item = thing() } }, some(ANN, BEN))
		run:join(person(ANN)); run:join(person(ANN)); t.equal(#run.people, 2)
		run:leave(ANN); t.equal(#run.people, 1)
		quiet(s, function() run:leave(ANN); run:leave(999); run:gone(999); run:gone(ANN); run:gone(ANN) end)
	end)

	---------------------------------------------------------------- tests
	t.test("two tests for every thing, with any tool. The same tool again costs nothing", function()
		local item = thing({ fake = true, tier = "Lazy", seen = { "count", "color", "label" } })
		item.fake.weight, item.fake.uv, item.fake.serial = true, 1, nil
		local s, run = begun({ { item = item }, { item = item } }, { person(ANN), person(BEN, 1000, 3) })
		no("unknown", run:test(ANN, "hammer")); no("unknown", run:test(ANN, "weight")); no("unknown", run:test(ANN, "__index")); no("unknown", run:test(ANN, "")); no("unknown", run:test(ANN))
		yes((Forge.read(item, "weight")), run:test(ANN, "scale")); t.equal(select("#", run:test(ANN, "scale")), 2, "it does not say what is wrong")
		t.equal(run:mine(ANN).left, 1); yes((Forge.read(item, "uv")), run:test(ANN, "lamp")); t.equal(run:mine(ANN).left, 0)
		quiet(s, function() yes((Forge.read(item, "weight")), run:test(ANN, "scale")) end)
		no("No more tests for this item!", run:test(ANN, "book"))
		t.equal(run:mine(ANN).tests, Forge.tests(item, { weight = true, uv = true })); t.equal(run:mine(BEN).tests, {})
		for _, tool in { "scale", "lamp", "book" } do t.ok(run:test(BEN, tool), "popcorn") end
		t.equal(run:mine(BEN).left, 0)
		to(s, "reveal"); no("late", run:test(ANN, "scale")); no("late", run:test(ANN, "book"))
		onward(s); t.equal({ run:mine(ANN).left, run:mine(BEN).left, run:mine(ANN).tests }, { 2, 3, {} })
		to(s, "bid"); t.ok(run:test(ANN, "book"), "also while they bid")
	end)
	t.test("nobody has to test his own thing", function()
		local s, run = begun({ { item = fake(), seller = ANN } }, some(ANN, BEN))
		no(OWN, run:test(ANN, "scale")); t.equal(run:mine(ANN).left, AUCTION.tests); t.equal(#s.heard, 1)
	end)

	---------------------------------------------------------------- calls
	t.test("a call is secret and can be changed until the stamp", function()
		local s, run = begun({ { item = fake() }, { item = thing() } }, some(ANN, BEN))
		yes("real", run:call(ANN, false)); t.equal({ run:view().calls, run:view().callers }, { 1, 2 }); t.equal(run:mine(ANN).call, "real"); t.equal(run:mine(BEN).call, nil)
		yes("fake", run:call(ANN, true)); t.equal(run:view().calls, 1)
		quiet(s, function() yes("fake", run:call(ANN, true)) end)
		to(s, "bid"); yes("real", run:call(ANN, false))
		to(s, "reveal"); yes("fake", run:call(ANN, true)); yes("fake", run:call(BEN, true)); wait(s, LOT.STAMP - 0.4); yes("real", run:call(BEN, false))
		wait(s, 0.8); t.equal(#s.results, 1); no("late", run:call(ANN, false)); no("late", run:call(BEN, true))
		t.equal(run:view().said, { [ANN] = "fake", [BEN] = "real" })
		onward(s); t.equal({ run:view().calls, run:mine(ANN).call }, { 0 })
	end)
	t.test("nobody calls on his own thing, and strangers do nothing at all", function()
		local s, run = show({ { item = thing(), seller = ANN } }, some(ANN, BEN))
		no("late", run:call(ANN, true)); no("late", run:bid(ANN, 25)); no("late", run:skip(ANN)); no("late", run:line(ANN, 1)); no("late", run:test(ANN, "scale"))
		step(s); no(OWN, run:call(ANN, true)); no(OWN, run:call(ANN, false)); t.equal(run:view().callers, 1)
		quiet(s, function() no("late", run:call(999, true)); no("late", run:call(tostring(BEN), true)); no("late", run:bid(999, 25)); no("late", run:skip(999)) end)
		onward(s); no("late", run:call(BEN, true)); no("late", run:bid(BEN, 25)); no("late", run:skip(BEN)); no("late", run:test(BEN, "scale"))
	end)

	---------------------------------------------------------------- bids
	t.test("every price from the small to the big one that looks like a price is good, all others are not", function()
		for _, top in { 0, Rules.firstBid("boltbot"), 48, 55, V, V * 2 - 5, V * 2 } do -- 0: nobody has bid
			local small, big = Rules.nextBids("boltbot", top > 0 and top or nil)
			local good = 0
			for price = -1, V * 2 + 30, 0.5 do
				local s, run = bidding({ { item = thing() } }, some(ANN, BEN))
				if top > 0 then run.lot.top, run.lot.topId = top, BEN end
				local ok, why = run:bid(ANN, price)
				t.equal(ok, small ~= nil and price >= small and price <= big and Rules.round(price) == price, top .. " -> " .. price)
				if ok then good += 1 else t.equal(why, "late"); t.equal(run.lot.topId, top > 0 and BEN or nil) end
			end
			t.ok(good >= (small and 2 or 0) or small == big); t.breathe()
			local _, run = bidding({ { item = thing() } }, some(ANN, BEN))
			if top > 0 then run.lot.top, run.lot.topId = top, BEN end
			t.equal({ run:next(ANN) }, { small, big }, "next")
			for _, price in { -5, 0, 1e12, 0 / 0, math.huge, -math.huge } do no("late", run:bid(ANN, price)) end
		end
	end)
	t.test("two press the same price in the same moment: the second is late", function()
		local s, run = bidding({ { item = thing() } }, some(ANN, BEN))
		yes(25, run:bid(ANN, 25)); no("late", run:bid(BEN, 25)); t.equal({ run.lot.topId, run.lot.bids }, { ANN, 1 })
		local small = Rules.nextBids("boltbot", 25)
		no("late", run:bid(BEN, small - 1)); yes(small, run:bid(BEN, small)); no("late", run:bid(ANN, small))
	end)
	t.test("bids only while they bid", function()
		local s, run = begun({ { item = thing() } }, some(ANN))
		no("late", run:bid(ANN, 25)); t.equal(run:next(ANN), nil); to(s, "bid"); t.ok(run:next(ANN)); to(s, "reveal"); no("late", run:bid(ANN, 25)); t.equal(run:next(ANN), nil)
	end)
	t.test("who bids says REAL. Who leads cannot bid again and cannot call FAKE", function()
		local s, run = begun({ { item = thing() } }, some(ANN, BEN))
		run:call(ANN, true); to(s, "bid")
		yes(25, run:bid(ANN, 25)); t.equal({ run:mine(ANN).call, run:mine(ANN).lead, run:view().calls }, { "real", true, 1 })
		no(TOP, run:bid(ANN, 30)); no(TOP, run:bid(ANN, 25)); no(TOP, run:call(ANN, true)); yes("real", run:call(ANN, false)); t.equal(run:next(ANN), nil)
		yes(30, run:bid(BEN, 30)); t.equal({ run:mine(ANN).lead, run:mine(BEN).lead, run:view().calls }, { nil, true, 2 })
		yes("fake", run:call(ANN, true)); t.ok(run:next(ANN)); no(TOP, run:call(BEN, true))
		to(s, "reveal"); no(TOP, run:call(BEN, true)); t.equal(stamp(s).right, { [ANN] = false, [BEN] = true })
	end)
	t.test("nobody bids on his own thing", function()
		local s, run = bidding({ { item = thing(), seller = ANN } }, some(ANN, BEN))
		no(OWN, run:bid(ANN, 25)); t.equal(run:next(ANN), nil); run:bid(BEN, 25); no(OWN, run:bid(ANN, 30)); t.equal(run.lot.topId, BEN)
	end)
	t.test("a bid stops at 2 x V", function()
		local s, run = bidding({ { item = thing() } }, some(ANN, BEN))
		local who, last = ANN, nil
		for _ = 1, 40 do
			local _, big = run:next(who)
			if not big then break end
			yes(big, run:bid(who, big)); last = big
			who = who == ANN and BEN or ANN
		end
		t.equal({ last, run:view().small, run:view().big }, { V * AUCTION.most }); no("late", run:bid(who, last + 5))
	end)
	t.test("the purse is for all lots together", function()
		local s, run = bidding({ { item = thing() }, { item = thing() } }, { person(ANN, 108), person(BEN) })
		yes(50, run:bid(ANN, 50)); t.equal(run:mine(ANN).purse, 108, "it is only a bid"); stamp(s); t.equal(run:mine(ANN).purse, 58)
		onward(s); to(s, "bid"); yes(48, run:bid(BEN, 48))
		t.equal({ run:next(ANN) }, { 55, 55 }, "he cannot pay the big step, that is 60"); no("That is more than you can spend!", run:bid(ANN, 60)); yes(55, run:bid(ANN, 55)); yes(60, run:bid(BEN, 60))
		t.equal(run:next(ANN), nil); no("That is more than you can spend!", run:bid(ANN, 65)); stamp(s); t.equal(run:mine(ANN).purse, 58, "outbid: he keeps his coins"); t.equal(run:mine(BEN).purse, 940)
	end)
	t.test("too poor for the first bid", function()
		for purse, small in { [0] = 0, [24] = 0, [25] = 25, [26] = 26 } do
			local _, run = bidding({ { item = thing() } }, { person(ANN, purse) })
			t.equal({ run:next(ANN) }, small > 0 and { 25, small } or {}, purse .. " coins")
			t.equal((run:bid(ANN, 25)), small > 0)
		end
	end)
	t.test("the price of what he can spend looks like a price", function()
		for purse = 1500, 2600, 7 do
			local _, run = bidding({ { item = thing({ id = "goldenboltbot" }) } }, { person(ANN, purse) })
			local small, big = run:next(ANN)
			if small then t.ok(big <= purse and big >= small and Rules.round(big) == big); yes(big, run:bid(ANN, big)) end
		end
	end)
	t.test("a bid in the last 3 seconds gives 3 more, but never more than 6 in one lot", function()
		local s, run = bidding({ { item = thing() }, { item = thing() } }, some(ANN, BEN))
		local ends = run.ends
		step(s, LOT.BID - LOT.LATE - 0.5); run:bid(ANN, 25); t.equal(run.ends, ends, "early enough")
		step(s, 1); run:bid(BEN, 30); t.near(run.ends, ends + LOT.LATE)
		run:bid(ANN, 35); t.near(run.ends, ends + LOT.LATE, 1e-6, "there are more than 3 seconds again")
		step(s, run.ends - s.now - 0.1); run:bid(BEN, 40); t.near(run.ends, ends + LOT.LATE_MOST, 1e-6, "in the last moment")
		step(s, run.ends - s.now - 0.1); yes(45, run:bid(ANN, 45)); t.near(run.ends, ends + LOT.LATE_MOST, 1e-6, "no more now")
		t.equal(run.stage, "bid"); step(s, 0.2); t.equal({ run.stage, run.lot.topId }, { "reveal", ANN }); no("late", run:bid(BEN, 50))
		onward(s); to(s, "bid"); ends = run.ends; step(s, LOT.BID - 1); run:bid(ANN, 25); t.near(run.ends, ends + LOT.LATE, 1e-6, "a new lot, a new time")
	end)

	---------------------------------------------------------------- the stamp
	t.test("which calls count", function()
		local PLAYERS, COMPUTERS = { BEN, CAT, DAN }, { "bot1", "bot2", "bot3", "bot4" }
		local function say(run, ids, words)
			local n = { R = 0, F = 0 }
			for i = 1, #words do
				local w = string.sub(words, i, i)
				t.ok(run:call(ids[i], w == "F")); n[w] += 1
			end
			return n
		end
		-- whose thing it is (nil = the game's), what the players call, what the computers call -> is it busted?
		for _, q in {
			{ nil, "RFF", "", true }, { nil, "RRF", "", false }, { nil, "RF", "", false }, { nil, "", "", false }, { nil, "", "FFR", true }, { nil, "", "FR", false }, { nil, "F", "", true },
			{ nil, "R", "FF", true }, { nil, "F", "RR", false }, { nil, "FF", "RR", false },
			{ ANN, "RFF", "RRRR", true }, { ANN, "R", "FFFF", false }, { ANN, "F", "RRRR", true }, { ANN, "RRF", "FFFF", false },
			{ ANN, "RF", "F", true }, { ANN, "RF", "R", false }, { ANN, "RF", "RF", false }, { ANN, "RF", "", false },
			{ ANN, "", "FFR", true }, { ANN, "", "RRF", false }, { ANN, "", "FR", false }, { ANN, "", "", false },
		} do
			local note = (q[1] and "his " or "game ") .. q[2] .. "/" .. q[3]
			for _, item in { fake(), thing(), thing({ odd = "count" }) } do
				local s, run = begun({ { item = item, seller = q[1] } }, some(ANN, BEN, CAT, DAN, "bot1", "bot2", "bot3", "bot4"))
				local a, b = say(run, PLAYERS, q[2]), say(run, COMPUTERS, q[3])
				local r = stamp(s)
				t.equal(r.busted, q[4] and item.fake ~= nil, note)
				t.equal({ r.fooled, r.caught }, { item.fake and not q[4] and a.R + b.R or 0, item.fake and a.F + b.F or 0 }, note)
				local view = run:view()
				t.equal({ view.busted, view.fooled, view.caught }, { r.busted, r.fooled, r.caught }); t.equal(r.truth, item.fake and "fake" or item.odd and "odd" or "real")
			end
			t.breathe()
		end
	end)
	t.test("real: the highest bidder pays and owns it, the seller gets the price", function()
		for _, item in { thing(), thing({ odd = "color" }) } do
			local s, run = begun({ { item = item, seller = ANN } }, some(ANN, BEN, CAT))
			run:call(CAT, true); to(s, "bid"); run:bid(BEN, 50)
			local r, truth = stamp(s), item.odd and "odd" or "real"
			t.equal(r, { n = 1, item = item, seller = ANN, truth = truth, busted = false, price = 50, winner = BEN, right = { [BEN] = true, [CAT] = false }, coins = { [ANN] = ROW[1], [BEN] = ROW[1] }, fooled = 0, caught = 0 })
			local view, ann, ben, cat = run:view(), run:mine(ANN), run:mine(BEN), run:mine(CAT)
			t.equal({ view.truth, view.price, view.winner, view.winnerId, view.flaws, view.tier }, { truth, 50, "Ben", BEN, Forge.flaws(item) }); t.equal(view.said, { [BEN] = "real", [CAT] = "fake" })
			t.equal({ ann.right, ann.eye, ann.coins, ann.won, ann.row }, { nil, 0, 50 + ROW[1], nil, 1 })
			t.equal({ ben.right, ben.eye, ben.coins, ben.won, ben.purse, ben.row }, { true, EYE.call, ROW[1] - 50, true, 950, 1 })
			t.equal({ cat.right, cat.eye, cat.coins, cat.won, cat.row, cat.next }, { false, 0, 0, nil, 0, ROW[1] })
		end
	end)
	t.test("busted: nobody pays", function()
		local s, run = begun({ { item = fake("Good"), seller = ANN } }, some(ANN, BEN, CAT, DAN))
		run:call(CAT, true); run:call(DAN, true); to(s, "bid"); run:bid(BEN, 50)
		local r = stamp(s)
		t.equal({ r.busted, r.price, r.winner, r.fooled, r.caught }, { true, nil, nil, 0, 2 })
		local view, ann, ben = run:view(), run:mine(ANN), run:mine(BEN)
		t.equal({ view.truth, view.tier, view.flaws, view.price, view.winner, view.winnerId, view.top }, { "fake", "Good", Forge.flaws(run.lot.item), nil, nil, nil, 50 })
		t.equal({ ben.won, ben.coins, ben.purse, ben.right }, { true, 0, 1000, false }); t.equal(ann.coins, ROW[1], "his own thing still counts for his row")
	end)
	t.test("it fooled them: the highest bidder pays for a fake", function()
		local s, run = begun({ { item = fake("Perfect"), seller = ANN } }, some(ANN, BEN, CAT, "bot1"))
		run:call(CAT, true); run:call("bot1", false); to(s, "bid"); run:bid(BEN, 50)
		local r = stamp(s)
		t.equal({ r.busted, r.price, r.winner, r.fooled, r.caught }, { false, 50, BEN, 2, 1 }, "a tie, and the computer believes in it"); t.equal({ run:mine(ANN).coins, run:mine(BEN).coins, run:mine(CAT).coins }, { 50 + ROW[1], -50, ROW[1] })
		t.equal(run:view().winner, "Ben")
	end)
	t.test("nobody bids", function()
		for _, item in { thing(), fake() } do
			local s, run = begun({ { item = item, seller = ANN } }, some(ANN, BEN))
			local r = stamp(s)
			t.equal({ r.price, r.winner, r.busted, r.fooled, r.right }, { nil, nil, false, 0, {} }); t.equal({ run:view().price, run:view().winner }, {}); t.equal(run:mine(ANN).coins, ROW[1]); t.equal(run:mine(BEN).right, nil)
		end
	end)
	t.test("the seller alone with the computer: it decides", function()
		for words, busted in { [true] = true, [false] = false } do
			local s, run = begun({ { item = fake(), seller = ANN } }, some(ANN, "bot1", "bot2"))
			run:call("bot1", words); run:call("bot2", words); to(s, "bid")
			if not words then run:bid("bot1", 50) end
			local r = stamp(s)
			t.equal({ r.busted, r.winner, r.coins }, { busted, not words and "bot1" or nil, { [ANN] = ROW[1] } }); t.equal(r.right, {}, "only players are in there")
		end
	end)
	t.test("Eye Points: 10 for the special item", function()
		local s, run = begun({ { item = thing() }, { item = fake(), special = true } }, some(ANN, BEN))
		run:call(ANN, false); run:call(BEN, true); t.equal(stamp(s).special, nil); t.equal({ run:mine(ANN).eye, run:mine(BEN).eye }, { EYE.call, 0 })
		onward(s); run:call(ANN, true); t.equal(stamp(s).special, true); t.equal({ run:mine(ANN).eye, run:mine(BEN).eye }, { EYE.special, 0 }, "Ben has not called")
	end)
	t.test("coins for right calls in a row", function()
		local lots = {}
		for n = 1, 7 do lots[n] = { item = n % 2 == 0 and fake() or thing() } end
		lots[3].seller = ANN
		local s, run = begun(lots, some(ANN, BEN, CAT, DAN))
		local got, eyes = { [ANN] = {}, [BEN] = {}, [CAT] = {}, [DAN] = {} }, { [ANN] = 0, [BEN] = 0, [CAT] = 0, [DAN] = 0 }
		for n = 1, 7 do
			for id in got do
				local right = not (id == BEN and n == 4) -- Ben is wrong once, Cat forgets it once, Dan is away for one lot
				if id == DAN and n == 5 then run:leave(DAN) elseif not (id == CAT and n == 2) then run:call(id, (n % 2 == 0) == right) end
			end
			local r = stamp(s)
			for id in got do
				table.insert(got[id], r.coins[id] or 0)
				local mine = run:mine(id)
				if mine then
					t.equal({ mine.coins, mine.next }, { r.coins[id] or 0, ROW[math.min(mine.row + 1, #ROW)] })
					eyes[id] += mine.eye
				end
			end
			if n == 5 then run:join(person(DAN)) end
			onward(s)
		end
		local a, b, c, d, e = table.unpack(ROW)
		t.equal(got[ANN], { a, b, c, d, e, e, e }, "his own thing counts"); t.equal(eyes[ANN], 6 * EYE.call, "but brings no Eye Points")
		t.equal(got[BEN], { a, b, c, 0, a, b, c }); t.equal(got[CAT], { a, 0, a, b, c, d, e }); t.equal(got[DAN], { a, b, c, d, 0, a, b }, "a missing call starts again")
	end)
	t.test("after the stamp nothing changes any more", function()
		local s, run = begun({ { item = thing(), seller = ANN }, { item = thing() } }, some(ANN, BEN, CAT))
		to(s, "bid"); run:bid(BEN, 50)
		local r = stamp(s)
		local view, right, coins = run:view(), table.clone(r.right), table.clone(r.coins)
		no("late", run:call(CAT, false)); no("late", run:bid(CAT, 55)); no("late", run:test(CAT, "scale")); no("late", run:line(ANN, 1))
		run:gone(BEN); run:gone(ANN)
		local now = run:view()
		for _, k in { "truth", "price", "winner", "winnerId", "ends", "stage", "ran", "said" } do t.equal(now[k], view[k], k) end
		t.equal({ r.price, r.winner, r.right, r.coins, #s.results }, { 50, BEN, right, coins, 1 }); onward(s); t.equal(run.n, 2)
	end)

	---------------------------------------------------------------- somebody leaves the server
	t.test("the seller or the highest bidder leaves before the stamp: the lot ends, nobody pays", function()
		for who, id in { seller = ANN, bidder = BEN } do
			for _, stage in { "inspect", "bid", "reveal" } do
				if who == "seller" or stage ~= "inspect" then
					local s, run = begun({ { item = fake(), seller = ANN }, { item = thing() } }, some(ANN, BEN, CAT))
					run:call(CAT, true)
					if stage ~= "inspect" then to(s, "bid"); run:bid(BEN, 50) end
					to(s, stage)
					if stage == "reveal" then wait(s, LOT.STAMP - 0.4) end
					run:gone(id)
					local r = s.results[1]
					t.equal(r, { n = 1, item = r.item, seller = ANN, right = {}, coins = {}, fooled = 0, caught = 0, ran = who })
					local view, cat = run:view(), run:mine(CAT)
					t.equal({ view.ran, view.stage, view.truth, view.tier, view.flaws, view.said, view.price, view.winner, view.busted }, { who, "reveal" })
					t.equal({ cat.row, cat.right, cat.coins, cat.eye, cat.next }, { 0, nil, nil, nil, ROW[1] }, "his row stays what it was")
					no("late", run:call(CAT, false)); no("late", run:bid(CAT, 25)); no("late", run:test(CAT, "scale"))
					run:gone(ANN); run:gone(BEN); t.equal(#s.results, 1, "only once")
					local from = s.now
					while run.n == 1 do step(s) end
					t.near(s.now - from, LOT.REVEAL - LOT.STAMP, 0.41); t.equal({ run.n, run.stage }, { 2, "inspect" }); t.equal(run:results(), {})
				end
			end
		end
	end)
	t.test("a row goes on after a lot that somebody has ended", function()
		local s, run = begun({ { item = thing() }, { item = thing(), seller = BEN }, { item = thing() } }, some(ANN, BEN))
		run:call(ANN, false); stamp(s); onward(s); run:call(ANN, false); run:gone(BEN); onward(s); run:call(ANN, false)
		t.equal(stamp(s).coins, { [ANN] = ROW[2] })
	end)
	t.test("the seller was only in his shop, then he leaves the server", function()
		local s, run = begun({ { item = thing(), seller = ANN } }, some(ANN, BEN))
		run:leave(ANN); wait(s, 3); t.equal(#s.results, 0); run:gone(ANN); t.equal(s.results[1].ran, "seller")
	end)
	t.test("somebody else leaves the server: the lot goes on", function()
		local s, run = begun({ { item = fake(), seller = ANN } }, some(ANN, BEN, CAT, DAN))
		run:call(CAT, true); run:call(DAN, true); to(s, "bid"); run:bid(BEN, 30); run:bid(DAN, 35)
		run:gone(BEN); t.equal(#s.results, 0, "he was outbid"); run:gone(CAT); t.equal({ run:view().topId, run:view().topName }, { DAN, "Dan" })
		local r = stamp(s)
		t.equal({ r.busted, r.right, r.coins }, { false, { [DAN] = false }, { [ANN] = ROW[1] } }, "his call still counts, but he gets nothing any more"); t.equal({ r.fooled, r.caught }, { 2, 1 })
	end)

	---------------------------------------------------------------- skipping
	t.test("looking ends early when everybody wants to go on, but only after a call", function()
		local s, run = begun({ { item = thing(), seller = CAT } }, some(ANN, BEN, CAT, "bot1"))
		no("Say REAL or FAKE first!", run:skip(ANN)); run:call(ANN, false); yes(nil, run:skip(ANN)); yes(nil, run:skip(ANN)); step(s); t.equal(run.stage, "inspect")
		run:call(BEN, true); yes(nil, run:skip(BEN)); step(s); t.equal(run.stage, "inspect", "Cat has not pressed")
		yes(nil, run:skip(CAT)); t.equal(run.stage, "inspect", "with the next step"); step(s); t.equal(run.stage, "bid"); t.near(run.ends, s.now + LOT.BID)
		step(s); t.equal(run.stage, "bid", "everybody has to press again")
	end)
	t.test("who comes has to press too, who goes does not hold up the others", function()
		local s, run = begun({ { item = thing() } }, some(ANN, BEN))
		run:call(ANN, false); run:skip(ANN); run:join(person(CAT)); run:leave(BEN); step(s); t.equal(run.stage, "inspect")
		run:gone(CAT); step(s); t.equal(run.stage, "bid")
		run:join(person(DAN)); run:skip(ANN); step(s); t.equal(run.stage, "reveal", "Dan plays from the next lot on")
	end)
	t.test("who has pressed while they bid does not bid any more", function()
		local s, run = bidding({ { item = thing() }, { item = thing() } }, some(ANN, BEN, CAT))
		yes(nil, run:skip(ANN)); no("You are out for this item!", run:bid(ANN, 25)); t.equal(run:next(ANN), nil); yes("fake", run:call(ANN, true)); step(s); t.equal(run.stage, "bid")
		yes(25, run:bid(BEN, 25)); step(s); t.equal(run.stage, "bid", "Cat can still bid"); yes(30, run:bid(CAT, 30)); step(s); t.equal(run.stage, "bid", "Ben can still answer")
		run:skip(BEN); step(s); t.equal({ run.stage, run.lot.topId }, { "reveal", CAT }, "Cat leads, she has nothing to press")
		onward(s); to(s, "bid"); yes(25, run:bid(ANN, 25))
	end)
	t.test("nobody has pressed: the time runs, also when somebody leads", function()
		local s, run = bidding({ { item = thing() } }, some(ANN, "bot1"))
		run:bid(ANN, 25); wait(s, LOT.BID - 1); t.equal(run.stage, "bid")
		run:leave(ANN); step(s); t.equal(run.stage, "bid", "nobody is there who could have pressed")
	end)
	t.test("the computer finishes before a stage ends early", function()
		local calls = 0
		local function finish(run) calls += 1; if run.stage == "inspect" then run:call("bot1", true) else local small = run:next("bot1"); if small and small < 60 then run:bid("bot1", small) end end end
		local s, run = begun({ { item = thing() } }, some(ANN, "bot1"), { finish = finish })
		run:call(ANN, false); run:skip(ANN); step(s); t.equal({ run.stage, run:view().calls, calls }, { "bid", 2, 1 })
		run:skip(ANN); step(s); t.equal({ run.stage, run.lot.topId, calls }, { "reveal", "bot1", 2 })
	end)
	t.test("the computer outbids him at the end: he has 5 seconds to answer", function()
		local function finish(run) if run.stage == "bid" then local small = run:next("bot1"); if small and small < 60 then run:bid("bot1", small) end end end
		local s, run = bidding({ { item = thing() } }, some(ANN, BEN, "bot1"), { finish = finish })
		wait(s, 9.4); run:bid(ANN, 25); local ends = run.ends; run:skip(BEN); step(s)
		t.equal({ run.stage, run.lot.topId }, { "bid", "bot1" }, "Ann has not pressed"); t.ok(run.ends - s.now >= 5 and run.ends >= ends)
		local before = run.lot.bids; wait(s, 2); t.equal({ run.stage, run.lot.bids }, { "bid", before }, "it waits for her answer")
		yes(35, run:bid(ANN, 35)); step(s); t.equal({ run.stage, run.lot.topId }, { "bid", "bot1" }); t.ok(run.ends - s.now >= 5 - 1e-6)
		run:skip(ANN); step(s); t.equal({ run.stage, run.lot.topId }, { "reveal", "bot1" })
		s, run = bidding({ { item = thing() } }, some(ANN, BEN, "bot1"), { finish = finish })
		ends = run.ends; run:bid(ANN, 25); run:skip(BEN); step(s); t.equal({ run.stage, run.ends }, { "bid", ends }, "there was enough time anyway")
		wait(s, LOT.BID); t.equal({ run.stage, run.lot.topId }, { "reveal", "bot1" }, "she does not answer")
	end)
	t.test("the drums: the stamp falls first, and everybody can see the result", function()
		local s, run = begun({ { item = thing() }, { item = thing() } }, some(ANN, BEN))
		to(s, "reveal"); local from = s.now; run:skip(ANN); run:skip(BEN)
		while #s.results == 0 do step(s) end
		t.near(s.now - from, LOT.STAMP, 0.21); wait(s, 1.8); t.equal(run.n, 1); wait(s, 0.4); t.equal(run.n, 2)
		to(s, "reveal"); step(s, LOT.STAMP + 0.01); run:skip(ANN); step(s, 3); t.equal(run.stage, "reveal", "Ben still looks at it"); run:skip(BEN); step(s); t.equal(run.stage, "over")
	end)

	---------------------------------------------------------------- the seller's sentence, and the small auction
	t.test("the seller says one of three sentences", function()
		local s, run = begun({ { item = thing(), seller = ANN }, { item = thing(), line = "It was in an old box." } }, some(ANN, BEN))
		local lines = run:mine(ANN).lines
		for i, text in lines do t.ok(#text > 0); t.no(string.find(text, "{", 1, true)); for k = 1, i - 1 do t.ok(lines[k] ~= text) end end
		no("This is not your item!", run:line(BEN, 1)); for _, n in { 0, 4, -1, 1.5, 1e12 } do no("unknown", run:line(ANN, n)) end
		local ends = run.ends
		t.equal(run:view().line, nil); yes(lines[2], run:line(ANN, 2)); t.equal({ run:view().line, run.ends }, { lines[2], ends }); no("again", run:line(ANN, 2)); no("again", run:line(ANN, 1)); t.equal(run:view().line, lines[2])
		to(s, "bid"); no("late", run:line(ANN, 1)); t.equal(run:view().line, lines[2]); onward(s)
		t.equal({ run:view().line, run:mine(ANN).lines }, { "It was in an old box." }); no("This is not your item!", run:line(ANN, 1))
	end)
	t.test("the small auction: 60 seconds to look, his own lot goes on 4 seconds after the sentence", function()
		local s, run = begun({ { item = fake(), bots = "real" }, { item = fake(), seller = ANN, bots = "real" } }, some(ANN, "bot1"), { id = "practice" })
		t.equal(run:view().run, "practice"); wait(s, LOT.PRACTICE - 1); t.equal(run.stage, "inspect"); wait(s, 1.4); t.equal(run.stage, "bid"); t.near(run.ends - s.now, LOT.BID, 0.6)
		onward(s); t.near(run.ends - s.now, LOT.PRACTICE); wait(s, 20); run:line(ANN, 1); wait(s, 3.6); t.equal(run.stage, "inspect"); wait(s, 0.6); t.equal(run.stage, "bid")
		s, run = begun({ { item = fake(), seller = ANN } }, some(ANN, "bot1"), { id = "practice" })
		wait(s, LOT.PRACTICE - 2); run:line(ANN, 1); wait(s, 2.2); t.equal(run.stage, "bid", "a sentence never makes it longer")
	end)

	---------------------------------------------------------------- the end of the evening
	t.test("results: most right calls, the fake that fooled the most, the best price", function()
		local s, run = begun({
			{ item = fake("Good"), seller = ANN }, { item = thing(), seller = BEN }, { item = thing({ odd = "count" }) }, { item = fake("Good"), seller = CAT }, { item = fake("Good") }, { item = thing() },
		}, some(ANN, BEN, CAT, "bot1", "bot2"))
		run:call("bot1", false); run:call("bot2", true); to(s, "bid"); run:bid(BEN, 25); onward(s) -- Ann fools Ben and a computer
		run:call(ANN, false); to(s, "bid"); run:bid(CAT, 50); onward(s) -- Cat gets it for the half
		run:call(ANN, false); to(s, "bid"); run:bid("bot1", 25); onward(s) -- a computer gets the best thing of the evening
		run:call(ANN, true); run:call("bot1", false); run:call("bot2", false); to(s, "bid"); run:bid(BEN, 50); onward(s) -- a tie: Cat fools three
		run:call(ANN, false); run:call(BEN, false); run:call("bot1", false); run:call("bot2", false); onward(s) -- the game fools four, but it is nobody's fake
		to(s, "bid"); run:bid(BEN, 25); run:bid(ANN, 30); onward(s) -- Ann pays less than Cat did
		t.equal(run.stage, "over")
		t.equal(run:results(), { eyes = { name = "Ann", n = 4 }, bluff = { name = "Cat", id = "boltbot", n = 3 }, bargain = { name = "Ann", id = "boltbot", price = 30, worth = V } })
	end)
	t.test("nothing to praise: the results are empty", function()
		local s, run = begun({ { item = fake("Good"), seller = ANN }, { item = thing({ wear = "scratched" }) } }, some(ANN, BEN))
		run:call(BEN, true); onward(s); run:call(BEN, true); onward(s)
		t.equal(run:results(), { eyes = { name = "Ben", n = 1 } }, "busted, and nobody has bought anything")
		s, run = begun({ { item = thing() } }, some(ANN)); onward(s); t.equal(run:results(), {})
	end)
	t.test("a Factory Error for a normal price is the bargain of the evening, more than the worth is none", function()
		local s, run = begun({ { item = thing({ odd = "count" }) }, { item = thing({ wear = "scratched" }) } }, some(ANN, BEN))
		to(s, "bid"); run:bid(ANN, 50); onward(s); to(s, "bid"); run:bid(BEN, 25)
		local worth = Rules.looks(run.lot.item)
		onward(s); t.equal(run:results().bargain, { name = "Ann", id = "boltbot", price = 50, worth = V * Config.ODD.times }); t.ok(25 / worth > 50 / (V * Config.ODD.times))
		s, run = begun({ { item = thing({ wear = "scratched" }) } }, some(ANN, BEN)); to(s, "bid")
		local who = ANN
		while (run.lot.top or 0) <= Rules.looks(run.lot.item) do local _, big = run:next(who); run:bid(who, big); who = who == ANN and BEN or ANN end
		onward(s); t.equal(run:results().bargain, nil)
	end)

	---------------------------------------------------------------- nothing secret
	t.test("before the stamp a real and a fake thing look the same to everybody", function()
		local crowd = Bots.make(Random.new(3), 3, {})
		local function film(item) -- the same evening with this thing: everything that everybody gets, step by step
			local people = some(ANN, BEN, CAT)
			for _, p in crowd do table.insert(people, table.clone(p)) end
			local s, run = begun({ { item = item, seller = CAT, bots = "real" } }, people, { bots = true, seed = 5 })
			local out, dice = {}, Random.new(9)
			while not run.lot.result do
				local id = Rules.one(dice, { ANN, BEN })
				if dice:NextNumber() < 0.2 then run:call(id, dice:NextNumber() < 0.5) end
				if dice:NextNumber() < 0.2 and run:next(id) then run:bid(id, (run:next(id))) end
				if dice:NextNumber() < 0.1 then run:line(CAT, 1); run:test(id, Rules.one(dice, { "scale", "lamp", "book" })) end
				table.insert(out, { run:view(), run:mine(ANN), run:mine(BEN), run:mine(CAT), #s.heard })
				step(s)
			end
			return out, run:view().truth
		end
		local twin = thing(); twin.fake = { tier = "Decent", count = true, color = true } -- both mistakes can only be seen
		local a, real = film(thing())
		local b, no = film(twin)
		t.equal({ real, no }, { "real", "fake" }); t.ok(#a > 100); t.equal(#a, #b)
		for i, q in a do t.equal(b[i], q, "step " .. i) end
	end)
	t.test("250 evenings with people who press everything at any time", function()
		local TOOLS, steps = { "scale", "lamp", "book", "weight", "", "tier" }, 0
		for seed = 1, 250 do
			local dice = Random.new(seed)
			local function chance(k) return dice:NextNumber() < k end
			local ids = { ANN, BEN, CAT, DAN }
			local people = Bots.make(dice, dice:NextInteger(0, 4), { "Ann" })
			for i = 1, dice:NextInteger(0, 4) do table.insert(people, person(ids[i], dice:NextInteger(0, 400), dice:NextInteger(2, 3))) end
			local first = {}
			for _, p in people do if not p.bot then first[p.id] = p.purse end end
			local lots = {}
			for n = 1, 3 do lots[n] = { item = Forge.house(dice), seller = chance(0.6) and Rules.one(dice, ids) or nil, sellerName = "Somebody", special = n == 3 } end
			local s, run = show(lots, people, { bots = true, seed = seed })
			local paid, top, stage, ends, started = {}, nil, nil, nil, nil
			while run.stage ~= "over" do
				local id = Rules.one(dice, ids)
				local small, big = run:next(id)
				local what = dice:NextInteger(1, 9)
				local ok, answer = true, nil
				if what == 1 then ok, answer = run:call(id, chance(0.5))
				elseif what == 2 then ok, answer = run:bid(id, chance(0.7) and small or chance(0.5) and big or dice:NextInteger(-10, 900)); if ok then t.ok(small and answer >= small and answer <= big, "next and bid agree") end
				elseif what == 3 then ok, answer = run:test(id, Rules.one(dice, TOOLS))
				elseif what == 4 then ok, answer = run:line(id, dice:NextInteger(0, 4))
				elseif what == 5 then ok, answer = run:skip(id)
				elseif what == 6 and chance(0.2) then run:leave(id)
				elseif what == 7 and chance(0.4) then run:join(person(id, 300)); first[id] = first[id] or 300
				elseif what == 8 and chance(0.05) then run:gone(id) end
				if not ok then t.equal(type(answer), "string") end
				step(s, chance(0.02) and 30 or dice:NextNumber())
				steps += 1
				-- what must always be true
				local lot, view, here = run.lot, run:view(), {}
				t.ok(view.calls <= view.callers)
				for _, p in run.people do t.no(here[p.id], "twice"); here[p.id] = true; t.ok(p.purse >= 0) end
				if stage ~= run.stage then stage, ends, started, top = run.stage, run.ends, s.now, nil end
				t.ok(run.ends >= ends or lot.result.ran, "nothing gets shorter"); ends = run.ends
				if lot then
					if lot.seller then t.equal(view.said and view.said[lot.seller], nil) end
					if lot.top then t.ok(lot.top >= (top or 0) and lot.top <= Rules.mostBid(lot.item.id) and lot.topId ~= lot.seller); top = lot.top end
					t.ok(lot.late <= LOT.LATE_MOST)
				end
			end
			local last = 0
			for _, r in s.results do
				t.equal(r.n, last + 1, "every lot has one stamp"); last = r.n
				if r.winner then paid[r.winner] = (paid[r.winner] or 0) + r.price end
				for id, n in r.coins do t.ok(type(id) == "number" and n > 0) end
				for id in r.right do t.equal(type(id), "number") end
			end
			t.equal(last, run.n); t.ok(run.n == 3 or run.n == 0)
			for id in first do run:join(person(id)) end
			for _, p in run.people do if first[p.id] then t.equal(p.purse, first[p.id] - (paid[p.id] or 0), "he has paid what he bought, and nothing else") end end
			t.breathe()
		end
		t.log("steps with people who press everything:", steps)
	end)

	---------------------------------------------------------------- the computer bidders
	local function crew(n, seed) -- n computers and Ann, who has a lot of coins
		local people = Bots.make(Random.new(seed), n, {})
		table.insert(people, person(ANN, 1e9))
		return people
	end
	local function opinions(item, seed, n, word) -- what n computers call when nobody bids
		local s, run = begun({ { item = item, bots = word } }, crew(n, seed), { finish = Bots.finish, seed = seed })
		stamp(s)
		return run:view().said
	end

	t.test("every computer has a name, a look, a stand and a number of his own", function()
		local rng, ids = Random.new(1), {}
		for _, taken in { { Ann = true, ["Old Gus"] = true }, { "Ann", "Old Gus" } } do
			for _ = 1, 200 do
				local people, seen, stands = Bots.make(rng, 5, taken, { 2, 5, 8 }), { ["Old Gus"] = true }, 0
				t.equal(#people, 5)
				for _, p in people do
					t.ok(p.bot and table.find(Lines.names, p.name) and table.find(Live.looks, p.look))
					for _, x in { p.name, p.look, p.spot or p.id } do t.no(seen[x], x); seen[x] = true end
					t.no(ids[p.id]); ids[p.id] = true
					if p.spot then stands += 1; t.ok(table.find({ 2, 5, 8 }, p.spot)) end
				end
				t.equal(stands, 3, "two have found no free one")
			end
		end
		t.equal(#Bots.make(rng, 0, {}), 0); t.equal(#Bots.make(rng, 99, { "Old Gus" }), #Lines.names - 1, "there are no more names"); t.equal(Bots.make(rng, 1, {})[1].spot, nil)
	end)
	t.test("they are right as often as Config says", function()
		for kind, want in BOTS.right do
			local item, right, all = kind == "real" and thing() or fake(kind), 0, 0
			for seed = 1, 600 do
				for _, word in opinions(item, seed, 4) do all += 1; if (word == "fake") == (item.fake ~= nil) then right += 1 end end
			end
			t.equal(all, 2400, "every one has called"); t.near(right / all, want, 0.04, kind); t.breathe()
		end
		for seed = 1, 100 do
			for _, word in { "real", "fake" } do for _, said in opinions(fake(), seed, 3, word) do t.equal(said, word, "the tutorial says what they call") end end
		end
	end)
	t.test("they look at it for a while, and all have called before the bids begin", function()
		for seed = 1, 100 do
			local s, run = begun({ { item = thing() } }, crew(4, seed), { bots = true, seed = seed })
			wait(s, 2.6); t.equal(run:view().calls, 0); wait(s, LOT.INSPECT - 3.2); t.equal({ run.stage, run:view().calls }, { "inspect", 4 })
			s, run = begun({ { item = thing() } }, crew(4, seed), { bots = true, seed = seed })
			run:call(ANN, true); run:skip(ANN); step(s); t.equal({ run.stage, run:view().calls }, { "bid", 5 }, "Ann did not want to look any longer")
		end
	end)
	t.test("how much they pay, counted from what the thing looks worth", function()
		local function limit(item, seed, word) -- Ann always goes a little higher, until the computer gives up -> his last bid, and the one that was too much for him
			local s, run = bidding({ { item = item, bots = word } }, crew(1, seed), { bots = true, seed = seed })
			local last, looks = 0, Rules.looks(item)
			while true do
				Bots.finish(run, s.rng, s.now)
				if not run.lot.top or run.lot.topId == ANN then return last / looks, (Rules.nextBids(item.id, run.lot.top)) / looks end
				last = run.lot.top
				t.ok(run:bid(ANN, (run:next(ANN))))
			end
		end
		local sum, doubts = 0, 0
		for seed = 1, 500 do
			local item = Forge.make(Random.new(seed), { id = "goldenboltbot", fake = false, wear = seed % 2 == 0 and "scratched" or false })
			local last, over = limit(item, seed, "real")
			t.ok(last <= BOTS.believes[2] and over > BOTS.believes[1], last .. " / " .. over); sum += (last + over) / 2
			t.equal(limit(item, seed, "fake"), 0, "a bid would turn his call into REAL")
			local _, word = next(opinions(item, seed, 1)) -- the same dice: now we know what he really thinks
			local range = word == "real" and BOTS.believes or BOTS.doubts
			last, over = limit(item, seed)
			t.ok(last <= range[2] and over > range[1], word .. " " .. last .. " / " .. over)
			if word == "fake" then doubts += 1 end
			t.breathe()
		end
		t.near(sum / 500, (BOTS.believes[1] + BOTS.believes[2]) / 2, 0.03); t.ok(doubts > 80)
	end)
	t.test("a child has time: a pause before every bid, and always 3 seconds left to answer", function()
		local shortest, longest, late = 99, 0, 0
		for seed = 1, 300 do
			local dice = Random.new(seed)
			local s, run = bidding({ { item = thing(), bots = "real" } }, crew(4, seed), { bots = true, seed = seed })
			local since, known = s.now, 0
			while run.stage == "bid" do
				local small, big = Rules.nextBids("boltbot", run.lot.top)
				step(s)
				if run.lot.bids > known then
					t.equal(run.lot.bids, known + 1, "one after the other"); t.ok(run.lot.top == small or run.lot.top == big)
					if big <= V * BOTS.believes[1] then t.equal(run.lot.top, big, "the big step, as long as he can pay it") end
					shortest, longest = math.min(shortest, s.now - since), math.max(longest, s.now - since)
					t.ok(run.ends - s.now >= LOT.LATE - 1e-6, "only " .. run.ends - s.now .. " seconds left")
					if run.lot.late > 0 then late += 1 end
					since, known = s.now, run.lot.bids
				end
				small = run:next(ANN)
				if small and run.stage == "bid" and dice:NextNumber() < (run.ends - s.now < 1 and 0.5 or 0.05) then run:bid(ANN, small); since, known = s.now, run.lot.bids end
			end
		end
		t.ok(shortest >= BOTS.every[1] - 1e-6 and longest <= BOTS.every[2] + 0.4 + 1e-6, shortest .. " to " .. longest); t.ok(late > 50, "they also answer at the end") -- 0.4: one step to see her bid, one step late
	end)
	t.test("finish: all calls and all bids they still want to make, then there is nothing left to do", function()
		for seed = 1, 100 do
			local s, run = begun({ { item = Forge.house(Random.new(seed)) } }, crew(4, seed), { bots = true, seed = seed })
			Bots.finish(run, s.rng, s.now); t.equal(run:view().calls, 4); quiet(s, function() Bots.finish(run, s.rng, s.now) end)
			to(s, "bid"); Bots.finish(run, s.rng, s.now); quiet(s, function() Bots.finish(run, s.rng, s.now) end)
			local bids = run.lot.bids; to(s, "reveal"); t.equal(run.lot.bids, bids)
			quiet(s, function() Bots.finish(run, s.rng, s.now); Bots.step(run, s.rng, s.now) end)
		end
		local s, run = show({ { item = thing() } }, some("bot1"))
		quiet(s, function() Bots.finish(run, s.rng, s.now); Bots.step(run, s.rng, s.now) end)
	end)
	t.test("a computer that comes later plays like everybody who comes later", function()
		local s, run = begun({ { item = thing(), bots = "real" }, { item = thing(), bots = "real" } }, some(ANN), { bots = true })
		local late = Bots.make(Random.new(1), 2, {})
		run:join(late[1]); to(s, "bid"); run:join(late[2]); wait(s, 4); t.equal(run:view().topId, late[1].id)
		stamp(s); t.equal(run:view().said, { [late[1].id] = "real" }); onward(s); to(s, "bid"); t.equal(run:view().calls, 2)
	end)

	---------------------------------------------------------------- the money
	-- How players play here: a good one is right as often as a computer bidder (Config.BOTS.right) and pays up to 60 to 100% of what a thing looks worth when he believes in it,
	-- always the small step, 1.5 to 3 seconds after the last bid. Nobody runs out of coins: this is about the rules, not about the purse.
	local KINDS = { "real", "Lazy", "Decent", "Good", "Perfect" }
	local dice = Random.new(2024)
	local function kindOf(item) return item.fake and item.fake.tier or "real" end
	local function eyes(right) -- somebody who is right so often. No number: like the computer
		return function(item) return (dice:NextNumber() < (right or BOTS.right[kindOf(item)])) == (item.fake == nil) and "real" or "fake" end
	end
	local GOOD = { call = eyes(), pays = { 0.6, 1 } }
	local function evening(players, lots, stamped) -- players = { { call = fn(item) -> word or nil, pays = { least, most } }, ... }, the computer fills up. stamped(run, result) after every lot
		local people, now, run = {}, 0, nil
		for i in players do people[i] = { id = i, name = "P", purse = 1e9, tests = 0 } end
		for _, p in Bots.make(dice, math.max(AUCTION.bidders - #players, AUCTION.botsLeast), {}) do table.insert(people, p) end
		run = AuctionRun.new({ id = "big", of = #lots, people = people, rng = dice, now = 0, finish = Bots.finish,
			next = function(n) return lots[n] end, on = function(what, r) if what == "stamp" then stamped(run, r) end end })
		local function go(time) now = time; run:step(now); Bots.step(run, dice, now) end
		go(0)
		while run.stage ~= "over" do
			local lot, most, at, bids = run.lot, {}, {}, -1
			for i, p in players do
				local word = i ~= lot.seller and p.call(lot.item) or nil
				if word then run:call(i, word == "fake") end
				most[i] = word == "real" and p.pays and Rules.looks(lot.item) * Rules.between(dice, p.pays) or 0
			end
			go(run.ends)
			while run.stage == "bid" do
				if lot.bids ~= bids then bids = lot.bids; for i in players do at[i] = now + 1.5 + 1.5 * dice:NextNumber() end end
				for i in players do
					local small = most[i] > 0 and now >= at[i] and run:next(i)
					if small and small <= most[i] then run:bid(i, small) end
				end
				go(now + 0.4)
			end
			go(run.ends)
			while run.lot == lot do go(now + 2) end
		end
		t.breathe()
	end
	local function things() -- four of the game and the special one
		local lots = {}
		for n = 1, 4 do lots[n] = { item = Forge.house(dice) } end
		lots[5] = { item = Forge.special(dice), special = true }
		return lots
	end
	local function percent(a, b) return b > 0 and string.format("%4d%%", math.round(100 * a / b)) or "   - " end

	local began = os.clock()
	local function line(name, ...) -- a row of a table
		local out = { string.format("   %-26s", name) }
		for _, x in { ... } do table.insert(out, string.format("%11s", type(x) == "number" and Rules.commas(x) or x)) end
		t.log(table.concat(out))
	end
	local function percent(a, b) return b > 0 and math.round(100 * a / b) .. "%" or "-" end
	local COUNT = 3000

	t.log("THE MONEY   " .. COUNT .. " evenings with 4 things of the game and the special one. V = normal price")
	t.log("1. How high do the bids go (part of V)? How many things get no bid, how many fakes are busted? 4 computers + a player who only watches / + 1 who plays / 4 players + 2 computers")
	do
		local sums = {}
		for i, players in { { { call = function() end } }, { GOOD }, { GOOD, GOOD, GOOD, GOOD } } do
			sums[i] = {}
			for _, k in KINDS do sums[i][k] = { n = 0, bids = 0, sold = 0, busted = 0 } end
			for _ = 1, COUNT / 3 do
				evening(players, things(), function(run, r)
					local s, top = sums[i][kindOf(r.item)], run.lot.top
					s.n += 1
					if top then s.bids += top / Rules.price(r.item.id); s.sold += 1 end
					if r.busted then s.busted += 1 end
				end)
			end
		end
		line("", "bids", "", "", "no bid", "", "", "busted")
		for _, k in KINDS do
			local a, b, c = sums[1][k], sums[2][k], sums[3][k]
			line(k, percent(a.bids, a.sold), percent(b.bids, b.sold), percent(c.bids, c.sold), percent(a.n - a.sold, a.n), percent(b.n - b.sold, b.n), percent(c.n - c.sold, c.n), percent(a.busted, a.n), percent(b.busted, b.n), percent(c.busted, c.n))
		end
	end

	t.log("2. What do the calls of one evening bring?")
	do
		local names, got = { "always right", "always REAL", "always FAKE", "by chance", "as good as the computer" }, {}
		local players = { { call = eyes(1) }, { call = function() return "real" end }, { call = function() return "fake" end }, { call = eyes(0.5) }, { call = eyes() } }
		for i in names do got[i] = { coins = 0, eye = 0, right = 0 } end
		for _ = 1, COUNT do
			evening(players, things(), function(run, r)
				for i, g in got do local me = run:mine(i); g.coins += me.coins; g.eye += me.eye; g.right += me.right and 1 or 0 end
			end)
		end
		line("", "coins", "Eye Points", "right of 5")
		for i, g in got do line(names[i], g.coins / COUNT, g.eye / COUNT, string.format("%.1f", g.right / COUNT)) end
	end

	t.log("3. What does somebody get for a Boltbot (V = $100) that he sends in? Alone with 4 computers / with 3 other players + 2 computers. gets = price with the bonus for real ones, without the coins for his row")
	do
		line("", "price", "", "busted", "", "no bid", "", "gets", "")
		for _, k in KINDS do
			local out = {}
			for i, players in { { GOOD }, { GOOD, GOOD, GOOD, GOOD } } do
				local s = { price = 0, busted = 0, none = 0, gets = 0, sold = 0 }
				for _ = 1, COUNT do
					local item = Forge.make(dice, { id = "boltbot", fake = k ~= "real", tier = k ~= "real" and k or nil, wear = false })
					evening(players, { { item = item, seller = 1 } }, function(run, r)
						s.busted += r.busted and 1 or 0
						s.none += run.lot.top and 0 or 1
						if r.price then
							s.price += r.price; s.sold += 1
							s.gets += k == "real" and math.max(r.price, math.min(r.price * (1 + AUCTION.bonus), AUCTION.bonusMost * V)) or r.price
						end
					end)
				end
				out[i] = s
			end
			local a, b = out[1], out[2]
			line(k, Rules.money(a.price / math.max(a.sold, 1)), Rules.money(b.price / math.max(b.sold, 1)), percent(a.busted, COUNT), percent(b.busted, COUNT), percent(a.none, COUNT), percent(b.none, COUNT), Rules.money(a.gets / COUNT), Rules.money(b.gets / COUNT))
		end
	end

	t.log("4. Somebody alone with 4 computers buys everything he believes in, up to what it looks worth. What is left when he sells the real ones for V and throws the fakes away (part of V, for every thing he has bought)?")
	do
		line("", "bought", "are fake", "pays", "worth", "left", "coins/row", "4 things", "special")
		for _, right in { 0.6, 0.8, 1 } do
			local s = { bought = 0, fake = 0, pays = 0, worth = 0, row = 0, small = 0, special = 0 }
			for _ = 1, COUNT do
				evening({ { call = eyes(right), pays = { 1, 1 } } }, things(), function(run, r)
					s.row += r.coins[1] or 0
					if r.winner ~= 1 then return end
					local price, worth = Rules.price(r.item.id), Rules.value(r.item)
					s.bought += 1; s.fake += r.item.fake and 1 or 0
					s.pays += r.price / price; s.worth += worth / price
					local what = r.special and "special" or "small"
					s[what] += worth - r.price
				end)
			end
			line("right " .. percent(right, 1), string.format("%.1f", s.bought / COUNT), percent(s.fake, s.bought), percent(s.pays, s.bought), percent(s.worth, s.bought), percent(s.worth - s.pays, s.bought), Rules.money(s.row / COUNT), Rules.money(s.small / COUNT), Rules.money(s.special / COUNT))
		end
	end
	t.log("time", os.clock() - began)
end
