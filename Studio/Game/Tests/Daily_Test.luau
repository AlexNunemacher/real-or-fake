-- the Fake of the Day: one guess, the same thing for everybody, a number that is never counted twice
local Server, Game = game:GetService("ServerScriptService").Game, game:GetService("ReplicatedStorage").Game
return function(t)
	local Config, Net, Fake = require(Game.Config), require(Game.Net), require(script.Parent.Fake)
	local Bus, Store, Forge, Profiles, Stock, Models = require(Server.Bus), require(Server.Store), require(Server.Forge), require(Server.Profiles), require(Server.Stock), require(Server.Models)
	Store.memory()
	Models.off = true
	local given, dropped, n = {}, {}, 0
	Models.give = function(_, item) n += 1; given["k" .. n] = item return "k" .. n end
	Models.drop = function(_, key) table.insert(dropped, key) end
	local DAY = 20812
	local time0 = (DAY + 1) * 86400 - 20 -- shortly before midnight: who has not been saved for longer than Config.SAVE.lock does not count
	Profiles.time = function() return time0 end
	local Daily = require(Server.Daily)
	Daily.rng = Random.new(5)
	local called = {}
	Bus.on("called", function(p, right, item, what) table.insert(called, { p, right, item.id, what }) end)
	Stock.start(); Daily.start(); Profiles.start()
	local now = 1000
	local function run(seconds) for _ = 1, seconds * 5 do now += 0.2; Daily.step(now) end end
	local function new(name) local p = Fake.player(name); Profiles.enter(p) return p end
	local function hello(p) return Bus.helloFor(p).daily end
	local thing = Forge.daily(DAY)
	local truth = thing.fake ~= nil
	local ann = new("Ann")

	t.test("nobody knows it before the guess", function()
		local h = hello(ann)
		t.equal(h, { day = DAY, id = thing.id, done = false, fooled = 35 })
		t.equal(Fake.secret(h), nil)
	end)
	t.test("no guess without looking, no wrong words, no saved game", function()
		local ok, why = Net.call("vote", ann, { fake = true }); t.no(ok); t.ok(string.find(why, "Look at it first"))
		t.no((Net.call("vote", ann, { fake = "yes" }))); t.no((Net.call("vote", ann, {})))
		t.equal({ Net.call("vote", Fake.player("Bob"), { fake = true }) }, { false, "loading" })
		t.equal({ Net.call("daily", Fake.player("Bob")) }, { false, "loading" })
		t.equal(Profiles.get(ann).daily, nil)
	end)
	t.test("a right guess, only once", function()
		local ok, a = Net.call("daily", ann); t.ok(ok); t.ok(given[a.key])
		t.equal(given[a.key].id, thing.id)
		local _, b = Net.call("daily", ann); t.equal(b.key, a.key, "one copy")
		local before = Stock.coins(ann)
		local good, answer = Net.call("vote", ann, { fake = truth })
		t.ok(good); t.equal(Stock.coins(ann) - before, Config.DAILY.right)
		t.equal(answer.right, true); t.equal(answer.truth, truth and "fake" or "real"); t.equal(answer.coins, Config.DAILY.right); t.equal(answer.eye, Config.EYE.daily)
		t.equal(answer.flaws, Forge.flaws(thing))
		t.equal(called, { { ann, true, thing.id, "daily" } })
		t.ok(table.find(dropped, a.key), "copy is gone")
		local news = Fake.sent(Net, ann, "daily"); t.equal(news[#news].done, true); t.equal(news[#news].truth, answer.truth)
		for _, guess in { true, false } do t.no((Net.call("vote", ann, { fake = guess }))) end
		Net.call("daily", ann); t.no((Net.call("vote", ann, { fake = truth })), "also not after looking again")
		t.equal(Stock.coins(ann) - before, Config.DAILY.right); t.equal(#called, 1)
	end)
	t.test("a wrong guess brings a little", function()
		local bob = new("Bob"); local before = Stock.coins(bob)
		Net.call("daily", bob)
		local ok, answer = Net.call("vote", bob, { fake = not truth })
		t.ok(ok); t.equal(answer.right, false); t.equal(answer.eye, 0); t.equal(Stock.coins(bob) - before, Config.DAILY.wrong)
	end)
	t.test("the number starts at 35 and becomes the real one", function()
		t.equal(hello(ann).fooled, math.floor((100 + 35 * 18) / 20 + 0.5), "2 guesses, 1 wrong")
		for i = 1, 38 do local p = new("P" .. i); Net.call("daily", p); Net.call("vote", p, { fake = (i % 4 == 0) == truth }) end -- 9 of 38 are right
		t.equal(hello(ann).fooled, 75, "30 of 40 are wrong")
	end)
	local store = Store.open("Daily_v1")
	local function saved(day) local _, v = store:read(tostring(day)); return v and { v.right, v.wrong } end
	t.test("written once, also when the answer gets lost", function()
		t.equal(saved(DAY), nil)
		local times = 0
		Store.trouble = function(what) if what == "update" then times += 1; return "no answer", times == 1 end end -- the first one is written all the same, the others are not
		run(Config.SAVE.daily + 1)
		t.ok(times >= 5, "it was tried")
		t.equal(hello(ann).fooled, 75, "nothing is counted twice while it hangs")
		Store.trouble = nil
		run(Config.SAVE.daily + 1)
		t.equal(saved(DAY), { 10, 30 })
		run(Config.SAVE.daily * 3)
		t.equal(saved(DAY), { 10, 30 }, "later too")
		t.equal(hello(ann).fooled, 75)
	end)
	t.test("other servers count too, and everybody hears it once", function()
		store:update(tostring(DAY), function(old) return { right = old.right + 60, wrong = old.wrong, seen = old.seen } end)
		table.clear(Net.log)
		run(Config.SAVE.daily * 2 + 10)
		t.equal(hello(ann).fooled, 30)
		local heard = Fake.sent(Net, ann, "daily"); t.equal(heard, { { fooled = 30 } })
	end)
	t.test("whose game could not be loaded does not count", function()
		local eve = Fake.player("Eve"); Profiles.enter(eve)
		local safe = Profiles.safe; Profiles.safe = function(p) return p ~= eve and safe(p) end
		Net.call("daily", eve); t.ok((Net.call("vote", eve, { fake = not truth })))
		run(Config.SAVE.daily + 1); t.equal(saved(DAY), { 70, 30 })
		Profiles.safe = safe
	end)
	t.test("midnight", function()
		local late, looks = new("Late"), new("Looks")
		Net.call("daily", late); Net.call("vote", late, { fake = truth }) -- this guess still waits for the store
		local _, a = Net.call("daily", looks)
		table.clear(Net.log); table.clear(dropped)
		time0 += 25
		run(0.2)
		local next_ = Forge.daily(DAY + 1)
		local h = hello(ann)
		t.equal({ h.day, h.id, h.done, h.truth }, { DAY + 1, next_.id, false, nil })
		t.ok(table.find(dropped, a.key), "yesterday's copy is gone")
		local news = Fake.sent(Net, late, "daily")[1]
		t.equal({ news.day, news.done, news.truth, news.flaws, news.right, news.tier }, { DAY + 1, false, false, false, false, false })
		t.no((Net.call("vote", looks, { fake = true })), "he has not seen the new one")
		t.equal(Profiles.get(looks).daily, nil)
		Net.call("daily", late)
		local ok, answer = Net.call("vote", late, { fake = true })
		t.ok(ok, "a new day, a new guess"); t.equal(answer.truth, next_.fake and "fake" or "real")
		run(Config.SAVE.daily * 2 + 21)
		t.equal(saved(DAY), { 71, 30 }, "the late guess belongs to the old day")
		local today = saved(DAY + 1); t.equal(today[1] + today[2], 1)
	end)
	t.test("a clock that goes back changes nothing", function()
		time0 -= 5
		run(1)
		t.equal(hello(ann).day, DAY + 1)
		local p = new("Back"); Profiles.get(p).daily = { day = DAY + 2, fake = true, right = true } -- he comes from a server whose clock is ahead
		Net.call("daily", p); t.no((Net.call("vote", p, { fake = true })))
		t.equal(Profiles.get(p).daily.day, DAY + 2)
	end)
	t.test("leaving takes the copy away", function()
		local p = new("Gone"); local _, a = Net.call("daily", p)
		Profiles.leave(p); t.ok(table.find(dropped, a.key))
	end)
	t.test("a store that never answers does not stop the game", function()
		local p = new("Down")
		Store.trouble = function() return "down" end
		Net.call("daily", p); t.ok((Net.call("vote", p, { fake = true })))
		run(Config.SAVE.daily * 4); t.equal(Bus.errors, 0)
		Store.trouble = nil
		run(Config.SAVE.daily + 1)
		local today = saved(DAY + 1); t.equal(today[1] + today[2], 2)
	end)
	t.test("what the days bring", function()
		local real, kinds = 0, {}
		for d = DAY, DAY + 364 do
			local x = Forge.daily(d)
			if not x.fake then real += 1 end
			kinds[x.id] = true
			t.no(x.odd or x.wear or x.fake and x.fake.tier == "Perfect", d)
		end
		local k = 0; for _ in kinds do k += 1 end
		t.log("a year", { real = real, different = k })
		t.ok(real > 130 and real < 270)
	end)
end
