-- Profiles: nothing of a saved game gets lost and nothing exists twice, whatever the store, the servers and the players do.
-- First every case by hand, in memory. Then the storm: three servers at once, an imitation of the data stores of Roblox and a clock of its own.
-- Every storm is a little different. If one fails there is a real hole, even when the next run is fine again
local Http = game:GetService("HttpService")
local Server = game:GetService("ServerScriptService").Game
local Game = game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Net = require(Game.Config), require(Game.Net)
	local Bus, Store, Profiles, Fake = require(Server.Bus), require(Server.Store), require(Server.Profiles), require(script.Parent.Fake)
	local games, sales = Store.open("Players_v1"), Store.open("Sales_v1")
	local V, EVERY, OLD, START = Config.VERSION, Config.SAVE.every, Config.SAVE.lock, Config.START.coins
	local ELSEWHERE = "Your shop is still open on another server. Please join again in a minute."
	local UPDATED = "The game was updated. Please join again!"
	local NOT_HERE = "Your saved game is not here right now. Please join again later."
	local now, events = 0, {}
	local waits, waited = {}, nil -- all pauses Profiles made, and what happens during a pause
	local function endless(list) if #list > 500 then error("this never ends") end end -- a mistake in Profiles must not stop Studio

	for _, name in { "ready", "leaving" } do
		Bus.on(name, function(p, data)
			table.insert(events, name .. " " .. p.Name)
			assert(data and Profiles.get(p) == data, "Profiles.get does not answer during " .. name)
		end)
	end
	Profiles.start()

	---------------------------------------------------------------- helpers
	local function fresh(...) -- an empty world and new people in it
		Profiles.crash(); Store.memory()
		now, events, waits, waited = 1e9, {}, {}, nil
		Profiles.time = function() return now end
		Profiles.wait = function(seconds)
			now += seconds
			table.insert(waits, seconds)
			endless(waits)
			if waited then waited() end
		end
		local people = {}
		for i, name in { ... } do people[i] = Fake.player(name) end
		return table.unpack(people)
	end
	local function calm(fn) -- without the trouble of the test
		local trouble = Store.trouble
		Store.trouble = nil
		local ok, v = fn()
		Store.trouble = trouble
		return ok and v or nil
	end
	local function saved(p) return calm(function() return games:read("User_" .. p.UserId) end) end
	local function put(p, data) calm(function() return games:update("User_" .. p.UserId, function() return data end) end) end
	local function record(sale, v) return calm(function() if v then return sales:update(sale, function() return v end) end return sales:read(sale) end) end
	local function old(fields) -- the saved game of somebody who was here before
		local data = Profiles.new()
		for k, v in fields do data[k] = v end
		return data
	end
	local function thing(uid, at, price, id) return { uid = uid, id = id or "boltbot", serial = "B-48213", fake = { tier = "Good", count = true }, at = at, price = price, paid = 50, from = "customer" } end
	local function hold() -- every request stops until the test lets the first one go on: go(held) or go(held, "no answer", true)
		local held = { all = {} }
		Store.trouble = function()
			table.insert(held, coroutine.running())
			table.insert(held.all, true)
			endless(held.all)
			return coroutine.yield()
		end
		return held
	end
	local function go(held, text, written) task.spawn(table.remove(held, 1), text, written) end
	local function steps() Profiles.step(now); now += EVERY; Profiles.step(now) end -- after this everybody was saved once by himself

	---------------------------------------------------------------- a normal visit
	t.test("somebody new", function()
		local ann = fresh("Ann")
		t.equal({ Profiles.get(ann), Profiles.safe(ann), Profiles.save(ann), next(Profiles.all()) }, { nil, false, false, nil })
		Profiles.leave(ann); t.equal(events, {})
		Profiles.enter(ann)
		local data = Profiles.get(ann)
		t.equal(data, Profiles.new()); t.ok(Profiles.all()[ann] == data); t.ok(Profiles.safe(ann)); t.equal(events, { "ready Ann" })
		t.equal({ data.v, data.coins, data.rep, data.eye, data.shop, data.tut, data.joined }, { V, START, Config.REP.start, 0, 1, 0, now })
		Profiles.enter(ann); t.equal(events, { "ready Ann" }, "twice the same")
		t.equal(saved(ann).lock.at, now)
		data.coins, data.found.boltbot = 555, true
		now += 50
		Profiles.leave(ann)
		t.equal({ Profiles.get(ann), Profiles.safe(ann), Profiles.save(ann), next(Profiles.all()) }, { nil, false, false, nil }); t.equal(events, { "ready Ann", "leaving Ann" })
		local s = saved(ann)
		t.equal({ s.lock, s.left, s.coins, s.found }, { nil, now, 555, { boltbot = true } })
		t.no(ann.kicked)
	end)
	t.test("he comes back and finds everything", function()
		local ann = fresh("Ann")
		Profiles.enter(ann)
		local data = Profiles.get(ann)
		data.coins, data.items.u1, data.tools.scale, data.gift, data.snacks = 0, thing("u1", 3, 90), true, "server/1", { day = "server/1", cup = true }
		data.stats.best = 1e12
		data.daily = { day = 20812, fake = true, right = false }
		Profiles.leave(ann)
		now += 1000
		local again = Fake.player("Ann", ann.UserId)
		Profiles.enter(again)
		data.left = nil -- counted, see the next test
		t.equal(Profiles.get(again), data); t.ok(Profiles.get(again) ~= data)
		t.equal(Profiles.get(again).joined, now - 1000, "still the day he came first")
	end)
	t.test("the time he was away counts only once, also when the server dies", function()
		local ann, away = fresh("Ann"), nil
		local stop = Bus.on("ready", function(_, data) away = data.left and now - data.left end) -- as Shoppers does it
		local function come() now += 1000; Profiles.enter(ann); return away end
		t.equal(come(), nil, "he is new"); Profiles.leave(ann)
		t.equal(come(), 1000); Profiles.crash()
		t.equal(come(), 2000, "nothing was saved since then, so what he got for it is gone too")
		t.ok(Profiles.save(ann)); Profiles.crash()
		t.equal(come(), nil, "he has got it already"); Profiles.leave(ann)
		t.equal(come(), 1000)
		stop()
	end)
	t.test("what is saved is a copy, and only the owner is saved", function()
		local ann, bob = fresh("Ann", "Bob")
		Profiles.enter(ann); Profiles.enter(bob)
		Profiles.get(ann).coins = 1
		t.ok(Profiles.save(ann)); Profiles.get(ann).coins = 2
		t.equal({ saved(ann).coins, saved(bob).coins }, { 1, START })
	end)

	---------------------------------------------------------------- saving by itself
	t.test("everybody is saved every 30 seconds, at his own moment", function()
		local people = { fresh("A", "B", "C", "D", "E", "F", "G", "H") }
		Profiles.rng = Random.new(1)
		for _, p in people do Profiles.enter(p) end
		local times, start = {}, now
		Store.trouble = function(_, key) times[key] = times[key] or {}; table.insert(times[key], now) end
		for _ = 1, 10 * EVERY / 0.2 do now += 0.2; Profiles.step(now) end
		local first = {}
		for key, list in times do
			t.equal(#list, 10, key)
			t.ok(list[1] - start <= EVERY + 0.3)
			for i = 2, #list do t.near(list[i] - list[i - 1], EVERY, 0.25) end
			table.insert(first, list[1])
		end
		table.sort(first)
		t.equal(#first, 8); t.ok(first[8] - first[1] > 10, "all at the same time")
	end)
	t.test("several saves at once become two", function()
		local ann = fresh("Ann")
		Profiles.enter(ann)
		local held, answers = hold(), {}
		for i = 1, 5 do task.spawn(function() answers[i] = Profiles.save(ann) end) end
		t.equal(#held, 1); go(held)
		t.equal(answers, { true }); t.equal(#held, 1)
		Profiles.get(ann).coins = 777 -- not started yet, so this goes with it
		go(held)
		t.equal(answers, { true, true, true, true, true }); t.equal(#held, 0); t.equal(saved(ann).coins, 777)
	end)
	t.test("whoever joined a save hears how it really went", function()
		local ann = fresh("Ann")
		Profiles.enter(ann)
		local held, answers = hold(), {}
		for i = 1, 4 do task.spawn(function() answers[i] = Profiles.save(ann) end) end
		go(held)
		for _ = 1, 5 do go(held, "no answer") end
		t.equal(answers, { true, false, false, false }); t.equal(#held, 0)
	end)
	t.test("true is only said when it is written", function()
		local ann = fresh("Ann")
		Profiles.enter(ann); Profiles.get(ann).coins = 5
		Store.trouble = function() return "no answer" end
		t.equal(Profiles.save(ann), false); t.equal(saved(ann).coins, START)
		Store.trouble = function() return "lost", true end
		t.equal(Profiles.save(ann), false); t.equal(saved(ann).coins, 5)
		Store.trouble = nil
		t.equal(Profiles.save(ann), true); t.no(ann.kicked, "his own lock is no reason")
	end)
	t.test("no good save for 90 seconds: not safe, and his screens know it", function()
		local ann = fresh("Ann")
		Profiles.enter(ann)
		local start = now
		local function told() local list = {}; for _, m in Fake.sent(Net, ann, "me") do if m.safe ~= nil then table.insert(list, m.safe) end end return list end
		Store.trouble = function() return "no answer" end
		while now < start + OLD - 1 do now += 1; Profiles.step(now); t.ok(Profiles.safe(ann)) end
		t.equal(told(), {})
		now += 1; t.no(Profiles.safe(ann)); Profiles.step(now); Profiles.step(now)
		t.equal(told(), { false }); t.ok(Profiles.get(ann), "he plays on")
		Store.trouble = nil
		steps()
		t.ok(Profiles.safe(ann)); Profiles.step(now); t.equal(told(), { false, true }); t.no(ann.kicked)
	end)
	t.test("safe ends when others may take the lock: it counts from the save, not from the answer", function()
		for _, what in { "enter", "save" } do
			local ann = fresh("Ann")
			local function slow() now += 1; return now end -- time goes by during every request
			if what == "save" then Profiles.enter(ann) end
			Profiles.time = slow
			if what == "enter" then Profiles.enter(ann) else t.ok(Profiles.save(ann)) end
			local at = saved(ann).lock.at
			Profiles.time = function() return at + OLD - 1 end
			t.equal(Profiles.safe(ann), true, what)
			Profiles.time = function() return at + OLD end
			t.equal(Profiles.safe(ann), false, what)
		end
	end)
	t.test("something that cannot be saved stops the test", function()
		local ann = fresh("Ann")
		Profiles.enter(ann)
		Profiles.get(ann).oops = { 0 / 0 }
		local ok, why = pcall(Profiles.save, ann)
		t.no(ok); t.ok(string.find(tostring(why), "oops", 1, true), why)
		Profiles.get(ann).oops = nil
		t.ok(Profiles.save(ann))
	end)

	---------------------------------------------------------------- the lock
	t.test("the server dies, he comes back at once and has to wait until the lock is old", function()
		local ann = fresh("Ann")
		Profiles.enter(ann)
		Profiles.get(ann).coins = 400; Profiles.save(ann); Profiles.get(ann).coins = 999
		local start = now
		Profiles.crash()
		t.equal(Profiles.get(ann), nil); t.equal(saved(ann).coins, 400)
		now += 40
		local again = Fake.player("Ann", ann.UserId)
		Profiles.enter(again)
		t.equal(now - start, OLD); t.equal(Profiles.get(again).coins, 400); t.equal(events, { "ready Ann", "ready Ann" }); t.no(again.kicked)
	end)
	t.test("a dead server does nothing any more", function()
		for _, what in { "enter", "save", "leave" } do
			local ann = fresh("Ann")
			local there = old({ coins = 777 })
			put(ann, there)
			if what ~= "enter" then Profiles.enter(ann); there = saved(ann); Profiles.get(ann).coins = 5 end
			local held, before = hold(), table.clone(events)
			task.spawn(Profiles[what], ann)
			if what == "leave" then before = table.clone(events) end
			t.equal(#held, 1)
			Profiles.crash()
			while #held > 0 do go(held) end
			local s = saved(ann)
			if what == "enter" then s.lock = nil end -- the lock was already on its way. It gets old like every lock of a dead server
			t.equal(s, there, what); t.equal(events, before, what); t.equal(next(Profiles.all()), nil, what); t.no(ann.kicked)
		end
	end)
	t.test("a lock is old after exactly 90 seconds", function()
		for age, asks in { [OLD - 1] = 1, [OLD] = 0, [1e6] = 0, [0] = OLD / 5 } do
			local ann = fresh("Ann")
			put(ann, old({ coins = 777, lock = { id = "another visit", at = now - age } }))
			Profiles.enter(ann)
			t.equal(waits, table.create(asks, 5), age .. " seconds"); t.equal(Profiles.get(ann).coins, 777)
		end
	end)
	t.test("he still plays on another server: after 120 seconds he has to go, and nothing was changed", function()
		local ann = fresh("Ann")
		local there = old({ coins = 777, lock = { id = "another visit", at = now } })
		put(ann, there)
		local start = now
		waited = function() there.lock.at = now; there.coins += 1; put(ann, there) end
		Profiles.enter(ann)
		t.equal(now - start, 120); t.equal(ann.kicked, ELSEWHERE); t.equal(saved(ann), there); t.equal(events, {}); t.equal(next(Profiles.all()), nil)
		Profiles.leave(ann); t.equal(events, {})
		there.lock = nil; put(ann, there)
		local again = Fake.player("Ann", ann.UserId)
		Profiles.enter(again); t.equal(Profiles.get(again).coins, 777 + 24)
	end)
	t.test("the other server gives the lock back: he gets the newest state", function()
		local ann = fresh("Ann")
		put(ann, old({ coins = 777, lock = { id = "another visit", at = now } }))
		waited = function() if #waits == 2 then put(ann, old({ coins = 888, left = now })) end end
		Profiles.enter(ann)
		t.equal({ #waits, Profiles.get(ann).coins }, { 2, 888 })
	end)
	t.test("somebody else took the lock while he plays: he has to go and changes nothing any more", function()
		for _, how in { "save", "step", "leave" } do
			local ann = fresh("Ann")
			Profiles.enter(ann); Profiles.get(ann).coins = 5
			local theirs = old({ coins = 888, lock = { id = "another visit", at = now } })
			put(ann, theirs)
			if how == "save" then t.equal(Profiles.save(ann), false) elseif how == "step" then steps() end
			if how ~= "leave" then t.equal(ann.kicked, ELSEWHERE); t.no(Profiles.safe(ann)); t.equal(Profiles.save(ann), false) else Fake.leave(ann) end
			t.ok(Profiles.get(ann), "still here until he is really gone")
			Profiles.leave(ann)
			t.equal(events, { "ready Ann", "leaving Ann" }); t.equal(saved(ann), theirs, how)
			if how == "leave" then t.no(ann.kicked) end
		end
	end)
	t.test("the saved game vanished: no new one is written over it", function()
		local ann = fresh("Ann")
		Profiles.enter(ann)
		Store.memory()
		t.equal(Profiles.save(ann), false); t.equal(ann.kicked, ELSEWHERE)
		Profiles.leave(ann); t.equal(saved(ann), nil)
	end)

	---------------------------------------------------------------- leaving
	t.test("leaving twice", function()
		local ann = fresh("Ann")
		Profiles.enter(ann); Profiles.get(ann).coins = 5
		local held, done = hold(), 0
		for _ = 1, 3 do task.spawn(function() Profiles.leave(ann); done += 1 end) end
		t.equal({ #held, done }, { 1, 0 }); t.equal(events, { "ready Ann", "leaving Ann" }); t.equal(Profiles.get(ann), nil)
		go(held)
		t.equal({ #held, done }, { 0, 3 }); t.equal(events, { "ready Ann", "leaving Ann" }); t.equal({ saved(ann).coins, saved(ann).lock }, { 5, nil })
		Profiles.leave(ann); t.equal(#held, 0)
	end)
	t.test("leaving in the moment of a save", function()
		for _, answer in { "fine", "no", "lost" } do
			for waiting = 0, 1 do
				local ann = fresh("Ann")
				Profiles.enter(ann)
				local data, held, good, left = Profiles.get(ann), hold(), {}, false
				for i = 0, waiting do task.spawn(function() good[i + 1] = Profiles.save(ann) end) end
				data.coins = 400
				Fake.leave(ann)
				task.spawn(function() Profiles.leave(ann); left = true end)
				t.equal({ #held, left }, { 1, false }, "one request at a time")
				if answer == "fine" then go(held) else go(held, "no answer", answer == "lost") end
				while #held > 0 do go(held) end
				local s = saved(ann)
				t.ok(left); t.equal({ s.coins, s.lock, s.left }, { 400, nil, now }, answer); t.no(ann.kicked)
				t.equal(good, table.create(waiting + 1, answer ~= "lost"), answer) -- lost: it is written, but nobody can be sure
			end
		end
	end)
	t.test("leaving while loading", function()
		for _, before in { "new", "old", "locked" } do
			for _, how in { "both", "only leave", "only parent" } do
				for _, answer in { "fine", "no", "lost" } do
					local note = before .. ", " .. how .. ", " .. answer
					local ann = fresh("Ann")
					local there = before ~= "new" and old({ coins = 777, lock = before == "locked" and { id = "another visit", at = now } or nil }) or nil
					if there then put(ann, there) end
					local held, entered, left = hold(), false, false
					task.spawn(function() Profiles.enter(ann); entered = true end)
					if how ~= "only leave" then Fake.leave(ann) end
					if how ~= "only parent" then task.spawn(function() Profiles.leave(ann); left = true end) end
					t.equal({ #held, entered, left }, { 1, false, false }, note)
					if answer == "fine" then go(held) else go(held, "no answer", answer == "lost") end
					while #held > 0 do go(held) end
					Store.trouble = nil
					t.ok(entered, note); t.equal(left, how ~= "only parent", note); t.equal(events, {}, note); t.equal(next(Profiles.all()), nil, note); t.no(ann.kicked)
					t.equal(saved(ann), there or Profiles.new(), note)
					Profiles.leave(ann)
					if before ~= "locked" then
						local again = Fake.player("Ann", ann.UserId)
						Profiles.enter(again); t.ok(Profiles.get(again)); t.equal(now, 1e9, "he gets in at once")
					end
				end
			end
		end
	end)
	t.test("leaving while he waits for another server", function()
		local ann = fresh("Ann")
		local there = old({ coins = 777, lock = { id = "another visit", at = now } })
		put(ann, there)
		local waiting, left
		waited = function() waiting = coroutine.running(); coroutine.yield() end
		task.spawn(Profiles.enter, ann)
		task.spawn(function() Profiles.leave(ann); left = true end)
		t.ok(waiting); t.no(left)
		task.spawn(waiting)
		t.ok(left); t.equal(saved(ann), there); t.equal(events, {})
	end)
	t.test("the last save never gives up", function()
		local ann = fresh("Ann")
		Profiles.enter(ann); Profiles.get(ann).coins = 444
		local n, start = 0, now
		Store.trouble = function() n += 1; return n <= 48 and "no answer" or nil end
		Profiles.leave(ann)
		t.equal(n, 49); t.equal(waits, { 15, 15, 15, 15, 15, 15, 15, 15, 15 })
		local s = saved(ann)
		t.equal({ s.coins, s.lock, s.left }, { 444, nil, start }, "left is the moment he went")
	end)
	t.test("... until somebody else has the lock", function()
		local ann = fresh("Ann")
		Profiles.enter(ann); Profiles.get(ann).coins = 444
		Store.trouble = function() return "no answer" end
		local theirs
		waited = function() if #waits == 7 then theirs = old({ coins = 888, lock = { id = "another visit", at = now } }); put(ann, theirs); Store.trouble = nil end end
		Profiles.leave(ann)
		t.ok(theirs); t.equal(saved(ann), theirs)
	end)
	t.test("all eight leave at once and the server closes", function()
		for _, trouble in { false, true } do
			local people, n = { fresh("A", "B", "C", "D", "E", "F", "G", "H") }, {}
			for i, p in people do Profiles.enter(p); Profiles.get(p).coins = i end
			waited = function() task.wait(0.1) end
			Store.trouble = function(_, key) n[key] = (n[key] or 0) + 1; task.wait(0.02); return trouble and n[key] <= 7 and "no answer" or nil end
			for _, p in people do task.spawn(Profiles.leave, p) end
			t.equal(next(Profiles.all()), nil); t.no(Store.flush(0))
			t.ok(Store.flush(5))
			for i, p in people do t.equal({ saved(p).coins, saved(p).lock }, { i, nil }) end
		end
	end)

	---------------------------------------------------------------- no answers
	t.test("no answer at all: he plays without his game, and nothing of it is ever saved", function()
		for _, written in { false, true } do
			local ann, bob = fresh("Ann", "Bob")
			local there = old({ coins = 777, tut = 3, items = { u1 = thing("u1", 1, 90) } })
			put(ann, there)
			Store.trouble = function() return "no answer", written end
			Profiles.enter(ann); Profiles.enter(bob)
			for _, p in { ann, bob } do
				local data = Profiles.get(p)
				t.equal({ data.coins, data.items, Profiles.safe(p), Profiles.save(p) }, { START, {}, false, false }); t.equal(data.tut, Config.LEARNED, "the tutorial is over")
				local hello = Bus.helloFor(p)
				t.equal(hello.me.safe, false); t.equal(hello.news, { { text = NOT_HERE, kind = "bad", icon = "lock" } })
				data.coins = 5000
			end
			t.equal(events, { "ready Ann", "ready Bob" })
			Store.trouble = nil
			for _ = 1, 10 do steps() end
			t.equal({ Profiles.save(ann), Profiles.safe(ann), ann.kicked }, { false, false, nil })
			t.equal(saved(ann).coins, 777); t.equal(saved(ann).lock ~= nil, written)
			Profiles.leave(ann); Profiles.leave(bob)
			t.equal(events, { "ready Ann", "ready Bob", "leaving Ann", "leaving Bob" })
			t.equal(saved(ann), there, "the lock is given back too")
			if saved(bob) then t.equal({ saved(bob).coins, saved(bob).lock, saved(bob).tut }, { START, nil, 0 }) end
		end
	end)

	-- a whole visit. Request number n goes wrong when plan[n] = 1 (nothing was written) or 2 (it was written, only the answer got lost). Returns: did he have his real game
	local function visit(p, plan)
		local n = 0
		Store.trouble = function()
			n += 1
			if (plan[n] or 0) > 0 then return "no answer", plan[n] == 2 end
		end
		Profiles.enter(p)
		local data, real = Profiles.get(p), Profiles.safe(p)
		data.coins += 1
		if Profiles.save(p) then t.equal(saved(p).coins, data.coins, "true, but not written") end
		data.coins += 1; steps()
		data.coins += 1; Profiles.leave(p)
		Store.trouble = nil
		return real
	end
	local function plans(length, fn) -- all combinations
		for i = 0, 3 ^ length - 1 do
			local plan = {}
			for k = 1, length do plan[k] = i // 3 ^ (k - 1) % 3 end
			fn(plan, table.concat(plan, ""))
			t.breathe()
		end
	end
	t.test("every answer of a visit gets lost, in all combinations", function()
		local real, guest = 0, 0
		plans(7, function(plan, note)
			local ann = fresh("Ann")
			put(ann, old({ coins = 100 }))
			local before = saved(ann)
			if visit(ann, plan) then
				real += 1
				t.equal({ saved(ann).coins, saved(ann).lock }, { 103, nil }, note)
			else
				guest += 1
				t.equal(saved(ann), before, note)
			end
			t.no(ann.kicked, note); t.equal(#events, 2, note)
		end)
		t.log("visits with lost answers: ", real, " with the real game, ", guest, " without")
	end)
	t.test("the same with an open sale", function()
		plans(6, function(plan, note)
			for _, side in { "seller", "buyer" } do
				for _, done in { true, false } do
					local ann = fresh("Ann")
					local item = thing("u1", "auction")
					put(ann, old({ coins = 100, auction = side == "seller" and { item = item, sale = "s1" } or nil, buys = side == "buyer" and { s1 = true } or {} }))
					if done then record("s1", { pays = 40, gets = 70, item = item }) end
					local before = saved(ann)
					local real = visit(ann, plan)
					if not real then t.equal(saved(ann), before, note) end
					local again = Fake.player("Ann", ann.UserId)
					Profiles.enter(again); Profiles.leave(again)
					local s, n = saved(ann), 0
					for _ in s.items do n += 1 end
					t.equal(s.coins, 100 + (real and 3 or 0) + (done and (side == "seller" and 70 or -40) or 0), note .. side)
					t.equal(n, (side == "seller") ~= done and 1 or 0, note .. side); t.equal({ s.auction, s.buys, s.lock }, { nil, {}, nil }, note)
					t.equal(record("s1"), done and { pays = 40, gets = 70, item = item } or { off = true }, note)
				end
			end
		end)
	end)

	---------------------------------------------------------------- old and strange saves
	t.test("a game from a newer server is not touched", function()
		for _, lock in { false, { id = "another visit", at = 1e9 }, { id = "another visit", at = 5 } } do
			local ann = fresh("Ann")
			local there = old({ v = V + 1, coins = 777, lock = lock or nil })
			put(ann, there)
			Profiles.enter(ann)
			t.equal(ann.kicked, UPDATED); t.equal(saved(ann), there); t.equal(events, {}); t.equal(now, 1e9); t.equal(next(Profiles.all()), nil)
		end
	end)
	t.test("steps from an older version", function()
		local before = Profiles.steps
		local ok, why = pcall(function()
			local ann = fresh("Ann")
			local there = old({ coins = 100, eye = 5 })
			there.settings = nil
			put(ann, there)
			Config.VERSION = V + 2
			Profiles.steps = { [V] = function(d) d.coins *= 2; d.path = "a" .. d.v end, [V + 1] = function(d) d.coins += 1; d.path ..= "b" .. d.v end }
			local new = Profiles.new
			Profiles.new = function() local d = new(); d.stars = 7; return d end
			Profiles.enter(ann)
			local d = Profiles.get(ann)
			Profiles.new = new
			t.equal({ d.coins, d.path, d.v, d.eye, d.stars, d.settings }, { 201, "a" .. V .. "b" .. V + 1, V + 2, 5, 7, { music = 5, sound = 8, voice = 8, buzz = true } })
			Profiles.leave(ann); t.equal(saved(ann).v, V + 2)
			Profiles.enter(ann); t.equal(Profiles.get(ann).coins, 201, "only once"); Profiles.leave(ann)
			for name, step in { broken = function(d) d.coins = 0; error("on purpose") end, missing = false } do
				local bob = fresh("Bob")
				put(bob, old({ v = V, coins = 100 }))
				local as = saved(bob)
				Profiles.steps = { [V] = function(d) d.coins = 1 end, [V + 1] = step or nil }
				Profiles.enter(bob)
				t.no(Profiles.safe(bob), name); t.equal(Profiles.get(bob).coins, START); steps(); Profiles.leave(bob)
				t.equal(saved(bob), as, name)
			end
		end)
		Config.VERSION, Profiles.steps = V, before
		if not ok then error(why, 0) end
	end)
	t.test("missing fields are filled, everything else stays", function()
		local ann = fresh("Ann")
		put(ann, { v = V, coins = 5, stats = { sold = 3 }, settings = { music = 0 }, something = "from later" })
		Profiles.enter(ann)
		local want = Profiles.new()
		want.coins, want.stats.sold, want.settings.music, want.something = 5, 3, 0, "from later"
		t.equal(Profiles.get(ann), want)
	end)
	t.test("who has learned the game before it had these parts gets nothing twice, and no hint any more", function()
		local ann, bob, cat = fresh("Ann", "Bob", "Cat")
		for player, tut in { [ann] = Config.LEARNED, [bob] = 2 } do
			local there = old({ tut = tut })
			there.first, there.hints, there.card = nil, nil, nil
			put(player, there)
			Profiles.enter(player)
		end
		local a, b = Profiles.get(ann), Profiles.get(bob)
		t.equal(a.first, { lot = 2, gift = true, open = true, guests = 2, believed = true }); for _, id in Config.HINTS do t.ok(a.hints[id], id) end
		t.equal({ a.tut, a.card }, { Config.LEARNED, { marks = {}, full = 0 } })
		t.equal({ b.tut, b.first, b.hints }, { 2, Profiles.new().first, {} }, "he was in the middle of it")
		put(cat, old({ tut = Config.LEARNED, first = { lot = 2, gift = true }, hints = { bell = true }, card = { full = 3 } }))
		Profiles.enter(cat)
		local c = Profiles.get(cat)
		t.equal(c.first, { lot = 2, gift = true, open = false, guests = 0, believed = false }, "only what is missing"); t.equal({ c.hints, c.card }, { { bell = true }, { marks = {}, full = 3 } })
	end)
	t.test("things on places that do not exist", function()
		for shop, info in Config.SHOP do
			local ann = fresh("Ann")
			local items, fine = {}, {}
			for i = 1, info.slots do fine[i] = true end
			for i = 1, info.stands do fine[Config.STAND + i] = true end
			for _, at in { 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 100, 101, 102, 103, -1, 1.5, "1", "auction", "back", "moon" } do items["u" .. typeof(at) .. at] = thing("u" .. typeof(at) .. at, at, 90) end
			put(ann, old({ shop = shop, items = items }))
			Profiles.enter(ann)
			for uid, item in Profiles.get(ann).items do
				if fine[items[uid].at] then t.equal(item, items[uid]) else t.equal({ item.at, item.price }, { "back", nil }, uid) end
				items[uid] = nil
			end
			t.equal(next(items), nil, "nothing is gone")
		end
	end)
	t.test("he had sent it in, and then he was gone: he is told once that it waits in his back room", function()
		local ann = fresh("Ann")
		put(ann, old({ items = { a = thing("a", "auction"), b = thing("b", "back"), c = thing("c", 9, 90) } }))
		Profiles.enter(ann)
		for _, item in Profiles.get(ann).items do t.equal({ item.at, item.price }, { "back", nil }) end
		t.equal(Bus.helloFor(ann).news, { { text = "Your Boltbot waits in your back room. Send it again!", kind = "info", icon = "hammer" } })
		Profiles.step(now); Profiles.leave(ann); Profiles.enter(ann); t.equal(Bus.helloFor(ann).news, {}, "only once")
	end)
	t.test("two things on one shelf", function()
		local ann = fresh("Ann")
		put(ann, old({ items = { a = thing("a", 2, 90), b = thing("b", 2, 80), c = thing("c", 2, 70), d = thing("d", 1, 60) } }))
		Profiles.enter(ann)
		local at = {}
		for _, item in Profiles.get(ann).items do at[item.at] = (at[item.at] or 0) + 1; t.equal(item.price == nil, item.at == "back") end
		t.equal(at, { [1] = 1, [2] = 1, back = 2 })
	end)
	t.test("a thing nobody knows is kept", function()
		local ann = fresh("Ann")
		local strange = thing("u1", 3, 90, "notyetinvented")
		put(ann, old({ items = { u1 = strange, u2 = thing("u2", 3, 80) } }))
		for _ = 1, 3 do
			Profiles.enter(ann)
			t.equal(Profiles.get(ann).lost, { u1 = strange }); t.equal(Profiles.get(ann).items, { u2 = thing("u2", 3, 80) })
			Profiles.leave(ann)
		end
		local s = saved(ann)
		s.lost.u1.id = "winklo" -- now this server knows it
		put(ann, s)
		Profiles.enter(ann)
		t.equal(Profiles.get(ann).lost, {}); t.equal(Profiles.get(ann).items, { u1 = thing("u1", "back", nil, "winklo"), u2 = thing("u2", 3, 80) })
	end)
	t.test("a broken record: he plays without his game, but it stays as it is", function()
		local ann = fresh("Ann")
		local there = old({ coins = 100, buys = { s1 = true } })
		put(ann, there)
		record("s1", { gets = 5 })
		Profiles.enter(ann); t.no(Profiles.safe(ann)); Profiles.leave(ann)
		t.equal(saved(ann), there)
	end)

	---------------------------------------------------------------- sales that were still open
	t.test("the auction still had his thing, nobody had bought it", function()
		local ann = fresh("Ann")
		put(ann, old({ auction = { item = thing("u1", "auction") } }))
		Profiles.enter(ann)
		local data = Profiles.get(ann)
		t.equal(data.items, { u1 = thing("u1", "back") }); t.equal({ data.auction, data.coins }, { nil, START })
		t.equal(Bus.helloFor(ann).news, { { text = "Your Boltbot is back from the auction.", kind = "info", icon = "hammer" } })
		Profiles.step(now); t.equal(saved(ann).auction, nil, "saved with the next step")
	end)
	t.test("seller and buyer come back in every order", function()
		for _, done in { true, false } do
			for _, order in { { 1, 2 }, { 2, 1 }, "together" } do
				local ann, bob = fresh("Ann", "Bob")
				local item = thing("u1", "auction")
				item.state = "fake"
				put(ann, old({ coins = 10, auction = { item = item, sale = "s1" } }))
				put(bob, old({ coins = 500, buys = { s1 = true } }))
				local sold = { pays = 90, gets = 130, item = item }
				if done then record("s1", sold) end
				local both = { ann, bob }
				if order == "together" then
					local held = hold()
					for _, p in both do task.spawn(Profiles.enter, p) end
					while #held > 0 do go(held) end
					Store.trouble = nil
				else for _, i in order do Profiles.enter(both[i]) end end
				local a, b = Profiles.get(ann), Profiles.get(bob)
				local home = thing("u1", "back")
				home.state = "fake"
				t.equal({ a.coins, a.items, a.auction }, { done and 140 or 10, done and {} or { u1 = home }, nil })
				t.equal({ b.coins, b.items, b.buys }, { done and 410 or 500, done and { u1 = home } or {}, {} })
				t.equal(record("s1"), done and sold or { off = true })
				t.equal(Bus.helloFor(ann).news[1].text, done and "Your Boltbot was sold for $130!" or "Your Boltbot is back from the auction.")
				t.equal(Bus.helloFor(bob).news[1].text, done and "You bought Boltbot for $90! It is in your back room." or "The sale did not work. You keep your coins!")
				Profiles.step(now)
				t.equal({ saved(ann).coins, saved(ann).auction, saved(bob).coins, saved(bob).buys }, { a.coins, nil, b.coins, {} }, "saved with the next step")
				for _ = 1, 2 do for i, p in both do Profiles.leave(p); Profiles.enter(p); t.equal({ Profiles.get(p).coins, #Bus.helloFor(p).news }, { ({ a.coins, b.coins })[i], 0 }, "only once") end end
			end
		end
	end)
	t.test("a real one counts for the Guidebook of both, a fake never does", function()
		for _, real in { true, false } do
			local ann, bob = fresh("Ann", "Bob")
			local item = thing("u1", "auction")
			if real then item.fake = nil end
			put(ann, old({ auction = { item = item, sale = "s1" } })); put(bob, old({ coins = 500, buys = { s1 = true } }))
			record("s1", { pays = 90, gets = 130, item = item })
			for _, p in { ann, bob } do Profiles.enter(p); t.equal(Profiles.get(p).found, real and { boltbot = true } or {}, real and "real" or "fake") end
		end
		local ann, bob = fresh("Ann", "Bob") -- the sale is off: nobody has sold or won anything
		local item = thing("u1", "auction"); item.fake = nil
		put(ann, old({ auction = { item = item, sale = "s1" } })); put(bob, old({ coins = 500, buys = { s1 = true } }))
		for _, p in { ann, bob } do Profiles.enter(p); t.equal(Profiles.get(p).found, {}, "off") end
	end)
	t.test("the old server finishes the same sale at the same moment: both see the same end", function()
		local ends = {}
		for first = 1, 2 do
			local ann = fresh("Ann")
			put(ann, old({ coins = 10, auction = { item = thing("u1", "auction"), sale = "s1" } }))
			local held, there = hold(), nil
			local function server() there = select(2, sales:update("s1", function(q) return q or { pays = 90, gets = 130, item = thing("u1", "auction") } end)) end
			if first == 1 then task.spawn(server) end
			task.spawn(Profiles.enter, ann)
			go(held)
			if first == 2 then go(held); task.spawn(server) end
			while #held > 0 do go(held) end
			local data = Profiles.get(ann)
			t.equal(there, record("s1")); t.equal({ data.coins, data.items.u1 ~= nil }, there.off and { 10, true } or { 140, false })
			ends[there.off and "off" or "sold"] = true
		end
		t.equal(ends, { off = true, sold = true }, "both ends happened")
	end)
	t.test("several sales, more to pay than he has, and a thing nobody knows", function()
		local bob = fresh("Bob")
		put(bob, old({ coins = 100, shop = 1, buys = { s1 = true, s2 = true, s3 = true, s4 = true }, auction = { item = thing("u9", "auction"), sale = "s9" } }))
		record("s1", { pays = 30, gets = 1, item = thing("u1", "auction") }); record("s2", { pays = 30, gets = 1, item = thing("u2", "auction", nil, "notyetinvented") }); record("s3", { off = true })
		Profiles.enter(bob)
		local data = Profiles.get(bob)
		t.equal(data.coins, 40); t.equal(data.items, { u1 = thing("u1", "back"), u9 = thing("u9", "back") }); t.equal(data.lost, { u2 = thing("u2", "back", nil, "notyetinvented") })
		t.equal(data.buys, {}); t.equal(#data.news, 5)
		local ann = fresh("Ann")
		put(ann, old({ coins = 100, buys = { s1 = true } })); record("s1", { pays = 130, gets = 1, item = thing("u1", "auction") })
		Profiles.enter(ann); t.equal(Profiles.get(ann).coins, 0)
	end)
	t.test("no answer about the sale: nothing is decided, he plays without his game", function()
		for _, side in { "seller", "buyer" } do
			for _, written in { false, true } do
				local ann = fresh("Ann")
				local item = thing("u1", "auction")
				local there = old({ coins = 100, auction = side == "seller" and { item = item, sale = "s1" } or nil, buys = side == "buyer" and { s1 = true } or {} })
				put(ann, there)
				local sold = { pays = 40, gets = 70, item = item }
				record("s1", sold)
				Store.trouble = function(_, key) if key == "s1" then return "no answer", written end end
				Profiles.enter(ann)
				t.equal({ Profiles.safe(ann), Profiles.get(ann).coins, Profiles.get(ann).items }, { false, START, {} }); t.ok(saved(ann).lock)
				Profiles.leave(ann)
				Store.trouble = nil
				t.equal(saved(ann), there, side); t.equal(record("s1"), sold)
				Profiles.enter(ann)
				t.equal({ Profiles.safe(ann), Profiles.get(ann).coins }, { true, side == "seller" and 170 or 60 })
			end
		end
	end)
	t.test("he leaves while the sale is looked up", function()
		for _, answer in { "fine", "no", "lost" } do
			local ann = fresh("Ann")
			local there = old({ coins = 10, auction = { item = thing("u1", "auction"), sale = "s1" }, buys = { s2 = true } })
			put(ann, there)
			local held = hold()
			task.spawn(Profiles.enter, ann)
			go(held); Fake.leave(ann)
			if answer == "fine" then go(held) else go(held, "no answer", answer == "lost") end
			while #held > 0 do go(held) end
			t.equal(saved(ann), there); t.equal(events, {}); t.equal(record("s2"), nil)
		end
	end)

	---------------------------------------------------------------- what his screens get
	t.test("hello", function()
		local ann, bob = fresh("Ann", "Bob")
		t.equal(Bus.helloFor(ann), {}, "still loading")
		local item = thing("u1", 1, 90)
		item.odd = "count"
		put(ann, old({ items = { u1 = item }, lost = { u2 = thing("u2", 1, 5, "notyetinvented") }, buys = {}, snacks = { day = "x/1", cup = true }, tools = { scale = true }, eye = 7 }))
		Profiles.enter(ann); Profiles.enter(bob)
		local data = Profiles.get(ann)
		for i = 1, 9 do table.insert(data.news, { text = "News " .. i, kind = "info", icon = "bell" }) end
		local hello = Bus.helloFor(ann)
		t.equal(Fake.secret(hello), nil)
		t.equal(hello.me, { rep = Config.REP.start, eye = 7, shop = 1, tools = { scale = true }, found = {}, stats = data.stats, settings = { music = 5, sound = 8, voice = 8, buzz = true }, tut = 0, first = data.first, hints = {}, snacks = { day = "x/1", cup = true }, safe = true })
		t.equal(#hello.news, 6); t.equal({ hello.news[1].text, hello.news[6].text }, { "News 4", "News 9" }, "the newest")
		t.equal(Bus.helloFor(ann).news, {}, "only once"); t.equal(Bus.helloFor(bob).news, {})
		Profiles.tell(ann, { eye = 8 })
		local sent = Fake.sent(Net, ann, "me")
		t.equal(sent[#sent], { eye = 8 })
		Profiles.leave(ann); t.equal(Bus.helloFor(ann), {})
	end)

	---------------------------------------------------------------- the storm
	local sources = {}
	for _, name in { "Bus", "Store", "Profiles" } do sources[name] = Http:GetAsync("http://localhost:8766/Studio/Game/Server/" .. name .. ".luau", true) end
	local PEOPLE, THINGS = 7, 3
	local function signal()
		local list = {}
		return { Connect = function(_, fn) table.insert(list, fn) end, Fire = function(_, ...) for _, fn in list do task.spawn(fn, ...) end end }
	end

	-- data stores as Roblox has them, a clock, and servers that run the real files Bus, Store and Profiles.
	-- fail, lost = how many requests go wrong before and after the writing      wrong = what must never happen, but did
	local function world(seed)
		local w = { now = 1e9, rng = Random.new(seed), cloud = {}, wrong = {}, fail = 0, lost = 0, written = {}, count = {} }
		local queue, ids = {}, 0 -- what will happen, the next one at the end
		function w.at(seconds, fn)
			local q, i = { w.now + seconds, fn }, #queue
			while i > 0 and queue[i][1] <= q[1] do i -= 1 end
			table.insert(queue, i + 1, q)
		end
		function w.run(seconds)
			local till = w.now + seconds
			while #queue > 0 and queue[#queue][1] <= till do
				local q = table.remove(queue)
				w.now = q[1]
				q[2]()
				t.breathe()
			end
			w.now = till
		end
		function w.sleep(seconds, server) -- a thread of a dead server never wakes up again
			local thread = coroutine.running()
			w.at(seconds, function() if not server or server.alive then task.spawn(thread) end end)
			coroutine.yield()
		end
		function w.problem(text) if #w.wrong < 8 then table.insert(w.wrong, string.format("%.1f: %s", w.now - 1e9, text)) end end
		function w.spawn(fn, ...)
			if type(fn) == "thread" then return task.spawn(fn, ...) end
			task.spawn(function(...)
				local ok, why = xpcall(fn, function(e) return tostring(e) .. "\n" .. debug.traceback(nil, 2) end, ...)
				if not ok then w.problem(why) end
			end, ...)
		end
		function w.add(what) w.count[what] = (w.count[what] or 0) + 1 end
		function w.guid() ids += 1; return "id" .. ids end
		local function late() return w.rng:NextNumber() < 0.02 and 6 or 0.05 + 0.3 * w.rng:NextNumber() end

		-- UpdateAsync fetches the value, asks the function, and writes only when nobody was faster. Otherwise it starts again
		local function store(name, server)
			local d = w.cloud[name] or {}
			w.cloud[name] = d
			return { UpdateAsync = function(_, key, fn)
				w.add("requests")
				w.sleep(late(), server)
				if w.rng:NextNumber() < (server.fail or w.fail) then error("502, nothing written") end
				while true do
					local from = d[key]
					local before = from and Http:JSONDecode(from)
					local new, people = fn(from and Http:JSONDecode(from), {})
					if new == nil then w.sleep(late(), server); return nil end
					if name == "Players_v1" and key ~= "User_" .. people[1] then w.problem("wrong UserId") end
					local text, there, way = Http:JSONEncode(new), false, late()
					w.at(way, function() -- it arrives, also when the server dies in the meantime
						if d[key] ~= from then return end
						d[key], there = text, true
						if name == "Sales_v1" and from and not pcall(t.equal, new, before) then w.problem("a record was changed") end
						if name ~= "Players_v1" then return end
						if new.gift then w.written[new.gift] = true end
						local a, b = before and before.lock, new.lock
						if a and b and a.id ~= b.id and math.floor(w.now) - a.at < OLD then w.problem("a young lock was taken away") end
						if a and b and a.id ~= b.id then w.add("old locks taken") end
						if not before then w.problem("somebody who had a saved game got a new one") end
					end)
					w.sleep(way * 2, server)
					if there then
						if w.rng:NextNumber() < w.lost then error("504, written all the same") end
						return Http:JSONDecode(text), {}
					end
				end
			end }
		end

		function w.server(there)
			local s = { alive = true, players = {}, real = {}, last = {}, held = {} }
			local own, added, removing = {}, signal(), signal()
			local services = {
				RunService = { IsStudio = function() return false end, IsRunning = function() return true end }, HttpService = { GenerateGUID = w.guid }, ReplicatedStorage = game:GetService("ReplicatedStorage"),
				DataStoreService = { GetDataStore = function(_, name) return store(name, s) end }, Players = { PlayerAdded = added, PlayerRemoving = removing, GetPlayers = function() return there or {} end },
			}
			local function wait(seconds) w.sleep(seconds or 0.03, s) end
			local function load(name)
				if own[name] then return own[name] end
				local fn = assert(loadstring("local game, script, require, task, os, warn = ...; " .. sources[name], name))
				own[name] = fn({ GetService = function(_, x) return assert(services[x], x) end }, { Parent = { Bus = "Bus", Store = "Store" } }, function(m) return sources[m] and load(m) or require(m) end,
					{ wait = wait, spawn = w.spawn }, { clock = function() return w.now end, time = function() return math.floor(w.now) end }, function() w.add("warnings") end)
				return own[name]
			end
			s.Profiles, s.Bus, s.Store, s.wait = load("Profiles"), load("Bus"), load("Store"), wait
			s.Profiles.rng = Random.new(w.rng:NextInteger(1, 1e6))
			function s.Profiles.kick(p, why) w.add(why == ELSEWHERE and "sent away" or why); p:Kick(why) end
			s.sales = s.Store.open("Sales_v1")
			function s.join(p) s.players[p] = true; added:Fire(p) end
			function s.quit(p)
				s.players[p] = nil
				if w.rng:NextNumber() < 0.5 then p.Parent = nil end -- Roblox promises no order
				removing:Fire(p)
				p.Parent = nil
			end
			function s.start() -- as Main does it
				s.Profiles.start()
				local function step() if s.alive then s.Profiles.step(w.now); w.at(1, step) end end
				step()
			end
			return s
		end
		return w
	end

	t.test("start: who is there already, who comes, who goes", function()
		local w = world(1)
		local ann, bob = Fake.player("Ann"), Fake.player("Bob")
		local s = w.server({ ann })
		w.cloud.Players_v1 = w.cloud.Players_v1 or {}
		for _, p in { ann, bob } do w.cloud.Players_v1["User_" .. p.UserId] = Http:JSONEncode(old({ coins = p.UserId })) end
		t.equal(s.Store.real, true)
		s.start(); s.join(bob)
		w.run(20)
		for _, p in { ann, bob } do t.equal(s.Profiles.get(p).coins, p.UserId); s.Profiles.get(p).coins = 5 end
		s.quit(ann)
		w.run(5)
		t.equal({ s.Profiles.get(ann), s.Profiles.get(bob).coins }, { nil, 5 })
		w.run(EVERY)
		local a, b = Http:JSONDecode(w.cloud.Players_v1["User_" .. ann.UserId]), Http:JSONDecode(w.cloud.Players_v1["User_" .. bob.UserId])
		t.equal({ a.coins, a.lock, b.coins, b.lock ~= nil }, { 5, nil, 5, true }); t.equal(w.wrong, {})
	end)

	-- steps 1 to 4 of "Selling to another player" as the contract says it
	local function sell(w, s, a, b)
		local P = s.Profiles
		local da, db = P.get(a), P.get(b)
		local uid, item = next(da.items)
		local price = w.rng:NextInteger(5, 60)
		if not uid or da.auction or db.coins - (s.held[b] or 0) < price then return end
		da.items[uid], item.at, da.auction = nil, "auction", { item = item }
		s.held[b] = (s.held[b] or 0) + price
		s.wait(w.rng:NextNumber() * 4) -- the show
		local sale = w.guid()
		local function back() -- nobody pays
			if P.get(a) then da.auction, item.at, da.items[uid] = nil, "back", item end
			if P.get(b) then db.buys[sale] = nil; s.held[b] -= price end
		end
		if not P.get(a) or not P.get(b) then return back() end
		da.auction.sale, db.buys[sale] = sale, true
		w.deals[sale] = { a.UserId, b.UserId }
		if not (P.save(a) and P.save(b)) then w.add("sales without a save"); return back() end
		local ok, r
		repeat
			ok, r = s.sales:update(sale, function(q) return q or { pays = price, gets = price + 3, item = item } end)
			if not ok then s.wait(10) end
		until ok
		if r.off then return back() end
		if P.get(a) then da.coins += r.gets; da.auction = nil end
		if P.get(b) then
			s.held[b] -= price
			db.coins -= r.pays
			r.item.at = "back"
			db.items[uid], db.buys[sale] = r.item, nil
		end
		w.spawn(P.save, a)
		P.save(b)
	end

	local function storm(name, seed, seconds, outages)
		t.test(name, function()
			local w = world(seed)
			local rng = w.rng
			local function pick(list) return list[rng:NextInteger(1, #list)] end
			w.deals, w.fail, w.lost = {}, 0.1, 0.1
			-- every change of a game gets a name and remembers the one before. So we see whether a state really follows from another one
			local parent, depth, sure, marks = {}, {}, {}, 0
			local function follows(new, from)
				if from == nil then return true end
				while new and depth[new] > depth[from] do new = parent[new] end
				return new == from
			end
			local function change(d)
				marks += 1
				local mark = "m" .. marks
				parent[mark], depth[mark] = d.gift, (d.gift and depth[d.gift] or 0) + 1
				d.gift = mark
			end
			local function certain(u, mark, what) -- this state is in the store, so from now on every game of him has to come from it
				if follows(mark, sure[u]) then sure[u] = mark
				elseif not follows(sure[u], mark) then w.problem(what .. ": a saved state of " .. u .. " is lost") end
			end

			local servers = {}
			local function open()
				local s = w.server()
				s.Bus.on("ready", function(p, d)
					if not p.Parent then w.problem("ready for somebody who is gone") end
					if s.real[p] ~= nil then w.problem("ready twice") end
					s.real[p] = s.Profiles.safe(p)
					w.add(s.real[p] and "visits" or "visits without a game")
					if not s.real[p] then return end
					if not follows(d.gift, sure[p.UserId]) then w.problem("he got an old game, or a new one") end
					certain(p.UserId, d.gift, "ready")
				end)
				s.Bus.on("leaving", function(p, d) change(d); s.last[p] = d.gift end)
				s.start()
				local function auction()
					if not s.alive then return end
					local list = {}
					for p in s.players do if s.Profiles.safe(p) then table.insert(list, p) end end
					if #list > 1 and not s.closing then
						local a = table.remove(list, rng:NextInteger(1, #list))
						w.spawn(sell, w, s, a, pick(list))
					end
					w.at(1 + rng:NextNumber() * 6, auction)
				end
				local function finish() -- it dies, or it closes as Main does it
					if rng:NextNumber() < 0.5 then w.add("crashes") else
						s.closing = true
						w.add("closed")
						for p in table.clone(s.players) do p.Parent = nil; w.spawn(s.Profiles.leave, p) end
						local done = s.Store.flush(25)
						for p, mark in s.last do if done and s.real[p] and not outages and not w.written[mark] then w.problem("closed, but not everything was written") end end
					end
					s.alive = false
				end
				w.at(5, auction)
				w.at(60 + rng:NextNumber() * 500, function()
					if w.over then return end
					servers[table.find(servers, s)] = open()
					w.spawn(finish)
				end)
				return s
			end
			for i = 1, 3 do servers[i] = open() end

			local function live(u) -- one person: joins, plays, leaves, joins somewhere else
				while not w.over do
					local s, p = pick(servers), Fake.player("P" .. u, u)
					s.join(p)
					local till = w.now + pick({ 0.2, 1, 5, 30, 100, 300 }) * (0.5 + rng:NextNumber())
					while s.alive and p.Parent and w.now < till do
						w.sleep(math.min(0.2 + rng:NextNumber() * 2, till - w.now))
						local d = s.alive and s.Profiles.get(p)
						if d then
							change(d)
							if rng:NextNumber() < 0.1 then s.Bus.helloFor(p) end
							if rng:NextNumber() < 0.1 then
								w.spawn(function()
									local mark = d.gift
									if s.Profiles.save(p) then certain(u, mark, "save") end
								end)
							end
						end
					end
					w.spawn(function()
						if p.Parent and rng:NextNumber() < 0.3 then w.sleep(rng:NextNumber() * 300) end -- his old server notices late that he is gone, he already joins the next one
						if not s.alive then return end
						s.quit(p)
						s.Profiles.leave(p)
						if s.real[p] and not outages and not w.written[s.last[p]] then w.problem("he left, but his last state was never written") end
					end)
					w.sleep(pick({ 0, 0.3, 2, 20, 120 }))
				end
			end
			local function look() -- never two servers that both say: this is the real game
				for u = 1, PEOPLE do
					local n = 0
					for _, s in servers do for p in s.players do if p.UserId == u and s.Profiles.safe(p) then n += 1 end end end
					if n > 1 then w.problem("two servers have the game of " .. u) end
				end
				if not w.over then w.at(0.5, look) end
			end
			local function weather()
				local where = pick({ w, pick(servers) }) -- everywhere, or only one server does not reach the store
				where.fail, w.lost = pick({ 0.5, 1, 1 }), pick({ 0, 0.1, 0.7 })
				w.add(where == w and "outages" or "outages of one server")
				w.sleep(20 + rng:NextNumber() * 180)
				where.fail, w.lost = 0.05, 0.05
				w.at(30 + rng:NextNumber() * 120, function() if not w.over then w.spawn(weather) end end)
			end

			w.cloud.Players_v1 = w.cloud.Players_v1 or {}
			for u = 1, PEOPLE do
				local d = old({ items = {} })
				for i = 1, THINGS do local uid = "u" .. u .. "n" .. i; d.items[uid] = thing(uid, "back") end
				w.cloud.Players_v1["User_" .. u] = Http:JSONEncode(d)
				w.spawn(live, u)
			end
			look()
			if outages then w.at(30, function() w.spawn(weather) end) end
			w.run(seconds)

			-- the storm is over: everybody goes home, then all come once more
			w.over = true
			w.run(400)
			w.fail, w.lost = 0, 0
			for _, s in servers do s.fail = nil; for p in table.clone(s.players) do s.quit(p) end end
			w.run(200)
			for round = 1, 2 do
				local s, all = w.server(), {}
				s.start()
				for u = 1, PEOPLE do local p = Fake.player("P" .. u, u); all[u] = p; s.join(p) end
				w.run(120)
				for u, p in all do
					t.ok(s.Profiles.safe(p), "he does not get his game any more")
					if round == 2 then t.equal(#s.Profiles.get(p).news, 0, "something was finished twice") end
					s.Bus.helloFor(p); s.quit(p)
				end
				w.run(60)
			end

			local coins, count, sold, off = {}, {}, 0, 0
			for u = 1, PEOPLE do coins[u] = START end
			for sale, who in w.deals do
				local r = w.cloud.Sales_v1 and w.cloud.Sales_v1[sale]
				r = r and Http:JSONDecode(r)
				if r and not r.off then
					sold += 1
					coins[who[1]] += r.gets
					coins[who[2]] -= r.pays
				else off += 1 end
			end
			for u = 1, PEOPLE do
				local d = Http:JSONDecode(w.cloud.Players_v1["User_" .. u])
				t.equal({ d.coins, d.lock, d.auction, d.buys, d.lost }, { coins[u], nil, nil, {}, {} }, "the coins of " .. u)
				t.ok(follows(d.gift, sure[u]), "a state that was saved is lost")
				for uid, item in d.items do t.equal(item.uid, uid); count[uid] = (count[uid] or 0) + 1 end
			end
			for u = 1, PEOPLE do for i = 1, THINGS do t.equal(count["u" .. u .. "n" .. i], 1, "a thing is lost or there twice") end end
			t.equal(w.wrong, {})
			local list = {}
			for what, n in w.count do table.insert(list, what .. " " .. n) end
			table.sort(list)
			t.log(name .. ": sold " .. sold .. ", off " .. off .. ", " .. table.concat(list, ", "))
		end)
	end
	storm("storm: servers die, answers get lost", 1, 3000, false)
	storm("storm with long outages of the store", 2, 3000, true)

	t.equal(Bus.errors, 0)
end
